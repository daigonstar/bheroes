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
  * Pictures keep one pixel size: a card at depth y uses scale=depth_scale(y), and
    strip() or src= shows part of a piece instead of squashing it. Heroes are 1.8 m.
  * Empties named  lamp_RRGGBB_<range m>_<energy>  become OmniLight3D in Godot.
"""
import json
import math
import os
import random
import sys

import bpy  # noqa: I001  (bpy must load before bmesh)
import bmesh

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ref_props
import solid_props

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LAYOUT = os.path.join(ROOT, "levels", "cinder_ward", "layout.json")
OUT_DIR = os.path.join(ROOT, "assets", "3d", "cinder_ward")
KIT_DIR = os.path.join(OUT_DIR, "kit")
BLEND_DIR = os.path.join(ROOT, "art_source", "blender")
# Where the Beacon relay stands (game pixels); main() reads it from the layout.
RELAY = {"x": 17350, "y": -320}

PPM = 40.0
FY = 2.5  # facade line: building fronts sit this far behind the gameplay plane
CHUNK = 16.0  # metres per mesh chunk, so each mesh only meets nearby lights
TEXEL_M = 0.05  # metres per texture pixel (2 game pixels, like the 2D tiles)
TEXTURES = ("brick", "concrete", "metal", "corrugated", "asphalt", "paving", "kerb", "tunnel_tiles", "slab", "plate",
            "city_megatower", "city_tenement", "city_industrial", "spire_armor",
            "plat_grate", "plat_beam", "plat_awning")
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


def depth_scale(y):
    """Card scale that makes a tile-set pixel 2 game pixels on screen at depth y
    (the camera is 12 m in front of the play plane)."""
    return (12.0 + y) / 12.0


def is_glow(mat):
    return mat == "neon" or mat.startswith("glow_")


def wall_texture(col):
    """Default texture for a building of this colour."""
    if col in (C["brick"], C["brick_dk"]):
        return "tex_brick"
    if col in (C["plaster"], C["plaster_pu"], C["concrete"], C["concrete_dk"]):
        return "tex_concrete"
    if col in (C["teal_grey"], C["steel"], C["steel_dk"]):
        return "tex_metal"
    if col == C["far2"]:
        return "tex_city_megatower"
    if col == C["far"]:
        return "tex_city_industrial"
    return "lit"


def window_pane(x0, x1, deep, z0, z1, col):
    """Which picture suits a lit window this size, or None if it is only a lamp or a strip of light."""
    w, h = x1 - x0, z1 - z0
    if deep > 0.13 or w < 0.6 or h < 0.7 or w > 5.0 or h > 5.5 or max(col) < 0.05:
        return None
    pick = int(abs(x0) * 7.3 + abs(z0) * 3.1)
    if w > h * 1.15:
        name = "pane_shop_%d" % (1 + pick % 2)
    elif h > 1.75:
        name = "pane_hall_%d" % (1 + pick % 3)
    else:
        name = "pane_home_%d" % (1 + pick % 4)
    piece_size(name)
    return name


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

    def hull(self, corners, col, mat="lit", grime=0.08, shade=True, uv_scale=1.0):
        """Six-sided solid from 8 corners: bottom face 0-3, top face 4-7, counter-clockwise from above."""
        cx = sum(c[0] for c in corners) / 8.0
        # A wall drawn finer than 20 pixels to a metre ("density" in pieces.json) keeps its size.
        uv_scale *= (_PIECES or {}).get(mat[4:], {}).get("density", 1) if mat.startswith("tex_") else 1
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
                u, v = box_uv(loop.vert.co, n)
                loop[uv].uv = (u * uv_scale, v * uv_scale)

    def card(self, x0, x1, z0, z1, y, piece, mode="cut", col=WHITE, flip=False, src=None):
        """A painted piece fitted between x0, x1 and z0, z1, facing the camera (-Y),
        or only the part src = (left, top, right, bottom) in art pixels.
        mode: "cut" (lit, alpha cut-out), "glow" (unlit, alpha cut-out) or "tex".
        solid_props.py makes it a solid model, unless it is listed there as flat."""
        w, h = piece_size(piece)
        d = _PIECES[piece].get("density", 1)
        if not solid_props.solid(self, x0, x1, z0, z1, y, piece, mode, col, flip, src or (0.0, 0.0, w, h), d):
            self.quad(x0, x1, z0, z1, y, piece, mode, col, flip, src)

    def quad(self, x0, x1, z0, z1, y, piece, mode="cut", col=WHITE, flip=False, src=None):
        """The flat picture itself."""
        w, h = piece_size(piece)
        mat = f"{mode}_{piece}"
        bm = self._bm((x0 + x1) / 2, mat)
        cl = bm.loops.layers.color["Col"]
        uv = bm.loops.layers.uv["UVMap"]
        vs = [bm.verts.new(c) for c in ((x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1))]
        f = bm.faces.new(vs)
        u0, v0, u1, v1 = src or (0.0, 0.0, w, h)
        if flip:
            u0, u1 = u1, u0
        # "density": 2 in pieces.json is art drawn at two pixels per wall pixel.
        d = _PIECES[piece].get("density", 1)
        for loop, (u, v) in zip(f.loops, ((u0, v1), (u1, v1), (u1, v0), (u0, v0))):
            ao = self._ao(loop.vert.co.z) if mode != "glow" else 1.0
            loop[cl] = (col[0] * ao, col[1] * ao, col[2] * ao, 1.0)
            loop[uv].uv = (u * d, v * d)

    def box(self, x0, x1, y0, y1, z0, z1, col, mat="lit", grime=0.08, uv_scale=1.0, pane=None):
        """`pane` names the picture behind a lit window (tools/make_window_panes.py). Any flat
        light as big as a window gets one by itself; pane="" keeps it plain."""
        x0, x1 = min(x0, x1), max(x0, x1)
        y0, y1 = min(y0, y1), max(y0, y1)
        z0, z1 = min(z0, z1), max(z0, z1)
        if mat == "neon":
            pane = window_pane(x0, x1, y1 - y0, z0, z1, col) if pane is None else pane
            if pane:
                self.quad(x0, x1, z0, z1, y0, pane, "glow", tuple(c * min(1.5, 1.0 / max(col)) for c in col))
                return
        self.hull([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
                   (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], col, mat, grime, uv_scale=uv_scale)

    def taper(self, cx, cy, z0, z1, w0, d0, w1, d1, col, mat="lit", uv_scale=1.0):
        self.hull([(cx - w0, cy - d0, z0), (cx + w0, cy - d0, z0), (cx + w0, cy + d0, z0), (cx - w0, cy + d0, z0),
                   (cx - w1, cy - d1, z1), (cx + w1, cy - d1, z1), (cx + w1, cy + d1, z1), (cx - w1, cy + d1, z1)],
                  col, mat, uv_scale=uv_scale)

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
                if mat.startswith("tex_"):
                    u, v = box_uv(loop.vert.co, f.normal)
                    loop[bm.loops.layers.uv["UVMap"]].uv = (u, v)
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
            # The pieces above write v downward, like the pictures. The glTF
            # exporter turns v over, so turn it first or every picture lands upside down.
            uv = bm.loops.layers.uv["UVMap"]
            for face in bm.faces:
                for loop in face.loops:
                    loop[uv].uv.y = 1.0 - loop[uv].uv.y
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
            # Godot turns a "." in a name into "_", so 4.5 is written "4p5".
            em = bpy.data.objects.new(f"lamp_{h}_{r:g}_{e:g}_{i}".replace(".", "p"), None)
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
    tex = tex or wall_texture(col)
    # painted facades hold whole windows, so they need the skyline's density to look full size
    b.box(x0, x1, y, y + depth, base, base + height, col, tex, uv_scale=0.36 if tex.startswith("tex_city_") else 1.0)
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


def rod(b, x0, z0, x1, z1, y, t, col, mat="tex_metal"):
    """A straight bar between two points, facing the camera."""
    dx, dz = x1 - x0, z1 - z0
    n = max((dx * dx + dz * dz) ** 0.5, 0.001)
    px, pz = -dz / n * t / 2, dx / n * t / 2
    p = ((x0 - px, z0 - pz), (x1 - px, z1 - pz), (x1 + px, z1 + pz), (x0 + px, z0 + pz))
    b.hull([(p[0][0], y, p[0][1]), (p[1][0], y, p[1][1]), (p[1][0], y + t, p[1][1]), (p[0][0], y + t, p[0][1]),
            (p[3][0], y, p[3][1]), (p[2][0], y, p[2][1]), (p[2][0], y + t, p[2][1]), (p[3][0], y + t, p[3][1])], col, mat)


def wedge(b, xa, a, xb, z, col, mat="tex_metal"):
    """A solid running left to right from end `a` to end `z`, each given as (y0, y1, z0, z1)."""
    if xa > xb:
        xa, a, xb, z = xb, z, xa, a
    b.hull([(xa, a[0], a[2]), (xb, z[0], z[2]), (xb, z[1], z[2]), (xa, a[1], a[2]),
            (xa, a[0], a[3]), (xb, z[0], z[3]), (xb, z[1], z[3]), (xa, a[1], a[3])], col, mat)


def bulkhead_lamp(b, x, y, z, col):
    """A caged lamp bolted to a wall whose face is at depth y. Only the picture of it: add the light yourself."""
    dk = C["steel_dk"]
    b.box(x - 0.24, x + 0.24, y - 0.05, y + 0.02, z - 0.13, z + 0.13, C["steel"], "tex_metal")
    b.box(x - 0.16, x + 0.16, y - 0.13, y - 0.05, z - 0.07, z + 0.05, tuple(c * 0.75 for c in col), "neon")
    b.box(x - 0.09, x + 0.09, y - 0.15, y - 0.13, z - 0.04, z + 0.02, tuple(c + (1 - c) * 0.6 for c in col), "neon")
    for bx in (x - 0.17, x - 0.012, x + 0.146):
        b.box(bx, bx + 0.024, y - 0.18, y - 0.05, z - 0.09, z + 0.06, dk)
    b.hull([(x - 0.27, y - 0.24, z + 0.06), (x + 0.27, y - 0.24, z + 0.06), (x + 0.27, y, z + 0.06), (x - 0.27, y, z + 0.06),
            (x - 0.24, y - 0.1, z + 0.14), (x + 0.24, y - 0.1, z + 0.14), (x + 0.24, y, z + 0.14), (x - 0.24, y, z + 0.14)], C["steel"], "tex_metal")


def yard_lamp(b, x, z, y, col, h=3.6):
    """Dock floodlights: a steel beam on a striped foot, and two square lamps on a crossbar."""
    iron, dark = (0.4, 0.37, 0.4), (0.2, 0.19, 0.23)
    b.box(x - 0.24, x + 0.24, y - 0.16, y + 0.28, z, z + 0.1, dark, "tex_metal")
    for k in range(5):  # black and yellow bands where trucks would hit it
        b.box(x - 0.13, x + 0.13, y - 0.07, y + 0.19, z + 0.1 + k * 0.17, z + 0.27 + k * 0.17, (0.74, 0.53, 0.14) if k % 2 == 0 else (0.1, 0.09, 0.11))
    for s in (-1, 1):  # the beam: two flanges and a dark web between them
        b.box(x + s * 0.085 - 0.03, x + s * 0.085 + 0.03, y - 0.04, y + 0.16, z + 0.95, z + h, iron, "tex_metal")
    b.box(x - 0.06, x + 0.06, y + 0.04, y + 0.08, z + 0.95, z + h, dark, "tex_metal")
    b.box(x - 0.16, x + 0.16, y - 0.12, y + 0.0, z + 1.25, z + 1.75, iron, "tex_metal")  # switch box
    b.box(x + 0.05, x + 0.1, y - 0.14, y - 0.12, z + 1.58, z + 1.64, tuple(c * 0.8 for c in col), "neon")
    b.box(x - 0.78, x + 0.78, y - 0.03, y + 0.09, z + h - 0.12, z + h, iron, "tex_metal")
    for s in (-1, 1):
        rod(b, x + s * 0.1, z + h - 0.6, x + s * 0.48, z + h - 0.12, y, 0.05, iron)
        lx, lz = x + s * 0.5, z + h + 0.02
        b.box(lx - 0.27, lx + 0.27, y - 0.16, y + 0.1, lz, lz + 0.42, dark, "tex_metal")
        b.box(lx - 0.22, lx + 0.22, y - 0.18, y - 0.16, lz + 0.05, lz + 0.35, tuple(c * 0.8 for c in col), "neon")
        b.box(lx - 0.14, lx + 0.14, y - 0.2, y - 0.18, lz + 0.11, lz + 0.29, tuple(c + (1 - c) * 0.5 for c in col), "neon")
        for bx in (lx - 0.09, lx + 0.065):  # guard bars
            b.box(bx, bx + 0.025, y - 0.23, y - 0.2, lz + 0.03, lz + 0.37, dark)
        b.hull([(lx - 0.3, y - 0.36, lz + 0.36), (lx + 0.3, y - 0.36, lz + 0.36), (lx + 0.3, y + 0.1, lz + 0.42), (lx - 0.3, y + 0.1, lz + 0.42),
                (lx - 0.3, y - 0.36, lz + 0.39), (lx + 0.3, y - 0.36, lz + 0.39), (lx + 0.3, y + 0.1, lz + 0.48), (lx - 0.3, y + 0.1, lz + 0.48)], iron, "tex_metal")


def blade_lamp(b, x, z, y, col, h=4.0, side=1, trim=(0.13, 0.83, 0.93)):
    """The rich part of town: a black fin with a line of light in it, a long thin lamp, and a camera."""
    black, edge = (0.15, 0.15, 0.22), (0.34, 0.34, 0.46)
    b.box(x - 0.2, x + 0.2, y - 0.16, y + 0.3, z, z + 0.07, edge, "tex_metal")
    lean = 0.12 * side
    b.hull([(x - 0.12, y - 0.08, z + 0.07), (x + 0.12, y - 0.08, z + 0.07), (x + 0.12, y + 0.2, z + 0.07), (x - 0.12, y + 0.2, z + 0.07),
            (x - 0.05 - lean, y - 0.04, z + h), (x + 0.05 - lean, y - 0.04, z + h), (x + 0.05 - lean, y + 0.12, z + h), (x - 0.05 - lean, y + 0.12, z + h)], black, "tex_metal")
    rod(b, x - lean * 0.2, z + 0.75, x - lean * 0.58, z + 2.3, y - 0.12, 0.035, tuple(c * 0.75 for c in trim), "neon")
    # the head: a wedge that thins to a point, lit along its underside
    ax, tip, az = x - lean - 0.3 * side, x + 1.25 * side, z + h
    wedge(b, ax, (y - 0.12, y + 0.2, az - 0.02, az + 0.1), tip, (y - 0.08, y + 0.14, az + 0.2, az + 0.24), edge)
    slope = 0.22 / abs(tip - ax)
    lit0, lit1 = abs(x + 0.2 * side - ax), abs(tip - 0.06 * side - ax)
    p0, p1 = (ax + lit0 * side, az - 0.05 + lit0 * slope), (ax + lit1 * side, az - 0.05 + lit1 * slope)
    rod(b, p0[0], p0[1], p1[0], p1[1], y - 0.1, 0.07, tuple(c + (1 - c) * 0.35 for c in col), "neon")
    cx = x - lean * 0.8 + 0.14 * side
    b.box(cx - 0.07, cx + 0.07, y - 0.12, y + 0.04, z + h - 0.62, z + h - 0.48, edge, "tex_metal")  # it watches
    b.box(cx - 0.025, cx + 0.025, y - 0.14, y - 0.12, z + h - 0.575, z + h - 0.525, (0.9, 0.2, 0.25), "neon")


def ward_lamp(b, x, z, y, col, h=3.9, side=1):
    """A sealed ward's street lamp: a dented steel pole, one flat lamp, and the speaker and box bolted on later."""
    steel, dark = (0.72, 0.78, 0.8), (0.42, 0.46, 0.52)
    b.box(x - 0.2, x + 0.2, y - 0.14, y + 0.24, z, z + 0.14, (0.4, 0.42, 0.44), "tex_concrete")
    b.taper(x, y + 0.05, z + 0.14, z + 1.0, 0.1, 0.1, 0.085, 0.085, dark, "tex_metal")
    b.taper(x, y + 0.05, z + 1.0, z + h, 0.075, 0.075, 0.05, 0.05, steel, "tex_metal")
    for bz in (1.0, 2.62, 3.1):
        b.box(x - 0.1, x + 0.1, y - 0.05, y + 0.15, z + bz, z + bz + 0.06, dark, "tex_metal")
    b.box(x - 0.17, x + 0.17, y - 0.2, y - 0.03, z + 1.3, z + 1.85, (0.8, 0.82, 0.74), "tex_metal")  # the box
    b.box(x - 0.12, x + 0.12, y - 0.215, y - 0.2, z + 1.36, z + 1.56, dark)
    b.box(x + 0.05, x + 0.11, y - 0.22, y - 0.2, z + 1.7, z + 1.76, tuple(c * 0.8 for c in col), "neon")
    rod(b, x - 0.06 * side, z + 1.85, x - 0.09 * side, z + 2.62, y - 0.08, 0.03, dark)  # its cable
    sx, sz = x - 0.12 * side, z + 2.88  # a horn speaker, pointing the other way
    b.box(min(sx, sx - 0.14 * side), max(sx, sx - 0.14 * side), y - 0.06, y + 0.12, sz - 0.08, sz + 0.08, dark, "tex_metal")
    m = sx - 0.42 * side
    wedge(b, sx - 0.14 * side, (y - 0.03, y + 0.09, sz - 0.06, sz + 0.06), m, (y - 0.16, y + 0.2, sz - 0.2, sz + 0.14), steel)
    # the arm and its flat head
    rod(b, x, z + h - 0.05, x + 0.55 * side, z + h + 0.14, y, 0.07, steel)
    hx0, hx1 = sorted((x + 0.42 * side, x + 1.18 * side))
    b.box(hx0, hx1, y - 0.14, y + 0.2, z + h + 0.08, z + h + 0.2, dark, "tex_metal")
    b.box(hx0 + 0.07, hx1 - 0.07, y - 0.15, y + 0.12, z + h + 0.02, z + h + 0.08, tuple(c + (1 - c) * 0.3 for c in col), "neon")


