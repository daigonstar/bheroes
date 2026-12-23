#!/usr/bin/env python3
"""Cut Robb's metro sheets (art_source/metro/*.png) into the metro's textures.

    python3 tools/slice_metro.py              both sheets
    python3 tools/slice_metro.py --out DIR    write somewhere else, to look first

Needs Pillow, numpy and scipy. Prompts and layouts: docs/metro_art_prompts.md.
Writes assets/textures/metro/*.png and their sizes in pieces.json. A new size
only shows after the 3D sets are built again (docs/dev/metro.md).

To change one piece, redraw it on its sheet in the same place and run this.
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

from slice_hub import ROOT, find_pieces, shrink

SRC = os.path.join(ROOT, "art_source", "metro")
OUT = os.path.join(ROOT, "assets", "textures", "metro")

# Finished height in pixels; the width follows. One pixel is 5 cm in the 3D set.
# "xy" is cut to repeat in both directions, "x" only sideways, "" is used as it
# is (the two car sides are drawn so that half a window meets the other half).
SURFACES = {
    "sheet": "metro_surfaces", "rows": [4, 4, 4, 4],
    "pieces": [("station_tile", 80, "xy"), ("concourse_tile", 80, "xy"), ("halt_tile", 80, "xy"), ("platform_slab", 64, "xy"),
               ("tunnel_ring", 80, "xy"), ("ballast", 64, "xy"), ("black_water", 96, "xy"), ("pump_wall", 96, "xy"),
               ("nave_wall", 96, "xy"), ("nave_floor", 64, "xy"), ("mirror", 64, "xy"), ("car_floor", 112, "xy"),
               ("car_front", 58, ""), ("car_side", 58, ""), ("car_window", 80, "x"), ("car_inside", 80, "")]}
PROPS = {
    "sheet": "metro_props", "rows": [6, 6, 2, 6],
    "pieces": [("rack_violet", 72), ("rack_cold", 72), ("cables", 64), ("candles", 18), ("fork_banner", 84), ("reed_shelf", 56),
               ("ticket_machine", 42), ("turnstile", 24), ("station_clock", 48), ("line_map", 38), ("string_map", 44), ("bed_roll", 26),
               ("washing", 36), ("painted_sky", 64),
               ("sign_line3", 26), ("sign_line4", 26), ("sign_way_out", 26), ("sign_meridian_halt", 26), ("sign_soup", 26), ("sign_pumps", 26)]}
# This rack's cables run off the edge of the sheet, so it's cut off on the left
# to be as wide as its twin.
CUT_LEFT = {"rack_violet": "rack_cold"}
COLOURS = 128


def period(img, axis, least):
    """Where to cut so that a surface meets itself: the start and length whose
    two ends look most alike. Returns (start, length, overlap)."""
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    if axis == 1:
        a = a.transpose(1, 0, 2)
    n = a.shape[0]
    k = max(6, n // 40)
    best = None
    for length in range(int(n * least), n - k):
        for start in range(0, n - k - length + 1, 2):
            d = float(np.abs(a[start:start + k] - a[start + length:start + length + k]).mean())
            d *= 1.0 + 0.25 * (n - length) / n  # when it's close, keep more of the picture
            if best is None or d < best[0]:
                best = (d, start, length)
    return best[1], best[2], k


def join(img, axis, least):
    """Cut one repeat out, and fade its end into its start."""
    start, length, k = period(img, axis, least)
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    if axis == 1:
        a = a.transpose(1, 0, 2)
    out = a[start:start + length].copy()
    t = np.linspace(0.0, 1.0, k)[:, None, None]
    out[:k] = a[start + length:start + length + k] * (1 - t) + out[:k] * t
    if axis == 1:
        out = out.transpose(1, 0, 2)
    return Image.fromarray(out.astype(np.uint8)).convert("RGBA")


def without_specks(img, least):
    """Drop the loose specks of dirt around a cut-out."""
    a = np.asarray(img).copy()
    labels, n = ndi.label(a[..., 3] > 60, structure=np.ones((3, 3)))
    sizes = ndi.sum(np.ones(labels.shape), labels, range(1, n + 1))
    a[~np.isin(labels, 1 + np.flatnonzero(sizes >= least)), 3] = 0
    return Image.fromarray(a)


def finish(img, size):
    """Shrink, then a small palette with hard edges, like the other sets."""
    small = shrink(img, size)
    flat = small.convert("RGB").quantize(COLOURS, kmeans=3, dither=Image.Dither.NONE).convert("RGB")
    flat.putalpha(small.getchannel("A"))
    return flat


def load(spec):
    img = Image.open(os.path.join(SRC, spec["sheet"] + ".png")).convert("RGBA")
    print(spec["sheet"])
    return img, find_pieces(np.asarray(img)[..., 3], spec["rows"])


def slice_surfaces(out):
    img, boxes = load(SURFACES)
    for (name, tall, repeat), (x0, y0, x1, y1) in zip(SURFACES["pieces"], boxes):
        m = 7  # the sheet's tiles have ragged edges
        part = img.crop((x0 + m, y0 + m, x1 - m, y1 - m))
        flat = Image.new("RGBA", part.size, (20, 20, 26, 255))
        flat.alpha_composite(part)
        if "x" in repeat:
            flat = join(flat, 1, 0.8)
        if "y" in repeat:
            flat = join(flat, 0, 0.8)
        out[name] = finish(flat, (round(flat.width * tall / flat.height), tall))


def slice_props(out):
    img, boxes = load(PROPS)
    at = {name: box for (name, _), box in zip(PROPS["pieces"], boxes)}
    for name, tall in PROPS["pieces"]:
        x0, y0, x1, y1 = at[name]
        if name in CUT_LEFT:
            twin = at[CUT_LEFT[name]]
            x0 = x1 - (twin[2] - twin[0])
        part = without_specks(img.crop((x0, y0, x1, y1)), 60)
        part = part.crop(part.getchannel("A").point(lambda v: 255 if v > 100 else 0).getbbox())
        out[name] = finish(part, (max(1, round(part.width * tall / part.height)), tall))


def main():
    args = sys.argv[1:]
    folder = args[args.index("--out") + 1] if "--out" in args else OUT
    os.makedirs(folder, exist_ok=True)
    out = {}
    slice_surfaces(out)
    slice_props(out)
    listing = os.path.join(folder, "pieces.json")
    pieces = {}
    if os.path.exists(listing):
        with open(listing) as f:
            pieces = json.load(f)
    for name, img in out.items():
        img.save(os.path.join(folder, name + ".png"))
        pieces[name] = {"size": [img.width * 2, img.height * 2]}  # stored at twice the size, like every set
        print(f"  {name:20} {img.width} x {img.height}")
    with open(listing, "w") as f:
        json.dump(pieces, f, indent=1, sort_keys=True)
        f.write("\n")


if __name__ == "__main__":
    main()
