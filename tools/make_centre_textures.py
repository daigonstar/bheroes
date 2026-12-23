#!/usr/bin/env python3
"""Draw the City Centre texture set: glass towers, shopfronts, the big screens,
the clinic's white tile, the arcade, the gardens and the closed station.

These are hand-coded pixel textures so the ward has its own look today. When
Robb's painted sheets exist (docs/centre_art_prompts.md), save a PNG over the
matching name in assets/textures/centre/ and nothing else has to change.

    python3 tools/make_centre_textures.py      (needs Pillow and numpy)

One texture pixel = 0.05 m in the 3D set (2 game pixels), like the other sets.
Writes assets/textures/centre/*.png and pieces.json (sizes for the Blender build).
"""
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_ward7_textures as base  # noqa: E402
from make_ward7_textures import noise, rgb, shade, surface  # noqa: E402
from slice_centre_props import PIECES as CARDS  # noqa: E402
from slice_centre_set import CARDS as SET_CARDS, TILES as SET_TILES  # noqa: E402
from slice_centre_surfaces import TILES as SURFACES  # noqa: E402

PAINTED = {*CARDS, *SURFACES, *SET_CARDS, *SET_TILES, "glass_doors"}
DENSITY = {name: card[3] for name, card in SET_CARDS.items() if card[3] != 1}

ROOT = base.ROOT
OUT = base.OUT = ROOT / "assets/textures/centre"
PIECES = base.PIECES = {}


