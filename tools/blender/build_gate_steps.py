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
import mission_props as mp  # noqa: E402
import bpy  # noqa: E402
from build_cinder_ward import C, hexcol  # noqa: E402
from build_hub import N, WOOD_DK, paper_lantern  # noqa: E402

LAYOUT = os.path.join(cw.ROOT, "levels", "cinder_gate_steps", "layout.json")
OUT = os.path.join(cw.ROOT, "assets", "3d", "cinder_gate_steps", "gate_steps_set.glb")

STONE, STONE_DK, STONE_LT = hexcol("6a6874"), hexcol("454350"), hexcol("85828e")
PLASTER = (0.25, 0.24, 0.27)
TILE = hexcol("4c4a58")
DIM = (0.78, 0.78, 0.8)  # pale things under the lamps
FLAGS = (0.27, 0.26, 0.29)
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
        b.box(x, x + dx + 0.02, FRONT, BACK, max(top - 0.4, z0 - 0.1), top, tuple(v * k for v in STONE), "tex_gate_step", grime=0.05)
        if top - 0.4 > z0:
            b.box(x, x + dx, FRONT + 0.04, BACK, z0, top - 0.4, STONE_DK, "tex_gate_rock", grime=0.03)
        b.box(x - 0.03, x + 0.05, FRONT - 0.03, BACK, top - 0.05, top, tuple(v * k for v in STONE_LT), "tex_gate_step", grime=0.05)
    # the sloping kerb along the back, and the wall that climbs with it
    m = 5
    for i in range(m):
        xa, xb = x0 + (x1 - x0) * i / m, x0 + (x1 - x0) * (i + 1) / m
        garden_wall(b, xa, xb, z0 + (z1 - z0) * (i + 1) / m)


def garden_wall(b, x0, x1, z, h=2.7):
    b.box(x0, x1, BACK, BACK + 0.35, z - 1.8, z + 0.5, STONE_DK, "tex_gate_rock")
    b.box(x0, x1, BACK + 0.04, BACK + 0.31, z + 0.5, z + h, PLASTER, "tex_gate_wall")
    mp.wall(b, "gate_wall", x0, x1, z + 0.5, z + h, BACK + 0.03, high=h - 0.5, col=PLASTER)
    b.box(x0 - 0.04, x1 + 0.04, BACK - 0.3, BACK + 0.65, z + h, z + h + 0.2, TILE, "tex_gate_roof")
    b.box(x0 - 0.04, x1 + 0.04, BACK - 0.02, BACK + 0.36, z + h + 0.2, z + h + 0.34, TILE, "tex_gate_roof")


def ground(b, s):
    """A landing: worn flags on top, a rough stone face in front."""
    x0, x1, z0, z1 = s["x0"], s["x1"], s["z0"], s["z1"]
    b.box(x0, x1, FRONT, 9.0, z0, z1 - 0.12, STONE_DK, "tex_gate_rock")
    b.box(x0, x1, FRONT - 0.06, BACK, z1 - 0.12, z1, FLAGS, "tex_gate_flags", grime=0.05)


def stone_lantern(b, x, y, z, lit=False):
    w, h = mp.size("gate_lantern", mp.depth_scale(y))
    if lit:  # a flame behind the opening
        b.box(x - 0.17 * w, x + 0.17 * w, y + 0.03, y + 0.05, z + 0.62 * h, z + 0.72 * h, hexcol("ffb060"), "neon")
    mp.prop(b, "gate_lantern", x, z, y, col=DIM)


def pine(b, x, y, z, h, seed):
    """An old garden pine, tied and propped like somebody cares about it."""
    k = h / mp.size("gate_pine")[1] / mp.depth_scale(y)
    mp.prop(b, "gate_pine", x, z, y, scale=k, col=(0.62, 0.62, 0.72), flip=seed % 2 == 0)


