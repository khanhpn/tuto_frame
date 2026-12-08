import Testing
import SwiftUI
import AppKit
import ScreenCaptureKit
import AVFoundation
import VideoToolbox
import Metal
@testable import TutoFrameMedia

@Test func nativeRecordingCapabilities() {
    let configuration = SCRecordingOutputConfiguration()
    #expect(!configuration.availableVideoCodecTypes.isEmpty)
    #expect(!configuration.availableOutputFileTypes.isEmpty)
}

@Test(.enabled(if: ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27))
func recordingOutputDefaultsToMixedAudioOnNewerSystems() throws {
    let configuration = SCRecordingOutputConfiguration()
    // Runtime lookup keeps this default-value regression compilable with pre-27 SDKs.
    try #require(configuration.responds(to: NSSelectorFromString("mixesAudioWithMicrophone")))
    #expect(configuration.value(forKey: "mixesAudioWithMicrophone") as? Bool == true)
}
