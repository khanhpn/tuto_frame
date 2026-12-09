import SwiftUI
import AppKit
import TutoFrameCore

@MainActor final class ApplicationDelegate: NSObject, NSApplicationDelegate {
    weak var model: AppModel?
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let model else { return .terminateNow }
        if model.updates.updating && !model.updates.installingHandoff {
            Task {
                await model.updates.cancelAndWait()
                sender.reply(toApplicationShouldTerminate: !model.busy && !model.updates.updating)
            }
            return .terminateLater
        }
        guard model.busy else { return .terminateNow }
        let L = model.localization.text
        let alert = NSAlert()
        alert.messageText = L(model.exportingCamera ? "Cancel overlay export and quit?" : "Stop recording before quitting?")
        alert.informativeText = L("Original screen and camera tracks will be preserved. Active capture must stop before quitting.")
        alert.addButton(withTitle: L(model.exportingCamera ? "Cancel Export and Quit" : "Stop and Quit"))
        alert.addButton(withTitle: L("Keep TutoFrame Open"))
        guard alert.runModal() == .alertFirstButtonReturn else { return .terminateCancel }
        Task {
            if model.exportingCamera { await model.cancelOverlay() }
            else { await model.stop() }
            for _ in 0..<60 where model.busy {
                do { try await Task.sleep(for: .seconds(1)) } catch { break }
            }
            sender.reply(toApplicationShouldTerminate: !model.busy)
        }
        return .terminateLater
    }
}

@main struct TutoFrameApp: App {
    @StateObject private var model: AppModel
    @StateObject private var language: AppLocalization
    @Environment(\.scenePhase) private var scenePhase
    @NSApplicationDelegateAdaptor(ApplicationDelegate.self) private var delegate
    init() {
        if CommandLine.arguments.contains("--verify-resources") {
            do {
                guard let packaged = Bundle.main.resourceURL else { throw CocoaError(.fileNoSuchFile) }
                for (name, ext) in [("Vietnamese", "json"), ("Guide-en", "md"), ("Guide-vi", "md")] {
                    let url = try AppLocalization.resource(name, extension: ext)
                    guard url.standardizedFileURL.path.hasPrefix(packaged.standardizedFileURL.path + "/") else { throw CocoaError(.fileReadNoPermission) }
                    let data = try Data(contentsOf: url)
                    guard !data.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
                    if ext == "json" { _ = try JSONDecoder().decode([String: String].self, from: data) }
                }
                print("Packaged localization and offline guides: PASS (no .build fallback)")
                exit(0)
            } catch { fputs("Resource verification failed: \(error)\n", stderr); exit(1) }
        }
        let language = AppLocalization()
        _language = StateObject(wrappedValue: language)
        _model = StateObject(wrappedValue: AppModel(localization: language))
    }
    var body: some Scene {
        WindowGroup {
            RecordingView(model: model)
                .frame(minWidth: 920, minHeight: 660)
                .onAppear {
                    delegate.model = model
                    NSApplication.shared.setActivationPolicy(.regular)
                    NSApplication.shared.activate(ignoringOtherApps: true)
                }
                .task { await model.applicationBecameActive() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { Task { await model.applicationBecameActive() } }
                }
        }.defaultSize(width: 1000, height: 780)
        .commands { SupportCommands(model: model, language: language) }
        Settings { PreferencesView(model: model, language: language, updates: model.updates) }
        Window("TutoFrame User Guide", id: "user-guide") {
            HelpView(language: language)
        }.defaultSize(width: 760, height: 700)
        MenuBarExtra {
            Text(language.text(model.status))
            if model.busy {
                if model.exportingCamera { Button(language.text("Cancel Overlay Export")) { Task { await model.cancelOverlay() } } }
                else {
                    Button(language.text(model.countdownRemaining == nil ? "Stop Recording" : "Cancel Countdown")) { Task { await model.stop() } }
                        .disabled(model.status == "Finalizing…")
                }
            }
            Button(language.text("Show TutoFrame")) {
                NSApplication.shared.activate(ignoringOtherApps: true)
                NSApplication.shared.windows.first(where: { $0.canBecomeMain })?.makeKeyAndOrderFront(nil)
            }
            if model.lastOutput != nil { Button(language.text("Reveal Last Recording")) { model.revealOutput() } }
            Divider()
            Button(language.text("Quit TutoFrame")) { NSApplication.shared.terminate(nil) }
        } label: {
            Label(model.busy ? "TutoFrame — \(language.text(model.status))" : "TutoFrame", systemImage: model.busy ? "record.circle.fill" : "record.circle")
        }
    }
}
struct SupportCommands: Commands {
    @ObservedObject var model: AppModel
    @ObservedObject var language: AppLocalization
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings
    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button(language.text("About TutoFrame")) {
                NSApplication.shared.orderFrontStandardAboutPanel(options: [.credits: NSAttributedString(string: language.text("By KhanhPham · Offline, local-only recording"))])
            }
            Button(language.text("Check for Updates…")) {
                openSettings()
                Task { await model.updates.check(busy: model.busy) }
            }.disabled(model.busy)
        }
        CommandGroup(replacing: .help) {
            Button(language.text("TutoFrame User Guide")) { openWindow(id: "user-guide") }
                .keyboardShortcut("?", modifiers: .command)
            Button(language.text("Report an Issue")) {
                if let url = URL(string: "https://github.com/khanhpn/tuto_frame/issues") { NSWorkspace.shared.open(url) }
            }
        }
    }
}
