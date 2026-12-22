"""The magma chamber under Mount Cinder, built from the pieces of the painted volcano (volcano.py).  python3 art/paint/chamber.py [preview.png]
24 painting pixels to the metre; the page is the room, and everything runs on past its edges into the rock."""
import sys, json; ARG = sys.argv[1:]; sys.argv = sys.argv[:1]
import subprocess; import volcano as V; subprocess.run(["git", "checkout", "-q", "--", "game/art/volcano"], cwd=V.ROOT)          # volcano.py writes its own sheets as it loads; leave them as they were committed
from place import *
OUT = os.path.join(ROOT, "game/art/chamber/"); os.makedirs(OUT, exist_ok=True); RIG = {"_": {"ppm": 24.0}}; R = np.random.default_rng(5); PIC = []
OX, OY, CW, CH = -170, -130, 2012, 1200
def blank(w=CW, h=CH): return np.zeros((h, w, 4), np.float32)
def grade(c, tint, col, haze): return c * np.array(tint, np.float32) * (1 - haze) + np.array(col, np.float32) * haze
def lay(dst, rgb, a, frm, at, flip=False, up=False, kx=1.0, ky=None, tint=(1, 1, 1), col=(0, 0, 0), haze=0.0, shadow=.6, o=(OX, OY)):
    """Lays the cut piece with its pixel frm at `at`; up turns it into a ceiling."""
    ky = ky or kx; ys, xs = np.where(a > .02); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1; t = np.dstack([rgb, a])[y0:y1, x0:x1].astype(np.float32); ax, ay = frm[0] - x0, frm[1] - y0
    if flip: t = t[:, ::-1].copy(); ax = x1 - x0 - ax
    if up: t = t[::-1].copy(); ay = y1 - y0 - ay
    if kx != 1 or ky != 1: t = cv2.resize(t, None, fx=kx, fy=ky, interpolation=cv2.INTER_CUBIC if ky >= 1 else cv2.INTER_AREA); ax *= kx; ay *= ky
    X, Y = int(round(at[0] - o[0] - ax)), int(round(at[1] - o[1] - ay)); h, w = t.shape[:2]; a0, a1, b0, b1 = max(-X, 0), min(w, dst.shape[1] - X), max(-Y, 0), min(h, dst.shape[0] - Y)
    if a1 <= a0 or b1 <= b0: return
    t = np.clip(t[b0:b1, a0:a1], 0, 1); u0, u1, v0, v1 = max(Y + b0 - 70, 0), min(Y + b1 + 70, dst.shape[0]), max(X + a0 - 50, 0), min(X + a1 + 50, dst.shape[1])
    if shadow: m = np.zeros((u1 - u0, v1 - v0), np.float32); m[Y + b0 - u0:Y + b1 - u0, X + a0 - v0:X + a1 - v0] = t[..., 3]; dst[u0:u1, v0:v1, :3] *= (1 - np.clip(cv2.GaussianBlur(np.roll(m, 14 if up else -14, 0), (0, 0), 18) * 1.5, 0, 1) * shadow)[..., None]
    d = dst[Y + b0:Y + b1, X + a0:X + a1]; q = t[..., 3:]; d[..., :3] = d[..., :3] * (1 - q) + grade(t[..., :3], tint, col, haze) * q; d[..., 3] = np.maximum(d[..., 3], q[..., 0])
