#!/usr/bin/env python3
"""Cut Robb's two Ward-7 sheets (art_source/ward7/) into the ward's textures.

    python3 tools/slice_ward7.py        (needs Pillow and numpy)

    ward7_surfaces.png   walls, floors, containers and house fronts
    ward7_props.png      signs, steel, hooks, doors and washing

One of the art's own pixels is 4 pixels on the sheets. It ends up as:
  * 2 game pixels on surfaces and the crane towers, like every other wall;
  * 1 game pixel on signs and props ("density": 2 in pieces.json), like the
    pictures in the bunker, so they are as fine as the heroes.

Writes assets/textures/ward7/*.png and their sizes in pieces.json. Rebuild the
sets after changing a size (docs/ward7_art_prompts.md has the list).
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "art_source/ward7"
OUT = ROOT / "assets/textures/ward7"
ART = 4  # sheet pixels per art pixel

# Where each swatch is on the sheet (left, top), a little inside its edge.
SURFACES = {"roof_tar": (54, 105), "wall_rust": (728, 105), "abattoir_tile": (1396, 104), "abattoir_floor": (2071, 104),
            "container_red": (53, 824), "container_teal": (728, 824), "facade_brick": (1396, 824), "facade_slate": (2071, 824)}
# Each prop's box on the sheet and how many of its pixels fit in one wall pixel.
PROPS = {"sign_red_circuit": ((80, 96, 476, 688), 2), "sign_ox": ((540, 144, 996, 692), 2),
         "billboard_eye": ((1084, 160, 1720, 692), 2), "sign_arrow": ((1812, 252, 2148, 520), 2),
         "relay_screen": ((2232, 220, 2644, 692), 2), "lattice_tower": ((84, 851, 360, 1385), 1),
         "lattice_girder": ((436, 1024, 1076, 1244), 2), "hook": ((1164, 820, 1280, 1348), 2),
         "cold_slab": ((1368, 820, 1576, 1432), 2), "freezer_door": ((1676, 952, 1992, 1448), 2),
         "laundry_poles": ((2076, 1000, 2632, 1448), 2), "laundry": ((2124, 1024, 2596, 1268), 2)}
# The windows of Tenement Row the hero climbs through: door position in game
# pixels. Each house front is shifted so one of its windows sits right there.
OPEN_WINDOWS = {"facade_slate": (793, -256), "facade_brick": (4393, -336)}
WINDOW = {"facade_brick": (18, 39), "facade_slate": (18, 39)}  # middle and sill of the top left window, art pixels
PIECES = {}


def shrink(img, size, cover=140):
    """Average down with colours weighted by alpha, then hard edges."""
    a = np.asarray(img.convert("RGBA")).astype(np.float32)
    a[..., :3] *= a[..., 3:] / 255.0
    r, g, b, al = (np.asarray(Image.fromarray(a[..., i]).resize(size, Image.BOX)) for i in range(4))
    k = np.maximum(al, 1.0) / 255.0
    out = np.stack([r / k, g / k, b / k, np.where(al > cover, 255, 0)], -1)
    return np.clip(out, 0, 255).astype(np.uint8)


def drop_specks(a, least=12):
    """Clear the loose dots the background removal left behind."""
    solid, seen = a[..., 3] > 0, np.zeros(a.shape[:2], bool)
    h, w = solid.shape
    for y0, x0 in zip(*np.nonzero(solid)):
        if seen[y0, x0]:
            continue
        seen[y0, x0], blob, at = True, [(y0, x0)], 0
        while at < len(blob):
            y, x = blob[at]
            at += 1
            for v, u in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= v < h and 0 <= u < w and solid[v, u] and not seen[v, u]:
                    seen[v, u] = True
                    blob.append((v, u))
        if len(blob) < least:
            for y, x in blob:
                a[y, x] = 0
    return a


def save(name, a, density=1, gain=1.0):
    """gain lowers bright art to what the ward's lamps were set up for."""
    a = a.copy()
    a[..., :3] = np.clip(a[..., :3].astype(np.float32) * gain, 0, 255).astype(np.uint8)
    img = Image.fromarray(a)
    flat = img.convert("RGB").quantize(96, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGBA")
    flat.putalpha(img.getchannel("A"))
    flat.save(OUT / f"{name}.png")
    PIECES[name] = {"size": [img.width * 2 // density, img.height * 2 // density]}
    if density != 1:
        PIECES[name]["density"] = density
    print(f"  {name:18} {img.width} x {img.height}")


def join_edges(a, n=5, sides=True, ends=True):
    """Fade the last few pixels into the opposite edge, so the repeat has no seam."""
    a = a.astype(np.float32)
    for on, axis in ((sides, 1), (ends, 0)):
        if on:
            b = np.moveaxis(a, axis, 0)
            for i in range(n):
                k = 0.5 * (1 - i / n)
                first, last = b[i].copy(), b[-1 - i].copy()
                b[i], b[-1 - i] = first * (1 - k) + last * k, last * (1 - k) + first * k
    return a.astype(np.uint8)


def swatch(sheet, name, w=148, h=150):
    x, y = SURFACES[name]
    return shrink(sheet.crop((x, y, x + w * ART, y + h * ART)), (w, h))


def container(a):
    """The painting is square and a box in the ward is 52 pixels high: keep the
    rails whole and take the middle out. The corner posts are 3D."""
    ribs = a[:, 11:139]
    return join_edges(np.concatenate([ribs[:10], ribs[40:72], ribs[-10:]]), ends=False)


def red_circuit(a):
    """The sheet's glow came through as a solid red block. Leave the tubes and the
    bracket, on a dark board inside the frame."""
    r, g, b = (a[..., i].astype(int) for i in range(3))
    glow = (a[..., 3] > 0) & (r > 95) & (g < 88) & (b < 88) & (r > 2 * np.maximum(g, b))
    ys, xs = np.mgrid[:a.shape[0], :a.shape[1]]
    a[glow] = 0
    board = (xs > 13) & (xs < 72) & (ys > 5) & (ys < 128)
    near = (a[..., 3] > 0) & (r > 150)  # tubes that reach past the frame get a dark edge
    for _ in range(3):
        near[1:] |= near[:-1]; near[:-1] |= near[1:]; near[:, 1:] |= near[:, :-1]; near[:, :-1] |= near[:, 1:]
    board |= near
    a[board & (a[..., 3] == 0)] = (38, 14, 22, 255)
    return a


def open_window(front, cx, sill):
    """The same window as its neighbours with both sashes swung out."""
    w = front[sill - 28:sill + 3, cx - 10:cx + 10].copy()
    h, n = w.shape[:2]
    out = np.zeros((h, n + 12, 4), np.uint8)
    out[:, 6:6 + n] = w
    room = out[4:h - 5, 10:2 + n]
    room[:] = (150, 82, 52, 255)
    room[:3] = (92, 48, 42, 255)
    room[-6:] = (74, 40, 42, 255)
    room[:-2, :2] = room[:-3, -2:][:room.shape[0] - 2] = (196, 150, 112, 255)
    room[4:6, 5:7] = (255, 226, 160, 255)
    for i in range(6):  # the sashes, turned towards us
        o = i // 2
        for x in (5 - i, n + 6 + i):
            out[2 + o:h - 6 + o, x] = (52, 50, 78, 255) if 0 < i < 5 else (122, 104, 96, 255)
            for y in (2 + o, h // 2 - 2 + o, h - 7 + o):
                out[y, x] = (122, 104, 96, 255)
    return out


def main():
    sheet = Image.open(SRC / "ward7_surfaces.png")
    print("ward7_surfaces")
    save("roof_tar", join_edges(swatch(sheet, "roof_tar")), gain=1.5)
    save("wall_rust", join_edges(swatch(sheet, "wall_rust")))
    # Eight wall tiles across, shown at half size: at full size one is half as tall as a hero.
    tile = swatch(sheet, "abattoir_tile")
    save("abattoir_tile", join_edges(shrink(Image.fromarray(tile), (74, 75)), 2), gain=0.8)
    save("abattoir_floor", join_edges(swatch(sheet, "abattoir_floor")), gain=0.9)
    for name in ("container_red", "container_teal"):
        save(name, container(swatch(sheet, name)))
    for name, (dx, dy) in OPEN_WINDOWS.items():
        front = swatch(sheet, name, 150)  # four windows across and three floors, evenly spaced
        cx, sill = WINDOW[name]
        window = open_window(front, cx, sill)
        front = np.roll(join_edges(front, 3), ((dy // 2 - sill) % 150, (dx // 2 - cx) % 150), (0, 1))
        save(name, front, gain=1.15)
        save("window_open" + name.removeprefix("facade"), window, gain=1.15)
    sheet = Image.open(SRC / "ward7_props.png")
    print("ward7_props")
    for name, (box, density) in PROPS.items():
        a = shrink(sheet.crop(box), ((box[2] - box[0]) // ART, (box[3] - box[1]) // ART))
        if name == "sign_red_circuit":
            a = red_circuit(a)
        save(name, drop_specks(a), density)
    sizes = json.loads((OUT / "pieces.json").read_text())
    sizes.update(PIECES)
    (OUT / "pieces.json").write_text(json.dumps(sizes, indent=1) + "\n")


if __name__ == "__main__":
    main()
