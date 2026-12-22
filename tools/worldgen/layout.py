"""Handcrafted geography of the Emerald Reef and the Drop. Metres; y=0 is the surface."""
import numpy as np
X0, X1, Y0, Y1 = 0.0, 448.0, -144.0, 8.0
OX, OY = 100.0, -11.3       # screen centre of reference 1 in world space ("the Overlook")


def box(x, y, x0, y0, x1, y1, r=.6):
    cx, cy, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, abs(x1 - x0) / 2 - r, abs(y1 - y0) / 2 - r
    dx, dy = np.abs(x - cx) - hx, np.abs(y - cy) - hy
    return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r


def ell(x, y, cx, cy, rx, ry):
    k = np.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2)
    return (k - 1) * min(rx, ry)


def cap(x, y, pts, r):
    """Polyline with radius (scalar or per point)."""
    r = np.broadcast_to(r, len(pts)); d = np.full(np.shape(x), 1e3)
    for (a, b, ra, rb) in zip(pts[:-1], pts[1:], r[:-1], r[1:]):
        vx, vy = b[0] - a[0], b[1] - a[1]
        t = np.clip(((x - a[0]) * vx + (y - a[1]) * vy) / (vx * vx + vy * vy), 0, 1)
        d = np.minimum(d, np.hypot(x - a[0] - vx * t, y - a[1] - vy * t) - (ra + (rb - ra) * t))
    return d


U = lambda *d: np.minimum.reduce(d)
CUT = lambda d, *c: np.maximum(d, -np.minimum.reduce(c))


def floor(x):
    px = [0, 20, 34, 60, 78, 100, 125, 150, 170, 200, 232, 262, 290, 306, 316, 330, 338, 352, 362, 380, 420, 448]
    py = [2, -6, -17, -21, -20.0, -19.6, -20.4, -24, -27, -30, -28, -26, -24, -25, -34, -52, -58, -78, -104, -122, -126, -118]
    s = np.interp(x, px, py)
    k = np.hanning(17); k /= k.sum()
    s = np.convolve(np.pad(s, 8, mode="edge"), k, "valid")
    return s + .5 * np.sin(x * .21) + .3 * np.sin(x * .47 + 1)


def rock(x, y):
    o = lambda a, b, c, d, r=.6: box(x, y, OX + a, OY + b, OX + c, OY + d, r)
    # --- the Overlook, left column (reference 1): two ledges, pillar, octopus den
    left = U(o(-26, .2, -14.9, 1.9), o(-27, -4, -18.2, 1), o(-27, -5.2, -14.8, -2.6), o(-24, -5.6, -11.2, -4.4),
             o(-13.0, -9.5, -9.9, -4.7), o(-27, -10, -19.0, -4))
    left = CUT(left, ell(x, y, OX - 15.8, OY - 7.0, 3.0, 1.75))
    right = U(o(15.4, .0, 27, 2.0), o(19.2, -9, 27, 1), o(11.5, -10, 27, -7.2), o(15.2, -9, 27, -5.2), o(17.6, -8, 27, -3.0))
    # shore cliff and harbour shelf
    shore = U(box(x, y, -10, -30, 11, 12, 2), box(x, y, 0, -30, 22, -9, 2), box(x, y, 10, -30, 36, -16.5, 2))
    # the Old Arch: a swim-through gate
    arch = CUT(U(box(x, y, 140, -32, 150, -6, 1.5), box(x, y, 166, -34, 177, -7, 1.5), box(x, y, 142, -11, 175, -5.2, 1.5), box(x, y, 136, -30, 146, -17, 1.5)),
               ell(x, y, 158, -17.5, 8.5, 6.8))
    # Honeycomb caves
    cave = U(box(x, y, 188, -36, 238, -9, 3), box(x, y, 196, -14, 226, -5, 2.5))
    cave = CUT(cave, cap(x, y, [(184, -20), (196, -21), (205, -17), (214, -20), (226, -18), (242, -21)], [3, 3, 2.6, 3.6, 2.7, 3.4]),
               cap(x, y, [(214, -20), (216, -11), (222, -2)], [2.8, 2.2, 2.6]), cap(x, y, [(205, -17), (203, -26), (212, -28.5), (219, -26)], [2.2, 2.1, 2.4, 3.2]))
    # stepping terraces and the leaning needle before the Drop
    terr = U(box(x, y, 258, -32, 282, -19, 1.5), box(x, y, 264, -22, 276, -13.5, 1.2), cap(x, y, [(296, -28), (300, -14), (297, -7)], [4.5, 2.6, 1.5]),
             box(x, y, 292, -16, 306, -13.6, 1))
    # the Drop: stepped wall with a grotto
    drop = U(box(x, y, 300, -60, 322, -31, 2), box(x, y, 312, -62, 336, -44, 2), box(x, y, 320, -96, 346, -57, 2), box(x, y, 330, -99, 356, -82, 2), box(x, y, 334, -140, 366, -108, 2))
    drop = CUT(drop, cap(x, y, [(352, -70), (338, -71), (328, -68), (322, -72)], [4, 3.2, 3.6, 4.2]))
    wall = U(cap(x, y, [(452, 10), (446, -30), (450, -70), (438, -100), (442, -150)], [12, 10, 14, 11, 16]), box(x, y, 418, -66, 450, -58, 2), box(x, y, 408, -140, 430, -112, 3))
    isle = cap(x, y, [(444, -62), (424, -59), (414, -58)], [6, 3.6, 2])      # a ledge grown out of the outer wall
    return U(left, right, shore, arch, cave, terr, drop, wall, isle)


