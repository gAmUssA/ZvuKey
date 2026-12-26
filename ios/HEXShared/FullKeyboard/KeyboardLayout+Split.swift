import CoreGraphics

/// The split keyboard: each half laid out and tiled with its own touch targets.
extension KeyboardLayout {
    /// A chosen hand keeps all three words together over its keys, independent of the dictation key.
    func suggestionFrame(for placement: WordSuggestionPlacement, reserving controlWidth: CGFloat = 0) -> CGRect {
        guard placement != .automatic, let split else { return stripFrame }
        let available = stripHintBand
        let left = placement == .left
        let half = (left ? split.leftEdge : width - split.rightEdge) - horizontalInset
        // Allow at least 88 points per word even on a compact landscape keyboard.
        let span = min(available.width, max(3 * 88, half + SplitGeometry.stripLead) + controlWidth)
        let start = left ? available.minX : available.maxX - span
        return CGRect(x: start, y: available.minY, width: span, height: available.height)
    }

    /// Two space bars, with touch targets that tile each half but leave the centre empty.
    /// The Duo keeps its fixed pitch and stagger. A turned phone aligns each row's edges
    /// so an odd row (such as ЙЦУКЕ | НГШЩЗХ) can keep each letter on just one side.
    static func buildSplitKeys(
        width: CGFloat,
        metrics m: KeyboardMetrics,
        layer: KeyboardLayer,
        field: KeyboardFieldKind,
        showsGlobe: Bool,
        showsEmoji: Bool,
        inset: CGFloat,
        language: KeyboardLanguage,
        letters: KeyboardLetterLayout = .own,
        hexPlacement placement: HexKeyPlacement,
        dvorakPunctuation: Bool = false,
        commaPeriodKeys: Bool = false,
        landscapePhone: Bool = false
    ) -> (keys: [KeyboardKey], split: SplitGeometry) {
        typealias G = SplitGeometry
        // Dvorak splits like the other layouts, delete ending row 3 (Apple's split Dvorak unobserved).
        let rows = characterRows(for: layer, language: language, letters: letters)
        // Settings › Labs › Dvorak punctuation: on the split keyboard, a URL, email or web search
        // field keeps its field-specific punctuation beside space, so its row 1 stays Apple's.
        let punctuation = layer == .letters && letters == .dvorak && dvorakPunctuation
        let punctuationRow = punctuation && field == .text
        let left = inset + m.side
        let right = width - inset - m.side
        let span = min(296, max(216, (right - left) * 0.355))
        let gap = landscapePhone ? span * 0.033 : G.gap
        let columns = max(5, (rows[0].count + 1) / 2, (rows[1].count + 1) / 2, (rows[2].count + 1) / 2 + 1)
        let keyWidth = landscapePhone ? (span + gap) / CGFloat(columns) - gap : G.keyWidth
        let modifierWidth = landscapePhone ? span * 0.21 : G.modifierWidth
        let layerSwitchWidth = landscapePhone ? span * 0.26 : G.layerSwitchWidth
        let smallKeyWidth = landscapePhone ? span * 0.16 : G.smallKeyWidth
        let returnWidth = landscapePhone ? span * 0.28 : G.returnWidth
        let pitch = keyWidth + gap

        func rowY(_ row: Int) -> CGFloat {
            if row == numberRowIndex { return m.stripArea + m.keysTop }
            return m.stripArea + m.keysTop + m.numberRowPitch + CGFloat(row) * (m.keyHeight + m.rowGap)
        }
        var drawn: [(kind: KeyKind, row: Int, frame: CGRect, label: String, rightHalf: Bool, shifted: String?)] = []
        func add(_ kind: KeyKind, row: Int, x: CGFloat, w: CGFloat, label: String, rightHalf: Bool, shifted: String? = nil) {
            let h = row == numberRowIndex ? m.numberRowHeight : m.keyHeight
            drawn.append((kind, row, CGRect(x: x, y: rowY(row), width: w, height: h), label, rightHalf, shifted))
        }
        func addRow(_ chars: [String], row: Int, leftStart: CGFloat, rightEnd: CGFloat) -> (CGFloat, CGFloat) {
            let halves: (left: [String], right: [String])
            if landscapePhone {
                let cut = (chars.count + (chars.count < 10 && rows[0].count == 10 ? 1 : 0)) / 2
                halves = (Array(chars.prefix(cut)), Array(chars.dropFirst(cut)))
            } else {
                halves = G.halves(chars)
            }
            let leftEnd = landscapePhone ? left + span : leftStart + CGFloat(halves.left.count) * pitch - gap
            let rightStart = landscapePhone ? right - span : rightEnd - CGFloat(halves.right.count) * pitch + gap
            let extra = row == 0 && punctuationRow ? [",", "."] : []
            func place(_ letters: [String], from start: CGFloat, to end: CGFloat, onRight: Bool) {
                guard !letters.isEmpty else { return }
                let keyPitch = (end - start + gap) / CGFloat(letters.count)
                for (index, character) in letters.enumerated() {
                    let shifted = !onRight && index < extra.count ? (index == 0 ? "<" : ">") : nil
                    add(.character(character), row: row,
                        x: start + CGFloat(index) * keyPitch, w: keyPitch - gap,
                        label: character, rightHalf: onRight, shifted: shifted)
                }
            }
            place(extra + halves.left, from: leftStart, to: leftEnd, onRight: false)
            place(halves.right, from: rightStart, to: rightEnd, onRight: true)
            return (leftEnd, rightStart)
        }

        // The number row over row 1's halves: 1 to 5 and 6 to 0 (the 123 page's symbols alike).
        let numberRow = m.numberRowHeight > 0
        if numberRow {
            _ = addRow(numberRowKeys(for: layer, language: language), row: numberRowIndex, leftStart: left, rightEnd: right)
        }

        let (leftEdge, rightEdge) = addRow(rows[0], row: 0, leftStart: left, rightEnd: right)
        let indent = landscapePhone ? 0 : pitch / 2
        _ = addRow(rows[1], row: 1, leftStart: left + indent, rightEnd: right - indent)

        let thirdInset = landscapePhone ? modifierWidth + gap : 1.5 * pitch
        switch layer {
        case .letters: add(.shift, row: 2, x: left, w: modifierWidth, label: "shift", rightHalf: false)
        case .numbers: add(.layerSwitch(.symbols), row: 2, x: left, w: modifierWidth, label: "#+=", rightHalf: false)
        case .symbols, .keypad:
            add(.layerSwitch(.numbers), row: 2, x: left, w: modifierWidth, label: "123", rightHalf: false)
        }
        _ = addRow(rows[2], row: 2, leftStart: left + thirdInset, rightEnd: right - thirdInset)
        add(.delete, row: 2, x: right - modifierWidth, w: modifierWidth, label: "delete", rightHalf: true)

        // Row 4: 123/ABC, globe?, emoji? and a space bar on the left; a space bar, the field's
        // extras, Hex (when it sits in the row) and return on the right.
        var x = left
        let switchKind: KeyKind = layer == .letters ? .layerSwitch(.numbers) : .layerSwitch(.letters)
        add(switchKind, row: 3, x: x, w: layerSwitchWidth,
            label: layer == .letters ? "123" : language.lettersKeyLabel, rightHalf: false)
        x += layerSwitchWidth + gap
        if showsGlobe {
            add(.globe, row: 3, x: x, w: smallKeyWidth, label: "globe", rightHalf: false)
            x += smallKeyWidth + gap
        }
        if showsEmoji {
            add(.emoji, row: 3, x: x, w: smallKeyWidth, label: "emoji", rightHalf: false)
            x += smallKeyWidth + gap
        }
        // With the experiment, a semicolon sits just before the left space bar, which keeps
        // ending where it did, where the bar holds a key and a space besides.
        var leftSpaceW = max(keyWidth, leftEdge - x)
        if punctuation, leftSpaceW >= 2 * keyWidth + gap {
            add(.character(";"), row: 3, x: x, w: keyWidth, label: ";", rightHalf: false, shifted: ":")
            x += keyWidth + gap
            leftSpaceW -= keyWidth + gap
        }
        add(.space, row: 3, x: x, w: leftSpaceW, label: "space", rightHalf: false)

        var trailing = field.keysRightOfSpace(width: smallKeyWidth)
        if !placement.isInStrip {
            trailing.append((.hex, smallKeyWidth, "hex"))
        }
        if landscapePhone, !trailing.isEmpty {
            // A URL or email field can need three keys here. Leave at least one full space.
            let available = span - returnWidth - keyWidth - gap * CGFloat(trailing.count + 1)
            let extraWidth = min(smallKeyWidth, available / CGFloat(trailing.count))
            trailing = trailing.map { ($0.0, extraWidth, $0.2) }
        }
        trailing.append((.returnKey, returnWidth, "return"))
        let trailingWidth = trailing.reduce(0) { $0 + $1.1 + gap }
        let spaceRightWidth = max(keyWidth, right - rightEdge - trailingWidth)
        add(.space, row: 3, x: rightEdge, w: spaceRightWidth, label: "space", rightHalf: true)
        x = rightEdge + spaceRightWidth + gap
        for (kind, w, label) in trailing {
            add(kind, row: 3, x: x, w: w, label: label, rightHalf: true)
            x += w + gap
        }

        // Settings › Labs › Comma and period keys: a comma just left of the left half's
        // space bar and a period just right of the right half's, taking their width from the
        // bars, where each still holds a letter-wide key and a space besides it.
        if commaPeriodKeys { Self.addSplitCommaPeriodKeys(to: &drawn, keyWidth: keyWidth, gap: gap) }
        if layer != .letters, field.takesWords { Self.addSplitKeypadKey(to: &drawn, keyWidth: keyWidth, gap: gap) }

        // Touch targets: each half tiles from its side to half a gap past its inner key; the
        // middle between the halves is no key's.
        let top = m.stripArea - max(m.stripBottom, stripTouchBand)
        var keys: [KeyboardKey] = []
        for row in (numberRow ? [numberRowIndex] : []) + Array(0..<4) {
            let y0 = row == numberRowIndex || (row == 0 && !numberRow) ? top : rowY(row) - m.rowGap / 2
            let y1 = row == 3 ? m.totalHeight : rowY(row == numberRowIndex ? 0 : row + 1) - m.rowGap / 2
            for half in [false, true] {
                let items = drawn.filter { $0.row == row && $0.rightHalf == half }.sorted { $0.frame.minX < $1.frame.minX }
                for (index, item) in items.enumerated() {
                    let hitLeft = index == 0
                        ? (half ? item.frame.minX - gap / 2 : 0)
                        : (items[index - 1].frame.maxX + item.frame.minX) / 2
                    let hitRight = index == items.count - 1
                        ? (half ? width : item.frame.maxX + gap / 2)
                        : (item.frame.maxX + items[index + 1].frame.minX) / 2
                    keys.append(KeyboardKey(
                        kind: item.kind,
                        row: row,
                        frame: item.frame,
                        hitFrame: CGRect(x: hitLeft, y: y0, width: hitRight - hitLeft, height: y1 - y0),
                        label: item.label,
                        shifted: item.shifted
                    ))
                }
            }
        }
        if placement.isInStrip {
            keys.append(stripHexKey(width: width, metrics: m, inset: inset, placement: placement))
        }
        return (keys, SplitGeometry(
            leftEdge: leftEdge, rightEdge: rightEdge, capWidth: keyWidth, spacing: gap, isLandscapePhone: landscapePhone
        ))
    }
}

