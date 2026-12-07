import Testing
@testable import TutoFrameCore

@Test func captureModesExposeOnlyMatchingSources() {
    #expect(CaptureMode.fullScreen.accepts(.display(7)))
    #expect(!CaptureMode.fullScreen.accepts(.window(9)))
    #expect(CaptureMode.selection.accepts(.display(7)))
    #expect(!CaptureMode.selection.accepts(.window(9)))
    #expect(CaptureMode.window.accepts(.window(9)))
    #expect(!CaptureMode.window.accepts(.display(7)))
}

@Test func selectionCannotSilentlyRecordFullDisplay() throws {
    #expect(throws: RecordingError.self) { try CaptureMode.selection.target(source: .display(7), region: nil) }
    let rect = CaptureRegion(x: 10, y: 20, width: 300, height: 200)
    #expect(try CaptureMode.selection.target(source: .display(7), region: rect) == .region(displayID: 7, rect: rect))
    #expect(try CaptureMode.fullScreen.target(source: .display(7), region: rect) == .display(7))
    #expect(throws: RecordingError.self) { try CaptureMode.window.target(source: .display(7), region: nil) }
}
