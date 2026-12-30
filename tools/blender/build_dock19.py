#!/usr/bin/env python3
"""Build the Dock 19 3D set from levels/dock19/layout.json.

    blender --background --python tools/blender/build_dock19.py

Writes assets/3d/dock19/dock19_set.glb and an editable
art_source/blender/dock19_set.blend. The drawing helpers are shared with
build_ward7.py (place, row, edge and sign keep every picture at one scale) and
build_cinder_ward.py. The harbour pieces below (quay, water, portal_crane,
floodlight, moored ships...) are used by the four Dock 19 districts too.
Textures come from assets/textures/dock19/ first, then Ward-7's, then Cinder's.

What makes it Dock 19: black water you can always see, cold steel, and orange
fire. The water is at SEA, below every quay, and runs back to the skyline.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import C, X, Z, hexcol  # noqa: E402
from build_ward7 import (AMBER, BRIGHT, COLD, COOL, DIM, GRATE, RED, STEEL, WARM,  # noqa: E402
                         catwalk, door_x, edge, keep_doors_clear, mast, place, row, sign, tall)

ROOT = cw.ROOT
OUT_DIR = os.path.join(ROOT, "assets", "3d", "dock19")
SEA = -2.4  # height of the water, in metres
FIRE, SODIUM, TEAL = "ff7a30", "ffb060", "5fe0e8"
WOOD = (0.46, 0.36, 0.28)
FRONT = -0.6  # the quay's edge, just ahead of the hero's line

cw.piece_size("ac_1")
with open(os.path.join(ROOT, "assets", "textures", "dock19", "pieces.json")) as _f:
    cw._PIECES.update(json.load(_f))


# ---------------------------------------------------------------- harbour pieces


def work_lamp(b, x, z, col):
    """A plain dock lamp, until Dock 19's own model is in."""
    b.box(x - 0.05, x + 0.05, 1.1, 1.2, z, z + 2.9, C["steel_dk"])
    b.box(x - 0.35, x + 0.35, 0.9, 1.15, z + 2.75, z + 2.95, C["steel_dk"])
    b.box(x - 0.3, x + 0.3, 0.88, 0.92, z + 2.78, z + 2.92, hexcol(col), "neon")
    b.lamp(x, -0.4, z + 2.3, col, 6.5, 1.1)


CARGO = (0.95, 0.88, 0.84)  # crates and drums, bright enough to read as solid


def bar(b, x0, z0, x1, z1, y, t, col=STEEL, mat="tex_metal", d=None):
    """A straight steel bar between two points, at any angle, at depth y."""
    dx, dz = x1 - x0, z1 - z0
    n = max((dx * dx + dz * dz) ** 0.5, 0.001)
    px, pz = -dz / n * t / 2, dx / n * t / 2
    d = d or t
    a, c = (x0 - px, z0 - pz), (x0 + px, z0 + pz)
    e, f = (x1 + px, z1 + pz), (x1 - px, z1 - pz)
    # corners: bottom ring at the front/back, wound so the faces point outward
    b.hull([(a[0], y, a[1]), (f[0], y, f[1]), (f[0], y + d, f[1]), (a[0], y + d, a[1]),
            (c[0], y, c[1]), (e[0], y, e[1]), (e[0], y + d, e[1]), (c[0], y + d, c[1])], col, mat)


def drum(b, x, y, z0, z1, r0, r1, col, mat, segs=16):
    """An upright round wall with its texture on (cw's cyl has plain colour).
    r0 and r1 are the radius at the bottom and the top."""
    for i in range(segs):
        a, c = (2 * math.pi * (i + k) / segs for k in (0, 1))
        if math.sin(a) > 0.4 and math.sin(c) > 0.4:
            continue  # round the back, never seen
        ring = [(x + r * math.cos(t), y + r * math.sin(t), z) for z, big in ((z0, r0), (z1, r1))
                for r, t in ((big, a), (big, c), (big * 0.5, c), (big * 0.5, a))]
        b.hull(ring, col, mat)


def sea(b, x0, x1, dry=()):
    """Black water from under the player's feet out to the horizon. dry is a
    list of (x0, x1, y0) stretches where the near water starts only behind y0,
    so the inside of a ship is not flooded."""
    cuts = [x0, x1] + [v for d in dry for v in d[:2]]
    x = x0
    while x < x1:
        w = min([16.0, x1 - x] + [c - x for c in cuts if c > x + 0.01])
        near = max([-9.0] + [d[2] for d in dry if d[0] <= x + 0.01 < d[1]])
        b.box(x, x + w, near, 14.0, SEA - 0.3, SEA, (0.34, 0.34, 0.38), "tex_water", grime=0.0)
        x += w
    b.box(x0 - 60.0, x1 + 60.0, 14.0, 60.0, SEA - 0.3, SEA, (0.32, 0.31, 0.36), "tex_water", grime=0.0, uv_scale=0.5)
    b.box(x0 - 120.0, x1 + 120.0, 60.0, 190.0, SEA - 0.3, SEA, (0.28, 0.26, 0.31), "tex_water", grime=0.0, uv_scale=0.2)


def streak(b, x, y, col, w=0.5):
    """A light's reflection, broken into strokes on the water."""
    r = random.Random(int(x * 31 + y * 7))
    c = tuple(v * 0.55 for v in hexcol(col))
    for i in range(9):
        yy = y - 0.5 - i * (y + 5.0) / 12.0
        ww = w * r.uniform(0.5, 1.5) * (1.0 - i * 0.06)
        ox = r.uniform(-0.3, 0.3)
        b.box(x + ox - ww, x + ox + ww, yy, yy + 0.12 + 0.02 * y, SEA, SEA + 0.02, c, "neon")


