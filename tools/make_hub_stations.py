"""Generate crisp pixel-art 2D sprites for every interactive station in the
bunker hub (assets/decor/hub/station_*.png) at 40 px/m scale so the 3D set
remains strictly the stage architecture.

Run from the repo root:
    python3 tools/make_hub_stations.py
"""
from __future__ import annotations

import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "decor", "hub")

INK = (16, 13, 24, 255)
SHADOW = (30, 26, 44, 255)
STEEL_DK = (58, 62, 78, 255)
STEEL = (98, 104, 124, 255)
STEEL_LT = (156, 164, 186, 255)
WOOD_DK = (68, 44, 30, 255)
WOOD = (112, 74, 48, 255)
WOOD_LT = (156, 108, 72, 255)
BRASS = (186, 142, 64, 255)
CREAM = (224, 214, 192, 255)
PAPER = (242, 238, 224, 255)
RED_DK = (118, 34, 38, 255)
RED = (196, 56, 54, 255)
AMBER = (255, 174, 72, 255)
AMBER_LT = (255, 224, 142, 255)
CYAN_DK = (34, 128, 162, 255)
CYAN = (76, 228, 255, 255)
CYAN_LT = (192, 248, 255, 255)
GREEN = (84, 226, 138, 255)
GREEN_DK = (36, 108, 66, 255)
VIOLET = (182, 104, 242, 255)
VIOLET_DK = (92, 46, 134, 255)
BLUE_DK = (36, 74, 124, 255)
BLUE_LT = (162, 210, 238, 255)
CORK = (144, 102, 62, 255)
CORK_DK = (104, 70, 42, 255)


def canvas(w: int, h: int) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def box(d: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int, fill, outline=INK):
    d.rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def make_workbench() -> Image.Image:
    """Weapon Upgrade Bench: pegboard with tools & blade rack, vice, glowing forge pad."""
    img, d = canvas(96, 74)
    # Pegboard backboard
    box(d, 6, 4, 89, 36, STEEL_DK)
    d.rectangle([9, 7, 86, 33], fill=(42, 44, 58, 255))
    # Overhead warm strip lamp
    box(d, 16, 2, 79, 6, STEEL)
    d.rectangle([20, 5, 75, 6], fill=AMBER_LT)
    # Pegboard holes
    for py in range(11, 31, 5):
        for px in range(13, 84, 6):
            d.point((px, py), fill=SHADOW)
    # Mounted katana silhouette & wrench on pegboard
    d.line([(16, 19), (56, 19)], fill=STEEL_LT, width=2)
    d.line([(28, 21), (55, 21)], fill=AMBER, width=1)
    box(d, 25, 16, 27, 23, BRASS, None)
    d.rectangle([15, 18, 24, 20], fill=RED_DK)
    # Calipers / wrench & core canisters on right
    box(d, 64, 12, 68, 28, STEEL_LT)
    box(d, 74, 14, 81, 28, CYAN_DK)
    d.rectangle([76, 16, 79, 25], fill=CYAN)
    # Heavy worktop & legs
    box(d, 2, 36, 93, 44, WOOD_LT)
    d.rectangle([3, 42, 92, 43], fill=WOOD_DK)
    box(d, 6, 44, 13, 72, STEEL_DK)
    box(d, 82, 44, 89, 72, STEEL_DK)
    # Under-shelf & drawers
    box(d, 14, 44, 44, 60, STEEL)
    box(d, 17, 47, 41, 51, STEEL_DK)
    d.rectangle([26, 48, 32, 49], fill=BRASS)
    box(d, 17, 53, 41, 57, STEEL_DK)
    d.rectangle([26, 54, 32, 55], fill=BRASS)
    box(d, 14, 64, 81, 68, WOOD)
    # Glowing calibration mat & vice on bench top
    box(d, 30, 34, 66, 37, CYAN_DK, INK)
    d.rectangle([33, 35, 63, 36], fill=CYAN)
    box(d, 10, 29, 22, 36, RED_DK)
    box(d, 12, 26, 20, 30, STEEL_LT)
    # Small anvil / core housing on right of bench
    box(d, 70, 30, 84, 36, STEEL)
    d.rectangle([74, 31, 80, 33], fill=AMBER)
    return img


