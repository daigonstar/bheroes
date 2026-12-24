#!/usr/bin/env python3
"""Build the 3D set for the Silver Arcade, four floors of games off Hikari Crossing,
from levels/centre_silver_arcade/layout.json.

    blender --background --python tools/blender/build_centre_silver_arcade.py

Writes assets/3d/centre/silver_arcade_set.glb and an editable
art_source/blender/centre_silver_arcade_set.blend. Its parts come from
build_city_centre.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import X, Z, hexcol  # noqa: E402
from build_city_centre import (CLEAN, BLUE, CYAN, DUSK, GOLD, PALE, PINK, SHADE, VIOLET, WHITE, door, door_x, floor,  # noqa: E402
                               glow_card, lasers, ledge, load_layout, open_window, place, save, slab)

BACK = 4.0
WIDTH = 1600.0
FLOORS = (0.0, Z(-162), Z(-324), Z(-486))
HUES = (PINK, CYAN, VIOLET, GOLD)


def solid(b, s):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        b.box(x0, x1, -0.7, 9.0, z0, z1, DUSK, "tex_arcade_wall")
    elif k == "floor":
        floor(b, x0, x1, z0, z1, "carpet", "arcade_wall", BACK + 0.2, PINK)
    elif k == "slab":
        slab(b, x0, x1, z0, z1, "carpet", "metal", BACK + 0.2, HUES[FLOORS.index(z1)])
    elif k == "roof":
        b.box(x0, x1, -0.6, BACK + 0.4, z0, z1, DUSK, "tex_arcade_wall")
    elif k == "step":
        ledge(b, x0, x1, z1, GOLD, 1.4)
    else:
        raise SystemExit(f"no look for a '{k}' block")


def dress(b, layout):
    right = X(WIDTH)
    b.box(0.0, right, BACK, BACK + 0.4, 0.0, 16.0, DUSK, "tex_arcade_wall")
    stairwells = ((29.4, 34.0), (6.0, 10.6), (29.4, 34.0))
    machines = (("claw_pink", "claw_blue"), ("cabinet_a", "cabinet_b", "cabinet_c"), ("cabinet_c", "cabinet_a"), ("cabinet_b", "claw_blue", "cabinet_a"))
    doors = {d["id"]: d for d in layout["doors"]}
    for f, z in enumerate(FLOORS):
        hue = HUES[f]
        # Strip lights along the wall, and a glow in every bay.
        b.box(0.0, right, BACK - 0.08, BACK, z + 3.1, z + 3.18, hexcol(hue), "neon")
        x, i = 2.4, 0
        while x < right - 1.0:
            b.lamp(x, -0.6, z + 2.6, (hue, WHITE, BLUE)[i % 3], 5.4, 1.0)
            b.lamp(x + 2.0, 2.2, z + 1.6, (hue, VIOLET)[i % 2], 5.0, 0.8)
            x += 4.2
            i += 1
        # Rows of machines, leaving the stairs, doors and prize counter clear.
        keep = [stairwells[f - 1] if f else (0, 0), stairwells[f] if f < 3 else (0, 0)]
        if f == 0:
            keep += [(1.4, 5.2), (7.6, 12.0), (16.6, 19.4), (22.6, 26.4), (35.0, 38.6)]
        if f == 1:
            keep += [(13.0, 15.0)]
        if f == 2:
            keep += [(12.6, 27.4)]  # the big game has this floor to itself
        if f == 3:
            keep += [(6.4, 8.6), (17.0, 24.2)]
        x, i = 1.4, f
        while x < right - 1.2:
            if not any(a - 0.7 < x < c + 0.7 for a, c in keep):
                place(b, machines[f][i % len(machines[f])], x, z, 1.7, mode="glow", col=(0.96, 0.96, 1.0))
                b.box(x - 0.5, x + 0.5, 1.75, 2.5, z, z + 1.6, SHADE, "tex_pale_stone")
            x += 1.75
            i += 1
    # Polite Company: the shop with the androids in the window (Volt's side mission).
    sx = door_x(doors["shop_door"], BACK - 0.1, WIDTH)
    b.box(sx - 2.2, sx + 2.2, BACK - 0.09, BACK - 0.02, 0.0, 2.9, PALE, "tex_pale_stone")
    for wx in (sx - 1.5, sx + 1.5):
        b.box(wx - 0.55, wx + 0.55, BACK - 0.14, BACK - 0.09, 0.4, 2.3, (0.36, 0.44, 0.50), "neon")
        b.box(wx - 0.6, wx + 0.6, BACK - 0.3, BACK - 0.09, 0.28, 0.4, CLEAN, "tex_pale_stone")
    b.box(sx - 1.9, sx + 1.9, BACK - 0.16, BACK - 0.09, 2.62, 2.72, hexcol(WHITE), "neon")
    door(b, "glass_doors", sx, 0.0, BACK - 0.1, WHITE)
    d = doors["street_door"]
    door(b, "glass_doors", door_x(d, BACK - 0.1, WIDTH), 0.0, BACK - 0.1, PINK)
    place(b, "capsule_machines", 36.8, 0.0, 1.7, col=(0.62, 0.62, 0.68))
    place(b, "capsule_machines", 24.5, 0.0, 2.4, col=(0.62, 0.62, 0.68))
    glow_card(b, "blade_karaoke", 21.0, 0.2, BACK - 0.3, PINK, 4.0, 0.8)
    # Outer Ward Defence: one wall of the third floor is the screen.
    z = FLOORS[2]
    b.box(12.6, 27.4, BACK - 0.5, BACK, z, z + 3.6, SHADE, "tex_pale_stone")
    b.box(12.9, 27.1, BACK - 0.56, BACK - 0.5, z + 0.3, z + 3.3, (0.22, 0.05, 0.12), "neon")
    for i in range(9):  # a skyline to shoot at
        h = (1.4, 2.1, 1.0, 1.8, 2.5, 1.2, 2.0, 1.5, 2.2)[i]
        b.box(13.2 + i * 1.52, 14.4 + i * 1.52, BACK - 0.62, BACK - 0.56, z + 0.3, z + 0.3 + h, (0.45, 0.1, 0.16), "neon")
    for x in (15.0, 20.0, 25.0):
        b.lamp(x, 1.2, z + 1.8, "ff4a6a", 6.0, 1.3)
    # The top floor's windows over the footbridge, one open.
    z, wx = FLOORS[3], X(doors["bridge_window"]["x"])
    for k in range(-2, 3):
        if k:
            b.box(wx + k * 1.7 - 0.65, wx + k * 1.7 + 0.65, BACK - 0.12, BACK - 0.06, z, z + 2.1, tuple(c * 0.5 for c in hexcol(BLUE)), "neon")
    open_window(b, wx, z, BACK - 0.14, inside="6a90e0")
    b.box(6.9, 8.1, BACK - 0.2, BACK - 0.05, z + 0.4, z + 1.9, PALE, "tex_pale_stone")  # the service panel
    b.box(7.1, 7.9, BACK - 0.24, BACK - 0.2, z + 1.2, z + 1.7, hexcol(CYAN), "neon")


def main():
    layout = load_layout("centre_silver_arcade")
    cw.clear_scene()
    b = cw.Builder("silver_arcade")
    for s in layout["solids"]:
        solid(b, s)
    lasers(b, layout)
    dress(b, layout)
    save("silver_arcade", "SilverArcadeSet", b)


if __name__ == "__main__":
    main()
