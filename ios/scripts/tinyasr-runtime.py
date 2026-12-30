"""Build TinyASR's pinned C API for XcodeGen with Python 3.12+ and no global Rust install."""

import hashlib
import os
import platform
import shutil
import subprocess
import tarfile
import tomllib
from html.parser import HTMLParser
from pathlib import Path
from tempfile import TemporaryDirectory

IOS = Path(__file__).resolve().parents[1]
PROJECT = IOS / "TinyASR"
CACHE = IOS / "build" / "tinyasr-runtime"
METADATA = tomllib.loads((PROJECT / "Cargo.toml").read_text())["package"]["metadata"]
ASR = METADATA["tinyasr"]
RUST = METADATA["rust"]
INPUTS = (
    "Cargo.toml",
    "Cargo.lock",
    "src/lib.rs",
    "file-backed.patch",
    "bridge.rs",
    "module.modulemap",
    "ZvuKey.h",
    "NOTICE",
)
OUTPUTS = (
    "iphoneos/libzktiny.a",
    "iphonesimulator/libzktiny.a",
    "include/tinyasr.h",
    "include/module.modulemap",
    "include/ZvuKey.h",
    "TinyASRNotices.txt",
)


def checksum(path: Path) -> bytes:
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").digest()


def fingerprint(root: Path, names: tuple[str, ...]) -> str:
    digest = hashlib.sha256()
    for name in sorted(names):
        path = root / name
        if not path.is_file() or path.is_symlink():
            raise ValueError(f"Expected regular TinyASR input {name}")
        digest.update(name.encode() + b"\0" + checksum(path))
    return digest.hexdigest()


def verify_source(root: Path) -> None:
    files = []
    for path in root.rglob("*"):
        if path.is_symlink():
            raise ValueError("Unexpected TinyASR symlink")
        if path.is_file():
            files.append(path.relative_to(root).as_posix())
    if fingerprint(root, tuple(files)) != ASR["sha256"]:
        raise ValueError("TinyASR source checksum mismatch")
    crate = tomllib.loads((root / "Cargo.toml").read_text())
    if crate["package"]["version"] != ASR["version"] or crate["dependencies"]:
        raise ValueError("Review the TinyASR version and dependencies before building")


def source(work: Path) -> Path:
    original = CACHE / ASR["revision"]
    if not original.exists():
        checkout = work / "checkout"
        subprocess.run(["git", "init", "-q", checkout], check=True)

        def git(*args: str) -> None:
            subprocess.run(
                ["git", "-c", "protocol.version=2", *args],
                cwd=checkout,
                check=True,
                timeout=180,
                env={**os.environ, "GIT_TERMINAL_PROMPT": "0"},
            )

        # Only the source is needed. The rest of the remote tree includes large language packs.
        git("remote", "add", "origin", ASR["repository"])
        git(
            "fetch",
            "--filter=blob:none",
            "--depth=1",
            "--no-tags",
            "origin",
            ASR["revision"],
        )
        git(
            "restore",
            f"--source={ASR['revision']}",
            "--worktree",
            "--",
            "src",
            "include",
            "Cargo.toml",
            "LICENSE",
        )
        shutil.rmtree(checkout / ".git")
        verify_source(checkout)
        checkout.rename(original)
    verify_source(original)
    adapted = work / "source"
    shutil.copytree(original, adapted)
    subprocess.run(["git", "init", "-q", adapted], check=True)
    subprocess.run(
        [
            "git",
            "apply",
            "--unidiff-zero",
            "--whitespace=error",
            PROJECT / "file-backed.patch",
        ],
        cwd=adapted,
        check=True,
    )
    (adapted / "src/ffi").mkdir()
    shutil.copyfile(PROJECT / "bridge.rs", adapted / "src/ffi/zvukey.rs")
    return adapted


def component(work: Path, name: str, target: str) -> Path:
    stem = f"{name}-{RUST['version']}-{target}"
    archive = CACHE / f"{stem}.tar.xz"
    expected = RUST[f"{name}-{target}"]
    if not archive.exists():
        download = work / archive.name
        url = f"https://static.rust-lang.org/dist/{RUST['date']}/{archive.name}"
        subprocess.run(
            [
                "curl",
                "-fsSL",
                "--retry",
                "2",
                "--proto",
                "=https",
                "--max-time",
                "240",
                "-o",
                download,
                url,
            ],
            check=True,
        )
        if checksum(download).hex() != expected:
            raise ValueError(f"Checksum mismatch for {stem}")
        download.replace(archive)
    if checksum(archive).hex() != expected:
        raise ValueError(f"Remove the damaged build cache file {archive}")
    # Read only the compiler and the target libraries. Never run the archive's installer.
    folder = name if name == "rustc" else f"{name}-{target}"
    with tarfile.open(archive, "r:xz") as bundle:
        files = (
            member for member in bundle if member.name.startswith(f"{stem}/{folder}/")
        )
        bundle.extractall(work, members=files, filter="data")
    return work / stem / folder


