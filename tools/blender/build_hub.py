"""Build the crew's bunker (the first hub) and its furniture kit in Blender.

Same pipeline, units and material names as the Cinder Ward build, whose Builder
and shared pieces it borrows (see the notes at the top of build_cinder_ward.py).

Run with Blender 4.2+ (or the `bpy` Python module):
    blender --background --python tools/blender/build_hub.py
    python tools/blender/build_hub.py                      # with `pip install bpy`
    ... build_hub.py -- --kit jukebox sofa                 # only those kit pieces

Reads  levels/hub_safehouse/layout.json   (Godot writes it when you save the scene)
       assets/textures/hub/*.png          (surfaces and panels, by name)
Writes assets/3d/hub/hub_safehouse_set.glb
       assets/3d/hub/kit/*.glb            each piece on its own, for reuse
       art_source/blender/hub_safehouse_set.blend

Every furniture function takes (b, x, y, z): the middle of the piece, its front
edge, and the floor under it, in metres. FURNITURE near the bottom of the file
says what stands where: move a line's numbers to move a piece.
"""
import glob
import json
import math
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw  # noqa: E402
import bpy  # noqa: E402
from build_cinder_ward import C, WHITE, X, Z, hexcol  # noqa: E402

ROOT = cw.ROOT
LAYOUT = os.path.join(ROOT, "levels", "hub_safehouse", "layout.json")
TEX_DIR = os.path.join(ROOT, "assets", "textures", "hub")
OUT_DIR = os.path.join(ROOT, "assets", "3d", "hub")
KIT_DIR = os.path.join(OUT_DIR, "kit")

BACK = 4.0    # the rooms' back wall
FRONT = -0.6  # where the building is cut open, facing the camera
cw.CHUNK = 3.0  # small mesh chunks: a room has many lamps and each mesh only takes eight


class Builder(cw.Builder):
    """The shared Builder, but long boxes (walls, floors) are cut into chunk
    lengths, so every stretch is lit by the lamps next to it."""

    def box(self, x0, x1, y0, y1, z0, z1, col, mat="lit", grime=0.08, pane=None):
        if not self.chunked or x1 - x0 <= cw.CHUNK * 1.5:
            return super().box(x0, x1, y0, y1, z0, z1, col, mat, grime, pane=pane)
        a = x0
        while a < x1 - 0.001:
            c = min(x1, (math.floor(a / cw.CHUNK + 0.001) + 1) * cw.CHUNK)
            super().box(a, c, y0, y1, z0, z1, col, mat, grime, pane=pane)
            a = c


    def to_objects(self, mats, parent=None):
        """Godot turns the "." in a node name into "_", so lamp numbers use a
        "p" for the decimal point (3p6 = 3.6); ps1_set.gd reads it back."""
        objs = super().to_objects(mats, parent)
        for o in objs:
            if o.name.startswith("lamp_"):
                o.name = o.name.replace(".", "p")
        return objs


def N(k=1.0):
    """Tint for textures that already carry their own colour (1.0 = as drawn)."""
    return (0.31 * k, 0.31 * k, 0.31 * k)


WOOD, WOOD_DK, WOOD_LT = hexcol("6b4a32"), hexcol("3f2a1e"), hexcol("8a6242")
BRASS, CREAM, RED = hexcol("9a7434"), hexcol("a89a78"), hexcol("8a2f2a")
GIRDER = hexcol("4e565c")  # painted steel: ribs, frames, the loft
STEEL = hexcol("46505e")   # the stairs' beams, lighter than the building's
EDGE = hexcol("b8862a")    # worn yellow on the edge of each step
BLACK, IRON = C["black"], C["steel_dk"]


def png_size(path):
    with open(path, "rb") as f:
        return struct.unpack(">II", f.read(24)[16:24])


def load_pieces():
    """Teach the shared Builder the hub's panels as well as the ward's."""
    cw.piece_size("crates")  # makes it read pieces.json
    for path in glob.glob(os.path.join(TEX_DIR, "*.png")):
        w, h = png_size(path)
        cw._PIECES[os.path.basename(path)[:-4]] = {"size": [w * 2, h * 2]}


# ---------------------------------------------------------------- small helpers

KIT_DEPTH = 0.0  # how far back a piece stands in the hub, while it's built on its own


def panel(b, name, cx, zb, y, w, h=None, mode="cut", col=WHITE):
    """A picture on a panel w metres wide (and h tall, or its own height). One
    picture pixel is one game pixel, like the heroes: nothing is stretched. Too
    big and it's cut (sides evenly, then the bottom); too short and it repeats."""
    pw, ph = cw.piece_size(name)
    k = cw.TEXEL_M / 2 * cw.depth_scale(y + KIT_DEPTH)  # metres per picture pixel
    nw = min(int(pw), round(w / k))
    left = round(h / k) if h else int(ph)
    if h and abs(left - ph) <= 1:
        left = int(ph)
    u, z = (int(pw) - nw) // 2, zb + (h or ph * k)
    while left > 0:
        n = min(int(ph), left)
        b.card(cx - nw * k / 2, cx + nw * k / 2, z - n * k, z, y, name, mode, col=col, src=(u, 0, u + nw, n))
        z -= n * k
        left -= n


def trim(b, name, x0, x1, z0, z1, y, col=WHITE):
    """A run of a tile-set piece at the tile set's pixel size (2 game pixels)."""
    cw.strip(b, name, x0, x1, z0, z1, y, scale=cw.depth_scale(y + KIT_DEPTH), col=col)


def slope(b, x0, x1, y0, z0, y1, z1, thick, col, mat="lit"):
    """A board leaning from (y0, z0) to (y1, z1)."""
    b.hull([(x0, y0, z0), (x1, y0, z0), (x1, y1, z1), (x0, y1, z1),
            (x0, y0, z0 + thick), (x1, y0, z0 + thick), (x1, y1, z1 + thick), (x0, y1, z1 + thick)], col, mat)


def legs(b, x0, x1, y0, y1, z0, z1, r=0.04, col=WOOD_DK):
    for lx in (x0, x1 - 2 * r):
        for ly in (y0, y1 - 2 * r):
            b.box(lx, lx + 2 * r, ly, ly + 2 * r, z0, z1, col)


def bowl(b, x, y, z, col=RED, full=True, steam=False):
    b.taper(x, y, z, z + 0.09, 0.05, 0.05, 0.11, 0.11, col)
    if full:
        b.box(x - 0.08, x + 0.08, y - 0.08, y + 0.08, z + 0.085, z + 0.1, hexcol("c9a35a"))
        b.box(x - 0.01, x + 0.06, y - 0.05, y + 0.01, z + 0.1, z + 0.115, hexcol("e8e0c8"))
        b.box(x - 0.07, x - 0.02, y - 0.01, y + 0.06, z + 0.1, z + 0.11, hexcol("4a7a3a"))


def bottle(b, x, y, z, col, h=0.26):
    b.cyl((x, y, z + h * 0.35), 0.035, h * 0.7, "z", col, 6)
    b.cyl((x, y, z + h * 0.85), 0.015, h * 0.3, "z", col, 5)


def paper_lantern(b, x, y, z, col="ff9a50", r=0.17, light=True, drop=0.5):
    """A round paper lantern whose top hangs drop metres under a beam at z."""
    c = hexcol(col)
    zc = z - drop - r
    b.box(x - 0.008, x + 0.008, y - 0.008, y + 0.008, zc + r, z, BLACK)
    dim = tuple(v * 0.72 for v in c)
    for i, (k, s) in enumerate(((-0.75, 0.62), (-0.38, 0.92), (0.0, 1.0), (0.38, 0.92), (0.75, 0.62))):
        b.cyl((x, y, zc + k * r * 1.15), r * s, r * 0.46, "z", c if i % 2 == 0 else dim, 10, "neon")
    b.cyl((x, y, zc + r * 1.15), r * 0.45, 0.05, "z", BLACK, 8)
    b.cyl((x, y, zc - r * 1.15), r * 0.45, 0.05, "z", BLACK, 8)
    if light:
        b.lamp(x, y - 0.5, zc - 0.1, col, 6.5, 1.7)


def cage_bulb(b, x, y, z, drop=0.6, col="ffc46b", rng=5.0, energy=1.2):
    """A bare work lamp in an enamel shade."""
    b.box(x - 0.01, x + 0.01, y - 0.01, y + 0.01, z - drop, z, BLACK)
    b.taper(x, y, z - drop - 0.14, z - drop, 0.24, 0.24, 0.06, 0.06, hexcol("2f4a3e"))
    b.taper(x, y, z - drop - 0.2, z - drop - 0.13, 0.06, 0.06, 0.09, 0.09, hexcol(col), "neon")
    b.lamp(x, y - 0.5, z - drop - 0.4, col, rng, energy)


def cable(b, pts, r=0.02, col=BLACK):
    for (x0, y0, z0), (x1, y1, z1) in zip(pts, pts[1:]):
        b.hull([(x0, y0 - r, z0 - r), (x1, y1 - r, z1 - r), (x1, y1 + r, z1 - r), (x0, y0 + r, z0 - r),
                (x0, y0 - r, z0 + r), (x1, y1 - r, z1 + r), (x1, y1 + r, z1 + r), (x0, y0 + r, z0 + r)], col)


def sagging(b, x0, x1, y, z, sag, n=8, r=0.015, col=BLACK):
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append((x0 + (x1 - x0) * t, y, z - sag * 4 * t * (1 - t)))
    cable(b, pts, r, col)
    return pts


# ---------------------------------------------------------------- noodle bar

def noodle_counter(b, x, y, z, w=5.0):
    """The bar: plank front, thick worktop, raised serving shelf, bowls, a till."""
    x0, x1 = x - w / 2, x + w / 2
    b.box(x0, x1, y, y + 0.7, z, z + 0.94, N(0.9), "tex_planks_dark")
    b.box(x0, x1, y - 0.03, y, z, z + 0.14, WOOD_DK)                      # kick board
    n = int(w / 0.62)
    for i in range(n + 1):                                                 # battens
        bx = x0 + i * (w - 0.07) / n
        b.box(bx, bx + 0.07, y - 0.035, y, z + 0.14, z + 0.9, WOOD)
    b.box(x0 - 0.08, x1 + 0.08, y - 0.14, y + 0.74, z + 0.94, z + 1.02, N(1.35), "tex_planks")
    b.box(x0 - 0.08, x1 + 0.08, y - 0.16, y - 0.14, z + 0.95, z + 1.01, WOOD_LT)
    b.box(x0, x1, y + 0.5, y + 0.74, z + 1.02, z + 1.2, WOOD)              # serving shelf
    b.box(x0 - 0.03, x1 + 0.03, y + 0.46, y + 0.78, z + 1.2, z + 1.24, WOOD_LT)
    b.box(x0 + 0.2, x1 - 0.2, y - 0.05, y - 0.04, z + 0.86, z + 0.89, C["n_orange"], "neon")  # strip under the top
    for dx, c in ((-1.9, RED), (-0.62, hexcol("2f5a7a")), (0.75, RED)):
        bowl(b, x + dx, y + 0.14, z + 1.02, c)
        for k in (0.13, 0.16):                                             # chopsticks
            b.box(x + dx + k, x + dx + k + 0.012, y - 0.02, y + 0.26, z + 1.02, z + 1.035, WOOD_LT)
    for i in range(3):                                                     # stacked clean bowls
        bowl(b, x - 1.25, y + 0.62, z + 1.24 + i * 0.05, CREAM, full=False)
    for i, c in enumerate(("6a2018", "2a2018", "8a6a20")):                 # sauces
        bottle(b, x + 0.12 + i * 0.1, y + 0.34, z + 1.02, hexcol(c), 0.22)
    b.cyl((x + 0.55, y + 0.36, z + 1.1), 0.05, 0.16, "z", WOOD, 7)         # chopstick pot
    for k in (-0.02, 0.0, 0.025):
        b.box(x + 0.55 + k, x + 0.562 + k, y + 0.35, y + 0.36, z + 1.15, z + 1.32, WOOD_LT)
    # till
    tx = x + 1.95
    b.box(tx - 0.2, tx + 0.2, y + 0.12, y + 0.46, z + 1.02, z + 1.16, C["teal_grey"])
    slope(b, tx - 0.18, tx + 0.18, y + 0.14, z + 1.16, y + 0.4, z + 1.28, 0.03, C["steel"])
    b.box(tx - 0.12, tx + 0.12, y + 0.4, y + 0.43, z + 1.28, z + 1.42, BLACK)
    b.box(tx - 0.1, tx + 0.1, y + 0.39, y + 0.4, z + 1.31, z + 1.39, C["n_green"], "neon")
    b.lamp(x - 1.2, y - 0.4, z + 0.55, "ff8a3a", 3.0, 0.6)


def bar_stool(b, x, y, z):
    b.cyl((x, y + 0.2, z + 0.02), 0.19, 0.04, "z", IRON, 10)
    b.cyl((x, y + 0.2, z + 0.33), 0.035, 0.6, "z", C["steel"], 7)
    b.cyl((x, y + 0.2, z + 0.24), 0.13, 0.025, "z", C["steel"], 10)
    b.cyl((x, y + 0.2, z + 0.65), 0.2, 0.05, "z", BRASS, 12)
    b.cyl((x, y + 0.2, z + 0.7), 0.19, 0.07, "z", RED, 12)


