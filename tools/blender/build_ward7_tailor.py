#!/usr/bin/env python3
"""Build the three places of Kuro's side mission (docs/dev/hero-missions.md):
the Tailor's workshop under Ward-7's slaughterhouse, the long hall Kuro
remembers, and the high roof.

    blender --background --python tools/blender/build_ward7_tailor.py

Reads  levels/ward7_tailor/layout.json   (Godot writes it when you save the scene)
Writes assets/3d/ward7/tailor_set.glb
       art_source/blender/ward7_tailor_set.blend
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
import build_cinder_side as side  # noqa: E402
import build_hub as hub  # noqa: E402
import build_ward7 as w7  # noqa: E402
import bpy  # noqa: E402
from build_cinder_ward import C, hexcol  # noqa: E402
from build_hub import N, WOOD_DK  # noqa: E402
from build_ward7 import AMBER, BRIGHT, COLD, COOL, DIM, RED, STEEL  # noqa: E402

LAYOUT = os.path.join(cw.ROOT, "levels", "ward7_tailor", "layout.json")
OUT = os.path.join(cw.ROOT, "assets", "3d", "ward7", "tailor_set.glb")
BACK = 4.2
WARM, THREAD, MOON = "ffc684", "ffdf9a", "8ea6ff"
PLASTER = (0.30, 0.28, 0.27)
PANEL = (0.34, 0.26, 0.22)
CLOTH = ("6a3a3e", "3e4a60", "5c5844", "46384e", "7a6a52", "2f4444")
FORM = hexcol("b09a80")


def limb(b, p, q, r, col=FORM):
    """A jointed wooden arm or leg from p to q."""
    (x0, y0, z0), (x1, y1, z1) = p, q
    b.hull([(x0 - r, y0 - r, z0), (x0 + r, y0 - r, z0), (x0 + r, y0 + r, z0), (x0 - r, y0 + r, z0),
            (x1 - r, y1 - r, z1), (x1 + r, y1 - r, z1), (x1 + r, y1 + r, z1), (x1 - r, y1 + r, z1)], col)
    ball(b, x1, y1, z1, r * 1.4, r * 1.4, tuple(v * 0.8 for v in col))


def ball(b, x, y, z, r, h, col):
    b.taper(x, y, z - h, z, r * 0.55, r * 0.55, r, r, col)
    b.taper(x, y, z, z + h, r, r, r * 0.5, r * 0.5, col)


# Where the hands and feet go: (hand, hand, foot, foot), each x and z from the hips.
POSES = {
    "first": ((0.42, 0.42), (0.30, 0.18), (0.34, -0.94), (-0.36, -0.94)),
    "second": ((0.62, 0.62), (-0.34, 0.52), (0.52, -0.94), (-0.46, -0.94)),
    "guard": ((0.40, 0.78), (0.34, 0.50), (0.28, -0.94), (-0.42, -0.94)),
    "plain": ((0.24, -0.02), (-0.24, -0.02), (0.12, -0.94), (-0.12, -0.94)),
}


def dress_form(b, x, y, pose="plain", coat=None, flip=1, wired=True):
    """A tailor's dummy, stood the way somebody used to stand."""
    hip = 0.96
    hx = [(x + flip * p[0], hip + p[1]) for p in POSES[pose]]
    b.taper(x, y, hip - 0.05, hip + 0.56, 0.15, 0.11, 0.22, 0.12, coat or FORM, "tex_quilt" if coat else "lit")
    b.box(x - 0.05, x + 0.05, y - 0.05, y + 0.05, hip + 0.56, hip + 0.66, FORM)
    ball(b, x, y, hip + 0.80, 0.12, 0.16, FORM)
    for i, side_y in ((0, -0.16), (1, 0.16)):
        limb(b, (x + flip * 0.16 * (1 if i == 0 else -1), y + side_y, hip + 0.48), (hx[i][0], y + side_y * 1.5, hx[i][1]), 0.045)
    for i, side_y in ((2, -0.09), (3, 0.09)):
        limb(b, (x, y + side_y, hip), (hx[i][0], y + side_y, 0.04), 0.06)
    b.cyl((x, y, 0.02), 0.34, 0.05, "z", hexcol("3a3030"), 10)
    if wired:  # what is being fitted: a lit thread down the spine and out along one arm
        c = hexcol(THREAD)
        for i in range(5):
            b.box(x - flip * 0.02 - 0.02, x - flip * 0.02 + 0.02, y - 0.2, y - 0.16, hip + 0.06 + i * 0.11, hip + 0.11 + i * 0.11, c, "neon")
        for i in range(4):
            t = (i + 1) / 5
            px, pz = x + flip * 0.16 + (hx[0][0] - x - flip * 0.16) * t, hip + 0.48 + (hx[0][1] - hip - 0.48) * t
            b.box(px - 0.02, px + 0.02, y - 0.31, y - 0.27, pz, pz + 0.05, c, "neon")


