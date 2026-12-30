#!/usr/bin/env python3
"""Build the 3D set for the Oath Hall, the Red Circuit's den under Block 9, from
levels/ward7_oath_hall/layout.json.

    blender --background --python tools/blender/build_ward7_oath_hall.py

Writes assets/3d/ward7/oath_hall_set.glb and an editable
art_source/blender/ward7_oath_hall_set.blend.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import C, X, Z  # noqa: E402
from build_ward7 import AMBER, BRIGHT, COOL, DIM, GRATE, OUT_DIR, RED, ROOT, STEEL, door_x, place, roof_piece, sign  # noqa: E402

LAYOUT = os.path.join(ROOT, "levels", "ward7_oath_hall", "layout.json")
BACK = 4.2
TOP = Z(-370)
LACQUER = (0.62, 0.13, 0.11)
TIMBER = (0.40, 0.27, 0.23)
WALL = (0.66, 0.48, 0.42)
PAPER = "ffb060"


def solid(b, s):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "boards":
        b.box(x0, x1, -0.7, BACK + 0.2, z1 - 0.1, z1, BRIGHT, "tex_dark_boards")
        b.box(x0, x1, -0.7, BACK + 0.2, z0, z1 - 0.1, BRIGHT, "tex_concrete")
        b.box(x0, x1, -0.78, -0.7, -0.42, 0.0, LACQUER, "tex_dark_boards")
        x = x0 + 2.0
        while x < x1:  # foundation posts and low lamps, so the ground below isn't black
            b.box(x - 0.2, x + 0.2, -0.95, -0.7, z0, -0.42, TIMBER, "tex_dark_boards")
            b.lamp(x + 2.0, -2.4, -1.4, AMBER if int(x) % 8 < 4 else RED, 6.0, 1.3)
            x += 4.0
    elif k == "ceiling":
        b.box(x0, x1, -0.7, BACK + 0.4, z0, z1, DIM, "tex_dark_boards")
    elif k == "wall":
        b.box(x0, x1, -0.7, 9.0, z0, z1, COOL, "tex_concrete")
    elif k == "beam":
        b.box(x0, x1, -0.45, 0.9, z1 - 0.3, z1 - 0.05, TIMBER, "tex_dark_boards")
        b.box(x0 - 0.05, x1 + 0.05, -0.5, 0.95, z1 - 0.05, z1, GRATE, "tex_dark_boards")
        for x in (x0 - 0.05, x1 - 0.1):  # lacquered end caps
            b.box(x, x + 0.15, -0.54, 0.98, z1 - 0.34, z1 + 0.02, LACQUER, "lit")
        for x in (x0 + 0.3, x1 - 0.5):
            b.box(x, x + 0.2, 0.9, 1.1, 0.0 if z1 < 2 else z1 - 1.0, z1 - 0.05, TIMBER, "tex_dark_boards")
            b.box(x, x + 0.2, 1.1, BACK, z1 - 0.3, z1 - 0.1, TIMBER, "tex_dark_boards")
        b.lamp((x0 + x1) / 2, -0.8, z1 + 1.4, AMBER, 4.5, 0.5)


def torii(b, x, y, h=5.4, w=5.6):
    """A red gate: two leaning posts, a tie beam and a curved lintel."""
    for side in (-1, 1):
        px = x + side * w / 2
        b.hull([(px - 0.22 + side * 0.25, y - 0.22, 0.0), (px + 0.22 + side * 0.25, y - 0.22, 0.0),
                (px + 0.22 + side * 0.25, y + 0.22, 0.0), (px - 0.22 + side * 0.25, y + 0.22, 0.0),
                (px - 0.2, y - 0.2, h), (px + 0.2, y - 0.2, h), (px + 0.2, y + 0.2, h), (px - 0.2, y + 0.2, h)], LACQUER)
        b.box(px - 0.34 + side * 0.25, px + 0.34 + side * 0.25, y - 0.34, y + 0.34, 0.0, 0.4, C["black"])
    b.box(x - w / 2 - 0.5, x + w / 2 + 0.5, y - 0.16, y + 0.16, h - 1.3, h - 0.95, LACQUER)
    b.box(x - 0.24, x + 0.24, y - 0.1, y + 0.1, h - 0.95, h, LACQUER)
    # The lintel is level across the middle and only its ends turn up.
    reach = w / 2 + 1.1
    for z, t, over, col in ((h, 0.34, 0.0, LACQUER), (h + 0.34, 0.2, 0.15, C["black"])):
        b.box(x - reach * 0.6, x + reach * 0.6, y - 0.3, y + 0.3, z, z + t, col)
        for side in (-1, 1):
            for r0, r1, up0, up1 in ((0.6, 0.85, 0.0, 0.07), (0.85, 1.0, 0.07, 0.2)):
                x0, x1 = x + side * reach * r0, x + side * (reach * r1 + (over if r1 == 1.0 else 0.0))
                pts = [(x0, y - 0.3, z + up0), (x1, y - 0.3, z + up1), (x1, y + 0.3, z + up1), (x0, y + 0.3, z + up0)]
                pts += [(px, py, pz + t) for px, py, pz in pts]
                b.hull(pts, col)


def banner(b, x, z0, z1, y):
    b.box(x - 0.65, x + 0.65, y, y + 0.04, z0, z1, (0.5, 0.1, 0.1), "tex_corrugated")
    b.box(x - 0.75, x + 0.75, y - 0.04, y + 0.08, z1, z1 + 0.1, TIMBER)
    c = (0.95, 0.85, 0.75)
    mid = (z0 + z1) / 2 + 0.3
    b.box(x - 0.05, x + 0.05, y - 0.03, y, mid - 0.7, mid + 0.7, c, "lit", grime=0)
    for dx, dz, w, h in ((-0.36, 0.0, 0.1, 0.6), (0.36, 0.0, 0.1, 0.6), (-0.24, 0.34, 0.2, 0.1), (0.24, 0.34, 0.2, 0.1)):
        b.box(x + dx - w / 2, x + dx + w / 2, y - 0.03, y, mid + dz - h / 2, mid + dz + h / 2, c, "lit", grime=0)


def taiko(b, x, y, r=0.95):
    b.cyl((x, y, 1.6), r, 1.1, "y", LACQUER, 12)
    b.cyl((x, y - 0.57, 1.6), r * 0.9, 0.06, "y", (0.86, 0.76, 0.6), 12)
    for side in (-1, 1):
        b.box(x + side * 0.7 - 0.09, x + side * 0.7 + 0.09, y - 0.4, y + 0.4, 0.0, 1.0, TIMBER, "tex_dark_boards")
    b.box(x - 1.0, x + 1.0, y - 0.45, y + 0.45, 0.0, 0.16, TIMBER, "tex_dark_boards")


def lanterns(b, x0, x1, z, y=1.4):
    x, w = x0, cw.piece_size("lanterns")[0] * cw.TEXEL_M * cw.depth_scale(y)
    while x + w <= x1:
        place(b, "lanterns", x + w / 2, z, y, mode="glow", col=(0.85, 0.8, 0.8))
        b.lamp(x + w / 2, y - 1.0, z + 0.3, PAPER, 6.0, 1.0)
        x += w * 1.6


def dress(b, layout):
    right = X(3300)
    b.box(0.0, right, BACK, BACK + 0.3, 0.0, TOP, WALL, "tex_dark_boards")
    # Paper screens between timber posts, lit from the rooms behind.
    x, i = 6.4, 0
    while x < 73.0:
        b.box(x, x + 4.4, BACK - 0.06, BACK, 0.35, 3.95, (0.52, 0.44, 0.40), "tex_shoji")
        b.box(x - 0.45, x, BACK - 0.3, BACK, 0.0, TOP, LACQUER if i % 3 == 0 else TIMBER, "tex_dark_boards")
        b.lamp(x + 2.2, BACK - 1.6, 2.2, PAPER, 5.5, 0.9)
        if i % 2:
            b.lamp(x + 2.2, BACK - 2.0, 6.2, PAPER, 7.0, 0.9)  # keeps the wall above the screens readable
        x += 4.85
        i += 1
    b.box(6.0, 73.4, BACK - 0.2, BACK, 3.95, 4.25, TIMBER, "tex_dark_boards")
    for x in range(8, 74, 9):
        b.box(x, x + 0.35, -0.4, BACK, 8.5, 8.9, TIMBER, "tex_dark_boards")
        b.lamp(x + 4.0, 1.0, 7.4, RED, 8.0, 1.2)
    lanterns(b, 12.0, 39.0, 5.3)
    lanterns(b, 62.0, 74.0, 5.3)
    # The way in: bare cellar, then the first gate.
    torii(b, 9.6, 2.4, 4.6, 4.4)
    # The hall itself: the big gate, drums and the oath banners.
    torii(b, 51.0, 3.2)
    for x in (43.4, 46.0, 56.0, 58.6):
        banner(b, x, 4.5, 7.6, BACK - 0.4)
    taiko(b, 44.6, 3.2)
    taiko(b, 57.4, 3.2)
    b.box(49.4, 52.6, 3.4, 4.1, 0.0, 0.7, TIMBER, "tex_dark_boards")  # the altar
    sign(b, "sign_red_circuit", 51.0, 0.75, BACK - 0.3, RED)
    for x in (42.2, 60.0):
        b.lamp(x, -0.6, 2.4, RED, 7.0, 1.3)
    b.lamp(51.0, 0.6, 3.4, AMBER, 7.0, 1.3)
    # Name tags on red cord, hanging in the rafters.
    for i in range(26):
        x = 20.6 + i * 0.66
        drop = 0.4 + 0.22 * ((i * 7) % 5)
        b.box(x, x + 0.03, 1.5, 1.53, 8.6 - drop, 8.6, (0.7, 0.12, 0.12), "lit")
        b.box(x - 0.09, x + 0.12, 1.48, 1.55, 8.1 - drop, 8.6 - drop, (0.78, 0.6, 0.42), "lit")
    # Back room: swords on a rack, and a closed platform behind glass.
    for i in range(6):
        b.box(70.0, 73.2, 1.3, 1.36, 0.35 + i * 0.16, 0.4 + i * 0.16, C["steel"] if i % 2 else LACQUER, "lit")
    b.box(73.4, right, BACK - 0.5, BACK, 0.0, 5.4, (0.24, 0.21, 0.23), "tex_tunnel_tiles")
    place(b, "door_hazard_tall", 74.75, 0.0, BACK - 0.62, col=STEEL)
    sign(b, "sign_arrow", 74.8, 3.4, BACK - 0.62, RED)
    for d in layout.get("doors", []):
        y = (BACK if d["x"] < 2800 else BACK - 0.5) - 0.12
        x = door_x(d, y, 3300.0)
        place(b, "door3d_noodle", x, 0.0, y, col=(0.7, 0.62, 0.58))
        b.lamp(x, 1.8, 2.0, PAPER, 4.5, 1.0)
        cw.doorstep(b, x, y, 0.0, 1.7)
    for piece, x, y in (("crates", 6.0, 3.0), ("cabinets", 16.0, 3.4), ("trash_can", 66.2, 3.2), ("crates", 77.0, 2.8)):
        roof_piece(b, piece, x, 0.0, y)


def main():
    with open(LAYOUT) as f:
        layout = json.load(f)
    cw.clear_scene()
    mats = cw.make_materials()
    root = cw.bpy.data.objects.new("OathHallSet", None)
    cw.bpy.context.scene.collection.objects.link(root)
    b = cw.Builder("oath")
    for s in layout["solids"]:
        solid(b, s)
    dress(b, layout)
    objs = b.to_objects(mats, root)
    cw.export_glb(os.path.join(OUT_DIR, "oath_hall_set.glb"))
    cw.bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, "ward7_oath_hall_set.blend"), compress=True)
    print(f"set: {len(objs)} objects")


if __name__ == "__main__":
    main()
