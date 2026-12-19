#!/usr/bin/env python3
"""Check ZvuKey branding while preserving compatible names and file formats.

  check-jex-name.py source <ios dir>   Check shipped Swift literals, catalogs and project inputs.
  check-jex-name.py bundle <app>       Check the app and extension plists and translations.
"""
import json
import pathlib
import plistlib
import re
import sys

# X-Jex-* headers are part of the relay protocol. Match names next to CJK text too.
WORD = re.compile(r"\b(?:Hex|(?<!X-)Jex)\b", re.ASCII)
LITERAL = re.compile(r'"(?:[^"\\\n]|\\.)*"')
SHIPPED = ["HEXMobile", "HEXKeyboard", "HEXShared", "HEXWidgets", "HEXActivity"]
TARGETS = ["HEXMobile", "HEXKeyboard", "HEXWidgets"]
# Keep the .hexwords madeBy.app field compatible with the format specification.
ALLOWED_LINES = [
    'static let appName = "Hex for iPhone"',
]


def source(ios: pathlib.Path) -> list[str]:
    problems = []
    for target in SHIPPED:
        for path in sorted((ios / target).rglob("*.swift")):
            in_multiline = False
            for number, line in enumerate(path.read_text().split("\n"), 1):
                stripped = line.strip()
                where = f"{path.relative_to(ios)}:{number}"
                if in_multiline:
                    if '"""' in line:
                        in_multiline = False
                    if not stripped.startswith("//") and WORD.search(line):
                        problems.append(f"{where}: {stripped}")
                    continue
                if stripped.startswith("//") or any(allowed in line for allowed in ALLOWED_LINES):
                    continue
                if line.count('"""') == 1:
                    in_multiline = True
                if any(WORD.search(m.group(0)) for m in LITERAL.finditer(line)):
                    problems.append(f"{where}: {stripped}")
    for catalog in sorted(ios.rglob("*.xcstrings")):
        if not any(part in TARGETS for part in catalog.relative_to(ios).parts):
            continue
        for key, entry in json.loads(catalog.read_text())["strings"].items():
            text = key + json.dumps(entry, ensure_ascii=False)
            if WORD.search(text):
                problems.append(f"{catalog.relative_to(ios)}: {key!r}")
    for strings in sorted(ios.rglob("*.lproj/*.strings")):
        if strings.relative_to(ios).parts[0] in TARGETS:
            for number, line in enumerate(strings.read_text().split("\n"), 1):
                if not line.strip().startswith("/*") and WORD.search(line):
                    problems.append(f"{strings.relative_to(ios)}:{number}: {line.strip()}")
    for target in TARGETS:
        plist = ios / target / "Info.plist"
        if plist.exists():
            problems += [f"{plist.relative_to(ios)}: {v}" for v in values(plistlib.loads(plist.read_bytes()))]
    # project.yml: the Info properties of the shipped targets (xcodegen writes the Info.plists).
    current = None
    for number, line in enumerate((ios / "project.yml").read_text().split("\n"), 1):
        target = re.match(r"^  (\w+):\s*$", line)
        if target:
            current = target.group(1)
        if current in TARGETS and not line.strip().startswith("#") and WORD.search(line):
            problems.append(f"project.yml:{number}: {line.strip()}")
    return problems


def values(node):
    if isinstance(node, dict):
        for v in node.values():
            yield from values(v)
    elif isinstance(node, list):
        for v in node:
            yield from values(v)
    elif isinstance(node, str) and WORD.search(node):
        yield node


def bundle(app: pathlib.Path) -> list[str]:
    problems = []
    for path in sorted(app.rglob("*")):
        if path.name == "Info.plist" or path.suffix in {".strings", ".stringsdict", ".loctable"}:
            try:
                data = plistlib.loads(path.read_bytes())
            except Exception:
                data = path.read_text(errors="replace")
            hits = list(values(data)) + ([k for k in data if WORD.search(k)] if isinstance(data, dict) else [])
            problems += [f"{path.relative_to(app)}: {hit}" for hit in hits]
    return problems


def main() -> int:
    if len(sys.argv) != 3 or sys.argv[1] not in {"source", "bundle"}:
        print(__doc__, file=sys.stderr)
        return 2
    path = pathlib.Path(sys.argv[2])
    problems = source(path) if sys.argv[1] == "source" else bundle(path)
    for problem in problems:
        print(f"error: expected ZvuKey in visible text: {problem}", file=sys.stderr)
    if problems:
        print(f"check-jex-name: {len(problems)} old display name(s) found. Use ZvuKey.", file=sys.stderr)
        return 1
    print(f"check-jex-name {sys.argv[1]}: no old display names")
    return 0


if __name__ == "__main__":
    sys.exit(main())