def back(x, y):
    """How fast rock closes in behind the gameplay plane: open reef stays airy, caves get walls."""
    b = np.full(np.shape(x), .10)
    for cx, cy, rx, ry in ((213, -20, 36, 16), (334, -76, 30, 34), (OX - 16.5, OY - 7.2, 3.4, 2.4)):
        b = np.maximum(b, .42 - .32 * np.clip(ell(x, y, cx, cy, rx, ry) / 5, 0, 1))
    return b


LANDMARKS = [
    dict(id="harbour", name="Lantern Harbour", x=30, y=-6, r=16),
    dict(id="overlook", name="The Overlook", x=100, y=-11, r=20),
    dict(id="old_arch", name="The Old Arch", x=158, y=-17, r=12),
    dict(id="honeycomb", name="Honeycomb Caves", x=212, y=-19, r=14),
    dict(id="needle", name="The Leaning Needle", x=298, y=-16, r=12),
    dict(id="drop", name="The Drop", x=345, y=-55, r=16),
    dict(id="grotto", name="Moonmilk Grotto", x=330, y=-70, r=9),
    dict(id="basin", name="Whale Basin", x=390, y=-108, r=18),
]

FORCE_ZONE = None
def zone(x, y):
    if FORCE_ZONE: return FORCE_ZONE
    return "reef" if y > -34 else ("slope" if y > -72 else "twilight")


def clear(kind, x, y, z):
    """Keep automatic dressing out of hand-composed spots."""
    a, b = x - OX, y - OY
    if -19.5 < a < -10 and -9 < b < -5: return True                      # octopus den
    if abs(a) < 21 and b > -9.5 and z > -9 and kind[:4] in ("stag", "fan_", "tabl"): return True
    if x < 40 and y > -15: return kind[:4] in ("stag", "fan_")
    return False


