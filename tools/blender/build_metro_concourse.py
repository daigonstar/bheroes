#!/usr/bin/env python3
"""Build the 3D set for the Dry Concourse, where sixty-three people live, from
levels/metro_concourse/layout.json.

    blender --background --python tools/blender/build_metro_concourse.py

Writes assets/3d/metro/concourse_set.glb and an editable .blend. The only warm
place in the ward: lamps, washing, soup, and a sky somebody is painting.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_metro as metro  # noqa: E402
from build_metro import (C, COOL, CREAM, CYAN, GRATE, GREEN, LAMP, STEEL, WARM, WOOD, X, Z,  # noqa: E402
                         cw, hexcol, place, row, sign, tall)

WIDTH, BACK = 3000.0, 6.0
GLOW = "ffb868"


def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        metro.wall(b, x0, x1, z0, z1, "tex_concourse_tile")
    elif k == "concourse_floor":
        metro.slab(b, x0, x1, z0, z1, BACK, face="tex_concourse_tile", lamp=GLOW)
    elif k == "ceiling":
        metro.ceiling(b, x0, x1, z0, z1, BACK + 0.4, ribs=6.0)
    elif k == "crate":
        metro.crate(b, x0, x1, z0, z1)
    elif k == "stall_roof":
        metro.awning_roof(b, x0, x1, z1, 0.0, WARM, GLOW, "sign_soup" if s["x"] < 1100 else None)
    elif k == "mezzanine":
        b.box(x0, x1, -0.5, BACK, z1 - 0.35, z1 - 0.06, CREAM, "tex_concourse_tile")
        b.box(x0 - 0.03, x1 + 0.03, -0.54, BACK, z1 - 0.06, z1, GRATE, "tex_platform_slab")
        b.box(x0, x1, -0.56, -0.5, z1 - 0.3, z1 - 0.2, tuple(c * 0.7 for c in hexcol(GLOW)), "neon")
        x = x0 + 0.6
        while x < x1:
            b.box(x, x + 0.4, 2.2, 2.6, 0.0, z1 - 0.35, CREAM, "tex_concourse_tile")
            b.lamp(x + 2.6, 0.4, z1 - 1.3, GLOW, 6.0, 0.8)
            x += 5.6
    elif k == "scaffold":
        metro.thin(b, x0, x1, z1, lamp=GLOW)
        for x in (x0 + 0.1, x1 - 0.2):
            b.box(x, x + 0.1, 0.8, 0.9, Z(-208), z1 + 1.0, WOOD, "tex_dark_boards")


def dress(b, layout):
    top = Z(-510)
    metro.back_wall(b, -0.5, X(WIDTH) + 0.5, 0.0, top, BACK, "tex_concourse_tile", CREAM, 7.0, GLOW)
    # Ives's sky: painted along the top of the wall over the mezzanine.
    h = tall("painted_sky", BACK - 0.9)
    row(b, ("painted_sky",), X(1500), X(2440), Z(-208) + 3.2, BACK - 0.9, col=(0.62, 0.62, 0.7))
    for x in (X(1620), X(1940), X(2260)):
        b.lamp(x, 3.4, Z(-208) + 3.2 + h * 0.5, "c8d0ff", 6.5, 0.9)
    metro.strip_lights(b, 0.0, X(1460), top - 1.6, 1.8, 6.0, LAMP, 0.6)
    for d in layout["doors"]:
        metro.door(b, d, 5.0, WIDTH, light=GREEN if d["id"] == "water_stair" else CYAN)
    sign(b, "sign_pumps", X(2770), 3.6, 4.9, GREEN)
    place(b, "station_clock", X(2190), Z(-364) + 0.9, 1.6)
    b.lamp(X(2190), 0.4, Z(-364) + 1.6, LAMP, 4.0, 0.9)
    for x, z in ((20.2, 3.0), (31.6, 2.6), (52.0, 2.4), (62.4, 3.0)):
        place(b, "washing", x, z, 3.4, col=(0.8, 0.8, 0.8))
    for x in (12.4, 15.8, 57.6, 60.8, 63.8, 67.2):
        place(b, "bed_roll", x, 0.0, 4.4, col=(0.8, 0.78, 0.76))
        b.lamp(x + 0.8, 3.0, 1.2, GLOW, 4.0, 0.6)
    place(b, "string_map", X(1660), 1.2, 2.9, col=(0.85, 0.82, 0.8))
    b.lamp(X(1660), 1.6, 2.2, LAMP, 4.0, 1.0)
    b.box(X(560) - 1.6, X(560) + 1.0, 1.3, 2.0, 0.0, 1.0, WOOD, "tex_dark_boards")  # Otta's desk
    b.box(X(560) - 1.2, X(560) - 0.8, 1.2, 1.4, 1.0, 1.35, STEEL, "tex_metal")
    b.lamp(X(560), 0.6, 1.9, GLOW, 4.5, 1.1)
    place(b, "line_map", X(400), 1.6, 5.0, col=(0.6, 0.6, 0.6))
    for x in (X(1880), X(2060)):  # a scaffold and paint pots
        b.box(x, x + 0.5, 1.6, 2.0, Z(-208), Z(-208) + 0.45, COOL, "tex_metal")
    b.cyl((X(2230), 2.0, 0.45), 0.55, 0.9, "z", C["steel_dk"], 10, "tex_metal")  # a fire in a drum
    b.box(X(2230) - 0.35, X(2230) + 0.35, 1.7, 2.3, 0.88, 1.0, hexcol("ff9040"), "neon")
    b.lamp(X(2230), 1.0, 1.5, "ff9a50", 6.0, 1.7)


def main():
    layout = metro.start("metro_concourse")
    b = cw.Builder("concourse")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    dress(b, layout)
    metro.write("concourse", b)


if __name__ == "__main__":
    main()
