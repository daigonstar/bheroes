"""3D props modelled from the painted reference sheets (docs/prop_reference_prompts.md).

Every sheet shows a prop from the front, from its left side and from above. Here each
prop is put together from simple solids, and every face wears the part of the sheet that
shows it. All sizes are in pixels of the sheet, so a number can be read straight off the
painting in any picture editor:

    u  across, as on the sheet        v  up from the ground
    w  deep, 0 at the front, more is further from the camera

and S is how many metres one sheet pixel is. A rect is (left, top, right, bottom).
A prop faces the camera (-Y) and stands with its middle at x, its front at y.
"""
import math
import random

STREET = "ref_cinder_market_and_street"
WALLS = "ref_cinder_walls_and_roofs"
SHRINK = 4.0  # tools/make_ref_textures.py
FRONT, SIDE, TOP, UNDER = 0.88, 0.66, 1.0, 0.42  # how light each side is painted


class Prop:
    def __init__(self, b, sheet, x, y, z, s, middle, col=(1.0, 1.0, 1.0), flip=False):
        self.b, self.sheet, self.s, self.middle, self.col = b, sheet, s, middle, col
        self.at = (x, y, z)
        self.turn = -1.0 if flip else 1.0

    def place(self, p):
        return (self.at[0] + (p[0] - self.middle) * self.s * self.turn, self.at[1] + p[1] * self.s, self.at[2] + p[2] * self.s)

    def face(self, pts, uvs, light=FRONT, glow=False, out=None):
        """One flat face. out is the way it looks, as (u, w, v); None shows it from both sides."""
        if out is None:
            self.face(pts, uvs, light, glow, (0, -1, 0))
            self.face(pts, uvs, light, glow, (0, 1, 0))
            return
        mat = ("glow_" if glow else "cut_") + self.sheet
        bm = self.b._bm(self.at[0], mat)
        world = [self.place(p) for p in pts]
        n = [0.0, 0.0, 0.0]
        for i, a in enumerate(world):  # Newell's normal
            c = world[(i + 1) % len(world)]
            n[0] += (a[1] - c[1]) * (a[2] + c[2])
            n[1] += (a[2] - c[2]) * (a[0] + c[0])
            n[2] += (a[0] - c[0]) * (a[1] + c[1])
        if n[0] * out[0] * self.turn + n[1] * out[1] + n[2] * out[2] < 0:
            world.reverse()
            uvs = list(uvs)[::-1]
        f = bm.faces.new([bm.verts.new(p) for p in world])
        cl, uv = bm.loops.layers.color["Col"], bm.loops.layers.uv["UVMap"]
        for loop, t in zip(f.loops, uvs):
            k = 1.0 if glow else light * self.b._ao(loop.vert.co.z)
            loop[cl] = tuple(1.0 if glow else min(1.0, c * k) for c in self.col) + (1.0,)
            loop[uv].uv = (t[0] / SHRINK, t[1] / SHRINK)

    def hull(self, low, high, front, side=None, top=None, under=None, back=False):
        """Six sides from two rings of corners (front left, front right, back right, back left)."""
        def r(rect, order=(3, 2, 1, 0)):
            x0, y0, x1, y1 = rect
            c = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
            return [c[i] for i in order]
        x0, y0, x1, y1 = front
        side = side or (x0, y0, x0 + (x1 - x0) * 0.12, y1)
        a, b, c, d = low
        e, f, g, h = high
        self.face([a, b, f, e], r(front), FRONT, out=(0, -1, 0))
        self.face([d, a, e, h], r(side), SIDE, out=(-1, 0, 0))  # its front edge is on the right of the painting
        self.face([c, b, f, g], r(side), SIDE, out=(1, 0, 0))
        self.face([e, f, g, h], r(top or (x0, y0, x1, y0 + (y1 - y0) * 0.12)), TOP, out=(0, 0, 1))
        if under:
            self.face([a, b, c, d], r(under), UNDER, out=(0, 0, -1))
        if back:
            self.face([d, c, g, h], r(front), SIDE, out=(0, 1, 0))

    def block(self, u0, u1, w0, w1, v0, v1, front, side=None, top=None, under=None, inset=0.0, back=False):
        i = inset
        self.hull([(u0, w0, v0), (u1, w0, v0), (u1, w1, v0), (u0, w1, v0)],
                  [(u0 + i, w0 + i, v1), (u1 - i, w0 + i, v1), (u1 - i, w1 - i, v1), (u0 + i, w1 - i, v1)],
                  front, side, top, under, back)

    def plate(self, rect, w, base, light=FRONT, glow=False, cross=False):
        """A thin thing cut out of the front view: cloth, a tag, a rope. base is the sheet's ground line."""
        x0, y0, x1, y1 = rect
        v0, v1 = base - y1, base - y0
        uvs = [(x0, y1), (x1, y1), (x1, y0), (x0, y0)]
        self.face([(x0, w, v0), (x1, w, v0), (x1, w, v1), (x0, w, v1)], uvs, light, glow)
        if cross:
            m, h = (x0 + x1) / 2.0, (x1 - x0) / 2.0
            pts = [(m, w - h, v0), (m, w + h, v0), (m, w + h, v1), (m, w - h, v1)]
            for out in ((-1, 0, 0), (1, 0, 0)):
                self.face(pts, uvs, light * 0.85, glow, out)

    def turned(self, cu, w, rings, base, glow=False, sides=10, cap=None):
        """A round thing on an upright axis at u = cu. rings are (y on the sheet, radius), top first.
        The front view wraps round it. cap = (middle x, middle y, radius x, radius y) paints its top."""
        def spot(k, ring):
            a = 2 * math.pi * (k + 0.5) / sides
            return (cu + math.sin(a) * ring[1], w - math.cos(a) * ring[1], base - ring[0]), (cu + math.sin(a) * ring[1] * 0.96, ring[0])
        for hi, lo in zip(rings, rings[1:]):
            for k in range(sides):
                quad = [spot(k, lo), spot(k + 1, lo), spot(k + 1, hi), spot(k, hi)]
                if hi[1] < 0.5:
                    quad = quad[:3]
                a = 2 * math.pi * (k + 1) / sides
                slope = (lo[1] - hi[1]) / max(1.0, math.hypot(lo[1] - hi[1], lo[0] - hi[0]))
                light = 0.70 + 0.18 * math.cos(a) + 0.14 * slope
                self.face([q[0] for q in quad], [q[1] for q in quad], light, glow, (math.sin(a), -math.cos(a), slope))
        if cap:
            ring = [spot(k, rings[0])[0] for k in range(sides)]
            uvs = [(cap[0] + math.sin(2 * math.pi * (k + 0.5) / sides) * cap[2],
                    cap[1] + math.cos(2 * math.pi * (k + 0.5) / sides) * cap[3]) for k in range(sides)]
            self.face(ring, uvs, TOP, glow, (0, 0, 1))

    def rolled(self, rings, cy, w, base, sides=10, ends=None):
        """A round thing lying across the picture: a cable drum, an axle. rings are (x on the
        sheet, radius) from left to right, cy the sheet height of its middle."""
        def spot(k, ring):
            a = 2 * math.pi * (k + 0.5) / sides
            return (ring[0], w - math.cos(a) * ring[1], base - cy - math.sin(a) * ring[1]), (ring[0], cy + math.sin(a) * ring[1] * 0.95)
        for lo, hi in zip(rings, rings[1:]):
            for k in range(sides):
                a = 2 * math.pi * (k + 1) / sides
                quad = [spot(k, lo), spot(k, hi), spot(k + 1, hi), spot(k + 1, lo)]
                way = (lo[1] - hi[1]) / max(1.0, abs(hi[0] - lo[0]))
                self.face([q[0] for q in quad], [q[1] for q in quad], 0.7 + 0.18 * math.cos(a) - 0.12 * math.sin(a), out=(way, -math.cos(a), -math.sin(a)))
        for ring, out in ((rings[0], -1), (rings[-1], 1)):
            pts = [spot(k, ring) for k in range(sides)]
            x0, y0, x1, y1 = ends or (ring[0], cy - ring[1] * 0.9, ring[0] - out * 8, cy + ring[1] * 0.9)
            self.face([q[0] for q in pts], [(x0 if q[0][1] < w else x1, y0 + (y1 - y0) * (0.5 + (q[1][1] - cy) / max(1, 2 * ring[1]))) for q in pts], SIDE, out=(out, 0, 0))

    def disc(self, cu, cy, radius, w0, w1, base, rim, sides=14):
        """A flat round thing facing the camera: a fan, a clock, a wheel. rim is a rect for its edge."""
        ring = [(math.cos(2 * math.pi * k / sides) * radius, math.sin(2 * math.pi * k / sides) * radius) for k in range(sides)]
        self.face([(cu + a, w0, base - cy + c) for a, c in ring], [(cu + a * 0.99, cy - c * 0.99) for a, c in ring], out=(0, -1, 0))
        x0, y0, x1, y1 = rim
        for (a, c), (d, e) in zip(ring, ring[1:] + ring[:1]):
            self.face([(cu + a, w0, base - cy + c), (cu + d, w0, base - cy + e), (cu + d, w1, base - cy + e), (cu + a, w1, base - cy + c)],
                      [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], SIDE + 0.3 * (c + e) / 2 / radius, out=(a + d, 0, c + e))

    def bar(self, path, thick, base, strip=None, w=0.0):
        """A square rod through points (x, y on the sheet) or (x, y, w). It wears what is
        painted under it, or strip, a rect that runs along it."""
        pts = [(p[0], p[2] if len(p) > 2 else w, base - p[1]) for p in path]
        h = thick / 2.0
        for i, (p, q) in enumerate(zip(pts, pts[1:])):
            d = [q[k] - p[k] for k in range(3)]
            long = math.sqrt(sum(k * k for k in d)) or 1.0
            d = [k / long for k in d]
            if abs(d[1]) < 0.8:  # mostly across the picture
                flat = math.hypot(d[0], d[2]) or 1.0
                a = (-d[2] / flat, 0.0, d[0] / flat)
                n = (d[1] * a[2] - d[2] * a[1], d[2] * a[0] - d[0] * a[2], d[0] * a[1] - d[1] * a[0])
            else:
                a, n = (0.0, 0.0, 1.0), (1.0, 0.0, 0.0)
            # A little overlap closes the bends.
            p = [p[k] - d[k] * h * 0.4 for k in range(3)] if i else p
            corner = [(a, n, 1, -1), (a, n, 1, 1), (a, n, -1, 1), (a, n, -1, -1)]
            ring = [[tuple(e[k] + a[k] * h * m[2] + n[k] * h * m[3] for k in range(3)) for m in corner] for e in (p, q)]
            for j in range(4):
                g = (j + 1) % 4
                quad = [ring[0][j], ring[0][g], ring[1][g], ring[1][j]]
                mid = [sum(c[k] for c in quad) / 4 - (p[k] + q[k]) / 2 for k in range(3)]
                size = math.sqrt(sum(k * k for k in mid)) or 1.0
                out = [k / size for k in mid]
                light = max(UNDER, SIDE + 0.24 * out[2] - 0.22 * out[1])
                if strip:
                    x0, y0, x1, y1 = strip
                    if x1 - x0 > y1 - y0:
                        uvs = [(x0, y0), (x0, y1), (x1, y1), (x1, y0)]
                    else:
                        uvs = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
                else:
                    m = 0.8 * h
                    uvs = [(e[0] + a[0] * m * t, base - e[2] - a[2] * m * t) for e, t in ((p, 1), (p, -1), (q, -1), (q, 1))]
                self.face(quad, uvs, light, out=out)


