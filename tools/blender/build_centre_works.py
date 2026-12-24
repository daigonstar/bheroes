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
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import C, X, Z, hexcol  # noqa: E402
from build_city_centre import (BLUE, CARD, CLEAN, CLINIC, CYAN, DUSK, FOOTING, GOLD, PALE, PINK, SHADE, VIOLET, WARM, WHITE,  # noqa: E402
                               ceiling_lights, door, door_x, floor, ledge, load_layout, place, save)

BACK = 4.4
TOP = 7.0
WORKS, YEAR = Z(1400), Z(2800)
RED = "ff4a5c"
STEEL = (0.30, 0.31, 0.36)
WOOD = (0.42, 0.27, 0.19)
PANEL = (0.33, 0.36, 0.42)


class Num(float):
    """A lamp's range or energy, written 1p1 for 1.1: Godot allows no "." in a
    node's name, and Ps1Set would read 6.5 and 1.1 as 6 and 5."""

    def __format__(self, spec):
        return format(float(self), spec).replace(".", "p")


class WorksBuilder(cw.Builder):
    def lamp(self, x, y, z, col_hex, rng=6.0, energy=1.0):
        super().lamp(x, y, z, col_hex, Num(rng), Num(energy))


def lift(b, x, z, y=3.2):
    """The goods lift: a steel cage with a lit ceiling and a strip of floor numbers."""
    b.box(x - 1.5, x + 1.5, y + 0.9, y + 1.0, z, z + 3.4, (0.16, 0.18, 0.24), "tex_ward_panel")
    b.box(x - 1.2, x + 1.2, y + 0.1, y + 0.9, z + 0.02, z + 0.06, STEEL, "tex_metal")
    b.box(x - 1.1, x + 1.1, y + 0.2, y + 0.8, z + 3.0, z + 3.06, hexcol(WHITE), "neon")
    for sx in (x - 1.5, x + 1.2):
        b.box(sx, sx + 0.3, y - 0.1, y + 1.0, z, z + 3.4, PALE, "tex_pale_stone")
    b.box(x - 1.5, x + 1.5, y - 0.1, y + 1.0, z + 3.1, z + 3.6, PALE, "tex_pale_stone")
    for i in range(5):
        b.box(x - 0.6 + i * 0.26, x - 0.46 + i * 0.26, y - 0.14, y - 0.1, z + 3.28, z + 3.42, hexcol(GOLD if i == 1 else "38404e"), "neon" if i == 1 else "lit")
    b.lamp(x, y - 0.8, z + 2.2, WHITE, 4.5, 1.1)


def shell(b, x0, x1, z, wall, tex, dado=None, y=BACK):
    b.box(x0, x1, y, y + 0.3, z, z + TOP, wall, tex)
    if dado:
        b.box(x0, x1, y - 0.06, y, z, z + 1.1, dado, "tex_pale_stone")
        b.box(x0, x1, y - 0.1, y - 0.04, z + 1.1, z + 1.18, CLEAN, "tex_pale_stone")


def solid(b, s):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        b.box(x0, x1, -0.7, 9.0, z0, z1, *(((0.40, 0.33, 0.30), "tex_plaster_old") if z0 < YEAR else (CLINIC, "tex_clinic_tile")))
    elif k == "shop_floor":
        floor(b, x0, x1, z0, z1, "marble", "pale_stone", BACK + 0.2, GOLD)
    elif k == "works_floor":
        floor(b, x0, x1, z0, z1, "clinic_floor", "clinic_tile", BACK + 0.2, CYAN)
    elif k == "paint_floor":
        floor(b, x0, x1, z0, z1, "planks", "planks_dark", BACK + 0.2, WARM)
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


def bench(b, x0, x1, z, y, h=1.0, top=WOOD, tex="tex_planks"):
    b.box(x0, x1, y - 0.45, y + 0.45, z + h - 0.08, z + h, top, tex)
    for x in (x0 + 0.08, x1 - 0.2):
        b.box(x, x + 0.12, y - 0.36, y - 0.24, z, z + h - 0.08, SHADE, "tex_metal")
        b.box(x, x + 0.12, y + 0.24, y + 0.36, z, z + h - 0.08, SHADE, "tex_metal")


def stand(b, x, z, y, h=1.0):
    """What an unfinished head sits on."""
    b.cyl((x, y, z + 0.04), 0.2, 0.06, "z", STEEL, 10)
    b.cyl((x, y, z + h / 2), 0.035, h, "z", CLEAN, 8)


