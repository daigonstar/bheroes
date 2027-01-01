#!/usr/bin/env python3
"""Dress the painted townspeople in other clothes, so every ward's people are in
the same painted style.

    python3 tools/make_painted_people.py [name ...]      (needs Pillow and numpy)

Robb is painting the main characters and enemies first, so these people have no
sheet of their own yet. Each one borrows a painted sheet and gets their own colours,
from the looks in docs/ward_people_prompts.md. Their real sheet, when it comes,
simply replaces assets/npcs/<name>/ (then take the name out of PEOPLE below).

To change somebody: each rule says which colour to look for (hue from 0 to 360, and
how far either side), what to turn it into, and which part of the body to look at
(0 is the top of the head, 1 the feet).
"""
import colorsys
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
NPCS = ROOT / "assets/npcs"


def R(hue, near, to, sat=1.0, val=1.0, top=0.0, bottom=1.0, smin=0.12, smax=1.0, vmin=0.0, vmax=1.0):
    """Turn colours near `hue` into `to`. sat below 0 sets the colour's strength
    outright (-0.4 is 0.4); val makes it lighter or darker."""
    return dict(hue=hue, near=near, to=to, sat=sat, val=val, top=top, bottom=bottom, smin=smin, smax=smax, vmin=vmin, vmax=vmax)


