"""Builds the city map's 3D model: Neo-Kurokawa as a small stepped model.

    python tools/blender/build_city_map.py        (needs `pip install bpy`)

Reads data/wards/*.tres for where each ward sits, so moving a ward there and
running this again moves its buildings. Writes assets/3d/hub/city_map.glb with
one object per ward (named after its id), plus "ground", "sea" and "filler". The game
colours each ward by its state (scripts/ui/world_map.gd).

Every face carries a 0 to 1 picture square, which the map's shader uses to draw
the glowing edges, and each box is plain: no textures needed.
"""
import glob
import math
import os
import random
import re

import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "3d", "hub", "city_map.glb")
LAYER_Z = [-1.1, 0.0, 1.1]  # same as WardData.LAYER_HEIGHTS
LEFT, RIGHT = -8.6, 9.2
# the ground, as (left, right, front, back, layer). South is the front. The
# street layer runs down to the sea in the south-east: that's the harbour.
QUAY = 4.4
TERRACE = [(LEFT, QUAY, -5.7, -2.3, 0), (QUAY, RIGHT, -5.7, -2.3, 1),
           (LEFT, RIGHT, -2.3, 3.4, 1), (LEFT, RIGHT, 3.4, 6.9, 2)]
SEA_FRONT, SEA_Z = -7.6, -1.25


