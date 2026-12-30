"""Ward-7's props, modelled from its two painted sheets. See ref_props.py for how it works."""
import math
import random

from ref_props import FRONT, SIDE, Prop, heap

ROOFS = "ref_ward7_rooftops"
FREIGHT = "ref_ward7_freight_and_cold_store"
WHITE = (0.58, 0.54, 0.57)  # a step down, so the ward's warm lamps leave the oxblood dark
SOLID = (0.9, 0.85, 0.87)  # what a hero can stand on is lighter than the scenery


def floodlight(b, x, y=0.0, z=0.0, tall=3.3, light="ff8a62", energy=1.1, col=WHITE):
    p = Prop(b, ROOFS, x, y, z, tall / 446.0, 243, col)
    g = 530
    p.block(149, 337, 0, 185, 0, 22, (152, 509, 334, 527), (136, 1027, 314, 1043), (156, 1210, 330, 1244))
    p.block(160, 326, 12, 173, 22, 34, (170, 490, 316, 506), inset=6)
    leg = (196, 268, 217, 450)
    for u in (194, 267):
        for w in (45, 117):
            p.block(u, u + 26, w, w + 26, 30, 290, leg, leg, back=True)
    for w in (58, 130):
        p.bar([(218, 268), (268, 312), (218, 392), (268, 448)], 10, g, w=w)
    for u in (207, 280):
        p.bar([(u, 268, 70), (u, 312, 118), (u, 392, 70), (u, 448, 118)], 10, g, (150, 226, 320, 234))
    p.block(188, 298, 40, 148, 32, 74, (190, 458, 296, 498), (178, 975, 274, 1016))
    p.block(188, 298, 40, 148, 266, 292, (190, 241, 296, 262), (178, 758, 274, 780))
    p.bar([(163, 130), (163, 232), (323, 232), (323, 130)], 13, g, w=60)
    # the head, tipped down a little
    p.hull([(176, -14, 324), (312, -14, 324), (300, 92, 344), (188, 92, 344)], [(176, -34, 446), (312, -34, 446), (300, 74, 440), (188, 74, 440)],
           (176, 92, 311, 204), (246, 640, 318, 716), (190, 1262, 300, 1290), (190, 1262, 300, 1290), back=True)
    p.face([(188, -18, 338), (300, -18, 338), (300, -35, 418), (188, -35, 418)], [(187, 192), (299, 192), (299, 114), (187, 114)], glow=True, out=(0, -1, 0))
    if light:
        lx, ly, lz = p.place((243, -150, 330))
        b.lamp(lx, ly, lz, light, 6.5, energy)


def beam_bench(b, x, y=0.0, z=0.0, wide=2.0, col=WHITE):
    p = Prop(b, ROOFS, x, y, z, wide / 422.0, 665, col)
    end = (606, 822, 728, 832)
    for u in (482, 772):
        p.block(u, u + 76, -18, 152, 0, 18, (486, 512, 556, 527), (584, 1028, 750, 1043), (486, 1376, 566, 1390))
        p.block(u + 14, u + 64, 8, 126, 18, 82, (502, 452, 546, 508), (606, 966, 728, 1022))
        p.block(u + 4, u + 74, -12, 146, 80, 98, (490, 434, 560, 446), (586, 950, 748, 960))
    p.block(455, 875, 0, 134, 97, 115, (458, 414, 872, 430), end, (500, 405, 840, 410))
    p.block(468, 862, 57, 77, 113, 208, (470, 328, 860, 404), (657, 842, 675, 920))
    p.block(455, 875, 0, 134, 206, 224, (458, 310, 872, 322), end, (458, 1212, 874, 1326), (458, 414, 872, 430))


def chained_crate(b, x, y=0.0, z=0.0, wide=1.15, col=WHITE):
    p = Prop(b, ROOFS, x, y, z, wide / 290.0, 1145, col)
    p.block(1000, 1290, 0, 288, 0, 268, (1004, 262, 1286, 526), (1004, 784, 1286, 1040), (1004, 1156, 1286, 1420))


def crate_block(b, x0, x1, z0, z1, y0, y1, col=SOLID):
    """The chained crate at any size, side by side where the block is long."""
    n = max(1, round((x1 - x0) / max(0.4, z1 - z0) / 1.15))
    w = (x1 - x0) / n
    for i in range(n):
        p = Prop(b, ROOFS, x0 + (i + 0.5) * w, 0.0, z0, 1.0, 0, col)
        p.block(-w / 2, w / 2, y0, y1, 0.0, z1 - z0, (1004, 262, 1286, 526), (1004, 784, 1286, 1040), (1004, 1156, 1286, 1420))


