#!/usr/bin/env python3
"""Dress the painted townspeople in other clothes, so every ward's people are in
the same painted style.

    python3 tools/make_painted_people.py [name ...]      (needs Pillow and numpy)

Robb is painting the main characters and enemies first, so these people have no
sheet of their own yet. Each one borrows a painted sheet and gets their own colours,
from the looks in docs/ward_people_prompts.md. Their real sheet, when it comes,
simply replaces assets/npcs/<name>/ (then take the name out of PEOPLE below).

To change somebody: each rule says which colour to look for (hue from 0 to 360, and
how far either side), what to turn it into, and which part of the body to look at
(0 is the top of the head, 1 the feet). P() below lists what else can change: a head,
a hat, what they hold.
"""
import colorsys
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
NPCS = ROOT / "assets/npcs"


def R(hue, near, to, sat=1.0, val=1.0, top=0.0, bottom=1.0, smin=0.12, smax=1.0, vmin=0.0, vmax=1.0, left=0.0, right=1.0):
    """Turn colours near `hue` into `to`. sat below 0 sets the colour's strength
    outright (-0.4 is 0.4); val makes it lighter or darker. top, bottom, left and right
    are the part of the picture to look at."""
    return dict(hue=hue, near=near, to=to, sat=sat, val=val, top=top, bottom=bottom, smin=smin, smax=smax, vmin=vmin, vmax=vmax, left=left, right=right)


ANY = 180
SKIN = 24


def P(source, size, rules, **more):
    """Somebody: the painted sheet to borrow, their size beside a full-size person, the
    colour rules, and any other changes:
      bell="ladle"      what they hold where ward3_sato holds the school bell ("" is nothing)
      head=(sheet, cut, size, x, y, rules)   somebody else's head, cut off `cut` pixels down
      neck=40           where their own head ends, in pixels from the top
      hat="peaked"      see HATS, drawn in hat_color
      pole=True         the walking stick becomes a long lighting pole
      headset=True      an operator's headset
      idle=("talk", [5, 2], 0.5)   which pictures to stand in, and how many a second"""
    return dict(source=source, size=size, rules=rules, more=more)


