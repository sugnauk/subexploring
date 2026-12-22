"""Marine life. Rig channels are documented in game/shaders/creature.gdshader."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
H = hexc
ip = lambda t, ks: float(np.interp(t, [k[0] for k in ks], [k[1] for k in ks]))


def fish(up, dn, paint, width=.30, tail="fork", tail_h=.42, tail_l=.26, dorsal=(.22, .85, .16), anal=(.55, .85, .12), fin=None, tailc=None, eye=.028, eyey=.12, L=1.0, spikes=0, pect=.16):
    """1 m fish, nose at +.5. up/dn: outline keys (t along body 0 nose..1 peduncle -> half height)."""
    m = Mesh(); n, k = 24, 16; TL = 1 - tail_l
    X = lambda t: .5 - t * TL
    w = lambda t: smooth(.25, 1.0, t)
    def sect(t):
        a, b = ip(t, up), ip(t, dn); r = math.sqrt(max(0.0, 1 - ((t - .38) / .66) ** 2)) * (a + b) * width
        return a, b, max(r, .008)
    T = [0, .015, .04] + list(np.linspace(.08, 1, n - 3)); A = np.linspace(0, 2 * math.pi, k, endpoint=False)
    pts = []
    for t in T:
        a, b, r = sect(t); pts.append([[X(t), (a if math.sin(q) > 0 else b) * math.sin(q), r * math.cos(q)] for q in A])
    m.grid(pts, lambda i, j, p: paint(T[i], math.sin(A[j])), lambda i, j: (0, w(T[i])), close_v=True)
    fc = lambda t, v: fin if fin is not None else paint(min(t, .97), v)
    def sheet(rows, col, rig):
        for zz in (0,):
            m.grid(rows, col, rig)
    # dorsal / anal fins as thin sheets
    for (t0, t1, h), sg, prof in ((dorsal, 1, up), (anal, -1, dn)):
        if h <= 0: continue
        N = 12; rows = []
        for i in range(N + 1):
            f = i / N; t = t0 + (t1 - t0) * f; b0 = ip(t, prof) * .93
            hh = h * (math.sin(math.pi * (f * .86 + .08)) ** .6) * (1 if not spikes or i % 2 else .45)
            rows.append([[X(t), sg * b0, 0], [X(t) - hh * .22, sg * (b0 + hh * .55), 0], [X(t) - hh * .55, sg * (b0 + hh), 0]])
        sheet(rows, lambda i, j, p: fc(t0 + (t1 - t0) * i / N, sg) * (1 - .10 * (i % 2)) * (1 + .1 * j), lambda i, j: (.6 * j, w(t0 + (t1 - t0) * i / N)))
    # tail
    N = 9; rows = []; p0 = ip(1, up) * .9
    for i in range(N):
        f = i / (N - 1) * 2 - 1
        ln = {"fork": .45 + .55 * abs(f) ** 1.3, "round": 1 - .3 * f * f, "flat": .92 + .08 * abs(f), "lunate": .30 + .70 * abs(f) ** 1.9}[tail]
        rows.append([[X(1) + .02, f * p0, 0], [X(1) - tail_l * ln * .5, f * (p0 + tail_h * .28), 0], [X(1) - tail_l * ln, f * tail_h * .5, 0]])
    tc = tailc if tailc is not None else fc(1, 0)
    sheet(rows, lambda i, j, p: tc * (1 - .1 * (i % 2)) * (.92 + .08 * j), lambda i, j: (.4, 1.0))
    # pectorals and eyes
    for s in (1, -1):
        z = sect(.34)[2]
        rows = [[[X(.33), -.03 + v * .02, s * z * .9], [X(.33) - pect * .6, -.05 + v * pect * .42, s * (z + .05)], [X(.33) - pect, -.07 + v * pect * .5, s * (z + .07)]] for v in (-1, -.3, .4, 1)]
        sheet(rows, lambda i, j, p: fc(.4, 0) * 1.08, lambda i, j: (.8 * j, .2 + .15 * j))
        ez = sect(.13)[2] * .86
        m.ellipsoid([X(.13), ip(.13, up) * eyey * 3, s * ez], [eye * 1.35, eye * 1.35, eye * .7], H("f4f0dc"), 5, 8); m.ellipsoid([X(.13) + .003, ip(.13, up) * eyey * 3, s * (ez + eye * .5)], [eye * .85, eye * .85, eye * .5], H("12141c"), 5, 8)
    return m


DEEP = [(0, .02), (.06, .10), (.2, .24), (.42, .33), (.65, .27), (.85, .12), (1, .055)]       # disc-like
OVAL = [(0, .015), (.06, .07), (.2, .145), (.42, .185), (.7, .13), (.9, .06), (1, .045)]
SLIM = [(0, .01), (.06, .04), (.2, .08), (.45, .10), (.75, .07), (.92, .035), (1, .03)]
LONG = [(0, .008), (.1, .03), (.3, .055), (.6, .058), (.85, .035), (1, .022)]
sc = lambda p, k: [(t, v * k) for t, v in p]


def bands(base, dark, stops, belly=None):
    def f(t, v):
        for a, b in stops:
            if a < t < b: return dark
        return mix(base, belly, smooth(.1, -.8, v)) if belly is not None else base
    return f
def shade(top, side_, belly, extra=None):
    def f(t, v):
        c = mix(side_, top, smooth(.15, .75, v)); c = mix(c, belly, smooth(-.2, -.75, v))
        return extra(t, v, c) if extra else c
    return f


FISH = {
    "angelfish": lambda: fish(DEEP, DEEP, lambda t, v: H("15181f") if .10 < t < .17 or .30 < t < .43 or .62 < t < .74 else mix(H("f7f4e6"), H("ffe23c"), max(smooth(.62, .95, t), smooth(.10, .0, t))), width=.22, dorsal=(.25, .92, .20), anal=(.45, .92, .18), fin=H("f8dc3a"), tail="flat", tail_h=.34, tail_l=.2, tailc=H("fff3b0")),
    "anthias": lambda: fish(OVAL, OVAL, shade(H("e8481c"), H("ff7a2a"), H("ffb45a"), lambda t, v, c: H("ffd9a8") if .46 < t < .51 else c), width=.34, tail="lunate", tail_h=.44, dorsal=(.2, .85, .11), fin=H("ff9440")),
    "blue_tang": lambda: fish(sc(DEEP, .85), sc(DEEP, .85), lambda t, v: H("101a4a") if (.25 < t < .85 and .28 < v + .35 * math.sin(t * 7) < .85) else H("1f62e8"), width=.24, dorsal=(.18, .92, .10), anal=(.4, .92, .09), fin=H("1840b0"), tailc=H("ffd21e"), tail="flat", tail_h=.36),
    "yellow_tang": lambda: fish(DEEP, DEEP, shade(H("d99a12"), H("f2c81e"), H("f7dc50")), width=.20, dorsal=(.16, .94, .19), anal=(.38, .94, .17), tail="flat", tail_h=.32, tail_l=.2),
    "parrotfish": lambda: fish(sc(OVAL, 1.12), sc(OVAL, 1.12), lambda t, v: H("ff6fa0") if t < .09 or abs(v) < .10 and t > .2 else mix(H("18b8a0"), H("3a78e0"), smooth(.3, .9, t)) * (1 if int(t * 22 + v * 3) % 2 else .86), width=.40, tail="lunate", tail_h=.40, dorsal=(.2, .92, .09), anal=(.55, .9, .07), fin=H("ff8ab0")),
    "butterflyfish": lambda: fish([(0, .008), (.07, .02), (.14, .10), (.3, .27), (.5, .31), (.75, .2), (.92, .08), (1, .05)], [(0, .008), (.07, .02), (.14, .09), (.3, .24), (.5, .28), (.75, .19), (.92, .08), (1, .05)], lambda t, v: H("15181f") if .12 < t < .18 or (math.hypot(t - .74, (v - .45) * .3) < .07) else mix(H("fdf6dc"), H("ffb81e"), smooth(.45, .8, t) if int(t * 30 + v * 6) % 3 else .9), width=.2, dorsal=(.22, .95, .13), anal=(.42, .95, .12), fin=H("ffb81e"), tail="flat", tail_h=.24, tail_l=.16),
    "lionfish": lambda: fish(OVAL, OVAL, lambda t, v: H("f4e2d0") if int(t * 17) % 2 else H("a8301e"), width=.42, dorsal=(.12, .75, .34), anal=(.55, .88, .16), spikes=1, fin=H("c8503a"), pect=.42, tail="round", tail_h=.26, tail_l=.2),
    "grouper": lambda: fish(sc(OVAL, 1.25), sc(OVAL, 1.3), lambda t, v: mix(H("7a5638"), H("b89468"), smooth(.4, -.7, v)) * (.68 if (math.sin(t * 34) * math.sin(v * 9 + t * 12) > .45) else 1), width=.46, dorsal=(.22, .9, .10), anal=(.62, .88, .09), tail="round", tail_h=.32, tail_l=.18, eye=.022),
    "sardine": lambda: fish(sc(SLIM, .95), sc(SLIM, 1.1), shade(H("2f5f8a"), H("b8d4e2"), H("eef6f8")), width=.3, dorsal=(.42, .6, .07), anal=(.72, .86, .04), fin=H("a8c4d2"), tail_h=.26, tail_l=.18),
    "fusilier": lambda: fish(sc(SLIM, 1.35), sc(SLIM, 1.35), lambda t, v: H("ffd83a") if v > .45 and t > .2 else (H("e8f6fa") if v < -.55 else H("35a8e0")), width=.34, tail_h=.36, tailc=H("ffd83a"), dorsal=(.3, .85, .06), anal=(.6, .86, .05)),
    "triggerfish": lambda: fish(sc(DEEP, .82), sc(DEEP, .82), lambda t, v: H("ff9a20") if t < .07 else (H("f6f2e4") if v < -.05 and math.sin(t * 24) * math.cos(v * 7) > .05 and t < .8 else (H("e8c22c") if v > .55 and int(t * 26) % 2 else H("1a2230"))), width=.3, dorsal=(.52, .94, .17), anal=(.55, .94, .16), fin=H("f2e6b8"), tail="flat", tail_h=.28, tail_l=.18, tailc=H("ffb028")),
    "barracuda": lambda: fish(LONG, sc(LONG, 1.1), shade(H("4a6470"), H("9fb4ba"), H("e6eef0"), lambda t, v, c: c * .62 if v > .0 and int(t * 26) % 2 else c), width=.42, dorsal=(.62, .76, .07), anal=(.64, .78, .06), tail_h=.22, tail_l=.14, eye=.016, eyey=.10, pect=.08),
    "lanternfish": lambda: fish(sc(OVAL, .95), sc(OVAL, .95), shade(H("28304a"), H("4a5674"), H("7c8cb0")), width=.36, tail_h=.3, dorsal=(.4, .7, .09), eye=.05, fin=H("48506e")),
    "hatchetfish": lambda: fish([(0, .03), (.1, .10), (.3, .13), (.6, .09), (.8, .05), (1, .035)], [(0, .06), (.1, .20), (.3, .33), (.5, .30), (.68, .10), (1, .035)], shade(H("20304a"), H("93b4cc"), H("d8ecf4")), width=.2, tail_h=.2, tail_l=.16, dorsal=(.45, .7, .08), anal=(.7, .85, .03), eye=.055, fin=H("6a88a0")),
}
def lights(m, pts, r, c):
    for p in pts:
        for s in (1, -1): m.ellipsoid([p[0], p[1], s * p[2]], r, H(c), 4, 6, rig=(0, .3), emit=1)
    return m


def turtle():
    m = Mesh(); G, GD, GL, CR = H("4f7f3c"), H("234a2a"), H("7da04a"), H("d6cfa0")
    # carapace: radial grid painted with scutes (Voronoi of hand-placed centres)
    C = [(.62, 0), (.30, 0), (-.04, 0), (-.38, 0), (-.68, 0)] + [(x, z) for x, zz in ((.46, .40), (.12, .48), (-.24, .46), (-.56, .34)) for z in (zz, -zz)] + [(x, z) for x, zz in ((.80, .22), (.66, .50), (.36, .72), (.0, .80), (-.34, .74), (-.66, .54), (-.88, .22)) for z in (zz, -zz)]
    C = np.array(C)
    def scute(p):
        d = np.sort(np.hypot((C - [p[0], p[2]])[:, 0], (C - [p[0], p[2]])[:, 1])); e = d[1] - d[0]
        if e < .045: return CR * .92
        return mix(GD, mix(G, GL, smooth(.05, .3, e)), smooth(.03, .16, e)) * (.9 + .2 * math.sin(p[0] * 40) * math.sin(p[2] * 40))
    R, A = np.linspace(0, 1, 15), np.linspace(0, 2 * math.pi, 44, endpoint=False)
    out = lambda a: (1.02 + .06 * math.cos(a) - .10 * max(0, -math.cos(a)) ** 3)
    m.grid([[[math.cos(a) * r * out(a), .46 * (1 - r ** 2.3) ** .72 + .02, math.sin(a) * r * .86] for a in A] for r in R], lambda i, j, p: scute(p) if i < 14 else CR, close_v=True)
    m.grid([[[math.cos(a) * r * out(a) * (1.0), -.17 * (1 - r ** 3) + .0, math.sin(a) * r * .86] for a in A] for r in (0, .4, .75, 1.0)], lambda i, j, p: CR * (.82 if j % 5 else .7), close_v=True)
    m.tube([[math.cos(a) * out(a), .02, math.sin(a) * .87] for a in np.linspace(0, 2 * math.pi, 44)], .035, lambda t, q: CR if int(t * 26) % 2 else G, 5, cap=False)
    spots = lambda p: GD * .8 if math.sin(p[0] * 27 + 1.2 * math.sin(p[2] * 21)) * math.sin(p[2] * 25 + 1.5 * math.sin(p[1] * 20) + p[0] * 6) > -.22 else CR
    # neck and head
    m.tube([[.78, .02, 0], [1.05, .06, 0], [1.22, .10, 0]], [.20, .17, .17], lambda t, a: mix(CR, G, .25 + .3 * math.sin(a * 5) * math.sin(t * 9)), 12)
    m.ellipsoid([1.40, .13, 0], [.25, .175, .165], lambda p: CR if p[1] < .06 else spots(p * 1.5), 16, 20); m.ellipsoid([1.60, .08, 0], [.08, .09, .09], CR * .9, 6, 8)
    for s in (1, -1): m.ellipsoid([1.47, .16, s * .135], [.05, .05, .035], H("14161c"), 6, 8); m.ellipsoid([1.485, .178, s * .162], .014, H("ffffff"), 4, 5)
    # flippers: channel 1 front, 3 rear
    def flip(ch, root, tip, wd, sweep, n=13):
        for s in (1, -1):
            rows = []
            for i in range(n):
                t = i / (n - 1); c = np.array(root) * (1 - t) + np.array(tip) * t; c = c + [-(sweep * t * t), 0, 0]
                w = wd * (math.sin(math.pi * min(1, .28 + .72 * t)) ** .7 * .95 + .06)
                th = .05 * (1 - t * .8)
                rows.append([[c[0] + w * .5, c[1], s * c[2]], [c[0], c[1] + th, s * c[2]], [c[0] - w * .28, c[1] + th * .8, s * c[2]], [c[0] - w * .6, c[1] - .02, s * c[2]], [c[0] - w * .2, c[1] - th, s * c[2]]])
            m.grid(rows, lambda i, j, p: CR if j in (0, 3) else spots(np.array(p) * 1.25), lambda i, j: (ch, i / (n - 1)), close_v=True)
    flip(1, [.60, -.06, .55], [.18, -.62, 1.45], .46, .22); flip(3, [-.72, -.05, .42], [-1.12, -.22, .85], .34, .10)
    m.tube([[-.92, -.02, 0], [-1.12, -.06, 0]], [.08, .02], CR, 6)
    return {"Body": m.bake_ao(.4, .35)}


def octopus():
    m = Mesh(); B, D, L = H("94402e"), H("56201f"), H("c26a48"); rng = np.random.default_rng(5)
    warts = lambda p: mix(D, mix(B, L, smooth(.2, .9, .5 + .5 * math.sin(p[0] * 21 + 2 * math.sin(p[1] * 17)) * math.sin(p[1] * 23 + p[2] * 14))), smooth(-.3, .3, p[1] + .2) * .8 + .2)
    # bulbous mantle leaning back, head bridge
    m.ellipsoid([-.42, .58, 0], [.60, .46, .44], lambda p: warts(p), 18, 26); m.ellipsoid([-.02, .32, 0], [.38, .30, .32], lambda p: warts(p), 12, 18)
    for s in (1, -1):
        m.ellipsoid([.16, .50, s * .24], [.15, .15, .11], lambda p: warts(p) * 1.05, 8, 12); m.ellipsoid([.20, .52, s * .325], [.095, .095, .04], H("ffd75a"), 8, 12); m.ellipsoid([.205, .52, s * .358], [.062, .034, .02], H("10121a"), 6, 10)
    for i in range(8):
        s = 1 if i % 2 == 0 else -1; k = i // 2; ph = i / 8 + .06; a0 = [.35, .0, -.35, -.8][k]; n = 26
        L_ = [1.75, 1.6, 1.35, 1.15][k]; curl = [1, -1, 1, 1][k] * (1.0 + .3 * rng.random())
        p = np.array([.10 - .13 * k, .16, s * (.14 + .05 * k)]); pts = [p.copy()]; h = -.55 + a0 * .0
        for j in range(1, n):
            t = j / (n - 1); h = -.9 * (1 - smooth(0, .25, t)) + (0.12) * smooth(.2, .3, t) + curl * 4.6 * smooth(.52, 1.05, t) ** 1.6
            dx = math.cos(h) * (1 if k < 2 else (-.2 if k == 2 else -1)); st = L_ / n * (1 - .35 * t)
            p = p + np.array([dx * st, math.sin(h) * st, s * .22 * st * (1 + k * .4) * (1 - t)]); p[1] = max(p[1], .05 + .02 * k) if t < .55 else p[1]; pts.append(p.copy())
        rad = [.125 * (1 - .84 * (j / (n - 1)) ** .8) for j in range(n)]
        m.tube(pts, rad, lambda t, a: mix(warts(np.array([t * 3, a * .2, k])), D, .15), 8, rig=lambda t, ph=ph: (ph, max(0, t - .12) / .88))
        for j in range(3, n - 2):          # suckers along the inner curve
            t = j / (n - 1); d = pts[j + 1] - pts[j - 1]; nr = np.array([d[1], -d[0], 0]) * (1 if curl > 0 else -1) * (1 if k < 2 else 1); nr /= np.linalg.norm(nr) + 1e-6
            m.ellipsoid(pts[j] - nr * -rad[j] * .75 + [0, 0, s * rad[j] * .55], rad[j] * .42, H("f2d8cc"), 4, 6, rig=(ph, max(0, t - .12) / .88))
    return {"Body": m.bake_ao(.35, .35)}


def crab(c=("d8482a", "ff8a5a", "f8e0c8")):
    m = Mesh(); B, L, W = map(H, c)
    m.ellipsoid([0, .34, 0], [.42, .19, .30], lambda p: mix(B, L, smooth(.38, .5, p[1])) * (.9 + .15 * math.sin(p[0] * 30) * math.sin(p[2] * 30)), 12, 20); m.ellipsoid([0, .27, .02], [.36, .13, .28], W, 8, 14)
    for s in (1, -1):
        m.tube([[s * .12, .46, .22], [s * .13, .62, .25]], .025, B, 5); m.ellipsoid([s * .13, .65, .25], .05, H("14161c"), 5, 7)
        for i in range(4):
            z = .20 - i * .13; ph = (i * .27 + (.5 if s > 0 else 0)) % 1 + .02; r = lambda t, ph=ph: (ph, t)
            m.tube([[s * .34, .32, z], [s * (.62 + .05 * i), .52 - .03 * i, z * 1.5], [s * (.80 + .04 * i), .25, z * 1.9], [s * (.86 + .05 * i), 0, z * 2.1]], [.05, .045, .035, .012], lambda t, a: mix(B, L, t), 6, rig=r)
        m.tube([[s * .32, .34, .22], [s * .56, .42, .36], [s * .60, .52, .48]], [.06, .055, .05], B, 6, rig=lambda t: (.01, 0))
        m.ellipsoid([s * .56, .60, .52], [.15, .11, .08], L, 8, 12); m.tube([[s * .50, .66, .52], [s * .42, .74, .52], [s * .34, .72, .52]], [.05, .035, .01], L, 6); m.tube([[s * .48, .58, .52], [s * .38, .62, .52], [s * .32, .67, .52]], [.04, .03, .01], W, 6)
    return {"Body": m.bake_ao(.3, .4)}


def ray(top, spot, wing=1.15, manta=False):
    m = Mesh(); T, S, W = H(top), H(spot), H("eef2ee"); n, k = 19, 21; rows_t, rows_b = [], []
    for i in range(n):
        z = -1 + 2 * i / (n - 1); a = abs(z); lead = .52 * (1 - a ** 1.5) - .10 * a; trail = -.42 * (1 - a ** .8) - .18 * a + (.04 if a > .9 else 0)
        rt, rb = [], []
        for j in range(k):
            f = j / (k - 1); x = lead + (trail - lead) * f; h = .17 * (1 - a) ** 1.4 * math.sin(math.pi * min(1, f * .9 + .06)) + .012
            rt.append([x, h, z * wing]); rb.append([x, -h * .6, z * wing])
        rows_t.append(rt); rows_b.append(rb)
    rg = lambda i, j: (0, abs(-1 + 2 * i / (n - 1)))
    def ct(i, j, p):
        if manta: return S if (.18 < p[0] < .34 and .12 < abs(p[2]) < .5) else T
        return S if math.sin(p[0] * 26 + (i % 2) * 1.6) * math.sin(p[2] * 19) > .42 else T
    m.grid(rows_t, ct, rg); m.grid(rows_b, lambda i, j, p: W * (.85 if abs(p[2]) > .8 * wing else 1), rg)
    m.ellipsoid([.46, .06, 0], [.17, .11, .16], T, 8, 12)
    for s in (1, -1):
        m.ellipsoid([.50, .09, s * .15], .032, H("10121a"), 5, 7)
        if manta: m.tube([[.5, .02, s * .20], [.68, -.02, s * .22], [.78, -.05, s * .16]], [.05, .045, .02], T, 6)
    m.tube([[-.42, .02, 0], [-.9, .03, 0], [-1.5 if not manta else -1.1, .05, 0]], [.04, .02, .008], T * .7, 5)
    return {"Body": m}


def jelly(bell, rim, glow, tent, arms=4, R=.5, emit=.0):
    m = Mesh(); B, RM, G, TN = H(bell), H(rim), H(glow), H(tent); A = np.linspace(0, 2 * math.pi, 28, endpoint=False)
    pr = [(.02, .52), (.35, .49), (.65, .40), (.88, .24), (1.0, .06), (1.02, -.04), (.90, -.06), (.70, .08), (.35, .22), (.02, .26)]
    m.grid([[[math.cos(a) * r * R * (1 + (.05 * math.cos(a * 14) if 4 <= i <= 6 else 0)), y * R * 1.7, math.sin(a) * r * R] for a in A] for i, (r, y) in enumerate(pr)],
           lambda i, j, p: G if (i in (1, 2) and j % 7 in (2, 3)) else mix(B, RM, smooth(.4, 1, pr[i][0]) * (1 if j % 2 else .7)), lambda i, j: (0, pr[i][0]), close_v=True, emit=emit)
    for i in range(arms):
        a = i / arms * 6.283 + .4; ph = .6 + i * .37; x, z = math.cos(a) * .15 * R, math.sin(a) * .15 * R; n = 14
        m.tube([[x * (1 + t * 1.6) + .05 * math.sin(t * 14 + i), .28 * R - t * 2.6 * R, z * (1 + t)] for t in np.linspace(0, 1, n)], [.075 * R * (1.2 - t) * (1.25 if j % 2 else .8) for j, t in enumerate(np.linspace(0, 1, n))], mix(TN, G, .35), 5, rig=lambda t, ph=ph: (ph, t), emit=emit)
    for i in range(16):
        a = i / 16 * 6.283; ph = .55 + i * .21
        m.tube([[math.cos(a) * R * (.98 + .1 * t), -.03 - t * R * (2.2 + .9 * math.sin(i * 2.1)), math.sin(a) * R * .98] for t in np.linspace(0, 1, 8)], [.016 * R * (1.3 - t) + .004 for t in np.linspace(0, 1, 8)], TN, 3, rig=lambda t, ph=ph: (ph, t), emit=emit, cap=False)
    return {"Body": m}


def shark(top="6b7f8c", belly="e9efee", tip="2b333a", k=1.0):
    m = Mesh(); T, B, K = H(top), H(belly), H(tip); n, q = 34, 20; A = np.linspace(0, 2 * math.pi, q, endpoint=False)
    up = [(0, .01), (.05, .045), (.15, .085), (.35, .125), (.55, .105), (.8, .05), (1, .028)]; dn = [(0, .008), (.05, .03), (.15, .07), (.35, .105), (.55, .085), (.8, .04), (1, .024)]
    X = lambda t: 1.1 - t * 1.95; ts = [0, .012, .03] + list(np.linspace(.055, 1, n - 3)); w = lambda t: smooth(.25, 1, t)
    m.grid([[[X(t), (ip(t, up) if math.sin(a) > 0 else ip(t, dn)) * math.sin(a) * 1.6 * k, ip(t, up) * 1.25 * k * math.cos(a)] for a in A] for t in ts], lambda i, j, p: H("7d3a3a") if .115 < ts[i] < .135 and -.75 < math.sin(A[j]) < -.35 else (mix(T, B, smooth(.05, -.12, math.sin(A[j]) + .1)) * (.72 if .19 < ts[i] < .27 and int(ts[i] * 130) % 2 and abs(math.sin(A[j])) < .5 else 1)), lambda i, j: (0, w(ts[i])), close_v=True)
    def fin(root0, root1, tip_, z=0, zt=0, r=(0, 0)):
        N = 6; rows = []
        for i in range(N):
            t = i / (N - 1); a = np.array(root0) * (1 - t) + np.array(tip_) * t; b = np.array(root1) * (1 - t) + (np.array(tip_) + [-.05, 0]) * t
            zz = z + (zt - z) * t; th = .02 * (1 - t)
            rows.append([[a[0], a[1], zz], [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, zz + th], [b[0], b[1], zz], [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, zz - th]])
        m.grid(rows, lambda i, j, p: K if i > 3 else T, lambda i, j: r, close_v=True)
    fin([.36, .17], [.02, .16], [-.04, .52], r=(0, .15)); fin([-.42, .08], [-.56, .07], [-.60, .20], r=(0, .6)); fin([-.42, -.07], [-.55, -.06], [-.60, -.17], r=(0, .6))
    for s in (1, -1): fin([.52, -.08], [.24, -.08], [.10, -.36], s * .10, s * .46, (0, .1)); fin([-.14, -.10], [-.28, -.09], [-.32, -.24], s * .05, s * .18, (0, .3))
    fin([-.80, .03], [-.90, -.02], [-1.32, .44], r=(.5, 1)); fin([-.80, .0], [-.90, -.03], [-1.12, -.24], r=(.5, 1))
    for s in (1, -1): m.ellipsoid([.92, .035, s * .082], .018, H("0e1016"), 5, 7)
    return {"Body": m}


def sperm_whale():
    """16 m model unit scale; block head, narrow jaw, knuckled back, flukes. Weight rises towards the tail."""
    m = Mesh(); T, B, G = H("5b6f86"), H("8fa2b2"), H("3c4d62"); rng = np.random.default_rng(3)
    up = [(0, .80), (.02, 1.12), (.08, 1.30), (.3, 1.36), (.45, 1.30), (.62, 1.0), (.78, .62), (.92, .30), (1, .16)]; dn = [(0, .20), (.02, .42), (.08, .55), (.3, .85), (.45, 1.20), (.6, 1.0), (.78, .55), (.92, .26), (1, .14)]; wd = [(0, .55), (.03, .86), (.1, 1.0), (.3, 1.12), (.45, 1.15), (.62, .85), (.8, .42), (1, .12)]
    n, q = 56, 30; ts = np.linspace(0, 1, n); A = np.linspace(0, 2 * math.pi, q, endpoint=False); X = lambda t: 7.2 - t * 13.4; w = lambda t: smooth(.35, 1, t)
    scars = [(rng.uniform(0, .4), rng.uniform(-.2, .9), rng.uniform(-.6, .6)) for _ in range(9)]
    def col(i, j, p):
        t, s = ts[i], math.sin(A[j]); c = mix(T, G, smooth(.2, 1, s) * .5); c = mix(c, B, smooth(-.35, -.9, s) * .7)
        if t > .42: c = c * (.88 + .12 * math.sin(p[0] * 7 + math.sin(p[1] * 4) * 2))   # wrinkled flanks
        for a, b, d in scars:
            if abs((t - a) * 6 + d * (s - b)) < .035 and abs(s - b) < .35: c = mix(c, H("c8d4dc"), .55)
        return c
    kn = lambda t: .10 * max(0, math.sin((t - .66) * 60)) * smooth(.64, .68, t) * smooth(.95, .85, t) + .22 * math.exp(-((t - .645) / .022) ** 2)
    m.grid([[[X(t), (math.copysign(abs(math.sin(a)) ** .75, math.sin(a))) * (ip(t, up) + kn(t) * (math.sin(a) > .8) if math.sin(a) > 0 else ip(t, dn)), math.copysign(abs(math.cos(a)) ** .85, math.cos(a)) * ip(t, wd)] for a in A] for t in ts], col, lambda i, j: (0, w(ts[i])), close_v=True)
    m.face([m.vert([7.2, math.sin(a) * .5 + .28, math.cos(a) * .52]) for a in A], T)
    m.tube([[6.3, -.62, 0], [5.0, -.78, 0], [3.4, -.86, 0], [2.4, -.80, 0]], [.09, .16, .24, .20], lambda t, a: mix(H("d8d2cc"), T, t), 10)
    for i in range(13):
        for s in (1, -1): m.tube([[6.1 - i * .24, -.60, s * .09], [6.1 - i * .24, -.44, s * .10]], [.035, .012], H("f4efe2"), 5)
    for s in (1, -1):
        m.ellipsoid([2.5, -.38, s * 1.04], [.10, .075, .05], H("0e1016"), 6, 8); m.tube([[2.66, -.27, s * 1.05], [2.35, -.28, s * 1.07]], .035, G, 5)
        rows = [[[1.7 - .5 * t + .28 * (1 - t * .4), -.70 - 1.15 * t, s * (.95 + .5 * t)], [1.45 - .7 * t, -.70 - 1.2 * t, s * (1.0 + .52 * t) + .05], [1.15 - .62 * t, -.70 - 1.1 * t, s * (.95 + .5 * t)]] for t in np.linspace(0, 1, 6)]
        m.grid(rows, T, lambda i, j: (.8, .12 * i / 5))
        rows = []
        for t in np.linspace(0, 1, 9):
            z = s * t * 2.1; rows.append([[-6.0 - .15 * t - 1.0 * t ** 1.8, 0, z], [-6.35 - 1.0 * t ** 1.5, .06 * (1 - t), z], [-6.95 + .38 * math.exp(-t * 7) - .55 * t ** 1.3, 0, z]])
        m.grid(rows, lambda i, j, p: G if j else T, lambda i, j: (.6, 1))
    return {"Body": m}


def sea_lion():
    m = Mesh(); T, B = H("6a4a34"), H("c09a6c"); n, q = 30, 18; ts = np.linspace(0, 1, n); A = np.linspace(0, 2 * math.pi, q, endpoint=False)
    r = [(0, .05), (.03, .10), (.08, .15), (.14, .16), (.2, .17), (.34, .30), (.5, .29), (.72, .17), (.9, .07), (1, .05)]; X = lambda t: 1.25 - 2.3 * t; Y = lambda t: .16 * math.exp(-((t - .06) / .12) ** 2)
    m.grid([[[X(t), Y(t) + ip(t, r) * math.sin(a), ip(t, r) * .92 * math.cos(a)] for a in A] for t in ts], lambda i, j, p: mix(T, B, smooth(.1, -.9, math.sin(A[j])) * .8) * (1 + .06 * math.sin(i * 3 + j)), lambda i, j: (0, smooth(.35, 1, ts[i])), close_v=True)
    m.ellipsoid([1.26, .16, 0], [.035, .03, .04], H("1c1410"), 5, 7)
    for s in (1, -1):
        m.ellipsoid([1.10, .23, s * .115], .03, H("0c0a0a"), 5, 7); m.tube([[1.0, .24, s * .15], [.93, .22, s * .18]], [.025, .01], T, 5)
        for k in range(3): m.tube([[1.22, .13, s * .06], [1.18, .08 - k * .03, s * .22]], [.006, .003], B * 1.3, 3)
        for root, tip, w, rg in (([.48, -.16, .20], [-.10, -.52, .72], .15, .12), ([-1.0, -.01, .04], [-1.42, -.06, .26], .10, 1.0)):
            root, tip = np.array(root) * [1, 1, s], np.array(tip) * [1, 1, s]; rows = [[root * (1 - t) + tip * t + [w * (1 - .7 * t) * d, .02 * (d == 0), 0] for d in (1, 0, -1)] for t in np.linspace(0, 1, 7)]; m.grid(rows, lambda i, j, p: T * (.9 - .05 * i), lambda i, j, rg=rg: (0, min(1, rg + .04 * i)))
    return {"Body": m}


def star_manta():
    """The constellation ray of the Lumen Garden: glassy wings carrying a star chart, trailing ribbons."""
    m = ray("24348a", "e8f0ff", 1.35, True)["Body"]; rng = np.random.default_rng(12); L = 1.35
    h = lambda x, z: .17 * (1 - abs(z) / L) ** 1.4 * .8 + .03
    pts = []
    for s in (1, -1):
        last = None
        for i in range(13):
            z = s * rng.uniform(.12, 1.12); a = abs(z) / L; x = rng.uniform(-.42 * (1 - a) - .1 * a, .45 * (1 - a) - .1 * a); p = np.array([x, h(x, z), z]); m.ellipsoid(p, rng.uniform(.012, .03), H("d8f4ff"), 4, 6, rig=(0, a), emit=1); pts.append((p, a))
            if last is not None and rng.random() < .75: m.tube([last[0], (last[0] + p) / 2 + [0, .02, 0], p], .006, H("6ac8ff"), 3, rig=lambda t, u=last[1], v=a: (0, u + (v - u) * t), emit=.9)
            last = (p, a)
    n = 17; edge = [[.52 * (1 - a ** 1.5) - .10 * a, .02, (a * L) * s] for s in (1, -1) for a in (0,)]
    for s in (1, -1): m.tube([[.52 * (1 - a ** 1.5) - .10 * a, .015, a * L * s] for a in np.linspace(.1, 1, 16)], .014, H("ff9ae8"), 4, rig=lambda t: (0, .1 + .9 * t), emit=.9)
    for i, z in enumerate((-.5, -.25, 0, .25, .5)): m.tube([[-.4 - 1.9 * t, .02 + .08 * math.sin(t * 9 + i), z * (1 + .5 * t) + .06 * math.sin(t * 7 + i)] for t in np.linspace(0, 1, 16)], [.022 * (1.1 - t) for t in np.linspace(0, 1, 16)], lambda t, a: mix(H("ff8ad8"), H("6ad8ff"), t), 4, rig=lambda t: (0, .15), emit=.8)
    return {"Body": m}


def giant_squid():
    m = Mesh(); R, D, W = H("a8443c"), H("5a2030"), H("e8b8a8"); n, q = 30, 20; ts = np.linspace(0, 1, n); A = np.linspace(0, 2 * math.pi, q, endpoint=False); rng = np.random.default_rng(2)
    r = [(0, .05), (.1, .42), (.3, .78), (.62, .86), (.74, .70), (.8, .62), (.9, .66), (1, .42)]; X = lambda t: -6.4 + 7.6 * t
    m.grid([[[X(t), ip(t, r) * math.sin(a), ip(t, r) * .9 * math.cos(a)] for a in A] for t in ts], lambda i, j, p: mix(R, D, .5 + .5 * math.sin(i * 1.7 + j * 2.3) * math.sin(j * .9)) if math.sin(A[j]) > -.3 else mix(R, W, .4), lambda i, j: (0, .25 * (1 - ts[i])), close_v=True)
    for s in (1, -1):
        m.grid([[[-6.3 + 2.9 * t, .05 * d, s * (.25 * d + 1.35 * math.sin(math.pi * min(1, t * .95 + .03)) ** .8 * d + .3 * (1 - d))] for d in np.linspace(0, 1, 5)] for t in np.linspace(0, 1, 12)], lambda i, j, p: mix(R, D, .3 * (j > 2)), lambda i, j: (0, .3 + .1 * j))
        m.ellipsoid([.65, .12, s * .55], [.30, .30, .12], H("f0e4c0"), 9, 14); m.ellipsoid([.68, .12, s * .65], [.17, .20, .06], H("080a10"), 7, 10)
    for i in range(10):
        a = i / 10 * 6.283 + .2; lng = i in (2, 7); L = 9.5 if lng else rng.uniform(4.4, 5.8); ph = .6 + .31 * i; N = 22
        path = [[1.0 + L * t, math.sin(a) * (.35 + .9 * t * (1 - .4 * t)) + .35 * math.sin(t * 6 + i), math.cos(a) * (.35 + .8 * t)] for t in np.linspace(0, 1, N)]
        m.tube(path, [(.2 if not lng else .11) * (1.05 - t) + (.12 if lng and t > .88 else .02) for t in np.linspace(0, 1, N)], lambda t, u: W if math.sin(u) < -.5 else mix(R, D, .5 + .5 * math.sin(t * 40)), 7, rig=lambda t, ph=ph: (ph, t))
    return {"Body": m}


FISH.update({
    "rockfish": lambda: fish(sc(OVAL, 1.15), sc(OVAL, 1.1), lambda t, v: mix(H("c8502a"), H("f0a060"), smooth(.5, -.7, v)) * (.62 if math.sin(t * 21 + 1) > .35 and v > -.3 else 1), width=.42, dorsal=(.16, .84, .17), anal=(.6, .84, .10), spikes=1, tail="round", tail_h=.26, tail_l=.18, eye=.04, fin=H("b84a28")),
    "garibaldi": lambda: fish(sc(DEEP, .82), sc(DEEP, .82), shade(H("ff6a10"), H("ff8a1e"), H("ffb040")), width=.28, dorsal=(.2, .9, .14), anal=(.45, .9, .12), tail_h=.36, fin=H("ff7a14")),
    "cavefish": lambda: fish(sc(SLIM, 1.25), sc(SLIM, 1.35), shade(H("e8dcd8"), H("f6ece6"), H("ffdcd8")), width=.36, dorsal=(.45, .66, .08), anal=(.6, .82, .07), tail="round", tail_h=.2, tail_l=.16, eye=.004, fin=H("fff4f0")),
    "viperfish": lambda: fish(sc(LONG, 1.2), sc(LONG, 1.4), shade(H("10182a"), H("2a3c58"), H("4a6a88")), width=.4, dorsal=(.2, .3, .22), anal=(.8, .9, .08), tail_h=.2, eye=.045, fin=H("304868")),
    "lumen_tetra": lambda: fish(OVAL, OVAL, lambda t, v: H("ff70c8") if abs(v) < .25 and t > .15 else H("3048b8"), width=.3, tail="lunate", tail_h=.36, dorsal=(.3, .7, .12), fin=H("8a70ff")),
})
JOBS = {k: (lambda f=f: {"Body": f()}) for k, f in FISH.items()}
JOBS["lanternfish"] = lambda: {"Body": lights(FISH["lanternfish"](), [(.36 - i * .09, -.10 + .01 * i, .05) for i in range(7)], .017, "7fe8ff")}
JOBS["hatchetfish"] = lambda: {"Body": lights(FISH["hatchetfish"](), [(.30 - i * .055, -.27 + .02 * abs(i - 3), .025) for i in range(7)], .016, "9ff0ff")}
JOBS.update(turtle=turtle, octopus=octopus, crab=crab, eagle_ray=lambda: ray("2c4664", "e4f0f4"), manta_ray=lambda: ray("1f2836", "e8eef2", 1.3, True), moon_jelly=lambda: jelly("8cc8dc", "cdeef8", "f7b8dc", "cfeaf4"), crown_jelly=lambda: jelly("7a4cf0", "c79bff", "f0b8ff", "9a6cff", 5, emit=.28), reef_shark=shark, sperm_whale=sperm_whale)
JOBS["viperfish"] = lambda: {"Body": lights(FISH["viperfish"](), [(.36 - i * .085, -.07, .035) for i in range(9)] + [(.40, .20, .0)], .015, "7fe8ff")}
JOBS["lumen_tetra"] = lambda: {"Body": lights(FISH["lumen_tetra"](), [(.30 - i * .10, .01, .085 - .008 * i) for i in range(6)], .024, "a0f8ff")}
JOBS.update(sea_lion=sea_lion, star_manta=star_manta, giant_squid=giant_squid, vent_crab=lambda: crab(("e8e4dc", "ffffff", "ffb8a0")), lumen_jelly=lambda: jelly("3a70f0", "ff9ae8", "a0fff0", "ff8ad8", 6, emit=.45))
if __name__ == "__main__":
    for k in (sys.argv[1:] or JOBS):
        export(k, JOBS[k]())
