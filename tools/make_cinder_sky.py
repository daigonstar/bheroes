#!/usr/bin/env python3
"""Build the old night sky of Cinder Ward. Robb has painted a new one since
(tools/slice_skies.py), so this needs --all to draw over it."""
from pathlib import Path
import random
import sys

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/textures/cinder_ward/cinder_sky.png"
W, H = 512, 256


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def make_sky():
    # Deep ink overhead; dusty mauve and sodium haze sit low behind the city.
    stops = [
        (0.00, (12, 14, 29)),
        (0.28, (20, 21, 43)),
        (0.49, (39, 31, 66)),
        (0.68, (71, 39, 76)),
        (0.84, (101, 49, 70)),
        (1.00, (40, 32, 59)),
    ]
    image = Image.new("RGB", (W, H))
    pix = image.load()
    for y in range(H):
        t = y / (H - 1)
        for i in range(len(stops) - 1):
            if stops[i][0] <= t <= stops[i + 1][0]:
                ta, ca = stops[i]
                tb, cb = stops[i + 1]
                col = mix(ca, cb, (t - ta) / (tb - ta))
                break
        for x in range(W):
            # Subtle scanline-like colour variation gives the gradient pixel texture.
            grain = ((x * 17 + y * 31) % 9) - 4
            pix[x, y] = tuple(max(0, min(255, c + grain)) for c in col)

    d = ImageDraw.Draw(image, "RGBA")

    # Stippled cloud strata: broad angular silhouettes, deliberately sparse above.
    cloud_rng = random.Random(241)
    cloud_colors = [(116, 65, 116, 24), (106, 69, 130, 22), (55, 109, 141, 18)]
    for band_y, color in [(104, cloud_colors[0]), (122, cloud_colors[1]), (140, cloud_colors[2])]:
        for _ in range(45):
            x = cloud_rng.randrange(W)
            y = band_y + cloud_rng.randrange(-13, 14)
            rw = cloud_rng.randrange(5, 29)
            rh = cloud_rng.randrange(2, 8)
            if cloud_rng.random() < 0.63:
                d.rectangle((x, y, x + rw, y + rh), fill=color)
                if cloud_rng.random() < 0.5:
                    d.rectangle((x + cloud_rng.randrange(1, max(2, rw // 2)), y - rh, x + rw, y), fill=color)

    # Faint aurora-like vertical colour curtains and their broken pixel highlights.
    for x, width, color in [(98, 42, (68, 48, 115, 16)), (306, 62, (57, 102, 125, 15)), (420, 32, (129, 54, 103, 13))]:
        d.polygon([(x, 24), (x + width, 30), (x + width // 2 + 8, 145), (x + 8, 153)], fill=color)
        for i in range(12):
            xx = x + cloud_rng.randrange(width)
            yy = cloud_rng.randrange(48, 143)
            d.rectangle((xx, yy, xx + cloud_rng.randrange(1, 4), yy + cloud_rng.randrange(2, 8)), fill=(123, 126, 195, 24))

    # Small sharp stars with a few cyan and amber beacons in the haze.
    star_rng = random.Random(3901)
    for _ in range(148):
        x = star_rng.randrange(W)
        y = star_rng.randrange(12, 119)
        roll = star_rng.random()
        color = (212, 218, 255, star_rng.randrange(75, 180)) if roll < 0.76 else (121, 218, 238, star_rng.randrange(80, 160))
        size = 1 if roll < 0.92 else 2
        d.rectangle((x, y, x + size - 1, y + size - 1), fill=color)
    for x, y, color in [(88, 92, (255, 171, 91, 210)), (386, 76, (121, 235, 255, 220)), (462, 113, (239, 122, 196, 180))]:
        d.rectangle((x - 3, y, x + 3, y, ), fill=(*color[:3], 34))
        d.rectangle((x, y - 3, x, y + 3), fill=(*color[:3], 34))
        d.point((x, y), fill=color)

    # A distant amber moon at the skyline line, with a pixel-stepped halo.
    cx, cy, r = 244, 119, 12
    for radius, alpha in [(24, 12), (18, 18), (14, 26)]:
        d.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), fill=(255, 151, 111, alpha))
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(224, 139, 122, 230))
    d.ellipse((cx - 10, cy - 11, cx + 10, cy + 11), fill=(255, 210, 156, 245))
    # Cool shadow bite gives it a distinctive crescent without a smooth gradient.
    d.ellipse((cx - 1, cy - 13, cx + 17, cy + 8), fill=(79, 50, 83, 255))
    d.rectangle((cx - 10, cy - 2, cx - 8, cy), fill=(255, 232, 190, 180))

    # Horizon haze, broken into low pixel blocks so the city silhouettes stay distinct.
    for x in range(0, W, 8):
        strength = 8 + ((x * 11) % 9)
        d.rectangle((x, 145 + ((x // 8) % 3), x + 5, 147 + ((x // 8) % 3)), fill=(240, 116, 91, strength))

    # The panorama wraps around the camera; duplicate the edge column to hide
    # the equirectangular seam at the back of the scene.
    for y in range(H):
        image.putpixel((W - 1, y), image.getpixel((0, y)))

    # Double the hand-built pixel canvas with nearest filtering to a clean 2:1 map.
    return image.resize((1024, 512), Image.Resampling.NEAREST)


if __name__ == "__main__":
    if "--all" not in sys.argv:
        raise SystemExit("Cinder Ward's sky is painted: tools/slice_skies.py. --all draws the old one over it.")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    make_sky().save(OUT, optimize=True)
    print(OUT)
