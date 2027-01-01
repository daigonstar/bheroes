#!/usr/bin/env python3
"""Build the 3D sets for the hidden half of the City Centre, from
levels/centre_<name>/layout.json:

    interchange, high_platform, night_market, hidden_rooms, buried_river

    blender --background --python tools/blender/build_centre_hidden.py            (all five)
    blender --background --python tools/blender/build_centre_hidden.py -- night_market

Each one writes assets/3d/centre/<name>_set.glb and an editable
art_source/blender/centre_<name>_set.blend. The parts come from
build_city_centre.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import C, X, Z, hexcol  # noqa: E402
from build_city_centre import (BLUE, CARD, CLEAN, CLINIC, CYAN, DUSK, FOOTING, GOLD, GRATE, PALE, PINK, SHADE, VIOLET, WARM, WHITE,  # noqa: E402
                               door, door_x, edge, floor, glow_card, lamp_post, ledge, load_layout, place, save, skyline, slab, tower)

STEEL = C["steel_dk"]
WATER = "2a6a86"


BRASS = (0.5, 0.4, 0.24)


def box_of(s):
    return X(s["x"]), X(s["x"] + s["w"]), Z(s["y"] + s["h"]), Z(s["y"])


def doors(b, layout, piece, y, width, light):
    """A door behind every way through that isn't a hatch in the floor."""
    for d in layout["doors"]:
        if d["style"] != "hatch":
            door(b, piece, door_x(d, y, width), Z(d["y"]), y, light)
        else:
            hatch(b, X(d["x"]), Z(d["y"]))


def hatch(b, x, z):
    b.box(x - 0.55, x + 0.55, -0.3, 0.7, z, z + 0.06, GRATE, "tex_plat_grate")
    b.box(x - 0.6, x - 0.55, -0.34, 0.74, z, z + 0.1, hexcol(GOLD), "neon")
    b.box(x + 0.55, x + 0.6, -0.34, 0.74, z, z + 0.1, hexcol(GOLD), "neon")
    for sx in (x - 0.3, x + 0.24):
        b.box(sx, sx + 0.06, 0.8, 0.86, z, z + 1.7, STEEL)
    for k in range(5):
        b.box(x - 0.3, x + 0.3, 0.8, 0.84, z + 0.25 + k * 0.32, z + 0.3 + k * 0.32, STEEL)


def strips(b, x0, x1, z, top, cols, y=0.9, every=4.4, dead=5):
    """Hanging tube lights. Every few of them is dead."""
    x, i = x0 + every / 2, 0
    while x < x1:
        on = i % dead != dead - 2
        b.box(x - 0.8, x + 0.8, y - 0.1, y + 0.1, z, z + 0.1, hexcol(cols[i % len(cols)]) if on else (0.08, 0.08, 0.1), "neon")
        for hx in (x - 0.7, x + 0.7):
            b.box(hx, hx + 0.04, y - 0.02, y + 0.02, z + 0.1, top, STEEL)
        if on:
            b.lamp(x, -0.4, z - 1.4, cols[i % len(cols)], 6.5, 1.1)
            b.lamp(x + 1.6, 2.4, z - 2.0, cols[(i + 1) % len(cols)], 6.0, 0.8)
        x += every
        i += 1


def carriage(b, x0, x1, z, y=2.7):
    """A train standing at the back of a platform."""
    b.box(x0, x1, y, y + 2.4, z + 0.35, z + 3.0, DUSK, "tex_metal")
    b.box(x0 - 0.05, x1 + 0.05, y - 0.06, y + 2.45, z + 3.0, z + 3.12, PALE, "tex_plate")
    wide, high = cw.piece_size("train_side")
    k = cw.TEXEL_M * (12.0 + y) / 12.0
    w, h = wide * k, min(high * k, 2.65)
    x = x0
    while x < x1 - 0.1:
        xe = min(x + w, x1)
        b.card(x, xe, z + 0.35, z + 0.35 + h, y - 0.04, "train_side", "cut", col=(0.62, 0.62, 0.68), src=(0.0, 0.0, wide * (xe - x) / w, h / k))
        x += w


