"""Build the Gate Steps: the long stair up to the gate of Kurogane House
(Sakura's side mission in Cinder Ward, docs/dev/hero-missions.md).

Same pipeline as the other side areas (see build_cinder_side.py, which most of
the pieces come from).

    blender --background --python tools/blender/build_gate_steps.py
    python tools/blender/build_gate_steps.py              # with `pip install bpy`

Reads  levels/cinder_gate_steps/layout.json   (Godot writes it when you save the scene)
Writes assets/3d/cinder_gate_steps/gate_steps_set.glb
       art_source/blender/cinder_gate_steps_set.blend

The lamp over the gate isn't in here: Godot draws it, because it gets cut down
(scripts/world/side/gate_steps.gd). Only its light is.
"""
import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
import build_cinder_side as side  # noqa: E402
import build_hub as hub  # noqa: E402
import bpy  # noqa: E402
from build_cinder_ward import C, hexcol  # noqa: E402
from build_hub import N, WOOD_DK, paper_lantern  # noqa: E402

LAYOUT = os.path.join(cw.ROOT, "levels", "cinder_gate_steps", "layout.json")
OUT = os.path.join(cw.ROOT, "assets", "3d", "cinder_gate_steps", "gate_steps_set.glb")

STONE, STONE_DK, STONE_LT = hexcol("6a6874"), hexcol("454350"), hexcol("85828e")
PLASTER = (0.25, 0.24, 0.27)
TILE = hexcol("4c4a58")
FRONT, BACK = -1.5, 4.4  # how deep the stair is
COOL, WARM = "8a9aff", "ff9a50"


def flight(b, x0, x1, z0, z1):
    """Low steps, a hand's height each, whose middles touch the slope Godot walks on."""
    n = round((z1 - z0) / 0.15)
    dx, dz = (x1 - x0) / n, (z1 - z0) / n
    r = random.Random(int(x0))
    for i in range(n):
        top = z0 + (i + 0.5) * dz
        k = r.uniform(0.86, 1.04)
        x = x0 + i * dx
        b.box(x, x + dx + 0.02, FRONT, BACK, max(top - 0.4, z0 - 0.1), top, tuple(v * k for v in STONE), "tex_slab", grime=0.05)
        if top - 0.4 > z0:
            b.box(x, x + dx, FRONT + 0.04, BACK, z0, top - 0.4, STONE_DK, "tex_rock", grime=0.03)
        b.box(x - 0.03, x + 0.05, FRONT - 0.03, BACK, top - 0.05, top, tuple(v * k for v in STONE_LT), "tex_slab", grime=0.05)
    # the sloping kerb along the back, and the wall that climbs with it
    m = 5
    for i in range(m):
        xa, xb = x0 + (x1 - x0) * i / m, x0 + (x1 - x0) * (i + 1) / m
        garden_wall(b, xa, xb, z0 + (z1 - z0) * (i + 1) / m)


def garden_wall(b, x0, x1, z, h=2.7):
    b.box(x0, x1, BACK, BACK + 0.35, z - 1.8, z + 0.5, STONE_DK, "tex_rock")
    b.box(x0, x1, BACK + 0.04, BACK + 0.31, z + 0.5, z + h, PLASTER, "tex_plaster_old")
    b.box(x0 - 0.04, x1 + 0.04, BACK - 0.3, BACK + 0.65, z + h, z + h + 0.2, TILE, "tex_roof_tiles")
    b.box(x0 - 0.04, x1 + 0.04, BACK - 0.02, BACK + 0.36, z + h + 0.2, z + h + 0.34, TILE, "tex_roof_tiles")


def ground(b, s):
    """A landing: worn flags on top, a rough stone face in front."""
    x0, x1, z0, z1 = s["x0"], s["x1"], s["z0"], s["z1"]
    b.box(x0, x1, FRONT, 9.0, z0, z1 - 0.12, STONE_DK, "tex_rock")
    b.box(x0, x1, FRONT - 0.06, BACK, z1 - 0.12, z1, STONE_LT, "tex_slab", grime=0.05)


