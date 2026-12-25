"""Generate the local ZvuKey Xcode project. Xcode handles provisioning and signing."""

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

IOS = Path(__file__).resolve().parents[1]
LOCAL = IOS / ".jex-personal"
PROFILE = LOCAL / "project.json"


def validate(team, bundle_id, shared):
    if not isinstance(team, str) or not re.fullmatch(r"[A-Z0-9]{10}", team):
        raise ValueError(
            "Use the ten uppercase letters or digits of your Apple Team ID."
        )
    label = r"[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?"
    if (
        not isinstance(bundle_id, str)
        or len(bundle_id) > 200
        or not re.fullmatch(
            rf"[a-z](?:[a-z0-9-]{{0,61}}[a-z0-9])?(?:\.{label})+", bundle_id
        )
        or bundle_id == "com.example.jex"
        or bundle_id.startswith(("group.", "com.apple."))
    ):
        raise ValueError(
            "Choose your own lowercase reverse-DNS bundle ID, e.g. net.yourdomain.jex."
        )
    if shared is not True and shared is not False:
        raise ValueError("Invalid App Group choice.")
    return {"team": team, "bundle_id": bundle_id, "shared": shared}


def options(args):
    if args.team is None and args.bundle_id is None and not args.no_app_group:
        if not PROFILE.is_file():
            raise ValueError(
                "First run needs --team TEAM_ID and --bundle-id YOUR_PREFIX."
            )
        saved = json.loads(PROFILE.read_text(encoding="utf-8"))
        if not isinstance(saved, dict) or set(saved) != {"team", "bundle_id", "shared"}:
            raise ValueError(
                "Invalid project settings. Run again with --team and --bundle-id."
            )
        return validate(**saved)
    return validate(args.team, args.bundle_id, not args.no_app_group)


def main():
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog="Run again without flags to reuse this checkout’s choices.",
    )
    parser.add_argument("--team", help="Apple Developer Team ID")
    parser.add_argument(
        "--bundle-id", help="Base identifier for the app, keyboard and widgets"
    )
    parser.add_argument(
        "--no-app-group",
        action="store_true",
        help="Standalone keyboard without shared settings",
    )
    parser.add_argument(
        "--compact-ultra", action="store_true", help="Use staged compact Ultra inputs"
    )
    args = parser.parse_args()
    os.umask(0o077)
    if LOCAL.is_symlink():
        parser.error("The local project directory must be inside this checkout.")
    try:
        profile = options(args)
        LOCAL.mkdir(mode=0o700, exist_ok=True)
        env = dict(
            os.environ, JEX_TEAM=profile["team"], JEX_BUNDLE_ID=profile["bundle_id"]
        )
        spec = "personal-group.yml" if profile["shared"] else "personal.yml"
        if args.compact_ultra:
            if (
                not profile["shared"]
                or not (IOS / "compact-personal-group.yml").is_file()
            ):
                parser.error(
                    "Compact Ultra requires a shared App Group and benchmark/compact-ultra/prepare.py."
                )
            try:
                subprocess.run(
                    [
                        sys.executable,
                        "-B",
                        "benchmark/compact-ultra/prepare.py",
                        "--check",
                    ],
                    cwd=IOS,
                    check=True,
                )
            except subprocess.CalledProcessError:
                parser.error("Restage Compact Ultra before generating the project.")
            spec = "compact-personal-group.yml"
        try:
            subprocess.run(
                ["xcodegen", "generate", "--spec", spec], cwd=IOS, env=env, check=True
            )
        except FileNotFoundError:
            parser.error("Install XcodeGen 2.46 or newer with brew install xcodegen.")
        except subprocess.CalledProcessError:
            parser.error("XcodeGen failed. Your saved project choices are unchanged.")
        with tempfile.NamedTemporaryFile(
            mode="w", dir=LOCAL, delete=False, encoding="utf-8"
        ) as output:
            json.dump(profile, output)
            output.write("\n")
        os.replace(output.name, PROFILE)
    except (OSError, ValueError) as error:
        parser.error(str(error))
    print(
        "Shared App Group enabled."
        if profile["shared"]
        else "Standalone keyboard. No shared settings."
    )
    print("Open ios/HEXMobile.xcodeproj and run the HEXMobile scheme on your iPhone.")


if __name__ == "__main__":
    main()
