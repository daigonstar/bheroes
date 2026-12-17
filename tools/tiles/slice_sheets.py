#!/usr/bin/env python3
"""Cut the Cinder Ward tile sheets into game-ready atlases.

The sheets in art_source/tilesets/cinder_ward/ are drawn at 2 source pixels
per art pixel, so halving them matches the heroes' pixel size. This:
  - halves each sheet and makes alpha hard-edged (painted halos are dropped,
    the game adds its own glow),
  - removes the stray specks left by background removal,
  - drops the guide lines / gutters between cells,
  - writes assets/tilesets/cinder_ward/<sheet>.png with every cell packed on
    an even grid, so neighbouring cells join without a gap.

Cells are addressed as sheet:col,row. Cell sizes are in atlas.json.
Run:  python3 tools/tiles/slice_sheets.py      (needs Pillow)
"""
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art_source/tilesets/cinder_ward"
OUT = ROOT / "assets/tilesets/cinder_ward"
MIN_SPECK = 14  # art pixels; smaller islands are keying noise


def even(n, pitch, first, size):
    return [(round(first + i * pitch), size) for i in range(n)]


# Column and row starts with their size, in source pixels.
SHEETS = {
    "street": (even(16, 170.05, 2, 166), even(8, 191.3, 2, 188)),
    "yard": (even(9, 233.7, 8, 218), [(0, 212), (219, 212), (441, 212), (664, 212), (883, 212), (1102, 212), (1322, 212), (1540, 212)]),
    "tunnel": (even(8, 257.2, 0, 246),
               [(0, 246), (258, 246), (520, 242), (772, 246), (1028, 190), (1228, 206), (1444, 196), (1650, 198), (1858, 190)]),
    "rooftop": (even(8, 256.1, 0, 252), even(8, 256.1, 0, 252)),
}


# Wire mesh is half see-through once halved, so it needs a gentler cut.
MESH = {
    "street": {(c, r) for r in (4, 5) for c in (8, 9, 10, 11, 14, 15)} | {(4, 7), (5, 7)},
    "yard": {(c, 3) for c in range(5)} | {(c, 4) for c in range(3)},
    "tunnel": {(c, 3) for c in range(4)},
    "rooftop": {(c, 2) for c in range(8)} | {(c, 5) for c in range(4)},
}


def clean(img, mesh=False):
    w, h = img.size
    px = img.load()
    cut, min_speck = (75, 5) if mesh else (140, MIN_SPECK)
    solid = [[px[x, y][3] >= cut for x in range(w)] for y in range(h)]
    seen = [[False] * w for _ in range(h)]
    for sy in range(h):
        for sx in range(w):
            if seen[sy][sx] or not solid[sy][sx]:
                continue
            stack, island = [(sx, sy)], []
            seen[sy][sx] = True
            while stack:
                x, y = stack.pop()
                island.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and solid[ny][nx] and not seen[ny][nx]:
                        seen[ny][nx] = True
                        stack.append((nx, ny))
            if len(island) < min_speck:
                for x, y in island:
                    solid[y][x] = False
    for y in range(h):
        for x in range(w):
            r, g, b, _ = px[x, y]
            px[x, y] = (r, g, b, 255) if solid[y][x] else (0, 0, 0, 0)
    return img


def halve(img):
    """2x2 box filter weighted by alpha, so keyed-out pixels don't bleed in."""
    return img.convert("RGBa").resize((img.width // 2, img.height // 2), Image.BOX).convert("RGBA")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    info = {}
    for name, (cols, rows) in SHEETS.items():
        src = Image.open(SRC / f"{name}.png").convert("RGBA")
        cw, ch = cols[0][1] // 2, max(s for _, s in rows) // 2
        atlas = Image.new("RGBA", (cw * len(cols), ch * len(rows)))
        for r, (y, sh) in enumerate(rows):
            for c, (x, sw) in enumerate(cols):
                cell = clean(halve(src.crop((x, y, x + sw, y + sh))), (c, r) in MESH[name])
                atlas.paste(cell, (c * cw, r * ch))
        atlas.save(OUT / f"{name}.png", optimize=True)
        info[name] = {"cell": [cw, ch], "row_heights": [s // 2 for _, s in rows]}
        print(name, atlas.size, info[name])
    (OUT / "atlas.json").write_text(json.dumps(info, indent=2) + "\n")


if __name__ == "__main__":
    main()
