#!/usr/bin/env python3
"""Draw the Ward-7 textures that aren't on Robb's two sheets: the skylights,
paper screens, floorboards, pen bars, dish and storm sky.

Everything else is cut from the sheets by slice_ward7.py. Robb has painted these
too since (slice_alleys.py, slice_skies.py), so --all draws the old ones over the
paintings. The other wards still use the drawing helpers in here.

    python3 tools/make_ward7_textures.py --all      (needs Pillow and numpy)

One texture pixel = 0.05 m in the 3D set (2 game pixels), like the Cinder set.
Writes assets/textures/ward7/*.png and pieces.json (sizes for the Blender build).
"""
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/textures/ward7"
PIECES = {}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def save(name, img, colours=32):
    """Quantise to a small palette (the 32-bit look) and keep hard alpha edges."""
    img = img.convert("RGBA")
    alpha = img.getchannel("A").point(lambda v: 255 if v > 127 else 0)
    flat = img.convert("RGB").quantize(colours, dither=Image.Dither.NONE).convert("RGB")
    flat.putalpha(alpha)
    flat.save(OUT / f"{name}.png")
    PIECES[name] = {"size": [img.width * 2, img.height * 2]}  # pieces.json stores 2x sizes


def noise(w, h, seed, cell):
    """Tileable value noise, 0..1."""
    r = np.random.default_rng(seed)
    gw, gh = max(1, w // cell), max(1, h // cell)
    g = r.random((gh, gw))
    ys, xs = np.mgrid[0:h, 0:w]
    fx, fy = xs / w * gw, ys / h * gh
    x0, y0 = fx.astype(int), fy.astype(int)
    tx, ty = fx - x0, fy - y0
    a = g[y0 % gh, x0 % gw] * (1 - tx) + g[y0 % gh, (x0 + 1) % gw] * tx
    b = g[(y0 + 1) % gh, x0 % gw] * (1 - tx) + g[(y0 + 1) % gh, (x0 + 1) % gw] * tx
    return a * (1 - ty) + b * ty


def surface(w, h, base, seed, rough=0.35, blotch=16):
    """Base colour broken up by big blotches and per-pixel grit, posterised."""
    n = noise(w, h, seed, blotch) * 0.6 + noise(w, h, seed + 1, 4) * 0.25 + np.random.default_rng(seed).random((h, w)) * 0.15
    k = np.round((1.0 - rough + n * rough * 2.0) * 9) / 9
    arr = np.clip(np.array(rgb(base))[None, None, :] * k[..., None], 0, 255).astype(np.uint8)
    return Image.fromarray(arr).convert("RGBA")


def shade(img, box, k):
    """Lighten or darken a rectangle (inclusive corners)."""
    x0, y0, x1, y1 = box
    part = img.crop((x0, y0, x1 + 1, y1 + 1))
    a = np.asarray(part).astype(float)
    a[..., :3] = np.clip(a[..., :3] * k, 0, 255)
    img.paste(Image.fromarray(a.astype(np.uint8)), (x0, y0))


def rust(img, seed, amount, colour="7a3f24"):
    """Rust that starts in patches and runs downward."""
    w, h = img.size
    r = random.Random(seed)
    px = img.load()
    c = rgb(colour)
    for _ in range(amount):
        x, y = r.randrange(w), r.randrange(h)
        for i in range(r.randrange(3, 16)):
            yy = (y + i) % h
            if px[x, yy][3] and r.random() < 0.85:
                o = px[x, yy]
                t = 0.7 - i * 0.03
                px[x, yy] = tuple(int(o[j] * (1 - t) + c[j] * t) for j in range(3)) + (255,)


# ------------------------------------------------------------- tiling surfaces

def shoji():
    """Paper screens in a dark frame, lit from behind; a few panes torn."""
    img = Image.new("RGBA", (48, 48), rgb("3a2422") + (255,))
    d = ImageDraw.Draw(img)
    r = random.Random(17)
    for y in range(3, 45, 11):
        for x in range(3, 45, 11):
            c = r.choice(((226, 178, 120), (214, 160, 104), (232, 190, 136)))
            d.rectangle((x, y, x + 8, y + 8), fill=c + (255,))
            d.line((x, y + 8, x + 8, y + 8), fill=tuple(int(v * 0.8) for v in c) + (255,))
            if r.random() < 0.12:
                d.polygon(((x + 2, y + 1), (x + 7, y + 3), (x + 4, y + 7)), fill=(40, 22, 26, 255))
    save("shoji", img)


def dark_boards():
    """Old polished floorboards, running left to right."""
    img = surface(96, 48, "5a3630", 53, 0.22)
    r = random.Random(53)
    for y in range(0, 48, 8):
        shade(img, (0, y, 95, y), 0.45)
        shade(img, (0, y + 1, 95, y + 1), 1.25)
        x = r.randrange(10, 86)
        shade(img, (x, y, x, y + 7), 0.45)
    save("dark_boards", img)


def sawtooth_glass():
    img = Image.new("RGBA", (64, 40), (52, 48, 60, 255))
    d = ImageDraw.Draw(img)
    r = random.Random(8)
    for y in range(2, 40, 13):
        for x in range(2, 64, 10):
            c = r.choice(("c8402f", "e0603c", "a83434", "f08a4a", "5a2430"))
            d.rectangle((x, y, x + 7, y + 10), fill=rgb(c) + (255,))
            d.line((x, y, x + 7, y), fill=(255, 190, 130, 255))
            if r.random() < 0.18:
                d.rectangle((x + 2, y + 3, x + 6, y + 10), fill=(24, 18, 30, 255))
    save("sawtooth_glass", img)


def pen_bars():
    img = Image.new("RGBA", (64, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in (4, 18, 32):
        d.rectangle((0, y, 63, y + 3), fill=(120, 122, 134, 255))
        d.line((0, y, 63, y), fill=(182, 184, 194, 255))
        d.line((0, y + 3, 63, y + 3), fill=(62, 60, 72, 255))
    for x in (0, 30, 60):
        d.rectangle((x, 0, x + 3, 43), fill=(104, 104, 118, 255))
        d.line((x, 0, x, 43), fill=(170, 170, 184, 255))
    rust(img, 6, 40)
    save("pen_bars", img)


def big_dish():
    img = Image.new("RGBA", (88, 88), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((40, 52, 47, 87), fill=(86, 80, 96, 255))
    d.line((40, 52, 40, 87), fill=(150, 142, 158, 255))
    d.polygon([(28, 87), (60, 87), (52, 74), (36, 74)], fill=(72, 66, 82, 255))
    for i, c in enumerate(((74, 68, 88), (118, 110, 130), (150, 140, 158), (106, 98, 120))):
        k = i * 5
        d.ellipse((6 + k, 2 + k, 82 - k, 66 - k // 2), fill=c + (255,))
    for a in range(0, 360, 30):
        x, y = 44 + math.cos(math.radians(a)) * 36, 34 + math.sin(math.radians(a)) * 30
        d.line((44, 34, x, y), fill=(84, 76, 98, 255))
    d.line((44, 34, 64, 14), fill=(196, 186, 200, 255), width=2)
    d.ellipse((61, 10, 69, 18), fill=(255, 84, 70, 255))
    save("big_dish", img)


# ------------------------------------------------------------- sky

def sky():
    """Equirectangular storm sky: ink overhead, a red burn low over the Spires."""
    w, h = 512, 256
    stops = [(0.0, "0d0c1c"), (0.25, "1a1630"), (0.40, "332042"), (0.47, "5c2a48"), (0.505, "a03a44"),
             (0.53, "c2503f"), (0.6, "3a1c34"), (1.0, "120c1c")]
    t = np.linspace(0, 1, h)
    cols = np.array([rgb(c) for _, c in stops], float)
    base = np.stack([np.interp(t, [s for s, _ in stops], cols[:, i]) for i in range(3)], 1)
    # Torn cloud banks: dark bellies, red-lit undersides near the horizon.
    n = noise(w, h, 5, 32) * 0.5 + noise(w, h, 6, 12) * 0.32 + noise(w, h, 7, 4) * 0.18
    n = np.round(np.roll(n, 9, 1) * 10) / 10
    arr = np.repeat(base[:, None, :], w, 1)
    height_mask = np.clip(1.0 - np.abs(t - 0.36) / 0.22, 0, 1)[:, None]
    dark = np.clip((n - 0.5) * 3.0, 0, 1) * height_mask
    lit = np.clip((np.roll(n, -5, 0) - n) * 5.0, 0, 1) * np.clip((t - 0.2) / 0.28, 0, 1)[:, None] * height_mask
    arr = arr * (1 - dark[..., None] * 0.55) + np.array([170, 62, 74]) * lit[..., None] * 0.6
    arr += (np.random.default_rng(2).integers(0, 3, (h, w)) * 3 - 3)[..., None]
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    img.putpixel((w - 1, 0), img.getpixel((0, 0)))
    img.resize((1024, 512), Image.Resampling.NEAREST).quantize(64, dither=Image.Dither.NONE).convert("RGB").save(OUT / "ward7_sky.png")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    if "--all" not in sys.argv:
        raise SystemExit("Robb has painted all of these since (tools/slice_alleys.py, tools/slice_skies.py). "
                         "--all draws the old ones over the paintings.")
    sawtooth_glass(); shoji(); dark_boards(); pen_bars(); big_dish(); sky()
    sizes = json.loads((OUT / "pieces.json").read_text())
    sizes.update(PIECES)
    (OUT / "pieces.json").write_text(json.dumps(sizes, indent=1) + "\n")
    print(f"{len(PIECES)} textures in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
