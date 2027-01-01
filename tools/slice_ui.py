"""Slice Robb's UI sheets (art_source/ui/*.png) into game-ready pieces.

Each sheet is full of separate pieces on a transparent background. This script
finds every piece (connected pixels, nearby glow merged in), names it in
reading order, scales it to game size (premultiplied box filter, hard alpha so
edges stay crisp) and writes assets/ui/<sheet>/<name>.png. It also writes
assets/ui/<sheet>/pieces.json with every piece's final size.

    python3 tools/slice_ui.py              (needs Pillow, numpy, scipy)
    python3 tools/slice_ui.py ui_hud       (just one sheet)

To rename a piece or change its size, edit the SHEETS table below. The number
is the scale: game pixels per art pixel (0.12 turns a 200 px piece into 24 px).
Instead of a number you can write ("w", 448) or ("h", 22): scale the piece so
it ends up that many game pixels wide or tall, whatever size the art came out.
"fit" sheets (icons) instead fit every piece inside a square of that many pixels.

Sheets with a transparent background are used as they are. A sheet with a
solid background (Nano Banana 2.1 cannot make transparency) is cut out first:
the colour in the corner (flat magenta #FF00FF, or green #00FF00 for portrait
sheets) becomes transparent, including holes inside pieces, and a one pixel
rim of key-coloured spill is trimmed off the edges.

Portrait sheets (portraits_<hero>.png, 4 x 2 busts) need no table entry: the
pieces are written to assets/ui/portraits_<hero>/<hero>_<mood>.png and the
calm one is also cropped square into assets/ui/portraits_talk/<hero>.png,
which the dialogue box picks up. <hero> is the speaker's name in the dialogue,
in small letters with _ for spaces and no dots (MR. OKABE is mr_okabe).
Everyone in HUD_FACES also gets the little health bar faces in
assets/ui/portraits_hud: normal, hurt, down and super.

Ward people share sheets (portraits_cast_<n>.png): four people, calm along the
top and a second mood along the bottom. PORTRAIT_CASTS says who is on which.
The hero missions' people have one calm face each, in one row: PORTRAIT_ROWS.
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.join(ROOT, "art_source", "ui")
OUT = os.path.join(ROOT, "assets", "ui")

# Row sheets: "rows" lists how many pieces are in each row, top to bottom.
# "names" are in reading order (rows top to bottom, left to right).
SHEETS = {
    "ui_hud": {
        "dilate": 9,
        "skip": [4, 6],  # spark specks beside the full-ember strip (1-based, by scan order)
        "names": [
            ("hp_fill", 0.1185), ("hud_plate", 0.1185), ("ember_fill", 0.1185),
            ("ember_full", 0.1185), ("xp_bar", 0.1185),
            ("quick_slot", 0.075), ("quick_slot_empty", 0.075),
            ("bench_frame", 0.075), ("bench_frame_down", 0.075),
            ("credit_icon", 0.075), ("level_badge", 0.075),
            ("combo_plate", 0.1), ("toast_ribbon", 0.15),
        ],
    },
    "ui_shop_save": {
        "dilate": 9,
        "names": [
            ("tab_buy_on", 0.2), ("tab_buy_off", 0.2), ("tab_sell_on", 0.2), ("tab_sell_off", 0.2),
            ("sold_out", 0.2), ("price_tag", 0.2), ("credit_big", 0.2), ("wallet_plate", 0.2),
            ("saved_banner", 0.2), ("save_card", 0.2),
            ("save_terminal_1", 0.15), ("save_terminal_2", 0.15), ("save_terminal_3", 0.15), ("save_terminal_4", 0.15),
            ("save_spin_1", 0.12), ("save_spin_2", 0.12), ("save_spin_3", 0.12), ("save_spin_4", 0.12),
        ],
    },
    "ui_icons": {
        "dilate": 9,
        "rows": [8] * 6,
        "fit": 24,
        "names": [(n, 0) for n in (
            "ember_tonic", "phase_draught", "phoenix_ampoule", "smoke_pellet", "shock_grenade", "ration_bar", "noodle_cup", "cleanse_patch",
            "ember_katana", "stormfang", "kurogane_blade", "rusted_blade", "archon_baton", "ember_cleaver", "frost_edge", "void_edge",
            "ward_coat", "street_jacket", "archon_vest", "ember_haori", "riot_plate", "rain_cloak", "weave_mesh", "scrap_rig",
            "headband", "visor_goggles", "archon_helm", "hood", "rebreather_mask", "comms_headset", "bandana", "cracked_halo_band",
            "aegis_shard", "kindred_ring", "ember_charm", "dog_tags", "prayer_beads", "data_chip", "lucky_coin", "lantern_badge",
            "data_drive", "ward_keycard", "credit_chip", "slot_weapon", "slot_body", "slot_head", "slot_accessory", "slot_locked")],
    },
    "ui_icons_2": {
        "dilate": 9,
        "rows": [8] * 6,
        "fit": 24,
        "names": [(n, 0) for n in (
            "gale_katana", "redline_katana", "signal_edge", "showpiece_katana", "stillwater_katana", "tide_cutter", "rail_spike", "surge_coil",
            "ashweave_cloak", "blackout_cloak", "conductors_coat", "directors_coat", "stevedore_coat", "unpicked_habit", "slag_wraps", "stoker_gloves",
            "arcade_visor", "breakwater_hood", "conductors_cap", "courier_goggles", "dead_air_cans", "mirror_mask", "oath_mask", "runner_visor",
            "watcher_lens", "ash_veil_charm", "cedar_tag", "circuit_breaker", "docker_grip", "donors_pin", "ferrymans_lantern", "harbour_glass",
            "junos_pick", "knocking_stone", "lucky_egg", "lucky_ladle", "paper_lantern", "plum_cord", "post_strap", "star_chart",
            "stationmasters_whistle", "warm_scarf", "aegis_glass", "loom_filament", "ash_veil_steel", "boss_core", "ember_core", "keepsake")],
    },
    "ui_icons_3": {
        "dilate": 18,
        "rows": [8] * 4,
        "fit": 24,
        "names": [(n, 0) for n in (
            "ash_veil_ninjato", "valkyrie_gauntlet", "broth_apron", "evidence_coat", "harbour_grease_coat", "cinder_headband", "practice_mask", "welders_mask",
            "borrowed_reflex", "cold_core", "customs_gloves", "eddas_brush", "green_lamp", "hand_drill", "lot_forty", "metro_gaiters",
            "naos_clip", "suzus_bell", "wing_pin", "collect_memory", "collect_echo_shard", "collect_capsule_toy", "collect_station_stamp", "collect_meridian_ticket",
            "collect_dojo_tag", "collect_paper_charm", "collect_postcard", "collect_docker_tally", "collect_return_ticket", "collect_glass_reed", "lore_terminal", "lore_terminal_read")],
    },
    "ui_icons_4": {
        "dilate": 18,
        "rows": [3, 3],
        "fit": 24,
        "names": [(n, 0) for n in (
            "arrester_gauntlet", "chrono_visor_shard", "holdout_quilt", "operators_headset", "register_ribbon", "stopped_ninjato")],
    },
    "ui_glyphs": {
        "dilate": 9,
        "rows": [8, 8, 8, 8, 4, 4],
        "names": [(n, 0.0815) for n in (
            "pad_a", "pad_b", "pad_x", "pad_y", "pad_face_down", "pad_face_right", "pad_face_left", "pad_face_up",
            "pad_lb", "pad_rb", "pad_lt", "pad_rt", "pad_start", "pad_back", "pad_l3", "pad_r3",
            "pad_lstick", "pad_rstick", "pad_lstick_h", "pad_lstick_v", "pad_dpad", "pad_dpad_up", "pad_dpad_down", "pad_dpad_h",
            "key_blank", "key_blank_down", "key_up", "key_down", "key_left", "key_right", "key_esc", "key_tab",
            "key_wide", "key_shift", "key_enter", "key_space",
            "mouse_left", "mouse_right", "mouse_wheel", "hold_ring")],
    },
    "ui_numbers": {
        "dilate": 9,
        "rows": [12] * 5,
        "names": [(f"{r}_{c}", 12 / 223) for r in ("normal", "crit", "hurt", "heal", "guard")
                  for c in ("0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "plus", "minus")],
    },
    "ui_banners": {
        "dilate": 22,
        "skip": [],
        "rows": [2, 2, 2, 2],
        "names": [(n, 0.13) for n in (
            "level_up", "warning", "parry", "guard_break", "super_ready", "hero_down", "ward_clear", "mission_failed")],
    },
    # --- sheets still to be made (see docs/ui_art_prompts.md). Reading order,
    # band by band; the sizes are first guesses, tune them when the art arrives.
    "ui_menu": {
        "dilate": 1,
        "cut_rows": [598, 599, 600],
        "cut_cols": [(343, 513, 598), (344, 513, 598), (345, 513, 598)],  # slot rows touch each other  # the item cells sit right under the slot rows
        "rows": [2, 4, 4, 2, 3, 7, 10],
        "names": [
            ("menu_frame", ("w", 144)), ("detail_panel", ("w", 120)),
            ("tab_on", ("w", 68)), ("tab_off", ("w", 68)), ("hero_tab_on", ("w", 68)), ("hero_tab_off", ("w", 68)),
            ("subtab_on", ("w", 92)), ("subtab_off", ("w", 92)), ("button_plate", ("w", 150)), ("button_plate_lit", ("w", 150)),
            ("row_highlight", ("w", 248)), ("row_idle", ("w", 248)),
            ("slot_row", ("w", 178)), ("slot_row_selected", ("w", 178)), ("slider_track", ("w", 100)),
            ("item_cell", ("h", 33)), ("item_cell_selected", ("h", 33)), ("item_cell_empty", ("h", 33)), ("item_cell_equipped", ("h", 33)),
            ("slider_knob", ("h", 10)), ("toggle_off", ("h", 12)), ("toggle_on", ("h", 12)),
            ("cursor_1", ("h", 10)), ("cursor_2", ("h", 10)), ("stat_up", ("h", 8)), ("stat_down", ("h", 8)), ("stat_same", ("h", 8)), ("stat_same_lit", ("h", 8)),
            ("scroll_up", ("h", 8)), ("scroll_down", ("h", 8)), ("check_off", ("h", 9)), ("check_on", ("h", 9)),
        ],
    },
    "ui_dialogue": {
        "dilate": 9,
        "rows": [1, 1, 5, 3],
        "names": [
            ("dialogue_box", ("w", 448)), ("comms_box", ("w", 448)),
            ("name_plate", ("h", 14)), ("name_plate_enemy", ("h", 14)),
            ("advance_1", ("h", 8)), ("advance_2", ("h", 8)), ("advance_3", ("h", 8)),
            ("choice_box", ("h", 20)), ("choice_box_lit", ("h", 20)), ("shout_burst", ("h", 40)),
        ],
    },
    "ui_boss": {
        "dilate": 9,
        "rows": [1, 1, 1, 1, 1, 3, 1],
        "names": [
            ("boss_frame", ("w", 316)), ("boss_fill", ("w", 300)), ("boss_trail", ("w", 300)),
            ("poise_fill", ("w", 300)), ("poise_flash", ("w", 300)),
            ("boss_emblem", ("h", 24)), ("phase_notch", ("h", 12)), ("warning_strip", ("h", 14)),
            ("boss_card", ("w", 640)),
        ],
    },
    "ui_weapon_bench": {
        "dilate": 9,
        "rows": [2, 2],
        "names": [
            ("weapon_renji", ("w", 268)), ("weapon_sakura", ("w", 268)),
            ("weapon_kuro", ("w", 252)), ("weapon_volt", ("w", 232)),
        ],
    },
    "ui_weapon_parts": {
        "dilate": 9,
        "rows": [8, 8],
        "fit": 24,
        "names": [(n, 0) for n in (
            "ember_tassel", "glass_fang", "leech_bead", "fracture_prism", "crimson_pendulum",
            "iron_tsuba", "mirror_tsuba", "feather_tsuba",
            "aegis_tsuba", "duelist_tsuba",
            "slot_charm", "slot_hilt", "slot_guard", "slot_blade", "slot_core", "bench_icon")],
    },
}


def key_out(img):
    """Make a solid-background sheet transparent. The key colour is the colour
    in the top-left corner; every pixel close to it goes, even inside a piece
    (the hole in a ring). Edge pixels leaning towards the key colour (spill from
    the anti-aliased rim) go too."""
    a = np.array(img.convert("RGBA")).astype(np.int32)
    rgb = a[..., :3]
    key = rgb[:4, :4].reshape(-1, 3).mean(axis=0)
    bg = np.sqrt(((rgb - key) ** 2).sum(axis=2)) < 90
    near = ndi.binary_dilation(bg, iterations=2) & ~bg
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    if key[1] > key[0] and key[1] > key[2]:  # green key
        spill = g - (r + b) / 2 > 35
    else:  # magenta / pink key
        spill = (r + b) / 2 - g > 45
    bg = bg | (near & spill)
    # one more pass so a halo two pixels deep is caught as well
    near = ndi.binary_dilation(bg, iterations=1) & ~bg
    bg = bg | (near & spill)
    # tint of the key colour left on pixels near the edge: pull it back to grey
    rim = ndi.binary_dilation(bg, iterations=3) & ~bg
    if key[1] > key[0] and key[1] > key[2]:
        rgb[..., 1] = np.where(rim, np.minimum(g, (r + b) // 2 + 20), g)
    else:
        rgb[..., 0] = np.where(rim, np.minimum(r, g + 20), r)
        rgb[..., 2] = np.where(rim, np.minimum(b, g + 20), b)
    # drop stray specks of leftover colour noise
    labels, n = ndi.label(~bg)
    if n:
        sizes = ndi.sum(np.ones_like(labels), labels, index=np.arange(1, n + 1))
        small = np.isin(labels, np.nonzero(sizes < 60)[0] + 1)
        bg = bg | small
    a[..., 3] = np.where(bg, 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def load_sheet(path):
    img = Image.open(path).convert("RGBA")
    if np.array(img)[..., 3].min() < 250:
        return img  # already transparent
    return key_out(img)


def components(alpha, dilate):
    mask = ndi.binary_dilation(alpha > 40, iterations=dilate)
    labels, _ = ndi.label(mask)
    return ndi.find_objects(labels)


def tight_box(alpha, box):
    ys, xs = np.nonzero(alpha[box] > 40)
    y0, x0 = box[0].start, box[1].start
    return (x0 + xs.min(), y0 + ys.min(), x0 + xs.max() + 1, y0 + ys.max() + 1)


def scale_piece(img, scale):
    w = max(1, round(img.width * scale))
    h = max(1, round(img.height * scale))
    a = np.array(img.convert("RGBA")).astype(np.float32)
    a[..., :3] *= a[..., 3:4] / 255.0
    pm = Image.fromarray(a.astype(np.uint8), "RGBA").resize((w, h), Image.BOX)
    b = np.array(pm).astype(np.float32)
    alpha = b[..., 3]
    rgb = b[..., :3] / np.maximum(alpha[..., None] / 255.0, 1e-3)
    out = np.dstack([np.clip(rgb, 0, 255), np.where(alpha >= 110, 255, 0)]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def slice_sheet(name, spec):
    img = load_sheet(os.path.join(SRC, name + ".png"))
    for y in spec.get("cut_rows", []):
        # pieces that touch: clear one pixel row between them
        arr = np.array(img)
        arr[y, :, 3] = 0
        img = Image.fromarray(arr, "RGBA")
    for x, y0, y1 in spec.get("cut_cols", []):
        arr = np.array(img)
        arr[y0:y1, x, 3] = 0
        img = Image.fromarray(arr, "RGBA")
    alpha = np.array(img)[..., 3]
    objs = components(alpha, spec["dilate"])
    boxes = [tight_box(alpha, o) for o in objs]  # x0, y0, x1, y1
    if "skip" in spec:
        boxes = [b for i, b in enumerate(boxes) if (i + 1) not in spec["skip"]]
    if "rows" in spec:
        boxes.sort(key=lambda b: (b[1] + b[3]) / 2)
        ordered, i = [], 0
        for n in spec["rows"]:
            row = sorted(boxes[i:i + n], key=lambda b: b[0])
            ordered += row
            i += n
        boxes = ordered
    names = spec["names"]
    if len(boxes) != len(names):
        raise SystemExit(f"{name}: found {len(boxes)} pieces, expected {len(names)}")
    out_dir = os.path.join(OUT, name)
    os.makedirs(out_dir, exist_ok=True)
    info = {}
    for (piece, scale), b in zip(names, boxes):
        crop = img.crop(b)
        if isinstance(scale, tuple):
            scale = scale[1] / (crop.width if scale[0] == "w" else crop.height)
        if "fit" in spec:
            scale = spec["fit"] / max(crop.size)
            small = scale_piece(crop, scale)
            canvas = Image.new("RGBA", (spec["fit"], spec["fit"]), (0, 0, 0, 0))
            canvas.paste(small, ((spec["fit"] - small.width) // 2, (spec["fit"] - small.height) // 2))
            small = canvas
        else:
            small = scale_piece(crop, scale)
        small.save(os.path.join(out_dir, piece + ".png"))
        info[piece] = {"w": small.width, "h": small.height}
    with open(os.path.join(out_dir, "pieces.json"), "w") as f:
        json.dump(info, f, indent=1)
    print(f"{name}: {len(info)} pieces")
    return info


def build_number_strips():
    """Pack each number style into one 12-cell strip (16 px cells, bottom-aligned)."""
    d = os.path.join(OUT, "ui_numbers")
    if not os.path.isdir(d):
        return
    order = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "plus", "minus"]
    for style in ("normal", "crit", "hurt", "heal", "guard"):
        strip = Image.new("RGBA", (16 * len(order), 16), (0, 0, 0, 0))
        for i, c in enumerate(order):
            p = Image.open(os.path.join(d, f"{style}_{c}.png"))
            strip.paste(p, (i * 16 + (16 - p.width) // 2, 16 - p.height), p)
        strip.save(os.path.join(d, f"strip_{style}.png"))


# Who is on each shared portrait sheet, left to right (docs/portrait_prompts.md).
PORTRAIT_CASTS = {
    "cast_01": ("old_regular", "courier", "wick", "nadia"),
    "cast_02": ("hana", "miss_imai", "mr_okabe", "mags"),
    "cast_03": ("mr_lund", "ines", "dov", "mina"),
    "cast_04": ("jiro", "sato", "kid", "bram"),
    "cast_05": ("marek", "tove", "nell", "inga"),
    "cast_06": ("sefa", "ruy", "ilse", "agda"),
    "cast_07": ("otta", "remy", "ives", "pell"),
    "cast_08": ("marn", "davi", "choir", "samurai"),
    "cast_09": ("kit", "rei", "miki", "juno"),
    "cast_10": ("mr_arisugawa", "haruto", "nozomi", "gran"),
    "cast_11": ("joss", "broker", "little_sakura", "trooper"),
}

# The people of the hero missions share sheets too: one calm face each, in a single row.
PORTRAIT_ROWS = {
    "thirty_two": ("suzu", "tailor", "tam", "lio"),
    "steps_and_works": ("nao", "shepherd", "ten", "nine", "edda"),
}


def portrait_spec(hero):
    if hero in PORTRAIT_ROWS:
        people = PORTRAIT_ROWS[hero]
        return {"dilate": 9, "rows": [len(people)], "names": [(f"{who}_neutral", ("h", 128)) for who in people]}
    if hero in PORTRAIT_CASTS:
        people = PORTRAIT_CASTS[hero]
        return {"dilate": 9, "rows": [4, 4], "names": [(f"{who}_{m}", ("h", 128)) for m in ("neutral", "moved") for who in people]}
    moods = ("neutral", "determined", "angry", "amused", "surprised", "pained", "soft", "flustered")
    return {"dilate": 9, "rows": [4, 4], "names": [(f"{hero}_{m}", ("h", 128)) for m in moods]}


# Heroes with faces beside the health bar. "head" is the square around the head on
# their portrait: left, top and size, as parts of the portrait's width. "talk" is the
# same for the dialogue box (left out: the whole width). "accent" lights the super face.
HUD_FACES = {
    "renji": {"head": (0.17, 0.02, 0.72), "accent": "ff8426"},
    "sakura": {"head": (0.06, 0.09, 0.80), "accent": "ff7eb6"},
    "volt": {"head": (0.11, 0.10, 0.78), "accent": "38dbff"},
    "kuro": {"head": (0.23, 0.04, 0.62), "accent": "f5405e"},
    "ignis": {"head": (0.21, 0.04, 0.64), "accent": "ff5a1e", "talk": (0.12, 0.0, 0.80)},
}
# How far down the dialogue box's square starts, as a part of the portrait's width, for
# people whose portrait is taller than most and has room above the head.
TALK_FROM = {"suzu": 0.12, "tailor": 0.14, "tam": 0.16, "lio": 0.24, "nao": 0.1, "shepherd": 0.1, "ten": 0.1, "nine": 0.1, "edda": 0.1}
# Which painted mood each health bar face comes from.
HUD_MOODS = {"normal": "neutral", "hurt": "pained", "down": "pained", "super": "angry"}
# The window shows three real pixels per game pixel at 1080p, so faces are made three
# times the size they are drawn at.
SHARP = 3
TALK_SIZE = 34 * SHARP  # the dialogue box
HUD_SIZES = {"": (31, 31), "_menu": (22, 22), "_bench": (13, 14)}  # health bar, gear page, resting hero


def portrait_busts(sheet, names):
    """The painted portraits at full size, without the stray specks around them."""
    img = load_sheet(os.path.join(SRC, f"portraits_{sheet}.png"))
    solid = np.array(img)[..., 3] > 128
    boxes = sorted(components(np.array(img)[..., 3], 9), key=lambda o: o[0].start + o[0].stop)
    across = len(names) if sheet in PORTRAIT_ROWS else 4
    boxes = [o for i in range(0, len(names), across) for o in sorted(boxes[i:i + across], key=lambda o: o[1].start)]
    busts = {}
    for name, o in zip(names, boxes):
        rows = np.nonzero(solid[o].mean(axis=1) > 0.5)[0]
        cols = np.nonzero(solid[o].mean(axis=0) > 0.5)[0]
        x, y = o[1].start, o[0].start
        # Two pixels in, so the soft edge of the rectangle is left out.
        busts[name] = img.crop((x + cols[0] + 2, y + rows[0] + 2, x + cols[-1] - 1, y + rows[-1] - 1)).convert("RGB")
    return busts


def square(bust, part):
    x, y, side = (round(v * bust.width) for v in part)
    side = min(side, bust.width - x, bust.height - y)
    return bust.crop((x, y, x + side, y + side))


def light_up(face, accent):
    """The super face: the dark backdrop glows in the hero's colour around the head."""
    a = np.array(face).astype(np.float32)
    dark = np.abs(a - a[4, 4]).max(axis=2) < 14
    labels, _ = ndi.label(dark)
    edge = np.concatenate([labels[0], labels[: a.shape[0] // 2, 0], labels[: a.shape[0] // 2, -1]])
    back = np.isin(labels, np.unique(edge[edge > 0]))
    glow = np.exp(-ndi.distance_transform_edt(back) / (face.width * 0.09)) * 0.85 + 0.1
    colour = np.array([int(accent[i:i + 2], 16) for i in (0, 2, 4)], np.float32)
    lit = a + (colour - a) * glow[..., None]
    a = np.where(back[..., None], lit, np.clip(a * 1.08, 0, 255))
    return Image.fromarray(a.astype(np.uint8))


def slice_portrait_faces(who, busts):
    """The calm bust, cropped square for the dialogue box, and the health bar faces."""
    look = HUD_FACES.get(who, {})
    os.makedirs(os.path.join(OUT, "portraits_talk"), exist_ok=True)
    talk = square(busts[f"{who}_neutral"], look.get("talk", (0, TALK_FROM.get(who, 0), 1)))
    talk.resize((TALK_SIZE, TALK_SIZE), Image.BOX).save(os.path.join(OUT, "portraits_talk", who + ".png"))
    if not look:
        return
    os.makedirs(os.path.join(OUT, "portraits_hud"), exist_ok=True)
    for mood, painted in HUD_MOODS.items():
        face = square(busts[f"{who}_{painted}"], look["head"])
        if mood == "super":
            face = light_up(face, look["accent"])
        elif mood == "down":
            grey = np.array(face.convert("L")).astype(np.float32)[..., None]
            face = Image.fromarray((grey * np.array([0.52, 0.56, 0.66])).astype(np.uint8))
        for ending, (w, h) in HUD_SIZES.items():
            if ending and mood not in ("normal", "down"):
                continue
            cut = round(face.width * (1 - w / h) / 2)
            piece = face.crop((cut, 0, face.width - cut, face.height)).resize((w * SHARP, h * SHARP), Image.BOX)
            piece.save(os.path.join(OUT, "portraits_hud", f"{who}_{mood}{ending}.png"))


if __name__ == "__main__":
    wanted = sys.argv[1:]
    if not wanted:
        wanted = [s for s in SHEETS if os.path.exists(os.path.join(SRC, s + ".png"))]
        for f in sorted(os.listdir(SRC)):
            if f.startswith("portraits_") and f.endswith(".png") and f[:-4] not in SHEETS:
                wanted.append(f[:-4])
    for s in wanted:
        if s in SHEETS:
            slice_sheet(s, SHEETS[s])
        elif s.startswith("portraits_"):
            hero = s[len("portraits_"):]
            spec = portrait_spec(hero)
            slice_sheet(s, spec)
            busts = portrait_busts(hero, [n for n, _ in spec["names"]])
            for who in PORTRAIT_CASTS.get(hero, PORTRAIT_ROWS.get(hero, (hero,))):
                slice_portrait_faces(who, busts)
        else:
            raise SystemExit(f"unknown sheet {s}")
    build_number_strips()
