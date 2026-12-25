#!/usr/bin/env python3
"""Draw the Dock 19 texture set: quay slabs, black water, hull plate, net lofts,
the quarantine sheds, the lighthouse, signs, the smoky sky, and the fire.

These are hand-coded pixel textures so the stage has its own look today. Robb
has painted everything but the fire since (tools/slice_dock19.py and slice_skies.py),
so this only draws the fire now. --all draws the old ones over the painted ones.

    python3 tools/make_dock19_textures.py      (needs Pillow and numpy)

One texture pixel = 0.05 m in the 3D set (2 game pixels), like the other sets.
The drawing helpers are Ward-7's (tools/make_ward7_textures.py). Writes
assets/textures/dock19/*.png and pieces.json (sizes for the Blender build).
"""
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import make_ward7_textures as w7
from make_ward7_textures import neon_canvas, noise, rgb, rust, save, shade, surface

OUT = Path(__file__).resolve().parents[1] / "assets/textures/dock19"
CLEAR = (0, 0, 0, 0)


def cut(w, h):
    img = Image.new("RGBA", (w, h), CLEAR)
    return img, ImageDraw.Draw(img)


# ------------------------------------------------------------- tiling surfaces

def quay_slab():
    """Cast concrete, cracked and oil-stained, with a painted line."""
    img = surface(128, 128, "6c6a6c", 101, 0.26, 32)
    for y in (0, 64):
        shade(img, (0, y, 127, y + 1), 0.45)
        shade(img, (0, y + 2, 127, y + 2), 1.25)
    for x, y in ((0, 0), (72, 64)):
        shade(img, (x, y, x + 1, y + 63), 0.45)
        shade(img, (x + 2, y, x + 2, y + 63), 1.2)
    d = ImageDraw.Draw(img)
    r = random.Random(101)
    for _ in range(7):  # cracks
        x, y = r.randrange(128), r.randrange(128)
        for _ in range(r.randrange(8, 24)):
            img.putpixel((x % 128, y % 128), (52, 48, 54, 255))
            x += r.choice((-1, 0, 1))
            y += 1
    for _ in range(5):  # oil
        x, y, w = r.randrange(100), r.randrange(110), r.randrange(10, 26)
        d.ellipse((x, y, x + w, y + w // 3), fill=(58, 54, 62, 255))
        d.ellipse((x + 2, y + 1, x + w - 3, y + w // 3 - 2), fill=(48, 46, 56, 255))
    save("quay_slab", img)


def quay_face():
    """The side of the quay: old blocks, weed at the waterline."""
    img = surface(96, 64, "585458", 103, 0.3)
    for y in range(0, 64, 16):
        shade(img, (0, y, 95, y), 0.4)
        shade(img, (0, y + 1, 95, y + 1), 1.25)
        off = 24 if (y // 16) % 2 else 0
        for x in range(off, 96, 48):
            shade(img, (x, y, x, y + 15), 0.45)
    rust(img, 103, 40, "3c4a3c")
    save("quay_face", img)


def water():
    """Black harbour water, combed into short bright strokes by the fires."""
    n = noise(128, 96, 111, 16) * 0.5 + noise(128, 96, 112, 8) * 0.5
    arr = np.zeros((96, 128, 3), np.uint8)
    for lo, c in ((0.0, "10141f"), (0.42, "151d2c"), (0.56, "1c2a3c"), (0.68, "27394e")):
        arr[n >= lo] = rgb(c)
    img = Image.fromarray(arr).convert("RGBA")
    d = ImageDraw.Draw(img)
    r = random.Random(111)
    for _ in range(150):
        x, y, w = r.randrange(128), r.randrange(96), r.randrange(3, 13)
        c = r.choice(("2f4a60", "2f4a60", "3a5a70", "7a4a34", "c0703a", "e8a050"))
        for i in range(w):
            img.putpixel(((x + i) % 128, y), rgb(c) + (255,))
    save("water", img)


def timber():
    """Tarred clapboard, the net lofts' walls."""
    img = surface(96, 48, "4e4a50", 121, 0.26)
    r = random.Random(121)
    for y in range(0, 48, 6):
        shade(img, (0, y, 95, y), 1.35)
        shade(img, (0, y + 5, 95, y + 5), 0.45)
        x = r.randrange(6, 90)
        shade(img, (x, y, x, y + 5), 0.5)
        img.putpixel((x - 2, y + 2), (150, 110, 90, 255))
    rust(img, 121, 30, "2e3a3e")
    save("timber", img)


def loft_front():
    """A net loft: clapboard, small-paned windows, a few with a lamp behind."""
    img = surface(96, 80, "565058", 123, 0.24)
    for y in range(0, 80, 5):
        shade(img, (0, y, 95, y), 1.25)
        shade(img, (0, y + 4, 95, y + 4), 0.55)
    d = ImageDraw.Draw(img)
    for i, x in enumerate((8, 40, 70)):
        lit = i != 1
        d.rectangle((x - 2, 18, x + 18, 48), fill=(118, 110, 104, 255))
        d.rectangle((x, 20, x + 16, 46), fill=(226, 150, 84, 255) if lit else (28, 30, 44, 255))
        if lit:
            d.rectangle((x, 20, x + 16, 26), fill=(168, 96, 62, 255))
            d.rectangle((x + 7, 27, x + 9, 29), fill=(255, 236, 180, 255))
        for gx in (x + 5, x + 11):
            d.line((gx, 20, gx, 46), fill=(70, 62, 66, 255))
        for gy in (28, 37):
            d.line((x, gy, x + 16, gy), fill=(70, 62, 66, 255))
        shade(img, (x - 3, 49, x + 19, 50), 1.5)
        shade(img, (x - 3, 51, x + 19, 51), 0.5)
    rust(img, 123, 34, "34383e")
    save("loft_front", img, 40)


def hull_plate(name, base, seed, streaks):
    """Riveted ship's plate, one strake high."""
    img = surface(96, 64, base, seed, 0.28)
    for y in (0, 32):
        shade(img, (0, y, 95, y), 0.4)
        shade(img, (0, y + 1, 95, y + 1), 1.35)
        for x in range(3, 96, 6):
            img.putpixel((x, y + 4), (164, 146, 140, 255))
            img.putpixel((x, y + 5), (40, 34, 40, 255))
    for x, y in ((0, 0), (52, 32)):
        shade(img, (x, y, x, y + 31), 0.4)
        shade(img, (x + 1, y, x + 1, y + 31), 1.3)
        for yy in range(y + 3, y + 31, 6):
            img.putpixel((x + 4, yy), (164, 146, 140, 255))
    rust(img, seed, streaks, "8a4424")
    save(name, img)


def deck_plate():
    """Steel deck with raised diamonds."""
    img = surface(64, 64, "605a5e", 141, 0.24)
    for y in range(0, 64, 8):
        for x in range(0, 64, 8):
            up = (x // 8 + y // 8) % 2
            for i in range(4):
                xx, yy = x + 2 + i, y + (5 - i if up else 2 + i)
                img.putpixel((xx, yy), (142, 134, 136, 255))
                img.putpixel((xx, min(63, yy + 1)), (52, 46, 52, 255))
    shade(img, (0, 0, 63, 0), 0.5)
    shade(img, (0, 0, 0, 63), 0.5)
    rust(img, 141, 40)
    save("deck_plate", img)


def shed_wall():
    """Archon's quarantine lining: white panels gone green at the seams."""
    img = surface(64, 80, "a8b4b0", 151, 0.12, 32)
    for x in (0, 32):
        shade(img, (x, 0, x, 79), 0.5)
        shade(img, (x + 1, 0, x + 1, 79), 1.12)
    shade(img, (0, 0, 63, 1), 0.55)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 46, 63, 50), fill=(74, 168, 170, 255))
    d.line((0, 51, 63, 51), fill=(50, 84, 90, 255))
    for x in (4, 27, 36, 59):
        for y in (6, 74):
            img.putpixel((x, y), (92, 100, 104, 255))
    rust(img, 151, 26, "5c7464")
    save("shed_wall", img)


def shed_floor():
    img = surface(64, 64, "788480", 153, 0.16, 32)
    for i in (0, 32):
        shade(img, (i, 0, i, 63), 0.55)
        shade(img, (0, i, 63, i), 0.55)
    d = ImageDraw.Draw(img)
    for x in range(6, 28, 4):  # a floor drain
        d.line((x, 8, x, 18), fill=(34, 40, 44, 255), width=2)
    rust(img, 153, 14, "4c5a52")
    save("shed_floor", img)


def light_stone(name, base, seed):
    """The lighthouse: painted stone, curved courses."""
    img = surface(96, 48, base, seed, 0.18, 24)
    for y in range(0, 48, 12):
        shade(img, (0, y, 95, y), 0.6)
        shade(img, (0, y + 1, 95, y + 1), 1.12)
        for x in range(12 if (y // 12) % 2 else 0, 96, 24):
            shade(img, (x, y, x, y + 11), 0.68)
    rust(img, seed, 34, "4a4038")
    save(name, img)


# ------------------------------------------------------------- cut-out pieces

def bollard():
    img, d = cut(20, 20)
    d.rectangle((5, 7, 14, 19), fill=(74, 58, 58, 255))
    d.rectangle((6, 7, 8, 19), fill=(128, 98, 88, 255))
    d.rectangle((13, 7, 14, 19), fill=(42, 34, 42, 255))
    d.ellipse((1, 1, 18, 9), fill=(96, 76, 72, 255))
    d.ellipse((3, 2, 13, 5), fill=(156, 122, 106, 255))
    d.rectangle((2, 17, 17, 19), fill=(58, 46, 50, 255))
    for y in (11, 14):
        d.line((4, y, 16, y + 1), fill=(170, 146, 110, 255), width=2)
        d.line((4, y + 1, 16, y + 2), fill=(112, 92, 74, 255))
    save("bollard", img)


def tyre():
    img, d = cut(22, 26)
    d.line((11, 0, 11, 6), fill=(120, 112, 122, 255), width=2)
    d.ellipse((1, 4, 20, 25), fill=(34, 32, 42, 255))
    d.ellipse((3, 6, 18, 22), fill=(56, 54, 66, 255))
    d.ellipse((6, 9, 15, 20), fill=(24, 22, 30, 255))
    d.arc((1, 4, 20, 25), 190, 300, fill=(104, 102, 118, 255), width=1)
    save("tyre", img)


def nets():
    """Nets hung up to dry, with floats along the top line."""
    img, d = cut(96, 52)
    r = random.Random(161)
    c0, c1 = (92, 112, 104, 255), (58, 74, 74, 255)

    def low(x):
        return 30 + 12 * math.sin(x * 0.09) + 5 * math.sin(x * 0.31)

    for x in range(96):
        for y in range(3, int(low(x))):
            sag = int(3 * math.sin(x * math.pi / 32) ** 2)
            if (x + y + sag) % 5 == 0 or (x - y - sag) % 5 == 0:
                img.putpixel((x, min(51, y + sag)), c0 if (x // 7) % 3 else c1)
    d.line((0, 2, 95, 2), fill=(168, 150, 120, 255))
    for x in range(5, 96, 15):
        d.ellipse((x - 2, 1, x + 3, 6), fill=rgb(r.choice(("d8743c", "e0a850", "b84a3c"))))
        d.point((x - 1, 2), fill=(255, 226, 170, 255))
    save("nets", img)


def fish_rack():
    img, d = cut(60, 40)
    for x in (2, 56):
        d.rectangle((x, 0, x + 2, 39), fill=(104, 80, 62, 255))
        d.line((x, 0, x, 39), fill=(150, 118, 88, 255))
    for y in (2, 20):
        d.rectangle((0, y, 59, y + 1), fill=(128, 100, 76, 255))
        for x in range(7, 54, 6):
            d.polygon([(x, y + 2), (x + 3, y + 6), (x + 3, y + 11), (x + 1, y + 14), (x + 3, y + 16), (x - 1, y + 16), (x, y + 14), (x - 1, y + 7)],
                      fill=(150, 156, 164, 255))
            d.line((x + 3, y + 6, x + 3, y + 12), fill=(92, 98, 112, 255))
    save("fish_rack", img)


def lifebelt():
    img, d = cut(20, 20)
    d.ellipse((0, 0, 19, 19), fill=(206, 196, 184, 255))
    for a in (0, 90, 180, 270):
        d.pieslice((0, 0, 19, 19), a - 18, a + 18, fill=(206, 72, 50, 255))
    d.ellipse((5, 5, 14, 14), fill=CLEAR)
    d.arc((0, 0, 19, 19), 20, 150, fill=(120, 96, 96, 255))
    save("lifebelt", img)


def berth():
    """An empty transport berth: three bunks high, straps hanging open."""
    img, d = cut(56, 56)
    for x in (0, 53):
        d.rectangle((x, 0, x + 2, 55), fill=(128, 136, 142, 255))
        d.line((x, 0, x, 55), fill=(186, 194, 198, 255))
    for y in (14, 32, 50):
        d.rectangle((2, y, 53, y + 2), fill=(96, 104, 112, 255))
        d.rectangle((3, y - 4, 52, y - 1), fill=(150, 162, 160, 255))
        d.line((3, y - 4, 52, y - 4), fill=(196, 206, 202, 255))
        d.rectangle((4, y - 7, 13, y - 4), fill=(206, 212, 206, 255))
        for x in (20, 36):  # straps, undone
            d.rectangle((x, y - 5, x + 3, y + 3), fill=(74, 86, 98, 255))
            d.line((x + 1, y + 3, x + 2, y + 9), fill=(74, 86, 98, 255), width=2)
            d.rectangle((x + 1, y + 8, x + 3, y + 10), fill=(196, 176, 110, 255))
    d.rectangle((40, 3, 49, 8), fill=(222, 214, 190, 255))  # a tag, still tied on
    d.line((42, 5, 47, 5), fill=(90, 80, 84, 255))
    save("berth", img)


def core_rack():
    """Aegis cores in their cradles, humming cyan."""
    img, d = cut(52, 44)
    d.rectangle((0, 0, 51, 43), fill=(40, 46, 58, 255))
    d.rectangle((0, 0, 51, 1), fill=(120, 132, 148, 255))
    for y in (4, 24):
        for x in (3, 19, 35):
            d.rectangle((x, y, x + 13, y + 16), fill=(22, 26, 38, 255))
            d.polygon([(x + 7, y + 1), (x + 12, y + 5), (x + 12, y + 11), (x + 7, y + 15), (x + 1, y + 11), (x + 1, y + 5)], fill=(40, 170, 196, 255))
            d.polygon([(x + 7, y + 4), (x + 10, y + 6), (x + 10, y + 10), (x + 7, y + 12), (x + 3, y + 10), (x + 3, y + 6)], fill=(130, 244, 255, 255))
            d.rectangle((x + 6, y + 7, x + 7, y + 8), fill=(255, 255, 255, 255))
    save("core_rack", img)


def cargo():
    """Lashed crates and drums on a pallet."""
    img, d = cut(56, 36)
    d.rectangle((0, 32, 55, 35), fill=(96, 72, 54, 255))
    for x0, x1, y0, c in ((2, 24, 10, "8a6a48"), (26, 40, 16, "6a5444"), (5, 20, 0, "7a6048")):
        y1 = 31 if y0 else 9
        d.rectangle((x0, y0, x1, y1), fill=rgb(c) + (255,))
        d.line((x0, y0, x1, y0), fill=tuple(min(255, int(v * 1.4)) for v in rgb(c)) + (255,))
        for y in range(y0 + 4, y1, 5):
            d.line((x0, y, x1, y), fill=tuple(int(v * 0.6) for v in rgb(c)) + (255,))
        d.rectangle((x0, y0, x0 + 1, y1), fill=tuple(int(v * 0.75) for v in rgb(c)) + (255,))
    for x in (42, 48):
        d.rectangle((x, 14, x + 6, 31), fill=(150, 66, 44, 255))
        d.line((x + 1, 14, x + 1, 31), fill=(206, 110, 72, 255))
        d.line((x, 20, x + 6, 20), fill=(84, 40, 36, 255))
        d.line((x, 26, x + 6, 26), fill=(84, 40, 36, 255))
    d.line((2, 14, 24, 28), fill=(196, 172, 120, 255))
    save("cargo", img)


def flood_head():
    """The head of a dock floodlight: eight lamps in a cage."""
    img, d = cut(40, 24)
    d.rectangle((0, 0, 39, 21), fill=(66, 56, 62, 255))
    d.rectangle((0, 0, 39, 1), fill=(140, 116, 108, 255))
    for y in (3, 12):
        for x in (2, 12, 21, 31):
            d.ellipse((x, y, x + 6, y + 6), fill=(255, 196, 108, 255))
            d.ellipse((x + 1, y + 1, x + 4, y + 4), fill=(255, 246, 214, 255))
    d.rectangle((17, 21, 22, 23), fill=(66, 56, 62, 255))
    save("flood_head", img)


def porthole():
    img, d = cut(16, 16)
    d.ellipse((0, 0, 15, 15), fill=(122, 100, 84, 255))
    d.arc((0, 0, 15, 15), 180, 320, fill=(196, 164, 124, 255))
    d.ellipse((3, 3, 12, 12), fill=(240, 150, 66, 255))
    d.ellipse((4, 4, 8, 8), fill=(255, 226, 150, 255))
    save("porthole", img)


def boat():
    """A crab boat pulled up on the slip."""
    img, d = cut(120, 48)
    d.polygon([(2, 20), (116, 14), (106, 40), (18, 42)], fill=(52, 92, 104, 255))
    d.polygon([(8, 31), (111, 27), (106, 40), (18, 42)], fill=(136, 60, 44, 255))
    d.line((2, 20, 116, 14), fill=(196, 206, 198, 255), width=2)
    for i in range(4):
        d.line((12 + i, 25 + i * 4, 110 - i, 20 + i * 4), fill=(38, 62, 74, 255))
    d.rectangle((34, 2, 62, 19), fill=(178, 176, 164, 255))
    d.rectangle((34, 0, 64, 3), fill=(96, 70, 60, 255))
    d.rectangle((38, 6, 46, 13), fill=(236, 164, 86, 255))
    d.rectangle((50, 6, 58, 13), fill=(36, 44, 58, 255))
    d.rectangle((80, 4, 81, 17), fill=(120, 96, 76, 255))
    for x in (24, 92):  # props under the hull
        d.polygon([(x, 38), (x + 6, 38), (x + 10, 47), (x - 4, 47)], fill=(92, 72, 58, 255))
    rust(img, 171, 40)
    save("boat", img)


# ------------------------------------------------------------- signs

GLYPHS = {
    "1": ("010", "110", "010", "010", "111"), "9": ("111", "101", "111", "001", "111"), "D": ("110", "101", "101", "101", "110"),
    "O": ("111", "101", "101", "101", "111"), "C": ("111", "100", "100", "100", "111"), "K": ("101", "101", "110", "101", "101"),
    "U": ("101", "101", "101", "101", "111"), "R": ("110", "101", "110", "101", "101"), "E": ("111", "100", "110", "100", "111"),
    "M": ("101", "111", "111", "101", "101"), "I": ("111", "010", "010", "010", "111"), "A": ("010", "101", "111", "101", "101"),
    "N": ("110", "101", "101", "101", "101"), "S": ("111", "100", "111", "001", "111"), "P": ("110", "101", "110", "100", "100"),
    "T": ("111", "010", "010", "010", "010"), "H": ("101", "101", "111", "101", "101"), "L": ("100", "100", "100", "100", "111"),
    "2": ("111", "001", "111", "100", "111"), " ": ("000",) * 5, "F": ("111", "100", "110", "100", "100"),
}


def text(d, x, y, words, colour, k):
    for ch in words:
        for j, line in enumerate(GLYPHS[ch]):
            for i, on in enumerate(line):
                if on == "1":
                    d.rectangle((x + i * k, y + j * k, x + i * k + k - 1, y + j * k + k - 1), fill=colour)
        x += 4 * k
    return x


def sign_board(name, words, k, colour, edge, pad=6):
    w, h = len(words) * 4 * k - k + pad * 2, 5 * k + pad * 2
    img, d = neon_canvas(w, h, edge)
    text(d, pad, pad, words, rgb(colour) + (255,), k)
    for y in range(4, h - 3, 3):
        shade(img, (3, y, w - 4, y), 0.78)
    save(name, img)


def sign_canteen():
    """A bowl with steam: the only warm sign on the quay."""
    img, d = neon_canvas(44, 44, "a05a28")
    c = rgb("ffb050")
    d.pieslice((8, 12, 36, 40), 0, 180, fill=c)
    d.rectangle((15, 37, 29, 39), fill=c)
    d.line((8, 25, 36, 25), fill=(255, 236, 190, 255), width=2)
    for x in (15, 22, 29):
        d.line((x, 21, x + 2, 17, x, 13, x + 2, 8), fill=(255, 130, 90, 255))
    save("sign_canteen", img)


def sign_cure():
    """Archon Cure: a hand cupped round a small sun, with clean blue edges."""
    img, d = neon_canvas(56, 72, "3c8ca0")
    c, hi = rgb("4ad8e8"), rgb("e8ffff")
    d.ellipse((20, 10, 35, 25), fill=hi)
    for a in range(0, 360, 45):
        x, y = math.cos(math.radians(a)), math.sin(math.radians(a))
        d.line((27.5 + x * 10, 17.5 + y * 10, 27.5 + x * 14, 17.5 + y * 14), fill=c, width=2)
    d.arc((8, 14, 47, 50), 20, 160, fill=c, width=5)
    text(d, 13, 58, "CURE", hi, 2)
    save("sign_cure", img)


# ------------------------------------------------------------- sky and fire

def sky():
    """Night over the harbour: low cloud lit orange from below on one side."""
    w, h = 512, 256
    xs = np.linspace(0, 1, w)[None, :].repeat(h, 0)
    ys = np.linspace(0, 1, h)[:, None].repeat(w, 1)
    top, mid, low = (np.array(rgb(c), float) for c in ("0c1020", "1c2036", "5a3a36"))
    t = np.clip(ys * 2.0, 0, 1)[..., None]
    img = top * (1 - t) + mid * t
    near = np.clip((ys - 0.30) / 0.2, 0, 1)[..., None] ** 2
    img = img * (1 - near) + low * near
    n = noise(w, h, 201, 64) * 0.5 + noise(w, h, 202, 24) * 0.3 + noise(w, h, 203, 8) * 0.2
    bank = np.clip((n - 0.46) * 5.0, 0, 1) * np.clip(1.4 - np.abs(ys - 0.34) * 4.0, 0, 1)
    glow = 0.35 + 0.65 * np.clip(1.0 - np.abs((xs - 0.25 + 0.5) % 1.0 - 0.5) * 3.2, 0, 1)
    cloud = np.array(rgb("38344a"), float) * (1 - glow[..., None]) + np.array(rgb("b06038"), float) * glow[..., None]
    lit = np.clip((n - np.roll(n, -5, 0)) * 9.0, -0.35, 0.6)[..., None]
    img = img * (1 - bank[..., None]) + cloud * (0.72 + lit) * bank[..., None]
    img = np.round(np.clip(img, 0, 255) / 7) * 7
    out = Image.fromarray(img.astype(np.uint8))
    r = random.Random(204)
    for _ in range(170):
        x, y = r.randrange(w), r.randrange(int(h * 0.36))
        if n[y, x] < 0.44:
            out.putpixel((x, y), r.choice(((150, 160, 190), (96, 106, 140), (206, 210, 226))))
    out.resize((1024, 512), Image.Resampling.NEAREST).quantize(64, dither=Image.Dither.NONE).convert("RGB").save(OUT / "dock19_sky.png")


def flames():
    """Eight frames of fire, side by side, each 48 wide and 40 high. It loops,
    and each frame's left edge meets its right, so a row of them has no seams."""
    fw, fh, frames = 48, 40, 8
    sheet = Image.new("RGBA", (fw * frames, fh), CLEAR)
    a = noise(fw, fh * 2, 301, 8)
    b = noise(fw, fh * 2, 302, 5)
    ramp = ((0.30, "7a2016"), (0.42, "c23a18"), (0.56, "f0701e"), (0.72, "ffae3a"), (0.90, "fff0b0"))
    ys, xs = np.mgrid[0:fh, 0:fw]
    up = (fh - 1 - ys) / fh
    tongues = 0.62 + 0.38 * np.sin(xs / fw * math.tau * 3) * np.sin(xs / fw * math.tau * 2 + 1.0)
    for f in range(frames):
        n = a[(ys + f * 10) % (fh * 2), xs] * 0.6 + b[(ys + f * 20) % (fh * 2), xs] * 0.4
        sway = 0.12 * np.sin(xs / fw * math.tau * 2 + f / frames * math.tau)
        heat = (1.28 - up / np.clip(tongues + sway, 0.25, 1.1)) * 0.62 + (n - 0.5) * 1.15
        heat[ys > fh - 7] = np.maximum(heat[ys > fh - 7], 0.60)
        px = np.zeros((fh, fw, 4), np.uint8)
        for lo, c in ramp:
            px[heat >= lo] = rgb(c) + (255,)
        sheet.paste(Image.fromarray(px), (f * fw, 0))
    sheet.save(OUT / "flames.png")


def main():
    w7.OUT = OUT
    OUT.mkdir(parents=True, exist_ok=True)
    if "--all" not in sys.argv:  # Robb painted the rest: tools/slice_dock19.py, slice_skies.py
        flames()
        return
    w7.PIECES.clear()
    quay_slab(); quay_face(); water(); timber(); loft_front(); deck_plate(); shed_wall(); shed_floor()
    hull_plate("hull_black", "3e3a42", 131, 90)
    hull_plate("hull_red", "6e3a30", 133, 60)
    hull_plate("hull_inside", "5c5650", 135, 110)
    light_stone("light_white", "b4aca0", 161)
    light_stone("light_red", "9a4438", 163)
    w7.container("container_blue", "3a5a80", 181)
    w7.container("container_green", "4a6e58", 183)
    w7.container("container_orange", "a8642e", 185)
    bollard(); tyre(); nets(); fish_rack(); lifebelt(); berth(); core_rack(); cargo(); flood_head(); porthole(); boat()
    sign_board("sign_dock19", "DOCK 19", 4, "ff9a4a", "8a4a24")
    sign_board("sign_meridian", "MERIDIAN", 3, "e8ffff", "3c8ca0")
    sign_board("sign_hold1", "HOLD 1", 3, "7ff0ff", "2c7a90", 5)
    sign_board("sign_hold2", "HOLD 2", 3, "7ff0ff", "2c7a90", 5)
    sign_canteen(); sign_cure()
    sky(); flames()
    with open(OUT / "pieces.json", "w") as f:
        json.dump(w7.PIECES, f, indent=1, sort_keys=True)
        f.write("\n")
    print(f"{len(w7.PIECES)} pieces, the sky and the fire -> {OUT}")


if __name__ == "__main__":
    main()
