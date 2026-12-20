#!/usr/bin/env python3
"""Build the Russian swipe lexicon with the keyboard's existing HXTM v3 writer.

This is an offline maintainer tool. See benchmark/typing/README.md for provenance.
Only aggregate word and adjacent-word counts enter the keyboard.
"""

import argparse
import bz2
import gzip
import hashlib
import io
import re
import runpy
import tarfile
import unicodedata
from collections import Counter
from collections.abc import Iterable, Iterator
from pathlib import Path

HERE = Path(__file__).resolve().parent
IOS = HERE.parent
HXTM = runpy.run_path(str(HERE / "build-typing-model.py"))
NEWS = "rus_news_2023_1M"
NEWS_SHA256 = "9e09e5298f4a2a2dffed14d00478bbe61f02e53647986150879520c877e8f76d"
CC0_SHA256 = "4ad09c5a2e111966483264a45a9f674bb04a652e887a5fc2c1dfe03ce2f22f56"
COUNTS = IOS / "benchmark" / "typing" / "lexicons" / "ru-cc0-counts.tsv.gz"
MODEL = IOS / "HEXKeyboard" / "TypingModel" / "ru-swipe.hextm"
WORD = re.compile(r"[а-яё]{1,24}")
TOKEN = re.compile(r"[\w]+(?:[-'’][\w]+)*|[^\s\w]")
MAX_WORDS = 170_000
# Conversation is a much smaller source than news. Give recurring dialogue
# words a meaningful share of the total without amplifying singletons.
DIALOGUE_WEIGHT = 48
# Short replies are sparse in both published sources. Use a small, fixed set
# of synthetic phrases so common pairs survive the same budget as news pairs.
MESSAGE_WEIGHT = 200


def verify(source: Path, expected: str) -> None:
    digest = hashlib.sha256()
    with source.open("rb") as stream:
        for block in iter(lambda: stream.read(1 << 20), b""):
            digest.update(block)
    if digest.hexdigest() != expected:
        raise ValueError(f"unexpected SHA-256 for {source.name}")


def count(lines: Iterable[str]) -> tuple[Counter[str], Counter[bytes], set[str]]:
    words: Counter[str] = Counter()
    pairs: Counter[bytes] = Counter()
    lowercase: set[str] = set()
    for text in lines:
        previous = ""
        normalized = unicodedata.normalize("NFC", text).replace("\u0301", "")
        for raw in TOKEN.findall(normalized):
            token = raw.lower()
            # Do not join a pair across punctuation, numbers or another script.
            if not WORD.fullmatch(token):
                previous = ""
                continue
            words[token] += 1
            if token == raw:
                lowercase.add(token)
            if previous:
                pairs[f"{previous} {token}".encode()] += 1
            previous = token
    return words, pairs, lowercase


def news_lines(archive: Path) -> Iterator[str]:
    verify(archive, NEWS_SHA256)
    with tarfile.open(archive, "r|gz") as source:
        for entry in source:
            if entry.name != f"{NEWS}/{NEWS}-sentences.txt" or not entry.isfile():
                continue
            data = source.extractfile(entry)
            if data is None:
                break
            for line in data:
                yield line.decode("utf-8").split("\t", 1)[1]
            return
    raise ValueError("missing news sentences")


def dialogue_lines(archive: Path) -> Iterator[str]:
    verify(archive, CC0_SHA256)
    with bz2.open(archive, "rt", encoding="utf-8") as source:
        for line in source:
            _, language, text = line.rstrip("\n").split("\t", 2)
            if language != "rus":
                raise ValueError("expected a Russian CC0 export")
            # Repeated placeholder names in translation exercises are poor
            # predictors of the next word in a message.
            yield re.sub(r"\b(?:Том(?:а|у|ом|е)?|Мэри)\b", ".", text)


def save_dialogue(lines: Iterable[str], output: Path) -> None:
    words, pairs, _ = count(lines)
    with (
        output.open("wb") as stream,
        gzip.GzipFile(filename="", fileobj=stream, mode="wb", mtime=0) as compressed,
        io.TextIOWrapper(compressed, encoding="utf-8", newline="\n") as writer,
    ):
        for word, freq in sorted(words.items()):
            if freq >= 2:
                writer.write(f"{word}\t{freq}\n")
        for pair, freq in sorted(pairs.items()):
            if freq >= 2:
                writer.write(f"{pair.decode()}\t{freq}\n")


def add_dialogue(words: Counter[str], pairs: Counter[bytes], source: Path) -> None:
    with gzip.open(source, "rt", encoding="utf-8") as stream:
        for line in stream:
            entry, value = line.split("\t")
            terms = entry.split(" ")
            occurrences = int(value)
            if occurrences < 2 or len(terms) > 2 or not all(map(WORD.fullmatch, terms)):
                raise ValueError("expected a repeated word or word pair")
            frequency = occurrences * DIALOGUE_WEIGHT
            if len(terms) == 2:
                pairs[entry.encode()] += frequency
            else:
                words[entry] += frequency


def add_chat_words(words: Counter[str], source: Path) -> None:
    # A frequency floor for everyday message words that news rarely contains.
    seen: set[str] = set()
    for line in source.read_text(encoding="utf-8").splitlines():
        if not line or line.startswith("#"):
            continue
        floor, entries = line.split("\t")
        for word in entries.split():
            if not WORD.fullmatch(word) or word in seen or int(floor) <= 0:
                raise ValueError(f"invalid chat spelling {word!r}")
            seen.add(word)
            words[word] = max(words[word], int(floor))


def build(archive: Path, output: Path) -> None:
    words, pairs, lowercase = count(news_lines(archive))
    add_dialogue(words, pairs, COUNTS)
    add_chat_words(words, HERE / "ru-extra-words.tsv")
    messages = (HERE / "ru-chat-phrases.txt").read_text(encoding="utf-8").splitlines()
    chat_words, chat_pairs, _ = count(messages)
    for word, occurrences in chat_words.items():
        words[word] += MESSAGE_WEIGHT * occurrences
    for pair, occurrences in chat_pairs.items():
        pairs[pair] += MESSAGE_WEIGHT * occurrences
    total = sum(words.values())
    # Reserve space for inflected words by leaving out rare names and acronyms
    # that only occur capitalized in the news.
    candidates = (
        word for word, freq in words.items() if freq >= 10 or word in lowercase
    )
    ranked = sorted(candidates, key=lambda word: (-words[word], word))
    vocabulary = {word: words[word] for word in ranked[:MAX_WORDS]}
    # Only pass repeated pairs where both spellings survived the word budget.
    useful = {
        pair: freq
        for pair, freq in pairs.items()
        if freq >= 4 and all(part in vocabulary for part in pair.decode().split())
    }
    del pairs
    HXTM["write_model"]("ru", vocabulary, total, useful, output, min_pair=4)
    if output.stat().st_size > HXTM["MAX_BYTES"]:
        raise ValueError("Russian word list exceeds the keyboard budget")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("news", type=Path, help=f"local {NEWS}.tar.gz")
    parser.add_argument("--output", type=Path, default=MODEL)
    parser.add_argument(
        "--refresh-cc0", type=Path, help="recreate counts from the pinned CC0 snapshot"
    )
    args = parser.parse_args()
    if args.refresh_cc0:
        save_dialogue(dialogue_lines(args.refresh_cc0), COUNTS)
    build(args.news, args.output)


if __name__ == "__main__":
    main()
