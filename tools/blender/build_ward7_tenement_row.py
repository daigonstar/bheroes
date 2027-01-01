#!/usr/bin/env python3
"""Build the 3D set for Tenement Row, the street under Ward-7's rooftops, from
levels/ward7_tenement_row/layout.json.

    blender --background --python tools/blender/build_ward7_tenement_row.py

Writes assets/3d/ward7/tenement_row_set.glb and an editable
art_source/blender/ward7_tenement_row_set.blend. The drawing helpers come from
build_ward7.py (place, row, edge and sign keep every picture at one scale) and
build_cinder_ward.py.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
import ref_props_ward7 as made  # noqa: E402
from build_cinder_ward import C, X, Z, hexcol  # noqa: E402
from build_ward7 import (AMBER, BRIGHT, COOL, DIM, GRATE, OUT_DIR, RED, ROOT, STEEL, WARM,  # noqa: E402
                         catwalk, door_x, edge, place, roof_piece, row, sign, tall, work_lamp)

LAYOUT = os.path.join(ROOT, "levels", "ward7_tenement_row", "layout.json")
WALL = 2.4  # the house fronts, behind the hero
WOOD = (0.44, 0.33, 0.26)
PAPER = "ffb060"  # paper lantern light


# ---------------------------------------------------------------- blocks

def crates(b, x0, x1, z0, z1):
    made.crate_block(b, x0, x1, z0, z1 - 0.06, -0.52, 0.9)
    b.box(x0 - 0.03, x1 + 0.03, -0.54, 0.94, z1 - 0.06, z1, GRATE, "tex_plat_grate")


def stall(b, x0, x1, z, i):
    """A market stall: its awning is the platform, its counter stands behind the hero."""
    cw.awning3d(b, x0, x1, z, y_wall=1.7)
    for x in (x0 + 0.1, x1 - 0.2):
        b.box(x, x + 0.1, 1.5, 1.6, 0.0, z + 0.5, C["wood"])
    names = ("counter_1", "counter_3", "counter_4", "counter_2")
    row(b, names[i % 4:] + names[:i % 4], x0 + 0.1, x1 - 0.1, 0.0, 1.55, col=(0.8, 0.74, 0.68))
    b.lamp((x0 + x1) / 2, 0.4, min(z - 0.5, 1.6), PAPER, 4.5, 1.3)


def rail_gap(layout, s):
    """Where a balcony's railing opens for a window the hero can climb through."""
    for d in layout.get("doors", []):
        if d["style"] == "window" and d["y"] == s["y"] and s["x"] < d["x"] < s["x"] + s["w"]:
            return X(d["x"]) - 0.75, X(d["x"]) + 0.75
    return None


def open_window(b, x, z, front):
    """One of the house front's own windows, thrown open. The painted ones repeat
    every 75 game pixels across and 100 up. To move a door, change it in
    OPEN_WINDOWS (tools/slice_ward7.py) too, which lines the painting up with it."""
    y, t = WALL - 0.03, cw.TEXEL_M
    w, h = cw.piece_size("window_open_" + front)
    b.card(x - w / 2 * t, x + w / 2 * t, z - 3 * t, z + (h - 3) * t, y, "window_open_" + front, "cut", col=(0.6, 0.55, 0.52))
    b.box(x - 0.45, x + 0.45, y - 0.14, y, z - 0.1, z, BRIGHT, "tex_slab")
    b.lamp(x, y - 1.2, z + 0.6, AMBER, 3.2, 0.42)


