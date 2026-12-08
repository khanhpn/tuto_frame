import Foundation
import Testing
@testable import TutoFrameCore

@Test func overlayFitsAllCornersAndPreservesAspect() throws {
    for corner in OverlayCorner.allCases {
        let rect = try WebcamLayout.rect(canvasWidth: 1920, canvasHeight: 1080, cameraWidth: 1280, cameraHeight: 720, widthFraction: 0.25, corner: corner)
        #expect(rect.width == 480)
        #expect(rect.height == 270)
        #expect(rect.x >= 0 && rect.y >= 0)
        #expect(rect.x + rect.width <= 1920)
        #expect(rect.y + rect.height <= 1080)
    }
    let bottomRight = try WebcamLayout.rect(canvasWidth: 1920, canvasHeight: 1080, cameraWidth: 1280, cameraHeight: 720, widthFraction: 0.25, corner: .bottomRight)
    #expect(bottomRight.x == 1402)
    #expect(bottomRight.y == 788)
    #expect(throws: RecordingError.self) { try WebcamLayout.rect(canvasWidth: 0, canvasHeight: 1080, cameraWidth: 1280, cameraHeight: 720, widthFraction: 0.25, corner: .bottomRight) }
}
@Test func cameraOffsetTrimsPreRollAndDelaysLateCamera() throws {
    let early = try CameraAlignment.make(screenStart: 100, cameraStart: 99, screenDuration: 10, cameraDuration: 12)
    #expect(early.sourceStart == 1)
    #expect(early.timelineStart == 0)
    #expect(early.duration == 10)
    let late = try CameraAlignment.make(screenStart: 100, cameraStart: 101, screenDuration: 10, cameraDuration: 8)
    #expect(late.sourceStart == 0)
    #expect(late.timelineStart == 1)
    #expect(late.duration == 8)
    #expect(throws: RecordingError.self) { try CameraAlignment.make(screenStart: 100, cameraStart: 120, screenDuration: 10, cameraDuration: 8) }
}

@Test func circleLayoutIsSquareAndClamped() throws {
    let rect = try WebcamLayout.rect(canvasWidth: 1920, canvasHeight: 1080, cameraWidth: 1280, cameraHeight: 720, widthFraction: 0.25, corner: .bottomRight, shape: .circle)
    #expect(rect.width == 480)
    #expect(rect.height == 480)
    #expect(rect.x == 1402)
    #expect(rect.y == 578)
}

@Test func olderCameraSettingsKeepRectangleShape() throws {
    let data = Data(#"{"deviceID":"fixture","corner":"Bottom Right","widthFraction":0.25,"mirrored":false}"#.utf8)
    let settings = try JSONDecoder().decode(WebcamSettings.self, from: data)
    #expect(settings.effectiveShape == .rectangle)
    #expect(WebcamSettings().effectiveShape == .circle)
}
