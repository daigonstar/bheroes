#!/usr/bin/env python3
"""Stand-ins for the people of the City Centre until their real sheets are made:
the crowd on the crossing, and everyone with something to say. Needs Pillow.

    python3 tools/make_centre_people.py

Writes one folder each in assets/npcs/. Packing a real sheet writes over it,
and this script then leaves that person alone:
    python3 tools/pack_hero_sheets.py art_source/npcs/<id>/manifest.json
Rows: idle (facing right), talk, walk, look (up at the screens), phone, sit (on a
bench; only for people with sits=True).
"""
import json
import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "npcs")
W, H, FRAMES, FEET = 56, 84, 8, 81
CX = 27
OUTLINE = (22, 20, 38, 255)
ROWS = (("idle", 7), ("talk", 8), ("walk", 11), ("look", 5), ("phone", 6))

SKIN = {"a": "f0c8ae", "b": "c98f72", "c": "8c5f4c", "d": "e2b094"}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def tone(c, k):
    return tuple(min(255, int(v * k)) for v in c[:3]) + (255,)


def limb(d, pts, c, width):
    """A two-part arm or leg with a lit front edge."""
    d.line(pts, fill=tone(c, 0.72), width=width, joint="curve")
    d.line([(x + width // 2 - 1, y) for x, y in pts], fill=c, width=1)


def person(look, pose, i):
    img = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(img)
    a = i * math.tau / FRAMES
    tall = look.get("tall", 0)
    stoop = look.get("stoop", 0)
    skin, coat, legs, hair, shoe = (rgb(look[k]) if k != "skin" else rgb(SKIN[look[k]]) for k in ("skin", "coat", "legs", "hair", "shoe"))
    walking = pose == "walk"
    bob = round(abs(math.sin(a)) * 1.4) if walking else round(0.5 + 0.5 * math.sin(a))
    sitting = pose == "sit"
    drop = 16 if sitting else 0  # a seat is 18 px off the ground
    hip = 45 - tall // 2 + drop
    neck = 22 - tall + stoop + bob + drop
    lean = stoop // 2 + (1 if walking else 0)

    # Legs: the far one first.
    for side in (1, 0):
        if walking:
            s = math.sin(a + side * math.pi)
            lift = max(0.0, math.cos(a + side * math.pi)) * 4
            foot = (CX + s * 9, FEET - 3 - lift)
            knee = (CX + s * 5 + 2, (hip + FEET) / 2 - lift * 0.4)
        elif sitting:
            foot = (CX + (13 if side == 0 else 9), FEET - 3)
            knee = (CX + (13 if side == 0 else 10), hip + 2)
        else:
            foot = (CX + (4 if side == 0 else -4), FEET - 3)
            knee = (CX + (3 if side == 0 else -3), (hip + FEET) / 2)
        c = legs if side == 0 else tone(legs, 0.7)
        limb(d, [(CX + (2 if side == 0 else -2), hip), knee, foot], c, 5)
        d.rectangle((foot[0] - 3, FEET - 4 - (FEET - 3 - foot[1]), foot[0] + 4, foot[1] + 2), fill=shoe if side == 0 else tone(shoe, 0.7))

    hem = {"short": hip + 3, "long": hip + 17, "dress": hip + 21, "suit": hip + 5}[look["cut"]]
    if sitting:  # a long coat or a dress lies over the knees
        if look["cut"] in ("long", "dress"):
            d.polygon([(CX - 4, hip - 4), (CX + 16, hip - 1), (CX + 17, hip + 13), (CX + 8, hip + 13), (CX - 4, hip + 5)], fill=coat)
            d.line((CX + 2, hip - 3, CX + 16, hip - 1), fill=tone(coat, 1.3))
        hem = hip + 5
    top_x = CX + lean
    sway = round(math.sin(a) * 1.5) if walking else 0
    half = 8 + look.get("wide", 0)

    def arm(near):
        c = coat if near else tone(coat, 0.7)
        sx = top_x + (5 if near else -5)
        if pose == "phone" or (pose == "talk" and near):
            up = 0 if pose == "phone" else (0, 1, 2, 3, 3, 2, 1, 0)[i]
            hand = (sx + 9, neck + 14 - up)
            limb(d, [(sx, neck + 5), (sx + 1, neck + 15), hand], c, 5)
        elif sitting:  # hands folded in the lap
            hand = (CX + 9, hip - 4)
            limb(d, [(sx, neck + 5), (sx - 1, neck + 14), hand], c, 5)
        elif walking:
            s = math.sin(a + (math.pi if near else 0.0))
            hand = (sx + s * 8, hip + 1 - abs(s) * 2)
            limb(d, [(sx, neck + 5), (sx + s * 3 - 1, neck + 14), hand], c, 5)
        else:
            hand = (sx + 1, hip + 2)
            limb(d, [(sx, neck + 5), (sx + (1 if near else -1), neck + 14), hand], c, 5)
        d.rectangle((hand[0] - 1, hand[1] - 1, hand[0] + 2, hand[1] + 2), fill=skin if near else tone(skin, 0.75))
        return hand

    arm(False)
    d.polygon([(top_x - half, neck + 4), (top_x - 3, neck), (top_x + 4, neck), (top_x + half, neck + 4),
               (CX + half + (3 if hem > hip + 8 else 0) + sway, hem), (CX - half - (3 if hem > hip + 8 else 0) + sway, hem)], fill=coat)
    d.polygon([(top_x - half, neck + 4), (top_x - 3, neck), (CX - 2, hem), (CX - half - (3 if hem > hip + 8 else 0) + sway, hem)], fill=tone(coat, 0.74))
    d.line((top_x + half - 1, neck + 5, CX + half - 1, hip), fill=tone(coat, 1.3))
    inner = rgb(look.get("inner", "e8e8f0"))
    if look["cut"] == "suit":
        d.polygon([(top_x, neck), (top_x + 5, neck), (top_x + 3, neck + 10)], fill=inner)
        d.line((top_x + 3, neck + 2, top_x + 3, neck + 9), fill=rgb(look.get("trim", "b84a5a")))
    elif look["cut"] == "dress":
        d.rectangle((CX - half + 1, hip - 9, CX + half - 1, hip - 4), fill=rgb(look.get("trim", "b84a5a")))
        d.line((top_x - 1, neck + 1, top_x + 4, neck + 8), fill=inner)
    else:
        d.line((top_x + 3, neck + 1, CX + 3, hem - 1), fill=tone(coat, 0.55))
        d.rectangle((top_x - 4, neck - 1, top_x + 5, neck + 2), fill=rgb(look.get("trim", look["coat"])))
    if look.get("badge"):
        d.rectangle((top_x + 4, neck + 8, top_x + 6, neck + 10), fill=rgb(look["badge"]))

    # Head: 13 px tall. "look" tips it back.
    back = 2 if pose == "look" else 0
    down = 1 if pose == "phone" else 0
    hx, hy = top_x + 1 + stoop // 3 - back, neck - 14 + down
    d.rectangle((top_x - 1, neck - 3, top_x + 3, neck + 1), fill=tone(skin, 0.7))
    d.rounded_rectangle((hx - 6, hy, hx + 6, hy + 13), 4, fill=skin)
    d.rectangle((hx - 6, hy + 3, hx - 2, hy + 11), fill=tone(skin, 0.8))
    eye = hy + (5 if pose == "look" else 7)
    d.rectangle((hx + 3 + (back > 0), eye, hx + 4 + (back > 0), eye + 1), fill=OUTLINE)
    d.point((hx + 7, eye + 2), fill=skin)
    if pose == "talk" and i % 4 < 2:
        d.rectangle((hx + 3, hy + 11, hx + 5, hy + 11), fill=(120, 50, 60, 255))
    style = look["style"]
    hi = tone(hair, 1.45)
    d.pieslice((hx - 8, hy - 4, hx + 7, hy + 12), 175, 350, fill=hair)
    d.rectangle((hx - 8, hy + 2, hx - 4, hy + 8), fill=hair)
    d.arc((hx - 6, hy - 3, hx + 5, hy + 9), 215, 300, fill=hi)
    if style == "long":
        d.polygon([(hx - 8, hy + 4), (hx - 3, hy + 4), (hx - 4, neck + 12), (hx - 9 - sway, neck + 11)], fill=hair)
    elif style == "bun":
        d.ellipse((hx - 12, hy - 3, hx - 5, hy + 4), fill=hair)
        d.arc((hx - 12, hy - 3, hx - 5, hy + 4), 200, 300, fill=hi)
    elif style == "spiky":
        for k in range(4):
            d.polygon([(hx - 8 + k * 4, hy + 2), (hx - 9 + k * 4, hy - 7 + k % 2), (hx - 3 + k * 4, hy)], fill=hair)
    elif style == "cap":
        d.pieslice((hx - 8, hy - 4, hx + 7, hy + 9), 180, 360, fill=rgb(look["hat"]))
        d.rectangle((hx - 8, hy + 1, hx + 11, hy + 3), fill=tone(rgb(look["hat"]), 0.7))
    elif style == "bob":
        d.rectangle((hx - 8, hy + 3, hx - 3, hy + 12), fill=hair)
        d.rectangle((hx - 2, hy + 1, hx + 6, hy + 3), fill=hair)
    elif style == "helmet":
        d.rounded_rectangle((hx - 8, hy - 4, hx + 8, hy + 14), 5, fill=rgb(look["hat"]))
        d.rectangle((hx, hy + 4, hx + 8, hy + 8), fill=rgb("5fd0ff"))

    hand = arm(True)
    if pose == "phone":
        d.rectangle((hand[0] + 1, hand[1] - 5, hand[0] + 3, hand[1]), fill=(30, 30, 50, 255))
        d.line((hand[0], hand[1] - 4, hand[0], hand[1] - 1), fill=rgb("bfe8ff"))
        d.point((hx + 6, hy + 8), fill=rgb("dff4ff"))
    prop = look.get("prop")
    if prop == "bag":
        d.rectangle((CX - 13, hip - 4, CX - 5, hip + 6), fill=rgb(look.get("trim", "c84a6a")), outline=OUTLINE)
        d.line((CX - 9, hip - 4, top_x - 2, neck + 3), fill=tone(rgb(look.get("trim", "c84a6a")), 0.6))
    elif prop == "scarf":
        d.rectangle((top_x - 6, neck - 2, top_x + 6, neck + 3), fill=rgb(look["trim"]))
        d.rectangle((top_x - 6, neck + 3, top_x - 3, neck + 14), fill=tone(rgb(look["trim"]), 0.8))
    elif prop == "guitar":
        d.line((CX - 12, hip + 10, CX + 6, neck - 12), fill=rgb("5a3a2e"), width=3)
        d.ellipse((CX - 17, hip - 4, CX - 5, hip + 10), fill=rgb(look["trim"]), outline=OUTLINE)
    elif prop == "cane":
        d.line((hand[0] + 2, hand[1], hand[0] + 5, FEET), fill=rgb("8a6248"), width=2)
    elif prop == "bundle":
        d.rectangle((hand[0] - 3, hand[1] - 3, hand[0] + 7, hand[1] + 5), fill=rgb(look["trim"]), outline=OUTLINE)
    return outlined(img)


def outlined(img):
    """A dark edge one pixel wide, so people read against bright shop windows."""
    a = img.getchannel("A").point(lambda v: 255 if v > 127 else 0)
    edge = Image.new("L", img.size)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        edge.paste(255, (dx, dy), a)
    out = Image.new("RGBA", img.size)
    out.paste(OUTLINE, (0, 0), edge)
    body = img.copy()
    body.putalpha(a)
    out.paste(body, (0, 0), a)
    return out


def P(coat, legs, hair, style, skin="a", cut="short", shoe="2a2838", **more):
    return dict(coat=coat, legs=legs, hair=hair, style=style, skin=skin, cut=cut, shoe=shoe, **more)


PEOPLE = {
    # The crossing. The Crowd node picks from every folder that starts with centre_crowd_.
    "centre_crowd_01": P("c8506e", "3a3a5c", "2c2438", "long", prop="bag", trim="f0e0c8"),
    "centre_crowd_02": P("3a4c7c", "2c3048", "1e1c2c", "short", cut="suit", trim="d8a84a", tall=2),
    "centre_crowd_03": P("e8dcc8", "7a5a4a", "8a5a3a", "bob", "d", cut="long", trim="b84a5a", prop="scarf"),
    "centre_crowd_04": P("4a9a9c", "2a3a4c", "14141e", "spiky", "b", trim="f0f0f8"),
    "centre_crowd_05": P("7a5ab4", "2e2a48", "d8b0e8", "bob", trim="ffd070", prop="bag"),
    "centre_crowd_06": P("56586e", "34364a", "b8b8c4", "short", "a", cut="long", trim="7a8ab8", prop="cane", stoop=3),
    "centre_crowd_07": P("e09a4a", "4a5a8a", "3a2a22", "cap", "c", hat="e8e8f4", trim="ffffff"),
    "centre_crowd_08": P("f0f0f8", "3c3c58", "5a3428", "long", "b", cut="long", trim="5fa8e0"),
    "centre_crowd_09": P("2e3a34", "50483c", "2a2020", "short", "d", trim="8ab870", wide=1),
    "centre_crowd_10": P("d86ab0", "e8e0f0", "f0d070", "bun", cut="dress", trim="fff0f8", tall=-2),
    "centre_crowd_11": P("38385a", "26263a", "4a4a5a", "short", "c", cut="suit", trim="5fd0ff", wide=1, tall=1),
    "centre_crowd_12": P("8ab0d8", "3a4468", "1c1a28", "bob", "a", trim="ffffff", tall=-6),
    # People with something to say.
    "centre_chiyo": P("6a5a84", "4a4060", "c8c6d2", "bun", "a", cut="dress", trim="d8b87a", inner="f0e8dc", stoop=2, tall=-4, sits=True),
    # The memory of the Kurogane garden, when Sakura was about eight.
    "centre_chiyo_young": P("6a5a84", "4a4060", "2a2232", "bun", "a", cut="dress", trim="d8b87a", inner="f0e8dc", tall=-3),
    "centre_sakura_child": P("f0eef8", "5a3050", "3a2430", "bob", "a", cut="short", trim="c84a78", tall=-22),
    "centre_rei": P("e0b43c", "343450", "241e30", "bob", "b", trim="f0f0f8", prop="bundle", tall=-2),
    "centre_juno": P("28243c", "4a2a48", "ff5f8a", "spiky", "d", trim="4fc8e8", prop="guitar"),
    "centre_miki": P("4a6ae0", "2c2c48", "7af0ff", "bun", "a", trim="ffe08a", badge="ffffff"),
    "centre_arisugawa": P("2e2440", "241e34", "9a9aac", "short", "a", cut="suit", trim="d8a860", tall=2),
    "centre_haruto": P("4c6478", "3a3c4c", "3a3034", "short", "d", cut="long", trim="e08a5a", prop="scarf"),
    "centre_receptionist": P("eef6fc", "8ab0cc", "4a342c", "bun", "a", cut="long", trim="5fd0ff", badge="2a6ab0"),
    "centre_guard": P("dce6f2", "56648a", "2a2a3a", "helmet", hat="eef4fc", trim="5fd0ff", badge="2a6ab0", tall=3, wide=2),
    "centre_joss": P("c87a3a", "4a4c60", "5a4034", "short", "c", trim="8a90a8", wide=2, tall=2),
    "centre_broker": P("6a4a3a", "3a3240", "e0dcd8", "cap", "d", hat="4a6a5a", trim="d8b060", wide=1),
    "centre_guest": P("a83a5a", "a83a5a", "1c1824", "bun", "c", cut="dress", trim="ffd890"),
    "centre_waiter": P("f4f4fa", "20202e", "2a2430", "short", "b", cut="suit", trim="1c1c28"),
    # Behind the scenes: the Interchange, the night market and the studio.
    "centre_nozomi": P("e8a03c", "4a3a5a", "2a2030", "bob", "b", trim="fff0d0", tall=-20, prop="scarf"),
    "centre_nozomi_gran": P("5a6a5e", "46424e", "d8d4d8", "bun", "b", cut="long", trim="e8a03c", stoop=4, tall=-6),
    "centre_kit": P("2e4a44", "2a2a3e", "9affc0", "spiky", "c", trim="6affa8", badge="ffffff"),
    "centre_stall_1": P("7a3a34", "3a3240", "2a2222", "cap", "d", hat="d8b060", trim="f0e0c8", wide=1),
    "centre_stall_2": P("3e4a7a", "343048", "c0b8c8", "bun", "a", cut="long", trim="ff9a6a"),
}


def main():
    for pid, look in PEOPLE.items():
        out = os.path.join(ROOT, pid)
        os.makedirs(out, exist_ok=True)
        made = os.path.join(out, "anims.json")
        if os.path.exists(made) and "stand-in" not in open(made).read():
            continue  # a real sheet has been packed here: leave it alone
        rows = ROWS + ((("sit", 5),) if look.get("sits") else ())
        sheet = Image.new("RGBA", (W * FRAMES, H * len(rows)))
        for r, (pose, _) in enumerate(rows):
            for i in range(FRAMES):
                sheet.paste(person(look, pose, i), (i * W, r * H))
        sheet.save(os.path.join(out, "sheet.png"))
        anims = {name: {"row": r, "frames": FRAMES, "fps": fps, "loop": True} for r, (name, fps) in enumerate(rows)}
        if "walk" in anims:
            anims["walk"]["speed"] = 50  # px/s its feet go back at, so SpriteSheet.keep_step can match it
        with open(os.path.join(out, "anims.json"), "w") as f:
            json.dump({"id": pid, "source": "stand-in (tools/make_centre_people.py)", "sheet": "sheet.png",
                       "cell_w": W, "cell_h": H, "anchor_x": CX, "anchor_y": FEET, "animations": anims}, f, indent=2)
            f.write("\n")
    print(f"{len(PEOPLE)} people in assets/npcs")


if __name__ == "__main__":
    main()
