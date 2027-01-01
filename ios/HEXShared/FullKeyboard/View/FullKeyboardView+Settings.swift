import UIKit

/// The keyboard's key layout settings (Settings › Keyboard and Settings › Labs),
/// applied on every sync: where the Hex key sits, the number row, and whether the Duo unfolded
/// draws one keyboard. Switches that only change typing behaviour stay in
/// `FullKeyboardView.syncSettings`.
@MainActor
extension FullKeyboardView {
    func syncPlacement(_ settings: FullKeyboardSettings) {
        plane.keyHintsOnLeft = settings.keyHintsOnLeft
        plane.showEnglishCornerHints = settings.showEnglishCornerHints
        let words = settings.wordSuggestionPlacement
        if stripView.placement != words {
            stripView.placement = words
            setNeedsLayout()
        }
        let placement = hexPlacementOverride ?? settings.hexKeyPlacement
        HexKeyPlacement.current = placement
        guard engine.hexPlacement != placement else { return }
        plane.cancelAllTouches()
        dismissStyleMenu()
        engine.hexPlacement = placement
        setNeedsLayout()
    }

    /// Settings › Keyboard › Number row: the keyboard grows by the row, so the host is asked
    /// for the new height. Settings › Keyboard › Key flicks (iPad) is read here too.
    func syncNumberRow() {
        let flicks = FullKeyboardSettings().keyFlicks
        if KeyboardFlicks.isEnabled != flicks {
            KeyboardFlicks.isEnabled = flicks
            plane.cancelAllTouches()
            engine.rebuildLayout()
            plane.setNeedsDisplay()
        }
        let shows = FullKeyboardSettings().numberRow
        guard engine.showsNumberRow != shows else { return }
        plane.cancelAllTouches()
        dismissStyleMenu()
        engine.showsNumberRow = shows
        setNeedsLayout()
        onPreferredHeightChange?()
    }

    /// The split preferences change the targets without changing the keyboard's height.
    func syncSplitKeyboard() {
        let settings = FullKeyboardSettings()
        let joins = settings.joinsKeyboardWhenUnfolded
        let landscape = settings.splitInLandscape
        let bothSides = settings.keypadOnBothSides
        guard engine.joinsUnfoldedKeyboard != joins || engine.splitInLandscape != landscape
            || engine.keypadOnBothSides != bothSides else { return }
        plane.cancelAllTouches()
        dismissStyleMenu()
        engine.joinsUnfoldedKeyboard = joins
        engine.keypadOnBothSides = bothSides
        engine.splitInLandscape = landscape
        setNeedsLayout()
    }

    /// Settings › Labs › Dvorak punctuation keys: English's Dvorak letters gain comma,
    /// period and semicolon keys. No row changes height, so the host is asked for nothing.
    func syncDvorakPunctuation() {
        sync(\.dvorakPunctuation, to: FullKeyboardSettings().dvorakPunctuation)
    }

    /// Settings › Labs › Comma and period keys: a comma and a period join the space bar
    /// on an iPhone's letters page in a text field. No row changes height, so the host is asked
    /// for nothing.
    func syncCommaPeriodKeys() {
        sync(\.commaPeriodKeys, to: FullKeyboardSettings().commaPeriodKeys)
    }

    private func sync(_ setting: ReferenceWritableKeyPath<FullKeyboardEngine, Bool>, to on: Bool) {
        guard engine[keyPath: setting] != on else { return }
        plane.cancelAllTouches()
        dismissStyleMenu()
        engine[keyPath: setting] = on
        setNeedsLayout()
    }

    /// Keep the upstream model available for debug evaluation only. It lost to Jex on all
    /// three held-out sets, so even a stale App Group preference must not select it in release.
    func syncSmartContext(_ settings: FullKeyboardSettings) {
        #if DEBUG
        let model: KeyboardNeuralLM? = settings.smartContextAutocorrect && TypingLMHardwareGate.isEligible() ? .shared : nil
        #else
        let model: KeyboardNeuralLM? = nil
        #endif
        guard engine.autocorrect.typingLM !== model else { return }
        engine.autocorrect.typingLM = model
        if model == nil { KeyboardNeuralLM.shared.unload() }
        engine.refreshSuggestions()
    }

    func syncEmojiShortcodes() {
        emojiShortcodesEnabled = FullKeyboardSettings().emojiShortcodes
        engine.emojiShortcode = emojiShortcodesEnabled
            ? { [weak self] before in self?.emojiShortcodeReplacement(before: before) }
            : nil
    }