def eave(b, x0, x1, y0, y1, z, h, over=0.7):
    """A tiled roof with its corners turned up a little."""
    b.box(x0 - over * 0.6, x1 + over * 0.6, y0 - over * 0.6, y1, z - 0.18, z, (0.55, 0.5, 0.5), "tex_gate_eave")
    b.hull([(x0 - over, y0 - over, z), (x1 + over, y0 - over, z), (x1 + over, y1 + over, z), (x0 - over, y1 + over, z),
            (x0 + 0.5, (y0 + y1) / 2 - 0.12, z + h), (x1 - 0.5, (y0 + y1) / 2 - 0.12, z + h),
            (x1 - 0.5, (y0 + y1) / 2 + 0.12, z + h), (x0 + 0.5, (y0 + y1) / 2 + 0.12, z + h)], TILE, "tex_gate_roof")
    b.box(x0 + 0.3, x1 - 0.3, (y0 + y1) / 2 - 0.2, (y0 + y1) / 2 + 0.2, z + h - 0.06, z + h + 0.2, STONE_DK, "tex_gate_roof")
    for s, x in ((-1, x0 - over), (1, x1 + over)):
        b.box(min(x, x - s * 0.4), max(x, x - s * 0.4), y0 - over - 0.05, y0 - over + 0.2, z - 0.02, z + 0.22, STONE_DK, "tex_gate_roof")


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
        b.box(x - 0.42, x + 0.42, y, y + 0.16, z, z + 4.7, PLASTER, "tex_gate_wall")
        for zz in (1.4, 3.0):
            b.box(x - 0.42, x + 0.42, y - 0.05, y + 0.02, z + zz, z + zz + 0.16, dark, "tex_planks_dark")
    # the two leaves, and planks above them up to the beam
    k = 5.24 / mp.size("gate_doors")[0]
    _, h = mp.size("gate_doors", k)
    b.box(cx - 2.62, cx + 2.62, y, y + 0.14, z + h - 0.1, z + 4.75, (0.6, 0.5, 0.5), "tex_gate_wood")
    b.card(cx - 2.62, cx + 2.62, z, z + h, y - 0.04, "gate_doors", "cut")
    # the House's flower, over the doors
    k = 1.7 / mp.size("gate_crest")[0]
    b.card(cx - 0.85, cx + 0.85, z + 4.15, z + 4.15 + mp.size("gate_crest", k)[1], y - 0.5, "gate_crest", "cut")
    eave(b, cx - 4.9, cx + 4.9, y - 0.6, y + 1.2, z + 6.0, 1.7, over=0.9)
    # the arm the lamp hangs from
    b.box(cx - 0.09, cx + 0.09, -0.3, y - 0.3, z + 5.92, z + 6.08, dark, "tex_planks_dark")
    b.box(cx - 0.05, cx + 0.05, -0.12, -0.02, z + 5.6, z + 5.96, iron)
    b.lamp(cx, -1.1, z + 4.3, WARM, 8.5, 2.3)
    b.lamp(cx - 0.6, 1.4, z + 3.6, WARM, 8.0, 1.7)


def house(b, x0, z):
    """What can be seen of Kurogane House over the wall: roofs, and a few warm windows."""
    mp.backdrop(b, "back_house", x0 - 6.0, x0 + 44.0, z - 2.2, 13.0, scale=0.86, shift=0.12)


def notice(b, x, z):
    """Archon's notice, on a post that wasn't there yesterday."""
    mp.prop(b, "gate_notice", x, z, 1.3, col=(0.62, 0.62, 0.66), lit=False)
    b.lamp(x, -0.3, z + 2.2, "b8a0ff", 5.0, 0.8)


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
    b.box(25.0, 94.0, BACK + 0.4, 12.0, 0.0, 5.9, STONE_DK, "tex_gate_rock")
    b.box(45.0, 94.0, BACK + 0.4, 12.0, 5.9, 11.9, STONE_DK, "tex_gate_rock")
    b.box(65.0, 94.0, BACK + 0.4, 12.0, 11.9, 17.9, STONE_DK, "tex_gate_rock")
    for x, z, h, s in ((16.5, 1.0, 9.0, 1), (22.5, 4.0, 8.0, 2), (29.0, 6.0, 7.4, 3), (36.5, 7.6, 9.0, 4), (43.0, 10.5, 7.6, 5), (49.5, 12.0, 7.2, 6),
                       (57.0, 13.8, 8.4, 7), (63.0, 16.8, 7.0, 8), (69.0, 18.0, 6.4, 9), (91.6, 18.0, 7.0, 10)):
        pine(b, x, 6.6 + (s % 3) * 0.8, z, h, s)
    # --- stone lanterns on the landings; two are still burning
    for x, z, lit in ((26.0, 6.0, True), (31.6, 6.0, False), (46.0, 12.0, False), (51.6, 12.0, True), (66.0, 18.0, False), (72.6, 18.0, False), (90.4, 18.0, False)):
        stone_lantern(b, x, 2.6, z, lit)
        if lit:
            b.lamp(x, 1.2, z + 1.5, "ffb060", 5.5, 1.6)
    # --- things people brought with them and put down
    for x, z, name, flip in ((27.9, 6.0, "gate_bundle", False), (30.0, 6.0, "gate_candles", False), (47.9, 12.0, "gate_bundle", True), (49.4, 12.0, "gate_umbrella", False),
                             (67.7, 18.0, "gate_blanket", False), (70.4, 18.0, "gate_bowls", False), (74.6, 18.0, "gate_bundle", False), (76.6, 18.0, "gate_candles", True),
                             (86.6, 18.0, "gate_umbrella", True), (88.4, 18.0, "gate_blanket", True)):
        mp.prop(b, name, x, z, 1.9, flip=flip, col=DIM)
    for i in range(18):  # leaves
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
    mp.load()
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
            b.box(s["x0"], s["x0"] + 9.0, FRONT, 9.0, 0.0, 21.5, (0.4, 0.38, 0.4), "tex_gate_house")
            b.box(s["x0"] - 0.3, s["x0"] + 9.0, FRONT - 0.3, 9.0, 21.5, 21.8, TILE, "tex_gate_roof")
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
