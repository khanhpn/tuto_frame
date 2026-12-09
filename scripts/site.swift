import Foundation
import CryptoKit

struct DeliveryError: Error, CustomStringConvertible { let description: String }
func require(_ value: Bool, _ message: String) throws {
    if !value { throw DeliveryError(description: message) }
}
func html(_ value: String) -> String {
    value.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
        .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
}
func sha256(_ url: URL) throws -> String {
    let handle = try FileHandle(forReadingFrom: url)
    defer { try? handle.close() }
    var hash = SHA256()
    while let data = try handle.read(upToCount: 1_048_576), !data.isEmpty { hash.update(data: data) }
    return hash.finalize().map { String(format: "%02x", $0) }.joined()
}
struct Metadata: Encodable {
    let version: String, build: String, commit: String, channel: String
    let releaseURL: String, downloadURL: String, sha256: String
    let bytes: Int64, appBytes: Int64, minimumOS: String, webcamMinimumOS: String, architecture: String, signing: String
}
do {
    let args = Array(CommandLine.arguments.dropFirst())
    try require(args.count == 6, "Expected root, output, version, build, commit and DMG")
    let root = URL(fileURLWithPath: args[0]).standardizedFileURL.resolvingSymlinksInPath()
    let output = URL(fileURLWithPath: args[1]).standardizedFileURL.resolvingSymlinksInPath()
    let version = args[2], build = args[3], commit = args[4]
    try require(version.range(of: #"^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$"#, options: .regularExpression) != nil, "Invalid semantic version")
    try require(build.range(of: #"^[1-9][0-9]{0,8}$"#, options: .regularExpression) != nil, "Invalid build number")
    try require(commit.range(of: #"^[a-f0-9]{6,40}$"#, options: .regularExpression) != nil, "Invalid commit")
    // Only generated output may be replaced. Never remove a repository source directory.
    let fm = FileManager.default
    try require(output.path != root.path && !root.path.hasPrefix(output.path + "/"), "Output contains repository")
    try require(!output.path.hasPrefix(root.path + "/") || output.path.hasPrefix(root.path + "/dist/"), "Output must be dist/ or outside repository")
    if fm.fileExists(atPath: output.path) {
        try require(fm.fileExists(atPath: output.appendingPathComponent(".tutoframe-generated").path), "Output is not a generated site")
    }
    let dmg = URL(fileURLWithPath: args[5])
    let infoURL = dmg.deletingLastPathComponent().appendingPathComponent("TutoFrame.app/Contents/Info.plist")
    let info = try PropertyListSerialization.propertyList(from: Data(contentsOf: infoURL), format: nil) as? [String: Any]
    try require(info?["CFBundleShortVersionString"] as? String == version && info?["CFBundleVersion"] as? String == build, "Website version does not match packaged app")
    let deliveryURL = dmg.deletingLastPathComponent().appendingPathComponent("TutoFrame-delivery.plist")
    let delivery = try PropertyListSerialization.propertyList(from: Data(contentsOf: deliveryURL), format: nil) as? [String: String]
    let digest = try sha256(dmg)
    try require(delivery?["version"] == version && delivery?["build"] == build && delivery?["sha256"] == digest,
                "Installer does not match the manifest from verified DMG mount")
    let size = try dmg.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
    try require(size.isRegularFile == true && (size.fileSize ?? 0) > 0, "Missing or empty installer")
    let appRoot = infoURL.deletingLastPathComponent().deletingLastPathComponent()
    var appBytes: Int64 = 0
    var enumerationError: (any Error)?
    guard let files = fm.enumerator(at: appRoot, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey], errorHandler: { _, error in enumerationError = error; return false }) else { throw DeliveryError(description: "Cannot measure app bundle") }
    for case let file as URL in files {
        let values = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        if values.isRegularFile == true && values.isSymbolicLink != true { appBytes += Int64(values.fileSize ?? 0) }
    }
    if let enumerationError { throw enumerationError }
    try require(appBytes > 0, "Cannot measure empty app bundle")
    let release = "https://github.com/khanhpn/tuto_frame/releases/tag/v\(version)"
    let metadata = Metadata(version: version, build: build, commit: commit, channel: "development-preview",
        releaseURL: release, downloadURL: "https://github.com/khanhpn/tuto_frame/releases/download/v\(version)/TutoFrame-arm64.dmg",
        sha256: digest, bytes: Int64(size.fileSize ?? 0), appBytes: appBytes, minimumOS: "15.0", webcamMinimumOS: "15.2", architecture: "arm64", signing: "ad-hoc; not notarized")
    let parent = output.deletingLastPathComponent()
    try fm.createDirectory(at: parent, withIntermediateDirectories: true)
    let stage = parent.appendingPathComponent(".site-\(UUID().uuidString)")
    try fm.copyItem(at: root.appendingPathComponent("site"), to: stage)
    defer { if fm.fileExists(atPath: stage.path) { try? fm.removeItem(at: stage) } }
    try fm.copyItem(at: root.appendingPathComponent("docs/assets"), to: stage.appendingPathComponent("assets"))
    let downloadSize = String(format: "%.1f MB", locale: Locale(identifier: "en_US_POSIX"), Double(metadata.bytes) / 1_000_000)
    let appSize = String(format: "%.1f MB", locale: Locale(identifier: "en_US_POSIX"), Double(appBytes) / 1_000_000)
    let substitutions = ["APP_SIZE": appSize, "DOWNLOAD_SIZE": downloadSize, "VERSION": version, "BUILD": build, "COMMIT": String(commit.prefix(12)), "RELEASE_URL": release, "DOWNLOAD_URL": metadata.downloadURL, "SHA256": metadata.sha256]
    for page in ["index.html", "guide.html"] {
        let url = stage.appendingPathComponent(page)
        var text = try String(contentsOf: url, encoding: .utf8)
        for (key, value) in substitutions { text = text.replacingOccurrences(of: "{{\(key)}}", with: html(value)) }
        try require(!text.contains("{{"), "Unresolved site template token")
        try text.write(to: url, atomically: true, encoding: .utf8)
    }
    let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    try encoder.encode(metadata).write(to: stage.appendingPathComponent("version.json"), options: .atomic)
    try Data().write(to: stage.appendingPathComponent(".nojekyll"))
    try Data().write(to: stage.appendingPathComponent(".tutoframe-generated"))
    let backup = parent.appendingPathComponent(".site-backup-\(UUID().uuidString)")
    let existed = fm.fileExists(atPath: output.path)
    if existed { try fm.moveItem(at: output, to: backup) }
    do { try fm.moveItem(at: stage, to: output) }
    catch { if existed { try fm.moveItem(at: backup, to: output) }; throw error }
    if existed { try fm.removeItem(at: backup) }
    print("Generated site \(output.path), version \(version), SHA-256 \(metadata.sha256)")
} catch {
    fputs("Site generation failed: \(error)\n", stderr)
    exit(1)
}