def fan_unit(b, x, y=0.0, z=0.0, wide=1.3, col=WHITE):
    p = Prop(b, ROOFS, x, y, z, wide / 300.0, 1573, col)
    g = 530
    p.block(1430, 1716, 40, 236, 0, 26, (1434, 514, 1712, 527), (1496, 1026, 1690, 1042))
    p.block(1424, 1722, 34, 204, 25, 300, (1427, 236, 1719, 502), (1654, 762, 1494, 1018), (1428, 1206, 1720, 1360))
    p.disc(1573, 372, 122, 0, 34, g, (1464, 780, 1482, 990))
    for u in (1412, 1722):
        for y0 in (262, 408):
            p.block(u, u + 11, 80, 150, g - y0 - 66, g - y0, (1414, 270, 1424, 322))


def fan_bank(b, x0, x1, z0, z1, y0, y1, col=SOLID):
    """Fan fronts side by side over any width, for the units that heroes stand on."""
    n = max(1, round((x1 - x0) / max(0.4, z1 - z0) / 1.08))
    w = (x1 - x0) / n
    for i in range(n):
        s = (z1 - z0) / 270.0
        p = Prop(b, ROOFS, x0 + (i + 0.5) * w, y0, z0, s, 1573, col)
        h = w / s / 2
        p.block(1573 - h, 1573 + h, 0, (y1 - y0) / s, 0, 270, (1427, 236, 1719, 502), (1654, 762, 1494, 1018))
        p.disc(1573, 372, 116, -20, 0, 506, (1464, 780, 1482, 990))


def chimney(b, x, y=0.0, z=0.0, wide=1.5, col=WHITE):
    p = Prop(b, ROOFS, x, y, z, wide / 330.0, 2008, col)
    g, plain = 517, (1990, 362, 2034, 384)
    p.block(1843, 2173, 0, 186, 0, 32, (1846, 503, 2170, 527), (1918, 1016, 2098, 1042), plain)
    p.block(1858, 2158, 12, 174, 30, 112, (1860, 424, 2156, 494), (1930, 938, 2086, 1010))
    p.block(1843, 2173, 0, 186, 110, 143, (1846, 390, 2170, 416), (1918, 903, 2098, 930), plain)
    for cu in (1933, 2081):
        p.turned(cu, 93, [(206, 44), (232, 44), (234, 40), (350, 40), (357, 50), (374, 50)], g, cap=(cu, 206, 30, 4))
        p.turned(cu, 93, [(127, 0), (131, 8), (168, 66), (172, 66), (181, 46)], g)
        for d in (-32, 32):
            p.bar([(cu + d, 180, 93), (cu + d, 210, 93)], 8, g, (cu - 38, 178, cu - 31, 204))
            p.bar([(cu, 180, 93 + d), (cu, 210, 93 + d)], 8, g, (cu - 38, 178, cu - 31, 204))


def riveted_tank(b, x, z, y=3.0, tall=4.4, col=WHITE):
    p = Prop(b, ROOFS, x, y, z, tall / 385.0, 2432, col)
    g = 530
    for du in (-1, 1):
        for dw in (-1, 1):
            p.bar([(2432 + du * 101, 370, dw * 88), (2432 + du * 101, 522, dw * 88)], 33, g, (2319, 385, 2347, 500))
            p.block(2432 + du * 101 - 30, 2432 + du * 101 + 30, dw * 88 - 30, dw * 88 + 30, 0, 11, (2304, 517, 2360, 527))
    p.turned(2432, 0, [(158, 52), (170, 88), (196, 122), (228, 133), (424, 133), (446, 108), (458, 60)], g, sides=14, cap=(2432, 1290, 48, 48))
    p.turned(2364, -34, [(152, 36), (180, 42)], g, sides=8, cap=(2366, 148, 34, 10))
    p.bar([(2510, 305, -96), (2560, 305, -96), (2584, 288, -60)], 26, g)
    p.bar([(2431, 372, -120), (2431, 372, -146)], 30, g, (2416, 360, 2446, 384))
    p.bar([(2431, 366, -146), (2431, 442, -146)], 28, g)
    p.bar([(2432, 456, 0), (2432, 487, 0), (2562, 487, 0)], 20, g, (2460, 478, 2520, 492))


