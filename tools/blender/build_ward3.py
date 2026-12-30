#!/usr/bin/env python3
"""Build the 3D sets for Ward-3, the Stopped Hour, from its layouts:

    main        levels/ward3            the street, the Time Scar and the Stopped Square
    tenements   levels/ward3_tenements  the walkways where nineteen households stayed
    exchange    levels/ward3_exchange   the telephone exchange
    school      levels/ward3_school     Ward-3 Primary, still at ten to nine
    post        levels/ward3_post       Containment Post 1

    blender --background --python tools/blender/build_ward3.py                 (all of them, and the kit)
    blender --background --python tools/blender/build_ward3.py -- main school  (only those)
    blender --background --python tools/blender/build_ward3.py -- --kit        (only the hanging debris)

Each writes assets/3d/ward3/<name>_set.glb and an editable art_source/blender/
ward3_<name>_set.blend. The rooms behind the hero gates are in build_hero_rooms.py.

Everything the Time Scar touches glows EMERALD, and nothing in it is ever violet.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_city_centre as centre  # noqa: E402
import build_metro as metro  # noqa: E402  (also loads Dock 19's and Ward-7's picture sizes)
import build_prologue as prologue  # noqa: E402  (the family cars from the opening film)
from build_cinder_ward import C, FY, X, Z, hexcol  # noqa: E402
from build_city_centre import CARD, CLINIC, DUSK, FOOTING, SHADE, glow_card, ledge, lamp_post  # noqa: E402
from build_dock19 import bar, crates, door  # noqa: E402
from build_ward7 import BRIGHT, COOL, DIM, GRATE, STEEL, WARM, door_x, edge, place, row  # noqa: E402

cw = metro.cw
OUT_DIR = os.path.join(cw.ROOT, "assets", "3d", "ward3")
KIT_DIR = os.path.join(OUT_DIR, "kit")
EMERALD, PALE_GREEN = "34d399", "a7f3d0"
LAMP, SODIUM, MOON, CLINIC_BLUE, RED = "ffd6a0", "ffb060", "9fb8e8", "bfe8ff", "ff5a5a"
BRICK = (0.42, 0.36, 0.36)
SLATE = (0.36, 0.38, 0.44)
TAR = (0.32, 0.31, 0.35)
WOOD = (0.44, 0.33, 0.25)
SCHOOL_GREEN = (0.34, 0.42, 0.38)

with open(os.path.join(cw.ROOT, "assets", "textures", "cinder_side", "pieces.json")) as _f:
    cw._PIECES.update(json.load(_f))
with open(os.path.join(cw.ROOT, "assets", "textures", "ward3", "pieces.json")) as _f:
    cw._PIECES.update(json.load(_f))


# ---------------------------------------------------------------- pieces of the ward

def glow(col, k=0.8):
    return tuple(c * k for c in hexcol(col))


def ground(b, x0, x1, z0, z1, top, side, back, tint=FOOTING, light=MOON):
    """Ground you walk on: a surface running back, a kerb, and the cut-away below."""
    b.box(x0, x1, -0.7, back, z1 - 0.12, z1, tint, "tex_" + top)
    b.box(x0, x1, -0.66, 3.0, z0, z1 - 0.12, SHADE, "tex_" + side)
    b.box(x0, x1, -0.74, -0.66, z1 - 0.18, z1, tint, "tex_pale_stone")
    x = x0 + 2.5
    while x < x1:
        b.lamp(x, -2.2, z1 - 1.4, light, 5.0, 0.55)
        x += 6.0


def crack(b, x, z, y, length, seed, down=True):
    """A split in something, with subtle Scar light showing through it."""
    r = random.Random(seed)
    step = length / 6
    for i in range(6):
        nx, nz = x + r.uniform(-0.35, 0.35), z - step if down else z + step
        bar(b, x, z, nx, nz, y, 0.08 - 0.01 * i, glow(EMERALD, 0.36), "neon", 0.02)
        if i in (1, 3):
            bar(b, x, z, x + r.choice((-1, 1)) * r.uniform(0.4, 0.75), z - r.uniform(0.1, 0.4), y, 0.04, glow(EMERALD, 0.24), "neon", 0.02)
        x, z = nx, nz


def chunk(b, x, y, z, w, d, h, tint=TAR, top="road_scar", seed=1, lit=True):
    """A lump of the street hanging in the air: flat on top, torn away underneath."""
    r = random.Random(seed)
    b.box(x - w / 2, x + w / 2, y - d / 2, y + d / 2, z - 0.14, z, FOOTING, "tex_" + top)
    b.box(x - w / 2 - 0.05, x + w / 2 + 0.05, y - d / 2 - 0.05, y + d / 2, z - 0.34, z - 0.14, (0.24, 0.25, 0.28), "tex_road_scar")
    x0, n = x - w / 2, max(2, int(w / 0.9))
    for i in range(n):  # roots of earth and pipe, longest in the middle
        cx = x0 + (i + 0.5) * w / n
        drop = h * (0.45 + 0.55 * math.sin(math.pi * (i + 0.5) / n)) * r.uniform(0.7, 1.1)
        b.taper(cx, y, z - 0.34 - drop, z - 0.3, 0.08, 0.08, w / n * 0.62, d * 0.46, (0.20, 0.22, 0.24), "tex_road_scar")
    if lit:
        b.box(x - w / 2 + 0.1, x + w / 2 - 0.1, y - d / 2 - 0.06, y - d / 2 - 0.04, z - 0.28, z - 0.22, glow(EMERALD, 0.32), "neon")


def lost_house(b, x, y, z, w, h, seed, tex="tex_brick_wet", tint=BRICK):
    """The front of a house that never finished falling, broken off at both ends."""
    r = random.Random(seed)
    parts = 4
    for i in range(parts):  # in slices, each a little out of step with the last
        px = x - w / 2 + i * w / parts
        lift = r.uniform(-0.5, 0.7)
        top = h * r.uniform(0.7, 1.0)
        b.box(px, px + w / parts - 0.12, y, y + 2.4, z + lift, z + lift + top, tint, tex)
        b.box(px - 0.04, px + w / parts - 0.08, y - 0.1, y + 2.4, z + lift + top, z + lift + top + 0.18, C["concrete_dk"], "tex_concrete")
        b.box(px, px + w / parts - 0.12, y - 0.03, y, z + lift - 0.05, z + lift + 0.05, glow(EMERALD, 0.7), "neon")
        for k in range(r.randint(2, 4)):  # bricks that are still on their way down
            s = r.uniform(0.1, 0.26)
            bx, bz = px + r.uniform(0, w / parts), z + lift - r.uniform(0.4, 3.0)
            b.box(bx, bx + s * 1.8, y + 0.4, y + 0.4 + s, bz, bz + s, tint, "tex_concrete")


def relief_van(b, x0, x1, z, y0=-0.55, y1=1.7, lit=True):
    """An Archon relief van, side on: white, clean, and kinder looking than it is."""
    cab = x1 - 1.35
    b.box(x0, cab, y0, y1, 0.42, z - 0.06, CLINIC, "tex_van_white")
    b.box(x0 - 0.03, x1 - 0.2, y0 - 0.04, y1 + 0.04, z - 0.08, z, GRATE, "tex_plat_grate")
    b.hull([(cab, y0, 0.42), (x1, y0, 0.42), (x1, y1, 0.42), (cab, y1, 0.42),
            (cab, y0, z - 0.08), (x1 - 0.5, y0, z - 0.08), (x1 - 0.5, y1, z - 0.08), (cab, y1, z - 0.08)], CLINIC, "tex_van_white")
    b.box(cab + 0.1, cab + 0.72, y0 - 0.03, y0, 1.3, 1.95, C["glass_dk"], "tex_metal")
    b.box(x0, x1, y0 - 0.02, y0, 0.86, 1.0, glow(CLINIC_BLUE, 0.7), "neon")
    b.box(x0, x1 - 0.05, y0 + 0.05, y1 - 0.05, 0.28, 0.42, C["steel_dk"], "tex_metal")
    for wx in (x0 + 0.95, x1 - 0.95):
        b.cyl((wx, y0 + 0.1, 0.36), 0.36, 0.26, "y", (0.14, 0.14, 0.16), 12, "tex_concrete")
        b.cyl((wx, y0 - 0.04, 0.36), 0.16, 0.04, "y", (0.5, 0.5, 0.55), 8, "tex_metal")
    b.box(x1 - 0.08, x1 + 0.02, y0 + 0.1, y0 + 0.45, 0.6, 0.78, glow(LAMP, 1.0 if lit else 0.2), "neon")
    # The cross on the side, and the hatch the soup comes out of (subdued to fit the rainy night).
    mx = (x0 + cab) / 2 - 0.9
    b.box(mx - 0.30, mx + 0.30, y0 - 0.03, y0, 1.48, 1.64, (0.44, 0.12, 0.12), "tex_van_white")
    b.box(mx - 0.08, mx + 0.08, y0 - 0.03, y0, 1.26, 1.86, (0.44, 0.12, 0.12), "tex_van_white")
    b.box(mx + 1.0, mx + 2.4, y0 - 0.03, y0, 1.2, 1.95, glow(LAMP, 0.24 if lit else 0.08), "neon")
    if lit:
        b.lamp((x0 + x1) / 2, y0 - 1.5, 1.6, CLINIC_BLUE, 6.0, 0.9)


def city_bus(b, x0, x1, z):
    """Number 41, side on, with its doors open and its inside lights still burning."""
    y0, y1, paint = -0.5, 1.9, (0.46, 0.52, 0.58)
    b.box(x0, x1, y0, y1, 0.35, 1.22, paint, "tex_bus_side")
    b.box(x0, x1, y0, y1, 2.2, z - 0.06, paint, "tex_bus_side")
    b.box(x0 - 0.03, x1 + 0.03, y0 - 0.04, y1 + 0.04, z - 0.08, z, GRATE, "tex_plat_grate")
    b.box(x0, x1, y0 - 0.02, y0, 0.98, 1.1, (0.62, 0.26, 0.24), "tex_bus_side")
    b.box(x0 + 0.1, x1 - 0.1, y0 + 1.4, y0 + 1.5, 1.22, 2.2, glow(LAMP, 0.42), "neon")
    n = 7
    for k in range(n + 1):
        px = x0 + k * (x1 - x0 - 0.12) / n
        b.box(px, px + 0.12, y0, y0 + 0.12, 1.22, 2.2, paint, "tex_bus_side")
        if k in (1, 2, 4, 5):  # seat backs against the light
            b.box(px + 0.4, px + 0.8, y0 + 0.5, y0 + 0.9, 1.22, 1.62, (0.24, 0.16, 0.2), "tex_metal")
    dx = x1 - 2.1
    b.box(dx, dx + 1.0, y0 - 0.03, y0, 0.4, 2.2, glow(LAMP, 0.6), "neon")
    for px in (dx - 0.1, dx + 1.0):
        b.box(px, px + 0.1, y0 - 0.12, y0, 0.4, 2.2, C["steel_dk"], "tex_metal")
    for wx in (x0 + 1.4, x1 - 2.9):
        b.cyl((wx, y0 + 0.08, 0.42), 0.42, 0.26, "y", (0.14, 0.14, 0.16), 12, "tex_concrete")
        b.cyl((wx, y0 - 0.06, 0.42), 0.2, 0.04, "y", (0.42, 0.42, 0.46), 8, "tex_metal")
    b.box(x1 - 0.9, x1 - 0.1, y0 - 0.03, y0, 2.24, 2.44, glow(SODIUM, 0.9), "neon")
    b.lamp(dx + 0.5, -1.4, 1.6, LAMP, 5.0, 1.3)
    b.lamp((x0 + x1) / 2 - 1.0, -1.6, 1.8, LAMP, 5.0, 0.9)


def street_house(b, x0, x1, h, i, y=FY, lit=0.12):
    """One house of the avenue. Most people have gone in; a few windows still answer."""
    tex, tint = (("tex_brick_wet", BRICK), ("tex_brick_posters", BRICK), ("tex_facade_slate", SLATE))[i % 3]
    cw.tenement(b, x0, x1, h, tint, tex, y=y, ground=3.2, lit=lit)


def shop_shutters(b, x0, x1, y=FY):
    n = max(1, int((x1 - x0) / 3.4))
    w = (x1 - x0) / n
    for i in range(n):
        sx = x0 + i * w
        b.box(sx + 0.3, sx + w - 0.3, y - 0.16, y - 0.05, 0.1, 2.5, (0.42, 0.44, 0.48), "tex_balcony_metal")
        b.box(sx + 0.2, sx + w - 0.2, y - 0.5, y, 2.6, 2.86, C["concrete_dk"], "tex_metal")


def phone_box(b, x, y=0.75):
    """The one lit phone. Painted 2D sprite card with its waiting cyan lamp."""
    place(b, "phone_box", x, 0.0, y, col=CARD)
    b.lamp(x, y - 1.0, 1.9, "9fefff", 6.5, 1.8)


def clock_tower(b, x, z_face, ground_z=0.0, y=0.3, r=1.0, dead=True):
    """A street clock. Painted 2D stand aligned under StoppedClock's live face."""
    # Place the painted stopped_clock card so its post rests on the ground/plinth.
    place(b, "stopped_clock", x, ground_z, y, col=CARD)
    b.lamp(x, y - 2.0, z_face, EMERALD if dead else LAMP, 6.0, 1.0)


