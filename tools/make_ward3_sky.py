#!/usr/bin/env python3
"""Make Ward-3's sky from the city centre's: the same painted clouds, but with the
Time Scar's emerald light under them instead of the centre's pink.

    python3 tools/make_ward3_sky.py

Writes assets/textures/ward3/ward3_sky.png and ward3_sky.tres. Paint over the PNG (or
replace it, 1024 x 512) to give the ward a sky of its own: prompt in docs/ward3_art_prompts.md.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
CENTRE = ROOT / "assets/textures/centre"
OUT = ROOT / "assets/textures/ward3"
# Darkest cloud to brightest glow.
RAMP = [(0.0, (6, 11, 22)), (0.25, (10, 26, 38)), (0.5, (16, 58, 62)), (0.75, (34, 116, 98)), (1.0, (112, 208, 164))]


def main():
    light = np.asarray(Image.open(CENTRE / "centre_sky.png").convert("L"), dtype=np.float32)
    light = (light - light.min()) / max(1.0, float(light.max() - light.min()))
    stops = [s for s, _ in RAMP]
    sky = np.stack([np.interp(light, stops, [c[i] for _, c in RAMP]) for i in range(3)], axis=-1)
    OUT.mkdir(parents=True, exist_ok=True)
    img = Image.fromarray(sky.astype(np.uint8)).quantize(64, dither=Image.Dither.NONE).convert("RGB")
    img.save(OUT / "ward3_sky.png")
    (OUT / "ward3_sky.tres").write_text((CENTRE / "centre_sky.tres").read_text().replace("centre", "ward3"))


if __name__ == "__main__":
    main()
