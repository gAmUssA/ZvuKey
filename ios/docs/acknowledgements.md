# Acknowledgements

Part of [ZvuKey for iPhone](../README.md).

The app shows these under Settings › Acknowledgements (`HEXMobile/AcknowledgementsView.swift`).

- **Russian Quick Fix** uses [ONNX Runtime](https://github.com/microsoft/onnxruntime/tree/v1.30.0)
  with the optional [Proofbird and OpenCorpora pack](russian-grammar.md).
  Generation copies Microsoft’s license and third-party notices into the app.
  The [pack notice](https://github.com/gAmUssA/ZvuKey/releases/download/ru-grammar-v1/NOTICE.txt)
  credits the model and dictionaries and describes the modifications.
- **RUPunct Small** adds optional punctuation suggestions after dictation.
  The app downloads the [vocabulary](https://huggingface.co/RUPunct/RUPunct_small)
  and [INT8 model](https://huggingface.co/ekhodzitsky/rupunct-small-onnx)
  separately. See [the pack notes](russian-dictation-review.md) and
  [MIT terms](../HEXMobile/RussianGrammarNotices.swift).
- **Rumble 2 Flash** uses [Reson8’s model](https://huggingface.co/Reson8/Rumble-2-Flash)
  based on [Qwen3-ASR](https://huggingface.co/Qwen/Qwen3-ASR-0.6B).
  [Kaption’s package](https://huggingface.co/kaptionai/rumble-2-flash-ane/tree/b3fd86b7336a3b28d472bf64b454738bf3425924)
  pairs a Core ML encoder with [AtomicChat’s decoder](https://huggingface.co/AtomicChat/Rumble-2-Flash-GGUF).
  ZvuKey repacks the decoder on the iPhone and uses the existing transcribe.cpp
  runtime. The app includes the [credits and Apache 2.0 license](../HEXMobile/Rumble/RumbleNotices.txt).
- **TinyASR Lite** uses Telegram’s [English, Russian and Ukrainian weights](https://huggingface.co/TelegramMessenger/TinyASR/tree/0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239),
  [TinyASR 0.1.0](https://github.com/dkaraush/tinyasr/tree/c2e03f26442ab2e4b9e14c3919a85eede2f86d84)
  and [Silero VAD](https://github.com/snakers4/silero-vad).
  The [local adapter](../TinyASR/NOTICE) maps integer weights read-only.
  The app bundles the Apache 2.0, MIT and Rust library notices.
- **GigaAM and transcribe.cpp**. The iPhone app uses the
  [transcribe.cpp v0.6.0](https://github.com/handy-computer/transcribe.cpp/releases/tag/v0.6.0)
  decoder with optional downloads of
  [GigaAM Multilingual v2](https://huggingface.co/handy-computer/gigaam-multilingual-v2-e2e-rnnt-gguf)
  and [GigaAM Dev](https://huggingface.co/alesha-pro/GigaAM-Dev-GGUF).
  The app bundles [the notices](../HEXMobile/GigaAM/GigaAMNotices.txt) for the
  decoder, ggml, miniz, Silero and the models. Model weights stay out of Git.
- **Google Books Ngram data:** English, Spanish, German, French and Italian keyboard
  word and word-pair frequencies (.hextm), English, German, French and Italian capitalization
  shares (.names/.capitals), and French and Italian validity lists (.valid) come from Google
  Books Ngram Viewer, version 3 (2020-02-17), by Google and the Google Books Ngram
  contributors (https://storage.googleapis.com/books/ngrams/books/datasetsv3.html),
  licensed under Creative Commons Attribution 3.0 Unported
  (https://creativecommons.org/licenses/by/3.0/). Hex lowercases and sums counts for
  1980–2019, filters spellings, selects informative pairs and quantizes probabilities.
  French and Italian validity lists retain words outside the model used at least 3,000
  times; capitalization lists store each word's share of capitalized uses. German, French
  and Italian use corpus spellings, retaining French and Italian elisions. English and
  Spanish use the spelling lists below.
- **SCOWL:** English words are checked against SCOWL (Spell Checker Oriented Word Lists)
  and VarCon by Kevin Atkinson, sizes up to 70 (<http://wordlist.aspell.net/>). Copyright
  2000-2018 by Kevin Atkinson. Permission to use, copy, modify, distribute and sell these
  word lists, the associated scripts, the output created from the scripts, and its
  documentation for any purpose is hereby granted without fee, provided that the above
  copyright notice appears in all copies and that both that copyright notice and this
  permission notice appear in supporting documentation. Kevin Atkinson makes no
  representations about the suitability of this array for any purpose. It is provided
  "as is" without express or implied warranty. SCOWL's inflections come from WordNet 1.6,
  Copyright 1997 by Princeton University, all rights reserved, provided "as is" without
  warranties (the full notice is in the app); its other sources are public domain.
- **Leipzig Corpora Collection:** English words newer than the books and their spellings
  ("ChatGPT", "TikTok") come from the [Leipzig Corpora Collection](https://wortschatz-leipzig.de/en/download)'s
  English news downloads for 2023, 2024 and 2025, Leipzig University and the Saxon Academy
  of Sciences and Humanities in Leipzig (D. Goldhahn, T. Eckart and U. Quasthoff, LREC 2012),
  licensed under [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/).
  Hex keeps only word counts, how many sites use each word and its spellings.
- **Russian swipe word data** uses the [Leipzig Corpora Collection's Russian news download](https://downloads.wortschatz-leipzig.de/corpora/rus_news_2023_1M.tar.gz)
  (Leipzig University and the Saxon Academy of Sciences and Humanities in Leipzig,
  D. Goldhahn, T. Eckart and U. Quasthoff, LREC 2012) under
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Tatoeba contributors'
  [Russian CC0 export](https://downloads.tatoeba.org/exports/per_language/rus/)
  of 19 December 2026 supplies conversational counts under
  [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). ZvuKey filters words
  and word pairs, adds common messages and stores quantized probabilities in
  [the offline dictionary](../benchmark/typing/README.md#russian-swipe-dictionary).
- **Norwegian Bokmål word data:** Norwegian Bokmål keyboard language model: N-grammer fra Nasjonalbiblioteket 2026,
  National Library of Norway (Nasjonalbiblioteket). Book unigrams and bigrams ("digibok"),
  language nob, 1980–2019. CC0 1.0 Universal: https://creativecommons.org/publicdomain/zero/1.0/
  https://data.norge.no/nb/datasets/f2eebe8b-bd83-34e4-bcf3-c0c5e37a77f8/n-grammer-fra-nasjonalbiblioteket-2026
  Spelling filter: Norsk ordbank – bokmål 2005, 1 February 2022, University of Bergen
  (Universitetet i Bergen) and the Language Council of Norway (Språkrådet), distributed by
  Nasjonalbiblioteket. CC BY 4.0: https://creativecommons.org/licenses/by/4.0/
  https://data.norge.no/en/datasets/f0db926d-a154-3a12-82b8-6573b57f6dbb/norsk-ordbank-norwegian-bokmal-2005
  Changes: normalized and lowercased word forms, filtered the book counts to attested
  Bokmål spellings, selected informative pairs and quantized probabilities into HXTM v3.
  The Bokmål validity list (nb.valid) is the Norsk ordbank standard full forms outside the model
  that the same book counts use at least 1,000 times, with each word's count quantized to a cost.
- **Portuguese word data:** Portuguese (Brazil) keyboard language model (pt.hextm), capitalization list (pt.capitals) and
  validity list (pt.valid): word and word-pair counts from the Leipzig Corpora Collection's
  downloadable Portuguese corpora (por-br_newscrawl_2011, por_news_2019 to 2024, por_newscrawl_2011
  to 2020, por-pt_newscrawl_2011 and por-pt_web_2014 and 2015, 1M sentences each), Leipzig University
  and the Saxon Academy of Sciences and Humanities in Leipzig: D. Goldhahn, T. Eckart and
  U. Quasthoff, Building Large Monolingual Dictionaries at the Leipzig Corpora Collection: From 100
  to 200 Languages, LREC 2012. https://wortschatz-leipzig.de/en/download
  And from ParlaIbero-BR: Parliamentary Speeches from Brazil (2003-2025) and ParlaIbero-PT:
  Parliamentary Speeches from Portugal (1976-2025), version 2, by Rodrigo Rodrigues-Silveira,
  University of Salamanca, Harvard Dataverse. https://doi.org/10.7910/DVN/VTXNW3 and
  https://doi.org/10.7910/DVN/VRPUFU
  Both under Creative Commons Attribution 4.0 International: https://creativecommons.org/licenses/by/4.0/
  Changes: gave each news sentence to Brazil or Portugal by the site it came from, lowercased and
  counted words (Brazil's speeches from 2009, Portugal's from 1995, each news use counted ten times a
  speech's) and word pairs (news only), left out spellings the 1990 spelling agreement retired and
  plain spellings of a much commoner accented word, selected informative pairs and quantized
  probabilities into HXTM v3. The capitalization list is the share of
  each word the Brazilian counts write with a capital first letter. The validity list holds Brazil's
  spellings outside the model and Portugal's own spellings from the Portuguese counts, each word's
  count quantized to a cost. Hex's own chat words (such as vc, pra and tá) were written for Hex.
- **English key calibration:** English key calibration (en.hxkg) is fitted from the training splits of futo-org/swipe.futo.org (https://huggingface.co/datasets/futo-org/swipe.futo.org) and Leiva et al., How-We-Swipe Shape-writing Dataset (MobileHCI 2021; https://osf.io/sj67f/). Hex converts touch coordinates, fits per-key Gaussian distributions and quantizes them into HXKG v1; no individual traces are bundled.

  MIT License

  Copyright (c) 2025 FUTO
  Copyright (c) 2021 L. A. Leiva, S. Kim, W. Cui, X. Bi, A. Oulasvirta

  Permission is hereby granted, free of charge, to any person obtaining a copy
  of this software and associated documentation files (the "Software"), to deal
  in the Software without restriction, including without limitation the rights
  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
  copies of the Software, and to permit persons to whom the Software is
  furnished to do so, subject to the following conditions:

  The above copyright notice and this permission notice shall be included in all
  copies or substantial portions of the Software.

  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
  SOFTWARE.
- **LDNOOBW:** The keyboard's suggestion filter uses the
  [List of Dirty, Naughty, Obscene, and Otherwise Bad Words](https://github.com/LDNOOBW/List-of-Dirty-Naughty-Obscene-and-Otherwise-Bad-Words/tree/5faf2ba42d7b1c0977169ec3611df25a3c08eb13)
  (LDNOOBW), © 2012–2020 Shutterstock, Inc., and contributors: its English, Spanish,
  German, Norwegian, French, Italian and Portuguese lists, licensed under
  [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/).
  Hex lowercased and classified the entries, omitted ordinary, medical and search-only
  terms, and added common slurs, inflections and spelling variants.
  ZvuKey maintains the Russian entries separately.
- **Parakeet V2:** Hex dictates English with NVIDIA's
  [Parakeet TDT 0.6B v2](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v2), licensed under
  [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/),
  downloaded as FluidInference's
  [Core ML conversion](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v2-coreml)
  (CC BY 4.0, encoder weights at reduced precision), used unchanged.
- **Parakeet Ultra:** Settings › Dictation › Model: Multilingual downloads
  [Parakeet Ultra](https://huggingface.co/moondream/parakeet-ultra) by Moondream, a
  post-training of NVIDIA's
  [Parakeet TDT 0.6B v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3), both licensed
  under [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/),
  as FluidInference's [Core ML conversion](https://huggingface.co/FluidInference/parakeet-ultra-coreml)
  (CC BY 4.0: 8-bit integer encoder weights, decoder and joint re-exported), used
  unchanged.
- **Compact Ultra** is an [optional keyboard experiment](compact-ultra.md).
  Oleg Šelajev adapted the Moondream and NVIDIA model to a fixed five-second
  input with grouped 8-bit palettes and precomputed position projections.
  The [encoder](https://github.com/shelajev/ZvuKey/releases/tag/compact-ultra-v1)
  carries [CC BY 4.0 attribution](../benchmark/compact-ultra/CompactUltra-v1.txt).
  This configuration uses [his window and buffer changes](https://github.com/gAmUssA/ZvuKey/pull/22)
  to FluidAudio 0.18.5.
- **FluidAudio and fastcluster:** On-device Parakeet speech recognition runs through
  [FluidAudio](https://github.com/FluidInference/FluidAudio) by FluidInference (Apache License
  2.0, compiled with `traits: []` so TTS, G2P, diarization and `NemoTextProcessing` are omitted),
  which builds `FastClusterWrapper` from fastcluster (2-clause BSD, © 2011 Daniel Müllner,
  © Google Inc.; full notice reproduced in the app).
- **FineWeb, OpenAssistant and Aya:** Settings › Labs › Smart context autocorrect downloads
  a typing model that Hex trained from scratch on text from
  [FineWeb](https://huggingface.co/datasets/HuggingFaceFW/fineweb),
  [FineWeb-Edu](https://huggingface.co/datasets/HuggingFaceFW/fineweb-edu) and
  [FineWeb-2](https://huggingface.co/datasets/HuggingFaceFW/fineweb-2) by Hugging Face, made
  available under the [Open Data Commons Attribution License v1.0](https://opendatacommons.org/licenses/by/1-0/),
  and on the human-written messages of OpenAssistant's
  [oasst1](https://huggingface.co/datasets/OpenAssistant/oasst1) and
  [oasst2](https://huggingface.co/datasets/OpenAssistant/oasst2) and of the
  [Aya Dataset](https://huggingface.co/datasets/CohereLabs/aya_dataset) by Cohere Labs,
  licensed under the [Apache License, Version 2.0](https://www.apache.org/licenses/LICENSE-2.0).
  Hex cleaned and sampled the text; the model holds what it learned from it, not the text
  itself. The release's `LICENSES.md` travels with the model.- **RLA-ES:** Spanish words are checked against RLA-ES, the Spanish spelling dictionaries
  for LibreOffice by Santiago Bosio and contributors (Spain and Mexico), used under the
  [Mozilla Public License 1.1](https://www.mozilla.org/en-US/MPL/1.1/)
  (<https://github.com/sbosio/rla-es>).

Polish's three entries show while the keyboard bundles `pl.hextm`
(`AcknowledgementsView.polishEntries`):

- **National Corpus of Polish n-grams:** Polish word and word-pair frequencies come from
  the n-grams of NKJP's balanced subcorpus (Institute of Computer Science, Polish Academy
  of Sciences; <http://zil.ipipan.waw.pl/NKJPNGrams>), made available under a
  [Creative Commons Attribution](https://creativecommons.org/licenses/by/) licence (the page
  names no version).
- **ParlaMint:** which Polish spellings are missing their marks, and which words are names, is
  checked against the Polish part of ParlaMint 5.0 (Erjavec et al., CLARIN.SI, <http://hdl.handle.net/11356/2004>),
  licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- **PoliMorf:** Polish words are checked against PoliMorf 2018-07-23
  (<http://hdl.handle.net/11321/577>), under the 2-clause BSD licence whose notice the app
  reproduces in full: portions copyright © 2011 Marek Futrega, Piotr Gackiewicz, Mirosław
  Prywata, Włodzimierz Macewicz, Marcin Miłkowski; © 2007–2018 Zygmunt Saloni, Włodzimierz
  Gruszczyński, Marcin Woliński, Robert Wołosz, Danuta Skowrońska; © 2011–2018 Institute of
  Computer Science, Polish Academy of Sciences.
