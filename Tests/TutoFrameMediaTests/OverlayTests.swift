import Foundation
import AVFoundation
import CoreVideo
import CoreGraphics
import Testing
import TutoFrameCore
@testable import TutoFrameMedia

@Test func nativeOverlayRendersCameraAndPreservesSources() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: folder) }
    let screen = folder.appendingPathComponent("screen.mp4"), camera = folder.appendingPathComponent("camera.mov"), result = folder.appendingPathComponent("result.mp4")
    try await makeColorMovie(screen, width: 320, height: 180, red: 240, blue: 0)
    try await makeColorMovie(camera, width: 80, height: 60, red: 0, blue: 240)
    try await addToneToScreen(screen, folder: folder)
    let screenBefore = try Data(contentsOf: screen), cameraBefore = try Data(contentsOf: camera)
    var options = WebcamSettings(); options.deviceID = "synthetic-fixture"; options.widthFraction = 0.25; options.corner = .bottomRight
    _ = try await OverlayExporter().export(OverlayExportRequest(screenURL: screen, cameraURL: camera, screenStart: 100, cameraStart: 100, settings: options, destination: result))
    let facts = try await NativeMediaValidator().validate(result)
    #expect(facts.width == 320 && facts.height == 180)
    #expect(facts.audioTracks == 1)
    let image = try await AVAssetImageGenerator(asset: AVURLAsset(url: result)).image(at: CMTime(seconds: 0.5, preferredTimescale: 600)).image
    let face = try pixel(image, x: 280, y: 145)
    let background = try pixel(image, x: 100, y: 80)
    #expect(face[2] > 150 && face[0] < 100)
    #expect(background[0] > 150 && background[2] < 100)
    #expect(try Data(contentsOf: screen) == screenBefore)
    #expect(try Data(contentsOf: camera) == cameraBefore)
    // Existing exports are protected, including when recording sources are still available.
    do {
        _ = try await OverlayExporter().export(OverlayExportRequest(screenURL: screen, cameraURL: camera, screenStart: 100, cameraStart: 100, settings: options, destination: result))
        Issue.record("An existing export was overwritten")
    } catch {}
}

private func addToneToScreen(_ screen: URL, folder: URL) async throws {
    let tone = folder.appendingPathComponent("tone.wav")
    var pcm = Data()
    for index in 0..<96_000 {
        appendLE(Int16(sin(Double(index) * 2 * .pi * 440 / 48_000) * 8192), to: &pcm)
    }
    var wav = Data("RIFF".utf8); appendLE(UInt32(36 + pcm.count), to: &wav)
    wav.append(Data("WAVEfmt ".utf8)); appendLE(UInt32(16), to: &wav)
    appendLE(UInt16(1), to: &wav); appendLE(UInt16(1), to: &wav)
    appendLE(UInt32(48_000), to: &wav); appendLE(UInt32(96_000), to: &wav)
    appendLE(UInt16(2), to: &wav); appendLE(UInt16(16), to: &wav)
    wav.append(Data("data".utf8)); appendLE(UInt32(pcm.count), to: &wav); wav.append(pcm)
    try wav.write(to: tone)
    let composition = AVMutableComposition(), asset = AVURLAsset(url: screen), sound = AVURLAsset(url: tone)
    guard let sourceVideo = try await asset.loadTracks(withMediaType: .video).first,
          let sourceAudio = try await sound.loadTracks(withMediaType: .audio).first,
          let video = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
          let audio = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid),
          let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else { throw RecordingError.invalid("Tone fixture composition failed") }
    let range = CMTimeRange(start: .zero, duration: CMTime(value: 2, timescale: 1))
    try video.insertTimeRange(range, of: sourceVideo, at: .zero); try audio.insertTimeRange(range, of: sourceAudio, at: .zero)
    let augmented = folder.appendingPathComponent("with-tone.mp4")
    try await exporter.export(to: augmented, as: .mp4)
    try FileManager.default.removeItem(at: screen); try FileManager.default.moveItem(at: augmented, to: screen)
}
private func appendLE<T: FixedWidthInteger>(_ value: T, to data: inout Data) {
    var little = value.littleEndian
    withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
}

