#!/usr/bin/env python3
"""Build the 3D set for Harbour Row, the fishing street behind Dock 19's gate,
from levels/dock19_harbour_row/layout.json.

    blender --background --python tools/blender/build_dock19_harbour_row.py

Writes assets/3d/dock19/harbour_row_set.glb and an editable .blend. The harbour
pieces come from build_dock19.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_dock19 as dock  # noqa: E402
from build_dock19 import (BRIGHT, C, COOL, FIRE, GRATE, SODIUM, STEEL, TEAL, WARM, WOOD, X, Z,  # noqa: E402
                          cw, hexcol, place, sign)

WALL = 2.4  # the loft fronts, behind the hero
OIL = "ffc478"  # oil lamps in the windows
WIDTH = 4400.0


def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        dock.wall(b, x0, x1, z0, z1, "tex_loft_front")
    elif k == "quay":
        dock.quay(b, x0, x1, 9.0)
    elif k == "crate":
        dock.crates(b, x0, x1, z0, z1)
    elif k == "gallery":  # the lofts' outside galleries
        dock.tier(b, x0, x1, z1, WALL, OIL, n)
    elif k == "plank":  # boards tied across the net poles
        b.box(x0, x1, -0.45, 0.7, z1 - 0.16, z1 - 0.05, WOOD, "tex_dark_boards")
        b.box(x0 - 0.03, x1 + 0.03, -0.49, 0.74, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        for x in (x0 + 0.2, x1 - 0.34):
            b.box(x, x + 0.14, 0.75, 0.9, 0.0, z1 + 2.6, WOOD, "tex_dark_boards")
        b.box(x0 - 0.4, x1 + 0.4, 0.78, 0.86, z1 + 2.4, z1 + 2.5, WOOD, "tex_dark_boards")
        b.lamp((x0 + x1) / 2, -0.8, z1 + 1.4, OIL, 5.0, 1.0)
    elif k == "backroom_roof":
        b.box(x0, x1, 1.1, 1.3, 0.0, z0, WARM, "tex_loft_front")
        b.box(x0 - 0.1, x1 + 0.1, -0.6, WALL, z0, z1, BRIGHT, "tex_plat_beam")
        b.box(x0 - 0.1, x1 + 0.1, -0.64, WALL, z1 - 0.07, z1, GRATE, "tex_plat_grate")
        place(b, "cargo", (x0 + x1) / 2, 0.0, 1.0)
        b.lamp((x0 + x1) / 2, -0.4, 1.5, OIL, 4.5, 1.2)
    elif k == "backroom_wall":
        b.box(x0, x1, -0.55, WALL, z0, z1, BRIGHT, "tex_loft_front")


def loft(b, x0, x1, height, tint, dark=False):
    """One net loft: weatherboard front, deep eaves, a hoist beam under the roof."""
    b.box(x0, x1, WALL, WALL + 6.6, 0.0, height, tint, "tex_loft_front")
    b.box(x0 - 0.3, x1 + 0.3, WALL - 0.7, WALL + 6.8, height, height + 0.35, BRIGHT, "tex_slab")
    b.hull([(x0 - 0.3, WALL - 0.7, height + 0.35), (x1 + 0.3, WALL - 0.7, height + 0.35),
            (x1 + 0.3, WALL + 6.8, height + 0.35), (x0 - 0.3, WALL + 6.8, height + 0.35),
            (x0 + 0.2, WALL + 2.8, height + 2.2), (x1 - 0.2, WALL + 2.8, height + 2.2),
            (x1 - 0.2, WALL + 3.4, height + 2.2), (x0 + 0.2, WALL + 3.4, height + 2.2)], COOL, "tex_slab")
    for x in (x0, x1 - 0.25):
        b.box(x, x + 0.25, WALL - 0.1, WALL, 0.0, height, WOOD, "tex_dark_boards")
    mid = (x0 + x1) / 2
    b.box(mid - 0.12, mid + 0.12, WALL - 1.7, WALL, height - 0.7, height - 0.45, WOOD, "tex_dark_boards")
    b.box(mid - 0.03, mid + 0.03, WALL - 1.5, WALL - 1.44, height - 2.0, height - 0.7, C["steel"])
    e = 0.7 if dark else 1.3
    for i, x in enumerate((x0 + (x1 - x0) * 0.25, x0 + (x1 - x0) * 0.75)):
        b.lamp(x, WALL - 2.0, 2.4, OIL if i else SODIUM, 7.0, e)
        b.lamp(x, WALL - 2.0, 6.4, SODIUM if i else OIL, 7.0, e)


def moored_boat(b, x, y, bob=0.0, light=True):
    place(b, "boat", x, dock.SEA - 0.35 + bob, y, col=(0.8, 0.76, 0.74))
    if light:
        b.box(x - 0.1, x + 0.1, y - 0.1, y, dock.SEA + 3.0, dock.SEA + 3.2, hexcol(OIL), "neon")
        b.lamp(x, y - 1.6, dock.SEA + 2.4, OIL, 6.0, 1.2)
        dock.streak(b, x, y - 1.0, OIL, 0.3)


def dress(b, layout):
    dock.sea(b, -20.0, 130.0)
    # Lofts in rows, with the harbour in the gaps.
    loft(b, -0.2, 9.6, 8.0, WARM)
    loft(b, 11.4, 24.2, 11.0, COOL)
    loft(b, 25.0, 34.6, 7.5, WARM)
    loft(b, 47.0, 61.6, 8.0, WARM)
    loft(b, 62.6, 71.0, 6.5, COOL)
    loft(b, 84.0, 98.4, 9.0, WARM, dark=True)
    for d in layout["doors"]:
        x = dock.door_x(d, WALL, WIDTH)
        if d["id"] == "slip_door":  # a stair head on the open slipway
            x = X(d["x"])
            b.box(x - 1.7, x + 1.7, 2.4, 5.0, 0.0, 3.3, BRIGHT, "tex_wall_rust")
            b.box(x - 1.9, x + 1.9, 2.0, 5.2, 3.3, 3.5, BRIGHT, "tex_slab")
            dock.door(b, x, 2.3)
        elif d["id"] == "breakwater_door":
            x = X(d["x"])
            b.box(x - 2.6, x + 5.0, 2.4, 6.0, 0.0, 4.6, BRIGHT, "tex_quay_face")
            b.box(x - 2.8, x + 5.0, 2.1, 6.2, 4.6, 4.9, BRIGHT, "tex_slab")
            dock.door(b, x, 2.3)
        else:
            dock.door(b, x, WALL - 0.08, 0.0, "door3d_tenement")
    for x in (28.0, 57.4, 66.6, 88.6):  # homes with nobody left to answer
        dock.door(b, x, WALL - 0.08, 0.0, "door3d_tenement", OIL)
    # The open net yard, with the drying poles.
    for x in (36.4, 41.4):
        place(b, "nets", x, 0.0, 3.2, col=(0.85, 0.82, 0.8))
    moored_boat(b, 39.5, 11.0)
    moored_boat(b, 44.6, 13.0, 0.1, False)
    for x in (31.8, 52.0):
        place(b, "fish_rack", x, 0.0, 1.7, col=(0.85, 0.82, 0.8))
    # Marek's canteen: the only warm door on the Row.
    sign(b, "sign_canteen", 50.2, 3.4, WALL - 0.2, FIRE)
    b.box(52.2, 56.0, WALL - 0.1, WALL, 1.1, 2.4, tuple(c * 0.8 for c in hexcol(OIL)), "neon")
    for x in (52.1, 53.4, 54.7, 55.9):
        b.box(x, x + 0.12, WALL - 0.18, WALL - 0.08, 1.0, 2.5, WOOD, "tex_dark_boards")
    b.box(52.0, 56.2, WALL - 0.7, WALL, 0.92, 1.04, WOOD, "tex_dark_boards")
    cw.awning3d(b, 51.6, 56.6, 3.0, y_front=0.9, y_wall=WALL)
    b.lamp(54.0, 0.6, 1.8, OIL, 7.0, 2.2)
    b.cyl((56.9, 1.7, 0.45), 0.4, 0.9, "z", (0.2, 0.2, 0.24), 10, "tex_metal")  # the stock pot
    # The slip: boats hauled out, one never finished.
    for x, y in ((73.6, 6.4), (81.0, 7.4)):
        place(b, "boat", x, 0.0, y, col=(0.7, 0.66, 0.66))
        b.lamp(x, y - 2.4, 1.8, SODIUM, 6.0, 1.3)
    dock.portal_crane(b, 78.0, 24.0, 1.0)
    # The ferry stage, and the ferry that never leaves.
    b.box(99.4, 103.0, 2.0, 3.6, 2.7, 2.9, WOOD, "tex_dark_boards")
    for x in (99.5, 102.8):
        b.box(x, x + 0.12, 2.0, 2.12, 0.0, 2.7, WOOD, "tex_dark_boards")
        b.box(x, x + 0.12, 3.4, 3.52, 0.0, 2.7, WOOD, "tex_dark_boards")
    b.lamp(101.2, 1.0, 2.1, TEAL, 5.0, 1.4)
    dock.ship(b, 88.0, 124.0, 14.0, 5.0, "tex_hull_red", 0.36, WARM, OIL)
    dock.ship(b, 10.0, 60.0, 34.0, 7.0)
    for x, y in ((44.0, 2.9), (76.6, 3.4), (98.8, 3.2)):
        dock.floodlight(b, x, y)
    for x in (4.6, 24.6, 46.4, 61.9, 83.2, 95.0):
        dock.work_lamp(b, x, 0.0, SODIUM)
    for piece, x, y in (("cargo", 6.6, 1.6), ("cargo", 60.4, 1.6), ("cargo", 94.0, 1.6), ("cargo", 104.0, 2.6)):
        place(b, piece, x, 0.0, y, col=STEEL)
    for x in (34.9, 72.0, 98.9):
        b.box(x - 0.06, x + 0.06, 1.95, 2.05, 0.0, 2.3, C["steel_dk"], "tex_metal")
        place(b, "lifebelt", x, 1.2, 1.9, col=STEEL)
    dock.bollards(b, 36.0, 46.0, 6.6, 4.8)
    dock.bollards(b, 98.0, 110.0, 6.6, 4.8)
    for x in (37.0, 42.5, 74.0, 80.0, 99.0, 104.5):
        dock.streak(b, x, 20.0, SODIUM, 0.6)


def main():
    layout = dock.load_layout("dock19_harbour_row")
    cw.clear_scene()
    b = cw.Builder("row")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    cw.build_gates3d(b, layout.get("gates", []))
    dress(b, layout)
    far = cw.Builder("skyline", chunked=False)
    dock.horizon(far, -20.0, 130.0, 17)
    dock.write("harbour_row", b, far)


if __name__ == "__main__":
    main()