def relay_mast(b, x, z, y=1.4):
    """This ward's relay. The Scar has got into it, so it burns emerald like everything here."""
    b.box(x - 0.6, x + 0.6, y - 0.6, y + 0.6, z, z + 0.5, C["steel_dk"], "tex_metal")
    b.taper(x, y, z + 0.5, z + 5.0, 0.22, 0.22, 0.08, 0.08, C["steel"], "tex_metal")
    for hz in (1.6, 2.8, 4.0):
        b.box(x - 0.5, x + 0.5, y - 0.04, y + 0.04, z + hz, z + hz + 0.06, C["steel_dk"], "tex_metal")
    b.cyl((x + 0.35, y - 0.1, z + 3.4), 0.55, 0.12, "y", C["concrete"], 12, "tex_concrete")
    b.gem((x, y, z + 5.35), 0.22, 0.32, hexcol(EMERALD))
    b.lamp(x, y - 1.0, z + 4.8, EMERALD, 9.0, 1.6)


def checkpoint_arch(b, x):
    """Where you come in: a white gate across the avenue, closed for its own good."""
    y = 1.6
    for dx in (-2.0, 2.0):
        b.box(x + dx - 0.3, x + dx + 0.3, y, y + 1.0, 0.0, 4.4, CLINIC, "tex_clinic_tile")
    b.box(x - 2.6, x + 2.6, y - 0.1, y + 1.1, 4.4, 5.3, CLINIC, "tex_clinic_tile")
    b.box(x - 2.6, x + 2.6, y - 0.14, y - 0.1, 4.5, 4.6, glow(CLINIC_BLUE), "neon")
    b.box(x - 1.7, x + 1.7, y + 0.5, y + 0.6, 0.0, 4.4, glow(CLINIC_BLUE, 0.14), "neon")
    b.lamp(x, -0.4, 3.4, CLINIC_BLUE, 7.0, 1.3)


def way_on(b, x, z, y, light, wide=1.6, high=2.9):
    """A gate to a ward that comes later."""
    b.box(x - wide / 2, x + wide / 2, y, y + 0.1, z, z + high, (0.03, 0.04, 0.05), "neon")
    for dx in (-wide / 2 - 0.2, wide / 2):
        b.box(x + dx, x + dx + 0.2, y - 0.2, y + 0.2, z, z + high + 0.2, STEEL, "tex_metal")
    b.box(x - wide / 2 - 0.2, x + wide / 2 + 0.2, y - 0.2, y + 0.2, z + high, z + high + 0.3, STEEL, "tex_metal")
    b.box(x - wide / 2, x + wide / 2, y - 0.26, y - 0.2, z + high + 0.1, z + high + 0.18, glow(light), "neon")
    b.lamp(x, y - 1.2, z + 2.2, light, 5.0, 1.1)


def temple_gate(b, x, z, y):
    """A torii, and stone lanterns: the lane to the Ash-Veil Temple."""
    post = (0.42, 0.18, 0.16)
    for dx in (-1.5, 1.5):
        b.cyl((x + dx, y, z + 1.55), 0.17, 3.1, "z", post, 10, "tex_timber")
    b.box(x - 1.9, x + 1.9, y - 0.12, y + 0.12, z + 2.4, z + 2.62, post, "tex_timber")
    b.hull([(x - 2.2, y - 0.2, z + 3.05), (x + 2.2, y - 0.2, z + 3.05), (x + 2.2, y + 0.2, z + 3.05), (x - 2.2, y + 0.2, z + 3.05),
            (x - 2.5, y - 0.26, z + 3.4), (x + 2.5, y - 0.26, z + 3.4), (x + 2.5, y + 0.26, z + 3.4), (x - 2.5, y + 0.26, z + 3.4)], post, "tex_timber")
    for dx in (-2.5, 2.4):
        place(b, "stone_lantern", x + dx, z, y - 0.4, col=CARD)
        b.lamp(x + dx, y - 1.4, z + 1.2, SODIUM, 3.5, 0.9)


# ---------------------------------------------------------------- the main set: what you stand on

