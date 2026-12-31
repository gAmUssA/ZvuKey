import Foundation
import os

/// A turn belongs to its exact field, language and model. Hiding or changing these cancels it.
@MainActor
final class KeyboardPackRequest {
    enum Files {
        case tinyASR(TinyASRPack)
        case rumble(RumblePack)

        var hasFiles: Bool {
            switch self {
            case .tinyASR(let pack): pack.hasFiles
            case .rumble(let pack): pack.hasFiles
            }
        }
    }

    let choice: KeyboardPackChoice
    let files: Files
    private let field: AstraField
    private(set) var stream: TinyASRStream?
    private var opened = false
    private let warned = OSAllocatedUnfairLock(initialState: false)

    init?(
        choice: KeyboardPackChoice, field: AstraField?,
        tiny: @autoclosure () -> TinyASRPack? = .shared, rumble: @autoclosure () -> RumblePack? = .shared
    ) {
        guard let field, field.permitsLocalRecognition, choice.model.languages.contains(choice.language) else {
            return nil
        }
        self.choice = choice
        self.field = field
        switch choice.model {
        case .tinyASR:
            guard let pack = tiny() else { return nil }
            files = .tinyASR(pack)
        case .rumble:
            guard let pack = rumble() else { return nil }
            files = .rumble(pack)
        }
    }

    func openRecording(at url: URL, sampleRate: Double) throws -> KeyboardPCMFile {
        switch files {
        case .tinyASR(let pack):
            guard !opened else { throw TinyASRError.busy }
            let decoder = TinyASRStream(
                recording: url, pack: pack, language: choice.language,
                guardForLoad: { KeyboardPackSettings(.tinyASR).loadGuard }
            )
            let file = try KeyboardPCMFile(url: url, inputSampleRate: sampleRate) { decoder.written($0) }
            stream = decoder
            opened = true
            return file
        case .rumble:
            guard !opened else { throw RumbleError.busy }
            let file = try KeyboardPCMFile(url: url, inputSampleRate: sampleRate)
            opened = true
            return file
        }
    }

    func cancel() {
        warned.withLock { $0 = true }
        stream?.cancel()
    }

    func memoryWarning() {
        warned.withLock { $0 = true }
        stream?.memoryWarning()
    }

    nonisolated func availableMemory() -> Int {
        warned.withLock { $0 } ? 0 : KeyboardDevBudget.available()
    }

    func matches(field current: AstraField?, choice selected: KeyboardPackChoice?) -> Bool {
        field == current && choice == selected
    }
}
