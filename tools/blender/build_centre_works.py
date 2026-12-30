#!/usr/bin/env python3
"""Build the places of Volt's side mission (docs/dev/hero-missions.md): the shop
Polite Company, the android works under it, and the Paint Room as it used to be.

    blender --background --python tools/blender/build_centre_works.py

Reads  levels/centre_works/layout.json   (Godot writes it when you save the scene)
Writes assets/3d/centre/works_set.glb and art_source/blender/centre_works_set.blend

The faces and the units on hooks are sprites (People in the scene). This only
makes what they hang from and stand on.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
import mission_props as mp  # noqa: E402
from build_cinder_ward import C, X, Z, hexcol  # noqa: E402
from build_city_centre import (BLUE, CARD, CLEAN, CLINIC, CYAN, DUSK, FOOTING, GOLD, PALE, PINK, SHADE, VIOLET, WARM, WHITE,  # noqa: E402
                               ceiling_lights, door, door_x, floor, ledge, load_layout, place, save)

BACK = 4.4
TOP = 7.0
WORKS, YEAR = Z(1400), Z(2800)
RED = "ff4a5c"
STEEL = (0.30, 0.31, 0.36)
PANEL = (0.33, 0.36, 0.42)
NAVY = (0.4, 0.4, 0.45)
PALE_CARD = (0.7, 0.7, 0.74)  # white things: the lamps in here are strong


class Num(float):
    """A lamp's range or energy, written 1p1 for 1.1: Godot allows no "." in a
    node's name, and Ps1Set would read 6.5 and 1.1 as 6 and 5."""

    def __format__(self, spec):
        return format(float(self), spec).replace(".", "p")


class WorksBuilder(cw.Builder):
    def lamp(self, x, y, z, col_hex, rng=6.0, energy=1.0):
        super().lamp(x, y, z, col_hex, Num(rng), Num(energy))


def lift(b, x, z, y=3.2):
    """The goods lift: steel doors, and a strip of floor lights."""
    mp.prop(b, "works_lift", x, z, y, col=PALE_CARD)
    b.lamp(x, y - 0.8, z + 2.2, WHITE, 4.5, 1.1)


def shell(b, x0, x1, z, name, col, high=None, dado=None, y=BACK):
    """A back wall in one of the painted walls. dado: another one for the lowest metre."""
    b.box(x0, x1, y, y + 0.3, z, z + TOP, SHADE, "tex_ward_panel")
    low = 1.1 if dado else 0.0
    mp.wall(b, name, x0, x1, z + low, z + TOP, y - 0.01, high=high, col=col)
    if dado:
        mp.wall(b, dado, x0, x1, z, z + low, y - 0.05, high=low, col=col)
        b.box(x0, x1, y - 0.1, y - 0.04, z + low, z + low + 0.08, (0.3, 0.2, 0.14), "tex_planks")


def solid(b, s):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        b.box(x0, x1, -0.7, 9.0, z0, z1, *(((0.40, 0.33, 0.30), "tex_plaster_old") if z0 < YEAR else (CLINIC, "tex_clinic_tile")))
    elif k == "shop_floor":
        floor(b, x0, x1, z0, z1, "marble", "pale_stone", BACK + 0.2, GOLD)
    elif k == "works_floor":
        floor(b, x0, x1, z0, z1, "works_floor", "clinic_tile", BACK + 0.2, CYAN)
    elif k == "paint_floor":
        floor(b, x0, x1, z0, z1, "paint_boards", "planks_dark", BACK + 0.2, WARM)
    elif k == "ceiling":
        b.box(x0, x1, -0.62, BACK + 0.4, z0, z1, SHADE, "tex_ward_panel")
    elif k == "press":  # shuts on a shoulder, a shin, a hand
        b.box(x0, x1, -0.5, 1.5, z0, z1 - 0.3, PANEL, "tex_ward_panel")
        b.box(x0 - 0.05, x1 + 0.05, -0.56, 1.56, z1 - 0.3, z1, CLEAN, "tex_pale_stone")
        b.box(x0 + 0.2, x1 - 0.2, -0.6, -0.56, z1 - 0.62, z1 - 0.54, hexcol(CYAN), "neon")
        for i in range(3):
            b.box(x0 + 0.3 + i * 0.7, x0 + 0.62 + i * 0.7, -0.54, -0.5, z0 + 0.12, z0 + 0.4, STEEL, "tex_metal")
    elif k == "gantry":
        ledge(b, x0, x1, z1, CYAN, 1.2)
        for x in (x0 + 0.3, x1 - 0.4):
            b.box(x, x + 0.1, 0.9, 1.0, z1, WORKS + TOP, STEEL, "tex_metal")
    else:
        raise SystemExit(f"no look for a '{k}' block")


