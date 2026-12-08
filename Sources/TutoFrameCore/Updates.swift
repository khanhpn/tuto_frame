import Foundation

public struct AppVersion: Comparable, Sendable, Equatable {
    public let major: Int, minor: Int, patch: Int
    public init(_ value: String) throws {
        let text = value.hasPrefix("v") ? String(value.dropFirst()) : value
        guard text.range(of: #"^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$"#, options: .regularExpression) != nil else {
            throw UpdateValidationError.invalidVersion
        }
        let values = text.split(separator: ".").compactMap { Int($0) }
        guard values.count == 3 else { throw UpdateValidationError.invalidVersion }
        major = values[0]; minor = values[1]; patch = values[2]
    }
    public static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.major, lhs.minor, lhs.patch) < (rhs.major, rhs.minor, rhs.patch)
    }
    public var description: String { "\(major).\(minor).\(patch)" }
}
public enum UpdateValidationError: Error, Sendable { case invalidVersion, untrustedRelease }
public struct ReleaseCandidate: Sendable {
    public struct Asset: Sendable {
        public var name: String, url: String
        public init(name: String, url: String) { self.name = name; self.url = url }
    }
    public var tag: String, page: String, draft: Bool, assets: [Asset]
    public init(tag: String, page: String, draft: Bool, assets: [Asset]) {
        self.tag = tag; self.page = page; self.draft = draft; self.assets = assets
    }
    public func validated(current: AppVersion) throws -> URL? {
        guard !draft else { return nil }
        let version = try AppVersion(tag)
        guard let pageURL = URL(string: page), pageURL.scheme == "https", pageURL.host == "github.com",
              pageURL.user == nil, pageURL.password == nil, pageURL.port == nil, pageURL.query == nil, pageURL.fragment == nil,
              pageURL.path == "/khanhpn/tuto_frame/releases/tag/\(tag)" else { throw UpdateValidationError.untrustedRelease }
        guard let asset = assets.first(where: { $0.name == "TutoFrame-arm64.dmg" }),
              let url = URL(string: asset.url), url.scheme == "https", url.host == "github.com",
              url.user == nil, url.password == nil, url.port == nil, url.query == nil, url.fragment == nil,
              url.path == "/khanhpn/tuto_frame/releases/download/\(tag)/TutoFrame-arm64.dmg" else { throw UpdateValidationError.untrustedRelease }
        return version > current ? pageURL : nil
    }
}
