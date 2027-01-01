#!/usr/bin/env python3
"""Build the City Centre 3D set from levels/city_centre/layout.json.

    blender --background --python tools/blender/build_city_centre.py
    ... --kit gondola lift              only those kit pieces

Writes assets/3d/centre/city_centre_set.glb, assets/3d/centre/kit/*.glb and an
editable art_source/blender/city_centre_set.blend. The drawing helpers are
shared with build_cinder_ward.py and build_ward7.py; the ward's own pictures
are in assets/textures/centre/ (tools/make_centre_textures.py makes the
stand-ins). The rules at the top of build_ward7.py hold here too.

The five side areas have their own scripts (build_centre_*.py) and use the
parts in this one, so the ward looks like one place.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
from build_cinder_ward import C, X, Z, depth_scale, hexcol  # noqa: E402
from build_ward7 import GRATE, ROOT, WALL_Y, door_x, edge, keep_doors_clear, place, row, sign, tall  # noqa: E402

OUT_DIR = os.path.join(ROOT, "assets", "3d", "centre")
KIT_DIR = os.path.join(OUT_DIR, "kit")
with open(os.path.join(ROOT, "assets", "textures", "centre", "pieces.json")) as _f:
    cw._PIECES.update(json.load(_f))

# Tints for textured surfaces. This ward is the clean, bright one: they sit a
# step above the other wards', still short of the point where lamps bleach them.
PALE = (0.50, 0.50, 0.57)
CLEAN = (0.60, 0.62, 0.68)
CLINIC = (0.40, 0.42, 0.47)  # white tile under strong lamps: any brighter and it burns out
FOOTING = (0.30, 0.30, 0.35)  # floor tops: the lamps sit close to them
DUSK = (0.36, 0.35, 0.47)
SHADE = (0.24, 0.23, 0.33)
BLUE_DOOR, GOLD_DOOR = (0.33, 0.38, 0.50), (0.52, 0.43, 0.32)  # parcel lockers
CARD = (0.44, 0.44, 0.50)  # lit pictures, so lamps don't bleach them
WHITE, WARM, PINK, CYAN, VIOLET, BLUE, GOLD = "eef4ff", "ffcf94", "ff6fb8", "5fe0ff", "a86bff", "7f9cff", "ffc65a"


# ---------------------------------------------------------------- parts every area uses

def floor(b, x0, x1, z0, z1, top, side, back=5.0, glow=CYAN):
    """A floor seen from the front: a thin top, a face below, a line of light under the lip."""
    b.box(x0, x1, -0.7, back, z1 - 0.12, z1, FOOTING, "tex_" + top)
    b.box(x0, x1, -0.66, back, z0, z1 - 0.12, SHADE, "tex_" + side)
    b.box(x0, x1, -0.72, -0.66, z1 - 0.3, z1 - 0.24, tuple(c * 0.8 for c in hexcol(glow)), "neon")
    x = x0 + 2.5
    while x < x1:
        b.lamp(x, -2.2, z1 - 1.3, glow, 5.0, 0.7)
        x += 6.0


def slab(b, x0, x1, z0, z1, top, under="metal", back=5.0, glow=CYAN):
    """An upper floor: solid, lit along its edge."""
    b.box(x0, x1, -0.66, back, z1 - 0.1, z1, FOOTING, "tex_" + top)
    b.box(x0, x1, -0.62, back, z0, z1 - 0.1, DUSK, "tex_" + under)
    b.box(x0, x1, -0.68, -0.62, z0 + 0.06, z0 + 0.14, tuple(c * 0.9 for c in hexcol(glow)), "neon")


def ledge(b, x0, x1, z, glow=CYAN, back=0.9, legs=None):
    """A platform to stand on: pale deck, a lit front edge, a glass rail behind."""
    b.box(x0, x1, -0.5, back, z - 0.2, z - 0.06, DUSK, "tex_pale_stone")
    b.box(x0 - 0.03, x1 + 0.03, -0.54, back, z - 0.06, z, GRATE, "tex_plat_grate")
    b.box(x0, x1, -0.56, -0.5, z - 0.19, z - 0.11, hexcol(glow), "neon")
    if legs is not None:
        for x in (x0 + 0.15, x1 - 0.27):
            b.box(x, x + 0.12, back - 0.2, back - 0.08, legs, z - 0.2, C["steel_dk"], "tex_pale_stone")
    b.lamp((x0 + x1) / 2, -0.9, z + 1.2, glow, 4.0, 0.5)


def awning(b, x0, x1, z, i, y_wall=2.5):
    """A shop awning you can walk along: striped cloth on a steel frame."""
    a, c = (((0.62, 0.16, 0.28), (0.72, 0.68, 0.66)), ((0.14, 0.38, 0.56), (0.70, 0.72, 0.76)), ((0.60, 0.42, 0.14), (0.72, 0.68, 0.60)))[i % 3]
    n = max(4, round((x1 - x0) / 0.5))
    w = (x1 - x0) / n
    b.box(x0, x1, -0.5, y_wall, z - 0.1, z - 0.04, DUSK, "tex_pale_stone")
    for k in range(n):
        tone = a if k % 2 == 0 else c
        b.box(x0 + k * w, x0 + (k + 1) * w, -0.52, y_wall, z - 0.04, z, tone)
        b.hull([(x0 + k * w, -0.62, z - 0.42), (x0 + (k + 1) * w, -0.62, z - 0.42), (x0 + (k + 1) * w, -0.5, z - 0.42), (x0 + k * w, -0.5, z - 0.42),
                (x0 + k * w, -0.56, z), (x0 + (k + 1) * w, -0.56, z), (x0 + (k + 1) * w, -0.5, z), (x0 + k * w, -0.5, z)], tone)
    b.box(x0, x1, -0.6, -0.54, z - 0.03, z + 0.01, (0.85, 0.82, 0.8), "neon")
    b.lamp((x0 + x1) / 2, -0.6, z - 0.9, WARM, 4.5, 0.8)


def lockers(b, x0, x1, z):
    """A bank of parcel lockers, chest high: the step up to the awnings."""
    b.box(x0, x1, -0.42, 0.7, 0.0, z - 0.06, PALE, "tex_pale_stone")
    b.box(x0 - 0.04, x1 + 0.04, -0.5, 0.74, z - 0.06, z, GRATE, "tex_plat_grate")
    n = max(3, round((x1 - x0) / 0.6))
    w = (x1 - x0 - 0.12) / n
    for k in range(n):
        x = x0 + 0.06 + k * w
        if k == n // 2:  # the screen you type your code into
            b.box(x + 0.05, x + w - 0.05, -0.46, -0.42, 0.12, z - 0.16, SHADE, "tex_pale_stone")
            b.box(x + 0.12, x + w - 0.12, -0.49, -0.46, z - 0.6, z - 0.28, hexcol(CYAN), "neon")
            continue
        rows = (0.1, 0.5, 0.86) if k % 2 else (0.1, 0.7)
        for i, zz in enumerate(rows):
            top = rows[i + 1] - 0.05 if i + 1 < len(rows) else z - 0.14
            b.box(x + 0.03, x + w - 0.03, -0.46, -0.42, zz, top, BLUE_DOOR if (k + i) % 3 else GOLD_DOOR, "tex_pale_stone")
            b.box(x + w - 0.14, x + w - 0.09, -0.48, -0.46, (zz + top) / 2 - 0.05, (zz + top) / 2 + 0.05, SHADE)
    b.box(x0, x1, -0.54, -0.5, z - 0.14, z - 0.08, hexcol(CYAN), "neon")
    b.lamp((x0 + x1) / 2, -1.2, z * 0.7, CYAN, 3.0, 0.6)


def screen(b, piece, cx, zb, y, light=BLUE, energy=1.6):
    """A giant screen in its frame. They all share one size, so the game can change the picture."""
    w, h = (v * cw.TEXEL_M * depth_scale(y) for v in cw.piece_size(piece))
    k = depth_scale(y)
    b.box(cx - w / 2 - 0.25 * k, cx + w / 2 + 0.25 * k, y + 0.05, y + 0.7 * k, zb - 0.25 * k, zb + h + 0.25 * k, SHADE, "tex_pale_stone")
    place(b, piece, cx, zb, y, mode="glow")
    b.lamp(cx, y - 2.0 * k, zb + h * 0.4, light, 6.0 + 3.0 * k, energy)
    return w, h


def glow_card(b, piece, cx, zb, y, light, rng=5.0, energy=0.9):
    w, h = place(b, piece, cx, zb, y, mode="glow")
    b.box(cx - w / 2 - 0.06, cx + w / 2 + 0.06, y + 0.03, y + 0.22, zb - 0.06, zb + h + 0.06, SHADE, "tex_pale_stone")
    b.lamp(cx, y - 1.0, zb + h / 2, light, rng, energy)
    return w, h


def door(b, piece, x, z, y, light=WHITE, step=True):
    """A door with a frame and a lit strip over it."""
    w, h = (v * cw.TEXEL_M * depth_scale(y) for v in cw.piece_size(piece))
    b.box(x - w / 2 - 0.16, x + w / 2 + 0.16, y + 0.04, y + 0.3, z, z + h + 0.16, DUSK, "tex_pale_stone")
    place(b, piece, x, z, y, col=CARD)
    b.box(x - w / 2, x + w / 2, y - 0.12, y, z + h + 0.2, z + h + 0.28, hexcol(light), "neon")
    b.lamp(x, y - 1.2, z + 2.2, light, 4.5, 0.9)
    if step:  # False for a door nobody can use
        cw.doorstep(b, x, y, z, w, tex="tex_pale_stone")


def open_window(b, x, z, y, w=1.3, h=2.1, inside="c06a9a"):
    """A tall window in a row of them, slid open: the way in on an upper floor."""
    b.box(x - w / 2, x + w / 2, y - 0.02, y + 0.02, z, z + h, tuple(c * 0.45 for c in hexcol(inside)), "neon")
    for sx in (x - w / 2 - 0.06, x + w / 2 - 0.02):
        b.box(sx, sx + 0.08, y - 0.12, y, z, z + h + 0.08, CLEAN, "tex_pale_stone")
    b.box(x - w / 2 - 0.06, x + w / 2 + 0.06, y - 0.12, y, z + h, z + h + 0.1, CLEAN, "tex_pale_stone")
    b.lamp(x, y - 1.0, z + 1.2, inside, 3.6, 0.9)


def tower(b, x0, x1, y, base, top, tex="tower_blue", tint=DUSK, crown=CYAN, depth=9.0):
    """A block of the inner city: glass and lit floors, with a bright line round its roof."""
    b.box(x0, x1, y, y + depth, base, top, tint, "tex_" + tex)
    b.box(x0 - 0.2, x1 + 0.2, y - 0.2, y + depth, top, top + 0.4, PALE, "tex_pale_stone")
    b.box(x0, x1, y - 0.26, y - 0.2, top + 0.1, top + 0.24, hexcol(crown), "neon")
    for x in (x0, x1 - 0.3):
        b.box(x, x + 0.3, y - 0.18, y, base, top, SHADE, "tex_pale_stone")


def lamp_post(b, x, z=0.0, y=1.5, col=WARM):
    n = b.__dict__["street_lamps"] = b.__dict__.get("street_lamps", 0) + 1
    cw.blade_lamp(b, x, z, y, hexcol(col), side=1 if n % 2 else -1, trim=hexcol(PINK if n % 3 == 0 else CYAN))
    b.lamp(x, -0.3, z + 2.6, col, 6.0, 0.95)


def ceiling_lights(b, x0, x1, z, y=0.6, every=4.6, col=WHITE, energy=1.2, rng=6.5):
    x = x0 + every / 2
    while x < x1:
        b.box(x - 0.9, x + 0.9, y - 0.1, y + 0.1, z - 0.12, z - 0.04, hexcol(col), "neon")
        b.lamp(x, -0.4, z - 1.2, col, rng, energy)
        x += every


def cradles(b, x0, x1, z, y, ceiling, step=3.3, col=CARD):
    """A row of cradles, each with its line running up through the ceiling."""
    x = x0 + step / 2
    i = 0
    while x + step / 2 <= x1 + 0.01:
        place(b, "cradle", x, z, y, col=col)
        top = z + tall("cradle", y) * 0.97
        for dx in (-0.5, 0.42):
            b.box(x + dx, x + dx + 0.06, y + 0.1, y + 0.16, top, ceiling, tuple(c * 0.85 for c in hexcol(VIOLET)), "neon")
        if i % 2 == 0:
            b.lamp(x, y - 1.2, z + 1.8, VIOLET, 5.5, 1.1)
        x += step
        i += 1


def lasers(b, layout):
    for g in layout.get("lasers", []):
        x0, x1 = X(g["x"]), X(g["x"] + g["w"])
        z0, z1 = Z(g["y"]), Z(g["y"] - g["h"])
        for z, s in ((z0, 1), (z1, -1)):
            b.box(x0 - 0.1, x1 + 0.1, -0.5, 0.6, z, z + 0.08 * s, CLEAN, "tex_pale_stone")
        b.lamp((x0 + x1) / 2, -0.7, (z0 + z1) / 2, "ff5a68", 4.0, 0.7)


def skyline(far, x0, x1, gap=None, seed=5):
    """The inner city at night: tall, lit and tidy."""
    pool = ("tex_tower_blue", "tex_tower_violet", "tex_tower_white")
    cw.skyline(far, x0, x1, 34.0, 50.0, 8.0, 24.0, (0.34, 0.32, 0.48), seed, gap=gap, uv_scale=0.4, tex_pool=pool, signs=True)
    cw.skyline(far, x0 - 20, x1 + 20, 66.0, 96.0, 18.0, 46.0, (0.30, 0.28, 0.46), seed + 1, gap=gap, uv_scale=0.24, tex_pool=pool)
    cw.skyline(far, x0 - 40, x1 + 40, 126.0, 170.0, 30.0, 78.0, (0.27, 0.26, 0.45), seed + 2, gap=gap, uv_scale=0.15, tex_pool=pool)


def save(name, root_name, near, far=None):
    """Export one set and its .blend."""
    mats = cw.make_materials()
    root = cw.bpy.data.objects.new(root_name, None)
    cw.bpy.context.scene.collection.objects.link(root)
    objs = near.to_objects(mats, root) + (far.to_objects(mats, root) if far else [])
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    os.makedirs(OUT_DIR, exist_ok=True)
    cw.export_glb(os.path.join(OUT_DIR, name + "_set.glb"))
    os.makedirs(cw.BLEND_DIR, exist_ok=True)
    blend = name if name.startswith("city") else "centre_" + name
    cw.bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, blend + "_set.blend"), compress=True)
    print(f"{name}: {len(objs)} objects, {tris} triangles")


def load_layout(name):
    with open(os.path.join(ROOT, "levels", name, "layout.json")) as f:
        layout = json.load(f)
    keep_doors_clear(layout)
    return layout


# ---------------------------------------------------------------- the main street: blocks

def solid(b, s, n):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "wall":
        b.box(x0, x1, WALL_Y, 9.0, z0, z1, DUSK, "tex_tower_blue")
    elif k == "bay_floor":
        floor(b, x0, x1, z0, z1, "concrete", "clinic_tile", 7.0, VIOLET)
        edge(b, "hazard_edge", x0, x1, z1 - 0.24, z1 - 0.02, -0.74)
    elif k == "bay_roof":
        b.box(x0, x1, -0.6, 8.0, z0, z1, PALE, "tex_tower_white")
        b.box(x0, x1, -0.66, 8.0, z0, z0 + 0.3, DUSK, "tex_pale_stone")
        b.box(x0, x1, -0.72, -0.66, z0 + 0.08, z0 + 0.18, hexcol(CYAN), "neon")
        ceiling_lights(b, x0, x1, z0, 0.4, 4.8, WHITE, 1.1)
    elif k == "crate":
        b.box(x0, x1, -0.6, 1.2, z0, z1 - 0.05, PALE, "tex_pale_stone")
        b.box(x0 - 0.04, x1 + 0.04, -0.64, 1.24, z1 - 0.05, z1, GRATE, "tex_plat_grate")
        edge(b, "hazard_edge", x0, x1, z0, z0 + 0.25, -0.62)
        b.box(x0 + 0.3, x1 - 0.3, -0.64, -0.6, z1 - 0.35, z1 - 0.28, hexcol(VIOLET), "neon")
    elif k == "gantry":
        ledge(b, x0, x1, z1, GOLD, legs=0.0)
    elif k == "street":
        crossing_ends = X(2200)
        b.box(x0, crossing_ends, -0.7, 30.0, z1 - 0.12, z1, CLEAN, "tex_wet_road")
        b.box(crossing_ends, x1, -0.7, 2.6, z1 - 0.12, z1, FOOTING, "tex_light_paving")
        b.box(x0, x1, -0.66, 3.0, z0, z1 - 0.12, SHADE, "tex_ground_cut")
        b.box(x0, x1, -0.74, -0.66, z1 - 0.18, z1, FOOTING, "tex_pale_stone")
        x = x0 + 2.0
        while x < x1:
            b.lamp(x, -2.2, z1 - 1.3, (PINK, BLUE, CYAN)[int(x) % 3], 5.0, 0.7)
            x += 5.0
    elif k == "awning":
        awning(b, x0, x1, z1, n)
    elif k == "lockers":
        lockers(b, x0, x1, z1)
    elif k == "footbridge":
        b.box(x0, x1, -0.6, 2.5, z1 - 0.5, z1 - 0.08, PALE, "tex_pale_stone")
        b.box(x0 - 0.05, x1 + 0.05, -0.64, 2.5, z1 - 0.08, z1, GRATE, "tex_plat_grate")
        b.box(x0, x1, -0.68, -0.62, z1 - 0.4, z1 - 0.3, hexcol(CYAN), "neon")
        x = x0
        while x < x1 - 0.1:  # glass between steel posts, behind the hero
            b.box(x, x + 0.08, 0.9, 0.98, z1, z1 + 1.1, CLEAN, "tex_pale_stone")
            x += 1.75
        b.box(x0, x1, 0.92, 0.98, z1 + 1.04, z1 + 1.12, hexcol(BLUE), "neon")
        for x in (x0 + 0.4, x1 - 0.8):
            b.box(x, x + 0.4, 1.4, 1.8, 0.0, z1 - 0.5, PALE, "tex_pale_stone")
        for i in range(4):
            b.lamp(x0 + 2.2 + i * 4.4, -0.6, z1 - 1.1, (CYAN, WARM)[i % 2], 4.6, 0.8)
            b.lamp(x0 + 2.2 + i * 4.4, -0.6, z1 + 1.8, (WHITE, PINK)[i % 2], 5.0, 0.8)
    elif k == "sign_ledge":
        ledge(b, x0, x1, z1, PINK, 2.4)
    elif k == "plaza":
        b.box(x0, x1, -0.7, 9.0, z1 - 0.12, z1, FOOTING, "tex_light_paving")
        b.box(x0, x1, -0.66, 3.0, z0, z1 - 0.12, SHADE, "tex_light_paving")
        b.box(x0, x1, -0.74, -0.66, z1 - 0.18, z1, FOOTING, "tex_pale_stone")
        for i in range(4):
            b.lamp(x0 + 2.8 + i * 5.5, -2.2, z1 - 1.3, WHITE, 5.0, 0.7)
    elif k == "lobby_floor":
        floor(b, x0, x1, z0, z1, "clinic_floor", "clinic_tile", 6.0, CYAN)
    elif k == "clinic_mass":
        b.box(x0, x1, WALL_Y, 9.0, z0, z1 - 0.15, DUSK, "tex_tower_white")
        b.box(x0 - 0.1, x1 + 0.1, WALL_Y - 0.12, 9.0, z1 - 0.15, z1, FOOTING, "tex_pale_stone")
        b.box(x0, x1, WALL_Y - 0.1, WALL_Y, z0, z0 + 0.35, CLINIC, "tex_clinic_tile")
        b.box(x0, x1, WALL_Y - 0.14, WALL_Y - 0.1, z0 + 0.1, z0 + 0.2, hexcol(CYAN), "neon")
        for i in range(6):
            b.lamp(x0 + 2.7 + i * 5.4, WALL_Y - 1.6, z1 - 2.0, (WHITE, BLUE)[i % 2], 6.0, 1.0)
        sign(b, "sign_clinic", (x0 + x1) / 2, z0 + 3.4, WALL_Y - 0.1, CYAN)
    elif k in ("stair", "rack"):
        ledge(b, x0, x1, z1, WHITE if k == "stair" else VIOLET, 1.2, 0.0 if k == "rack" else None)
    elif k == "roof_step":
        ledge(b, x0, x1, z1, CYAN, 1.4, Z(-560))
    elif k == "heights":
        tex = ("tower_blue", "tower_violet", "tower_blue")[int(s["id"][-1]) - 1]
        b.box(x0, x1, WALL_Y, 9.0, z0, z1 - 0.2, PALE, "tex_" + tex)
        b.box(x0 - 0.12, x1 + 0.12, WALL_Y - 0.12, 9.0, z1 - 0.2, z1, FOOTING, "tex_pale_stone")
        b.box(x0, x1, WALL_Y - 0.18, WALL_Y - 0.12, z1 - 0.16, z1 - 0.06, hexcol(PINK), "neon")
        for i in range(max(2, round((x1 - x0) / 4.5))):
            b.lamp(x0 + 1.5 + i * 4.5, WALL_Y - 1.6, z1 - 1.8, (PINK, BLUE)[i % 2], 6.0, 1.1)
    elif k == "board":
        ledge(b, x0, x1, z1, PINK, 1.6)
    elif k == "zero_floor":
        floor(b, x0, x1, z0, z1, "ward_panel", "ward_panel", 7.0, VIOLET)
    elif k == "zero_roof":
        b.box(x0, x1, -0.62, 7.0, z0, z1, DUSK, "tex_ward_panel")
        b.box(x0, x1, -0.7, 7.0, z0, z0 + 0.2, PALE, "tex_pale_stone")
        b.box(x0, x1, -0.76, -0.7, z0 + 0.05, z0 + 0.12, hexcol(VIOLET), "neon")
    elif k == "studio_floor":
        floor(b, x0, x1, z0, z1, "carpet", "ward_panel", 5.0, BLUE)
    elif k == "studio_roof":
        b.box(x0, x1, -0.62, 5.0, z0, z1, DUSK, "tex_ward_panel")
        ceiling_lights(b, x0, x1, z0, 0.6, 3.8, WHITE, 0.8)
    else:
        raise SystemExit(f"no look for a '{k}' block ({s['id']})")


# ---------------------------------------------------------------- the main street: dressing

def dress_bay(b, layout):
    back = 7.0
    b.box(-1.6, 32.5, back, back + 0.4, 0.0, 6.5, CLINIC, "tex_clinic_tile")
    b.box(0.0, 32.5, back - 0.06, back, 2.9, 3.0, hexcol(VIOLET), "neon")
    # Three transports backed up to the bay, one with its doors open.
    for i, x in enumerate((6.4, 14.2, 22.0)):
        b.box(x - 2.4, x + 2.4, 3.0, 6.8, 0.35, 4.1, CLINIC, "tex_clinic_tile")
        b.box(x - 2.5, x + 2.5, 2.9, 6.8, 4.1, 4.25, CLEAN, "tex_pale_stone")
        for wx in (x - 1.9, x + 1.2):
            b.box(wx, wx + 0.7, 2.94, 3.4, 0.0, 0.7, C["steel_dk"])
        b.box(x - 1.8, x + 1.8, 2.92, 2.98, 0.5, 3.8, tuple(c * (0.6 if i == 1 else 0.24) for c in hexcol(VIOLET if i == 1 else BLUE)), "neon", pane="pane_van")
        for lx in (x - 2.3, x + 2.1):
            b.box(lx, lx + 0.2, 2.86, 2.92, 1.0, 1.3, hexcol("ff4a5a"), "neon")
        b.lamp(x, 1.6, 2.4, VIOLET if i == 1 else WHITE, 5.5, 1.1)
    for x in (2.2, 10.3, 18.1, 25.0):
        place(b, "cradle", x, 0.0, 2.1, col=(0.75, 0.75, 0.82))
    glow_card(b, "sign_intake", 14.2, 4.7, 2.8, CYAN)
    door(b, "clinic_doors", 28.0, 0.0, back - 0.1, CYAN)
    place(b, "line_spool", 21.6, 0.0, 1.5, col=CARD)
    # The way out past the end of the roof.
    b.box(29.5, 33.4, 9.0, 9.4, 0.0, 12.0, DUSK, "tex_back_brick")
    lamp_post(b, 31.0)


def dress_crossing(b, layout):
    # Stripes: across the hero's path, and deep enough to run away from the camera.
    x = 34.6
    while x < 54.0:
        b.box(x, x + 0.95, -0.7, 13.0, 0.0, 0.015, (0.40, 0.40, 0.46), "tex_zebra")
        x += 1.9
    for i, (x, y) in enumerate(((36.5, 5.0), (45.0, 7.0), (52.0, 5.0), (41.0, 12.0), (48.0, 14.0))):
        b.lamp(x, y, 2.6, (PINK, CYAN, WARM, BLUE, PINK)[i], 9.0, 1.4)
    b.lamp(34.2, -0.3, 2.6, WARM, 6.0, 0.95)  # its light alone: a wall hides the post here
    for x in (41.9, 44.6, 49.8, 54.6):
        lamp_post(b, x, 0.0, 2.4, WHITE if int(x) % 2 else WARM)
    # The far side: blocks standing round the crossing, a gap where the avenue runs to the Spire.
    tower(b, 22.0, 33.5, 20.0, 0.0, 25.0, "tower_violet", crown=PINK)
    tower(b, 34.4, 42.6, 25.0, 0.0, 33.0, "tower_blue", crown=CYAN)
    tower(b, 50.4, 60.0, 24.0, 0.0, 29.0, "tower_white", crown=BLUE)
    tower(b, 61.0, 78.0, 21.0, 0.0, 36.0, "tower_violet", crown=PINK)
    screen(b, "screen_voss", 38.4, 9.5, 19.0, VIOLET, 2.2)
    screen(b, "screen_soda", 56.6, 7.5, 18.0, PINK, 2.0)
    b.box(33.0, 34.0, 19.6, 21.0, 0.0, 9.0, SHADE, "tex_pale_stone")
    b.box(43.0, 44.0, 19.6, 21.0, 0.0, 9.0, SHADE, "tex_pale_stone")
    for piece, x, z, y, col in (("tall_neon", 25.0, 6.0, 19.6, PINK), ("tall_music", 30.4, 9.0, 19.6, CYAN),
                                ("tall_voss", 66.0, 11.0, 20.6, VIOLET), ("tall_volt", 73.0, 9.0, 20.6, CYAN)):
        glow_card(b, piece, x, z, y, col, 9.0, 1.4)
    for x, z, y, piece in ((36.0, 1.2, 23.6, "shop_cafe"), (56.0, 0.0, 22.8, "shop_screens"), (66.0, 0.0, 19.8, "shop_clothes")):
        place(b, piece, x, z, y, col=(0.7, 0.7, 0.74))
    # Trees with lights in them, along the kerb.
    for x in (39.2, 53.6):
        place(b, "tree_lights", x, 0.0, 3.2, col=(0.66, 0.68, 0.6))
        b.lamp(x, 1.8, 2.8, GOLD, 4.5, 0.8)


def shopfronts(b, layout):
    """The street side from the crossing to the plaza: shops, with offices over them."""
    y = 2.5
    b.box(56.0, 107.5, y, y + 8.0, 0.0, 12.6, PALE, "tex_pale_stone")
    for i, (x0, x1, top, tex) in enumerate(((56.0, 68.0, 16.5, "tower_blue"), (68.0, 80.0, 13.6, "tower_violet"),
                                            (80.0, 96.0, 19.0, "tower_white"), (96.0, 107.5, 22.0, "tower_blue"))):
        b.box(x0, x1, y - 0.05, y + 9.0, 4.75, top, DUSK, "tex_" + tex)
        b.box(x0 - 0.1, x1 + 0.1, y - 0.2, y + 9.0, top, top + 0.35, PALE, "tex_pale_stone")
        b.box(x0, x1, y - 0.26, y - 0.2, top + 0.1, top + 0.22, hexcol((CYAN, PINK, BLUE, GOLD)[i]), "neon")
        b.box(x0, x1, y - 0.14, y - 0.05, 4.7, 4.9, CLEAN, "tex_pale_stone")
        b.box(x0, x1, y - 0.2, y - 0.14, 4.76, 4.84, hexcol((WARM, PINK, CYAN, GOLD)[i]), "neon")
        for k in range(3):
            b.lamp(x0 + (k + 0.5) * (x1 - x0) / 3, y - 1.6, 6.2 + k, (BLUE, PINK, WHITE)[(i + k) % 3], 6.5, 0.9)
    doors = {d["id"]: X(d["x"]) for d in layout["doors"]}
    # Windows of light, with a gap wherever there is a door.
    shop = ("shop_cafe", "shop_clothes", "shop_sweets", "shop_screens")
    w = cw.piece_size("shop_cafe")[0] * cw.TEXEL_M * depth_scale(y - 0.1)
    x, i = 59.4, 0
    while x < 107.0:
        near = [d for d in doors.values() if abs(d - x) < w / 2 + 1.5]
        if near:
            x = max(near) + w / 2 + 1.55
        if x + w / 2 > 107.4:
            break
        place(b, shop[i % 4], x, 0.0, y - 0.1, col=(0.74, 0.74, 0.78))
        b.lamp(x, y - 1.3, 1.7, (WARM, PINK, GOLD, CYAN)[i % 4], 5.0, 1.1)
        x += w + 0.35
        i += 1
    door(b, "door_service", doors["station_stairs"], 0.0, y - 0.1, WHITE)
    sign(b, "sign_station", doors["station_stairs"], 4.15, y - 0.25, WHITE)
    door(b, "glass_doors", doors["arcade_door"], 0.0, y - 0.1, PINK)
    sign(b, "sign_arcade", doors["arcade_door"], 4.15, y - 0.25, PINK)
    door(b, "glass_doors", doors["gardens_door"], 0.0, y - 0.1, GOLD)
    sign(b, "sign_gardens", doors["gardens_door"], 4.15, y - 0.25, GOLD)
    # The arcade's second-floor windows, over the footbridge. One is open.
    bridge, wx = Z(-262), doors["arcade_window"]
    for k in range(-2, 5):
        cx = wx + k * 1.7
        if k:
            b.box(cx - 0.65, cx + 0.65, y - 0.14, y - 0.1, bridge, bridge + 2.1, tuple(c * 0.75 for c in hexcol("c06a9a")), "neon")
        b.box(cx - 0.75, cx - 0.65, y - 0.2, y - 0.08, bridge, bridge + 2.2, CLEAN, "tex_pale_stone")
    open_window(b, wx, bridge, y - 0.16)
    # The screen over the bridge, and the ledges its fitters use.
    screen(b, "screen_cure", 91.2, Z(-478) - 5.05, 2.1, CYAN, 1.5)
    for piece, x, z, col in (("blade_karaoke", 57.2, 4.6, PINK), ("blade_books", 65.6, 7.4, GOLD), ("blade_hotel", 71.6, 7.6, BLUE),
                             ("blade_karaoke", 105.6, 5.4, CYAN)):
        glow_card(b, piece, x, z, 1.9, col, 5.0, 1.0)
    glow_card(b, "tall_volt", 101.4, 6.8, 2.2, CYAN, 7.0, 1.2)
    glow_card(b, "tall_neon", 62.2, 8.4, 2.2, PINK, 7.0, 1.0)
    for x in (58.0, 63.0, 67.8, 105.9):  # clear of the awnings and the doors
        lamp_post(b, x, 0.0, 1.2, WARM if int(x) % 2 else WHITE)
    # The way into the back lanes, beside the crossing.
    lane = doors["lane_door"]
    b.box(lane - 2.2, lane - 0.95, 1.4, 6.0, 0.0, 9.0, DUSK, "tex_back_brick")
    b.box(lane + 0.95, lane + 2.0, 1.4, 6.0, 0.0, 9.0, DUSK, "tex_back_brick")
    b.box(lane - 2.2, lane + 2.0, 1.4, 6.0, 3.2, 9.0, DUSK, "tex_back_brick")
    b.box(lane - 0.95, lane + 0.95, 5.0, 5.2, 0.0, 3.2, (0.2, 0.14, 0.26), "neon", pane="pane_van")
    glow_card(b, "blade_pawn", lane - 1.5, 3.6, 1.2, WARM, 4.5, 0.9)
    b.lamp(lane, 0.8, 2.4, WARM, 4.0, 1.0)


def dress_hidden_doors(b, layout):
    """The ways into the places that aren't on any sign (build_centre_hidden.py)."""
    at = {d["id"]: (X(d["x"]), Z(d["y"])) for d in layout["doors"]}
    for name, tex, light in (("watch_door", "clinic_tile", VIOLET), ("studio_door", "pale_stone", PINK), ("high_door", "pale_stone", GOLD)):
        x, z = at[name]  # a stairhead on the roof
        b.box(x - 1.2, x + 1.2, 1.2, 3.4, z, z + 3.1, SHADE, "tex_" + tex)
        b.box(x - 1.3, x + 1.3, 1.1, 3.5, z + 3.1, z + 3.25, PALE, "tex_pale_stone")
        door(b, "door_service", x, z, 1.05, light)
    x, z = at["high_door"]  # and a stair going on up from it
    for k in range(9):
        b.box(x + 1.4 + k * 0.42, x + 1.95 + k * 0.42, 1.6, 3.0, z + 0.3 + k * 0.42, z + 0.4 + k * 0.42, PALE, "tex_pale_stone")
    # The barrier on the road to Ward-3, and the clock over it that has stopped.
    x = next(X(e["x"]) for e in layout["exits"] if e["id"] == "ward_three")
    for sx in (x - 1.9, x + 1.6):
        b.box(sx, sx + 0.3, 2.6, 3.0, 0.0, 1.5, PALE, "tex_pale_stone")
        b.box(sx - 0.02, sx + 0.32, 2.56, 2.6, 1.2, 1.36, hexcol("ff4a58"), "neon")
    edge(b, "hazard_edge", x - 1.7, x + 1.7, 0.95, 1.2, 2.7)
    b.box(x + 1.7, x + 1.8, 2.7, 2.8, 1.5, 4.4, C["steel_dk"])
    b.box(x + 1.15, x + 2.35, 2.62, 2.8, 4.3, 5.5, SHADE, "tex_pale_stone")
    b.box(x + 1.25, x + 2.25, 2.58, 2.62, 4.4, 5.4, (0.7, 0.68, 0.6), "neon", pane="")
    b.box(x + 1.73, x + 1.77, 2.54, 2.58, 4.9, 5.3, (0.02, 0.02, 0.04), "neon")
    b.box(x + 1.45, x + 1.75, 2.54, 2.58, 4.88, 4.92, (0.02, 0.02, 0.04), "neon")
    b.lamp(x, 1.4, 1.8, "ff4a58", 4.5, 0.8)
    x, z = at["plaza_drain"]
    b.box(x - 0.6, x + 0.6, -0.3, 0.8, z, z + 0.05, GRATE, "tex_plat_grate")
    for sx in (x - 0.66, x + 0.6):
        b.box(sx, sx + 0.06, -0.34, 0.84, z, z + 0.08, CLEAN, "tex_pale_stone")
    b.lamp(x, 0.0, z + 0.7, CYAN, 3.0, 0.8)


