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
                Button(language.text("Check Now")) { Task { await updates.check(busy: model.busy) } }.disabled(updates.checking || updates.updating || model.busy)
                if updates.checking { ProgressView().controlSize(.small) }
                if updates.updating {
                    if updates.verifying || updates.expectedBytes == 0 { ProgressView().controlSize(.small) }
                    else {
                        ProgressView(value: Double(updates.downloadedBytes), total: Double(updates.expectedBytes))
                        Text("\(ByteCountFormatter.string(fromByteCount: updates.downloadedBytes, countStyle: .file)) / \(ByteCountFormatter.string(fromByteCount: updates.expectedBytes, countStyle: .file))").font(.caption).monospacedDigit()
                    }
                    Button(language.text("Cancel Update")) { updates.cancelUpdate() }.disabled(updates.verifying)
                }
                if !updates.message.isEmpty { Text(language.text(updates.message)).textSelection(.enabled) }
                if let version = updates.availableVersion { Text("v\(version)").font(.headline) }
                if updates.releaseURL != nil {
                    Button(language.text("Update and Relaunch")) { updates.upgrade(isRecording: { model.busy }) }
                        .buttonStyle(.borderedProminent).disabled(updates.updating || model.busy)
                    Button(language.text("Open Official Release")) { updates.openRelease() }.disabled(updates.updating)
                }
                Text(language.text("Downloads are checked against release SHA-256, then installed after Quit. A writable app folder is required. Previews are ad-hoc signed, not notarized; checksum verification does not provide Developer ID authentication.")).font(.caption).foregroundStyle(.secondary)
            }
            if let error = language.resourceError { Text(error).foregroundStyle(.red) }
        }.formStyle(.grouped).padding().frame(width: 620, height: 600)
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
