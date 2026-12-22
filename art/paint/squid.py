"""The Emperor of Midnight Canyon, 1,640 m (art/paintings/squid.webp).  python3 art/paint/squid.py [preview.png]
Body, pupil and six arms as strips. The painting ends before the animal does: the last of the mantle and its fins carry on past the frame."""
import json
from place import *
import octopus as O
OUT = os.path.join(ROOT, "game/art/squid/"); os.makedirs(OUT, exist_ok=True); PPM = 28.0; UP, RIGHT = 140, 440; EYE = (1165, 352)
S0 = np.asarray(Image.open(os.path.join(ROOT, "art/paintings/squid.webp")).convert("RGB")).astype(np.float32) / 255
def edge(p): return np.interp(np.arange(W), [a for a, b in p], [b for a, b in p])
F1 = edge([(1335, 198), (1370, 163), (1400, 132), (1450, 107), (1500, 90), (1550, 86), (1600, 92), (1672, 104)]); T = edge([(1200, 250), (1250, 222), (1300, 205), (1335, 195), (1400, 178), (1450, 165), (1500, 155), (1550, 145), (1600, 133), (1672, 118)])
B = edge([(1260, 385), (1300, 370), (1400, 380), (1450, 350), (1500, 315), (1550, 300), (1600, 285), (1625, 260), (1650, 228), (1672, 212)]); F2 = edge([(1250, 400), (1270, 412), (1300, 416), (1350, 408), (1400, 396), (1450, 377), (1500, 373), (1550, 355), (1575, 330), (1590, 312), (1625, 290), (1672, 262)])
def body():
    src = S0.copy(); rad = nd.binary_dilation(disc(1583, 85, 74) > .5, iterations=3); fin = (YY > F1 + 4) & (YY < T - 4) & (XX > 1370); hide = (YY > T + 4) & (YY < T + 60) & (XX > 1370)
    rad = nd.binary_dilation(rad, iterations=5); src = smooth(src, rad & (YY <= T + 1), .012, avoid=~((YY > F1 + 5) & (YY < T - 3) & (XX > 1370))); src = O.heal(src, rad & (YY > T + 1), hide & ~rad, 260, 40, 500, 2)
    im = np.zeros((H + UP, W + RIGHT, 3), np.float32); im[UP:, :W] = src; al = np.zeros(im.shape[:2], np.float32); y, x = np.mgrid[-UP:H, 0:W + RIGHT].astype(np.float32)
    u = np.clip((x - W) / (RIGHT - 30.0), 0, 1); c = 165 - .30 * (x - W); m = 47 * (1 - u) ** .75; b1 = (13 + 330 * u * (1 - u) ** 1.4) * (1 - u) ** .4; b2 = (50 + 210 * u * (1 - u) ** 1.4) * (1 - u) ** .5; E = [c - m - b1, c - m, c + m, c + m + b2]
    sx = np.clip(W - 1 - (x - W) * .62, 0, W - 1); G = [F1, T, B, F2]; g = [nd.map_coordinates(q, [sx], order=1) for q in G]; sy = np.zeros_like(x); tail = (x >= W) & (y > E[0]) & (y < E[3]) & (u < 1)
    for i in range(3): s = (y >= E[i]) & (y <= E[i + 1]); sy = np.where(s, g[i] + 2 + (y - E[i]) / np.maximum(E[i + 1] - E[i], .5) * np.maximum(g[i + 1] - g[i] - 4, 0), sy)
    col = O.sample(src, sx, sy); im = np.where(tail[..., None], col, im)
    ring = [(1200, 250), (1160, 254), (1120, 256), (1100, 270), (1104, 286), (1084, 300), (1094, 316), (1070, 334), (1086, 350), (1062, 372), (1082, 388), (1066, 412), (1092, 418), (1118, 416), (1150, 400), (1180, 398), (1210, 402), (1232, 398), (1252, 404)]
    k = poly(ring + [(q, F2[q]) for q in range(1255, W, 8)] + [(W, F2[W - 1]), (W, F1[W - 1])] + [(q, F1[q]) for q in range(W - 4, 1335, -8)] + [(q, T[q]) for q in range(1330, 1205, -8)]); wet = (S0[..., 0] < S0[..., 1] * .92) & (S0[..., 0] < .16) & (XX < 1345)
    al[UP:, :W] = k * ~nd.binary_opening(wet, iterations=2); al = np.maximum(al, tail * 1.0); al = np.clip(blur(al, .8) * 1.6 - .3, 0, 1)
    fade = np.ones_like(al); fade[UP:, :W] = 1; al = np.where(al > .5, .5 + .5 * np.maximum(fade, .0) * np.clip(al, 0, 1), 0)
    pup = disc(*EYE, 15.5); hole = nd.binary_dilation(pup > .3, iterations=2); im[UP:, :W] = np.where((XX > 1140)[..., None] & (XX < 1195)[..., None], tele(im[UP:, :W], hole, 9), im[UP:, :W]); return im, al, pup