def stone_lantern(b, x, y, z, lit=False):
    b.taper(x, y, z, z + 0.24, 0.62, 0.62, 0.46, 0.46, STONE, "tex_slab")
    b.box(x - 0.11, x + 0.11, y - 0.11, y + 0.11, z + 0.24, z + 1.15, STONE, "tex_slab")
    b.box(x - 0.26, x + 0.26, y - 0.26, y + 0.26, z + 1.15, z + 1.62, STONE, "tex_slab")
    b.box(x - 0.15, x + 0.15, y - 0.29, y - 0.26, z + 1.24, z + 1.52, hexcol("ffb060") if lit else C["black"], "neon" if lit else "lit")
    b.taper(x, y, z + 1.62, z + 1.98, 0.84, 0.84, 0.16, 0.16, STONE_LT, "tex_slab")


def pine(b, x, y, z, h, seed):
    """An old garden pine, in flat clouds of needles."""
    r = random.Random(seed)
    trunk = hexcol("3c2e30")
    b.taper(x, y, z, z + h * 0.92, 0.34, 0.34, 0.12, 0.12, trunk)
    for i in range(6):
        t = 0.42 + i * 0.11
        w = h * (0.62 - i * 0.085)
        ox = (0.5 if i % 2 else -0.5) * w * 0.5
        zz = z + h * t
        c = tuple(v * r.uniform(0.8, 1.15) for v in hexcol("24443e"))
        b.taper(x + ox, y + r.uniform(-0.3, 0.3), zz, zz + 0.34, w, w * 0.7, w * 0.8, w * 0.5, c)
        b.taper(x + ox * 0.8, y, zz + 0.34, zz + 0.62, w * 0.72, w * 0.5, w * 0.3, w * 0.2, c)


def eave(b, x0, x1, y0, y1, z, h, over=0.7):
    """A tiled roof with its corners turned up a little."""
    b.box(x0 - over * 0.6, x1 + over * 0.6, y0 - over * 0.6, y1, z - 0.18, z, WOOD_DK, "tex_planks_dark")
    b.hull([(x0 - over, y0 - over, z), (x1 + over, y0 - over, z), (x1 + over, y1 + over, z), (x0 - over, y1 + over, z),
            (x0 + 0.5, (y0 + y1) / 2 - 0.12, z + h), (x1 - 0.5, (y0 + y1) / 2 - 0.12, z + h),
            (x1 - 0.5, (y0 + y1) / 2 + 0.12, z + h), (x0 + 0.5, (y0 + y1) / 2 + 0.12, z + h)], TILE, "tex_roof_tiles")
    b.box(x0 + 0.3, x1 - 0.3, (y0 + y1) / 2 - 0.2, (y0 + y1) / 2 + 0.2, z + h - 0.06, z + h + 0.2, STONE_DK, "tex_roof_tiles")
    for s, x in ((-1, x0 - over), (1, x1 + over)):
        b.box(min(x, x - s * 0.4), max(x, x - s * 0.4), y0 - over - 0.05, y0 - over + 0.2, z - 0.02, z + 0.22, STONE_DK, "tex_roof_tiles")


