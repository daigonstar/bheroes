"""Slice Robb's Cinder Ward tile sheets into game-ready pixel art.

The sheets in art_source/tilesets/cinder_ward/ are drawn large (each art pixel
is roughly 4 to 7 screen pixels, and the street sheet has a cyan guide grid
baked in). This script:
  1. removes the guide grid,
  2. scales every sheet down so one art pixel is one pixel (cells become 40 px),
  3. writes 2x versions (one art pixel = 2 game pixels, cells 80 px, which
     matches the 72 px heroes) as named pieces in assets/tiles/cinder_ward/,
  4. writes every piece at 1x into assets/textures/cinder_ward/ (with alpha,
     for the textured 3D set: cutout cards, glowing signs, fitted panels),
     plus opaque tileable textures for walls, pavement, kerb and road,
  5. writes pieces.json with each piece's size and opaque bounding box.

    python tools/slice_cinder_tiles.py      (needs Pillow and numpy)
"""
import json
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.join(ROOT, "art_source", "tilesets", "cinder_ward")
OUT = os.path.join(ROOT, "assets", "tiles", "cinder_ward")
TEX = os.path.join(ROOT, "assets", "textures", "cinder_ward")
CELL = 40  # art pixels per sheet cell
GAME_SCALE = 2

# sheet: (file, columns, rows). Cells are scaled to CELL x CELL art pixels.
SHEETS = {
    "street": ("street_sheet.png", 16, 8),
    "industrial": ("industrial_sheet.png", 10.667, 8),
    "tunnel": ("tunnel_sheet.png", 8, 8),
    "rooftop": ("rooftop_sheet.png", 8, 8),
}

