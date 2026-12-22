"""The Marigold: a 90 m freighter torn open on the trench floor.

Two reference paintings, one ship. Left half: boiler room (A). Right half: cargo hold and engine room (B).
Outlines are traced in painting pixels (1672 x 941) and converted to metres, then given torn edges.
The signed distance raster drives everything: drawing, collision, sonar and navigation.
"""
import os, numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from skimage import measure

X0, Y0, X1, Y1, R = 474.0, -182.0, 578.0, -138.0, 16      # raster window, texels per metre
S = .0239                                                 # metres per painting pixel
C = {"A": (504.0, -158.0), "B": (546.0, -158.0)}
W, H = int((X1 - X0) * R), int((Y1 - Y0) * R)


def pt(k, x, y): return (C[k][0] + (x - 836) * S, C[k][1] - (y - 470) * S)
def wall(k, x, y, z=-9.0):
    """Where to put something at depth z so the painting's camera sees it at (x, y)."""
    d = min(z + 2.5, 0); s = 45 / (45 - d); sh = 1.5 * (1 - np.exp(z * .16)) if z < 0 else -z * .24
    return (C[k][0] + (x - 836) * S / s, C[k][1] - ((y - 470) * S + sh) / s)


STRUCT = [
    ("A", [(-250, -30), (300, -50), (800, -60), (870, -20), (760, 80), (640, 130), (560, 185), (470, 150), (400, 210), (335, 290), (300, 150), (170, 205), (100, 265), (60, 315), (0, 330), (-120, 290), (-250, 180)]),
    ("A", [(740, -60), (1000, -50), (1000, 0), (1040, 60), (760, 110)]),
    ("A", [(1330, -60), (1775, -60), (1775, 660), (1440, 640), (1475, 560), (1470, 445), (1628, 436), (1632, 350), (1600, 296), (1540, 292), (1475, 312), (1475, 160), (1380, 185), (1345, 70)]),
    ("A", [(1775, 440), (1672, 490), (1300, 640), (1130, 720), (1040, 800), (900, 880), (890, 940), (940, 965), (1020, 985), (1150, 920), (1400, 800), (1775, 640)]),
    ("A", [(870, 705), (1150, 692), (1370, 640), (1300, 680), (1130, 745), (960, 738)]),
    ("A", [(-250, 720), (0, 745), (150, 780), (240, 755), (262, 800), (540, 735), (660, 715), (680, 760), (640, 850), (700, 900), (760, 990), (820, 1100), (1240, 1100), (1775, 1000), (1775, 1230), (900, 1260), (-100, 1130), (-250, 900)]),
    ("B", [(-14, -60), (390, -60), (310, 110), (270, 170), (180, 215), (110, 205), (60, 260), (0, 280), (-14, 280)]),
    ("B", [(-14, 480), (100, 515), (240, 590), (430, 555), (610, 570), (600, 600), (500, 620), (400, 720), (330, 690), (230, 770), (140, 770), (-14, 740)]),
    ("B", [(430, 520), (750, 495), (1050, 470), (1290, 430), (1672, 365), (1740, 362), (1700, 420), (1400, 470), (1180, 520), (960, 560), (800, 575), (740, 530), (600, 562), (430, 552)]),
    ("B", [(-14, 1000), (300, 965), (700, 985), (1100, 945), (1500, 880), (1760, 800), (1800, 830), (1640, 1010), (1200, 1130), (-14, 1230)]),
]
PLATES = [
    ("A", [(790, 60), (1010, 60), (1015, 170), (960, 230), (990, 262), (960, 380), (905, 462), (880, 400), (835, 455), (780, 390), (740, 350), (690, 350), (645, 290), (660, 180), (700, 130)]),
    ("A", [(395, 0), (485, 0), (412, 205), (345, 190)]), ("A", [(990, 56), (1350, 70), (1350, 100), (990, 92)]),
    ("B", [(230, 40), (1120, 112), (1200, 78), (1672, 14), (1700, 50), (1200, 122), (1120, 150), (300, 75)]),
    ("B", [(1622, 10), (1690, 0), (1650, 372), (1596, 378)]),
]
SHELL = [("A", [(-250, -30), (800, -60), (1775, -60), (1775, 1230), (900, 1250), (-100, 1130), (-250, 900), (-200, 700), (-170, 300)]),
         ("B", [(-14, -60), (400, -60), (1200, 60), (1690, 0), (1730, 420), (1800, 820), (1640, 1000), (1200, 1130), (-14, 1230)])]
