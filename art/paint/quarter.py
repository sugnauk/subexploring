"""The Drowned Quarter, streets of the Sleeping City, built from the stones of its painting (octopus.py).  python3 art/paint/quarter.py [preview.png]
28 painting pixels to the metre. What is solid is read from the baked world, so the masonry stands exactly where the hull stops."""
import sys, json; ARG = sys.argv[1:]; sys.argv = sys.argv[:1]
from place import *
import octopus as O
sys.path.insert(0, os.path.join(ROOT, "tools/worldgen")); Image.MAX_IMAGE_PIXELS = None
OUT = os.path.join(ROOT, "game/art/quarter/"); os.makedirs(OUT, exist_ok=True); PPM = 28.0; RIG = {"_": {"ppm": PPM}}; R = np.random.default_rng(11); PIC = []
X0, X1, Y0, Y1 = 916, 1022, -173, -80; CX, CY = 971, -116; CW, CH = int((X1 - X0) * PPM), int((Y1 - Y0) * PPM); OX, OY = 836 + (X0 - CX) * PPM, 470.5 - (Y1 - CY) * PPM
SRC = O.SRC; K0 = PPM / O.PX if hasattr(O, "PX") else PPM / 41.8
P = lambda x, y: ((x - X0) * PPM, (Y1 - y) * PPM)
def blank(w=CW, h=CH): return np.zeros((h, w, 4), np.float32)
def cut(polys, band=6, key=None, least=60):
    c = Cut.__new__(Cut); c.src = SRC; m = c.grab(polys, band, least=least) if key is None else soft(np.max([poly(o) for o in polys], 0) * key); ys, xs = np.where(m > .3)
    y0, y1, x0, x1 = max(ys.min() - 2, 0), ys.max() + 3, max(xs.min() - 2, 0), xs.max() + 3; return np.dstack([bleed(SRC, m), m])[y0:y1, x0:x1].astype(np.float32)
def flat(polys): m = np.max([poly(o) for o in polys], 0); ys, xs = np.where(m > .3); return np.dstack([bleed(SRC, m), m])[ys.min():ys.max() + 1, xs.min():xs.max() + 1].astype(np.float32)
def sheet(k): a = np.asarray(Image.open(os.path.join(ROOT, "game/art/octopus", k + ".png")).convert("RGBA")).astype(np.float32) / 255; return a
r_, g_, b_ = SRC[..., 0], SRC[..., 1], SRC[..., 2]
violet = nd.binary_dilation((b_ > .42) & (b_ > g_ + .10) & (r_ > g_ + .05), iterations=1).astype(np.float32); orange = nd.binary_dilation((r_ > .55) & (r_ > g_ + .16) & (r_ > b_ + .12), iterations=1).astype(np.float32); green = nd.binary_dilation((g_ > .24) & (g_ > b_ + .06) & (g_ >= r_ * .9), iterations=1).astype(np.float32)
KIT = {"column": sheet("column"), "stub": sheet("stub_a"), "post": sheet("stub_b"), "rub_a": sheet("rubble_a"), "rub_b": sheet("rubble_b"), "pier": sheet("pier"), "arch": sheet("aqueduct_l"), "aque": sheet("aqueduct_c"), "ring": sheet("ring"),
       "temple": flat([[(1290, 180), (1296, 122), (1340, 96), (1376, 66), (1420, 92), (1466, 120), (1474, 196), (1420, 200), (1300, 200)]]), "house": flat([[(1070, 600), (1120, 584), (1190, 590), (1196, 612), (1186, 690), (1076, 690)]]), "steps": flat([[(886, 745), (910, 706), (950, 690), (966, 668), (1030, 666), (1070, 670), (1072, 745)]]), "arcade": flat([[(752, 715), (762, 676), (800, 650), (850, 632), (910, 640), (964, 664), (950, 690), (910, 706), (890, 730)]]),
       "pair": flat([[(1218, 110), (1222, 46), (1262, 22), (1296, 26), (1290, 100)]]), "post2": flat([[(994, 278), (998, 200), (1034, 184), (1034, 268)]]),
       "cor_a": cut([[(56, 200), (190, 222), (192, 268), (56, 250)]], key=violet), "cor_b": cut([[(1390, 690), (1450, 690), (1452, 730), (1386, 732)]], key=violet), "cor_c": cut([[(1590, 256), (1660, 262), (1660, 300), (1590, 300)]], key=violet), "ora_a": cut([[(1456, 148), (1532, 148), (1532, 192), (1456, 192)]], key=orange), "ora_b": cut([[(346, 88), (412, 88), (412, 132), (346, 132)]], key=orange),
       "vine": cut([[(532, 128), (602, 112), (604, 180), (580, 246), (548, 236)]], key=green)}
