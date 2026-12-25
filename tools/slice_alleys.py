#!/usr/bin/env python3
"""Cut Robb's two painted sheets of Cinder Ward's alleys into textures. A few of
the pieces belong to Ward-7.

    python3 tools/slice_alleys.py      (needs Pillow, numpy and scipy)

    art_source/tilesets/alleys/alleys_surfaces.png   walls, floors and roofs
    art_source/tilesets/alleys/alleys_props.png      screens, train, signs, chalk

Writes assets/textures/cinder_side/ and assets/textures/ward7/, with the sizes in
their pieces.json. After changing a size, run the Blender builds that use the piece
again (grep for its name in tools/blender/).
"""
import json

import numpy as np
from PIL import Image

from slice_mission_sets import ROOT, find_pieces, shrink, tile, trim
from slice_ui import key_out

SHEETS = ROOT / "art_source/tilesets/alleys"
SIDE, WARD7 = "cinder_side", "ward7"

# In reading order: name, folder, size in wall pixels (20 to a metre), density, rim cut off, fade at the seam,
# gain (one for all, or red, green and blue)
SURFACES = [
    ("char_planks", SIDE, (48, 48), 2, 0.005, 2, 1.0), ("dojo_planks", SIDE, (40, 40), 2, 0.005, 3, 0.95),
    ("tatami", SIDE, (40, 40), 2, 0.0, 1, 0.85), ("plaster_old", SIDE, (64, 64), 2, 0.02, 8, 0.62),
    ("roof_tiles", SIDE, (40, 40), 2, 0.0, 2, 1.1), ("train_panel", SIDE, (48, 48), 2, 0.0, 2, 1.25),
    ("dark_boards", WARD7, (64, 64), 1, 0.005, 3, (1.0, 1.25, 1.1))]
# name, folder, box on a sheet 2576 pixels wide, height, density. Heights of the
# alley pieces are in panel pixels (40 to a metre), Ward-7's in wall pixels (20).
PROPS = [
    ("shoji_lit", SIDE, (282, 92, 467, 510), 128, 2),
    ("shoji_torn", SIDE, (730, 92, 934, 510), 128, 2), ("shoji_torn_2", SIDE, (926, 92, 1114, 510), 128, 2), ("shoji_torn_3", SIDE, (1106, 92, 1307, 510), 128, 2),
    ("train_door", SIDE, (1385, 85, 1885, 515), 92, 2), ("train_window", SIDE, (1950, 85, 2485, 400), 50, 2),
    ("long_scroll", SIDE, (70, 560, 360, 1352), 102, 2), ("chalk_kids", SIDE, (395, 660, 1310, 910), 50, 4),
    ("row_sign", SIDE, (1385, 553, 1545, 980), 84, 2), ("laundry_sign", SIDE, (1825, 558, 2475, 745), 24, 2), ("market_sign", SIDE, (1628, 792, 2498, 968), 24, 2),
    ("big_dish", WARD7, (412, 972, 762, 1375), 92, 4), ("pen_bars", WARD7, (842, 1040, 1424, 1374), 38, 4)]


def chalk(img):
    """Chalk lines are too thin and pale for the usual background removal: take
    the green out of each pixel by how much chalk it holds."""
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    much = np.clip(np.maximum(a[..., 0], a[..., 2]) / 235.0, 0, 1)
    safe = np.maximum(much, 0.05)
    out = np.stack([a[..., 0] / safe, (a[..., 1] - (1 - much) * 255) / safe, a[..., 2] / safe, (much > 0.4) * 255], -1)
    return np.clip(out, 0, 255).astype(np.uint8)


def main():
    sizes = {}
    for folder in (SIDE, WARD7):
        path = ROOT / "assets/textures" / folder / "pieces.json"
        sizes[folder] = json.loads(path.read_text()) if path.exists() else {}

    def note(name, folder, img, density):
        img.save(ROOT / "assets/textures" / folder / f"{name}.png")
        sizes[folder][name] = {"size": [img.width * 2 // density, img.height * 2 // density]}
        if density != 1:
            sizes[folder][name]["density"] = density

    tiles = find_pieces(SHEETS / "alleys_surfaces.png", [4, 4])
    for a, (name, folder, (w, h), density, crop, join, gain) in zip(tiles, SURFACES):
        note(name, folder, Image.fromarray(tile(a, (w * density, h * density), crop, join, gain)).convert("RGB"), density)
    # The roof windows of Ward-7 are lower than the painting: four of its six rows of panes.
    glass = tiles[7]
    h = glass.shape[0]
    note("sawtooth_glass", WARD7, shrink(glass[int(h * 0.165):int(h * 0.835)], (64 * 4, 43 * 4)), 4)

    sheet = Image.open(SHEETS / "alleys_props.png")
    k = sheet.width / 2576
    a = np.array(key_out(sheet))
    for name, folder, box, height, density in PROPS:
        x0, y0, x1, y1 = (round(v * k) for v in box)
        part = trim(chalk(sheet.crop((x0, y0, x1, y1))) if name == "chalk_kids" else a[y0:y1, x0:x1])
        width = round(height * part.shape[1] / part.shape[0])
        note(name, folder, shrink(part, (width * density, height * density)), density)
    # A paper window of the oath hall, used as a wall that repeats, so the one torn pane
    # becomes a copy of the pane above it.
    px0, px1, py0, py1, up = (round(v * k) for v in (2192, 2270, 1197, 1276, 82))
    a[py0:py1, px0:px1] = a[py0 - up:py1 - up, px0:px1]
    x0, y0, x1, y1 = (round(v * k) for v in (2093, 1010, 2460, 1379))
    window = np.array(shrink(trim(a[y0:y1, x0:x1]), (48, 48)))
    note("shoji", WARD7, Image.fromarray(window).convert("RGB"), 1)

    for folder, pieces in sizes.items():
        (ROOT / "assets/textures" / folder / "pieces.json").write_text(json.dumps(pieces, indent=1) + "\n")
    print(f"{len(SURFACES) + 1} walls and floors and {len(PROPS) + 1} props")


if __name__ == "__main__":
    main()
