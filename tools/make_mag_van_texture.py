#!/usr/bin/env python3
"""Make the mag-van's pictures (the truck in the first boss fight).

    python3 tools/make_mag_van_texture.py        (needs Pillow, numpy and scipy)

With a painted sheet in art_source/tilesets/cinder_ward/mag_van_painted.png, that
is what the van wears. Without one, this script draws the van itself.

Writes assets/textures/cinder_ward/mag_van.png          the van, turret and barrel
       assets/textures/cinder_ward/mag_van_wreck.png    the same, burnt, for the wreck
       art_source/tilesets/cinder_ward/mag_van_template.png   the drawn van, large, on
                                                        magenta: attach it to the prompt
                                                        in docs/mag_van_art_prompt.md

The picture holds the van from the side, front, back and above, and the turret.
Where each view sits is VAN_VIEWS in tools/blender/build_cinder_ward.py. Change it
in both places, then rebuild the four pieces:
    python tools/blender/build_cinder_ward.py --kit mag_van mag_van_wreck mag_van_turret mag_van_barrel
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "art_source/tilesets/cinder_ward"
OUT = ROOT / "assets/textures/cinder_ward"
SIZE = (800, 450)
# name: left, top, pixels to a metre, metre at the left edge, metre at the top edge, width and height in metres
VIEWS = {
    "side": (16, 16, 80.0, -0.30, 2.25, 5.20, 2.25), "top": (16, 222, 80.0, -0.30, 1.10, 5.20, 2.20),
    "front": (450, 16, 80.0, -1.10, 2.25, 2.20, 2.25), "rear": (450, 222, 80.0, -1.10, 2.25, 2.20, 2.25),
    "turret_side": (640, 20, 140.0, -0.50, 0.55, 0.95, 0.55), "turret_front": (640, 118, 140.0, -0.36, 0.55, 0.72, 0.55),
    "turret_top": (640, 216, 140.0, -0.50, 0.36, 0.95, 0.72), "barrel": (640, 340, 140.0, -1.08, 0.09, 1.08, 0.18),
}
KEY = (255, 0, 255)
INK = (16, 15, 26)
# Five shades each, dark to light.
NAVY = ((38, 41, 62), (54, 59, 84), (72, 79, 108), (95, 104, 136), (136, 148, 178))
STEEL = ((32, 34, 46), (50, 54, 68), (74, 80, 96), (104, 112, 128), (150, 160, 174))
DARK = ((20, 20, 32), (28, 29, 44), (38, 40, 58), (52, 55, 76), (74, 79, 102))
RED = ((74, 18, 34), (112, 26, 42), (150, 38, 50), (186, 58, 62), (220, 98, 88))
GOLD = ((112, 74, 24), (164, 112, 30), (212, 154, 44), (236, 186, 74), (250, 218, 128))
GLASS = ((12, 16, 30), (18, 26, 46), (28, 44, 70), (52, 84, 116), (120, 172, 196))
RUST = ((58, 34, 34), (94, 52, 42), (132, 76, 50))


class View:
    """Draws on one view in metres. The pixels are chunky: two of the picture's to one of these."""

    def __init__(self, sheet, name, seed):
        self.left, self.top, self.scale, self.first, self.highest, self.w, self.h = VIEWS[name]
        self.sheet = sheet
        self.k = self.scale / 2
        self.size = (round(self.w * self.k), round(self.h * self.k))
        self.img = Image.new("RGB", self.size, KEY)
        self.rng = np.random.default_rng(seed)

    def at(self, p):
        return (round((p[0] - self.first) * self.k), round((self.highest - p[1]) * self.k))

    def mask(self, pts):
        m = Image.new("1", self.size)
        ImageDraw.Draw(m).polygon([self.at(p) for p in pts], fill=1)
        return np.array(m)

    def plate(self, pts, tones, light=2, ink=True, wear=0.5):
        """A piece of armour: lit from above, worn along its edges, inked round the outside."""
        m = self.mask(pts)
        if not m.any():
            return
        a = np.array(self.img)
        rows = np.where(m.any(1))[0]
        h, w = m.shape
        yy, xx = np.mgrid[0:h, 0:w]
        t = (yy - rows[0]) / max(rows[-1] - rows[0], 1)
        # Three broad bands of light, with a checked row where they meet.
        shade = light + 0.55 - 1.1 * t + 0.22 * (((xx + yy) % 2) - 0.5)
        blotch = ndimage.gaussian_filter(self.rng.normal(size=m.shape), (2.2, 3.5))
        shade += 0.55 * blotch / max(np.abs(blotch).max(), 1e-6)
        index = np.clip(np.round(shade), 0, 4).astype(int)
        inner = ndimage.binary_erosion(m, border_value=0)
        up = inner & ~np.roll(inner, 1, 0)
        down = inner & ~np.roll(inner, -1, 0)
        index[up] = np.clip(light + 2, 0, 4)
        index[down] = np.clip(light - 1, 0, 4)
        nicks = up & (self.rng.random(m.shape) < 0.16 * wear)
        index[nicks] = 0
        a[m] = np.array(tones)[index][m]
        if ink:
            a[m & ~inner] = INK
        self.img = Image.fromarray(a)

    def box(self, x0, x1, z0, z1, tones, light=2, ink=True, wear=0.5):
        self.plate([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], tones, light, ink, wear)

    def fill(self, x0, x1, z0, z1, col):
        (a, b), (c, d) = self.at((x0, z1)), self.at((x1, z0))
        ImageDraw.Draw(self.img).rectangle([a, b, max(a, c - 1), max(b, d - 1)], fill=col)

    def seam(self, points, tones=NAVY):
        """A groove between two panels: a dark line with light catching its lower lip."""
        d = ImageDraw.Draw(self.img)
        px = [self.at(p) for p in points]
        d.line([(x + 1, y + 1) for x, y in px], fill=tones[3])
        d.line(px, fill=INK)

    def bolts(self, points, tones=NAVY):
        for p in points:
            x, y = self.at(p)
            if 0 < x < self.size[0] - 1 and 0 < y < self.size[1] - 1:
                self.img.putpixel((x, y), tones[4])
                self.img.putpixel((x, y + 1), tones[0])

    def stripes(self, pts, width=0.13, lean=1.0):
        """Black and yellow warning paint inside a shape."""
        m = self.mask(pts)
        a = np.array(self.img)
        yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]]
        band = ((xx + lean * yy) // max(round(width * self.k), 2)) % 2 == 0
        rows = np.where(m.any(1))[0]
        low = yy > (rows[0] + rows[-1]) / 2
        a[m & band] = GOLD[2]
        a[m & band & low] = GOLD[1]
        a[m & ~band] = DARK[1]
        chips = m & (ndimage.gaussian_filter(self.rng.random(m.shape), 0.8) > 0.66)
        a[chips] = STEEL[2]
        a[m & ~ndimage.binary_erosion(m)] = INK
        self.img = Image.fromarray(a)

    def grime(self, amount, below=0.0):
        """Rain streaks under edges, rust, and road dirt towards the bottom."""
        a = np.array(self.img).astype(np.int16)
        solid = (a != KEY).any(-1)
        h, w = solid.shape
        for _ in range(int(amount * w)):
            x, y = int(self.rng.integers(1, w - 1)), int(self.rng.integers(1, h - 2))
            if not solid[y, x] or a[y, x].sum() < 130:
                continue
            col = np.array(RUST[self.rng.integers(0, 3)])
            for i in range(int(self.rng.integers(2, 9))):
                if y + i < h and solid[y + i, x]:
                    k = 0.6 * (1 - i / 9)
                    a[y + i, x] = a[y + i, x] * (1 - k) + col * k
        if below:
            dirt = np.clip((np.arange(h) / h - below) / (1 - below), 0, 1)[:, None] * (0.55 + 0.45 * self.rng.random((h, w)))
            dirt = np.round(dirt * 3) / 3 * 0.45
            a[solid] = (a * (1 - dirt[..., None]) + np.array((44, 36, 42)) * dirt[..., None])[solid]
        self.img = Image.fromarray(a.clip(0, 255).astype(np.uint8))

    def crest(self, x, z, r, col=RED):
        """The Archon mark: a split arrowhead over a bar."""
        for side in (-1, 1):
            for lift, tone in ((0.0, col[2]), (-0.45, col[3])):
                self.plate([(x + side * r * 0.10, z + r + lift * r), (x + side * r * 0.9, z - r * 0.35 + lift * r),
                            (x + side * r * 0.5, z - r * 0.35 + lift * r), (x + side * r * 0.10, z + r * 0.3 + lift * r)],
                           (tone,) * 5, ink=False)

    def done(self):
        size = (round(self.w * self.scale), round(self.h * self.scale))
        self.sheet.paste(self.img.resize(size, Image.NEAREST), (self.left, self.top))


def side(sheet):
    v = View(sheet, "side", 1)
    v.box(0.4, 4.3, 0.62, 0.8, DARK, 1)
    for x in (0.75, 3.75):  # grav pods, drawn down to the ground for the wreck
        v.plate([(x - 0.42, 0.0), (x + 0.42, 0.0), (x + 0.5, 0.78), (x - 0.5, 0.78)], STEEL, 2)
        v.box(x - 0.5, x + 0.5, 0.60, 0.80, DARK, 2)
        for dx in (-0.2, 0.0, 0.2):
            v.box(x + dx - 0.05, x + dx + 0.05, 0.42, 0.66, DARK, 1)
        v.fill(x - 0.36, x + 0.36, 0.33, 0.36, (40, 120, 140))
        v.stripes([(x - 0.40, 0.20), (x + 0.40, 0.20), (x + 0.42, 0.30), (x - 0.42, 0.30)], 0.12)
    v.box(4.45, 4.78, 0.88, 1.36, STEEL, 2)  # thruster
    for x in (4.55, 4.66):
        v.fill(x, x + 0.03, 0.92, 1.32, INK)
    v.plate([(3.5, 1.74), (4.45, 1.74), (4.56, 2.18), (4.05, 2.13)], NAVY, 1)  # tail fin
    v.plate([(4.02, 2.0), (4.5, 2.03), (4.55, 2.17), (4.08, 2.12)], RED, 2)
    v.box(1.05, 1.68, 1.74, 2.25, STEEL, 2)  # projector
    v.box(0.92, 1.80, 1.74, 1.88, DARK, 2)
    for x in (1.18, 1.36, 1.54):
        v.fill(x - 0.03, x + 0.03, 1.93, 2.18, DARK[0])
        v.fill(x - 0.03, x, 1.93, 2.18, (120, 66, 190))
    # Cargo hull: three armour panels between the ribs.
    v.box(1.6, 4.5, 0.72, 1.76, NAVY, 2)
    for x0, x1 in ((1.62, 1.96), (2.10, 3.05), (3.20, 4.15), (4.29, 4.49)):
        v.box(x0, x1, 1.33, 1.72, NAVY, 2)
        v.box(x0, x1, 0.96, 1.22, NAVY, 2)
        v.bolts([(x, z) for x in (x0 + 0.07, x1 - 0.08) for z in (1.66, 1.42, 1.15, 1.03)])
    v.fill(1.62, 4.48, 1.20, 1.32, DARK[0])  # the channel the violet light sits in
    v.crest(2.56, 1.49, 0.15)
    for x in (2.2, 2.78):  # unit stripes beside the mark
        v.fill(x, x + 0.14, 1.50, 1.54, RED[3])
        v.fill(x, x + 0.14, 1.43, 1.46, RED[2])
    v.box(2.22, 2.62, 1.0, 1.19, STEEL, 2)  # tool hatch with a handle
    v.fill(2.36, 2.48, 1.10, 1.13, INK)
    v.stripes([(2.70, 1.01), (2.98, 1.01), (2.98, 1.08), (2.70, 1.08)], 0.09)
    v.box(3.32, 3.96, 1.27 + 0.07, 1.62, DARK, 2)  # cooling vents
    for z in (1.38, 1.44, 1.50, 1.56):
        v.fill(3.38, 3.90, z, z + 0.026, INK)
        v.fill(3.38, 3.90, z - 0.026, z, DARK[4])
    v.box(3.3, 4.05, 1.0, 1.19, NAVY, 3)
    for x in (1.95, 3.05, 4.15):  # ribs
        v.box(x, x + 0.14, 1.05, 1.80, STEEL, 2)
        v.bolts([(x + 0.06, z) for z in (1.70, 1.54, 1.38, 1.12)], STEEL)
    # Cab
    v.plate([(0.05, 0.72), (1.6, 0.72), (1.6, 1.24), (-0.05, 1.24)], NAVY, 2)
    v.plate([(0.02, 1.22), (1.6, 1.22), (1.6, 1.76), (0.74, 1.76)], NAVY, 3)
    v.plate([(0.10, 1.31), (1.32, 1.31), (1.32, 1.65), (0.70, 1.65)], GLASS, 1)
    d = ImageDraw.Draw(v.img)
    for x in (0.62, 0.70, 0.98):  # reflections across the glass
        d.line([v.at((x, 1.35)), v.at((x + 0.26, 1.61))], fill=GLASS[3 if x < 0.9 else 2])
    v.box(1.0, 1.05, 1.31, 1.65, NAVY, 2)
    v.fill(0.28, 1.32, 1.26, 1.33, DARK[0])
    v.seam([(1.42, 1.72), (1.42, 0.98)])  # door
    v.seam([(0.46, 1.22), (0.46, 0.98)])
    v.box(1.16, 1.32, 1.08, 1.13, STEEL, 3)
    v.fill(0.56, 1.06, 1.10, 1.16, RED[2])
    v.fill(0.56, 1.06, 1.06, 1.08, RED[1])
    v.bolts([(1.50, z) for z in (1.66, 1.45, 1.15, 1.03)] + [(0.2, 1.1), (0.34, 1.1)])
    # Skirt over the pods
    v.box(0.25, 4.46, 0.70, 0.99, DARK, 3)
    for x in np.arange(0.95, 4.3, 0.7):
        v.seam([(x, 0.96), (x, 0.73)], DARK)
        v.bolts([(x - 0.08, 0.93), (x + 0.10, 0.93)], STEEL)
    v.stripes([(3.92, 0.74), (4.42, 0.74), (4.42, 0.94), (3.92, 0.94)])
    v.plate([(0.05, 0.60), (0.32, 0.60), (0.12, 1.06), (-0.22, 1.06)], STEEL, 2)
    v.stripes([(0.04, 0.61), (0.30, 0.61), (0.11, 1.04), (-0.20, 1.04)], 0.11)
    v.grime(0.5, 0.45)
    v.done()


def top(sheet):
    v = View(sheet, "top", 2)
    v.box(-0.2, 0.3, -1.0, 1.0, STEEL, 2)
    v.stripes([(-0.18, -1.0), (0.12, -1.0), (0.12, 1.0), (-0.18, 1.0)])
    v.box(0.1, 4.5, -1.06, 1.06, DARK, 2)
    v.plate([(0.72, -0.86), (1.62, -0.89), (1.62, 0.89), (0.72, 0.86)], NAVY, 3)
    v.box(1.6, 4.46, -0.9, 0.9, NAVY, 2)
    for x0, x1 in ((2.10, 3.05), (3.20, 4.15)):
        for y0, y1 in ((-0.84, -0.04), (0.04, 0.84)):
            v.box(x0, x1, y0, y1, NAVY, 3)
            v.bolts([(x, y) for x in (x0 + 0.07, x1 - 0.08) for y in (y0 + 0.08, y1 - 0.07)])
    v.box(2.3, 2.85, -0.7, -0.2, STEEL, 2)  # roof hatch
    v.fill(2.5, 2.65, -0.47, -0.43, INK)
    v.stripes([(3.25, 0.62), (4.1, 0.62), (4.1, 0.78), (3.25, 0.78)])
    for x in (1.95, 3.05, 4.15):
        v.box(x, x + 0.14, -1.0, 1.0, STEEL, 2)
        v.bolts([(x + 0.06, y) for y in (-0.8, -0.4, 0.0, 0.4, 0.8)], STEEL)
    v.fill(0.95, 1.35, -0.55, 0.55, DARK[1])
    v.box(4.45, 4.8, -0.80, -0.30, STEEL, 2)
    v.box(4.45, 4.8, 0.30, 0.80, STEEL, 2)
    v.grime(0.5)
    v.done()


def front(sheet):
    v = View(sheet, "front", 3)
    for y in (-0.75, 0.75):
        v.plate([(y - 0.3, 0.0), (y + 0.3, 0.0), (y + 0.33, 0.8), (y - 0.33, 0.8)], STEEL, 2)
        v.box(y - 0.33, y + 0.33, 0.6, 0.8, DARK, 2)
    v.box(-1.06, 1.06, 0.7, 1.76, DARK, 2)
    v.box(-0.98, 0.98, 0.72, 1.25, NAVY, 2)
    v.plate([(-0.97, 1.22), (0.97, 1.22), (0.87, 1.76), (-0.87, 1.76)], NAVY, 3)
    v.plate([(-0.86, 1.30), (0.86, 1.30), (0.78, 1.68), (-0.78, 1.68)], GLASS, 1)  # windscreen, armoured, split in two
    d = ImageDraw.Draw(v.img)
    for y in (-0.55, -0.45, 0.3):
        d.line([v.at((y, 1.34)), v.at((y + 0.3, 1.64))], fill=GLASS[3])
    v.box(-0.05, 0.05, 1.28, 1.70, NAVY, 2)
    for y in (-0.65, 0.65):
        v.box(y - 0.26, y + 0.26, 1.05, 1.27, STEEL, 1)
    v.box(-0.32, 0.32, 1.06, 1.26, DARK, 2)
    v.crest(0.0, 1.16, 0.09)
    v.box(-1.02, 1.02, 0.58, 1.06, STEEL, 2)
    v.stripes([(-1.0, 0.60), (1.0, 0.60), (1.0, 1.04), (-1.0, 1.04)], 0.17)
    v.box(-0.30, 0.90, 1.76, 2.24, STEEL, 2)
    v.grime(0.4, 0.5)
    v.done()


def rear(sheet):
    v = View(sheet, "rear", 4)
    for y in (-0.75, 0.75):
        v.plate([(y - 0.3, 0.0), (y + 0.3, 0.0), (y + 0.33, 0.8), (y - 0.33, 0.8)], STEEL, 2)
    v.box(-1.08, 1.08, 0.7, 1.78, DARK, 2)
    v.plate([(-1.0, 0.72), (1.0, 0.72), (0.88, 1.76), (-0.88, 1.76)], NAVY, 2)
    for y0, y1 in ((-0.80, -0.03), (0.03, 0.80)):  # doors
        v.box(y0, y1, 0.80, 1.70, NAVY, 3)
        v.bolts([(y, z) for y in (y0 + 0.08, y1 - 0.08) for z in (1.62, 1.44)])
        v.box((y0 + y1) / 2 - 0.2, (y0 + y1) / 2 + 0.2, 1.46, 1.60, GLASS, 1)
    v.box(-0.12, 0.12, 1.36, 1.44, STEEL, 3)
    for y in (-0.55, 0.55):
        v.box(y - 0.27, y + 0.27, 0.86, 1.38, STEEL, 2)
        v.box(y - 0.18, y + 0.18, 0.95, 1.29, DARK, 0)
    v.stripes([(-0.98, 0.72), (0.98, 0.72), (0.98, 0.83), (-0.98, 0.83)])
    for y in (-0.93, 0.89):
        v.box(y - 0.03, y + 0.07, 1.74, 2.18, RED, 2)
    v.grime(0.4, 0.5)
    v.done()


def turret(sheet):
    v = View(sheet, "turret_side", 5)
    v.box(-0.50, -0.42, 0.10, 0.40, DARK, 3)
    v.box(-0.45, 0.45, 0.0, 0.45, STEEL, 3)
    v.plate([(-0.45, 0.0), (-0.45, 0.45), (-0.22, 0.45), (-0.36, 0.0)], NAVY, 3)
    v.fill(-0.12, 0.32, 0.15, 0.29, DARK[0])
    v.stripes([(-0.32, 0.02), (0.42, 0.02), (0.42, 0.09), (-0.32, 0.09)], 0.08)
    v.box(0.2, 0.45, 0.44, 0.55, DARK, 3)
    v.bolts([(-0.14, 0.38), (0.0, 0.38), (0.14, 0.38), (0.38, 0.38), (0.38, 0.2)], STEEL)
    v.grime(0.12)
    v.done()
    v = View(sheet, "turret_front", 6)
    v.box(-0.35, 0.35, 0.0, 0.45, STEEL, 3)
    v.box(-0.3, 0.3, 0.44, 0.55, DARK, 3)
    v.box(-0.2, 0.2, 0.12, 0.38, DARK, 3)
    v.fill(-0.07, 0.07, 0.18, 0.32, INK)
    v.bolts([(y, z) for y in (-0.28, 0.27) for z in (0.38, 0.08)], STEEL)
    v.done()
    v = View(sheet, "turret_top", 7)
    v.box(-0.5, -0.4, -0.2, 0.2, DARK, 3)
    v.box(-0.45, 0.45, -0.35, 0.35, STEEL, 3)
    v.box(-0.36, 0.12, -0.27, 0.27, NAVY, 3)
    v.box(0.2, 0.45, -0.3, 0.3, DARK, 3)
    v.crest(-0.12, -0.02, 0.14)
    v.grime(0.12)
    v.done()
    v = View(sheet, "barrel", 8)
    v.box(-1.08, 0.0, -0.09, 0.09, STEEL, 2)
    v.box(-1.08, -0.94, -0.09, 0.09, DARK, 3)
    v.fill(-1.04, -1.0, -0.05, 0.05, INK)
    for x in (-0.80, -0.66, -0.52):
        v.fill(x, x + 0.06, -0.03, 0.03, INK)
    v.box(-0.32, 0.0, -0.09, 0.09, NAVY, 3)
    v.done()


def cleared(sheet):
    """Fills the magenta with the nearest paint, so that no edge of the model shows it."""
    a = np.asarray(sheet.convert("RGB"))
    r, g, b = (a[..., i].astype(int) for i in range(3))
    gap = (np.minimum(r, b) - g > 60) & (np.abs(r - b) < 90)
    gap = ndimage.binary_dilation(gap)  # and the rim that mixed with it
    near = ndimage.distance_transform_edt(gap, return_distances=False, return_indices=True)
    return Image.fromarray(a[near[0], near[1]])


def fitted(painted, template):
    """A painted sheet cut to the views of the template, each put back exactly where it
    belongs: a picture generator moves and stretches things a little."""
    k = painted.width / SIZE[0], painted.height / SIZE[1]
    out = Image.new("RGB", SIZE, KEY)

    def bounds(img, name, kx, ky, room):
        left, top_, scale, _, _, w, h = VIEWS[name]
        box = [(left - room) * kx, (top_ - room) * ky, (left + w * scale + room) * kx, (top_ + h * scale + room) * ky]
        box = [max(0, round(box[0])), max(0, round(box[1])), min(img.width, round(box[2])), min(img.height, round(box[3]))]
        a = np.asarray(img.convert("RGB").crop(box)).astype(int)
        solid = ~((np.minimum(a[..., 0], a[..., 2]) - a[..., 1] > 60) & (np.abs(a[..., 0] - a[..., 2]) < 90))
        solid = ndimage.binary_opening(solid, iterations=max(1, round(kx)))
        ys, xs = np.where(solid)
        return box[0] + xs.min(), box[1] + ys.min(), box[0] + xs.max() + 1, box[1] + ys.max() + 1

    for name in VIEWS:
        there = bounds(template, name, 1, 1, 0)
        here = bounds(painted, name, *k, 6)
        size = (there[2] - there[0], there[3] - there[1])
        out.paste(painted.convert("RGB").crop(here).resize(size, Image.BOX), there[:2])
    return out


def wrecked(img):
    """The same van after the crash: soot, scorched paint, bare metal."""
    a = np.asarray(img).astype(np.float32)
    rng = np.random.default_rng(12)
    h, w = a.shape[0] // 2, a.shape[1] // 2
    soot = ndimage.gaussian_filter(rng.normal(size=(h, w)), 7) + 0.5 * ndimage.gaussian_filter(rng.normal(size=(h, w)), 2.5)
    soot = (soot - soot.min()) / np.ptp(soot)
    soot = np.round(np.clip((soot - 0.35) * 2.4, 0, 1) * 4) / 4
    bare = (ndimage.gaussian_filter(rng.random((h, w)), 1.0) > 0.63) & (soot < 0.6)
    soot, bare = (np.kron(m, np.ones((2, 2)))[..., None] for m in (soot, bare))
    grey = a.mean(-1, keepdims=True)
    a = (a * 0.6 + grey * 0.4) * 0.8
    a = a * (1 - bare) + np.array(RUST[1]) * bare
    a = a * (1 - 0.8 * soot) + np.array((16, 13, 18)) * 0.8 * soot
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def main():
    sheet = Image.new("RGB", SIZE, KEY)
    for draw in (side, top, front, rear, turret):
        draw(sheet)
    sheet.resize((2560, 1440), Image.NEAREST).save(ART / "mag_van_template.png")
    painted = ART / "mag_van_painted.png"
    if painted.exists():
        sheet = fitted(Image.open(painted), sheet)
    van = cleared(sheet)
    van.save(OUT / "mag_van.png")
    wrecked(van).save(OUT / "mag_van_wreck.png")
    print("mag-van:", "from the painting" if painted.exists() else "drawn by this script")


if __name__ == "__main__":
    main()
