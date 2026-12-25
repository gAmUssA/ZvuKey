"""Stage the optional compact Ultra project from local, pinned inputs."""

import argparse
import hashlib
import json
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
IOS = HERE.parents[1]
PIN = "84f3724aa6fd7b53cb90360270acdf0276665fb4"
PACKAGE_SHA256 = "3cd63670a662b5437f7284dea58a677b02b02d0029ef35df0a994539b6f99dc7"
OUTPUT = IOS / "build/compact-ultra"
NOTICE = "CompactUltra-v1.txt"


def fingerprint(folder):
    digest = hashlib.sha256()
    for path in sorted(folder.rglob("*")):
        if path.is_symlink():
            raise ValueError("Unexpected symlink in staged package")
        if path.is_file():
            digest.update(path.relative_to(folder).as_posix().encode())
            digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def dependency(source, dest):
    # Work from Git objects so uncommitted changes never enter the package.
    with tempfile.TemporaryDirectory() as tmp:

        def git(*args):
            subprocess.run(["git", *args], cwd=tmp, check=True)

        git(
            "clone",
            "--quiet",
            "--no-checkout",
            "--no-hardlinks",
            str(source.resolve(strict=True)),
            ".",
        )
        git("checkout", "--quiet", "--detach", PIN)
        for patch in ("01-window.patch", "02-buffers.patch"):
            git("apply", "--check", str(HERE / patch))
            git("apply", str(HERE / patch))
        for name in ("FluidAudio", "FastClusterWrapper", "MachTaskSelfWrapper"):
            shutil.copytree(Path(tmp, "Sources", name), dest / "Sources" / name)
        shutil.copyfile(Path(tmp, "LICENSE"), dest / "LICENSE")
        shutil.copyfile(HERE / "Package.swift", dest / "Package.swift")


def trial_project(spec: str) -> str:
    block = re.compile(r"^  FluidAudio:\n(?:    .*\n)+", re.MULTILINE)
    matches = block.findall(spec)
    if len(matches) != 1 or [
        line for line in matches[0].splitlines() if not line.strip().startswith("#")
    ] != [
        "  FluidAudio:",
        "    url: https://github.com/FluidInference/FluidAudio.git",
        "    exactVersion: 0.18.5",
        "    traits: []",
    ]:
        raise ValueError(
            "Check the FluidAudio source, version and traits before staging the trial."
        )
    spec = block.sub("  FluidAudio:\n    path: build/compact-ultra/FluidAudio\n", spec)
    base = "\nsettings:\n  base:\n"
    if spec.count(base) != 1:
        raise ValueError("Check the project build settings before staging the trial.")
    spec = spec.replace(base, base + "    SWIFT_TREAT_WARNINGS_AS_ERRORS: YES\n")
    for target in ("HEXMobile", "HEXKeyboard"):
        pattern = re.compile(
            rf"^  {target}:\n    type: .*\n(?:    .*\n|\n)*", re.MULTILINE
        )
        matches = pattern.findall(spec)
        anchor = "      - HEXShared\n"
        if len(matches) != 1 or matches[0].count(anchor) != 1 or NOTICE in matches[0]:
            raise ValueError(
                f"Check the source list for {target} before staging the trial."
            )
        entry = f"      - path: benchmark/compact-ultra/{NOTICE}\n        buildPhase: resources\n"
        spec = spec.replace(matches[0], matches[0].replace(anchor, entry + anchor))
    return spec


def specs():
    # Keep paths relative to ios, including the personal signing overlays.
    yield "project", trial_project((IOS / "project.yml").read_text())
    for name, base in (("personal", "project"), ("personal-group", "personal")):
        text = (IOS / (name + ".yml")).read_text()
        include = f"include: [{base}.yml]"
        if text.count(include) != 1:
            raise ValueError(f"Check the include in {name}.yml")
        yield name, text.replace(include, f"include: [compact-{base}.yml]")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument(
        "--fluid", type=Path, help="Local FluidAudio Git checkout with v0.18.5"
    )
    mode.add_argument(
        "--check",
        action="store_true",
        help="Verify the staged sources and project specs",
    )
    args = parser.parse_args()
    projects = [(IOS / f"compact-{name}.yml", text) for name, text in specs()]
    if not (HERE / NOTICE).is_file():
        parser.error("Missing Compact Ultra attribution")
    package = OUTPUT / "FluidAudio"
    if args.check:
        if not package.is_dir() or fingerprint(package) != PACKAGE_SHA256:
            parser.error("Missing or changed patched FluidAudio. Restage with --fluid.")
        for path, expected in projects:
            if not path.is_file() or path.read_text() != expected:
                parser.error(f"Missing or stale {path.name}. Restage with --fluid.")
    else:
        OUTPUT.parent.mkdir(exist_ok=True)
        with tempfile.TemporaryDirectory(dir=OUTPUT.parent) as tmp:
            stage = Path(tmp, "inputs")
            dependency(args.fluid, stage / "FluidAudio")
            if fingerprint(stage / "FluidAudio") != PACKAGE_SHA256:
                parser.error("Unexpected Compact Ultra source digest")
            if OUTPUT.exists():
                if not package.is_dir() or fingerprint(package) != PACKAGE_SHA256:
                    parser.error(
                        "Move the previous ios/build/compact-ultra aside before replacing it."
                    )
            else:
                stage.rename(OUTPUT)
        for path, text in projects:
            path.write_text(text)
    print(json.dumps({"fluidAudio": PIN, "verified": True, "bundlesEncoder": False}))


if __name__ == "__main__":
    main()