def dress_plaza(b, layout):
    y = 9.0
    b.box(107.5, 130.0, y, y + 6.0, 0.0, 17.0, DUSK, "tex_tower_white")
    b.box(107.5, 130.0, y - 0.2, y + 6.0, 17.0, 17.4, CLEAN, "tex_pale_stone")
    b.box(110.0, 129.0, y - 0.1, y, 0.0, 5.0, CLINIC, "tex_clinic_tile")
    for x in (113.0, 126.0):
        door(b, "clinic_doors", x, 0.0, y - 0.2, CYAN)
    sign(b, "sign_clinic", 119.5, 7.5, y - 0.2, CYAN)
    screen(b, "screen_fund", 119.5, 9.8, y - 0.8, CYAN, 1.6)
    for x in (109.6, 116.2, 123.0, 128.4):
        place(b, "tree_lights", x, 0.0, 5.6, col=(0.62, 0.64, 0.58))
        b.lamp(x, 3.6, 2.6, GOLD, 5.0, 0.8)
    for x in (111.6, 121.4):
        place(b, "planter", x, 0.0, 2.0, col=CARD)
    place(b, "bench", X(4690), 0.0, 0.9, col=(0.6, 0.6, 0.66))
    for x in (109.0, 115.2, 121.8):
        lamp_post(b, x, 0.0, 1.5, WHITE)
    service = next(X(d["x"]) for d in layout["doors"] if d["id"] == "service_door")
    b.box(service - 1.6, service + 1.6, 1.2, 4.0, 0.0, 3.6, CLINIC, "tex_clinic_tile")
    b.box(service - 1.7, service + 1.7, 1.1, 4.0, 3.6, 3.8, PALE, "tex_pale_stone")
    door(b, "door_service", service, 0.0, 1.05, WHITE)


