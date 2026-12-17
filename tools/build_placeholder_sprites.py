#!/usr/bin/env python3
"""Build placeholder sprite sheets for the prototype from the Lodestone references.

The old Lodestone sheets pack frames of different sizes wherever they fit. The
game wants something simpler: one animation per row, every cell the same size,
and the character's feet at the same point in every cell. This script cuts the
old frames out with the rectangles in references/lodestone-beacon/frame-data/,
scales them down to the game's pixel size, and writes:

    assets/<kind>/<id>/sheet.png    uniform grid, one animation per row
    assets/<kind>/<id>/anims.json   cell size, foot anchor and animation table

The new, smoother sheets can skip this script entirely: draw them straight into
the same grid layout and write an anims.json by hand (see docs/prototype.md).

Usage: python3 tools/build_placeholder_sprites.py   (needs Pillow)
"""

import json
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REF = os.path.join(ROOT, "references", "lodestone-beacon")

# Hero sheets (games/sprites/<id>.png) all share the same row order:
# 0 idle(4)+walk(6), 1 light, 2 heavy, 3 special, 4 jump, 5 hurt/block,
# 6 air, 7 sweep, 8 special2, 9 super, 10 victory.
HERO_ANIMS = {
    # name: (source row, frame indices in that row, fps, loop)
    "idle": (0, [0, 1, 2, 3], 7, True),
    "run": (0, [4, 5, 6, 7, 8, 9], 12, True),
    "jump_squat": (4, [0], 30, False),
    "rise": (4, [1], 10, True),
    "apex": (4, [2], 10, True),
    "fall": (4, [3], 10, True),
    "land": (4, [4], 20, False),
    "light": (1, [0, 1, 2], 16, False),
    "heavy": (2, [0, 1, 2, 3], 12, False),
    "special": (3, [0, 1, 2, 3], 12, False),
    "block": (5, [0], 10, True),
    "hurt": (5, [1, 2], 10, False),
    "knockdown": (5, [3, 4], 8, False),
    "air": (6, [0, 1, 2], 14, False),
    "sweep": (7, [0, 1, 2, 3], 16, False),
    "special2": (8, [0, 1, 2, 3], 12, False),
    "super": (9, [0, 1, 2, 3, 4], 10, False),
    "victory": (10, [0, 1], 4, True),
}

# Streets enemy sheets: 0 walk(6), 1 attack(4), 2 attack again, 3 block/stagger/launched/KO.
TROOPER_ANIMS = {
    "idle": (0, [0], 6, True),
    "walk": (0, [0, 1, 2, 3, 4, 5], 10, True),
    "attack": (1, [0, 1, 2, 3], 10, False),
    "block": (3, [0], 10, True),
    "hurt": (3, [1], 10, False),
    "launched": (3, [2], 10, True),
    "ko": (3, [3], 10, True),
}

JOBS = [
    # (kind, id, source sheet, frame-data file, key in it, anims, scale)
    ("heroes", "renji", "games/sprites/renji.png", "streets_heroes.json", "renji", HERO_ANIMS, 0.5),
    ("heroes", "sakura", "games/sprites/sakura.png", "streets_heroes.json", "sakura", HERO_ANIMS, 0.5),
    ("enemies", "trooper", "games/streets/assets/enemies/s1_trooper.png", "streets_enemies.json", "s1_trooper", TROOPER_ANIMS, 0.4),
]

PAD = 2  # empty pixels around each frame inside its cell


def build(kind, char_id, sheet_path, data_file, key, anims, scale):
    src = Image.open(os.path.join(REF, sheet_path)).convert("RGBA")
    rows = json.load(open(os.path.join(REF, "frame-data", data_file)))[key]

    # Cut and scale every frame we use. Each frame is [x, y, w, h, foot_x];
    # the feet sit on the bottom edge of the rectangle.
    cut = {}
    for name, (row, idx, _fps, _loop) in anims.items():
        frames = []
        for i in idx:
            x, y, w, h, fx = rows[row][i]
            img = src.crop((x, y, x + w, y + h))
            sw, sh = max(1, round(w * scale)), max(1, round(h * scale))
            img = img.resize((sw, sh), Image.LANCZOS)
            # Clean up the soft alpha the resample leaves, so edges stay crisp.
            a = img.getchannel("A").point(lambda v: 255 if v >= 110 else 0)
            img.putalpha(a)
            frames.append((img, round(fx * scale)))
        cut[name] = frames

    # One cell size for the whole character, with the feet at the same spot.
    left = max(fx for fr in cut.values() for _img, fx in fr)
    right = max(img.width - fx for fr in cut.values() for img, fx in fr)
    height = max(img.height for fr in cut.values() for img, _fx in fr)
    anchor_x = left + PAD
    cell_w = left + right + PAD * 2
    cell_h = height + PAD * 2
    anchor_y = cell_h - PAD
    cols = max(len(fr) for fr in cut.values())

    out = Image.new("RGBA", (cell_w * cols, cell_h * len(cut)), (0, 0, 0, 0))
    table = {}
    for r, (name, frames) in enumerate(cut.items()):
        for c, (img, fx) in enumerate(frames):
            out.paste(img, (c * cell_w + anchor_x - fx, r * cell_h + anchor_y - img.height), img)
        _row, _idx, fps, loop = anims[name]
        table[name] = {"row": r, "frames": len(frames), "fps": fps, "loop": loop}

    dest = os.path.join(ROOT, "assets", kind, char_id)
    os.makedirs(dest, exist_ok=True)
    out.save(os.path.join(dest, "sheet.png"), optimize=True)
    meta = {
        "id": char_id,
        "source": "references/lodestone-beacon/" + sheet_path + " (placeholder art)",
        "sheet": "sheet.png",
        "cell_w": cell_w,
        "cell_h": cell_h,
        "anchor_x": anchor_x,
        "anchor_y": anchor_y,
        "animations": table,
    }
    with open(os.path.join(dest, "anims.json"), "w") as f:
        json.dump(meta, f, indent=2)
        f.write("\n")
    print(f"{kind}/{char_id}: {len(cut)} animations, cell {cell_w}x{cell_h}, sheet {out.size[0]}x{out.size[1]}")


def build_background():
    src = Image.open(os.path.join(REF, "games/streets/assets/backgrounds/s1_cinder_ward_25d.jpg")).convert("RGB")
    img = src.resize((640, 360), Image.LANCZOS)
    # Darken and cool it a little so the characters read against it.
    img = Image.blend(img, Image.new("RGB", img.size, (12, 10, 24)), 0.45)
    dest = os.path.join(ROOT, "assets", "backgrounds")
    os.makedirs(dest, exist_ok=True)
    img.save(os.path.join(dest, "cinder_ward_placeholder.png"), optimize=True)
    print("backgrounds/cinder_ward_placeholder.png")


if __name__ == "__main__":
    for job in JOBS:
        build(*job)
    build_background()
