import Testing
@testable import TutoFrameCore

@Test func setupIdentifiesMissingDisplayInsteadOfReady() {
    var setup = RecordingSetup()
    setup.screenAllowed = true; setup.hasSources = true
    #expect(setup.issue == .source(.fullScreen))
    setup.source = .display(1)
    #expect(setup.issue == nil)
}
@Test func setupIdentifiesCameraAndMicrophoneSeparately() {
    var setup = RecordingSetup()
    setup.screenAllowed = true; setup.hasSources = true; setup.source = .display(1)
    setup.webcamEnabled = true
    #expect(setup.issue == .cameraPermission)
    setup.cameraAllowed = true
    #expect(setup.issue == .cameraSelection)
    setup.cameraSelected = true
    #expect(setup.issue == nil)
    setup.microphoneEnabled = true
    #expect(setup.issue == .microphonePermission)
    setup.microphoneAllowed = true
    #expect(setup.issue == nil)
}
@Test func setupRejectsRegionAndWrongSourceBeforeCapture() {
    var setup = RecordingSetup()
    setup.screenAllowed = true; setup.hasSources = true; setup.source = .display(1)
    setup.mode = .selection
    #expect(setup.issue == .region)
    setup.regionSelected = true
    #expect(setup.issue == nil)
    setup.mode = .window
    #expect(setup.issue == .source(.window))
}