class NoticeText(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.parts: list[str] = []

    def handle_data(self, data: str) -> None:
        self.parts.append(data)


def notices(runtime: Path, compiler: Path) -> str:
    parser = NoticeText()
    parser.feed((compiler / "share/doc/rust/COPYRIGHT-library.html").read_text())
    parser.close()
    rust = "\n".join(
        line.rstrip() for line in "".join(parser.parts).splitlines() if line.strip()
    )
    return (
        "\n\n".join(
            ((PROJECT / "NOTICE").read_text(), (runtime / "LICENSE").read_text(), rust)
        )
        + "\n"
    )


def build(runtime: Path, compiler: Path, work: Path, sdk: str, target: str) -> None:
    std = component(work, "rust-std", target)
    shutil.copytree(std / "lib", compiler / "lib", dirs_exist_ok=True)
    output = work / sdk
    output.mkdir()
    env = {
        **os.environ,
        "IPHONEOS_DEPLOYMENT_TARGET": "18.0",
        "SDKROOT": subprocess.check_output(
            ["xcrun", "--sdk", sdk, "--show-sdk-path"], text=True
        ).strip(),
    }
    rustc = [
        str(compiler / "bin/rustc"),
        "--edition=2024",
        "--target",
        target,
        "-Dwarnings",
        "-Copt-level=3",
        "-Ccodegen-units=1",
        "-Cpanic=abort",
        f"--remap-path-prefix={work}=.",
        f"--remap-path-prefix={PROJECT}=TinyASR",
    ]
    panels = output / "libzvukey_panels.rlib"
    subprocess.run(
        [
            *rustc,
            "--crate-name=zvukey_panels",
            "--crate-type=rlib",
            PROJECT / "src/lib.rs",
            "-o",
            panels,
        ],
        env=env,
        check=True,
    )
    subprocess.run(
        [
            *rustc,
            "--crate-name=tinyasr",
            "--crate-type=staticlib",
            "--cfg",
            'feature="std"',
            "--cfg",
            'feature="c-api"',
            "--extern",
            f"zvukey_panels={panels}",
            runtime / "src/lib.rs",
            "-o",
            output / "libzktiny.a",
        ],
        env=env,
        check=True,
    )


def prepare() -> None:
    host = {"arm64": "aarch64", "x86_64": "x86_64"}[platform.machine()]
    simulator = "aarch64-apple-ios-sim" if host == "aarch64" else "x86_64-apple-ios"
    build_id = "-".join(
        [
            host,
            checksum(Path(__file__)).hex(),
            fingerprint(PROJECT, INPUTS),
            subprocess.check_output(
                ["xcrun", "--sdk", "iphoneos", "--show-sdk-build-version"], text=True
            ).strip(),
        ]
    )
    CACHE.mkdir(parents=True, exist_ok=True)
    stamp = CACHE / "build-id"
    if (
        stamp.is_file()
        and all((CACHE / name).is_file() for name in OUTPUTS)
        and stamp.read_text() == build_id + fingerprint(CACHE, OUTPUTS)
    ):
        return
    with TemporaryDirectory(dir=CACHE) as temporary:
        work = Path(temporary)
        runtime = source(work)
        compiler = component(work, "rustc", f"{host}-apple-darwin")
        build(runtime, compiler, work, "iphoneos", "aarch64-apple-ios")
        build(runtime, compiler, work, "iphonesimulator", simulator)
        (work / "include").mkdir()
        shutil.copyfile(runtime / "include/tinyasr.h", work / "include/tinyasr.h")
        for name in ("module.modulemap", "ZvuKey.h"):
            shutil.copyfile(PROJECT / name, work / "include" / name)
        (work / "TinyASRNotices.txt").write_text(notices(runtime, compiler))
        (work / "build-id").write_text(build_id + fingerprint(work, OUTPUTS))
        for name in (*OUTPUTS, "build-id"):
            (CACHE / name).parent.mkdir(parents=True, exist_ok=True)
            (work / name).replace(CACHE / name)


if __name__ == "__main__":
    prepare()