def great_gate(b, cx, z):
    """Shut. Nobody has opened it for three years."""
    y = 3.1
    dark, iron = N(0.62), hexcol("2c2a34")
    for x in (cx - 4.3, cx - 2.9, cx + 2.9, cx + 4.3):
        b.box(x - 0.32, x + 0.32, y - 0.3, y + 0.34, z, z + 5.6, dark, "tex_planks_dark")
        b.box(x - 0.42, x + 0.42, y - 0.42, y + 0.44, z, z + 0.4, STONE, "tex_slab")
        b.box(x - 0.34, x + 0.34, y - 0.33, y + 0.36, z + 0.4, z + 0.62, iron)
    b.box(cx - 5.0, cx + 5.0, y - 0.38, y + 0.38, z + 4.7, z + 5.3, N(0.7), "tex_planks_dark")
    b.box(cx - 4.7, cx + 4.7, y - 0.24, y + 0.3, z + 5.6, z + 6.0, N(0.62), "tex_planks_dark")
    for x in (cx - 3.6, cx + 3.6):  # the panels either side
        b.box(x - 0.42, x + 0.42, y, y + 0.16, z, z + 4.7, PLASTER, "tex_plaster_old")
        for zz in (1.4, 3.0):
            b.box(x - 0.42, x + 0.42, y - 0.05, y + 0.02, z + zz, z + zz + 0.16, dark, "tex_planks_dark")
    # the two leaves
    for s in (-1, 1):
        xa, xb = (cx - 2.58, cx - 0.03) if s < 0 else (cx + 0.03, cx + 2.58)
        b.box(xa, xb, y - 0.04, y + 0.14, z + 0.06, z + 4.7, N(0.86), "tex_planks")
        for zz in (0.35, 1.75, 3.15, 4.3):
            b.box(xa, xb, y - 0.11, y - 0.02, z + zz, z + zz + 0.24, iron, "tex_metal")
            for i in range(6):
                x = xa + (xb - xa) * (i + 0.5) / 6
                b.box(x - 0.07, x + 0.07, y - 0.19, y - 0.1, z + zz + 0.05, z + zz + 0.19, hexcol("8a7a5c"))
        rx = cx + s * 0.62  # ring handles
        b.cyl((rx, y - 0.2, z + 2.35), 0.24, 0.06, "y", hexcol("a08a58"), 12)
        b.cyl((rx, y - 0.24, z + 2.35), 0.15, 0.06, "y", N(0.7), 12)
    b.box(cx - 0.03, cx + 0.03, y, y + 0.05, z, z + 4.7, C["black"])
    # the House's flower, on a board over the doors
    b.box(cx - 0.95, cx + 0.95, y - 0.5, y - 0.36, z + 4.62, z + 5.5, hexcol("2a1c1c"))
    import math
    for i in range(5):
        a = math.pi / 2 + i * 2 * math.pi / 5
        b.cyl((cx + math.cos(a) * 0.19, y - 0.53, z + 5.06 + math.sin(a) * 0.19), 0.14, 0.06, "y", hexcol("a83a40"), 10)
    b.cyl((cx, y - 0.57, z + 5.06), 0.07, 0.06, "y", hexcol("d8b070"), 8)
    eave(b, cx - 4.9, cx + 4.9, y - 0.6, y + 1.2, z + 6.0, 1.7, over=0.9)
    # the arm the lamp hangs from
    b.box(cx - 0.09, cx + 0.09, -0.3, y - 0.3, z + 5.92, z + 6.08, dark, "tex_planks_dark")
    b.box(cx - 0.05, cx + 0.05, -0.12, -0.02, z + 5.6, z + 5.96, iron)
    b.lamp(cx, -1.1, z + 4.3, WARM, 8.5, 2.3)
    b.lamp(cx - 0.6, 1.4, z + 3.6, WARM, 8.0, 1.7)


def house(b, x0, z):
    """What can be seen of Kurogane House over the wall: roofs, and a few warm windows."""
    y = 13.0
    for cx, w, base, h, seed in ((x0 + 6, 13.0, z + 1.0, 5.0, 1), (x0 + 19, 17.0, z + 2.0, 8.6, 2), (x0 + 31, 11.0, z + 1.0, 5.6, 3)):
        r = random.Random(seed)
        level = base
        width = w
        while level < base + h:
            b.box(cx - width / 2, cx + width / 2, y, y + 5, level, level + 2.6, tuple(v * 0.9 for v in PLASTER), "tex_plaster_old")
            n = int(width / 1.5)
            for i in range(n):
                x = cx - width / 2 + (i + 0.5) * width / n
                on = r.random() < 0.42
                b.box(x - 0.42, x + 0.42, y - 0.08, y, level + 0.7, level + 1.9, hexcol("c8823c") if on else hexcol("1c1a26"), "neon" if on else "lit")
                for k in (-0.14, 0.14):
                    b.box(x + k - 0.03, x + k + 0.03, y - 0.12, y - 0.07, level + 0.7, level + 1.9, WOOD_DK)
            eave(b, cx - width / 2, cx + width / 2, y - 0.4, y + 5, level + 2.7, 1.5, over=1.1)
            level += 3.6
            width *= 0.72


