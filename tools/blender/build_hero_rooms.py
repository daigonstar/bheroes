#!/usr/bin/env python3
"""Build the 3D sets for the rooms only a later hero can open (docs/dev/hero-secrets.md),
from levels/<ward>_hero_rooms/layout.json:

    cinder, ward7, metro, dock19, centre, ward3

    blender --background --python tools/blender/build_hero_rooms.py            (all of them)
    blender --background --python tools/blender/build_hero_rooms.py -- metro

Each one writes assets/3d/hero_rooms/<ward>_set.glb and an editable
art_source/blender/<ward>_hero_rooms_set.blend. A room is a floor, walls and
shelves from its layout, a back wall and lights from LOOKS, and one function
below that puts the furniture in.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_city_centre as centre  # noqa: E402
import build_metro as metro  # noqa: E402  (also loads Dock 19's and Ward-7's picture sizes)
from build_cinder_ward import C, X, Z, hexcol  # noqa: E402
from build_city_centre import CARD, DUSK, GRATE, SHADE, ledge, place  # noqa: E402

cw = metro.cw
OUT_DIR = os.path.join(cw.ROOT, "assets", "3d", "hero_rooms")
STEEL = C["steel_dk"]
FLOOR = (0.36, 0.34, 0.40)
WOOD = (0.40, 0.28, 0.20)
WARM, AMBER, PINK, CYAN, BLUE, VIOLET, GREEN, RED, WHITE = ("ffcf94", "ff9a3c", "ff7db6", "5fe0ff", "7f9cff", "a86bff", "6affa0", "ff5a5a", "eef4ff")
EMERALD = "34d399"  # the Time Scar's light

# room: floor, wall and back wall textures, how deep it is, its lights, and how
# brightly the back wall is painted (dark textures need more).
LOOKS = {
    "loft": ("timber", "brick_wall", "brick_wall", 4.0, (WARM, AMBER, PINK), 0.6),
    "lockup": ("concrete_slab", "concrete_wall", "concrete_wall", 4.2, (BLUE, WHITE, CYAN), 0.55),
    "signal": ("timber", "metal", "tunnel_tiles", 4.0, (GREEN, WARM, GREEN), 0.36),
    "ward7_rack": ("abattoir_floor", "abattoir_tile", "abattoir_tile", 4.2, (RED, WHITE, PINK), 0.32),
    "vestry": ("nave_floor", "nave_wall", "nave_wall", 4.0, (VIOLET, WARM, WARM), 0.6),
    "metro_rack": ("plate", "metal", "pump_wall", 4.4, (CYAN, BLUE, CYAN), 0.5),
    "bonded": ("shed_floor", "corrugated", "corrugated_sheet", 4.2, (AMBER, WARM, RED), 0.6),
    "container": ("deck_plate", "corrugated", "container_teal", 2.6, (BLUE, WHITE, BLUE), 0.5),
    "vault": ("marble", "metal", "gala_wall", 4.0, (WARM, RED, WARM), 0.5),
    "pumphouse": ("concrete", "brick_wall", "brick_wall", 4.2, (CYAN, WHITE, CYAN), 0.38),
    "lockbox": ("clinic_floor", "ward_panel", "ward_panel", 4.2, (EMERALD, WHITE, EMERALD), 0.45),
    "bay": ("concrete", "corrugated", "brick_wall", 4.6, (AMBER, WARM, AMBER), 0.6),
}
# What the crate you climb is made of, by floor; wood where nothing is said.
CRATES = {"plate": "rivet_plate", "deck_plate": "corrugated", "concrete": "rivet_plate", "concrete_slab": "rivet_plate", "abattoir_floor": "rivet_plate"}


def room(b, ox, solids, look):
    """Everything the layout knows about: what you stand on and bump into."""
    top, side, back_tex, back, lights, tone = look
    paint = (tone, tone, tone * 1.08)
    roof = 0.0
    for s in solids:
        x0, x1 = X(s["x"]), X(s["x"] + s["w"])
        z0, z1 = Z(s["y"] + s["h"]), Z(s["y"])
        kind = s["kind"].split("_")[1]
        if kind == "floor":
            b.box(x0, x1, -0.7, back, -0.12, 0.0, FLOOR, "tex_" + top)
            b.box(x0, x1, -0.66, back, z0, -0.12, SHADE, "tex_" + side)
            b.box(x0, x1, -0.72, -0.66, -0.3, -0.24, tuple(c * 0.7 for c in hexcol(lights[0])), "neon")
        elif kind == "shelf":
            ledge(b, x0, x1, z1, lights[-1], 1.0)
            for x in (x0 + 0.15, x1 - 0.21):  # hung from the wall behind
                b.box(x, x + 0.06, 1.0, back, z1 - 0.16, z1 - 0.1, STEEL)
        elif kind == "crate":  # the first step up: solid, so nobody has to duck under it
            b.box(x0, x1, -0.55, 0.9, z0, z1 - 0.08, (0.4, 0.33, 0.32), "tex_" + CRATES.get(top, "timber"))
            b.box(x0 - 0.04, x1 + 0.04, -0.6, 0.95, z1 - 0.08, z1, GRATE, "tex_plat_grate")
            b.box(x0 + 0.1, x1 - 0.1, -0.58, -0.55, z1 - 0.2, z1 - 0.14, hexcol(lights[-1]), "neon")
            for x in (x0, x1 - 0.12):
                b.box(x, x + 0.12, -0.6, -0.55, z0, z1 - 0.08, STEEL, "tex_metal")
        else:
            b.box(x0, x1, -0.7, back + 0.4, z0, z1, DUSK, "tex_" + side)
            if kind == "ceiling":
                roof = z0
                b.box(x0, x1, -0.76, -0.7, z0, z0 + 0.14, STEEL, "tex_metal")
    b.box(ox, ox + 20.0, back, back + 0.4, -0.2, roof, paint, "tex_" + back_tex)
    b.box(ox, ox + 20.0, back - 0.08, back, 0.0, 0.3, SHADE, "tex_metal")
    # The way out, on the back wall behind its BuildingDoor.
    b.box(ox + 2.0, ox + 3.7, back - 0.14, back, 0.0, 2.6, SHADE, "tex_metal")
    b.box(ox + 2.15, ox + 3.55, back - 0.18, back - 0.14, 0.0, 2.4, (0.03, 0.03, 0.05), "neon")
    b.box(ox + 2.15, ox + 3.55, back - 0.2, back - 0.14, 2.45, 2.53, hexcol(lights[1]), "neon")
    cw.doorstep(b, ox + 2.85, back - 0.18, 0.0, 1.4)
    # Tube lights, and the pools they throw.
    z = roof - 0.5
    for i in range(4):
        x = ox + 2.8 + i * 4.8
        c = lights[i % len(lights)]
        b.box(x - 0.7, x + 0.7, 1.4, 1.55, z, z + 0.09, hexcol(c), "neon")
        for hx in (x - 0.6, x + 0.56):
            b.box(hx, hx + 0.04, 1.45, 1.5, z + 0.09, roof, STEEL)
        b.lamp(x, 0.4, min(z - 1.6, 4.6), c, 7.0, 1.35)
        b.lamp(x + 1.8, 2.4, 2.2, lights[(i + 1) % len(lights)], 5.0, 0.8)
    return back, roof


def shelving(b, x0, x1, y, z1, rows, stuff):
    """A rack against the wall, with boxes of a few sizes and colours on it."""
    for x in (x0, (x0 + x1) / 2 - 0.04, x1 - 0.08):
        b.box(x, x + 0.08, y - 0.7, y, 0.0, z1, STEEL, "tex_metal")
    step = z1 / rows
    n = 0
    for r in range(rows):
        z = 0.12 + r * step
        b.box(x0, x1, y - 0.72, y, z - 0.07, z, STEEL, "tex_metal")
        x = x0 + 0.15
        while x < x1 - 0.5:
            w, h = 0.36 + (n * 7 % 4) * 0.1, 0.26 + (n * 5 % 3) * 0.12
            if n % 6 != 4:
                b.box(x, min(x + w, x1 - 0.1), y - 0.62, y - 0.1, z, z + min(h, step - 0.2), stuff[n % len(stuff)], "tex_concrete")
                b.box(x + 0.08, x + 0.2, y - 0.64, y - 0.62, z + 0.08, z + 0.18, (0.62, 0.58, 0.5), "neon")  # its label
            x += w + 0.07
            n += 1


# ---------------------------------------------------------------- the furniture

def loft(b, o, back, roof):
    # Pigeonholes to the roof, a letter in most of them.
    b.box(o + 5.0, o + 18.6, back - 0.3, back, 0.4, roof - 1.6, WOOD, "tex_timber")
    z, r = 0.7, 0
    while z < roof - 2.3:
        for k in range(17):
            x = o + 5.2 + k * 0.78
            b.box(x, x + 0.64, back - 0.34, back - 0.3, z, z + 0.6, (0.05, 0.035, 0.04), "neon")
            if (k * 7 + r * 5) % 4:
                tilt = ((k * 3 + r) % 3) * 0.05
                pale = ((0.62, 0.56, 0.46), (0.5, 0.48, 0.5), (0.6, 0.42, 0.42))[(k + r * 2) % 3]
                b.box(x + 0.1 + tilt, x + 0.42 + tilt, back - 0.38, back - 0.34, z + 0.02, z + 0.36 + tilt, pale, "lit")
        z += 0.78
        r += 1
    for x, h in ((13.4, 0.9), (14.6, 1.3), (17.0, 0.8)):  # mail sacks
        b.taper(o + x, 1.9, 0.0, h, 1.0, 0.9, 0.5, 0.5, (0.42, 0.36, 0.28), "tex_awning_cloth")
    b.box(o + 0.9, o + 1.7, 1.4, 2.4, 0.0, 0.9, WOOD, "tex_timber")


def lockup(b, o, back, roof):
    grey = ((0.36, 0.34, 0.34), (0.44, 0.38, 0.3), (0.3, 0.34, 0.42))
    shelving(b, o + 5.0, o + 10.4, back, 4.4, 5, grey)
    shelving(b, o + 11.4, o + 18.8, back, 4.4, 5, grey)
    # The cage in front of the far shelves.
    for k in range(13):
        x = o + 11.2 + k * 0.62
        b.box(x, x + 0.05, 2.6, 2.65, 0.0, 5.2, STEEL)
    for z in (0.1, 2.4, 5.1):
        b.box(o + 11.2, o + 18.7, 2.58, 2.66, z, z + 0.08, STEEL, "tex_metal")
    place(b, "cabinets", o + 4.6, 0.0, 2.2, col=CARD)


def signal(b, o, back, roof):
    # The lever frame: eleven levers, one of them pulled.
    b.box(o + 4.6, o + 10.6, 1.8, 2.8, 0.0, 0.8, STEEL, "tex_metal")
    for k in range(11):
        x = o + 4.9 + k * 0.52
        lean = 0.5 if k == 7 else 0.0
        c = (0.3, 0.75, 0.42) if k == 7 else ((0.55, 0.2, 0.2), (0.24, 0.32, 0.55), (0.5, 0.5, 0.52))[k % 3]
        b.box(x, x + 0.09, 1.9 - lean, 2.0 - lean, 0.8, 1.9 - lean * 0.5, c, "tex_metal")
        b.box(x - 0.02, x + 0.11, 1.86 - lean, 2.04 - lean, 1.9 - lean * 0.5, 2.08 - lean * 0.5, (0.6, 0.6, 0.64), "lit")
    # The window over the line, and the signal that is still green.
    b.box(o + 8.2, o + 17.0, back - 0.1, back, 2.7, 5.4, (0.02, 0.035, 0.04), "neon")
    for x in (8.1, 11.0, 13.9, 16.9):
        b.box(o + x, o + x + 0.14, back - 0.2, back - 0.1, 2.6, 5.5, STEEL, "tex_metal")
    for z in (2.56, 5.4):
        b.box(o + 8.1, o + 17.1, back - 0.2, back - 0.1, z, z + 0.14, STEEL, "tex_metal")
    for k in range(5):
        b.box(o + 12.0 + k * 0.9, o + 12.12 + k * 0.9, back - 0.14, back - 0.1, 3.2 + k * 0.1, 3.4 + k * 0.1, tuple(c * (0.7 - k * 0.12) for c in hexcol(WARM)), "neon")
    b.cyl((o + 15.4, back - 0.16, 4.3), 0.2, 0.06, "y", hexcol(GREEN), 10, "neon")
    b.lamp(o + 15.4, back - 1.4, 4.2, GREEN, 5.0, 0.8)
    b.box(o + 13.0, o + 15.4, 1.8, 2.7, 0.0, 1.0, WOOD, "tex_timber")
    b.box(o + 13.5, o + 14.2, 2.0, 2.4, 1.0, 1.06, (0.6, 0.56, 0.48), "lit")


def ward7_rack(b, o, back, roof):
    # Workbench, clamps, and somebody's reflexes in jars.
    b.box(o + 4.6, o + 10.4, 1.8, 2.9, 0.86, 1.0, STEEL, "tex_plate")
    for x in (4.7, 7.4, 10.2):
        b.box(o + x, o + x + 0.12, 1.9, 2.8, 0.0, 0.86, STEEL)
    for k in range(6):
        x = o + 5.0 + k * 0.86
        glow = hexcol((RED, VIOLET)[k % 2])
        b.cyl((x + 0.17, 2.35, 1.25), 0.19, 0.5, "z", tuple(c * 0.28 for c in glow), 10, "neon")  # the fluid
        b.gem((x + 0.17, 2.16, 1.26), 0.07, 0.3, tuple(c * 0.8 for c in glow))  # and what's in it
        for z in (1.02, 1.54):
            b.cyl((x + 0.17, 2.35, z), 0.22, 0.07, "z", STEEL, 10, "tex_metal")
    # Blades on the wall, one gap.
    b.box(o + 12.2, o + 18.6, back - 0.12, back, 1.2, 4.6, (0.16, 0.13, 0.16), "tex_metal")
    for k in range(7):
        z = 1.5 + k * 0.42
        if k == 4:
            continue
        b.box(o + 12.8, o + 17.0, back - 0.2, back - 0.14, z, z + 0.07, (0.66, 0.68, 0.76), "lit")
        b.box(o + 17.0, o + 18.0, back - 0.22, back - 0.12, z - 0.02, z + 0.09, (0.42, 0.12, 0.14), "lit")
    place(b, "sign_red_circuit", o + 8.0, 3.2, back - 0.1, mode="glow")
    b.lamp(o + 8.0, back - 1.2, 3.6, RED, 5.0, 1.2)
    for x in (11.3, 19.0):
        place(b, "hook", o + x, roof - 2.2, 2.4, col=CARD)


def vestry(b, o, back, roof):
    # Plain robes on pegs, benches, candles. No masks anywhere.
    b.box(o + 5.0, o + 18.4, back - 0.1, back, 3.2, 3.36, WOOD, "tex_timber")
    for k in range(12):
        x = o + 5.6 + k * 1.1
        if k in (3, 8):
            continue
        tone = ((0.5, 0.44, 0.38), (0.42, 0.38, 0.44), (0.46, 0.4, 0.34))[k % 3]
        b.taper(x, back - 0.24, 1.0, 3.1, 0.74, 0.2, 0.34, 0.12, tone, "tex_awning_cloth")
    for x0 in (6.0, 12.4):
        b.box(o + x0, o + x0 + 3.6, 1.9, 2.5, 0.5, 0.62, WOOD, "tex_timber")
        for x in (x0 + 0.2, x0 + 3.2):
            b.box(o + x, o + x + 0.16, 2.0, 2.4, 0.0, 0.5, WOOD, "tex_timber")
    for x, z, y in ((7.6, 0.62, 2.0), (14.6, 0.62, 2.0), (17.6, 0.0, 1.8), (4.4, 0.0, 2.6)):
        place(b, "candles", o + x, z, y, mode="glow")
        b.lamp(o + x, y - 1.0, z + 0.9, WARM, 4.0, 1.1)
    place(b, "reed_shelf", o + 18.2, 0.0, back - 0.5, col=CARD)


def metro_rack(b, o, back, roof):
    for k in range(8):
        x = o + 5.2 + k * 1.86
        place(b, "rack_violet" if k == 5 else "rack_cold", x, 0.0, back - 0.2, col=CARD)
        b.box(x - 0.6, x + 0.6, back - 0.3, back - 0.24, 4.4, 4.48, hexcol(VIOLET if k == 5 else CYAN), "neon")
    b.lamp(o + 14.5, back - 1.4, 1.8, VIOLET, 5.0, 1.6)
    for k in range(5):  # cable trays, everything running one way
        b.box(o, o + 20.0, back - 1.2 + k * 0.14, back - 1.12 + k * 0.14, roof - 1.0, roof - 0.94, hexcol((CYAN, BLUE)[k % 2]) if k % 2 else STEEL, "neon" if k % 2 else "lit")
    for i in range(16):  # frost on the floor
        x = o + 4.4 + (i * 2.3) % 14.6
        b.box(x, x + 0.7, 1.4 + (i % 4) * 0.4, 1.5 + (i % 4) * 0.4, 0.0, 0.015, (0.3, 0.42, 0.5), "neon")


def bonded(b, o, back, roof):
    crates = ((0.46, 0.34, 0.24), (0.4, 0.3, 0.24), (0.34, 0.34, 0.38))
    shelving(b, o + 4.8, o + 10.2, back, 4.2, 4, crates)
    for x, z in ((12.0, 0.0), (13.9, 0.0), (15.8, 0.0), (12.9, 1.35), (14.8, 1.35), (18.0, 0.0)):
        b.box(o + x - 0.85, o + x + 0.85, back - 1.6, back - 0.1, z, z + 1.3, crates[int(x) % 2], "tex_timber")
        b.box(o + x - 0.3, o + x + 0.3, back - 1.63, back - 1.6, z + 0.5, z + 0.8, (0.6, 0.16, 0.14), "lit")  # DUTY UNPAID
        for hx in (-0.6, 0.5):  # air holes
            b.box(o + x + hx, o + x + hx + 0.08, back - 1.63, back - 1.6, z + 1.0, z + 1.08, (0.02, 0.02, 0.02), "neon")
    b.box(o + 5.0, o + 7.4, 1.7, 2.5, 0.0, 1.0, WOOD, "tex_timber")
    b.box(o + 5.6, o + 6.6, 1.8, 2.3, 1.0, 1.08, (0.6, 0.56, 0.46), "lit")  # the ledger
    b.box(o + 6.9, o + 7.0, 2.0, 2.1, 1.0, 1.5, STEEL)
    b.box(o + 6.7, o + 7.2, 1.9, 2.3, 1.5, 1.66, hexcol(AMBER), "neon")


def container(b, o, back, roof):
    # Ribs, blankets, and eleven small holes near the roof.
    for k in range(9):
        x = o + 1.2 + k * 2.3
        b.box(x, x + 0.14, back - 0.14, back, 0.0, roof, (0.24, 0.3, 0.34), "tex_metal")
    for k in range(11):
        x = o + 6.0 + k * 1.05
        b.cyl((x, back - 0.05, 5.3), 0.07, 0.05, "y", hexcol(WHITE), 8, "neon")
        # The light each one lets in, thrown down the wall.
        b.box(x - 0.03, x + 0.03, back - 0.03, back - 0.01, 4.2, 5.2, (0.14, 0.17, 0.24), "neon")
    b.lamp(o + 11.0, 1.0, 4.8, WHITE, 7.5, 1.2)
    for x, c in ((6.2, (0.4, 0.24, 0.24)), (8.6, (0.24, 0.3, 0.42)), (12.8, (0.36, 0.34, 0.26)), (15.4, (0.3, 0.26, 0.38)), (18.0, (0.26, 0.34, 0.3))):
        b.box(o + x - 0.9, o + x + 0.9, 1.3, 2.2, 0.0, 0.14, c, "tex_awning_cloth")
        b.box(o + x + 0.5, o + x + 0.86, 1.4, 2.0, 0.14, 0.3, tuple(v * 1.4 for v in c), "tex_awning_cloth")
    for k in range(11):  # tally marks: days
        x = o + 9.6 + k * 0.2
        b.box(x, x + 0.04, back - 0.02, back - 0.01, 1.7, 2.1, (0.5, 0.52, 0.55), "neon")


def vault(b, o, back, roof):
    # Little locked drawers, each with a number and a light. One is open.
    b.box(o + 4.8, o + 18.8, back - 0.3, back, 0.3, 5.4, (0.4, 0.34, 0.3), "tex_metal")
    for r in range(7):
        for k in range(20):
            x, z = o + 5.0 + k * 0.68, 0.5 + r * 0.68
            opened = r == 3 and k == 9
            b.box(x, x + 0.58, back - (0.8 if opened else 0.36), back - 0.3, z, z + 0.58, (0.5, 0.42, 0.32), "tex_metal")
            c = hexcol(GREEN) if opened else tuple(v * (0.75 if (k * 5 + r * 3) % 7 else 0.2) for v in hexcol(AMBER))
            b.box(x + 0.24, x + 0.34, back - (0.84 if opened else 0.4), back - 0.36, z + 0.4, z + 0.46, c, "neon")
    b.box(o + 13.6, o + 16.2, 1.7, 2.5, 0.0, 1.0, (0.36, 0.12, 0.16), "tex_carpet")
    b.box(o + 14.4, o + 15.4, 1.9, 2.3, 1.0, 1.2, WOOD, "tex_timber")
    b.lamp(o + 14.9, 0.8, 1.9, WARM, 4.0, 1.2)


def pumphouse(b, o, back, roof):
    for x, r in ((6.6, 1.0), (10.6, 1.0), (14.6, 1.0)):
        b.cyl((o + x, back - 1.2, 1.3), r, 2.4, "x", (0.32, 0.42, 0.46), 14, "tex_metal")
        for e in (-1.24, 1.16):
            b.box(o + x + e, o + x + e + 0.1, back - 2.3, back - 0.1, 0.2, 2.4, STEEL, "tex_metal")
        b.cyl((o + x, back - 1.2, 3.8), 0.24, 3.2, "z", (0.3, 0.38, 0.42), 10, "tex_metal")
        # a dial, its needle in the red on the last one
        b.cyl((o + x, back - 2.24, 1.6), 0.32, 0.08, "y", STEEL, 12, "tex_metal")
        b.cyl((o + x, back - 2.3, 1.6), 0.25, 0.04, "y", (0.52, 0.5, 0.42), 12, "neon")
        cw.rod(b, o + x, 1.6, o + x + (0.17 if x > 14 else -0.1), 1.7 if x > 14 else 1.78, back - 2.36, 0.035, (0.08, 0.05, 0.06))
        b.box(o + x - 0.06, o + x + 0.06, back - 2.27, back - 2.22, 2.02, 2.1, hexcol(CYAN if x < 14 else RED), "neon")
    b.cyl((o + 10.0, back - 1.2, 5.4), 0.26, 19.6, "x", (0.3, 0.38, 0.42), 10, "tex_metal")
    # The other way out: a pipe with its grille on the floor.
    b.cyl((o + 18.2, back - 0.2, 1.0), 0.7, 0.4, "y", STEEL, 16, "tex_metal")
    b.cyl((o + 18.2, back - 0.44, 1.0), 0.56, 0.1, "y", (0.01, 0.015, 0.02), 16, "neon")
    b.box(o + 16.7, o + 17.7, 1.8, 2.8, 0.0, 0.06, GRATE, "tex_plat_grate")
    for i in range(9):  # scratches by the door
        x = o + 4.0 + (i % 5) * 0.13
        b.box(x, x + 0.03, back - 0.03, back - 0.01, 0.9 + (i % 3) * 0.2, 1.5 + (i % 3) * 0.2, (0.62, 0.56, 0.52), "neon")


def lockbox(b, o, back, roof):
    # Evidence crates on racks, each with two dates on it, and the thing in the middle nobody has dated.
    pale = ((0.42, 0.46, 0.46), (0.36, 0.4, 0.42), (0.46, 0.48, 0.44))
    shelving(b, o + 5.0, o + 9.6, back, 4.6, 4, pale)
    shelving(b, o + 14.6, o + 19.0, back, 4.6, 4, pale)
    b.box(o + 10.6, o + 13.6, back - 1.8, back - 0.2, 0.0, 0.5, STEEL, "tex_metal")
    for x in (10.6, 13.5):
        for y in (back - 1.8, back - 0.3):
            b.box(o + x, o + x + 0.1, y, y + 0.1, 0.5, 3.4, STEEL, "tex_metal")
    b.box(o + 10.6, o + 13.6, back - 1.8, back - 0.2, 3.4, 3.6, STEEL, "tex_metal")
    b.gem((o + 12.1, back - 1.0, 1.9), 0.42, 0.9, hexcol(EMERALD))
    for k in range(3):
        b.box(o + 11.0 + k * 0.9, o + 11.4 + k * 0.9, back - 1.0, back - 0.96, 1.1 + k * 0.6, 1.16 + k * 0.6, hexcol("a7f3d0"), "neon")
    b.lamp(o + 12.1, back - 2.6, 2.0, EMERALD, 7.0, 2.0)


def bay(b, o, back, roof):
    # The last bus, nose out, doors open, its lights on.
    y, paint = back - 2.3, (0.34, 0.42, 0.50)
    x0, x1 = o + 8.6, o + 18.8
    b.box(x0, x1, y, back - 0.1, 0.4, 1.4, paint, "tex_metal")
    b.box(x0, x1, y, back - 0.1, 2.5, 3.1, paint, "tex_metal")
    b.box(x0 + 0.1, x1 - 0.1, y + 0.9, y + 1.0, 1.4, 2.5, tuple(c * 0.5 for c in hexcol(WARM)), "neon")
    b.box(x0, x1, y - 0.02, y, 1.1, 1.24, (0.62, 0.26, 0.24))
    for k in range(9):
        x = x0 + k * (x1 - x0 - 0.14) / 8
        b.box(x, x + 0.14, y, y + 0.14, 1.4, 2.5, paint, "tex_metal")
    b.box(x0 + 0.7, x0 + 1.8, y - 0.04, y, 0.45, 2.5, tuple(c * 0.7 for c in hexcol(WARM)), "neon")
    b.box(x0 + 0.3, x0 + 1.5, y - 0.04, y, 2.65, 2.95, hexcol(AMBER), "neon")
    for x in (x0 + 2.7, x1 - 1.9):
        b.cyl((x, y + 0.08, 0.48), 0.48, 0.28, "y", (0.10, 0.10, 0.12), 14)
        b.cyl((x, y - 0.08, 0.48), 0.22, 0.05, "y", (0.42, 0.42, 0.46), 8)
    b.lamp(x0 + 1.2, y - 1.2, 1.8, WARM, 6.0, 1.6)
    b.lamp(x1 - 2.0, y - 1.4, 2.0, WARM, 6.0, 1.2)
    shelving(b, o + 4.6, o + 7.8, back, 3.4, 3, ((0.4, 0.3, 0.24), (0.3, 0.3, 0.34)))
    for x in (5.2, 6.4):
        b.cyl((o + x, 2.0, 0.24), 0.5, 0.44, "z", (0.10, 0.10, 0.12), 14)


FURNITURE = {"loft": loft, "lockup": lockup, "signal": signal, "ward7_rack": ward7_rack, "vestry": vestry,
             "metro_rack": metro_rack, "bonded": bonded, "container": container, "vault": vault, "pumphouse": pumphouse,
             "lockbox": lockbox, "bay": bay}
WARDS = ("cinder", "ward7", "metro", "dock19", "centre", "ward3")


def build(ward):
    with open(os.path.join(cw.ROOT, "levels", ward + "_hero_rooms", "layout.json")) as f:
        layout = json.load(f)
    rooms = {}
    for s in layout["solids"]:
        rooms.setdefault(s["kind"].split("_")[0], []).append(s)
    cw.clear_scene()
    b = cw.Builder(ward)
    for name, solids in rooms.items():
        ox = X(min(s["x"] for s in solids if s["kind"].endswith("floor")))
        look = name if name in LOOKS else f"{ward}_{name}"
        back, roof = room(b, ox, solids, LOOKS[look])
        FURNITURE[look](b, ox, back, roof)
    root = cw.bpy.data.objects.new(ward.capitalize() + "HeroRooms", None)
    cw.bpy.context.scene.collection.objects.link(root)
    objs = b.to_objects(cw.make_materials(), root)
    os.makedirs(OUT_DIR, exist_ok=True)
    cw.export_glb(os.path.join(OUT_DIR, ward + "_set.glb"))
    cw.bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, ward + "_hero_rooms_set.blend"), compress=True)
    print(f"{ward}: {len(rooms)} rooms, {len(objs)} objects")


if __name__ == "__main__":
    for one in [a for a in sys.argv[1:] if a in WARDS] or WARDS:
        build(one)
