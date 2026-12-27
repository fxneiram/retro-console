#!/usr/bin/env python3
"""Draws the game icons and game art of docs/design/visual-system.md#game-icons-and-art.

Each icon is 480 x 480 px, opaque, on `surface`, drawn from cells of 8 px (a grid of
60 x 60) in at most three tokens, without text. Written to games/<id>/icon.png.
Game art: the symbols of Memory Grid, games/memory_grid/symbols.png, white on
transparent, one pixel per cell (docs/games/memory-grid.md#symbols).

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
CYAN = (0x5C, 0xE1, 0xE6)
TEXT = (0xF4, 0xF1, 0xE4)
GOOD = (0x8B, 0xE7, 0x9A)


def encode_png(width: int, height: int, colour_type: int, pixel) -> bytes:
    rows = bytearray()
    for y in range(height):
        rows.append(0)
        for x in range(width):
            rows.extend(pixel(x, y))

    def chunk(kind: bytes, data: bytes) -> bytes:
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    header = struct.pack(">IIBBBBB", width, height, 8, colour_type, 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
    return data + chunk(b"IDAT", zlib.compress(bytes(rows), 9)) + chunk(b"IEND", b"")


def write_png(path: Path, cells: list) -> None:
    size = GRID * CELL_PX
    path.write_bytes(encode_png(size, size, 2, lambda x, y: cells[y // CELL_PX][x // CELL_PX]))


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


# The 12 families of Memory Grid, 10 x 10 cells each.
FAMILIES = [
    ["##########"] * 10,
    ["....##....", "...####...", "..######..", ".########.", "##########",
     "##########", ".########.", "..######..", "...####...", "....##...."],
    ["##########", "##########", "...####...", "...####...", "...####...",
     "...####...", "...####...", "##########", "##########", "##########"],
    ["###....###", "###....###", "###....###", "##########", "##########",
     "##########", "##########", "###....###", "###....###", "###....###"],
    ["....##....", "...####...", "..######..", "##########", ".########.",
     ".########.", ".########.", ".########.", ".##....##.", ".##....##."],
    ["####......", "####......", "####......", "########..", "########..",
     "..########", "..########", "......####", "......####", "......####"],
    ["#..#..#..#", "#..#..#..#", "#..#..#..#", "##########", "##########",
     "##########", "##########", "..........", "..........", ".........."],
    ["...####...", "...####...", "...####...", "...####...", "...####...",
     "...####...", "##########", ".########.", "..######..", "....##...."],
    ["##........", "#######...", "##########", "##########", "##########",
     "#######...", "#######...", "##........", "##........", "##........"],
    [".......###", ".......###", ".......###", "..########", "..########",
     "..########", "..########", ".......###", ".......###", ".......###"],
    ["##########", "##########", ".########.", ".########.", "..######..",
     "..######..", "...####...", "....##....", "..######..", "..######.."],
    ["##.####.##", "#........#", "..........", "#..####..#", "#..####..#",
     "#..####..#", "#..####..#", "..........", "#........#", "##.####.##"],
]


def symbol_cell(symbol: int, x: int, y: int) -> bool:
    """Cell x, y of a symbol; the second of a family has a hole in rows and columns 3 to 6."""
    if symbol % 2 == 1 and 3 <= x <= 6 and 3 <= y <= 6:
        return False
    return FAMILIES[symbol // 2][y][x] == "#"


def symbols_pixel(x: int, y: int) -> tuple:
    symbol = 2 * (x // 10) + y // 10
    return (255, 255, 255, 255) if symbol_cell(symbol, x % 10, y % 10) else (0, 0, 0, 0)


def outline(cells: list, x0: int, y0: int, side: int, line: int, colour: tuple) -> None:
    for y in range(y0, y0 + side):
        for x in range(x0, x0 + side):
            border = x < x0 + line or y < y0 + line or x >= x0 + side - line or y >= y0 + side - line
            if border:
                cells[y][x] = colour


def memory_grid() -> list:
    """Four cards, two by two: two closed with an outline, two open with the diamond."""
    cells = [[SURFACE] * GRID for _ in range(GRID)]
    for index, (x0, y0) in enumerate(((6, 6), (32, 6), (6, 32), (32, 32))):
        if index in (0, 3):
            outline(cells, x0, y0, 22, 1, LINE)
        else:
            for y in range(20):
                for x in range(20):
                    if symbol_cell(2, x // 2, y // 2):
                        cells[y0 + 1 + y][x0 + 1 + x] = AMBER
    return cells


def pixel_runner() -> list:
    """The octagon between an obstacle on the floor and one from the ceiling."""
    cells = [[SURFACE] * GRID for _ in range(GRID)]
    for x in range(GRID):
        cells[12][x] = LINE
        cells[47][x] = LINE
    # Octagon of 14 x 14 cells, corners cut by 3, standing on the floor.
    x0, y0, side, cut = 23, 33, 14, 3
    for y in range(side):
        for x in range(side):
            corner = min(x, side - 1 - x) + min(y, side - 1 - y)
            if corner >= cut:
                cells[y0 + y][x0 + x] = CYAN
    # A low box with a tooth on the floor, a hanging box with a tooth from the ceiling.
    for y in range(40, 47):
        for x in range(44, 54):
            if y in (40, 46) or x in (44, 53):
                cells[y][x] = DANGER
    for i in range(4):
        for x in range(45 + i, 53 - i):
            cells[39 - i][x] = DANGER
    for y in range(13, 22):
        for x in range(6, 16):
            if y in (13, 21) or x in (6, 15):
                cells[y][x] = DANGER
    for i in range(4):
        for x in range(7 + i, 15 - i):
            cells[22 + i][x] = DANGER
    return cells


def number_merge() -> list:
    """A large square outline in the centre, joined by lines to four small squares."""
    cells = [[SURFACE] * GRID for _ in range(GRID)]
    for x in range(30 - 1, 30 + 1):
        for y in range(6, 54):
            cells[y][x] = LINE
            cells[x][y] = LINE
    outline(cells, 20, 20, 20, 2, AMBER)
    for y in range(22, 38):
        for x in range(22, 38):
            cells[y][x] = SURFACE
    for cx, cy in ((30, 8), (52, 30), (30, 52), (8, 30)):
        square(cells, cx, cy, 8, TEXT)
    return cells


def neon_dodge() -> list:
    """The circle with its core; shards from three sides point at it; the arena edge."""
    cells = [[SURFACE] * GRID for _ in range(GRID)]
    outline(cells, 4, 4, 52, 1, LINE)
    for y in range(GRID):
        for x in range(GRID):
            if (x - 29.5) ** 2 + (y - 29.5) ** 2 <= 7.5 ** 2:
                cells[y][x] = CYAN
    square(cells, 30, 30, 4, INK)
    # Shards: boxes of 6 cells with a tooth towards the circle, from the top, right, left.
    for (cx, cy, dx, dy) in ((30, 11, 0, 1), (48, 30, -1, 0), (12, 30, 1, 0)):
        for y in range(cy - 3, cy + 3):
            for x in range(cx - 3, cx + 3):
                if x in (cx - 3, cx + 2) or y in (cy - 3, cy + 2):
                    cells[y][x] = DANGER
        for i in range(3):
            for j in range(-2 + i, 2 - i):
                if dy:
                    cells[cy + 3 + i][cx + j] = DANGER
                else:
                    cells[cy + j][cx + dx * (3 + i) - (1 if dx < 0 else 0)] = DANGER
    return cells


def kite_gates() -> list:
    """The kite with its cross between the two blocks of a gate; ceiling and ground."""
    cells = [[SURFACE] * GRID for _ in range(GRID)]
    for x in range(GRID):
        cells[6][x] = LINE
        cells[53][x] = LINE
    # Gate blocks on the right, with the gap between rows 22 and 38.
    for (y0, y1) in ((7, 22), (38, 53)):
        for y in range(y0, y1):
            for x in range(36, 48):
                if x in (36, 47) or y in (y0, y1 - 1):
                    cells[y][x] = DANGER
    # Kite: a diamond 14 wide and 16 high around (20, 30), with a dark cross.
    for y in range(GRID):
        for x in range(GRID):
            if abs(x - 20) / 7.0 + abs(y - 30) / 8.0 <= 1.0:
                cells[y][x] = CYAN
    for y in range(24, 37):
        cells[y][20] = INK
    for x in range(15, 26):
        cells[30][x] = INK
    for i, (x, y) in enumerate(((16, 40), (13, 43), (10, 46))):
        square(cells, x, y, 2, TEXT)
    return cells


def fuel_lane() -> list:
    """Road edges and a dashed lane line; the player's car, a can ahead of it and a car
    in the other lane."""
    cells = [[SURFACE] * GRID for _ in range(GRID)]
    for y in range(GRID):
        cells[y][8] = LINE
        cells[y][51] = LINE
        if y % 8 < 4:
            cells[y][30] = LINE
    # The player's car: a solid box 10 x 16 around (20, 44) with a dark windscreen.
    for y in range(36, 52):
        for x in range(15, 25):
            cells[y][x] = CYAN
    for x in range(17, 23):
        cells[39][x] = INK
    # A can ahead of it: a circle of 8 cells with a dark plus.
    for y in range(GRID):
        for x in range(GRID):
            if (x - 19.5) ** 2 + (y - 21.5) ** 2 <= 4.5 ** 2:
                cells[y][x] = GOOD
    for i in range(17, 23):
        cells[21][i] = INK
        cells[i - 17 + 19][19] = INK
    # A car in the other lane: an outlined box 10 x 16 around (40, 16).
    for y in range(8, 24):
        for x in range(35, 45):
            if x in (35, 36, 43, 44) or y in (8, 9, 22, 23):
                cells[y][x] = DANGER
    return cells


def double_slide() -> list:
    """A 2 x 2 corner of the board: two outlined tiles side by side with an arrow from
    one to the other, and a filled tile below."""
    cells = [[SURFACE] * GRID for _ in range(GRID)]
    for (x0, y0) in ((8, 8), (34, 8)):
        for y in range(y0, y0 + 18):
            for x in range(x0, x0 + 18):
                if x in (x0, x0 + 1, x0 + 16, x0 + 17) or y in (y0, y0 + 1, y0 + 16, y0 + 17):
                    cells[y][x] = CYAN
    # Arrow from the left tile towards the right one.
    for x in range(18, 33):
        cells[16][x] = LINE
        cells[17][x] = LINE
    for i in range(5):
        for dy in (0, 1):
            cells[16 - i + dy][32 - i] = LINE
            cells[17 + i - dy][32 - i] = LINE
    # A filled tile below the right one.
    for y in range(34, 52):
        for x in range(34, 52):
            cells[y][x] = GOOD
    # Empty cells as thin outlines.
    for y in range(34, 52):
        for x in range(8, 26):
            if x in (8, 25) or y in (34, 51):
                cells[y][x] = LINE
    return cells


ICONS = {
    "double_slide": double_slide,
    "fuel_lane": fuel_lane,
    "kite_gates": kite_gates,
    "neon_dodge": neon_dodge,
    "reflex_grid": reflex_grid,
    "memory_grid": memory_grid,
    "pixel_runner": pixel_runner,
    "number_merge": number_merge,
}


def main() -> int:
    root = Path(__file__).resolve().parents[2]
    for game, draw in ICONS.items():
        write_png(root / "games" / game / "icon.png", draw())
    for a in range(len(FAMILIES)):
        for b in range(a + 1, len(FAMILIES)):
            differ = sum(symbol_cell(2 * a, x, y) != symbol_cell(2 * b, x, y)
                         for x in range(10) for y in range(10))
            assert differ >= 22, (a, b, differ)
        holes = sum(symbol_cell(2 * a, x, y) != symbol_cell(2 * a + 1, x, y)
                    for x in range(10) for y in range(10))
        assert holes == 16, (a, holes)
    symbols = root / "games" / "memory_grid" / "symbols.png"
    symbols.write_bytes(encode_png(120, 20, 6, symbols_pixel))
    return 0


if __name__ == "__main__":
    sys.exit(main())