def notice(b, x, z):
    """Archon's notice, on a post that wasn't there yesterday."""
    y = 1.3
    for s in (-0.75, 0.75):
        b.box(x + s - 0.05, x + s + 0.05, y, y + 0.1, z, z + 2.6, C["steel"], "tex_metal")
    b.box(x - 0.95, x + 0.95, y - 0.08, y, z + 1.0, z + 2.55, hexcol("d8dce6"))
    b.box(x - 0.95, x + 0.95, y - 0.1, y - 0.07, z + 2.27, z + 2.55, hexcol("7a4adf"), "neon")
    for i, w in enumerate((1.5, 1.3, 1.45, 0.9)):
        b.box(x - 0.78, x - 0.78 + w, y - 0.1, y - 0.07, z + 2.04 - i * 0.17, z + 2.1 - i * 0.17, hexcol("4a4a5c"))
    b.cyl((x + 0.6, y - 0.1, z + 1.26), 0.17, 0.05, "y", hexcol("a83a40"), 10)
    b.lamp(x, y - 1.6, z + 2.2, "b8a0ff", 5.0, 1.5)


def dress(b, w):
    r = random.Random(11)
    # --- the street at the bottom
    b.box(-1.0, 10.5, 2.6, 8.0, 0.0, 9.0, C["brick_dk"], "tex_brick")
    cw.detailed_windows(b, 4.2, 10.0, 4.4, 8.6, 2.6, 0.3)
    side.alley_mouth(b, 2.75)
    stone_lantern(b, 11.7, 1.4, 0.0, True)
    b.lamp(11.7, 0.2, 1.4, "ffb060", 5.0, 1.5)
    # --- walls and trees up the stair
    for x0, x1, z in ((10.5, 12.5, 0.0), (25.0, 32.5, 6.0), (45.0, 52.5, 12.0), (65.0, 75.6, 18.0), (86.9, 94.0, 18.0)):
        n = max(1, round((x1 - x0) / 2.5))
        for i in range(n):
            garden_wall(b, x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n, z)
    b.box(25.0, 94.0, BACK + 0.4, 12.0, 0.0, 5.9, STONE_DK, "tex_rock")
    b.box(45.0, 94.0, BACK + 0.4, 12.0, 5.9, 11.9, STONE_DK, "tex_rock")
    b.box(65.0, 94.0, BACK + 0.4, 12.0, 11.9, 17.9, STONE_DK, "tex_rock")
    for x, z, h, s in ((16.5, 1.0, 9.0, 1), (22.5, 4.0, 8.0, 2), (29.0, 6.0, 7.4, 3), (36.5, 7.6, 9.0, 4), (43.0, 10.5, 7.6, 5), (49.5, 12.0, 7.2, 6),
                       (57.0, 13.8, 8.4, 7), (63.0, 16.8, 7.0, 8), (69.0, 18.0, 6.4, 9), (91.6, 18.0, 7.0, 10)):
        pine(b, x, 6.6 + (s % 3) * 0.8, z, h, s)
    # --- stone lanterns on the landings; two are still burning
    for x, z, lit in ((26.0, 6.0, True), (31.6, 6.0, False), (46.0, 12.0, False), (51.6, 12.0, True), (66.0, 18.0, False), (72.6, 18.0, False), (90.4, 18.0, False)):
        stone_lantern(b, x, 2.6, z, lit)
        if lit:
            b.lamp(x, 1.2, z + 1.5, "ffb060", 5.5, 1.6)
    # --- things people brought with them and put down
    for x, z, c, s in ((27.6, 6.0, "7a4a3a", 0.5), (28.3, 6.0, "4a5a7a", 0.36), (47.8, 12.0, "8a7a5a", 0.46), (67.6, 18.0, "5a3a4a", 0.4), (69.9, 18.0, "4a6a5a", 0.52), (74.4, 18.0, "8a6a4a", 0.4), (87.6, 18.0, "6a5a7a", 0.46)):
        b.box(x, x + s * 1.5, 1.7, 1.7 + s, z, z + s, hexcol(c), "tex_quilt")
        b.box(x + s * 0.5, x + s, 1.75 + s * 0.4, 1.75 + s * 0.6, z + s, z + s + 0.12, C["black"])
    for i in range(18):  # umbrellas and shoes would be too much; leaves will do
        x = r.uniform(12, 93)
        z = 0.0 if x < 12.5 else 6.0 * min(1, (x - 12.5) / 12.5) if x < 32.5 else 6 + 6.0 * min(1, (x - 32.5) / 12.5) if x < 52.5 else 12 + 6.0 * min(1, (x - 52.5) / 12.5)
        b.box(x, x + 0.16, r.uniform(-1.2, 1.2), r.uniform(1.3, 1.5), z + 0.09, z + 0.1, hexcol(r.choice(("6a3a2a", "5a4a2e"))), "lit")
    # --- cool light all the way up, like the moon behind cloud
    for x, z in ((5.0, 3.0), (14.5, 3.6), (19.0, 6.0), (23.5, 8.0), (29.0, 9.0), (34.5, 9.8), (39.0, 12.0), (43.5, 14.0), (49.0, 15.0), (54.5, 16.0), (59.0, 18.0),
                 (63.5, 20.4), (68.0, 21.0), (73.5, 21.4), (88.6, 21.4), (92.6, 21.0)):
        b.lamp(x, -1.8, z, COOL, 8.0, 1.6)
    notice(b, 50.6, 12.0)
    great_gate(b, 81.25, 18.0)
    house(b, 62.0, 18.0)
    # --- the ward below, and the Spire over all of it
    side.backdrop(b, -10.0, 95.0, 5, y0=26.0, base=-10.0, tall=(8, 19))
    cw.archon_spire(b, 34.0, 70.0, base=-10.0, height=58.0, w0=4.0)


