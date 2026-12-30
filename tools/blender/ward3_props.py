"""Ward-3's props as textured 3D models, wrapped in Robb's own paintings.

build_ward3.py places these; this file only knows what each thing looks like.
The skins come from tools/make_ward3_skins.py (assets/textures/ward3/prop_skins).

Every prop is a function: phone_box(b, x, y, z). b is the Builder, x runs along
the street, y away from the camera, z up, all in metres. (x, y, z) is the middle
of the prop's front edge, on the ground.

The four ways to wrap a skin round something:
    block      a box: a skin on the front, others on the sides and top
    slab       a box with any eight corners, for things that lean
    turned     something round, like a post or a bottle, from a list of heights and radii
    cut_out    a flat shape with a real thickness, cut along an outline in the painting
"""
import json
import math
import os
import random

import build_cinder_ward as cw
from build_cinder_ward import hexcol
from build_dock19 import bar

with open(os.path.join(cw.ROOT, "assets", "textures", "ward3", "prop_skins.json")) as _f:
    SKINS = json.load(_f)

LIT, GLOW = "cut_prop_skins", "glow_prop_skins"
PAINT = (0.95, 0.95, 1.0)  # how bright a painting stands under the ward's lamps
WHITE = (1.0, 1.0, 1.0)
STEEL, STEEL_DK = (0.34, 0.36, 0.42), (0.20, 0.21, 0.25)
WOOD = (0.44, 0.33, 0.25)
EMERALD = "34d399"


# ---------------------------------------------------------------- wrapping

def part(skin, left=0.0, top=0.0, right=1.0, bottom=1.0):
    """A piece of a skin, as fractions of it."""
    x0, y0, x1, y1 = SKINS[skin]
    w, h = x1 - x0, y1 - y0
    return (x0 + w * left, y0 + h * top, x0 + w * right, y0 + h * bottom)


def _rect(skin):
    return SKINS[skin] if isinstance(skin, str) else skin


def face(b, corners, uvs, col=PAINT, shade=1.0, mode=LIT):
    """One flat side: corners in metres, and where each one is in the skins picture."""
    bm = b._bm(sum(c[0] for c in corners) / len(corners), mode)
    if mode == LIT:
        shade *= b.paint_light
    f = bm.faces.new([bm.verts.new(c) for c in corners])
    cl, uv = bm.loops.layers.color["Col"], bm.loops.layers.uv["UVMap"]
    for loop, at in zip(f.loops, uvs):
        loop[cl] = (col[0] * shade, col[1] * shade, col[2] * shade, 1.0)
        loop[uv].uv = at


def panel(b, corners, skin, col=PAINT, shade=1.0, mode=LIT):
    """A skin on a four-cornered side: bottom left, bottom right, top right, top left."""
    x0, y0, x1, y1 = _rect(skin)
    x0, y0, x1, y1 = x0 + 0.05, y0 + 0.05, x1 - 0.05, y1 - 0.05
    face(b, corners, ((x0, y1), (x1, y1), (x1, y0), (x0, y0)), col, shade, mode)


def slab(b, c, front, side=None, top=None, back=None, col=PAINT, front_mode=LIT):
    """Eight corners: the bottom four, then the top four, both starting front left and going round.
    Without a side skin, a strip of the front's own edge goes round the corner."""
    side = side or part(front, 0.0, 0.0, 0.08, 1.0) if isinstance(front, str) else side or front
    top = top or (part(front, 0.0, 0.0, 1.0, 0.08) if isinstance(front, str) else front)
    panel(b, (c[0], c[1], c[5], c[4]), front, WHITE if front_mode == GLOW else col, 1.0, front_mode)
    panel(b, (c[1], c[2], c[6], c[5]), side, col, 0.78)
    panel(b, (c[3], c[0], c[4], c[7]), side, col, 0.78)
    panel(b, (c[2], c[3], c[7], c[6]), back or side, col, 0.6)
    panel(b, (c[4], c[5], c[6], c[7]), top, col, 1.1)
    panel(b, (c[3], c[2], c[1], c[0]), top, col, 0.5)


def block(b, x0, x1, y0, y1, z0, z1, front, side=None, top=None, back=None, col=PAINT, front_mode=LIT):
    slab(b, [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)],
         front, side, top, back, col, front_mode)


def turned(b, x, y, z, rings, skin, segs=10, col=PAINT, squash=1.0):
    """Something round standing at (x, y, z). rings = (height in metres, radius in metres,
    how far down the skin 0..1, half its width there 0..1), from the bottom up."""
    x0, y0, x1, y1 = _rect(skin)
    mid, half = (x0 + x1) / 2, (x1 - x0) / 2

    def at(ring, i):
        a = -math.pi / 2 + math.tau * i / segs
        h, r, v, w = ring
        return (x + r * math.cos(a), y + r * math.sin(a) * squash, z + h), (mid + half * w * 0.94 * math.cos(a), min(max(y0 + (y1 - y0) * v, y0 + 0.1), y1 - 0.1))

    for low, high in zip(rings, rings[1:]):
        for i in range(segs):
            if low[1] < 0.001 or high[1] < 0.001:
                pts = [at(low, i), at(low, i + 1), at(high, i)] if high[1] < 0.001 else [at(low, i), at(high, i + 1), at(high, i)]
            else:
                pts = [at(low, i), at(low, i + 1), at(high, i + 1), at(high, i)]
            n = math.cos(-math.pi / 2 + math.tau * (i + 0.5) / segs + math.pi / 2)
            face(b, [p for p, _ in pts], [t for _, t in pts], col, 0.78 + 0.22 * n)
    if rings[-1][1] > 0.001:
        lid = [at(rings[-1], i) for i in range(segs)]
        face(b, [p for p, _ in lid], [t for _, t in lid], col, 1.1)


def cut_out(b, x, y, z, outline, skin, scale, thick=0.04, wave=0.0, col=PAINT, origin=None):
    """A shape cut from a painting along an outline (pixels of that skin, clockwise from
    the top left) and given a thickness. origin is the pixel that lands on (x, z)."""
    x0, y0, x1, y1 = _rect(skin)
    ox, oy = origin or ((x1 - x0) / 2, y1 - y0)

    def spot(p, d):
        px, pz = x + (p[0] - ox) * scale, z + (oy - p[1]) * scale
        return (px, y + d + (math.sin(p[0] * 0.55) * wave * (p[1] / (y1 - y0)) if wave else 0.0), pz)

    uvs = [(x0 + p[0], y0 + p[1]) for p in outline]
    front = [spot(p, 0.0) for p in outline]
    back = [spot(p, thick) for p in outline]
    face(b, front[::-1], uvs[::-1], col)
    face(b, back, uvs, col, 0.6)
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        face(b, (front[i], front[j], back[j], back[i]), (uvs[i], uvs[j], uvs[j], uvs[i]), col, 0.8)


def rod(b, x0, z0, x1, z1, y, t=0.04, col=STEEL):
    bar(b, x0, z0, x1, z1, y, t, col, "tex_metal")


# ---------------------------------------------------------------- the street

def phone_box(b, x, y, z=0.0):
    """The one lit phone. The phone hangs on the side you can see."""
    w, d = 0.56, 1.1
    block(b, x - w - 0.05, x + w + 0.05, y - 0.05, y + d + 0.05, z, z + 0.14, "phone_rust")
    block(b, x - w, x + w, y, y + d, z + 0.14, z + 2.3, "phone_front", "phone_side", "phone_rust")
    for cx in (x - w, x + w):  # posts at the corners, standing proud of the glass
        for cy in (y, y + d):
            block(b, cx - 0.06, cx + 0.06, cy - 0.06, cy + 0.06, z + 0.14, z + 2.32, part("phone_rust", 0, 0, 0.3, 1))
    block(b, x - w - 0.04, x + w + 0.04, y - 0.04, y + d + 0.04, z + 2.3, z + 2.6, "phone_rust")
    px = x - w + 0.08
    panel(b, ((px, y - 0.05, z + 2.36), (x + w - 0.08, y - 0.05, z + 2.36), (x + w - 0.08, y - 0.05, z + 2.54), (px, y - 0.05, z + 2.54)), "phone_sign", WHITE, 1.0, GLOW)
    block(b, x - w - 0.12, x + w + 0.12, y - 0.12, y + d + 0.12, z + 2.6, z + 2.7, "phone_rust")
    m = y + d / 2
    b.taper(x, m, z + 2.7, z + 2.86, w + 0.06, d / 2 + 0.06, w * 0.5, d * 0.25, (0.24, 0.2, 0.2), "tex_metal")
    b.box(x + w - 0.02, x + w + 0.03, y + 0.16, y + 0.2, z + 0.95, z + 1.3, STEEL, "tex_metal")