def dress_lobby(b, layout):
    back = 5.0
    b.box(130.0, 172.5, back, back + 0.4, 0.0, 5.0, CLINIC, "tex_clinic_tile")
    b.box(162.5, 172.5, back, back + 0.4, 5.0, 14.0, CLINIC, "tex_clinic_tile")
    b.box(130.0, 172.5, back - 0.08, back, 1.2, 1.3, tuple(c * 0.7 for c in hexcol(CYAN)), "neon")
    ceiling_lights(b, 130.0, 162.0, 5.0, 0.8, 4.4, WHITE, 1.1)
    b.box(130.0, 130.25, -0.5, 5.0, 3.0, 5.0, CLEAN, "tex_pale_stone")  # the lintel you walk in under
    b.box(129.9, 130.0, -0.55, 0.6, 3.0, 3.2, hexcol(CYAN), "neon")
    place(b, "reception", X(6030) + 0.2, 0.0, 1.1, col=(0.56, 0.58, 0.62))
    b.lamp(X(6030), -0.2, 2.4, WHITE, 5.0, 0.9)
    for x in (135.0, 138.4, 141.8):
        place(b, "bench", x, 0.0, 1.8, col=CARD)
    for x in (132.6, 155.4):
        place(b, "planter", x, 0.0, 2.6, col=CARD)
    glow_card(b, "sign_clinic", 151.4, 3.3, 4.4, CYAN, 5.0, 0.8)
    for x in (134.0, 144.9):
        door(b, "door_ward", x, 0.0, back - 0.1, CYAN, step=False)
    # The staff doors, this side of the stair so that neither its steps nor the lift cross them.
    glow_card(b, "sign_staff", 160.6, 3.4, 4.6, PINK, 4.0, 0.7)
    door(b, "clinic_doors", 160.6, 0.0, back - 0.1, WHITE, step=False)
    for z, x in ((3.2, 164.4), (6.6, 170.0), (9.8, 164.4), (12.6, 169.4)):
        b.box(x - 0.8, x + 0.8, back - 0.14, back - 0.06, z, z + 0.12, hexcol(WHITE), "neon")
        b.lamp(x, 0.4, z, WHITE, 6.0, 1.0)
    for x in (169.2, 172.2):  # the lift's rails
        b.box(x, x + 0.1, 1.0, 1.1, 0.0, 14.0, SHADE, "tex_metal")


