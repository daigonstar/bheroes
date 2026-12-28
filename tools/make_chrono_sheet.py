"""Builds Chrono's game sheet from the finished fighter frames.

    python tools/make_chrono_sheet.py

Chrono has no sheets painted for this game yet. Until they are (prompts in
docs/chrono_sprite_prompts.md), the frames come from the earlier fighting game in
references/lodestone-beacon/games/fighter/sprites, which are already cut out and
already match the reference sheet. ANIMATIONS below says which of those frames
make up each of Chrono's animations here: change it and run this again.

Writes assets/enemies/chrono/sheet.png and anims.json. Once painted sheets
exist, pack those with tools/pack_hero_sheets.py instead and delete this file.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "references/lodestone-beacon/games/fighter/sprites"
OUT = ROOT / "assets/enemies/chrono"
DENSITY = 3  # picture pixels to one game pixel, like every other sheet
HEIGHT = 74.0  # standing height in game pixels
STANDING = 120.0  # the same in the source
CELL = (220, 116)  # game pixels
ANCHOR = (110, 110)
SHEET_W = 2040

# name: (frames per second, loops, [source animation:frame, ...])
ANIMATIONS = {
    "idle": (6, True, ["idle:0", "idle:1", "idle:2", "idle:3"]),
    "walk": (10, True, ["walk:0", "walk:1", "walk:2", "walk:3", "walk:4", "walk:5"]),
    "guard": (4, True, ["block:0"]),
    "slash_1_windup": (6, False, ["heavy:1"]),
    "slash_1": (12, False, ["light:1", "light:1", "light:2"]),
    "slash_2_windup": (6, False, ["heavy:0"]),
    "slash_2": (10, False, ["heavy:2", "heavy:2", "heavy:3"]),
    "surge_windup": (6, False, ["sweep:0"]),
    "surge": (10, False, ["sweep:1", "sweep:1", "sweep:2", "sweep:3"]),
    "drop_windup": (6, False, ["air_slash:0"]),
    "drop": (10, False, ["air_slash:1", "air_slash:1", "sweep:3"]),
    "cast_windup": (6, False, ["throw:0"]),
    "cast": (8, False, ["throw:1", "throw:1", "throw:0"]),
    "rift_windup": (4, False, ["time_rift:0", "time_rift:1"]),
    "rift": (6, False, ["time_rift:2", "time_rift:2", "time_rift:3"]),
    "rewind_windup": (6, False, ["phase_rewind:0", "phase_rewind:1"]),
    "rewind": (9, False, ["phase_rewind:1", "phase_rewind:2", "phase_rewind:3"]),
    "fracture_windup": (3, False, ["super_art:0", "super_art:1"]),
    "fracture": (8, False, ["super_art:2", "super_art:3", "super_art:3"]),
    "hurt": (8, False, ["hitstun:0", "hitstun:1"]),
    "stagger": (4, False, ["hitstun:1", "hitstun:0", "phase_rewind:3"]),
    "launched": (6, True, ["launched:0"]),
    "ko": (5, False, ["hitstun:1", "phase_rewind:3"]),
    "stand": (4, True, ["intro:1"]),
    "salute": (3, False, ["intro:0"]),
    "turn_away": (3, False, ["victory:0", "victory:1"]),
}


def body_x(picture):
    """Where the body is across a frame. Blades and sparks are bright green, so
    only the dark coat and boots count."""
    a = np.asarray(picture).astype(int)
    dark = (a[..., 3] > 200) & (a[..., :3].max(axis=2) < 110)
    if dark.sum() < 50:
        dark = a[..., 3] > 60
    return float(np.median(np.nonzero(dark)[1]))


def enlarge(picture, factor):
    """Doubles the frame with hard edges first, so the final resize stays crisp."""
    big = picture.resize((picture.width * 4, picture.height * 4), Image.NEAREST)
    size = (max(round(picture.width * factor), 1), max(round(picture.height * factor), 1))
    return big.resize(size, Image.LANCZOS)


def main():
    frames = json.loads((SOURCE / "chrono_frames.json").read_text())["animations"]
    sheets, cut = {}, {}
    factor = HEIGHT / STANDING * DENSITY

    def frame(pick):
        if pick not in cut:
            name, index = pick.split(":")
            f = frames[name]["frames"][int(index)]
            if f["sheet"] not in sheets:
                sheets[f["sheet"]] = Image.open(SOURCE / f["sheet"]).convert("RGBA")
            picture = sheets[f["sheet"]].crop((f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"]))
            cut[pick] = (enlarge(picture, factor), body_x(picture) * factor, f["ay"] * factor)
        return cut[pick]

    placed, spot = {}, [0, 0, 0]
    canvas = Image.new("RGBA", (SHEET_W, 4096))
    out = {}
    for row, (name, (fps, loop, picks)) in enumerate(ANIMATIONS.items()):
        boxes = []
        for pick in picks:
            picture, at_x, at_y = frame(pick)
            if pick not in placed:
                # Sheet positions are whole game pixels, so round the box up to them.
                w = -(-picture.width // DENSITY) * DENSITY
                h = -(-picture.height // DENSITY) * DENSITY
                if spot[0] + w > SHEET_W:
                    spot[:] = [0, spot[1] + spot[2], 0]
                canvas.paste(picture, (spot[0], spot[1]))
                left = round(ANCHOR[0] - at_x / DENSITY)
                top = round(ANCHOR[1] - at_y / DENSITY)
                placed[pick] = [spot[0] // DENSITY, spot[1] // DENSITY, w // DENSITY, h // DENSITY, left, top]
                spot[0] += w
                spot[2] = max(spot[2], h)
            boxes.append(placed[pick])
        out[name] = {"row": row, "frames": len(picks), "fps": fps, "loop": loop, "boxes": boxes}
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = canvas.crop((0, 0, SHEET_W, spot[1] + spot[2]))
    sheet.save(OUT / "sheet.png")
    lines = ",\n".join('  "%s": %s' % (name, json.dumps(a)) for name, a in out.items())
    head = {"id": "chrono", "source": "tools/make_chrono_sheet.py", "sheet": "sheet.png", "density": DENSITY,
            "cell_w": CELL[0], "cell_h": CELL[1], "anchor_x": ANCHOR[0], "anchor_y": ANCHOR[1]}
    (OUT / "anims.json").write_text(json.dumps(head, indent=1)[:-2] + ',\n "animations": {\n' + lines + "\n }\n}\n")
    print("chrono: %d animations, sheet %d x %d" % (len(out), *sheet.size))


if __name__ == "__main__":
    main()