# ------------------------------------------------------------ market and street

def lantern_post(b, x, y=0.0, z=0.0, tall=3.4, flip=False, light=True, col=(1.0, 1.0, 1.0)):
    """The street lamp: an iron post with a paper lantern on a bent arm."""
    p = Prop(b, STREET, x, y, z, tall / 490.0, 126, col, flip)
    g = 557
    p.turned(126, 0, [(66, 5), (72, 14), (82, 18), (92, 16), (96, 11), (116, 12), (118, 18), (148, 18), (150, 13), (188, 13),
                      (190, 17), (204, 17), (206, 13), (426, 13), (430, 23), (440, 23), (522, 28), (528, 37), (555, 37)], g, sides=8)
    p.bar([(142, 133), (190, 129), (245, 103), (308, 102), (322, 92)], 11, g)
    p.bar([(139, 194), (152, 170), (186, 142)], 8, g)
    p.plate((267, 90, 311, 154), 0, g, cross=True)
    p.turned(289, 0, [(152, 22), (166, 23), (170, 34), (186, 49), (205, 55), (226, 55), (246, 48), (262, 33), (266, 21), (277, 21)],
             g, glow=True, cap=(289, 160, 14, 4))
    p.plate((277, 276, 303, 347), 0, g, cross=True)
    p.plate((163, 120, 186, 237), -8, g)
    p.plate((196, 112, 218, 190), -8, g)
    if light:
        lx, ly, lz = p.place((289, -70, g - 230))
        b.lamp(lx, ly, lz, "ffb15c", 7.0, 1.35)