private func makeColorMovie(_ url: URL, width: Int, height: Int, red: UInt8, blue: UInt8, rightGreen: Bool = false, transform: CGAffineTransform = .identity) async throws {
    let writer = try AVAssetWriter(outputURL: url, fileType: url.pathExtension == "mov" ? .mov : .mp4)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height])
    input.transform = transform
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
    guard writer.canAdd(input) else { throw RecordingError.invalid("Fixture input unavailable") }
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? RecordingError.invalid("Fixture writer start failed") }
    writer.startSession(atSourceTime: .zero)
    for index in 0..<4 {
        for _ in 0..<200 where !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
        guard input.isReadyForMoreMediaData else { throw RecordingError.invalid("Fixture writer readiness timeout") }
        var pixelBuffer: CVPixelBuffer?
        guard CVPixelBufferCreate(kCFAllocatorDefault, width, height, kCVPixelFormatType_32BGRA, nil, &pixelBuffer) == kCVReturnSuccess, let pixelBuffer else { throw RecordingError.invalid("Fixture frame allocation failed") }
        CVPixelBufferLockBaseAddress(pixelBuffer, [])
        if let base = CVPixelBufferGetBaseAddress(pixelBuffer) {
            let ptr = base.assumingMemoryBound(to: UInt8.self), rowBytes = CVPixelBufferGetBytesPerRow(pixelBuffer)
            for y in 0..<height { for x in 0..<width {
                let offset = y * rowBytes + x * 4
                let greenHalf = rightGreen && x >= width / 2
                ptr[offset] = greenHalf ? 0 : blue; ptr[offset + 1] = greenHalf ? 240 : 0; ptr[offset + 2] = red; ptr[offset + 3] = 255
            } }
        }
        CVPixelBufferUnlockBaseAddress(pixelBuffer, [])
        guard adaptor.append(pixelBuffer, withPresentationTime: CMTime(value: Int64(index), timescale: 2)) else { throw writer.error ?? RecordingError.invalid("Fixture append failed") }
    }
    writer.endSession(atSourceTime: CMTime(value: 2, timescale: 1)); input.markAsFinished()
    await writer.finishWriting()
    guard writer.status == .completed else { throw writer.error ?? RecordingError.invalid("Fixture finalization failed") }
}
private func pixel(_ image: CGImage, x: Int, y: Int) throws -> [UInt8] {
    guard let cropped = image.cropping(to: CGRect(x: x, y: y, width: 1, height: 1)), let space = CGColorSpace(name: CGColorSpace.sRGB) else { throw RecordingError.invalid("Cannot inspect rendered fixture") }
    var bytes = [UInt8](repeating: 0, count: 4)
    try bytes.withUnsafeMutableBytes { buffer in
        guard let context = CGContext(data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { throw RecordingError.invalid("Cannot inspect pixel") }
        context.draw(cropped, in: CGRect(x: 0, y: 0, width: 1, height: 1))
    }
    return bytes
}

private actor FinishGateValidator: MediaValidating {
    var entered = false
    private var gate: CheckedContinuation<Void, Never>?
    func validate(_ url: URL) async throws -> MediaFacts {
        entered = true
        await withCheckedContinuation { gate = $0 }
        return MediaFacts(duration: 2, width: 320, height: 180, audioTracks: 0)
    }
    func release() { gate?.resume(); gate = nil }
}
@Test func cancellingAfterRenderNeverPublishesOrChangesSources() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: folder) }
    let screen = folder.appendingPathComponent("screen.mp4"), camera = folder.appendingPathComponent("camera.mov"), result = folder.appendingPathComponent("cancelled.mp4")
    try await makeColorMovie(screen, width: 320, height: 180, red: 240, blue: 0)
    try await makeColorMovie(camera, width: 80, height: 60, red: 0, blue: 240)
    let screenBefore = try Data(contentsOf: screen), cameraBefore = try Data(contentsOf: camera)
    var options = WebcamSettings(); options.deviceID = "fixture"
    let gate = FinishGateValidator(), exporter = OverlayExporter(validator: gate)
    let task = Task { try await exporter.export(OverlayExportRequest(screenURL: screen, cameraURL: camera, screenStart: 100, cameraStart: 100, settings: options, destination: result)) }
    for _ in 0..<1000 { if await gate.entered { break }; try await Task.sleep(for: .milliseconds(10)) }
    #expect(await gate.entered)
    await exporter.cancel()
    await gate.release()
    do { _ = try await task.value; Issue.record("Cancelled export was published") } catch {}
    #expect(!FileManager.default.fileExists(atPath: result.path))
    #expect(try Data(contentsOf: screen) == screenBefore)
    #expect(try Data(contentsOf: camera) == cameraBefore)
    #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).allSatisfy { !$0.hasPrefix(".overlay-") })
}

