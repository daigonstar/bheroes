#!/usr/bin/env python3
"""Build the 3D set for the Freight Canyon, the container yard under Ward-7's
cranes, from levels/ward7_freight_canyon/layout.json.

    blender --background --python tools/blender/build_ward7_freight_canyon.py

Writes assets/3d/ward7/freight_canyon_set.glb and an editable
art_source/blender/ward7_freight_canyon_set.blend.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import C, X, Z  # noqa: E402
from build_ward7 import (AMBER, BRIGHT, COOL, OUT_DIR, RED, ROOT, STEEL, WARM,  # noqa: E402
                         catwalk, container, door_x, place, sign, work_lamp)
from build_ward7_tenement_row import crates, doorway  # noqa: E402
from build_ward7_tenement_row import solid as row_solid  # noqa: E402

LAYOUT = os.path.join(ROOT, "levels", "ward7_freight_canyon", "layout.json")
BACK = 3.4  # the first row of stacked containers behind the hero
BOX_H = 2.5  # one container is this tall
PAINT = ("tex_container_red", "tex_container_teal", "tex_wall_rust")


def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "yard":
        b.box(x0, x1, -0.6, BACK + 6.0, -0.06, 0.0, BRIGHT, "tex_asphalt")
        b.box(x0, x1, -0.62, -0.56, -0.5, 0.0, BRIGHT, "tex_kerb")
        b.box(x0, x1, -9.0, -0.6, -2.0, -0.5, COOL, "tex_asphalt")
        for y in (1.5, 2.5):  # crane rails set in the ground
            b.box(x0, x1, y, y + 0.12, 0.0, 0.05, STEEL, "tex_plat_grate")
    elif k == "wall":
        b.box(x0, x1, -0.55, 9.0, z0, z1, WARM, "tex_wall_rust")
        b.lamp(x1 + 0.6 if x0 < 0 else x0 - 0.6, -1.8, 2.6, AMBER, 6.0, 1.2)
    elif k == "crate":
        crates(b, x0, x1, z0, z1)
    elif k.startswith("container_"):
        container(b, x0, x1, z0, z1, k, hung=False)
    elif k == "gantry":
        catwalk(b, x0, x1, z1)
        for x in (x0 + 0.3, x1 - 0.36):
            b.box(x, x + 0.06, 0.8, 0.86, z1, z1 + 9.0, C["steel"])
        b.lamp((x0 + x1) / 2, -1.2, z1 + 1.5, AMBER if n % 2 else RED, 5.0, 0.8)
    else:
        row_solid(b, s, n)


def white_hand(b, x, z, y):
    """The painted mark on the three crates that never left."""
    c = (0.95, 0.92, 0.86)
    b.box(x - 0.16, x + 0.16, y - 0.02, y, z, z + 0.34, c, "lit", grime=0)
    for i in range(4):
        fx = x - 0.16 + i * 0.085
        b.box(fx, fx + 0.065, y - 0.02, y, z + 0.36, z + (0.62, 0.7, 0.68, 0.58)[i], c, "lit", grime=0)
    b.box(x + 0.18, x + 0.32, y - 0.02, y, z + 0.14, z + 0.22, c, "lit", grime=0)


def crane(b, x, y):
    z = 0.0
    while z < 18.0:
        z += place(b, "lattice_tower", x, z, y, col=STEEL)[1]
    b.box(x - 1.5, x + 1.5, y - 0.4, y + 2.0, z, z + 1.8, WARM, "tex_wall_rust")
    b.box(x - 1.1, x + 1.1, y - 0.46, y - 0.4, z + 0.5, z + 1.3, C["n_sodium"], "neon")
    b.lamp(x, y - 2.0, 5.5, AMBER, 9.0, 1.6)


def dress(b, layout):
    right = X(4800)
    # Containers stacked behind the yard, with gaps that show the skyline.
    x, i = 0.6, 0
    heights = (3, 2, 4, 1, 3, 3, 2, 4, 2, 1, 3, 4, 2, 3, 1, 3, 2, 4)
    while x < right - 5.0:
        h, w = heights[i % len(heights)], 5.6 + (i % 3) * 0.6
        for j in range(h):
            shift = 0.25 * ((i + j) % 3 - 1)
            b.box(x + shift, x + shift + w, BACK, BACK + 5.0, j * BOX_H, (j + 1) * BOX_H - 0.06,
                  (WARM, COOL, BRIGHT)[(i + j) % 3], PAINT[(i * 2 + j) % 3])
            for px in (x + shift, x + shift + w - 0.14):
                b.box(px, px + 0.14, BACK - 0.05, BACK, j * BOX_H, (j + 1) * BOX_H - 0.06, C["steel_dk"], "tex_metal")
        b.lamp(x + w / 2, BACK - 2.2, 1.9, AMBER if i % 3 else RED, 6.5, 1.3)
        if h > 1:
            b.lamp(x + w / 2, BACK - 2.2, 5.4, RED if i % 2 else "b45cff", 7.0, 1.0)
        x += w + (1.8 if i % 4 == 3 else 0.35)
        i += 1
    for cx in (34.0, 66.0, 98.0):
        crane(b, cx, 2.9)
    x = 33.0
    while x < 100.0:  # the jib that carries the hoists
        x += place(b, "lattice_girder", x + 3.36, 10.4, 3.0, col=STEEL)[0]
    # The operator's office, lit, before the open yard.
    b.box(33.2, 37.6, 2.2, 3.2, 0.0, 2.9, BRIGHT, "tex_wall_rust")
    b.box(33.0, 37.8, 1.9, 3.3, 2.9, 3.1, BRIGHT, "tex_slab")
    place(b, "win3d_ticket", 34.5, 0.95, 2.1, col=(0.8, 0.76, 0.7))
    place(b, "door3d_ticket", 36.6, 0.0, 2.1, col=(0.6, 0.55, 0.55))
    b.lamp(35.4, 0.6, 1.9, "ffb060", 5.0, 1.3)
    for d in layout.get("doors", []):
        if d["y"] == 0:
            doorway(b, door_x(d, 2.32, 4800.0), 0.0, "door3d_ticket")
        else:  # the ladder up to the cranes
            zf = Z(d["y"])
            cw.strip(b, "ladder_long", X(d["x"]) - 0.5, X(d["x"]) + 0.5, zf, zf + 9.0, 0.9, scale=cw.depth_scale(0.9))
            b.lamp(X(d["x"]), -0.8, zf + 1.8, AMBER, 4.5, 0.9)
    # The sealed harbour gate at the far end.
    gx, w = 118.0, cw.piece_size("door_vault_tall")[0] * cw.TEXEL_M * cw.depth_scale(2.6)
    b.box(gx - w / 2 - 1.2, 120.0, 2.7, 3.3, 0.0, 6.4, BRIGHT, "tex_plate")
    place(b, "door_vault_tall", gx, 0.0, 2.6, col=STEEL)
    sign(b, "sign_arrow", gx - 0.2, 4.2, 2.6, RED)
    b.lamp(gx, 0.4, 2.4, RED, 5.5, 1.2)
    # White hands on the three crates in Dov's side quest.
    white_hand(b, 24.0, Z(-200) - 1.7, -0.64)
    white_hand(b, 87.4, Z(-190) + 0.7, 1.55)
    b.box(86.8, 89.2, 1.6, 3.0, Z(-190), Z(-190) + 2.4, BRIGHT, "tex_container_teal")
    white_hand(b, 104.6, 0.9, 1.06)
    for piece, x, y in (("trash_can", 8.0, 1.6), ("crates", 31.6, 1.7), ("junction_box", 43.0, 1.6), ("crates", 50.6, 1.7),
                        ("cabinets", 60.4, 1.8), ("smoke_vent", 73.6, 1.8), ("crates", 92.0, 1.7), ("trash_can", 107.4, 1.6)):
        place(b, piece, x, 0.0, y, col=STEEL)
    for x in (6.0, 29.6, 40.4, 48.0, 56.0, 63.4, 72.0, 82.6, 93.4, 108.6):
        work_lamp(b, x, 0.0, AMBER)
    for piece, x, z, col in (("sign_red_circuit", 46.0, 3.4, RED), ("sign_kanji_orange", 69.8, 3.2, AMBER),
                             ("sign_red_circuit", 95.6, 3.6, RED)):
        sign(b, piece, x, z, BACK - 0.15, col)


def main():
    with open(LAYOUT) as f:
        layout = json.load(f)
    cw.clear_scene()
    mats = cw.make_materials()
    root = cw.bpy.data.objects.new("FreightCanyonSet", None)
    cw.bpy.context.scene.collection.objects.link(root)
    b = cw.Builder("yard")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    cw.build_gates3d(b, layout.get("gates", []))
    dress(b, layout)
    far = cw.Builder("skyline", chunked=False)
    cw.skyline(far, -40.0, 165.0, 26.0, 40.0, 6.0, 20.0, (0.40, 0.27, 0.34), 41, uv_scale=0.36,
               tex_pool=("tex_city_tenement", "tex_city_industrial"), signs=True)
    cw.skyline(far, -60.0, 190.0, 58.0, 86.0, 14.0, 34.0, (0.30, 0.23, 0.36), 43, uv_scale=0.24, signs=True)
    objs = b.to_objects(mats, root) + far.to_objects(mats, root)
    cw.export_glb(os.path.join(OUT_DIR, "freight_canyon_set.glb"))
    cw.bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, "ward7_freight_canyon_set.blend"), compress=True)
    print(f"set: {len(objs)} objects")


if __name__ == "__main__":
    main()
