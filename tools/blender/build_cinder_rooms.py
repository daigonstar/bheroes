"""Build the three rooms you can walk into from Cinder Ward's streets: the noodle
shop, the ticket office and Apartment 3B.

    blender --background --python tools/blender/build_cinder_rooms.py
    python tools/blender/build_cinder_rooms.py           # with `pip install bpy`

Reads  levels/cinder_ward/layout.json   (Godot writes it when you save the scene)
Writes assets/3d/cinder_ward/cinder_rooms_set.glb
       art_source/blender/cinder_rooms_set.blend

The rooms float high above the street, so each one is wrapped in a dark frame
that hides the city. The furniture is the bunker's (build_hub.py), in this
ward's colours. Every x below is in metres from the room's left wall.
"""
import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_side as side  # noqa: E402
import build_cinder_ward as cw  # noqa: E402
import build_hub as hub  # noqa: E402
import bpy  # noqa: E402
from build_cinder_ward import C, WHITE, X, Z, hexcol, strip  # noqa: E402
from build_hub import N, WOOD, WOOD_DK, WOOD_LT, panel  # noqa: E402

OUT = os.path.join(cw.ROOT, "assets", "3d", "cinder_ward", "cinder_rooms_set.glb")
BACK = 3.4
DARK = (0.006, 0.005, 0.011)
PLASTER = (0.34, 0.29, 0.25)


def shell(b, w, h, floor_tex, floor_col, wall_tex, wall_col, trim_col):
    """Floor, back wall, side walls and ceiling, cut open at the front."""
    b.box(-0.5, w + 0.5, -0.62, BACK, -0.3, 0.0, floor_col, floor_tex)
    b.box(-0.5, w + 0.5, -0.66, -0.62, -0.3, 0.0, trim_col, "tex_planks_dark" if floor_tex == "tex_planks" else "tex_metal")
    b.box(-0.5, w + 0.5, BACK, BACK + 0.3, 0.0, h, wall_col, wall_tex)
    b.box(-0.5, 0.0, -0.66, BACK, 0.0, h, tuple(c * 0.8 for c in wall_col), wall_tex)
    b.box(w, w + 0.5, -0.66, BACK, 0.0, h, tuple(c * 0.8 for c in wall_col), wall_tex)
    b.box(-0.5, w + 0.5, -0.66, BACK, h, h + 0.3, trim_col, "tex_planks_dark" if floor_tex == "tex_planks" else "tex_metal")
    b.box(0.0, w, BACK - 0.06, BACK, 0.0, 0.18, trim_col, "lit")
    far = 9.5  # the dark around it: a screen's width each way
    for x0, x1, z0, z1 in ((-far - 6, -0.5, -far, h + far), (w + 0.5, w + far + 6, -far, h + far), (-0.5, w + 0.5, -far, -0.3), (-0.5, w + 0.5, h + 0.3, h + far)):
        bm = cw.Builder.box
        bm(b, x0, x1, -0.72, -0.6, z0, z1, DARK, "neon", 0)


def way_out(b, x, theme, z=0.0, window=False, hexc="ffb060"):
    """The doorway or window back to the street, on the back wall."""
    piece = ("win3d_" if window else "door3d_") + theme
    pw, ph = cw.piece_size(piece)
    w, h = pw * cw.TEXEL_M, ph * cw.TEXEL_M
    zb = z + (0.25 if window else 0.0)
    b.box(x - w / 2 - 0.14, x + w / 2 + 0.14, BACK - 0.14, BACK, zb, zb + h + 0.14, WOOD_DK if theme != "ticket" else C["steel_dk"], "tex_planks_dark" if theme != "ticket" else "tex_metal")
    b.card(x - w / 2, x + w / 2, zb, zb + h, BACK - 0.16, piece, "cut")
    if window:
        b.box(x - w / 2 - 0.2, x + w / 2 + 0.2, BACK - 0.3, BACK, zb - 0.1, zb, WOOD if theme != "ticket" else C["steel"])
    else:
        cw.doorstep(b, x, BACK - 0.16, z, w)
    b.lamp(x, BACK - 0.9, zb + h * 0.6, hexc, 4.5, 1.1)


