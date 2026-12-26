#!/usr/bin/env python3
"""Examines an exported Android package: RV-01 to RV-04 (docs/testing/test-cases.md#review).

Usage: python3 -I ci/examine_package.py <apk or aab> <preset> <report file>
Run from the repository root by ci/package.sh, with ANDROID_HOME set; a bundle
also needs BUNDLETOOL (path of the jar). The expected values come from
export_presets.cfg and docs/android/permissions.md#allowed, so there is one source.
Prints each check, writes the raw dumps to the report and exits 1 if one fails.
"""

import os
import re
import subprocess
import sys
import zipfile
import xml.etree.ElementTree as ElementTree
from pathlib import Path

BUILD_TOOLS = "36.1.0"
ANDROID_NS = "{http://schemas.android.com/apk/res/android}"
# The [review cases](docs/testing/test-cases.md#review): 80 MB or less is the aim, 200 MB the limit.
SIZE_AIM = 80 * 1024 * 1024
SIZE_LIMIT = 200 * 1024 * 1024
DEBUG_PRESETS = ("dev", "device_tests")
PORTRAIT = 1
GAME_CATEGORY = 0

sys.path.insert(0, str(Path(__file__).resolve().parent))
from package_list import list_problems  # noqa: E402


def run(*command: str) -> str:
    result = subprocess.run(command, capture_output=True, text=True, check=False)
    if result.returncode != 0:
        raise RuntimeError(f"{' '.join(command)}: {result.stderr.strip()}")
    return result.stdout


def preset_options(preset: str) -> dict:
    """The options of one preset in export_presets.cfg, as text values."""
    text = Path("export_presets.cfg").read_text(encoding="utf-8")
    sections = re.split(r"^\[(.+)\]$", text, flags=re.MULTILINE)
    section_of = {}
    for name, body in zip(sections[1::2], sections[2::2]):
        section_of[name] = dict(re.findall(r'^([\w/.-]+)=(.*)$', body, flags=re.MULTILINE))
    for name, values in section_of.items():
        if values.get("name") == f'"{preset}"':
            return {k: v.strip('"') for k, v in section_of[name + ".options"].items()}
    raise SystemExit(f"No preset {preset} in export_presets.cfg")


def allowed_permissions(application_id: str) -> set:
    text = Path("docs/android/permissions.md").read_text(encoding="utf-8")
    section = text.split("## Allowed", 1)[1].split("\n## ", 1)[0]
    result = set()
    for row in section.splitlines():
        match = re.match(r"^\| `([^`]+)` \|", row)
        if match:
            result.add(match.group(1).replace("<application ID>", application_id))
    return result


class Manifest:
    """The values that RV-01 and RV-02 read, from either kind of package."""

    def __init__(self) -> None:
        self.package = ""
        self.min_sdk = ""
        self.target_sdk = ""
        self.category = ""
        self.orientation = ""
        self.allow_backup = ""
        self.debuggable = False
        self.permissions: set = set()


def apk_manifest(apk: str, report: list) -> Manifest:
    tools = Path(os.environ["ANDROID_HOME"]) / "build-tools" / BUILD_TOOLS
    aapt2 = str(tools / "aapt2")
    badging = run(aapt2, "dump", "badging", apk)
    tree = run(aapt2, "dump", "xmltree", "--file", "AndroidManifest.xml", apk)
    permissions = run(aapt2, "dump", "permissions", apk)
    report += ["## aapt2 dump badging", badging, "## aapt2 dump xmltree", tree]
    report += ["## aapt2 dump permissions", permissions]
    manifest = Manifest()
    manifest.package = _find(r"package: name='([^']+)'", badging)
    # aapt2 writes sdkVersion or minSdkVersion, depending on its version; the manifest decides.
    manifest.min_sdk = _attribute(tree, "minSdkVersion") or _find(
        r"\b(?:min)?[sS]dkVersion:'(\d+)'", badging
    )
    manifest.target_sdk = _find(r"targetSdkVersion:'(\d+)'", badging)
    manifest.debuggable = "application-debuggable" in badging
    manifest.category = _attribute(tree, "appCategory")
    manifest.orientation = _attribute(tree, "screenOrientation")
    manifest.allow_backup = _attribute(tree, "allowBackup")
    manifest.permissions = set(re.findall(r"uses-permission: name='([^']+)'", permissions))
    return manifest


def aab_manifest(aab: str, report: list) -> Manifest:
    bundletool = ["java", "-jar", os.environ["BUNDLETOOL"]]
    text = run(*bundletool, "dump", "manifest", f"--bundle={aab}")
    report += ["## bundletool dump manifest", text]
    root = ElementTree.fromstring(text)
    application = root.find("application")
    activity = root.find(".//activity")
    sdk = root.find("uses-sdk")
    manifest = Manifest()
    manifest.package = root.get("package", "")
    manifest.min_sdk = sdk.get(ANDROID_NS + "minSdkVersion", "") if sdk is not None else ""
    manifest.target_sdk = sdk.get(ANDROID_NS + "targetSdkVersion", "") if sdk is not None else ""
    if application is not None:
        manifest.category = application.get(ANDROID_NS + "appCategory", "")
        manifest.allow_backup = application.get(ANDROID_NS + "allowBackup", "")
        manifest.debuggable = application.get(ANDROID_NS + "debuggable", "false") == "true"
    if activity is not None:
        manifest.orientation = activity.get(ANDROID_NS + "screenOrientation", "")
    manifest.permissions = {
        element.get(ANDROID_NS + "name", "") for element in root.iter("uses-permission")
    }
    return manifest


