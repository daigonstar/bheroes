#!/usr/bin/env python3
"""Pure-Pillow character sprite-sheet packer compatible with pack_hero_sheets.py manifests.

    python3 tools/pack_ward3_sprites.py art_source/enemies/containment_warden/manifest.json

Reads a manifest.json, detects rows and frames by alpha channel, scales each
sheet so its reference standing pose matches `height` game pixels (at density 3),
packs trimmed frames into a compact atlas (`sheet.png`), and writes `anims.json`
in the exact format read by `scripts/core/sprite_sheet.gd`.
"""
import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
DENSITY = 3


def _spans(occupied: list[bool], min_gap: int, min_len: int) -> list[tuple[int, int]]:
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


def slice_sheet(path: Path, row_counts: list[int], alpha_thresh: int = 16) -> list[list[Image.Image]]:
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    data = im.getchannel("A").tobytes()

    row_on = [any(data[y * w + x] > alpha_thresh for x in range(w)) for y in range(h)]
    rows = _spans(row_on, min_gap=8, min_len=24)
    if len(rows) != len(row_counts):
        for g in [4, 2, 1, 0, 12, 18]:
            trial = _spans(row_on, min_gap=g, min_len=24)
            if len(trial) == len(row_counts):
                rows = trial
                break
    while len(rows) < len(row_counts) and rows:
        widest_i = max(range(len(rows)), key=lambda i: rows[i][1] - rows[i][0])
        a, b = rows[widest_i]
        margin = max(24, (b - a) // 4)
        counts_y = [sum(1 for x in range(w) if data[y * w + x] > alpha_thresh) for y in range(a + margin, b - margin)]
        split_y = a + margin + min(range(len(counts_y)), key=lambda i: counts_y[i])
        rows = rows[:widest_i] + [(a, split_y), (split_y, b)] + rows[widest_i + 1:]
    if len(rows) != len(row_counts):
        raise ValueError(f"{path.name}: expected {len(row_counts)} rows, found {len(rows)}: {rows}")

    out: list[list[Image.Image]] = []
    for r_idx, ((y0, y1), expected) in enumerate(zip(rows, row_counts)):
        col_on = [any(data[y * w + x] > alpha_thresh for y in range(y0, y1)) for x in range(w)]
        cols = _spans(col_on, min_gap=10, min_len=16)
        if len(cols) != expected:
            # Adapt gap threshold down for tight slash arcs, or up for scattered dissolve frames.
            candidates = [8, 6, 4, 2, 1, 0, 14, 18, 24, 32, 44, 60, 80]
            for g in candidates:
                trial = _spans(col_on, min_gap=g, min_len=12)
                if len(trial) == expected:
                    cols = trial
                    break
        while len(cols) < expected and cols:
            # Split the widest span at its lowest-density valley (handles overlapping slash tips).
            widest_i = max(range(len(cols)), key=lambda i: cols[i][1] - cols[i][0])
            a, b = cols[widest_i]
            margin = max(20, (b - a) // 5)
            counts_x = [sum(1 for y in range(y0, y1) if data[y * w + x] > alpha_thresh) for x in range(a + margin, b - margin)]
            split_x = a + margin + min(range(len(counts_x)), key=lambda i: counts_x[i])
            cols = cols[:widest_i] + [(a, split_x), (split_x, b)] + cols[widest_i + 1:]
        if len(cols) != expected:
            raise ValueError(f"{path.name} row {r_idx}: expected {expected} frames, found {len(cols)}: {cols}")
        row_imgs: list[Image.Image] = []
        for x0, x1 in cols:
            crop = im.crop((x0, y0, x1, y1))
            bbox = crop.getchannel("A").point(lambda v: 255 if v > alpha_thresh else 0).getbbox()
            row_imgs.append(crop.crop(bbox) if bbox else crop)
        out.append(row_imgs)
    return out


def pack_manifest(manifest_path: Path) -> None:
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    base_dir = manifest_path.parent
    out_dir = ROOT / manifest["output"]
    out_dir.mkdir(parents=True, exist_ok=True)

    cell_w, cell_h = int(manifest["cell"][0]), int(manifest["cell"][1])
    anchor_x, anchor_y = int(manifest["anchor"][0]), int(manifest["anchor"][1])
    target_h_px = int(manifest["height"]) * DENSITY

    # Collect scaled frames per animation: list of (anim_name, fps, loop, frames[(img, left_gp, top_gp)])
    anims_data: list[dict] = []
    row_index = 0

    for sheet_spec in manifest["sheets"]:
        sheet_file = base_dir / sheet_spec["file"]
        if not sheet_file.exists():
            print(f"  skip  {sheet_file.name} (not present yet)")
            continue
        row_counts = [sum(int(seg["frames"]) for seg in row_segs) for row_segs in sheet_spec["rows"]]
        sliced_rows = slice_sheet(sheet_file, row_counts)

        ref_r, ref_c = sheet_spec.get("ref", [0, 0])
        ref_h = sliced_rows[ref_r][ref_c].height
        scale = (target_h_px / max(1, ref_h)) * float(sheet_spec.get("scale_fix", 1.0))

        for row_segs, frames_raw in zip(sheet_spec["rows"], sliced_rows):
            cursor = 0
            for seg in row_segs:
                count = int(seg["frames"])
                seg_raw = frames_raw[cursor:cursor + count]
                cursor += count
                if seg.get("skip"):
                    continue

                packed_frames = []
                for img in seg_raw:
                    # Round to integer game pixels so atlas regions are exact at density DENSITY.
                    gw = max(1, round((img.width * scale) / DENSITY))
                    gh = max(1, round((img.height * scale) / DENSITY))
                    gw = min(gw, cell_w)
                    gh = min(gh, cell_h)
                    scaled = img.resize((gw * DENSITY, gh * DENSITY), Image.Resampling.LANCZOS)
                    left = max(0, min(cell_w - gw, anchor_x - gw // 2))
                    top = max(0, min(cell_h - gh, anchor_y - gh))
                    packed_frames.append((scaled, gw, gh, left, top))

                anims_data.append({
                    "name": seg["name"],
                    "row": row_index,
                    "frames": count,
                    "fps": seg.get("fps", 10),
                    "loop": bool(seg.get("loop", False)),
                    "items": packed_frames,
                })
                row_index += 1

    if not anims_data:
        raise RuntimeError(f"No source PNGs found for {manifest_path}")

    # Shelf-pack all frames into a compact atlas (coordinates in game pixels, pixels at DENSITY).
    max_atlas_w = 1024
    cx, cy, shelf_h = 0, 0, 0
    placements: list[tuple[Image.Image, int, int]] = []
    out_anims: dict = {}

    for anim in anims_data:
        boxes = []
        for img, gw, gh, left, top in anim["items"]:
            if cx + gw > max_atlas_w and cx > 0:
                cx = 0
                cy += shelf_h
                shelf_h = 0
            placements.append((img, cx, cy))
            boxes.append([cx, cy, gw, gh, left, top])
            cx += gw
            shelf_h = max(shelf_h, gh)
        out_anims[anim["name"]] = {
            "row": anim["row"],
            "frames": anim["frames"],
            "fps": anim["fps"],
            "loop": anim["loop"],
            "boxes": boxes,
        }

    # "reuse": animations put together from frames that are painted already, so a move
    # can have a look of its own without a new sheet: name -> fps, loop, from [[animation, frame], ...]
    for name, spec in manifest.get("reuse", {}).items():
        if name in out_anims:
            continue  # a painted one has arrived since
        out_anims[name] = {
            "row": len(out_anims),
            "frames": len(spec["from"]),
            "fps": spec.get("fps", 10),
            "loop": bool(spec.get("loop", False)),
            "boxes": [out_anims[anim]["boxes"][i] for anim, i in spec["from"]],
        }

    atlas_w = max(x + (img.width // DENSITY) for img, x, _ in placements)
    atlas_h = cy + shelf_h
    atlas = Image.new("RGBA", (atlas_w * DENSITY, atlas_h * DENSITY), (0, 0, 0, 0))
    for img, gx, gy in placements:
        atlas.paste(img, (gx * DENSITY, gy * DENSITY))

    atlas.save(out_dir / "sheet.png")
    meta = {
        "id": manifest["id"],
        "source": f"{manifest_path.relative_to(ROOT)} (built by tools/pack_ward3_sprites.py)",
        "sheet": "sheet.png",
        "density": DENSITY,
        "cell_w": cell_w,
        "cell_h": cell_h,
        "anchor_x": anchor_x,
        "anchor_y": anchor_y,
        "animations": out_anims,
    }
    (out_dir / "anims.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    total_frames = sum(a["frames"] for a in anims_data)
    print(f"Packed {manifest['id']}: {len(anims_data)} anims, {total_frames} frames -> {out_dir.relative_to(ROOT)} ({atlas_w * DENSITY}x{atlas_h * DENSITY}px)")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python3 tools/pack_ward3_sprites.py <manifest.json>")
        sys.exit(1)
    pack_manifest(Path(sys.argv[1]).resolve())