def street_clock(b, x, y, z, face_z, r=0.46):
    """A street clock with a painted face. The game draws the hands (StoppedClock) on top."""
    tall = face_z - z
    k = (tall - r) / 158.0  # one pixel of the painted post, in metres
    rings = [((240 - v) * k, w * k, (v - 82) / 158.0, w / 18.0) for v, w in
             ((240, 17), (231, 17), (228, 13), (222, 12), (190, 9), (185, 11), (176, 7), (170, 8), (166, 5), (102, 5), (98, 8), (90, 6), (82, 7))]
    turned(b, x, y + r * 0.55, z, rings, "clock_post", 10)
    for side in (-1, 1):  # the scrolls under and over it
        for s, top in ((-1, False), (1, True)):
            cx, cz = x + side * r * 0.62, face_z + s * r * 1.12
            pts = [(cx + math.cos(a) * r * 0.24 * side, cz + math.sin(a) * r * 0.24) for a in (0.2, 1.3, 2.4, 3.5, 4.6)]
            for p, q in zip(pts, pts[1:]):
                rod(b, p[0], p[1], q[0], q[1], y + r * 0.45, 0.035, STEEL_DK)
    segs = 20
    x0, y0, x1, y1 = SKINS["clock_face"]
    mx, my, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2 - 0.5, (y1 - y0) / 2 - 1.5
    for fy, way in ((y, 1), (y + r * 1.1, -1)):
        ring = [(math.cos(math.tau * i / segs), math.sin(math.tau * i / segs)) for i in range(segs)]
        pts = [(x + c * r, fy, face_z + s * r) for c, s in ring]
        uvs = [(mx + c * hx * way, my - s * hy) for c, s in ring]
        face(b, pts[::-1] if way < 0 else pts, uvs[::-1] if way < 0 else uvs, (0.8, 0.8, 0.8))
    b.cyl((x, y + r * 0.55, face_z), r * 1.1, r * 0.98, "y", (0.26, 0.22, 0.22), segs, "tex_metal")
    turned(b, x, y + r * 0.55, face_z + r * 1.05, [(0, r * 0.3, 0.9, 0.5), (r * 0.18, r * 0.12, 0.6, 0.3), (r * 0.3, r * 0.16, 0.6, 0.3), (r * 0.75, 0, 0.5, 0.1)], "clock_post", 8)


def lamp_post(b, x, z, y, light):
    """A street lamp: a turned iron post, an arm, and a hooded light."""
    turned(b, x, y, z, [(0, 0.17, 1.0, 0.95), (0.1, 0.17, 0.94, 0.95), (0.16, 0.12, 0.9, 0.7), (0.55, 0.09, 0.68, 0.5), (0.62, 0.11, 0.62, 0.6), (0.7, 0.055, 0.55, 0.3), (3.3, 0.045, 0.1, 0.3)], "clock_post", 8)
    b.box(x - 0.46, x + 0.46, y - 0.2, y + 0.12, z + 3.34, z + 3.42, STEEL_DK, "tex_metal")
    for s in (-1, 1):  # two lit glasses under the hood
        b.taper(x + s * 0.2, y - 0.05, z + 3.12, z + 3.3, 0.07, 0.07, 0.13, 0.11, tuple(c + (1 - c) * 0.3 for c in hexcol(light)), "neon")
    b.hull([(x - 0.42, y - 0.18, z + 3.42), (x + 0.42, y - 0.18, z + 3.42), (x + 0.42, y + 0.1, z + 3.42), (x - 0.42, y + 0.1, z + 3.42),
            (x - 0.2, y - 0.1, z + 3.54), (x + 0.2, y - 0.1, z + 3.54), (x + 0.2, y + 0.04, z + 3.54), (x - 0.2, y + 0.04, z + 3.54)], STEEL_DK, "tex_metal")
    b.box(x - 0.38, x + 0.38, y - 0.17, y + 0.06, z + 3.28, z + 3.34, hexcol(light), "neon")
    for s in (-1, 1):
        rod(b, x + s * 0.05, z + 3.05, x + s * 0.3, z + 3.32, y - 0.02, 0.03, STEEL_DK)
    b.lamp(x, -0.3, z + 2.6, light, 6.0, 0.95)


def bench(b, x, y, z=0.0, w=2.0):
    seat = ("wood", "table_wood")
    for k in range(3):
        block(b, x - w / 2, x + w / 2, y + k * 0.15, y + 0.12 + k * 0.15, z + 0.44, z + 0.49, seat[k % 2], col=(0.62, 0.5, 0.42))
    for k in range(3):
        lean = 0.46 + k * 0.035
        block(b, x - w / 2, x + w / 2, y + lean, y + lean + 0.045, z + 0.58 + k * 0.17, z + 0.71 + k * 0.17, seat[k % 2], col=(0.6, 0.48, 0.4))
    for sx in (x - w / 2 + 0.16, x + w / 2 - 0.2):  # cast-iron ends
        b.box(sx, sx + 0.05, y + 0.02, y + 0.07, z, z + 0.44, STEEL_DK, "tex_metal")
        b.box(sx, sx + 0.05, y + 0.5, y + 0.57, z, z + 1.05, STEEL_DK, "tex_metal")
        b.box(sx, sx + 0.05, y, y + 0.54, z + 0.39, z + 0.44, STEEL_DK, "tex_metal")
        b.box(sx - 0.01, sx + 0.06, y - 0.02, y + 0.52, z + 0.66, z + 0.7, STEEL_DK, "tex_metal")


def bus_shelter(b, x0, x1, y0, y1, top):
    """What stands under the shelter's roof: posts, three panes (one broken), a bench."""
    for px in (x0 + 0.08, x1 - 0.2):
        for py in (y0, y1):
            block(b, px, px + 0.12, py, py + 0.12, 0.0, top, "shelter_post")
            b.box(px - 0.07, px + 0.19, py - 0.07, py + 0.19, 0.0, 0.07, STEEL_DK, "tex_metal")
    n, skins = 3, ("glass_dirty", "glass_clean", "glass_broken")
    w = (x1 - x0 - 0.4) / n
    for k in range(n):
        px = x0 + 0.2 + k * w
        lo, hi = 0.42, top - 0.32
        for a, c in ((y1, 1.0), (y1 + 0.03, 0.6)):
            pts = ((px + 0.05, a, lo), (px + w - 0.05, a, lo), (px + w - 0.05, a, hi), (px + 0.05, a, hi))
            panel(b, pts if c == 1.0 else (pts[1], pts[0], pts[3], pts[2]), skins[k], (0.84, 0.91, 0.95), c)
        for z in (lo - 0.1, hi):
            block(b, px, px + w, y1 - 0.03, y1 + 0.08, z, z + 0.1, "shelter_beam")
        block(b, px - 0.04, px + 0.05, y1 - 0.03, y1 + 0.08, 0.3, top, "shelter_post")
    block(b, x0 - 0.03, x1 + 0.03, y0 - 0.12, y0 - 0.02, top - 0.24, top, "shelter_beam")
    mid = (x0 + x1) / 2 + 0.3
    block(b, mid - 0.95, mid + 0.95, y1 - 0.62, y1 - 0.2, 0.46, 0.54, "shelter_bench")
    for bx in (mid - 0.7, mid + 0.6):
        block(b, bx, bx + 0.1, y1 - 0.5, y1 - 0.3, 0.0, 0.46, "shelter_post")