def door_bench(b, x, y=0.0, z=0.0, wide=2.0, col=(1.0, 1.0, 1.0)):
    p = Prop(b, STREET, x, y, z, wide / 528.0, 688, col)
    for u, rect in ((458, (459, 460, 577, 554)), (800, (801, 460, 917, 554))):
        p.block(u, u + 119, 25, 171, 0, 101, rect, (619, 1013, 758, 1105))
    p.block(425, 951, 0, 196, 100, 121, (428, 440, 948, 455), (588, 990, 790, 1007), (430, 1230, 946, 1418), (430, 1230, 946, 1418))
    p.block(784, 922, 20, 172, 121, 143, (775, 405, 912, 424), (622, 912, 752, 940), (797, 1262, 908, 1385), inset=9)


def crate_stack(b, x, y=0.0, z=0.0, wide=1.15, col=(1.0, 1.0, 1.0)):
    p = Prop(b, STREET, x, y, z, wide / 285.0, 1186, col)
    p.block(1044, 1328, 0, 228, 0, 145, (1046, 412, 1326, 554), (1074, 966, 1298, 1105), (1076, 1222, 1296, 1318))
    p.block(1070, 1302, 14, 214, 145, 258, (1072, 291, 1300, 401), (1085, 841, 1285, 957), (1092, 268, 1286, 284))
    # the open lid, hinged at the back
    p.hull([(1066, 6, 318), (1306, 6, 318), (1306, 216, 258), (1066, 216, 258)],
           [(1066, 2, 334), (1306, 2, 334), (1306, 214, 274), (1066, 214, 274)],
           (1070, 220, 1302, 231), (1090, 790, 1276, 800), (1078, 1222, 1298, 1328), (1092, 242, 1286, 262))
    for x0, x1 in ((1046, 1072), (1300, 1326)):
        p.plate((x0, 304, x1, 338), 110, 557)