def paper_lantern(b, x, y, z, col, r=0.2, h=0.5):
    """A paper lantern hanging from z, `r` metres to each side (picture: tools/make_window_panes.py)."""
    b.quad(x - r, x + r, z - h, z, y, "pane_lantern", "glow", tuple(c * min(1.4, 1.0 / max(col)) for c in col))


def neon_sign(b, x, z, w, h, col, y=FY, glow=True, piece=None):
    """A lit box sign w wide and h tall. `piece` is the picture on its face, from
    tools/make_street_signs.py, drawn w by h. Without one it is a plain light."""
    b.box(x - 0.1, x + 0.1, y - 0.6, y, z + h / 2 - 0.1, z + h / 2 + 0.1, C["steel_dk"])
    b.box(x - w / 2, x + w / 2, y - 0.75, y - 0.55, z, z + h, C["black"])
    if piece:
        b.quad(x - w / 2, x + w / 2, z, z + h, y - 0.77, piece, "glow")
    else:
        b.box(x - w / 2 + 0.08, x + w / 2 - 0.08, y - 0.8, y - 0.74, z + 0.08, z + h - 0.08, C[col], "neon")
    if glow:
        b.lamp(x, y - 1.6, z + h / 2, "".join(f"{int(c * 255):02x}" for c in C[col]), 7.0, 1.2)


def floodlight_head(b, x, y, z):
    """Two lamps in a dark housing, on top of a pole."""
    b.box(x - 0.62, x + 0.62, y - 0.42, y, z - 0.08, z + 0.5, C["steel_dk"], "tex_metal")
    for dx in (-0.3, 0.3):
        b.box(x + dx - 0.2, x + dx + 0.2, y - 0.46, y - 0.4, z + 0.04, z + 0.38, tuple(c * 0.8 for c in C["n_white"]), "neon")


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


# Where each side of the mag-van is on its picture, mag_van.png (800 x 450; tools/make_mag_van_texture.py
# draws it). name: left, top, pixels to a metre, then the metre at the left edge and at the top edge.
VAN_VIEWS = {
    "side": (16, 16, 80.0, -0.30, 2.25), "top": (16, 222, 80.0, -0.30, 1.10),
    "front": (450, 16, 80.0, -1.10, 2.25), "rear": (450, 222, 80.0, -1.10, 2.25),
    "turret_side": (640, 20, 140.0, -0.50, 0.55), "turret_front": (640, 118, 140.0, -0.36, 0.55),
    "turret_top": (640, 216, 140.0, -0.50, 0.36), "barrel": (640, 340, 140.0, -1.08, 0.09),
}


def van_uv(co, n, part="body"):
    """Texture pixel for a point of the van: the picture is thrown straight onto it from
    the side its surface faces, so what is painted lines up from one piece to the next."""
    if part == "barrel":
        view, across, up = "barrel", co.x, co.z if abs(n.z) < 0.5 else co.y
    elif n.x < -0.4 or n.x > 0.9:
        view, across, up = ("front", -co.y, co.z) if n.x < 0 else ("rear", co.y, co.z)
    elif abs(n.z) > abs(n.y):
        view, across, up = "top", co.x, co.y
    else:
        view, across, up = "side", co.x, co.z
    if part == "turret":
        view = {"rear": "turret_front"}.get(view, f"turret_{view}")
    left, top, scale, first, highest = VAN_VIEWS[view]
    return left + (across - first) * scale, top + (highest - up) * scale


def paint_van(b, part="body", picture="mag_van"):
    """Swap every plain surface in b for the van's own picture. Lights stay lights, and so
    does anything too high for the picture (the aerial). Only for a van standing at 0, 0."""
    done = b._bm(0.0, f"cut_{picture}")
    for key, bm in list(b.meshes.items()):
        if is_glow(key[1]) or bm is done:
            continue
        uv, cl = done.loops.layers.uv["UVMap"], done.loops.layers.color["Col"]
        painted = [f for f in bm.faces if max(v.co.z for v in f.verts) < 2.3]
        for face in painted:
            face.normal_update()
            n = face.normal
            k = 1.0 if n.z > 0.5 else (0.45 if n.z < -0.5 else 0.92)
            new = done.faces.new([done.verts.new(v.co) for v in face.verts])
            for loop in new.loops:
                loop[uv].uv = van_uv(loop.vert.co, n, part)
                loop[cl] = (k, k, k, 1.0)
        bmesh.ops.delete(bm, geom=painted, context="FACES")
        if not bm.faces:
            bm.free()
            del b.meshes[key]


def painted_van(b, wrecked):
    mag_van(b, 0.0, 4.5, 0.0, 1.75, wrecked=wrecked, turret=False)
    paint_van(b, picture="mag_van_wreck" if wrecked else "mag_van")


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
            for y in (ya - 0.04, yb + 0.02):  # emitter ring, seen from either side
                b.box(px - 0.36, px + 0.36, y, y + 0.02, pz0 + 0.03, pz0 + 0.1, glow, gmat)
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
    for y in (-1.03, 1.0):  # Archon trim
        b.box(cx0 + 0.1, x1 - 0.25, y, y + 0.03, zb + 0.5, zb + 0.58, C["n_violet"] if live else C["black"], "neon" if live else "lit")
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
    for y in (-1.02, 0.99):
        b.box(x0 + 0.3, x0 + 1.3, y, y + 0.03, zb + 0.55, zb + 0.6, C["n_cyan"] if live else C["steel_dk"], "neon" if live else "lit")
    # ram plough (its hazard stripes are painted on), headlights above it
    b.hull([(x0 + 0.05, -1.0, zb - 0.12), (x0 + 0.3, -1.0, zb - 0.12), (x0 + 0.3, 1.0, zb - 0.12), (x0 + 0.05, 1.0, zb - 0.12),
            (x0 - 0.2, -1.0, zb + 0.32), (x0 + 0.1, -1.0, zb + 0.32), (x0 + 0.1, 1.0, zb + 0.32), (x0 - 0.2, 1.0, zb + 0.32)],
           C["hazard_k"], "lit")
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
    for y in (-0.36, 0.34):
        b.box(-0.1, 0.3, y, y + 0.02, 0.18, 0.26, C["n_red"], "neon")  # sensor strip
    b.box(0.2, 0.45, -0.3, 0.3, 0.45, 0.55, C["steel_dk"])  # ammo hump
    paint_van(b, "turret")


def mag_van_barrel(b):
    """Boss van turret barrel, from the origin out along -x."""
    b.box(-1.0, 0.0, -0.06, 0.06, -0.06, 0.06, C["black"])
    b.box(-1.08, -0.98, -0.09, 0.09, -0.09, 0.09, C["steel_dk"])  # muzzle brake
    paint_van(b, "barrel")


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
    spire_tint = (0.34, 0.30, 0.44)
    b.taper(x, y, base, base + height * 0.55, w0, w0, w0 * 0.52, w0 * 0.52, spire_tint, "tex_spire_armor", uv_scale=0.18)
    b.taper(x, y, base + height * 0.55, base + height, w0 * 0.52, w0 * 0.52, 0.85, 0.85, spire_tint, "tex_spire_armor", uv_scale=0.22)
    # Flanking monolithic buttress fins for silhouette depth
    for sx in (-1.0, 1.0):
        b.taper(x + sx * w0 * 0.82, y + 1.5, base, base + height * 0.42, w0 * 0.28, w0 * 0.35, 0.5, 0.8,
                (0.28, 0.25, 0.38), "tex_spire_armor", uv_scale=0.2)
    for i in range(14):  # violet seams climbing the needle
        z = base + 12 + i * height * 0.065
        w = w0 - (w0 - 1.0) * min(1.0, (z - base) / height) + 0.2
        b.box(x - w, x + w, y - w - 0.3, y - w, z, z + 0.6, C["n_violet"], "neon")
    b.box(x - 0.45, x + 0.45, y - 1.2, y - 0.4, base + height, base + height + 16, C["n_violet"], "neon")


def skyline(b, x0, x1, y0, y1, hmin, hmax, col, seed, gap=None, uv_scale=0.24,
            tex_pool=("tex_city_megatower", "tex_city_tenement", "tex_city_industrial"), signs=False):
    r = random.Random(seed)
    sign_pieces = ("sign_cyan_pink", "sign_kanji_orange", "sign_vent_pink", "sign_neon_red_cyan")
    prev_x1, prev_h, prev_y = None, 0.0, y0
    x = x0
    while x < x1:
        w = r.uniform(9, 22)
        if gap and x + w > gap[0] and x < gap[1]:  # keep the Spire in view
            x = gap[1]
            prev_x1 = None
            continue
        h = r.uniform(hmin, hmax)
        y = r.uniform(y0, y1)
        depth = r.uniform(8.0, 14.0)
        tex = r.choice(tex_pool)
        # Boost vertex tint slightly so ps1_lit texture_gain renders rich facade detail through night fog
        tcol = (min(0.52, col[0] * 1.45), min(0.50, col[1] * 1.45), min(0.62, col[2] * 1.45))
        b.box(x, x + w, y, y + depth, -14, h, tcol, tex, grime=0.05, uv_scale=uv_scale)
        # Cornice ledge and stepped architectural crown / setback tower
        b.box(x - 0.25, x + w + 0.25, y - 0.25, y + depth, h, h + 0.45, C["concrete_dk"], "tex_concrete", uv_scale=uv_scale * 1.5)
        crown_roll = r.random()
        top_z = h + 0.45
        if crown_roll < 0.48:
            inset = r.uniform(1.4, max(1.8, w * 0.24))
            ch = r.uniform(4.5, 12.0)
            if x + w - inset > x + inset + 2.0:
                b.box(x + inset, x + w - inset, y + 0.6, y + depth - 0.6, top_z, top_z + ch,
                      tcol, tex, grime=0.04, uv_scale=uv_scale * 1.1)
                top_z += ch
        elif crown_roll < 0.78:
            ch = r.uniform(3.5, 8.0)
            b.taper(x + w * 0.5, y + depth * 0.45, top_z, top_z + ch,
                    w * 0.46, depth * 0.4, w * 0.2, depth * 0.2, tcol, "tex_spire_armor", uv_scale=uv_scale)
            top_z += ch
        # Vertical structural pilaster ribs on tall megatowers for 3D parallax relief
        if w >= 13.0 and r.random() < 0.65:
            for rx in (x + 0.4, x + w * 0.5 - 0.35, x + w - 1.1):
                b.box(rx, rx + 0.7, y - 0.35, y, -10, h, C["steel_dk"], "tex_metal", uv_scale=uv_scale * 1.5)
        # Emissive accent windows & mechanical sky-bands
        if r.random() < 0.55:
            bz = r.uniform(max(4.0, h * 0.45), max(6.0, h - 3.0))
            band_col = C[r.choice(("n_cyan", "n_orange", "n_violet", "n_pink"))]
            b.box(x + 0.6, x + w - 0.6, y - 0.12, y, bz, bz + 0.32, tuple(c * 0.75 for c in band_col), "neon")
        for _ in range(int(w * h / 42)):
            wx = r.uniform(x + 1.0, x + w - 1.6)
            wz = r.uniform(2.0, max(3.5, h - 2.5))
            if r.random() < 0.42:
                wcol = C[r.choice(("n_window", "n_window_c", "n_violet"))]
                b.box(wx, wx + 0.85, y - 0.08, y, wz, wz + 1.05, tuple(c * 0.8 for c in wcol), "neon")
        # Glowing vertical holographic billboard cards on mid/near cityscape towers
        if signs and h > 16.0 and r.random() < 0.45:
            sp = r.choice(sign_pieces)
            sw, sh = piece_size(sp)
            sc = r.uniform(2.2, 3.6)
            W, H = sw * TEXEL_M * sc, sh * TEXEL_M * sc
            sx = x + (0.6 if r.random() < 0.5 else w - W - 0.6)
            sz = r.uniform(max(4.0, h * 0.35), max(6.0, h - H - 2.0))
            b.card(sx, sx + W, sz, sz + H, y - 0.25, sp, "glow")
        # Elevated transit skybridges connecting neighbouring towers
        if prev_x1 is not None and (x - prev_x1) < 7.5 and min(h, prev_h) > 16.0 and r.random() < 0.4:
            bz = r.uniform(10.0, min(h, prev_h) - 3.5)
            by = (y + prev_y) * 0.5 + 1.5
            b.box(prev_x1 - 0.4, x + 0.4, by, by + 2.2, bz, bz + 1.1, C["steel_dk"], "tex_metal", uv_scale=uv_scale * 1.5)
            b.box(prev_x1 - 0.2, x + 0.2, by - 0.08, by, bz + 0.4, bz + 0.58, C["n_cyan"], "neon")
        # Rooftop spire masts & aviation beacons
        if r.random() < 0.45:
            mh = r.uniform(4.0, 9.0)
            b.box(x + w / 2 - 0.18, x + w / 2 + 0.18, y + 3.5, y + 3.9, top_z, top_z + mh, C["steel_dk"])
            b.box(x + w / 2 - 0.32, x + w / 2 + 0.32, y + 3.35, y + 4.05, top_z + mh, top_z + mh + 0.55, C["n_red"], "neon")
        prev_x1, prev_h, prev_y = x + w, h, y
        x += w + r.uniform(1.5, 6.5)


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
    ref_props.barrel_tank(b, x, z, y, 5.0, QUIET)


