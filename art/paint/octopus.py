"""Cuts the City Octopus painting (art/paintings/city_octopus.png) into the parts of a working animal and its set.
Every part gets: a mask, a repaired texture (what the painter hid behind something is healed from neighbouring brushwork),
and a relief or ribbon mesh whose outline is the painting's own. python3 art/paint/octopus.py [textures] [meshes]
Space: painting pixels; 41.8 px = 1 m; the painting's middle is world (1050, -122)."""
import sys, os, json
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."); OUT = os.path.join(ROOT, "game/art/octopus/")
SRC = np.asarray(Image.open(os.path.join(ROOT, "art/paintings/city_octopus.png")).convert("RGB")).astype(np.float32) / 255
H, W = SRC.shape[:2]; PX = 41.8; CEN = np.array([1050.0, -122.0]); FOCAL, HALF = 45.0, 2.5
R, G, B = SRC[..., 0], SRC[..., 1], SRC[..., 2]
def poly(*rings, w=W, h=H):
    im = Image.new("L", (w * 2, h * 2)); d = ImageDraw.Draw(im)
    for r in rings: d.polygon([(x * 2, y * 2) for x, y in r], fill=255)
    return np.asarray(im.resize((w, h), Image.BOX)).astype(np.float32) / 255
def blur(a, s): return nd.gaussian_filter(a, (s, s, 0) if a.ndim == 3 else s)
SOLID = np.clip((np.maximum(R, G * .62) * 1.0 - B * .42 - .02) / .07, 0, 1)            # paint that is not water: water has almost no red in it
LUM = SRC.mean(-1); ROUGH = np.sqrt(np.maximum(blur(LUM ** 2, 2) - blur(LUM, 2) ** 2, 0))
WATER = nd.binary_opening((R < .45 * np.maximum(G, B)) & (B > .74 * G) & (ROUGH < .020), iterations=2)     # smooth as well as blue: moss in shadow is blue but never smooth
def matte(m, band=12, keep=None, least=160):
    """Trust the outline inside; near the edge let the paint itself decide."""
    d = nd.distance_transform_edt(m > .5); a = np.where(d > band, 1, np.maximum(nd.grey_closing(blur(SOLID, .5), 5), np.clip(d / band, 0, 1) ** 3)) * m
    if keep is not None: a = np.maximum(a, keep * m)
    lab, n = nd.label(a > .4); sz = nd.sum(np.ones_like(a), lab, range(1, n + 1)); big = np.isin(lab, 1 + np.where(np.array(sz) > least)[0]); return np.where(big | (nd.binary_dilation(big, iterations=2)), a, 0)