def stove_range(b, x, y, z):
    """Three burners, two stock pots, a wok, an extractor hood and hanging ladles."""
    x0, x1 = x - 1.2, x + 1.2
    b.box(x0, x1, y, y + 0.75, z + 0.08, z + 0.86, N(0.85), "tex_steel")
    b.box(x0 - 0.02, x1 + 0.02, y - 0.03, y + 0.77, z + 0.86, z + 0.92, N(1.15), "tex_steel")
    for i in range(3):
        cx = x0 + 0.4 + i * 0.8
        b.box(cx - 0.3, cx + 0.3, y - 0.02, y, z + 0.18, z + 0.62, IRON)
        b.box(cx - 0.22, cx + 0.22, y - 0.03, y - 0.02, z + 0.26, z + 0.46, hexcol("c94a18"), "neon")
        b.box(cx - 0.24, cx + 0.24, y - 0.07, y - 0.04, z + 0.54, z + 0.57, C["steel"])
        for k in (-0.15, 0.0, 0.15):
            b.cyl((cx + k, y - 0.03, z + 0.75), 0.03, 0.04, "y", BLACK, 7)
        b.cyl((cx, y + 0.36, z + 0.935), 0.2, 0.03, "z", BLACK, 10)
        b.cyl((cx, y + 0.36, z + 0.955), 0.14, 0.02, "z", C["n_orange"], 10, "neon")
    for cx, r, h, c in ((x0 + 0.4, 0.25, 0.46, C["steel"]), (x0 + 1.2, 0.22, 0.36, hexcol("70604e"))):
        b.cyl((cx, y + 0.36, z + 0.97 + h / 2), r, h, "z", c, 12)
        b.cyl((cx, y + 0.36, z + 0.97 + h), r + 0.02, 0.03, "z", c, 12)
        b.cyl((cx, y + 0.36, z + 1.0 + h), r * 0.86, 0.03, "z", hexcol("c08a40"), 12)
        for s in (-1, 1):
            b.box(cx + s * (r + 0.04) - 0.03, cx + s * (r + 0.04) + 0.03, y + 0.3, y + 0.42, z + 0.9 + h, z + 0.93 + h, IRON)
    cx = x0 + 2.0
    b.taper(cx, y + 0.36, z + 0.96, z + 1.1, 0.1, 0.1, 0.3, 0.26, IRON)
    b.box(cx + 0.28, cx + 0.62, y + 0.33, y + 0.38, z + 1.06, z + 1.1, WOOD)
    # hood and flue
    b.taper(x, y + 0.4, z + 2.15, z + 2.6, 1.3, 0.5, 0.5, 0.25, C["steel"])
    b.box(x - 1.32, x + 1.32, y - 0.12, y + 0.92, z + 2.05, z + 2.15, N(1.0), "tex_steel")
    b.box(x - 0.3, x + 0.3, y + 0.25, y + 0.75, z + 2.6, z + 4.2, N(0.7), "tex_steel")
    b.box(x - 1.0, x + 1.0, y - 0.13, y - 0.12, z + 2.08, z + 2.12, C["n_warm"], "neon")
    for i in range(5):                                                     # ladles and a sieve on hooks
        lx = x - 0.9 + i * 0.36
        b.box(lx, lx + 0.02, y - 0.1, y - 0.08, z + 1.68, z + 2.05, C["steel"])
        b.cyl((lx + 0.01, y - 0.09, z + 1.66), 0.05, 0.06, "z", C["steel"], 7)
    b.lamp(x, y - 0.5, z + 1.5, "ffb070", 4.5, 1.3)


def drinks_fridge(b, x, y, z):
    b.box(x - 0.5, x + 0.5, y, y + 0.7, z, z + 1.95, RED)
    b.box(x - 0.52, x + 0.52, y - 0.02, y + 0.72, z + 1.95, z + 2.25, hexcol("5a1f1c"))
    b.box(x - 0.42, x + 0.42, y - 0.03, y - 0.02, z + 2.02, z + 2.18, C["n_warm"], "neon")
    panel(b, "shelf_bottles", x, z + 0.2, y - 0.015, 0.84, 1.62, "glow", col=(0.75, 0.85, 0.85))
    for ex in (x - 0.45, x + 0.42):
        b.box(ex, ex + 0.04, y - 0.05, y, z + 0.15, z + 1.88, C["steel"])
    b.box(x + 0.34, x + 0.37, y - 0.1, y - 0.06, z + 0.8, z + 1.3, C["steel"])
    b.lamp(x, y - 0.6, z + 1.1, "a8e8ff", 2.8, 0.7)


def goods_shelf(b, x, y, z, name="shelf_noodles", w=1.0, h=2.1):
    """An open shelf: the picture sits at the back of a real frame with real tins in front."""
    b.box(x - w / 2, x + w / 2, y + 0.1, y + 0.36, z, z + h, WOOD_DK)
    panel(b, name, x, z + 0.04, y + 0.09, w - 0.08, h - 0.08, col=(0.75, 0.75, 0.78))
    for ex in (x - w / 2, x + w / 2 - 0.05):
        b.box(ex, ex + 0.05, y, y + 0.36, z, z + h + 0.05, WOOD)
    b.box(x - w / 2 - 0.03, x + w / 2 + 0.03, y - 0.02, y + 0.38, z + h, z + h + 0.06, WOOD_LT)
    for i in range(3):
        c = (hexcol("8a5a2a"), hexcol("5a6a7a"), hexcol("7a2f2a"))[i]
        b.box(x - w / 2 + 0.1 + i * 0.28, x - w / 2 + 0.3 + i * 0.28, y + 0.06, y + 0.3, z + h + 0.06, z + h + 0.2 + 0.05 * (i % 2), c)


def noodle_crate(b, x, y, z, w=0.7, h=0.42, col=WOOD):
    """A slatted produce crate."""
    b.box(x - w / 2 + 0.03, x + w / 2 - 0.03, y + 0.03, y + 0.47, z, z + h - 0.06, BLACK)
    for i in range(3):
        sz = z + 0.02 + i * h / 3
        b.box(x - w / 2, x + w / 2, y, y + 0.02, sz, sz + h / 3 - 0.04, col)
    for ex in (x - w / 2, x + w / 2 - 0.05):
        b.box(ex, ex + 0.05, y - 0.015, y + 0.5, z, z + h, WOOD_LT)


# ---------------------------------------------------------------- operations: missions, saves, gear

def holo_table(b, x, y, z):
    """The planning table: Neo-Kurokawa in amber light, the Archon Spire in the middle."""
    b.cyl((x, y + 0.7, z + 0.08), 0.52, 0.16, "z", IRON, 12)
    b.cyl((x, y + 0.7, z + 0.42), 0.3, 0.6, "z", C["steel_dk"], 10)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        b.box(x + math.cos(a) * 0.36 - 0.05, x + math.cos(a) * 0.36 + 0.05, y + 0.7 + math.sin(a) * 0.36 - 0.05,
              y + 0.7 + math.sin(a) * 0.36 + 0.05, z + 0.1, z + 0.72, C["steel"])
    b.cyl((x, y + 0.7, z + 0.78), 0.86, 0.16, "z", C["steel"], 14)
    b.cyl((x, y + 0.7, z + 0.87), 0.78, 0.04, "z", BLACK, 14)
    b.cyl((x, y + 0.7, z + 0.895), 0.66, 0.02, "z", hexcol("c05a14"), 14, "neon")
    for i in range(7):                                                     # buttons on the rim
        a = -math.pi / 2 + (i - 3) * 0.2
        bx, by = x + math.cos(a) * 0.86, y + 0.7 + math.sin(a) * 0.86
        c = (C["n_orange"], C["n_cyan"], C["n_warm"])[i % 3]
        b.box(bx - 0.03, bx + 0.03, by - 0.015, by + 0.02, z + 0.76, z + 0.82, c, "neon")
    b.rng.seed(41)
    amber, dim = hexcol("ff9a2e"), hexcol("a85012")
    for i in range(-4, 5):
        for j in range(-3, 4):
            px, py = x + i * 0.13, y + 0.7 + j * 0.13
            if math.hypot(i * 0.13, j * 0.13) > 0.56 or (i == 0 and j == 0):
                continue
            h = b.rng.uniform(0.06, 0.34) * (1.25 - math.hypot(i, j) / 6)
            b.box(px - 0.045, px + 0.045, py - 0.045, py + 0.045, z + 0.95, z + 0.95 + h, amber if (i + j) % 2 else dim, "neon")
    b.taper(x, y + 0.7, z + 0.95, z + 1.75, 0.07, 0.07, 0.012, 0.012, hexcol("ffd890"), "neon")
    b.lamp(x, y - 0.6, z + 1.3, "ff9a2e", 5.0, 1.2)


def mission_board(b, x, y, z):
    """Cork board on the wall: the city map, pinned notes and red string, two clip lamps."""
    b.box(x - 1.48, x + 1.48, y + 0.02, y + 0.1, z, z + 1.88, WOOD_DK)
    panel(b, "mission_wall", x, z + 0.04, y + 0.01, 2.8, 1.8, col=(0.58, 0.58, 0.62))
    for sx in (-0.8, 0.8):
        b.box(x + sx - 0.02, x + sx + 0.02, y - 0.3, y + 0.05, z + 1.98, z + 2.02, IRON)
        slope(b, x + sx - 0.16, x + sx + 0.16, y - 0.36, z + 1.86, y - 0.16, z + 2.0, 0.04, hexcol("2f4a3e"))
        b.box(x + sx - 0.1, x + sx + 0.1, y - 0.33, y - 0.22, z + 1.85, z + 1.88, C["n_warm"], "neon")
    b.lamp(x, y - 1.6, z + 1.9, "ffc890", 4.0, 0.6)


def comms_rig(b, x, y, z):
    """Lantern's line in: stacked monitors, a receiver, dishes of cable, a warm signal lamp."""
    b.box(x - 0.95, x + 0.95, y + 0.1, y + 0.7, z + 0.68, z + 0.74, WOOD)
    legs(b, x - 0.93, x + 0.93, y + 0.12, y + 0.68, z, z + 0.68, 0.035, IRON)
    monitor(b, x - 0.42, y + 0.15, z + 0.74, "screen_comms", 0.92)
    monitor(b, x + 0.5, y + 0.2, z + 0.74, "screen_map", 0.66)
    monitor(b, x + 0.42, y + 0.25, z + 1.3, "screen_text", 0.6)
    b.box(x - 0.8, x - 0.1, y + 0.2, y + 0.6, z + 1.52, z + 1.74, C["steel_dk"])   # receiver
    for i in range(5):
        b.cyl((x - 0.7 + i * 0.12, y + 0.19, z + 1.63), 0.035, 0.03, "y", (BRASS, C["steel"])[i % 2], 7)
    b.box(x - 0.68, x - 0.22, y + 0.18, y + 0.2, z + 1.68, z + 1.71, C["n_orange"], "neon")
    b.box(x - 0.76, x - 0.74, y + 0.4, y + 0.42, z + 1.74, z + 2.5, C["steel"])    # antennae
    slope(b, x - 0.2, x - 0.18, y + 0.4, z + 1.74, y + 0.6, z + 2.3, 0.02, C["steel"])
    b.box(x - 0.35, x + 0.3, y - 0.02, y + 0.14, z + 0.74, z + 0.77, C["steel_dk"])   # keyboard
    for i in range(3):
        b.box(x - 0.32, x + 0.27, y + i * 0.045, y + 0.03 + i * 0.045, z + 0.77, z + 0.785, CREAM)
    cable(b, [(x + 0.8, y + 0.6, z + 0.7), (x + 0.92, y + 0.7, z + 0.2), (x + 1.15, y + 0.72, z + 0.03), (x + 1.9, y + 0.72, z + 0.03)])
    b.lamp(x - 0.4, y - 0.5, z + 1.1, "ff9a40", 3.2, 0.9)


def monitor(b, x, y, z, screen, w=0.7):
    """A fat CRT with its picture set into the bezel."""
    h = w * 0.76
    b.box(x - w / 2, x + w / 2, y, y + 0.18, z + 0.03, z + h, hexcol("6a6658"))
    b.taper(x, y + 0.36, z + 0.08, z + h - 0.06, w * 0.42, 0.2, w * 0.34, 0.18, hexcol("4a473e"))
    b.box(x - w / 2 + 0.04, x + w / 2 - 0.04, y - 0.012, y, z + 0.09, z + h - 0.04, BLACK)
    panel(b, screen, x, z + 0.115, y - 0.02, w - 0.13, h - 0.18, "glow")
    b.box(x + w / 2 - 0.1, x + w / 2 - 0.07, y - 0.015, y, z + 0.05, z + 0.075, C["n_green"], "neon")
    b.box(x - w * 0.3, x + w * 0.3, y + 0.04, y + 0.3, z, z + 0.03, IRON)


def server_rack(b, x, y, z):
    b.box(x - 0.42, x + 0.42, y, y + 0.7, z + 0.06, z + 2.0, C["navy"])
    b.box(x - 0.46, x + 0.46, y - 0.03, y + 0.72, z + 2.0, z + 2.06, IRON)
    b.box(x - 0.46, x + 0.46, y - 0.03, y + 0.72, z, z + 0.06, IRON)
    panel(b, "server_face", x, z + 0.12, y - 0.015, 0.92, 1.8, "glow", col=(0.85, 0.85, 0.9))
    for ex in (x - 0.45, x + 0.4):
        b.box(ex, ex + 0.05, y - 0.05, y, z + 0.06, z + 2.0, C["steel"])
    for k in (-0.2, 0.0, 0.2):
        cable(b, [(x + k, y + 0.4, z + 2.05), (x + k * 1.4, y + 0.5, z + 2.5), (x + k * 2.2, y + 0.6, z + 3.4)], 0.025)


def save_terminal(b, x, y, z):
    """A Beacon relay node: where the crew will save. Cyan crystal in an open steel ring."""
    b.cyl((x, y + 0.4, z + 0.06), 0.42, 0.12, "z", IRON, 12)
    b.cyl((x, y + 0.4, z + 0.14), 0.34, 0.05, "z", C["n_cyan"], 12, "neon")
    b.taper(x, y + 0.4, z + 0.15, z + 0.85, 0.24, 0.24, 0.16, 0.16, C["steel_dk"])
    slope(b, x - 0.22, x + 0.22, y + 0.06, z + 0.8, y + 0.34, z + 1.0, 0.05, C["steel"])
    slope(b, x - 0.17, x + 0.17, y + 0.09, z + 0.855, y + 0.3, z + 1.005, 0.01, C["n_cyan"], "neon")
    for s in (-1, 1):
        b.hull([(x + s * 0.2 - 0.04, y + 0.36, z + 0.8), (x + s * 0.2 + 0.04, y + 0.36, z + 0.8), (x + s * 0.2 + 0.04, y + 0.46, z + 0.8), (x + s * 0.2 - 0.04, y + 0.46, z + 0.8),
                (x + s * 0.34 - 0.04, y + 0.36, z + 1.35), (x + s * 0.34 + 0.04, y + 0.36, z + 1.35), (x + s * 0.34 + 0.04, y + 0.46, z + 1.35), (x + s * 0.34 - 0.04, y + 0.46, z + 1.35)], C["steel"])
        b.hull([(x + s * 0.34 - 0.04, y + 0.36, z + 1.35), (x + s * 0.34 + 0.04, y + 0.36, z + 1.35), (x + s * 0.34 + 0.04, y + 0.46, z + 1.35), (x + s * 0.34 - 0.04, y + 0.46, z + 1.35),
                (x + s * 0.16 - 0.04, y + 0.36, z + 1.8), (x + s * 0.16 + 0.04, y + 0.36, z + 1.8), (x + s * 0.16 + 0.04, y + 0.46, z + 1.8), (x + s * 0.16 - 0.04, y + 0.46, z + 1.8)], C["steel"])
    b.gem((x, y + 0.41, z + 1.4), 0.13, 0.26, C["n_cyan"])
    b.gem((x, y + 0.39, z + 1.4), 0.06, 0.32, C["n_white"])
    b.lamp(x, y - 0.3, z + 1.3, "3ff0ff", 3.6, 1.2)