def plain_tank(b, x, z, y=3.0):
    """An ordinary city water tank, for wards without one of their own."""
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
DETAILED_KINDS = {"street", "plinth", "bench", "awning", "ac", "balcony", "skybridge", "dumpster", "wall", "transformer", "crate",
                  "catwalk", "step", "tunnel_floor", "ceiling", "van", "rooftop", "interior"}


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
        b.box(x0, x1, -1.5, 6.0, z0, z1, C["concrete_dk"], "tex_concrete")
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
        b.box(x0, x1, -1.5, 7.0, z0, z1, C["plaster_pu"], "tex_city_tenement")
        windows(b, x0 + 0.5, x1, z0, z1 - 0.5, -1.5, 0.3)
        b.box(x0, x1, -1.5, -1.2, z1, z1 + 0.4, C["concrete_dk"])  # low parapet at the front
        b.box(x0, x1, 6.7, 7.0, z1, z1 + 1.0, C["concrete_dk"])
    else:
        b.box(x0, x1, -1.0, 1.0, z0, z1, C["concrete"])


# ---------------------------------------------------------------- set dressing per zone

SF = 0.6  # Noodle Street shopfront line: the street-level walls sit just behind the play plane


def dress_street(b):
    """Noodle Street, Market Row and Cinder Back-Alleys (x 0 to 115 m), in
    textured 32-bit-style 3D built from Robb's tile set: kerb, pavement,
    shopfronts, noodle shop, stalls, tenements, back-alley courts, lamps and
    signs. Climbable awnings, AC units, balconies and skybridges come directly
    from layout.json via detailed_solid so they always line up with collision."""
    b.ao_ground = 0.0
    street3d(b, -4.0, 115.2)
    # the building corner the hero starts against
    b.box(-3.0, 0.0, -1.2, SF, 0.0, 16.0, C["brick"], "tex_brick")
    b.box(-3.1, 0.1, -1.4, SF, 16.0, 16.4, C["concrete_dk"], "tex_concrete")
    # Noodle Street & Market Row tenements (0 to 70 m)
    tenement(b, -1.6, 8.0, 14.0, C["brick"], "tex_brick", lit=0.4)
    tenement(b, 8.0, 15.5, 12.0, C["brick_dk"], "tex_brick", lit=0.45)
    tenement(b, 15.5, 22.6, 18.0, C["plaster_pu"], "tex_concrete", lit=0.3)
    tenement(b, 24.2, 31.0, 16.0, C["teal_grey"], "tex_metal", lit=0.3)
    tenement(b, 31.0, 39.2, 20.0, C["plaster"], "tex_concrete", lit=0.35)
    tenement(b, 39.2, 47.4, 15.0, C["brick"], "tex_brick", lit=0.38)
    tenement(b, 47.4, 55.6, 19.0, C["plaster_pu"], "tex_concrete", lit=0.32)
    tenement(b, 57.2, 64.5, 16.0, C["brick_dk"], "tex_brick", lit=0.35)
    tenement(b, 64.5, 70.2, 21.0, C["teal_grey"], "tex_metal", lit=0.28)
    # Cinder Back-Alleys industrial tenements (70 to 115 m)
    tenement(b, 71.8, 79.0, 17.0, C["brick_dk"], "tex_brick", lit=0.22)
    tenement(b, 79.0, 87.5, 15.0, C["plaster"], "tex_concrete", lit=0.2)
    tenement(b, 87.5, 95.5, 19.0, C["teal_grey"], "tex_metal", lit=0.24)
    tenement(b, 95.5, 104.5, 16.0, C["brick_dk"], "tex_brick", lit=0.18)
    tenement(b, 104.5, 114.6, 18.0, C["plaster_pu"], "tex_concrete", lit=0.22)

    # narrow side alleys cut between tenements
    for ax0, ax1, s_piece, s_hex in ((22.6, 24.2, "sign_cyan_pink", "3ff0ff"),
                                     (55.6, 57.2, "sign_vent_pink", "ff5cb8"),
                                     (70.2, 71.8, "sign_kanji_orange", "ff7a2e")):
        b.box(ax0, ax1, 6.0, 7.0, 0.0, 12.0, C["brick_dk"], "tex_brick")
        b.box(ax0, ax0 + 0.1, SF, 6.0, 0.0, 12.0, C["plaster_pu"], "tex_concrete")
        b.box(ax1 - 0.1, ax1, SF, 6.0, 0.0, 12.0, C["teal_grey"], "tex_metal")
        b.box(ax0, ax1, SF, 6.0, -0.02, 0.0, C["sidewalk"], "tex_paving")
        sign(b, s_piece, (ax0 + ax1) / 2, 2.4, 5.94, s_hex)
        prop_card(b, "trash_can", ax0 + 0.4, y=4.6, scale=1.0, back=C["steel_dk"])
        prop_card(b, "crates", ax1 - 0.5, y=5.2, scale=1.0)

    # ground-floor shopfronts and market bays
    shutter_bays(b, 0.2, 8.0, ("shutter_1", "shutter_2", "shutter_4"))
    b.box(8.0, 9.5, SF - 0.12, SF, 0.0, 2.9, C["concrete_dk"], "tex_concrete")
    noodle_shop(b, 9.5, 15.5)
    shutter_bays(b, 15.5, 22.6, ("shutter_3", "shutter_4", "shutter_1"))
    shutter_bays(b, 24.2, 31.0, ("shutter_2", "shutter_1", "shutter_3"))
    shutter_bays(b, 31.0, 39.2, ("shutter_4", "shutter_2", "shutter_1"))
    shutter_bays(b, 39.2, 47.4, ("shutter_1", "shutter_3", "shutter_2"))
    shutter_bays(b, 47.4, 55.6, ("shutter_4", "shutter_1", "shutter_3"))
    shutter_bays(b, 57.2, 70.2, ("shutter_2", "shutter_4", "shutter_1"))
    # back-alley service doors, vents and shutters (leave 79..86.5 m clear for the courier vault)
    shutter_bays(b, 71.8, 78.6, ("shutter_3", "shutter_4"))
    shutter_bays(b, 87.2, 95.5, ("shutter_4", "shutter_2"))
    shutter_bays(b, 95.5, 114.4, ("shutter_1", "shutter_4", "shutter_3"))

    # back-alley courier stash interior (x 79.0 to 86.5 m = 3160 to 3460 px)
    b.box(79.0, 86.5, 1.4, 2.2, 0.0, 3.3, C["brick_dk"], "tex_brick")
    card_at(b, "neon_circuit", 83.2, 0.8, 1.35, scale=1.0, mode="glow")
    b.lamp(83.2, 0.5, 1.3, "ffb060", 5.5, 1.3)

    # glowing neon signs & lanterns across street, market and back-alleys
    for piece, cx, zb, col_hex, sc in (
        ("sign_kanji_orange", 3.3, 3.5, "ff7a2e", 1.0),
        ("sign_neon_red_cyan", 12.5, 3.45, "ff4a58", 1.0),
        ("lanterns", 21.0, 3.35, "ff9a50", 1.0),
        ("sign_vent_pink", 25.6, 3.1, "ff5cb8", 1.0),
        ("neon_frame", 28.6, 3.5, "6fe8ff", 1.0),
        ("sign_neon_orange", 36.2, 3.1, "ff8a3a", 1.0),
        ("lanterns", 43.8, 3.35, "ff9a50", 1.0),
        ("sign_cyan_pink", 49.5, 3.6, "3ff0ff", 1.0),
        ("sign_kanji_orange", 60.5, 3.5, "ff7a2e", 1.0),
        ("neon_frame", 67.2, 3.6, "6fe8ff", 1.0),
        ("sign_neon_red_cyan", 75.4, 3.4, "ff4a58", 1.0),
        ("sign_vent_pink", 90.8, 3.1, "ff5cb8", 1.0),
        ("sign_neon_orange", 101.0, 3.1, "ff8a3a", 1.0),
        ("sign_cyan_pink", 109.5, 3.5, "3ff0ff", 1.0),
    ):
        sign(b, piece, cx, zb, SF - 0.06 if piece != "lanterns" else SF - 0.3, col_hex, scale=sc)

    for piece, x, z in (("junction_a", 7.2, 3.4), ("junction_b", 31.9, 3.5), ("ac_2", 5.2, 7.4),
                        ("ac_3", 19.2, 9.4), ("ac_4", 34.0, 10.4), ("ac_2", 26.8, 10.4),
                        ("ac_3", 45.0, 8.8), ("junction_a", 53.0, 3.5), ("ac_4", 62.0, 9.6),
                        ("duct", 76.5, 6.8), ("pipe_fan", 84.0, 6.2), ("duct", 98.5, 7.2),
                        ("vent_grille", 106.0, 5.4)):
        if piece.startswith("ac_"):
            ref_props.caged_ac(b, x, SF, z, 1.3, QUIET)
        else:
            decal(b, piece, x, z, SF - 0.06)
    for px_pipe in (27.6, 51.5, 82.5, 104.0):
        decal(b, "pipes", px_pipe, 11.5, SF - 0.05)

    # ladders linking fire escapes
    strip(b, "ladder_long", 16.4 - 0.5, 16.4 + 0.5, 1.9, 4.65, 0.2)
    strip(b, "ladder_long", 19.7 - 0.5, 19.7 + 0.5, 3.5, 5.9, 0.2)
    strip(b, "ladder_long", 54.8 - 0.5, 54.8 + 0.5, 2.5, 4.9, 0.2)

    # street props, market stalls and ambush courtyard beacons
    for tx in (7.5, 58.6, 93.0):
        prop_card(b, "trash_can", tx, back=C["steel_dk"])
    for sx, sp in ((28.8, "stall_a"), (60.2, "stall_a")):
        prop_card(b, sp, sx, y=-0.1, back=C["wood"], depth=0.5)
    for cx_cr in (31.0, 66.5):
        prop_card(b, "crates", cx_cr)
    for bx in (95.5, 111.5):  # back-alley ambush perimeter warning lamps
        card_at(b, "red_lamps", bx, 2.8, SF - 0.08, scale=1.0, mode="glow")
        b.lamp(bx, -0.4, 2.8, "ff3b3b", 5.5, 1.0)

    # What people here made and mended themselves: one small group, then an empty stretch.
    # Keep it that way. The things a hero can stand on have to be what you notice first.
    ref_props.door_bench(b, 98.6, -0.22, 0.0, 2.0, QUIET)
    ref_props.vending(b, 42.6, -0.3, col=QUIET)
    ref_props.power_box(b, 103.0, 0.0, col=QUIET)
    ref_props.plank_barrier(b, 110.6, 0.1, col=QUIET)
    for x in (4.25, 24.8, 61.5, 89.6):
        street_lamp3d(b, x)
    for x in (34.4, 39.6, 75.0, 107.0):  # their light alone, so the hero stays readable
        b.lamp(x + 0.55, -0.75, 2.8, "ffb95e", 7.0, 1.0)  # not the street lamp colour: that draws a cone
    b.lamp(12.5, SF + 0.3, 1.6, "ffb070", 6.0, 2.2)  # noodle shop interior
    for wx, wz in ((4.0, 14.0), (44.0, 15.0), (85.0, 15.0)):
        water_tank(b, wx, wz, 4.0)
    b.ao_ground = None

    # second row of tenements and elevated overpass behind the block
    for bx0, bx1, bh, bcol, by in (
        (-2.0, 14.0, 26.0, C["brick_dk"], 14.0),
        (16.0, 30.0, 32.0, C["far"], 16.0),
        (31.0, 48.0, 24.0, C["teal_grey"], 14.0),
        (50.0, 68.0, 30.0, C["brick_dk"], 15.0),
        (70.0, 92.0, 28.0, C["far"], 16.0),
        (94.0, 116.0, 25.0, C["teal_grey"], 14.0),
    ):
        building(b, bx0, bx1, bh, bcol, y=by, ac=False, lit=0.23)
    overpass(b, -4.0, 116.0, 9.0, y=10.0)


