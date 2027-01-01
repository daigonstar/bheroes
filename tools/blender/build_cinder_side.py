"""Build Cinder Ward's side areas: Lantern Row, the old dojo (and the dojo as
Renji remembers it), Laundry Court, Market Row and the Line 3 siding.

Same pipeline as the other sets (see the notes in build_cinder_ward.py), and it
borrows their pieces: streets and platforms from Cinder Ward, lanterns and
furniture from the bunker.

    blender --background --python tools/blender/build_cinder_side.py
    python tools/blender/build_cinder_side.py              # with `pip install bpy`

Reads  levels/cinder_side/layout.json   (Godot writes it when you save the scene)
Writes assets/3d/cinder_side/cinder_side_set.glb
       art_source/blender/cinder_side_set.blend

Each area is built around its own corner: x 0 is the left edge of its SideArea
box and z 0 is its floor, both in metres. AREAS at the bottom says which
function dresses which box, so moving a box in Godot moves the whole place.
"""
import glob
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
import build_hub as hub  # noqa: E402  (also makes the mesh chunks small, for many lamps)
import bpy  # noqa: E402
from build_cinder_ward import C, SF, WHITE, card_at, depth_scale, hexcol, strip  # noqa: E402
from build_hub import WOOD, WOOD_DK, WOOD_LT, N, paper_lantern, panel, sagging  # noqa: E402

ROOT = cw.ROOT
LAYOUT = os.path.join(ROOT, "levels", "cinder_side", "layout.json")
TEX_DIR = os.path.join(ROOT, "assets", "textures", "cinder_side")
OUT = os.path.join(ROOT, "assets", "3d", "cinder_side", "cinder_side_set.glb")

CHAR, CHAR_LT = hexcol("2a2024"), hexcol("4a3a38")
STONE = hexcol("6a6874")
WARM, COOL = "ff9a50", "7fb8ff"
DOJO_BACK = 4.2  # the hall's back wall


class Builder(hub.Builder):
    """The bunker's Builder, which also takes a texture scale for far buildings."""

    def box(self, x0, x1, y0, y1, z0, z1, col, mat="lit", grime=0.08, uv_scale=1.0, pane=None):
        if uv_scale == 1.0:
            super().box(x0, x1, y0, y1, z0, z1, col, mat, grime, pane=pane)
        else:
            cw.Builder.box(self, x0, x1, y0, y1, z0, z1, col, mat, grime, uv_scale, pane)


def load_pieces():
    hub.load_pieces()
    for path in glob.glob(os.path.join(TEX_DIR, "*.png")):
        w, h = hub.png_size(path)
        cw._PIECES[os.path.basename(path)[:-4]] = {"size": [w * 2, h * 2]}
    with open(os.path.join(TEX_DIR, "pieces.json")) as f:  # the painted ones, drawn finer
        cw._PIECES.update(json.load(f))


# ---------------------------------------------------------------- shared pieces

def place(b, piece, cx, zb, y, mode="cut", col=WHITE, flip=False):
    """A tile-set picture at its own pixel size, however deep it stands."""
    return card_at(b, piece, cx, zb, y, scale=depth_scale(y), mode=mode, col=col, flip=flip)


def glow_panel(b, name, cx, zb, y, col_hex, energy=1.2):
    w, h = cw.piece_size(name)
    k = cw.TEXEL_M / 2 * depth_scale(y)
    b.box(cx - w * k / 2 - 0.06, cx + w * k / 2 + 0.06, y + 0.02, y + 0.14, zb - 0.06, zb + h * k + 0.06, C["steel_dk"])
    panel(b, name, cx, zb, y, w * k, mode="glow")
    b.lamp(cx, y - 1.0, zb + h * k / 2, col_hex, 6.0, energy)


def backdrop(b, x0, x1, seed=3, y0=16.0, base=-6.0, tall=(14, 30)):
    """The city behind the roofs, in two rows."""
    r = __import__("random").Random(seed)
    for y, lo, hi, col, tex, uv in ((y0, tall[0], tall[1], C["plaster_pu"], "tex_city_tenement", 0.36),
                                    (y0 + 26, tall[0] * 2, tall[1] * 2, C["far"], "tex_city_megatower", 0.24)):
        x = x0 - y * 0.8
        while x < x1 + y * 0.8:
            w = r.uniform(5, 10)
            h = r.uniform(lo, hi)
            b.box(x, x + w, y, y + 8, base, h, col, tex, uv_scale=uv)
            x += w + r.uniform(0.3, 3.0)


def lane_wall(b, x0, x1, h, col, tex, ground=3.0, lit=0.3):
    cw.tenement(b, x0, x1, h, col, tex, y=SF + 0.6, lit=lit, ground=ground)


def doorway(b, cx, y, w=1.5, h=2.5, col=WOOD, tex="tex_planks_dark", lamp=WARM):
    """Where a door in the side area stands: a frame round something dark, and a light over it."""
    b.box(cx - w / 2 - 0.16, cx + w / 2 + 0.16, y - 0.16, y + 0.1, 0.0, h + 0.2, col, tex)
    b.box(cx - w / 2, cx + w / 2, y - 0.18, y + 0.02, 0.0, h, C["black"], "lit", grime=0)
    b.box(cx - 0.3, cx + 0.3, y - 0.34, y - 0.16, h + 0.28, h + 0.36, C["steel_dk"])
    b.box(cx - 0.24, cx + 0.24, y - 0.32, y - 0.18, h + 0.23, h + 0.28, hexcol(lamp), "neon")
    b.lamp(cx, y - 1.0, h - 0.2, lamp, 5.5, 1.3)
    cw.doorstep(b, cx, y - 0.18, 0.0, w)


