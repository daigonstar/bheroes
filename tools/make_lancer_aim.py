"""Cuts the rail-lancer's kneeling picture in two, so the gun can turn with the laser.

The first "shoot" frame on the packed sheet becomes assets/enemies/rail_lancer/aim.png,
two cells side by side:
  1. the kneeling body, with the coat filled in where the arms and gun were
  2. the head, both arms and the gun, which scripts/enemies/rail_lancer.gd turns

Run it again after packing a new rail-lancer sheet, and check the shapes below still fit:
  python tools/make_lancer_aim.py [preview.png]
"""
import json
import os
import sys

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDER = os.path.join(ROOT, "assets", "enemies", "rail_lancer")

# All in picture pixels of the first "shoot" frame, from its top left corner.
HEAD = [(44, 0), (106, 0), (106, 47), (58, 47), (57, 45), (50, 35), (50, 28), (44, 20)]
STOCK = [(54, 46), (106, 46), (106, 70), (95, 75), (84, 75), (83, 70), (70, 77), (63, 82), (55, 79), (55, 63), (59, 60), (54, 58)]
FRONT_ARM = [(96, 0), (300, 0), (300, 91), (96, 91)]
TORSO = [(40, 42), (52, 37), (74, 38), (88, 46), (94, 58), (94, 74), (89, 84), (87, 94), (60, 94), (50, 70)]
PIVOT = (58, 54)  # the butt of the gun, against the shoulder. The same spot as PIVOT in rail_lancer.gd.
COAT, COAT_LIT, LINE = (36, 44, 49, 255), (50, 60, 63, 255), (12, 13, 16, 255)


def frame(sheet, meta, n):
    d = meta["density"]
    x, y, w, h, left, top = meta["animations"]["shoot"]["boxes"][n]
    return sheet.crop((x * d, y * d, (x + w) * d, (y + h) * d)), (left * d, top * d)


def shape(size, *polygons):
    m = Image.new("L", size, 0)
    for p in polygons:
        ImageDraw.Draw(m).polygon(p, fill=255)
    return m


def main():
    with open(os.path.join(FOLDER, "anims.json")) as f:
        meta = json.load(f)
    sheet = Image.open(os.path.join(FOLDER, "sheet.png")).convert("RGBA")
    d = meta["density"]
    cell = (meta["cell_w"] * d, meta["cell_h"] * d)
    pose, at = frame(sheet, meta, 0)
    none = Image.new("RGBA", pose.size)

    loose = shape(pose.size, HEAD, STOCK, FRONT_ARM)
    upper = Image.composite(pose, none, loose)
    body = Image.composite(none, pose, loose)
    coat = Image.new("RGBA", pose.size)
    draw = ImageDraw.Draw(coat)
    draw.polygon(TORSO, fill=COAT)
    draw.polygon([(56, 48), (70, 44), (76, 60), (66, 84), (58, 80)], fill=COAT_LIT)
    draw.line(TORSO + TORSO[:1], fill=LINE, width=3)
    coat.alpha_composite(body)

    out = Image.new("RGBA", (cell[0] * 2, cell[1]))
    out.paste(coat, at)
    out.paste(upper, (cell[0] + at[0], at[1]))
    out.save(os.path.join(FOLDER, "aim.png"))
    if len(sys.argv) > 1:
        preview(out, cell, at, sys.argv[1])


def preview(out, cell, at, path):
    """The pose at a few angles, to look at."""
    p = (at[0] + PIVOT[0], at[1] + PIVOT[1])
    angles = (75, 55, 35, 15, 0, -15, -35, -55, -75)
    pad = 160
    im = Image.new("RGBA", ((cell[0] - 60) * 3, (cell[1] + pad) * 3), (90, 90, 130, 255))
    for i, a in enumerate(angles):
        one = Image.new("RGBA", (cell[0], cell[1] + pad))
        one.alpha_composite(out.crop((0, 0) + cell), (0, 100))
        gun = Image.new("RGBA", one.size)
        gun.paste(out.crop((cell[0], 0, cell[0] * 2, cell[1])), (0, 100))
        one.alpha_composite(gun.rotate(a, Image.BICUBIC, center=(p[0], p[1] + 100)))
        im.alpha_composite(one, (i % 3 * (cell[0] - 60), i // 3 * (cell[1] + pad)))
    im.convert("RGB").save(path)


if __name__ == "__main__":
    main()
