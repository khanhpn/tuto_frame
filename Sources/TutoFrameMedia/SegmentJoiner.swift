import Foundation
import AVFoundation
import TutoFrameCore

public protocol SegmentJoining: Sendable {
    func join(_ sources: [URL], destination: URL) async throws -> URL
}
/// Concatenates finalized segments so pauses contribute no black frames or silent time.
public actor NativeSegmentJoiner: SegmentJoining {
    private let validator: any MediaValidating
    public init(validator: any MediaValidating = NativeMediaValidator()) { self.validator = validator }
    public func join(_ sources: [URL], destination: URL) async throws -> URL {
        guard !sources.isEmpty, !FileManager.default.fileExists(atPath: destination.path) else { throw RecordingError.invalid("No completed recording segments or export already exists.") }
        if sources.count == 1 { return sources[0] }
        let composition = AVMutableComposition()
        guard let video = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else { throw RecordingError.invalid("Cannot create the joined video track.") }
        var audio: [AVMutableCompositionTrack] = []
        var cursor = CMTime.zero
        var expectedSize: CGSize?
        var expectedTransform: CGAffineTransform?
        for url in sources {
            _ = try await validator.validate(url)
            let asset = AVURLAsset(url: url)
            guard let source = try await asset.loadTracks(withMediaType: .video).first else { throw RecordingError.invalid("A recording segment has no video.") }
            let range = try await source.load(.timeRange), size = try await source.load(.naturalSize), transform = try await source.load(.preferredTransform)
            guard range.duration.isNumeric, range.duration.seconds > 0 else { throw RecordingError.invalid("A recording segment is empty.") }
            if let expectedSize, let expectedTransform {
                guard size == expectedSize, transform == expectedTransform else { throw RecordingError.invalid("The source dimensions changed between segments. Original segments were retained; choose a fixed display or region before recording again.") }
            } else { expectedSize = size; expectedTransform = transform; video.preferredTransform = transform }
            try video.insertTimeRange(range, of: source, at: cursor)
            let tracks = try await asset.loadTracks(withMediaType: .audio)
            for (index, track) in tracks.enumerated() {
                while audio.count <= index {
                    guard let lane = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else { throw RecordingError.invalid("Cannot create a joined audio track.") }
                    audio.append(lane)
                }
                let soundRange = try await track.load(.timeRange)
                let overlap = CMTimeRangeGetIntersection(range, otherRange: soundRange)
                if overlap.duration.isNumeric, overlap.duration.seconds > 0 {
                    try audio[index].insertTimeRange(overlap, of: track, at: cursor + overlap.start - range.start)
                }
            }
            cursor = cursor + range.duration
        }
        guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough), exporter.supportedFileTypes.contains(.mp4) else { throw RecordingError.invalid("Lossless segment joining is unavailable. Source files were preserved.") }
        let temporary = destination.deletingLastPathComponent().appendingPathComponent(".joined-\(UUID().uuidString).mp4")
        do {
            try await exporter.export(to: temporary, as: .mp4)
            let facts = try await validator.validate(temporary)
            guard abs(facts.duration - cursor.seconds) <= 0.15 else { throw RecordingError.invalid("The joined duration did not match its segments. Original files were preserved.") }
            try FileManager.default.moveItem(at: temporary, to: destination)
            return destination
        } catch {
            // Finalized source segments are never removed, including on cancellation.
            try? FileManager.default.removeItem(at: temporary)
            throw error
        }
    }
}
