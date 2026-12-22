"""Build compact Russian form and spelling indexes for Quick Fix."""

import hashlib
import itertools
import json
import re
import struct
from pathlib import Path

from pymorphy3 import MorphAnalyzer

PRIVATE = {"Name", "Surn", "Patr", "Geox", "Orgn", "Abbr", "Trad"}
SWIPE_SHA = "8a4192f019609fe1aa110b32b33a5226b45df00dca6fd6d4c0ab89ad6895b189"


def swipe_words(ios: Path) -> set[str]:
    raw = (ios / "HEXKeyboard/TypingModel/ru-swipe.hextm").read_bytes()
    if hashlib.sha256(raw).hexdigest() != SWIPE_SHA:
        raise ValueError("Check the vocabulary and attribution before changing the Russian dictionary")
    _, count, _, length, letters = struct.unpack_from("<5I", raw, 4)
    alphabet = {}
    for idx in range(letters):
        scalar, code = struct.unpack_from("<IB", raw, 28 + 8 * idx)
        alphabet[code] = chr(scalar)
    offsets = struct.unpack_from(f"<{count + 1}I", raw, 28 + 8 * letters)
    blob = raw[-length:]
    return {"".join(alphabet[c] for c in blob[start:end]) for start, end in itertools.pairwise(offsets)}


def table(path: Path, values: dict) -> None:
    """Each entry is key NUL value. Offsets are relative to the first string."""
    body = bytearray()
    positions = [0]
    for key, value in sorted(values.items()):
        if not key or "\0" in key:
            raise ValueError("Invalid dictionary key")
        body.extend(key.encode() + b"\0" + str(value).encode())
        positions.append(len(body))
    with path.open("wb") as stream:
        stream.write(struct.pack(f"<I{len(positions)}I", len(values), *positions))
        stream.write(body)


def classify(parses) -> tuple[str, str]:
    # Keep separate analyses when spelling alone cannot disambiguate two forms.
    facts = set()
    targets = []
    noun_is_accusative = False
    for parse in parses:
        tag = parse.tag
        if not parse.is_known or tag.grammemes & PRIVATE:
            continue
        category = tag.POS
        if category == "VERB":
            category = f"{tag.tense}-{tag.mood}"
            if tag.transitivity == "tran":
                facts.add("transitive")
        elif category == "NOUN":
            category = f"noun-{tag.number}"
            noun_is_accusative |= tag.case == "accs"
        elif category in {"ADVB", "PRCL", "INTJ", "PRED"}:
            facts.add("fixed")
            continue
        elif category not in {"ADJF", "ADJS", "PRTF", "PRTS", "INFN"}:
            continue
        lemma = parse.normal_form.replace("ё", "е")
        facts.add(f"{category}:{lemma}")
        if {"nomn", "femn", "sing"} <= tag.grammemes:
            if tag.POS == "ADJF":
                targets.append(("adjective", parse.inflect({"accs", "sing", "femn"})))
            elif tag.POS == "NOUN" and tag.animacy == "inan":
                targets.append(("noun", parse.inflect({"accs", "sing"})))
    target = ""
    if not noun_is_accusative and len(targets) == 1 and targets[0][1] is not None:
        kind, form = targets[0]
        target = form.word
        facts.add(f"{kind}={target}")
    return "|".join(sorted(facts)), target


def morphology(words: set[str]) -> dict[str, str]:
    analyzer = MorphAnalyzer()
    if str(analyzer.dictionary.meta["source_revision"]) != "417150":
        raise ValueError("Unexpected OpenCorpora revision")
    result = {}
    pending = set(words)
    while pending:
        word = pending.pop()
        if word in result or not analyzer.word_is_known(word):
            continue
        facts, target = classify(analyzer.parse(word))
        # A key with no eligible analyses protects a known name or other excluded word.
        result[word] = facts or "-"
        if target:
            pending.add(target)
    return result


def write_indexes(ios: Path, source: Path, output: Path) -> None:
    vocab = json.loads((source / "tokenizer.json").read_bytes())["model"]["vocab"]
    if [vocab[key] for key in ("[UNK]", "[CLS]", "[SEP]")] != [100, 101, 102]:
        raise ValueError("Unexpected BERT special tokens")
    table(output / "pieces.dat", vocab)
    words = swipe_words(ios)
    words.update(w.lower() for w in vocab if re.fullmatch("[А-Яа-яЁё]+", w))
    verbs = {}
    for line in (source / "verb-form-vocab.txt").read_text(encoding="utf-8").splitlines():
        pair, tag = line.strip().split(":")
        name, form = pair.split("_")
        verbs[f"{name}_{tag}"] = form
        words.update((name, form))
    table(output / "verbs.dat", verbs)
    table(output / "morphology.dat", morphology(words))

    labels = json.loads((source / "config.json").read_bytes())["id2label"]
    if len(labels) != 842 or labels["0"] != "$KEEP":
        raise ValueError("Unexpected edit vocabulary")
    guards = json.loads((source / "gector-guards.json").read_bytes())["guards"]
    blocked = next(g["entries"] for g in guards if g["type"] == "known_wrong_edits")
    edits = {"labels": [labels[str(i)] for i in range(len(labels))], "blocked": blocked}
    (output / "edits.json").write_text(json.dumps(edits, ensure_ascii=False), encoding="utf-8")
