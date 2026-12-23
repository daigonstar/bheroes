"""Draw stand-in pixel textures for the bunker hub.

The hub's 3D models need surfaces Cinder Ward's tile set doesn't have: bunker
concrete, rock, tatami, kitchen tiles, posters, screens. This draws simple ones so the
hub can be built and played now. They are meant to be replaced by Robb's own
sheets (docs/hub_sprite_prompts.md, sheets hub_surfaces and hub_panels): save
a PNG of the same name and size over one in assets/textures/hub/ and the
model wears it. Running this script again puts the stand-ins back.

    python3 tools/make_hub_textures.py [name ...]      (needs Pillow)

SURFACES tile, at 20 art pixels per metre (like Cinder Ward's).
Pictures are drawn larger, then shrunk to the size they have on screen (FITTED).
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "textures", "hub")

# The pictures' sizes in pixels. On screen one of their pixels is one game pixel,
# so each is exactly as big as its panel looks at its place in the room. Same
# numbers in tools/slice_hub.py.
FITTED = {
    "mission_wall": (85, 55), "photo_wall": (55, 20), "poster_fight": (24, 34), "poster_band": (24, 34),
    "screen_map": (26, 17), "screen_comms": (26, 17), "screen_text": (26, 17), "screen_static": (26, 17),
    "shelf_noodles": (32, 63), "scroll": (18, 37), "jukebox_face": (28, 43), "vending_face": (34, 62),
    "server_face": (29, 57), "noren": (65, 26)}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mul(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


class Art:
    def __init__(self, w, h, fill=None, seed=1):
        self.im = Image.new("RGBA", (w, h), (*rgb(fill), 255) if fill else (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
        self.w, self.h = w, h
        self.r = random.Random(seed)

    def rect(self, x, y, w, h, c, k=1.0):
        self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=(*mul(rgb(c), k), 255))

    def frame(self, x, y, w, h, c):
        self.d.rectangle([x, y, x + w - 1, y + h - 1], outline=(*rgb(c), 255))

    def line(self, pts, c, w=1):
        self.d.line(pts, fill=(*rgb(c), 255), width=w)

    def oval(self, x, y, w, h, c):
        self.d.ellipse([x, y, x + w - 1, y + h - 1], fill=(*rgb(c), 255))

    def noise(self, amount, chance=1.0, box=None):
        px = self.im.load()
        x0, y0, w, h = box or (0, 0, self.w, self.h)
        for y in range(y0, y0 + h):
            for x in range(x0, x0 + w):
                p = px[x, y]
                if p[3] and self.r.random() < chance:
                    k = 1.0 + self.r.choice((-1, -0.5, 0, 0.5, 1)) * amount
                    px[x, y] = (*mul(p[:3], k), 255)


def glyphs(a, x, y, n, c, size=5, step=7, down=True):
    """Made-up brush marks that read as writing from a distance, but say nothing."""
    for i in range(n):
        ox, oy = (x, y + i * step) if down else (x + i * step, y)
        a.line([(ox, oy + 1), (ox + size - 1, oy + 1)], c)
        a.line([(ox + size // 2, oy), (ox + size // 2, oy + size - 1)], c)
        if a.r.random() < 0.6:
            a.line([(ox, oy + size - 1), (ox + size - 1, oy + size - 1)], c)
        if a.r.random() < 0.5:
            a.line([(ox, oy + 2), (ox, oy + size - 1)], c)


# ---------------------------------------------------------------- tiling surfaces

def planks(base, seed, rows=8, vertical=False):
    a = Art(40, 40, base, seed)
    n = 40 // rows
    for i in range(n):
        k = a.r.uniform(0.84, 1.12)
        for y in range(rows):
            for x in range(40):
                g = k * (0.97 + 0.06 * math.sin((x + i * 13) * 0.35 + math.sin(y * 1.7 + i)))
                a.im.putpixel((x, i * rows + y), (*mul(rgb(base), g), 255))
        a.rect(0, i * rows, 40, 1, base, k * 1.18)
        a.rect(0, i * rows + rows - 1, 40, 1, base, 0.5)
        j = (i * 17 + 7) % 40
        a.rect(j, i * rows, 1, rows, base, 0.5)
        a.rect((j + 2) % 40, i * rows + rows // 2, 1, 1, base, 0.45)
    a.noise(0.05, 0.5)
    if vertical:
        a.im = a.im.rotate(90)
    return a.im


def tatami():
    a = Art(40, 40, "a99a5e", 3)
    for y in range(40):
        for x in range(40):
            k = 1.0 if (x + (y // 2)) % 2 else 0.88
            a.im.putpixel((x, y), (*mul(rgb("a99a5e"), k), 255))
    a.rect(0, 0, 40, 3, "2f4a3e")
    a.rect(0, 1, 40, 1, "51705a")
    a.noise(0.06, 0.4)
    return a.im


def wall_tiles():
    a = Art(40, 40, "4a5a54", 5)
    for y in range(0, 40, 5):
        for x in range(0, 40, 5):
            green = (y // 5) in (0,)
            k = a.r.uniform(0.86, 1.06)
            a.rect(x, y, 4, 4, "2f7a6a" if green else "c4bfa6", k)
            a.rect(x, y, 4, 1, "4aa38d" if green else "ded9c0", k)
            if a.r.random() < 0.07:
                a.rect(x + 1, y + 2, 3, 2, "7a6a50")
    a.noise(0.04, 0.4)
    return a.im


def rug():
    a = Art(40, 40, "6e2a30", 6)
    for i in range(0, 40, 10):
        a.line([(0, i), (39, i)], "8f3a36")
    for y in range(5, 40, 10):
        for x in range(5, 40, 10):
            for k, c in ((3, "c9843a"), (1, "2f2a48")):
                a.d.polygon([(x - k, y), (x, y - k), (x + k, y), (x, y + k)], fill=(*rgb(c), 255))
    a.noise(0.07, 0.5)
    return a.im


def quilt():
    a = Art(20, 20, "33466e", 7)
    for y in range(0, 20, 5):
        for x in range(0, 20, 5):
            a.rect(x, y, 5, 5, ("33466e", "2a3858", "54688f")[(x // 5 + y // 5) % 3])
            a.rect(x + 2, y + 2, 1, 1, "b9c4d8")
    a.noise(0.05, 0.4)
    return a.im


def leather():
    a = Art(20, 20, "6a3a2a", 8)
    a.noise(0.09, 0.8)
    for _ in range(5):
        x, y = a.r.randrange(16), a.r.randrange(18)
        a.line([(x, y), (x + 3, y + 1)], "4a271d")
    return a.im


def steel():
    a = Art(40, 40, "8b929c", 9)
    for y in range(40):
        k = a.r.uniform(0.94, 1.05)
        for x in range(40):
            a.im.putpixel((x, y), (*mul(rgb("8b929c"), k), 255))
    a.rect(0, 0, 40, 1, "b9c0c8")
    a.rect(0, 39, 40, 1, "4e545e")
    for x in (2, 37):
        for y in (3, 36):
            a.rect(x, y, 1, 1, "3c414a")
    return a.im


def bunker_wall():
    """Poured concrete in two tall panels, with form holes and rust runs."""
    a = Art(80, 80, "7b8078", 31)
    a.noise(0.05, 0.7)
    for y in (0, 40):
        a.rect(0, y, 80, 1, "4d524e")
        a.rect(0, y + 1, 80, 1, "959a90")
    for x in (0, 40):
        a.rect(x, 0, 1, 80, "555a55")
    for x in (8, 32, 48, 72):
        for y in (8, 33, 48, 73):
            a.rect(x, y, 2, 2, "3d423f")
    for x, y, n in ((8, 10, 14), (72, 50, 18), (33, 75, 4), (41, 2, 11)):
        for i in range(n):
            a.im.putpixel((x, y + i), (*rgb("7a5a42" if i < n * 0.6 else "787060"), 255))
    return a.im


def rock():
    """The ground the bunker is dug into: broken layers of dark stone."""
    a = Art(80, 80, "5a4e4c", 32)
    a.noise(0.08, 0.8)
    for y0 in range(0, 80, 10):
        y = y0
        tone = a.r.choice(("4a403f", "685a55", "52484c"))
        for x in range(80):
            lift = abs(x - 40) // 14  # meets itself at the edges, so it tiles
            for h in range(a.r.randrange(2, 5)):
                a.im.putpixel((x, (y + h + lift) % 80), (*rgb(tone), 255))
    for _ in range(16):
        x, y, w = a.r.randrange(70), a.r.randrange(74), a.r.randrange(4, 9)
        a.rect(x, y, w, 3, "75675f")
        a.rect(x, y + 3, w, 1, "332b2e")
    return a.im


def floor_plate():
    """Steel tread plate, worn shiny in the middle."""
    a = Art(40, 40, "6d7275", 33)
    a.noise(0.05, 0.6)
    for y in range(2, 40, 5):
        for x in range(2 + (y // 5 % 2) * 4, 40, 8):
            for i in range(3):
                dx = i if y // 5 % 2 else 2 - i
                a.im.putpixel(((x + dx) % 40, (y + i) % 40), (*rgb("959b9c"), 255))
    a.rect(0, 0, 40, 1, "3b4043")
    a.rect(0, 0, 1, 40, "3b4043")
    return a.im


SURFACES = {
    "bunker_wall": bunker_wall, "rock": rock, "floor_plate": floor_plate,
    "planks": lambda: planks("7a5236", 1),
    "planks_dark": lambda: planks("4a3226", 2, rows=10, vertical=True),
    "tatami": tatami, "wall_tiles": wall_tiles, "rug": rug,
    "quilt": quilt, "leather": leather, "steel": steel,
}


# ---------------------------------------------------------------- fitted cards

def noren():
    a = Art(80, 32, None, 11)
    a.rect(0, 0, 80, 2, "3a2a20")
    for i in range(4):
        x = i * 20
        a.rect(x + 1, 2, 18, 27 + i % 2, "27406e")
        a.rect(x + 1, 2, 2, 27, "36558c")
        a.rect(x + 15, 2, 3, 27, "1b2d50")
        a.oval(x + 5, 9, 11, 11, "e8dcc0")
        a.oval(x + 7, 11, 7, 7, "27406e")
        a.line([(x + 7, 15), (x + 13, 15)], "e8dcc0")
    return a.im


def menu_board():
    a = Art(80, 24, None, 12)
    for i in range(9):
        x = 1 + i * 9
        a.rect(x, 0, 7, 23 - (i * 5) % 4, "e2cfa0", 0.9 + 0.03 * (i % 3))
        a.rect(x, 0, 7, 1, "b0403a")
        glyphs(a, x + 1, 3, 2, "4a2a22")
    return a.im


def shelf_goods(seed, colours, rows=3, w=60, h=52):
    a = Art(w, h, "2a1d18", seed)
    row_h = h // rows
    for r in range(rows):
        base = (r + 1) * row_h - 3
        x = 2
        while x < w - 5:
            bw, bh = a.r.randrange(3, 7), a.r.randrange(6, row_h - 4)
            c = a.r.choice(colours)
            if x + bw > w - 2:
                break
            a.rect(x, base - bh, bw, bh, c)
            a.rect(x, base - bh, 1, bh, c, 1.35)
            if bw > 3 and a.r.random() < 0.6:
                a.rect(x + 1, base - bh // 2 - 1, bw - 2, 2, "e8dcc0")
            x += bw + a.r.choice((0, 1, 1, 2))
        a.rect(0, base, w, 3, "7a5236")
        a.rect(0, base, w, 1, "a0714c")
    return a.im


def mission_wall():
    a = Art(112, 72, "7a5a3c", 13)
    a.noise(0.09, 0.6)
    a.rect(14, 8, 62, 46, "1c2a38")  # the city map
    for i in range(6):
        a.line([(14, 12 + i * 8), (75, 9 + i * 8)], "2f5568")
        a.line([(20 + i * 10, 8), (17 + i * 11, 53)], "2f5568")
    a.line([(16, 40), (34, 34), (50, 38), (74, 22)], "4aa3b8", 2)
    for x, y, c in ((26, 34, "ff7a2e"), (44, 22, "e84040"), (60, 30, "e84040"), (66, 14, "e84040"), (36, 46, "e84040")):
        a.rect(x, y, 3, 3, c)
    for x, y, w, h in ((82, 6, 13, 16), (97, 10, 12, 11), (84, 27, 15, 12), (80, 45, 12, 16), (95, 42, 14, 14), (3, 10, 9, 13), (3, 30, 8, 10), (18, 57, 16, 11), (44, 58, 20, 10)):
        a.rect(x, y, w, h, a.r.choice(("e2d6b4", "cfc7b0", "d8c48c")))
        a.rect(x + 2, y + 2, w - 4, max(3, h // 2 - 1), "4a5560")
        a.line([(x + 2, y + h - 3), (x + w - 4, y + h - 3)], "6a5a4a")
        a.rect(x + w // 2, y, 1, 1, "d03030")
    for p in (((27, 35), (88, 7)), ((45, 23), (90, 28)), ((61, 31), (101, 43)), ((37, 47), (26, 58)), ((27, 35), (7, 11))):
        a.line(list(p), "b8322e")
    a.d.rectangle([0, 0, 111, 71], outline=(*rgb("4a3020"), 255), width=2)
    return a.im


def screen_map():
    a = Art(56, 36, "0a1418", 14)
    for i in range(0, 56, 7):
        a.line([(i, 0), (i, 35)], "123038")
    for i in range(0, 36, 6):
        a.line([(0, i), (55, i)], "123038")
    x = 3
    while x < 52:
        w, h = a.r.randrange(3, 7), a.r.randrange(5, 22)
        a.frame(x, 33 - h, w, h, "ffa640")
        x += w + 1
    a.line([(28, 33), (30, 3), (32, 33)], "ffd890")
    return a.im


def screen_comms():
    """Lantern's calls: the network's lantern mark on static. No face."""
    a = Art(56, 36, "0d1a1c", 15)
    for y in range(0, 36, 2):
        a.rect(0, y, 56, 1, "143034")
    for x, w, y in ((21, 14, 8), (19, 18, 10), (18, 20, 12)):
        a.rect(x, y, w, 2, "ffb050")
    a.rect(18, 14, 20, 12, "ff8a2e")
    a.rect(21, 15, 14, 10, "ffd890")
    a.rect(25, 17, 6, 8, "fff4d0")
    for x in (22, 28, 33):
        a.rect(x, 14, 1, 12, "a04a18")
    a.rect(20, 26, 16, 2, "ffb050")
    a.rect(26, 4, 4, 4, "ffb050")
    for i in range(12):
        h = a.r.randrange(1, 5)
        a.rect(4 + i * 4, 33 - h, 2, h, "4ad0c0")
    return a.im


def screen_text():
    a = Art(56, 36, "06140c", 16)
    for y in range(3, 33, 4):
        x = 3
        while x < 50 and a.r.random() < 0.88:
            w = a.r.randrange(2, 9)
            a.rect(x, y, min(w, 52 - x), 2, a.r.choice(("3fd070", "2a9850", "8fffb0")))
            x += w + 2
    return a.im


def screen_static():
    a = Art(56, 36, "384048", 17)
    a.noise(0.75)
    a.rect(0, 22, 56, 3, "a8b4c0")
    return a.im


def poster_fight():
    a = Art(28, 40, "b03a2c", 18)
    a.d.polygon([(0, 26), (27, 12), (27, 28), (0, 40)], fill=(*rgb("e0a040"), 255))
    a.oval(10, 6, 9, 9, "2a1a20")
    a.d.polygon([(6, 16), (22, 15), (24, 33), (5, 34)], fill=(*rgb("2a1a20"), 255))
    a.line([(20, 18), (27, 9)], "2a1a20", 3)
    glyphs(a, 2, 3, 3, "f0e0c0")
    a.rect(0, 35, 28, 5, "2a1a20")
    glyphs(a, 3, 35, 3, "f0e0c0", 4, 8, False)
    return a.im


def poster_band():
    a = Art(28, 40, "241a44", 19)
    for i in range(5):
        a.oval(2 + i * 2, 5 + i * 2, 24 - i * 4, 24 - i * 4, ("e0508a", "f08a5a", "f0c060", "e0508a", "241a44")[i])
    for x in range(1, 28, 3):
        h = a.r.randrange(2, 9)
        a.rect(x, 33 - h, 2, h, "40c8d8")
    glyphs(a, 3, 34, 4, "f0e0c0", 5, 6, False)
    return a.im


def scroll():
    a = Art(18, 52, "d8c9a0", 20)
    a.rect(0, 0, 18, 2, "4a2a1c")
    a.rect(0, 50, 18, 2, "4a2a1c")
    a.rect(2, 4, 14, 44, "efe6cc")
    a.line([(5, 10), (13, 9)], "1c1620", 2)
    a.line([(9, 6), (8, 20)], "1c1620", 2)
    a.line([(8, 14), (4, 21)], "1c1620", 2)
    a.line([(9, 14), (14, 21)], "1c1620", 2)
    a.line([(4, 27), (14, 26)], "1c1620", 2)
    a.line([(9, 24), (9, 40)], "1c1620", 2)
    a.line([(5, 33), (13, 32)], "1c1620", 2)
    a.rect(11, 42, 4, 4, "b8322e")
    return a.im


def jukebox_face():
    a = Art(36, 56, "3a1c28", 21)
    for i, c in enumerate(("ff8a2e", "ffd060", "e0508a", "40c8d8")):
        a.d.arc([1 + i * 3, 1 + i * 3, 34 - i * 3, 40 - i * 3], 180, 360, fill=(*rgb(c), 255), width=2)
        a.rect(1 + i * 3, 20, 2, 32, c)
        a.rect(33 - i * 3, 20, 2, 32, c)
    a.rect(13, 14, 10, 12, "f0dca0")
    for y in range(15, 26, 3):
        a.line([(14, y), (21, y)], "7a3a30")
    for i in range(4):
        a.rect(13 + i * 3, 29, 2, 2, ("e84040", "f0c060", "40c8d8", "f0f0f0")[i])
    for y in range(34, 53, 3):
        a.rect(13, y, 10, 1, "a08a60")
    return a.im


def vending_face():
    a = Art(40, 72, "2a5a78", 22)
    a.rect(0, 0, 40, 2, "5a9ab8")
    a.rect(3, 4, 27, 42, "d8f0f0")
    for r in range(3):
        for c in range(5):
            x, y = 5 + c * 5, 7 + r * 13
            col = a.r.choice(("d03a3a", "e0a030", "3a8a50", "4060b0", "e8e0d0", "803a80"))
            a.rect(x, y, 3, 8, col)
            a.rect(x, y, 1, 8, col, 1.4)
            a.rect(x, y + 9, 3, 1, "f0b040" if a.r.random() < 0.7 else "d03030")
    a.rect(32, 10, 6, 8, "142028")
    a.rect(33, 12, 4, 2, "60ff90")
    a.rect(34, 22, 2, 5, "101418")
    a.rect(4, 54, 26, 11, "101820")
    a.rect(4, 54, 26, 2, "4a6a78")
    glyphs(a, 6, 47, 4, "f0f0e0", 5, 6, False)
    return a.im


def server_face():
    a = Art(32, 72, "1c222c", 23)
    for y in range(3, 68, 8):
        a.rect(2, y, 28, 6, "2c3442")
        a.rect(2, y, 28, 1, "46526a")
        for x in range(4, 18, 2):
            a.rect(x, y + 2, 1, 3, "10141c")
        for x in range(20, 29, 2):
            a.rect(x, y + 3, 1, 1, a.r.choice(("ffa640", "ffa640", "40d8c0", "3a4456", "e84040")))
    return a.im


def shoji():
    a = Art(40, 80, "f0ddb0", 24)
    for x in (0, 13, 26, 38):
        a.rect(x, 0, 2, 80, "4a3020")
    for y in (0, 15, 30, 45, 60, 78):
        a.rect(0, y, 40, 2, "4a3020")
    a.rect(0, 62, 40, 16, "5c3c28")
    a.rect(2, 64, 36, 1, "7a5236")
    return a.im


def photo_wall():
    a = Art(48, 32, None, 25)
    for x, y, w, h, c in ((1, 3, 13, 10, "7a6a58"), (17, 0, 11, 14, "56687a"), (31, 4, 15, 11, "8a5a48"), (4, 17, 12, 13, "5a7060"), (20, 18, 16, 11, "6a5878")):
        a.rect(x, y, w, h, "e8dcc0")
        a.rect(x + 1, y + 1, w - 2, h - 3, c)
        for i in range(2):
            px = x + 3 + i * (w // 2 - 1)
            a.rect(px, y + 3, 2, 2, "e0b898")
            a.rect(px - 1, y + 5, 4, max(1, h - 8), "2a2430")
    return a.im


def rota_board():
    """Names and nights. Most of the names are struck out."""
    a = Art(45, 33, "3a4a42", 41)
    a.noise(0.06, 0.4)
    for x in (13, 21, 29, 37):
        a.line([(x, 3), (x, 30)], "5a6c62")
    for i in range(6):
        y = 4 + i * 4 + i // 2
        a.rect(2, y, 6 + a.r.randrange(5), 2, "d8dcc8")
        for k in range(4):
            if a.r.random() < 0.7:
                a.rect(15 + k * 8, y, 3, 2, a.r.choice(("d8dcc8", "e0b050", "8fc0b0")))
        if i not in (2,):
            a.line([(1, y + 1), (43, y)], "c04a3a")
    a.rect(0, 0, 45, 1, "7a5236")
    a.rect(0, 32, 45, 1, "7a5236")
    return a.im


def shower_curtain():
    a = Art(31, 62, "a8bcb6", 42)
    for x in range(0, 31, 5):
        a.rect(x, 0, 2, 62, "8ba29c")
        a.rect(x + 3, 0, 1, 62, "c4d4ce")
        a.rect(x + 1, 0, 2, 1, "d8b060")
    for y in range(8, 58, 10):
        for x in range(3 + (y // 10 % 2) * 5, 30, 10):
            a.rect(x, y, 3, 3, "d0705a")
            a.rect(x + 1, y + 1, 1, 1, "f0dca0")
    a.rect(0, 57, 31, 5, "7f8f86")
    return a.im


def bath_mural():
    """The painted mountain every old bathhouse has, with tiles missing."""
    a = Art(108, 45, "7fb4c8", 43)
    a.rect(0, 0, 108, 12, "9fc8d0")
    a.d.polygon([(18, 34), (46, 9), (58, 9), (90, 34)], fill=(*rgb("4a6a94"), 255))
    a.d.polygon([(39, 15), (46, 9), (58, 9), (66, 15), (60, 14), (56, 18), (50, 14), (45, 18)], fill=(*rgb("eef4f0"), 255))
    a.rect(0, 33, 108, 12, "2f7a8c")
    for i in range(16):
        a.rect(a.r.randrange(100), 34 + a.r.randrange(10), a.r.randrange(4, 10), 1, "8fd0d0")
    a.d.polygon([(0, 26), (12, 22), (24, 33), (0, 36)], fill=(*rgb("3a6a4a"), 255))
    a.oval(82, 4, 10, 10, "e8704a")
    for x in range(0, 108, 9):
        a.line([(x, 0), (x, 44)], "5f93a6")
    for y in range(0, 45, 9):
        a.line([(0, y), (107, y)], "5f93a6")
    for x, y in ((9, 0), (72, 27), (99, 36), (27, 36)):
        a.rect(x + 1, y + 1, 8, 8, "6a6862")
    return a.im


def runner_photos():
    a = Art(48, 30, "2e221e", 44)
    for i in range(12):
        x, y = 1 + (i % 6) * 8, 1 + (i // 6) * 15 + i % 2
        a.rect(x, y, 7, 11, "e2d6b4")
        a.rect(x + 1, y + 1, 5, 7, ("4a5a6a", "6a4a42", "4a6a54", "5c4a6a")[i % 4])
        a.rect(x + 2, y + 2, 3, 3, ("c89a78", "a87a5a", "e0b898")[i % 3])
        a.rect(x + 1, y + 5, 5, 3, "2a2630")
    return a.im


CARDS = {
    "rota_board": rota_board, "shower_curtain": shower_curtain, "bath_mural": bath_mural, "runner_photos": runner_photos,
    "noren": noren, "menu_board": menu_board, "mission_wall": mission_wall,
    "shelf_bottles": lambda: shelf_goods(31, ("3f7a4c", "8a5a2a", "a03a3a", "2f6a7a", "c9a640", "d8d0b8")),
    "shelf_books": lambda: shelf_goods(32, ("6a2a2a", "2a4a6a", "4a5a2a", "a08040", "4a3050", "c0b090")),
    "shelf_noodles": lambda: shelf_goods(33, ("d0502e", "e0b040", "e8dcc0", "c03a3a", "3a7a8a"), 4, 40, 84),
    "screen_map": screen_map, "screen_comms": screen_comms, "screen_text": screen_text,
    "screen_static": screen_static, "poster_fight": poster_fight, "poster_band": poster_band,
    "scroll": scroll, "jukebox_face": jukebox_face, "vending_face": vending_face,
    "server_face": server_face, "shoji": shoji, "photo_wall": photo_wall,
}


def main():
    os.makedirs(OUT, exist_ok=True)
    everything = {**SURFACES, **CARDS}
    # never draw over finished art, unless asked for by name
    missing = [n for n in everything if not os.path.exists(os.path.join(OUT, n + ".png"))]
    names = sys.argv[1:] or missing
    for name in names:
        im = everything[name]()
        if name in FITTED:
            im = im.resize(FITTED[name], Image.BOX)
            im.putalpha(im.getchannel("A").point(lambda v: 255 if v > 110 else 0))
        im.save(os.path.join(OUT, name + ".png"))
    print(f"hub textures: {len(names)} written to {OUT}")


if __name__ == "__main__":
    main()
