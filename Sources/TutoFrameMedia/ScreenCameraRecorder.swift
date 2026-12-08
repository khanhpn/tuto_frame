import Foundation
import AVFoundation
import TutoFrameCore

/// Coordinates independent native recorders and publishes a merged tutorial only after validation.
public actor ScreenCameraRecorder: RecordingBackend {
    private let screen: DirectRecorder
    private let camera: CameraRecorder
    private let exporter: OverlayExporter
    private let store: CameraSessionStore
    private let validator: any MediaValidating
    private var id: UUID?
    private var webcam: WebcamSettings?
    private var manifest: CameraSessionManifest?
    private var screenURL: URL?
    private var cameraURL: URL?
    private var framesPerSecond = 30
    public private(set) var sourcesFolder: URL?
    public private(set) var metadata: RecordingMetadata?
    public private(set) var cleanupWarning: String?
    public private(set) var isExporting = false
    public var hasFinalizedSourceTracks: Bool { screenURL != nil && cameraURL != nil }
    public init(screen: DirectRecorder = DirectRecorder(), camera: CameraRecorder = CameraRecorder(), exporter: OverlayExporter = OverlayExporter(), store: CameraSessionStore = CameraSessionStore(), validator: any MediaValidating = NativeMediaValidator()) {
        self.screen = screen; self.camera = camera; self.exporter = exporter; self.store = store; self.validator = validator
    }
    public func setMicrophone(_ id: String?) async { await screen.setMicrophone(id) }
    public func start(settings: RecordingSettings, source: CaptureSource, destination: URL, sessionID: UUID) async throws {
        guard id == nil else { throw RecordingError.invalid("A recording or export is already active.") }
        id = sessionID; webcam = settings.webcam; metadata = nil; cleanupWarning = nil; screenURL = nil; cameraURL = nil; sourcesFolder = nil; manifest = nil
        framesPerSecond = settings.framesPerSecond
        do {
            if let webcam {
                let folder = try await store.create(in: destination, id: sessionID, overlay: webcam)
                sourcesFolder = folder; manifest = CameraSessionManifest(id: sessionID, overlay: webcam)
                try await camera.start(deviceID: webcam.deviceID, destination: folder.appendingPathComponent("media/camera.mov"), mirroredPreview: webcam.mirrored)
                try await screen.start(settings: settings, source: source, destination: folder.appendingPathComponent("media"), sessionID: sessionID)
            } else { try await screen.start(settings: settings, source: source, destination: destination, sessionID: sessionID) }
        } catch {
            var errors = [error.localizedDescription]
            if settings.webcam != nil, await camera.hasSession() {
                do { cameraURL = try await camera.stop() }
                catch { errors.append("Camera cleanup: \(error.localizedDescription)") }
            }
            let message = errors.joined(separator: "\n")
            await recordFailure(message)
            if !(await requiresCleanup(sessionID: sessionID)) { id = nil }
            throw RecordingError.invalid(message)
        }
    }
    public func requiresCleanup(sessionID: UUID) async -> Bool {
        let screenActive = await screen.requiresCleanup(sessionID: sessionID)
        let cameraActive = await camera.requiresCleanup()
        return screenActive || cameraActive
    }
    public func progress() async -> (seconds: Double, bytes: Int, error: String?) {
        let progress = await screen.progress()
        let cameraError = webcam == nil ? nil : await camera.error()
        return (progress.seconds, progress.bytes, progress.error ?? cameraError)
    }
    public func exportProgress() async -> Float { await exporter.progress() }
    public func previewSource() async -> CameraPreviewSource? { webcam == nil ? nil : await camera.previewSource }
    public func cancelOverlay() async { if isExporting { await exporter.cancel() } }
    public func checkHealth() async throws {
        try await screen.checkHealth()
        if webcam != nil { try await camera.checkHealth() }
    }
    private func stopScreen(_ id: UUID) async -> Result<URL, RecordingError> {
        if let screenURL { return .success(screenURL) }
        do { return .success(try await screen.stop(sessionID: id)) }
        catch { return .failure(.invalid(error.localizedDescription)) }
    }
    private func stopCamera() async -> Result<URL, RecordingError> {
        if let cameraURL { return .success(cameraURL) }
        do { return .success(try await camera.stop()) }
        catch { return .failure(.invalid(error.localizedDescription)) }
    }
    public func stop(sessionID: UUID) async throws -> URL {
        guard id == sessionID else { throw RecordingError.invalid("This recording session is no longer active.") }
        if webcam == nil {
            do {
                let url = try await screen.stop(sessionID: sessionID)
                metadata = await screen.metadata; cleanupWarning = await screen.cleanupWarning
                id = nil; return url
            } catch {
                if !(await requiresCleanup(sessionID: sessionID)) { id = nil }
                throw error
            }
        }
        guard let webcam, let sourcesFolder else { throw RecordingError.invalid("Camera session storage is missing.") }
        do {
            // Both stop commands are issued regardless of the other recorder's result.
            async let screenResult = stopScreen(sessionID)
            async let cameraResult = stopCamera()
            let results = await (screenResult, cameraResult)
            var errors: [String] = []
            switch results.0 { case .success(let url): screenURL = url; case .failure(let error): errors.append("Screen: \(error.localizedDescription)") }
            switch results.1 { case .success(let url): cameraURL = url; case .failure(let error): errors.append("Camera: \(error.localizedDescription)") }
            guard errors.isEmpty, let screenURL, let cameraURL else { throw RecordingError.invalid(errors.joined(separator: "\n")) }
            guard let screenHost = await screen.captureStartHostTime, let cameraHost = await camera.startHostTime else { throw RecordingError.invalid("Native synchronization timestamps are missing. Source tracks were retained.") }
            let screenOrigin = try await fileOrigin(screenURL, firstHostTime: screenHost)
            let cameraOrigin = try await fileOrigin(cameraURL, firstHostTime: cameraHost)
            manifest?.screen = "media/" + screenURL.lastPathComponent
            manifest?.camera = "media/camera.mov"
            manifest?.screenStart = screenOrigin; manifest?.cameraStart = cameraOrigin
            manifest?.state = "sourcesReady"
            if let manifest { try await store.save(manifest, in: sourcesFolder) }
            let merged = sourcesFolder.appendingPathComponent("exports/tutorial.mp4")
            isExporting = true
            defer { isExporting = false }
            let result = try await exporter.export(OverlayExportRequest(screenURL: screenURL, cameraURL: cameraURL, screenStart: screenOrigin, cameraStart: cameraOrigin, settings: webcam, destination: merged, framesPerSecond: framesPerSecond))
            let facts = try await validator.validate(result)
            let bytes = try result.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            metadata = RecordingMetadata(url: result, duration: facts.duration, bytes: Int64(bytes), width: facts.width, height: facts.height, audioTracks: facts.audioTracks)
            manifest?.export = "exports/tutorial.mp4"; manifest?.state = "completed"
            if let manifest { try await store.save(manifest, in: sourcesFolder) }
            cleanupWarning = await screen.cleanupWarning
            id = nil
            return result
        } catch {
            let cancelled = error is CancellationError
            await recordFailure(cancelled ? "Overlay export cancelled; finalized source tracks are intact." : error.localizedDescription)
            if !(await requiresCleanup(sessionID: sessionID)) { id = nil }
            if cancelled { throw CancellationError() }
            throw RecordingError.invalid("\(error.localizedDescription)\nOriginal screen/camera tracks remain at \(sourcesFolder.path)")
        }
    }
    private func fileOrigin(_ url: URL, firstHostTime: Double) async throws -> Double {
        guard let track = try await AVURLAsset(url: url).loadTracks(withMediaType: .video).first else { throw RecordingError.invalid("Video synchronization track is missing.") }
        let start = try await track.load(.timeRange).start.seconds
        guard start.isFinite else { throw RecordingError.invalid("Invalid video track start timestamp.") }
        return firstHostTime - start
    }
    private func recordFailure(_ error: String) async {
        guard let sourcesFolder else { return }
        manifest?.state = "failed"; manifest?.error = error
        if let screenURL { manifest?.screen = "media/" + screenURL.lastPathComponent }
        if let cameraURL { manifest?.camera = "media/" + cameraURL.lastPathComponent }
        if let manifest {
            do { try await store.save(manifest, in: sourcesFolder) }
            catch { cleanupWarning = "Source files are retained, but the session manifest could not be saved: \(error.localizedDescription)" }
        }
    }
}
