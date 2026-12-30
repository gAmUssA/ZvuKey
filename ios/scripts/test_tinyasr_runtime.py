"""Exercise the native build's integrity checks with isolated files. No downloads."""

import importlib.util
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "tinyasr_runtime", Path(__file__).with_name("tinyasr-runtime.py")
)
if spec is None or spec.loader is None:
    raise ImportError("Cannot locate the TinyASR builder")
runtime = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runtime)


class TinyASRBuildTests(unittest.TestCase):
    def test_pinned_source_checks_names_contents_and_file_type(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            manifest = root / "Cargo.toml"
            manifest.write_text(
                f'[package]\nversion="{runtime.ASR["version"]}"\n[dependencies]\n'
            )
            source = root / "lib.rs"
            source.write_text("fn sample() {}")
            names = ("lib.rs", "Cargo.toml")
            with patch.dict(runtime.ASR, sha256=runtime.fingerprint(root, names)):
                runtime.verify_source(root)
                source.write_text("fn changed() {}")
                with self.assertRaisesRegex(ValueError, "checksum"):
                    runtime.verify_source(root)
                source.unlink()
                source.symlink_to(manifest)
                with self.assertRaisesRegex(ValueError, "symlink"):
                    runtime.verify_source(root)
                source.unlink()
                with self.assertRaisesRegex(ValueError, "checksum"):
                    runtime.verify_source(root)
            manifest.write_text('[package]\nversion="0.1.0"\n[dependencies]\nnew="1"\n')
            with (
                patch.dict(
                    runtime.ASR, sha256=runtime.fingerprint(root, ("Cargo.toml",))
                ),
                self.assertRaisesRegex(ValueError, "dependencies"),
            ):
                runtime.verify_source(root)

    def test_damaged_compiler_rejected_before_extraction(self):
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.object(runtime, "CACHE", Path(directory)),
        ):
            target = "aarch64-apple-darwin"
            archive = runtime.CACHE / f"rustc-{runtime.RUST['version']}-{target}.tar.xz"
            archive.write_bytes(b"incomplete")
            with self.assertRaisesRegex(ValueError, "damaged"):
                runtime.component(runtime.CACHE, "rustc", target)

    def test_output_receipt_covers_both_slices_headers_and_notices(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for name in runtime.OUTPUTS:
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                (root / name).write_text(name)
            first = runtime.fingerprint(root, runtime.OUTPUTS)
            for name in runtime.OUTPUTS:
                (root / name).write_text("changed")
                self.assertNotEqual(first, runtime.fingerprint(root, runtime.OUTPUTS))
                (root / name).write_text(name)
            self.assertEqual(first, runtime.fingerprint(root, runtime.OUTPUTS))


if __name__ == "__main__":
    unittest.main()
