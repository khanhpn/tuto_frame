import Foundation

public enum RecordingError: Error, LocalizedError, Sendable, Equatable {
    case invalid(String)
    public var errorDescription: String? { switch self { case .invalid(let message): message } }
}

public enum VideoCodec: String, CaseIterable, Codable, Sendable { case h264 = "H.264", hevc = "HEVC" }
public enum CaptureSource: Hashable, Codable, Sendable {
    case display(UInt32)
    case window(UInt32)
    case region(displayID: UInt32, rect: CaptureRegion)
}
public struct RecordingSettings: Codable, Sendable, Equatable {
    public var framesPerSecond = 30
    public var maximumWidth = 7680
    public var maximumHeight = 4320
    public private(set) var qualitySchemaVersion = 1
    public var codec: VideoCodec = .hevc
    public var systemAudio = false
    public var microphone = false
    public var showCursor = true
    public var webcam: WebcamSettings? = nil
    public var countdown = 3
    public init() {}
    public var quality: RecordingQuality {
        get { RecordingQuality.allCases.first { $0.maximumWidth == maximumWidth && $0.maximumHeight == maximumHeight } ?? .native }
        set { maximumWidth = newValue.maximumWidth; maximumHeight = newValue.maximumHeight }
    }
    private enum CodingKeys: String, CodingKey {
        case framesPerSecond, maximumWidth, maximumHeight, qualitySchemaVersion, codec, systemAudio, microphone, showCursor, webcam, countdown
    }
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        framesPerSecond = try values.decodeIfPresent(Int.self, forKey: .framesPerSecond) ?? 30
        maximumWidth = try values.decodeIfPresent(Int.self, forKey: .maximumWidth) ?? 7680
        maximumHeight = try values.decodeIfPresent(Int.self, forKey: .maximumHeight) ?? 4320
        let schema = try values.decodeIfPresent(Int.self, forKey: .qualitySchemaVersion)
        guard schema == nil || schema == 1 else { throw DecodingError.dataCorruptedError(forKey: .qualitySchemaVersion, in: values, debugDescription: "Unsupported recording quality schema.") }
        // Earlier UI always saved the fixed 1080p cap; it was not an explicit quality choice.
        if schema == nil, maximumWidth == 1920, maximumHeight == 1080 { quality = .native }
        qualitySchemaVersion = 1
        codec = try values.decodeIfPresent(VideoCodec.self, forKey: .codec) ?? .hevc
        systemAudio = try values.decodeIfPresent(Bool.self, forKey: .systemAudio) ?? false
        microphone = try values.decodeIfPresent(Bool.self, forKey: .microphone) ?? false
        showCursor = try values.decodeIfPresent(Bool.self, forKey: .showCursor) ?? true
        webcam = try values.decodeIfPresent(WebcamSettings.self, forKey: .webcam)
        countdown = try values.decodeIfPresent(Int.self, forKey: .countdown) ?? 3
    }
    public func validate() throws {
        try webcam?.validate()
        guard [24, 30, 60].contains(framesPerSecond) else { throw RecordingError.invalid("Choose 24, 30 or 60 fps.") }
        guard (2...7680).contains(maximumWidth), (2...4320).contains(maximumHeight), maximumWidth.isMultiple(of: 2), maximumHeight.isMultiple(of: 2) else { throw RecordingError.invalid("Video bounds must be even and within 2×2–7680×4320.") }
        guard (0...10).contains(countdown) else { throw RecordingError.invalid("Countdown must be between 0 and 10 seconds.") }
    }
}

public struct PixelSize: Sendable, Equatable { public let width: Int; public let height: Int }
public enum CaptureGeometry {
    public static func fit(width: Double, height: Double, maximumWidth: Int, maximumHeight: Int) throws -> PixelSize {
        guard width.isFinite, height.isFinite, width >= 2, height >= 2, maximumWidth >= 2, maximumHeight >= 2 else { throw RecordingError.invalid("Capture dimensions are invalid.") }
        let scale = min(1, Double(maximumWidth) / width, Double(maximumHeight) / height)
        return PixelSize(width: max(2, Int(width * scale) / 2 * 2), height: max(2, Int(height * scale) / 2 * 2))
    }
}