GRAN_SLEEVE = dict(hue=18, near=16, top=0.25, bottom=0.75, vmax=0.55)
GRAN_APRON = dict(hue=210, near=50, top=0.2)
GRAN_HAIR = dict(hue=0, near=ANY, bottom=0.34, smin=0.0, smax=0.13, vmin=0.25)
MAN_COAT = dict(hue=0, near=ANY, top=0.2, smin=0.0, smax=0.3)
HAND = dict(hue=0, near=ANY, top=0.5, bottom=0.74, smin=0.0, smax=0.2, vmin=0.2, right=0.45)
PEOPLE = {
    # The metro
    "metro_otta": P("centre_crowd_06", 1.0, [R(205, 30, 222, -0.1, 1.2, 0.15, 0.55, 0.15), R(to=222, sat=-0.5, **MAN_COAT)], hat="peaked", hat_color=(0.16, 0.2, 0.36), buttons=True),
    "metro_remy": P("centre_crowd_04", 0.76, [R(180, 40, 22, 1.45, 1.75, 0.2), R(220, 60, 24, -0.45, 1.5, 0.0, 0.2, 0.0, 0.6, 0.0, 0.5)]),
    "metro_ives": P("centre_crowd_08", 1.0, [R(12, 16, 220, -0.06, 1.55, 0.0, 0.42, 0.52), R(0, ANY, 226, -0.1, 0.62, 0.2, 0.75, 0.0, 0.2, 0.45), R(20, 20, 212, -0.55, 0.9, 0.42, 0.62, 0.2, 0.7, 0.5)]),
    "metro_pell": P("centre_crowd_09", 1.03, [R(40, 30, 30, -0.35, 0.6, 0.62, 0.88, 0.1, 1.0, 0.25, 1.0, 0.0, 0.42), R(130, 50, 88, -0.3, 0.8, 0.15, 0.55), R(0, ANY, 88, -0.3, 1.0, 0.5, 0.95, 0.0, 0.35)], head=("centre_crowd_11", 44, 1.0, 0, 0, []), neck=36),
    "metro_marn": P("centre_crowd_03", 1.0, [R(350, 20, 30, -0.12, 0.9, 0.14, 0.5, 0.5), R(38, 18, 10, -0.62, 0.66, 0.2, 1.0, 0.08, 0.55, 0.35), R(20, 20, 24, -0.1, 1.5, 0.0, 0.13, 0.2, 0.75, 0.38, 0.62, 0.4, 0.85), R(20, 20, 24, 0.7, 0.6, 0.0, 0.19, 0.2, 0.8, 0.0, 0.62)]),
    "metro_davi": P("centre_crowd_03", 1.02, [R(350, 20, 10, -0.6, 0.85, 0.14, 0.5, 0.5), R(38, 18, 40, -0.14, 0.82, 0.2, 1.0, 0.08, 0.55, 0.35), R(0, ANY, 40, -0.14, 1.9, 0.55, 1.0, 0.0, 1.0, 0.0, 0.4)], head=("centre_crowd_09", 43, 0.95, 0, 2, []), neck=39),
    # The Concourse's cook
    "metro_folk_1": P("ward3_sato", 0.98, [R(to=40, sat=-0.1, val=2.0, **GRAN_APRON), R(to=150, sat=-0.3, val=1.1, **GRAN_SLEEVE), R(to=24, sat=-0.35, val=0.62, **GRAN_HAIR)], bell="ladle"),
    "metro_folk_2": P("centre_crowd_03", 1.0, [R(38, 16, 216, -0.35, 0.72, 0.2, 1.0, 0.08, 0.45)]),
    "metro_folk_3": P("ward3_kenji", 1.0, [R(90, 45, 300, -0.28, 0.95, 0.15, 1.0, 0.1, 1.0, 0.0, 0.48)]),
    "metro_folk_4": P("centre_crowd_05", 1.0, [R(275, 35, 170, 0.9, 0.95, 0.19), R(285, 55, 250, -0.2, 0.42, 0.0, 0.24, 0.05)]),
    # The city centre
    "centre_broker": P("old_regular", 1.0, [R(to=SKIN, sat=-0.45, val=1.15, **HAND), R(60, 30, 22, -0.48, 0.9, 0.2, 1.0, 0.15), R(60, 30, 120, -0.3, 0.9, 0.0, 0.12, 0.15)]),
    "centre_haruto": P("centre_crowd_03", 1.04, [R(350, 20, 24, -0.8, 1.15, 0.14, 0.5, 0.5), R(38, 18, 212, -0.28, 0.55, 0.2, 1.0, 0.08, 0.55, 0.35)], head=("centre_crowd_09", 43, 0.95, 0, 2, []), neck=39),
    "centre_joss": P("ward3_taro", 1.0, [R(0, ANY, 24, -0.62, 1.75, 0.24, 0.735, 0.0, 0.3, 0.1)], idle=("talk", [5, 5, 5, 2], 0.5)),
    "centre_nozomi": P("centre_crowd_03", 0.64, [R(350, 20, 42, -0.2, 1.3, 0.14, 0.5, 0.5), R(38, 18, 24, -0.78, 0.95, 0.2, 1.0, 0.08, 0.55, 0.35), R(20, 20, 230, -0.2, 0.45, 0.0, 0.2, 0.2, 0.8, 0.0, 0.62)]),
    "centre_nozomi_gran": P("ward3_sato", 0.95, [R(to=105, sat=-0.25, val=1.15, **GRAN_SLEEVE), R(to=96, sat=-0.3, val=0.95, **GRAN_APRON)], bell="bundle"),
    "centre_stall_1": P("centre_receptionist", 1.0, [R(205, 40, 40, -0.1, 0.95, 0.44, 1.0, 0.04), R(205, 40, 4, -0.55, 0.72, 0.17, 0.44, 0.04)]),
    "centre_stall_2": P("ward3_sato", 0.97, [R(to=228, sat=-0.45, val=1.2, **GRAN_SLEEVE), R(to=16, sat=-0.55, val=1.35, **GRAN_APRON)], bell=""),
    "centre_bun_seller": P("subaru", 1.0, [R(215, 40, 40, -0.12, 2.0, 0.16), R(215, 40, 4, -0.62, 1.3, 0.0, 0.16)]),
    "centre_florist": P("centre_crowd_10", 1.0, [R(340, 20, 140, -0.3, 0.62, 0.15), R(44, 14, 24, -0.5, 0.62, 0.0, 0.22, 0.3)]),
    # Cinder Ward
    "cinder_wick": P("centre_crowd_03", 0.72, [R(38, 16, 145, -0.45, 0.5, 0.2, 0.8, 0.08, 0.45), R(350, 20, 38, -0.4, 0.8, 0.14, 0.5, 0.5), R(0, ANY, 48, -0.85, 2.6, 0.865, 1.0, 0.0, 1.0, 0.16)]),
    "cinder_nadia": P("ward3_sato", 1.0, [R(to=212, sat=-0.42, val=1.5, **GRAN_SLEEVE), R(to=26, sat=-0.5, val=1.3, **GRAN_APRON)], bell="can"),
    "cinder_hana": P("centre_chiyo_young", 1.0, [R(265, 50, 318, -0.5, 1.0, 0.15), R(40, 25, 40, -0.08, 1.1, 0.35, 0.6, 0.3)]),
    "cinder_imai": P("ward3_sato", 1.04, [R(to=86, sat=-0.35, val=1.15, **GRAN_SLEEVE), R(to=220, sat=-0.06, val=1.25, **GRAN_APRON), R(to=230, sat=-0.15, val=0.36, left=0.0, **GRAN_HAIR)], glasses=(0.53, 0.77, 0.57)),
    "cinder_mags": P("subaru", 1.03, [R(215, 40, 26, -0.5, 0.8, 0.16), R(215, 40, 40, -0.65, 1.7, 0.0, 0.16), R(40, 20, 26, -0.2, 0.55, 0.16, 0.62, 0.0, 0.3, 0.45), R(24, 14, 22, 1.1, 0.74, 0.0, 1.0, 0.3)]),
    "cinder_lund": P("old_regular", 1.06, [R(to=SKIN, sat=-0.45, val=1.15, **HAND), R(60, 30, 222, -0.5, 0.9, 0.0, 0.14, 0.1), R(60, 30, 222, -0.5, 0.9, 0.2, 0.72, 0.27)]),
    "cinder_okabe": P("../enemies/hollow", 1.0, [R(0, ANY, SKIN, -0.42, 1.3, 0.05, 0.19, 0.0, 1.0, 0.3), R(0, ANY, SKIN, -0.42, 1.3, 0.24, 0.66, 0.0, 1.0, 0.3, right=0.2), R(0, ANY, SKIN, -0.42, 1.3, 0.24, 0.42, 0.0, 1.0, 0.3, left=0.72), R(0, ANY, 26, -0.42, 0.72, 0.17, 0.52, 0.0, 0.3, 0.3)], idle=("idle_b", range(6), 5)),
    "cinder_neighbour": P("centre_crowd_05", 1.0, [R(275, 35, 30, -0.2, 0.7, 0.19), R(285, 55, 24, -0.3, 0.5, 0.0, 0.24, 0.05), R(44, 14, 30, 0.5, 0.6, 0.3, 0.6, 0.4)]),
    # Nao and Teo, on the Gate Steps. Nao gave Teo the coat.
    "gate_nao": P("centre_crowd_12", 1.02, [R(212, 20, 172, -0.42, 0.85, 0.2, 0.6, 0.3, 1.0, 0.45)]),
    "gate_teo": P("centre_crowd_03", 0.66, [R(350, 20, 172, -0.4, 0.6, 0.14, 0.5, 0.5), R(38, 18, 172, -0.5, 0.6, 0.2, 1.0, 0.08, 0.55, 0.35)], head=("centre_crowd_04", 44, 1.02, 0, -4, []), neck=40),
    # Ward-7
    "ward7_ines": P("ward3_sato", 1.0, [R(to=42, sat=-0.72, val=0.95, **GRAN_HAIR), R(to=220, sat=-0.08, val=1.35, **GRAN_SLEEVE), R(to=12, sat=-0.62, val=1.3, **GRAN_APRON)], bell="ladle"),
    "ward7_sato": P("centre_crowd_06", 1.0, [R(to=246, sat=-0.42, val=1.05, **MAN_COAT)], glasses=(0.55, 0.9, 0.52)),
    "ward7_kid": P("centre_crowd_04", 0.76, [R(180, 40, 46, 1.1, 1.6, 0.2)]),
    "ward7_resident": P("centre_crowd_01", 1.0, [R(350, 22, 262, -0.22, 0.62, 0.14, 0.75, 0.3)]),
    "ward7_mina": P("centre_crowd_08", 1.0, [R(0, ANY, 212, -0.3, 0.66, 0.2, 0.75, 0.0, 0.2, 0.45), R(0, ANY, 40, -0.06, 2.5, 0.22, 0.475, 0.0, 0.45, 0.0, 0.42, 0.5, 0.78), R(12, 16, 24, -0.4, 0.45, 0.0, 0.42, 0.52)], hat="cook", hat_color=(0.9, 0.9, 0.88)),
    "ward7_dov": P("old_regular", 1.06, [R(to=40, sat=-0.18, val=1.3, **HAND), R(60, 30, 22, -0.68, 1.35, 0.2, 1.0, 0.15)]),
    "ward7_jiro": P("centre_crowd_04", 1.0, [R(180, 40, 0, -0.72, 0.9, 0.2, 0.31), R(180, 40, 240, -0.12, 0.5, 0.3, 0.7), R(0, ANY, 0, -0.5, 0.42, 0.27, 0.62, 0.0, 0.16, 0.5), R(0, ANY, 240, -0.1, 0.35, 0.18, 0.28, 0.0, 0.2, 0.3)]),
    # Dock 19
    "dock19_bram": P("old_regular", 1.05, [R(to=SKIN, sat=-0.45, val=1.15, **HAND), R(60, 30, 30, -0.3, 0.72, 0.2, 1.0, 0.15)]),
    "dock19_marek": P("subaru", 1.0, [R(215, 40, 8, -0.5, 1.0)], stripes=True),
    "dock19_tove": P("centre_crowd_06", 1.04, [R(205, 30, 220, -0.06, 0.9, 0.15, 0.55, 0.15), R(to=216, sat=-0.55, val=0.85, **MAN_COAT)], head=("ward3_sato", 62, 0.72, 2, -3, []), neck=40, pole=True),
    "dock19_inga": P("ward3_sato", 0.94, [R(to=30, sat=0.8, val=1.0, **GRAN_SLEEVE), R(to=30, sat=-0.3, val=0.9, **GRAN_APRON), R(to=96, sat=-0.38, val=0.68, **GRAN_HAIR)], bell="net"),
    "dock19_sefa": P("centre_crowd_09", 1.0, [R(40, 30, 24, -0.5, 0.5, 0.62, 0.88, 0.1, 1.0, 0.25, 1.0, 0.0, 0.42), R(130, 50, 214, -0.5, 1.1, 0.15, 0.55), R(0, ANY, 26, -0.5, 1.5, 0.24, 0.56, 0.0, 0.3, 0.0, 0.3), R(0, ANY, 214, -0.5, 1.5, 0.5, 0.95, 0.0, 0.35)], hat="goggles", hat_color=(0.72, 0.5, 0.22)),
    "dock19_ruy": P("ward3_taro", 1.0, [R(0, ANY, 26, -0.75, 1.9, 0.24, 0.735, 0.0, 0.3, 0.1)], idle=("talk", [5, 5, 5, 4], 1.0), hat="beanie", hat_color=(0.28, 0.4, 0.44)),
    "dock19_ilse": P("centre_receptionist", 1.0, [R(205, 40, 212, -0.28, 0.85, 0.17, 1.0, 0.04), R(24, 14, 30, -0.14, 0.95, 0.0, 0.2, 0.3, 1.0, 0.0, 0.7)]),
    "dock19_agda": P("centre_crowd_06", 0.96, [R(205, 30, 34, -0.1, 0.9, 0.15, 0.55, 0.15), R(to=34, sat=-0.32, val=0.9, **MAN_COAT)], head=("centre_chiyo", 62, 0.7, 4, -3, []), neck=40, buttons=True),
    # Painted as a Hollow: their colour comes back when they wake
    "dock19_nell": P("../enemies/hollow", 0.96, [R(0, ANY, 340, -0.55, 1.9, 0.3, 0.86, 0.0, 1.0, 0.0, 0.42), R(0, ANY, 220, -0.06, 1.5, 0.0, 0.22, 0.0, 1.0, 0.0, 0.42), R(0, ANY, SKIN, -0.38, 1.25, 0.05, 0.56, 0.0, 0.3, 0.42)]),
    # Ward-3
    "ward3_oyama": P("ward3_sato", 0.97, [R(to=8, sat=-0.55, val=1.3, **GRAN_SLEEVE), R(to=40, sat=-0.14, val=1.9, **GRAN_APRON)], bell=""),
    "ward3_tomoe": P("centre_receptionist", 1.0, [R(170, 22, 40, -0.12, 1.0, 0.15, 0.3, 0.3), R(0, ANY, 40, -0.62, 0.72, 0.22, 0.47, 0.0, 0.16, 0.45), R(205, 40, 40, -0.62, 0.72, 0.22, 0.47, 0.04), R(0, ANY, 222, -0.25, 0.42, 0.45, 0.74, 0.0, 0.16, 0.45), R(205, 40, 222, -0.25, 0.42, 0.45, 1.0, 0.04), R(24, 14, 20, 0.7, 0.45, 0.0, 0.2, 0.3, 1.0, 0.0, 0.7)], headset=True),
    "ward3_folk_1": P("centre_crowd_01", 1.0, [R(350, 22, 28, -0.3, 0.55, 0.14, 0.75, 0.3)]),
    "ward3_folk_2": P("centre_crowd_03", 1.0, [R(350, 20, 210, -0.25, 0.8, 0.14, 0.5, 0.5), R(38, 18, 84, -0.26, 0.56, 0.2, 1.0, 0.08, 0.55, 0.35)]),
    "ward3_folk_3": P("centre_crowd_09", 1.0, [R(130, 50, 24, -0.32, 0.9, 0.15, 0.55)]),
    "ward3_folk_4": P("centre_crowd_05", 1.0, [R(275, 35, 205, -0.28, 0.75, 0.19), R(285, 55, 24, -0.3, 0.5, 0.0, 0.24, 0.05)]),
    # The works, and the bunker later
    "edda": P("centre_crowd_08", 0.97, [R(12, 16, 30, -0.1, 1.15, 0.0, 0.42, 0.52), R(0, ANY, 40, -0.1, 0.85, 0.2, 0.75, 0.0, 0.2, 0.45)]),
    # The clinic's guard wears a trooper's armour in the clinic's white
    "centre_guard": P("../enemies/trooper", 1.0, [R(0, ANY, 212, -0.1, 2.5, 0.0, 1.0, 0.0, 0.62, 0.12)]),
}
# Moves somebody needs that their borrowed sheet lacks: name -> (the one to use, frames a second)
EXTRA = {"edda": {"paint": ("phone", 1)}}
KEEP = ["idle", "talk", "look"]
# Anybody who does more than stand and talk
MORE = {"edda": ["phone", "walk"], "centre_guard": ["walk"], "gate_nao": ["phone", "walk"]}
# The Choir's kneelers: a chanter's robe in other colours, with the legs folded under it.
KNEELERS = {"metro_kneeler_1": 262, "metro_kneeler_2": 292, "metro_kneeler_3": 228}

