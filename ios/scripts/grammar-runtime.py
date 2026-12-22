"""Verify the official CPU-capable ONNX Runtime XCFramework and its notices for XcodeGen."""

import base64
import hashlib
import plistlib
import shutil
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

# Microsoft.ML.OnnxRuntime supplies the device and simulator slices in one NuGet package.
VERSION = "1.30.0"
PACKAGE = f"microsoft.ml.onnxruntime.{VERSION}.nupkg"
URL = f"https://api.nuget.org/v3-flatcontainer/microsoft.ml.onnxruntime/{VERSION}/{PACKAGE}"
SHA512 = "xTgo+P2WWI1BrKQb91+G8YR1s/SFH07xZuc42kdgS2I6GLGOAKnMVhFqCk7nmce6L6ajho8wAcqixYAiwfE79g=="
FRAMEWORK = "onnxruntime.xcframework"
TREE = "880e12b3219ae6b63db11fdfc65ea9c1f5b588386cf653ae3ae647ed8e321fcb"
NOTICE = "ONNXRuntimeNotices.txt"
CACHE = Path(__file__).resolve().parents[1] / "build" / "grammar-runtime"


def check_package(path: Path) -> None:
    with path.open("rb") as stream:
        actual = hashlib.file_digest(stream, "sha512").digest()
    if actual != base64.b64decode(SHA512, validate=True):
        raise ValueError("Microsoft.ML.OnnxRuntime package checksum mismatch")


def check_framework(root: Path) -> None:
    digest = hashlib.sha256()
    for path in sorted(root.rglob("*")):
        if path.is_symlink():
            raise ValueError("Unexpected symlink in ONNX Runtime")
        if path.is_file():
            digest.update(path.relative_to(root).as_posix().encode() + b"\0")
            with path.open("rb") as stream:
                digest.update(hashlib.file_digest(stream, "sha256").digest())
    if digest.hexdigest() != TREE:
        raise ValueError("ONNX Runtime framework checksum mismatch")


def extract_ios(archive: ZipFile, output: Path) -> None:
    # The Catalyst framework uses symbolic links. Keep only the two iPhone slices.
    slices = ("ios-arm64", "ios-arm64_x86_64-simulator")
    plist = f"{FRAMEWORK}/Info.plist"
    info = plistlib.loads(archive.read(plist))
    info["AvailableLibraries"] = [
        lib for lib in info["AvailableLibraries"] if lib["LibraryIdentifier"] in slices
    ]
    for name in archive.namelist():
        if name.startswith(tuple(f"{FRAMEWORK}/{part}/" for part in slices)):
            archive.extract(name, output)
    (output / plist).write_bytes(plistlib.dumps(info))


def prepare() -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    package = CACHE / PACKAGE
    installed = CACHE / FRAMEWORK
    with TemporaryDirectory(dir=CACHE) as temporary:
        work = Path(temporary)
        if not package.exists():
            download = work / PACKAGE
            subprocess.run(
                [
                    "curl",
                    "--fail",
                    "--silent",
                    "--show-error",
                    "--location",
                    "--proto",
                    "=https",
                    "--proto-redir",
                    "=https",
                    "--retry",
                    "2",
                    "--max-time",
                    "600",
                    "--output",
                    str(download),
                    URL,
                ],
                check=True,
            )
            check_package(download)
            download.replace(package)
        else:
            check_package(package)
        with ZipFile(package) as source:
            notices = b"\n\n".join(source.read(name) for name in ("LICENSE", "ThirdPartyNotices.txt"))
            if not installed.exists():
                data = work / "framework.zip"
                with source.open(f"runtimes/ios/native/{FRAMEWORK}.zip") as archive, data.open("wb") as out:
                    shutil.copyfileobj(archive, out)
                with ZipFile(data) as framework:
                    extract_ios(framework, work)
                check_framework(work / FRAMEWORK)
                (work / FRAMEWORK).rename(installed)
            else:
                check_framework(installed)
        target = CACHE / NOTICE
        if not target.exists() or target.read_bytes() != notices:
            (work / NOTICE).write_bytes(notices)
            (work / NOTICE).replace(target)


if __name__ == "__main__":
    prepare()