def shop(b, layout):
    w = X(800)
    shell(b, 0.0, w, 0.0, "shop_panel", (0.36, 0.35, 0.36), high=5.0)
    b.box(4.4, 15.4, 1.3, 3.0, 0.0, 0.34, CLEAN, "tex_pale_stone")  # the display plinth
    b.box(4.36, 15.44, 1.26, 1.3, 0.12, 0.2, hexcol(GOLD), "neon")
    for x in (6.25, 10.5, 14.0):
        b.box(x - 1.0, x + 1.0, BACK - 0.14, BACK - 0.06, 1.4, 4.6, (0.30, 0.36, 0.44), "neon")
        b.cyl((x, 1.9, 0.36), 0.6, 0.05, "z", hexcol(WHITE), 16)
        b.lamp(x, 0.4, 3.2, WHITE, 4.5, 1.2)
        b.box(x - 0.35, x + 0.35, 1.2, 1.26, 0.36, 0.56, hexcol("f4f0e4"))  # a price, turned away
    b.box(4.0, 16.0, BACK - 0.2, BACK - 0.06, 5.0, 5.16, hexcol(GOLD), "neon")
    mp.prop(b, "shop_sign", 8.4, 2.4, BACK - 0.16)
    mp.prop(b, "shop_plinth", 12.3, 0.34, 2.2, scale=0.9, col=PALE_CARD)  # and one stand with nothing on it yet
    place(b, "planter", 2.2, 0.0, 2.4, col=CARD)
    place(b, "planter", 19.4, 0.0, 2.4, col=CARD)
    ceiling_lights(b, 0.0, w, TOP, 0.8, 5.0, WARM, 0.9)
    doors = {d["id"]: d for d in layout["doors"]}
    door(b, "glass_doors", door_x(doors["arcade_side"], BACK - 0.12, 800.0), 0.0, BACK - 0.12, PINK)
    lift(b, X(doors["goods_lift"]["x"]), 0.0)


def casting(b, z):
    shell(b, 0.0, 37.5, z, "works_wall", NAVY)
    # The line: a belt of faces along the back, going nowhere tonight.
    b.box(7.4, 36.0, 2.3, 3.3, z + 0.86, z + 1.02, STEEL, "tex_metal")
    b.box(7.4, 36.0, 2.26, 2.3, z + 0.9, z + 0.96, hexcol(CYAN), "neon")
    x = 8.0
    while x < 36.0:
        b.box(x, x + 0.16, 2.5, 3.1, z, z + 0.86, SHADE, "tex_metal")
        x += 3.4
    for i in range(13):
        b.cyl((X(330 + i * 88), 2.7, z + 1.07), 0.16, 0.1, "z", CLEAN, 10)
    # moulds on the wall, for hands
    b.box(8.0, 36.2, BACK - 0.16, BACK - 0.02, z + 1.9, z + 4.6, STEEL, "tex_metal")
    mp.wall(b, "casting_wall", 8.1, 36.1, z + 2.0, z + 4.5, BACK - 0.18, high=2.5, col=(0.34, 0.34, 0.38))
    for x in (12.0, 20.0, 30.0):  # arms over the line, stopped halfway
        b.box(x - 0.12, x + 0.12, 2.6, 2.84, z + 3.4, z + TOP, STEEL, "tex_metal")
        b.box(x - 0.9, x + 0.12, 2.64, 2.8, z + 3.3, z + 3.46, CLEAN, "tex_pale_stone")
        b.box(x - 0.92, x - 0.76, 2.64, 2.8, z + 2.6, z + 3.4, STEEL, "tex_metal")
        b.box(x - 0.9, x - 0.78, 2.66, 2.78, z + 2.52, z + 2.6, hexcol(RED), "neon")
    # Hands, sorted by size. A head, waiting for a face.
    mp.prop(b, "works_hands", 5.4, z, 2.0, col=PALE_CARD)
    mp.prop(b, "works_head", 7.6, z + 1.02, 2.5, col=PALE_CARD)
    for x in (16.2, 26.0):
        mp.prop(b, "works_press", x, z, 2.2, col=PALE_CARD)
    mp.prop(b, "works_crate", 35.4, z, 2.1, col=PALE_CARD)
    for i, x in enumerate((3.0, 9.0, 15.0, 21.0, 27.0, 33.0)):
        b.lamp(x, 0.2, z + 3.0, (WHITE, CYAN)[i % 2], 6.5, 1.1)
    ceiling_lights(b, 0.0, 37.5, z + TOP, 0.8, 6.0, WHITE, 0.6)