RNG = np.random.default_rng(5)
def heal(img, hole, src_ok, reach=260, cell=64, tries=500, grow=4):
    """Clone stamp, tile by tile: each tile takes the offset whose rim agrees best with what is already there."""
    img = img.copy(); hole = nd.binary_dilation(hole, iterations=grow); todo = hole.copy(); ok = src_ok & ~hole; h, w = hole.shape; lab, n = nd.label(hole)
    ys, xs = np.where(hole); cells = sorted({(y // cell, x // cell) for y, x in zip(ys, xs)}, key=lambda c: -np.mean(~hole[max(0, c[0] * cell - 8):(c[0] + 1) * cell + 8, max(0, c[1] * cell - 8):(c[1] + 1) * cell + 8]))
    for cy, cx in cells:
        y0, y1, x0, x1 = max(0, cy * cell - 7), min(h, (cy + 1) * cell + 7), max(0, cx * cell - 7), min(w, (cx + 1) * cell + 7); t = todo[y0:y1, x0:x1]; m = np.zeros((h, w), bool); m[cy * cell:(cy + 1) * cell, cx * cell:(cx + 1) * cell] = True; need = (m & hole)[y0:y1, x0:x1]
        if not need.any(): continue
        rim = nd.binary_dilation(need, iterations=6) & ~t; best, bo = 1e9, None
        for k in range(tries):
            r = reach * (1 + 2 * k / tries); dy, dx = int(RNG.uniform(-r, r) * .7), int(RNG.uniform(-r, r)); a0, a1, b0, b1 = y0 + dy, y1 + dy, x0 + dx, x1 + dx
            if a0 < 0 or b0 < 0 or a1 > h or b1 > w: continue
            s = ok[a0:a1, b0:b1]; miss = (~s & need).mean()
            if miss > .04: continue
            q = rim & s; c = (np.abs(img[a0:a1, b0:b1] - img[y0:y1, x0:x1])[q].mean() if q.sum() > 12 else .25) + miss * 3 + .00006 * (abs(dx) + abs(dy))
            if c < best: best, bo = c, (dy, dx)
        if bo is None: todo[y0:y1, x0:x1] &= ~need; img[y0:y1, x0:x1][need] = blur(img, 9)[y0:y1, x0:x1][need]; continue
        f = np.clip(blur(nd.binary_dilation(need, iterations=2).astype(np.float32), 2.2) * 1.4, 0, 1)[..., None]; f = np.where(t[..., None], np.where(need[..., None], np.maximum(f, .999), 0), f * .7)
        dy, dx = bo; img[y0:y1, x0:x1] = img[y0:y1, x0:x1] * (1 - f) + img[y0 + dy:y1 + dy, x0 + dx:x1 + dx] * f; todo[y0:y1, x0:x1] &= ~need
    return img

# ------------------------------------------------------------------ outlines
BODY = [(588, 662), (598, 632), (614, 604), (640, 574), (668, 548), (700, 528), (740, 520), (775, 512), (800, 500), (830, 500), (858, 486), (885, 462), (900, 440), (908, 415), (920, 398), (938, 372), (956, 350), (968, 322), (958, 300), (962, 236), (953, 222), (965, 208), (990, 210), (996, 232), (986, 296),
        (1008, 286), (1000, 206), (992, 190), (1020, 180), (1040, 186), (1036, 208), (1028, 216), (1028, 276), (1046, 262), (1075, 244), (1072, 190), (1062, 176), (1084, 160), (1086, 148), (1108, 140), (1128, 146), (1126, 172), (1118, 184), (1120, 212), (1150, 178), (1156, 118), (1126, 112), (1140, 92), (1158, 84), (1170, 100), (1196, 104), (1194, 96), (1172, 92), (1182, 74), (1200, 66), (1222, 72), (1206, 92), (1204, 112), (1230, 112), (1232, 60), (1216, 52), (1238, 34), (1280, 18), (1300, 26), (1298, 50), (1288, 98),
        (1312, 92), (1330, 88), (1348, 66), (1336, 52), (1360, 40), (1380, 20), (1404, 26), (1410, 10), (1440, 22), (1470, 30), (1510, 36), (1560, 60), (1620, 84), (W, 110), (W, H), (560, H), (560, 760), (584, 716)]
EYE_UP = [(944, 472), (950, 452), (960, 432), (974, 416), (992, 405), (1012, 400), (1034, 402), (1056, 410), (1074, 420), (1090, 424)]; EYE_DN = [(944, 472), (956, 476), (972, 483), (992, 488), (1012, 487), (1032, 481), (1050, 468), (1064, 452), (1076, 436), (1090, 424)]
RING = [(304, 262), (314, 238), (326, 200), (336, 172), (328, 140), (346, 130), (346, 116), (362, 102), (380, 88), (398, 88), (412, 100), (420, 74), (436, 62), (450, 44), (466, 44), (494, 50), (520, 44), (600, 60), (614, 104), (610, 152), (594, 168), (578, 166), (576, 200), (566, 210), (560, 246), (550, 252), (544, 214), (538, 168), (532, 192), (524, 200), (520, 172), (492, 176), (468, 190), (448, 214), (434, 234), (434, 262), (402, 274), (346, 294), (330, 284)]
SHAFT = [(1450, 462), (1460, 424), (1484, 412), (1512, 398), (1532, 400), (1536, 378), (1556, 370), (1584, 368), (1604, 364), (1616, 384), (1598, 430), (1576, 490), (1546, 566), (1522, 640), (1506, 700), (1494, 752), (1366, 742), (1378, 700), (1394, 650), (1416, 592), (1434, 530)]
PLINTH = [(1354, 700), (1372, 694), (1390, 720), (1396, 688), (1420, 682), (1450, 694), (1462, 726), (1500, 742), (1492, 764), (1446, 780), (1432, 806), (1410, 850), (1280, 850), (1300, 830), (1310, 806), (1318, 780), (1326, 768), (1324, 750), (1338, 746), (1340, 728)]
PIECES = {      # name: (outline, z, relief in metres, repair, matte?)
    "ring": ([RING], -3.4, .9, False), "column": ([SHAFT, PLINTH], -2.6, 1.2, True),
    "stub_a": ([[(480, 941), (484, 872), (482, 858), (520, 842), (552, 826), (584, 814), (604, 816), (640, 820), (646, 838), (640, 900), (642, 941)]], .8, .7, False), "stub_b": ([[(258, 846), (264, 800), (270, 740), (296, 734), (304, 722), (336, 716), (340, 744), (332, 770), (334, 846), (334, 941), (258, 941)]], .2, .6, False),
    "rubble_a": ([[(1026, 941), (1032, 880), (1040, 862), (1066, 856), (1068, 842), (1088, 832), (1124, 836), (1150, 848), (1166, 836), (1196, 830), (1204, 852), (1212, 866), (1206, 941)]], -.4, .8, False), "rubble_b": ([[(760, 941), (770, 900), (786, 880), (806, 866), (842, 852), (880, 846), (908, 846), (920, 870), (930, 941)]], -.4, .7, False),
    "pier": ([[(1210, 941), (1212, 850), (1218, 790), (1212, 774), (1236, 766), (1262, 764), (1262, 780), (1254, 800), (1256, 850), (1270, 830), (1290, 806), (1300, 822), (1340, 804), (1400, 806), (1460, 818), (1500, 850), (1500, 941)]], -2.4, .9, False),
    "aqueduct_l": ([[(0, 236), (60, 238), (64, 206), (90, 216), (140, 226), (190, 246), (222, 276), (222, 296), (196, 306), (200, 520), (150, 520), (0, 560)]], -17, 1.5, False), "aqueduct_c": ([[(884, 200), (886, 90), (920, 52), (980, 32), (1050, 18), (1120, 10), (1240, 4), (1240, 60), (1190, 62), (1130, 88), (1108, 122), (1040, 126), (980, 126), (940, 138), (904, 160)]], -23, 1.2, False),
    "front_l": ([[(0, 336), (22, 350), (34, 396), (46, 400), (48, 560), (56, 530), (78, 532), (80, 600), (130, 606), (150, 640), (164, 690), (196, 712), (196, 790), (206, 820), (208, 770), (222, 748), (236, 790), (240, 824), (262, 840), (312, 830), (340, 820), (380, 812), (406, 850), (404, 874), (440, 890), (470, 910), (490, 941), (0, 941)]], 7.0, .3, False),
    "front_r": ([[(1200, 941), (1236, 900), (1270, 906), (1280, 930), (1340, 910), (1390, 884), (1440, 870), (1440, 800), (1480, 770), (1510, 760), (1560, 800), (1580, 770), (1598, 730), (1620, 700), (1628, 670), (1660, 652), (W, 650), (W, 941)]], 7.0, .3, False)}
# arms: (x, y, half width), painted range as fractions of the control points; outside it the brushwork is mirrored
ARMS = {
    "lift": ([(1010, 372, 50), (945, 350, 58), (880, 335, 62), (822, 328, 66), (770, 300, 66), (732, 254, 62), (706, 204, 58), (688, 154, 53), (667, 106, 46), (634, 70, 37), (590, 52, 29), (548, 56, 25), (516, 68, 17), (494, 74, 5)], 3.3, 11.7),
    "sweep": ([(1530, 730, 40), (1450, 708, 42), (1385, 694, 44), (1325, 693, 44), (1262, 700, 45), (1204, 722, 46), (1152, 762, 47), (1098, 808, 46), (1030, 836, 46), (955, 842, 50), (880, 836, 58), (800, 822, 68), (724, 802, 77), (652, 776, 79), (586, 736, 75), (520, 692, 69), (455, 654, 61), (390, 628, 55), (320, 616, 51), (252, 628, 46), (190, 654, 38), (138, 690, 27), (100, 726, 15), (74, 760, 4)], 5.3, 19.4),
    "coil": ([(1500, 688, 8), (1530, 684, 18), (1556, 662, 28), (1566, 628, 33), (1562, 588, 36), (1534, 554, 38), (1488, 531, 38), (1440, 526, 38), (1392, 532, 37), (1356, 560, 30), (1346, 600, 26), (1358, 638, 21), (1382, 664, 12), (1400, 676, 4)], 1.2, 11.4),
    "far_a": ([(446, 420, 2), (462, 376, 20), (490, 332, 25), (530, 306, 25), (575, 300, 26), (622, 314, 28), (664, 340, 28), (704, 368, 25), (744, 392, 18), (800, 420, 1)], 2.1, 6.2),
    "far_b": ([(846, 330, 3), (866, 286, 28), (884, 232, 32), (916, 186, 34), (962, 158, 32), (1016, 148, 30), (1066, 154, 28), (1106, 176, 26), (1150, 210, 24), (1200, 250, 2)], 2.3, 6.2),
    "far_c": ([(8, 610, 1), (44, 574, 16), (90, 546, 20), (136, 534, 21), (184, 534, 21), (230, 550, 19), (270, 578, 13), (306, 616, 1)], 2.2, 5.0)}
N = 24
def spine(name, n):
    """The very curve the game draws: Catmull-Rom through the points to 24 knots, Hermite between knots."""
    P = np.array(ARMS[name][0], float); L = len(P) - 1; K = []
    for u in np.linspace(0, L, N):
        i = min(int(u), L - 1); f = u - i; p1, p2 = P[i], P[i + 1]; p0 = P[i - 1] if i else p1 * 2 - p2; p3 = P[i + 2] if i < L - 1 else p2 * 2 - p1
        K.append(.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3))
    K = np.array(K); C, T = [], []
    for s in np.linspace(0, N - 1, n):
        i = min(int(s), N - 2); f = s - i; b, c = K[i], K[i + 1]; a = K[i - 1] if i else b * 2 - c; d = K[i + 2] if i < N - 2 else c * 2 - b; m0, m1 = (c - a) / 2, (d - b) / 2; f2, f3 = f * f, f ** 3
        C.append(b * (2 * f3 - 3 * f2 + 1) + m0 * (f3 - 2 * f2 + f) + c * (3 * f2 - 2 * f3) + m1 * (f3 - f2)); T.append(b * (6 * f2 - 6 * f) + m0 * (3 * f2 - 4 * f + 1) + c * (6 * f - 6 * f2) + m1 * (3 * f2 - 2 * f))
    C, T = np.array(C), np.array(T); T = T[:, :2] / np.linalg.norm(T[:, :2], axis=1)[:, None]; return C, T
def sample(img, x, y): return np.stack([nd.map_coordinates(img[..., k], [y, x], order=1, mode="nearest") for k in range(img.shape[2])], -1)
def arm_mask(name, grow=0):
    C, T = spine(name, 260); m = Image.new("L", (W, H)); d = ImageDraw.Draw(m); n = np.stack([-T[:, 1], T[:, 0]], 1); w = C[:, 2:] + grow; a, b = C[:, :2] + n * w, C[:, :2] - n * w
    for i in range(len(C) - 1): d.polygon([tuple(q) for q in (a[i], a[i + 1], b[i + 1], b[i])], fill=255)
    return np.asarray(m) > 127
TW = 160
def strip(name, img):
    pts, sa, sb = ARMS[name]; L = len(pts) - 1; C, T = spine(name, 40); ln = np.linalg.norm(np.diff(C[:, :2], axis=0), axis=1).sum(); n = int(ln * 1.1); C, T = spine(name, n); s = np.linspace(0, L, n)
    src = np.where(s < sa, 2 * sa - s, np.where(s > sb, 2 * sb - s, s)); src = np.clip(src, sa, sb); idx = np.clip((src / L * (n - 1)).round().astype(int), 0, n - 1); v = np.linspace(-1, 1, TW); c, t = C[idx], T[idx]; nn = np.stack([-t[:, 1], t[:, 0]], 1)
    X = c[:, 0:1] + nn[:, 0:1] * c[:, 2:3] * v * 1.06; Y = c[:, 1:2] + nn[:, 1:2] * c[:, 2:3] * v * 1.06; col = sample(img, X, Y); sol = 1 - sample(WATER[..., None].astype(np.float32), X, Y)[..., 0]
    V = np.abs(v)[None]; wet = (nd.gaussian_filter(sol, (1.2, .8)) < .45) & (V > .42); lab, _ = nd.label(wet | (V > .985)); a = (~np.isin(lab, np.unique(np.concatenate([lab[:, 0], lab[:, -1]])))).astype(np.float32); a = nd.binary_opening(np.pad(a > .5, 8, mode="edge"), iterations=2)[8:-8, 8:-8].astype(np.float32)
    body = nd.gaussian_filter1d(np.where(V < .5, 1.0, a), 3, axis=0); a = np.clip((body - .3) * 2.4, 0, 1)
    if name.startswith("far"): a = np.clip((1 - V) * 7, 0, 1) * np.ones_like(a); return np.concatenate([col, a[..., None]], -1).transpose(1, 0, 2)
    front = np.zeros((H, W), np.float32)
    for k in ("stub_a", "stub_b", "rubble_a", "rubble_b", "pier", "front_l", "front_r") + (("ring",) if name == "sweep" else ()): front = np.maximum(front, poly(*PIECES[k][0]))
    if name == "sweep": front = np.maximum(front, poly([(1268, 680), (1290, 668), (1340, 668), (1340, 800), (1262, 800)]))
    hole = (sample(front[..., None], X, Y)[..., 0] > .2)
    if hole.any(): col = heal(col, hole & (a > .1), (a > .9) & ~hole, 150, 40, 500, 3)
    return np.concatenate([col, a[..., None]], -1).transpose(1, 0, 2)          # width of the picture runs along the arm

def bleed(rgb, a, n=10):          # paint past the edge, so filtering never pulls water in
    i = nd.distance_transform_edt(a < .6, return_distances=False, return_indices=True); return np.where((a < .6)[..., None], rgb[i[0], i[1]], rgb)
def save(name, rgb, a):
    Image.fromarray((np.clip(np.concatenate([bleed(rgb, a), a[..., None]], -1), 0, 1) * 255 + .5).astype(np.uint8)).save(OUT + name + ".png"); f = OUT + name + ".png.import"
    if not os.path.exists(f): open(f, "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://art/octopus/%s.png"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n' % name)

BOXES = {k: (max(0, int(min(x for r in v[0] for x, y in r)) - 4), max(0, int(min(y for r in v[0] for x, y in r)) - 4), min(W, int(max(x for r in v[0] for x, y in r)) + 4), min(H, int(max(y for r in v[0] for x, y in r)) + 4)) for k, v in PIECES.items()}
BX0, BY0, EXT, EXTB = 556, 0, 300, 90             # the body's picture, and how far it is carried on past the painting's right edge
def body_z(x, y):
    """Relief of the hill, metres toward the viewer."""
    s = lambda a, b, t: np.clip((t - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((t - a) / (b - a), 0, 1)); d = np.hypot((x - 1012) / 120, (y - 446) / 74)
    return 3.2 * s(560, 900, x) * s(60, 420, y) + 1.5 * np.exp(-d ** 2) + 1.0 * np.exp(-(((x - 1300) / 260) ** 2 + ((y - 330) / 110) ** 2)) - 1.0 * s(560, 760, y) - 1.2 * s(1500, 1900, x)

def textures():
    os.makedirs(OUT, exist_ok=True); tan = (R > .50) & (G > .37) & (B > .22) & (R - B > .16) & (R - G < .24) & (G - B > .06) & (B > .52 * G)
    zone = poly([(715, 470), (770, 380), (850, 330), (930, 300), (1040, 270), (1060, 290), (1085, 270), (1180, 170), (1290, 160), (1290, 230), (1240, 270), (1190, 290), (1130, 345), (1060, 350), (960, 360), (905, 410), (870, 450), (790, 470), (730, 475)]) > .5; yy, xx = np.mgrid[:H, :W]; zone &= (np.hypot(xx - 1100, yy - 302) > 42) & (np.hypot(xx - 1056, yy - 277) > 27)
    # the stones that slide off its brow
    st = nd.binary_opening(nd.binary_closing(nd.gaussian_filter((tan & zone).astype(float), 1.2) > .5, iterations=2), iterations=2); lab, n = nd.label(st); got = []
    for i, sl in enumerate(nd.find_objects(lab)):
        m = nd.binary_fill_holes(lab[sl] == i + 1); hh, ww = m.shape
        if m.sum() < 90 or m.sum() > 6000 or ww > 110: continue
        got.append((m.sum(), sl, m))
    got.sort(key=lambda q: -q[0]); got = got[:22]; info = []; atlas = np.zeros((256, 1024, 4), np.float32); ax = ay = rowh = 0
    for k, (_, sl, m) in enumerate(got):
        hh, ww = m.shape
        if ax + ww + 4 > 1024: ax, ay, rowh = 0, ay + rowh + 4, 0
        rgb = bleed(SRC[sl], nd.binary_erosion(m, iterations=1).astype(float)); atlas[ay:ay + hh, ax:ax + ww, :3] = rgb; atlas[ay:ay + hh, ax:ax + ww, 3] = np.clip(blur(m.astype(np.float32), .6) * 1.3, 0, 1); info.append([sl[1].start + ww / 2, sl[0].start + hh / 2, ww, hh, ax / 1024, ay / 256, ww / 1024, hh / 256]); ax += ww + 4; rowh = max(rowh, hh)
    Image.fromarray((atlas * 255).astype(np.uint8)).save(OUT + "stones.png"); save("stones", atlas[..., :3], atlas[..., 3]); json.dump(info, open(OUT + "stones.json", "w")); print("stones", len(info))
    # heal the hill
    front = np.zeros((H, W), bool)
    for k in ("ring", "column", "stub_a", "stub_b", "rubble_a", "rubble_b", "pier", "front_l", "front_r"): front |= poly(*PIECES[k][0]) > .3
    for k in ("lift", "sweep", "coil"): front |= arm_mask(k, 5)
    hud = poly([(1505, 8), (1664, 8), (1664, 160), (1505, 160)]) > .5; loose = nd.binary_dilation(tan & zone, iterations=3); mask = poly(BODY); inside = mask > .5
    hole = (front | hud | loose) & inside; good = inside & ~front & ~hud & ~loose & ~(poly([(915, 480), (930, 410), (980, 370), (1060, 375), (1115, 415), (1080, 490), (1000, 512), (930, 505)]) > .5); hide = poly([(890, 470), (930, 340), (1010, 330), (1290, 240), (1400, 250), (1400, 420), (1200, 500), (1000, 545), (800, 560), (770, 510)]) > .5; brow = poly([(690, 540), (690, 460), (880, 300), (1000, 230), (1300, 150), (1300, 420), (900, 540)]) > .5
    img = heal(SRC, hole & brow, good & hide & (blur(LUM, 5) > .13), 260, 30, 500); img = heal(img, hole & ~brow, good, 230, 56, 420)
    e = poly(EYE_UP + EYE_DN[::-1]); a = matte(mask, 12, keep=((np.arange(H)[:, None] > 470) | ((np.arange(H)[:, None] > 318) & (np.arange(W)[None] > 880))).astype(np.float32) * np.ones((1, W)))
    full = np.pad(img[:, BX0:], ((0, EXTB), (0, EXT), (0, 0)), mode="reflect"); fa = np.pad(a[:, BX0:], ((0, EXTB), (0, EXT)), mode="reflect"); new = np.zeros(fa.shape, bool); new[:, W - BX0:] = True; new[H:] = True
    top = np.interp(np.arange(EXT), [0, 90, 200, EXT], [112, 128, 176, 300]); yy, xx = np.mgrid[:fa.shape[0], :fa.shape[1]]; ex = np.clip(xx - (W - BX0), 0, EXT - 1); fa = np.where(xx >= W - BX0, (yy > top[ex] + 7 * np.sin(xx * .21) + 5 * np.sin(xx * .53)).astype(np.float32), fa); full = heal(full, new & (fa > .02), ~new & (fa > .9) & (xx > 760), 300, 64, 500, 2)
    fade = np.clip((xx - (W - BX0) + 60) / (EXT + 60), 0, 1); mist = np.clip((yy - 640) / 220, 0, 1) * np.clip((330 - xx) / 300, 0, 1); left = np.clip((xx - 4 + np.clip((560 - yy) / 40, 0, 1) * 400) / 130, 0, 1); weight = np.clip(1 - fade ** 1.5 * .9, 0, 1) * (1 - .7 * mist) * left
    save("body", full, np.where(fa > .5, .5 + .5 * weight * np.clip(fa, 0, 1), fa * .9)); u = np.linspace(944, 1090, 17); json.dump({"up": np.interp(u, *zip(*EYE_UP)).round(1).tolist(), "dn": np.interp(u, *zip(*EYE_DN)).round(1).tolist()}, open(OUT + "eye.json", "w"))
    for k, v in PIECES.items():
        x0, y0, x1, y1 = BOXES[k]; m = poly(*v[0]); im = SRC; far = k.startswith("aqueduct"); cover = np.zeros((H, W), bool)
        for q, o in PIECES.items():
            if o[1] > v[1] and q != k: cover |= poly(*o[0]) > .3
        if k == "column": cover |= arm_mask("coil", 14)
        if far: cover |= nd.binary_dilation((R > .22) & (np.arange(H)[:, None] > 290), iterations=4)
        cover &= m > .3
        if k.startswith("front"): save(k, im[y0:y1, x0:x1], m[y0:y1, x0:x1]); continue
        if k == "column":       # walk along the flutes to find an uncovered stretch
            f = np.zeros((H, W), bool); im = SRC.copy(); sh = poly(SHAFT) > .5; left = cover & sh
            for d in (0, 60, -60, 80, -80, 100, -100, 120, -120, 140, -140, 160, -160, 180, -180, 200, -200, 230, -230):
                if not d: continue
                o = (d, -round(d * .405)); src = nd.shift(SRC, (o[0], o[1], 0), order=0, mode="nearest"); okk = nd.shift((sh & ~cover & (np.arange(H)[:, None] < 682) & (np.arange(H)[:, None] > 440)).astype(float), o, order=0) > .5; t = left & okk; im[t] = src[t]; left &= ~t
            im = np.where((cover & sh)[..., None], im * .86, im); edge = np.clip(blur((cover & sh).astype(np.float32), 5) * 4 * (1 - blur((cover & sh).astype(np.float32), 5)), 0, 1)[..., None]; im = im * (1 - edge) + nd.gaussian_filter(im, (6, 1, 0)) * edge; cover &= ~sh | left
        if cover.any(): im = heal(im, cover, (m > .9) & ~cover, 160, 40, 400, 2)
        al = matte(m, {"ring": 26, "hanger": 34, "aqueduct_l": 5, "aqueduct_c": 3}.get(k, 9), least=600 if k == "ring" else 160)
        if k == "aqueduct_c": al = m * (1 - np.clip((blur(B, 2) - .335) / .05, 0, 1))
        if k == "aqueduct_l": al = np.maximum(al * (np.arange(H)[:, None] < 300), m * (np.arange(H)[:, None] >= 268)); al = np.where(al > .5, .5 + .5 * np.clip((540 - np.arange(H)[:, None]) / 120, 0, 1), al)
        elif k != "hanger": al = np.where(al > .5, al * (.5 + .5 * np.clip((960 - np.arange(H)[:, None]) / 90, 0, 1)), al)
        save(k, im[y0:y1, x0:x1], al[y0:y1, x0:x1])
    for k in ARMS: im = strip(k, SRC); save("arm_" + k, im[..., :3], im[..., 3])

def unwarp(p, z):
    """Painting pixel at depth z -> world metres that land on that pixel when the camera stands where the painter stood."""
    w = np.array([CEN[0] + (p[0] - W / 2) / PX, CEN[1] - (p[1] - H / 2) / PX]); d = np.sign(z) * max(abs(z) - HALF, 0); s = FOCAL / (FOCAL - d); sh = 1.5 * (1 - np.exp(z * .16)) if z < 0 else -z * .24; return [CEN[0] + (w[0] - CEN[0]) / s, CEN[1] + (w[1] - CEN[1] - sh) / s, z]
def meshes():
    sys.path.insert(0, os.path.join(ROOT, "art/blender")); from lib import Mesh, export
    white = np.array([1.0, 1, 1]); parts = {}
    def relief(name, x0, y0, wpx, hpx, zf, step):
        m = Mesh(); al = np.asarray(Image.open(OUT + name + ".png"))[..., 3]; nx, ny = max(2, round(wpx / step)), max(2, round(hpx / step)); ids = {}
        def v(i, j):
            if (i, j) not in ids: x, y = x0 + wpx * i / nx, y0 + hpx * j / ny; ids[i, j] = m.vert(unwarp((x, y), zf(x, y)), (i / nx, j / ny))
            return ids[i, j]
        for i in range(nx):
            for j in range(ny):
                a, b, c, d = int(wpx * i / nx), int(wpx * (i + 1) / nx) + 1, int(hpx * j / ny), int(hpx * (j + 1) / ny) + 1
                if al[c:d, a:b].max() > 8: m.face([v(i, j), v(i, j + 1), v(i + 1, j + 1), v(i + 1, j)], white, True)
        return m
    parts["Body"] = relief("body", BX0, BY0, W - BX0 + EXT, H + EXTB, lambda x, y: -9.0 + float(body_z(x, y)), 12)
    for k, v in PIECES.items():
        x0, y0, x1, y1 = BOXES[k]; al = np.asarray(Image.open(OUT + k + ".png"))[..., 3] > 100; d = nd.gaussian_filter(np.minimum(nd.distance_transform_edt(al), 40) / 40, 5); z, r = v[1], v[2]
        parts[k] = relief(k, x0, y0, x1 - x0, y1 - y0, lambda x, y: z + r * float(np.sqrt(d[min(int(y - y0), d.shape[0] - 1), min(int(x - x0), d.shape[1] - 1)])), 10)
    al = np.asarray(Image.open(OUT + "stones.png"))
    for i, q in enumerate(json.load(open(OUT + "stones.json"))):
        m = Mesh(); u0, v0, du, dv = q[4:]; k = 9; a = al[int(v0 * 256):int((v0 + dv) * 256), int(u0 * 1024):int((u0 + du) * 1024), 3] > 120; d = np.minimum(nd.distance_transform_edt(np.pad(a, 1))[1:-1, 1:-1] / 9, 1); h, w = a.shape
        m.grid([[[(x / k - .5) * q[2] / PX, (.5 - y / k) * q[3] / PX, .45 * d[min(int(y / k * h), h - 1), min(int(x / k * w), w - 1)] * min(q[2], q[3]) / PX] for y in range(k + 1)] for x in range(k + 1)], white, lambda x, y: (u0 + du * x / k, v0 + dv * y / k)); parts["Stone%d" % i] = m
    export("octo_parts", parts); arms = {}; ctrl = {}
    for k, (pts, sa, sb) in ARMS.items():
        C, _ = spine(k, 160); m = Mesh(); q = 8; m.grid([[[i / 159, (1 - j / q * 2) * C[i, 2] * 1.06 / PX, .55 * C[i, 2] / PX * math_sqrt(1 - (j / q * 2 - 1) ** 2)] for j in range(q + 1)] for i in range(160)], white, lambda i, j: (i / 159, j / q)); arms[k] = m; ctrl[k] = [[p[0], p[1]] for p in pts]
    export("octo_arms", arms); json.dump(ctrl, open(OUT + "arms.json", "w"))
math_sqrt = lambda v: float(np.sqrt(max(v, 0)))
if __name__ == "__main__":
    w = sys.argv[1:] or ["textures", "meshes"]
    if "textures" in w: textures()
    if "meshes" in w: meshes()
