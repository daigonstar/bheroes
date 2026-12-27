#!/usr/bin/env python3
"""Build proper left-right steps for everyone who isn't a hero.

The image model paints a walk as one step repeated: the same leg always leads, and
the foot on the ground slides. This script does for enemies and townspeople what
build_run_cycles.py does for the heroes. It cuts ONE painted frame into a body and
one leg, then walks twelve frames with that leg and a darker copy of it behind.

A walk always has a foot on the ground: the heel lands first, the foot goes flat,
the body rises over it, then the heel lifts and the toes push off. People in robes
only show their feet, so only the feet are moved. Tam, Suzu and the Red Circuit
samurai run, with the same stride as the heroes.

The painting itself is only read. The result is a new sheet beside it,
<name>_01b_walk.png (or _run), which tools/pack_hero_sheets.py packs like any other.

Usage:
    python3 tools/build_walk_cycles.py [trooper tailor ...]     (nothing: all of them)
    python3 tools/build_walk_cycles.py --manifest trooper       (also put it in the manifest)
    python3 tools/pack_hero_sheets.py art_source/enemies/trooper/manifest.json

Where each person gets cut is in tools/walk_rigs.py.
Needs Pillow and numpy.
"""

import json
import math
import os
import sys

import numpy as np
from PIL import Image

import build_run_cycles as run
from build_run_cycles import angle, bend, circle, grow_into, keep, over, polygon, widen
from pack_hero_sheets import head_height, touch_up
from walk_rigs import RIGS

ROOT = run.ROOT
FRAMES = 12
MARGIN = 10  # a rig's points are measured from this far outside the painted frame
SPACE = 50  # empty pixels round the frame, so a swinging leg stays on its own cell
DUTY = 0.6  # the part of a leg's cycle its foot is on the ground
HEEL_UP = 42  # degrees, as the toes leave the ground
TOES_UP = 14  # degrees, as the heel lands

# While the foot is in the air: (moment, how far through the step, height, heel up).
# Steps are in strides from the middle, heights in leg lengths.
SWING = [(0.68, -0.40, 0.13, 46), (0.80, 0.08, 0.07, 14), (0.92, 0.46, 0.03, -12)]


def turned(point, degrees):
    t = math.radians(degrees)
    return point[0] * math.cos(t) - point[1] * math.sin(t), point[0] * math.sin(t) + point[1] * math.cos(t)


def place(part, pivot, to, degrees):
    """Turn a part clockwise about `pivot` and put that point at `to`, ready for over()."""
    t = math.radians(degrees)
    c, s = math.cos(t), math.sin(t)
    x, y = to[0] + SPACE, to[1] + SPACE
    m = (c, s, pivot[0] - c * x - s * y, -s, c, pivot[1] + s * x - c * y)  # from the finished picture to the part
    out = np.array(part.transform(run.CELL, Image.Transform.AFFINE, m, Image.Resampling.BILINEAR), np.uint16)
    out[..., :3] = out[..., :3] * out[..., 3:] // 255
    return Image.fromarray(out.astype(np.uint8), "RGBA")


class Foot:
    """Where the heel and the ball of a flat foot are, measured from the ankle."""

    def __init__(self, rig):
        a, h, t = rig["ankle"], rig["heel"], rig["toe"]
        self.tilt = math.degrees(math.atan2(h[1] - t[1], t[0] - h[0]))  # how far the toes point up in the painting
        self.heel = turned((h[0] - a[0], h[1] - a[1]), self.tilt)
        self.toe = turned((t[0] - a[0], t[1] - a[1]), self.tilt)
        self.ball = tuple(h + (t - h) * 0.7 for h, t in zip(self.heel, self.toe))
        self.sole = self.heel[1]


def step(p, foot, reach, stride):
    """Ankle x from the hip, ankle height over the ground, and how far the heel is up."""
    u = p / DUTY
    middle = -(foot.heel[0] + foot.toe[0]) / 2  # keeps the foot, not the ankle, centred under the body
    x = middle + stride * (0.5 - u)
    if u < 0.16:  # rolling down off the heel
        lift = -TOES_UP * (1 - u / 0.16)
        pivot = foot.heel
    else:  # flat, then up onto the ball
        lift = HEEL_UP * (max(0.0, u - 0.55) / 0.45) ** 1.5
        pivot = foot.ball
    turn = turned(pivot, lift)
    return x + pivot[0] - turn[0], turn[1] + foot.sole - pivot[1], lift