def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        b.box(x0, x1, -0.55, 9.0, z0, z1, DUSK, "tex_quarantine_wall" if x0 < 0 else "tex_brick_wet")
    elif k == "street":
        ground(b, x0, x1, z0, z1, "road_wet", "brick_wet", FY + 0.2)
        b.box(x0, x1, 1.5, 1.7, z1, z1 + 0.14, BRIGHT, "tex_kerb")
        b.box(x0, x1, 1.7, FY + 0.2, z1, z1 + 0.12, FOOTING, "tex_light_paving")
    elif k in ("barricade", "barrier"):
        # Concrete hazard barrier with 32-bit painted texture and blinking beacon.
        b.box(x0, x1, -0.4, 0.5, z0, z1 - 0.06, CLINIC if k == "barrier" else BRIGHT, "tex_barrier_concrete")
        b.box(x0 - 0.04, x1 + 0.04, -0.46, 0.55, z1 - 0.06, z1, GRATE, "tex_plat_grate")
        b.cyl(((x0 + x1) / 2, 0.3, z1 + 0.12), 0.12, 0.24, "z", glow(CLINIC_BLUE if k == "barrier" else SODIUM, 1.0), 8, "neon")
        b.lamp((x0 + x1) / 2, -0.9, z1 + 0.5, CLINIC_BLUE if k == "barrier" else SODIUM, 3.6, 0.9)
    elif k == "crate":
        crates(b, x0, x1, z0, z1)
    elif k == "van_roof":
        relief_van(b, x0, x1, z1)
    elif k == "shelter":
        # Keep the walkable 3D roof slab for traversal; dress the shelter beneath with the painted 2D card.
        b.box(x0, x1, -0.5, 1.6, z1 - 0.16, z1 - 0.05, DUSK, "tex_metal")
        b.box(x0 - 0.04, x1 + 0.04, -0.54, 1.64, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        b.box(x0, x1, -0.56, -0.5, z1 - 0.15, z1 - 0.08, glow(LAMP), "neon")
        place(b, "bus_shelter", (x0 + x1) / 2, 0.0, 1.2, col=CARD)
        b.lamp((x0 + x1) / 2, -0.6, 2.6, LAMP, 5.0, 1.2)
    elif k == "scaffold":
        metro.thin(b, x0, x1, z1, 0.0, lamp=SODIUM)
        b.box(x0 + 0.2, x1 - 0.2, 0.9, 2.2, 0.0, 1.5, (0.34, 0.38, 0.42), "tex_balcony_metal")
    elif k == "balcony":
        cw.fire_escape(b, x0, x1, z1, None, y_wall=FY)
        b.lamp((x0 + x1) / 2, -1.6, z1 + 2.0, LAMP, 5.0, 0.4)
        if n % 2:
            place(b, "laundry", (x0 + x1) / 2, z1 + 1.4, 1.6, col=(0.6, 0.6, 0.66))
    elif k == "bus_roof":
        city_bus(b, x0, x1, z1)
    elif k == "plaza":
        ground(b, x0, x1, z0, z1, "light_paving", "concrete", 9.0, light=CLINIC_BLUE)
    elif k == "gantry":
        ledge(b, x0, x1, z1, CLINIC_BLUE if x0 < 200 else EMERALD, 1.4, 0.0)
    elif k in ("slab", "slab_high"):
        chunk(b, (x0 + x1) / 2, 0.4, z1, x1 - x0, 2.0, 1.7 if k == "slab" else 0.8, seed=n)
        b.lamp((x0 + x1) / 2, -1.2, z1 + 1.4, EMERALD, 5.0, 1.0)
        b.lamp((x0 + x1) / 2, -1.6, z1 - 1.6, EMERALD, 5.0, 1.0)
    elif k == "fractured":
        # The avenue in pieces. They still meet in one line for your feet, and nowhere else.
        r = random.Random(41)
        x, i = x0, 0
        while x < x1 - 0.1:
            w = min(r.uniform(3.2, 5.6), x1 - x)
            if x1 - x - w < 1.6:
                w = x1 - x
            b.box(x, x + w, -0.7, FY + 2.0, z1 - 0.12, z1, FOOTING, "tex_road_scar" if i % 2 else "tex_road_wet")
            b.box(x + 0.05, x + w - 0.05, -0.66, 3.0, z0, z1 - 0.12, SHADE, "tex_brick_wet" if i % 2 else "tex_concrete")
            b.box(x, x + w, -0.74, -0.66, z1 - 0.18, z1, BRIGHT, "tex_pale_stone")
            if x > x0:
                crack(b, x, z1 - 0.12, -0.78, 5.0, i)
                b.box(x - 0.05, x + 0.05, -0.68, FY + 2.0, z1, z1 + 0.012, glow(EMERALD, 0.7), "neon")
                b.lamp(x, -1.8, z1 - 1.2, EMERALD, 5.0, 1.3)
            x += w
            i += 1
    elif k == "rubble":
        b.box(x0, x1, -0.55, 1.0, z0, z1 - 0.06, BRICK, "tex_brick_wet")
        b.box(x0 - 0.04, x1 + 0.04, -0.6, 1.05, z1 - 0.06, z1, BRIGHT, "tex_concrete")
        crack(b, (x0 + x1) / 2, z1 - 0.08, -0.6, 1.0, n)
    elif k == "broken_floor":  # somebody's upstairs, with the wall gone
        b.box(x0, x1, -0.5, 2.4, z1 - 0.22, z1 - 0.05, WOOD, "tex_timber")
        b.box(x0 - 0.03, x1 + 0.03, -0.54, 2.4, z1 - 0.05, z1, BRIGHT, "tex_timber")
        b.box(x0, x1, -0.58, -0.54, z1 - 0.18, z1 - 0.1, glow(EMERALD), "neon")
        b.lamp((x0 + x1) / 2, -1.0, z1 + 1.3, EMERALD if n % 2 else LAMP, 4.6, 0.9)
    elif k == "stair":
        b.box(x0, x1, -0.7, 7.0, z0, z1, BRIGHT, "tex_pale_stone")
        b.box(x0, x1, -0.74, -0.7, z1 - 0.14, z1 - 0.06, glow(EMERALD), "neon")
    elif k == "square":
        ground(b, x0, x1, z0, z1, "light_paving", "concrete", 8.0, light=EMERALD)
    elif k == "relay_yard":
        ground(b, x0, x1, z0, z1, "concrete", "brick", 8.0)
    else:
        raise SystemExit(f"no look for a '{k}' block ({s['id']})")


# ---------------------------------------------------------------- the main set: what stands behind

def houses(b, x0, x1, seed, gaps=(), low=11.0, high=18.0):
    """A terrace from x0 to x1, with gaps = ((left, right), ...) left open."""
    r = random.Random(seed)
    x, i = x0, seed
    while x < x1 - 3.0:
        w = min(r.uniform(8.0, 12.0), x1 - x)
        for g0, g1 in gaps:
            if x < g1 and x + w > g0:
                w = g0 - x
        if w >= 3.0:
            street_house(b, x, x + w, r.uniform(low, high), i)
            if i % 2:
                shop_shutters(b, x + 0.6, x + w - 0.6)
        x += max(w, 0.0) + 0.3
        for g0, g1 in gaps:
            if g0 - 0.4 <= x < g1:
                x = g1
        i += 1


def dress_street(b, layout):
    checkpoint_arch(b, X(90))
    b.box(4.6, 5.0, FY - 0.6, FY + 3.0, 0.0, 6.5, DUSK, "tex_quarantine_wall")
    houses(b, 10.0, 95.0, 3, gaps=((29.0, 36.5),))
    # The one gap in the terrace: a view down the avenue to the light over the Scar.
    b.box(29.0, 36.5, FY, 34.0, -0.1, 0.0, TAR, "tex_road_wet")
    for y, c in ((8.0, (0.42, 0.20, 0.22)), (15.0, (0.22, 0.32, 0.42))):
        prologue.parked_car(b, 31.0, y, c)
    clock_tower(b, X(300), Z(-150))
    glow_card(b, "sign_ward3", 13.4, 4.4, FY - 0.5, LAMP, 5.0, 0.8)
    for x in (13.0, 27.4, 42.6, 59.0, 73.6, 86.2):
        lamp_post(b, x, 0.0, 1.5, "ffb060" if int(x) % 3 else MOON)
    for x in (16.4, 44.6, 64.8):
        place(b, "poster_board", x, 0.0, FY - 0.4, col=CARD)
    for x, z in ((21.4, 1.3), (56.4, 1.1), (81.6, 1.1)):
        place(b, "missing_posters", x, z, FY - 0.2, col=(0.42, 0.42, 0.46))
    phone_box(b, X(2504))
    for x in (47.0, 50.6):
        place(b, "bench", x, 0.12, 1.9, col=CARD)
    for d in layout["doors"]:
        if d["id"] == "tenement_door":
            door(b, X(d["x"]), FY - 0.24, 0.1, "door3d_tenement", LAMP)
            place(b, "laundry", X(d["x"]) - 0.6, 3.6, FY - 0.6, col=(0.6, 0.58, 0.62))
        elif d["id"] == "exchange_door":
            x = X(d["x"])
            b.box(x - 3.0, x + 3.0, FY - 0.5, FY - 0.1, 0.0, 4.4, SLATE, "tex_exchange_wall")
            door(b, x, FY - 0.56, 0.0, "door3d_ticket", LAMP)
            glow_card(b, "sign_exchange", x, 3.4, FY - 0.65, LAMP, 4.5, 0.8)
            for k in range(5):  # the lines still leave the building
                bar(b, x - 2.6 + k * 0.3, 4.3, x - 14.0 + k * 0.5, 8.6 + k * 0.2, FY - 0.6, 0.05, C["steel_dk"], "tex_metal")


def dress_intake(b, layout):
    y = 9.0
    # Weathered dark concrete/plaster facade so the clinic fits Ward-3's rain-soaked palette.
    b.box(95.0, 145.0, y, y + 1.2, 0.0, 9.0, (0.24, 0.26, 0.28), "tex_exchange_wall")
    b.box(95.0, 145.0, y - 0.1, y, 2.9, 3.02, glow(CLINIC_BLUE, 0.35), "neon")
    b.box(95.0, 145.0, y - 0.3, y + 1.4, 9.0, 9.3, DUSK, "tex_concrete")
    for i in range(6):
        x = 98.5 + i * 7.6
        b.box(x - 0.3, x + 0.3, y - 0.5, y, 0.0, 9.0, (0.28, 0.30, 0.32), "tex_concrete")
        b.lamp(x, y - 2.0, 4.0, CLINIC_BLUE, 9.0, 0.7)
        for z in (3.6, 6.4):  # wards with their lights left on
            for k in range(3):
                b.box(x + 1.5 + k * 1.8, x + 2.6 + k * 1.8, y - 0.04, y, z, z + 1.7, glow(CLINIC_BLUE, (0.28, 0.08, 0.18)[(i + k + int(z)) % 3]), "neon")
    # The vans, backed up in a row with their kitchens open, and the queue barriers between them.
    for v in (4040, 4420, 5000, 5290):
        relief_van(b, X(v) - 3.0, X(v) + 3.0, 2.6, 2.6, 5.0)
    for x in (97.0, 107.0, 120.0, 128.0):
        for k in range(4):
            b.box(x + k * 0.9, x + k * 0.9 + 0.06, 1.7, 1.76, 0.0, 1.0, STEEL, "tex_metal")
        b.box(x, x + 2.76, 1.7, 1.76, 0.94, 1.0, (0.4, 0.14, 0.16), "tex_metal")
    for x in (103.8, 117.2, 130.6):
        place(b, "blanket_table", x, 0.0, 2.2, col=CARD)
    for x in (96.2, 111.0, 123.6):
        place(b, "clinic_crates", x, 0.0, 2.8, col=CARD)
    glow_card(b, "sign_intake", 106.0, 5.0, y - 0.8, CLINIC_BLUE, 8.0, 0.9)
    glow_card(b, "sign_intake", 119.6, 5.0, y - 0.8, CLINIC_BLUE, 9.0, 0.9)
    for x in (99.4, 113.8, 126.0):
        place(b, "cradle_empty", x, 0.0, 5.8, col=CARD)
        lamp_post(b, x + 1.6, 0.0, 1.5, CLINIC_BLUE)
    school = next(d for d in layout["doors"] if d["id"] == "school_door")
    x = X(school["x"])
    b.box(x - 3.6, x + 2.4, 3.6, 8.9, 0.0, 6.4, (0.44, 0.38, 0.34), "tex_brick_wet")
    b.box(x - 3.8, x + 2.6, 3.4, 8.9, 6.4, 6.7, BRIGHT, "tex_pale_stone")
    door(b, x, 3.5, 0.0, "door_wood", LAMP)
    for k in (-2.6, 1.4):
        b.box(x + k - 0.5, x + k + 0.5, 3.52, 3.6, 3.6, 5.2, glow(LAMP, 0.4), "neon")
    walk = next(d for d in layout["doors"] if d["id"] == "walkway_door")
    x = X(walk["x"])
    street_house(b, x - 1.9, x + 3.4, 9.5, 1, y=3.6)
    door(b, x, 3.35, 0.0, "door3d_tenement", LAMP)


def scar_glow(b, x0, x1, z, y0, y1):
    """The light at the bottom of it: bands, brightest in the middle."""
    n = 7
    for i in range(n):
        t = i / (n - 1)
        k = 0.12 + 0.55 * math.sin(math.pi * t)
        b.box(x0 + (x1 - x0) * 0.04 * (i % 2), x1 - (x1 - x0) * 0.03 * ((i + 1) % 2), y0 + (y1 - y0) * i / n, y0 + (y1 - y0) * (i + 0.7) / n, z - 0.05, z, glow(EMERALD, k), "neon")


def dress_rim(b, layout):
    # The last of the intake square, cut off mid-tile, and the shed over the post's hatch.
    post = next(d for d in layout["doors"] if d["id"] == "post_door")
    x = X(post["x"])
    b.box(x - 2.2, x + 2.2, 2.6, 5.4, 0.0, 3.4, CLINIC, "tex_clinic_tile")
    b.box(x - 2.4, x + 2.4, 2.4, 5.4, 3.4, 3.6, DUSK, "tex_pale_stone")
    door(b, x, 2.4, 0.0, "door_service", EMERALD)
    edge(b, "hazard_edge", x - 2.4, x + 2.4, 3.4, 3.7, 2.36)
    for k in range(5):  # a fence somebody hoped would be enough
        fx = 147.4 + k * 2.4
        b.box(fx, fx + 0.08, 1.9, 1.98, 0.0, 1.5, STEEL, "tex_metal")
    b.box(147.4, 157.1, 1.92, 1.96, 1.4, 1.48, glow(EMERALD, 0.5), "neon")
    # The walls of the Scar, and the light in it.
    left, right = X(6300), X(7440)
    scar_glow(b, left - 1.0, right + 1.0, -9.5, 1.0, 26.0)
    for i in range(6):
        t = i / 5
        for side, edge_x in ((1, left), (-1, right)):
            b.box(edge_x - side * 2.0, edge_x + side * (0.4 + 2.2 * t), 3.0 + i * 3.4, 6.6 + i * 3.4, -11.0 + t * 2, -0.4 - 1.1 * t, SHADE, "tex_concrete" if i % 2 else "tex_brick")
    for i, (sx, sy) in enumerate(((160.5, 4.0), (167.0, 9.0), (173.6, 5.0), (180.6, 10.0))):
        b.lamp(sx, sy - 3.0, -4.5, EMERALD, 14.0, 3.0)
        b.lamp(sx, sy, 5.0 + (i % 2) * 3.0, EMERALD, 12.0, 1.6)
    # Everything that was over it when it opened.
    for i, (cx, cy, cz, w) in enumerate(((159.8, 7.0, 3.4, 4.2), (164.6, 13.0, 7.6, 6.0), (170.4, 8.4, -2.2, 3.6), (172.6, 15.0, 4.2, 5.4),
                                         (178.0, 7.2, 7.0, 3.8), (183.4, 11.0, 2.4, 5.0), (168.0, 20.0, 12.0, 8.0), (180.0, 22.0, 13.5, 7.0))):
        chunk(b, cx, cy, cz, w, w * 0.6, w * 0.45, seed=20 + i, top="road_scar" if i % 2 else "road_wet")
    for cx, cy, cz in ((162.4, 5.6, 4.8), (175.0, 6.4, 5.8), (181.2, 5.2, 1.2)):
        place(b, "scar_chunk", cx, cz, cy, col=CARD)
    lost_house(b, 163.0, 17.0, 8.6, 7.0, 7.0, 3)
    lost_house(b, 175.6, 14.0, 9.0, 6.0, 6.0, 5, "tex_facade_slate", SLATE)
    prologue.parked_car(b, 170.2, 11.0, (0.30, 0.38, 0.36))
    r = random.Random(12)
    for i in range(70):  # grit, cobbles, one umbrella's worth of small things
        s = r.uniform(0.08, 0.3)
        px, py, pz = r.uniform(left, right), r.uniform(2.6, 16.0), r.uniform(-6.0, 11.0)
        b.box(px, px + s * 1.6, py, py + s, pz, pz + s, (TAR, BRICK, SLATE)[i % 3], "tex_concrete")
    # The rift itself, far off: one long bright tear with rings turned to stone around it.
    cx, cy, cz = 171.0, 40.0, 16.0
    for w, k in ((2.6, 0.25), (1.4, 0.55), (0.5, 1.0)):
        c = glow(PALE_GREEN if k == 1.0 else EMERALD, k)
        b.hull([(cx - 0.1, cy, cz - 17.0), (cx + 0.1, cy, cz - 17.0), (cx + 0.1, cy + 0.2, cz - 17.0), (cx - 0.1, cy + 0.2, cz - 17.0),
                (cx - w, cy, cz), (cx + w, cy, cz), (cx + w, cy + 0.2, cz), (cx - w, cy + 0.2, cz)], c, "neon")
        b.hull([(cx - w, cy, cz), (cx + w, cy, cz), (cx + w, cy + 0.2, cz), (cx - w, cy + 0.2, cz),
                (cx - 0.1, cy, cz + 16.0), (cx + 0.1, cy, cz + 16.0), (cx + 0.1, cy + 0.2, cz + 16.0), (cx - 0.1, cy + 0.2, cz + 16.0)], c, "neon")
        cy -= 0.3
    for rad in (9.0, 12.5, 17.0):
        for a in range(36):
            if (a * 7 + int(rad)) % 5 == 0:
                continue
            t0, t1 = a * math.tau / 36, (a + 0.82) * math.tau / 36
            bar(b, cx + rad * math.cos(t0), cz + rad * 0.55 * math.sin(t0), cx + rad * math.cos(t1), cz + rad * 0.55 * math.sin(t1), 41.0 + rad * 0.2, 0.22, glow(EMERALD, 0.55), "neon")


def dress_crossing(b, layout):
    """Hikari Crossing's twin, in slices from different minutes."""
    r = random.Random(9)
    x, i = 187.0, 0
    while x < 234.0:
        w = r.uniform(4.5, 7.5)
        lift = (0.0, 1.3, -0.8, 2.2, 0.4)[i % 5]
        h = r.uniform(8.0, 14.0)
        tex, tint = (("tex_brick_wet", BRICK), ("tex_brick_posters", BRICK), ("tex_facade_slate", SLATE))[i % 3]
        y = FY + 1.4 + (i % 3) * 1.1
        b.box(x, x + w - 0.5, y, y + 5.0, lift, lift + h, tint, tex)
        b.box(x - 0.1, x + w - 0.4, y - 0.2, y + 5.0, lift + h, lift + h + 0.3, C["concrete"], "tex_concrete")
        cw.detailed_windows(b, x + 0.4, x + w - 0.9, lift + 3.4, lift + h, y, 0.2)
        b.box(x, x + w - 0.5, y - 0.04, y, lift, lift + 0.1, glow(EMERALD, 0.9), "neon")
        crack(b, x + w - 0.25, lift + h * 0.8, y + 0.2, h * 0.7, 60 + i)
        b.lamp(x + w / 2, y - 2.0, 2.6 + lift, EMERALD if i % 3 else LAMP, 7.0, 1.5)
        if lift > 1.0:
            chunk(b, x + w / 2 - 0.25, y + 2.4, lift, w - 0.5, 4.4, 1.0, seed=80 + i)
        x += w
        i += 1
    # The zebra crossing goes up a wall, because for one minute that was the ground.
    for k in range(6):
        b.box(204.0 + k * 0.9, 204.5 + k * 0.9, FY + 0.6, FY + 0.7, 0.0, 3.2, (0.30, 0.32, 0.34), "tex_road_wet")
    for x, z in ((192.0, 4.6), (199.6, 6.4), (214.0, 5.6), (222.0, 7.2), (229.4, 5.0)):
        chunk(b, x, 1.9, z, 2.4, 1.2, 0.9, seed=int(x))
    for x in (189.0, 207.4, 227.0):
        lamp_post(b, x, 0.0, 1.5, PALE_GREEN)
    for g, title in ((8050, "door_service"), (8480, "door_hazard_tall")):  # behind the two gates
        door(b, X(g), FY + 0.5, 0.0, title, EMERALD if title == "door_service" else SODIUM)
    place(b, "poster_board", 194.4, 0.0, FY + 0.8, col=CARD)
    place(b, "scar_pylon", 218.0, 0.0, FY + 0.4, col=CARD)
    place(b, "scar_chunk", 209.0, 5.4, FY + 0.6, col=CARD)


def dress_square(b, layout):
    z = Z(108)
    y = 8.0
    # The town hall: weathered brick & dark stone columns, matching Ward-3's rainy mood.
    b.box(234.0, 268.0, y, y + 6.0, z - 1.0, z + 13.0, (0.28, 0.28, 0.32), "tex_concrete")
    b.box(233.7, 268.3, y - 0.5, y + 6.0, z + 13.0, z + 13.6, (0.32, 0.34, 0.38), "tex_concrete")
    for i in range(9):
        x = 235.6 + i * 3.8
        b.box(x - 0.42, x + 0.42, y - 1.1, y - 0.3, z, z + 8.6, (0.30, 0.32, 0.35), "tex_concrete")
        b.box(x - 0.6, x + 0.6, y - 1.25, y - 0.15, z + 8.4, z + 8.9, (0.34, 0.36, 0.38), "tex_concrete")
        b.box(x - 0.6, x + 0.6, y - 1.25, y - 0.15, z, z + 0.4, (0.34, 0.36, 0.38), "tex_concrete")
        if i < 8 and i != 4:
            b.box(x + 1.1, x + 2.7, y - 0.05, y, z + 1.6, z + 4.4, glow(EMERALD, 0.16 + 0.08 * (i % 3)), "neon")
            b.box(x + 1.1, x + 2.7, y - 0.05, y, z + 5.4, z + 7.6, glow(PALE_GREEN, 0.12 + 0.06 * (i % 2)), "neon")
        if i % 2 == 0:
            b.lamp(x, y - 3.0, z + 3.4, EMERALD, 9.0, 1.4)
    b.box(234.0, 268.0, y - 1.3, y, z + 8.9, z + 9.8, (0.32, 0.34, 0.38), "tex_concrete")
    b.box(234.0, 268.0, y - 1.34, y - 1.3, z + 9.1, z + 9.2, glow(EMERALD, 0.35), "neon")
    clock_tower(b, X(10040), Z(-150), z, r=1.3)
    for x in (239.6, 262.4):  # benches, trees whose leaves have stopped halfway down
        place(b, "tree_lights", x, z, 6.0, col=(0.34, 0.5, 0.42))
        b.lamp(x, 4.0, z + 3.0, PALE_GREEN, 6.0, 1.0)
        place(b, "bench", x + 3.2, z, 2.6, col=CARD)
    # Stone basin of the square fountain (weathered concrete; frozen birds await 2D sprites).
    fx = 246.5
    b.cyl((fx, 5.0, z + 0.3), 2.3, 0.6, "z", (0.28, 0.30, 0.34), 20, "tex_concrete")
    b.cyl((fx, 5.0, z + 0.62), 2.0, 0.05, "z", glow(EMERALD, 0.22), 20, "neon")
    b.cyl((fx, 5.0, z + 1.2), 0.3, 1.8, "z", (0.28, 0.30, 0.34), 10, "tex_concrete")


def dress_yard(b, layout):
    relay = layout["relay"]
    relay_mast(b, X(relay["x"]), Z(relay["y"]))
    houses(b, 268.4, 279.0, 8, low=9.0, high=12.0)
    # The East Monorail comes in over the yard, and the temple lane goes out under it.
    for x in (270.0, 278.0, 286.0):
        b.box(x - 0.5, x + 0.5, 9.0, 10.2, 0.0, 8.6, C["concrete_dk"], "tex_concrete")
    b.box(262.0, 290.0, 8.8, 10.4, 8.6, 9.5, C["concrete"], "tex_concrete")
    b.box(262.0, 290.0, 8.76, 8.8, 8.8, 8.9, glow(CLINIC_BLUE), "neon")
    way_on(b, X(11330), Z(-156), 1.0, CLINIC_BLUE)
    glow_card(b, "sign_monorail", X(11330), Z(-156) + 3.2, 0.9, CLINIC_BLUE, 5.0, 0.9)
    place(b, "line_map", X(11210), Z(-156) + 1.0, 1.5, col=CARD)
    temple_gate(b, X(11330) - 0.4, 0.0, 2.6)
    glow_card(b, "sign_ashveil", X(11330) - 0.4, 3.6, 2.3, SODIUM, 4.5, 0.8)
    b.box(280.0, 285.0, 7.0, 7.4, 0.0, 6.0, (0.36, 0.3, 0.28), "tex_plaster_old")
    b.box(279.8, 285.0, 6.6, 7.8, 6.0, 6.3, SLATE, "tex_roof_tiles")
    lamp_post(b, 269.4, 0.0, 1.5, MOON)
    lamp_post(b, 275.6, 0.0, 1.5, SODIUM)


def far_city(far):
    # Nothing in this ward is violet or pink, not even a window on the horizon.
    C["n_violet"], C["n_pink"] = C["n_window_c"], C["n_orange"]
    gap = (150.0, 192.0)
    dark = ("tex_city_tenement", "tex_city_industrial")
    cw.skyline(far, -30, 320, 30.0, 46.0, 8.0, 20.0, (0.26, 0.27, 0.34), 5, gap=gap, uv_scale=0.4, tex_pool=dark)
    cw.skyline(far, -60, 350, 66.0, 96.0, 16.0, 38.0, (0.24, 0.26, 0.36), 6, gap=gap, uv_scale=0.24, tex_pool=dark)
    cw.skyline(far, -90, 380, 126.0, 170.0, 30.0, 70.0, (0.22, 0.25, 0.38), 7, uv_scale=0.15)


def build_main(layout):
    b, far = cw.Builder("ward3"), cw.Builder("far")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    for dress in (dress_street, dress_intake, dress_rim, dress_crossing, dress_square, dress_yard):
        dress(b, layout)
    far_city(far)
    return b, far


# ---------------------------------------------------------------- the side areas

def room_solid(b, s, look):
    """What you stand on indoors. look = floor picture, wall picture, tint, light, how deep."""
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    top, side, tint, light, back = look
    k = s["kind"]
    if k in ("wall", "ceiling"):
        b.box(x0, x1, -0.6, back + 0.4, z0, z1, tint, "tex_" + side)
        if k == "ceiling":
            b.box(x0, x1, -0.66, -0.6, z0, z0 + 0.16, STEEL, "tex_metal")
    elif k.endswith("_floor"):
        ground(b, x0, x1, z0, z1, top, "brick" if side == "brick" else "concrete", back, light=light)
    elif k == "playground_scar":
        ground(b, x0, x1, z0, z1, "road_scar", "brick_wet", 9.0, light=EMERALD)
    elif k == "scar_debris":
        # Floating Scar chunk you jump on to climb from the scarred playground to the school roof.
        chunk(b, (x0 + x1) / 2, 0.25, z1, x1 - x0, 1.8, 0.9, seed=int(x0))
        b.lamp((x0 + x1) / 2, -1.0, z1 + 0.9, EMERALD, 4.2, 0.7)
    elif k == "roof_slab":
        b.box(x0, x1, -0.6, back + 0.4, z0, z1 - 0.08, (0.36, 0.36, 0.40), "tex_concrete")
        b.box(x0 - 0.04, x1 + 0.04, -0.64, back + 0.4, z1 - 0.08, z1, GRATE, "tex_plat_grate")
        b.box(x0, x1, -0.66, -0.6, z0, z0 + 0.14, STEEL, "tex_metal")
    elif k == "crate":
        crates(b, x0, x1, z0, z1)
    elif k == "gallery":
        ledge(b, x0, x1, z1, light, 1.1)
        for x in (x0 + 0.2, x1 - 0.3):
            b.box(x, x + 0.1, 1.0, back, z1 - 0.18, z1 - 0.1, C["steel_dk"], "tex_metal")
        row(b, ("catwalk_1", "catwalk_2"), x0, x1, z1 - 0.95, 0.7, col=(0.5, 0.5, 0.56))
    elif k == "bookshelf":  # a run of low shelves with its top worn smooth
        b.box(x0, x1, 0.3, 1.3, 0.0, z1 - 0.06, WOOD, "tex_timber")
        b.box(x0 - 0.04, x1 + 0.04, -0.5, 1.36, z1 - 0.1, z1, BRIGHT, "tex_timber")
        r = random.Random(int(x0))
        z = 0.2
        while z < z1 - 0.6:
            x = x0 + 0.15
            while x < x1 - 0.25:
                w, h = r.uniform(0.06, 0.14), r.uniform(0.3, 0.48)
                if r.random() < 0.86:
                    b.box(x, x + w, 0.24, 0.32, z, z + h, r.choice(((0.5, 0.24, 0.22), (0.24, 0.38, 0.46), (0.5, 0.44, 0.26), (0.3, 0.42, 0.3), (0.5, 0.48, 0.44))), "tex_timber")
                x += w + 0.02
            b.box(x0, x1, 0.2, 0.34, z - 0.08, z, WOOD, "tex_timber")
            z += 0.64
    elif k in ("walkway", "balcony", "roof_walk"):
        cw.fire_escape(b, x0, x1, z1, None, y_wall=2.6)
        for i in range(max(1, int((x1 - x0) / 4.0))):
            b.lamp(x0 + 1.6 + i * 4.0, -1.4, z1 + 1.9, light, 5.0, 0.6)
    else:
        raise SystemExit(f"no look for a '{k}' block ({s['id']})")


def tube_lights(b, x0, x1, z, y=1.0, col=LAMP, step=4.6, energy=1.2):
    x, i = x0 + step / 2, 0
    while x < x1:
        dead = i % 5 == 3
        b.box(x - 0.8, x + 0.8, y, y + 0.16, z - 0.5, z - 0.42, glow(col, 0.12 if dead else 1.0), "neon")
        for hx in (x - 0.7, x + 0.66):
            b.box(hx, hx + 0.04, y + 0.05, y + 0.1, z - 0.42, z, C["steel_dk"], "tex_metal")
        if not dead:
            b.lamp(x, y - 1.0, z - 2.2, col, 7.5, energy)
            b.lamp(x, y + 0.6, min(z - 4.0, 2.6), col, 6.5, energy * 0.8)
        x += step
        i += 1


def build_tenements(layout):
    b, far = cw.Builder("tenements"), cw.Builder("far")
    look = ("road_wet", "brick_wet", BRICK, LAMP, 5.0)
    for s in layout["solids"]:
        room_solid(b, s, look)
    y = 2.6
    x, i = -1.0, 0
    for w, h in ((11.0, 15.0), (15.0, 13.0), (17.0, 17.0), (12.0, 12.0), (8.0, 15.0)):
        cw.tenement(b, x, x + w - 0.2, h, (BRICK, BRICK, SLATE)[i % 3], ("tex_brick_wet", "tex_brick_posters", "tex_facade_slate")[i % 3], y=y, ground=0.6, lit=0.34)
        x += w
        i += 1
    r = random.Random(19)
    for s in layout["solids"]:  # nineteen front doors, a pair of shoes at each
        if s["kind"] != "walkway":
            continue
        x, z = X(s["x"]) + 1.6, Z(s["y"])
        while x < X(s["x"] + s["w"]) - 1.0:
            place(b, "door3d_tenement", x, z, y - 0.2, col=(0.42, 0.4, 0.42))
            b.box(x + 1.0, x + 2.0, y - 0.1, y - 0.04, z + 1.0, z + 1.9, glow(LAMP, r.uniform(0.3, 0.7)), "neon")
            b.box(x - 0.5, x - 0.3, y - 0.8, y - 0.5, z, z + 0.09, r.choice(((0.5, 0.2, 0.2), (0.3, 0.3, 0.4), (0.5, 0.46, 0.4))), "tex_concrete")
            b.box(x - 0.24, x - 0.04, y - 0.8, y - 0.5, z, z + 0.09, (0.3, 0.28, 0.3), "tex_concrete")
            x += 3.4
    for x, z in ((18.0, 4.8), (33.6, 7.4), (36.4, 10.0), (50.0, 5.4), (8.6, 6.0)):
        place(b, "laundry", x, z, 1.5, col=(0.6, 0.58, 0.62))
    for x in (6.0, 27.0, 47.4):
        place(b, "planter", x, 0.0, 2.0, col=CARD)
    tank = layout["solids"][-1]
    cw.water_tank(b, X(tank["x"]) + 2.2, Z(tank["y"]), 3.4)
    for d in layout["doors"]:
        door(b, door_x(d, y - 0.24, 2400), y - 0.24, 0.0, "door3d_tenement", LAMP)
    for x in (10.0, 20.0, 31.0, 42.0, 52.0):
        lamp_post(b, x, 0.0, 1.8, SODIUM)
    cw.skyline(far, -30, 95, 30.0, 46.0, 14.0, 26.0, (0.26, 0.27, 0.34), 15, uv_scale=0.4, tex_pool=("tex_city_tenement", "tex_city_industrial"))
    cw.skyline(far, -60, 130, 66.0, 96.0, 26.0, 48.0, (0.24, 0.26, 0.36), 16, uv_scale=0.24)
    return b, far


def switchboard(b, x0, x1, z0, y, tiers, seed):
    """A wall of plugs and lamps using the painted switchboard_wall surface."""
    b.box(x0, x1, y, y + 0.5, z0, z0 + tiers * 0.34 + 0.4, (0.6, 0.56, 0.52), "tex_switchboard_wall")
    b.box(x0 - 0.05, x1 + 0.05, y - 0.5, y + 0.5, z0 + 0.0, z0 + 0.12, WOOD, "tex_timber")


def build_exchange(layout):
    b = cw.Builder("exchange")
    look = ("marble", "exchange_wall", (0.46, 0.46, 0.44), LAMP, 4.6)
    for s in layout["solids"]:
        room_solid(b, s, look)
    top = Z(-520)
    b.box(0.0, 57.5, 4.6, 5.0, 0.0, top, (0.5, 0.5, 0.48), "tex_exchange_wall")
    b.box(0.0, 57.5, 4.5, 4.6, 0.0, 1.1, WOOD, "tex_timber")
    x, i = 6.4, 0
    while x < 54.0:
        switchboard(b, x, x + 3.6, 0.9, 4.0, 6, i)
        if i % 2 == 0:
            place(b, "patch_rack", x + 1.8, 0.0, 3.85, col=CARD)
        b.box(x + 1.4, x + 2.1, 3.0, 3.5, 0.5, 0.62, (0.3, 0.16, 0.14), "tex_timber")  # the operator's stool
        b.box(x + 1.7, x + 1.8, 3.2, 3.3, 0.0, 0.5, C["steel_dk"], "tex_metal")
        if i % 2:
            b.lamp(x + 1.8, 2.6, 2.4, LAMP, 5.0, 1.0)
        x += 4.6
        i += 1
    for x0, x1, z in ((20.8, 37.6, Z(-156)), (28.0, 37.6, Z(-262))):  # selector racks behind the galleries
        x = x0
        while x < x1 - 1.5:
            place(b, "patch_rack", x + 1.3, z, 4.3, col=CARD)
            x += 2.7
    for k in range(9):  # every line in the ward comes in through the ceiling
        bar(b, 24.0 + k * 0.5, top, 20.0 + k * 1.8, 8.2 + (k % 3) * 0.4, 4.2, 0.07, (C["steel_dk"], (0.4, 0.2, 0.18))[k % 2], "tex_metal")
    place(b, "line_map", 45.0, 4.6, 4.5, col=CARD)
    place(b, "cabinets", 3.0 + 3.2, 0.0, 3.4, col=CARD)
    tube_lights(b, 1.0, 56.0, top, 1.6)
    door(b, door_x(layout["doors"][0], 4.4, 2300), 4.4, 0.0, "door3d_ticket", LAMP)
    return b, None


def window_3d(b, cx, z0, z1, y=4.52, col="ffe0a8", k=0.5):
    """A 3D framed school window with wooden sill and mullions."""
    w = 1.9
    b.box(cx - w / 2, cx + w / 2, y + 0.02, y + 0.08, z0, z1, glow(col, k), "neon")
    for dx in (-w / 2, 0.0, w / 2):
        b.box(cx + dx - 0.06, cx + dx + 0.06, y - 0.08, y + 0.06, z0, z1, WOOD, "tex_timber")
    for dz in (z0, (z0 + z1) / 2.0, z1):
        b.box(cx - w / 2 - 0.08, cx + w / 2 + 0.08, y - 0.1, y + 0.06, dz - 0.06, dz + 0.06, WOOD, "tex_timber")
    b.lamp(cx, 2.2, (z0 + z1) / 2.0, col, 6.0, 0.85)


def school_desk_3d(b, cx, y=2.5):
    """3D wooden pupil desk and chair with metal legs."""
    # Desk top + under-tray + 4 metal legs
    b.box(cx - 0.52, cx + 0.52, y - 0.36, y + 0.36, 0.72, 0.80, (0.50, 0.36, 0.24), "tex_timber")
    b.box(cx - 0.46, cx + 0.46, y - 0.30, y + 0.30, 0.56, 0.72, (0.36, 0.26, 0.18), "tex_timber")
    for dx in (-0.46, 0.46):
        for dy in (-0.30, 0.30):
            b.box(cx + dx - 0.03, cx + dx + 0.03, y + dy - 0.03, y + dy + 0.03, 0.0, 0.72, STEEL, "tex_metal")
    # Chair tucked slightly forward
    cy = y - 0.46
    b.box(cx - 0.26, cx + 0.26, cy - 0.22, cy + 0.22, 0.42, 0.48, (0.46, 0.32, 0.22), "tex_timber")
    b.box(cx - 0.26, cx + 0.26, cy - 0.24, cy - 0.18, 0.56, 0.84, (0.46, 0.32, 0.22), "tex_timber")
    for dx in (-0.22, 0.22):
        for dy in (-0.20, 0.20):
            b.box(cx + dx - 0.025, cx + dx + 0.025, cy + dy - 0.025, cy + dy + 0.025, 0.0, 0.42 if dy > 0 else 0.84, STEEL, "tex_metal")


def chalkboard_3d(b, cx, y=4.32):
    """3D framed classroom chalkboard on a wooden ledge."""
    b.box(cx - 1.9, cx + 1.9, y, y + 0.12, 1.25, 2.95, (0.14, 0.24, 0.19), "tex_exchange_wall")
    for dz in (1.18, 2.95):
        b.box(cx - 2.0, cx + 2.0, y - 0.08, y + 0.14, dz, dz + 0.10, WOOD, "tex_timber")
    for dx in (-2.0, 1.9):
        b.box(cx + dx, cx + dx + 0.10, y - 0.06, y + 0.14, 1.18, 3.05, WOOD, "tex_timber")
    b.box(cx - 1.95, cx + 1.95, y - 0.22, y - 0.04, 1.16, 1.24, WOOD, "tex_timber")
    b.box(cx + 0.4, cx + 0.65, y - 0.18, y - 0.08, 1.24, 1.31, (0.65, 0.66, 0.64), "tex_pale_stone")


def notice_board_3d(b, cx, z0=1.55, y=4.44):
    """3D framed cork/poster notice board flush on a wall."""
    b.box(cx - 1.15, cx + 1.15, y, y + 0.08, z0, z0 + 1.45, (0.52, 0.48, 0.44), "tex_brick_posters")
    for dz in (z0 - 0.07, z0 + 1.45):
        b.box(cx - 1.22, cx + 1.22, y - 0.05, y + 0.10, dz, dz + 0.07, WOOD, "tex_timber")
    for dx in (-1.22, 1.15):
        b.box(cx + dx, cx + dx + 0.07, y - 0.05, y + 0.10, z0 - 0.07, z0 + 1.52, WOOD, "tex_timber")


def filing_cabinet_3d(b, cx, y=4.0):
    """3D weathered steel 3-drawer filing cabinet."""
    b.box(cx - 0.42, cx + 0.42, y - 0.4, y + 0.4, 0.0, 1.55, (0.34, 0.38, 0.40), "tex_balcony_metal")
    for z in (0.32, 0.78, 1.24):
        b.box(cx - 0.34, cx + 0.34, y - 0.43, y - 0.40, z - 0.18, z + 0.18, (0.38, 0.42, 0.44), "tex_metal")
        b.box(cx - 0.12, cx + 0.12, y - 0.46, y - 0.43, z + 0.02, z + 0.08, STEEL, "tex_metal")


def head_desk_3d(b, cx, y=2.6):
    """3D executive timber desk and office chair for the Head Teacher's Office."""
    b.box(cx - 1.15, cx + 1.15, y - 0.55, y + 0.55, 0.80, 0.90, (0.44, 0.30, 0.20), "tex_timber")
    b.box(cx - 1.10, cx - 0.50, y - 0.48, y + 0.48, 0.0, 0.80, (0.36, 0.24, 0.16), "tex_timber")
    b.box(cx + 0.50, cx + 1.10, y - 0.48, y + 0.48, 0.0, 0.80, (0.36, 0.24, 0.16), "tex_timber")
    b.box(cx - 0.50, cx + 0.50, y + 0.28, y + 0.48, 0.0, 0.80, (0.32, 0.22, 0.14), "tex_timber")
    b.box(cx - 0.42, cx + 0.42, y - 0.28, y + 0.22, 0.90, 0.92, (0.18, 0.24, 0.22), "tex_concrete")
    # Tall office chair behind the desk
    b.box(cx - 0.32, cx + 0.32, y + 0.62, y + 1.10, 0.48, 0.56, (0.28, 0.20, 0.16), "tex_timber")
    b.box(cx - 0.30, cx + 0.30, y + 1.02, y + 1.12, 0.56, 1.32, (0.28, 0.20, 0.16), "tex_timber")
    b.box(cx - 0.06, cx + 0.06, y + 0.80, y + 0.92, 0.0, 0.48, STEEL, "tex_metal")


def bookshelf_3d(b, cx, y=4.15):
    """3D wooden bookcase with textured book rows."""
    b.box(cx - 1.05, cx + 1.05, y - 0.32, y + 0.32, 0.0, 2.25, (0.36, 0.25, 0.17), "tex_timber")
    for z in (0.45, 0.95, 1.45, 1.95):
        b.box(cx - 0.96, cx + 0.96, y - 0.34, y - 0.28, z - 0.06, z, WOOD, "tex_timber")
        b.box(cx - 0.90, cx + 0.85, y - 0.28, y + 0.18, z, z + 0.36, (0.42, 0.32, 0.26), "tex_brick_posters")


def standing_printer_3d(b, cx, y=3.3):
    """3D floor-standing school photocopier / printer with paper trays and scanner lid."""
    b.box(cx - 0.58, cx + 0.58, y - 0.48, y + 0.48, 0.08, 1.12, (0.56, 0.54, 0.50), "tex_van_white")
    b.box(cx - 0.52, cx + 0.52, y - 0.42, y + 0.42, 0.0, 0.08, C["steel_dk"], "tex_metal")
    # 3 paper drawer seams on the front
    for z in (0.32, 0.58, 0.84):
        b.box(cx - 0.48, cx + 0.48, y - 0.50, y - 0.48, z - 0.02, z + 0.02, C["steel_dk"], "tex_metal")
    # Dark scanner lid + control console + side output paper tray
    b.box(cx - 0.62, cx + 0.62, y - 0.50, y + 0.50, 1.12, 1.32, (0.24, 0.26, 0.28), "tex_metal")
    b.box(cx - 0.48, cx - 0.06, y - 0.56, y - 0.48, 1.12, 1.24, (0.32, 0.34, 0.36), "tex_metal")
    b.box(cx - 0.38, cx - 0.16, y - 0.58, y - 0.56, 1.16, 1.21, glow(EMERALD, 0.45), "neon")
    b.box(cx + 0.58, cx + 0.94, y - 0.26, y + 0.26, 0.82, 0.88, STEEL, "tex_metal")
    b.box(cx + 0.60, cx + 0.88, y - 0.20, y + 0.20, 0.88, 0.94, (0.68, 0.66, 0.62), "tex_pale_stone")


def lounge_table_3d(b, cx, y=2.6):
    """3D teachers' lounge break table with two chairs, mugs, and papers."""
    b.box(cx - 0.95, cx + 0.95, y - 0.52, y + 0.52, 0.74, 0.82, (0.52, 0.38, 0.26), "tex_timber")
    for dx in (-0.86, 0.86):
        for dy in (-0.44, 0.44):
            b.box(cx + dx - 0.035, cx + dx + 0.035, y + dy - 0.035, y + dy + 0.035, 0.0, 0.74, STEEL, "tex_metal")
    # Two chairs flanking left and right
    for sx in (-1.22, 1.22):
        b.box(cx + sx - 0.24, cx + sx + 0.24, y - 0.24, y + 0.24, 0.44, 0.50, (0.46, 0.32, 0.22), "tex_timber")
        bx0 = cx + sx - 0.26 if sx < 0 else cx + sx + 0.20
        b.box(bx0, bx0 + 0.06, y - 0.24, y + 0.24, 0.50, 0.92, (0.46, 0.32, 0.22), "tex_timber")
        for dx in (-0.20, 0.20):
            for dy in (-0.20, 0.20):
                b.box(cx + sx + dx - 0.025, cx + sx + dx + 0.025, y + dy - 0.025, y + dy + 0.025, 0.0, 0.44, STEEL, "tex_metal")
    # Two ceramic mugs and a stack of papers on the table
    for mx in (cx - 0.38, cx + 0.24):
        b.cyl((mx, y - 0.12, 0.89), 0.065, 0.13, "z", (0.64, 0.60, 0.54), 8, "tex_van_white")
    b.box(cx - 0.10, cx + 0.45, y + 0.06, y + 0.36, 0.82, 0.86, (0.68, 0.66, 0.62), "tex_pale_stone")


def lounge_sink_3d(b, cx, y=3.65):
    """3D staffroom sink cabinet with stainless basin, tap, kettle, and mugs."""
    b.box(cx - 0.88, cx + 0.88, y - 0.48, y + 0.48, 0.0, 0.86, (0.38, 0.42, 0.40), "tex_exchange_wall")
    b.box(cx - 0.92, cx + 0.92, y - 0.52, y + 0.50, 0.86, 0.94, (0.46, 0.48, 0.52), "tex_metal")
    b.box(cx - 0.92, cx + 0.92, y + 0.42, y + 0.50, 0.94, 1.14, (0.44, 0.46, 0.50), "tex_metal")
    # Recessed dark basin + tap neck
    b.box(cx - 0.64, cx + 0.12, y - 0.32, y + 0.28, 0.93, 0.96, (0.20, 0.22, 0.25), "tex_metal")
    b.box(cx - 0.28, cx - 0.22, y + 0.28, y + 0.36, 0.94, 1.32, STEEL, "tex_metal")
    b.box(cx - 0.28, cx - 0.22, y + 0.12, y + 0.34, 1.26, 1.32, STEEL, "tex_metal")
    # Kettle + two mugs beside the sink
    b.cyl((cx + 0.56, y + 0.10, 1.12), 0.13, 0.34, "z", (0.44, 0.46, 0.48), 10, "tex_balcony_metal")
    for mx in (cx + 0.24, cx + 0.40):
        b.cyl((mx, y - 0.20, 1.01), 0.06, 0.13, "z", (0.64, 0.60, 0.54), 8, "tex_van_white")


def build_school(layout):
    b, far = cw.Builder("school"), cw.Builder("far")
    look = ("school_floor", "school_wall", (0.5, 0.5, 0.46), LAMP, 4.6)
    roof_z = Z(-262)  # 6.55 m: indoor corridor ceiling and walkable rooftop
    for s in layout["solids"]:
        if s["id"] == "wall_left":
            # Keep coat-hook school wall indoors only; exterior wall above the roof is wet brick.
            x0, x1 = X(s["x"]), X(s["x"] + s["w"])
            z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
            b.box(x0, x1, -0.6, 5.0, z0, roof_z, (0.5, 0.5, 0.46), "tex_school_wall")
            b.box(x0, x1, -0.6, 5.0, roof_z, z1, BRICK, "tex_brick_wet")
        else:
            room_solid(b, s, look)

    # ---- Quiet School Corridor (x = 0..50 m, z = 0..roof_z, no enemies) ----
    b.box(0.0, 50.0, 4.6, 5.0, 0.0, roof_z, (0.52, 0.52, 0.48), "tex_school_wall")
    for d in layout["doors"]:
        if d["id"] == "gate_door":
            door(b, door_x(d, 4.4, 3000), 4.4, 0.0, "door_wood", LAMP)
        elif d["id"].startswith("door_"):
            dx = X(d["x"])
            door(b, dx, 4.4, 0.0, "door_wood", "ffd89a" if d["id"] == "door_head" else LAMP)
            b.box(dx - 3.4, dx - 3.1, 4.3, 4.65, 0.0, roof_z, (0.38, 0.30, 0.24), "tex_timber")
    for px in (6.5, 23.2, 44.8):
        notice_board_3d(b, px, 1.55, 4.46)
    for wx in (16.5, 30.5, 37.5):
        window_3d(b, wx, 3.3, 5.4, 4.52, "ffe0a8", 0.5)
    # Corridor exit doorway opening out onto the Scarred Playground (x = 49.4..50.2 m)
    b.box(49.5, 50.2, 2.8, 5.2, 0.0, roof_z + 0.2, BRICK, "tex_brick_wet")
    b.box(49.3, 50.4, 2.6, 5.2, 3.2, 3.6, C["concrete_dk"], "tex_concrete")
    tube_lights(b, 1.5, 48.5, roof_z - 0.1, 1.5, "ffe6bc", step=5.8, energy=0.95)

    # ---- Scarred Playground (x = 50..75 m, open to the Ward-3 sky & affected by Chrono's Scar) ----
    row(b, ("fence_chain",), 50.6, 74.6, 0.0, 5.4, col=(0.42, 0.48, 0.48))
    for bx in (59.5, 68.5):
        place(b, "bench", bx, 0.0, 3.8, col=CARD)
    # Subtle Chrono's Scar fissures and distant floating chunks in the playground
    for sx in (54.0, 61.5, 68.0):
        crack(b, sx, 0.0, -0.68, 2.6, int(sx))
        b.lamp(sx, -1.2, 1.4, EMERALD, 5.5, 0.8)
    for cx, cy, cz in ((57.5, 6.2, 4.4), (65.5, 6.8, 5.8), (71.0, 5.8, 3.6)):
        chunk(b, cx, cy, cz, 2.8, 1.6, 1.1, seed=int(cx * 3))
    for lx in (56.0, 63.5, 71.0):
        lamp_post(b, lx, 0.0, 2.2, EMERALD if int(lx) % 2 else MOON)

    # ---- School Roof (x = 0..50.5 m, z = roof_z, open sky & circuit breaker) ----
    b.box(0.0, 50.5, 4.5, 5.0, roof_z, roof_z + 0.95, BRICK, "tex_brick_wet")
    b.box(-0.1, 50.6, 4.4, 5.1, roof_z + 0.95, roof_z + 1.12, BRIGHT, "tex_concrete")
    row(b, ("catwalk_1", "catwalk_2"), 0.5, 49.8, roof_z - 0.95, 4.4, col=(0.52, 0.54, 0.58))
    # Circuit breaker / electrical housing at x = 14.0 m (560 px, behind Trunk2)
    bx = 14.0
    b.box(bx - 1.3, bx + 1.3, 2.4, 4.4, roof_z, roof_z + 2.5, (0.36, 0.40, 0.44), "tex_balcony_metal")
    b.box(bx - 1.4, bx + 1.4, 2.3, 4.5, roof_z + 2.5, roof_z + 2.68, C["steel_dk"], "tex_metal")
    place(b, "patch_rack", bx, roof_z, 2.32, col=CARD)
    b.lamp(bx, 1.0, roof_z + 1.8, EMERALD, 6.0, 1.2)
    cw.water_tank(b, 4.2, roof_z, 3.2)
    for vx in (24.0, 35.0, 44.5):
        b.box(vx - 0.7, vx + 0.7, 2.8, 4.2, roof_z, roof_z + 1.1, (0.36, 0.40, 0.44), "tex_balcony_metal")
        b.box(vx - 0.74, vx + 0.74, 2.76, 4.24, roof_z + 1.1, roof_z + 1.18, GRATE, "tex_plat_grate")
    for lx in (9.0, 21.0, 33.0, 45.0):
        lamp_post(b, lx, roof_z, 2.6, MOON if int(lx) % 2 else SODIUM)

    # ---- 5 Separate Interior Rooms (x = 90..196 m, each 16 m wide x 6.5 m tall) ----
    room_h = Z(-260)  # 6.5 m
    rooms = [
        ("3a", 90.0, "tex_school_wall", (0.52, 0.52, 0.48), LAMP),
        ("3b", 112.5, "tex_school_wall", (0.52, 0.52, 0.48), LAMP),
        ("head", 135.0, "tex_timber", (0.48, 0.36, 0.28), "ffd89a"),
        ("lounge", 157.5, "tex_exchange_wall", (0.48, 0.48, 0.44), "ffe2b0"),
        ("3c", 180.0, "tex_school_wall", (0.48, 0.50, 0.48), EMERALD),
    ]
    for rname, rx, wall_tex, tint, light_col in rooms:
        b.box(rx, rx + 16.0, 4.6, 5.0, 0.0, room_h, tint, wall_tex)
        if rname in ("head", "lounge"):
            b.box(rx, rx + 16.0, 4.48, 4.6, 0.0, 1.25, (0.36, 0.24, 0.18), "tex_timber")
        door(b, rx + 2.75, 4.4, 0.0, "door_wood", light_col)
        tube_lights(b, rx + 1.5, rx + 14.5, room_h - 0.1, 1.5, light_col, step=5.5, energy=0.95)
        if rname in ("3a", "3b", "3c"):
            chalkboard_3d(b, rx + 8.6, 4.35)
            for k in range(3):
                school_desk_3d(b, rx + 6.4 + k * 2.4, 2.5)
            win_col = EMERALD if rname == "3c" else "ffe0a8"
            window_3d(b, rx + 13.5, 2.2, 4.8, 4.52, win_col, 0.4 if rname == "3c" else 0.55)
        elif rname == "head":
            bookshelf_3d(b, rx + 5.8, 4.15)
            notice_board_3d(b, rx + 9.2, 1.7, 4.44)
            head_desk_3d(b, rx + 10.6, 2.55)
            filing_cabinet_3d(b, rx + 14.0, 4.0)
        elif rname == "lounge":
            standing_printer_3d(b, rx + 5.8, 3.35)
            lounge_table_3d(b, rx + 9.6, 2.55)
            lounge_sink_3d(b, rx + 13.6, 3.65)
            notice_board_3d(b, rx + 9.6, 1.9, 4.44)

    cw.skyline(far, -25, 105, 30.0, 46.0, 12.0, 26.0, (0.26, 0.27, 0.34), 19, uv_scale=0.4, tex_pool=("tex_city_tenement", "tex_city_industrial"))
    cw.skyline(far, -50, 130, 66.0, 96.0, 24.0, 46.0, (0.24, 0.26, 0.36), 20, uv_scale=0.24)
    return b, far


def build_post(layout):
    b = cw.Builder("post")
    look = ("clinic_floor", "clinic_tile", CLINIC, CLINIC_BLUE, 4.6)
    for s in layout["solids"]:
        room_solid(b, s, look)
    top = Z(-420)
    b.box(0.0, 35.0, 4.6, 5.0, 0.0, top, CLINIC, "tex_ward_panel")
    b.box(0.0, 35.0, 4.52, 4.6, 1.1, 1.2, glow(CLINIC_BLUE), "neon")
    # The window they have been told not to stand at, and the Scar on the other side of it.
    b.box(12.4, 29.6, 4.46, 4.56, 2.0, 6.6, glow(EMERALD, 0.16), "neon")
    for k in range(6):
        cx = 13.6 + k * 2.9
        b.gem((cx, 4.44, 3.2 + (k * 7 % 5) * 0.6), 0.14 + 0.06 * (k % 3), 0.4 + 0.3 * (k % 2), glow(PALE_GREEN if k % 2 else EMERALD, 0.7))
        b.box(cx - 1.42, cx - 1.28, 4.3, 4.46, 1.9, 6.7, STEEL, "tex_metal")
        b.lamp(cx, 2.6, 3.4, EMERALD, 7.0, 1.3)
    for z in (1.9, 6.6):
        b.box(12.2, 29.8, 4.28, 4.46, z, z + 0.16, STEEL, "tex_metal")
    for k in range(5):  # bunks and lockers: the shift that has not ended
        x = 4.6 + k * 1.0
        b.box(x, x + 0.9, 3.7, 4.5, 0.0, 2.3, (0.34, 0.4, 0.42), "tex_metal")
        b.box(x + 0.68, x + 0.74, 3.66, 3.7, 1.1, 1.3, glow((EMERALD, RED)[k == 3]), "neon")
    for x in (31.4, 33.2):
        place(b, "bed_roll", x, 0.0, 3.4, col=CARD)
    place(b, "clinic_crates", 10.6, 0.0, 3.4, col=CARD)
    place(b, "blanket_table", 29.0, 0.0, 3.4, col=CARD)
    b.box(6.0, 9.6, 4.5, 4.56, 2.7, 4.3, (0.52, 0.54, 0.52), "tex_clinic_tile")  # the rota
    for r in range(6):
        for c in range(9):
            b.box(6.15 + c * 0.38, 6.45 + c * 0.38, 4.47, 4.5, 2.85 + r * 0.22, 2.98 + r * 0.22, glow(EMERALD, 0.45), "neon")
    tube_lights(b, 0.6, 34.6, top, 1.6, CLINIC_BLUE)
    door(b, door_x(layout["doors"][0], 4.4, 1400), 4.4, 0.0, "door_service", EMERALD)
    return b, None


# ---------------------------------------------------------------- the kit, and saving

def debris(b):
    """One slab of the avenue, 3 m wide, centred on x=0 with its top at z=0 (DebrisPlatform stretches it to fit)."""
    chunk(b, 0.0, 0.3, 0.0, 3.0, 1.7, 1.1, seed=4)
    b.box(-1.3, -0.4, 0.4, 0.5, 0.0, 0.005, (0.45, 0.46, 0.44), "tex_road_wet")  # a scrap of lane marking


def save(name, near, far=None):
    mats = cw.make_materials()
    root = cw.bpy.data.objects.new("Ward3" + name.capitalize() + "Set", None)
    cw.bpy.context.scene.collection.objects.link(root)
    objs = near.to_objects(mats, root) + (far.to_objects(mats, root) if far else [])
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    cw.export_glb(os.path.join(OUT_DIR, ("ward3" if name == "main" else name) + "_set.glb"))
    os.makedirs(cw.BLEND_DIR, exist_ok=True)
    blend = "ward3_set" if name == "main" else f"ward3_{name}_set"
    cw.bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, blend + ".blend"), compress=True)
    print(f"{name}: {len(objs)} objects, {tris} triangles")


def build_kit():
    cw.clear_scene()
    b = cw.Builder("debris", chunked=False)
    debris(b)
    root = cw.bpy.data.objects.new("Debris", None)
    cw.bpy.context.scene.collection.objects.link(root)
    b.to_objects(cw.make_materials(), root)
    cw.export_glb(os.path.join(KIT_DIR, "debris.glb"))
    print("kit: debris")


SETS = {"main": build_main, "tenements": build_tenements, "exchange": build_exchange, "school": build_school, "post": build_post}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    for name in [a for a in argv if a in SETS] or ([] if "--kit" in argv else SETS):
        cw.clear_scene()
        save(name, *SETS[name](centre.load_layout("ward3" if name == "main" else "ward3_" + name)))
    if not argv or "--kit" in argv:
        build_kit()


if __name__ == "__main__":
    main()