# name: (sheet, col, row, cols, rows) in cells.
PIECES = {
    # street sheet
    "asphalt_puddles": ("street", 0, 0, 4, 2),
    "curb_a": ("street", 4, 0, 2, 1),
    "curb_b": ("street", 6, 0, 2, 1),
    "curb_drain": ("street", 8, 0, 2, 1),
    "curb_cracked": ("street", 6, 1, 2, 1),
    "curb_drain_b": ("street", 8, 1, 2, 1),
    "puddle_decals": ("street", 4, 1, 2, 1),
    "roof_zigzag": ("street", 10, 0, 4, 1),
    "plate": ("street", 14, 0, 2, 2),
    "shutter_1": ("street", 0, 2, 1, 1),
    "shutter_2": ("street", 1, 2, 1, 1),
    "shutter_3": ("street", 2, 2, 1, 1),
    "shutter_4": ("street", 3, 2, 1, 1),
    "counter_1": ("street", 0, 3, 1, 1),
    "counter_2": ("street", 1, 3, 1, 1),
    "counter_3": ("street", 2, 3, 1, 1),
    "counter_4": ("street", 3, 3, 1, 1),
    "scaffold": ("street", 4, 2, 2, 1),
    "brick_wall": ("street", 6, 2, 2, 1),
    "concrete_wall": ("street", 8, 2, 2, 1),
    "sign_kanji_orange": ("street", 10, 2, 1, 1),
    "sign_neon_orange": ("street", 11, 2, 1, 1),
    "sign_vent_pink": ("street", 12, 2, 1, 1),
    "junction_a": ("street", 13, 2, 1, 1),
    "pipe_frame": ("street", 14, 2, 2, 1),
    "sign_cyan_pink": ("street", 10, 3, 1, 1),
    "sign_neon_red_cyan": ("street", 11, 3, 1, 1),
    "cables_hang": ("street", 12, 3, 1, 1),
    "junction_b": ("street", 13, 3, 1, 1),
    "neon_frame": ("street", 14, 3, 2, 1),
    "awning_orange": ("street", 4, 3, 1, 1),
    "awning_teal": ("street", 5, 3, 1, 1),
    "awning_cloth": ("street", 6, 3, 1, 1),
    "awning_red": ("street", 7, 3, 1, 1),
    "canopy_orange": ("street", 4, 3, 1, 0.55),
    "canopy_teal": ("street", 5, 3, 1, 0.55),
    "lanterns": ("street", 8, 3, 2, 1),
    "pipes": ("street", 0, 4, 4, 2),
    "ac_1": ("street", 4, 4, 1, 1),
    "ac_2": ("street", 5, 4, 1, 1),
    "ac_3": ("street", 4, 5, 1, 1),
    "ac_4": ("street", 5, 5, 1, 1),
    "duct": ("street", 6, 4, 2, 2),
    "rail_mesh_a": ("street", 8, 4, 2, 1),
    "rail_mesh_b": ("street", 8, 5, 2, 1),
    "rail_bars_a": ("street", 10, 4, 2, 1),
    "rail_bars_b": ("street", 10, 5, 2, 1),
    "ladder_long": ("street", 12, 4, 1, 2),
    "ladder_short": ("street", 13, 4, 1, 2),
    "stairs_up": ("street", 14, 4, 2, 1),
    "stairs_down": ("street", 14, 5, 2, 1),
    "girders": ("street", 0, 6, 2, 2),
    "corrugated": ("street", 2, 6, 2, 2),
    "cables_a": ("street", 4, 6, 2, 1),
    "cables_b": ("street", 6, 6, 2, 1),
    "fence_chain": ("street", 4, 7, 2, 1),
    "fence_wood": ("street", 6, 7, 2, 1),
    "rain": ("street", 8, 6, 4, 1),
    "debris": ("street", 8, 7, 2, 1),
    "crates": ("street", 10, 7, 1, 1),
    "trash_can": ("street", 11, 7, 1, 1),
    "stall_a": ("street", 12, 6, 1, 2),
    "stall_b": ("street", 13, 6, 1, 2),
    # rooftop sheet
    "catwalk_1": ("rooftop", 0, 2, 1, 1),
    "catwalk_2": ("rooftop", 1, 2, 1, 1),
    "catwalk_ladder": ("rooftop", 2, 2, 1, 1),
    "catwalk_3": ("rooftop", 3, 2, 1, 1),
    "corrugated_sheet": ("rooftop", 0, 0, 2, 1),
    # industrial sheet
    "rivet_plate": ("industrial", 0, 0, 1, 1),
    # tunnel sheet
    "tunnel_arch": ("tunnel", 0, 0, 2, 1),
    "tunnel_wall_a": ("tunnel", 0, 1, 2, 1),
    "tunnel_wall_b": ("tunnel", 4, 1, 2, 1),
    "rail_track": ("tunnel", 0, 2.15, 1, 0.85),
    "rail_bumper": ("tunnel", 7, 2, 1, 1),
    "tunnel_catwalk": ("tunnel", 0, 3, 1, 0.8),
    "tunnel_catwalk_ladder": ("tunnel", 2, 3, 1, 1),
    "fluoro": ("tunnel", 0, 4, 1, 0.35),
    "fluoro_warm": ("tunnel", 1, 4, 1, 0.35),
    "cage_lamps": ("tunnel", 2, 4, 1, 0.6),
    "red_lamps": ("tunnel", 3, 4, 1, 0.7),
    "tunnel_pipes": ("tunnel", 4, 4, 1, 0.8),
    "tunnel_junction": ("tunnel", 5, 4, 1, 0.8),
    "tunnel_cables": ("tunnel", 6, 4, 2, 0.8),
    "door_vault": ("tunnel", 0, 4.8, 1, 0.8),
    "door_orange": ("tunnel", 1, 4.8, 1, 0.8),
    "door_hazard": ("tunnel", 2, 4.8, 1, 0.8),
    "door_grey": ("tunnel", 3, 4.8, 1, 0.8),
    "graffiti_a": ("tunnel", 4, 4.8, 1, 0.8),
    "graffiti_b": ("tunnel", 5, 4.8, 1, 0.8),
    "warn_wall": ("tunnel", 6, 4.8, 1, 0.8),
    "graffiti_c": ("tunnel", 7, 4.8, 1, 0.8),
    "leak_wall": ("tunnel", 6, 5.65, 1, 0.85),
    "rubble_a": ("tunnel", 0, 6.35, 1, 0.65),
    "rubble_b": ("tunnel", 1, 6.35, 1, 0.65),
    "rubble_c": ("tunnel", 4, 6.35, 1, 0.65),
    "rubble_d": ("tunnel", 6, 6.4, 1, 0.6),
    "pipe_run": ("tunnel", 0, 7.2, 1, 0.8),
    "pipe_fan": ("tunnel", 6, 7.2, 1, 0.8),
    # industrial sheet
    "plate_frame": ("industrial", 3, 0, 1, 1),
    "hazard_edge": ("industrial", 0, 1.3, 1, 0.7),
    "concrete_slab": ("industrial", 0, 2, 1, 1),
    "concrete_cracked": ("industrial", 3, 2, 1, 1),
    "fence_panel": ("industrial", 0, 3, 1, 1),
    "fence_barbed": ("industrial", 2, 3, 1, 1),
    "xbrace": ("industrial", 3, 4, 1, 1),
    "cable_tray": ("industrial", 0, 5.2, 1, 0.55),
    "insulators_a": ("industrial", 0, 6, 1, 1),
    "insulators_b": ("industrial", 1, 6, 1, 1),
    "junction_box": ("industrial", 3, 6, 1, 1),
    "junction_spark": ("industrial", 4, 6, 1, 1),
    "panel_ctrl": ("industrial", 0, 7, 1, 1),
    "panel_valve": ("industrial", 1, 7, 1, 1),
    "vent_grille": ("industrial", 4, 7, 1, 1),
    "neon_circuit": ("industrial", 8.5, 7, 1, 1),
    # rooftop sheet
    "girder": ("rooftop", 0, 1, 1, 1),
    "xframe": ("rooftop", 2, 1, 1, 1),
    "hazard_frame": ("rooftop", 6, 1, 1, 1),
    "roof_stairs": ("rooftop", 6, 2, 1, 1),
    "antenna_a": ("rooftop", 0, 3, 1, 1),
    "antenna_b": ("rooftop", 1, 3, 1, 1),
    "antenna_c": ("rooftop", 2, 3, 1, 1),
    "antenna_d": ("rooftop", 3, 3, 1, 1),
    "dish_a": ("rooftop", 0, 4, 1, 1),
    "dish_b": ("rooftop", 2, 4, 1, 1),
    "dish_c": ("rooftop", 6, 4, 1, 1),
    "radar": ("rooftop", 7, 4, 1, 1),
    "tarp": ("rooftop", 0, 5, 1, 1),
    "coil_pink": ("rooftop", 0, 6, 1, 1),
    "coil_cyan": ("rooftop", 1, 6, 1, 1),
    "coil_red": ("rooftop", 2, 6, 1, 1),
    "coil_blue": ("rooftop", 3, 6, 1, 1),
    "smoke_vent": ("rooftop", 4, 6, 1, 1),
    "cabinets": ("rooftop", 5, 6, 1, 1),
    "alarm_light": ("rooftop", 6, 6, 1, 1),
    "beacons_red": ("rooftop", 7, 6, 1, 1),
    "parapet_a": ("rooftop", 0, 7, 1, 1),
    "parapet_b": ("rooftop", 1, 7, 1, 1),
    "roof_edge": ("rooftop", 5, 7, 1, 1),
}