def hooks(b, z):
    """One to Eight, and one hook more."""
    x0, x1 = 37.5, 53.6
    shell(b, x0, x1, z, "works_wall", (0.3, 0.3, 0.34))
    b.box(x0, x0 + 0.4, 0.8, BACK, z, z + TOP, PANEL, "tex_ward_panel")
    top = z + 3.76
    h = mp.size("works_rail", mp.depth_scale(1.68))[1]
    mp.rail(b, "works_rail", 38.6, 53.0, top - h, 1.68, col=PALE_CARD)
    for i in range(9):
        x = X(1570 + i * 60)
        drop = mp.size("works_hook_one", mp.depth_scale(1.6))[1]
        mp.prop(b, "works_hook_one", x, top - drop, 1.6, col=PALE_CARD)
        b.box(x - 0.22, x + 0.22, 1.5, 1.53, z + 3.84, z + 4.12, hexcol("d8d4c4" if i < 8 else "7a7a80"))
        for k in range(min(i + 1, 5)):  # tally marks
            b.box(x - 0.16 + k * 0.07, x - 0.13 + k * 0.07, 1.48, 1.5, z + 3.89, z + 4.07, C["black"])
        if i % 2 == 0 and i < 8:
            b.lamp(x + 0.7, 0.4, z + 2.6, BLUE, 4.2, 1.0)
    b.lamp(X(1570 + 8 * 60), 0.6, z + 2.6, WHITE, 3.6, 1.3)


def school(b, z):
    x0, x1 = 53.6, 72.2
    shell(b, x0, x1, z, "works_wall", NAVY)
    b.box(x0, x0 + 0.4, 0.8, BACK, z, z + TOP, PANEL, "tex_ward_panel")
    # The board: a house, five people, one of them circled.
    b.box(58.0, 68.0, BACK - 0.2, BACK - 0.06, z + 1.7, z + 5.3, CLEAN, "tex_pale_stone")
    b.box(58.2, 67.8, BACK - 0.24, BACK - 0.2, z + 1.9, z + 5.1, (0.05, 0.12, 0.16), "neon")
    def ink(xa, xb, za, zb, col=CYAN):
        b.box(xa, xb, BACK - 0.28, BACK - 0.24, z + za, z + zb, hexcol(col), "neon")
    ink(59.0, 63.8, 2.3, 2.36); ink(59.0, 59.06, 2.3, 3.8); ink(63.74, 63.8, 2.3, 3.8); ink(58.8, 64.0, 3.8, 3.86)
    for i in range(5):
        px = 59.7 + i * 0.84
        h = (0.95, 0.9, 0.62, 0.5, 0.82)[i]
        col = RED if i == 4 else CYAN
        ink(px - 0.12, px + 0.12, 2.42, 2.42 + h * 0.66, col); ink(px - 0.09, px + 0.09, 2.46 + h * 0.7, 2.46 + h, col)
    ink(62.72, 63.4, 3.42, 3.46, RED); ink(62.72, 63.4, 2.38, 2.41, RED); ink(62.7, 62.74, 2.38, 3.46, RED); ink(63.38, 63.42, 2.38, 3.46, RED)
    for i in range(5):  # a list, with ticks
        ink(64.8, 66.6 - (i * 0.37) % 0.7, 4.5 - i * 0.44, 4.58 - i * 0.44)
        ink(67.0, 67.16, 4.48 - i * 0.44, 4.62 - i * 0.44, "7dffb0" if i != 2 else RED)
    b.lamp(61.0, 2.2, z + 3.2, CYAN, 6.5, 1.2)
    b.lamp(66.0, 2.2, z + 3.2, CYAN, 6.0, 1.0)
    for i in range(6):  # desks for a class of one
        cx = 56.4 + i * 2.6
        b.box(cx - 0.6, cx + 0.6, 1.4, 2.0, z + 0.86, z + 0.92, CLEAN, "tex_pale_stone")
        b.box(cx - 0.06, cx + 0.06, 1.64, 1.76, z, z + 0.86, STEEL)
        b.box(cx - 0.34, cx + 0.34, 1.86, 1.9, z + 0.96, z + 1.36, SHADE, "tex_metal")
        b.box(cx - 0.3, cx + 0.3, 1.84, 1.86, z + 1.0, z + 1.32, hexcol(CYAN) if i == 2 else (0.05, 0.07, 0.1), "neon")
    ceiling_lights(b, x0, x1, z + TOP, 0.8, 6.2, WHITE, 0.6)