def street3d(b, x0, x1, top="tex_paving", back=SF + 0.4):
    """Pavement (hero walks on its top at z 0), a tall kerb, and the wet road in front."""
    b.box(x0, x1, -0.5, back, -0.04, 0.0, C["concrete"], top)
    b.box(x0, x1, -0.5, -0.45, -0.5, 0.0, C["concrete"], "tex_kerb")
    b.box(x0, x1, -9.0, -0.5, -2.0, -0.5, C["sidewalk"], "tex_asphalt")
    # The road is half the picture, so it gets what a road has: a worn double line, drains
    # against the kerb, manholes and patched tar.
    line = tuple(c * 0.55 for c in hexcol("d8a860"))
    for i in range(int(math.floor(x0 / 3.0)), int(math.ceil(x1 / 3.0))):
        a, c = max(x0, i * 3.0), min(x1, i * 3.0 + 2.86 - 0.5 * ((i * 7) % 3 == 0))
        if c - a > 0.2:
            b.box(a, c, -3.02, -2.92, -0.5, -0.492, line, "tex_asphalt")
            b.box(a, c, -2.78, -2.68, -0.5, -0.492, line, "tex_asphalt")
        if i % 4 == 1 and x0 + 1 < i * 3.0 < x1 - 2:
            for k in range(6):
                b.box(i * 3.0 + k * 0.16, i * 3.0 + k * 0.16 + 0.08, -0.95, -0.56, -0.5, -0.488, C["black"])
        if i % 6 == 3 and x0 + 1 < i * 3.0 < x1 - 2:
            b.cyl((i * 3.0 + 1.0, -1.95, -0.496), 0.42, 0.016, "z", tuple(c * 1.3 for c in C["steel_dk"]), 12, "tex_metal")
            b.cyl((i * 3.0 + 1.0, -1.95, -0.49), 0.34, 0.016, "z", C["steel_dk"], 12, "tex_plate")
        if i % 5 == 2 and x0 + 1 < i * 3.0 < x1 - 4:
            b.box(i * 3.0, i * 3.0 + 2.2, -2.5, -1.3, -0.5, -0.494, tuple(c * 0.6 for c in C["sidewalk"]), "tex_asphalt")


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
                    b.box(l, r, y - 0.02, y - 0.01, z + hgt * 0.5, z + hgt, tuple(c * 0.4 for c in col), "neon", pane="")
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
    """An open counter in a recess (left & right bays) with the recessed shoji doorway in the middle."""
    depth = 0.9
    b.box(x0, x1, y + depth, y + depth + 0.1, 0.0, 2.6, C["wood"])
    b.card(x0, x0 + 2.0, 0.0, 2.0, y + depth - 0.02, "counter_1", "cut")
    b.card(x0 + 4.0, x0 + 6.0, 0.0, 2.0, y + depth - 0.02, "counter_3", "cut")
    b.box(x0, x1, y, y + depth, 2.0, 2.15, C["wood"])  # soffit
    b.box(x0, x0 + 0.12, y - 0.1, y + depth, 0.0, 2.9, C["concrete_dk"], "tex_concrete")
    b.box(x1 - 0.12, x1, y - 0.1, y + depth, 0.0, 2.9, C["concrete_dk"], "tex_concrete")
    b.box(x0, x1, y - 0.1, y, 2.15, 2.9, C["wood"])  # name board under the lanterns
    b.box(x0 + 1.2, x1 - 1.7, y - 0.12, y - 0.1, 2.02, 2.08, C["n_warm"], "neon")  # strip light, under the awning


def awning3d(b, x0, x1, z, y_front=-0.45, y_wall=SF):
    """32-bit textured striped canvas awning on wall brackets: bright walkable front bar,
    tex_plat_awning sloped canopy, and cut_plat_awning_valance skirt."""
    # Sloped 3D canopy mapped with crisp 32-bit striped canvas texture
    b.hull([(x0, y_front + 0.03, z - 0.05), (x1, y_front + 0.03, z - 0.05),
            (x1, y_wall, z + 0.62), (x0, y_wall, z + 0.62),
            (x0, y_front + 0.03, z), (x1, y_front + 0.03, z),
            (x1, y_wall, z + 0.68), (x0, y_wall, z + 0.68)],
           (0.62, 0.58, 0.55), "tex_plat_awning", grime=0.04)
    # Crisp metallic front support rail right along the walkable edge z
    b.box(x0 - 0.03, x1 + 0.03, y_front - 0.03, y_front + 0.10, z - 0.08, z,
          (0.66, 0.68, 0.74), "tex_plat_grate", grime=0.02)
    tiled_cards(b, "plat_awning_valance", x0, x1, z - 0.52, y_front - 0.04)
    for bx in (x0 + 0.18, x1 - 0.23):  # brackets back to the wall
        b.hull([(bx, y_front + 0.1, z - 0.06), (bx + 0.06, y_front + 0.1, z - 0.06), (bx + 0.06, y_wall, z + 0.85),
                (bx, y_wall, z + 0.85), (bx, y_front + 0.1, z - 0.01), (bx + 0.06, y_front + 0.1, z - 0.01),
                (bx + 0.05, y_wall, z + 0.90), (bx, y_wall, z + 0.90)], C["steel_dk"])


def wall_ac(b, x0, x1, ztop, y_wall=SF, piece="plat_ac"):
    """Wall-mounted 32-bit textured HVAC unit(s) with a bright walkable top grate slab.
    Wide units tile multiple fan bays instead of stretching vertically."""
    span = max(0.9, x1 - x0)
    h_box = 0.82
    z0 = ztop - h_box
    b.box(x0, x1, -0.46, 0.48, z0, ztop - 0.08, (0.54, 0.56, 0.62), "tex_plat_beam", grime=0.04)
    b.box(x0 - 0.04, x1 + 0.04, -0.50, 0.50, ztop - 0.08, ztop, (0.68, 0.72, 0.78), "tex_plat_grate", grime=0.02)
    n_fans = max(1, int(round(span / 1.3)))
    bay_w = span / n_fans
    for i in range(n_fans):
        bx0 = x0 + i * bay_w + 0.05
        bx1 = x0 + (i + 1) * bay_w - 0.05
        ref_props.ac_bay(b, bx0, bx1, z0 + 0.04, ztop - 0.08, -0.49, -0.40)
    for bx in (x0 + 0.18, x1 - 0.26):
        b.box(bx, bx + 0.08, -0.38, y_wall, z0 - 0.08, z0, C["steel_dk"])
        b.hull([(bx, y_wall - 0.08, z0 - 0.65), (bx + 0.08, y_wall - 0.08, z0 - 0.65), (bx + 0.08, y_wall, z0 - 0.65),
                (bx, y_wall, z0 - 0.65), (bx, -0.3, z0 - 0.08), (bx + 0.08, -0.3, z0 - 0.08),
                (bx + 0.08, -0.22, z0 - 0.08), (bx, -0.22, z0 - 0.08)], C["steel_dk"])


def fire_escape(b, x0, x1, z, rail, ladder=None, y_wall=SF, gap=None):
    """32-bit textured iron balcony: thick front deck beam + bright top grate at y=-0.48,
    hazard corner caps, and wrought-iron railing placed BEHIND the hero at y=0.44."""
    b.box(x0, x1, -0.48, y_wall, z - 0.22, z - 0.06, (0.56, 0.48, 0.42), "tex_plat_beam", grime=0.04)
    b.box(x0 - 0.03, x1 + 0.03, -0.52, y_wall, z - 0.06, z, (0.66, 0.62, 0.56), "tex_plat_grate", grime=0.02)
    cap_w = min(0.28, (x1 - x0) * 0.18)
    strip(b, "hazard_edge", x0 - 0.03, x0 - 0.03 + cap_w, z - 0.22, z, -0.53)
    strip(b, "hazard_edge", x1 + 0.03 - cap_w, x1 + 0.03, z - 0.22, z, -0.53)
    # gap = (left, right) leaves the railing open there, in front of a window you can use.
    for r0, r1 in ([(x0 - 0.05, gap[0]), (gap[1], x1 + 0.05)] if gap else [(x0 - 0.05, x1 + 0.05)]):
        tiled_cards(b, "plat_balcony_rail", r0, r1, z - 0.18, 0.44, height=0.95, col=(0.88, 0.84, 0.80))
    for bx in (x0 + 0.28, x1 - 0.36):
        b.hull([(bx, y_wall - 0.06, z - 0.9), (bx + 0.07, y_wall - 0.06, z - 0.9), (bx + 0.07, y_wall, z - 0.9),
                (bx, y_wall, z - 0.9), (bx, -0.42, z - 0.22), (bx + 0.07, -0.42, z - 0.22),
                (bx + 0.07, -0.35, z - 0.22), (bx, -0.35, z - 0.22)], C["rust"])
    if ladder:
        lx, lz0, lz1 = ladder
        strip(b, "ladder_long", lx - 0.5, lx + 0.5, lz0, lz1 + 0.9, 0.35)


def skybridge3d(b, x0, x1, z):
    """Heavy 32-bit textured skybridge deck: bolted gunmetal girder beam, bright grate top,
    rear railing behind the hero, and neon strips underneath."""
    b.box(x0, x1, -0.58, SF, z - 0.38, z - 0.07, (0.56, 0.60, 0.68), "tex_plat_beam", grime=0.03)
    b.box(x0 - 0.04, x1 + 0.04, -0.62, SF, z - 0.07, z, (0.68, 0.72, 0.80), "tex_plat_grate", grime=0.02)
    strip(b, "hazard_edge", x0 - 0.04, x0 + 0.32, z - 0.36, z, -0.63)
    strip(b, "hazard_edge", x1 - 0.32, x1 + 0.04, z - 0.36, z, -0.63)
    names = ("catwalk_1", "catwalk_2", "catwalk_ladder", "catwalk_1", "catwalk_3", "catwalk_2")
    x = x0 - 0.1
    i = 0
    while x < x1 + 0.05:  # railing from end to end, a hair past the deck
        n = names[i % len(names)]
        w, h = piece_size(n)
        W = w * TEXEL_M
        xe = min(x + W, x1 + 0.1)
        b.card(x, xe, z + 0.55 - h * TEXEL_M, z + 0.55, 0.48, n, "cut", col=(0.82, 0.84, 0.90),
               src=(0.0, 0.0, w * (xe - x) / W, h))
        x += W
        i += 1
    x = x0 + 1.5
    while x < x1:
        b.hull([(x, SF - 0.06, z - 1.6), (x + 0.08, SF - 0.06, z - 1.6), (x + 0.08, SF, z - 1.6),
                (x, SF, z - 1.6), (x, -0.5, z - 0.38), (x + 0.08, -0.5, z - 0.38),
                (x + 0.08, -0.44, z - 0.38), (x, -0.44, z - 0.38)], C["steel_dk"])
        x += 3.2
    x = x0 + 2.0
    i = 0
    while x < x1 - 2.5:
        b.box(x, x + 2.2, -0.61, -0.58, z - 0.36, z - 0.28, C["n_pink"] if i % 2 == 0 else C["n_cyan"], "neon")
        x += 4.5
        i += 1


def street_lamp3d(b, x, y=-0.25):
    ref_props.lantern_post(b, x, y, col=QUIET)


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


QUIET = (0.62, 0.60, 0.66)  # scenery is painted darker than what a hero can stand on
REF_PROPS = {
    "trash_can": lambda b, x, y, z: ref_props.dustbin(b, x, y, z, col=QUIET),
    "crates": lambda b, x, y, z: ref_props.crate_stack(b, x, y, z, col=QUIET),
    "stall_a": lambda b, x, y, z: ref_props.food_stall(b, x, y - 0.5, z, col=QUIET),
    "stall_b": lambda b, x, y, z: ref_props.food_stall(b, x, y - 0.5, z, col=(0.56, 0.60, 0.66)),
}


def prop_card(b, piece, cx, y=-0.3, scale=1.0, back=None, depth=0.6, zb=0.0):
    """A street prop. The ones on Robb's reference sheets are models of their own;
    the rest are a tile-set front on a solid body."""
    if piece in REF_PROPS:
        REF_PROPS[piece](b, cx, y, zb)
        return
    w, h = piece_size(piece)
    W, H = w * TEXEL_M * scale, h * TEXEL_M * scale
    b.box(cx - W / 2 + 0.1, cx + W / 2 - 0.1, y + 0.02, y + depth, zb, zb + H * 0.8, back or C["wood"])
    b.card(cx - W / 2, cx + W / 2, zb, zb + H, y, piece, "cut")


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
    b.box(38.6, 76.0, 14.0, 22.0, 0.0, 7.0, C["concrete_dk"], "tex_city_industrial")  # substation hall
    windows(b, 38.6, 76.0, 0.0, 7.0, 14.0, 0.3, ("n_window_c",))
    for fx in (44.0, 58.0, 70.0):  # floodlights
        b.box(fx - 0.1, fx + 0.1, 13.0, 13.2, 0.0, 6.5, C["steel_dk"])
        floodlight_head(b, fx, 13.0, 6.3)
        b.lamp(fx, 9.0, 5.5, "dbe8ff", 14.0, 1.4)
    neon_sign(b, 50.0, 4.5, 3.0, 0.8, "n_red", y=14.0, piece="sign_keep_out")  # ARCHON hazard banner
    observer_drone(b, 60.0, 3.0, 6.5)
    building(b, 30.0, 78.0, 30.0, C["far2"], y=30.0, ac=False, lit=0.2)
    echo_shard(b, 66.0, 0.0, 2.0)


def dress_tunnel(b):
    # tunnel mouth under the overpass, x 75 to 92.5 m
    overpass(b, 70.0, 104.0, 11.0, y=1.5, depth=10.0)
    b.box(75.0, 92.5, 4.0, 6.0, -4.0, 9.6, C["concrete"], "tex_concrete")  # retaining wall
    for i in range(int((92.5 - 75.0) / 3)):
        b.box(75.0 + i * 3, 75.0 + i * 3 + 0.25, 3.8, 4.0, -4.0, 9.6, C["concrete_dk"])
    neon_sign(b, 84.0, 4.0, 2.2, 0.7, "n_orange", y=4.0, piece="sign_exit")
    street_lamp(b, 79.0, 3.3)
    # inside: back wall with ribs, lights, cables, the sealed vault door
    b.box(87.0, 130.0, 4.0, 5.0, -3.75, 2.75, C["concrete_dk"], "tex_tunnel_tiles")
    x = 92.5
    while x < 130.0:
        b.box(x, x + 0.6, 3.6, 4.0, -3.75, 2.75, C["concrete"])
        b.box(x + 2.0, x + 2.5, 3.9, 4.0, -1.2, -0.9, C["n_sodium"], "neon")
        x += 4.0
    for cz in (1.2, 1.5, 1.8):
        b.box(92.5, 130.0, 3.85, 3.95, cz, cz + 0.06, C["black"], grime=0)
    vault_door(b, 101.0, -1.0, 3.8)
    neon_sign(b, 118.0, -0.2, 2.6, 0.6, "n_red", y=3.6, glow=False, piece="sign_danger")
    b.lamp(118.0, 2.6, 0.2, "ff3b3b", 6.0, 1.0)