def crate_block(b, x0, x1, z0, z1, y0=-0.47, y1=0.55, col=(1.0, 1.0, 1.0)):
    """The lower crate of the stack at any size, for the crates that heroes stand on."""
    p = Prop(b, STREET, (x0 + x1) / 2, 0.0, z0, 1.0, 0, col)
    h = (x1 - x0) / 2
    p.block(-h, h, y0, y1, 0.0, z1 - z0, (1046, 412, 1326, 554), (1074, 966, 1298, 1105), (1076, 1222, 1296, 1318))
    t = min(0.09, (z1 - z0) * 0.12)  # the lid sticks out, so its top reads as something to stand on
    p.block(-h - 0.03, h + 0.03, y0 - 0.03, y1 + 0.03, z1 - z0 - t, z1 - z0, (1074, 216, 1300, 230), (1074, 216, 1300, 230), (1076, 1222, 1296, 1318))


def dustbin(b, x, y=0.0, z=0.0, tall=1.0, col=(1.0, 1.0, 1.0)):
    p = Prop(b, STREET, x, y + tall * 0.36, z, tall / 262.0, 1537, col)
    g = 552
    p.turned(1537, 0, [(352, 98), (380, 98), (398, 93), (528, 85), (534, 88), (550, 82)], g, sides=12)
    p.turned(1537, 0, [(318, 96), (324, 105), (346, 106), (354, 99)], g, sides=12, cap=(1537, 1324, 92, 92))
    p.bar([(1503, 318), (1508, 298), (1562, 298), (1567, 318)], 9, g, strip=(1500, 1319, 1572, 1331))
    for a, c in ((1440, 1426), (1634, 1648)):
        p.bar([(a, 366), (c, 370), (c, 382), (a, 388)], 8, g, strip=(1500, 1319, 1572, 1331))