def foot_at(p, foot, rig, reach):
    p %= 1.0
    if rig["gait"] == "run":
        x, height, lift = run.foot_at(p, {"size": reach / 117, "stride": rig["stride"], "foot_front": 0.3 * rig["stride"],
                                          "ball": foot.ball})
        return x, height, lift
    stride = rig["stride"]
    if p <= DUTY:
        return step(p, foot, reach, stride)
    middle = -(foot.heel[0] + foot.toe[0]) / 2
    swing = [(when, middle + x * stride, foot.sole + h * reach * rig["lift"], up) for when, x, h, up in SWING]
    keys = [(DUTY - 0.05, *step(DUTY - 0.05, foot, reach, stride)), (DUTY, *step(DUTY, foot, reach, stride)), *swing,
            (1.0, *step(0.0, foot, reach, stride)), (1.05, *step(0.05, foot, reach, stride))]
    x, height, lift = run.smooth_path(keys, p)
    lowest = max(turned(foot.heel, lift)[1], turned(foot.toe, lift)[1])
    return x, max(height, lowest + 1), lift  # nothing scrapes along the floor


def cut(art, rig):
    size = (art.shape[1], art.shape[0])
    shape = lambda points: polygon([tuple(p) for p in points], size)
    solid = art[..., 3] > 128
    art = keep(art, solid)
    art[..., 3][solid] = 255
    y, x = np.mgrid[0:size[1], 0:size[0]]
    hem = shape([(-1, -1), *rig["hem"], (size[0], rig["hem"][-1][1]), (size[0], -1)])

    front = np.zeros_like(solid)
    for part in rig["front"]:
        front |= shape(part)
    for part, colour in rig["glow"]:  # thin sparks and tape are picked out by colour
        r, g, b = (art[..., i].astype(int) for i in range(3))
        wanted = {"blue": (b > 150) & (b > r + 50), "gold": (r > 170) & (r > b + 70), "grey": r < b + 28}
        front |= shape(part) & wanted[colour]
    front &= solid
    leg_shape = shape(rig["leg"])
    leg = leg_shape & solid
    covered = front.copy()
    for name in ("far_arm", "arm"):
        if rig[name]:
            covered |= shape(rig[name][0]) & solid
    source = leg & ~widen(covered, 2)
    whole = grow_into(keep(art, source), leg_shape & widen(covered, 2), source) if covered.any() else keep(art, leg)

    hip, knee, ankle = (np.array(rig[k], float) for k in ("hip", "knee", "ankle"))
    parts = {}
    if rig["robe"]:
        # Only the foot, with enough leg on top that it never comes away from the hem.
        up = shape([(ankle[0] - rig["shank"], ankle[1] + 3), (ankle[0] + rig["shank"], ankle[1] + 3),
                    (ankle[0] + rig["shank"], ankle[1] - 34), (ankle[0] - rig["shank"], ankle[1] - 34)])
        parts["foot"] = grow_into(whole, up & ~source, source)
    else:
        down, on = (knee - hip) / math.dist(hip, knee), (ankle - knee) / math.dist(knee, ankle)
        fold = down + on
        fold /= np.linalg.norm(fold)
        past_knee = (x - knee[0]) * fold[0] + (y - knee[1]) * fold[1]
        below_knee = past_knee > 0
        past_ankle = (x - ankle[0]) * on[0] + (y - ankle[1]) * on[1]

        def girth(at, along):
            """Half the width of the leg at a joint."""
            n, r = np.array([-along[1], along[0]]), [0, 0]
            for side in (0, 1):
                while r[side] < 60:
                    q = np.rint(at + n * (1 - 2 * side) * r[side]).astype(int)
                    if not (0 <= q[0] < size[0] and 0 <= q[1] < size[1] and leg_shape[q[1], q[0]] and whole[q[1], q[0], 3]):
                        break
                    r[side] += 1
            return max(3, min(r)), max(r)

        # Whatever the coat covers of the thigh is guessed from the part below it.
        k_in, _ = girth(knee, fold)
        a_in, _ = girth(ankle, on)
        # The foot is everything under the ankle, and the toes even where they point up past it.
        ahead = (x - ankle[0]) * on[1] - (y - ankle[1]) * on[0]
        toes = (ahead > a_in + 1) & (past_ankle > -0.4 * math.dist(rig["heel"], rig["toe"]))
        below_ankle = (past_ankle > 0) | toes
        n = np.array([-down[1], down[0]])
        wide = rig["thigh"] or max(k_in + 4, 8)
        top = shape([hip + n * wide, hip - n * wide, knee - n * k_in, knee + n * k_in]) | circle(rig["hip"], wide, size)
        thigh_mask = (leg_shape & (past_knee < 5)) | circle(rig["knee"], k_in, size)
        thigh = grow_into(keep(whole, thigh_mask), top & (whole[..., 3] == 0), (whole[..., 3] > 0) & thigh_mask)
        parts["thigh"] = keep(thigh, thigh_mask | top)
        parts["shin"] = keep(whole, ((past_knee > -3) & ~below_ankle) | circle(rig["knee"], k_in, size) & below_knee
                             | circle(rig["ankle"], a_in, size))
        parts["foot"] = keep(whole, below_ankle | circle(rig["ankle"], a_in - 1, size))

    body = art.copy()
    for hole, source in rig["patch"]:
        body = grow_into(body, shape(hole), shape(source) & solid)
    for name in ("far_arm", "arm"):
        if not rig[name]:
            continue
        outline, shoulder, root, more = arm_of(rig, name)
        limb = shape(outline) & solid
        # The arm's own dark edge goes with it, even where the outline just misses it.
        for _ in range(3):
            rest = solid & ~limb
            limb |= rest & widen(limb, 2) & (neighbours(rest) < 12)
        hips = circle(rig["hip"], 12, size)
        rest = solid & ~limb
        loose = joined_to(hips, solid) & rest & ~joined_to(hips, rest)
        limb |= loose & ~joined_to(neighbours(loose) == 25, loose)  # slivers, not a scabbard behind the hand
        if "elbow" in more:
            elbow, wrist = np.array(more["elbow"], float), np.array(more["wrist"], float)
            along = (wrist - elbow) / math.dist(elbow, wrist)
            past = (x - elbow[0]) * along[0] + (y - elbow[1]) * along[1]
            joint = circle(more["elbow"], more.get("thick", 10), size)
            parts[name] = keep(art, limb & ((past < 1) | joint))
            parts[name + "_lower"] = keep(art, limb & ((past > -1) | joint))
        else:
            parts[name] = keep(art, limb)
        # What the arm was hiding is painted in from what's beside it, with a dark edge.
        hidden = np.zeros_like(solid)
        rim = widen(limb, 3) & solid & ~limb  # the arm's own outline is no colour to copy
        for n, hole in enumerate(more.get("under", [])):
            hole = shape(hole) & limb & ~hidden
            if n < len(more.get("from", [])):
                px, py = more["from"][n]
                body[hole] = np.median(art[py - 2:py + 3, px - 2:px + 3].reshape(-1, 4), axis=0)
            else:
                body[hole] = grow_into(body, hole | rim, solid & ~limb & ~rim)[hole]
            hidden |= hole
        if hidden.any():
            empty = widen(~solid | limb & ~hidden, 1)
            body[..., :3][hidden & empty] = body[..., :3][hidden & empty] * 0.35
        hem = hem & ~(limb & ~circle(shoulder, root, size) & ~hidden)
        front &= ~limb
    for spot in rig["drop"]:
        hem = hem & ~shape(spot)
    back = np.zeros_like(solid)
    for part in rig["back"]:
        back |= shape(part)
    if back.any():
        legs = leg | shape(rig["other_leg"]) if rig["other_leg"] else leg
        parts["back"] = grow_into(keep(art, back), back & widen(legs, 2), back & solid & ~widen(legs, 2))
    parts["body"] = keep(body, (hem | front) & (body[..., 3] > 0))
    return parts


