"""Turns a painted piece into a solid model instead of a flat picture.

Every picture that a set puts down with Builder.card() comes through here. SHAPES
says what each piece really is, and the picture becomes the model's paint:

    back   d   a solid cut to the picture's outline, d metres deep, standing back from
               its front: crates, benches, counters, machines
    front  d   the same, but coming forward off the wall behind it: doors, signs, air units
    round  d   rounded, up to d metres thick: barrels, pipes, ropes, cloth, trees, rubble
    twin   d   two frames d metres apart with bars between them: trusses and masts
    tree   d   rounded leaves in two layers, one behind the other
    heap   d   a pile of broken stone, taking its height from the picture and its colour too
    flat       stays a picture: paint on a wall, light, and faces of things that are
               already 3D models

PARTS then lets bits of the picture come further forward: a counter under its shop
window, a bench's seat, a drum in front of the crates.

A piece that isn't listed is found by the start of its name in STARTS, or stays flat.
To make a new piece solid, add it here and rebuild the sets that use it.
"""
import glob
import math
import os
import random

import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TEXEL_M = 0.05

SHAPES = {
    # street and alley things that stand on the ground
    "crates": ("back", 0.8), "plat_crate": ("back", 0.8), "cargo": ("back", 1.0), "cabinets": ("back", 0.6),
    "bench": ("back", 0.55), "planter": ("round", 0.3), "trash_can": ("round", 0.34), "plat_dumpster": ("back", 0.9),
    "plat_transformer": ("back", 0.8), "plat_ac": ("back", 0.6), "stall_a": ("back", 0.9), "stall_b": ("back", 0.9),
    "ticket_machine": ("back", 0.5), "turnstile": ("back", 0.8), "turnstiles": ("back", 0.8),
    "vending_face": ("flat", 0), "capsule_machines": ("back", 0.55), "smoke_vent": ("round", 0.16),
    "bollard": ("round", 0.4), "tyre": ("round", 0.16), "boat": ("round", 0.8), "nets": ("round", 0.14),
    "fish_rack": ("twin", 0.5), "line_spool": ("round", 0.3), "reception": ("back", 0.8), "garden_house": ("back", 1.4),
    "stone_lantern": ("round", 0.3), "plum_tree": ("tree", 0.9), "tree_lights": ("tree", 0.9),
    "station_clock": ("front", 0.18), "bed_roll": ("round", 0.25), "berth": ("back", 0.9),
    "cradle": ("back", 0.8), "cradle_empty": ("back", 0.8), "core_rack": ("back", 0.5),
    # up on the roofs and along the walls
    "roof_tank": ("round", 1.1), "big_dish": ("round", 0.5), "radar": ("round", 0.3), "relay_screen": ("back", 0.6),
    "duct": ("round", 0.35), "pipes": ("round", 0.16), "pipe_run": ("round", 0.14), "pipe_fan": ("front", 0.4),
    "cables": ("round", 0.06), "cables_hang": ("round", 0.06), "tunnel_cables": ("round", 0.08),
    "cage_lamps": ("round", 0.14), "red_lamps": ("round", 0.14), "lanterns": ("round", 0.2), "flood_head": ("front", 0.3),
    "beacons_red": ("round", 0.2), "fluoro": ("front", 0.12), "fluoro_warm": ("front", 0.12),
    "billboard_eye": ("front", 0.3), "lifebelt": ("round", 0.12), "vent_grille": ("front", 0.1),
    "laundry": ("round", 0.06), "laundry_poles": ("round", 0.06), "washing": ("round", 0.06), "tarp": ("round", 0.12),
    "fork_banner": ("round", 0.05), "hook": ("round", 0.1), "cold_slab": ("round", 0.3), "porthole": ("round", 0.1),
    "ladder_long": ("front", 0.08), "catwalk_ladder": ("back", 0.08), "pen_bars": ("back", 0.07),
    "lattice_tower": ("twin", 0.8), "lattice_girder": ("twin", 0.6), "plat_truss": ("twin", 0.6), "xbrace": ("back", 0.1),
    "rail_track": ("back", 0.2), "plat_awning_valance": ("round", 0.05), "plat_balcony_rail": ("back", 0.06),
    "tunnel_catwalk": ("back", 0.06), "hazard_frame": ("front", 0.14), "line_map": ("front", 0.05),
    "string_map": ("front", 0.04), "missing_posters": ("front", 0.02), "neon_circuit": ("front", 0.08),
    "neon_frame": ("front", 0.1), "market_sign": ("front", 0.14), "laundry_sign": ("front", 0.12),
    "row_sign": ("front", 0.12), "long_scroll": ("front", 0.04), "gate_crest": ("round", 0.12),
    "pawn_shelves": ("front", 0.3), "sawtooth_glass": ("flat", 0),
    # trains
    "car_front": ("back", 1.4), "car_side": ("back", 1.4), "train_side": ("back", 1.4), "train_door": ("front", 0.1),
    "train_window": ("front", 0.1),
    # the hero missions
    "gate_lantern": ("round", 0.35), "gate_doors": ("front", 0.22), "gate_notice": ("back", 0.1),
    "gate_pine": ("tree", 0.9), "gate_bundle": ("round", 0.3), "gate_blanket": ("round", 0.2),
    "gate_bowls": ("round", 0.2), "gate_umbrella": ("round", 0.35), "gate_candles": ("round", 0.1), "candles": ("round", 0.1),
    "tailor_box": ("back", 0.6), "tailor_counter": ("back", 0.9), "tailor_machine": ("back", 0.5),
    "tailor_mirror": ("back", 0.2), "tailor_shelf": ("back", 0.5), "tailor_strand_one": ("round", 0.05),
    "tailor_table": ("back", 0.9), "hall_rack": ("twin", 0.35), "paint_bench": ("back", 0.9),
    "paint_bench_bare": ("back", 0.9), "paint_photo": ("front", 0.03), "paint_shelf": ("front", 0.3),
    "paint_window": ("front", 0.1), "works_console": ("back", 0.8), "works_crate": ("back", 0.7),
    "works_drawer": ("back", 0.9), "works_hands": ("back", 0.4), "works_head": ("round", 0.25),
    "works_hook_one": ("round", 0.1), "works_lift": ("front", 0.25), "works_press": ("back", 1.1),
    "works_rail": ("front", 0.12), "rack_cold": ("back", 0.7), "rack_violet": ("back", 0.7), "reed_shelf": ("back", 0.4),
    "freezer_door": ("front", 0.15), "clinic_doors": ("front", 0.12), "glass_doors": ("front", 0.12),
    "hall_shoji": ("front", 0.08),
}
STARTS = (
    ("ac_", ("front", 0.45)), ("antenna_", ("back", 0.14)), ("dish_", ("round", 0.25)), ("coil_", ("round", 0.3)),
    ("junction_spark", ("flat", 0)), ("junction_", ("front", 0.18)), ("insulators_", ("round", 0.12)),
    ("panel_", ("front", 0.1)), ("parapet_", ("back", 0.3)), ("catwalk_", ("back", 0.06)), ("fence_", ("back", 0.06)),
    ("rail_bars_", ("back", 0.07)), ("rubble_", ("heap", 0.7)), ("shutter_", ("front", 0.08)), ("counter_", ("back", 0.6)),
    ("door", ("front", 0.12)), ("win3d_", ("front", 0.12)), ("window_open_", ("front", 0.14)), ("shoji_", ("front", 0.07)),
    ("sign_", ("front", 0.14)), ("blade_", ("front", 0.14)), ("tall_", ("front", 0.16)), ("screen_", ("front", 0.14)),
    ("cabinet_", ("back", 0.8)), ("claw_", ("back", 0.8)), ("form_", ("round", 0.24)), ("shop_", ("front", 0.06)),
)
_COUNTER = ((0, .57, 1, .68, .45), (0, .68, 1, 1, .3), (0, 0, 1, .1, .3))
_STALL = ((0, 0, 1, .21, .5), (0, .55, 1, .7, .45), (.05, .7, .95, .93, .35))
_SHOP = ((0, 0, 1, .28, .1), (0, .86, 1, 1, .1), (0, .28, .07, .86, .06), (.93, .28, 1, .86, .06))
_ARCADE = ((0, .53, 1, .64, .3), (.02, 0, .98, .15, .15), (.04, .64, .96, 1, .1))
# left, top, right, bottom as shares of the picture, then metres forward. "drum" is a round one.
PARTS = {
    "crates": ((0, .42, .42, 1, .35), (.45, .42, 1, 1, .12)),
    "cargo": ((.5, .02, .74, .4, .1, "drum"), (.51, .33, .72, .8, .3, "drum"), (.73, .27, .93, .72, .2, "drum"),
              (.22, .12, .52, .42, .15), (.07, .41, .48, .78, .35)),
    "counter_1": _COUNTER, "counter_2": _COUNTER, "counter_3": _COUNTER, "counter_4": _COUNTER,
    "stall_a": _STALL, "stall_b": _STALL,
    "shop_cafe": _SHOP, "shop_clothes": _SHOP, "shop_screens": _SHOP, "shop_sweets": _SHOP,
    "cabinet_a": _ARCADE, "cabinet_b": _ARCADE, "cabinet_c": _ARCADE,
    "claw_blue": ((0, .6, 1, 1, .15), (0, 0, 1, .14, .12)), "claw_pink": ((0, .6, 1, 1, .15), (0, 0, 1, .14, .12)),
    "reception": ((0, .28, 1, 1, .2),), "bench": ((.04, .55, .96, .68, .45), (0, .36, .06, 1, .45), (.94, .36, 1, 1, .45)),
    "planter": ((0, .5, 1, 1, .4),), "cradle": ((0, .55, 1, .88, .15),), "cradle_empty": ((0, .55, 1, .88, .15),),
    "garden_house": ((0, 0, 1, .34, .7),), "relay_screen": ((.06, .02, .88, .67, .15),),
    "smoke_vent": ((0, .6, 1, 1, .3), (.12, .36, .3, .66, .24, "drum"), (.7, .5, .82, .66, .24, "drum")),
    "plat_crate": ((.17, 0, .26, 1, .05), (.74, 0, .83, 1, .05)), "plat_dumpster": ((0, 0, 1, .2, .1),),
    "tailor_shelf": ((0, 0, 1, .17, .15),),
}
CUT = 0.5  # how see-through a pixel may be and still count

