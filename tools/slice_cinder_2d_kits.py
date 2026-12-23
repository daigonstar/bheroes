"""Build 32-bit PS1 1x textures (0.05 m/texel = 2 game px/texel) for 3D platforms
and 3D wall-recessed doors/windows in assets/textures/cinder_ward/, plus 2x-pixel
cutaway room interiors in assets/tiles/cinder_ward/rooms/.

Needs only Pillow (`pip install pillow`):
    python3 tools/slice_cinder_2d_kits.py
"""
from collections import deque
import os

from PIL import Image, ImageEnhance

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.join(ROOT, "art_source", "tilesets", "cinder_ward")
OUT_ROOM = os.path.join(ROOT, "assets", "tiles", "cinder_ward", "rooms")
OUT_TEX = os.path.join(ROOT, "assets", "textures", "cinder_ward")
PIECES_JSON = os.path.join(ROOT, "assets", "tiles", "cinder_ward", "pieces.json")


def key_chroma_green(im: Image.Image) -> Image.Image:
    """Remove #00ff00 background and suppress JPEG green edge spill."""
    im = im.convert("RGBA")
    w, h = im.size
    raw = im.tobytes()
    out = bytearray(len(raw))
    for i in range(0, len(raw), 4):
        r, g, b = raw[i], raw[i + 1], raw[i + 2]
        rb_max = r if r >= b else b
        excess = g - rb_max
        if g > 115 and excess > 42:
            a = 0
            g_clean = rb_max
        elif excess > 10:
            a = max(0, min(255, round(255.0 * (42.0 - excess) / 32.0)))
            g_clean = min(g, rb_max + 4)
        else:
            a = 255
            g_clean = min(g, rb_max + 4) if excess > 8 else g
        out[i], out[i + 1], out[i + 2], out[i + 3] = r, g_clean, b, a
    return Image.frombytes("RGBA", (w, h), bytes(out))


