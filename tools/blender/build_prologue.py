#!/usr/bin/env python3
"""Build the small 3D sets for the wards the intro shows that aren't playable yet.

    python tools/blender/build_prologue.py                 all of them
    python tools/blender/build_prologue.py foundry ward3   only those

Writes assets/3d/prologue/<name>.glb. The intro (scenes/story/prologue.tscn)
points a camera at them; nobody ever walks here, so they are only finished on
the side the camera sees. The pieces come from the wards that are finished.

Once a ward has its own stage, point its shot at that stage's set instead and
take the diorama out of SETS.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_city_centre as centre  # noqa: E402
import build_dock19 as dock  # noqa: E402
import build_metro as metro  # noqa: E402
from build_dock19 import bar, cw, drum  # noqa: E402
from build_cinder_ward import C, hexcol  # noqa: E402
from build_ward7 import BRIGHT, COOL, DIM, STEEL, WARM, edge, girder, place, row  # noqa: E402

OUT_DIR = os.path.join(cw.ROOT, "assets", "3d", "prologue")
VIOLET = "b45cff"


def dim(col, k):
    return tuple(v * k for v in hexcol(col))


# ---------------------------------------------------------------- the wards

def foundry(b):
    """The Kurogane foundry, stopped in the middle of a shift."""
    b.box(-30, 40, -8, 18, -0.4, 0.0, (0.34, 0.33, 0.35), "tex_plate")
    b.box(-30, 40, 17, 18, 0.0, 17.0, (0.30, 0.25, 0.24), "tex_corrugated")
    for x in range(-28, 41, 9):  # columns, with a tired lamp on every other one
        for y in (7.0, 15.5):
            b.box(x - 0.45, x + 0.45, y, y + 0.9, 0.0, 15.0, (0.36, 0.30, 0.30), "tex_wall_rust")
        bar(b, x, 12.0, x + 9, 15.0, 7.2, 0.4, (0.34, 0.28, 0.28), "tex_wall_rust")
        if x % 2 == 0:
            b.box(x - 0.2, x + 0.2, 6.8, 7.0, 4.0, 4.4, hexcol("ff8a4a"), "neon")
            b.lamp(x, 5.0, 4.2, "ff8a4a", 9.0, 1.5)
    girder(b, -30, 40, 12.6, 7.0, col=(0.5, 0.44, 0.44))
    b.box(-30, 40, 6.0, 8.6, 14.8, 15.4, (0.3, 0.27, 0.28), "tex_plat_beam")
    for x in range(-26, 40, 13):  # moonlight through the saw-tooth roof
        b.box(x, x + 7.0, 16.86, 16.98, 11.0, 15.2, dim("6f86c8", 0.34), "neon")
        for k in range(1, 5):
            b.box(x + k * 1.4 - 0.08, x + k * 1.4 + 0.08, 16.7, 16.9, 11.0, 15.2, C["black"])
        b.lamp(x + 3.5, 12.0, 11.0, "7f98e0", 13.0, 0.9)
    # Three furnaces. Two are black; the last has a little heat left in it.
    for x, glow in ((-15.0, 0.0), (3.0, 1.0), (21.0, 0.0)):
        drum(b, x, 12.5, 0.0, 7.0, 3.4, 3.0, (0.40, 0.31, 0.29), "tex_wall_rust")
        drum(b, x, 12.5, 7.0, 9.6, 3.0, 1.2, (0.34, 0.27, 0.26), "tex_wall_rust")
        b.box(x - 0.8, x + 0.8, 11.7, 13.3, 9.4, 15.0, (0.32, 0.27, 0.27), "tex_wall_rust")
        for z in (1.0, 4.6, 6.8):
            drum(b, x, 12.5, z, z + 0.35, 3.6, 3.6, C["steel_dk"], "tex_metal")
        b.box(x - 1.3, x + 1.3, 8.7, 9.2, 1.6, 4.0, C["black"])
        b.box(x - 1.6, x + 1.6, 8.6, 9.2, 4.0, 4.4, STEEL, "tex_metal")
        if glow:
            for i in range(7):
                xx = x - 1.05 + i * 0.35
                h = (0.35, 0.8, 0.5, 1.0, 0.6, 0.85, 0.3)[i]
                b.box(xx - 0.14, xx + 0.14, 8.62, 8.7, 1.65, 1.65 + h, hexcol(("ff6a24", "ffb04a", "e2431c")[i % 3]), "neon")
            b.lamp(x, 7.0, 2.4, "ff6a28", 12.0, 3.0)
        # The channel out of it, and iron that set where it was running.
        b.box(x - 0.8, x + 0.8, 3.0, 8.8, 0.0, 0.7, (0.3, 0.28, 0.3), "tex_wall_rust")
        b.box(x - 0.5, x + 0.5, 3.0, 8.8, 0.7, 0.8, dim("ff5a28", 0.5 if glow else 0.06), "neon" if glow else "lit")
    # A ladle, still on its hook, tipped and empty.
    for x, z in ((-5.5, 6.4), (12.5, 5.2)):
        for dx in (-1.2, 1.2):
            b.box(x + dx - 0.06, x + dx + 0.06, 7.4, 7.5, z + 1.9, 13.0, C["steel_dk"], "tex_metal")
        drum(b, x, 7.4, z, z + 2.0, 1.1, 1.5, (0.42, 0.34, 0.32), "tex_wall_rust")
        b.box(x - 1.7, x + 1.7, 7.2, 7.6, z + 1.8, z + 2.1, STEEL, "tex_plat_beam")
    edge(b, "hazard_edge", -30, 40, -0.02, 0.28, 2.9)
    row(b, ("rail_bars_a", "rail_bars_b"), -30, 40, 0.0, 3.0, col=(0.6, 0.56, 0.56))
    for x in (-21.0, -9.0, 8.6, 15.0, 30.0):
        place(b, "cargo", x, 0.0, 5.0, col=(0.5, 0.46, 0.46))


def wall_card(b, piece, side, wall, y, z, height, col):
    """A picture flat on the house fronts beside a street, facing the road.
    side is -1 for the left wall and 1 for the right, wall is how far out it is."""
    pw, ph = cw.piece_size(piece)
    w = height * pw / ph
    x = side * (wall - 0.03)
    b.card(x - w / 2, x + w / 2, z, z + height, y, piece, col=col)
    bm = b._bm(x, f"cut_{piece}")
    bm.verts.ensure_lookup_table()
    for v in list(bm.verts)[-4:]:  # turn the card it just made a quarter round
        v.co.x, v.co.y = x, y - side * (v.co.x - x)


def wheels(b, x, half, ys, r):
    for y in ys:
        for side in (-1, 1):
            b.cyl((x + side * (half - 0.1), y, r - 0.1), r, 0.26, "x", (0.10, 0.10, 0.12), segs=10)
            b.cyl((x + side * (half - 0.02), y, r - 0.1), r * 0.5, 0.18, "x", (0.42, 0.42, 0.46), segs=8)


def parked_car(b, x, y, col):
    """A small family car, nose away from the camera. (x, y) is the middle of its back bumper."""
    def slab(z0, z1, w0, w1, y0, y1, y2, y3, c, mat="lit"):  # bottom from y0 to y1, top from y2 to y3
        b.hull([(x - w0, y0, z0), (x + w0, y0, z0), (x + w0, y1, z0), (x - w0, y1, z0),
                (x - w1, y2, z1), (x + w1, y2, z1), (x + w1, y3, z1), (x - w1, y3, z1)], c, mat)
    slab(0.12, 0.50, 0.82, 0.86, y, y + 4.1, y - 0.04, y + 4.1, tuple(v * 0.7 for v in col))
    slab(0.50, 0.88, 0.86, 0.80, y - 0.04, y + 4.1, y + 0.1, y + 3.9, col)
    slab(0.88, 1.36, 0.76, 0.60, y + 0.25, y + 3.0, y + 0.75, y + 2.3, C["glass_dk"])
    slab(1.36, 1.44, 0.62, 0.58, y + 0.72, y + 2.34, y + 0.78, y + 2.28, col)
    for side in (-1, 1):
        b.box(x + side * 0.56, x + side * 0.78, y - 0.07, y, 0.56, 0.70, (0.40, 0.06, 0.08))
    b.box(x - 0.24, x + 0.24, y - 0.07, y - 0.02, 0.36, 0.48, (0.62, 0.62, 0.58))
    b.box(x - 0.84, x + 0.84, y - 0.1, y, 0.20, 0.32, C["steel_dk"])
    wheels(b, x, 0.86, (y + 0.8, y + 3.2), 0.32)


def bus(b, x, y):
    """A city bus at the kerb, seen from behind. One light inside is still on."""
    w, length, body = 1.2, 9.5, (0.34, 0.42, 0.50)
    b.box(x - w, x + w, y, y + length, 0.25, 1.25, body, "tex_metal")
    b.box(x - w, x + w, y, y + length, 2.35, 2.85, body, "tex_metal")
    b.box(x - w + 0.06, x + w - 0.06, y + 0.06, y + length - 0.06, 1.25, 2.35, C["glass_dk"])
    b.box(x - w - 0.02, x + w + 0.02, y - 0.02, y + length, 0.95, 1.10, (0.62, 0.26, 0.24))
    for k in range(7):  # the posts between the windows
        yy = y + k * (length - 0.16) / 6
        for side in (-1, 1):
            b.box(*sorted((x + side * w, x + side * (w - 0.1))), yy, yy + 0.16, 1.25, 2.35, body, "tex_metal")
    for k in (1, 4):  # the light that stayed on
        yy = y + k * (length - 0.16) / 6
        b.box(x + w - 0.05, x + w - 0.02, yy + 0.22, yy + 1.45, 1.35, 2.25, dim("ffc88a", 0.55 if k == 1 else 0.25), "neon")
    b.box(x - 0.85, x + 0.85, y - 0.02, y + 0.06, 1.35, 2.2, dim("ffc88a", 0.30), "neon")
    b.box(x - 0.8, x + 0.8, y - 0.04, y, 2.45, 2.72, C["black"])
    for side in (-1, 1):
        b.box(x + side * 0.85, x + side * 1.1, y - 0.05, y, 0.55, 0.85, hexcol("d8303a"), "neon")
    b.box(x - w, x + w, y - 0.12, y, 0.25, 0.42, C["steel_dk"])
    b.lamp(x + 0.8, y - 0.8, 1.0, "ff4a4a", 4.0, 0.8)
    wheels(b, x, w, (y + 2.0, y + 7.4), 0.45)


def ward3(b):
    """A straight avenue in Ward-3. Everyone has gone in, and one phone is lit."""
    b.box(-60, 60, -14, 120, -0.4, -0.1, (0.30, 0.30, 0.36), "tex_asphalt")
    for side in (-1, 1):
        x0, x1 = sorted((side * 7.0, side * 11.0))
        b.box(x0, x1, -14, 120, -0.1, 0.12, (0.42, 0.41, 0.47), "tex_paving")
        b.box(side * 7.0 - 0.15, side * 7.0 + 0.15, -14, 120, -0.1, 0.16, BRIGHT, "tex_kerb")
    for y in range(-10, 110, 5):
        b.box(-0.12, 0.12, y, y + 2.2, -0.1, -0.08, (0.62, 0.6, 0.55))
    r = random.Random(3)
    for side in (-1, 1):
        y = -8.0
        while y < 112.0:  # houses down both sides, facing each other
            d, h = r.uniform(9, 14), r.uniform(11, 22)
            x0, x1 = sorted((side * 11.0, side * 24.0))
            tex = r.choice(("tex_facade_brick", "tex_facade_slate", "tex_brick", "tex_concrete"))
            b.box(x0, x1, y, y + d, 0.0, h, r.choice((WARM, COOL, DIM)), tex)
            b.box(x0 - 0.3, x1 + 0.3, y - 0.1, y + d + 0.1, h, h + 0.4, (0.3, 0.3, 0.34), "tex_concrete")
            wx = side * 11.0
            for z in range(2, int(h) - 1, 3):
                for k in range(1, int(d / 2.4)):
                    yy = y + k * 2.4
                    lit = r.random() < 0.05
                    if "facade" in tex and not lit:
                        continue  # these walls have their windows painted on
                    b.box(wx - 0.06, wx + 0.06, yy - 0.5, yy + 0.5, z, z + 1.3, dim("ffc88a", 0.7) if lit else C["glass_dk"], "neon" if lit else "lit")
            b.box(wx - side * 0.9, wx, y + 0.8, y + d - 0.8, 2.9, 3.0, r.choice(((0.3, 0.16, 0.18), (0.14, 0.24, 0.28), (0.26, 0.24, 0.2))), "tex_corrugated")
            y += d + r.uniform(0.0, 1.4)
    for i, y in enumerate(range(2, 100, 13)):  # street lamps; most have given up
        for side in (-1, 1):
            x = side * 7.6
            on = (i + (side > 0)) % 3 == 0
            b.box(x - 0.07, x + 0.07, y, y + 0.14, 0.0, 5.4, C["steel_dk"])
            b.box(*sorted((x, x - side * 1.7)), y, y + 0.14, 5.3, 5.42, C["steel_dk"])
            b.box(*sorted((x - side * 0.9, x - side * 1.7)), y - 0.05, y + 0.2, 5.2, 5.3, hexcol("b6a4ff") if on else C["glass_dk"], "neon" if on else "lit")
            if on:
                b.lamp(x - side * 1.3, y, 4.3, "a896ff", 11.0, 1.5)
    # The phone box, on the pavement and facing the road. g is the top of the pavement.
    x, y, g = 8.7, 8.0, 0.12
    b.box(x - 0.62, x + 0.62, y - 0.1, y + 1.1, g, g + 0.12, C["concrete"], "tex_concrete")
    b.box(x - 0.62, x + 0.62, y - 0.1, y + 1.1, g + 2.5, g + 2.78, (0.16, 0.42, 0.5), "tex_metal")
    b.box(x - 0.55, x + 0.55, y - 0.14, y - 0.1, g + 2.54, g + 2.74, hexcol("7fe8ff"), "neon")
    b.box(x - 0.66, x - 0.62, y - 0.05, y + 1.05, g + 2.54, g + 2.74, hexcol("7fe8ff"), "neon")
    for dx in (-0.56, 0.56):
        for dy in (0.0, 1.0):
            b.box(x + dx - 0.05, x + dx + 0.05, y + dy - 0.05, y + dy + 0.05, g + 0.12, g + 2.5, STEEL, "tex_metal")
    b.box(x - 0.5, x + 0.5, y + 0.98, y + 1.0, g + 0.7, g + 2.45, dim("bff4ff", 0.55), "neon")
    b.box(x - 0.22, x + 0.22, y + 0.72, y + 0.98, g + 1.05, g + 1.75, (0.2, 0.3, 0.26))
    b.box(x - 0.18, x + 0.02, y + 0.6, y + 0.72, g + 1.5, g + 1.6, C["black"])
    b.box(x + 0.08, x + 0.16, y + 0.66, y + 0.72, g + 1.55, g + 1.63, hexcol("ff5a48"), "neon")
    b.lamp(x, y - 0.3, g + 1.9, "9fefff", 8.0, 2.2)
    # A bus that stopped with its doors open, and cars nobody came back for.
    bus(b, -5.5, 15.0)
    for x, y, col in ((-5.9, 5.5, (0.42, 0.20, 0.22)), (5.9, 17.0, (0.22, 0.32, 0.42)),
                      (5.9, 24.0, (0.44, 0.42, 0.40)), (-5.9, 31.0, (0.24, 0.30, 0.28)), (5.9, 38.0, (0.36, 0.22, 0.20))):
        parked_car(b, x, y, col)
    # Missing-person posters, pasted flat on the walls under the windows.
    for side, ys in ((-1, (6.5, 9.4, 13.0, 19.5, 27.0, 35.0)), (1, (7.0, 11.2, 13.8, 16.6, 23.0, 30.0, 41.0))):
        for k, y in enumerate(ys):
            wall_card(b, "missing_posters", side, 11.0, y, 0.3 + 0.12 * (k % 3), 1.7, col=(0.5, 0.5, 0.54))
    cw.skyline(b, -90, 90, 126.0, 150.0, 16.0, 44.0, (0.26, 0.26, 0.4), 4, uv_scale=0.15)


def aqueduct(b):
    """Under the Sector-9 aqueduct: arches, black water, somebody's umbrella."""
    metro.water(b, -40, 48, -1.4, near=-14.0, far=70.0)
    for i, y in enumerate((4.0, 15.0, 27.0, 40.0, 54.0)):  # one arch behind another
        for cx in (-17.0, 0.0, 17.0):
            cw.arch_rib(b, cx, 1.0, 8.4, 8.6, y)
        for cx in (-25.5, -8.5, 8.5, 25.5):
            b.box(cx - 1.1, cx + 1.1, y - 0.6, y + 1.8, -2.0, 1.6, (0.36, 0.36, 0.40), "tex_concrete")
            b.box(cx - 0.75, cx + 0.75, y - 0.45, y + 1.6, 1.6, 10.6, (0.32, 0.32, 0.37), "tex_concrete")
            if i < 4:
                b.box(cx - 0.14, cx + 0.14, y - 0.8, y - 0.6, 2.6, 3.0, hexcol("7ff0d8" if i % 2 else "ffbe7a"), "neon")
                b.lamp(cx, y - 2.4, 2.8, "6fe6cc" if i % 2 else "ffb46a", 10.0, 1.6)
                metro.glint(b, cx, y - 1.0, -1.38, "7ff0d8" if i % 2 else "ffbe7a", 0.5)
    b.box(-40, 48, 3.4, 60.0, 10.4, 12.2, (0.28, 0.28, 0.33), "tex_concrete")
    for x in (-12.6, 4.4, 13.0):  # the leak nobody comes to mend
        b.box(x - 0.10, x + 0.10, 6.0, 6.1, -1.4, 10.4, dim("9fe8ff", 0.42), "neon")
        b.box(x - 0.02, x + 0.24, 6.1, 6.2, -1.4, 10.4, dim("9fe8ff", 0.22), "neon")
        for k in range(3):
            b.box(x - 0.5 - k * 0.3, x + 0.6 + k * 0.3, 5.8 - k * 0.5, 5.86 - k * 0.5, -1.4, -1.38, dim("9fe8ff", 0.5), "neon")
    # A maintenance walk along the piers.
    b.box(-40, 48, 0.6, 3.2, -0.3, 0.0, (0.40, 0.40, 0.44), "tex_slab")
    b.box(-40, 48, 0.5, 0.62, -2.0, -0.05, (0.34, 0.34, 0.38), "tex_concrete")
    row(b, ("rail_bars_a", "rail_bars_b"), -40, 48, 0.0, 3.1, col=(0.5, 0.56, 0.58))
    for x in (-20.0, 6.0, 22.0):
        b.box(x - 0.2, x + 0.2, 0.42, 0.52, -0.7, -0.55, hexcol("ffbe7a"), "neon")
        b.lamp(x, -0.6, 0.6, "ffb46a", 6.0, 1.2)