def dress_roofs(b, layout):
    z = Z(-560)
    for piece, x, zz, y, col in (("tall_voss", 134.6, z, 4.6, VIOLET), ("tall_music", 151.0, z, 4.6, PINK)):
        glow_card(b, piece, x, zz + 1.2, y, col, 8.0, 1.2)
        b.box(x - 0.9, x - 0.75, y + 0.2, y + 0.4, zz, zz + 1.2, SHADE, "tex_pale_stone")
        b.box(x + 0.75, x + 0.9, y + 0.2, y + 0.4, zz, zz + 1.2, SHADE, "tex_pale_stone")
    for x in (132.0, 138.4, 147.4, 156.0, 160.6):
        lamp_post(b, x, z, 1.6, WHITE)
    for x in (148.6, 158.0):
        place(b, "smoke_vent", x, z, 2.4, col=CARD)
    b.box(130.5, 162.0, 2.2, 2.3, z, z + 0.9, SHADE, "tex_hedge")
    # Billboards: seen from beside and behind their own light.
    z1, z2 = Z(-560), Z(-600)
    screen(b, "screen_soda", 178.2, z1 + 1.6, 3.4, PINK, 1.5)
    screen(b, "screen_voss", 189.6, z2 + 5.2, 3.0, VIOLET, 1.6)
    screen(b, "screen_fund", 207.4, z2 + 2.6, 4.4, BLUE, 1.5)
    for x, base, y, h in ((174.4, z1, 3.9, 1.6), (181.8, z1, 3.9, 1.6), (186.2, z2, 3.4, 5.2), (193.0, z2, 3.4, 5.2), (204.4, z2, 4.9, 2.6), (212.6, z2, 4.9, 2.6)):
        b.box(x, x + 0.2, y, y + 0.2, base, base + h, SHADE, "tex_pale_stone")
    for x, base in ((173.6, z1), (179.6, z1), (185.4, z2), (191.0, z2), (203.6, z2), (208.2, z2), (212.8, z2), (217.6, z2)):
        lamp_post(b, x, base, 1.4, PINK if int(x) % 2 else WHITE)
    for x0, x1, top in ((184.5, 193.3, z2), (173.0, 182.8, z1), (203.2, 218.6, z2)):
        b.box(x0, x1, 1.9, 1.98, top + 0.85, top + 0.92, CLEAN, "tex_pale_stone")
        x = x0
        while x < x1:
            b.box(x, x + 0.06, 1.9, 1.96, top, top + 0.9, CLEAN, "tex_pale_stone")
            x += 1.2
    for light in layout.get("search_lights", []):
        x, zl = X(light["x"]), Z(light["y"])
        b.box(x - 0.15, x + 0.15, 1.4, 1.7, z2, zl + 0.3, SHADE, "tex_pale_stone")
        b.box(x - 0.6, x + 0.6, -0.3, 1.8, zl + 0.1, zl + 0.3, PALE, "tex_pale_stone")
        b.cyl((x, 0.0, zl + 0.05), 0.35, 0.5, "z", C["steel"], 8)
    # Below the gaps: the street, a long way down.
    for x, y in ((183.7, 3.0), (198.1, 4.0)):
        b.lamp(x, y, 6.0, PINK, 9.0, 1.6)
        b.box(x - 5.0, x + 5.0, 9.2, 9.6, 0.0, 15.0, DUSK, "tex_tower_violet")
    # The skylight shaft.
    b.box(219.0, 222.5, 4.0, 4.4, 0.0, Z(-600), CLINIC, "tex_clinic_tile")
    for i in range(5):
        z = 1.6 + i * 3.0
        b.box(219.4, 222.1, 3.9, 4.0, z, z + 0.1, hexcol(VIOLET if i < 3 else WHITE), "neon")
        b.lamp(220.7, 0.6, z, VIOLET if i < 3 else WHITE, 5.5, 1.1)


