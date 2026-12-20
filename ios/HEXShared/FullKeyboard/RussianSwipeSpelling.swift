/// Maps Cyrillic dictionary codes to physical keys for a Транслит gesture. Keep
/// the original word IDs so pairs, blocked words and personal words work exactly
/// as on the two Cyrillic keyboards. Only the geometry uses the Latin spelling.
nonisolated struct RussianSwipeSpelling {
    private struct Letter {
        var initial = 0..<0
        var medial = 0..<0
        var final = 0..<0
        var silent = false
    }

    // A letter selects a range of spellings. Each spelling selects a short run
    // in one flat key table so reading a word never copies arrays of alternatives.
    private let letters: [Letter]
    private let paths: [Range<Int>]
    private let keys: [UInt8]
    let starts: [[UInt8]]

    init(
        model: TypingDecoderModel, index: [Character: Int], active: [Int8],
        nearSq: [Double], startCost: [Double], endMask: UInt64
    ) {
        var letters = [Letter](repeating: Letter(), count: model.characters.count)
        var starts = [[UInt8]](repeating: [], count: index.count)
        var keys: [UInt8] = []
        var paths: [Range<Int>] = []

        func store(_ spellings: [[Int]]) -> Range<Int> {
            let first = paths.count
            for spelling in spellings {
                let offset = keys.count
                keys.append(contentsOf: spelling.map(UInt8.init))
                paths.append(offset..<keys.count)
            }
            return first..<paths.count
        }
        for code in 1..<model.characters.count {
            guard let choices = RussianTransliterator.swipeSpellings[model.characters[code]] else { continue }
            if choices.first == "" {
                letters[code].silent = true
                continue
            }
            let medial = choices.enumerated().compactMap { offset, spelling -> [Int]? in
                let path = spelling.compactMap { index[$0] }
                guard path.count == spelling.count, path.allSatisfy({ active[$0] >= 0 }) else { return nil }
                // Give the usual spelling the decoder's full tolerance. Extra
                // spellings require direct evidence within about half a key pitch.
                if offset > 0, path.contains(where: { nearSq[$0] > 0.55 * 0.55 }) { return nil }
                return path
            }
            let initial = medial.filter { $0.first.map { startCost[$0].isFinite } == true }
            let final = medial.filter { $0.last.map { endMask & (1 << $0) != 0 } == true }
            letters[code] = Letter(initial: store(initial), medial: store(medial), final: store(final))
            // Scan each Cyrillic prefix only once, even if both "k" and "h"
            // are plausible starts for х. Both paths are still scored.
            if let first = initial.first?.first { starts[first].append(UInt8(code)) }
        }
        self.letters = letters
        self.keys = keys
        self.paths = paths
        self.starts = starts
    }

    /// Visit the preferred spelling first. Reuse one buffer, bound alternatives
    /// even for long user words and reject distant keys before scoring paths.
    func forEachPath(
        _ codes: UnsafeBufferPointer<UInt8>, scratch: inout [UInt8],
        visit: (UnsafeBufferPointer<UInt8>) -> Void
    ) {
        guard codes.count <= 64, let last = codes.lastIndex(where: { !letters[Int($0)].silent }),
              !letters[Int(codes[last])].final.isEmpty else { return }
        var variant = 0
        var count = 1
        repeat {
            scratch.removeAll(keepingCapacity: true)
            var remaining = variant
            for pos in 0...last {
                let letter = letters[Int(codes[pos])]
                if letter.silent { continue }
                let choices = pos == 0 ? letter.initial : (pos == last ? letter.final : letter.medial)
                guard !choices.isEmpty else { return }
                var path = choices.lowerBound
                if choices.count > 1 {
                    path += remaining % choices.count
                    remaining /= choices.count
                    if variant == 0 { count = min(8, count * choices.count) }
                }
                for slot in paths[path] { scratch.append(keys[slot]) }
            }
            scratch.withUnsafeBufferPointer(visit)
            variant += 1
        } while variant < count
    }
}