ANY = 180
# name: (painted sheet to borrow, size beside a full-size person, rules)
PEOPLE = {
    # The metro
    "metro_otta": ("centre_crowd_06", 1.0, [R(0, ANY, 222, -0.5, 1.0, 0.2, 1.0, 0.0, 0.3)]),
    "metro_remy": ("centre_crowd_04", 0.76, [R(180, 40, 24, 1.15, 1.25, 0.2), R(220, 60, 24, -0.45, 1.5, 0.0, 0.2, 0.0, 0.6, 0.0, 0.5)]),
    "metro_ives": ("centre_crowd_08", 1.0, [R(12, 16, 220, -0.06, 1.55, 0.0, 0.42, 0.52), R(0, ANY, 226, -0.3, 0.72, 0.2, 0.75, 0.0, 0.2, 0.45)]),
    "metro_pell": ("centre_crowd_09", 1.03, [R(130, 50, 88, -0.36, 1.0, 0.15), R(0, ANY, 78, -0.3, 1.2, 0.5, 0.9, 0.0, 0.35)]),
    "metro_marn": ("centre_crowd_10", 1.0, [R(44, 14, 24, -0.3, 0.5, 0.0, 0.22, 0.3), R(340, 20, 10, -0.55, 0.85, 0.15)]),
    "metro_folk_1": ("centre_receptionist", 1.0, [R(205, 40, 42, -0.55, 0.9, 0.17, 1.0, 0.04)]),
    "metro_folk_2": ("centre_crowd_03", 1.0, [R(38, 16, 216, -0.35, 0.72, 0.2, 1.0, 0.08, 0.45)]),
    "metro_folk_3": ("ward3_kenji", 1.0, [R(90, 45, 300, -0.28, 0.95, 0.15, 1.0, 0.1, 1.0, 0.0, 0.48)]),
    "metro_folk_4": ("centre_crowd_05", 1.0, [R(275, 35, 170, 0.9, 0.95, 0.19), R(285, 55, 250, -0.2, 0.42, 0.0, 0.24, 0.05)]),
    # The city centre
    "centre_broker": ("old_regular", 1.0, [R(60, 30, 22, -0.48, 0.9, 0.2, 1.0, 0.15), R(60, 30, 120, -0.3, 0.9, 0.0, 0.12, 0.15)]),
    "centre_haruto": ("centre_crowd_09", 1.0, [R(130, 50, 212, -0.38, 1.15, 0.15)]),
    "centre_joss": ("ward3_taro", 1.0, [R(0, ANY, 24, -0.62, 1.75, 0.2, 0.69, 0.0, 0.3, 0.1)]),
    "centre_nozomi": ("centre_rei", 0.72, [R(44, 16, 26, 1.0, 1.0, 0.17, 0.75, 0.55)]),
    "centre_nozomi_gran": ("ward3_sato", 0.95, [R(18, 16, 105, -0.25, 1.15, 0.2, 1.0, 0.25, 0.75, 0.0, 0.55), R(210, 50, 28, -0.45, 1.2, 0.2)]),
    "centre_stall_1": ("centre_crowd_07", 1.0, [R(24, 14, 4, 0.8, 0.62, 0.17, 0.62, 0.55), R(0, ANY, 42, -0.5, 0.9, 0.0, 0.1, 0.0, 0.12, 0.5)]),
    "centre_stall_2": ("ward3_sato", 0.97, [R(18, 16, 228, -0.45, 1.2, 0.2, 1.0, 0.25, 0.75, 0.0, 0.55), R(210, 50, 16, -0.55, 1.35, 0.2)]),
    # Cinder Ward
    "cinder_wick": ("centre_crowd_03", 0.72, [R(38, 16, 145, -0.45, 0.5, 0.2, 0.8, 0.08, 0.45), R(0, 14, 38, 0.6, 1.0, 0.14), R(30, 20, 46, -0.75, 1.5, 0.86)]),
    "cinder_nadia": ("ward3_sato", 1.0, [R(18, 16, 212, -0.42, 1.5, 0.2, 1.0, 0.25, 0.75, 0.0, 0.55), R(210, 50, 26, -0.5, 1.3, 0.2)]),
    # Ward-7
    "ward7_ines": ("centre_crowd_10", 1.0, [R(340, 20, 220, -0.14, 0.72, 0.15, 0.5), R(340, 20, 10, -0.6, 0.72, 0.5), R(44, 14, 40, 1.15, 0.72, 0.0, 0.22, 0.3)]),
    "ward7_sato": ("centre_crowd_06", 1.0, [R(0, ANY, 246, -0.42, 1.05, 0.2, 1.0, 0.0, 0.3)]),
    "ward7_kid": ("centre_crowd_04", 0.76, [R(180, 40, 46, 1.1, 1.45, 0.2)]),
    "ward7_resident": ("centre_crowd_01", 1.0, [R(350, 22, 262, -0.3, 0.8, 0.14, 0.75, 0.3)]),
    "ward7_mina": ("centre_receptionist", 1.0, [R(205, 40, 210, -0.1, 1.0, 0.17, 1.0, 0.04), R(24, 14, 24, 0.9, 0.42, 0.0, 0.2, 0.3, 1.0, 0.0, 0.7)]),
    "ward7_dov": ("old_regular", 1.06, [R(60, 30, 22, -0.68, 1.35, 0.2, 1.0, 0.15)]),
    "ward7_jiro": ("ward3_taro", 1.0, [R(0, ANY, 0, -0.1, 0.8, 0.2, 0.69, 0.0, 0.3)]),
    # Dock 19
    "dock19_bram": ("old_regular", 1.05, [R(60, 30, 30, -0.3, 0.72, 0.2, 1.0, 0.15)]),
    "dock19_marek": ("subaru", 1.0, [R(215, 40, 8, -0.5, 1.0, 0.16)]),
    "dock19_tove": ("centre_crowd_06", 1.04, [R(0, ANY, 216, -0.55, 0.85, 0.2, 1.0, 0.0, 0.3)]),
    "dock19_inga": ("ward3_sato", 0.94, [R(18, 16, 30, 0.8, 1.0, 0.2, 1.0, 0.25, 0.75, 0.0, 0.55), R(210, 50, 92, -0.35, 1.3, 0.2), R(0, ANY, 100, -0.3, 0.7, 0.0, 0.09, 0.0, 0.25, 0.3)]),
    "dock19_sefa": ("centre_crowd_09", 1.0, [R(130, 50, 24, -0.5, 0.95, 0.15, 0.55), R(0, ANY, 215, -0.45, 1.3, 0.5, 0.95, 0.0, 0.35)]),
    "dock19_ruy": ("ward3_taro", 1.0, [R(0, ANY, 26, -0.75, 1.9, 0.3, 0.69, 0.0, 0.3, 0.1)]),
    "dock19_ilse": ("centre_receptionist", 1.0, [R(205, 40, 212, -0.28, 0.85, 0.17, 1.0, 0.04), R(24, 14, 30, -0.14, 0.95, 0.0, 0.2, 0.3, 1.0, 0.0, 0.7)]),
    "dock19_agda": ("centre_crowd_06", 0.96, [R(0, ANY, 34, -0.32, 0.9, 0.2, 1.0, 0.0, 0.3)]),
    # The works, and the bunker later
    "edda": ("centre_crowd_08", 0.97, [R(12, 16, 30, -0.1, 1.15, 0.0, 0.42, 0.52), R(0, ANY, 40, -0.1, 0.85, 0.2, 0.75, 0.0, 0.2, 0.45)]),
    # The clinic's guard wears a trooper's armour in the clinic's white
    "centre_guard": ("../enemies/trooper", 1.0, [R(0, ANY, 212, -0.1, 2.5, 0.0, 1.0, 0.0, 0.62, 0.12)]),
}
# Moves somebody needs that their borrowed sheet lacks: name -> (the one to use, frames a second)
EXTRA = {"edda": {"paint": ("phone", 1)}}
KEEP = ["idle", "talk", "look"]
# Anybody who does more than stand and talk
MORE = {"edda": ["phone", "walk"], "centre_guard": ["walk"]}
# The Choir's kneelers: a chanter's robe in other colours, with the legs folded under it.
KNEELERS = {"metro_kneeler_1": 262, "metro_kneeler_2": 292, "metro_kneeler_3": 228}


