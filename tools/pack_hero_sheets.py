#!/usr/bin/env python3
"""Pack generated hero sprite sheets into the game's sheet format.

The image model draws each sheet as loose rows of sprites on a transparent
background: frames are not on a grid, rows are uneven and every sheet comes out
at its own scale. This script turns a set of those sheets into the one layout
the game reads (see docs/prototype.md):

    assets/heroes/<id>/sheet.png    one animation per row, uniform cells
    assets/heroes/<id>/anims.json   cell size, feet anchor, animation table

What it does, per source sheet:
  1. Finds every sprite: labels the opaque pixels, groups the big pieces into
     rows, merges pieces that belong to one sprite and attaches stray embers
     and smears to the nearest sprite in the same row.
  2. Checks the count in each row against the manifest, so a sheet with a
     missing or extra frame fails loudly instead of shifting every animation.
  3. Scales the sheet so its reference frame (a standing pose) is the hero's
     on-screen height, using a box filter, then hardens the alpha.
  4. Lines frames up: the torso centre goes on anchor_x; the feet go on
     anchor_y ("feet" mode) or keep their height relative to the row's lowest
     frame ("row" mode, for climbs, knockdowns and leaps).
Then it snaps every frame to one shared palette and writes the sheet.

Usage:
    python3 tools/pack_hero_sheets.py art_source/heroes/renji/manifest.json [--debug DIR]
    python3 tools/pack_hero_sheets.py art_source/enemies/<id>/manifest.json   (enemies too)

--debug writes an overlay per source sheet showing what was detected.
Needs Pillow, numpy and scipy.
"""

import argparse
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALPHA_MIN = 128  # source alpha that counts as part of a sprite (faint fringes can bridge neighbours)


def find_sprites(rgba, row_counts):
    """Return a list of rows, each a list of sprite masks' bounding boxes and label sets."""
    mask = rgba[:, :, 3] > ALPHA_MIN
    labels, n = ndimage.label(mask, structure=np.ones((3, 3)))
    objs = ndimage.find_objects(labels)
    sizes = ndimage.sum(mask, labels, range(1, n + 1))
    comps = []
    for i, (sl, size) in enumerate(zip(objs, sizes), start=1):
        comps.append({"ids": [i], "x0": sl[1].start, "x1": sl[1].stop,
                      "y0": sl[0].start, "y1": sl[0].stop, "size": float(size)})
    biggest = max(c["size"] for c in comps)
    bodies = [c for c in comps if c["size"] >= biggest * 0.12]
    bits = [c for c in comps if c["size"] < biggest * 0.12]

    # Rows: cluster bodies by their vertical centre into as many rows as the manifest says.
    nrows = len(row_counts)
    centres = sorted(((c["y0"] + c["y1"]) / 2, k) for k, c in enumerate(bodies))
    gaps = sorted(range(len(centres) - 1), key=lambda i: centres[i + 1][0] - centres[i][0], reverse=True)
    cuts = sorted(gaps[: nrows - 1])
    rows, start = [], 0
    for cut in cuts + [len(centres) - 1]:
        rows.append([bodies[k] for _, k in centres[start: cut + 1]])
        start = cut + 1

    result = []
    for r, (row, want) in enumerate(zip(rows, row_counts)):
        row.sort(key=lambda c: c["x0"])
        # Merge pieces whose horizontal spans overlap a lot (a blade cut off from its body).
        merged = []
        for c in row:
            if merged:
                p = merged[-1]
                overlap = min(p["x1"], c["x1"]) - max(p["x0"], c["x0"])
                if overlap > 0.5 * min(p["x1"] - p["x0"], c["x1"] - c["x0"]):
                    _merge(p, c)
                    continue
            merged.append(c)
        # Too many: merge the pair with the smallest gap, smaller piece first.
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
        # Too few: two sprites joined by a smear. Split the widest one where the body pixels are thinnest.
        while len(merged) < want:
            i = max(range(len(merged)), key=lambda k: merged[k]["x1"] - merged[k]["x0"])
            merged[i:i + 1] = _split(rgba, labels, merged[i])
        result.append(merged)

    # Attach every small piece to the nearest sprite (in any row) by box distance.
    all_sprites = [s for row in result for s in row]
    for b in bits:
        if b["size"] < 4:
            continue
        cx, cy = (b["x0"] + b["x1"]) / 2, (b["y0"] + b["y1"]) / 2
        best = min(all_sprites, key=lambda s: _box_dist(s, cx, cy))
        if _box_dist(best, cx, cy) < 120:
            _merge(best, b)
    return labels, result


