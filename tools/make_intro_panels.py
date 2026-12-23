#!/usr/bin/env python3
"""Compose four original Cinder-Ward comic panels from game textures and sprites."""
from pathlib import Path
import random

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/ui/intro_panels"
TEX = ROOT / "assets/textures/cinder_ward"
RENJI = ROOT / "assets/heroes/renji/sheet.png"
TROOPER = ROOT / "assets/enemies/trooper/sheet.png"
W, H = 640, 360


def _tile(canvas: Image.Image, texture: Image.Image, box: tuple[int, int, int, int], shade: float = 0.72):
    x0, y0, x1, y1 = box
    texture = ImageEnhance.Brightness(texture).enhance(shade)
    for y in range(y0, y1, texture.height):
        for x in range(x0, x1, texture.width):
            canvas.paste(texture, (x, y))


def _base(seed: int, tunnel: bool = False) -> Image.Image:
    sky = Image.open(TEX / "cinder_sky.png").convert("RGB").resize((W, H), Image.Resampling.NEAREST)
    image = sky.convert("RGBA")
    d = ImageDraw.Draw(image, "RGBA")
    rng = random.Random(seed)
    tenement = Image.open(TEX / "city_tenement.png").convert("RGB")
    tower = Image.open(TEX / "city_megatower.png").convert("RGB")
    industry = Image.open(TEX / "city_industrial.png").convert("RGB")

    # Close textured walls and a broken skyline leave a clear lane for Renji.
    if tunnel:
        d.rectangle((0, 34, W, 278), fill=(18, 18, 34, 235))
        for x in range(-8, W + 40, 52):
            d.rectangle((x, 36, x + 8, 278), fill=(56, 55, 79, 245))
            d.rectangle((x + 9, 38, x + 48, 276), fill=(24, 27, 45, 220))
            d.rectangle((x + 14, 52, x + 42, 246), outline=(81, 76, 103, 160), width=2)
        _tile(image, industry, (0, 75, W, 275), 0.45)
        # darken the tile to feel behind the tunnel ribs
        veil = Image.new("RGBA", (W, H), (14, 17, 34, 115))
        image.alpha_composite(veil)
    else:
        _tile(image, tenement, (0, 35, 178, 284), 0.48)
        _tile(image, tower, (462, 24, W, 284), 0.46)
        _tile(image, industry, (180, 77, 270, 284), 0.52)
        # Rooftop cuts and fire-escape ledges break up the wall rhythm.
        for x, top, width in [(0, 31, 182), (458, 21, 182), (180, 73, 92)]:
            d.rectangle((x, top, x + width, top + 4), fill=(112, 96, 122, 220))
            d.rectangle((x, top + 5, x + width, top + 7), fill=(20, 22, 39, 235))
        for x in (16, 71, 126, 486, 542, 598):
            y = rng.randrange(82, 205)
            c = (255, 177, 94, 205) if x % 2 else (75, 220, 248, 205)
            d.rectangle((x, y, x + 9, y + 17), fill=c)
            d.rectangle((x + 2, y + 2, x + 7, y + 15), fill=(255, 238, 185, 190))

    # Wet ground and reflected sign-light, kept as sharp horizontal pixels.
    d.rectangle((0, 275, W, H), fill=(12, 14, 27, 250))
    d.rectangle((0, 274, W, 280), fill=(66, 66, 93, 235))
    for i in range(42):
        x = rng.randrange(W)
        y = rng.randrange(286, H)
        length = rng.randrange(5, 60)
        col = rng.choice([(64, 205, 230, 45), (255, 166, 87, 42), (151, 111, 213, 48)])
        d.rectangle((x, y, min(W - 1, x + length), y + rng.choice([1, 2, 3])), fill=col)

    # Sparse rain: short, crisp streaks, layered over the city and ground.
    for _ in range(145):
        x = rng.randrange(W)
        y = rng.randrange(H)
        d.line((x, y, x - 4, y + rng.randrange(7, 18)), fill=(167, 196, 230, rng.randrange(65, 145)), width=1)
    d.rectangle((0, 0, W, H), outline=(214, 194, 159, 240), width=2)
    return image


