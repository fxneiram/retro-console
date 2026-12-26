#!/usr/bin/env python3
"""Draws the game icons of docs/design/visual-system.md#game-icons-and-art.

Each icon is 480 x 480 px, opaque, on `surface`, drawn from cells of 8 px (a grid of
60 x 60) in at most three tokens, without text. Written to games/<id>/icon.png.

Only the Python standard library is used, so the output is the same on any
computer. Run from the repository root:
python3 source_assets/images/generate_game_icons.py
"""

import struct
import sys
import zlib
from pathlib import Path

GRID = 60
CELL_PX = 8
# Tokens of docs/design/visual-system.md#colour-tokens.
SURFACE = (0x16, 0x1B, 0x2E)
LINE = (0x97, 0xA3, 0xCE)
AMBER = (0xFF, 0xC2, 0x4B)
INK = (0x0B, 0x0E, 0x1A)
DANGER = (0xFF, 0xB3, 0xA9)


def write_png(path: Path, cells: list) -> None:
    size = GRID * CELL_PX
    rows = bytearray()
    for y in range(size):
        rows.append(0)
        for x in range(size):
            rows.extend(cells[y // CELL_PX][x // CELL_PX])

    def chunk(kind: bytes, data: bytes) -> bytes:
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    header = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
    data += chunk(b"IDAT", zlib.compress(bytes(rows), 9)) + chunk(b"IEND", b"")
    path.write_bytes(data)


def square(cells: list, cx: int, cy: int, side: int, colour: tuple) -> None:
    for y in range(cy - side // 2, cy - side // 2 + side):
        for x in range(cx - side // 2, cx - side // 2 + side):
            cells[y][x] = colour


def inside(px: float, py: float, cx: float, cy: float, half: float) -> bool:
    """Inside a triangle pointing up, 2 x half wide and high, centred at cx, cy."""
    top = cy - half
    bottom = cy + half
    if py < top or py > bottom:
        return False
    spread = (py - top) / (2 * half) * half
    return cx - spread <= px <= cx + spread


def triangle(cells: list, cx: int, cy: int, side: int, line: int, colour: tuple) -> None:
    half = side / 2
    for y in range(GRID):
        for x in range(GRID):
            px, py = x + 0.5, y + 0.5
            outer = inside(px, py, cx, cy, half)
            # The inner triangle shares the centre of gravity, inset by the line.
            inner = inside(px, py, cx, cy + line / 2, half - 1.5 * line)
            if outer and not inner:
                cells[y][x] = colour


def reflex_grid() -> list:
    """A 3 x 3 grid of small squares; one large target and one decoy outline."""
    cells = [[SURFACE] * GRID for _ in range(GRID)]
    centres = (14, 30, 46)
    for cy in centres:
        for cx in centres:
            if (cx, cy) not in ((14, 14), (46, 46)):
                square(cells, cx, cy, 2, LINE)
    square(cells, 14, 14, 18, AMBER)
    square(cells, 14, 14, 6, INK)
    triangle(cells, 46, 46, 18, 2, DANGER)
    return cells


ICONS = {"reflex_grid": reflex_grid}


def main() -> int:
    root = Path(__file__).resolve().parents[2]
    for game, draw in ICONS.items():
        write_png(root / "games" / game / "icon.png", draw())
    return 0


if __name__ == "__main__":
    sys.exit(main())
