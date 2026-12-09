import Foundation
import Testing
import TutoFrameCore
@testable import TutoFrameMedia

private struct SegmentValidatorFixture: MediaValidating {
    func validate(_ url: URL) async throws -> MediaFacts {
        guard FileManager.default.fileExists(atPath: url.path) else { throw RecordingError.invalid("Missing fixture") }
        return MediaFacts(duration: 2, width: 100, height: 50, audioTracks: 0)
    }
}
private actor SegmentCaptureFixture: CaptureSegment {
    var starts = 0, stops = 0
    var running = false
    var output: URL?
    var failActiveStop = false
    func failNextActiveStop() { failActiveStop = true }
    var failStart = false
    var cancelStop = false
    func failNextStart() { failStart = true }
    func cancelNextStop() { cancelStop = true }
    var metadata: RecordingMetadata? { nil }
    var cleanupWarning: String? { nil }
    var isExporting: Bool { false }
    var hasFinalizedSourceTracks: Bool { !running && output != nil }
    func setMicrophone(_ id: String?) {}
    func start(settings: RecordingSettings, source: CaptureSource, destination: URL, sessionID: UUID) async throws {
        #expect(!running)
        if failStart { failStart = false; throw RecordingError.invalid("Fixture setup failure") }
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        let url = destination.appendingPathComponent("fixture-only.mp4")
        try Data("test-only segment \(starts)".utf8).write(to: url)
        output = url; starts += 1; running = true
    }
    func stop(sessionID: UUID) async throws -> URL {
        stops += 1
        if failActiveStop { failActiveStop = false; throw RecordingError.invalid("Fixture stop unconfirmed") }
        running = false
        if cancelStop { cancelStop = false; throw CancellationError() }
        return try #require(output)
    }
    func requiresCleanup(sessionID: UUID) -> Bool { running }
    func progress() -> (seconds: Double, bytes: Int, error: String?) { (running ? 1 : 0, running ? 10 : 0, nil) }
    func exportProgress() -> Float { 0 }
    func previewSource() -> CameraPreviewSource? { nil }
    func checkHealth() throws { #expect(running) }
    func cancelOverlay() {}
}
private actor SegmentJoinFixture: SegmentJoining {
    var count = 0
    func join(_ sources: [URL], destination: URL) async throws -> URL {
        count = sources.count
        if sources.count == 1 { return sources[0] }
        try Data("test-only joined output".utf8).write(to: destination)
        return destination
    }
}
@Test func pauseStopsCaptureAndResumeCreatesIndependentSegments() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let capture = SegmentCaptureFixture(), joiner = SegmentJoinFixture()
    let backend = PausableRecorder(makeSegment: { capture }, joiner: joiner, validator: SegmentValidatorFixture())
    let id = UUID()
    try await backend.start(settings: RecordingSettings(), source: .display(1), destination: root, sessionID: id)
    #expect(await capture.running)
    try await backend.pause()
    #expect(await backend.isPaused)
    #expect(!(await capture.running))
    #expect(!(await backend.requiresCleanup(sessionID: id)))
    #expect(await backend.progress().seconds == 2)
    try await backend.pause()
    #expect(await capture.stops == 1)
    try await backend.resume()
    #expect(await capture.starts == 2)
    #expect(await capture.running)
    _ = try await backend.stop(sessionID: id)
    #expect(await capture.stops == 2)
    #expect(await joiner.count == 2)
    let folder = try #require(await backend.sourcesFolder)
    let journal = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: folder.appendingPathComponent("manifest.json"))) as? [String: Any])
    let segments = try #require(journal["segments"] as? [String])
    #expect(segments.count == 2)
    for path in segments { #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent(path).path)) }
}
@Test func stoppingWhilePausedDoesNotRestartCapture() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let capture = SegmentCaptureFixture(), joiner = SegmentJoinFixture()
    let backend = PausableRecorder(makeSegment: { capture }, joiner: joiner, validator: SegmentValidatorFixture())
    let id = UUID()
    try await backend.start(settings: RecordingSettings(), source: .display(1), destination: root, sessionID: id)
    try await backend.pause()
    _ = try await backend.stop(sessionID: id)
    #expect(await capture.starts == 1)
    #expect(await capture.stops == 1)
    #expect(await joiner.count == 1)
    #expect(!(await backend.isPaused))
}

