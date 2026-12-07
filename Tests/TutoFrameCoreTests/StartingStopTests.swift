import Foundation
import Testing
@testable import TutoFrameCore

private actor SuspendedBackend: RecordingBackend {
    var entered = false
    var stopCount = 0
    private var gate: CheckedContinuation<Void, Never>?
    func start(settings: RecordingSettings, source: CaptureSource, destination: URL, sessionID: UUID) async throws {
        entered = true
        await withCheckedContinuation { gate = $0 }
    }
    func releaseStart() { gate?.resume(); gate = nil }
    func stop(sessionID: UUID) async throws -> URL {
        stopCount += 1
        return URL(fileURLWithPath: "/tmp/stopped-during-start.mp4")
    }
}
@Test func stopDuringStartWaitsForSetupThenFinalizes() async throws {
    let backend = SuspendedBackend()
    let coordinator = RecordingCoordinator(backend: backend)
    let start = Task { try await coordinator.start(settings: RecordingSettings(), source: .display(1), destination: URL(fileURLWithPath: "/tmp")) }
    for _ in 0..<1000 {
        if await backend.entered { break }
        await Task.yield()
    }
    #expect(await backend.entered)
    try await coordinator.stop()
    #expect(await coordinator.lifecycle.state == .stopping)
    #expect(await backend.stopCount == 0)
    await backend.releaseStart()
    try await start.value
    #expect(await backend.stopCount == 1)
    #expect(await coordinator.lifecycle.state == .completed)
}
