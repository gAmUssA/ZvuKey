import Foundation
@testable import HEX
import Testing
import UIKit

struct DictationPresetTests {
    @MainActor @Test func buildTwelveDescribesOnlyTheStagedTrial() throws {
        let current = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 12))
        guard CompactUltraModel.included else {
            #expect(current.id == "1.0.0+11")
            return
        }
        #expect(current.id == "1.0.0+12")
        #expect(current.items.count == 3)
        for item in current.items { #expect(UIImage(systemName: item.symbol) != nil) }
        let copy = current.items.map { String(localized: $0.detail) + String(localized: $0.title) }.joined()
        for term in ["Compact Ultra", "iOS 26", "605", "Parakeet Ultra", "Apple Speech"] {
            #expect(copy.contains(term))
        }
    }

    @MainActor @Test func nextBetaExplainsRewriteAndRussianReview() throws {
        let next = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 11))
        #expect(next.id == "1.0.0+11")
        #expect(next.items.count == 3)
        #expect(Set(next.items.map(\.symbol)).count == next.items.count)
        for item in next.items {
            #expect(UIImage(systemName: item.symbol) != nil, "\(item.symbol)")
        }
        let copy = next.items.map { String(localized: $0.detail) }.joined(separator: " ")
        for example in [String(localized: "Rewrite"), "дети гуляли в парке", "напиши в Slack"] {
            #expect(copy.contains(example), "\(example)")
        }
    }

    @MainActor @Test func buildTenShowsShippedChangesAndKeepsThePreviousNotes() throws {
        let current = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 10))
        let previous = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 9))
        #expect(current.id == "1.0.0+10")
        #expect(previous.id == "1.0.0+9")
        #expect(current.items.count == 3)
        let copy = current.items.map { String(localized: $0.detail) }.joined(separator: " ")
        for label in ["deployment", "GigaAM", String(localized: "Apply"), String(localized: "Keep mic warm")] {
            #expect(copy.contains(label))
        }
    }

    @MainActor @Test func englishOnlyDisclosesAnEnabledRelay() {
        let local = EnglishOnlyRow.detail(remote: false)
        #expect(local.contains("Parakeet V2"))
        #expect(local.contains("Apple Speech"))
        let warning = String(localized: """
        Remote dictation is on. Turn it off in Labs to keep all recordings on this iPhone.
        """)
        #expect(EnglishOnlyRow.detail(remote: true) == warning)
        #expect(local != warning)
    }

    @MainActor @Test func settingsAndNewsNameTheModelsAndExplainHowToReturn() throws {
        #expect(SpeechModelChoice.english.label == "Parakeet V2")
        #expect(SpeechModelChoice.multilingual.label == "Parakeet Ultra")
        let news = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 9))
        #expect(news.minimumBuild == 9)
        #expect(news.items.count == 3)
        let details = news.items.map { String(localized: $0.detail) }.joined(separator: " ")
        #expect(details.contains(String(localized: "English only")))
        #expect(details.contains("Parakeet V2"))
        #expect(details.contains("Parakeet Ultra"))
        #expect(details.contains("Apple Speech"))
    }

    @MainActor @Test func shortcutIsAvailableWithAccessBeforeTheAppleLanguageListArrives() {
        let model = KeyboardViewModel()
        #expect(!model.showsLanguageSwitch)
        model.englishOnly = false
        #expect(model.showsLanguageSwitch)
        model.hasFullAccess = false
        #expect(!model.showsLanguageSwitch)
        model.hasFullAccess = true
        model.dictationLanguage = "en-US"
        model.englishOnly = true
        #expect(model.languageLabel == String(localized: "English only"))
        #expect(model.effectiveLanguage == "en-US")
        model.englishOnly = false
        #expect(model.languageLabel == DictationLanguageSwitch.nativeName(for: "en-US"))
    }

    @MainActor @Test func waveformLanguageMenuHasOneSelectionAndAReversibleShortcut() throws {
        let menu = HexStyleMenuView(frame: CGRect(x: 0, y: 0, width: 320, height: 200))
        menu.anchor = CGRect(x: 263, y: 4, width: 45, height: 42)
        menu.dictationLanguage = "en-US"
        menu.languageChoices = ["ru-RU", "en-US", "es-ES", "fr-FR", "it-IT"]
        menu.moreLanguages = ["pt-BR"]
        var selected = [Bool]()
        menu.onEnglishOnlyChanged = { selected.append($0) }
        for enabled in [false, true] {
            menu.englishOnly = enabled
            menu.show(page: .languages)
            menu.layoutIfNeeded()
            let panel = try #require(menu.subviews.first)
            let scroll = try #require(panel.subviews.compactMap { $0 as? UIScrollView }.first)
            let rows = scroll.subviews.compactMap { $0 as? UIControl }
            let action = try #require(rows.first { $0.accessibilityIdentifier == "dictation-english-only" })
            #expect(action.accessibilityTraits.contains(.selected) == enabled)
            #expect(rows.filter { $0.accessibilityTraits.contains(.selected) }.count == 1)
            #expect(action.frame.height >= 36)
            #expect(scroll.bounds.contains(action.frame))
            #expect(scroll.contentSize.height > scroll.bounds.height)
            action.sendActions(for: .touchUpInside)
        }
        #expect(selected == [true, false])
    }

    private func withSettings(_ check: (LanguageSettings, UserDefaults) throws -> Void) throws {
        let suite = "DictationPresetTests." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try check(LanguageSettings(defaults: defaults), defaults)
    }

    @Test(arguments: GigaAMModel.allCases)
    func englishOnlyRestoresThePreviousLanguageAndModel(_ model: GigaAMModel) throws {
        try withSettings { settings, defaults in
            settings.chooseDictationLanguage("ru-RU")
            settings.gigaAMModel = model
            settings.keyboardDevEnabled = true
            let devID = settings.keyboardDevCopy
            settings.markKeyboardNeedsHex(unavailable: true)
            let keyboard = KeyboardSelfDictation(defaults: defaults)
            #expect(!settings.englishOnly)
            #expect(keyboard.handoffReason(osMajorVersion: 26) == .gigaAM)
            settings.setEnglishOnly(true)
            let reader = LanguageSettings(defaults: defaults)
            #expect(reader.englishOnly)
            #expect(reader.dictationLanguage == "en-US")
            #expect(reader.wantedDictationLanguage(preferred: ["ru-RU"]) == "en-US")
            #expect(reader.effectiveDictationLanguage == "en-US")
            #expect(reader.typingLanguage == "ru-RU")
            #expect(reader.gigaAMChoice() == nil)
            #expect(!reader.keyboardNeedsHex())
            #expect(!reader.keyboardLanguageUnavailable)
            #expect(keyboard.handoffReason(osMajorVersion: 26) == nil)
            #expect(keyboard.handoffReason(osMajorVersion: 26, hasMemoryToStart: false) == .memory)
            #expect(keyboard.handoffReason(osMajorVersion: 18) == .openedHex)
            reader.setEnglishOnly(false)
            #expect(settings.dictationLanguage == "ru-RU")
            #expect(settings.gigaAMChoice() == GigaAMChoice(model: model, language: "ru-RU"))
            #expect(settings.keyboardDevCopy == devID)
            #expect(settings.recentDictationLanguages == ["ru-RU"])
        }
    }

    @Test func choosingALanguageLeavesTheShortcutEvenAtTheSameLocale() throws {
        try withSettings { settings, _ in
            settings.gigaAMModel = .multilingual
            settings.automaticDictationLanguage = "ru-RU"
            settings.setEnglishOnly(true)
            #expect(settings.typingLanguage == "ru-RU")
            settings.setEnglishOnly(false)
            #expect(settings.dictationLanguage == nil)
            settings.setEnglishOnly(true)
            settings.chooseDictationLanguage("en-US")
            #expect(!settings.englishOnly)
            #expect(settings.gigaAMChoice()?.language == "en-US")
            settings.setEnglishOnly(true)
            settings.chooseDictationLanguage(nil)
            #expect(!settings.englishOnly)
            #expect(settings.dictationLanguage == nil)
            settings.chooseDictationLanguage("ru-RU")
            settings.setEnglishOnly(true)
            settings.removeDictationLanguage("ru-RU")
            #expect(settings.englishOnly)
            settings.setEnglishOnly(false)
            #expect(settings.dictationLanguage == nil)
        }
    }
}

