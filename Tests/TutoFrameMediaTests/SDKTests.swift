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
