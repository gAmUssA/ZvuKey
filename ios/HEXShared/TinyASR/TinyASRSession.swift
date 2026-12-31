import CTinyASR
import Foundation

/// Session JSON belongs to the native object only until its next call.
nonisolated struct TinyASRWords {
    private struct Word: Decodable {
        let text: String
        let join: Bool?
    }

    private enum Kind: String, Decodable { case commit, replace, partial, eou }

    private struct Event: Decodable {
        let type: Kind
        let words: [Word]?
    }

    private var text = ""

    mutating func consume(_ data: Data) throws {
        let events: [Event]
        do {
            events = try JSONDecoder().decode([Event].self, from: data)
        } catch is DecodingError {
            throw TinyASRError.decode
        }
        for event in events {
            switch event.type {
            case .commit, .replace:
                guard let words = event.words else { throw TinyASRError.decode }
                if event.type == .replace { text = "" }
                for word in words where !word.text.isEmpty {
                    if !text.isEmpty, word.join != true { text.append(" ") }
                    text.append(word.text)
                }
            case .partial, .eou:
                continue
            }
        }
    }

    func finalized() throws -> String {
        let result = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !result.isEmpty else { throw TinyASRError.noSpeech }
        return result
    }
}

/// The session borrows the model. It is freed first, on the same worker that calls push and finish.
final nonisolated class TinyASRSession {
    static let chunkFrames = 5120
    private let model: TinyASRModel
    private let session: OpaquePointer
    private var words = TinyASRWords()
    private var pcm = [Float](repeating: 0, count: chunkFrames)

    init(pack: TinyASRPack, language: KeyboardPackLanguage) throws {
        let loaded = try TinyASRModel(pack: pack)
        model = loaded
        try Task.checkCancellation()
        tinyasr_set_threads(loaded.handle, 2)
        guard let session = tinyasr_session_new(loaded.handle, language.rawValue, nil, 4, 1, nil, 0)
        else { throw TinyASRError.load }
        self.session = session
    }

    deinit { tinyasr_session_free(session) }

    func push(_ data: Data, frames: Int) throws {
        guard (1 ... Self.chunkFrames).contains(frames), data.count == frames * 2 else { throw TinyASRError.decode }
        data.withUnsafeBytes { bytes in
            for index in 0 ..< frames {
                let sample = bytes.loadUnaligned(fromByteOffset: 2 * index, as: Int16.self)
                pcm[index] = Float(Int16(littleEndian: sample)) / 32768
            }
        }
        try consume(tinyasr_session_push(session, pcm, frames))
    }

    func finish() throws -> String {
        try consume(tinyasr_session_finish(session))
        return try words.finalized()
    }

    private func consume(_ pointer: UnsafePointer<CChar>?) throws {
        guard let pointer else { throw TinyASRError.decode }
        try words.consume(Data(bytes: pointer, count: strlen(pointer)))
    }
}