def _sprite(sheet_path: Path, cell: tuple[int, int], row: int, frame: int) -> Image.Image:
    cw, ch = cell
    sheet = Image.open(sheet_path).convert("RGBA")
    crop = sheet.crop((frame * cw, row * ch, (frame + 1) * cw, (row + 1) * ch))
    bounds = crop.getbbox()
    if bounds:
        crop = crop.crop(bounds)
    return crop


def _paste_hero(canvas: Image.Image, x: int, bottom: int, target_h: int, row: int, frame: int = 0, facing_left: bool = False):
    hero = _sprite(RENJI, (160, 112), row, frame)
    if facing_left:
        hero = hero.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    width = round(hero.width * target_h / hero.height)
    hero = hero.resize((width, target_h), Image.Resampling.NEAREST)
    alpha = hero.getchannel("A")
    outline = alpha.filter(ImageFilter.MaxFilter(5))
    rim = Image.new("RGBA", hero.size, (76, 216, 248, 0))
    rim.putalpha(outline.point(lambda v: round(v * 0.50)))
    x0, y0 = x, bottom - target_h
    canvas.alpha_composite(rim, (x0, y0))
    canvas.alpha_composite(hero, (x0, y0))


def _paste_trooper(canvas: Image.Image, x: int, bottom: int, target_h: int, frame: int, facing_left: bool = True):
    trooper = _sprite(TROOPER, (120, 88), 3, frame)
    if facing_left:
        trooper = trooper.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    width = round(trooper.width * target_h / trooper.height)
    trooper = trooper.resize((width, target_h), Image.Resampling.NEAREST)
    canvas.alpha_composite(trooper, (x, bottom - target_h))


def _panel_one() -> Image.Image:
    image = _base(22)
    d = ImageDraw.Draw(image, "RGBA")
    # Noodle-street awning and a small amber sign establish the district.
    d.polygon([(0, 120), (168, 120), (194, 145), (0, 145)], fill=(28, 32, 49, 245))
    d.rectangle((12, 122, 142, 126), fill=(255, 156, 68, 220))
    d.rectangle((25, 153, 141, 213), fill=(30, 27, 39, 235), outline=(131, 95, 90, 200), width=2)
    d.rectangle((31, 159, 70, 206), fill=(215, 134, 65, 170))
    d.rectangle((78, 159, 136, 206), fill=(68, 208, 236, 100))
    # Renji walks alone past three silent Hollow silhouettes.
    hollow = _sprite(ROOT / "assets/enemies/hollow/sheet.png", (80, 88), 0, 2)
    for x, bottom, h in [(210, 274, 68), (260, 270, 56), (311, 276, 73)]:
        spr = hollow.resize((round(h * hollow.width / hollow.height), h), Image.Resampling.NEAREST)
        tint = Image.new("RGBA", spr.size, (90, 120, 154, 0))
        tint.putalpha(spr.getchannel("A").point(lambda v: round(v * 0.50)))
        image.alpha_composite(tint, (x, bottom - h))
    _paste_hero(image, 407, 282, 138, 0, 4)
    return image


def _panel_two() -> Image.Image:
    image = _base(28)
    d = ImageDraw.Draw(image, "RGBA")
    _paste_hero(image, 73, 287, 171, 0, 6)
    # The encrypted Beacon dispatch fills the foreground like an inset comic panel.
    d.polygon([(267, 67), (593, 67), (612, 84), (612, 242), (594, 259), (267, 259)],
              fill=(9, 20, 37, 244), outline=(74, 214, 247, 255), width=3)
    d.rectangle((280, 82, 288, 90), fill=(80, 225, 255, 255))
    d.rectangle((301, 82, 581, 84), fill=(70, 140, 170, 190))
    # Signal waveform and courier route trace.
    d.line([(282, 169), (304, 169), (316, 148), (329, 190), (344, 126), (361, 176), (379, 160), (398, 169), (580, 169)],
           fill=(68, 214, 250, 230), width=3)
    d.line((283, 211, 576, 211), fill=(255, 156, 66, 150), width=2)
    for x in (284, 332, 380, 428, 476, 524, 572):
        d.rectangle((x, 207, x + 3, 215), fill=(255, 193, 102, 220))
    return image


