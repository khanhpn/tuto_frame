import Foundation
import Testing
@testable import TutoFrameCore

@Test func nativeQualityPreservesRetinaPixelsWithoutUpscaling() throws {
    var settings = RecordingSettings()
    #expect(settings.quality == .native)
    let retina = try CaptureGeometry.fit(width: 3024, height: 1964, maximumWidth: settings.maximumWidth, maximumHeight: settings.maximumHeight)
    #expect(retina.width == 3024 && retina.height == 1964)
    settings.quality = .fourK
    let fourK = try CaptureGeometry.fit(width: 6016, height: 3384, maximumWidth: settings.maximumWidth, maximumHeight: settings.maximumHeight)
    #expect(fourK.width == 3840 && fourK.height == 2160)
    let small = try CaptureGeometry.fit(width: 800, height: 600, maximumWidth: settings.maximumWidth, maximumHeight: settings.maximumHeight)
    #expect(small.width == 800 && small.height == 600)
}

@Test func legacyFixed1080CapMigratesButExplicitQualityRoundTrips() throws {
    let old = Data(#"{"framesPerSecond":30,"maximumWidth":1920,"maximumHeight":1080,"codec":"HEVC","systemAudio":false,"microphone":false,"showCursor":true,"countdown":3}"#.utf8)
    let migrated = try JSONDecoder().decode(RecordingSettings.self, from: old)
    #expect(migrated.quality == .native)
    var explicit = RecordingSettings(); explicit.quality = .fullHD; explicit.systemAudio = true
    let restored = try JSONDecoder().decode(RecordingSettings.self, from: JSONEncoder().encode(explicit))
    #expect(restored == explicit)
    #expect(restored.quality == .fullHD)
    #expect(throws: (any Error).self) { try JSONDecoder().decode(RecordingSettings.self, from: Data(#"{"qualitySchemaVersion":99}"#.utf8)) }
}
