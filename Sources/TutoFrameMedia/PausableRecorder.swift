import Foundation
import TutoFrameCore

public protocol CaptureSegment: RecordingBackend {
    var metadata: RecordingMetadata? { get async }
    var cleanupWarning: String? { get async }
    var isExporting: Bool { get async }
    var hasFinalizedSourceTracks: Bool { get async }
    func setMicrophone(_ id: String?) async
    func progress() async -> (seconds: Double, bytes: Int, error: String?)
    func exportProgress() async -> Float
    func previewSource() async -> CameraPreviewSource?
    func checkHealth() async throws
    func cancelOverlay() async
}
extension ScreenCameraRecorder: CaptureSegment {}

/// Pause finalizes both screen/audio and camera. Resume starts a fresh synchronized
/// segment; joining finalized outputs removes paused wall-clock time without retiming buffers.
public actor PausableRecorder: RecordingBackend {
    private let makeSegment: @Sendable () -> any CaptureSegment
    private let joiner: any SegmentJoining
    private let validator: any MediaValidating
    private var active: (any CaptureSegment)?
    private var id: UUID?
    private var segmentID: UUID?
    private var settings: RecordingSettings?
    private var source: CaptureSource?
    private var microphone: String?
    private var completed: [URL] = []
    private var completedSeconds: Double = 0
    private var completedBytes = 0
    private var segmentStop: Task<URL, any Error>?
    private var stopOperation: UUID?
    public private(set) var isPaused = false
    public private(set) var metadata: RecordingMetadata?
    public private(set) var sourcesFolder: URL?
    public private(set) var cleanupWarning: String?
    public var isExporting: Bool { get async { await active?.isExporting ?? false } }
    public var hasFinalizedSourceTracks: Bool {
        get async {
            if !completed.isEmpty { return true }
            return await active?.hasFinalizedSourceTracks ?? false
        }
    }
    public init(makeSegment: @escaping @Sendable () -> any CaptureSegment = { ScreenCameraRecorder() }, joiner: any SegmentJoining = NativeSegmentJoiner(), validator: any MediaValidating = NativeMediaValidator()) {
        self.makeSegment = makeSegment; self.joiner = joiner; self.validator = validator
    }
    public func setMicrophone(_ id: String?) { microphone = id }
    public func start(settings: RecordingSettings, source: CaptureSource, destination: URL, sessionID: UUID) async throws {
        guard id == nil else { throw RecordingError.invalid("A recording session is already active.") }
        let fm = FileManager.default
        try fm.createDirectory(at: destination, withIntermediateDirectories: true)
        let folder = destination.appendingPathComponent("TutoFrame-\(sessionID.uuidString).tutoframe")
        guard !fm.fileExists(atPath: folder.path) else { throw RecordingError.invalid("The recording folder already exists; it was not overwritten.") }
        try fm.createDirectory(at: folder, withIntermediateDirectories: false)
        try fm.createDirectory(at: folder.appendingPathComponent("media"), withIntermediateDirectories: false)
        try fm.createDirectory(at: folder.appendingPathComponent("exports"), withIntermediateDirectories: false)
        id = sessionID; self.settings = settings; self.source = source; sourcesFolder = folder
        completed = []; completedSeconds = 0; completedBytes = 0; metadata = nil; cleanupWarning = nil; isPaused = false
        do { try await startSegment(); try saveJournal(state: "recording") }
        catch {
            if !(await requiresCleanup(sessionID: sessionID)) { id = nil }
            throw error
        }
    }
    private func startSegment() async throws {
        guard let settings, let source, let folder = sourcesFolder else { throw RecordingError.invalid("The recording session is missing.") }
        let backend = makeSegment(), token = UUID()
        let destination = folder.appendingPathComponent("media/segment-\(completed.count + 1)")
        active = backend; segmentID = token; segmentStop = nil; stopOperation = nil
        await backend.setMicrophone(microphone)
        do { try await backend.start(settings: settings, source: source, destination: destination, sessionID: token) }
        catch {
            if !(await backend.requiresCleanup(sessionID: token)) {
                if segmentID == token { active = nil; segmentID = nil; segmentStop = nil; stopOperation = nil }
            }
            throw error
        }
    }
    private func finishSegment() async throws {
        guard let active, let segmentID else { return }
        let task: Task<URL, any Error>
        let operation: UUID
        if let segmentStop, let stopOperation { task = segmentStop; operation = stopOperation }
        else {
            operation = UUID()
            task = Task { try await active.stop(sessionID: segmentID) }
            segmentStop = task; stopOperation = operation
        }
        let url: URL
        do { url = try await task.value }
        catch {
            // A failed ambiguous Stop must be retryable. Retain terminal failures
            // (including cancelled exports) only when capture is confirmed stopped.
            let needsCleanup = await active.requiresCleanup(sessionID: segmentID)
            if needsCleanup, self.segmentID == segmentID, stopOperation == operation {
                self.segmentStop = nil; stopOperation = nil
            }
            throw error
        }
        // Validation can suspend. Recheck identity after every awaited operation
        // so simultaneous pause/stop calls cannot commit the same segment twice.
        let facts = try await validator.validate(url)
        let bytes = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        let warning = await active.cleanupWarning
        if self.segmentID == segmentID {
            completed.append(url); completedSeconds += facts.duration; completedBytes += bytes
            cleanupWarning = warning
            self.active = nil; self.segmentID = nil; self.segmentStop = nil; self.stopOperation = nil
            isPaused = true
            try saveJournal(state: "sourcesReady")
        }
    }
    public func pause() async throws {
        guard let session = id, !isPaused else { return }
        try await finishSegment()
        guard id == session else { return }
        isPaused = true; try saveJournal(state: "paused")
    }
    public func resume() async throws {
        guard id != nil, isPaused else { return }
        guard active == nil else { throw RecordingError.invalid("The previous segment could not be finalized. Stop to preserve its source files before starting again.") }
        try await startSegment()
        isPaused = false; try saveJournal(state: "recording")
    }
    public func stop(sessionID: UUID) async throws -> URL {
        guard id == sessionID, let folder = sourcesFolder else { throw RecordingError.invalid("The recording session is no longer active.") }
        do {
            try await finishSegment()
            let output = try await joiner.join(completed, destination: folder.appendingPathComponent("exports/tutorial.mp4"))
            let facts = try await validator.validate(output)
            let bytes = try output.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            metadata = RecordingMetadata(url: output, duration: facts.duration, bytes: Int64(bytes), width: facts.width, height: facts.height, audioTracks: facts.audioTracks)
            try saveJournal(state: "completed", output: output)
            id = nil; isPaused = false
            return output
        } catch {
            try? saveJournal(state: "failed")
            if !(await requiresCleanup(sessionID: sessionID)) { id = nil }
            if error is CancellationError { throw CancellationError() }
            throw RecordingError.invalid("\(error.localizedDescription)\nOriginal recording segments were retained at \(folder.path)")
        }
    }
    public func requiresCleanup(sessionID: UUID) async -> Bool {
        guard id == sessionID, let segmentID else { return false }
        return await active?.requiresCleanup(sessionID: segmentID) ?? false
    }
    public func progress() async -> (seconds: Double, bytes: Int, error: String?) {
        let current = await active?.progress() ?? (seconds: 0, bytes: 0, error: nil)
        return (completedSeconds + current.seconds, completedBytes + current.bytes, current.error)
    }
    public func exportProgress() async -> Float { await active?.exportProgress() ?? 0 }
    public func previewSource() async -> CameraPreviewSource? { await active?.previewSource() }
    public func checkHealth() async throws { if !isPaused { try await active?.checkHealth() } }
    public func cancelOverlay() async { await active?.cancelOverlay() }
    private func saveJournal(state: String, output: URL? = nil) throws {
        guard let folder = sourcesFolder, let id else { return }
        let relative: (URL) -> String = { String($0.path.dropFirst(folder.path.count + 1)) }
        var journal: [String: Any] = ["schemaVersion": 2, "kind": "segmentedRecording", "id": id.uuidString, "state": state, "segments": completed.map(relative)]
        if let output { journal["export"] = relative(output) }
        try JSONSerialization.data(withJSONObject: journal, options: [.prettyPrinted, .sortedKeys]).write(to: folder.appendingPathComponent("manifest.json"), options: .atomic)
    }
}
