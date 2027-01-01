#!/usr/bin/env python3
"""Turn Robb's painted props into skins for 3D models.

    python3 tools/make_ward3_skins.py      (needs Pillow; run it after tools/slice_ward3.py)

The paintings show each prop from a corner, in perspective. This lifts every side
off its painting, pulls it straight, and packs them all into one picture:

    assets/textures/ward3/prop_skins.png    all the skins
    assets/textures/ward3/prop_skins.json   where each one is: name -> left, top, right, bottom

tools/blender/ward3_props.py wraps them round the models. After changing a
painting: run this, then tools/blender/build_ward3.py.
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
TEX = ROOT / "assets/textures"
OUT = TEX / "ward3"
PAD, WIDTH = 4, 1024

# name: (picture, four corners in it: top left, top right, bottom right, bottom left, size to pull it to)
SIDES = {
    "phone_front": ("ward3/phone_box", ((3, 34), (57, 25), (57, 206), (4, 194)), (72, 180)),
    "phone_side": ("ward3/phone_box", ((57, 25), (119, 34), (118, 194), (57, 206)), (72, 180)),
    "phone_sign": ("ward3/phone_box", ((63, 14), (111, 21), (111, 29), (64, 21)), (60, 10)),
    "phone_rust": ("ward3/phone_box", ((10, 181), (48, 187), (48, 199), (10, 193)), (48, 16)),
    "crate_front": ("ward3/clinic_crates", ((3, 66), (89, 80), (89, 140), (3, 120)), (100, 66)),
    "crate_side": ("ward3/clinic_crates", ((90, 80), (129, 62), (129, 116), (90, 140)), (60, 66)),
    "case_front": ("ward3/clinic_crates", ((22, 20), (82, 32), (82, 69), (22, 56)), (72, 44)),
    "case_side": ("ward3/clinic_crates", ((83, 32), (113, 18), (112, 55), (83, 69)), (44, 44)),
    "case_top": ("ward3/clinic_crates", ((52, 6), (106, 11), (80, 20), (30, 12)), (60, 40)),
    "printer_front": ("ward3/standing_printer", ((3, 50), (50, 62), (50, 128), (3, 113)), (60, 72)),
    "printer_side": ("ward3/standing_printer", ((53, 60), (92, 42), (92, 108), (53, 128)), (52, 72)),
    "printer_panel": ("ward3/standing_printer", ((8, 22), (56, 36), (54, 50), (3, 32)), (60, 20)),
    "printer_top": ("ward3/standing_printer", ((45, 3), (88, 16), (52, 30), (14, 18)), (60, 44)),
    "sink_front": ("ward3/lounge_sink", ((6, 48), (68, 72), (68, 128), (6, 102)), (80, 60)),
    "sink_side": ("ward3/lounge_sink", ((70, 72), (106, 58), (106, 112), (70, 128)), (48, 60)),
    "sink_steel": ("ward3/lounge_sink", ((4, 37), (66, 60), (68, 66), (6, 43)), (80, 8)),
}

# name: (picture, left, top, right, bottom): already seen straight on
FLAT = {
    "clock_post": ("ward3/stopped_clock", 14, 82, 50, 240),
    "clock_face": ("ward3/stopped_clock", 4, 22, 60, 82),
    "blankets": ("ward3/blanket_table", 17, 14, 80, 44),
    "table_edge": ("ward3/blanket_table", 6, 41, 38, 46),
    "bottle_tall": ("ward3/blanket_table", 101, 1, 114, 34),
    "bottle_wide": ("ward3/blanket_table", 85, 13, 98, 37),
    "bottle_small": ("ward3/blanket_table", 124, 16, 134, 35),
    "glass_dirty": ("ward3/bus_shelter", 28, 64, 70, 178),
    "glass_clean": ("ward3/bus_shelter", 84, 64, 122, 158),
    "glass_broken": ("ward3/bus_shelter", 142, 62, 198, 158),
    "shelter_beam": ("ward3/bus_shelter", 6, 29, 198, 36),
    "shelter_post": ("ward3/bus_shelter", 15, 42, 24, 196),
    "shelter_bench": ("ward3/bus_shelter", 116, 164, 196, 171),
    "pylon": ("ward3/scar_pylon", 0, 0, 168, 232),
    "poster_board": ("ward3/poster_board", 3, 11, 137, 101),
    "poster_post": ("ward3/poster_board", 17, 102, 27, 156),
    "rack_front": ("ward3/patch_rack", 1, 2, 139, 222),
    "rack_side": ("ward3/patch_rack", 3, 14, 9, 208),
    "rock": ("ward3/scar_chunk", 88, 94, 166, 120),
    "rock_top": ("ward3/scar_chunk", 90, 48, 150, 66),
    "chalkboard": ("ward3/chalkboard", 26, 6, 152, 88),
    "wood": ("ward3/school_desk", 22, 20, 60, 30),
    "table_wood": ("ward3/lounge_table", 34, 38, 72, 50),
    "papers": ("ward3/lounge_table", 82, 24, 102, 33),
    "sign_ward3": ("ward3/sign_ward3", 2, 2, 258, 86),
    "sign_intake": ("ward3/sign_intake", 2, 2, 254, 86),
    "sign_exchange": ("ward3/sign_exchange", 2, 2, 262, 86),
    "sign_monorail": ("ward3/sign_monorail", 3, 3, 317, 85),
    "sign_ashveil": ("ward3/sign_ashveil", 2, 2, 258, 86),
}

# Pictures from the older wards, whole: (file, times bigger)
WHOLE = {
    "bench": ("bench", 2), "line_map": ("line_map", 2), "bed_roll": ("bed_roll", 2), "planter": ("planter", 2),
    "laundry": ("laundry", 2), "cradle": ("cradle_empty", 2), "lantern": ("stone_lantern", 3), "tree": ("tree_lights", 2),
    "posters": ("missing_posters", 3), "door_wood": ("door_wood", 2), "door3d_tenement": ("door3d_tenement", 2),
    "door3d_ticket": ("door3d_ticket", 2), "door_service": ("door_service", 2), "door_hazard_tall": ("door_hazard_tall", 2),
    "hazard": ("hazard_edge", 2),
}


def picture(name):
    if "/" in name:
        return Image.open(TEX / f"{name}.png").convert("RGBA")
    for folder in ("ward3", "centre", "ward7", "metro", "dock19", "cinder_side", "cinder_ward"):
        if (TEX / folder / f"{name}.png").exists():
            return Image.open(TEX / folder / f"{name}.png").convert("RGBA")
    raise SystemExit(f"no picture called {name}")


def straighten(im, quad, size):
    """The four-cornered part of a picture, pulled into a rectangle."""
    w, h = size
    out = Image.new("RGBA", size)
    src, dst = im.load(), out.load()
    # The perspective that takes the unit square to the quad.
    (x0, y0), (x1, y1), (x2, y2), (x3, y3) = quad
    dx1, dx2, sx = x1 - x2, x3 - x2, x0 - x1 + x2 - x3
    dy1, dy2, sy = y1 - y2, y3 - y2, y0 - y1 + y2 - y3
    d = dx1 * dy2 - dx2 * dy1
    g, k = (sx * dy2 - dx2 * sy) / d, (dx1 * sy - sx * dy1) / d
    a, b, c = x1 - x0 + g * x1, x3 - x0 + k * x3, x0
    e, f, i = y1 - y0 + g * y1, y3 - y0 + k * y3, y0
    for py in range(h):
        for px in range(w):
            u, v = (px + 0.5) / w, (py + 0.5) / h
            n = g * u + k * v + 1
            sx_, sy_ = int((a * u + b * v + c) / n), int((e * u + f * v + i) / n)
            dst[px, py] = src[min(max(sx_, 0), im.width - 1), min(max(sy_, 0), im.height - 1)]
    return out


def solid(im):
    """No clear pixels: each takes the colour of the nearest painted one in its row, or the row above."""
    p = im.load()
    for y in range(im.height):
        row = [x for x in range(im.width) if p[x, y][3] > 127]
        for x in range(im.width):
            if p[x, y][3] <= 127:
                if row:
                    p[x, y] = p[min(row, key=lambda q: abs(q - x)), y]
                elif y:
                    p[x, y] = p[x, y - 1]
            p[x, y] = p[x, y][:3] + (255,)
    return im


def blank_clock(im):
    """The painted face without its hands: the game draws those."""
    ImageDraw.Draw(im).polygon([(15, 21), (25, 25), (25, 11), (30, 11), (32, 32), (28, 35), (15, 27)], fill=(205, 208, 196, 255))
    return im


def broken(im):
    """Cut the hole in the pane right through."""
    p = im.load()
    todo, seen = [(44, 40)], set()
    base = p[44, 40]
    while todo:
        x, y = todo.pop()
        if (x, y) in seen or not (0 <= x < im.width and 0 <= y < im.height):
            continue
        seen.add((x, y))
        if sum(abs(p[x, y][c] - base[c]) for c in range(3)) < 36:
            p[x, y] = (0, 0, 0, 0)
            todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    return im


def ashveil(im):
    """The painting came back saying TREESCENT. Scrape that off and stamp the temple's name."""
    p = im.load()
    plate = im.crop((22, 20, 234, 26)).load()  # the clean strip above the letters
    for y in range(26, 66):
        for x in range(22, 234):
            p[x, y] = plate[(x - 22 + 37 * (y // 6)) % 212, y % 6]
    font = ImageFont.truetype(str(ROOT / "assets/fonts/BarlowCondensed-Medium.ttf"), 50)
    d = ImageDraw.Draw(im)
    for off, col in ((2, (150, 156, 152)), (0, (44, 38, 36))):
        d.text((128 + off, 41 + off), "ASH-VEIL", font=font, fill=col, anchor="mm", stroke_width=1, stroke_fill=col)
    return im


def rock(im):
    """Twice as wide and twice as tall by mirroring, so it repeats without a seam."""
    big = Image.new("RGBA", (im.width * 2, im.height * 2))
    big.paste(im, (0, 0))
    big.paste(im.transpose(Image.FLIP_LEFT_RIGHT), (im.width, 0))
    big.paste(big.crop((0, 0, big.width, im.height)).transpose(Image.FLIP_TOP_BOTTOM), (0, im.height))
    return big


def leaves(im):
    return im.crop((46, 36, 114, 88))


def main():
    skins = {}
    for name, (pic, quad, size) in SIDES.items():
        skins[name] = solid(straighten(picture(pic), quad, size))
    for name, (pic, *box) in FLAT.items():
        im = picture(pic).crop(box)
        if name in ("clock_post", "clock_face", "blankets", "bottle_tall", "bottle_wide", "bottle_small", "pylon") or name.startswith("sign_"):
            im = solid(im)
        skins[name] = im
    skins["clock_face"] = blank_clock(skins["clock_face"])
    skins["glass_broken"] = broken(skins["glass_broken"])
    skins["sign_ashveil"] = ashveil(skins["sign_ashveil"])
    skins["rock"], skins["rock_top"] = rock(solid(skins["rock"])), rock(solid(skins["rock_top"]))
    for name, (pic, k) in WHOLE.items():
        im = picture(pic)
        im = im.resize((im.width * k, im.height * k), Image.NEAREST)
        skins[name] = im if name == "posters" else solid(im)
    tree = picture("tree_lights")
    skins["leaves"] = solid(leaves(tree.resize((tree.width * 2, tree.height * 2), Image.NEAREST)))

    where, x, y, tall = {}, PAD, PAD, 0
    for name in sorted(skins, key=lambda n: -skins[n].height):
        im = skins[name]
        if x + im.width + PAD > WIDTH:
            x, y, tall = PAD, y + tall + 2 * PAD, 0
        where[name] = [x, y, x + im.width, y + im.height]
        x += im.width + 2 * PAD
        tall = max(tall, im.height)
    sheet = Image.new("RGBA", (WIDTH, y + tall + PAD))
    for name, (x0, y0, x1, y1) in where.items():
        im = skins[name]
        # Its own edge runs on a few pixels all round, so nothing from next door shows from far away.
        sheet.paste(im.resize((im.width + 2 * PAD, im.height + 2 * PAD), Image.NEAREST), (x0 - PAD, y0 - PAD))
        for k in range(1, PAD + 1):
            sheet.paste(im.crop((0, 0, im.width, 1)), (x0, y0 - k))
            sheet.paste(im.crop((0, im.height - 1, im.width, im.height)), (x0, y1 + k - 1))
            sheet.paste(im.crop((0, 0, 1, im.height)), (x0 - k, y0))
            sheet.paste(im.crop((im.width - 1, 0, im.width, im.height)), (x1 + k - 1, y0))
        sheet.paste(im, (x0, y0))
    sheet.save(OUT / "prop_skins.png")
    (OUT / "prop_skins.json").write_text(json.dumps(where, indent=1) + "\n")
    pieces = json.loads((OUT / "pieces.json").read_text())
    pieces["prop_skins"] = {"size": [sheet.width // 2, sheet.height // 2], "density": 4}
    (OUT / "pieces.json").write_text(json.dumps(pieces, indent=1) + "\n")
    print(f"{len(skins)} skins, {sheet.width} x {sheet.height}")


if __name__ == "__main__":
    main()
