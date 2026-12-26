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

# Cinder Ward roster placeholders (final sheets come from Robb's Nano Banana
# prompts in docs/enemy_sprite_prompts.md). Missing moves fall back in
# scripts/enemies/enemy.gd, so a placeholder only needs a few rows.
RIOT_ANIMS = {
    "idle": (0, [0], 6, True),
    "walk": (0, [0, 1, 2, 3, 4, 5], 8, True),
    "guard": (0, [0], 6, True),
    "attack": (1, [0, 1, 2, 3], 12, False),
    "shield_charge": (2, [0, 1, 2, 3], 10, False),
    "hurt": (3, [0], 10, False),
    "stagger": (3, [1], 10, True),
    "launched": (3, [2], 10, True),
    "ko": (3, [3], 10, True),
}

BRUISER_ANIMS = {
    "idle": (0, [0], 6, True),
    "walk": (0, [0, 1, 2, 3, 4, 5], 7, True),
    "haymaker": (1, [0, 1, 2, 3], 10, False),
    "slam": (1, [0, 1, 2, 3], 9, False),
    "grab": (1, [0, 1, 2], 10, False),
    "hurt": (3, [0], 10, False),
    "stagger": (3, [1], 10, True),
    "launched": (3, [2], 10, True),
    "ko": (3, [3], 10, True),
}

HOLLOW_ANIMS = {
    "idle": (0, [0, 1], 2, True),
    "walk": (0, [0, 1, 2, 3, 4, 5], 6, True),
}

# The Escort Sergeant borrows the Lodestone Season 1 boss bruiser (heavy
# armour, Aegis shield) so he reads as his own boss, not a big trooper.
SERGEANT_ANIMS = {
    "idle": (0, [0], 6, True),
    "walk": (0, [0, 1, 2, 3, 4, 5], 8, True),
    "guard": (3, [0], 6, True),
    "baton_1": (1, [0, 1], 12, False),
    "baton_2": (1, [3, 1], 12, False),
    "baton_3": (1, [0, 1, 3], 10, False),
    "shield_bash": (1, [0, 3], 10, False),
    "shock_slam": (1, [0, 2], 8, False),
    "sidearm": (1, [0, 1], 10, False),
    "riposte": (1, [3, 1], 14, False),
    "arc_sweep": (1, [0, 1, 2], 10, False),
    "overcharge": (3, [0, 1], 6, True),
    "hurt": (3, [1], 10, False),
    "stagger": (3, [1], 10, True),
    "launched": (3, [2], 10, True),
    "ko": (3, [3], 10, True),
}

# Ward-7 stand-ins until Robb's sheets exist (docs/ward7_art_prompts.md).
SAMURAI_ANIMS = {
    "idle": (1, [3], 6, True),
    "walk": (0, [0, 1, 2, 3, 4, 5], 12, True),
    "guard": (3, [0], 6, True),
    "cut_1": (1, [0, 1], 14, False),
    "cut_2": (1, [1, 2], 14, False),
    "cut_3": (1, [0, 2, 3], 12, False),
    "dash_cut": (1, [0, 2], 12, False),
    "riposte": (1, [3, 2], 14, False),
    "hurt": (3, [1], 10, False),
    "stagger": (3, [1], 10, True),
    "launched": (3, [2], 10, True),
    "ko": (3, [3], 10, True),
}

LANCER_ANIMS = {
    "idle": (0, [0], 6, True),
    "shoot": (0, [0], 10, False),
    "attack": (1, [0, 1, 2, 3], 10, False),
    "hurt": (3, [1], 10, False),
    "launched": (3, [2], 10, True),
    "ko": (3, [3], 10, True),
}

CAPTAIN_ANIMS = {
    "idle": (1, [3], 6, True),
    "walk": (0, [0, 1, 2, 3, 4, 5], 9, True),
    "guard": (3, [0], 6, True),
    "sweep_1": (1, [0, 1], 12, False),
    "sweep_2": (1, [3, 2], 12, False),
    "cleave": (1, [0, 2], 8, False),
    "draw_cut": (1, [0, 1, 2], 12, False),
    "leap": (1, [0, 3], 8, False),
    "overclock": (3, [0, 1], 8, True),
    "hurt": (3, [1], 10, False),
    "stagger": (3, [1], 10, True),
    "launched": (3, [2], 10, True),
    "ko": (3, [3], 10, True),
}

