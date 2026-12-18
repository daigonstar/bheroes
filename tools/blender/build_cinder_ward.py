"""Build the Cinder Ward blockout set and its kit pieces in Blender.

Low-poly, PS1-style geometry with vertex colours. Building walls also carry
box-projected UVs and a texture slot (materials named tex_<name>), filled in
Godot from assets/textures/cinder_ward/<name>.png (sliced from Robb's tile set
by tools/slice_cinder_tiles.py).

Run with Blender 4.2+ (or the `bpy` Python module):
    blender --background --python tools/blender/build_cinder_ward.py
    python tools/blender/build_cinder_ward.py          # with `pip install bpy`

Reads  levels/cinder_ward/layout.json  (the same file Godot builds colliders from)
Writes assets/3d/cinder_ward/cinder_ward_set.glb    the whole ward, ready for Godot
       assets/3d/cinder_ward/kit/*.glb               each piece on its own, for reuse
       art_source/blender/cinder_ward_set.blend      the set, to open and edit in Blender

Conventions (match scripts/world/ps1_set.gd):
  * 40 game pixels = 1 metre. Game x -> Blender X, game y (down) -> Blender -Z.
  * The gameplay plane is Blender Y = 0; +Y goes away from the camera.
  * Material "lit" = vertex-lit surface, material "neon" = unlit, glowing colour,
    materials "tex_<name>" = lit surface multiplied by a tiling texture.
  * UVs are in texture pixels (one art pixel = 0.05 m, the 2D tiles' density);
    the shader divides by the texture size, so any texture tiles at that density.
  * Empties named  lamp_RRGGBB_<range m>_<energy>  become OmniLight3D in Godot.
"""
import json
import math
import os
import random
import sys

import bpy  # noqa: I001  (bpy must load before bmesh)
import bmesh

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LAYOUT = os.path.join(ROOT, "levels", "cinder_ward", "layout.json")
OUT_DIR = os.path.join(ROOT, "assets", "3d", "cinder_ward")
KIT_DIR = os.path.join(OUT_DIR, "kit")
BLEND_DIR = os.path.join(ROOT, "art_source", "blender")
# Where the Beacon relay stands (game pixels); main() reads it from the layout.
RELAY = {"x": 6150, "y": -235}

PPM = 40.0
FY = 2.5  # facade line: building fronts sit this far behind the gameplay plane
CHUNK = 16.0  # metres per mesh chunk, so each mesh only meets nearby lights
TEXEL_M = 0.05  # metres per texture pixel (2 game pixels, like the 2D tiles)
TEXTURES = ("brick", "concrete", "metal", "corrugated", "asphalt", "paving", "kerb", "tunnel_tiles", "slab", "plate")
PIECES_JSON = os.path.join(ROOT, "assets", "tiles", "cinder_ward", "pieces.json")
WHITE = (1.0, 1.0, 1.0)


def X(px):
    return px / PPM


def Z(py):
    return -py / PPM


