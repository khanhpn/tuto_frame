import Foundation
import ScreenCaptureKit
import AVFoundation
import CoreGraphics
import CoreVideo
import Synchronization
import TutoFrameCore

public struct RecordingMetadata: Sendable {
    public let url: URL
    public let duration: Double
    public let bytes: Int64
    public let width: Double
    public let height: Double
    public let audioTracks: Int
}

private enum RecordingEvent: Sendable { case started, finished, failed(String), streamStopped(String), firstVideo(Double) }

/// Only immutable lifecycle messages cross into the actor. No sample buffers are delivered.
private final class RecordingDelegate: NSObject, SCRecordingOutputDelegate, SCStreamDelegate, SCStreamOutput, Sendable {
    let receive: @Sendable (RecordingEvent) -> Void
    private let sentFirstVideo = Mutex(false)
    init(receive: @escaping @Sendable (RecordingEvent) -> Void) { self.receive = receive }
    func recordingOutputDidStartRecording(_ recordingOutput: SCRecordingOutput) { receive(.started) }
    func recordingOutputDidFinishRecording(_ recordingOutput: SCRecordingOutput) { receive(.finished) }
    func recordingOutput(_ recordingOutput: SCRecordingOutput, didFailWithError error: any Error) { receive(.failed(error.localizedDescription)) }
    func stream(_ stream: SCStream, didStopWithError error: any Error) { receive(.streamStopped(error.localizedDescription)) }
    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, !sentFirstVideo.withLock({ $0 }), sampleBuffer.isValid,
              let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let raw = attachments.first?[.status] as? Int, raw == SCFrameStatus.complete.rawValue else { return }
        let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        guard pts.isNumeric, pts.seconds.isFinite else { return }
        let shouldSend = sentFirstVideo.withLock { sent in
            if sent { return false }
            sent = true; return true
        }
        // The callback owns the buffer. Only this copied timestamp is delivered to the actor.
        if shouldSend { receive(.firstVideo(pts.seconds)) }
    }
}