def weapon_rack(b, x, y, z):
    """Pegged wall rack: katana, short blade, bow staff, gauntlets, a strip light over it."""
    b.box(x - 1.0, x + 1.0, y + 0.06, y + 0.14, z + 0.55, z + 2.1, N(0.8), "tex_planks_dark")
    b.box(x - 1.04, x + 1.04, y, y + 0.16, z + 2.1, z + 2.18, WOOD_LT)
    b.box(x - 1.04, x + 1.04, y - 0.12, y + 0.16, z + 0.5, z + 0.58, WOOD_LT)
    b.box(x - 0.8, x + 0.8, y - 0.06, y - 0.03, z + 2.03, z + 2.07, C["n_warm"], "neon")
    for i, (L, scab, wrap) in enumerate(((1.45, hexcol("2a2230"), RED), (1.25, hexcol("3a2050"), hexcol("a85a80")), (1.0, hexcol("1f3a34"), CREAM))):
        zz = z + 1.8 - i * 0.26
        x0 = x - 0.8
        b.box(x0, x0 + 0.3, y - 0.02, y + 0.02, zz - 0.02, zz + 0.02, wrap)
        b.cyl((x0 + 0.32, y, zz), 0.05, 0.02, "x", BRASS, 8)
        b.hull([(x0 + 0.33, y - 0.02, zz - 0.025), (x0 + L, y - 0.02, zz + 0.045), (x0 + L, y + 0.02, zz + 0.045), (x0 + 0.33, y + 0.02, zz - 0.025),
                (x0 + 0.33, y - 0.02, zz + 0.025), (x0 + L, y - 0.02, zz + 0.085), (x0 + L, y + 0.02, zz + 0.085), (x0 + 0.33, y + 0.02, zz + 0.025)], scab)
        for px in (x0 + 0.5, x0 + L - 0.18):
            b.box(px, px + 0.04, y - 0.06, y + 0.08, zz - 0.07, zz - 0.02, WOOD_LT)
    b.box(x + 0.84, x + 0.88, y - 0.03, y + 0.01, z + 0.58, z + 2.0, WOOD)         # practice staff
    for i in range(3):                                                             # armour bits on the ledge
        gx = x - 0.7 + i * 0.45
        b.taper(gx, y + 0.0, z + 0.58, z + 0.8, 0.1, 0.07, 0.13, 0.08, (C["steel"], IRON, hexcol("5a4a3a"))[i])
        b.box(gx - 0.1, gx + 0.1, y - 0.09, y - 0.08, z + 0.72, z + 0.75, BRASS)
    b.lamp(x, y - 0.6, z + 1.7, "ffcf90", 3.0, 0.8)


def workbench(b, x, y, z):
    """Where gear gets fixed: vice, lamp, half a drone, tools on pegboard, drawers."""
    x0, x1 = x - 1.0, x + 1.0
    b.box(x0, x1, y, y + 0.75, z + 0.82, z + 0.92, N(1.1), "tex_planks")
    legs(b, x0 + 0.03, x1 - 0.03, y + 0.05, y + 0.72, z, z + 0.82, 0.05)
    b.box(x + 0.2, x + 0.92, y + 0.04, y + 0.7, z + 0.2, z + 0.82, hexcol("7a2f24"))
    for i in range(3):
        b.box(x + 0.24, x + 0.88, y + 0.02, y + 0.04, z + 0.24 + i * 0.2, z + 0.4 + i * 0.2, hexcol("9a4030"))
        b.box(x + 0.44, x + 0.68, y - 0.01, y + 0.02, z + 0.34 + i * 0.2, z + 0.36 + i * 0.2, C["steel"])
    b.box(x0, x1, y + 0.7, y + 0.75, z + 0.92, z + 1.95, hexcol("4a4436"))
    for i, h in enumerate((0.4, 0.32, 0.46, 0.28, 0.38, 0.34)):
        tx = x0 + 0.2 + i * 0.3
        b.box(tx, tx + 0.035, y + 0.66, y + 0.7, z + 1.8 - h, z + 1.8, (WOOD_LT, RED, hexcol("c9a640"))[i % 3])
        b.box(tx - 0.045, tx + 0.08, y + 0.65, y + 0.7, z + 1.72 - h, z + 1.82 - h, C["steel"])
    b.box(x0 + 0.1, x0 + 0.36, y + 0.0, y + 0.22, z + 0.92, z + 1.06, hexcol("2f5a7a"))  # vice
    b.box(x0 + 0.13, x0 + 0.33, y - 0.05, y + 0.06, z + 1.04, z + 1.12, C["steel"])
    b.cyl((x0 + 0.23, y - 0.08, z + 0.99), 0.02, 0.22, "y", C["steel"], 6)
    b.taper(x + 0.05, y + 0.32, z + 0.92, z + 1.12, 0.2, 0.15, 0.13, 0.1, C["navy"])     # the drone
    b.cyl((x + 0.05, y + 0.18, z + 1.02), 0.05, 0.05, "y", hexcol("a02a24"), 8, "neon")
    for s in (-1, 1):
        b.box(x + 0.05 + s * 0.26 - 0.1, x + 0.05 + s * 0.26 + 0.1, y + 0.28, y + 0.34, z + 1.06, z + 1.09, C["steel"])
    lx = x1 - 0.25                                                                        # anglepoise
    b.cyl((lx, y + 0.5, z + 0.94), 0.1, 0.04, "z", IRON, 8)
    cable(b, [(lx, y + 0.5, z + 0.95), (lx + 0.12, y + 0.5, z + 1.35), (lx - 0.15, y + 0.35, z + 1.6)], 0.018, C["steel"])
    b.taper(lx - 0.2, y + 0.3, z + 1.46, z + 1.6, 0.13, 0.13, 0.05, 0.05, hexcol("c9a640"))
    b.taper(lx - 0.2, y + 0.3, z + 1.42, z + 1.47, 0.07, 0.07, 0.09, 0.09, C["n_warm"], "neon")
    b.lamp(lx - 0.25, y, z + 1.3, "ffd9a0", 3.0, 1.0)


# ---------------------------------------------------------------- lounge

def sofa(b, x, y, z):
    L = "tex_leather"
    b.box(x - 1.05, x + 1.05, y + 0.1, y + 0.9, z + 0.1, z + 0.34, N(0.8), L)
    for i in range(2):
        cx = x - 0.48 + i * 0.96
        b.box(cx - 0.46, cx + 0.46, y, y + 0.72, z + 0.34, z + 0.5, N(1.15 - 0.12 * i), L)
        b.hull([(cx - 0.46, y + 0.62, z + 0.5), (cx + 0.46, y + 0.62, z + 0.5), (cx + 0.46, y + 0.9, z + 0.5), (cx - 0.46, y + 0.9, z + 0.5),
                (cx - 0.44, y + 0.78, z + 0.98), (cx + 0.44, y + 0.78, z + 0.98), (cx + 0.44, y + 0.98, z + 0.98), (cx - 0.44, y + 0.98, z + 0.98)], N(1.0), L)
    for s in (-1, 1):
        b.box(x + s * 1.1 - 0.13, x + s * 1.1 + 0.13, y - 0.02, y + 0.95, z + 0.08, z + 0.64, N(0.95), L)
        b.box(x + s * 1.1 - 0.15, x + s * 1.1 + 0.15, y - 0.04, y + 0.95, z + 0.64, z + 0.7, N(1.2), L)
        b.box(x + s * 1.0 - 0.05, x + s * 1.0 + 0.05, y + 0.08, y + 0.18, z, z + 0.1, WOOD_DK)
    b.box(x - 0.95, x - 0.35, y - 0.03, y + 0.75, z + 0.5, z + 0.53, N(1.1), "tex_quilt")   # thrown blanket
    b.box(x - 0.95, x - 0.35, y - 0.04, y - 0.01, z + 0.16, z + 0.53, N(1.1), "tex_quilt")
    b.hull([(x + 0.5, y + 0.4, z + 0.5), (x + 0.9, y + 0.4, z + 0.5), (x + 0.9, y + 0.55, z + 0.5), (x + 0.5, y + 0.55, z + 0.5),
            (x + 0.55, y + 0.55, z + 0.86), (x + 0.93, y + 0.55, z + 0.82), (x + 0.93, y + 0.72, z + 0.82), (x + 0.55, y + 0.72, z + 0.86)], hexcol("a85a80"))


def low_table(b, x, y, z):
    """A kettle, two cups, a dropped hand of cards, and somebody's noodles."""
    b.box(x - 0.62, x + 0.62, y, y + 0.6, z + 0.34, z + 0.4, N(1.3), "tex_planks")
    legs(b, x - 0.58, x + 0.58, y + 0.04, y + 0.56, z, z + 0.34, 0.035)
    bowl(b, x - 0.38, y + 0.22, z + 0.4, hexcol("2f5a7a"))
    b.cyl((x + 0.05, y + 0.3, z + 0.48), 0.09, 0.14, "z", IRON, 8)
    b.box(x + 0.12, x + 0.2, y + 0.28, y + 0.32, z + 0.5, z + 0.54, IRON)
    b.cyl((x + 0.05, y + 0.3, z + 0.57), 0.02, 0.05, "z", BRASS, 6)
    for dx in (0.3, 0.44):
        b.cyl((x + dx, y + 0.2, z + 0.44), 0.035, 0.08, "z", CREAM, 7)
    for i in range(4):
        b.box(x - 0.18 + i * 0.05, x - 0.11 + i * 0.05, y + 0.06 + i * 0.01, y + 0.15 + i * 0.01, z + 0.4, z + 0.405 + i * 0.003, WHITE if i % 2 else RED)


def tv_stack(b, x, y, z):
    """Three salvaged sets on a crate; one of them only gets static."""
    noodle_crate(b, x, y + 0.02, z, 1.15, 0.42)
    monitor(b, x - 0.12, y, z + 0.42, "screen_text", 0.86)
    monitor(b, x - 0.2, y + 0.05, z + 1.08, "screen_static", 0.6)
    b.box(x + 0.36, x + 0.58, y + 0.08, y + 0.4, z + 0.42, z + 0.52, BLACK)
    b.box(x + 0.3, x + 0.31, y + 0.2, y + 0.21, z + 1.5, z + 1.95, C["steel"])
    slope(b, x - 0.32, x - 0.31, y + 0.2, z + 1.52, y + 0.4, z + 1.95, 0.012, C["steel"])
    b.lamp(x - 0.1, y - 0.5, z + 0.9, "8fd8ff", 2.6, 0.7)


def jukebox(b, x, y, z):
    """Plays the music discs you find. An arched cabinet wrapped in light tubes."""
    b.box(x - 0.46, x + 0.46, y, y + 0.6, z + 0.08, z + 1.08, hexcol("4a1f22"))
    b.box(x - 0.5, x + 0.5, y - 0.04, y + 0.62, z, z + 0.1, BRASS)
    n = 8
    for i in range(n):                                                     # the arch, in slices
        a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
        xa, za, xb, zb = math.cos(a0) * 0.46, math.sin(a0) * 0.46, math.cos(a1) * 0.46, math.sin(a1) * 0.46
        b.hull([(x + xb, y, z + 1.07), (x + xa, y, z + 1.07), (x + xa, y + 0.6, z + 1.07), (x + xb, y + 0.6, z + 1.07),
                (x + xb, y, z + 1.08 + zb), (x + xa, y, z + 1.08 + za), (x + xa, y + 0.6, z + 1.08 + za), (x + xb, y + 0.6, z + 1.08 + zb)], hexcol("4a1f22"))
        c = (C["n_orange"], C["n_pink"], C["n_warm"], C["n_cyan"])[i % 4]
        ro = 0.5
        xa2, za2, xb2, zb2 = math.cos(a0) * ro, math.sin(a0) * ro, math.cos(a1) * ro, math.sin(a1) * ro
        b.hull([(x + xb, y - 0.05, z + 1.08 + zb), (x + xa, y - 0.05, z + 1.08 + za), (x + xa, y + 0.02, z + 1.08 + za), (x + xb, y + 0.02, z + 1.08 + zb),
                (x + xb2, y - 0.05, z + 1.08 + zb2), (x + xa2, y - 0.05, z + 1.08 + za2), (x + xa2, y + 0.02, z + 1.08 + za2), (x + xb2, y + 0.02, z + 1.08 + zb2)], c, "neon")
    for s in (-1, 1):
        for i, c in enumerate((C["n_orange"], C["n_pink"], C["n_warm"])):
            b.box(x + s * 0.48 - 0.025, x + s * 0.48 + 0.025, y - 0.05, y + 0.02, z + 0.12 + i * 0.32, z + 0.42 + i * 0.32, c, "neon")
    panel(b, "jukebox_face", x, z + 0.14, y - 0.02, 0.82, 1.3, "glow")
    b.lamp(x, y - 0.6, z + 1.0, "ff7ab0", 3.4, 1.0)


def vending_machine(b, x, y, z):
    b.box(x - 0.52, x + 0.52, y, y + 0.75, z + 0.06, z + 1.98, hexcol("2a5068"))
    b.box(x - 0.54, x + 0.54, y - 0.02, y + 0.77, z + 1.98, z + 2.05, IRON)
    panel(b, "vending_face", x, z + 0.08, y - 0.015, 1.0, 1.86, "glow", col=(0.8, 0.8, 0.8))
    for s in (-0.42, 0.42):
        b.box(x + s - 0.05, x + s + 0.05, y + 0.05, y + 0.7, z, z + 0.06, BLACK)
    b.lamp(x, y - 0.6, z + 1.2, "bfe8ff", 3.4, 1.0)


# ---------------------------------------------------------------- bunk room

