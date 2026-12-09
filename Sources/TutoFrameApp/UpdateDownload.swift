import Foundation
import TutoFrameCore

/// No request may leave the official release/CDN hosts, including redirects.
private final class UpdateRedirectPolicy: NSObject, URLSessionTaskDelegate, Sendable {
    static func allowed(_ url: URL?) -> Bool {
        guard let url, url.scheme == "https", url.user == nil, url.password == nil, url.port == nil else { return false }
        return ["github.com", "release-assets.githubusercontent.com", "objects.githubusercontent.com"].contains(url.host ?? "")
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(Self.allowed(request.url) ? request : nil)
    }
}
struct PreparedUpdate: Sendable {
    let staged: URL, target: URL, backup: URL
    let package: UpdatePackage
}
protocol UpdatePreparing: Sendable {
    func prepare(version: String, target: URL, progress: @Sendable (Int64, Int64, Bool) async -> Void) async throws -> PreparedUpdate
}
actor UpdateDownload: UpdatePreparing {
    private let current: String
    init(current: String) { self.current = current }
    func prepare(version: String, target original: URL, progress: @Sendable (Int64, Int64, Bool) async -> Void) async throws -> PreparedUpdate {
        let target = original.resolvingSymlinksInPath().standardizedFileURL
        let parent = target.deletingLastPathComponent(), fm = FileManager.default
        let volume = try target.resourceValues(forKeys: [.volumeIsReadOnlyKey])
        guard target.pathExtension == "app", volume.volumeIsReadOnly != true, fm.isWritableFile(atPath: parent.path),
              !target.path.hasPrefix("/Volumes/") else { throw UpdateInstallError.location }
        let parsed = try AppVersion(version)
        guard parsed > (try AppVersion(current)) else { throw UpdateInstallError.invalidPackage }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 30; configuration.timeoutIntervalForResource = 300
        let session = URLSession(configuration: configuration, delegate: UpdateRedirectPolicy(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        guard let metadataURL = URL(string: "https://github.com/khanhpn/tuto_frame/releases/download/v\(parsed.description)/version.json") else { throw UpdateInstallError.invalidPackage }
        let (metadataBytes, response) = try await session.bytes(from: metadataURL)
        guard let response = response as? HTTPURLResponse, response.statusCode == 200, UpdateRedirectPolicy.allowed(response.url) else { throw UpdateInstallError.invalidPackage }
        var metadata = Data()
        for try await byte in metadataBytes {
            try Task.checkCancellation()
            guard metadata.count < 65_536 else { throw UpdateInstallError.invalidPackage }
            metadata.append(byte)
        }
        let package = try JSONDecoder().decode(UpdatePackage.self, from: metadata)
        guard package.version == parsed.description else { throw UpdateInstallError.invalidPackage }
        let url = try package.validate(current: AppVersion(current))
        let capacity = try parent.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]).volumeAvailableCapacityForImportantUsage
        if let capacity, capacity < package.bytes * 5 + 50_000_000 { throw UpdateInstallError.diskSpace }
        let work = fm.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent("TutoFrame-update-\(UUID().uuidString)")
        try fm.createDirectory(at: work, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        var mounted = false
        defer { if !mounted { try? fm.removeItem(at: work) } }
        let dmg = work.appendingPathComponent("update.dmg")
        guard fm.createFile(atPath: dmg.path, contents: nil) else { throw UpdateInstallError.integrity }
        let file = try FileHandle(forWritingTo: dmg)
        defer { try? file.close() }
        await progress(0, package.bytes, false)
        let (stream, downloadResponse) = try await session.bytes(from: url)
        guard let http = downloadResponse as? HTTPURLResponse, http.statusCode == 200,
              UpdateRedirectPolicy.allowed(http.url), http.expectedContentLength <= package.bytes else { throw UpdateInstallError.invalidPackage }
        var buffer = Data(), count: Int64 = 0
        var lastUpdate = ContinuousClock.now
        for try await byte in stream {
            count += 1; guard count <= package.bytes else { throw UpdateInstallError.integrity }
            buffer.append(byte)
            if buffer.count == 65_536 {
                try Task.checkCancellation()
                try file.write(contentsOf: buffer); buffer.removeAll(keepingCapacity: true)
                if lastUpdate.duration(to: .now) >= .milliseconds(200) {
                    await progress(count, package.bytes, false); lastUpdate = .now
                }
            }
        }
        if !buffer.isEmpty { try file.write(contentsOf: buffer) }
        try file.synchronize(); try file.close()
        await progress(count, package.bytes, true)
        try Task.checkCancellation()
        try package.verify(dmg)
        let mount = work.appendingPathComponent("mount")
        try fm.createDirectory(at: mount, withIntermediateDirectories: false)
        try UpdateBundle.command("/usr/bin/hdiutil", ["verify", dmg.path])
        try UpdateBundle.command("/usr/bin/hdiutil", ["attach", "-readonly", "-nobrowse", "-mountpoint", mount.path, dmg.path])
        // Detach before removing temporary files; a failure is reported rather than ignored.
        mounted = true
        defer {
            if mounted {
                do { try UpdateBundle.command("/usr/bin/hdiutil", ["detach", mount.path]); mounted = false }
                catch { /* Preserve the mounted directory for safe manual recovery. */ }
            }
        }
        let source = mount.appendingPathComponent("TutoFrame.app")
        try UpdateBundle.validate(source, version: package.version, build: package.build)
        try Task.checkCancellation()
        let id = UUID().uuidString
        let staged = parent.appendingPathComponent(".TutoFrame-update-\(id).app")
        let backup = parent.appendingPathComponent(".TutoFrame-backup-\(id).app")
        do {
            try fm.copyItem(at: source, to: staged)
            try UpdateBundle.validate(staged, version: package.version, build: package.build)
            try UpdateBundle.command("/usr/bin/hdiutil", ["detach", mount.path]); mounted = false
            try Task.checkCancellation()
            return PreparedUpdate(staged: staged, target: target, backup: backup, package: package)
        } catch {
            try? fm.removeItem(at: staged)
            throw error
        }
    }
}
