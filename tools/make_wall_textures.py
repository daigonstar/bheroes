"""Give every ward its own walls, made from the pictures Robb already painted.

Two things made the walls look wrong. Wards without their own concrete, metal or
brick borrowed Cinder Ward's, so rusty Cinder concrete turned up in the town
hall and under the city centre. And many paintings are only 2 to 4 metres wide,
so a stain, a poster or a coloured stripe came back again and again up the wall.

This script makes bigger, calmer pictures from the same paintings and saves them
under the same name in the ward's own folder. scripts/world/ps1_set.gd looks in
that folder first, so no 3D set has to be rebuilt.

    python tools/make_wall_textures.py            every wall
    python tools/make_wall_textures.py ward3      one ward

Then open Godot once to import them (keep Mipmaps > Generate on).

Run it again after any tools/slice_*.py: those write the plain, small version of
some of these walls. The untouched paintings this script reads are kept in
art_source/walls/. 20 pixels is one metre. The bottom edge of a picture is the
floor, so a stripe can sit at a chosen height.
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.join(ROOT, "art_source", "walls")
TEX = os.path.join(ROOT, "assets", "textures")
LUMA = np.array([0.299, 0.587, 0.114])


# ---------------------------------------------------------------- helpers

def load(name):
    """A painting from art_source/walls/, e.g. "ward3/brick_wet", as numbers 0 to 255."""
    return np.asarray(Image.open(os.path.join(SRC, name + ".png")).convert("RGB")).astype(float)


def save(ward, name, img):
    path = os.path.join(TEX, ward, name + ".png")
    Image.fromarray(np.clip(img + 0.5, 0, 255).astype(np.uint8)).save(path)
    print(f"{ward}/{name}  {img.shape[1]}x{img.shape[0]}")


def luma(img):
    return img @ LUMA


def blur(grey, sigma):
    """Soft blur that wraps round the edges, so tiles still join."""
    h, w = grey.shape
    fy, fx = np.fft.fftfreq(h)[:, None], np.fft.fftfreq(w)[None, :]
    return np.fft.ifft2(np.fft.fft2(grey) * np.exp(-2 * (np.pi * sigma) ** 2 * (fx ** 2 + fy ** 2))).real


def flatten(img, sigma=8, amount=1.0):
    """Take out broad dark and light bands, which show up as stripes when a tile repeats."""
    low = blur(luma(img), sigma)
    return img * (1 + amount * (low.mean() / np.maximum(low, 1) - 1))[..., None]


def quilt(src, w, h, block=24, lap=8, seed=1, keep=None):
    """A bigger picture sewn together from random patches of a small one, along the
    seams that show least. keep marks which pixels of src may be used."""
    rng = np.random.default_rng(seed)
    sh, sw = src.shape[:2]
    step = block - lap
    nx, ny = max(1, round(w / step)), max(1, round(h / step))
    xs = [round(i * w / nx) for i in range(nx)]
    ys = [round(i * h / ny) for i in range(ny)]
    wrap = np.pad(src, ((0, block), (0, block), (0, 0)), mode="wrap")
    ok = np.ones((sh, sw), bool)
    if keep is not None:
        bad = np.pad(~keep, ((0, block), (0, block)), mode="wrap")
        for y in range(sh):
            for x in range(sw):
                ok[y, x] = not bad[y:y + block, x:x + block].any()
    spots = np.argwhere(ok)
    if len(spots) > 900:
        spots = spots[rng.choice(len(spots), 900, replace=False)]
    patches = np.stack([wrap[y:y + block, x:x + block] for y, x in spots])
    out, done = np.zeros((h, w, 3)), np.zeros((h, w), bool)
    used = np.zeros(len(spots))
    for y in ys:
        for x in xs:
            iy, ix = np.arange(y, y + block) % h, np.arange(x, x + block) % w
            here, there = out[np.ix_(iy, ix)], done[np.ix_(iy, ix)]
            diff = ((patches - here) ** 2).sum(3) * there
            err = diff.sum((1, 2)) / max(1, there.sum())
            # A patch used before, or one from close by, costs a little extra.
            err = err + used * (np.median(err) * 0.5 + 1)
            best = rng.choice(np.argsort(err)[:4])
            used += np.exp(-((spots - spots[best]) ** 2).sum(1) / 30.0)
            take = np.ones((block, block), bool)
            cost = diff[best]
            for turn in range(4):  # cut the seam on each side that already has something
                c, t, m = np.rot90(cost, turn), np.rot90(there, turn), np.rot90(take, turn)
                if t[:, :lap].mean() < 0.9:
                    continue
                path = c[:, :lap].copy()
                for r in range(1, block):
                    up = np.pad(path[r - 1], 1, constant_values=1e18)
                    path[r] += np.minimum(np.minimum(up[:-2], up[1:-1]), up[2:])
                k = int(path[-1].argmin())
                for r in range(block - 1, -1, -1):
                    m[r, :k] = False
                    if r:
                        lo, hi = max(0, k - 1), min(lap, k + 2)
                        k = lo + int(path[r - 1, lo:hi].argmin())
            take |= ~there
            here[take] = patches[best][take]
            out[np.ix_(iy, ix)] = here
            done[np.ix_(iy, ix)] = True
    return out


def grade(img, colour, amount=0.6, contrast=1.0, keep_rust=0.0):
    """Repaint towards a colour ("rrggbb"), whose brightness becomes the average.
    keep_rust (0 to 1) leaves that much of the orange in the original."""
    want = np.array([int(colour[i:i + 2], 16) for i in (0, 2, 4)], float)
    grey = luma(img)
    mean = grey.mean()
    lum = np.maximum(0, 1 + (grey / mean - 1) * contrast)
    own = img / np.maximum(grey, 1)[..., None] * (want @ LUMA)
    mix = np.full(grey.shape, amount)
    if keep_rust:
        orange = np.clip((img[..., 0] - img[..., 2] - 22) / 40, 0, 1)
        mix = mix * (1 - keep_rust * orange)
    return (own * (1 - mix[..., None]) + want * mix[..., None]) * lum[..., None]


def bricks(src, size, start, grid, wall, seed=1, half=True, stripe=None, band=None, spare=0.25, even=0.0):
    """Lay a wall brick by brick from a painted one, so no crack comes back in a row.
    All sizes are in pixels of the painting:
    size: (width, height) of a brick with its mortar. start: (left, top) of the first one.
    grid: (bricks, courses) to pick from. wall: (bricks, courses) to lay.
    half: every second course is shifted by half a brick; False for square tiles.
    stripe: the painted course with a coloured stripe, band: which course above the
    floor gets it. spare: how often a more damaged brick is used.
    even: how far (0 to 1) to make all the bricks equally bright."""
    rng = np.random.default_rng(seed)
    (bw, ch), (left, top), (cols, rows), (out_cols, out_rows) = size, start, grid, wall
    pw, ph = int(np.ceil(bw)), int(np.ceil(ch))

    def cut(r, c):
        y = round(top + r * ch)
        x = round(left + (c + (0.5 if half and r % 2 else 0.0)) * bw)
        return src[y:y + ph, x:x + pw]

    cells = {(r, c): cut(r, c) for r in range(rows) for c in range(cols)}
    plain = [k for k in cells if k[0] != stripe]
    middle = np.median(np.concatenate([cells[k].reshape(-1, 3) for k in plain]), axis=0)
    level = np.mean([luma(cells[k]).mean() for k in plain])
    plain.sort(key=lambda k: np.abs(cells[k] - middle).mean())
    good = plain[:max(1, int(len(plain) * 0.6))]
    h, w = round(ch * out_rows), round(bw * out_cols)
    out = np.zeros((h, w, 3))
    for k in range(out_rows):
        for c in range(out_cols):
            if stripe is not None and out_rows - 1 - k == band:
                piece = cells[stripe, rng.integers(cols)]
            else:
                pool = plain if rng.random() < spare else good
                piece = cells[pool[rng.integers(len(pool))]]
                piece = piece * (1 + even * (level / luma(piece).mean() - 1))
            y0, y1 = round(k * ch), min(h, round((k + 1) * ch))
            x0 = round((c + (0.5 if half and k % 2 else 0.0)) * bw)
            x1 = round((c + 1 + (0.5 if half and k % 2 else 0.0)) * bw)
            out[y0:y1][:, np.arange(x0, x1) % w] = piece[:y1 - y0, :x1 - x0]
    return out


def panels(src, nx, ny, seed=1, vary=0.07, turn=True):
    """Repeat one panel, turning some of them over and shading each a little differently."""
    rng = np.random.default_rng(seed)
    rows = []
    for _ in range(ny):
        row = []
        for _ in range(nx):
            p = src[:, ::-1] if turn and rng.random() < 0.5 else src
            row.append(p * (1 + rng.uniform(-vary, vary)))
        rows.append(np.concatenate(row, 1))
    return np.concatenate(rows, 0)


def calm(img, amount):
    """Pull everything towards the wall's main colour, so a pattern stays behind the hero."""
    return img + (np.median(img.reshape(-1, 3), axis=0) - img) * amount


