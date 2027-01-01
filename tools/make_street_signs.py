"""Draws Cinder Ward's neon signs: whole words in real Japanese, each in its own lit box.

  python tools/make_street_signs.py [preview.png]

Writes assets/textures/cinder_ward/<name>.png and their sizes in assets/tiles/cinder_ward/pieces.json.
Import them in Godot with Mipmaps > Generate on, then rebuild the sets that use them.
Needs the free IPA Gothic font to draw the words (it isn't shipped with the game).
"""
import json
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "textures", "cinder_ward")
PIECES = os.path.join(ROOT, "assets", "tiles", "cinder_ward", "pieces.json")
FONT = "/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf"
DENSITY = 2  # two picture pixels for each wall pixel

RED, ORANGE, AMBER = (255, 70, 72), (255, 132, 48), (255, 190, 90)
CYAN, PINK, GREEN = (70, 230, 255), (255, 104, 190), (110, 240, 170)

# name: words, down the sign or across, width and height in wall pixels (20 to a metre), letters, frame
SIGNS = {
    "sign_neon_orange": ("居酒屋", "down", 17, 46, ORANGE, AMBER),  # a bar
    "sign_neon_red_cyan": ("ラーメン", "across", 58, 19, RED, CYAN),  # noodles
    "sign_vent_pink": ("くすり", "down", 17, 46, PINK, CYAN),  # a chemist
    "neon_frame": ("質屋", "across", 46, 24, CYAN, PINK),  # a pawnbroker
    "sign_keep_out": ("立入禁止", "across", 60, 16, RED, None),
    "sign_substation": ("変電所", "across", 68, 18, CYAN, None),
    "sign_exit": ("出口", "across", 44, 14, ORANGE, None),
    "sign_danger": ("危険", "across", 52, 12, RED, None),
    "sign_tickets": ("改札", "across", 40, 11, CYAN, None),
    "sign_track": ("３番線", "across", 40, 11, ORANGE, None),
    "sign_kiosk": ("売店", "across", 40, 11, PINK, None),
    "sign_relay": ("中継塔", "down", 16, 60, CYAN, None),
}


def letters(size, words, way, room):
    """The words as a crisp one-colour picture, as big as the sign allows."""
    n = len(words)
    w, h = size
    each = min(w - room * 2, (h - room * 2) // n) if way == "down" else min(h - room * 2, (w - room * 2) // n)
    font = ImageFont.truetype(FONT, each)
    m = Image.new("1", size)
    d = ImageDraw.Draw(m)
    d.fontmode = "1"
    for i, letter in enumerate(words):
        if way == "down":
            slot = (h - room * 2) / n
            at = (w / 2, room + slot * (i + 0.5))
        else:
            slot = (w - room * 2) / n
            at = (room + slot * (i + 0.5), h / 2)
        box = d.textbbox((0, 0), letter, font=font)
        d.text((round(at[0] - (box[0] + box[2]) / 2), round(at[1] - (box[1] + box[3]) / 2)), letter, font=font, fill=1)
    return m.convert("L")


def paint(im, mask, colour, k=1.0):
    im.paste(tuple(min(255, int(c * k)) for c in colour), (0, 0), mask)


def make(words, way, w, h, ink, frame):
    size = (w * DENSITY, h * DENSITY)
    W, H = size
    im = Image.new("RGB", size, (22, 20, 28))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, W - 1, H - 1), outline=(64, 60, 74))
    d.rectangle((1, 1, W - 2, H - 2), outline=(40, 37, 48))
    for x in (3, W - 4):  # screws
        for y in (3, H - 4):
            d.point((x, y), (104, 98, 116))
    text = letters(size, words, way, 6 if frame else 4)
    glow = text.filter(ImageFilter.MaxFilter(3))
    back = Image.new("RGB", size, tuple(int(c * 0.2) for c in ink))
    haze = glow.filter(ImageFilter.GaussianBlur(3))
    im = Image.composite(back, im, haze.point(lambda v: min(255, v * 2)))
    edge = ImageChops.subtract(glow, text)
    paint(im, edge, ink, 0.4)
    paint(im, text, ink)
    if frame:
        d = ImageDraw.Draw(im)
        dim = tuple(int(c * 0.35) for c in frame)
        d.rounded_rectangle((3, 3, W - 4, H - 4), 3, outline=dim)
        d.rounded_rectangle((4, 4, W - 5, H - 5), 3, outline=frame)
    # the middle of each tube burns lighter
    core = text.filter(ImageFilter.MinFilter(3))
    paint(im, core, tuple(int(c + (255 - c) * 0.55) for c in ink))
    return im.convert("RGBA")


def main():
    with open(PIECES) as f:
        pieces = json.load(f)
    made = []
    for name, (words, way, w, h, ink, frame) in SIGNS.items():
        im = make(words, way, w, h, ink, frame)
        im.save(os.path.join(OUT, name + ".png"))
        pieces[name] = {"cell_offset": [0, 0], "size": [w * 2, h * 2], "density": DENSITY}
        made.append(im)
    with open(PIECES, "w") as f:
        json.dump(pieces, f, indent=1, sort_keys=True)
        f.write("\n")
    if len(sys.argv) > 1:
        sheet = Image.new("RGB", (1160, 860), (60, 56, 72))
        x = y = 10
        for im in made:
            big = im.resize((im.width * 4, im.height * 4), Image.NEAREST)
            if x + big.width > 1150:
                x, y = 10, y + 230
            sheet.paste(big, (x, y))
            x += big.width + 12
        sheet.save(sys.argv[1])


if __name__ == "__main__":
    main()