# Dock 19 stand-ins until Robb's sheets exist (docs/dock19_art_prompts.md).
BURNER_ANIMS = {
    "idle": (0, [0], 6, True),
    "walk": (0, [0, 1, 2, 3, 4, 5], 8, True),
    "spray_windup": (1, [0], 6, True),
    "spray": (1, [2], 6, True),
    "splash": (1, [2, 0], 8, False),
    "hurt": (3, [2], 10, False),
    "launched": (2, [2], 10, True),
    "ko": (2, [2], 10, True),
}

LOADER_ANIMS = {
    "idle": (0, [0], 6, True),
    "walk": (0, [2, 3, 4, 3], 6, True),
    "swing": (1, [0, 1, 2], 10, False),
    "stomp": (2, [0, 1, 2], 8, False),
    "haul_windup": (3, [2], 8, True),
    "haul": (0, [3, 4], 12, True),
    "hurt": (1, [2], 10, False),
    "stagger": (2, [2], 10, True),
    "ko": (2, [2], 10, True),
}

JOBS = [
    # (kind, id, source sheet, frame-data file, key in it, anims, scale)
    ("heroes", "sakura", "games/sprites/sakura.png", "streets_heroes.json", "sakura", HERO_ANIMS, 0.5),
    ("enemies", "trooper", "games/streets/assets/enemies/s1_trooper.png", "streets_enemies.json", "s1_trooper", TROOPER_ANIMS, 0.4),
    ("enemies", "riot_trooper", "games/streets/assets/enemies/stage3_riot_trooper.png", "streets_enemies.json", "stage3_riot_trooper", RIOT_ANIMS, 0.62),
    ("enemies", "bruiser", "games/streets/assets/enemies/s1_bruiser.png", "streets_enemies.json", "s1_bruiser", BRUISER_ANIMS, 0.56),
    ("enemies", "hollow", "games/streets/assets/enemies/s1_hollow.png", "streets_enemies.json", "s1_hollow", HOLLOW_ANIMS, 0.38),
    ("enemies", "escort_sergeant", "games/streets/assets/enemies/s1_boss_bruiser.png", "streets_enemies.json", "s1_boss_bruiser", SERGEANT_ANIMS, 0.5),
    ("enemies", "red_samurai", "games/streets/assets/enemies/s1_shinobi.png", "streets_enemies.json", "s1_shinobi", SAMURAI_ANIMS, 0.5),
    ("enemies", "rail_lancer", "games/streets/assets/enemies/s1_trooper.png", "streets_enemies.json", "s1_trooper", LANCER_ANIMS, 0.42),
    ("enemies", "relay_captain", "games/streets/assets/enemies/s1_boss_shinobi.png", "streets_enemies.json", "s1_boss_shinobi", CAPTAIN_ANIMS, 0.56),
    ("heroes", "kuro", "games/sprites/kuro.png", "streets_heroes.json", "kuro", HERO_ANIMS, 0.56),
    ("heroes", "volt", "games/sprites/volt.png", "streets_heroes.json", "volt", HERO_ANIMS, 0.54),
]