def recolour(rgb, heights, rules):
    """rgb: n x 3 from 0 to 1. heights: how far down the body each pixel is."""
    hi, lo = rgb.max(1), rgb.min(1)
    d = hi - lo
    sat = np.where(hi > 0, d / np.maximum(hi, 1e-6), 0)
    r, g, b = rgb.T
    safe = np.maximum(d, 1e-6)
    hue = np.where(hi == r, ((g - b) / safe) % 6, np.where(hi == g, (b - r) / safe + 2, (r - g) / safe + 4)) * 60
    hue = np.where(d < 1e-6, 0, hue)
    out = rgb.copy()
    done = np.zeros(len(rgb), bool)
    for u in rules:
        off = np.abs((hue - u["hue"] + 180) % 360 - 180)
        on = (off <= u["near"]) & (sat >= u["smin"]) & (sat <= u["smax"]) & (hi >= u["vmin"]) & (hi <= u["vmax"]) & \
            (heights >= u["top"]) & (heights <= u["bottom"]) & ~done & (hi > 0.07)
        s = np.full(on.sum(), -u["sat"]) if u["sat"] < 0 else sat[on] * u["sat"]
        h = np.full(on.sum(), u["to"] % 360 / 60.0)
        v = hi[on] * u["val"]
        v = np.where(v > 0.8, 0.8 + (v - 0.8) * 0.3, v).clip(0, 0.97)
        s = s.clip(0, 1)
        i = np.floor(h).astype(int) % 6
        f = h - np.floor(h)
        p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
        pick = np.array([[v, t, p], [q, v, p], [p, v, t], [p, q, v], [t, p, v], [v, p, q]])
        out[on] = np.stack([pick[i, c, np.arange(len(i))] for c in range(3)], 1)
        done |= on
    return out