def make_map_table() -> Image.Image:
    """Holo City Map Table with glowing amber skyline and Archon Spire."""
    img, d = canvas(88, 76)
    # Pedestal & base
    box(d, 24, 66, 63, 74, STEEL_DK)
    box(d, 34, 46, 53, 66, STEEL)
    # Table rim
    box(d, 8, 36, 79, 47, STEEL)
    d.rectangle([12, 39, 75, 42], fill=SHADOW)
    d.rectangle([14, 37, 73, 39], fill=AMBER)
    # Console buttons on rim
    for i, col in enumerate((AMBER, CYAN, AMBER_LT, CYAN, AMBER)):
        d.rectangle([22 + i * 10, 42, 26 + i * 10, 44], fill=col)
    # Holographic Neo-Kurokawa skyline & Archon Spire
    heights = [8, 14, 10, 20, 16, 30, 18, 12, 15, 9]
    for i, h in enumerate(heights):
        x0 = 16 + i * 6
        col = AMBER_LT if i == 5 else (AMBER if i % 2 == 0 else (210, 118, 36, 220))
        d.rectangle([x0, 36 - h, x0 + 4, 36], fill=col)
    # Spire needle
    d.line([(48, 4), (48, 36)], fill=AMBER_LT, width=2)
    d.rectangle([46, 2, 50, 6], fill=PAPER)
    return img


def make_save_terminal() -> Image.Image:
    """Beacon Save Terminal: steel ring cradling a glowing cyan crystal."""
    img, d = canvas(48, 78)
    # Base & pedestal
    box(d, 8, 68, 39, 76, STEEL_DK)
    d.rectangle([11, 66, 36, 68], fill=CYAN)
    box(d, 15, 42, 32, 66, STEEL)
    # Slanted console screen
    box(d, 12, 34, 35, 44, STEEL_DK)
    d.rectangle([15, 36, 32, 41], fill=CYAN)
    # Open steel ring arms
    d.line([(16, 34), (8, 18), (16, 6)], fill=STEEL_LT, width=3)
    d.line([(31, 34), (39, 18), (31, 6)], fill=STEEL_LT, width=3)
    # Floating cyan crystal
    d.polygon([(24, 8), (30, 19), (24, 30), (18, 19)], fill=CYAN, outline=INK)
    d.polygon([(24, 12), (27, 19), (24, 26), (21, 19)], fill=CYAN_LT)
    return img


def make_jukebox() -> Image.Image:
    """Classic rounded arch jukebox with neon violet/amber glow."""
    img, d = canvas(52, 74)
    # Arch top & cabinet body
    d.pieslice([4, 4, 47, 46], 180, 360, fill=WOOD, outline=INK)
    box(d, 4, 25, 47, 72, WOOD)
    # Neon tube arch
    d.arc([7, 7, 44, 44], 180, 360, fill=VIOLET, width=3)
    d.rectangle([7, 25, 9, 64], fill=AMBER)
    d.rectangle([42, 25, 44, 64], fill=AMBER)
    # Track display & turntable window
    box(d, 13, 16, 38, 34, SHADOW)
    d.ellipse([17, 19, 34, 32], fill=STEEL_DK, outline=CYAN)
    d.ellipse([23, 23, 28, 28], fill=AMBER)
    # Selection buttons
    box(d, 13, 37, 38, 45, STEEL_DK)
    for i in range(6):
        d.rectangle([15 + i * 4, 39, 17 + i * 4, 43], fill=AMBER_LT if i % 2 == 0 else CYAN)
    # Speaker grille with equalizer glow
    box(d, 13, 49, 38, 66, WOOD_DK)
    for x in range(16, 36, 4):
        d.line([(x, 51), (x, 64)], fill=BRASS, width=1)
    return img


