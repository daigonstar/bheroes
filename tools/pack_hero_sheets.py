#!/usr/bin/env python3
"""Pack generated hero sprite sheets into the game's sheet format.

The image model draws each sheet as loose rows of sprites on a transparent
background: frames are not on a grid, rows are uneven and every sheet comes out
at its own scale. This script turns a set of those sheets into the one layout
the game reads (see docs/prototype.md):

    assets/heroes/<id>/sheet.png    every frame, trimmed and packed together
    assets/heroes/<id>/anims.json   cell size, feet anchor, animation table

What it does, per source sheet:
  1. Finds every sprite: labels the opaque pixels (8-connected RLE union-find),
     groups the big pieces into rows, merges pieces that belong to one sprite
     and attaches stray embers and smears to the nearest sprite in the same row.
  2. Checks the count in each row against the manifest, so a sheet with a
     missing or extra frame fails loudly instead of shifting every animation.
  3. Scales the sheet so its reference frame (a standing pose) is the hero's
     on-screen height, using a premultiplied box filter, then hardens the alpha.
  4. Lines frames up: the torso centre goes on anchor_x; the feet go on
     anchor_y ("feet" mode) or keep their height relative to the row's lowest
     frame ("row" mode, for climbs, knockdowns and leaps).
  5. Applies the manifest's "fixes", if any: {"anim", "frame", "from", "box"}
     copies one box (x, y, w, h in cell pixels) from another frame of the same
     animation, to undo something drawn in one frame only. Frames count from 0.
  6. "lift" on an animation holds it that many game pixels off the ground (Volt
     floats instead of running).
  7. "pitch": [W, X] on an animation says its frames were laid out W source
     pixels apart, with the body's middle X pixels into each. The packer then
     trusts that instead of measuring the torso, which wobbles as arms swing.
     tools/build_run_cycles.py makes sheets like that. "speed" beside it is how
     fast the feet move, in game pixels a second; the game keeps them in step.
  8. "order": [0, 2, 3, 2] on an animation plays its drawn frames in that order,
     counting from 0. Leave one out if it jumps, or use one twice.

A drawn sheet can need a little help. A sheet in the manifest may also say, with
positions in the pixels of the drawn picture (the picture itself stays as it was
painted):
  "scale_fix": 0.9             the whole sheet came out too big or too small
  "recolour": "crimson"        its orange glow should have been this colour
  "erase": [[[x, y], ...]]     shapes to rub out
  "paint": [{"shape": [[x, y], ...], "fill": "#a02c30"}]
                               flat colour over something that shouldn't be there
  "tint": [{"box": [x0, y0, x1, y1], "hue": 0.11, "sat": 0.75}]
                               recolour an eye (0 to 1); skin, whites and lashes stay
  "gather": [[x0, y0, x1, y1]] everything in this box is one frame, such as a
                               ring of smoke puffs with nobody in it
  "belongs": [{"to": [row, frame], "shape": [[x, y], ...], "fill": "#23252b"}]
                               this shape is part of that frame, though it's drawn
                               over its neighbour; "fill" closes the hole it leaves
  "behind": [{"shape": [[x, y], ...], "to": [[dx, dy], ...]}]
                               copies this shape that far across and down, behind
                               what's there: a sword painted in one row but not the next
"accents": ["#2f9e6a"] beside "colours" keeps small colours the shared palette would
drop, such as eyes and jewellery.
The manifest is written in game pixels. The sheet holds DENSITY picture pixels
for each of those, so the drawn detail survives; anims.json says how many
("density"), and the game shows the character at the same size either way.
Then it trims the frames, packs them together, snaps every frame to one shared palette and writes the sheet.

Usage:
    python3 tools/pack_hero_sheets.py art_source/heroes/renji/manifest.json [--debug DIR]
    python3 tools/pack_hero_sheets.py art_source/heroes/sakura/manifest.json [--debug DIR]
    python3 tools/pack_hero_sheets.py art_source/enemies/<id>/manifest.json
    python3 tools/pack_hero_sheets.py art_source/npcs/centre_crowd_*/manifest.json

Several manifests can be packed in one go; ones whose sheet isn't drawn yet are
passed over. Several people can share one sheet: each has their own manifest,
and the rows that belong to somebody else say {"skip": true, "frames": N}.

--debug writes an overlay per source sheet showing what was detected.
Needs Pillow (works with or without numpy/scipy).
"""