def make(name):
    source, size, rules = PEOPLE[name]
    folder = (NPCS / source).resolve()
    meta = json.loads((folder / "anims.json").read_text())
    sheet = np.asarray(Image.open(folder / meta["sheet"]).convert("RGBA")).astype(np.float32) / 255
    density = meta.get("density", 1)
    anims, row = {}, 0
    for key in KEEP + MORE.get(name, []):
        if key in meta["animations"]:
            anims[key] = meta["animations"][key]
    used = np.zeros(sheet.shape[:2], bool)
    out = sheet.copy()
    for a in anims.values():
        for x, y, w, h, left, top in a["boxes"]:
            cut = np.s_[y * density:(y + h) * density, x * density:(x + w) * density]
            used[cut] = True
            tall = (np.arange(h * density) / (h * density))[:, None].repeat(w * density, 1)
            piece = sheet[cut]
            solid = piece[..., 3] > 0
            fresh = piece.copy()
            fresh[solid, :3] = recolour(piece[solid][:, :3], tall[solid], rules)
            out[cut] = fresh
    # Only the rows that are used, one under the other.
    strips, y = [], 0
    for key, a in anims.items():
        top = min(b[1] for b in a["boxes"])
        high = max(b[1] + b[3] for b in a["boxes"]) - top
        strips.append(out[top * density:(top + high) * density])
        a["boxes"] = [[b[0], b[1] - top + y, *b[2:]] for b in a["boxes"]]
        a["row"] = len(strips) - 1
        y += high
    wide = max(b[0] + b[2] for a in anims.values() for b in a["boxes"]) * density
    picture = np.concatenate([s[:, :wide] for s in strips])
    for key, (use, fps) in EXTRA.get(name, {}).items():
        anims[key] = dict(anims[use], fps=fps)
    to = NPCS / name
    to.mkdir(exist_ok=True)
    Image.fromarray((picture * 255 + 0.5).clip(0, 255).astype(np.uint8)).save(to / "sheet.png", optimize=True)
    told = {"id": name, "source": f"borrowed: {source.split('/')[-1]} in other clothes (tools/make_painted_people.py), until {name} has their own",
            "sheet": "sheet.png", "density": density}
    if size != 1.0:
        told["scale"] = size
    for key in ("cell_w", "cell_h", "anchor_x", "anchor_y"):
        told[key] = meta[key]
    told["animations"] = anims
    (to / "anims.json").write_text(json.dumps(told, indent=1) + "\n")


def kneel(name, hue):
    """Robes hide the legs, so taking a slice out of the skirt puts them on their knees."""
    folder = ROOT / "assets/enemies/choir_chanter"
    meta = json.loads((folder / "anims.json").read_text())
    sheet = np.asarray(Image.open(folder / "sheet.png").convert("RGBA")).astype(np.float32) / 255
    q = meta["density"]
    idle = meta["animations"]["idle"]
    tiles, boxes, x = [], [], 0
    for bx, by, w, h, left, top in idle["boxes"]:
        piece = sheet[by * q:(by + h) * q, bx * q:(bx + w) * q].copy()
        solid = piece[..., 3] > 0
        tall = (np.arange(h * q) / (h * q))[:, None].repeat(w * q, 1)
        piece[solid, :3] = recolour(piece[solid][:, :3], tall[solid], [R(40, 50, hue, -0.34, 0.5, smin=0.04), R(265, 60, hue, -0.4, 0.62, smin=0.1), R(0, ANY, hue, -0.35, 0.4, 0.3, smin=0.0, smax=0.05, vmin=0.45)])
        gone = 23
        keep = int(h * 0.56)
        piece = np.concatenate([piece[:keep * q], piece[(keep + gone) * q:]])
        tiles.append(piece)
        boxes.append([x, 0, w, h - gone, left, top + gone])
        x += w
    high = max(t.shape[0] for t in tiles)
    row = np.concatenate([np.pad(t, ((0, high - t.shape[0]), (0, 0), (0, 0))) for t in tiles], 1)
    to = NPCS / name
    Image.fromarray((row * 255 + 0.5).astype(np.uint8)).save(to / "sheet.png", optimize=True)
    told = {"id": name, "source": "borrowed: choir_chanter on their knees in other colours (tools/make_painted_people.py)", "sheet": "sheet.png",
            "density": q, **{k: meta[k] for k in ("cell_w", "cell_h", "anchor_x", "anchor_y")},
            "animations": {"idle": {"row": 0, "frames": len(boxes), "fps": {262: 4, 292: 5, 228: 3}[hue], "loop": True, "boxes": boxes}}}
    (to / "anims.json").write_text(json.dumps(told, indent=1) + "\n")


if __name__ == "__main__":
    for who in sys.argv[1:] or [*PEOPLE, *KNEELERS]:
        kneel(who, KNEELERS[who]) if who in KNEELERS else make(who)
        print(who)