def noodle(b, w, h):
    shell(b, w, h, "tex_planks", N(0.9), "tex_plaster_old", PLASTER, WOOD_DK)
    for x in (0.0, 5.6, w - 0.2):  # posts and beams
        b.box(x, x + 0.2, BACK - 0.14, BACK, 0.0, h, WOOD_DK, "tex_planks_dark")
    for z in (2.95, h - 0.5):
        b.box(0.0, w, BACK - 0.12, BACK, z, z + 0.16, WOOD_DK, "tex_planks_dark")
    for x in (1.2, 3.8, 6.4, 9.0):
        b.box(x, x + 0.18, -0.5, BACK, h - 0.24, h, WOOD_DK, "tex_planks_dark")
    way_out(b, 2.4, "noodle")
    # the loft you climb to, and the window over the lane
    lz = Z(-1534) - Z(-1450)
    b.box(6.0, 10.0, -0.5, BACK, lz - 0.2, lz - 0.05, WOOD_DK, "tex_planks_dark")
    b.box(5.96, 10.04, -0.54, BACK, lz - 0.05, lz, N(1.5), "tex_planks")
    b.box(5.96, 10.04, -0.57, -0.54, lz - 0.2, lz, WOOD_LT)
    b.box(6.05, 6.17, -0.4, -0.28, 0.0, lz - 0.2, WOOD_DK, "tex_planks_dark")
    b.box(9.85, 9.97, -0.4, -0.28, 0.0, lz - 0.2, WOOD_DK, "tex_planks_dark")
    way_out(b, 8.375, "noodle", lz, True, "8aa8ff")
    # the kitchen side, under the loft; the long wall with the menu stays clear behind the note
    hub.noodle_counter(b, 7.4, 2.0, 0.0, 4.0)
    for x in (5.9, 6.9, 7.9):
        hub.bar_stool(b, x, 1.35, 0.0)
    panel(b, "menu_board", 4.55, 1.5, BACK - 0.08, 1.5)
    hub.goods_shelf(b, 0.75, BACK - 0.5, 0.0)
    for x, z, lit in ((4.4, h - 0.2, True), (6.9, lz - 0.22, True), (1.1, h - 0.2, False)):
        hub.paper_lantern(b, x, 1.6, z, "ffb060", r=0.2, light=lit, drop=0.3 if z > 3 else 0.04)
    b.lamp(4.8, -0.6, 2.0, "ffb878", 7.0, 1.5)
    b.lamp(8.6, -0.4, lz + 1.6, "ffb878", 6.0, 1.3)


def ticket(b, w, h):
    shell(b, w, h, "tex_plate", C["concrete"], "tex_tunnel_tiles", C["concrete"], C["steel_dk"])
    way_out(b, 10.6, "ticket", hexc="3ff0ff")
    way_out(b, 5.5, "ticket", window=True, hexc="8aa8ff")
    # the counter with its glass, closed for good; the light still works
    b.box(0.6, 4.3, 1.9, 2.5, 0.0, 1.0, C["steel_dk"], "tex_metal")
    b.box(0.5, 4.4, 1.82, 2.55, 1.0, 1.08, C["steel"], "tex_plate")
    for i in range(3):
        x = 0.7 + i * 1.22
        b.box(x, x + 0.06, 2.3, 2.36, 1.08, 2.5, C["steel"])
        b.box(x + 0.06, x + 1.16, 2.32, 2.34, 1.5, 2.44, tuple(v * 0.16 for v in C["n_cyan"]), "neon", pane="pane_glass")
    b.box(0.6, 4.42, 2.26, 2.4, 2.5, 2.62, C["steel"])
    cw.neon_sign(b, 2.5, 3.1, 2.0, 0.55, "n_cyan", y=BACK - 0.05, piece="sign_tickets")
    for x, scr in ((7.3, "screen_static"), (8.1, "screen_text")):
        hub.monitor(b, x, 2.45, 0.86, scr)
    b.box(6.8, 8.7, 2.0, 2.9, 0.78, 0.86, C["steel"], "tex_plate")
    hub.legs(b, 6.85, 8.65, 2.05, 2.85, 0.0, 0.78, 0.04, C["steel_dk"])
    strip(b, "pipe_run", 0.0, w, h - 1.1, h - 0.1, BACK - 0.1, scale=cw.depth_scale(BACK))
    for x, c, e in ((2.4, "9fe0e8", 1.5), (7.8, "9fe0e8", 1.4)):
        b.box(x - 0.7, x + 0.7, 1.2, 1.36, h - 0.12, h - 0.03, hexcol(c), "neon")
        b.lamp(x, 0.2, h - 1.3, c, 7.0, e)
    r = random.Random(5)
    for i in range(12):  # tickets nobody swept up
        x, y = r.uniform(0.8, 6.5), r.uniform(0.3, 1.6)
        b.box(x, x + 0.12, y, y + 0.07, 0.0, 0.01, hexcol(r.choice(("a89a78", "8a8a90", "7a5a52"))))


