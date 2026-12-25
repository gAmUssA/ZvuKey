"""Check the opt-in overlay without Xcode, credentials or a model download."""

import tempfile
import unittest
from pathlib import Path

import prepare


class ProjectTests(unittest.TestCase):
    def setUp(self):
        self.project = (prepare.IOS / "project.yml").read_text()

    def test_only_the_intended_targets_receive_the_notice(self):
        extra = "  Other:\n    path: Other\n"
        spec = prepare.trial_project(
            self.project.replace("\nsettings:", "\n" + extra + "settings:")
        )
        self.assertIn(extra, spec)
        self.assertNotIn("FluidInference/FluidAudio.git", spec)
        self.assertIn("path: build/compact-ultra/FluidAudio", spec)
        self.assertIn("SWIFT_TREAT_WARNINGS_AS_ERRORS: YES", spec)
        self.assertEqual(spec.count(prepare.NOTICE), 2)
        for target in ("HEXMobile", "HEXKeyboard"):
            body = spec.split(f"\n  {target}:\n    type:", 1)[1]
            self.assertIn(prepare.NOTICE, body.split("      - HEXShared\n", 1)[0])

    def test_rejects_unexpected_sources_and_repeated_staging(self):
        for changed in (
            self.project.replace("0.18.5", "0.19.0"),
            self.project.replace("    traits: []", "    traits: [Extra]"),
            self.project.replace("\nsettings:\n", "\nsettings2:\n"),
            self.project.replace("      - HEXShared\n", "", 1),
            self.project.replace("  HEXKeyboard:\n", "  Other:\n"),
            prepare.trial_project(self.project),
        ):
            with self.assertRaises(ValueError):
                prepare.trial_project(changed)

    def test_source_fingerprint_covers_contents_paths_and_symlinks(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source"
            source.write_text("first")
            original = prepare.fingerprint(root)
            source.write_text("second")
            self.assertNotEqual(prepare.fingerprint(root), original)
            source.write_text("first")
            moved = source.rename(root / "moved")
            self.assertNotEqual(prepare.fingerprint(root), original)
            source.symlink_to(moved)
            with self.assertRaises(ValueError):
                prepare.fingerprint(root)


if __name__ == "__main__":
    unittest.main()
