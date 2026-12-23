#!/usr/bin/env python3
"""Build the 3D set for the Breakwater Light, the old lighthouse at the end of
the harbour wall, from levels/dock19_light/layout.json.

    blender --background --python tools/blender/build_dock19_light.py

Writes assets/3d/dock19/light_set.glb and an editable .blend. The harbour
pieces come from build_dock19.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_dock19 as dock  # noqa: E402
from build_dock19 import (BRIGHT, C, COOL, FIRE, GRATE, SODIUM, STEEL, TEAL, WARM, WOOD, X, Z,  # noqa: E402
                          cw, hexcol, place)

CX, CY = X(1275), 7.0  # the middle of the tower
R0, R1 = 5.4, 4.3  # its radius at the foot and under the gallery
OIL = "ffd08a"


def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        dock.wall(b, x0, x1, z0, min(z1, 9.0), "tex_quay_face")
    elif k == "breakwater":
        dock.quay(b, x0, x1, 13.0)
    elif k == "light_tier":
        dock.tier(b, x0, x1, z1, 2.4, OIL, n * 2, 1.0)
    elif k == "ledge_stone":  # a ledge on the old signal tower
        b.box(x0 - 0.3, x1 + 0.3, 1.2, 4.6, 0.0, z1 + 1.9, WARM, "tex_quay_face")
        b.box(x0 - 0.5, x1 + 0.5, 1.0, 4.8, z1 + 1.9, z1 + 2.2, BRIGHT, "tex_slab")
        b.box(x0, x1, -0.5, 1.3, z1 - 0.3, z1, BRIGHT, "tex_slab")
        b.box(x0 - 0.03, x1 + 0.03, -0.54, 1.3, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        for z in (2.4, 5.6, 8.4):
            b.box((x0 + x1) / 2 - 0.3, (x0 + x1) / 2 + 0.3, 1.14, 1.2, z, z + 1.0, hexcol(OIL) if z > 8 else (0.05, 0.05, 0.08), "neon" if z > 8 else "lit")
            b.lamp((x0 + x1) / 2, -0.8, z + 0.8, OIL if z > 8 else SODIUM, 5.5, 1.1)
    elif k == "light_gallery":
        b.box(x0, x1, -0.55, 3.0, z1 - 0.4, z1 - 0.05, BRIGHT, "tex_plat_beam")
        b.box(x0 - 0.04, x1 + 0.04, -0.6, 3.0, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        dock.edge(b, "hazard_edge", x0, x1, z1 - 0.38, z1 - 0.08, -0.62)
        for x in (x0 + 2.0, x1 - 2.0):
            b.lamp(x, -0.8, z1 + 1.8, OIL, 7.0, 1.4)


def tower(b, top):
    """Painted bands, narrowing as they climb, then the gallery and the lamp room."""
    band, z, i = 2.4, 0.0, 0
    while z < top - 0.5:
        h = min(band, top - 0.4 - z)
        r, r_top = (R0 + (R1 - R0) * (v / top) for v in (z, z + h))
        dock.drum(b, CX, CY, z, z + h, r, r_top, (0.4, 0.39, 0.41), "tex_light_red" if i % 2 else "tex_light_white", 20)
        if i % 2 == 0 and 2.0 < z < top - 2.4:  # a window in every white band
            y = CY - r - 0.06
            b.box(CX - 0.55, CX + 0.55, y - 0.1, y + 0.4, z + 0.5, z + 2.0, BRIGHT, "tex_concrete")
            b.box(CX - 0.38, CX + 0.38, y - 0.14, y - 0.1, z + 0.66, z + 1.84, tuple(c * 0.8 for c in hexcol(OIL)), "neon")
            b.box(CX - 0.05, CX + 0.05, y - 0.18, y - 0.14, z + 0.6, z + 1.9, WOOD, "tex_dark_boards")
        for x in (CX - 3.6, CX + 3.6):
            b.lamp(x, CY - r - 1.8, z + 1.2, OIL if (i + (x > CX)) % 2 else SODIUM, 6.0, 1.1)
        z += band
        i += 1
    b.cyl((CX, CY, top - 0.25), R1 + 1.4, 0.5, "z", BRIGHT, 20, "tex_slab")
    # The lamp room: glass, the great lens, the cap.
    b.cyl((CX, CY, top + 0.5), 3.0, 1.0, "z", WARM, 16, "tex_light_red")
    for a in range(8):
        t = math.pi * 2 * a / 8 + 0.2
        x, y = CX + math.cos(t) * 2.8, CY + math.sin(t) * 2.8
        b.box(x - 0.07, x + 0.07, y - 0.07, y + 0.07, top + 1.0, top + 4.4, C["steel_dk"], "tex_metal")
    b.cyl((CX, CY, top + 2.6), 1.3, 2.6, "z", tuple(c * 0.9 for c in hexcol(OIL)), 12, "neon")
    for z in (1.6, 2.6, 3.6):
        b.cyl((CX, CY, top + z), 1.45, 0.12, "z", C["steel"], 12, "tex_metal")
    b.cyl((CX, CY, top + 4.6), 3.3, 0.4, "z", WARM, 16, "tex_light_red")
    b.taper(CX, CY, top + 4.8, top + 7.0, 5.4, 5.4, 0.4, 0.4, WARM, "tex_light_red")
    b.box(CX - 0.05, CX + 0.05, CY - 0.05, CY + 0.05, top + 7.0, top + 9.0, C["steel"])
    b.lamp(CX, CY - 4.4, top + 2.6, OIL, 12.0, 2.6)


def dress(b, layout):
    dock.sea(b, -30.0, 80.0)
    top = Z(-810)
    tower(b, top)
    for d in layout["doors"]:
        x, z = X(d["x"]), Z(d["y"])
        if d["id"] == "break_door":
            b.box(x - 2.4, x + 2.4, 2.4, 6.0, 0.0, 4.4, BRIGHT, "tex_quay_face")
            b.box(x - 2.6, x + 2.6, 2.1, 6.2, 4.4, 4.7, BRIGHT, "tex_slab")
            dock.door(b, x, 2.3)
        else:  # the cable head: a wheel, a bucket seat, the line running off into the dark
            b.box(x - 0.8, x - 0.6, 1.2, 1.4, z, z + 3.2, STEEL, "tex_metal")
            b.box(x + 0.6, x + 0.8, 1.2, 1.4, z, z + 3.2, STEEL, "tex_metal")
            b.cyl((x, 1.3, z + 3.1), 0.7, 0.2, "y", C["steel"], 14, "tex_metal")
            dock.bar(b, x, z + 3.7, x - 46.0, z + 12.0, 1.3, 0.07, C["steel"])
            b.lamp(x, 0.0, z + 2.0, SODIUM, 5.0, 1.3)
    # The clockwork lift's rails.
    for x in (X(800) - 1.3, X(800) + 1.3):
        b.box(x - 0.09, x + 0.09, 1.1, 1.3, 0.0, Z(-600), STEEL, "tex_metal")
    z = 1.6
    while z < Z(-600):
        b.box(X(800) - 1.3, X(800) + 1.3, 1.16, 1.24, z, z + 0.1, C["steel_dk"], "tex_metal")
        z += 1.6
    b.cyl((X(800), 1.4, Z(-600)), 0.8, 0.3, "y", (0.5, 0.42, 0.3), 14, "tex_wall_rust")
    b.box(X(800) - 1.5, X(800) + 1.5, 1.0, 1.5, Z(-600) - 0.1, Z(-600) + 0.1, STEEL, "tex_plat_beam")
    # Agda's hut, with the kettle on.
    b.box(10.0, 14.4, 2.6, 6.0, 0.0, 3.0, WARM, "tex_loft_front")
    b.hull([(9.7, 2.2, 3.0), (14.7, 2.2, 3.0), (14.7, 6.3, 3.0), (9.7, 6.3, 3.0),
            (10.2, 4.0, 4.4), (14.2, 4.0, 4.4), (14.2, 4.5, 4.4), (10.2, 4.5, 4.4)], COOL, "tex_slab")
    b.lamp(12.2, 1.0, 1.8, OIL, 6.0, 1.7)
    place(b, "nets", 7.6, 0.0, 4.8, col=(0.7, 0.68, 0.68))
    place(b, "cargo", 22.4, 0.0, 2.2, col=STEEL)
    place(b, "cargo", 40.8, 0.0, 2.2, col=STEEL)
    for x in (9.0, 26.0, 38.6, 43.4):
        dock.work_lamp(b, x, 0.0, SODIUM)
    dock.bollards(b, 6.0, 44.0, 6.4, 6.2)
    # Out on the water: the burning quay to the left, ships waiting for a pilot.
    dock.portal_crane(b, -14.0, 40.0, 1.2)
    dock.ship(b, 34.0, 78.0, 44.0, 6.0, "tex_hull_black", 0.26, BRIGHT, TEAL)
    for x in (-10.0, -4.0, 3.0):
        b.lamp(x, 34.0, 4.0, FIRE, 14.0, 2.4)
        dock.streak(b, x, 30.0, FIRE, 1.2)
    for x, y in ((44.0, 28.0), (56.0, 30.0)):
        dock.streak(b, x, y, TEAL, 0.9)


def main():
    layout = dock.load_layout("dock19_light")
    cw.clear_scene()
    b = cw.Builder("light")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    cw.build_gates3d(b, layout.get("gates", []))
    dress(b, layout)
    far = cw.Builder("skyline", chunked=False)
    dock.horizon(far, -30.0, 80.0, 29)
    dock.write("light", b, far)


if __name__ == "__main__":
    main()