def alley_mouth(b, cx, back=7.0, lamp="ffc46b"):
    """The way back out, seen as a gap between two walls with the street's light in it."""
    w = 1.7
    y = SF + 0.62
    b.box(cx - w / 2 - 0.2, cx - w / 2, y - 0.2, y + 0.3, 0, 3.3, C["concrete_dk"], "tex_concrete")
    b.box(cx + w / 2, cx + w / 2 + 0.2, y - 0.2, y + 0.3, 0, 3.3, C["concrete_dk"], "tex_concrete")
    b.box(cx - w / 2 - 0.2, cx + w / 2 + 0.2, y - 0.2, y + 0.3, 3.0, 3.4, C["concrete_dk"], "tex_concrete")
    b.box(cx - w / 2, cx + w / 2, y - 0.16, y - 0.1, 0.0, 3.0, C["black"], "lit", grime=0)
    for i, k in enumerate((0.05, 0.10, 0.17)):  # light reaching in from the far end
        s = 0.62 - i * 0.17
        b.box(cx - s, cx + s, y - 0.19 - i * 0.01, y - 0.17 - i * 0.01, 0.0, 2.5 - i * 0.35, tuple(v * k for v in hexcol(lamp)), "neon")
    b.lamp(cx, y - 1.1, 1.8, lamp, 5.5, 1.1)
    cw.doorstep(b, cx, y - 0.2, 0.0, w)


def side_wall(b, s, thick=2.8):
    # Kept thin enough to fit inside the 6 m gap between Lantern Row and Old Dojo
    # without protruding into the neighbouring area and burying its gate.
    x0, x1, z1 = s["x0"], s["x1"], s["z1"]
    left = x0 < 1.0
    x0, x1 = (x1 - thick, x1) if left else (x0, x0 + thick)
    b.box(x0, x1, -1.4, 9.0, -0.6, z1, C["brick_dk"], "tex_brick")
    b.box(x0 - 0.1, x1 + 0.1, -1.5, 9.1, z1, z1 + 0.3, C["concrete"], "tex_concrete")


def solids(b, items):
    """Every SolidBlock of the area, in its own metres."""
    for s in items:
        k = s["kind"]
        s["x0"], s["x1"] = s["x"] / 40.0, (s["x"] + s["w"]) / 40.0
        s["z1"], s["z0"] = -s["y"] / 40.0, -(s["y"] + s["h"]) / 40.0
        x0, x1, z0, z1 = s["x0"], s["x1"], s["z0"], s["z1"]
        if k == "side_wall":
            side_wall(b, s)
        elif k == "street":
            cw.street3d(b, x0, x1, back=SF + 0.9)
        elif k in ("dojo_floor", "memory_floor"):
            hall_floor(b, x0, x1, k == "dojo_floor")
        elif k == "rafter":
            rafter(b, x0, x1, z1)
        elif k == "rubble":
            rubble(b, x0, x1, z1)
        elif k == "train_roof":
            train(b, x0, x1, z1)
        elif k == "tunnel_floor":
            b.box(x0, x1, -1.5, 5.0, z0, z1, C["concrete"], "tex_slab")
            strip(b, "pipe_run", x0, x1, z1 - 1.25, z1 - 0.34, -1.6, scale=depth_scale(-1.6))
        else:
            cw.detailed_solid(b, s, -1000.0, 1000.0)


# ---------------------------------------------------------------- the dojo

def hall_floor(b, x0, x1, burnt):
    """A raised hall of long boards, with a bright front edge to read as footing."""
    b.box(x0, x1, -0.7, DOJO_BACK, -0.24, 0.0, N(0.95 if burnt else 1.0), "tex_char_planks" if burnt else "tex_dojo_planks")
    b.box(x0, x1, -0.78, -0.7, -0.26, 0.0, CHAR_LT if burnt else WOOD_LT)
    b.box(x0, x1, -0.6, -0.5, -4.0, -0.26, C["black"], "lit", grime=0)
    x = x0 + 0.3
    while x < x1:  # stone footings
        b.box(x, x + 0.4, -0.76, -0.4, -1.4, -0.26, STONE, "tex_slab")
        x += 2.25


def rafter(b, x0, x1, z):
    """A fallen roof beam to climb: charred, but pale on top where it can be stood on."""
    b.box(x0, x1, -0.34, 0.34, z - 0.2, z - 0.05, N(0.8), "tex_char_planks")
    b.box(x0 - 0.02, x1 + 0.02, -0.36, 0.36, z - 0.05, z, hexcol("8a7468"), "tex_planks")
    for x in (x0 + 0.25, x1 - 0.45):
        b.box(x, x + 0.2, -0.05, 0.15, z, z + 5.0, CHAR)
        b.box(x - 0.05, x + 0.25, -0.4, 0.4, z - 0.26, z - 0.2, C["steel_dk"])


def rubble(b, x0, x1, z):
    b.box(x0, x1, -0.5, 1.1, 0.0, z * 0.55, N(0.8), "tex_char_planks")
    b.box(x0 + 0.25, x1 - 0.1, -0.42, 1.0, z * 0.55, z - 0.06, C["concrete_dk"], "tex_plaster_old")
    b.box(x0 + 0.2, x1 - 0.05, -0.46, 1.0, z - 0.06, z, hexcol("8a7468"), "tex_planks")
    for i in range(4):  # roof tiles that came down with it
        x = x0 - 0.5 + i * 0.75
        b.hull([(x, -0.75, 0.0), (x + 0.5, -0.8, 0.0), (x + 0.5, -0.5, 0.0), (x, -0.45, 0.0),
                (x + 0.03, -0.72, 0.09), (x + 0.5, -0.78, 0.13), (x + 0.5, -0.5, 0.13), (x + 0.03, -0.46, 0.07)], hexcol("5a627c"), "tex_roof_tiles")