def quay(b, x0, x1, back, burnt=False, face=True):
    """Concrete quay: slabs, a striped kerb, blocks down to the water."""
    tint = WARM if burnt else BRIGHT
    b.box(x0, x1, FRONT, back, -0.12, 0.0, tint, "tex_quay_slab")
    if face:
        b.box(x0, x1, FRONT, back, SEA - 1.5, -0.12, BRIGHT, "tex_quay_face")
    b.box(x0, x1, FRONT - 0.1, FRONT + 0.02, -0.34, 0.0, GRATE, "tex_plat_beam")
    edge(b, "hazard_edge", x0, x1, -0.32, -0.02, FRONT - 0.12)
    x = x0 + 2.2
    while x < x1 - 1.0:
        place(b, "tyre", x, -1.55, FRONT - 0.14)
        x += 5.4
    x = x0 + 3.4
    i = 0
    while x < x1 - 1.0:  # lamps set in the wall, so the lower screen is never a black block
        c = FIRE if burnt and i % 2 else SODIUM
        b.box(x - 0.2, x + 0.2, FRONT - 0.2, FRONT - 0.1, -0.62, -0.5, hexcol(c), "neon")
        b.lamp(x, FRONT - 1.3, -1.0, c, 5.0, 1.1)
        x += 6.2
        i += 1


def bollards(b, x0, x1, y, step=6.0, z=0.0):
    x = x0
    while x < x1:
        place(b, "bollard", x, z, y, col=STEEL)
        x += step


def floodlight(b, x, y=2.6, col=SODIUM, h=2):
    """A dock floodlight on a lattice mast."""
    z = h * 4.0 * cw.depth_scale(y)
    mast(b, x, 0.0, z, y)
    b.box(x - 1.1, x + 1.1, y - 0.2, y + 0.5, z - 0.1, z + 0.1, BRIGHT, "tex_plat_beam")
    place(b, "flood_head", x, z + 0.1, y - 0.25, mode="glow")
    b.lamp(x, y - 2.6, z - 0.6, col, 9.0, 1.7)
    b.lamp(x, 0.0, 2.2, col, 6.0, 0.9)


def stack(b, x0, z0, y, cols, lamps=True):
    """A pile of containers behind the quay. cols = one string per column, a
    letter per container from the ground up (b, g, o, r)."""
    names = {"b": "tex_container_blue", "g": "tex_container_green", "o": "tex_container_orange", "r": "tex_container_red"}
    w, h, x = 5.8, 2.5, x0
    for i, column in enumerate(cols):
        for j, c in enumerate(column):
            ox = ((i * 3 + j * 5) % 5 - 2) * 0.06
            b.box(x + ox, x + ox + w, y, y + 4.6, z0 + j * h, z0 + (j + 1) * h - 0.05, (BRIGHT, WARM, COOL)[(i + j) % 3], names[c])
            for px in (x + ox, x + ox + w - 0.16):
                b.box(px, px + 0.16, y - 0.05, y, z0 + j * h, z0 + (j + 1) * h - 0.05, C["steel_dk"], "tex_metal")
        if lamps:
            b.lamp(x + w / 2, y - 2.2, z0 + 1.8, SODIUM if i % 2 else FIRE, 6.5, 1.2)
        x += w + 0.25
    return x


def portal_crane(b, x, y, s=1.0, col=(0.62, 0.44, 0.38), left=False, lit=True):
    """A ship-to-shore crane: four legs, a boom out over the water, stays."""
    m = "tex_wall_rust"
    f = -1.0 if left else 1.0

    def px(v):
        return x + v * f * s

    z0, zb, top = 0.0, 11.0 * s, 17.5 * s
    for yy in (y, y + 5.0 * s):
        for lx in (-3.6, 3.6):
            xa, xb = sorted((px(lx - 0.4), px(lx + 0.4)))
            b.box(xa, xb, yy, yy + 0.7 * s, z0, zb, col, m)
        bar(b, px(-3.4), z0 + 1.5 * s, px(3.4), zb - 0.6 * s, yy + 0.1, 0.35 * s, col, m)
        xa, xb = sorted((px(-4.2), px(4.2)))
        b.box(xa, xb, yy - 0.1, yy + 0.8 * s, 3.4 * s, 4.1 * s, col, m)
        b.box(xa, xb, yy - 0.1, yy + 0.8 * s, 0.0, 0.8 * s, C["steel_dk"], "tex_metal")
    xa, xb = sorted((px(-9.0), px(24.0)))
    b.box(xa, xb, y + 1.6 * s, y + 3.4 * s, zb, zb + 1.1 * s, col, m)
    bar(b, px(1.0), zb, px(3.0), top, y + 2.2 * s, 0.6 * s, col, m)
    bar(b, px(5.0), zb, px(3.0), top, y + 2.2 * s, 0.6 * s, col, m)
    for tx in (-8.4, 11.0, 23.0):
        bar(b, px(3.0), top, px(tx), zb + 1.0 * s, y + 2.4 * s, 0.16 * s, C["steel"], "tex_metal")
    cxa, cxb = sorted((px(-7.8), px(-3.8)))
    b.box(cxa, cxb, y + 0.8 * s, y + 4.0 * s, zb + 1.1 * s, zb + 3.6 * s, (0.6, 0.58, 0.56), "tex_wall_rust")
    hxa, hxb = sorted((px(8.0), px(10.0)))
    b.box(hxa, hxb, y + 1.2 * s, y + 3.0 * s, zb - 1.9 * s, zb - 0.1, WARM, m)
    b.box(hxa + 0.2, hxb - 0.2, y + 1.14 * s, y + 1.2 * s, zb - 1.4 * s, zb - 0.6 * s, hexcol(SODIUM), "neon")
    for tx, tz in ((3.0, top + 0.3), (24.0, zb + 1.3 * s), (-9.0, zb + 1.3 * s)):
        b.box(px(tx) - 0.16, px(tx) + 0.16, y + 2.2 * s, y + 2.6 * s, tz, tz + 0.35, C["n_red"], "neon")
    if lit:
        b.lamp(px(0.0), y - 2.0, 5.0 * s, SODIUM, 11.0, 1.8)
        b.lamp(px(9.0), y - 1.0, zb - 1.0, SODIUM, 9.0, 1.5)