_masks = {}
_outlines = {}
_heights = {}


def shape_of(piece):
    base = piece[:-5] if piece.endswith("_glow") else piece
    if base in SHAPES:
        return SHAPES[base]
    for start, shape in STARTS:
        if base.startswith(start):
            return shape
    return ("flat", 0)


def _file_of(piece):
    if not _masks.get(None):
        found = {}
        for path in sorted(glob.glob(os.path.join(ROOT, "assets", "textures", "**", "*.png"), recursive=True)):
            found.setdefault(os.path.basename(path)[:-4], path)
        _masks[None] = found
    return _masks[None].get(piece)


def mask_of(piece):
    """Rows of True (painted) and False (see-through), top row first."""
    if piece not in _masks:
        path = _file_of(piece)
        if path is None:
            _masks[piece] = None
        else:
            img = bpy.data.images.load(path)
            w, h = img.size
            px = [0.0] * (w * h * 4)
            img.pixels.foreach_get(px)
            bpy.data.images.remove(img)
            _masks[piece] = [[px[((h - 1 - y) * w + x) * 4 + 3] >= CUT for x in range(w)] for y in range(h)]
    return _masks[piece]


def _simplify(pts, tol):
    """Drop the points a straight line can do without (Douglas-Peucker)."""
    if len(pts) < 3:
        return pts
    (ax, ay), (bx, by) = pts[0], pts[-1]
    dx, dy = bx - ax, by - ay
    n = math.hypot(dx, dy)
    far, at = 0.0, 0
    for i in range(1, len(pts) - 1):
        px, py = pts[i][0] - ax, pts[i][1] - ay
        d = abs(px * dy - py * dx) / n if n > 0 else math.hypot(px, py)
        if d > far:
            far, at = d, i
    if far <= tol:
        return [pts[0], pts[-1]]
    return _simplify(pts[:at + 1], tol)[:-1] + _simplify(pts[at:], tol)