def _split(rgba, labels, s):
    img = cut_sprite(rgba, labels, s)
    body = (img[:, :, 3] > ALPHA_MIN) & ~is_effect(img)
    cols = body.sum(0)
    w = len(cols)
    lo, hi = int(w * 0.3), int(w * 0.7)
    cut = s["x0"] + lo + int(np.argmin(cols[lo:hi]))
    parts = []
    for x0, x1 in ((s["x0"], cut), (cut, s["x1"])):
        p = dict(s, ids=list(s["ids"]), x0=x0, x1=x1, clip=(x0, x1))
        rows = (np.isin(labels[s["y0"]:s["y1"], x0:x1], s["ids"])).any(1).nonzero()[0]
        p["y0"], p["y1"] = s["y0"] + rows[0], s["y0"] + rows[-1] + 1
        parts.append(p)
    return parts


def _merge(a, b):
    a["ids"] += b["ids"]
    if "clip" in a:  # a split sprite takes whole pieces from now on
        a["clip"] = (min(a["clip"][0], b["x0"]), max(a["clip"][1], b["x1"]))
    a["x0"], a["x1"] = min(a["x0"], b["x0"]), max(a["x1"], b["x1"])
    a["y0"], a["y1"] = min(a["y0"], b["y0"]), max(a["y1"], b["y1"])
    a["size"] += b["size"]


def _box_dist(s, x, y):
    dx = max(s["x0"] - x, 0, x - s["x1"])
    dy = max(s["y0"] - y, 0, y - s["y1"])
    return (dx * dx + dy * dy) ** 0.5


def cut_sprite(rgba, labels, s):
    sl = (slice(s["y0"], s["y1"]), slice(s["x0"], s["x1"]))
    keep = np.isin(labels[sl], s["ids"])
    if "clip" in s:
        xs = np.arange(s["x0"], s["x1"])
        keep &= ((xs >= s["clip"][0]) & (xs < s["clip"][1]))[None, :]
    img = rgba[sl].copy()
    img[~keep] = 0
    return img


def is_effect(img):
    """Bright, saturated orange/yellow pixels: blade glow, smears, embers."""
    rgb = img[:, :, :3].astype(int)
    mx, mn = rgb.max(2), rgb.min(2)
    return (mx > 150) & ((mx - mn) > 90) & (rgb[:, :, 0] >= rgb[:, :, 2])


def torso_x(img):
    """Horizontal centre of the dark body pixels in the torso band (ignores blade and effects)."""
    a = img[:, :, 3] > ALPHA_MIN
    h = img.shape[0]
    body = a & ~is_effect(img)
    band = body[int(h * 0.15): int(h * 0.6)]
    if band.sum() < 20:
        band = body
    ys, xs = np.nonzero(band)
    if len(xs) == 0:
        return img.shape[1] / 2
    return float(np.median(xs))


def head_height(img):
    """Feet-to-top height measured in a column around the torso, so a raised blade off to the side doesn't count."""
    a = img[:, :, 3] > ALPHA_MIN
    cx = torso_x(img)
    half = img.shape[1] * 0.12
    col = a[:, max(0, int(cx - half)): int(cx + half) + 1] & ~is_effect(img)[:, max(0, int(cx - half)): int(cx + half) + 1]
    ys = np.nonzero(col.any(1))[0]
    bottom = np.nonzero(a.any(1))[0][-1]
    return bottom - ys[0] + 1


