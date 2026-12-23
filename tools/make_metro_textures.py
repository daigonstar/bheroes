#!/usr/bin/env python3
"""Draw the flooded metro's texture set: station tile, platform slabs, tunnel
rings, train cars, the Choir's server racks and mirror plate, black water, signs
and the painted ceiling.

These were the stand-ins before Robb's painted sheets. Only the yellow platform
edge (tactile) is still from here: tools/slice_metro.py cuts everything else out
of art_source/metro/, and this script runs it at the end so the painted pieces
always win.

    python3 tools/make_metro_textures.py      (needs Pillow, numpy and scipy)

One texture pixel = 0.05 m in the 3D set (2 game pixels), like the other sets.
The drawing helpers are Ward-7's and Dock 19's. Writes assets/textures/metro/*.png
and pieces.json (sizes for the Blender build).
"""
import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import make_dock19_textures as d19
import make_ward7_textures as w7
import slice_metro
from make_dock19_textures import cut, sign_board
from make_ward7_textures import noise, rgb, rust, save, shade, surface

OUT = Path(__file__).resolve().parents[1] / "assets/textures/metro"

d19.GLYPHS.update({
    "4": ("101", "101", "111", "001", "001"), "3": ("111", "001", "011", "001", "111"), "W": ("101", "101", "111", "111", "101"),
    "Y": ("101", "101", "010", "010", "010"), "G": ("111", "100", "101", "101", "111"), "V": ("101", "101", "101", "101", "010"),
    ":": ("0", "1", "0", "1", "0"),
})


# ------------------------------------------------------------- tiling surfaces

def tiles(name, base, band, seed, grime):
    """Glazed station tile in a running bond, with a coloured band at eye height."""
    img = surface(64, 80, base, seed, 0.14, 32)
    r = random.Random(seed)
    for row, y in enumerate(range(0, 80, 8)):
        off = 8 if row % 2 else 0
        banded = row in (4, 5)
        for x in range(-off, 64, 16):
            x0, x1 = max(0, x), min(63, x + 15)
            if banded:
                img.paste(rgb(band) + (255,), (x0, y, x1 + 1, y + 8))
            shade(img, (x0, y, x1, y + 7), r.choice((0.9, 0.97, 1.0, 1.04)))
            shade(img, (x0, y, x1, y), 1.22)
            shade(img, (x0, y + 7, x1, y + 7), 0.5)
            if x + 15 < 64:
                shade(img, (x1, y, x1, y + 7), 0.55)
            if r.random() < 0.05:  # one has fallen off
                img.paste(surface(x1 - x0, 7, "3a3c44", x + y + 99, 0.3, 4), (x0, y))
    rust(img, seed, 40, grime)
    save(name, img)


def platform_slab():
    """Platform paving with worn joints."""
    img = surface(64, 64, "72747c", 301, 0.2, 32)
    for i in (0, 32):
        shade(img, (i, 0, i, 63), 0.5)
        shade(img, (i + 1, 0, i + 1, 63), 1.18)
        shade(img, (0, i, 63, i), 0.5)
        shade(img, (0, i + 1, 63, i + 1), 1.18)
    rust(img, 301, 30, "3c4450")
    save("platform_slab", img)


def tactile():
    """The yellow bobbled line at a platform's edge."""
    img = surface(32, 8, "c8a03c", 303, 0.18, 8)
    for x in range(2, 32, 5):
        for y in (2, 5):
            img.putpixel((x, y), (250, 220, 130, 255))
            img.putpixel((x + 1, y), (240, 200, 104, 255))
            img.putpixel((x, y + 1), (120, 88, 40, 255))
    shade(img, (0, 7, 31, 7), 0.5)
    save("tactile", img)


def tunnel_ring():
    """Bolted cast-iron tunnel segments."""
    img = surface(96, 64, "4a4c5a", 305, 0.28)
    for x in (0, 48):
        shade(img, (x, 0, x + 1, 63), 0.35)
        shade(img, (x + 2, 0, x + 3, 63), 1.4)
        shade(img, (x + 45, 0, x + 46, 63), 0.7)
        for y in range(5, 64, 10):
            img.putpixel((x + 5, y), (150, 150, 170, 255))
            img.putpixel((x + 5, y + 1), (34, 34, 46, 255))
    shade(img, (0, 32, 95, 32), 0.4)
    shade(img, (0, 33, 95, 33), 1.3)
    rust(img, 305, 80, "6a4030")
    rust(img, 306, 30, "a8b0b8")  # lime where it leaks
    save("tunnel_ring", img)


