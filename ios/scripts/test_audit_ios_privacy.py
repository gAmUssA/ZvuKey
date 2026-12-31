"""Regression checks for the public iOS privacy gate."""

import importlib.util
import pathlib
import plistlib
import tempfile
import unittest

spec = importlib.util.spec_from_file_location(
    "audit_ios_privacy", pathlib.Path(__file__).with_name("audit-ios-privacy.py")
)
assert spec is not None and spec.loader is not None
audit = importlib.util.module_from_spec(spec)
spec.loader.exec_module(audit)


class PrivacyGateTests(unittest.TestCase):
    def test_model_downloads_are_never_in_the_bundle(self):
        for in_extension in (True, False):
            for name in (
                "en-ru-uk.tzf",
                "model.TZF.GZ",
                "silero_vad.onnx.gz",
                "model.zkpanels.partial",
                "decoder.zkr",
                "decoder.ZKR.partial",
                "rumble-2-flash-v1",
                "encoder.mlmodelc",
                "encoder.mlpackage",
                "weight.bin",
                "mel.bin",
                "vocab.bin",
                "kaption-ane-asr-enc8-adq5-ctx1024.zip",
                "model.gguf",
                "model.GGUF",
                "model.gguf.partial",
                "model.ORT",
                "model.onnx",
                "model.ort.partial",
                "ZvuKey-Russian-v1.zip",
                "pieces.dat",
                "verbs.dat",
                "morphology.dat",
                "edits.json",
                "ort.nupkg",
                "vectors",
                "vectors.partial",
                "labels.onnx",
                "rupunct_small_int8.onnx",
            ):
                with (
                    self.subTest(name=name, extension=in_extension),
                    self.assertRaises(AssertionError),
                ):
                    audit.audit_model_resource(
                        pathlib.Path(name), in_extension=in_extension
                    )
            audit.audit_model_resource(
                pathlib.Path("ru-swipe.hextm"), in_extension=in_extension
            )

    def test_dynamic_speech_decoder_is_host_only(self):
        for name in (
            "CTranscribe.framework",
            "GigaAMNotices.txt",
            "ONNXRuntimeNotices.txt",
            "TinyASRNotices.txt",
            "RumbleNotices.txt",
        ):
            path = pathlib.Path(name)
            audit.audit_model_resource(path, in_extension=False)
            with self.subTest(name=name), self.assertRaises(AssertionError):
                audit.audit_model_resource(path, in_extension=True)
        audit.audit_model_resource(
            pathlib.Path("Localizable.strings"), in_extension=True
        )

    def test_keyboard_runs_grammar_and_release_host_excludes_the_duplicate(self):
        flags = {"OTHER_SWIFT_FLAGS": "$(inherited) -D ZVUKEY_KEYBOARD"}
        excluded = {
            "EXCLUDED_SOURCE_FILE_NAMES": "$(inherited) RussianInference.cpp RussianTagger.swift"
        }
        for suffix in ("", "Research"):
            app = "HEXMobile" + suffix
            keyboard = "HEXKeyboard" + suffix
            audit.audit_grammar_link(app, "Release", excluded)
            audit.audit_grammar_link(app, "Debug", {})
            for configuration in ("Debug", "Release"):
                audit.audit_grammar_link(keyboard, configuration, flags)
                with self.assertRaises(AssertionError):
                    audit.audit_grammar_link(keyboard, configuration, {})
                with self.assertRaises(AssertionError):
                    audit.audit_grammar_link(
                        keyboard, configuration, {**flags, **excluded}
                    )
            with self.assertRaises(AssertionError):
                audit.audit_grammar_link(app, "Release", {})
            with self.assertRaises(AssertionError):
                audit.audit_grammar_link(app, "Debug", excluded)
        with self.assertRaises(AssertionError):
            audit.audit_grammar_link("HEXWidgets", "Release", flags)

    def test_keyboard_decoder_stays_in_keyboards_and_hosted_tests(self):
        cpu = {
            "OTHER_LDFLAGS": "$(inherited) -ltranscribe -lggml-cpu -lc++",
            "APPLICATION_EXTENSION_API_ONLY": "YES",
        }
        tests = {
            "OTHER_LDFLAGS": cpu["OTHER_LDFLAGS"],
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "$(inherited) ZVUKEY_RUMBLE_TESTS",
            "BUNDLE_LOADER": "$(TEST_HOST)",
        }
        audit.audit_decoder_link("HEXMobileTests", set(), tests)
        audit.audit_decoder_link("HEXKeyboard", set(), cpu)
        audit.audit_decoder_link("HEXKeyboardResearch", set(), cpu)
        audit.audit_decoder_link("HEXMobile", {"CTranscribe"}, {})
        audit.audit_decoder_link("HEXMobileResearch", {"CTranscribe"}, {})
        audit.audit_decoder_link("HEXWidgets", set(), {})
        for name, products, flags in [
            ("HEXKeyboard", {"CTranscribe"}, cpu),
            ("HEXKeyboard", set(), {}),
            ("HEXKeyboardResearch", set(), {}),
            ("HEXKeyboardResearch", {"CTranscribe"}, cpu),
            ("HEXKeyboard", set(), {**cpu, "OTHER_LDFLAGS": "-ltranscribe"}),
            (
                "HEXKeyboard",
                set(),
                {**cpu, "OTHER_LDFLAGS": "-ltranscribe -lggml-cpu -lggml-metal"},
            ),
            ("HEXKeyboard", set(), {**cpu, "APPLICATION_EXTENSION_API_ONLY": "NO"}),
            ("HEXMobile", {"CTranscribe"}, cpu),
            ("HEXMobileTests", set(), {}),
            ("HEXMobileTests", set(), cpu),
            ("HEXMobileTests", set(), {**tests, "BUNDLE_LOADER": ""}),
            ("HEXMobileTests", set(), {**tests, "OTHER_LDFLAGS": ""}),
            (
                "HEXMobileTests",
                set(),
                {**tests, "OTHER_LDFLAGS": "-ltranscribe -lggml-metal"},
            ),
            ("HEXMobileTests", {"CTranscribe"}, tests),
            (
                "HEXMobile",
                {"CTranscribe"},
                {"SWIFT_ACTIVE_COMPILATION_CONDITIONS": "ZVUKEY_RUMBLE_TESTS"},
            ),
            ("HEXWidgets", set(), cpu),
            ("HEXWidgets", {"CTranscribe"}, {}),
        ]:
            with (
                self.subTest(name=name, flags=flags),
                self.assertRaises(AssertionError),
            ):
                audit.audit_decoder_link(name, products, flags)

    def test_commented_endif_does_not_hide_public_code(self):
        with self.assertRaises(AssertionError):
            audit.audit_source(
                "#if HEX_RESEARCH\nResearchDrop()\n#endif // HEX_RESEARCH\nResearchKeychain()",
                "Fixture.swift",
            )

    def test_commented_else_does_not_hide_public_code(self):
        with self.assertRaises(AssertionError):
            audit.audit_source(
                "#if HEX_RESEARCH\nResearchDrop()\n#else // public\nPromptDrill()\n#endif",
                "Fixture.swift",
            )

    def test_nested_and_elseif_guards(self):
        audit.audit_source(
            "#if DEBUG\nlet x = 1\n#elseif HEX_RESEARCH // internal\n"
            "#if canImport(UIKit)\nResearchFutureType()\n#else // fallback\n"
            "KeyboardTouchPayload()\n#endif // nested\n#endif // outer",
            "Fixture.swift",
        )
        with self.assertRaises(AssertionError):
            audit.audit_source(
                "#if DEBUG\nlet x = 1\n#elseif HEX_RESEARCH\nResearchDrop()\n"
                "#else // public\nResearchFutureType()\n#endif",
                "Fixture.swift",
            )

    def test_unclosed_condition_fails_closed(self):
        with self.assertRaises(AssertionError):
            audit.audit_source("#if HEX_RESEARCH\nResearchDrop()", "Fixture.swift")

    def test_research_identifiers_are_not_a_fixed_catalog(self):
        for name in (
            "ResearchKeychain",
            "ResearchFutureType",
            "PromptDrill",
            "KeyboardTouchPayload",
        ):
            with self.subTest(name=name), self.assertRaises(AssertionError):
                audit.audit_source(name + "()", "Fixture.swift")

    def test_binary_plists_and_localizations_are_inspected(self):
        with tempfile.TemporaryDirectory() as directory:
            for name, value in (
                (
                    "Info.plist",
                    {
                        "CFBundleURLTypes": [
                            {"CFBundleURLSchemes": ["hex-research-dictation"]}
                        ]
                    },
                ),
                ("PrivacyInfo.xcprivacy", {"ResearchFutureType": True}),
                ("Localizable.strings", {"title": "Drop last 60s session"}),
                ("Localizable.loctable", {"en": {"title": "Typing lab"}}),
            ):
                with self.subTest(name=name):
                    path = pathlib.Path(directory) / name
                    path.write_bytes(plistlib.dumps(value, fmt=plistlib.FMT_BINARY))
                    with self.assertRaises(AssertionError):
                        audit.audit_resource(path)
                    path.write_bytes(plistlib.dumps({"title": "Keyboard settings"}))
                    audit.audit_resource(path)

    def test_utf16_strings_are_inspected(self):
        with tempfile.TemporaryDirectory() as directory:
            path = pathlib.Path(directory) / "Localizable.strings"
            path.write_bytes('"title" = "Approve & send to Crucible";'.encode("utf-16"))
            with self.assertRaises(AssertionError):
                audit.audit_resource(path)


if __name__ == "__main__":
    unittest.main()
