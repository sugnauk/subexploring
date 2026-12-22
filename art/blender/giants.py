"""Shared shaping helpers and the wrecks of the Silent Fleet (the animals themselves are cut from their paintings, see art/paint).  python3 art/blender/giants.py [name-prefix ...]
Metres at life size. Skin meshes use the creature contract (UV.x channel, UV.y weight), stone and steel use kit.py surface ids.
Limbs are straight along +X and are bent in game: octopus arms by a simulated spine, crab limbs by two-bone IK."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from kit import K, STONE, RUST, WOOD, BRASS, PLAIN, ST, ST2, chain
H = hexc
ip = lambda t, ks: float(np.interp(t, [k[0] for k in ks], [k[1] for k in ks]))
TAU = 2 * math.pi


def vn(p, s=1.0, seed=0):
    """Cheap smooth value noise, 0..1."""
    p = np.asarray(p, float) * s + seed * 17.3; i = np.floor(p); f = p - i; f = f * f * (3 - 2 * f); r = 0.0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                q = i + (a, b, c); h = math.sin(q[0] * 127.1 + q[1] * 311.7 + q[2] * 74.7 + seed) * 43758.5453; h -= math.floor(h)
                r += h * (f[0] if a else 1 - f[0]) * (f[1] if b else 1 - f[1]) * (f[2] if c else 1 - f[2])
    return r


def field(m, x0, x1, nx, y0, y1, ny, zf, col, rig=None):
    """A hide seen from the front: height field z(x, y) with its edge rolled back out of sight."""
    P = [[(lambda x, y: [x, y, zf(x, y)])(x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny) for j in range(ny + 1)] for i in range(nx + 1)]
    m.grid(P, col, rig)


# ==================================================================== the anvil crab
SLATE, SLATE2, CRIM, CRIM2, BONE, ORANGE = H("4a4c62"), H("26283a"), H("8a3048"), H("3c1a36"), H("d8b898"), H("e0702a")
def barnacles(m, spots, seed=0):
    g = np.random.default_rng(seed)
    for c, d, s in spots:
        d = np.array(d, float); d /= np.linalg.norm(d); u = np.cross(d, [.3, .2, 1]); u /= np.linalg.norm(u); w = np.cross(d, u)
        for i in range(5):
            o = np.array(c, float) + (u * g.uniform(-1, 1) + w * g.uniform(-1, 1)) * s * 1.25; r = s * g.uniform(.45, .8); n = 9
            ring = lambda q, h: [(o + d * h * r + (u * math.cos(b) + w * math.sin(b)) * q * r).tolist() for b in np.linspace(0, TAU, n, endpoint=False)]
            m.grid([ring(1.0, -.2), ring(.82, .75), ring(.55, .95), ring(.42, .6), ring(.03, .45)], lambda i, j, p: [H("8a7c70"), H("cfc4b2"), H("f2ead8"), H("5a4a44"), H("241c20")][i] * (1 - .12 * (j % 2)), close_v=True, sm=False)
def shell(m, stations, col, seg=22, seed=0, rough=.10, flat=1.0, rig=(0, 0)):
    """Plated limb: stations (x, y, ry, rz). Chipped edges and pits come from the noise."""
    A = np.linspace(0, TAU, seg, endpoint=False); xs = np.linspace(stations[0][0], stations[-1][0], max(18, int((stations[-1][0] - stations[0][0]) * 5))); f = lambda x, k: ip(x, [(s[0], s[k]) for s in stations])
    P = [[(lambda r: [x, f(x, 1) + f(x, 2) * r * math.sin(a), f(x, 3) * r * math.cos(a)])(1 + rough * 2 * (vn((x * 1.3, math.sin(a) * 2, math.cos(a) * 2), 1.4, seed) - .5) + rough * (round(math.sin(a * 5) * 2) / 2) * .35) for a in A] for x in xs]
    m.grid(P, lambda i, j, p: col(p, math.sin(A[j]), (xs[i] - xs[0]) / (xs[-1] - xs[0])), lambda i, j: rig, close_v=True)
def crimson(p, up, t, bone=.0):
    a, b = vn(p, 1.6, 11), vn(p, 4.5, 12); c = mix(CRIM2, CRIM, smooth(.3, .65, a)); c = mix(c, H("d8704a"), smooth(.62, .8, b) * .6); c = mix(c, SLATE2, smooth(.45, .9, up + (b - .5) * .8) * .55); c = mix(c, BONE, smooth(-.35, -.85, up + (a - .5) * .5) * .75)
    return mix(c, BONE, bone)
# ==================================================================== the old whale
WB, WB2, WD, WL = H("5476a8"), H("7c9cc8"), H("24406e"), H("c8b8a4")
WT = [(0, .5), (.012, 2.2), (.04, 3.5), (.10, 4.3), (.2, 4.7), (.32, 4.75), (.42, 4.6), (.55, 4.1), (.68, 3.1), (.8, 2.0), (.9, 1.1), (1, .5)]
WU = [(0, .5), (.012, 1.5), (.04, 2.2), (.10, 2.5), (.2, 2.5), (.30, 2.6), (.38, 3.4), (.48, 4.2), (.58, 3.9), (.68, 3.0), (.8, 1.8), (.9, .95), (1, .45)]
WW = [(0, .6), (.012, 1.6), (.04, 2.5), (.10, 3.0), (.22, 3.2), (.34, 3.5), (.45, 4.1), (.58, 3.7), (.7, 2.6), (.82, 1.5), (.92, .7), (1, .3)]
WLEN = 43.0

# ==================================================================== the Silent Fleet
def mast():
    m = K().on(WOOD); g = np.random.default_rng(1); W, W2 = H("6a5648"), H("4a3c34"); up = lambda y: np.array([-4.0 * y / 15, y, 0])
    m.tube([up(0), up(5), up(10), up(14.2)], [.42, .36, .30, .20], lambda t, a: mix(W, W2, .5 + .5 * math.sin(a * 3)), 10)
    for y, l, s in ((10.6, 4.4, .30), (5.4, 4.0, -.22)):
        c = up(y) + [0, 0, .4]; d = np.array([math.cos(s), math.sin(s), 0]); m.tube([c - d * l, c, c + d * l * .95], [.10, .20, .09], W, 8)
        for k in range(7):    # rags of sail
            q = c + d * g.uniform(-l * .9, l * .9); w = g.uniform(.25, .6); h = g.uniform(.6, 2.2); m.on(PLAIN); m.grid([[(q + d * (a - .5) * 2 * w * (1 - .5 * b) + [0, -h * b, .1 * math.sin(a * 6 + b * 4)]).tolist() for a in np.linspace(0, 1, 5)] for b in np.linspace(0, 1, 6)], lambda i, j, p: mix(H("a8a898"), H("5a6070"), .4 * ((i + j) % 2) + .4 * i / 5)); m.on(WOOD)
    m.on(PLAIN); R = H("3c3440"); L_ = lambda a, b, r=.05, sag=.4: m.tube([a, (np.array(a) + b) / 2 - [0, sag, 0], b], r, R, 4)
    for a, b in ((up(13.8), [-6.8, 0, .3]), (up(13.8), [3.6, 0, .3]), (up(10.4), [-5.4, 0, -.4]), (up(10.4), [2.6, 0, -.4]), (up(13.8), up(10.6) + [-4, -1.2, .4]), (up(13.8), up(10.6) + [4, 1.2, .4]), (up(10.6) + [4, 1.2, .4], up(5.4) + [3.6, -.9, .4]), (up(10.6) + [-4, -1.2, .4], up(5.4) + [-3.8, .9, .4])): L_(np.array(a, float), np.array(b, float))
    for k in range(9): t = .08 + k * .085; a = np.array([-6.8, 0, .3]) * (1 - t) + up(13.8) * t; b = np.array([-5.4, 0, -.4]) * (1 - t) + up(10.4) * t; L_(a, b, .04, .02)
    m.on(BRASS).torus(up(10.6), .42, .09, H("4a4a5a"), 1, 12, 5); return m.bake_ao(.8, .35, 8)
def bow():
    """Rusted prow, stem to the left, broken off short on the right. Keel at y = 0, 24 m long."""
    m = K().on(RUST); RD, RD2 = H("8a3a34"), H("5a2830"); n, k = 46, 16; g = np.random.default_rng(3); holes = [(8.2, 5.2, 1.7, 1.3), (12.4, 3.4, 1.9, 1.6), (16.8, 6.0, 1.3, 1.1), (18.6, 2.8, 2.2, 1.5)]
    x0 = lambda y: 2.2 - .30 * (y - 3) - .02 * y * y; deck = lambda x: 9.2 - .13 * x + .003 * x * x
    def pt(i, j, s): v = j / k; u = i / n; t = u ** 1.35; y = v * deck(24 * t); x = x0(y) + (24 - x0(y)) * t; w = 4.0 * (1 - math.exp(-t * 5.5)) * (.42 + .58 * v ** .7); return [x, y, s * w - 1]
    for s in (1, -1):
        P = [[pt(i, j, s) for j in range(k + 1)] for i in range(n + 1)]; ids = [[m.vert(p) for p in r] for r in P]
        for i in range(n):
            for j in range(k):
                c = np.mean([P[i][j], P[i + 1][j], P[i][j + 1], P[i + 1][j + 1]], 0)
                if any(((c[0] - a) / rx) ** 2 + ((c[1] - b) / ry) ** 2 < 1 + .35 * math.sin(math.atan2(c[1] - b, c[0] - a) * 7) for a, b, rx, ry in holes) and s > 0 or i > n - 3 - 3 * abs(math.sin(j * 1.3)): continue
                m.face([ids[i][j], ids[i + 1][j], ids[i + 1][j + 1], ids[i][j + 1]], mix(RD, RD2, .5 * (j % 4 == 0) + .35 * g.random()), True)
        edge = [np.array(P[i][k]) for i in range(0, n + 1)]; m.tube([p + [0, .1, 0] for p in edge], .20, H("a0563c"), 6)
        rail = [p + [0, 1.25, 0] for p in edge[4:-3]]; m.tube(rail, .07, H("7a4636"), 5); m.tube([p + [0, .7, 0] for p in edge[4:-3]], .05, H("7a4636"), 5); [m.tube([p, p + [0, 1.25, 0]], .07, H("7a4636"), 5) for p in edge[4:-3:4]]
    m.grid([[pt(i, k, s) for s in (-1, 0, 1)] for i in range(n - 2)], lambda i, j, p: H("4a3034"))
    for x, y in ((4.3, 6.6), (6.6, 7.1)): z = pt(int((x / 24) ** .74 * n), 12, 1)[2]; m.torus([x, y, z + .1], .55, .15, H("a0563c"), 2, 18, 6); m.ellipsoid([x, y, z + .02], [.45, .45, .06], H("0c1424"), 5, 12)
    m.tube([[x0(y) - .05, y, -1] for y in np.linspace(0, 9.2, 10)], .28, H("9a4a38"), 8); [chain(m, [1.4 + .3 * q, 7.6, .3 - q], [-.8 + 1.6 * q, .2, 1.2], .8, .34, .09, H("5a4648")) for q in (0, 1)]
    m.on(PLAIN)
    for c in ((3.6, 4.6), (9.6, 7.2), (6.2, 5.4), (15, 4.4), (4.6, 2.0), (7.0, 1.0), (10.8, 1.2)):      # pale growths
        z = pt(int((c[0] / 24) ** .74 * n), int(c[1] / 9 * k), 1)[2]
        for _ in range(16): r = g.uniform(.14, .34); m.ellipsoid([c[0] + g.normal() * .7, c[1] + g.normal() * .5, z + .1], r, mix(H("8a94a8"), H("d8d0c4"), g.random()), 5, 7, sm=False)
    return m.bake_ao(1.4, .5, 10)
def ribs():
    m = K().on(WOOD)
    for i in range(6): x = -4 + i * 1.7; h = 4.6 - .5 * abs(i - 2) - (1.6 if i == 4 else 0); m.tube([[x, 0, -1.6], [x + .1, h * .5, -2.3], [x + .5, h, -1.5]], [.26, .22, .10], lambda t, a: mix(H("6a5648"), H("3a3038"), t), 7); m.tube([[x, 0, 1.2], [x + .1, h * .3, 1.8], [x + .3, h * .55, 1.4]], [.26, .22, .08], H("5a4a42"), 7)
    m.tube([[-5.4, .15, 0], [0, .1, 0], [6, .3, 0]], .34, H("5a4a42"), 8); return m.bake_ao(.8, .4, 8)


JOBS = {"grave_mast": lambda: mast(), "grave_bow": lambda: bow(), "grave_ribs": lambda: ribs()}
if __name__ == "__main__":
    want = sys.argv[1:]
    for k in JOBS:
        if want and not any(k.startswith(w) for w in want): continue
        r = JOBS[k](); export(k, r if isinstance(r, dict) else {k: r})
