import Foundation
import Testing
@testable import TutoFrameMedia

@Test func finalMoveNeverOverwritesExistingMedia() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    let storage = LocalRecordingFileSystem()
    try storage.createDirectory(directory, intermediate: false)
    defer { try? FileManager.default.removeItem(at: directory) }
    let source = directory.appendingPathComponent("source")
    let destination = directory.appendingPathComponent("existing")
    try Data([1, 2, 3]).write(to: source)
    try Data([4, 5, 6]).write(to: destination)
    #expect(throws: (any Error).self) { try storage.move(source, to: destination) }
    #expect(try Data(contentsOf: source) == Data([1, 2, 3]))
    #expect(try Data(contentsOf: destination) == Data([4, 5, 6]))
    #expect(throws: (any Error).self) { try storage.removeEmptyDirectory(directory) }
}

@Test func corruptMediaCannotPassValidation() async throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4")
    try Data([0, 1, 2, 3]).write(to: url)
    defer { try? FileManager.default.removeItem(at: url) }
    do {
        _ = try await NativeMediaValidator().validate(url)
        Issue.record("Corrupt video was accepted")
    } catch {}
}
