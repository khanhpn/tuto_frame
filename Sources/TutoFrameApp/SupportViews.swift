import SwiftUI
import AppKit

struct PreferencesView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var language: AppLocalization
    @ObservedObject var updates: UpdateController
    var body: some View {
        Form {
            Picker(language.text("Language"), selection: $language.language) {
                ForEach(AppLanguage.allCases) { Text($0.title).tag($0) }
            }
            Section(language.text("Updates")) {
                Text("\(language.text("Current version")): \(updates.currentVersion) (\(updates.build))")
                Toggle(language.text("Check automatically at launch"), isOn: $language.automaticUpdates)
                Text(language.text("Optional. Connects to GitHub for version metadata only. Recordings are never uploaded. Checks wait until capture is idle.")).font(.caption).foregroundStyle(.secondary)
                Button(language.text("Check Now")) { Task { await updates.check(busy: model.busy) } }.disabled(updates.checking || model.busy)
                if updates.checking { ProgressView().controlSize(.small) }
                if !updates.message.isEmpty { Text(language.text(updates.message)).textSelection(.enabled) }
                if let version = updates.availableVersion { Text("v\(version)").font(.headline) }
                if updates.releaseURL != nil { Button(language.text("Open Official Release")) { updates.openRelease() } }
                Text(language.text("Download from the official release page, verify SHA256SUMS, then quit TutoFrame before replacing it. Previews are ad-hoc signed, not notarized.")).font(.caption).foregroundStyle(.secondary)
            }
            if let error = language.resourceError { Text(error).foregroundStyle(.red) }
        }.formStyle(.grouped).padding().frame(width: 580, height: 470)
    }
}
struct HelpView: View {
    @ObservedObject var language: AppLocalization
    private var content: String {
        do { return try language.guide() }
        catch { return "Unable to load the offline user guide: \(error.localizedDescription)" }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(language.text("TutoFrame User Guide")).font(.largeTitle.bold())
                Text("KhanhPham · TutoFrame").foregroundStyle(.secondary)
                ForEach(Array(content.components(separatedBy: "\n\n").enumerated()), id: \.offset) { _, paragraph in
                    let section = paragraph.trimmingCharacters(in: .whitespacesAndNewlines)
                    if section.hasPrefix("### ") { Text(String(section.dropFirst(4))).font(.title2.bold()).padding(.top, 12) }
                    else { Text(.init(section)).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) }
                }
            }.padding(30).frame(maxWidth: .infinity, alignment: .leading)
        }.frame(minWidth: 580, minHeight: 480)
            .background(Color(nsColor: .windowBackgroundColor))
    }
}