speck = np.kron(np.random.default_rng(3).random((300, 300)), np.ones((4, 4)))          # what has no foot crumbles away grain by grain
def size(t, k): return cv2.resize(t, None, fx=k, fy=k, interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_CUBIC)
def lay(dst, t, at, k=1.0, foot=(.5, 1.0), flip=False, tint=(1, 1, 1), col=(.02, .16, .22), haze=0.0, shadow=0.0, ang=0.0, melt=0.0):
    """foot: which part of the piece stands at `at` (metres). k 1 is the painter's own size."""
    t = size(t, k * K0); t = t[:, ::-1] if flip else t; h, w = t.shape[:2]
    if ang: m = cv2.getRotationMatrix2D((w / 2, h / 2), ang, 1); g = int(max(w, h) * .3); m[:, 2] += g; t = cv2.warpAffine(t, m, (w + 2 * g, h + 2 * g)); h, w = t.shape[:2]
    px, py = P(*at); X, Y = int(px - w * foot[0]), int(py - h * foot[1]); a0, a1, c0, c1 = max(-X, 0), min(w, dst.shape[1] - X), max(-Y, 0), min(h, dst.shape[0] - Y)
    if a1 <= a0 or c1 <= c0: return
    t = np.clip(t[c0:c1, a0:a1], 0, 1); a = np.where(t[..., 3:] > .5, 1.0, t[..., 3:] * .6); a = a * (np.clip((1 - np.arange(c0, c1) / h) / melt, 0, 1)[:, None] > .02 + .96 * speck[:c1 - c0, :a1 - a0])[..., None] if melt else a; d = dst[Y + c0:Y + c1, X + a0:X + a1]; c = t[..., :3] * np.array(tint, np.float32); c = c * (1 - haze) + np.array(col, np.float32) * haze
    if shadow: s = cv2.GaussianBlur(np.pad(a[..., 0], 24), (0, 0), 9)[24:-24, 24:-24, None] * shadow; d[..., :3] *= 1 - s
    d[..., :3] = d[..., :3] * (1 - a) + c * a; d[..., 3] = np.maximum(d[..., 3], a[..., 0])