def bunk_bed(b, x, y, z):
    """Two bunks and a ladder. Rest here."""
    x0, x1 = x - 1.05, x + 1.05
    for px in (x0, x1 - 0.08):
        for py in (y, y + 0.9):
            b.box(px, px + 0.08, py, py + 0.08, z, z + 1.95, IRON)
        b.box(px, px + 0.08, y, y + 0.98, z + 1.9, z + 1.96, IRON)
    for i, zz in enumerate((0.36, 1.26)):
        b.box(x0, x1, y, y + 0.98, z + zz, z + zz + 0.08, IRON)
        b.box(x0 + 0.06, x1 - 0.06, y + 0.02, y + 0.94, z + zz + 0.08, z + zz + 0.24, CREAM)
        b.box(x0 + 0.62, x1 - 0.05, y - 0.02, y + 0.95, z + zz + 0.2, z + zz + 0.29, N(1.1 - 0.15 * i), "tex_quilt")
        b.box(x0 + 0.62, x1 - 0.05, y - 0.03, y, z + zz - 0.02 - 0.12 * i, z + zz + 0.29, N(1.0 - 0.15 * i), "tex_quilt")
        b.taper(x0 + 0.34, y + 0.45, z + zz + 0.24, z + zz + 0.36, 0.22, 0.3, 0.17, 0.24, hexcol("b8b0a0"))
    for lx in (x1 - 0.52, x1 - 0.18):
        b.box(lx, lx + 0.04, y - 0.08, y - 0.04, z, z + 1.6, C["steel"])
    for i in range(5):
        b.box(x1 - 0.5, x1 - 0.16, y - 0.08, y - 0.05, z + 0.25 + i * 0.28, z + 0.29 + i * 0.28, C["steel"])
    b.box(x0 + 0.1, x0 + 0.8, y + 0.1, y + 0.6, z, z + 0.28, hexcol("5a4632"))      # box under the bed
    b.box(x0 + 0.32, x0 + 0.58, y + 0.08, y + 0.1, z + 0.12, z + 0.18, BRASS)


def lockers(b, x, y, z, colours=("7a3a20", "7a3a58", "3a3a42", "2a5a78")):
    """One per crew member, in their colour: Renji, Sakura, Kuro, Volt."""
    n = len(colours)
    for i, c in enumerate(colours):
        x0 = x + (i - n / 2) * 0.46
        col = hexcol(c)
        b.box(x0 + 0.01, x0 + 0.45, y, y + 0.5, z + 0.06, z + 1.85, col)
        b.box(x0 + 0.04, x0 + 0.42, y - 0.02, y, z + 0.1, z + 1.8, tuple(v * 1.2 for v in col))
        for k in range(4):
            b.box(x0 + 0.12, x0 + 0.34, y - 0.03, y - 0.02, z + 1.52 + k * 0.05, z + 1.54 + k * 0.05, BLACK)
        b.box(x0 + 0.34, x0 + 0.38, y - 0.06, y - 0.02, z + 0.86, z + 1.02, C["steel"])
        b.box(x0 + 0.12, x0 + 0.26, y - 0.027, y - 0.02, z + 1.28, z + 1.4, CREAM)
    b.box(x - n * 0.23, x + n * 0.23, y - 0.02, y + 0.52, z + 1.85, z + 1.92, IRON)
    b.box(x - n * 0.23, x + n * 0.23, y, y + 0.5, z, z + 0.06, BLACK)
    b.taper(x - 0.5, y + 0.25, z + 1.92, z + 2.16, 0.24, 0.17, 0.2, 0.13, hexcol("5a4a32"))   # kit bag
    b.taper(x + 0.45, y + 0.25, z + 1.92, z + 2.1, 0.14, 0.14, 0.12, 0.12, C["steel"])


def shrine_shelf(b, x, y, z):
    """Renji's corner: the dojo scroll, a cracked practice sword, incense for Takeda."""
    b.box(x - 0.62, x + 0.62, y, y + 0.36, z + 0.78, z + 0.86, WOOD_LT)
    for s in (-0.5, 0.42):
        b.hull([(x + s, y + 0.3, z + 0.46), (x + s + 0.08, y + 0.3, z + 0.46), (x + s + 0.08, y + 0.36, z + 0.46), (x + s, y + 0.36, z + 0.46),
                (x + s, y + 0.04, z + 0.78), (x + s + 0.08, y + 0.04, z + 0.78), (x + s + 0.08, y + 0.36, z + 0.78), (x + s, y + 0.36, z + 0.78)], WOOD_DK)
    panel(b, "scroll", x, z + 1.12, y + 0.33, 0.64, 1.24, col=(0.55, 0.52, 0.5))
    b.box(x - 0.28, x + 0.28, y + 0.3, y + 0.36, z + 2.36, z + 2.4, WOOD_DK)
    for s in (-0.34, 0.3):                                                 # sword stand
        b.box(x + s, x + s + 0.05, y + 0.1, y + 0.22, z + 0.86, z + 1.0, WOOD_DK)
    b.box(x - 0.55, x + 0.05, y + 0.14, y + 0.18, z + 1.0, z + 1.04, hexcol("a5814e"))
    b.box(x + 0.09, x + 0.46, y + 0.14, y + 0.18, z + 0.99, z + 1.03, hexcol("a5814e"))
    b.cyl((x - 0.46, y + 0.1, z + 0.9), 0.06, 0.08, "z", BRASS, 8)         # incense
    for k in (-0.02, 0.0, 0.02):
        b.box(x - 0.463 + k, x - 0.457 + k, y + 0.1, y + 0.106, z + 0.94, z + 1.1, RED)
        b.box(x - 0.466 + k, x - 0.454 + k, y + 0.096, y + 0.11, z + 1.1, z + 1.115, C["n_orange"], "neon")
    b.cyl((x + 0.5, y + 0.12, z + 0.93), 0.045, 0.14, "z", hexcol("c8b088"), 8)   # candle
    b.gem((x + 0.5, y + 0.12, z + 1.05), 0.022, 0.05, C["n_warm"])
    b.lamp(x + 0.3, y - 0.4, z + 1.2, "ff9a40", 2.8, 1.0)


def training_post(b, x, y, z):
    """A sparring post: grainy wood on a cross foot, rope where the blows land, a leather pad,
    three round arms, and a lot of cuts."""
    cy, dark, rope = y + 0.3, N(0.9), hexcol("6e6450")
    for w, d in ((0.5, 0.09), (0.09, 0.3)):  # the cross foot
        b.box(x - w, x + w, cy - d, cy + d, z, z + 0.09, dark, "tex_planks_dark")
    b.box(x - 0.17, x + 0.17, cy - 0.17, cy + 0.17, z + 0.09, z + 0.14, IRON)
    b.cyl((x, cy, z + 0.95), 0.125, 1.64, "z", dark, 12, "tex_planks_dark")
    b.cyl((x, cy, z + 1.79), 0.105, 0.04, "z", N(1.5), 12, "tex_planks_dark")  # the sawn top
    for low, rings in ((0.42, 6), (1.43, 6)):
        for k in range(rings):
            shade = (1.0, 0.72, 0.88)[k % 3]
            b.cyl((x, cy, z + low + k * 0.034), 0.143 + 0.006 * (k % 2), 0.03, "z", [v * shade for v in rope], 12)
    b.cyl((x, cy, z + 0.98), 0.152, 0.36, "z", N(1.1), 12, "tex_leather")
    for zz in (0.82, 1.14):  # its straps
        b.cyl((x, cy, z + zz), 0.16, 0.035, "z", IRON, 12)
    for s, zz in ((-1, 1.3), (1, 1.37), (1, 0.72)):
        b.cyl((x + s * 0.27, cy - 0.03, z + zz), 0.036, 0.34, "x", dark, 8, "tex_planks_dark")
        b.cyl((x + s * 0.39, cy - 0.03, z + zz), 0.044, 0.09, "x", rope, 8)
    for dx, zz, w in ((-0.03, 1.69, 0.1), (0.03, 1.25, 0.12), (-0.02, 0.74, 0.11), (0.02, 0.3, 0.08)):  # cuts
        b.box(x + dx - w / 2, x + dx + w / 2, cy - 0.13, cy - 0.12, z + zz, z + zz + 0.014, WOOD_LT)


def water_heater(b, x, y, z):
    b.cyl((x, y + 0.34, z + 1.0), 0.32, 1.5, "z", N(0.75), 12, "tex_steel")
    for zz in (0.35, 1.0, 1.65):
        b.cyl((x, y + 0.34, z + zz), 0.34, 0.05, "z", IRON, 12)
    b.taper(x, y + 0.34, z + 1.75, z + 1.92, 0.3, 0.3, 0.1, 0.1, IRON)
    b.cyl((x, y + 0.34, z + 3.1), 0.07, 2.4, "z", IRON, 8)
    for s in (-0.18, 0.18):
        b.box(x + s - 0.04, x + s + 0.04, y + 0.2, y + 0.45, z, z + 0.26, IRON)
    b.box(x - 0.13, x + 0.13, y - 0.02, y + 0.06, z + 0.42, z + 0.6, IRON)
    b.box(x - 0.09, x + 0.09, y - 0.03, y - 0.02, z + 0.46, z + 0.56, hexcol("ff7a2e"), "neon")
    b.cyl((x, y - 0.01, z + 1.3), 0.08, 0.04, "y", CREAM, 9)


def washing_line(b, x0, x1, y, z):
    pts = sagging(b, x0, x1, y, z, 0.18, col=CREAM)
    for i, (c, w, h) in enumerate((("8a3a4a", 0.42, 0.55), ("c8c0b0", 0.5, 0.36), ("33466e", 0.4, 0.6), ("6a5a40", 0.3, 0.3))):
        px, _, pz = pts[1 + i * 2] if 1 + i * 2 < len(pts) else pts[-2]
        col = hexcol(c)
        b.box(px - w / 2, px + w / 2, y - 0.01, y + 0.01, pz - h, pz, col)
        b.box(px - w / 2, px - w / 2 + 0.06, y - 0.018, y, pz - h, pz, tuple(v * 0.75 for v in col))


# ---------------------------------------------------------------- barracks and washroom

def footlocker(b, x, y, z, col="4f5a44"):
    c = hexcol(col)
    b.box(x - 0.42, x + 0.42, y, y + 0.45, z, z + 0.36, c)
    b.box(x - 0.44, x + 0.44, y - 0.02, y + 0.47, z + 0.36, z + 0.46, tuple(v * 1.2 for v in c))
    for s in (-0.3, 0.24):
        b.box(x + s, x + s + 0.06, y - 0.03, y - 0.02, z, z + 0.46, IRON)
    b.box(x - 0.05, x + 0.05, y - 0.04, y - 0.02, z + 0.28, z + 0.4, BRASS)


def mess_table(b, x, y, z):
    """Where the card game never quite ends."""
    b.box(x - 1.0, x + 1.0, y, y + 0.7, z + 0.7, z + 0.77, N(1.2), "tex_planks")
    for sx in (-0.9, 0.82):
        b.box(x + sx, x + sx + 0.08, y + 0.05, y + 0.65, z, z + 0.7, IRON)
    for side in (y - 0.42, y + 0.84):
        b.box(x - 0.85, x + 0.85, side, side + 0.26, z + 0.4, z + 0.46, WOOD_LT)
        for sx in (-0.7, 0.64):
            b.box(x + sx, x + sx + 0.06, side + 0.04, side + 0.22, z, z + 0.4, IRON)
    bowl(b, x + 0.1, y + 0.15, z + 0.77, hexcol("2f5a7a"), full=False)


def rota(b, x, y, z):
    """The duty rota, long out of date, under its own lamp."""
    b.box(x - 0.8, x + 0.8, y, y + 0.08, z - 0.05, z + 1.12, WOOD_DK)
    panel(b, "rota_board", x, z, y - 0.01, 1.48, 1.08, col=(0.8, 0.78, 0.76))
    b.box(x - 0.5, x + 0.5, y - 0.2, y - 0.1, z + 1.2, z + 1.26, hexcol("2f4a3e"))
    b.box(x - 0.44, x + 0.44, y - 0.18, y - 0.12, z + 1.18, z + 1.2, C["n_warm"], "neon")


def basins(b, x, y, z):
    """One long trough, three taps, three mirrors, one of them cracked."""
    b.box(x - 1.5, x + 1.5, y, y + 0.55, z + 0.72, z + 0.95, hexcol("a8b0aa"))
    b.box(x - 1.42, x + 1.42, y + 0.06, y + 0.48, z + 0.93, z + 0.96, hexcol("4a5654"))
    for sx in (-1.3, 1.2):
        b.box(x + sx, x + sx + 0.1, y + 0.1, y + 0.45, z, z + 0.72, C["steel"])
    b.cyl((x, y + 0.3, z + 0.4), 0.05, 0.7, "z", C["rust"], 8)
    for i, dx in enumerate((-1.0, 0.0, 1.0)):
        b.box(x + dx - 0.02, x + dx + 0.02, y + 0.46, y + 0.5, z + 0.95, z + 1.16, BRASS)
        b.box(x + dx - 0.02, x + dx + 0.02, y + 0.28, y + 0.5, z + 1.14, z + 1.18, BRASS)
        b.box(x + dx - 0.36, x + dx + 0.36, y + 0.62, y + 0.68, z + 1.36, z + 2.2, C["steel"])
        b.box(x + dx - 0.31, x + dx + 0.31, y + 0.61, y + 0.62, z + 1.41, z + 2.15, hexcol("5f7f86"))
        for k in range(3):                                                 # the shine
            b.hull([(x + dx - 0.26 + k * 0.16, y + 0.6, z + 1.5), (x + dx - 0.2 + k * 0.16, y + 0.6, z + 1.5), (x + dx - 0.2 + k * 0.16, y + 0.61, z + 1.5), (x + dx - 0.26 + k * 0.16, y + 0.61, z + 1.5),
                    (x + dx - 0.08 + k * 0.16, y + 0.6, z + 2.05), (x + dx - 0.04 + k * 0.16, y + 0.6, z + 2.05), (x + dx - 0.04 + k * 0.16, y + 0.61, z + 2.05), (x + dx - 0.08 + k * 0.16, y + 0.61, z + 2.05)], hexcol("9fc0c4"))
        b.box(x + dx - 0.3, x + dx + 0.3, y + 0.56, y + 0.62, z + 2.28, z + 2.33, hexcol("dff4ff"), "neon")
    cable(b, [(x + 0.8, y + 0.59, z + 2.1), (x + 1.02, y + 0.59, z + 1.8), (x + 0.95, y + 0.59, z + 1.62), (x + 1.2, y + 0.59, z + 1.45)], 0.008, BLACK)
    for dx, c in ((-1.3, "d0502e"), (-0.6, "3a7a8a"), (0.45, "e0b040")):    # cups and brushes
        b.cyl((x + dx, y + 0.52, z + 1.0), 0.045, 0.1, "z", hexcol(c), 7)
        b.box(x + dx, x + dx + 0.015, y + 0.51, y + 0.525, z + 1.02, z + 1.18, CREAM)
    b.lamp(x, y - 0.3, z + 2.2, "d4f0ff", 6.0, 1.5)


