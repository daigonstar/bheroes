"""Draw stand-in pixel textures for Cinder Ward's side areas.

Lantern Row, the old dojo, Laundry Court, Market Row and the Line 3 siding are
mostly built from Cinder Ward's tile set and the bunker's surfaces. This draws
the few things neither has: burned boards, torn shoji, the children's chalk
drawings, a train. Save a PNG of the same name and size over one in
assets/textures/cinder_side/ and the model wears it (docs/cinder_side_art_prompts.md).

    python3 tools/make_side_textures.py [name ...]      (needs Pillow)

SURFACES tile, at 20 art pixels per metre. CARDS are pictures: one of their
pixels is one game pixel, so each is exactly as big as it looks in the game.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_hub_textures import Art, glyphs, mul, planks, rgb, tatami  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "cinder_side")


# ---------------------------------------------------------------- tiling surfaces

def char_planks():
    """Floorboards after the fire: black in patches, ash in the gaps."""
    im = planks("5a4030", 31)
    px = im.load()
    r = random.Random(4)
    burns = [(r.randrange(40), r.randrange(40), r.randint(6, 12)) for _ in range(6)]
    for y in range(40):
        for x in range(40):
            k = 1.0
            for bx, by, br in burns:
                d = math.hypot(min(abs(x - bx), 40 - abs(x - bx)), min(abs(y - by), 40 - abs(y - by)))
                if d < br:
                    k = min(k, 0.38 + 0.5 * d / br)
            c = mul(px[x, y][:3], k)
            if y % 8 == 7 and r.random() < 0.3:
                c = (116, 108, 108)
            px[x, y] = (*c, 255)
    return im


def plaster_old():
    """Limewashed clay wall, stained at the bottom of every tile by rain."""
    a = Art(40, 40, "b7a58a", 9)
    for y in range(40):
        for x in range(40):
            k = 0.94 + 0.05 * math.sin(x * 0.7 + y * 0.31) + 0.04 * math.sin(y * 0.9 - x * 0.2)
            a.im.putpixel((x, y), (*mul(rgb("b7a58a"), k), 255))
    for x0, y0 in ((6, 4), (23, 17), (31, 30)):
        a.line([(x0, y0), (x0 + 4, y0 + 5), (x0 + 3, y0 + 9)], "8a7760")
    a.noise(0.06, 0.6)
    return a.im


def roof_tiles():
    """Overlapping clay roof tiles."""
    a = Art(40, 40, "3d4458", 12)
    for row in range(5):
        for col in range(5):
            x, y = col * 8 + (row % 2) * 4 - 4, row * 8
            a.rect(x, y, 8, 8, "3d4458", 0.8 + 0.3 * a.r.random())
            a.rect(x + 1, y + 6, 6, 1, "6a7390")
            a.rect(x, y + 7, 8, 1, "1c2030")
            a.rect(x + 7, y, 1, 8, "242a3a")
    a.noise(0.05, 0.4)
    return a.im


def train_panel():
    """The side of a Line 3 car: ribbed steel with a faded stripe."""
    a = Art(40, 40, "77808c", 15)
    for y in range(0, 40, 4):
        a.rect(0, y, 40, 1, "98a2ae")
        a.rect(0, y + 3, 40, 1, "4c535e")
    a.rect(0, 16, 40, 5, "b8622e")
    a.rect(0, 16, 40, 1, "e08a4a")
    for _ in range(9):
        x = a.r.randrange(40)
        a.rect(x, a.r.randrange(30), 1, a.r.randint(3, 9), "6b4634")
    a.noise(0.07, 0.6)
    return a.im


# ---------------------------------------------------------------- pictures

def shoji_paper(torn=False, lit=True):
    w, h = 72, 128
    a = Art(w, h, "e8cf98" if lit else "8c8290", 24)
    for y in range(h):
        k = 1.06 - 0.22 * y / h
        for x in range(w):
            a.im.putpixel((x, y), (*mul(rgb("e8cf98" if lit else "8c8290"), k), 255))
    if torn:
        r = random.Random(6)
        for cx, cy, br in ((20, 30, 15), (52, 58, 17), (30, 88, 11), (60, 18, 8)):
            n = 14
            rad = [br * r.uniform(0.6, 1.1) for _ in range(n)]
            for y in range(max(0, cy - br - 2), min(h, cy + br + 2)):
                for x in range(max(0, cx - br - 2), min(w, cx + br + 2)):
                    ang = (math.atan2(y - cy, x - cx) / (2 * math.pi) * n) % n
                    i = int(ang)
                    lim = rad[i] + (rad[(i + 1) % n] - rad[i]) * (ang - i)
                    d = math.hypot(x - cx, y - cy)
                    if d < lim:
                        a.im.putpixel((x, y), (0, 0, 0, 0))
                    elif d < lim + 3:
                        a.im.putpixel((x, y), (*rgb("3a2622"), 255))
    wood = "4a3020" if lit else "2a2024"
    for x in (0, 23, 46, 69):
        a.rect(x, 0, 3, h, wood)
        a.rect(x, 0, 1, h, wood, 1.4)
    for y in (0, 25, 50, 75, 98, 125):
        a.rect(0, y, w, 3, wood)
        a.rect(0, y, w, 1, wood, 1.4)
    a.rect(0, 100, w, 26, wood, 1.15)
    a.rect(3, 103, w - 6, 1, wood, 1.7)
    if torn:  # a bar or two burned through
        for x, y, bw, bh in ((14, 50, 9, 3), (46, 50, 3, 20)):
            a.d.rectangle([x, y, x + bw, y + bh], fill=(0, 0, 0, 0))
    return a.im


def long_scroll():
    """The dojo's calligraphy, hung between the shoji."""
    a = Art(34, 104, "cbb98c", 20)
    a.rect(0, 0, 34, 4, "4a2a1c")
    a.rect(0, 100, 34, 4, "4a2a1c")
    a.rect(4, 8, 26, 88, "efe6cc")
    for cy in (14, 40, 66):
        ink = "1c1620"
        a.line([(9, cy + 5), (25, cy + 3)], ink, 3)
        a.line([(17, cy), (16, cy + 19)], ink, 3)
        a.line([(16, cy + 9), (8, cy + 20)], ink, 2)
        a.line([(17, cy + 9), (26, cy + 20)], ink, 2)
        if cy == 40:
            a.line([(9, cy + 14), (25, cy + 13)], ink, 2)
    a.rect(23, 88, 5, 5, "b8322e")
    a.noise(0.04, 0.4)
    return a.im


