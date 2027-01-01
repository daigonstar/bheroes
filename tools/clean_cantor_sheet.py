#!/usr/bin/env python3
"""Tidy Robb's Arch-Cantor sheet, and draw stand-in poses for any sheet still to come.

Reads art_source/enemies/arch_cantor/originals/arch_cantor_01.png and writes the
sheets the packer uses beside its manifest. Then pack them:

    python3 tools/clean_cantor_sheet.py      (needs Pillow, numpy and scipy)
    python3 tools/pack_hero_sheets.py art_source/enemies/arch_cantor/manifest.json

On sheet 1:
  - the loose specks and the soft pink fringe go
  - in walk frames 4, 5 and 6 the staff floated beside an open hand: they get the
    closed hand and staff from frame 7
  - toll_1 starts on frame 2, the fork swung back over the shoulder. Frame 1, with
    the free hand open beside the mask, is the wind-up for the shards instead

It also cuts the face shown beside the Cantor's lines (assets/ui/portraits_talk).

Sheet 2 is painted (tools/build_cantor_sheet_2.py puts it together). Sheet 3 is made
of poses from sheet 1, in the rows and frame counts the prompts ask for. When the
real one is painted, put it in originals/ under
the same name: this script then tidies that instead of making a stand-in. Set its
"ref_ratio" in the manifest again at the same time.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

FOLDER = Path(__file__).resolve().parent.parent / "art_source/enemies/arch_cantor"
PORTRAIT = FOLDER.parents[2] / "assets/ui/portraits_talk/cantor.png"
SMALLEST = 600  # loose bits under this many pixels are specks
SOLID = 170  # fainter than this is glow, not drawing
SLEEVE = (54, 38, 84, 255)  # the dark inside of the sleeve

# Walk frame 7: the staff, the ring and the hand that holds them.
STAFF = [(2262, 400), (2262, 500), (2272, 560), (2284, 576), (2273, 584), (2273, 612), (2283, 613),
         (2264, 678), (2256, 690), (2256, 715), (2400, 715), (2400, 400)]
# Walk frame 4: the staff beside the open hand.
LOOSE_STAFF = [(1269, 560), (1269, 610), (1247, 678), (1240, 715), (1360, 715), (1360, 400), (1252, 400), (1252, 560)]
# Walk frames 4 to 6: everything past the cuff (cleared), the open hand inside
# the sleeve (painted out), and how far frame 7's staff moves to meet the cuff.
WALK_FIXES = [
    ([(1249, 588), (1229, 636), (1240, 715), (1360, 715), (1360, 400), (1252, 400), (1252, 560)], (1234, 588, 1256, 632), (-1037, 4)),
    ([(1594, 582), (1574, 634), (1583, 672), (1586, 712), (1700, 712), (1700, 400), (1604, 400), (1604, 560)], (1580, 580, 1600, 630), (-692, -2)),
    ([(1926, 594), (1906, 640), (1915, 715), (2040, 715), (2040, 400), (1932, 400), (1932, 560)], (1911, 594, 1932, 636), (-353, 8)),
]


def tidy(img):
    a = np.asarray(img).copy()
    marks, n = ndimage.label(a[..., 3] > SOLID, structure=np.ones((3, 3)))
    sizes = ndimage.sum(marks > 0, marks, range(1, n + 1))
    keep = np.isin(marks, np.flatnonzero(sizes >= SMALLEST) + 1)
    a[~keep] = 0
    a[keep, 3] = 255
    return Image.fromarray(a)


def trimmed(img):
    return img.crop(img.getbbox())


def cut_out(img, points):
    """The part of the picture inside a polygon, on an empty sheet."""
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    return Image.composite(img, Image.new("RGBA", img.size), mask)


def rub_out(img, points):
    ImageDraw.Draw(img).polygon(points, fill=(0, 0, 0, 0))


def fix_walk(img):
    """Put the staff in the hand in frames 4 to 6. Returns a staff on its own and a figure without one."""
    # Frame 4 as it was drawn: a staff nobody is holding, and an open hand.
    loose = trimmed(tidy(cut_out(img, LOOSE_STAFF)))
    bare = img.copy()
    rub_out(bare, LOOSE_STAFF)
    empty_handed = trimmed(tidy(bare.crop((1022, 400, 1360, 760))))

    held = cut_out(img, STAFF)
    x0, y0, _, _ = held.getbbox()
    held = trimmed(held)
    for past_cuff, hand, move in WALK_FIXES:
        rub_out(img, past_cuff)
        box = img.crop(hand)
        a = np.asarray(box).astype(np.int32).copy()
        purple = (a[..., 3] > 0) & (a[..., 2] - a[..., 1] > 40) & (a[..., 0] - a[..., 1] > 15)
        a[purple] = SLEEVE
        img.paste(Image.fromarray(a.astype(np.uint8)), hand[:2])
        img.alpha_composite(held, (x0 + move[0], y0 + move[1]))
    return loose, empty_handed


def frames_of(img):
    """Every sprite on sheet 1, as rows of cut-out pictures."""
    marks, _ = ndimage.label(np.asarray(img)[..., 3] > 0, structure=np.ones((3, 3)))
    rows = [[], [], [], []]
    for i, (ys, xs) in enumerate(ndimage.find_objects(marks), 1):
        a = np.asarray(img)[ys, xs].copy()
        a[marks[ys, xs] != i] = 0
        rows[min(3, int((ys.start + ys.stop) / 2 / (img.height / 4)))].append((xs.start, Image.fromarray(a)))
    rows = [[pic for _, pic in sorted(row, key=lambda f: f[0])] for row in rows]
    if [len(r) for r in rows] != [8, 8, 7, 7]:
        raise SystemExit(f"expected 8, 8, 7 and 7 sprites, found {[len(r) for r in rows]}")
    return rows


def lean(pic, degrees):
    """Tip a pose forwards (to the right), or back with a minus."""
    return trimmed(pic.rotate(-degrees, Image.Resampling.NEAREST, expand=True))


def sunk(pic, part):
    """Only the top part of a pose: the rest is under the water."""
    return pic.crop((0, 0, pic.width, round(pic.height * part)))


def kneeling(pic, drop):
    """The same figure with some of the skirt folded away, so it is lower."""
    fold = round(pic.height * 0.66)
    out = Image.new("RGBA", (pic.width, pic.height - drop))
    out.paste(pic.crop((0, 0, pic.width, fold)), (0, 0))
    out.paste(pic.crop((0, fold + drop, pic.width, pic.height)), (0, fold))
    return out


def with_staff(pic, staff, degrees, right):
    """The fallen staff in front of the figure, `right` pixels from its middle."""
    staff = lean(staff, degrees)
    left = pic.width // 2 + right
    out = Image.new("RGBA", (max(pic.width, left + staff.width), max(pic.height, staff.height)))
    out.alpha_composite(pic, (0, out.height - pic.height))
    out.alpha_composite(staff, (left, out.height - staff.height))
    return out


def lay_out(rows, path):
    gap = 60
    wide = max(sum(p.width + gap for p in row) for row in rows) + gap
    tall = sum(max(p.height for p in row) + gap for row in rows) + gap
    sheet = Image.new("RGBA", (wide, tall))
    y = gap
    for row in rows:
        x, high = gap, max(p.height for p in row)
        for pic in row:
            sheet.paste(pic, (x, y + high - pic.height))
            x += pic.width + gap
        y += high + gap
    sheet.save(path)


def stand_ins(sheet_1, reach, staff, empty_handed):
    (idle, _walk, toll_1, toll_2) = frames_of(sheet_1)
    stand, back, low, level = idle[0], toll_1[1], toll_1[2], toll_1[3]
    bent, over, high = toll_2[1], toll_2[2], toll_2[3]
    second = [
        [lean(low, -8), lean(low, -5), level, lean(level, 2), level, low, stand],  # procession
        [reach, reach, lean(reach, -2), level, level, stand],  # shards
        [stand, stand, sunk(stand, 0.85), sunk(stand, 0.7), sunk(stand, 0.55), sunk(stand, 0.42)],  # sink
        [sunk(high, 0.42), sunk(high, 0.5), high, high, over, bent, stand],  # rise
        [lean(reach, d) for d in (0, 1, 2, 1, 0, -1, -2, -1)],  # refrain
    ]
    down = [kneeling(empty_handed, d) for d in (0, 30, 60, 78, 78)]
    third = [
        [lean(stand, -12), lean(stand, -6)],  # hurt
        [lean(bent, d) for d in (6, 9, 12, 10, 7, 4)],  # stagger
        [lean(bent, 8), with_staff(down[0], staff, 35, 60), with_staff(down[1], staff, 65, 60),
         with_staff(down[2], staff, 80, 60), with_staff(down[3], staff, 80, 60), with_staff(lean(down[4], 7), staff, 80, 60)],  # ko
    ]
    return {"arch_cantor_02.png": second, "arch_cantor_03_reactions.png": third}


def main():
    sheet = tidy(Image.open(FOLDER / "originals/arch_cantor_01.png").convert("RGBA"))
    staff, empty_handed = fix_walk(sheet)
    sheet = tidy(sheet)
    # toll_1: frame 2 in place of frame 1, which the shards use.
    first, second = (20, 765, 385, 1145), (386, 765, 751, 1145)
    reach = trimmed(tidy(sheet.crop(first)))
    sheet.paste(sheet.crop(second), first[:2])
    sheet.save(FOLDER / "arch_cantor_01.png")
    # The face beside the Cantor's lines, without the fork.
    PORTRAIT.parent.mkdir(parents=True, exist_ok=True)
    sheet.crop((90, 22, 216, 148)).save(PORTRAIT)
    for name, rows in stand_ins(sheet, reach, staff, empty_handed).items():
        painted = FOLDER / "originals" / name
        if painted.exists():
            tidy(Image.open(painted).convert("RGBA")).save(FOLDER / name)
        else:
            lay_out(rows, FOLDER / name)


if __name__ == "__main__":
    main()