def strand(b, x, y, top, n, lit=True, seed=0):
    """Somebody's reflexes on a hook: a string of beads, with a paper label."""
    r = random.Random(seed)
    b.box(x - 0.012, x + 0.012, y - 0.012, y + 0.012, top - 0.16 * n - 0.1, top, C["black"])
    for i in range(n):
        z = top - 0.2 - i * 0.16
        s = r.uniform(0.028, 0.05)
        bx = x + r.uniform(-0.02, 0.02)
        if lit:
            b.gem((bx, y, z), s, s * 1.5, hexcol(THREAD))
        else:
            b.box(bx - s, bx + s, y - s, y + s, z - s, z + s, hexcol("5a5048"))
    b.box(x - 0.09, x + 0.09, y - 0.05, y - 0.03, top - 0.2 * n - 0.26, top - 0.16 * n - 0.12, hexcol("c8b898"), "lit")


def long_table(b, x0, x1, y=2.6):
    b.box(x0, x1, y - 0.6, y + 0.6, 0.86, 0.96, N(1.0), "tex_planks")
    for x in (x0 + 0.1, x1 - 0.24):
        b.box(x, x + 0.14, y - 0.5, y - 0.36, 0.0, 0.86, WOOD_DK, "tex_planks_dark")
        b.box(x, x + 0.14, y + 0.36, y + 0.5, 0.0, 0.86, WOOD_DK, "tex_planks_dark")


def bolts(b, x0, x1, y, z, seed):
    r = random.Random(seed)
    x = x0
    while x < x1 - 0.2:
        c = hexcol(r.choice(CLOTH))
        rad = r.uniform(0.10, 0.15)
        b.cyl((x + rad, y, z + rad), rad, 0.8, "y", c, 8, "tex_quilt")
        x += rad * 2.05


def pendant(b, x, y, z, col=WARM, energy=1.6, rng=7.5, drop=1.6):
    b.box(x - 0.015, x + 0.015, y - 0.015, y + 0.015, z, z + drop, C["black"])
    b.taper(x, y, z - 0.02, z + 0.24, 0.32, 0.32, 0.08, 0.08, hexcol("3c4a44"))
    b.box(x - 0.12, x + 0.12, y - 0.12, y + 0.12, z - 0.07, z - 0.02, hexcol(col), "neon")
    b.lamp(x, y - 0.6, z - 0.5, col, rng, energy)


def shelf(b, s):
    """The high shelf over a cutting table: what a searchlight can't see through."""
    x0, x1, z0, z1 = s["x0"], s["x1"], s["z0"], s["z1"]
    b.box(x0, x1, -0.6, 1.6, z0, z1, BRIGHT, "tex_planks_dark")
    b.box(x0 - 0.04, x1 + 0.04, -0.66, -0.58, z0 - 0.04, z1 + 0.03, hexcol("7a5a40"))
    for x in (x0 + 0.05, x1 - 0.17):
        b.box(x, x + 0.12, 1.3, 1.42, 0.0, z1 + 1.0, STEEL, "tex_metal")
    bolts(b, x0 + 0.15, x1 - 0.1, 0.5, z1, int(x0 * 10))