def ballast():
    img = surface(64, 32, "46444e", 307, 0.3, 8)
    r = random.Random(307)
    d = ImageDraw.Draw(img)
    for _ in range(110):
        x, y, w = r.randrange(62), r.randrange(30), r.randrange(2, 5)
        k = r.randrange(56, 110)
        d.ellipse((x, y, x + w, y + 2), fill=(k, k - 2, k + 10, 255))
        d.point((x + 1, y), fill=(k + 40, k + 38, k + 52, 255))
    save("ballast", img)


def black_water():
    """Still black water, with thin violet and cold blue lights lying on it."""
    n = noise(128, 96, 311, 16) * 0.5 + noise(128, 96, 312, 8) * 0.5
    arr = np.zeros((96, 128, 3), np.uint8)
    for lo, c in ((0.0, "0a0b16"), (0.44, "10121f"), (0.6, "181a2e"), (0.72, "22243e")):
        arr[n >= lo] = rgb(c)
    img = Image.fromarray(arr).convert("RGBA")
    r = random.Random(311)
    for _ in range(130):
        x, y, w = r.randrange(128), r.randrange(96), r.randrange(4, 15)
        c = r.choice(("2a2e50", "2a2e50", "383c66", "5a4690", "8a6ad0", "4a7a9a"))
        for i in range(w):
            img.putpixel(((x + i) % 128, y), rgb(c) + (255,))
    save("black_water", img)


def nave_wall():
    """The server hall's concrete, with conduits laid over it like organ pipes."""
    img = surface(64, 96, "3e3c4e", 321, 0.26, 32)
    for y in (0, 48):
        shade(img, (0, y, 63, y + 1), 0.45)
        shade(img, (0, y + 2, 63, y + 2), 1.3)
    d = ImageDraw.Draw(img)
    for x, w in ((6, 3), (12, 2), (40, 3), (47, 3), (54, 2)):
        d.rectangle((x, 0, x + w, 95), fill=(38, 36, 54, 255))
        d.line((x, 0, x, 95), fill=(104, 98, 138, 255))
        for y in (20, 68):
            d.rectangle((x - 1, y, x + w + 1, y + 2), fill=(82, 78, 104, 255))
    rust(img, 321, 34, "2a3040")
    save("nave_wall", img)


def nave_floor():
    img = surface(64, 64, "4c4a5e", 323, 0.22, 32)
    for i in (0, 32):
        shade(img, (i, 0, i, 63), 0.45)
        shade(img, (0, i, 63, i), 0.45)
        shade(img, (0, i + 1, 63, i + 1), 1.3)
    rust(img, 323, 24, "2a2c40")
    save("nave_floor", img)


def mirror():
    """Chrome plate polished until it shows you, or somebody."""
    img = Image.new("RGBA", (48, 64))
    px = img.load()
    for y in range(64):
        for x in range(48):
            v = 0.5 + 0.5 * math.sin((x + y * 0.6) * 0.22) * math.cos(y * 0.09)
            v = round(v * 6) / 6
            px[x, y] = (int(92 + 120 * v), int(90 + 116 * v), int(124 + 118 * v), 255)
    for x in (0, 24):
        shade(img, (x, 0, x, 63), 0.35)
        shade(img, (x + 1, 0, x + 1, 63), 1.3)
    shade(img, (0, 0, 47, 1), 0.4)
    save("mirror", img)