# Small things to hold, two sheet pixels a letter. A capital is the same colour, darker.
INK = {".": None, "#": (0.07, 0.07, 0.1), "s": (0.72, 0.75, 0.78), "S": (0.45, 0.48, 0.53), "g": (0.36, 0.5, 0.44), "G": (0.22, 0.33, 0.3),
       "b": (0.72, 0.6, 0.44), "B": (0.5, 0.39, 0.28), "n": (0.62, 0.64, 0.5), "N": (0.38, 0.41, 0.33), "w": (0.55, 0.37, 0.2)}
THINGS = {
    "ladle": ["..##..", "..#s#.", "..#s#.", "..#S#.", "..#s#.", "..#s#.", "..#S#.", ".##s##", "#ssssS#", "#sssSS#", ".#SSS#.", "..###.."],
    "can": ["...####.....", "..#g..g#....", "..#g..g#..##", ".########.#g", ".#ggggGG##gG", ".#ggggGGggG#", ".#gggGGGG##.", ".#gggGGG#...", ".#ggGGGG#...", "..######...."],
    "bundle": ["....##....", "...#bB#...", "..#b##B#..", "..##bb##..", ".#bbbbBB#.", "#bbbbbbBB#", "#bbbbbBBB#", "#bbbbBBBB#", ".#bbBBBB#.", "..######.."],
    "net": ["...####...", "..#n#N#n..", ".#n#n#N#N.", ".#Nn#Nn#N#", "#n#N#n#N#n", "#N#n#N#n#N", ".#n#N#n#N#", ".#N#n#N#n.", "..#n#N#n#.", "...#N#n#..", "....##.#.."],
}