# kind, weight, (min, max scale), spacing radius
DRESS = {
    "reef": {
        "top": [("stag_orange_a", .7, (.5, 1.0), 1.4), ("stag_orange_b", .6, (.4, .9), 1.3), ("bush_yellow", 1.5, (.6, 1.1), .9), ("table_purple_a", .8, (.6, 1.1), 1.5), ("table_purple_b", .6, (.6, 1.0), 1.6),
                ("stag_magenta_a", 1.0, (.4, .8), 1.1), ("bush_pink", 1.6, (.6, 1.1), .9), ("finger_coral", 1.3, (.6, 1.1), .9), ("stag_purple_a", .9, (.4, .8), 1.1), ("bush_violet", 1.0, (.5, .9), .8), ("finger_teal", 1.0, (.5, 1.0), .8), ("fan_pink_a", .5, (.5, .9), 1.3), ("weed_a", 1.0, (.5, .9), .8), ("grass_a", 1.6, (.7, 1.3), .6), ("tube_violet", .5, (.7, 1.0), .8)],
        "lip": [("moss_a", 3, (.7, 1.4), 1.0), ("moss_b", 2, (.7, 1.2), 1.5)],
        "wall": [("moss_a", .4, (.6, 1.1), 1.8), ("fan_pink_b", .12, (.3, .6), 1.6), ("bush_yellow", .3, (.3, .6), 1.2), ("bush_violet", .3, (.3, .6), 1.2), (None, 3, (1, 1), 1)],
        "sand": [("boulder_a", .8, (.5, 1.6), 1.8), ("boulder_b", .7, (.5, 1.4), 2.4), ("boulder_c", .8, (.5, 1.4), 1.6), ("grass_a", .8, (.6, 1.2), 1.4), ("bush_yellow", .6, (.4, .9), 1.8), ("finger_coral", .3, (.5, 1), 1.9), ("weed_b", .5, (.5, .9), 1.8), (None, 7, (1, 1), 1)],
    },
    "slope": {
        "top": [("fan_pink_a", 1.0, (.5, 1.0), 1.5), ("fan_pink_b", 1.0, (.5, 1.0), 1.5), ("bush_violet", 1.2, (.6, 1.1), 1.0), ("tube_violet", 1.8, (.7, 1.3), 1.0), ("table_purple_c", .8, (.6, 1.0), 1.7), ("stag_purple_a", 1.0, (.5, .9), 1.3), ("finger_teal", 1.2, (.6, 1.1), 1.0), ("weed_c", 1.0, (.6, 1.0), 1.0), ("grass_b", 1.4, (.7, 1.3), .8)],
        "lip": [("moss_a", 2, (.7, 1.3), .9), (None, 1.5, (1, 1), 1)],
        "wall": [("fan_pink_b", .3, (.3, .7), 1.8), ("moss_a", .6, (.6, 1.1), 1.4), (None, 3, (1, 1), 1)],
        "sand": [("boulder_b", .7, (.6, 1.4), 2.4), ("weed_c", .6, (.5, .9), 2.0), (None, 7, (1, 1), 1)],
    },
    "twilight": {
        "top": [("tube_violet", 1.6, (.8, 1.4), 1.2), ("fan_pink_b", .7, (.5, .9), 1.8), ("bush_violet", 1.0, (.5, 1.0), 1.2), ("grass_b", 1.2, (.6, 1.1), 1.0), (None, 2, (1, 1), 1)],
        "lip": [(None, 1, (1, 1), 1), ("moss_a", .5, (.6, 1.0), 1.2)],
        "wall": [("fan_pink_b", .2, (.3, .6), 2), (None, 3, (1, 1), 1)],
        "sand": [("boulder_b", .8, (.6, 1.4), 2.6), ("tube_violet", .4, (.6, 1.1), 2.4), (None, 7, (1, 1), 1)],
    },
    "backdrop": {
        "top": [("stag_purple_a", 1.2, (.6, 1.0), 1.3), ("stag_magenta_a", 1.3, (.7, 1.2), 1.4), ("bush_yellow", 1.4, (.8, 1.5), 1.1), ("bush_pink", 1.2, (.8, 1.4), 1.1), ("table_purple_a", .8, (.7, 1.1), 1.6), ("weed_a", 1.2, (.5, .9), 1.0), ("stag_orange_b", .5, (.5, .8), 1.4), ("grass_a", 2, (1, 1.8), .8), ("finger_teal", 1.2, (.8, 1.4), 1.0)],
        "lip": [("moss_b", 3, (.9, 1.6), .9), ("moss_a", 2, (.9, 1.6), .8)],
        "wall": [("moss_a", .4, (.7, 1.2), 2), (None, 3, (1, 1), 1)],
    },
}