import argparse
import colorsys
import json
import os
import statistics
import sys

from PIL import Image, ImageChops, ImageColor, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALPHA_MIN = 128  # source alpha that counts as part of a sprite (faint fringes can bridge neighbours)
DENSITY = 3  # picture pixels per game pixel: 1:1 on a 1080p screen
COLOUR_BOOST = 4  # the finer sheets have room for more shades than the manifest's count
SHEET_WIDTH = 4096  # picture pixels; frames wrap onto a new row past this
BOX_FILTER = getattr(Image, "Resampling", Image).BOX


def label_alpha_runs(im: Image.Image):
    """8-connected component labelling using C-accelerated byte run scanning."""
    w, h = im.size
    a_mask = im.getchannel("A").point([0] * (ALPHA_MIN + 1) + [255] * (255 - ALPHA_MIN))
    raw = a_mask.tobytes()

    parent = []
    runs_by_y = [[] for _ in range(h)]  # each entry: [x0, x1, root_id]

    def find(i: int) -> int:
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for y in range(h):
        off = y * w
        if raw.find(255, off, off + w) == -1:
            continue
        pos = off
        end = off + w
        cur_runs = runs_by_y[y]
        prev_runs = runs_by_y[y - 1] if y > 0 else []
        pi = 0
        plen = len(prev_runs)
        while pos < end:
            s = raw.find(255, pos, end)
            if s == -1:
                break
            e = raw.find(0, s, end)
            if e == -1:
                e = end
            x0, x1 = s - off, e - off
            rid = len(parent)
            parent.append(rid)
            # 8-connectivity with previous row: overlap [x0 - 1, x1 + 1)
            while pi < plen and prev_runs[pi][1] < x0 - 1:
                pi += 1
            pj = pi
            while pj < plen and prev_runs[pj][0] <= x1:
                ra, rb = find(rid), find(prev_runs[pj][2])
                if ra != rb:
                    if ra < rb:
                        parent[rb] = ra
                    else:
                        parent[ra] = rb
                pj += 1
            cur_runs.append([x0, x1, rid])
            pos = e

    # Flatten roots and accumulate component bounding boxes and areas.
    raw_rgba = im.tobytes()
    w = im.size[0]
    comp_map = {}
    comps = []
    for y, row_runs in enumerate(runs_by_y):
        y_off = y * w * 4
        for run in row_runs:
            root = find(run[2])
            cid = comp_map.get(root)
            span = float(run[1] - run[0])
            if cid is None:
                cid = len(comps) + 1
                comp_map[root] = cid
                comps.append({
                    "ids": [cid],
                    "x0": run[0],
                    "x1": run[1],
                    "y0": y,
                    "y1": y + 1,
                    "size": span,
                    "raw_runs": [(y_off, run[0], run[1])],
                })
            else:
                c = comps[cid - 1]
                if run[0] < c["x0"]:
                    c["x0"] = run[0]
                if run[1] > c["x1"]:
                    c["x1"] = run[1]
                if y + 1 > c["y1"]:
                    c["y1"] = y + 1
                c["size"] += span
                c["raw_runs"].append((y_off, run[0], run[1]))
            run[2] = cid
    return runs_by_y, comps, raw_rgba


def _comp_body_size(c, raw_rgba: bytes, effect_mode: str) -> float:
    """Count non-effect opaque pixels so detached slash waves aren't mistaken for bodies."""
    non_fx = 0
    for y_off, x0, x1 in c["raw_runs"]:
        idx = y_off + x0 * 4
        for _ in range(x1 - x0):
            r = raw_rgba[idx]
            g = raw_rgba[idx + 1]
            b = raw_rgba[idx + 2]
            idx += 4
            # Also exclude pure white-hot slash cores (r, g, b all > 225) inside detached waves.
            if not _is_effect_px(r, g, b, effect_mode) and not (r > 225 and g > 210 and b > 225):
                non_fx += 1
    return float(non_fx)