    func syncSettings(_ kbSettings: FullKeyboardSettings = FullKeyboardSettings()) {
        var stripNeedsRefresh = false
        var appearanceNeedsRefresh = false
        engine.performBatchUpdates {
            syncLanguage()
            let learnsPerLanguage = TypingJournalSettings().learnsPerLanguage
            if engine.autocorrect.learnsPerLanguage != learnsPerLanguage {
                engine.autocorrect.learnsPerLanguage = learnsPerLanguage
                engine.refreshSuggestions()
            }
            let journal = TypingJournal.sharedIfEnabled()
            if engine.journal !== journal {
                engine.journal = journal
            }
            let adaptive = AdaptiveTouch.sharedIfEnabled(persistent: hostController?.hasFullAccess == true)
            if engine.adaptiveTouch !== adaptive {
                engine.adaptiveTouch = adaptive
            }
            engine.adaptiveHitTest = kbSettings.adaptiveTouchHitTest
            syncSmartContext(kbSettings)
            engine.koreanKeyboardEnabled = kbSettings.koreanKeyboard
            engine.showsKeyPopups = kbSettings.keyPopups
            StripMotion.animatesSuggestions = kbSettings.animateSuggestions
            engine.autoCapitalizes = kbSettings.autoCapitalization
            engine.deletesSwipedWordsLetterByLetter = kbSettings.deletesSwipedWordsLetterByLetter
            engine.quickAccentsEnabled = kbSettings.quickAccents
            stripView.pullUndoEnabled = kbSettings.pullDownToUndoAutocorrect
            plane.slideToDelete = kbSettings.slideToDelete
            plane.deleteSliderEnabled = kbSettings.deleteSlider
            syncEmojiShortcodes()
            let selectionEnabled = kbSettings.twoThumbSelection
            engine.trackpadSelectionState.enabled = selectionEnabled
            engine.trackpadSelectionState.hapticsEnabled = kbSettings.trackpadHaptics
            engine.trackpad2D = kbSettings.trackpad2D
            engine.spaceCursorSpeed = kbSettings.cursorSpeed
            engine.longPressDelay = kbSettings.longPressDelay.seconds
            if engine.incognito != kbSettings.incognito {
                suggestionBlockOffer = nil
                sessionSuggestionBlocks.removeAll()
            }
            engine.incognito = kbSettings.incognito
            plane.validateDeleteSlider()
            switchesForPasswords = kbSettings.switchForPasswords
            plane.showsIncognito = kbSettings.incognito
            if !selectionEnabled, engine.isSelectionActive {
                plane.cancelAllTouches()
            }
            let hidesSuggestions = kbSettings.hideWordSuggestions
            if hidesSuggestions != hidesWordSuggestions {
                hidesWordSuggestions = hidesSuggestions
                stripNeedsRefresh = true
            }
            let theme = kbSettings.effectiveKeyboardTheme
            if theme != keyboardTheme {
                keyboardTheme = theme
                appearanceNeedsRefresh = true
            }
            hapticStrength = kbSettings.hapticStrength
            let coreTicks = kbSettings.coreHapticsKeyTicks
            if coreTicks != usesCoreHapticsKeyTicks {
                usesCoreHapticsKeyTicks = coreTicks
                if !coreTicks {
                    coreHapticsTicks?.tearDown()
                    coreHapticsTicks = nil
                } else if allowsHaptics() {
                    activeCoreHapticsTicks().prepare()
                }
            }
            syncPlacement(kbSettings)
            syncNumberRow()
            syncSplitKeyboard()
            syncDvorakPunctuation()
            syncCommaPeriodKeys()
            refreshEmojiKey()
            let wantsAutocorrect = kbSettings.autocorrect
            if engine.autocorrect.isEnabled != wantsAutocorrect {
                engine.autocorrect.isEnabled = wantsAutocorrect
                engine.refreshSuggestions()
            }
            let vocabulary = CustomVocabularySettings().terms
            if engine.autocorrect.vocabulary != vocabulary {
                engine.autocorrect.setVocabulary(vocabulary)
                engine.refreshSuggestions()
            }
            syncSuggestionBlocks()
            let wantsSwearing = kbSettings.suggestSwearWords
            if engine.autocorrect.allowsSwearing != wantsSwearing {
                engine.autocorrect.allowsSwearing = wantsSwearing
                engine.refreshSuggestions()
            }
        }
        syncSpatialAutocorrect()
        syncSwipeTyping()
        syncClipboardHistory()
        if appearanceNeedsRefresh { applyAppearance() }
        if stripNeedsRefresh { refreshStrip() }
    }

    @objc func voiceOverChanged(_ notification: Notification) {
        syncSwipeTyping()
    }

    func syncSwipeTyping(voiceOver: Bool = UIAccessibility.isVoiceOverRunning) {
        let settings = FullKeyboardSettings()
        engine.flicksHints = settings.keyFlicks && !voiceOver
        let enabled = (swipeOverride ?? settings.swipeTyping) && !voiceOver
        let model = enabled ? settings.swipeModel(for: engine.language) : nil
        if plane.swipe?.model !== model {
            plane.swipe = model.map { SwipeTyping(engine: engine, model: $0) }
        } else {
            plane.swipe?.syncWords()
        }
    }

    func syncSpatialAutocorrect() {
        engine.performBatchUpdates { syncSpatialAutocorrectModels() }
    }

    private func syncSpatialAutocorrectModels() {
        let settings = FullKeyboardSettings()
        let words = settings.typingModel(for: engine.language)
        if engine.letterOdds !== words {
            engine.letterOdds = words
            engine.refreshSuggestions()
        }
        let model = settings.spatialAutocorrect ? words : nil
        if engine.autocorrect.decoder?.model !== model {
            engine.autocorrect.decoder = model.map { TypingDecoder(model: $0) }
            engine.refreshSuggestions()
        }
        if let partner = engine.autocorrect.partner {
            let theirs = settings.spatialAutocorrect ? settings.typingModel(for: partner.language) : nil
            if partner.decoder?.model !== theirs {
                partner.decoder = theirs.map { TypingDecoder(model: $0) }
                engine.refreshSuggestions()
            }
        }
        let key = TapOffsetsKey(
            hasModel: model != nil,
            journalID: engine.journal.map(ObjectIdentifier.init),
            keysRevision: engine.journal?.keysRevision ?? 0,
            layoutRevision: engine.layoutRevision
        )
        guard key != lastTapOffsetsKey else { return }
        lastTapOffsetsKey = key
        let keys = model == nil ? [:] : (engine.journal?.currentKeys ?? [:])
        engine.tapOffsets = TypingDecoder.offsets(from: keys, layout: engine.layout)
    }
}
