"""All eight submarines from one parametric builder, matched to the fleet line-up paintings.

Measurements: 1 m = 167 px of the 4x Minnow crop. Hull axis is y = 0, bow is +X.
Every vessel exports the same node set, so submarine.gd drives any of them.
"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
H = hexc
SEAM, STEEL, DSTEEL, BLACK = H("2b4a52"), H("66757f"), H("3a4650"), H("232a31")
GOLD = H("e8ae22")


class Ship:
    def __init__(s, spec):
        s.k = spec; s.rng = np.random.default_rng(3)
        L, R = spec["L"], spec["R"]; b = spec.get("blunt", .34)
        # hull profile: conical stern, cylindrical midbody, hemispherical bow
        x0, x1 = -L / 2, L / 2
        st = spec.get("stern", .9 * R); bw = spec.get("bow", R * 1.05)
        pr = [(x0, R * .5), (x0 + .04, R * .56)] + [(x0 + st * t, R * (.56 + .40 * math.sin(t * math.pi / 2))) for t in (.2, .4, .6, .8)]
        mid0, mid1 = x0 + st, x1 - bw
        pr += [(x, R * (.96 + .04 * math.sin(math.pi * min(1, (x - mid0) / max(.1, mid1 - mid0))))) for x in np.linspace(mid0, mid1, max(5, int((mid1 - mid0) / .16)))]
        pr += [(mid1 + bw * math.sin(t), R * .96 * max(.02, math.cos(t)) ** .82) for t in np.linspace(.16, math.pi / 2, 11)]
        if spec.get("sphere"):
            pr = [(R * math.sin(t), R * math.cos(t) + .02) for t in np.linspace(-1.25, math.pi / 2 - .02, 30)]
        s.cx, s.cy = spec["canopy"]          # canopy opening: x start, sill height
        s.pr = sorted(set(pr + [(s.cx, float(np.interp(s.cx, [p[0] for p in pr], [p[1] for p in pr])))]))
        s.x0, s.x1 = s.pr[0][0], s.pr[-1][0]
        s.parts = {n: Mesh() for n in ("Hull", "Glass", "Lens", "Pilot", "Head", "Arms", "Propeller", "Fins", "Antenna", "Beacon")}
        s.origin = {}

    def rad(s, x): return float(np.interp(x, [p[0] for p in s.pr], [p[1] for p in s.pr]))
    def pt(s, x, a, k=1.0):
        r = s.rad(x) * k; sn, c = math.sin(a), math.cos(a); e = .88
        return np.array([x, math.copysign(abs(sn) ** e, sn) * r, math.copysign(abs(c) ** e, c) * r * s.k.get("wz", .88)])
    def ang(s, y, x):
        q = max(-.995, min(.995, y / s.rad(x))); return math.asin(math.copysign(abs(q) ** (1 / .88), q))
    def side(s, x, y, out=.006): return s.pt(x, s.ang(y, x), 1 + out)

    def shell(s):
        k, hull, glass = s.k, s.parts["Hull"], s.parts["Glass"]
        base, hi, lo = H(k["col"][0]), H(k["col"][1]), H(k["col"][2])
        ref = s.k["R"]; cuts = [s.cy / ref] + [v / ref for st in k.get("stripes", []) for v in st[:2]]
        rows = sorted(set([round(a, 4) for a in np.linspace(-math.pi / 2, math.pi / 2, 23)] + [round(math.asin(math.copysign(abs(c) ** (1 / .88), c)), 4) for c in cuts]))
        rows = rows + [math.pi - a for a in rows[::-1][1:-1]]
        n = len(rows); xs = [p[0] for p in s.pr]; gid = {}
        sill = math.asin(math.copysign(abs(s.cy / ref) ** (1 / .88), s.cy))
        for i in range(len(xs) - 1):
            for j in range(n):
                a0, a1 = rows[j], rows[(j + 1) % n] + (2 * math.pi if j == n - 1 else 0)
                am, xm = (a0 + a1) / 2, (xs[i] + xs[i + 1]) / 2
                u = math.copysign(abs(math.sin(am)) ** .88, math.sin(am)) * ref      # height on the reference section
                can = xs[i] >= s.cx - 1e-4 and math.sin(am) > math.sin(sill)
                m = glass if can else hull; ids = []
                for x, a in ((xs[i], a0), (xs[i + 1], a0), (xs[i + 1], a1), (xs[i], a1)):
                    key = (can, round(x, 4), round(math.sin(a), 4), round(math.cos(a), 4))
                    if key not in gid: gid[key] = m.vert(s.pt(x, a, 1.012 if can else 1))
                    ids.append(gid[key])
                if can: m.face(ids, H("35d8e0")); continue
                t = (u / ref + 1) / 2; c = mix(lo, base, smooth(0, .42, t)); c = mix(c, hi, smooth(.70, 1, t) * .85)
                for (y0, y1, sx0, sx1, sc) in k.get("stripes", []):
                    if y0 < u < y1 and sx0 <= xm < sx1: c = H(sc) * (.8 + .2 * smooth(-1, .6, u / ref))
                for (px0, px1, pc) in k.get("panels", []):
                    if px0 <= xm < px1: c = mix(H(pc) * .72, H(pc), smooth(0, .5, t))
                hull.face(ids, c)

    def fittings(s):
        k, d = s.k, s.parts["Hull"]; base, hi, lo = (H(c) for c in k["col"]); trim = H(k.get("trim", k["col"][1]))
        for zs in (1, -1):
            Z = np.array([1, 1, zs])
            # canopy arch and sill
            a0 = s.ang(s.cy, s.cx); arch = [s.pt(s.cx + .02, a, 1.02) * Z for a in np.linspace(a0, math.pi / 2, 14)]
            d.tube(arch, k.get("arch", .065), trim, 6); d.tube([p + [.02 + k.get("arch", .065), 0, 0] for p in arch], .032, SEAM, 5)
            xe = max(x for x, r in s.pr if r > abs(s.cy) + .04)
            sill = [s.side(x, s.cy, .012) * Z for x in np.linspace(s.cx, xe, 12)]
            d.tube(sill, .05, trim, 6); d.tube([p + [0, .07, 0] for p in sill], .032, SEAM, 5)
            for x in k.get("seams", []):
                d.tube([s.pt(x, a, 1.004) * Z for a in np.linspace(-1.5, 1.5, 16)], .026, SEAM if k["col"][0] != "e9ecea" else H("7d8a90"), 4)
                for y in np.linspace(-.8, .8, 7) * k["R"]:
                    d.ellipsoid(s.side(x - .11, y) * Z, .03, lo * .6, 4, 5)
            for (x, y, r, lit) in k.get("ports", []):
                c = s.side(x, y, 0) * Z; A = np.linspace(0, 2 * math.pi, 18)
                d.tube([c + np.array([r * math.cos(a), r * math.sin(a), .05 * zs]) for a in A], r * .28, H(k.get("portrim", "8c9ba3")), 6, cap=False)
                d.ellipsoid(c + np.array([0, 0, .02 * zs]), [r * .88, r * .88, .05], H("ffdf86") if lit else H("2b6a86"), 6, 14, emit=.7 if lit else 0)
                if not lit: d.ellipsoid(c + np.array([-r * .3, r * .32, .07 * zs]), [r * .26, r * .2, .02], H("bfeaf2"), 4, 8)
                for a in A[::3]: d.ellipsoid(c + np.array([r * 1.1 * math.cos(a), r * 1.1 * math.sin(a), .08 * zs]), .028, H("dfe8ea"), 4, 5)
            for (x, y, w, h) in k.get("vents", []):
                c = s.side(x, y, .0) * Z
                d.box([c[0] - w / 2, y - h / 2, c[2] - .03], [c[0] + w / 2, y + h / 2, c[2] + .03], lo * .55)
                for q in np.linspace(-.36, .36, 4): d.box([c[0] - w * .42, y + h * q - .022, c[2] - .05], [c[0] + w * .42, y + h * q + .022, c[2] + .05], H("93a2aa"))
            # scuffs, plates, stencils
            for i in range(k.get("marks", 12)):
                x = s.rng.uniform(s.x0 + .5, s.cx - .2); y = s.rng.uniform(-.85, .75) * k["R"]
                if s.rng.random() < .3: x = s.rng.uniform(s.cx + .1, max(s.cx + .2, s.x1 - .5)); y = s.rng.uniform(s.cy - .45, s.cy - .15)
                if abs(y) > s.rad(x) * .93: continue
                w, h = s.rng.uniform(.03, .13), s.rng.uniform(.02, .06)
                d.ellipsoid(s.side(x, y, .004) * Z, [w, h, .03], [lo * .7, lo * .85, H("8fa0a6"), hi][int(s.rng.integers(4))], 4, 7)
        # conning tower
        tx0, tx1, th = k["tower"]; ty = s.rad((tx0 + tx1) / 2) - .16; w = .46
        tc = H(k.get("towercol", k["col"][0]))
        d.box([tx0, ty, -w], [tx1, ty + th, w], tc, taper=.09); d.box([tx0 + .07, ty + th, -w + .05], [tx1 - .07, ty + th + .05, w - .05], mix(tc, [1, 1, 1], .25))
        nwin = max(2, int((tx1 - tx0) / .3)); lit = k.get("towerlit", False)
        for zs in (1, -1):
            for i in range(nwin):
                x = tx0 + .2 + (tx1 - tx0 - .5) * i / max(1, nwin - 1); 
                d.box([x, ty + th * .42, (w - .06) * zs], [x + .15, ty + th * .80, (w + .0) * zs], H("ffd768") if lit and i >= nwin // 2 else (H("2d5f78") if i % 3 else H("d98a18")), emit=.7 if lit and i >= nwin // 2 else 0)
        hx0, hx1 = tx0 + (tx1 - tx0) * .3, tx1 - (tx1 - tx0) * .12
        d.box([hx0, ty + th + .05, -.26], [hx1, ty + th + .19, .26], mix(tc, BLACK, .15), taper=.04)
        ax = k.get("antenna", (tx0 + tx1) / 2 + .1); ay = s.rad(ax) - .1 if not tx0 < ax < tx1 else ty + th + .15
        d.tube([[ax, ay, 0], [ax, ay + .26, 0]], .08, H("4a4440"), 7)
        s.parts["Antenna"].tube([[ax, ay + .2, 0], [ax, ay + .95, 0]], .035, H("3a2c30"), 5)
        s.parts["Beacon"].ellipsoid([ax, ay + 1.03, 0], .12, H("ff2a30"), 8, 10, emit=1)
        for q in ("Antenna", "Beacon"): s.origin[q] = np.array([ax, ay + .2, 0])
        for (x0, x1, h) in k.get("rails", []):
            y = min(s.rad(x0), s.rad(x1)) - .04
            for z in (.3, -.3): d.tube([[x0, y, z], [x0 + .05, y + h, z], [x1 - .05, y + h, z], [x1, y, z]], .055, mix(base, DSTEEL, .45), 6)
        for x in k.get("stacks", []):
            y = s.rad(x); d.tube([[x, y - .1, .1], [x, y + .3, .1]], .17, mix(base, STEEL, .6), 9); d.box([x - .24, y + .28, -.12], [x + .24, y + .37, .32], STEEL)

    def stern(s):
        k, d, p = s.k, s.parts["Hull"], s.parts["Propeller"]
        r = s.rad(s.x0); x = s.x0; A = np.linspace(0, 2 * math.pi, 24, endpoint=False)
        cone = [(x + .02, r), (x - .04, r * 1.08), (x - .26, r * .98), (x - .28, r * .82), (x - .40, r * .76), (x - .42, r * .58), (x - .54, r * .38), (x - .60, .15), (x - .72, .13)]
        d.grid([[[q, math.sin(a) * w, math.cos(a) * w] for a in A] for q, w in cone], lambda i, j, v: mix(DSTEEL, STEEL, .25 + .75 * (j % 2)) * (1.12 if v[1] > .1 else .85), close_v=True, sm=False)
        px = x - .80; R = k.get("prop", .95); s.origin["Propeller"] = np.array([px, 0, 0])
        p.tube([[px - .12, 0, 0], [px + .12, 0, 0]], .15, BLACK, 10); blades = k.get("blades", 3)
        for b in range(blades):
            a0 = b * 2 * math.pi / blades + math.pi / 2
            rot = lambda v: np.array([v[0], v[1] * math.sin(a0) + v[2] * math.cos(a0), v[1] * math.cos(a0) - v[2] * math.sin(a0)])
            rows = []
            for t in np.linspace(0, 1, 8):
                w = (.10 + .20 * math.sin(math.pi * min(1, t * .82 + .12)) ** .8) * (R / .95) ** .5; tw = .9 - .5 * t
                rows.append([rot(np.array([px + q * w * math.sin(tw), .1 + (R - .1) * t, q * w * math.cos(tw) + th])) for q, th in ((-1, 0), (0, .035), (1, 0), (0, -.035))])
            p.grid(rows, lambda i, j, v: mix(BLACK, STEEL, .25 + .2 * (j == 1)), close_v=True)
        if k.get("shroud"):       # ducted propulsor (Manta, Ghost)
            q = R + .12; duct = [(px - .30, q), (px - .26, q + .12), (px + .24, q + .14), (px + .32, q + .04), (px + .24, q - .02), (px - .24, q - .03)]
            col = H(k["shroud"])
            d.grid([[[u, math.sin(a) * w, math.cos(a) * w] for a in np.linspace(0, 2 * math.pi, 32, endpoint=False)] for u, w in duct], lambda i, j, v: col * (1.15 if j % 4 == 0 else .9), close_u=True, close_v=True)
            for a in (.5, 2.1, 3.7, 5.3): d.tube([[px + .25, math.sin(a) * .2, math.cos(a) * .2], [px + .2, math.sin(a) * q, math.cos(a) * q]], .05, DSTEEL, 5)
        for zs in (1, -1): s.parts["Fins"].box([x + .1, -.03, zs * (r + .15)], [x + .6, .03, zs * (r + .65)], H(k["col"][2]))
        s.origin["Fins"] = np.array([x + .4, 0, 0])

    def gear(s):
        k, d = s.k, s.parts["Hull"]; col = H(k.get("skid", k["col"][1])); R = k["R"]; y = -R - .30
        for (a, b) in k["skids"]:
            for z in (.30, -.30):
                d.tube([[a, y + .13, z], [a + .2, y + .01, z], [a + .5, y, z], [b - .5, y, z], [b - .2, y + .01, z], [b, y + .1, z]], .115, col, 8)
                for x in (a + (b - a) * .28, a + (b - a) * .72):
                    d.box([x - .16, y - .12, z - .13], [x + .16, y + .12, z + .13], mix(col, STEEL, .25)); d.tube([[x, y, z], [x + .12, -R + .12, z * .75]], .09, col, 6)
        # lamps
        for ly in k["lamps"]:
            xs = max(x for x, r in s.pr if r > abs(ly) + .03) - .1; lx = s.x1 + .16
            d.tube([[xs, ly, .15], [lx, ly, .15]], .12, DSTEEL, 8); A = np.linspace(0, 2 * math.pi, 14, endpoint=False)
            pr = [(-.04, .10), (0, .2), (.10, .22), (.12, .27), (.26, .28), (.28, .24), (.36, .29), (.48, .31), (.49, .25)]
            d.grid([[[lx + u, ly + math.sin(a) * r, .15 + math.cos(a) * r] for a in A] for u, r in pr], lambda i, j, v: H("a89c8c") * (.8 if i in (1, 5) else 1.05) if i < 6 else H("e8a040"), close_v=True, sm=False)
            s.parts["Lens"].ellipsoid([lx + .49, ly, .15], [.14, .27, .27], H("fff2c0"), 8, 12, emit=1)

    def cabin(s):
        k, d = s.k, s.parts["Hull"]; cx, cy = s.cx, s.cy; X = s.x1; tint = H(k.get("cabin", "18a9bd")); dk = tint * .45
        rx = s.rad(cx)
        d.box([cx - .1, cy, -.9 * rx * .8], [cx - .02, rx * .9, .6 * rx], dk)
        d.grid([[s.pt(x, a, .97) for a in np.linspace(math.pi - s.ang(cy, x), math.pi / 2 + .25, 9)] for x in np.linspace(cx + .02, max(q for q, r in s.pr if r > abs(cy) + .08), 9)], lambda i, j, v: mix(tint * .8, mix(tint, [.6, 1, 1], .35), j / 8), emit=.22)
        d.box([cx, cy - .06, -.7], [X - .28, cy + .02, .6], dk * .8)
        ox = cx + k.get("seat", .0); oy = cy + .44     # pilot authored around (0,-.44) sill
        T = lambda v: v + np.array([ox - .27, oy, 0])
        a = Mesh()
        a.box([.38, -.42, -.25], [.72, -.12, .35], H("3a2c30")); a.tube([[.42, -.2, .05], [.36, .35, .05]], .13, H("4a3038"), 6, squash=(1, 2))
        a.box([1.15, -.42, -.3], [1.72, -.22, .35], H("4c3b22")); a.box([1.32, -.22, -.2], [1.62, -.08, .3], H("7a6430"))
        for x, c in ((1.36, "ff8a30"), (1.46, "7ef0a0"), (1.55, "ffd84a")): a.ellipsoid([x, -.05, .24], .035, H(c), 4, 6, emit=.8)
        d.merge(a, T)
        SK, SKD = H("f2b98a"), H("d48a5c"); hr, cap, capb = H("3a2418"), H(k.get("cap", "6a6a2c")), H(k.get("cap", "6a6a2c")) * 1.18; suit = H(k.get("suit", "2c4c58"))
        m = Mesh()
        m.tube([[.62, -.3, .1], [.62, 0, .1], [.66, .22, .1]], [.19, .21, .15], suit, 9, squash=(1, 1.15)); m.tube([[.55, -.18, .28], [.6, .06, .33], [.68, .24, .25]], [.045] * 3, H("e87a22"), 5)
        m.box([.5, -.3, -.12], [.8, -.18, .32], suit * .7); m.tube([[.62, -.32, .2], [.95, -.28, .22], [1.02, -.42, .22]], [.1, .09, .08], suit * .6, 7); m.tube([[.66, .2, .1], [.7, .32, .1]], .07, SKD, 6)
        h = Mesh()
        h.ellipsoid([.76, .47, .1], [.175, .185, .16], lambda p: SK if p[0] > .68 else hr, 10, 14); h.ellipsoid([.93, .45, .1], [.04, .035, .04], SK, 5, 6); h.box([.885, .47, .2], [.925, .55, .255], H("2a1a16"))
        h.ellipsoid([.70, .45, .25], [.035, .05, .03], SKD, 5, 6); h.ellipsoid([.62, .47, .12], [.08, .13, .16], hr, 6, 8); h.ellipsoid([.735, .62, .1], [.20, .15, .19], cap, 8, 14); h.ellipsoid([.76, .585, .1], [.29, .035, .23], capb, 6, 14)
        q = Mesh()
        q.tube([[.66, .14, .3], [.86, -.04, .36], [1.12, .02, .3]], [.075, .07, .055], suit * 1.2, 6); q.ellipsoid([1.15, .04, .28], .065, SK, 6, 8)
        q.tube([[1.22 + .03 * math.sin(t), .02 + .17 * math.sin(t), .2 + .17 * math.cos(t)] for t in np.linspace(0, 6.283, 14)], .025, BLACK, 5, cap=False); q.tube([[1.24, .02, .2], [1.42, -.2, .1]], .03, BLACK, 5)
        for n, me, o in (("Pilot", m, None), ("Head", h, [.7, .34, .1]), ("Arms", q, [.66, .14, .2])):
            s.parts[n].merge(me, T)
            if o: s.origin[n] = T(np.array(o))

    def build(s, name):
        s.shell(); s.fittings(); s.stern(); s.gear(); s.cabin()
        if "extra" in s.k: s.k["extra"](s, s.parts["Hull"])
        s.parts["Hull"].bake_ao(.55, .5, 22)
        export(name, s.parts, s.origin)
        lx = s.x1 + .65
        return dict(bow=round(lx, 2), stern=round(s.x0 - .95, 2), radius=s.k["R"], length=round(s.x1 - s.x0 + .9, 2), lamps=list(s.k["lamps"]), sill=[s.cx, s.cy], arm=s.k.get("arm"))


def joint(d, p, r=.17, c=GOLD):
    p = np.asarray(p, float); d.tube([p - [0, 0, .16], p + [0, 0, .16]], r, c, 12); d.tube([p - [0, 0, .19], p + [0, 0, .19]], r * .45, H("e8edf0"), 8)

def nautilus(s, d):
    # bubble canopy ring and folded research manipulator
    R = s.k["R"]; y = -R - .05
    d.tube([[.75, y + .3, .3], [.85, y - .12, .3]], .15, STEEL, 8); joint(d, [.85, y - .18, .3], .22)
    d.tube([[.85, y - .18, .3], [2.0, y - .14, .3]], .10, H("9aa8b0"), 8); d.tube([[1.0, y - .30, .3], [1.9, y - .26, .3]], .045, H("5b6a74"), 6); joint(d, [2.05, y - .14, .3], .17, STEEL)
    for a0, a1 in ((2.4, .1), (-2.4, -.1)):
        d.tube([[2.42 + .30 * math.cos(a), y - .42 + .30 * math.sin(a), .3] for a in np.linspace(a0, a1 * 4, 9)], [.075] * 7 + [.05, .03], H("a9b6bd"), 6)
    d.tube([[2.05, y - .14, .3], [2.2, y - .36, .3]], .08, STEEL, 6)
    for i in range(3): d.box([1.0 + i * .28, -.62, -.55], [1.2 + i * .28, .1 + .28 * (2 - i), -.35], H("0f6f80"))      # lab racks

def hermit(s, d):
    R = s.k["R"]; x0 = s.x0; rng = np.random.default_rng(2)
    # ore hopper slung at the stern
    a, b, y0, y1 = x0 - 1.35, x0 + .18, -.95, .55
    d.box([a, y0, -.75], [b, y1, .75], H("2a2f33"))
    for z in (.78, -.78):
        for p, q in (((a, y0), (b, y0)), ((a, y1), (b, y1)), ((a, y0), (a, y1)), ((b, y0), (b, y1)), ((a, y0), (b, y1)), ((a, y1), (b, y0)), (((a + b) / 2, y0), ((a + b) / 2, y1))): d.tube([[*p, z], [*q, z]], .055, H("7c878c") if p[0] != q[0] and p[1] != q[1] else H("565f64"), 5)
        for i in range(7): d.box([a + .04 + i * .21, y1 - .13, z - .03], [a + .15 + i * .21, y1 + .06, z + .06 * np.sign(z)], GOLD if i % 2 else BLACK)
    for i in range(34):
        x, z = rng.uniform(a + .15, b - .15), rng.uniform(-.55, .6); d.ellipsoid([x, y1 + .1 + .32 * (1 - abs(x - (a + b) / 2) / .9) * rng.uniform(.3, 1), z], rng.uniform(.13, .22), H("8b8078") * rng.uniform(.6, 1.1), 4, 6, sm=False)
    # drill
    y = -R - .1; d.box([1.05, y - .1, .05], [1.6, y + .45, .6], H("d9d2c4"), taper=.05); joint(d, [1.32, y - .36, .34], .25); d.tube([[1.32, y, .34], [1.32, y - .36, .34]], .12, STEEL, 8)
    d.tube([[1.32, y - .36, .34], [2.05, y - .36, .34]], .13, H("8a969d"), 8); d.box([1.98, y - .64, .06], [2.2, y - .08, .62], GOLD)
    for i in range(7):
        r = .30 * (1 - i / 7.2); d.tube([[2.2 + i * .15, y - .36, .34], [2.31 + i * .15, y - .36, .34]], [r, r * .72], H("c4ced4") if i % 2 else H("93a0a8"), 10, cap=False)
    d.tube([[3.2, y - .36, .34], [3.36, y - .36, .34]], [.05, .01], H("dfe6ea"), 6)

def orca(s, d):
    R = s.k["R"]
    for i in range(4):                            # hazard chevrons
        for zs in (1, -1): d.tube([s.side(-1.55 + i * .24, -.62, .006) * [1, 1, zs], s.side(-1.35 + i * .24, -.12, .006) * [1, 1, zs]], .055, GOLD, 4)
    y = -R; z = .75
    d.box([-2.0, R - .15, -.4], [-.75, R + .32, .4], DSTEEL, taper=.05)
    A, B, C = np.array([-.35, y - .28, z]), np.array([.45, y + .52, z]), np.array([2.0, y + .25, z])
    d.tube([A, B], [.15, .13], GOLD, 8); d.tube([B, C], [.14, .12], GOLD, 8); d.tube([A + [.3, .1, 0], (B + C) / 2 - [0, .1, 0]], .05, H("93a0a8"), 6)
    for p in (A, B, C): joint(d, p, .19)
    w = C + [.05, -.62, 0]; d.tube([C, w + [0, .2, 0]], .05, BLACK, 5)
    for sx in (-.5, .42): d.tube([w + [sx, 0, 0], w + [sx + .09, 0, 0]], .33, H("a3b0b8"), 14)
    for i in range(7): d.tube([w + [-.40 + i * .12, 0, 0], w + [-.31 + i * .12, 0, 0]], .24, H("8c979e") * (1 if i % 2 else .8), 10)
    d.tube([w + [.1, -.2, 0], w + [.1, -.62, 0]], .03, BLACK, 5); d.tube([w + [.1 + .14 * math.cos(a), -.78 + .14 * math.sin(a), 0] for a in np.linspace(1.6, -3.0, 10)], .055, GOLD, 6)

def ghost(s, d):
    x = 1.0; y = s.rad(x); d.tube([[x, y - .1, 0], [x, y + .35, 0]], .09, STEEL, 7); d.ellipsoid([x, y + .55, 0], .22, H("7d93b8"), 8, 12); d.ellipsoid([x + .1, y + .56, .1], .12, H("1c2a44"), 6, 10)

def leviathan(s, d):
    R = s.k["R"]
    for x in (-2.35, 1.0):
        for z in (.35, -.35): d.tube([[x, -R + .15, z], [x, -R - .85, z]], .10, H("9a9488"), 7)
        d.tube([[x - .2, -R - .78, 0], [x + .5 * (1 if x < 0 else -1), -R - .78, 0]], .09, H("9a9488"), 7)
    # docked scout drone, a miniature Minnow
    c = np.array([-.62, -R - .74, .1]); Y = H("fbb80c")
    d.ellipsoid(c, [.85, .37, .34], lambda p: H("dfe4e6") if -.06 < p[1] - c[1] < .06 and p[0] < c[0] + .2 else Y, 10, 18); d.ellipsoid(c + [.48, .1, 0], [.36, .26, .33], H("38cbd6"), 8, 12, emit=.15)
    d.box(c + [-.35, .3, -.12], c + [.12, .46, .12], Y); d.tube([c + [-.95, 0, 0], c + [-.75, 0, 0]], .13, DSTEEL, 8); d.box(c + [-1.0, -.25, -.03], c + [-.94, .25, .03], BLACK)
    for x in (-5.0, -4.0): d.tube([[x, R - .1, 0], [x, R + (.35 if x < -4.5 else .8), 0]], .13, STEEL, 8)
    d.box([-5.25, R + .3, -.2], [-4.75, R + .42, .2], STEEL); d.ellipsoid([-4.0, R + .9, 0], [.22, .12, .2], H("7f95b0"), 6, 10)

def charon(s, d):
    R = s.k["R"] + .30; W = H("e6eaec")          # external pressure cage
    for x0 in (-.62, .72):
        rr = math.sqrt(max(.1, R * R - x0 * x0)) + .06
        pts = [[x0 * (1.0 + .0 * math.cos(a)) + .0, rr * math.sin(a), rr * math.cos(a)] for a in np.linspace(0, 2 * math.pi, 34)]
        d.tube(pts, .105, W, 7, cap=False)
        for a in (0, .0): 
            for y in (-.02, -1.25): d.box([x0 - .16, y - .13, math.sqrt(max(.01, rr * rr - y * y)) - .10], [x0 + .16, y + .13, math.sqrt(max(.01, rr * rr - y * y)) + .16], GOLD if y < -1 else H("c9d0d4"))
    for sg in (1,): d.tube([[R * math.cos(a), R * math.sin(a), 0] for a in np.linspace(.75, 2.4, 14)], .10, W, 7); d.tube([[R * math.cos(a), R * math.sin(a), 0] for a in np.linspace(-.8, -2.35, 14)], .10, W, 7)
    for z in (.95, -.95): d.tube([[-1.25, -.1, z], [1.2, -.1, z]], .07, W, 6)


FLEET = {
    "minnow": dict(L=4.0, R=1.24, col=("fbb80c", "ffd93a", "c9780c"), canopy=(.27, -.42), stripes=[(-.32, .08, -3, .12, "e4e8ea")], seams=[-1.36, .12], ports=[(-.64, .52, .25, 0)], vents=[(-.62, -.72, .34, .16)], tower=(-1.05, .28, .46), skids=[(-1.85, 1.32)], lamps=(.2, -.58), rails=[(-1.75, -1.2, .22)], antenna=.14, stacks=[]),
    "manta": dict(L=6.4, R=1.14, col=("17a08c", "48c9ae", "0c5f5c"), canopy=(1.55, -.36), stripes=[(-.30, .24, -4, 1.5, "eef0ec")], seams=[-2.0, -.9, .35, 1.42], ports=[(-1.5, .0, .22, 0), (.72, .0, .22, 0)], tower=(-.95, .85, .44), skids=[(-1.9, 1.5)], lamps=(.32, -.52), rails=[(-2.4, -1.75, .22)], antenna=.55, prop=.88, blades=5, shroud="46525c", trim="17a08c", stern=1.2),
    "nautilus": dict(L=5.6, R=1.55, col=("e9ecea", "ffffff", "a5a9a6"), canopy=(.72, -1.25), stripes=[(-.28, .22, -3, .66, "c43a3c")], seams=[-1.6, -.35, .6], ports=[(-1.0, -.05, .22, 0), (.12, -.05, .22, 0), (.12, .72, .24, 0)], vents=[(-.95, .85, .5, .34)], tower=(-1.15, .15, .5), skids=[(-1.7, .9)], lamps=(.12, -.66), rails=[(-2.0, -1.45, .22), (-.9, -.1, .75)], antenna=.55, arch=.13, seat=.55, cap="2c4a86", suit="2f5a9c", bow=1.75, extra=nautilus, arm=[.85, -1.8]),
    "hermit": dict(L=5.0, R=1.40, col=("ef7a16", "ff9c3a", "a8440c"), canopy=(.85, -.44), seams=[-1.5, -.1, .75], ports=[(.32, .0, .24, 0)], vents=[(-.95, .02, .62, .52)], tower=(-1.15, .75, .5), skids=[(-1.7, 1.0)], lamps=(.18, -.56), rails=[(-2.3, -1.6, .25), (1.0, 1.6, .2)], antenna=.45, portrim="d98a40", cap="2c6a86", suit="2f5a9c", extra=hermit, arm=[1.32, -1.86]),
    "orca": dict(L=5.6, R=1.30, col=("2f3a4e", "55627c", "171d2a"), canopy=(1.05, -.36), panels=[(-.75, 1.05, "e2e6e8")], stripes=[(.55, 1.29, -.8, 1.05, "2f3a4e")], seams=[-1.7, -.78, .2, .96], ports=[(.55, .05, .24, 0)], tower=(-.7, .55, .36), skids=[(-1.35, .8)], lamps=(.15, -.55), rails=[(-2.4, -2.05, .2)], antenna=.2, trim="e2e6e8", skid="e8ae22", cap="3a4256", suit="39455c", cabin="14a0ac", extra=orca, arm=[2.05, -1.67]),
    "ghost": dict(L=4.2, R=1.12, col=("5a78ac", "86a4d2", "34486e"), canopy=(.32, -.36), seams=[-1.2, -.1], ports=[(-.62, .1, .22, 0)], vents=[(-.6, -.55, .5, .26)], tower=(-.9, .3, .3), skids=[(-1.0, 1.2)], lamps=(.0, -.56), antenna=-.1, prop=.80, blades=6, shroud="3e5478", skid="e8ae22", cap="28334c", suit="28334c", cabin="2a4470", extra=ghost, glass="dark"),
    "leviathan": dict(L=12.4, R=1.52, col=("3f76bc", "6da2dc", "22477c"), canopy=(4.35, -.62), panels=[(3.85, 4.35, "e2e6e8")], stripes=[(-1.35, -1.02, 3.8, 7, "e2e6e8"), (.72, .84, -5, 3.8, "88b4e4")], seams=[-4.4, -3.2, -1.9, -.7, .5, 1.7, 2.9, 3.8], ports=[(x, .18, .26, 1) for x in (-1.9, -.7, .5, 1.7, 2.9)], vents=[(-3.3, .12, .62, .5)], tower=(-.1, 3.0, .75), towerlit=True, skids=[(-4.6, -2.5), (3.0, 5.0)], lamps=(.15, -.72), rails=[(-4.6, -4.05, .25), (-2.6, -1.4, .3), (3.3, 4.4, .2)], antenna=2.1, trim="e2e6e8", skid="b8b09a", prop=1.15, stern=1.9, bow=1.7, arch=.10, seat=.35, cap="2c4a86", suit="28405e", cabin="1390a4", extra=leviathan),
    "charon": dict(L=3.2, R=1.42, sphere=True, col=("9c2f36", "c2505a", "5a161e"), canopy=(.62, -.46), seams=[-.75, .1], ports=[(-.18, .0, .27, 1)], vents=[(-.2, -.72, .62, .22)], tower=(-.5, .55, .42), towercol="e2e6e8", skids=[(-1.1, 1.1)], lamps=(.05, -.55), antenna=.02, skid="d5dadd", trim="d5dadd", cap="5a2a2c", suit="4a2c34", cabin="17a5ac", wz=.98, seat=-.12, prop=.8, extra=charon),
}
if __name__ == "__main__":
    import json
    for n in (sys.argv[1:] or FLEET):
        info = Ship(FLEET[n]).build(n)
        json.dump(info, open(os.path.join(OUT, n + ".rig.json"), "w"))