def hexcol(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


# Palette: rain-neon Cinder Ward, kept small on purpose (PS1-era limits).
C = {
    "asphalt": hexcol("2a2833"), "asphalt_wet": hexcol("34323f"), "line": hexcol("c9a640"),
    "curb": hexcol("5b5866"), "sidewalk": hexcol("4a4756"), "earth": hexcol("1b1820"),
    "brick": hexcol("5c3a36"), "brick_dk": hexcol("47302e"), "plaster": hexcol("5b5462"),
    "plaster_pu": hexcol("4b4160"), "teal_grey": hexcol("3d4f57"), "concrete": hexcol("6a6670"),
    "concrete_dk": hexcol("44414c"), "steel": hexcol("5d6573"), "steel_dk": hexcol("3a404c"),
    "rust": hexcol("6b4532"), "shutter": hexcol("6e6c78"), "glass_dk": hexcol("1d2130"),
    "green_dk": hexcol("2f4a3e"), "navy": hexcol("2c3550"), "hazard_y": hexcol("d4a32b"),
    "hazard_k": hexcol("1e1c22"), "awning_r": hexcol("a33a3a"), "awning_t": hexcol("2f7a7a"),
    "wood": hexcol("6b4a32"), "black": hexcol("121117"), "spire": hexcol("17151f"),
    "far": hexcol("262338"), "far2": hexcol("1f1c2e"),
    # neon (unlit) colours
    "n_warm": hexcol("ffc46b"), "n_orange": hexcol("ff7a2e"), "n_cyan": hexcol("3ff0ff"),
    "n_violet": hexcol("b45cff"), "n_pink": hexcol("ff4fa8"), "n_red": hexcol("ff3b3b"),
    "n_white": hexcol("e8f0ff"), "n_sodium": hexcol("ff9a3c"), "n_green": hexcol("5cff8a"),
    "n_window": hexcol("f2c879"), "n_window_c": hexcol("8fd8ff"),
}


def box_uv(co, n):
    """Box projection in texture pixels: the face's dominant axis picks the plane."""
    ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
    if az >= ax and az >= ay:
        u, v = co.x, co.y
    elif ay >= ax:
        u, v = co.x, -co.z
    else:
        u, v = co.y, -co.z
    return (u / TEXEL_M, v / TEXEL_M)


_PIECES = None


def piece_size(name):
    """Size of a tile-set piece in art pixels (1x), from pieces.json."""
    global _PIECES
    if _PIECES is None:
        with open(PIECES_JSON) as f:
            _PIECES = json.load(f)
    w, h = _PIECES[name]["size"]
    return w / 2.0, h / 2.0


def is_glow(mat):
    return mat == "neon" or mat.startswith("glow_")


def wall_texture(col):
    """Default texture for a building of this colour."""
    if col in (C["brick"], C["brick_dk"]):
        return "tex_brick"
    if col in (C["plaster"], C["plaster_pu"]):
        return "tex_concrete"
    if col == C["teal_grey"]:
        return "tex_metal"
    return "lit"


class Builder:
    """Collects geometry into one bmesh per (chunk, material) and turns them into objects."""

    def __init__(self, name, chunked=True):
        self.name = name
        self.chunked = chunked
        self.meshes = {}
        self.lamps = []
        self.rng = random.Random(7)
        self.ao_ground = None  # when set, darken surfaces near this height (baked contact shade)

    def _ao(self, z):
        if self.ao_ground is None:
            return 1.0
        t = (z - self.ao_ground) / 1.4
        return 0.5 + 0.5 * min(1.0, max(0.0, t)) if t < 1.0 and t > -0.2 else 1.0

    def _bm(self, x_centre, mat):
        key = (int(math.floor(x_centre / CHUNK)) if self.chunked else 0, mat)
        if key not in self.meshes:
            bm = bmesh.new()
            bm.loops.layers.color.new("Col")
            bm.loops.layers.uv.new("UVMap")
            self.meshes[key] = bm
        return self.meshes[key]

    def hull(self, corners, col, mat="lit", grime=0.08, shade=True):
        """Six-sided solid from 8 corners: bottom face 0-3, top face 4-7, counter-clockwise from above."""
        cx = sum(c[0] for c in corners) / 8.0
        bm = self._bm(cx, mat)
        cl = bm.loops.layers.color["Col"]
        uv = bm.loops.layers.uv["UVMap"]
        vs = [bm.verts.new(c) for c in corners]
        faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        for idx in faces:
            try:
                f = bm.faces.new([vs[i] for i in idx])
            except ValueError:
                continue
            f.normal_update()
            n = f.normal
            k = 1.0
            if shade and not is_glow(mat):
                k = 1.0 if n.z > 0.5 else (0.55 if n.z < -0.5 else (0.85 if n.y < -0.5 else 0.72))
            for loop in f.loops:
                g = 1.0 - self.rng.random() * grime if not is_glow(mat) else 1.0
                g *= self._ao(loop.vert.co.z) if not is_glow(mat) else 1.0
                loop[cl] = (col[0] * k * g, col[1] * k * g, col[2] * k * g, 1.0)
                loop[uv].uv = box_uv(loop.vert.co, n)

    def card(self, x0, x1, z0, z1, y, piece, mode="cut", col=WHITE, flip=False):
        """A quad facing the camera (-Y) with a whole texture piece fitted onto it.
        mode: "cut" (lit, alpha cut-out), "glow" (unlit, alpha cut-out) or "tex"."""
        w, h = piece_size(piece)
        mat = f"{mode}_{piece}"
        bm = self._bm((x0 + x1) / 2, mat)
        cl = bm.loops.layers.color["Col"]
        uv = bm.loops.layers.uv["UVMap"]
        vs = [bm.verts.new(c) for c in ((x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1))]
        f = bm.faces.new(vs)
        u0, u1 = (w, 0.0) if flip else (0.0, w)
        for loop, (u, v) in zip(f.loops, ((u0, h), (u1, h), (u1, 0.0), (u0, 0.0))):
            ao = self._ao(loop.vert.co.z) if mode != "glow" else 1.0
            loop[cl] = (col[0] * ao, col[1] * ao, col[2] * ao, 1.0)
            loop[uv].uv = (u, v)

    def box(self, x0, x1, y0, y1, z0, z1, col, mat="lit", grime=0.08):
        x0, x1 = min(x0, x1), max(x0, x1)
        y0, y1 = min(y0, y1), max(y0, y1)
        z0, z1 = min(z0, z1), max(z0, z1)
        self.hull([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
                   (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], col, mat, grime)

    def taper(self, cx, cy, z0, z1, w0, d0, w1, d1, col, mat="lit"):
        self.hull([(cx - w0, cy - d0, z0), (cx + w0, cy - d0, z0), (cx + w0, cy + d0, z0), (cx - w0, cy + d0, z0),
                   (cx - w1, cy - d1, z1), (cx + w1, cy - d1, z1), (cx + w1, cy + d1, z1), (cx - w1, cy + d1, z1)], col, mat)

    def cyl(self, c, r, length, axis, col, segs=8, mat="lit"):
        """Prism along an axis ('x', 'y' or 'z'), built as segs thin hulls around the centre."""
        bm = self._bm(c[0], mat)
        cl = bm.loops.layers.color["Col"]
        ring0, ring1 = [], []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            u, v = math.cos(a) * r, math.sin(a) * r
            if axis == "x":
                p0 = (c[0] - length / 2, c[1] + u, c[2] + v); p1 = (c[0] + length / 2, c[1] + u, c[2] + v)
            elif axis == "y":
                p0 = (c[0] + u, c[1] - length / 2, c[2] + v); p1 = (c[0] + u, c[1] + length / 2, c[2] + v)
            else:
                p0 = (c[0] + u, c[1] + v, c[2] - length / 2); p1 = (c[0] + u, c[1] + v, c[2] + length / 2)
            ring0.append(bm.verts.new(p0)); ring1.append(bm.verts.new(p1))
        faces = [bm.faces.new(list(reversed(ring0))), bm.faces.new(ring1)]
        for i in range(segs):
            j = (i + 1) % segs
            faces.append(bm.faces.new([ring0[i], ring0[j], ring1[j], ring1[i]]))
        for f in faces:
            f.normal_update()
            k = 1.0 if is_glow(mat) else (0.75 + 0.25 * max(f.normal.z, -f.normal.y, 0.0))
            for loop in f.loops:
                loop[cl] = (col[0] * k, col[1] * k, col[2] * k, 1.0)
        bmesh.ops.recalc_face_normals(bm, faces=faces)

    def gem(self, c, r, h, col):
        """Octahedron, for Echo Shards and the relay core."""
        bm = self._bm(c[0], "neon")
        cl = bm.loops.layers.color["Col"]
        top = bm.verts.new((c[0], c[1], c[2] + h)); bot = bm.verts.new((c[0], c[1], c[2] - h))
        ring = [bm.verts.new((c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2])) for a in
                (0, math.pi / 2, math.pi, 3 * math.pi / 2)]
        faces = []
        for i in range(4):
            j = (i + 1) % 4
            faces.append(bm.faces.new([ring[i], ring[j], top]))
            faces.append(bm.faces.new([ring[j], ring[i], bot]))
        for f in faces:
            for loop in f.loops:
                loop[cl] = (*col, 1.0)
        bmesh.ops.recalc_face_normals(bm, faces=faces)

    def lamp(self, x, y, z, col_hex, rng=6.0, energy=1.0):
        self.lamps.append((x, y, z, col_hex, rng, energy))

    def to_objects(self, mats, parent=None):
        objs = []
        for (chunk, mat), bm in sorted(self.meshes.items()):
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
            me = bpy.data.meshes.new(f"{self.name}_{chunk:02d}_{mat}")
            bm.to_mesh(me)
            bm.free()
            if mat not in mats:
                mats[mat] = make_material(mat, is_glow(mat))
            me.materials.append(mats[mat])
            if me.color_attributes:
                me.color_attributes.active_color = me.color_attributes[0]
                me.color_attributes.render_color_index = 0
            ob = bpy.data.objects.new(me.name, me)
            bpy.context.scene.collection.objects.link(ob)
            ob.parent = parent
            objs.append(ob)
        for i, (x, y, z, h, r, e) in enumerate(self.lamps):
            em = bpy.data.objects.new(f"lamp_{h}_{r:g}_{e:g}_{i}", None)
            em.location = (x, y, z)
            em.empty_display_size = 0.3
            bpy.context.scene.collection.objects.link(em)
            em.parent = parent
            objs.append(em)
        self.meshes = {}
        self.lamps = []
        return objs


# ---------------------------------------------------------------- pieces
# Each piece draws into a Builder at a position in metres.

def windows(b, x0, x1, z0, z1, y, lit_chance=0.35, cols=("n_window", "n_window_c")):
    w, hgt, gap_x, gap_z = 0.7, 1.0, 1.7, 3.0
    n = max(1, int((x1 - x0 - 0.6) // gap_x))
    start = x0 + ((x1 - x0) - (n - 1) * gap_x) / 2
    z = z0 + 1.0
    while z + hgt < z1 - 0.6:
        for i in range(n):
            cx = start + i * gap_x
            lit = b.rng.random() < lit_chance
            if lit:
                b.box(cx - w / 2, cx + w / 2, y - 0.04, y, z, z + hgt, C[b.rng.choice(cols)], "neon")
            else:
                b.box(cx - w / 2, cx + w / 2, y - 0.04, y, z, z + hgt, C["glass_dk"])
            b.box(cx - w / 2 - 0.08, cx + w / 2 + 0.08, y - 0.18, y, z - 0.12, z - 0.02, C["concrete_dk"])
        z += gap_z


def building(b, x0, x1, height, col, y=FY, depth=8.0, base=0.0, win_from=3.0, ac=True, lit=0.35, tex=None):
    b.box(x0, x1, y, y + depth, base, base + height, col, tex or wall_texture(col))
    b.box(x0 - 0.15, x1 + 0.15, y - 0.25, y + depth, base + height, base + height + 0.35, C["concrete_dk"],
          "tex_concrete")
    windows(b, x0, x1, base + win_from, base + height, y, lit)
    if ac:
        for _ in range(int((x1 - x0) // 5)):
            ax = b.rng.uniform(x0 + 0.8, x1 - 1.2)
            az = base + win_from + 3.0 * b.rng.randint(0, max(0, int((height - win_from) // 3) - 1)) + 0.1
            if az < base + height - 1:
                b.box(ax, ax + 0.9, y - 0.5, y, az, az + 0.6, C["steel"])
    # a downpipe at one edge
    b.box(x1 - 0.35, x1 - 0.2, y - 0.2, y - 0.05, base, base + height, C["steel_dk"])


def shutter_front(b, x0, x1, y=FY):
    b.box(x0, x1, y - 0.1, y, 0.0, 3.0, C["shutter"])
    for i in range(10):
        z = 0.2 + i * 0.27
        b.box(x0 + 0.05, x1 - 0.05, y - 0.16, y - 0.1, z, z + 0.05, C["steel_dk"])
    b.box(x0 - 0.1, x1 + 0.1, y - 0.3, y, 3.0, 3.4, C["concrete_dk"])


def neon_sign(b, x, z, w, h, col, y=FY, glow=True):
    b.box(x - 0.1, x + 0.1, y - 0.6, y, z + h / 2 - 0.1, z + h / 2 + 0.1, C["steel_dk"])
    b.box(x - w / 2, x + w / 2, y - 0.75, y - 0.55, z, z + h, C["black"])
    b.box(x - w / 2 + 0.08, x + w / 2 - 0.08, y - 0.8, y - 0.74, z + 0.08, z + h - 0.08, C[col], "neon")
    if glow:
        b.lamp(x, y - 1.6, z + h / 2, "".join(f"{int(c * 255):02x}" for c in C[col]), 7.0, 1.2)


def street_lamp(b, x, y=1.3):
    b.box(x - 0.08, x + 0.08, y - 0.08, y + 0.08, 0.15, 5.2, C["steel_dk"])
    b.box(x - 0.08, x + 0.08, y - 1.1, y + 0.08, 5.1, 5.25, C["steel_dk"])
    b.box(x - 0.25, x + 0.25, y - 1.3, y - 0.9, 4.9, 5.1, C["n_warm"], "neon")
    b.lamp(x, y - 1.1, 4.6, "ffc46b", 9.0, 1.4)


def chain_fence(b, x0, x1, y=FY, h=3.2):
    x = x0
    while x <= x1 + 0.01:
        b.box(x - 0.06, x + 0.06, y - 0.06, y + 0.06, 0.0, h, C["steel"])
        x += 2.5
    b.box(x0, x1, y - 0.05, y + 0.05, h - 0.1, h, C["steel"])
    # the mesh, as a dark lattice of thin bars
    x = x0
    while x < x1:
        b.box(x, x + 0.03, y - 0.02, y + 0.02, 0.1, h - 0.1, C["steel_dk"], grime=0)
        x += 0.35
    for z in (0.6, 1.2, 1.8, 2.4):
        b.box(x0, x1, y - 0.02, y + 0.02, z, z + 0.03, C["steel_dk"], grime=0)


def transformer_unit(b, x0, x1, z0, z1, y0=-1.0, y1=1.0):
    b.box(x0, x1, y0, y1, z0, z1, C["green_dk"])
    n = int((x1 - x0) / 0.3)
    for i in range(n):
        fx = x0 + 0.15 + i * 0.3
        b.box(fx, fx + 0.08, y0 - 0.15, y0, z0 + 0.2, z1 - 0.25, C["steel_dk"])
    for i in range(int((x1 - x0) / 0.4)):
        sx = x0 + i * 0.4
        b.box(sx, sx + 0.2, y0 - 0.17, y0 - 0.15, z1 - 0.2, z1 - 0.05, C["hazard_y"], grime=0)
    b.box(x0 + 0.2, x0 + 0.45, y0 - 0.2, y0 - 0.1, z1 - 0.5, z1 - 0.3, C["n_cyan"], "neon")
    for i in range(3):
        ix = x0 + (i + 1) * (x1 - x0) / 4
        b.cyl((ix, (y0 + y1) / 2, z1 + 0.35), 0.12, 0.7, "z", C["concrete"], 6)


def crate(b, x0, x1, z0, z1, y0=-0.8, y1=0.8):
    b.box(x0, x1, y0, y1, z0, z1, C["navy"])
    b.box(x0 + 0.1, x1 - 0.1, y0 - 0.04, y0, z0 + (z1 - z0) * 0.45, z0 + (z1 - z0) * 0.55, C["n_cyan"], "neon")
    for sx in (x0, x1 - 0.12):
        b.box(sx, sx + 0.12, y0 - 0.05, y1 + 0.05, z0, z1, C["hazard_y"])


def dumpster(b, x0, x1, z0, z1):
    b.box(x0, x1, -0.7, 0.7, z0 + 0.15, z1 - 0.1, C["green_dk"])
    b.taper((x0 + x1) / 2, 0.0, z1 - 0.1, z1, (x1 - x0) / 2 + 0.05, 0.75, (x1 - x0) / 2, 0.7, C["steel_dk"])
    for wx in (x0 + 0.2, x1 - 0.2):
        b.cyl((wx, -0.6, z0 + 0.1), 0.1, 0.1, "y", C["black"], 6)


def railing(b, x0, x1, z, y=-0.75, h=0.9):
    x = x0
    while x <= x1 + 0.01:
        b.box(x - 0.03, x + 0.03, y - 0.03, y + 0.03, z, z + h, C["steel"])
        x += 1.0
    b.box(x0, x1, y - 0.04, y + 0.04, z + h - 0.06, z + h, C["steel"])
    b.box(x0, x1, y - 0.02, y + 0.02, z + h / 2, z + h / 2 + 0.04, C["steel_dk"])


def grate(b, x0, x1, z_top, thick=0.2, y0=-0.9, y1=0.9, back_to=None, col="steel"):
    b.box(x0, x1, y0, y1, z_top - thick, z_top, C[col])
    for x in (x0, x1):
        b.box(x - 0.05, x + 0.05, y0, y1, z_top - thick - 0.1, z_top, C["steel_dk"])
    railing(b, x0 + 0.1, x1 - 0.1, z_top, y0 + 0.05)
    if back_to is not None:  # brackets back to a wall
        for x in (x0 + 0.3, x1 - 0.3):
            b.box(x - 0.05, x + 0.05, y1, back_to, z_top - thick - 0.05, z_top - thick + 0.05, C["steel_dk"])
            b.hull([(x - 0.04, y0 + 0.5, z_top - thick), (x + 0.04, y0 + 0.5, z_top - thick),
                    (x + 0.04, back_to, z_top - thick - 1.0), (x - 0.04, back_to, z_top - thick - 1.0),
                    (x - 0.04, y0 + 0.5, z_top - thick + 0.08), (x + 0.04, y0 + 0.5, z_top - thick + 0.08),
                    (x + 0.04, back_to, z_top - thick - 0.92), (x - 0.04, back_to, z_top - thick - 0.92)], C["steel_dk"])


def mag_van(b, x0, x1, z0, z1, wrecked=True, turret=True):
    """Archon armoured grav truck (the "mag-van"). No wheels: it floats on four grav pods, with a
    clear gap under the body, a ram plough at the nose and thrusters at the back. The body fills the
    collision box; the turret and projector sit on the roof.
    wrecked=True: pods dark and grounded, thrusters dead. turret=False leaves the roof turret off
    (the boss van adds the separate turret pieces in Godot)."""
    L = x1 - x0
    zb = z0 + 0.72                    # underside of the body: the hover gap
    hull_c, plate_c = (0.42, 0.4, 0.46), (0.5, 0.48, 0.54)
    live = not wrecked
    # --- grav pods: four nacelles under the body, glowing emitters underneath
    for px in (x0 + 0.75, x0 + 3.75):
        for (ya, yb) in ((-1.05, -0.45), (0.45, 1.05)):
            pz0 = z0 if wrecked else z0 + 0.32
            b.taper(px, (ya + yb) / 2, pz0, zb + 0.05, 0.42, (yb - ya) / 2, 0.5, (yb - ya) / 2 + 0.02, C["steel"], "tex_plate")
            b.box(px - 0.5, px + 0.5, ya - 0.02, yb + 0.02, zb - 0.06, zb + 0.08, C["black"])  # pod collar
            glow, gmat = (C["n_cyan"], "neon") if live else (C["black"], "lit")
            b.cyl((px, (ya + yb) / 2, pz0 - 0.01), 0.3, 0.04, "z", glow, 8, gmat)  # emitter disc
            b.box(px - 0.36, px + 0.36, ya - 0.04, ya - 0.02, pz0 + 0.03, pz0 + 0.1, glow, gmat)  # emitter ring
            for vx in (px - 0.2, px, px + 0.2):  # coil fins
                b.box(vx - 0.03, vx + 0.03, ya - 0.05, ya - 0.02, pz0 + 0.14, zb - 0.08, C["steel_dk"])
        if live:
            b.lamp(px, -0.75, z0 + 0.05, "3ff0ff", 3.5, 1.4)
    # --- undercarriage and armoured side skirts over the pods
    b.box(x0 + 0.4, x1 - 0.2, -0.85, 0.85, zb - 0.08, zb, C["black"])
    b.box(x0 + 0.25, x1 - 0.05, -1.07, -1.0, zb - 0.02, zb + 0.26, C["steel_dk"], "tex_plate")
    b.box(x0 + 0.25, x1 - 0.05, 1.0, 1.07, zb - 0.02, zb + 0.26, C["steel_dk"], "tex_plate")
    # --- cargo hull, roof edges chamfered
    cx0 = x0 + 1.6
    b.hull([(cx0, -1.0, zb), (x1, -1.0, zb), (x1, 1.0, zb), (cx0, 1.0, zb),
            (cx0, -0.88, z1), (x1 - 0.06, -0.88, z1), (x1 - 0.06, 0.88, z1), (cx0, 0.88, z1)], hull_c, "tex_metal")
    for i in range(3):  # armour ribs
        bx = cx0 + 0.35 + i * (x1 - cx0 - 0.7) / 2
        b.hull([(bx, -1.06, zb + 0.35), (bx + 0.14, -1.06, zb + 0.35), (bx + 0.14, 1.06, zb + 0.35), (bx, 1.06, zb + 0.35),
                (bx, -0.92, z1 + 0.03), (bx + 0.14, -0.92, z1 + 0.03), (bx + 0.14, 0.92, z1 + 0.03), (bx, 0.92, z1 + 0.03)],
               C["steel_dk"], "tex_plate")
    b.box(cx0 + 0.1, x1 - 0.25, -1.03, -1.0, zb + 0.5, zb + 0.58, C["n_violet"], "neon")  # Archon trim
    for vx in (x1 - 1.1, x1 - 0.8):  # cooling vents
        b.box(vx, vx + 0.18, -1.03, -1.0, z1 - 0.45, z1 - 0.2, C["black"])
    # --- cab: a wedge prow under a raked windscreen
    b.hull([(x0 + 0.05, -0.95, zb), (cx0, -1.0, zb), (cx0, 1.0, zb), (x0 + 0.05, 0.95, zb),
            (x0 - 0.05, -0.95, zb + 0.5), (cx0, -1.0, zb + 0.5), (cx0, 1.0, zb + 0.5), (x0 - 0.05, 0.95, zb + 0.5)],
           plate_c, "tex_plate")
    b.hull([(x0 + 0.05, -0.95, zb + 0.5), (cx0, -1.0, zb + 0.5), (cx0, 1.0, zb + 0.5), (x0 + 0.05, 0.95, zb + 0.5),
            (x0 + 0.75, -0.85, z1), (cx0, -0.88, z1), (cx0, 0.88, z1), (x0 + 0.75, 0.85, z1)], plate_c, "tex_plate")
    b.hull([(x0 + 0.12, -0.97, zb + 0.6), (x0 + 1.3, -0.99, zb + 0.6), (x0 + 1.3, -0.97, zb + 0.6), (x0 + 0.12, -0.95, zb + 0.6),
            (x0 + 0.72, -0.9, z1 - 0.12), (x0 + 1.3, -0.92, z1 - 0.12), (x0 + 1.3, -0.9, z1 - 0.12), (x0 + 0.72, -0.88, z1 - 0.12)],
           C["glass_dk"], "lit", grime=0)  # side window, raked to match
    b.box(x0 + 0.3, x0 + 1.3, -1.02, -0.99, zb + 0.55, zb + 0.6, C["n_cyan"] if live else C["steel_dk"], "neon" if live else "lit")
    # ram plough with hazard stripes, headlights above it
    b.hull([(x0 + 0.05, -1.0, zb - 0.12), (x0 + 0.3, -1.0, zb - 0.12), (x0 + 0.3, 1.0, zb - 0.12), (x0 + 0.05, 1.0, zb - 0.12),
            (x0 - 0.2, -1.0, zb + 0.32), (x0 + 0.1, -1.0, zb + 0.32), (x0 + 0.1, 1.0, zb + 0.32), (x0 - 0.2, 1.0, zb + 0.32)],
           C["hazard_k"], "lit")
    for i in range(4):
        sz = zb - 0.08 + i * 0.11
        b.box(x0 - 0.18 + i * 0.06, x0 + 0.05 + i * 0.06, -1.03, -1.0, sz, sz + 0.05, C["hazard_y"], grime=0)
    b.box(x0 - 0.06, x0 + 0.06, -0.85, -0.45, zb + 0.38, zb + 0.5, C["n_white"], "neon")
    if live:
        b.box(x0 - 0.06, x0 + 0.06, 0.45, 0.85, zb + 0.38, zb + 0.5, C["n_white"], "neon")
    b.lamp(x0 - 1.0, -0.5, zb + 0.45, "e8f0ff", 10.0, 1.6)
    # --- rear: twin thrusters and tail fins
    for ty in (-0.55, 0.55):
        b.cyl((x1 + 0.12, ty, zb + 0.4), 0.24, 0.3, "x", C["steel_dk"], 8)
        b.cyl((x1 + 0.28, ty, zb + 0.4), 0.2, 0.05, "x", C["n_cyan"] if live else C["black"], 8,
              "neon" if live else "lit")  # exhaust ring: a bright edge from the side
    if live:
        b.lamp(x1 + 0.6, -0.55, zb + 0.4, "3ff0ff", 2.5, 0.8)
    for fy in (-0.92, 0.86):
        b.hull([(x1 - 1.0, fy, z1), (x1 - 0.05, fy, z1), (x1 - 0.05, fy + 0.06, z1), (x1 - 1.0, fy + 0.06, z1),
                (x1 - 0.45, fy, z1 + 0.38), (x1 + 0.05, fy, z1 + 0.42), (x1 + 0.05, fy + 0.06, z1 + 0.42),
                (x1 - 0.45, fy + 0.06, z1 + 0.38)], C["steel_dk"], "tex_plate")
    # --- roof: light bar, antenna, turret ring, Aegis projector
    b.box(x0 + 0.95, x0 + 1.35, -0.55, 0.55, z1, z1 + 0.1, C["black"])
    b.box(x0 + 1.0, x0 + 1.3, -0.57, -0.1, z1 + 0.02, z1 + 0.09, C["n_violet"] if live else C["steel_dk"], "neon" if live else "lit")
    b.box(x1 - 0.6, x1 - 0.55, 0.3, 0.35, z1, z1 + 0.9, C["steel"])
    if turret:
        b.box(x0 + L * 0.55, x0 + L * 0.55 + 0.9, 0.2, 0.9, z1, z1 + 0.45, C["steel"])  # roof turret, set back
        b.box(x0 + L * 0.55 + 0.9, x0 + L * 0.55 + 1.9, 0.5, 0.6, z1 + 0.2, z1 + 0.3, C["black"])
    else:
        b.box(x0 + L * 0.55 + 0.1, x0 + L * 0.55 + 0.8, 0.25, 0.85, z1, z1 + 0.06, C["steel_dk"])  # turret ring
    b.cyl((x0 + L * 0.3, 0.5, z1 + 0.25), 0.3, 0.5, "z", C["steel_dk"], 6)  # Aegis projector
    b.cyl((x0 + L * 0.3, 0.5, z1 + 0.06), 0.42, 0.12, "z", C["black"], 6)
    b.gem((x0 + L * 0.3, 0.5, z1 + 0.7), 0.18, 0.25, C["n_violet"])


def mag_van_turret(b):
    """Boss van roof turret housing. Pivot at the origin (bottom centre); the barrel mounts at
    (-0.45, 0, 0.25) and points along -x, the van's front."""
    b.box(-0.45, 0.45, -0.35, 0.35, 0.0, 0.45, C["steel"])
    b.box(-0.5, -0.45, -0.2, 0.2, 0.12, 0.38, C["steel_dk"])  # mantlet
    b.box(-0.1, 0.3, -0.36, -0.34, 0.15, 0.3, C["n_red"], "neon")  # sensor strip
    b.box(0.2, 0.45, -0.3, 0.3, 0.45, 0.55, C["steel_dk"])  # ammo hump


def mag_van_barrel(b):
    """Boss van turret barrel, from the origin out along -x."""
    b.box(-1.0, 0.0, -0.06, 0.06, -0.06, 0.06, C["black"])
    b.box(-1.08, -0.98, -0.09, 0.09, -0.09, 0.09, C["steel_dk"])  # muzzle brake


def relay_mast(b, x, z, y=1.4):
    b.box(x - 0.6, x + 0.6, y - 0.6, y + 0.6, z, z + 0.5, C["steel_dk"])
    b.taper(x, y, z + 0.5, z + 5.0, 0.22, 0.22, 0.08, 0.08, C["steel"])
    for hz in (1.6, 2.8, 4.0):
        b.box(x - 0.5, x + 0.5, y - 0.04, y + 0.04, z + hz, z + hz + 0.06, C["steel_dk"])
    b.cyl((x + 0.35, y - 0.1, z + 3.4), 0.55, 0.12, "y", C["concrete"], 8)  # dish
    b.gem((x, y, z + 5.35), 0.22, 0.32, C["n_violet"])
    b.box(x - 0.3, x + 0.3, y - 0.65, y - 0.6, z + 0.15, z + 0.35, C["n_orange"], "neon")
    b.lamp(x, y - 1.0, z + 4.8, "b45cff", 9.0, 1.6)


def archon_spire(b, x, y, base=-20.0, height=260.0, w0=14.0):
    b.taper(x, y, base, base + height * 0.55, w0, w0, w0 / 2, w0 / 2, C["spire"], "lit")
    b.taper(x, y, base + height * 0.55, base + height, w0 / 2, w0 / 2, 0.8, 0.8, C["spire"], "lit")
    for i in range(14):  # violet seams climbing the needle
        z = base + 12 + i * height * 0.065
        w = w0 - (w0 - 1.0) * min(1.0, (z - base) / height) + 0.2
        b.box(x - w, x + w, y - w - 0.3, y - w, z, z + 0.6, C["n_violet"], "neon")
    b.box(x - 0.4, x + 0.4, y - 1.2, y - 0.4, base + height, base + height + 14, C["n_violet"], "neon")


def skyline(b, x0, x1, y0, y1, hmin, hmax, col, seed, gap=None):
    r = random.Random(seed)
    x = x0
    while x < x1:
        w = r.uniform(8, 20)
        if gap and x + w > gap[0] and x < gap[1]:  # keep the Spire in view
            x = gap[1]
            continue
        h = r.uniform(hmin, hmax)
        y = r.uniform(y0, y1)
        b.box(x, x + w, y, y + 10, -10, h, col, grime=0.03)
        for _ in range(int(w * h / 18)):
            wx = r.uniform(x + 0.8, x + w - 1.2)
            wz = r.uniform(0, h - 2)
            if r.random() < 0.5:
                b.box(wx, wx + 0.8, y - 0.05, y, wz, wz + 1.0, C[r.choice(("n_window", "n_window_c", "n_violet"))], "neon")
        if r.random() < 0.3:
            b.box(x + w / 2 - 0.2, x + w / 2 + 0.2, y + 4, y + 4.4, h, h + 6, C["steel_dk"])
            b.box(x + w / 2 - 0.3, x + w / 2 + 0.3, y + 3.9, y + 4.5, h + 6, h + 6.5, C["n_red"], "neon")
        x += w + r.uniform(1, 6)


def overpass(b, x0, x1, z, y=10.0, depth=8.0):
    b.box(x0, x1, y, y + depth, z - 1.4, z, C["concrete"], "tex_concrete")
    b.box(x0, x1, y - 0.2, y + 0.2, z, z + 1.0, C["concrete_dk"], "tex_concrete")  # parapet
    b.box(x0, x1, y - 0.25, y - 0.2, z + 0.5, z + 0.6, C["n_orange"], "neon")
    x = x0 + 4
    while x < x1 - 2:
        b.box(x - 0.8, x + 0.8, y + depth / 2 - 0.8, y + depth / 2 + 0.8, -4.0, z - 1.4, C["concrete_dk"])
        x += 14


def pylon(b, x, y, h=16.0):
    for dx in (-1.2, 1.2):
        b.hull([(x + dx - 0.12, y - 0.12, 0), (x + dx + 0.12, y - 0.12, 0), (x + dx + 0.12, y + 0.12, 0),
                (x + dx - 0.12, y + 0.12, 0), (x + dx * 0.3 - 0.08, y - 0.08, h), (x + dx * 0.3 + 0.08, y - 0.08, h),
                (x + dx * 0.3 + 0.08, y + 0.08, h), (x + dx * 0.3 - 0.08, y + 0.08, h)], C["steel_dk"])
    for hz, w in ((h * 0.55, 3.2), (h * 0.8, 2.4)):
        b.box(x - w, x + w, y - 0.08, y + 0.08, hz, hz + 0.18, C["steel_dk"])
    for i in range(5):
        hz = h * (0.1 + i * 0.15)
        b.box(x - 1.1 + i * 0.12, x + 1.1 - i * 0.12, y - 0.05, y + 0.05, hz, hz + 0.08, C["steel_dk"])


def observer_drone(b, x, y, z):
    b.box(x - 0.25, x + 0.25, y - 0.2, y + 0.2, z - 0.12, z + 0.12, C["steel_dk"])
    for dx in (-0.4, 0.4):
        b.box(x + dx - 0.15, x + dx + 0.15, y - 0.15, y + 0.15, z + 0.12, z + 0.16, C["steel"])
    b.box(x - 0.06, x + 0.06, y - 0.24, y - 0.2, z - 0.05, z + 0.05, C["n_red"], "neon")


def vault_door(b, x, z, y):
    b.cyl((x, y - 0.2, z), 2.2, 0.4, "y", C["steel_dk"], 12)
    b.cyl((x, y - 0.45, z), 1.6, 0.2, "y", C["steel"], 12)
    for a in range(6):
        ang = a * math.pi / 3
        b.box(x + math.cos(ang) * 1.9 - 0.15, x + math.cos(ang) * 1.9 + 0.15, y - 0.5, y - 0.3,
              z + math.sin(ang) * 1.9 - 0.15, z + math.sin(ang) * 1.9 + 0.15, C["concrete"])
    b.box(x - 0.08, x + 0.08, y - 0.6, y - 0.55, z - 1.4, z + 1.4, C["n_violet"], "neon")  # sealed Loom conduit
    b.box(x - 1.4, x + 1.4, y - 0.6, y - 0.55, z - 0.08, z + 0.08, C["n_violet"], "neon")


def echo_shard(b, x, y, z):
    b.gem((x, y, z), 0.25, 0.4, C["n_cyan"])


def water_tank(b, x, z, y=3.0):
    for dx in (-0.9, 0.9):
        for dy in (-0.9, 0.9):
            b.box(x + dx - 0.07, x + dx + 0.07, y + dy - 0.07, y + dy + 0.07, z, z + 2.0, C["steel_dk"])
    b.cyl((x, y, z + 3.2), 1.4, 2.4, "z", C["wood"], 8)
    b.taper(x, y, z + 4.4, z + 5.1, 1.4, 1.4, 0.1, 0.1, C["rust"])


# ---------------------------------------------------------------- solids from layout

def street_section(b, x0, x1, z0, z1, y=-1.5):
    """The cut-away face under a floor: slab, service pipes, old brick."""
    b.box(x0, x1, y - 0.05, y, z1 - 0.6, z1, C["concrete"])
    b.box(x0, x1, y - 0.05, y, z0, z1 - 0.6, C["brick_dk"])
    for pz, col in ((z1 - 1.1, "steel"), (z1 - 1.5, "rust"), (z1 - 2.6, "concrete_dk")):
        if pz > z0 + 0.3:
            b.box(x0, x1, y - 0.3, y - 0.05, pz - 0.15, pz + 0.15, C[col])
    x = x0 + 3.0
    while x < x1 - 1.0:
        b.box(x, x + 0.35, y - 0.34, y - 0.05, z1 - 2.0, z1 - 0.6, C["steel_dk"])  # pipe clamps
        x += 6.0


# Inside an art zone these blocks are replaced by detailed set dressing (dress_street).
DETAILED_KINDS = {"street", "awning", "ac", "balcony", "skybridge", "dumpster", "wall", "transformer", "crate",
                  "catwalk", "step", "tunnel_floor", "ceiling", "van", "rooftop"}


def build_solid(b, s, art_zones=()):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    if s["kind"] in DETAILED_KINDS:
        for z0, z1 in art_zones:
            if x0 >= z0 and x1 <= z1:
                return
            if x0 < z1 < x1:
                x0 = z1
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    if k == "street":
        b.box(x0, x1, -1.5, 1.0, z0, z1, C["asphalt"])
        x = x0 + 1
        while x < x1 - 2:  # lane dashes
            b.box(x, x + 1.8, -0.3, -0.1, z1, z1 + 0.01, C["line"], grime=0.02)
            x += 4.5
        for i in range(int((x1 - x0) / 3)):  # puddles catch neon
            px = x0 + b.rng.uniform(0, x1 - x0 - 2)
            col = C[b.rng.choice(("asphalt_wet", "asphalt_wet", "n_violet", "n_cyan", "n_warm"))]
            mat = "lit" if col == C["asphalt_wet"] else "neon"
            if mat == "neon":
                col = tuple(c * 0.35 for c in col)
            b.box(px, px + b.rng.uniform(0.8, 2.2), b.rng.uniform(-1.3, 0.3), 0.9, z1, z1 + 0.005, col, mat, grime=0)
        b.box(x0, x1, 1.0, 1.15, z1, z1 + 0.18, C["curb"])
        b.box(x0, x1, 1.15, FY, z1, z1 + 0.18, C["sidewalk"])
        street_section(b, x0, x1, z0, z1)
    elif k == "wall":
        b.box(x0, x1, -1.5, 6.0, z0, z1, C["concrete_dk"])
        windows(b, x0, x1, z0, z1, -1.5, 0.2)
    elif k == "awning":
        n = 8
        for i in range(n):
            sx = x0 + i * (x1 - x0) / n
            col = C["awning_r"] if i % 2 == 0 else C["awning_t"]
            b.hull([(sx, -0.6, z1 - 0.15), (sx + (x1 - x0) / n, -0.6, z1 - 0.15), (sx + (x1 - x0) / n, FY, z1 + 0.6),
                    (sx, FY, z1 + 0.6), (sx, -0.6, z1), (sx + (x1 - x0) / n, -0.6, z1),
                    (sx + (x1 - x0) / n, FY, z1 + 0.75), (sx, FY, z1 + 0.75)], col)
        b.box(x0, x1, -0.7, -0.6, z1 - 0.45, z1, C["awning_r"])  # valance
    elif k == "ac":
        b.box(x0, x1, -0.5, 0.5, z0, z1, C["steel"])
        b.cyl(((x0 + x1) / 2, -0.52, (z0 + z1) / 2), (z1 - z0) * 0.35, 0.04, "y", C["steel_dk"], 8)
        b.box(x0 + 0.2, x0 + 0.3, 0.5, FY, z0 + 0.1, z0 + 0.2, C["steel_dk"])
        b.box(x1 - 0.3, x1 - 0.2, 0.5, FY, z0 + 0.1, z0 + 0.2, C["steel_dk"])
    elif k == "balcony":
        grate(b, x0, x1, z1, 0.12, -0.9, 0.9, back_to=FY, col="rust")
    elif k == "skybridge":
        grate(b, x0, x1, z1, 0.3, -1.0, 1.0, col="concrete_dk")
        for x in (x0 + 0.6, x1 - 0.6):
            b.box(x - 0.25, x + 0.25, 0.6, 1.1, 0.18, z1 - 0.3, C["steel_dk"])
        x = x0 + 3
        while x < x1 - 2:  # bridge signage
            b.box(x, x + 2.4, -1.06, -1.0, z1 - 0.28, z1 - 0.06, C["n_pink"] if int(x) % 2 else C["n_cyan"], "neon")
            x += 6
    elif k == "dumpster":
        dumpster(b, x0, x1, z0, z1)
    elif k == "transformer":
        transformer_unit(b, x0, x1, z0, z1)
    elif k == "crate":
        crate(b, x0, x1, z0, z1)
    elif k == "catwalk":
        grate(b, x0, x1, z1, 0.15, -0.9, 0.9, back_to=4.0)
    elif k == "step":
        b.box(x0, x1, -1.5, 4.0, z0, z1, C["concrete"])
        for i in range(int((x1 - x0) / 0.5)):
            sx = x0 + i * 0.5
            b.box(sx, sx + 0.25, -1.55, -1.5, z1 - 0.15, z1, C["hazard_y"] if i % 2 == 0 else C["hazard_k"], grime=0)
    elif k == "tunnel_floor":
        b.box(x0, x1, -1.5, 4.0, z0, z1, C["concrete_dk"])
        street_section(b, x0, x1, z0, z1)
        x = x0 + 0.2
        while x < x1:  # rail ties, then the rails
            b.box(x, x + 0.25, 1.3, 2.7, z1, z1 + 0.1, C["wood"])
            x += 0.7
        for ry in (1.6, 2.4):
            b.box(x0, x1, ry - 0.05, ry + 0.05, z1 + 0.1, z1 + 0.2, C["steel"])
    elif k == "ceiling":
        b.box(x0, x1, -1.5, 4.0, z0, z1, C["concrete_dk"])
        x = x0 + 2
        while x < x1 - 1:
            b.box(x, x + 1.6, -0.2, 0.2, z0 - 0.08, z0, C["n_sodium"], "neon")
            b.lamp(x + 0.8, 0.0, z0 - 0.6, "ff9a3c", 8.0, 1.2)
            x += 9
        # portal frame where the tunnel starts
        b.box(x0 - 0.8, x0, -1.6, 4.0, z0 - 0.6, z1, C["concrete"])
        for i in range(8):
            sz = z0 - 0.6 + i * 0.3
            b.box(x0 - 0.85, x0 - 0.8, -1.6, -1.55, sz, sz + 0.15, C["hazard_y"], grime=0)
    elif k == "van":
        if not s.get("live"):  # a live van is the boss; Godot places the kit model
            mag_van(b, x0, x1, z0, z1)
    elif k == "rooftop":
        b.box(x0, x1, -1.5, 7.0, z0, z1, C["plaster_pu"])
        windows(b, x0 + 0.5, x1, z0, z1 - 0.5, -1.5, 0.3)
        b.box(x0, x1, -1.5, -1.2, z1, z1 + 0.4, C["concrete_dk"])  # low parapet at the front
        b.box(x0, x1, 6.7, 7.0, z1, z1 + 1.0, C["concrete_dk"])
    else:
        b.box(x0, x1, -1.0, 1.0, z0, z1, C["concrete"])


# ---------------------------------------------------------------- set dressing per zone

SF = 0.6  # Noodle Street shopfront line: the street-level walls sit just behind the play plane


def dress_street(b):
    """Noodle Street, x 0 to 37.5 m, in textured 32-bit-style 3D built from
    Robb's tile set: kerb, pavement, shopfronts, noodle shop, awning, wall AC,
    fire escapes, skybridge, lamps, signs and props. Only the foreground
    (cables, things passing in front of the hero) stays 2D in Godot."""
    b.ao_ground = 0.0
    street3d(b, -4.0, 37.6)
    # the building corner the hero starts against
    b.box(-3.0, 0.0, -1.2, SF, 0.0, 16.0, C["brick"], "tex_brick")
    b.box(-3.1, 0.1, -1.4, SF, 16.0, 16.4, C["concrete_dk"], "tex_concrete")
    tenement(b, -1.6, 8.0, 14.0, C["brick"], "tex_brick", lit=0.4)
    tenement(b, 8.0, 15.5, 12.0, C["brick_dk"], "tex_brick", lit=0.45)
    tenement(b, 15.5, 22.6, 18.0, C["plaster_pu"], "tex_concrete", lit=0.3)
    tenement(b, 24.2, 31.0, 16.0, C["teal_grey"], "tex_metal", lit=0.3)
    tenement(b, 31.0, 38.6, 20.0, C["plaster"], "tex_concrete", lit=0.35)
    # alley between C and D: back wall, side walls, bins and a sign glowing in the dark
    b.box(22.6, 24.2, 6.0, 7.0, 0.0, 12.0, C["brick_dk"], "tex_brick")
    b.box(22.6, 22.7, SF, 6.0, 0.0, 12.0, C["plaster_pu"], "tex_concrete")
    b.box(24.1, 24.2, SF, 6.0, 0.0, 12.0, C["teal_grey"], "tex_metal")
    b.box(22.6, 24.2, SF, 6.0, -0.02, 0.0, C["sidewalk"], "tex_paving")
    sign(b, "sign_cyan_pink", 23.4, 2.4, 5.94, "3ff0ff")
    prop_card(b, "trash_can", 23.0, y=4.6, scale=0.7, back=C["steel_dk"])
    prop_card(b, "crates", 23.7, y=5.2, scale=0.8)

    # ground floors
    shutter_bays(b, 0.2, 8.0, ("shutter_1", "shutter_2", "shutter_4"))
    b.box(8.0, 9.5, SF - 0.12, SF, 0.0, 2.9, C["concrete_dk"], "tex_concrete")  # pier beside the shop
    noodle_shop(b, 9.5, 15.5)
    shutter_bays(b, 15.5, 22.6, ("shutter_3", "shutter_4", "shutter_1"))
    shutter_bays(b, 24.2, 31.0, ("shutter_2", "shutter_1", "shutter_3"))
    shutter_bays(b, 31.0, 38.6, ("shutter_4", "shutter_2", "shutter_1"))

    # signs (glowing cards with a light in front)
    sign(b, "sign_kanji_orange", 3.3, 3.5, SF - 0.06, "ff7a2e")
    sign(b, "lanterns", 12.5, 2.35, SF - 0.3, "ff9a50", scale=0.7)
    sign(b, "sign_neon_red_cyan", 17.0, 3.4, SF - 0.06, "ff4a58")
    sign(b, "sign_vent_pink", 25.6, 3.4, SF - 0.06, "ff5cb8")
    sign(b, "neon_frame", 28.6, 3.5, SF - 0.06, "6fe8ff")
    sign(b, "sign_neon_orange", 36.2, 3.5, SF - 0.06, "ff8a3a")
    for piece, x, z in (("junction_a", 7.2, 3.4), ("junction_b", 31.9, 3.5), ("ac_2", 5.2, 7.4),
                        ("ac_3", 19.2, 9.4), ("ac_4", 34.0, 10.4), ("ac_2", 26.8, 10.4)):
        decal(b, piece, x, z, SF - 0.06)
    decal(b, "pipes", 27.6, 12.0, SF - 0.05, scale=0.8)

    # the climbable route (matches the colliders in layout.json)
    awning3d(b, 10.5, 14.0, 1.5)
    wall_ac(b, 14.75, 16.0, 2.8)
    fire_escape(b, 17.5, 21.0, 3.5, "rail_mesh_a", ladder=(20.2, 1.9, 3.5))
    fire_escape(b, 19.0, 22.5, 5.0, "rail_bars_a", ladder=(21.6, 3.5, 5.0))
    skybridge3d(b, 22.5, 35.5, 6.45)
    prop_card(b, "crates", 25.75, scale=0.85)  # the crate stack (collider "dumpster")
    prop_card(b, "trash_can", 7.5, scale=0.7, back=C["steel_dk"])
    prop_card(b, "trash_can", 16.5, scale=0.7, back=C["steel_dk"])
    prop_card(b, "stall_a", 28.8, y=-0.1, back=C["wood"], depth=0.5)
    prop_card(b, "crates", 31.0, scale=0.85)
    for x in (4.25, 19.0, 33.25):
        street_lamp3d(b, x)
    b.lamp(12.5, SF + 0.3, 1.6, "ffb070", 6.0, 2.2)  # noodle shop interior
    water_tank(b, 4.0, 14.0, 4.0)
    b.ao_ground = None

    # second row and the overpass
    building(b, -2.0, 14.0, 26.0, C["brick_dk"], y=14.0, ac=False, lit=0.25)
    building(b, 16.0, 30.0, 32.0, C["far"], y=16.0, ac=False, lit=0.2)
    building(b, 31.0, 46.0, 24.0, C["teal_grey"], y=14.0, ac=False, lit=0.25)
    overpass(b, -4.0, 40.0, 9.0, y=10.0)


def street3d(b, x0, x1, top="tex_paving", back=SF + 0.4):
    """Pavement (hero walks on its top at z 0), a tall kerb, and the wet road in front."""
    b.box(x0, x1, -0.5, back, -0.04, 0.0, C["concrete"], top)
    b.box(x0, x1, -0.5, -0.45, -0.5, 0.0, C["concrete"], "tex_kerb")
    b.box(x0, x1, -9.0, -0.5, -2.0, -0.5, C["sidewalk"], "tex_asphalt")


def tenement(b, x0, x1, height, col, tex, y=SF, ground=3.0, lit=0.35):
    """A detailed walk-up: textured walls, corner pilasters, fascia, framed and
    recessed windows with sills, string courses, stepped cornice, parapet, drainpipe."""
    dk = tuple(c * 0.82 for c in col)
    b.box(x0, x1, y, y + 8.0, 0.0, height, col, tex)
    for px in (x0, x1 - 0.4):
        b.box(px, px + 0.4, y - 0.14, y, ground, height, dk, tex)
    b.box(x0, x1, y - 0.16, y, ground - 0.1, ground + 0.35, C["concrete_dk"], "tex_concrete")
    b.box(x0 - 0.1, x1 + 0.1, y - 0.22, y + 8.0, height, height + 0.25, C["concrete"], "tex_concrete")
    b.box(x0 - 0.2, x1 + 0.2, y - 0.36, y + 8.0, height + 0.25, height + 0.45, C["concrete_dk"], "tex_concrete")
    b.box(x0, x1, y - 0.12, y + 0.2, height + 0.45, height + 1.1, col, tex)
    detailed_windows(b, x0 + 0.5, x1 - 0.5, ground + 1.3, height, y, lit)
    b.cyl((x1 - 0.6, y - 0.12, height / 2), 0.07, height, "z", C["steel_dk"], 6)
    for zz in (ground + 0.6, height * 0.5, height - 1.0):  # pipe clamps
        b.box(x1 - 0.7, x1 - 0.5, y - 0.22, y, zz, zz + 0.08, C["steel"])


def detailed_windows(b, x0, x1, z0, z1, y, lit_chance):
    w, hgt, gap_x, gap_z = 0.8, 1.3, 1.9, 3.0
    n = max(1, int((x1 - x0 - 0.6) // gap_x))
    start = x0 + ((x1 - x0) - (n - 1) * gap_x) / 2
    fc = C["concrete_dk"]
    z = z0
    while z + hgt < z1 - 0.6:
        b.box(x0 - 0.3, x1 + 0.3, y - 0.08, y, z - 0.5, z - 0.38, fc, "tex_concrete")  # string course
        for i in range(n):
            cx = start + i * gap_x
            l, r = cx - w / 2, cx + w / 2
            b.box(l - 0.12, r + 0.12, y - 0.1, y, z + hgt, z + hgt + 0.14, fc, "tex_concrete")  # lintel
            b.box(l - 0.16, r + 0.16, y - 0.2, y, z - 0.12, z, fc, "tex_concrete")  # sill
            b.box(l - 0.1, l, y - 0.08, y, z, z + hgt, fc)
            b.box(r, r + 0.1, y - 0.08, y, z, z + hgt, fc)
            if b.rng.random() < lit_chance:
                col = C[b.rng.choice(("n_window", "n_window", "n_window_c"))]
                b.box(l, r, y - 0.01, y + 0.01, z, z + hgt, tuple(c * 0.85 for c in col), "neon")
                if b.rng.random() < 0.5:  # a blind half down
                    b.box(l, r, y - 0.02, y - 0.01, z + hgt * 0.5, z + hgt, tuple(c * 0.4 for c in col), "neon")
            else:
                b.box(l, r, y - 0.01, y + 0.01, z, z + hgt, C["glass_dk"])
            b.box(cx - 0.03, cx + 0.03, y - 0.05, y - 0.01, z, z + hgt, fc)  # mullion
            b.box(l, r, y - 0.05, y - 0.01, z + hgt * 0.5 - 0.03, z + hgt * 0.5 + 0.03, fc)
        z += gap_z


def shutter_bays(b, x0, x1, names, y=SF):
    """Roller-shutter shopfronts: 2 m bays from the tile set, with piers between them."""
    bay = 2.0
    n = int((x1 - x0 - 0.4) // (bay + 0.25))
    start = x0 + ((x1 - x0) - n * bay - (n - 1) * 0.25) / 2
    for i in range(n):
        bx = start + i * (bay + 0.25)
        b.card(bx, bx + bay, 0.0, 2.0, y - 0.04, names[i % len(names)], "cut")
        b.box(bx - 0.04, bx + bay + 0.04, y - 0.03, y, 0.0, 2.05, C["black"])  # the dark behind it
        if i < n - 1:
            b.box(bx + bay, bx + bay + 0.25, y - 0.14, y, 0.0, 2.9, C["concrete_dk"], "tex_concrete")
    b.box(x0, x1, y - 0.1, y, 2.0, 2.15, C["steel_dk"])  # shutter boxes


def noodle_shop(b, x0, x1, y=SF):
    """An open counter in a recess, lit warm from inside."""
    depth = 0.9
    b.box(x0, x1, y + depth, y + depth + 0.1, 0.0, 2.6, C["wood"])
    for i, n in enumerate(("counter_1", "counter_2", "counter_3")):
        b.card(x0 + i * 2.0, x0 + (i + 1) * 2.0, 0.0, 2.0, y + depth - 0.02, n, "cut")
    b.box(x0, x1, y, y + depth, 2.0, 2.15, C["wood"])  # soffit
    b.box(x0, x0 + 0.12, y - 0.1, y + depth, 0.0, 2.9, C["concrete_dk"], "tex_concrete")
    b.box(x1 - 0.12, x1, y - 0.1, y + depth, 0.0, 2.9, C["concrete_dk"], "tex_concrete")
    b.box(x0, x1, y - 0.1, y, 2.15, 2.9, C["wood"])  # name board under the lanterns
    b.box(x0 + 0.3, x1 - 0.3, y - 0.12, y - 0.1, 2.72, 2.78, C["n_warm"], "neon")  # strip light


def awning3d(b, x0, x1, z, y_front=-0.35, y_wall=SF):
    """Striped canopy on wall brackets: tile-set valance in front, sloped top behind."""
    cx = (x0 + x1) / 2
    for piece, a in (("canopy_orange", cx - 2.0), ("canopy_teal", cx)):
        w, h = piece_size(piece)
        b.card(a, a + 2.0, z + 0.05 - h * TEXEL_M, z + 0.05, y_front, piece, "cut")
    n = 10
    for i in range(n):
        sx = (cx - 2.0) + i * 4.0 / n
        col = (C["awning_r"] if i < n // 2 else C["awning_t"]) if i % 2 == 0 else hexcol("c9b89a")
        b.hull([(sx, y_front + 0.02, z), (sx + 0.4, y_front + 0.02, z), (sx + 0.4, y_wall, z + 0.7),
                (sx, y_wall, z + 0.7), (sx, y_front + 0.02, z + 0.05), (sx + 0.4, y_front + 0.02, z + 0.05),
                (sx + 0.4, y_wall, z + 0.75), (sx, y_wall, z + 0.75)], col)
    for bx in (cx - 1.8, cx + 1.75):  # brackets back to the wall
        b.hull([(bx, y_front + 0.1, z - 0.02), (bx + 0.05, y_front + 0.1, z - 0.02), (bx + 0.05, y_wall, z + 0.95),
                (bx, y_wall, z + 0.95), (bx, y_front + 0.1, z + 0.02), (bx + 0.05, y_front + 0.1, z + 0.02),
                (bx + 0.05, y_wall, z + 1.0), (bx, y_wall, z + 1.0)], C["steel_dk"])


def wall_ac(b, x0, x1, ztop, y_wall=SF, piece="ac_1"):
    """An AC unit hung on the wall on two L brackets, its top at ztop (the platform)."""
    w, h = piece_size(piece)
    z0 = ztop - (x1 - x0) * h / w
    b.box(x0 + 0.06, x1 - 0.06, -0.04, 0.42, z0 + 0.06, ztop - 0.03, C["concrete"], "tex_metal")
    b.card(x0, x1, z0, ztop, -0.05, piece, "cut")
    for bx in (x0 + 0.2, x1 - 0.28):
        b.box(bx, bx + 0.08, -0.08, y_wall, z0 - 0.08, z0, C["steel_dk"])
        b.box(bx, bx + 0.08, y_wall - 0.08, y_wall, z0 - 0.7, z0, C["steel_dk"])
        b.hull([(bx, y_wall - 0.08, z0 - 0.65), (bx + 0.08, y_wall - 0.08, z0 - 0.65), (bx + 0.08, y_wall, z0 - 0.65),
                (bx, y_wall, z0 - 0.65), (bx, 0.0, z0 - 0.08), (bx + 0.08, 0.0, z0 - 0.08),
                (bx + 0.08, 0.08, z0 - 0.08), (bx, 0.08, z0 - 0.08)], C["steel_dk"])
    b.box(x1 - 0.3, x1 - 0.25, 0.3, 0.35, z0 - 1.4, z0, C["steel_dk"])  # condensate pipe


def fire_escape(b, x0, x1, z, rail, ladder=None, y_wall=SF):
    """Grated deck on wall brackets with a tile-set railing card; the deck in the
    railing art sits 1 m below its top."""
    b.box(x0, x1, -0.45, y_wall, z - 0.1, z, C["rust"], "tex_metal")
    w, h = piece_size(rail)
    b.card(x0 - 0.1, x1 + 0.1, z + 1.0 - h * TEXEL_M, z + 1.0, -0.47, rail, "cut")
    for bx in (x0 + 0.3, x1 - 0.4):
        b.hull([(bx, y_wall - 0.06, z - 0.9), (bx + 0.06, y_wall - 0.06, z - 0.9), (bx + 0.06, y_wall, z - 0.9),
                (bx, y_wall, z - 0.9), (bx, -0.4, z - 0.12), (bx + 0.06, -0.4, z - 0.12),
                (bx + 0.06, -0.34, z - 0.12), (bx, -0.34, z - 0.12)], C["rust"])
    if ladder:
        lx, lz0, lz1 = ladder
        b.card(lx - 0.45, lx + 0.45, lz0, lz1 + 0.9, 0.2, "ladder_long", "cut")


def skybridge3d(b, x0, x1, z):
    """Catwalk deck between the buildings: tile-set catwalk cards (deck 0.55 m below
    their rail tops) in front and behind, struts to the wall, a neon strip under it."""
    b.box(x0, x1, -0.6, SF, z - 0.3, z, C["steel_dk"], "tex_metal")
    names = ("catwalk_1", "catwalk_2", "catwalk_ladder", "catwalk_1", "catwalk_3", "catwalk_2")
    for y, tint in ((-0.62, WHITE), (SF - 0.08, (0.55, 0.55, 0.6))):
        x = x0 - 0.2
        i = 0
        while x < x1 + 0.1:
            n = names[i % len(names)]
            w, h = piece_size(n)
            W = w * TEXEL_M
            b.card(x, x + W, z + 0.55 - h * TEXEL_M, z + 0.55, y, n, "cut", col=tint)
            x += W
            i += 1
    x = x0 + 1.5
    while x < x1:
        b.hull([(x, SF - 0.06, z - 1.6), (x + 0.08, SF - 0.06, z - 1.6), (x + 0.08, SF, z - 1.6),
                (x, SF, z - 1.6), (x, -0.5, z - 0.3), (x + 0.08, -0.5, z - 0.3),
                (x + 0.08, -0.44, z - 0.3), (x, -0.44, z - 0.3)], C["steel_dk"])
        x += 3.2
    x = x0 + 2.0
    i = 0
    while x < x1 - 2.5:
        b.box(x, x + 2.2, -0.63, -0.6, z - 0.26, z - 0.18, C["n_pink"] if i % 2 == 0 else C["n_cyan"], "neon")
        x += 4.5
        i += 1


def street_lamp3d(b, x, y=-0.25):
    b.box(x - 0.14, x + 0.14, y - 0.14, y + 0.14, 0.0, 0.35, C["steel_dk"])
    b.cyl((x, y, 1.75), 0.06, 3.4, "z", C["steel_dk"], 6)
    b.box(x - 0.04, x + 0.62, y - 0.04, y + 0.04, 3.28, 3.36, C["steel_dk"])
    b.box(x + 0.3, x + 0.78, y - 0.13, y + 0.13, 3.14, 3.3, C["steel"])
    b.box(x + 0.34, x + 0.74, y - 0.11, y + 0.11, 3.11, 3.14, C["n_warm"], "neon")
    b.lamp(x + 0.55, y - 0.5, 2.8, "ffc46b", 7.0, 1.3)


def sign(b, piece, cx, zb, y, light_hex, scale=1.0):
    """A glowing sign from the tile set on a dark backing board, lighting the wall."""
    w, h = piece_size(piece)
    W, H = w * TEXEL_M * scale, h * TEXEL_M * scale
    b.card(cx - W / 2, cx + W / 2, zb, zb + H, y, piece, "glow")
    b.lamp(cx, y - 0.9, zb + H / 2, light_hex, 6.0, 1.2)


def decal(b, piece, cx, zb, y, scale=1.0):
    w, h = piece_size(piece)
    W, H = w * TEXEL_M * scale, h * TEXEL_M * scale
    b.card(cx - W / 2, cx + W / 2, zb, zb + H, y, piece, "cut")


def prop_card(b, piece, cx, y=-0.3, scale=1.0, back=None, depth=0.6):
    """A street prop: tile-set front on a solid body, so it reads as an object."""
    w, h = piece_size(piece)
    W, H = w * TEXEL_M * scale, h * TEXEL_M * scale
    b.box(cx - W / 2 + 0.1, cx + W / 2 - 0.1, y + 0.02, y + depth, 0.0, H * 0.8, back or C["wood"])
    b.card(cx - W / 2, cx + W / 2, 0.0, H, y, piece, "cut")


def dress_yard(b):
    # Sector 4 transformer yard, x 37.5 to 75 m
    chain_fence(b, 38.6, 75.0, FY + 0.5)
    for i, (x0, x1) in enumerate(((40.0, 45.0), (47.0, 51.0), (55.0, 61.0), (64.0, 68.0), (70.0, 74.0))):
        transformer_unit(b, x0, x1, 0.0, 2.4 + (i % 2) * 0.8, y0=5.0, y1=7.5)
    for px_ in (43.0, 53.0, 63.0, 73.0):
        pylon(b, px_, 10.0)
    # power lines between pylons
    for z in (8.8, 12.8):
        b.box(40.0, 76.0, 9.95, 10.05, z, z + 0.04, C["black"], grime=0)
    b.box(38.6, 76.0, 14.0, 22.0, 0.0, 7.0, C["concrete_dk"])  # substation hall
    windows(b, 38.6, 76.0, 0.0, 7.0, 14.0, 0.3, ("n_window_c",))
    for fx in (44.0, 58.0, 70.0):  # floodlights
        b.box(fx - 0.1, fx + 0.1, 13.0, 13.2, 0.0, 6.5, C["steel_dk"])
        b.box(fx - 0.5, fx + 0.5, 12.6, 13.0, 6.3, 6.8, C["n_white"], "neon")
        b.lamp(fx, 9.0, 5.5, "dbe8ff", 14.0, 1.4)
    neon_sign(b, 50.0, 4.5, 3.0, 0.8, "n_red", y=14.0)  # ARCHON hazard banner
    observer_drone(b, 60.0, 3.0, 6.5)
    building(b, 30.0, 78.0, 30.0, C["far2"], y=30.0, ac=False, lit=0.2)
    echo_shard(b, 66.0, 0.0, 2.0)


def dress_tunnel(b):
    # tunnel mouth under the overpass, x 75 to 92.5 m
    overpass(b, 70.0, 104.0, 11.0, y=1.5, depth=10.0)
    b.box(75.0, 92.5, 4.0, 6.0, -4.0, 9.6, C["concrete"])  # retaining wall
    for i in range(int((92.5 - 75.0) / 3)):
        b.box(75.0 + i * 3, 75.0 + i * 3 + 0.25, 3.8, 4.0, -4.0, 9.6, C["concrete_dk"])
    neon_sign(b, 84.0, 4.0, 2.2, 0.7, "n_orange", y=4.0)
    street_lamp(b, 79.0, 3.3)
    # inside: back wall with ribs, lights, cables, the sealed vault door
    b.box(87.0, 130.0, 4.0, 5.0, -3.75, 2.75, C["concrete_dk"])
    x = 92.5
    while x < 130.0:
        b.box(x, x + 0.6, 3.6, 4.0, -3.75, 2.75, C["concrete"])
        b.box(x + 2.0, x + 2.5, 3.9, 4.0, -1.2, -0.9, C["n_sodium"], "neon")
        x += 4.0
    for cz in (1.2, 1.5, 1.8):
        b.box(92.5, 130.0, 3.85, 3.95, cz, cz + 0.06, C["black"], grime=0)
    vault_door(b, 101.0, -1.0, 3.8)
    neon_sign(b, 118.0, -0.2, 2.6, 0.6, "n_red", y=3.6, glow=False)
    b.lamp(118.0, 2.6, 0.2, "ff3b3b", 6.0, 1.0)


def dress_shaft_and_exit(b):
    # service shaft, x 129 to 137 m
    b.box(129.0, 137.0, 4.0, 5.0, -3.75, 6.0, C["concrete_dk"])
    for i in range(6):
        b.box(129.5, 136.5, 3.9, 4.0, -3.0 + i * 1.6, -2.95 + i * 1.6, C["steel_dk"])
    b.box(131.0, 131.4, 3.7, 3.9, -3.75, 6.0, C["steel"])  # ladder rails
    b.box(132.0, 132.4, 3.7, 3.9, -3.75, 6.0, C["steel"])
    for i in range(24):
        b.box(131.0, 132.4, 3.75, 3.85, -3.5 + i * 0.4, -3.45 + i * 0.4, C["steel"])
    b.cyl((135.0, 3.5, 1.0), 1.0, 0.3, "y", C["steel_dk"], 8)  # vent fan
    b.lamp(133.0, 2.0, -1.0, "ff9a3c", 7.0, 1.0)
    b.lamp(133.0, 2.0, 3.5, "3ff0ff", 7.0, 0.9)
    # exit rooftop, x 137 to 160 m, looking out at the Spire
    water_tank(b, 141.0, Z(-235), 4.5)
    for ax in (146.0, 149.0):
        b.box(ax, ax + 1.4, 3.0, 4.2, Z(-235), Z(-235) + 1.1, C["steel"])
    relay_mast(b, X(RELAY["x"]), Z(RELAY["y"]))
    neon_sign(b, 156.0, Z(-235) + 1.5, 0.8, 3.0, "n_cyan", y=5.5)
    building(b, 136.0, 170.0, 10.0, C["far2"], y=40.0, ac=False, lit=0.3)


def build_set(layout):
    b = Builder("cinder_ward")
    art_zones = [(X(z["x0"]), X(z["x1"])) for z in layout.get("art_zones", [])]
    for s in layout["solids"]:
        build_solid(b, s, art_zones)
        for z0, z1 in art_zones:
            detailed_solid(b, s, z0, z1)
    dress_street(b)
    dress_yard3d(b)
    dress_tunnel3d(b)
    dress_shaft3d(b)
    dress_rooftop3d(b)
    far = Builder("skyline", chunked=False)
    skyline(far, -60.0, 260.0, 60.0, 90.0, 18.0, 60.0, C["far"], 3, gap=(150.0, 200.0))
    skyline(far, -80.0, 300.0, 120.0, 160.0, 30.0, 110.0, C["far2"], 5, gap=(140.0, 210.0))
    archon_spire(far, 172.0, 110.0, base=-10.0, height=140.0, w0=6.0)
    return b, far


# ---------------------------------------------------------------- detailed 3D from the tile set
# Inside an art zone every solid is built by detailed_solid instead of the
# blockout builder, and the zone's dress_*3d adds the scenery around it.

TUNNEL_X = (92.5, 130.0)  # tunnel interior: the play plane runs inside it
TW = 4.0  # tunnel back wall


def tiled_cards(b, piece, x0, x1, zb, y, height=None, mode="cut", col=WHITE, names=None):
    """A row of tile-set cards from x0 to x1 with bottom at zb, each at its
    native width (or scaled to the given height)."""
    names = names or (piece,)
    i = 0
    x = x0
    while x < x1 - 0.05:
        n = names[i % len(names)]
        w, h = piece_size(n)
        k = 1.0 if height is None else height / (h * TEXEL_M)
        W = w * TEXEL_M * k
        b.card(x, x + W, zb, zb + h * TEXEL_M * k, y, n, mode, col=col)
        x += W
        i += 1


def card_at(b, piece, cx, zb, y, scale=1.0, mode="cut", col=WHITE, flip=False):
    w, h = piece_size(piece)
    W, H = w * TEXEL_M * scale, h * TEXEL_M * scale
    b.card(cx - W / 2, cx + W / 2, zb, zb + H, y, piece, mode, col=col, flip=flip)
    return W, H


def detailed_solid(b, s, zx0, zx1):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    if x1 <= zx0 or x0 >= zx1:
        return
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    b.ao_ground = z1 if k in ("street", "tunnel_floor", "rooftop", "step") else None
    if k == "street" and zx0 >= 37.0:  # the street is dressed by dress_street inside Noodle Street
        cx0, cx1 = max(x0, zx0), min(x1, zx1)
        street3d(b, cx0, cx1, top="tex_slab", back=6.0)
    elif k == "wall":
        tex = "tex_tunnel_tiles" if s["id"] == "shaft_wall" else ("tex_brick" if x1 <= 0.1 else "tex_concrete")
        if s["id"] != "wall_left":
            b.box(x0, x1, -1.5, 6.0, z0, z1, C["concrete"], tex)
    elif k == "transformer":
        transformer3d(b, x0, x1, z0, z1)
    elif k == "crate":
        w, h = piece_size("crates")
        prop_card(b, "crates", (x0 + x1) / 2, scale=(z1 - z0) / (h * TEXEL_M))
    elif k == "catwalk":
        tunnel = x0 > TUNNEL_X[0] - 1
        catwalk3d(b, x0, x1, z1, tunnel)
    elif k == "step":
        b.box(x0, x1, -1.5, 6.0, z0, z1, C["concrete"], "tex_slab")
        tiled_cards(b, "hazard_edge", x0, x1, z1 - 0.55, -1.52, height=0.6)
    elif k == "tunnel_floor":
        b.box(x0, x1, -1.5, TW, z0, z1, C["concrete"], "tex_slab")
        b.box(x0, x1, -1.55, -1.5, z1 - 1.2, z1, C["concrete"], "tex_tunnel_tiles")
        tiled_cards(b, "rail_track", x0, x1, z1 - 0.05, 2.2, height=0.75, col=(0.8, 0.8, 0.85))
        tiled_cards(b, "pipe_run", x0, x1, z1 - 1.25, -1.6, height=0.55)
    elif k == "ceiling":
        b.box(x0, x1, -1.5, TW + 1.0, z0, z1, C["concrete_dk"], "tex_slab")
        x = x0 + 2.0
        while x < x1 - 1.0:
            card_at(b, "fluoro", x + 0.8, z0 - 0.55, 0.0, scale=1.0, mode="glow")
            b.lamp(x + 0.8, 0.0, z0 - 0.8, "ffd9a0", 8.0, 1.1)
            x += 9.0
        b.box(x0 - 0.8, x0, -1.6, TW, z0 - 0.6, z1, C["concrete"], "tex_slab")  # portal frame
        tiled_cards(b, "hazard_edge", x0 - 0.8, x0 + 0.1, z0 - 0.6, -1.62, height=0.5)
    elif k == "van":
        if not s.get("live"):  # a live van is the boss; Godot places the kit model
            mag_van(b, x0, x1, z0, z1)
            tiled_cards(b, "hazard_edge", x0 + 1.2, x1 - 0.3, z0 + 0.36, -1.08, height=0.3)
        b.lamp((x0 + x1) / 2, -2.6, z1 + 0.6, "ffb070", 4.0, 0.9)  # work lamp over the wreck
        card_at(b, "rubble_c", x0 - 0.6, z0, 0.6, scale=0.8)
        card_at(b, "rubble_a", x1 + 0.7, z0, 0.7, scale=0.8)
    elif k == "rooftop":
        rooftop3d(b, x0, x1, z0, z1)
    b.ao_ground = None


def transformer3d(b, x0, x1, z0, z1, y0=-0.6, y1=1.2):
    """Substation transformer: riveted plate body, hazard trim, insulators on top."""
    b.box(x0, x1, y0, y1, z0, z1, C["green_dk"], "tex_plate")
    b.box(x0 - 0.06, x1 + 0.06, y0 - 0.06, y1 + 0.06, z1 - 0.12, z1, C["steel_dk"], "tex_metal")
    tiled_cards(b, "hazard_edge", x0, x1, z1 - 0.55, y0 - 0.02, height=0.5)
    n = max(1, int((x1 - x0) // 1.4))
    for i in range(n):
        cx = x0 + (i + 0.5) * (x1 - x0) / n
        card_at(b, "insulators_a" if i % 2 == 0 else "insulators_b", cx, z1, (y0 + y1) / 2, scale=0.55)
    card_at(b, "junction_box", x0 + 0.45, z0 + 0.4, y0 - 0.03, scale=0.4)
    b.box(x1 - 0.4, x1 - 0.2, y0 - 0.05, y0 - 0.03, z1 - 0.9, z1 - 0.75, C["n_cyan"], "neon")
    b.lamp(x1 - 0.3, y0 - 0.6, z1 - 0.8, "3ff0ff", 3.5, 0.6)


def catwalk3d(b, x0, x1, z, tunnel=False):
    """A walkway: grated deck, tile-set railing cards in front, posts or wall struts."""
    back = TW if tunnel else 1.0
    b.box(x0, x1, -0.5, back, z - 0.15, z, C["steel_dk"], "tex_metal")
    if tunnel:
        tiled_cards(b, "tunnel_catwalk", x0 - 0.1, x1, z + 0.35 - 1.25, -0.52, height=1.25)
        for x in (x0 + 0.3, x1 - 0.4):
            b.hull([(x, back - 0.06, z - 1.4), (x + 0.07, back - 0.06, z - 1.4), (x + 0.07, back, z - 1.4),
                    (x, back, z - 1.4), (x, -0.4, z - 0.15), (x + 0.07, -0.4, z - 0.15),
                    (x + 0.07, -0.33, z - 0.15), (x, -0.33, z - 0.15)], C["steel_dk"])
    else:
        names = ("catwalk_1", "catwalk_2", "catwalk_3")
        tiled_cards(b, "catwalk_1", x0 - 0.1, x1, z + 0.55 - 1.5, -0.52, names=names)
        for x in (x0 + 0.15, x1 - 0.3):
            b.box(x, x + 0.15, 0.0, 0.15, 0.0, z - 0.15, C["steel_dk"], "tex_metal")
        card_at(b, "xbrace", (x0 + x1) / 2, 0.0, 0.3, scale=min(1.0, z / 2.0), col=(0.7, 0.7, 0.75))


def rooftop3d(b, x0, x1, z0, z1):
    """The exit rooftop: slab roof, a facade with windows below, parapet cards."""
    b.box(x0, x1, -1.5, 8.0, z0, z1, C["plaster_pu"], "tex_concrete")
    b.box(x0, x1, -1.5, 8.0, z1 - 0.05, z1, C["concrete"], "tex_slab")
    detailed_windows(b, x0 + 0.8, x1 - 0.5, z0 + 3.0, z1 - 0.5, -1.5, 0.35)
    b.ao_ground = None
    tiled_cards(b, "parapet_a", x0, x1, z1 - 0.2, -1.55, height=1.1, names=("parapet_a", "parapet_b"))


def dress_yard3d(b):
    """Sector 4 transformer yard, x 37.5 to 75 m."""
    b.ao_ground = 0.0
    # chain-link fence along the back of the yard, with barbed panels
    tiled_cards(b, "fence_panel", 37.6, 75.0, 0.0, 4.6, height=2.6, names=("fence_panel", "fence_panel", "fence_barbed"))
    for i, (x0, x1) in enumerate(((40.0, 45.0), (47.0, 51.0), (55.0, 61.0), (64.0, 68.0), (70.0, 74.0))):
        transformer3d(b, x0, x1, 0.0, 2.4 + (i % 2) * 0.8, y0=6.0, y1=8.0)
    for px_ in (43.0, 53.0, 63.0, 73.0):
        pylon(b, px_, 10.0)
    for z in (8.8, 12.8):
        b.box(40.0, 76.0, 9.95, 10.05, z, z + 0.04, C["black"], grime=0)
    # substation hall: corrugated walls, control panels, a glowing circuit board
    b.box(38.6, 76.0, 14.0, 22.0, 0.0, 7.0, C["teal_grey"], "tex_corrugated")
    b.box(38.4, 76.2, 13.8, 22.0, 7.0, 7.4, C["concrete_dk"], "tex_concrete")
    for x, piece in ((41.0, "panel_ctrl"), (44.5, "panel_valve"), (52.0, "vent_grille"), (58.5, "panel_ctrl"),
                     (66.0, "junction_box"), (71.0, "panel_valve")):
        card_at(b, piece, x, 0.3, 13.96, scale=1.2)
    card_at(b, "neon_circuit", 62.0, 1.0, 13.95, scale=1.3, mode="glow")
    b.lamp(62.0, 12.8, 2.0, "ff5cb8", 6.0, 1.0)
    card_at(b, "junction_spark", 48.5, 1.6, 13.95, scale=1.1, mode="glow")
    b.lamp(48.5, 13.0, 2.4, "8fe0ff", 5.0, 0.9)
    for fx in (44.0, 58.0, 70.0):  # floodlights
        b.box(fx - 0.1, fx + 0.1, 13.0, 13.2, 0.0, 6.5, C["steel_dk"])
        b.box(fx - 0.5, fx + 0.5, 12.6, 13.0, 6.3, 6.8, C["n_white"], "neon")
        b.lamp(fx, 9.0, 5.5, "dbe8ff", 14.0, 1.4)
    neon_sign(b, 50.0, 4.5, 3.0, 0.8, "n_red", y=14.0)
    card_at(b, "beacons_red", 39.4, 7.4, 14.5, scale=0.7, mode="glow")
    observer_drone(b, 60.0, 3.0, 6.5)
    building(b, 30.0, 78.0, 30.0, C["far2"], y=30.0, ac=False, lit=0.2)
    echo_shard(b, 66.0, 0.0, 2.0)
    b.ao_ground = None


def dress_tunnel3d(b):
    """The steps down, the tunnel mouth under the overpass, the tunnel itself."""
    overpass(b, 70.0, 104.0, 11.0, y=1.5, depth=10.0)
    b.box(75.0, 92.5, 4.0, 6.0, -4.0, 9.6, C["concrete"], "tex_slab")  # retaining wall
    card_at(b, "graffiti_b", 80.0, 0.0, 3.96, scale=1.6)
    card_at(b, "warn_wall", 86.5, -1.25, 3.96, scale=1.4)
    neon_sign(b, 84.0, 4.0, 2.2, 0.7, "n_orange", y=4.0)
    street_lamp3d(b, 79.0, 1.0)
    x0, x1 = TUNNEL_X
    b.ao_ground = -3.75
    b.box(87.0, 130.0, TW, TW + 1.0, -3.75, 2.75, C["concrete"], "tex_tunnel_tiles")
    x = x0 + 1.0
    while x < x1:  # arch ribs
        w, h = piece_size("tunnel_arch")
        k = 6.5 / (h * TEXEL_M)
        b.card(x, x + w * TEXEL_M * k, -3.75, 2.75, TW - 0.05, "tunnel_arch", "cut", col=(0.75, 0.72, 0.7))
        x += w * TEXEL_M * k + 1.5
    for x, piece in ((95.5, "door_orange"), (98.5, "graffiti_a"), (105.5, "door_hazard"), (109.0, "graffiti_b"),
                     (112.0, "warn_wall"), (115.0, "door_grey"), (121.5, "graffiti_c"), (125.5, "leak_wall")):
        card_at(b, piece, x, -3.75, TW - 0.07, scale=1.4)
    card_at(b, "door_vault", 101.0, -3.75, TW - 0.07, scale=2.0)  # the sealed vault door
    b.lamp(101.0, TW - 1.2, -1.5, "ff9a3c", 5.0, 0.9)
    tiled_cards(b, "pipe_run", x0, x1, 1.1, TW - 0.1, height=0.8)
    tiled_cards(b, "tunnel_cables", x0, x1, 0.4, TW - 0.12, height=0.7)
    for x in (97.0, 107.0, 117.0, 127.0):
        card_at(b, "cage_lamps", x, 0.9, TW - 0.4, scale=1.2, mode="glow")
        b.lamp(x, TW - 1.4, 0.6, "ffc46b", 6.0, 0.9)
    for x in (93.5, 103.0, 112.5, 119.0, 128.0):
        card_at(b, ("rubble_a", "rubble_b", "rubble_c", "rubble_d")[int(x) % 4], x, -3.75, TW - 0.5, scale=1.1)
    card_at(b, "red_lamps", 118.0, 0.2, TW - 0.3, scale=1.2, mode="glow")
    b.lamp(118.0, 2.6, 0.2, "ff3b3b", 6.0, 1.0)
    b.ao_ground = None


def dress_shaft3d(b):
    """Service shaft, x 129 to 137 m: tiled walls, ladder, vent fan, lamps."""
    b.box(129.0, 137.0, TW, TW + 1.0, -3.75, 6.0, C["concrete"], "tex_tunnel_tiles")
    for x in (131.6, 135.2):
        b.card(x - 0.45, x + 0.45, -3.75, 5.5, TW - 0.08, "ladder_long", "cut")
    card_at(b, "pipe_fan", 133.4, 2.2, TW - 0.1, scale=1.4)
    tiled_cards(b, "pipe_run", 129.0, 137.0, -0.4, TW - 0.12, height=0.6)
    card_at(b, "fluoro_warm", 133.0, -1.0, TW - 0.3, mode="glow")
    b.lamp(133.0, 2.0, -1.0, "ff9a3c", 7.0, 1.0)
    card_at(b, "fluoro", 133.0, 3.6, TW - 0.3, mode="glow")
    b.lamp(133.0, 2.0, 3.5, "3ff0ff", 7.0, 0.9)


def dress_rooftop3d(b):
    """The exit rooftop, x 137 to 160 m, looking out at the Spire."""
    zr = Z(-235)
    b.ao_ground = zr
    water_tank(b, 141.0, zr, 4.5)
    card_at(b, "tarp", 145.5, zr, 2.2, scale=1.3)
    card_at(b, "smoke_vent", 148.8, zr, 1.6, scale=1.0)
    card_at(b, "cabinets", 150.4, zr, 1.2, scale=1.0)
    for x, piece, sc in ((139.0, "antenna_b", 2.2), (147.0, "dish_b", 1.2), (157.5, "antenna_a", 2.6),
                         (159.0, "radar", 1.1), (143.6, "dish_a", 1.1)):
        card_at(b, piece, x, zr, 4.0, scale=sc)
    relay_mast(b, X(RELAY["x"]), zr)
    for dx, piece, hexcol_ in ((-2.2, "coil_cyan", "3ff0ff"), (2.2, "coil_pink", "ff5cb8")):
        card_at(b, piece, X(RELAY["x"]) + dx, zr, 1.4, scale=1.0, mode="glow")
        b.lamp(X(RELAY["x"]) + dx, 0.6, zr + 1.0, hexcol_, 5.0, 1.0)
    card_at(b, "beacons_red", 155.0, zr + 3.6, 5.4, scale=0.7, mode="glow")
    neon_sign(b, 156.0, zr + 1.5, 0.8, 3.0, "n_cyan", y=5.5)
    building(b, 136.0, 170.0, 10.0, C["far2"], y=40.0, ac=False, lit=0.3)
    b.ao_ground = None


# ---------------------------------------------------------------- kit pieces at the origin

KIT = {
    "building_tenement": lambda b: building(b, 0.0, 8.0, 14.0, C["brick"], y=0.0),
    "shutter_front": lambda b: shutter_front(b, 0.0, 5.0, y=0.0),
    "neon_sign_vertical": lambda b: neon_sign(b, 0.0, 0.0, 0.8, 3.0, "n_cyan", y=0.0),
    "street_lamp": lambda b: street_lamp(b, 0.0, 0.0),
    "chain_fence_10m": lambda b: chain_fence(b, 0.0, 10.0, 0.0),
    "transformer": lambda b: transformer_unit(b, 0.0, 3.0, 0.0, 1.4),
    "crate": lambda b: crate(b, 0.0, 1.25, 0.0, 0.9),
    "dumpster": lambda b: dumpster(b, 0.0, 1.5, 0.0, 1.0),
    "catwalk_3m": lambda b: grate(b, 0.0, 3.0, 0.0, 0.15, back_to=1.5),
    "fire_escape_3m": lambda b: grate(b, 0.0, 3.5, 0.0, 0.12, back_to=1.0, col="rust"),
    "mag_van": lambda b: mag_van(b, 0.0, 4.5, 0.0, 1.75, wrecked=False, turret=False),
    "mag_van_wreck": lambda b: mag_van(b, 0.0, 4.5, 0.0, 1.75, wrecked=True, turret=False),
    "mag_van_turret": mag_van_turret,
    "mag_van_barrel": mag_van_barrel,
    "relay_mast": lambda b: relay_mast(b, 0.0, 0.0, 0.0),
    "archon_spire": lambda b: archon_spire(b, 0.0, 0.0, 0.0, 260.0),
    "overpass_30m": lambda b: overpass(b, 0.0, 30.0, 9.0, y=0.0),
    "power_pylon": lambda b: pylon(b, 0.0, 0.0),
    "observer_drone": lambda b: observer_drone(b, 0.0, 0.0, 0.0),
    "vault_door": lambda b: vault_door(b, 0.0, 0.0, 0.0),
    "echo_shard": lambda b: echo_shard(b, 0.0, 0.0, 0.0),
    "water_tank": lambda b: water_tank(b, 0.0, 0.0, 0.0),
}


# ---------------------------------------------------------------- Blender plumbing

def make_materials():
    mats = {}
    for name, emit in [("lit", False), ("neon", True)] + [(f"tex_{t}", False) for t in TEXTURES]:
        mats[name] = make_material(name, emit)
    return mats


def make_material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    if emit:
        sh = nt.nodes.new("ShaderNodeEmission")
        nt.links.new(attr.outputs["Color"], sh.inputs["Color"])
        nt.links.new(sh.outputs["Emission"], out.inputs["Surface"])
    else:
        sh = nt.nodes.new("ShaderNodeBsdfPrincipled")
        nt.links.new(attr.outputs["Color"], sh.inputs["Base Color"])
        sh.inputs["Roughness"].default_value = 0.9
        nt.links.new(sh.outputs["BSDF"], out.inputs["Surface"])
    return m


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export_glb(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    kwargs = dict(filepath=path, export_format="GLB", use_selection=False, export_apply=True,
                  export_yup=True, export_lights=False, export_cameras=False, export_extras=False)
    try:
        bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", **kwargs)
    except TypeError:
        bpy.ops.export_scene.gltf(**kwargs)


def main():
    # --kit NAME [NAME...]: rebuild only those kit pieces, not the whole set.
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if argv and argv[0] == "--kit":
        for name in argv[1:] or KIT:
            clear_scene()
            mats = make_materials()
            b = Builder(name, chunked=False)
            KIT[name](b)
            b.to_objects(mats)
            export_glb(os.path.join(KIT_DIR, f"{name}.glb"))
        print(f"kit: rebuilt {', '.join(argv[1:]) or 'all'}")
        return
    with open(LAYOUT) as f:
        layout = json.load(f)
    RELAY.update(layout.get("relay", {}))

    clear_scene()
    mats = make_materials()
    root = bpy.data.objects.new("CinderWardSet", None)
    bpy.context.scene.collection.objects.link(root)
    near, far = build_set(layout)
    objs = near.to_objects(mats, root) + far.to_objects(mats, root)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    export_glb(os.path.join(OUT_DIR, "cinder_ward_set.glb"))
    os.makedirs(BLEND_DIR, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_DIR, "cinder_ward_set.blend"), compress=True)
    print(f"set: {len([o for o in objs if o.type == 'MESH'])} meshes, {tris} triangles, "
          f"{len([o for o in objs if o.type == 'EMPTY'])} lamps")

    for name, fn in KIT.items():
        clear_scene()
        mats = make_materials()
        b = Builder(name, chunked=False)
        fn(b)
        b.to_objects(mats)
        export_glb(os.path.join(KIT_DIR, f"{name}.glb"))
    print(f"kit: {len(KIT)} pieces in {KIT_DIR}")


if __name__ == "__main__":
    main()