def car_side():
    """A Line 3 car from outside: dented steel, a blue band, windows gone dark."""
    img = surface(128, 56, "7c828e", 331, 0.18, 32)
    d = ImageDraw.Draw(img)
    shade(img, (0, 0, 127, 2), 0.6)
    d.rectangle((0, 34, 127, 40), fill=(52, 92, 152, 255))
    d.line((0, 34, 127, 34), fill=(112, 156, 214, 255))
    for x in (8, 32, 72, 96):
        d.rectangle((x, 9, x + 19, 28), fill=(40, 42, 54, 255))
        d.rectangle((x + 1, 10, x + 18, 27), fill=(22, 26, 40, 255))
        d.line((x + 3, 24, x + 14, 12), fill=(70, 80, 112, 255))
        d.line((x + 6, 25, x + 17, 13), fill=(48, 56, 82, 255))
    for x in (56, 64):  # the doors
        d.rectangle((x, 6, x + 7, 53), fill=(98, 104, 118, 255), outline=(44, 46, 58, 255))
        d.rectangle((x + 2, 10, x + 5, 26), fill=(22, 26, 40, 255))
    shade(img, (0, 0, 0, 55), 0.4)
    shade(img, (127, 0, 127, 55), 0.4)
    for y in range(43, 56, 4):
        shade(img, (0, y, 127, y), 0.75)
    rust(img, 331, 90, "6a4636")
    save("car_side", img, 48)


def car_inside():
    """The same car from inside: cream panels, a window full of black water."""
    img = surface(96, 80, "a89c88", 333, 0.12, 32)
    d = ImageDraw.Draw(img)
    for x in (6, 52):
        d.rectangle((x, 16, x + 37, 48), fill=(86, 80, 78, 255))
        d.rectangle((x + 2, 18, x + 35, 46), fill=(14, 16, 30, 255))
        d.rectangle((x + 2, 36, x + 35, 46), fill=(24, 24, 46, 255))
        for k in range(3):
            d.line((x + 6 + k * 9, 38 + k * 2, x + 14 + k * 9, 38 + k * 2), fill=(96, 78, 158, 255))
        d.line((x + 2, 26, x + 35, 26), fill=(86, 80, 78, 255))
    shade(img, (0, 0, 95, 1), 0.5)
    shade(img, (0, 56, 95, 56), 0.5)
    shade(img, (0, 57, 95, 57), 1.2)
    for x in (0, 48):
        shade(img, (x, 0, x, 79), 0.55)
    rust(img, 333, 46, "6e5a50")
    save("car_inside", img)


def car_floor():
    img = surface(64, 32, "585462", 335, 0.22, 16)
    for y in range(0, 32, 4):
        shade(img, (0, y, 63, y), 0.68)
        shade(img, (0, y + 1, 63, y + 1), 1.16)
    rust(img, 335, 20, "3a3440")
    save("car_floor", img)


def pump_wall():
    """Wet brick with a tide line for every bad winter."""
    img = surface(64, 96, "54605e", 341, 0.24)
    r = random.Random(341)
    for row, y in enumerate(range(0, 96, 6)):
        off = 6 if row % 2 else 0
        shade(img, (0, y, 63, y), 0.45)
        for x in range(off, 64, 12):
            shade(img, (x, y, x, y + 5), 0.5)
            shade(img, (x + 1, y + 1, min(63, x + 10), y + 1), r.choice((1.0, 1.15, 1.25)))
    for y, k in ((30, 1.5), (52, 1.35), (71, 1.4)):
        shade(img, (0, y, 63, y), k)
        shade(img, (0, y + 1, 63, y + 12), 0.82)
    rust(img, 341, 60, "35503e")
    save("pump_wall", img)


# ------------------------------------------------------------- cut-out pieces

def rack(name, lights, seed):
    """One server rack with its lights on."""
    img, d = cut(40, 72)
    r = random.Random(seed)
    d.rectangle((0, 0, 39, 71), fill=(26, 25, 40, 255))
    d.rectangle((0, 0, 39, 1), fill=(96, 92, 128, 255))
    d.rectangle((0, 0, 1, 71), fill=(70, 66, 96, 255))
    for y in range(4, 68, 6):
        d.rectangle((4, y, 35, y + 4), fill=(44, 42, 62, 255))
        d.line((4, y, 35, y), fill=(74, 70, 100, 255))
        for x in range(6, 34, 3):
            if r.random() < 0.55:
                d.point((x, y + 2), fill=rgb(r.choice(lights)) + (255,))
        if r.random() < 0.4:
            d.rectangle((26, y + 2, 33, y + 2), fill=rgb(lights[0]) + (255,))
    save(name, img)


