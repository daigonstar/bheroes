#!/usr/bin/env python3
"""Cut Robb's painted scenery for the three hero side missions into cards.

The sheets are in art_source/tilesets/missions/, painted from
docs/environment_art_prompts.md (pictures 1 to 7) on a flat magenta or green
background. Each piece is cut out, its background removed, scaled to game size
and saved in assets/textures/missions/, with pieces.json for the Blender builds.

    python3 tools/slice_mission_sets.py      (needs Pillow, numpy and scipy)

A piece's size is its height in metres next to a hero, who is 1.8 m tall. After
changing a size, run the Blender builds again (docs/dev/hero-missions.md).
Changing only the picture needs no build.

Pieces in GLOWS get a second picture, <name>_glow, with only their lit parts.
It is laid over the first one so that lamps and threads shine in the dark.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

from slice_ui import key_out

ROOT = Path(__file__).resolve().parent.parent
SHEETS = ROOT / "art_source/tilesets/missions"
OUT = ROOT / "assets/textures/missions"
PX = 20  # wall pixels in a metre
DENSITY = 4  # these are drawn four times as fine as that

# sheet: how many pieces are in each row, and (name, height in metres) in reading order
PROPS = {
    "tailor_props": ([4, 5, 5], [
        ("form_first", 1.62), ("form_second", 1.64), ("form_guard", 1.75), ("form_plain", 1.45),
        ("tailor_table", 1.4), ("tailor_shelf", 2.7), ("tailor_counter", 1.5), ("tailor_mirror", 3.1), ("tailor_machine", 1.5),
        ("tailor_box", 0.8), ("tailor_strand", 1.9), ("hall_shoji", 3.7), ("hall_rack", 1.7), ("roof_tank", 3.4)]),
    "gate_props": ([4, 4, 4], [
        ("gate_doors", 4.0), ("gate_crest", 1.25), ("gate_lamp", 1.75), ("gate_lamp_down", 1.05),
        ("gate_lantern", 2.0), ("gate_pine", 8.0), ("gate_notice", 2.6), ("gate_candles", 0.6),
        ("gate_bundle", 0.75), ("gate_umbrella", 0.8), ("gate_bowls", 0.42), ("gate_blanket", 0.5)]),
    "works_props": ([5, 5, 5], [
        ("shop_plinth", 1.7), ("shop_sign", 1.3), ("works_lift", 3.3), ("works_crate", 2.5), ("works_hook", 1.0),
        ("works_press", 2.2), ("works_hands", 1.9), ("works_head", 0.8), ("works_console", 1.95), ("works_drawer", 1.1),
        ("paint_bench", 2.0), ("paint_bench_bare", 1.28), ("paint_shelf", 1.9), ("paint_window", 1.9), ("paint_photo", 0.78)]),
}
# strip: (name, top and bottom row on the sheet, height in metres, width in repeats)
STRIPS = [("back_house", 0, 628, 9.0, 1.0), ("back_ward7", 640, 1325, 9.0, 0.5)]
STRIP_DENSITY = 2
STRIP_VIEW = 2576  # the rows above are on a sheet this wide

# Walls and floors: (name, how wide and tall one repeat is in metres, how much rim
# to cut off, how many pixels to fade at the seam)
SURFACES = {
    "tailor_surfaces": [
        ("tailor_wall", 3.6, 0.02, 6), ("tailor_panel", 1.6, 0.0, 1), ("tailor_boards", 3.2, 0.01, 2), ("tailor_cold", 3.2, 0.005, 2),
        ("hall_wall", 4.0, 0.0, 1), ("hall_floor", 3.2, 0.005, 3), ("hall_ceiling", 3.2, 0.0, 1), ("roof_slab", 3.2, 0.01, 3)],
    "gate_surfaces": [
        ("gate_step", 2.4, 0.0, 2), ("gate_flags", 3.2, 0.0, 1), ("gate_rock", 3.2, 0.0, 4), ("gate_wall", 2.4, 0.0, 4),
        ("gate_roof", 2.0, 0.0, 2), ("gate_wood", 2.0, 0.0, 2), ("gate_eave", 2.4, 0.0, 1), ("gate_house", 3.2, 0.0, 1)],
    "works_surfaces": [
        ("shop_panel", 3.4, 0.0, 1), ("works_wall", 3.4, 0.0, 2), ("works_floor", 3.2, 0.02, 1), ("casting_wall", 2.4, 0.0, 1),
        ("records_wall", 2.4, 0.0, 1), ("paint_wall", 4.4, 0.08, 8), ("paint_dado", 1.2, 0.0, 1), ("paint_boards", 3.2, 0.01, 3)],
}
SURFACE_DENSITY = 2

# What shines: warm threads and beads, a lit lantern, a red light.
GLOWS = {
    "form_first": "warm", "form_second": "warm", "form_guard": "warm", "tailor_table": "warm", "tailor_strand": "warm",
    "works_press": "red", "works_console": "red", "works_drawer": "pale", "gate_notice": "cyan",
}
PIECES = {}


def lit_part(a, kind):
    r, g, b = (a[..., i].astype(int) for i in range(3))
    want = {
        "warm": (r > 200) & (r - b > 110) & (g > 70),
        "red": (r > 170) & (g < 90) & (b < 90),
        "pale": (b > 235) & (g > 225) & (r > 120),
        "cyan": (b > 230) & (g > 220) & (r < 170),
    }[kind]
    out = a.copy()
    out[..., 3] = np.where(want & (a[..., 3] > 0), 255, 0)
    return out


def shrink(a, size):
    """Average down with colours weighted by alpha, then hard edges."""
    f = a.astype(np.float32)
    w = f[..., 3:] / 255.0
    layers = [np.asarray(Image.fromarray((f[..., i] * w[..., 0]).astype(np.float32)).resize(size, Image.BOX)) for i in range(3)]
    cover = np.asarray(Image.fromarray(w[..., 0]).resize(size, Image.BOX))
    rgb = np.stack(layers, -1) / np.maximum(cover, 1e-3)[..., None]
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), (cover > 0.45) * 255]).astype(np.uint8), "RGBA")


def save(name, a, metres, density=DENSITY, wide=None):
    """a: the piece, trimmed. metres: how tall it stands."""
    h = round(metres * PX)
    w = round((wide or metres * a.shape[1] / a.shape[0]) * PX)
    img = shrink(a, (w * density, h * density))
    img.save(OUT / f"{name}.png")
    PIECES[name] = {"size": [w * 2, h * 2], "density": density}
    return img


def without_halo(a, name):
    """The background shines through a glow or a beam of light: that part is not the piece."""
    r, g, b = (a[..., i].astype(int) for i in range(3))
    if name == "paint_bench":  # the lamp's beam came out pink
        pink = (r > 235) & (g > 130) & (g < 185) & (abs(b - g) < 40) & (b > 130)
        a[..., 3] = np.where(ndi.binary_dilation(pink, iterations=2) & (r - g > 40) & (b > 110), 0, a[..., 3])
        h, w = r.shape  # and its thin outline, which is all that's left of it over the table
        area = (slice(0, int(h * 0.36)), slice(int(w * 0.44), int(w * 0.80)))
        solid = a[area][..., 3] > 0
        a[area][..., 3] = np.where(ndi.binary_opening(solid, np.ones((9, 9))), 255, 0)
    if name == "tailor_table":  # the ring round the coil of thread
        a[..., 3] = np.where((r > 200) & (b > 90) & (b - g > 10), 0, a[..., 3])
    if name == "tailor_strand":
        a[..., 3] = np.where((r > 190) & (b > 110) & (g < 90), 0, a[..., 3])
    return a


def find_pieces(path, rows):
    """Every piece on a sheet in reading order, trimmed, on a clear background."""
    a = np.array(key_out(Image.open(path)))
    solid = a[..., 3] > 0
    want = sum(rows)
    for reach in (3, 6, 10, 15, 20):
        labels, n = ndi.label(ndi.binary_dilation(solid, iterations=reach))
        found = []
        for i, (ys, xs) in enumerate(ndi.find_objects(labels), 1):
            mine = (labels[ys, xs] == i) & solid[ys, xs]
            if mine.sum() > 2500:
                found.append((ys, xs, mine))
        if len(found) == want:
            break
    else:
        raise SystemExit(f"{path.name}: found {len(found)} pieces, wanted {want}")
    found.sort(key=lambda p: (p[0].start + p[0].stop) / 2)
    pieces, at = [], 0
    for n in rows:
        for ys, xs, mine in sorted(found[at:at + n], key=lambda p: p[1].start):
            part = a[ys, xs].copy()
            part[..., 3] = np.where(mine, 255, 0)
            pieces.append(part)
        at += n
    return pieces


def trim(a):
    yy, xx = np.nonzero(a[..., 3])
    return a[yy.min():yy.max() + 1, xx.min():xx.max() + 1]


def tile(a, size, crop=0.01, join=3, gain=1.0):
    """A wall or floor that repeats: the rim cut off, scaled to size, and its last
    few pixels faded into the opposite edge so the repeat has no seam. gain brings a
    picture that replaces an older one to what the ward's lamps were set up for."""
    h, w = a.shape[:2]
    cy, cx = max(3, round(h * crop)), max(3, round(w * crop))
    t = np.asarray(shrink(a[cy:h - cy, cx:w - cx], size)).astype(np.float32)
    for axis in (0, 1):
        b = np.moveaxis(t, axis, 0)
        for i in range(join):
            k = 0.5 * (1 - i / join)
            first, last = b[i].copy(), b[-1 - i].copy()
            b[i], b[-1 - i] = first * (1 - k) + last * k, last * (1 - k) + first * k
    t[..., :3] = np.clip(t[..., :3] * np.asarray(gain, np.float32), 0, 255)
    t[..., 3] = 255
    return t.astype(np.uint8)