def recolour(im: Image.Image, mode: str) -> Image.Image:
    """Turn a sheet's orange glow into the hero's own. Skin is paler, so it stays."""
    hue = {"crimson": 0.972, "cyan": 0.51, "magenta": 0.83}[mode]
    data = bytearray(im.tobytes())
    seen = {}
    for i in range(0, len(data), 4):
        if data[i + 3] == 0:
            continue
        rgb = bytes(data[i: i + 3])
        new = seen.get(rgb)
        if new is None:
            h, s, v = colorsys.rgb_to_hsv(*(c / 255 for c in rgb))
            glow = v > 0.4 and 0.005 < h < 0.14 and s > 0.64
            new = bytes(round(c * 255) for c in colorsys.hsv_to_rgb(hue, s, v)) if glow else rgb
            seen[rgb] = new
        data[i: i + 3] = new
    return Image.frombytes("RGBA", im.size, bytes(data))


def tint_iris(im: Image.Image, hue: float, sat: float) -> Image.Image:
    """Give an eye one colour, so it doesn't change from frame to frame."""
    data = bytearray(im.tobytes())
    for i in range(0, len(data), 4):
        h, s, v = colorsys.rgb_to_hsv(*(c / 255 for c in data[i: i + 3]))
        white = s < 0.22 and v > 0.62
        skin = v > 0.62 and (h < 0.095 or h > 0.9)
        if data[i + 3] == 0 or v < 0.24 or white or skin:
            continue
        data[i: i + 3] = bytes(round(c * 255) for c in colorsys.hsv_to_rgb(hue, max(s, sat), v))
    return Image.frombytes("RGBA", im.size, bytes(data))


def _shape_mask(size, shape) -> Image.Image:
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).polygon([tuple(p) for p in shape], fill=255)
    return mask


def touch_up(im: Image.Image, sheet):
    """Apply the sheet's corrections. Returns the picture, and what to give back
    to each frame: {(row, frame): [picture as big as the sheet, ...]}."""
    if "recolour" in sheet:
        im = recolour(im, sheet["recolour"])
    clear = Image.new("RGBA", im.size, (0, 0, 0, 0))
    for shape in sheet.get("erase", []):
        im = Image.composite(clear, im, _shape_mask(im.size, shape))
    for part in sheet.get("paint", []):
        im = Image.composite(Image.new("RGBA", im.size, part["fill"]), im, _shape_mask(im.size, part["shape"]))
    for part in sheet.get("tint", []):
        im.paste(tint_iris(im.crop(part["box"]), part["hue"], part["sat"]), tuple(part["box"][:2]))
    for part in sheet.get("behind", []):
        piece = Image.composite(im, clear, _shape_mask(im.size, part["shape"]))
        box = piece.getbbox()
        for dx, dy in part["to"]:
            under = clear.copy()
            under.paste(piece.crop(box), (box[0] + dx, box[1] + dy))
            im = Image.alpha_composite(under, im)
    given = {}
    for part in sheet.get("belongs", []):
        mask = _shape_mask(im.size, part["shape"])
        given.setdefault(tuple(part["to"]), []).append(Image.composite(im, clear, mask))
        under = Image.new("RGBA", im.size, part["fill"]) if "fill" in part else clear
        im = Image.composite(under, im, mask)
    return im, given


def give_back(im: Image.Image, runs_by_y, s, parts):
    """The sprite with its own parts back on, and the box updated to match."""
    x0, y0, x1, y1 = s["x0"], s["y0"], s["x1"], s["y1"]
    for part in parts:
        b = part.getbbox()
        x0, y0, x1, y1 = min(x0, b[0]), min(y0, b[1]), max(x1, b[2]), max(y1, b[3])
    out = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    out.paste(cut_sprite(im, runs_by_y, s), (s["x0"] - x0, s["y0"] - y0))
    for part in parts:
        out.alpha_composite(part.crop((x0, y0, x1, y1)))
    s.update(x0=x0, y0=y0, x1=x1, y1=y1)
    return out


