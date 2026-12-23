#!/usr/bin/env python3
"""Build the 3D set for the Robing Cars, three train cars the Choir lives in,
from levels/metro_robing/layout.json.

    blender --background --python tools/blender/build_metro_robing.py

Writes assets/3d/metro/robing_set.glb and an editable .blend. Cream panels,
candles, and shelves of what people gave away.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_metro as metro  # noqa: E402
from build_metro import BRIGHT, C, COLD, COOL, CREAM, GRATE, LAMP, STEEL, VIOLET, X, Z, cw, hexcol, place, tall  # noqa: E402

WIDTH, BACK = 3000.0, 4.2
JOINS = (1240.0, 2140.0)  # where one car ends and the next begins


def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        metro.wall(b, x0, x1, z0, z1, "tex_plate")
    elif k == "car_floor":
        b.box(x0, x1, -0.6, BACK, -0.1, 0.0, BRIGHT, "tex_car_floor")
        b.box(x0, x1, -0.6, 0.4, -1.1, -0.1, STEEL, "tex_metal")
        metro.water(b, x0, x1, -1.9, -7.0, 0.4)
        x = x0 + 2.0
        while x < x1:
            b.cyl((x, -0.3, -1.4), 0.5, 0.3, "y", C["steel_dk"], 12, "tex_metal")
            b.box(x + 1.6, x + 2.2, -0.7, -0.6, -0.55, -0.42, hexcol(VIOLET), "neon")
            b.lamp(x + 1.9, -1.9, -0.9, VIOLET, 5.0, 1.0)
            x += 5.0
    elif k == "car_roof":
        b.box(x0, x1, -0.6, BACK + 0.3, z0, z1, CREAM, "tex_plate")
        b.box(x0, x1, -0.66, -0.6, z0, z0 + 0.5, STEEL, "tex_plat_beam")
    elif k == "seats":
        b.box(x0, x1, -0.5, 1.3, 0.0, z1 - 0.12, (0.34, 0.3, 0.42), "tex_car_floor")
        b.box(x0 - 0.03, x1 + 0.03, -0.54, 1.3, z1 - 0.12, z1, (0.36, 0.42, 0.62), "tex_car_floor")
        b.lamp((x0 + x1) / 2, -1.4, z1 + 0.6, LAMP, 4.0, 0.8)
    elif k == "rack":
        b.box(x0, x1, -0.45, 1.0, z1 - 0.14, z1 - 0.05, STEEL, "tex_plat_beam")
        b.box(x0 - 0.03, x1 + 0.03, -0.5, 1.0, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        for x in (x0 + 0.2, (x0 + x1) / 2, x1 - 0.26):  # poles to the ceiling, as in any train
            b.box(x, x + 0.06, 0.3, 0.36, z1, Z(-250), (0.7, 0.68, 0.6), "tex_metal")
        b.lamp((x0 + x1) / 2, -0.9, z1 + 1.1, LAMP if n % 2 else VIOLET, 5.0, 0.7)


def dress(b, layout):
    top = Z(-250)
    # One picture high: doors and windows in the end cars, windows in the middle
    # one. Above it the wall is plain, up to the roof.
    high = cw.piece_size("car_inside")[1] * cw.TEXEL_M
    ends = [-0.5] + [X(j) for j in JOINS] + [X(WIDTH) + 0.5]
    for i, (x0, x1) in enumerate(zip(ends, ends[1:])):
        b.box(x0, x1, BACK, BACK + 0.3, 0.0, high, CREAM, "tex_car_window" if i % 2 else "tex_car_inside")
    b.box(-0.5, X(WIDTH) + 0.5, BACK - 0.25, BACK + 0.3, high, top, CREAM, "tex_plate")
    b.box(-0.5, X(WIDTH) + 0.5, BACK - 0.32, BACK - 0.2, high - 0.08, high + 0.12, STEEL, "tex_plat_beam")
    x = 2.4
    i = 0
    while x < 74.0:
        place(b, "fluoro", x, top - 0.9, 1.6, mode="glow", col=(1.0, 0.86, 0.66) if i % 4 != 2 else (0.5, 0.36, 0.7))
        b.lamp(x, 0.4, top - 1.8, LAMP if i % 4 != 2 else VIOLET, 7.0, 0.7)
        x += 4.6
        i += 1
    for j in JOINS:  # the rubber walls between cars
        for k in range(4):
            b.box(X(j) - 0.8 + k * 0.4, X(j) - 0.6 + k * 0.4, 2.4 + k % 2 * 0.3, BACK, 0.0, top, (0.34, 0.3, 0.46), "tex_metal")
        b.box(X(j) - 1.0, X(j) + 1.0, 0.8, BACK, top - 0.8, top, COOL, "tex_plat_beam")
        b.lamp(X(j), 0.8, 2.0, VIOLET, 6.0, 1.5)
    # The vestry: shelf after shelf of glass, floor to roof.
    x = X(1450)
    w = cw.piece_size("reed_shelf")[0] * cw.TEXEL_M * cw.depth_scale(3.0)
    while x + w < X(2100):
        for z in (0.0, tall("reed_shelf", 3.0)):
            place(b, "reed_shelf", x + w / 2, z, 3.0, mode="glow", col=(0.72, 0.7, 0.75))
        b.lamp(x + w / 2, 1.4, 2.4, "c8a0ff", 5.5, 1.1)
        x += w + 0.1
    for x in (X(700), X(2600)):
        place(b, "reed_shelf", x, 0.0, 3.4, mode="glow", col=(0.66, 0.64, 0.7))
        b.lamp(x, 2.0, 1.6, "c8a0ff", 5.0, 0.9)
    for x in (X(540), X(1190), X(1400), X(2200), X(2760)):
        place(b, "candles", x, 0.0, 2.2, mode="glow")
        b.lamp(x, 1.2, 0.7, "d0a0ff", 4.0, 0.9)
    for x in (X(620), X(1160), X(2320), X(2520)):
        place(b, "fork_banner", x, 1.2, BACK - 0.4, col=(0.8, 0.76, 0.86))
    for x in (X(840), X(990), X(2700)):
        place(b, "bed_roll", x, 0.0, 3.2, col=(0.55, 0.5, 0.7))
    for d in layout["doors"]:
        metro.door(b, d, BACK - 0.3, WIDTH, light=COLD)


def main():
    layout = metro.start("metro_robing")
    b = cw.Builder("robing")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    dress(b, layout)
    metro.write("robing", b)


if __name__ == "__main__":
    main()