def cables():
    """Bundles of black cable hung in loops from the ceiling."""
    img, d = cut(120, 64)
    r = random.Random(351)
    for k in range(13):
        x0 = r.randrange(-10, 90)
        x1 = x0 + r.randrange(30, 60)
        drop = r.randrange(18, 58)
        c = r.choice(((30, 28, 44), (40, 36, 58), (54, 48, 78)))
        last = None
        for i in range(25):
            t = i / 24
            p = (x0 + (x1 - x0) * t, 4 * drop * t * (1 - t))
            if last:
                d.line((*last, *p), fill=c + (255,), width=2)
                if k % 4 == 0 and i % 6 == 3:
                    d.point(p, fill=(170, 120, 255, 255))
            last = p
    save("cables", img)


def turnstile():
    img, d = cut(34, 24)
    d.rectangle((2, 3, 31, 23), fill=(96, 102, 116, 255))
    d.rectangle((2, 3, 31, 5), fill=(168, 176, 192, 255))
    d.rectangle((5, 8, 14, 12), fill=(28, 30, 44, 255))
    d.rectangle((6, 9, 9, 11), fill=(230, 70, 60, 255))
    d.rectangle((18, 8, 28, 20), fill=(62, 66, 80, 255))
    for a in (-0.6, 0.5, 1.6):
        d.line((23, 13, 23 + 9 * math.cos(a), 13 + 9 * math.sin(a)), fill=(206, 212, 224, 255), width=2)
    save("turnstile", img)


def ticket_machine():
    img, d = cut(26, 40)
    d.rectangle((1, 0, 24, 39), fill=(62, 88, 128, 255))
    d.rectangle((1, 0, 24, 1), fill=(126, 160, 206, 255))
    d.rectangle((4, 5, 21, 15), fill=(24, 40, 52, 255))
    d.rectangle((5, 6, 20, 14), fill=(94, 190, 196, 255))
    for i in range(3):
        d.line((7, 8 + i * 2, 13 + i * 2, 8 + i * 2), fill=(24, 60, 72, 255))
    for x in range(5, 21, 5):
        for y in (19, 23, 27):
            d.rectangle((x, y, x + 2, y + 1), fill=(200, 206, 214, 255))
    d.rectangle((6, 32, 19, 36), fill=(20, 22, 32, 255))
    save("ticket_machine", img)


def station_clock():
    """Stopped at sixteen minutes to midnight."""
    img, d = cut(34, 40)
    d.rectangle((16, 0, 17, 8), fill=(80, 80, 96, 255))
    d.ellipse((1, 6, 32, 37), fill=(58, 60, 76, 255))
    d.ellipse((3, 8, 30, 35), fill=(238, 228, 196, 255))
    for i in range(12):
        a = i * math.tau / 12
        d.point((16.5 + 11 * math.cos(a), 21.5 + 11 * math.sin(a)), fill=(60, 50, 60, 255))
    for mins, r, w in ((44 / 60, 10, 1), (11.73 / 12, 7, 2)):
        a = mins * math.tau - math.pi / 2
        d.line((16.5, 21.5, 16.5 + r * math.cos(a), 21.5 + r * math.sin(a)), fill=(44, 36, 48, 255), width=w)
    save("station_clock", img)


def reed_shelf():
    """What people gave away, in glass, on shelves."""
    img, d = cut(72, 56)
    r = random.Random(361)
    d.rectangle((0, 0, 71, 55), fill=(40, 32, 44, 255))
    for y in (0, 18, 36, 53):
        d.rectangle((0, y, 71, y + 2), fill=(104, 78, 74, 255))
        d.line((0, y, 71, y), fill=(156, 122, 108, 255))
    for y in (3, 21, 39):
        x = 3
        while x < 67:
            h = r.randrange(8, 13)
            c = rgb(r.choice(("b48aff", "8ab8ff", "e8c0ff", "ffd8a0", "9af0e0")))
            if r.random() < 0.88:
                d.rectangle((x, y + 14 - h, x + 2, y + 13), fill=tuple(int(v * 0.6) for v in c) + (255,))
                d.line((x, y + 14 - h, x, y + 13), fill=c + (255,))
                d.point((x + 1, y + 14 - h), fill=(255, 255, 255, 255))
            x += r.randrange(4, 7)
    save("reed_shelf", img)


