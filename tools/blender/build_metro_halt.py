#!/usr/bin/env python3
"""Build the 3D set for Meridian Halt, the old Line 4 station, from
levels/metro_halt/layout.json.

    blender --background --python tools/blender/build_metro_halt.py

Writes assets/3d/metro/halt_set.glb and an editable .blend. The station the city
was proud of: arches, brass, enamel, and one train that is still waiting.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_metro as metro  # noqa: E402
from build_metro import BLUE, COLD, COOL, GRATE, LAMP, STEEL, X, Z, cw, hexcol, place, row, sign  # noqa: E402

WIDTH, BACK = 3000.0, 6.4
TILE = (0.42, 0.41, 0.38)
BRASS = "ffc878"
SIGNS = (840.0, 2640.0)  # the two big signs; no lamp hangs in front of them


def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        metro.wall(b, x0, x1, z0, z1, "tex_halt_tile")
    elif k == "halt_floor":
        metro.slab(b, x0, x1, z0, z1, BACK, face="tex_halt_tile", lamp=BRASS)
    elif k == "ceiling":
        metro.ceiling(b, x0, x1, z0, z1, BACK + 0.4, "tex_halt_tile", 6.0)
    elif k == "crate":
        metro.crate(b, x0, x1, z0, z1)
    elif k == "stall_roof":
        metro.awning_roof(b, x0, x1, z1, 0.0, COOL, BRASS)
    elif k == "scaffold":
        metro.thin(b, x0, x1, z1, lamp=BRASS)
        for x in (x0 + 0.2, x1 - 0.26):
            b.box(x, x + 0.06, 0.4, 0.46, z1, Z(-510), STEEL, "tex_metal")
    elif k == "mezzanine":
        b.box(x0, x1, -0.5, 4.6, z1 - 0.35, z1 - 0.06, TILE, "tex_halt_tile")
        b.box(x0 - 0.03, x1 + 0.03, -0.54, 4.6, z1 - 0.06, z1, GRATE, "tex_platform_slab")
        b.box(x0, x1, -0.56, -0.5, z1 - 0.3, z1 - 0.2, tuple(c * 0.7 for c in hexcol(BRASS)), "neon")
        row(b, ("catwalk_1",), x0, x1, z1 - 0.95, 4.5, col=(0.62, 0.58, 0.5))
        for x in (x0 + 0.4, x1 - 0.8):
            b.box(x, x + 0.4, 2.4, 2.8, 0.0, z1 - 0.35, TILE, "tex_halt_tile")
        x = x0 + 1.4
        while x < x1:
            b.lamp(x, -0.4, z1 + 1.6, BRASS, 6.0, 0.8)
            b.lamp(x, 0.6, z1 - 1.4, LAMP, 5.5, 0.8)
            x += 5.0


def dress(b, layout):
    top = Z(-510)
    metro.back_wall(b, -0.5, X(WIDTH) + 0.5, 0.0, top, BACK, "tex_halt_tile", TILE)
    x = 3.6
    while x < 75.0:  # great arches, with a lamp hung in each
        cw.arch_rib(b, x, 0.0, 3.4, 9.6, BACK, 14)
        if min(abs(x - X(s)) for s in SIGNS) > 4.6:
            b.box(x - 0.04, x + 0.04, 3.6, 3.68, 6.2, top, STEEL, "tex_metal")
            b.cyl((x, 3.64, 5.9), 0.4, 0.4, "z", tuple(c * 0.8 for c in hexcol(BRASS)), 10, "neon")
        b.lamp(x, 2.4, 6.4, BRASS, 9.0, 1.1)
        b.lamp(x, 4.0, 2.6, LAMP, 6.5, 0.7)
        x += 7.2
    sign(b, "sign_meridian_halt", X(SIGNS[0]), 4.4, 4.8, BRASS)
    sign(b, "sign_line4", X(SIGNS[1]), 4.3, 4.8, BRASS)
    for x in (X(760), X(1900)):
        place(b, "line_map", x, 1.5, 5.4, col=(0.5, 0.5, 0.48))
    place(b, "station_clock", X(1990), 5.0, 3.0)
    # A Line 4 car at the platform, doors shut, lights low: ready to go.
    metro.car(b, X(2130), X(2130) + 14.0, 0.0, 3.8, tint=(0.6, 0.54, 0.44), lit=True)
    for x in (X(2230), X(2420), X(2600)):
        b.lamp(x, 2.4, 1.9, LAMP, 6.0, 1.0)
    for x in (X(700), X(1240), X(2060)):
        place(b, "cargo", x, 0.0, 3.4, col=(0.5, 0.46, 0.44))
    for d in layout["doors"]:
        light = {"line_four": "ffc46a", "shrine_stair": "a878ff", "pump_tunnel": "8af0c0"}.get(d["id"], COLD)
        if d["id"] == "line_four":
            metro.tunnel_mouth(b, metro.door_x(d, 4.8, WIDTH), 4.8, 0.0, light)
        else:
            metro.door(b, d, 5.4, WIDTH, light=light)
    b.lamp(X(2860), 1.4, 2.4, BLUE, 6.0, 1.0)


def main():
    layout = metro.start("metro_halt")
    b = cw.Builder("halt")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    dress(b, layout)
    metro.write("halt", b)


if __name__ == "__main__":
    main()
