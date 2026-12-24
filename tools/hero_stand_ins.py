#!/usr/bin/env python3
"""Stand-in sprite sheets for Kuro and Volt until their real ones are painted.

Both are playable, but their 8 painted sheets (docs/kuro_sprite_prompts.md and
docs/volt_sprite_prompts.md) don't exist yet. This borrows frames from the old
Lodestone sheets and stretches them, so that every animation has exactly the
frame count and speed of the real one: both come from
art_source/heroes/<id>/manifest.json. The hit frames in data/heroes/<id>.tres
therefore stay right on the day the real art goes in.

A hero whose real sheets have been packed is left alone.

Usage: python3 tools/hero_stand_ins.py   (needs Pillow)
"""

import json
import os

from PIL import Image

from build_placeholder_sprites import REF, ROOT, has_final_art

DENSITY = 2
PAD = 2
SCALE = {"kuro": 0.56, "volt": 0.54}

# The old sheets' rows: 0 idle(4)+walk(6), 1 light(3), 2 heavy(4), 3 special(4),
# 4 jump(5), 5 block+hurt(2)+knockdown(2), 6 air(3), 7 sweep(4), 8 special2(4),
# 9 super(5), 10 victory(2).
# Each animation: (row, frame, how many frames it's held).
IDLE = [(0, 0, 3), (0, 1, 2), (0, 2, 3), (0, 3, 2)]
RUN = [(0, 4, 2), (0, 5, 1), (0, 6, 2), (0, 7, 2), (0, 8, 1), (0, 9, 2)]
SHARED = {
    "idle": IDLE,
    "idle_to_run": [(0, 4, 3)],
    "run": RUN,
    "run_stop": [(4, 4, 2), (0, 0, 2)],
    "turn": [(0, 5, 2), (0, 0, 1)],
    "jump_squat": [(4, 0, 2)],
    "rise": [(4, 1, 2)],
    "apex": [(4, 2, 2)],
    "fall": [(4, 3, 2)],
    "land": [(4, 4, 2), (0, 0, 1)],
    "hard_land": [(4, 4, 4), (0, 0, 1)],
    "drop_through": [(4, 3, 3)],
    "block": [(5, 0, 2)],
    "block_hit": [(5, 0, 3)],
    "hurt": [(5, 1, 3)],
    "air_hurt": [(5, 2, 3)],
    "knockdown": [(5, 2, 1), (5, 3, 2), (5, 4, 3)],
    "get_up": [(5, 4, 1), (4, 4, 3), (0, 0, 1)],
    "death": [(5, 1, 2), (5, 2, 2), (5, 3, 1), (5, 4, 3)],
    "pick_up": [(4, 4, 3), (0, 0, 1)],
    "victory": [(10, 0, 4), (10, 1, 6)],
}
ANIMS = {
    "kuro": {
        **SHARED,
        "ledge_grab": [(6, 0, 3)],
        "climb_up": [(6, 0, 6)],
        "light1": [(1, 0, 1), (1, 1, 3), (1, 2, 1)],
        "light2": [(7, 0, 1), (7, 1, 3), (7, 2, 1)],
        "light3": [(2, 1, 2), (8, 2, 4), (2, 3, 2)],
        "heavy": [(2, 0, 1), (2, 1, 1), (2, 2, 4), (2, 3, 4)],
        "rising": [(4, 0, 2), (8, 2, 4), (2, 3, 2)],
        "air1": [(6, 0, 1), (6, 1, 2), (6, 2, 1)],
        "air2": [(4, 2, 1), (6, 1, 3), (6, 2, 1)],
        "shadow_drop": [(6, 0, 2), (4, 3, 3), (4, 4, 2)],
        "smoke_vanish": [(8, 0, 2), (8, 1, 4), (8, 3, 2)],
        "ambush": [(9, 1, 1), (9, 2, 3), (9, 3, 2)],
        "star_throw": [(3, 0, 3), (3, 1, 2), (3, 2, 1), (3, 3, 1)],
        "parry": [(2, 0, 3), (5, 0, 2)],
        "ash_counter": [(8, 1, 1), (9, 3, 3), (2, 3, 3)],
        "dodge": [(7, 2, 4), (7, 3, 1), (0, 0, 1)],
        "super": [(9, 0, 5), (9, 1, 2), (9, 2, 4), (9, 3, 4), (9, 4, 3)],
        "interact": [(3, 0, 4), (0, 0, 2)],
        "use_item": [(8, 0, 4), (0, 0, 2)],
        "tag_out": [(4, 0, 1), (8, 1, 3)],
        "tag_in": [(8, 1, 2), (4, 3, 1), (4, 4, 4), (0, 0, 1)],
    },
    "volt": {
        **SHARED,
        # She floats instead of running ("lift" in the manifest holds it off the ground).
        "idle_to_run": [(4, 1, 1), (4, 2, 2)],
        "run": [(4, 2, 5), (4, 3, 5)],
        "run_stop": [(4, 3, 2), (0, 0, 2)],
        "hover": [(4, 1, 3), (4, 2, 3)],
        "ledge_grab": [(8, 1, 3)],
        "climb_up": [(8, 1, 6)],
        "light1": [(1, 0, 1), (1, 1, 3), (1, 2, 1)],
        "light2": [(3, 0, 1), (1, 1, 3), (1, 2, 1)],
        "light3": [(2, 1, 2), (2, 2, 4), (2, 3, 2)],
        "heavy": [(2, 0, 3), (3, 2, 3), (2, 3, 3)],
        "rising": [(8, 0, 2), (8, 1, 3), (8, 2, 2), (8, 3, 1)],
        "air1": [(1, 0, 1), (1, 1, 2), (6, 2, 1)],
        "air2": [(6, 0, 1), (6, 1, 3), (6, 2, 1)],
        "arc_slam": [(6, 0, 2), (6, 1, 3), (8, 0, 2)],
        "plasma_beam": [(3, 0, 3), (3, 1, 4), (3, 2, 1), (3, 3, 2)],
        "emp_pulse": [(9, 0, 6), (3, 3, 3)],
        "parry": [(3, 0, 3), (5, 0, 2)],
        "static_counter": [(3, 0, 1), (3, 2, 3), (3, 3, 3)],
        "dodge": [(0, 4, 5), (0, 0, 1)],
        "super": [(9, 0, 5), (9, 1, 4), (9, 2, 4), (9, 3, 2), (9, 4, 3)],
        "interact": [(10, 0, 4), (0, 0, 2)],
        "use_item": [(3, 0, 4), (0, 0, 2)],
        "tag_out": [(4, 0, 1), (4, 1, 3)],
        "tag_in": [(4, 1, 3), (4, 3, 1), (4, 4, 3), (0, 0, 1)],
    },
}


