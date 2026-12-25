#!/usr/bin/env python3
"""Cut Robb's two painted Dock 19 sheets into the ward's textures.

    python3 tools/slice_dock19.py      (needs Pillow, numpy and scipy)

    art_source/tilesets/dock19/dock19_surfaces.png   walls, floors, hulls, containers, water
    art_source/tilesets/dock19/dock19_props.png      props and signs

The walls and floors keep the sizes the ward was built with, so a change to them
shows at once. The props are drawn four times as fine as a wall. After changing
the size of a prop, run the Blender builds that use it again: build_dock19.py and
the four build_dock19_*.py.

This replaces the pictures from make_dock19_textures.py. Only the flames
still come from there; the sky is cut by slice_skies.py.
"""
import json

import numpy as np
from PIL import Image

from slice_mission_sets import ROOT, find_pieces, shrink, tile, trim

SHEETS = ROOT / "art_source/tilesets/dock19"
OUT = ROOT / "assets/textures/dock19"
DENSITY = 4

# In reading order: name, width and height in wall pixels (20 to a metre), rim cut off, fade at the seam, gain
SURFACES = [
    ("quay_slab", 128, 128, 0.02, 2, 1.05), ("deck_plate", 64, 64, 0.02, 3, 1.1), ("shed_floor", 64, 64, 0.03, 3, 0.85), ("shed_wall", 80, 80, 0.0, 1, 0.82), ("loft_front", 96, 96, 0.0, 1, 1.0),
    ("quay_face", 96, 64, 0.0, 2, 0.95), ("hull_black", 96, 64, 0.0, 2, 1.7), ("hull_red", 96, 64, 0.0, 3, 0.9), ("hull_inside", 96, 64, 0.0, 1, 1.0),
    ("water", 128, 96, 0.0, 6, 0.9), ("container_orange", 64, 52, 0.0, 1, 0.95), ("container_blue", 64, 52, 0.0, 1, 1.1), ("container_green", 64, 52, 0.0, 1, 1.0),
    ("timber", 128, 48, 0.0, 3, 1.4), ("light_white", 128, 48, 0.0, 2, 0.85), ("light_red", 128, 48, 0.0, 2, 0.9)]
# Ribs and rails without the corner posts, which are 3D: left and right edge of the part to repeat
RIBS = (0.108, 0.673)
# In reading order: name and height in wall pixels
PROPS = [
    ("bollard", 20), ("tyre", 30), ("nets", 42), ("fish_rack", 40), ("boat", 44), ("lifebelt", 20),
    ("berth", 56), ("core_rack", 44), ("cargo", 42), ("flood_head", 20), ("porthole", 16),
    ("sign_dock19", 44), ("sign_meridian", 32), ("sign_cure", 46), ("sign_canteen", 44), ("sign_hold1", 34), ("sign_hold2", 34)]


def spread(a):
    """The painting has one patch of reflections. Lay it over itself a few times,
    shifted, or the harbour shows the same patch in rows."""
    h, w = a.shape[:2]
    out = a.astype(np.int16)
    for dy, dx, dim in ((0.52, 0.47, 0.55), (0.27, 0.76, 0.3)):
        out = np.maximum(out, (np.roll(a, (int(h * dy), int(w * dx)), (0, 1)) * dim).astype(np.int16))
    out[..., 1:3] = np.maximum(out[..., 1:3], (12, 22))  # black water is still a little blue
    return out.astype(np.uint8)


def main():
    sizes = json.loads((OUT / "pieces.json").read_text())
    for a, (name, w, h, crop, join, gain) in zip(find_pieces(SHEETS / "dock19_surfaces.png", [5, 4, 4, 3]), SURFACES):
        if name.startswith("container"):
            a = a[:, int(a.shape[1] * RIBS[0]):int(a.shape[1] * RIBS[1])]
        t = tile(a, (w, h), crop, join, gain)
        Image.fromarray(spread(t) if name == "water" else t).convert("RGB").save(OUT / f"{name}.png")
        sizes[name] = {"size": [w * 2, h * 2]}
    for a, (name, h) in zip(find_pieces(SHEETS / "dock19_props.png", [6, 5, 6]), PROPS):
        a = trim(a)
        w = round(h * a.shape[1] / a.shape[0])
        shrink(a, (w * DENSITY, h * DENSITY)).save(OUT / f"{name}.png")
        sizes[name] = {"size": [w * 2, h * 2], "density": DENSITY}
    (OUT / "pieces.json").write_text(json.dumps(sizes, indent=1) + "\n")
    print(f"{len(SURFACES)} walls and floors and {len(PROPS)} props in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