def shower_stall(b, x, y, z, curtain=True):
    """Tiled stall. The door side stays open unless the curtain is drawn."""
    b.box(x - 0.62, x + 0.62, y + 0.95, y + 1.0, z, z + 2.45, N(1.0), "tex_wall_tiles")
    for sx in (-0.66, 0.6):
        b.box(x + sx, x + sx + 0.06, y, y + 1.0, z, z + 2.45, N(0.8), "tex_wall_tiles")
    b.box(x - 0.66, x + 0.66, y - 0.02, y + 1.0, z, z + 0.1, hexcol("8a948e"))
    b.box(x - 0.66, x + 0.66, y - 0.02, y + 0.03, z + 2.4, z + 2.46, C["steel"])
    b.box(x - 0.02, x + 0.02, y + 0.9, y + 0.94, z + 1.1, z + 2.2, BRASS)
    b.box(x - 0.02, x + 0.02, y + 0.6, y + 0.94, z + 2.18, z + 2.22, BRASS)
    b.cyl((x, y + 0.6, z + 2.14), 0.12, 0.06, "z", BRASS, 10)
    if curtain:
        panel(b, "shower_curtain", x - 0.1, z + 0.36, y - 0.03, 0.98, 2.04, col=(0.6, 0.6, 0.62))


def cubicle(b, x, y, z):
    """The one door in the bunker that locks."""
    b.box(x - 0.7, x + 0.7, y + 1.0, y + 1.05, z, z + 2.6, N(0.7), "tex_steel")
    for sx in (-0.74, 0.68):
        b.box(x + sx, x + sx + 0.06, y, y + 1.05, z, z + 2.6, GIRDER)
    b.box(x - 0.74, x + 0.74, y - 0.02, y + 0.06, z + 2.52, z + 2.6, GIRDER)
    b.box(x - 0.64, x + 0.64, y - 0.02, y + 0.02, z + 0.2, z + 2.5, hexcol("5a3f38"))
    for i in range(4):
        b.box(x - 0.55, x + 0.55, y - 0.035, y - 0.02, z + 0.36 + i * 0.53, z + 0.8 + i * 0.53, hexcol("6d4c42"))
    b.box(x + 0.44, x + 0.56, y - 0.06, y - 0.03, z + 1.16, z + 1.28, BRASS)
    b.box(x + 0.44, x + 0.56, y - 0.045, y - 0.03, z + 1.34, z + 1.4, C["n_green"], "neon")


def soak_tub(b, x, y, z):
    """A cedar soaking tub, too big for the room and worth it."""
    b.cyl((x, y + 0.75, z + 0.45), 0.82, 0.9, "z", WOOD_LT, 14)
    for zz in (0.18, 0.7):
        b.cyl((x, y + 0.75, z + zz), 0.845, 0.06, "z", BRASS, 14)
    b.cyl((x, y + 0.75, z + 0.905), 0.74, 0.02, "z", hexcol("4f9a98"), 14)
    b.cyl((x - 0.2, y + 0.6, z + 0.918), 0.22, 0.01, "z", hexcol("8fd0cc"), 10)
    b.box(x + 0.7, x + 0.76, y + 1.3, y + 1.36, z, z + 1.35, BRASS)
    b.box(x + 0.4, x + 0.76, y + 1.3, y + 1.36, z + 1.3, z + 1.36, BRASS)
    b.box(x - 1.25, x - 0.85, y + 0.2, y + 0.6, z, z + 0.26, WOOD)           # step


def washing_machine(b, x, y, z):
    b.box(x - 0.42, x + 0.42, y, y + 0.7, z + 0.04, z + 1.0, hexcol("a09c8e"))
    b.box(x - 0.42, x + 0.42, y - 0.01, y, z + 0.84, z + 1.0, hexcol("5a6468"))
    b.cyl((x, y - 0.02, z + 0.46), 0.3, 0.06, "y", C["steel"], 14)
    b.cyl((x, y - 0.05, z + 0.46), 0.22, 0.03, "y", hexcol("33545c"), 12)
    b.box(x + 0.14, x + 0.3, y - 0.02, y - 0.01, z + 0.89, z + 0.95, C["n_green"], "neon")


def towel_rail(b, x, y, z):
    for sx in (-0.8, 0.76):
        b.box(x + sx, x + sx + 0.04, y - 0.12, y, z + 1.6, z + 1.64, BRASS)
    b.box(x - 0.8, x + 0.8, y - 0.14, y - 0.1, z + 1.6, z + 1.64, BRASS)
    for dx, c, h in ((-0.5, "c8c0b0", 0.7), (0.0, "8a3a4a", 0.55), (0.48, "33466e", 0.75)):
        b.box(x + dx - 0.18, x + dx + 0.18, y - 0.17, y - 0.09, z + 1.63 - h, z + 1.66, hexcol(c))
        b.box(x + dx - 0.18, x + dx + 0.18, y - 0.175, y - 0.17, z + 1.72 - h, z + 1.77 - h, tuple(v * 0.7 for v in hexcol(c)))


def runner_wall(b, x, y, z):
    """Twelve hooks for twelve runners' pins, their pictures, and candles."""
    b.box(x - 1.1, x + 1.1, y, y + 0.06, z + 0.95, z + 2.35, N(0.9), "tex_planks")
    panel(b, "runner_photos", x, z + 1.4, y - 0.02, 1.6, col=(0.65, 0.62, 0.58))
    for i in range(12):
        hx = x - 0.88 + i * 0.16
        b.box(hx - 0.012, hx + 0.012, y - 0.06, y, z + 1.2, z + 1.23, IRON)
        if i != 8:                                                         # one hook is empty
            b.gem((hx, y - 0.06, z + 1.14), 0.035, 0.06, C["n_warm"])
    b.box(x - 1.0, x + 1.0, y - 0.3, y, z + 0.6, z + 0.67, WOOD_LT)
    b.lamp(x, y - 0.7, z + 1.2, "ffa850", 5.0, 1.9)


# ---------------------------------------------------------------- doors, lift, air shaft, landing

def shelf_door(b, x, y, z):
    """The hidden door between the noodle bar and the safehouse: a goods shelf on a
    steel back that slides away. Built edge-on; Godot moves it (HubDoor)."""
    b.box(x - 0.2, x + 0.0, y, y + 1.4, z + 0.03, z + 2.42, N(0.8), "tex_steel")
    b.box(x - 0.42, x - 0.2, y, y + 0.06, z + 0.03, z + 2.42, WOOD)
    for i in range(5):
        zz = z + 0.06 + i * 0.57
        b.box(x - 0.44, x - 0.2, y - 0.02, y + 1.4, zz, zz + 0.05, WOOD_LT)
        if i < 4:
            for k in range(3):
                c = ("d0502e", "e0b040", "3a7a8a", "b8b0a0", "4a7a3a")[(i * 2 + k) % 5]
                b.box(x - 0.42, x - 0.24, y + 0.04 + k * 0.4, y + 0.34 + k * 0.4, zz + 0.05, zz + 0.26 + 0.07 * ((i + k) % 3), hexcol(c))
    b.box(x - 0.02, x + 0.03, y - 0.02, y + 0.03, z + 0.2, z + 2.2, C["n_orange"], "neon")


def vault_hatch(b, x, y, z):
    """The sealed way down to the bunker's inner levels. Opens later in the story.
    The round door is taller than the heroes, even this far back."""
    b.box(x - 1.3, x + 1.3, y, y + 0.3, z, z + 2.8, N(0.6), "tex_steel")
    zc = z + 1.38
    b.cyl((x, y - 0.02, zc), 1.24, 0.1, "y", IRON, 16)
    b.cyl((x, y - 0.1, zc), 1.1, 0.1, "y", C["steel"], 16)
    b.cyl((x, y - 0.17, zc), 0.34, 0.06, "y", hexcol("a33a2a"), 12)
    for i in range(3):
        a = i * math.pi / 3
        dx, dz = math.cos(a) * 0.48, math.sin(a) * 0.48
        cable(b, [(x - dx, y - 0.22, zc - dz), (x + dx, y - 0.22, zc + dz)], 0.03, hexcol("a33a2a"))
    for i in range(12):
        a = i * math.pi / 6
        b.cyl((x + math.cos(a) * 0.94, y - 0.16, zc + math.sin(a) * 0.94), 0.05, 0.05, "y", IRON, 6)
    trim(b, "hazard_edge", x - 1.3, x + 1.3, z + 2.8, z + 3.14, y - 0.02)
    b.box(x + 1.1, x + 1.26, y - 0.04, y, z + 2.3, z + 2.6, BLACK)
    b.box(x + 1.13, x + 1.23, y - 0.05, y - 0.04, z + 2.48, z + 2.56, C["n_red"], "neon")
    b.lamp(x + 0.6, y - 0.7, z + 1.9, "ff4a3a", 3.0, 0.9)


def big_window(b, x, y, z, w=4.4, h=3.6):
    """Factory window. Leave the wall open behind it: the city shows through."""
    x0, x1 = x - w / 2, x + w / 2
    for ex in (x0 - 0.12, x1):
        b.box(ex, ex + 0.12, y - 0.1, y + 0.3, z - 0.1, z + h + 0.1, IRON)
    b.box(x0 - 0.12, x1 + 0.12, y - 0.1, y + 0.3, z + h, z + h + 0.12, IRON)
    b.box(x0 - 0.2, x1 + 0.2, y - 0.25, y + 0.3, z - 0.12, z, WOOD_LT)
    cols, rows = 5, 4
    b.rng.seed(9)
    for i in range(1, cols):
        mx = x0 + w * i / cols
        b.box(mx - 0.025, mx + 0.025, y, y + 0.06, z, z + h, IRON)
    for j in range(1, rows):
        mz = z + h * j / rows
        b.box(x0, x1, y, y + 0.06, mz - 0.025, mz + 0.025, IRON)
    for i, j, c in ((0, 0, "33424a"), (3, 1, "2c3a40"), (4, 3, "3a3228")):  # boarded or painted panes
        b.box(x0 + w * i / cols + 0.03, x0 + w * (i + 1) / cols - 0.03, y + 0.02, y + 0.04, z + h * j / rows + 0.03, z + h * (j + 1) / rows - 0.03, hexcol(c))
    for dx, c in ((-1.5, "4a7a3a"), (-1.1, "3a6a34"), (1.6, "4a7a3a")):    # plants on the sill
        b.taper(x + dx, y - 0.1, z, z + 0.18, 0.08, 0.08, 0.11, 0.11, hexcol("8a4a30"))
        for k in range(5):
            a = k * 1.25
            b.taper(x + dx + math.cos(a) * 0.07, y - 0.1 + math.sin(a) * 0.04, z + 0.16, z + 0.34 + 0.05 * (k % 3), 0.03, 0.03, 0.05, 0.05, hexcol(c))


def vent_fan(b, x, y, z):
    """The big air shaft's housing. The blades are their own model, so they can turn."""
    r = 1.7
    zc = z + 1.85
    b.box(x - 2.2, x + 2.2, y + 0.9, y + 1.0, z - 0.1, z + 3.8, hexcol("20444c"), "neon")  # daylight, a long way up
    n = 24
    for i in range(n):                                              # square plate with a round hole
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        k0, k1 = (1.0 / max(abs(math.cos(a)), abs(math.sin(a))) for a in (a0, a1))
        p = [(math.cos(a0) * r, math.sin(a0) * r), (math.cos(a1) * r, math.sin(a1) * r),
             (math.cos(a1) * 2.05 * k1, math.sin(a1) * 2.05 * k1), (math.cos(a0) * 2.05 * k0, math.sin(a0) * 2.05 * k0)]
        b.hull([(x + px, y - 0.12, zc + pz) for px, pz in p] + [(x + px, y + 0.5, zc + pz) for px, pz in p], N(0.55), "tex_steel")
    for i in range(12):
        a = 2 * math.pi * i / 12
        b.cyl((x + math.cos(a) * 1.85, y - 0.14, zc + math.sin(a) * 1.85), 0.05, 0.05, "y", IRON, 6)
    for i in range(3):                                              # struts behind the blades
        a = math.pi / 6 + i * math.pi / 3
        dx, dz = math.cos(a) * r, math.sin(a) * r
        cable(b, [(x - dx, y + 0.45, zc - dz), (x + dx, y + 0.45, zc + dz)], 0.05, IRON)
    b.lamp(x, y - 1.2, zc, "7fd8e0", 7.0, 1.0)


def fan_blades(b, x, y, z):
    """Six blades and a hub, centred on the point given: goes in vent_fan."""
    for i in range(6):
        a = i * math.pi / 3
        ca, sa = math.cos(a), math.sin(a)

        def at(along, across, depth):
            return (x + ca * along - sa * across, y + depth, z + sa * along + ca * across)
        b.hull([at(0.2, -0.12, 0.0), at(1.58, -0.34, 0.0), at(1.58, 0.3, 0.2), at(0.2, 0.12, 0.1),
                at(0.2, -0.12, 0.05), at(1.58, -0.34, 0.05), at(1.58, 0.3, 0.25), at(0.2, 0.12, 0.15)], GIRDER)
    b.cyl((x, y + 0.02, z), 0.32, 0.3, "y", IRON, 12)
    b.cyl((x, y - 0.15, z), 0.16, 0.06, "y", hexcol("a33a2a"), 10)


def freight_lift(b, x, y, z):
    """The way up to Noodle Street: an open cage lift with a lit call panel."""
    b.box(x - 1.3, x + 1.3, y, y + 1.9, z, z + 0.08, N(0.8), "tex_floor_plate")
    for px in (x - 1.3, x + 1.18):
        for py in (y, y + 1.78):
            b.box(px, px + 0.12, py, py + 0.12, z, z + 5.4, GIRDER)
    for zz in (2.7, 3.0):
        b.box(x - 1.3, x + 1.3, y, y + 0.1, z + zz, z + zz + 0.1, GIRDER)
    b.box(x - 1.3, x + 1.3, y, y + 1.9, z + 2.72, z + 2.8, IRON)
    for i in range(9):                                              # mesh back and the gate, pushed aside
        bx = x - 1.1 + i * 0.27
        b.box(bx, bx + 0.03, y + 1.82, y + 1.85, z, z + 2.7, C["steel"])
        gx = x - 1.12 + i * 0.07
        b.box(gx, gx + 0.03, y + 0.04, y + 0.08, z + 0.08, z + 2.68, C["steel"])
    trim(b, "hazard_edge", x - 1.2, x + 1.2, z + 2.8, z + 2.8 + 0.2, y - 0.02)
    b.box(x - 0.7, x + 0.7, y - 0.05, y, z + 3.12, z + 3.2, C["n_cyan"], "neon")
    b.box(x + 1.34, x + 1.52, y - 0.04, y + 0.1, z + 1.1, z + 1.5, IRON)
    b.box(x + 1.38, x + 1.48, y - 0.06, y - 0.04, z + 1.32, z + 1.4, C["n_cyan"], "neon")
    for dx in (-0.3, 0.3):
        b.box(x + dx - 0.02, x + dx + 0.02, y + 0.9, y + 0.94, z + 2.8, z + 9.0, BLACK)
    b.lamp(x, y - 0.6, z + 2.3, "3ff0ff", 4.0, 1.1)


