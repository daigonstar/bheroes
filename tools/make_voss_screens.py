#!/usr/bin/env python3
"""Puts Voss on the city centre's screens, as on Voss's finished character sheet.

    python3 tools/make_voss_screens.py

Writes screen_voss.png (the wide screens) and tall_voss.png (the tall ones) in
assets/textures/centre/, and the face in the talk box. The faces are cut from references/characters/voss.png.

Painted versions win: save the picture from docs/voss_screens_prompt.md as
art_source/tilesets/centre/voss_screens.png and run this again. The words are
always added here, so the spelling stays right. Needs pillow, numpy and scipy.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/textures/centre"
CHARACTER = ROOT / "references/characters/voss.png"
PAINTED = ROOT / "art_source/tilesets/centre/voss_screens.png"
FONT = str(ROOT / "assets/fonts/BarlowCondensed-BoldItalic.ttf")
WIDE = (352, 200)
TALL = (108, 256)
# Where the faces are on the character sheet.
FACES = {"neutral": (766, 62, 936, 252), "interested": (1176, 62, 1344, 252)}
SHEETS = ROOT / "art_source/tilesets/centre"
VIOLET, PINK, WHITE = (160, 92, 240), (232, 120, 226), (255, 255, 255)


def face(name, scale):
    """A bust without the sheet's grey background."""
    a = np.asarray(Image.open(CHARACTER).convert("RGB").crop(FACES[name])).astype(int)
    grey = np.abs(a - a[2, 2]).max(axis=2) < 26
    lab, _ = ndimage.label(grey)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    solid = ~np.isin(lab, list(edge))
    lab, n = ndimage.label(solid)  # only the person, no letters
    solid = lab == 1 + np.argmax(ndimage.sum(solid, lab, range(1, n + 1)))
    solid = ndimage.binary_opening(ndimage.binary_erosion(solid), iterations=2)
    img = Image.fromarray(np.dstack([a, solid * 255]).astype(np.uint8), "RGBA")
    img = img.crop(img.getbbox())
    return img.resize((round(img.width * scale), round(img.height * scale)), Image.Resampling.LANCZOS)


def backdrop(size, middle, radius, navy_from=0):
    """Violet, with rings of light round the head. With navy_from it turns to the frame's navy on the right."""
    w, h = size
    img = Image.new("RGB", size)
    d = ImageDraw.Draw(img)
    for y in range(0, h, 2):
        t = round(y / h * 12) / 12
        d.rectangle((0, y, w, y + 1), fill=(round(30 + 44 * t), round(16 + 10 * t), round(74 + 44 * t)))
    if navy_from:
        a = np.asarray(img).astype(float)
        t = (np.clip((np.arange(w) - navy_from) / (238 - navy_from), 0, 1) * 10).round()[None, :, None] / 10
        img = Image.fromarray((a * (1 - t) + np.array((24, 23, 66)) * t).astype(np.uint8))
        d = ImageDraw.Draw(img)
    for r, color, width in ((radius + 22, (84, 44, 150), 2), (radius + 10, VIOLET, 3), (radius, PINK, 2)):
        d.ellipse((middle[0] - r, middle[1] - r, middle[0] + r, middle[1] + r), outline=color, width=width)
    return img


def crisp(img, colors):
    """Few colours and a pixel at a time, like the other screens."""
    return img.convert("RGB").quantize(colors, dither=Image.Dither.NONE).convert("RGBA")


def words(img, lines, middle, y, size, widest, gap=2):
    d = ImageDraw.Draw(img)
    d.fontmode = "1"
    for line in lines:
        s = size
        while d.textlength(line, font=ImageFont.truetype(FONT, s)) > widest:
            s -= 1
        font = ImageFont.truetype(FONT, s)
        d.text((middle - d.textlength(line, font=font) / 2, y), line, fill=WHITE, font=font)
        y += s + gap


