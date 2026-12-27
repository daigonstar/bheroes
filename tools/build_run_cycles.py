#!/usr/bin/env python3
"""Build a proper left-right run for a hero out of their own painted art.

The image model draws a "10-frame run" as four poses repeated two and a half
times, all from the same step: one leg always leads, the planted foot jumps back
and forth, and the loop hitches when it restarts. This script cuts ONE painted run
frame into parts (legs, body, arms, scarf and coat), then moves those parts through
a real run: twelve frames, both legs, with the planted foot sliding back at
one steady speed so it can stay locked to the ground.

The painting itself is only read. The result is a new sheet beside it,
<hero>_01b_run.png, which tools/pack_hero_sheets.py packs like any other.

Usage:
    python3 tools/build_run_cycles.py [renji sakura kuro ignis_rival]
    python3 tools/pack_hero_sheets.py art_source/heroes/renji/manifest.json   (and so on)

It prints the fps that locks the feet to the ground at the hero's run_speed. Put
that number in the manifest if you change the speed or the stride.
Needs Pillow and numpy.

Every position below is in pixels of the cut-out frame ("crop"), x to the right and
y down. The three heroes were painted on the same pose, so they share one rig
(DEFAULT) and only differ where their clothes do. Ignis has their own.
"""

import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

from pack_hero_sheets import head_height, touch_up

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

FRAMES = 12
CELL = (440, 400)  # one frame on the finished sheet
ORIGIN = (75, 45)  # where the crop's corner goes in that cell
OUTLINE = (38, 20, 28, 255)

# The stride. A leg's cycle runs from 0 to 1; its foot is down from 0 to DUTY.
DUTY = 0.28
START = 4.3  # begin just after the near leg's push, which is how idle_to_run ends. The .3 puts
# a frame right on the push itself, when the back leg is straightest
BOB = 9.0
LEAN = 5.0  # degrees the body tips into the run, on top of the painted pose
PUSH = 62  # how far the heel has come up when the toes leave the ground

# While the foot is in the air: (moment, ankle x from the hip, ankle height, toes down).
# Heights and distances are for the three heroes; a rig's "size" stretches them.
SWING = [
    (0.36, -92, 60, 84),
    (0.46, -78, 88, 96),
    (0.58, -30, 94, 68),
    (0.70, 18, 80, 34),
    (0.82, 37, 54, 8),
    (0.92, 29, 28, -4),
]