def _panel_three() -> Image.Image:
    image = _base(41, tunnel=True)
    d = ImageDraw.Draw(image, "RGBA")
    # Rail and overhead conduit pull the eye toward the tunnel mouth.
    d.rectangle((0, 260, W, 264), fill=(133, 137, 168, 230))
    d.rectangle((0, 272, W, 278), fill=(48, 56, 83, 255))
    for x in range(12, W, 42):
        d.rectangle((x, 254, x + 16, 275), fill=(72, 60, 65, 255))
    d.rectangle((16, 54, 204, 62), fill=(30, 32, 50, 255))
    d.rectangle((31, 66, 41, 138), fill=(75, 82, 111, 255))
    d.rectangle((45, 66, 57, 138), fill=(45, 57, 82, 255))
    d.rectangle((33, 73, 43, 76), fill=(255, 143, 66, 220))
    # Renji commits to the route and moves toward Line 3.
    _paste_hero(image, 359, 281, 151, 2, 3)
    # A small amber direction light points down the tunnel.
    d.polygon([(489, 88), (583, 88), (601, 102), (583, 116), (489, 116)], fill=(21, 22, 39, 240), outline=(255, 174, 77, 230), width=2)
    d.rectangle((508, 98, 568, 106), fill=(255, 172, 74, 230))
    return image


def _panel_four() -> Image.Image:
    image = _base(67, tunnel=True)
    d = ImageDraw.Draw(image, "RGBA")
    # Armoured courier van framed by wet rail, headlights cutting across the tunnel.
    d.polygon([(58, 186), (113, 154), (294, 154), (331, 182), (341, 239), (62, 239)],
              fill=(30, 40, 56, 255), outline=(109, 128, 157, 255), width=4)
    d.polygon([(134, 164), (273, 164), (300, 185), (120, 185)], fill=(10, 20, 36, 255), outline=(74, 104, 131, 255), width=2)
    d.rectangle((90, 204, 324, 212), fill=(142, 53, 49, 230))
    for x in range(106, 310, 25):
        d.polygon([(x, 204), (x + 13, 204), (x + 7, 212), (x - 6, 212)], fill=(255, 184, 78, 235))
    d.rectangle((69, 190, 83, 202), fill=(255, 211, 146, 255))
    d.rectangle((319, 190, 332, 202), fill=(255, 211, 146, 255))
    d.ellipse((89, 224, 139, 260), fill=(9, 12, 24, 255), outline=(104, 111, 139, 255), width=4)
    d.ellipse((262, 224, 312, 260), fill=(9, 12, 24, 255), outline=(104, 111, 139, 255), width=4)
    # Headlight cones cut through the rain; two escorts hold the far side.
    d.polygon([(72, 194), (344, 215), (72, 221)], fill=(255, 202, 114, 34))
    d.polygon([(328, 194), (522, 221), (328, 221)], fill=(255, 202, 114, 30))
    _paste_trooper(image, 494, 278, 90, 1)
    _paste_trooper(image, 548, 279, 76, 0)
    _paste_hero(image, 383, 281, 158, 14, 2)
    return image


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    panels = (_panel_one(), _panel_two(), _panel_three(), _panel_four())
    for index, panel in enumerate(panels, start=1):
        panel.convert("RGB").save(OUT / f"panel_{index:02d}.png", optimize=True)
    for old in OUT.glob("panel_*.png"):
        if int(old.stem[-2:]) > len(panels):
            old.unlink()
    print(f"Built {len(panels)} bespoke pixel comic panels in {OUT}")