# Opaque tiling textures for the 3D set (1x art pixels): name: (piece, rows or None).
TEXTURES = {
    "brick": ("brick_wall", None),
    "concrete": ("concrete_wall", None),
    "metal": ("rivet_plate", None),
    "corrugated": ("corrugated_sheet", None),
    "asphalt": ("asphalt_puddles", None),
    "paving": ("curb_a", (0, 12)),
    "kerb": ("curb_a", (12, 22)),
    "tunnel_tiles": ("tunnel_wall_a", None),
    "slab": ("concrete_slab", None),
    "plate": ("plate_frame", None),
}


def remove_grid(a):
    """Paint over the semi-transparent cyan guide lines with neighbouring pixels."""
    cy = (a[..., 1] - a[..., 0] > 15) & (a[..., 2] - a[..., 0] > 8) & (a[..., 3] < 200) & (a[..., 3] > 20)
    cols = np.where(cy.mean(0) > 0.3)[0]
    rows = np.where(cy.mean(1) > 0.3)[0]
    for axis, lines in ((1, cols), (0, rows)):
        for group in np.split(lines, np.where(np.diff(lines) > 1)[0] + 1):
            if len(group) == 0:
                continue
            lo, hi = group[0] - 1, group[-1] + 2  # one pixel of anti-aliasing each side
            mid = (lo + hi) // 2
            for i in range(lo, hi):
                src = lo - 1 if i < mid else hi
                if axis == 1:
                    a[:, i] = a[:, src]
                else:
                    a[i, :] = a[src, :]
    return a