def arm_of(rig, name):
    """An arm's outline, shoulder, how much of the shoulder stays, and the rest."""
    outline, shoulder, root, *more = rig[name]
    return outline, shoulder, root, more[0] if more else {}


def sway(art, rig, p):
    """The hem swings a little behind each step, and hair or a scarf streams behind a runner."""
    a = np.array(art)
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(float)
    if rig["sway"]:
        low = max(q[1] for q in rig["hem"])
        depth = 0.22 * h
        x = x - np.clip((y - low + depth) / depth, 0, 1) ** 1.5 * rig["sway"] * math.sin(4 * math.pi * (p - 0.1))
    if rig["stream"]:
        edge, below = rig["stream"]
        y = y + np.clip((edge - x) / 90, 0, 1) * (y < below) * 5 * np.sin(2 * math.pi * (2 * p + x / 95))
    return Image.fromarray(a[np.clip(np.rint(y), 0, h - 1).astype(int), np.clip(np.rint(x), 0, w - 1).astype(int)], "RGBA")


def neighbours(solid):
    """How many of the 25 pixels round each one are filled."""
    return sum(np.roll(solid, (dy, dx), (0, 1)).astype(int) for dy in range(-2, 3) for dx in range(-2, 3))


def joined_to(start, solid):
    """Everything in `solid` you can reach from `start` without crossing a gap."""
    found = start & solid
    while True:
        more = widen(found, 1) & solid
        if more.sum() == found.sum():
            return found
        found = more


