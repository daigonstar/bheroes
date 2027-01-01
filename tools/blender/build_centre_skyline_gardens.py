#!/usr/bin/env python3
"""Build the 3D set for Skyline Gardens, the tower where the clinic's donors live,
from levels/centre_skyline_gardens/layout.json.

    blender --background --python tools/blender/build_centre_skyline_gardens.py

Writes assets/3d/centre/skyline_gardens_set.glb and an editable
art_source/blender/centre_skyline_gardens_set.blend. Its parts come from
build_city_centre.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import X, Z, hexcol  # noqa: E402
from build_city_centre import (BLUE, CARD, CLEAN, CYAN, FOOTING, GOLD, PALE, PINK, SHADE, WARM, WHITE, door, door_x, floor, glow_card,  # noqa: E402
                               lamp_post, lasers, ledge, load_layout, place, save, skyline, slab)

BACK = 5.0
WIDTH = 1400.0
GALLERY, GALA, ROOF = Z(-400), Z(-670), Z(-940)


def solid(b, s):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        b.box(x0, x1, -0.7, 9.0, z0, ROOF, PALE, "tex_pale_stone")
    elif k == "lobby":
        floor(b, x0, x1, z0, z1, "marble", "pale_stone", BACK + 0.2, GOLD)
    elif k == "slab":
        slab(b, x0, x1, z0, z1, "marble", "pale_stone", BACK + 0.2, GOLD)
    elif k == "roof_garden":
        slab(b, x0, x1, z0, z1, "light_paving", "pale_stone", 9.0, CYAN)
    elif k == "planter_step":
        b.box(x0, x1, -0.5, 1.6, z1 - 0.34, z1 - 0.08, FOOTING, "tex_marble")
        b.box(x0 - 0.04, x1 + 0.04, -0.54, 1.6, z1 - 0.08, z1, FOOTING, "tex_pale_stone")
        b.box(x0, x1, -0.56, -0.5, z1 - 0.3, z1 - 0.24, hexcol(GOLD), "neon")
        b.box(x0 + 0.1, x1 - 0.1, 0.9, 1.5, z1, z1 + 0.7, PALE, "tex_hedge")
        b.lamp((x0 + x1) / 2, -0.8, z1 + 1.2, WARM, 4.5, 0.7)
    elif k == "pergola":
        ledge(b, x0, x1, z1, GOLD, 1.8, ROOF)
    else:
        raise SystemExit(f"no look for a '{k}' block")


BRASS = (0.5, 0.4, 0.24)


def dress(b, layout):
    right = X(WIDTH)
    b.box(0.0, right, BACK, BACK + 0.4, 0.0, ROOF, PALE, "tex_gala_wall")
    for z in (0.0, GALLERY, GALA):
        b.box(0.0, right, BACK - 0.1, BACK, z, z + 0.5, SHADE, "tex_marble")
        b.box(0.0, right, BACK - 0.14, BACK, z + 0.5, z + 0.56, BRASS, "tex_metal")
    # Tall windows on to the city between the panels.
    for z, h in ((1.2, 6.4), (GALLERY + 1.0, 4.0), (GALA + 0.9, 4.2)):
        for x in (6.4, 13.6, 20.8, 28.0):
            b.box(x - 1.3, x + 1.3, BACK - 0.06, BACK, z, z + h, (0.8, 0.8, 0.8), "neon", pane="pane_city")
            for sx in (x - 1.4, x + 1.3, x - 0.05):
                b.box(sx, sx + 0.1, BACK - 0.14, BACK - 0.04, z, z + h, BRASS, "tex_metal")
    # Chandeliers.
    for z, xs in ((8.4, (5.0, 13.0, 21.0)), (GALA - 1.4, (6.0, 24.0)), (ROOF - 1.6, (17.0, 23.0, 30.0))):
        for x in xs:
            b.box(x - 0.03, x + 0.03, 1.4, 1.46, z, z + 1.2, BRASS, "tex_metal")
            for i, w in enumerate((0.9, 0.6, 0.3)):
                b.box(x - w, x + w, 1.43 - w * 0.5, 1.43 + w * 0.5, z - i * 0.24, z - i * 0.24 + 0.045, (0.62, 0.48, 0.26), "tex_metal")
                n = (7, 5, 3)[i]
                for k in range(n):  # candles above each ring, cut glass below it
                    cx = x - w + 0.06 + (w * 2 - 0.12) * k / (n - 1)
                    b.gem((cx, 1.43 - w * 0.5, z - i * 0.24 + 0.13), 0.045, 0.09, (1.0, 0.86, 0.6))
                    b.gem((cx, 1.43 - w * 0.5, z - i * 0.24 - 0.07), 0.03, 0.07, (0.5, 0.52, 0.62))
            b.lamp(x, -0.2, z - 1.4, WARM, 8.0, 1.4)
    for z in (0.0, GALLERY, GALA):
        for i, x in enumerate((3.0, 9.6, 17.0, 24.4, 31.6)):
            if z == GALLERY and x > 28.0 or z == GALA and x < 13.0:
                continue
            b.lamp(x, -0.6, z + 2.2, (WARM, WHITE)[i % 2], 5.5, 0.9)
    door(b, "glass_doors", door_x(layout["doors"][0], BACK - 0.12, WIDTH), 0.0, BACK - 0.12, GOLD)
    glow_card(b, "sign_gardens", 9.4, 3.2, BACK - 0.3, GOLD, 5.0, 0.9)
    for x in (8.0, 16.6, 28.2):
        place(b, "planter", x, 0.0, 2.4, col=CARD)
    for x in (13.0, 21.4):
        place(b, "bench", x, 0.0, 2.0, col=CARD)
    # The donor wall, and the office on the gallery.
    b.box(9.4, 12.2, BACK - 0.24, BACK - 0.1, 0.8, 3.0, SHADE, "tex_pale_stone")
    for i in range(24):
        x, z = 9.7 + (i % 8) * 0.3, 1.0 + (i // 8) * 0.62
        b.box(x, x + 0.2, BACK - 0.28, BACK - 0.24, z, z + 0.34, (0.66, 0.52, 0.28), "tex_metal")
        b.box(x + 0.04, x + 0.16, BACK - 0.3, BACK - 0.28, z + 0.2, z + 0.23, (0.3, 0.22, 0.12))
        b.box(x + 0.04, x + 0.13, BACK - 0.3, BACK - 0.28, z + 0.1, z + 0.13, (0.3, 0.22, 0.12))
    door(b, "door_wood", 3.0, GALLERY, BACK - 0.12, WARM, step=False)
    door(b, "door_wood", door_x(next(d for d in layout["doors"] if d["id"] == "flat_door"), BACK - 0.12, WIDTH), GALLERY, BACK - 0.12, PINK)
    place(b, "cabinets", 6.0, GALLERY, 2.6, col=CARD)
    for x in (10.0, 18.0, 24.0):
        place(b, "planter", x, GALLERY, 2.6, col=CARD)
    # The party: tables with glasses.
    for x in (16.4, 21.6, 27.6):
        b.box(x - 0.8, x + 0.8, 1.7, 2.5, GALA + 0.55, GALA + 1.0, SHADE, "tex_marble")  # a cloth over it
        b.box(x - 0.1, x + 0.1, 2.0, 2.2, GALA, GALA + 0.9, BRASS, "tex_metal")
        for k in range(5):
            b.quad(x - 0.64 + k * 0.28, x - 0.46 + k * 0.28, GALA + 1.0, GALA + 1.3, 1.9, "pane_glassware", "glow", (0.9, 0.72, 0.4))
    # One long banner of a man they admire, in the lobby: the only room tall enough for it.
    glow_card(b, "tall_voss", 24.4, 0.6, BACK - 0.3, BLUE, 5.0, 0.7)
    # The lift's rails.
    lift = layout["platforms"][0]
    for x in (X(lift["x"]) - 0.1, X(lift["x"] + lift["w"])):
        b.box(x, x + 0.1, 1.0, 1.1, 0.0, Z(lift["y"] + lift["dy"]) + 1.6, BRASS, "tex_metal")
    # The roof: hedges, lights in the trees, the city far below them.
    b.box(0.0, 27.0, 5.2, 6.0, ROOF, ROOF + 1.9, PALE, "tex_hedge")
    b.box(27.0, 34.8, 5.2, 6.0, ROOF - 0.4, ROOF + 0.6, PALE, "tex_hedge")
    for x in (9.6, 14.6, 20.6, 25.4):
        place(b, "tree_lights", x, ROOF, 3.4, col=(0.62, 0.62, 0.68))
        b.lamp(x, 1.4, ROOF + 2.8, GOLD, 5.5, 1.0)
    for x in (12.2, 23.0):
        lamp_post(b, x, ROOF, 1.8, WHITE)
        place(b, "bench", x - 1.8, ROOF, 2.0, col=CARD)
    for x in (3.0, 7.6, 17.8):
        b.lamp(x, -0.6, ROOF + 3.0, (CYAN, PINK, WHITE)[int(x) % 3], 6.0, 0.8)
    skyline(b, -20.0, 60.0, seed=47)


def main():
    layout = load_layout("centre_skyline_gardens")
    cw.clear_scene()
    b = cw.Builder("skyline_gardens")
    for s in layout["solids"]:
        solid(b, s)
    lasers(b, layout)
    dress(b, layout)
    save("skyline_gardens", "SkylineGardensSet", b)


if __name__ == "__main__":
    main()
