import AVFAudio
import Foundation
@testable import HEX
import Testing

struct GigaAMRecordingTests {
    private let rate = GigaAMSegments.sampleRate

    @Test func readsEverySampleAcrossPausesAndKeepsThePartialLastFrame() throws {
        let one = [Float](repeating: 0.125, count: 9 * rate + rate / 2)
        let pause = [Float](repeating: 0, count: rate)
        let two = [Float](repeating: -0.5, count: 10 * rate)
        let samples = one + pause + two + pause + one + [0.25]
        try recording(samples) { url in
            let spans = [0 ..< 10 * rate, 10 * rate ..< 21 * rate, 21 * rate ..< samples.count]
            #expect(try GigaAMSegments.ranges(in: samples) == spans)
            try check(url, samples: samples, spans: spans)
        }
    }

    @Test func quieterSecondPassStillFindsTheSameCut() throws {
        let side = [Float](repeating: 0.125, count: 13 * rate)
        let samples = side + [Float](repeating: 0.0005, count: rate) + side
        let middle = samples.count / 2
        try recording(samples) { try check($0, samples: samples, spans: [0 ..< middle, middle ..< samples.count]) }
    }

    @Test func keepsContinuousSpeechAndTheExactWindowTogether() throws {
        for count in [GigaAMSegments.window, GigaAMSegments.window + 1, 60 * rate] {
            let samples = [Float](repeating: 0.1, count: count)
            try recording(samples) { try check($0, samples: samples, spans: [samples.indices]) }
        }
    }

    @Test func resamplesAndDownmixesOtherFormatsBeforeSplitting() throws {
        for (sampleRate, channels) in [(16000, 2), (24000, 1)] {
            let speech = [Float](repeating: 0.125, count: sampleRate * 13)
            let samples = speech + [Float](repeating: 0, count: sampleRate) + speech
            try recording(samples, sampleRate: sampleRate, channels: channels) { url in
                let expected = try StreamingAudioResampler.loadMono16kHz(from: url)
                let spans = try GigaAMSegments.ranges(in: expected)
                #expect(spans.count == 2)
                try check(url, samples: expected, spans: spans)
            }
        }
    }

    @Test func wholeFileReaderRejectsPartialAndInterleavedInput() throws {
        try recording([Float](repeating: 0.25, count: rate), channels: 2) { url in
            let partial = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
            partial.framePosition = 1
            let stereo = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: true)
            let integer = try AVAudioFile(forReading: url, commonFormat: .pcmFormatInt16, interleaved: false)
            for file in [partial, stereo, integer] {
                #expect(throws: StreamingAudioResamplerError.invalidFormat) {
                    try StreamingAudioResampler.loadMono16kHzWithReport(from: file)
                }
            }
        }
    }

    @Test func rejectsSilenceNonFiniteAudioAndMissingSamples() throws {
        var samples = [Float](repeating: 0, count: 26 * rate)
        try recording(samples) { url in
            #expect(throws: GigaAMError.noSpeech) { try GigaAMRecording.transcribe(url) { _ in "unexpected" } }
        }
        samples[0] = 0.5
        samples[samples.count - 1] = .infinity
        try recording(samples) { url in
            #expect(throws: GigaAMError.decode) { try GigaAMRecording.transcribe(url) { _ in "unexpected" } }
        }
        #expect(throws: GigaAMError.decode) {
            try GigaAMSegments.ranges(sampleCount: rate) { samples[$0.dropLast()] }
        }
    }

    @Test func refusesPartialResultsAndPropagatesDecoderFailures() throws {
        let voice = [Float](repeating: 0.1, count: rate * 13)
        try recording(voice) { url in
            #expect(throws: GigaAMError.noSpeech) { try GigaAMRecording.transcribe(url) { _ in "" } }
        }
        try recording(voice + [Float](repeating: 0, count: rate) + voice) { url in
            var count = 0
            #expect(throws: GigaAMError.decode) {
                try GigaAMRecording.transcribe(url) { _ in
                    count += 1
                    return count == 1 ? "first" : ""
                }
            }
            #expect(count == 2)
            #expect(throws: GigaAMError.load) { try GigaAMRecording.transcribe(url) { _ in throw GigaAMError.load } }
        }
    }

    @Test func cancellationStopsBeforeTheNextPhraseAndAfterTheLast() async throws {
        let speech = [Float](repeating: 0.125, count: rate * 13)
        for samples in [speech, speech + [Float](repeating: 0, count: rate) + speech] {
            let task = Task {
                try recording(samples) { url in
                    var calls = 0
                    #expect(throws: CancellationError.self) {
                        try GigaAMRecording.transcribe(url) { _ in
                            calls += 1
                            withUnsafeCurrentTask { $0?.cancel() }
                            return "cancelled"
                        }
                    }
                    #expect(calls == 1)
                }
            }
            try await task.value
        }
    }

    private func check(_ url: URL, samples: [Float], spans: [Range<Int>]) throws {
        var expected = spans.makeIterator()
        let text = try GigaAMRecording.transcribe(url) { actual in
            let next = expected.next()
            let span = try #require(next)
            #expect(actual.elementsEqual(samples[span]))
            return String(span.lowerBound)
        }
        #expect(text == spans.map { String($0.lowerBound) }.joined(separator: " "))
    }

    private func recording(
        _ samples: [Float], sampleRate: Int = 16000, channels: Int = 1, test: (URL) throws -> Void
    ) throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".caf")
        defer { try? FileManager.default.removeItem(at: url) }
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: Double(sampleRate),
                                                channels: AVAudioChannelCount(channels)))
        let count = AVAudioFrameCount(samples.count)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count))
        buffer.frameLength = count
        let data = try #require(buffer.floatChannelData)
        data[0].update(from: samples, count: samples.count)
        if channels == 2 { data[1].update(repeating: 0, count: samples.count) }
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        try file.write(from: buffer)
        file.close()
        try test(url)
    }
}