def poster_board(b, x, y, z=0.0):
    """A board on two posts. The bigger papers stand off it, the way damp paper does."""
    w, lo, hi = 0.86, 0.72, 1.88
    for px in (x - 0.62, x + 0.5):
        block(b, px, px + 0.13, y + 0.02, y + 0.14, z, z + hi + 0.12, "poster_post")
    block(b, x - w, x + w, y - 0.06, y + 0.03, z + lo, z + hi, "poster_board")
    for zz in (lo - 0.05, hi):
        block(b, x - w - 0.04, x + w + 0.04, y - 0.1, y + 0.06, z + zz, z + zz + 0.06, "wood", col=(0.4, 0.32, 0.27))
    for sx in (x - w - 0.04, x + w - 0.02):
        block(b, sx, sx + 0.06, y - 0.1, y + 0.06, z + lo, z + hi, "poster_post")
    for l, t, r, bt in ((0.29, 0.32, 0.48, 0.65), (0.10, 0.17, 0.25, 0.44), (0.70, 0.15, 0.88, 0.50), (0.63, 0.60, 0.79, 0.86), (0.52, 0.16, 0.63, 0.32)):
        px, pz, k = x - w + 2 * w * l, z + hi - (hi - lo) * bt, 2 * w * (r - l)
        tall = (hi - lo) * (bt - t)
        slab(b, [(px, y - 0.1, pz), (px + k, y - 0.085, pz), (px + k, y - 0.075, pz), (px, y - 0.09, pz),
                 (px, y - 0.07, pz + tall), (px + k, y - 0.07, pz + tall), (px + k, y - 0.06, pz + tall), (px, y - 0.06, pz + tall)], part("poster_board", l, t, r, bt))


def missing_posters(b, x, y, z):
    """Faces on a wall, each its own sheet of paper."""
    s = 1 / 60.0
    papers = (((9, 3), (56, 3), (56, 68), (9, 68)), ((84, 3), (125, 3), (125, 51), (84, 51)), ((51, 30), (98, 30), (98, 93), (51, 93)),
              ((81, 70), (120, 70), (120, 118), (81, 118)), ((24, 78), (58, 78), (58, 122), (24, 122)), ((3, 72), (28, 72), (28, 105), (3, 105)))
    for i, p in enumerate(papers):
        cut_out(b, x, y - 0.02 - 0.012 * (i % 4), z, p, "posters", s, 0.012, col=(0.68, 0.68, 0.75))


def door(b, x, y, z, skin, light=None, wide=None, step=True):
    """A real door in a real frame: the leaf stands back from the wall, with a step and a handle."""
    x0, y0, x1, y1 = SKINS[skin]
    tall = (y1 - y0) / 2 / 20.0 * (12 + y) / 12
    w = (x1 - x0) / 2 / 20.0 * (12 + y) / 12 / 2
    block(b, x - w, x + w, y - 0.04, y + 0.06, z, z + tall, skin, col=(0.70, 0.65, 0.65))
    for s in (-1, 1):
        a, c = sorted((x + s * w, x + s * (w + 0.13)))
        b.box(a, c, y - 0.16, y + 0.2, z, z + tall + 0.12, (0.4, 0.4, 0.44), "tex_pale_stone")
    b.box(x - w - 0.2, x + w + 0.2, y - 0.2, y + 0.2, z + tall, z + tall + 0.16, (0.42, 0.42, 0.46), "tex_pale_stone")
    b.box(x - w - 0.1, x + w + 0.1, y - 0.34, y, z, z + 0.06, (0.36, 0.36, 0.4), "tex_concrete")
    b.box(x + w * 0.62, x + w * 0.8, y - 0.1, y - 0.04, z + tall * 0.44, z + tall * 0.47, (0.6, 0.52, 0.36), "tex_metal")
    if light:
        b.box(x - 0.5, x + 0.5, y - 0.3, y - 0.12, z + tall + 0.24, z + tall + 0.32, hexcol(light), "neon")
        b.box(x - 0.56, x + 0.56, y - 0.34, y + 0.1, z + tall + 0.32, z + tall + 0.38, STEEL_DK, "tex_metal")
        b.lamp(x, y - 1.1, z + 2.0, light, 4.5, 0.9)
    if step:  # False for a door nobody can use
        cw.doorstep(b, x, y - 0.04, z, w * 2, tex="tex_concrete")


def sign(b, skin, x, z, y, light, rng=5.0, energy=0.9, scale=1.0):
    """A painted enamel plate on brackets, with a lamp hood over it."""
    x0, y0, x1, y1 = SKINS[skin]
    k = scale * (12 + y) / 12 / 80.0
    w, h = (x1 - x0) * k / 2, (y1 - y0) * k
    block(b, x - w, x + w, y - 0.05, y + 0.03, z, z + h, skin, col=PAINT, front_mode=GLOW)
    b.box(x - w - 0.05, x + w + 0.05, y + 0.03, y + 0.1, z - 0.05, z + h + 0.05, STEEL_DK, "tex_metal")
    for s in (-0.6, 0.6):
        b.box(x + s * w - 0.03, x + s * w + 0.03, y + 0.1, y + 0.9, z + h * 0.5, z + h * 0.5 + 0.06, STEEL_DK, "tex_metal")
        rod(b, x + s * w, z + h, x + s * w, z + h + 0.18, y - 0.02, 0.03, STEEL_DK)
        b.box(x + s * w - 0.2, x + s * w + 0.2, y - 0.3, y + 0.02, z + h + 0.16, z + h + 0.22, STEEL_DK, "tex_metal")
        b.box(x + s * w - 0.16, x + s * w + 0.16, y - 0.27, y - 0.08, z + h + 0.13, z + h + 0.16, hexcol(light), "neon")
    b.lamp(x, y - 1.0, z + h / 2, light, rng, energy)


def line_map(b, x, y, z, legs=False):
    w, h = 0.95, 1.0
    block(b, x - w, x + w, y - 0.05, y + 0.03, z, z + h, "line_map")
    for zz in (z - 0.05, z + h):
        b.box(x - w - 0.05, x + w + 0.05, y - 0.09, y + 0.06, zz, zz + 0.05, STEEL, "tex_metal")
    for sx in (x - w - 0.05, x + w):
        b.box(sx, sx + 0.05, y - 0.09, y + 0.06, z - (1.0 if legs else 0.0), z + h, STEEL, "tex_metal")


def laundry(b, x, y, z):
    """A line with somebody's washing on it, five pieces, each hanging its own way."""
    s = 1 / 40.0
    width = 236 * s / 2
    pts = [(x - width + i * width / 4, z + 118 * s - 0.1 * math.sin(math.pi * i / 8)) for i in range(9)]
    for p, q in zip(pts, pts[1:]):
        rod(b, p[0], p[1], q[0], q[1], y, 0.018, (0.5, 0.44, 0.36))
    clothes = (((14, 14), (26, 18), (40, 14), (57, 26), (53, 44), (46, 40), (52, 100), (34, 102), (15, 98), (16, 42), (9, 45), (4, 28)),
               ((70, 22), (78, 27), (90, 28), (98, 22), (102, 44), (101, 88), (82, 91), (66, 88), (68, 46), (64, 38)),
               ((111, 27), (134, 26), (134, 54), (131, 85), (125, 60), (117, 66), (110, 62)),
               ((152, 26), (180, 26), (183, 70), (185, 112), (168, 114), (166, 62), (163, 114), (148, 113), (150, 66)),
               ((193, 20), (203, 23), (214, 19), (226, 32), (221, 46), (219, 73), (197, 74), (197, 44), (189, 42)))
    for i, p in enumerate(clothes):
        cut_out(b, x, y + 0.05 * ((i * 2) % 3 - 1), z, p, "laundry", s, 0.03, 0.07, col=(0.85, 0.85, 0.92))


