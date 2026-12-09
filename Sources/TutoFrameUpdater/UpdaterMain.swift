import Foundation
import AppKit
import TutoFrameCore

@main struct UpdaterMain {
    @MainActor static func main() async {
        let args = CommandLine.arguments
        guard args.count == 7, let pid = Int32(args[1]), let parent = NSRunningApplication(processIdentifier: pid),
              let runningBundle = parent.bundleURL else { fputs("Updater could not identify its parent app.\n", stderr); exit(2) }
        let target = URL(fileURLWithPath: args[2]).standardizedFileURL
        let staged = URL(fileURLWithPath: args[3]).standardizedFileURL
        let backup = URL(fileURLWithPath: args[4]).standardizedFileURL
        guard runningBundle.resolvingSymlinksInPath().standardizedFileURL == target,
              staged.deletingLastPathComponent() == target.deletingLastPathComponent(),
              staged.lastPathComponent.hasPrefix(".TutoFrame-update-"), backup.lastPathComponent.hasPrefix(".TutoFrame-backup-"),
              let current = Bundle(url: target)?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              let oldVersion = try? AppVersion(current), let newVersion = try? AppVersion(args[5]), newVersion > oldVersion else { fputs("Updater rejected target, staging path or version.\n", stderr); exit(2) }
        // Derive the handshake file from the validated staging path. Do not compare
        // string aliases such as /var and /private/var for a not-yet-existing file.
        let ready = staged.deletingLastPathComponent().appendingPathComponent(staged.lastPathComponent + ".ready")
        do { try Data("ready".utf8).write(to: ready, options: .atomic) } catch { exit(2) }
        fputs("Update helper: waiting for parent exit.\n", stderr)
        // The helper was launched by the old app; wait until its process has really exited.
        for _ in 0..<300 where !parent.isTerminated { try? await Task.sleep(for: .milliseconds(100)) }
        guard parent.isTerminated else { try? FileManager.default.removeItem(at: ready); exit(3) }
        try? FileManager.default.removeItem(at: ready)
        fputs("Update helper: parent exited.\n", stderr)
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: "com.khanhpham.tutoframe").contains(where: {
            $0.processIdentifier != ProcessInfo.processInfo.processIdentifier &&
            $0.processIdentifier != pid && !$0.isTerminated &&
            $0.bundleURL?.resolvingSymlinksInPath().standardizedFileURL == target
        }) else { exit(3) }
        do {
            guard Bundle(url: target)?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String == current else { throw UpdateInstallError.bundle }
            try await Task.detached {
                try UpdateBundle.validate(staged, version: args[5], build: args[6])
                try UpdateReplacement.replace(staged: staged, target: target, backup: backup)
            }.value
            do {
                let configuration = NSWorkspace.OpenConfiguration()
                configuration.createsNewApplicationInstance = true
                configuration.activates = true
                let launched = try await NSWorkspace.shared.openApplication(at: target, configuration: configuration)
                guard launched.processIdentifier != ProcessInfo.processInfo.processIdentifier,
                      launched.bundleURL?.resolvingSymlinksInPath().standardizedFileURL == target else { throw UpdateInstallError.bundle }
                // Keep this recoverable backup; cleanup never touches recordings or preferences.
            } catch {
                try FileManager.default.moveItem(at: target, to: staged)
                try FileManager.default.moveItem(at: backup, to: target)
                throw error
            }
        } catch {
            fputs("Update helper: \(error.localizedDescription)\n", stderr)
            let recoveryConfiguration = NSWorkspace.OpenConfiguration()
            recoveryConfiguration.createsNewApplicationInstance = true
            recoveryConfiguration.activates = true
            do {
                let recovered = try await NSWorkspace.shared.openApplication(at: target, configuration: recoveryConfiguration)
                guard recovered.processIdentifier != ProcessInfo.processInfo.processIdentifier,
                      recovered.bundleURL?.resolvingSymlinksInPath().standardizedFileURL == target else { throw UpdateInstallError.bundle }
            } catch {
                fputs("Update helper: recovery relaunch failed: \(error.localizedDescription)\n", stderr)
            }
            let vietnamese = UserDefaults(suiteName: "com.khanhpham.tutoframe")?.string(forKey: "appLanguage") == "vi"
            let alert = NSAlert(); alert.messageText = vietnamese ? "Không thể hoàn tất cập nhật TutoFrame" : "TutoFrame update could not be completed"
            alert.informativeText = vietnamese
                ? "Đã khôi phục app trước khi có thể. Giữ app .TutoFrame-backup để phục hồi. Tải bộ cài từ trang release chính thức để thử lại."
                : "The previous app was restored when possible. Keep any .TutoFrame-backup app for recovery. Download the installer from the official release page to try again."
            alert.runModal()
            exit(1)
        }
    }
}