def food_stall(b, x, y=0.0, z=0.0, wide=2.6, light=True, col=(1.0, 1.0, 1.0)):
    p = Prop(b, STREET, x, y + 62 * wide / 533.0, z, wide / 533.0, 2004, col)
    g = 557
    wood = (1792, 240, 1818, 400)
    plank = (1910, 738, 2085, 746)
    p.block(1780, 2228, 0, 165, 0, 122, (1784, 440, 2224, 545), (1908, 992, 2064, 1094))
    p.block(1760, 2247, -17, 172, 120, 142, (1764, 414, 2244, 434), (1908, 962, 2084, 984), (1962, 378, 2086, 398))
    for u in (1788, 2182):  # the posts stand behind the counter
        p.block(u, u + 34, 165, 188, 0, 458, wood, (1884, 680, 1902, 1100), back=True)
        p.bar([(u + 17, 187, 165), (u + 17, 187, -40)], 14, g, plank)
        p.bar([(u + 17, 268, 165), (u + 17, 196, 0)], 12, g, plank)
    p.bar([(1722, 172, -46), (2288, 172, -46)], 16, g, (1960, 418, 2090, 430))
    p.bar([(1748, 92, 172), (2262, 92, 172)], 18, g, (1960, 418, 2090, 430))
    # the cloth, from the back rail to the front one: (sheet depth, height, half width, y on the view from above)
    rows = [(182, 462, 250, 1176), (160, 478, 251, 1194), (108, 441, 254, 1236), (58, 419, 258, 1280), (8, 407, 262, 1326), (-44, 402, 266, 1368), (-60, 390, 267, 1376)]
    for (w0, v0, h0, t0), (w1, v1, h1, t1) in zip(rows, rows[1:]):
        for lift, light_, out in ((0, 0.96 if w1 > -50 else FRONT, (0, -0.3, 1)), (-4, UNDER, (0, 0, -1))):
            p.face([(2004 - h1, w1, v1 + lift), (2004 + h1, w1, v1 + lift), (2004 + h0, w0, v0 + lift), (2004 - h0, w0, v0 + lift)],
                   [(2003 - h1 * 0.96, t1), (2003 + h1 * 0.96, t1), (2003 + h0 * 0.96, t0), (2003 - h0 * 0.96, t0)], light_, out=out)
    x0, x1 = 1738, 2271  # the scalloped edge
    p.face([(x0, -61, 336), (x1, -61, 336), (x1, -60, 391), (x0, -60, 391)], [(x0, 219), (x1, 219), (x1, 164), (x0, 164)])
    for u, out in ((1738, (-1, 0, 0)), (2271, (1, 0, 0))):
        for way in (out, (-out[0], 0, 0)):
            p.face([(u, -60, 338), (u, 30, 352), (u, 30, 412), (u, -60, 391)], [(1738, 218), (1830, 218), (1830, 166), (1738, 166)], SIDE, out=way)
    p.plate((1808, 214, 1952, 256), 168, g)
    p.plate((1948, 212, 2052, 290), -34, g)
    p.plate((2192, 238, 2260, 362), 158, g)
    p.block(1838, 1950, 30, 130, 142, 151, (1842, 393, 1948, 399), None, (1842, 393, 1948, 399))
    p.turned(1893, 80, [(338, 52), (344, 52), (348, 46), (392, 45), (396, 40)], 545, cap=(1890, 344, 36, 6))
    for u, d in ((1846, -1), (1940, 1)):
        p.bar([(u, 356, 80), (u + 14 * d, 356, 80)], 9, 545, (1500, 1319, 1572, 1331))
    p.turned(2135, -34, [(232, 5), (238, 14), (246, 16), (252, 25), (268, 30), (290, 30), (304, 25), (308, 16), (318, 14)], g, glow=True, sides=8)
    if light:
        lx, ly, lz = p.place((2080, -90, g - 290))
        b.lamp(lx, ly, lz, "ff9a50", 4.5, 0.7)


def vending(b, x, y=0.0, z=0.0, tall=1.95, light=True, col=(1.0, 1.0, 1.0)):
    p = Prop(b, STREET, x, y, z, tall / 392.0, 2502, col)
    for u in (2382, 2594):
        p.block(u, u + 28, 12, 160, 0, 16, (2384, 546, 2408, 552))
    p.block(2370, 2634, 0, 172, 15, 380, (2372, 164, 2632, 540), (2420, 718, 2584, 1090), (2376, 1236, 2630, 1366))
    p.block(2378, 2626, 6, 166, 380, 392, (2384, 122, 2620, 150), (2430, 680, 2570, 706), (2380, 1232, 2626, 1362), inset=8)
    p.block(2396, 2558, -7, 2, 52, 104, (2398, 440, 2556, 488), None, (2400, 440, 2552, 446))  # the tray sticks out
    p.block(2568, 2620, -5, 2, 176, 318, (2571, 244, 2617, 378))  # and the coin panel
    p.plate((2579, 294, 2612, 339), -6, 555, glow=True)
    if light:
        lx, ly, lz = p.place((2480, -260, 200))
        b.lamp(lx, ly, lz, "ffd2a0", 4.0, 0.35)


# ------------------------------------------------------------ walls and roofs

