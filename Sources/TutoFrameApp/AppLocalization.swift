import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en", vietnamese = "vi"
    var id: String { rawValue }
    var title: String { self == .english ? "English" : "Tiếng Việt" }
}
@MainActor final class AppLocalization: ObservableObject {
    @Published var language: AppLanguage { didSet { defaults.set(language.rawValue, forKey: "appLanguage") } }
    @Published var automaticUpdates: Bool { didSet { defaults.set(automaticUpdates, forKey: "automaticUpdateChecks") } }
    private let defaults: UserDefaults
    private let vietnamese: [String: String]
    let resourceError: String?
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        language = defaults.string(forKey: "appLanguage").flatMap(AppLanguage.init(rawValue:))
            ?? (Locale.preferredLanguages.first?.hasPrefix("vi") == true ? .vietnamese : .english)
        automaticUpdates = defaults.bool(forKey: "automaticUpdateChecks")
        do {
            let data = try Data(contentsOf: Self.resource("Vietnamese", extension: "json"))
            vietnamese = try JSONDecoder().decode([String: String].self, from: data)
            resourceError = nil
        } catch { vietnamese = [:]; resourceError = "Language resources could not be loaded: \(error.localizedDescription)" }
    }
    func text(_ source: String) -> String {
        guard language == .vietnamese else { return source }
        if let value = vietnamese[source] { return value }
        for prefix in ["Stored recording settings were invalid. Defaults were restored: ", "Settings could not be saved: ", "Live camera preview could not be displayed: "] {
            if source.hasPrefix(prefix), let translated = vietnamese[prefix] { return translated + source.dropFirst(prefix.count) }
        }
        if source.hasPrefix("Starting in "), source.hasSuffix("…") {
            return "Bắt đầu sau " + source.dropFirst("Starting in ".count)
        }
        return source
    }
    func guide() throws -> String {
        try String(contentsOf: Self.resource("Guide-\(language.rawValue)", extension: "md"), encoding: .utf8)
    }
    static func resource(_ name: String, extension ext: String) throws -> URL {
        // Locate the bundled copy first; a distributed app must never depend on .build.
        if let directory = Bundle.main.resourceURL {
            let bundle = directory.appendingPathComponent("TutoFrame_TutoFrameApp.bundle/Resources")
            let url = bundle.appendingPathComponent(name).appendingPathExtension(ext)
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        if let url = Bundle.module.url(forResource: name, withExtension: ext, subdirectory: "Resources") { return url }
        throw CocoaError(.fileNoSuchFile)
    }
}