def tunnel(b, x, z, y, glow, w=3.4, h=3.4):
    """A dark way out at the back: an arch with one light a long way down it."""
    b.box(x - w / 2, x + w / 2, y - 0.04, y, z, z + h, (0.015, 0.015, 0.03), "neon")
    b.box(x - w / 2 - 0.3, x - w / 2, y - 0.4, y, z, z + h + 0.3, PALE, "tex_station_tile")
    b.box(x + w / 2, x + w / 2 + 0.3, y - 0.4, y, z, z + h + 0.3, PALE, "tex_station_tile")
    b.box(x - w / 2 - 0.3, x + w / 2 + 0.3, y - 0.4, y, z + h, z + h + 0.35, PALE, "tex_station_tile")
    b.box(x - w / 2 - 0.3, x + w / 2 + 0.3, y - 0.46, y - 0.4, z + h + 0.1, z + h + 0.2, hexcol(glow), "neon")
    for k in range(4):  # lamps shrinking towards the far end
        s = 0.5 - k * 0.1
        b.box(x - s * w * 0.7, x - s * w * 0.7 + 0.1, y - 0.07, y - 0.04, z + 0.6 + k * 0.28, z + 0.9 + k * 0.28, tuple(c * (0.9 - k * 0.2) for c in hexcol(glow)), "neon")
        b.box(x + s * w * 0.7 - 0.1, x + s * w * 0.7, y - 0.07, y - 0.04, z + 0.6 + k * 0.28, z + 0.9 + k * 0.28, tuple(c * (0.9 - k * 0.2) for c in hexcol(glow)), "neon")
    b.lamp(x, y - 1.6, z + 1.8, glow, 5.5, 1.0)


def exits(layout):
    return {e["id"]: (X(e["x"]), Z(e["y"])) for e in layout.get("exits", [])}


# ---------------------------------------------------------------- the Interchange

def interchange(b, layout):
    back, right = 5.4, X(3000)
    low, top = Z(162), Z(-500)
    for s in layout["solids"]:
        x0, x1, z0, z1 = box_of(s)
        k = s["kind"]
        if k == "wall":
            b.box(x0, x1, -0.7, 9.0, z0, z1, DUSK, "tex_station_tile")
        elif k == "hall":
            floor(b, x0, x1, z0, z1, "light_paving", "station_tile", back + 0.2, CYAN)
        elif k == "low_platform":
            floor(b, x0, x1, z0, z1, "concrete", "station_tile", back + 0.2, BLUE)
            edge(b, "hazard_edge", x0, x1, z1 - 0.24, z1 - 0.02, -0.74)
        elif k == "stair":
            b.box(x0, x1, -0.7, back, z0, z1 - 0.1, SHADE, "tex_station_tile")
            b.box(x0, x1, -0.74, back, z1 - 0.1, z1, FOOTING, "tex_light_paving")
            b.box(x0, x1, -0.78, -0.74, z1 - 0.09, z1 - 0.03, hexcol(CYAN), "neon")
        elif k == "gallery":
            slab(b, x0, x1, z0, z1, "light_paving", "station_tile", 2.6, GOLD)
            for x in (x0 + 0.3, (x0 + x1) / 2, x1 - 0.8):
                b.box(x, x + 0.5, 1.7, 2.2, 0.0, z0, PALE, "tex_station_tile")
        elif k == "gantry":
            ledge(b, x0, x1, z1, CYAN, 1.2)
            for x in (x0 + 0.2, x1 - 0.26):
                b.box(x, x + 0.06, 0.8, 0.86, z1, top, STEEL)
        elif k == "ceiling":
            b.box(x0, x1, -0.7, back + 0.4, z0, z1, DUSK, "tex_station_tile")
            b.box(x0, x1, -0.76, -0.7, z0, z0 + 0.14, PALE, "tex_metal")
        else:
            raise SystemExit(f"no look for a '{k}' block")
    b.box(0.0, right, back, back + 0.4, low - 1.0, top, DUSK, "tex_station_tile")
    b.box(0.0, X(2100), back - 0.08, back, 2.7, 2.85, hexcol(GOLD), "neon")
    b.box(X(2100), right, back - 0.08, back, low + 2.7, low + 2.85, hexcol(BLUE), "neon")
    strips(b, 0.0, 23.0, 3.4, top, (WHITE, WARM, WHITE, CYAN))
    strips(b, 24.0, 47.5, 9.4, top, (WARM, WHITE, GOLD))
    strips(b, 54.0, right, low + 5.6, top, (BLUE, WHITE, CYAN))
    for x in (50.6, 63.0, 67.4):  # pillars; the gallery stands on its own
        z = low if x > 54 else 0.0
        b.box(x - 0.35, x + 0.35, 3.4, 4.1, z, top, PALE, "tex_station_tile")
        b.box(x - 0.37, x + 0.37, 3.36, 3.4, z + 1.6, z + 1.75, hexcol(CYAN), "neon")
    # The line map: eleven lines, each its own colour, most of them dark.
    b.box(8.6, 13.0, back - 0.3, back - 0.1, 0.8, 3.2, SHADE, "tex_metal")
    for k, c in enumerate((WARM, CYAN, PINK, GOLD, BLUE, VIOLET)):
        z = 1.1 + k * 0.32
        b.box(8.9, 12.7 - (k % 3) * 0.7, back - 0.34, back - 0.3, z, z + 0.07, tuple(v * (0.9 if k < 3 else 0.35) for v in hexcol(c)), "neon")
        for x in (9.4, 10.6, 11.5):
            b.box(x, x + 0.14, back - 0.38, back - 0.3, z - 0.04, z + 0.12, CLEAN, "neon")
    b.lamp(10.8, back - 1.4, 2.0, CYAN, 4.0, 0.7)
    place(b, "bench", 14.0, 0.0, 1.5, col=CARD)
    place(b, "cabinets", 18.0, 0.0, 2.4, col=CARD)
    glow_card(b, "sign_station", 19.8, 5.2, 0.55, WHITE, 5.0, 0.7)  # hung from the ceiling, in front of the rods that hold the steps
    out = exits(layout)
    x, z = out["line_three"]
    carriage(b, x - 5.6, x + 6.0, z)
    door(b, "door_service", x, z, 2.55, WARM)
    x, z = out["goods_line"]  # a rolled shutter, warm from the other side
    b.box(x - 1.9, x + 1.9, back - 0.4, back - 0.1, z, z + 3.6, PALE, "tex_metal")
    for k in range(11):
        b.box(x - 1.7, x + 1.7, back - 0.48, back - 0.4, z + 0.12 + k * 0.29, z + 0.32 + k * 0.29, (0.42, 0.34, 0.3), "tex_plate")
    b.box(x - 1.7, x + 1.7, back - 0.5, back - 0.44, z, z + 0.1, hexcol("ff7a30"), "neon")
    b.lamp(x, back - 1.6, z + 0.6, "ff7a30", 5.5, 1.5)
    edge(b, "hazard_edge", x - 1.9, x + 1.9, z + 3.6, z + 3.85, back - 0.46)
    x, z = out["line_four"]  # stairs down into black water
    tunnel(b, x, z, back, BLUE, 4.0, 3.2)
    for k in range(4):
        b.box(x - 1.8, x + 1.8, back - 1.0 - k * 0.5, back - 0.5 - k * 0.5, z, z + 0.09, SHADE, "tex_light_paving")
    b.box(x - 1.9, x + 1.9, back - 0.12, back - 0.06, z + 0.1, z + 0.75, tuple(c * 0.6 for c in hexcol(WATER)), "neon")
    place(b, "crates", 60.6, low, 2.4, col=CARD)
    place(b, "missing_posters", 40.4, 0.5, back - 0.14, col=(0.42, 0.42, 0.48))
    b.box(42.4, 43.6, back - 0.3, back - 0.14, 2.6, 3.8, CLEAN, "tex_pale_stone")  # the stuck clock
    b.box(42.55, 43.45, back - 0.34, back - 0.3, 2.75, 3.65, (0.7, 0.68, 0.6), "neon", pane="")
    b.box(42.98, 43.02, back - 0.38, back - 0.34, 3.2, 3.58, (0.02, 0.02, 0.04), "neon")
    b.box(43.0, 43.3, back - 0.38, back - 0.34, 3.18, 3.22, (0.02, 0.02, 0.04), "neon")
    doors(b, dict(doors=[d for d in layout["doors"] if d["id"] != "market_stairs"]), "door_service", back - 0.12, 3000.0, WHITE)
    door(b, "door_wood", X(1860), Z(-162), 2.5, PINK)
    b.box(X(1860) - 1.4, X(1900), 2.6, 3.0, Z(-162), Z(-162) + 3.4, DUSK, "tex_back_brick")