def apartment(b, w, h):
    shell(b, w, h, "tex_planks", N(0.7), "tex_plaster_old", tuple(c * 0.92 for c in PLASTER), WOOD_DK)
    for x0, x1, z0, z1 in ((2.6, 4.4, 2.9, 3.9), (9.3, 11.0, 2.9, 4.2)):  # bare brick where the plaster fell
        b.box(x0, x1, BACK - 0.02, BACK, z0, z1, C["brick"], "tex_brick")
        b.box(x0 + 0.3, x1 - 0.5, BACK - 0.02, BACK, z0 - 0.3, z1 + 0.25, C["brick"], "tex_brick")
    way_out(b, 0.95, "tenement", hexc="ffbe78")
    way_out(b, 6.55, "tenement", window=True, hexc="8aa8ff")
    # the kitchen: units, a cooker, cupboards over them
    b.box(2.1, 4.2, 2.6, BACK, 0.0, 0.88, WOOD, "tex_planks")
    b.box(2.05, 4.25, 2.54, BACK, 0.88, 0.95, C["steel"], "tex_steel")
    for i in range(3):
        b.box(2.16 + i * 0.69, 2.76 + i * 0.69, 2.57, 2.6, 0.1, 0.8, WOOD_LT, "tex_planks_dark")
        b.box(2.66 + i * 0.69, 2.7 + i * 0.69, 2.54, 2.57, 0.5, 0.64, C["steel"])
    b.box(2.1, 4.2, 2.95, BACK, 1.7, 2.4, WOOD, "tex_planks")
    for i in range(3):
        b.box(2.16 + i * 0.69, 2.76 + i * 0.69, 2.92, 2.95, 1.76, 2.34, WOOD_LT, "tex_planks_dark")
    b.box(4.35, 5.15, 2.6, BACK, 0.0, 0.92, C["steel"], "tex_steel")
    b.box(4.45, 5.05, 2.57, 2.6, 0.2, 0.62, C["black"], "lit", grime=0)
    for x in (4.55, 4.95):
        b.cyl((x, 2.95, 0.94), 0.14, 0.03, "z", C["black"], 10)
    b.cyl((4.55, 2.95, 1.06), 0.16, 0.22, "z", hexcol("70604e"), 10)
    # a table laid for two, and the shelf with the exam books
    b.box(7.7, 9.3, 1.7, 2.5, 0.68, 0.76, N(1.0), "tex_planks")
    hub.legs(b, 7.75, 9.25, 1.75, 2.45, 0.0, 0.68)
    hub.bowl(b, 8.1, 2.1, 0.76, full=False)
    hub.bowl(b, 8.9, 2.1, 0.76, hexcol("2f5a7a"), full=False)
    hub.goods_shelf(b, 10.6, BACK - 0.5, 0.0, "shelf_books", 1.3)
    for x, c, e in ((3.4, "ffbe78", 1.4), (8.5, "ffbe78", 1.5)):
        hub.cage_bulb(b, x, 1.5, h, 0.7, c, 7.5, e)
    b.lamp(6.5, 1.2, 1.2, "8aa8ff", 5.0, 0.9)


ROOMS = (("NoodleInt", 400, 420, -1450, -1670, noodle), ("TicketInt", 10000, 460, -1450, -1650, ticket), ("Apt3BInt", 16560, 460, -1450, -1650, apartment))


def main():
    side.load_pieces()
    cw.clear_scene()
    mats = cw.make_materials()
    root = bpy.data.objects.new("CinderRoomsSet", None)
    bpy.context.scene.collection.objects.link(root)
    with open(cw.LAYOUT) as f:
        floors = {(s["x"], s["y"], s["w"]) for s in json.load(f)["solids"] if s["kind"] == "interior"}
    for name, x, w, floor, ceiling, fill in ROOMS:
        assert (x, floor, w) in floors, f"{name}'s floor has moved in the scene: change ROOMS to match"
        node = bpy.data.objects.new(name, None)
        node.location = (X(x), 0.0, Z(floor))
        node.parent = root
        bpy.context.scene.collection.objects.link(node)
        b = hub.Builder(name)
        fill(b, w / 40.0, (floor - ceiling) / 40.0)
        b.to_objects(mats, node)
    cw.export_glb(OUT)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(cw.BLEND_DIR, "cinder_rooms_set.blend"), compress=True)
    print("rooms: ok")


if __name__ == "__main__":
    main()
