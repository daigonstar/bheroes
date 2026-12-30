#!/usr/bin/env python3
"""Slice art_source/npcs/ward3_people/people_1.png (4 rows x 10 frames) into
individual NPC sheets under assets/npcs/ward3_<name>/.

    python3 tools/pack_ward3_people.py
"""
import json
from pathlib import Path

from PIL import Image

from pack_ward3_sprites import DENSITY, ROOT, slice_sheet

SHEET = ROOT / "art_source/npcs/ward3_people/people_1.png"
PEOPLE = [
    ("ward3_kenji", 70),
    ("ward3_sato", 68),
    ("ward3_taro", 70),
    ("ward3_volunteer", 70),
]
CELL_W, CELL_H = 80, 96
ANCHOR_X, ANCHOR_Y = 40, 92


def pack_person(npc_id: str, height_gp: int, frames_raw: list[Image.Image]) -> None:
    out_dir = ROOT / "assets/npcs" / npc_id
    out_dir.mkdir(parents=True, exist_ok=True)
    ref_h = frames_raw[0].height
    scale = (height_gp * DENSITY) / max(1, ref_h)

    anims = [
        ("idle", frames_raw[0:4], 5, True),
        ("talk", frames_raw[4:10], 8, True),
    ]

    placements: list[tuple[Image.Image, int, int]] = []
    out_anims: dict = {}
    cx, cy, shelf_h = 0, 0, 0

    for row_idx, (name, raw_list, fps, loop) in enumerate(anims):
        boxes = []
        for img in raw_list:
            gw = max(1, min(CELL_W, round((img.width * scale) / DENSITY)))
            gh = max(1, min(CELL_H, round((img.height * scale) / DENSITY)))
            scaled = img.resize((gw * DENSITY, gh * DENSITY), Image.Resampling.LANCZOS)
            left = max(0, min(CELL_W - gw, ANCHOR_X - gw // 2))
            top = max(0, min(CELL_H - gh, ANCHOR_Y - gh))
            placements.append((scaled, cx, cy))
            boxes.append([cx, cy, gw, gh, left, top])
            cx += gw
            shelf_h = max(shelf_h, gh)
        out_anims[name] = {
            "row": row_idx,
            "frames": len(raw_list),
            "fps": fps,
            "loop": loop,
            "boxes": boxes,
        }
        cx = 0
        cy += shelf_h
        shelf_h = 0

    atlas_w = max(x + (img.width // DENSITY) for img, x, _ in placements)
    atlas_h = cy
    atlas = Image.new("RGBA", (atlas_w * DENSITY, atlas_h * DENSITY), (0, 0, 0, 0))
    for img, gx, gy in placements:
        atlas.paste(img, (gx * DENSITY, gy * DENSITY))
    atlas.save(out_dir / "sheet.png")

    meta = {
        "id": npc_id,
        "source": "art_source/npcs/ward3_people/people_1.png (built by tools/pack_ward3_people.py)",
        "sheet": "sheet.png",
        "density": DENSITY,
        "cell_w": CELL_W,
        "cell_h": CELL_H,
        "anchor_x": ANCHOR_X,
        "anchor_y": ANCHOR_Y,
        "animations": out_anims,
    }
    (out_dir / "anims.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"Packed {npc_id}: 10 frames -> {out_dir.relative_to(ROOT)} ({atlas_w * DENSITY}x{atlas_h * DENSITY}px)")


def main() -> None:
    rows = slice_sheet(SHEET, [10, 10, 10, 10])
    for (npc_id, height_gp), frames_raw in zip(PEOPLE, rows):
        pack_person(npc_id, height_gp, frames_raw)


if __name__ == "__main__":
    main()
