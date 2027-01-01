#!/usr/bin/env python3
"""Build the 3D set for Recovery, the quiet wing of the Cure Clinic,
from levels/centre_recovery/layout.json.

    blender --background --python tools/blender/build_centre_recovery.py

Writes assets/3d/centre/recovery_set.glb and an editable
art_source/blender/centre_recovery_set.blend. Its parts come from
build_city_centre.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import X, Z, hexcol  # noqa: E402
from build_city_centre import (BLUE, CARD, CLEAN, CLINIC, CYAN, DUSK, PALE, VIOLET, WHITE, ceiling_lights, cradles, door, door_x, floor,  # noqa: E402
                               glow_card, lasers, ledge, load_layout, place, save)

BACK = 4.6
WIDTH = 2140.0
TOP = Z(-260)
ROOM = X(2520)  # bed twelve, past the end of the ward (the Bed12Place marker)


def solid(b, s):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        b.box(x0, x1, -0.7, 9.0, z0, z1, CLINIC, "tex_clinic_tile")
    elif k == "floor":
        floor(b, x0, x1, z0, z1, "clinic_floor", "clinic_tile", BACK + 0.2, CYAN)
    elif k == "ceiling":
        b.box(x0, x1, -0.62, BACK + 0.4, z0, z1, PALE, "tex_ward_panel")
        b.box(x0, x1, -0.7, -0.62, z0, z0 + 0.14, CLEAN, "tex_pale_stone")
    elif k == "gallery":
        ledge(b, x0, x1, z1, CYAN, BACK if s["id"].endswith("3") else 1.6)
    else:
        raise SystemExit(f"no look for a '{k}' block")


def dress(b, layout):
    right = X(WIDTH)
    b.box(0.0, right, BACK, BACK + 0.4, 0.0, TOP, CLINIC, "tex_clinic_tile")
    b.box(0.0, right, BACK - 0.06, BACK, 3.3, 3.38, hexcol(CYAN), "neon")
    ceiling_lights(b, 0.0, right, TOP, 0.8, 4.4, WHITE, 1.0)
    # Beds in a row, all facing the same way. Joss is in the fourth.
    cradles(b, 6.4, 28.0, 0.0, 2.2, TOP, 3.4, (0.56, 0.58, 0.64))
    cradles(b, 7.6, 40.0, 0.0, 3.9, TOP, 3.8, PALE)
    for d in layout["doors"]:
        door(b, "clinic_doors" if d["id"] == "ward_door" else "door_service", door_x(d, BACK - 0.12, WIDTH), 0.0, BACK - 0.12, CYAN)
    door(b, "door_ward", X(1700), 0.0, 1.9, BLUE, step=False)  # bed twelve
    b.box(X(1700) - 1.5, X(1700) + 3.6, 2.2, BACK, 0.0, 3.2, CLINIC, "tex_clinic_tile")
    b.box(X(1800) - 0.3, X(1800) + 0.3, 2.12, 2.18, 1.5, 1.9, hexcol(WHITE), "neon")
    glow_card(b, "sign_recovery", 6.0, 3.6, BACK - 0.2, CYAN, 5.0, 0.8)
    for x in (31.0, 37.8):  # the records gallery's drawers
        place(b, "cabinets", x if x < 34 else 34.6, Z(-162), 1.8, col=CARD)
    for x in (3.0, 24.0, 38.6, 47.8):
        place(b, "planter", x, 0.0, 1.8, col=CARD)
    for i, x in enumerate((4.0, 11.0, 18.0, 25.0, 32.0, 39.0, 46.0, 51.0)):
        b.lamp(x, -0.5, 2.4, (WHITE, BLUE)[i % 2], 6.0, 0.9)
    # Bed twelve: one lamp, one window, one empty cradle with its line gone dark.
    b.box(ROOM - 8.5, ROOM + 8.5, 3.4, 3.8, 0.0, TOP, DUSK, "tex_clinic_tile")
    b.box(ROOM + 7.9, ROOM + 9.0, -0.5, 3.8, 0.0, TOP, DUSK, "tex_clinic_tile")
    place(b, "cradle_empty", ROOM + 2.9, 0.0, 1.4, col=(0.6, 0.62, 0.7))
    b.box(ROOM - 3.0, ROOM - 0.4, 3.34, 3.4, 1.3, 3.5, (0.10, 0.12, 0.26), "neon")
    for k in range(8):
        wx = ROOM - 2.8 + (k * 0.71) % 2.2
        b.box(wx, wx + 0.14, 3.3, 3.34, 1.5 + (k * 0.37) % 1.8, 1.62 + (k * 0.37) % 1.8, hexcol(("ffcf94", CYAN, "ff6fb8")[k % 3]), "neon")
    for x in (ROOM - 3.1, ROOM - 1.75, ROOM - 0.4):
        b.box(x, x + 0.1, 3.24, 3.34, 1.2, 3.6, CLEAN, "tex_pale_stone")
    place(b, "planter", ROOM - 4.6, 0.0, 2.2, col=CARD)
    b.lamp(ROOM + 1.0, -0.4, 2.6, "dfe6ff", 6.5, 1.2)
    b.lamp(ROOM - 1.7, 2.0, 2.4, "ffb8d8", 4.5, 1.0)
    b.lamp(ROOM - 5.0, 0.4, 2.0, VIOLET, 5.0, 0.6)


def main():
    layout = load_layout("centre_recovery")
    cw.clear_scene()
    b = cw.Builder("recovery")
    for s in layout["solids"]:
        solid(b, s)
    lasers(b, layout)
    dress(b, layout)
    save("recovery", "RecoverySet", b)


if __name__ == "__main__":
    main()