def leaf_clump(b, x, y, z, r, seed, flat=0.8, col=(0.65, 0.81, 0.68)):
    """A rough ball of leaves."""
    rnd = random.Random(seed)
    x0, y0, x1, y1 = SKINS["leaves"]
    segs, rows = 7, 5
    pts = {}
    for j in range(rows + 1):
        for i in range(segs):
            t = math.pi * j / rows
            k = r * (rnd.uniform(0.82, 1.14) if 0 < j < rows else 1.0)
            a = math.tau * (i + 0.5 * (j % 2)) / segs
            pts[j, i] = (x + k * math.sin(t) * math.cos(a), y + k * math.sin(t) * math.sin(a), z - k * flat * math.cos(t))

    def at(j, i):
        return pts[j, i % segs]

    def uv(j, i):
        u = abs((i / segs * 2 + seed * 0.37) % 2 - 1)
        return (x0 + 1 + (x1 - x0 - 2) * u, y1 - 1 - (y1 - y0 - 2) * j / rows)

    for j in range(rows):
        for i in range(segs):
            up = 0.6 + 0.5 * j / rows
            if j % 2:
                tris = (((j, i), (j, i + 1), (j + 1, i + 1)), ((j, i), (j + 1, i + 1), (j + 1, i)))
            else:
                tris = (((j, i), (j, i + 1), (j + 1, i)), ((j, i + 1), (j + 1, i + 1), (j + 1, i)))
            for t in tris:
                c = [at(*p) for p in t]
                if len({tuple(round(v, 4) for v in p) for p in c}) == 3:
                    face(b, c, [uv(*p) for p in t], col, up)


def tree(b, x, y, z, seed=1):
    """A street tree with lights in it, its leaves stopped halfway down."""
    turned(b, x, y, z, [(0, 0.34, 1.0, 0.12), (0.2, 0.2, 0.92, 0.08), (1.3, 0.14, 0.8, 0.06), (2.1, 0.12, 0.74, 0.05)], "tree", 7, (0.4, 0.36, 0.34))
    for s, h, e in ((-0.9, 2.6, 1), (0.95, 2.8, 2), (0.2, 3.2, 3)):
        rod(b, x, z + 1.5, x + s, z + h, y - 0.05, 0.1, (0.3, 0.22, 0.18))
    rnd = random.Random(seed)
    for i, (dx, dy, dz, r) in enumerate(((-1.05, 0.0, 2.6, 0.85), (1.05, 0.1, 2.7, 0.9), (0.0, -0.35, 2.9, 1.0), (-0.55, 0.3, 3.5, 0.85), (0.6, 0.2, 3.6, 0.85), (0.0, 0.1, 4.1, 0.75))):
        leaf_clump(b, x + dx, y + dy, z + dz, r, seed * 10 + i)
        for _ in range(5):  # the lights somebody strung up for a festival
            a, t = rnd.uniform(-2.6, -0.5), rnd.uniform(0.5, 2.2)
            lx, ly, lz = x + dx + r * math.sin(t) * math.cos(a), y + dy + r * math.sin(t) * math.sin(a) - 0.05, z + dz - r * 0.8 * math.cos(t)
            b.box(lx - 0.035, lx + 0.035, ly - 0.035, ly + 0.035, lz - 0.035, lz + 0.035, hexcol("ffd98a"), "neon")
    for _ in range(9):
        lx, ly, lz = x + rnd.uniform(-1.6, 1.6), y + rnd.uniform(-1.0, 0.4), z + rnd.uniform(0.5, 1.9)
        cut_out(b, lx, ly, lz, ((60, 60), (66, 58), (70, 63), (64, 66)), "tree", 0.02, 0.01, origin=(65, 62), col=(0.6, 0.7, 0.6))


def planter(b, x, y, z=0.0, seed=1):
    front = part("planter", 0.02, 0.56, 0.98, 0.96)
    block(b, x - 1.3, x + 1.3, y, y + 0.7, z + 0.06, z + 0.58, front, part("planter", 0.02, 0.56, 0.3, 0.96), part("planter", 0.1, 0.62, 0.9, 0.7))
    for s in (-1, 1):
        b.box(x + s * 1.1 - 0.1, x + s * 1.1 + 0.1, y + 0.05, y + 0.65, z, z + 0.06, WOOD, "tex_timber")
    for i in range(5):
        leaf_clump(b, x - 1.0 + i * 0.5, y + 0.34 + 0.05 * (i % 2), z + 0.72, 0.36 + 0.05 * (i % 3), seed * 7 + i)


def stone_lantern(b, x, y, z=0.0):
    s = 1.95 / 114.0
    def r(v, w):
        return ((114 - v) * s, w * s, v / 114.0, w / 25.5)
    turned(b, x, y + 0.35, z, [r(114, 20), r(104, 20), r(100, 15), r(74, 13), r(70, 15), r(62, 17), r(58, 21), r(52, 19)], "lantern", 6)
    for a in range(6):  # six thin pillars round the flame
        t = math.tau * (a + 0.5) / 6
        px, py = x + 0.17 * math.cos(t), y + 0.35 + 0.17 * math.sin(t)
        block(b, px - 0.035, px + 0.035, py - 0.035, py + 0.035, z + 62 * s, z + 82 * s, part("lantern", 0.4, 0.7, 0.55, 0.86))
    b.gem((x, y + 0.35, z + 72 * s), 0.08, 0.13, hexcol("ffc46b"))
    turned(b, x, y + 0.35, z, [r(32, 14), r(28, 25), r(24, 23), r(16, 11), r(12, 5), r(8, 7), r(1, 0)], "lantern", 6)


# ---------------------------------------------------------------- the clinic

def crates(b, x, y, z=0.0, turn=0.08):
    """Two of Archon's cases, one on the other, not quite straight."""
    def turned_box(cx, cy, z0, w, d, h, a, front, side, top):
        def at(px, py, pz):
            return (cx + px * math.cos(a) - py * math.sin(a), cy + px * math.sin(a) + py * math.cos(a), pz)
        c = [at(px, py, pz) for pz in (z0, z0 + h) for px, py in ((-w, -d), (w, -d), (w, d), (-w, d))]
        slab(b, c, front, side, top, col=(0.62, 0.62, 0.66))
        for px in (-w, w):  # corner guards
            for zz in (z0, z0 + h - 0.09):
                p = at(px, -d, zz)
                b.box(p[0] - 0.05, p[0] + 0.05, p[1] - 0.03, p[1] + 0.07, zz, zz + 0.09, STEEL, "tex_metal")
    turned_box(x, y + 0.42, z, 0.62, 0.42, 0.8, turn, "crate_front", "crate_side", "case_top")
    turned_box(x - 0.08, y + 0.45, z + 0.8, 0.44, 0.32, 0.56, -turn * 1.8, "case_front", "case_side", "case_top")


def bottle(b, x, y, z, skin, k):
    x0, y0, x1, y1 = SKINS[skin]
    h, w = (y1 - y0) * k, (x1 - x0) * k / 2
    turned(b, x, y, z, [(0, w * 0.96, 0.98, 0.9), (h * 0.62, w * 0.96, 0.38, 0.9), (h * 0.76, w * 0.45, 0.24, 0.45), (h * 0.84, w * 0.45, 0.16, 0.45), (h * 0.86, w * 0.55, 0.12, 0.5), (h, w * 0.5, 0.02, 0.5)], skin, 8)