extension DictationPresetTests {
    @Test func englishOnceRespectsMemoryAndLeavesOtherPlansAlone() throws {
        try withSettings { settings, defaults in
            settings.chooseDictationLanguage("ru-RU")
            settings.gigaAMModel = .developer
            settings.markKeyboardNeedsHex(unavailable: true)
            let keyboard = KeyboardSelfDictation(defaults: defaults)
            #expect(keyboard.handoffReason(osMajorVersion: 26) == .gigaAM)
            #expect(keyboard.handoffReason(osMajorVersion: 26, englishOnce: true) == nil)
            #expect(keyboard.handoffReason(osMajorVersion: 18, englishOnce: true) == .openedHex)
            #expect(keyboard.handoffReason(osMajorVersion: 26, hasMemoryToStart: false, englishOnce: true) == .memory)
            let parakeet = KeyboardParakeetSettings(defaults: defaults)
            parakeet.isEnabled = true
            TwoLanguageDictationSettings(defaults: defaults).isEnabled = true
            MultilingualParakeetSettings(defaults: defaults).isEnabled = true
            let limit = KeyboardParakeetBudget.requiredLimit
            defaults.set(limit, forKey: KeyboardParakeetSettings.keyboardLimitKey)
            func plan(_ installed: Bool) -> KeyboardParakeetPlan {
                KeyboardParakeetPlan.current(
                    defaults: defaults, preferred: ["ru-RU"], physicalMemory: 6 << 30,
                    v2Downloaded: installed, ultraDownloaded: true, englishOnce: true
                )
            }
            #expect(plan(true) == .readyV2(language: "en-US"))
            #expect(plan(false) == .off)
            defaults.set(limit - 1, forKey: KeyboardParakeetSettings.keyboardLimitKey)
            #expect(plan(true) == .tooSmall)
            #expect(!settings.englishOnly)
            #expect(settings.gigaAMChoice() == GigaAMChoice(model: .developer, language: "ru-RU"))
            #expect(keyboard.handoffReason(osMajorVersion: 26) == .gigaAM)
        }
    }

