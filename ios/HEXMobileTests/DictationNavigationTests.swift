import Foundation
@testable import HEX
import Testing

struct DictationNavigationTests {
    @Test @MainActor func frenchKeepsParakeetControlsAndTheSavedRussianModel() throws {
        let suite = "test.menu.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let languages = LanguageSettings(defaults: defaults)
        languages.gigaAMModel = .developer
        languages.dictationLanguage = "fr-FR"
        #expect(languages.gigaAMChoice() == nil)
        for engine in [DictationEngine.appleSpeech, .parakeetUltra, .onDeviceRecognizer] {
            let page = StandardSpeechControls(
                saved: languages.gigaAMModel, engine: engine, englishOnly: languages.englishOnly, deferred: false
            )
            #expect(page.showsParakeet)
            #expect(page.offersStandard)
        }
        #expect(languages.gigaAMModel == .developer)
        languages.dictationLanguage = "ru-RU"
        let choice = try #require(languages.gigaAMChoice())
        #expect(choice.model == .developer)
        let active = StandardSpeechControls(
            saved: choice.model, engine: .gigaAM(choice.model), englishOnly: false, deferred: false
        )
        #expect(!active.showsParakeet && active.offersStandard)
        let setup = StandardSpeechControls(saved: nil, engine: .undecided, englishOnly: false, deferred: true)
        #expect(!setup.showsParakeet && !setup.offersStandard)
        let english = StandardSpeechControls(saved: nil, engine: .parakeetV2, englishOnly: true, deferred: false)
        #expect(!english.showsParakeet && english.offersStandard)
    }

    @Test @MainActor func standardNoticesNameTheDownloadAndDistinguishLoadFailures() throws {
        func line(
            ultra: ParakeetUltraDownload.State = .idle,
            english: KeyboardParakeetDownload.State = .idle, waiting: Bool = false
        ) -> String? {
            StandardSpeechControls.notice(ultra: ultra, fraction: 0.42, english: english, waitingForWiFi: waiting)
        }
        #expect(line() == nil)
        #expect(try #require(line(waiting: true)).contains("Parakeet V2"))
        #expect(try #require(line(english: .downloading(0.25))).contains("25"))
        #expect(try #require(line(english: .failed("network"))).contains(String(localized: "Needs attention")))
        #expect(try #require(line(ultra: .downloading(42))).contains("42"))
        #expect(try #require(line(ultra: .waitingForWiFi(0))).contains("Parakeet Ultra"))
        let failed = try #require(line(ultra: .failed("Insufficient memory")))
        #expect(failed.contains(String(localized: "Needs attention")))
        #expect(failed != line(ultra: .waiting(12, retryIn: 1)))
        #expect(line(ultra: .loading) == String(localized: "Preparing Parakeet Ultra"))
    }

