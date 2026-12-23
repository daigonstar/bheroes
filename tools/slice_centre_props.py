#!/usr/bin/env python3
"""Slice Robb's four City Centre sheets of cards: screens, shopfronts, props, gardens.

The sheets are in art_source/tilesets/centre/ (docs/centre_art_prompts.md, sheets
1 to 4). Each piece is cut out, cleaned of the loose specks round it, scaled down
to game size and saved over the stand-in of the same name in assets/textures/centre/.

    python3 tools/slice_centre_props.py      (needs Pillow, numpy and scipy)

The hero is 36 of these pixels tall. A card's size on the 3D set comes from
pieces.json when the set is built, so after changing a SIZE here, run the Blender
builds again (docs/dev/city-centre.md). Changing only the picture needs no build.

Boxes are (left, top, right, bottom) on a sheet 2000 pixels wide, which is what
most image viewers show; the real sheets are 2720 wide.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SHEETS = ROOT / "art_source/tilesets/centre"
OUT = ROOT / "assets/textures/centre"
VIEW = 1.36  # sheet pixels per box pixel

# name: (sheet, box, size in art pixels)
PIECES = {
    "screen_voss": ("screens", (50, 149, 632, 484), (176, 100)),
    "screen_cure": ("screens", (709, 149, 1291, 484), (176, 100)),
    "screen_soda": ("screens", (1368, 149, 1950, 484), (176, 100)),
    "screen_fund": ("screens", (50, 641, 632, 976), (176, 100)),
    "screen_truth": ("screens", (709, 641, 1291, 976), (176, 100)),
    "screen_wanted": ("screens", (1368, 641, 1950, 976), (176, 100)),
    # The boxes stop above the ground line, which runs on past the buildings.
    "shop_clothes": ("shopfronts", (68, 148, 632, 500), (122, 76)),
    "shop_cafe": ("shopfronts", (714, 147, 1286, 500), (124, 76)),
    "shop_screens": ("shopfronts", (1368, 147, 1932, 500), (122, 76)),
    "shop_sweets": ("shopfronts", (70, 646, 630, 1010), (118, 76)),
    "clinic_doors": ("shopfronts", (784, 750, 1218, 1009), (80, 48)),
    "reception": ("shopfronts", (1394, 846, 1620, 1010), (48, 35)),  # half the desk: see main
    "claw_pink": ("props", (66, 88, 334, 568), (26, 47)),
    "claw_blue": ("props", (466, 88, 733, 568), (26, 47)),
    "cabinet_a": ("props", (884, 98, 1118, 568), (22, 44)),
    "cabinet_b": ("props", (1284, 98, 1519, 568), (22, 44)),
    "cabinet_c": ("props", (1684, 98, 1918, 568), (22, 44)),
    "capsule_machines": ("props", (40, 670, 360, 1044), (40, 46)),
    "pawn_shelves": ("props", (427, 672, 770, 1044), (46, 50)),
    "missing_posters": ("props", (845, 708, 1160, 1000), (46, 43)),
    # The sheet's cradle is left out: a baby in an incubator, and the patients are adults.
    "line_spool": ("props", (1632, 732, 1968, 1046), (30, 28)),
    "tree_lights": ("gardens", (30, 84, 474, 568), (80, 88)),
    "plum_tree": ("gardens", (508, 122, 1000, 568), (88, 80)),
    "planter": ("gardens", (1040, 380, 1458, 568), (54, 24)),
    "stone_lantern": ("gardens", (1660, 188, 1838, 568), (17, 38)),
    "garden_house": ("gardens", (30, 648, 982, 1018), (210, 80)),
    "bench": ("gardens", (1567, 826, 1933, 1018), (46, 24)),
    "hedge": ("gardens", (1124, 790, 1376, 990), (64, 50)),
}
# Loose paper on the poster sheet, without the square of red brick behind it.
POSTERS = (((866, 726), (976, 712), (984, 780), (960, 864), (876, 874)), ((1036, 712), (1100, 712), (1124, 738), (1120, 838), (1066, 832), (1036, 800)),
           ((962, 768), (1068, 784), (1062, 906), (1034, 934), (952, 922)), ((888, 886), (970, 886), (972, 994), (894, 994)),
           ((1034, 850), (1126, 856), (1118, 962), (1100, 980), (1032, 976)), ((848, 868), (906, 872), (890, 952), (850, 952)),
           ((1124, 804), (1156, 808), (1150, 894), (1126, 892)))
SOLID = {n for n in PIECES if n.startswith("screen_")} | {"clinic_doors", "hedge"}
LEVEL = {"screen_cure": 0.86, "planter": 1.5, "bench": 1.35, "tree_lights": 1.15, "clinic_doors": 1.15}


def font(size):
    return ImageFont.truetype(str(ROOT / "assets/fonts/BarlowCondensed-BoldItalic.ttf"), size)


SMALL = ImageFont.truetype(str(ROOT / "assets/fonts/Silkscreen-Regular.ttf"), 8)


def biggest_shape(alpha):
    """Keep the piece itself and drop the specks floating round it."""
    solid = alpha > 128
    marks, n = ndimage.label(solid, structure=np.ones((3, 3)))
    if n:
        sizes = ndimage.sum(solid, marks, range(1, n + 1))
        solid = np.isin(marks, [i + 1 for i, s in enumerate(sizes) if s >= max(200, sizes.max() * 0.01)])
    return solid


def cut(sheet, name, box, size):
    x0, y0 = round(box[0] * VIEW), round(box[1] * VIEW)
    art = sheet.crop((x0, y0, round(box[2] * VIEW), round(box[3] * VIEW)))
    a = np.asarray(art).astype(np.float32)
    keep = np.ones(a.shape[:2], bool) if name in SOLID else biggest_shape(a[..., 3])
    if name == "missing_posters":
        paper = Image.new("1", art.size)
        for shape in POSTERS:
            ImageDraw.Draw(paper).polygon([(x * VIEW - x0, y * VIEW - y0) for x, y in shape], fill=1)
        keep &= np.asarray(paper)
    if name == "reception":  # the warm wall behind the desk, seen above it
        wall = a[..., 0] - a[..., 2] > 14
        wall[round(52 * VIEW):] = False
        keep &= ~wall
        keep = ndimage.binary_opening(keep, iterations=3)
    if name not in SOLID and name != "missing_posters":  # trim to the piece, so it stands on the ground
        ys, xs = np.where(keep)
        a, keep = (v[ys.min():ys.max() + 1, xs.min():xs.max() + 1] for v in (a, keep))
    rgb = Image.fromarray((a[..., :3] * keep[..., None]).astype(np.uint8)).resize(size, Image.Resampling.BOX)
    cover = np.asarray(Image.fromarray((keep * 255).astype(np.uint8)).resize(size, Image.Resampling.BOX)) / 255.0
    out = np.asarray(rgb) / np.maximum(cover, 0.05)[..., None]
    img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(0.8, 60, 0))
    img = img.point(lambda v: min(255, round(v * LEVEL.get(name, 1.0))))
    img = img.quantize(200, dither=Image.Dither.NONE).convert("RGBA")
    img.putalpha(Image.fromarray(((cover > 0.5) * 255).astype(np.uint8)))
    return img


def even_out(img):
    """Make the hedge tile: flatten its light top and dark foot, then overlap its edges."""
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    a = a / a.mean(axis=1, keepdims=True).mean(axis=2, keepdims=True) * a.mean()
    k, rng = 8, np.random.default_rng(5)
    for _ in range(2):
        n = a.shape[1]
        late = rng.random((a.shape[0], k)) > (np.arange(k) + 1) / (k + 1)
        out = a[:, :n - k].copy()
        out[:, :k][late] = a[:, n - k:][late]
        a = out.transpose(1, 0, 2)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert("RGBA")


def voss_hair(img):
    """Voss's own portrait has charcoal hair streaked with silver; the sheet's is all silver."""
    a = np.asarray(img).copy()
    v = a[..., :3].astype(np.float32)
    part = np.zeros(a.shape[:2], bool)
    part[9:47, 26:84] = True
    grey = v.max(axis=2) - v.min(axis=2) < 34
    skin = (v[..., 0] > v[..., 2] + 10)
    hair = part & grey & ~skin & (v.mean(axis=2) > 70)
    hair[24:, 38:71] = False  # eyes and brows
    t = np.clip((v.mean(axis=2) - 120) / 110, 0, 1)[..., None] ** 2.5
    a[..., :3] = np.where(hair[..., None], np.array((38, 36, 50)) + t * np.array((150, 152, 160)), v).astype(np.uint8)
    return Image.fromarray(a)


def words(name, img):
    """The sheet has bars where its words go. These are the real ones."""
    d = ImageDraw.Draw(img)

    def put(x, y, line, ink, face=SMALL, middle=False):
        d.text((x - (int(d.textlength(line, font=face)) // 2 if middle else 0), y), line, fill=ink, font=face)

    if name == "screen_voss":
        d.rectangle((104, 24, 166, 69), fill=(34, 18, 72), outline=(150, 90, 220))
        put(108, 24, "TOGETHER", "#ffffff", font(16))
        put(108, 40, "WE CURE", "#ffffff", font(16))
        put(108, 58, "ARCHON", "#ffe6ff")
    elif name == "screen_cure":
        d.rectangle((99, 33, 175, 62), fill=(58, 120, 184))
        put(104, 32, "NOBODY", "#ffffff", font(15))
        put(104, 45, "WAITS ALONE", "#ffffff", font(15))
        d.rectangle((99, 63, 152, 73), fill=(150, 200, 214))
        put(101, 63, "CLINIC", "#2a5a9a")
    elif name == "screen_soda":
        put(117, 22, "PIKO!", "#ffffff", font(27))
        d.rectangle((116, 54, 170, 73), fill=(238, 62, 112))
        put(119, 54, "SODA FOR", "#ffffff")
        put(119, 63, "TOMORROW", "#ffffff")
    elif name == "screen_fund":
        d.rectangle((7, 7, 118, 41), fill=(12, 26, 58))
        put(10, 4, "ACT NOW", "#ffd070", font(15))
        put(10, 17, "14,208,551", "#ffffff", font(22))
        d.rectangle((9, 63, 160, 72), fill=(14, 36, 74))
        put(12, 63, "RAISED FOR THE CURE", "#9fd8ff")
    elif name == "screen_truth":
        d.rectangle((4, 76, 171, 97), fill=(18, 14, 30))
        put(8, 76, "HOLD TWO: PATIENTS, 212", "#ffffff")
        put(8, 86, "RETURNS: NONE", "#ff6a6a")
    elif name == "screen_wanted":
        put(88, 2, "THEY ATTACKED THE SICK", "#ffffff", font(17), True)
        put(88, 84, "BEACON: REPORT ANY SIGHTING", "#ffffff", SMALL, True)


def main():
    sheets = {s: Image.open(SHEETS / f"{s}_sheet.png").convert("RGBA") for s in ("screens", "shopfronts", "props", "gardens")}
    made = {}
    for name, (sheet, box, size) in PIECES.items():
        img = cut(sheets[sheet], name, box, size)
        if name == "hedge":
            img = even_out(img)
        elif name == "reception":  # one end of the desk and its mirror make a long one
            whole = Image.new("RGBA", (img.width * 2, img.height))
            whole.paste(img, (0, 0))
            whole.paste(img.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (img.width, 0))
            img = whole
        elif name == "screen_voss":
            img = voss_hair(img)
        words(name, img)
        made[name] = img
    # The same doors without the clinic's marks on the glass, for everywhere else.
    glass = made["clinic_doors"].copy()
    smooth = glass.filter(ImageFilter.MedianFilter(9))
    for area in ((3, 14, 18, 36), (24, 16, 38, 31), (42, 16, 56, 31), (61, 14, 76, 36)):
        glass.paste(smooth.crop(area), area)
    made["glass_doors"] = glass

    sizes = json.loads((OUT / "pieces.json").read_text())
    for name, img in made.items():
        img.save(OUT / f"{name}.png")
        sizes[name] = {"size": [img.width * 2, img.height * 2]}  # pieces.json stores 2x sizes
    (OUT / "pieces.json").write_text(json.dumps(sizes, indent=1) + "\n")
    print(f"{len(made)} pieces in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