def lean(a, n):
    """Few colours, small files: this game is also downloaded."""
    if not n: return Image.fromarray(a)
    q = Image.fromarray(a[..., :3]).quantize(n, dither=Image.Dither.NONE).convert("RGB"); return Image.fromarray(np.dstack([np.asarray(q), (a[..., 3] // 6 * 6 + 3 * (a[..., 3] > 0) + 0)]).clip(0, 255).astype(np.uint8))
def save(name, img, z, pivot, o=(OX, OY), opts=160, **fx):
    a = img[..., 3]; al = np.where(a > .04, .5 + .5 * np.clip(a, 0, 1), 0); ys, xs = np.where(al > 0); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1; im = lean((np.clip(np.dstack([bleed(img[..., :3], a), al])[y0:y1, x0:x1], 0, 1) * 255 + .5).astype(np.uint8), opts); im.save(OUT + name + ".png")
    RIG[name] = dict(at=[int(o[0] + x0), int(o[1] + y0), int(x1 - x0), int(y1 - y0)], pivot=[float(v) for v in pivot], z=z, **fx); PIC.append((name, im))
L_ = {"A": (V.A, (1066, 690)), "B": (V.B_, (960, 740)), "C": (V.C_, (1240, 650))}; rock = V.rock
def lobe(dst, k, at, **kw): a, f = L_[k]; lay(dst, rock, a, f, at, **kw)
yy, xx = np.mgrid[:CH, :CW].astype(np.float32); py = yy + OY; px = xx + OX
def heat(y): u = float(np.clip((y - 80) / 720, 0, 1)); return tuple(np.array([.085, .035, .06]) * (1 - u ** 1.6) + np.array([.52, .17, .05]) * u ** 1.6)
# --- the far wall, dim, warmed from below
far = blank(); far[..., 3] = 1
for r, y in enumerate(range(-60, 900, 78)):
    for i, x in enumerate(range(-160, 1860, 300)): lobe(far, "ABC"[(i + r) % 3], (x + (r % 2) * 150 + R.uniform(-40, 40), y + R.uniform(-22, 22)), flip=bool((i * 7 + r) % 2), kx=R.uniform(.95, 1.2), tint=(.55, .5, .5), col=heat(y), haze=.34, shadow=.7)
u = np.clip((py - 60) / 760, 0, 1)[..., None]; far[..., :3] = far[..., :3] * (.42 + .75 * u) + np.array([.42, .13, .03]) * np.clip((py - 470) / 380, 0, 1)[..., None] ** 2 * .5
hall = np.exp(-((px - 836) / 520) ** 2 - ((py - 470) / 260) ** 2)[..., None]; far[..., :3] = far[..., :3] * (1 + .25 * hall) + np.array([.16, .05, .03]) * .35 * hall; save("far", far, -11.0, (836, 470), ember=1)
# --- roof and side walls, nearer
mid = blank()
def roof(x): u = (x - 836) / 836; return 20 + 200 * abs(u) ** 2.4 + 34 * np.sin(x * .011 + 1)
for r in (3, 2, 1, 0):
    for i, x in enumerate(range(-140, 1860, 230)): x2 = x + r * 90 % 230 + R.uniform(-26, 26); lobe(mid, "BCA"[(i + r) % 3], (x2, roof(x2) - 62 * (3 - r) + 40), flip=bool((i + r) % 2), up=True, kx=R.uniform(.85, 1.1), tint=(.62, .56, .6), col=(.07, .03, .05), haze=.25)
for side in (-1, 1):
    for r, y in enumerate(range(240, 1080, 84)):
        w = 60 + 70 * np.sin(y * .012 + side) + max(y - 500, 0) * .12
        for j in (0, 1): lobe(mid, "ABC"[(r + j) % 3], (836 + side * (836 - w + j * 210), y + j * 20), flip=side > 0, kx=R.uniform(.9, 1.1), tint=(.68, .58, .6), col=heat(y), haze=.16)
save("mid", mid, -7.0, (836, 100), ember=1)
# --- the ledges of the painted arch, with everything that grows on them, lit from below
led = V.left * (V.DARK < .5) * (YY > 470); warm = V.src.copy(); near = blank()
g = np.clip(1.0 - V.src.mean(-1) * 1.4, 0, 1)
warm = np.clip(warm * np.array([1.25, .92, .86]) + np.array([.16, .045, .0]) * (np.clip((YY - 520) / 330, 0, 1) * g)[..., None], 0, 1)
for side in (-1, 1):
    for r, y in enumerate(range(640, 1080, 80)): lobe(near, "BAC"[r % 3], (836 + side * (836 - 40 - r * 62), y), flip=side > 0, kx=1.0, tint=(.85, .72, .7), col=heat(y), haze=.10)
lay(near, warm, led, (0, 600), (-60, 560), shadow=.5); lay(near, warm, led, (0, 600), (1732, 500), flip=True, shadow=.5)
for x, y, k, f in ((-30, 452, "B", 0), (20, 705, "A", 0), (120, 782, "C", 1), (270, 856, "B", 0), (440, 915, "A", 1), (1706, 392, "A", 1), (1655, 640, "C", 0), (1545, 716, "B", 1), (1405, 790, "A", 0), (1255, 850, "C", 1)): lobe(near, k, (x, y), flip=bool(f), kx=.8, tint=(.9, .76, .74), col=heat(y), haze=.05)          # lava has run over every edge where the ledges were cut
save("near", near, -3.2, (836, 900), opts=0)
# --- the pillar the heart stands on
pil = blank()
for r, y in enumerate((1040, 985, 925, 872)): pass
for r, (y, k) in enumerate(((800, .50), (850, .66), (905, .8), (965, .95), (1030, 1.1))): lobe(pil, "CAB"[r % 3], (836 + (r % 2) * 14, y), flip=bool(r % 2), kx=k, tint=(.9, .8, .8), shadow=.6)
save("pillar", pil, -4.2, (836, 900), ember=1)
def gem(c, hot): l = np.clip(c.mean(-1, keepdims=True) * 1.5, 0, 1); return np.clip(l * np.array([1.5, .62, .14]) + l ** 3 * np.array([.4, .8, .5]) + np.array([.18, .03, .0]) * (1 - l), 0, 1) * hot
crys = V.c.grab([V.CR["crys_a"]], 3, least=40); h = blank(); lay(h, gem(V.S0, 1.0), crys, (174, 604), (836, 792), kx=1.7, shadow=0); save("heart", h, -4.0, (836, 792), glow=[.25, .25, 1.6])
# --- three plugs of cold rock, each stopping a vent
for n, (k, at, s) in {"plug_a": ("bomb0", (250, 640), 2.0), "plug_b": ("bomb7", (1440, 560), 2.3), "plug_c": ("bomb1", (1090, 742), 1.9)}.items():
    x, y, _, _ = V.ROCK[k]; p = blank()
    if n == "plug_c":          # a horn of rock out in the lake carries the lowest
        for r, (yy_, kk) in enumerate(((770, .42), (822, .52), (880, .66), (950, .8), (1020, .9))): lobe(p, "BCA"[r % 3], (1096, yy_), flip=bool(r % 2), kx=kk, tint=(.9, .8, .8))
        save("horn", p, -3.6, (1096, 900), ember=1); p = blank()
    lay(p, V.S0, blur(V.rk[k] * 1.0, .6), (x, y), at, kx=s, shadow=0); save(n, p, -2.8, at, glow=[.12, .12, 3.0])
# --- the lake: bright melt under cold plates, flattening away toward the back
def melt(u): return np.dstack([np.interp(u, [.0, .3, .5, .7, .9, 1.1], c) for c in ([.42, .74, .93, 1.0, 1.0, 1.0], [.04, .13, .33, .56, .82, .95], [.02, .02, .03, .08, .30, .6])]).astype(np.float32)          # the painting's own run from red to white heat
def lake(h, seed, k0, bright):
    r = np.random.default_rng(seed); n = blur(r.random((h // 3 + 2, CW // 14 + 2)), 1.4); n = cv2.resize(((n - n.min()) / (n.max() - n.min())).astype(np.float32), (CW, h), interpolation=cv2.INTER_NEAREST); d = blank(CW, h); v = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    d[..., :3] = melt(n * .85 + .22 * (1 - v)) * bright; d[..., 3] = 1; y = 16.0; row = 0
    while y < h + 40:
        k = k0 * (.35 + 1.0 * y / h)
        for i, x in enumerate(np.arange(-100, CW + 200, 300 * k + 60)): lay(d, rock, L_["ABC"[(i + row) % 3]][0], L_["ABC"[(i + row) % 3]][1], (x + (row % 2) * 150 * k + r.uniform(-50, 50) * k, y + r.uniform(-5, 5)), flip=bool(r.integers(2)), kx=k * r.uniform(.7, 1.05), ky=k * .30, tint=(1.05, .85, .8), shadow=0, o=(0, 0)) if r.random() < .74 else None
        y += 26 * k + 9; row += 1
    d[:7, :, :3] = np.array([1.0, .86, .42]); d[:, :, 3] = 1; e = 4 + 3 * np.sin(np.arange(CW) * .05) + r.random(CW) * 3; d[..., 3] = (np.arange(h)[:, None] > np.repeat(e[::4], 4)[:CW][None]) * 1.0; return np.clip(d, 0, 1)
save("lake", lake(430, 2, .55, 1.0), -4.6, (836, 800), o=(OX, 800), flow=[5, .02, .5, 0], glow=[.06, .10, 1.3]); save("shore", lake(330, 8, 1.0, .9), 3.0, (836, 856), o=(OX, 856), flow=[6, .015, .6, 0], glow=[.04, .10, 1.1])
# --- fire that stands on the lake when it swells, and sparks
f = blank(); lay(f, np.clip(V.src * 1.08, 0, 1), V.crumble(np.clip(V.fire * 1.5, 0, 1) * (YY < 505), 3), (1240, 500), (836, 800), shadow=0); save("jet_a", f, -4.4, (836, 806), flow=[12, .022, 1.7, 5], glow=[.15, .2, 5.0]); f = f[:, ::-1]; Image.open(OUT + "jet_a.png").transpose(Image.FLIP_LEFT_RIGHT).save(OUT + "jet_b.png"); RIG["jet_b"] = dict(RIG["jet_a"])
sp = np.zeros((941, 836, 4), np.float32); r = np.random.default_rng(3)
for _ in range(70): x, y, q = r.integers(4, 828), r.integers(4, 466), r.integers(1, 3); sp[y:y + q, x:x + q] = sp[y + 470:y + 470 + q, x:x + q] = [1.0, r.uniform(.45, .85), r.uniform(.1, .3), 1]
save("sparks", sp, -2.4, (418, 470), o=(0, 0), glow=[.5, .2, 2.0])
order = ["far", "mid", "pillar", "heart", "lake", "jet_a", "jet_b", "horn", "near", "plug_a", "plug_b", "plug_c", "sparks", "shore"]
json.dump({"_": RIG["_"], **{k: RIG[k] for k in order}}, open(OUT + "rig.json", "w")); print("chamber", len(order), "pieces", sum(os.path.getsize(OUT + f) for f in os.listdir(OUT) if f.endswith("png")) // 1024, "KB")
if ARG:
    o = Image.new("RGBA", (W, H))
    for k in order[:-2] + ["shore"]:
        a = np.asarray(Image.open(OUT + k + ".png").convert("RGBA")).astype(np.float32); a[..., 3] = np.clip((a[..., 3] - 127) * 2, 0, 255); b = Image.new("RGBA", (W, H)); b.paste(Image.fromarray(a.astype(np.uint8)), tuple(RIG[k]["at"][:2])); o.alpha_composite(b)
    o.convert("RGB").save(ARG[0])
