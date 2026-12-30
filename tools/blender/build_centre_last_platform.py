#!/usr/bin/env python3
"""Build the 3D set for Meridian Station, closed since the quarantine wall went up through it,
from levels/centre_last_platform/layout.json.

    blender --background --python tools/blender/build_centre_last_platform.py

Writes assets/3d/centre/last_platform_set.glb and an editable
art_source/blender/centre_last_platform_set.blend. Its parts come from
build_city_centre.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import C, X, Z, hexcol  # noqa: E402
from build_city_centre import (BLUE, CARD, CYAN, DUSK, FOOTING, GRATE, PALE, PINK, SHADE, WARM, WHITE, door, door_x, edge, floor, glow_card,  # noqa: E402
                               lasers, ledge, load_layout, place, save)

BACK = 5.4
WIDTH = 2600.0
LOW, TOP = Z(216), Z(-300)


def solid(b, s):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        b.box(x0, x1, -0.7, 9.0, z0, z1, DUSK, "tex_station_tile")
    elif k == "quarantine":
        b.box(x0, x1, -0.9, 9.0, z0, z1, PALE, "tex_quarantine_wall")
        b.box(x0 - 0.12, x0, 1.0, 9.0, LOW, TOP, PALE, "tex_quarantine_wall")
    elif k in ("concourse", "platform"):
        floor(b, x0, x1, z0, z1, "light_paving", "station_tile", BACK + 0.2, WARM if k == "platform" else CYAN)
        if k == "platform":
            edge(b, "hazard_edge", x0, x1, z1 - 0.24, z1 - 0.02, -0.74)
    elif k == "stair":
        b.box(x0, x1, -0.7, BACK, z0, z1 - 0.1, SHADE, "tex_station_tile")
        b.box(x0, x1, -0.74, BACK, z1 - 0.1, z1, FOOTING, "tex_light_paving")
        b.box(x0, x1, -0.78, -0.74, z1 - 0.09, z1 - 0.03, hexcol(WARM), "neon")
    elif k == "kiosk":
        b.box(x0, x1, -0.55, 1.2, z0, z1 - 0.06, (0.4, 0.3, 0.3), "tex_metal")
        b.box(x0 - 0.05, x1 + 0.05, -0.6, 1.25, z1 - 0.06, z1, PALE, "tex_plate")
        b.box(x0 + 0.2, x1 - 0.2, -0.58, -0.55, z0 + 0.4, z0 + 0.9, hexcol(PINK), "neon", pane="pane_shop_1")
    elif k == "train":
        b.box(x0, x1, -0.5, 2.6, z0 + 0.3, z1 - 0.06, DUSK, "tex_metal")
        b.box(x0 - 0.05, x1 + 0.05, -0.56, 2.65, z1 - 0.06, z1, GRATE, "tex_plate")
        b.box(x0 + 0.2, x1 - 0.2, -0.3, 2.4, z0, z0 + 0.3, C["steel_dk"])
        wide, high = cw.piece_size("train_side")
        w = wide * cw.TEXEL_M * 0.96
        x = x0
        while x < x1 - 0.1:
            xe = min(x + w, x1)
            h = z1 - z0 - 0.3
            b.card(x, xe, z0 + 0.3, z1 - 0.06, -0.52, "train_side", "cut", col=(0.62, 0.62, 0.68),
                   src=(0.0, 0.0, wide * (xe - x) / w, min(high, h / (cw.TEXEL_M * 0.96))))
            x += w
    elif k == "gantry":
        ledge(b, x0, x1, z1, CYAN, 1.2)
        for x in (x0 + 0.2, x1 - 0.26):
            b.box(x, x + 0.06, 0.8, 0.86, z1, TOP, C["steel"])
    elif k == "ceiling":
        b.box(x0, x1, -0.7, BACK + 0.4, z0, z1, DUSK, "tex_station_tile")
        b.box(x0, x1, -0.76, -0.7, z0, z0 + 0.14, PALE, "tex_metal")
    else:
        raise SystemExit(f"no look for a '{k}' block")


def dress(b, layout):
    right = X(WIDTH)
    b.box(0.0, right, BACK, BACK + 0.4, LOW, TOP, DUSK, "tex_station_tile")
    b.box(0.0, 22.5, BACK - 0.08, BACK, 2.7, 2.85, hexcol(CYAN), "neon")
    b.box(22.5, right, BACK - 0.08, BACK, LOW + 2.7, LOW + 2.85, hexcol(WARM), "neon")
    # Half the lights still work.
    x, i = 2.4, 0
    while x < right - 1.0:
        z = 4.4 if x < 24.0 else LOW + 5.4
        on = i % 4 != 2
        b.box(x - 0.8, x + 0.8, 0.8, 1.0, z, z + 0.1, hexcol(WHITE) if on else (0.08, 0.08, 0.1), "neon")
        for hx in (x - 0.7, x + 0.7):
            b.box(hx, hx + 0.04, 0.88, 0.92, z + 0.1, TOP, C["steel_dk"])
        if on:
            b.lamp(x, -0.4, z - 1.5, (WHITE, BLUE, WHITE, WARM)[i % 4], 6.5, 1.1)
            b.lamp(x + 1.4, 2.6, z - 2.2, (CYAN, BLUE)[i % 2] if x < 24 else WARM, 6.0, 0.9)
        x += 4.2
        i += 1
    for d in layout["doors"]:
        door(b, "door_service", door_x(d, BACK - 0.12, WIDTH), Z(d["y"]), BACK - 0.12, WHITE)
    glow_card(b, "sign_station", 8.6, 3.2, BACK - 0.3, WHITE, 5.0, 0.9)
    # The departure board.
    b.box(9.2, 14.2, BACK - 0.3, BACK - 0.1, 0.9, 2.6, SHADE, "tex_metal")
    for k in range(5):
        b.box(9.5, 12.0, BACK - 0.34, BACK - 0.3, 1.1 + k * 0.29, 1.22 + k * 0.29, hexcol("ffb84a"), "neon")
        b.box(12.4, 13.9, BACK - 0.34, BACK - 0.3, 1.1 + k * 0.29, 1.22 + k * 0.29, hexcol("ff5a5a"), "neon")
    place(b, "turnstiles", 19.4, 0.0, 1.6, col=CARD)
    glow_card(b, "sign_closed", 19.2, 3.3, 1.9, PINK, 5.0, 0.9)
    for x in (32.6, 51.0, 55.6):
        place(b, "bench", x, LOW, 2.2, col=CARD)
    for x in (50.4, 60.0):
        place(b, "missing_posters", x, LOW + 0.6, BACK - 0.14, col=(0.42, 0.42, 0.48))
    for x in (34.4, 43.0, 49.4, 57.6):  # pillars
        b.box(x - 0.35, x + 0.35, 3.0, 3.8, LOW, TOP, PALE, "tex_station_tile")
        b.box(x - 0.37, x + 0.37, 2.96, 3.0, LOW + 1.6, LOW + 1.75, hexcol(WARM), "neon")
    b.lamp(63.6, 0.0, LOW + 1.8, "ff8a6a", 5.0, 1.4)
    b.lamp(63.4, 0.0, LOW + 6.0, "ff8a6a", 5.0, 1.0)


def main():
    layout = load_layout("centre_last_platform")
    cw.clear_scene()
    b = cw.Builder("last_platform")
    for s in layout["solids"]:
        solid(b, s)
    lasers(b, layout)
    dress(b, layout)
    save("last_platform", "LastPlatformSet", b)


if __name__ == "__main__":
    main()
