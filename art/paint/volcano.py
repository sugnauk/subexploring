"""The young volcano of 2,340 m (art/paintings/volcano.jpg).  python3 art/paint/volcano.py [preview.png]"""
from place import *
c = Place("volcano", "volcano.jpg", 17.0); S0 = c.src; R, G, B = [S0[..., i] for i in range(3)]
c.wipe([[(14, 10), (254, 10), (254, 112), (14, 112)]])
LEFT = [(0, 230), (16, 200), (66, 150), (84, 150), (92, 200), (130, 200), (140, 160), (196, 150), (190, 118), (226, 118), (250, 96), (316, 138), (420, 122), (500, 140), (560, 186), (640, 230), (740, 226), (800, 250), (850, 300), (910, 340), (850, 400), (780, 420), (740, 420), (700, 400), (660, 370), (600, 330), (540, 300), (460, 300), (400, 310), (330, 340), (290, 350), (250, 370), (204, 404), (180, 440), (164, 500), (190, 540), (215, 552), (222, 590), (262, 552), (280, 600), (300, 640), (330, 645), (370, 626), (384, 676), (416, 670), (430, 740), (462, 720), (480, 770), (500, 800), (560, 802), (610, 800), (636, 830), (640, 850), (600, 870), (500, 880), (430, H), (0, H)]
CONE = [(440, 742), (480, 704), (540, 676), (600, 650), (680, 630), (750, 640), (836, 596), (900, 596), (935, 560), (980, 542), (1040, 550), (1080, 520), (1130, 466), (1170, 470), (1200, 482), (1250, 480), (1290, 455), (1340, 445), (1400, 440), (1440, 480), (1470, 520), (1530, 530), (1580, 560), (1612, 580), (W, 590), (W, H), (400, H), (520, 880), (640, 850), (610, 800), (500, 800), (470, 760)]
BOAT = [(180, 400), (240, 402), (300, 440), (360, 440), (410, 430), (440, 420), (442, 368), (460, 368), (462, 415), (500, 420), (540, 440), (836, 400), (950, 370), (1100, 400), (1080, 500), (940, 560), (880, 600), (836, 598), (740, 570), (560, 525), (530, 545), (400, 545), (360, 520), (250, 490), (180, 450)]
SMOKE = [(676, 0), (700, 50), (760, 90), (790, 140), (850, 170), (890, 210), (960, 205), (1000, 180), (1010, 226), (1040, 262), (1090, 275), (1100, 320), (1160, 330), (1190, 352), (1380, 346), (1400, 312), (1500, 316), (1556, 276), (1556, 232), (1640, 214), (W, 160), (W, 0)]
left = c.grab([LEFT], 8, keep=(YY > 800) & (XX < 400), least=400); cone = c.grab([CONE], 8, keep=YY > 700, least=400) * (left < .5); smoke = soft(blur(poly(SMOKE), 3))
ROCK = {"bomb%d" % i: q for i, q in enumerate([(867, 506, 34, 30), (984, 390, 34, 24), (1074, 349, 28, 20), (1137, 303, 18, 28), (1300, 395, 16, 18), (1352, 417, 18, 20), (1590, 320, 20, 16), (1529, 433, 24, 20), (1106, 437, 20, 17)])}
RAD = disc(1577, 90, 78) > .5; src = c.src; src = heal(src, RAD, (smoke > .9) & ~nd.binary_dilation(RAD, iterations=6), 260, 40, 300, 2)
glowing = np.clip((src[..., 0] - .42) * 2.4, 0, 1) * (src[..., 0] > src[..., 2] * 1.25); FIRE = soft(blur(poly([(1090, 500), (1120, 440), (1160, 380), (1200, 330), (1390, 320), (1430, 380), (1380, 470), (1290, 490), (1250, 580), (1170, 590), (1190, 500)]), 8))
stones = np.zeros((H, W), bool); rk = {}
for k, (x, y, a, b) in ROCK.items():
    e = np.hypot((XX - x) / (a + 5), (YY - y) / (b + 5)) < 1; m = np.zeros((H, W), np.uint8); gc = np.where(e, cv2.GC_PR_FGD, cv2.GC_BGD).astype(np.uint8); gc[(np.hypot((XX - x) / (a * .5), (YY - y) / (b * .5)) < 1)] = cv2.GC_FGD; y0, y1, x0, x1 = y - 70, y + 70, x - 70, x + 70
    g = gc[y0:y1, x0:x1].copy(); cv2.grabCut((S0[y0:y1, x0:x1, ::-1] * 255).astype(np.uint8), g, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK); m[y0:y1, x0:x1] = (g == 1) | (g == 3); rk[k] = nd.binary_fill_holes(nd.binary_opening(m > 0)); stones |= nd.binary_dilation(rk[k], iterations=3)