def ship(b, x0, x1, y, h, hull="tex_hull_black", house=0.24, col=BRIGHT, lit=SODIUM):
    """A ship lying at its berth, side on. The bow is on the right."""
    top = SEA + h
    bow = min(7.0, (x1 - x0) * 0.2)
    b.box(x0, x1 - bow, y, y + 9.0, SEA + 1.2, top, col, hull)
    b.box(x0, x1 - bow, y - 0.02, y + 9.0, SEA - 0.4, SEA + 1.2, col, "tex_hull_red")
    b.hull([(x1 - bow, y, SEA - 0.4), (x1 - 1.6, y + 3.6, SEA - 0.4), (x1 - 1.6, y + 5.4, SEA - 0.4), (x1 - bow, y + 9.0, SEA - 0.4),
            (x1 - bow, y, top), (x1, y + 4.0, top + 0.9), (x1, y + 5.0, top + 0.9), (x1 - bow, y + 9.0, top)], col, hull)
    hw = (x1 - x0) * house
    hx = x0 + 2.0
    b.box(hx, hx + hw, y + 1.5, y + 7.5, top, top + 5.0, (0.4, 0.39, 0.4), "tex_shed_wall")
    b.box(hx + 0.6, hx + hw - 0.4, y + 1.0, y + 8.0, top + 5.0, top + 7.0, (0.4, 0.39, 0.4), "tex_shed_wall")
    b.box(hx + 1.0, hx + hw - 0.8, y + 0.94, y + 1.0, top + 5.7, top + 6.4, hexcol(lit), "neon")
    b.cyl((hx + hw * 0.4, y + 5.0, top + 8.4), 1.0, 3.0, "z", (0.5, 0.3, 0.26), 10, "tex_wall_rust")
    step = 1.7 * cw.depth_scale(y)
    for i in range(int((hw - 0.6) / step)):
        for k in (1.0, 3.2):
            place(b, "porthole", hx + 0.3 + (i + 0.5) * step, top + k, y + 1.45, mode="glow", col=(0.8, 0.8, 0.8))
    x = x0 + hw + 5.0
    while x < x1 - bow - 1.0:
        place(b, "porthole", x, SEA + h * 0.55, y - 0.05, mode="glow", col=(0.7, 0.7, 0.7))
        x += 6.0


def crates(b, x0, x1, z0, z1):
    b.box(x0, x1, -0.5, 1.0, z0, z1 - 0.06, WOOD, "tex_dark_boards")
    b.box(x0 - 0.03, x1 + 0.03, -0.54, 1.04, z1 - 0.06, z1, GRATE, "tex_plat_grate")
    edge(b, "plat_crate", x0, x1, max(z0, z1 - 0.06 - tall("plat_crate", -0.52)), z1 - 0.06, -0.52, col=STEEL)


def container(b, x0, x1, z0, z1, kind, floats=False):
    b.box(x0, x1, -0.6, 1.9, z0, z1 - 0.06, BRIGHT, "tex_" + kind)
    b.box(x0 - 0.04, x1 + 0.04, -0.66, 1.96, z1 - 0.08, z1, GRATE, "tex_plat_grate")
    for x in (x0, x1 - 0.18):
        b.box(x - 0.03, x + 0.21, -0.68, -0.58, z0, z1 - 0.06, BRIGHT, "tex_metal")
    if floats:  # a barge pontoon under it
        b.box(x0 - 0.5, x1 + 0.5, -1.0, 2.6, SEA - 0.4, z0 + 0.04, COOL, "tex_hull_red")
        edge(b, "hazard_edge", x0 - 0.5, x1 + 0.5, z0 - 0.26, z0 + 0.04, -1.03)
    b.lamp((x0 + x1) / 2, -2.0, (z0 + z1) / 2 + 0.4, SODIUM, 5.5, 1.3)


def tier(b, x0, x1, z, brace=2.0, col=SODIUM, n=0, lamp=0.8):
    """A scaffold board: deck, rail behind the hero, brackets back to the wall."""
    catwalk(b, x0, x1, z)
    for x in (x0 + 0.3, x1 - 0.4):
        b.box(x, x + 0.1, 0.9, brace, z - 0.2, z - 0.1, C["steel_dk"])
    if n % 2 == 0:
        b.lamp((x0 + x1) / 2, -1.0, z + 1.4, col, 5.0, lamp)


def door(b, x, y, z=0.0, piece="door3d_ticket", light=SODIUM, step=True):
    w, h = (v * cw.TEXEL_M * cw.depth_scale(y) for v in cw.piece_size(piece))
    b.box(x - w / 2 - 0.14, x + w / 2 + 0.14, y + 0.02, y + 0.2, z, z + h + 0.16, BRIGHT, "tex_concrete")
    place(b, piece, x, z, y, col=(0.55, 0.5, 0.5))
    b.box(x - 0.5, x + 0.5, y - 0.2, y, z + h + 0.24, z + h + 0.32, hexcol(light), "neon")
    b.lamp(x, y - 1.1, z + 2.0, light, 4.5, 0.9)
    if step:  # False for a door nobody can use
        cw.doorstep(b, x, y, z, w)