def blanket_table(b, x, y, z=0.0):
    """A folding table with blankets nobody has come back for, and water."""
    w, d, t = 0.98, 0.7, z + 0.78
    block(b, x - w, x + w, y, y + d, t - 0.05, t, "table_edge", top=part("case_top", 0.1, 0.1, 0.9, 0.9))
    for s in (-1, 1):
        lx = x + s * (w - 0.18)
        for ly in (y + 0.06, y + d - 0.1):
            rod(b, lx, t - 0.05, lx + s * 0.08, z + 0.3, ly, 0.035)
            rod(b, lx + s * 0.08, z + 0.3, lx + s * 0.02, z, ly, 0.035)
        b.box(lx + s * 0.06 - 0.015, lx + s * 0.06 + 0.015, y + 0.06, y + d - 0.06, z + 0.3, z + 0.33, STEEL, "tex_metal")
        rod(b, lx, z + 0.42, x + s * 0.2, t - 0.05, y + d / 2, 0.025)
    for k, (zz, sh) in enumerate(((0.0, 0.0), (0.19, 0.02))):
        block(b, x - 0.76 + sh, x - 0.02 + sh, y + 0.08, y + 0.58, t + zz, t + zz + 0.18, part("blankets", 0, 0.55 - 0.45 * k, 1, 0.98 - 0.45 * k), part("blankets", 0.6, 0.55 - 0.45 * k, 1.0, 0.98 - 0.45 * k), part("blankets", 0.45, 0.02, 0.98, 0.3))
    for i, (dx, dy, skin) in enumerate(((0.2, 0.2, "bottle_wide"), (0.4, 0.42, "bottle_tall"), (0.55, 0.22, "bottle_wide"), (0.76, 0.34, "bottle_small"))):
        bottle(b, x + dx, y + dy, t, skin, 0.0125)


def cradle(b, x, y, z=0.0):
    """An empty cradle: a white bed with a glass lid, humming to nobody."""
    w, d = 1.45, 0.95
    lo, hi = z + 0.16, z + 0.62
    slab(b, [(x - w + 0.08, y + 0.06, lo), (x + w - 0.08, y + 0.06, lo), (x + w - 0.08, y + d - 0.06, lo), (x - w + 0.08, y + d - 0.06, lo),
             (x - w, y, hi), (x + w, y, hi), (x + w, y + d, hi), (x - w, y + d, hi)], part("cradle", 0.02, 0.48, 0.98, 0.86), part("cradle", 0.02, 0.5, 0.14, 0.84), part("cradle", 0.3, 0.46, 0.7, 0.54), col=(0.6, 0.6, 0.64))
    slab(b, [(x - w * 0.78, y + 0.08, hi), (x + w * 0.9, y + 0.08, hi), (x + w * 0.9, y + d - 0.08, hi), (x - w * 0.78, y + d - 0.08, hi),
             (x - w * 0.72, y + 0.24, hi + 0.36), (x + w * 0.5, y + 0.24, hi + 0.36), (x + w * 0.5, y + d - 0.24, hi + 0.36), (x - w * 0.72, y + d - 0.24, hi + 0.36)],
         part("cradle", 0.16, 0.08, 0.86, 0.42), part("cradle", 0.3, 0.1, 0.5, 0.4), part("cradle", 0.3, 0.08, 0.8, 0.2))
    slab(b, [(x - w, y, hi), (x - w * 0.76, y, hi), (x - w * 0.76, y + d, hi), (x - w, y + d, hi),
             (x - w * 0.94, y + 0.1, hi + 0.42), (x - w * 0.72, y + 0.1, hi + 0.42), (x - w * 0.72, y + d - 0.1, hi + 0.42), (x - w * 0.94, y + d - 0.1, hi + 0.42)], part("cradle", 0.02, 0.1, 0.1, 0.5))
    for s in (-1, 1):
        block(b, x + s * (w - 0.3) - 0.14, x + s * (w - 0.3) + 0.14, y + 0.12, y + d - 0.12, z, lo + 0.02, part("cradle", 0.04, 0.86, 0.14, 0.98))
    b.box(x - w * 0.6, x - w * 0.36, y - 0.012, y, z + 0.5, z + 0.54, hexcol("bfe8ff"), "neon")


def bed_roll(b, x, y, z=0.0):
    """Somebody's bed on a pallet: a mattress, a blanket pulled off it, a roll at one end."""
    for k in range(3):
        b.box(x - 1.3, x + 1.3, y + 0.02 + k * 0.32, y + 0.14 + k * 0.32, z, z + 0.12, WOOD, "tex_timber")
    for k in range(7):
        b.box(x - 1.32 + k * 0.38, x - 1.02 + k * 0.38, y, y + 0.82, z + 0.12, z + 0.17, WOOD, "tex_timber")
    cloth = part("bed_roll", 0.35, 0.36, 0.62, 0.62)
    slab(b, [(x - 0.8, y + 0.03, z + 0.17), (x + 1.25, y + 0.03, z + 0.17), (x + 1.25, y + 0.8, z + 0.17), (x - 0.8, y + 0.8, z + 0.17),
             (x - 0.8, y + 0.1, z + 0.4), (x + 1.2, y + 0.1, z + 0.32), (x + 1.2, y + 0.74, z + 0.32), (x - 0.8, y + 0.74, z + 0.4)], cloth, cloth, cloth)
    slab(b, [(x + 0.68, y + 0.12, z + 0.32), (x + 1.2, y + 0.16, z + 0.32), (x + 1.2, y + 0.7, z + 0.32), (x + 0.68, y + 0.7, z + 0.32),
             (x + 0.74, y + 0.2, z + 0.48), (x + 1.14, y + 0.22, z + 0.46), (x + 1.14, y + 0.62, z + 0.46), (x + 0.74, y + 0.62, z + 0.48)], part("bed_roll", 0.68, 0.2, 0.92, 0.6))
    x0, y0, x1, y1 = part("bed_roll", 0.04, 0.1, 0.3, 0.66)
    cx, cz, r, n = x - 1.02, z + 0.42, 0.25, 10
    ring = [(math.cos(math.tau * i / n), math.sin(math.tau * i / n)) for i in range(n)]
    face(b, [(cx + c * r, y + 0.04, cz + s * r) for c, s in ring], [((x0 + x1) / 2 + c * (x1 - x0) / 2, (y0 + y1) / 2 - s * (y1 - y0) / 2) for c, s in ring])
    for i in range(n):
        (c0, s0), (c1, s1) = ring[i], ring[(i + 1) % n]
        panel(b, ((cx + c1 * r, y + 0.04, cz + s1 * r), (cx + c0 * r, y + 0.04, cz + s0 * r), (cx + c0 * r, y + 0.8, cz + s0 * r), (cx + c1 * r, y + 0.8, cz + s1 * r)), cloth, PAINT, 0.7 + 0.3 * max(s0, 0))


# ---------------------------------------------------------------- the Scar

def pylon(b, x, y, z=0.0, scale=1 / 80.0, ring=True):
    """One of the posts Archon drove into the edge of the Scar: a core on three legs."""
    H = 232
    def rg(v, w):
        return ((H - v) * scale, w * scale, v / H, w / 84.0)
    cy = y + 0.45
    turned(b, x, cy, z, [rg(168, 8), rg(150, 14), rg(120, 18), rg(116, 23), rg(84, 24), rg(80, 27), rg(66, 25), rg(62, 16)], "pylon", 10)
    for a in range(4):
        t = math.tau * (a + 0.5) / 4
        px, py = x + 12 * scale * math.cos(t), cy + 12 * scale * math.sin(t)
        block(b, px - 0.03, px + 0.03, py - 0.03, py + 0.03, z + (H - 64) * scale, z + (H - 16) * scale, part("pylon", 0.47, 0.1, 0.53, 0.26))
    b.cyl((x, cy, z + (H - 40) * scale), 7 * scale, 46 * scale, "z", tuple(c * 0.7 for c in hexcol(EMERALD)), 8, "neon")
    turned(b, x, cy, z, [rg(18, 20), rg(6, 20), rg(5, 9), rg(0, 8)], "pylon", 10)
    for a in (-math.pi / 2, math.pi / 6, 5 * math.pi / 6):  # the legs: thigh, shin and foot
        cs, sn = math.cos(a), math.sin(a)
        def limb(r0, v0, r1, v1, w, d, skin):
            c = []
            for r, v in ((r0, v0), (r1, v1)):
                for u, q in ((-w, d), (w, d), (w, -d), (-w, -d)):
                    c.append((x + (r + q) * scale * cs - u * scale * sn, cy + (r + q) * scale * sn + u * scale * cs, z + (H - v) * scale))
            slab(b, c, skin)
        thigh, shin = part("pylon", 0.44, 0.49, 0.55, 0.71), part("pylon", 0.47, 0.73, 0.53, 0.86)
        limb(50, 162, 26, 92, 10, 7, thigh)
        limb(64, 212, 48, 156, 7, 5, shin)
        limb(66, 231, 66, 218, 15, 15, part("pylon", 0.42, 0.95, 0.58, 0.995))
        limb(66, 218, 65, 204, 7, 8, part("pylon", 0.45, 0.88, 0.55, 0.94))
        px, py = x + 26 * scale * cs, cy + 26 * scale * sn
        b.cyl((px, py, z + (H - 94) * scale), 9 * scale, 16 * scale, "x" if abs(sn) > 0.8 else "y", STEEL, 8, "tex_metal")
    if ring:
        n, r = 20, 46 * scale
        for i in range(n):
            t0, t1 = math.tau * i / n, math.tau * (i + 1) / n
            zz = z + (H - 38) * scale
            c = [(x + k * math.cos(t), cy + k * math.sin(t), h) for h in (zz, zz + 0.05) for k, t in ((r, t0), (r, t1), (r - 0.06, t1), (r - 0.06, t0))]
            b.hull(c, tuple(v * 0.9 for v in hexcol("5cf0b4")), "neon")


