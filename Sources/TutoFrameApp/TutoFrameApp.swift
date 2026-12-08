import SwiftUI
import AppKit
import TutoFrameCore

@MainActor final class ApplicationDelegate: NSObject, NSApplicationDelegate {
    weak var model: AppModel?
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let model, model.busy else { return .terminateNow }
        let alert = NSAlert()
        alert.messageText = model.exportingCamera ? "Cancel overlay export and quit?" : "Stop recording before quitting?"
        alert.informativeText = "Original screen and camera tracks will be preserved. Active capture must stop before quitting."
        alert.addButton(withTitle: model.exportingCamera ? "Cancel Export and Quit" : "Stop and Quit"); alert.addButton(withTitle: "Keep TutoFrame Open")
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
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase
    @NSApplicationDelegateAdaptor(ApplicationDelegate.self) private var delegate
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
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About TutoFrame") { NSApplication.shared.orderFrontStandardAboutPanel(options: [.credits: NSAttributedString(string: "By KhanhPham · Offline, local-only recording")]) }
            }
        }
        MenuBarExtra {
            Text(model.status)
            if model.busy {
                if model.exportingCamera { Button("Cancel Overlay Export") { Task { await model.cancelOverlay() } } }
                else {
                    Button(model.countdownRemaining == nil ? "Stop Recording" : "Cancel Countdown") { Task { await model.stop() } }
                        .disabled(model.status == "Finalizing…")
                }
            }
            Button("Show TutoFrame") {
                NSApplication.shared.activate(ignoringOtherApps: true)
                NSApplication.shared.windows.first(where: { $0.canBecomeMain })?.makeKeyAndOrderFront(nil)
            }
            if model.lastOutput != nil { Button("Reveal Last Recording") { model.revealOutput() } }
            Divider()
            Button("Quit TutoFrame") { NSApplication.shared.terminate(nil) }
        } label: {
            Label(model.busy ? "TutoFrame — \(model.status)" : "TutoFrame", systemImage: model.busy ? "record.circle.fill" : "record.circle")
        }
    }
}
