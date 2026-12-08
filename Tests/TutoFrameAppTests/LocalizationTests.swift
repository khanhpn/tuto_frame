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