@Test func failedResumeStillAllowsSavingPreviousCompletedSegment() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let capture = SegmentCaptureFixture(), joiner = SegmentJoinFixture()
    let backend = PausableRecorder(makeSegment: { capture }, joiner: joiner, validator: SegmentValidatorFixture())
    let id = UUID()
    try await backend.start(settings: RecordingSettings(), source: .display(1), destination: root, sessionID: id)
    try await backend.pause()
    await capture.failNextStart()
    do { try await backend.resume(); Issue.record("Failed resume was accepted") } catch {}
    #expect(await backend.isPaused)
    #expect(!(await backend.requiresCleanup(sessionID: id)))
    let output = try await backend.stop(sessionID: id)
    #expect(FileManager.default.fileExists(atPath: output.path))
    #expect(await capture.stops == 1)
    #expect(await joiner.count == 1)
}
@Test func journalFailureDoesNotClaimCaptureIsStillRunning() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let capture = SegmentCaptureFixture()
    let backend = PausableRecorder(makeSegment: { capture }, joiner: SegmentJoinFixture(), validator: SegmentValidatorFixture())
    let id = UUID()
    try await backend.start(settings: RecordingSettings(), source: .display(1), destination: root, sessionID: id)
    let folder = try #require(await backend.sourcesFolder), journal = folder.appendingPathComponent("manifest.json")
    try FileManager.default.removeItem(at: journal)
    try FileManager.default.createDirectory(at: journal, withIntermediateDirectories: false)
    do { try await backend.pause(); Issue.record("Fixture journal fault did not fail") } catch {}
    #expect(await backend.isPaused)
    #expect(!(await capture.running))
    try FileManager.default.removeItem(at: journal)
    _ = try await backend.stop(sessionID: id)
    #expect(await capture.stops == 1)
}
@Test func cancelledSegmentPreservesCancellationAndSourceState() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let capture = SegmentCaptureFixture()
    let backend = PausableRecorder(makeSegment: { capture }, joiner: SegmentJoinFixture(), validator: SegmentValidatorFixture())
    let id = UUID()
    try await backend.start(settings: RecordingSettings(), source: .display(1), destination: root, sessionID: id)
    await capture.cancelNextStop()
    do { _ = try await backend.stop(sessionID: id); Issue.record("Cancellation was accepted") }
    catch { #expect(error is CancellationError) }
    #expect(await backend.hasFinalizedSourceTracks)
    let output = try #require(await capture.output)
    #expect(FileManager.default.fileExists(atPath: output.path))
}

@Test func resumeJournalFailureStillReportsCaptureAndCanStopSafely() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let capture = SegmentCaptureFixture(), joiner = SegmentJoinFixture()
    let backend = PausableRecorder(makeSegment: { capture }, joiner: joiner, validator: SegmentValidatorFixture())
    let id = UUID()
    try await backend.start(settings: RecordingSettings(), source: .display(1), destination: root, sessionID: id)
    try await backend.pause()
    let folder = try #require(await backend.sourcesFolder), journal = folder.appendingPathComponent("manifest.json")
    try FileManager.default.removeItem(at: journal)
    try FileManager.default.createDirectory(at: journal, withIntermediateDirectories: false)
    do { try await backend.resume(); Issue.record("Fixture journal fault did not fail") } catch {}
    #expect(!(await backend.isPaused))
    #expect(await backend.requiresCleanup(sessionID: id))
    #expect(await capture.running)
    try FileManager.default.removeItem(at: journal)
    _ = try await backend.stop(sessionID: id)
    #expect(!(await capture.running))
    #expect(await joiner.count == 2)
}

@Test func unconfirmedSegmentStopReissuesNativeStopOnRetry() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let capture = SegmentCaptureFixture()
    let backend = PausableRecorder(makeSegment: { capture }, joiner: SegmentJoinFixture(), validator: SegmentValidatorFixture())
    let coordinator = RecordingCoordinator(backend: backend)
    try await coordinator.start(settings: RecordingSettings(), source: .display(1), destination: root)
    await capture.failNextActiveStop()
    do { try await coordinator.stop(); Issue.record("Unconfirmed stop reported success") } catch {}
    #expect(await coordinator.lifecycle.state == .cleanupRequired)
    #expect(await capture.running)
    #expect(await capture.stops == 1)
    try await coordinator.stop()
    #expect(await capture.stops == 2)
    #expect(!(await capture.running))
    #expect(await coordinator.lifecycle.state == .completed)
}