class Mesh:
    def __init__(self, name):
        self.name, self.v, self.f, self.uv = name, [], [], []

    def quad(self, *pts):
        n = len(self.v)
        self.v += pts
        self.f.append(tuple(range(n, n + len(pts))))
        self.uv += [(0, 0), (1, 0), (1, 1), (0, 1)] if len(pts) == 4 else [(0, 0), (1, 0), (0.5, 1)]

    def box(self, cx, cy, z0, z1, w, d=None, top=1.0):
        """A block; top < 1 narrows it towards the roof."""
        d = d or w
        a = [(cx + sx * w / 2, cy + sy * d / 2, z0) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        b = [(cx + sx * w / 2 * top, cy + sy * d / 2 * top, z1) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for i in range(4):
            j = (i + 1) % 4
            if top > 0.01:
                self.quad(a[i], a[j], b[j], b[i])
            else:
                self.quad(a[i], a[j], (cx, cy, z1))
        if top > 0.01:
            self.quad(*b)

    def tube(self, cx, cy, z0, z1, r, r1=None, n=8):
        r1 = r if r1 is None else r1
        ring = [(math.cos(i * math.tau / n), math.sin(i * math.tau / n)) for i in range(n)]
        for i in range(n):
            (ax, ay), (bx, by) = ring[i], ring[(i + 1) % n]
            self.quad((cx + ax * r, cy + ay * r, z0), (cx + bx * r, cy + by * r, z0),
                      (cx + bx * r1, cy + by * r1, z1), (cx + ax * r1, cy + ay * r1, z1))
            if r1 > 0.01:
                self.quad((cx + ax * r1, cy + ay * r1, z1), (cx + bx * r1, cy + by * r1, z1), (cx, cy, z1))

    def link(self):
        me = bpy.data.meshes.new(self.name)
        me.from_pydata(self.v, [], self.f)
        layer = me.uv_layers.new(name="UVMap")
        for i, uv in enumerate(self.uv):
            layer.data[i].uv = uv
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(self.name, me))
        return sum(len(f) - 2 for f in self.f)


# ----------------------------------------------------------- one per ward
# x, y, z: the middle of the ward's ground

def cinder_ward(m, x, y, z, rng):
    """Low, crowded shop streets either side of one long road."""
    for i in range(6):
        for side in (-1, 1):
            m.box(x - 1.25 + i * 0.5, y + side * 0.42, z, z + rng.uniform(0.35, 0.8), 0.4, 0.5)
            if i % 2:
                m.box(x - 1.25 + i * 0.5, y + side * 1.0, z, z + rng.uniform(0.6, 1.25), 0.42, 0.42)
    m.box(x + 1.0, y + 1.0, z, z + 1.5, 0.14)                 # the relay mast


def ward7(m, x, y, z, rng):
    """Stacked rooftops climbing to a relay tower."""
    for i in range(7):
        a = i * math.tau / 7
        h = 0.7 + i * 0.16
        m.box(x + math.cos(a) * 0.95, y + math.sin(a) * 0.75, z, z + h, 0.55, 0.5)
        m.box(x + math.cos(a) * 0.95, y + math.sin(a) * 0.75, z + h, z + h + 0.12, 0.7, 0.62, 0.55)
    m.box(x, y, z, z + 1.7, 0.5, None, 0.7)
    m.box(x, y, z + 1.7, z + 2.6, 0.12, None, 0.3)
    m.tube(x, y, z + 1.95, z + 2.02, 0.3)


def flooded_metro(m, x, y, z, rng):
    """Half-sunk station vaults and a cathedral of pipes."""
    for i in range(3):
        m.tube(x - 1.0 + i * 0.75, y - 0.55, z, z + 0.34, 0.36, 0.2, 10)
    for i in range(5):
        h = (0.7, 1.05, 1.5, 1.05, 0.7)[i]
        m.box(x - 0.7 + i * 0.35, y + 0.55, z, z + h, 0.22, 0.34)
        m.box(x - 0.7 + i * 0.35, y + 0.55, z + h, z + h + 0.25, 0.22, 0.3, 0.0)


def dock19(m, x, y, z, rng):
    """The quay: container stacks, and cranes reaching over the water to a barge."""
    for i in range(6):
        for row in (0.75, 1.1):
            for k in range(rng.randint(1, 3)):
                m.box(x - 1.3 + i * 0.52, y + row, z + k * 0.2, z + 0.18 + k * 0.2, 0.44, 0.26)
    for dx in (-0.9, 0.1, 1.1):
        for lx in (-0.2, 0.2):
            for ly in (-0.35, 0.2):
                m.box(x + dx + lx, y + ly, z, z + 1.2, 0.08)
        m.box(x + dx, y - 0.6, z + 1.2, z + 1.32, 0.16, 2.0)      # the arm, out over the sea
        m.box(x + dx, y + 0.1, z + 1.32, z + 1.6, 0.28)
    hull = SEA_Z + 0.02
    m.box(x, y - 1.6, hull, hull + 0.4, 3.0, 0.62)                # the barge
    for i in range(4):
        m.box(x - 1.1 + i * 0.5, y - 1.6, hull + 0.4, hull + 0.62, 0.42, 0.4)
    m.box(x + 1.15, y - 1.6, hull + 0.4, hull + 0.95, 0.4, 0.42)


def city_centre(m, x, y, z, rng):
    """Slim bright towers round an open crossing, with the big screens facing in."""
    for i, (dx, dy, h) in enumerate(((-1.0, 0.75, 1.9), (-0.5, 0.95, 1.5), (0.05, 0.85, 2.3), (0.6, 0.95, 1.7), (1.05, 0.7, 2.0),
                                     (-1.1, 0.05, 1.3), (1.15, 0.0, 1.45), (-1.0, -0.65, 0.8), (1.0, -0.65, 0.9))):
        m.box(x + dx, y + dy, z, z + h, 0.38, 0.36)
        m.box(x + dx, y + dy, z + h, z + h + 0.14, 0.24)
    for dx, dy in ((-0.62, 0.42), (0.1, 0.5), (0.72, 0.38)):       # the screens
        m.box(x + dx, y + dy, z + 0.45, z + 0.95, 0.5, 0.06)
    for i in range(5):                                            # the crossing's stripes
        m.box(x - 0.5 + i * 0.25, y - 0.3, z, z + 0.04, 0.12, 0.7)


def foundry(m, x, y, z, rng):
    """Furnace halls and four chimneys."""
    m.box(x - 0.3, y - 0.2, z, z + 0.65, 1.5, 0.9)
    m.box(x - 0.3, y - 0.2, z + 0.65, z + 0.95, 1.5, 0.9, 0.6)
    for i in range(4):
        m.tube(x - 0.9 + i * 0.42, y + 0.65, z, z + 1.5 + 0.15 * (i % 2), 0.15, 0.1)
    m.tube(x + 0.95, y + 0.1, z, z + 0.8, 0.36, 0.3, 10)


def ward3(m, x, y, z, rng):
    """An avenue with a round piece missing from it."""
    for i in range(12):
        a = i * math.tau / 12
        m.box(x + math.cos(a) * 1.05, y + math.sin(a) * 0.8, z, z + rng.uniform(0.5, 1.3), 0.32, 0.3, rng.uniform(0.5, 1.0))
    m.tube(x, y, z, z + 0.05, 0.5, 0.5, 12)


def monorail(m, x, y, z, rng):
    """A raised track with one train on it."""
    for i in range(6):
        m.box(x - 1.75 + i * 0.7, y, z, z + 0.75, 0.12, 0.2)
    m.box(x, y, z + 0.75, z + 0.84, 4.0, 0.22)
    m.box(x + 0.3, y, z + 0.86, z + 1.08, 1.3, 0.2)
    for i in range(4):
        m.box(x - 1.2 + i * 0.8, y + 0.75, z, z + rng.uniform(1.0, 1.9), 0.42, 0.4)


def aqueduct(m, x, y, z, rng):
    """Two long channels on arches."""
    for side in (-0.45, 0.5):
        for i in range(5):
            m.box(x - 1.2 + i * 0.6, y + side, z, z + 0.45, 0.14, 0.26)
        m.box(x, y + side, z + 0.45, z + 0.58, 2.8, 0.34)
    m.tube(x + 1.1, y, z, z + 0.85, 0.24)


def temple(m, x, y, z, rng):
    """A pagoda on a hill."""
    m.box(x, y, z, z + 0.45, 2.3, 1.9, 0.75)
    m.box(x, y, z + 0.45, z + 0.75, 1.7, 1.4, 0.8)
    at = z + 0.75
    for w in (0.8, 0.62, 0.46):
        m.box(x, y, at, at + 0.26, w * 0.7)
        m.box(x, y, at + 0.26, at + 0.4, w * 1.35, None, 0.5)
        at += 0.4
    m.box(x, y, at, at + 0.35, 0.06)


def old_vault(m, x, y, z, rng):
    """One heavy round door set in a block."""
    m.box(x, y + 0.3, z, z + 0.9, 1.7, 1.0, 0.85)
    m.box(x, y - 0.5, z, z + 0.3, 1.1, 0.7, 0.9)
    m.tube(x, y + 0.3, z + 0.9, z + 1.0, 0.42, 0.36, 12)


def archon_spire(m, x, y, z, rng):
    """You can see it from everywhere."""
    for i in range(6):
        a = i * math.tau / 6 + 0.3
        m.box(x + math.cos(a) * 0.95, y + math.sin(a) * 0.75, z, z + rng.uniform(1.0, 1.7), 0.34, None, 0.6)
    m.box(x, y, z, z + 1.6, 1.0, None, 0.8)
    m.box(x, y, z + 1.6, z + 3.2, 0.7, None, 0.7)
    m.box(x, y, z + 3.2, z + 4.7, 0.42, None, 0.0)


def ground(m):
    base = -1.6
    for x0, x1, y0, y1, layer in TERRACE:
        z = LAYER_Z[layer]
        m.quad((x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z))
        m.quad((x0, y0, base), (x1, y0, base), (x1, y0, z), (x0, y0, z))
        m.quad((x1, y0, base), (x1, y1, base), (x1, y1, z), (x1, y0, z))
        m.quad((x0, y1, base), (x0, y0, base), (x0, y0, z), (x0, y1, z))


def sea(m):
    """The water along the south edge, with short dashes for waves."""
    y1 = TERRACE[0][2]
    m.quad((LEFT, SEA_FRONT, SEA_Z), (RIGHT, SEA_FRONT, SEA_Z), (RIGHT, y1, SEA_Z), (LEFT, y1, SEA_Z))
    rng = random.Random(19)
    for i in range(70):
        x, y, w = rng.uniform(LEFT + 0.3, RIGHT - 0.9), rng.uniform(SEA_FRONT + 0.2, y1 - 0.2), rng.uniform(0.25, 0.6)
        m.quad((x, y, SEA_Z + 0.01), (x + w, y, SEA_Z + 0.01), (x + w, y + 0.05, SEA_Z + 0.01), (x, y + 0.05, SEA_Z + 0.01))


def filler(m, wards, rng):
    """Ordinary streets in between, kept low and off the wards."""
    for x0, x1, y0, y1, layer in TERRACE:
        z, tall = LAYER_Z[layer], (0.3, 0.5, 0.8)[layer]
        y = y0 + 0.4
        while y < y1 - 0.25:
            x = x0 + 0.4
            while x < x1 - 0.3:
                if rng.random() < 0.72 and all(math.hypot((x - w[1]) / 1.75, (y - w[2]) / 1.45) > 1 for w in wards):
                    m.box(x, y, z, z + rng.uniform(0.12, tall), rng.uniform(0.25, 0.42), rng.uniform(0.25, 0.42))
                x += 0.52
            y += 0.52


def read_wards():
    out = []
    for path in sorted(glob.glob(os.path.join(ROOT, "data", "wards", "*.tres"))):
        s = open(path, encoding="utf-8").read()
        at = re.search(r"^at = Vector2\(([-\d.]+), ([-\d.]+)\)", s, re.M)
        layer = re.search(r"^layer = (\d)", s, re.M)
        out.append((re.search(r'^id = &"(\w+)"', s, re.M)[1], float(at[1]), float(at[2]), int(layer[1]) if layer else 1))
    return out


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    wards = read_wards()
    tris = 0
    for i, (name, x, y, layer) in enumerate(wards):
        m = Mesh(name)
        build = globals().get(name)
        if build:
            build(m, x, y, LAYER_Z[layer], random.Random(i + 7))
        else:  # a new ward without its own shape yet
            m.box(x, y, LAYER_Z[layer], LAYER_Z[layer] + 1.0, 1.2)
        tris += m.link()
    for name, fill in (("ground", ground), ("sea", sea), ("filler", lambda m: filler(m, wards, random.Random(3)))):
        m = Mesh(name)
        fill(m)
        tris += m.link()
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_materials="NONE", export_normals=True)
    print(f"city map: {len(wards)} wards, {tris} triangles -> {os.path.relpath(OUT, ROOT)}")


if __name__ == "__main__":
    main()