def caged_ac(b, x, y_wall, z, wide=1.15, col=(1.0, 1.0, 1.0), pipe=True):
    """The wall unit. z is the bottom of its cage; it hangs on the wall at y_wall."""
    s = wide / 284.0
    p = Prop(b, WALLS, x, y_wall - 183 * s, z, s, 227, col)
    g = 344
    p.block(108, 342, 16, 148, 22, 194, (112, 154, 338, 318), (174, 664, 284, 828), (114, 1226, 338, 1322), (114, 1226, 338, 1322))
    steel, rust = (100, 128, 350, 138), (134, 170, 142, 315)
    for y in (132, 337):
        p.bar([(85, y, 6), (368, y, 6)], 13, g)
        for u in (92, 361):
            p.bar([(u, y, 6), (u, y, 183)], 13, g, steel)
    for u in (92, 361):
        p.bar([(u, 132, 6), (u, 337, 6)], 13, g)
    for u in (138, 180, 226, 270, 312):
        p.bar([(u, 134, 6), (u, 335, 6)], 8, g, rust)
        p.bar([(u, 132, 6), (u, 132, 183)], 8, g, rust)
    for u in (120, 308):
        p.block(u, u + 26, 172, 183, -56, 251, (u + 3, 96, u + 24, 122))
    if pipe:
        p.bar([(168, 340, 100), (170, 372, 100), (200, 398, 100), (201, 464, 100)], 22, g)
        p.plate((263, 326, 292, 420), 0, g)


def ac_bay(b, x0, x1, z0, z1, y0, y1, col=(1.0, 1.0, 1.0)):
    """The unit without its cage, at any size, for the ones that heroes stand on."""
    p = Prop(b, WALLS, (x0 + x1) / 2, 0.0, z0, 1.0, 0, col)
    h = (x1 - x0) / 2
    p.block(-h, h, y0, y1, 0.0, z1 - z0, (110, 152, 340, 320), (174, 664, 284, 828), (114, 1226, 338, 1322), (114, 1226, 338, 1322))


def barrel_tank(b, x, z, y=3.0, tall=4.6, col=(1.0, 1.0, 1.0)):
    p = Prop(b, WALLS, x, y, z, tall / 459.0, 678, col)
    g = 492
    leg = (574, 385, 600, 485)
    for du in (-1, 1):
        for dw in (-1, 1):
            p.bar([(678 + du * 92, 362, dw * 92), (678 + du * 109, 492, dw * 109)], 28, g, leg)
    for d in (-1, 1):  # crossed boards on all four sides
        p.bar([(588, 378, d * 98), (770, 462, d * 106)], 13, g, (1400, 418, 1700, 430))
        p.bar([(768, 378, d * 98), (586, 462, d * 106)], 13, g, (1400, 418, 1700, 430))
        p.bar([(678 + d * 98, 378, -90), (678 + d * 106, 462, 92)], 13, g, (1400, 418, 1700, 430))
        p.bar([(678 + d * 98, 378, 90), (678 + d * 106, 462, -92)], 13, g, (1400, 418, 1700, 430))
    p.block(556, 802, -123, 123, 131, 159, (560, 335, 798, 358), None, (560, 335, 798, 345), (560, 335, 798, 358), back=True)
    p.turned(678, 0, [(122, 111), (165, 111), (167, 115), (190, 115), (192, 111), (256, 111), (258, 115), (284, 115), (286, 111), (333, 111)], g, sides=14)
    p.turned(678, 0, [(33, 0), (40, 12), (104, 128), (112, 128), (124, 108)], g, sides=14)
    p.bar([(786, 307, 0), (836, 307, 0), (838, 332, 0)], 15, g)
    p.bar([(816, 300, 0), (816, 278, 0)], 9, g)
    p.bar([(800, 279, 0), (832, 279, 0)], 8, g)


def power_box(b, x, y=0.0, z=0.0, tall=1.35, light=True, col=(1.0, 1.0, 1.0)):
    p = Prop(b, WALLS, x, y, z, tall / 302.0, 1131, col)
    g = 492
    p.block(1043, 1220, 18, 112, 0, 28, (1046, 468, 1217, 490), (1076, 980, 1168, 1000))
    p.block(1035, 1228, 8, 118, 27, 278, (1038, 219, 1226, 463), (1072, 730, 1174, 972))
    p.block(1052, 1212, 0, 9, 46, 260, (1054, 233, 1210, 446))  # the door
    p.block(1026, 1237, 0, 126, 276, 301, (1030, 193, 1234, 214), (1064, 702, 1186, 724), (1036, 1210, 1230, 1314))
    p.plate((1155, 246, 1195, 310), -4, g, glow=True)
    p.block(1172, 1220, -10, 0, 142, 162, (1174, 331, 1218, 349))
    for d, line in ((-1, [(1032, 268), (1006, 276), (994, 308), (992, 400), (974, 456), (946, 478), (908, 478)]),
                    (1, [(1234, 268), (1258, 278), (1271, 310), (1269, 400), (1290, 460), (1318, 478), (1358, 478)])):
        p.bar(line, 13, g, w=52)
        p.bar([(u + d * -10 if i > 1 else u, v + 32 if i < 3 else v + 6) for i, (u, v) in enumerate(line)], 12, g, (992, 300, 1000, 440), w=74)
    if light:
        lx, ly, lz = p.place((1175, -70, 215))
        b.lamp(lx, ly, lz, "ffb15c", 3.0, 0.7)