HOLES = [("B", [(1185, 200), (1240, 125), (1480, 90), (1650, 60), (1645, 372), (1400, 352), (1290, 372), (1285, 310), (1172, 252)]), ("B", [(480, 0), (585, -70), (850, -70), (1110, 92), (900, 74), (700, 56)]),
         ("B", [(1190, 590), (1440, 545), (1720, 440), (1800, 830), (1450, 850), (1230, 740)]), ("A", [(1050, 20), (1330, 20), (1340, 100), (1040, 96)]), ("A", [(655, 760), (1090, 750), (1040, 800), (860, 890), (700, 900), (640, 850)]),
         ("A", [(-200, 330), (40, 335), (60, 420), (20, 560), (-60, 640), (-250, 640)])]
PORTS = [("A", 560, 245, .46), ("A", 1148, 224, .44), ("A", 1295, 224, .42), ("A", 1425, 226, .40), ("A", 285, 187, .34), ("B", 290, 250, 1.0), ("B", 497, 262, .88), ("B", 676, 273, .72)]

# weak plates: torch targets. id, centre, half size
WEAK = [dict(id="nook", x=pt("A", 1478, 0)[0], y=pt("A", 0, 378)[1], w=.22, h=1.75), dict(id="passage", x=pt("B", -4, 0)[0], y=pt("B", 0, 885)[1], w=.24, h=2.9)]


def fbm(shape, cells, seed):
    out = 0; rng = np.random.default_rng(seed)
    for (cx, cy), a in cells:
        g = rng.random((int(shape[0] / cy) + 3, int(shape[1] / cx) + 3)) * 2 - 1
        yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
        out = out + a * ndi.map_coordinates(g, [yy / cy, xx / cx], order=1)
    return out


def raster(polys, k=None):
    im = Image.new("L", (W, H)); d = ImageDraw.Draw(im)
    for s, p in polys:
        f = (lambda x, y: wall(s, x, y)) if k == "wall" else (lambda x, y: pt(s, x, y))
        d.polygon([((a - X0) * R, (Y1 - b) * R) for a, b in (f(*q) for q in p)], fill=255)
    return np.array(im) > 127


def sdf(m): return np.where(m, -ndi.distance_transform_edt(m), ndi.distance_transform_edt(~m)) / R


def torn(m, seed, amp=1.0, hang=1.0):
    """Corroded outline: fine nibbles everywhere, long drips along downward edges."""
    d = sdf(m)
    n = fbm(m.shape, [((14, 14), .16), ((6, 6), .11), ((40, 40), .22)], seed) * amp
    drip = np.clip(fbm(m.shape, [((7, 90), .55), ((3.5, 60), .4)], seed + 1), 0, 1)
    gy = np.gradient(ndi.gaussian_filter(d, 3), axis=0) * R           # + where the steel ends below
    return sdf(ndi.binary_opening(d + n - drip * hang * np.clip(gy, 0, 1) * .9 < 0, iterations=1))


def build(out):
    st, pl = torn(raster(STRUCT), 3), torn(raster(PLATES), 9, 1.2, 1.5)
    shell = raster(SHELL, "wall") & ~raster(HOLES, "wall")
    bk = torn(shell, 17, 1.6, 1.2)
    enc = lambda d: np.clip(d * 32 + 128, 0, 255).astype(np.uint8)
    Image.fromarray(np.dstack([enc(st), enc(pl), enc(bk)])).save(os.path.join(out, "wreck.png"))
    return st, pl


def sides(d, z0, z1, tol):
    """Extrude outline contours into deck tops, walls and undersides."""
    P, N, F = [], [], []
    for c in measure.find_contours(np.pad(d, 1, constant_values=2.0), 0.0):
        c = measure.approximate_polygon(c, tol * R) - 1
        if len(c) < 4: continue
        q = np.stack([X0 + (c[:, 1] + .5) / R, Y1 - (c[:, 0] + .5) / R], 1)
        for a, b in zip(q[:-1], q[1:]):
            t = b - a; L = np.hypot(*t)
            if L < 1e-5: continue
            n = np.array([t[1], -t[0]]) / L; m = (a + b) / 2 + n * .12
            i, j = int(np.clip((Y1 - m[1]) * R, 0, H - 1)), int(np.clip((m[0] - X0) * R, 0, W - 1))
            if d[i, j] < 0: n = -n
            o = len(P); P += [(*a, z0), (*b, z0), (*b, z1), (*a, z1)]; N += [(*n, 0.0)] * 4; F += [(o, o + 1, o + 2), (o, o + 2, o + 3)]
    P, N, F = np.array(P, np.float32), np.array(N, np.float32), np.array(F, np.int32)
    return P, N, np.ones(len(P)), np.ones(len(P)), F