HEROES = {
    "renji": {},
    # Ignis was painted bigger, with bare arms and no sword.
    "ignis_rival": {
        "folder": "art_source/enemies/ignis_rival", "from": "ignis_rival_01.png",
        "speed": 120.0,  # walk_speed in scenes/enemies/ignis_rival.tscn
        "size": 1.15, "stride": 122, "foot_front": 37,
        "zoom": 1.265, "crop": (10, 373, 300, 713), "idle": (0, 0, 245, 358), "body_x": 170, "ground": 326,
        "hip": (152, 186), "far_hip": (160, 184), "knee": (200, 232), "ankle": (222, 295),
        "shoulder": (143, 80), "far_shoulder": (228, 112), "foot_tilt": 27, "ball": (28, 24),
        "loose_top": True, "hip_size": 30, "arm_swing": 15, "shoulder_from": 130, "scarf": False, "tail_from": 150,
        "blade": None,
        "arm": [(36, 170), (36, 125), (66, 70), (80, 60), (138, 56), (150, 62), (158, 80), (156, 97), (146, 102), (104,
                104), (92, 108), (83, 136), (83, 170)],
        "far_arm": [(234, 100), (241, 97), (250, 92), (290, 88), (290, 170), (240, 170), (220, 146), (221, 132), (229,
                    118)],
        "far_arm_root": [(212, 108), (236, 98), (236, 146), (212, 134)],
        "thigh": [(116, 180), (150, 178), (172, 181), (184, 193), (194, 201), (205, 210), (212, 220), (214, 232), (210,
                  243), (194, 248), (172, 242), (150, 226), (119, 203)],
        "shin": [(166, 238), (180, 222), (212, 212), (219, 225), (235, 250), (233, 263), (226, 271), (237, 292), (226,
                 306), (212, 304), (200, 289), (184, 289), (173, 276), (167, 250)],
        "foot": [(207, 294), (222, 284), (238, 291), (254, 292), (270, 284), (282, 288), (282, 332), (207, 332)],
        "leg": [(108, 184), (108, 172), (122, 169), (123, 190), (131, 192), (143, 201), (153, 197), (165, 186), (181,
                189), (188, 197), (194, 200), (290, 215), (290, 340), (108, 340)],
        "rear_leg": [(0, 190), (60, 190), (104, 200), (108, 184), (108, 172), (122, 169), (123, 190), (155, 228), (125,
                     262), (0, 262)],
    },
    "kuro": {"stride": 110, "foot_front": 34},
    "sakura": {
        "skirt": True,
        "stride": 110,
        "foot_front": 34,
        "arm": [(44, 90), (60, 88), (78, 98), (80, 70), (96, 66), (128, 64), (128, 100), (112, 112),
                (92, 120), (97, 134), (88, 151), (72, 150), (60, 128)],
        "far_arm": [(221, 88), (262, 88), (262, 160), (216, 160), (203, 121), (206, 98), (213, 91)],
        "far_arm_root": [(214, 88), (225, 88), (225, 130), (203, 124), (194, 112), (196, 96)],
        "thigh": [(140, 190), (152, 178), (172, 172), (184, 176), (196, 190), (203, 200), (200, 216), (178, 212), (150, 200)],
        # Everything under the hem
        "leg": [(140, 189), (150, 181), (161, 174), (172, 171), (181, 171), (210, 185), (210, 290), (140, 290)],
        "rear_leg": [(30, 180), (62, 180), (106, 190), (112, 185), (122, 185), (140, 190), (150, 205), (125, 230), (30, 230)],
    },
}
DEFAULT = {
    "crop": (0, 630, 260, 920),  # where the first run frame sits on the locomotion sheet
    "idle": (0, 0, 276, 314),  # the first idle frame, copied along so the packer can measure scale
    "body_x": 160,  # the body's middle; the packer puts this on the hero's position
    "ground": 284,
    "size": 1.0,
    "zoom": 1.0,  # enlarge the painting this much first
    # Joints
    "hip": (150, 162),
    "far_hip": (157, 160),
    "knee": (190, 203),
    "ankle": (207, 260),
    "shoulder": (138, 80),
    "far_shoulder": (209, 90),
    "foot_tilt": 29,  # how far the toes point up in the painting, in degrees
    "ball": (24, 21),  # ball of a flat foot, measured from the ankle
    "hip_size": 24,
    "arm_swing": 6,  # degrees; more would wave the sword about
    "shoulder_from": 112,  # right of this the body keeps its own copy of the shoulder, under the arm
    "scarf": True,  # a scarf or ponytail streams behind the head
    "tail_from": 138,  # below this the coat tail starts to stream
    "stride": 106,  # how far the planted foot travels back under the body
    "foot_front": 32,  # where the ball of the foot lands, ahead of the hip
    "skirt": False,
    "loose_top": False,
    "arm": [(44, 90), (60, 88), (78, 98), (80, 84), (96, 74), (122, 68), (126, 100), (112, 104),
            (92, 120), (97, 134), (88, 151), (72, 150), (60, 128)],
    "far_arm": [(217, 70), (262, 90), (262, 150), (222, 146), (205, 119), (209, 95)],
    "far_arm_root": [(205, 74), (220, 74), (220, 130), (203, 118), (196, 104)],
    "thigh": [(126, 160), (150, 152), (172, 158), (186, 178), (200, 193), (201, 214), (178, 214), (150, 200), (134, 188)],
    "shin": [(174, 204), (180, 191), (190, 188), (201, 191), (203, 210), (218, 256), (213, 266), (199, 266), (186, 246), (173, 226)],
    "foot": [(197, 252), (216, 250), (248, 248), (248, 288), (197, 288)],
    "blade": [(83, 147), (93, 138), (112, 159), (132, 181), (152, 200), (172, 222), (194, 240),
              (194, 246), (174, 244), (158, 234), (138, 212), (118, 190), (98, 166)],
    # Both legs, up to the belt and the edge of the coat
    "leg": [(119, 174), (124, 162), (132, 155), (150, 152), (172, 155), (180, 172), (210, 185), (210, 290), (119, 290)],
    "rear_leg": [(30, 180), (62, 180), (108, 192), (116, 184), (124, 172), (150, 200), (125, 230), (30, 230)],
}