def rock_chunk(b, x, y, z, w, d, h, seed=1, lit=True, kerb=False):
    """A lump of the street hanging in the air: flat on top, torn away underneath."""
    rnd = random.Random(seed)
    n = max(10, int(w * 3))
    top, rim, mid, low = [], [], [], []
    for i in range(n):
        a = math.tau * i / n
        c, s = math.cos(a), math.sin(a)
        # Nearly square, so its ends are where your feet expect them.
        k = 1 / max(abs(c), abs(s))
        c, s = c * k ** 0.86, s * k ** 0.86
        j = rnd.uniform(0.94, 1.0)
        top.append((x + c * w / 2 * j, y + s * d / 2 * j, z))
        j2 = j + rnd.uniform(-0.02, 0.05)
        rim.append((x + c * w / 2 * j2, y + s * d / 2 * j2, z - rnd.uniform(0.2, 0.3)))
        q = rnd.uniform(0.66, 0.86)
        mid.append((x + c * w / 2 * q, y + s * d / 2 * q, z - 0.3 - h * rnd.uniform(0.28, 0.46)))
        q = rnd.uniform(0.2, 0.46)
        low.append((x + c * w / 2 * q, y + s * d / 2 * q, z - 0.3 - h * rnd.uniform(0.7, 0.95)))
    tip = (x + rnd.uniform(-0.15, 0.15) * w, y, z - 0.3 - h * rnd.uniform(1.0, 1.15))
    x0, y0, x1, y1 = SKINS["rock"]
    shift = rnd.uniform(0, 60)

    def rock_uv(p, i):
        u = abs(((p[0] - x) * 62 + (p[1] - y) * 40 + shift) % (2 * (x1 - x0 - 2)) - (x1 - x0 - 2))
        v = abs(((z - p[2]) * 62 + shift * 0.5) % (2 * (y1 - y0 - 2)) - (y1 - y0 - 2))
        return (x0 + 1 + u, y0 + 1 + v)

    edge_skin = SKINS["rock_top"]
    for i in range(n):
        j = (i + 1) % n
        light = 0.7 + 0.3 * max(0.0, -math.sin(math.tau * (i + 0.5) / n))
        eu0, eu1 = edge_skin[0] + 2 + (i * 17) % 60, edge_skin[0] + 26 + (i * 17) % 60
        face(b, (rim[i], rim[j], top[j], top[i]), ((eu0, edge_skin[1] + 30), (eu1, edge_skin[1] + 30), (eu1, edge_skin[1] + 6), (eu0, edge_skin[1] + 6)), (0.90, 0.90, 0.96), light)
        for lower, upper, k in ((mid, rim, 0.95), (low, mid, 0.72)):
            for t in ((lower[i], lower[j], upper[j]), (lower[i], upper[j], upper[i])):
                face(b, t, [rock_uv(p, i) for p in t], (0.99, 0.96, 0.99), light * k * rnd.uniform(0.86, 1.08))
        face(b, (tip, low[j], low[i]), [rock_uv(p, i) for p in (tip, low[j], low[i])], (0.96, 0.93, 0.96), light * 0.55)
    face(b, top, [(p[0] * 20, p[1] * 20) for p in top], (0.36, 0.36, 0.40), 1.0, "tex_road_scar")
    if kerb:
        b.box(x - w * 0.46, x + w * 0.46, y + d * 0.16, y + d * 0.3, z, z + 0.14, (0.44, 0.44, 0.48), "tex_kerb")
    for _ in range(4):  # bits still on their way down
        s = rnd.uniform(0.05, 0.13)
        px, py, pz = x + rnd.uniform(-0.5, 0.5) * w, y + rnd.uniform(-0.3, 0.3) * d, z - 0.3 - h * rnd.uniform(0.8, 1.6)
        b.taper(px, py, pz, pz + s * 1.5, s * 0.5, s * 0.5, s, s * 0.8, (0.3, 0.26, 0.24), "tex_road_scar")
    if lit:  # the Scar's light, caught in the crack under the road
        for i in range(n):
            j = (i + 1) % n
            if math.sin(math.tau * (i + 0.5) / n) < 0.2 and i % 4 != 3:
                p, q = rim[i], rim[j]
                b.hull([(p[0], p[1] - 0.02, p[2] - 0.03), (q[0], q[1] - 0.02, q[2] - 0.03), (q[0], q[1] + 0.03, q[2] - 0.03), (p[0], p[1] + 0.03, p[2] - 0.03),
                        (p[0], p[1] - 0.02, p[2]), (q[0], q[1] - 0.02, q[2]), (q[0], q[1] + 0.03, q[2]), (p[0], p[1] + 0.03, p[2])], tuple(v * 0.45 for v in hexcol(EMERALD)), "neon")


# ---------------------------------------------------------------- iron and wood

def balcony(b, x0, x1, z, y_wall, light=None):
    """An iron balcony: a deck, brackets, and a railing with every bar in it."""
    b.box(x0, x1, -0.48, y_wall, z - 0.22, z - 0.06, (0.56, 0.48, 0.42), "tex_plat_beam", grime=0.04)
    b.box(x0 - 0.03, x1 + 0.03, -0.52, y_wall, z - 0.06, z, (0.66, 0.62, 0.56), "tex_plat_grate", grime=0.02)
    cap = min(0.28, (x1 - x0) * 0.18)
    for a in (x0 - 0.03, x1 + 0.03 - cap):
        block(b, a, a + cap, -0.54, -0.48, z - 0.22, z + 0.004, part("hazard", 0.0, 0.0, 0.42, 0.44))
    y, col = 0.44, (0.40, 0.32, 0.27)
    n = max(2, round((x1 - x0) / 1.5))
    for i in range(n + 1):
        px = x0 + (x1 - x0 - 0.06) * i / n
        b.box(px, px + 0.06, y, y + 0.06, z, z + 0.86, col, "tex_metal")
        b.gem((px + 0.03, y + 0.03, z + 0.9), 0.04, 0.05, (0.16, 0.12, 0.1))
    b.box(x0, x1, y - 0.01, y + 0.07, z + 0.76, z + 0.82, col, "tex_metal")
    b.box(x0, x1, y + 0.01, y + 0.05, z + 0.1, z + 0.14, col, "tex_metal")
    px = x0 + 0.28
    while px < x1 - 0.1:
        b.box(px, px + 0.022, y + 0.02, y + 0.042, z + 0.14, z + 0.76, col, "tex_metal")
        px += 0.26
    for bx in (x0 + 0.28, x1 - 0.36):
        b.hull([(bx, y_wall - 0.06, z - 0.9), (bx + 0.07, y_wall - 0.06, z - 0.9), (bx + 0.07, y_wall, z - 0.9),
                (bx, y_wall, z - 0.9), (bx, -0.42, z - 0.22), (bx + 0.07, -0.42, z - 0.22),
                (bx + 0.07, -0.35, z - 0.22), (bx, -0.35, z - 0.22)], col, "tex_metal")