public enum RecordingState: String, Sendable { case idle, starting, recording, stopping, completed, failed, cleanupRequired }
public struct BackendCapabilities: Sendable {
    public let codecs: [VideoCodec]
    public let supportsPause: Bool
    public let supportsBitrate: Bool
    public init(codecs: [VideoCodec], supportsPause: Bool = false, supportsBitrate: Bool = false) {
        self.codecs = codecs; self.supportsPause = supportsPause; self.supportsBitrate = supportsBitrate
    }
}
public struct RecordingLifecycle: Sendable {
    public private(set) var state: RecordingState = .idle
    public private(set) var sessionID: UUID?
    public init() {}
    public mutating func begin() throws -> UUID {
        guard [.idle, .completed, .failed].contains(state) else { throw RecordingError.invalid("A recording session is already active.") }
        let id = UUID(); sessionID = id; state = .starting; return id
    }
    @discardableResult public mutating func didStart(_ id: UUID) -> Bool {
        guard sessionID == id, state == .starting else { return false }; state = .recording; return true
    }
    @discardableResult public mutating func requestStop() -> Bool {
        guard state == .recording || state == .starting || state == .cleanupRequired else { return false }; state = .stopping; return true
    }
    @discardableResult public mutating func didFinish(_ id: UUID) -> Bool {
        guard sessionID == id, state == .stopping || state == .recording else { return false }; state = .completed; return true
    }
    public mutating func fail(_ id: UUID) { guard sessionID == id else { return }; state = .failed }
    public mutating func requireCleanup(_ id: UUID) { guard sessionID == id else { return }; state = .cleanupRequired }
    public mutating func cancelBeforeStart() { guard state == .starting else { return }; state = .idle; sessionID = nil }
}

public protocol RecordingBackend: Sendable {
    func start(settings: RecordingSettings, source: CaptureSource, destination: URL, sessionID: UUID) async throws
    func stop(sessionID: UUID) async throws -> URL
    func requiresCleanup(sessionID: UUID) async -> Bool
}

extension RecordingBackend {
    public func requiresCleanup(sessionID: UUID) async -> Bool { false }
}

/// Serializes lifecycle decisions; backends own capture and writer resources.
public actor RecordingCoordinator {
    private let backend: any RecordingBackend
    public private(set) var lifecycle = RecordingLifecycle()
    public private(set) var output: URL?
    public init(backend: any RecordingBackend) { self.backend = backend }
    public func start(settings: RecordingSettings, source: CaptureSource, destination: URL) async throws {
        try settings.validate()
        let id = try lifecycle.begin()
        output = nil
        do {
            try await backend.start(settings: settings, source: source, destination: destination, sessionID: id)
            if lifecycle.state == .stopping { try await finish(id) }
            else { lifecycle.didStart(id) }
        } catch {
            if await backend.requiresCleanup(sessionID: id) { lifecycle.requireCleanup(id) }
            else { lifecycle.fail(id) }
            throw error
        }
    }
    public func stop() async throws {
        let wasStarting = lifecycle.state == .starting
        guard lifecycle.requestStop(), let id = lifecycle.sessionID else { return }
        // A start in flight owns resource setup; it performs the requested stop once ready.
        if !wasStarting { try await finish(id) }
    }
    private func finish(_ id: UUID) async throws {
        do {
            let url = try await backend.stop(sessionID: id)
            if lifecycle.didFinish(id) { output = url }
        } catch {
            if await backend.requiresCleanup(sessionID: id) { lifecycle.requireCleanup(id) }
            else { lifecycle.fail(id) }
            throw error
        }
    }
}
