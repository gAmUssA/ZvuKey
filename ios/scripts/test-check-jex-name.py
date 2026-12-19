#!/usr/bin/env python3
"""Exercise the source and built-bundle branding checks with synthetic files."""

import json
import plistlib
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

CHECK = Path(__file__).with_name("check-jex-name.py")


class BrandingTests(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)
        self.app = self.root / "HEXMobile"
        self.app.mkdir()
        (self.root / "project.yml").write_text("targets:\n  HEXMobile:\n")

    def check(self, mode, expected):
        result = subprocess.run(
            [sys.executable, str(CHECK), mode, str(self.root)],
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(result.returncode, expected, result.stderr)
        if expected:
            self.assertIn("ZvuKey", result.stderr)

    def test_visible_names_and_compatible_identifiers(self):
        source = self.app / "Settings.swift"
        source.write_text(
            'let name = "ZvuKey"\nlet key = "JexBundlePrefix"\n'
            'let header = "X-Jex-Stream"\nlet url = "hex-dictation"\n'
            'let file = "JexDictationRelay"\nstatic let appName = "Hex for iPhone"\n'
        )
        self.check("source", 0)
        for name in ["Hex", "Jex", "打开Jex", "Jex Keyboard"]:
            with self.subTest(name=name):
                source.write_text(f'let title = "{name}"')
                self.check("source", 1)

    def test_translations_and_extension_display_names(self):
        catalog = self.app / "Localizable.xcstrings"
        extension = self.app / "PlugIns" / "HEXKeyboard.appex"
        extension.mkdir(parents=True)
        for name, expected in [("ZvuKey", 0), ("Jex", 1), ("Hex", 1)]:
            with self.subTest(name=name):
                catalog.write_text(json.dumps({"strings": {"Open": {"value": name}}}))
                (extension / "Info.plist").write_bytes(
                    plistlib.dumps({"CFBundleDisplayName": name})
                )
                self.check("source", expected)
                self.check("bundle", expected)


if __name__ == "__main__":
    unittest.main()
