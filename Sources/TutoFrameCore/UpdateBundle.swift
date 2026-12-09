import Foundation

public enum UpdateBundle {
    public static func validate(_ app: URL, version: String, build: String) throws {
        let fm = FileManager.default
        guard app.pathExtension == "app", app.standardizedFileURL == app.resolvingSymlinksInPath().standardizedFileURL,
              let info = try PropertyListSerialization.propertyList(from: Data(contentsOf: app.appendingPathComponent("Contents/Info.plist")), format: nil) as? [String: Any],
              info["CFBundleIdentifier"] as? String == "com.khanhpham.tutoframe",
              info["CFBundleExecutable"] as? String == "TutoFrame",
              info["CFBundleShortVersionString"] as? String == version,
              info["CFBundleVersion"] as? String == build,
              let minimum = info["LSMinimumSystemVersion"] as? String,
              minimum.compare("\(ProcessInfo.processInfo.operatingSystemVersion.majorVersion).\(ProcessInfo.processInfo.operatingSystemVersion.minorVersion).\(ProcessInfo.processInfo.operatingSystemVersion.patchVersion)", options: .numeric) != .orderedDescending,
              fm.isExecutableFile(atPath: app.appendingPathComponent("Contents/MacOS/TutoFrame").path) else { throw UpdateInstallError.bundle }
        try command("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path])
        try command("/usr/bin/lipo", ["-verify_arch", "arm64", app.appendingPathComponent("Contents/MacOS/TutoFrame").path])
    }
    /// Called only from a background actor or helper process, never the UI actor.
    public static func command(_ executable: String, _ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable); process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice; process.standardError = FileHandle.nullDevice
        try process.run()
        let deadline = Date().addingTimeInterval(60)
        while process.isRunning {
            if Date() >= deadline { process.terminate(); throw UpdateInstallError.timeout }
            Thread.sleep(forTimeInterval: 0.02)
        }
        guard process.terminationStatus == 0 else { throw UpdateInstallError.command }
    }
}
