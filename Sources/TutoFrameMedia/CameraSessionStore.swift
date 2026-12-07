import Foundation
import TutoFrameCore

public struct CameraSessionManifest: Codable, Sendable {
    public var schemaVersion = 1
    public let id: UUID
    public var state = "recording"
    public var screen: String?
    public var camera: String?
    public var export: String?
    public var screenStart: Double?
    public var cameraStart: Double?
    public let overlay: WebcamSettings
    public var error: String?
    public init(id: UUID, overlay: WebcamSettings) { self.id = id; self.overlay = overlay }
}
public actor CameraSessionStore {
    public init() {}
    public func create(in destination: URL, id: UUID, overlay: WebcamSettings) throws -> URL {
        try overlay.validate()
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        let folder = destination.appendingPathComponent("TutoFrame-\(id.uuidString).tutoframe", isDirectory: true)
        guard !FileManager.default.fileExists(atPath: folder.path) else { throw RecordingError.invalid("Recording session already exists; source media was not overwritten.") }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        try FileManager.default.createDirectory(at: folder.appendingPathComponent("media"), withIntermediateDirectories: false)
        try FileManager.default.createDirectory(at: folder.appendingPathComponent("exports"), withIntermediateDirectories: false)
        try save(CameraSessionManifest(id: id, overlay: overlay), in: folder)
        return folder
    }
    public func resolve(_ relative: String, in folder: URL) throws -> URL {
        guard !relative.hasPrefix("/"), !relative.isEmpty, !relative.split(separator: "/", omittingEmptySubsequences: false).contains(where: { $0 == ".." || $0 == "." || $0.isEmpty }) else { throw RecordingError.invalid("Invalid relative media path.") }
        let root = folder.standardizedFileURL.resolvingSymlinksInPath()
        var resolved = root
        for component in relative.split(separator: "/") {
            resolved.appendPathComponent(String(component))
            do {
                let attributes = try FileManager.default.attributesOfItem(atPath: resolved.path)
                guard attributes[.type] as? FileAttributeType != .typeSymbolicLink else { throw RecordingError.invalid("Symbolic links are not permitted inside recording media paths.") }
            } catch let error as CocoaError where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile {
                // Output paths may not exist yet. Existing path components must still be checked.
            }
        }
        resolved = resolved.standardizedFileURL
        guard resolved.path.hasPrefix(root.path + "/") else { throw RecordingError.invalid("Media path escapes the recording session.") }
        return resolved
    }
    public func save(_ manifest: CameraSessionManifest, in folder: URL) throws {
        guard manifest.schemaVersion == 1 else { throw RecordingError.invalid("Unsupported recording manifest version.") }
        for path in [manifest.screen, manifest.camera, manifest.export].compactMap({ $0 }) { _ = try resolve(path, in: folder) }
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(manifest).write(to: resolve("manifest.json", in: folder), options: .atomic)
    }
    public func load(_ folder: URL) throws -> CameraSessionManifest {
        let url = try resolve("manifest.json", in: folder)
        guard let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size < 65_536 else { throw RecordingError.invalid("Recording manifest is too large.") }
        let manifest = try JSONDecoder().decode(CameraSessionManifest.self, from: Data(contentsOf: url))
        guard manifest.schemaVersion == 1 else { throw RecordingError.invalid("Unsupported recording manifest version.") }
        for path in [manifest.screen, manifest.camera, manifest.export].compactMap({ $0 }) { _ = try resolve(path, in: folder) }
        return manifest
    }
}
