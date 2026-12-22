"""The eight boats, from the two line-ups (art/paintings/fleet_a.webp, fleet_b.webp).  python3 art/paint/fleet.py [preview.png]"""
import json
from place import *
import octopus as O
OUT = os.path.join(ROOT, "game/art/fleet/"); os.makedirs(OUT, exist_ok=True); INFO = {}; PREV = []
# picture, box, stern x, lamp front x, lamp heights, beacon, propeller blades (none when ducted), shaft y, lowest y at which the bow ends at the lamps
BOATS = {"minnow": ("a", (370, 145, 580, 322), 376, 569, (251, 279), (473, 157), (376, 219, 396, 292), 256, 999), "manta": ("a", (1028, 140, 1340, 318), 1035, 1331, (245, 276), (1228, 155), None, 260, 999),
    "nautilus": ("a", (298, 430, 650, 682), 305, 637, (549, 584), (487, 440), (305, 515, 330, 604), 560, 622), "hermit": ("a", (1010, 430, 1380, 662), 1017, 1361, (551, 583), (1243, 440), (1017, 515, 1044, 604), 559, 622),
    "orca": ("b", (355, 130, 685, 372), 363, 674, (259, 289), (522, 144), (363, 212, 389, 305), 259, 999), "ghost": ("b", (1088, 160, 1338, 328), 1095, 1329, (271, 299), (1219, 170), None, 268, 999),
    "leviathan": ("b", (248, 445, 795, 692), 256, 784, (595, 627), (597, 459), (256, 546, 283, 648), 597, 999), "charon": ("b", (1130, 465, 1348, 680), 1137, 1339, (586, 614), (1230, 479), (1137, 559, 1160, 633), 594, 999)}
for k, (pic, (x0, y0, x1, y1), st, lf, lamps, bc, pr, sh, low) in BOATS.items():
    src = np.asarray(Image.open(os.path.join(ROOT, "art/paintings/fleet_%s.webp" % pic)).convert("RGB")).astype(np.float32) / 255; box = (XX >= x0) & (XX < x1) & (YY >= y0) & (YY < y1); X0, X1, Y0, Y1 = x0 - 40, x1 + 40, max(y0 - 40, 0), y1 + 40
    rim = ~nd.binary_dilation(box, iterations=2); bg = src.copy()
    for _ in range(1):     # the water behind: carried in from the frame round the boat
        c = src[Y0:Y1, X0:X1]; m = rim[Y0:Y1, X0:X1].astype(np.float32) * (np.abs(c - np.median(c[rim[Y0:Y1, X0:X1]], 0)).max(-1) < .25); den = nd.gaussian_filter(m, 45) + 1e-4; bg[Y0:Y1, X0:X1] = np.dstack([nd.gaussian_filter(c[..., i] * m, 45) / den for i in range(3)])
    d = np.abs(src - bg).max(-1); a = box & (d > .115); a &= XX >= st; a &= (XX <= lf) | (YY > low); r = np.hypot(XX - bc[0], YY - bc[1]); a &= (r > 24) | (r < 6) | (np.abs(XX - bc[0]) < 3.2) & (YY > bc[1])
    a = nd.binary_fill_holes(nd.binary_closing(a, iterations=2)); hl, hn = nd.label(nd.binary_opening((d < .10) & a, iterations=1))
    for h in range(1, hn + 1):     # water seen between the skids, the lamps and the cage
        q = hl == h; yy, xx = nd.center_of_mass(q)
        if q.sum() > 14 and (yy > lamps[1] + 8 or xx > lf - 32 or k == "charon"): a &= ~nd.binary_dilation(q, iterations=1)
    a &= (XX < lf - 15) | (YY > low) | (np.abs(YY - lamps[0]) < 9.5) | (np.abs(YY - lamps[1]) < 9.5); a = nd.binary_opening(a, iterations=1) | (a & (YY < bc[1] + 45) & (np.abs(XX - bc[0]) < 4)); lab, n = nd.label(a, np.ones((3, 3))); sz = nd.sum(a, lab, range(1, n + 1)); a = lab == 1 + int(np.argmax(sz)); a[int(bc[1]) - 5:int(bc[1]) + 60, bc[0] - 2:bc[0] + 3] |= (np.hypot(XX, YY) > 0)[int(bc[1]) - 5:int(bc[1]) + 60, bc[0] - 2:bc[0] + 3]; a |= r < 5
    rgb = src; mpp = None; q = json.load(open(os.path.join(ROOT, "game/models/%s.rig.json" % k))); mpp = (q["bow"] - q["stern"]) / (lf - st); oy = np.mean(lamps) + np.mean(q["lamps"]) / mpp; ox = st - q["stern"] / mpp
    al = np.clip(blur(a * 1.0, .6) * 1.5 - .25, 0, 1); pieces = {k: al}
    if pr: bl = al * (XX < pr[2]) * (np.abs(YY - sh) > 8); pieces = {k: al * ~((XX < pr[2]) & (np.abs(YY - sh) > 8)), k + "_prop": bl}
    info = dict(mpp=mpp, beacon=[(bc[0] - ox) * mpp, (oy - bc[1]) * mpp], lamps=[(oy - v) * mpp for v in lamps])
    for name, m in pieces.items():
        ys, xs = np.where(m > .1); a0, a1, b0, b1 = xs.min() - 2, xs.max() + 3, ys.min() - 2, ys.max() + 3; t = np.dstack([np.clip(O.bleed(rgb, m), 0, 1), m])[b0:b1, a0:a1]; Image.fromarray((t * 255 + .5).astype(np.uint8)).save(OUT + name + ".png"); py = sh if name.endswith("_prop") else oy
        info["prop" if name.endswith("_prop") else "hull"] = dict(size=[a1 - a0, b1 - b0], pivot=[ox - a0, py - b0], y=(oy - py) * mpp)
    INFO[k] = info; PREV.append(Image.open(OUT + k + ".png"))
json.dump(INFO, open(OUT + "fleet.json", "w"), indent=1, default=float)
if len(sys.argv) > 1:
    o = Image.new("RGBA", (1700, 1500), (150, 60, 120, 255)); x = y = 0
    for i, p in enumerate(PREV): p = p.resize((p.width * 3 // 2, p.height * 3 // 2)); o.alpha_composite(p, ((i % 2) * 850, (i // 2) * 375))
    o.convert("RGB").save(sys.argv[1])
