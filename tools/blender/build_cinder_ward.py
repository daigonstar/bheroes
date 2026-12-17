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

PPM = 40.0
FY = 2.5  # facade line: building fronts sit this far behind the gameplay plane
CHUNK = 16.0  # metres per mesh chunk, so each mesh only meets nearby lights
TEXEL_M = 0.05  # metres per texture pixel (2 game pixels, like the 2D tiles)
TEXTURES = ("brick", "concrete", "metal", "corrugated")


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
            if shade and mat != "neon":
                k = 1.0 if n.z > 0.5 else (0.55 if n.z < -0.5 else (0.85 if n.y < -0.5 else 0.72))
            for loop in f.loops:
                g = 1.0 - self.rng.random() * grime if mat != "neon" else 1.0
                loop[cl] = (col[0] * k * g, col[1] * k * g, col[2] * k * g, 1.0)
                loop[uv].uv = box_uv(loop.vert.co, n)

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
            k = 1.0 if mat == "neon" else (0.75 + 0.25 * max(f.normal.z, -f.normal.y, 0.0))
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


def mag_van(b, x0, x1, z0, z1, wrecked=True):
    """Archon armoured mag-van. Body fills the collision box; turret and projector sit behind it."""
    L = x1 - x0
    hb = z1 - z0
    b.box(x0 + 0.1, x1, -1.0, 1.0, z0 + 0.35, z1, C["steel_dk"])
    b.taper(x0 + 0.55, 0.0, z0 + 0.35, z1 - 0.05, 0.55, 1.0, 0.25, 0.95, C["steel"])  # sloped cab
    b.box(x0 + 0.35, x0 + 0.75, -1.03, -0.99, z0 + 0.9, z1 - 0.35, C["glass_dk"])
    for i in range(3):  # armour bands
        bx = x0 + 1.4 + i * (L - 1.8) / 3
        b.box(bx, bx + 0.12, -1.06, 1.06, z0 + 0.4, z1 + 0.02, C["concrete_dk"])
    b.box(x0 + 1.2, x1 - 0.3, -1.07, -1.03, z0 + 0.75, z0 + 0.85, C["n_violet"], "neon")  # Archon trim
    for wx in (x0 + 0.8, x0 + L * 0.5, x1 - 0.7):  # mag skids, not wheels
        b.box(wx - 0.45, wx + 0.45, -0.95, 0.95, z0, z0 + 0.35, C["black"])
        b.box(wx - 0.4, wx + 0.4, -0.97, -0.93, z0 + 0.08, z0 + 0.16, C["n_cyan"] if not wrecked else C["steel_dk"],
              "neon" if not wrecked else "lit")
    b.box(x0 - 0.02, x0 + 0.1, -0.8, -0.5, z0 + 0.6, z0 + 0.8, C["n_white"], "neon")  # one headlight still on
    b.lamp(x0 - 1.0, -0.5, z0 + 0.7, "e8f0ff", 10.0, 1.6)
    b.box(x0 + L * 0.55, x0 + L * 0.55 + 0.9, 0.2, 0.9, z1, z1 + 0.45, C["steel"])  # roof turret, set back
    b.box(x0 + L * 0.55 + 0.9, x0 + L * 0.55 + 1.9, 0.5, 0.6, z1 + 0.2, z1 + 0.3, C["black"])
    b.cyl((x0 + L * 0.3, 0.5, z1 + 0.25), 0.3, 0.5, "z", C["steel_dk"], 6)  # Aegis projector, cracked
    b.gem((x0 + L * 0.3, 0.5, z1 + 0.7), 0.18, 0.25, C["n_violet"])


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


TWO_D_KINDS = {"street", "awning", "ac", "balcony", "skybridge", "dumpster", "wall"}


def build_solid(b, s, zones_2d=()):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    if s["kind"] in TWO_D_KINDS:  # parts inside a 2D zone are drawn as sprites in Godot
        for z0, z1 in zones_2d:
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
        mag_van(b, x0, x1, z0, z1)
    elif k == "rooftop":
        b.box(x0, x1, -1.5, 7.0, z0, z1, C["plaster_pu"])
        windows(b, x0 + 0.5, x1, z0, z1 - 0.5, -1.5, 0.3)
        b.box(x0, x1, -1.5, -1.2, z1, z1 + 0.4, C["concrete_dk"])  # low parapet at the front
        b.box(x0, x1, 6.7, 7.0, z1, z1 + 1.0, C["concrete_dk"])
    else:
        b.box(x0, x1, -1.0, 1.0, z0, z1, C["concrete"])


# ---------------------------------------------------------------- set dressing per zone

def dress_street(b):
    """Noodle Street, x 0 to 37.5 m. Only the buildings are 3D here: the street,
    platforms, shopfronts, signs and lamps are 2D sprites in Godot. The lamp
    markers stay, so the 3D walls still catch the colour of the 2D signs."""
    building(b, -1.6, 8.0, 14.0, C["brick"])
    building(b, 8.0, 15.5, 12.0, C["brick_dk"], win_from=4.0)
    building(b, 15.5, 22.6, 18.0, C["plaster_pu"])
    building(b, 24.2, 31.0, 16.0, C["teal_grey"])
    building(b, 31.0, 38.6, 20.0, C["plaster"])
    b.box(22.6, 24.2, FY + 6.0, FY + 7.0, 0.0, 12.0, C["concrete_dk"])  # back of the alley
    for x, col in ((3.6, "ff7a2e"), (12.2, "ffc46b"), (21.6, "3ff0ff"), (27.5, "b45cff"), (36.5, "ff4fa8")):
        b.lamp(x, FY - 1.6, 4.0, col, 8.0, 1.4)
    # second row and the overpass
    building(b, -2.0, 14.0, 26.0, C["brick_dk"], y=14.0, ac=False, lit=0.25)
    building(b, 16.0, 30.0, 32.0, C["far"], y=16.0, ac=False, lit=0.2)
    building(b, 31.0, 46.0, 24.0, C["teal_grey"], y=14.0, ac=False, lit=0.25)
    overpass(b, -4.0, 40.0, 9.0, y=10.0)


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
    relay_mast(b, X(6150), Z(-235))
    neon_sign(b, 156.0, Z(-235) + 1.5, 0.8, 3.0, "n_cyan", y=5.5)
    building(b, 136.0, 170.0, 10.0, C["far2"], y=40.0, ac=False, lit=0.3)


def build_set(layout):
    b = Builder("cinder_ward")
    zones_2d = [(X(z["x0"]), X(z["x1"])) for z in layout.get("zones_2d", [])]
    for s in layout["solids"]:
        build_solid(b, s, zones_2d)
    dress_street(b)
    dress_yard(b)
    dress_tunnel(b)
    dress_shaft_and_exit(b)
    far = Builder("skyline", chunked=False)
    skyline(far, -60.0, 260.0, 60.0, 90.0, 18.0, 60.0, C["far"], 3, gap=(150.0, 200.0))
    skyline(far, -80.0, 300.0, 120.0, 160.0, 30.0, 110.0, C["far2"], 5, gap=(140.0, 210.0))
    archon_spire(far, 172.0, 110.0, base=-10.0, height=140.0, w0=6.0)
    return b, far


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
    "mag_van": lambda b: mag_van(b, 0.0, 4.5, 0.0, 1.75, wrecked=False),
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
        mats[name] = m
    return mats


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
    with open(LAYOUT) as f:
        layout = json.load(f)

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