def rail_hook(b, x, z_rail, y=0.0, long=2.4, col=WHITE):
    """A trolley on a rail with its chain and hook. z_rail is the top of the rail."""
    p = Prop(b, FREIGHT, x, y, z_rail, long / 416.0, 227, col)
    g = 64
    for w in (-52, 40):  # the two cheek plates with their wheels
        p.face([(158, w, g - 204), (292, w, g - 204), (292, w, g - 88), (158, w, g - 88)], [(158, 204), (292, 204), (292, 88), (158, 88)])
        for u in (180, 274):
            p.disc(u, 118, 27, w + 5, w + 24, g, (166, 140, 196, 146))
    p.bar([(180, 180, -50), (180, 180, 50)], 14, g, (170, 150, 176, 176))
    p.bar([(274, 180, -50), (274, 180, 50)], 14, g, (170, 150, 176, 176))
    p.plate((209, 200, 246, 350), 0, g, cross=True)
    for w in (-7, 0, 7):  # a thick hook
        p.plate((184, 342, 268, 482), w, g, FRONT if w < 0 else SIDE)


def freezer_door(b, x, y_wall, z=0.0, tall=2.5, light=None, col=WHITE):
    """The cold-store door in its steel frame. It stands on the floor and sticks out of the wall."""
    s = tall / 450.0
    p = Prop(b, FREIGHT, x, y_wall - 50 * s, z, s, 680, col)
    side = (664, 600, 686, 1008)
    p.block(534, 572, 0, 50, 0, 450, (537, 96, 569, 505), side)
    p.block(790, 826, 0, 50, 0, 450, (793, 96, 823, 505), side)
    p.block(534, 826, -1, 50, 414, 450, (537, 61, 823, 88), side, (540, 1244, 820, 1254))
    p.block(571, 791, 12, 50, 0, 415, (574, 93, 786, 504))
    p.block(630, 730, 4, 13, 252, 356, (632, 156, 728, 254))
    for y1 in (175, 468):
        p.block(546, 618, -14, 0, 508 - y1 + 8, 508 - y1 + 38, (572, y1 - 34, 616, y1 - 12))
    p.block(748, 812, -14, 6, 178, 216, (750, 292, 808, 326))
    p.bar([(708, 309, -26), (770, 309, -26)], 13, 508)
    if light:
        lx, ly, lz = p.place((680, -180, 420))
        b.lamp(lx, ly, lz, light, 4.0, 0.9)


def folding_gate(b, x, y=0.0, z=0.0, wide=1.9, col=WHITE):
    p = Prop(b, FREIGHT, x, y, z, wide / 406.0, 1132, col)
    g = 508
    for w in (30, 52):
        p.face([(966, w, 40), (1302, w, 40), (1302, w, 272), (966, w, 272)], [(966, 468), (1302, 468), (1302, 236), (966, 236)], FRONT if w == 30 else SIDE)
    for u in (945, 1297):
        p.block(u, u + 24, 29, 53, 22, 280, (948, 232, 966, 475), (1126, 735, 1140, 970), back=True)
        p.block(u - 2, u + 26, -22, 104, 14, 24, (948, 480, 976, 488), (1076, 984, 1190, 992))
        for w in (-16, 80):
            p.disc(u + 12, g - 8, 11, w, w + 14, g, (1078, 1000, 1096, 1006))
    for y0, y1 in ((281, 321), (386, 428)):
        p.block(1022, 1244, 18, 64, g - y1, g - y0, (1024, y0 + 2, 1242, y1 - 2), back=True)


def waste_skip(b, x, y=0.0, z=0.0, wide=2.2, col=WHITE):
    p = Prop(b, FREIGHT, x, y, z, wide / 357.0, 1587, col)
    for u in (1432, 1702):
        for w in (16, 170):
            p.block(u, u + 38, w, w + 40, 0, 24, (1434, 488, 1462, 505))
    side = (1476, 806, 1698, 986)
    p.hull([(1418, 0, 22), (1757, 0, 22), (1757, 232, 22), (1418, 232, 22)], [(1418, 0, 206), (1757, 0, 206), (1757, 232, 262), (1418, 232, 262)],
           (1421, 303, 1754, 482), side)
    p.hull([(1408, -14, 206), (1767, -14, 206), (1767, 238, 262), (1408, 238, 262)], [(1408, -14, 230), (1767, -14, 230), (1767, 238, 286), (1408, 238, 286)],
           (1411, 279, 1764, 296), (1500, 1382, 1690, 1392), (1414, 1156, 1758, 1396))
    for u in (1392, 1757):
        p.block(u, u + 26, 44, 190, 86, 156, (1394, 344, 1416, 396), (1492, 862, 1680, 902))
    for u in (1478, 1640):
        p.bar([(u, 262, 10), (u, 248, 10), (u + 50, 248, 10), (u + 50, 262, 10)], 7, 508, (1480, 240, 1524, 246))


