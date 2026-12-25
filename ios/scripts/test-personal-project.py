"""Run with python3 ios/scripts/test-personal-project.py. Requires no Apple account."""

import contextlib
import importlib.util
import io
import json
import subprocess
import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import ClassVar
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "personal", Path(__file__).with_name("personal-project.py")
)
if spec is None or spec.loader is None:
    raise ImportError("Cannot load personal-project.py")
personal = importlib.util.module_from_spec(spec)
spec.loader.exec_module(personal)


class ProjectTests(unittest.TestCase):
    team = "TEST" + "0" * 6
    prefix = "net.example.windward"
    args: ClassVar = ["--team", team, "--bundle-id", prefix]

    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = Path(directory.name)
        local = root / ".jex-personal"
        self.profile = local / "project.json"
        for name, value in [("IOS", root), ("LOCAL", local), ("PROFILE", self.profile)]:
            p = patch.object(personal, name, value)
            p.start()
            self.addCleanup(p.stop)
        p = patch.object(subprocess, "run")
        self.generate = p.start()
        self.addCleanup(p.stop)

    def invoke(self, *args):
        with (
            patch.object(sys, "argv", ["personal-project.py", *args]),
            contextlib.redirect_stderr(io.StringIO()),
            contextlib.redirect_stdout(io.StringIO()),
        ):
            personal.main()

    def test_shared_and_standalone_regenerate_with_saved_choices(self):
        for extra, overlay in [
            ([], "personal-group.yml"),
            (["--no-app-group"], "personal.yml"),
        ]:
            self.invoke(*self.args, *extra)
            self.assertEqual(self.profile.stat().st_mode & 0o777, 0o600)
            self.invoke()
            for call in self.generate.call_args_list[-2:]:
                self.assertEqual(
                    call.args[0], ["xcodegen", "generate", "--spec", overlay]
                )
                self.assertEqual(call.kwargs["env"]["JEX_TEAM"], self.team)
                self.assertEqual(call.kwargs["env"]["JEX_BUNDLE_ID"], self.prefix)
            self.assertEqual(json.loads(self.profile.read_text())["shared"], not extra)

    def test_compact_is_explicit_requires_staging_and_keeps_normal_profile(self):
        with self.assertRaises(SystemExit):
            self.invoke(*self.args, "--compact-ultra")
        (personal.IOS / "compact-personal-group.yml").touch()
        with self.assertRaises(SystemExit):
            self.invoke(*self.args, "--no-app-group", "--compact-ultra")
        self.generate.assert_not_called()
        self.generate.side_effect = subprocess.CalledProcessError(1, "prepare.py")
        with self.assertRaises(SystemExit):
            self.invoke(*self.args, "--compact-ultra")
        self.assertEqual(self.generate.call_args.args[0][-1], "--check")
        self.assertFalse(self.profile.exists())
        self.generate.side_effect = None
        self.invoke(*self.args, "--compact-ultra")
        self.assertEqual(
            self.generate.call_args.args[0][-1], "compact-personal-group.yml"
        )
        self.invoke()
        self.assertEqual(self.generate.call_args.args[0][-1], "personal-group.yml")

    def test_invalid_inputs_never_reach_xcodegen(self):
        with self.assertRaises(SystemExit):
            self.invoke()
        for invalid in [
            "com.example.jex",
            "group.net.sample",
            "com.apple.jex",
            "bad",
            "x..y",
            "a" * 64 + ".app",
            "net." + "x" * 64,
            "net-.example.app",
            "net.example.-app",
            "io.invalid.",
            "net.example.$(ID)",
            "test/ios.jex",
        ]:
            with self.assertRaises(SystemExit):
                self.invoke("--team", self.team, "--bundle-id", invalid)
        with self.assertRaises(SystemExit):
            self.invoke("--team", "short", "--bundle-id", self.prefix)
        self.generate.assert_not_called()
        self.assertFalse(self.profile.exists())

    def test_failure_preserves_existing_choices_and_bad_settings_fail_closed(self):
        self.invoke(*self.args)
        before = self.profile.read_bytes()
        self.generate.side_effect = subprocess.CalledProcessError(1, "xcodegen")
        with self.assertRaises(SystemExit):
            self.invoke(*self.args, "--no-app-group")
        self.assertEqual(self.profile.read_bytes(), before)
        self.profile.write_text('{"unexpected":true}')
        with self.assertRaises(SystemExit):
            self.invoke()
        self.assertEqual(self.generate.call_count, 2)


if __name__ == "__main__":
    unittest.main()