def polygon(points, size) -> np.ndarray:
    im = Image.new("L", size)
    ImageDraw.Draw(im).polygon(points, fill=255)
    return np.array(im) > 0


def circle(centre, radius, size) -> np.ndarray:
    x, y = centre
    im = Image.new("L", size)
    ImageDraw.Draw(im).ellipse([x - radius, y - radius, x + radius, y + radius], fill=255)
    return np.array(im) > 0


def widen(mask: np.ndarray, by: int) -> np.ndarray:
    for _ in range(by):
        mask = mask | np.roll(mask, 1, 0) | np.roll(mask, -1, 0) | np.roll(mask, 1, 1) | np.roll(mask, -1, 1)
    return mask


def keep(art: np.ndarray, mask: np.ndarray) -> np.ndarray:
    out = art.copy()
    out[~mask] = 0
    return out


def grow_into(art: np.ndarray, hole: np.ndarray, sources: np.ndarray) -> np.ndarray:
    """Fill `hole` with the nearest pixels of `sources`, spreading inwards ring by ring."""
    out, known, todo = art.copy(), sources & ~hole, hole.copy()
    while todo.any():
        before = todo.sum()
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            near = np.roll(known, (dy, dx), (0, 1)) & todo
            out[near] = np.roll(out, (dy, dx), (0, 1))[near]
            known |= near
            todo &= ~near
        if todo.sum() == before:
            break
    return out