def paint_pots(b, x, z, y, seed):
    r = random.Random(seed)
    for i in range(7):
        px = x + i * 0.15
        b.cyl((px, y, z + 0.08), 0.055, 0.16, "z", CLEAN, 8)
        b.cyl((px, y, z + 0.165), 0.045, 0.012, "z", hexcol(r.choice(("4aa8e0", "e0a07a", "3a5a8a", "c86a5a", "f0dcc8", "4a3428"))), 8)


def shop(b, layout):
    w = X(800)
    shell(b, 0.0, w, 0.0, (0.46, 0.45, 0.50), "tex_marble", (0.36, 0.34, 0.40))
    b.box(4.4, 15.4, 1.3, 3.0, 0.0, 0.34, CLEAN, "tex_pale_stone")  # the display plinth
    b.box(4.36, 15.44, 1.26, 1.3, 0.12, 0.2, hexcol(GOLD), "neon")
    for x in (6.25, 10.5, 14.0):
        b.box(x - 1.0, x + 1.0, BACK - 0.14, BACK - 0.06, 1.4, 4.6, (0.30, 0.36, 0.44), "neon")
        b.cyl((x, 1.9, 0.36), 0.6, 0.05, "z", hexcol(WHITE), 16)
        b.lamp(x, 0.4, 3.2, WHITE, 4.5, 1.2)
        b.box(x - 0.35, x + 0.35, 1.2, 1.26, 0.36, 0.56, hexcol("f4f0e4"))  # a price, turned away
    b.box(4.0, 16.0, BACK - 0.2, BACK - 0.06, 5.0, 5.16, hexcol(GOLD), "neon")
    place(b, "planter", 2.2, 0.0, 2.4, col=CARD)
    place(b, "planter", 19.4, 0.0, 2.4, col=CARD)
    ceiling_lights(b, 0.0, w, TOP, 0.8, 5.0, WARM, 0.9)
    doors = {d["id"]: d for d in layout["doors"]}
    door(b, "glass_doors", door_x(doors["arcade_side"], BACK - 0.12, 800.0), 0.0, BACK - 0.12, PINK)
    lift(b, X(doors["goods_lift"]["x"]), 0.0)