def blast_door(b, x, y, z):
    """A thick bunker door, swung open flat against the wall."""
    b.box(x - 1.1, x + 1.1, y + 0.1, y + 0.32, z, z + 2.6, N(0.7), "tex_steel")
    b.box(x - 0.95, x + 0.95, y, y + 0.1, z + 0.14, z + 2.46, GIRDER)
    for zz in (0.45, 1.3, 2.15):
        b.box(x - 0.98, x + 0.98, y - 0.05, y, z + zz - 0.07, z + zz + 0.07, IRON)
        b.box(x + 1.02, x + 1.22, y, y + 0.2, z + zz - 0.12, z + zz + 0.12, IRON)
    b.cyl((x, y - 0.1, z + 1.3), 0.3, 0.06, "y", hexcol("b0642a"), 12)
    b.cyl((x, y - 0.12, z + 1.3), 0.2, 0.06, "y", IRON, 12)
    trim(b, "hazard_edge", x - 0.95, x + 0.95, z + 0.14, z + 0.14 + 0.26, y - 0.02)


def generator(b, x, y, z):
    """The bunker's old diesel generator, patched more than once."""
    b.box(x - 1.0, x + 1.0, y, y + 0.9, z, z + 0.14, IRON)
    b.box(x - 0.9, x + 0.35, y + 0.08, y + 0.8, z + 0.14, z + 1.15, hexcol("4f6a4a"))
    b.box(x + 0.4, x + 0.92, y + 0.1, y + 0.75, z + 0.14, z + 1.35, hexcol("3a4a44"))
    for i in range(6):
        b.box(x - 0.8 + i * 0.17, x - 0.71 + i * 0.17, y + 0.05, y + 0.08, z + 0.35, z + 0.95, BLACK)
    for i, c in enumerate(("n_warm", "n_cyan", "n_red")):
        b.box(x + 0.48 + i * 0.14, x + 0.56 + i * 0.14, y + 0.07, y + 0.1, z + 1.08, z + 1.16, C[c], "neon")
    b.box(x + 0.48, x + 0.84, y + 0.07, y + 0.1, z + 0.55, z + 0.95, hexcol("9a9a80"))
    b.cyl((x - 0.5, y + 0.5, z + 2.6), 0.09, 2.9, "z", C["rust"], 8)
    b.box(x - 0.2, x + 0.1, y + 0.05, y + 0.08, z + 0.95, z + 1.1, hexcol("a89a78"))


def noodle_sign(b, x, y, z):
    """Neon noodle bowl for the back door: steam, bowl, chopsticks."""
    b.box(x - 0.62, x + 0.62, y, y + 0.08, z, z + 1.2, BLACK)
    o, w, c = C["n_orange"], C["n_warm"], C["n_cyan"]
    f, k = y - 0.05, y
    b.hull([(x - 0.26, f, z + 0.14), (x + 0.26, f, z + 0.14), (x + 0.26, k, z + 0.14), (x - 0.26, k, z + 0.14),
            (x - 0.46, f, z + 0.5), (x + 0.46, f, z + 0.5), (x + 0.46, k, z + 0.5), (x - 0.46, k, z + 0.5)], o, "neon")
    b.hull([(x - 0.2, f - 0.01, z + 0.2), (x + 0.2, f - 0.01, z + 0.2), (x + 0.2, f, z + 0.2), (x - 0.2, f, z + 0.2),
            (x - 0.37, f - 0.01, z + 0.45), (x + 0.37, f - 0.01, z + 0.45), (x + 0.37, f, z + 0.45), (x - 0.37, f, z + 0.45)], BLACK)
    for i in range(3):                                                     # steam
        sx = x - 0.24 + i * 0.22
        for j in range(3):
            s = 0.04 if (j + i) % 2 else -0.04
            b.box(sx + s - 0.022, sx + s + 0.022, f, k, z + 0.6 + j * 0.13, z + 0.72 + j * 0.13, c, "neon")
    cable(b, [(x + 0.12, f, z + 0.5), (x + 0.52, f, z + 1.02)], 0.018, w)
    b.box(x + 0.3, x + 0.55, f, k, z + 0.98, z + 1.02, w, "neon")
    b.lamp(x, y - 0.8, z + 0.6, "ff8a3a", 5.0, 1.5)


def back_door(b, x, y, z):
    """The shop's kitchen door, with a curtain and a step."""
    b.box(x - 0.62, x + 0.62, y - 0.04, y + 0.06, z, z + 2.2, WOOD_DK)
    panel(b, "shoji", x, z + 0.04, y - 0.06, 1.0, 2.08, "glow", col=(0.72, 0.62, 0.5))
    panel(b, "noren", x, z + 1.6, y - 0.16, 1.3, 0.56)
    b.box(x - 0.72, x + 0.72, y - 0.18, y - 0.14, z + 2.12, z + 2.16, WOOD_LT)
    b.box(x - 0.8, x + 0.8, y - 0.5, y, z, z + 0.1, C["concrete"])


def alley_gate(b, x, y, z):
    """The way back out to Noodle Street: a steel gate standing open under a sign."""
    for px in (x - 1.1, x + 1.0):
        b.box(px, px + 0.12, y, y + 0.12, z, z + 2.7, IRON)
    b.box(x - 1.2, x + 1.22, y - 0.05, y + 0.17, z + 2.7, z + 2.95, C["steel_dk"])
    b.box(x - 0.9, x + 0.9, y - 0.07, y - 0.05, z + 2.78, z + 2.86, C["n_cyan"], "neon")
    for i in range(7):                                                     # the open leaf, folded back
        t = i / 6
        b.box(x - 1.05 + 0.5 * t, x - 1.02 + 0.5 * t, y + 0.1 + 0.9 * t, y + 0.13 + 0.9 * t, z + 0.1, z + 2.5, C["steel"])
    for zz in (0.12, 1.3, 2.46):
        cable(b, [(x - 1.04, y + 0.12, z + zz), (x - 0.53, y + 1.03, z + zz)], 0.025, C["steel"])
    b.lamp(x, y - 0.6, z + 2.3, "3ff0ff", 4.0, 1.1)


def gas_bottles(b, x, y, z):
    for dx, c, h in ((-0.2, "7a7f88", 1.15), (0.2, "8a3a2a", 1.0)):
        b.cyl((x + dx, y + 0.2, z + h / 2), 0.17, h, "z", hexcol(c), 10)
        b.taper(x + dx, y + 0.2, z + h, z + h + 0.1, 0.14, 0.14, 0.05, 0.05, hexcol(c))
        b.box(x + dx - 0.05, x + dx + 0.05, y + 0.15, y + 0.25, z + h + 0.1, z + h + 0.18, BRASS)
    b.box(x - 0.42, x + 0.42, y - 0.01, y + 0.02, z + 0.62, z + 0.67, IRON)


def bicycle(b, x, y, z):
    """The delivery bike."""
    f = hexcol("a03028")
    for wx in (x - 0.55, x + 0.55):
        n = 12
        for i in range(n):
            a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            cable(b, [(wx + math.cos(a0) * 0.32, y, z + 0.33 + math.sin(a0) * 0.32), (wx + math.cos(a1) * 0.32, y, z + 0.33 + math.sin(a1) * 0.32)], 0.02, BLACK)
        for i in range(3):
            a = i * math.pi / 3 + 0.3
            cable(b, [(wx - math.cos(a) * 0.3, y, z + 0.33 - math.sin(a) * 0.3), (wx + math.cos(a) * 0.3, y, z + 0.33 + math.sin(a) * 0.3)], 0.006, C["steel"])
    P = {"r": (x - 0.55, y, z + 0.33), "c": (x - 0.08, y, z + 0.3), "s": (x - 0.2, y, z + 0.78), "h": (x + 0.38, y, z + 0.8), "f": (x + 0.55, y, z + 0.33)}
    for u, v in (("r", "c"), ("c", "s"), ("s", "h"), ("c", "h"), ("r", "s"), ("h", "f")):
        cable(b, sorted([P[u], P[v]]), 0.022, f)
    b.box(x - 0.32, x - 0.1, y - 0.05, y + 0.05, z + 0.84, z + 0.9, BLACK)
    b.box(x + 0.33, x + 0.37, y - 0.18, y + 0.18, z + 0.98, z + 1.01, C["steel"])
    b.box(x + 0.34, x + 0.38, y - 0.02, y + 0.02, z + 0.8, z + 1.0, C["steel"])
    b.box(x - 0.86, x - 0.36, y - 0.2, y + 0.2, z + 0.74, z + 1.14, CREAM)         # noodle box on the back
    b.box(x - 0.78, x - 0.44, y - 0.21, y - 0.2, z + 0.84, z + 1.04, RED)


def ceiling_fan(b, x, y, z):
    b.cyl((x, y, z - 0.3), 0.03, 0.6, "z", BRASS, 6)
    b.cyl((x, y, z - 0.62), 0.12, 0.1, "z", BRASS, 9)
    for i in range(4):
        a = 0.4 + i * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        p, q = (c * 0.1, s * 0.1), (c * 0.85, s * 0.85)
        nx, ny = -s * 0.08, c * 0.08
        b.hull([(x + p[0] - nx, y + p[1] - ny, z - 0.64), (x + q[0] - nx, y + q[1] - ny, z - 0.64), (x + q[0] + nx, y + q[1] + ny, z - 0.61), (x + p[0] + nx, y + p[1] + ny, z - 0.61),
                (x + p[0] - nx, y + p[1] - ny, z - 0.62), (x + q[0] - nx, y + q[1] - ny, z - 0.62), (x + q[0] + nx, y + q[1] + ny, z - 0.59), (x + p[0] + nx, y + p[1] + ny, z - 0.59)], WOOD)


# ---------------------------------------------------------------- the building itself

# Left wing (unchanged): shop, bookshelf wall (metres)
S0, M0 = 9.0, 22.0
# Ground floor Operations: stairwell ends at OPS0, Operations ends at OPS1
OPS0, OPS1 = 29.0, 61.0
# 1st floor Living Quarters (z = F1): lounge (OPS0..B0), barracks (B0..W0), washroom (W0..W1), hidden store (W1..B1)
F1, C0, C1 = 4.8, 4.45, 9.3
B0, W0, W1, B1 = 44.0, 59.0, 68.6, 73.0


def solid(b, s):
    """Geometry for one block of the layout, so it is always where the collider is.
    Nothing above the top of the camera's view is built."""
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    z1, z0 = min(Z(s["y"]), 12.0), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "floor":
        floors(b, x0, x1, z0, z1)
    elif k == "upper_floor":
        upper_floors(b, x0, x1, z0, z1)
    elif k == "upper_stairwell":   # the floor round the top of the stairs, with the gap they come up through
        for a, c, y in ((x0, GAP0, FRONT), (GAP0, GAP1, GAP_BACK), (GAP1, x1, FRONT)):
            b.box(a, c, y, BACK, z1 - 0.08, z1, N(0.92), "tex_floor_plate")
            b.box(a, c, y, BACK, z0, z1 - 0.08, N(0.7), "tex_bunker_wall")
            b.box(a, c, y - 0.04, y, z0, z1, GIRDER)
        trim(b, "hazard_edge", GAP0, GAP1, z0 + 0.02, z1, GAP_BACK - 0.05, col=(0.62, 0.62, 0.62))
        b.box(GAP0 - 0.04, GAP0, FRONT, GAP_BACK, z0, z1, GIRDER)
        b.box(GAP1, GAP1 + 0.04, FRONT, GAP_BACK, z0, z1, GIRDER)
    elif k == "divider":      # an inside wall, cut open towards the camera
        b.box(x0, x1, FRONT, BACK, z0, z1, N(0.75), "tex_bunker_wall")
        b.box(x0 - 0.06, x1 + 0.06, FRONT - 0.02, BACK, z0 - 0.1, z0, GIRDER)
        b.box(x0 - 0.02, x1 + 0.02, FRONT - 0.03, FRONT, z0, z1, N(0.5), "tex_bunker_wall")
    elif k == "outer_wall":   # concrete lining, solid ground behind it
        b.box(x0, x1, FRONT, BACK + 1.0, z0, z1, N(0.75), "tex_bunker_wall")
        b.box(x0 - 0.05, x1 + 0.05, FRONT - 0.03, FRONT, z0, z1, N(0.45), "tex_rock")
    elif k == "attic_floor":  # the bottom of the air duct over the noodle shop
        b.box(x0, x1, FRONT, BACK, z0, z1, N(0.7), "tex_steel")
        b.box(x0, x1, FRONT - 0.02, FRONT, z0, z1, GIRDER)
        x = x0 + 0.5
        while x < x1:         # ribs under it
            b.box(x, x + 0.14, FRONT + 0.05, BACK, z0 - 0.16, z0, GIRDER)
            x += 1.6
    elif k == "stair_landing":
        stair_landing(b, x0, x1, z0, z1)
    elif k == "stair":
        pass  # drawn cleanly as continuous diagonal steps in switchback_stairs()
    elif k == "roof":
        b.box(x0, x1, FRONT, BACK + 0.4, z0, z1, N(0.6), "tex_bunker_wall")
    elif k == "mass":         # solid ground around rooms, seen cut through
        b.box(x0, x1, FRONT, BACK + 0.4, z0, z1, N(0.98), "tex_rock")
        b.box(x0, x1, FRONT - 0.03, FRONT, z0, z0 + 0.35, N(1.0), "tex_bunker_wall")  # the lining
        b.box(x0, x1, FRONT - 0.06, FRONT - 0.03, z0, z0 + 0.06, GIRDER)
        trim(b, "pipe_run", x0 + 0.1, x1, z0 + 0.55, z0 + 1.52, FRONT - 0.05, col=(0.45, 0.42, 0.45))
    else:
        b.box(x0, x1, FRONT, 1.0, z0, z1, C["concrete"], "tex_concrete")


def rail(b, x0, x1, y, z, h=0.8):
    x = x0 + 0.1
    while x < x1:
        b.box(x, x + 0.05, y, y + 0.05, z, z + h, IRON)
        x += 0.9
    b.box(x0, x1, y - 0.02, y + 0.07, z + h, z + h + 0.06, WOOD)
    b.box(x0, x1, y, y + 0.04, z + h * 0.5, z + h * 0.5 + 0.03, IRON)