# The people in Renji's memory of the dojo (scripts/world/side/dojo_memory.gd).
IGNIS_ANIMS = {**HERO_ANIMS, "crossed": (10, [1], 6, True)}
TAKEDA_ANIMS = {
    "idle": (0, [0, 1, 2, 3], 5, True),
    "stand": (10, [0], 6, True),
    "block": (5, [0], 10, True),
}
JOBS += [
    ("heroes", "ignis", "games/sprites/ignis.png", "streets_heroes.json", "ignis", IGNIS_ANIMS, 0.57),
    ("npcs", "takeda", "games/sprites/takeda.png", "streets_heroes.json", "takeda", TAKEDA_ANIMS, 0.43),
]
JOBS += [
    ("enemies", "burner", "games/streets/assets/enemies/stage2_magma_trooper.png", "streets_enemies.json", "stage2_magma_trooper", BURNER_ANIMS, 0.58),
    ("enemies", "loader_mech", "games/streets/assets/enemies/stage1_boss_enforcer.png", "streets_enemies.json", "stage1_boss_enforcer", LOADER_ANIMS, 0.76),
]
# The flooded metro's stand-ins until Robb's sheets exist (docs/metro_art_prompts.md).
ZEALOT_ANIMS = {
    "idle": (0, [0], 6, True),
    "walk": (0, [0, 1, 2, 3, 4, 5], 9, True),
    "thrust": (1, [0, 2, 3], 11, False),
    "pulse": (1, [1, 2, 3], 9, False),
    "hurt": (3, [0], 10, False),
    "stagger": (3, [1], 10, True),
    "launched": (3, [2], 10, True),
    "ko": (3, [3], 10, True),
}
CHANTER_ANIMS = {
    "idle": (0, [0], 6, True),
    "walk": (0, [0, 1, 2, 3, 4, 5], 8, True),
    "chant_windup": (1, [0, 1], 3, True),
    "chant": (1, [1], 8, False),
    "shove": (1, [1, 3], 10, False),
    "hurt": (3, [0], 10, False),
    "stagger": (3, [1], 10, True),
    "launched": (3, [2], 10, True),
    "ko": (3, [3], 10, True),
}
CANTOR_ANIMS = {
    "idle": (0, [0], 6, True),
    "walk": (0, [0, 1, 2, 3, 4, 5], 8, True),
    "toll_1": (1, [0, 3], 12, False),
    "toll_2": (1, [3, 2], 10, False),
    "procession": (1, [1, 2], 8, False),
    "shards": (1, [1, 2], 6, False),
    "sink": (1, [1], 6, True),
    "rise": (1, [1, 0], 14, False),
    "refrain": (1, [0, 1], 3, True),
    "hurt": (3, [0], 10, False),
    "stagger": (3, [1], 10, True),
    "ko": (3, [3], 10, True),
}
JOBS += [
    ("enemies", "choir_zealot", "games/streets/assets/enemies/s1_choir.png", "streets_enemies.json", "s1_choir", ZEALOT_ANIMS, 0.48),
    ("enemies", "choir_chanter", "games/streets/assets/enemies/s1_choir.png", "streets_enemies.json", "s1_choir", CHANTER_ANIMS, 0.48),
    ("enemies", "arch_cantor", "games/streets/assets/enemies/s1_boss_choir.png", "streets_enemies.json", "s1_boss_choir", CANTOR_ANIMS, 0.5),
    ("heroes", "astrella", "games/sprites/astrella.png", "streets_heroes.json", "astrella", HERO_ANIMS, 0.56),
]
# Rows that live in another sheet: (character, animation) -> sheet, data file, key, row, frames, fps, loop, scale.
EXTRA = {("takeda", "kneel"): ("games/sprites/takeda_defeat.png", "streets_boss_sheets.json", "takeda_defeat", 0, [4], 6, True, 0.43)}

PAD = 2  # empty game pixels around each frame inside its cell
DENSITY = 2  # picture pixels per game pixel: about the size the old sheets were drawn at