def casting(b, z):
    shell(b, 0.0, 37.5, z, CLINIC, "tex_clinic_tile", PANEL)
    # The line: a belt of faces along the back, going nowhere tonight.
    b.box(7.4, 36.0, 2.3, 3.3, z + 0.86, z + 1.02, STEEL, "tex_metal")
    b.box(7.4, 36.0, 2.26, 2.3, z + 0.9, z + 0.96, hexcol(CYAN), "neon")
    x = 8.0
    while x < 36.0:
        b.box(x, x + 0.16, 2.5, 3.1, z, z + 0.86, SHADE, "tex_metal")
        x += 3.4
    for i in range(13):
        b.cyl((X(330 + i * 88), 2.7, z + 1.07), 0.16, 0.1, "z", CLEAN, 10)
    for i in range(9):  # moulds on the wall: two halves of a person each
        cx = 9.2 + i * 3.1
        for sx in (-0.5, 0.5):
            b.box(cx + sx - 0.42, cx + sx + 0.42, BACK - 0.22, BACK - 0.06, z + 2.1, z + 4.6, (0.24, 0.25, 0.30), "tex_metal")
            b.box(cx + sx - 0.12, cx + sx + 0.12, BACK - 0.25, BACK - 0.22, z + 4.0, z + 4.36, SHADE)
            b.box(cx + sx - 0.22, cx + sx + 0.22, BACK - 0.25, BACK - 0.22, z + 2.9, z + 3.94, SHADE)
            for lx in (-0.13, 0.13):
                b.box(cx + sx + lx - 0.08, cx + sx + lx + 0.08, BACK - 0.25, BACK - 0.22, z + 2.2, z + 2.86, SHADE)
    for x in (12.0, 20.0, 30.0):  # arms over the line, stopped halfway
        b.box(x - 0.12, x + 0.12, 2.6, 2.84, z + 3.4, z + TOP, STEEL, "tex_metal")
        b.box(x - 0.9, x + 0.12, 2.64, 2.8, z + 3.3, z + 3.46, CLEAN, "tex_pale_stone")
        b.box(x - 0.92, x - 0.76, 2.64, 2.8, z + 2.6, z + 3.4, STEEL, "tex_metal")
        b.box(x - 0.9, x - 0.78, 2.66, 2.78, z + 2.52, z + 2.6, hexcol(RED), "neon")
    # A tray of left hands.
    b.box(5.0, 7.0, 1.5, 2.2, z, z + 0.8, PANEL, "tex_ward_panel")
    for i in range(10):
        hx, hy = 5.2 + (i % 5) * 0.36, 1.66 + (i // 5) * 0.32
        b.taper(hx, hy, z + 0.8, z + 0.98, 0.06, 0.03, 0.08, 0.03, CLEAN)
        for f in range(4):
            b.box(hx - 0.075 + f * 0.04, hx - 0.047 + f * 0.04, hy - 0.014, hy + 0.014, z + 0.98, z + 1.12, CLEAN)
    for i, x in enumerate((3.0, 9.0, 15.0, 21.0, 27.0, 33.0)):
        b.lamp(x, 0.2, z + 3.0, (WHITE, CYAN)[i % 2], 6.5, 1.1)
    ceiling_lights(b, 0.0, 37.5, z + TOP, 0.8, 6.0, WHITE, 0.6)


def hooks(b, z):
    """One to Eight, and one hook more."""
    x0, x1 = 37.5, 53.6
    shell(b, x0, x1, z, SHADE, "tex_ward_panel")
    b.box(x0, x0 + 0.4, 0.8, BACK, z, z + TOP, PANEL, "tex_ward_panel")
    b.box(38.6, 53.0, 1.6, 1.76, z + 3.6, z + 3.74, STEEL, "tex_metal")
    for i in range(9):
        x = X(1570 + i * 60)
        b.box(x - 0.03, x + 0.03, 1.66, 1.72, z + 2.7 if i < 8 else z + 2.5, z + 3.6, STEEL, "tex_metal")
        b.box(x - 0.03, x + 0.13, 1.66, 1.72, z + 2.7 if i < 8 else z + 2.5, z + 2.76 if i < 8 else z + 2.56, STEEL)
        b.box(x - 0.22, x + 0.22, 1.5, 1.53, z + 3.84, z + 4.12, hexcol("d8d4c4" if i < 8 else "7a7a80"))
        for k in range(min(i + 1, 5)):  # tally marks
            b.box(x - 0.16 + k * 0.07, x - 0.13 + k * 0.07, 1.48, 1.5, z + 3.89, z + 4.07, C["black"])
        if i % 2 == 0 and i < 8:
            b.lamp(x + 0.7, 0.4, z + 2.6, BLUE, 4.2, 1.0)
    b.lamp(X(1570 + 8 * 60), 0.6, z + 2.6, WHITE, 3.6, 1.3)


def school(b, z):
    x0, x1 = 53.6, 72.2
    shell(b, x0, x1, z, (0.34, 0.36, 0.44), "tex_clinic_tile", PANEL)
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
    shell(b, x0, x1, z, (0.40, 0.33, 0.30) if warm else (0.33, 0.32, 0.36), "tex_plaster_old", WOOD if warm else (0.30, 0.22, 0.19))
    mid = (x0 + x1) / 2
    for cx in (mid - 2.5, mid + 2.5):  # shelves of paint
        for h in (1.9, 2.6, 3.3):
            b.box(cx - 1.4, cx + 1.4, BACK - 0.5, BACK - 0.06, z + h - 0.05, z + h, WOOD, "tex_planks_dark")
            paint_pots(b, cx - 1.2, z + h, BACK - 0.3, int(cx * 7 + h * 10))
            paint_pots(b, cx + 0.1, z + h, BACK - 0.3, int(cx * 5 + h * 9))


def edda_bench(b, x0, x1, z, y, photo, lit):
    bench(b, x0, x1, z, y)
    paint_pots(b, x0 + 0.2, z + 1.0, y - 0.3, 5)
    b.box(photo - 0.3, photo + 0.3, BACK - 0.12, BACK - 0.06, z + 2.0, z + 2.8, hexcol("f0e6d2"))  # the photograph
    b.box(photo - 0.22, photo + 0.22, BACK - 0.14, BACK - 0.12, z + 2.14, z + 2.72, hexcol("8ab4cc"))
    b.box(photo - 0.1, photo + 0.1, BACK - 0.16, BACK - 0.14, z + 2.34, z + 2.6, hexcol("e8c0a0"))
    b.box(photo - 0.13, photo + 0.13, BACK - 0.17, BACK - 0.14, z + 2.54, z + 2.66, hexcol("2a3a5a"))
    b.box(photo - 0.16, photo + 0.16, BACK - 0.16, BACK - 0.14, z + 2.14, z + 2.32, hexcol("d8a03c"))
    # the horrible lamp
    lx = x1 - 0.3
    b.cyl((lx, y, z + 1.03), 0.16, 0.06, "z", hexcol("5a7a3a"), 10)
    b.box(lx - 0.02, lx + 0.02, y - 0.02, y + 0.02, z + 1.0, z + 1.7, hexcol("5a7a3a"))
    b.taper(lx - 0.1, y, z + 1.6, z + 1.86, 0.2, 0.2, 0.09, 0.09, hexcol("8aa04a"))
    b.box(lx - 0.22, lx + 0.02, y - 0.12, y + 0.12, z + 1.57, z + 1.6, hexcol(WARM), "neon")
    b.lamp(lx - 0.3, y - 0.9, z + 1.6, WARM, 5.0, 1.7 if lit else 1.2)
    # the kettle
    b.taper(x0 + 1.6, y, z + 1.0, z + 1.22, 0.14, 0.12, 0.09, 0.08, hexcol("b04a3a"))
    b.box(x0 + 1.5, x0 + 1.7, y - 0.02, y + 0.02, z + 1.3, z + 1.33, C["black"])


def records(b, z):
    x0, x1 = 88.6, 125.0
    shell(b, x0, x1, z, (0.20, 0.21, 0.28), "tex_ward_panel")
    r = random.Random(412)
    y = BACK - 0.7
    x = x0 + 1.6
    while x < x1 - 1.6:  # drawers from floor to ceiling, one light on each
        b.box(x, x + 1.9, y, BACK, z, z + 5.4, PANEL, "tex_metal")
        for row in range(9):
            for col in range(2):
                dx = x + 0.08 + col * 0.92
                dz = z + 0.14 + row * 0.58
                b.box(dx, dx + 0.84, y - 0.05, y, dz, dz + 0.5, (0.36, 0.38, 0.45), "tex_pale_stone")
                b.box(dx + 0.3, dx + 0.54, y - 0.09, y - 0.05, dz + 0.3, dz + 0.34, STEEL)
                b.box(dx + 0.06, dx + 0.12, y - 0.07, y - 0.05, dz + 0.38, dz + 0.44, hexcol(RED if r.random() < 0.8 else CYAN), "neon")
        x += 2.0
    # the desk Ten works at
    b.box(103.4, 106.2, 1.9, 2.8, z, z + 0.95, (0.26, 0.28, 0.34), "tex_ward_panel")
    b.box(103.3, 106.3, 1.8, 2.9, z + 0.95, z + 1.02, CLEAN, "tex_pale_stone")
    for i in range(3):
        b.box(103.5 + i * 0.94, 104.3 + i * 0.94, 2.5, 2.54, z + 1.3, z + 2.0, (0.30, 0.05, 0.08), "neon")
        for k in range(4):
            b.box(103.6 + i * 0.94, 104.1 + i * 0.94, 2.47, 2.5, z + 1.4 + k * 0.14, z + 1.44 + k * 0.14, hexcol(RED), "neon")
    for i, x in enumerate(range(91, 124, 5)):
        b.lamp(x, 0.6, z + 3.0, (RED, VIOLET, WHITE)[i % 3], 6.4, 1.15)
    ceiling_lights(b, x0, x1, z + TOP, 0.8, 7.0, WHITE, 0.6)
    # drawer nine, a little open
    dx = X(4720)
    b.box(dx - 0.42, dx + 0.42, y - 0.5, y - 0.05, z + 0.72, z + 1.2, CLEAN, "tex_pale_stone")
    b.box(dx - 0.36, dx + 0.36, y - 0.46, y - 0.08, z + 1.2, z + 1.22, hexcol("8fe8ff"), "neon")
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
    edda_bench(b, 79.9, 86.6, z, 1.5, 80.4, False)
    b.box(75.6, 77.4, 1.6, 2.2, z, z + 0.8, WOOD, "tex_planks")  # her side table, with the letter
    b.lamp(76.0, 0.4, z + 2.4, WARM, 4.6, 0.9)
    b.lamp(81.4, -0.6, z + 2.4, WARM, 5.0, 1.0)
    records(b, z)
    doors = {d["id"]: d for d in layout["doors"]}
    lift(b, X(doors["lift_below"]["x"]), z)


def first_year(b):
    z = YEAR
    paint_room(b, 0.0, 20.0, z, True)
    edda_bench(b, 12.6, 17.4, z, 2.3, 10.0, True)
    # the stool Nine sat on
    b.cyl((X(490), 0.4, z + 0.02), 0.3, 0.04, "z", WOOD, 10)
    b.box(8.0, 11.2, BACK - 0.12, BACK - 0.06, z + 3.9, z + 5.6, (0.95, 0.78, 0.55), "neon")  # a high window, early
    for x in (8.0, 9.55, 11.1):
        b.box(x, x + 0.1, BACK - 0.2, BACK - 0.06, z + 3.8, z + 5.7, CLEAN, "tex_pale_stone")
    for x in (4.0, 10.0, 15.5):
        b.lamp(x, 0.2, z + 2.8, "ffd8a8", 7.0, 1.4)
    door(b, "door_service", 2.0, z, BACK - 0.12, WARM)


def main():
    layout = load_layout("centre_works")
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
