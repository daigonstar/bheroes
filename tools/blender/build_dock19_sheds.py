#!/usr/bin/env python3
"""Build the 3D set for the Quarantine Sheds, where the hollowed wait for the
boat, from levels/dock19_sheds/layout.json.

    blender --background --python tools/blender/build_dock19_sheds.py

Writes assets/3d/dock19/sheds_set.glb and an editable .blend. The harbour
pieces come from build_dock19.py. White, clean and kind to look at, until you
notice the pens.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_dock19 as dock  # noqa: E402
from build_dock19 import (BRIGHT, C, COLD, COOL, FIRE, GRATE, SODIUM, STEEL, TEAL, X, Z,  # noqa: E402
                          cw, hexcol, place, row, sign)

BACK = 5.0
WHITE = (0.36, 0.38, 0.42)
WIDTH = 3700.0


def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        dock.wall(b, x0, x1, z0, z1, "tex_shed_wall")
    elif k == "shed_floor":
        b.box(x0, x1, -0.6, BACK + 0.4, -0.08, 0.0, WHITE, "tex_shed_floor")
        b.box(x0, x1, -0.6, 0.0, z0, -0.08, COOL, "tex_quay_face")
        dock.edge(b, "hazard_edge", x0, x1, -0.4, -0.1, -0.64)
        x = x0 + 3.0
        while x < x1:
            b.box(x - 0.3, x + 0.3, -0.7, -0.6, -0.72, -0.62, hexcol(TEAL), "neon")
            b.lamp(x, -2.0, -1.2, TEAL, 5.5, 1.0)
            x += 6.2
    elif k == "ceiling":
        b.box(x0, x1, -0.6, BACK + 0.4, z0, z1, COOL, "tex_plate")
        x = x0 + 1.0
        while x < x1:  # roof beams
            b.box(x, x + 0.3, -0.7, BACK, z0 - 0.4, z0, STEEL, "tex_plat_beam")
            x += 4.0
    elif k == "shed_walk":
        dock.tier(b, x0, x1, z1, 1.6, COLD, n, 0.45)
        for x in (x0 + 0.3, x1 - 0.4):
            b.box(x, x + 0.1, 0.95, 1.05, 0.0, z1 - 0.1, STEEL, "tex_metal")
    elif k == "crate":
        dock.crates(b, x0, x1, z0, z1)
    elif k == "backroom_roof":
        b.box(x0, x1, 1.1, 1.3, 0.0, z0, WHITE, "tex_shed_wall")
        b.box(x0 - 0.1, x1 + 0.1, -0.6, 2.0, z0, z1, BRIGHT, "tex_plat_beam")
        b.box(x0 - 0.1, x1 + 0.1, -0.64, 2.0, z1 - 0.07, z1, GRATE, "tex_plat_grate")
        place(b, "cabinets", (x0 + x1) / 2, 0.0, 1.0)
        b.lamp((x0 + x1) / 2, -0.4, 1.5, COLD, 4.5, 0.6)
    elif k == "backroom_wall":
        b.box(x0, x1, -0.55, 1.3, z0, z1, WHITE, "tex_shed_wall")


def pen(b, x0, x1, open_gate=False):
    """A waiting pen: bunks behind bars, numbered, with the lights left on."""
    y = 3.0
    n = max(1, int((x1 - x0) / 3.8))
    step = (x1 - x0) / n
    for i in range(n):
        place(b, "berth", x0 + (i + 0.5) * step, 0.0, BACK - 0.5, col=(0.66, 0.68, 0.72))
    row(b, ("pen_bars",), x0, x1 - (2.6 if open_gate else 0.0), 0.0, y, col=(0.7, 0.74, 0.8))
    for x in (x0, x1):
        b.box(x - 0.12, x + 0.12, y - 0.1, BACK, 0.0, 3.4, STEEL, "tex_metal")
    b.box(x0, x1, y - 0.12, y + 0.12, 3.2, 3.42, STEEL, "tex_plat_beam")
    b.box((x0 + x1) / 2 - 0.5, (x0 + x1) / 2 + 0.5, y - 0.2, y - 0.12, 2.8, 3.1, hexcol(SODIUM if open_gate else TEAL), "neon")
    b.lamp((x0 + x1) / 2, y - 1.4, 2.2, COLD, 6.0, 0.6)


def dress(b, layout):
    top = Z(-370)
    b.box(-0.5, X(WIDTH) + 0.5, BACK, BACK + 0.4, 0.0, top, WHITE, "tex_shed_wall")
    x = 2.6
    i = 0
    while x < 92.0:  # strip lights, one in five failing to a cold green
        col = TEAL if i % 5 == 3 else COLD
        place(b, "fluoro", x, top - 1.3, 1.6, mode="glow", col=(0.7, 1.0, 1.0) if i % 5 == 3 else (1, 1, 1))
        b.lamp(x, 0.0, top - 2.6, col, 8.0, 0.75)
        b.lamp(x + 1.9, 2.6, 5.0, COLD, 7.0, 0.35)
        x += 4.4
        i += 1
    for d in layout["doors"]:
        x = dock.door_x(d, BACK - 0.1, WIDTH)
        dock.door(b, x, BACK - 0.1, 0.0, "freezer_door" if d["id"] == "quay_door" else "door3d_ticket", COLD)
    sign(b, "sign_cure", 9.4, 1.4, BACK - 0.1, TEAL)
    # Intake: a rail to queue along, chairs nobody chose.
    for x in (6.6, 8.2, 9.8):
        b.box(x, x + 0.08, 2.4, 2.48, 0.0, 1.0, STEEL, "tex_metal")
    b.box(6.6, 9.88, 2.38, 2.5, 0.96, 1.06, STEEL, "tex_metal")
    for a, c, o in ((16.0, 23.8, False), (24.6, 32.4, True), (33.2, 41.0, False)):
        pen(b, a, c, o)
    # The nurse's end: beds made properly, a screen, one warm lamp.
    for x in (59.6, 63.6):
        place(b, "berth", x, 0.0, BACK - 0.6, col=(0.85, 0.82, 0.78))
    b.lamp(60.0, 1.4, 1.8, "ffc890", 6.0, 1.3)
    b.box(66.0, 66.1, 2.6, BACK, 0.0, 2.6, (0.5, 0.66, 0.68), "tex_shed_wall")
    # The loading bay: stretchers stacked, a door wide enough for a truck, the MERIDIAN's sign.
    b.box(70.0, 79.0, BACK - 0.12, BACK, 0.0, 5.6, (0.4, 0.44, 0.5), "tex_plate")
    for z in (1.1, 2.2, 3.3, 4.4):
        b.box(70.0, 79.0, BACK - 0.18, BACK - 0.12, z, z + 0.08, C["steel_dk"], "tex_metal")
    dock.edge(b, "hazard_edge", 69.6, 79.4, 5.6, 5.9, BACK - 0.2)
    sign(b, "sign_meridian", 74.5, 6.3, BACK - 0.2, TEAL)
    for x in (81.8, 85.6):
        place(b, "berth", x, 0.0, BACK - 0.6, col=(0.6, 0.62, 0.66))
    for x in (68.2, 84.0):
        place(b, "cargo", x, 0.0, 2.6, col=STEEL)
    # Heaters: dark until the hero lights them.
    for x in (X(560), X(3400)):
        b.box(x - 0.45, x + 0.45, 1.2, 1.7, 0.0, 1.0, STEEL, "tex_metal")
        b.box(x - 0.32, x + 0.32, 1.14, 1.2, 0.3, 0.7, tuple(c * 0.35 for c in hexcol(FIRE)), "neon")
        b.lamp(x, 0.2, 0.8, FIRE, 3.6, 0.7)


def main():
    layout = dock.load_layout("dock19_sheds")
    cw.clear_scene()
    b = cw.Builder("sheds")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    cw.build_gates3d(b, layout.get("gates", []))
    dress(b, layout)
    dock.write("sheds", b)


if __name__ == "__main__":
    main()