def shrink_rgba(im: Image.Image, size: tuple[int, int], a_thresh: int = 115, colours: int = 32,
                contrast: float = 1.15, brightness: float = 1.08) -> Image.Image:
    """Premultiplied box downscale + hard alpha + 32-bit palette quantise."""
    w, h = im.size
    raw = im.tobytes()
    pm = bytearray(len(raw))
    for i in range(0, len(raw), 4):
        a = raw[i + 3]
        pm[i] = (raw[i] * a) // 255
        pm[i + 1] = (raw[i + 1] * a) // 255
        pm[i + 2] = (raw[i + 2] * a) // 255
        pm[i + 3] = a
    small = Image.frombytes("RGBA", (w, h), bytes(pm)).resize(size, Image.BOX)
    sraw = small.tobytes()
    rgb_buf = bytearray((len(sraw) // 4) * 3)
    a_buf = bytearray(len(sraw) // 4)
    for px in range(len(a_buf)):
        i, j = px * 4, px * 3
        al = sraw[i + 3]
        if al > 0:
            rgb_buf[j] = min(255, (sraw[i] * 255) // al)
            rgb_buf[j + 1] = min(255, (sraw[i + 1] * 255) // al)
            rgb_buf[j + 2] = min(255, (sraw[i + 2] * 255) // al)
        a_buf[px] = 255 if al >= a_thresh else 0
    rgb_img = Image.frombytes("RGB", size, bytes(rgb_buf))
    if brightness != 1.0:
        rgb_img = ImageEnhance.Brightness(rgb_img).enhance(brightness)
    if contrast != 1.0:
        rgb_img = ImageEnhance.Contrast(rgb_img).enhance(contrast)
    q_img = rgb_img.quantize(colors=colours, method=Image.Quantize.MEDIANCUT).convert("RGB")
    q_img.putalpha(Image.frombytes("L", size, bytes(a_buf)))
    return q_img


def shrink_opaque(im: Image.Image, size: tuple[int, int], colours: int = 32,
                  contrast: float = 1.12, brightness: float = 1.0) -> Image.Image:
    small = im.convert("RGB").resize(size, Image.BOX)
    if brightness != 1.0:
        small = ImageEnhance.Brightness(small).enhance(brightness)
    if contrast != 1.0:
        small = ImageEnhance.Contrast(small).enhance(contrast)
    return small.quantize(colors=colours, method=Image.Quantize.MEDIANCUT).convert("RGB")


def find_components(im: Image.Image, expected_rows: list[int]) -> list[tuple[int, int, int, int]]:
    w, h = im.size
    alpha = im.getchannel("A")
    step = 4
    gw, gh = w // step, h // step
    small_a = alpha.resize((gw, gh), Image.BOX).tobytes()
    visited = bytearray(gw * gh)
    boxes = []
    offsets = [(dx, dy) for dy in range(-2, 3) for dx in range(-2, 3) if (dx or dy)]
    for gy in range(gh):
        for gx in range(gw):
            idx = gy * gw + gx
            if visited[idx] or small_a[idx] < 40:
                continue
            visited[idx] = 1
            q = deque([(gx, gy)])
            min_x = max_x = gx
            min_y = max_y = gy
            area = 0
            while q:
                cx, cy = q.popleft()
                area += 1
                min_x, max_x = min(min_x, cx), max(max_x, cx)
                min_y, max_y = min(min_y, cy), max(max_y, cy)
                for dx, dy in offsets:
                    nx, ny = cx + dx, cy + dy
                    if 0 <= nx < gw and 0 <= ny < gh:
                        nidx = ny * gw + nx
                        if not visited[nidx] and small_a[nidx] >= 40:
                            visited[nidx] = 1
                            q.append((nx, ny))
            if area < 35:
                continue
            x0, y0 = max(0, min_x * step - 8), max(0, min_y * step - 8)
            x1, y1 = min(w, (max_x + 1) * step + 8), min(h, (max_y + 1) * step + 8)
            sub = alpha.crop((x0, y0, x1, y1)).point(lambda p: 255 if p >= 120 else 0)
            bb = sub.getbbox()
            if bb:
                boxes.append((x0 + bb[0], y0 + bb[1], x0 + bb[2], y0 + bb[3]))

    boxes.sort(key=lambda b: (b[1] + b[3]) * 0.5)
    ordered, cursor = [], 0
    for count in expected_rows:
        row = sorted(boxes[cursor:cursor + count], key=lambda b: b[0])
        ordered.extend(row)
        cursor += count
    return ordered


def fill_opaque_from_rgba(im: Image.Image, bg=(58, 62, 74)) -> Image.Image:
    """Composite an RGBA crop onto a dark metallic backing so tiling 3D tex_* has no alpha holes."""
    base = Image.new("RGBA", im.size, (*bg, 255))
    base.alpha_composite(im)
    return base.convert("RGB")


def process_3d_platform_textures(extra_pieces: dict):
    os.makedirs(OUT_TEX, exist_ok=True)
    rgba = key_chroma_green(Image.open(os.path.join(SRC, "platforms_sheet.jpg")))
    boxes = find_components(rgba, [2, 2, 3, 1])
    catwalk_box, sky_box, balc_box, awn_box, ac_box, crate_box, dump_box, trans_box = boxes

    # 1. Tiling opaque 32-bit 1x textures (0.05 m/texel -> 40 px = 2.0 m) for 3D platform hulls:
    # - plat_grate: crop interior metal grating of catwalk (excluding slanted end-caps)
    cw_crop = rgba.crop(catwalk_box)
    cw_w, cw_h = cw_crop.size
    grate_sub = cw_crop.crop((round(cw_w * 0.12), round(cw_h * 0.04), round(cw_w * 0.88), round(cw_h * 0.46)))
    shrink_opaque(fill_opaque_from_rgba(grate_sub, (72, 78, 92)), (64, 32), colours=24,
                  contrast=1.22, brightness=1.15).save(os.path.join(OUT_TEX, "plat_grate.png"))

    # - plat_beam: bolted gunmetal + cyan-trimmed skybridge side girder (centre tileable span)
    sk_crop = rgba.crop(sky_box)
    sk_w, sk_h = sk_crop.size
    beam_sub = sk_crop.crop((round(sk_w * 0.12), round(sk_h * 0.14), round(sk_w * 0.88), round(sk_h * 0.96)))
    shrink_opaque(fill_opaque_from_rgba(beam_sub, (64, 70, 84)), (64, 24), colours=28,
                  contrast=1.2, brightness=1.12).save(os.path.join(OUT_TEX, "plat_beam.png"))

    # - plat_awning: striped burnt-orange & teal canvas fabric (centre tileable span)
    aw_crop = rgba.crop(awn_box)
    aw_w, aw_h = aw_crop.size
    awn_sub = aw_crop.crop((round(aw_w * 0.14), round(aw_h * 0.08), round(aw_w * 0.86), round(aw_h * 0.78)))
    shrink_opaque(fill_opaque_from_rgba(awn_sub, (120, 64, 44)), (64, 32), colours=24,
                  contrast=1.18, brightness=1.08).save(os.path.join(OUT_TEX, "plat_awning.png"))

    # 2. Cutout 1x 32-bit cards (0.05 m/texel; registered in pieces.json at 2x game pixels):
    card_specs = [
        ("plat_truss", cw_crop.crop((round(cw_w * 0.08), round(cw_h * 0.34), round(cw_w * 0.92), cw_h)), (80, 14)),
        ("plat_balcony_rail", rgba.crop(balc_box), (80, 22)),
        ("plat_awning_valance", aw_crop.crop((round(aw_w * 0.10), round(aw_h * 0.62), round(aw_w * 0.90), aw_h)), (64, 10)),
        ("plat_ac", rgba.crop(ac_box), (26, 19)),
        ("plat_crate", rgba.crop(crate_box), (28, 20)),
        ("plat_dumpster", rgba.crop(dump_box), (32, 22)),
        ("plat_transformer", rgba.crop(trans_box), (56, 28)),
    ]
    for name, crop_im, sz_1x in card_specs:
        out = shrink_rgba(crop_im, sz_1x, colours=28, contrast=1.18, brightness=1.08)
        out.save(os.path.join(OUT_TEX, f"{name}.png"))
        extra_pieces[name] = {"size": [sz_1x[0] * 2, sz_1x[1] * 2], "cell_offset": [0, 0]}
        print(f"  3D card {name}.png -> 1x {out.size}")


def process_3d_door_textures(extra_pieces: dict):
    rgba = key_chroma_green(Image.open(os.path.join(SRC, "doors_sheet.jpg")))
    boxes = find_components(rgba, [3, 3])
    # Trim ragged outer brick borders on tenement door/window so they recess cleanly into 3D wall frames!
    specs = [
        ("door3d_noodle", (0.04, 0.02, 0.96, 0.99), (34, 44)),
        ("door3d_ticket", (0.03, 0.02, 0.97, 0.99), (32, 44)),
        ("door3d_tenement", (0.16, 0.04, 0.84, 0.99), (30, 44)),
        ("win3d_noodle", (0.02, 0.02, 0.98, 0.98), (36, 28)),
        ("win3d_ticket", (0.03, 0.02, 0.97, 0.98), (28, 30)),
        ("win3d_tenement", (0.17, 0.05, 0.83, 0.96), (26, 32)),
    ]
    for (name, (fx0, fy0, fx1, fy1), sz_1x), (x0, y0, x1, y1) in zip(specs, boxes):
        sub = rgba.crop((x0, y0, x1, y1))
        sw, sh = sub.size
        trimmed = sub.crop((round(sw * fx0), round(sh * fy0), round(sw * fx1), round(sh * fy1)))
        out = shrink_rgba(trimmed, sz_1x, colours=28, contrast=1.15, brightness=1.05)
        out.save(os.path.join(OUT_TEX, f"{name}.png"))
        extra_pieces[name] = {"size": [sz_1x[0] * 2, sz_1x[1] * 2], "cell_offset": [0, 0]}
        print(f"  3D portal {name}.png -> 1x {out.size}")


def process_rooms_2x():
    """Downscale interior rooms to 1x art pixels (32 colours) then scale 2x NEAREST
    so every room pixel matches the 2x2 game-pixel density of the tileset and 3D set."""
    os.makedirs(OUT_ROOM, exist_ok=True)
    room_specs = [
        ("room_noodle.jpg", "noodle_room.png", (0.02, 0.02, 0.98, 0.89), (210, 115)),
        ("room_ticket.jpg", "ticket_room.png", (0.02, 0.05, 0.98, 0.88), (230, 105)),
        ("room_apt.jpg", "apt_room.png", (0.02, 0.04, 0.98, 0.93), (230, 105)),
    ]
    for src_fn, dst_fn, (fx0, fy0, fx1, fy1), sz_1x in room_specs:
        im = Image.open(os.path.join(SRC, src_fn))
        w, h = im.size
        crop = im.crop((round(w * fx0), round(h * fy0), round(w * fx1), round(h * fy1)))
        art_1x = shrink_opaque(crop, sz_1x, colours=36, contrast=1.08, brightness=0.92)
        game_2x = art_1x.resize((sz_1x[0] * 2, sz_1x[1] * 2), Image.NEAREST)
        game_2x.save(os.path.join(OUT_ROOM, dst_fn))
        print(f"  2x room {dst_fn} -> {game_2x.size} (from 1x {sz_1x})")


def process_cityscape():
    im = Image.open(os.path.join(SRC, "cityscape_atlas.jpg"))
    w, h = im.size
    mx, my = w // 2, h // 2
    pad = 10
    quads = [
        ("city_megatower.png", (pad, pad, mx - pad, my - pad)),
        ("city_tenement.png", (mx + pad, pad, w - pad, my - pad)),
        ("city_industrial.png", (pad, my + pad, mx - pad, h - pad)),
        ("spire_armor.png", (mx + pad, my + pad, w - pad, h - pad)),
    ]
    for dst_fn, box in quads:
        out = shrink_opaque(im.crop(box), (128, 128), colours=32)
        out.save(os.path.join(OUT_TEX, dst_fn))


def main():
    import json
    with open(PIECES_JSON) as f:
        manifest = json.load(f)
    process_3d_platform_textures(manifest)
    process_3d_door_textures(manifest)
    with open(PIECES_JSON, "w") as f:
        json.dump(manifest, f, indent=1, sort_keys=True)
    process_rooms_2x()
    process_cityscape()


if __name__ == "__main__":
    main()
