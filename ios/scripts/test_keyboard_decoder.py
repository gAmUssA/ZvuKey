"""Offline checks for the keyboard decoder source pin and build settings."""

import hashlib
import importlib.util
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "keyboard_decoder", Path(__file__).with_name("keyboard-decoder.py")
)
if spec is None or spec.loader is None:
    raise ImportError("Cannot locate the keyboard decoder builder")
decoder = importlib.util.module_from_spec(spec)
spec.loader.exec_module(decoder)


class KeyboardDecoderTests(unittest.TestCase):
    def test_download_must_match_before_extraction(self):
        with tempfile.TemporaryDirectory() as folder:
            blob = Path(folder) / "fixture.tar.gz"
            blob.write_bytes(b"test")
            with patch.object(decoder, "CHECKSUM", hashlib.sha256(b"test").hexdigest()):
                decoder.check_archive(blob)
                blob.write_bytes(b"next")
                with self.assertRaises(ValueError):
                    decoder.check_archive(blob)

    def test_rumble_bridge_uses_the_same_static_decoder_target(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            project = root / "CMakeLists.txt"
            project.write_text("add_library(transcribe STATIC example.cpp)\n")
            decoder.add_rumble(root)
            for name in ("Rumble.h", "Decoder.cpp"):
                self.assertEqual(
                    (root / name).read_bytes(), (decoder.RUMBLE / name).read_bytes()
                )
            self.assertIn("add_library(transcribe STATIC", project.read_text())
            self.assertIn(
                'target_sources(transcribe PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/Decoder.cpp")',
                project.read_text(),
            )

    def test_both_cpu_builds_require_extension_safe_apis(self):
        for sdk in ("iphoneos", "iphonesimulator"):
            with self.subTest(sdk=sdk), tempfile.TemporaryDirectory() as folder:
                root = Path(folder) / "source"
                output = root.parent / sdk
                output.mkdir()
                for name in decoder.LIBRARIES:
                    (output / name).write_bytes(b"static")
                cache = root.parent / "cache"
                cache.mkdir()
                with (
                    patch.object(decoder, "CACHE", cache),
                    patch.object(decoder.subprocess, "run") as run,
                ):
                    decoder.build(root, sdk, "arm64")
                config = run.call_args_list[0].args[0]
                for flag in (
                    "-DTRANSCRIBE_METAL=OFF",
                    "-DGGML_METAL=OFF",
                    "-DTRANSCRIBE_BUILD_SHARED=OFF",
                    f"-DCMAKE_OSX_SYSROOT={sdk}",
                    "-DCMAKE_CXX_FLAGS=-fapplication-extension",
                    "-DCMAKE_C_FLAGS=-fapplication-extension",
                ):
                    self.assertIn(flag, config)
                for name in decoder.LIBRARIES:
                    self.assertTrue((cache / sdk / name).is_file())


if __name__ == "__main__":
    unittest.main()