fire = np.clip(glowing * 1.3, 0, 1) * FIRE; allnear = nd.binary_dilation((left > .3) | (cone > .3), iterations=5)
hole = allnear | (smoke > .2) | stones | nd.binary_dilation(poly(BOAT) > .5, iterations=8) | (FIRE > .1) | ((XX > 800) & (YY > 200) & (YY < 620)); far = smooth(src, hole, avoid=glowing > .25)
halo = np.clip((src - far).max(-1) * 3.0 - .1, 0, 1) * ramp(800, 900, XX) * (YY < 640) * (YY > 190) * (smoke < .5) * (1 - nd.binary_dilation(poly(BOAT) > .5, iterations=14) * ramp(980, 900, XX)); hz = smooth(src, stones, 0); soft_ = blur(halo[..., None] * (src - far) if False else np.dstack([halo * (src[..., i] - far[..., i]) for i in range(3)]), 34); far_ = np.clip(far + soft_ * .9, 0, 1); fw = np.concatenate([far[:, :W // 2], far[:, :W // 2][:, ::-1]], 1); c.layer("far", np.ones((H, W)), -12.0, np.minimum(ramp(0, 330, XX) * ramp(W, W - 330, XX), ramp(0, 240, YY) * ramp(H, H - 240, YY)), rgb=fw)          # the ruined skyline, on both sides of the mountain
def crumble(a, grain=3, seed=3):
    """Thins out in grains, not in veils: over anything but plain water a half-solid edge shows as a pale band."""
    h, w = a.shape; r = np.random.default_rng(seed); n = blur(r.random((h // grain + 2, w // grain + 2)), 2.6); n = (n - n.min()) / (n.max() - n.min()); n = np.clip((n - .5) * 1.5 + .5, 0, 1) * .7 + r.random(n.shape) * .3; return (a > np.repeat(np.repeat(n, grain, 0), grain, 1)[:h, :w] * .92 + .05) * 1.0
c.layer("haze", crumble(blur(halo, .8) * 1.7 * np.clip(1.25 - np.hypot((XX - 1240) / 400, (YY - 470) / 270), 0, 1) ** 1.3), -6.4, rgb=hz, pivot=(1250, 470), flow=[5, .02, .5, 5], glow=[0, .06, 1.6])
sm = smooth(src, stones & (smoke > .5), 0); ys = src.copy()
c.light("fire", fire * (cone < .5) + 0, -4.6, rgb=np.clip(smooth(src, stones, 0) * 1.08, 0, 1), pivot=(1240, 580), flow=[14, .022, 1.7, 5], glow=[.15, .2, 5.0])
CR = {"crys_a": [(138, 604), (140, 556), (126, 540), (146, 530), (172, 502), (192, 540), (196, 570), (210, 552), (220, 566), (216, 606)], "crys_b": [(424, 796), (426, 756), (444, 746), (462, 720), (478, 742), (474, 790), (450, 800)], "crys_c": [(200, 704), (200, 662), (214, 648), (232, 660), (230, 704)]}
gem = np.max([poly(o) for o in CR.values()], 0) > .5; bare = heal(src, gem, (left > .9) & ~nd.binary_dilation(gem, iterations=4) & (lumo := src.mean(-1) < .45), 90, 24, 300, 1)
DARK = poly([(0, 612), (60, 630), (100, 690), (150, 760), (215, 780), (240, 840), (330, 855), (430, 880), (470, H), (0, H)])          # the black weeds of the near corner stay behind: real ledges stand there now
c.layer("left", left * (DARK < .5), -3.0, 1.0, rgb=bare)
# --- the mountain: the painted summit, and below it shoulder after shoulder of the same lava, each row in front of the last
def cut(o, extra=1.0): return blur(poly(o), .7) * extra
def paste(dst, rgb, a, x, y, at, flip=False, k=1.0, tint=1.0, haze=0.0, shadow=0.0):
    """Lays a piece with its pixel (x, y) at `at` on the sheet. The row behind it falls into its shadow."""
    ys_, xs_ = np.where(a > .02); y0, y1, x0, x1 = ys_.min(), ys_.max() + 1, xs_.min(), xs_.max() + 1; t = np.dstack([rgb, a])[y0:y1, x0:x1].astype(np.float32); ax, ay = x - x0, y - y0
    if flip: t = t[:, ::-1].copy(); ax = x1 - x0 - ax
    if k != 1.0: t = cv2.resize(t, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC); ax *= k; ay *= k
    X, Y = int(round(at[0] - ax)), int(round(at[1] - ay)); h, w = t.shape[:2]; a0, a1, b0, b1 = max(-X, 0), min(w, dst.shape[1] - X), max(-Y, 0), min(h, dst.shape[0] - Y);
    if a1 <= a0 or b1 <= b0: return
    t = np.clip(t[b0:b1, a0:a1], 0, 1); s = np.s_[Y + b0:Y + b1, X + a0:X + a1]
    if shadow:
        u0, u1, v0, v1 = max(Y + b0 - 80, 0), min(Y + b1 + 60, dst.shape[0]), max(X + a0 - 60, 0), min(X + a1 + 60, dst.shape[1]); m = np.zeros((u1 - u0, v1 - v0), np.float32); m[Y + b0 - u0:Y + b1 - u0, X + a0 - v0:X + a1 - v0] = t[..., 3]; g = np.clip(cv2.GaussianBlur(np.roll(m, -14, 0), (0, 0), 20) * 1.5, 0, 1) * shadow; dst[u0:u1, v0:v1, :3] *= (1 - g)[..., None]
    c3 = t[..., :3] * tint; c3 = c3 * (1 - haze) + np.array([.05, .11, .24], np.float32) * haze; q = t[..., 3:]; dst[s][..., :3] = dst[s][..., :3] * (1 - q) + c3 * q; dst[s][..., 3] = np.maximum(dst[s][..., 3], q[..., 0])
def sheet(name, img, ox, oy, z, pivot, **fx):
    a = img[..., 3]; al = np.where(a > .04, .5 + .5 * np.clip(a, 0, 1), 0); ys_, xs_ = np.where(al > 0); y0, y1, x0, x1 = ys_.min(), ys_.max() + 1, xs_.min(), xs_.max() + 1; rgb = bleed(img[..., :3], a)
    KEEP[name] = Image.fromarray((np.clip(np.dstack([rgb, al])[y0:y1, x0:x1], 0, 1) * 255 + .5).astype(np.uint8)); SHEETS[name] = dict(at=[int(ox + x0), int(oy + y0), int(x1 - x0), int(y1 - y0)], pivot=list(map(float, pivot)), z=z, **fx)
SHEETS = {}; KEEP = {}; bub = np.zeros((H, W), bool)
for x, y, r_ in [(957, 779, 10), (1034, 637, 11), (1003, 622, 8), (697, 720, 9), (1168, 800, 8), (955, 800, 14), (1469, 648, 12), (1492, 652, 8), (1547, 628, 9), (1462, 590, 14), (722, 646, 10)]: bub |= np.hypot(XX - x, YY - y) < r_
rock = tele(src, bub, 4) if bub.any() else src
SUMMIT = cut([(960, 640), (985, 590), (1050, 552), (1090, 515), (1130, 470), (1190, 478), (1240, 490), (1290, 455), (1340, 446), (1400, 440), (1440, 478), (1472, 520), (1535, 530), (1570, 566), (1580, 600), (1530, 640), (1440, 760), (1300, 800), (1100, 800), (960, 720)])
A = cut([(650, 800), (690, 756), (790, 700), (800, 660), (850, 640), (930, 634), (1000, 646), (1056, 676), (1066, 690), (1100, 636), (1150, 612), (1220, 600), (1296, 612), (1380, 622), (1430, 650), (1460, 700), (1420, 740), (1500, 780), (1480, 800), (1340, 806), (1262, 850), (1230, 800), (1180, 800), (1110, 850), (1070, 890), (960, 892), (860, 884), (760, 836)])
B_ = cut([(660, 800), (700, 754), (760, 750), (850, 780), (872, 740), (930, 720), (1010, 716), (1062, 740), (1100, 746), (1190, 748), (1212, 764), (1180, 800), (1110, 852), (1070, 890), (960, 892), (860, 884), (760, 836)])
C_ = cut([(1078, 700), (1096, 650), (1150, 624), (1240, 640), (1340, 616), (1400, 632), (1450, 690), (1420, 740), (1330, 748), (1300, 800), (1262, 806), (1200, 770), (1120, 752)])
OX, OY = 60, 380; M = np.zeros((1140, 2420, 4), np.float32); P_ = {"A": (A, 1066, 690), "B": (B_, 960, 740), "C": (C_, 1240, 650), "S": (SUMMIT, 1240, 490)}
R_ = np.random.default_rng(11)
def lay(k, x, y, flip=0, z=1.0, tint=1.0, haze=0.0): a, px_, py_ = P_[k]; paste(M, rock, a, px_, py_, (x - OX, y - OY), bool(flip), z, tint, haze, .62)
lay("S", 1240, 490)
def slope(x): return 520 + abs(x - 1240) * (.80 if x < 1240 else .86) - 26 * np.sin(x * .013)          # the line the mountain falls along
for i, u in enumerate(np.linspace(1060, 90, 13)):          # the flanks first, so that every shoulder has something under it
    for d in (-1, 1): x = 1240 + d * u; lay("ABC"[(i + (d > 0)) % 3], x, slope(x) + 80, (i + (d > 0)) % 2, 1.0, .9, .10)
row = 0
for y in range(640, 1560, 96):
    half = (y - 470) / .82; n = max(2, int(round(half * 2 / 330))); xs_ = [1240 - half * .86 + half * 1.72 * (i + .5 * 0) / (n - 1) for i in range(n)] if n > 1 else [1240]
    for i, x in sorted(enumerate(xs_), key=lambda q: -abs(q[1] - 1240)):
        edge = abs(x - 1240) / max(half, 1); k = "ABC"[(i + row) % 3]; lay(k, x + R_.uniform(-30, 30), y + R_.uniform(-16, 16) + 60 * edge, (i + row // 2) % 2, R_.uniform(.96, 1.12), 1.0 - .10 * edge, .10 * edge)
    row += 1
M[..., 3] *= np.clip((1436 - (np.arange(M.shape[0]) + OY)) / 6, 0, 1)[:, None]; sheet("cone", M, OX, OY, -3.4, (1240, 1500), ember=1)
# --- the column of smoke, climbing out of the picture it was painted in
sma = np.clip(nd.distance_transform_edt(np.pad(smoke > .5, 1)[1:-1, 1:-1] & (XX < W - 3) & (YY > 2)) / 95, 0, 1) ** .9; sma = np.maximum(sma, smoke * np.clip(1.55 - np.hypot((XX - 1285) / 125, (YY - 330) / 130), 0, 1))
SX, SY = 380, -1010; K = np.zeros((1366, 1900, 4), np.float32); mid = sma * ramp(0, 70, YY)
for x, y, f, k, h_ in [(1500, -760, 1, 1.25, .5), (1080, -700, 0, 1.2, .45), (1330, -560, 0, 1.3, .35), (1000, -470, 1, 1.15, .28), (1480, -400, 1, 1.2, .22), (1200, -290, 0, 1.25, .16), (1420, -170, 1, 1.15, .08), (1080, -130, 0, 1.05, .06), (1250, 0, 1, 1.0, 0)]: paste(K, sm, mid, 1200, 175, (x - SX, y + 175 - SY), bool(f), k, 1.0, h_, .25)
paste(K, sm, sma, 1200, 175, (1200 - SX, 175 - SY)); yy_ = np.arange(K.shape[0]) + SY; K[..., 3] *= np.clip((yy_ + 930) / 480, 0, 1)[:, None] ** .8; K[..., 3] = crumble(K[..., 3], 4); sheet("smoke", K, SX, SY, -6.0, (1260, 350), flow=[22, .009, .42, 5])
for k, o in CR.items(): c.layer(k, c.grab([o], 3, least=40), -2.8, 1.0, rgb=S0, glow=[.05, .16, 1.5 + len(k) * .1])
for k, m in rk.items(): x, y, _, _ = ROCK[k]; c.layer(k, soft(m), -2.6, 1.0, rgb=S0, pivot=(x, y), glow=[.1, .1, 6.0])
c.done(sys.argv[1] if len(sys.argv) > 1 else None)
for k, im in KEEP.items(): im.save(os.path.join(ROOT, "game/art/volcano", k + ".png"))
import json; F_ = os.path.join(ROOT, "game/art/volcano/rig.json"); J = json.load(open(F_)); old = J; J = {}
for k, v in old.items():          # back to front, as they are drawn
    if k == "haze": J[k] = v; J["smoke"] = SHEETS["smoke"]
    elif k == "left": J["cone"] = SHEETS["cone"]; J[k] = v
    else: J[k] = v
json.dump(J, open(F_, "w"))
if len(sys.argv) > 1:
    o = Image.new("RGBA", (2420, 2560), (14, 34, 74, 255))
    for k, v in J.items():
        if k in ("_", "far", "haze"): continue
        t = Image.open(os.path.join(ROOT, "game/art/volcano", k + ".png")).convert("RGBA"); a = np.asarray(t).astype(np.float32); a[..., 3] = np.clip((a[..., 3] - 127) * 2, 0, 255); o.alpha_composite(Image.fromarray(a.astype(np.uint8)), (max(v["at"][0], 0), v["at"][1] + 1030))
    o.convert("RGB").resize((1210, 1280)).save(sys.argv[1])
