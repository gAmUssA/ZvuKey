"""Render synthetic spelling checks to files on macOS, without playing audio."""

import argparse
import gzip
import json
import re
import tempfile
import wave
from collections.abc import Iterator
from dataclasses import asdict, dataclass, replace
from pathlib import Path

from synthesize import render

HERE = Path(__file__).resolve().parent


@dataclass(frozen=True)
class Prompt:
    group: str
    reference: str
    text: str
    voice: str = "Milena"
    rate: int = 0
    source: str = ""
    author: str = ""


def review_examples(line: str) -> Iterator[Prompt]:
    match line.split("|"):
        case ["paired", english, phonetic] if english and phonetic:
            yield Prompt("english", english, english, voice="Samantha")
            yield Prompt("stress", english, phonetic)
            yield Prompt("request", english, english)
        case [group, text] if group in ("control", "request") and text:
            yield Prompt(group, text, text)
        case _:
            raise ValueError("Invalid prompt in english-review.txt")


def varied_english() -> Iterator[Prompt]:
    corpus = HERE.parent / "typing/held-out/en.tsv.gz"
    seen: set[str] = set()
    with gzip.open(corpus, "rt", encoding="utf-8") as lines:
        for line in lines:
            source, author, text, *_ = line.split("\t")
            if source not in seen and re.fullmatch(
                r"[a-zA-Z']+( [a-zA-Z']+){3,8}", text
            ):
                yield Prompt("varied", text, text, source=source, author=author)
                seen.add(source)
                if len(seen) == 144:
                    return
    raise ValueError("Expected 144 distinct English prompts in the typing benchmark")


def prompts() -> Iterator[Prompt]:
    for filename, rates in [
        ("sentences.txt", (145, 166, 188)),
        ("alternate.txt", (179, 153, 170)),
    ]:
        lines = (HERE / filename).read_text(encoding="utf-8").splitlines()
        for index, line in enumerate(lines):
            if line.startswith("mixed|"):
                text = line.split("|")[1]
                yield Prompt("control", text, text, rate=rates[index % 3])

    cases = []
    for line in (HERE / "english-review.txt").read_text(encoding="utf-8").splitlines():
        cases.extend(review_examples(line))
    for line in (HERE / "sentences.txt").read_text(encoding="utf-8").splitlines():
        language, text = line.split("|", 1)
        if language in ("ru", "en"):
            group = "request" if language == "en" else "control"
            cases.append(Prompt(group, text, text))
    cases.extend(varied_english())
    for index, case in enumerate(cases):
        yield replace(case, rate=(155, 170, 185)[index % 3])


def generate(destination: Path) -> None:
    cases = list(prompts())
    destination.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination) as folder:
        work = Path(folder)
        for index, case in enumerate(cases):
            samples = render(work, case.text, case.voice, case.rate)
            with wave.open(str(work / f"review-{index:03}.wav"), "wb") as output:
                output.setparams((1, 2, 16000, 0, "NONE", ""))
                output.writeframes(samples)
        manifest = work / "review.json"
        manifest.write_text(
            json.dumps(list(map(asdict, cases)), ensure_ascii=False) + "\n",
            encoding="utf-8",
        )
        for clip in work.glob("*.wav"):
            clip.replace(destination / clip.name)
        manifest.replace(destination / manifest.name)
    print(f"Prepared {len(cases)} synthetic clips in {destination}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    generate(parser.parse_args().destination)