# hand-placed props reproducing reference 1. (kind, x, y to drop from, z, scale, yaw, tilt)
h = lambda k, a, b, z, s, yaw=0.0, tilt=0.0: (k, OX + a, OY + b, z, s, yaw, tilt)
HERO = [
    h("stag_orange_a", -17.4, 3.5, .2, 2.0), h("bush_yellow", -19.7, 3.5, 1.4, 1.35), h("bush_pink", -16.6, 3.5, 1.7, .8), h("bush_violet", -18.2, 3.5, 2.0, .6), h("finger_coral", -15.3, 3.5, 1.3, .5),
    h("moss_b", -19.6, 3.5, 2.4, 1.5), h("moss_b", -16.2, 3.5, 2.5, 1.3), h("moss_a", -15.0, 3.5, 2.0, 1.2),
    h("stag_purple_a", -19.0, -1.0, 2.0, 1.25), h("bush_pink", -17.0, -1.0, 2.2, 1.0), h("bush_yellow", -15.5, -1.0, 2.0, .7), h("weed_a", -16.2, -1.0, .8, .95), h("moss_b", -17.8, -1.2, 2.7, 1.5), h("moss_b", -15.4, -1.2, 2.5, 1.2),
    h("fan_pink_a", -14.2, -2.5, .4, 1.25, .12, .06), h("fan_pink_b", -11.9, -3.2, .8, 1.15, -.1, -.28), h("bush_pink", -14.4, -3.3, 1.9, .65),
    h("moss_b", -13.2, -3.4, 2.4, 1.4), h("moss_b", -11.0, -3.4, 2.3, 1.3), h("stag_magenta_a", -10.4, -4.0, 1.0, .95), h("weed_b", -9.3, -7, -1.0, 1.15), h("weed_a", -8.0, -7, -.5, .8),
    h("bush_yellow", -9.0, -6, 1.4, 1.1), h("finger_coral", -10.2, -7.5, 3.4, 1.35), h("finger_coral", -6.6, -7.5, 3.0, 1.15), h("stag_magenta_a", -12.2, -7.5, 3.6, .55), h("bush_violet", -8.6, -7.5, 2.8, .8),
    h("weed_a", -5.4, -7.5, .6, 1.1), h("weed_a", -4.4, -7.5, .8, .95), h("boulder_b", -7.0, -7, -1.4, 1.2), h("boulder_a", -3.2, -7.5, .4, 1.3), h("bush_yellow", -3.8, -7.5, 2.8, .7), h("grass_a", -1.0, -7.5, 3.0, 1.2), h("bush_yellow", -.4, -7.5, 3.0, .6), h("bush_yellow", .5, -7.5, 2.8, .45),
    h("boulder_b", -14.6, -7.5, 4.6, 1.25), h("boulder_b", -11.4, -7.5, 4.8, 1.3), h("boulder_b", -7.6, -7.5, 4.9, 1.6), h("boulder_a", -17.4, -7.0, 3.8, 1.3), h("boulder_a", 2.9, -7.5, -1.0, .9), h("finger_teal", -17.6, -6.2, 3.6, .7), h("grass_a", -9.9, -7.5, 5.0, .9), h("bush_yellow", -5.6, -7.5, 5.0, .55),
    h("fan_pink_b", 6.2, -7, .3, .98, .1), h("bush_yellow", 6.4, -7.5, 1.9, .9), h("bush_yellow", 5.2, -7.5, 2.2, .6), h("weed_b", 7.9, -7, -1.5, .95), h("boulder_a", 8.6, -7.5, .8, 1.1), h("boulder_c", 10.4, -7.5, 2.0, 1.2),
    h("table_purple_b", 9.3, -6.5, .2, .95), h("table_purple_a", 13.3, -5.8, 1.6, 1.55, .3), h("table_purple_c", 10.6, -5.5, -1.4, 1.0, .5), h("table_purple_a", 17.6, -3.0, 1.0, 1.35, 1.0), h("table_purple_b", 19.6, -1.5, .2, 1.15, 2.0),
    h("stag_orange_b", 14.2, -4.5, -.4, 1.35), h("stag_orange_b", 11.6, -5.5, -1.2, .85), h("fan_pink_a", 18.3, -1.5, -.4, 1.45, -.1), h("weed_b", 15.7, -3.5, -1.8, .9), h("bush_yellow", 13.8, -5.5, .4, .9), h("bush_pink", 16.9, -5, 3.0, .85), h("bush_yellow", 18.5, -5, 3.0, 1.1), h("stag_magenta_a", 12.6, -7, 3.6, .55), h("weed_c", 12.8, -7.2, 4.4, .9), h("bush_violet", 9.7, -7.5, 3.8, .7),
    h("boulder_b", 17.2, -7, 3.6, 1.5), h("boulder_b", 13.2, -7.2, 3.2, .9), h("boulder_b", 9.8, -7.8, 5.2, 1.7), h("moss_b", 9.6, -7.5, 5.8, 1.4),
    h("stag_orange_b", 17.4, 3.5, .8, .75), h("stag_magenta_a", 19.4, 3.5, .6, .8), h("bush_yellow", 18.6, 3.5, 1.6, .8), h("moss_b", 16.6, 3.5, 2.2, 1.3), h("moss_b", 18.8, 3.5, 2.4, 1.3),
    h("finger_teal", 1.6, -7.5, 1.0, .0001),
]