def put(name, rgb, a, x0, y0, x1, y1, pv, info): Image.fromarray((np.clip(np.dstack([O.bleed(rgb, a), a])[y0:y1, x0:x1], 0, 1) * 255 + .5).astype(np.uint8)).save(OUT + name + ".png"); info[name] = dict(size=[x1 - x0, y1 - y0], pivot=[pv[0] - x0, pv[1] - y0])
ARMS = {      # x, y, half width; crown to tip
    "a": [(1090, 335, 27), (1050, 322, 27), (1010, 306, 26), (970, 288, 24), (930, 262, 21), (895, 236, 19), (850, 213, 17), (800, 206, 15), (750, 209, 13), (700, 221, 10), (662, 244, 7), (643, 270, 5), (646, 288, 2)],
    "b": [(1030, 322, 36), (990, 316, 34), (950, 316, 32), (900, 318, 29), (850, 322, 27), (800, 329, 25), (750, 332, 22), (700, 331, 22), (650, 322, 21), (600, 301, 20), (561, 262, 18), (543, 222, 15), (546, 182, 12), (571, 146, 10), (618, 122, 8), (668, 115, 7), (718, 122, 6), (768, 143, 5), (818, 168, 4), (860, 176, 3), (892, 169, 1)],
    "c": [(1090, 366, 28), (1030, 388, 26), (980, 402, 24), (930, 411, 21), (880, 430, 18), (842, 463, 15), (800, 496, 11), (750, 511, 8), (700, 518, 7), (656, 541, 5), (633, 570, 4), (641, 588, 2)],
    "d": [(1082, 410, 26), (1050, 465, 27), (1010, 506, 25), (960, 526, 21), (900, 537, 17), (840, 550, 13), (780, 561, 10), (720, 580, 9), (680, 607, 9), (655, 645, 8), (630, 680, 6), (590, 692, 4), (550, 695, 3), (536, 713, 1)],
    "e": [(1060, 360, 24), (1000, 362, 26), (950, 352, 24), (900, 360, 20), (862, 377, 15), (834, 402, 9), (822, 425, 5), (828, 437, 2)],
    "f": [(1010, 474, 24), (970, 490, 24), (930, 513, 24), (900, 545, 22), (878, 585, 20), (850, 621, 18), (810, 645, 13), (760, 643, 13), (700, 625, 13), (640, 612, 12), (580, 621, 11), (532, 650, 9), (506, 690, 7), (507, 722, 4), (524, 744, 1)]}
