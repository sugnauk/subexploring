"""The aquarium hall: wall bays, lamps, furniture and the people in it. Units are metres, floor at y = 0, wall face at z = 0.
People: UV.x limb (1 leg, 2 leg, 3 arm, 4 arm), UV.y how far down the limb. Shader: game/shaders/hall.gdshader"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
H = hexc; NAVY, NAVY2, NAVY3, EDGE, PIPE = H("173b5c"), H("102c48"), H("0b2138"), H("2a5578"), H("33557a")
T0, T1 = 1.62, 12.42          # bottom and top of every tank


def rail(m, pts, w, d, col, z=0.0):
    """Moulding along a closed outline: outer lip, face, inner reveal."""
    n = len(pts); P = np.array(pts, float); c = P.mean(0); N = []
    for i in range(n):
        t = P[(i + 1) % n] - P[i - 1]; t /= np.linalg.norm(t); q = np.array([t[1], -t[0]]); N.append(q if q @ (P[i] - c) > 0 else -q)
    N = np.array(N); prof = [(w, 0), (w, d * .7), (w * .8, d), (w * .15, d), (0, d * .6), (0, -.1)]; cs = [.55, .9, 1.25, 1.0, .5, .3]
    m.grid([[[*(P[i] + N[i] * o), z + h] for o, h in prof] for i in range(n)], lambda i, j, p: np.clip(np.asarray(col) * cs[j] * (1.15 if N[i % n][1] > .5 else (.8 if N[i % n][1] < -.5 else 1)), 0, 1), close_u=True, sm=False)


def outline(x0, x1, y0, y1, r=.62, k=7):
    out = []
    for cx, cy, a in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)):
        out += [(cx + r * math.cos(math.radians(a + b)), cy + r * math.sin(math.radians(a + b))) for b in np.linspace(0, 90, k)]
    return out


def bay(W, tank):
    """W: bay width; the pillar stands on the right-hand edge."""
    m = Mesh(); g = np.random.default_rng(int(W)); x0 = (W - .95 - tank) / 2; x1 = x0 + tank
    m.box([0, 0, -.6], [W, 19, -.30], NAVY3)
    def plate(a, b, c, d, z, col, riv=True):
        m.box([a + .03, c + .03, -.3], [b - .03, d - .03, z], col * g.uniform(.92, 1.08))
        if riv:
            for px in (a + .22, b - .22):
                for py in (c + .22, d - .22): m.ellipsoid([px, py, z], .05, EDGE, 4, 6)
    n = 4 if W > 15 else 2                                              # header plates
    for i in range(n): plate((W - .95) * i / n, (W - .95) * (i + 1) / n, 12.62, 13.6, .10, NAVY)
    for i in range(n): plate((W - .95) * i / n, (W - .95) * (i + 1) / n, 13.65, 19, -.12, NAVY2, False)
    m.box([0, 13.58, -.1], [W, 13.70, .22], EDGE * .8)
    plate(0, x0 - .12, 1.55, 12.6, .0, NAVY2); plate(x1 + .12, W - .95, 1.55, 12.6, .0, NAVY2)
    m.box([0, 0, -.3], [W, 1.42, .55], NAVY2 * 1.05); m.box([0, 1.42, -.3], [W, 1.56, .70], EDGE * .9); m.box([0, 0, .5], [W, .16, .66], NAVY3)       # plinth and its lip
    for fx in ([.27, .80] if W > 15 else [.72]):                       # grilles
        c = W * fx; m.box([c - .72, .48, .5], [c + .72, .98, .57], NAVY3 * .9)
        for k in range(9): m.box([c - .64 + k * .15, .54, .55], [c - .57 + k * .15, .92, .61], EDGE * .75)
    rail(m, outline(x0, x1, T0, T1), .26, .34, H("1d4468"))
    a, b = W - .95, W                                                   # pillar
    m.box([a, 0, -.3], [b, 13.6, .42], NAVY * 1.05); m.box([a + .10, .3, .4], [b - .10, 13.4, .50], NAVY * 1.18)
    for y in (1.6, 5.2, 8.8, 12.4): m.box([a - .04, y, -.3], [b + .04, y + .10, .54], NAVY2)
    for y in (.7, 13.0):
        for px in (a + .24, b - .24): m.ellipsoid([px, y, .5], .06, EDGE, 4, 6)
    def pipe(pts, r=.15):
        P = [np.array(p, float) for p in pts]; q = [P[0]]
        for i in range(1, len(P) - 1):
            u, v = P[i - 1] - P[i], P[i + 1] - P[i]; k = .42; s, e = P[i] + u / np.linalg.norm(u) * k, P[i] + v / np.linalg.norm(v) * k
            q += [s * (1 - t) ** 2 + 2 * P[i] * t * (1 - t) + e * t * t for t in np.linspace(0, 1, 6)]
        q.append(P[-1]); m.tube(q, r, lambda t, a: mix(PIPE * .6, PIPE * 1.35, .5 + .5 * math.sin(a)), 9)
        for i in range(0, len(P) - 1):
            L = np.linalg.norm(P[i + 1] - P[i]); d = (P[i + 1] - P[i]) / L
            for f in ([.2, .5, .8] if L > 6 else [.5]): c = P[i] + d * L * f; m.tube([c - d * .10, c + d * .10], r * 1.5, PIPE * 1.1, 9)
    if W > 15: pipe([[.4, 19, .5], [.4, 14.7, .5], [10.6, 14.7, .5], [10.6, 15.5, .5], [.9, 15.5, .5]]); pipe([[12, 19, .45], [12, 14.7, .45], [22.2, 14.7, .45], [22.2, 19, .45]]); pipe([[-.2, 15.95, .2], [W + .2, 15.95, .2]], .10)
    else: pipe([[1.2, 19, .5], [1.2, 14.7, .5], [8.8, 14.7, .5], [8.8, 19, .5]]); pipe([[-.2, 15.95, .2], [W + .2, 15.95, .2]], .10)
    return m


def door():
    """The street end: a pair of glazed doors and a noticeboard."""
    m = Mesh(); W = 6.4; m.box([0, 0, -.6], [W, 19, -.1], NAVY2); m.box([0, 13.58, -.1], [W, 13.70, .22], EDGE * .8); m.box([W - .95, 0, -.3], [W, 13.6, .42], NAVY * 1.05)
    m.box([.9, 0, -.1], [4.7, 4.6, .12], NAVY); m.box([1.15, 0, .1], [4.45, 4.35, .16], NAVY3)
    for a in (1.25, 2.85): m.box([a, .1, .15], [a + 1.5, 4.2, .24], NAVY * 1.25); m.box([a + .22, 1.2, .23], [a + 1.28, 3.9, .27], H("ffd58a"), emit=.55); m.box([a + .70, 1.2, .26], [a + .80, 3.9, .30], NAVY); m.box([a + .22, 2.5, .26], [a + 1.28, 2.6, .30], NAVY)
    m.box([2.62, 1.0, .24], [2.72, 1.9, .34], H("c89a3e")); m.box([2.98, 1.0, .24], [3.08, 1.9, .34], H("c89a3e"))
    m.box([.7, 5.2, -.1], [4.9, 6.5, .2], H("0c2a40")); m.box([.85, 5.35, .15], [4.75, 6.35, .24], H("38e0e8"), emit=.10)
    for i, w in enumerate((3.1, 2.2)): m.box([1.2, 6.0 - i * .36, .22], [1.2 + w, 6.14 - i * .36, .28], H("0a2036"))
    return m


def lamp():
    m = Mesh()
    for x in (-.4, .4): m.box([x - .03, .25, -.03], [x + .03, 6, .03], H("0a1424"))
    m.box([-.72, 0, -.24], [.72, .3, .24], H("22405c"), taper=.08); m.box([-.62, -.09, -.18], [.62, .0, .18], H("bafcff"), emit=.9); return m
def sconce():
    m = Mesh(); m.box([-.20, -.66, 0], [.20, .66, .10], NAVY * 1.3); m.box([-.12, -.46, .08], [.12, .46, .24], H("8af4f6"), emit=.85)
    for y in (-.6, .5): m.box([-.17, y, .08], [.17, y + .12, .28], EDGE)
    return m
def console():
    m = Mesh(); m.box([-1.05, 0, 0], [1.05, .86, .8], NAVY * 1.1); m.box([-1.0, .06, .78], [1.0, .74, .84], NAVY2)
    vs = lambda x, y, z: [x, y, z]; q = [[[-1.24, .86, 1.0], [1.24, .86, 1.0]], [[-1.16, 1.56, .1], [1.16, 1.56, .1]]]
    m.grid(q, EDGE * 1.1, sm=False); m.box([-1.24, .78, .0], [1.24, .88, 1.02], EDGE * .8)
    s = lambda u, v, k=.03: [u, .86 + .70 * v + k, 1.0 - .9 * v + k]
    m.grid([[s(-1.05, .12), s(1.05, .12)], [s(-1.0, .88), s(1.0, .88)]], H("0a4a5e"), sm=False, emit=.12)
    for i, w in enumerate((.78, .60, .70, .36)): m.grid([[s(.10, .70 - i * .16, .05), s(.10 + w, .70 - i * .16, .05)], [s(.10, .76 - i * .16, .05), s(.10 + w, .76 - i * .16, .05)]], H("7ff4f0"), sm=False, emit=.6)
    return m
def bench():
    m = Mesh()
    for y, z in ((.46, .28), (.46, .52), (.74, .08), (.92, .04)): m.box([-1.15, y, z - .1], [1.15, y + .07, z + .1], H("9a5a40"))
    for x in (-.9, .9): m.box([x - .05, 0, 0], [x + .05, .95, .08], H("2c3c50")); m.box([x - .05, 0, .5], [x + .05, .46, .58], H("2c3c50")); m.box([x - .05, .40, 0], [x + .05, .46, .6], H("2c3c50"))
    return m
def planter():
    m = Mesh(); m.box([-.5, 0, -.5], [.5, .88, .5], H("7d8ca0"), taper=-.05); m.box([-.42, .80, -.42], [.42, .9, .42], H("2a2a30")); g = np.random.default_rng(3)
    for i in range(9):
        a = g.uniform(-.55, .55); L = g.uniform(1.0, 2.1); z = g.uniform(-.3, .3); x = a * .5; p = [[x + a * 1.1 * t ** 1.4 * L * .5 + .05 * math.sin(t * 9 + i), .85 + L * t, z] for t in np.linspace(0, 1, 7)]
        m.tube(p, [.11 - .05 * t for t in np.linspace(0, 1, 7)], lambda t, u, i=i: mix(H("234e34"), H("6a9a4c"), .3 * t + .45 * (.5 + .5 * math.sin(u)) + .03 * i), 6)
        for t in (.35, .6, .8): q = np.array(p[int(t * 6)]); s = 1 if (i + int(t * 10)) % 2 else -1; m.tube([q, q + [s * .16, .14, .04]], [.07, .04], H("4f8040"), 5)
    return m


def person(skin="e8b088", hair="3a2420", top="c8b496", low="3a4660", shoe="2a2430", h=1.7, coat=1.0, long=False, hat=None, brim=True, pack=None, board=False, hood=False, longhair=False, beard=None):
    m = Mesh(); S = H(skin); T = H(top); k = h / 1.7; Y = lambda y: y * k; R = np.random.default_rng(5)
    sh = lambda c: (lambda t, a: np.clip(np.asarray(c) * (.72 + .42 * (.5 + .5 * math.sin(a))), 0, 1))
    hip = .84
    for i, z in ((1, .10), (2, -.10)):
        w = lambda t, i=i: (i, t); m.tube([[0, Y(hip), z * k], [.02, Y(.46), z * k], [-.01, Y(.10), z * k]], [.105 * k, .085 * k, .07 * k], sh(H(low)), 7, rig=w)
        m.ellipsoid([.06 * k, Y(.055), z * k], [.15 * k, .06 * k, .075 * k], H(shoe), 5, 8, rig=(i, 1))
    bot = .46 if long else .74
    prof = [(bot, .20 * coat), (.86, .185 * coat), (1.02, .165), (1.22, .19), (1.36, .165), (1.43, .07)]; A = np.linspace(0, 2 * math.pi, 14, endpoint=False)
    m.grid([[[Y(1) * 0 + r * k * .82 * math.cos(a), Y(y), r * k * 1.05 * math.sin(a)] for a in A] for y, r in prof], lambda i, j, p: np.clip(T * (.70 + .22 * i / 5 + .18 * math.sin(A[j])) * (.75 if abs(A[j]) < .2 and i < 4 else 1), 0, 1), close_v=True)
    for i, z in ((3, .20), (4, -.20)):
        w = lambda t, i=i: (i, t); m.tube([[0, Y(1.33), z * k], [-.02, Y(1.08), z * 1.14 * k], [.05, Y(.86), z * 1.1 * k]], [.075 * k, .065 * k, .055 * k], sh(T * .94), 7, rig=w); m.ellipsoid([.07 * k, Y(.80), z * 1.1 * k], .05 * k, S, 5, 7, rig=(i, 1))
    m.tube([[0, Y(1.38), 0], [.01, Y(1.48), 0]], .055 * k, S * .85, 7)
    hc = [.02 * k, Y(1.60), 0]; m.ellipsoid(hc, [.135 * k, .15 * k, .125 * k], lambda p: S * (1.0 if p[0] > 0 else .85), 9, 12); m.ellipsoid([.155 * k, Y(1.585), 0], .025 * k, S * .92, 4, 6)
    for z in (.055, -.055): m.ellipsoid([.135 * k, Y(1.62), z * k], [.02 * k, .026 * k, .018 * k], H("141826"), 4, 6)
    hs = H(hair); m.ellipsoid([-.03 * k, Y(1.65), 0], [.145 * k, .135 * k, .145 * k], hs, 7, 11); m.ellipsoid([-.09 * k, Y(1.57), 0], [.09 * k, .13 * k, .135 * k], hs * .9, 6, 9)
    if longhair: m.tube([[-.09 * k, Y(1.62), 0], [-.14 * k, Y(1.44), 0], [-.15 * k, Y(1.26), 0]], [.13 * k, .12 * k, .06 * k], sh(hs), 8)
    if beard: m.ellipsoid([.09 * k, Y(1.51), 0], [.09 * k, .09 * k, .10 * k], H(beard), 6, 8)
    if hat: c = H(hat); m.ellipsoid([-.01 * k, Y(1.70), 0], [.155 * k, .095 * k, .15 * k], c, 7, 12); brim and m.ellipsoid([.15 * k, Y(1.685), 0], [.10 * k, .02 * k, .10 * k], c * .8, 4, 9)
    if hood: m.ellipsoid([-.11 * k, Y(1.43), 0], [.11 * k, .08 * k, .15 * k], T * .85, 6, 9)
    if pack: c = H(pack); m.ellipsoid([-.23 * k, Y(1.14), 0], [.12 * k, .22 * k, .16 * k], c, 7, 10); m.ellipsoid([-.33 * k, Y(1.06), 0], [.05 * k, .10 * k, .11 * k], c * .8, 5, 8)
    if board: m.box([.20, .98, .06], [.24, 1.26, .30], H("8a6a44")); m.box([.235, 1.0, .08], [.25, 1.23, .28], H("f0ece0"))
    return m


PEOPLE = {"hall_player": dict(top="f2bb2a", low="35507a", hat="2f6fae", hair="4a2c20", h=1.62, coat=1.12, hood=True, pack="6a4030"), "hall_mother": dict(top="cdb79a", low="4a4258", hair="3a221c", long=True, longhair=True, pack="5a7a6a"),
    "hall_child": dict(top="e8e4da", low="3f6a9a", hat="c8402f", h=1.12), "hall_keeper": dict(top="e6eef2", low="35608a", hat="2c5a9a", long=True, board=True), "hall_girl": dict(top="5a8aa0", low="4a6a80", hair="5a2a1c", h=1.5, long=True, longhair=True, pack="8a5236"),
    "hall_sailor": dict(top="2c3c58", low="3a3440", hat="1c2838", brim=False, beard="d8d4c8", hair="d8d4c8"), "hall_aunt": dict(top="a84a5a", low="3a3040", hair="b8b0a8", h=1.6, long=True), "hall_boy": dict(top="4aa080", low="5a5040", hair="c89a4a", h=1.25, pack="d07a2a")}
W_ = sys.argv[1:]
_ex = export
def export(n, p):
    if not W_ or any(n.startswith(w) for w in W_): _ex(n, p)
export("hall_bay_w", {"Bay": bay(22.6, 20.46).bake_ao(1.0, .55, 10)}); export("hall_bay_n", {"Bay": bay(11.0, 9.3).bake_ao(1.0, .55, 10)}); export("hall_door", {"Door": door().bake_ao(.8, .5, 10)})
for n, f in (("lamp", lamp), ("sconce", sconce), ("console", console), ("bench", bench), ("planter", planter)): export("hall_" + n, {"M": f().bake_ao(.5, .4, 10)})
for n, k in PEOPLE.items(): export(n, {"M": person(**k)})
