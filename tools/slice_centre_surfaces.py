#!/usr/bin/env python3
"""Slice Robb's City Centre surfaces sheet into the ward's tiling textures.

The sheet, art_source/tilesets/centre/surfaces_sheet.png, holds twelve tiles
(docs/centre_art_prompts.md, sheet 5), drawn at about 4.6 sheet pixels to one
art pixel. Each one is trimmed of its rough edge, scaled down to 96 art pixels
and saved over the stand-in of the same name in assets/textures/centre/.

    python3 tools/slice_centre_surfaces.py      (needs Pillow and numpy)

Nothing in Blender needs rebuilding: the 3D sets look textures up by name, and
one texture pixel is always 0.05 m.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SHEET = ROOT / "art_source/tilesets/centre/surfaces_sheet.png"
OUT = ROOT / "assets/textures/centre"
SIZE = 96  # art pixels across one tile
LEFT = (170, 816, 1463, 2110)  # where the columns and rows start on the sheet
TOP = (72, 546, 1021)
W, H = 440, 438

# name: (column, row, level, width used). Level turns the pale tiles down: the
# ward's lamps bleach anything near white. The glass towers have a post on both
# sides, so the last few pixels are left off or it would be drawn twice.
TILES = {
    "tower_blue": (0, 0, 1.0, W - 8), "tower_violet": (1, 0, 1.0, W - 8),
    "tower_white": (2, 0, 0.6, W), "pale_stone": (3, 0, 0.7, W),
    "light_paving": (0, 1, 0.58, W), "wet_road": (1, 1, 0.8, W),
    "clinic_tile": (2, 1, 0.88, W), "clinic_floor": (3, 1, 0.86, W),
    "ward_panel": (0, 2, 1.0, W), "loom_weave": (1, 2, 1.0, W),
    "back_brick": (2, 2, 1.25, W), "station_tile": (3, 2, 0.88, W),
}
# Tiles whose edges don't quite meet: the last few pixels are scattered into the first.
SOFTEN = {"wet_road": 14}


def soften(a, k):
    """Overlap opposite edges by k pixels, mixed pixel by pixel so nothing blurs."""
    rng = np.random.default_rng(5)
    for _ in range(2):  # sides, then top and bottom
        n = a.shape[1]
        take_end = rng.random((a.shape[0], k)) > (np.arange(k) + 1) / (k + 1)
        out = a[:, :n - k].copy()
        out[:, :k][take_end] = a[:, n - k:][take_end]
        a = out.transpose(1, 0, 2)
    return a


def main():
    sheet = Image.open(SHEET).convert("RGB")
    pieces = json.loads((OUT / "pieces.json").read_text())
    for name, (col, row, level, width) in TILES.items():
        x, y = LEFT[col], TOP[row]
        art = sheet.crop((x, y, x + width, y + H)).resize((SIZE, SIZE), Image.Resampling.BOX)
        a = np.clip(np.asarray(art) * level, 0, 255).astype(np.uint8)
        if name in SOFTEN:
            a = soften(a, SOFTEN[name])
        img = Image.fromarray(a).quantize(48, dither=Image.Dither.NONE).convert("RGBA")
        img.save(OUT / f"{name}.png")
        pieces[name] = {"size": [img.width * 2, img.height * 2]}  # pieces.json stores 2x sizes
    (OUT / "pieces.json").write_text(json.dumps(pieces, indent=1) + "\n")
    print(f"{len(TILES)} tiles in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
