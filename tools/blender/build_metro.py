#!/usr/bin/env python3
"""Build the flooded metro's 3D set from levels/flooded_metro/layout.json.

    blender --background --python tools/blender/build_metro.py

Writes assets/3d/metro/metro_set.glb and an editable
art_source/blender/metro_set.blend. The drawing helpers are shared with
build_ward7.py and build_dock19.py (place, row, edge and sign keep every picture
at one scale). The metro pieces below (back_wall, water, car, racks, shrine...)
are used by the four side areas too. Textures come from assets/textures/metro/
first, then Dock 19's, Ward-7's and Cinder's.

What makes it the metro: tile and cream paint near the top, black water below,
and violet the closer you get to the shrine. Nothing here has a sky.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_dock19 as dock  # noqa: E402
from build_dock19 import bar, cw  # noqa: E402
from build_cinder_ward import C, X, Z, hexcol  # noqa: E402
from build_ward7 import BRIGHT, COLD, COOL, DIM, GRATE, STEEL, WARM, catwalk, door_x, edge, place, row, sign, tall  # noqa: E402

ROOT = cw.ROOT
OUT_DIR = os.path.join(ROOT, "assets", "3d", "metro")
VIOLET, CYAN, LAMP, GREEN, BLUE = "a878ff", "6fd8ff", "ffd6a0", "8af0c0", "7aa8ff"
GLOW = "d088f0"  # the shrine hall's violet: redder, because the blue air cools it
WATER = Z(262)  # how high the water stands on the Drowned Platform, in metres
FRONT = -0.6
LIT_WINDOWS = ((0, 18.5), (40.5, 51.5), (58.5, 69.5), (91.5, 110))  # the glass in car_side, in its pixels from the left
PALE = (0.40, 0.42, 0.44)  # tile: a step down, so lamps do not bleach it
CREAM = (0.42, 0.40, 0.38)
WOOD = (0.46, 0.36, 0.28)

with open(os.path.join(ROOT, "assets", "textures", "metro", "pieces.json")) as _f:
    cw._PIECES.update(json.load(_f))


# ---------------------------------------------------------------- metro pieces

def back_wall(b, x0, x1, z0, z1, y, tex="tex_station_tile", tint=PALE, pillars=0.0, lamp=LAMP):
    """The far wall of a room, with pillars and wall lamps so it is never one flat sheet."""
    b.box(x0, x1, y, y + 0.4, z0, z1, tint, tex)
    if not pillars:
        return
    x = x0 + pillars / 2
    i = 0
    while x < x1:
        b.box(x - 0.45, x + 0.45, y - 0.7, y, z0, z1, tint, tex)
        b.box(x - 0.55, x + 0.55, y - 0.8, y, z0, z0 + 0.35, STEEL, "tex_concrete")
        b.box(x - 0.55, x + 0.55, y - 0.8, y, z1 - 0.5, z1, STEEL, "tex_concrete")
        zl = z0 + 2.9
        cw.paper_lantern(b, x, y - 0.82, zl + 0.42, hexcol(lamp), 0.13, 0.42)
        b.lamp(x, y - 2.0, zl, lamp, 8.0, 1.7 if i % 4 != 2 else 0.6)
        x += pillars
        i += 1


def strip_lights(b, x0, x1, z, y, step=4.4, col=COLD, e=0.7, dead=5):
    """Tubes hung from the ceiling. One in every few has given up."""
    x = x0 + step / 2
    i = 0
    while x < x1:
        off = i % dead == dead - 2
        place(b, "fluoro", x, z, y, mode="glow", col=(0.25, 0.28, 0.34) if off else (1, 1, 1))
        if not off:
            b.lamp(x, y - 1.2, z - 1.2, col, 8.0, e)
        x += step
        i += 1


def slab(b, x0, x1, z0, z1, back, tex="tex_platform_slab", face="tex_station_tile", tint=BRIGHT, line=True, lamp=CYAN):
    """A floor: top, a tiled face towards us, a yellow line at the edge."""
    b.box(x0, x1, FRONT, back, z1 - 0.1, z1, tint, tex)
    b.box(x0, x1, FRONT, 0.6, z0, z1 - 0.1, COOL, face)
    b.box(x0, x1, FRONT - 0.08, FRONT + 0.02, z1 - 0.26, z1, GRATE, "tex_plat_beam")
    if line:
        b.box(x0, x1, FRONT + 0.05, FRONT + 0.4, z1, z1 + 0.015, (0.62, 0.6, 0.55), "tex_tactile")
    x = x0 + 2.4
    while x < x1 - 0.8:  # lamps in the face, so the lower screen is never a black block
        cw.bulkhead_lamp(b, x, FRONT, z1 - 0.58, hexcol(lamp))
        b.lamp(x, FRONT - 1.3, z1 - 1.0, lamp, 5.0, 1.0)
        x += 6.0


def water(b, x0, x1, z, near=-7.0, far=9.0):
    x = x0
    while x < x1 - 0.01:
        w = min(12.0, x1 - x)
        b.box(x, x + w, near, far, z - 0.3, z, (0.5, 0.5, 0.56), "tex_black_water", grime=0.0)
        x += w


def glint(b, x, y, z, col, w=0.45, n=7):
    """A light lying on the water in broken strokes."""
    r = random.Random(int(x * 31 + y * 7))
    c = tuple(v * 0.5 for v in hexcol(col))
    for i in range(n):
        yy = y - 0.3 - i * 0.42
        ww = w * r.uniform(0.4, 1.4) * (1.0 - i * 0.07)
        ox = r.uniform(-0.25, 0.25)
        b.box(x + ox - ww, x + ox + ww, yy, yy + 0.09, z, z + 0.015, c, "neon")


def cables(b, x0, x1, z, y, col=(0.8, 0.8, 0.9)):
    """Loops of cable along a ceiling. z is where they hang from."""
    row(b, ("cables",), x0, x1, z - tall("cables", y), y, col=col)


def skin(b, piece, x0, x1, z, h, y, tilt=0.0, span=None, col=(1, 1, 1)):
    """A picture stretched to h metres high and repeated from x0 to x1, leaning
    with the car it's on. tilt is how far the car's right-hand end is lifted
    over span = (left, right)."""
    left, right = span or (x0, x1)
    w, tall_px = cw.piece_size(piece)
    step = w * h / tall_px
    bm = b._bm((x0 + x1) / 2, f"cut_{piece}")
    cl, uv = bm.loops.layers.color["Col"], bm.loops.layers.uv["UVMap"]
    lift = lambda x: z + tilt * (x - left) / (right - left)
    x = x0
    while x < x1 - 0.01:
        xe = min(x + step, x1)
        u = w * (xe - x) / step
        f = bm.faces.new([bm.verts.new(c) for c in ((x, y, lift(x)), (xe, y, lift(xe)), (xe, y, lift(xe) + h), (x, y, lift(x) + h))])
        for loop, st in zip(f.loops, ((0.0, tall_px), (u, tall_px), (u, 0.0), (0.0, 0.0))):
            loop[cl] = (*col, 1.0)
            loop[uv].uv = st
        x = xe


def car(b, x0, x1, z, y, tilt=0.0, tint=(0.8, 0.82, 0.88), lit=False):
    """A train car side on, standing on z. tilt lifts its right-hand end."""
    h, d = 2.9, 2.6
    pts = [(x0, y, z), (x1, y, z + tilt), (x1, y + d, z + tilt), (x0, y + d, z),
           (x0, y, z + h), (x1, y, z + h + tilt), (x1, y + d, z + h + tilt), (x0, y + d, z + h)]
    b.hull(pts, STEEL, "tex_metal")
    cab = x0 + cw.piece_size("car_front")[0] * h / cw.piece_size("car_front")[1]  # the driver's end, then doors and windows
    if cab < x1 - 1.0:
        skin(b, "car_front", x0, cab, z, h, y - 0.02, tilt, (x0, x1), tint)
        skin(b, "car_side", cab, x1, z, h, y - 0.02, tilt, (x0, x1), tint)
    else:
        skin(b, "car_side", x0, x1, z, h, y - 0.02, tilt, (x0, x1), tint)
    b.hull([(x0 + 0.1, y - 0.06, z + h - 0.05), (x1 - 0.1, y - 0.06, z + h - 0.05 + tilt), (x1 - 0.1, y + d, z + h - 0.05 + tilt), (x0 + 0.1, y + d, z + h - 0.05),
            (x0 + 0.3, y + 0.3, z + h + 0.3), (x1 - 0.3, y + 0.3, z + h + 0.3 + tilt), (x1 - 0.3, y + d, z + h + 0.3 + tilt), (x0 + 0.3, y + d, z + h + 0.3)], STEEL, "tex_metal")
    if lit:  # someone left the lights on: a glow in the big windows
        k = h / cw.piece_size("car_side")[1]
        x = cab
        while x < x1 - 4.0:
            zz = z + tilt * (x - x0) / (x1 - x0)
            for u0, u1 in LIT_WINDOWS:
                b.box(x + u0 * k, x + u1 * k, y - 0.05, y - 0.03, zz + 23.5 * k, zz + 43 * k, tuple(v * 0.5 for v in hexcol(LAMP)), "neon")
            x += cw.piece_size("car_side")[0] * k


def rack_row(b, x0, x1, z, y, tiers=2, violet=0.6, seed=3):
    """Server racks shoulder to shoulder, tiers high."""
    r = random.Random(seed)
    w = cw.piece_size("rack_cold")[0] * cw.TEXEL_M * cw.depth_scale(y)
    h = tall("rack_cold", y)
    for t in range(tiers):
        x = x0
        while x + w <= x1 + 0.01:
            if t == 0 or r.random() < 0.86:
                b.box(x + 0.04, x + w - 0.04, y + 0.02, y + 1.2, z + t * h, z + (t + 1) * h - 0.05, DIM, "tex_metal")
                place(b, "rack_violet" if r.random() < violet else "rack_cold", x + w / 2, z + t * h, y, mode="glow", col=(0.8, 0.8, 0.8))
            x += w + 0.06


def door(b, d, y, width, z=None, piece="door3d_ticket", light=LAMP):
    """A doorway at depth y, standing behind the hero who uses it."""
    dock.door(b, door_x(d, y, width), y, Z(d["y"]) if z is None else z, piece, light)


def wall(b, x0, x1, z0, z1, tex="tex_station_tile"):
    b.box(x0, x1, -0.55, 9.0, z0, z1, COOL, tex)


def ceiling(b, x0, x1, z0, z1, back, tex="tex_plate", ribs=4.0):
    b.box(x0, x1, FRONT, back, z0, z1, COOL, tex)
    x = x0 + 1.0
    while ribs and x < x1:
        b.box(x, x + 0.35, FRONT - 0.05, back, z0 - 0.4, z0, STEEL, "tex_plat_beam")
        x += ribs


def thin(b, x0, x1, z, legs=None, brace=2.2, lamp=COLD, e=0.6):
    """A steel deck you can jump up through."""
    catwalk(b, x0, x1, z)
    for x in (x0 + 0.3, x1 - 0.4):
        if legs is not None:
            b.box(x, x + 0.1, 0.9, 1.0, legs, z - 0.1, STEEL, "tex_metal")
        else:
            b.box(x, x + 0.1, 0.9, brace, z - 0.2, z - 0.1, C["steel_dk"])
    b.lamp((x0 + x1) / 2, -1.0, z + 1.3, lamp, 5.0, e)


def awning_roof(b, x0, x1, z, base, tint=WARM, light=LAMP, sign_piece=None):
    """A kiosk or stall you can stand on: a hut behind, posts, a lit counter."""
    b.box(x0 + 0.1, x1 - 0.1, 1.2, 3.2, base, z - 0.2, tint, "tex_plate")
    b.box(x0, x1, -0.5, 3.4, z - 0.2, z - 0.06, BRIGHT, "tex_plat_beam")
    b.box(x0 - 0.04, x1 + 0.04, -0.56, 3.4, z - 0.06, z, GRATE, "tex_plat_grate")
    for x in (x0 + 0.1, x1 - 0.2):
        b.box(x, x + 0.1, -0.3, -0.2, base, z - 0.2, C["steel_dk"], "tex_metal")
    b.box(x0 + 0.5, x1 - 0.5, 1.14, 1.2, base + 0.95, base + 1.85, tuple(c * 0.42 for c in hexcol(light)), "neon")
    x = x0 + 0.5
    while x < x1 - 0.5:  # shutter bars, so the light has something in front of it
        b.box(x, x + 0.07, 1.08, 1.14, base + 0.95, base + 1.85, C["steel_dk"])
        x += 0.55
    b.box(x0 + 0.5, x1 - 0.5, 1.06, 1.14, base + 1.36, base + 1.42, C["steel_dk"])
    b.box(x0 + 0.4, x1 - 0.4, 0.95, 1.2, base + 0.82, base + 0.95, WOOD, "tex_dark_boards")
    b.lamp((x0 + x1) / 2, -0.1, base + 1.5, light, 5.0, 1.2)
    if sign_piece:
        sign(b, sign_piece, (x0 + x1) / 2, z + 0.15, 1.6, light)


def crate(b, x0, x1, z0, z1):
    dock.crates(b, x0, x1, z0, z1)


def shrine(b, x, y, z):
    """The Loom shrine: a ring of dead machines with a spire of violet light on it."""
    for i, (w, h, d) in enumerate(((7.4, 0.7, 0.0), (5.8, 1.3, 0.6), (4.2, 1.9, 1.2))):
        b.box(x - w / 2, x + w / 2, y + d, y + 6.0, z + (0 if i == 0 else 0.7 + (i - 1) * 0.6), z + h, (0.34, 0.32, 0.44), "tex_nave_wall")
        b.box(x - w / 2 - 0.04, x + w / 2 + 0.04, y + d - 0.06, y + 6.0, z + h - 0.09, z + h, hexcol("4a3a70"), "tex_mirror")
    for ox in (-4.9, -3.9, 3.9, 4.9):
        b.box(x + ox - 0.5, x + ox + 0.5, y + 0.32, y + 1.4, z, z + 1.9, DIM, "tex_metal")
        place(b, "rack_violet", x + ox, z, y + 0.3, mode="glow", col=(0.9, 0.9, 0.9))
    for ox in (-2.6, 0.0, 2.6):
        place(b, "candles", x + ox, z + 0.7, y - 0.02, mode="glow")
    # The spire: nested shards, brightest in the middle.
    for r, h, k in ((1.7, 4.6, 0.3), (1.1, 5.8, 0.55), (0.5, 7.2, 1.0)):
        col = tuple(min(1.0, v * k + (0.35 if k == 1.0 else 0.0)) for v in hexcol("b080ff"))
        for a in range(6):
            t0, t1 = a * math.tau / 6, (a + 1) * math.tau / 6
            if k < 1.0 and a % 2:
                continue
            yy = y + 2.6
            p0, p1 = (x + r * math.cos(t0), yy + r * math.sin(t0)), (x + r * math.cos(t1), yy + r * math.sin(t1))
            b.hull([(p0[0], p0[1], z + 1.9), (p1[0], p1[1], z + 1.9), (p1[0] * 0.98 + x * 0.02, p1[1], z + 1.9), (p0[0] * 0.98 + x * 0.02, p0[1], z + 1.9),
                    (x + 0.03, yy, z + h), (x - 0.03, yy, z + h), (x - 0.03, yy + 0.03, z + h), (x + 0.03, yy + 0.03, z + h)], col, "neon")
    for i, (r, h) in enumerate(((2.6, 2.9), (2.0, 3.9), (1.4, 4.9))):  # rings round it
        for a in range(20):
            if (a + i * 3) % 7 == 0:
                continue
            t0, t1 = a * math.tau / 20, (a + 0.8) * math.tau / 20
            bar(b, x + r * math.cos(t0), z + h + 0.22 * math.sin(t0), x + r * math.cos(t1), z + h + 0.22 * math.sin(t1),
                y + 2.6 + r * 0.6 * math.sin(t0), 0.05, hexcol("d8b8ff"), "neon")
    b.lamp(x, y - 1.6, z + 3.4, GLOW, 14.0, 4.0)
    b.lamp(x, y + 0.5, z + 6.4, GLOW, 14.0, 3.0)
    for ox in (-5.5, 5.5):
        b.lamp(x + ox, y - 1.2, z + 1.6, VIOLET, 7.0, 1.2)


# ---------------------------------------------------------------- the stage's own blocks

def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        wall(b, x0, x1, z0, z1)
        b.lamp(x1 + 0.8 if x0 < 0 else x0 - 0.8, -1.8, 2.6, LAMP, 6.0, 0.9)
    elif k == "hall_floor":
        slab(b, x0, x1, z0, z1, 6.0)
    elif k == "platform":
        slab(b, x0, x1, z0, z1, 6.0)
    elif k == "back_floor":
        slab(b, x0, x1, z0, z1, 6.0, face="tex_nave_wall", lamp=VIOLET)
    elif k == "stair":
        nave = s["y"] > 130 or s["x"] > 8000
        b.box(x0, x1, FRONT, 6.0, z0, z1 - 0.1, COOL, "tex_nave_wall" if nave else "tex_station_tile")
        b.box(x0, x1, FRONT - 0.05, 6.0, z1 - 0.1, z1, BRIGHT, "tex_platform_slab")
        edge(b, "hazard_edge", x0, x1, z1 - 0.4, z1 - 0.1, FRONT - 0.07)
        b.lamp((x0 + x1) / 2, -2.0, z1 - 0.8, VIOLET if nave else CYAN, 5.0, 1.0)
    elif k == "ceiling":
        ceiling(b, x0, x1, z0, z1, 6.2)
    elif k == "tunnel_roof":
        ceiling(b, x0, x1, z0, z1, 6.2, "tex_tunnel_ring", 0)
    elif k == "nave_roof":
        ceiling(b, x0, x1, z0, z1, 9.4, "tex_nave_wall", 5.0)
    elif k == "crate":
        crate(b, x0, x1, z0, z1)
    elif k == "kiosk_roof":
        awning_roof(b, x0, x1, z1, 0.0, COOL, CYAN)
    elif k == "barrier":
        b.box(x0, x1, -0.5, 0.9, z0, z1 - 0.06, STEEL, "tex_metal")
        b.box(x0 - 0.03, x1 + 0.03, -0.54, 0.94, z1 - 0.06, z1, GRATE, "tex_plat_grate")
        for x in (x0 + 0.45, x1 - 0.45):
            place(b, "turnstile", x, z0, -0.54, col=(0.55, 0.57, 0.6))
        b.lamp((x0 + x1) / 2, -1.6, z1 + 0.4, COLD, 3.6, 0.25)
    elif k == "sign_beam":
        b.box(x0, x1, -0.5, 0.7, z1 - 0.4, z1 - 0.06, COOL, "tex_plate")
        b.box(x0 - 0.03, x1 + 0.03, -0.54, 0.74, z1 - 0.06, z1, GRATE, "tex_plat_grate")
        for x in (x0 + 0.3, x1 - 0.4):
            b.box(x, x + 0.08, 0.5, 0.58, z1, Z(-470), C["steel"])
        b.box(x0 + 0.2, x1 - 0.2, -0.54, -0.5, z1 - 0.34, z1 - 0.12, tuple(c * 0.7 for c in hexcol("ffe08a")), "neon")
        b.lamp((x0 + x1) / 2, -1.6, z1 + 0.6, LAMP, 5.0, 1.0)
    elif k == "car_top":
        # The hero runs on the roof; the car hangs below it in the water.
        b.box(x0, x1, FRONT, 2.2, z1 - 0.1, z1, GRATE, "tex_metal")
        edge(b, "car_side", x0, x1, max(z1 - 2.9, WATER - 0.4), z1 - 0.1, FRONT - 0.02, col=(0.75, 0.78, 0.85))
        b.box(x0, x1, FRONT + 0.02, 2.2, WATER - 0.6, z1 - 0.1, STEEL, "tex_metal")
        b.box(x0, x1, FRONT - 0.06, FRONT, z1 - 0.12, z1 - 0.02, hexcol("506078"), "tex_plat_beam")
        b.lamp((x0 + x1) / 2, -2.0, z1 - 0.6, CYAN, 6.0, 1.2)
        b.lamp((x0 + x1) / 2, 0.6, z1 + 1.8, BLUE, 6.0, 0.8)
    elif k == "catwalk":
        thin(b, x0, x1, z1)
        for x in (x0 + 0.2, x1 - 0.26):
            b.box(x, x + 0.06, 0.5, 0.56, z1, Z(-470), C["steel"])
    elif k == "tunnel_floor":
        b.box(x0, x1, FRONT, 6.0, z1 - 0.1, z1, BRIGHT, "tex_ballast")
        b.box(x0, x1, FRONT, 0.6, z0, z1 - 0.1, COOL, "tex_tunnel_ring")
        b.box(x0, x1, FRONT - 0.08, FRONT + 0.02, z1 - 0.26, z1, GRATE, "tex_plat_beam")
        for y in (1.6, 3.4):  # the rails
            b.box(x0, x1, y, y + 0.14, z1, z1 + 0.16, (0.6, 0.58, 0.64), "tex_metal")
        x = x0 + 0.5
        while x < x1:
            b.box(x, x + 0.3, 1.2, 3.9, z1, z1 + 0.06, WOOD, "tex_dark_boards")
            x += 1.1
        x = x0 + 2.4
        while x < x1:
            cw.bulkhead_lamp(b, x, FRONT, z1 - 0.58, hexcol(VIOLET))
            b.lamp(x, FRONT - 1.3, z1 - 1.0, VIOLET, 5.0, 1.0)
            x += 6.0
    elif k == "car_roof_walk":
        car(b, x0 - 0.3, x1 + 0.3, Z(80), 1.0, 0.0, lit=False)
        b.box(x0, x1, -0.5, 1.4, z1 - 0.12, z1 - 0.05, STEEL, "tex_plat_beam")
        b.box(x0 - 0.03, x1 + 0.03, -0.54, 1.4, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        for x in (x0 + 0.3, x1 - 0.4):
            b.box(x, x + 0.1, -0.35, -0.25, Z(80), z1 - 0.12, STEEL, "tex_metal")
        b.lamp((x0 + x1) / 2, -1.2, z1 + 1.3, CYAN, 6.0, 0.9)
    elif k == "nave_floor":
        b.box(x0, x1, FRONT, 0.7, z1 - 0.1, z1, BRIGHT, "tex_nave_floor")
        water(b, x0, x1, z1 - 0.02, 0.7, 9.4)
        b.box(x0, x1, FRONT, 0.6, z0, z1 - 0.1, COOL, "tex_nave_wall")
        b.box(x0, x1, FRONT - 0.08, FRONT + 0.02, z1 - 0.26, z1, GRATE, "tex_mirror")
        x = x0 + 2.4
        while x < x1:
            cw.bulkhead_lamp(b, x, FRONT, z1 - 0.58, hexcol(VIOLET))
            b.lamp(x, FRONT - 1.3, z1 - 1.0, VIOLET, 5.0, 1.0)
            x += 5.6
    elif k == "rack_top":
        b.box(x0, x1, -0.45, 1.1, Z(200), z1 - 0.06, DIM, "tex_metal")
        b.box(x0 - 0.03, x1 + 0.03, -0.5, 1.14, z1 - 0.06, z1, GRATE, "tex_plat_grate")
        h = tall("rack_cold", -0.47)
        w = cw.piece_size("rack_cold")[0] * cw.TEXEL_M * cw.depth_scale(-0.47)
        z = z1 - 0.06
        while z > Z(200) + 0.05:
            zb = max(z - h, Z(200))
            pw, ph = cw.piece_size("rack_cold")
            for x in (x0, (x0 + x1) / 2):
                ww = min(w, (x1 - x0) / 2)
                b.card(x, x + ww, zb, z, -0.47, "rack_violet" if n % 2 else "rack_cold", "glow", col=(0.85, 0.85, 0.85),
                       src=(0.0, 0.0, pw * ww / w, ph * (z - zb) / h))
            z = zb
        b.lamp((x0 + x1) / 2, -1.6, z1 - 0.5, VIOLET if n % 2 else CYAN, 5.0, 1.2)
    elif k == "loft":
        b.box(x0, x1, -0.5, 2.6, z1 - 0.3, z1 - 0.06, COOL, "tex_nave_wall")
        b.box(x0 - 0.03, x1 + 0.03, -0.54, 2.6, z1 - 0.06, z1, GRATE, "tex_plat_grate")
        row(b, ("catwalk_1",), x0, x1, z1 - 0.95, 2.5, col=(0.55, 0.52, 0.66))
        for x in (x0 + 0.4, x1 - 0.7):
            b.box(x, x + 0.3, 2.0, 2.4, Z(200) if s["x"] < 8000 else Z(-16), z1 - 0.3, COOL, "tex_nave_wall")
        b.lamp((x0 + x1) / 2, -0.8, z1 + 1.6, VIOLET, 6.5, 1.0)


# ---------------------------------------------------------------- dressing

def dress_hall(b, layout):
    top = Z(-470)
    back_wall(b, -1.0, 49.2, 0.0, top, 6.0, pillars=6.2)
    strip_lights(b, 0.0, 49.0, top - 1.4, 1.6)
    sign(b, "sign_line3", 9.2, 3.3, 5.0, CYAN)
    sign(b, "sign_way_out", 20.8, 4.2, 5.0, LAMP)  # clear of the rods that hold the two beams
    sign(b, "sign_line3", 46.6, 3.3, 5.0, CYAN)
    place(b, "station_clock", 14.6, 3.7, 4.0)
    b.lamp(14.6, 2.6, 4.4, LAMP, 5.0, 1.0)
    for x in (6.6, 8.2, 22.6):
        place(b, "ticket_machine", x, 0.0, 4.8, col=STEEL)
        b.lamp(x, 3.4, 1.2, CYAN, 3.2, 0.7)
    place(b, "line_map", 30.5, 1.5, 5.2, col=(0.7, 0.7, 0.7))
    for x in (24.6, 43.4):  # suitcases nobody came back for
        place(b, "cargo", x, 0.0, 3.6, col=(0.95, 0.9, 0.86))
    for x in (36.0, 41.0):
        place(b, "fork_banner", x, 2.6, 5.1, col=(0.75, 0.7, 0.8))
        b.lamp(x, 3.6, 3.4, VIOLET, 5.0, 0.9)
    for d in layout["doors"]:
        if d["id"] == "concourse_door":
            door(b, d, 5.2, 10500.0, light="ffb060")
    for e in layout.get("exits", []):
        tunnel_mouth(b, door_x(e, 5.2, 10500.0), 5.2, 0.0)


def tunnel_mouth(b, x, y, z, col="ff9a50"):
    """A walled-off tunnel with a small door left in it."""
    b.box(x - 2.0, x + 2.0, y + 0.1, y + 0.4, z, z + 3.6, DIM, "tex_tunnel_ring")
    cw.arch_rib(b, x, z, 2.3, 3.8, y + 0.2, 10)
    dock.door(b, x, y, z, "door3d_ticket", col)


def dress_drowned(b, layout):
    x0, x1 = X(1960), X(4190)
    top = Z(-470)
    back_wall(b, x0, x1, WATER - 1.0, top, 8.4, pillars=7.4)
    water(b, X(2560) - 0.2, x1 + 0.2, WATER)
    # This hall is deeper than the ones either side: walls that close the corners between them.
    b.box(x0 - 0.4, x0 + 0.01, 0.4, 6.0, Z(120) - 1.0, -0.12, COOL, "tex_station_tile")  # the side of the hall's floor
    b.box(x0, x0 + 0.5, 5.9, 8.5, WATER - 1.0, top, COOL, "tex_station_tile")
    b.box(x0, X(2070), 5.9, 8.5, Z(120) - 5.0, Z(60), COOL, "tex_station_tile")
    b.box(x1 - 0.1, x1 + 0.4, 5.5, 8.6, WATER - 1.0, top, COOL, "tex_station_tile")
    b.box(x1 - 0.1, x1 + 0.3, 0.5, 8.6, WATER - 1.0, Z(80) - 0.02, COOL, "tex_station_tile")
    b.box(X(2070), X(2560), 5.0, 8.4, Z(120) - 0.1, Z(120), BRIGHT, "tex_platform_slab")
    b.box(X(1960), X(2620), 6.0, 8.4, Z(120) - 5.0, Z(120), COOL, "tex_station_tile")
    strip_lights(b, x0, X(2620), top - 1.6, 2.0, dead=3)
    ceiling(b, X(2560), x1 + 0.3, Z(-470), Z(-620), 8.8, "tex_tunnel_ring", 3.4)
    # Four cars that never left, down at the far platform, one with its lights still on.
    car(b, X(2700), X(2700) + 11.0, WATER - 1.4, 4.6, 0.5)
    car(b, X(3010), X(3010) + 11.0, WATER - 1.0, 4.8, -0.4, lit=True)
    car(b, X(3330), X(3330) + 11.0, WATER - 1.7, 4.6, 0.8)
    car(b, X(3700), X(3700) + 11.0, WATER - 2.0, 4.9, 0.3)
    b.lamp(X(3150), 3.0, WATER + 2.2, LAMP, 8.0, 1.6)
    glint(b, X(3150), 3.6, WATER, LAMP, 0.8)
    for i, x in enumerate((66.0, 71.5, 77.0, 82.5, 88.0, 93.5, 99.0, 103.0)):
        col = CYAN if i % 2 else BLUE
        b.lamp(x, -0.6, WATER + 1.3, col, 6.5, 1.1)
        glint(b, x, 2.2, WATER, col, 0.5)
        b.lamp(x + 1.5, 5.6, 3.6, col, 8.0, 0.8)
    place(b, "line_map", X(2482), Z(120) + 1.4, 7.9, col=(0.7, 0.7, 0.7))
    for d in layout["doors"]:
        if d["id"] == "pump_hatch":
            x = X(d["x"])
            b.box(x - 1.5, x + 1.5, 2.6, 5.0, Z(120), Z(120) + 3.1, BRIGHT, "tex_pump_wall")
            b.box(x - 1.7, x + 1.7, 2.3, 5.2, Z(120) + 3.1, Z(120) + 3.3, BRIGHT, "tex_slab")
            dock.door(b, x, 2.5, Z(120), "door3d_ticket", GREEN)
            sign(b, "sign_pumps", x, Z(120) + 3.4, 2.4, GREEN)


def dress_tunnel(b, layout):
    x0, x1 = X(4190), X(6100)
    zf, top = Z(80), Z(-290)
    back_wall(b, x0, x1, zf - 1.0, top, 5.6, "tex_tunnel_ring", COOL)
    x = x0 + 1.2
    i = 0
    while x < x1:
        b.box(x - 0.35, x + 0.35, 4.7, 5.6, zf, top, STEEL, "tex_concrete")
        if i % 2 == 0 and x + 3.2 < X(6000):
            place(b, "candles", x + 1.8, zf, 4.6, mode="glow")
            b.lamp(x + 1.8, 3.4, zf + 0.9, VIOLET, 5.5, 1.1)
        else:
            cw.bulkhead_lamp(b, x + 1.8, 5.6, zf + 4.25, hexcol(CYAN))
            b.lamp(x + 1.8, 3.2, zf + 4.0, CYAN, 7.0, 0.8)
        x += 4.2
        i += 1
    cables(b, x0, x1, top + 0.1, 2.6)
    cables(b, x0 + 2.0, x1, top + 0.1, 4.4, (0.55, 0.5, 0.7))
    for x in (X(4560), X(5480), X(5720), X(5960)):
        place(b, "fork_banner", x, zf + 1.6, 5.5, col=(0.8, 0.76, 0.86))
        b.lamp(x, 4.0, zf + 2.6, VIOLET, 5.0, 0.9)
    for d in layout["doors"]:
        if d["id"] == "robing_door":
            x = X(d["x"])
            car(b, x - 3.4, x + 3.0, zf, 3.4, 0.0)
            dock.door(b, x, 3.3, zf, "door3d_ticket", VIOLET)


def dress_nave(b, layout):
    x0, x1 = X(6000), X(8960)
    zf, top, back = Z(200), Z(-420), 9.2
    back_wall(b, x0, x1, zf - 0.5, top, back, "tex_nave_wall", (0.46, 0.34, 0.42))
    x = x0 + 3.0
    i = 0
    arena = (X(7700), X(8880))
    while x < x1:  # columns down both sides, with racks between them
        if not arena[0] + 9.0 < x < arena[1] - 9.0:
            b.box(x - 0.5, x + 0.5, 6.0, 7.0, zf, top, COOL, "tex_nave_wall")
            b.box(x - 0.6, x + 0.6, 5.9, 7.1, zf, zf + 0.5, STEEL, "tex_mirror")
            for k in range(6):  # ribs that lean in towards the roof
                bar(b, x - 0.2 + k * 0.5, top - 3.0 + k * 0.5, x + 0.3 + k * 0.5, top - 2.5 + k * 0.5, 6.2, 0.5, COOL, "tex_nave_wall")
                bar(b, x + 0.2 - k * 0.5, top - 3.0 + k * 0.5, x - 0.3 - k * 0.5, top - 2.5 + k * 0.5, 6.2, 0.5, COOL, "tex_nave_wall")
            rack_row(b, x + 0.8, x + 5.2, zf, 6.8, 2, 0.6, i)
        b.lamp(x + 3.0, 4.6, zf + 1.8, GLOW if i % 3 else CYAN, 8.5, 2.0)
        b.lamp(x + 0.4, 3.0, zf + 5.5, GLOW, 9.0, 1.3)
        glint(b, x + 3.0, 5.6, zf, GLOW if i % 3 else CYAN, 0.6)
        x += 6.2
        i += 1
    cables(b, x0, x1, top + 0.1, 2.0)
    cables(b, x0 + 2.4, x1, top - 0.6, 4.6, (0.6, 0.55, 0.78))
    for x in (X(6240), X(6960), X(7480)):
        for ox in (-0.9, 0.9):
            place(b, "candles", x + ox, zf, 3.4, mode="glow")
        b.lamp(x, 2.2, zf + 0.8, "d0a0ff", 4.5, 0.9)
    shrine(b, (arena[0] + arena[1]) / 2, 5.4, zf)
    for i in range(5):
        for s in (-1, 1):
            glint(b, (arena[0] + arena[1]) / 2 + s * i * 0.7, 5.2 - i * 0.2, zf, GLOW, 0.9)
    for s in (-1, 1):  # the upper balcony she comes down from
        cx = (arena[0] + arena[1]) / 2 + s * 10.0
        b.box(cx - 4.0, cx + 4.0, 5.6, 9.2, zf + 8.2, zf + 8.6, COOL, "tex_nave_wall")
        row(b, ("catwalk_1",), cx - 4.0, cx + 4.0, zf + 8.6, 5.6, col=(0.55, 0.52, 0.66))


def dress_back(b, layout):
    x0, x1 = X(8960), X(10500)
    zf, top = Z(-16), Z(-420)
    back_wall(b, x0, x1, Z(200), top, 6.0, "tex_nave_wall", COOL)
    back_wall(b, X(9700), x1, zf, top, 5.8, "tex_station_tile", PALE, 5.4)
    rack_row(b, X(9180), X(9480), zf, 4.8, 1, 0.3, 8)
    cables(b, x0, X(9700), top + 0.1, 3.0)
    for x in (X(9300), X(9620), X(9960), X(10260)):
        b.lamp(x, 2.0, zf + 2.6, CYAN if x < X(9700) else LAMP, 7.5, 1.0)
    sign(b, "sign_way_out", X(layout["relay"]["x"]) - 1.3, zf + 3.7, 3.4, LAMP)
    relay = X(layout["relay"]["x"])
    # A service lift with its light on: the way out.
    b.box(relay - 1.3, relay + 1.3, 3.6, 5.8, zf, zf + 3.6, STEEL, "tex_plate")
    b.box(relay - 1.0, relay + 1.0, 3.5, 3.6, zf, zf + 2.9, tuple(v * 0.8 for v in hexcol("fff0d0")), "neon", pane="")
    for x in (relay - 0.05, relay - 1.05, relay + 0.98):
        b.box(x, x + 0.08, 3.44, 3.5, zf, zf + 2.9, C["steel_dk"], "tex_metal")
    b.lamp(relay, 1.6, zf + 1.8, LAMP, 7.0, 1.7)
    b.box(X(9860) - 0.5, X(9860) + 0.5, 0.9, 1.6, zf, zf + 1.0, STEEL, "tex_metal")  # where the drive was
    b.box(X(9860) - 0.2, X(9860) + 0.2, 0.86, 0.9, zf + 0.5, zf + 0.8, hexcol(GREEN), "neon")
    b.lamp(X(9860), 0.2, zf + 1.2, GREEN, 3.6, 0.9)
    for d in layout["doors"]:
        if d["id"] == "halt_stair":
            dock.door(b, X(d["x"]), 4.6, zf, "door3d_ticket", BLUE)
            sign(b, "sign_line4", X(d["x"]), zf + 3.6, 4.8, "ffc46a")


# ---------------------------------------------------------------- build

def write(name, b):
    """Turn a builder into <name>_set.glb and an editable .blend."""
    root = cw.bpy.data.objects.new("".join(p.title() for p in name.split("_")) + "Set", None)
    cw.bpy.context.scene.collection.objects.link(root)
    objs = b.to_objects(cw.make_materials(), root)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    cw.export_glb(os.path.join(OUT_DIR, f"{name}_set.glb"))
    os.makedirs(cw.BLEND_DIR, exist_ok=True)
    blend = name if name == "metro" else f"metro_{name}"
    cw.bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, f"{blend}_set.blend"), compress=True)
    print(f"{name}: {len(objs)} objects, {tris} triangles")


def start(level):
    """A clean scene and a level's layout."""
    layout = dock.load_layout(level)
    cw.clear_scene()
    return layout


def main():
    layout = start("flooded_metro")
    b = cw.Builder("metro")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    cw.build_hazards3d(b, layout.get("hazards", []))
    dress_hall(b, layout)
    dress_drowned(b, layout)
    dress_tunnel(b, layout)
    dress_nave(b, layout)
    dress_back(b, layout)
    write("metro", b)


if __name__ == "__main__":
    main()
