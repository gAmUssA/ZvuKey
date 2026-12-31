#!/usr/bin/env python3
"""Fail closed on research code, configuration, resources or symbols in the public app."""

import hashlib
import json
import os
import pathlib
import plistlib
import re
import subprocess
import sys

# Include every research type, including future additions and Swift-mangled symbols.
FORBIDDEN = r"HEX_RESEARCH|Research[A-Za-z0-9_]*|TypingLab|PromptDrill|KeyboardTouchPayload|hex[.]keyboard[.]research|hex-research-|[.]research(?:[.]keyboard)?|/v1/drops/|real_drop_features|prompt_drill"
# Research-only UI copy must not slip through the shared localization catalog.
RESEARCH_COPY = r"Typing lab|Drop last 60s session|Preview & drop|Configure Crucible|Crucible connection|Approve & send to Crucible|Internal research build|candidate words are omitted|Per-touch key codes"


def audit_source(text, name):
    stack = []
    active = False
    for line in text.splitlines():
        stripped = line.strip()
        if re.match(r"#if\b", stripped):
            stack.append(active)
            active = active or bool(
                re.fullmatch(r"#if\s+HEX_RESEARCH\s*(?://.*)?", stripped)
            )
        elif re.match(r"#elseif\b", stripped):
            assert stack, ("Unmatched #elseif", name)
            active = stack[-1] or bool(
                re.fullmatch(r"#elseif\s+HEX_RESEARCH\s*(?://.*)?", stripped)
            )
        elif re.match(r"#else\b", stripped):
            assert stack, ("Unmatched #else", name)
            active = stack[-1]
        elif re.match(r"#endif\b", stripped):
            assert stack, ("Unmatched #endif", name)
            active = stack.pop()
        elif not active:
            assert not re.search(FORBIDDEN, line), (
                "Unguarded research reference",
                name,
            )
    assert not stack, ("Unclosed conditional", name)


def audit_resource(path):
    data = path.read_bytes()
    # Plists, compiled .strings and .loctable files may be binary or UTF-16.
    # Decode structure where possible, falling back to each text encoding.
    try:
        text = json.dumps(plistlib.loads(data), ensure_ascii=False)
    except (ValueError, plistlib.InvalidFileException):
        text = "\n".join(
            data.decode(encoding, errors="ignore")
            for encoding in ("utf-8", "utf-16-le", "utf-16-be")
        )
    assert not re.search(FORBIDDEN + "|" + RESEARCH_COPY, text), (
        "Research resource content",
        path.name,
    )


def audit_model_resource(path: pathlib.Path, *, in_extension: bool):
    name = path.name.lower().removesuffix(".partial")
    assert not name.endswith(
        (".gguf", ".onnx", ".ort", ".nupkg", ".tzf", ".tzf.gz", ".onnx.gz", ".zkpanels")
    ), "Optional model files in bundle"
    assert not (
        name.endswith(".zkr")
        or name
        in {
            "encoder.mlmodelc",
            "encoder.mlpackage",
            "vocab.bin",
            "mel.bin",
            "weight.bin",
        }
        or name.startswith(("rumble-2-flash-", "kaption-ane-asr-"))
    ), "Optional Rumble files in bundle"
    assert not re.fullmatch(r"zvukey-russian-.*\.zip", name), (
        "Optional grammar download in bundle"
    )
    russian_resources = (
        "morphology.dat",
        "pieces.dat",
        "verbs.dat",
        "edits.json",
        "vectors",
    )
    assert name not in russian_resources, "Russian model data in bundle"
    if in_extension:
        host_resources = (
            "CTranscribe.framework",
            "GigaAMNotices.txt",
            "ONNXRuntimeNotices.txt",
            "TinyASRNotices.txt",
            "RumbleNotices.txt",
        )
        assert path.name not in host_resources, "App-only model resources in extension"


def audit_grammar_link(name, configuration, settings):
    """Keep the native tagger in both keyboards and in the Debug test host."""
    keyboard = name in ("HEXKeyboard", "HEXKeyboardResearch")
    host = name in ("HEXMobile", "HEXMobileResearch")
    enabled = "ZVUKEY_KEYBOARD" in settings.get("OTHER_SWIFT_FLAGS", "").split()
    assert enabled == keyboard, f"Unexpected grammar target flag in {name}"
    excluded = set(settings.get("EXCLUDED_SOURCE_FILE_NAMES", "").split())
    for source in ("RussianInference.cpp", "RussianTagger.swift"):
        assert (source in excluded) == (host and configuration == "Release"), (
            name,
            configuration,
            source,
        )


