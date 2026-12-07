import Testing
@testable import TutoFrameCore

@Test func negativeOriginRegionConvertsToDisplayLocalTopLeft() throws {
    let region = try CaptureGeometry.region(selectionX: -1200, selectionY: 200, width: 600, height: 300, displayX: -1440, displayY: 0, displayWidth: 1440, displayHeight: 900)
    #expect(region.x == 240)
    #expect(region.y == 400)
    #expect(region.width == 600)
    #expect(region.height == 300)
    #expect(throws: RecordingError.self) {
        try CaptureGeometry.region(selectionX: -1600, selectionY: 200, width: 600, height: 300, displayX: -1440, displayY: 0, displayWidth: 1440, displayHeight: 900)
    }
}