def chalk_kids():
    """Nine chalk children, a tall teacher, and someone with a lamp."""
    a = Art(150, 62, None, 40)
    def person(x, base, size, col, hair):
        a.oval(x - size // 5, base - size, size // 2, size // 2, col)
        a.rect(x - size // 6, base - size, size // 2 - 1, 2, hair)
        a.line([(x, base - size // 2), (x, base - size // 5)], col, 2)
        a.line([(x, base - size // 5), (x - size // 5, base)], col, 2)
        a.line([(x, base - size // 5), (x + size // 5, base)], col, 2)
        a.line([(x - size // 3, base - size // 3), (x + size // 3, base - size // 3)], col, 1)
    cols = ("ff9ab0", "9ae0ff", "ffe08a", "a8f0a0", "ffb070", "d0a8ff", "ff9ab0", "9ae0ff", "ffe08a")
    for i, c in enumerate(cols):
        person(10 + i * 12, 56 - (i % 3), 18 + (i * 5) % 7, c, "f4f0e8")
    person(120, 56, 34, "f4f0e8", "ffb070")
    person(138, 56, 30, "a8f0a0", "a8f0a0")
    a.oval(141, 36, 6, 6, "ffe08a")
    a.line([(144, 33), (146, 29)], "ffe08a")
    a.line([(149, 38), (149, 34)], "ffe08a")
    a.oval(4, 3, 13, 13, "ffe08a")
    glyphs(a, 40, 5, 7, "f4f0e8", 8, 11, down=False)
    return a.im


def train_window():
    a = Art(52, 44, "2a3038", 41)
    a.rect(3, 3, 46, 34, "131a28")
    for x in range(3, 49):
        for y in range(3, 37):
            if (x + y) % 23 < 5:
                a.rect(x, y, 1, 1, "26354a")
    a.line([(18, 4), (25, 17), (21, 24), (31, 36)], "8fa4b8")
    a.line([(25, 17), (38, 12)], "8fa4b8")
    a.frame(3, 3, 46, 34, "8a949e")
    a.rect(0, 39, 52, 2, "9aa4ae")
    return a.im


def train_door():
    a = Art(56, 92, "5c6570", 42)
    a.rect(2, 2, 25, 88, "6c7681")
    a.rect(29, 2, 25, 88, "6c7681")
    for x in (7, 34):
        a.rect(x, 10, 15, 30, "131a28")
        a.frame(x, 10, 15, 30, "98a2ae")
        a.line([(x + 3, 30), (x + 11, 14)], "35506a")
    a.rect(27, 0, 2, 92, "1c2026")
    a.rect(2, 56, 25, 5, "b8622e")
    a.rect(29, 56, 25, 5, "b8622e")
    a.noise(0.05, 0.5)
    return a.im


def laundry_sign():
    a = Art(64, 26, "16202e", 43)
    a.frame(0, 0, 64, 26, "5fd8ff")
    a.frame(2, 2, 60, 22, "2a6a88")
    for i in range(3):
        a.oval(7 + i * 5, 7 + (i % 2) * 5, 6, 6, "bdf2ff")
    glyphs(a, 28, 8, 3, "bdf2ff", 9, 11, down=False)
    return a.im


def row_sign():
    a = Art(28, 84, "2a120e", 44)
    a.frame(0, 0, 28, 84, "ff8a3a")
    a.frame(2, 2, 24, 80, "8a3a1a")
    glyphs(a, 7, 9, 4, "ffd08a", 14, 18)
    return a.im


def market_sign():
    a = Art(120, 24, "1c0f1e", 45)
    a.frame(0, 0, 120, 24, "ffb04a")
    glyphs(a, 14, 6, 6, "ffe0a0", 11, 17, down=False)
    a.rect(4, 4, 3, 16, "ff5a7a")
    a.rect(113, 4, 3, 16, "ff5a7a")
    return a.im


SURFACES = {"char_planks": char_planks, "plaster_old": plaster_old, "roof_tiles": roof_tiles,
            "train_panel": train_panel, "dojo_planks": lambda: planks("a87444", 32), "tatami": tatami}
CARDS = {"shoji_lit": shoji_paper, "shoji_torn": lambda: shoji_paper(True, False), "long_scroll": long_scroll,
         "chalk_kids": chalk_kids, "train_window": train_window, "train_door": train_door,
         "laundry_sign": laundry_sign, "row_sign": row_sign, "market_sign": market_sign}


def main():
    os.makedirs(OUT, exist_ok=True)
    everything = {**SURFACES, **CARDS}
    names = sys.argv[1:]
    if not names:
        raise SystemExit("Robb has painted all of these (tools/slice_alleys.py). Name the ones to draw over the painting.")
    for name in names:
        everything[name]().save(os.path.join(OUT, name + ".png"))
    print(f"side textures: {len(names)} written to {os.path.normpath(OUT)}")


if __name__ == "__main__":
    main()