def premultiplied(art: np.ndarray) -> Image.Image:
    a = art.astype(np.uint16)
    a[..., :3] = a[..., :3] * a[..., 3:] // 255
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def cut_parts(art: np.ndarray, rig: dict) -> dict:
    """Cut the frame into parts. Neighbours overlap a little, so no gap opens when they turn."""
    size = (art.shape[1], art.shape[0])
    shape = lambda points: polygon(points, size)
    disc = lambda centre, radius: circle(centre, radius, size)
    solid = art[..., 3] > 128
    art = keep(art, solid)
    art[..., 3][solid] = 255
    blade = shape(rig["blade"]) if rig["blade"] else np.zeros_like(solid)
    arm = shape(rig["arm"]) | blade
    # What the sword covers is guessed from what's beside it.
    dull = np.ones_like(solid)
    dull[205:] = art[205:, :, :3].max(-1) < 100  # not the bright trim beside the calf
    bare = grow_into(art, widen(blade, 3), dull)

    shoulder = np.zeros_like(solid)
    shoulder[:, rig["shoulder_from"]:] = True  # the body keeps its own copy of the shoulder under the arm
    body = (~arm | shoulder | blade) & ~shape(rig["far_arm"]) & ~shape(rig["rear_leg"]) & ~shape(rig["leg"])
    body[205:] = False
    body[85:130, :85] = False  # crumbs of outline round the sword's grip
    # Low down there's only leg behind the sword, and the legs are drawn on their own.
    under = widen(blade, 3)
    under[:178 if rig["skirt"] else 166] = False
    under[:, :100 if rig["skirt"] else 112] = False
    body &= ~under
    far_arm = shape(rig["far_arm"])
    root = shape(rig["far_arm_root"]) & ~far_arm
    far_arm_art = grow_into(bare, root, far_arm & solid)
    thigh = shape(rig["thigh"])
    if rig["skirt"]:
        # Skin carries on up under the skirt, so the thigh has a top.
        skin = thigh & (bare[..., 0] > 150) & (bare[..., 1] > 90) & (bare[..., 3] > 0)
        cap = disc(rig["hip"], 18) | shape([(138, 172), (160, 148), (180, 172), (150, 196)])
        above_knee = np.zeros_like(solid)
        above_knee[:, :178] = True
        redo = (cap | (thigh & above_knee)) & ~skin
        thigh_art = grow_into(keep(bare, thigh), redo, skin)
        thigh |= cap
        # The new edge needs the same dark outline as the rest of the drawing.
        edge = thigh & widen(~thigh, 2) & above_knee
        thigh_art[edge] = OUTLINE
        pelvis = np.zeros_like(bare)
    else:
        thigh |= disc(rig["hip"], rig["hip_size"])
        thigh_art = bare
        if rig["loose_top"]:  # a tunic hangs over the hips: carry the trousers on up underneath it
            legs = shape(rig["leg"]) & thigh & (bare[..., 3] > 0) & ~(bare[..., 0] > bare[..., 2] * 1.6)
            legs &= ~widen(~shape(rig["leg"]), 3)
            thigh_art = grow_into(bare, thigh & ~legs & (np.mgrid[0:size[1], 0:size[0]][0] < rig["hip"][1] + 14), legs)
        sash = shape(rig["leg"]) & (bare[..., 0] > 90) & (bare[..., 0] > bare[..., 2] * 1.6)
        sash[160:] = False
        if not rig["loose_top"] and sash.any():  # the end of Kuro's red sash would swing round with the leg
            sash = widen(sash, 2) & shape(rig["leg"])
            thigh_art = grow_into(bare, sash, shape([(150, 158), (178, 160), (185, 180), (150, 180)]))
        pelvis = keep(thigh_art, shape(rig["leg"]) & disc(rig["hip"], rig["hip_size"] + 3))
    return {
        "arm": keep(art, arm),
        "far_arm": keep(far_arm_art, far_arm | root),
        "torso": keep(bare, body), "pelvis": pelvis,
        "thigh": keep(thigh_art, thigh), "shin": keep(bare, shape(rig["shin"])), "foot": keep(bare, shape(rig["foot"])),
    }


def place(part: Image.Image, pivot, to, degrees: float) -> Image.Image:
    """Turn a part clockwise about `pivot` and put that point at `to`."""
    t = math.radians(degrees)
    c, s = math.cos(t), math.sin(t)
    tx, ty = to[0] + ORIGIN[0], to[1] + ORIGIN[1]
    # PIL wants the way back: from the finished picture to the part.
    m = (c, s, pivot[0] - c * tx - s * ty, -s, c, pivot[1] + s * tx - c * ty)
    out = np.array(part.transform(CELL, Image.Transform.AFFINE, m, Image.Resampling.BICUBIC), np.uint16)
    # PIL hands back plain colours, and over() wants them multiplied, or cut edges show up as bright lines.
    out[..., :3] = out[..., :3] * out[..., 3:] // 255
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def smooth_path(keys, p: float):
    """Catmull-Rom through (moment, values...) keys."""
    i = max(k for k in range(1, len(keys) - 2) if keys[k][0] <= p + 1e-9)
    p0, p1, p2, p3 = (np.array(keys[k], float) for k in range(i - 1, i + 3))
    u = (p - p1[0]) / (p2[0] - p1[0])
    m1 = (p2 - p0) / (p2[0] - p0[0]) * (p2[0] - p1[0])
    m2 = (p3 - p1) / (p3[0] - p1[0]) * (p2[0] - p1[0])
    v = (2 * u**3 - 3 * u**2 + 1) * p1 + (u**3 - 2 * u**2 + u) * m1 + (3 * u**2 - 2 * u**3) * p2 + (u**3 - u**2) * m2
    return v[1:]


