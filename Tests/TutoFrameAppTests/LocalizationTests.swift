import Foundation
import Testing
import TutoFrameCore
@testable import TutoFrameApp

@MainActor @Test func languageSwitchPersistsAndPreservesUnknownContent() throws {
    let suite = "TutoFrameLocalizationTest-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let language = AppLocalization(defaults: defaults)
    language.language = .vietnamese
    #expect(language.text("Start Recording") == "Bắt đầu quay")
    #expect(language.text("/private/unchanged.mov") == "/private/unchanged.mov")
    #expect(AppLocalization(defaults: defaults).language == .vietnamese)
    language.language = .english
    #expect(language.text("Start Recording") == "Start Recording")
    #expect(!language.automaticUpdates)
    #expect(try language.guide().contains("Screen Recording"))
}

private actor UpdateProbe: UpdateChecking {
    private(set) var calls = 0
    func check(current: TutoFrameCore.AppVersion) async throws -> (String, URL)? { calls += 1; return nil }
}
@MainActor @Test func updatesNeverStartWhenRecordingIsBusy() async {
    let service = UpdateProbe()
    let controller = UpdateController(service: service)
    await controller.check(busy: true)
    #expect(await service.calls == 0)
    #expect(controller.releaseURL == nil)
    #expect(controller.message == "Stop recording before checking for updates.")
    await controller.check(busy: false)
    #expect(await service.calls == 1)
    #expect(controller.message == "You have the newest published version.")
}

@MainActor @Test func recordingSettingHelpIsAvailableInBothLanguages() throws {
    let suite = "TutoFrameHelpTest-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let language = AppLocalization(defaults: defaults)
    let help = [RecordingHelp.codec, RecordingHelp.frameRate, RecordingHelp.countdown, RecordingHelp.output, RecordingHelp.systemAudio, RecordingHelp.microphone, RecordingHelp.cursor, RecordingHelp.position, "Recording settings explained"]
    language.language = .vietnamese
    for key in help { #expect(language.text(key) != key) }
    language.language = .english
    for key in help { #expect(language.text(key) == key) }
}

private actor UpdateFoundProbe: UpdateChecking {
    func check(current: AppVersion) async throws -> (String, URL)? {
        guard let url = URL(string: "https://github.com/khanhpn/tuto_frame/releases/tag/v99.0.0") else { throw CocoaError(.fileReadCorruptFile) }
        return ("99.0.0", url)
    }
}
private actor UpdatePrepareProbe: UpdatePreparing {
    private(set) var calls = 0
    func prepare(version: String, target: URL, progress: @Sendable (Int64, Int64, Bool) async -> Void) async throws -> PreparedUpdate {
        calls += 1
        throw UpdateInstallError.integrity
    }
}
@MainActor @Test func updateInstallationIsBlockedWhileRecordingAndPreservesFailure() async throws {
    let preparer = UpdatePrepareProbe(), controller = UpdateController(service: UpdateFoundProbe(), preparer: preparer)
    await controller.check(busy: false)
    controller.upgrade(isRecording: { true })
    #expect(!controller.updating)
    #expect(await preparer.calls == 0)
    controller.upgrade(isRecording: { false })
    for _ in 0..<100 where controller.updating { try await Task.sleep(for: .milliseconds(10)) }
    #expect(!controller.updating)
    #expect(await preparer.calls == 1)
    #expect(controller.message == UpdateInstallError.integrity.localizedDescription)
    #expect(controller.availableVersion == "99.0.0")
}

private actor WaitingUpdateProbe: UpdatePreparing {
    func prepare(version: String, target: URL, progress: @Sendable (Int64, Int64, Bool) async -> Void) async throws -> PreparedUpdate {
        try await Task.sleep(for: .seconds(60))
        throw UpdateInstallError.timeout
    }
}
@MainActor @Test func quittingDuringDownloadWaitsForCancellation() async {
    let controller = UpdateController(service: UpdateFoundProbe(), preparer: WaitingUpdateProbe())
    await controller.check(busy: false)
    controller.upgrade(isRecording: { false })
    #expect(controller.updating)
    await controller.cancelAndWait()
    #expect(!controller.updating)
    #expect(!controller.installingHandoff)
    #expect(controller.message == "Update cancelled. The current app was preserved.")
}

private actor DownloadProgressProbe {
    var received: Int64 = 0
    var total: Int64 = 0
    var verified = false
    func record(_ received: Int64, _ total: Int64, _ verified: Bool) {
        self.received = received; self.total = total; self.verified = verified
    }
}
/// Opt-in public release integration: network + read-only mount, never installs or launches a downloaded app.
@Test(.enabled(if: ProcessInfo.processInfo.environment["TUTOFRAME_LIVE_UPDATE_VERSION"] != nil))
func officialUpdateDownloadVerifiesAndStagesWithoutInstalling() async throws {
    let version = try #require(ProcessInfo.processInfo.environment["TUTOFRAME_LIVE_UPDATE_VERSION"])
    let fm = FileManager.default, root = fm.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent(UUID().uuidString)
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: root) }
    let target = root.appendingPathComponent("TutoFrame.app")
    try fm.createDirectory(at: target, withIntermediateDirectories: false)
    let probe = DownloadProgressProbe()
    let prepared = try await UpdateDownload(current: "0.0.0").prepare(version: version, target: target) { received, total, verified in
        await probe.record(received, total, verified)
    }
    #expect(prepared.package.version == version)
    #expect(await probe.received == prepared.package.bytes)
    #expect(await probe.verified)
    #expect(fm.fileExists(atPath: prepared.staged.appendingPathComponent("Contents/MacOS/TutoFrame").path))
    #expect(!fm.fileExists(atPath: prepared.backup.path))
    #expect(try fm.contentsOfDirectory(atPath: target.path).isEmpty)
}
