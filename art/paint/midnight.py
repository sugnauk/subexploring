"""The aquarium's midnight tank and its jellyfish (art/paintings/aquarium.webp).  python3 art/paint/midnight.py [preview.png]"""
import json
from place import *
src = np.asarray(Image.open(os.path.join(ROOT, "art/paintings/aquarium.webp")).convert("RGB")).astype(np.float32) / 255; L, T, R_, B_ = 1118, 174, 1597, 687
at3 = lambda q: [(1105 + x / 3, 160 + y / 3) for x, y in q]
JEL = {"far_a": [(440, 160), (570, 160), (570, 260), (520, 370), (400, 370), (430, 260)], "far_b": [(560, 545), (645, 545), (645, 620), (590, 670), (540, 670)], "far_c": [(965, 850), (1040, 850), (1040, 920), (980, 965), (935, 965)], "far_d": [(310, 1018), (398, 1018), (398, 1090), (340, 1145), (285, 1145)], "far_e": [(575, 1205), (652, 1205), (652, 1270), (600, 1325), (545, 1325)],
    "mid": [(1150, 440), (1310, 440), (1310, 620), (1200, 700), (1120, 720), (1075, 680), (1100, 560)], "big": [(1130, 1035), (1350, 1035), (1350, 1200), (1310, 1270), (1200, 1380), (1080, 1410), (1025, 1360), (1060, 1190)]}
hole = np.maximum.reduce([poly(at3(q)) for q in JEL.values()]) > .5; clean = smooth(src, hole, .004)
d = np.clip((src - clean) @ np.array([.9, .4, .6]), 0, 1); r = src[..., 0]
def jelly(id, k, foot, pivot, bends):
    m = poly(at3(JEL[k])); bell = nd.binary_fill_holes(nd.binary_closing((r > .20) & (m > .5) & (YY < 160 + foot / 3), iterations=2)); lab, n = nd.label(bell); bell = lab == 1 + int(np.argmax(nd.sum(bell, lab, range(1, n + 1))))
    a = np.maximum(np.clip((d - .07) * 6, 0, 1), blur(bell * 1.0, .5)) * m; a[a < .12] = 0; lab, n = nd.label(a > 0, np.ones((3, 3))); sz = nd.sum(a > 0, lab, range(1, n + 1)); a *= np.isin(lab, 1 + np.where(sz > 7)[0]); a = np.where(a > 0, .5 + .5 * np.clip(a * 1.25, 0, 1), 0)
    q = lambda x, y: (1105 + x / 3, 160 + y / 3); sprite(id, src, a, False, q(*pivot), [(*q(x, y), *b) for x, y, *b in bends])
jelly("crown_jelly", "big", 1175, (1240, 1130), [(1230, 1170, -.45, 1., 60, .20, .8, 0., 200), (1180, 1250, -.6, .9, 45, .30, .8, 1.2, 200)])
jelly("moon_jelly", "mid", 530, (1230, 505), [(1222, 530, -.45, 1., 42, .20, .9, 0., 200), (1190, 590, -.6, .9, 32, .30, .9, 1.2, 200)])
page = clean[T:B_, L:R_].copy(); hh, ww = page.shape[:2]     # the pane's rounded corners filled from beside them
for cx, cy in ((0, 0), (ww, 0), (0, hh), (ww, hh)):
    k = np.zeros((hh, ww), bool); yy, xx = np.mgrid[:hh, :ww]; ex, ey = abs(cx - 24), abs(cy - 24); k = (np.abs(xx - cx) < 24) & (np.abs(yy - cy) < 24) & (np.hypot(xx - ex, yy - ey) > 19); page = smooth(page, k, .004)
out = os.path.join(ROOT, "game/art/animals/midnight_tank.png"); Image.fromarray((np.clip(page, 0, 1) * 255).astype(np.uint8)).save(out)
if len(sys.argv) > 1:
    j = Image.open(os.path.join(ROOT, "game/art/animals/crown_jelly.png")).convert("RGBA"); o = Image.new("RGBA", (ww * 2 + 700, hh * 2), (10, 40, 90, 255)); o.paste(Image.open(out).resize((ww * 2, hh * 2)), (0, 0)); j = j.resize((j.width * 5, j.height * 5), 0); o.alpha_composite(j, (ww * 2 + 60, 60)); o.convert("RGB").save(sys.argv[1])