    @Test func installedEnglishCannotFallThroughToRussian() {
        let russian = Locale(identifier: "ru-RU")
        let british = Locale(identifier: "en-GB")
        let american = Locale(identifier: "en-US")
        #expect(EnglishOnce.installed(speech: [russian], dictation: [russian]) == nil)
        #expect(EnglishOnce.installed(speech: [british, american], dictation: [])?.locale == american)
        let fallback = EnglishOnce.installed(speech: [russian], dictation: [british])
        #expect(fallback == SpeechLanguage(locale: british, module: .dictation))
    }

    @Test func englishOnlyCannotFallBackToUltraOrAMixedLanguageEngine() throws {
        try withSettings { settings, defaults in
            let ultra = MultilingualParakeetSettings(defaults: defaults)
            let dual = TwoLanguageDictationSettings(defaults: defaults)
            ultra.isEnabled = true
            dual.isEnabled = true
            settings.dictationLanguage = "en-US"
            let required = KeyboardParakeetBudget.requiredLimit
            defaults.set(required, forKey: KeyboardParakeetSettings.keyboardLimitKey)
            func plan(_ installed: Bool, memory: UInt64 = 6 << 30) -> KeyboardParakeetPlan {
                KeyboardParakeetPlan.current(
                    defaults: defaults, preferred: ["ru-RU"], physicalMemory: memory,
                    v2Downloaded: installed, ultraDownloaded: true
                )
            }
            #expect(plan(true) == .twoLanguage)
            settings.setEnglishOnly(true)
            #expect(plan(true) == .readyV2(language: "en-US"))
            #expect(plan(false).modelChoice == nil)
            #expect(!plan(false).awaitsV2Download)
            #expect(plan(true, memory: 4 << 30) == .off)
            #expect(CohereNanoSettings.resolvedLanguage(settings: settings) == nil)
            defaults.set(required - 1, forKey: KeyboardParakeetSettings.keyboardLimitKey)
            #expect(plan(true) == .tooSmall)
            defaults.set(required, forKey: KeyboardParakeetSettings.keyboardLimitKey)
            settings.setEnglishOnly(false)
            #expect(dual.isEnabled)
            #expect(CohereNanoSettings.resolvedLanguage(settings: settings) != nil)
            dual.isEnabled = false
            #expect(plan(true).modelChoice?.model == .parakeetUltra)
            #expect(ultra.isEnabled)
        }
    }

    @Test func olderRecognizerDoesNotFallThroughToRussianWhenEnglishIsMissing() throws {
        try withSettings { settings, _ in
            settings.resolvedDictationLanguage = "ru-RU"
            settings.setEnglishOnly(true)
            settings.resolvedDictationLanguage = "en-US"
            #expect(settings.typingLanguage == "ru-RU")
            #expect(settings.effectiveDictationLanguage == "en-US")
            func resolve(_ supported: [String]) -> String? {
                OnDeviceSpeechLanguages.resolve(
                    settings: settings, preferred: ["ru-RU"], supported: supported, onDevice: { _ in true }
                )
            }
            #expect(resolve(["ru-RU"]) == nil)
            #expect(resolve(["en-GB", "ru-RU"]) == "en-GB")
            settings.setEnglishOnly(false)
            #expect(settings.resolvedDictationLanguage == "ru-RU")
            #expect(resolve(["ru-RU"]) == "ru-RU")
        }
    }

    @Test func englishOnlyRequiresCachedWeightsAndRoomForParakeet() {
        var phone = SpeechEngineChoice(
            system: 26, physicalMemory: 5 << 30,
            availableMemory: ParakeetTranscriber.loadMemory, parakeetSetAside: false
        )
        #expect(phone.englishOnlyEngine(v2Cached: true) == .parakeet)
        #expect(phone.englishOnlyEngine(v2Cached: false) == .appleSpeech)
        phone.availableMemory -= 1
        #expect(phone.englishOnlyEngine(v2Cached: true) == .appleSpeech)
        phone.availableMemory = 0
        phone.parakeetSetAside = true
        #expect(phone.englishOnlyEngine(v2Cached: true) == .appleSpeech)
        phone.parakeetSetAside = false
        phone.physicalMemory = 4 << 30
        #expect(phone.englishOnlyEngine(v2Cached: true) == .appleSpeech)
        phone.system = 18
        #expect(phone.englishOnlyEngine(v2Cached: true) == .parakeet)
        #expect(phone.englishOnlyEngine(v2Cached: false) == .onDeviceRecognizer)
        phone.physicalMemory = 3 << 30
        #expect(phone.englishOnlyEngine(v2Cached: true) == .onDeviceRecognizer)
    }
}
