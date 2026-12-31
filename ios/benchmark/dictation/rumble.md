# Rumble 2 Flash in the iPhone keyboard

For build 19, try short phrases in one language. Keep TinyASR Lite for
a small download and compare GigaAM Multilingual v2 for switching
languages. [Setup](../../docs/dictation.md#rumble-2-flash) explains how
to choose a model and check the actual recognizer.

## What the simulator ran

The [initial study](../../../.beans/zvukey-ncs6--evaluate-reson8-rumble-2-flash-on-zvukey-dictation.md)
compared several conversions and automatic language detection. The
keyboard experiment uses the eight-second Core ML encoder and AD-Q5_K_M
decoder in the [Kaption package](https://huggingface.co/kaptionai/rumble-2-flash-ane).
It sets an English or Russian prompt and checks for speech locally.
It needs no separate voice detector download.

Two runs of the Swift keyboard decoder on an iPhone 17e simulator running
iOS 27.0 produced identical text and outcomes on all 1,462 synthetic
recordings. These replays exclude Apple fallback.

- Of the first 1,002 clips, all 822 supported short speech clips produced
  text. There were 468 exact matches after normalization. All 114 short
  controls returned no speech. The decoder refused 24 Ukrainian clips and
  all 42 recordings longer than eight seconds, including 32 long controls.
- The remaining 460 clips included 300 speech clips with trimming or added
  fan noise and 160 non-speech controls. All 300 produced text. All 160
  controls returned no speech.

## Word errors

Each cell counts insertions, deletions and substitutions against the same
normalized reference. Lower is better. Rows are selected subsets. The
Russian voices read English prompts synthetically. The results cannot
estimate accuracy for real accents.

| Speech | Clips | Reference words | Rumble | TinyASR Lite | GigaAM Dev | GigaAM Multilingual v2 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Russian | 24 | 128 | 2 | 0 | 0 | 2 |
| English | 24 | 156 | 0 | 0 | 1 | 2 |
| Russian with English terms | 24 | 112 | 17 | 25 | 22 | 20 |
| Switching languages | 24 | 176 | 30 | 86 | 33 | 5 |
| English read by a Russian voice | 180 | 1,215 | 257 | 206 | 1,117 | 609 |

Rumble kept all 180 English prompts out of Cyrillic, but made more word
errors than Lite. On mixed Russian prompts it retained only 10 of 25
expected Latin words. Compare your own phrases on a phone.

## Time, memory and integration

For the 822 short speech clips, the standalone decoder took 425 ms at
the median and 468 ms at the 95th percentile. Peak process footprint
was 43.5 MiB. In a separate app's text field, the full Debug keyboard
peaked near 70 MiB. It inserted the expected Russian and English sentences
once each, returned no text for a fan and discarded cancelled turns.
A nine-second recording triggered the installed-language retry. Apple
Speech failed on this simulator. The keyboard reported the time limit
without inserting a partial transcript.

The Dev speech check suppressed 216 false transcriptions across 306
synthetic non-speech clips. All 1,156 speech outputs matched the previous
Dev path, including its mistakes. This comparison includes the long
controls that the Rumble decoder refused.

Run [the pinned model tests](../../docs/build-and-test.md#build-and-check-rumble-2-flash)
for a reproducible two-language check. Follow the
[phone checklist](../../docs/testflight.md#try-rumble-and-gigaam-dev-in-build-19)
for keyboard memory limits, microphone behavior, installed Apple fallback,
battery use and accuracy with human voices.
