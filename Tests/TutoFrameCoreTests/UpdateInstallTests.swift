import Foundation
import CryptoKit
import Testing
@testable import TutoFrameCore

@Test func updatePackageRejectsTamperingForeignURLsAndDowngrades() throws {
    let data = Data("installer integrity fixture".utf8)
    let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: file) }
    try data.write(to: file)
    let package = UpdatePackage(version: "0.2.10", build: "10", downloadURL: "https://github.com/khanhpn/tuto_frame/releases/download/v0.2.10/TutoFrame-arm64.dmg", sha256: digest, architecture: "arm64", bytes: Int64(data.count))
    #expect(try package.validate(current: AppVersion("0.2.9")).scheme == "https")
    try package.verify(file)
    #expect(throws: (any Error).self) { try package.validate(current: AppVersion("0.2.10")) }
    let foreign = UpdatePackage(version: "0.2.10", build: "10", downloadURL: "https://evil.invalid/update", sha256: digest, architecture: "arm64", bytes: 20)
    #expect(throws: (any Error).self) { try foreign.validate(current: AppVersion("0.2.9")) }
    try Data("tampered".utf8).write(to: file)
    #expect(throws: (any Error).self) { try package.verify(file) }
}
@Test func updateReplacementKeepsBackupAndRejectsExistingBackup() throws {
    let fm = FileManager.default, root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: root) }
    let target = root.appendingPathComponent("TutoFrame.app"), staged = root.appendingPathComponent("new.app"), backup = root.appendingPathComponent("old.app")
    try Data("old".utf8).write(to: target); try Data("new".utf8).write(to: staged)
    try UpdateReplacement.replace(staged: staged, target: target, backup: backup)
    #expect(try Data(contentsOf: target) == Data("new".utf8))
    #expect(try Data(contentsOf: backup) == Data("old".utf8))
    try Data("another".utf8).write(to: staged)
    #expect(throws: (any Error).self) { try UpdateReplacement.replace(staged: staged, target: target, backup: backup) }
    #expect(try Data(contentsOf: target) == Data("new".utf8))
}

@Test func failedUpdateMoveRestoresPreviousApp() throws {
    let fm = FileManager.default, root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: root) }
    let target = root.appendingPathComponent("app"), staged = root.appendingPathComponent("stage"), backup = root.appendingPathComponent("backup")
    try Data("previous".utf8).write(to: target); try Data("new".utf8).write(to: staged)
    #expect(throws: (any Error).self) {
        try UpdateReplacement.replace(staged: staged, target: target, backup: backup) { from, to in
            if from == staged { throw CocoaError(.fileWriteNoPermission) }
            try fm.moveItem(at: from, to: to)
        }
    }
    #expect(try Data(contentsOf: target) == Data("previous".utf8))
    #expect(try Data(contentsOf: staged) == Data("new".utf8))
    #expect(!fm.fileExists(atPath: backup.path))
}