def arch_a(x, y):   # hanging double arch, reference 1 left background (traced from the painting)
    return CUT(U(box(x, y, -11, .6, 10, 3.7, .8), box(x, y, -11, -3.4, 10, 2.5, .8), box(x, y, -8, 3, 3, 4.6, .6), box(x, y, -13, -14, -4.6, 1.4, 1), box(x, y, -10, -20, -5.6, 1, 1), box(x, y, 5, -3.9, 13, -2.2, .6), box(x, y, 1.6, -5.2, 6, -2, .8)),
               ell(x, y, -1.2, -.9, 2.5, 2.7), ell(x, y, 5.3, -.7, 2.2, 2.4), box(x, y, -3.6, -9, 1.3, -1.2, .8))
def arch_b(x, y):   # smaller twin arch
    return CUT(U(box(x, y, -9, -4, 9, 8, 1.5), box(x, y, 6, 5, 13, 8.5, 1)), ell(x, y, -3.4, 2.6, 3.1, 3.7), ell(x, y, 4.0, 2.4, 2.9, 3.3))
def mound(x, y):
    return U(box(x, y, -8, -4, 7, 2.2, 1), box(x, y, -4, -4, 4, 4.2, 1), box(x, y, 3, -4, 11, 1, 1))
def shelf(x, y):
    return U(box(x, y, -4, -4, 5, 9, 1.2), box(x, y, -9, 5.5, 6, 8.6, 1), box(x, y, -6, -4, 9, 2.6, 1), box(x, y, 3, 10, 6, 6, .6))
def spire(x, y):
    return U(cap(x, y, [(0, -4), (.6, 9), (-.4, 17)], [5, 3, 1.4]), cap(x, y, [(4, -4), (4.6, 7)], [3.4, 1.6]), box(x, y, -7, 5, 2, 7, .8))
def cliff(x, y):
    return U(box(x, y, -16, -4, 16, 14, 2), box(x, y, -10, 10, 8, 20, 2), box(x, y, 8, 4, 22, 9, 1.5))
BACKDROPS = [("arch_a", 32, 6, arch_a, 21, -20), ("arch_b", 28, 10, arch_b, 33, -3), ("mound", 26, 6, mound, 45, -3), ("shelf", 24, 12, shelf, 57, -3), ("spire", 20, 20, spire, 69, -3), ("cliff", 46, 22, cliff, 71, -3)]

# parallax compositions: (piece, x, y offset from sea floor, z, scale, flip)
LAYERS = [
    # behind the Overlook, matching reference 1
    ["arch_a", 92.8, 13.6, -15, 1.12, 0], ["mound", 101.5, -1.6, -13, .72, 0], ["mound", 85.0, -1.2, -19, .9, 1], ["mound", 110.5, -2.4, -22, .8, 1],
    ["arch_b", 114.5, 4.4, -32, 1.75, 0], ["cliff", 70.0, 0, -44, 1.3, 0], ["spire", 126.0, 1, -40, 1.3, 1], ["mound", 104.0, -1, -36, 1.4, 1], ["cliff", 141, -2, -62, 1.6, 1],
]
_r = np.random.default_rng(7)
for _x in np.arange(40, 446, 11.0):
    if 74 < _x < 128: continue
    LAYERS.append([str(_r.choice(["arch_a", "arch_b", "mound", "shelf", "mound", "spire"])), float(_x + _r.uniform(-4, 4)), (lambda k: k)(0.0), float(-_r.uniform(17, 26)), float(_r.uniform(.8, 1.2)), int(_r.integers(2))])
for _x in np.arange(-10, 470, 19.0):
    if 88 < _x < 132: continue
    LAYERS.append([str(_r.choice(["arch_a", "arch_b", "cliff", "spire", "shelf"])), float(_x + _r.uniform(-6, 6)), float(_r.uniform(-2, 2)), float(-_r.uniform(34, 66)), float(_r.uniform(1.3, 2.1)), int(_r.integers(2))])

for _l in LAYERS:                       # hanging arches ride above the sea floor
    if _l[0] == "arch_a" and _l[1] != 92.8: _l[2] = 11.0 * _l[4]
