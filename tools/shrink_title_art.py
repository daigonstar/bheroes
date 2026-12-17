from PIL import Image
import numpy as np, sys
def shrink(src, size, a_thresh=110, colors=48):
    im = Image.open(src).convert('RGBA')
    a = np.array(im).astype(np.float32)
    # premultiply so transparent pixels don't bleed into colour
    a[..., :3] *= a[..., 3:4] / 255.0
    pm = Image.fromarray(a.clip(0,255).astype(np.uint8), 'RGBA').resize(size, Image.BOX)
    p = np.array(pm).astype(np.float32)
    al = p[..., 3:4]
    rgb = np.where(al > 0, p[..., :3] * 255.0 / np.maximum(al, 1), 0)
    out = np.dstack([rgb.clip(0,255), np.where(al[..., 0] >= a_thresh, 255, 0)]).astype(np.uint8)
    img = Image.fromarray(out, 'RGBA')
    q = img.convert('RGB').quantize(colors=colors, method=Image.Quantize.MEDIANCUT).convert('RGB')
    q = np.dstack([np.array(q), out[..., 3]])
    return Image.fromarray(q.astype(np.uint8), 'RGBA')
logo_src = '/mnt/user-data/uploads/9eea8062-image.png'
im = Image.open(logo_src).crop((470, 40, 3340, 975)); im.save('/tmp/art/logo_crop.png')
for w in [240, 300, 340]:
    h = round(935 * w / 2870)
    shrink('/tmp/art/logo_crop.png', (w, h)).save(f'/tmp/art/logo_{w}.png')
shrink('/mnt/user-data/uploads/2cb5fa77-image.png', (640, 360), colors=40).save('/tmp/art/fg.png')
