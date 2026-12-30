#!/usr/bin/env python3
"""Build the 3D set for the Cold Store, the freezers under Ward-7's
slaughterhouse, from levels/ward7_cold_store/layout.json.

    blender --background --python tools/blender/build_ward7_cold_store.py

Writes assets/3d/ward7/cold_store_set.glb and an editable
art_source/blender/ward7_cold_store_set.blend.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import C, X, Z  # noqa: E402
from build_ward7 import BRIGHT, COLD, COOL, DIM, GRATE, OUT_DIR, RED, ROOT, STEEL, door_x, edge, lasers3d, place, roof_piece, row, tall  # noqa: E402
import ref_props_ward7 as made  # noqa: E402
from build_ward7_tenement_row import solid as row_solid  # noqa: E402

LAYOUT = os.path.join(ROOT, "levels", "ward7_cold_store", "layout.json")
BACK = 4.0  # the tiled back wall
TOP = Z(-370)  # underside of the ceiling
CELLS = (39.0, 57.0)  # where the Hollows stand, warmer than the rest


def shelf(b, x0, x1, z):
    """A freezer rack: a steel shelf to stand on, with uprights and boxed stock behind."""
    b.box(x0, x1, -0.5, 1.5, z - 0.16, z - 0.05, BRIGHT, "tex_plat_beam")
    b.box(x0 - 0.03, x1 + 0.03, -0.54, 1.5, z - 0.05, z, GRATE, "tex_plat_grate")
    for x in (x0, x1 - 0.3):
        edge(b, "hazard_edge", x, x + 0.3, z - 0.16, z, -0.55)
    for x in (x0 + 0.05, x1 - 0.17):
        b.box(x, x + 0.12, 1.3, 1.45, 0.0, z + 1.2, STEEL, "tex_metal")
    b.box(x0, x1, 1.32, 1.4, z + 1.1, z + 1.2, STEEL, "tex_metal")
    b.lamp((x0 + x1) / 2, -0.8, z + 1.5, COLD, 4.5, 0.6)


def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "floor":
        b.box(x0, x1, -0.7, BACK + 0.2, z1 - 0.12, z1, BRIGHT, "tex_abattoir_floor")
        b.box(x0, x1, -0.7, BACK + 0.2, z0, z1 - 0.12, COOL, "tex_abattoir_tile")
        row(b, ("pipe_run",), x0, x1, z1 - 1.5, -0.76)
        x = x0 + 2.5
        while x < x1:
            b.lamp(x, -2.2, z1 - 1.3, COLD, 5.0, 0.5)
            x += 6.0
    elif k == "ceiling":
        b.box(x0, x1, -0.7, BACK + 0.4, z0, z1, BRIGHT, "tex_wall_rust")
        b.box(x0, x1, -0.76, -0.7, z0, z0 + 0.12, STEEL, "tex_plat_beam")
    elif k == "wall":
        b.box(x0, x1, -0.7, 9.0, z0, z1, BRIGHT, "tex_abattoir_tile")
    elif k == "shelf":
        shelf(b, x0, x1, z1)
    else:
        row_solid(b, s, n)


def dress(b, layout):
    right = X(3800)
    b.box(0.0, right, BACK, BACK + 0.4, -3.0, TOP, COOL, "tex_abattoir_tile")
    b.box(0.0, right, BACK - 0.08, BACK, 0.0, 0.5, DIM, "tex_slab")
    b.box(0.0, right, BACK - 0.12, BACK, 4.4, 4.7, C["rust"], "tex_metal")
    # Strip lights in two rows: cold over the aisles, warm where Mina keeps the heaters on.
    x, i = 2.0, 0
    while x < right - 1.0:
        warm = CELLS[0] < x < CELLS[1]
        for z, y in ((TOP - 0.5, 0.8), (4.9, 3.6)):
            place(b, "fluoro_warm" if warm else "fluoro", x, z, y, mode="glow",
                  col=(1.0, 0.4, 0.4) if i % 6 == 5 and not warm else (1, 1, 1))
        b.lamp(x, 1.6, 4.2, "ffb060" if warm else (RED if i % 6 == 5 else COLD), 7.0, 1.4)
        b.lamp(x + 2.0, -0.8, 7.2, COLD, 7.0, 0.9)
        x += 4.6
        i += 1
    # The old line still carries wrapped sides through the first aisle and the loading bay.
    b.box(0.5, right - 0.5, 2.6, 2.75, 7.6, 7.75, C["steel"], "tex_metal")
    x, i = 5.0, 0
    while x < right - 5.0:
        if not (CELLS[0] - 2 < x < CELLS[1] + 9 or 28.5 < x < 38.0):
            piece = "cold_slab" if i % 4 != 3 else "hook"
            if piece == "hook":
                made.rail_hook(b, x, 7.8, 2.67, 2.8)
            else:
                place(b, piece, x, 7.65 - tall(piece, 2.5), 2.5,
                      col=(0.74, 0.68, 0.74), flip=i % 2 == 0)
        x += 1.65
        i += 1
    usable = tuple(door_x(d, BACK, 3800.0) for d in layout.get("doors", []))
    for x in (15.4, 23.0, 71.6, 80.0) + usable:
        made.freezer_door(b, x, BACK, 0.0, 2.9, col=(0.62, 0.65, 0.7))
        if x in usable:  # only a door you can use is lit and has a step
            b.lamp(x, 2.2, 2.3, COLD, 4.5, 0.9)
            cw.doorstep(b, x, BACK - 0.14, 0.0, 1.7)
    # The cells: bars folded back, heaters, crates of folded clothes.
    for x in (42.6, 46.4, 50.4, 54.4):
        place(b, "pen_bars", x, 0.0, 2.9, col=(0.5, 0.46, 0.46))
        b.box(x - 0.5, x + 0.5, 2.0, 2.2, 0.15, 0.75, C["steel_dk"], "tex_metal")
        for j in range(3):
            b.box(x - 0.42, x + 0.42, 1.98, 2.0, 0.25 + j * 0.16, 0.32 + j * 0.16, (0.95, 0.4, 0.16), "neon")
        b.lamp(x, 0.8, 1.2, "ff9a50", 6.0, 1.5)
    for piece, x, y in (("crates", 41.0, 2.2), ("cabinets", 9.0, 2.6), ("junction_box", 26.6, 2.4), ("crates", 67.6, 1.8),
                        ("crates", 76.0, 1.8), ("cabinets", 89.4, 1.8), ("smoke_vent", 27.9, 2.6)):
        roof_piece(b, piece, x, 0.0, y)
    # The drain between the two halves.
    b.box(X(1180), X(1500), BACK - 0.2, BACK, -5.0, 0.0, STEEL, "tex_wall_rust")
    b.box(X(1180), X(1500), -0.4, BACK, -2.4, -2.2, (0.3, 0.42, 0.5), "tex_wall_rust")
    for k in range(9):  # light on the water
        x = X(1180) + 0.3 + k * 0.86
        b.box(x, x + 0.5 + k % 3 * 0.16, -0.42, -0.4, -2.27 - k % 2 * 0.07, -2.24 - k % 2 * 0.07, (0.2, 0.5, 0.6), "neon")
    b.lamp(X(1340), 0.0, -1.0, "5ac8ff", 6.0, 1.8)


def main():
    with open(LAYOUT) as f:
        layout = json.load(f)
    cw.clear_scene()
    mats = cw.make_materials()
    root = cw.bpy.data.objects.new("ColdStoreSet", None)
    cw.bpy.context.scene.collection.objects.link(root)
    b = cw.Builder("cold")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    cw.build_gates3d(b, layout.get("gates", []))
    lasers3d(b, layout)
    dress(b, layout)
    objs = b.to_objects(mats, root)
    cw.export_glb(os.path.join(OUT_DIR, "cold_store_set.glb"))
    cw.bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, "ward7_cold_store_set.blend"), compress=True)
    print(f"set: {len(objs)} objects")


if __name__ == "__main__":
    main()
