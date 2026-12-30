"""Turns the painted prop reference sheets into the textures their 3D models wear.

    python3 tools/make_ref_textures.py        # needs Pillow and numpy

art_source/prop_refs/<ward>_<name>_ref.png  ->  assets/textures/<folder>/ref_<ward>_<name>.png
The magenta goes, and so does the pink glow the painter puts round lamps. The sheet is
kept in one piece at a quarter of its size, so a spot on the painting divided by four is
the same spot on the texture. tools/blender/ref_props.py says which part goes where.
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SHRINK = 4
SHEETS = {
    "cinder_market_and_street": "cinder_ward",
    "cinder_walls_and_roofs": "cinder_ward",
    "ward7_rooftops": "ward7",
    "ward7_freight_and_cold_store": "ward7",
}


def clean(path):
    a = np.asarray(Image.open(path).convert("RGB")).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    seen = (np.minimum(r, b) - g < 70).astype(float)
    h, w = seen.shape[0] // SHRINK, seen.shape[1] // SHRINK

    def small(x):
        return x[:h * SHRINK, :w * SHRINK].reshape(h, SHRINK, w, SHRINK).sum((1, 3))

    n = small(seen)
    rgb = np.stack([small(a[..., i] * seen) / np.maximum(n, 1) for i in range(3)], -1)
    solid = n >= SHRINK * SHRINK / 2
    # Let the colours run a little into the clear part, so a model's edge never shows magenta.
    known = n > 0
    for _ in range(6):
        total, count = np.zeros_like(rgb), np.zeros(known.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            k = np.roll(known, (dy, dx), (0, 1))
            total += np.roll(rgb, (dy, dx), (0, 1)) * k[..., None]
            count += k
        grow = ~known & (count > 0)
        rgb[grow] = total[grow] / count[grow][:, None]
        known = known | grow
    return np.dstack([rgb, solid * 255.0]).round().astype(np.uint8)


for sheet, folder in SHEETS.items():
    src = os.path.join(ROOT, "art_source", "prop_refs", sheet + "_ref.png")
    out = os.path.join(ROOT, "assets", "textures", folder, "ref_" + sheet + ".png")
    Image.fromarray(clean(src), "RGBA").save(out, optimize=True)
    print(os.path.relpath(out, ROOT))
