#!/usr/bin/env python3
"""Tidy Robb's four Director Shirane sheets so the frames match each other.

Reads art_source/enemies/clinic_director/originals/, writes the sheets the
packer uses beside its manifest. Then pack them:

    python3 tools/clean_director_sheets.py      (needs Pillow, numpy and scipy)
    python3 tools/pack_hero_sheets.py art_source/enemies/clinic_director/manifest.json

On every sheet the loose specks and soft glow go, and the shields are filled in. On sheet 2:
  - the silver shirt becomes the dark one from the other sheets
  - the baton is put back in her right hand in the shield rush and the shots
  - the needles go (they were drawn backwards, and the game fires its own)
  - the last two shot frames are made from frames 4 and 1, so the launcher
    stays on the same arm all the way through

Points are in a view of the sheet 2000 pixels wide; the sheets are 2720.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

FOLDER = Path(__file__).resolve().parent.parent / "art_source/enemies/clinic_director"
VIEW = 1.36
SMALLEST = 600  # loose bits under this many pixels are specks

# One point on the shirt in each frame of sheet 2.
SHIRTS = [(151, 152), (430, 118), (702, 122), (1008, 125), (1292, 120), (1578, 115), (1860, 110),
          (143, 440), (460, 430), (745, 410), (1033, 405), (1288, 405), (1580, 390),
          (137, 705), (393, 690), (610, 705), (868, 725), (1130, 740), (1380, 720), (1634, 690), (1882, 670),
          (122, 950), (367, 950), (617, 950), (867, 950), (1117, 950), (1372, 950)]
SHIRT = np.array((44, 48, 60))
# Where her empty right hand is, and which way the baton should point from it.
BATONS = [((392, 419), (-0.94, 0.34)), ((678, 427), (-0.94, 0.34)), ((984, 428), (-0.94, 0.34)), ((1221, 449), (-0.7, 0.71)), ((1541, 457), (0.84, 0.54)),
          ((76, 1004), (0.84, 0.54)), ((321, 1004), (0.84, 0.54)), ((571, 1004), (0.84, 0.54)), ((821, 1004), (0.84, 0.54))]


def grey_areas(a):
    """Each patch of plain grey cloth or metal, numbered; the dark outlines keep them apart."""
    light = a[..., :3].mean(axis=2)
    flat = a[..., :3].max(axis=2) - a[..., :3].min(axis=2) < 42
    grey = (a[..., 3] > 200) & (light > 78) & (light < 196) & flat
    return ndimage.label(ndimage.binary_erosion(grey))[0], grey


def darken_shirts(a):
    marks, grey = grey_areas(a)
    for x, y in SHIRTS:
        px, py = round(x * VIEW), round(y * VIEW)
        near = marks[py - 8:py + 9, px - 8:px + 9]
        near = near[near > 0]
        if not near.size:
            raise SystemExit(f"no shirt at {x}, {y}")
        shirt = ndimage.binary_dilation(marks == np.bincount(near).argmax(), iterations=2) & grey
        light = a[..., :3].mean(axis=2)[shirt]
        a[..., :3][shirt] = np.clip(SHIRT * (light / 145.0)[:, None], 0, 255)


def draw_baton(img, hand, way):
    """A baton like the painted one: dark grip, white rod, violet tip."""
    before = img.copy()
    d = ImageDraw.Draw(img)
    at = np.array(hand) * VIEW
    way = np.array(way) / np.hypot(*way)

    def rod(start, end, wide, colour):
        a, b = at + way * start * VIEW, at + way * end * VIEW
        d.line([*a, *b], fill=colour, width=round(wide * VIEW))

    rod(-28, 98, 10, (26, 28, 40, 255))
    rod(-26, 14, 6, (58, 60, 76, 255))
    rod(16, 82, 6, (226, 230, 240, 255))
    rod(82, 96, 6, (170, 96, 240, 255))
    # Her fingers stay in front of the grip.
    r = 9 * VIEW
    box = [round(v) for v in (at[0] - r, at[1] - r, at[0] + r, at[1] + r)]
    fist = before.crop(box)
    img.paste(fist, box[:2], fist.getchannel("A").point(lambda v: 255 if v > 128 else 0))


def fix_sheet_2(img):
    a = np.asarray(img).astype(np.int32).copy()
    for x0, x1 in ((457, 540), (707, 790), (957, 1040)):  # the needles
        a[round(890 * VIEW):round(965 * VIEW), round(x0 * VIEW):round(x1 * VIEW)] = 0
    # The last of the shield's glow, once she has lowered it.
    y0, y1, x0, x1 = (round(v * VIEW) for v in (365, 495, 1598, 1660))
    part = a[y0:y1, x0:x1]
    part[(part[..., 0] - part[..., 1] > 22) & (part[..., 2] - part[..., 1] > 22)] = 0
    darken_shirts(a)
    img = Image.fromarray(a.astype(np.uint8))
    for hand, way in BATONS:
        draw_baton(img, hand, way)
    # Shots 5 and 6: the arm still level, then coming down, as in frames 4 and 1.
    top, bottom = round(865 * VIEW), 1530
    for source, target in ((800, 1050), (50, 1305)):
        wide = round(200 * VIEW)
        img.paste(img.crop((round(source * VIEW), top, round(source * VIEW) + wide, bottom)), (round(target * VIEW), top))
    return img


def fill_shields(a):
    """The see-through shields are too faint to survive the packer: make them dark violet glass."""
    solid = ndimage.binary_closing(a[..., 3] > 128, iterations=4)
    inside = ndimage.binary_fill_holes(solid) & (a[..., 3] <= 128) & (a[..., 3] > 24)
    inside = ndimage.binary_opening(inside, iterations=3)
    glass = (a[..., 3] > 128) & (a[..., 3] < 236) & (a[..., 0] > a[..., 1] + 22) & (a[..., 2] > a[..., 1] + 22)
    inside |= glass
    t = a[inside, 3:4] / 255.0
    a[inside, :3] = a[inside, :3] * t + np.array((58, 44, 96)) * (1 - t)
    a[inside, 3] = 255


def tidy(img):
    a = np.asarray(img).copy()
    fill_shields(a)
    marks, n = ndimage.label(a[..., 3] > 128, structure=np.ones((3, 3)))
    sizes = ndimage.sum(marks > 0, marks, range(1, n + 1))
    keep = np.isin(marks, np.flatnonzero(sizes >= SMALLEST) + 1)
    a[~keep] = 0
    a[keep, 3] = 255
    return Image.fromarray(a)


def main():
    for path in sorted((FOLDER / "originals").glob("*.png")):
        img = Image.open(path).convert("RGBA")
        if path.stem.endswith("_02"):
            img = fix_sheet_2(img)
        tidy(img).save(FOLDER / path.name)
        print(path.name)


if __name__ == "__main__":
    main()