def main():
    side.load_pieces()
    with open(LAYOUT) as f:
        layout = json.load(f)
    cw.clear_scene()
    mats = cw.make_materials()
    root = bpy.data.objects.new("GateStepsSet", None)
    bpy.context.scene.collection.objects.link(root)
    b = side.Builder("gate_steps")
    for s in layout["solids"]:
        s["x0"], s["x1"] = s["x"] / 40.0, (s["x"] + s["w"]) / 40.0
        s["z1"], s["z0"] = -s["y"] / 40.0, -(s["y"] + s["h"]) / 40.0
        if s["kind"] == "street":
            cw.street3d(b, s["x0"], s["x1"], back=5.0)
        elif s["kind"] == "gate_stair":
            flight(b, s["x0"], s["x1"], s["z0"], s["z1"])
        elif s["kind"] == "side_wall":
            side.side_wall(b, s)
        elif s["kind"] == "house_wall":
            b.box(s["x0"], s["x0"] + 9.0, FRONT, 9.0, 0.0, 21.5, PLASTER, "tex_plaster_old")
            b.box(s["x0"] - 0.3, s["x0"] + 9.0, FRONT - 0.3, 9.0, 21.5, 21.8, TILE, "tex_roof_tiles")
        else:
            ground(b, s)
    dress(b, layout["side_areas"][0]["w"] / 40.0)
    objs = b.to_objects(mats, root)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    cw.export_glb(OUT)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, "cinder_gate_steps_set.blend"), compress=True)
    print(f"set: {len([o for o in objs if o.type == 'MESH'])} meshes, {tris} triangles, {len([o for o in objs if o.type == 'EMPTY'])} lamps")


if __name__ == "__main__":
    main()
