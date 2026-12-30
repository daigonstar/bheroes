#!/usr/bin/env python3
"""Cut Robb's two painted Ward-3 sheets into the ward's textures.

    python3 tools/slice_ward3.py      (needs Pillow)

    art_source/tilesets/ward3/ward3_surfaces.png   brick, roads, scar asphalt, bus, clinic vans, interiors
    art_source/tilesets/ward3/ward3_props.png      phone box, stopped clock, scar pylon, signs and props

Writes textures and pieces.json into assets/textures/ward3/.
"""
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SHEETS = ROOT / "art_source/tilesets/ward3"
OUT = ROOT / "assets/textures/ward3"
DENSITY = 4

# In reading order (3 rows of 4): name, width and height in wall pixels (20 to a metre), rim crop fraction
SURFACES = [
    ("brick_wet", 96, 96, 0.0),
    ("brick_posters", 96, 96, 0.0),
    ("road_wet", 128, 128, 0.02),
    ("road_scar", 128, 128, 0.02),
    ("bus_side", 96, 96, 0.0),
    ("van_white", 96, 96, 0.0),
    ("exchange_wall", 96, 96, 0.0),
    ("switchboard_wall", 96, 96, 0.0),
    ("school_wall", 96, 96, 0.0),
    ("school_floor", 96, 96, 0.02),
    ("balcony_metal", 96, 96, 0.0),
    ("barrier_concrete", 96, 96, 0.02),
]

# In reading order (rows of 6, 5, 5): name and height in wall pixels
PROPS = [
    ("phone_box", 54),
    ("stopped_clock", 60),
    ("blanket_table", 28),
    ("bus_shelter", 56),
    ("scar_pylon", 58),
    ("poster_board", 40),
    ("school_desk", 28),
    ("chalkboard", 44),
    ("patch_rack", 56),
    ("clinic_crates", 36),
    ("scar_chunk", 36),
    ("sign_ward3", 22),
    ("sign_intake", 22),
    ("sign_exchange", 22),
    ("sign_monorail", 22),
    ("sign_ashveil", 22),
]

LOUNGE_PROPS = [
    ("standing_printer", 34),
    ("lounge_table", 32),
    ("lounge_sink", 34),
]


def _spans(occupied: list[bool], min_gap: int = 8, min_len: int = 20) -> list[tuple[int, int]]:
    raw: list[tuple[int, int]] = []
    start = None
    for i, on in enumerate(occupied):
        if on and start is None:
            start = i
        elif not on and start is not None:
            raw.append((start, i))
            start = None
    if start is not None:
        raw.append((start, len(occupied)))
    merged: list[tuple[int, int]] = []
    for a, b in raw:
        if merged and a - merged[-1][1] <= min_gap:
            merged[-1] = (merged[-1][0], b)
        else:
            merged.append((a, b))
    return [(a, b) for a, b in merged if b - a >= min_len]


def find_pieces(path: Path, counts: list[int], alpha_thresh: int = 16) -> list[Image.Image]:
    im = Image.open(path).convert("RGBA")
    alpha = im.getchannel("A")
    w, h = im.size
    data = alpha.tobytes()

    row_on = [any(data[y * w + x] > alpha_thresh for x in range(w)) for y in range(h)]
    rows = _spans(row_on, min_gap=10, min_len=30)
    if len(rows) != len(counts):
        raise ValueError(f"{path.name}: expected {len(counts)} rows, found {len(rows)}: {rows}")

    pieces: list[Image.Image] = []
    for (y0, y1), expected in zip(rows, counts):
        col_on = [any(data[y * w + x] > alpha_thresh for y in range(y0, y1)) for x in range(w)]
        cols = _spans(col_on, min_gap=12, min_len=24)
        if len(cols) != expected:
            raise ValueError(f"{path.name}: row {y0}..{y1} expected {expected} pieces, found {len(cols)}: {cols}")
        for x0, x1 in cols:
            crop = im.crop((x0, y0, x1, y1))
            bbox = crop.getchannel("A").point(lambda v: 255 if v > alpha_thresh else 0).getbbox()
            pieces.append(crop.crop(bbox) if bbox else crop)
    return pieces


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    pieces_path = OUT / "pieces.json"
    sizes = json.loads(pieces_path.read_text()) if pieces_path.exists() else {}

    for piece, (name, w, h, crop_frac) in zip(find_pieces(SHEETS / "ward3_surfaces.png", [4, 4, 4]), SURFACES):
        if crop_frac > 0.0:
            dx = int(piece.width * crop_frac)
            dy = int(piece.height * crop_frac)
            piece = piece.crop((dx, dy, piece.width - dx, piece.height - dy))
        piece.resize((w, h), Image.Resampling.LANCZOS).convert("RGB").save(OUT / f"{name}.png")
        sizes[name] = {"size": [w * 2, h * 2]}

    for piece, (name, h) in zip(find_pieces(SHEETS / "ward3_props.png", [6, 5, 5]), PROPS):
        w = max(1, round(h * piece.width / piece.height))
        piece.resize((w * DENSITY, h * DENSITY), Image.Resampling.LANCZOS).save(OUT / f"{name}.png")
        sizes[name] = {"size": [w * 2, h * 2], "density": DENSITY}

    lounge_sheet = SHEETS / "ward3_lounge_props.png"
    if lounge_sheet.exists():
        for piece, (name, h) in zip(find_pieces(lounge_sheet, [3]), LOUNGE_PROPS):
            w = max(1, round(h * piece.width / piece.height))
            piece.resize((w * DENSITY, h * DENSITY), Image.Resampling.LANCZOS).save(OUT / f"{name}.png")
            sizes[name] = {"size": [w * 2, h * 2], "density": DENSITY}

    pieces_path.write_text(json.dumps(sizes, indent=1) + "\n")
    print(f"{len(SURFACES)} surfaces and {len(PROPS)} props in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