def audit_decoder_link(name, products, settings):
    dynamic = "CTranscribe" in products
    flags = settings.get("OTHER_LDFLAGS", "")
    static = "-ltranscribe" in flags
    assert dynamic == (name in ("HEXMobile", "HEXMobileResearch")), (
        f"Unexpected app decoder linkage for {name}"
    )
    keyboard = name in ("HEXKeyboard", "HEXKeyboardResearch")
    tests = name == "HEXMobileTests"
    defines = settings.get("SWIFT_ACTIVE_COMPILATION_CONDITIONS", "").split()
    assert ("ZVUKEY_RUMBLE_TESTS" in defines) == tests, (
        f"Unexpected Rumble test configuration for {name}"
    )
    if tests:
        assert settings.get("BUNDLE_LOADER") == "$(TEST_HOST)", (
            "Expected a hosted test bundle"
        )
    assert static == (keyboard or tests), (
        f"Unexpected static decoder linkage for {name}"
    )
    if keyboard:
        assert settings.get("APPLICATION_EXTENSION_API_ONLY") == "YES", (
            "Keyboard needs extension-safe APIs"
        )
    if static:
        assert "-lggml-cpu" in flags and "-lggml-metal" not in flags, (
            "The keyboard and its tests need the CPU decoder"
        )


