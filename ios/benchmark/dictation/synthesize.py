"""Make synthetic comparison clips with the local macOS voices. Never play audio."""

import argparse
import json
import subprocess
import tempfile
import wave
from pathlib import Path


def render(work: Path, phrase: str, voice: str, rate: int) -> bytes:
    source, target = work / "clip.aiff", work / "clip.wav"
    subprocess.run(
        ["say", "-v", voice, "-r", str(rate), "-o", source, phrase], check=True
    )
    subprocess.run(
        ["afconvert", "-f", "WAVE", "-d", "LEI16@16000", "-c", "1", source, target],
        check=True,
    )
    with wave.open(str(target), "rb") as audio:
        samples = audio.readframes(audio.getnframes())
    source.unlink()
    target.unlink()
    if len(samples) < 3200:
        raise ValueError(f"Check that the {voice} voice is installed")
    return samples


def trim(samples: bytes) -> bytes:
    # Keep 30 ms on each side of a synthetic speaker change.
    data = memoryview(samples).cast("h")
    first = next(i for i, sample in enumerate(data) if abs(sample) > 160)
    last = next(i for i, sample in enumerate(reversed(data)) if abs(sample) > 160)
    return samples[max(0, first - 480) * 2 : (len(data) - last + 480) * 2]


def generate(destination: Path, alternate: bool = False) -> None:
    lines = (
        Path(__file__)
        .with_name("sentences.txt")
        .read_text(encoding="utf-8")
        .splitlines()
    )
    if alternate:
        lines = (
            lines[:24]
            + Path(__file__)
            .with_name("alternate.txt")
            .read_text(encoding="utf-8")
            .splitlines()
        )
    rates = (179, 153, 170) if alternate else (145, 166, 188)
    english = "Daniel" if alternate else "Samantha"
    destination.mkdir(parents=True, exist_ok=True)
    cases = []
    with tempfile.TemporaryDirectory() as temporary:
        for index, line in enumerate(lines):
            group, *parts = line.split("|")
            languages = group.split("-")
            rate = rates[index % 3]
            frames = []
            for i, text in enumerate(parts):
                voice = english if languages[i % len(languages)] == "en" else "Milena"
                audio = render(Path(temporary), text, voice, rate)
                frames.append(trim(audio) if len(parts) > 1 else audio)
            with wave.open(str(destination / f"u{index:02}.wav"), "wb") as output:
                output.setparams((1, 2, 16000, 0, "NONE", ""))
                output.writeframes(b"".join(frames))
            cases.append({"group": group, "reference": " ".join(parts)})
    metadata = json.dumps(cases, ensure_ascii=False, indent=2)
    (destination / "cases.json").write_text(metadata + "\n", encoding="utf-8")
    print(f"Prepared {len(cases)} synthetic clips in {destination}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    parser.add_argument(
        "--alternate",
        action="store_true",
        help="Use Daniel and paired language switches",
    )
    options = parser.parse_args()
    generate(options.destination, options.alternate)