def recolour(rgb, heights, rules, across=None):
    """rgb: n x 3 from 0 to 1. heights: how far down the body each pixel is; across: how
    far from the left."""
    hi, lo = rgb.max(1), rgb.min(1)
    d = hi - lo
    sat = np.where(hi > 0, d / np.maximum(hi, 1e-6), 0)
    r, g, b = rgb.T
    safe = np.maximum(d, 1e-6)
    hue = np.where(hi == r, ((g - b) / safe) % 6, np.where(hi == g, (b - r) / safe + 2, (r - g) / safe + 4)) * 60
    hue = np.where(d < 1e-6, 0, hue)
    out = rgb.copy()
    done = np.zeros(len(rgb), bool)
    for u in rules:
        off = np.abs((hue - u["hue"] + 180) % 360 - 180)
        on = (off <= u["near"]) & (sat >= u["smin"]) & (sat <= u["smax"]) & (hi >= u["vmin"]) & (hi <= u["vmax"]) & \
            (heights >= u["top"]) & (heights <= u["bottom"]) & ~done & (hi > 0.07)
        if across is not None:
            on &= (across >= u["left"]) & (across <= u["right"])
        s = np.full(on.sum(), -u["sat"]) if u["sat"] < 0 else sat[on] * u["sat"]
        h = np.full(on.sum(), u["to"] % 360 / 60.0)
        v = hi[on] * u["val"]
        v = np.where(v > 0.8, 0.8 + (v - 0.8) * 0.3, v).clip(0, 0.97)
        s = s.clip(0, 1)
        i = np.floor(h).astype(int) % 6
        f = h - np.floor(h)
        p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
        pick = np.array([[v, t, p], [q, v, p], [p, v, t], [p, q, v], [t, p, v], [v, p, q]])
        out[on] = np.stack([pick[i, c, np.arange(len(i))] for c in range(3)], 1)
        done |= on
    return out


