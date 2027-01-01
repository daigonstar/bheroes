#!/usr/bin/env python3
"""Build the 3D set for the Back Lanes, behind the shops on Hikari Crossing,
from levels/centre_backstreets/layout.json.

    blender --background --python tools/blender/build_centre_backstreets.py

Writes assets/3d/centre/backstreets_set.glb and an editable
art_source/blender/centre_backstreets_set.blend. Its parts come from
build_city_centre.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import C, X, Z, hexcol  # noqa: E402
from build_city_centre import (BLUE, CARD, CYAN, DUSK, GOLD, PALE, PINK, SHADE, VIOLET, WARM, WHITE, door, door_x, edge, glow_card,  # noqa: E402
                               lasers, ledge, load_layout, place, save, skyline, tower)

BACK = 2.2
WIDTH = 2400.0


def solid(b, s):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        b.box(x0, x1, -0.7, 9.0, z0, z1, DUSK, "tex_back_brick")
    elif k == "lane":
        b.box(x0, x1, -0.7, BACK + 0.2, z1 - 0.12, z1, PALE, "tex_wet_road")
        b.box(x0, x1, -0.66, BACK + 0.2, z0, z1 - 0.12, SHADE, "tex_back_brick")
        for i in range(10):
            b.lamp(x0 + 3 + i * 6, -2.2, z1 - 1.3, (WARM, PINK)[i % 2], 5.0, 0.6)
    elif k == "bins":
        b.box(x0, x1, -0.55, 1.0, z0, z1 - 0.06, (0.3, 0.42, 0.4), "tex_metal")
        b.box(x0 - 0.05, x1 + 0.05, -0.6, 1.05, z1 - 0.06, z1, PALE, "tex_plate")
    elif k == "fire":
        ledge(b, x0, x1, z1, WARM, 1.6)
        edge(b, "plat_truss", x0, x1, z1 - 0.88, z1 - 0.2, -0.48, col=(0.5, 0.5, 0.56))
    elif k == "low_roof":
        b.box(x0, x1, -0.6, BACK, z0, z1 - 0.08, DUSK, "tex_back_brick")
        b.box(x0 - 0.1, x1 + 0.1, -0.66, BACK, z1 - 0.08, z1, PALE, "tex_plate")
        b.box(x0, x1, -0.7, -0.66, z0 + 0.1, z0 + 0.2, hexcol(GOLD), "neon")
    elif k == "shelf":
        b.box(x0, x1, -0.4, 1.2, z1 - 0.14, z1, (0.5, 0.36, 0.26), "tex_wood")
        b.box(x0, x1, -0.44, -0.4, z1 - 0.12, z1 - 0.06, hexcol(GOLD), "neon")
    else:
        raise SystemExit(f"no look for a '{k}' block")


def dress(b, layout):
    right = X(WIDTH)
    # The backs of the bright shops: brick, pipes, lodging-house windows.
    for i, (x0, x1, top, tex) in enumerate(((0.0, 15.5, 13.0, "back_brick"), (15.5, 26.5, 7.5, "back_brick"), (26.5, 37.5, 15.0, "back_brick"),
                                            (37.5, 49.0, 11.0, "back_brick"), (49.0, right, 16.0, "back_brick"))):
        y = BACK + (0.0, 0.3, 0.0, 0.4, 0.0)[i]
        b.box(x0, x1, y, y + 5.0, 0.0, top, PALE if i % 2 else DUSK, "tex_" + tex)
        b.box(x0 - 0.1, x1 + 0.1, y - 0.15, y + 5.0, top, top + 0.3, PALE, "tex_pale_stone")
        x = x0 + 1.6
        n = 0
        while x < x1 - 1.0:
            for z in (3.6, 6.4, 9.2, 12.0):
                if z + 1.6 < top and not (15.5 < x < 26.5):
                    lit = (n * 7 + int(z)) % 5 < 2
                    b.box(x - 0.6, x + 0.6, y - 0.06, y, z, z + 1.4, tuple(c * (0.75 if lit else 0.2) for c in hexcol(WARM if lit else BLUE)), "neon")
                    b.box(x - 0.75, x + 0.75, y - 0.14, y, z - 0.12, z, PALE, "tex_pale_stone")
            x += 2.3
            n += 1
    for i, x in enumerate((3.0, 8.4, 14.0, 21.0, 28.6, 34.0, 40.0, 45.4, 51.0, 56.6)):
        b.box(x - 0.35, x + 0.35, BACK - 0.5, BACK, 2.85, 2.95, C["steel_dk"], "tex_metal")
        b.box(x - 0.3, x + 0.3, BACK - 0.46, BACK - 0.1, 2.78, 2.85, hexcol(WARM if i % 3 else CYAN), "neon")
        b.lamp(x, 0.2, 2.3, WARM if i % 3 else CYAN, 6.0, 1.1)
        b.lamp(x + 2.2, -0.5, 6.2, (PINK, BLUE)[i % 2], 6.5, 0.8)
    b.box(0.0, right, BACK - 0.3, BACK - 0.16, 3.1, 3.24, SHADE, "tex_metal")
    for d in layout["doors"]:
        if d["id"] == "drinks_machine":  # it hums, and it isn't plugged in
            x, y = door_x(d, 1.5, WIDTH), 1.5
            b.box(x - 0.85, x + 0.85, y, y + 0.7, 0.0, 2.7, (0.5, 0.14, 0.2), "tex_metal")
            b.box(x - 0.7, x + 0.7, y - 0.04, y, 1.2, 2.5, tuple(c * 0.28 for c in hexcol(WHITE)), "neon", pane="")
            for k in range(12):
                cx, cz = x - 0.6 + (k % 4) * 0.33, 1.28 + (k // 4) * 0.42
                b.quad(cx - 0.03, cx + 0.21, cz - 0.02, cz + 0.34, y - 0.08, "pane_bottle", "glow", tuple(0.25 + v * 0.75 for v in hexcol((PINK, CYAN, GOLD, BLUE)[k * 5 % 4])))
            b.box(x - 0.5, x + 0.5, y - 0.06, y, 0.35, 0.7, (0.03, 0.03, 0.05), "neon")
            b.lamp(x, y - 1.2, 1.8, WHITE, 4.5, 1.1)
            continue
        door(b, "door_service", door_x(d, BACK - 0.35, WIDTH), 0.0, BACK - 0.35, WARM)
    # Rei's wall.
    for x in (6.6, 10.0, 13.2):
        place(b, "missing_posters", x, 0.75, BACK - 0.32, col=(0.6, 0.58, 0.56))
    # The pawnshop, open to the lane.
    b.box(27.6, 37.4, 1.9, 2.1, 0.0, 6.6, (0.3, 0.22, 0.2), "tex_wood")
    for x in (28.9, 31.6, 34.3):
        place(b, "pawn_shelves", x, 0.0, 1.6, col=(0.6, 0.56, 0.54))
        place(b, "pawn_shelves", x, 2.95, 1.6, col=(0.5, 0.47, 0.46))
    glow_card(b, "blade_pawn", 36.6, 1.2, 1.4, GOLD, 4.5, 1.0)
    for x in (30.0, 34.6):
        b.lamp(x, 0.0, 3.2, GOLD, 5.5, 1.3)
        b.lamp(x, 0.0, 5.4, WARM, 4.5, 0.8)
    b.box(26.6, 27.6, 0.4, 2.4, 0.0, 6.7, DUSK, "tex_back_brick")
    # The lodging house, and the clinic's quiet van.
    door(b, "door_wood", 43.6, 0.0, BACK + 0.3, WARM, step=False)
    glow_card(b, "blade_hotel", 45.4, 3.2, BACK, BLUE, 4.5, 0.9)
    b.box(50.4, 54.8, 0.9, BACK + 0.0, 0.4, 2.9, SHADE, "tex_clinic_tile")
    b.box(51.6, 53.9, 0.86, 0.9, 1.75, 2.55, (0.3, 0.34, 0.42), "neon", pane="pane_glass")
    b.box(50.4, 54.8, 0.8, 1.0, 2.86, 2.98, SHADE, "tex_metal")
    for x in (50.5, 54.5):
        b.box(x, x + 0.16, 0.84, 0.9, 0.9, 1.15, (0.8, 0.16, 0.16), "neon")
    b.box(50.4, 54.8, 0.84, 0.9, 1.5, 1.62, hexcol(CYAN), "neon")
    for x in (51.0, 53.4):
        b.box(x, x + 0.7, 0.86, 1.2, 0.0, 0.65, C["steel_dk"])
    for piece, x in (("smoke_vent", 18.6), ("crates", 24.4), ("crates", 40.2), ("cabinets", 58.0)):
        place(b, piece, x, 0.0, 1.4, col=CARD)
    for piece, x, z, col in (("blade_ramen", 5.0, 3.4, WARM), ("blade_bar", 14.9, 3.3, PINK), ("blade_books", 40.25, 3.3, GOLD)):
        glow_card(b, piece, x, z, BACK - 0.3, col, 4.5, 0.9)
    # The crossing's towers, over the roofs.
    tower(b, 10.0, 24.0, 18.0, 0.0, 24.0, "tower_violet", crown=PINK)
    tower(b, 36.0, 50.0, 22.0, 0.0, 28.0, "tower_blue", crown=CYAN)
    glow_card(b, "tall_voss", 20.0, 9.0, 17.0, VIOLET, 12.0, 1.8)
    skyline(b, -20.0, 85.0, seed=31)
    b.lamp(18.0, 1.0, 8.6, WHITE, 6.0, 0.6)


def main():
    layout = load_layout("centre_backstreets")
    cw.clear_scene()
    b = cw.Builder("backstreets")
    for s in layout["solids"]:
        solid(b, s)
    lasers(b, layout)
    dress(b, layout)
    save("backstreets", "BackstreetsSet", b)


if __name__ == "__main__":
    main()
