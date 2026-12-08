import Foundation
import AppKit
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
    private let service: any UpdateChecking
    let currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.2.0"
    let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    init(service: any UpdateChecking = GitHubUpdateService()) { self.service = service }
    func check(busy: Bool) async {
        guard !checking else { return }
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
    func openRelease() {
        guard let releaseURL else { return }
        NSWorkspace.shared.open(releaseURL)
    }
}
