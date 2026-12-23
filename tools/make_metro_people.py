#!/usr/bin/env python3
"""Stand-ins for the people of the flooded metro until their real sheets are
made: the Dry Concourse, and the Choir on its knees. Needs Pillow.

    python3 tools/make_metro_people.py

The people are drawn by tools/make_centre_people.py; the kneelers are drawn
here. Writes one folder each in assets/npcs/. A real sheet packed over one
(tools/pack_hero_sheets.py art_source/npcs/<id>/manifest.json) is left alone.
"""
import json
import math
import os

from PIL import Image, ImageDraw

import make_centre_people as mp
from make_centre_people import P, rgb, tone

mp.PEOPLE = {
    "metro_otta": P("2e4a7a", "2a3450", "c8c4cc", "cap", "a", cut="long", hat="2e4a7a", trim="e8c060", badge="ffd070", stoop=2, tall=-2),
    "metro_remy": P("d8883a", "4a5a6a", "4a3020", "spiky", "c", trim="6ac0a0", tall=-20),
    "metro_ives": P("5a5a7a", "3a3a50", "e8e4ec", "long", "b", cut="long", trim="6a8ae0", stoop=3),
    "metro_pell": P("6a8a5a", "3c4a44", "8a7060", "short", "d", trim="e8a040", wide=3, tall=1),
    "metro_marn": P("a85a5a", "4a3a48", "6a5a5c", "bun", "c", cut="long", trim="e8d8b8", prop="bundle"),
    "metro_folk_1": P("c89a4a", "4a4050", "3a2a2a", "bun", "b", cut="dress", trim="f0e8d8"),
    "metro_folk_2": P("6a7a9a", "3a3c50", "2a2430", "bob", "d", cut="long", trim="c86a5a", prop="scarf"),
    "metro_folk_3": P("7a5a7a", "3c3444", "b8a8a0", "short", "a", trim="d8b070", stoop=2),
    "metro_folk_4": P("5a9a8a", "34444c", "1e1a24", "spiky", "c", trim="f0d080", tall=-8),
}

W, H, FRAMES, CX, FEET = 48, 60, 8, 22, 56


def kneeler(robe, sway, i):
    """Someone kneeling in the water, hands together, half their face a mirror."""
    img = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(img)
    a = i * math.tau / FRAMES
    lean = round(math.sin(a) * sway)
    c = rgb(robe)
    d.polygon([(CX - 13, FEET), (CX - 11, FEET - 12), (CX - 7 + lean, FEET - 34), (CX + 7 + lean, FEET - 34), (CX + 10, FEET - 12), (CX + 16, FEET)], fill=c)
    d.polygon([(CX - 13, FEET), (CX - 11, FEET - 12), (CX - 7 + lean, FEET - 34), (CX - 1 + lean, FEET - 34), (CX - 3, FEET)], fill=tone(c, 0.65))
    d.line((CX + 7 + lean, FEET - 33, CX + 10, FEET - 12), fill=tone(c, 1.5))
    for x in (CX - 1, CX + 5):
        d.line((x + lean // 2, FEET - 22, x + 1, FEET - 1), fill=tone(c, 0.5))
    hx, hy = CX + 2 + lean, FEET - 48 + round(abs(math.sin(a)))
    d.ellipse((hx - 9, hy - 4, hx + 8, hy + 15), fill=c)  # the hood
    d.arc((hx - 9, hy - 4, hx + 8, hy + 15), 190, 330, fill=tone(c, 1.5))
    d.ellipse((hx - 2, hy, hx + 8, hy + 13), fill=(20, 18, 30, 255))
    d.chord((hx, hy + 1, hx + 8, hy + 12), 270, 90, fill=(214, 216, 236, 255))
    d.rectangle((hx + 1, hy + 2, hx + 3, hy + 11), fill=(150, 116, 104, 255))
    d.point((hx + 6, hy + 5), fill=(120, 80, 190, 255))
    d.line((hx + 7, hy + 3, hx + 7, hy + 8), fill=(255, 255, 255, 255))
    d.line([(CX + 4 + lean, FEET - 28), (CX + 12, FEET - 20), (CX + 13 + lean, FEET - 28)], fill=tone(c, 0.8), width=5, joint="curve")
    d.rectangle((CX + 12 + lean, FEET - 33, CX + 14 + lean, FEET - 27), fill=(184, 146, 130, 255))
    return mp.outlined(img)


KNEELERS = {"metro_kneeler_1": ("3e3460", 1.6), "metro_kneeler_2": ("4a3a58", 2.4), "metro_kneeler_3": ("343858", 1.0)}


def main():
    source = "stand-in (tools/make_metro_people.py)"
    mp.main()
    for pid in mp.PEOPLE:
        path = os.path.join(mp.ROOT, pid, "anims.json")
        with open(path) as f:
            text = f.read()
        with open(path, "w") as f:
            f.write(text.replace("stand-in (tools/make_centre_people.py)", source))
    for pid, (robe, sway) in KNEELERS.items():
        out = os.path.join(mp.ROOT, pid)
        os.makedirs(out, exist_ok=True)
        made = os.path.join(out, "anims.json")
        if os.path.exists(made) and "stand-in" not in open(made).read():
            continue
        sheet = Image.new("RGBA", (W * FRAMES, H))
        for i in range(FRAMES):
            sheet.paste(kneeler(robe, sway, i), (i * W, 0))
        sheet.save(os.path.join(out, "sheet.png"))
        with open(made, "w") as f:
            json.dump({"id": pid, "source": source, "sheet": "sheet.png", "cell_w": W, "cell_h": H, "anchor_x": CX, "anchor_y": FEET,
                       "animations": {"idle": {"row": 0, "frames": FRAMES, "fps": 5, "loop": True}}}, f, indent=2)
            f.write("\n")
    print(f"{len(KNEELERS)} kneelers")


if __name__ == "__main__":
    main()
