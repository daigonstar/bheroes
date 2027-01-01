"""Build the bunker's small props (cushions, buckets, the lucky cat) as 3D models.

Each picture in assets/decor/hub becomes assets/3d/hub/props/<name>.glb, shaped by
solid_props.py. HubProp picks the model up by the picture's name. For a new prop, add
the picture, say below what shape it is, and run:

    python tools/blender/build_hub_props.py [name ...]      (needs `pip install bpy`)
"""
import glob
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cinder_ward as cw
import build_hub as hub
import solid_props

DECOR = os.path.join(cw.ROOT, "assets", "decor", "hub")
OUT = os.path.join(cw.ROOT, "assets", "3d", "hub", "props")
ROUND, BACK, FRONT, HEAP = "round", "back", "front", "tree"
SHAPES = {
    "aegis_core": (BACK, .3), "ammo_case": (BACK, .35), "bath_stool": (BACK, .3), "boots_pair": (ROUND, .14),
    "cable_coil": (ROUND, .06), "card_game": (ROUND, .03), "floor_cushion": (ROUND, .16), "guitar": (BACK, .1),
    "hanging_plant": (HEAP, .2), "potted_plant": (HEAP, .22), "sauce_caddy": (BACK, .18), "tin_radio": (BACK, .16),
    "takeout_boxes": (BACK, .2), "wall_choir_banner": (ROUND, .05), "wall_cure": (FRONT, .06), "wall_line_map": (FRONT, .06),
    "wall_missing": (FRONT, .02), "wall_red_circuit": (FRONT, .12), "wall_wanted": (FRONT, .06), "towel_pile": (BACK, .3),
    "hanging_ladles": (ROUND, .07), "floor_lamp": (ROUND, .14), "line_spool": (ROUND, .24),
}  # anything else is rounded


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    cw.piece_size("crates")  # makes it read pieces.json
    solid_props.mask_of("crates")
    names = argv or [os.path.basename(p)[:-4] for p in sorted(glob.glob(os.path.join(DECOR, "*.png")))]
    solid_props.PARTS.clear()
    made = 0
    for name in names:
        if name.startswith("foreground_"):
            continue  # black shapes that slide past in front of the room
        path = os.path.join(DECOR, name + ".png")
        w, h = hub.png_size(path)
        cw._PIECES[name] = {"size": [w * 2, h * 2]}
        solid_props._masks.pop(name, None)
        solid_props._masks[None][name] = path
        solid_props.SHAPES[name] = SHAPES.get(name, (ROUND, .2))
        cw.clear_scene()
        b = cw.Builder(name, chunked=False)
        k = 1.0 / cw.PPM  # a picture pixel is a game pixel
        left = -(w // 2) * k
        b.card(left, left + w * k, 0.0, h * k, 0.0, name)
        b.to_objects(cw.make_materials())
        cw.export_glb(os.path.join(OUT, name + ".glb"))
        made += 1
    print(f"props: {made} in {OUT}")


if __name__ == "__main__":
    main()
