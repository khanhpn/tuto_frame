import Foundation

public enum RecordingQuality: String, CaseIterable, Codable, Sendable {
    case native = "Native / Retina", fourK = "4K", fullHD = "1080p"
    public var maximumWidth: Int { switch self { case .native: 7680; case .fourK: 3840; case .fullHD: 1920 } }
    public var maximumHeight: Int { switch self { case .native: 4320; case .fourK: 2160; case .fullHD: 1080 } }
}
