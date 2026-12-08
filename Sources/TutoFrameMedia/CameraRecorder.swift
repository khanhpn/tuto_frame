import Foundation
import AVFoundation
import CoreMedia
import TutoFrameCore

public struct CameraDescriptor: Identifiable, Sendable { public let id: String; public let title: String }
/// Apple can report a stop condition while explicitly marking the movie playable.
/// Only the native success flag permits validation to continue; real/unknown errors stay fatal.
enum CameraFileCompletion {
    static func failureDescription(_ error: (any Error)?) -> String? {
        guard let error else { return nil }
        let native = error as NSError
        if native.domain == AVFoundationErrorDomain,
           (native.userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? NSNumber)?.boolValue == true { return nil }
        return "\(native.localizedDescription) (\(native.domain), \(native.code))"
    }
}
private enum CameraEvent: Sendable { case started(CMTime), finished(String?) }
private final class CameraDelegate: NSObject, AVCaptureFileOutputRecordingDelegate, Sendable {
    let receive: @Sendable (CameraEvent) -> Void
    init(receive: @escaping @Sendable (CameraEvent) -> Void) { self.receive = receive }
    @available(macOS 15.2, *)
    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, startPTS: CMTime, from connections: [AVCaptureConnection]) { receive(.started(startPTS)) }
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: (any Error)?) { receive(.finished(CameraFileCompletion.failureDescription(error))) }
}