def dress_zero(b, layout):
    back = 7.0
    b.box(219.0, 260.0, back, back + 0.4, 0.0, 6.5, DUSK, "tex_ward_panel")
    b.box(260.0, 282.5, back, back + 0.4, 0.0, 8.0, DUSK, "tex_loom_weave")
    recovery = next(X(d["x"]) for d in layout["doors"] if d["id"] == "recovery_door")
    for x0, x1 in ((222.8, recovery - 1.6), (recovery + 1.8, 259.6)):
        cradles(b, x0, x1, 0.0, 1.9, 6.5)
    cradles(b, 222.4, 259.6, 0.0, 4.6, 6.5, 3.7, SHADE)
    cradles(b, 260.6, 282.2, 0.0, 2.3, 8.0, 3.5)
    cradles(b, 260.6, 282.2, 2.6, 5.0, 8.0, 3.7, SHADE)
    b.box(260.4, 282.4, 4.6, 6.6, 2.4, 2.6, DUSK, "tex_pale_stone")
    b.box(260.4, 282.4, 4.54, 4.6, 2.44, 2.54, hexcol(VIOLET), "neon")
    # Where every line goes: a bundle under the ceiling, running towards the Spire.
    for i in range(4):
        z = (6.1, 5.9, 5.75, 6.25)[i]
        b.box(222.5, 260.0, 1.2 + i * 0.35, 1.3 + i * 0.35, z, z + 0.08, tuple(c * 0.8 for c in hexcol(VIOLET)), "neon")
    door(b, "clinic_doors", recovery, 0.0, 1.6, CYAN)
    glow_card(b, "sign_recovery", recovery, 3.1, 1.5, CYAN, 4.5, 0.8)
    x, i = 224.0, 0
    while x < 282.0:
        b.lamp(x, -0.5, 3.4, (WHITE, VIOLET, BLUE)[i % 3], 6.5, 0.95)
        b.box(x - 0.6, x + 0.6, 0.6, 0.7, 6.2 if x < 260 else 7.7, 6.3 if x < 260 else 7.8, hexcol(WHITE), "neon")
        x += 4.4
        i += 1
    for x in (228.6, 243.2, 256.4):
        place(b, "line_spool", x, 0.0, 1.1, col=CARD)