def workshop(b, solids, w):
    for s in solids:
        k = s["kind"]
        x0, x1, z0, z1 = s["x0"], s["x1"], s["z0"], s["z1"]
        if k == "boards":
            b.box(x0, x1, -0.7, BACK + 0.2, z1 - 0.1, z1, BRIGHT, "tex_dark_boards")
            b.box(x0, x1, -0.7, BACK + 0.2, z0, z1 - 0.1, DIM, "tex_concrete")
            b.box(x0, x1, -0.76, -0.7, -0.36, 0.0, PANEL, "tex_planks_dark")
            for i in range(int(x1 // 6)):
                b.lamp(3 + i * 6, -2.4, -1.4, AMBER, 4.0, 0.45)
        elif k == "ceiling":
            b.box(x0, x1, -0.7, BACK + 0.4, z0, z1, DIM, "tex_dark_boards")
        elif k == "shelf":
            shelf(b, s)
        elif k == "wall":
            b.box(x0, x1, -0.7, 9.0, z0, z1, COOL, "tex_concrete")
    top = 7.0
    b.box(0, w, BACK, BACK + 0.3, 1.5, top, PLASTER, "tex_plaster_old")
    b.box(0, w, BACK - 0.05, BACK + 0.3, 0.0, 1.5, PANEL, "tex_planks_dark")
    b.box(0, w, BACK - 0.12, BACK, 1.5, 1.62, hexcol("6a4a34"))
    x = 0.0
    while x < w:
        b.box(x, x + 0.3, BACK - 0.22, BACK, 0.0, top, PANEL, "tex_planks_dark")
        b.box(x, x + 0.24, -0.3, BACK, top - 0.5, top - 0.1, WOOD_DK, "tex_planks_dark")
        x += 5.875
    # --- the shop: everything folded, everything polite
    b.box(6.6, 10.4, 2.3, 3.1, 0.0, 1.0, PANEL, "tex_planks")
    b.box(6.5, 10.5, 2.2, 3.2, 1.0, 1.08, hexcol("8a6a4a"), "tex_planks")
    b.box(7.2, 8.0, 2.4, 2.8, 1.08, 1.14, hexcol("d8ccb0"))
    b.cyl((9.6, 2.7, 1.2), 0.1, 0.24, "z", hexcol("c8a050"), 8)
    for i, z in enumerate((2.0, 2.7, 3.4)):
        b.box(5.8, 11.2, BACK - 0.7, BACK - 0.05, z - 0.06, z, WOOD_DK, "tex_planks_dark")
        bolts(b, 5.9, 11.1, BACK - 0.45, z, 40 + i)
    dress_form(b, 3.9, 2.9, "plain", hexcol("46384e"), wired=False)
    dress_form(b, 12.6, 2.6, "first", hexcol("2f4444"))
    dress_form(b, 14.4, 3.0, "second", hexcol("6a3a3e"), flip=-1)
    dress_form(b, 16.2, 2.5, "first", None)
    for x in (4.6, 8.6, 13.4):
        pendant(b, x, 1.4, 4.4)
    # --- the cutting room
    for x0, x1 in ((19.6, 23.2), (27.0, 30.8), (34.6, 38.4), (42.0, 45.6)):
        long_table(b, x0, x1)
        r = random.Random(int(x0))
        for i in range(7):  # pieces laid out in the order they come off
            x = x0 + 0.4 + i * 0.44
            b.box(x, x + 0.05, 2.2, 3.0, 0.96, 0.99, hexcol(THREAD), "neon")
            b.box(x - 0.08, x + 0.13, 2.12, 2.2, 0.96, 0.98, hexcol("c8b898"))
        b.lamp((x0 + x1) / 2, 1.6, 1.7, THREAD, 4.5, 1.1)
        b.cyl((x1 - 0.4, 2.5, 1.06), 0.09, 0.2, "z", hexcol(r.choice(CLOTH)), 8)
    for x in (24.9, 32.6, 40.4):
        dress_form(b, x, 3.1, ("guard", "second", "first")[int(x) % 3], None, flip=-1 if int(x) % 2 else 1)
    for x in (24.0, 32.25, 40.25):  # what the searchlights hang from
        b.box(x - 0.5, x + 0.5, -0.4, 1.2, 7.0, 7.2, STEEL, "tex_plat_beam")
        b.cyl((x, 0.0, 7.45), 0.3, 0.5, "z", C["steel"], 8)
    for x in (21.4, 28.9, 36.5, 43.8):
        b.lamp(x, 1.2, 4.6, COLD, 7.0, 0.8)
    # --- the racks: thirty-one strands on hooks, and one hook with nothing on it
    b.box(47.4, 57.0, 2.1, 2.2, 4.3, 4.4, C["steel"], "tex_metal")
    for x in (47.6, 52.2, 56.8):
        b.box(x, x + 0.1, 2.1, 2.2, 4.4, top - 0.1, C["steel"], "tex_metal")
    for i in range(32):
        x = 47.75 + i * 0.292
        b.box(x - 0.02, x + 0.02, 2.08, 2.12, 4.2, 4.32, hexcol("a08a58"))
        if i == 31:
            continue
        strand(b, x, 2.1, 4.24, 6 + (i * 5) % 7, lit=(i * 7) % 5 != 0, seed=i)
    for x in (49.0, 52.2, 55.4):
        b.lamp(x, 0.8, 2.9, THREAD, 5.0, 1.2)
    # --- the fitting floor: mirrors, a plinth, dummies with their backs to the wall
    for x in (60.0, 64.0, 74.0, 78.0):
        b.box(x - 0.95, x + 0.95, BACK - 0.5, BACK - 0.38, 0.1, 3.9, hexcol("6a4a34"), "tex_planks")
        b.box(x - 0.8, x + 0.8, BACK - 0.54, BACK - 0.5, 0.25, 3.75, hexcol("6c7c8e"), "lit", grime=0)
        for i in range(3):  # a streak of light down the glass
            xa, y0, y1 = x - 0.55 + i * 0.4, BACK - 0.57, BACK - 0.54
            b.hull([(xa, y0, 0.6), (xa + 0.1, y0, 0.6), (xa + 0.1, y1, 0.6), (xa, y1, 0.6),
                    (xa + 0.3, y0, 3.4), (xa + 0.4, y0, 3.4), (xa + 0.4, y1, 3.4), (xa + 0.3, y1, 3.4)], hexcol("93a6b8"))
    b.cyl((69.0, 2.9, 0.12), 1.5, 0.24, "z", hexcol("7a5a40"), 16)
    b.cyl((69.0, 2.9, 0.3), 1.2, 0.14, "z", hexcol("8a6a4a"), 16)
    for x, p, f in ((57.9, "guard", 1), (62.0, "second", 1), (66.2, "first", 1), (71.9, "first", -1), (76.0, "second", -1), (80.2, "guard", -1)):
        dress_form(b, x, 3.3, p, hexcol(CLOTH[int(x) % 6]) if int(x) % 2 else None, flip=f)
    for x in (60.0, 64.6, 69.0, 73.4, 78.0):
        pendant(b, x, 1.0, 5.2, energy=1.7, rng=7.5, drop=1.2)
    # --- the scrap: boxes, and the lift
    for i in range(5):
        for j in range(3 - i % 2):
            b.box(82.2 + i * 0.86, 82.96 + i * 0.86, 2.7, 3.5, j * 0.52, j * 0.52 + 0.48, hexcol(("8a7458", "7a664e", "94805e")[(i + j) % 3]), "tex_quilt")
    b.box(85.0, 86.0, 0.7, 1.3, 0.0, 0.62, N(1.0), "tex_planks")
    for i in range(4):
        strand(b, 82.6 + i * 0.8, 3.7, 3.4, 4 + i % 3, lit=False, seed=90 + i)
    pendant(b, 85.4, 1.0, 3.6, energy=1.6, rng=6.5, drop=2.8)
    hub.freight_lift(b, 90.4, 3.4, 0.0)
    b.lamp(90.4, 1.6, 2.6, AMBER, 6.0, 1.6)
    side.doorway(b, 2.7, BACK - 0.1, lamp=WARM)


def long_hall(b, solids, w):
    """Where Ash-Veil children crossed the floor with a bell on. Night, and nobody in it."""
    for s in solids:
        if s["kind"] in ("boards", "wall"):
            b.box(s["x0"], s["x1"], -0.7, 5.0, s["z0"], s["z1"], N(0.8) if s["kind"] == "boards" else N(0.5), "tex_planks_dark")
    b.box(0, w, 1.6, 4.2, 0.0, 0.03, N(1.0), "tex_tatami")
    bay = 4.4
    n = int(w // bay)
    for i in range(n):
        x0, x1 = i * bay + 0.16, (i + 1) * bay - 0.16
        h = side.shoji_wall(b, x0, x1, 4.4, False)
        b.box(x0, x1, 4.44, 4.6, h + 0.26, 5.6, N(0.8), "tex_plaster_old")
        b.lamp((x0 + x1) / 2, 2.6, 2.0, "d8c8b0", 6.0, 1.1)
    for i in range(n + 1):
        x = i * bay
        b.box(x - 0.16, x + 0.16, 4.1, 4.5, 0.0, 5.6, N(0.85), "tex_planks_dark")
        b.box(x - 0.1, x + 0.1, -0.4, 4.4, 5.6, 5.9, N(0.7), "tex_planks_dark")
    b.box(0, w, 5.0, 5.2, 0.0, 6.0, hexcol("1c2236"), "lit", grime=0)  # the night outside
    b.box(0, w, -0.4, 5.0, 5.9, 6.1, N(0.5), "tex_planks_dark")
    b.box(w - 0.5, w, 0.6, 4.4, 0.0, 5.6, N(0.6), "tex_planks_dark")
    for x in (6.0, 13.0, 20.0):
        b.lamp(x, -1.0, 3.2, "c8c4d0", 8.0, 0.9)


def high_roof(b, solids, w):
    for s in solids:
        if s["kind"] == "rooftop":
            w7.mass(b, s["x0"], s["x1"], s["z0"], s["z1"], "tex_wall_rust", "tex_slab", lamps=RED)
    b.box(0.2, 29.4, 4.0, 4.3, 0.0, 0.7, COOL, "tex_concrete")
    # the lift head
    b.box(1.6, 5.0, 2.0, 4.0, 0.0, 3.1, BRIGHT, "tex_wall_rust")
    b.box(1.4, 5.2, 1.7, 4.2, 3.1, 3.3, DIM, "tex_metal")
    b.box(2.5, 4.1, 1.9, 2.02, 0.05, 2.5, C["black"], "lit", grime=0)
    b.lamp(3.3, 0.6, 2.4, AMBER, 5.5, 1.5)
    for x, h in ((13.0, 4.4), (24.8, 5.4)):
        w7.mast(b, x, 0.0, h, 3.2)
        b.box(x - 0.16, x + 0.16, 3.0, 3.3, h, h + 0.2, C["n_red"], "neon")
        b.lamp(x, 1.8, h - 0.6, RED, 7.0, 1.2)
    for x, col in ((8.0, MOON), (13.0, AMBER), (18.0, MOON), (23.0, AMBER), (27.5, MOON), (41.5, MOON), (45.5, AMBER)):
        b.lamp(x, -1.4, 3.0, col, 8.0, 1.5)
    b.box(39.6, 41.6, 1.6, 2.6, -1.0, -0.1, STEEL, "tex_metal")  # an air unit on the next roof
    # --- the lights of Ward-7, all of them, as far as they go
    side.backdrop(b, -6.0, w + 6.0, 11, y0=22.0, base=-26.0, tall=(-5, 3))
    r = random.Random(32)
    cols = ("ffb060", "ffd890", "ff7a58", "ff5a78", "8ad8ff", "c79aff", "ffe8c0")
    for i in range(1100):
        y = r.uniform(19.0, 21.6)
        z = -8.0 + 9.5 * r.random() ** 0.8
        x = r.uniform(-14.0, w + 14.0)
        s = r.uniform(0.06, 0.15)
        b.box(x, x + s * r.uniform(1.0, 2.6), y, y + 0.05, z, z + s, hexcol(r.choice(cols)), "neon", grime=0)
    for i in range(12):  # strings of paper lanterns over the streets down there
        x = r.uniform(-8.0, w)
        z = r.uniform(-9.0, -3.0)
        for k in range(9):
            b.gem((x + k * 0.8, 18.0, z - 0.5 * math.sin(math.pi * k / 8)), 0.12, 0.16, hexcol("ff8a4a"))


PLACES = {"workshop": workshop, "long_hall": long_hall, "high_roof": high_roof}


def main():
    side.load_pieces()
    with open(LAYOUT) as f:
        layout = json.load(f)
    cw.clear_scene()
    mats = cw.make_materials()
    root = bpy.data.objects.new("TailorSet", None)
    bpy.context.scene.collection.objects.link(root)
    objs = []
    for area in layout["side_areas"]:
        ax, ay = area["x"], area["y"]
        mine = [dict(s) for s in layout["solids"] if ay - 200 <= s["y"] + s["h"] / 2 <= ay + area["h"] + 400]
        ground = {"workshop": 0, "long_hall": 1400, "high_roof": 3400}[area["id"]]
        for s in mine:
            s["x0"], s["x1"] = (s["x"] - ax) / 40.0, (s["x"] - ax + s["w"]) / 40.0
            s["z1"], s["z0"] = (ground - s["y"]) / 40.0, (ground - s["y"] - s["h"]) / 40.0
        node = bpy.data.objects.new(area["id"], None)
        node.location = (ax / 40.0, 0.0, -ground / 40.0)
        node.parent = root
        bpy.context.scene.collection.objects.link(node)
        b = side.Builder(area["id"])
        PLACES[area["id"]](b, mine, area["w"] / 40.0)
        objs += b.to_objects(mats, node)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    cw.export_glb(OUT)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, "ward7_tailor_set.blend"), compress=True)
    print(f"set: {len([o for o in objs if o.type == 'MESH'])} meshes, {tris} triangles, {len([o for o in objs if o.type == 'EMPTY'])} lamps")


if __name__ == "__main__":
    main()