def planted(p: float, rig: dict):
    """Ankle x from the hip, ankle height and toe angle while the foot is down."""
    u = p / DUTY
    ball_x = rig["foot_front"] - rig["stride"] * u
    toes = PUSH * max(0.0, (u - 0.35) / 0.65) ** 1.4 if u > 0.35 else 0.0
    t = math.radians(toes)
    dx = rig["ball"][0] * math.cos(t) - rig["ball"][1] * math.sin(t)
    dy = rig["ball"][0] * math.sin(t) + rig["ball"][1] * math.cos(t) + 4 * math.sin(t)  # the toe cap is thick
    return ball_x - dx, dy, toes


def foot_at(p: float, rig: dict):
    p %= 1.0
    if p <= DUTY:
        return planted(p, rig)
    k = rig["size"]
    swing = [(when, x * k, height * k, toes) for when, x, height, toes in SWING]
    end, start = planted(DUTY, rig), planted(0.0, rig)
    keys = [(DUTY - 0.05, *planted(DUTY - 0.05, rig)), (DUTY, *end), *swing, (1.0, *start), (1.05, *planted(0.05, rig))]
    return smooth_path(keys, p)


def bend(a, b, first: float, second: float):
    """The knee between hip `a` and ankle `b`, always bending forwards."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    d = min(math.hypot(dx, dy), first + second - 0.5)
    along = math.atan2(dy, dx)
    inner = math.acos(max(-1.0, min(1.0, (first**2 + d**2 - second**2) / (2 * first * d))))
    return a[0] + first * math.cos(along - inner), a[1] + first * math.sin(along - inner)


def angle(a, b) -> float:
    return math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))


def draw_leg(cell: Image.Image, parts, rig, p: float, hip, bob: float, shade: float):
    near_hip, knee_joint, ankle_joint = rig["hip"], rig["knee"], rig["ankle"]
    x, height, toes = foot_at(p, rig)
    top = (hip[0], hip[1] + bob)
    ankle = (near_hip[0] + x + (hip[0] - near_hip[0]), rig["ground"] - height)
    knee = bend(top, ankle, math.dist(near_hip, knee_joint), math.dist(knee_joint, ankle_joint))
    pieces = [
        place(parts["foot"], ankle_joint, ankle, toes + rig["foot_tilt"]),
        place(parts["thigh"], near_hip, top, angle(top, knee) - angle(near_hip, knee_joint)),
        place(parts["shin"], knee_joint, knee, angle(knee, ankle) - angle(knee_joint, ankle_joint)),
    ]
    for piece in pieces:
        if shade < 1.0:
            # A touch bluer as well as darker, or bare skin turns khaki.
            piece = Image.merge("RGBA", [c.point(lambda v, k=k: int(v * k)) for c, k in
                                         zip(piece.split(), (shade, shade * 0.95, shade * 1.06, 1.0))])
        over(cell, piece)


def over(cell: Image.Image, piece: Image.Image):
    """Lay a premultiplied picture over another."""
    a = np.asarray(piece, np.uint16)
    b = np.asarray(cell, np.uint16)
    cell.paste(Image.fromarray(np.minimum(255, a + b * (255 - a[..., 3:]) // 255).astype(np.uint8), "RGBA"))


def ripple(art: Image.Image, rig: dict, p: float) -> Image.Image:
    """Let the scarf or hair and the coat tail stream: the further back, the more they move."""
    a = np.array(art)
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(float)
    wave = lambda length, late: np.sin(2 * math.pi * (2 * p + x / length + late))
    scarf = np.clip((172 - x) / 90, 0, 1) * np.clip((66 - y) / 8, 0, 1) * 5.0 * wave(95, 0.0) * rig["scarf"]
    coat = np.clip((132 - x) / 100, 0, 1) * np.clip((y - rig["tail_from"]) / 26, 0, 1) * 7.0 * wave(150, 0.35)
    sy = np.clip(np.rint(y + scarf + coat), 0, h - 1).astype(int)
    return Image.fromarray(a[sy, x.astype(int)], "RGBA")


def build(hero: str):
    rig = {**DEFAULT, **HEROES[hero]}
    hip, shoulder, far_shoulder = rig["hip"], rig["shoulder"], rig["far_shoulder"]
    folder = os.path.join(ROOT, rig.get("folder", f"art_source/heroes/{hero}"))
    name = rig.get("from", f"{hero}_01_locomotion.png")
    painting = Image.open(os.path.join(folder, name)).convert("RGBA")
    with open(os.path.join(folder, "manifest.json")) as fh:
        man = json.load(fh)
    # The same corrections the packer makes (eye colours, Kuro's crimson blade).
    painting, _ = touch_up(painting, next(s for s in man["sheets"] if s["file"] == name))
    if rig["zoom"] != 1.0:  # painted smaller than the rig's points were measured on
        painting = painting.resize([round(v * rig["zoom"]) for v in painting.size], Image.Resampling.BICUBIC)
    parts = {k: premultiplied(v) for k, v in cut_parts(np.array(painting.crop(rig["crop"])), rig).items()}

    sheet = Image.new("RGBA", (CELL[0] * FRAMES, 400 + CELL[1]))
    sheet.paste(painting.crop(rig["idle"]), (0, 0))
    for f in range(FRAMES):
        p = (f + START) / FRAMES
        # Sinks as a foot lands, then the push drives the body up into the air.
        bob = BOB * rig["size"] * math.cos(4 * math.pi * (p - 0.12))
        swing = math.cos(2 * math.pi * (p - 0.02))  # 1 when the near leg reaches forward
        lean = LEAN + 1.5 * math.cos(4 * math.pi * (p - 0.12))
        cell = Image.new("RGBA", CELL)

        def on_body(point):
            t = math.radians(lean)
            dx, dy = point[0] - hip[0], point[1] - hip[1]
            return hip[0] + dx * math.cos(t) - dy * math.sin(t), hip[1] + bob + dx * math.sin(t) + dy * math.cos(t)

        over(cell, place(parts["far_arm"], far_shoulder, on_body(far_shoulder), lean - 4 - 17 * swing))
        draw_leg(cell, parts, rig, p + 0.5, rig["far_hip"], bob, 0.68)
        over(cell, place(ripple(parts["pelvis"], rig, p), hip, on_body(hip), lean))
        draw_leg(cell, parts, rig, p, hip, bob, 1.0)
        over(cell, place(ripple(parts["torso"], rig, p), hip, on_body(hip), lean))
        over(cell, place(parts["arm"], shoulder, on_body(shoulder), lean + 1 + rig["arm_swing"] * swing))

        out = np.array(cell).astype(np.uint16)
        a = np.maximum(out[..., 3:], 1)
        out[..., :3] = np.minimum(255, out[..., :3] * 255 // a)
        out[out[..., 3] <= 128] = 0
        out[..., 3][out[..., 3] > 0] = 255
        sheet.paste(Image.fromarray(out.astype(np.uint8), "RGBA"), (f * CELL[0], 400))
    path = os.path.join(folder, f"{hero}_01b_run.png")
    sheet.save(path)
    # How fast to play it so the planted foot keeps up with the ground.
    idle = painting.crop(rig["idle"])
    game_px = man["height"] / head_height(idle.crop(idle.getchannel("A").point(lambda v: 255 * (v > 128)).getbbox()),
                                          man.get("effect_mode", "orange"))
    speed = rig.get("speed")
    if speed is None:
        with open(os.path.join(ROOT, "data", "heroes", f"{hero}.tres")) as fh:
            found = [ln for ln in fh if ln.startswith("run_speed")]
        speed = float(found[0].split("=")[1]) if found else 150.0  # HeroData's default
    fps = speed * DUTY * FRAMES / (rig["stride"] * game_px)
    print(f"Wrote {os.path.relpath(path, ROOT)}: {fps:.1f} fps keeps the feet planted at {speed:.0f} px/s. "
          f"Manifest: \"speed\": {speed:.0f}, \"pitch\": [{CELL[0]}, {ORIGIN[0] + rig['body_x']}]")


if __name__ == "__main__":
    for name in sys.argv[1:] or HEROES:
        build(name)
