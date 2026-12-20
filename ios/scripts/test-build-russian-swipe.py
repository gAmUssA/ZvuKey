#!/usr/bin/env python3
"""Exercise the Russian swipe data pipeline offline with synthetic text and bundled counts."""

import gzip
import runpy
import struct
import unittest
from collections import Counter
from pathlib import Path
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
BUILD = runpy.run_path(str(HERE / "build-russian-swipe.py"))
LOAD = runpy.run_path(str(HERE / "build-modern-hextm.py"))["load_hxtm"]


class RussianSwipeTests(unittest.TestCase):
    def test_only_russian_words_and_immediate_neighbours(self) -> None:
        words, pairs, lowercase = BUILD["count"](
            [
                "Йо́га и е\u0308ж. Дом, мир… 123 нет WiFi здесь",
                "тут fooж днём кое-что там",
                "а" * 25,
            ]
        )
        self.assertEqual(set(words) - lowercase, {"йога", "дом"})
        self.assertEqual(
            words,
            Counter(
                ["йога", "и", "ёж", "дом", "мир", "нет", "здесь", "тут", "днём", "там"]
            ),
        )
        self.assertEqual(pairs, Counter([pair.encode() for pair in ("йога и", "и ёж")]))

    def test_unknown_sources_fail_before_parsing_or_extraction(self) -> None:
        with TemporaryDirectory() as tmp:
            source = Path(tmp) / "not-a-corpus"
            source.write_bytes(b"unverified")
            for reader in ("news_lines", "dialogue_lines"):
                with self.assertRaisesRegex(ValueError, "SHA-256"):
                    list(BUILD[reader](source))

    def test_repeated_dialogue_counts_are_stable_and_independent_of_order(self) -> None:
        lines = ["Доброе утро!", "доброе утро", "утро дома"]
        with TemporaryDirectory() as tmp:
            first = Path(tmp) / "first.gz"
            second = Path(tmp) / "second.gz"
            BUILD["save_dialogue"](lines, first)
            BUILD["save_dialogue"](reversed(lines), second)
            self.assertEqual(first.read_bytes(), second.read_bytes())
            words: Counter[str] = Counter()
            pairs: Counter[bytes] = Counter()
            BUILD["add_dialogue"](words, pairs, first)
            weight = BUILD["DIALOGUE_WEIGHT"]
            self.assertEqual(words, {"доброе": 2 * weight, "утро": 3 * weight})
            self.assertEqual(pairs, {"доброе утро".encode(): 2 * weight})

    def test_rejects_malformed_counts_and_duplicate_or_mixed_script_spellings(
        self,
    ) -> None:
        with TemporaryDirectory() as tmp:
            file = Path(tmp) / "words"
            for entry in ("раз\t1", "три слова тут\t2", "три a\t3"):
                file.write_bytes(gzip.compress(entry.encode(), mtime=0))
                with self.assertRaises(ValueError):
                    BUILD["add_dialogue"](Counter(), Counter(), file)
            for entry in ("30\tчат чат", "5\tчат chat", "-1\tчат"):
                file.write_text(entry, encoding="utf-8")
                with self.assertRaises(ValueError):
                    BUILD["add_chat_words"](Counter(), file)

    def test_shipped_counts_and_hxtm_budget_order_alphabet_and_pairs(self) -> None:
        BUILD["add_dialogue"](Counter(), Counter(), BUILD["COUNTS"])
        model = BUILD["MODEL"]
        self.assertLessEqual(model.stat().st_size, BUILD["HXTM"]["MAX_BYTES"])
        language, words, vocab, pairs = LOAD(model)
        self.assertEqual(language, "ru")
        self.assertEqual(len(words), BUILD["MAX_WORDS"])
        self.assertEqual(words, sorted(set(words)))
        self.assertTrue(all(map(BUILD["WORD"].fullmatch, words)))
        chat: Counter[str] = Counter()
        BUILD["add_chat_words"](chat, HERE / "ru-extra-words.tsv")
        self.assertTrue(chat.keys() <= vocab.keys())
        for phrase in ("доброе утро", "как дела", "спокойной ночи", "днём рождения"):
            self.assertIsNotNone(pairs.get(tuple(phrase.split())), phrase)
        header = model.read_bytes()[: 28 + 8 * 33]
        chars = {
            code: (chr(char), base)
            for char, code, base, _ in struct.iter_unpack("<IBBH", header[28:])
        }
        bases = {letter: chars[base][0] for letter, base in chars.values()}
        self.assertEqual(set(bases), set("абвгдеёжзийклмнопрстуфхцчшщъыьэюя"))
        self.assertEqual(
            {k: v for k, v in bases.items() if k != v}, {"ё": "е", "ъ": "ь"}
        )


if __name__ == "__main__":
    unittest.main()