def candles():
    img, d = cut(40, 14)
    r = random.Random(363)
    for x in range(2, 38, 5):
        h = r.randrange(4, 10)
        d.rectangle((x, 13 - h, x + 2, 13), fill=(226, 212, 232, 255))
        d.rectangle((x + 2, 13 - h, x + 2, 13), fill=(150, 132, 168, 255))
        d.rectangle((x + 1, 10 - h, x + 1, 12 - h), fill=(214, 150, 255, 255))
        d.point((x + 1, 11 - h), fill=(255, 240, 255, 255))
    save("candles", img)


def fork_banner():
    """The Choir's sign: a tuning fork in half a face."""
    img, d = cut(40, 84)
    d.polygon([(2, 0), (37, 0), (37, 74), (20, 83), (2, 74)], fill=(52, 38, 78, 255))
    d.line((2, 0, 2, 74), fill=(98, 74, 142, 255))
    d.line((37, 0, 37, 74), fill=(30, 22, 48, 255))
    d.chord((8, 12, 31, 44), 90, 270, fill=(196, 198, 222, 255))
    d.chord((8, 12, 31, 44), 270, 90, fill=(28, 22, 42, 255))
    d.rectangle((13, 26, 17, 27), fill=(40, 34, 60, 255))
    c = (206, 160, 255, 255)
    d.rectangle((15, 50, 16, 60), fill=c)
    d.rectangle((23, 50, 24, 60), fill=c)
    d.rectangle((15, 60, 24, 61), fill=c)
    d.rectangle((19, 61, 20, 72), fill=c)
    save("fork_banner", img)


def washing():
    img, d = cut(96, 34)
    d.line((0, 1, 95, 3), fill=(168, 160, 150, 255))
    for x, w, h, c in ((4, 16, 22, "b8604a"), (24, 12, 26, "5a7a9a"), (40, 18, 18, "d8c8a8"), (62, 8, 12, "8a9a6a"), (72, 8, 12, "8a9a6a"), (83, 11, 24, "a87a9a")):
        d.rectangle((x, 3, x + w, 3 + h), fill=rgb(c) + (255,))
        shade(img, (x, 3, x + 1, 3 + h), 1.3)
        shade(img, (x + w - 2, 3, x + w, 3 + h), 0.7)
        d.point((x + 2, 2), fill=(240, 220, 160, 255))
        d.point((x + w - 2, 2), fill=(240, 220, 160, 255))
    save("washing", img)


def bed_roll():
    img, d = cut(52, 22)
    d.rectangle((0, 13, 51, 20), fill=(96, 78, 66, 255))
    d.rectangle((0, 13, 51, 14), fill=(150, 124, 100, 255))
    d.rounded_rectangle((3, 5, 48, 14), 3, fill=(92, 112, 140, 255))
    d.rounded_rectangle((3, 5, 14, 12), 3, fill=(214, 206, 190, 255))
    for x in range(18, 48, 8):
        d.line((x, 6, x, 13), fill=(178, 92, 74, 255), width=2)
    save("bed_roll", img)


def string_map():
    """Remy's map: pins and coloured string over an old timetable."""
    img, d = cut(60, 44)
    d.rectangle((0, 0, 59, 43), fill=(118, 90, 68, 255))
    d.rectangle((3, 3, 56, 40), fill=(206, 194, 164, 255))
    hub = (32, 20)
    pins = ((8, 8, "d84a4a"), (50, 8, "4a8ad8"), (52, 32, "4ab87a"), (10, 34, "e0a03a"), (26, 36, "a06ad8"), (44, 20, "e86aa0"), (18, 18, "4ac0c8"))
    for x, y, c in pins:
        d.line((*hub, x, y), fill=rgb(c) + (255,))
    for x, y, _ in pins:
        d.rectangle((x - 1, y - 1, x, y), fill=(240, 60, 60, 255))
    d.ellipse((29, 17, 35, 23), outline=(60, 44, 50, 255))
    save("string_map", img)


