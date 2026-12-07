import Foundation
import Testing
@testable import TutoFrameCore

private actor FinalizingBackend: RecordingBackend {
    var enteredStop = false
    private var gate: CheckedContinuation<Void, Never>?
    func start(settings: RecordingSettings, source: CaptureSource, destination: URL, sessionID: UUID) async throws {}
    func stop(sessionID: UUID) async throws -> URL {
        enteredStop = true
        await withCheckedContinuation { gate = $0 }
        return URL(fileURLWithPath: "/tmp/finalized.mp4")
    }
    func finish() { gate?.resume(); gate = nil }
}
@Test func duplicateStopDoesNotPublishIncompleteOutput() async throws {
    let backend = FinalizingBackend()
    let coordinator = RecordingCoordinator(backend: backend)
    try await coordinator.start(settings: RecordingSettings(), source: .display(1), destination: URL(fileURLWithPath: "/tmp"))
    let stop = Task { try await coordinator.stop() }
    for _ in 0..<1000 { if await backend.enteredStop { break }; await Task.yield() }
    #expect(await backend.enteredStop)
    try await coordinator.stop()
    #expect(await coordinator.lifecycle.state == .stopping)
    #expect(await coordinator.output == nil)
    await backend.finish()
    try await stop.value
    #expect(await coordinator.lifecycle.state == .completed)
    #expect(await coordinator.output?.lastPathComponent == "finalized.mp4")
}

private actor UnconfirmedStopBackend: RecordingBackend {
    var failStop = true
    func start(settings: RecordingSettings, source: CaptureSource, destination: URL, sessionID: UUID) async throws {}
    func requiresCleanup(sessionID: UUID) async -> Bool { failStop }
    func allowStop() { failStop = false }
    func stop(sessionID: UUID) async throws -> URL {
        if failStop { throw RecordingError.invalid("Native stop timeout") }
        return URL(fileURLWithPath: "/tmp/retried.mp4")
    }
}
@Test func unconfirmedStopBlocksNewCaptureAndCanRetry() async throws {
    let backend = UnconfirmedStopBackend()
    let coordinator = RecordingCoordinator(backend: backend)
    try await coordinator.start(settings: RecordingSettings(), source: .display(1), destination: URL(fileURLWithPath: "/tmp"))
    do { try await coordinator.stop(); Issue.record("Expected stop timeout") } catch {}
    #expect(await coordinator.lifecycle.state == .cleanupRequired)
    do {
        try await coordinator.start(settings: RecordingSettings(), source: .display(2), destination: URL(fileURLWithPath: "/tmp"))
        Issue.record("New capture accepted before stop confirmation")
    } catch {}
    await backend.allowStop()
    try await coordinator.stop()
    #expect(await coordinator.lifecycle.state == .completed)
}
