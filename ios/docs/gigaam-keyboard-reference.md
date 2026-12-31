# GigaAM Dev in a lower-memory iPhone keyboard

This is a handoff for ZvuKey maintainers. CopeyKey is a personal fork built from ZvuKey. Its GigaAM work explored how to keep the existing Q8 decoder running inside an iPhone 13 Pro Max keyboard across consecutive turns and longer recordings. The links below pin the reference implementation. The order reflects what seems easiest to evaluate independently on ZvuKey main.

## What we observed

An iPhone 13 Pro Max reported roughly 77 MiB of keyboard process allowance. In an early five-second-window CopeyKey build, three successful turns in one keyboard process reached 26.11, 29.55 and 36.71 MiB sampled total peak. Processing took 384, 783 and 590 ms respectively, including cleanup and setup. Memory returned to about 18–19 MiB after each turn. The recordings were different, so these numbers establish feasibility for those turns. They do not measure an improvement attributable to any one change, or predict the footprint of ZvuKey with additional features active.

A longer turn failed at a sampled 33.08 MiB peak. Inspection showed that a single empty or failed window could abort the result. The log did not identify which window failed or its native decoder status. Synthetic tests subsequently covered retaining recognized spans, retrying failed spans and preserving frame order. The follow-up build with adaptive windows and residency passed an unsigned iOS build and synthetic tests. We have no controlled same-audio phone comparison for that follow-up.

## 1. Cache verification independently

ZvuKey build 19 verified the entire Dev model again on each keyboard turn. See [the current verification policy](../../docs/adr/0014-gigaam-verification.md). CopeyKey keeps SHA-256 verification once per keyboard process per file identity, even when it releases the model handle. This can save a full read and hash of the 255 MB GGUF on later turns.

- Keep install-time digest verification and immutable, atomic publication.
- Key the process-local result by path, publication ID, device, inode, size and change timestamp. Reject symlinks and non-regular files. Recheck identity around verification and mapping. Invalidate on replacement, removal, repair or an identity read error.
- Keep this independent of model retention. It can be measured with the existing per-turn model lifetime.
- Compare cold and warm runs with the same audio. Hashing may warm file pages for decoding, so measure total time as well as time spent hashing.

[Reference implementation](https://github.com/shelajev/ZvuKey/blob/9e5dcfa5e6371de2e823d68eac43a74718e3ceb5/ios/HEXShared/GigaAM/KeyboardGigaAM.swift)

## 2. Add timing and memory to the existing diagnostics

Measure verification, mapping or reuse, per-window inference, total time after Stop, sampled peak footprint and available memory. Include the window cap, retry outcome and release reason. Native status codes can distinguish session setup failures from failed decoding. Keep the report opt-in and content-free. Model labels and coarse outcomes are enough.

Proposed comparison order is baseline, cached verification, then optional handle retention. Compare identical clips, several turns in the same keyboard, app switches and pressure. Track time from Stop to insertion, peak footprint, extension restarts and whether the same recognizer actually ran. A simulator can validate frame handling and regression fixtures. Phone tests should drive memory policy.

[CopeyKey instrumentation](https://github.com/shelajev/ZvuKey/commit/9e5dcfa5e6371de2e823d68eac43a74718e3ceb5) · [ZvuKey guided diagnostics](https://github.com/gAmUssA/ZvuKey/commit/e1c41d6c20)

## 3. Adapt windows and handle individual failures

The experiment caps a window at eight seconds with enough headroom and drops to five under pressure. It rechecks immediately before inference, including retries. Once the cap falls, it stays shorter for the rest of that turn. If the cap changes after a read, it rereads the same original frames within the new cap. The reference uses 50 MiB free to permit eight seconds. Treat it as a phone trial threshold and tune against ZvuKey's own recorder, typing features and device results.

- Keep Viktor's speech check so an audible fan does not become an affirmative. Preserve tests for quiet genuine speech.
- Read PCM in a bounded scratch buffer and handle short reads. Aim for pauses and keep sufficient context at the tail.
- On a failed window, try bounded padding or split just the failed span. Test exact frame coverage through cap changes and retries so the same words are not inserted twice.
- CopeyKey marks irrecoverable audible spans with a visible gap and preserves the successful spans. This is a product choice. ZvuKey can keep its all-or-nothing behavior and still adopt bounded retries.
- A low-memory refusal or a transient session failure can allow the next turn to retry. Keep corrupt-model and repeated process-interruption safeguards.

[Window code](https://github.com/shelajev/ZvuKey/blob/9e5dcfa5e6371de2e823d68eac43a74718e3ceb5/ios/HEXShared/GigaAM/KeyboardDevAudio.swift) · [Synthetic cases](https://github.com/shelajev/ZvuKey/blob/9e5dcfa5e6371de2e823d68eac43a74718e3ceb5/ios/HEXMobileTests/KeyboardGigaAMTests.swift) · [ZvuKey fan-noise fix](https://github.com/gAmUssA/ZvuKey/commit/513c41c26)

## 4. Trial model retention separately

CopeyKey can keep the mapped model handle for up to 30 seconds. Each recognition session is freed at the end of its inference. The retained handle is dropped when the keyboard hides, the timer expires, a memory warning arrives, or a new turn finds that the file identity changed. The trial also requires 44 MiB free after decoding to retain the handle. Keeping a mapping does not run inference while idle.

Try this after the verification-only comparison. Capture observed idle footprint, reuse latency and memory under swipe typing and model changes. Exercise dismissal during a turn, multiple views in the same process, file replacement, expiration and memory pressure. Ensure a competing model gets room before it loads.

## Scope of this reference

The useful parts are runtime behavior, targeted tests and measurement. Model defaults, app and keyboard settings, signing, layout and fallback policy belong to ZvuKey. The original weights and runtime are already part of Viktor's Dev path. This handoff requires no weights, new dependencies, app settings changes or changes to the earlier Compact Ultra PR.