def find_sprites(im: Image.Image, row_counts, effect_mode="orange", gather=()):
    """Return (runs_by_y, rows) where each row is a list of sprite dicts."""
    runs_by_y, comps, raw_rgba = label_alpha_runs(im)
    if not comps:
        return runs_by_y, [[] for _ in row_counts]
    for c in comps:
        c["body_size"] = _comp_body_size(c, raw_rgba, effect_mode)
        del c["raw_runs"]
    biggest = max(c["body_size"] for c in comps)
    for x0, y0, x1, y1 in gather:
        inside = [c for c in comps if x0 <= (c["x0"] + c["x1"]) / 2 <= x1 and y0 <= (c["y0"] + c["y1"]) / 2 <= y1]
        for c in inside[1:]:
            _merge(inside[0], c)
            comps.remove(c)
        inside[0]["body_size"] = biggest
    bodies = [c for c in comps if c["body_size"] >= biggest * 0.14]
    bits = [c for c in comps if c["body_size"] < biggest * 0.14]

    nrows = len(row_counts)
    centres = sorted(((c["y0"] + c["y1"]) / 2, k) for k, c in enumerate(bodies))
    gaps = sorted(range(len(centres) - 1), key=lambda i: centres[i + 1][0] - centres[i][0], reverse=True)
    cuts = sorted(gaps[: nrows - 1])
    rows, start = [], 0
    for cut in cuts + [len(centres) - 1]:
        rows.append([bodies[k] for _, k in centres[start: cut + 1]])
        start = cut + 1

    result = []
    for row, want in zip(rows, row_counts):
        row.sort(key=lambda c: c["x0"])
        merged = []
        for c in row:
            if merged:
                p = merged[-1]
                overlap = min(p["x1"], c["x1"]) - max(p["x0"], c["x0"])
                if overlap > 0.5 * min(p["x1"] - p["x0"], c["x1"] - c["x0"]):
                    _merge(p, c)
                    continue
            merged.append(c)
        while len(merged) > want:
            best = None
            for i in range(len(merged) - 1):
                a, b = merged[i], merged[i + 1]
                gap = b["x0"] - a["x1"]
                score = gap + 0.002 * min(a["size"], b["size"])
                if best is None or score < best[0]:
                    best = (score, i)
            i = best[1]
            _merge(merged[i], merged[i + 1])
            del merged[i + 1]
        while len(merged) < want:
            i = max(range(len(merged)), key=lambda k: merged[k]["x1"] - merged[k]["x0"])
            merged[i: i + 1] = _split(im, runs_by_y, merged[i], effect_mode)
        result.append(merged)

    all_sprites = [s for row in result for s in row]
    for b in bits:
        if b["size"] < 4:
            continue
        cx, cy = (b["x0"] + b["x1"]) / 2, (b["y0"] + b["y1"]) / 2
        best = min(all_sprites, key=lambda s: _box_dist(s, cx, cy))
        if _box_dist(best, cx, cy) < 120:
            _merge(best, b)
    return runs_by_y, result


def _merge(a, b):
    a["ids"] += b["ids"]
    if "clip" in a:
        a["clip"] = (min(a["clip"][0], b["x0"]), max(a["clip"][1], b["x1"]))
    a["x0"], a["x1"] = min(a["x0"], b["x0"]), max(a["x1"], b["x1"])
    a["y0"], a["y1"] = min(a["y0"], b["y0"]), max(a["y1"], b["y1"])
    a["size"] += b["size"]


def _box_dist(s, x, y):
    dx = max(s["x0"] - x, 0, x - s["x1"])
    dy = max(s["y0"] - y, 0, y - s["y1"])
    return (dx * dx + dy * dy) ** 0.5


def cut_sprite(im: Image.Image, runs_by_y, s) -> Image.Image:
    x0, x1, y0, y1 = s["x0"], s["x1"], s["y0"], s["y1"]
    cw, ch = x1 - x0, y1 - y0
    keep_ids = set(s["ids"])
    clip_x0, clip_x1 = s.get("clip", (x0, x1))
    mask_buf = bytearray(cw * ch)
    for y in range(y0, y1):
        row_off = (y - y0) * cw
        for rx0, rx1, cid in runs_by_y[y]:
            if cid in keep_ids:
                sx0 = max(rx0, x0, clip_x0)
                sx1 = min(rx1, x1, clip_x1)
                if sx1 > sx0:
                    mask_buf[row_off + (sx0 - x0): row_off + (sx1 - x0)] = b"\xff" * (sx1 - sx0)
    sub = im.crop((x0, y0, x1, y1)).copy()
    keep_mask = Image.frombytes("L", (cw, ch), bytes(mask_buf))
    zero = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    return Image.composite(sub, zero, keep_mask)