def outline(piece, src):
    """The picture's outlines inside src, holes too, as loops of corners in pixels.
    Going along a loop, the painted side is on the right (y points down)."""
    key = (piece, src)
    if key in _outlines:
        return _outlines[key]
    m = mask_of(piece)
    x0, y0, x1, y1 = src
    on = lambda x, y: x0 <= x < x1 and y0 <= y < y1 and m[y][x]
    nxt = {}
    for y in range(y0, y1):
        for x in range(x0, x1):
            if not m[y][x]:
                continue
            for a, c, ox, oy in (((x, y), (x + 1, y), x, y - 1), ((x + 1, y), (x + 1, y + 1), x + 1, y),
                                 ((x + 1, y + 1), (x, y + 1), x, y + 1), ((x, y + 1), (x, y), x - 1, y)):
                if not on(ox, oy):
                    nxt.setdefault(a, []).append(c)
    loops = []
    # A picture shown at a finer grain is allowed a coarser outline.
    tol = 0.8 if max(x1 - x0, y1 - y0) <= 110 else 1.6
    while nxt:
        start = next(iter(nxt))
        loop, at = [start], start
        while True:
            to = nxt[at].pop()
            if not nxt[at]:
                del nxt[at]
            at = to
            if at == start or at not in nxt:
                break
            loop.append(at)
        area = 0.5 * sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(loop, loop[1:] + loop[:1]))
        if abs(area) < 7.0:
            continue
        # Cut the loop at its two farthest points, so both halves simplify well.
        far = max(range(len(loop)), key=lambda i: (loop[i][0] - start[0]) ** 2 + (loop[i][1] - start[1]) ** 2)
        a = _simplify(loop[:far + 1], tol)
        c = _simplify(loop[far:] + [start], tol)
        loop = a[:-1] + c[:-1]
        if len(loop) >= 3:
            loops.append(loop)
    _outlines[key] = loops
    return loops


