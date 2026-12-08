import AVFoundation
import AppKit
import SwiftUI
import Testing
@testable import TutoFrameApp
@testable import TutoFrameMedia
import TutoFrameCore

@MainActor @Test func footerNeverClaimsReadyWhenMicrophonePermissionIsMissing() {
    let model = AppModel()
    model.screenAllowed = true
    model.sources = [SourceDescriptor(id: .display(1), title: "Display fixture", width: 1920, height: 1080)]
    model.selectedSource = .display(1)
    model.settings.microphone = true; model.microphoneStatus = .denied
    #expect(model.footerStatus == "Setup required")
    #expect(model.setupIssue == .microphonePermission)
    model.microphoneStatus = .authorized
    #expect(model.footerStatus == "Ready")
}

@MainActor @Test func nativeDashboardRendersAtDefaultSize() async throws {
    _ = NSApplication.shared
    let model = AppModel()
    // UI-only fixture metadata; this test never starts capture or requests permission.
    model.screenAllowed = true
    model.sources = [SourceDescriptor(id: .display(1), title: "Built-in Display · 3024×1964", width: 3024, height: 1964)]
    model.selectedSource = .display(1)
    model.settings.microphone = false
    model.webcamEnabled = true; model.cameraStatus = .authorized
    model.cameras = [CameraDescriptor(id: "ui-fixture", title: "Camera UI fixture")]
    model.webcamSettings.deviceID = "ui-fixture"
    model.destination = URL(fileURLWithPath: "/tmp/TutoFrame Recordings")
    let frame = NSRect(x: 0, y: 0, width: 1000, height: 780)
    let host = NSHostingView(rootView: RecordingView(model: model))
    host.frame = frame
    let window = NSWindow(contentRect: frame, styleMask: [.titled, .closable], backing: .buffered, defer: false)
    window.contentView = host
    defer { window.contentView = nil }
    for (appearance, path) in [(NSAppearance.Name.aqua, "/tmp/tutoframe-dashboard-light.png"), (.darkAqua, "/tmp/tutoframe-dashboard-dark.png")] {
        window.appearance = NSAppearance(named: appearance)
        host.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(200))
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { throw SnapshotError() }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        guard let data = bitmap.representation(using: .png, properties: [:]) else { throw SnapshotError() }
        try data.write(to: URL(fileURLWithPath: path), options: .atomic)
        #expect(bitmap.pixelsWide >= 1000 && bitmap.pixelsHigh >= 780)
    }
}
private struct SnapshotError: Error {}

@MainActor @Test func liveBubbleHasVisibleRoundHostBeforeFirstFrame() throws {
    // A disconnected native layer tests layout only. No device/input/session is started.
    let session = AVCaptureSession()
    let native = AVCaptureVideoPreviewLayer(sessionWithNoConnection: session)
    let source = CameraPreviewSource(layer: native, sourceSize: CGSize(width: 1280, height: 720), mirrored: false)
    let view = CameraBubbleView(frame: CGRect(x: 0, y: 0, width: 240, height: 264), source: source, shape: .circle)
    view.layoutSubtreeIfNeeded()
    let host = try #require(view.layer?.sublayers?.first)
    #expect(host.frame == CGRect(x: 0, y: 24, width: 240, height: 240))
    #expect(host.cornerRadius == 120)
    #expect(host.masksToBounds)
    #expect(native.frame.width == 240 && native.frame.height == 240)
    source.detach()
}

@MainActor @Test func vietnameseDashboardHelpAndSettingsRenderOffline() async throws {
    _ = NSApplication.shared
    let suite = "TutoFrameUISnapshot-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let language = AppLocalization(defaults: defaults); language.language = .vietnamese
    let model = AppModel(localization: language)
    model.settings.microphone = false
    let views: [(AnyView, CGSize, String)] = [
        (AnyView(RecordingView(model: model)), CGSize(width: 1080, height: 820), "dashboard-vi"),
        (AnyView(HelpView(language: language)), CGSize(width: 760, height: 700), "help-vi"),
        (AnyView(PreferencesView(model: model, language: language, updates: model.updates)), CGSize(width: 580, height: 470), "settings-vi")
    ]
    for (view, size, name) in views {
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = host; window.appearance = NSAppearance(named: .aqua)
        window.orderFrontRegardless()
        host.layoutSubtreeIfNeeded(); try await Task.sleep(for: .milliseconds(200))
        let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        let data = try #require(bitmap.representation(using: .png, properties: [:]))
        try data.write(to: URL(fileURLWithPath: "/tmp/tutoframe-\(name).png"))
        #expect(bitmap.pixelsWide > 0)
        window.orderOut(nil); window.contentView = nil
    }
}