def girder(b, x0, x1, z, y, h=0.55):
    """A steel truss under a gallery."""
    for zz in (z, z + h):
        b.box(x0, x1, y, y + 0.09, zz, zz + 0.07, STEEL, "tex_metal")
    n = max(1, round((x1 - x0) / 0.9))
    w = (x1 - x0) / n
    for i in range(n):
        a = x0 + i * w
        rod(b, a, z + 0.04, a + w / 2, z + h, y + 0.02, 0.05)
        rod(b, a + w / 2, z + h, a + w, z + 0.04, y + 0.02, 0.05)


def scaffold(b, x0, x1, z, light, legs=0.0):
    """A scaffold deck you can jump up through, on poles with clamps."""
    b.box(x0, x1, -0.5, 1.0, z - 0.06, z, (0.62, 0.64, 0.70), "tex_plat_grate")
    girder(b, x0, x1, z - 0.4, -0.46, 0.28)
    for px in (x0 + 0.2, x1 - 0.2):
        for py in (-0.1, 0.92):
            if py > 0:
                b.cyl((px, py, (z + legs) / 2), 0.05, z - legs, "z", STEEL, 8, "tex_metal")
                b.box(px - 0.12, px + 0.12, py - 0.12, py + 0.12, legs, legs + 0.05, STEEL_DK, "tex_metal")
                b.box(px - 0.08, px + 0.08, py - 0.08, py + 0.08, z - 0.5, z - 0.42, (0.5, 0.36, 0.24), "tex_metal")
    rod(b, x0 + 0.2, legs + 0.3, x1 - 0.2, z - 0.5, 0.94, 0.04)
    rod(b, x0 + 0.2, z - 0.5, x1 - 0.2, legs + 0.3, 0.98, 0.04)
    b.lamp((x0 + x1) / 2, -1.0, z + 1.3, light, 5.0, 0.6)


def wood_crate(b, x0, x1, z0, z1):
    """A shipping crate: boards, a frame round them, iron on the corners."""
    b.box(x0 + 0.04, x1 - 0.04, -0.46, 0.96, z0, z1 - 0.06, WOOD, "tex_dark_boards")
    b.box(x0 - 0.03, x1 + 0.03, -0.54, 1.04, z1 - 0.06, z1, (0.62, 0.64, 0.70), "tex_plat_grate")
    n = max(1, round((x1 - x0) / 1.5))
    w = (x1 - x0) / n
    trim = (0.5, 0.42, 0.36)
    for i in range(n):
        a, c = x0 + i * w, x0 + (i + 1) * w
        for zz in (z0, z1 - 0.2):
            block(b, a, c, -0.52, -0.44, zz, zz + 0.14, "wood", col=trim)
        for px in (a, c - 0.12):
            block(b, px, px + 0.12, -0.53, -0.44, z0, z1 - 0.06, "poster_post")
        rod(b, a + 0.12, z0 + 0.14, c - 0.12, z1 - 0.2, -0.5, 0.1, WOOD)
        for px in (a, c - 0.14):
            for zz in (z0, z1 - 0.2):
                b.box(px, px + 0.14, -0.55, -0.52, zz, zz + 0.14, STEEL_DK, "tex_metal")


def fence(b, x0, x1, y, z=0.0, h=1.9):
    """A chain-link fence: posts and rails. The wire itself is the only flat thing in the ward."""
    n = max(1, round((x1 - x0) / 2.2))
    w = (x1 - x0) / n
    for i in range(n + 1):
        b.cyl((x0 + i * w, y, z + h / 2 + 0.04), 0.05, h + 0.08, "z", STEEL, 8, "tex_metal")
        b.gem((x0 + i * w, y, z + h + 0.12), 0.06, 0.05, (0.12, 0.13, 0.15))
    for zz in (z + 0.12, z + h - 0.03):
        b.box(x0, x1, y - 0.02, y + 0.02, zz, zz + 0.04, STEEL, "tex_metal")
    step = 0.3
    for i in range(int((x1 - x0) / step)):
        a = x0 + i * step
        for s in (1, -1):
            lo, hi = z + 0.14, z + h - 0.03
            run = min(hi - lo, (x1 - a) if s > 0 else (a - x0))
            if run > 0.1:
                rod(b, a, lo, a + s * run, lo + run, y + 0.005 * s, 0.014, (0.42, 0.46, 0.48))


# ---------------------------------------------------------------- indoors

def switch_rack(b, x, y, z=0.0, seed=1, tall=2.75):
    """A rack of the telephone exchange, with patch leads hanging out of it for real."""
    w, d = 0.86, 0.55
    block(b, x - w, x + w, y, y + d, z + 0.06, z + tall, "rack_front", "rack_side")
    b.box(x - w - 0.05, x + w + 0.05, y - 0.04, y + d + 0.04, z, z + 0.08, STEEL_DK, "tex_metal")
    b.box(x - w - 0.05, x + w + 0.05, y - 0.05, y + d + 0.04, z + tall, z + tall + 0.08, STEEL_DK, "tex_metal")
    for sx in (x - w - 0.03, x + w - 0.03):
        b.box(sx, sx + 0.06, y - 0.05, y + 0.02, z, z + tall, STEEL_DK, "tex_metal")
    rnd = random.Random(seed)
    for k in range(4):
        a, c = x + rnd.uniform(-0.62, -0.05), x + rnd.uniform(0.1, 0.65)
        z0, z1 = z + tall * rnd.uniform(0.56, 0.72), z + tall * rnd.uniform(0.5, 0.68)
        sag = rnd.uniform(0.35, 0.8)
        pts = [(a + (c - a) * t, z0 + (z1 - z0) * t - sag * 4 * t * (1 - t)) for t in (0, 0.15, 0.35, 0.5, 0.65, 0.85, 1.0)]
        for p, q in zip(pts, pts[1:]):
            rod(b, p[0], p[1], q[0], q[1], y - 0.08 - 0.02 * k, 0.026, ((0.62, 0.52, 0.38), (0.5, 0.2, 0.16), (0.3, 0.34, 0.4))[k % 3])
        for px, pz in ((a, z0), (c, z1)):
            b.box(px - 0.025, px + 0.025, y - 0.1, y, pz - 0.025, pz + 0.025, STEEL, "tex_metal")


def pupil_desk(b, x, y, seed=0):
    top, legs = (0.6, 0.52, 0.46), STEEL
    block(b, x - 0.52, x + 0.52, y - 0.34, y + 0.34, 0.72, 0.77, "wood", top="table_wood", col=top)
    b.box(x - 0.46, x + 0.46, y - 0.28, y + 0.28, 0.58, 0.72, STEEL_DK, "tex_metal")
    for dx in (-0.46, 0.46):
        for dy in (-0.28, 0.28):
            b.box(x + dx - 0.022, x + dx + 0.022, y + dy - 0.022, y + dy + 0.022, 0.0, 0.72, legs, "tex_metal")
        b.box(x + dx - 0.015, x + dx + 0.015, y - 0.28, y + 0.28, 0.12, 0.15, legs, "tex_metal")
    chair(b, x + (0.05 if seed % 3 else -0.08), y - 0.62)
    if seed % 3 == 0:
        block(b, x - 0.2, x + 0.1, y - 0.18, y + 0.04, 0.77, 0.79, "papers")