def floors(b, x0, x1, z0, z1):
    """Ground-floor surfaces: lift landing, noodle shop, stairwell, Operations."""
    for a, c, tex, k in ((x0, S0, "tex_floor_plate", 0.8), (S0, M0, "tex_wall_tiles", 0.55), (M0, x1, "tex_floor_plate", 0.9)):
        a, c = max(a, x0), min(c, x1)
        if c <= a:
            continue
        b.box(a, c, FRONT, BACK, z1 - 0.06, z1, N(k), tex)
        b.box(a, c, FRONT - 0.04, FRONT, z1 - 0.3, z1, N(1.0), "tex_bunker_wall")
        b.box(a, c, FRONT - 0.06, FRONT - 0.04, z1 - 0.06, z1, GIRDER)
    b.box(x0, x1, FRONT, BACK, z0, z1 - 0.06, N(0.98), "tex_rock")
    trim(b, "pipe_run", x0, x1, z1 - 1.45, z1 - 0.48, FRONT - 0.03, col=(0.5, 0.48, 0.5))


def upper_floors(b, x0, x1, z0, z1):
    """1st-floor Living Quarters deck: lounge, barracks (tatami), washroom (tile), runners' room."""
    for a, c, tex, k in ((M0, B0, "tex_floor_plate", 0.92), (B0, W0, "tex_tatami", 0.95),
                         (W0, W1, "tex_wall_tiles", 0.75), (W1, B1, "tex_floor_plate", 0.6)):
        a, c = max(a, x0), min(c, x1)
        if c <= a:
            continue
        b.box(a, c, FRONT, BACK, z1 - 0.08, z1, N(k), tex)
        b.box(a, c, FRONT, BACK, z0, z1 - 0.08, N(0.7), "tex_bunker_wall")
        b.box(a, c, FRONT - 0.04, FRONT, z0, z1, GIRDER)
    x = x0 + 1.0
    while x < x1 - 0.5:
        b.box(x, x + 0.14, FRONT + 0.1, BACK, z0 - 0.18, z0, GIRDER)
        x += 3.2


# The stairs. Two flights side by side, turning on a landing: the lower one is
# further back, the upper one nearer and straight under the gap in the floor.
# hub_stairwell.gd has the same numbers in game pixels (1 m = 40 px).
STAIR_TURN, STAIR_END = 24.0, 28.0
LOWER_Y, UPPER_Y = (1.08, 1.98), (0.12, 1.02)
GAP0, GAP1, GAP_BACK = 24.55, 28.0, 1.06


def switchback_stairs(b):
    """The steel stairs between Operations and the Living Quarters."""
    half = F1 / 2
    steel_stair(b, STAIR_TURN, STAIR_END, 0.0, half, True, *LOWER_Y)
    steel_stair(b, STAIR_TURN, STAIR_END, half, F1, False, *UPPER_Y)


def stair_landing(b, x0, x1, z0, z1):
    """Where the two flights turn: a plate on four braced posts, railed at the back."""
    y0, y1 = UPPER_Y[0], LOWER_Y[1]
    b.box(x0, x1, y0, y1, z1 - 0.07, z1, N(1.1), "tex_floor_plate")
    for y in (y0, y1 - 0.08):
        b.box(x0, x1, y, y + 0.08, z0 - 0.02, z1 - 0.07, STEEL)
    b.box(x0, x1, y0 - 0.02, y0, z1 - 0.05, z1 + 0.004, EDGE)
    for x in (x0 + 0.04, x1 - 0.18):
        b.box(x, x + 0.08, y0, y1, z0 - 0.02, z1 - 0.07, STEEL)
        for y in (y0 + 0.02, y1 - 0.14):
            b.box(x, x + 0.12, y, y + 0.12, 0.0, z0, STEEL)
            b.box(x - 0.06, x + 0.18, y - 0.06, y + 0.18, 0.0, 0.05, IRON)
    for y in (y0 + 0.05, y1 - 0.11):                       # a brace across each pair of posts
        b.hull([(x, yy, z + dz) for x, z in ((x0 + 0.1, 0.35), (x1 - 0.12, z0 - 0.3)) for yy in (y, y + 0.05) for dz in (0.0, 0.07)], IRON)
    rail(b, x0, x1, y1 - 0.06, z1)


def rail(b, x0, x1, y, z, h=0.8):
    x = x0 + 0.1
    while x < x1:
        b.box(x, x + 0.05, y, y + 0.05, z, z + h, IRON)
        x += 0.9
    b.box(x0, x1, y - 0.02, y + 0.07, z + h, z + h + 0.06, WOOD)
    b.box(x0, x1, y, y + 0.04, z + h * 0.5, z + h * 0.5 + 0.03, IRON)


def floors(b, x0, x1, z0, z1):
    """Ground-floor surfaces: lift landing, noodle shop, stairwell, Operations."""
    for a, c, tex, k in ((x0, S0, "tex_floor_plate", 0.8), (S0, M0, "tex_wall_tiles", 0.55), (M0, x1, "tex_floor_plate", 0.9)):
        a, c = max(a, x0), min(c, x1)
        if c <= a:
            continue
        b.box(a, c, FRONT, BACK, z1 - 0.06, z1, N(k), tex)
        b.box(a, c, FRONT - 0.04, FRONT, z1 - 0.3, z1, N(1.0), "tex_bunker_wall")
        b.box(a, c, FRONT - 0.06, FRONT - 0.04, z1 - 0.06, z1, STEEL)
    b.box(x0, x1, FRONT, BACK, z0, z1 - 0.06, N(0.98), "tex_rock")
    trim(b, "pipe_run", x0, x1, z1 - 1.45, z1 - 0.48, FRONT - 0.03, col=(0.5, 0.48, 0.5))


def upper_floors(b, x0, x1, z0, z1):
    """1st-floor Living Quarters deck: lounge, barracks (tatami), washroom (tile), runners' room."""
    for a, c, tex, k in ((M0, B0, "tex_floor_plate", 0.92), (B0, W0, "tex_tatami", 0.95),
                         (W0, W1, "tex_wall_tiles", 0.75), (W1, B1, "tex_floor_plate", 0.6)):
        a, c = max(a, x0), min(c, x1)
        if c <= a:
            continue
        b.box(a, c, FRONT, BACK, z1 - 0.08, z1, N(k), tex)
        b.box(a, c, FRONT, BACK, z0, z1 - 0.08, N(0.7), "tex_bunker_wall")
        b.box(a, c, FRONT - 0.04, FRONT, z0, z1, STEEL)
    x = x0 + 1.0
    while x < x1 - 0.5:
        b.box(x, x + 0.14, FRONT + 0.1, BACK, z0 - 0.18, z0, STEEL)
        x += 3.2


# The stairs. Two flights side by side, turning on a landing: the lower one is
# further back, the upper one nearer and straight under the gap in the floor.
# hub_stairwell.gd has the same numbers in game pixels (1 m = 40 px).
STAIR_TURN, STAIR_END = 24.0, 28.0
LOWER_Y, UPPER_Y = (1.08, 1.98), (0.12, 1.02)
GAP0, GAP1, GAP_BACK = 24.55, 28.0, 1.06


def switchback_stairs(b):
    """The steel stairs between Operations and the Living Quarters."""
    half = F1 / 2
    steel_stair(b, STAIR_TURN, STAIR_END, 0.0, half, True, *LOWER_Y)
    steel_stair(b, STAIR_TURN, STAIR_END, half, F1, False, *UPPER_Y)


def stair_landing(b, x0, x1, z0, z1):
    """Where the two flights turn: a plate on four braced posts, railed at the back."""
    y0, y1 = UPPER_Y[0], LOWER_Y[1]
    b.box(x0, x1, y0, y1, z1 - 0.07, z1, N(1.1), "tex_floor_plate")
    for y in (y0, y1 - 0.08):
        b.box(x0, x1, y, y + 0.08, z0 - 0.02, z1 - 0.07, STEEL)
    b.box(x0, x1, y0 - 0.02, y0, z1 - 0.05, z1 + 0.004, EDGE)
    for x in (x0 + 0.04, x1 - 0.18):
        b.box(x, x + 0.08, y0, y1, z0 - 0.02, z1 - 0.07, STEEL)
        for y in (y0 + 0.02, y1 - 0.14):
            b.box(x, x + 0.12, y, y + 0.12, 0.0, z0, STEEL)
            b.box(x - 0.06, x + 0.18, y - 0.06, y + 0.18, 0.0, 0.05, IRON)
    for y in (y0 + 0.05, y1 - 0.11):                       # a brace across each pair of posts
        b.hull([(x, yy, z + dz) for x, z in ((x0 + 0.1, 0.35), (x1 - 0.12, z0 - 0.3)) for yy in (y, y + 0.05) for dz in (0.0, 0.07)], IRON)
    rail(b, x0, x1, y1 - 0.06, z1)


def steel_stair(b, x0, x1, z0, z1, down_right, y0=0.15, y1=1.07):
    """An open steel flight from z1 to z0. The middle of each step touches the line
    people climb, and its handrail is on the far side."""
    top, foot = (x0, x1) if down_right else (x1, x0)
    way = 1.0 if down_right else -1.0
    run, rise = x1 - x0, z1 - z0

    def box(xa, xb, *rest):
        b.box(min(xa, xb), max(xa, xb), *rest)

    def slanted(ya, yb, lo, hi, col):  # a beam along the slope, lo to hi above it
        b.hull([(x, y, z + dz) for x, z in ((top, z1), (foot, z0)) for y in (ya, yb) for dz in (lo, hi)], col)

    n = round(rise / 0.22)
    dx, dz = run / n, rise / n
    for i in range(1, n):
        z, xa = z1 - i * dz, top + way * (i - 0.5) * dx
        box(xa - way * 0.02, xa + way * (dx + 0.04), y0 + 0.06, y1 - 0.06, z - 0.05, z, N(1.15), "tex_floor_plate")
        box(xa + way * dx, xa + way * (dx + 0.05), y0 + 0.05, y1 - 0.06, z - 0.06, z + 0.004, EDGE)
    for y in (y0, y1 - 0.06):          # the two side beams, and their feet
        slanted(y, y + 0.06, -0.34, 0.02, GIRDER)
        box(foot - way * 0.3, foot + way * 0.12, y - 0.03, y + 0.09, z0, z0 + 0.05, IRON)
    y = y1 - 0.06
    for i in range(7):
        x = top + way * (0.1 + i * (run - 0.25) / 6)
        z = z1 - abs(x - top) * rise / run
        b.box(x, x + 0.05, y, y + 0.05, z, z + 0.82, IRON)
    slanted(y - 0.02, y + 0.07, 0.8, 0.86, WOOD)
    slanted(y, y + 0.04, 0.4, 0.43, IRON)


def pipe(b, x0, x1, y, z, r, col):
    """A long pipe, in chunk lengths like the walls, with a collar at each joint."""
    x = x0
    while x < x1 - 0.01:
        c = min(x1, x + cw.CHUNK)
        b.cyl(((x + c) / 2, y, z), r, c - x, "x", col, 8)
        b.cyl((c - 0.05, y, z), r * 1.25, 0.1, "x", IRON, 8)
        x = c


def rib(b, x, top, w=0.24, bottom=0.0):
    """One steel rib of the shell: up the back wall, bent across the ceiling."""
    b.box(x, x + w, BACK - 0.2, BACK, bottom, top - 0.9, GIRDER)
    b.hull([(x, BACK - 0.2, top - 0.9), (x + w, BACK - 0.2, top - 0.9), (x + w, BACK, top - 0.9), (x, BACK, top - 0.9),
            (x, BACK - 1.1, top), (x + w, BACK - 1.1, top), (x + w, BACK - 0.85, top), (x, BACK - 0.85, top)], GIRDER)
    b.box(x, x + w, FRONT + 0.1, BACK - 0.85, top - 0.2, top, GIRDER)


def landing(b):
    """Where the lift comes down: a rough concrete lock under a rain grate."""
    b.ao_ground = 0.0
    b.box(-1.6, S0, BACK, BACK + 0.3, 0.0, 9.0, N(0.8), "tex_bunker_wall")
    b.box(-1.6, S0, BACK - 0.03, BACK, 1.15, 1.3, hexcol("a8662a"))   # painted stripe
    b.ao_ground = None
    for x in (3.05, 5.35, 8.55):
        rib(b, x, 5.25)
    # the shaft up to the street: ladder, wet walls, cold light, a drain under it
    for i in range(18):
        b.box(4.55, 4.95, BACK - 0.16, BACK - 0.12, 0.5 + i * 0.4, 0.55 + i * 0.4, C["steel"])
    for x in (4.5, 4.95):
        b.box(x, x + 0.05, BACK - 0.16, BACK - 0.1, 0.3, 9.0, C["steel"])
    b.box(3.2, 5.2, 0.2, 2.4, 0.0, 0.015, IRON)
    for i in range(9):
        b.box(3.3 + i * 0.21, 3.4 + i * 0.21, 0.3, 2.3, 0.015, 0.03, C["steel"])
    b.lamp(4.2, 0.6, 5.0, "8fb8ff", 7.5, 2.4)
    pipe(b, -1.0, S0, BACK - 0.35, 4.1, 0.13, hexcol("6a4a3a"))
    pipe(b, -1.0, S0, BACK - 0.3, 3.75, 0.07, C["steel"])
    cw.card_at(b, "graffiti_b", 7.7, 1.5, BACK - 0.02, scale=cw.depth_scale(BACK), col=(0.4, 0.4, 0.42))