# ---------------------------------------------------------------- the High Platform

def high_platform(b, layout):
    right = X(2200)
    for s in layout["solids"]:
        x0, x1, z0, z1 = box_of(s)
        k = s["kind"]
        if k == "post_wall":
            b.box(x0, x1, -0.7, 9.0, z0, z1, PALE, "tex_tower_white")
        elif k == "deck":
            floor(b, x0, x1, z0, z1, "light_paving", "pale_stone", 3.4, GOLD)
            b.box(x0, x1, 3.0, 3.4, z1, z1 + 0.06, hexcol(GOLD), "neon")
        elif k == "canopy":
            b.box(x0, x1, -0.6, 3.0, z0, z1 - 0.06, SHADE, "tex_pale_stone")
            b.box(x0 - 0.05, x1 + 0.05, -0.64, 3.0, z1 - 0.06, z1, FOOTING, "tex_light_paving")
            b.box(x0, x1, -0.68, -0.62, z0 + 0.04, z0 + 0.14, hexcol(WHITE), "neon")
            for x in (x0 + 0.6, (x0 + x1) / 2, x1 - 0.9):
                b.box(x, x + 0.3, 2.0, 2.3, 0.0, z0, SHADE, "tex_pale_stone")
                b.lamp(x + 0.15, 0.0, z0 - 1.0, WARM, 6.0, 1.1)
        elif k == "rib":
            ledge(b, x0, x1, z1, GOLD, 1.3)
        else:
            raise SystemExit(f"no look for a '{k}' block")
    # A rail behind the deck, and the train the residents ride standing on it.
    b.box(-20.0, right + 20.0, 4.4, 5.4, -1.2, -0.4, PALE, "tex_pale_stone")
    b.box(-20.0, right + 20.0, 4.34, 4.4, -0.7, -0.6, hexcol(CYAN), "neon")
    out = exits(layout)
    x, z = out["line_seven"]
    carriage(b, x - 7.0, x + 6.6, 0.0, 3.7)
    door(b, "door_service", x, z, 3.5, CYAN)
    x, z = out["express"]  # residents' gates
    for gx in (x - 1.6, x, x + 1.6):
        b.box(gx - 0.12, gx + 0.12, 2.2, 2.5, 0.0, 1.5, CLEAN, "tex_pale_stone")
        b.box(gx - 0.14, gx + 0.14, 2.16, 2.2, 1.2, 1.34, hexcol(PINK), "neon")
    for gx in (x - 0.8, x + 0.8):
        b.box(gx - 0.66, gx + 0.66, 2.3, 2.36, 0.25, 1.2, (0.4, 0.5, 0.62), "tex_pale_stone")
    b.lamp(x, 0.8, 1.8, PINK, 4.5, 0.8)
    x, z = out["white_gate"]  # the Spire's own gate: no handle on this side
    b.box(x - 2.6, x + 2.6, 2.4, 3.2, 0.0, 6.4, SHADE, "tex_pale_stone")
    b.box(x - 1.5, x + 1.5, 2.3, 2.4, 0.0, 4.4, FOOTING, "tex_clinic_tile")
    b.box(x - 0.03, x + 0.03, 2.26, 2.3, 0.0, 4.4, hexcol(VIOLET), "neon")
    b.box(x - 1.6, x + 1.6, 2.26, 2.34, 4.4, 4.54, hexcol(VIOLET), "neon")
    b.lamp(x, 0.8, 2.6, VIOLET, 6.0, 1.4)
    for x in (6.6, 14.8, 25.4, 38.6, 46.4):
        lamp_post(b, x, 0.0, 1.8, WARM if int(x) % 2 else WHITE)
    for x in (9.0, 28.4, 43.0):
        place(b, "bench", x, 0.0, 2.0, col=CARD)
    for x in (4.6, 36.6, 48.0):
        place(b, "planter", x, 0.0, 2.4, col=CARD)
    door(b, "door_service", door_x(layout["doors"][0], 2.9, 2200.0), 0.0, 2.9, WHITE)
    b.box(X(1330), X(1330) + 0.1, 1.0, 1.1, Z(-378), Z(-378) + 3.4, STEEL)
    for k in range(4):
        b.box(X(1330) - 0.8 + k * 0.12, X(1330) + 0.9 - k * 0.12, 1.0, 1.06, Z(-378) + 1.8 + k * 0.42, Z(-378) + 1.86 + k * 0.42, STEEL)
    # The city from above, and the Spire behind all of it.
    skyline(b, -30.0, 85.0, seed=71)
    tower(b, 49.0, 60.0, 44.0, -20.0, 62.0, "tower_white", CLEAN, VIOLET)
    tower(b, 51.5, 57.5, 43.0, 62.0, 86.0, "tower_white", CLEAN, VIOLET)
    for x in (4.0, 20.0, 34.0, 52.0):
        b.lamp(x, -1.0, 5.0, (BLUE, PINK, VIOLET)[int(x) % 3], 8.0, 0.9)


