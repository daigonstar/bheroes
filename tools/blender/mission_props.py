"""Robb's painted scenery for the three hero side missions, as cards.

Cut by tools/slice_mission_sets.py into assets/textures/missions/. Used by
build_gate_steps.py, build_ward7_tailor.py and build_centre_works.py; each of
those scenes lists that folder under more_textures on its Set node.
"""
import json
import os

import build_cinder_ward as cw
from build_cinder_ward import TEXEL_M, WHITE, depth_scale

PIECES = os.path.join(cw.ROOT, "assets", "textures", "missions", "pieces.json")


def load():
    """Call after the set's own pieces are loaded."""
    cw.piece_size("brick_wall") if cw._PIECES is None else None
    with open(PIECES) as f:
        cw._PIECES.update(json.load(f))


def size(name, scale=1.0):
    """(width, height) in metres next to a hero."""
    w, h = cw.piece_size(name)
    return w * TEXEL_M * scale, h * TEXEL_M * scale


def prop(b, name, cx, zb, y, scale=1.0, col=WHITE, flip=False, wide=1.0, lit=True, mode="cut"):
    """One painted piece, centred on cx with its foot at zb, at the size it has
    next to a hero however far back it stands. Its lit parts, if it has any, are
    laid over it so they shine. wide stretches it sideways."""
    w, h = size(name, scale * depth_scale(y))
    w *= wide
    b.card(cx - w / 2, cx + w / 2, zb, zb + h, y, name, mode, col=col, flip=flip)
    if lit and name + "_glow" in cw._PIECES:
        b.card(cx - w / 2, cx + w / 2, zb, zb + h, y - 0.02, name + "_glow", "glow", flip=flip)
    return w, h


def wall(b, name, x0, x1, z0, z1, y, high=None, wide=None, col=(0.3, 0.3, 0.3)):
    """A painted wall that repeats from its bottom left corner. high, wide: the size
    of one repeat in metres, if not the one it was cut at. It is stretched a little
    sideways so that a whole number of them fits."""
    w, h = cw.piece_size(name)
    high = high or h * TEXEL_M
    n = max(1, round((x1 - x0) / (wide or high)))
    b.card(x0, x1, z0, z1, y, name, "tex", col=col, src=(0.0, h - (z1 - z0) / high * h, n * w, h))


def rail(b, name, x0, x1, zb, y, scale=1.0, col=WHITE):
    """A piece repeated from x0 to x1, squeezed a little to fit a whole number."""
    w, h = size(name, scale * depth_scale(y))
    n = max(1, round((x1 - x0) / w))
    w = (x1 - x0) / n
    for i in range(n):
        b.card(x0 + i * w, x0 + (i + 1) * w, zb, zb + h, y, name, "cut", col=col)


def backdrop(b, name, x0, x1, zb, y, scale=1.0, col=WHITE, shift=0.0):
    """A far-off strip from x0 to x1, unlit, in the colours it was painted in."""
    w, h = size(name, scale * depth_scale(y))
    pw, ph = cw.piece_size(name)
    x = x0 - shift * w
    while x < x1:
        a, z = max(x, x0), min(x + w, x1)
        if z > a:
            b.card(a, z, zb, zb + h, y, name, "glow", col=col, src=((a - x) / w * pw, 0.0, (z - x) / w * pw, ph))
        x += w