def dress_studio(b, layout):
    b.box(282.5, 294.0, 4.0, 4.4, 0.0, 5.5, DUSK, "tex_ward_panel")
    screen(b, "screen_voss", 288.4, 0.55, 3.8, VIOLET, 1.2)
    b.box(285.4, 290.6, 1.2, 2.2, 0.0, 0.95, PALE, "tex_pale_stone")
    b.box(285.4, 290.6, 1.14, 1.2, 0.82, 0.9, hexcol(CYAN), "neon")
    for x in (286.1, 289.0):  # two monitors seen from behind, and the microphone between them
        b.box(x, x + 0.9, 1.5, 1.58, 1.08, 1.66, C["steel_dk"], "tex_metal")
        b.box(x + 0.4, x + 0.5, 1.54, 1.6, 0.95, 1.1, C["steel_dk"])
        b.box(x + 0.25, x + 0.65, 1.45, 1.7, 0.95, 0.98, C["steel_dk"])
        b.box(x + 0.42, x + 0.48, 1.47, 1.5, 1.34, 1.4, hexcol(CYAN), "neon")
    b.box(287.9, 288.1, 1.45, 1.65, 0.95, 0.98, C["steel_dk"])
    b.box(287.98, 288.02, 1.53, 1.57, 0.95, 1.3, C["steel_dk"])
    b.box(287.93, 288.07, 1.48, 1.62, 1.3, 1.48, C["steel_dk"], "tex_metal")
    b.lamp(288.0, -0.4, 2.2, BLUE, 5.5, 1.1)
    relay = layout["relay"]
    cw.relay_mast(b, X(relay["x"]) + 0.6, 0.0)