# ---------------------------------------------------------------- the night market

def night_market(b, layout):
    back, right, top = 4.6, X(2200), Z(-440)
    up = Z(-162)
    for s in layout["solids"]:
        x0, x1, z0, z1 = box_of(s)
        k = s["kind"]
        if k in ("wall", "ceiling"):
            b.box(x0, x1, -0.7, 9.0, z0, z1, DUSK, "tex_back_brick")
        elif k == "market_floor":
            floor(b, x0, x1, z0, z1, "wet_road", "back_brick", back + 0.2, WARM)
        elif k == "mezzanine":
            slab(b, x0, x1, z0, z1, "metal", "metal", 2.4, PINK)
            for x in (x0 + 0.4, x0 + 7.0, x0 + 14.0, x1 - 0.7):
                b.box(x, x + 0.24, 1.8, 2.04, 0.0, z0, STEEL, "tex_metal")
        elif k == "shutter_box":
            ledge(b, x0, x1, z1, WARM, 1.4, 0.0)
        else:
            raise SystemExit(f"no look for a '{k}' block")
    b.box(0.0, right, back, back + 0.4, 0.0, top, (0.52, 0.38, 0.32), "tex_back_brick")
    # Shut shops upstairs and down, from when this was an ordinary arcade.
    for i in range(9):
        x = 4.0 + i * 5.8
        if i != 7:  # the vault stands here
            place(b, "shutter_%d" % (i % 4 + 1), x, 0.0, back - 0.1, col=(0.4, 0.38, 0.42))
        if 23.0 < x < 42.0:
            place(b, "shutter_%d" % ((i + 2) % 4 + 1), x, up, back - 0.1, col=(0.34, 0.32, 0.38))
    # The stalls people have put up in front of them.
    for i, x in enumerate((11.5, 19.0, 27.2, 32.5, 37.7, 42.5)):
        cloth = ((0.62, 0.18, 0.2), (0.16, 0.4, 0.5), (0.6, 0.42, 0.14))[i % 3]
        glow = (WARM, GOLD, PINK)[i % 3]
        b.box(x - 1.5, x + 1.5, 1.5, 2.3, 0.0, 0.95, (0.4, 0.3, 0.24), "tex_wood")
        b.box(x - 1.6, x + 1.6, 1.4, 2.35, 0.95, 1.02, PALE, "tex_wood")
        for sx in (x - 1.55, x + 1.49):
            b.box(sx, sx + 0.06, 1.5, 1.56, 0.0, 2.7, STEEL)
        for k in range(8):
            b.box(x - 1.7 + k * 0.425, x - 1.275 + k * 0.425, 1.2, 2.5, 2.66, 2.74, cloth if k % 2 else (0.68, 0.64, 0.6))
            b.box(x - 1.7 + k * 0.425, x - 1.275 + k * 0.425, 1.16, 1.2, 2.42, 2.74, cloth if k % 2 else (0.68, 0.64, 0.6))
        for k in range(5):
            b.quad(x - 1.28 + k * 0.52, x - 0.82 + k * 0.52, 1.02, 1.42, 1.6, "pane_goods_%d" % (1 + (i + k * 2) % 3), "cut", tuple(0.5 + v * 0.5 for v in hexcol((GOLD, CYAN, PINK, WHITE)[(i + k) % 4])))
        b.lamp(x, 0.6, 2.0, glow, 5.0, 1.3)
        b.lamp(x, 2.4, 3.4, glow, 4.5, 0.6)
    # Paper lanterns on strings, all the way along.
    for row, z in ((0, 3.55), (1, top - 1.2)):
        x = 1.4
        n = 0
        while x < right - 1.0:
            if row or not 21.8 < x < 43.8:
                c = (WARM, PINK, GOLD)[n % 3]
                cw.paper_lantern(b, x, 1.1, z, tuple(v * 0.9 for v in hexcol(c)), 0.23, 0.56)
                b.box(x - 0.02, x + 0.02, 1.08, 1.12, z, z + 0.4, STEEL)
                if n % 2 == 0:
                    b.lamp(x, 0.0, z - 1.0, c, 5.5, 0.9)
            x += 1.9
            n += 1
        b.box(0.0, right, 1.08, 1.12, z + 0.4, z + 0.44, STEEL)
    for i, x in enumerate((23.6, 28.4, 33.2, 38.0, 42.6)):
        b.lamp(x, 0.0, up - 1.0, (WARM, GOLD)[i % 2], 5.0, 0.9)
        b.lamp(x, -0.4, up + 2.2, (PINK, VIOLET)[i % 2], 6.0, 1.0)
    for piece, x, z, col in (("blade_ramen", 15.4, 4.5, WARM), ("blade_bar", 30.1, up + 1.2, PINK), ("blade_books", 35.9, up + 0.7, GOLD)):
        glow_card(b, piece, x, z, back - 0.4, col, 4.5, 0.9)
    # The vault nobody here has ever opened: a HeroDoor in the scene draws it.
    b.lamp(46.2, back - 1.6, 1.6, "ff4a58", 4.0, 0.9)
    doors(b, layout, "door_service", back - 0.35, 2200.0, WARM)


