---
# zvukey-cdfp
title: Evaluate Telegram TinyASR in the iOS keyboard
status: completed
type: task
priority: normal
created_at: 2026-12-29T23:34:28Z
updated_at: 2026-12-30T00:37:39Z
parent: zvukey-7gjd
---

Investigate [Telegram TinyASR](https://huggingface.co/TelegramMessenger/TinyASR) with the
[Rust runtime](https://github.com/dkaraush/tinyasr) in ZvuKey’s keyboard, particularly for older iPhones.

- [x] Check the model, runtime, license, languages and previous findings.
- [x] Map the model to memory limits, mic access, privacy and fallback.
- [x] Measure recognition, latency and memory in the keyboard using synthetic audio.
- [x] Repeat with the idle recorder page and file verification. Check teardown over ten loads.
- [x] Compare English with the existing local decoder and test fixed technical vocabulary.
- [x] Compare the stock runtime with a disposable file-backed memory probe and verify matched output.
- [x] Replay synthetic PCM at speaking speed through the keyboard WebKit message handler and waveform.
- [x] Record a recommendation and the remaining device checks.

## Summary of Changes

**Try file-backed TinyASR streaming on a real iPhone as an opt-in small pack.** Keep GigaAM Dev for
Russian in the keyboard, Multilingual v2 for language switches in the app and Parakeet V2 or Apple for
English. The simulator keyboard peaked at 74.0 MiB with upstream TinyASR streaming, 55.1 MiB with Dev and
45.8 MiB with a modified TinyASR runtime. The trial added 35 MiB on disk. Across 707 paired decodes, each
transcript matched its heap control byte for byte.

This was a local feasibility study for the Build 18 milestone. No shipped app, keyboard, defaults,
downloads or TestFlight builds changed.

### Inputs

- ZvuKey `8a875cf6fa44450757c48b6b08690664dfb5e14c`, Xcode 27.3, iOS 18 target, Release keyboard in a
  separate text host on an arm64 iPhone 17e simulator running iOS 27.0 on an M5 Max. No physical phone
  ran it.
- [Telegram model snapshot](https://huggingface.co/TelegramMessenger/TinyASR/tree/0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239/models)
  and
  [Rust C API v10](https://github.com/dkaraush/tinyasr/blob/c2e03f26442ab2e4b9e14c3919a85eede2f86d84/include/tinyasr.h).
  The English, Russian and Ukrainian INT4 pack with Silero VAD takes 35,337,796 bytes to download (33.7
  MiB) and 40,461,808 bytes unpacked (38.6 MiB). Dev is 255,076,352 bytes. TinyLID adds 3,877,996
  download bytes.
- Both
  [model](https://huggingface.co/TelegramMessenger/TinyASR/blob/0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239/README.md)
  and
  [runtime](https://github.com/dkaraush/tinyasr/blob/c2e03f26442ab2e4b9e14c3919a85eede2f86d84/README.md)
  declare Apache-2.0 at those revisions.
  [Silero VAD](https://github.com/snakers4/silero-vad/blob/master/LICENSE) declares MIT. The
  [Mac study](../ios/benchmark/dictation/older-iphones.md#tinyasr-on-the-mac) documented the previous GPL
  terms. The source, headers and compressed pack matched that study. Use the current pins and review
  redistribution notices before shipping.
  [TinyASRSwift](https://github.com/cayde-6/TinyASRSwift/blob/a7ccd39cc28d10918845ee725581536dba7a258f/NOTICE)
  wraps this same revision. The probe linked the source-built runtime directly.

### Russian recognition and memory

The keyboard used about 27 MiB with its recorder page loaded and mic off. Each row covers three fresh
processes running the same 24 short Russian clips (12 texts at two rates) then six longer clips with 585
reference words. The longest, 121 seconds, is a stress case. Each process verified model sizes and
hashes. TinyASR used four threads and beam width four.

| Decoder | Exact short clips / 24 | Word edits / 585 words in long clips | Keyboard peak MiB, median (range) | First result ms |
| --- | ---: | ---: | ---: | ---: |
| GigaAM Dev, 8 s windows | 24 | 1 | 55.1 (55.1–55.2) | 154 |
| TinyASR, file | 23 | 4 | 111.8 (108.4–113.2) | 115 |
| TinyASR, 8 s windows | 23 | 13 | 71.6 (70.8–73.3) | 117 |
| TinyASR, low-CPU streaming | 24 | 7 | 74.0 (73.7–74.8) | 197 |
| File-backed trial, file | 23 | 4 | 84.3 (84.0–84.4) | 126 |
| File-backed trial, 8 s windows | 23 | 13 | 43.4 (43.1–43.4) | 127 |
| **File-backed trial, low-CPU streaming** | **24** | **7** | **45.8 (43.6–46.2)** | **212** |

Peak is the whole keyboard process’s `ledger_phys_footprint_peak`. The first result includes checking
files, loading the model and decoding the same 2.05 s recording as fast as possible. Disk caches may be
warm. Dev loaded its mapped weights in 3.5 ms and spent 102 ms checking the larger file. Streaming used
320 ms audio blocks and only final words counted. First partials usually needed 640 ms of audio on short
Russian clips.

Ten successive loads in one keyboard each for Dev, TinyASR file and streaming showed no sustained growth
in live heap. One longer stock streaming run with glossary terms reached 88.3 MiB. Replaying the same
inputs peaked at 63.1 MiB. Fresh processes matter because the simulator can reuse pages. The
[77 MiB example](../ios/docs/compact-ultra.md) is a total allowance for one device. Actual limits vary.
[Simulator does not reproduce device memory limits](https://developer.apple.com/videos/play/wwdc2019/418/).

### Where the memory went

The
[file reader](https://github.com/dkaraush/tinyasr/blob/c2e03f26442ab2e4b9e14c3919a85eede2f86d84/src/model.rs#L1477-L1492)
reads one tensor at a time. The
[CPU kernels](https://github.com/dkaraush/tinyasr/blob/c2e03f26442ab2e4b9e14c3919a85eede2f86d84/src/kernels.rs#L1539-L1617)
then keep rearranged weights and scales in heap buffers. The disposable Mac tool saved those 468 blocks
in a 36,699,152-byte file. The simulator keyboard mapped it read-only, checked each block against the
newly packed tensor and released the heap copy. Activations stayed writable. Download size stayed at 33.7
MiB. Installed model data grew from 38.6 to 73.6 MiB.

For a controlled comparison, the same experimental binary also ran with heap storage. All 270 pairs (30
clips × 3 modes × 3 repetitions, 18 processes) produced identical transcript digests. The unmodified
runtime’s per-clip scores matched too. Another 430 pairs matched across English, Ukrainian, Russian,
glossary and silence tests. With streaming, added heap at load fell from 48.3 to 12.4 MiB, peak footprint
from 74.1 to 45.8 MiB and median model load rose from 75 to 80 ms. After ten load and release cycles,
idle footprint ranged from 27.3 to 27.7 MiB. Additional peak resident size fell only from 102 to 97 MiB.
[Clean mapped pages can be reclaimed](https://developer.apple.com/videos/play/wwdc2018/416/). Hardware
may pay a latency or energy cost for reloading them.

Missing, empty, wrong-version, truncated, byte-altered and extra data failed the host probe. Forced NEON
and i8mm produced identical packed files. Dot-product kernels needed different bytes. Generate one cache
in the containing app for the device, keyed to model digest, packing revision and CPU layout, if this
advances. Validate before use and invalidate on incompatible updates. Keep the original model for
recovery.

### Speech paced through the keyboard

In a separate exercise the simulator fed 16 kHz mono PCM16 through the real WebKit message handler in
1,024-frame blocks, with the ZvuKey waveform sampling and the PCM writer running. Three Russian and three
English clips produced identical text with either storage method and matched unpaced decoding. Each pass
checked all 1,396 message payloads and frame counts. No mic opened. The lab drove the waveform directly.
It did not exercise the production dictation controls, insertion or real interruptions.

With four threads and mapped weights, the first nonempty partial arrived 0.66–1.31 seconds after the
synthetic input began. Finishing and closing the synthetic file took 49–98 ms beyond the expected last
sample. On the 58.9 s Russian clip, peak footprint was 45.9 MiB versus 73.3 MiB with heap buffers. Each
made one word error on this clip. A final pair used two threads with forced NEON. The 21 s recording
finished 168 ms after its scheduled end with mapped weights and 164 ms with heap buffers. This is a CPU
path check on the M5 Max. Older iPhone speed remains unknown.

### Recognition controls

The first series ran 5,037 decodes in 24 keyboard processes without the recorder page. Four variants each
saw 384 short clips, three saw 22 longer clips and one streaming variant saw 77 clips. All three repeats
matched per clip on word edits, language, Cyrillic flags and empty results. The
[synthetic fixtures](../ios/benchmark/dictation/README.md) include spliced speaker changes. The 384 clips
contain 288 distinct texts, including 84 Russian controls with names and loanwords. Table cells count
exact word matches before formatting, suggestions or Quick Fix. Case and punctuation were ignored. The
Russian comparison treated ё as е.

| Mode | Russian / 24 | RU controls / 84 | Technical / 24 | Switches / 24 | English / 24 | English in a Russian voice / 180 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Dev, 8 s windows | 24 | 57 | 8 | 14 | 23 | 9 |
| TinyASR, Russian file | 23 | 44 | 5 | 4 | 16 | 19 |
| TinyASR, English file | 0 | 0 | 0 | 0 | 24 | 94 |
| TinyASR + TinyLID | 23 | 44 | 5 | 3 | 24 | 19 |

A session accepts one language. The API rejected an empty language, a list and an unsupported code.
TinyLID picked Russian for 177/180 English sentences read by the Russian voice Milena. Explicit English
produced zero Cyrillic clips. The Mac study’s 92/180 explicit English score differed slightly. Keep
platform results separate.

On the same 180 sentences (1,215 words) read by Milena, explicit English streaming scored 94/180 (200
edits, six empty results). File mode scored 94/180 (226 edits, 12 empty).
[Parakeet V2](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v2-coreml/tree/ee09c569f73759e6d44c9bd16766f477b2b36d39)
got 119/180 (103 edits, none empty). All three configurations got 24/24 ordinary English clips and
emitted zero Cyrillic on the 180 clips. V2 ran through the direct keyboard loader on the simulator CPU
for an accuracy comparison. Device eligibility and Neural Engine performance are untested. A separate
Ukrainian check with Lesya got 11/12, one edit in 54 words.

### Technical terms

The context API received only 11 fixed terms from the benchmark (GitHub, Docker, Python, TestFlight,
Slack, Swift, Xcode, Jira, API, iPhone and Zoom). No text from a user or host field entered the
recognizer. With the default context weight, both file and low-CPU streaming improved from 5 to 14 exact
technical phrases out of 24. Both stayed at 4/24 switches.

To check whether the glossary worked on new sentences, 56 further Russian prompts used the same synthetic
speaker without repeating the reference sentences. On 22 containing glossary terms, accuracy rose from
4/22 to 12/22. On 22 ordinary Russian controls it fell from 22 to 20 because camera «зум» became “Zoom”
twice. Removing that single term restored both and kept 11/22 exact technical results (Dev got 9).
Unlisted products stayed at 3/12 (Dev got 5). Five seconds of silence produced no words. If the
experiment advances, keep glossary terms local and make ambiguous substitutions optional.

### What to check on an iPhone

1. Use a low-memory iPhone that supports ZvuKey’s direct recording path and a newer control phone. ZvuKey
   targets iOS 18. Direct capture needs iOS 26+, Full Access and mic permission. Earlier systems need an
   active ZvuKey mic session. TinyASR only decodes audio. Keep permission, protected-field, Incognito and
   field-change handling intact.
2. Run [Guided dictation test](../ios/docs/dictation.md#guided-dictation-test) in Notes and a messaging
   app in airplane mode. Compare cold and warm starts at 3, 20, 60 and 90 seconds, ten consecutive turns,
   interruptions and low-memory conditions. Record peak footprint, available memory, first partial, delay
   from Stop to insertion, heat, battery and extension exits. Keep audio and message text out of
   diagnostics.
3. Measure available memory before capture, load and each decode. Dev’s 56/40/32 MiB free-memory guards
   belong to Dev. Set a TinyASR guard only after hardware measurements. Test absent, damaged, interrupted
   and incompatible caches. Offer the existing local fallback before capture if needed. Insert only final
   text once into the original eligible field. Cancellation or a field change must never insert anything.
4. Keep language selection explicit. Compare native Russian, English with Russian accents, names, mixed
   speech and noisy rooms with real speakers. Include silence and controls for unintended changes. Retain
   [English once](../ios/docs/dictation.md#english-once). Hold distribution until the phone shows stable
   memory, acceptable latency and useful accuracy.

### Validation

- Rust 1.100.1 built both static libraries with
  `RUSTC_BOOTSTRAP=1 cargo build -Z build-std=std,panic_abort --locked --release --features c-api` in isolated toolchain
  storage for `aarch64-apple-ios-sim` and `aarch64-apple-ios`. Only the stock runtime linked into the
  unsigned generic iPhone probe. The measured lab ran in the simulator. The temporary comparison code and
  model files stayed outside Git.
- `cargo test --release --offline --locked --features c-api --target aarch64-apple-darwin --lib` reported
  32 passed. The repeat in a temporary copy pointed the optional TinyPar tests at the verified file so
  their conditional assertions ran. The keyboard used no TinyPar.
  `cargo clippy --all-targets --features c-api --locked -- -D warnings` failed on upstream lints,
  including loop style, argument count and literal precision. The diagnostic sets matched between the
  control and the trial.
- `acr check` was current for Codex. Source branding, XcodeGen and `audit-ios-privacy.sh --source-only`
  passed. `xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile` on a second simulator passed
  1,835 tests, skipped 37 and failed none. Enabled three of those cases separately using synthetic
  fixtures (Dev comparison, English replay and Ultra’s 77-case comparison). All passed. The rest require
  other fixtures, opt-in switches, downloads or Apple Speech. No signing, phone installation or upload.
