#!/usr/bin/env python3
"""Draws the symbols and the dashed outline of docs/design/visual-system.md.

Symbols: a 16 x 16 grid of cells, one colour, square ends, written as white
128 x 128 px PNG files with transparency into shared/icons/.
Dashed outline: a nine-patch image for the disabled buttons, in the tokens
`surface` (fill) and `disabled` (dashes), written to shared/theme/.

Only the Python standard library is used, so the output is the same on any
computer. Run from the repository root: python3 source_assets/images/generate_images.py
"""

import struct
import sys
import zlib
from pathlib import Path

GRID = 16
CELL_PX = 8
WHITE = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)
# Tokens of docs/design/visual-system.md#colour-tokens.
SURFACE = (0x16, 0x1B, 0x2E, 255)
DISABLED = (0xA3, 0xAA, 0xC4, 255)


def write_png(path: Path, width: int, height: int, pixel) -> None:
    rows = bytearray()
    for y in range(height):
        rows.append(0)
        for x in range(width):
            rows.extend(pixel(x, y))

    def chunk(kind: bytes, data: bytes) -> bytes:
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
    data += chunk(b"IDAT", zlib.compress(bytes(rows), 9)) + chunk(b"IEND", b"")
    path.write_bytes(data)


def grid() -> list:
    return [[False] * GRID for _ in range(GRID)]


def fill(cells: list, x0: int, y0: int, x1: int, y1: int, value: bool = True) -> None:
    """Fills the cells from (x0, y0) to (x1, y1), both included."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            cells[y][x] = value


def settings() -> list:
    cells = grid()
    for bar_y, knob_x in ((2, 9), (7, 3), (12, 7)):
        fill(cells, 1, bar_y, 14, bar_y + 1)
        fill(cells, knob_x, bar_y - 1, knob_x + 3, bar_y + 2)
    return cells


def pause() -> list:
    cells = grid()
    fill(cells, 3, 2, 6, 13)
    fill(cells, 9, 2, 12, 13)
    return cells


def library() -> list:
    cells = grid()
    for x, y in ((2, 2), (9, 2), (2, 9), (9, 9)):
        fill(cells, x, y, x + 4, y + 4)
    return cells


def close() -> list:
    cells = grid()
    for y in range(2, 14):
        for x in range(2, 14):
            if abs(x - y) <= 1 or abs(x + y - 15) <= 1:
                cells[y][x] = True
    return cells


def triangle_right(cells: list, x0: int, x1: int, y0: int, y1: int) -> None:
    """A solid triangle with its base at column x0 and its point at column x1."""
    steps = x1 - x0
    for x in range(x0, x1 + 1):
        inset = round((x - x0) * ((y1 - y0) / 2 - 0.5) / steps)
        fill(cells, x, y0 + inset, x, y1 - inset)


def mirror(cells: list) -> list:
    return [list(reversed(row)) for row in cells]


def next_symbol() -> list:
    cells = grid()
    triangle_right(cells, 4, 11, 1, 14)
    return cells


def last_played() -> list:
    cells = grid()
    fill(cells, 1, 1, 14, 2)
    fill(cells, 1, 13, 14, 14)
    fill(cells, 1, 1, 2, 14)
    fill(cells, 13, 1, 14, 14)
    triangle_right(cells, 5, 10, 4, 11)
    return cells


def new_record() -> list:
    cells = grid()
    for x in range(1, 15):
        top = int(abs(x - 7.5)) + 1
        fill(cells, x, top, x, top + 2)
    fill(cells, 2, 12, 13, 13)
    return cells


def warning() -> list:
    cells = grid()
    for y in range(1, 15):
        half = (y - 0.5) * 8 / 14
        for x in range(GRID):
            if abs(x + 0.5 - 8) <= half:
                cells[y][x] = True
    fill(cells, 7, 5, 8, 9, False)
    fill(cells, 7, 11, 8, 12, False)
    return cells


SYMBOLS = {
    "settings": settings,
    "pause": pause,
    "library": library,
    "close": close,
    "previous": lambda: mirror(next_symbol()),
    "next": next_symbol,
    "last_played": last_played,
    "new_record": new_record,
    "warning": warning,
}

# Dashed outline: 32 px square, nine-patch margins of 8 px, line 4 px. Each edge
# carries one dash of 8 px in its middle 16 px, so tiling keeps 8 on, 8 off.
OUTLINE_PX = 32
LINE_PX = 4
MARGIN_PX = 8


def outline_pixel(x: int, y: int) -> tuple:
    border = x < LINE_PX or y < LINE_PX or x >= OUTLINE_PX - LINE_PX or y >= OUTLINE_PX - LINE_PX
    if not border:
        return SURFACE
    along = y if x < LINE_PX or x >= OUTLINE_PX - LINE_PX else x
    in_corner = along < MARGIN_PX or along >= OUTLINE_PX - MARGIN_PX
    in_dash = 12 <= along < 20
    return DISABLED if in_corner or in_dash else CLEAR


def main() -> int:
    root = Path(__file__).resolve().parents[2]
    icons = root / "shared" / "icons"
    icons.mkdir(parents=True, exist_ok=True)
    size = GRID * CELL_PX
    for name, draw in SYMBOLS.items():
        cells = draw()
        write_png(
            icons / f"{name}.png",
            size,
            size,
            lambda x, y, c=cells: WHITE if c[y // CELL_PX][x // CELL_PX] else CLEAR,
        )
    theme = root / "shared" / "theme"
    theme.mkdir(parents=True, exist_ok=True)
    write_png(theme / "dashed_outline.png", OUTLINE_PX, OUTLINE_PX, outline_pixel)
    return 0


if __name__ == "__main__":
    sys.exit(main())
