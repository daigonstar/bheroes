#!/usr/bin/env python3
"""Give younger Chiyo her sleeve cord in every frame.

In Robb's sheet the cream cord over her shoulders is missing from the first
standing frame and the whole walk row, so it would blink on and off. This
copies it from the second standing frame. Then pack:

    python3 tools/clean_young_chiyo.py      (needs Pillow, numpy and scipy)
    python3 tools/pack_hero_sheets.py art_source/npcs/centre_chiyo_young/manifest.json
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

FOLDER = Path(__file__).resolve().parent.parent / "art_source/npcs/centre_chiyo_young"
SMALLEST = 600  # loose bits under this many pixels are specks
HEAD = (0, 0, 150, 125)  # x, y, width, height from a frame's top left: used to line frames up
SHOULDERS = (30, 125, 115, 65)  # where the cord is, from the same corner


def main():
    a = np.array(Image.open(FOLDER / "originals/centre_chiyo_young.png").convert("RGBA"))
    a[a[..., 3] < 128] = 0
    labels, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    sizes = ndimage.sum_labels(np.ones(labels.shape), labels, range(n + 1))
    a[sizes[labels] < SMALLEST] = 0
    labels, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    boxes = sorted(((s[0].start, s[1].start) for s in ndimage.find_objects(labels)), key=lambda b: (b[0] // 400, b[1]))
    assert len(boxes) == 20, f"expected 20 figures, found {len(boxes)}"

    good_y, good_x = boxes[1]
    hx, hy, hw, hh = HEAD
    head = a[good_y + hy:good_y + hy + hh, good_x + hx:good_x + hx + hw].astype(int)
    sx, sy, sw, sh = SHOULDERS
    patch = a[good_y + sy:good_y + sy + sh, good_x + sx:good_x + sx + sw].copy()
    r, g, b = (patch[..., i].astype(int) for i in range(3))
    cord = (r > 110) & (r - b > 15) & (g > b)  # cream, not purple and not the white collar
    labels, n = ndimage.label(cord, np.ones((3, 3)))
    sizes = ndimage.sum_labels(cord, labels, range(n + 1))
    cord &= sizes[labels] > 60

    for i in [0, *range(12, 20)]:
        y, x = boxes[i]
        # Slide the good head over this one until they match.
        shifts = [(np.abs(a[y + hy + dy:y + hy + dy + hh, x + hx + dx:x + hx + dx + hw].astype(int) - head).mean(), dy, dx)
                  for dy in range(-6, 7) for dx in range(-24, 25) if y + dy >= 0 and x + dx >= 0]
        _, dy, dx = min(shifts)
        spot = a[y + sy + dy:y + sy + dy + sh, x + sx + dx:x + sx + dx + sw]
        put = cord & (spot[..., 3] > 0)
        spot[put] = patch[put]
    Image.fromarray(a).save(FOLDER / "centre_chiyo_young.png")


if __name__ == "__main__":
    main()
