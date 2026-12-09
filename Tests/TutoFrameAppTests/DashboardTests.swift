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
        (AnyView(PreferencesView(model: model, language: language, updates: model.updates)), CGSize(width: 620, height: 600), "settings-vi")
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

private actor ProgressFeedFixture: UpdateChecking {
    func check(current: AppVersion) async throws -> (String, URL)? {
        guard let url = URL(string: "https://github.com/khanhpn/tuto_frame/releases/tag/v99.0.0") else { throw SnapshotError() }
        return ("99.0.0", url)
    }
}
private actor ProgressDownloadFixture: UpdatePreparing {
    func prepare(version: String, target: URL, progress: @Sendable (Int64, Int64, Bool) async -> Void) async throws -> PreparedUpdate {
        await progress(400_000, 1_000_000, false)
        try await Task.sleep(for: .seconds(60))
        throw SnapshotError()
    }
}
@MainActor @Test func updateProgressRendersInVietnameseAndCancels() async throws {
    _ = NSApplication.shared
    let suite = "TutoFrameProgressFixture-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let language = AppLocalization(defaults: defaults); language.language = .vietnamese
    let model = AppModel(localization: language)
    let updates = UpdateController(service: ProgressFeedFixture(), preparer: ProgressDownloadFixture())
    await updates.check(busy: false)
    updates.upgrade(isRecording: { false })
    for _ in 0..<100 where updates.expectedBytes == 0 { try await Task.sleep(for: .milliseconds(10)) }
    #expect(updates.downloadedBytes == 400_000)
    #expect(language.text(updates.message) == "Đang tải bản cập nhật…")
    let host = NSHostingView(rootView: PreferencesView(model: model, language: language, updates: updates))
    host.frame = CGRect(x: 0, y: 0, width: 620, height: 600)
    let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
    window.contentView = host; window.appearance = NSAppearance(named: .aqua)
    defer { window.contentView = nil }
    host.layoutSubtreeIfNeeded(); try await Task.sleep(for: .milliseconds(150))
    let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
    host.cacheDisplay(in: host.bounds, to: bitmap)
    let data = try #require(bitmap.representation(using: .png, properties: [:]))
    try data.write(to: URL(fileURLWithPath: "/tmp/tutoframe-update-progress-fixture.png"))
    await updates.cancelAndWait()
    #expect(!updates.updating)
}

@MainActor @Test func recordingAndPausedControlsRenderAtMinimumWindowSize() async throws {
    _ = NSApplication.shared
    let suite = "TutoFrameCaptureStateFixture-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let language = AppLocalization(defaults: defaults); language.language = .vietnamese
    let model = AppModel(localization: language)
    // UI state fixtures only: no capture session, camera access or recording starts.
    model.busy = true; model.seconds = 125; model.settings.microphone = false
    for paused in [false, true] {
        model.isRecording = !paused; model.isPaused = paused
        model.status = paused ? "Recording paused" : "Recording"
        let host = NSHostingView(rootView: RecordingView(model: model))
        host.frame = CGRect(x: 0, y: 0, width: 920, height: 660)
        let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = host; window.appearance = NSAppearance(named: .aqua)
        host.layoutSubtreeIfNeeded(); try await Task.sleep(for: .milliseconds(150))
        let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        let data = try #require(bitmap.representation(using: .png, properties: [:]))
        let state = paused ? "paused" : "recording"
        try data.write(to: URL(fileURLWithPath: "/tmp/tutoframe-dashboard-\(state)-minimum.png"))
        #expect(bitmap.pixelsWide >= 920 && bitmap.pixelsHigh >= 660)
        window.contentView = nil
    }
}
