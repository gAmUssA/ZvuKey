"""Join the synthetic clips from synthesize.py into a local, repeatable memory test."""

import argparse
import json
import tempfile
import wave
from pathlib import Path

RATE = 16_000
LENGTHS = {"paused": (6, 20, 60, 120), "dense": (20, 60)}


def read_clip(path: Path) -> bytes:
    with wave.open(str(path), "rb") as source:
        count = source.getnframes()
        if (
            source.getnchannels() != 1
            or source.getsampwidth() != 2
            or source.getframerate() != RATE
            or not 0 < count <= 15 * RATE
        ):
            raise ValueError(f"Expected a short mono 16 kHz PCM16 clip at {path}")
        frames = source.readframes(count)
    if len(frames) != count * 2:
        raise ValueError(f"Incomplete WAV at {path}")
    samples = memoryview(frames).cast("h")
    first = next((i for i, x in enumerate(samples) if abs(x) > 512), None)
    if first is None:
        raise ValueError(f"No speech in {path}")
    last = count - next(i for i, x in enumerate(reversed(samples)) if abs(x) > 512)
    margin = RATE // 50
    return frames[2 * max(0, first - margin) : 2 * (last + margin)]


def join(
    clips: list[tuple[bytes, str]], pause_ms: int, seconds: int
) -> tuple[bytes, str]:
    gap = bytes(2 * RATE * pause_ms // 1000)
    target = 2 * RATE * seconds
    recording = bytearray()
    words: list[str] = []
    while len(recording) < target:
        frames, phrase = clips[len(words) % len(clips)]
        if recording:
            remaining = target - len(recording)
            if len(gap) + len(frames) > 2 * remaining:
                break
            recording.extend(gap)
        recording.extend(frames)
        words.append(phrase)
    if abs(len(recording) - target) >= 4 * RATE:
        raise ValueError(f"Could not get within two seconds of {seconds} s")
    return bytes(recording), " ".join(words)


def prepare(source: Path) -> Path:
    corpus = Path(__file__).with_name("sentences.txt").read_text(encoding="utf-8")
    expected = [
        {"group": group, "reference": " ".join(parts)}
        for group, *parts in (line.split("|") for line in corpus.splitlines())
    ]
    if json.loads((source / "cases.json").read_text(encoding="utf-8")) != expected:
        raise ValueError("Run synthesize.py without --alternate first")

    destination = source / "lengths"
    with tempfile.TemporaryDirectory(dir=source) as directory:
        work = Path(directory) / "lengths"
        work.mkdir()
        for language in ("ru", "en"):
            clips = [
                (read_clip(source / f"u{index:02}.wav"), case["reference"])
                for index, case in enumerate(expected)
                if case["group"] == language
            ]
            cases = []
            for kind, targets in LENGTHS.items():
                for target in targets:
                    group = f"{language}-{kind}-{target}"
                    frames, text = join(clips, 400 if kind == "paused" else 5, target)
                    with wave.open(str(work / f"{group}.wav"), "wb") as output:
                        output.setparams((1, 2, RATE, 0, "NONE", ""))
                        output.writeframes(frames)
                    cases.append({"group": group, "reference": text})
            manifest = json.dumps(cases, ensure_ascii=False, indent=2)
            (work / f"long-{language}.json").write_text(
                manifest + "\n", encoding="utf-8"
            )
        if destination.exists():
            for path in work.iterdir():
                if (destination / path.name).read_bytes() != path.read_bytes():
                    raise ValueError(
                        f"Fixtures differ in {destination}. Use a fresh directory."
                    )
        else:
            work.rename(destination)
    return destination


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("clips", type=Path)
    try:
        directory = prepare(parser.parse_args().clips)
    except (EOFError, OSError, ValueError, wave.Error) as error:
        parser.error(str(error))
    print(json.dumps({"directory": str(directory), "clips": 12}))


if __name__ == "__main__":
    main()
