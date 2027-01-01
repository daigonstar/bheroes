"""Makes the controller pictures the painted sheet doesn't have: d-pad left and
right (from its d-pad pictures), and the right stick pushed each way.
Run from the repo root:  python3 tools/make_pad_glyphs.py"""
from PIL import Image

DIR = "assets/ui/ui_glyphs/"


def load(name):
    return Image.open(f"{DIR}{name}.png").convert("RGBA")


plain, both, up = load("pad_dpad"), load("pad_dpad_h"), load("pad_dpad_up")
w, h = plain.size
for name, half in {"left": (0, 0, w // 2, h), "right": (w // 2, 0, w, h)}.items():
    out = plain.copy()
    out.paste(both.crop(half), half[:2])
    out.save(f"{DIR}pad_dpad_{name}.png")

# The same orange as the lit d-pad.
lit = max(up.getdata(), key=lambda p: (p[3] > 200) * (p[0] - p[2]))
stick = load("pad_rstick")
for name, turn in {"up": 0, "left": 90, "down": 180, "right": 270}.items():
    mark = Image.new("RGBA", (22, 22))
    for row in range(3):  # a small arrowhead outside the stick
        for x in range(11 - row - 1, 11 + row + 1):
            mark.putpixel((x, row), lit)
    out = Image.new("RGBA", (22, 22))
    out.paste(stick, (3, 3))
    out.alpha_composite(mark.rotate(turn))
    out.save(f"{DIR}pad_rstick_{name}.png")
