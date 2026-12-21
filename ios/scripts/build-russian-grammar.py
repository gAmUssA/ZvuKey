# /// script
# requires-python = "==3.12.*"
# dependencies = [
#     "numpy==2.2.6",
#     "onnx==1.24.0",
#     "onnx-ir==1.2.0",
#     "onnxruntime==1.32.0",
#     "pymorphy3==2.0.6",
#     "pymorphy3-dicts-ru==2.4.417150.4580142",
# ]
# ///
"""Build the optional Russian grammar download. Never used to generate a normal app build."""

import argparse
import hashlib
import shutil
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from russian_graph import convert
from russian_lexicon import write_indexes

IOS = Path(__file__).resolve().parents[1]
REVISION = "724f9637a83456bfcbf5c5b4064fe4c782c2aa06"
PINS = (
    ("76e16a5f981344b704d713ded09a65303faebb237955cd97f23ad8a240e2cd6d", "model.onnx"),
    ("e1ca10278147719e64ca54a0b830a5e13a457f031a6e2029408b1e0e856b7612", "config.json"),
    ("a04ff4ab9f216e558457245c0e16d360716d9fc763124405674ef2c51b4b0a50", "tokenizer.json"),
    ("ab94f92d0fa8b1c1d3c2644a38437f2638348f6345ccc80ab1505d9b8cd40b7d", "verb-form-vocab.txt"),
    ("435dc9b2f3659e3d88a5ed6f5396751bd7a6efcb23a7eacbe630f1395f5f5803", "gector-guards.json"),
    ("cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30", "LICENSE"),
    ("ccec9d4bc292d0074261889812cec5b7963edf499b57828f26109f100b67d271", "NOTICE"),
)
FILES = ("model.ort", "pieces.dat", "verbs.dat", "morphology.dat", "edits.json", "NOTICE.txt")
ARCHIVE = "ZvuKey-Russian-v1.zip"


def sha256(path: Path) -> str:
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def acquire(directory: Path) -> None:
    directory.mkdir(parents=True, exist_ok=True)
    for digest, name in PINS:
        file = directory / name
        if not file.exists():
            url = f"https://huggingface.co/proofbird/gector-bert-ru/resolve/{REVISION}/{name}"
            with TemporaryDirectory(dir=directory) as scratch:
                partial = Path(scratch) / name
                subprocess.run(
                    [
                        "curl",
                        "-fsSL",
                        "--proto",
                        "=https",
                        "--proto-redir",
                        "=https",
                        "--retry",
                        "2",
                        "--max-time",
                        "900",
                        "-o",
                        str(partial),
                        url,
                    ],
                    check=True,
                )
                if sha256(partial) != digest:
                    raise ValueError(f"Unexpected download checksum for {name}")
                partial.replace(file)
        elif sha256(file) != digest:
            raise ValueError(f"Unexpected cached checksum for {name}")


def notices(source: Path) -> str:
    return f"""ZvuKey Russian grammar pack v1

model.ort, pieces.dat and edits.json
Proofbird Russian GECToR, Apache License 2.0
https://huggingface.co/proofbird/gector-bert-ru/tree/{REVISION}

ZvuKey quantized the word embeddings to 4 bits and the transformer to 8 bits,
converted the model to ORT format, indexed WordPiece tokens and extracted the
edit labels and known wrong edits. This is a modified model. ZvuKey supplies
its own on-device adapter, word-form checks and review interface.

verbs.dat and morphology.dat
OpenCorpora 0.92 revision 417150, https://opencorpora.org
Creative Commons Attribution-ShareAlike 3.0 Unported
https://creativecommons.org/licenses/by-sa/3.0/
These two data files remain under CC BY-SA 3.0. ZvuKey indexed the pairs
from Proofbird's verb-form-vocab.txt and extracted selected word analyses
and accusative forms with pymorphy3 and pymorphy3-dicts-ru.
https://pypi.org/project/pymorphy3-dicts-ru/2.4.417150.4580142/

Vocabulary selection also uses the words in ZvuKey's Russian swipe dictionary.
Leipzig Corpora Collection, Leipzig University and the Saxon Academy of Sciences
and Humanities in Leipzig. D. Goldhahn, T. Eckart and U. Quasthoff, Building Large
Monolingual Dictionaries at the Leipzig Corpora Collection, LREC 2012.
https://downloads.wortschatz-leipzig.de/corpora/rus_news_2023_1M.tar.gz
CC BY 4.0, https://creativecommons.org/licenses/by/4.0/
Additional normalized vocabulary from Tatoeba contributors, Russian CC0 export.
https://downloads.tatoeba.org/exports/per_language/rus/
https://creativecommons.org/publicdomain/zero/1.0/

Upstream notice

{(source / "NOTICE").read_text(encoding="utf-8")}

{(source / "LICENSE").read_text(encoding="utf-8")}"""


def package(folder: Path, release: Path) -> None:
    release.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(folder / "NOTICE.txt", release / "NOTICE.txt")
    archive = release / ARCHIVE
    with ZipFile(archive, "w", allowZip64=False) as packed:
        for name in FILES:
            info = ZipInfo(name)
            info.compress_type = ZIP_DEFLATED
            info.external_attr = 0o100644 << 16
            with (folder / name).open("rb") as original, packed.open(info, "w") as target:
                shutil.copyfileobj(original, target)
    files = [archive, release / "NOTICE.txt"]
    (release / "SHA256SUMS").write_text(
        "".join(f"{sha256(file)}  {file.name}\n" for file in files), encoding="utf-8"
    )
    for file in [archive, *(folder / name for name in FILES)]:
        print(file.name, file.stat().st_size, sha256(file))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=IOS / "build/ru-grammar/source")
    parser.add_argument("--output", type=Path, default=IOS / "build/ru-grammar/release")
    args = parser.parse_args()
    acquire(args.source)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=args.output.parent) as directory:
        work = Path(directory)
        folder = work / "data"
        folder.mkdir()
        convert(args.source, work, folder)
        write_indexes(IOS, args.source, folder)
        (folder / "NOTICE.txt").write_text(notices(args.source), encoding="utf-8")
        package(folder, args.output)


if __name__ == "__main__":
    main()