def lean(a, n):
    if not n: return Image.fromarray(a)
    q = Image.fromarray(a[..., :3]).quantize(n, dither=Image.Dither.NONE).convert("RGB"); return Image.fromarray(np.dstack([np.asarray(q), a[..., 3] // 8 * 8 + 7 * (a[..., 3] > 0)]).astype(np.uint8))
def save(name, img, z, pivot=None, k=1, opts=200, **fx):
    """pivot in metres; k: stored that many times smaller."""
    a = img[..., 3]; al = np.where(a > .04, .5 + .5 * np.clip(a, 0, 1), 0); ys, xs = np.where(al > 0); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1; t = np.dstack([bleed(img[..., :3], a), al])[y0:y1, x0:x1].astype(np.float32)
    if k > 1: t = cv2.resize(t, None, fx=1 / k, fy=1 / k, interpolation=cv2.INTER_AREA)
    im = lean((np.clip(t, 0, 1) * 255 + .5).astype(np.uint8), opts); im.save(OUT + name + ".png", optimize=True); px, py = P(*(pivot or (CX, CY)))
    RIG[name] = dict(at=[float(OX + x0), float(OY + y0), int(x1 - x0), int(y1 - y0)], pivot=[float(OX + px), float(OY + py)], z=z, **fx); PIC.append((name, im, k)); f = OUT + name + ".png.import"
    if not os.path.exists(f): open(f, "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://art/quarter/%s.png"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n' % name)
yy, xx = np.mgrid[:CH, :CW].astype(np.float32); wx = X0 + xx / PPM; wy = Y1 - yy / PPM

# --- where the rock is, in this page
w_ = json.load(open(os.path.join(ROOT, "game/world/world.json"))); b0, h_ = w_["bounds"], w_["h"]; sol = np.asarray(Image.open(os.path.join(ROOT, "game/world/solid.png"))).astype(np.float32)
i0, i1, j0, j1 = int((X0 - b0[0]) / h_), int((X1 - b0[0]) / h_), int((b0[3] - Y1) / h_), int((b0[3] - Y0) / h_); d = cv2.resize(cv2.GaussianBlur((sol[j0:j1 + 1, i0:i1 + 1] - 128) / 40, (0, 0), .8), (CW, CH), interpolation=cv2.INTER_CUBIC)
grit = cv2.resize(R.random((CH // 9 + 1, CW // 16 + 1)).astype(np.float32), (CW, CH), interpolation=cv2.INTER_NEAREST) - .5; solid = (d + grit * .30) < 0; into = nd.distance_transform_edt(solid) / PPM; away = nd.distance_transform_edt(~solid) / PPM

# --- the city beyond, going up into the light
far = blank(); far[..., 3] = 1; u = np.clip((wy - Y0) / (Y1 - Y0), 0, 1)[..., None]; far[..., :3] = np.array([.012, .055, .105]) * (1 - u) + np.array([.02, .20, .25]) * u
beam = np.zeros((CH, CW), np.float32)
for x, w, s in ((938, 3.2, .6), (948, 2.0, .4), (966, 4.0, .55), (987, 2.6, .7), (996, 4.4, .55), (1006, 2.0, .4)): beam += np.exp(-(((wx - x) + (wy + 90) * -.42) / w) ** 2) * s * np.clip((wy + 138) / 50, 0, 1)
for y, k, hz in ((-128, 1.5, .80), (-131, 1.15, .66), (-101, 1.4, .72), (-104, 1.0, .56), (-134, 1.0, .50), (-152, 1.3, .74), (-158, 1.1, .62), (-166, 1.0, .5)):
    x = X0 + R.uniform(-4, 4)
    while x < X1 + 4:
        t = ["arch", "aque", "arch", "stub", "post2", "arch", "house"][R.integers(7)]; lay(far, KIT[t], (x, y + R.uniform(-1.5, 1.5)), k * R.uniform(.8, 1.15) * (1.4 if t in ("stub", "house", "post2") else 1), flip=bool(R.integers(2)), tint=(.8, 1.0, 1.05), col=(.02, .13 + .05 * (y > -110), .19 + .04 * (y > -110)), haze=hz, shadow=.25, melt=.45); x += R.uniform(4, 8.5) * k
far[..., :3] += beam[..., None] * np.array([.05, .27, .25]) * .62; out = np.clip((np.minimum(X1 - wx, wx - X0 + 6) - 1) / 13.0, 0, 1); far[..., 3] = np.where(out > .55 * cv2.resize(cv2.GaussianBlur(R.random((60, 90)).astype(np.float32), (0, 0), 1.2), (CW, CH)) + .30 * np.tile(speck, (3, 3))[:CH, :CW], out, 0); save("far", far, -11.0, k=2, opts=160)

# --- the fronts of the houses along each street
mid = blank(); C = (.02, .13, .19)
def row(y, x0, x1, items, k=1.0, haze=.30):
    x = x0
    for t, w in items:
        if x + w * .5 > x1: break
        lay(mid, KIT[t], (x + w / 2, y), k * w * PPM / (KIT[t].shape[1] * K0), flip=bool(R.integers(2)), col=C, haze=haze, shadow=.35, melt=.10 if t in ('arcade', 'temple', 'house') else .38); x += w * .92
row(-104.4, 931, 978, [("arch", 6), ("arch", 6), ("temple", 8), ("arch", 6), ("house", 6), ("arch", 6.4), ("arch", 6), ("temple", 8)]); row(-132.6, 929, 970, [("arch", 7.4), ("house", 7), ("arch", 7.4), ("arch", 7.4), ("temple", 9), ("arch", 7)], haze=.36)
row(-133.4, 973, 1013, [("arcade", 13), ("arcade", 14), ("arcade", 14)], haze=.38); row(-113.6, 979, 1014, [("arch", 8), ("arch", 8), ("temple", 10), ("arch", 9)], haze=.26); row(-165.4, 965, 1013, [("arcade", 14), ("arch", 8), ("arcade", 13), ("temple", 10), ("arch", 7)], haze=.40); row(-167.2, 931, 957, [("temple", 10), ("arch", 8), ("house", 8)], haze=.38); row(-141.4, 947, 967, [("house", 7), ("temple", 8), ("house", 7)], haze=.45)
for x, y, k in ((952, -104.6, .95), (971, -104.6, .8), (963, -133, 1.0), (984, -134, 1.05), (1004, -134, .95), (1001, -113.8, .95), (972, -165.2, 1.05), (996, -165.2, .95), (950, -167, .9), (1007, -98, .6)): lay(mid, KIT["column"], (x, y), k * .72, tint=(.86, .92, .92), col=C, haze=.12, shadow=.5, flip=bool(int(x) % 2))
for x, y, t, k in ((934, -104.2, "steps", 1.2), (965, -104.4, "pier", 1.0), (938, -132.4, "steps", 1.5), (955, -132.2, "rub_a", 1.1), (977, -133.2, "pier", 1.1), (1005, -133.2, "steps", 1.3), (983, -113.4, "steps", 1.2), (1006, -113.2, "rub_a", 1.2), (957, -141, "rub_b", 1.0), (978, -165, "pier", 1.2), (1001, -165, "steps", 1.4), (934, -167, "rub_a", 1.1), (953, -167, "pier", 1.0)): lay(mid, KIT[t], (x, y), k, tint=(.92, .96, .96), col=C, haze=.10, shadow=.45)
lay(mid, KIT["ring"], (997, -93.2), 1.0, (.5, 0), tint=(.9, .95, .95), haze=.12, shadow=.5); lay(mid, KIT["ring"], (945, -114.6), .95, (.5, 0), flip=True, tint=(.8, .88, .9), haze=.2, shadow=.5)
mid[..., :3] *= (.62 + .38 * np.clip(away / 1.6, 0, 1))[..., None]; mid[..., :3] += beam[..., None] * np.array([.03, .15, .14]) * .5 * (mid[..., 3:] > .5); save("mid", mid, -5.0)

# --- masonry: courses of the painting's own stone, bright and grown over at the edge, black inside
quarry = [SRC[y:y + 60, x:x + 96] for y, x in ((742, 1392), (770, 1360), (846, 1050), (860, 1110), (596, 1090), (700, 960), (826, 520), (404, 1500), (690, 920), (810, 1330))]
lum = np.mean([q.mean() for q in quarry]); wall = blank(); wall[..., 3] = solid
def courses(W_, H_, seed):
    r = np.random.default_rng(seed); o = np.zeros((H_, W_, 3), np.float32); y = 0
    while y < H_:
        h = int(r.integers(13, 21)); x = -int(r.integers(0, 20))
        while x < W_:
            w = int(r.integers(22, 46)); q = quarry[r.integers(len(quarry))]; a, b = r.integers(0, 60 - h), r.integers(0, 96 - w); t = q[a:a + h, b:b + w].copy(); t *= (lum / max(t.mean(), .05)) ** .7 * r.uniform(.8, 1.25); t[0:2] *= 1.55; t[:, 0:2] *= 1.25; t[-2:] *= .42; t[:, -2:] *= .5; X, Y = max(x, 0), y; o[Y:Y + h, X:x + w] = t[:max(H_ - y, 0), X - x:X - x + max(W_ - X, 0)]; x += w
        y += h
    return np.clip(o, 0, 1)
stone = courses(CW, CH, 3); fall = np.exp(-into / 1.05)[..., None]; up = np.roll(solid, 5, 0); light = (.55 + .85 * u) * (.72 + .5 * np.exp(-into / .35))[..., None]; wall[..., :3] = stone * light * fall * 1.45 + np.array([.006, .018, .040]) * (1 - fall)
lip = np.zeros((CH, CW), bool); sm = d < 0; top = sm & ~np.roll(sm, 1, 0); bot = sm & ~np.roll(sm, -1, 0); wall[..., :3] = np.where((solid & ~np.roll(solid, 3, 0))[..., None], wall[..., :3] * 1.5 + np.array([.03, .06, .02]), wall[..., :3])
def grow(mask, step, fn):
    ys, xs = np.where(mask); o = np.argsort(xs + ys * .0001); last = {}
    for i in o:
        x, y = xs[i], ys[i]; k = y // 40
        if x - last.get(k, -999) < step * PPM * R.uniform(.6, 1.4) and k in last: continue
        last[k] = x; fn(X0 + x / PPM, Y1 - y / PPM)
trim = blank()
def floor_(x, y):
    t = ["rub_a", "rub_b", "rub_a", "rub_b", "pier"][R.integers(5)]; p = KIT[t][:max(int(KIT[t].shape[0] * .42), 20)]; lay(wall, p, (x, y - .35), R.uniform(.42, .62), (.5, .62), bool(R.integers(2)), tint=(1.1, 1.1, 1.0), shadow=.3)
    if R.random() < .42: c = ["cor_a", "cor_b", "cor_c", "ora_a", "ora_b"][R.integers(5)]; lay(trim, KIT[c], (x + R.uniform(-.8, .8), y - .15), R.uniform(.8, 1.35), flip=bool(R.integers(2)), tint=(1.1, 1.05, 1.1))
def roof_(x, y):
    p = KIT["rub_b"][:int(KIT["rub_b"].shape[0] * .4)][::-1]; lay(wall, p, (x, y + .3), R.uniform(.45, .6), (.5, .36), bool(R.integers(2)), tint=(.7, .8, .8), shadow=.3)
    if R.random() < .8: lay(trim, KIT["vine"], (x, y + .2), R.uniform(.55, 1.15), (.5, 0), bool(R.integers(2)), tint=(.95, 1.0, .9))
grow(top, 1.7, floor_); grow(bot, 2.2, roof_); fall2 = np.where(into > 0, np.exp(-np.maximum(into - .5, 0) / .9), 1)[..., None]; wall[..., :3] = wall[..., :3] * fall2 + np.array([.006, .018, .040]) * (1 - fall2)
edge = np.clip(np.minimum.reduce([wx - X0, X1 - wx, wy - Y0, Y1 - wy]) / 5.0, 0, 1); wall[..., 3] *= edge > grit * .9 + .45
save("wall", wall, 2.3, crisp=.46); save("trim", trim, 2.45, crisp=.3)

# --- what opens, breaks and falls
def slab(name, box_, z=1.6, cracks=0, marks=0, seed=5):
    """box in metres: x0, y0, x1, y1"""
    x0, y0, x1, y1 = box_; b = blank(); w, h = int((x1 - x0) * PPM), int((y1 - y0) * PPM); px, py = [int(v) for v in P(x0, y1)]; r = np.random.default_rng(seed); t = courses(w, h, seed); t = np.clip((t.mean(-1, keepdims=True) * np.array([1.0, .96, .74]) * .75 + t * .25) * 1.7, 0, 1); Y, X = np.mgrid[:h, :w]; e = np.minimum.reduce([X, w - 1 - X, Y, h - 1 - Y]); t *= (.72 + .5 * np.clip(e / 16, 0, 1))[..., None]; a = np.ones((h, w), np.float32)
    if cracks:
        im = Image.new("L", (w, h)); from PIL import ImageDraw; g = ImageDraw.Draw(im)
        for _ in range(cracks):
            q = [(w / 2 + r.uniform(-w, w) * .15, h / 2 + r.uniform(-h, h) * .2)]; v = r.uniform(0, 6.28)
            for _ in range(14): v += r.uniform(-.6, .6); q.append((q[-1][0] + np.cos(v) * r.uniform(6, 18), q[-1][1] + np.sin(v) * r.uniform(6, 18)))
            g.line(q, fill=255, width=int(r.integers(3, 6)))
        m = np.asarray(im)[..., None] / 255.0; t = t * (1 - m) + np.array([.01, .03, .06]) * m; hi = np.roll(m, (2, 2), (0, 1)) * (1 - m); t = t + hi * np.array([.22, .20, .12])
    b[py:py + h, px:px + w] = np.dstack([t, a]).astype(np.float32)
    med = SRC[78:144, 430:496]; mm = np.clip(33 - np.hypot(*(np.mgrid[:66, :66] - 32.5)), 0, 1)[..., None].astype(np.float32); med = np.dstack([med, mm])
    for i in range(marks): lay(b, med, ((x0 + x1) / 2, y0 + (i + .5) * (y1 - y0) / marks), 2.1, (.5, .5), tint=(1.25, 1.2, 1.0), shadow=.5)
    save(name, b, z, ((x0 + x1) / 2, (y0 + y1) / 2), opts=0, crisp=.2)
slab("cover", (1005.6, -163.8, 1008.0, -153.4), marks=2, seed=12); slab("gate", (1010.4, -117.6, 1014.2, -103.2), marks=3); slab("breach", (969.6, -129.8, 972.6, -118.2), cracks=11, seed=8); slab("trap", (957.2, -134.6, 964.8, -132.2), marks=0, seed=9)
def rag(name, box_, items, z):
    b = blank()
    for t, x, y, k in items: lay(b, KIT[t], (x, y), k, shadow=.4)
    save(name, b, z, ((box_[0] + box_[2]) / 2, box_[1]), opts=0)
for f in os.listdir(OUT):
    if f.split(".")[0] not in RIG and f.split(".")[-1] in ("png", "import"): os.remove(OUT + f)
json.dump(RIG, open(OUT + "rig.json", "w")); print("quarter", len(PIC), "pieces", sum(os.path.getsize(OUT + f) for f in os.listdir(OUT)) // 1024, "KB", [(n, i.size) for n, i, _ in PIC])
if ARG:
    o = Image.new("RGBA", (CW, CH))
    for n, im, k in PIC:
        a = np.asarray(im.resize((im.width * k, im.height * k), 0) if k > 1 else im).astype(np.float32); a[..., 3] = np.clip((a[..., 3] - 127) * 2, 0, 255); b = Image.new("RGBA", (CW, CH)); b.paste(Image.fromarray(a.astype(np.uint8)), (int(RIG[n]["at"][0] - OX), int(RIG[n]["at"][1] - OY))); o.alpha_composite(b)
    o.convert("RGB").save(ARG[0])