def wall(b):
    """The quarantine wall, with the inner city's lights on one side of it and
    the outer wards on the other. The monorail goes over the top."""
    b.box(-70, 0, -10, 90, -14.4, -14.0, (0.42, 0.42, 0.52), "tex_light_paving")
    b.box(0, 90, -10, 90, -14.4, -14.0, (0.20, 0.19, 0.25), "tex_asphalt")
    # The wall itself, running away from us.
    b.box(-1.4, 1.4, -10, 90, -14.0, 1.6, (0.50, 0.51, 0.58), "tex_concrete")
    b.box(-1.8, 1.8, -10, 90, 1.6, 2.1, (0.40, 0.41, 0.47), "tex_metal")
    b.box(-1.86, -1.8, -10, 90, 1.72, 1.84, hexcol("7fe8ff"), "neon")
    b.box(1.8, 1.86, -10, 90, 1.72, 1.84, hexcol("ff4a40"), "neon")
    for y in range(4, 90, 12):
        b.box(-0.3, 0.3, y, y + 0.6, 2.1, 4.6, C["steel_dk"], "tex_metal")
        b.box(-0.9, 0.9, y - 0.1, y + 0.7, 4.4, 4.9, (0.4, 0.4, 0.45), "tex_metal")
        b.box(0.9, 1.0, y, y + 0.6, 4.5, 4.8, hexcol("ff4a40"), "neon")
        b.lamp(3.4, y, 1.0, "ff5a4a", 12.0, 1.5)
        b.lamp(-4.0, y, 0.0, "8fdcff", 12.0, 1.4)
    # The inner side: tidy towers, trees with lights in them.
    r = random.Random(11)
    x = -66.0
    while x < -8.0:
        w, y, top = r.uniform(7, 11), r.uniform(16, 40), r.uniform(2, 26)
        centre.tower(b, x, min(x + w, -5.0), y, -14.0, top, r.choice(("tower_blue", "tower_white", "tower_violet")),
                     (0.44, 0.44, 0.56), r.choice((centre.CYAN, centre.PINK, centre.WARM)))
        b.lamp(x + w / 2, y - 5.0, top - 6.0, r.choice(("9fc8ff", "ffcf94", "ff9ad0")), 16.0, 1.4)
        x += w + r.uniform(1.0, 3.0)
    centre.screen(b, "screen_voss", -20.5, -7.6, 13.5)
    centre.screen(b, "screen_cure", -34.0, -6.0, 14.0)
    centre.skyline(b, -120.0, -14.0, seed=8)
    # The outer side: the same city with nobody in it.
    x = 5.0
    while x < 84.0:
        w, y, top = r.uniform(7, 13), r.uniform(12, 34), r.uniform(-8, 6)
        tex = r.choice(("tex_facade_brick", "tex_facade_slate", "tex_city_tenement"))
        b.box(x, x + w, y, y + 10, -14.0, top, (0.25, 0.23, 0.29), tex, uv_scale=1.0 if "facade" in tex else 0.36)
        b.box(x - 0.2, x + w + 0.2, y - 0.2, y + 10, top, top + 0.4, (0.2, 0.19, 0.24), "tex_concrete")
        for _ in range(2):  # a window here and there
            wx, wz = r.uniform(x + 1, x + w - 2), r.uniform(-11, top - 2)
            if r.random() < 0.4:
                b.box(wx, wx + 0.8, y - 0.06, y, wz, wz + 1.1, dim("ffb060", 0.6), "neon")
        x += w + r.uniform(0.4, 2.0)
    cw.skyline(b, 16.0, 130.0, 60.0, 90.0, -6.0, 12.0, (0.16, 0.15, 0.22), 21, uv_scale=0.2, tex_pool=("tex_city_tenement", "tex_city_industrial"))
    # The monorail's beam, above everything.
    b.box(-90, 110, 5.2, 7.2, 6.0, 7.4, (0.44, 0.44, 0.52), "tex_concrete")
    b.box(-90, 110, 5.1, 5.2, 6.9, 7.0, hexcol("7fe8ff"), "neon")
    for x in range(-86, 110, 18):
        b.box(x - 0.7, x + 0.7, 5.6, 6.8, -14.0, 6.0, (0.38, 0.38, 0.45), "tex_concrete")