public actor DirectRecorder: RecordingBackend {
    private var stream: SCStream?
    private var recordingOutput: SCRecordingOutput?
    private var delegate: RecordingDelegate?
    private var sessionID: UUID?
    private var started = false
    private var finished = false
    private var captureStopped = true
    private var failure: String?
    private var commandWaiter: CheckedContinuation<Void, any Error>?
    private var commandID: UUID?
    private var startWaiter: CheckedContinuation<Void, any Error>?
    private var finishWaiter: CheckedContinuation<Void, any Error>?
    private var timingWaiter: CheckedContinuation<Void, any Error>?
    private let timingQueue = DispatchQueue(label: "com.khanhpham.tutoframe.screen-timing")
    private var stagingURL: URL?
    private var finalURL: URL?
    private var microphoneID: String?
    private var currentSource: CaptureSource?
    private var timeout: Task<Void, Never>?
    public private(set) var metadata: RecordingMetadata?
    public private(set) var cleanupWarning: String?
    public private(set) var captureStartHostTime: Double?
    private let fileSystem: any RecordingFileSystem
    private let validator: any MediaValidating
    public init(fileSystem: any RecordingFileSystem = LocalRecordingFileSystem(), validator: any MediaValidating = NativeMediaValidator()) {
        self.fileSystem = fileSystem; self.validator = validator
    }
    public func setMicrophone(_ id: String?) { microphoneID = id }
    public nonisolated static var capabilities: BackendCapabilities {
        let configuration = SCRecordingOutputConfiguration()
        return BackendCapabilities(codecs: VideoCodec.allCases.filter { configuration.availableVideoCodecTypes.contains($0 == .hevc ? .hevc : .h264) })
    }
    public func start(settings: RecordingSettings, source: CaptureSource, destination: URL, sessionID id: UUID) async throws {
        guard sessionID == nil else { throw RecordingError.invalid("A capture stream is already active.") }
        try settings.validate()
        sessionID = id; currentSource = source; started = false; finished = false; failure = nil; metadata = nil; cleanupWarning = nil
        captureStartHostTime = nil
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            let filter: SCContentFilter
            var crop: CaptureRegion?
            switch source {
            case .display(let displayID), .region(let displayID, _):
                guard let display = content.displays.first(where: { $0.displayID == displayID }) else { throw RecordingError.invalid("The selected display is no longer available. Refresh sources.") }
                let ownApps = content.applications.filter { $0.bundleIdentifier == "com.khanhpham.tutoframe" }
                filter = SCContentFilter(display: display, excludingApplications: ownApps, exceptingWindows: [])
                if case .region(_, let rect) = source { crop = rect }
            case .window(let windowID):
                guard let window = content.windows.first(where: { $0.windowID == windowID }) else { throw RecordingError.invalid("The selected window is no longer available. Refresh sources.") }
                filter = SCContentFilter(desktopIndependentWindow: window)
            }
            let rect = crop.map { CGRect(x: $0.x, y: $0.y, width: $0.width, height: $0.height) } ?? filter.contentRect
            guard rect.width >= 2, rect.height >= 2, rect.width.isFinite, rect.height.isFinite else { throw RecordingError.invalid("The selected source has invalid dimensions.") }
            if let crop {
                guard crop.x >= 0, crop.y >= 0, crop.x + crop.width <= filter.contentRect.width, crop.y + crop.height <= filter.contentRect.height else { throw RecordingError.invalid("Region no longer fits the selected display.") }
            }
            let pixels = try CaptureGeometry.fit(width: rect.width * Double(filter.pointPixelScale), height: rect.height * Double(filter.pointPixelScale), maximumWidth: settings.maximumWidth, maximumHeight: settings.maximumHeight)
            let configuration = SCStreamConfiguration()
            configuration.width = pixels.width; configuration.height = pixels.height
            configuration.captureResolution = .best
            configuration.pixelFormat = kCVPixelFormatType_32BGRA
            configuration.minimumFrameInterval = CMTime(value: 1, timescale: Int32(settings.framesPerSecond))
            configuration.queueDepth = 3
            configuration.showsCursor = settings.showCursor
            configuration.capturesAudio = settings.systemAudio
            configuration.captureMicrophone = settings.microphone
            configuration.microphoneCaptureDeviceID = microphoneID
            configuration.sampleRate = 48_000
            configuration.channelCount = 2
            configuration.excludesCurrentProcessAudio = true
            configuration.captureDynamicRange = .SDR
            configuration.colorSpaceName = CGColorSpace.itur_709
            // Window resize may downscale to the selected limit, but must never enlarge pixels.
            configuration.scalesToFit = false
            if crop != nil { configuration.sourceRect = rect }
            if settings.microphone {
                guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else { throw RecordingError.invalid("Allow microphone access or turn the microphone off.") }
                if let microphoneID {
                    let available = AVCaptureDevice.DiscoverySession(deviceTypes: [.microphone], mediaType: .audio, position: .unspecified).devices
                    guard available.contains(where: { $0.uniqueID == microphoneID }) else { throw RecordingError.invalid("The selected microphone disconnected.") }
                }
            }
            try fileSystem.createDirectory(destination, intermediate: true)
            let capacity = try fileSystem.availableCapacity(destination)
            guard let capacity, capacity >= 2_000_000_000 else { throw RecordingError.invalid("At least 2 GB of free space is required before recording.") }
            let name = "TutoFrame-\(Date().formatted(.iso8601).replacingOccurrences(of: ":", with: "-"))-\(id.uuidString.prefix(8))"
            let stagingDirectory = destination.appendingPathComponent(".TutoFrame-\(id.uuidString)", isDirectory: true)
            try fileSystem.createDirectory(stagingDirectory, intermediate: false)
            let temporary = stagingDirectory.appendingPathComponent("recording.mp4")
            stagingURL = temporary; finalURL = destination.appendingPathComponent(name + ".mp4")
            let outputConfiguration = SCRecordingOutputConfiguration()
            let codec: AVVideoCodecType = settings.codec == .hevc ? .hevc : .h264
            guard outputConfiguration.availableVideoCodecTypes.contains(codec), outputConfiguration.availableOutputFileTypes.contains(.mp4) else { throw RecordingError.invalid("This codec or MP4 container is unavailable on this Mac.") }
            outputConfiguration.outputURL = temporary
            outputConfiguration.videoCodecType = codec
            outputConfiguration.outputFileType = .mp4
            // Preserve Apple's default audio mixing. The explicit switch exists only in SDK 27+.
            let delegate = RecordingDelegate { [weak self] event in Task { await self?.receive(event, id: id) } }
            self.delegate = delegate
            let stream = SCStream(filter: filter, configuration: configuration, delegate: delegate)
            self.stream = stream
            let output = SCRecordingOutput(configuration: outputConfiguration, delegate: delegate)
            recordingOutput = output
            try stream.addRecordingOutput(output)
            if settings.webcam != nil { try stream.addStreamOutput(delegate, type: .screen, sampleHandlerQueue: timingQueue) }
            captureStopped = false
            armTimeout(id: id, seconds: 20)
            try await captureCommand(stream, starting: true)
            try await waitForStart()
            if settings.webcam != nil, captureStartHostTime == nil {
                try await withCheckedThrowingContinuation { timingWaiter = $0 }
            }
            timeout?.cancel(); timeout = nil
        } catch {
            let original = error.localizedDescription
            let retained = stagingURL?.deletingLastPathComponent().path
            var cleanup = ""
            if let stream, !captureStopped {
                do {
                    armTimeout(id: id, seconds: 10)
                    try await captureCommand(stream, starting: false)
                    captureStopped = true
                }
                catch { cleanup = " Stop also failed: \(error.localizedDescription)" }
            }
            if captureStopped { clearSession() }
            let recovery = retained.map { " Incomplete media, if any, remains at \($0)" } ?? ""
            throw RecordingError.invalid(original + cleanup + recovery)
        }
    }
    private func captureCommand(_ stream: SCStream, starting: Bool) async throws {
        let token = UUID()
        let session = sessionID
        commandID = token
        try await withCheckedThrowingContinuation { continuation in
            commandWaiter = continuation
            let completion: @Sendable ((any Error)?) -> Void = { [weak self] error in
                let message = error?.localizedDescription
                Task { await self?.completeCommand(token, session: session, starting: starting, error: message) }
            }
            if starting { stream.startCapture(completionHandler: completion) }
            else { stream.stopCapture(completionHandler: completion) }
        }
    }
    private func completeCommand(_ token: UUID, session: UUID?, starting: Bool, error: String?) {
        guard sessionID == session else { return }
        if !starting, error == nil { captureStopped = true }
        guard commandID == token else { return }
        commandID = nil
        let waiter = commandWaiter; commandWaiter = nil
        if let error { waiter?.resume(throwing: RecordingError.invalid(error)) }
        else { waiter?.resume() }
    }
    private func waitForStart() async throws {
        if let failure { throw RecordingError.invalid(failure) }
        if started { return }
        try await withCheckedThrowingContinuation { startWaiter = $0 }
    }
    private func waitForFinish() async throws {
        if let failure { throw RecordingError.invalid(failure) }
        if finished { return }
        try await withCheckedThrowingContinuation { finishWaiter = $0 }
    }
    private func armTimeout(id: UUID, seconds: UInt64) {
        timeout?.cancel()
        timeout = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: seconds * 1_000_000_000) }
            catch { return }
            await self?.receive(.failed("Recording operation timed out. Incomplete media has been preserved."), id: id)
        }
    }
    private func receive(_ event: RecordingEvent, id: UUID) {
        guard sessionID == id else { return }
        switch event {
        case .firstVideo(let seconds):
            guard abs(CMClockGetTime(CMClockGetHostTimeClock()).seconds - seconds) < 30 else {
                receive(.failed("Screen video timestamps could not be aligned with the host clock. Original media was preserved."), id: id)
                return
            }
            captureStartHostTime = seconds; timingWaiter?.resume(); timingWaiter = nil
        case .started:
            started = true; startWaiter?.resume(); startWaiter = nil
        case .finished:
            finished = true; finishWaiter?.resume(); finishWaiter = nil
        case .streamStopped(let message):
            captureStopped = true
            receive(.failed(message), id: id)
        case .failed(let message):
            failure = message
            commandWaiter?.resume(throwing: RecordingError.invalid(message)); commandWaiter = nil; commandID = nil
            startWaiter?.resume(throwing: RecordingError.invalid(message)); startWaiter = nil
            finishWaiter?.resume(throwing: RecordingError.invalid(message)); finishWaiter = nil
            timingWaiter?.resume(throwing: RecordingError.invalid(message)); timingWaiter = nil
        }
    }
    public func checkHealth() async throws {
        guard let source = currentSource, let stagingURL else { return }
        if let capacity = try fileSystem.availableCapacity(stagingURL.deletingLastPathComponent()), capacity < 500_000_000 {
            throw RecordingError.invalid("Disk space is low. Recording is being stopped to preserve media.")
        }
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        switch source {
        case .display(let id), .region(let id, _):
            guard content.displays.contains(where: { $0.displayID == id }) else { throw RecordingError.invalid("Selected display disconnected. Recording is being stopped.") }
        case .window(let id):
            guard content.windows.contains(where: { $0.windowID == id }) else { throw RecordingError.invalid("Selected window closed. Recording is being stopped.") }
        }
    }
    public func progress() -> (seconds: Double, bytes: Int, error: String?) {
        let duration = recordingOutput?.recordedDuration.seconds ?? 0
        return (duration.isFinite ? duration : 0, recordingOutput?.recordedFileSize ?? 0, failure)
    }
    public func requiresCleanup(sessionID id: UUID) -> Bool { sessionID == id && !captureStopped }
    public func stop(sessionID id: UUID) async throws -> URL {
        guard sessionID == id, let stream, let stagingURL, let finalURL else { throw RecordingError.invalid("No active recording to finalize.") }
        defer { if captureStopped { clearSession() } }
        armTimeout(id: id, seconds: 30)
        do {
            if !captureStopped {
                try await captureCommand(stream, starting: false)
                captureStopped = true
            }
            try await waitForFinish()
            let facts = try await validator.validate(stagingURL)
            let bytes = try fileSystem.fileSize(stagingURL)
            guard bytes > 0 else { throw RecordingError.invalid("Recording is empty; staging media has been retained.") }
            try fileSystem.move(stagingURL, to: finalURL)
            metadata = RecordingMetadata(url: finalURL, duration: facts.duration, bytes: Int64(bytes), width: facts.width, height: facts.height, audioTracks: facts.audioTracks)
            do { try fileSystem.removeEmptyDirectory(stagingURL.deletingLastPathComponent()) }
            catch { cleanupWarning = "Recording saved, but the empty staging folder could not be removed: \(error.localizedDescription)" }
            return finalURL
        } catch {
            throw RecordingError.invalid("\(error.localizedDescription)\nRecoverable media, if any: \(stagingURL.deletingLastPathComponent().path)")
        }
    }
    private func clearSession() {
        timeout?.cancel(); timeout = nil
        stream = nil; recordingOutput = nil; delegate = nil; sessionID = nil
        stagingURL = nil; finalURL = nil; currentSource = nil
    }
}