def dress_shaft_and_exit(b):
    # service shaft, x 129 to 137 m
    b.box(129.0, 137.0, 4.0, 5.0, -3.75, 6.0, C["concrete_dk"], "tex_tunnel_tiles")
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
    neon_sign(b, 156.0, Z(-235) + 1.5, 0.8, 3.0, "n_cyan", y=5.5, piece="sign_relay")
    building(b, 136.0, 170.0, 10.0, C["far2"], y=40.0, ac=False, lit=0.3)


def build_set(layout):
    b = Builder("cinder_ward")
    art_zones = [(X(z["x0"]), X(z["x1"])) for z in layout.get("art_zones", [])]
    for s in layout["solids"]:
        build_solid(b, s, art_zones)
        for z0, z1 in art_zones:
            detailed_solid(b, s, z0, z1)
    build_gates3d(b, layout.get("gates", []))
    build_hazards3d(b, layout.get("hazards", []))
    build_doors3d(b, layout.get("doors", []))
    dress_street(b)
    dress_yard3d(b)
    dress_tunnel3d(b)
    dress_shaft3d(b)
    dress_residential3d(b)
    dress_rooftop3d(b)
    far = Builder("skyline", chunked=False)
    skyline(far, -40.0, 580.0, 28.0, 44.0, 14.0, 36.0, C["plaster_pu"], 11,
            gap=(495.0, 560.0), uv_scale=0.36,
            tex_pool=("tex_city_tenement", "tex_city_industrial"), signs=True)
    skyline(far, -60.0, 640.0, 58.0, 88.0, 22.0, 64.0, C["far"], 3,
            gap=(500.0, 560.0), uv_scale=0.24,
            tex_pool=("tex_city_megatower", "tex_city_tenement", "tex_city_industrial"), signs=True)
    skyline(far, -80.0, 680.0, 118.0, 162.0, 36.0, 116.0, C["far2"], 5,
            gap=(490.0, 570.0), uv_scale=0.16,
            tex_pool=("tex_city_megatower", "tex_city_industrial"), signs=False)
    archon_spire(far, 530.0, 110.0, base=-10.0, height=150.0, w0=6.6)
    return b, far


# ---------------------------------------------------------------- detailed 3D from the tile set
# Inside an art zone every solid is built by detailed_solid instead of the
# blockout builder, and the zone's dress_*3d adds the scenery around it.

TUNNEL_X = (245.0, 343.0)  # tunnel interior (x 9800 to 13720 px): the play plane runs inside it
SHAFT_X = (343.0, 353.0)   # station exit stairwell (x 13720 to 14120 px)
RES_X = (353.0, 429.0)     # residential tenement block (x 14120 to 17160 px)
TOWER_X = (429.0, 440.0)   # vertical tower ascent chimney (x 17160 to 17600 px)
ROOF_SHIFT = 78.0          # rooftops shifted +3120 px (+78 m) from 362 m -> 440 m
ROOF_X = 440.0             # rooftop crossing start (x 17600 px)
ROOF_Z = Z(-560)           # rooftop floor height (14.0 m)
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
        xe = min(x + W, x1)  # cut the last one off, so nothing sticks out past the end
        b.card(x, xe, zb, zb + h * TEXEL_M * k, y, n, mode, col=col, src=(0.0, 0.0, w * (xe - x) / W, h))
        x += W
        i += 1


def strip(b, piece, x0, x1, z0, z1, y, scale=1.0, col=WHITE):
    """Fill x0..x1, z0..z1 with a piece at its own pixel size, repeated sideways
    and downward from the top left corner and cut off at the edges."""
    w, h = piece_size(piece)
    W, H = w * TEXEL_M * scale, h * TEXEL_M * scale
    x = x0
    while x < x1 - 0.001:
        xe = min(x + W, x1)
        z = z1
        while z > z0 + 0.001:
            ze = max(z - H, z0)
            b.card(x, xe, ze, z, y, piece, "cut", col=col,
                   src=(0.0, 0.0, w * (xe - x) / W, h * (z - ze) / H))
            z = ze
        x = xe


def card_at(b, piece, cx, zb, y, scale=1.0, mode="cut", col=WHITE, flip=False, src=None):
    w, h = piece_size(piece) if src is None else (src[2] - src[0], src[3] - src[1])
    W, H = w * TEXEL_M * scale, h * TEXEL_M * scale
    b.card(cx - W / 2, cx + W / 2, zb, zb + H, y, piece, mode, col=col, flip=flip, src=src)
    return W, H


def detailed_solid(b, s, zx0, zx1):
    x0, x1 = X(s["x"]), X(s["x"] + s["w"])
    if x1 <= zx0 or x0 >= zx1:
        return
    z1, z0 = Z(s["y"]), Z(s["y"] + s["h"])
    k = s["kind"]
    b.ao_ground = z1 if k in ("street", "tunnel_floor", "rooftop", "step") else None
    y_wall = 1.55 if x0 >= TOWER_X[0] else (2.4 if x0 >= RES_X[0] else SF)
    if k == "street" and zx0 >= 114.0:  # Noodle Street & Back-Alleys are paved by dress_street
        cx0, cx1 = max(x0, zx0), min(x1, zx1)
        street3d(b, cx0, cx1, top="tex_slab", back=6.0)
    elif k == "awning":
        awning3d(b, x0, x1, z1, y_wall=y_wall)
    elif k == "ac":
        if x0 >= ROOF_X:  # rooftop penthouse HVAC housing
            b.box(x0, x1, -0.65, 2.4, z0, z1 - 0.08, (0.54, 0.58, 0.65), "tex_plat_beam", grime=0.04)
            b.box(x0 - 0.06, x1 + 0.06, -0.70, 2.46, z1 - 0.08, z1, (0.68, 0.72, 0.78), "tex_plat_grate", grime=0.02)
            tiled_cards(b, "vent_grille", x0 + 0.15, x1 - 0.15, z0 + 0.12, -0.67, height=max(0.5, z1 - z0 - 0.26))
        else:
            wall_ac(b, x0, x1, z1, y_wall=y_wall)
    elif k == "balcony":
        rail = "rail_mesh_a" if int(round(x0)) % 2 == 0 else "rail_bars_a"
        fire_escape(b, x0, x1, z1, rail, y_wall=y_wall)
    elif k == "skybridge":
        skybridge3d(b, x0, x1, z1)
    elif k == "dumpster":
        zb = on_pallet(b, x0, x1, z0, z1, piece_size("plat_dumpster")[1] * TEXEL_M)
        b.box(x0 + 0.04, x1 - 0.04, -0.45, 0.55, zb, z1 - 0.07, (0.34, 0.42, 0.40), "tex_metal", grime=0.05)
        b.box(x0, x1, -0.48, 0.58, z1 - 0.07, z1, (0.60, 0.66, 0.64), "tex_plat_grate", grime=0.02)
        b.card(x0 - 0.02, x1 + 0.02, zb, z1, -0.50, "plat_dumpster", "cut")
    elif k == "wall":
        is_tunnel = TUNNEL_X[0] - 2.0 <= x0 < SHAFT_X[1]
        is_tower_shaft = "asc_shaft" in s["id"]
        tex = "tex_tunnel_tiles" if (s["id"] == "shaft_wall" or is_tunnel) else ("tex_brick" if (x1 <= 0.1 or is_tower_shaft) else "tex_concrete")
        if s["id"] != "wall_left":
            y_front = -0.45 if ("stash" in s["id"] or is_tower_shaft) else -1.5
            y_back = TW if is_tunnel else (2.4 if ("stash" in s["id"] or is_tower_shaft) else 6.0)
            b.box(x0, x1, y_front, y_back, z0, z1, C["brick_dk"] if is_tower_shaft else C["concrete"], tex)
            if "stash_roof" in s["id"]:
                strip(b, "hazard_edge", x0, x1, z0, z0 + 0.35, y_front - 0.02)
    elif k == "interior":
        pass  # the rooms have a set of their own: build_cinder_rooms.py
    elif k == "transformer":
        transformer3d(b, x0, x1, z0, z1)
    elif k == "crate":
        n = max(1, round((z1 - z0) / (piece_size("plat_crate")[1] * TEXEL_M)))  # a tall block is a stack, not a stretched crate
        for i in range(n):
            c0, c1 = z0 + (z1 - z0) * i / n, z0 + (z1 - z0) * (i + 1) / n
            ref_props.crate_block(b, x0, x1, c0, c1)
    elif k == "plinth":
        plinth3d(b, x0, x1, z0, z1, TW if TUNNEL_X[0] <= x0 < SHAFT_X[1] else y_wall)
    elif k == "bench":
        ground = -3.75 if TUNNEL_X[0] <= x0 < SHAFT_X[1] else 0.0
        bench3d(b, x0, x1, ground, z1)
    elif k == "catwalk":
        in_tunnel = TUNNEL_X[0] - 1.0 <= x0 < SHAFT_X[1]
        in_tower = TOWER_X[0] <= x0 < ROOF_X
        on_rooftop = x0 >= ROOF_X
        catwalk3d(b, x0, x1, z1, tunnel=in_tunnel, rooftop=(on_rooftop or in_tower))
    elif k == "step":
        b.box(x0, x1, -1.5, 6.0, z0, z1, C["concrete"], "tex_slab")
        strip(b, "hazard_edge", x0, x1, z1 - 0.55, z1 + 0.05, -1.52, scale=depth_scale(-1.52))
    elif k == "tunnel_floor":
        b.box(x0, x1, -1.5, TW, z0, z1, C["concrete"], "tex_slab")
        b.box(x0, x1, -1.55, -1.5, z1 - 1.2, z1, C["concrete"], "tex_tunnel_tiles")
        if x1 <= SHAFT_X[0] + 10.0:
            strip(b, "rail_track", x0, min(x1, SHAFT_X[0]), z1 - 0.05, z1 + 0.70, 2.2, scale=depth_scale(2.2),
                  col=(0.8, 0.8, 0.85))
        strip(b, "pipe_run", x0, x1, z1 - 1.25, z1 - 0.34, -1.6, scale=depth_scale(-1.6))
    elif k == "ceiling":
        b.box(x0, x1, -1.5, TW + 1.0, z0, z1, C["concrete_dk"], "tex_slab")
        x = x0 + 2.0
        while x < x1 - 1.0:
            card_at(b, "fluoro", x + 0.8, z0 - 0.55, 0.0, scale=1.0, mode="glow")
            b.lamp(x + 0.8, 0.0, z0 - 0.8, "ffd9a0", 8.0, 1.1)
            x += 9.0
        b.box(x0 - 0.8, x0, -1.6, TW, z0 - 0.6, z1, C["concrete"], "tex_slab")  # portal frame
        strip(b, "hazard_edge", x0 - 0.8, x0 + 0.1, z0 - 0.6, z0 - 0.1, -1.62, scale=depth_scale(-1.62))
    elif k == "van":
        if not s.get("live"):  # a live van is the boss; Godot places the kit model
            mag_van(b, x0, x1, z0, z1)
            strip(b, "hazard_edge", x0 + 1.2, x1 - 0.3, z0 + 0.36, z0 + 0.66, -1.08, scale=depth_scale(-1.08))
        b.lamp((x0 + x1) / 2, -2.6, z1 + 0.6, "ffb070", 4.0, 0.9)  # work lamp over the wreck
        ref_props.rubble_heap(b, x0 - 0.6, 0.3, z0, 1.9, 3)
        ref_props.rubble_heap(b, x1 + 0.7, 0.4, z0, 1.6, 4)
    elif k == "rooftop":
        rooftop3d(b, x0, x1, z0, z1)
    b.ao_ground = None


def build_gates3d(b, gates):
    """Heavy steel door frames and thermal lock emitters around FlameGate nodes."""
    for g in gates:
        x0, x1 = X(g["x"]), X(g["x"] + g["w"])
        z1, z0 = Z(g["y"]), Z(g["y"] + g["h"])
        cx = (x0 + x1) / 2
        b.box(x0 - 0.08, x1 + 0.08, -0.55, 0.65, z1 - 0.18, z1 + 0.05, C["steel_dk"], "tex_metal")
        b.box(x0 - 0.08, x1 + 0.08, 0.45, 0.75, z0, z1, C["steel_dk"], "tex_metal")
        card_at(b, "hazard_frame", cx, z0, 0.42)
        b.lamp(cx - 0.4, -0.6, (z0 + z1) / 2, "ff8a3a", 4.5, 1.0)


def build_hazards3d(b, hazards):
    """Recessed floor busbars, insulators and cyan arc lights for ArcHazard zones."""
    for h in hazards:
        x0, x1 = X(h["x"]), X(h["x"] + h["w"])
        zf = Z(h["y"])
        cx = (x0 + x1) / 2
        b.box(x0 - 0.1, x1 + 0.1, -0.45, 0.55, zf - 0.14, zf + 0.03, C["steel_dk"], "tex_metal")
        strip(b, "hazard_edge", x0, x1, zf - 0.3, zf - 0.02, -0.48)
        for ix in (x0 + 0.25, x1 - 0.25):
            card_at(b, "insulators_b_small", ix, zf, 0.42)
        card_at(b, "junction_spark", cx, zf, 0.5, mode="glow", src=(12.0, 4.0, 40.0, 30.0))  # the box, without its loose wires
        b.lamp(cx, -0.5, zf + 0.45, "3ff0ff", 4.5, 0.85)


def doorstep(b, x, y, z, w, col=(0.36, 0.34, 0.38), tex="tex_slab"):
    """Joins a door in the back wall to the line the hero walks on. The wall stands
    2 to 5 m behind the hero, so without this the door looks like it hangs in the air.
    x, y, z: the foot of the door. w: how wide it is. Only for doors that can be used."""
    b.box(x - w / 2 - 0.12, x + w / 2 + 0.12, -0.5, y, z, z + 0.035, col, tex, grime=0)
    for sx in (x - w / 2 - 0.12, x + w / 2 + 0.06):  # worn edges, so it reads as a path
        b.box(sx, sx + 0.06, -0.5, y, z, z + 0.05, tuple(c * 0.55 for c in col), tex, grime=0)
    b.box(x - w / 2, x + w / 2, y - 0.14, y - 0.02, z + 0.035, z + 0.09, tuple(c * 0.4 for c in col), tex, grime=0)