def build(kind, char_id, sheet_path, data_file, key, anims, scale):
    src = Image.open(os.path.join(REF, sheet_path)).convert("RGBA")
    rows = json.load(open(os.path.join(REF, "frame-data", data_file)))[key]
    if isinstance(rows, dict):  # boss entries wrap their rows
        rows = rows["rows"]

    scale *= DENSITY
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

    for (who, name), (sheet2, data2, key2, row, idx, fps, loop, k) in EXTRA.items():
        if who != char_id:
            continue
        src2 = Image.open(os.path.join(REF, sheet2)).convert("RGBA")
        rows2 = json.load(open(os.path.join(REF, "frame-data", data2)))[key2]
        rows2 = rows2.get("rows") or rows2["frames"] if isinstance(rows2, dict) else rows2
        cut[name] = []
        k *= DENSITY
        for i in idx:
            x, y, w, h, fx = rows2[row][i]
            img = src2.crop((x, y, x + w, y + h)).resize((round(w * k), round(h * k)), Image.LANCZOS)
            img.putalpha(img.getchannel("A").point(lambda v: 255 if v >= 110 else 0))
            cut[name].append((img, round(fx * k)))
        anims = {**anims, name: (row, idx, fps, loop)}

    # One cell size for the whole character, with the feet at the same spot.
    # These are game pixels, rounded up; the sheet has DENSITY picture pixels in each.
    left = -(-max(fx for fr in cut.values() for _img, fx in fr) // DENSITY)
    right = -(-max(img.width - fx for fr in cut.values() for img, fx in fr) // DENSITY)
    height = -(-max(img.height for fr in cut.values() for img, _fx in fr) // DENSITY)
    anchor_x = left + PAD
    cell_w = left + right + PAD * 2
    cell_h = height + PAD * 2
    anchor_y = cell_h - PAD
    cols = max(len(fr) for fr in cut.values())

    out = Image.new("RGBA", (cell_w * cols * DENSITY, cell_h * len(cut) * DENSITY), (0, 0, 0, 0))
    table = {}
    for r, (name, frames) in enumerate(cut.items()):
        for c, (img, fx) in enumerate(frames):
            out.paste(img, ((c * cell_w + anchor_x) * DENSITY - fx, (r * cell_h + anchor_y) * DENSITY - img.height), img)
        _row, _idx, fps, loop = anims[name]
        table[name] = {"row": r, "frames": len(frames), "fps": fps, "loop": loop}

    dest = os.path.join(ROOT, "assets", kind, char_id)
    os.makedirs(dest, exist_ok=True)
    out.save(os.path.join(dest, "sheet.png"), optimize=True)
    meta = {
        "id": char_id,
        "source": "references/lodestone-beacon/" + sheet_path + " (placeholder art)",
        "sheet": "sheet.png",
        "density": DENSITY,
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


def build_drone():
    """The combat drone has no Lodestone sheet: draw a 32 px placeholder."""
    from PIL import ImageDraw

    cell, anchor = 40, (20, 20)
    anims = {"hover": 2, "shoot": 2, "dive": 2, "hurt": 1, "ko": 1}
    out = Image.new("RGBA", (cell * 2, cell * len(anims)), (0, 0, 0, 0))
    table = {}
    for r, (name, n) in enumerate(anims.items()):
        for c in range(n):
            ox, oy = c * cell + anchor[0], r * cell + anchor[1]
            d = ImageDraw.Draw(out)
            tilt = 4 if name == "dive" else 0
            rotor = 9 if c == 0 else 5
            dark, navy, steel = (14, 16, 30, 255), (34, 44, 78, 255), (90, 100, 128, 255)
            for sx in (-1, 1):  # rotor arms and blur
                d.line([(ox + sx * 6, oy - 4 + tilt * sx // 2), (ox + sx * 13, oy - 8)], fill=dark, width=2)
                d.ellipse([ox + sx * 13 - rotor, oy - 10, ox + sx * 13 + rotor, oy - 7], fill=(150, 170, 200, 120))
            body = [(ox - 9, oy - 4), (ox - 5, oy - 8), (ox + 7, oy - 8), (ox + 11, oy - 2),
                    (ox + 7, oy + 5), (ox - 5, oy + 5)]
            d.polygon(body, fill=navy, outline=dark)
            d.line([(ox - 5, oy - 6), (ox + 6, oy - 6)], fill=steel)
            eye = (255, 90, 80, 255) if name in ("shoot", "dive") and c == 1 else (90, 240, 255, 255)
            if name in ("hurt", "ko"):
                eye = (120, 120, 140, 255)
            d.ellipse([ox + 4, oy - 3, ox + 9, oy + 2], fill=eye, outline=dark)
            d.line([(ox - 2, oy + 5), (ox - 2, oy + 9)], fill=dark, width=2)  # gun pod
            d.line([(ox - 2, oy + 9), (ox + 4, oy + 9)], fill=steel, width=2)
        table[name] = {"row": r, "frames": n, "fps": 12 if name != "hover" else 8, "loop": name in ("hover", "ko")}
    dest = os.path.join(ROOT, "assets", "enemies", "combat_drone")
    os.makedirs(dest, exist_ok=True)
    out.save(os.path.join(dest, "sheet.png"), optimize=True)
    meta = {"id": "combat_drone", "source": "drawn by tools/build_placeholder_sprites.py (placeholder art)",
            "sheet": "sheet.png", "cell_w": cell, "cell_h": cell, "anchor_x": anchor[0], "anchor_y": anchor[1],
            "animations": table}
    with open(os.path.join(dest, "anims.json"), "w") as f:
        json.dump(meta, f, indent=2)
        f.write("\n")
    print("enemies/combat_drone: drawn placeholder")


# Enemies with final sheets packed from art_source/enemies/ (pack_hero_sheets.py).
# Their placeholders are kept above for reference but not rebuilt.
PACKED = {"sakura", "kuro", "volt", "trooper", "riot_trooper", "bruiser", "hollow", "escort_sergeant", "combat_drone", "relay_captain", "red_samurai", "rail_lancer", "burner", "loader_mech", "choir_zealot", "choir_chanter"}


def has_final_art(kind, char_id):
    """True once pack_hero_sheets.py has written this character's real sheet."""
    path = os.path.join(ROOT, "assets", kind, char_id, "anims.json")
    return os.path.exists(path) and "pack_hero_sheets" in open(path).read()


if __name__ == "__main__":
    for job in JOBS:
        if job[1] not in PACKED and not has_final_art(job[0], job[1]):
            build(*job)
    build_background()
