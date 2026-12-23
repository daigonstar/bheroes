#!/usr/bin/env python3
"""Slice Robb's last City Centre set pictures: tall screens, doors, train, gates,
the clinic cradle, six walls and floors, and the night sky.

The pictures are in art_source/tilesets/centre/ (docs/centre_art_done.md, sheets
6 to 8). Each piece is cut out, scaled down and saved over the stand-in of the
same name in assets/textures/centre/.

    python3 tools/slice_centre_set.py      (needs Pillow, numpy and scipy)

Boxes are (left, top, right, bottom) in the sheet's own pixels. Sizes are art
pixels, and the hero is 36 of those tall. DENSITY 2 pieces keep twice the detail
at the same size. After changing a size, run the Blender builds again
(docs/dev/city-centre.md). Changing only the picture needs no build.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SHEETS = ROOT / "art_source/tilesets/centre"
OUT = ROOT / "assets/textures/centre"

# name: (picture, box, size in art pixels, density)
CARDS = {
    "tall_voss": ("tall_screens_sheet", (91, 73, 675, 1457), (54, 128), 2),
    "tall_neon": ("tall_screens_sheet", (742, 73, 1326, 1457), (54, 128), 2),
    "tall_volt": ("tall_screens_sheet", (1394, 73, 1978, 1457), (54, 128), 2),
    "tall_music": ("tall_screens_sheet", (2046, 73, 2630, 1457), (54, 128), 2),
    "door_service": ("doors_train_sheet", (272, 149, 629, 697), (32, 50), 1),
    "door_wood": ("doors_train_sheet", (1181, 149, 1539, 697), (32, 50), 1),
    "door_ward": ("doors_train_sheet", (2091, 149, 2448, 697), (32, 50), 1),
    # From under the roof to the bottom of the body, without the wheels and rails:
    # copies of it join end to end into a longer train.
    "train_side": ("doors_train_sheet", (213, 984, 1390, 1275), (198, 49), 1),
    "turnstiles": ("doors_train_sheet", (1687, 1075, 2508, 1377), (71, 26), 1),
    "cradle": ("cradle", (144, 372, 2736, 1296), (56, 20), 2),
    "cradle_empty": ("cradle", (144, 372, 2736, 1296), (56, 20), 2),
}
# name: (box, size in art pixels, level). Level turns pale tiles down: the ward's
# lamps bleach anything near white.
TILES = {
    "arcade_wall": ((51, 51, 680, 680), (128, 128), 1.0),
    "carpet": ((731, 51, 1989, 680), (256, 128), 1.0),
    "gala_wall": ((2176, 51, 2584, 680), (64, 98), 1.1),
    "marble": ((51, 833, 1309, 1479), (256, 131), 1.15),
    "quarantine_wall": ((1360, 833, 1989, 1479), (96, 98), 1.15),
    "zebra": ((2176, 833, 2584, 1479), (40, 64), 0.85),
}
STRIPE = (2228, 2380)  # the painted stripe on the crossing: it fills the tile's left half
WORDS = {
    "tall_voss": (("HE", "SEES", "US ALL"), "ffffff"),
    "tall_neon": (("NIGHT", "MODE"), "0c1c40"),
    "tall_volt": (("ZAP", "NOODLE"), "5a1a3a"),
    "tall_music": (("LIVE", "TONIGHT"), "fff0ff"),
}
FONT = str(ROOT / "assets/fonts/BarlowCondensed-BoldItalic.ttf")
GLASS = (96, 128, 176)  # what shows through the cradle's clear hood


def cut(sheet, name, box, size):
    a = np.asarray(sheet.crop(box)).astype(np.float32)
    alpha = a[..., 3:] / 255.0
    if name.startswith("cradle"):  # the hood is see-through: lay it over the dusk behind
        solid = alpha[..., 0] > 0.12
        a[..., :3] = a[..., :3] * alpha + np.array(GLASS) * (1 - alpha)
    else:
        solid = alpha[..., 0] > 0.5
    keep = solid[..., None].astype(np.float32)
    small = [np.asarray(Image.fromarray(v.astype(np.float32)).resize(size, Image.Resampling.BOX))
             for v in (*np.moveaxis(a[..., :3] * keep, 2, 0), keep[..., 0])]
    cover = small.pop()
    out = np.stack(small, 2) / np.maximum(cover, 0.05)[..., None]
    img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).quantize(200, dither=Image.Dither.NONE).convert("RGBA")
    img.putalpha(Image.fromarray(((cover > 0.5) * 255).astype(np.uint8)))
    return img


def words(img, lines, ink):
    """The advert's words, in the game's own font, on the plain half of the screen."""
    d = ImageDraw.Draw(img)
    d.fontmode = "1"
    y = 142
    for line in lines:
        size = 34
        font = ImageFont.truetype(FONT, size)
        while d.textlength(line, font=font) > 88:
            size -= 1
            font = ImageFont.truetype(FONT, size)
        d.text((54 - d.textlength(line, font=font) / 2, y), line, fill="#" + ink, font=font)
        y += size + 1


def nobody(cradle):
    """The same cradle with its bed made and nobody in it, for bed twelve."""
    img = cradle.copy()
    d = ImageDraw.Draw(img)
    d.rectangle((13, 5, 84, 18), fill=img.getpixel((60, 8)))
    d.rectangle((85, 10, 101, 18), fill=img.getpixel((60, 8)))
    d.rectangle((13, 15, 101, 18), fill=(206, 220, 218, 255))
    d.line((90, 19, 101, 19), fill=img.getpixel((60, 19)))
    d.line((13, 15, 101, 15), fill=(96, 136, 142, 255))
    d.rectangle((15, 12, 28, 15), fill=(222, 232, 230, 255), outline=(96, 136, 142, 255))
    return img


def main():
    sheets = {f: Image.open(SHEETS / f"{f}.png").convert("RGBA") for f in ("tall_screens_sheet", "doors_train_sheet", "cradle", "surfaces_2_sheet")}
    pieces = json.loads((OUT / "pieces.json").read_text())
    for name, (sheet, box, size, density) in CARDS.items():
        img = cut(sheets[sheet], name, box, (size[0] * density, size[1] * density))
        if name == "cradle_empty":
            img = nobody(img)
        if name in WORDS:
            words(img, *WORDS[name])
        img.save(OUT / f"{name}.png")
        pieces[name] = {"size": [size[0] * 2, size[1] * 2]}  # pieces.json stores 2x sizes
        if density != 1:
            pieces[name]["density"] = density
    for name, (box, size, level) in TILES.items():
        sheet = sheets["surfaces_2_sheet"].convert("RGB")
        art = sheet.crop((box[0] + 2, box[1] + 2, box[2] - 2, box[3] - 2))
        if name == "zebra":
            half = (size[0] // 2, size[1])
            whole = Image.new("RGB", size)
            whole.paste(sheet.crop((STRIPE[0], box[1] + 2, STRIPE[1], box[3] - 2)).resize(half, Image.Resampling.BOX), (0, 0))
            whole.paste(sheet.crop((STRIPE[1] + 6, box[1] + 2, box[2] - 2, box[3] - 2)).resize(half, Image.Resampling.BOX), (half[0], 0))
            art = whole
        a = np.asarray(art.resize(size, Image.Resampling.BOX)) * level
        Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).quantize(64, dither=Image.Dither.NONE).convert("RGBA").save(OUT / f"{name}.png")
        pieces[name] = {"size": [size[0] * 2, size[1] * 2]}
    sky = Image.open(SHEETS / "sky.png").convert("RGB").resize((1440, 720), Image.Resampling.BOX)
    sky.quantize(64, dither=Image.Dither.NONE).convert("RGB").save(OUT / "centre_sky.png")
    (OUT / "pieces.json").write_text(json.dumps(pieces, indent=1) + "\n")
    print(f"{len(CARDS) + len(TILES) + 1} pictures in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
