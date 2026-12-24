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
"fit" sheets (icons) instead fit every piece inside a square of that many pixels.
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
    "portraits_hud": {
        "dilate": 9,
        "rows": [4, 4, 4],
        "names": [(f"{h}_{m}", 32 / 530) for h in ("renji", "sakura", "ignis")
                  for m in ("normal", "hurt", "down", "super")],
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
    "ui_dialogue": {
        "dilate": 9,
        "rows": [1, 1, 5, 3],
        "names": [
            ("dialogue_box", 0.1867), ("comms_box", 0.1867),
            ("name_plate", 0.1), ("name_plate_enemy", 0.1),
            ("advance_1", 0.1), ("advance_2", 0.1), ("advance_3", 0.1),
            ("choice_box", 0.1867), ("choice_box_lit", 0.1867), ("shout_burst", 0.1867),
        ],
    },
    "ui_boss": {
        "dilate": 9,
        "rows": [1, 1, 1, 1, 1, 3, 1],
        "names": [
            ("boss_frame", 0.147), ("boss_fill", 0.147), ("boss_trail", 0.147),
            ("poise_fill", 0.147), ("poise_trail", 0.147),
            ("boss_emblem", 0.07), ("phase_notch", 0.04), ("warning_strip", 0.147),
            ("boss_card", 0.25),
        ],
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
}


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
    img = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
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


if __name__ == "__main__":
    wanted = sys.argv[1:] or list(SHEETS)
    for s in wanted:
        slice_sheet(s, SHEETS[s])
    build_number_strips()
