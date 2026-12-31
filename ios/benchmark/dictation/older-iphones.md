# Dictation on older iPhones

**Keep Parakeet V2 and the Apple Speech fallback for build 10.** The
86 MB, 6-bit Parakeet 110M now runs in tests through ZvuKey’s app
decoder. It made more English errors than V2. Test it first on phones
that lack the memory for V2. The release has no new model download and
keeps the existing memory checks.

Keep GigaAM Dev for Russian and mixed speech. Build 10 reduces the
amount of audio buffered between pauses. If storage is the obstacle,
test the 27 MB Vosk models only for Russian speech. They missed every
language switch. These simulator and Mac comparisons cannot establish
iPhone memory limits, battery cost or accuracy for real speakers.

See [how to repeat the tests](phone-replay.md) and [what to prototype](#what-to-prototype).

## GigaAM Dev in the keyboard

ZvuKey now [reuses verification](../../../docs/adr/0014-gigaam-verification.md)
for an unchanged GigaAM Dev file in the same keyboard process. It
continues to release the decoder after each recording. The comparison
below explains why we tested those changes separately.

### ZvuKey before and after

We compared the keyboard decoder at `9a98ae254` with verification reuse
on an iPhone 13 Pro Max simulator running iOS 27.0. We used the same
Dev Q8 weights and audio in both builds. Each set ran three times per
build, with a fresh test process per pass. The table gives the median
of the three per-pass medians in milliseconds. It includes the first
recording, which requires a full check in both builds.

| Synthetic recordings | Check every turn | Reuse verification | Word edits in each pass |
| --- | ---: | ---: | ---: |
| [48 short clips](README.md#reproduce-the-check) | 147.8 | 52.2 | 31 / 289 |
| [6 Russian length tests](phone-replay.md#measure-recognition-in-the-simulator) | 859.4 | 754.6 | 1 / 585 |

To repeat, run `DictationComparisonTests` with the `keyboard-dev`
engine on each revision. Use the default set for short clips and
`long-ru` for longer speech. All group scores matched, including
Latin words. No recording returned empty. The first short recording
took 180.1 ms before and 185.2 ms after at the median. The benefit
comes on repeat turns. The keyboard decoder runs inside the app test
process here. Use the [guided test](../../docs/dictation.md#guided-dictation-test)
to check the actual wait on a phone.

We also ran the installed keyboard in a separate text app on the
iPhone 13 Pro Max and iPhone SE (3rd generation) simulators. We fed
synthetic speech to the simulator capture page with microphone access
denied. Both reported **Full** followed by **Reused**. Replacing the
file with an identical copy in the 13 Pro Max simulator forced another
full check even with the same publication ID. The next turn reused it.
Cancel left the field empty and preserved the previous report. These
tests verify routing and invalidation. They do not measure hardware
limits, microphone quality or battery use.

### CopeyKey reference

On an iPhone 13 Pro Max, Oleg Šelajev reported three successful turns
in one CopeyKey keyboard process. Sampled peaks ranged from 26.11 to
36.71 MiB. A longer turn failed at 33.08 MiB. These were different
recordings in an early build with five-second windows. The cause of the
failure is unknown. See his [device notes and prototype](../../docs/gigaam-keyboard-reference.md).

We tested the [later fork](https://github.com/shelajev/ZvuKey/commit/9e5dcfa5e6371de2e823d68eac43a74718e3ceb5)
on an iPhone 13 Pro Max simulator with iOS 27.0. We replayed the same
[four-second mixed-language clip](../../docs/build-and-test.md#check-gigaam-with-synthetic-speech),
alternating which condition ran first. Each row is a separate comparison.
The times cover the fork’s decoder call only. They exclude recording,
handoff and text insertion.

| Change | Pairs | Median before | Median after | Median time saved per pair |
| --- | ---: | ---: | ---: | ---: |
| Reuse verification and map the file each turn | 16 | 167 ms | 73 ms | 92 ms |
| Keep the decoder mapped with verification already cached | 8 | 73 ms | 66.5 ms | 6.5 ms |

Both calls in every pair returned identical text. We calculated the
saving for each pair before taking the median. The first comparison
used a new decoder actor for each full check and one process-local actor
for cache hits. Both released the model after every turn. The second
comparison kept one actor and explicitly released the model before
each remap.

On a [physical phone](#phone-tests), compare time from Stop to insertion,
peak and idle memory, and keyboard restarts before choosing a retention
policy.

We also ran both keyboard decoders on the same [48 short synthetic
clips](README.md#reproduce-the-check). Each made 31 word edits across
289 words. Both finished all [six Russian length tests](phone-replay.md#measure-recognition-in-the-simulator)
on three runs, including a 121-second recording with pauses. All the
errors in this set came from the same 59 seconds of nearly continuous
speech. ZvuKey made one word edit in 133 words and CopeyKey made four
on each run. The comparison covers both decoders as a whole. It cannot
attribute the difference to the way either one splits speech.

The prototype produced text from a synthetic fan that ZvuKey rejected.
Keep the [speech check](../../HEXShared/GigaAM/LocalSpeechCheck.swift)
and discard incomplete results. The fork’s standard build passed all 13
keyboard GigaAM tests. Its Dev-only build passed 12. The
[inherited routing test](https://github.com/shelajev/ZvuKey/blob/9e5dcfa5e6371de2e823d68eac43a74718e3ceb5/ios/HEXMobileTests/KeyboardGigaAMTests.swift#L42)
expects a Multilingual handoff, but that profile always selects Dev.

## Build 10 app comparison

The [app file decoder](../../HEXMobile/ParakeetFileDecoder.swift)
uses the same FluidAudio settings in the app and the comparison. We
ran each model in three fresh simulator processes, one per set. The
first set repeats one short, 23-word clip six times. Times below are
milliseconds. Load ends when the decoder is ready. First and later
times exclude loading. The last column is the **absolute** peak
physical footprint of that test process in MiB.

| Model and compute policy | Load | First | Median of runs 2–6 | Peak MiB |
| --- | ---: | ---: | ---: | ---: |
| 110M, CPU and Neural Engine allowed | 610 | 383 | 397 | 86.8 |
| 110M, CPU only | 326 | 352 | 402 | 86.8 |
| V2, app default | 1,173 | 1,104 | 1,045 | 119.6 |

Both 110M runs missed one word on each repetition. V2 got all six
right. On the separate 180-sentence set below, 110M got 101 sentences
right with 163 word edits, versus 119 with 103 edits for V2. On the
six longer recordings, 110M made two edits in 939 words and V2 made
none. Peak footprints for that longer run were 120.1, 119.9 and
173.1 MiB respectively. The results cover one run per configuration
and set. The earlier tables below use the single-worker comparison
settings and report changes in peak footprint.

Compiled caches can survive a relaunch. Both 110M plans reported
2,722 operations with no Neural Engine available. V2 logged a Core ML
shape inference diagnostic during loading and completed all 192
decodes. Check first use and the compute plan again on each phone.

## English

Milena, a Russian system voice, read 180 different English sentences at 155, 170
or 185 words per minute. Exact means zero word edits after cleanup and before
accepting a spelling suggestion. There were 1,215 reference words.
The 24 plain English controls use two English voices.
Files are in decimal MB. Peak is the increase in memory footprint in MiB.
The last column shows the median time to decode one sentence.

| Decoder | MB | Exact / 180 | Edits | Cyrillic clips | Plain / 24 | Peak | ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [Parakeet V2](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v2-coreml/tree/ee09c569f73759e6d44c9bd16766f477b2b36d39) | 464.4 | 119 | 103 | 0 | 24 | 74.3 | 935 |
| [Parakeet V2, Q4 GGUF](https://huggingface.co/handy-computer/parakeet-tdt-0.6b-v2-gguf/tree/58239cf6d0ecb0af921e7936c1e5e0a8dba91dbb) | 475.5 | 120 | 95 | 0 | 24 | 356.5 | 87 |
| [110M, 6-bit](https://huggingface.co/OpenVoiceOS-Model-Exports/parakeet-tdt-ctc-110m-coreml-6bit/tree/075e47ba57bb0798a97ab27db700d83592a593c4) | 86.0 | 101 | 163 | 0 | 23 | 37.2 | 235 |
| [Kirinki-110M](https://huggingface.co/FeanorLabs/Kirinki-110M/tree/1235d822bffaca1bba101d70e9e6ca458c9191cf) | 76.4 | 90 | 178 | 0 | 23 | 42.9 | 218 |
| [110M, 4-bit](https://huggingface.co/OpenVoiceOS-Model-Exports/parakeet-tdt-ctc-110m-coreml-4bit/tree/c749eddf909b4dc5900684113edc1c78605bb8ed) | 57.7 | 65 | 261 | 0 | 22 | 49.1 | 236 |
| [110M, INT8](https://huggingface.co/OpenVoiceOS-Model-Exports/parakeet-tdt-ctc-110m-coreml-int8/tree/5856b8cb05a6dd4659abc05483883eba43476cdf) | 114.6 | 96 | 164 | 0 | 23 | 41.1 | 234 |
| [110M, FP16](https://huggingface.co/FluidInference/parakeet-tdt-ctc-110m-coreml/tree/9bc92ead6e8f17eca92a869fd578ae76842b82ba) | 227.5 | 91 | 170 | 0 | 23 | 37.6 | 219 |
| [110M, Q8 GGUF](https://huggingface.co/handy-computer/parakeet-tdt_ctc-110m-gguf/tree/1c3f0d5378fdd358905cc410a93ed9e64f52d170) | 135.4 | 100 | 157 | 0 | 23 | 94.2 | 21 |
| [Whisper Small.en Q5](https://huggingface.co/handy-computer/whisper-small.en-gguf/tree/ab86448a84fcc15a96a9a2216d93a8dac8427da3) | 193.7 | 116 | 165 | 0 | 23 | 120.5 | 1232 |
| [Redux](https://huggingface.co/FluidInference/parakeet-redux-coreml/tree/8c5ef97a29cd120dc76b354b3f22b7fec3b486f9) | 220.3 | 58 | 435 | 25 | 24 | 61.9 | 1001 |
| Redux, English hint | 220.3 | 59 | 404 | 0 | 24 | 61.9 | 957 |
| [Ultra](https://huggingface.co/FluidInference/parakeet-ultra-coreml/tree/95eaa59a39d4394f047a4dc5cce480388a60d1b6) | 632.2 | 105 | 223 | 28 | 24 | 62.2 | 1021 |
| Ultra, English hint | 632.2 | 115 | 159 | 0 | 24 | 62.3 | 934 |
| GigaAM Multilingual v2 | 827.5 | 59 | 617 | 83 | 22 | 34.3 | 107 |

The 6-bit model needs 81% fewer bytes than V2, with a word error rate
of 13.4% versus 8.5%. It made fewer errors on 17 sentences,
tied on 117 and made more on 46. That makes it a candidate for
phones that cannot load V2. The 4-bit variant lost a further
36 exact sentences. Whisper Small.en matched nearly as many sentences as V2
but used more memory. The Q4 GGUF version of V2 scored well,
but the shipped V2 files are smaller and its peak was lower.

Passing an English hint to Ultra removed Cyrillic from all 28 affected
clips and increased exact sentences from 105 to 115. Redux also stopped
producing Cyrillic but gained only one exact sentence. Choosing a
script alone can leave wrong English words behind. These were test variants. The shortcut in
[Dictation](../../docs/dictation.md#english-only) uses V2 or Apple Speech.

[FeanorLabs](https://huggingface.co/FeanorLabs/Kirinki-110M/blob/1235d822bffaca1bba101d70e9e6ca458c9191cf/README.md)
reports running Kirinki on the CPU in an iPhone 11 Pro app. The three
compiled components and vocabulary total 76.4 MB. With the same local
110M decoder we saw 90 exact sentences and 178 edits, stable across
three runs. We tested recognition alone, without Kirinki’s optional
editing stage. Take it as the second phone candidate. Compare each
model with CPU only and with the Neural Engine allowed.

## Russian and mixed speech

The two [bilingual sets](README.md) share the same 12 Russian prompts
at different rates. They also contain 24 distinct prompts with English
technical terms and 24 spliced language switches. The four score columns count
whole utterances with zero word edits out of 24 per group.

| Decoder | MB | RU | Technical | Switches | EN | Peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [GigaAM Dev Q8](https://huggingface.co/alesha-pro/GigaAM-Dev-GGUF/tree/102584fc3d286fb9bbfdffdec223141fe8000a2f) | 255.1 | 24 | 8 | 15 | 23 | 19.4 |
| Dev Q4 trial | 143.7 | 24 | 8 | 10 | 23 | 19.3 |
| Dev Q5 trial | 171.5 | 24 | 8 | 12 | 23 | 19.3 |
| Dev Q6 trial | 201.1 | 24 | 8 | 13 | 23 | 18.7 |
| [GigaAM v4 Q4](https://huggingface.co/handy-computer/gigaam-v4-e2e-rnnt-gguf/tree/442d9ac7b0e71f6db48ad8021600a51bf48509c8) | 143.7 | 22 | 4 | 15 | 24 | 19.4 |
| [GigaAM Multilingual v2 Q8](https://huggingface.co/handy-computer/gigaam-multilingual-v2-e2e-rnnt-gguf/tree/900498822f139362454a97a487a9e9778ca57b01) | 827.5 | 22 | 7 | 23 | 22 | 34.3 |
| Multilingual v2 Q5 | 555.7 | 22 | 7 | 22 | 22 | 33.9 |
| Multilingual v2 Q6 | 641.6 | 22 | 7 | 22 | 22 | 33.9 |
| Parakeet Redux | 220.3 | 24 | 6 | 16 | 24 | 61.9 |
| Parakeet Ultra | 632.2 | 24 | 4 | 10 | 24 | 62.2 |

Dev Q8 handles the simple Russian clips well. Keep Multilingual v2
for changes of language within a sentence. These tests used local
re-quantizations of Dev Q8. Q4 saved 111 MB and lost five exact
switches without materially reducing peak footprint. GigaAM v4 is
a separate model. Use the original high-precision weights for a
future conversion and rerun the tests before considering distribution.

### A smaller Russian-only option

A separate simulator app ran Alpha Cephei’s
[Vosk file model](https://huggingface.co/alphacep/vosk-model-small-ru/tree/4d68c4017bcfa44e2a79581f7933339e916a35da)
and [streaming model](https://huggingface.co/alphacep/vosk-model-small-streaming-ru/tree/e18123ee13f694036a1eea82eb43f9895387cb59)
on four CPU threads using the same
[ONNX Runtime 1.30.0](../../scripts/grammar-runtime.py) that powers Quick Fix.
The INT8 sizes include the encoder, decoder, joiner and vocabulary. Files
are much smaller than Dev’s 255 MB. A smaller process footprint does
not follow.

| Decoder | MB | Plain / 24 | Controls / 84 | Technical / 24 | Switches / 24 | Short peak | Long peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Vosk file | 26.7 | 24 | 41 | 0 | 0 | 44.6 | 97.8 |
| Vosk stream | 27.8 | 20 | 35 | 0 | 0 | 49.8 | 49.8 |

The 84 additional Russian controls include names and loanwords. We
used 384 short and 22 long clips, including English as a negative
control, for each of three runs. Peaks are cumulative increases in MiB
across each entire set. Both models made nine errors on 585 words of
longer plain Russian. Keep GigaAM for mixed speech. Trial Vosk file
only if download size is the obstacle for short Russian notes. If long
recordings fail on memory, check streaming on the same phone.

The prototype used Accelerate for 80 Mel filter banks, a greedy decoder
and no CPU memory arena or allocation pattern. The file model used the
eight-second keyboard reader. Passing a full minute to the file model
in a separate [Mac reference program](https://github.com/k2-fsa/sherpa-onnx/releases/tag/v2.0.4)
failed in an encoder reshape. Keep the length guard. The streaming
model consumed 100 ms blocks, retained the encoder state and appended
800 ms of silence at the end. It used 77 frames per call with a
64-frame step. Enabling the runtime memory pool and allocation pattern
cut the streaming time for the long set from 20.0 to 12.7 seconds
without changing the scores or peak materially. On the file model it
raised the long peak to 141 MiB. Test the configuration per model.
With the same INT8 graphs and greedy search, the Mac and simulator
agreed on the number of exact plain Russian clips. Word edit counts
differed on 5 of 406 clips for the file model and 10 for streaming.
The two FP32 controls matched on per-clip word edit counts.

### TinyASR on the Mac

[Telegram’s TinyASR](https://huggingface.co/TelegramMessenger/TinyASR/tree/7a22af6ecb5b28aab96afb92be6b528b079a4d7d)
includes English, Russian and Ukrainian. With the voice detector it
takes 35.3 MB to download and 40.5 MB unpacked. On the same Apple M5 Max,
we compared [TinyASR 0.1.0](https://github.com/dkaraush/tinyasr/tree/39021c5372df3d311c9968583c60331e03ab097b)
to GigaAM on four CPU threads. We counted raw words before formatting.
Eleven configurations each ran three times on 384 short and 22 longer clips.
Compare these memory figures only within the Mac experiment.

With Russian selected, TinyASR matched 23 of 24 plain Russian clips and
4 of 24 switches. Dev matched 24 and 15 respectively. TinyASR’s median
peak increase rose from 106 MiB on the short set to 252 MiB on the
long set. Dev went from 181 to 222 MiB. The smaller file did little for
long recordings.

With English selected, TinyASR matched 92 of 180 English sentences read
by the Russian voice and returned no words for 12. Adding TinyLID
(3.9 MB) for language detection selected Russian 177 times and left
only 19 exact sentences. Keep explicit language control. This early Mac study used the GPL-era
revision. The [keyboard experiment](../../docs/dictation.md#tinyasr-lite)
pins later model and runtime revisions that declare Apache 2.0. Its
file-backed streaming results are [recorded separately](../../../.beans/zvukey-cdfp--evaluate-telegram-tinyasr-in-the-ios-keyboard.md).

## Longer recordings

Each process decoded six synthetic recordings in order. The first four
last about 6, 20, 60 and 120 seconds with 400 ms pauses. Two more last
about 20 and 60 seconds with 5 ms gaps. They repeat the same clean
sentences. Use them to find splits, truncation and memory spikes.
The short English test above is harder.

| Decoder | Set | Edits / words | Peak | Max peak | Resident | Total s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Dev, app | RU | 0/585 | 76.5 | 86.8 | 368 | 4.8 |
| Dev, reused decoder in 8 s windows | RU | 1/585 | 28.6 | 28.8 | 315 | 4.8 |
| Dev, keyboard decoder | RU | 1/585 | 24.1 | 24.3 | 317 | 5.4 |
| Dev Q4 trial, 8 s windows | RU | 1/585 | 29.7 | 29.7 | 209 | 6.4 |
| Multilingual v2, app | RU | 6/585 | 114.7 | 116.8 | 949 | 14.8 |
| Multilingual v2, 8 s windows | RU | 6/585 | 50.0 | 52.4 | 885 | 14.3 |
| Parakeet V2 | EN | 0/939 | 74.2 | 74.3 | 1621 | 30.3 |
| 110M, 6-bit | EN | 2/939 | 41.2 | 42.2 | 342 | 20.9 |
| Kirinki-110M | EN | 1/939 | 42.5 | 42.8 | 344 | 21.0 |
| 110M, FP16 | EN | 2/939 | 41.9 | 42.0 | 467 | 20.8 |
| 110M, Q8 GGUF | EN | 15/939 | 255.7 | 256.1 | 432 | 2.7 |
| Whisper Small.en Q5 | EN | 8/939 | 134.2 | 145.8 | 349 | 112.3 |

With Dev Q8 the bounded reader saved about 48 MiB at the median
peak. Its only error on these six simple recordings fell in the dense
minute. The larger mixed-language check below changed the decision.

The baseline app read a whole file and split long speech at pauses.
The [keyboard reader](../../HEXShared/GigaAM/KeyboardDevAudio.swift)
seeks to a quiet boundary within each eight-second window. The keyboard
decoder here ran inside the app test process. The actual extension also
needs room for recording, rendering and the host input method. The
120-second case tests the decoder alone beyond the in-keyboard Parakeet
limit.

### Check language switches before choosing a window

The wider check used 16 recordings totaling 815.8 seconds and 1,857
words. It combined the six simple recordings with Russian controls,
technical phrases and language switches. The joined phrases had either
400 ms or 5 ms gaps. Each fixed-window setting ran three times.

| GigaAM model | Reader | Word edits | Switches, edits / 352 | Peak MiB |
| --- | --- | ---: | ---: | ---: |
| Dev | App | 149 | 42 | 74.0 |
| Dev | 8 s | 220 | 91 | 28.0 |
| Dev | 16 s | 184 | 66 | 44.5 |
| Multilingual v2 | App | 128 | 13 | 109.9 |
| Multilingual v2 | 8 s | 156 | 23 | 47.7 |

Scanning 10 ms energy readings before reading each span matched
Dev’s 149 errors with uncapped spans. A 24 s cap yielded 157 errors
at 60.8 MiB in a single run. An eight-second cap lost too many English
words on language switches.

### Build 10 pause handling

The [app reader](../../HEXMobile/GigaAM/GigaAMRecording.swift) scans
one second at a time, keeps the same pause boundaries and then reads
each phrase from disk. We compared the old and new readers on the same
16 recordings with both Dev and Multilingual. All 13,053,176 samples
across 207 spans and all 16 raw transcripts matched for each model.

| Recording | Total samples | Largest phrase | Phrases |
| --- | ---: | ---: | ---: |
| Russian with pauses, about 60 seconds | 985,159 | 62,400 | 22 |
| Russian with pauses, about 120 seconds | 1,936,285 | 62,560 | 44 |
| Language switches with pauses | 1,085,758 | 52,800 | 24 |
| Continuous Russian, about 60 seconds | 942,585 | 942,585 | 1 |

These are input buffer counts. The decoder, 16,000-frame scratch
buffer, levels and other allocations also need memory. Uninterrupted
speech can still require a full-length phrase. The six long Russian
files kept the same scores of 0 and 6 edits in 585 words respectively.

## First use and storage

The [Core ML compiler](https://developer.apple.com/documentation/coreml/downloading-and-compiling-a-model-on-the-user-s-device)
ran inside a simulator app on all three compact exports. We verified
the files and compiled three components one at a time. For 6-bit, the
median verification took 40 ms and compilation took 223 ms. The extra
peak reached 16.4 MiB during compilation and 40.8 MiB by the end of
the six English decodes. All six scores matched the copies built on
the Mac.

A separate clean-install comparison measured local caches after the
first run. Across three trials, the 4-bit, 6-bit, INT8 and FP16 versions
of 110M all created about 227 MB of Core ML cache files in the simulator.
V2 created about 1,205 MB. A smaller download did not guarantee a
proportional reduction in cache size.

The 86.3 MB of compiled 6-bit files needed another 226.6 MB of cache.
An optimized test app loaded the
weights from Documents and decoded the six English recordings three
times, quitting between runs. On the default compute setting, the
cache stayed at 226.6 MB. Model setup fell from 430 ms to 84 ms on
the third run. CPU only took 394 ms and 8 ms respectively. Include
the first decode before comparing startup costs. The third launch
took about half a second through the first result in either mode.

During separate Xcode test runs the container path changed each time.
The same 6-bit cache grew to about 680 MB after three runs. Treat
that as a test artifact. Count the model, temporary downloads,
compiled output and local caches separately on a real phone.
These figures are logical file sizes. Actual storage can differ.

## Measurement

These tests used an Apple M5 Max, Xcode 27.3, an iOS 27 simulator,
FluidAudio 0.18.5 and CTranscribe 0.6.0. We ran 40 short configurations in
68 fresh Debug processes. Fourteen configurations ran three times,
including V2, Kirinki and the main GigaAM controls. The other 26,
including the 6-bit export, ran once. All 31 longer configurations ran
three times. The tables show individual readings or medians.
Repeated decodes use the same synthetic inputs.
Asset caches can persist across launches. No real speaker data was used.

- Files include only the weights, model metadata and vocabulary used
  by that decoder. The 6-bit input was 85,972,980 bytes. Its compiled
  directories and vocabulary took about 86.3 MB before runtime caches.
- Peak is the increase in the lifetime physical footprint peak for
  the entire run. Max peak is the largest increase across trials.
  Resident is the increase in peak resident bytes, including mapped
  pages. Both measurements are in MiB. Neither is a memory allowance.
- English time is the median decode per sentence. Total s covers all
  six long decodes. Exclude initial model setup. The keyboard decoder
  reopens the model per recording. Include incomplete decodes as
  missed words in the wider screening.
- English scores compare letter sequences after Polished formatting.
  The bilingual and long tests keep digits and equate ё with е.
  All comparisons ignore case and punctuation.

A smaller file can still need large working buffers. The device may
unpack weights or choose a different compute unit. Check
[Apple’s Core ML compression guidance](https://developer.apple.com/videos/play/wwdc2023/10047/)
and [memory measurements](https://developer.apple.com/documentation/xcode/gathering-information-about-memory-use)
on the intended phone before deciding.

## What to prototype

For English, the 6-bit export uses a single
`Preprocessor.mlmodelc` for the mel spectrogram and the encoder. All
three compiled components declare iOS 17 support. ZvuKey targets iOS 18
and later. The existing FluidAudio 0.18.5
[`loadLocal` path](../../HEXMobileTests/DictationComparisonEngine.swift)
takes `.tdtCtc110m`, reads the local vocabulary and uses one decoder
layer. Compare the app defaults with `parallelChunkConcurrency` set to
one before choosing settings for a phone trial. Give the variant its own
verified manifest, cache directory and failed-load history. Leave V2 and
its download marker alone. The export lists CC BY 4.0. Keep the notices for the
[6-bit conversion](https://huggingface.co/OpenVoiceOS-Model-Exports/parakeet-tdt-ctc-110m-coreml-6bit/tree/075e47ba57bb0798a97ab27db700d83592a593c4)
and [NVIDIA’s base model](https://huggingface.co/nvidia/parakeet-tdt_ctc-110m)
with any future distribution.

The [keyboard loader](../../HEXKeyboard/KeyboardParakeet.swift)
currently expects a separate `Encoder.mlmodelc`, uses CPU only for the
preprocessor and inspects the encoder’s Neural Engine plan. For 110M,
load the fused preprocessor with `.cpuAndNeuralEngine` and evaluate
[the Core ML plan](https://developer.apple.com/videos/play/wwdc2024/10161/?time=1029)
on that component. Keep the memory warning, cancellation and termination
guards. Use Apple Speech when the model is absent or unsafe.

The keyboard checks for at least half the estimated encoder work
on the Neural Engine before loading on iOS 26. From iOS 27 it first
looks for a 100 MiB rise in neural memory. A zero reading after load
can trigger a separate plan check. A positive reading below that
threshold can disqualify the model. The threshold came from much larger
models. File size alone cannot predict this counter. Measure both the
plan and the change in neural memory on each device before proposing a
separate rule for 110M. Confirm actual execution with Instruments.

For a Russian-only experiment, keep the ONNX graphs separate from the
text models. Test the file and streaming readers with the same inputs.
Check memory warnings and cleanup with Quick Fix already loaded. Never
silently send a bilingual recording to a Russian-only decoder.

For GigaAM, measure the app reader on a phone with the 16 kHz mono
PCM16 files the [app recorder](../../HEXMobile/AudioBackend.swift)
writes. Compare paused and continuous speech. Keep the
[keyboard reader](../../HEXShared/GigaAM/KeyboardDevAudio.swift)
in the extension and the [resampler](../../HEXShared/StreamingAudioResampler.swift)
for other formats.

## Phone tests

For a TestFlight check without a Mac, run the
[guided dictation test](../../docs/dictation.md#guided-dictation-test)
in a blank note on the phone. Compare the first and second Stop-to-result
times with the same sample and mic session. Note whether both attempts
used the same recognizer, where they ran, any fallback and remaining
keyboard memory at Stop. Repeat separately for another model or language.
These measurements include any app handoff after Stop. They cannot
separate model load from recognition or guarantee a cold start.

Use the [replay guide](phone-replay.md) to prepare the development host,
compile the pinned 110M files and run the same comparisons.

### What would justify a trial release?

1. Start with an [iPhone XR on iOS 18](https://support.apple.com/en-us/104985)
   for app recognition. Try an [iPhone SE (2nd generation) and iPhone 11
   on iOS 26](https://support.apple.com/guide/iphone/iphone-models-compatible-with-ios-26-iphe3fa5df43/26)
   for the extension. Include a phone that already runs V2 for comparison.
2. Measure cold compilation, an app relaunch and repeated use with a chat
   app open. Check actual headroom during load, capture and decoding.
   Record first and later latencies, memory warnings and any
   [jetsam reports](https://developer.apple.com/documentation/xcode/identifying-high-memory-use-with-jetsam-event-reports).
   Check keyboard recovery after closing the host, interrupted downloads,
   low memory and a missing English asset.
3. Test offline with native Russian speakers reading new English sentences
   and switching languages. Check Cyrillic substitutions, word errors and
   missing words near boundaries. Retain counts only. Include pauses,
   continuous speech and phrases shorter than eight seconds.
4. If the app stays reliable and improves on the available on-device
   recognizer, trial the smaller model as an optional download. Test
   the real keyboard separately before enabling it there. A crash,
   truncated result, unintended upload or missing fallback rules out
   broadening availability.

### Keep the current limits during the experiment

- [App selection](../../HEXMobile/SpeechEngineChoice.swift) requires
  more than 3 GiB of reported physical memory for V2 before iOS 26 and
  at least 5 GiB from iOS 26. Where iOS reports a limit, the app
  requires 1,400 MiB available. It also respects failed-load history.
  [GigaAM](../../HEXMobile/GigaAM/GigaAMTranscriber.swift) reserves
  the file size plus 384 MiB.
- The keyboard’s direct path starts with iOS 26. Its
  [Parakeet limits](../../HEXShared/KeyboardParakeetSettings.swift)
  include a minimum 131 MiB process limit, 58 MiB before load and another
  check based on audio duration. The
  [Dev path](../../HEXShared/GigaAM/KeyboardGigaAM.swift) checks
  56 MiB at start, 40 MiB at load and 32 MiB per decode.
  [Available memory](https://developer.apple.com/documentation/os/os_proc_available_memory)
  can change between checks.
