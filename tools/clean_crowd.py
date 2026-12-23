#!/usr/bin/env python3
"""Tidy Robb's three passer-by sheets for the City Centre crowd.

Reads art_source/npcs/centre_crowd/originals/crowd_1.png to crowd_3.png (four
people each, 10 frames a row) and writes the sheets the packer uses, 8 frames a
row: two standing, looking up, on the phone, and a walk of four. Then pack:

    python3 tools/clean_crowd.py      (needs Pillow, numpy and scipy)
    python3 tools/pack_hero_sheets.py art_source/npcs/centre_crowd_*/manifest.json

What changes on the way:
  - soft glows and loose specks go
  - each walk uses the four frames that make one even step cycle (WALKS)
  - the lilac-haired person's face and hair lose the blue tint when looking up
  - the older man keeps his cane, and the man in green his shopping, on the phone
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

FOLDER = Path(__file__).resolve().parent.parent / "art_source/npcs/centre_crowd"
SMALLEST = 600  # loose bits under this many pixels are specks
CELL_W, ROW_H = 272, 382
# Which drawn frames make the walk, counted from 1 along the row: a stride, legs
# passing, the other stride, legs passing.
WALKS = {1: [(5, 6, 10, 9)] * 4,
         2: [(5, 6, 10, 9), (5, 6, 9, 7), (10, 8, 9, 8), (10, 8, 9, 8)],
         3: [(5, 6, 10, 9)] * 4}

CANE = (22, 164)  # where the cane goes on the phone frame, x and y from its top left
BAG_FROM = 208  # how far down the standing figure his bag starts
BAG_TO = (10, 150)  # and where it goes on the phone frame


def frames(a):
    """The sheet as [row][frame] pictures, each cut to its own figure."""
    a[a[..., 3] < 128] = 0
    a[a[..., 3] > 0, 3] = 255
    labels, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    sizes = ndimage.sum_labels(np.ones(labels.shape), labels, range(n + 1))
    found = []
    for i, s in enumerate(ndimage.find_objects(labels), 1):
        if sizes[i] < SMALLEST:
            continue
        cut = a[s].copy()
        cut[labels[s] != i] = 0
        found.append((s[0].start, s[1].start, cut))
    assert len(found) == 40, f"expected 40 figures, found {len(found)}"
    found.sort(key=lambda f: f[0] + f[2].shape[0])
    return [[f[2] for f in sorted(found[r * 10:r * 10 + 10], key=lambda f: f[1])] for r in range(4)]


def light(px):
    return px[..., :3].astype(float) @ (0.3, 0.59, 0.11)


def match(target, mask, source, source_mask):
    """Give the masked pixels the colours of the source, darkest to darkest."""
    want = source[source_mask][:, :3]
    want = want[np.argsort(light(want), kind="stable")]
    order = np.argsort(np.argsort(light(target[mask]), kind="stable"), kind="stable")
    target[mask, :3] = want[(order * (len(want) - 1) / max(len(order) - 1, 1)).astype(int)]


def untint(look, idle):
    """Lilac hair, warm skin and a violet collar again, without the screen's blue."""
    def parts(f, tinted):
        r, g, b = (f[..., i].astype(int) for i in range(3))
        rows = np.arange(f.shape[0])[:, None]
        solid = (f[..., 3] > 0) & (light(f) > 45)
        skin = solid & (rows < 92) & ((g > b - 14) & (light(f) > 120) if tinted else (r > b + 25) & (g > b))
        hair = solid & ~skin & (rows < 66)
        collar = solid & ~skin & (rows >= 66) & (rows < 92) & (b > g + 25)
        return skin, hair, collar

    for mask, source in zip(parts(look, True), parts(idle, False)):
        match(look, mask, idle, source)


def paste(onto, piece, x, y):
    """Lay a piece over a frame, making room below or to the left if it needs it."""
    left, low = max(0, -x), max(0, y + piece.shape[0] - onto.shape[0])
    out = np.pad(onto, ((0, low), (left, max(0, x + piece.shape[1] - onto.shape[1])), (0, 0)))
    spot = out[y:y + piece.shape[0], x + left:x + left + piece.shape[1]]
    spot[piece[..., 3] > 0] = piece[piece[..., 3] > 0]
    return out


def main():
    for k in (1, 2, 3):
        rows = frames(np.array(Image.open(FOLDER / f"originals/crowd_{k}.png").convert("RGBA")))
        if k == 2:
            untint(rows[0][2], rows[0][0])
            standing = rows[1][1]
            cane = standing[160:, -36:].copy()  # his hand and the cane in it
            rows[1][3] = paste(rows[1][3], cane, *CANE)
        if k == 3:
            bag = rows[0][0][BAG_FROM:BAG_FROM + 92, :62].copy()
            pale = ndimage.binary_closing(light(bag) > 95, iterations=3) & (bag[..., 3] > 0)
            labels, n = ndimage.label(pale)
            pale = labels == 1 + np.argmax(ndimage.sum_labels(pale, labels, range(1, n + 1)))
            bag[~ndimage.binary_dilation(pale, iterations=3)] = 0
            rows[0][3] = paste(rows[0][3], bag, *BAG_TO)
        sheet = np.zeros((ROW_H * 4, CELL_W * 8, 4), np.uint8)
        for r, row in enumerate(rows):
            for c, f in enumerate(row[:4] + [row[i - 1] for i in WALKS[k][r]]):
                h, w = f.shape[:2]
                y, x = ROW_H * (r + 1) - 10 - h, CELL_W * c + (CELL_W - w) // 2
                sheet[y:y + h, x:x + w] = f
        Image.fromarray(sheet).save(FOLDER / f"crowd_{k}.png")


if __name__ == "__main__":
    main()
