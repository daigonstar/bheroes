#!/usr/bin/env python3
"""Build the Ward-7 3D set from levels/ward7/layout.json.

Run it with Blender (or the bpy module), like the Cinder Ward build:

    blender --background --python tools/blender/build_ward7.py
    ... --kit hoist rail_lance          only those kit pieces

Writes assets/3d/ward7/ward7_set.glb, assets/3d/ward7/kit/*.glb and an editable
art_source/blender/ward7_set.blend. The drawing helpers (Builder, catwalks,
signs, skyline...) are shared with build_cinder_ward.py. Textures come from
assets/textures/ward7/ first, then Cinder Ward's.

Three rules this set keeps, learned on Cinder Ward:
  * a picture is never stretched: place(), row() and strip() keep its pixels
    the same size on screen at any depth, and cut it where it has to end;
  * every wall below a roofline gets its own lamps and lit windows, so the
    lower half of the screen is never a black block;
  * nothing stands in front of the play plane above a walkable edge.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
import ref_props_ward7 as made  # noqa: E402
from build_cinder_ward import C, TEXEL_M, WHITE, X, Z, depth_scale, hexcol, strip  # noqa: E402

ROOT = cw.ROOT
LAYOUT = os.path.join(ROOT, "levels", "ward7", "layout.json")
OUT_DIR = os.path.join(ROOT, "assets", "3d", "ward7")
KIT_DIR = os.path.join(OUT_DIR, "kit")

# Ward-7's own pieces join the shared tile-set sizes.
cw.piece_size("ac_1")
with open(os.path.join(ROOT, "assets", "textures", "ward7", "pieces.json")) as _f:
    cw._PIECES.update(json.load(_f))

# Tints for textured surfaces: about natural brightness, a little warm or cool.
WARM = (0.46, 0.42, 0.42)
COOL = (0.41, 0.42, 0.47)
BRIGHT = (0.54, 0.51, 0.53)
STEEL = (0.62, 0.58, 0.62)  # white cards drawn a step down, so lamps do not bleach them
DIM = (0.30, 0.28, 0.33)
GRATE = (0.50, 0.50, 0.55)  # deck tops: bright enough to read as footing, short of white
RED, AMBER, COLD = "ff5a48", "ffb070", "bfe6ff"
WALL_Y = -0.55  # front faces of building masses, just ahead of the hero's line


# ---------------------------------------------------------------- pictures at one scale

PARAPET = (0.5, 0.45, 0.5)  # behind the hero, so darker than the floor
# Loose things that must not stand in front of a door, and the doors of the set being built.
LOOSE = {"planter", "bench", "cargo", "crates", "trash_can", "cabinets"}
DOOR_ROOM = 2.2
DOORS = []


def keep_doors_clear(layout):
    """Call when a layout is read, so place() leaves its doorways empty."""
    DOORS[:] = [(X(d["x"]), Z(d["y"])) for key in ("doors", "exits") for d in layout.get(key, ()) if "x" in d and "y" in d]


def place(b, piece, cx, zb, y, mode="cut", col=WHITE, flip=False):
    """One picture, centred on cx with its bottom at zb, at the right size for depth y."""
    if piece in LOOSE and any(abs(cx - x) < DOOR_ROOM and abs(zb - z) < 1.0 for x, z in DOORS):
        return None  # nobody leaves a crate in a doorway
    return cw.card_at(b, piece, cx, zb, y, scale=depth_scale(y), mode=mode, col=col, flip=flip)


def tall(piece, y):
    """How many metres high place() draws a picture at depth y."""
    return cw.piece_size(piece)[1] * TEXEL_M * depth_scale(y)


def row(b, names, x0, x1, zb, y, col=WHITE):
    """Pictures side by side from x0 to x1, the last one cut off at x1."""
    cw.tiled_cards(b, names[0], x0, x1, zb, y, height=tall(names[0], y), col=col, names=names)


def edge(b, piece, x0, x1, z0, z1, y, col=WHITE):
    """The top of a picture as a band: hazard stripes, trusses, parapets."""
    strip(b, piece, x0, x1, z0, z1, y, scale=depth_scale(y), col=col)


def mast(b, x, z0, z1, y, col=STEEL):
    """A crane or lamp tower from z0 to z1, its top section cut off to fit."""
    w, h = cw.piece_size("lattice_tower")
    s = depth_scale(y)
    while z0 < z1 - 0.01:
        part = min(h, (z1 - z0) / (TEXEL_M * s))
        cw.card_at(b, "lattice_tower", x, z0, y, scale=s, col=col, src=(0.0, h - part, w, h))
        z0 += part * TEXEL_M * s


def girder(b, x0, x1, z, y, col=STEEL):
    """A long braced beam, cut off where it ends."""
    row(b, ("lattice_girder",), x0, x1, z, y, col=col)


def sign(b, piece, cx, zb, y, light_hex):
    cw.sign(b, piece, cx, zb, y, light_hex, depth_scale(y))


# ---------------------------------------------------------------- blocks

def door_x(d, y, width):
    """Where to draw a door at depth y so it stands behind the hero using it.
    Near the ends of an area (width game pixels) the camera stops, and things
    further back drift towards the middle of the screen."""
    cam = min(max(d["x"], 320.0), width - 320.0)
    return X(cam + (d["x"] - cam) * depth_scale(y))


def legs(b, x0, x1, z, base):
    for x in (x0 + 0.2, x1 - 0.35):
        b.box(x, x + 0.15, 0.2, 0.36, base, z - 0.2, C["steel_dk"], "tex_metal")


def catwalk(b, x0, x1, z, base=None, gap=None):
    """Steel deck with a bright walkable edge, hazard caps and a rail behind the hero."""
    b.box(x0, x1, -0.48, 1.0, z - 0.20, z - 0.06, (0.46, 0.48, 0.54), "tex_plat_beam")
    b.box(x0 - 0.03, x1 + 0.03, -0.52, 1.0, z - 0.06, z, GRATE, "tex_plat_grate")
    for cx in (x0 - 0.03, x1 - 0.27):
        edge(b, "hazard_edge", cx, cx + 0.3, z - 0.20, z, -0.53)
    edge(b, "plat_truss", x0, x1, z - 0.88, z - 0.20, -0.49, col=(0.7, 0.7, 0.75))
    # gap = (left, right) leaves the rail open there, in front of a window you can use.
    for r0, r1 in ([(x0, gap[0]), (gap[1], x1)] if gap else [(x0, x1)]):
        row(b, ("catwalk_1", "catwalk_2"), r0, r1, z - 0.95, 0.46, col=(0.6, 0.6, 0.66))
    if base is not None:
        legs(b, x0, x1, z, base)


def mass(b, x0, x1, z0, z1, tex, top, tint=WARM, lamps=RED, y_back=9.0, step=5.5):
    """A building seen from a neighbouring roof: textured front, a lit band
    under the coping, a walkable top."""
    b.box(x0, x1, WALL_Y, y_back, z0, z1 - 0.2, tint, tex)
    b.box(x0 - 0.12, x1 + 0.12, WALL_Y - 0.12, y_back, z1 - 0.22, z1, BRIGHT, top)
    b.box(x0 + 0.1, x1 - 0.1, WALL_Y - 0.06, WALL_Y, z1 - 0.34, z1 - 0.28, tuple(c * 0.8 for c in hexcol(lamps)), "neon")
    n = max(1, round((x1 - x0) / step))
    for i in range(n):
        cx = x0 + (i + 0.5) * (x1 - x0) / n
        b.box(cx - 0.25, cx + 0.25, WALL_Y - 0.3, WALL_Y, z1 - 0.72, z1 - 0.6, C["steel_dk"])
        b.box(cx - 0.2, cx + 0.2, WALL_Y - 0.28, WALL_Y - 0.06, z1 - 0.76, z1 - 0.72, hexcol(lamps if i % 2 else AMBER), "neon")
        b.lamp(cx, WALL_Y - 1.5, z1 - 1.7, lamps if i % 2 else AMBER, 6.5, 1.5)


def container(b, x0, x1, z0, z1, name, hung=True):
    b.box(x0, x1, -0.6, 1.8, z0, z1 - 0.06, BRIGHT, "tex_" + name)
    b.box(x0 - 0.04, x1 + 0.04, -0.66, 1.86, z1 - 0.08, z1, GRATE, "tex_plat_grate")
    for x in (x0, x1 - 0.18):
        b.box(x - 0.03, x + 0.21, -0.68, -0.58, z0, z1 - 0.06, BRIGHT, "tex_metal")
    edge(b, "hazard_edge", x0 + 0.2, x1 - 0.2, z0 + 0.02, z0 + 0.32, -0.63)
    if hung:
        for x in (x0 + 0.3, x1 - 0.38):
            b.box(x, x + 0.06, 1.0, 1.06, z1, z1 + 14.0, C["steel"])
    b.lamp((x0 + x1) / 2, -2.0, (z0 + z1) / 2 + 0.4, AMBER, 5.5, 1.3)


def solid(b, s):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k, sid = s["kind"], s["id"]
    if k == "wall":
        b.box(x0, x1, WALL_Y, 9.0, z0, z1, WARM, "tex_facade_brick")
        b.lamp((x1 if x0 < 0 else x0), -2.2, 2.4 if x0 < 0 else Z(-620) + 2.0, AMBER, 6.0, 1.2)
    elif k == "rooftop":
        slate = sid == "roof_b"
        mass(b, x0, x1, z0, z1, "tex_facade_slate" if slate else "tex_facade_brick", "tex_roof_tar",
             COOL if slate else WARM)
    elif k == "slaughter_roof":
        mass(b, x0, x1, z0, z1, "tex_wall_rust", "tex_roof_tar", BRIGHT, AMBER)
        x = x0 + 1.0
        while x < x1 - 4:
            b.box(x - 0.1, x + 3.3, WALL_Y - 0.1, WALL_Y, z1 - 3.2, z1 - 1.1, C["steel_dk"], "tex_metal")
            place(b, "sawtooth_glass", x + 1.6, z1 - 3.1, WALL_Y - 0.12, mode="glow", col=(0.7, 0.7, 0.7))
            x += 5.6
    elif k == "ac":
        b.box(x0, x1, -0.6, 1.6, z0, z1 - 0.08, BRIGHT, "tex_plat_beam")
        b.box(x0 - 0.05, x1 + 0.05, -0.65, 1.66, z1 - 0.08, z1, GRATE, "tex_plat_grate")
        made.fan_bank(b, x0, x1, z0, z1 - 0.08, -0.62, -0.5)
    elif k == "catwalk":
        base = {"catwalk_k": Z(200), "catwalk_s": Z(-40), "crown_walk": Z(-620), "catwalk_a": 0.0, "catwalk_c": 0.0}
        catwalk(b, x0, x1, z1, next((v for p, v in base.items() if sid.startswith(p)), None))
    elif k == "tower_tier":
        catwalk(b, x0, x1, z1)
        for x in (x0 + 0.3, x1 - 0.4):  # brackets back to the lattice
            b.box(x, x + 0.1, 0.9, 2.0, z1 - 0.2, z1 - 0.1, C["steel_dk"])
    elif k == "hut_roof":
        base = Z(-28)
        b.box(x0, x1, 1.1, 1.3, base, z1, BRIGHT, "tex_wall_rust")
        b.box(x0 - 0.15, x1 + 0.15, -0.6, 1.4, z0, z1, BRIGHT, "tex_plat_beam")
        b.box(x0 - 0.15, x1 + 0.15, -0.64, 1.4, z1 - 0.07, z1, GRATE, "tex_plat_grate")
        place(b, "cabinets", (x0 + x1) / 2, base, 1.0)
        b.lamp((x0 + x1) / 2, -0.4, base + 1.7, "ff8a3a", 4.5, 1.3)
    elif k in ("hut_back", "pen_back"):
        b.box(x0, x1, -0.55, 1.3 if k == "hut_back" else 3.0, z0, z1, BRIGHT, "tex_wall_rust")
    elif k == "container":
        container(b, x0, x1, z0, z1, "container_teal" if sid == "container2" else "container_red")
    elif k == "girder":
        b.box(x0, x1, -0.55, 0.9, z1 - 0.07, z1, GRATE, "tex_plat_grate")
        row(b, ("lattice_girder",), x0, x1, z1 - 0.02 - tall("lattice_girder", -0.5), -0.5, col=STEEL)
        b.box(x0, x1, 0.7, 0.9, z1 - 0.9, z1 - 0.07, C["steel_dk"], "tex_metal")
        for x in (x0 + 0.2, x1 - 0.26):
            b.box(x, x + 0.06, 0.4, 0.46, z1, z1 + 10.0, C["steel"])
        b.lamp((x0 + x1) / 2, -1.6, z1 + 0.9, RED, 5.5, 1.2)
    elif k == "step":
        b.box(x0, x1, WALL_Y, 4.0, z0, z1, BRIGHT, "tex_abattoir_tile")
        b.box(x0, x1, WALL_Y - 0.05, 4.0, z1 - 0.1, z1, BRIGHT, "tex_slab")
        edge(b, "hazard_edge", x0, x1, z1 - 0.45, z1 - 0.1, WALL_Y - 0.07)
        b.lamp((x0 + x1) / 2, -2.0, z1 - 1.0, COLD, 5.0, 1.0)
    elif k == "kill_floor":
        b.box(x0, x1, -0.7, 4.2, z1 - 0.12, z1, BRIGHT, "tex_abattoir_floor")
        b.box(x0, x1, -0.7, 4.2, z0, z1 - 0.12, BRIGHT, "tex_abattoir_tile")
        row(b, ("pipe_run",), x0, x1, z1 - 1.5, -0.76)
        x = x0 + 2.5
        while x < x1:
            b.lamp(x, -2.2, z1 - 1.4, "ff8a5a", 5.5, 1.2)
            x += 6.0
    elif k == "ceiling":
        b.box(x0, x1, -0.7, 4.4, z0, z1, BRIGHT, "tex_wall_rust")
        b.box(x0, x1, -0.76, -0.7, z0, z0 + 0.12, (0.6, 0.6, 0.66), "tex_plat_beam")
    elif k == "pen_floor":
        b.box(x0, x1, -0.6, 3.0, z0, z1 - 0.08, BRIGHT, "tex_wall_rust")
        b.box(x0, x1, -0.64, 3.0, z1 - 0.08, z1, GRATE, "tex_plat_grate")
        b.box(x0, x1, 2.9, 3.0, z1, Z(-60), COOL, "tex_abattoir_tile")
        place(b, "junction_spark", (x0 + x1) / 2 + 0.4, z1 + 0.2, 2.8, mode="glow")
        b.lamp((x0 + x1) / 2, -0.8, z1 + 1.2, "b49aff", 4.5, 1.3)
    elif k == "tower_wall":
        z = z0
        while z < z1 - 0.1:
            b.box(x0, x1, -0.5, -0.3, z, z + 4.0, BRIGHT, "tex_metal")
            z += 4.0
    elif k == "crown":
        mass(b, x0, x1, z0, z1, "tex_wall_rust", "tex_plate", BRIGHT, RED, y_back=12.0)
        edge(b, "hazard_edge", x0, x1, z1 - 1.35, z1 - 0.75, WALL_Y - 0.1)


# ---------------------------------------------------------------- dressing

def work_lamp(b, x, z, col):
    # Every lamp lights the hero, but only one in a while shows its post, or the roofs
    # turn into a fence of red lamps.
    seen = b.__dict__.setdefault("floodlights", [])
    if all(abs(x - a) > 20.0 or abs(z - c) > 3.0 for a, c in seen):
        seen.append((x, z))
        made.floodlight(b, x, 1.5, z, 3.0, light=None, col=(0.5, 0.46, 0.5))
    b.lamp(x, -0.6, z + 2.3, "ff9468" if col == AMBER else col, 6.5, 1.1)


def stairhead(b, x, z):
    """The little house on a roof where the stairs from the street come up."""
    y = 2.2
    b.box(x - 1.5, x + 1.5, y, y + 2.4, z, z + 3.1, BRIGHT, "tex_wall_rust")
    b.box(x - 1.7, x + 1.7, y - 0.25, y + 2.6, z + 3.1, z + 3.3, BRIGHT, "tex_slab")
    w, h = (v * TEXEL_M * depth_scale(y - 0.1) for v in cw.piece_size("door3d_ticket"))
    b.box(x - w / 2 - 0.14, x + w / 2 + 0.14, y - 0.08, y, z, z + h + 0.16, BRIGHT, "tex_concrete")
    place(b, "door3d_ticket", x, z, y - 0.1, col=(0.6, 0.55, 0.55))
    cw.doorstep(b, x, y - 0.1, z, w)
    b.box(x - 0.5, x + 0.5, y - 0.3, y - 0.1, z + h + 0.25, z + h + 0.33, hexcol(AMBER), "neon")
    b.lamp(x, y - 1.2, z + 2.2, AMBER, 5.0, 0.9)


def roof_piece(b, piece, x, z, y, col=STEEL):
    """Roof furniture: Ward-7's own models where Robb's sheets have one, else the painted piece."""
    if piece == "smoke_vent":
        made.chimney(b, x, y - 0.4, z, 1.7)
    elif piece == "cabinets":
        made.fan_unit(b, x, y - 0.6, z, 1.5)
    elif piece == "crates":
        made.chained_crate(b, x, y - 0.5, z, 1.15)
    elif piece == "trash_can":
        made.waste_skip(b, x, y - 0.6, z, 1.9)
    else:
        place(b, piece, x, z, y, col=col)


def dress_tenements(b, layout):
    # Doors down to the street (Tenement Row), one stairhead each.
    stairs = [X(d["x"]) for d in layout.get("doors", []) if d["style"] == "hatch"]
    for x in stairs:
        stairhead(b, x, Z(0))
    for x, y, sc in ((4.5, 4.4, 1), (20.0, 4.6, 1), (57.0, 4.4, 1)):
        z = Z(0)
        made.riveted_tank(b, x, z, y, 4.6)
        b.lamp(x, 1.0, z + 3.0, AMBER, 6.0, 1.0)
    # Parapets behind the play line, with a gap so the skyline reads.
    for x0, x1, z in ((0.3, 9.0, 0.0), (12.0, 22.8, 0.0), (25.6, 36.0, 0.7), (42.0, 47.0, 0.7), (51.4, 63.0, 0.0), (66.0, 74.6, 0.0)):
        for door in [d for d in stairs if x0 < d < x1]:  # leave the doorway open
            if door - 1.3 - x0 > 0.5:
                edge(b, "parapet_b", x0, door - 1.3, z - 0.05, z + 0.9, 1.4, col=PARAPET)
            x0 = door + 1.3
        edge(b, "parapet_b", x0, x1, z - 0.05, z + 0.9, 1.4, col=PARAPET)
    for piece, x, z, y in (("antenna_b", 2.0, 0.0, 3.5), ("dish_a", 11.2, 0.0, 2.6), ("antenna_c", 16.6, 0.0, 3.6),
                               ("tarp", 27.5, 0.7, 2.4), ("dish_b", 31.0, 0.7, 2.8), ("smoke_vent", 44.8, 0.7, 2.0),
                               ("antenna_a", 46.4, 0.7, 3.6), ("smoke_vent", 72.0, 0.0, 2.0),
                               ("dish_c", 68.0, 0.0, 2.8), ("antenna_d", 72.6, 0.0, 3.6)):
        roof_piece(b, piece, x, z, y)
    for x, z, model in ((22.4, 0.0, made.winch), (60.4, 0.0, made.waste_skip)):
        model(b, x, 0.7, z)
    for x, z in ((18.6, 0.0), (38.2, 0.7), (65.0, 0.0)):
        place(b, "laundry_poles", x, z, 1.9, col=(0.55, 0.51, 0.56))
    # Work lamps on poles: these light the hero, not just the walls.
    for x, z in ((3.0, 0.0), (10.2, 0.0), (21.0, 0.0), (28.6, 0.7), (45.0, 0.7), (54.6, 0.0), (62.2, 0.0), (71.0, 0.0)):
        work_lamp(b, x, z, AMBER)
    # Signs hung on the fronts, below the roofline.
    for piece, x, z, col in (("sign_red_circuit", 13.8, -5.6, RED), ("sign_arrow", 21.4, -2.6, RED),
                                 ("sign_red_circuit", 26.6, -5.0, RED), ("billboard_eye", 36.0, -4.4, "b45cff"),
                                 ("sign_red_circuit", 52.6, -5.6, RED), ("sign_arrow", 73.2, -2.4, RED)):
        sign(b, piece, x, z, cw_front(), col)
    # A tall block close behind, so the first screen has something overhead.
    cw.building(b, -4.0, 8.0, 12.0, C["brick"], y=10.0, base=-6.0, tex="tex_facade_brick", win_from=40.0, ac=False)
    cw.building(b, 27.0, 37.0, 9.0, C["plaster_pu"], y=12.0, base=-6.0, tex="tex_facade_slate", win_from=40.0, ac=False)
    cw.building(b, 55.0, 66.0, 11.0, C["brick"], y=11.0, base=-6.0, tex="tex_facade_brick", win_from=40.0, ac=False)
    for x, z in ((2.0, 8.0), (32.0, 6.0), (60.0, 7.5)):
        b.lamp(x, 7.0, z, RED, 10.0, 1.6)


def cw_front():
    return WALL_Y - 0.1


def ladder_down(b, x, z, drop=9.0):
    """A ladder over the edge, for a door that leads down to another district."""
    y = -0.72
    strip(b, "ladder_long", x - 0.5, x + 0.5, z - drop, z + 0.9, y, scale=depth_scale(y))
    b.lamp(x, -1.8, z + 1.2, AMBER, 4.5, 0.9)


def dress_cranes(b, layout):
    """A freight canyon: two crane masts, a jib over the route, the street far below."""
    for d in layout.get("doors", []):  # down to the yard (Freight Canyon)
        if d["style"] == "door" and X(d["x"]) < 130.0:
            ladder_down(b, X(d["x"]), Z(d["y"]))
    for x in (78.0, 104.0, 126.0):
        for y, dx, col in ((5.0, 0.0, STEEL), (7.0, 0.8, (0.36, 0.33, 0.38))):
            mast(b, x + dx, -12.0, 16.0, y, col)
        b.box(x - 1.6, x + 1.6, 4.4, 7.2, 16.0, 17.8, WARM, "tex_wall_rust")
        b.box(x - 1.2, x + 1.2, 4.34, 4.4, 16.5, 17.3, C["n_sodium"], "neon")
        b.lamp(x, 3.0, 6.0, AMBER, 9.0, 1.8)
    girder(b, 75.0, 131.0, 11.0, 4.8)
    # Blocks down in the canyon: their roofs stay under the route, their windows fill the drop.
    for i, (x0, x1, y, top) in enumerate(((75.6, 86.0, 7.0, -3.2), (87.5, 97.0, 9.0, -2.2), (98.5, 110.0, 6.5, -3.6),
                                          (111.0, 120.0, 9.5, -2.4), (121.0, 130.4, 7.0, -3.4))):
        tex = "tex_facade_brick" if i % 2 else "tex_facade_slate"
        b.box(x0, x1, y, y + 9.0, -18.0, top, BRIGHT, tex)
        b.box(x0 - 0.2, x1 + 0.2, y - 0.2, y + 9.0, top, top + 0.3, BRIGHT, "tex_slab")
        b.lamp((x0 + x1) / 2, y - 3.0, top - 1.5, (RED, AMBER, "b45cff")[i % 3], 10.0, 2.0)
        sign(b, ("sign_neon_red_cyan", "sign_kanji_orange", "sign_red_circuit", "sign_vent_pink", "sign_red_circuit")[i],
             x0 + 2.4, top - 5.0, y - 0.15, (RED, AMBER, RED, "ff5cb8", RED)[i])


def dress_slaughter_roof(b, layout):
    z = Z(-40)
    # Saw-tooth skylights: the glow of the cold store below.
    x = 131.6
    while x < 163.0:
        b.hull([(x, 3.0, z), (x + 3.4, 3.0, z), (x + 3.4, 7.0, z), (x, 7.0, z),
                (x, 3.0, z + 0.2), (x + 3.4, 3.0, z + 0.2), (x + 3.4, 7.0, z + 2.4), (x, 7.0, z + 2.4)], BRIGHT, "tex_wall_rust")
        b.box(x, x + 3.4, 2.92, 3.0, z, z + 1.5, C["steel_dk"], "tex_metal")
        place(b, "sawtooth_glass", x + 1.7, z + 0.05, 2.9, mode="glow", col=(0.8, 0.8, 0.8))
        x += 5.2
    for sx in (143.0, 157.5):  # smokestacks
        b.cyl((sx, 9.0, z + 6.0), 1.2, 13.0, "z", (0.40, 0.33, 0.34), 10, "tex_wall_rust")
        b.box(sx - 1.3, sx + 1.3, 7.7, 10.3, z + 9.0, z + 9.4, C["n_red"], "neon")
        b.lamp(sx, 6.0, z + 8.0, RED, 9.0, 1.6)
    for x in (145.4, 147.4):  # the ox stands on two posts
        b.box(x - 0.08, x + 0.08, 2.5, 2.66, z, z + 4.6, C["steel_dk"], "tex_metal")
    sign(b, "sign_ox", 146.4, z + 1.9, 2.4, AMBER)
    for i, wx in enumerate((133.4, 140.6, 148.0, 155.4, 162.6)):
        work_lamp(b, wx, z, AMBER if i % 2 == 0 else RED)
    for light in layout.get("search_lights", []):
        x, zl = X(light["x"]), Z(light["y"])
        mast(b, x, z, zl + 0.1, 1.6)
        b.box(x - 0.6, x + 0.6, -0.3, 1.8, zl + 0.1, zl + 0.3, BRIGHT, "tex_plat_beam")
        b.cyl((x, 0.0, zl + 0.05), 0.35, 0.5, "z", C["steel"], 8)
    made.chimney(b, 137.9, 1.3, z, 1.7)
    made.waste_skip(b, 151.6, 1.0, z)


def dress_killing_floor(b, layout):
    zf, zc, back = Z(200), Z(-60), 4.0
    b.box(166.0, 216.7, back, back + 0.4, zf - 1.0, zc, COOL, "tex_abattoir_tile")
    b.box(166.0, 216.7, back - 0.08, back, zf, zf + 0.5, DIM, "tex_slab")
    b.box(166.0, 216.7, back - 0.1, back, zf + 2.6, zf + 2.7, C["rust"], "tex_metal")
    x = 170.0
    i = 0
    while x < 215.0:  # strip lights: cold, with a few gone red
        red = i % 4 == 3
        place(b, "fluoro", x + 1.0, zc - 0.5, 0.8, mode="glow", col=(1.0, 0.4, 0.4) if red else (1, 1, 1))
        b.lamp(x + 1.0, -0.4, zc - 1.4, RED if red else COLD, 7.5, 1.6)
        b.lamp(x + 3.0, 1.6, zf + 1.6, COLD if red else "ffb48a", 5.5, 0.9)
        x += 5.5
        i += 1
    # The line: a rail with wrapped sides hanging behind the play plane.
    b.box(168.5, 215.5, 2.2, 2.35, zc - 0.7, zc - 0.55, C["steel"], "tex_metal")
    x = 172.6
    while x < 214.0:
        if not 193.0 < x < 197.5:
            if int(x * 3) % 4 == 0:
                made.rail_hook(b, x, zc - 0.45, 2.27, 2.6, (0.6, 0.56, 0.6))
                x += 1.55
                continue
            piece = "cold_slab"
            place(b, piece, x, zc - 0.6 - tall(piece, 2.1), 2.1, col=(0.42, 0.38, 0.42), flip=int(x) % 2 == 0)
        x += 1.55
    ways_down = [X(d["x"]) for d in layout.get("doors", []) if X(d["x"]) > 166.0]  # to the Cold Store
    for x in [175.0, 187.0, 201.0] + ways_down:
        made.freezer_door(b, x, back, zf, 2.9, col=(0.62, 0.65, 0.7))
        if x in ways_down:  # only a door you can use is lit and has a step
            b.lamp(x, 2.4, zf + 2.4, COLD, 4.0, 0.9)
            cw.doorstep(b, x, back - 0.12, zf, 1.7)
    # Pens where the Hollows stand.
    for x in (212.0, 215.2):
        place(b, "pen_bars", x, zf, 1.4, col=STEEL)
    b.lamp(214.0, -1.0, zf + 2.2, COLD, 5.0, 1.2)
    # The drain pit between the two floors.
    b.box(189.0, 196.0, back - 0.2, back, Z(420), zf, WARM, "tex_wall_rust")
    b.box(189.0, 196.0, -0.4, back, Z(330), Z(322), (0.22, 0.05, 0.05), "neon")
    b.lamp(192.5, 0.0, Z(280), RED, 6.0, 1.8)


def dress_tower(b):
    x0, x1 = 217.0, 227.5
    b.box(x0, x1, 5.0, 5.4, Z(200), Z(-60), COOL, "tex_wall_rust")
    for i in range(3):
        mast(b, x0 + 1.8 + i * 3.6, Z(200), Z(-620), 2.1)
    for i in range(2):  # and a second row further back
        mast(b, x0 + 2.4 + i * 5.9, Z(200), Z(-620), 4.9, (0.34, 0.29, 0.33))
    for i, z in enumerate((Z(150), Z(50), Z(-60), Z(-170), Z(-280), Z(-390), Z(-500), Z(-600))):
        b.lamp(222.2, -0.6, z, (AMBER, RED)[i % 2], 6.5, 1.4)
        b.box(217.2, 217.3, 1.9, 2.0, z - 0.5, z + 0.5, hexcol((AMBER, RED)[i % 2]), "neon")
    sign(b, "sign_red_circuit", 226.3, Z(-250), 1.95, RED)
    sign(b, "sign_arrow", 224.6, Z(60), 1.95, RED)
    sign(b, "relay_screen", 219.2, Z(200), 1.95, "3ff0ff")


def dress_crown(b, layout):
    z = Z(-620)
    relay = layout.get("relay", {"x": 10660})
    for x, y in ((236.0, 6.0), (249.0, 8.0), (262.0, 6.5)):
        place(b, "big_dish", x, z, y, col=(0.5, 0.48, 0.52))
        b.lamp(x, y - 2.5, z + 3.0, RED, 8.0, 1.6)
    for x in (229.5, 243.0, 256.0):
        mast(b, x, z, z + 11.0, 5.0)
        place(b, "beacons_red", x, z + 11.0, 4.9, mode="glow")
    row(b, ("fence_barbed",), 228.4, 271.0, z, 2.4, col=(0.8, 0.75, 0.8))
    for i, x in enumerate((230.5, 236.0, 241.5, 247.0, 252.5, 258.0, 263.5, 269.0)):
        work_lamp(b, x, z, AMBER if i % 2 else RED)
    cw.relay_mast(b, X(relay["x"]), z)
    place(b, "relay_screen", X(relay["x"]) - 2.1, z, 1.3, mode="glow")
    for dx, piece, col in ((2.2, "coil_red", RED),):
        place(b, piece, X(relay["x"]) + dx, z, 1.4, mode="glow")
        b.lamp(X(relay["x"]) + dx, 0.4, z + 1.0, col, 5.5, 1.1)


def lasers3d(b, layout):
    for g in layout.get("lasers", []):
        x0, x1 = X(g["x"]), X(g["x"] + g["w"])
        z0, z1 = Z(g["y"]), Z(g["y"] - g["h"])
        for z, s in ((z0, 1), (z1, -1)):
            b.box(x0 - 0.1, x1 + 0.1, -0.5, 0.6, z, z + 0.08 * s, BRIGHT, "tex_plat_beam")
        b.lamp((x0 + x1) / 2, -0.7, (z0 + z1) / 2, RED, 4.0, 0.9)


def build_set(layout):
    b = cw.Builder("ward7")
    for s in layout["solids"]:
        solid(b, s)
    cw.build_gates3d(b, layout.get("gates", []))
    lasers3d(b, layout)
    dress_tenements(b, layout)
    dress_cranes(b, layout)
    dress_slaughter_roof(b, layout)
    dress_killing_floor(b, layout)
    dress_tower(b)
    dress_crown(b, layout)
    far = cw.Builder("skyline", chunked=False)
    red_haze, violet = (0.40, 0.27, 0.34), (0.30, 0.23, 0.36)
    cw.skyline(far, -40.0, 320.0, 26.0, 40.0, 0.0, 11.0, red_haze, 21, uv_scale=0.36,
               tex_pool=("tex_city_tenement", "tex_city_industrial"), signs=True)
    cw.skyline(far, -60.0, 350.0, 58.0, 86.0, 6.0, 27.0, violet, 13, gap=(120.0, 178.0), uv_scale=0.24, signs=True)
    cw.skyline(far, -90.0, 390.0, 118.0, 160.0, 14.0, 52.0, violet, 17, gap=(118.0, 186.0), uv_scale=0.16,
               tex_pool=("tex_city_megatower", "tex_city_industrial"))
    cw.archon_spire(far, 152.0, 120.0, base=-10.0, height=150.0, w0=7.0)
    return b, far


# ---------------------------------------------------------------- kit: things that move

def hoist(b):
    """A crane pallet, 3 m wide, its deck at z 0, hung on two cables."""
    b.box(-1.5, 1.5, -0.6, 0.9, -0.24, -0.06, BRIGHT, "tex_plat_beam")
    b.box(-1.53, 1.53, -0.64, 0.94, -0.06, 0.0, GRATE, "tex_plat_grate")
    for x in (-1.5, 1.18):
        edge(b, "hazard_edge", x, x + 0.32, -0.24, 0.0, -0.66)
    b.box(-1.0, 1.0, -0.66, -0.62, -0.2, -0.14, hexcol(AMBER), "neon")
    for x in (-1.35, 1.29):
        b.box(x, x + 0.06, 0.6, 0.66, 0.0, 14.0, C["steel"])
    b.lamp(0.0, -0.9, -0.7, AMBER, 4.0, 1.1)


def meat_rail(b):
    """A carcass tray on the overhead rail."""
    b.box(-1.5, 1.5, -0.6, 0.8, -0.2, -0.06, BRIGHT, "tex_plat_beam")
    b.box(-1.53, 1.53, -0.64, 0.84, -0.06, 0.0, GRATE, "tex_plat_grate")
    b.box(-1.2, 1.2, -0.66, -0.62, -0.18, -0.12, hexcol(COLD), "neon")
    for x in (-1.3, 1.24):
        b.box(x, x + 0.06, 0.55, 0.61, 0.0, 6.0, C["steel"])
    b.lamp(0.0, -0.9, -0.5, COLD, 3.5, 1.0)


def rail_lance(b):
    """The captain's rail-lance: muzzle at the origin, barrel pointing left,
    on a mast that reaches 3.75 m down to the roof."""
    b.box(-0.2, 2.2, 0.2, 0.44, 0.08, 0.2, BRIGHT, "tex_metal")
    b.box(-0.2, 2.2, 0.2, 0.44, -0.2, -0.08, BRIGHT, "tex_metal")
    b.box(-0.1, 2.0, 0.28, 0.36, -0.06, 0.06, hexcol(RED), "neon")
    b.box(1.5, 2.7, 0.0, 0.9, -0.4, 0.4, WARM, "tex_wall_rust")
    b.box(1.7, 2.5, -0.04, 0.0, -0.1, 0.1, hexcol(AMBER), "neon")
    b.box(1.95, 2.2, 0.3, 0.55, -3.75, -0.4, C["steel_dk"], "tex_metal")
    b.box(1.6, 2.55, 0.0, 0.9, -3.75, -3.5, C["steel_dk"], "tex_metal")
    b.lamp(0.4, -0.8, 0.0, RED, 4.0, 1.2)


KIT = {"hoist": hoist, "meat_rail": meat_rail, "rail_lance": rail_lance}


def build_kit(names):
    for name in names:
        cw.clear_scene()
        b = cw.Builder(name, chunked=False)
        KIT[name](b)
        b.to_objects(cw.make_materials())
        cw.export_glb(os.path.join(KIT_DIR, f"{name}.glb"))
    print("kit:", ", ".join(names))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if argv and argv[0] == "--kit":
        build_kit(argv[1:] or list(KIT))
        return
    with open(LAYOUT) as f:
        layout = json.load(f)
    cw.clear_scene()
    mats = cw.make_materials()
    root = cw.bpy.data.objects.new("Ward7Set", None)
    cw.bpy.context.scene.collection.objects.link(root)
    near, far = build_set(layout)
    objs = near.to_objects(mats, root) + far.to_objects(mats, root)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    cw.export_glb(os.path.join(OUT_DIR, "ward7_set.glb"))
    os.makedirs(cw.BLEND_DIR, exist_ok=True)
    cw.bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, "ward7_set.blend"), compress=True)
    print(f"set: {len(objs)} objects, {tris} triangles")
    build_kit(list(KIT))


if __name__ == "__main__":
    main()