def painted_sky():
    """The night sky Ives is painting on the concourse ceiling."""
    w, h = 256, 64
    n = noise(w, h, 371, 32) * 0.6 + noise(w, h, 372, 8) * 0.4
    base, blue = np.array(rgb("141a3c"), float), np.array(rgb("34488e"), float)
    k = np.round(np.clip((n - 0.3) * 2.0, 0, 1) * 5)[..., None] / 5
    img = Image.fromarray((base * (1 - k) + blue * k).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(img)
    r = random.Random(371)
    for _ in range(170):
        x, y = r.randrange(w), r.randrange(h)
        d.point((x, y), fill=r.choice(((236, 232, 255, 255), (170, 180, 226, 255), (255, 232, 170, 255))))
    for shape in (((20, 44), (38, 30), (52, 36), (70, 18), (84, 26)), ((120, 14), (134, 28), (128, 44), (150, 48)), ((190, 40), (206, 22), (224, 30), (240, 12))):
        d.line(shape, fill=(150, 140, 196, 255))
        for x, y in shape:
            d.line((x - 2, y, x + 2, y), fill=(255, 240, 190, 255))
            d.line((x, y - 2, x, y + 2), fill=(255, 240, 190, 255))
    save("painted_sky", img, 48)


def line_map():
    """The Meridian Line's enamel map, every ward on one string."""
    img, d = cut(110, 30)
    d.rectangle((0, 0, 109, 29), fill=(226, 222, 206, 255))
    d.rectangle((0, 0, 109, 29), outline=(60, 74, 110, 255))
    d.rectangle((3, 3, 106, 7), fill=(52, 86, 150, 255))
    d.line((8, 18, 102, 18), fill=(214, 148, 50, 255), width=2)
    for i, x in enumerate(range(8, 104, 13)):
        d.ellipse((x - 2, 16, x + 2, 20), fill=(250, 248, 240, 255), outline=(60, 54, 66, 255))
        d.line((x, 23, x + 6, 23), fill=(90, 90, 110, 255))
    rust(img, 381, 26, "8a7a60")
    save("line_map", img)


def main():
    w7.OUT = OUT
    OUT.mkdir(parents=True, exist_ok=True)
    w7.PIECES.clear()
    tiles("station_tile", "a2aaa6", "3c7880", 311, "4c5a56")
    tiles("concourse_tile", "b8a892", "a8583c", 313, "6a5444")
    tiles("halt_tile", "b0a68c", "3c5a92", 315, "5c5448")
    platform_slab(); tactile(); tunnel_ring(); ballast(); black_water(); nave_wall(); nave_floor(); mirror()
    car_side(); car_inside(); car_floor(); pump_wall()
    rack("rack_violet", ("b07aff", "e0b0ff", "7a5ae0"), 401)
    rack("rack_cold", ("5ad0ff", "b07aff", "ff5a6a"), 403)
    cables(); turnstile(); ticket_machine(); station_clock(); reed_shelf(); candles(); fork_banner()
    washing(); bed_roll(); string_map(); painted_sky(); line_map()
    sign_board("sign_line3", "LINE 3", 4, "9adcff", "3a6a9a")
    sign_board("sign_line4", "LINE 4", 4, "ffc46a", "9a6a2a")
    sign_board("sign_way_out", "WAY OUT", 3, "ffe08a", "9a7a2a", 5)
    sign_board("sign_meridian_halt", "MERIDIAN HALT", 3, "ffe6b0", "8a6a3a")
    sign_board("sign_soup", "SOUP", 3, "ffb050", "a05a28", 5)
    sign_board("sign_pumps", "PUMPS", 3, "9af0c8", "2c7a60", 5)
    with open(OUT / "pieces.json", "w") as f:
        json.dump(w7.PIECES, f, indent=1, sort_keys=True)
        f.write("\n")
    print(f"{len(w7.PIECES)} pieces -> {OUT}")
    slice_metro.main()


if __name__ == "__main__":
    main()
