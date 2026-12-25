#!/usr/bin/env python3
"""Fit Robb's three painted skies round their wards.

    python3 tools/slice_skies.py      (needs Pillow and numpy)

A sky is wrapped all the way round the 3D set, but the camera never turns and
sees only about a fifth of it: 34 degrees to each side of straight ahead and 20
up from the horizon. Stretched round once, a painting would show little more than
its horizon, in huge pixels. So each goes round twice, which also keeps its
proportions, and LOOK_AT picks the part that is straight ahead.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SHEETS = ROOT / "art_source/tilesets/skies"
WIDTH = 3072  # of the finished sky, which is half as tall
# painting: (where it goes, how far across the painting the camera looks: 0 left edge, 1 right edge)
LOOK_AT = {"dock19_sky": ("dock19", 0.2), "ward7_sky": ("ward7", 0.2), "cinder_sky": ("cinder_ward", 0.35)}


def main():
    for name, (folder, look) in LOOK_AT.items():
        art = Image.open(SHEETS / f"{name}.png").convert("RGB")
        w = WIDTH // 2
        h = round(w * art.height / art.width / 2) * 2
        a = np.asarray(art.resize((w, h), Image.Resampling.BOX))
        a = np.roll(a, -round(look * w), 1)  # straight ahead is the middle, where the two meet
        a = np.concatenate([a, a], 1)
        more = (w - h) // 2  # the horizon stays in the middle: more sky above, more dark below
        a = np.concatenate([np.pad(a, ((more, 0), (0, 0), (0, 0)), "reflect"), np.repeat(a[-1:], more, 0)])
        sky = Image.fromarray(a).quantize(96, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")
        sky.save(ROOT / "assets/textures" / folder / f"{name}.png")
        print(f"{name}: {sky.width} x {sky.height}")


if __name__ == "__main__":
    main()
