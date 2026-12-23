"""A stand-in for Lantern until the real sheet is made: a hooded coat, a steel
mask and a flame behind the visor. Needs Pillow.

    python3 tools/make_lantern_placeholder.py

Writes assets/npcs/lantern/. Packing the real sheet writes over it:
    python3 tools/pack_hero_sheets.py art_source/npcs/lantern/manifest.json
"""
import json
import math
import os

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "npcs", "lantern")
W, H, FRAMES = 48, 80, 6
FEET = 78
COAT, COAT_LT, COAT_DK, EDGE = (82, 74, 78), (118, 108, 108), (50, 44, 54), (20, 18, 26)
STEEL, STEEL_LT, STRAP = (104, 118, 130), (164, 182, 192), (92, 74, 58)
VISOR, RIM = (28, 62, 78), (92, 206, 220)
FLAME = [(255, 122, 34), (255, 186, 70), (255, 240, 176)]


def frame(i, talking):
    img = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(img)
    a = i * math.tau / FRAMES
    b = round(0.5 + 0.5 * math.sin(a))                     # breathing, one pixel
    x = 23
    d.rectangle((x - 6, 60, x - 2, 76), fill=COAT_DK)       # legs and boots
    d.rectangle((x + 2, 60, x + 6, 76), fill=COAT_DK)
    d.rectangle((x - 7, 74, x - 1, 77), fill=EDGE)
    d.rectangle((x + 2, 74, x + 8, 77), fill=EDGE)
    d.polygon([(x - 9, 26 + b), (x + 9, 26 + b), (x + 11, 66), (x + 3, 64), (x, 40), (x - 2, 65), (x - 11, 66)], fill=COAT)
    d.polygon([(x - 2, 28 + b), (x + 4, 28 + b), (x + 2, 60), (x, 60)], fill=COAT_DK)
    d.line((x - 7, 30 + b, x - 9, 64), fill=COAT_LT)
    d.line((x + 5, 27 + b, x - 6, 43 + b), fill=STRAP, width=2)
    d.rectangle((x - 9, 44 + b, x + 9, 46 + b), fill=STRAP)
    d.rectangle((x + 1, 44 + b, x + 3, 46 + b), fill=FLAME[1])
    d.line((x - 9, 29 + b, x - 12, 46 + b), fill=COAT_LT, width=4)      # far arm at rest
    d.rectangle((x - 14, 46 + b, x - 11, 49 + b), fill=EDGE)
    if talking:                                                           # near arm: open hand while talking
        lift = (0, 1, 3, 4, 3, 1)[i]
        d.line((x + 9, 29 + b, x + 13, 40), fill=COAT_LT, width=4)
        d.line((x + 13, 40, x + 18, 36 - lift), fill=COAT_LT, width=4)
        d.rectangle((x + 18, 33 - lift, x + 21, 36 - lift), fill=EDGE)
    else:
        d.line((x + 9, 29 + b, x + 12, 46 + b), fill=COAT, width=4)
        d.rectangle((x + 11, 46 + b, x + 14, 49 + b), fill=EDGE)
    d.polygon([(x - 9, 27 + b), (x - 8, 12 + b), (x - 2, 5 + b), (x + 5, 7 + b), (x + 9, 14 + b), (x + 9, 27 + b)], fill=COAT)   # hood
    d.line((x - 8, 13 + b, x - 2, 6 + b), fill=COAT_LT)
    d.line((x - 2, 6 + b, x + 5, 8 + b), fill=COAT_LT)
    d.polygon([(x - 3, 11 + b), (x + 4, 10 + b), (x + 8, 14 + b), (x + 8, 24 + b), (x + 4, 27 + b), (x - 3, 23 + b)], fill=EDGE)
    d.polygon([(x - 1, 20 + b), (x + 7, 20 + b), (x + 6, 25 + b), (x + 3, 26 + b), (x - 1, 23 + b)], fill=STEEL)
    d.line((x + 1, 21 + b, x + 6, 21 + b), fill=STEEL_LT)
    d.rectangle((x - 1, 12 + b, x + 7, 19 + b), fill=VISOR)
    d.line((x - 1, 12 + b, x + 7, 12 + b), fill=RIM)
    d.line((x + 7, 13 + b, x + 7, 18 + b), fill=RIM)
    for k, c in enumerate(FLAME):                                         # the flame leans and jumps
        h = (5, 3, 1)[k] + (i + k) % 2
        lean = (0, 1, 0, -1, 0, 1)[i] if k == 0 else 0
        half = (2, 1, 0)[k]
        d.polygon([(x + 3 - half, 19 + b), (x + 3 + half, 19 + b), (x + 3 + lean, 19 + b - h)], fill=c)
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    rows = [("idle", False, 7), ("talk", True, 8)]
    sheet = Image.new("RGBA", (W * FRAMES, H * len(rows)))
    for r, (_, talking, _) in enumerate(rows):
        for i in range(FRAMES):
            sheet.paste(frame(i, talking), (i * W, r * H))
    sheet.save(os.path.join(OUT, "sheet.png"))
    anims = {name: {"row": r, "frames": FRAMES, "fps": fps, "loop": True} for r, (name, _, fps) in enumerate(rows)}
    with open(os.path.join(OUT, "anims.json"), "w") as f:
        json.dump({"id": "lantern", "source": "stand-in (tools/make_lantern_placeholder.py)", "sheet": "sheet.png",
                   "cell_w": W, "cell_h": H, "anchor_x": 23, "anchor_y": FEET, "animations": anims}, f, indent=2)
        f.write("\n")


if __name__ == "__main__":
    main()
