import Foundation
import AVFoundation
import TutoFrameCore

public struct MediaFacts: Sendable {
    public let duration: Double
    public let width: Double
    public let height: Double
    public let audioTracks: Int
}
public protocol MediaValidating: Sendable {
    func validate(_ url: URL) async throws -> MediaFacts
}
public struct NativeMediaValidator: MediaValidating {
    public init() {}
    public func validate(_ url: URL) async throws -> MediaFacts {
        let asset = AVURLAsset(url: url)
        let playable = try await asset.load(.isPlayable)
        let duration = try await asset.load(.duration).seconds
        let videoTracks = try await asset.loadTracks(withMediaType: .video)
        guard playable, duration.isFinite, duration > 0, let video = videoTracks.first else { throw RecordingError.invalid("Output is not a playable video with a positive duration.") }
        let size = try await video.load(.naturalSize)
        let audio = try await asset.loadTracks(withMediaType: .audio)
        guard size.width > 0, size.height > 0 else { throw RecordingError.invalid("Output has invalid video dimensions.") }
        return MediaFacts(duration: duration, width: size.width, height: size.height, audioTracks: audio.count)
    }
}

public protocol RecordingFileSystem: Sendable {
    func createDirectory(_ url: URL, intermediate: Bool) throws
    func availableCapacity(_ url: URL) throws -> Int64?
    func fileSize(_ url: URL) throws -> Int
    func move(_ source: URL, to destination: URL) throws
    func removeEmptyDirectory(_ url: URL) throws
}
public struct LocalRecordingFileSystem: RecordingFileSystem {
    public init() {}
    public func createDirectory(_ url: URL, intermediate: Bool) throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: intermediate)
    }
    public func availableCapacity(_ url: URL) throws -> Int64? {
        try url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]).volumeAvailableCapacityForImportantUsage
    }
    public func fileSize(_ url: URL) throws -> Int { try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0 }
    public func move(_ source: URL, to destination: URL) throws {
        // moveItem fails on an existing destination; source media is never overwritten.
        try FileManager.default.moveItem(at: source, to: destination)
    }
    public func removeEmptyDirectory(_ url: URL) throws {
        guard try FileManager.default.contentsOfDirectory(atPath: url.path).isEmpty else { throw RecordingError.invalid("Staging folder is not empty; it was preserved.") }
        try FileManager.default.removeItem(at: url)
    }
}
