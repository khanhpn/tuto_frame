import Foundation
import Testing
@testable import TutoFrameCore

private actor BackendDouble: RecordingBackend {
    var starts = 0
    var stops = 0
    let shouldFail: Bool
    init(shouldFail: Bool = false) { self.shouldFail = shouldFail }
    func start(settings: RecordingSettings, source: CaptureSource, destination: URL, sessionID: UUID) async throws {
        starts += 1
        if shouldFail { throw RecordingError.invalid("Device unavailable") }
    }
    func stop(sessionID: UUID) async throws -> URL {
        stops += 1
        return URL(fileURLWithPath: "/tmp/recording.mp4")
    }
}

@Test func coordinatorRejectsRepeatedStartAndStopsOnce() async throws {
    let backend = BackendDouble()
    let coordinator = RecordingCoordinator(backend: backend)
    try await coordinator.start(settings: RecordingSettings(), source: .display(1), destination: URL(fileURLWithPath: "/tmp"))
    do {
        try await coordinator.start(settings: RecordingSettings(), source: .display(1), destination: URL(fileURLWithPath: "/tmp"))
        Issue.record("Duplicate start was accepted")
    } catch {}
    try await coordinator.stop()
    try await coordinator.stop()
    #expect(await backend.starts == 1)
    #expect(await backend.stops == 1)
    #expect(await coordinator.lifecycle.state == .completed)
    #expect(await coordinator.output?.lastPathComponent == "recording.mp4")
}

@Test func backendFailureNeverProducesSuccess() async {
    let coordinator = RecordingCoordinator(backend: BackendDouble(shouldFail: true))
    do {
        try await coordinator.start(settings: RecordingSettings(), source: .display(1), destination: URL(fileURLWithPath: "/tmp"))
        Issue.record("Expected device failure")
    } catch {}
    #expect(await coordinator.lifecycle.state == .failed)
    #expect(await coordinator.output == nil)
}