def plain(t):
    """The same plaster without the dabs of colour: each is covered with plaster from beside it."""
    a = t.copy()
    base = np.median(a[..., :3].reshape(-1, 3), axis=0)
    dab = np.abs(a[..., :3].astype(int) - base).max(axis=2) > 22
    dab = ndi.binary_dilation(dab, iterations=2)
    r = np.random.default_rng(7)
    while dab.any():
        shift = tuple(int(v) for v in r.integers(0, a.shape[0], 2))
        from_a, from_dab = np.roll(a, shift, (0, 1)), np.roll(dab, shift, (0, 1))
        use = dab & ~from_dab
        a[use] = from_a[use]
        dab = dab & from_dab
    return a


def surfaces():
    for sheet, tiles in SURFACES.items():
        for a, (name, metres, crop, join) in zip(find_pieces(SHEETS / f"{sheet}.png", [4, 4]), tiles):
            n = round(metres * PX)
            t = tile(a, (n * SURFACE_DENSITY, n * SURFACE_DENSITY), crop, join)
            if name == "hall_floor":  # the worn strip runs along the hall, where the feet were
                t = np.roll(np.rot90(t), t.shape[0] // 2, 0)
            Image.fromarray(t).convert("RGB").save(OUT / f"{name}.png")
            if name == "paint_wall":
                Image.fromarray(plain(t)).convert("RGB").save(OUT / "paint_plain.png")
                PIECES["paint_plain"] = {"size": [n * 2, n * 2], "density": SURFACE_DENSITY}
            PIECES[name] = {"size": [n * 2, n * 2], "density": SURFACE_DENSITY}


def props(sheet, rows, names):
    for part, (name, metres) in zip(find_pieces(SHEETS / f"{sheet}.png", rows), names):
        part = trim(without_halo(part, name))
        save(name, part, metres)
        if name in GLOWS:
            save(name + "_glow", lit_part(part, GLOWS[name]), metres)
        extras(name, part, metres)


def extras(name, a, metres):
    """Pieces that are used in parts."""
    h, w = a.shape[:2]
    if name == "tailor_strand":  # one strand, without the rail it hangs from
        one = a[int(h * 0.165):, int(w * 0.33):int(w * 0.67)].copy()
        yy, xx = np.nonzero(one[..., 3])
        one = one[yy.min():yy.max() + 1, xx.min():xx.max() + 1]
        save("tailor_strand_one", one, metres * one.shape[0] / h)
        save("tailor_strand_one_glow", lit_part(one, "warm"), metres * one.shape[0] / h)
    if name == "works_hook":  # the rail and the hook on their own
        cols = np.nonzero(a[int(h * 0.5):, :, 3].any(axis=0))[0]
        rail = a[:int(h * 0.23), 4:cols.min() - 30]
        yy = np.nonzero(rail[..., 3].any(axis=1))[0]
        rail = rail[yy.min():yy.max() + 1]
        save("works_rail", rail, metres * rail.shape[0] / h)
        save("works_hook_one", a[:, cols.min():cols.max() + 1], metres)


def strips():
    a = np.array(key_out(Image.open(SHEETS / "mission_backdrops.png")))
    k = a.shape[1] / STRIP_VIEW
    for name, top, bottom, metres, part in STRIPS:
        s = a[int(top * k):int(bottom * k), :int(a.shape[1] * part)]
        yy = np.nonzero((s[..., 3] > 0).mean(axis=1) > 0.004)[0]
        s = s[yy.min():yy.max() + 1]
        save(name, s, metres, STRIP_DENSITY)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for sheet, (rows, names) in PROPS.items():
        props(sheet, rows, names)
    strips()
    surfaces()
    (OUT / "pieces.json").write_text(json.dumps(PIECES, indent=1) + "\n")
    print(f"{len(PIECES)} pieces in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