def shell(b):
    """Back walls, ribs, pipes and the wiring that ties both floors together."""
    # noodle shop: a timber stall built into a concrete room (unchanged)
    b.ao_ground = 0.0
    b.box(S0, M0, BACK, BACK + 0.3, 0.0, 4.3, N(0.8), "tex_bunker_wall")
    b.box(S0, M0, BACK - 0.06, BACK, 0.14, 2.3, N(0.75), "tex_wall_tiles")
    b.box(S0, M0, BACK - 0.1, BACK, 2.3, 2.4, WOOD)
    b.ao_ground = None
    for x in (9.6, 12.8, 16.0, 19.2):
        b.box(x, x + 0.16, BACK - 0.1, BACK, 0.0, 4.3, WOOD_DK)
    for x0, x1 in ((11.2, 18.6),):                       # slatted canopy over the bar
        b.box(x0, x1, 1.0, 1.12, 3.28, 3.42, WOOD)
        for i in range(int((x1 - x0) / 0.4)):
            b.box(x0 + i * 0.4, x0 + 0.12 + i * 0.4, 0.9, 3.6, 3.42, 3.48, WOOD_LT)
        for x in (x0, x1 - 0.12):
            b.box(x, x + 0.12, 1.0, 1.12, 0.0, 3.3, WOOD_DK)
    # inside the air duct over the shop (unchanged)
    b.box(S0, M0, BACK, BACK + 0.3, 4.3, 7.6, N(0.6), "tex_steel")
    for x in (10.5, 13.5, 16.5, 19.5):
        b.box(x, x + 0.18, BACK - 0.12, BACK, 4.75, 7.6, GIRDER)

    # stairwell hall (M0..OPS0, full height 0..C1)
    b.ao_ground = 0.0
    b.box(M0, OPS0, BACK, BACK + 0.3, 0.0, C1, N(0.82), "tex_bunker_wall")
    b.box(M0, OPS0, BACK - 0.03, BACK, 1.15, 1.3, hexcol("a8662a"))
    b.box(M0, OPS0, BACK - 0.03, BACK, F1 + 1.15, F1 + 1.3, hexcol("a8662a"))
    b.ao_ground = None
    rib(b, 22.45, C1)
    rib(b, 28.65, C1)
    switchback_stairs(b)

    # ground floor: Operations (OPS0..OPS1, z = 0..C0) with air-shaft fan behind the map table
    wx0, wx1, wz0, wz1 = 34.5, 38.5, 0.65, C0
    b.ao_ground = 0.0
    for x0, x1, z0, z1 in ((OPS0, wx0, 0.0, C0), (wx1, OPS1, 0.0, C0), (wx0, wx1, 0.0, wz0)):
        b.box(x0, x1, BACK, BACK + 0.3, z0, z1, N(0.85), "tex_bunker_wall")
    b.box(OPS0, OPS1, BACK - 0.03, BACK, 1.15, 1.3, hexcol("a8662a"))
    b.ao_ground = None
    for x in (33.6, 39.2, 44.8, 50.4, 56.0, 60.4):
        rib(b, x, C0)
    pipe(b, 39.0, OPS1, BACK - 0.4, 3.85, 0.16, hexcol("5a6a62"))
    pipe(b, 39.0, OPS1, BACK - 0.35, 3.45, 0.08, hexcol("6a4a3a"))
    pipe(b, OPS0, OPS1, 2.2, 4.15, 0.11, C["steel_dk"])

    # 1st floor: Living Quarters (OPS0..B1, z = F1..C1)
    b.ao_ground = F1
    b.box(OPS0, B1, BACK, BACK + 0.3, F1, C1, N(0.86), "tex_bunker_wall")
    # lounge & barracks wooden dado
    b.box(OPS0, W0, BACK - 0.05, BACK, F1, F1 + 1.0, N(0.85), "tex_planks_dark")
    b.box(OPS0, W0, BACK - 0.09, BACK, F1 + 1.0, F1 + 1.07, WOOD)
    # washroom: tiled to the ceiling pipes
    b.box(W0, W1, BACK - 0.06, BACK, F1, F1 + 2.9, N(0.95), "tex_wall_tiles")
    b.box(W0, W1, BACK - 0.1, BACK, F1 + 2.9, F1 + 3.0, hexcol("3a6a6a"))
    # washroom end wall with gap in front for wet footprints
    b.box(W1, W1 + 0.3, 0.7, BACK, F1, C1, N(0.8), "tex_wall_tiles")
    b.ao_ground = None
    for x in (33.5, 38.8, 44.4, 49.0, 53.8, 58.6, 63.4):
        rib(b, x, C1, 0.18, bottom=F1)
    for i in range(7):                                    # wet footprints into the hidden room
        fx, fy = W1 - 1.8 + i * 0.36, -0.12 + 0.2 * (i % 2)
        b.box(fx, fx + 0.2, fy, fy + 0.08, F1, F1 + 0.006, hexcol("9fc6c8"))
    pipe(b, B0, B1, BACK - 0.3, F1 + 4.05, 0.1, hexcol("6a4a3a"))
    cable(b, [(OPS0 + 0.3, 3.8, 3.6), (39.0, 3.8, 3.4), (48.0, 3.8, 3.5), (OPS1 - 0.2, 3.8, 3.3)], 0.03)


# What stands where: (piece, x, y, z, extra arguments). x runs along the level
# (metres; 1 m = 40 game pixels), y is how far back it stands, z is the floor.
# Interactive stations are 2D HubProp sprites in scenes/hub/safehouse.tscn so
# the 3D set stays strictly the stage architecture and non-station set dressing.
FURNITURE = [
    # lift landing
    ("bicycle", 6.1, 1.9, 0.0), ("generator", 6.6, 3.0, 0.0),
    ("noodle_sign", 8.0, 3.4, 2.35), ("gas_bottles", 8.2, 2.9, 0.0),
    # noodle bar
    ("drinks_fridge", 10.1, 2.9, 0.0), ("goods_shelf", 11.4, 3.3, 0.0), ("stove_range", 15.0, 3.0, 0.0),
    ("goods_shelf", 17.6, 3.3, 0.0, "shelf_bottles", 1.5, 1.6), ("noodle_counter", 14.9, 1.1, 0.0, 6.6),
    ("bar_stool", 12.5, 0.45, 0.0), ("bar_stool", 13.6, 0.45, 0.0), ("bar_stool", 14.9, 0.45, 0.0), ("bar_stool", 16.2, 0.45, 0.0),
    ("noodle_crate", 9.6, 1.4, 0.0), ("noodle_crate", 9.65, 1.45, 0.42),
    # ground floor: Operations (z = 0.0) — stations are 2D HubProps
    ("server_rack", 29.65, 3.1, 0.0),
    ("weapon_rack", 47.5, 3.75, 0.3),
    ("water_heater", 53.6, 2.9, 0.0),
    ("training_post", 55.5, 1.5, 0.0),
    # 1st floor: Lounge (z = F1 = 4.8)
    ("tv_stack", 31.0, 2.6, F1), ("sofa", 34.0, 1.7, F1), ("low_table", 34.0, 0.7, F1),
    ("goods_shelf", 36.75, 3.4, F1, "shelf_books", 1.5, 1.5),
    ("low_table", 41.2, 2.2, F1),
    # 1st floor: Barracks (z = F1 = 4.8) — bunks, rota & shrine are 2D HubProps
    ("footlocker", 45.7, 1.7, F1), ("footlocker", 48.4, 1.75, F1, "5a4632"),
    ("footlocker", 52.9, 1.7, F1, "3a4a5a"), ("mess_table", 51.0, 1.3, F1),
    ("lockers", 55.5, 3.2, F1),
    # 1st floor: Washroom (z = F1 = 4.8) — soak tub & rules are 2D HubProps
    ("washing_machine", 59.75, 2.9, F1), ("basins", 62.45, 3.2, F1), ("cubicle", 64.85, 2.7, F1),
    ("shower_stall", 66.35, 2.7, F1), ("shower_stall", 67.75, 2.7, F1, False),
    ("towel_rail", 60.0, 3.85, F1),
    # 1st floor: Hidden Runners' Room (z = F1 = 4.8) — runner wall is a 2D HubProp
    ("low_table", 72.0, 2.2, F1),
    ("noodle_crate", 69.7, 2.4, F1), ("noodle_crate", 69.75, 2.45, F1 + 0.42), ("footlocker", 69.8, 1.4, F1, "6a4a2a"),
    # attic / crawlspace over noodle shop
    ("noodle_crate", 11.2, 2.0, 4.75), ("noodle_crate", 11.9, 2.3, 4.75), ("noodle_crate", 11.5, 2.1, 5.17),
    ("goods_shelf", 16.0, 3.4, 4.75, "shelf_books", 1.4, 1.3), ("noodle_crate", 19.0, 2.4, 4.75),
]


def dress(b):
    for name, x, y, z, *extra in FURNITURE:
        PIECES[name](b, x, y, z, *extra)
    vent_fan(b, 36.5, BACK, 0.65)  # its blades turn, so they're a node in the scene
    # Ambient accent lamps where 2D station sprites stand so lighting stays rich
    b.lamp(36.5, 0.4, 1.3, "ff9a2e", 5.0, 1.2)   # map table glow
    b.lamp(44.0, 1.3, 1.3, "3ff0ff", 3.6, 1.2)   # save terminal crystal
    b.lamp(51.5, 1.8, 1.5, "ffc878", 4.2, 1.0)   # weapon workbench lamp
    b.lamp(38.75, 1.8, F1 + 1.1, "c478ff", 3.8, 1.0)  # jukebox glow
    # noodle bar: lanterns, menu, curtain, the tab book (unchanged)
    b.box(17.4, 17.72, 1.08, 1.34, 1.02, 1.07, hexcol("7a2f2a"))
    b.box(17.42, 17.7, 1.1, 1.32, 1.07, 1.085, CREAM)
    for i, x in enumerate((11.8, 13.6, 15.4, 17.2)):
        paper_lantern(b, x, 1.2, 4.1, ("ff9a50", "ffc060")[i % 2], light=i % 2 == 0, drop=1.05)
    panel(b, "menu_board", 12.7, 2.55, BACK - 0.1, 2.6, col=(0.6, 0.56, 0.52))
    panel(b, "menu_board", 17.9, 2.55, BACK - 0.1, 2.6, col=(0.6, 0.56, 0.52))
    panel(b, "photo_wall", 19.0, 1.35, BACK - 0.12, 1.9, col=(0.56, 0.54, 0.54))
    panel(b, "noren", 20.9, 1.95, 0.5, 1.7, 0.62, col=(0.8, 0.78, 0.8))
    b.box(19.95, 21.85, 0.5, 0.54, 2.55, 2.6, WOOD_LT)
    cage_bulb(b, 20.6, 1.6, 4.2, 1.0)
    cage_bulb(b, 7.0, 1.6, 5.2, 1.2, rng=7.5, energy=2.4)  # landing
    # stairwell lamps (both levels)
    cage_bulb(b, 25.6, 2.9, C0, 0.5, "ffd28a", rng=7.0, energy=2.8)
    b.lamp(26.8, -0.3, 2.0, "ffcf96", 5.5, 1.5)  # so the steps and whoever is on them can be seen
    b.lamp(24.2, -0.3, 4.0, "ffcf96", 5.0, 1.3)
    cage_bulb(b, 25.5, 1.4, C1 - 0.1, 0.8, "ffd28a", rng=7.0, energy=2.2)
    # ground floor: Operations
    for x in (32.5, 42.0, 51.5, 58.0):
        cage_bulb(b, x, 1.4, C0 - 0.1, 0.7, "ffd090", rng=8.5, energy=2.6)
    panel(b, "photo_wall", 44.0, 1.6, BACK - 0.16, 1.9, col=(0.56, 0.54, 0.54))
    b.box(54.49, 54.51, 1.99, 2.01, 2.0, C0, IRON)      # the punch bag's chain (the bag is a 2D prop)
    # 1st floor: Lounge
    cage_bulb(b, 34.0, 1.6, C1 - 0.1, 0.8, "ffc880", rng=8.0, energy=2.4)
    paper_lantern(b, 39.5, 1.6, C1 - 0.1, "ffb868", r=0.22, drop=0.7)
    b.box(32.2, 36.0, 0.2, 3.0, F1, F1 + 0.02, N(0.95), "tex_rug")
    panel(b, "poster_fight", 32.8, F1 + 1.9, BACK - 0.16, 0.8, col=(0.6, 0.58, 0.58))
    panel(b, "poster_band", 33.9, F1 + 1.85, BACK - 0.16, 0.8)
    # 1st floor: Barracks
    for x in (47.4, 51.0, 56.4):
        cage_bulb(b, x, 1.4, C1 - 0.1, 0.8, "ffb868", rng=8.0, energy=2.4)
    washing_line(b, 44.8, 48.0, 1.9, F1 + 3.6)
    washing_line(b, 52.2, 55.4, 2.1, F1 + 3.7)
    b.box(49.2, 52.8, 0.4, 3.0, F1, F1 + 0.02, N(0.8), "tex_rug")
    # 1st floor: Washroom
    panel(b, "bath_mural", 62.45, F1 + 2.52, BACK - 0.12, 3.6, col=(0.54, 0.54, 0.56))
    for x in (61.2, 66.4):
        cage_bulb(b, x, 1.4, C1 - 0.1, 0.7, "cfeaff", rng=7.5, energy=2.2)
    pipe(b, W0, W1, BACK - 0.5, F1 + 3.75, 0.09, BRASS)
    # duct: a little cold light through the grilles (unchanged)
    b.lamp(12.5, 1.5, 6.4, "8fb8ff", 5.0, 2.0)
    b.lamp(18.5, 1.5, 6.4, "8fb8ff", 5.0, 1.8)


PIECES = {f.__name__: f for f in (
    noodle_counter, bar_stool, stove_range, drinks_fridge, goods_shelf, noodle_crate,
    holo_table, mission_board, comms_rig, server_rack, save_terminal, weapon_rack, workbench,
    sofa, low_table, tv_stack, jukebox, vending_machine,
    bunk_bed, lockers, shrine_shelf, footlocker, mess_table, rota, basins, shower_stall, cubicle, soak_tub, washing_machine, towel_rail, runner_wall, training_post, water_heater,
    shelf_door, vault_hatch, big_window, vent_fan, fan_blades, freight_lift, blast_door, generator, noodle_sign, back_door, alley_gate, gas_bottles, bicycle)}


def build_kit(names):
    global KIT_DEPTH
    for name in names:
        KIT_DEPTH = next((f[2] for f in FURNITURE if f[0] == name), 0.0)
        cw.clear_scene()
        b = Builder(name, chunked=False)
        PIECES[name](b, 0.0, 0.0, 0.0)
        b.to_objects(cw.make_materials())
        cw.export_glb(os.path.join(KIT_DIR, f"{name}.glb"))
    print(f"kit: {len(names)} pieces in {KIT_DIR}")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    load_pieces()
    if argv and argv[0] == "--kit":
        build_kit(argv[1:] or list(PIECES))
        return
    with open(LAYOUT) as f:
        layout = json.load(f)
    cw.clear_scene()
    mats = cw.make_materials()
    root = bpy.data.objects.new("HubSafehouseSet", None)
    bpy.context.scene.collection.objects.link(root)
    b = Builder("hub")
    for s in layout["solids"]:
        solid(b, s)
    landing(b)
    shell(b)
    dress(b)
    objs = b.to_objects(mats, root)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    cw.export_glb(os.path.join(OUT_DIR, "hub_safehouse_set.glb"))
    if "--no-kit" in argv:
        return
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, "hub_safehouse_set.blend"), compress=True)
    print(f"set: {len([o for o in objs if o.type == 'MESH'])} meshes, {tris} triangles, "
          f"{len([o for o in objs if o.type == 'EMPTY'])} lamps")
    build_kit(list(PIECES))


if __name__ == "__main__":
    main()
