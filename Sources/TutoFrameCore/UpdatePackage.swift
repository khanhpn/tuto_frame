import Foundation
import CryptoKit
import Darwin

public struct UpdatePackage: Codable, Sendable {
    public let version: String, build: String, downloadURL: String, sha256: String, architecture: String
    public let bytes: Int64
    public init(version: String, build: String, downloadURL: String, sha256: String, architecture: String, bytes: Int64) {
        self.version = version; self.build = build; self.downloadURL = downloadURL
        self.sha256 = sha256; self.architecture = architecture; self.bytes = bytes
    }
    public func validate(current: AppVersion) throws -> URL {
        let parsed = try AppVersion(version)
        guard parsed > current, version == parsed.description, architecture == "arm64",
              build.range(of: #"^[1-9][0-9]{0,8}$"#, options: .regularExpression) != nil,
              bytes > 0, bytes <= 536_870_912,
              sha256.range(of: #"^[a-f0-9]{64}$"#, options: .regularExpression) != nil,
              let url = URL(string: downloadURL), url.absoluteString == "https://github.com/khanhpn/tuto_frame/releases/download/v\(version)/TutoFrame-arm64.dmg" else {
            throw UpdateInstallError.invalidPackage
        }
        return url
    }
    public func verify(_ file: URL) throws {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hash = SHA256(), count: Int64 = 0
        while let data = try handle.read(upToCount: 65_536), !data.isEmpty {
            count += Int64(data.count)
            guard count <= bytes else { throw UpdateInstallError.integrity }
            hash.update(data: data)
        }
        let digest = hash.finalize().map { String(format: "%02x", $0) }.joined()
        guard count == bytes, digest == sha256 else { throw UpdateInstallError.integrity }
    }
}
public enum UpdateInstallError: String, Error, LocalizedError, Sendable {
    case invalidPackage = "The update metadata is invalid or does not describe a newer ARM64 release."
    case integrity = "The update download failed its size or SHA-256 check. Nothing was installed."
    case diskSpace = "There is not enough free space to prepare this update. Free space and try again."
    case location = "Move TutoFrame to a writable Applications folder before updating. Apps running from a DMG cannot be replaced."
    case bundle = "The downloaded app failed identity, version, architecture or signature verification."
    case command = "A native update verification command failed. The current app was preserved."
    case timeout = "The update operation timed out. The current app was preserved."
    public var errorDescription: String? { rawValue }
}

/// File moves are isolated so interrupted installation always retains a recoverable previous app.
public enum UpdateReplacement {
    private static func canonicalParent(_ url: URL) throws -> String {
        let path = url.deletingLastPathComponent().path
        guard let resolved = realpath(path, nil) else { throw UpdateInstallError.location }
        defer { free(resolved) }
        return String(cString: resolved)
    }
    public static func replace(staged: URL, target: URL, backup: URL,
                               move: (URL, URL) throws -> Void = { try FileManager.default.moveItem(at: $0, to: $1) }) throws {
        let fm = FileManager.default
        let parent = try canonicalParent(target)
        guard try canonicalParent(staged) == parent,
              try canonicalParent(backup) == parent,
              staged != target, backup != target, backup != staged,
              fm.fileExists(atPath: staged.path), fm.fileExists(atPath: target.path),
              !fm.fileExists(atPath: backup.path) else { throw UpdateInstallError.location }
        try move(target, backup)
        do { try move(staged, target) }
        catch {
            // If restoration itself fails, leave the backup untouched for manual recovery.
            try move(backup, target)
            throw error
        }
    }
}
