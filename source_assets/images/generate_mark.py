#!/usr/bin/env python3
"""Draws the mark of docs/product/store-and-ip.md#the-mark.

One bitmap of 11 x 8 cells in `amber`, written as the launcher icons and the boot
splash into shared/icons/app/. The store icon (icon_512.png) belongs to the
listing and is not written here. The mark is centred; an odd remainder goes to
the right and below. Edges are sharp.

Only the Python standard library is used, so the output is the same on any
computer. Run from the repository root: python3 source_assets/images/generate_mark.py
"""

import sys
from pathlib import Path

from generate_images import write_png

MARK = (
    "#####.####.",
    "#.....#...#",
    "#.....#...#",
    "####..####.",
    "...........",
    "#.....#.#..",
    "#.....#..#.",
    "#.....#...#",
)
# Tokens of docs/design/visual-system.md#colour-tokens.
AMBER = (0xFF, 0xC2, 0x4B, 255)
BG = (0x0B, 0x0E, 0x1A, 255)
WHITE = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)

# name: (width, height, cell px or 0 for no mark, mark colour, background)
FILES = {
    "launcher_192.png": (192, 192, 12, AMBER, BG),
    "launcher_foreground_432.png": (432, 432, 19, AMBER, CLEAR),
    "launcher_background_432.png": (432, 432, 0, AMBER, BG),
    "launcher_monochrome_432.png": (432, 432, 19, WHITE, CLEAR),
    "boot_splash.png": (720, 720, 28, AMBER, CLEAR),
}


def mark_pixel(width: int, height: int, cell: int, colour: tuple, background: tuple):
    columns, rows = len(MARK[0]), len(MARK)
    # An odd remainder goes to the right and below: the left and top margins round down.
    left = (width - columns * cell) // 2
    top = (height - rows * cell) // 2

    def pixel(x: int, y: int) -> tuple:
        if cell == 0:
            return background
        column, row = (x - left), (y - top)
        if 0 <= column < columns * cell and 0 <= row < rows * cell:
            if MARK[row // cell][column // cell] == "#":
                return colour
        return background

    return pixel


def main() -> int:
    root = Path(__file__).resolve().parents[2]
    out = root / "shared" / "icons" / "app"
    out.mkdir(parents=True, exist_ok=True)
    for name, (width, height, cell, colour, background) in FILES.items():
        write_png(out / name, width, height, mark_pixel(width, height, cell, colour, background))
    return 0


if __name__ == "__main__":
    sys.exit(main())