def garden(b):
    """Kurogane House as Sakura remembers it, well away from the street (GardenPlace)."""
    cx = X(-1600)
    b.box(cx - 26.0, cx + 20.0, -0.7, 14.0, -0.12, 0.0, (0.42, 0.44, 0.34), "tex_light_paving")
    b.box(cx - 26.0, cx + 20.0, -0.66, 1.0, -6.5, -0.12, (0.24, 0.2, 0.2), "tex_pale_stone")
    b.box(cx - 26.0, cx + 20.0, 11.0, 11.6, 0.0, 14.0, (0.30, 0.22, 0.30), "tex_gala_wall")
    b.box(cx - 26.0, cx + 20.0, 8.6, 9.2, 0.0, 2.4, (0.5, 0.52, 0.5), "tex_hedge")
    w = place(b, "garden_house", cx - 3.4, 0.0, 6.0, col=(0.62, 0.56, 0.52))[0]
    for i in (-2, -1, 1, 2):
        place(b, "garden_house", cx - 3.4 + w * i, 0.0, 6.0, col=(0.62, 0.56, 0.52))
    for x, y in ((cx + 1.6, 1.4), (cx - 6.4, 3.0), (cx + 7.0, 3.6)):
        place(b, "plum_tree", x, 0.0, y, col=(0.66, 0.6, 0.62))
    for x in (cx - 3.4, cx + 5.0):
        place(b, "stone_lantern", x, 0.0, 1.8, col=(0.6, 0.58, 0.56))
        b.lamp(x, 0.8, 1.3, "ffb46a", 4.5, 1.1)
    for x in (cx - 7.0, cx, cx + 7.0):
        b.lamp(x, -0.8, 3.4, "ffc890", 7.0, 1.3)
        b.lamp(x, 4.6, 2.6, "ffb46a", 7.0, 1.4)