def train(b):
    """The monorail train, on its own so that the shot can move it."""
    for x in (-22.0, -10.9, 0.2):
        metro.car(b, x, x + 10.9, 0.0, 0.0, tint=(0.86, 0.88, 0.94), lit=True)
    b.lamp(-23.5, 0.0, 1.4, "ffe2b0", 9.0, 2.0)
    b.lamp(-8.0, -1.6, 1.4, "ffd6a0", 9.0, 1.4)
    b.lamp(6.0, -1.6, 1.4, "ffd6a0", 9.0, 1.4)


def spire(b):
    """The Archon Spire over the whole city, and what runs into it at night."""
    r = random.Random(5)
    cw.archon_spire(b, 0.0, 120.0, base=-10.0, height=120.0, w0=11.0)
    b.lamp(0.0, 100.0, 40.0, VIOLET, 60.0, 2.5)
    pool = ("tex_city_megatower", "tex_city_tenement", "tex_city_industrial")
    cw.skyline(b, -150, 150, 84.0, 104.0, 8.0, 30.0, (0.30, 0.29, 0.46), 12, gap=(-17.0, 17.0), uv_scale=0.18, tex_pool=("tex_tower_blue", "tex_tower_violet"))
    cw.skyline(b, -110, 110, 46.0, 62.0, -4.0, 8.0, (0.22, 0.2, 0.3), 13, uv_scale=0.22, tex_pool=pool)
    cw.skyline(b, -70, 70, 24.0, 34.0, -10.0, 0.0, (0.2, 0.18, 0.27), 14, uv_scale=0.3, tex_pool=pool)
    b.box(-160, 160, -10, 140, -16.0, -15.6, (0.1, 0.1, 0.14))
    # A mast in every hollowed ward, each with its line up to the top.
    for i, (x, y, z) in enumerate(((-46, 40, 4), (-30, 22, -2), (-17, 48, 9), (-9, 18, -4), (10, 20, -3), (19, 50, 10), (31, 24, -1), (48, 42, 5))):
        b.box(x - 1.6, x + 1.6, y - 0.6, y + 2.6, -14.0, z, (0.2, 0.19, 0.26), "tex_city_tenement", uv_scale=0.36)
        cw.relay_mast(b, x, z, y)
        top = (x * 0.02, 112.0, 92.0 + i * 1.5)
        a = (x, y, z + 5.4)
        n = 26
        for k in range(n):  # dashes, thinner and further apart towards the ward
            t0, t1 = k / n, (k + 0.62) / n
            p, q = ([a[j] + (top[j] - a[j]) * t for j in range(3)] for t in (t0, t1))
            p[2] -= math.sin(math.pi * t0) * 7.0
            q[2] -= math.sin(math.pi * t1) * 7.0
            w = 0.05 + 0.16 * t0
            b.hull([(p[0] - w, p[1], p[2] - w), (p[0] + w, p[1], p[2] - w), (q[0] + w, q[1], q[2] - w), (q[0] - w, q[1], q[2] - w),
                    (p[0] - w, p[1], p[2] + w), (p[0] + w, p[1], p[2] + w), (q[0] + w, q[1], q[2] + w), (q[0] - w, q[1], q[2] + w)],
                   dim(VIOLET, 0.5 + 0.5 * t0), "neon", shade=False)