def heights(piece, limit):
    """For each pixel, how far it stands out (in pixels) when the picture is rounded:
    like half a pipe where it is thin, never more than limit."""
    key = (piece, limit)
    if key in _heights:
        return _heights[key]
    m = mask_of(piece)
    h, w = len(m), len(m[0])
    big = 1e6
    d = [[big if m[y][x] else 0.0 for x in range(w)] for y in range(h)]
    r2 = math.sqrt(2.0)
    for ys, xs, s in ((range(h), range(w), -1), (range(h - 1, -1, -1), range(w - 1, -1, -1), 1)):
        for y in ys:
            for x in xs:
                if d[y][x] == 0.0:
                    continue
                best = d[y][x]
                for ox, oy, step in ((s, 0, 1.0), (0, s, 1.0), (s, s, r2), (-s, s, r2)):
                    nx, ny = x + ox, y + oy
                    v = (d[ny][nx] if 0 <= nx < w and 0 <= ny < h else 0.0) + step
                    if v < best:
                        best = v
                d[y][x] = best
    # How thick the thing is around here: the biggest distance nearby, spread along it.
    out = [[0.0] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            if d[y][x] > 0.0:
                t = min(d[y][x] / limit, 1.0)
                out[y][x] = limit * math.sqrt(1.0 - (1.0 - t) ** 2)
    _heights[key] = out
    return out


def solid(b, x0, x1, z0, z1, y, piece, mode, col, flip, src, density):
    """Builds the piece as its shape says. False if it should stay a flat picture."""
    kind, deep = shape_of(piece)
    if kind == "flat" or mode not in ("cut", "glow"):
        return False
    glow = piece.endswith("_glow")
    m = mask_of(piece)
    if m is None:
        return False
    u0, v0, u1, v1 = (c * density for c in src)
    w, h = len(m[0]), len(m)
    if u0 < -0.01 or v0 < -0.01 or u1 > w + 0.01 or v1 > h + 0.01 or u1 - u0 < 1.0 or v1 - v0 < 1.0:
        return False
    if flip:
        at = lambda u, v: (x1 - (u - u0) / (u1 - u0) * (x1 - x0), z1 - (v - v0) / (v1 - v0) * (z1 - z0))
    else:
        at = lambda u, v: (x0 + (u - u0) / (u1 - u0) * (x1 - x0), z1 - (v - v0) / (v1 - v0) * (z1 - z0))
    metre = (u1 - u0) / (x1 - x0)  # pixels in a metre
    if kind == "heap":
        _heap(b, at, (u0, v0, u1, v1), y, piece, mode, col, deep)
        return True
    if kind in ("round", "tree"):
        if kind == "tree":
            col = tuple(min(c * 1.5, 1.6) for c in col)
        _round(b, at, (u0, v0, u1, v1), y, piece, mode, col, deep, metre, glow)
        if kind == "tree":  # the back of the crown: the picture turned round, and darker
            back = lambda u, v: at(u1 - (u - u0) * 0.92 - (u1 - u0) * 0.04, v)
            _round(b, back, (u0, v0, u1, v1), y + deep * 0.7, piece, mode, tuple(c * 0.6 for c in col), deep, metre, glow)
        _parts(b, at, (u0, v0, u1, v1), y, piece, mode, col, metre)
        return True
    front = y - deep if kind == "front" else y
    b.quad(x0, x1, z0, z1, front, piece, mode, col, flip, src)
    if glow:  # light laid over a piece that is solid already
        return True
    box = (int(round(u0)), int(round(v0)), int(round(u1)), int(round(v1)))
    if kind == "twin":
        _sides(b, at, box, front, front + 0.07, piece, mode, col, metre)
        dark = tuple(c * 0.6 for c in col)
        b.quad(x0, x1, z0, z1, front + deep, piece, mode, dark, flip, src)
        _sides(b, at, box, front + deep, front + deep + 0.07, piece, mode, dark, metre)
        _ties(b, at, box, front, front + deep, piece, mode, col)
    else:
        _sides(b, at, box, front, front + deep, piece, mode, col, metre)
    _parts(b, at, (u0, v0, u1, v1), front, piece, mode, col, metre)
    return True


def _parts(b, at, src, y, piece, mode, col, metre):
    m = mask_of(piece)
    w, h = len(m[0]), len(m)
    for left, top, right, low, out, *round_ in PARTS.get(piece, ()):
        a, c = max(round(left * w), int(src[0])), min(round(right * w), int(src[2]))
        t, d = max(round(top * h), int(src[1])), min(round(low * h), int(src[3]))
        if c - a < 2 or d - t < 2:
            continue
        (xa, zt), (xc, zd) = at(a, t), at(c, d)
        if round_:
            n = 8
            for i in range(n):
                p, q = i / n, (i + 1) / n
                yp, yq = (y - out - abs(xc - xa) * 0.5 * math.sin(math.pi * k) for k in (p, q))
                xp, xq = (xa + (xc - xa) * (0.5 - 0.5 * math.cos(math.pi * k)) for k in (p, q))
                up, uq = (a + (c - a) * (0.5 - 0.5 * math.cos(math.pi * k)) for k in (p, q))
                k = 0.7 + 0.3 * math.sin(math.pi * (p + q) / 2)
                _face(b, f"{mode}_{piece}", [(xp, yp, zd), (xq, yq, zd), (xq, yq, zt), (xp, yp, zt)],
                      [(up, d), (uq, d), (uq, t), (up, t)], [tuple(c_ * k for c_ in col)] * 4,
                      ((xp + xq) / 2 - (xa + xc) / 2, -abs(xc - xa) * 0.25, 0))
                _face(b, f"{mode}_{piece}", [(xp, yp, zt), (xq, yq, zt), ((xa + xc) / 2, y, zt)],
                      [(up, t + 1), (uq, t + 1), ((a + c) / 2, t + 1 + (d - t) * 0.1)], [col] * 3, (0, 0, 1))
        else:
            _face(b, f"{mode}_{piece}", [(xa, y - out, zd), (xc, y - out, zd), (xc, y - out, zt), (xa, y - out, zt)],
                  [(a, d), (c, d), (c, t), (a, t)], [col] * 4, (0, -1, 0))
            _sides(b, at, (a, t, c, d), y - out, y, piece, mode, col, metre)


def _heap(b, at, src, y, piece, mode, col, deep):
    """Broken lumps of stone, big ones where the picture stands tall."""
    m = mask_of(piece)
    w, h = len(m[0]), len(m)
    u0, v0, u1, v1 = (int(c) for c in src)
    # The paint: the biggest square of the picture with no gaps in it.
    side, spot, run = 0, (0, 0), [[0] * w for _ in range(h)]
    for j in range(h):
        for i in range(w):
            if m[j][i]:
                run[j][i] = 1 + (min(run[j - 1][i], run[j][i - 1], run[j - 1][i - 1]) if i and j else 0)
                if run[j][i] > side:
                    side, spot = run[j][i], (i - run[j][i] + 1, j - run[j][i] + 1)
    if side < 3:
        return
    rng = random.Random(sum(map(ord, piece)) + u0 * 7 + u1)
    floor = at(u0, v1)[1]
    u = u0
    while u < u1 - 2:
        step = rng.uniform(5.0, 12.0)
        i = min(int(u + step / 2), w - 1)
        # how tall the pile is here, counting up from the ground
        j = h - 1
        while j >= v0 and (m[j][i] or (j > 0 and m[j - 1][i])):
            j -= 1
        tall = at(u, j + 1)[1] - floor
        cx, wide = at(u + step / 2, v1)[0], abs(at(u + step, v1)[0] - at(u, v1)[0])
        u += step * 0.75
        z = floor - 0.04
        while tall > 0.08 and z - floor < tall - 0.05:
            r = max(0.09, min(tall * 0.6, wide * rng.uniform(0.45, 0.75)))
            _lump(b, rng, (cx + rng.uniform(-.12, .12), y - rng.uniform(0.0, deep * 0.5), z + r * 0.62), r, spot, side, f"{mode}_{piece}", col)
            z += r * 1.05
        if rng.random() < 0.5:
            r = rng.uniform(0.05, 0.1)
            _lump(b, rng, (cx + rng.uniform(-.3, .3), y - deep * rng.uniform(0.6, 1.1), floor + r * 0.5), r, spot, side, f"{mode}_{piece}", col)


def _lump(b, rng, c, r, spot, side, mat, col):
    """One stone: a knocked-about block, turned a little."""
    turn, lean = rng.uniform(0, math.pi), rng.uniform(-0.35, 0.35)
    size = [r * rng.uniform(0.7, 1.15), r * rng.uniform(0.6, 0.95), r * rng.uniform(0.5, 0.8)]
    p = []
    for sz in (-1, 1):
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            nip = rng.uniform(0.62, 1.0)
            x, y, z = sx * size[0] * nip, sy * size[1] * nip, sz * size[2] * rng.uniform(0.75, 1.05)
            x, z = x * math.cos(lean) - z * math.sin(lean), x * math.sin(lean) + z * math.cos(lean)
            p.append((c[0] + x * math.cos(turn) - y * math.sin(turn), c[1] + x * math.sin(turn) + y * math.cos(turn), c[2] + z))
    for idx in ((4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (0, 3, 2, 1)):
        pts = [p[i] for i in idx]
        mid = [sum(q[i] for q in pts) / 4 - c[i] for i in range(3)]
        n = math.sqrt(sum(v * v for v in mid)) or 1.0
        k = 0.8 + 0.3 * mid[2] / n - 0.12 * mid[0] / n
        o = side * 0.45 * rng.random()
        s = side * 0.5
        uvs = [(spot[0] + o + a * s, spot[1] + o + d * s) for a, d in ((0, 1), (1, 1), (1, 0), (0, 0))]
        _face(b, mat, pts, uvs, [tuple(v * k for v in col)] * 4, mid)


def _face(b, mat, pts, uvs, cols, out, smooth=False):
    """One face, turned so that it looks towards out."""
    bm = b._bm(sum(p[0] for p in pts) / len(pts), mat)
    cl, uv = bm.loops.layers.color["Col"], bm.loops.layers.uv["UVMap"]
    ax, ay, az = (pts[1][i] - pts[0][i] for i in range(3))
    bx, by, bz = (pts[2][i] - pts[0][i] for i in range(3))
    n = (ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx)
    if n[0] * out[0] + n[1] * out[1] + n[2] * out[2] < 0.0:
        pts, uvs, cols = pts[::-1], uvs[::-1], cols[::-1]
    f = bm.faces.new([bm.verts.new(p) for p in pts])
    f.smooth = smooth
    for loop, t, c in zip(f.loops, uvs, cols):
        loop[uv].uv = t
        loop[cl] = (c[0], c[1], c[2], 1.0)


def _sides(b, at, box, y0, y1, piece, mode, col, metre):
    """The walls round the outline. Their paint is the front's own, folded back over
    the edge, so a crate's side shows planks and a sign's side shows its frame."""
    m = mask_of(piece)
    w, h = len(m[0]), len(m)
    painted = lambda u, v: 0 <= u < w and 0 <= v < h and m[int(v)][int(u)]
    for loop in outline(piece, box):
        for (pu, pv), (qu, qv) in zip(loop, loop[1:] + loop[:1]):
            n = math.hypot(qu - pu, qv - pv)
            if n < 0.5:
                continue
            nu, nv = (qv - pv) / n, -(qu - pu) / n  # outwards, in the picture
            fold = min((y1 - y0) * metre, 24.0)
            while fold > 0.4 and not all(painted(pu + (qu - pu) * t - nu * (0.6 + fold), pv + (qv - pv) * t - nv * (0.6 + fold))
                                         for t in (0.05, 0.35, 0.65, 0.95)):
                fold *= 0.6
            lip = 0.6
            for tr in (0.6, 1.2, 1.9):
                if painted((pu + qu) / 2 - nu * tr, (pv + qv) / 2 - nv * tr):
                    lip = tr
                    break
            (px, pz), (qx, qz) = at(pu, pv), at(qu, qv)
            ox, oz = at(pu + nu, pv + nv)
            out = (ox - px, 0.0, oz - pz)
            up = out[2] / max(math.hypot(out[0], out[2]), 1e-6)
            k = 1.0 if up > 0.5 else (0.5 if up < -0.5 else 0.72)
            if mode == "glow":
                k *= 0.4
            c = [tuple(v_ * k for v_ in col)] * 2 + [tuple(v_ * k * 0.7 for v_ in col)] * 2
            near = lambda u, v, t: (u - nu * (lip + t), v - nv * (lip + t))
            _face(b, f"{mode}_{piece}", [(px, y0, pz), (qx, y0, qz), (qx, y1, qz), (px, y1, pz)],
                  [near(pu, pv, 0), near(qu, qv, 0), near(qu, qv, fold), near(pu, pv, fold)], c, out)


def _ties(b, at, box, y0, y1, piece, mode, col):
    """Bars from the front frame to the back one, at the frame's corners."""
    m = mask_of(piece)
    u0, v0, u1, v1 = box
    for v in (v0 + 1, v1 - 2):
        row = [u for u in range(u0, u1) if 0 <= v < len(m) and m[v][u]]
        if not row:
            continue
        step = max(1, len(row) // max(1, round(len(row) / 30.0)))
        for u in row[::step] + [row[-1]]:
            (xa, za), (xb, zb) = at(u, v), at(u + 1.4, v + 1.4)
            mid = ((u + 0.5, v + 0.5),) * 4
            for pts, out, k in (([(xa, y0, za), (xb, y0, za), (xb, y1, za), (xa, y1, za)], (0, 0, 1), 0.9),
                                ([(xa, y0, zb), (xb, y0, zb), (xb, y1, zb), (xa, y1, zb)], (0, 0, -1), 0.45),
                                ([(xa, y0, za), (xa, y0, zb), (xa, y1, zb), (xa, y1, za)], (xa - xb, 0, 0), 0.65),
                                ([(xb, y0, za), (xb, y0, zb), (xb, y1, zb), (xb, y1, za)], (xb - xa, 0, 0), 0.65)):
                _face(b, f"{mode}_{piece}", pts, list(mid), [tuple(c * k for c in col)] * 4, out)


def _round(b, at, src, y, piece, mode, col, deep, metre, glow):
    base = piece[:-5] if glow and mask_of(piece[:-5]) else piece
    m = mask_of(piece)
    limit = max(deep * metre, 1.0)
    hs = heights(base, limit)
    w, h = len(m[0]), len(m)
    u0, v0, u1, v1 = src
    longest = max(u1 - u0, v1 - v0)
    cell = max(2.0, min(limit * 0.7, longest / 9.0), longest / 26.0)
    nx, ny = max(2, round((u1 - u0) / cell)), max(2, round((v1 - v0) / cell))
    us = [u0 + (u1 - u0) * i / nx for i in range(nx + 1)]
    vs = [v0 + (v1 - v0) * i / ny for i in range(ny + 1)]

    def tall(u, v):
        # The highest pixel round here, so that a thin rope between two corners isn't missed.
        r = max(1, int(cell * 0.35))
        x, z = int(min(max(u, 0), w - 1)), int(min(max(v, 0), h - 1))
        return max(hs[j][i] for j in range(max(0, z - r), min(h, z + r + 1), max(1, r // 2))
                   for i in range(max(0, x - r), min(w, x + r + 1), max(1, r // 2)))

    grid = [[tall(u, v) / metre for u in us] for v in vs]
    lift = 0.02 if glow else 0.0
    pts = [[(*at(us[i], vs[j]), grid[j][i]) for i in range(nx + 1)] for j in range(ny + 1)]
    for j in range(ny):
        for i in range(nx):
            if not any(m[q][p] for q in range(int(vs[j]), min(h, int(math.ceil(vs[j + 1])))) for p in range(int(us[i]), min(w, int(math.ceil(us[i + 1]))))):
                continue
            corners = [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]
            p3, uvs, cols = [], [], []
            for cj, ci in corners:
                px, pz, ph = pts[cj][ci]
                p3.append((px, y - ph - lift, pz))
                uvs.append((us[ci], vs[cj]))
                # shade by the slope: under-sides dark, tops light
                up = grid[min(cj + 1, ny)][ci] - grid[max(cj - 1, 0)][ci]
                side = abs(grid[cj][min(ci + 1, nx)] - grid[cj][max(ci - 1, 0)])
                k = 1.0 if mode == "glow" else min(1.12, max(0.55, 1.0 + 0.5 * up / max(deep, 0.05) - 0.25 * side / max(deep, 0.05)))
                cols.append(tuple(c * k * (1.0 if mode == "glow" else 0.85) for c in col))
            for tri in ((0, 1, 2), (0, 2, 3)):
                _face(b, f"{mode}_{piece}", [p3[t] for t in tri], [uvs[t] for t in tri], [cols[t] for t in tri], (0, -1, 0), True)