def build_doors3d(b, doors):
    """Recess exterior enterable doorways and open windows flush into the 3D building walls."""
    for d in doors:
        if d.get("inside"):
            continue
        cx = X(d["x"])
        zf = Z(d["y"])
        did = str(d.get("id", "")).lower()
        if did.endswith("_alley"):
            alley_entrance(b, cx, did)
            continue
        if did.endswith("_hatch"):
            service_hatch(b, cx, zf)
            continue
        if did.endswith("_drain"):
            drain_mouth(b, cx, zf)
            continue
        if did == "stack_gate":
            stack_gate(b, cx, zf)
            continue
        if did == "gate_stair":
            gate_stair(b, cx, zf)
            continue
        if did.endswith("_stair"):
            stair_head(b, cx, zf)
            continue
        is_win = d.get("style") == "window"
        if "ticket" in did or "rail" in did:
            theme = "ticket"
            y_wall = 2.66 if cx < 260.0 else (TW - 0.08)
            frame_col, frame_tex, lamp_hex = C["steel_dk"], "tex_metal", "3ff0ff"
        elif "tower" in did or "apt" in did:
            theme = "tenement"
            y_wall = 1.52 if cx >= TOWER_X[0] else 2.38
            frame_col, frame_tex, lamp_hex = C["concrete_dk"], "tex_concrete", "ffc46b"
        else:
            theme = "noodle"
            y_wall = SF + 0.82 if not is_win else SF
            frame_col, frame_tex, lamp_hex = C["wood"], "tex_concrete", "ffb060"

        piece = f"{'win3d' if is_win else 'door3d'}_{theme}"
        pw, ph = piece_size(piece)
        W, H = pw * TEXEL_M, ph * TEXEL_M
        zb = zf + 0.25 if is_win else zf
        # Recessed dark cavity + 3D architectural jambs, lintel and sill/step on the wall plane
        b.box(cx - W * 0.5 - 0.14, cx + W * 0.5 + 0.14, y_wall - 0.12, y_wall + 0.25, zb, zb + H + 0.16,
              frame_col, frame_tex)
        b.box(cx - W * 0.5, cx + W * 0.5, y_wall - 0.04, y_wall + 0.22, zb, zb + H, C["black"], "lit", grime=0)
        b.card(cx - W * 0.5, cx + W * 0.5, zb, zb + H, y_wall - 0.06, piece, "cut")
        if is_win:
            b.box(cx - W * 0.5 - 0.18, cx + W * 0.5 + 0.18, y_wall - 0.22, y_wall, zb - 0.10, zb,
                  C["concrete"], "tex_slab")
        else:
            doorstep(b, cx, y_wall - 0.06, zf, W)
        b.lamp(cx, y_wall - 0.45, zb + H * 0.55, lamp_hex, 4.8, 1.05)


# What marks each side alley from the street: light colour, and what hangs over it.
ALLEYS = {"lantern_row_alley": ("ff9a50", "lanterns"), "dojo_back_alley": ("8aa0ff", None),
          "laundry_alley": ("7fd8ff", "laundry"), "market_row_alley": ("ffb04a", "lanterns"),
          "market_east_alley": ("ffb04a", "lanterns"), "kiln_heights_alley": ("8aa8ff", "laundry")}


def alley_entrance(b, cx, did):
    """The way into a side area: light coming out of the gap between two buildings
    and a beam across it with something hanging, so it can be read from the street."""
    hexc, hang = ALLEYS.get(did, ("ffc46b", None))
    col = hexcol(hexc)
    w = 0.8  # half the gap
    y = SF if cx < 200.0 else 2.4
    if y > 2.0:  # the residential blocks stand almost shut: open a passage between them
        b.box(cx - w - 0.22, cx + w + 0.22, y - 0.5, y + 0.4, 0.0, 3.5, C["concrete_dk"], "tex_concrete")
        b.box(cx - w, cx + w, y - 0.54, y - 0.44, 0.0, 3.1, C["black"], "lit", grime=0)
        for i in range(3):
            s = 0.6 - i * 0.17
            b.box(cx - s, cx + s, y - 0.57 - i * 0.01, y - 0.55 - i * 0.01, 0.0, 2.5 - i * 0.4,
                  tuple(v * (0.06 + 0.05 * i) for v in col), "neon")
        y -= 0.54
        b.box(cx - 0.9, cx + 0.9, -0.44, 2.0, 0.0, 0.012, tuple(v * 0.45 for v in col), "tex_paving")
    else:
        b.lamp(cx, 3.6, 1.8, hexc, 5.5, 1.6)
        b.box(cx - w + 0.12, cx + w - 0.12, 5.86, 5.9, 0.0, 2.2, tuple(v * 0.22 for v in col), "neon")
    b.box(cx - w - 0.3, cx + w + 0.3, y - 0.2, y - 0.02, 3.1, 3.3, C["wood"], "tex_metal")
    b.box(cx - w - 0.2, cx + w + 0.2, y - 0.22, y - 0.2, 3.13, 3.17, col, "neon")
    if hang == "lanterns":
        for i, dx in enumerate((-0.5, 0.0, 0.5)):
            z = 2.72 - (0.1 if i == 1 else 0.0)
            b.box(cx + dx - 0.01, cx + dx + 0.01, y - 0.14, y - 0.12, z, 3.1, C["black"])
            paper_lantern(b, cx + dx, y - 0.13, z + 0.2, col, 0.19, 0.44)
    elif hang == "laundry":
        for dx, h, c in ((-0.5, 0.6, "c8c0b0"), (0.02, 0.8, "4a6a8a"), (0.52, 0.5, "7a4a5a")):
            b.quad(cx + dx - 0.23, cx + dx + 0.23, 3.1 - h, 3.1, y - 0.14, "pane_cloth", "cut", tuple(min(1.0, v * 0.7) for v in hexcol(c)))
    b.lamp(cx, y - 0.9, 2.3, hexc, 5.0, 1.3)


def service_hatch(b, cx, zf):
    """The hazard-striped hatch from the Line 3 platform to the old siding."""
    y = TW - 0.3
    zb = zf + 0.6  # it opens off the raised platform at the back
    b.box(cx - 1.0, cx + 1.0, y - 0.1, y + 0.3, zb, zb + 2.8, C["steel_dk"], "tex_metal")
    b.box(cx - 0.8, cx + 0.8, y - 0.14, y - 0.08, zb, zb + 2.55, C["black"], "lit", grime=0)
    b.box(cx - 0.8, cx - 0.1, y - 0.2, y - 0.12, zb, zb + 2.55, C["steel"], "tex_plate")  # one leaf, still shut
    strip(b, "hazard_edge", cx - 1.0, cx + 1.0, zb + 2.52, zb + 2.84, y - 0.16, scale=depth_scale(y))
    b.box(cx - 0.5, cx + 0.9, 2.0, 2.72, zf, zf + 0.3, C["concrete_dk"], "tex_slab")  # a step up
    b.box(cx + 0.05, cx + 0.6, y - 0.16, y - 0.14, zb, zb + 1.9, tuple(v * 0.2 for v in hexcol("ff9a3c")), "neon")
    b.lamp(cx + 0.3, y - 1.2, zb + 1.6, "ff9a3c", 5.0, 1.5)


def dark_way_in(b, cx, z, y, half_w, h, hexc):
    """The black opening of a way in, with its light coming up from inside."""
    col = hexcol(hexc)
    b.box(cx - half_w, cx + half_w, y - 0.04, y + 0.02, z, z + h, C["black"], "lit", grime=0)
    for i in range(3):
        s = half_w * (0.8 - i * 0.2)
        b.box(cx - s, cx + s, y - 0.06 - i * 0.01, y - 0.05 - i * 0.01, z, z + h * (0.72 - i * 0.16),
              tuple(v * (0.06 + 0.05 * i) for v in col), "neon")
    b.lamp(cx, y - 1.0, z + h * 0.8, hexc, 5.0, 1.4)


def drain_mouth(b, cx, zf):
    """A storm drain big enough to walk into, its grille swung open."""
    y = SF - 0.75  # stands out from the wall of lock-ups
    b.box(cx - 1.5, cx + 1.5, y, SF + 0.1, zf, zf + 2.9, C["concrete"], "tex_slab")
    b.box(cx - 1.65, cx + 1.65, y - 0.12, SF + 0.1, zf + 2.9, zf + 3.1, C["concrete_dk"], "tex_concrete")
    arch_rib(b, cx, zf, 1.05, 2.75, y - 0.02)
    dark_way_in(b, cx, zf, y - 0.02, 0.9, 2.45, "58d8d0")
    for i in range(5):  # the grille, hinged on the right and folded back
        x = cx + 1.02 + i * 0.13
        b.box(x, x + 0.05, y - 0.62 + i * 0.05, y - 0.56 + i * 0.05, zf + 0.1, zf + 2.3, C["steel_dk"])
    for z in (0.5, 1.9):
        b.box(cx + 1.0, cx + 1.62, y - 0.52, y - 0.44, zf + z, zf + z + 0.08, C["steel_dk"])
    b.box(cx - 0.7, cx + 0.7, -0.4, y - 0.1, zf, zf + 0.012, hexcol("2e6a70"), "lit", grime=0)  # wet trail to the kerb
    b.box(cx - 0.3, cx + 0.3, y - 0.3, y - 0.12, zf + 3.14, zf + 3.24, hexcol("58d8d0"), "neon")
    b.lamp(cx, y - 1.1, zf + 2.8, "58d8d0", 6.0, 1.8)
    strip(b, "hazard_edge", cx - 1.5, cx + 1.5, zf + 2.62, zf + 2.86, y - 0.05, scale=depth_scale(y))


def stack_gate(b, cx, zf):
    """The works gate to the incinerator, and the dead chimney behind it."""
    y = 2.0
    for x in (cx - 1.7, cx + 1.7):
        b.box(x - 0.35, x + 0.35, y - 0.2, y + 0.7, zf, zf + 3.6, C["brick_dk"], "tex_brick")
        b.box(x - 0.45, x + 0.45, y - 0.3, y + 0.8, zf + 3.6, zf + 3.8, C["concrete"], "tex_slab")
    b.box(cx - 2.0, cx + 2.0, y - 0.1, y + 0.3, zf + 3.0, zf + 3.4, C["steel_dk"], "tex_metal")
    b.box(cx - 1.4, cx + 1.4, y + 0.1, y + 0.7, zf, zf + 3.0, C["steel_dk"], "tex_metal")
    dark_way_in(b, cx, zf, y + 0.08, 0.95, 2.6, "ff7a30")
    b.box(cx - 1.3, cx + 1.3, y - 0.14, y - 0.1, zf + 3.16, zf + 3.22, hexcol("ff7a30"), "neon")
    for x in (cx - 1.7, cx + 1.7):
        b.box(x - 0.16, x + 0.16, y - 0.4, y - 0.2, zf + 2.5, zf + 2.86, hexcol("ffb070"), "neon")
        b.lamp(x, y - 1.3, zf + 2.4, "ff9a50", 6.0, 2.0)
    # the chimney the ward was named for, with one beacon still going
    for i in range(6):
        b.cyl((cx + 7.0, 26.0, 4.0 + i * 9.0), 3.4 - i * 0.22, 9.0, "z", C["brick_dk"], 14, "tex_brick")
        b.cyl((cx + 7.0, 26.0, 8.4 + i * 9.0), 3.55 - i * 0.22, 0.5, "z", C["steel_dk"], 14)
    b.box(cx + 5.4, cx + 8.6, 22.9, 23.1, 51.0, 51.5, hexcol("ff4a3a"), "neon")


def gate_stair(b, cx, zf):
    """The foot of the long stair to the Kurogane gate: two stone posts between the
    blocks, steps going up into the dark, and the light of a lamp a long way up."""
    y = 2.4
    stone, dark = hexcol("6a6874"), hexcol("3c3a46")
    b.box(cx - 1.5, cx + 1.5, y - 0.06, y + 0.1, zf, zf + 4.1, C["black"], "lit", grime=0)
    for i in range(9):  # drawn one behind the other: each step is higher and darker
        k = 1.0 - i * 0.085
        s = 1.42 - i * 0.055
        b.box(cx - s, cx + s, y - 0.62 + i * 0.06, y - 0.5 + i * 0.06, zf, zf + 0.2 + i * 0.27, tuple(v * k for v in stone), "tex_slab")
    for i, s in enumerate((0.62, 0.4, 0.2)):  # the lamp, at the top of all that
        b.box(cx - s, cx + s, y - 0.09 - i * 0.01, y - 0.08 - i * 0.01, zf + 2.75 + i * 0.12, zf + 3.7 - i * 0.12,
              tuple(v * (0.10 + 0.13 * i) for v in hexcol("ff9a50")), "neon")
    for x in (cx - 1.75, cx + 1.75):
        b.box(x - 0.3, x + 0.3, y - 0.75, y + 0.1, zf, zf + 3.5, dark, "tex_slab")
        b.taper(x, y - 0.32, zf + 3.5, zf + 4.0, 0.76, 0.96, 0.2, 0.3, stone, "tex_slab")
    b.box(cx - 1.75, cx - 0.1, y - 0.7, y - 0.64, zf + 1.0, zf + 1.05, hexcol("b8a888"))  # a rope across half of it
    b.box(cx - 1.0, cx - 0.5, y - 0.74, y - 0.71, zf + 0.72, zf + 1.02, hexcol("d8d0c0"))
    b.lamp(cx, y - 1.4, zf + 2.6, "ff9a50", 5.0, 1.1)
    b.lamp(cx, y - 1.6, zf + 0.9, "8a9aff", 4.5, 0.9)


def stair_head(b, cx, zf):
    """The little hut on a roof where the stairs come out."""
    y = 1.5
    b.box(cx - 1.4, cx + 1.4, y, y + 2.4, zf, zf + 3.0, C["concrete"], "tex_concrete")
    b.box(cx - 1.55, cx + 1.55, y - 0.2, y + 2.5, zf + 3.0, zf + 3.2, C["concrete_dk"], "tex_slab")
    b.box(cx - 0.98, cx + 0.98, y - 0.06, y, zf, zf + 2.62, C["steel_dk"], "tex_metal")
    dark_way_in(b, cx, zf, y - 0.06, 0.8, 2.45, "ffc46b")


def on_pallet(b, x0, x1, z0, z1, native):
    """A crate or dumpster block taller than its picture stands on a pallet instead of
    being stretched. Returns where the crate itself starts."""
    zb = z1 - native
    if zb - z0 < 0.12:
        return z0
    b.box(x0 + 0.02, x1 - 0.02, -0.44, 0.54, zb - 0.07, zb, C["wood"], "tex_metal")
    w = (x1 - x0) / 5
    for i in (0, 2, 4):
        b.box(x0 + i * w + 0.02, x0 + (i + 1) * w - 0.02, -0.42, 0.5, z0, zb - 0.07, C["wood"])
    return zb