GOOD = {"a": (.05, .55, 700, 27), "b": (.18, .62, 720, 27), "c": (.12, .40, 660, 27), "d": (.10, .40, 700, 27), "t": (.18, .62, 860, 15)}      # the stretch painted thick enough to paint with, length and half width of the arm made from it
def girth(k, s): g = (1 - s) ** .72 * .97 + .03 if k != "t" else np.where(s < .78, .62 - .16 * s, .50 + .75 * np.sin(np.clip((s - .78) / .22, 0, 1) * np.pi) ** .8) * np.clip((1.0 - s) * 14, .1, 1); return g * np.clip(.4 + s * 22, 0, 1)
def strips():
    """The brush runs back and forth over that stretch, faster where the arm is thinner, so suckers keep their shape right out to the tip."""
    for k, (lo, hi, ln, w0) in GOOD.items():
        pts = ARMS["b" if k == "t" else k]; O.ARMS[k] = (pts, 0, len(pts)); m = 1600; C, D = O.spine(k, m); d = np.r_[0, np.cumsum(np.hypot(*np.diff(C[:, :2], axis=0).T))]; n = int(ln * 1.15); s = np.linspace(0, 1, n); w = girth(k, s) * w0
        at = d[int(lo * m)]; way = 1; run = np.zeros(n)
        for q in range(n):
            run[q] = at; at += way * (ln / n) * min(np.interp(at, d, C[:, 2]) / w[q], 7.0)
            if at > d[int(hi * m)] and way > 0 or at < d[int(lo * m)] and way < 0: way = -way
        c = np.stack([np.interp(run, d, C[:, z]) for z in range(3)], 1); t = np.stack([np.interp(run, d, D[:, z]) for z in range(2)], 1); nn = np.stack([-t[:, 1], t[:, 0]], 1); v = np.linspace(-1, 1, 64); X = c[:, 0:1] + nn[:, 0:1] * c[:, 2:3] * v * 1.08; Y = c[:, 1:2] + nn[:, 1:2] * c[:, 2:3] * v * 1.08
        col = O.sample(S0, X, Y); r, g = col[..., 0], col[..., 1]; V = np.abs(v)[None]; a = (nd.gaussian_filter(((r > g * 1.05) & (r > .15)).astype(np.float32), 1.0) > .42) | (V < (.55 if k in "bt" else .3)); lab, z = nd.label(a); a = lab == lab[n // 2, 32]; a = nd.gaussian_filter((nd.binary_opening(np.pad(a, 6, mode="edge"), iterations=1)[6:-6, 6:-6] & (V < .985)).astype(np.float32), .7)
        if k in "bt": col = np.clip(col * np.array([1.6, 1.35, 1.25]), 0, 1)
        col = O.bleed(col, a); Image.fromarray((np.clip(np.dstack([col, a]), 0, 1).transpose(1, 0, 2) * 255 + .5).astype(np.uint8)).save(OUT + "arm_" + k + ".png"); INFO["arm_" + k] = dict(length=ln, wide=[float(q) * w0 * 1.32 for q in girth(k, np.linspace(0, 1, 60))])
INFO = {"ppm": PPM}
im, al, pup = body(); ys, xs = np.where(al > .02); x0, x1, y0, y1 = xs.min() - 2, xs.max() + 3, ys.min() - 2, ys.max() + 3; put("body", im, al, x0, y0, x1, y1, (EYE[0], EYE[1] + UP), INFO)
put("pupil", S0, pup * 1.0, EYE[0] - 18, EYE[1] - 18, EYE[0] + 18, EYE[1] + 18, EYE, INFO); strips(); json.dump(INFO, open(OUT + "squid.json", "w"), default=float)
if len(sys.argv) > 1:
    b = Image.open(OUT + "body.png"); o = Image.new("RGBA", (max(b.width, 1300), b.height + 420), (20, 60, 130, 255)); o.alpha_composite(b, (0, 0))
    for i, k in enumerate(GOOD): q = Image.open(OUT + "arm_%s.png" % k); o.alpha_composite(q.crop((0, 0, min(q.width, o.width), 64)), (0, b.height + 4 + i * 68))
    o.convert("RGB").save(sys.argv[1])
