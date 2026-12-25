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
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
import build_cinder_side as side  # noqa: E402
import build_hub as hub  # noqa: E402
import build_ward7 as w7  # noqa: E402
import mission_props as mp  # noqa: E402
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
RACK_BAY = 4  # which bay of the long hall has a wall instead of a screen
FLOOR = (0.36, 0.33, 0.33)
CLOTH = ("6a3a3e", "3e4a60", "5c5844", "46384e", "7a6a52", "2f4444")


def dress_form(b, x, y, pose="plain", flip=1, tint=1.0):
    """A tailor's dummy, stood the way somebody used to stand."""
    mp.prop(b, "form_" + pose, x, 0.0, y, flip=flip < 0, col=(tint, tint, tint))


def strand(b, x, y, top, n, lit=True):
    """Somebody's reflexes on a hook: a string of beads, with a paper label. n: how long."""
    k = n / 9.0
    h = mp.size("tailor_strand_one", k * mp.depth_scale(y))[1]
    c = 1.0 if lit else 0.42
    mp.prop(b, "tailor_strand_one", x, top - h, y, scale=k, col=(c, c, c), lit=lit, flip=n % 2 == 0)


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
            b.box(x0, x1, -0.7, BACK + 0.2, z1 - 0.1, z1, FLOOR, "tex_tailor_boards")
            b.box(x0, x1, -0.7, BACK + 0.2, z0, z1 - 0.1, DIM, "tex_concrete")
            b.box(x0, x1, -0.76, -0.7, -0.36, 0.0, PANEL, "tex_planks_dark")
            for i in range(int(x1 // 6)):
                b.lamp(3 + i * 6, -2.4, -1.4, AMBER, 4.0, 0.45)
        elif k == "ceiling":
            b.box(x0, x1, -0.7, BACK + 0.4, z0, z1, DIM, "tex_dark_boards")
        elif k == "shelf":
            shelf(b, s)
        elif k == "wall":
            b.box(x0, x1, -0.7, 9.0, z0, z1, COOL, "tex_tailor_cold")
    top = 7.0
    b.box(0, w, BACK, BACK + 0.3, 1.5, top, PLASTER, "tex_tailor_wall")
    b.box(0, w, BACK - 0.05, BACK + 0.3, 0.0, 1.5, PANEL, "tex_planks_dark")
    mp.wall(b, "tailor_panel", 0, w, 0.0, 1.5, BACK - 0.06, high=1.5, col=(0.42, 0.36, 0.36))
    b.box(0, w, BACK - 0.12, BACK, 1.5, 1.62, hexcol("6a4a34"))
    x = 0.0
    while x < w:
        b.box(x, x + 0.3, BACK - 0.22, BACK, 0.0, top, PANEL, "tex_planks_dark")
        b.box(x, x + 0.24, -0.3, BACK, top - 0.5, top - 0.1, WOOD_DK, "tex_planks_dark")
        x += 5.875
    # --- the shop: everything folded, everything polite
    for x in (6.6, 10.6):
        mp.prop(b, "tailor_shelf", x, 0.0, BACK - 0.3)
    mp.prop(b, "tailor_counter", 8.6, 0.0, 2.3)
    mp.prop(b, "tailor_mirror", 14.9, 0.0, BACK - 0.3)
    dress_form(b, 4.3, 2.9)
    dress_form(b, 12.7, 2.6, "first")
    dress_form(b, 17.0, 2.6, "second", flip=-1)
    for x in (4.6, 8.6, 13.4):
        pendant(b, x, 1.4, 4.4)
    # --- the cutting room
    for x0, x1 in ((19.6, 23.2), (27.0, 30.8), (34.6, 38.4), (42.0, 45.6)):
        mp.prop(b, "tailor_table", x0 + 1.3, 0.0, 2.4, flip=int(x0) % 2 == 0)
        mp.prop(b, "tailor_machine", x1 - 0.5, 0.0, 2.7)
        b.lamp((x0 + x1) / 2, 1.0, 1.7, THREAD, 4.5, 1.1)
    for x in (25.2, 32.8, 40.4):
        dress_form(b, x, 3.1, ("guard", "second", "first")[int(x) % 3], flip=-1 if int(x) % 2 else 1)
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
        strand(b, x, 2.1, 4.24, 6 + (i * 5) % 7, lit=(i * 7) % 5 != 0)
    for x in (49.0, 52.2, 55.4):
        b.lamp(x, 0.8, 2.9, THREAD, 5.0, 1.2)
    # --- the fitting floor: mirrors, a plinth, dummies with their backs to the wall
    for x in (59.8, 64.0, 74.0, 78.2):
        mp.prop(b, "tailor_mirror", x, 0.0, BACK - 0.4)
    b.cyl((69.0, 2.9, 0.12), 1.5, 0.24, "z", hexcol("7a5a40"), 16)
    b.cyl((69.0, 2.9, 0.3), 1.2, 0.14, "z", hexcol("8a6a4a"), 16)
    for x, p, f in ((57.9, "guard", 1), (62.0, "second", 1), (66.2, "first", 1), (71.9, "first", -1), (76.0, "second", -1), (80.2, "guard", -1)):
        dress_form(b, x, 3.0, p, flip=f)
    for x in (60.0, 64.6, 69.0, 73.4, 78.0):
        pendant(b, x, 1.0, 5.2, energy=1.7, rng=7.5, drop=1.2)
    # --- the scrap: boxes, and the lift
    for i, x in enumerate((82.4, 83.7, 85.0, 86.3)):  # suits, boxed and tied, for people who never came back for them
        for j in range((3, 2, 3, 1)[i]):
            mp.prop(b, "tailor_box", x + 0.05 * (-1) ** j, j * 0.72, 3.1 + j * 0.02, flip=(i + j) % 2 == 1)
    mp.prop(b, "tailor_box", 85.6, 0.0, 1.2)
    for i in range(4):
        strand(b, 82.6 + i * 0.8, 3.7, 3.4, 5 + i % 3, lit=False)
    pendant(b, 85.4, 1.0, 3.6, energy=1.6, rng=6.5, drop=2.8)
    hub.freight_lift(b, 90.4, 3.4, 0.0)
    b.lamp(90.4, 1.6, 2.6, AMBER, 6.0, 1.6)
    side.doorway(b, 2.7, BACK - 0.1, lamp=WARM)


def long_hall(b, solids, w):
    """Where Ash-Veil children crossed the floor with a bell on. Night, and nobody in it."""
    for s in solids:
        if s["kind"] in ("boards", "wall"):
            floor = s["kind"] == "boards"
            b.box(s["x0"], s["x1"], -0.7, 5.0, s["z0"], s["z1"], (0.4, 0.38, 0.38) if floor else N(0.5), "tex_hall_floor" if floor else "tex_planks_dark")
    b.box(0, w, 1.6, 4.2, 0.0, 0.03, N(1.0), "tex_tatami")
    bay = 4.4
    n = int(w // bay)
    for i in range(n):
        x0, x1 = i * bay + 0.16, (i + 1) * bay - 0.16
        mid = (x0 + x1) / 2
        if i == RACK_BAY:  # plain wall, and the children's swords. One was never put back.
            mp.wall(b, "hall_wall", x0, x1, 0.0, 5.6, 4.44, high=5.6, wide=4.1, col=(0.23, 0.22, 0.21))
            mp.prop(b, "hall_rack", mid, 0.0, 4.2, scale=1.1)
        else:
            k = (x1 - x0) / mp.size("hall_shoji")[0]
            h = mp.size("hall_shoji", k)[1]
            b.card(x0, x1, 0.0, h, 4.4, "hall_shoji", "glow", col=(0.62, 0.56, 0.47))
            b.box(x0, x1, 4.3, 4.52, h, h + 0.26, N(0.8), "tex_planks_dark")
            b.box(x0, x1, 4.44, 4.6, h + 0.26, 5.6, N(0.8), "tex_plaster_old")
        b.lamp(mid, 2.6, 2.0, "d8c8b0", 6.0, 1.1)
    for i in range(n + 1):
        x = i * bay
        b.box(x - 0.16, x + 0.16, 4.1, 4.5, 0.0, 5.6, N(0.85), "tex_planks_dark")
        b.box(x - 0.1, x + 0.1, -0.4, 4.4, 5.6, 5.9, N(0.7), "tex_planks_dark")
    b.box(0, w, 5.0, 5.2, 0.0, 6.0, hexcol("1c2236"), "lit", grime=0)  # the night outside
    b.box(0, w, -0.4, 5.0, 5.9, 6.1, (0.42, 0.4, 0.4), "tex_hall_ceiling")
    b.box(-2.0, w + 2.0, -0.4, 5.0, 6.1, 12.0, hexcol("0e0c14"), "lit", grime=0)  # and nothing over it but roof
    b.box(w - 0.5, w, 0.6, 4.4, 0.0, 5.6, N(0.6), "tex_planks_dark")
    for x in (6.0, 13.0, 20.0):
        b.lamp(x, -1.0, 3.2, "c8c4d0", 8.0, 0.9)


def high_roof(b, solids, w):
    for s in solids:
        if s["kind"] == "rooftop":
            w7.mass(b, s["x0"], s["x1"], s["z0"], s["z1"], "tex_wall_rust", "tex_roof_slab", lamps=RED)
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
    mp.prop(b, "roof_tank", 18.6, 0.0, 3.4, col=(0.6, 0.6, 0.66))
    b.box(39.6, 41.6, 1.6, 2.6, -1.0, -0.1, STEEL, "tex_metal")  # an air unit on the next roof
    # --- the lights of Ward-7, all of them, as far as they go
    mp.backdrop(b, "back_ward7", -30.0, w + 30.0, -11.0, 21.6)


PLACES = {"workshop": workshop, "long_hall": long_hall, "high_roof": high_roof}


def main():
    side.load_pieces()
    mp.load()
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