def make_courier_board() -> Image.Image:
    """Cork board with pinned contracts and red string."""
    img, d = canvas(56, 62)
    # Clip lamp on top
    box(d, 20, 2, 35, 7, GREEN_DK)
    d.rectangle([23, 6, 32, 8], fill=AMBER_LT)
    # Wooden frame + cork
    box(d, 2, 10, 53, 56, WOOD_DK)
    d.rectangle([5, 13, 50, 53], fill=CORK)
    # Pinned contract slips
    for rx, ry, rw, rh, col in (
        (8, 16, 12, 14, PAPER), (24, 18, 11, 13, CREAM), (38, 16, 10, 15, PAPER),
        (11, 35, 14, 13, CREAM), (30, 36, 16, 12, PAPER),
    ):
        box(d, rx, ry, rx + rw, ry + rh, col, CORK_DK)
        d.rectangle([rx + rw // 2 - 1, ry + 1, rx + rw // 2 + 1, ry + 3], fill=RED)
    # Red thread connecting contracts
    d.line([(14, 18), (29, 20), (43, 18)], fill=RED, width=1)
    d.line([(18, 37), (38, 38)], fill=RED, width=1)
    # Chalk tray
    box(d, 6, 56, 49, 60, WOOD_LT)
    return img


def make_drinks_machine() -> Image.Image:
    """Red retro vending machine with lit bottle window."""
    img, d = canvas(48, 86)
    box(d, 4, 4, 43, 84, RED)
    d.rectangle([6, 6, 41, 14], fill=RED_DK)
    d.rectangle([9, 8, 38, 12], fill=AMBER_LT)
    # Lit glass bottle display
    box(d, 8, 17, 32, 58, SHADOW)
    for row_y in (21, 33, 45):
        d.rectangle([10, row_y + 8, 30, row_y + 9], fill=STEEL_LT)
        for i, c in enumerate((CYAN, AMBER, GREEN, RED)):
            d.rectangle([11 + i * 5, row_y, 14 + i * 5, row_y + 7], fill=c)
    # Coin slot & keypad
    box(d, 34, 24, 40, 44, STEEL_DK)
    d.rectangle([36, 27, 38, 31], fill=AMBER)
    # Dispense tray
    box(d, 9, 63, 38, 76, SHADOW)
    d.rectangle([11, 65, 36, 68], fill=STEEL)
    return img


def make_comms_desk() -> Image.Image:
    """Lantern's stacked CRT monitors, receiver and antennae."""
    img, d = canvas(84, 78)
    # Desk legs and top
    box(d, 6, 48, 11, 76, STEEL_DK)
    box(d, 72, 48, 77, 76, STEEL_DK)
    box(d, 2, 44, 81, 50, WOOD)
    # Antennae
    d.line([(16, 4), (16, 20)], fill=STEEL_LT, width=1)
    d.line([(28, 8), (36, 20)], fill=STEEL_LT, width=1)
    # Receiver box
    box(d, 10, 16, 36, 24, STEEL_DK)
    d.rectangle([13, 18, 26, 20], fill=AMBER)
    # Main CRT monitor (left)
    box(d, 8, 24, 40, 44, (104, 100, 88, 255))
    box(d, 11, 27, 37, 41, SHADOW)
    d.line([(13, 34), (18, 30), (24, 37), (30, 31), (35, 34)], fill=GREEN, width=1)
    # Stacked right monitors
    box(d, 44, 12, 72, 28, (96, 92, 82, 255))
    box(d, 47, 15, 69, 25, SHADOW)
    d.rectangle([49, 17, 65, 19], fill=AMBER)
    d.rectangle([49, 21, 61, 23], fill=AMBER)
    box(d, 44, 28, 74, 44, (104, 100, 88, 255))
    box(d, 47, 31, 71, 41, SHADOW)
    d.rectangle([50, 33, 68, 39], fill=CYAN_DK)
    d.point((58, 36), fill=CYAN_LT)
    # Keyboard
    box(d, 22, 42, 54, 45, CREAM, INK)
    return img


def make_bunk_bed() -> Image.Image:
    """Two-tier bunker bunk bed with steel frame, ladder and warm blankets."""
    img, d = canvas(92, 86)
    # Steel posts
    box(d, 4, 6, 9, 84, STEEL_DK)
    box(d, 82, 6, 87, 84, STEEL_DK)
    # Upper bunk mattress, pillow, blanket
    box(d, 9, 28, 82, 34, STEEL)
    box(d, 11, 20, 80, 28, CREAM)
    box(d, 13, 18, 27, 23, PAPER)
    box(d, 30, 20, 79, 28, RED_DK)
    # Lower bunk mattress, pillow, blanket
    box(d, 9, 64, 82, 70, STEEL)
    box(d, 11, 56, 80, 64, CREAM)
    box(d, 13, 54, 27, 59, PAPER)
    box(d, 30, 56, 79, 64, BLUE_DK)
    # Side ladder
    box(d, 64, 24, 67, 84, STEEL_LT)
    box(d, 75, 24, 78, 84, STEEL_LT)
    for ry in range(32, 80, 10):
        d.rectangle([67, ry, 75, ry + 2], fill=STEEL_LT)
    return img


def make_soak_tub() -> Image.Image:
    """Steaming cedar soak tub with brass hoops."""
    img, d = canvas(76, 46)
    # Water rim glow
    d.ellipse([6, 4, 69, 16], fill=CYAN_DK, outline=WOOD_LT)
    d.ellipse([11, 6, 64, 14], fill=CYAN)
    # Cedar staves body
    box(d, 6, 11, 69, 43, WOOD)
    for sx in range(14, 66, 8):
        d.line([(sx, 12), (sx, 42)], fill=WOOD_DK, width=1)
    # Brass hoops
    d.rectangle([6, 17, 69, 20], fill=BRASS)
    d.rectangle([6, 33, 69, 36], fill=BRASS)
    # Rim
    box(d, 4, 9, 71, 13, WOOD_LT)
    return img


def make_keepsake() -> Image.Image:
    """Renji's dojo shrine shelf: scroll, cracked practice sword, incense."""
    img, d = canvas(48, 56)
    # Hanging dojo scroll
    box(d, 14, 4, 33, 34, CREAM)
    box(d, 12, 2, 35, 5, WOOD_DK)
    box(d, 12, 33, 35, 36, WOOD_DK)
    # Brushstrokes on scroll
    d.line([(23, 9), (23, 28)], fill=INK, width=2)
    d.line([(18, 15), (29, 15)], fill=INK, width=2)
    d.line([(19, 22), (28, 25)], fill=INK, width=1)
    # Wooden shelf
    box(d, 4, 40, 43, 45, WOOD_LT)
    box(d, 8, 45, 11, 52, WOOD_DK)
    box(d, 36, 45, 39, 52, WOOD_DK)
    # Cracked practice sword resting on shelf
    d.line([(8, 38), (22, 38)], fill=WOOD, width=2)
    d.line([(25, 37), (38, 39)], fill=WOOD, width=2)
    # Incense bowl + ember glow
    box(d, 20, 35, 27, 40, STEEL_DK)
    d.point((23, 33), fill=AMBER)
    d.point((24, 31), fill=(220, 220, 235, 180))
    return img


def make_case_wall() -> Image.Image:
    """Relays Case Wall: corkboard, ward map, red pins, clip lamps."""
    img, d = canvas(96, 68)
    # Two clip lamps
    for lx in (24, 64):
        box(d, lx, 2, lx + 12, 7, GREEN_DK)
        d.rectangle([lx + 2, 6, lx + 10, 8], fill=AMBER_LT)
    box(d, 2, 10, 93, 64, WOOD_DK)
    d.rectangle([5, 13, 90, 61], fill=CORK)
    # Central ward map
    box(d, 26, 18, 69, 54, BLUE_DK, PAPER)
    # Map grid & red relay pins
    pins = [(34, 26), (48, 24), (58, 34), (42, 42), (62, 46)]
    for i in range(len(pins) - 1):
        d.line([pins[i], pins[i + 1]], fill=RED, width=1)
    for px, py in pins:
        d.rectangle([px - 1, py - 1, px + 1, py + 1], fill=AMBER_LT)
        d.point((px, py), fill=RED)
    # Side case notes
    for rx, ry in ((8, 18), (8, 38), (74, 18), (74, 38)):
        box(d, rx, ry, rx + 13, ry + 16, PAPER, CORK_DK)
        d.rectangle([rx + 5, ry + 1, rx + 7, ry + 3], fill=RED)
    return img


def make_vault_hatch() -> Image.Image:
    """Sealed circular/armoured vault hatch in Operations."""
    img, d = canvas(72, 82)
    box(d, 4, 4, 67, 80, STEEL_DK)
    box(d, 10, 10, 61, 74, STEEL)
    # Hazard stripe along bottom
    for sx in range(10, 58, 8):
        d.rectangle([sx, 74, sx + 4, 79], fill=AMBER)
    # Heavy circular hatch wheel
    d.ellipse([18, 22, 53, 57], fill=STEEL_DK, outline=INK)
    d.ellipse([24, 28, 47, 51], fill=STEEL, outline=STEEL_LT)
    d.line([(35, 24), (35, 55)], fill=STEEL_LT, width=2)
    d.line([(20, 39), (51, 39)], fill=STEEL_LT, width=2)
    d.ellipse([32, 36, 39, 43], fill=RED_DK, outline=INK)
    return img


def make_plans() -> Image.Image:
    """Framed blueprint bunker plans."""
    img, d = canvas(52, 38)
    box(d, 2, 2, 49, 35, WOOD_DK)
    d.rectangle([5, 5, 46, 32], fill=BLUE_DK)
    # Blueprint room outlines
    d.rectangle([9, 9, 42, 28], outline=BLUE_LT)
    d.line([(9, 18), (42, 18)], fill=BLUE_LT)
    d.line([(24, 9), (24, 28)], fill=BLUE_LT)
    d.line([(34, 18), (34, 28)], fill=BLUE_LT)
    return img


def make_rota() -> Image.Image:
    """Barracks duty rota board."""
    img, d = canvas(42, 46)
    box(d, 3, 4, 38, 43, WOOD_DK)
    d.rectangle([6, 7, 35, 40], fill=CREAM)
    box(d, 14, 2, 27, 7, STEEL_LT)
    for ry in range(12, 38, 5):
        d.line([(9, ry), (32, ry)], fill=STEEL_DK, width=1)
        d.rectangle([10, ry - 2, 14, ry - 1], fill=RED_DK)
    return img


def make_runner_wall() -> Image.Image:
    """Hidden Runners' Wall: twelve hooks, eleven polished brass pins."""
    img, d = canvas(76, 64)
    box(d, 4, 6, 71, 58, WOOD_DK)
    d.rectangle([7, 9, 68, 55], fill=WOOD)
    # Twelve hooks in two rows; eleven carry gleaming brass pins.
    idx = 0
    for ry in (22, 40):
        for rx in range(14, 66, 9):
            d.rectangle([rx, ry, rx + 2, ry + 3], fill=STEEL_LT)
            if idx < 11:
                d.ellipse([rx - 2, ry + 3, rx + 4, ry + 9], fill=BRASS, outline=AMBER_LT)
            idx += 1
    return img


def make_lift() -> Image.Image:
    """Freight Lift / Gate cage on the landing."""
    img, d = canvas(88, 104)
    # Outer steel posts & header
    box(d, 4, 4, 11, 102, STEEL_DK)
    box(d, 76, 4, 83, 102, STEEL_DK)
    box(d, 2, 2, 85, 14, STEEL_DK)
    d.rectangle([14, 6, 73, 10], fill=CYAN)
    # Inner dark shaft
    d.rectangle([12, 15, 75, 101], fill=(22, 20, 34, 210))
    # Lattice gate bars
    for gx in range(18, 72, 9):
        d.line([(gx, 16), (gx, 100)], fill=STEEL, width=2)
    for gy in (42, 72):
        d.line([(12, gy), (75, gy)], fill=STEEL_LT, width=2)
    # Call button box on right post
    box(d, 77, 56, 82, 68, SHADOW)
    d.rectangle([79, 59, 80, 61], fill=AMBER)
    return img


def make_washroom_rules() -> Image.Image:
    """Notice sheet pinned on the washroom wall."""
    img, d = canvas(26, 32)
    box(d, 3, 3, 22, 28, PAPER, WOOD_DK)
    d.rectangle([11, 4, 14, 6], fill=RED)
    for ry in range(10, 26, 4):
        d.line([(6, ry), (19, ry)], fill=STEEL_DK, width=1)
    return img


STATIONS = {
    "station_workbench": make_workbench,
    "station_map_table": make_map_table,
    "station_save_terminal": make_save_terminal,
    "station_jukebox": make_jukebox,
    "station_courier_board": make_courier_board,
    "station_drinks_machine": make_drinks_machine,
    "station_comms_desk": make_comms_desk,
    "station_bunk_bed": make_bunk_bed,
    "station_soak_tub": make_soak_tub,
    "station_keepsake": make_keepsake,
    "station_case_wall": make_case_wall,
    "station_vault_hatch": make_vault_hatch,
    "station_plans": make_plans,
    "station_rota": make_rota,
    "station_runner_wall": make_runner_wall,
    "station_lift": make_lift,
    "station_washroom_rules": make_washroom_rules,
}


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for name, fn in STATIONS.items():
        path = os.path.join(OUT, f"{name}.png")
        img = fn()
        img.save(path)
        print(f"wrote {os.path.relpath(path, ROOT)} ({img.width}x{img.height})")


if __name__ == "__main__":
    main()