def winch(b, x, y=0.0, z=0.0, wide=1.25, col=WHITE):
    p = Prop(b, FREIGHT, x, y, z, wide / 287.0, 2013, col)
    g, mid = 508, 116
    p.block(1870, 2157, 0, 238, 0, 16, (1874, 495, 2153, 506), (1922, 1003, 2154, 1014), (1874, 1184, 1892, 1380))
    for u in (1895, 2107):
        p.hull([(u, 40, 16), (u + 28, 40, 16), (u + 28, 194, 16), (u, 194, 16)], [(u, 78, 190), (u + 28, 78, 190), (u + 28, 156, 190), (u, 156, 190)],
               (1898, 325, 1920, 488), (1976, 880, 2086, 990))
        p.block(u + 2, u + 26, 100, 134, 188, 262, (1902, 252, 1918, 316), (1998, 745, 2024, 808), back=True)
    p.rolled([(1888, 9), (2140, 9)], 264, mid, g, 6)
    p.rolled([(1878, 14), (1890, 26), (1896, 26)], 368, mid, g, 8)
    p.rolled([(1932, 76), (1946, 76), (1947, 58), (2084, 58), (2085, 76), (2100, 76)], 368, mid, g, 12)
    p.rolled([(2134, 14), (2190, 12)], 368, mid, g, 6)
    ring = [(2168, 368 - math.cos(a) * 92, mid + math.sin(a) * 92) for a in (2 * math.pi * k / 12 for k in range(13))]
    p.bar(ring, 13, g, (2160, 300, 2174, 360))
    for k in range(3):
        a = math.pi * k / 3
        p.bar([(2168, 368 - math.cos(a) * 90, mid + math.sin(a) * 90), (2168, 368 + math.cos(a) * 90, mid - math.sin(a) * 90)], 9, g, (2160, 300, 2174, 360))
    p.bar([(2168, 442, mid - 30), (2230, 442, mid - 30)], 15, g)


def slab_heap(b, x, y=0.0, z=0.0, wide=1.9, seed=1, col=(0.66, 0.65, 0.68)):
    s = wide / 380.0
    p = Prop(b, FREIGHT, x, y + 112 * s, z, s, 2490, col)
    rng = random.Random(seed)
    heap(p, rng, 2490, (2490, 1275, 105, 95), (165, 104, 104),
         ((2362, 440, 2440, 478), (2520, 420, 2590, 460), (2450, 470, 2520, 496), (2440, 360, 2500, 385)), (22, 36, 24, 30))
    for u, w, v, du, dv in ((2385, -10, 60, -34, 70), (2560, -4, 66, 44, 72), (2350, -60, 30, -40, 34), (2620, -50, 34, 46, 30), (2520, -96, 26, 30, -20)):
        p.bar([(u, 508 - v, w), (u + du * 0.6, 508 - v - dv * 0.5, w), (u + du, 508 - v - dv, w + 6)], 8, 508, (2470, 452, 2530, 459))


ALL = {
    "floodlight": lambda b: floodlight(b, 0.0),
    "beam_bench": lambda b: beam_bench(b, 0.0),
    "chained_crate": lambda b: chained_crate(b, 0.0),
    "fan_unit": lambda b: fan_unit(b, 0.0),
    "chimney": lambda b: chimney(b, 0.0),
    "riveted_tank": lambda b: riveted_tank(b, 0.0, 0.0, 1.0, 3.0),
    "rail_hook": lambda b: rail_hook(b, 0.0, 2.6),
    "freezer_door": lambda b: freezer_door(b, 0.0, 0.5),
    "folding_gate": lambda b: folding_gate(b, 0.0),
    "waste_skip": lambda b: waste_skip(b, 0.0),
    "winch": lambda b: winch(b, 0.0),
    "slab_heap": lambda b: slab_heap(b, 0.0),
}
