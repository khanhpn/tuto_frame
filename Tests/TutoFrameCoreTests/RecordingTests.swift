import Testing
import Foundation
@testable import TutoFrameCore

@Test func invalidSettings() throws {
    var settings = RecordingSettings()
    settings.framesPerSecond = 0
    #expect(throws: RecordingError.self) { try settings.validate() }
    settings.framesPerSecond = 30
    settings.maximumWidth = 1
    #expect(throws: RecordingError.self) { try settings.validate() }
}

@Test func geometryPreservesAspectAndEvenPixels() throws {
    let size = try CaptureGeometry.fit(width: 3024, height: 1964, maximumWidth: 1920, maximumHeight: 1080)
    #expect(size.width == 1662)
    #expect(size.height == 1080)
    let portrait = try CaptureGeometry.fit(width: 900, height: 1600, maximumWidth: 1920, maximumHeight: 1080)
    #expect(portrait.width == 606)
    #expect(portrait.height == 1080)
    #expect(throws: RecordingError.self) { try CaptureGeometry.fit(width: 0, height: 100, maximumWidth: 1920, maximumHeight: 1080) }
}

@Test func sessionRejectsDuplicateAndStaleEvents() throws {
    var lifecycle = RecordingLifecycle()
    let first = try lifecycle.begin()
    #expect(throws: RecordingError.self) { try lifecycle.begin() }
    #expect({ !lifecycle.didStart(UUID()) }())
    #expect({ lifecycle.didStart(first) }())
    #expect({ lifecycle.requestStop() }())
    #expect({ !lifecycle.requestStop() }())
    #expect({ !lifecycle.didFinish(UUID()) }())
    #expect({ lifecycle.didFinish(first) }())
    #expect(lifecycle.state == .completed)
    let second = try lifecycle.begin()
    #expect(first != second)
    #expect({ !lifecycle.didStart(first) }())
}

@Test func cancelledCountdownCannotStart() throws {
    var lifecycle = RecordingLifecycle()
    let id = try lifecycle.begin()
    lifecycle.cancelBeforeStart()
    #expect(lifecycle.state == .idle)
    #expect({ !lifecycle.didStart(id) }())
}
