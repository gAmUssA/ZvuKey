"""Stage the optional compact Ultra project from local, pinned inputs."""
import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

HERE = Path(__file__).resolve().parent
IOS = HERE.parents[1]
PIN = "84f3724aa6fd7b53cb90360270acdf0276665fb4"
ARCHIVE = "f2199308c829b36e32779ef8d5ff53ead143d702db99f00f8ba2689809bda815"


def verify(path, expected):
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    if digest.hexdigest() != expected:
        raise ValueError(f"SHA-256 mismatch for {path.name}")


def encoder(archive, dest):
    verify(archive, ARCHIVE)
    with zipfile.ZipFile(archive) as package:
        for line in (HERE / "MODEL.sha256").read_text().splitlines():
            expected, name = line.split()
            target = dest / name
            target.parent.mkdir(parents=True, exist_ok=True)
            with package.open("CompactUltra-Encoder/" + name) as src, target.open("xb") as out:
                shutil.copyfileobj(src, out)
            verify(target, expected)


def dependency(source, dest):
    # Work from Git objects so uncommitted changes never enter the package.
    with tempfile.TemporaryDirectory() as tmp:
        def git(*args):
            subprocess.run(["git", *args], cwd=tmp, check=True)

        git("clone", "--quiet", "--no-checkout", "--no-hardlinks", str(source.resolve(strict=True)), ".")
        git("checkout", "--quiet", "--detach", PIN)
        for patch in ("01-window.patch", "02-buffers.patch"):
            git("apply", "--check", str(HERE / patch))
            git("apply", str(HERE / patch))
        for name in ("FluidAudio", "FastClusterWrapper", "MachTaskSelfWrapper"):
            shutil.copytree(Path(tmp, "Sources", name), dest / "Sources" / name)
        shutil.copyfile(Path(tmp, "LICENSE"), dest / "LICENSE")
        shutil.copyfile(HERE / "Package.swift", dest / "Package.swift")


def specs():
    # Keep paths relative to ios, including the personal signing overlays.
    spec = (IOS / "project.yml").read_text()
    start = spec.index("  FluidAudio:\n    url: https://github.com/FluidInference/FluidAudio.git")
    end = spec.index("\nsettings:", start)
    spec = spec[:start] + "  FluidAudio:\n    path: build/compact-ultra/FluidAudio" + spec[end:]
    keyboard = spec.index("  HEXKeyboard:\n    type: app-extension")
    pos = spec.index("      - path: HEXKeyboard\n", keyboard)
    spec = (spec[:pos] + "      - path: build/compact-ultra/Folded.mlpackage\n"
            "        buildPhase: sources\n" + spec[pos:])
    yield "project", spec
    for name, base in (("personal", "project"), ("personal-group", "personal")):
        text = (IOS / (name + ".yml")).read_text()
        include = f"include: [{base}.yml]"
        if text.count(include) != 1:
            raise ValueError(f"Check the include in {name}.yml")
        yield name, text.replace(include, f"include: [compact-{base}.yml]")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fluid", type=Path, required=True)
    parser.add_argument("--encoder", type=Path, required=True)
    args = parser.parse_args()
    output = IOS / "build/compact-ultra"
    if output.exists():
        parser.error("Already staged. Move ios/build/compact-ultra aside before replacing it.")
    output.parent.mkdir(exist_ok=True)
    projects = list(specs())
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        stage = Path(tmp) / "inputs"
        encoder(args.encoder, stage)
        dependency(args.fluid, stage / "FluidAudio")
        stage.rename(output)
    for name, text in projects:
        (IOS / f"compact-{name}.yml").write_text(text)
    print("Staged. Generate with scripts/personal-project.py --compact-ultra")


if __name__ == "__main__":
    main()
