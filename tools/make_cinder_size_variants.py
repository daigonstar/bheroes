"""Make the resized tile-set pieces the Cinder Ward 3D set needs.

Stretching or shrinking a picture changes the size of its pixels, so it stops
matching the art next to it. This script changes a piece's size and keeps its
pixel size: doors grow by repeating plain rows and columns (the tile-set doors
are shorter than the heroes), and small fittings are redrawn at half size.

Reads and writes assets/textures/cinder_ward/, and adds the new pieces to
assets/tiles/cinder_ward/pieces.json. Run it after slice_cinder_tiles.py:
    python3 tools/make_cinder_size_variants.py      # needs Pillow
"""
import json
import os

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
TEX = os.path.join(ROOT, "assets", "textures", "cinder_ward")
PIECES_JSON = os.path.join(ROOT, "assets", "tiles", "cinder_ward", "pieces.json")

# name: (rows, columns) to repeat, each as (first, last, how many to add).
# Pick plain stretches: no handles, signs or stripes.
TALL = {
    "door_grey": ([(9, 10, 6), (24, 27, 10)], [(12, 13, 2), (24, 25, 2)]),
    "door_hazard": ([(14, 15, 6), (22, 26, 10)], [(14, 16, 2), (21, 23, 2)]),
    "door_orange": ([(9, 11, 6), (23, 26, 10)], [(13, 14, 2), (24, 25, 2)]),
    "door_vault": ([(10, 14, 12), (24, 28, 12)], [(11, 14, 9), (25, 28, 9)]),
}
HALF = ("insulators_a", "insulators_b")


def order(length, repeats):
    """Source index for every row (or column) of the grown picture. A repeated
    stretch runs back and forth, so its ends always meet."""
    out = []
    for i in range(length):
        out.append(i)
        for first, last, extra in repeats:
            if i == last:
                there_and_back = list(range(last - 1, first, -1)) + list(range(first, last + 1))
                out += [there_and_back[n % len(there_and_back)] for n in range(extra)]
    return out


def grow(im, rows, cols):
    ys, xs = order(im.height, rows), order(im.width, cols)
    out = Image.new("RGBA", (len(xs), len(ys)))
    out.putdata([im.getpixel((x, y)) for y in ys for x in xs])
    return out


def halve(im):
    """Half size with hard edges: average the solid pixels of each 2x2 block."""
    out = Image.new("RGBA", (im.width // 2, im.height // 2))
    for y in range(out.height):
        for x in range(out.width):
            block = [im.getpixel((x * 2 + dx, y * 2 + dy)) for dx in (0, 1) for dy in (0, 1)]
            solid = [p for p in block if p[3] > 127]
            if len(solid) >= 2:
                out.putpixel((x, y), tuple(sum(p[c] for p in solid) // len(solid) for c in range(3)) + (255,))
    return out


def main():
    with open(PIECES_JSON) as f:
        pieces = json.load(f)
    made = {}
    for name, (rows, cols) in TALL.items():
        made[f"{name}_tall"] = grow(Image.open(os.path.join(TEX, f"{name}.png")).convert("RGBA"), rows, cols)
    for name in HALF:
        made[f"{name}_small"] = halve(Image.open(os.path.join(TEX, f"{name}.png")).convert("RGBA"))
    for name, im in made.items():
        im.save(os.path.join(TEX, f"{name}.png"))
        pieces[name] = {"size": [im.width * 2, im.height * 2], "cell_offset": [0, 0]}
        print(f"{name}: {im.width}x{im.height}")
    with open(PIECES_JSON, "w") as f:
        json.dump(pieces, f, indent=1, sort_keys=True)


if __name__ == "__main__":
    main()
