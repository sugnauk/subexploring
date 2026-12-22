"""Built and mineral props: the Marigold, the Albatross, the Observatory, caverns, volcano and the abyssal garden.

UV.x carries a surface id for shaders/kit.gdshader:  0 plain  1 rusted steel  2 timber  3 brass  4 cut stone  5 painted alloy  6 crystal
Origins: standing things sit on y = 0, hanging things hang from y = 0, everything else is centred.
usage: python3 art/blender/kit.py [name-prefix ...]
"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
H = hexc
PLAIN, RUST, WOOD, BRASS, STONE, ALLOY, CRYSTAL = range(7)
STEEL, DARK, RIM, OAK, OAK2, GOLD, GOLD2, LIME = H("5a5f78"), H("2c3048"), H("9a5a3c"), H("7d684c"), H("5a4a3a"), H("c89a3e"), H("7a5a24"), H("b9b7a4")


class K(Mesh):
    mid, sway = PLAIN, None
    def vert(s, p, rig=(0, 0)):
        return super().vert(p, (s.mid, s.sway(p) if s.sway else 0))
    def on(s, m): s.mid = m; return s
    def lathe(s, prof, col, c=(0, 0, 0), ax=1, n=20, sm=True, a0=0.0, a1=2 * math.pi):
        """prof: (along, radius) pairs swept round axis ax."""
        full = a1 - a0 > 6.28; A = np.linspace(a0, a1, n, endpoint=not full); u, w = [(1, 2), (2, 0), (0, 1)][ax]; pts = []
        for t, r in prof:
            row = []
            for a in A:
                p = np.array(c, float); p[ax] += t; p[u] += r * math.cos(a); p[w] += r * math.sin(a); row.append(p)
            pts.append(row)
        return s.grid(pts, col, close_v=full, sm=sm)
    def torus(s, c, R, r, col, ax=2, n=18, k=6, a0=0, a1=2 * math.pi):
        u, w = [(1, 2), (2, 0), (0, 1)][ax]; full = a1 - a0 > 6.28; pts = []
        for a in np.linspace(a0, a1, n, endpoint=not full):
            row = []
            for b in np.linspace(0, 2 * math.pi, k, endpoint=False):
                p = np.array(c, float); q = R + r * math.cos(b); p[u] += q * math.cos(a); p[w] += q * math.sin(a); p[ax] += r * math.sin(b); row.append(p)
            pts.append(row)
        s.grid(pts, col, close_u=full, close_v=True)
    def riv(s, p, r=.07, col=None): s.ellipsoid(p, r, RIM if col is None else col, 4, 6)
    def beam(s, a, b, w, d, col, rivets=0):
        """Box girder between two points in the picture plane."""
        a, b = np.array(a, float), np.array(b, float); t = b - a; L = np.linalg.norm(t); t /= L; n = np.array([-t[1], t[0], 0]); z = np.array([0, 0, 1.0]); vs = []
        for e in (a, b):
            for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1)): vs.append(s.vert(e + n * i * w / 2 + z * j * d / 2))
        for q in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): s.face([vs[i] for i in q], col, False)
        for i in range(rivets):
            for k in (-1, 1): s.riv(a + t * L * (i + .5) / rivets + n * k * w * .34 + z * d / 2, w * .07)
    def pipe(s, path, r, col, flanges=(), n=10):
        P = [np.array(p, float) for p in path]; q = [P[0]]
        for i in range(1, len(P) - 1):       # round the elbows
            a, b = P[i - 1] - P[i], P[i + 1] - P[i]; k = min(r * 2.4, np.linalg.norm(a) * .45, np.linalg.norm(b) * .45); a, b = P[i] + a / np.linalg.norm(a) * k, P[i] + b / np.linalg.norm(b) * k
            q += [a * (1 - t) ** 2 + 2 * P[i] * t * (1 - t) + b * t * t for t in np.linspace(0, 1, 6)]
        q.append(P[-1]); s.tube(q, r, col, n)
        for f in flanges:
            i = min(int(f * (len(q) - 1)), len(q) - 2); d = q[i + 1] - q[i]; d /= np.linalg.norm(d); s.tube([q[i] - d * r * .22, q[i] + d * r * .22], r * 1.35, mix(col, RIM, .5), n)
    def wheel(s, c, R, col, ax=2, spokes=5, r=None):
        r = r or R * .09; s.torus(c, R, r, col, ax, 20, 6); u, w = [(1, 2), (2, 0), (0, 1)][ax]; c = np.array(c, float)
        for i in range(spokes):
            a = 2 * math.pi * i / spokes + .3; d = np.zeros(3); d[u], d[w] = math.cos(a), math.sin(a); s.tube([c, c + d * R], r * .75, col, 5)
        s.ellipsoid(c, R * .2, col, 6, 8)


def crate(m, c, s, seed=0, yaw=0.0, tilt=0.0, broken=0.0):
    rng = np.random.default_rng(seed); k = K().on(WOOD); h = .5
    for f in range(5):
        for i in range(5):
            if rng.random() < broken: continue
            a, b = -h + i * .2 + .008, -h + (i + 1) * .2 - .008; d = .44 + rng.uniform(-.012, .012); c0 = mix(OAK2, OAK, rng.uniform(.3, 1)); t = rng.uniform(0, .3) if broken else 0
            if f == 0: k.box([a, -h, d - .03], [b, h - t, d], c0)
            if f == 1: k.box([d - .03, -h, a], [d, h - t, b], c0)
            if f == 2: k.box([-d, -h, a], [-d + .03, h - t, b], c0)
            if f == 3 and not broken: k.box([a, d - .03, -h], [b, d, h], c0)
            if f == 4: k.box([a, -h, -d], [b, h - t, -d + .03], c0 * .8)
    F = OAK * 1.12
    for z in (.47, -.47):
        for q in (-.43, .43): k.beam([q, -h, z], [q, h, z], .14, .06, F); k.beam([-h, q, z], [h, q, z], .14, .065, F)
        k.beam([-.38, -.38, z], [.38, .38, z], .12, .05, F * .92)
    for x in (.47, -.47):
        for z in (-.43, .43): k.box([x - .03, -h, z - .07], [x + .03, h, z + .07], F)
        for y in (-.43, .43): k.box([x - .032, y - .07, -h], [x + .032, y + .07, h], F)
    for x in (-.43, .43):
        for y in (-.43, .43): k.on(RUST).riv([x, y, .51], .025)
    ca, sa, cy, sy = math.cos(tilt), math.sin(tilt), math.cos(yaw), math.sin(yaw)
    def xf(p): p = p * s; x, z = p[0] * cy + p[2] * sy, -p[0] * sy + p[2] * cy; return np.array([x * ca - p[1] * sa, x * sa + p[1] * ca, z]) + c
    m.merge(k, xf)


# ------------------------------------------------------------------ the Marigold
def boiler():
    m = K().on(RUST); rng = np.random.default_rng(2); L, R = 13.0, 2.55; n = 40; pts = []
    for i in range(27):
        x = -L / 2 + L * i / 26; pts.append([[x, R + R * math.sin(a), R * math.cos(a)] for a in np.linspace(0, 2 * math.pi, n, endpoint=False)])
    ids = [[m.vert(p) for p in r] for r in pts]; hole = lambda x, a: ((x - .9) / 2.2) ** 2 + ((a + .25) / .62) ** 2 + .35 * math.sin(x * 7 + a * 9) < 1
    for i in range(26):
        for j in range(n):
            a = 2 * math.pi * (j + .5) / n; a = a - 2 * math.pi if a > math.pi else a; x = pts[i][0][0] + .25
            if hole(x, a): continue
            m.face([ids[i][j], ids[i + 1][j], ids[i + 1][(j + 1) % n], ids[i][(j + 1) % n]], mix(STEEL * .9, RIM, .15 + .1 * math.sin(i * 1.7)))
    for x in (-5.2, -2.4, 3.2, 5.6):
        m.torus([x, R, 0], R + .03, .09, RIM, 0, 40, 6)
        for a in np.linspace(0, 6.28, 34): m.riv([x + .22, R + (R + .02) * math.sin(a), (R + .02) * math.cos(a)], .06)
    for x, s in ((-L / 2, -1), (L / 2, 1)):       # dished ends
        m.lathe([(0, R), (.25 * s, R * .97), (.5 * s, R * .7), (.6 * s, .01)], mix(STEEL, RIM, .3), [x, R, 0], 0, 40); m.torus([x, R, 0], R, .17, RIM * 1.05, 0, 40, 6)
    for i in range(18): a = i / 18 * 6.28; m.riv([L / 2 + .3, R + R * .82 * math.sin(a), R * .82 * math.cos(a)], .09)
    m.lathe([(0, .5), (.35, .5), (.36, .01)], STEEL, [L / 2 + .55, R + .2, .4], 0, 14)
    # innards behind the tear: fire tubes and a grate
    for y in np.arange(.7, 4.6, .42): m.tube([[-1.6, y, .4 + .4 * math.sin(y)], [3.3, y, .4 + .4 * math.sin(y)]], .10, DARK * .8, 6)
    for x in (-.2, .9, 2.0): m.box([x, .4, .9], [x + .12, 4.2, 1.05], DARK)
    for i in range(16):                            # peeled skin
        a = rng.uniform(.35, 1.5); x = rng.uniform(-1.6, 3.4); r = R + rng.uniform(.05, .5); w = rng.uniform(.5, 1.0); e = rng.uniform(.3, .7)
        q = [[x - w, R + r * math.sin(a), r * math.cos(a)], [x + w * .8, R + (r + .2) * math.sin(a + .06), (r + .2) * math.cos(a + .06)], [x + w * .5, R + (r + e) * math.sin(a - .3), (r + e) * math.cos(a - .3)], [x - w * .6, R + (r + e * .4) * math.sin(a - .34), (r + e * .4) * math.cos(a - .34)]]
        m.face([m.vert(p) for p in q], mix(RIM * 1.15, STEEL, rng.random() * .6), False)
    P = mix(RIM, STEEL, .45)
    m.pipe([[-4.0, 4.9, 0], [-4.0, 6.6, 0], [-2.0, 6.6, 0], [-2.0, 4.9, 0]], .36, P, (.02, .3, .7, .97)); m.pipe([[-6.9, 0, 1.2], [-6.9, 4.4, 1.0], [-5.2, 5.0, .4]], .32, P, (.1, .6))
    m.pipe([[-4.2, .1, 2.9], [-4.2, 1.2, 2.9], [.2, 1.2, 2.9], [.2, .1, 2.9]], .33, P, (.02, .4, .6, .97))
    m.tube([[-3.0, 1.2, 2.9], [-3.0, 2.2, 2.9]], .12, P, 7); m.on(BRASS).lathe([(-.12, .58), (.1, .62), (.16, .5)], GOLD, [-3.0, 2.8, 2.85], 2, 22)
    m.on(PLAIN).lathe([(.1, .5), (.11, .01)], H("e6e2cf"), [-3.0, 2.8, 2.86], 2, 20)
    for i in range(12): a = i / 12 * 6.28; m.box([-3.0 + .4 * math.cos(a) - .03, 2.8 + .4 * math.sin(a) - .03, 2.97], [-3.0 + .4 * math.cos(a) + .03, 2.8 + .4 * math.sin(a) + .03, 3.0], DARK)
    m.beam([-3.0, 2.8, 3.0], [-2.8, 3.1, 3.0], .06, .02, H("c0402c")); m.on(RUST)
    for c, ax in (([-5.7, 1.9, 2.9], 1), ([.9, 6.1, 0], 1)): m.wheel(c, .72, RIM * 1.1, ax, 5); m.tube([[c[0], c[1] - 1.2, c[2]], c], .12, P, 7); m.lathe([(-.5, .26), (0, .3)], P, [c[0], c[1] - .6, c[2]], 1, 10)
    for x in (-4.4, 4.4): m.box([x - .5, -.1, -1.9], [x + .5, 1.1, 1.9], DARK)
    return m.bake_ao(1.6, .6, 16)
def crates_broken():
    m = K(); crate(m, [0, .38, 0], .95, 7, .3, .25, .35); rng = np.random.default_rng(5); m.on(WOOD)
    for i in range(9): a = rng.uniform(-.5, .5); x, y = rng.uniform(-.7, .7), rng.uniform(.0, .22); d = np.array([math.cos(a), math.sin(a), 0]) * .5; c = np.array([x, y, rng.uniform(.1, .7)]); m.beam(c - d, c + d, .14, .04, mix(OAK2, OAK, rng.random()))
    return m.bake_ao(.5, .5, 14)
def chain(m, a, b, l=.95, w=.30, r=.085, col=None):
    a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); d /= L; n = max(int(L / (l * .72)), 1); s = np.array([-d[1], d[0], 0]); z = np.array([0, 0, 1.0])
    for i in range(n):
        c = a + d * L * (i + .5) / n; u = s if i % 2 else z * .9 + s * .35; p = [c + d * (l / 2 - w) * (1 if math.sin(t) > 0 else -1) + d * w * math.sin(t) + u * w * math.cos(t) for t in np.linspace(0, 2 * math.pi, 12, endpoint=False)]
        rows = []
        for j, q in enumerate(p):
            t = p[(j + 1) % 12] - p[j - 1]; t /= np.linalg.norm(t); e = np.cross(d, u); e /= np.linalg.norm(e); f = np.cross(t, e); rows.append([q + r * (math.cos(k) * e + math.sin(k) * f) for k in np.linspace(0, 6.283, 6, endpoint=False)])
        m.grid(rows, mix(STEEL * .8, RIM, .25 + .2 * (i % 3)) if col is None else col, close_u=True, close_v=True)
def hook():
    m = K().on(RUST); chain(m, [0, 0, 0], [0, -5.2, 0], .62, .19, .055); m.box([-.24, -5.7, -.2], [.24, -5.15, .2], RIM); m.riv([0, -5.42, .22], .1)
    m.tube([[0, -5.6, 0], [0, -6.0, 0]] + [[.42 * math.cos(a) - .0, -6.42 + .44 * math.sin(a), 0] for a in np.linspace(1.5, -3.6, 14)], list(np.linspace(.12, .17, 9)) + list(np.linspace(.17, .05, 7)), mix(RIM, STEEL, .3), 8); return m.bake_ao(.5, .4, 12)
def cable():
    m = K()
    for i, (dx, sag) in enumerate(((5.2, 3.6), (4.2, 2.4), (6.2, 5.2))): m.tube([[dx * t, .7 * t - sag * 4 * t * (1 - t), .1 * i] for t in np.linspace(0, 1, 18)], .09 - .012 * i, H("191b28"), 6)
    return m
def girder():
    m = K().on(RUST); m.beam([-11, 0, 0], [11, 0, 0], 1.5, .22, STEEL * .75)
    for y in (-.7, .7): m.beam([-11, y, .12], [11, y, .12], .16, .42, RIM * .8)
    for i in range(13): m.riv([-10.2 + i * 1.7, 0, .2], .24, mix(STEEL, RIM, .5))
    return m.bake_ao(.5, .4, 10)
def pipe_loop(): m = K().on(RUST); m.pipe([[-1.3, -.6, 0], [-1.3, 3, 0], [1.4, 3, 0], [1.4, .6, 0], [3.0, .6, 0]], .16, mix(RIM, STEEL, .7), (.1, .35, .6, .9)); return m
def winch():
    m = K().on(RUST); m.box([-2.5, 0, -1.2], [2.5, .7, 1.2], STEEL * .8)
    for x in np.arange(-2.2, 2.4, .55): m.riv([x, .35, 1.22], .06)
    for x in (-1.5, 1.2): m.lathe([(-.12, 1.35), (.12, 1.35), (.12, .3)], mix(RIM, STEEL, .3), [x, 2.0, 0], 0, 28); m.torus([x, 2, 0], 1.35, .13, RIM * 1.1, 0, 28, 6); m.box([x - .1, .6, -.8], [x + .1, 1.5, .8], STEEL)
    for x in (-2.0, 1.75): m.beam([x - .35, .6, .7], [x, 2.0, .7], .3, .2, RIM); m.beam([x + .35, .6, .7], [x, 2.0, .7], .3, .2, RIM)
    m.on(PLAIN)
    for i in range(15): m.torus([-1.3 + i * .17, 2, 0], .88, .095, mix(H("8a7a5c"), H("5c5144"), (i % 3) / 3), 0, 22, 6)
    m.on(BRASS).wheel([2.55, 2.05, .3], .95, GOLD, 0, 8, .08); m.wheel([2.3, 2.05, .95], .9, GOLD, 2, 8, .08); m.tube([[-2.2, 2, 0], [2.6, 2, 0]], .13, STEEL, 8)
    m.on(PLAIN)
    for i in range(7): m.torus([-3.4 + .1 * math.sin(i * 2), .12 + i * .13, .2], .75 - .05 * i, .085, H("7a6a50"), 1, 18, 5)
    return m.bake_ao(.9, .55, 14)
def ladder():
    m = K().on(RUST)
    for x in (-.4, .4): m.tube([[x, -2.4, 0], [x + .5, 2.6, 0]], .07, RIM, 6)
    for i in range(12): y = -2.2 + i * .4; m.tube([[-.4 + .1 * (y + 2.4), y, 0], [.4 + .1 * (y + 2.4), y, 0]], .045, RIM * .9, 5)
    return m
def rib():
    m = K().on(RUST); p = [[0, -8, 0], [0, -1.6, 0]] + [[4.0 - 4.0 * math.cos(a), -1.6 + 3.4 * math.sin(a), 0] for a in np.linspace(.1, 1.5, 8)]
    for a, b in zip(p[:-1], p[1:]): m.beam(a, b, .62, .3, STEEL * .62, max(2, int(np.linalg.norm(np.array(b) - a) / .6))); m.beam(np.array(a) + [0, 0, .2], np.array(b) + [0, 0, .2], .16, .3, RIM * .6)
    return m
def engine():
    m = K().on(BRASS); B, G, S = mix(GOLD, STEEL, .45), mix(GOLD2, STEEL, .4), H("5f7078")
    m.box([-5, 0, -1.6], [5, .5, 1.6], G * .8)
    for i, x in enumerate((-3.1, 0, 3.1)):
        x0 = x + .1; off = (-.25, .35, .1)[i]
        m.lathe([(5.0, 1.32), (5.0, 1.42), (5.35, 1.42), (5.35, 1.3), (7.0, 1.3), (7.0, 1.48), (7.4, 1.48), (7.5, .01)], B, [x0, 0, 0], 1, 28); m.lathe([(4.2, 1.0), (4.9, 1.05), (5.0, 1.3)], G, [x0, 0, 0], 1, 28)
        for a in np.linspace(0, 6.28, 15): m.riv([x0 + 1.44 * math.cos(a), 5.2, 1.44 * math.sin(a)], .08, B)
        m.beam([x0, 4.6, .1], [x0 + off, 1.9, .1], .55, .4, B); m.lathe([(-.4, .82), (.4, .82), (.42, .3)], B, [x0 + off, 1.75, 0], 0, 20); m.lathe([(-.42, .3), (-.4, .82)], B, [x0 + off, 1.75, 0], 0, 20)
        bx = x + 1.55; m.lathe([(-.35, .2), (-.35, 1.12), (.35, 1.12), (.35, .2)], G, [bx, 1.6, 0], 0, 24); m.box([bx - .4, .3, -1], [bx + .4, 1.5, 1], G)
        for a in np.linspace(.4, 2.8, 4): m.riv([bx + .36, 1.6 + .85 * math.sin(a), .85 * math.cos(a)], .09, B)
        for dx in (-.35, .3): m.tube([[bx + dx, 2.6, .3], [bx + dx, 3.4, .3]], .09, B, 6); m.ellipsoid([bx + dx, 3.5, .3], .17, B, 6, 8)
    m.lathe([(-.5, .2), (-.5, 1.75), (.5, 1.75), (.5, .2)], S, [5.4, 1.7, 0], 0, 30); m.torus([5.9, 1.7, 0], 1.6, .16, B, 0, 30, 6)
    for a in np.linspace(0, 6.28, 13): m.riv([5.95, 1.7 + 1.25 * math.sin(a), 1.25 * math.cos(a)], .13, B)
    m.tube([[-4.6, 1.7, 0], [14.4, 2.6, 0]], .42, S * 1.05, 14)
    for x in (7.2, 8.6, 11.4): m.lathe([(-.3, .4), (-.3, .8), (.3, .8), (.3, .4)], G, [x, 1.7 + (x + 4.6) * .047, 0], 0, 20)
    for x in (-4.6, -1.5, 1.6, 4.6): m.on(RUST).box([x - .16, 3.2, -1.5], [x + .16, 7.4, -1.1], STEEL * .7)
    return m.bake_ao(1.6, .6, 14)
def screw():
    m = K().on(BRASS); m.lathe([(-1.6, .4), (-.7, .62), (-.5, .9), (.7, .9), (.9, .6), (1.5, .42), (3.6, .4)], GOLD, ax=0, n=22)
    for i in range(4):
        a0 = i * math.pi / 2 + .55; rows = []
        for t in np.linspace(0, 1, 9):
            r = .7 + 3.2 * t; w = 1.25 * math.sin(math.pi * min(1, .18 + t * .80)) ** .8; tw = .95 - .55 * t; row = []
            for s in np.linspace(-1, 1, 7):
                y, z = r - .35 * s * s * t, s * w; x = z * math.sin(tw); z = z * math.cos(tw); row.append([x, y * math.cos(a0) - z * math.sin(a0) * .9 - s * w * .55 * math.sin(a0), y * math.sin(a0) + s * w * .8 * math.cos(a0)])
            rows.append(row)
        rows = [[[p[0] * .5 + p[2] * .35, p[1], p[2] * .4] if False else p for p in r] for r in rows]; m.grid(rows, lambda i, j, p: mix(GOLD, GOLD2, .25 + .5 * abs(j - 3) / 3))
    def tilt(p): c, s = math.cos(.95), math.sin(.95); return np.array([p[0] * c + p[2] * s, p[1], -p[0] * s + p[2] * c])     # three-quarter view, as painted
    k = K(); k.merge(m, tilt); return k.bake_ao(1.2, .5, 14)
def lantern():
    m = K().on(BRASS); m.lathe([(.42, .1), (.5, .34), (.62, .2), (.75, .06)], GOLD, n=14); m.lathe([(-.5, .1), (-.42, .3), (-.34, .3)], GOLD, n=14); m.tube([[0, .7, 0], [0, 1.6, 0]], .035, DARK, 5)
    for i in range(6): a = i / 6 * 6.28; m.tube([[.3 * math.cos(a), -.4, .3 * math.sin(a)], [.33 * math.cos(a), .45, .33 * math.sin(a)]], .025, GOLD, 4)
    m.torus([0, .02, 0], .33, .025, GOLD, 1, 14, 4); m.on(PLAIN).ellipsoid([0, .02, 0], [.22, .34, .22], H("ffcf70"), 8, 10, emit=1); return m
def valve(): m = K().on(RUST); m.pipe([[-1.8, 1.4, 0], [1.6, 1.4, 0]], .2, STEEL, (.2, .8)); m.tube([[0, 0, 0], [0, 2.1, 0]], .22, RIM, 8); m.lathe([(1.0, .42), (1.7, .42)], STEEL, n=12); m.on(BRASS).wheel([0, 2.4, .3], .62, GOLD, 2, 6); return m
def rail():
    m = K().on(RUST)
    for i in range(5): m.tube([[-1.8 + i * .9, 0, 0], [-1.8 + i * .9, 1.15, 0]], .05, RIM, 5)
    for y in (.6, 1.12): m.tube([[-1.85, y, 0], [1.85, y, 0]], .045, RIM, 5)
    m.box([-1.9, -.12, -.4], [1.9, 0, .4], STEEL * .7); return m
def white_tubes(c0=H("8d95a8"), c1=H("e8e2d4"), n=8, h=1.7, seed=3):
    m = K(); rng = np.random.default_rng(seed)
    for i in range(n):
        x, z = rng.uniform(-.8, .8), rng.uniform(-.4, .4); q = np.array([x + rng.uniform(-.3, .3) + x * .3, h * rng.uniform(.5, 1), z]); m.tube([[x, -.1, z], (np.array([x, 0, z]) + q) / 2 + [.05, 0, 0], q], [.13, .15, .19], lambda t, a: mix(c0, c1, t), 8, cap=False)
        m.torus(q, .17, .05, c1, 1, 9, 5); m.ellipsoid(q - [0, .04, 0], [.14, .03, .14], DARK * .6, 4, 8)
    return m.bake_ao(.5, .5, 12)

# ------------------------------------------------------------------ salvage
def safe():
    m = K().on(BRASS); m.box([-1, -1, -.85], [1, 1, .85], GOLD2 * 1.15); m.box([-.98, -.98, .82], [.98, .98, .92], GOLD); m.box([-.78, -.78, .9], [.78, .78, .99], mix(GOLD, H("ffd36a"), .25))
    for q in (-.92, .92): m.box([q - .09, -1.03, -.9], [q + .09, 1.03, .98], GOLD); m.box([-1.03, q - .09, -.9], [1.03, q + .09, .98], GOLD)
    m.wheel([.05, -.05, 1.12], .38, H("ffd36a"), 2, 8, .05)
    for i in range(8): a = i / 8 * 6.28 + .3; m.tube([[.05 + .38 * math.cos(a), -.05 + .38 * math.sin(a), 1.12], [.05 + .54 * math.cos(a), -.05 + .54 * math.sin(a), 1.12]], .04, H("ffd36a"), 5)
    for y in (.45, -.5): m.box([-.92, y - .1, .94], [-.62, y + .1, 1.06], GOLD2)
    for x in (-.88, .88):
        for y in np.linspace(-.88, .88, 6): m.riv([x, y, 1.0], .05, GOLD)
    return m.bake_ao(.5, .45, 14)
def helmet():
    m = K().on(BRASS); m.ellipsoid([0, .08, 0], [.46, .5, .46], GOLD, 12, 18); m.lathe([(-.55, .62), (-.46, .6), (-.36, .42), (-.3, .44)], GOLD, n=20)
    for c, ax, r in (([0, .1, .44], 2, .2), ([.42, .12, .12], 0, .15), ([-.42, .12, .12], 0, .15)): m.torus(c, r, .05, H("ffd36a"), ax, 16, 6); m.on(PLAIN).ellipsoid(c, [r if ax else .04, r, .04 if ax else r], H("16303c"), 6, 10); m.on(BRASS)
    for d in (-.08, .08): m.tube([[d, -.08, .5], [d, .28, .5]], .018, GOLD, 4); m.tube([[-.18, .1 + d, .5], [.18, .1 + d, .5]], .018, GOLD, 4)
    m.lathe([(.5, .14), (.66, .1), (.7, .01)], GOLD, n=10); return m.bake_ao(.4, .4, 12)
def bars(m, n, col):
    for i, (x, y, z) in enumerate([(-.3, 0, 0), (0, 0, .1), (.3, 0, 0), (-.15, .17, .05), (.15, .17, .05), (0, .34, .05)][:n]): m.box([x - .13, y - .25, z - .25], [x + .13, y - .08, z + .25], col * (1 - .06 * (i % 2)), taper=.03)
    return m
def gold_bars(): return bars(K().on(BRASS), 6, H("f0bb3c")).bake_ao(.3, .4, 12)
def bell(): m = K().on(BRASS); m.lathe([(-.5, .56), (-.44, .5), (-.1, .36), (.3, .3), (.42, .16), (.46, .01)], GOLD, n=22); m.torus([0, -.48, 0], .54, .05, H("ffd36a"), 1, 22, 6); m.torus([0, .56, 0], .12, .035, GOLD, 2, 10, 5); m.ellipsoid([0, -.5, 0], .11, DARK, 6, 8); return m
def ring(): m = K().on(BRASS); m.torus([0, .12, 0], .36, .12, GOLD, 2, 20, 8); m.lathe([(-.52, .6), (-.4, .56), (-.36, .3), (-.2, .2)], GOLD2 * 1.2, n=14); return m
def porcelain():
    m = K(); crate(m, [0, 0, 0], 1.25, 3, 0, 0, .12); m.on(PLAIN)
    for i, x in enumerate((-.3, .05, .35)): m.lathe([(.35, .12), (.55, .2), (.7, .17), (.82, .09), (.9, .12)], mix(H("e8f0f4"), H("3a68b8"), .15 + .3 * (i == 1)), [x, 0, .1 * i], 1, 12)
    return m.bake_ao(.4, .4, 10)
def coil(): m = K().on(BRASS); [m.torus([-.32 + i * .11, 0, 0], .45, .06, mix(H("d8703a"), H("4aa08a"), .35 * (i % 3 == 0)), 0, 18, 6) for i in range(7)]; return m
def sextant():
    m = K().on(BRASS); m.torus([0, .1, 0], .5, .05, GOLD, 2, 14, 6, 3.7, 5.7); m.beam([0, .35, 0], [-.42, -.2, 0], .06, .05, GOLD); m.beam([0, .35, 0], [.42, -.2, 0], .06, .05, GOLD); m.beam([0, .35, .06], [.12, -.36, .06], .07, .04, H("ffd36a")); m.tube([[-.35, .22, .12], [.12, .22, .12]], .07, GOLD2 * 1.3, 10); m.riv([0, .35, .08], .07, GOLD); return m
def gauge():
    m = K().on(BRASS); m.lathe([(-.15, .42), (.1, .46), (.16, .36)], GOLD, ax=2, n=20); m.on(PLAIN).lathe([(.1, .37), (.11, .01)], H("e6e2cf"), ax=2, n=18); m.beam([0, 0, .14], [.18, .2, .14], .05, .02, H("c0402c")); m.on(BRASS).tube([[0, -.4, 0], [0, -.62, 0]], .09, GOLD, 8); return m
def black_box(): m = K().on(ALLOY); m.box([-.5, -.28, -.35], [.5, .28, .35], H("e8622a")); m.box([-.52, -.06, -.37], [.52, .06, .37], H("e8e2d0")); [m.tube([[x, .28, 0], [x, .42, 0]], .04, DARK, 5) for x in (-.25, .25)]; m.tube([[-.25, .42, 0], [.25, .42, 0]], .05, DARK, 6); return m
def mail(): m = K(); m.tube([[0, -.4, 0], [0, .1, 0], [0, .35, 0], [.02, .45, 0], [.05, .62, 0]], [.36, .42, .26, .1, .2], lambda t, a: mix(H("8a7248"), H("b89a62"), t), 12); m.torus([.02, .45, 0], .13, .035, H("e8d8a8"), 1, 10, 5); m.box([-.18, -.2, .36], [.18, .06, .43], H("2a4a78")); return m
def idol():
    m = K().on(BRASS); m.lathe([(-.6, .4), (-.5, .42), (-.45, .28), (-.2, .2), (.05, .3), (.3, .32), (.45, .2)], H("e8b84a"), n=14); m.on(CRYSTAL).ellipsoid([0, .5, 0], .2, H("5af0e0"), 6, 8, emit=.7); m.on(BRASS)
    for s in (-1, 1): m.tube([[s * .28, .2, 0], [s * .55, .35, 0], [s * .5, .62, 0]], [.08, .07, .03], GOLD, 6)
    return m
def tablet():
    m = K().on(STONE); m.box([-.5, -.65, -.12], [.5, .65, .12], H("7f8c7c")); rng = np.random.default_rng(1); m.on(PLAIN)
    for r in range(6): [m.box([-.38 + i * .16, .42 - r * .17, .12], [-.38 + i * .16 + rng.uniform(.05, .13), .42 - r * .17 + .08, .15], H("3fd8c0"), emit=.35) for i in range(5) if rng.random() < .85]
    return m
def shard(m, p, d, r, col, tip, emit=.12, n=6):
    p, d = np.array(p, float), np.array(d, float); L = np.linalg.norm(d); t = d / L; u = np.cross(t, [.2, .3, 1]); u /= np.linalg.norm(u); w = np.cross(t, u); m.on(CRYSTAL)
    rows = [[p + t * L * h + (u * math.cos(a) + w * math.sin(a)) * r * k for a in np.linspace(0, 6.283, n, endpoint=False)] for h, k in ((-.1, .8), (.72, 1), (1, .04))]; m.grid(rows, lambda i, j, q: mix(col, tip, [0, .55, 1][i]) * (.8 + .25 * (j % 2)), close_v=True, emit=emit, sm=False)
def crystals(c0, c1, n=11, h=1.6, seed=1, base=H("3a3648"), emit=.15, spread=.9):
    m = K(); rng = np.random.default_rng(seed); m.on(STONE)
    if base is not None: m.ellipsoid([0, -.05, 0], [spread * .9, .3, spread * .6], base, 6, 12)
    for i in range(n): a = rng.uniform(-1, 1); x = a * spread * .7; shard(m, [x, 0, rng.uniform(-.3, .3)], [a * .7, h * rng.uniform(.45, 1) * (1 - .45 * abs(a)), rng.uniform(-.2, .5)], rng.uniform(.1, .2) * h * .55, H(c0), H(c1), emit)
    return m
def pearl(): m = K(); m.ellipsoid([0, 0, 0], .42, lambda p: mix(H("d8c8e8"), H("fff6ea"), smooth(-.3, .3, p[1])), 12, 16, emit=.25); return m
def golden_pearl(): m = K(); m.ellipsoid([0, 0, 0], .5, lambda p: mix(H("f0a83a"), H("fff0b0"), smooth(-.4, .4, p[1])), 12, 16, emit=.6); return m
def kelp_pod(): m = K(); [m.ellipsoid([math.cos(a) * .22, math.sin(a * 2) * .15, math.sin(a) * .2], [.17, .24, .17], H("d8c23a"), 7, 9, emit=.12) for a in np.linspace(0, 5.3, 5)]; m.tube([[0, -.5, 0], [0, .3, 0], [.1, .6, 0]], .05, H("6a7a22"), 5); return m
def ore(): m = K().on(STONE); m.ellipsoid([0, -.05, 0], [.5, .4, .42], H("4a4248"), 6, 9, sm=False); rng = np.random.default_rng(4); m.on(BRASS); [m.box(*(lambda c, s: (c - s, c + s))(np.array([rng.uniform(-.4, .4), rng.uniform(-.2, .32), rng.uniform(.15, .4)]), rng.uniform(.05, .12)), H("e8c24a")) for i in range(16)]; return m
def lift_bag():
    m = K(); m.lathe([(0, .16), (.25, .55), (.8, .95), (1.4, 1.05), (1.9, .85), (2.2, .4), (2.25, .01)], lambda i, j, p: H("ff8a2a") if j % 6 < 3 else H("f0e6d0"), n=18)
    for i in range(4): a = i / 4 * 6.28 + .4; m.tube([[.5 * math.cos(a), .25, .5 * math.sin(a)], [0, -.9, 0]], .03, DARK, 4)
    return m
def claw(): 
    m = K().on(RUST); m.lathe([(-.1, .2), (.12, .24), (.2, .1)], H("e8ae22"), n=12); m.ellipsoid([0, -.12, 0], .14, STEEL, 6, 8); j = {}
    for n, s in (("JawA", -1), ("JawB", 1)): k = K().on(RUST); k.tube([[0, 0, 0], [s * .34, -.18, 0], [s * .36, -.48, 0], [s * .12, -.72, 0]], [.075, .08, .07, .03], H("8a96a4"), 7); k.riv([s * .34, -.18, .06], .07); j[n] = k
    return {"Body": m, **j}

# ------------------------------------------------------------------ the Albatross (flying boat)
CREAM, NAVY, REDP = H("d9d6c4"), H("2c4f78"), H("c8452f")
def fuselage(front=True):
    m = K().on(ALLOY); rng = np.random.default_rng(3 + front); L = 13.0 if front else 11.0; n = 28; N = 30; rows = []
    for i in range(N + 1):
        t = i / N; x = L * t; k = (math.sin(min(1, t * 1.15 + .05) * math.pi / 2)) ** .55 if front else 1 - .72 * t ** 1.3; row = []
        for a in np.linspace(0, 2 * math.pi, n, endpoint=False):
            y, z = math.sin(a), math.cos(a); y = y * 1.65 * k + (0 if y > 0 else -.35 * k); row.append([x, y + (1.2 * t * t if not front else 0) + 1.9, z * 1.45 * k])
        rows.append(row)
    ids = [[m.vert(p) for p in r] for r in rows]
    for i in range(N):
        x = rows[i][0][0]
        for j in range(n):
            a = 2 * math.pi * (j + .5) / n; tear = (x > L - 2.2 - 1.3 * math.sin(a * 5) - .8 * math.sin(a * 11 + 1)) if front else (x < 1.6 + 1.2 * math.sin(a * 4 + 1) + .7 * math.sin(a * 9))
            hatch = front and 5.4 < x < 7.6 and -.5 < math.sin(a) < .55 and math.cos(a) > 0
            if tear or hatch: continue
            s = math.sin(a); c = NAVY if s < -.35 else (REDP if -.35 < s < -.18 else CREAM); m.face([ids[i][j], ids[i + 1][j], ids[i + 1][(j + 1) % n], ids[i][(j + 1) % n]], c * rng.uniform(.9, 1.04))
    for q in np.arange(1.5, L - 1.5, 1.4):                 # hoops show through every hole
        t = q / L; k = (math.sin(min(1, t * 1.15 + .05) * math.pi / 2)) ** .55 if front else 1 - .72 * t ** 1.3; m.on(RUST).tube([[q, 1.9 + (1.2 * t * t if not front else 0) + 1.55 * k * math.sin(a), 1.36 * k * math.cos(a)] for a in np.linspace(0, 6.28, 20)], .07, STEEL * .8, 5)
    for i in range(6 if front else 5):
        x = (2.9 if front else 3.0) + i * 1.25
        if front and 5.0 < x < 8.0: continue
        t = x / L; k = (math.sin(min(1, t * 1.15 + .05) * math.pi / 2)) ** .55 if front else 1 - .72 * t ** 1.3; c = [x, 2.4 + (1.2 * t * t if not front else 0), 1.36 * k]; m.on(ALLOY).torus(c, .33, .06, NAVY, 2, 14, 5); m.on(PLAIN).ellipsoid(c, [.3, .3, .05], H("12303c"), 5, 10)
    if front:
        m.on(PLAIN).ellipsoid([2.1, 3.25, 0], [1.25, .85, .95], H("1c4a58"), 8, 14); m.on(ALLOY)
        for x in (1.3, 2.1, 2.9): m.tube([[x, 3.2 + .87 * math.sin(a), .98 * math.cos(a) * (1 if x == 2.1 else .78)] for a in np.linspace(0, math.pi, 10)], .06, CREAM, 5)
        m.box([4.4, 3.4, -5], [8.2, 3.75, 1.0], CREAM * .95); m.tube([[5.2, 1.6, .9], [5.8, 3.4, .8]], .1, NAVY, 6)
    else:
        m.on(ALLOY).beam([L - 2.6, 4.2, 0], [L + .3, 8.0, 0], 2.5, .28, CREAM); m.beam([L - 1.3, 5.9, .16], [L - .2, 7.35, .16], 2.3, .04, REDP); m.box([L - 2.0, 4.0, -3.4], [L - .3, 4.25, 3.0], CREAM * .9)
    return m.bake_ao(1.2, .55, 14)
def wing():
    m = K().on(ALLOY); rows = [[[x, (.32 * math.sin(math.pi * min(1, max(0, (s + 1) / 2)) ** .7) if s > -1 else 0) * k + .05 * x * .2, s * 1.9 * k] for s in np.linspace(-1, 1, 9)] for x, k in zip(np.linspace(0, 13, 14), np.linspace(1, .62, 14))]
    m.grid(rows, lambda i, j, p: REDP if i in (10, 11) else CREAM * (.92 + .06 * (i % 2))); m.grid([[[p[0], -p[1] * .3 - .05, p[2]] for p in r] for r in rows], CREAM * .7)
    for x in (3.0, 7.4): radial(m, [x, .35, 2.3])
    for i in range(5): m.on(RUST).beam([-.2 - .5 * (i % 2), .1, -1.4 + i * .7], [.8, .1, -1.4 + i * .7], .12, .1, STEEL)
    k = K(); k.merge(m, lambda p: np.array([p[0], p[1] * .45 + p[2] * .42 * -1 + .9, p[2] * .75])); return k.bake_ao(.9, .45, 12)
def radial(m, c):
    m.on(ALLOY).lathe([(-2.2, .3), (-1.6, .72), (0, .8), (.35, .62)], CREAM * .95, c, 2, 18); m.on(RUST)
    for i in range(9): a = i / 9 * 6.28; m.tube([np.array(c) + [.2 * math.cos(a), .2 * math.sin(a), .3], np.array(c) + [.62 * math.cos(a), .62 * math.sin(a), .3]], .13, STEEL, 7)
    m.on(BRASS).ellipsoid(np.array(c) + [0, 0, .55], [.2, .2, .3], GOLD, 6, 10)
    for i in range(3): a = i / 3 * 6.28 + .5; b = 1.0 + .75 * (i != 1); d = np.array([math.cos(a), math.sin(a), 0]); m.on(ALLOY).beam(np.array(c) + d * .15 + [0, 0, .6], np.array(c) + d * b + [0, 0, .6 + .3 * (i == 1)], .24, .06, DARK if i else mix(DARK, REDP, .3))
def prop_engine(): m = K(); radial(m, [0, .8, 0]); return m.bake_ao(.6, .5, 12)

# ------------------------------------------------------------------ the Observatory
ST, ST2, TEAL = H("7f8576"), H("596459"), H("3fd8c0")
def column(broken=False):
    m = K().on(STONE); h = 3.6 if broken else 8.0; m.box([-1.1, 0, -1.1], [1.1, .5, 1.1], ST); m.lathe([(.5, 1.0), (.75, .95), (.95, .74)], ST, n=20)
    prof = [(y, .74 - .012 * y) for y in np.linspace(.95, h, 9)]; m.lathe(prof, lambda i, j, p: ST * (1.06 if j % 2 else .78), n=24)
    if broken: m.lathe([(h, .7), (h + .25, .4), (h + .1, .01)], ST2, n=12); [m.lathe([(-.7, .01), (-.7, .72), (.7, .7), (.7, .01)], ST * .95, [2.3 + i * 1.6, .66, .6 * i], 0, 18) for i in range(2)]
    else: m.lathe([(h, .66), (h + .3, .95), (h + .5, 1.0)], ST, n=20); m.box([-1.2, h + .5, -1.2], [1.2, h + 1.0, 1.2], ST)
    return m.bake_ao(.9, .5, 12)
def arch():
    m = K().on(STONE); rng = np.random.default_rng(2)
    for s in (-1, 1): [m.box([s * 2.6 - .75, i * 1.0, -.8], [s * 2.6 + .75, i * 1.0 + .96, .8], ST * rng.uniform(.82, 1.08)) for i in range(5)]; m.box([s * 2.6 - .95, 5.0, -.95], [s * 2.6 + .95, 5.35, .95], ST)
    for i in range(9):
        a, b = math.pi * i / 9 + .015, math.pi * (i + 1) / 9 - .015; q = [[r * math.cos(t), 5.35 + r * math.sin(t)] for r, t in ((1.85, a), (3.35, a), (3.35, b), (1.85, b))]; f = [m.vert([*p, .8]) for p in q]; g = [m.vert([*p, -.8]) for p in q]; c = ST * rng.uniform(.85, 1.1); m.face(f, c, False); m.face(g[::-1], c, False); [m.face([f[k], g[k], g[(k + 1) % 4], f[(k + 1) % 4]], c * .9, False) for k in range(4)]
    m.on(BRASS).lathe([(0, .5), (.12, .42), (.16, .01)], GOLD, [0, 7.95, .8], 2, 14); return m.bake_ao(.9, .5, 12)
def vault_door():
    """Iris door seen face on: eight stone blades with carved waves, three resonator locks."""
    f = K().on(STONE); f.lathe([(-.7, 4.5), (.5, 4.5), (.62, 5.3), (-.7, 5.4)], ST, ax=2, n=40, sm=False)
    for i in range(16): a = i / 16 * 6.283; f.on(BRASS).riv([4.9 * math.cos(a), 4.9 * math.sin(a), .62], .2, GOLD)
    f.on(BRASS).torus([0, 0, .55], 4.45, .14, GOLD, 2, 44, 6); out = {"Frame": f}
    for i in range(8):
        k = K().on(STONE); a0 = i / 8 * 6.283; A = [a0 + t * 6.283 / 8 for t in np.linspace(0, 1, 6)]; rows = [[[r * math.cos(a + (1 - r / 4.4) * .55), r * math.sin(a + (1 - r / 4.4) * .55), .28 + .05 * math.sin(r * 5)] for a in A] for r in np.linspace(.35, 4.42, 10)]
        k.grid(rows, lambda u, v, p: ST * (1.08 if u % 2 else .84) * (.86 if v in (0, 5) else 1)); k.on(PLAIN)
        for r in (1.7, 2.6, 3.5): k.tube([[(r + .16 * math.sin(t * 18)) * math.cos(a0 + .06 + t * .66 + (1 - r / 4.4) * .55), (r + .16 * math.sin(t * 18)) * math.sin(a0 + .06 + t * .66 + (1 - r / 4.4) * .55), .37] for t in np.linspace(0, 1, 12)], .045, TEAL * .55, 4, emit=.1)
        out[f"Blade{i}"] = k
    c = K().on(BRASS); c.lathe([(.2, .9), (.6, .8), (.7, .01)], GOLD, ax=2, n=20); out["Hub"] = c; return out
def resonator(): 
    m = K().on(STONE); m.box([-.8, 0, -.8], [.8, .5, .8], ST); m.lathe([(.5, .55), (1.6, .42), (1.8, .6)], ST, n=8, sm=False); m.on(BRASS); [m.tube([[.5 * math.cos(a), 1.8, .5 * math.sin(a)], [.75 * math.cos(a), 2.5, .75 * math.sin(a)], [.35 * math.cos(a), 3.2, .35 * math.sin(a)]], .06, GOLD, 5) for a in np.linspace(0, 6.28, 4)[:3]]
    g = K().on(CRYSTAL); shard(g, [0, 1.9, 0], [0, 1.2, 0], .32, TEAL * .7, TEAL, .9); return {"Body": m.bake_ao(.6, .5, 12), "Glow": g}
def gear():
    m = K().on(BRASS); R = 2.4; m.lathe([(-.2, .5), (-.2, R), (.2, R), (.2, .5)], mix(GOLD, STEEL, .3), ax=2, n=36, sm=False)
    for i in range(16): a = i / 16 * 6.283; d = np.array([math.cos(a), math.sin(a), 0]); m.beam(d * (R - .1), d * (R + .42), .44, .38, GOLD * .9)
    for i in range(5): a = i / 5 * 6.283; d = np.array([math.cos(a), math.sin(a), 0]); m.on(PLAIN).ellipsoid(d * 1.5 + [0, 0, .18], [.42, .42, .06], DARK * .5, 4, 12); m.on(BRASS)
    m.torus([0, 0, .2], .7, .12, GOLD, 2, 20, 6); m.torus([0, 0, .2], 2.2, .07, GOLD, 2, 32, 5); return m.bake_ao(.6, .4, 10)
def statue():
    m = K().on(STONE); m.box([-1.5, 0, -1.2], [1.5, 1.0, 1.2], ST2); m.lathe([(1.0, 1.15), (2.6, .75), (4.2, .85), (5.0, .5), (5.3, .34)], lambda i, j, p: ST * (1.05 if j % 3 else .8), n=18); m.ellipsoid([0, 5.95, 0], [.55, .72, .6], ST, 9, 12)
    for s in (-1, 1): m.tube([[s * .8, 4.4, .1], [s * 1.35, 3.4, .5], [s * .5, 3.0, 1.0]], [.3, .24, .2], ST * .95, 8)
    m.on(BRASS).torus([0, 3.1, 1.15], .62, .09, GOLD, 2, 18, 6); m.on(PLAIN).ellipsoid([0, 3.1, 1.15], .3, TEAL, 6, 8, emit=.5); return m.bake_ao(.9, .5, 12)

# ------------------------------------------------------------------ caverns
def drip(seed, L=4.0, r=.75, up=False, c0=H("8f8c76"), c1=H("d8d2b4")):
    m = K().on(STONE); rng = np.random.default_rng(seed); s = 1 if up else -1
    for x, k in [(0, 1)] + [(rng.uniform(-1.3, 1.3), rng.uniform(.25, .65)) for _ in range(5)]:
        z = 0 if k == 1 else rng.uniform(-.6, .6); n = 9; m.tube([[x + .05 * math.sin(i * 2 + x), s * L * k * i / n - s * .3, z] for i in range(n + 1)], [r * k ** .6 * ((1 - i / n) ** (.9 if not up else .6)) * (1 + .12 * math.sin(i * 2.3)) + .03 for i in range(n + 1)], lambda t, a: mix(c0, c1, smooth(0, .9, t) * .7 + .2 * math.sin(a * 3)), 10)
    return m.bake_ao(.7, .45, 12)
def flowstone():
    m = K().on(STONE)
    for i in range(5): R = 2.6 - i * .45; m.lathe([(i * .62 - .3, R), (i * .62 + .22, R * 1.03), (i * .62 + .38, R * .9), (i * .62 + .34, .01)], lambda u, j, p: mix(H("8f8c76"), H("e2dabc"), .3 + .3 * math.sin(j * 1.9) + .2 * (u > 1)), [.12 * i, 0, 0], 1, 26)
    k = K(); k.merge(m, lambda p: p * [1, 1, .6]); return k.bake_ao(.7, .5, 12)

# ------------------------------------------------------------------ volcano
BAS, LAVA, LAVA2 = H("2c2f3e"), H("ff6a1a"), H("ffd060")
def pillow(seed=1):
    m = K(); rng = np.random.default_rng(seed)
    for i in range(9):
        c = [rng.uniform(-1.8, 1.8), rng.uniform(.0, .55), rng.uniform(-.7, .9)]; r = rng.uniform(.5, .95); m.on(PLAIN).ellipsoid(c, [r * 1.15, r * .68, r * .9], LAVA, 7, 10, emit=1); m.on(STONE); u = rng.uniform(0, 6)
        for q in range(3): m.ellipsoid(np.array(c) + [math.cos(u + q * 2.1) * r * .28, .05 + .03 * q, math.sin(u + q * 2.1) * r * .24], [r * .95, r * .66, r * .75], BAS * rng.uniform(.8, 1.3), 7, 10, sm=False)
    return m
def basalt(seed=1):
    m = K().on(STONE); rng = np.random.default_rng(seed)
    for i in range(-4, 5):
        for j in range(-1, 2): h = (3.6 - .55 * abs(i) - .5 * j) * rng.uniform(.75, 1.15); m.lathe([(-.4, .47), (h, .47), (h + .02, .01)], lambda u, k, p: BAS * (1.25 if u == 1 else .75 + .12 * (k % 3)), [i * .82 + .41 * (j % 2), 0, j * .72], 1, 6, False)
    return m.bake_ao(.6, .5, 10)
def smoker():
    m = K().on(STONE); rng = np.random.default_rng(8)
    for x, h in ((0, 5.2), (-1.0, 3.2), (1.1, 2.4)):
        n = 12; m.tube([[x + .14 * math.sin(i * 1.3 + x), h * i / n - .2, .1 * math.cos(i)] for i in range(n + 1)], [(.85 - .5 * i / n) * (h / 5.2) ** .5 * rng.uniform(.8, 1.25) for i in range(n + 1)], lambda t, a: mix(H("4a3c38"), H("b08a4a"), smooth(.55, 1, t) * .6 + .15 * math.sin(a * 2)), 10, cap=False); m.on(PLAIN).ellipsoid([x + .14 * math.sin(n * 1.3 + x), h - .22, 0], [.22, .1, .2], LAVA2, 5, 8, emit=1); m.on(STONE)
    return m.bake_ao(.8, .5, 10)
def lava_fall():
    m = K(); rng = np.random.default_rng(5)
    for i in range(7): x = -1.6 + i * .52; m.tube([[x + .3 * math.sin(t * 5 + i), -6 * t, .15 * math.sin(i * 2)] for t in np.linspace(0, 1, 10)], [.34 * (1 - .5 * t) * rng.uniform(.8, 1.2) for t in np.linspace(0, 1, 10)], lambda t, a: mix(LAVA2, LAVA, smooth(0, .8, t + .2 * math.sin(a * 2))), 7, emit=1)
    return m

# ------------------------------------------------------------------ living giants
def giant_clam():
    """Purple giant clam (reference garden): fluted valves on a hinge at the back, blue-lit mantle."""
    def valve(up):
        k = K(); s = 1 if up else -1; rows = []
        for t in np.linspace(0, 1, 10):
            row = []
            for u in np.linspace(-1, 1, 41):
                f = .5 + .5 * math.cos(u * math.pi * 5); a = u * 1.45; R = 2.3 * (.12 + .88 * t); w = .30 * f * t * t; row.append([math.sin(a) * R * 1.12, s * (1.02 * math.sin(math.pi * t ** .8 * .82) * math.cos(a * .5) + (f - .45) * .55 * t ** 5), math.cos(a) * (R + w)])
            rows.append(row)
        k.grid(rows, lambda i, j, p: mix(mix(H("5a3a78"), H("a878c8"), .5 + .5 * math.cos((j / 20 - 1) * math.pi * 5)), H("e8d8e8"), (i / 9) ** 6)); k.grid([[[p[0] * .97, p[1] - s * .07, p[2] * .97] for p in r] for r in rows], lambda i, j, p: mix(H("d8c8e8"), H("f0e8f8"), i / 9)); return k
    g = K(); rows = []
    for t in np.linspace(0, 1, 7): rows.append([[math.sin(u * 1.4) * 2.35 * (.45 + .55 * t), .16 * t + .14 * math.sin(u * 22 + t * 3) * t, math.cos(u * 1.4) * 2.2 * (.45 + .6 * t)] for u in np.linspace(-1, 1, 34)])
    g.grid(rows, lambda i, j, p: mix(mix(H("1c4ab8"), H("38c8f0"), .5 + .5 * math.sin(j * 1.9 + i * 2.3)), H("b06af0"), .5 * (i / 6) ** 3), emit=.45)
    return {"Lower": valve(False), "Upper": valve(True), "Mantle": g}
def pearl_shell(): d = giant_clam(); return d
def kelp(seed, H0=13.0, n=4):
    m = K(); rng = np.random.default_rng(seed); m.sway = lambda p: min(1, max(0, p[1] / H0)); m.mid = rng.uniform(0, 6)
    C0, C1, C2 = H("2c5a1c"), H("8a9a1e"), H("e8d238")
    for s in range(n):
        x0, z0, h, ph = rng.uniform(-1.1, 1.1), rng.uniform(-.7, .7), H0 * rng.uniform(.72, 1), rng.uniform(0, 6); f = lambda y: np.array([x0 + .45 * math.sin(y * .42 + ph) + .03 * y * (x0), y, z0 + .3 * math.cos(y * .35 + ph)])
        m.tube([f(y) for y in np.linspace(-.3, h, 20)], np.linspace(.1, .045, 20), C0 * 1.2, 5); y = 1.0
        while y < h:
            k = y / h; p = f(y); d = 1 if rng.random() < .5 else -1; L, w = rng.uniform(1.3, 2.2) * (1.05 - .3 * k), rng.uniform(.17, .27); up = rng.uniform(.1, .75); c = mix(mix(C0, C1, smooth(0, .5, k + rng.uniform(-.2, .2))), C2, smooth(.45, 1, k + rng.uniform(-.25, .2))); rows = []
            for t in np.linspace(0, 1, 7): q = p + np.array([d * L * t, L * (up * t - .55 * t * t), .3 * math.sin(t * 5 + y)]); e = w * math.sin(math.pi * (t * .86 + .1)) ** .8; r = .07 * math.sin(t * 14); rows.append([q + [0, e, r], q + [0, 0, -.05], q + [0, -e, -r]])
            m.grid(rows, lambda i, j, p, c=c: c * (1.12 if j == 0 else (.8 if j == 1 else .95)), emit=.06 * k); m.ellipsoid(p + [d * .1, .02, 0], [.11, .15, .11], C2 * .9, 5, 6); y += rng.uniform(.34, .6)
    return m
def starfish(): m = K(); m.ellipsoid([0, .08, 0], [.22, .12, .22], H("e87a34"), 6, 10); [m.tube([[0, .08, 0], [.4 * math.cos(a), .1, .4 * math.sin(a)], [.75 * math.cos(a + .15), .04, .75 * math.sin(a + .15)]], [.2, .14, .04], lambda t, u: mix(H("d85a24"), H("ffb868"), t), 7) for a in np.arange(5) * 1.2566]; return m
def urchin(): m = K(); m.ellipsoid([0, .25, 0], .28, H("2c1a3c"), 6, 9); rng = np.random.default_rng(1); [m.tube([[0, .25, 0], np.array([0, .25, 0]) + rnd_dir(rng, .1) * .75], [.035, .006], lambda t, a: mix(H("3a2450"), H("9a6ac8"), t), 3) for _ in range(46)]; return m
def coral_tree(seed, base, tip, dark, Ht=9.0):
    """The great branching trees of the coral garden."""
    m = K(); rng = np.random.default_rng(seed); m.sway = lambda p: .35 * min(1, max(0, p[1] / Ht)) ** 2; B, T, D = H(base), H(tip), H(dark)
    def grow(p, a, L, r, lv, z):
        n = 6; pts = [np.array(p, float)]; ang = a
        for i in range(n): ang += rng.normal(0, .13) + (math.pi / 2 - ang) * .05; pts.append(pts[-1] + np.array([math.cos(ang), math.sin(ang), z * .4]) * L / n)
        rad = [r * (1 - .3 * i / n) * rng.uniform(.93, 1.12) for i in range(n + 1)]; h = pts[0][1] / Ht
        m.tube(pts, rad, lambda t, u: mix(mix(D, B, smooth(-.1, .45, h + t * .15 + .1 * math.sin(u))), T, smooth(.45, 1, t) * .9 if lv == 0 else .12 * (math.sin(u * 2 + t * 9) > .6)), 8 if lv > 3 else (6 if lv > 1 else 5))
        if lv == 0: return
        if lv <= 3:
            for s in (-1, 1): 
                if rng.random() < .7: grow(pts[rng.integers(2, n)], ang + s * rng.uniform(.7, 1.2), L * .4, r * .42, 0 if lv < 3 else 1, rng.uniform(-1, 1))
        for s in (-1, 1): grow(pts[-1], ang + s * rng.uniform(.32, .68), L * rng.uniform(.66, .86), r * .68, lv - 1, rng.uniform(-1, 1))
    grow([0, -.4, 0], 1.55, Ht * .32, Ht * .068, 5, 0)
    for s in (-1, 1): grow([s * .3, .4, .2], math.pi / 2 - s * .95, Ht * .2, Ht * .032, 3, .5)
    return m.bake_ao(.9, .45, 8)
def orb_tree(seed=1):
    """Lumen garden: violet vines carrying glass orbs, each with its own small coral."""
    m, g = K(), K(); rng = np.random.default_rng(seed)
    for k in (m, g): k.sway = lambda p: .4 * min(1, max(0, p[1] / 9)) ** 2
    m.tube([[.5 * math.sin(t * 3), 9.0 * t - .3, .3 * math.cos(t * 4)] for t in np.linspace(0, 1, 16)], np.linspace(.42, .13, 16), lambda t, a: mix(H("3a2c68"), H("8a6ac8"), t * .7 + .2 * math.sin(a * 3 + t * 20)), 9)
    for i in range(7):
        t = .28 + .11 * i; s = 1 if i % 2 else -1; p = np.array([.5 * math.sin(t * 3), 9 * t - .3, 0]); q = p + [s * rng.uniform(1.4, 2.6), rng.uniform(.5, 1.2), rng.uniform(-.3, .8)]; R = rng.uniform(.5, .95); c = q - [0, R + .35, 0]
        m.tube([p, (p + q) / 2 + [0, .5, 0], q, q - [0, .35, 0]], [.12, .1, .07, .05], H("7a5ab8"), 6); m.torus(c + [0, R * .92, 0], R * .3, .05, H("c8a0f0"), 1, 10, 5)
        for b in range(9): a = rng.uniform(.5, 2.7); L = R * rng.uniform(.5, 1.1); m.tube([c - [0, R * .75, 0], c + [math.cos(a) * L * .5, -R * .75 + math.sin(a) * L * .6, 0], c + [math.cos(a) * L * .8, -R * .75 + math.sin(a) * L, rng.uniform(-.2, .2)]], [.07, .05, .04], lambda t, u: mix(H("b03a88"), H("ffb0d8"), t), 5, emit=.5)
        m.ellipsoid(c - [0, R * .78, 0], [R * .55, .12, R * .5], H("5a4a90"), 5, 9); g.ellipsoid(c, R, H("8ae0ff"), 12, 16)
    return {"Tree": m, "Glass": g}
def shelf_fungi():
    m = K()
    for i, (x, y, r) in enumerate(((0, 0, 1.5), (.5, .8, 1.2), (-.4, 1.5, .95), (.2, 2.1, .65))): m.lathe([(.18, .01), (.16, r * .6), (.02, r), (-.1, r * .92), (-.2, r * .3)], lambda u, j, p: [H("b88af0"), H("8a5ad0"), H("ffe0a8"), H("5a3a98"), H("3a2a70")][u], [x, y, 0], 1, 22); m.grid([[[x + r * 1.0 * math.cos(a), y - .02 - h, r * math.sin(a)] for a in np.linspace(0, 6.28, 22)] for h in (0, .07)], H("ffd890"), emit=.8)
    return m
def beads():
    m = K(); rng = np.random.default_rng(3); m.sway = lambda p: min(1, max(0, -p[1] / 6))
    for i in range(7):
        x, L = -1.5 + i * .5, rng.uniform(2.5, 6.0); m.tube([[x + .1 * math.sin(t * 6 + i), -L * t, .1 * i % .3] for t in np.linspace(0, 1, 9)], .03, H("6a5a98"), 4); [m.ellipsoid([x + .1 * math.sin(t * 6 + i), -L * t, .1 * i % .3], .09 + .07 * t, H("ffc85a"), 5, 7, emit=.9) for t in np.linspace(.25, 1, 6)]
    return m
def glow_fern(c0="1c5a90", c1="6af0ff", seed=1):
    m = K(); rng = np.random.default_rng(seed); m.sway = lambda p: min(1, max(0, p[1] / 2.2))
    for i in range(11):
        a = math.pi * (.12 + .76 * i / 10); L = rng.uniform(1.2, 2.2); pts = [np.array([math.cos(a) * L * t, math.sin(a) * L * t - .3 * t * t * abs(math.cos(a)), rng.uniform(-.1, .1)]) for t in np.linspace(0, 1, 8)]; m.tube(pts, np.linspace(.05, .015, 8), lambda t, u: mix(H(c0), H(c1), t), 4, emit=.25)
        for p in pts[2:]: m.ellipsoid(p, .07, H(c1), 4, 6, emit=.9)
    return m
def tubeworm(): m = white_tubes(H("b8a890"), H("efe6d0"), 11, 2.2, 5); rng = np.random.default_rng(5); return m if False else _plume(m, rng)
def _plume(m, rng):
    k = K()
    for i in range(9):
        x, z, h = rng.uniform(-1, 1), rng.uniform(-.4, .4), rng.uniform(1.2, 2.4); q = np.array([x * 1.25, h, z]); k.tube([[x, -.1, z], [x * 1.1, h * .5, z], q], [.11, .12, .13], lambda t, a: mix(H("b8a890"), H("efe6d0"), t), 8); k.ellipsoid(q + [0, .26, 0], [.2, .36, .2], H("e0282c"), 7, 9, emit=.08)
    return k.bake_ao(.5, .4, 10)


C = lambda fn, *a, **k: (lambda: fn(*a, **k))
def one_crate(): m = K(); crate(m, [0, .5, 0], 1.0, 1); return m.bake_ao(.35, .4, 12)
def hydrophone():
    m = K().on(ALLOY); m.lathe([(-.62, .02), (-.6, .26), (-.1, .30), (.0, .34), (.1, .30), (.5, .26), (.62, .10)], H("e0a030"), n=18); m.torus([0, .0, 0], .35, .05, DARK, 1, 18, 6)
    for k in range(3): m.ellipsoid([.27 * math.cos(k * 1.3 - .4), -.3 + k * .24, .27 * math.sin(k * 1.3 + .6)], [.11, .11, .05], H("c8b4dc"), 5, 8)      # sucker scars
    m.on(RUST).tube([[0, .6, 0], [.2, .95, .05], [.55, 1.0, 0], [.8, .8, .05]], .05, DARK, 6); return m
def sucker_ring(): m = K(); m.torus([0, 0, 0], .40, .13, H("e8d8ee"), 2, 22, 8); [m.tube([[.30 * math.cos(a), .30 * math.sin(a), .02], [.16 * math.cos(a), .16 * math.sin(a), .1]], [.06, .01], H("fff4e0"), 5) for a in np.linspace(0, 2 * math.pi, 14, endpoint=False)]; m.ellipsoid([.34, -.36, 0], [.2, .14, .12], H("a83a4a"), 6, 9); return m
def recorder():
    m = K().on(BRASS); m.box([-.55, -.34, -.32], [.55, .34, .32], H("6a4a2c")); m.box([-.6, .28, -.36], [.6, .38, .36], GOLD)
    for x in (-.26, .26): m.torus([x, .02, .34], .17, .045, GOLD, 2, 16, 6); m.ellipsoid([x, .02, .34], [.06, .06, .05], H("e8e2d0"), 5, 8)
    m.tube([[-.4, .38, 0], [-.3, .58, 0], [.3, .58, 0], [.4, .38, 0]], .05, DARK, 6); return m
JOBS = {"loot_hydrophone": hydrophone, "loot_sucker_ring": sucker_ring, "loot_recorder": recorder, "wreck_boiler": boiler, "wreck_crate": one_crate, "wreck_crate_broken": crates_broken, "wreck_chain": lambda: (lambda m: (chain(m, [0, 0, 0], [0, -13.5, 0], 1.05, .32, .095), m)[1])(K().on(RUST)), "wreck_hook": hook, "wreck_cable_a": cable, "wreck_girder": girder,
        "wreck_pipe_loop": pipe_loop, "wreck_winch": winch, "wreck_ladder": ladder, "wreck_rib": rib, "wreck_engine": engine, "wreck_screw": screw, "wreck_lantern": lantern, "wreck_valve": valve, "wreck_rail": rail, "wreck_tubes": white_tubes,
        "loot_safe": safe, "loot_diving_helmet": helmet, "loot_gold_bars": gold_bars, "loot_ship_bell": bell, "loot_ring_bolt": ring, "loot_crate_porcelain": porcelain, "loot_copper_coil": coil, "loot_sextant": sextant, "loot_pressure_gauge": gauge, "loot_black_box": black_box, "loot_mail": mail, "loot_idol": idol, "loot_tablet": tablet,
        "loot_pearl": pearl, "loot_golden_pearl": golden_pearl, "loot_kelp_pod": kelp_pod, "loot_ore": ore, "loot_amethyst": C(crystals, "6a2ac0", "e0a8ff", 7, .8, 3, None, .25, .4), "loot_obsidian": C(crystals, "14141f", "5a5a88", 6, .75, 4, None, .02, .4), "loot_lumen": C(crystals, "2060d0", "a0ffff", 7, .85, 6, None, .7, .4), "loot_sulphur": C(crystals, "c89a18", "fff07a", 9, .6, 7, None, .1, .45),
        "lift_bag": lift_bag, "claw": claw,
        "plane_front": fuselage, "plane_tail": C(fuselage, False), "plane_wing": wing, "plane_engine": prop_engine,
        "ruin_column": column, "ruin_column_broken": C(column, True), "ruin_arch": arch, "ruin_vault": vault_door, "ruin_resonator": resonator, "ruin_gear": gear, "ruin_statue": statue,
        "cave_stalactite_a": C(drip, 1), "cave_stalactite_b": C(drip, 2, 6.0, .9), "cave_stalagmite_a": C(drip, 3, 2.6, .8, True), "cave_stalagmite_b": C(drip, 4, 4.4, 1.0, True), "cave_flowstone": flowstone, "crystal_amethyst": C(crystals, "5a22a8", "d89aff", 16, 2.4, 5), "crystal_violet": C(crystals, "4a2a98", "b07aff", 13, 2.8, 9, H("22222e"), .3),
        "lava_pillow_a": pillow, "lava_pillow_b": C(pillow, 6), "lava_basalt_a": basalt, "lava_basalt_b": C(basalt, 4), "lava_smoker": smoker, "lava_fall": lava_fall, "tubeworm": _plume and (lambda: _plume(None, np.random.default_rng(5))),
        "giant_clam": giant_clam, "kelp_a": C(kelp, 1), "kelp_b": C(kelp, 2, 11.0, 3), "kelp_c": C(kelp, 3, 7.0, 4), "starfish": starfish, "urchin": urchin,
        "tree_red": C(coral_tree, 1, "d8432c", "ffb27a", "6a1a30"), "tree_orange": C(coral_tree, 5, "e8742c", "ffd890", "7a2c24", 7.5), "tree_rose": C(coral_tree, 9, "d8407a", "ffc0d8", "5a1a4a", 6.0),
        "orb_tree_a": orb_tree, "orb_tree_b": C(orb_tree, 7), "lumen_shelf": shelf_fungi, "lumen_beads": beads, "lumen_fern_a": glow_fern, "lumen_fern_b": C(glow_fern, "6a2a90", "ffa0f0", 4)}
if __name__ == "__main__":
    want = [a for a in sys.argv[1:] if not a.startswith("%")]; part = [a[1:] for a in sys.argv[1:] if a.startswith("%")]
    names = [k for k in JOBS if not want or any(k.startswith(w) for w in want)]
    if part: i, n = map(int, part[0].split("/")); names = names[i::n]
    for k in names: r = JOBS[k](); export(k, r if isinstance(r, dict) else {k: r})
