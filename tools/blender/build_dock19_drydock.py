#!/usr/bin/env python3
"""Build the 3D set for the Drydock, the deep basin with a half-cut ship in it,
from levels/dock19_drydock/layout.json.

    blender --background --python tools/blender/build_dock19_drydock.py

Writes assets/3d/dock19/drydock_set.glb and an editable .blend. The harbour
pieces come from build_dock19.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_dock19 as dock  # noqa: E402
from build_dock19 import (BRIGHT, C, COOL, FIRE, GRATE, SODIUM, STEEL, TEAL, WARM, WOOD, X, Z,  # noqa: E402
                          cw, hexcol, place)

TOP = 15.5  # the quay above the basin
SHIP = 1.5  # the near side of the hull on the blocks


def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        dock.wall(b, x0, x1, z0, z1, "tex_quay_face")
    elif k == "dock_floor":
        b.box(x0, x1, -0.6, 16.0, z1 - 0.12, z1, WARM, "tex_quay_slab")
        b.box(x0, x1, -0.6, 0.2, z0, z1 - 0.12, BRIGHT, "tex_quay_face")
        x = x0 + 3.0
        while x < x1:
            b.box(x - 0.2, x + 0.2, -0.7, -0.6, -0.8, -0.68, hexcol(SODIUM), "neon")
            b.lamp(x, -2.0, -1.2, SODIUM, 5.5, 1.0)
            x += 6.4
    elif k == "ledge":
        b.box(x0, x1, -0.6, 12.0, z1 - 0.12, z1, BRIGHT, "tex_quay_slab")
        b.box(x0, x1, -0.6, 3.0, z0, z1 - 0.12, BRIGHT, "tex_quay_face")
        dock.edge(b, "hazard_edge", x0, x1, z1 - 0.32, z1 - 0.02, -0.63)
    elif k == "scaffold":
        dock.tier(b, x0, x1, z1, 1.6, SODIUM if n % 4 else FIRE, n, 1.1)
    elif k == "ship_walk":
        b.box(x0, x1, -0.55, SHIP + 0.4, z1 - 0.18, z1 - 0.05, BRIGHT, "tex_plate")
        b.box(x0 - 0.03, x1 + 0.03, -0.6, SHIP + 0.4, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        dock.edge(b, "hazard_edge", x0, x1, z1 - 0.36, z1 - 0.06, -0.61)
        x = x0 + 2.0
        while x < x1:
            b.lamp(x, -0.9, z1 + 1.6, SODIUM, 6.0, 1.0)
            x += 6.5


def hull(b):
    """The ship on the blocks: plating on, plating off, ribs showing."""
    x0, x1, deck = X(900), X(1890), Z(-324)
    bow = 5.0
    b.box(x0, x1 - bow, SHIP, SHIP + 10.0, 3.4, deck, COOL, "tex_hull_black")
    b.box(x0, x1 - bow, SHIP - 0.02, SHIP + 10.0, 1.1, 3.4, WARM, "tex_hull_red")
    b.hull([(x1 - bow, SHIP, 1.1), (x1 - 1.4, SHIP + 4.0, 1.1), (x1 - 1.4, SHIP + 6.0, 1.1), (x1 - bow, SHIP + 10.0, 1.1),
            (x1 - bow, SHIP, deck), (x1 + 0.6, SHIP + 4.4, deck), (x1 + 0.6, SHIP + 5.6, deck), (x1 - bow, SHIP + 10.0, deck)],
           COOL, "tex_hull_black")
    # The cut: a bay of missing plates, the lit inside behind bare ribs.
    c0, c1 = x0 + 7.0, x0 + 14.0
    b.box(c0, c1, SHIP - 0.06, SHIP - 0.02, 1.6, deck - 0.8, (0.5, 0.42, 0.4), "tex_hull_inside")
    x = c0
    while x <= c1:
        b.box(x - 0.12, x + 0.12, SHIP - 0.4, SHIP, 1.4, deck - 0.5, C["steel_dk"], "tex_metal")
        x += 1.4
    for z in (1.5, 4.4, deck - 0.8):
        b.box(c0 - 0.2, c1 + 0.2, SHIP - 0.44, SHIP - 0.02, z, z + 0.22, C["steel_dk"], "tex_metal")
    b.lamp((c0 + c1) / 2, SHIP - 1.6, 3.2, FIRE, 7.0, 1.8)
    # Keel blocks and shores.
    x = x0 + 0.8
    while x < x1 - 2.0:
        b.box(x, x + 1.0, SHIP + 0.2, SHIP + 2.4, 0.0, 1.1, WOOD, "tex_dark_boards")
        x += 2.6
    # Superstructure behind the wheelhouse walk.
    w0, w1, wz = X(1640), X(1890), Z(-486)
    b.box(w0 - 3.0, w1 - 1.4, SHIP + 0.6, SHIP + 8.0, deck, wz, BRIGHT, "tex_wall_rust")
    b.box(w0, w1 - 1.8, SHIP + 0.8, SHIP + 7.0, wz, wz + 2.8, BRIGHT, "tex_wall_rust")
    b.box(w0 - 0.2, w1 - 1.6, SHIP + 0.4, SHIP + 7.2, wz + 2.8, wz + 3.0, BRIGHT, "tex_slab")
    b.box(w0 + 0.4, w1 - 2.2, SHIP + 0.74, SHIP + 0.8, wz + 1.2, wz + 2.2, tuple(c * 0.75 for c in hexcol(SODIUM)), "neon")
    for i in range(4):
        x = w0 + 0.4 + i * (w1 - w0 - 2.6) / 3.0
        b.box(x - 0.06, x + 0.06, SHIP + 0.66, SHIP + 0.76, wz + 1.1, wz + 2.3, C["steel_dk"])
    for i in range(3):
        place(b, "porthole", w0 - 1.8 + i * 2.4, deck + 2.0, SHIP + 0.5, mode="glow")
    b.cyl((w0 - 5.4, SHIP + 5.0, deck + 2.4), 1.2, 4.8, "z", (0.5, 0.3, 0.26), 12, "tex_wall_rust")
    x = x0 + 2.0
    while x < c0 - 0.5:
        place(b, "porthole", x, deck - 1.7, SHIP - 0.05, mode="glow")
        x += 2.4
    x = c1 + 1.4
    while x < x1 - bow:
        place(b, "porthole", x, deck - 1.7, SHIP - 0.05, mode="glow")
        x += 2.4


def dress(b, layout):
    # The basin's far wall comes down in great steps, with the harbour held back above it.
    for i, y in enumerate((16.0, 14.8, 13.6, 12.4)):
        b.box(-2.0, 62.0, y, 18.0, 0.0, TOP - i * 3.6, (COOL, WARM)[i % 2], "tex_quay_face")
    b.box(-20.0, 80.0, 16.0, 26.0, TOP - 0.2, TOP, COOL, "tex_quay_slab")
    x = 3.0
    while x < 60.0:
        b.box(x - 0.25, x + 0.25, 12.2, 12.4, 3.0, 3.3, hexcol(SODIUM), "neon")
        b.lamp(x, 10.4, 3.2, SODIUM, 7.5, 1.7)
        b.lamp(x + 3.0, 11.0, 10.4, SODIUM if int(x) % 2 else TEAL, 8.0, 1.4)
        b.box(x + 2.8, x + 3.2, 13.4, 13.6, 10.2, 10.5, hexcol(SODIUM if int(x) % 2 else TEAL), "neon")
        x += 6.2
    # The caisson at the seaward end, weeping.
    b.box(56.4, 60.0, 3.0, 12.4, 0.0, TOP - 1.0, WARM, "tex_hull_red")
    for z in (3.0, 7.0, 11.0):
        b.box(56.2, 56.4, 3.0, 12.4, z, z + 0.4, C["steel_dk"], "tex_metal")
    hull(b)
    for d in layout["doors"]:
        x, z = X(d["x"]), Z(d["y"])
        if z > 1.0:
            b.box(x - 1.6, x + 1.6, 2.4, 5.0, z, z + 3.2, BRIGHT, "tex_wall_rust")
            b.box(x - 1.8, x + 1.8, 2.1, 5.2, z + 3.2, z + 3.4, BRIGHT, "tex_slab")
            dock.door(b, x, 2.3, z)
        else:  # the outfall: a round drain in the masonry
            b.box(-0.2, 7.4, 2.4, 6.0, 0.0, 5.4, BRIGHT, "tex_quay_face")
            b.cyl((x, 2.4, 1.5), 1.75, 0.5, "y", STEEL, 16, "tex_metal")
            b.cyl((x, 2.2, 1.5), 1.45, 0.3, "y", (0.03, 0.03, 0.04), 16)
            for k in (-0.7, 0.7):
                b.box(x + k - 0.05, x + k + 0.05, 1.95, 2.05, 0.2, 2.8, C["steel"], "tex_metal")
            b.lamp(x, 0.8, 1.6, TEAL, 5.0, 1.4)
    # Ruy's corner: a stove made from a buoy, a cot, crates.
    b.cyl((9.6, 2.2, 0.5), 0.45, 1.0, "z", (0.5, 0.26, 0.2), 10, "tex_wall_rust")
    b.box(9.35, 9.85, 1.7, 1.78, 0.3, 0.6, hexcol(FIRE), "neon")
    b.lamp(9.6, 0.8, 0.9, FIRE, 5.5, 1.8)
    place(b, "cargo", 12.0, 0.0, 2.4, col=STEEL)
    # Scaffold poles, both towers, and the crane working over the ship.
    for x0, x1, top in ((11.6, 21.4, 16.4), (48.3, 57.2, 13.8)):
        for x in (x0, (x0 + x1) / 2, x1):
            b.box(x - 0.06, x + 0.06, 1.5, 1.62, 0.0, top, STEEL, "tex_metal")
        z = 1.35
        while z < top:
            b.box(x0, x1, 1.54, 1.6, z - 0.3, z - 0.22, C["steel_dk"], "tex_metal")
            z += 2.7
    dock.portal_crane(b, 30.0, 19.0, 1.0)
    b.lamp(30.0, 16.0, TOP + 5.0, SODIUM, 12.0, 1.8)
    for x in (24.6, 34.0, 44.0):
        dock.work_lamp(b, x, 0.0, SODIUM)
    for x in (22.6, 47.4):
        place(b, "cargo", x, 0.0, 2.0, col=STEEL)
    dock.bollards(b, 4.0, 8.0, 6.0, 2.6, TOP)
    for x in (2.0, 6.0, 10.0):
        b.lamp(x, 0.4, TOP + 2.0, SODIUM, 6.0, 1.0)


def main():
    layout = dock.load_layout("dock19_drydock")
    cw.clear_scene()
    b = cw.Builder("drydock")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    cw.build_gates3d(b, layout.get("gates", []))
    dress(b, layout)
    far = cw.Builder("skyline", chunked=False)
    cw.skyline(far, -60.0, 120.0, 60.0, 90.0, TOP + 2.0, TOP + 26.0, (0.34, 0.27, 0.32), 23, uv_scale=0.2,
               tex_pool=("tex_city_tenement", "tex_city_industrial"))
    dock.write("drydock", b, far)


if __name__ == "__main__":
    main()
