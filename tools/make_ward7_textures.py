#!/usr/bin/env python3
"""Draw the Ward-7 texture set: roofs, slaughterhouse tile, containers, lattice
steel, red signs and the storm sky.

These are hand-coded pixel textures so the stage has its own look today. When
Robb's painted Ward-7 sheets exist (docs/ward7_art_prompts.md), save a PNG over
the matching name in assets/textures/ward7/ and nothing else has to change.

    python3 tools/make_ward7_textures.py      (needs Pillow and numpy)

One texture pixel = 0.05 m in the 3D set (2 game pixels), like the Cinder set.
Writes assets/textures/ward7/*.png and pieces.json (sizes for the Blender build).
"""
import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/textures/ward7"
PIECES = {}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def save(name, img, colours=32):
    """Quantise to a small palette (the 32-bit look) and keep hard alpha edges."""
    img = img.convert("RGBA")
    alpha = img.getchannel("A").point(lambda v: 255 if v > 127 else 0)
    flat = img.convert("RGB").quantize(colours, dither=Image.Dither.NONE).convert("RGB")
    flat.putalpha(alpha)
    flat.save(OUT / f"{name}.png")
    PIECES[name] = {"size": [img.width * 2, img.height * 2]}  # pieces.json stores 2x sizes


def noise(w, h, seed, cell):
    """Tileable value noise, 0..1."""
    r = np.random.default_rng(seed)
    gw, gh = max(1, w // cell), max(1, h // cell)
    g = r.random((gh, gw))
    ys, xs = np.mgrid[0:h, 0:w]
    fx, fy = xs / w * gw, ys / h * gh
    x0, y0 = fx.astype(int), fy.astype(int)
    tx, ty = fx - x0, fy - y0
    a = g[y0 % gh, x0 % gw] * (1 - tx) + g[y0 % gh, (x0 + 1) % gw] * tx
    b = g[(y0 + 1) % gh, x0 % gw] * (1 - tx) + g[(y0 + 1) % gh, (x0 + 1) % gw] * tx
    return a * (1 - ty) + b * ty


def surface(w, h, base, seed, rough=0.35, blotch=16):
    """Base colour broken up by big blotches and per-pixel grit, posterised."""
    n = noise(w, h, seed, blotch) * 0.6 + noise(w, h, seed + 1, 4) * 0.25 + np.random.default_rng(seed).random((h, w)) * 0.15
    k = np.round((1.0 - rough + n * rough * 2.0) * 9) / 9
    arr = np.clip(np.array(rgb(base))[None, None, :] * k[..., None], 0, 255).astype(np.uint8)
    return Image.fromarray(arr).convert("RGBA")


def shade(img, box, k):
    """Lighten or darken a rectangle (inclusive corners)."""
    x0, y0, x1, y1 = box
    part = img.crop((x0, y0, x1 + 1, y1 + 1))
    a = np.asarray(part).astype(float)
    a[..., :3] = np.clip(a[..., :3] * k, 0, 255)
    img.paste(Image.fromarray(a.astype(np.uint8)), (x0, y0))


def rust(img, seed, amount, colour="7a3f24"):
    """Rust that starts in patches and runs downward."""
    w, h = img.size
    r = random.Random(seed)
    px = img.load()
    c = rgb(colour)
    for _ in range(amount):
        x, y = r.randrange(w), r.randrange(h)
        for i in range(r.randrange(3, 16)):
            yy = (y + i) % h
            if px[x, yy][3] and r.random() < 0.85:
                o = px[x, yy]
                t = 0.7 - i * 0.03
                px[x, yy] = tuple(int(o[j] * (1 - t) + c[j] * t) for j in range(3)) + (255,)


# ------------------------------------------------------------- tiling surfaces

def roof_tar():
    img = surface(96, 96, "4a4658", 11, 0.3)
    for y in (0, 32, 64):
        shade(img, (0, y, 95, y), 0.55)
        shade(img, (0, y + 1, 95, y + 1), 1.25)
    for x, y in ((40, 0), (8, 32), (70, 64)):
        shade(img, (x, y, x, y + 31), 0.6)
        shade(img, (x + 1, y, x + 1, y + 31), 1.2)
    save("roof_tar", img)


def wall_rust():
    img = surface(64, 64, "6b4a44", 21, 0.32)
    for x in range(0, 64, 8):  # corrugation: lit crest, dark trough
        shade(img, (x, 0, x + 1, 63), 1.35)
        shade(img, (x + 4, 0, x + 5, 63), 0.62)
        shade(img, (x + 6, 0, x + 7, 63), 0.8)
    for y in (0, 40):
        shade(img, (0, y, 63, y), 0.45)
        shade(img, (0, y + 1, 63, y + 1), 1.2)
        for x in range(2, 64, 8):
            img.putpixel((x, y + 3), (178, 150, 138, 255))
    rust(img, 5, 90)
    save("wall_rust", img)


def abattoir_tile():
    img = surface(64, 64, "9aa39c", 31, 0.16, 32)
    r = random.Random(4)
    for y in range(0, 64, 8):
        for x in range(0, 64, 8):
            k = r.choice((0.9, 0.96, 1.0, 1.0, 1.05))
            shade(img, (x, y, x + 7, y + 7), k)
            shade(img, (x, y + 7, x + 7, y + 7), 0.55)
            shade(img, (x + 7, y, x + 7, y + 7), 0.6)
            shade(img, (x, y, x + 6, y), 1.15)
            if r.random() < 0.06:  # a missing tile
                img.paste(surface(7, 7, "3c3a40", x + y, 0.3, 4), (x, y))
    rust(img, 9, 34, "5a3428")
    save("abattoir_tile", img)


def abattoir_floor():
    img = surface(96, 48, "5c6266", 41, 0.24)
    for x in (0, 48):
        shade(img, (x, 0, x, 47), 0.5)
        shade(img, (x + 1, 0, x + 1, 47), 1.2)
    d = ImageDraw.Draw(img)
    for x in range(14, 36, 4):
        d.rectangle((x, 20, x + 1, 30), fill=(22, 22, 28, 255))
    d.rectangle((11, 18, 37, 32), outline=(96, 102, 108, 255))
    rust(img, 3, 30, "4a2c28")
    save("abattoir_floor", img)


def shoji():
    """Paper screens in a dark frame, lit from behind; a few panes torn."""
    img = Image.new("RGBA", (48, 48), rgb("3a2422") + (255,))
    d = ImageDraw.Draw(img)
    r = random.Random(17)
    for y in range(3, 45, 11):
        for x in range(3, 45, 11):
            c = r.choice(((226, 178, 120), (214, 160, 104), (232, 190, 136)))
            d.rectangle((x, y, x + 8, y + 8), fill=c + (255,))
            d.line((x, y + 8, x + 8, y + 8), fill=tuple(int(v * 0.8) for v in c) + (255,))
            if r.random() < 0.12:
                d.polygon(((x + 2, y + 1), (x + 7, y + 3), (x + 4, y + 7)), fill=(40, 22, 26, 255))
    save("shoji", img)


def dark_boards():
    """Old polished floorboards, running left to right."""
    img = surface(96, 48, "5a3630", 53, 0.22)
    r = random.Random(53)
    for y in range(0, 48, 8):
        shade(img, (0, y, 95, y), 0.45)
        shade(img, (0, y + 1, 95, y + 1), 1.25)
        x = r.randrange(10, 86)
        shade(img, (x, y, x, y + 7), 0.45)
    save("dark_boards", img)


def container(name, base, seed):
    img = surface(64, 52, base, seed, 0.24)
    for x in range(0, 64, 6):
        shade(img, (x, 3, min(63, x + 1), 48), 1.28)
        shade(img, (min(63, x + 3), 3, min(63, x + 4), 48), 0.66)
    shade(img, (0, 0, 63, 2), 1.35)
    shade(img, (0, 3, 63, 3), 0.45)
    shade(img, (0, 49, 63, 51), 0.55)
    rust(img, seed, 60)
    save(name, img)


def facade(name, base, seed, lit):
    """An apartment block wall: three floors of windows, some lit."""
    img = surface(96, 120, base, seed, 0.26)
    d = ImageDraw.Draw(img)
    r = random.Random(seed)
    for fy in range(0, 120, 40):
        shade(img, (0, fy, 95, fy + 2), 1.3)
        shade(img, (0, fy + 3, 95, fy + 3), 0.45)
        for wx in range(6, 96, 24):
            on = r.random() < lit
            glass = rgb(r.choice(("ff8a5c", "ff5a4a", "ffc27a", "d84a5e"))) if on else r.choice(((22, 22, 34), (30, 28, 44)))
            d.rectangle((wx - 1, fy + 11, wx + 13, fy + 32), fill=tuple(int(c * 0.5) for c in rgb(base)) + (255,))
            d.rectangle((wx, fy + 12, wx + 12, fy + 31), fill=glass + (255,))
            if on:
                d.rectangle((wx, fy + 12, wx + 12, fy + 12 + r.randrange(2, 9)), fill=tuple(int(c * 0.6) for c in glass) + (255,))
                if r.random() < 0.4:  # someone at the window
                    d.rectangle((wx + 4, fy + 22, wx + 8, fy + 31), fill=(34, 18, 30, 255))
                    d.rectangle((wx + 5, fy + 19, wx + 7, fy + 21), fill=(34, 18, 30, 255))
            else:
                d.line((wx + 2, fy + 28, wx + 9, fy + 14), fill=(58, 54, 78, 255))
            d.line((wx + 6, fy + 12, wx + 6, fy + 31), fill=(40, 34, 46, 255))
            shade(img, (wx - 2, fy + 33, wx + 14, fy + 34), 1.4)
            shade(img, (wx - 2, fy + 35, wx + 14, fy + 35), 0.5)
    rust(img, seed, 50, "3a2a32")
    save(name, img, 40)


def window_open():
    """One facade window (13 x 20) with both sashes swung out, seen from the balcony."""
    img = Image.new("RGBA", (29, 25), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    frame, edge, glass = (58, 48, 62, 255), (122, 104, 116, 255), (52, 50, 78, 255)
    d.rectangle((7, 1, 21, 22), fill=frame)
    d.rectangle((8, 2, 20, 21), fill=(150, 82, 52, 255))  # a lit room
    d.rectangle((8, 2, 20, 4), fill=(92, 48, 42, 255))
    d.rectangle((13, 5, 15, 6), fill=(255, 226, 160, 255))  # its lamp
    d.rectangle((8, 16, 20, 21), fill=(74, 40, 42, 255))
    d.rectangle((8, 2, 9, 19), fill=(196, 150, 112, 255))  # curtains, pushed aside
    d.rectangle((19, 2, 20, 17), fill=(196, 150, 112, 255))
    d.line((10, 3, 10, 14), fill=(150, 104, 84, 255))
    for x0, x1, drop in ((6, 1, 1), (22, 27, 1)):  # the sashes, turned towards us
        step = 1 if x1 > x0 else -1
        for i, x in enumerate(range(x0, x1 + step, step)):
            o = i // 2
            d.line((x, 1 + o - 1, x, 22 + o - 1), fill=glass)
            d.point((x, o), fill=edge)
            d.point((x, 21 + o), fill=edge)
            d.point((x, 11 + o), fill=frame)
        d.line((x1, 2, x1, 23), fill=edge)
        d.line((x0, 0, x0, 21), fill=frame)
    d.rectangle((6, 23, 22, 24), fill=edge)
    save("window_open", img)


def sawtooth_glass():
    img = Image.new("RGBA", (64, 40), (52, 48, 60, 255))
    d = ImageDraw.Draw(img)
    r = random.Random(8)
    for y in range(2, 40, 13):
        for x in range(2, 64, 10):
            c = r.choice(("c8402f", "e0603c", "a83434", "f08a4a", "5a2430"))
            d.rectangle((x, y, x + 7, y + 10), fill=rgb(c) + (255,))
            d.line((x, y, x + 7, y), fill=(255, 190, 130, 255))
            if r.random() < 0.18:
                d.rectangle((x + 2, y + 3, x + 6, y + 10), fill=(24, 18, 30, 255))
    save("sawtooth_glass", img)


# ------------------------------------------------------------- cut-out steel

def lattice(name, w, h, bays_x, bays_y, thick=4):
    """Bolted X-braced steel, clear between the bars."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    dark, mid, hi = (58, 50, 62, 255), (118, 98, 104, 255), (178, 150, 146, 255)
    bw, bh = w / bays_x, h / bays_y
    for i in range(bays_x):
        for j in range(bays_y):
            x0, y0, x1, y1 = i * bw, j * bh, (i + 1) * bw - 1, (j + 1) * bh - 1
            for a, b in (((x0, y0), (x1, y1)), ((x0, y1), (x1, y0))):
                d.line((*a, *b), fill=dark, width=thick)
                d.line((a[0], a[1] - 1, b[0], b[1] - 1), fill=mid, width=max(1, thick - 2))
    for j in range(bays_y + 1):
        y = min(h - thick, int(j * bh))
        d.rectangle((0, y, w - 1, y + thick - 1), fill=mid)
        d.line((0, y, w - 1, y), fill=hi)
        d.line((0, y + thick - 1, w - 1, y + thick - 1), fill=dark)
        for x in range(2, w, 8):
            d.point((x, y + 1), fill=(230, 206, 190, 255))
    for i in range(bays_x + 1):
        x = min(w - thick, int(i * bw))
        d.rectangle((x, 0, x + thick - 1, h - 1), fill=mid)
        d.line((x, 0, x, h - 1), fill=hi)
        d.line((x + thick - 1, 0, x + thick - 1, h - 1), fill=dark)
    rust(img, w, 40)
    save(name, img)


def hook():
    img = Image.new("RGBA", (12, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(0, 20, 4):
        d.rectangle((5, y, 6, y + 2), fill=(130, 128, 142, 255))
    d.arc((1, 18, 10, 34), -80, 170, fill=(176, 174, 188, 255), width=2)
    d.line((6, 18, 6, 22), fill=(176, 174, 188, 255), width=2)
    save("hook", img)


def cold_slab():
    """A wrapped side of synth-meat on its hook."""
    img = Image.new("RGBA", (24, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.line((12, 0, 12, 12), fill=(150, 148, 160, 255), width=2)
    d.polygon([(8, 11), (16, 11), (21, 24), (22, 44), (17, 62), (8, 62), (2, 46), (3, 24)], fill=(146, 124, 132, 255))
    d.polygon([(8, 11), (12, 11), (9, 30), (9, 60), (8, 62), (2, 46), (3, 24)], fill=(188, 166, 168, 255))
    for y in (20, 33, 47):
        d.line((3, y, 21, y + 2), fill=(92, 72, 86, 255), width=2)
    d.rectangle((9, 36, 15, 43), fill=(208, 196, 168, 255))
    d.line((10, 38, 14, 38), fill=(150, 50, 48, 255))
    d.line((10, 41, 13, 41), fill=(90, 80, 80, 255))
    save("cold_slab", img)


def freezer_door():
    img = surface(56, 60, "8c98a4", 51, 0.14)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 55, 59), outline=(50, 52, 64, 255), width=3)
    d.rectangle((5, 5, 50, 57), outline=(190, 202, 212, 255))
    d.rectangle((20, 12, 36, 24), fill=(28, 40, 56, 255), outline=(60, 66, 80, 255))
    d.line((23, 22, 31, 14), fill=(120, 176, 196, 255))
    d.rectangle((41, 28, 48, 40), fill=(58, 60, 72, 255))
    d.rectangle((43, 30, 46, 38), fill=(214, 92, 60, 255))
    for x in range(6, 50, 8):
        d.polygon([(x, 50), (x + 4, 50), (x, 56), (x - 4 if x > 9 else x, 56)], fill=(214, 164, 52, 255))
    rust(img, 2, 26)
    save("freezer_door", img)


def pen_bars():
    img = Image.new("RGBA", (64, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in (4, 18, 32):
        d.rectangle((0, y, 63, y + 3), fill=(120, 122, 134, 255))
        d.line((0, y, 63, y), fill=(182, 184, 194, 255))
        d.line((0, y + 3, 63, y + 3), fill=(62, 60, 72, 255))
    for x in (0, 30, 60):
        d.rectangle((x, 0, x + 3, 43), fill=(104, 104, 118, 255))
        d.line((x, 0, x, 43), fill=(170, 170, 184, 255))
    rust(img, 6, 40)
    save("pen_bars", img)


def laundry():
    img = Image.new("RGBA", (84, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.line((0, 1, 42, 4, 83, 1), fill=(110, 106, 122, 255))
    r = random.Random(3)
    x = 4
    for c, w, h in (("b04a4a", 13, 24), ("8a92b0", 10, 18), ("c8b48c", 15, 20), ("5a6a8c", 9, 27), ("a05a78", 14, 17)):
        y = 3
        d.rectangle((x, y, x + w, y + h), fill=rgb(c))
        d.line((x + w - 2, y, x + w - 2, y + h), fill=tuple(int(v * 0.6) for v in rgb(c)), width=2)
        d.line((x + 3, y + 2, x + 3, y + h), fill=tuple(min(255, int(v * 1.2)) for v in rgb(c)))
        x += w + 3 + r.randrange(2)
    save("laundry", img)


def big_dish():
    img = Image.new("RGBA", (88, 88), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((40, 52, 47, 87), fill=(86, 80, 96, 255))
    d.line((40, 52, 40, 87), fill=(150, 142, 158, 255))
    d.polygon([(28, 87), (60, 87), (52, 74), (36, 74)], fill=(72, 66, 82, 255))
    for i, c in enumerate(((74, 68, 88), (118, 110, 130), (150, 140, 158), (106, 98, 120))):
        k = i * 5
        d.ellipse((6 + k, 2 + k, 82 - k, 66 - k // 2), fill=c + (255,))
    for a in range(0, 360, 30):
        x, y = 44 + math.cos(math.radians(a)) * 36, 34 + math.sin(math.radians(a)) * 30
        d.line((44, 34, x, y), fill=(84, 76, 98, 255))
    d.line((44, 34, 64, 14), fill=(196, 186, 200, 255), width=2)
    d.ellipse((61, 10, 69, 18), fill=(255, 84, 70, 255))
    save("big_dish", img)


# ------------------------------------------------------------- glowing signs

def neon_canvas(w, h, edge):
    img = Image.new("RGBA", (w, h), (24, 14, 24, 255))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w - 1, h - 1), outline=(70, 48, 62, 255))
    d.rectangle((2, 2, w - 3, h - 3), outline=rgb(edge))
    return img, d


def sign_red_circuit():
    """The Red Circuit mark: a broken ring with a blade through it, over traces."""
    img, d = neon_canvas(30, 92, "a02838")
    c = rgb("ff4a48")
    d.arc((5, 7, 24, 26), 120, 60, fill=c, width=3)
    d.line((14, 3, 14, 31), fill=(255, 220, 200, 255), width=2)
    for i, y in enumerate(range(36, 86, 10)):
        x = 8 if i % 2 else 20
        d.line((14, y, x, y + 4, x, y + 9), fill=c, width=2)
        d.rectangle((x - 1, y + 7, x + 2, y + 10), fill=(255, 190, 170, 255))
    save("sign_red_circuit", img)


def sign_ox():
    """The slaughterhouse's old sign: an ox head, half its tubes dead."""
    img, d = neon_canvas(64, 48, "7a4a28")
    on, off = rgb("ff9a4a"), (92, 60, 52, 255)
    d.arc((4, 4, 24, 26), 60, 200, fill=on, width=3)
    d.arc((39, 4, 59, 26), -20, 120, fill=off, width=3)
    d.line((20, 20, 26, 42, 37, 42, 43, 20), fill=on, width=3)
    d.line((20, 20, 43, 20), fill=on, width=3)
    d.rectangle((25, 25, 27, 27), fill=(255, 226, 180, 255))
    d.rectangle((36, 25, 38, 27), fill=off)
    d.line((29, 38, 34, 38), fill=(255, 226, 180, 255), width=2)
    save("sign_ox", img)


def billboard_eye():
    """Archon public-safety board: an open eye. The city is watched."""
    img, d = neon_canvas(112, 60, "7a3ac0")
    v, p = rgb("b45cff"), rgb("ff5a8c")
    d.arc((22, 8, 90, 66), 205, 335, fill=v, width=3)
    d.arc((22, -10, 90, 48), 25, 155, fill=v, width=3)
    d.ellipse((45, 18, 67, 40), outline=p, width=3)
    d.ellipse((52, 25, 60, 33), fill=(255, 226, 246, 255))
    for x in range(8, 104, 7):
        d.line((x, 52, x + 3 + x % 3, 52), fill=v, width=2)
    for y in range(4, 58, 3):
        shade(img, (3, y, 108, y), 0.72)
    save("billboard_eye", img)


def sign_arrow():
    img, d = neon_canvas(40, 22, "a02838")
    for x in (7, 17, 27):
        d.line((x, 5, x + 6, 10, x, 16), fill=rgb("ff6a4a"), width=2)
    save("sign_arrow", img)


def relay_screen():
    img, d = neon_canvas(48, 32, "3a7a90")
    r = random.Random(12)
    for y in range(5, 28, 4):
        x = 5
        while x < 40:
            w = r.randrange(2, 9)
            d.line((x, y, min(43, x + w), y), fill=rgb(r.choice(("3ff0ff", "8fd8ff", "ff5a5a", "2a8aa0"))), width=2)
            x += w + 3
    save("relay_screen", img)


# ------------------------------------------------------------- sky

def sky():
    """Equirectangular storm sky: ink overhead, a red burn low over the Spires."""
    w, h = 512, 256
    stops = [(0.0, "0d0c1c"), (0.25, "1a1630"), (0.40, "332042"), (0.47, "5c2a48"), (0.505, "a03a44"),
             (0.53, "c2503f"), (0.6, "3a1c34"), (1.0, "120c1c")]
    t = np.linspace(0, 1, h)
    cols = np.array([rgb(c) for _, c in stops], float)
    base = np.stack([np.interp(t, [s for s, _ in stops], cols[:, i]) for i in range(3)], 1)
    # Torn cloud banks: dark bellies, red-lit undersides near the horizon.
    n = noise(w, h, 5, 32) * 0.5 + noise(w, h, 6, 12) * 0.32 + noise(w, h, 7, 4) * 0.18
    n = np.round(np.roll(n, 9, 1) * 10) / 10
    arr = np.repeat(base[:, None, :], w, 1)
    height_mask = np.clip(1.0 - np.abs(t - 0.36) / 0.22, 0, 1)[:, None]
    dark = np.clip((n - 0.5) * 3.0, 0, 1) * height_mask
    lit = np.clip((np.roll(n, -5, 0) - n) * 5.0, 0, 1) * np.clip((t - 0.2) / 0.28, 0, 1)[:, None] * height_mask
    arr = arr * (1 - dark[..., None] * 0.55) + np.array([170, 62, 74]) * lit[..., None] * 0.6
    arr += (np.random.default_rng(2).integers(0, 3, (h, w)) * 3 - 3)[..., None]
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    img.putpixel((w - 1, 0), img.getpixel((0, 0)))
    img.resize((1024, 512), Image.Resampling.NEAREST).quantize(64, dither=Image.Dither.NONE).convert("RGB").save(OUT / "ward7_sky.png")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    roof_tar(); wall_rust(); abattoir_tile(); abattoir_floor(); sawtooth_glass()
    container("container_red", "8c3a34", 61)
    container("container_teal", "3a6a70", 62)
    facade("facade_brick", "6a4248", 71, 0.4)
    window_open(); shoji(); dark_boards()
    facade("facade_slate", "4e4a66", 72, 0.3)
    lattice("lattice_tower", 80, 80, 1, 1, 5)
    lattice("lattice_girder", 96, 20, 6, 1, 3)
    hook(); cold_slab(); freezer_door(); pen_bars(); laundry(); big_dish()
    sign_red_circuit(); sign_ox(); billboard_eye(); sign_arrow(); relay_screen()
    sky()
    (OUT / "pieces.json").write_text(json.dumps(PIECES, indent=1) + "\n")
    print(f"{len(PIECES)} textures in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
