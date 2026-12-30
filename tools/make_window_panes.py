"""Draws what you see through a lit window: curtains, blinds, shelves, a van's inside, a glass door.

  python tools/make_window_panes.py [preview.png]

They are drawn in greys, and the ward builders (tools/blender) tint each one with the light behind it,
so one picture serves every ward. Writes assets/textures/cinder_ward/pane_*.png and their sizes in
assets/tiles/cinder_ward/pieces.json. Import them with Mipmaps > Generate on, then rebuild the sets.
"""
import json
import os
import random
import sys

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "textures", "cinder_ward")
PIECES = os.path.join(ROOT, "assets", "tiles", "cinder_ward", "pieces.json")


def grey(v):
    v = max(0, min(255, int(v)))
    return (v, v, v)


def room(w, h, hot=(0.5, 0.25), lo=120, hi=250, step=14):
    """Light falling off from a lamp at `hot`, in flat steps like the rest of the pixel art."""
    im = Image.new("RGB", (w, h))
    for y in range(h):
        for x in range(w):
            d = (((x / w - hot[0]) * 1.1) ** 2 + ((y / h - hot[1]) * 1.0) ** 2) ** 0.5
            v = hi - (hi - lo) * min(1.0, d * 1.25)
            v += ((x + y) % 2) * step * 0.5  # a dithered edge between the steps
            im.putpixel((x, y), grey(v // step * step))
    return im


def frame(im, cross=True, dark=38):
    d = ImageDraw.Draw(im)
    w, h = im.size
    d.rectangle((0, 0, w - 1, h - 1), outline=grey(dark))
    d.rectangle((1, 1, w - 2, h - 2), outline=grey(dark * 1.5))
    if cross:
        d.rectangle((w // 2 - 1, 0, w // 2, h), fill=grey(dark))
        d.rectangle((0, h // 2 - 1, w, h // 2), fill=grey(dark))
    d.line((2, h - 3, w - 3, h - 3), fill=grey(dark * 2.4))
    return im


def curtains(im, wide=0.27, top=205):
    d = ImageDraw.Draw(im)
    w, h = im.size
    n = int(w * wide)
    for x in range(n):
        fold = (0.62, 0.8, 0.92, 0.74, 0.55)[x % 5]
        reach = h if x < n * 0.7 else h * 0.8
        for xx in (x, w - 1 - x):
            d.line((xx, 0, xx, reach), fill=grey(top * fold * 0.72))
    d.rectangle((0, 0, w, 3), fill=grey(80))
    return im


def blind(im, drop=0.55):
    d = ImageDraw.Draw(im)
    w, h = im.size
    for y in range(0, int(h * drop), 3):
        d.line((0, y, w, y), fill=grey(150))
        d.line((0, y + 1, w, y + 1), fill=grey(118))
        d.line((0, y + 2, w, y + 2), fill=grey(66))
    y = int(h * drop)
    d.rectangle((0, y, w, y + 1), fill=grey(56))
    d.line((w * 0.75, y, w * 0.75, y + 7), fill=grey(60))
    return im


def shelf(im, z, seed, tall=9):
    """A shelf with things on it, dark against the light."""
    d = ImageDraw.Draw(im)
    r = random.Random(seed)
    w = im.size[0]
    d.rectangle((0, z, w, z + 1), fill=grey(52))
    x = 3
    while x < w - 5:
        tw, th = r.randint(2, 6), r.randint(3, tall)
        d.rectangle((x, z - th, x + tw - 1, z - 1), fill=grey(r.choice((60, 76, 92))))
        d.line((x, z - th, x + tw - 1, z - th), fill=grey(140))
        x += tw + r.choice((1, 1, 2, 5))
    return im


def pendant(im, x, y):
    d = ImageDraw.Draw(im)
    d.line((x, 0, x, y), fill=grey(60))
    d.polygon(((x - 5, y + 4), (x + 5, y + 4), (x + 2, y), (x - 2, y)), fill=grey(66))
    d.rectangle((x - 3, y + 5, x + 3, y + 6), fill=grey(255))
    return im


def plant(im, x):
    d = ImageDraw.Draw(im)
    h = im.size[1]
    d.rectangle((x - 3, h - 10, x + 3, h - 4), fill=grey(58))
    for dx, dy in ((-6, -19), (-3, -23), (1, -25), (5, -20), (7, -15), (-8, -14)):
        d.line((x, h - 10, x + dx, h + dy), fill=grey(52), width=2)
    return im


def van(w, h):
    """The inside of a transport, seen through its back doors."""
    im = Image.new("RGB", (w, h), grey(80))
    d = ImageDraw.Draw(im)
    n = 5
    for i in range(n):
        k = i / n * 0.62
        box = (w * k / 2, h * k * 0.42, w - w * k / 2 - 1, h - h * k * 0.3 - 1)
        d.rectangle(box, fill=grey(84 + i * 26), outline=grey(46 + i * 10), width=2)
    d.rectangle(box, fill=grey(172))
    cx = w // 2
    d.rectangle((cx - 9, box[1] + 5, cx + 9, box[1] + 7), fill=grey(255))
    for s in (-1, 1):  # racks down both sides, and a pair of straps
        for j in range(3):
            y = h * (0.36 + j * 0.17)
            d.line((cx + s * w * 0.46, y, cx + s * w * 0.22, y * 0.86 + h * 0.07), fill=grey(48), width=3)
        d.line((cx + s * w * 0.1, h * 0.25, cx + s * w * 0.1, h * 0.42), fill=grey(66), width=2)
    for y in range(int(h * 0.84), h, 5):  # floor ribs
        d.line((0, y, w, y), fill=grey(58), width=1)
    d.rectangle((0, 0, w - 1, h - 1), outline=grey(34), width=3)
    return im


def glass_door(w, h):
    im = room(w, h, (0.5, 0.2), 110, 235)
    d = ImageDraw.Draw(im)
    for x0, x1 in ((0, w // 2 - 1), (w // 2, w - 1)):
        d.rectangle((x0, 0, x1, h - 1), outline=grey(40), width=2)
        d.rectangle((x0 + 2, int(h * 0.72), x1 - 2, h - 3), fill=grey(66), outline=grey(48))
        d.line((x0 + 5, h * 0.42, x0 + 5 + (x1 - x0) * 0.4, h * 0.2), fill=grey(255))
        d.line((x0 + 5, h * 0.47, x0 + 5 + (x1 - x0) * 0.5, h * 0.22), fill=grey(220))
    d.line((w // 2 - 4, h * 0.4, w // 2 - 4, h * 0.62), fill=grey(200))
    d.line((w // 2 + 3, h * 0.4, w // 2 + 3, h * 0.62), fill=grey(200))
    return im


def glass(w, h):
    """A dark window with the street's light sliding over it."""
    im = Image.new("RGB", (w, h))
    for y in range(h):
        for x in range(w):
            v = 60 + 60 * (1 - y / h)
            k = (x + y * 0.7) / (w + h * 0.7)
            v += 90 if 0.3 < k < 0.42 else (60 if 0.46 < k < 0.5 else 0)
            im.putpixel((x, y), grey(v // 12 * 12))
    return frame(im, False)


def bus(w, h):
    im = room(w, h, (0.5, 0.0), 130, 225)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 2, w, 4), fill=grey(255))
    for x in range(8, w, 26):
        d.line((x, 0, x, h), fill=grey(74), width=2)
        d.rectangle((x + 5, 6, x + 18, 11), fill=grey(110), outline=grey(90))
        d.line((x + 12, 11, x + 12, 18), fill=grey(80))
        d.rectangle((x + 10, 18, x + 14, 20), outline=grey(80))
    return im


def screen(w, h):
    im = Image.new("RGB", (w, h), grey(96))
    d = ImageDraw.Draw(im)
    d.polygon(((0, h * 0.62), (w * 0.3, h * 0.45), (w * 0.7, h * 0.45), (w, h * 0.62), (w, h), (0, h)), fill=grey(70))
    d.rectangle((w * 0.36, h * 0.2, w * 0.62, h * 0.46), fill=grey(140))
    d.rectangle((w * 0.44, h * 0.5, w * 0.5, h * 0.74), fill=grey(30))
    d.rectangle((3, 3, 12, 4), fill=grey(230))
    for y in range(0, h, 2):
        for x in range(w):
            p = im.getpixel((x, y))[0]
            im.putpixel((x, y), grey(p * 1.45))
    d.rectangle((0, 0, w - 1, h - 1), outline=grey(40))
    return im


def city(w, h):
    """The city at night from high up. The one picture here with its own colours."""
    im = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        k = (y // 6 * 6) / h
        d.line((0, y, w, y), fill=(int(20 + 62 * k), int(22 + 30 * k), int(58 + 62 * k)))
    r = random.Random(4)
    for layer, (top, col) in enumerate(((0.36, (44, 40, 92)), (0.52, (30, 28, 70)), (0.7, (18, 18, 46)))):
        x = -4
        while x < w:
            bw = r.randint(12, 24)
            y0 = int(h * (top + r.uniform(-0.1, 0.08)))
            d.rectangle((x, y0, x + bw, h), fill=col)
            d.line((x, y0, x + bw, y0), fill=tuple(c + 22 for c in col))
            for wy in range(y0 + 4, h - 3, 5):
                for wx in range(x + 2, x + bw - 2, 4):
                    if r.random() < 0.3:
                        c = r.choice(((255, 196, 110), (255, 196, 110), (110, 220, 255), (255, 130, 190)))
                        d.rectangle((wx, wy, wx + 1, wy + 1), fill=tuple(int(v * (0.45 + layer * 0.2)) for v in c))
            x += bw + r.randint(0, 3)
    return im


def cut(w, h, draw):
    """A small thing on its own, with nothing behind it."""
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw(ImageDraw.Draw(im), w, h)
    return im


def lantern(d, w, h):
    top, end = 4, h - 9
    for y in range(top, end):
        t = (y - top + 0.5) / (end - top)
        half = (w / 2 - 0.5) * (0.62 + 0.38 * (1 - (2 * t - 1) ** 2))
        for x in range(w):
            side = abs(x + 0.5 - w / 2) / half
            if side <= 1:
                v = 255 - 95 * side ** 2 - 90 * abs(2 * t - 1) ** 2 - (34 if (y - top) % 4 == 3 else 0)
                d.point((x, y), grey(v))
    for y0, y1 in ((0, 3), (end, end + 2)):
        d.rectangle((w * 0.3, y0, w * 0.7 - 1, y1), fill=grey(36))
    d.line((w // 2, end + 3, w // 2, h), fill=grey(120), width=2)


def bottle(d, w, h):
    d.rectangle((1, 5, w - 2, h - 1), fill=grey(190))
    d.rectangle((w // 2 - 1, 0, w // 2 + 1, 5), fill=grey(230))
    d.rectangle((1, 8, w - 2, 11), fill=grey(255))
    d.line((2, 5, 2, h - 1), fill=grey(255))
    d.line((w - 2, 5, w - 2, h - 1), fill=grey(110))


def glassware(d, w, h):
    d.polygon(((1, 0), (w - 2, 0), (w // 2, 7)), fill=grey(235))
    d.line((1, 0, w - 2, 0), fill=grey(255))
    d.line((w // 2, 6, w // 2, h - 1), fill=grey(150))
    d.line((2, h - 1, w - 3, h - 1), fill=grey(180))


def jars(d, w, h):
    for x, tall in ((0, 12), (6, 15), (12, 10)):
        d.rectangle((x, h - tall, x + 5, h - 1), fill=grey(170), outline=grey(60))
        d.rectangle((x + 1, h - tall, x + 4, h - tall + 1), fill=grey(240))


def fruit(d, w, h):
    d.rectangle((0, h - 7, w - 1, h - 1), fill=(96, 70, 48), outline=(48, 34, 28))
    d.line((0, h - 4, w, h - 4), fill=(60, 42, 32))
    for x, y in ((1, 11), (6, 12), (11, 11), (4, 15), (9, 15)):
        d.ellipse((x, h - y, x + 5, h - y + 5), fill=grey(200), outline=grey(90))
        d.point((x + 2, h - y + 1), grey(255))


def parcels(d, w, h):
    d.rectangle((0, h - 9, 10, h - 1), fill=grey(170), outline=grey(60))
    d.line((5, h - 9, 5, h - 1), fill=grey(250))
    d.rectangle((8, h - 6, w - 1, h - 1), fill=grey(120), outline=grey(50))
    d.rectangle((2, h - 14, 8, h - 10), fill=grey(215), outline=grey(70))


def cloth(d, w, h):
    for x in range(w):
        fold = (225, 255, 235, 190, 165)[x // 2 % 5]
        d.line((x, 0, x, h - 1 - (x // 3 % 2)), fill=grey(fold))
    d.rectangle((0, 0, w, 1), fill=grey(120))
    d.line((0, h - 5, w, h - 5), fill=grey(150))


def all_panes():
    p = {
        "pane_home_1": frame(curtains(room(32, 52, (0.5, 0.3)))),
        "pane_home_2": frame(blind(room(32, 52, (0.4, 0.7)))),
        "pane_home_3": frame(plant(pendant(room(32, 52, (0.5, 0.25)), 16, 9), 9)),
        "pane_home_4": frame(shelf(curtains(room(32, 52, (0.6, 0.4)), 0.16), 40, 3)),
        "pane_hall_1": frame(curtains(room(64, 108, (0.5, 0.2)), 0.24)),
        "pane_hall_2": frame(shelf(shelf(pendant(room(64, 108, (0.5, 0.15)), 32, 14), 66, 5, 14), 88, 8, 15)),
        "pane_hall_3": frame(blind(room(64, 108, (0.5, 0.8)), 0.36)),
        "pane_shop_1": frame(shelf(shelf(room(84, 46, (0.5, 0.1)), 24, 11), 40, 12), False),
        "pane_shop_2": frame(blind(room(84, 46, (0.5, 0.8)), 0.42)),
        "pane_van": van(144, 132),
        "pane_door": glass_door(48, 88),
        "pane_glass": glass(40, 32),
        "pane_bus": bus(156, 40),
        "pane_screen": screen(46, 38),
        "pane_city": city(104, 200),
        "pane_lantern": cut(18, 28, lantern),
        "pane_bottle": cut(9, 16, bottle),
        "pane_glassware": cut(7, 13, glassware),
        "pane_goods_1": cut(18, 17, jars),
        "pane_goods_2": cut(18, 17, fruit),
        "pane_goods_3": cut(18, 17, parcels),
        "pane_cloth": cut(20, 30, cloth),
    }
    return p


def main():
    with open(PIECES) as f:
        pieces = json.load(f)
    made = all_panes()
    for name, im in made.items():
        im.convert("RGBA").save(os.path.join(OUT, name + ".png"))
        pieces[name] = {"cell_offset": [0, 0], "size": list(im.size), "density": 2}
    with open(PIECES, "w") as f:
        json.dump(pieces, f, indent=1, sort_keys=True)
        f.write("\n")
    if len(sys.argv) > 1:
        sheet = Image.new("RGB", (1300, 1000), (60, 56, 72))
        x = y = 10
        for im in made.values():
            big = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
            if x + big.width > 1290:
                x, y = 10, y + 280
            sheet.paste(big, (x, y))
            x += big.width + 12
        sheet.save(sys.argv[1])


if __name__ == "__main__":
    main()