def ember(b, x, y, z, e=1.6, r=7.0):
    b.lamp(x, y, z, FIRE, r, e)


def wall(b, x0, x1, z0, z1, tex="tex_wall_rust"):
    b.box(x0, x1, -0.55, 9.0, z0, z1, WARM, tex)
    b.lamp(x1 + 0.6 if x0 < 0 else x0 - 0.6, -1.8, 2.6, SODIUM, 6.0, 1.1)


def horizon(b, x0, x1, seed=5):
    """The far shore: hazy blocks, cranes, and the clean towers of the centre."""
    haze = (0.34, 0.27, 0.32)
    cw.skyline(b, x0 - 60.0, x1 + 60.0, 74.0, 96.0, 3.0, 15.0, haze, seed, uv_scale=0.2,
               tex_pool=("tex_city_tenement", "tex_city_industrial"))
    cw.skyline(b, x0 - 100.0, x1 + 100.0, 130.0, 170.0, 14.0, 48.0, (0.24, 0.24, 0.36), seed + 3, uv_scale=0.14,
               tex_pool=("tex_city_megatower", "tex_city_industrial"))


# ---------------------------------------------------------------- the stage's own blocks

def solid(b, s):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k, sid = s["kind"], s["id"]
    if k == "wall":
        wall(b, x0, x1, z0, z1)
    elif k in ("quay", "quay_burnt"):
        quay(b, x0, x1, 6.0, k == "quay_burnt")
    elif k == "crate":
        crates(b, x0, x1, z0, z1)
    elif k.startswith("container_"):
        container(b, x0, x1, z0, z1, k, floats=sid.startswith("pontoon"))
    elif k == "booth_roof":
        booth(b, x0, x1, z1)
    elif k == "catwalk":
        catwalk(b, x0, x1, z1, 0.0)
        b.lamp((x0 + x1) / 2, -1.0, z1 + 1.5, SODIUM, 5.0, 0.8)
    elif k == "girder":
        b.box(x0, x1, -0.55, 0.9, z1 - 0.07, z1, GRATE, "tex_plat_grate")
        row(b, ("lattice_girder",), x0, x1, z1 - 0.02 - tall("lattice_girder", -0.5), -0.5, col=STEEL)
        b.box(x0, x1, 0.7, 0.9, z1 - 0.9, z1 - 0.07, C["steel_dk"], "tex_metal")
        for x in (x0 + 0.2, x1 - 0.26):
            b.box(x, x + 0.06, 0.4, 0.46, z1, z1 + 9.0, C["steel"])
        b.lamp((x0 + x1) / 2, -1.6, z1 + 0.9, SODIUM, 5.5, 1.2)
    elif k == "crane_cab":
        b.box(x0, x1, -0.55, 2.2, z1 - 0.3, z1, BRIGHT, "tex_plat_beam")
        b.box(x0 - 0.04, x1 + 0.04, -0.6, 2.2, z1 - 0.07, z1, GRATE, "tex_plat_grate")
        b.box(x0 + 0.2, x1 - 0.2, 2.2, 3.8, z1, z1 + 2.7, WARM, "tex_wall_rust")
        b.box(x0, x1, 1.9, 4.0, z1 + 2.7, z1 + 2.95, BRIGHT, "tex_slab")
        b.box(x0 + 0.5, x0 + 1.9, 2.14, 2.2, z1 + 1.1, z1 + 2.1, tuple(c * 0.8 for c in hexcol(SODIUM)), "neon")
        b.box(x0 + 1.15, x0 + 1.23, 2.1, 2.16, z1 + 1.1, z1 + 2.1, C["steel_dk"])
        place(b, "lifebelt", x1 - 0.75, z1 + 1.4, 2.12, col=STEEL)
        b.lamp((x0 + x1) / 2, 0.4, z1 + 1.6, SODIUM, 5.5, 1.3)
    elif k == "gangway":
        b.box(x0, x1, -0.5, 0.9, z1 - 0.16, z1 - 0.05, WOOD, "tex_dark_boards")
        b.box(x0, x1, -0.54, 0.94, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        row(b, ("catwalk_1",), x0, x1, z1 - 0.95, 0.9, col=(0.6, 0.6, 0.66))
    elif k == "hull":
        b.box(x0, x1, -0.7, 8.0, z1 - 0.12, z1, BRIGHT, "tex_deck_plate")
        b.box(x0, x1, -0.7, 8.0, SEA + 0.6, z1 - 0.12, BRIGHT, "tex_hull_black")
        b.box(x0, x1, -0.72, 8.0, SEA - 3.0, SEA + 0.6, BRIGHT, "tex_hull_red")
        edge(b, "hazard_edge", x0, x1, z1 - 0.42, z1 - 0.12, -0.74)
        x = x0 + 2.0
        i = 0
        while x < x1 - 1.0:
            place(b, "porthole", x, z1 - 1.75, -0.76, mode="glow")
            b.lamp(x, -2.0, z1 - 1.5, FIRE if i % 2 else SODIUM, 5.0, 1.1)
            x += 5.6
            i += 1
    elif k == "hull_floor":
        b.box(x0, x1, -0.7, 5.0, z1 - 0.12, z1, BRIGHT, "tex_deck_plate")
        b.box(x0, x1, -0.7, 5.0, z0, z1 - 0.12, BRIGHT, "tex_hull_red")
        x = x0 + 3.0
        while x < x1:
            b.lamp(x, -2.2, z1 - 1.2, FIRE, 5.0, 1.0)
            x += 6.0
    elif k == "deckhouse":
        b.box(x0, x1, -0.6, 5.2, z0, z1 - 0.2, WARM, "tex_wall_rust")
        b.box(x0 - 0.15, x1 + 0.15, -0.75, 5.4, z1 - 0.2, z1, BRIGHT, "tex_plate")
        b.box(x0, x1, -0.64, -0.6, z0, z0 + 0.3, GRATE, "tex_plat_beam")
        for i in range(int((x1 - x0) / 2.6)):
            place(b, "porthole", x0 + 1.4 + i * 2.6, z0 + 3.4, -0.66, mode="glow")
            if i % 2 == 0:
                b.lamp(x0 + 1.4 + i * 2.6, -2.0, z0 + 3.2, FIRE if i % 4 else SODIUM, 5.5, 1.2)
            place(b, "porthole", x0 + 2.7 + i * 2.6, z1 - 2.2, -0.66, mode="glow")
        edge(b, "hazard_edge", x0, x1, z0 + 0.35, z0 + 0.65, -0.66)
    elif k == "bulkhead":
        b.box(x0, x1, -0.6, 4.6, z0, z1, BRIGHT, "tex_hull_inside")
        edge(b, "hazard_edge", x0 - 0.05, x1 + 0.05, z0, z0 + 0.3, -0.64)
    elif k == "core_crate":
        b.box(x0, x1, -0.55, 1.4, z0, z1 - 0.06, COOL, "tex_plate")
        b.box(x0 - 0.04, x1 + 0.04, -0.6, 1.44, z1 - 0.07, z1, GRATE, "tex_plat_grate")
        if z1 - z0 > 2.2:
            place(b, "core_rack", (x0 + x1) / 2, z0 + 0.1, -0.6, mode="glow", col=(0.85, 0.85, 0.85))
        else:
            b.box(x0 + 0.3, x1 - 0.3, -0.6, -0.55, z0 + 0.45, z0 + 0.75, tuple(v * 0.8 for v in hexcol(TEAL)), "neon")
        b.lamp((x0 + x1) / 2, -1.6, z1 - 0.4, TEAL, 5.0, 1.3)
    elif k == "ladder_step":
        b.box(x0, x1, -0.45, 1.0, z1 - 0.16, z1 - 0.05, (0.46, 0.48, 0.54), "tex_plat_beam")
        b.box(x0 - 0.03, x1 + 0.03, -0.5, 1.04, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        for x in (x0 + 0.1, x1 - 0.2):
            b.box(x, x + 0.1, 0.9, 3.9, z1 - 0.2, z1 - 0.1, C["steel_dk"])
    elif k == "berth_top":
        b.box(x0, x1, -0.45, 1.6, z1 - 0.14, z1 - 0.05, BRIGHT, "tex_plate")
        b.box(x0 - 0.03, x1 + 0.03, -0.5, 1.64, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        for x in (x0 + 0.05, x1 - 0.13):
            b.box(x, x + 0.08, 0.4, 0.48, Z(200), z1 - 0.14, STEEL, "tex_metal")
        b.lamp((x0 + x1) / 2, -0.8, z1 + 1.0, COLD, 4.0, 0.7)


def booth(b, x0, x1, z):
    """The customs booth: windows lit, nobody in."""
    b.box(x0 + 0.1, x1 - 0.1, 1.3, 3.6, 0.0, z - 0.2, BRIGHT, "tex_wall_rust")
    b.box(x0, x1, -0.55, 3.8, z - 0.2, z - 0.06, BRIGHT, "tex_plat_beam")
    b.box(x0 - 0.04, x1 + 0.04, -0.6, 3.8, z - 0.06, z, GRATE, "tex_plat_grate")
    edge(b, "hazard_edge", x0, x1, z - 0.36, z - 0.06, -0.61)
    for x in (x0 + 0.1, x1 - 0.22):
        b.box(x, x + 0.12, -0.3, -0.18, 0.0, z - 0.2, C["steel_dk"], "tex_metal")
    for x in (x0 + 1.0, x0 + 3.4):
        b.box(x, x + 1.7, 1.22, 1.3, 1.0, 1.95, tuple(c * 0.8 for c in hexcol(SODIUM)), "neon")
        for k in (0.0, 0.8, 1.6):
            b.box(x + k, x + k + 0.08, 1.18, 1.24, 0.95, 2.0, C["steel_dk"])
    b.lamp((x0 + x1) / 2, -0.2, 1.4, SODIUM, 5.0, 1.3)


# ---------------------------------------------------------------- dressing

def dress_gate(b, layout):
    # The gatehouse and a customs shed close behind, water and cranes in the gaps.
    b.box(-1.0, 10.6, 4.6, 12.0, 0.0, 7.0, WARM, "tex_loft_front")
    b.box(-1.2, 10.8, 4.3, 12.2, 7.0, 7.4, BRIGHT, "tex_slab")
    b.lamp(3.0, 2.4, 5.0, SODIUM, 8.0, 1.5)
    b.lamp(9.0, 2.4, 2.6, SODIUM, 7.0, 1.4)
    sign(b, "sign_dock19", 5.6, 4.2, 4.2, FIRE)
    for d in layout["doors"]:
        if d["id"] == "row_door":
            door(b, door_x(d, 4.4, 10760.0), 4.4, 0.0, "door3d_tenement")
        elif d["id"] == "dry_door":  # stairs down, in a little brick house of their own
            x = X(d["x"])
            b.box(x - 1.6, x + 1.6, 2.4, 4.6, 0.0, 3.2, BRIGHT, "tex_wall_rust")
            b.box(x - 1.8, x + 1.8, 2.1, 4.8, 3.2, 3.4, BRIGHT, "tex_slab")
            door(b, x, 2.3)
    # The gate itself: two lattice posts and the sign over the way in.
    for x in (12.2, 13.2):
        mast(b, x, 0.0, 5.4, 3.6)
    stack(b, 14.8, 0.0, 6.4, ("bo", "gbr"))
    stack(b, 38.8, 0.0, 6.6, ("og", "b"))
    for x, y in ((29.5, 3.0), (46.8, 3.2)):
        floodlight(b, x, y)
    bollards(b, 28.0, 38.0, 5.2, 4.8)
    for piece, x, y in (("cargo", 9.6, 2.2), ("cargo", 21.4, 2.6), ("nets", 34.6, 2.9), ("lifebelt", 26.5, 2.2), ("cargo", 40.6, 2.4)):
        place(b, piece, x, 0.0 if piece != "lifebelt" else 1.2, y, col=CARGO if piece == "cargo" else STEEL)
    b.box(26.45, 26.6, 2.25, 2.4, 0.0, 2.4, C["steel_dk"], "tex_metal")
    for x in (6.6, 18.6, 25.0, 34.0):
        work_lamp(b, x, 0.0, SODIUM)
    portal_crane(b, 33.0, 20.0, 1.0)
    ship(b, 12.0, 58.0, 30.0, 6.0)
    streak(b, 33.0, 16.0, SODIUM)
    streak(b, 44.0, 22.0, SODIUM)
    for light in layout.get("search_lights", []):
        x, zl = X(light["x"]), Z(light["y"])
        mast(b, x, 0.0, zl + 0.1, 1.6)
        b.box(x - 0.7, x + 0.7, -0.3, 1.8, zl + 0.1, zl + 0.3, BRIGHT, "tex_plat_beam")
        b.cyl((x, 0.0, zl + 0.05), 0.35, 0.5, "z", C["steel"], 8)


def dress_cranes(b, layout):
    """Crane Four stands in the water; its cab and booms are the route."""
    for x in (58.0, 71.0, 86.5, 97.0):
        b.cyl((x, 3.4, SEA + 0.4), 0.45, 3.2, "z", WOOD, 8, "tex_dark_boards")
        b.box(x - 0.6, x + 0.6, 2.8, 4.0, SEA + 1.9, SEA + 2.1, BRIGHT, "tex_plat_beam")
        b.box(x - 0.12, x + 0.12, 3.2, 3.6, SEA + 2.1, SEA + 2.5, C["n_red"] if int(x) % 2 else hexcol(SODIUM), "neon")
        b.lamp(x, 1.0, SEA + 2.4, SODIUM, 6.0, 1.3)
        streak(b, x, 3.0, SODIUM, 0.3)
    portal_crane(b, 84.0, 5.0, 1.0)
    portal_crane(b, 60.0, 26.0, 1.1, left=True)
    for x in (86.4, 89.6):
        mast(b, x, SEA, SEA + 15.6, 2.6)
    ship(b, 70.0, 128.0, 38.0, 7.0, "tex_hull_red")
    for x in (52.0, 66.0, 80.0, 94.0):
        streak(b, x + 2.0, 20.0, FIRE if x > 78.0 else SODIUM, 0.8)
    # A light on every stretch of water, so the drop reads as water and not as nothing.
    for i, x in enumerate((50.5, 55.0, 64.0, 69.5, 75.0, 81.0, 91.0, 95.0, 99.5)):
        b.lamp(x, -1.0, -0.6, TEAL if i % 2 else SODIUM, 6.0, 1.0)


def dress_burning(b, layout):
    for d in layout["doors"]:
        if d["id"] == "shed_door":
            x = X(d["x"])
            b.box(x - 4.2, x + 9.0, 4.4, 13.0, 0.0, 5.0, BRIGHT, "tex_shed_wall")
            b.box(x - 4.4, x + 9.2, 4.0, 13.2, 5.0, 5.4, BRIGHT, "tex_slab")
            door(b, x, 4.2, 0.0, "freezer_door", COLD)
            sign(b, "sign_cure", x + 4.6, 1.6, 4.2, TEAL)
    x = stack(b, 119.4, 0.0, 5.6, ("ob", "g", "rbo", "og"))
    stack(b, x + 1.2, 0.0, 5.6, ("b",))
    # Warehouses alight behind: black frames with fire in every window.
    for x0, x1, h in ((101.0, 105.0, 6.5), (124.0, 142.0, 9.0)):
        b.box(x0, x1, 13.0, 22.0, 0.0, h, (0.26, 0.2, 0.2), "tex_wall_rust")
        x = x0 + 0.8
        while x < x1 - 1.4:
            for z in (1.4, 4.6):
                if z + 1.8 < h:
                    b.box(x, x + 1.4, 12.9, 13.0, z, z + 1.8, hexcol(("ff8a30", "ff5a20", "ffb040")[int(x + z) % 3]), "neon")
                    for k in (0.0, 0.42, 0.9, 1.3):  # what the fire has left of the frames
                        b.box(x + k, x + k + 0.12, 12.8, 12.9, z, z + 1.8, (0.12, 0.08, 0.08), "tex_metal")
                    b.box(x, x + 1.42, 12.8, 12.9, z + 0.9, z + 1.02, (0.12, 0.08, 0.08), "tex_metal")
            x += 2.3
        for fx in (x0 + 2.0, (x0 + x1) / 2, x1 - 2.0):
            ember(b, fx, 10.0, h, 2.2, 11.0)
    for x in (103.6, 112.6, 117.8, 124.5, 131.0, 136.5, 143.8, 150.5):
        ember(b, x, 0.6, 1.6, 1.3, 6.5)
        ember(b, x + 1.5, 3.4, 3.0, 1.2, 7.0)
    # What's left of three loaders.
    for x, k in ((115.6, 1), (128.4, -1), (134.6, 1)):
        b.box(x - 0.9, x + 0.9, 1.6, 2.8, 0.0, 0.8, (0.4, 0.34, 0.3), "tex_plate")
        bar(b, x, 0.6, x + 1.6 * k, 1.9, 1.7, 0.36, (0.7, 0.55, 0.2), "tex_metal")
        bar(b, x + 1.6 * k, 1.9, x + 2.3 * k, 0.7, 1.7, 0.3, (0.7, 0.55, 0.2), "tex_metal")
        b.box(x - 0.3, x + 0.3, 1.54, 1.6, 0.4, 0.55, C["n_red"], "neon")
    for piece, x, y in (("cargo", 109.6, 2.8), ("cargo", 131.8, 3.0), ("cargo", 147.0, 2.6)):
        place(b, piece, x, 0.0, y, col=CARGO if piece == "cargo" else (0.5, 0.42, 0.4))
    for x in (106.2, 126.6, 145.4):
        work_lamp(b, x, 0.0, SODIUM)
    floodlight(b, 139.6, 3.0)
    portal_crane(b, 146.0, 24.0, 1.0, left=True)


def dress_barge(b, layout):
    """Two holds seen in section, and the deckhouse burning on top."""
    zf, zc, back = Z(200), Z(-40), 4.6
    x0, x1 = X(6480), X(7900)
    b.box(x0, x1, back, back + 0.4, zf - 0.5, Z(-56), COOL, "tex_hull_inside")
    b.box(X(6180), x1, 7.9, 8.2, SEA - 1.0, Z(-56), COOL, "tex_hull_black")
    x = x0 + 0.4
    while x < x1:  # ribs
        b.box(x, x + 0.24, back - 0.5, back, zf, zc, (0.4, 0.38, 0.38), "tex_hull_inside")
        x += 3.0
    b.box(x0, x1, back - 0.9, back - 0.6, zc - 0.7, zc - 0.5, STEEL, "tex_metal")
    x = x0 + 2.0
    while x < x1 - 1.0:
        in_one = x < X(7190)
        place(b, "fluoro", x, zc - 0.55, 1.0, mode="glow", col=(0.6, 1.0, 1.0) if in_one else (1, 1, 1))
        b.lamp(x, -0.6, zc - 1.5, TEAL if in_one else COLD, 7.0, 1.4)
        b.lamp(x + 2.2, 1.8, zf + 1.6, TEAL if in_one else "ffb48a", 5.5, 0.9)
        x += 4.6
    # Hold one: racks of cores. Hold two: bunks, floor to ceiling.
    x = X(6640)
    while x < X(7160) - 1.6:
        for z in (zf, zf + 2.3):
            place(b, "core_rack", x + 1.3, z, 3.8, mode="glow", col=(0.75, 0.75, 0.75))
        x += 3.6
    sign(b, "sign_hold1", X(6700), zf + 4.2, 1.6, TEAL)
    x = X(7220)
    while x < X(7700):
        for z in (zf, zf + 2.75):
            place(b, "berth", x + 1.8, z, 3.8, col=(0.72, 0.74, 0.76))
        x += 3.72
    sign(b, "sign_hold2", X(7300), zf + 4.2, 1.6, COLD)
    # Fire along the deckhouse roof and the stern.
    for x in (167.0, 172.5, 178.0, 184.0, 190.0):
        ember(b, x, -0.6, Z(-320) + 1.0, 1.6, 7.0)
    for x in (155.6, 160.2):
        ember(b, x, 0.4, 2.8, 1.3, 6.0)
    place(b, "cargo", 156.4, Z(-56), 2.8, col=CARGO)
    for x in (158.0, 176.0, 194.0):
        streak(b, x, 12.0, FIRE, 0.9)


def dress_deck(b, layout):
    z = Z(-56)
    x0, x1 = X(7900), X(9200)
    row(b, ("fence_barbed",), x0 + 0.3, x1 - 0.5, z, 6.6, col=(0.55, 0.5, 0.52))
    stack(b, 199.4, z, 3.6, ("o",), lamps=False)
    stack(b, 222.0, z, 3.6, ("g",), lamps=False)
    place(b, "cargo", 208.6, z, 2.8, col=CARGO)
    place(b, "cargo", 219.0, z, 3.0, col=CARGO)
    b.box(212.8, 215.6, 3.2, 5.6, z, z + 0.5, WARM, "tex_plate")  # the winch
    b.cyl((214.2, 4.4, z + 1.1), 0.8, 2.4, "x", (0.36, 0.32, 0.32), 12, "tex_wall_rust")
    for i, x in enumerate((199.0, 204.0, 209.0, 214.0, 219.0, 224.0, 228.6)):
        b.box(x - 0.07, x + 0.07, 2.2, 2.34, z, z + 2.9, C["steel_dk"])
        b.box(x - 0.28, x + 0.28, 2.0, 2.2, z + 2.8, z + 2.95, hexcol(SODIUM), "neon")
        b.lamp(x, -0.4, z + 2.3, SODIUM if i % 2 else FIRE, 6.5, 1.3)
    for x in (201.0, 211.0, 225.0):
        ember(b, x, 9.0, z + 3.0, 1.8, 10.0)
    portal_crane(b, 210.0, 16.0, 1.1)
    for x in (202.0, 216.0, 228.0):
        streak(b, x, 14.0, FIRE, 1.0)


def dress_pier(b, layout):
    """The far side of the barge: the MERIDIAN, clean and white, lit like a shop."""
    x0 = X(9280)
    y = 11.0
    b.box(240.0, 292.0, y, y + 12.0, SEA + 1.0, 6.4, (0.4, 0.43, 0.47), "tex_shed_wall")
    b.box(240.0, 292.0, y - 0.04, y + 12.0, SEA - 0.5, SEA + 1.0, COOL, "tex_hull_red")
    b.hull([(240.0, y, SEA - 0.5), (240.0, y + 12.0, SEA - 0.5), (233.0, y + 7.0, SEA - 0.5), (233.0, y + 5.0, SEA - 0.5),
            (240.0, y, 6.4), (240.0, y + 12.0, 6.4), (231.0, y + 7.0, 7.4), (231.0, y + 5.0, 7.4)], (0.4, 0.43, 0.47), "tex_shed_wall")
    b.box(250.0, 288.0, y + 2.0, y + 10.0, 6.4, 11.0, (0.4, 0.43, 0.47), "tex_shed_wall")
    b.box(251.0, 287.0, y + 1.94, y + 2.0, 8.0, 9.0, tuple(v * 0.7 for v in hexcol(TEAL)), "neon")
    b.box(240.0, 292.0, y - 0.06, y, 5.3, 5.6, tuple(v * 0.7 for v in hexcol(TEAL)), "neon")
    sign(b, "sign_meridian", 246.6, 2.6, y - 0.2, TEAL)
    sign(b, "sign_cure", 266.4, 1.5, y - 0.2, TEAL)
    x = 251.0
    while x < 290.0:
        if not (262.4 < x < 270.4 or 258.0 < x < 263.0):
            place(b, "porthole", x, 2.8, y - 0.1, mode="glow", col=(0.6, 0.9, 1.0))
        x += 2.6
    relay = X(layout["relay"]["x"])
    # The gangway up to it, roped off.
    b.hull([(relay - 1.2, 6.0, 0.0), (relay + 1.2, 6.0, 0.0), (relay + 1.2, y, 1.9), (relay - 1.2, y, 1.9),
            (relay - 1.2, 6.0, 0.2), (relay + 1.2, 6.0, 0.2), (relay + 1.2, y, 2.1), (relay - 1.2, y, 2.1)], BRIGHT, "tex_plat_grate")
    b.box(relay - 0.9, relay + 0.9, y - 0.08, y, 2.0, 4.4, hexcol("e8f8ff"), "neon")
    b.lamp(relay, y - 3.0, 3.4, COLD, 8.0, 1.8)
    for x, col in ((236.0, SODIUM), (255.4, COLD)):
        floodlight(b, x, 3.4, col)
    for x in (241.6, 252.0, 262.4):
        work_lamp(b, x, 0.0, COLD)
    bollards(b, 234.0, 268.0, 5.2, 5.4)
    place(b, "cargo", 239.0, 0.0, 2.6, col=CARGO)
    place(b, "cargo", 254.6, 0.0, 2.8, col=CARGO)
    b.box(245.6, 247.4, 1.9, 2.1, 0.6, 2.4, COOL, "tex_plate")  # the loading board
    b.box(245.75, 247.25, 1.84, 1.9, 0.8, 2.25, (0.1, 0.32, 0.38), "neon")
    for i in range(4):
        b.box(245.9, 246.9 + 0.2 * (i % 2), 1.8, 1.84, 2.0 - i * 0.3, 2.1 - i * 0.3, hexcol(TEAL), "neon")
    b.lamp(246.5, 0.6, 1.6, TEAL, 4.0, 1.0)
    for x in (238.0, 250.0, 262.0):
        streak(b, x, 9.0, TEAL, 0.8)
    portal_crane(b, 292.0, 30.0, 1.1, left=True)


# ---------------------------------------------------------------- build

def build_set(layout):
    b = cw.Builder("dock19")
    for s in layout["solids"]:
        solid(b, s)
    cw.build_gates3d(b, layout.get("gates", []))
    sea(b, -20.0, 300.0, [(X(6180), X(7900), 8.2)])
    dress_gate(b, layout)
    dress_cranes(b, layout)
    dress_burning(b, layout)
    dress_barge(b, layout)
    dress_deck(b, layout)
    dress_pier(b, layout)
    far = cw.Builder("skyline", chunked=False)
    horizon(far, -20.0, 300.0)
    return b, far


def write(name, b, far=None):
    """Turn the builders into <name>_set.glb and an editable .blend."""
    root = cw.bpy.data.objects.new("".join(p.title() for p in name.split("_")) + "Set", None)
    cw.bpy.context.scene.collection.objects.link(root)
    mats = cw.make_materials()
    objs = b.to_objects(mats, root) + (far.to_objects(mats, root) if far else [])
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    cw.export_glb(os.path.join(OUT_DIR, f"{name}_set.glb"))
    os.makedirs(cw.BLEND_DIR, exist_ok=True)
    blend = name if name.startswith("dock19") else f"dock19_{name}"
    cw.bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, f"{blend}_set.blend"), compress=True)
    print(f"{name}: {len(objs)} objects, {tris} triangles")


def load_layout(level):
    with open(os.path.join(ROOT, "levels", level, "layout.json")) as f:
        layout = json.load(f)
    keep_doors_clear(layout)
    return layout


def main():
    layout = load_layout("dock19")
    cw.clear_scene()
    b, far = build_set(layout)
    write("dock19", b, far)


if __name__ == "__main__":
    main()
