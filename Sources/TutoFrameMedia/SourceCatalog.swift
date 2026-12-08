import Foundation
import ScreenCaptureKit
import AVFoundation
import CoreGraphics
import TutoFrameCore

public struct SourceDescriptor: Identifiable, Sendable, Hashable {
    public let id: CaptureSource
    public let title: String
    public let width: Int
    public let height: Int
}
public struct MicrophoneDescriptor: Identifiable, Sendable {
    public let id: String
    public let title: String
}
public actor SourceCatalog {
    public init() {}
    public func sources() async throws -> [SourceDescriptor] {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        var result = content.displays.enumerated().map { index, display in
            let name = CGDisplayIsBuiltin(display.displayID) != 0 ? "Built-in Display" : "Display \(index + 1)"
            return SourceDescriptor(id: .display(display.displayID), title: "\(name) · \(display.width)×\(display.height)", width: display.width, height: display.height)
        }
        result += content.windows.filter { $0.frame.width > 1 && $0.frame.height > 1 && $0.owningApplication?.bundleIdentifier != "com.khanhpham.tutoframe" }.map {
            SourceDescriptor(id: .window($0.windowID), title: "\($0.owningApplication?.applicationName ?? "Window") — \($0.title ?? "Untitled")", width: Int($0.frame.width), height: Int($0.frame.height))
        }
        return result
    }
    public func microphones() -> [MicrophoneDescriptor] {
        AVCaptureDevice.DiscoverySession(deviceTypes: [.microphone], mediaType: .audio, position: .unspecified).devices.map { MicrophoneDescriptor(id: $0.uniqueID, title: $0.localizedName) }
    }
    public func cameras() -> [CameraDescriptor] { CameraRecorder.devices() }
}
