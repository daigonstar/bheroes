"""Build Cinder Ward's tall side areas: the Cinder Stack, the Downworks and
Kiln Heights.

Same pipeline as build_cinder_side.py, and it borrows that script's pieces.

    blender --background --python tools/blender/build_cinder_heights.py
    python tools/blender/build_cinder_heights.py           # with `pip install bpy`

Reads  levels/cinder_heights/layout.json   (Godot writes it when you save the scene)
Writes assets/3d/cinder_side/cinder_heights_set.glb
       art_source/blender/cinder_heights_set.blend

Each area is built around its own corner: x 0 is the left edge of its SideArea
box and z 0 is its lowest floor, both in metres.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_side as side  # noqa: E402
import build_cinder_ward as cw  # noqa: E402
import build_hub as hub  # noqa: E402
import bpy  # noqa: E402
from build_cinder_side import Builder, place  # noqa: E402
from build_cinder_ward import C, SF, depth_scale, hexcol, strip  # noqa: E402
from build_hub import N, WOOD, WOOD_DK, WOOD_LT, paper_lantern, sagging  # noqa: E402

LAYOUT = os.path.join(cw.ROOT, "levels", "cinder_heights", "layout.json")
OUT = os.path.join(cw.ROOT, "assets", "3d", "cinder_side", "cinder_heights_set.glb")

SOOT, SOOT_LT = hexcol("4a3c3c"), hexcol("6e5a54")
EMBER, COOL, AQUA = "ff7a30", "8aa8ff", "58d8d0"


# ---------------------------------------------------------------- blocks

def deck(b, x0, x1, z, back=1.5, wall=None):
    """A steel walkway with a bright front edge and a railing behind the hero,
    held up by brackets (wall) instead of legs, so it can hang at any height."""
    b.box(x0, x1, -0.48, back, z - 0.2, z - 0.06, (0.52, 0.54, 0.62), "tex_plat_beam", grime=0.03)
    b.box(x0 - 0.03, x1 + 0.03, -0.52, back, z - 0.06, z, (0.68, 0.70, 0.76), "tex_plat_grate", grime=0.02)
    cap = min(0.32, (x1 - x0) * 0.2)
    strip(b, "hazard_edge", x0 - 0.03, x0 - 0.03 + cap, z - 0.2, z, -0.53)
    strip(b, "hazard_edge", x1 + 0.03 - cap, x1 + 0.03, z - 0.2, z, -0.53)
    cw.tiled_cards(b, "catwalk_1", x0 - 0.05, x1, z + 0.55 - 1.5, 0.46, names=("catwalk_1", "catwalk_2", "catwalk_3"), col=(0.8, 0.82, 0.86))
    if wall:
        for x in (x0 + 0.3, x1 - 0.4):
            b.hull([(x, wall - 0.06, z - 1.3), (x + 0.08, wall - 0.06, z - 1.3), (x + 0.08, wall, z - 1.3), (x, wall, z - 1.3),
                    (x, back - 0.1, z - 0.2), (x + 0.08, back - 0.1, z - 0.2), (x + 0.08, wall, z - 0.2), (x, wall, z - 0.2)], C["steel_dk"])


def rung(b, x0, x1, z):
    """An iron step let into the flue: soot below, worn bright on top."""
    b.box(x0, x1, -0.45, 2.9, z - 0.26, z - 0.07, SOOT_LT, "tex_plat_beam")
    b.box(x0 - 0.03, x1 + 0.03, -0.5, 2.9, z - 0.07, z, (0.42, 0.34, 0.31), "tex_plat_grate", grime=0.02)


def solids(b, items):
    for s in items:
        k = s["kind"]
        s["x0"], s["x1"] = s["x"] / 40.0, (s["x"] + s["w"]) / 40.0
        s["z1"], s["z0"] = -s["y"] / 40.0, -(s["y"] + s["h"]) / 40.0
        x0, x1, z0, z1 = s["x0"], s["x1"], s["z0"], s["z1"]
        if k == "side_wall":
            side.side_wall(b, s)
        elif k == "street":
            cw.street3d(b, x0, x1, back=SF + 0.9)
        elif k == "hall_floor":
            b.box(x0, x1, -1.5, 6.0, z0, z1, C["concrete"], "tex_slab")
            strip(b, "hazard_edge", x0, x1, z1 - 0.5, z1 - 0.02, -1.52, scale=depth_scale(-1.52), col=(0.7, 0.66, 0.62))
        elif k == "gantry":
            deck(b, x0, x1, z1, wall=4.4)
        elif k == "rung":
            rung(b, x0, x1, z1)
        elif k == "chimney":
            b.box(x0, x1, -1.0, 3.4, z0, z1, SOOT_LT, "tex_brick")
            for z in (z0, (z0 + z1) / 2, z1 - 0.3):
                b.box(x0 - 0.08, x1 + 0.08, -1.08, 3.4, z, z + 0.3, C["steel_dk"], "tex_metal")
        elif k == "crown":
            b.box(x0, x1, -0.6, 3.2, z1 - 0.34, z1 - 0.07, SOOT_LT, "tex_brick")
            b.box(x0 - 0.03, x1 + 0.03, -0.66, 3.2, z1 - 0.07, z1, (0.46, 0.41, 0.41), "tex_slab", grime=0.02)
            strip(b, "parapet_a", x0, x1, z1 - 0.05, z1 + 0.9, 1.5, scale=depth_scale(1.5), col=(0.7, 0.62, 0.62))
        elif k in ("drain_floor", "sump_floor"):
            b.box(x0, x1, -1.4, 4.4, z0, z1, C["concrete"], "tex_tunnel_tiles")
            b.box(x0, x1, -1.44, 0.6, z1 - 0.1, z1, (0.3, 0.35, 0.37), "tex_slab", grime=0.02)
            b.box(x0, x1, 0.9, 3.0, z1 - 0.02, z1 + 0.03, hexcol("2e6a70"), "lit", grime=0)  # the channel, still running
            for x in (x0 + 0.7, x1 - 2.2):
                b.box(x, x + 1.4, 1.5, 1.62, z1 + 0.03, z1 + 0.04, tuple(v * 0.45 for v in hexcol("7fd8d8")), "neon")
        elif k == "grating":
            cw.catwalk3d(b, x0, x1, z1, tunnel=True)
        elif k == "roof_deck":
            b.box(x0, x1, -0.55, 8.0, z1 - 0.5, z1 - 0.07, C["plaster_pu"], "tex_concrete")
            b.box(x0 - 0.1, x1 + 0.1, -0.6, 8.0, z1 - 0.07, z1, (0.44, 0.42, 0.48), "tex_slab", grime=0.02)
            strip(b, "parapet_a", x0 + 0.1, x1 - 0.1, z1 - 0.05, z1 + 0.9, 3.2, scale=depth_scale(3.2), col=(0.66, 0.64, 0.72))
        else:
            cw.detailed_solid(b, s, -1000.0, 1000.0)


# ---------------------------------------------------------------- pieces

def door_at(b, cx, z, y, lamp, w=1.4, h=2.35, col=WOOD, tex="tex_planks_dark", shut=True):
    b.box(cx - w / 2 - 0.16, cx + w / 2 + 0.16, y - 0.16, y + 0.1, z, z + h + 0.18, C["concrete_dk"], "tex_concrete")
    b.box(cx - w / 2, cx + w / 2, y - 0.2, y + 0.02, z, z + h, col if shut else C["black"], tex if shut else "lit", grime=0)
    b.box(cx - 0.24, cx + 0.24, y - 0.34, y - 0.18, z + h + 0.24, z + h + 0.32, hexcol(lamp), "neon")
    b.lamp(cx, y - 1.1, z + h - 0.2, lamp, 5.0, 1.3)
    if not shut:  # a shut door is only for show
        cw.doorstep(b, cx, y - 0.2, z, w)


def wall_lamp(b, x, z, y, col, energy=1.3, rng=7.0):
    b.box(x - 0.2, x + 0.2, y - 0.34, y, z + 0.36, z + 0.46, C["steel_dk"])
    b.box(x - 0.15, x + 0.15, y - 0.3, y - 0.04, z + 0.29, z + 0.36, hexcol(col), "neon")
    b.lamp(x, -0.5, z, col, rng, energy)


def furnace(b, cx, y, lit):
    """A firebox door big enough to stand in."""
    b.box(cx - 2.1, cx + 2.1, y - 0.7, y, 0.0, 4.4, SOOT_LT, "tex_brick")
    b.box(cx - 2.25, cx + 2.25, y - 0.84, y, 4.4, 4.75, C["steel_dk"], "tex_metal")
    cw.arch_rib(b, cx, 0.6, 1.5, 3.1, y - 0.72)
    b.box(cx - 1.25, cx + 1.25, y - 0.76, y - 0.7, 0.6, 2.7, C["black"], "lit", grime=0)
    if lit:  # coals heaped behind the bars, with flames standing on them
        r = random.Random(int(cx * 10))
        for i in range(16):
            x, s = cx + r.uniform(-1.0, 1.0), r.uniform(0.1, 0.2)
            b.taper(x, y - 0.8, 0.6, 0.6 + s * 1.5, s, 0.02, s * 0.4, 0.02, hexcol(r.choice(("7a1e10", "b8380f", "e2681c"))), "neon")
        for tall, wide, col, yy in ((1.35, 0.3, "b8300e", 0.79), (1.0, 0.22, "f0701e", 0.81), (0.6, 0.13, "ffc860", 0.83)):
            for i in range(5):
                x = cx - 0.82 + i * 0.41 + r.uniform(-0.06, 0.06)
                h, lean = tall * r.uniform(0.65, 1.15), r.uniform(-0.12, 0.12)
                mid = 0.75 + h * 0.4
                b.hull([(x - wide * 0.6, y - yy, 0.7), (x + wide * 0.6, y - yy, 0.7), (x - wide, y - yy, mid - 0.1), (x + wide, y - yy, mid - 0.1), (x + lean, y - yy, 0.75 + h),
                        (x - wide * 0.6, y - yy + 0.01, 0.7), (x + wide * 0.6, y - yy + 0.01, 0.7), (x - wide, y - yy + 0.01, mid - 0.1), (x + wide, y - yy + 0.01, mid - 0.1), (x + lean, y - yy + 0.01, 0.75 + h)],
                       hexcol(col), "neon")
    for i in range(6):  # the grate itself
        x = cx - 1.1 + i * 0.44
        b.box(x - 0.04, x + 0.04, y - 0.92, y - 0.85, 0.6, 2.7, C["steel_dk"])
    if lit:
        b.lamp(cx, y - 2.0, 1.5, EMBER, 7.5, 2.2)


def big_pipe(b, x0, x1, y, z, r, col, axis="x"):
    if axis == "x":
        b.cyl(((x0 + x1) / 2, y, z), r, x1 - x0, "x", col, 12, "tex_metal")
        x = x0 + 1.0
        while x < x1:
            b.cyl((x, y, z), r * 1.14, 0.16, "x", C["steel_dk"], 12)
            x += 3.2


def riser(b, x, y, z0, z1, r, col):
    b.cyl((x, y, (z0 + z1) / 2), r, z1 - z0, "z", col, 12, "tex_metal")
    z = z0 + 1.0
    while z < z1:
        b.cyl((x, y, z), r * 1.16, 0.18, "z", C["steel_dk"], 12)
        z += 4.0


def outfall(b, cx, z, y, r, drop):
    """A storm pipe let into the wall, still pouring."""
    b.cyl((cx, y - 0.25, z), r * 1.18, 0.6, "y", C["concrete"], 16, "tex_slab")
    b.cyl((cx, y - 0.58, z), r, 0.08, "y", C["black"], 16)
    for i, (dx, w, c) in enumerate(((-0.3, 0.32, "3a8088"), (0.08, 0.36, "58a8ac"), (0.4, 0.2, "3a8088"))):
        b.box(cx + dx * r - w / 2, cx + dx * r + w / 2, y - 0.72 - i * 0.02, y - 0.66, z - drop, z - r * 0.55, hexcol(c), "lit", grime=0)
    b.box(cx - r, cx + r, y - 1.1, y - 0.4, z - drop, z - drop + 0.06, hexcol("9fe0e0"), "neon")


# ---------------------------------------------------------------- the areas

def cinder_stack(b, w):
    """The dead incinerator: furnace hall, the inside of the flue, the rim."""
    back = 4.6
    hall = 22.0
    b.box(-1.0, w + 1, back, back + 1.0, 0.0, hall, SOOT_LT, "tex_brick")
    for z in (6.4, 12.4, 18.4):
        b.box(-1.0, w + 1, back - 0.3, back, z, z + 0.5, C["steel_dk"], "tex_metal")
        strip(b, "pipe_run", 0.0, w, z - 1.7, z - 0.3, back - 0.1, scale=depth_scale(back))
    for x in (4.6, 13.2, 21.8, 30.6, 39.2, 47.0):  # stanchions
        b.box(x - 0.35, x + 0.35, back - 0.8, back, 0.0, hall, C["steel_dk"], "tex_plat_beam")
    for i, x in enumerate((8.8, 17.4, 26.2, 34.8)):
        furnace(b, x, back - 0.05, i in (1, 2))
    big_pipe(b, 0.0, w, 3.4, 8.8, 0.55, hexcol("7a5a48"))
    big_pipe(b, 0.0, w, 3.7, 14.8, 0.4, hexcol("5a6268"))
    for x in (2.2, 43.0):
        riser(b, x, 3.6, 0.0, hall, 0.5, hexcol("7a5a48"))
    # a coal conveyor that stopped mid-shift
    b.hull([(36.8, 2.0, 0.6), (48.8, 2.0, 5.2), (48.8, 3.4, 5.2), (36.8, 3.4, 0.6), (36.8, 2.0, 0.9), (48.8, 2.0, 5.5), (48.8, 3.4, 5.5), (36.8, 3.4, 0.9)], C["steel_dk"], "tex_metal")
    r = random.Random(4)
    for i in range(26):
        t = r.random()
        s = r.uniform(0.12, 0.3)
        b.taper(37.2 + t * 11.2, r.uniform(2.2, 3.2), 0.95 + t * 4.55, 0.95 + t * 4.55 + s, s, s, s * 0.5, s * 0.5, hexcol("221c22"))
    for x, s in ((44.8, 1.3), (46.6, 0.9), (31.4, 0.7)):
        b.taper(x, 2.6, 0.0, s, s * 1.5, s, s * 0.3, s * 0.3, hexcol("221c22"), "tex_rock")
    hub.lockers(b, 5.8, back - 1.2, 0.0)
    side.doorway(b, 2.25, 2.2, col=C["steel_dk"], tex="tex_metal", lamp="ff9a3c")
    door_at(b, 47.5, 0.0, 2.2, "ff9a3c", col=C["steel_dk"], tex="tex_metal", shut=False)
    for x, p in ((13.0, "warn_wall"), (39.6, "panel_valve"), (22.0, "panel_ctrl")):
        place(b, p, x, 1.0, back - 0.86)
    for x, z, c in ((5.0, 3.2, "ffb070"), (12.6, 3.4, "ffb070"), (22.0, 4.8, COOL), (31.0, 3.0, "ffb070"), (41.0, 3.0, "ffb070"), (47.0, 4.4, COOL),
                    (17.0, 6.6, "ffb070"), (28.0, 8.6, COOL), (33.0, 11.4, "ffb070"), (38.5, 14.4, COOL), (44.0, 15.6, "ffb070"),
                    (31.0, 18.2, "ffb070"), (21.0, 20.4, "ffb070"), (12.0, 18.0, COOL), (8.0, 10.0, EMBER)):
        wall_lamp(b, x, z, back - 0.3, c)
    # --- the flue: a round shaft seen from inside, so its wall darkens to the edges
    z0, z1 = hall, 42.9
    for i in range(10):
        a0, a1 = math.pi * i / 10, math.pi * (i + 1) / 10
        xa, xb = 25.0 - 9.2 * math.cos(a0), 25.0 - 9.2 * math.cos(a1)
        ya, yb = 1.4 + 2.6 * math.sin(a0), 1.4 + 2.6 * math.sin(a1)
        k = 0.55 + 0.45 * math.sin((a0 + a1) / 2)
        b.hull([(xa, ya, z0), (xb, yb, z0), (xb, yb + 0.4, z0), (xa, ya + 0.4, z0), (xa, ya, z1), (xb, yb, z1), (xb, yb + 0.4, z1), (xa, ya + 0.4, z1)],
               tuple(v * k for v in SOOT_LT), "tex_brick")
        for z in (24.6, 29.6, 34.6, 39.6):
            b.hull([(xa, ya - 0.1, z), (xb, yb - 0.1, z), (xb, yb, z), (xa, ya, z), (xa, ya - 0.1, z + 0.35), (xb, yb - 0.1, z + 0.35), (xb, yb, z + 0.35), (xa, ya, z + 0.35)], C["steel_dk"], "tex_metal")
    strip(b, "ladder_long", 28.0, 29.0, z0, z1, 3.4, scale=depth_scale(3.4))
    for x, z, c in ((19.0, 24.6, EMBER), (28.6, 26.6, "ffb070"), (32.0, 29.6, EMBER), (20.0, 31.0, COOL), (26.0, 33.0, "ffb070"), (19.5, 37.0, "ffb070"), (29.5, 39.6, COOL), (23.0, 41.4, COOL)):
        wall_lamp(b, x, z, 3.6, c, 1.5)
    # outside it: the city, a long way down
    for x0, x1 in ((-20.0, 15.6), (34.4, 72.0)):
        for i in range(3):  # guy ropes and bracing
            z = 25.0 + i * 6.0
            b.box(max(x0, 0.0), min(x1, w), 2.0, 2.16, z, z + 0.16, C["steel_dk"])
    r = random.Random(12)
    for y, lo, hi, uv, col, tex in ((26.0, 16, 30, 0.36, C["plaster_pu"], "tex_city_tenement"), (52.0, 26, 42, 0.24, C["far"], "tex_city_megatower")):
        x = -50.0
        while x < 110.0:
            bw = r.uniform(5, 10)
            b.box(x, x + bw, y, y + 6, 6.0, r.uniform(lo, hi), col, tex, uv_scale=uv)
            x += bw + r.uniform(0.4, 3.0)
    cw.archon_spire(b, 41.0, 60.0, base=10.0, height=62.0, w0=4.4)
    # the rim
    z = 42.9
    for x in (9.0, 16.0, 33.6, 40.9):
        b.box(x - 0.05, x + 0.05, 2.6, 2.7, z, z + 2.6, C["steel_dk"])
        b.box(x - 0.14, x + 0.14, 2.5, 2.8, z + 2.6, z + 2.84, hexcol("ff4a3a"), "neon")
        b.lamp(x, 1.4, z + 2.3, "ff5a48", 6.0, 1.2)
    big_pipe(b, 16.0, 25.0, 2.0, z + 0.5, 0.3, hexcol("8a6a48"))
    door_at(b, 40.0, z, 2.4, "ff9a3c", col=C["steel_dk"], tex="tex_metal", shut=False)
    for x, c in ((12.0, COOL), (20.0, "ffb070"), (25.0, "ffd8a0"), (30.0, COOL), (37.0, "ffb070")):
        b.lamp(x, -1.4, z + 2.6, c, 8.0, 1.4)


def downworks(b, w):
    """Storm drains, five floors of them, and the sump at the bottom."""
    back = 4.4
    top = 52.5
    b.box(-1.0, w + 1, back, back + 1.0, 24.0, top, C["concrete"], "tex_tunnel_tiles")
    b.box(-1.0, w + 1, back, back + 1.0, 0.0, 24.0, hexcol("5c6a70"), "tex_rock")
    b.box(-1.0, w + 1, -1.4, back + 1, top, top + 1.0, C["concrete_dk"], "tex_slab")
    floors = (45.0, 37.5, 30.0, 22.5, 15.0)
    # each floor has a hole to drop through, so every arch is put where both its feet land
    arches = ((11.0, 27.5, 39.0), (11.0, 22.5, 32.0), (17.0, 28.2, 39.0), (6.0, 17.0, 28.0), (21.2, 32.4))
    for z, ribs in zip(floors, arches):
        strip(b, "tunnel_cables", 0.0, w, z + 4.2, z + 5.9, back - 0.08, scale=depth_scale(back))
        for x in ribs:
            cw.arch_rib(b, x, z, 5.2, 6.2, back - 0.05)
    big_pipe(b, 0.0, w, 3.6, 43.2, 0.5, hexcol("4f6a6a"))
    big_pipe(b, 0.0, w, 3.6, 28.2, 0.45, hexcol("6a5a4a"))
    riser(b, 43.6, 3.4, 0.0, top, 0.6, hexcol("4f6a6a"))
    riser(b, 0.7, 3.4, 0.0, 44.0, 0.45, hexcol("6a5a4a"))
    for cx, z, r, d in ((15.6, 49.0, 1.1, 3.9), (31.0, 41.4, 1.2, 3.8), (7.2, 34.6, 1.2, 12.0), (36.9, 27.0, 1.1, 11.9), (18.0, 19.0, 1.3, 3.9), (9.0, 8.4, 1.7, 8.2), (34.0, 9.2, 1.9, 9.0), (22.0, 11.0, 1.3, 10.8)):
        outfall(b, cx, z, back, r, d)
    # the shaft of daylight you came in by, and Wick's corner
    side_z = 45.0
    door_at(b, 2.25, side_z, 2.4, "ffc46b", col=C["steel_dk"], tex="tex_metal", shut=False)
    b.box(8.4, 12.6, 2.6, 3.8, side_z, side_z + 0.45, WOOD, "tex_planks")
    b.box(8.5, 11.4, 2.65, 3.75, side_z + 0.45, side_z + 0.62, hexcol("8a4a4a"), "tex_quilt")
    for i, c in enumerate(("58a8a0", "7ab870", "a8c0d0", "58a8a0")):
        hub.bottle(b, 11.7 + i * 0.22, 2.9 + (i % 2) * 0.3, side_z + 0.45, hexcol(c))
    paper_lantern(b, 9.2, 2.0, side_z + 3.4, "ffc070", r=0.22, drop=0.5)
    sagging(b, 5.6, 14.0, 2.2, side_z + 3.9, 0.3)
    # high water marks: a line for each bad year
    for i, z in enumerate((0.7, 1.3, 1.7, 2.6, 3.4)):
        b.box(13.2, 15.0 - (i % 2) * 0.4, back - 0.05, back - 0.02, side_z + z, side_z + z + 0.05, hexcol("d8d0b8" if i < 4 else "e86a5a"))
    for z, xs in zip(floors, ((7.0, 17.0, 26.0, 37.0), (10.0, 20.0, 30.0, 41.0), (4.0, 14.0, 25.0, 37.0), (14.0, 24.0, 34.0, 42.0), (4.0, 13.0, 23.0, 35.0))):
        for i, x in enumerate(xs):
            wall_lamp(b, x, z + 2.8, back, AQUA if i % 2 else "ffc890", 1.35)
    for x, p, z in ((28.0, "warn_wall", 45.9), (6.0, "graffiti_b", 30.6), (30.0, "panel_valve", 23.4), (20.0, "leak_wall", 38.2), (27.0, "leak_wall", 15.6)):
        place(b, p, x, z, back - 0.06)
    # the sump: black water, scrap in heaps, the Dredger's work lights
    b.box(0.0, w, 0.7, back, 0.0, 0.04, hexcol("1e4a52"), "lit", grime=0)
    r = random.Random(7)
    for i in range(16):
        x = r.uniform(1, w - 2)
        b.box(x, x + r.uniform(0.6, 1.8), 1.0 + r.random() * 2.6, 1.06 + r.random() * 2.6 + 0.03, 0.04, 0.05, tuple(v * 0.45 for v in hexcol("6fc8c8")), "neon")
    for i in range(6):
        cw.ref_props.rubble_heap(b, 10.0 + i * 5.4, 1.6 - (i % 2) * 0.7, 0.0, 2.2, i)
    for i in range(34):  # shoes, bags, boxes: what the water brought
        x = 24.0 + r.gauss(0, 1.6)
        s = r.uniform(0.14, 0.34)
        z = max(0.0, 1.5 - abs(x - 24.0) * 0.7) * r.random()
        b.box(x, x + s, 2.0 + r.random(), 2.3 + r.random(), z, z + s * 0.7, hexcol(r.choice(("7a4a3a", "4a5a7a", "8a7a5a", "5a3a4a", "a89a88"))), "lit")
    for x, c in ((5.0, "ffc890"), (13.0, AQUA), (19.0, "ff8a50"), (25.0, "ffc890"), (31.0, "ff8a50"), (38.0, AQUA), (42.5, "ffc890")):
        b.lamp(x, -1.0, 3.4, c, 8.5, 1.6)
        cw.bulkhead_lamp(b, x, back, 5.66, hexcol(c))
        b.lamp(x, 2.4, 5.0, c, 7.0, 1.0)
    door_at(b, 2.5, 0.0, 2.4, "ffc46b", col=C["steel_dk"], tex="tex_metal", shut=False)


def kiln_heights(b, w):
    """Two blocks of flats facing each other over a lane, and a roof garden."""
    y = 2.4
    roof = 42.5
    for x0, x1, col, tex, seed in ((-2.0, 20.0, C["brick_dk"], "tex_brick", 1), (26.6, w + 2, C["plaster"], "tex_concrete", 2)):
        b.box(x0, x1, y, y + 7.0, 0.0, roof - 0.5, col, tex)
        for f in range(1, 9):
            z = f * 4.72
            b.box(x0, x1, y - 0.14, y, z - 0.12, z + 0.1, C["concrete_dk"], "tex_concrete")
        cw.detailed_windows(b, x0 + 2.6, x1 - 0.8, 4.6, roof - 1.4, y, 0.36)
    b.box(0.0, w, SF + 0.9, 12.0, -0.4, -0.02, C["sidewalk"], "tex_paving")
    side.alley_mouth(b, 2.25)
    # ground floor: the lobby, the dead lift, letterboxes
    b.box(6.0, 13.6, y - 0.4, y, 0.0, 3.2, C["concrete_dk"], "tex_concrete")
    b.box(5.8, 13.8, y - 0.9, y, 3.2, 3.42, C["concrete"], "tex_slab")
    b.box(11.4, 13.0, y - 0.46, y - 0.4, 0.0, 2.6, C["steel"], "tex_plate")
    b.box(12.18, 12.22, y - 0.48, y - 0.46, 0.0, 2.6, C["black"])
    strip(b, "hazard_edge", 11.3, 13.1, 1.2, 1.5, y - 0.5, scale=depth_scale(y))
    for i in range(12):
        x, z = 9.0 + (i % 4) * 0.5, 0.9 + (i // 4) * 0.4
        b.box(x, x + 0.44, y - 0.52, y - 0.4, z, z + 0.34, hexcol(("8a6a4a", "7a5a42")[(i + i // 4) % 2]))
        b.box(x + 0.1, x + 0.34, y - 0.54, y - 0.52, z + 0.2, z + 0.24, C["black"])
    cw.shutter_bays(b, 28.0, 44.0, ("shutter_2", "shutter_4", "shutter_1"), y=y)
    for x, p in ((15.6, "trash_can"), (25.0, "crates"), (45.0, "crates")):
        cw.prop_card(b, p, x, y=0.35, back=WOOD)
    hub.bicycle(b, 17.6, 0.6, 0.0)
    # numbered doors along the walkways
    for cx, z, c in ((34.0, 7.05, "ffc070"), (15.0, 21.6, "ffc070"), (41.5, 31.6, "ffd890")):
        door_at(b, cx, z, y, c, col=hexcol({34.0: "7a4038", 15.0: "35506a", 41.5: "3f6a4c"}[cx]), tex="tex_planks_dark")
    # washing and bunting from block to block
    for i, z in enumerate((8.6, 13.0, 17.0, 24.6, 28.0, 38.6)):
        pts = sagging(b, 18.0 - i % 2, 28.6 + i % 3, 1.7, z, 0.5, n=10, col=hub.CREAM)
        for k in range(1, 10):
            if (k * 3 + i) % 4 == 0:
                continue
            px, _, pz = pts[k]
            cw_, ch = ((0.5, 0.95), (0.62, 0.6), (0.36, 0.75), (0.8, 1.05))[(k + i) % 4]
            b.box(px - cw_ / 2, px + cw_ / 2, 1.69, 1.72, pz - ch, pz, hexcol(("c8c0b0", "7a4a5a", "4a6a8a", "a8854a", "8aa0a0")[(k * 2 + i) % 5]))
    for x, z, c in ((8.0, 3.8, "ffb070"), (22.0, 3.4, COOL), (31.0, 4.2, "ffb070"), (42.0, 4.0, COOL), (12.0, 7.4, COOL), (24.0, 7.6, "ffb070"), (40.0, 11.0, "ffb070"),
                    (43.0, 15.0, COOL), (34.0, 19.4, "ffb070"), (25.0, 21.4, COOL), (10.0, 23.0, "ffb070"), (4.0, 26.4, COOL), (12.0, 28.4, "ffb070"),
                    (20.0, 30.0, COOL), (30.0, 31.0, "ffb070"), (36.0, 35.4, COOL), (29.0, 36.8, "ffb070"), (18.0, 39.0, "ffb070"), (8.0, 38.0, COOL), (44.0, 37.0, "ffb070")):
        wall_lamp(b, x, z, y, c)
    # --- the roof garden
    z = roof
    r = random.Random(3)
    for x0, x1 in ((2.6, 6.2), (7.6, 11.2), (28.0, 32.4), (34.0, 38.4)):
        b.box(x0, x1, 1.0, 2.0, z, z + 0.5, WOOD, "tex_planks")
        b.box(x0 + 0.06, x1 - 0.06, 1.06, 1.94, z + 0.5, z + 0.54, hexcol("3a2a22"))
        x = x0 + 0.35
        while x < x1 - 0.2:
            h = r.uniform(1.0, 1.6)
            b.box(x - 0.02, x + 0.02, 1.48, 1.52, z + 0.5, z + 0.5 + h, WOOD_LT)
            for k in range(7):
                ox, oy, oz = r.uniform(-0.24, 0.24), r.uniform(-0.3, 0.3), r.uniform(0.1, h)
                s = r.uniform(0.12, 0.22)
                b.taper(x + ox, 1.5 + oy, z + 0.5 + oz, z + 0.5 + oz + s, s, s, s * 0.4, s * 0.4, hexcol(r.choice(("4a8a4a", "3a7040", "6aa050"))))
            for k in range(3):
                b.gem((x + r.uniform(-0.22, 0.22), 1.2, z + 0.7 + r.random() * h * 0.7), 0.08, 0.14, hexcol(r.choice(("e8452e", "e8452e", "e8a03a"))))
            x += 0.62
    cw.water_tank(b, 41.6, z, y=3.4)
    for x in (24.0, 26.4):  # rain butts
        b.cyl((x, 1.6, z + 0.6), 0.42, 1.2, "z", hexcol("3a6a8a"), 12, "tex_metal")
        b.box(x - 0.3, x + 0.3, 1.3, 1.9, z + 1.2, z + 1.22, hexcol("6fb8d0"), "neon")
    b.box(43.6, 47.0, 2.2, 5.0, z, z + 3.2, C["concrete"], "tex_concrete")
    b.box(43.4, 47.2, 2.0, 5.2, z + 3.2, z + 3.42, C["concrete_dk"], "tex_slab")
    door_at(b, 45.0, z, 2.2, "ffc46b", col=C["steel_dk"], tex="tex_metal", shut=False)
    for x0, x1 in ((1.0, 11.5), (23.0, 33.5), (33.5, 43.0)):
        pts = sagging(b, x0, x1, 1.2, z + 3.4, 0.4, n=8)
        for i in range(1, 8, 2):
            paper_lantern(b, pts[i][0], 1.2, pts[i][2], "ffb060", r=0.16, light=i == 3, drop=0.12)
    for x, c in ((4.0, COOL), (10.0, "ffb878"), (20.0, COOL), (26.0, "ffb878"), (32.0, COOL), (38.0, "ffb878"), (45.0, COOL)):
        b.lamp(x, -1.4, z + 2.4, c, 8.0, 1.35)
    r = random.Random(21)
    for yy, lo, hi, uv, col, tex in ((22.0, 24, 40, 0.36, C["plaster_pu"], "tex_city_tenement"), (46.0, 38, 58, 0.24, C["far"], "tex_city_megatower")):
        x = -44.0
        while x < 100.0:
            bw = r.uniform(5, 10)
            b.box(x, x + bw, yy, yy + 6, -4.0, r.uniform(lo, hi), col, tex, uv_scale=uv)
            x += bw + r.uniform(0.4, 3.0)
    # the Stack on the skyline, with its beacons: that's how high you've been
    b.cyl((14.0, 34.0, 28.0), 2.6, 60.0, "z", SOOT, 14, "tex_brick")
    b.box(11.6, 16.4, 31.0, 31.2, 57.0, 57.4, hexcol("ff4a3a"), "neon")


AREAS = {"cinder_stack": cinder_stack, "downworks": downworks, "kiln_heights": kiln_heights}


def main():
    side.load_pieces()
    with open(LAYOUT) as f:
        layout = json.load(f)
    cw.clear_scene()
    mats = cw.make_materials()
    root = bpy.data.objects.new("CinderHeightsSet", None)
    bpy.context.scene.collection.objects.link(root)
    objs = []
    for area in layout["side_areas"]:
        ax, ay, aw, ah = area["x"], area["y"], area["w"], area["h"]
        mine = [dict(s) for s in layout["solids"] if ax - 40 <= s["x"] <= ax + aw and ay - 80 <= s["y"] <= ay + ah]
        ground = max(s["y"] for s in mine)
        for s in mine:
            s["x"] -= ax
            s["y"] -= ground
        node = bpy.data.objects.new(area["id"], None)
        node.location = (ax / 40.0, 0.0, -ground / 40.0)
        node.parent = root
        bpy.context.scene.collection.objects.link(node)
        b = Builder(area["id"])
        solids(b, mine)
        AREAS[area["id"]](b, aw / 40.0)
        objs += b.to_objects(mats, node)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    cw.export_glb(OUT)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, "cinder_heights_set.blend"), compress=True)
    print(f"set: {len([o for o in objs if o.type == 'MESH'])} meshes, {tris} triangles, "
          f"{len([o for o in objs if o.type == 'EMPTY'])} lamps")


if __name__ == "__main__":
    main()