def crumbs(solid):
    """Loose specks along a cut: pixels with hardly any others round them."""
    return solid & (neighbours(solid) < 9)


def shaded(piece, by):
    return Image.merge("RGBA", [c.point(lambda v, k=k: int(v * k)) for c, k in zip(piece.split(), (by, by * 0.95, by * 1.06, 1.0))])


def load(name):
    rig = {"gait": "walk", "robe": False, "front": [], "glow": [], "back": [], "other_leg": None, "patch": [], "arm": None, "far_arm": None, "copy_arm": None, "drop": [],
           "sway": 0, "stream": None, "thigh": None, "shank": 9, "lift": 1.0, "lean": 0.0, "arms": 9, "near_hip": 0, "far_hip": 4,
           "knee": (0, 0), **RIGS[name]}
    folder = os.path.join(ROOT, "art_source", rig["folder"])
    with open(os.path.join(folder, "manifest.json")) as fh:
        man = json.load(fh)
    sheet = next(s for s in man["sheets"] if s["file"] == rig["file"])
    path = os.path.normpath(os.path.join(folder, rig["file"]))
    painting, _ = touch_up(Image.open(path).convert("RGBA"), sheet)
    return rig, folder, man, sheet, painting


def build(name, into_manifest=False):
    rig, folder, man, sheet, painting = load(name)
    x0, y0, x1, y1 = rig["frame"]
    # Only this frame: a neighbour's sword may poke into the margin.
    art = Image.new("RGBA", (x1 - x0 + 2 * MARGIN, y1 - y0 + 2 * MARGIN))
    art.paste(painting.crop((x0, y0, x1, y1)), (MARGIN, MARGIN))
    parts = {k: Image.fromarray(v, "RGBA") for k, v in cut(np.array(art), rig).items()}

    foot, hip, knee, ankle = Foot(rig), rig["hip"], rig["knee"], rig["ankle"]
    first, second = math.dist(hip, knee), math.dist(knee, ankle)
    running = rig["gait"] == "run"
    reach = rig["length"] if rig["robe"] else first + second
    rig.setdefault("stride", reach * (0.906 if running else 0.92))
    duty = run.DUTY if running else DUTY
    size = art.size[0] + 2 * SPACE, art.size[1] + 2 * SPACE
    run.CELL = size  # place() draws on cells this big

    # How high the hips ride: as high as the legs on the ground can reach.
    moments = [(f + (run.START if running else 0.5)) / FRAMES for f in range(FRAMES)]
    if running:
        top = 117 / 122  # the heroes' hips sit this high for their legs
        ride = [reach * top + foot.sole - run.BOB * reach / 117 * math.cos(4 * math.pi * (p - 0.12)) for p in moments]
    elif rig["robe"]:
        ride = [reach + foot.sole + 0.012 * reach * math.cos(4 * math.pi * (p - 0.3)) for p in moments]
    else:
        def tallest(p):
            best = 1e9
            for q in (p % 1.0, (p + 0.5) % 1.0):
                if q <= DUTY:
                    x, height, _ = foot_at(q, foot, rig, reach)
                    best = min(best, height + math.sqrt(max(1.0, (reach * 0.99) ** 2 - x**2)))
            return best
        ride = [sum(w * tallest(p + d / 48) for d, w in ((-2, 1), (-1, 2), (0, 3), (1, 2), (2, 1))) / 9 for p in moments]
    usual = sum(ride) / FRAMES
    ground = hip[1] + (rig["ankle"][1] + foot.sole - hip[1] if rig["robe"] else usual)

    ref = painting.crop(rig["ref"])
    top = ref.size[1] + 40
    out = Image.new("RGBA", (max(size[0] * FRAMES, ref.size[0]), top + size[1]))
    out.paste(ref, (0, 0))
    for f, p in enumerate(moments):
        cell = Image.new("RGBA", size)
        bob = usual - ride[f]
        lean = rig["lean"] + (1.5 if running else 0.8) * math.cos(4 * math.pi * (p - 0.12))
        swing = math.cos(2 * math.pi * (p - 0.02))  # 1 when the near leg reaches forward

        def on_body(q):
            dx, dy = turned((q[0] - hip[0], q[1] - hip[1]), lean)
            return hip[0] + dx, hip[1] + bob + dy

        def leg(q, dx, by):
            x, height, lift = foot_at(q, foot, rig, reach)
            joint = (hip[0] + dx, hip[1] + bob)
            at = (joint[0] + x, ground - height)
            if rig["robe"]:
                pieces = [place(parts["foot"], ankle, at, lift * 0.6 + foot.tilt)]
            else:
                bent = bend(joint, at, first, second)
                pieces = [place(parts["foot"], ankle, at, lift + foot.tilt),
                          place(parts["thigh"], hip, joint, angle(joint, bent) - angle(hip, knee)),
                          place(parts["shin"], knee, bent, angle(bent, at) - angle(knee, ankle))]
            for piece in pieces:
                over(cell, shaded(piece, by) if by < 1 else piece)

        def arm(name, at, back, by, rest=None):
            """Swing an arm from the shoulder: back is 1 when it's furthest behind, -1 in front."""
            _, shoulder, _, more = arm_of(rig, name)
            turn = lean + (more.get("rest", 0) if rest is None else rest) + more.get("by", rig["arms"]) * back
            joint = on_body(at)
            pieces = [place(parts[name], shoulder, joint, turn)]
            if "elbow" in more:  # it bends as it comes forward
                dx, dy = turned((more["elbow"][0] - shoulder[0], more["elbow"][1] - shoulder[1]), turn)
                fold = more.get("fold", 0) - more.get("by", rig["arms"]) * 0.35 * (1 - back)
                pieces.append(place(parts[name + "_lower"], more["elbow"], (joint[0] + dx, joint[1] + dy), turn + fold))
            for piece in pieces:
                over(cell, shaded(piece, by) if by < 1 else piece)

        if "back" in parts:
            over(cell, place(sway(parts["back"], rig, p), hip, on_body(hip), lean))
        if "far_arm" in parts:
            arm("far_arm", rig["far_arm"][1], -swing, 1.0)
        elif rig["copy_arm"]:
            at, rest = rig["copy_arm"]
            arm("arm", at, -swing, 0.7, rest)
        leg(p + 0.5, rig["far_hip"], 0.7)
        leg(p, rig["near_hip"], 1.0)
        over(cell, place(sway(parts["body"], rig, p), hip, on_body(hip), lean))
        if "arm" in parts:
            arm("arm", rig["arm"][1], swing, 1.0)

        a = np.array(cell).astype(np.uint16)
        a[..., :3] = np.minimum(255, a[..., :3] * 255 // np.maximum(a[..., 3:], 1))
        a[a[..., 3] <= 128] = 0
        a[crumbs(a[..., 3] > 0)] = 0
        a[..., 3][a[..., 3] > 0] = 255
        out.paste(Image.fromarray(a.astype(np.uint8), "RGBA"), (f * size[0], top))

    made = f"{os.path.basename(rig['folder'])}_01b_{rig['gait']}.png"
    out.save(os.path.join(folder, made), optimize=True)
    mode = man.get("effect_mode", "orange")
    scale = man["height"] * sheet.get("ref_ratio", 1) * sheet.get("scale_fix", 1) / head_height(
        ref.crop(ref.getchannel("A").point(lambda v: 255 * (v > 128)).getbbox()), mode)
    fps = rig["speed"] * duty * FRAMES / (rig["stride"] * scale)
    middle = SPACE + rig.get("body_x", hip[0])
    print(f"{name}: {fps:.1f} fps keeps the feet planted at {rig['speed']} px/s, pitch [{size[0]}, {middle}]", flush=True)
    if into_manifest:
        put_in_manifest(folder, man, sheet, made, rig, fps, [size[0], middle])


def put_in_manifest(folder, man, sheet, made, rig, fps, pitch):
    """Skip the painted walk and use the built one."""
    name = rig.get("name", rig["gait"])  # the samurai's walk is a run
    man["sheets"] = [s for s in man["sheets"] if s["file"] != made]
    for row in sheet["rows"]:
        for i, anim in enumerate(row):
            if anim.get("name") == name:
                row[i] = {"skip": True, "frames": anim["frames"]}
    entry = {"file": made, "ref": [0, 0]}
    for key in ("ref_ratio", "scale_fix"):
        if key in sheet:
            entry[key] = sheet[key]
    entry["rows"] = [[{"skip": True, "frames": 1}],
                     [{"name": name, "frames": FRAMES, "fps": round(fps, 1), "loop": True, "align": "row", "pitch": pitch,
                       "speed": rig["speed"]}]]
    man["sheets"].insert(man["sheets"].index(sheet) + 1, entry)
    with open(os.path.join(folder, "manifest.json"), "w") as fh:
        json.dump(man, fh, indent=2, ensure_ascii=False)
        fh.write("\n")


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(RIGS)
    for each in names:
        build(each, "--manifest" in sys.argv)