# ---------------------------------------------------------------- three rooms nobody mentions

def hidden_rooms(b, layout):
    top = Z(-280)
    look = {"studio": ("back_brick", "carpet", (0.33, 0.31, 0.37), 4.0), "flat": ("gala_wall", "marble", PALE, 4.4), "watch": ("ward_panel", "ward_panel", DUSK, 4.4)}
    for s in layout["solids"]:
        x0, x1, z0, z1 = box_of(s)
        k = s["kind"]
        room, _, part = k.partition("_")
        if part == "wall":
            b.box(x0, x1, -0.7, 6.0, z0, z1, DUSK, "tex_" + look[room][0])
        elif part == "floor":
            floor(b, x0, x1, z0, z1, look[room][1], "back_brick" if room == "studio" else "ward_panel", 5.0, {"studio": "6affa8", "flat": GOLD, "watch": VIOLET}[room])
            wall, _, tint, y = look[room]
            b.box(x0, x1, y, y + 0.4, 0.0, top, tint, "tex_" + wall)
        elif k == "amp":
            b.box(x0, x1, -0.5, 1.2, z0 - 0.9 if z1 < 2 else 1.45, z1 - 0.06, (0.2, 0.2, 0.26), "tex_metal")
            b.box(x0 - 0.03, x1 + 0.03, -0.54, 1.2, z1 - 0.06, z1, GRATE, "tex_plate")
            for q in range(3):
                cx, cz = x0 + 0.55 + q * 0.9, z1 - 0.62  # speakers, and a small light over each
                b.cyl((cx, -0.52, cz), 0.33, 0.06, "y", (0.34, 0.34, 0.42), 14, "tex_metal")
                b.cyl((cx, -0.56, cz), 0.26, 0.04, "y", (0.05, 0.05, 0.08), 14)
                b.cyl((cx, -0.59, cz), 0.1, 0.04, "y", (0.3, 0.3, 0.38), 10)
                b.box(cx + 0.3, cx + 0.36, -0.54, -0.5, z1 - 0.24, z1 - 0.18, hexcol("6affa8" if q % 2 else PINK), "neon")
        elif k == "shelf":
            b.box(x0, x1, -0.4, 1.2, z1 - 0.14, z1, (0.5, 0.36, 0.26), "tex_wood")
            b.box(x0, x1, -0.44, -0.4, z1 - 0.12, z1 - 0.06, hexcol(GOLD), "neon")
            for x in (x0 + 0.1, x1 - 0.2):
                b.box(x, x + 0.1, 0.9, 1.0, 0.0, z1 - 0.14, (0.4, 0.28, 0.2), "tex_wood")
        elif k == "console":
            b.box(x0, x1, -0.5, 1.2, max(0.0, z1 - 1.3), z1 - 0.06, (0.22, 0.22, 0.32), "tex_metal")
            b.box(x0 - 0.03, x1 + 0.03, -0.54, 1.2, z1 - 0.06, z1, GRATE, "tex_plate")
            for q in range(5):
                qx, c = x0 + 0.2 + q * 0.6, hexcol((VIOLET, CYAN)[q % 2])  # a small screen over a row of keys
                b.quad(qx, qx + 0.46, z1 - 0.56, z1 - 0.2, -0.54, "pane_screen", "glow", c)
                for key in range(4):
                    b.box(qx + key * 0.12, qx + 0.07 + key * 0.12, -0.54, -0.5, z1 - 0.72, z1 - 0.66, tuple(v * 0.5 for v in c), "neon")
        else:
            raise SystemExit(f"no look for a '{k}' block")
    for d in layout["doors"]:
        room = d["id"].split("_")[0]
        wood = room == "flat"
        door(b, "door_wood" if wood else "door_service", X(d["x"]) + 0.6, 0.0, look[room][3] - 0.12, WARM if wood else WHITE)
    # Dead Air: records, egg boxes on the wall, and the back of the big screen for a window.
    for i in range(16):
        x, z = 4.4 + (i % 8) * 0.72, 3.0 + (i // 8) * 0.72
        b.box(x, x + 0.6, 3.86, 4.0, z, z + 0.6, (0.42, 0.36, 0.3) if (i + i // 8) % 2 else (0.3, 0.26, 0.26), "tex_wood")
    b.box(15.6, 19.0, 3.84, 4.0, 2.2, 5.6, SHADE, "tex_metal")
    sleeves = ((0.63, 0.24, 0.39), (0.30, 0.30, 0.63), (0.75, 0.63, 0.48), (0.24, 0.42, 0.51), (0.45, 0.27, 0.54), (0.18, 0.18, 0.24))
    for row in range(4):  # record spines leaning on four boards, with one sleeve facing out on each
        z = 2.3 + row * 0.8
        b.box(15.65, 18.95, 3.5, 3.84, z, z + 0.06, (0.4, 0.28, 0.2), "tex_wood")
        face, x, k = 15.95 + (row * 5 % 4) * 0.6, 15.75, row * 7
        while x < 18.75:
            if face <= x < face + 0.62:
                b.box(x, x + 0.56, 3.56, 3.62, z + 0.06, z + 0.62, sleeves[k % 6])
                b.cyl((x + 0.28, 3.54, z + 0.34), 0.2, 0.03, "y", (0.05, 0.05, 0.08), 14)
                b.cyl((x + 0.28, 3.52, z + 0.34), 0.07, 0.03, "y", sleeves[(k + 2) % 6], 10)
                x, face = x + 0.62, 0.0
            else:
                b.box(x, x + 0.09, 3.58, 3.84, z + 0.06, z + 0.56 + 0.03 * (k * 5 % 3), sleeves[(k * k + k // 3) % 6])
                x += 0.12 if k % 7 else 0.24
            k += 1
    b.lamp(17.2, 2.0, 3.6, PINK, 6.0, 1.2)
    b.box(6.8, 9.2, 1.6, 2.4, 0.0, 1.0, (0.36, 0.28, 0.24), "tex_wood")
    for x in (7.1, 8.3):
        b.cyl((x + 0.3, 1.7, 1.02), 0.3, 0.06, "z", (0.05, 0.05, 0.08), 12)
    b.box(6.9, 9.1, 1.56, 1.6, 0.6, 0.7, hexcol("6affa8"), "neon")
    place(b, "cabinets", 11.8, 0.0, 2.8, col=CARD)
    for x, c in ((4.0, WARM), (8.4, "6affa8"), (13.0, WARM)):
        b.lamp(x, -0.2, 3.6, c, 6.5, 1.2)
    # The flat: dust sheets, one lamp, and the crossing in the window.
    f = 30.0
    for k in range(2):
        b.box(f + 8.2 + k * 2.7, f + 10.9 + k * 2.7, 4.3, 4.4, 1.3, 5.6, (0.8, 0.8, 0.8), "neon", pane="pane_city")
    for x in (f + 8.1, f + 10.85, f + 13.6):
        b.box(x, x + 0.12, 4.16, 4.3, 1.2, 5.7, BRASS, "tex_metal")
    b.box(f + 8.0, f + 13.8, 4.0, 4.3, 1.14, 1.3, SHADE, "tex_marble")
    for x0, x1, h in ((f + 5.5, f + 7.9, 1.1), (f + 14.4, f + 16.8, 0.9)):
        b.box(x0, x1, 2.2, 3.4, 0.0, h, SHADE, "tex_pale_stone")
        b.box(x0 + 0.2, x1 - 0.2, 3.0, 3.5, h, h + 0.6, SHADE, "tex_pale_stone")
    b.box(f + 17.4, f + 17.5, 2.4, 2.5, 0.0, 1.9, STEEL)
    b.taper(f + 17.45, 2.45, 1.85, 2.4, 0.42, 0.36, 0.22, 0.2, tuple(v * 0.8 for v in hexcol(WARM)), "neon")
    b.box(f + 17.2, f + 17.7, 2.2, 2.7, 0.0, 0.06, STEEL)
    b.lamp(f + 17.4, 1.2, 2.4, WARM, 7.0, 1.4)
    b.lamp(f + 10.8, 2.0, 3.6, PINK, 7.0, 1.2)
    b.lamp(f + 4.0, 0.0, 3.4, BLUE, 6.5, 0.9)
    # The watching room: a wall of screens, two chairs, one of them empty.
    w = 60.0
    for i in range(27):
        x, z = w + 5.6 + (i % 9) * 1.42, 2.0 + (i // 9) * 1.25
        c = {4: (0.9, 0.42, 0.24), 13: (0.62, 0.62, 0.68)}.get(i, tuple(v * (0.25 + 0.1 * (i * 7 % 5)) for v in hexcol((BLUE, CYAN, VIOLET)[i % 3])))
        b.box(x, x + 1.3, 4.24, 4.4, z, z + 1.12, SHADE, "tex_metal")
        b.box(x + 0.08, x + 1.22, 4.2, 4.24, z + 0.08, z + 1.04, tuple(min(1.0, v * 1.4) for v in c), "neon", pane="pane_screen")
    for x in (w + 7.6, w + 9.4):
        b.box(x - 0.35, x + 0.35, 2.0, 2.7, 0.5, 0.62, STEEL, "tex_metal")
        b.box(x - 0.35, x + 0.35, 1.9, 2.0, 0.62, 1.5, STEEL, "tex_metal")
        b.box(x - 0.05, x + 0.05, 2.3, 2.4, 0.0, 0.5, STEEL)
    for x, c in ((w + 3.4, VIOLET), (w + 8.6, BLUE), (w + 13.6, CYAN), (w + 18.2, VIOLET)):
        b.lamp(x, 1.4, 3.2, c, 6.5, 1.3)
        b.lamp(x, -0.8, 2.2, c, 5.0, 0.7)
    place(b, "cabinets", w + 18.0, 0.0, 2.6, col=CARD)


# ---------------------------------------------------------------- the buried river

def buried_river(b, layout):
    back, right, top = 5.6, X(2400), Z(-740)
    for s in layout["solids"]:
        x0, x1, z0, z1 = box_of(s)
        k = s["kind"]
        if k in ("wall", "ceiling"):
            b.box(x0, x1, -0.7, 9.0, z0, z1, DUSK, "tex_brick_wall")
        elif k == "river_bed":
            floor(b, x0, x1, z0, z1, "concrete", "brick_wall", 1.7, CYAN)
        elif k == "drain_block":
            b.box(x0, x1, -0.6, 1.6, z0, z1 - 0.06, PALE, "tex_concrete")
            b.box(x0 - 0.04, x1 + 0.04, -0.64, 1.6, z1 - 0.06, z1, FOOTING, "tex_concrete")
        elif k == "pipe":
            ledge(b, x0, x1, z1, CYAN, 1.2)
            b.cyl(((x0 + x1) / 2, 0.4, z1 - 0.5), 0.26, x1 - x0, "x", C["steel"], 10)
        elif k == "culvert":
            slab(b, x0, x1, z0, z1, "concrete", "brick_wall", 2.6, WARM)
            for i in range(4):
                b.lamp(x0 + 2.0 + i * 4.0, -1.0, z0 - 1.4, (CYAN, BLUE)[i % 2], 6.0, 0.8)
        else:
            raise SystemExit(f"no look for a '{k}' block")
    b.box(0.0, right, back + 2.0, back + 2.4, -2.0, top, PALE, "tex_brick_wall")
    # The river itself, behind the walkway, still running.
    b.box(0.0, right, 1.7, back + 2.0, -0.2, -0.04, tuple(c * 0.7 for c in hexcol(WATER)), "neon")
    for i in range(110):
        x = (i * 3.7) % (right - 2.0)
        y = 2.0 + (i * 1.3) % 5.2
        b.box(x, x + 0.8 + (i % 4) * 0.4, y, y + 0.05, -0.04, 0.0, tuple(c * (0.36 + 0.1 * (i % 4)) for c in hexcol((CYAN, WATER, BLUE)[i % 3])), "neon")
    for x in range(4, 60, 9):  # brick arches carrying the plaza
        b.box(x - 0.6, x + 0.6, 4.6, 5.8, -0.6, top, PALE, "tex_brick_wall")
        b.box(x - 0.9, x + 0.9, 4.5, 5.9, top - 2.2, top - 1.6, CLEAN, "tex_pale_stone")
        cw.bulkhead_lamp(b, x, 4.6, 2.4, hexcol(CYAN if x % 2 else WARM))
        for z in (3.0, 8.6, 14.0):
            b.lamp(x + 2.4, 0.2, z, (CYAN, WARM, BLUE)[(x + int(z)) % 3], 7.5, 1.1)
    for x, z0, z1 in ((14.4, 0.0, top), (39.6, 0.0, Z(-486)), (49.4, 0.0, top)):  # downpipes
        b.cyl((x, 3.6, (z0 + z1) / 2), 0.4, z1 - z0, "z", (0.34, 0.4, 0.42), 10)
    # Daylight's cousin: the plaza lamps through the pavement grates.
    for x in (8.0, 31.0, 55.0):
        b.box(x - 1.2, x + 1.2, 0.6, 2.4, top - 0.1, top - 0.04, hexcol(WHITE), "neon")
        b.lamp(x, 0.6, top - 2.6, WHITE, 9.0, 1.4)
    place(b, "crates", 9.0, 0.0, 1.6, col=CARD)
    # The grate where the river leaves. (The welded door is a HeroDoor in the scene.)
    x = exits(layout)["aqueduct"][0]
    b.box(x - 1.3, x + 1.3, 2.4, 2.6, 0.0, 3.4, (0.02, 0.03, 0.05), "neon")
    for k in range(7):
        b.box(x - 1.25 + k * 0.4, x - 1.17 + k * 0.4, 2.3, 2.4, 0.0, 3.4, STEEL)
    for z in (0.9, 2.3):
        b.box(x - 1.3, x + 1.3, 2.28, 2.4, z, z + 0.1, STEEL)
    b.lamp(x, 1.2, 1.4, BLUE, 5.0, 1.1)
    doors(b, layout, "door_service", 2.3, 2400.0, WHITE)


SETS = {"interchange": interchange, "high_platform": high_platform, "night_market": night_market,
        "hidden_rooms": hidden_rooms, "buried_river": buried_river}


def main():
    wanted = [a for a in sys.argv[1:] if a in SETS] or list(SETS)
    for name in wanted:
        layout = load_layout("centre_" + name)
        cw.clear_scene()
        b = cw.Builder(name)
        SETS[name](b, layout)
        save(name, "".join(p.capitalize() for p in name.split("_")) + "Set", b)


if __name__ == "__main__":
    main()