def downscale(img, scale):
    h, w = img.shape[:2]
    nw, nh = max(1, round(w * scale)), max(1, round(h * scale))
    # Premultiply so transparent pixels don't bleed dark fringes into edges.
    f = img.astype(np.float32) / 255
    f[:, :, :3] *= f[:, :, 3:4]
    chans = [np.array(Image.fromarray(f[:, :, c]).resize((nw, nh), Image.BOX)) for c in range(4)]
    out = np.stack(chans, 2)
    alpha = out[:, :, 3]
    rgb = np.where(alpha[:, :, None] > 1e-4, out[:, :, :3] / np.maximum(alpha[:, :, None], 1e-4), 0)
    res = np.zeros((nh, nw, 4), np.uint8)
    res[:, :, :3] = np.clip(rgb * 255 + 0.5, 0, 255)
    res[:, :, 3] = np.where(alpha > 0.5, 255, 0)
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("manifest")
    ap.add_argument("--debug", help="write detection overlays here")
    args = ap.parse_args()

    man = json.load(open(args.manifest))
    src_dir = os.path.dirname(os.path.abspath(args.manifest))
    cell_w, cell_h = man["cell"]
    ax, ay = man["anchor"]
    target_h = man["height"]
    out_dir = os.path.join(ROOT, man["output"])
    if args.debug:
        os.makedirs(args.debug, exist_ok=True)

    anims = []  # (name, spec, [cells])
    problems = []
    for sheet in man["sheets"]:
        path = os.path.join(src_dir, sheet["file"])
        rgba = np.array(Image.open(path).convert("RGBA"))
        counts = [sum(a["frames"] for a in row) for row in sheet["rows"]]
        labels, rows = find_sprites(rgba, counts)
        found = [len(r) for r in rows]
        if found != counts:
            problems.append(f"{sheet['file']}: expected {counts} frames per row, found {found}")

        if args.debug:
            dbg = Image.fromarray(rgba).convert("RGBA")
            bg = Image.new("RGBA", dbg.size, (40, 40, 48, 255))
            bg.alpha_composite(dbg)
            d = ImageDraw.Draw(bg)
            for r, row in enumerate(rows):
                for i, s in enumerate(row):
                    d.rectangle([s["x0"], s["y0"], s["x1"], s["y1"]], outline=(0, 255, 120), width=3)
                    d.text((s["x0"] + 4, s["y0"] + 2), f"{r}.{i}", fill=(255, 255, 0))
            bg.convert("RGB").save(os.path.join(args.debug, sheet["file"].replace(".png", "_detect.png")))

        if found != counts:
            continue

        rr, rf = sheet["ref"]
        ref = cut_sprite(rgba, labels, rows[rr][rf])
        scale = target_h * sheet.get("ref_ratio", 1.0) / head_height(ref)
        scale *= sheet.get("scale_fix", 1.0)  # hand correction when the reference pose misleads
        print(f"{sheet['file']}: rows {found}, scale {scale:.3f}")

        for r, row in enumerate(rows):
            row_bottom = max(s["y1"] for s in row)
            i = 0
            for spec in sheet["rows"][r]:
                cells = []
                for s in row[i: i + spec["frames"]]:
                    img = cut_sprite(rgba, labels, s)
                    cx = torso_x(img)
                    small = downscale(img, scale)
                    cell = np.zeros((cell_h, cell_w, 4), np.uint8)
                    ox = round(ax - cx * scale)
                    lift = (row_bottom - s["y1"]) * scale if spec.get("align", "feet") == "row" else 0
                    oy = round(ay - small.shape[0] - lift)
                    # Paste with clipping, and note anything that falls outside the cell.
                    x0, y0 = max(ox, 0), max(oy, 0)
                    x1, y1 = min(ox + small.shape[1], cell_w), min(oy + small.shape[0], cell_h)
                    part = small[y0 - oy: y1 - oy, x0 - ox: x1 - ox]
                    cell[y0:y1, x0:x1] = part
                    lost = int((small[:, :, 3] > 0).sum() - (part[:, :, 3] > 0).sum())
                    if lost > 0:
                        problems.append(f"{spec['name']} frame {len(cells)}: {lost} px clipped by the cell")
                    cells.append(cell)
                i += spec["frames"]
                if anims and anims[-1][0] == spec["name"]:
                    anims[-1][2].extend(cells)  # one long move drawn across two rows
                else:
                    anims.append((spec["name"], spec, cells))

    for p in problems:
        print("  !", p)
    if any("expected" in p for p in problems):
        sys.exit("Fix the frame counts above (or the manifest) and run again.")

    # One shared palette for the whole hero.
    max_frames = max(len(c) for _, _, c in anims)
    sheet_img = np.zeros((cell_h * len(anims), cell_w * max_frames, 4), np.uint8)
    for row, (_, _, cells) in enumerate(anims):
        for f, cell in enumerate(cells):
            sheet_img[row * cell_h:(row + 1) * cell_h, f * cell_w:(f + 1) * cell_w] = cell
    opaque = sheet_img[:, :, 3] > 0
    colours = man.get("colours", 32)
    px = Image.fromarray(sheet_img[:, :, :3][opaque][None, :, :])
    pal = px.quantize(colors=colours, method=Image.Quantize.MEDIANCUT)
    full = Image.fromarray(sheet_img[:, :, :3]).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
    out = np.dstack([np.array(full), np.where(opaque, 255, 0).astype(np.uint8)])

    os.makedirs(out_dir, exist_ok=True)
    Image.fromarray(out, "RGBA").save(os.path.join(out_dir, "sheet.png"))
    meta = {
        "id": man["id"],
        "source": os.path.relpath(args.manifest, ROOT) + " (built by tools/pack_hero_sheets.py)",
        "sheet": "sheet.png",
        "cell_w": cell_w, "cell_h": cell_h,
        # origin_lift: flying enemies keep their node origin at the body's
        # centre, so the game anchor sits that many pixels above the feet.
        "anchor_x": ax, "anchor_y": ay - man.get("origin_lift", 0),
        "animations": {},
    }
    for row, (name, spec, cells) in enumerate(anims):
        meta["animations"][name] = {"row": row, "frames": len(cells), "fps": spec["fps"], "loop": spec.get("loop", False)}
    with open(os.path.join(out_dir, "anims.json"), "w") as fh:
        json.dump(meta, fh, indent=2)
        fh.write("\n")
    print(f"Wrote {len(anims)} animations, {sum(len(c) for _, _, c in anims)} frames to {os.path.relpath(out_dir, ROOT)}")


if __name__ == "__main__":
    main()
