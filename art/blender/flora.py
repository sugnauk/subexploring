"""Corals, plants, sponges, moss and boulders. Palettes sampled from the reference paintings."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from scipy.spatial import Voronoi, ConvexHull


def staghorn(seed, base, tip, dark, h=3.0, thick=.2, levels=4, spread=.62, flat=.35):
    """Chunky antler coral: mostly planar, knobbly, with bright rounded tips."""
    rng = np.random.default_rng(seed); m = Mesh()

    def grow(p, ang, L, r, lvl, zt):
        n = 5; pts = [np.array(p)]; a = ang
        for i in range(n):
            a += rng.normal(0, .10) + (math.pi / 2 - a) * .045
            pts.append(pts[-1] + np.array([math.cos(a), math.sin(a), zt * flat + rng.normal(0, .12)]) * L / n)
        r1 = r * .78
        rad = [(r + (r1 - r) * i / n) * (1 + rng.uniform(-.1, .16)) for i in range(n + 1)]
        endc = lvl == 0
        def col(t, an):
            k = (pts[min(int(t * n), n)][1]) / h
            c = mix(dark, base, smooth(-.25, .28, k + rng.uniform(-.06, .06)))
            if endc: c = mix(c, tip, smooth(.35, 1, t) * .85)
            return mix(c, tip, max(0, rng.uniform(-.5, .22)))
        m.tube(pts, rad, col, 6, rig=lambda t: (0, min(1, max(0, pts[0][1] / h))))
        if lvl == 0: return
        # side knobs
        if lvl <= 2:
            for s in (-1, 1):
                if rng.random() < .75:
                    q = pts[rng.integers(2, n)]
                    grow(q, a + s * rng.uniform(.8, 1.25), L * .34, r1 * .8, 0, rng.uniform(-1, 1))
        for s in (-1, 1):
            grow(pts[-1], a + s * spread * rng.uniform(.65, 1.2), L * rng.uniform(.68, .9), r1, lvl - 1, rng.uniform(-1, 1))

    for a, z in ((math.pi / 2 + .08, 0), (math.pi / 2 + .85, .5), (math.pi / 2 - .8, -.4)):
        grow([0, -.15, 0], a, h * .33, thick, levels - 1 if a > 1.5 and a < 1.8 else levels - 1, z)
    return m.bake_ao(.6, .5)


def fan(seed, web, rib, tipc, R=2.6):
    """Gorgonian: orange-pink ribs carrying a pierced Voronoi web, split into lobes."""
    rng = np.random.default_rng(seed); m = Mesh()
    lobes = []
    for a, l, r in ((1.62, .62, .43), (2.22, .5, .36), (1.02, .55, .38), (2.62, .36, .24), (.62, .38, .26)):
        a += rng.uniform(-.1, .1)
        lobes.append((np.array([math.cos(a), math.sin(a)]) * l * R, r * R, a))
    P = rng.uniform([-R, 0], [R, R * 1.15], (1150, 2))
    for _ in range(3):  # relax to even cells
        d = np.linalg.norm(P[:, None] - P[None], axis=2); np.fill_diagonal(d, 9)
        j = d.argmin(1); v = P - P[j]; P = P + v * np.clip(.1 - d.min(1), 0, .1)[:, None] * 2
    vo = Voronoi(P)
    inside = lambda q: any(np.linalg.norm(q - c) < r * (1 + .07 * math.sin(9 * math.atan2(*(q - c)[::-1]) + r * 9)) for c, r, _ in lobes)
    z = lambda q: .16 * math.sin(q[0] * 1.7 + seed) * q[1] / R
    rg = lambda t: (0, 1)
    for a, b in vo.ridge_vertices:
        if a < 0 or b < 0: continue
        p, q = vo.vertices[a], vo.vertices[b]
        if not (inside(p) and inside(q)): continue
        d = q - p; L = np.linalg.norm(d)
        if L < .015: continue
        n = np.array([-d[1], d[0]]) / L * .024
        edge = max(0, 1 - min(abs(np.linalg.norm(p - c) - r) for c, r, _ in lobes) / .3)
        c = mix(mix(web * .72, web, rng.random()), tipc, edge * .7)
        w = min(1, p[1] / R)
        ids = [m.vert([*(s), z(s)], (0, w)) for s in (p - n, q - n, q + n, p + n)]
        m.face(ids, c, False)
    for c, r, a in lobes:
        path = [np.array([0, -.2, 0])] + [np.array([*(c * t + np.array([math.sin(t * 5 + a), 0]) * .06), z(c * t) + .02]) for t in np.linspace(.12, 1.15, 7)]
        m.tube(path, np.linspace(.12, .035, 8), lambda t, an: mix(rib, web, t * .5), 5, rig=lambda t: (0, t * .8))
        for t in np.linspace(.45, 1.1, 6):
            for s in (-1, 1):
                p0 = c * t; an = a + s * .75; e = p0 + np.array([math.cos(an), math.sin(an)]) * r * rng.uniform(.5, .75)
                if inside(e): m.tube([[*p0, z(p0) + .02], [*((p0 + e) / 2 + rng.normal(0, .03, 2)), z(e) + .02], [*e, z(e) + .02]], [.035, .025, .014], mix(rib, web, .4), 4, rig=lambda t: (0, .8), cap=False)
    return m


def table(seed, top, rim, under, R=2.0, tiers=1):
    """Plate coral: scalloped plate, cream growth rim, fluted stalk."""
    rng = np.random.default_rng(seed); m = Mesh()
    for k in range(tiers):
        r = R * (1 - .28 * k); y = .55 + k * .62; cx = rng.uniform(-.7, .7) * k; cz = -.35 * k
        ph = rng.uniform(0, 6, 4); nv = 56
        rr = lambda a: r * (1 + .07 * math.sin(3 * a + ph[0]) + .05 * math.sin(7 * a + ph[1]) + .035 * math.sin(13 * a + ph[2]))
        A = np.linspace(0, 2 * math.pi, nv, endpoint=False)
        prof = [(.02, .02), (.3, .03), (.55, .06), (.78, .11), (.93, .18), (1.0, .2), (1.02, .13), (.96, .04), (.7, -.08), (.4, -.2), (.16, -.42)]
        pts = [[[cx + math.cos(a) * rr(a) * t, y + h * r / 1.6 + .035 * math.sin(5 * a + t * 9), cz + math.sin(a) * rr(a) * t * .8] for a in A] for t, h in prof]
        def col(i, j, p):
            t = prof[i][0]
            if i in (5, 6): return mix(rim, top, rng.uniform(0, .3))
            if i > 6: return under * rng.uniform(.75, 1)
            return mix(top * (.72 + .28 * math.sin(t * 16 + ph[3]) ** 2), top * 1.12, rng.uniform(0, .6))
        m.grid(pts, col, close_v=True)
        m.tube([[cx * .6, y - .9 - .3 * k, cz], [cx * .9, y - .35, cz], [cx, y - .1, cz]], [.42 * r / 2, .3 * r / 2, .5 * r / 2], under * .8, 9, cap=False)
    return m.bake_ao(.9, .6)


def bushy(seed, base, tip, dark, n=70, R=.9, thick=.11, up=.35, knob=True):
    """Cauliflower / finger coral: a dome of stubby radiating lobes."""
    rng = np.random.default_rng(seed); m = Mesh()
    for i in range(n):
        d = rnd_dir(rng, up); L = R * rng.uniform(.7, 1.08) * (.75 + .25 * d[1])
        d2 = d + np.array([0, .5, 0]) + rng.normal(0, .16, 3); d2 /= np.linalg.norm(d2)
        p = [d * L * .18, d * L * .55, d * L * .55 + d2 * L * .45]
        r = thick * rng.uniform(.8, 1.2)
        m.tube(p, [r * .7, r * .9, r * (1.25 if knob else .7)], lambda t, a: mix(mix(dark, base, smooth(0, .6, t)), tip, smooth(.62, 1, t) * .8), 6, rig=lambda t: (0, t * .5))
    return m.bake_ao(.35, .5)


def weed(seed, c0, c1, h=3.4, strands=3, leaf=.2):
    """Upright lobed kelp strands like the green columns in reference 1."""
    rng = np.random.default_rng(seed); m = Mesh()
    for s in range(strands):
        H = h * rng.uniform(.6, 1); x0, z0 = rng.uniform(-.5, .5) * (strands > 1), rng.uniform(-.3, .3)
        ph = rng.uniform(0, 6); n = 14
        path = [np.array([x0 + .14 * math.sin(ph + t * 7) * t + .1 * (x0) * t, H * t, z0]) for t in np.linspace(0, 1, n)]
        m.tube(path, np.linspace(.085, .04, n), lambda t, a: mix(c0, c1, t), 5, rig=lambda t: (ph, t * H / h))
        for i in range(1, n):
            for sd in (-1, 1):
                if rng.random() < .18: continue
                p = path[i]; l = leaf * rng.uniform(.8, 1.3) * (1.15 - .6 * i / n); w = (ph, i / (n - 1) * H / h)
                q = p + np.array([sd * l * .75, l * .75, rng.uniform(-.1, .1)])
                m.tube([p, (p + q) / 2 + np.array([sd * l * .15, -.03, 0]), q], [.05, l * .42, l * .28], mix(c0, c1, min(1, i / n + rng.uniform(0, .35))), 5, rig=lambda t, w=w: w, squash=(1, .55))
    return m.bake_ao(.3, .35)


def grass(seed, c0, c1, n=16, h=1.0):
    rng = np.random.default_rng(seed); m = Mesh()
    for i in range(n):
        x, z = rng.normal(0, .28, 2); H = h * rng.uniform(.5, 1); b = rng.normal(0, .3) + x * .5; ph = rng.uniform(0, 6)
        p = [np.array([x + b * t * t, H * t, z]) for t in np.linspace(0, 1, 5)]
        m.tube(p, [.05, .06, .055, .04, .02], lambda t, a: mix(c0, c1, t), 4, rig=lambda t: (ph, t))
    return m


def tubes(seed, c0, c1, inner, n=6, h=2.0):
    """Barrel / tube sponge with hollow mouths (reference 4)."""
    rng = np.random.default_rng(seed); m = Mesh()
    for i in range(n):
        a = rng.uniform(0, 6.28); d = rng.uniform(.15, .75) if i else 0; H = h * rng.uniform(.45, 1) * (1 - .3 * d)
        b = np.array([math.cos(a) * d, 0, math.sin(a) * d * .6]); lean = b * .5
        r = rng.uniform(.17, .27); ts = np.linspace(0, 1, 8)
        prof = [(t, r * (.7 + .4 * t + .06 * math.sin(t * 20))) for t in ts] + [(1.02, r * .9), (.97, r * .7), (.75, r * .55)]
        A = np.linspace(0, 6.283, 12, endpoint=False)
        pts = [[b + lean * t + np.array([math.cos(k) * q, H * t, math.sin(k) * q]) for k in A] for t, q in prof]
        m.grid(pts, lambda i, j, p: inner if i > 9 else mix(c0, c1, min(1, prof[i][0] ** 1.5 + .25 * (j % 2))), close_v=True)
    return m.bake_ao(.5, .55)


def moss(seed, c0, c1, w=1.4):
    """Tuft that crowns a ledge lip and drips down the face."""
    rng = np.random.default_rng(seed); m = Mesh()
    for i in range(int(9 * w)):
        x = rng.uniform(-w / 2, w / 2); L = max(.08, rng.gamma(1.4, .26)) * (1 - abs(x) / w)
        z = rng.uniform(.0, .22); r = rng.uniform(.07, .13)
        p = [np.array([x, .07, z - .35]), np.array([x, .09, z]), np.array([x + rng.normal(0, .04), -L * .5, z + .1]), np.array([x + rng.normal(0, .05), -L, z + .07])]
        m.tube(p, [r, r * 1.1, r * .85, r * .6], mix(c0, c1, rng.random()), 4, rig=lambda t: (0, t * .3))
    return m.bake_ao(.3, .4)


def boulder(seed, w=1.6, h=1.0, d=1.2):
    """Faceted block: hull of jittered box points, dense enough to carry painted facets."""
    rng = np.random.default_rng(seed)
    P = rng.uniform(-1, 1, (60, 3)); P = np.sign(P) * np.abs(P) ** .5 * (1 - .22 * rng.random((60, 1))); P[:, 0] += .22 * P[:, 1] * rng.uniform(-1, 1); P = P[:34]
    P *= np.array([w, h, d]) / 2; P[:, 1] += h * .32
    H = ConvexHull(P); m = Mesh(); ctr = P.mean(0)
    # merge coplanar-ish triangles visually by colouring on normal direction
    for s in H.simplices:
        n = np.cross(P[s[1]] - P[s[0]], P[s[2]] - P[s[0]]); n /= np.linalg.norm(n) + 1e-9
        if n @ (P[s[0]] - ctr) < 0: s = s[::-1]; n = -n
        tone = rng.uniform(.9, 1.08)
        c = hexc("8d8a84") * tone
        a, b, e = P[s[0]], P[s[1]], P[s[2]]
        k = 3; ids = {}
        for i in range(k + 1):
            for j in range(k + 1 - i):
                ids[i, j] = m.vert((a * (k - i - j) + b * i + e * j) / k)
        for i in range(k):
            for j in range(k - i):
                m.face([ids[i, j], ids[i + 1, j], ids[i, j + 1]], c, False)
                if i + j < k - 1: m.face([ids[i + 1, j], ids[i + 1, j + 1], ids[i, j + 1]], c, False)
    return m.bake_ao(.6, .3, floor=True)


H = hexc
JOBS = {
    "stag_orange_a": lambda: staghorn(3, H("fb8412"), H("ffc648"), H("cf500c")),
    "stag_orange_b": lambda: staghorn(11, H("f8801c"), H("ffbc55"), H("c84a10"), spread=.7),
    "stag_purple_a": lambda: staghorn(5, H("a63ccc"), H("dd86ee"), H("6a2a9a"), thick=.15, spread=.5),
    "stag_magenta_a": lambda: staghorn(8, H("d044a8"), H("f79ad6"), H("7a2070"), thick=.17, levels=3, spread=.6),
    "fan_pink_a": lambda: fan(1, H("ee6f95"), H("ff9068"), H("f9a3c2")),
    "fan_pink_b": lambda: fan(4, H("ee6f95"), H("ff9068"), H("f9a3c2")),
    "table_purple_a": lambda: table(1, H("8d49cc"), H("f3cfa0"), H("5d2c50")),
    "table_purple_b": lambda: table(2, H("7f45c4"), H("f3cfa0"), H("5d2c50"), tiers=2),
    "table_purple_c": lambda: table(6, H("8d49cc"), H("f3cfa0"), H("5d2c50"), R=1.7, tiers=3),
    "bush_pink": lambda: bushy(1, H("e2587e"), H("ffb3b8"), H("8a2450")),
    "bush_yellow": lambda: bushy(2, H("d9a520"), H("ffe678"), H("7c5a12"), n=60, thick=.12),
    "bush_violet": lambda: bushy(3, H("a45cd0"), H("e0b0f5"), H("52287a"), n=60),
    "finger_coral": lambda: bushy(4, H("ee5a50"), H("ffd0b8"), H("8c2038"), n=90, R=1.15, thick=.075, knob=False),
    "finger_teal": lambda: bushy(5, H("2f9a78"), H("8fe0b0"), H("145048"), n=60, R=.8, thick=.08, knob=False),
    "weed_a": lambda: weed(1, H("3c5a18"), H("9aa82a")),
    "weed_b": lambda: weed(2, H("245c3a"), H("6fae3c"), h=4.4, strands=4),
    "weed_c": lambda: weed(5, H("1d6248"), H("4fb070"), h=2.6, strands=5, leaf=.15),
    "grass_a": lambda: grass(1, H("3f6a1c"), H("b8bc34")),
    "grass_b": lambda: grass(2, H("1f6a50"), H("5cc48c"), h=1.3),
    "tube_violet": lambda: tubes(1, H("6a3aa8"), H("b98cf0"), H("2a1450")),
    "moss_a": lambda: moss(1, H("5c6414"), H("a8a424")),
    "moss_b": lambda: moss(2, H("55600f"), H("b4aa28"), w=2.2),
    "boulder_a": lambda: boulder(1), "boulder_b": lambda: boulder(2, 2.4, 1.2, 1.6),
    "boulder_c": lambda: boulder(3, 1.1, .8, 1.0),
}
if __name__ == "__main__":
    pick = sys.argv[1:]
    for k, fn in JOBS.items():
        if not pick or any(k.startswith(p) for p in pick):
            export(k, {k: fn()})