def main():
    root = pathlib.Path(sys.argv[1])
    args = sys.argv[2:]
    if len(args) != 1:
        raise SystemExit(
            "usage: scripts/audit-ios-privacy.sh --source-only | /path/to/HEX.app"
        )
    source_only = args[0] == "--source-only"
    manifest = root / "HEXMobile/PrivacyInfo.xcprivacy"
    expected = "f38609ad410e0dcbf284af041f439855d8b0cf09a200e5d5eef60f019d0c2451"
    assert hashlib.sha256(manifest.read_bytes()).hexdigest() == expected, (
        "Public privacy manifest changed"
    )
    project = root / "HEXMobile.xcodeproj/project.pbxproj"
    assert project.is_file(), "Generate project.yml with xcodegen first"
    objects = json.loads(
        subprocess.check_output(["plutil", "-convert", "json", "-o", "-", str(project)])
    )["objects"]
    targets = {
        o["name"]: o for o in objects.values() if o.get("isa") == "PBXNativeTarget"
    }

    def configurations(target):
        config_list = objects[target["buildConfigurationList"]]
        return [objects[key] for key in config_list["buildConfigurations"]]

    # The Metal-capable framework stays in each app. Only the keyboards
    # and their unit tests link the CPU build. Widgets use neither.
    for name, target in targets.items():
        products = {
            objects[key].get("productName")
            for key in target.get("packageProductDependencies", [])
        }
        for config in configurations(target):
            audit_decoder_link(name, products, config.get("buildSettings", {}))
            audit_grammar_link(name, config["name"], config.get("buildSettings", {}))

    for obj in objects.values():
        if obj.get("isa") == "PBXProject":
            for config in configurations(obj):
                assert "HEX_RESEARCH" not in json.dumps(
                    config.get("buildSettings", {})
                ), "Global research flag"

    for name in ("HEXMobile", "HEXKeyboard", "HEXActivity", "HEXWidgets"):
        if name == "HEXActivity" and name not in targets:
            continue
        target = targets[name]
        for config in configurations(target):
            settings = json.dumps(config.get("buildSettings", {}))
            assert not re.search(
                r"HEX_RESEARCH|HEXResearch|MobileResearch|KeyboardResearch", settings
            ), (name, config["name"])
            ref = config.get("baseConfigurationReference")
            if ref:
                path = objects[ref]["path"]
                candidates = list(root.rglob(path))
                assert len(candidates) == 1, "Ambiguous base configuration"

                def audit_config(file, seen):
                    assert file.resolve() not in seen, "Circular xcconfig include"
                    seen = seen | {file.resolve()}
                    text = file.read_text()
                    assert "HEX_RESEARCH" not in text, (
                        "Research flag in public xcconfig"
                    )
                    for optional, include in re.findall(
                        r'^#include(\??)\s+"([^"\n]+)"', text, re.MULTILINE
                    ):
                        child = file.parent / include
                        if optional and not child.exists():
                            continue
                        assert child.is_file(), "Missing xcconfig include"
                        audit_config(child, seen)

                audit_config(candidates[0], set())

        for dependency in target.get("dependencies", []):
            dest = objects[dependency].get("target")
            assert not dest or "Research" not in objects[dest]["name"], (
                "Public dependency includes research"
            )
        for phase in target["buildPhases"]:
            for item in objects[phase].get("files", []):
                build_file = objects[item]
                ref = objects.get(build_file.get("fileRef"), {})
                path = ref.get("path", "")
                assert not re.search(
                    r"Research|TypingLab|PromptDrill|KeyboardTouchPayload", path
                ), (name, path)

    research = targets["HEXMobileResearch"]
    assert all(
        "HEX_RESEARCH" in json.dumps(c.get("buildSettings", {}))
        for c in configurations(research)
    ), "Research Release flag missing"
    assert all(
        c["buildSettings"].get("SWIFT_EMIT_LOC_STRINGS") == "NO"
        for c in configurations(research)
    ), "Research localization extraction enabled"
    assert all(
        "HEX_RESEARCH" in json.dumps(c.get("buildSettings", {}))
        for c in configurations(targets["HEXKeyboardResearch"])
    ), "Research keyboard log isolation missing"
    for source in (root / "HEXResearch").glob("*.swift"):
        text = source.read_text().strip()
        assert text.startswith("#if HEX_RESEARCH") and re.search(
            r"#endif\b(?:\s*//[^\n]*)?$", text
        ), ("Missing compile guard", source.name)

    # Source gate complements the target graph: reject unguarded research call sites.
    for folder in (
        "HEXMobile",
        "HEXShared",
        "HEXKeyboard",
        "HEXActivity",
        "HEXWidgets",
    ):
        for source in (root / folder).rglob("*.swift"):
            audit_source(source.read_text(), source.name)

    for catalog in (root / "HEXMobile").rglob("*.xcstrings"):
        audit_resource(catalog)

    if source_only:
        print(
            "PASS: public target/configuration/source isolation; pinned privacy manifest"
        )
        print("Binary gate NOT run (--source-only).")
        return

    app = pathlib.Path(args[0])
    assert app.is_dir() and app.suffix == ".app", "Pass the built public HEX.app"
    bundle_prefix = os.environ.get("HEX_BUNDLE_ID_PREFIX", "io.gamov.zvukey")
    keyboard_bundle_id = f"{bundle_prefix}.keyboard"
    info = plistlib.loads((app / "Info.plist").read_bytes())
    assert info["CFBundleIdentifier"] == bundle_prefix, (
        f"Not the public app (expected {bundle_prefix})"
    )
    assert plistlib.loads(
        (app / "PrivacyInfo.xcprivacy").read_bytes()
    ) == plistlib.loads(manifest.read_bytes()), "Bundled manifest differs"
    extensions = list((app / "PlugIns").glob("*.appex"))
    assert any(
        plistlib.loads((x / "Info.plist").read_bytes())["CFBundleIdentifier"]
        == keyboard_bundle_id
        for x in extensions
    ), "Public keyboard missing"
    assert (app / "GigaAMNotices.txt").is_file(), "Speech decoder notices missing"
    assert (app / "RumbleNotices.txt").is_file(), "Rumble notices missing"
    assert (app / "TinyASRNotices.txt").is_file(), "TinyASR runtime notices missing"
    assert (app / "ONNXRuntimeNotices.txt").is_file(), "Grammar runtime notices missing"
    for bundle in [app] + extensions:
        plist = plistlib.loads((bundle / "Info.plist").read_bytes())
        executable = bundle / plist["CFBundleExecutable"]
        assert executable.is_file(), "Missing executable"
        if bundle != app:
            for image in [executable, *bundle.glob("*.debug.dylib")]:
                linked = subprocess.check_output(["otool", "-L", str(image)])
                assert b"CTranscribe.framework/" not in linked, (
                    f"Speech decoder loaded by {bundle.name}"
                )
        symbols = subprocess.run(
            ["nm", "-a", str(executable)], capture_output=True, check=True
        ).stdout
        strings = subprocess.check_output(["strings", "-a", str(executable)])
        assert not re.search(FORBIDDEN.encode(), symbols + strings), (
            f"Research binary leakage in {bundle.name}"
        )
        for path in bundle.rglob("*"):
            audit_model_resource(path, in_extension=bundle != app)
            assert not re.search(
                r"Research[A-Za-z0-9_]*|PromptDrill|vocabulary(?:-(?:train|holdout))?\.json",
                path.name,
            ), "Research resource leakage"
            if path.name in ("Info.plist", "PrivacyInfo.xcprivacy") or path.suffix in (
                ".strings",
                ".loctable",
            ):
                audit_resource(path)
        if plist["CFBundleIdentifier"] == keyboard_bundle_id:
            expected_keyboard = plistlib.loads(
                (root / "HEXKeyboard/PrivacyInfo.xcprivacy").read_bytes()
            )
            assert (
                plistlib.loads((bundle / "PrivacyInfo.xcprivacy").read_bytes())
                == expected_keyboard
            ), "Keyboard manifest differs"
    print(
        "PASS: public app + extensions binary symbols/strings/plists/localizations/resources; target/configuration isolation; pinned privacy manifest"
    )


if __name__ == "__main__":
    main()