@Test(arguments: OverlayCorner.allCases) func nativeMirrorAndCornerRenderMatchOptions(corner: OverlayCorner) async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: folder) }
    let screen = folder.appendingPathComponent("screen.mp4"), camera = folder.appendingPathComponent("camera.mov"), result = folder.appendingPathComponent("mirrored.mp4")
    try await makeColorMovie(screen, width: 320, height: 180, red: 240, blue: 0)
    try await makeColorMovie(camera, width: 80, height: 60, red: 0, blue: 240, rightGreen: true)
    let before = try Data(contentsOf: camera)
    var options = WebcamSettings(); options.deviceID = "fixture"; options.corner = corner; options.mirrored = true
    _ = try await OverlayExporter().export(OverlayExportRequest(screenURL: screen, cameraURL: camera, screenStart: 100, cameraStart: 100, settings: options, destination: result))
    let image = try await AVAssetImageGenerator(asset: AVURLAsset(url: result)).image(at: CMTime(seconds: 0.5, preferredTimescale: 600)).image
    let left = corner == .topLeft || corner == .bottomLeft
    let top = corner == .topLeft || corner == .topRight
    // Literal sample locations independently describe the expected 80×60 face rectangle.
    let x = left ? 26 : 254, y = top ? 34 : 146
    let green = try pixel(image, x: x, y: y), blue = try pixel(image, x: x + 40, y: y)
    #expect(green[1] > 150 && green[2] < 100)
    #expect(blue[2] > 150 && blue[1] < 100)
    #expect(try Data(contentsOf: camera) == before)
}

@Test(arguments: [WebcamShape.circle, .rounded, .rectangle]) func nativeShapeMaskPreservesBackgroundAtCorners(shape: WebcamShape) async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: folder) }
    let screen = folder.appendingPathComponent("screen.mp4"), camera = folder.appendingPathComponent("camera.mov"), result = folder.appendingPathComponent("shape.mp4")
    try await makeColorMovie(screen, width: 320, height: 180, red: 240, blue: 0)
    try await makeColorMovie(camera, width: 80, height: 60, red: 0, blue: 240)
    var options = WebcamSettings(); options.deviceID = "fixture"; options.shape = shape
    _ = try await OverlayExporter().export(OverlayExportRequest(screenURL: screen, cameraURL: camera, screenStart: 100, cameraStart: 100, settings: options, destination: result))
    let image = try await AVAssetImageGenerator(asset: AVURLAsset(url: result)).image(at: CMTime(seconds: 0.5, preferredTimescale: 600)).image
    let corner = try pixel(image, x: 235, y: shape == .circle ? 97 : 117)
    let center = try pixel(image, x: 274, y: shape == .circle ? 136 : 146)
    #expect(center[2] > 150 && center[0] < 100)
    if shape == .rectangle { #expect(corner[2] > 150 && corner[0] < 100) }
    else { #expect(corner[0] > 150 && corner[2] < 100) }
}

@Test(arguments: [-1.0, 1.0]) func nativeOverlayKeepsScreenVisibleOutsideCameraTimeRange(cameraOffset: Double) async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: folder) }
    let screen = folder.appendingPathComponent("screen.mp4"), camera = folder.appendingPathComponent("camera.mov"), result = folder.appendingPathComponent("result.mp4")
    try await makeColorMovie(screen, width: 320, height: 180, red: 240, blue: 0)
    try await makeColorMovie(camera, width: 80, height: 60, red: 0, blue: 240)
    var options = WebcamSettings(); options.deviceID = "fixture"; options.shape = .rectangle
    _ = try await OverlayExporter().export(OverlayExportRequest(screenURL: screen, cameraURL: camera, screenStart: 100, cameraStart: 100 + cameraOffset, settings: options, destination: result))
    let generator = AVAssetImageGenerator(asset: AVURLAsset(url: result))
    generator.requestedTimeToleranceBefore = .zero; generator.requestedTimeToleranceAfter = .zero
    let outsideTime = cameraOffset > 0 ? 0.5 : 1.5
    let insideTime = cameraOffset > 0 ? 1.5 : 0.5
    let outside = try await generator.image(at: CMTime(seconds: outsideTime, preferredTimescale: 600)).image
    let inside = try await generator.image(at: CMTime(seconds: insideTime, preferredTimescale: 600)).image
    let uncovered = try pixel(outside, x: 280, y: 145), covered = try pixel(inside, x: 280, y: 145)
    #expect(uncovered[0] > 150 && uncovered[2] < 100)
    #expect(covered[2] > 150 && covered[0] < 100)
    for image in [outside, inside] {
        let background = try pixel(image, x: 100, y: 80)
        #expect(background[0] > 150 && background[2] < 100)
    }
}