def _is_effect_px(r: int, g: int, b: int, effect_mode: str) -> bool:
    mx = r if r >= g else g
    if b > mx:
        mx = b
    mn = r if r <= g else g
    if b < mn:
        mn = b
    if effect_mode == "magenta":
        # Bright electric violet-magenta blade/slash glow; ignores muted crimson/rose outfit.
        return mx > 150 and (mx - mn) > 80 and (b - g) > 55 and (r - g) > 55
    if effect_mode == "crimson":
        # Kuro's blade edge and slashes; the scarf is the same hue but much darker.
        return mx > 205 and (mx - mn) > 110 and r > b + 60 and r > g + 110
    if effect_mode == "cyan":
        # Volt's plasma and thrusters; the blue panels and hair have far less green.
        return mx > 190 and (mx - mn) > 80 and g > 165 and b >= g and b > r + 80
    # Default ("orange"): bright, saturated orange/yellow blade glow, smears and embers.
    return mx > 150 and (mx - mn) > 90 and r >= b


def _body_mask(spr: Image.Image, effect_mode: str):
    """Return (w, h, alpha_grid, body_grid) as flat bytearrays (1 where opaque/body)."""
    w, h = spr.size
    raw = spr.tobytes()
    a_buf = bytearray(w * h)
    b_buf = bytearray(w * h)
    idx = 0
    for p in range(w * h):
        r = raw[idx]
        g = raw[idx + 1]
        b = raw[idx + 2]
        a = raw[idx + 3]
        idx += 4
        if a > ALPHA_MIN:
            a_buf[p] = 1
            if not _is_effect_px(r, g, b, effect_mode):
                b_buf[p] = 1
    return w, h, a_buf, b_buf


def _split(im: Image.Image, runs_by_y, s, effect_mode: str):
    spr = cut_sprite(im, runs_by_y, s)
    w, h, _, body = _body_mask(spr, effect_mode)
    cols = [0] * w
    for y in range(h):
        off = y * w
        for x in range(w):
            cols[x] += body[off + x]
    lo, hi = int(w * 0.3), max(int(w * 0.3) + 1, int(w * 0.7))
    min_x = min(range(lo, hi), key=lambda x: cols[x])
    cut = s["x0"] + min_x
    keep_ids = set(s["ids"])
    parts = []
    for px0, px1 in ((s["x0"], cut), (cut, s["x1"])):
        ys = []
        for y in range(s["y0"], s["y1"]):
            for rx0, rx1, cid in runs_by_y[y]:
                if cid in keep_ids and min(rx1, px1) > max(rx0, px0):
                    ys.append(y)
                    break
        py0, py1 = (ys[0], ys[-1] + 1) if ys else (s["y0"], s["y1"])
        parts.append(dict(s, ids=list(s["ids"]), x0=px0, x1=px1, y0=py0, y1=py1, clip=(px0, px1)))
    return parts


def torso_x(spr: Image.Image, effect_mode: str) -> float:
    """Horizontal centre of the dark body pixels in the torso band (ignores blade and effects)."""
    w, h, _, body = _body_mask(spr, effect_mode)
    y0, y1 = int(h * 0.15), int(h * 0.6)
    xs = []
    for y in range(y0, y1):
        off = y * w
        for x in range(w):
            if body[off + x]:
                xs.append(x)
    if len(xs) < 20:
        xs = [x for y in range(h) for x in range(w) if body[y * w + x]]
    if not xs:
        return w / 2.0
    return float(statistics.median(xs))


def head_height(spr: Image.Image, effect_mode: str) -> int:
    """Feet-to-top height measured in a column around the torso."""
    w, h, a_buf, body = _body_mask(spr, effect_mode)
    cx = torso_x(spr, effect_mode)
    half = w * 0.12
    x0, x1 = max(0, int(cx - half)), min(w, int(cx + half) + 1)
    top_y = 0
    for y in range(h):
        off = y * w
        if any(body[off + x] for x in range(x0, x1)):
            top_y = y
            break
    bottom_y = h - 1
    for y in range(h - 1, -1, -1):
        off = y * w
        if any(a_buf[off + x] for x in range(w)):
            bottom_y = y
            break
    return max(1, bottom_y - top_y + 1)