def collision(d, tol=.13):
    seg = []
    for c in measure.find_contours(np.pad(d, 1, constant_values=2.0), 0.0):
        c = measure.approximate_polygon(c, tol * R) - 1
        q = np.stack([X0 + (c[:, 1] + .5) / R, Y1 - (c[:, 0] + .5) / R], 1); seg += [[*a, *b] for a, b in zip(q[:-1], q[1:])]
    return seg


def on(k, x, y, z, kind, s=1.0, yaw=0.0, tilt=0.0):
    a = wall(k, x, y, z); return [kind, round(a[0], 3), round(a[1], 3), z, s, yaw, -tilt]        # the engine leans props clockwise


PROPS = [
    # A: boiler room
    on("A", 375, 735, -4.0, "wreck_boiler"), on("A", 965, 690, -4.0, "wreck_crate", 2.8), on("A", 1072, 692, -3.2, "wreck_crate", 3.4, .05), on("A", 1108, 556, -4.2, "wreck_crate", 2.3), on("A", 1212, 690, -4.6, "wreck_crate", 3.0, .06),
    on("A", 1212, 566, -4.6, "wreck_crate", 2.2, -.04), on("A", 1194, 490, -4.4, "wreck_crate", 2.3, .06), on("A", 1296, 655, -5.6, "wreck_crate", 3.6, .03), on("A", 1296, 508, -5.6, "wreck_crate", 3.4, -.05),
    on("A", 1060, 420, -8.4, "wreck_pipe_loop"), on("A", 400, 300, -8.4, "wreck_pipe_loop", 1.2), on("A", 700, 660, -8.2, "wreck_pipe_loop", 1.3, 3.14),
    on("A", 455, 165, 1.7, "wreck_chain", 1.0, 0, -.36), on("A", 92, 330, 1.9, "wreck_chain", .8, 0, -.16),
    on("A", 120, 300, 2.4, "wreck_cable_a"), on("A", 640, 150, 1.6, "wreck_cable_a", .95), on("A", 1070, 20, 2.4, "wreck_cable_a", 1.1, 3.14),
    on("A", 1300, 730, 2.6, "wreck_girder", 1.0, 0, .40), on("A", 160, 160, 2.0, "wreck_girder", .55, 0, .20),
    on("A", 125, 550, -1.5, "tree_red", 0.34), on("A", 975, 566, -2.2, "tree_red", 0.18), on("A", 545, 740, .4, "tree_red", 0.31), on("A", 1090, 692, .2, "tree_red", 0.25), on("A", 1315, 592, .2, "tree_red", 0.27),
    on("A", 475, 762, .5, "wreck_tubes", .8), on("A", 60, 756, .6, "wreck_tubes", .75), on("A", 1195, 672, .5, "wreck_tubes", 1.0), on("A", 1022, 556, -2.2, "wreck_tubes", .45),
    on("A", 110, 772, .4, "finger_teal", .7), on("A", 315, 770, .5, "finger_teal", .55), on("A", 960, 690, .2, "finger_teal", .6), on("A", 1300, 615, .4, "finger_teal", .85), on("A", 1000, 570, -1.2, "moss_b", 1.1), on("A", 1155, 492, -1.4, "moss_b", 1.4), on("A", 1300, 385, -2.4, "moss_b", 1.2),
    # B: cargo hold
    on("B", 908, 478, -5.0, "wreck_crate", 2.3), on("B", 984, 474, -4.2, "wreck_crate", 2.3, .06), on("B", 906, 392, -5.0, "wreck_crate", 2.1, .03), on("B", 988, 392, -5.4, "wreck_crate", 1.3, .4), on("B", 700, 492, -3.6, "wreck_crate", 2.2, .1, -.28), on("B", 215, 540, -2.6, "wreck_crate_broken", 2.5, .1, .12), on("B", 330, 580, -1.2, "wreck_crate_broken", 2.6, -.2, -.2), on("B", 480, 565, -1.6, "wreck_crate_broken", 2.2, .5, .2),
    on("B", 1185, 440, -2.8, "wreck_winch"), on("B", 785, 0, -1.2, "wreck_hook"), on("B", 185, 170, 1.2, "wreck_chain", .75, 0, -.12),
    on("B", 722, 610, -3.2, "wreck_ladder"), on("B", 560, 190, -7.4, "wreck_rib"), on("B", 820, 210, -7.4, "wreck_rib"), on("B", 1130, 160, -7.4, "wreck_rib", .9), on("B", 60, 200, -7.4, "wreck_rib"),
    on("B", 960, 800, -4.8, "wreck_engine"), on("B", 1500, 690, -3.4, "wreck_screw"), on("B", 605, 672, -2.0, "wreck_lantern"),
    on("B", 500, 780, -3.4, "wreck_valve"), on("B", 560, 690, -4.6, "wreck_pipe_loop", 1.0), on("B", 650, 822, -1.4, "wreck_rail"), on("B", 810, 815, -1.4, "wreck_rail"), on("B", 990, 808, -1.4, "wreck_rail"), on("B", 1500, 330, -3.6, "wreck_rail", 1.0, 0, .30), on("B", 1310, 385, -3.6, "wreck_rail", 1.0, 0, .2),
    on("B", 75, 488, .4, "tree_rose", 0.53), on("B", 210, 552, .3, "stag_purple_a", .55), on("B", 280, 606, .4, "tree_rose", 0.25), on("B", 1212, 440, -5.5, "tree_rose", 0.35), on("B", 1490, 402, .4, "tree_rose", 0.30), on("B", 280, 960, .4, "tube_violet", .8), on("B", 365, 965, .5, "tree_rose", 0.35), on("B", 1390, 900, .4, "tree_rose", 0.50), on("B", 1570, 850, .4, "tree_rose", 0.40),
    on("B", 480, 600, 1.1, "moss_b", 1.5), on("B", 430, 60, .8, "moss_b", 1.9), on("B", 1045, 125, .8, "moss_b", 2.0), on("B", 1385, 465, 1.1, "moss_b", 1.7), on("B", 500, 70, .8, "moss_a", 1.5),
    # upper deck, seen from outside
    on("A", 420, -52, -2.0, "wreck_rail", 1.0), on("A", 640, -58, -2.0, "wreck_rail", 1.0), on("A", 1500, -58, -2.0, "wreck_rail", 1.0), on("A", 170, -44, -2.2, "wreck_winch", .8), on("B", 180, -58, -2.0, "wreck_rail", 1.0),
]
# colour, energy, range
LIGHTS = [
    (*wall("A", 560, 300, -5), -5, "39c8ff", 1.7, 9), (*wall("A", 1220, 330, -5), -5, "39c8ff", 2.2, 12), (*wall("A", 330, 560, 2), 2.0, "9ac8e8", 2.3, 12), (*wall("A", 1130, 540, 1.5), 1.5, "ffcf8a", 1.0, 9),
    (*wall("A", 1570, 390, .8), .8, "ffb52e", 1.0, 3.0), (*wall("B", 605, 690, -1.0), -1.0, "ffb347", 1.8, 5.5), (*wall("B", 840, 420, .8), .8, "ffc05a", 1.5, 7.5), (*wall("B", 960, 700, -1.2), -1.2, "ffc766", 1.7, 9),
    (*wall("B", 1450, 640, -1), -1.0, "4ab4e8", 1.6, 9), (*wall("B", 1180, 330, 1), 1.0, "78b8e8", 1.0, 9), (*wall("B", 330, 400, 0), 0.0, "5a90d8", .9, 10), (*wall("A", 850, 1050, 0), 0.0, "2f9ad0", 1.0, 9),
]
LOOT = [("safe", "safe", *pt("B", 825, 435)), ("helmet", "diving_helmet", *pt("A", 1592, 400)), ("gold", "gold_bars", *pt("A", 1552, 418)), ("bell", "ship_bell", *pt("B", 1330, 390)), ("ring", "ring_bolt", *pt("B", 912, 470)),
        ("tea", "crate_porcelain", *pt("A", 930, 670)), ("coil", "copper_coil", *pt("B", 1080, 440)), ("sextant", "sextant", *pt("A", 700, 690)), ("gauge", "pressure_gauge", *pt("B", 420, 940)), ("crate2", "crate_porcelain", *pt("A", 1300, 1060)), ("lamp", "copper_coil", *pt("A", 1000, 1070))]