@Test func nativeOverlayPreservesRotatedScreenPixels() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: folder) }
    let screen = folder.appendingPathComponent("screen.mp4"), camera = folder.appendingPathComponent("camera.mov"), result = folder.appendingPathComponent("result.mp4")
    try await makeColorMovie(screen, width: 320, height: 180, red: 240, blue: 0, transform: CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 180, ty: 0))
    try await makeColorMovie(camera, width: 80, height: 60, red: 0, blue: 240)
    var options = WebcamSettings(); options.deviceID = "fixture"
    _ = try await OverlayExporter().export(OverlayExportRequest(screenURL: screen, cameraURL: camera, screenStart: 100, cameraStart: 100, settings: options, destination: result))
    let facts = try await NativeMediaValidator().validate(result)
    #expect(facts.width == 180 && facts.height == 320)
    let image = try await AVAssetImageGenerator(asset: AVURLAsset(url: result)).image(at: CMTime(seconds: 0.5, preferredTimescale: 600)).image
    let background = try pixel(image, x: 50, y: 50)
    #expect(background[0] > 150 && background[2] < 100)
}

@Test func nativeJoinedSegmentsHaveNoPauseGapAndPreserveOriginals() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: folder) }
    let first = folder.appendingPathComponent("first.mp4"), second = folder.appendingPathComponent("second.mp4"), output = folder.appendingPathComponent("joined.mp4")
    try await makeColorMovie(first, width: 320, height: 180, red: 240, blue: 0)
    try await makeColorMovie(second, width: 320, height: 180, red: 0, blue: 240)
    for (name, source) in [("first-tone", first), ("second-tone", second)] {
        let fixture = folder.appendingPathComponent(name)
        try FileManager.default.createDirectory(at: fixture, withIntermediateDirectories: false)
        try await addToneToScreen(source, folder: fixture)
    }
    let originals = try [Data(contentsOf: first), Data(contentsOf: second)]
    let result = try await NativeSegmentJoiner().join([first, second], destination: output)
    let facts = try await NativeMediaValidator().validate(result)
    #expect(abs(facts.duration - 4) < 0.1)
    #expect(facts.width == 320 && facts.height == 180)
    #expect(facts.audioTracks == 1)
    let audioTracks = try await AVURLAsset(url: result).loadTracks(withMediaType: .audio)
    let audio = try #require(audioTracks.first)
    let audioRange = try await audio.load(.timeRange)
    #expect(audioRange.start.seconds <= 0.02)
    #expect(CMTimeRangeGetEnd(audioRange).seconds >= 3.95)
    #expect(CMTimeRangeContainsTime(audioRange, time: CMTime(value: 2, timescale: 1)))
    let generator = AVAssetImageGenerator(asset: AVURLAsset(url: result))
    generator.requestedTimeToleranceBefore = .zero; generator.requestedTimeToleranceAfter = .zero
    let before = try await generator.image(at: CMTime(seconds: 1.5, preferredTimescale: 600)).image
    let after = try await generator.image(at: CMTime(seconds: 2.5, preferredTimescale: 600)).image
    let red = try pixel(before, x: 100, y: 80), blue = try pixel(after, x: 100, y: 80)
    #expect(red[0] > 150 && red[2] < 100)
    #expect(blue[2] > 150 && blue[0] < 100)
    #expect(try Data(contentsOf: first) == originals[0])
    #expect(try Data(contentsOf: second) == originals[1])
    do { _ = try await NativeSegmentJoiner().join([first, second], destination: output); Issue.record("An existing joined export was overwritten") } catch {}
}