def build_set(layout):
    b = cw.Builder("centre")
    for n, s in enumerate(layout["solids"]):
        solid(b, s, n)
    lasers(b, layout)
    dress_bay(b, layout)
    dress_crossing(b, layout)
    shopfronts(b, layout)
    dress_plaza(b, layout)
    dress_lobby(b, layout)
    dress_roofs(b, layout)
    dress_zero(b, layout)
    dress_hidden_doors(b, layout)
    dress_studio(b, layout)
    garden(b)
    far = cw.Builder("skyline", chunked=False)
    skyline(far, -10.0, 330.0, gap=(38.0, 58.0))
    cw.archon_spire(far, 50.0, 110.0, base=-10.0, height=150.0, w0=8.0)
    return b, far


# ---------------------------------------------------------------- kit: things that move

def gondola(b):
    """The window cleaners' cradle, 3 m wide, its deck at z 0, hung on two cables."""
    b.box(-1.5, 1.5, -0.6, 0.8, -0.3, -0.06, PALE, "tex_pale_stone")
    b.box(-1.53, 1.53, -0.64, 0.84, -0.06, 0.0, GRATE, "tex_plat_grate")
    b.box(-1.3, 1.3, -0.66, -0.6, -0.22, -0.14, hexcol(GOLD), "neon")
    for x in (-1.5, 1.44):
        b.box(x, x + 0.06, 0.74, 0.8, 0.0, 14.0, C["steel"])
    b.box(-1.5, 1.5, 0.74, 0.8, 0.9, 0.97, CLEAN, "tex_pale_stone")
    b.lamp(0.0, -0.9, -0.7, GOLD, 4.0, 0.9)


def lift(b):
    """An open lift platform, 3 m wide, on a rail behind it."""
    b.box(-1.5, 1.5, -0.6, 0.9, -0.28, -0.06, CLEAN, "tex_pale_stone")
    b.box(-1.53, 1.53, -0.64, 0.94, -0.06, 0.0, GRATE, "tex_plat_grate")
    b.box(-1.4, 1.4, -0.66, -0.6, -0.22, -0.14, hexcol(CYAN), "neon")
    b.box(-1.5, 1.5, 0.86, 0.94, 1.0, 1.08, hexcol(BLUE), "neon")
    for x in (-1.5, 1.42):
        b.box(x, x + 0.08, 0.86, 0.94, 0.0, 1.0, CLEAN, "tex_pale_stone")
    b.lamp(0.0, -0.9, 1.4, WHITE, 4.0, 0.8)


KIT = {"gondola": gondola, "lift": lift}


def build_kit(names):
    for name in names:
        cw.clear_scene()
        b = cw.Builder(name, chunked=False)
        KIT[name](b)
        b.to_objects(cw.make_materials())
        os.makedirs(KIT_DIR, exist_ok=True)
        cw.export_glb(os.path.join(KIT_DIR, f"{name}.glb"))
    print("kit:", ", ".join(names))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if argv and argv[0] == "--kit":
        build_kit(argv[1:] or list(KIT))
        return
    layout = load_layout("city_centre")
    cw.clear_scene()
    save("city_centre", "CityCentreSet", *build_set(layout))
    build_kit(list(KIT))


if __name__ == "__main__":
    main()
