import Foundation
import AVFoundation
import Testing
@testable import TutoFrameMedia

@Test func cameraCompletionAcceptsPlayableNativeStopButRejectsRealFailures() {
    #expect(CameraFileCompletion.failureDescription(nil) == nil)
    let playable = NSError(domain: AVFoundationErrorDomain, code: -11818, userInfo: [AVErrorRecordingSuccessfullyFinishedKey: true, NSLocalizedDescriptionKey: "Recording Stopped"])
    #expect(CameraFileCompletion.failureDescription(playable) == nil)
    let failed = NSError(domain: AVFoundationErrorDomain, code: -11818, userInfo: [AVErrorRecordingSuccessfullyFinishedKey: false])
    #expect(CameraFileCompletion.failureDescription(failed) != nil)
    let unknown = NSError(domain: AVFoundationErrorDomain, code: -11800)
    #expect(CameraFileCompletion.failureDescription(unknown)?.contains("-11800") == true)
    let foreign = NSError(domain: "ForeignDomain", code: 1, userInfo: [AVErrorRecordingSuccessfullyFinishedKey: true])
    #expect(CameraFileCompletion.failureDescription(foreign) != nil)
}
