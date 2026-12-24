#!/usr/bin/env python3
"""Cuts a painted alphabet sheet into a game font.

    python3 tools/slice_font.py                 # art_source/ui/ui_font.png
    python3 tools/slice_font.py my_sheet.png    # another file
    python3 tools/slice_font.py --cap 14        # capital letters 14 game px tall

Reads one picture of letters (see docs/ui_art_prompts.md, "Painted font"), on a
transparent or flat-colour background, and writes assets/fonts/painted.png and
assets/fonts/painted.fnt (a BMFont file, which Godot imports as a normal font).

The sheet holds LINES below, left to right, in this order. Each glyph is found
as a separate blob, so letters must not touch (the dot of an i and the two
strokes of a " count as part of their glyph: they are joined by closeness).

Use the font in a scene or script like any other:
    var f := load("res://assets/fonts/painted.fnt")
    draw_string(f, pos, "ARCHON ESCORT", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
Bitmap fonts do not resize: the size you cut here (--cap) is the size to draw at.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from slice_ui import load_sheet, scale_piece  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LINES = [
    "ABCDEFGHIJKLM",
    "NOPQRSTUVWXYZ",
    "abcdefghijklm",
    "nopqrstuvwxyz",
    "0123456789",
    ".,!?:;'\"-+",
    "/%()&#><=*",
]
DESCENDERS = set("gjpqy,;()Q@")
FLAT_CAPS = "EFHILTZ"  # flat top and bottom: used to measure the capital height


def bands(alpha):
    """Rows of the sheet that hold a line of letters (empty rows split them)."""
    rows = (alpha > 40).any(axis=1)
    out, start = [], None
    for y, on in enumerate(rows):
        if on and start is None:
            start = y
        elif not on and start is not None:
            out.append((start, y))
            start = None
    if start is not None:
        out.append((start, len(rows)))
    return out


def glyph_boxes(alpha, band, count):
    """The boxes of one line's glyphs, left to right: blobs joined by the
    smallest gaps until `count` are left (so i-dots, : ; ! % = " hold together)."""
    y0, y1 = band
    mask = alpha[y0:y1] > 40
    labels, n = ndi.label(mask)
    boxes = []
    for sl in ndi.find_objects(labels):
        boxes.append([sl[1].start, sl[0].start + y0, sl[1].stop, sl[0].stop + y0])
    boxes.sort(key=lambda b: b[0])
    while len(boxes) > count:
        gaps = [boxes[i + 1][0] - boxes[i][2] for i in range(len(boxes) - 1)]
        i = int(np.argmin(gaps))
        a, b = boxes[i], boxes.pop(i + 1)
        boxes[i] = [min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3])]
    return boxes


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    cap_px = 14.0
    if "--cap" in sys.argv:
        cap_px = float(sys.argv[sys.argv.index("--cap") + 1])
        args = [a for a in args if a != str(sys.argv[sys.argv.index("--cap") + 1])]
    path = args[0] if args else os.path.join(ROOT, "art_source", "ui", "ui_font.png")
    img = load_sheet(path)
    alpha = np.array(img)[..., 3]
    found = bands(alpha)
    if len(found) != len(LINES):
        sys.exit("Expected %d lines of letters but found %d. Is something touching, or is there a stray mark?" % (len(LINES), len(found)))
    glyphs = {}
    for band, line in zip(found, LINES):
        boxes = glyph_boxes(alpha, band, len(line))
        if len(boxes) != len(line):
            sys.exit("Line %r: found only %d glyphs, wanted %d." % (line, len(boxes), len(line)))
        flat = [b for b, ch in zip(boxes, line) if ch not in DESCENDERS]
        base = int(np.median([b[3] for b in flat]))
        for box, ch in zip(boxes, line):
            glyphs[ch] = (box, base)
    cap_src = float(np.median([glyphs[c][0][3] - glyphs[c][0][1] for c in FLAT_CAPS]))
    scale = cap_px / cap_src
    print("capital height %d px in the sheet -> %.0f game px (scale %.3f)" % (cap_src, cap_px, scale))
    # cut and shrink every glyph, then pack them into one strip of shelves
    pieces = {}
    for ch, (box, base) in glyphs.items():
        crop = img.crop(tuple(box))
        small = scale_piece(crop, scale)
        top = round((box[1] - base) * scale)  # distance from the baseline (negative = above)
        pieces[ch] = (small, top)
    width = 256
    x = y = shelf = 0
    place = {}
    for ch, (small, _) in pieces.items():
        if x + small.width + 1 > width:
            x, y, shelf = 0, y + shelf + 1, 0
        place[ch] = (x, y)
        x += small.width + 1
        shelf = max(shelf, small.height)
    height = 1
    while height < y + shelf + 1:
        height *= 2
    atlas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    for ch, (small, _) in pieces.items():
        atlas.paste(small, place[ch])
    out_dir = os.path.join(ROOT, "assets", "fonts")
    atlas.save(os.path.join(out_dir, "painted.png"))
    asc = round(cap_px * 1.3)
    desc = round(cap_px * 0.35)
    gap = max(1, round(cap_px / 10))
    lines = [
        'info face="BeaconPainted" size=%d bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0' % (asc + desc),
        "common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0" % (asc + desc, asc, width, height),
        'page id=0 file="painted.png"',
        "chars count=%d" % (len(pieces) + 1),
        "char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance=%d page=0 chnl=15" % round(cap_px * 0.5),
    ]
    for ch, (small, top) in pieces.items():
        px, py = place[ch]
        lines.append("char id=%d x=%d y=%d width=%d height=%d xoffset=0 yoffset=%d xadvance=%d page=0 chnl=15"
                     % (ord(ch), px, py, small.width, small.height, asc + top, small.width + gap))
    with open(os.path.join(out_dir, "painted.fnt"), "w") as f:
        f.write("\n".join(lines) + "\n")
    print("wrote assets/fonts/painted.png and painted.fnt (%d glyphs, draw at size %d)" % (len(pieces), asc + desc))


if __name__ == "__main__":
    main()
