#!/usr/bin/env python3
"""Get the Arch-Cantor's painted sheets 2 and 3 ready.

Sheet 2 comes from two paintings. The first had a good charge and mirror shards, but its other rows ran into
each other. The second has
the sinking, rising and singing. This cuts the best rows out, brings them to one
size and writes originals/arch_cantor_02.png. In sheet 3 the fallen fork lay lower than
the knees, which would lift the kneeling figure off the floor, so it is moved up.

    python3 tools/build_cantor_sheets.py      (needs Pillow, numpy and scipy)
    python3 tools/clean_cantor_sheet.py
    python3 tools/pack_hero_sheets.py art_source/enemies/arch_cantor/manifest.json

The sinking is one drawing, arms folded, lowered through the floor a little at a
time. The painting left the fork out of the first frame, so it comes from the second.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

FOLDER = Path(__file__).resolve().parent.parent / "art_source/enemies/arch_cantor/originals"
PITCH = 480  # every sprite gets this much width...
MIDDLE = 190  # ...with the body's middle this far in (the manifest's "pitch")
GAP = 130  # wide, so the packer keeps the rows apart
RESAMPLE = Image.Resampling.LANCZOS

# Per row: floor line, top of the row, size, and for each sprite its left edge, right edge and body middle.
CHARGE = (297, 0, 1.24, [(32, 349, 143), (396, 725, 518), (782, 1152, 892), (1213, 1586, 1304), (1659, 1998, 1742),
                         (2090, 2321, 2186), (2451, 2670, 2524)])
SHARDS = (604, 312, 1.24, [(69, 297, 164), (404, 638, 507), (730, 980, 834), (1072, 1339, 1162), (1400, 1671, 1505),
                           (1767, 1996, 1864)])
RISE = (1021, 470, 0.95, [(121, 320, 160), (487, 728, 573), (862, 1098, 970), (1238, 1497, 1353), (1621, 1894, 1739),
                          (2001, 2291, 2127), (2405, 2663, 2498)])
REFRAIN = (1516, 1150, 1.0, [(35, 309, 181), (374, 649, 518), (715, 990, 859), (1053, 1330, 1199), (1390, 1671, 1534),
                             (1730, 2010, 1879), (2071, 2345, 2217), (2411, 2685, 2556)])
FLOOR_3 = 1505  # anything on sheet 3 that reaches below this is the fallen fork
FORK_UP = 26
SINK_FLOOR = 361  # where the painting cuts the sinking figure off
SINK = (0, 62, 125, 185, 238, 280)  # how far down each frame is


def row_of(img, row):
    floor, top, size, sprites = row
    out = []
    for left, right, middle in sprites:
        pic = img.crop((left - 6, top, right + 6, floor + 1))
        pic = pic.resize((round(pic.width * size), round(pic.height * size)), RESAMPLE)
        out.append((pic, round((middle - left + 6) * size)))
    return out


def sinking(img):
    body = img.crop((50, 20, 390, 373))
    second = np.asarray(img.crop((391, 20, 700, SINK_FLOOR))).copy()
    marks, _ = ndimage.label(second[..., 3] > 20, structure=np.ones((3, 3)))
    fork = np.bincount(marks[:, 200:][marks[:, 200:] > 0]).argmax()
    second[marks != fork] = 0
    whole = Image.new("RGBA", body.size)
    whole.alpha_composite(body)
    whole.alpha_composite(Image.fromarray(second), (0, body.height - second.shape[0]))
    out = []
    for down in SINK:
        pic = whole.crop((0, 0, whole.width, whole.height - down))
        out.append((pic, 167 - 50))
    return out


def fallen_fork(img):
    """Sheet 3 with the fork (and the crown beside it) level with the knees."""
    a = np.asarray(img)
    marks, _ = ndimage.label(a[..., 3] > 40, structure=np.ones((3, 3)))
    out = a.copy()
    lifted = Image.new("RGBA", img.size)
    for i, (ys, _xs) in enumerate(ndimage.find_objects(marks), 1):
        if ys.stop > FLOOR_3:
            near = ndimage.binary_dilation(marks == i, iterations=3) & ((marks == i) | (marks == 0))
            piece = a.copy()
            piece[~near] = 0
            out[near] = 0
            lifted.paste(Image.fromarray(piece), (0, -FORK_UP), Image.fromarray(near))
    out = Image.fromarray(out)
    out.alpha_composite(lifted)
    return out


def main():
    fallen_fork(Image.open(FOLDER / "arch_cantor_03_painting.png").convert("RGBA")).save(
        FOLDER / "arch_cantor_03_reactions.png", optimize=True)
    first = Image.open(FOLDER / "arch_cantor_02_painting_1.png").convert("RGBA")
    second = Image.open(FOLDER / "arch_cantor_02_painting_2.png").convert("RGBA")
    rows = [row_of(first, CHARGE), row_of(first, SHARDS), sinking(second), row_of(second, RISE), row_of(second, REFRAIN)]
    tall = [max(pic.getbbox()[3] - pic.getbbox()[1] for pic, _ in row) for row in rows]
    sheet = Image.new("RGBA", (PITCH * 8, sum(tall) + GAP * 6))
    y = GAP
    for row, high in zip(rows, tall):
        for i, (pic, middle) in enumerate(row):
            top = pic.getbbox()[1]
            sheet.alpha_composite(pic.crop((0, top, pic.width, pic.height)),
                                  (i * PITCH + MIDDLE - middle, y + high - (pic.height - top)))
        # Sunk figures are small and the fork stands apart from them, so the packer is told
        # which pieces belong to one frame (the manifest's "gather").
        if row in rows[2:4]:
            print("gather:", [[i * PITCH, y - 20, (i + 1) * PITCH - 1, y + high + 20] for i in range(len(row))])
        y += high + GAP
    sheet.save(FOLDER / "arch_cantor_02.png", optimize=True)


if __name__ == "__main__":
    main()