def paint_room(b, x0, x1, z, warm):
    """Edda's room. warm: how it was in the first year."""
    shell(b, x0, x1, z, "paint_plain", (0.24, 0.23, 0.22) if warm else (0.22, 0.21, 0.24), dado="paint_dado")
    mid = (x0 + x1) / 2
    for x in (mid - 6.6, mid + 6.4):  # where Edda tried colours out
        mp.prop(b, "paint_wall", x, z + 1.5, BACK - 0.03, scale=0.62, mode="tex", col=(0.24, 0.23, 0.22) if warm else (0.22, 0.21, 0.24))
    c = 0.62 if warm else 0.55
    for cx in (mid - 3.8, mid + 3.8):
        mp.prop(b, "paint_shelf", cx, z + 1.7, BACK - 0.1, col=(c, c, c))


def edda_bench(b, x0, z, y, photo, lit, bare):
    """Her bench: bare lengths of it from x0, and the end she works at."""
    w = mp.size("paint_bench_bare", mp.depth_scale(y))[0]
    for i in range(bare):
        mp.prop(b, "paint_bench_bare", x0 + (i + 0.5) * w, z, y, flip=i % 2 == 1, col=PALE_CARD)
    x = x0 + (bare + 0.5) * w
    mp.prop(b, "paint_bench", x, z, y - 0.02, col=(0.62, 0.6, 0.6))
    mp.prop(b, "paint_photo", photo, z + 2.0, BACK - 0.12)
    b.lamp(x + 0.4, y - 0.9, z + 1.6, WARM, 5.0, 1.7 if lit else 1.2)


def records(b, z):
    x0, x1 = 88.6, 125.0
    shell(b, x0, x1, z, "works_wall", (0.3, 0.3, 0.34))
    y = BACK - 0.7
    b.box(x0 + 1.6, x1 - 1.6, y, BACK, z, z + 6.0, PANEL, "tex_metal")
    mp.wall(b, "records_wall", x0 + 1.6, x1 - 1.6, z, z + 6.0, y - 0.02, high=2.4, col=(0.34, 0.34, 0.4))  # drawers, one light on each
    # the desk Ten works at
    mp.prop(b, "works_console", 104.8, z, 2.0)
    for i, x in enumerate(range(91, 124, 5)):
        b.lamp(x, 0.6, z + 3.0, (RED, VIOLET, WHITE)[i % 3], 6.4, 1.15)
    ceiling_lights(b, x0, x1, z + TOP, 0.8, 7.0, WHITE, 0.6)
    # drawer nine, a little open
    dx = X(4720)
    mp.prop(b, "works_drawer", dx, z, y - 0.5, col=PALE_CARD)
    b.lamp(dx, y - 1.2, z + 1.5, CYAN, 4.4, 1.5)


def works(b, layout):
    z = WORKS
    casting(b, z)
    hooks(b, z)
    school(b, z)
    x0, x1 = 72.2, 88.6
    b.box(x0, x0 + 0.4, 0.8, BACK, z, z + TOP, PANEL, "tex_ward_panel")
    b.box(x1 - 0.4, x1, 0.8, BACK, z, z + TOP, PANEL, "tex_ward_panel")
    paint_room(b, x0, x1, z, False)
    edda_bench(b, 79.8, z, 1.5, 80.4, False, 2)
    b.box(75.6, 77.4, 1.6, 2.2, z, z + 0.8, (0.42, 0.27, 0.19), "tex_planks")  # her side table, with the letter
    b.lamp(76.0, 0.4, z + 2.4, WARM, 4.6, 0.9)
    b.lamp(81.4, -0.6, z + 2.4, WARM, 5.0, 1.0)
    records(b, z)
    doors = {d["id"]: d for d in layout["doors"]}
    lift(b, X(doors["lift_below"]["x"]), z)


def first_year(b):
    z = YEAR
    paint_room(b, 0.0, 20.0, z, True)
    edda_bench(b, 12.4, z, 2.3, 10.0, True, 1)
    # the stool Nine sat on
    b.cyl((X(490), 0.4, z + 0.02), 0.3, 0.04, "z", (0.42, 0.27, 0.19), 10)
    mp.prop(b, "paint_window", 9.6, z + 3.9, BACK - 0.12, mode="glow", col=(0.85, 0.8, 0.72))  # early
    for x in (4.0, 10.0, 15.5):
        b.lamp(x, 0.2, z + 2.8, "ffd8a8", 7.0, 1.4)
    door(b, "door_service", 2.0, z, BACK - 0.12, WARM, step=False)


def main():
    layout = load_layout("centre_works")
    mp.load()
    cw.clear_scene()
    b = WorksBuilder("works")
    for s in layout["solids"]:
        solid(b, s)
    shop(b, layout)
    works(b, layout)
    first_year(b)
    save("works", "WorksSet", b)


if __name__ == "__main__":
    main()
