import json
import sys
import wave
from pathlib import Path

import pytest

import lengths


def test_pause_and_whole_phrase_boundaries():
    one = bytes(2 * lengths.RATE)
    source = [(one, "One."), (one, "Two.")]
    frames, text = lengths.join(source, 400, 4)
    assert text == "One. Two. One."
    assert len(frames) == int(3.8 * len(one))
    frames, text = lengths.join(source, 5, 4)
    assert text == "One. Two. One. Two."
    assert len(frames) == 4 * len(one) + 3 * 160
    with pytest.raises(ValueError, match="within two seconds"):
        lengths.join([(one * 10, "Long.")], 5, 6)


def test_short_pcm_validation_and_trimming(tmp_path):
    path = tmp_path / "test.wav"

    def write(samples, channels=1, width=2, rate=lengths.RATE):
        with wave.open(str(path), "wb") as output:
            output.setparams((channels, width, rate, 0, "NONE", ""))
            output.writeframes(samples)

    for options in ({"channels": 2}, {"width": 1}, {"rate": 8000}):
        write(bytes(4000), **options)
        with pytest.raises(ValueError, match="mono"):
            lengths.read_clip(path)
    for size in (0, 2 * lengths.RATE * 16):
        write(bytes(size))
        with pytest.raises(ValueError, match="short"):
            lengths.read_clip(path)
    write(bytes(4000))
    with pytest.raises(ValueError, match="No speech"):
        lengths.read_clip(path)
    marker = b"\x01\x02"
    write(bytes(1200) + marker + bytes(1200))
    assert lengths.read_clip(path) == bytes(640) + marker + bytes(640)
    write(marker + bytes(60) + marker)
    assert lengths.read_clip(path) == marker + bytes(60) + marker
    path.write_bytes(path.read_bytes()[:-2])
    with pytest.raises(ValueError, match="Incomplete"):
        lengths.read_clip(path)


def test_prepare_rejects_other_references_and_preserves_existing_files(
    tmp_path, monkeypatch, capsys
):
    manifest = tmp_path / "cases.json"
    manifest.write_text("[]", encoding="utf-8")
    monkeypatch.setattr(sys, "argv", ["lengths.py", str(tmp_path)])
    with pytest.raises(SystemExit) as error:
        lengths.main()
    assert error.value.code == 2
    assert "without --alternate" in capsys.readouterr().err
    assert not (tmp_path / "lengths").exists()

    corpus = (
        Path(lengths.__file__).with_name("sentences.txt").read_text(encoding="utf-8")
    )
    cases = []
    for row in corpus.splitlines():
        group, *parts = row.split("|")
        cases.append({"group": group, "reference": " ".join(parts)})
    manifest.write_text(json.dumps(cases), encoding="utf-8")
    monkeypatch.setattr(lengths, "read_clip", lambda _: bytes(lengths.RATE * 2))
    lengths.main()
    directory = tmp_path / "lengths"
    assert json.loads(capsys.readouterr().out) == {
        "directory": str(directory),
        "clips": 12,
    }
    assert lengths.prepare(tmp_path) == directory
    assert len(list(directory.glob("*.wav"))) == 12
    for language in ("en", "ru"):
        data = json.loads(
            (directory / f"long-{language}.json").read_text(encoding="utf-8")
        )
        assert len(data) == 6
        assert data[-1]["group"] == f"{language}-dense-60"
        assert all(row["reference"] for row in data)
    first = directory / "ru-paused-6.wav"
    first.write_bytes(b"unchanged")
    with pytest.raises(ValueError, match="differ"):
        lengths.prepare(tmp_path)
    assert first.read_bytes() == b"unchanged"
