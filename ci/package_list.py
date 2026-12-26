#!/usr/bin/env python3
"""TC-CHK-19: reads the file list of an exported project data file.

Usage: python3 -I ci/package_list.py <file>.zip
Run from the repository root by ci/check.sh (step 6). ci/examine_package.py uses
list_problems for the project data inside an APK or a bundle (RV-03).
Fails if the list contains a forbidden folder, or misses credits.txt, or the
definition or the scene of a line of GameList. An exported text resource may be
stored under its own name or as <name>.remap.
"""

import re
import sys
import zipfile
from pathlib import Path

FORBIDDEN = ("tests/", "addons/gut/", "addons/app_export/", "docs/", "ci/", "source_assets/")
REQUIRED = ("shell/credits/credits.txt",)


def game_files() -> list:
    """The definition and the scene of every line of GameList, as paths without res://."""
    root = Path.cwd()
    game_list = (root / "games" / "game_list.gd").read_text(encoding="utf-8")
    definitions = re.findall(r'"res://([^"]+\.tres)"', game_list)
    result = []
    for definition in definitions:
        result.append(definition)
        text = (root / definition).read_text(encoding="utf-8")
        scene = re.search(r'^scene_path = "res://([^"]+)"', text, re.MULTILINE)
        result.append(scene.group(1) if scene else f"<no scene_path in {definition}>")
    return result


def list_problems(names: set, prefix: str = "") -> list:
    """Problems of a file list; prefix is the folder of the project data in a package."""
    problems = []
    for name in sorted(names):
        if name.startswith(prefix) and name[len(prefix):].startswith(FORBIDDEN):
            problems.append(f"forbidden: {name}")
    games = game_files()
    if not games:
        problems.append("GameList names no definition")
    for path in REQUIRED + tuple(games):
        if prefix + path not in names and prefix + path + ".remap" not in names:
            problems.append(f"missing: {prefix}{path}")
    return problems


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    names = set(zipfile.ZipFile(sys.argv[1]).namelist())
    problems = list_problems(names)
    for problem in problems:
        print(problem)
    games = len(game_files()) // 2
    print(f"{len(names)} files, {games} games: " + ("FAILED" if problems else "passed"))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