def heal(img, axis, width=32):
    """Hide the join where a picture meets its own copy. A strip from the middle of the
    picture is laid over the join and cut along the line that shows least on both sides.
    axis 1: left and right edges, axis 0: top and bottom."""
    if axis == 0:
        return heal(img.transpose(1, 0, 2), 1, width).transpose(1, 0, 2)
    h, w = img.shape[:2]
    old = np.roll(img, width // 2, 1)[:, :width]
    half = width // 2
    best = None
    for x in range(half, w - width - half + 1, 2):
        diff = ((img[:, x:x + width] - old) ** 2).sum(2)
        cuts, total = [], 0.0
        for side in (diff[:, :half], diff[:, half:]):
            path = side.copy()
            for r in range(1, h):
                up = np.pad(path[r - 1], 1, constant_values=1e18)
                path[r] += np.minimum(np.minimum(up[:-2], up[1:-1]), up[2:])
            k = int(path[-1].argmin())
            total += path[-1, k]
            cut = [k]
            for r in range(h - 1, 0, -1):
                lo, hi = max(0, k - 1), min(half, k + 2)
                k = lo + int(path[r - 1, lo:hi].argmin())
                cut.append(k)
            cuts.append(cut[::-1])
        if best is None or total < best[0]:
            best = (total, x, cuts)
    _, x, (left, right) = best
    out = old.copy()
    for r in range(h):
        out[r, left[r]:half + right[r]] = img[r, x + left[r]:x + half + right[r]]
    rolled = np.roll(img, half, 1)
    rolled[:, :width] = out
    return np.roll(rolled, -half, 1)


def load_cut(name):
    """Like load, but keeps the see-through part of a picture."""
    return np.asarray(Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")).astype(float)


def wire(img, points, colour, thick=1):
    """Draw a cable through (x, y) points, one pixel wide unless thick says more."""
    dark = 0.75 * np.array(colour, float)
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        for x in range(x0, x1 + 1):
            y = round(y0 + (y1 - y0) * (x - x0) / max(1, x1 - x0))
            for k in range(thick):
                img[y + k, x] = (*(colour if k == 0 else dark), 255)


# ---------------------------------------------------------------- the wards

def plain_concrete():
    """Cinder Ward's concrete without its ledge and torn poster."""
    src = load("cinder_ward/concrete")
    keep = np.ones(src.shape[:2], bool)
    keep[32:], keep[:2], keep[10:28, 61:76] = False, False, False
    return src, keep


def cinder_brick():
    """Sooty red brick with a few patches of old plaster, instead of a patch every four metres."""
    rng = np.random.default_rng(5)
    src = load("cinder_ward/brick")
    # Top left corners of the whole bricks in the painting. Each is 10 x 4 with its mortar.
    corners = [(43, 4), (52, 4), (62, 4), (70, 4), (35, 8), (48, 8), (57, 8), (66, 8), (33, 12), (26, 25), (4, 33), (8, 29)]
    cells = [src[y:y + 4, x:x + 10] for x, y in corners]
    level = np.mean([luma(c).mean() for c in cells])
    wall = np.zeros((200, 240, 3))
    for k in range(50):
        for c in range(24):
            cell = cells[rng.integers(len(cells))]
            cell = cell * (1 + 0.6 * (level / luma(cell).mean() - 1))
            wall[k * 4:k * 4 + 4][:, (np.arange(10) + c * 10 + 5 * (k % 2)) % 240] = cell
    # The two plaster patches: the beige one on the left, the grey one on the right.
    grey = luma(src)
    red = blur(src[..., 0] - src[..., 2], 1.0)
    beige = (np.arange(80)[None, :] < 37) & (blur(grey, 1.0) > 74) & (red < 32)
    dull = (np.arange(80)[None, :] > 43) & (red < 17) & (np.arange(40)[:, None] > 11)
    for mask, x, y in ((beige, 20, 32), (dull, 150, 120), (beige, 150, 12), (dull, 10, 148)):
        for sy, sx in np.argwhere(mask):
            wall[(y + sy) % 200, (x + sx) % 240] = src[sy, sx]
    return wall


def tunnel_cables():
    """Cables that run on from one junction box to the next. The painted ones stopped
    short between the boxes, and the loose ends above and below led nowhere."""
    img = load_cut("cinder_ward/tunnel_cables")
    iron, pink, teal = (56, 54, 48), (128, 52, 84), (38, 92, 104)
    img[:5] = 0                 # loose ends above the boxes
    img[17:, 14:26] = 0         # and below the first one
    img[:, 38:46] = 0
    wire(img, [(38, 8), (46, 11)], iron, 2)
    wire(img, [(38, 11), (41, 12), (46, 15)], pink)
    wire(img, [(37, 14), (41, 15), (47, 14)], teal)
    img[:, 67:] = 0
    wire(img, [(67, 6), (72, 7), (78, 8)], iron, 2)
    wire(img, [(67, 11), (71, 13), (75, 13), (78, 11)], pink)
    wire(img, [(67, 13), (71, 16), (75, 16), (78, 14)], teal)
    return img


def hazard_edge():
    """Four whole stripes, so the next copy carries on where this one ends."""
    rng = np.random.default_rng(1)
    img = load("cinder_ward/hazard_edge")
    h, w = 12, img.shape[1]
    for y in range(1, h):
        row = img[y].copy()
        warm = row[:, 0] - row[:, 2] > 60
        for x in range(w):
            lit = (x + y) % (w / 4) < w / 8
            pool = np.flatnonzero(warm if lit else ~warm)
            near = pool[np.argsort(np.abs(pool - x))[:3]]
            img[y, x] = row[near].mean(0) * (1 + rng.uniform(-0.05, 0.05))
    return img


def plain_stone(w, h):
    """The face of Cinder Ward's slab, without its ledges."""
    src = load("cinder_ward/slab")
    keep = np.zeros(src.shape[:2], bool)
    keep[8:27, 3:36] = True
    return flatten(quilt(src, w, h, 14, 5, 6, keep), 10)


def slab():
    """Big cast blocks with a thin joint, instead of a light ledge every two metres."""
    wall = plain_stone(228, 152)
    rng = np.random.default_rng(6)
    for row in range(4):
        y = row * 38
        for k in range(4):
            x = (k * 57 + 28 * (row % 2)) % 228
            cols = (x + np.arange(57)) % 228
            wall[y:y + 38, cols] *= 1 + rng.uniform(-0.05, 0.05)
            wall[y:y + 38, x] *= 0.6
            wall[y:y + 38, (x + 1) % 228] *= 1.14
        wall[y] *= 0.6
        wall[y + 1] *= 1.14
    return wall


def rock():
    """The same rock over a wider stretch, its pale boulders toned down."""
    src = load("hub/rock")
    grey = luma(src)
    limit = np.percentile(grey, 88)
    src = src * np.where(grey > limit, (limit + (grey - limit) * 0.3) / np.maximum(grey, 1), 1)[..., None]
    return quilt(src, 240, 160, 44, 16, 9)


def ground_cut(stone, pipe):
    """What you see under a street: a course of big stones, a pipe, then older, darker
    stone. stone and pipe are colours. The top edge of the picture is the street.
    240 x 160, so 12 by 8 metres."""
    rng = np.random.default_rng(12)
    wall = grade(plain_stone(240, 160), stone, 0.8, 0.9)
    courses = [(0, 26, 60), (26, 58, 240), (58, 76, 40), (76, 94, 40), (94, 112, 40), (112, 136, 48), (136, 160, 48)]
    for n, (y0, y1, wide) in enumerate(courses):
        shade = 1.12 if n == 0 else 0.55 if n == 1 else 1.0 - 0.06 * n  # the pipe runs in a recess
        for k in range(240 // wide):
            cols = (np.arange(wide) + k * wide + (wide // 2) * (n % 2)) % 240
            wall[y0:y1, cols] *= shade * (1 + rng.uniform(-0.07, 0.07))
            if wide < 240:
                wall[y0:y1, cols[0]] *= 0.5
                wall[y0:y1, cols[1]] *= 1.15
        wall[y0] *= 0.45
        wall[y0 + 1] *= 1.2 if n != 1 else 0.7
    # A round pipe, light on its upper side, with a collar every 80 pixels.
    colour = np.array([int(pipe[i:i + 2], 16) for i in (0, 2, 4)], float)
    grain = luma(plain_stone(240, 160))[:14, :, None]
    grain = grain / grain.mean()
    round_ = np.array([0.35, 0.75, 1.1, 1.35, 1.2, 1.0, 0.9, 0.78, 0.65, 0.5, 0.3])[:, None, None]
    wall[37:48] = colour * round_ * (0.5 + 0.5 * grain[:11])
    wall[48:51] *= 0.6
    for x in (30, 110, 190):
        thick = np.interp(np.linspace(0, 10, 15), np.arange(11), round_[:, 0, 0])[:, None, None]
        wall[35:50, x:x + 5] = colour * thick * 1.15
        wall[35:50, x + 5] = colour * 0.3
    return wall


def cinder_ward():
    save("cinder_ward", "ground_cut", ground_cut("6b625c", "7a4a36"))
    save("cinder_ward", "slab", slab())
    save("hub", "rock", rock())
    concrete, keep = plain_concrete()
    wall = flatten(quilt(concrete, 200, 160, 20, 7, 3, keep), 12)
    brick = cinder_brick()
    tiles = bricks(load("cinder_ward/tunnel_tiles"), (6.4, 6.5), (0, 6.8), (6, 4), (35, 30), 4, False, spare=0.15, even=0.7)
    for name in ("concrete", "concrete_wall"):
        save("cinder_ward", name, wall)
    for name in ("brick", "brick_wall"):
        save("cinder_ward", name, brick)
    save("cinder_ward", "tunnel_tiles", tiles)
    save("cinder_ward", "metal", panels(load("cinder_ward/metal"), 5, 4, 2))
    save("cinder_ward", "tunnel_cables", tunnel_cables())
    save("cinder_ward", "hazard_edge", hazard_edge())
    road = heal(heal(load("cinder_ward/asphalt"), 1), 0, 16)
    for name in ("asphalt", "asphalt_puddles"):
        save("cinder_ward", name, road)


def tailor_wall():
    """Striped paper with a mended patch here and there, not eight in every seven metres."""
    src = load("missions/tailor_wall")
    paper = np.median(np.concatenate([src[2:15], src[62:74]]), axis=0)      # each stripe's own colour
    clean = np.repeat(paper[None], 144, 0)
    clean *= 1 + (np.random.default_rng(3).normal(0, 0.012, (144, 144)))[..., None]
    wall = np.tile(clean, (2, 3, 1))
    # Each patch: where it is in the painting (left, top, right, bottom), and which copy keeps it.
    for (x0, y0, x1, y1), col, row in (((18, 15, 56, 57), 0, 0), ((104, 30, 133, 58), 2, 0),
            ((3, 70, 58, 125), 1, 1), ((87, 88, 139, 138), 2, 1)):
        piece = src[y0:y1, x0:x1]
        off = np.abs(piece - clean[y0:y1, x0:x1]).sum(2) > 45
        solid = blur(off.astype(float), 1.2) > 0.4
        for _ in range(2):  # fill the middle: anything with patch on both sides belongs to it
            solid = (np.maximum.accumulate(solid, 1) & np.maximum.accumulate(solid[:, ::-1], 1)[:, ::-1]
                     & np.maximum.accumulate(solid, 0) & np.maximum.accumulate(solid[::-1], 0)[::-1])
        wall[row * 144 + y0:row * 144 + y1, col * 144 + x0:col * 144 + x1][solid] = piece[solid]
    return wall


def ward7():
    holes = bricks(load("ward7/abattoir_tile"), (9.25, 9.375), (0, 0), (7, 7), (26, 24), 5, False, spare=0.12, even=0.5)
    save("ward7", "abattoir_tile", holes)
    save("missions", "tailor_wall", tailor_wall())
    save("ward7", "concrete", grade(flatten(quilt(load("cinder_side/plaster_old"), 200, 160, 40, 12, 2), 14), "4a3d40", 0.7, 0.9))
    save("ward7", "metal", grade(panels(load("cinder_ward/metal"), 5, 4, 7), "55403f", 0.7, 1.0, 0.6))
    save("ward7", "plate", grade(panels(load("cinder_ward/plate"), 4, 4, 8, 0.05, False), "553c3a", 0.6, 1.0, 0.6))
    save("ward7", "tunnel_tiles", holes)


def shed_wall():
    """Clean panels with one green line at chest height, not one every four metres."""
    src = load("dock19/shed_wall")
    rusty = src.copy()
    rusty[36:66] = np.median(src[24:34], axis=0)  # a panel without the line
    plain = np.repeat(np.median(rusty, axis=1)[:, None], 80, 1)  # and one without rust
    plain[:, 10:15] = src[24:34, 10:15].mean(0)
    plain[:4], plain[74:] = src[:4], src[74:]
    upper = np.concatenate([np.concatenate([plain, rusty, plain, plain], 1), np.concatenate([plain, plain, plain, rusty[:, ::-1]], 1)], 0)
    lower = np.concatenate([src, plain, plain, plain], 1)
    lower[36:50] = np.tile(np.median(src[36:50], axis=1)[:, None], (1, 320, 1))
    return np.concatenate([upper, lower], 0)


def dock19():
    save("dock19", "shed_wall", shed_wall())
    save("dock19", "concrete", grade(panels(load("hub/bunker_wall"), 3, 2, 4, 0.05), "55584f", 0.7, 1.1, 0.7))
    save("dock19", "metal", grade(panels(load("cinder_ward/metal"), 5, 4, 9), "40464c", 0.75, 1.0, 0.9))
    save("dock19", "plate", grade(panels(load("cinder_ward/plate"), 4, 4, 10, 0.05, False), "3b4349", 0.8, 1.0, 0.8))
    rust = load("ward7/wall_rust")
    save("dock19", "wall_rust", grade(rust, "5d6668", 0.75, 1.0, 0.75))
    for name in ("corrugated", "corrugated_sheet"):
        save("dock19", name, grade(rust, "434845", 0.8, 0.9, 0.7))


def nave_wall():
    """The crooked pipe made straight, so it meets itself when the wall repeats upwards."""
    img = load("metro/nave_wall")
    pipe = img[24:34, 138:146].copy()  # a straight piece of it
    for y in [*range(34, 96), *range(5)]:
        left, right = img[y, 129:131].mean(0), img[y, 149:153].mean(0)
        grain = img[y, 150:169] - img[y, 150:169].mean(0)
        mix = np.linspace(0, 1, 19)[:, None]
        img[y, 130:149] = left * (1 - mix) + right * mix + grain * 0.5  # bare wall over the bend
        img[y, 138:146] = pipe[(y * 3) % 10]
    return img


def pump_wall():
    """Wet brick with the pale slime line on one course in ten."""
    src = load("metro/pump_wall")
    clean, slimy = calm(src[2:26], 0.3), src[26:50]
    order = [clean, clean, slimy, clean, clean, clean, clean, clean, clean, clean]
    rng = np.random.default_rng(4)
    return np.concatenate([np.roll(c, int(rng.integers(204)), 1) for c in order], 0)


def metro():
    save("metro", "pump_wall", pump_wall())
    save("metro", "nave_wall", nave_wall())
    save("metro", "concrete", grade(load("metro/platform_slab"), "56555a", 0.6, 0.9))
    save("metro", "metal", grade(panels(load("cinder_ward/metal"), 5, 4, 11), "3f4047", 0.8, 1.0, 0.7))
    save("metro", "plate", grade(panels(load("cinder_ward/plate"), 4, 4, 12, 0.05, False), "423f47", 0.8, 1.0, 0.7))
    # One coloured course above head height, instead of one every four metres.
    save("metro", "station_tile", bricks(load("metro/station_tile"), (24.4, 12.9), (10, 6.6), (6, 5), (10, 18), 1, True, 1, 4, 0.2))
    save("metro", "concourse_tile", bricks(load("metro/concourse_tile"), (26.6, 12.9), (10.2, 8.2), (5, 5), (9, 18), 2, True, 1, 4, 0.3))
    save("metro", "halt_tile", bricks(load("metro/halt_tile"), (24.5, 12.9), (9.5, 7), (6, 5), (10, 18), 3, True, 1, 4, 0.2))


def centre():
    save("centre", "ground_cut", ground_cut("66687a", "7d8496"))
    save("centre", "marble", heal(load("centre/marble"), 0))
    save("centre", "concrete", grade(load("centre/pale_stone"), "65656b", 0.6))
    save("centre", "metal", calm(grade(panels(load("cinder_ward/metal"), 5, 4, 13, 0.03), "50545f", 1.0, 0.8), 0.35))
    save("centre", "plate", calm(grade(panels(load("cinder_ward/plate"), 4, 4, 14, 0.03, False), "4b4f5a", 1.0, 0.8), 0.3))
    save("centre", "brick_wall", grade(load("dock19/light_white"), "46433f", 0.7, 0.9))
    save("centre", "arcade_wall", calm(load("centre/arcade_wall"), 0.5))
    save("centre", "back_brick", grade(load("centre/back_brick"), "50506e", 0.6))
    # Station tiles: a dark foot, one blue and red band above head height, plain above.
    t = load("centre/station_tile")
    cream, blue, dark = t[36:72], t[8:30], t[84:96]
    wall = np.concatenate([cream] * 5 + [cream[12:]] + [blue] + [cream] + [cream[:10]] + [dark])
    save("centre", "station_tile", wall * 0.82)  # a hero in black needs contrast, not glare


def school_wall():
    """Green tiles to waist height and cream above, with one row of coat hooks in three."""
    src = load("ward3/school_wall")
    bare = src.copy()
    row = src[0:12]
    bare[12:24] = np.roll(row, 48, 1)
    bare[24:36], bare[36:48] = np.roll(row, 36, 1), np.roll(row, 60, 1)
    bare[:48] = calm(bare[:48], 0.4)
    low = np.concatenate([src, bare, bare], 1)
    cream = np.concatenate([bare[:48], bare[:48]], 0)
    return np.concatenate([np.concatenate([cream, cream[:, ::-1], cream], 1), low], 0)


def ward3():
    save("ward3", "ground_cut", ground_cut("5c6660", "4f6a5e"))
    save("ward3", "school_wall", school_wall())
    # The stripes come round every 26 pixels, so three of them join up. The roads get their join hidden.
    save("ward3", "barrier_concrete", load("ward3/barrier_concrete")[10:88, 10:88])
    for road in ("road_wet", "road_scar"):
        src = load("ward3/" + road)
        img = heal(heal(src, 1), 0)
        if road == "road_wet":
            img[55:68] = src[55:68]  # the painted line already joins
        save("ward3", road, img)
    save("ward3", "concrete", grade(panels(load("hub/bunker_wall"), 3, 2, 6, 0.05), "464d48", 0.8, 1.0, 0.4))
    save("ward3", "metal", grade(panels(load("cinder_ward/metal"), 5, 4, 15), "434c48", 0.85, 1.0, 0.7))
    save("ward3", "corrugated", load("ward3/balcony_metal"))
    wet = load("ward3/brick_wet")
    long_wet = quilt(wet, 288, 192, 40, 10, 8)
    save("ward3", "brick", long_wet)
    save("ward3", "brick_wall", long_wet)
    save("ward3", "brick_wet", long_wet)
    save("ward3", "facade_slate", grade(load("ward7/facade_slate"), "4a5250", 0.8, 1.0, 1.0))
    timber = load("dock19/timber")
    gap = timber[..., 2] > timber[..., 0] + 6  # the dock's water between the boards
    timber[gap] = (22, 19, 18)
    save("ward3", "timber", grade(timber, "3d332c", 0.7))
    # Posters on one patch of brick in four.
    post = load("ward3/brick_posters")
    save("ward3", "brick_posters", np.concatenate([np.concatenate([wet, wet], 1), np.concatenate([post, wet], 1)], 0))
    ward3_plaster()


def ward3_plaster():
    """Plaster with one run of pipe above the doors, not a pipe every five metres."""
    src = load("ward3/exchange_wall")
    keep = np.ones(src.shape[:2], bool)
    keep[:, 12:33], keep[66:88] = False, False
    wall = calm(quilt(flatten(src, 14), 192, 192, 32, 14, 5, keep), 0.35)
    # From one clamp to just before the next is 48 pixels, so four lengths fill the picture
    # and the pipe also joins where the wall starts again.
    run = src[67:86, 40:88]
    pipe = luma(run) < 98
    y = 192 - 87
    for x in range(0, 192, 48):
        wall[y:y + 19, x:x + 48][pipe] = run[pipe]
    save("ward3", "exchange_wall", wall)


WARDS = {f.__name__: f for f in (cinder_ward, ward7, dock19, metro, centre, ward3)}

if __name__ == "__main__":
    for ward in sys.argv[1:] or WARDS:
        WARDS[ward]()
