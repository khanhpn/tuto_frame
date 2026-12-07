import Foundation
import AVFoundation
import CoreVideo
import Testing
@testable import TutoFrameMedia

/// Exercises actual native writing and validation using two synthetic black frames.
@Test func nativeSyntheticMoviePassesValidation() async throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4")
    defer { try? FileManager.default.removeItem(at: url) }
    let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: 64,
        AVVideoHeightKey: 64
    ])
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
        kCVPixelBufferWidthKey as String: 64,
        kCVPixelBufferHeightKey as String: 64
    ])
    guard writer.canAdd(input) else { throw TestFailure(message: "Native writer rejected its video input") }
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? TestFailure(message: "Native writer did not start") }
    writer.startSession(atSourceTime: .zero)
    for index in 0...1 {
        for _ in 0..<100 where !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(10)) }
        guard input.isReadyForMoreMediaData else { throw TestFailure(message: "Synthetic input readiness timed out") }
        var buffer: CVPixelBuffer?
        let status = CVPixelBufferCreate(kCFAllocatorDefault, 64, 64, kCVPixelFormatType_32ARGB, nil, &buffer)
        guard status == kCVReturnSuccess, let buffer else { throw TestFailure(message: "Cannot allocate test frame") }
        CVPixelBufferLockBaseAddress(buffer, [])
        if let address = CVPixelBufferGetBaseAddress(buffer) { memset(address, 0, CVPixelBufferGetDataSize(buffer)) }
        CVPixelBufferUnlockBaseAddress(buffer, [])
        guard adaptor.append(buffer, withPresentationTime: CMTime(value: Int64(index), timescale: 1)) else { throw writer.error ?? TestFailure(message: "Synthetic append failed") }
    }
    input.markAsFinished()
    await writer.finishWriting()
    guard writer.status == .completed else { throw writer.error ?? TestFailure(message: "Synthetic writer failed to finalize") }
    let facts = try await NativeMediaValidator().validate(url)
    #expect(facts.width == 64)
    #expect(facts.height == 64)
    #expect(facts.duration >= 1)
    #expect(facts.audioTracks == 0)
}
private struct TestFailure: Error { let message: String }