def wanted(hero):
    """Every animation the real sheets will have: {name: (frames, fps, loop, pixels off the ground)}."""
    path = os.path.join(ROOT, "art_source", "heroes", hero, "manifest.json")
    out = {}
    for sheet in json.load(open(path))["sheets"]:
        for row in sheet["rows"]:
            for a in row:
                frames = a["frames"] + (out[a["name"]][0] if a["name"] in out else 0)
                out[a["name"]] = (frames, a["fps"], bool(a.get("loop")), a.get("lift", 0))
    return out


def raised(box, lift):
    """The same frame held `lift` pixels higher, by leaving out empty rows above it."""
    x, y, w, h, left, top = box
    return [x, y + lift, w, h - lift, left, top]


def build(hero):
    src = Image.open(os.path.join(REF, "games", "sprites", hero + ".png")).convert("RGBA")
    rows = json.load(open(os.path.join(REF, "frame-data", "streets_heroes.json")))[hero]
    rows = rows["rows"] if isinstance(rows, dict) else rows
    scale = SCALE[hero] * DENSITY

    cut = {}  # (row, frame) -> (picture, foot x)
    table = {}
    for name, (count, fps, loop, lift) in wanted(hero).items():
        held = ANIMS[hero][name]
        keys = [(r, i) for r, i, n in held for _ in range(n)]
        if len(keys) != count:
            raise SystemExit(f"{hero} {name}: {len(keys)} frames here, {count} in the manifest")
        table[name] = (keys, fps, loop, lift)
        for r, i in keys:
            if (r, i) in cut:
                continue
            x, y, w, h, fx = rows[r][i]
            img = src.crop((x, y, x + w, y + h)).resize((round(w * scale), round(h * scale)), Image.LANCZOS)
            img.putalpha(img.getchannel("A").point(lambda v: 255 if v >= 110 else 0))
            cut[(r, i)] = (img, round(fx * scale))

    # One cell size, in game pixels, with the feet at the same spot in each.
    left = -(-max(fx for _img, fx in cut.values()) // DENSITY)
    right = -(-max(img.width - fx for img, fx in cut.values()) // DENSITY)
    cell_w = left + right + PAD * 2
    cell_h = -(-max(img.height for img, _fx in cut.values()) // DENSITY) + PAD * 2
    ax, ay = left + PAD, cell_h - PAD
    cols = 8
    lines = -(-len(cut) // cols)
    out = Image.new("RGBA", (cell_w * cols * DENSITY, cell_h * lines * DENSITY), (0, 0, 0, 0))
    spot = {}
    for n, (key, (img, fx)) in enumerate(sorted(cut.items())):
        c, r = n % cols, n // cols
        spot[key] = [c * cell_w, r * cell_h, cell_w, cell_h, 0, 0]
        out.paste(img, ((c * cell_w + ax) * DENSITY - fx, (r * cell_h + ay) * DENSITY - img.height), img)

    dest = os.path.join(ROOT, "assets", "heroes", hero)
    out.save(os.path.join(dest, "sheet.png"), optimize=True)
    meta = {
        "id": hero,
        "source": f"references/lodestone-beacon/games/sprites/{hero}.png (stand-in, built by tools/hero_stand_ins.py)",
        "sheet": "sheet.png",
        "density": DENSITY,
        "cell_w": cell_w, "cell_h": cell_h, "anchor_x": ax, "anchor_y": ay,
        "animations": {
            name: {"row": 0, "frames": len(keys), "fps": fps, "loop": loop, "boxes": [raised(spot[k], lift) for k in keys]}
            for name, (keys, fps, loop, lift) in table.items()
        },
    }
    with open(os.path.join(dest, "anims.json"), "w") as f:
        json.dump(meta, f, indent=1)
        f.write("\n")
    print(f"{hero}: {len(table)} animations from {len(cut)} frames, cell {cell_w}x{cell_h}")


if __name__ == "__main__":
    for hero in ANIMS:
        if has_final_art("heroes", hero):
            print(f"{hero}: real sheets are in, nothing to do")
        else:
            build(hero)