def plinth3d(b, x0, x1, z0, z1, back):
    """A solid raised platform: the hero climbs onto it instead of walking through it."""
    b.box(x0, x1, -0.55, back, z0, z1 - 0.1, C["concrete"], "tex_tunnel_tiles")
    b.box(x0 - 0.04, x1 + 0.04, -0.62, back, z1 - 0.1, z1, (0.62, 0.62, 0.68), "tex_slab", grime=0.02)
    strip(b, "hazard_edge", x0, x1, z1 - 0.42, z1 - 0.1, -0.57, col=(0.85, 0.82, 0.78))
    b.lamp((x0 + x1) / 2, -1.8, z1 + 1.0, "ffc890", 6.0, 1.1)  # the tunnel lights hang behind its front


def bench3d(b, x0, x1, z0, z1):
    """A low one-way ledge at chest height: a bank of machinery standing just behind the
    play plane, so the hero walks in front of it and can hop onto its top."""
    b.box(x0 + 0.05, x1 - 0.05, 0.5, 1.5, z0, z1 - 0.08, (0.40, 0.44, 0.50), "tex_plate", grime=0.05)
    b.box(x0, x1, 0.3, 1.55, z1 - 0.08, z1, (0.66, 0.70, 0.76), "tex_plat_grate", grime=0.02)
    strip(b, "hazard_edge", x0, x1, z1 - 0.26, z1 - 0.08, 0.29)
    n = max(1, round((x1 - x0) / 1.4))
    w = (x1 - x0) / n
    for i in range(n):  # vented doors along the front
        a, c = x0 + i * w + 0.12, x0 + (i + 1) * w - 0.12
        b.box(a, c, 0.44, 0.5, z0 + 0.12, z1 - 0.34, (0.30, 0.33, 0.39), "tex_metal")
        for j in range(3):
            b.box(a + 0.15, c - 0.15, 0.42, 0.44, z1 - 0.56 - j * 0.12, z1 - 0.51 - j * 0.12, C["black"])
        b.box(c - 0.16, c - 0.08, 0.41, 0.44, z0 + 0.4, z0 + 0.48, C["n_cyan"] if i % 2 == 0 else C["n_warm"], "neon")


