import Foundation
import Testing
import TutoFrameCore
@testable import TutoFrameMedia

@Test func cameraSessionStoreReopensAndRejectsTraversalAndSymlinks() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: root) }
    var options = WebcamSettings(); options.deviceID = "fixture"
    let store = CameraSessionStore(), id = UUID()
    let folder = try await store.create(in: root, id: id, overlay: options)
    var manifest = try await store.load(folder)
    #expect(manifest.id == id)
    manifest.screen = "media/screen.mp4"; manifest.camera = "media/camera.mov"; manifest.state = "sourcesReady"
    try await store.save(manifest, in: folder)
    #expect(try await store.load(folder).screen == "media/screen.mp4")
    do { _ = try await store.create(in: root, id: id, overlay: options); Issue.record("Session folder was overwritten") } catch {}
    do { _ = try await store.resolve("../outside.mp4", in: folder); Issue.record("Traversal accepted") } catch {}
    try FileManager.default.createSymbolicLink(at: folder.appendingPathComponent("escape"), withDestinationURL: root)
    do { _ = try await store.resolve("escape/outside.mp4", in: folder); Issue.record("Escaping symlink accepted") } catch {}
    manifest.schemaVersion = 2
    do { try await store.save(manifest, in: folder); Issue.record("Unknown manifest schema accepted") } catch {}
    #expect(try await store.load(folder).schemaVersion == 1)
}