def _find(pattern: str, text: str) -> str:
    match = re.search(pattern, text)
    return match.group(1) if match else ""


def _attribute(tree: str, name: str) -> str:
    """The value of an attribute in aapt2's xmltree: a number, true/false, or a quoted word."""
    match = re.search(rf"android:{name}\(0x[0-9a-f]+\)=(?:\(type 0x[0-9a-f]+\))?(\S+)", tree)
    if not match:
        return ""
    value = match.group(1).strip('"')
    return str(int(value, 16)) if value.startswith("0x") else value


def same(value: str, *accepted: object) -> bool:
    return value.lower() in {str(item).lower() for item in accepted}


def main() -> int:
    if len(sys.argv) != 4:
        print(__doc__)
        return 2
    package, preset, report_path = sys.argv[1:]
    options = preset_options(preset)
    bundle = package.endswith(".aab")
    report: list = []
    manifest = aab_manifest(package, report) if bundle else apk_manifest(package, report)
    debug = preset in DEBUG_PRESETS
    allowed = allowed_permissions(options["package/unique_name"])
    checks = [
        ("RV-01 application ID", manifest.package == options["package/unique_name"]),
        ("RV-01 minimum SDK 24", manifest.min_sdk == options["gradle_build/min_sdk"] == "24"),
        ("RV-01 target SDK 36", manifest.target_sdk == options["gradle_build/target_sdk"] == "36"),
        ("RV-01 category game", same(manifest.category, GAME_CATEGORY, "game")),
        ("RV-01 portrait", same(manifest.orientation, PORTRAIT, "portrait")),
        ("RV-01 no backup", same(manifest.allow_backup, 0, "false")),
        ("RV-01 debuggable only in a debug preset", manifest.debuggable == debug),
        ("RV-02 permissions equal the allowed list", manifest.permissions == allowed),
    ]
    extra = sorted(manifest.permissions - allowed)
    missing = sorted(allowed - manifest.permissions)
    names = zipfile.ZipFile(package).namelist()
    problems = list_problems(set(names), "base/assets/" if bundle else "assets/")
    checks.append(("RV-03 files", not problems))
    size = Path(package).stat().st_size
    if bundle:
        bundletool = ["java", "-jar", os.environ["BUNDLETOOL"]]
        try:
            run(*bundletool, "validate", f"--bundle={package}")
            checks.append(("RV-19 valid bundle", True))
        except RuntimeError as error:
            report.append(str(error))
            checks.append(("RV-19 valid bundle", False))
        config = run(*bundletool, "dump", "config", f"--bundle={package}")
        report += ["## bundletool dump config", config]
        checks.append(("16 KB pages", "PAGE_ALIGNMENT_16K" in config))
        apks = package + ".apks"
        run(*bundletool, "build-apks", f"--bundle={package}", f"--output={apks}", "--overwrite")
        sizes = run(*bundletool, "get-size", "total", f"--apks={apks}")
        Path(apks).unlink(missing_ok=True)
        report += ["## bundletool get-size total", sizes]
        numbers = [int(n) for n in re.findall(r"\b(\d{4,})\b", sizes)]
        size = max(numbers) if numbers else size
    else:
        zipalign = Path(os.environ["ANDROID_HOME"]) / "build-tools" / BUILD_TOOLS / "zipalign"
        aligned = subprocess.run(
            [str(zipalign), "-c", "-P", "16", "-v", "4", package], capture_output=True, text=True
        )
        report += ["## zipalign -c -P 16 -v 4", aligned.stdout[-2000:]]
        checks.append(("16 KB pages", aligned.returncode == 0))
    checks.append(("RV-04 size below 200 MB", size < SIZE_LIMIT))

    lines = []
    for name, passed in checks:
        lines.append(f"{'passed' if passed else 'FAILED'}  {name}")
    if extra or missing:
        lines.append(f"        permissions not allowed: {extra}; allowed but absent: {missing}")
    lines += [f"        {problem}" for problem in problems]
    lines.append(f"        size {size / 1024 / 1024:.1f} MB (aim 80 MB or less)")
    if size > SIZE_AIM:
        lines.append("        note: above the aim of 80 MB")
    lines.append("        permissions: " + ", ".join(sorted(manifest.permissions)))
    lines.append(f"        minimum {manifest.min_sdk}, target {manifest.target_sdk}")
    print("\n".join(lines))
    with open(report_path, "a", encoding="utf-8") as report_file:
        report_file.write("\n".join(["## Examination"] + lines + [""] + report) + "\n")
    return 0 if all(passed for _, passed in checks) else 1


if __name__ == "__main__":
    sys.exit(main())
