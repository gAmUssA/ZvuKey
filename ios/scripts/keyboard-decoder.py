# /// script
# requires-python = ">=3.12"
# dependencies = ["cmake==3.31.10"]
# ///
"""Prepare extension-safe static libraries for the keyboard before XcodeGen."""

import hashlib
import os
import platform
import shutil
import subprocess
import tarfile
from pathlib import Path
from tempfile import TemporaryDirectory

# transcribe.cpp v0.6.0, the same release as the app's binary Swift package.
REVISION = "fcdf11ce393741db1bf7a84c9d3b6d74c6684866"
CHECKSUM = "2549f11a50447b95db742844b0c1f7c9eb4a9fa9408aa23ff800e34aa7a1a8a2"
CACHE = Path(__file__).resolve().parents[1] / "TranscribeCpp" / ".build" / "keyboard"
RUMBLE = Path(__file__).resolve().parents[1] / "Rumble"
LIBRARIES = ("libtranscribe.a", "libggml.a", "libggml-base.a", "libggml-cpu.a")


def check_archive(archive: Path) -> None:
    with archive.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != CHECKSUM:
            raise ValueError("Unexpected transcribe.cpp source checksum")


def source(work: Path) -> Path:
    archive = CACHE / f"{REVISION}.tar.gz"
    if not archive.exists():
        url = f"https://codeload.github.com/handy-computer/transcribe.cpp/tar.gz/{REVISION}"
        temporary = work / "source.tar.gz"
        subprocess.run(
            [
                "curl",
                "--proto",
                "=https",
                "-fsSL",
                "--retry",
                "3",
                "-o",
                temporary,
                url,
            ],
            check=True,
        )
        check_archive(temporary)
        temporary.replace(archive)
    else:
        check_archive(archive)
    with tarfile.open(archive, "r:gz") as package:
        package.extractall(work, filter="data")
    return work / f"transcribe.cpp-{REVISION}"


def add_rumble(root: Path) -> None:
    """Build the bridge against the same private graph headers as the keyboard decoder."""
    for name in ("Decoder.cpp", "Rumble.h"):
        shutil.copyfile(RUMBLE / name, root / name)
    with (root / "CMakeLists.txt").open("a", encoding="utf-8") as project:
        project.write(
            '\ntarget_sources(transcribe PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/Decoder.cpp")\n'
        )


def build(root: Path, sdk: str, arch: str) -> None:
    output = root.parent / sdk
    options = [
        "-DCMAKE_BUILD_TYPE=Release",
        "-DCMAKE_SYSTEM_NAME=iOS",
        f"-DCMAKE_OSX_SYSROOT={sdk}",
        f"-DCMAKE_OSX_ARCHITECTURES={arch}",
        "-DCMAKE_OSX_DEPLOYMENT_TARGET=18.0",
        "-DTRANSCRIBE_BUILD_SHARED=OFF",
        "-DTRANSCRIBE_BUILD_TESTS=OFF",
        "-DTRANSCRIBE_BUILD_EXAMPLES=OFF",
        "-DTRANSCRIBE_BUILD_TOOLS=OFF",
        "-DTRANSCRIBE_INSTALL=OFF",
        "-DTRANSCRIBE_USE_OPENMP=OFF",
        "-DGGML_OPENMP=OFF",
        "-DGGML_NATIVE=OFF",
        "-DTRANSCRIBE_METAL=OFF",
        "-DGGML_METAL=OFF",
        *(
            f"-DCMAKE_{lang}_FLAGS=-fapplication-extension"
            for lang in ("C", "CXX", "OBJC", "OBJCXX")
        ),
    ]
    subprocess.run(
        ["cmake", "-G", "Unix Makefiles", "-S", root, "-B", output, *options],
        check=True,
    )
    jobs = str(min(os.cpu_count() or 2, 8))
    subprocess.run(
        ["cmake", "--build", output, "--target", "transcribe", "--parallel", jobs],
        check=True,
    )
    target = CACHE / sdk
    target.mkdir(exist_ok=True)
    for name in LIBRARIES:
        (library,) = output.rglob(name)
        library.replace(target / name)


def main() -> None:
    arch = platform.machine()
    sdks = {"iphoneos": "arm64", "iphonesimulator": arch}
    stamp = CACHE / "build-id"
    fingerprint = hashlib.sha256(Path(__file__).read_bytes())
    for name in ("Decoder.cpp", "Rumble.h"):
        fingerprint.update((RUMBLE / name).read_bytes())
    fingerprint.update(arch.encode())
    fingerprint.update(subprocess.check_output(["xcodebuild", "-version"]))
    artifacts = [CACHE / sdk / name for sdk in sdks for name in LIBRARIES]
    artifacts.extend(
        [CACHE / "transcribe.h", CACHE / "Rumble.h", CACHE / "module.modulemap"]
    )
    if (
        stamp.exists()
        and stamp.read_text() == fingerprint.hexdigest()
        and all(p.is_file() for p in artifacts)
    ):
        return
    CACHE.mkdir(parents=True, exist_ok=True)
    stamp.unlink(missing_ok=True)
    with TemporaryDirectory(dir=CACHE) as temp:
        root = source(Path(temp))
        add_rumble(root)
        for sdk, cpu in sdks.items():
            build(root, sdk, cpu)
        shutil.copyfile(root / "include" / "transcribe.h", CACHE / "transcribe.h")
        shutil.copyfile(RUMBLE / "Rumble.h", CACHE / "Rumble.h")
        (CACHE / "module.modulemap").write_text(
            'module KeyboardTranscribe { header "transcribe.h" header "Rumble.h" export * }\n'
        )
        stamp.write_text(fingerprint.hexdigest())


if __name__ == "__main__":
    main()