def chair(b, x, y, back=-1, col=(0.58, 0.48, 0.42)):
    """A small school chair. back = -1 has its back towards you, 1 away."""
    block(b, x - 0.22, x + 0.22, y - 0.2, y + 0.2, 0.42, 0.46, "wood", top="table_wood", col=col)
    by = y + back * 0.22
    block(b, x - 0.21, x + 0.21, by - 0.018, by + 0.018, 0.6, 0.82, "table_wood", col=col)
    for dx in (-0.2, 0.2):
        b.box(x + dx - 0.016, x + dx + 0.016, by - 0.016, by + 0.016, 0.0, 0.8, STEEL, "tex_metal")
        b.box(x + dx - 0.016, x + dx + 0.016, y - back * 0.18 - 0.016, y - back * 0.18 + 0.016, 0.0, 0.42, STEEL, "tex_metal")


def chalkboard(b, x, y, w=1.95, z0=1.2, z1=2.95):
    block(b, x - w, x + w, y, y + 0.08, z0, z1, "chalkboard", col=(0.6, 0.6, 0.62))
    for zz in (z0 - 0.09, z1):
        block(b, x - w - 0.1, x + w + 0.1, y - 0.05, y + 0.1, zz, zz + 0.09, "wood")
    for sx in (x - w - 0.1, x + w):
        block(b, sx, sx + 0.1, y - 0.05, y + 0.1, z0, z1, "poster_post")
    block(b, x - w, x + w, y - 0.2, y, z0 - 0.12, z0 - 0.07, "wood")
    for i, cx in enumerate((-1.2, -0.9, 0.3)):
        b.box(x + cx, x + cx + 0.12, y - 0.14, y - 0.11, z0 - 0.07, z0 - 0.04, (0.7, 0.7, 0.68), "tex_pale_stone")
    b.box(x + 1.1, x + 1.4, y - 0.17, y - 0.07, z0 - 0.07, z0 + 0.02, (0.2, 0.2, 0.24), "tex_concrete")


def notice_board(b, x, z, y):
    w, h = 1.15, 1.45
    block(b, x - w, x + w, y, y + 0.06, z, z + h, "poster_board")
    for l, t, r, bt in ((0.29, 0.32, 0.48, 0.65), (0.70, 0.15, 0.88, 0.50), (0.10, 0.17, 0.25, 0.44)):
        px, pz = x - w + 2 * w * l, z + h * (1 - bt)
        block(b, px, px + 2 * w * (r - l), y - 0.03, y - 0.015, pz, pz + h * (bt - t), part("poster_board", l, t, r, bt))
    for zz in (z - 0.07, z + h):
        block(b, x - w - 0.07, x + w + 0.07, y - 0.06, y + 0.08, zz, zz + 0.07, "wood", col=(0.4, 0.32, 0.27))
    for sx in (x - w - 0.07, x + w):
        block(b, sx, sx + 0.07, y - 0.06, y + 0.08, z, z + h, "poster_post")


def printer(b, x, y):
    w, d = 0.56, 0.46
    block(b, x - w, x + w, y - d, y + d, 0.08, 1.1, "printer_front", "printer_side")
    b.box(x - w + 0.05, x + w - 0.05, y - d + 0.05, y + d - 0.05, 0.0, 0.08, STEEL_DK, "tex_metal")
    slab(b, [(x - w, y - d - 0.1, 1.08), (x + w, y - d - 0.1, 1.08), (x + w, y - d + 0.2, 1.08), (x - w, y - d + 0.2, 1.08),
             (x - w, y - d - 0.04, 1.14), (x + w, y - d - 0.04, 1.14), (x + w, y - d + 0.2, 1.28), (x - w, y - d + 0.2, 1.28)],
         "printer_panel", part("printer_top", 0, 0, 0.2, 0.2), "printer_panel")
    block(b, x - w, x + w, y - d + 0.2, y + d, 1.1, 1.3, part("printer_top", 0.1, 0.1, 0.9, 0.3), None, "printer_top")
    slab(b, [(x + w, y - 0.26, 0.74), (x + w + 0.42, y - 0.26, 0.84), (x + w + 0.42, y + 0.22, 0.84), (x + w, y + 0.22, 0.74),
             (x + w, y - 0.26, 0.78), (x + w + 0.42, y - 0.26, 0.88), (x + w + 0.42, y + 0.22, 0.88), (x + w, y + 0.22, 0.78)], part("printer_side", 0, 0.8, 0.5, 0.95))
    block(b, x + w + 0.08, x + w + 0.36, y - 0.2, y + 0.16, 0.86, 0.9, "papers")


def lounge_table(b, x, y):
    block(b, x - 0.95, x + 0.95, y - 0.52, y + 0.52, 0.74, 0.8, "wood", top="table_wood", col=(0.6, 0.52, 0.46))
    for dx in (-0.86, 0.86):
        for dy in (-0.44, 0.44):
            b.box(x + dx - 0.03, x + dx + 0.03, y + dy - 0.03, y + dy + 0.03, 0.0, 0.74, STEEL, "tex_metal")
        b.box(x + dx - 0.02, x + dx + 0.02, y - 0.44, y + 0.44, 0.62, 0.68, STEEL_DK, "tex_metal")
    chair(b, x - 1.3, y - 0.1, 1)
    chair(b, x + 1.3, y + 0.05, 1)
    for mx, my in ((x - 0.38, y - 0.12), (x + 0.66, y + 0.1)):
        mug(b, mx, my, 0.8)
    block(b, x - 0.1, x + 0.3, y - 0.1, y + 0.2, 0.8, 0.83, "papers", top="papers")
    block(b, x + 0.05, x + 0.42, y + 0.0, y + 0.3, 0.83, 0.85, "papers", top="papers")


def mug(b, x, y, z):
    turned(b, x, y, z, [(0, 0.05, 0.9, 0.8), (0.12, 0.055, 0.6, 0.8)], "bottle_wide", 8, (0.6, 0.56, 0.5))
    b.box(x + 0.05, x + 0.09, y - 0.012, y + 0.012, z + 0.03, z + 0.1, (0.5, 0.48, 0.44), "tex_pale_stone")


def staff_sink(b, x, y):
    w, d = 0.88, 0.46
    block(b, x - w, x + w, y - d, y + d, 0.0, 0.84, "sink_front", "sink_side")
    block(b, x - w - 0.04, x + w + 0.04, y - d - 0.04, y - d + 0.12, 0.84, 0.92, "sink_steel")
    block(b, x - w - 0.04, x + w + 0.04, y + d - 0.12, y + d, 0.84, 1.16, "sink_steel")
    block(b, x + 0.16, x + w + 0.04, y - d + 0.12, y + d - 0.12, 0.84, 0.92, "sink_steel")
    block(b, x - w - 0.04, x - 0.66, y - d + 0.12, y + d - 0.12, 0.84, 0.92, "sink_steel")
    b.box(x - 0.66, x + 0.16, y - d + 0.12, y + d - 0.12, 0.7, 0.74, (0.26, 0.28, 0.32), "tex_metal")
    pts = [(0.9, 0.30), (1.24, 0.30), (1.33, 0.2), (1.3, 0.06), (1.22, 0.02)]
    for (z0, y0), (z1, y1) in zip(pts, pts[1:]):
        b.hull([(x - 0.28, y + y0 - 0.02, z0), (x - 0.24, y + y0 - 0.02, z0), (x - 0.24, y + y0 + 0.02, z0), (x - 0.28, y + y0 + 0.02, z0),
                (x - 0.28, y + y1 - 0.02, z1), (x - 0.24, y + y1 - 0.02, z1), (x - 0.24, y + y1 + 0.02, z1), (x - 0.28, y + y1 + 0.02, z1)], STEEL, "tex_metal")
    turned(b, x + 0.6, y + 0.08, 0.92, [(0, 0.15, 0.95, 0.9), (0.06, 0.15, 0.8, 0.9), (0.24, 0.1, 0.4, 0.7), (0.3, 0.05, 0.3, 0.4), (0.33, 0.0, 0.2, 0.1)], "bottle_tall", 10)
    b.box(x + 0.72, x + 0.76, y + 0.06, y + 0.1, 0.98, 1.2, STEEL_DK, "tex_metal")
    for mx in (x + 0.28, x + 0.42):
        mug(b, mx, y - 0.2, 0.92)
