import Foundation
import AVFoundation
import CoreGraphics
import TutoFrameCore

public struct OverlayExportRequest: Sendable {
    public let screenURL: URL
    public let cameraURL: URL
    public let screenStart: Double
    public let cameraStart: Double
    public let settings: WebcamSettings
    public let destination: URL
    public let framesPerSecond: Int
    public init(screenURL: URL, cameraURL: URL, screenStart: Double, cameraStart: Double, settings: WebcamSettings, destination: URL, framesPerSecond: Int = 30) {
        self.screenURL = screenURL; self.cameraURL = cameraURL; self.screenStart = screenStart; self.cameraStart = cameraStart; self.settings = settings; self.destination = destination
        self.framesPerSecond = framesPerSecond
    }
}
public actor OverlayExporter {
    private var exporter: AVAssetExportSession?
    private var operation: UUID?
    private var cancelled = false
    private var fraction: Float = 0
    private let validator: any MediaValidating
    public init(validator: any MediaValidating = NativeMediaValidator()) { self.validator = validator }
    public func progress() -> Float { fraction }
    public func cancel() { cancelled = true; exporter?.cancelExport() }
    public func export(_ request: OverlayExportRequest) async throws -> URL {
        guard operation == nil else { throw RecordingError.invalid("An overlay export is already running.") }
        operation = UUID(); cancelled = false; fraction = 0
        defer { operation = nil }
        try request.settings.validate()
        guard [24, 30, 60].contains(request.framesPerSecond) else { throw RecordingError.invalid("Invalid export frame rate.") }
        guard !FileManager.default.fileExists(atPath: request.destination.path) else { throw RecordingError.invalid("Export destination already exists; it was not overwritten.") }
        let screen = AVURLAsset(url: request.screenURL), camera = AVURLAsset(url: request.cameraURL)
        guard let sourceVideo = try await screen.loadTracks(withMediaType: .video).first,
              let cameraVideo = try await camera.loadTracks(withMediaType: .video).first else { throw RecordingError.invalid("Both source videos are required for overlay export.") }
        let screenDuration = try await screen.load(.duration)
        let cameraDuration = try await camera.load(.duration)
        let alignment = try CameraAlignment.make(screenStart: request.screenStart, cameraStart: request.cameraStart, screenDuration: screenDuration.seconds, cameraDuration: cameraDuration.seconds)
        let composition = AVMutableComposition()
        guard let screenTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
              let cameraTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else { throw RecordingError.invalid("Could not allocate composition tracks.") }
        try screenTrack.insertTimeRange(CMTimeRange(start: .zero, duration: screenDuration), of: sourceVideo, at: .zero)
        let sourceStart = CMTime(seconds: alignment.sourceStart, preferredTimescale: 60_000)
        let timelineStart = CMTime(seconds: alignment.timelineStart, preferredTimescale: 60_000)
        let overlayDuration = CMTime(seconds: alignment.duration, preferredTimescale: 60_000)
        try cameraTrack.insertTimeRange(CMTimeRange(start: sourceStart, duration: overlayDuration), of: cameraVideo, at: timelineStart)
        let audioSources = try await screen.loadTracks(withMediaType: .audio)
        var audioParameters: [AVMutableAudioMixInputParameters] = []
        for audioSource in audioSources {
            guard let audio = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else { throw RecordingError.invalid("Could not preserve screen audio.") }
            let audioRange = try await audioSource.load(.timeRange)
            let usable = CMTimeRangeGetIntersection(audioRange, otherRange: CMTimeRange(start: .zero, duration: screenDuration))
            if usable.duration > .zero { try audio.insertTimeRange(usable, of: audioSource, at: usable.start) }
            let parameters = AVMutableAudioMixInputParameters(track: audio)
            parameters.setVolume(1 / Float(max(1, audioSources.count)), at: .zero)
            audioParameters.append(parameters)
        }
        let screenSize = try await sourceVideo.load(.naturalSize)
        let screenTransform = try await sourceVideo.load(.preferredTransform)
        let screenBounds = CGRect(origin: .zero, size: screenSize).applying(screenTransform)
        let canvas = CGSize(width: abs(screenBounds.width), height: abs(screenBounds.height))
        let cameraSize = try await cameraVideo.load(.naturalSize)
        let cameraTransform = try await cameraVideo.load(.preferredTransform)
        let cameraBounds = CGRect(origin: .zero, size: cameraSize).applying(cameraTransform)
        let rect = try WebcamLayout.rect(canvasWidth: canvas.width, canvasHeight: canvas.height, cameraWidth: abs(cameraBounds.width), cameraHeight: abs(cameraBounds.height), widthFraction: request.settings.widthFraction, corner: request.settings.corner)
        let base = screenTransform.concatenating(CGAffineTransform(translationX: -screenBounds.minX, y: -screenBounds.minY))
        var cameraPlacement = cameraTransform.concatenating(CGAffineTransform(translationX: -cameraBounds.minX, y: -cameraBounds.minY))
        if request.settings.mirrored {
            cameraPlacement = cameraPlacement.concatenating(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: abs(cameraBounds.width), ty: 0))
        }
        cameraPlacement = cameraPlacement.concatenating(CGAffineTransform(scaleX: rect.width / abs(cameraBounds.width), y: rect.height / abs(cameraBounds.height)))
            .concatenating(CGAffineTransform(translationX: rect.x, y: rect.y))
        let background = AVMutableVideoCompositionLayerInstruction(assetTrack: screenTrack)
        background.setTransform(base, at: .zero)
        let foreground = AVMutableVideoCompositionLayerInstruction(assetTrack: cameraTrack)
        foreground.setTransform(cameraPlacement, at: .zero)
        if timelineStart > .zero { foreground.setOpacity(0, at: .zero); foreground.setOpacity(1, at: timelineStart) }
        foreground.setOpacity(0, at: CMTimeAdd(timelineStart, overlayDuration))
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: screenDuration)
        instruction.layerInstructions = [foreground, background]
        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = canvas
        videoComposition.frameDuration = CMTime(value: 1, timescale: Int32(request.framesPerSecond))
        videoComposition.instructions = [instruction]
        guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality), exporter.supportedFileTypes.contains(.mp4) else { throw RecordingError.invalid("Native MP4 overlay export is unavailable.") }
        self.exporter = exporter
        let monitor = Task {
            for await state in exporter.states(updateInterval: 0.25) {
                if Task.isCancelled { return }
                if case .exporting(let progress) = state { fraction = Float(progress.fractionCompleted) }
            }
        }
        let temporary = request.destination.deletingLastPathComponent().appendingPathComponent(".overlay-\(UUID().uuidString).mp4")
        defer { monitor.cancel(); self.exporter = nil }
        exporter.videoComposition = videoComposition
        if !audioParameters.isEmpty {
            let mix = AVMutableAudioMix(); mix.inputParameters = audioParameters
            exporter.audioMix = mix
        }
        do {
            try Task.checkCancellation()
            if cancelled { throw CancellationError() }
            try await exporter.export(to: temporary, as: .mp4)
            let rendered = try await validator.validate(temporary)
            guard abs(rendered.duration - screenDuration.seconds) <= max(0.1, 2 / Double(request.framesPerSecond)),
                  abs(rendered.width - canvas.width) < 1, abs(rendered.height - canvas.height) < 1,
                  rendered.audioTracks == (audioParameters.isEmpty ? 0 : 1) else {
                throw RecordingError.invalid("Overlay output duration, dimensions or audio mix did not match the source. Original tracks were preserved.")
            }
            try Task.checkCancellation()
            if cancelled { throw CancellationError() }
            try FileManager.default.moveItem(at: temporary, to: request.destination)
            fraction = 1
            return request.destination
        } catch {
            if FileManager.default.fileExists(atPath: temporary.path) {
                do { try FileManager.default.removeItem(at: temporary) }
                catch { throw RecordingError.invalid("Export failed and its temporary file could not be removed: \(error.localizedDescription). Source tracks are intact.") }
            }
            throw error
        }
    }
}