def save(name, img, colours=32):
    """Save a stand-in, unless Robb's painted one is there (tools/slice_centre_*.py)."""
    if name in PAINTED and (OUT / f"{name}.png").exists():
        w, h = Image.open(OUT / f"{name}.png").size
        k = DENSITY.get(name, 1)  # pictures with extra detail are the same size in the game
        PIECES[name] = {"size": [w * 2 // k, h * 2 // k]} | ({"density": k} if k != 1 else {})
    else:
        base.save(name, img, colours)


SMALL = ImageFont.truetype(str(ROOT / "assets/fonts/Silkscreen-Regular.ttf"), 8)


def big(size):
    return ImageFont.truetype(str(ROOT / "assets/fonts/BarlowCondensed-BoldItalic.ttf"), size)


def canvas(w, h, fill=None):
    img = Image.new("RGBA", (w, h), rgb(fill) + (255,) if fill else (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.fontmode = "1"  # hard pixel edges on lettering
    return img, d


def text(d, x, y, words, fill, font=SMALL, middle=False):
    if middle:
        x -= int(d.textlength(words, font=font)) // 2
    d.text((x, y), words, fill=rgb(fill) + (255,), font=font)


def mix(a, b, t):
    return tuple(int(p + (q - p) * t) for p, q in zip(a, b))


# ------------------------------------------------------------- tiling surfaces

def glass_tower(name, frame, panes, seed, lit, pw=12, ph=18):
    """Office glass: thin frames, most floors lit, somebody still at a desk."""
    cols, rows = 8, 6
    img, d = canvas(cols * pw, rows * ph, frame)
    r = random.Random(seed)
    for j in range(rows):
        warm = r.random() < 0.3
        for i in range(cols):
            x, y = i * pw, j * ph
            on = r.random() < lit
            c = rgb(r.choice(panes[:3] if not warm else panes[3:])) if on else rgb(r.choice(("16203c", "1c2a4c", "121a30")))
            d.rectangle((x + 1, y + 2, x + pw - 2, y + ph - 4), fill=c + (255,))
            if on:
                d.rectangle((x + 1, y + 2, x + pw - 2, y + 3), fill=mix(c, (255, 255, 255), 0.55) + (255,))
                d.rectangle((x + 1, y + ph - 8, x + pw - 2, y + ph - 4), fill=mix(c, (10, 14, 40), 0.45) + (255,))
                k = r.random()
                if k < 0.25:
                    d.rectangle((x + 4, y + ph - 10, x + 7, y + ph - 4), fill=(26, 28, 52, 255))
                    d.rectangle((x + 5, y + ph - 12, x + 6, y + ph - 11), fill=(26, 28, 52, 255))
                elif k < 0.4:
                    d.rectangle((x + 1, y + 2, x + pw - 2, y + 2 + r.randrange(3, 9)), fill=mix(c, (30, 36, 70), 0.35) + (255,))
            else:
                d.line((x + 2, y + ph - 6, x + pw - 4, y + 3), fill=(44, 62, 104, 255))
        shade(img, (0, j * ph + ph - 3, cols * pw - 1, j * ph + ph - 3), 1.7)
    save(name, img, 40)


def pale_stone():
    img = surface(96, 64, "8f8ea6", 14, 0.12, 24)
    for j, y in enumerate((0, 32)):
        shade(img, (0, y, 95, y), 0.6)
        shade(img, (0, y + 1, 95, y + 1), 1.2)
        for x in ((0, 48) if j == 0 else (24, 72)):
            shade(img, (x, y, x, y + 31), 0.65)
            shade(img, (x + 1, y, x + 1, y + 31), 1.12)
    save("pale_stone", img)


def light_paving():
    img = surface(64, 64, "7c7b94", 23, 0.14, 16)
    r = random.Random(3)
    for y in range(0, 64, 16):
        for x in range(0, 64, 16):
            shade(img, (x, y, x + 15, y + 15), r.choice((0.86, 0.95, 1.0, 1.08)))
            shade(img, (x, y, x + 15, y), 0.62)
            shade(img, (x, y, x, y + 15), 0.68)
    save("light_paving", img)


def wet_road():
    """Asphalt still wet from the evening, with the signs lying in it."""
    img = surface(128, 96, "2c2c44", 33, 0.22, 24)
    r = random.Random(9)
    d = ImageDraw.Draw(img, "RGBA")
    over = Image.new("RGBA", img.size, (0, 0, 0, 0))
    o = ImageDraw.Draw(over)
    for c in ("ff5fae", "4fd8ff", "ffc36a", "8f7bff", "ff5fae", "4fd8ff"):
        x, y = r.randrange(0, 100), r.randrange(4, 80)
        for i in range(r.randrange(5, 9)):
            w = r.randrange(6, 26)
            o.rectangle((x + r.randrange(-3, 4), y + i * 2, x + w, y + i * 2), fill=rgb(c) + (92,))
    save("wet_road", Image.alpha_composite(img, over), 40)


def zebra():
    """The crossing: one stripe and one gap, painted a hundred times over."""
    img = surface(40, 64, "33334c", 44, 0.18, 12)
    img.paste(surface(20, 64, "c9cbe0", 45, 0.12, 12), (0, 0))
    r = random.Random(6)
    px = img.load()
    for _ in range(80):
        px[r.randrange(20), r.randrange(64)] = (120, 120, 146, 255)
    save("zebra", img)


def clinic_tile():
    img = surface(64, 64, "ccd8e4", 51, 0.05, 32)
    for y in range(0, 64, 32):
        for x in range(0, 64, 32):
            shade(img, (x, y, x + 31, y), 0.8)
            shade(img, (x, y, x, y + 31), 0.84)
            shade(img, (x + 1, y + 1, x + 31, y + 1), 1.08)
    save("clinic_tile", img)


def clinic_floor():
    img = surface(64, 32, "b4c4d6", 52, 0.07, 32)
    for x in range(0, 64, 9):  # polished: the ceiling lights lie in it
        shade(img, (x, 0, x + 2, 31), 1.1)
    shade(img, (0, 0, 63, 0), 0.75)
    save("clinic_floor", img)


def ward_panel():
    """Behind the staff door: the same tiles with the lights off and the cables in."""
    img = surface(64, 64, "4c5478", 53, 0.2, 16)
    d = ImageDraw.Draw(img)
    for y in (0, 32):
        shade(img, (0, y, 63, y), 0.5)
        shade(img, (0, y + 1, 63, y + 1), 1.2)
    for x in (0, 32):
        shade(img, (x, 0, x, 63), 0.55)
    for x, c in ((8, "b45cff"), (11, "2a2446"), (14, "2a2446"), (45, "2a2446"), (48, "7a3ac0")):
        d.line((x, 0, x, 63), fill=rgb(c) + (255,))
    save("ward_panel", img)


def loom_weave():
    """The Loom's own wall: violet threads pulled through black glass."""
    img = surface(96, 96, "241c40", 54, 0.25, 12)
    d = ImageDraw.Draw(img)
    r = random.Random(20)
    for i in range(14):
        x = r.randrange(96)
        pts = [(x + math.sin(y * 0.0655 * r.choice((1, 2)) + i) * 7, y) for y in range(0, 100, 4)]
        c = rgb(r.choice(("7a3ac0", "4a2a86", "b45cff", "3a2470")))
        for ox in (-96, 0, 96):
            d.line([(px + ox, y) for px, y in pts], fill=c + (255,))
    for y in (0, 48):
        shade(img, (0, y, 95, y + 1), 0.45)
    save("loom_weave", img)


def arcade_wall():
    img = surface(64, 64, "3a2c6a", 55, 0.12, 16)
    d = ImageDraw.Draw(img)
    r = random.Random(4)
    for _ in range(9):
        x, y = r.randrange(4, 56), r.randrange(4, 56)
        c = rgb(r.choice(("ff5fae", "4fd8ff", "ffc36a"))) + (255,)
        k = r.randrange(3)
        if k == 0:
            d.line((x, y + 4, x + 3, y, x + 6, y + 4), fill=c)
        elif k == 1:
            d.rectangle((x, y, x + 3, y + 3), outline=c)
        else:
            d.line((x, y, x + 5, y), fill=c)
    save("arcade_wall", img)


def carpet():
    img = surface(64, 32, "3c2060", 56, 0.2, 8)
    d = ImageDraw.Draw(img)
    for i in range(4):
        d.arc((i * 16 - 4, 4, i * 16 + 14, 26), 200, 340, fill=rgb(("ff5fae", "4fd8ff")[i % 2]) + (255,))
    save("carpet", img)


def gala_wall():
    """Skyline Gardens indoors: dark walnut, brass, and no fingerprints."""
    img = surface(64, 96, "5a3c4c", 57, 0.12, 24)
    for x in (0, 32):
        shade(img, (x, 0, x, 95), 0.5)
        shade(img, (x + 1, 0, x + 1, 95), 1.25)
    d = ImageDraw.Draw(img)
    for y in (6, 64):
        d.rectangle((0, y, 63, y + 1), fill=rgb("d8a860") + (255,))
        d.line((0, y + 2, 63, y + 2), fill=(50, 26, 34, 255))
    for x in (6, 38):
        d.rectangle((x, 14, x + 19, 56), outline=(136, 98, 92, 255))
    save("gala_wall", img)


def marble():
    img = surface(96, 48, "b8aebc", 58, 0.1, 24)
    d = ImageDraw.Draw(img)
    r = random.Random(7)
    for _ in range(7):
        x, y = r.randrange(96), 0
        while y < 48:
            nx, ny = x + r.randrange(-6, 7), y + r.randrange(3, 9)
            d.line((x, y, nx, ny), fill=(148, 134, 158, 255))
            x, y = nx, ny
    shade(img, (0, 0, 95, 0), 0.7)
    save("marble", img)


def hedge():
    img = surface(64, 32, "2f6a5a", 59, 0.4, 6)
    r = random.Random(5)
    px = img.load()
    for _ in range(120):
        x, y = r.randrange(64), r.randrange(32)
        px[x, y] = (110, 190, 140, 255) if r.random() < 0.6 else (24, 48, 54, 255)
    for _ in range(10):
        px[r.randrange(64), r.randrange(32)] = (255, 226, 170, 255)
    save("hedge", img)


def back_brick():
    """The backs of the bright shops: old glazed brick nobody repaints."""
    img = surface(64, 48, "565a80", 60, 0.2, 12)
    r = random.Random(2)
    for j, y in enumerate(range(0, 48, 6)):
        shade(img, (0, y, 63, y), 0.58)
        for x in range(0 if j % 2 else 8, 64, 16):
            shade(img, (x, y, x, y + 5), 0.6)
            if r.random() < 0.2:
                shade(img, (x + 1, y + 1, min(63, x + 15), y + 5), r.choice((0.75, 1.25)))
    save("back_brick", img)


def station_tile():
    img = surface(64, 64, "8aa0a8", 61, 0.12, 16)
    r = random.Random(12)
    for y in range(0, 64, 8):
        for x in range(0 if (y // 8) % 2 else 8, 64, 16):
            shade(img, (x, y, min(63, x + 15), y + 7), r.choice((0.85, 0.95, 1.0, 1.05)))
            shade(img, (x, y, x, y + 7), 0.55)
        shade(img, (0, y, 63, y), 0.55)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 40, 63, 45), fill=rgb("d86a4a") + (255,))
    shade(img, (0, 40, 63, 40), 1.3)
    save("station_tile", img)


def quarantine_wall():
    """Poured in one night across a working platform."""
    img = surface(96, 96, "70708a", 62, 0.22, 24)
    d = ImageDraw.Draw(img)
    for y in (0, 48):
        shade(img, (0, y, 95, y + 1), 0.6)
    for x in range(8, 96, 24):
        for y in (10, 58):
            d.rectangle((x, y, x + 2, y + 2), fill=(40, 40, 56, 255))
    for x in range(0, 96, 16):
        d.polygon([(x, 95), (x + 8, 95), (x + 16, 86), (x + 8, 86)], fill=rgb("e0b040") + (255,))
    save("quarantine_wall", img)


# ------------------------------------------------------------- shopfronts (3 m high)

def shopfront(name, title, sign, glow, inside, seed, kind):
    w, h = 112, 62
    img, d = canvas(w, h, "24243c")
    g, r = rgb(glow), random.Random(seed)
    d.rectangle((0, 0, w - 1, 12), fill=mix(rgb(sign), (0, 0, 0), 0.1) + (255,))
    d.rectangle((0, 12, w - 1, 12), fill=mix(rgb(sign), (0, 0, 0), 0.5) + (255,))
    text(d, w // 2, 1, title, "ffffff", middle=True)
    d.rectangle((3, 15, w - 4, 58), fill=g + (255,))
    d.rectangle((3, 15, w - 4, 19), fill=mix(g, (255, 255, 255), 0.6) + (255,))
    d.rectangle((3, 46, w - 4, 58), fill=mix(g, rgb(inside), 0.5) + (255,))
    dark = rgb(inside)
    if kind == "clothes":
        for x in (12, 26, 76, 92):
            c = rgb(r.choice(("b84a78", "3a4a8a", "e8e0d0", "343048", "c88a4a")))
            d.ellipse((x + 2, 22, x + 6, 27), fill=dark + (255,))
            d.polygon([(x, 28), (x + 8, 28), (x + 10, 46), (x - 2, 46)], fill=c + (255,))
            d.line((x + 2, 46, x + 2, 56), fill=dark + (255,), width=2)
            d.line((x + 6, 46, x + 6, 56), fill=dark + (255,), width=2)
    elif kind == "cafe":
        for x in (10, 30, 74, 92):
            d.rectangle((x - 3, 44, x + 11, 45), fill=dark + (255,))
            d.rectangle((x + 3, 46, x + 4, 57), fill=dark + (255,))
            if r.random() < 0.8:
                d.ellipse((x + 1, 27, x + 7, 33), fill=dark + (255,))
                d.rectangle((x, 34, x + 8, 43), fill=dark + (255,))
        for x in range(8, 104, 16):
            d.line((x, 15, x, 21), fill=dark + (255,))
            d.rectangle((x - 2, 21, x + 2, 23), fill=(255, 246, 210, 255))
    elif kind == "screens":
        for y in (22, 36):
            for x in range(8, 104, 17):
                if 46 < x < 66:
                    continue
                c = rgb(r.choice(("4fd8ff", "ff5fae", "b45cff", "ffe08a", "5cff9a")))
                d.rectangle((x, y, x + 13, y + 10), fill=(20, 20, 36, 255))
                d.rectangle((x + 1, y + 1, x + 12, y + 8), fill=c + (255,))
                d.line((x + 2, y + 6, x + 6, y + 3, x + 11, y + 7), fill=(255, 255, 255, 255))
    elif kind == "sweets":
        for y in (26, 36, 46):
            d.rectangle((6, y + 6, 105, y + 7), fill=dark + (255,))
            for x in range(9, 102, 6):
                if not 47 < x < 62:
                    d.rectangle((x, y + 2, x + 3, y + 5), fill=rgb(r.choice(("ff8fb8", "fff0c8", "b8743a", "8fe0c0", "e04a5a"))) + (255,))
    for x in (0, 1, 2, 44, 45, 66, 67, w - 3, w - 2, w - 1):
        d.line((x, 13, x, h - 1), fill=(46, 46, 74, 255))
    d.rectangle((46, 17, 65, 59), fill=mix(g, (255, 255, 255), 0.25) + (255,))  # the doors, open
    d.line((55, 17, 55, 59), fill=(70, 70, 104, 255))
    d.rectangle((52, 36, 53, 42), fill=(60, 60, 90, 255))
    d.rectangle((58, 36, 59, 42), fill=(60, 60, 90, 255))
    d.rectangle((0, 59, w - 1, h - 1), fill=(60, 60, 88, 255))
    save(name, img, 48)


def back_door(name, colour, sign=None):
    img, d = canvas(30, 50, colour)
    c = rgb(colour)
    d.rectangle((0, 0, 29, 49), outline=mix(c, (0, 0, 0), 0.6) + (255,), width=2)
    d.rectangle((4, 5, 25, 20), fill=mix(c, (0, 0, 0), 0.25) + (255,), outline=mix(c, (255, 255, 255), 0.25) + (255,))
    d.rectangle((4, 26, 25, 45), fill=mix(c, (0, 0, 0), 0.2) + (255,), outline=mix(c, (255, 255, 255), 0.2) + (255,))
    d.rectangle((23, 22, 25, 25), fill=(230, 220, 190, 255))
    if sign:
        d.rectangle((6, 8, 23, 17), fill=rgb(sign) + (255,))
    save(name, img)


def clinic_doors():
    img, d = canvas(64, 54, "e8f2fa")
    for x in (3, 33):
        d.rectangle((x, 4, x + 27, 53), fill=(150, 214, 236, 255), outline=(108, 140, 172, 255))
        d.line((x + 5, 40, x + 20, 10), fill=(214, 244, 252, 255), width=2)
    d.rectangle((28, 24, 30, 38), fill=(240, 250, 255, 255))
    d.rectangle((33, 24, 35, 38), fill=(240, 250, 255, 255))
    save("clinic_doors", img)


# ------------------------------------------------------------- things to stand near

def claw_machine(name, trim, seed):
    img, d = canvas(28, 44, trim)
    r = random.Random(seed)
    d.rectangle((0, 0, 27, 43), outline=mix(rgb(trim), (0, 0, 0), 0.5) + (255,))
    d.rectangle((2, 2, 25, 6), fill=(255, 240, 200, 255))
    d.rectangle((3, 8, 24, 28), fill=(188, 226, 255, 255))
    d.line((13, 8, 13, 14), fill=(70, 70, 100, 255))
    d.line((10, 18, 13, 14, 16, 18), fill=(70, 70, 100, 255))
    for x in range(4, 23, 4):
        c = rgb(r.choice(("ff8fb8", "ffe08a", "8fe0c0", "f4f4ff", "b48aff"))) + (255,)
        d.ellipse((x, 22 + r.randrange(2), x + 5, 28), fill=c)
        d.point((x + 2, 25), fill=(40, 30, 50, 255))
    d.rectangle((3, 30, 24, 33), fill=(50, 46, 76, 255))
    d.ellipse((7, 29, 10, 32), fill=(255, 70, 90, 255))
    d.rectangle((15, 36, 23, 41), fill=(26, 24, 44, 255))
    save(name, img)


def cabinet(name, side, screen, seed):
    img, d = canvas(24, 40)
    d.polygon([(2, 0), (21, 0), (23, 10), (21, 22), (23, 39), (0, 39), (2, 22), (0, 10)], fill=rgb(side) + (255,))
    d.rectangle((3, 1, 20, 5), fill=(255, 232, 170, 255))
    d.rectangle((4, 8, 19, 20), fill=(12, 12, 28, 255))
    r = random.Random(seed)
    for _ in range(11):
        x, y = r.randrange(5, 18), r.randrange(9, 19)
        d.rectangle((x, y, x + 1, y), fill=rgb(r.choice((screen, "ffffff", screen))) + (255,))
    d.line((6, 18, 17, 18), fill=rgb(screen) + (255,))
    d.rectangle((2, 23, 21, 26), fill=(40, 36, 60, 255))
    for x, c in ((5, "ff4a5a"), (12, "ffe08a"), (16, "4fd8ff")):
        d.rectangle((x, 23, x + 1, 24), fill=rgb(c) + (255,))
    d.rectangle((8, 30, 15, 35), fill=mix(rgb(side), (0, 0, 0), 0.5) + (255,))
    save(name, img)


def capsule_machines():
    img, d = canvas(48, 36)
    for i, c in enumerate(("e0506a", "4a8ae0", "e0a84a", "5ab88a")):
        x = i * 12
        for y in (0, 18):
            d.rectangle((x, y, x + 10, y + 16), fill=rgb(c) + (255,), outline=mix(rgb(c), (0, 0, 0), 0.5) + (255,))
            d.rectangle((x + 2, y + 2, x + 8, y + 8), fill=(206, 230, 250, 255))
            for k in range(3):
                d.ellipse((x + 2 + k * 2, y + 5, x + 4 + k * 2, y + 7), fill=rgb(("ff8fb8", "ffe08a", "8fe0ff")[(k + i) % 3]) + (255,))
            d.rectangle((x + 4, y + 11, x + 6, y + 13), fill=(250, 250, 250, 255))
    save("capsule_machines", img)


def cradle():
    """A patient in one of the clinic's cradles, seen from the side."""
    img, d = canvas(56, 42)
    d.rectangle((2, 34, 53, 37), fill=(116, 126, 160, 255))
    d.rectangle((8, 38, 11, 41), fill=(76, 82, 116, 255))
    d.rectangle((44, 38, 47, 41), fill=(76, 82, 116, 255))
    d.polygon([(0, 34), (4, 24), (52, 24), (55, 34)], fill=(196, 210, 230, 255))
    d.ellipse((5, 17, 14, 26), fill=(206, 170, 158, 255))
    d.pieslice((4, 16, 13, 25), 120, 300, fill=(56, 50, 66, 255))
    d.polygon([(14, 22), (46, 24), (52, 28), (14, 29)], fill=(228, 236, 246, 255))
    d.line((16, 24, 46, 26), fill=(250, 252, 255, 255))
    d.arc((0, 4, 55, 44), 180, 360, fill=(132, 176, 220, 255))
    d.line((9, 0, 9, 16), fill=rgb("b45cff") + (255,), width=2)
    d.line((12, 0, 11, 17), fill=rgb("e6c4ff") + (255,))
    d.rectangle((46, 30, 51, 32), fill=rgb("5cff9a") + (255,))
    save("cradle", img)


def line_spool():
    """What the lines run into, over every cradle."""
    img, d = canvas(30, 26)
    d.rectangle((0, 0, 29, 7), fill=(92, 98, 134, 255))
    d.line((0, 0, 29, 0), fill=(170, 176, 210, 255))
    d.ellipse((5, 4, 24, 23), fill=(48, 42, 82, 255), outline=(140, 122, 200, 255))
    for k in range(3):
        d.arc((8 + k * 2, 7 + k * 2, 21 - k * 2, 20 - k * 2), 0, 360, fill=rgb(("7a3ac0", "b45cff", "e6c4ff")[k]) + (255,))
    save("line_spool", img)


def reception():
    img, d = canvas(120, 26, "dbe8f4")
    d.rectangle((0, 0, 119, 3), fill=(250, 253, 255, 255))
    d.rectangle((0, 4, 119, 4), fill=(128, 156, 190, 255))
    d.rectangle((0, 22, 119, 25), fill=(120, 146, 180, 255))
    d.rectangle((0, 8, 119, 9), fill=rgb("5fd0ff") + (255,))
    text(d, 60, 11, "WELCOME", "7aa8d0", middle=True)
    save("reception", img)


def bench():
    img, d = canvas(52, 20)
    for y in (0, 4, 9):
        d.rectangle((0, y, 51, y + 2), fill=(176, 142, 122, 255))
        d.line((0, y + 2, 51, y + 2), fill=(96, 72, 84, 255))
    for x in (5, 43):
        d.rectangle((x, 0, x + 2, 19), fill=(74, 76, 110, 255))
    save("bench", img)


def city_tree(name, leaf, lights, seed):
    img, d = canvas(56, 84)
    r = random.Random(seed)
    d.line((28, 83, 27, 44), fill=(86, 66, 84, 255), width=4)
    d.line((27, 56, 16, 40), fill=(86, 66, 84, 255), width=2)
    d.line((28, 52, 40, 36), fill=(86, 66, 84, 255), width=2)
    c = rgb(leaf)
    for k, t in ((60, 0.45), (70, 0.0), (45, 0.3)):
        for _ in range(k):
            a, q = r.random() * math.tau, math.sqrt(r.random())
            x, y = 28 + math.cos(a) * 25 * q, 26 + math.sin(a) * 23 * q
            s = r.randrange(2, 5)
            col = mix(c, (20, 16, 50), t) if t != 0.3 else mix(c, (255, 255, 255), 0.35)
            d.ellipse((x - s, y - s, x + s, y + s), fill=col + (255,))
    for _ in range(34):
        a, q = r.random() * math.tau, math.sqrt(r.random())
        d.point((28 + math.cos(a) * 24 * q, 26 + math.sin(a) * 22 * q), fill=rgb(lights) + (255,))
    save(name, img, 48)


def planter():
    img, d = canvas(48, 24, "9290aa")
    d.rectangle((0, 8, 47, 23), fill=(134, 132, 158, 255))
    d.rectangle((0, 8, 47, 9), fill=(186, 186, 210, 255))
    d.rectangle((0, 22, 47, 23), fill=(76, 74, 100, 255))
    d.rectangle((0, 0, 47, 7), fill=(44, 104, 88, 255))
    r = random.Random(3)
    for _ in range(40):
        d.point((r.randrange(48), r.randrange(8)), fill=rgb(r.choice(("8fe0b0", "ff9ac8", "fff0f8"))) + (255,))
    save("planter", img)


def missing_posters():
    """Six faces and a phone number, pasted over each other."""
    img, d = canvas(64, 44)
    r = random.Random(31)
    for i, (x, y) in enumerate(((1, 3), (22, 0), (43, 4), (6, 23), (27, 21), (46, 24))):
        d.rectangle((x, y, x + 16, y + 19), fill=rgb(("f0ead8", "e4dccc", "f4f0e4")[i % 3]) + (255,), outline=(150, 140, 140, 255))
        d.rectangle((x + 4, y + 5, x + 12, y + 12), fill=(166, 170, 186, 255))
        d.ellipse((x + 6, y + 5, x + 10, y + 9), fill=rgb(r.choice(("c89a86", "8a6252", "e0b8a0"))) + (255,))
        d.rectangle((x + 5, y + 10, x + 11, y + 12), fill=(70, 70, 104, 255))
        d.line((x + 2, y + 2, x + 14, y + 2), fill=(196, 50, 60, 255), width=2)
        d.line((x + 3, y + 15, x + 13, y + 15), fill=(90, 90, 100, 255))
        d.line((x + 5, y + 17, x + 11, y + 17), fill=(90, 90, 100, 255))
    save("missing_posters", img)


def turnstiles():
    img, d = canvas(64, 26)
    for x in range(0, 64, 16):
        d.rectangle((x, 4, x + 7, 25), fill=(150, 160, 186, 255), outline=(76, 84, 116, 255))
        d.rectangle((x + 1, 5, x + 6, 7), fill=rgb("ff5a5a") + (255,))
        d.rectangle((x + 8, 10, x + 15, 12), fill=(210, 90, 80, 255))
    save("turnstiles", img)


def train_side():
    """The last train, still waiting with its lights on."""
    img, d = canvas(128, 58, "c2ccda")
    d.rectangle((0, 0, 127, 4), fill=(108, 116, 146, 255))
    d.rectangle((0, 38, 127, 42), fill=rgb("ef7a4a") + (255,))
    d.rectangle((0, 52, 127, 57), fill=(66, 68, 98, 255))
    for x in (6, 72):
        d.rectangle((x, 12, x + 30, 30), fill=(255, 226, 168, 255), outline=(84, 92, 124, 255), width=2)
        d.rectangle((x + 2, 25, x + 28, 28), fill=(196, 128, 98, 255))
    for x in (42, 108):
        d.rectangle((x, 8, x + 18, 51), fill=(168, 178, 200, 255), outline=(84, 92, 124, 255))
        d.rectangle((x + 3, 12, x + 8, 32), fill=(255, 226, 168, 255))
        d.rectangle((x + 10, 12, x + 15, 32), fill=(255, 226, 168, 255))
    save("train_side", img, 40)


def pawn_shelves():
    img, d = canvas(72, 48, "4a3444")
    r = random.Random(77)
    for y in (13, 29, 45):
        d.rectangle((0, y, 71, y + 2), fill=(134, 94, 86, 255))
        x = 3
        while x < 66:
            w, h = r.randrange(4, 10), r.randrange(5, 12)
            c = rgb(r.choice(("d8b060", "8a9ac0", "b85a5a", "6ab0a0", "e4dcc8", "7a5a9a")))
            d.rectangle((x, y - h, x + w, y - 1), fill=c + (255,))
            d.line((x, y - h, x + w, y - h), fill=mix(c, (255, 255, 255), 0.4) + (255,))
            x += w + r.randrange(2, 5)
    save("pawn_shelves", img)


def garden_house():
    """The Kurogane house from its garden, as Sakura remembers it: enormous."""
    img, d = canvas(160, 76, "3a2c38")
    for x in range(0, 160, 32):
        d.rectangle((x, 0, x + 3, 75), fill=(74, 50, 56, 255))
        for i in range(2):
            for j in range(4):
                x0, y0 = x + 5 + i * 13, 12 + j * 14
                d.rectangle((x0, y0, x0 + 11, y0 + 12), fill=(246, 206, 142, 255) if (x // 32) % 3 != 2 else (142, 116, 124, 255))
    d.rectangle((0, 0, 159, 8), fill=(52, 38, 50, 255))
    d.rectangle((0, 68, 159, 75), fill=(112, 78, 70, 255))
    d.line((0, 68, 159, 68), fill=(170, 122, 98, 255))
    save("garden_house", img)


def stone_lantern():
    img, d = canvas(22, 36)
    c, hi, lo = (138, 134, 150, 255), (186, 182, 196, 255), (82, 78, 98, 255)
    d.polygon([(1, 10), (11, 1), (20, 10)], fill=c)
    d.line((1, 10, 20, 10), fill=lo)
    d.rectangle((5, 11, 16, 19), fill=c)
    d.rectangle((8, 13, 13, 18), fill=(255, 212, 130, 255))
    d.rectangle((3, 20, 18, 22), fill=hi)
    d.rectangle((8, 23, 13, 31), fill=c)
    d.rectangle((3, 32, 18, 35), fill=lo)
    save("stone_lantern", img)


# ------------------------------------------------------------- the screens

def scan(img, k=0.86):
    for y in range(0, img.height, 3):
        shade(img, (0, y, img.width - 1, y), k)


def voss_bust(d, cx, base_y, s):
    """Voss at any size: swept silver hair, high collar, violet seams."""
    p = lambda pts: [(cx + x * s, base_y - y * s) for x, y in pts]  # noqa: E731
    coat, skin, sh = rgb("17142a") + (255,), rgb("e2c8cc") + (255,), rgb("a98aa6") + (255,)
    d.polygon(p([(-27, 0), (-25, 13), (-12, 20), (12, 20), (25, 13), (27, 0)]), fill=coat)
    d.polygon(p([(-6, 16), (6, 16), (6, 26), (-6, 26)]), fill=sh)
    d.polygon(p([(-9, 40), (-8, 28), (-3, 21), (3, 21), (8, 28), (9, 40), (7, 48), (-7, 48)]), fill=skin)
    d.polygon(p([(3, 21), (8, 28), (9, 40), (7, 48), (4, 48), (5, 34)]), fill=sh)
    d.polygon(p([(-10, 40), (-10, 48), (-5, 55), (4, 56), (10, 50), (11, 38), (9, 38), (8, 45), (2, 49), (-6, 47), (-9, 42)]), fill=rgb("8f90a8") + (255,))
    d.line(p([(-8, 48), (-2, 53), (6, 53)]), fill=rgb("e2e4f2") + (255,), width=max(1, int(s)))
    d.line(p([(-6, 40), (-2, 39)]), fill=(40, 34, 56, 255), width=max(1, int(s)))
    d.line(p([(2, 39), (6, 40)]), fill=(40, 34, 56, 255), width=max(1, int(s)))
    for x in (-4, 4):
        d.rectangle([*p([(x - 1.2, 38)])[0], *p([(x + 1.2, 36.6)])[0]], fill=rgb("e8f6ff") + (255,))
    d.line(p([(-3, 27), (3, 28)]), fill=rgb("9a5a72") + (255,), width=max(1, int(s * 0.8)))
    d.polygon(p([(-14, 16), (-12, 30), (-4, 19)]), fill=coat)
    d.polygon(p([(14, 16), (12, 30), (4, 19)]), fill=coat)
    v = rgb("b45cff") + (255,)
    d.line(p([(-12, 29), (-5, 18), (0, 8)]), fill=v, width=max(1, int(s * 0.8)))
    d.line(p([(12, 29), (5, 18), (0, 8), (0, 0)]), fill=v, width=max(1, int(s * 0.8)))
    d.line(p([(-24, 12), (-15, 14), (-12, 6)]), fill=v)
    d.line(p([(24, 12), (15, 14), (12, 6)]), fill=v)


def big_screens():
    """The wide screens over the crossing share one size, so the game can swap them."""
    w, h = 176, 100

    def back(top, bottom):
        img, d = canvas(w, h, top)
        for y in range(h):
            t = round(y / h * 9) / 9
            d.line((0, y, w, y), fill=mix(rgb(top), rgb(bottom), t) + (255,))
        return img, d

    img, d = back("5a3ab0", "e88ac8")
    for r in range(80, 20, -14):
        d.ellipse((52 - r, 52 - r, 52 + r, 52 + r), outline=(200, 160, 255, 255))
    voss_bust(d, 52, 100, 1.6)
    text(d, 98, 22, "TOGETHER", "ffffff", big(21))
    text(d, 98, 41, "WE CURE", "ffffff", big(21))
    text(d, 99, 68, "ARCHON FUND", "ffe6ff")
    scan(img, 0.93)
    save("screen_voss", img, 64)

    img, d = back("eaf6ff", "8fd4f4")
    d.ellipse((14, 18, 78, 82), outline=rgb("4a90d8") + (255,), width=4)
    d.rectangle((41, 32, 51, 68), fill=rgb("4a90d8") + (255,))
    d.rectangle((28, 45, 64, 55), fill=rgb("4a90d8") + (255,))
    text(d, 88, 16, "NOBODY", "2a5a9a", big(24))
    text(d, 88, 38, "WAITS ALONE", "2a5a9a", big(17))
    text(d, 89, 64, "ARCHON CURE", "3a78b8")
    text(d, 89, 74, "CLINIC", "3a78b8")
    scan(img, 0.95)
    save("screen_cure", img, 48)

    img, d = back("ff5fae", "ffb45a")
    r = random.Random(1)
    for _ in range(26):
        x, y, s = r.randrange(w), r.randrange(h), r.randrange(3, 13)
        d.ellipse((x, y, x + s, y + s), outline=(255, 226, 240, 255))
    d.rounded_rectangle((22, 14, 52, 88), 6, fill=(70, 230, 220, 255), outline=(255, 255, 255, 255), width=2)
    d.rectangle((22, 38, 52, 60), fill=(255, 255, 255, 255))
    text(d, 37, 44, "PIKO", "ff3f8e", middle=True)
    text(d, 66, 22, "PIKO!", "ffffff", big(40))
    text(d, 68, 66, "SODA FOR TOMORROW", "ffffff")
    scan(img, 0.94)
    save("screen_soda", img, 48)

    img, d = back("101830", "28406a")
    text(d, 12, 8, "ACT NOW", "ffd070", big(20))
    text(d, 12, 32, "14,208,551", "ffffff", big(36))
    text(d, 13, 68, "RAISED FOR THE CURE TONIGHT", "9fd8ff")
    d.rectangle((13, 80, 163, 87), outline=(159, 216, 255, 255))
    d.rectangle((15, 82, 128, 85), fill=rgb("5cff9a") + (255,))
    scan(img, 0.92)
    save("screen_fund", img, 40)

    # What the crew puts up there: Ward Zero, filmed by hand in the dark.
    img, d = back("181a34", "2c2450")
    for i in range(5):
        x = 6 + i * 34
        d.rectangle((x, 60, x + 27, 66), fill=(110, 122, 160, 255))
        d.polygon([(x, 60), (x + 3, 52), (x + 25, 52), (x + 27, 60)], fill=(150, 164, 196, 255))
        d.ellipse((x + 2, 46, x + 8, 53), fill=(176, 146, 146, 255))
        d.line((x + 5, 0, x + 5, 46), fill=rgb("b45cff") + (255,), width=2)
    text(d, 6, 76, "HOLD TWO: PATIENTS, 212", "ffffff")
    text(d, 6, 86, "RETURNS: NONE", "ff6a6a")
    n = np.random.default_rng(3)
    for _ in range(9):
        y = int(n.integers(0, h - 3))
        shade(img, (0, y, w - 1, y + 1), 1.5)
    scan(img, 0.8)
    save("screen_truth", img, 40)

    # What the city sees a minute later.
    img, d = back("5a1020", "2a0c1c")
    for i, (hair, coat, eye) in enumerate((("1c1a26", "3a2a30", "ff9a3c"), ("d85a92", "5a3050", "ffb0d8"))):
        cx = 36 + i * 46
        d.rectangle((cx - 19, 14, cx + 19, 72), fill=(210, 206, 214, 255))
        d.polygon([(cx - 17, 72), (cx - 12, 56), (cx + 12, 56), (cx + 17, 72)], fill=rgb(coat) + (255,))
        d.ellipse((cx - 9, 28, cx + 9, 54), fill=(224, 190, 172, 255))
        d.pieslice((cx - 13, 20, cx + 13, 52), 170, 370, fill=rgb(hair) + (255,))
        d.polygon([(cx - 11, 30), (cx - 2, 40), (cx + 2, 30), (cx + 8, 39), (cx + 11, 30)], fill=rgb(hair) + (255,))
        for ex in (-4, 4):
            d.rectangle((cx + ex - 1, 42, cx + ex + 1, 43), fill=rgb(eye) + (255,))
    text(d, 112, 14, "THEY", "ffffff", big(22))
    text(d, 112, 32, "ATTACKED", "ffffff", big(18))
    text(d, 112, 48, "THE SICK", "ffffff", big(18))
    d.rectangle((0, 80, w, 93), fill=(255, 74, 74, 255))
    text(d, w // 2, 82, "BEACON: REPORT ANY SIGHTING", "ffffff", middle=True)
    scan(img, 0.9)
    save("screen_wanted", img, 48)


def tall_screen(name, words, top, bottom, ink, shape):
    img, d = canvas(44, 128, top)
    for y in range(128):
        d.line((0, y, 43, y), fill=mix(rgb(top), rgb(bottom), round(y / 128 * 8) / 8) + (255,))
    c = rgb(ink) + (255,)
    if shape == "ring":
        for k in range(3):
            d.ellipse((6 + k * 5, 10 + k * 5, 37 - k * 5, 41 - k * 5), outline=c, width=2)
    elif shape == "bolt":
        d.polygon([(26, 8), (10, 30), (20, 30), (15, 46), (34, 22), (23, 22)], fill=c)
    elif shape == "face":
        voss_bust(d, 22, 56, 0.85)
    elif shape == "wave":
        for k in range(5):
            d.line([(x, 14 + k * 7 + math.sin(x * 0.3 + k) * 3) for x in range(4, 41, 2)], fill=c, width=2)
    y = 62
    for word in words:
        text(d, 22, y, word, ink, big(17 if len(word) < 6 else 13), middle=True)
        y += 17
    d.rectangle((0, 0, 43, 127), outline=(40, 40, 70, 255))
    scan(img, 0.93)
    save(name, img, 40)


def blade_sign(name, word, colour, back="1a1830"):
    """A sign hung out from a wall, letters stacked."""
    h = 9 * len(word) + 9
    img, d = canvas(18, h, back)
    d.rectangle((0, 0, 17, h - 1), outline=rgb(colour) + (255,))
    d.rectangle((1, 1, 16, h - 2), outline=mix(rgb(colour), (0, 0, 0), 0.6) + (255,))
    for i, ch in enumerate(word):
        text(d, 9, 3 + i * 9, ch, "ffffff" if i % 2 == 0 else colour, middle=True)
    save(name, img)


def flat_sign(name, word, ink, back, w=None, size=16):
    font = big(size)
    probe = ImageDraw.Draw(Image.new("RGBA", (4, 4)))
    w = w or int(probe.textlength(word, font=font)) + 14
    img, d = canvas(w, size + 6, back)
    d.rectangle((0, 0, w - 1, size + 5), outline=rgb(ink) + (255,))
    text(d, w // 2, 0, word, ink, font, middle=True)
    save(name, img)


def skies():
    """Night over a city that never turned a light off: the glow reaches the clouds."""
    w, h = 512, 256
    stops = [(0.0, "0c1030"), (0.22, "1a1c50"), (0.36, "3a2f7a"), (0.45, "7a4a9c"), (0.50, "d878a8"), (0.53, "ffb890"), (0.6, "3a2c60"), (1.0, "161430")]
    t = np.linspace(0, 1, h)
    cols = np.array([rgb(c) for _, c in stops], float)
    arr = np.stack([np.interp(t, [s for s, _ in stops], cols[:, i]) for i in range(3)], 1)[:, None, :].repeat(w, 1)
    n = np.round((noise(w, h, 15, 48) * 0.55 + noise(w, h, 16, 14) * 0.3 + noise(w, h, 17, 5) * 0.15) * 10) / 10
    band = np.clip(1 - np.abs(t - 0.38) / 0.2, 0, 1)[:, None]
    arr += np.array([90, 50, 90]) * (np.clip((n - 0.45) * 2.4, 0, 1) * band)[..., None]
    r = np.random.default_rng(8)
    for _ in range(170):
        y, x = int(r.integers(0, int(h * 0.3))), int(r.integers(0, w))
        arr[y, x] = (190, 200, 255)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    img.resize((1024, 512), Image.Resampling.NEAREST).quantize(64, dither=Image.Dither.NONE).convert("RGB").save(OUT / "centre_sky.png")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    cold = ("8fd0ff", "b8e6ff", "6aa8f0", "ffe0a0", "ffc88a")
    glass_tower("tower_blue", "2c3868", cold, 71, 0.72)
    glass_tower("tower_violet", "3a2f6c", ("c0a8ff", "9fc8ff", "e0b8ff", "ffd0a8", "ffb0c8"), 72, 0.62)
    glass_tower("tower_white", "5a6a98", ("e8f6ff", "c8e8ff", "b0dcff", "fff0d0", "ffe4c0"), 73, 0.8, 16, 18)
    pale_stone(); light_paving(); wet_road(); zebra(); clinic_tile(); clinic_floor(); ward_panel(); loom_weave()
    arcade_wall(); carpet(); gala_wall(); marble(); hedge(); back_brick(); station_tile(); quarantine_wall()
    shopfront("shop_clothes", "NOVA & CO", "b83a78", "ffd9ea", "4a3458", 1, "clothes")
    shopfront("shop_cafe", "CAFE LUMEN", "7a4a34", "ffcf8a", "4a2a34", 2, "cafe")
    shopfront("shop_screens", "HIKARI ELECTRIC", "2a62b8", "bfe4ff", "2a3a68", 3, "screens")
    shopfront("shop_sweets", "SUGAR DISTRICT", "c84a6a", "fff0d8", "7a4458", 4, "sweets")
    back_door("door_service", "6a7094", "e0b040")
    back_door("door_wood", "8a5a48")
    back_door("door_ward", "b8c6dc", "5fd0ff")
    clinic_doors()
    claw_machine("claw_pink", "ff6fa8", 1)
    claw_machine("claw_blue", "4a9af0", 2)
    cabinet("cabinet_a", "d83a6a", "5cff9a", 1)
    cabinet("cabinet_b", "3a5ad8", "ffb03a", 2)
    cabinet("cabinet_c", "6a3ab8", "4fd8ff", 3)
    capsule_machines(); cradle(); line_spool(); reception(); bench(); planter(); missing_posters()
    city_tree("tree_lights", "4a8a7a", "ffe6a8", 1)
    city_tree("plum_tree", "f0a0c0", "ffffff", 2)
    turnstiles(); train_side(); pawn_shelves(); garden_house(); stone_lantern()
    big_screens()
    tall_screen("tall_voss", ("HE", "SEES", "US ALL"), "3a2a80", "c878d0", "ffffff", "face")
    tall_screen("tall_neon", ("NIGHT", "MODE"), "0c1c40", "2ab8d8", "eaffff", "ring")
    tall_screen("tall_volt", ("ZAP", "NOODLE"), "ff8a3a", "ffd84a", "5a1a3a", "bolt")
    tall_screen("tall_music", ("LIVE", "TONIGHT"), "d83a8a", "4a2a90", "fff0ff", "wave")
    for name, word, col in (("blade_karaoke", "KARAOKE", "ff5fae"), ("blade_books", "BOOKS", "ffc36a"), ("blade_hotel", "HOTEL", "4fd8ff"),
                            ("blade_ramen", "RAMEN", "ff7a4a"), ("blade_pawn", "PAWN", "ffd84a"), ("blade_bar", "BAR", "b48aff")):
        blade_sign(name, word, col)
    flat_sign("sign_arcade", "SILVER ARCADE", "7af0ff", "2a1c5a")
    flat_sign("sign_clinic", "ARCHON CURE CLINIC", "2a6ab0", "eaf6ff")
    flat_sign("sign_gardens", "SKYLINE GARDENS", "ffd890", "3a2434")
    flat_sign("sign_station", "MERIDIAN STATION", "ffffff", "c85a3a")
    flat_sign("sign_closed", "LINE CLOSED FOR YOUR HEALTH", "ffe08a", "5a2030", size=12)
    flat_sign("sign_intake", "INTAKE", "ffffff", "3a6ab0")
    flat_sign("sign_staff", "STAFF ONLY", "ffffff", "b84a5a", size=12)
    flat_sign("sign_recovery", "RECOVERY", "2a6ab0", "eaf6ff")
    if not (ROOT / "art_source/tilesets/centre/sky.png").exists():
        skies()
    (OUT / "centre_sky.tres").write_text((ROOT / "assets/textures/ward7/ward7_sky.tres").read_text().replace("ward7", "centre"))
    save("glass_doors", None)
    save("cradle_empty", None)
    (OUT / "pieces.json").write_text(json.dumps(PIECES, indent=1) + "\n")
    print(f"{len(PIECES)} textures in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