def door(b):
    """The line that only rings: a round door, a long way down."""
    b.box(-14, 14, -8, 14, -0.4, 0.0, (0.34, 0.34, 0.38), "tex_slab")
    b.box(-14, 14, 11.0, 12.0, 0.0, 12.0, (0.32, 0.32, 0.37), "tex_concrete")
    for side in (-1, 1):
        x0, x1 = sorted((side * 7.0, side * 8.0))
        b.box(x0, x1, -8, 12, 0.0, 12.0, (0.30, 0.30, 0.35), "tex_tunnel_tiles")
        for z in (2.0, 6.6):
            b.cyl((side * 6.7, 2.0, z), 0.22, 20.0, "y", C["steel_dk"], 8)
    b.box(-8, 8, -8, 12, 9.0, 9.6, (0.24, 0.24, 0.28), "tex_plate")
    for y in (-2.0, 3.0, 8.0):
        cw.arch_rib(b, 0.0, 0.0, 7.0, 9.0, y, steps=14)
    b.cyl((0.0, 10.8, 3.4), 3.2, 0.5, "y", C["steel_dk"], 20)
    b.cyl((0.0, 10.5, 3.4), 2.6, 0.3, "y", C["steel"], 20)
    b.cyl((0.0, 10.3, 3.4), 0.9, 0.4, "y", C["steel_dk"], 12)
    for k in range(8):
        a = k * math.pi / 4
        b.box(math.cos(a) * 2.2 - 0.18, math.cos(a) * 2.2 + 0.18, 10.2, 10.4, 3.4 + math.sin(a) * 2.2 - 0.18, 3.4 + math.sin(a) * 2.2 + 0.18, C["concrete"])
        bar(b, 0.0, 3.4, math.cos(a) * 1.9, 3.4 + math.sin(a) * 1.9, 10.25, 0.14, C["steel_dk"], "tex_metal")
    edge(b, "hazard_edge", -4.2, 4.2, 0.02, 0.32, 10.3)
    # A telephone on the wall, with its light going.
    b.box(4.4, 5.0, 10.7, 11.0, 1.3, 2.3, (0.22, 0.28, 0.26))
    b.box(4.5, 4.9, 10.62, 10.7, 1.9, 2.05, C["black"])
    b.box(4.62, 4.78, 10.6, 10.7, 1.5, 1.64, hexcol("ff4a40"), "neon")
    b.lamp(4.6, 9.6, 1.8, "ff5a48", 6.0, 1.8)
    b.box(-0.6, 0.6, 9.8, 10.0, 7.4, 7.5, hexcol("ffd6a0"), "neon")
    b.lamp(0.0, 8.0, 6.6, "ffd0a0", 9.0, 1.1)


SETS = {"foundry": foundry, "ward3": ward3, "aqueduct": aqueduct, "wall": wall, "train": train, "spire": spire, "door": door}


def main():
    for name in [a for a in sys.argv[1:] if a in SETS] or SETS:
        cw.clear_scene()
        b = cw.Builder(name)
        SETS[name](b)
        root = cw.bpy.data.objects.new(name.title(), None)
        cw.bpy.context.scene.collection.objects.link(root)
        objs = b.to_objects(cw.make_materials(), root)
        cw.export_glb(os.path.join(OUT_DIR, f"{name}.glb"))
        print(f"{name}: {len(objs)} objects")


if __name__ == "__main__":
    main()