def solid(b, s, n, gap=None):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "street":
        b.box(x0, x1, -0.55, WALL + 0.3, -0.05, 0.0, BRIGHT, "tex_paving")
        b.box(x0, x1, -0.55, -0.5, -0.5, 0.0, BRIGHT, "tex_kerb")
        b.box(x0, x1, -9.0, -0.55, -2.0, -0.5, COOL, "tex_asphalt")
    elif k == "wall":
        b.box(x0, x1, -0.55, 9.0, z0, z1, WARM, "tex_facade_brick")
        b.lamp(x1 + 0.4 if x0 < 0 else x0 - 0.4, -1.8, 2.6, AMBER, 6.0, 1.2)
    elif k == "stall":
        stall(b, x0, x1, z1, n)
    elif k == "crate":
        crates(b, x0, x1, z0, z1)
    elif k == "plank":  # boards laid across the washing lines
        b.box(x0, x1, -0.45, 0.6, z1 - 0.16, z1, BRIGHT, "tex_plat_beam")
        b.box(x0 - 0.03, x1 + 0.03, -0.49, 0.64, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        b.lamp((x0 + x1) / 2, -0.8, z1 + 1.4, PAPER, 4.0, 0.8)
        for x in (x0 + 0.15, x1 - 0.2):
            b.box(x, x + 0.05, 0.5, WALL, z1 - 0.16, z1 - 0.1, C["steel_dk"])
            b.box(x, x + 0.05, 0.5, 0.55, z1, z1 + 5.0, C["steel_dk"])
    elif k == "balcony":
        cw.fire_escape(b, x0, x1, z1, None, y_wall=WALL, gap=gap)
        b.lamp((x0 + x1) / 2, -0.6, z1 + 1.6, AMBER if n % 2 else RED, 4.0, 0.15)
    elif k == "landing":
        catwalk(b, x0, x1, z1, gap=gap)
        for x in (x0 + 0.4, x1 - 0.5):
            b.box(x, x + 0.1, 0.9, WALL, z1 - 0.2, z1 - 0.1, C["steel_dk"])
            if z1 < 2.0:  # low enough to stand on the street
                for y in (-0.38, 0.7):
                    b.box(x, x + 0.1, y, y + 0.1, 0.0, z1 - 0.2, C["steel_dk"], "tex_metal")
        b.lamp((x0 + x1) / 2, -0.6, z1 + 1.7, AMBER if n % 2 else RED, 4.5, 0.5)
    elif k == "backroom_roof":
        b.box(x0, x1, 1.1, 1.3, 0.0, z0, BRIGHT, "tex_wall_rust")
        b.box(x0 - 0.1, x1 + 0.1, -0.6, WALL, z0, z1, BRIGHT, "tex_plat_beam")
        b.box(x0 - 0.1, x1 + 0.1, -0.64, WALL, z1 - 0.07, z1, GRATE, "tex_plat_grate")
        made.fan_unit(b, (x0 + x1) / 2, 0.5, 0.0, 1.4)
        b.lamp((x0 + x1) / 2, -0.4, 1.5, PAPER, 4.5, 1.3)
    elif k == "backroom_wall":
        b.box(x0, x1, -0.55, WALL, z0, z1, BRIGHT, "tex_wall_rust")


# ---------------------------------------------------------------- dressing

def house(b, x0, x1, height, slate, shops=None, doors=(), lamps=RED):
    """One tenement: a shop floor 3 m high, then flats up past the top of the screen."""
    tint, tex = (COOL, "tex_facade_slate") if slate else (WARM, "tex_facade_brick")
    b.box(x0, x1, WALL, WALL + 8.0, 0.0, 3.0, DIM, "tex_concrete")
    b.box(x0, x1, WALL, WALL + 8.0, 3.0, height, tint, tex)
    b.box(x0, x1, WALL - 0.18, WALL, 2.95, 3.25, BRIGHT, "tex_slab")
    b.box(x0 - 0.1, x1 + 0.1, WALL - 0.3, WALL + 8.0, height, height + 0.4, BRIGHT, "tex_slab")
    for x in (x0, x1 - 0.3):
        b.box(x, x + 0.3, WALL - 0.12, WALL, 0.0, height, tint, "tex_concrete")
    if shops:
        names = [f"shutter_{i}" for i in shops]
        x, i, y = x0 + 0.7, 0, WALL - 0.04
        w = cw.piece_size("shutter_1")[0] * cw.TEXEL_M * cw.depth_scale(y)
        while x + w < x1 - 0.4:
            if not any(abs(x + w / 2 - d) < w / 2 + 0.95 for d in doors):
                place(b, names[i % len(names)], x + w / 2, 0.0, y, col=(0.8, 0.76, 0.76))
                i += 1
            x += w + 0.35
    for i, x in enumerate((x0 + (x1 - x0) * 0.25, x0 + (x1 - x0) * 0.75)):
        b.lamp(x, WALL - 2.0, 5.2, lamps if i else AMBER, 7.5, 1.3)
        b.lamp(x, WALL - 2.0, 9.6, AMBER if i else lamps, 7.5, 1.1)


def doorway(b, x, z=0.0, piece="door3d_tenement", light=AMBER):
    y = WALL - 0.08
    w, h = (v * cw.TEXEL_M * cw.depth_scale(y) for v in cw.piece_size(piece))
    b.box(x - w / 2 - 0.14, x + w / 2 + 0.14, y + 0.02, WALL + 0.1, z, z + h + 0.16, BRIGHT, "tex_concrete")
    place(b, piece, x, z, y, col=(0.5, 0.46, 0.46))
    cw.doorstep(b, x, y, z, w)
    b.lamp(x, y - 0.9, z + h * 0.6, light, 3.6, 0.45)


def lantern_string(b, x0, x1, z, y=0.9):
    x = x0
    w = cw.piece_size("lanterns")[0] * cw.TEXEL_M * cw.depth_scale(y)
    while x + w <= x1 + 0.1:
        place(b, "lanterns", x + w / 2, z, y, mode="glow", col=(0.85, 0.85, 0.85))
        b.lamp(x + w / 2, y - 1.0, z + 0.3, PAPER, 6.0, 1.2)
        x += w


def dress(b, layout):
    # House fronts, left to right, with the doors you can use lined up with the exits.
    house(b, 0.0, 14.0, 17.0, False, (1, 2), doors=(2.4,))
    house(b, 14.0, 30.5, 15.0, True, (2, 3, 1), doors=(29.0,))
    house(b, 33.0, 47.0, 16.0, False, (4, 1), doors=(46.0,))
    house(b, 47.0, 62.5, 14.0, True, (3, 1, 2))
    house(b, 62.5, 84.0, 17.5, False, (1, 3), doors=(65.0,))
    house(b, 86.5, 100.5, 19.0, True, (1, 2), doors=(99.0,))
    house(b, 100.5, 116.0, 18.0, False, (2, 1), doors=(104.0,))
    # Doors on the street, open windows up on the balconies.
    for d in layout.get("doors", []):
        if d["style"] == "window":
            open_window(b, X(d["x"]), Z(d["y"]), "slate" if X(d["x"]) < 30.5 else "brick")
        else:
            doorway(b, door_x(d, WALL, 4640.0), Z(d["y"]))
    for x in (2.4, 46.0, 65.0):  # homes nobody will open
        doorway(b, x)
    # Two alleys between the houses, lit from inside so they read as openings.
    for x0, x1, col in ((30.5, 33.0, "b45cff"), (84.0, 86.5, RED)):
        b.box(x0, x1, WALL + 7.0, WALL + 7.3, 0.0, 14.0, COOL, "tex_facade_slate")
        b.box(x0, x1, WALL, WALL + 7.0, -0.05, 0.0, BRIGHT, "tex_paving")
        b.lamp((x0 + x1) / 2, WALL + 3.0, 2.6, col, 7.0, 2.0)
        place(b, "sign_vent_pink", (x0 + x1) / 2, 3.2, WALL + 6.8, mode="glow")
    # The night market: lanterns over the stalls, signs on the walls behind.
    lantern_string(b, 38.0, 76.0, 4.3)
    for piece, x, z, col in (("sign_kanji_orange", 17.5, 3.6, AMBER), ("sign_cyan_pink", 36.0, 3.7, "ff5cb8"),
                             ("sign_kanji_orange", 58.0, 3.6, AMBER), ("sign_cyan_pink", 71.5, 3.7, "3ff0ff"),
                             ("sign_red_circuit", 114.2, 3.3, RED),
                             ("sign_arrow", 107.5, 4.8, RED)):
        sign(b, piece, x, z, WALL - 0.2, col)
    # Washing between the flats.
    for x, z in ((9.0, 6.6), (24.6, 9.0), (56.0, 9.0), (90.0, 5.4), (105.0, 12.2)):
        place(b, "laundry", x, z, 1.5, col=(0.5, 0.45, 0.5))
    # Street furniture, all behind the hero.
    for piece, x, y in (("trash_can", 5.6, 1.3), ("crates", 12.6, 1.5), ("junction_box", 16.0, 2.2), ("trash_can", 34.6, 1.4),
                        ("crates", 50.6, 1.5), ("smoke_vent", 62.4, 1.8), ("crates", 73.0, 1.4), ("trash_can", 87.6, 1.4),
                        ("cabinets", 92.0, 1.8), ("crates", 111.6, 1.5)):
        roof_piece(b, piece, x, 0.0, y)
    for piece, x, z in (("graffiti_a", 11.4, 0.6), ("graffiti_c", 86.0, 0.7), ("graffiti_b", 93.6, 0.8)):
        place(b, piece, x, z, WALL - 0.14)
    for x in (4.0, 13.4, 32.0, 86.0, 97.0, 110.0):
        work_lamp(b, x, 0.0, AMBER)


def main():
    with open(LAYOUT) as f:
        layout = json.load(f)
    cw.clear_scene()
    mats = cw.make_materials()
    root = cw.bpy.data.objects.new("TenementRowSet", None)
    cw.bpy.context.scene.collection.objects.link(root)
    b = cw.Builder("row")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n, rail_gap(layout, s))
    cw.build_gates3d(b, layout.get("gates", []))
    dress(b, layout)
    far = cw.Builder("skyline", chunked=False)
    cw.skyline(far, -40.0, 160.0, 26.0, 40.0, 10.0, 26.0, (0.40, 0.27, 0.34), 31, uv_scale=0.36,
               tex_pool=("tex_city_tenement", "tex_city_industrial"), signs=True)
    objs = b.to_objects(mats, root) + far.to_objects(mats, root)
    cw.export_glb(os.path.join(OUT_DIR, "tenement_row_set.glb"))
    cw.bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, "ward7_tenement_row_set.blend"), compress=True)
    print(f"set: {len(objs)} objects")


if __name__ == "__main__":
    main()