def downscale(spr: Image.Image, scale: float) -> Image.Image:
    w, h = spr.size
    nw, nh = max(1, round(w * scale)), max(1, round(h * scale))
    r, g, b, a = spr.split()
    # Premultiply RGB by alpha so transparent pixels don't bleed dark fringes into edges.
    pr = ImageChops.multiply(r, a).resize((nw, nh), BOX_FILTER)
    pg = ImageChops.multiply(g, a).resize((nw, nh), BOX_FILTER)
    pb = ImageChops.multiply(b, a).resize((nw, nh), BOX_FILTER)
    pa = a.resize((nw, nh), BOX_FILTER)

    rb, gb, bb, ab = pr.tobytes(), pg.tobytes(), pb.tobytes(), pa.tobytes()
    out = bytearray(nw * nh * 4)
    for i in range(nw * nh):
        ai = ab[i]
        if ai > 127:
            o = i * 4
            out[o] = min(255, (rb[i] * 255 + ai // 2) // ai)
            out[o + 1] = min(255, (gb[i] * 255 + ai // 2) // ai)
            out[o + 2] = min(255, (bb[i] * 255 + ai // 2) // ai)
            out[o + 3] = 255
    return Image.frombytes("RGBA", (nw, nh), bytes(out))


def count_opaque(im: Image.Image) -> int:
    a = im.getchannel("A").tobytes()
    return len(a) - a.count(0)


def layout_frames(anims, density: int):
    """Place each animation's frames, trimmed, left to right in rows.

    Returns (boxes, width, height). A box is [x, y, w, h, left, top] in game
    pixels: where the frame is in the sheet, and where it sits in its cell.
    Every box keeps a clear game pixel all round for the outline shader.
    """
    boxes, x, y, shelf, widest = [], 0, 0, 0, 0
    for cells in anims:
        row = []
        for cell in cells:
            cw, ch = cell.size[0] // density, cell.size[1] // density
            x0, y0, x1, y1 = cell.getchannel("A").getbbox() or (0, 0, density, density)
            # Trim the same amount off both sides: Godot's Sprite3D doesn't mirror an
            # uneven trim when a sprite is flipped, and the character would jump.
            left = max(0, min(x0 // density, cw - -(-x1 // density)) - 1)
            top = max(0, y0 // density - 1)
            w = cw - left * 2
            h = min(ch, -(-y1 // density) + 1) - top
            if x and (x + w) * density > SHEET_WIDTH:
                x, y, shelf = 0, y + shelf, 0
            row.append([x, y, w, h, left, top])
            x += w
            shelf = max(shelf, h)
            widest = max(widest, x)
        boxes.append(row)
    return boxes, widest * density, (y + shelf) * density


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("manifests", nargs="+", metavar="manifest")
    ap.add_argument("--density", type=int, help="picture pixels per game pixel (default: the manifest's, or 3)")
    ap.add_argument("--debug", help="write detection overlays here")
    args = ap.parse_args()
    for path in args.manifests:
        if len(args.manifests) > 1:
            folder = os.path.dirname(os.path.abspath(path))
            with open(path) as fh:
                missing = [s["file"] for s in json.load(fh)["sheets"] if not os.path.exists(os.path.join(folder, s["file"]))]
            if missing:
                print(f"{os.path.basename(folder)}: waiting for {', '.join(os.path.basename(m) for m in missing)}")
                continue
        pack(path, args)


def pack(manifest, args):
    with open(manifest) as fh:
        man = json.load(fh)
    src_dir = os.path.dirname(os.path.abspath(manifest))
    # The manifest is in game pixels; the sheet holds `density` picture pixels for each.
    density = args.density or man.get("density", DENSITY)
    cell_w, cell_h = (v * density for v in man["cell"])
    ax, ay = (v * density for v in man["anchor"])
    target_h = man["height"] * density
    effect_mode = man.get("effect_mode", "orange")
    out_dir = os.path.join(ROOT, man["output"])
    if args.debug:
        os.makedirs(args.debug, exist_ok=True)

    anims = []  # (name, spec, [Image cells])
    problems = []
    for sheet in man["sheets"]:
        path = os.path.join(src_dir, sheet["file"])
        im = Image.open(path).convert("RGBA")
        if im.getchannel("A").getextrema()[0] == 255:
            # Painted on a flat colour because the image model can't do transparency.
            from slice_ui import key_out  # needs numpy and scipy, which other sheets don't
            im = key_out(im)
        im, given = touch_up(im, sheet)
        counts = [sum(a["frames"] for a in row) for row in sheet["rows"]]
        runs_by_y, rows = find_sprites(im, counts, effect_mode, sheet.get("gather", ()))
        found = [len(r) for r in rows]
        if found != counts:
            problems.append(f"{sheet['file']}: expected {counts} frames per row, found {found}")

        if args.debug:
            bg = Image.new("RGBA", im.size, (40, 40, 48, 255))
            bg.alpha_composite(im)
            d = ImageDraw.Draw(bg)
            for r_idx, row in enumerate(rows):
                for i_idx, s in enumerate(row):
                    d.rectangle([s["x0"], s["y0"], s["x1"], s["y1"]], outline=(0, 255, 120), width=3)
                    d.text((s["x0"] + 4, s["y0"] + 2), f"{r_idx}.{i_idx}", fill=(255, 255, 0))
            bg.convert("RGB").save(os.path.join(args.debug, os.path.basename(sheet["file"]).replace(".png", "_detect.png")))

        if found != counts:
            continue

        rr, rf = sheet["ref"]
        ref = cut_sprite(im, runs_by_y, rows[rr][rf])
        scale = target_h * sheet.get("ref_ratio", 1.0) / head_height(ref, effect_mode)
        scale *= sheet.get("scale_fix", 1.0)
        print(f"{sheet['file']}: rows {found}, scale {scale:.3f}")
        if scale > 1.1:
            print(f"  ! drawn too small for density {density}: it's being enlarged. "
                  "Set a lower \"density\" in the manifest, or make the sheet bigger.")

        for r_idx, row in enumerate(rows):
            row_bottom = max(s["y1"] for s in row)
            i = 0
            for spec in sheet["rows"][r_idx]:
                if spec.get("skip"):
                    i += spec["frames"]
                    continue
                cells = []
                drop = set(spec.get("drop", ()))
                for f, s in enumerate(row[i: i + spec["frames"]], i):
                    if (f - i) in drop:
                        continue
                    spr = give_back(im, runs_by_y, s, given.get((r_idx, f), []))
                    if "pitch" in spec:
                        width, middle = spec["pitch"]
                        cx = (f - i) * width + middle - s["x0"]
                    else:
                        cx = torso_x(spr, effect_mode)
                    small = downscale(spr, scale)
                    sw, sh = small.size
                    cell = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
                    ox = round(ax - cx * scale)
                    lift = (row_bottom - s["y1"]) * scale if spec.get("align", "feet") == "row" else 0
                    lift += spec.get("lift", 0) * density
                    oy = round(ay - sh - lift)
                    x0, y0 = max(ox, 0), max(oy, 0)
                    x1, y1 = min(ox + sw, cell_w), min(oy + sh, cell_h)
                    if x1 > x0 and y1 > y0:
                        part = small.crop((x0 - ox, y0 - oy, x1 - ox, y1 - oy))
                        cell.paste(part, (x0, y0))
                        lost = count_opaque(small) - count_opaque(part)
                    else:
                        lost = count_opaque(small)
                    if lost > 0:
                        problems.append(f"{spec['name']} frame {len(cells)}: {lost} px clipped by the cell")
                    cells.append(cell)
                i += spec["frames"]
                if "order" in spec:
                    cells = [cells[k].copy() for k in spec["order"]]
                if anims and anims[-1][0] == spec["name"]:
                    anims[-1][2].extend(cells)
                else:
                    anims.append((spec["name"], spec, cells))

    for p in problems:
        print("  !", p)
    if any("expected" in p for p in problems):
        sys.exit("Fix the frame counts above (or the manifest) and run again.")

    by_name = {name: cells for name, _, cells in anims}
    for fix in man.get("fixes", []):
        cells = by_name[fix["anim"]]
        x, y, w, h = (v * density for v in fix["box"])
        cells[fix["frame"]].paste(cells[fix["from"]].crop((x, y, x + w, y + h)), (x, y))

    # Trim every frame to what is drawn in it and lay the frames out in rows,
    # then quantise opaque pixels to one shared palette.
    boxes, full_w, full_h = layout_frames([cells for _, _, cells in anims], density)
    sheet_rgba = Image.new("RGBA", (full_w, full_h), (0, 0, 0, 0))
    for (_, _, cells), row_boxes in zip(anims, boxes):
        for cell, (sx, sy, bw, bh, ox, oy) in zip(cells, row_boxes):
            sx, sy, bw, bh, ox, oy = (v * density for v in (sx, sy, bw, bh, ox, oy))
            sheet_rgba.paste(cell.crop((ox, oy, ox + bw, oy + bh)), (sx, sy))

    alpha = sheet_rgba.getchannel("A")
    rgb_bytes = sheet_rgba.convert("RGB").tobytes()
    a_bytes = alpha.tobytes()
    fx_boost = int(man.get("effect_palette_weight", 1))
    opaque_rgb = bytearray()
    for i, a_val in enumerate(a_bytes):
        if a_val > 0:
            o = i * 3
            px_rgb = rgb_bytes[o: o + 3]
            opaque_rgb.extend(px_rgb)
            if fx_boost > 1 and _is_effect_px(px_rgb[0], px_rgb[1], px_rgb[2], effect_mode):
                opaque_rgb.extend(px_rgb * (fx_boost - 1))

    colours = min(256, man.get("colours", 32) * (1 if density == 1 else COLOUR_BOOST))
    n_opaque = max(1, len(opaque_rgb) // 3)
    if len(opaque_rgb) < 3:
        opaque_rgb = bytearray([0, 0, 0])
    sample_img = Image.frombytes("RGB", (n_opaque, 1), bytes(opaque_rgb))
    accents = [ImageColor.getrgb(c) for c in man.get("accents", [])]
    pal = sample_img.quantize(colors=colours - len(accents), method=Image.Quantize.MEDIANCUT)
    if accents:
        kept = pal.getpalette()[: (colours - len(accents)) * 3]
        pal.putpalette(kept + [v for c in accents for v in c])
    quant_rgb = sheet_rgba.convert("RGB").quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
    out_img = quant_rgb.copy()
    out_img.putalpha(alpha)
    # Zero RGB under transparent pixels so file size stays tiny and clean.
    zero_rgba = Image.new("RGBA", (full_w, full_h), (0, 0, 0, 0))
    out_img = Image.composite(out_img, zero_rgba, alpha)

    os.makedirs(out_dir, exist_ok=True)
    out_img.save(os.path.join(out_dir, "sheet.png"))
    meta = {
        "id": man["id"],
        "source": os.path.relpath(manifest, ROOT) + " (built by tools/pack_hero_sheets.py)",
        "sheet": "sheet.png",
        "density": density,
        "cell_w": man["cell"][0],
        "cell_h": man["cell"][1],
        "anchor_x": man["anchor"][0],
        "anchor_y": man["anchor"][1] - man.get("origin_lift", 0),
        "animations": {},
    }
    for row_idx, (name, spec, cells) in enumerate(anims):
        meta["animations"][name] = {
            "row": row_idx,
            "frames": len(cells),
            "fps": spec["fps"],
            "loop": spec.get("loop", False),
            "boxes": boxes[row_idx],
        }
        if "speed" in spec:
            meta["animations"][name]["speed"] = spec["speed"]
    with open(os.path.join(out_dir, "anims.json"), "w") as fh:
        # One line per animation keeps the file readable now that it lists boxes.
        lines = [f"    {json.dumps(k)}: {json.dumps(v)}" for k, v in meta.pop("animations").items()]
        head = json.dumps(meta, indent=2)[:-2]
        fh.write(head + ',\n  "animations": {\n' + ",\n".join(lines) + "\n  }\n}\n")
    print(f"Wrote {len(anims)} animations, {sum(len(c) for _, _, c in anims)} frames to {os.path.relpath(out_dir, ROOT)}")


if __name__ == "__main__":
    main()
