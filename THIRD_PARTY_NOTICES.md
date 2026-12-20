# Third-party notices

ZvuKey is a fork of [Jex](https://github.com/joelhooks/jex), based on [Hex](https://github.com/anomalyco/hex) by Christopher Langton.
The [MIT license](LICENSE) covers the fork's source. See the following files
for the components and data used by the iPhone build.

- [App acknowledgements](ios/docs/acknowledgements.md) cover the typing models,
  speech engines, dictionaries and data sources shown in Settings.
- [GigaAM and transcribe.cpp notices](ios/HEXMobile/GigaAM/GigaAMNotices.txt)
  credit the app and keyboard decoders, their dependencies and the optional speech models.
- [Unicode terms](ios/HEXShared/FullKeyboard/Emoji/LICENSE-Unicode.txt) cover
  the emoji data.
- [Typing benchmark attribution](ios/benchmark/typing/README.md) and the
  [source lexicon notices](ios/benchmark/typing/licenses/credits.txt) cover
  the evaluation data and model inputs.
- [Synthetic speech fixtures](ios/Fixtures/vocabulary/README.md) include
  provenance and license information.
- The [optional neural model](ios/NeuralLM/README.md) is supplied locally by
  the person building the app.

## Cleanup tagger

Hex's `CleanupTaggerV3.1` is fine-tuned from Answer.AI's
[ModernBERT-base](https://huggingface.co/answerdotai/ModernBERT-base),
licensed under the [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0).
Enabling cleanup downloads the iOS-compatible model from the
[Hex model release](https://github.com/anomalyco/hex/releases/tag/model-cleanup-tagger-3).