def composed():
    """Both screens from the character sheet."""
    # The painted screens' own frames, without the man who was on them.
    old = Image.open(SHEETS / "screens_sheet.png").convert("RGB").crop(tuple(round(v * 1.36) for v in (50, 149, 632, 484))).resize(WIDE, Image.Resampling.BOX)
    wide = backdrop(WIDE, (110, 92), 82, 150)
    wide.paste(old.crop((238, 0, *WIDE)), (238, 0))
    him = face("neutral", 1.22)
    wide.paste(him, (110 - him.width // 2, 12), him)
    old = Image.open(SHEETS / "tall_screens_sheet.png").convert("RGB").crop((91, 73, 675, 1457)).resize(TALL, Image.Resampling.BOX)
    tall = backdrop(TALL, (54, 66), 42)
    him = face("interested", 0.72)
    tall.paste(him, (54 - him.width // 2, 20), him)
    d = ImageDraw.Draw(tall)
    for y in range(138, TALL[1], 2):
        t = (y - 138) / (TALL[1] - 138)
        d.rectangle((0, y, TALL[0], y + 1), fill=(round(112 + 130 * t), round(50 + 34 * t), round(168 - 6 * t)))
    old.paste(tall.crop((6, 6, 102, 250)), (6, 6))
    return wide, old


def painted():
    """The two pictures on the painted sheet, wide one first, off flat green."""
    a = np.asarray(Image.open(PAINTED).convert("RGB")).astype(int)
    solid = ~((a[..., 1] > 150) & (a[..., 0] < 110) & (a[..., 2] < 110))
    lab, _ = ndimage.label(ndimage.binary_opening(solid, iterations=3))
    boxes = sorted(ndimage.find_objects(lab), key=lambda b: -(b[0].stop - b[0].start) * (b[1].stop - b[1].start))[:2]
    boxes.sort(key=lambda b: b[1].start)
    out = []
    for (ys, xs), size in zip(boxes, (WIDE, TALL)):
        crop = Image.fromarray(a[ys.start + 6:ys.stop - 6, xs.start + 6:xs.stop - 6].astype(np.uint8))
        out.append(crop.resize(size, Image.Resampling.BOX))
    return out


def talking():
    """The small face next to what Voss says."""
    him = face("neutral", 1.0)
    img = backdrop((100, 100), (50, 50), 44).convert("RGBA")
    him = him.crop((0, 0, him.width, 150)).resize((round(him.width * 0.66), 99), Image.Resampling.LANCZOS)
    img.paste(him, (50 - him.width // 2, 3), him)
    img.convert("RGB").save(ROOT / "assets/ui/portraits_talk/voss.png")


def main():
    talking()
    wide, tall = painted() if PAINTED.exists() else composed()
    wide, tall = crisp(wide, 96), crisp(tall, 80)
    ImageDraw.Draw(wide).rectangle((208, 48, 334, 138), fill=(34, 18, 72), outline=(150, 90, 220), width=2)
    words(wide, ("TOGETHER", "WE CURE"), 271, 50, 34, 112)
    words(wide, ("ARCHON",), 271, 116, 17, 112)
    words(tall, ("HE", "SEES", "US ALL"), 54, 142, 34, 88, 1)
    # The wide screens swap pictures, so they are all the same size: 176 x 100.
    small = crisp(wide.convert("RGB").resize((WIDE[0] // 2, WIDE[1] // 2), Image.Resampling.BOX), 128)
    small.save(OUT / "screen_voss.png")
    tall.save(OUT / "tall_voss.png")
    pieces = json.loads((OUT / "pieces.json").read_text())
    pieces["screen_voss"] = {"size": [WIDE[0], WIDE[1]]}
    pieces["tall_voss"] = {"size": [TALL[0], TALL[1]], "density": 2}
    (OUT / "pieces.json").write_text(json.dumps(pieces, indent=1) + "\n")


if __name__ == "__main__":
    main()
