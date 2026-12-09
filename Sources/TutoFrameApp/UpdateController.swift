import Foundation
import AppKit
import Darwin
import TutoFrameCore

private struct GitHubRelease: Decodable {
    struct Asset: Decodable { let name: String; let browser_download_url: String; let state: String }
    let tag_name: String, html_url: String
    let draft: Bool
    let assets: [Asset]
    var candidate: ReleaseCandidate {
        .init(tag: tag_name, page: html_url, draft: draft,
              assets: assets.filter { $0.state == "uploaded" }.map { .init(name: $0.name, url: $0.browser_download_url) })
    }
}
private enum UpdateFeedError: Error { case invalid }
protocol UpdateChecking: Sendable {
    func check(current: AppVersion) async throws -> (String, URL)?
}
actor GitHubUpdateService: UpdateChecking {
    func check(current: AppVersion) async throws -> (String, URL)? {
        let url = URL(string: "https://api.github.com/repos/khanhpn/tuto_frame/releases?per_page=100")
        guard let url else { throw UpdateFeedError.invalid }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 15; configuration.timeoutIntervalForResource = 30
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("TutoFrame-UpdateCheck", forHTTPHeaderField: "User-Agent")
        // Bounded metadata only. No recording paths, tokens or media are sent.
        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              http.url?.scheme == "https", http.url?.host == "api.github.com",
              http.expectedContentLength <= 2_097_152 else { throw UpdateFeedError.invalid }
        var data = Data()
        for try await byte in bytes {
            guard data.count < 2_097_152 else { throw UpdateFeedError.invalid }
            data.append(byte)
        }
        let releases = try JSONDecoder().decode([GitHubRelease].self, from: data)
        let candidates = try releases.filter { !$0.draft && $0.assets.contains(where: { $0.name == "TutoFrame-arm64.dmg" && $0.state == "uploaded" }) }.map { release in
            (try AppVersion(release.tag_name), release.candidate)
        }.sorted { $0.0 > $1.0 }
        guard let newest = candidates.first else { throw UpdateFeedEmpty() }
        if let page = try newest.1.validated(current: current) { return (newest.0.description, page) }
        return nil
    }
}
private struct UpdateFeedEmpty: Error {}
@MainActor final class UpdateController: ObservableObject {
    @Published private(set) var checking = false
    @Published private(set) var message = ""
    @Published private(set) var availableVersion: String?
    @Published private(set) var releaseURL: URL?
    @Published private(set) var updating = false
    private(set) var installingHandoff = false
    @Published private(set) var downloadedBytes: Int64 = 0
    @Published private(set) var expectedBytes: Int64 = 0
    @Published private(set) var verifying = false
    private var updateTask: Task<Void, Never>?
    private let preparer: any UpdatePreparing
    private let service: any UpdateChecking
    let currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.2.0"
    let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    init(service: any UpdateChecking = GitHubUpdateService(), preparer: (any UpdatePreparing)? = nil) {
        self.service = service
        self.preparer = preparer ?? UpdateDownload(current: currentVersion)
    }
    func check(busy: Bool) async {
        guard !checking, !updating else { return }
        guard !busy else { message = "Stop recording before checking for updates."; return }
        checking = true; message = "Checking for updates…"; availableVersion = nil; releaseURL = nil
        defer { checking = false }
        do {
            let result = try await service.check(current: AppVersion(currentVersion))
            availableVersion = result?.0; releaseURL = result?.1
            message = result == nil ? "You have the newest published version." : "A newer preview is available"
        } catch is UpdateFeedEmpty { message = "No published installer is available yet." }
        catch is URLError { message = "Could not check for updates. Check your connection and try again." }
        catch { message = "The update feed is invalid. No installer was opened." }
    }
    func cancelUpdate() { updateTask?.cancel() }
    func cancelAndWait() async {
        let task = updateTask
        task?.cancel()
        await task?.value
    }
    func upgrade(isRecording: @escaping @MainActor () -> Bool) {
        guard !updating, !checking, let version = availableVersion else { return }
        guard !isRecording() else { message = "Stop recording before installing an update."; return }
        updating = true; verifying = false; downloadedBytes = 0; expectedBytes = 0
        message = "Downloading update…"
        updateTask = Task { [weak self] in
            guard let self else { return }
            var prepared: PreparedUpdate?
            var installerProcess: Process?
            defer {
                if !self.installingHandoff { self.updating = false; self.verifying = false; self.updateTask = nil }
            }
            do {
                let value = try await self.preparer.prepare(version: version, target: Bundle.main.bundleURL) { [weak self] received, total, verify in
                    await MainActor.run {
                        self?.downloadedBytes = received; self?.expectedBytes = total; self?.verifying = verify
                        self?.message = verify ? "Verifying update…" : "Downloading update…"
                    }
                }
                prepared = value
                try Task.checkCancellation()
                guard !isRecording() else { throw UpdateInstallError.location }
                self.message = "Installing update and reopening TutoFrame…"
                let helper = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/TutoFrameUpdater")
                guard FileManager.default.isExecutableFile(atPath: helper.path) else { throw UpdateInstallError.bundle }
                let ready = value.staged.deletingLastPathComponent().appendingPathComponent(value.staged.lastPathComponent + ".ready")
                defer { try? FileManager.default.removeItem(at: ready) }
                let process = Process()
                process.executableURL = helper
                process.arguments = [String(ProcessInfo.processInfo.processIdentifier), value.target.path, value.staged.path, value.backup.path, value.package.version, value.package.build]
                try process.run()
                installerProcess = process
                for _ in 0..<100 where !FileManager.default.fileExists(atPath: ready.path) && process.isRunning {
                    try await Task.sleep(for: .milliseconds(50))
                }
                guard FileManager.default.fileExists(atPath: ready.path), process.isRunning else {
                    if process.isRunning { process.terminate() }
                    throw UpdateInstallError.command
                }
                try Task.checkCancellation()
                // No await after the final idle check: capture cannot start between handoff and Quit.
                guard !isRecording() else { process.terminate(); throw UpdateInstallError.location }
                self.installingHandoff = true
                NSApplication.shared.terminate(nil)
            } catch {
                if let process = installerProcess, process.isRunning {
                    process.terminate()
                    // Abort the waiting helper before deleting its prepared bundle.
                    if process.isRunning { _ = Darwin.kill(process.processIdentifier, SIGKILL) }
                    await Task.detached { process.waitUntilExit() }.value
                }
                if let prepared {
                    await Task.detached { try? FileManager.default.removeItem(at: prepared.staged) }.value
                }
                if Task.isCancelled { self.message = "Update cancelled. The current app was preserved." }
                else { self.message = error.localizedDescription }
            }
        }
    }
    func openRelease() {
        guard let releaseURL else { return }
        NSWorkspace.shared.open(releaseURL)
    }
}