def dye(piece, rules):
    """A picture with the colour rules on it."""
    h, w = piece.shape[:2]
    solid = piece[..., 3] > 0
    tall = (np.arange(h) / h)[:, None].repeat(w, 1)
    wide = (np.arange(w) / w)[None].repeat(h, 0)
    out = piece.copy()
    out[solid, :3] = recolour(piece[solid][:, :3], tall[solid], rules, wide[solid])
    return out


def hue_sat(f):
    hi, lo = f[..., :3].max(2), f[..., :3].min(2)
    d = np.maximum(hi - lo, 1e-6)
    r, g, b = f[..., 0], f[..., 1], f[..., 2]
    hue = np.where(hi == r, ((g - b) / d) % 6, np.where(hi == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    return hue, (hi - lo) / np.maximum(hi, 1e-6), hi


def spread(mask, by):
    for _ in range(by):
        m = mask.copy()
        m[1:] |= mask[:-1]
        m[:-1] |= mask[1:]
        m[:, 1:] |= mask[:, :-1]
        m[:, :-1] |= mask[:, 1:]
        mask = m
    return mask


def draw(f, rows, cx, y, scale=2):
    """Draw one of THINGS with its top middle at cx, y."""
    wide = max(map(len, rows))
    for j, row in enumerate(rows):
        for i, letter in enumerate(row):
            if INK[letter]:
                x = int(cx) + (i * scale) - wide * scale // 2
                f[int(y) + j * scale:int(y) + (j + 1) * scale, max(x, 0):x + scale] = (*INK[letter], 1)


def swap_bell(f, thing):
    """ward3_sato's school bell, out of the hand, and something else into it."""
    hue, sat, hi = hue_sat(f)
    h, w = hi.shape
    gold = (f[..., 3] > 0) & (hue > 30) & (hue < 54) & (sat > 0.42) & (hi > 0.35)
    gold[:int(h * 0.5)] = False
    gold[int(h * 0.88):] = False
    if gold.sum() < 60:
        return f
    ys, xs = np.nonzero(gold)
    gone = spread(gold, 6)
    gone[:ys.min() - 4] = False
    skin = (hue > 10) & (hue < 32) & (sat > 0.3) & (hi > 0.5)
    gone &= ~spread(skin & ~gold, 1)
    out = f.copy()
    near = spread(gone, 6) & ~gone & (f[..., 3] > 0) & ~skin
    near[:int(ys.mean())] = False
    out[gone & (f[..., 3] > 0)] = np.median(f[near], axis=0)
    if thing:
        draw(out, THINGS[thing], xs.mean(), ys.min() - 4)
    return out


def head_box(f, down=36):
    """Where the head is: left, right, top."""
    top = np.nonzero(f[..., 3].any(1))[0][0]
    there = f[top:top + down, :, 3].any(0)
    a = b = int(np.nonzero(f[top, :, 3])[0].mean())
    while a > 0 and there[a - 1]:
        a -= 1
    while b < len(there) - 1 and there[b + 1]:
        b += 1
    return a, b, top


def new_head(f, neck, head):
    sheet, cut, size, dx, dy, rules = head
    other = pictures(sheet)[1]["idle"][0]
    other = dye(other, rules)[:cut]
    # only the head: no collar, no shoulders
    hue, sat, hi = hue_sat(other)
    for y in range(int(cut * 0.72), cut):
        skin = np.nonzero((other[y, :, 3] > 0) & (hue[y] > 8) & (hue[y] < 40) & (sat[y] > 0.25) & (hi[y] > 0.3))[0]
        hair = np.nonzero((other[y, :, 3] > 0) & (sat[y] < 0.12) & (hi[y] > 0.45))[0] if sheet in ("ward3_sato", "centre_chiyo") else []
        if len(skin):
            left = min(skin.min(), hair.min() if len(hair) else 999) - 2
            other[y, :max(left, 0)] = 0
            other[y, skin.max() + 3:] = 0
    im = Image.fromarray((other * 255 + 0.5).astype(np.uint8))
    im = im.resize((round(im.width * size), round(im.height * size)), Image.NEAREST)
    other = np.asarray(im).astype(np.float32) / 255
    a, b, top = head_box(f, 28)
    oa, ob = np.nonzero(other[..., 3].any(0))[0][[0, -1]]
    base = f.copy()
    base[:top + neck - 12] = 0
    base[:top + neck, a - 2:] = 0  # the shoulder behind stays
    under = np.zeros_like(f)
    y = top + neck + dy - other.shape[0] + 3
    x = (a + b) // 2 - (oa + ob) // 2 + dx
    under[y:y + other.shape[0], x:x + other.shape[1]] = other
    return np.where(base[..., 3:] > 0, base, under)


def wear(f, hat, color):
    a, b, top = head_box(f, 26)
    c, w = (a + b) / 2, b - a + 1
    tone = np.array(color)
    dark = (0.06, 0.06, 0.09)

    def slab(x0, x1, y0, y1, col):
        f[int(y0) // 2 * 2:int(y1) // 2 * 2, int(x0) // 2 * 2:int(x1) // 2 * 2] = (*col, 1)

    def cap(y, lines):
        """Rows of (left, right, colour), two pixels each, in head widths from the middle."""
        for i, (x0, x1, col) in enumerate(lines):
            slab(c + w * x0 - 2, c + w * x1 + 2, y + i * 2, y + i * 2 + 2, dark)
            if col is not None:
                slab(c + w * x0, c + w * x1, y + i * 2, y + i * 2 + 2, tone * col)
                slab(c + w * x0, c + w * (x0 * 0.75 + x1 * 0.25), y + i * 2, y + i * 2 + 2, tone * col * 0.84)

    if hat == "peaked":
        cap(top - 4, [(-0.3, 0.3, None), (-0.46, 0.44, 1.5), (-0.54, 0.54, 1.3), (-0.55, 0.56, 1.2), (-0.5, 0.54, 1.1), (-0.46, 0.5, None), (-0.44, 0.48, 0.7), (-0.44, 0.48, 0.7)])
        slab(c - w * 0.02, c + w * 0.66, top + 12, top + 16, dark)
        slab(c + w * 0.18, c + w * 0.34, top + 2, top + 8, (0.9, 0.74, 0.36))
    elif hat == "cook":
        cap(top - 8, [(-0.2, 0.2, None), (-0.38, 0.32, 1.0), (-0.44, 0.4, 1.0), (-0.46, 0.43, 0.97), (-0.46, 0.43, 0.94), (-0.44, 0.42, 0.9), (-0.4, 0.4, 0.66), (-0.4, 0.41, 0.95), (-0.4, 0.42, 0.95), (-0.4, 0.42, 0.9)])
    elif hat == "beanie":
        f[top:top + 16] = 0
        w *= 0.84
        cap(top + 4, [(-0.14, 0.14, None), (-0.24, 0.24, 1.15), (-0.32, 0.32, 1.1), (-0.37, 0.37, 1.1), (-0.4, 0.4, 1.0), (-0.42, 0.42, 1.0), (-0.43, 0.43, 1.0), (-0.44, 0.44, 0.9), (-0.44, 0.44, 0.8), (-0.45, 0.45, 1.3), (-0.45, 0.45, 1.3), (-0.45, 0.45, 1.3), (-0.45, 0.45, 1.1)])
    elif hat == "goggles":
        slab(c - w * 0.5, c + w * 0.52, top + 7, top + 13, (0.16, 0.12, 0.1))
        for x in (c - w * 0.06, c + w * 0.3):
            slab(x - 7, x + 7, top + 4, top + 16, dark)
            slab(x - 5, x + 5, top + 6, top + 14, tone)
            slab(x - 3, x + 3, top + 8, top + 12, (0.35, 0.55, 0.55))
    return f


def finish(f, more):
    """Everything that is drawn on and not painted."""
    a, b, top = head_box(f)
    hue, sat, hi = hue_sat(f)
    h = f.shape[0] - top
    if more.get("glasses"):
        # round wire glasses: where the two eyes are, and how far down, in head widths
        one, two, down = more["glasses"]
        y = top + int((b - a) * down)
        for x in (a + int((b - a) * one), a + int((b - a) * two)):
            for dx, dy in [(-5, -2), (-5, 0), (-5, 2), (3, -2), (3, 0), (3, 2), (-3, -4), (-1, -4), (1, -4), (-3, 4), (-1, 4), (1, 4)]:
                f[y + dy:y + dy + 2, x + dx:x + dx + 2] = (0.82, 0.84, 0.86, 1)
    if more.get("headset"):
        x = a + int((b - a) * 0.42)
        f[top + 4:top + 24, x - 2:x + 2] = (0.1, 0.11, 0.14, 1)
        f[top + 22:top + 36, x - 5:x + 5] = (0.1, 0.11, 0.14, 1)
        f[top + 24:top + 34, x - 3:x + 3] = (0.5, 0.53, 0.58, 1)
        f[top + 36:top + 38, x + 2:x + 12] = (0.1, 0.11, 0.14, 1)
    if more.get("buttons"):
        # two brass buttons a row on the coat's near side
        for part in (0.36, 0.45, 0.54):
            y = top + int(h * part)
            xs = np.nonzero(f[y, :, 3])[0]
            x = xs.min() + int((xs.max() - xs.min()) * 0.36)
            f[y:y + 4, x:x + 4] = (0.9, 0.74, 0.36, 1)
            f[y + 2:y + 4, x + 2:x + 4] = (0.6, 0.45, 0.2, 1)
    if more.get("stripes"):
        red = (f[..., 3] > 0) & ((hue < 20) | (hue > 350)) & (sat > 0.4) & (hi < 0.55)
        red[:top + int(h * 0.28)] = False
        red[:, np.arange(f.shape[1]) // 4 % 3 > 0] = False
        f[red, :3] = np.array([0.74, 0.7, 0.62]) * (hi[red] / max(hi[red].max(), 1e-6))[:, None].clip(0.5, 1)
    if more.get("pole"):
        wood = (f[..., 3] > 0) & (hue < 24) & (sat > 0.35) & (hi < 0.6)
        wood[:top + int(h * 0.62)] = False
        wood[top + int(h * 0.93):] = False
        x = int(np.median([np.nonzero(r)[0].max() for r in wood if r.any()]))
        foot = np.nonzero(f[:, max(x - 2, 0):x + 3, 3].any(1))[0].max()
        front = (f[..., 3] > 0) & (hue > 8) & (hue < 36) & (sat > 0.25) & (hi > 0.5)  # the hand goes over it
        front[:top + int(h * 0.42)] = False
        for y in range(max(top - 24, 0), foot):
            for i, col in zip(range(-3, 3), [(0.1, 0.08, 0.06), (0.86, 0.66, 0.32), (0.86, 0.66, 0.32), (0.58, 0.41, 0.19), (0.58, 0.41, 0.19), (0.1, 0.08, 0.06)]):
                if 0 <= x + i < f.shape[1] and not front[y, x + i]:
                    f[y, x + i] = (*col, 1)
        f[max(top - 28, 0):top - 16, x - 5:x + 5] = (0.1, 0.08, 0.06, 1)
        f[max(top - 26, 0):top - 18, x - 3:x + 3] = (1.0, 0.82, 0.48, 1)
    return f


def pictures(source):
    """A sheet's own notes, and every picture on it."""
    folder = (NPCS / source).resolve()
    meta = json.loads((folder / "anims.json").read_text())
    sheet = np.asarray(Image.open(folder / meta["sheet"]).convert("RGBA")).astype(np.float32) / 255
    q = meta.get("density", 1)
    return meta, {k: [sheet[y * q:(y + h) * q, x * q:(x + w) * q].copy() for x, y, w, h, _l, _t in a["boxes"]] for k, a in meta["animations"].items()}


def make(name):
    who = PEOPLE[name]
    source, size, rules, more = who["source"], who["size"], who["rules"], who["more"]
    meta, art = pictures(source)
    q = meta.get("density", 1)
    use = {}
    for key in KEEP + MORE.get(name, []):
        if key in meta["animations"]:
            use[key] = (key, range(len(art[key])), meta["animations"][key]["fps"])
    if source == "ward3_sato":
        use["idle"] = ("idle", [1, 1, 1, 2], 1.5)  # the hand in front of the apron
    if source == "old_regular":
        use.pop("talk")  # that one is sitting down
    if "idle" in more:
        use["idle"] = more["idle"]
    anims, strips, y = {}, [], 0
    for row, (key, (kind, which, fps)) in enumerate(use.items()):
        tiles, boxes, x = [], [], 0
        for i in which:
            f = art[kind][i]
            left, top = meta["animations"][kind]["boxes"][i][4:]
            f = dye(f, rules)
            if "bell" in more:
                f = swap_bell(f, more["bell"])
            if len(more) > ("bell" in more) + ("idle" in more):
                pad = 12
                f = np.pad(f, ((pad * q, 0), (pad * q, pad * q), (0, 0)))
                if "head" in more:
                    f = new_head(f, more["neck"], more["head"])
                if "hat" in more:
                    f = wear(f, more["hat"], more["hat_color"])
                f = finish(f, more)
                # back to the size of what is there
                ys, xs = np.nonzero(f[..., 3].any(1))[0], np.nonzero(f[..., 3].any(0))[0]
                up, side, end = int(ys.min()) // q, int(xs.min()) // q, -(-(int(xs.max()) + 1) // q)
                f = f[up * q:, side * q:end * q]
                left, top = left - pad + side, top - pad + up
            h, w = f.shape[0] // q, f.shape[1] // q
            tiles.append(f)
            boxes.append([x, y, w, h, left, top])
            x += w
        high = max(t.shape[0] for t in tiles)
        strips.append(np.concatenate([np.pad(t, ((0, high - t.shape[0]), (0, 0), (0, 0))) for t in tiles], 1))
        anims[key] = dict(meta["animations"][kind], row=row, frames=len(boxes), fps=fps, boxes=boxes)
        y += high // q
    wide = max(s.shape[1] for s in strips)
    picture = np.concatenate([np.pad(s, ((0, 0), (0, wide - s.shape[1]), (0, 0))) for s in strips])
    for key, (kind, fps) in EXTRA.get(name, {}).items():
        anims[key] = dict(anims[kind], fps=fps)
    to = NPCS / name
    to.mkdir(exist_ok=True)
    Image.fromarray((picture * 255 + 0.5).clip(0, 255).astype(np.uint8)).save(to / "sheet.png", optimize=True)
    told = {"id": name, "source": f"borrowed: {source.split('/')[-1]} in other clothes (tools/make_painted_people.py), until {name} has their own",
            "sheet": "sheet.png", "density": q}
    if size != 1.0:
        told["scale"] = size
    for key in ("cell_w", "cell_h", "anchor_x", "anchor_y"):
        told[key] = meta[key]
    told["animations"] = anims
    (to / "anims.json").write_text(json.dumps(told, indent=1) + "\n")


def kneel(name, hue):
    """Robes hide the legs, so taking a slice out of the skirt puts them on their knees."""
    folder = ROOT / "assets/enemies/choir_chanter"
    meta = json.loads((folder / "anims.json").read_text())
    sheet = np.asarray(Image.open(folder / "sheet.png").convert("RGBA")).astype(np.float32) / 255
    q = meta["density"]
    idle = meta["animations"]["idle"]
    tiles, boxes, x = [], [], 0
    for bx, by, w, h, left, top in idle["boxes"]:
        piece = sheet[by * q:(by + h) * q, bx * q:(bx + w) * q].copy()
        solid = piece[..., 3] > 0
        tall = (np.arange(h * q) / (h * q))[:, None].repeat(w * q, 1)
        piece[solid, :3] = recolour(piece[solid][:, :3], tall[solid], [R(40, 50, hue, -0.34, 0.5, smin=0.04), R(265, 60, hue, -0.4, 0.62, smin=0.1), R(0, ANY, hue, -0.35, 0.4, 0.3, smin=0.0, smax=0.05, vmin=0.45)])
        gone = 23
        keep = int(h * 0.56)
        piece = np.concatenate([piece[:keep * q], piece[(keep + gone) * q:]])
        tiles.append(piece)
        boxes.append([x, 0, w, h - gone, left, top + gone])
        x += w
    high = max(t.shape[0] for t in tiles)
    row = np.concatenate([np.pad(t, ((0, high - t.shape[0]), (0, 0), (0, 0))) for t in tiles], 1)
    to = NPCS / name
    Image.fromarray((row * 255 + 0.5).astype(np.uint8)).save(to / "sheet.png", optimize=True)
    told = {"id": name, "source": "borrowed: choir_chanter on their knees in other colours (tools/make_painted_people.py)", "sheet": "sheet.png",
            "density": q, **{k: meta[k] for k in ("cell_w", "cell_h", "anchor_x", "anchor_y")},
            "animations": {"idle": {"row": 0, "frames": len(boxes), "fps": {262: 4, 292: 5, 228: 3}[hue], "loop": True, "boxes": boxes}}}
    (to / "anims.json").write_text(json.dumps(told, indent=1) + "\n")


if __name__ == "__main__":
    for who in sys.argv[1:] or [*PEOPLE, *KNEELERS]:
        kneel(who, KNEELERS[who]) if who in KNEELERS else make(who)
        print(who)
