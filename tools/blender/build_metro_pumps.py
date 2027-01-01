#!/usr/bin/env python3
"""Build the 3D set for the Pump Rooms, a shaft with the ward's whole water
supply in it, from levels/metro_pumps/layout.json.

    blender --background --python tools/blender/build_metro_pumps.py

Writes assets/3d/metro/pumps_set.glb and an editable .blend. Wet brick, green
lamps and three pumps as tall as a house.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_metro as metro  # noqa: E402
from build_metro import (BRIGHT, C, COLD, COOL, CYAN, GREEN, LAMP, STEEL, X, Z, cw, edge, hexcol, sign)  # noqa: E402

WIDTH, BACK = 1800.0, 6.4
BRICK = (0.44, 0.47, 0.47)


def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        metro.wall(b, x0, x1, z0, z1, "tex_pump_wall")
    elif k == "pump_floor":
        metro.slab(b, x0, x1, z0, z1, 1.4, "tex_plat_grate", "tex_pump_wall", line=False, lamp=GREEN)
        metro.water(b, x0, x1, z1 - 0.05, 1.4, BACK)
    elif k == "ceiling":
        metro.ceiling(b, x0, x1, z0, z1, BACK + 0.4, "tex_pump_wall")
    elif k == "landing":
        b.box(x0, x1, -0.6, BACK, z0, z1 - 0.1, COOL, "tex_pump_wall")
        b.box(x0, x1 + 0.05, -0.65, BACK, z1 - 0.1, z1, BRIGHT, "tex_platform_slab")
        edge(b, "hazard_edge", x0, x1, z1 - 0.4, z1 - 0.1, -0.67)
        for x in (1.6, 7.6):
            b.lamp(x, -1.8, z1 - 0.8, GREEN, 5.0, 0.9)
    elif k == "tier":
        metro.thin(b, x0, x1, z1, lamp=GREEN if n % 2 else LAMP, e=0.7)
    elif k == "pipe_walk":
        metro.thin(b, x0, x1, z1, brace=5.0, lamp=GREEN, e=0.9)
        # The pipe each valve is on.
        px0, px1 = (21.2, 34.2) if x0 < 30.0 else (x0 - 0.5, x1 + 0.5)
        b.cyl(((px0 + px1) / 2, 2.6, z1 + 1.1), 0.5, px1 - px0, "x", (0.5, 0.42, 0.36), 10, "tex_wall_rust")
        for x in (px0, px1):  # and where it turns back into the wall
            b.cyl((x, (2.1 + BACK) / 2, z1 + 1.1), 0.5, BACK - 2.1, "y", (0.44, 0.37, 0.32), 10, "tex_wall_rust")
            b.cyl((x, BACK - 0.1, z1 + 1.1), 0.72, 0.2, "y", C["steel_dk"], 10, "tex_metal")
        for x in (x0 + 1.6, x1 - 1.6):
            b.cyl((x, 2.6, z1 + 1.1), 0.66, 0.3, "x", C["steel"], 10, "tex_metal")


def pump(b, x, y, h, running):
    """One of the three: a standing cylinder with a rocking beam on top."""
    b.cyl((x, y, h / 2), 1.7, h, "z", (0.44, 0.46, 0.44), 14, "tex_wall_rust")
    for z in (0.5, h * 0.35, h * 0.7, h - 0.4):
        b.cyl((x, y, z), 1.9, 0.35, "z", C["steel"], 14, "tex_metal")
    metro.bar(b, x - 2.6, h + 1.4, x + 2.6, h + 0.6, y - 0.3, 0.7, (0.5, 0.42, 0.36), "tex_wall_rust")
    b.box(x - 0.4, x + 0.4, y - 0.4, y + 0.4, h, h + 1.1, STEEL, "tex_metal")
    for dx, z in ((-2.35, h + 1.35), (2.35, h + 0.65)):  # the rods that tie the beam to the floor
        b.cyl((x + dx, y - 0.1, z / 2), 0.09, z, "z", C["steel"], 8, "tex_metal")
        b.cyl((x + dx, y - 0.1, 0.25), 0.3, 0.5, "z", C["steel_dk"], 10, "tex_metal")
    b.box(x - 0.5, x + 0.5, y - 1.86, y - 1.74, 2.0, 2.6, C["steel_dk"], "tex_metal")
    for k in range(3):  # its dials
        b.cyl((x - 0.3 + k * 0.3, y - 1.88, 2.38), 0.11, 0.04, "y", tuple(c * 0.8 for c in hexcol("ffe0a8")), 8, "neon")
    b.box(x - 0.36, x + 0.36, y - 1.89, y - 1.86, 2.08, 2.16, hexcol(GREEN if running else "ff6a5a"), "neon")
    b.lamp(x, y - 3.0, 2.4, GREEN if running else "ff8a6a", 7.0, 1.3)
    b.lamp(x, y - 3.0, h - 1.0, COLD, 8.0, 0.8)


def dress(b, layout):
    top = Z(-1100)
    metro.back_wall(b, -0.5, X(WIDTH) + 0.5, -1.0, top, BACK, "tex_pump_wall", BRICK)
    z = 3.0
    i = 0
    while z < top - 1.0:  # lamps all the way up the shaft
        for x in ((5.0, 24.6, 40.0) if i % 2 else (14.6, 32.4, 42.6)):
            cw.bulkhead_lamp(b, x, BACK, z + 0.2, hexcol(GREEN if i % 3 else CYAN))
            b.lamp(x, BACK - 2.6, z, GREEN if i % 3 else CYAN, 8.0, 0.9)
        z += 3.6
        i += 1
    for x, h, on in ((22.9, 5.0, False), (28.1, 5.0, True), (33.3, 5.0, False)):
        pump(b, x, 4.2, h, on)
        metro.glint(b, x, 2.4, -0.05, GREEN if on else "ff8a6a", 0.6, 3)
    for x in (12.0, 21.2, 34.2, 44.0):  # risers
        b.cyl((x, 5.4, top / 2), 0.4, top, "z", (0.5, 0.42, 0.36), 10, "tex_wall_rust")
    # The overflow to the aqueduct: a round grating, bolted from the far side.
    x = X(1500)
    b.cyl((x, 5.9, 1.7), 1.7, 0.5, "y", C["steel_dk"], 18, "tex_metal")
    b.cyl((x, 5.6, 1.7), 1.4, 0.2, "y", (0.02, 0.03, 0.05), 18)
    for k in range(-3, 4):
        half = (1.4 ** 2 - (k * 0.38) ** 2) ** 0.5
        b.box(x + k * 0.38 - 0.05, x + k * 0.38 + 0.05, 5.36, 5.48, 1.7 - half, 1.7 + half, C["steel"], "tex_metal")
    b.lamp(x, 4.0, 1.8, CYAN, 5.0, 1.0)
    for d in layout["doors"]:
        low = d["y"] > -100
        metro.door(b, d, 5.2 if not low else 5.0, WIDTH, light=CYAN if d["id"] == "hall_hatch" else LAMP)
    sign(b, "sign_line4", metro.door_x({"x": 1640}, 4.8, WIDTH), 3.3, 4.8, "ffc46a")
    b.lamp(6.0, 2.0, Z(-860) + 2.0, LAMP, 7.0, 1.2)


def main():
    layout = metro.start("metro_pumps")
    b = cw.Builder("pumps")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    cw.build_hazards3d(b, layout.get("hazards", []))
    dress(b, layout)
    metro.write("pumps", b)


if __name__ == "__main__":
    main()