def to_art_pixels(path, cols, rows):
    a = np.asarray(Image.open(path).convert("RGBA")).astype(np.int32)
    a = remove_grid(a)
    # premultiply so transparent pixels do not bleed into the edges
    rgb = a[..., :3] * a[..., 3:4] // 255
    pm = np.dstack([rgb, a[..., 3]]).astype(np.uint8)
    size = (round(cols * CELL), round(rows * CELL))
    small = np.asarray(Image.fromarray(pm, "RGBA").resize(size, Image.BOX)).astype(np.int32)
    alpha = small[..., 3]
    out = np.zeros_like(small)
    keep = alpha >= 110
    out[..., :3] = np.where(keep[..., None], np.clip(small[..., :3] * 255 // np.maximum(alpha, 1)[..., None], 0, 255), 0)
    out[..., 3] = np.where(keep, 255, 0)
    return out.astype(np.uint8)


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TEX, exist_ok=True)
    sheets = {}
    for name, (fn, cols, rows) in SHEETS.items():
        sheets[name] = to_art_pixels(os.path.join(SRC, fn), cols, rows)
        Image.fromarray(sheets[name], "RGBA").resize(
            (sheets[name].shape[1] * GAME_SCALE, sheets[name].shape[0] * GAME_SCALE), Image.NEAREST
        ).save(os.path.join(OUT, f"atlas_{name}.png"))
    manifest = {}
    art = {}
    for name, (sheet, c, r, w, h) in PIECES.items():
        a = sheets[sheet][round(r * CELL):round((r + h) * CELL), round(c * CELL):round((c + w) * CELL)]
        art[name] = a
        img = Image.fromarray(a, "RGBA")
        bbox = img.getbbox() or (0, 0, 1, 1)
        img = img.crop(bbox)
        img.save(os.path.join(TEX, f"{name}.png"))
        img.resize((img.width * GAME_SCALE, img.height * GAME_SCALE), Image.NEAREST).save(
            os.path.join(OUT, f"{name}.png"))
        manifest[name] = {"size": [img.width * GAME_SCALE, img.height * GAME_SCALE],
                          "cell_offset": [bbox[0] * GAME_SCALE, bbox[1] * GAME_SCALE]}
    for tex, (piece, rows) in TEXTURES.items():
        a = art[piece] if rows is None else art[piece][rows[0]:rows[1]]
        img = Image.fromarray(a, "RGBA")
        img = img.crop(img.getbbox())
        # Textures must be opaque: fill any holes with the average colour.
        a = np.asarray(img).astype(np.int32)
        solid = a[..., 3] > 0
        mean = a[solid][:, :3].mean(0).astype(np.int32)
        a[~solid, :3] = mean
        a[..., 3] = 255
        Image.fromarray(a.astype(np.uint8), "RGBA").convert("RGB").save(os.path.join(TEX, f"{tex}.png"))
    with open(os.path.join(OUT, "pieces.json"), "w") as f:
        json.dump(manifest, f, indent=1, sort_keys=True)
    print(f"{len(sheets)} sheets, {len(manifest)} pieces, {len(TEXTURES)} textures")


if __name__ == "__main__":
    main()