    @Test @MainActor func build24ExplainsTheNewMenuInBothTranslations() throws {
        let release = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 24))
        #expect(release.id == "1.0.0+24")
        #expect(WhatsNew.release(forAppVersion: "1.0.0", build: 23)?.id == "1.0.0+23")
        let labels = [
            "Models and downloads", "In the app", "In the keyboard", "Voice", "Text", "Tests and diagnostics",
            "Language and translation", "Style and formatting", "Vocabulary and cleanup", "Russian text packs",
            "Keyboard only · Experimental", "App and active mic sessions", "Use standard speech models",
            "For optional speech packs. Parakeet asks separately. Data charges may apply.",
            "Turn off %@", "%@ · Keep active for %@", "5m", "15m", "1h"
        ] + release.items.flatMap { [$0.title.key, $0.detail.key] }
        for locale in ["ru", "zh-Hans"] {
            let path = try #require(Bundle.main.path(forResource: locale, ofType: "lproj"))
            let bundle = try #require(Bundle(path: path))
            for key in labels {
                let translated = bundle.localizedString(forKey: key, value: key, table: nil)
                #expect(translated != key)
                #expect(translated.components(separatedBy: "%@").count == key.components(separatedBy: "%@").count)
            }
        }
    }

    @Test func noticePointsToDownloadsBeforeReportingIncompleteFiles() throws {
        let active = try #require(ModelDownloadGroup.notice(for: [
            (.punctuation, .failed), (.keyboard(.rumble), .downloading(0.42))
        ]))
        #expect(active.contains("Rumble 2 Flash"))
        #expect(active.contains("42"))
        let verifying = try #require(ModelDownloadGroup.notice(for: [(.compactUltra, .verifying)]))
        #expect(verifying.contains("Compact Ultra"))
        #expect(!verifying.contains("100"))
        let incomplete = try #require(ModelDownloadGroup.notice(for: [(.speech(.developer), .incomplete)]))
        #expect(incomplete.contains("GigaAM Dev"))
        #expect(ModelDownloadGroup.notice(for: [(.grammar, .installed), (.punctuation, .available)]) == nil)
        #expect(ModelDownloadGroup.notice(for: [(.keyboard(.tinyASR), .unavailable)]) == nil)
        #expect(ModelDownloadGroup.notice(for: []) == nil)
    }

    @Test func stateDescriptionsKeepInstallationAndTransferPhasesDistinct() {
        let size = "35 MB"
        #expect(ModelDownloadStatus.available.menuDetail(available: size) == size)
        #expect(ModelDownloadStatus.installed.menuDetail(available: size) == String(localized: "Installed"))
        #expect(ModelDownloadStatus.incomplete.menuDetail(available: size) == String(localized: "Download again"))
        #expect(ModelDownloadStatus.failed.menuDetail(available: size) == String(localized: "Try again"))
        #expect(ModelDownloadStatus.transferLabel(0) == String(localized: "Downloading…"))
        #expect(ModelDownloadStatus.transferLabel(0.9999).contains("99"))
        #expect(ModelDownloadStatus.transferLabel(1) == String(localized: "Verifying…"))
    }

    @Test func everySpeechModelHasOneHome() {
        let app = SpeechModelDestination.app
        #expect(app == [.standard, .gigaAM(.developer), .gigaAM(.multilingual)])
        let keyboard = SpeechModelDestination.keyboard(includingCompact: false)
        #expect(keyboard == [.keyboardPack(.tinyASR), .keyboardPack(.rumble)])
        let trial = SpeechModelDestination.keyboard(includingCompact: true)
        #expect(trial == keyboard + [.compactUltra])
        #expect(Set((app + trial).map(\.identifier)).count == 6)
        #expect(SettingsPage.allCases == [.dictation, .keyboard, .privacy, .experiments])
    }

    @Test func appSelectionIsSeparateFromKeyboardPacksAndEnglishOnly() {
        #expect(SpeechModelDestination.appSelection(gigaAM: nil, installed: [], englishOnly: false) == .standard)
        #expect(SpeechModelDestination.appSelection(gigaAM: nil, installed: [], englishOnly: true) == nil)
        for model in GigaAMModel.allCases {
            let chosen = SpeechModelDestination.appSelection(gigaAM: model, installed: [model], englishOnly: false)
            #expect(chosen == .gigaAM(model))
            #expect(SpeechModelDestination.appSelection(gigaAM: model, installed: [model], englishOnly: true) == nil)
            #expect(SpeechModelDestination.appSelection(gigaAM: model, installed: [], englishOnly: false) == nil)
        }
    }

    @Test func homeAndExistingModelFixturesKeepTheFullBackPath() {
        let root: [SettingsRoute] = [.page(.dictation)]
        let models = root + [.models]
        let standard = models + [.model(.standard)]
        #expect(SettingsRoute.path(to: .standard) == standard)
        #expect(path("settings-dictation-model-english-waiting") == standard)
        #expect(path("settings-dictation-model-multilingual-downloading") == standard)
        #expect(path("settings-dictation-gigaam-verifying") == models + [.model(.gigaAM(.developer))])
        #expect(path("settings-dictation-speech-recording") == root)
        #expect(path("settings-dictation-models") == models)
        #expect(path("settings-dictation-review") == root + [.review])
        #expect(SettingsRoute.keyboardLink(to: .dictation) == root + [.language])
        #expect(SettingsRoute.keyboardLink(to: .keyboard) == [.page(.keyboard)])
        #expect(path("settings-dictation-compact") == root)
        #expect(SettingsRoute.initialPath(scene: "settings-dictation-compact", includingCompact: true) ==
            models + [.model(.compactUltra)])
        #expect(path("settings-keyboard-quickfix") == [.page(.keyboard)])
        #expect(path("settings-privacy") == [.page(.privacy)])
        #expect(path("setup-sheet") == [])
        #expect(path(nil) == [])
    }

    private func path(_ scene: String?) -> [SettingsRoute] {
        SettingsRoute.initialPath(scene: scene, includingCompact: false)
    }
}