def transformer3d(b, x0, x1, z0, z1, y0=-0.52, y1=1.2):
    """Substation transformer: 32-bit textured body, bright walkable top slab, insulators behind y=0.45."""
    b.box(x0, x1, y0, y1, z0, z1 - 0.10, (0.44, 0.52, 0.46), "tex_plate")
    b.box(x0 - 0.05, x1 + 0.05, y0 - 0.05, y1 + 0.05, z1 - 0.10, z1, (0.66, 0.70, 0.76), "tex_plat_grate", grime=0.02)
    b.card(x0, x1, z0, z1 - 0.08, y0 - 0.03, "plat_transformer", "cut")
    n = max(1, int((x1 - x0) // 1.4))
    for i in range(n):
        cx = x0 + (i + 0.5) * (x1 - x0) / n
        yi = max(0.55, (y0 + y1) / 2)
        card_at(b, "insulators_a_small" if i % 2 == 0 else "insulators_b_small", cx, z1, yi, scale=depth_scale(yi))
    b.box(x1 - 0.4, x1 - 0.2, y0 - 0.05, y0 - 0.03, z1 - 0.9, z1 - 0.75, C["n_cyan"], "neon")
    b.lamp(x1 - 0.3, y0 - 0.6, z1 - 0.8, "3ff0ff", 3.5, 0.6)


def catwalk3d(b, x0, x1, z, tunnel=False, rooftop=False):
    """32-bit textured steel catwalk: crisp bolted deck beam & bright grate top at y=-0.48,
    hazard end-caps, open steel under-truss, and rear safety railing behind the hero."""
    back = TW if tunnel else 1.0
    b.box(x0, x1, -0.48, back, z - 0.20, z - 0.06, (0.56, 0.60, 0.68), "tex_plat_beam", grime=0.03)
    b.box(x0 - 0.03, x1 + 0.03, -0.52, back, z - 0.06, z, (0.68, 0.72, 0.80), "tex_plat_grate", grime=0.02)
    cap_w = min(0.32, (x1 - x0) * 0.20)
    strip(b, "hazard_edge", x0 - 0.03, x0 - 0.03 + cap_w, z - 0.20, z, -0.53)
    strip(b, "hazard_edge", x1 + 0.03 - cap_w, x1 + 0.03, z - 0.20, z, -0.53)
    strip(b, "plat_truss", x0, x1, z - 0.66, z - 0.20, -0.49)  # cut short: a walkway at 104 px must clear a 72 px hero
    if tunnel:
        tiled_cards(b, "tunnel_catwalk", x0 - 0.05, x1, z + 0.35 - 1.25, 0.46, height=1.25, col=(0.82, 0.84, 0.88))
        for x in (x0 + 0.3, x1 - 0.4):
            b.hull([(x, back - 0.06, z - 1.4), (x + 0.07, back - 0.06, z - 1.4), (x + 0.07, back, z - 1.4),
                    (x, back, z - 1.4), (x, -0.4, z - 0.20), (x + 0.07, -0.4, z - 0.20),
                    (x + 0.07, -0.33, z - 0.20), (x, -0.33, z - 0.20)], C["steel_dk"])
    elif rooftop:
        names = ("catwalk_1", "catwalk_2", "catwalk_3")
        tiled_cards(b, "catwalk_1", x0 - 0.05, x1, z + 0.55 - 1.5, 0.46, names=names, col=(0.85, 0.88, 0.92))
        if x0 >= ROOF_X and z > ROOF_Z + 1.2:
            z_base = ROOF_Z + 1.3 if (393.0 + ROOF_SHIFT) <= x0 <= (398.0 + ROOF_SHIFT) else ROOF_Z
            for x in (x0 + 0.15, x1 - 0.3):
                b.box(x, x + 0.15, 0.15, 0.32, z_base, z - 0.20, C["steel_dk"], "tex_metal")
    else:
        names = ("catwalk_1", "catwalk_2", "catwalk_3")
        tiled_cards(b, "catwalk_1", x0 - 0.05, x1, z + 0.55 - 1.5, 0.46, names=names, col=(0.85, 0.88, 0.92))
        for x in (x0 + 0.15, x1 - 0.3):
            b.box(x, x + 0.15, 0.08, 0.24, 0.0, z - 0.20, C["steel_dk"], "tex_metal")
        card_at(b, "xbrace", (x0 + x1) / 2, 0.0, 0.35, scale=min(1.0, max(0.3, z / 2.0)), col=(0.7, 0.7, 0.75))


def rooftop3d(b, x0, x1, z0, z1):
    """A rooftop building mass: front face stays strictly at or below z1 (y=-0.55)
    so it never occludes the hero or adjacent chasm bridges; parapets sit behind y=0."""
    b.box(x0, x1, -0.55, 8.0, z0, z1, C["plaster_pu"], "tex_concrete")
    b.box(x0 - 0.12, x1 + 0.12, -0.62, 8.0, z1 - 0.18, z1, C["concrete"], "tex_slab")
    detailed_windows(b, x0 + 0.8, x1 - 0.8, z0 + 3.0, z1 - 0.7, -0.55, 0.35)
    b.ao_ground = None
    # Rear safety parapet behind the play plane (y = 0.95) so hero & platforms stand cleanly in front
    strip(b, "parapet_a", x0 + 0.2, x1 - 0.2, z1 - 0.05, z1 + 0.90, 0.95, scale=depth_scale(0.95), col=(0.72, 0.72, 0.78))


def dress_yard3d(b):
    """Sector 4 Transformer Yard & Substation Core (x 115 to 235 m)."""
    b.ao_ground = 0.0
    tiled_cards(b, "fence_panel", 115.2, 235.0, 0.0, 4.6, height=2.6,
                names=("fence_panel", "fence_panel", "fence_barbed"))
    for i, (x0, x1) in enumerate((
        (118.0, 123.0), (126.0, 131.0), (135.0, 141.0), (145.0, 150.0), (155.0, 161.0),
        (166.0, 171.0), (174.0, 179.0), (183.0, 189.0), (194.0, 200.0), (208.0, 214.0),
        (218.0, 224.0), (227.0, 232.0),
    )):
        base = (i % 3) * 0.5  # each stands on a plinth, so the row still has uneven tops
        cx = (x0 + x1) / 2
        if base:
            b.box(cx - 2.6, cx + 2.6, 5.8, 8.4, 0.0, base, C["concrete_dk"], "tex_concrete")
        transformer3d(b, cx - 2.3, cx + 2.3, base, base + 2.38, y0=6.0, y1=8.2)
    for px_ in (122.0, 138.0, 154.0, 170.0, 188.0, 206.0, 224.0):
        pylon(b, px_, 10.0)
    for z in (8.8, 12.8):
        b.box(118.0, 234.0, 9.95, 10.05, z, z + 0.04, C["black"], grime=0)

    # Outer yard substation hall (116 to 178 m) & taller Substation Core manifold hall (180 to 234 m)
    b.box(116.5, 178.0, 14.0, 22.0, 0.0, 7.2, C["teal_grey"], "tex_corrugated")
    b.box(116.3, 178.2, 13.8, 22.0, 7.2, 7.6, C["concrete_dk"], "tex_concrete")
    b.box(180.0, 234.0, 12.5, 22.0, 0.0, 9.6, C["steel_dk"], "tex_corrugated")
    b.box(179.8, 234.2, 12.3, 22.0, 9.6, 10.1, C["concrete_dk"], "tex_concrete")

    for x, piece in (
        (120.0, "panel_ctrl"), (125.0, "panel_valve"), (134.0, "vent_grille"), (143.0, "panel_ctrl"),
        (152.0, "junction_box"), (163.0, "panel_valve"), (172.0, "vent_grille"),
        (184.0, "pipe_fan"), (191.0, "duct"), (198.0, "panel_ctrl"), (205.0, "pipe_fan"),
        (213.0, "duct"), (221.0, "panel_valve"), (229.0, "vent_grille"),
    ):
        card_at(b, piece, x, 0.4, 13.96 if x < 179.0 else 12.45, scale=1.25)

    for x_c, col_hex in ((140.0, "ff5cb8"), (168.0, "3ff0ff"), (196.0, "3ff0ff"), (216.0, "ff5cb8")):
        card_at(b, "neon_circuit", x_c, 1.2, 13.95 if x_c < 179.0 else 12.42, scale=1.35, mode="glow")
        b.lamp(x_c, 12.2, 2.2, col_hex, 6.5, 1.05)

    for x_coil, piece, col_hex in ((192.0, "coil_cyan", "3ff0ff"), (204.0, "coil_pink", "ff5cb8"), (222.0, "coil_blue", "6fe8ff")):
        card_at(b, piece, x_coil, 0.0, 5.4, scale=1.35, mode="glow")
        b.lamp(x_coil, 3.8, 1.8, col_hex, 6.0, 1.0)

    for fx in (124.0, 144.0, 164.0, 186.0, 204.0, 224.0):  # floodlights
        fy = 13.0 if fx < 179.0 else 11.6
        b.box(fx - 0.1, fx + 0.1, fy, fy + 0.2, 0.0, 6.8, C["steel_dk"])
        floodlight_head(b, fx, fy, 6.6)
        b.lamp(fx, fy - 3.5, 5.8, "dbe8ff", 14.0, 1.4)
    # Beacon lighting Sakura's high Substation Control Loft (x 201 to 207 m, z 6.8 m)
    b.lamp(204.0, 0.4, 7.6, "6effd8", 6.5, 1.25)

    neon_sign(b, 132.0, 4.6, 3.0, 0.8, "n_red", y=14.0, piece="sign_keep_out")
    neon_sign(b, 203.0, 6.2, 3.4, 0.9, "n_cyan", y=12.4, piece="sign_substation")
    for bx in (117.5, 180.8, 233.0):
        card_at(b, "beacons_red", bx, 7.6, 14.2 if bx < 179.0 else 12.6, scale=1.25, mode="glow", src=(0.0, 0.0, 12.0, 12.0))
    for ox in (148.0, 195.0, 226.0):
        observer_drone(b, ox, 3.0, 6.5)
    building(b, 112.0, 176.0, 30.0, C["far2"], y=30.0, ac=False, lit=0.2)
    building(b, 178.0, 238.0, 34.0, C["far"], y=28.0, ac=False, lit=0.22)
    echo_shard(b, 160.0, 0.0, 2.0)
    echo_shard(b, 210.0, 0.0, 2.2)
    b.ao_ground = None


def arch_rib(b, cx, z0, half_w, height, y, steps=12):
    """A concrete tunnel rib: a thick dark arch with a thin raised lip inside it.
    Built as geometry, because the tile-set arch is far too small to stretch over a tunnel."""
    for outer, inner, front, col in ((1.0, 0.82, 0.30, C["concrete_dk"]), (0.82, 0.77, 0.42, C["concrete"])):
        for i in range(steps):
            a0, a1 = math.pi * i / steps, math.pi * (i + 1) / steps
            def at(a, k):
                return cx - math.cos(a) * half_w * k, z0 + math.sin(a) * height * k
            (ox0, oz0), (ox1, oz1) = at(a0, outer), at(a1, outer)
            (ix0, iz0), (ix1, iz1) = at(a0, inner), at(a1, inner)
            b.hull([(ix0, y - front, iz0), (ix1, y - front, iz1), (ix1, y, iz1), (ix0, y, iz0),
                    (ox0, y - front, oz0), (ox1, y - front, oz1), (ox1, y, oz1), (ox0, y, oz0)], col, "tex_concrete")


def beacon(b, cx, z, y):
    """A small red warning light on its own post (the light alone, cut from the beacons piece)."""
    b.box(cx - 0.04, cx + 0.04, y, y + 0.08, z - 1.2, z, C["steel_dk"])
    card_at(b, "beacons_red", cx, z, y - 0.02, scale=depth_scale(y), mode="glow", src=(0.0, 0.0, 12.0, 12.0))


def mast(b, piece, cx, z, y, pole=1.2):
    """A roof antenna at the tile set's pixel size, raised on a steel pole."""
    b.box(cx - 0.08, cx + 0.08, y, y + 0.16, z, z + pole + 0.3, C["steel_dk"], "tex_metal")
    b.box(cx - 0.35, cx + 0.35, y - 0.1, y + 0.3, z, z + 0.15, C["steel"], "tex_metal")
    card_at(b, piece, cx, z + pole, y - 0.05, scale=depth_scale(y))


def roof_gear(b, piece, cx, z, y):
    """Antennas go up on a pole; dishes and radars stand on the roof."""
    if piece.startswith("antenna"):
        mast(b, piece, cx, z, y)
    else:
        card_at(b, piece, cx, z, y, scale=depth_scale(y))


def dress_tunnel3d(b):
    """Steps under the overpass, Abandoned Line 3 Platform, and the Archon Escort rail tunnel (x 235 to 343 m)."""
    overpass(b, 230.0, 262.0, 11.0, y=1.5, depth=10.0)
    b.box(235.0, 248.0, 4.0, 6.0, -4.0, 9.6, C["concrete"], "tex_slab")  # retaining wall
    card_at(b, "graffiti_b", 238.5, 0.0, 3.96, scale=depth_scale(3.96))
    card_at(b, "warn_wall", 243.0, -1.25, 3.96, scale=depth_scale(3.96))
    neon_sign(b, 241.0, 4.0, 2.2, 0.7, "n_orange", y=4.0, piece="sign_exit")
    street_lamp3d(b, 237.0, 1.0)

    x0, x1 = TUNNEL_X
    b.ao_ground = -3.75
    b.box(243.0, x1, TW, TW + 1.0, -3.75, 2.75, C["concrete"], "tex_tunnel_tiles")
    # Abandoned passenger concourse raised rear platform & departure boards (246 to 285 m)
    b.box(246.0, 284.0, 2.7, TW, -3.75, -3.15, C["concrete_dk"], "tex_paving")
    strip(b, "hazard_edge", 246.0, 284.0, -3.45, -3.13, 2.68, scale=depth_scale(2.68))
    for sx, col_name, words in ((252.0, "n_cyan", "sign_tickets"), (266.0, "n_orange", "sign_track"), (279.0, "n_pink", "sign_kiosk")):
        neon_sign(b, sx, -0.4, 2.0, 0.55, col_name, y=3.85, piece=words)

    x = x0 + 7.6
    while x < x1:  # arch ribs along the full 98 m tunnel
        arch_rib(b, x, -3.75, 6.6, 6.5, TW - 0.05)
        x += 15.0

    for x, piece in (
        (249.5, "door_orange_tall"), (255.0, "graffiti_a"), (261.0, "door_hazard_tall"), (269.5, "graffiti_b"),
        (274.0, "warn_wall"), (290.5, "graffiti_c"), (296.0, "leak_wall"),
        (304.5, "door_orange_tall"), (309.0, "graffiti_a"), (319.5, "door_hazard_tall"), (324.0, "warn_wall"),
        (335.6, "door_grey_tall"), (338.5, "leak_wall"),
    ):
        card_at(b, piece, x, -3.75 if x > 284.0 else -3.15, TW - 0.07, scale=depth_scale(TW))

    # Rectifier stash room interior lighting (x 275.5 to 282.5 m = 11020 to 11300 px)
    card_at(b, "neon_circuit", 279.5, -2.9, TW - 0.2, scale=depth_scale(TW), mode="glow")
    b.lamp(279.5, 0.6, -2.5, "c878ff", 5.5, 1.2)

    card_at(b, "door_vault_tall", 314.0, -3.75, TW - 0.07, scale=depth_scale(TW))  # sealed Loom vault door in boss arena
    b.lamp(314.0, TW - 1.2, -1.5, "ff9a3c", 5.0, 0.9)
    strip(b, "pipe_run", x0, x1, 1.3, 2.7, TW - 0.12, scale=depth_scale(TW))
    strip(b, "tunnel_cables", x0, x1, -0.35, 1.58, TW - 0.1, scale=depth_scale(TW))

    x_lamp = x0 + 4.0
    while x_lamp < x1 - 2.0:
        card_at(b, "cage_lamps", x_lamp, 0.9, TW - 0.4, scale=depth_scale(TW), mode="glow")
        b.lamp(x_lamp, TW - 1.4, 0.6, "ffc46b", 6.5, 0.9)
        x_lamp += 10.5

    for idx, x_rub in enumerate(range(248, 341, 22)):
        ref_props.rubble_heap(b, float(x_rub), TW - 1.6, -3.75, (2.4, 1.7, 2.9, 2.0)[idx % 4], idx, QUIET)
    for x_red in (298.0, 326.0, 332.6):
        card_at(b, "red_lamps", x_red, 0.2, TW - 0.3, scale=depth_scale(TW), mode="glow")
        b.lamp(x_red, 2.6, 0.2, "ff3b3b", 6.0, 1.0)
    b.ao_ground = None


def dress_shaft3d(b):
    """Station exit stairwell climbing from tunnel floor (-3.75 m) up to street (0 m)."""
    x0, x1 = SHAFT_X
    b.box(x1, x1 + 16.0, -1.5, 3.0, -12.0, -2.0, C["concrete"], "tex_slab")  # the earth under the street, seen from the steps
    b.box(x0, x1, TW, TW + 1.0, -3.75, 4.8, C["concrete"], "tex_tunnel_tiles")
    strip(b, "pipe_run", x0, x1, -1.6, -0.2, TW - 0.12, scale=depth_scale(TW))
    for lx, lz, piece, col_hex in (
        (345.5, -0.6, "fluoro_warm", "ff9a3c"),
        (350.0, 1.1, "fluoro", "3ff0ff"),
    ):
        card_at(b, piece, lx, lz, TW - 0.3, scale=depth_scale(TW), mode="glow")
        b.lamp(lx, 1.8, lz, col_hex, 7.5, 1.0)


def ground_floor(b, x0, x1, y, seed):
    """The street floor of a house: a stone course, and curtained windows with bars and sills."""
    r = random.Random(seed)
    b.box(x0, x1, y - 0.1, y, 0.0, 0.55, C["concrete_dk"], "tex_concrete")
    b.box(x0, x1, y - 0.14, y, 0.55, 0.63, C["concrete"], "tex_concrete")
    n = max(1, int((x1 - x0) / 2.7))
    for i in range(n):
        cx = x0 + (x1 - x0) * (i + 0.5) / n
        lit = r.random() < 0.55
        col = tuple(c * (0.7 if lit else 0.13) for c in C["n_window" if lit and r.random() < 0.8 else "n_window_c"])
        b.box(cx - 0.62, cx + 0.62, y - 0.02, y, 1.05, 2.35, col, "neon", pane="pane_home_%d" % r.randint(1, 4))
        b.box(cx - 0.74, cx + 0.74, y - 0.12, y, 2.35, 2.5, C["concrete_dk"], "tex_concrete")
        b.box(cx - 0.78, cx + 0.78, y - 0.22, y, 0.93, 1.05, C["concrete_dk"], "tex_concrete")
        for k in range(5):  # bars, this being Cinder Ward
            bx = cx - 0.5 + k * 0.25
            b.box(bx - 0.018, bx + 0.018, y - 0.14, y - 0.1, 1.05, 2.35, C["steel_dk"])
        b.box(cx - 0.6, cx + 0.6, y - 0.15, y - 0.1, 1.38, 1.43, C["steel_dk"])
        if lit:
            b.lamp(cx, y - 1.2, 1.7, "ffb95e", 3.6, 0.7)


def dress_residential3d(b):
    """Tenement Block (353..429 m) & Vertical Tower Ascent Chimney (429..440 m, climbing 0 -> 14 m)."""
    b.ao_ground = 0.0
    specs = (
        (353.0, 367.0, 11.5, C["brick"], "tex_brick", 0.45),
        (368.0, 382.0, 12.5, C["brick_dk"], "tex_brick", 0.35),
        (383.0, 396.0, 11.0, C["brick"], "tex_brick", 0.4),
        (397.0, 412.0, 13.0, C["brick_dk"], "tex_brick", 0.32),
        (413.0, 428.5, 14.5, C["plaster_pu"], "tex_concrete", 0.38),
    )
    for bx0, bx1, h, col, tex, lit in specs:
        tenement(b, bx0, bx1, h, col, tex, y=2.4, lit=lit)
    for lx in (355.5, 361.0, 376.4, 385.0, 405.5, 421.5):
        street_lamp3d(b, lx)
    # a shop under each awning, so it hangs over something
    for hx0, hx1, seed in ((353.6, 363.0, 1), (368.6, 381.4, 2), (383.6, 391.4, 3), (397.6, 411.4, 4), (413.6, 415.8, 5), (420.6, 425.4, 6)):
        ground_floor(b, hx0, hx1, 2.4, seed)
    for sx0, sx1, names in ((363.6, 367.0, ("shutter_2",)), (391.9, 395.1, ("shutter_4",)), (416.2, 420.2, ("shutter_1",))):
        shutter_bays(b, sx0, sx1, names, y=2.4)
    b.lamp(369.0, 0.4, 1.6, "ff80a8", 5.5, 0.95)
    b.lamp(427.2, 0.4, 1.6, "ffc46b", 6.0, 1.15)  # Apt 3B lobby doorway pool

    # Vertical Tower Ascent Chimney (x 429..440 m = 17160..17600 px, z 0 -> 14.0 m)
    b.box(428.8, 440.2, 1.8, 8.5, 0.0, 16.2, C["brick_dk"], "tex_brick")
    # Recessed industrial elevator/lightwell back channel & horizontal steel tie-beams
    b.box(429.7, 439.8, 1.55, 1.8, 0.0, 14.8, C["steel_dk"], "tex_corrugated")
    for zz in (2.8, 5.6, 8.4, 11.2, 14.0):
        b.box(429.4, 440.0, 1.35, 1.6, zz - 0.14, zz + 0.14, C["steel"], "tex_metal")
        card_at(b, "xbrace", 434.8, zz - 2.4, 1.3, scale=depth_scale(1.3), col=(0.68, 0.70, 0.78))
    strip(b, "ladder_long", 429.9, 431.0, 0.4, 13.8, 1.3, scale=depth_scale(1.3))
    for lx, lz, hexcol_ in (
        (432.0, 1.8, "ffc46b"),
        (437.2, 4.6, "3ff0ff"),
        (432.5, 7.2, "ffc46b"),  # 5F mid-shaft window landing
        (437.0, 10.4, "3ff0ff"),
        (434.5, 13.4, "ff9a3c"),  # shaft exit onto West Rooftop
    ):
        b.lamp(lx, 0.5, lz, hexcol_, 6.8, 1.15)
    b.ao_ground = None


def dress_rooftop3d(b):
    """Multi-building Rooftop Crossing & Beacon Relay Plaza (x 440 to 520 m, z 14.0 m)."""
    zr = ROOF_Z
    dx = ROOF_SHIFT
    b.ao_ground = zr
    # Roof 1: West Tenement (362+dx to 378+dx m)
    water_tank(b, 366.0 + dx, zr, 4.5)
    card_at(b, "tarp", 370.5 + dx, zr, 2.2, scale=depth_scale(2.2))
    card_at(b, "smoke_vent", 374.2 + dx, zr, 1.6, scale=1.0)
    for x, piece in ((364.0 + dx, "antenna_b"), (372.0 + dx, "dish_a"), (376.8 + dx, "antenna_c")):
        roof_gear(b, piece, x, zr, 4.0)
    beacon(b, 377.6 + dx, zr + 1.2, 0.8)
    b.lamp(377.4 + dx, -0.3, zr + 1.4, "ff5a5a", 5.5, 0.9)

    # Chasm 1 & Chasm 2 lower canyon roofs kept well BELOW zr so chasm bridges silhouette against open sky & cityscape
    for cx0, cx1 in ((377.5 + dx, 387.0 + dx), (403.8 + dx, 412.2 + dx)):
        b.box(cx0, cx1, 12.0, 20.0, -6.0, zr - 3.6, C["brick_dk"], "tex_brick")
        b.lamp((cx0 + cx1) / 2, 0.4, zr + 0.6, "3ff0ff", 7.5, 0.95)

    # Roof 2: Mid Tenement & Penthouse Dish Loft
    beacon(b, 386.9 + dx, zr + 1.2, 0.8)
    ref_props.power_box(b, 389.5 + dx, 1.2, zr, 1.5)
    card_at(b, "smoke_vent", 400.5 + dx, zr, 1.8, scale=1.0)
    water_tank(b, 402.0 + dx, zr, 4.8)
    for x, piece in ((388.5 + dx, "dish_b"), (395.6 + dx, "radar"), (403.2 + dx, "antenna_d")):
        z_mount = zr + 4.15 if 393.5 + dx <= x <= 397.5 + dx else zr
        roof_gear(b, piece, x, z_mount, 2.2 if 393.5 + dx <= x <= 397.5 + dx else 4.0)
    b.lamp(395.6 + dx, -0.2, zr + 4.6, "ffc46b", 6.0, 1.15)  # highlights the Petal Jump dish loft
    beacon(b, 404.1 + dx, zr + 1.2, 0.8)

    # Roof 3: Relay Plaza & Final Stand
    beacon(b, 411.9 + dx, zr + 1.2, 0.8)
    water_tank(b, 415.0 + dx, zr, 4.5)
    card_at(b, "tarp", 419.5 + dx, zr, 2.2, scale=depth_scale(2.2))
    ref_props.power_box(b, 424.5 + dx, 1.2, zr, 1.5)
    card_at(b, "smoke_vent", 427.5 + dx, zr, 1.8, scale=1.0)
    for bx in (413.5 + dx, 428.0 + dx):  # rooftop ambush perimeter lamps
        b.lamp(bx, -0.4, zr + 1.8, "ff7a3c", 6.5, 1.1)
    for x, piece in ((413.0 + dx, "antenna_b"), (422.0 + dx, "dish_b"), (437.5 + dx, "antenna_a"),
                         (439.5 + dx, "radar"), (430.0 + dx, "dish_c")):
        roof_gear(b, piece, x, zr, 4.0)

    relay_mast(b, X(RELAY["x"]), zr)
    for dxx, piece, hexcol_ in ((-2.4, "coil_cyan", "3ff0ff"), (2.4, "coil_pink", "ff5cb8")):
        card_at(b, piece, X(RELAY["x"]) + dxx, zr, 1.4, scale=1.05, mode="glow")
        b.lamp(X(RELAY["x"]) + dxx, 0.6, zr + 1.0, hexcol_, 5.5, 1.1)
    beacon(b, 436.0 + dx, zr + 3.6, 5.4)
    neon_sign(b, 437.0 + dx, zr + 1.5, 0.8, 3.0, "n_cyan", y=5.5, piece="sign_relay")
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
    "mag_van": lambda b: painted_van(b, wrecked=False),
    "mag_van_wreck": lambda b: painted_van(b, wrecked=True),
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