def shoji_wall(b, x0, x1, y, torn, missing=()):
    """Sliding screens between posts. A missing one leaves the night showing through."""
    k = cw.TEXEL_M / 2 * depth_scale(y)
    w, h = (v * k for v in cw.piece_size("shoji_lit"))
    n = int((x1 - x0) // (w + 0.02))
    pad = ((x1 - x0) - n * w) / 2
    for i in range(n):
        cx = x0 + pad + (i + 0.5) * w
        if i in missing:
            continue
        if torn:
            panel(b, ("shoji_torn", "shoji_torn_2", "shoji_torn_3")[i % 3], cx, 0.0, y, w, col=(0.8, 0.8, 0.86), mode="cut")
        else:
            panel(b, "shoji_lit", cx, 0.0, y, w, mode="glow", col=(0.72, 0.66, 0.56))
    wood = CHAR if torn else WOOD
    tex = "tex_char_planks" if torn else "tex_planks_dark"
    b.box(x0, x1, y - 0.1, y + 0.12, h, h + 0.26, N(0.8), tex)           # lintel
    b.box(x0, x1, y - 0.06, y + 0.1, -0.01, 0.07, wood)
    return h


def dojo_hall(b, x0, x1, ruined):
    """The training hall. Ruined: two bays open to the city and the Spire, half a roof.
    As it was: lamplight behind every screen."""
    tex = "tex_char_planks" if ruined else "tex_planks_dark"
    tint = N(0.85)
    bays = 5 if ruined else 4
    w = (x1 - x0) / bays
    top = 5.6
    for i in range(bays + 1):  # posts, back row
        x = x0 + i * w
        b.box(x - 0.16, x + 0.16, DOJO_BACK - 0.34, DOJO_BACK, 0.0, top if not (ruined and i in (2, 3)) else 4.4, tint, tex)
    for i in range(bays):
        a, c = x0 + i * w + 0.16, x0 + (i + 1) * w - 0.16
        if ruined and i == 2:
            continue  # burned right through: the city shows
        h = shoji_wall(b, a, c, DOJO_BACK - 0.12, ruined, (1,) if ruined and i in (1, 3) else ())
        if not (ruined and i in (1, 3)):
            b.box(a, c, DOJO_BACK - 0.08, DOJO_BACK + 0.1, h + 0.26, top, N(0.7 if ruined else 0.95), "tex_plaster_old")
        if ruined and i in (1, 3):  # half the upper wall still standing
            b.box(a, a + (c - a) * 0.45 if i == 1 else c, DOJO_BACK - 0.08, DOJO_BACK + 0.1, h + 0.26, top - 0.9, N(0.55), "tex_plaster_old")
    beam = N(0.9 if ruined else 1.0)
    # the long beam the names are burned into
    spans = ((x0, x0 + w * 1.9), (x0 + w * 3.1, x1)) if ruined else ((x0, x1),)
    for a, c in spans:
        b.box(a, c, DOJO_BACK - 0.4, DOJO_BACK - 0.05, 4.05, 4.4, beam, tex)
        b.box(a, c, DOJO_BACK - 0.42, DOJO_BACK - 0.05, 4.4, 4.44, WOOD_LT if not ruined else CHAR_LT)
    if ruined:
        for x, z, dz in ((x0 + 0.6, 6.3, 0.0), (x0 + 3.4, 6.1, -0.5), (x1 - 3.1, 6.2, -0.4), (x1 - 0.7, 6.3, 0.0)):
            b.hull([(x, -0.6, z + dz), (x + 0.24, -0.6, z + dz), (x + 0.24, DOJO_BACK, z), (x, DOJO_BACK, z),
                    (x, -0.6, z + dz + 0.24), (x + 0.24, -0.6, z + dz + 0.24), (x + 0.24, DOJO_BACK, z + 0.24), (x, DOJO_BACK, z + 0.24)], CHAR, tex)
        # what is left of the roof at each end
        for a, c in ((x0 - 0.8, x0 + 3.0), (x1 - 2.6, x1 + 0.8)):
            b.box(a, c, 1.4, DOJO_BACK + 1.0, 6.5, 6.75, STONE, "tex_roof_tiles")
        # a cold hearth, a fallen rack, ash
        b.box(x0 + 1.4, x0 + 3.6, 2.7, 3.4, 0.0, 0.05, CHAR)
        for i in range(3):
            b.hull([(x0 + 1.5 + i * 0.6, 2.9, 0.06), (x0 + 1.62 + i * 0.6, 2.9, 0.06), (x0 + 1.62 + i * 0.6, 3.0, 0.06), (x0 + 1.5 + i * 0.6, 3.0, 0.06),
                    (x0 + 2.0 + i * 0.7, 3.2, 1.0), (x0 + 2.12 + i * 0.7, 3.2, 1.0), (x0 + 2.12 + i * 0.7, 3.3, 1.0), (x0 + 2.0 + i * 0.7, 3.3, 1.0)], WOOD_DK)
        hub.training_post(b, x1 - 4.4, 2.4, 0.0)
        for x, hexc, e in ((x0 + 1.6, "ff9a60", 1.3), (x0 + 5.2, "a890ff", 1.5), (x0 + 9.0, "b0a0ff", 2.2), (x0 + 12.4, "ff9a60", 1.4), (x1 - 1.4, "8aa8ff", 1.5)):
            b.lamp(x, -0.6, 2.6, hexc, 7.0, e)
            b.lamp(x + 0.8, 2.6, 2.4, hexc, 5.5, e * 0.8)
        # Someone still leaves a candle under the beam.
        cx = x0 + w * 3.6
        b.box(cx - 0.5, cx + 0.5, 3.3, 3.7, 0.0, 0.34, WOOD_DK)
        for d in (-0.25, 0.0, 0.25):
            b.cyl((cx + d, 3.45, 0.42), 0.04, 0.16, "z", hexcol("d8c8a0"), 6)
            b.gem((cx + d, 3.45, 0.55), 0.03, 0.07, C["n_warm"])
        b.lamp(cx, 2.6, 0.9, "ffb060", 4.0, 1.4)
        return
    # --- as it was
    b.box(x0, x1, -0.4, DOJO_BACK + 1.0, 6.4, 6.6, N(0.7), "tex_planks_dark")
    for i in range(int((x1 - x0) / 2.0) + 1):
        x = x0 + i * 2.0
        b.box(x, x + 0.22, -0.4, DOJO_BACK, 5.7, 6.0, N(0.8), "tex_planks_dark")
    b.box(x0, x1, 1.7, DOJO_BACK - 0.35, 0.0, 0.03, N(1.0), "tex_tatami")
    mid = (x0 + x1) / 2
    for dx in (-w, w):  # a scroll on the post either side
        panel(b, "long_scroll", mid + dx, 1.5, DOJO_BACK - 0.44, 0.85 * depth_scale(DOJO_BACK), col=(0.42, 0.4, 0.36))
    hub.weapon_rack(b, x0 + 1.9, DOJO_BACK - 0.6, 0.0)
    hub.training_post(b, x1 - 1.6, 2.3, 0.0)
    for x in (x0 + 3.0, mid, x1 - 3.0):
        paper_lantern(b, x, 1.6, 5.7, "ffc070", r=0.26, drop=0.7)
    for x in (x0 + 1.5, x0 + 5.5, x1 - 5.5, x1 - 1.5):
        b.lamp(x, -0.8, 3.0, "ffb868", 7.5, 1.25)


# ---------------------------------------------------------------- the areas

def lantern_row(b, w):
    """A narrow lane of lantern makers' and carpenters' shops, wooden fronts under
    old brick, strings of dark lanterns overhead, and the dojo's gate at the end."""
    lane_wall(b, 0.0, 10.4, 10.0, C["brick_dk"], "tex_brick", lit=0.25)
    lane_wall(b, 10.4, 17.4, 13.0, C["plaster_pu"], "tex_concrete", lit=0.2)
    lane_wall(b, 17.4, 24.2, 11.0, C["brick"], "tex_brick", lit=0.3)
    lane_wall(b, 24.2, 31.6, 12.0, C["plaster"], "tex_concrete", lit=0.2)
    y = SF + 0.6
    alley_mouth(b, 2.0)
    # shopfronts: lattice, plaster, counter boards
    for x0, x1, lit in ((4.6, 9.6, False), (11.0, 16.8, True), (17.9, 23.7, False), (24.8, 31.0, False)):
        b.box(x0, x1, y - 0.2, y - 0.02, 0.0, 2.8, N(0.95), "tex_planks_dark")
        b.box(x0 - 0.15, x1 + 0.15, y - 0.75, y, 2.8, 2.98, STONE, "tex_roof_tiles")
        b.box(x0 - 0.15, x1 + 0.15, y - 0.8, y - 0.72, 2.74, 2.98, WOOD_DK)
        n = max(2, int((x1 - x0) // 1.25))
        gap = (x1 - x0) / n
        for i in range(n):
            cx = x0 + (i + 0.5) * gap
            if i == n // 2 and lit:
                b.box(cx - 0.55, cx + 0.55, y - 0.24, y - 0.2, 0.0, 2.3, C["black"], "lit", grime=0)
                b.lamp(cx, y - 1.0, 1.3, "ffb060", 4.5, 1.5)
                continue
            panel(b, "shoji_torn" if (i + int(x0)) % 3 == 0 else "shoji_lit", cx, 0.3, y - 0.22, 1.0, 2.2,
                  mode="cut", col=(0.62, 0.55, 0.5))
            b.box(cx - 0.55, cx - 0.5, y - 0.27, y - 0.2, 0.2, 2.6, WOOD_DK)
            b.box(cx + 0.5, cx + 0.55, y - 0.27, y - 0.2, 0.2, 2.6, WOOD_DK)
        b.lamp((x0 + x1) / 2, -2.4, 3.4, "c8a0ff" if not lit else WARM, 8.5, 1.5)
    # Hana's bench: frames, paper, one small lantern on it
    b.box(20.1, 22.4, 0.55, 0.95, 0.0, 0.78, WOOD, "tex_planks")
    b.box(20.0, 22.5, 0.5, 1.0, 0.78, 0.86, WOOD_LT)
    for i, c in enumerate(("e8cf98", "c86a4a", "e8cf98")):
        b.cyl((20.5 + i * 0.7, 0.72, 1.02), 0.14, 0.28, "z", hexcol(c), 9)
    # strings of small lanterns across the lane, long out
    for x0, x1, z in ((3.6, 12.0, 5.5), (12.0, 20.0, 5.9), (20.0, 28.5, 5.6), (28.0, 36.0, 5.9)):
        pts = sagging(b, x0, x1, 0.35, z, 0.5, n=10)
        for i in range(1, 10, 2):
            px, _, pz = pts[i]
            on = (i + int(x0)) % 7 == 0
            paper_lantern(b, px, 0.35, pz, "ff9a50" if on else "5a4440", r=0.15, light=on, drop=0.12)
    glow_panel(b, "row_sign", 3.6, 3.2, y - 0.3, "ff9a50", 1.3)
    for x, p in ((6.4, "trash_can"), (16.9, "crates")):
        cw.prop_card(b, p, x, y=0.35, back=WOOD)
    hub.bicycle(b, 24.4, 0.5, 0.0)
    for x in (13.0, 27.5):
        place(b, "cables_hang", x, 7.0, y - 0.3)
    # the dojo's gate: split the compound wall cleanly around the posts so nothing clips
    gy = y - 0.1
    gate(b, 41.5, gy)
    for wx0, wx1 in ((31.6, 40.25), (42.75, 44.0)):
        b.box(wx0, wx1, y + 0.2, y + 0.5, 0.0, 2.95, N(1.0), "tex_plaster_old")
        b.box(wx0 - (0.1 if wx0 < 35 else 0.0), wx1, y + 0.15, y + 0.75, 2.95, 3.17, STONE, "tex_roof_tiles")
    for x in (32.5, 35.5, 38.4):
        b.lamp(x, -0.9, 2.4, "a8a0ff", 6.5, 1.2)
        b.box(x + 1.2, x + 1.36, y + 0.1, y + 0.2, 0.0, 2.95, WOOD_DK)
    maple(b, 35.0, 3.0)
    backdrop(b, 0, w, 5, y0=20.0)


def gate(b, cx, y):
    # Posts and lintel, kept within ±1.95 m so the roof clears neighbouring side walls.
    for x0, x1 in ((cx - 1.25, cx - 1.01), (cx + 1.01, cx + 1.25)):
        b.box(x0, x1, y - 0.14, y + 0.22, 0.0, 3.6, N(1.0), "tex_planks")
    b.box(cx - 1.65, cx + 1.65, y - 0.18, y + 0.24, 3.0, 3.26, N(0.9), "tex_planks_dark")
    b.hull([(cx - 1.92, y - 0.78, 3.6), (cx + 1.92, y - 0.78, 3.6), (cx + 1.92, y + 0.85, 3.6), (cx - 1.92, y + 0.85, 3.6),
            (cx - 1.65, y - 0.08, 4.25), (cx + 1.65, y - 0.08, 4.25), (cx + 1.65, y + 0.18, 4.25), (cx - 1.65, y + 0.18, 4.25)], STONE, "tex_roof_tiles")
    b.box(cx - 1.95, cx + 1.95, y - 0.84, y - 0.76, 3.54, 3.68, WOOD_DK)
    # Recessed dark opening with warm light spilling out between the parted doors.
    b.box(cx - 1.01, cx + 1.01, y + 0.06, y + 0.22, 0.0, 3.0, C["black"], "lit", grime=0)
    for i, k in enumerate((0.06, 0.11, 0.18)):
        s = 0.56 - i * 0.15
        b.box(cx - s, cx + s, y + 0.05 - i * 0.01, y + 0.06 - i * 0.01, 0.0, 2.55 - i * 0.3,
              tuple(v * k for v in hexcol(WARM)), "neon")
    # Doors parted ajar so the threshold reads as an enterable way in.
    b.box(cx - 1.01, cx - 0.58, y - 0.04, y + 0.03, 0.0, 2.95, N(0.85), "tex_planks_dark")
    b.box(cx + 0.58, cx + 1.01, y - 0.04, y + 0.03, 0.0, 2.95, N(0.85), "tex_planks_dark")
    b.box(cx - 0.62, cx - 0.58, y - 0.06, y + 0.03, 0.0, 2.95, WOOD_LT)
    b.box(cx + 0.58, cx + 0.62, y - 0.06, y + 0.03, 0.0, 2.95, WOOD_LT)
    # Stone threshold step and cedar name plaque.
    b.box(cx - 1.32, cx + 1.32, y - 0.48, y + 0.08, 0.0, 0.12, STONE, "tex_slab")
    b.box(cx - 0.62, cx + 0.62, y - 0.28, y - 0.18, 3.02, 3.3, hexcol("3a2418"))
    for i in range(4):
        b.box(cx - 0.5 + i * 0.28, cx - 0.34 + i * 0.28, y - 0.30, y - 0.28, 3.08, 3.24, hexcol("d8b070"))
    paper_lantern(b, cx - 1.55, y - 0.48, 3.56, WARM, r=0.2, drop=0.15)
    paper_lantern(b, cx + 1.55, y - 0.48, 3.56, WARM, r=0.2, drop=0.15)
    b.lamp(cx, y - 0.9, 1.9, WARM, 6.0, 1.4)


def maple(b, x, y, bare=False):
    """The tree over the dojo wall: still has some leaves."""
    trunk = hexcol("4a3632")
    b.taper(x, y, 0.0, 3.0, 0.26, 0.26, 0.16, 0.16, trunk)
    for dx, dz, r in ((-1.5, 4.6, 0.09), (1.7, 5.0, 0.09), (0.2, 5.8, 0.1), (-0.8, 5.5, 0.06), (1.0, 4.2, 0.06)):
        b.hull([(x - r, y - r, 2.7), (x + r, y - r, 2.7), (x + r, y + r, 2.7), (x - r, y + r, 2.7),
                (x + dx - 0.03, y - 0.03, dz), (x + dx + 0.03, y - 0.03, dz), (x + dx + 0.03, y + 0.03, dz), (x + dx - 0.03, y + 0.03, dz)], trunk)
        if not bare:
            for k in range(14):
                ox, oy, oz = b.rng.uniform(-0.85, 0.85), b.rng.uniform(-0.6, 0.6), b.rng.uniform(-0.45, 0.5)
                s = b.rng.uniform(0.12, 0.26)
                leaf = hexcol(b.rng.choice(("a8402e", "8a2f2a", "c25a34")))
                b.taper(x + dx + ox, y + oy, dz + oz - s * 0.5, dz + oz + s * 0.5, s, s, s * 0.55, s * 0.55, leaf)


def old_dojo(b, w):
    """A walled yard, the burned hall, and the garden behind it."""
    # yard (0 to 11.5 m)
    doorway_y = SF + 0.8
    gate(b, 2.0, doorway_y + 0.25)
    for wx0, wx1 in ((0.0, 0.75), (3.25, 11.4)):
        b.box(wx0, wx1, doorway_y + 0.55, doorway_y + 0.85, 0.0, 2.95, N(0.95), "tex_plaster_old")
        b.box(wx0, wx1 + (0.1 if wx1 > 10 else 0.0), doorway_y + 0.5, doorway_y + 1.1, 2.95, 3.17, STONE, "tex_roof_tiles")
    b.box(0.0, 11.5, SF + 0.9, 9.0, -0.4, -0.02, hexcol("3a3a34"), "tex_paving")
    maple(b, 6.6, 3.2)
    for x, h in ((5.0, 1.15), (9.8, 0.9)):  # stone lanterns
        b.taper(x, 0.9, 0.0, 0.2, 0.3, 0.3, 0.24, 0.24, STONE, "tex_slab")
        b.box(x - 0.1, x + 0.1, 0.8, 1.0, 0.2, h, STONE, "tex_slab")
        b.box(x - 0.2, x + 0.2, 0.7, 1.1, h, h + 0.34, STONE, "tex_slab")
        b.box(x - 0.11, x + 0.11, 0.68, 0.7, h + 0.07, h + 0.27, hexcol("ffb060" if x < 6 else "4a4450"), "neon" if x < 6 else "lit")
        b.taper(x, 0.9, h + 0.34, h + 0.6, 0.36, 0.36, 0.08, 0.08, STONE, "tex_slab")
    b.lamp(5.0, -0.1, 1.4, "ffb060", 5.0, 1.3)
    for x in (3.0, 7.4, 10.4):
        b.lamp(x, -1.0, 2.6, "9aa0ff", 7.0, 1.3)
    # the hall (11.5 to 29.5 m)
    dojo_hall(b, 11.7, 29.3, True)
    # garden (29.5 to 40 m)
    b.box(29.5, 40.0, SF + 0.9, 8.0, -0.4, -0.02, hexcol("3a3a34"), "tex_paving")
    b.box(29.6, 40.0, 4.0, 4.3, 0.0, 2.6, N(0.9), "tex_plaster_old")
    b.box(29.5, 40.0, 3.7, 4.6, 2.6, 2.82, STONE, "tex_roof_tiles")
    maple(b, 33.4, 2.8, True)
    for x, s in ((31.2, 0.4), (32.0, 0.26), (35.4, 0.34)):
        b.taper(x, 1.7, 0.0, s, s * 1.3, s, s * 0.6, s * 0.5, STONE, "tex_slab")
    doorway(b, 38.25, 2.2, col=C["concrete_dk"], tex="tex_concrete", lamp="ffc46b")
    b.box(36.6, 40.0, 2.2, 2.5, 0.0, 3.6, C["brick_dk"], "tex_brick")
    for x in (31.0, 34.6):
        b.lamp(x, -0.8, 2.4, "8aa8ff", 7.0, 1.4)
    # the Spire, straight through the hole in the wall
    cw.archon_spire(b, 22.4, 46.0, base=-10.0, height=34.0, w0=2.9)
    r = __import__("random").Random(8)
    for y, lo, hi, uv in ((24.0, 5, 9, 0.36), (40.0, 9, 17, 0.24)):
        x = -26.0
        while x < 70.0:
            bw = r.uniform(4, 8)
            if not (12.0 < x + bw and x < 33.0):
                b.box(x, x + bw, y, y + 6, -8.0, r.uniform(lo, hi), C["plaster_pu"] if y < 30 else C["far"],
                      "tex_city_tenement" if y < 30 else "tex_city_megatower", uv_scale=uv)
            x += bw + r.uniform(0.4, 2.4)


def memory(b, _w):
    """The hall as Renji remembers it (what the memory scene shows)."""
    x0 = 1900 / 40.0
    b.box(x0 - 4, x0, -1.0, 6.0, -1.0, 9.0, C["black"], "lit", grime=0)
    b.box(x0 + 16, x0 + 20, -1.0, 6.0, -1.0, 9.0, C["black"], "lit", grime=0)
    b.box(x0 - 4, x0 + 20, DOJO_BACK + 0.6, DOJO_BACK + 0.9, -1.0, 12.0, hexcol("3a2418"), "lit")
    dojo_hall(b, x0, x0 + 16.0, False)


def laundry_court(b, w):
    """A deep court between four blocks: fire escapes, washing, a boiler house."""
    y = 2.4
    b.box(-2.0, w + 2, y, y + 7.0, 0.0, 25.0, C["brick_dk"], "tex_brick")
    b.box(-2.0, w + 2, y - 0.3, y + 7.0, 25.0, 25.4, C["concrete_dk"], "tex_concrete")
    cw.detailed_windows(b, 0.6, w - 0.6, 4.4, 24.6, y, 0.34)
    b.box(0.0, w, SF + 0.9, y, -0.4, -0.02, C["sidewalk"], "tex_paving")
    alley_mouth(b, 2.25)
    # the laundry itself
    b.box(9.4, 17.0, y - 0.7, y, 0.0, 3.0, hexcol("5a7078"), "tex_wall_tiles")
    b.box(9.2, 17.2, y - 0.95, y, 3.0, 3.24, C["concrete"], "tex_concrete")
    for cx in (10.6, 12.2, 13.8):  # washing machines behind the glass
        b.box(cx - 0.62, cx + 0.62, y - 0.78, y - 0.7, 0.3, 1.75, hexcol("aab4ba"))
        b.cyl((cx, y - 0.8, 0.98), 0.42, 0.05, "y", C["steel_dk"], 14)
        b.cyl((cx, y - 0.84, 0.98), 0.33, 0.04, "y", hexcol("223a4a"), 14)
        b.box(cx + 0.28, cx + 0.5, y - 0.8, y - 0.77, 1.5, 1.64, C["n_cyan"], "neon")
    doorway(b, 15.7, y - 0.7, w=1.2, h=2.3, col=C["steel_dk"], tex="tex_metal", lamp="7fd8ff")
    glow_panel(b, "laundry_sign", 12.2, 3.45, y - 0.9, "6fd8ff", 1.5)
    hub.water_heater(b, 18.6, 1.3, 0.0)
    b.cyl((21.4, 1.7, 1.2), 0.85, 2.4, "z", hexcol("7a5a48"), 14, "tex_metal")
    for z in (0.3, 1.2, 2.1):
        b.cyl((21.4, 1.7, z), 0.89, 0.08, "z", C["steel_dk"], 14)
    b.box(21.1, 21.7, 0.82, 0.86, 0.45, 0.85, hexcol("ff7a2e"), "neon")
    b.cyl((21.4, 1.7, 9.0), 0.2, 14.0, "z", C["steel_dk"], 8)
    b.lamp(21.2, 0.0, 1.0, "ff8a40", 5.5, 1.6)
    # washing on lines, floor above floor
    lines = ((1.0, 9.0, 5.6), (13.5, 21.0, 8.4), (5.0, 13.0, 11.6), (10.5, 19.5, 14.6), (1.5, 8.0, 17.6), (12.5, 20.5, 19.6))
    for i, (x0, x1, z) in enumerate(lines):
        pts = sagging(b, x0, x1, 1.35, z, 0.35, n=10, col=hub.CREAM)
        for k in range(1, 10):
            if (k * 5 + i) % 4 == 0:
                continue
            px, _, pz = pts[k]
            cw_, ch = ((0.5, 0.95), (0.62, 0.6), (0.36, 0.75), (0.8, 1.05))[(k + i) % 4]
            c = hexcol(("c8c0b0", "7a4a5a", "4a6a8a", "a8854a", "8aa0a0")[(k * 2 + i) % 5])
            b.box(px - cw_ / 2, px + cw_ / 2, 1.34, 1.37, pz - ch, pz, c)
            b.box(px - cw_ / 2, px + cw_ / 2, 1.33, 1.34, pz - ch, pz - ch + 0.07, tuple(v * 0.7 for v in c))
    for z, x, h in ((3.6, 6.0, WARM), (6.6, 14.0, "7fb8ff"), (6.0, 21.5, WARM), (9.4, 8.0, "7fb8ff"), (9.8, 15.0, WARM),
                    (12.4, 3.0, WARM), (13.0, 11.5, "7fb8ff"), (15.6, 6.0, WARM), (16.4, 17.0, WARM), (19.0, 11.0, "7fb8ff"), (19.0, 20.0, WARM), (4.0, 17.5, "7fd8ff")):
        b.lamp(x, -0.4, z, h, 6.8, 1.25)
        b.box(x - 0.16, x + 0.16, y - 0.3, y, z + 0.4, z + 0.5, C["steel_dk"])
        b.box(x - 0.12, x + 0.12, y - 0.26, y - 0.04, z + 0.34, z + 0.4, hexcol(h), "neon")
    # the lost property basket, on its landing
    zb = 316 / 40.0
    b.box(5.4, 6.3, 0.6, 1.15, zb, zb + 0.42, hexcol("8a6a3a"), "tex_planks")
    b.box(5.35, 6.35, 0.55, 1.2, zb + 0.42, zb + 0.48, WOOD_LT)
    for x, c in ((5.6, "c8c0b0"), (5.85, "7a4a5a"), (6.1, "4a6a8a")):
        b.box(x - 0.12, x + 0.12, 0.7, 1.0, zb + 0.46, zb + 0.62, hexcol(c))
    place(b, "graffiti_c", 7.6, 0.4, y - 0.05)


def market_row(b, w):
    """A covered shopping lane on the day everyone left: stalls still set out."""
    y = SF + 0.6
    specs = ((0.0, 9.0, 9.0, C["brick"], "tex_brick"), (9.0, 18.4, 11.0, C["plaster"], "tex_concrete"),
             (18.4, 29.0, 10.0, C["brick_dk"], "tex_brick"), (29.0, 38.6, 12.0, C["plaster_pu"], "tex_concrete"), (38.6, 47.6, 9.6, C["brick"], "tex_brick"))
    for x0, x1, h, col, tex in specs:
        lane_wall(b, x0, x1, h, col, tex, lit=0.3)
    alley_mouth(b, 2.0)
    alley_mouth(b, 45.75)
    cw.shutter_bays(b, 9.2, 18.2, ("shutter_1", "shutter_3", "shutter_2"), y=y)
    cw.shutter_bays(b, 18.6, 28.8, ("shutter_4", "shutter_2"), y=y)
    cw.shutter_bays(b, 29.2, 38.4, ("shutter_3", "shutter_1", "shutter_4"), y=y)
    # the school corner: a blackboard and nine cushions
    b.box(4.4, 8.4, y - 0.12, y, 0.9, 2.6, hexcol("24382e"))
    b.box(4.3, 8.5, y - 0.16, y - 0.12, 0.82, 0.92, WOOD_LT)
    b.box(4.3, 8.5, y - 0.16, y - 0.12, 2.58, 2.68, WOOD_LT)
    for i in range(9):  # nine strokes, counted off
        b.box(4.9 + i * 0.3 + (0.2 if i > 4 else 0), 4.94 + i * 0.3 + (0.2 if i > 4 else 0), y - 0.14, y - 0.12, 1.5, 2.1, hexcol("e8e4d8"))
        c = hexcol(("8a3a4a", "33466e", "a8854a")[i % 3])
        b.box(4.2 + i * 0.52, 4.62 + i * 0.52, 0.55 + (i % 2) * 0.2, 0.95 + (i % 2) * 0.2, 0.0, 0.1, c)
    glow_panel(b, "market_sign", 13.6, 3.6, y - 0.35, "ffb04a", 1.5)
    # stalls behind the lane's edge
    for x, p in ((19.9, "stall_b"), (24.0, "stall_a"), (33.5, "stall_b")):
        cw.prop_card(b, p, x, y=0.3, back=WOOD, depth=0.6)
    for x, p in ((9.6, "crates"), (22.1, "crates"), (29.2, "trash_can"), (37.2, "crates")):
        cw.prop_card(b, p, x, y=0.35, back=WOOD)
    hub.gas_bottles(b, 26.2, 0.8, 0.0)
    # the drawings, on the last shutter
    b.box(38.9, 44.4, y - 0.1, y, 0.0, 2.9, C["steel"], "tex_corrugated")
    b.box(38.8, 44.5, y - 0.2, y, 2.9, 3.12, C["steel_dk"])
    k = cw.TEXEL_M / 2 * depth_scale(y - 0.14)
    panel(b, "chalk_kids", 41.65, 0.7, y - 0.14, cw.piece_size("chalk_kids")[0] * k, mode="glow", col=(0.8, 0.78, 0.76))
    b.lamp(41.8, -0.6, 2.4, "ffd8a0", 6.0, 1.7)
    # bunting, still up
    for x0, x1, z in ((3.0, 13.0, 5.4), (13.0, 24.0, 5.8), (24.0, 35.0, 5.5), (35.0, 46.0, 5.9)):
        pts = sagging(b, x0, x1, 0.4, z, 0.6, n=16)
        for i in range(1, 16):
            px, _, pz = pts[i]
            b.taper(px, 0.4, pz - 0.36, pz, 0.02, 0.01, 0.16, 0.01, hexcol(("b84a4a", "d8a040", "3a8a8a", "c8c0b0")[i % 4]))
    for x in (5.0, 11.0, 18.5, 26.5, 33.0, 37.5):
        paper_lantern(b, x, 0.4, 5.2, "ffa860" if x != 26.5 else "ff6a50", r=0.2, drop=0.4)
    backdrop(b, 0, w, 9, y0=20.0)


def train(b, x0, x1, z):
    """A dead Line 3 car standing at the platform. Its roof can be climbed."""
    y = 0.55
    b.box(x0, x1, y, y + 2.6, 0.5, z - 0.3, C["steel"], "tex_train_panel")
    b.box(x0 + 0.05, x1 - 0.05, -0.5, y + 2.4, z - 0.3, z - 0.08, C["steel_dk"], "tex_metal")
    b.box(x0, x1, -0.56, y + 2.4, z - 0.08, z, (0.62, 0.66, 0.74), "tex_plat_grate")
    for x in (x0 + 0.2, x1 - 0.36):  # brackets holding the roof edge
        b.box(x, x + 0.16, -0.4, y, z - 0.6, z - 0.3, C["steel_dk"])
    b.box(x0 + 0.3, x1 - 0.3, y + 0.2, y + 2.4, 0.0, 0.5, C["black"], "lit", grime=0)
    for i in range(6):
        b.cyl((x0 + 1.2 + i * (x1 - x0 - 2.4) / 5, y + 0.25, 0.3), 0.3, 0.2, "y", C["steel_dk"], 12)
    k = cw.TEXEL_M / 2 * depth_scale(y - 0.03)
    n = 5
    w = (x1 - x0) / n
    for i in range(n):
        cx = x0 + (i + 0.5) * w
        if i in (1, 3):
            dw = cw.piece_size("train_door")[0] * k
            b.box(cx - dw * 0.1, cx + dw * 0.1, y - 0.02, y, 0.44, 2.6, C["black"], "lit", grime=0)  # dark behind the gap
            panel(b, "train_door", cx, 0.42, y - 0.03, dw)
            if i == 3:  # the one that was pulled open
                b.box(cx - 0.32, cx + 0.32, y - 0.06, y - 0.03, 0.44, 2.6, C["black"], "lit", grime=0)
                b.lamp(cx, y - 0.9, 1.4, "ffb060", 4.0, 1.2)
        else:
            panel(b, "train_window", cx, 1.3, y - 0.03, cw.piece_size("train_window")[0] * k)
    b.box(x1, x1 + 0.12, y, y + 2.6, 0.5, z - 0.3, C["steel_dk"], "tex_metal")
    b.box(x1 + 0.12, x1 + 0.16, y + 0.4, y + 0.8, 0.9, 1.1, hexcol("ff4a3a"), "neon")


def siding(b, w):
    """A dead-end track under the ward, tiled like the rest of Line 3."""
    back = 4.6
    b.box(0.0, w, back, back + 1.0, 0.0, 7.4, C["concrete"], "tex_tunnel_tiles")
    b.box(0.0, w, -1.4, back + 1, 7.4, 8.4, C["concrete_dk"], "tex_slab")
    b.box(0.0, w, back - 0.5, back, 0.0, 0.7, C["concrete_dk"], "tex_paving")
    strip(b, "hazard_edge", 0.0, w, 0.42, 0.72, back - 0.52, scale=depth_scale(back - 0.52))
    strip(b, "rail_track", 0.0, w, 0.0, 0.7, back - 1.3, scale=depth_scale(back - 1.3), col=(0.8, 0.8, 0.85))
    strip(b, "pipe_run", 0.0, w, 5.6, 7.0, back - 0.1, scale=depth_scale(back))
    strip(b, "tunnel_cables", 0.0, w, 3.9, 5.6, back - 0.08, scale=depth_scale(back))
    for x in (11.0, 25.6):
        cw.arch_rib(b, x, 0.0, 6.6, 6.5, back - 0.05)
    doorway(b, 2.25, 1.6, col=C["steel_dk"], tex="tex_metal", lamp="ff9a3c")
    b.box(0.0, 4.3, 1.62, back, 0.0, 7.4, C["concrete_dk"], "tex_tunnel_tiles")
    # where the way through was dug: props, a lamp on a hook, small footprints
    b.box(33.2, w, 1.9, back, 0.0, 7.4, C["concrete_dk"], "tex_tunnel_tiles")
    b.box(34.3, 36.7, 1.84, 1.9, 0.0, 2.7, C["black"], "lit", grime=0)
    for x in (34.2, 36.6):
        b.box(x, x + 0.22, 1.6, 1.86, 0.0, 2.8, N(1.0), "tex_planks")
    b.box(33.9, 37.1, 1.56, 1.88, 2.8, 3.04, N(1.0), "tex_planks")
    for i in range(3):
        cw.ref_props.rubble_heap(b, 33.6 + i * 1.7, 0.7 - (i % 2) * 0.3, 0.0, 1.9, i)
    for i in range(9):  # nine small pairs of prints going in
        b.box(33.0 + i * 0.32, 33.12 + i * 0.32, 0.4 + (i % 2) * 0.18, 0.5 + (i % 2) * 0.18, 0.0, 0.012, hexcol("8a8478"))
    paper_lantern(b, 34.9, 1.2, 3.3, "ffc070", r=0.18, drop=0.1)
    for x, c, e in ((5.0, "ffc46b", 1.3), (10.5, "7fb8ff", 1.3), (16.0, "ffc46b", 1.2), (21.5, "7fb8ff", 1.3), (27.5, "ffc46b", 1.4), (31.0, "ff5a48", 1.1)):
        b.lamp(x, -0.8, 4.4, c, 7.5, e)
        b.box(x - 0.5, x + 0.5, 0.0, 0.16, 7.2, 7.3, C["steel_dk"])
        b.box(x - 0.44, x + 0.44, 0.02, 0.14, 7.12, 7.2, hexcol(c), "neon")
        b.lamp(x + 2.2, 2.8, 3.4, c, 6.5, e * 0.8)
    for x, p in ((28.0, "graffiti_a"), (30.8, "warn_wall")):
        place(b, p, x, 0.9, back - 0.06)


AREAS = {"lantern_row": (lantern_row,), "old_dojo": (old_dojo, memory), "laundry_court": (laundry_court,),
         "market_row": (market_row,), "siding": (siding,)}


def area_of(s, areas):
    """The box a block belongs to: level with it, and the last one starting at or before
    the block (so the memory hall, right of the dojo's box, is built with the dojo)."""
    level = [a for a in areas if a["y"] - 1200 < s["y"] <= a["y"] + a["h"] and a["x"] - 40 <= s["x"]]
    near = min(abs(a["y"] - s["y"]) for a in level)
    return max((a for a in level if abs(a["y"] - s["y"]) == near), key=lambda a: a["x"])


def main():
    load_pieces()
    with open(LAYOUT) as f:
        layout = json.load(f)
    cw.clear_scene()
    mats = cw.make_materials()
    root = bpy.data.objects.new("CinderSideSet", None)
    bpy.context.scene.collection.objects.link(root)
    objs = []
    for area in layout["side_areas"]:
        ax, ay, aw, ah = area["x"], area["y"], area["w"], area["h"]
        mine = [dict(s) for s in layout["solids"] if area_of(s, layout["side_areas"]) is area]
        ground = max(s["y"] for s in mine if s["w"] > 100 and s["h"] > 100)
        for s in mine:
            s["x"] -= ax
            s["y"] -= ground
        node = bpy.data.objects.new(area["id"], None)
        node.location = (ax / 40.0, 0.0, -ground / 40.0)
        node.parent = root
        bpy.context.scene.collection.objects.link(node)
        b = Builder(area["id"])
        solids(b, mine)
        for dress in AREAS.get(area["id"], ()):
            dress(b, aw / 40.0)
        objs += b.to_objects(mats, node)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    cw.export_glb(OUT)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, "cinder_side_set.blend"), compress=True)
    print(f"set: {len([o for o in objs if o.type == 'MESH'])} meshes, {tris} triangles, "
          f"{len([o for o in objs if o.type == 'EMPTY'])} lamps")


if __name__ == "__main__":
    main()