/// Owns session configuration and synchronous device operations off the main actor.
/// Only scalar timestamp/error events leave the native delegate; no media buffers cross actors.
public actor CameraRecorder {
    private var session: AVCaptureSession?
    private var output: AVCaptureMovieFileOutput?
    private var delegate: CameraDelegate?
    private var token: UUID?
    private var started = false
    private var finished = false
    private var stopRequested = false
    private var failure: String?
    private var startWaiter: CheckedContinuation<Void, any Error>?
    private var finishWaiter: CheckedContinuation<Void, any Error>?
    private var timeout: Task<Void, Never>?
    private var temporary: URL?
    private var destination: URL?
    public private(set) var startHostTime: Double?
    public private(set) var previewSource: CameraPreviewSource?
    private let validator: any MediaValidating
    public init(validator: any MediaValidating = NativeMediaValidator()) { self.validator = validator }
    public static func devices() -> [CameraDescriptor] {
        AVCaptureDevice.DiscoverySession(deviceTypes: [.builtInWideAngleCamera, .external], mediaType: .video, position: .unspecified).devices.map { CameraDescriptor(id: $0.uniqueID, title: $0.localizedName) }
    }
    public func start(deviceID: String, destination: URL, mirroredPreview: Bool = false) async throws {
        guard #available(macOS 15.2, *) else { throw RecordingError.invalid("Screen + webcam requires macOS 15.2 or later for native synchronized timestamps.") }
        guard token == nil else { throw RecordingError.invalid("Camera session is already active.") }
        guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else { throw RecordingError.invalid("Allow Camera access before enabling webcam recording.") }
        let devices = AVCaptureDevice.DiscoverySession(deviceTypes: [.builtInWideAngleCamera, .external], mediaType: .video, position: .unspecified).devices
        guard let device = devices.first(where: { $0.uniqueID == deviceID }), device.isConnected else { throw RecordingError.invalid("Selected camera is no longer connected.") }
        guard !FileManager.default.fileExists(atPath: destination.path) else { throw RecordingError.invalid("Camera destination already exists; no media was overwritten.") }
        let id = UUID(); token = id; started = false; finished = false; stopRequested = false; failure = nil; startHostTime = nil
        let temporary = destination.deletingLastPathComponent().appendingPathComponent(".camera-\(id.uuidString).mov")
        self.temporary = temporary; self.destination = destination
        do {
            let session = AVCaptureSession()
            let input = try AVCaptureDeviceInput(device: device)
            let output = AVCaptureMovieFileOutput()
            session.beginConfiguration()
            if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
            guard session.canAddInput(input), session.canAddOutput(output) else {
                session.commitConfiguration()
                throw RecordingError.invalid("Camera capture configuration is unsupported.")
            }
            // Connect video explicitly; a multi-function camera must never add an audio track.
            session.addInputWithNoConnections(input); session.addOutputWithNoConnections(output)
            guard let videoPort = input.ports.first(where: { $0.mediaType == .video }) else {
                session.commitConfiguration()
                throw RecordingError.invalid("Selected camera has no video port.")
            }
            let videoConnection = AVCaptureConnection(inputPorts: [videoPort], output: output)
            guard session.canAddConnection(videoConnection) else {
                session.commitConfiguration()
                throw RecordingError.invalid("Camera video connection is unsupported.")
            }
            session.addConnection(videoConnection)
            let previewLayer = AVCaptureVideoPreviewLayer(sessionWithNoConnection: session)
            previewLayer.videoGravity = .resizeAspectFill
            let previewConnection = AVCaptureConnection(inputPort: videoPort, videoPreviewLayer: previewLayer)
            guard session.canAddConnection(previewConnection) else {
                session.commitConfiguration()
                throw RecordingError.invalid("A native live camera preview connection is unavailable.")
            }
            session.addConnection(previewConnection)
            if previewConnection.isVideoMirroringSupported {
                previewConnection.automaticallyAdjustsVideoMirroring = false; previewConnection.isVideoMirrored = false
            }
            session.commitConfiguration()
            let dimensions = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
            previewSource = CameraPreviewSource(layer: previewLayer, sourceSize: CGSize(width: Int(dimensions.width), height: Int(dimensions.height)), mirrored: mirroredPreview)
            // The independent source is unmirrored. Mirroring is a non-destructive export option.
            if let connection = output.connection(with: .video), connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false; connection.isVideoMirrored = false
            }
            self.session = session; self.output = output
            let delegate = CameraDelegate { [weak self] event in Task { await self?.receive(event, token: id) } }
            self.delegate = delegate
            session.startRunning()
            guard session.isRunning, session.synchronizationClock != nil else { throw RecordingError.invalid("Camera did not start or has no synchronization clock.") }
            armTimeout(id: id, seconds: 20)
            output.startRecording(to: temporary, recordingDelegate: delegate)
            try await waitForStart()
            timeout?.cancel(); timeout = nil
        } catch {
            if let output, output.isRecording { output.stopRecording() }
            session?.stopRunning()
            if session?.isRunning != true { clear() }
            throw RecordingError.invalid("\(error.localizedDescription)\nCamera staging, if any: \(temporary.path)")
        }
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
    private func receive(_ event: CameraEvent, token id: UUID) {
        guard token == id else { return }
        switch event {
        case .started(let pts):
            guard let clock = session?.synchronizationClock else { fail("Camera clock became unavailable."); return }
            let host = CMSyncConvertTime(pts, from: clock, to: CMClockGetHostTimeClock())
            guard host.isValid, host.isNumeric, host.seconds.isFinite else { fail("Camera timestamp could not be synchronized."); return }
            startHostTime = host.seconds; started = true
            startWaiter?.resume(); startWaiter = nil
        case .finished(let error):
            finished = true
            if let error { fail(error) }
            else if !stopRequested { fail("Camera stopped unexpectedly. Screen recording is being stopped to preserve synchronization.") }
            else { finishWaiter?.resume(); finishWaiter = nil }
        }
    }
    private func fail(_ message: String) {
        failure = message
        startWaiter?.resume(throwing: RecordingError.invalid(message)); startWaiter = nil
        finishWaiter?.resume(throwing: RecordingError.invalid(message)); finishWaiter = nil
    }
    private func armTimeout(id: UUID, seconds: UInt64) {
        timeout?.cancel()
        timeout = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: seconds * 1_000_000_000) } catch { return }
            await self?.expire(id)
        }
    }
    private func expire(_ id: UUID) { guard token == id else { return }; fail("Camera operation timed out. Incomplete camera media was preserved.") }
    public func requiresCleanup() -> Bool { session?.isRunning == true }
    public func hasSession() -> Bool { token != nil }
    public func checkHealth() throws {
        if let failure { throw RecordingError.invalid(failure) }
        guard session?.isRunning == true, output?.isRecording == true else { throw RecordingError.invalid("Camera disconnected or capture was interrupted.") }
    }
    public func error() -> String? { failure }
    public func stop() async throws -> URL {
        guard let token, let temporary, let destination else { throw RecordingError.invalid("No camera recording is active.") }
        stopRequested = true
        armTimeout(id: token, seconds: 30)
        if output?.isRecording == true { output?.stopRecording() }
        // Keep capture alive until the file delegate has drained pending samples.
        // Teardown must also run when waiting times out or reports a genuine failure.
        defer {
            session?.stopRunning()
            if session?.isRunning != true { clear() }
        }
        try await waitForFinish()
        session?.stopRunning()
        if session?.isRunning != true { previewSource = nil }
        let facts = try await validator.validate(temporary)
        guard facts.audioTracks == 0 else { throw RecordingError.invalid("Camera output unexpectedly contains audio. The file was retained for inspection.") }
        try FileManager.default.moveItem(at: temporary, to: destination)
        return destination
    }
    private func clear() {
        timeout?.cancel(); timeout = nil
        session = nil; output = nil; delegate = nil; token = nil; temporary = nil; destination = nil
        previewSource = nil
    }
}