def plank_barrier(b, x, y=0.0, z=0.0, wide=1.9, col=(1.0, 1.0, 1.0)):
    p = Prop(b, WALLS, x, y, z, wide / 407.0, 1586, col)
    g = 492
    p.bar([(1417, 480, 44), (1417, 266, 44), (1436, 250, 44), (1736, 250, 44), (1755, 266, 44), (1755, 480, 44)], 21, g)
    for u in (1400, 1738):
        p.block(u, u + 34, -20, 122, 0, 14, (u + 2, 480, u + 32, 490), (1520, 988, 1656, 1000), (u + 8, 1206, u + 28, 1240))
    for y0, y1 in ((288, 346), (354, 406), (406, 460)):
        v0, v1 = g - y1, g - y0
        p.face([(1384, 10, v0), (1790, 10, v0), (1790, 10, v1), (1384, 10, v1)], [(1384, y1), (1790, y1), (1790, y0), (1384, y0)], out=(0, -1, 0))
        p.block(1389, 1785, 11, 30, v0 + 11, v1 - 11, (1400, 418, 1700, 446), (1400, 418, 1420, 446), (1600, 1282, 1780, 1298), (1600, 1282, 1780, 1298), back=True)
    p.plate((1462, 290, 1583, 386), 4, g)


def heap(p, rng, cu, view, size, rects, lumps):
    """A low mound painted from above, with loose blocks lying all over it.
    view = the sheet's top view (middle x, y, radius x, y), size = the mound (radius
    across, radius deep, height), lumps = (how many, half length, height, half depth)."""
    around, steps = 14, ((1.0, 0.0), (0.78, 0.36), (0.5, 0.7), (0.22, 0.94), (0.0, 1.0))
    wide, deep, high = size

    def spot(k, ring):
        a = 2 * math.pi * k / around
        return ((cu + math.sin(a) * wide * ring[0], -math.cos(a) * deep * ring[0], ring[1] * high),
                (view[0] + math.sin(a) * view[2] * ring[0], view[1] + math.cos(a) * view[3] * ring[0]))
    for lo, hi in zip(steps, steps[1:]):
        for k in range(around):
            q = [spot(k, lo), spot(k + 1, lo), spot(k + 1, hi), spot(k, hi)][:3 if hi[0] == 0 else 4]
            a = 2 * math.pi * (k + 0.5) / around
            p.face([i[0] for i in q], [i[1] for i in q], 0.6 + 0.12 * math.cos(a), out=(math.sin(a) * 0.6, -math.cos(a) * 0.6, 0.7))
    n, half, tall, thick = lumps
    for i in range(n):
        a, r = rng.random() * 2 * math.pi, 0.45 + 0.6 * rng.random()
        if i < n * 0.6:
            a = (rng.random() - 0.5) * math.pi * 1.1
        u, w = cu + math.sin(a) * wide * r, -math.cos(a) * deep * r
        v = max(0.0, high * 0.83 * (1 - r)) - 2
        k = 0.85 + 0.5 * rng.random()
        t, lean = rng.random() * math.pi, (rng.random() - 0.5) * 0.7
        c, d = math.cos(t), math.sin(t)
        ring = [[(u + c * m * half * k - d * o * thick * k, w + d * m * half * k + c * o * thick * k, v + hz + m * half * k * lean)
                 for m, o in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for hz in (0, tall * k)]
        if d > 0.7:  # turned far round: its end looks at the camera
            ring = [[q[3], q[0], q[1], q[2]] for q in ring]
        rect = rects[i % len(rects)]
        p.hull(ring[0], ring[1], rect, rect, (rect[0], rect[1], rect[2], rect[1] + (rect[3] - rect[1]) * 0.45), back=True)


def rubble_heap(b, x, y=0.0, z=0.0, wide=1.9, seed=1, col=(1.0, 1.0, 1.0)):
    """Bricks one by one on a low mound, with the slab of roof tiles, the pipe and the tin on top."""
    s = wide / 414.0
    col = (col[0] * 0.5, col[1] * 0.64, col[2] * 0.62)  # the painted bricks are pink up close: wet and dirty them
    p = Prop(b, WALLS, x, y + 120 * s, z, s, 2040, col)
    g, rng = 492, random.Random(seed)
    heap(p, rng, 2040, (2046, 1290, 135, 118), (180, 112, 94),
         ((1872, 456, 1932, 480), (1962, 469, 1994, 487), (2134, 420, 2182, 448), (2160, 464, 2204, 484), (2000, 440, 2024, 464), (2062, 408, 2094, 430)),
         (34, 26, 17, 15))
    # the slab of roof tiles, leaning on the heap
    p.hull([(1862, -118, 22), (1988, -126, 10), (2060, 20, 84), (1936, 30, 100)], [(1862, -122, 36), (1988, -130, 24), (2060, 16, 100), (1936, 26, 116)],
           (1880, 418, 1994, 440), (1880, 418, 1960, 440), (1904, 1256, 2036, 1380), back=True)
    p.bar([(1930, 380, 28), (2066, 396, 18)], 17, g, (1964, 326, 2050, 344))
    p.bar([(2112, 440, -20), (2134, 380, -26), (2154, 352, -40), (2196, 346, -62)], 25, g, (2150, 330, 2180, 352))
    p.hull([(2046, -98, 62), (2070, -92, 66), (2142, -128, 4), (2112, -136, 0)], [(2046, -100, 66), (2070, -94, 70), (2142, -130, 8), (2112, -138, 4)],
           (2060, 440, 2110, 446), None, (2070, 1356, 2112, 1420))
    p.plate((1852, 372, 1912, 420), 20, g)
    p.bar([(2170, 432, 10), (2222, 404, 20)], 8, g)


def wooden_door(b, x, y_wall, z=0.0, tall=2.75, light=True, col=(1.0, 1.0, 1.0), lamp_hex="ffb15c"):
    """The crooked apartment door with its brass lamp. tall is the height to the top of the frame."""
    s = tall / 392.0
    p = Prop(b, WALLS, x, y_wall - 46 * s, z, s, 2492, col)
    g = 492
    p.block(2402, 2590, 30, 46, 0, 344, (2408, 152, 2580, 489), None, (2408, 152, 2580, 158))
    for foot, head, rect in (((2368, 2412), (2357, 2406), (2368, 160, 2398, 484)), ((2580, 2619), (2586, 2628), (2590, 160, 2616, 484))):
        p.hull([(foot[0], 0, 0), (foot[1], 0, 0), (foot[1], 46, 0), (foot[0], 46, 0)],
               [(head[0], 0, 346), (head[1], 0, 346), (head[1], 46, 346), (head[0], 46, 346)], rect, (2446, 690, 2480, 990))
    p.hull([(2347, -14, 345), (2640, -14, 356), (2640, 46, 356), (2347, 46, 345)], [(2346, -14, 383), (2640, -14, 392), (2640, 46, 392), (2346, 46, 383)],
           (2350, 112, 2636, 142), (2440, 636, 2488, 668), (2346, 1236, 2638, 1270), (2346, 1236, 2638, 1270))
    p.block(2560, 2572, 20, 31, 136, 188, (2562, 314, 2570, 354))
    p.bar([(2566, 326, 14), (2534, 326, 14)], 8, g, (2536, 323, 2564, 330))
    p.turned(2492, 34, [(40, 14), (62, 14)], g, sides=8)
    p.bar([(2492, 48, 34), (2492, 48, -46), (2492, 62, -46)], 8, g, (2536, 323, 2564, 330))
    p.turned(2492, -46, [(58, 4), (64, 10), (80, 26), (84, 26)], g, sides=8)
    p.turned(2492, -46, [(83, 19), (112, 15), (116, 17), (126, 13)], g, glow=True, sides=8)
    if light:
        lx, ly, lz = p.place((2492, -110, g - 120))
        b.lamp(lx, ly, lz, lamp_hex, 5.0, 1.1)


ALL = {
    "lantern_post": lambda b: lantern_post(b, -0.4),
    "door_bench": lambda b: door_bench(b, 0.0),
    "crate_stack": lambda b: crate_stack(b, 0.0),
    "dustbin": lambda b: dustbin(b, 0.0),
    "food_stall": lambda b: food_stall(b, 0.0),
    "vending": lambda b: vending(b, 0.0),
    "caged_ac": lambda b: caged_ac(b, 0.0, 0.8, 0.6),
    "barrel_tank": lambda b: barrel_tank(b, 0.0, 0.0, 1.0, 3.2),
    "power_box": lambda b: power_box(b, 0.0),
    "plank_barrier": lambda b: plank_barrier(b, 0.0),
    "rubble_heap": lambda b: rubble_heap(b, 0.0),
    "wooden_door": lambda b: wooden_door(b, 0.0, 0.5),
}
