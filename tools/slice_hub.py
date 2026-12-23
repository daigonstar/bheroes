"""Cut Robb's hub sheets (art_source/hub/*.png) into the files the hub uses.

    python3 tools/slice_hub.py               every sheet that's there
    python3 tools/slice_hub.py hub_panels    just one
    ... --out DIR                            write somewhere else, to look first

Needs Pillow, numpy and scipy. Prompts and layouts: docs/hub_sprite_prompts.md.
Pieces are named in reading order (rows top to bottom, left to right), so a
sheet with a missing or extra piece stops with a message instead of shifting
every name.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.join(ROOT, "art_source", "hub")
TEXTURES = os.path.join(ROOT, "assets", "textures", "hub")
DECOR = os.path.join(ROOT, "assets", "decor", "hub")
CITY_MAP = os.path.join(ROOT, "assets", "ui", "map")

# rows: how many pieces are in each row. Sizes are in finished pixels.
SHEETS = {
    # tiling textures: the middle of each swatch, squeezed to a square
    "hub_surfaces": {
        "out": TEXTURES, "rows": [4, 4, 3], "trim": 0.03,
        "pieces": [("bunker_wall", (80, 80)), ("rock", (80, 80)), ("floor_plate", (40, 40)), ("steel", (40, 40)),
                   ("planks", (40, 40)), ("planks_dark", (40, 40)), ("tatami", (40, 40)), ("wall_tiles", (40, 40)),
                   ("rug", (40, 40)), ("quilt", (20, 20)), ("leather", (20, 20))]},
    # pictures on the furniture: exactly this size, so one of their pixels is one game
    # pixel in the room (same numbers in make_hub_textures.py)
    "hub_panels": {
        "out": TEXTURES, "rows": [3, 5, 4, 6], "trim": 0.0,
        "pieces": [("noren", (65, 26)), ("menu_board", (80, 24)), ("mission_wall", (85, 55)),
                   ("shelf_bottles", (60, 52)), ("shelf_books", (60, 52)), ("photo_wall", (39, 26)),
                   ("poster_fight", (24, 34)), ("poster_band", (24, 34)),
                   ("screen_map", (26, 17)), ("screen_comms", (26, 17)), ("screen_text", (26, 17)),
                   ("screen_static", (26, 17)),
                   ("shelf_noodles", (30, 63)), ("shoji", (40, 80)), ("scroll", (13, 37)),
                   ("jukebox_face", (28, 43)), ("vending_face", (34, 62)), ("server_face", (25, 57))]},
    # loose props: this many pixels tall, width follows
    "hub_props": {
        "out": DECOR, "rows": [5, 5, 5, 3], "trim": 0.0,
        "pieces": [("counter_bowls", 24), ("sauce_caddy", 24), ("hanging_ladles", 40), ("steam_basket", 28),
                   ("lucky_cat", 24), ("floor_cushion", 14), ("takeout_boxes", 22), ("boots_pair", 18),
                   ("umbrella_stand", 44), ("ammo_case", 24), ("potted_plant", 44), ("hanging_plant", 40),
                   ("floor_lamp", 72), ("punch_bag", 80), ("cable_coil", 18), ("foreground_pipes", 40),
                   ("foreground_crates", 56), ("foreground_beam", 30)]},
    # the barracks and washroom
    "hub_rooms": {
        "out": TEXTURES, "rows": [2, 2], "trim": 0.0,
        "pieces": [("bath_mural", (108, 45)), ("rota_board", (45, 33)), ("runner_photos", (48, 30)), ("shower_curtain", (31, 62))]},
    "hub_props_2": {
        "out": DECOR, "rows": [5, 5, 4], "trim": 0.0,
        "pieces": [("bath_stool", 14), ("bath_bucket", 16), ("towel_pile", 18), ("rubber_duck", 10), ("slippers_pair", 8),
                   ("laundry_basket", 26), ("kit_bag", 24), ("guitar", 44), ("card_game", 10), ("tin_radio", 16),
                   ("mop_and_pail", 56), ("fire_bucket", 20), ("candle_jars", 14), ("foreground_bunk", 60)]},
    # the city map screen
    "map_icons": {
        "out": CITY_MAP, "rows": [5], "trim": 0.0,
        "pieces": [("marker_dark", 11), ("marker_open", 17), ("marker_ours", 17), ("marker_home", 13), ("cursor", 31)]},
    "map_wards": {
        "out": CITY_MAP, "rows": [4, 4, 3], "trim": 0.0,
        "pieces": [("ward_" + w, (96, 54)) for w in (
            "cinder_ward", "ward7", "dock19", "foundry", "ward3", "monorail", "temple", "archon_spire",
            "flooded_metro", "aqueduct", "old_vault")]},
}


def find_pieces(alpha, rows):
    """Boxes (x0, y0, x1, y1) in reading order. Parts close together count as one
    piece; the gap is widened until the count matches the layout."""
    want = sum(rows)
    solid = alpha > 100
    counts = []
    for reach in (2, 4, 7, 11, 16, 22):
        labels, _ = ndi.label(ndi.binary_dilation(solid, iterations=reach))
        boxes = []
        for ys, xs in ndi.find_objects(labels):
            yy, xx = np.nonzero(solid[ys, xs])
            if len(yy) >= alpha.size * 0.00012:  # smaller than this is a stray speck
                boxes.append((xs.start + xx.min(), ys.start + yy.min(), xs.start + xx.max() + 1, ys.start + yy.max() + 1))
        counts.append(len(boxes))
        if len(boxes) == want:
            boxes.sort(key=lambda b: (b[1] + b[3]) / 2)
            out, at = [], 0
            for n in rows:
                out += sorted(boxes[at:at + n])
                at += n
            return out
    raise SystemExit(f"  found {counts} pieces at wider and wider gaps, but the layout has {want}. "
                     "Check for pieces that touch, or that are missing.")


def shrink(img, size):
    """Box filter with colours weighted by alpha, then hard edges."""
    a = np.asarray(img.convert("RGBA")).astype(np.float32)
    a[..., :3] *= a[..., 3:] / 255.0
    parts = [Image.fromarray(a[..., i]).resize(size, Image.BOX) for i in range(4)]
    r, g, b, al = (np.asarray(p) for p in parts)
    k = np.maximum(al, 1.0) / 255.0
    out = np.stack([r / k, g / k, b / k, np.where(al > 110, 255, 0)], -1)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def slice_sheet(name, spec, out_dir):
    img = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
    print(name)
    boxes = find_pieces(np.asarray(img)[..., 3], spec["rows"])
    os.makedirs(out_dir, exist_ok=True)
    for (piece, size), (x0, y0, x1, y1) in zip(spec["pieces"], boxes):
        tx, ty = round((x1 - x0) * spec["trim"]), round((y1 - y0) * spec["trim"])
        part = img.crop((x0 + tx, y0 + ty, x1 - tx, y1 - ty))
        if isinstance(size, int):
            size = (max(1, round(part.width * size / part.height)), size)
        shrink(part, size).save(os.path.join(out_dir, piece + ".png"))
        print(f"  {piece:18} {size[0]} x {size[1]}")


def main():
    args = sys.argv[1:]
    out = None
    if "--out" in args:
        i = args.index("--out")
        out = args[i + 1]
        del args[i:i + 2]
    found = [n for n in (args or SHEETS) if os.path.exists(os.path.join(SRC, n + ".png"))]
    if not found:
        raise SystemExit(f"No sheets yet. Save them as {', '.join(n + '.png' for n in SHEETS)} in art_source/hub/")
    for name in found:
        slice_sheet(name, SHEETS[name], out or SHEETS[name]["out"])


if __name__ == "__main__":
    main()
