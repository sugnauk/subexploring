"""The Emperor: body and eyes only. Its arms are swept in the shader along curves simulated in game/scripts/life/emperor.gd.
Metres. Head at the origin, arms leave along +X, mantle runs back to -X. UV.x: 1 fin (UV.y sway), 0 body (UV.y breathing)."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
H = hexc; rng = np.random.default_rng(4)
RED, WINE, PLUM, EMBER, PALE = H("c8483c"), H("8c2c44"), H("5a2a5c"), H("ea7444"), H("f4c8a8")
ip = lambda t, ks: float(np.interp(t, [k[0] for k in ks], [k[1] for k in ks]))


def skin(up, k=0.0):
    """up: -1 belly .. 1 back"""
    c = mix(RED, WINE, smooth(-.1, .75, up)); c = mix(c, PLUM, smooth(.55, 1.0, up) * .7)
    c = mix(c, EMBER, smooth(.0, -.55, up) * .75); return mix(c, PALE, smooth(-.45, -.95, up) * .75)


def body():
    m = Mesh(); q = 40
    prof = [(-23.5, .10), (-22.6, .55), (-20.5, 1.25), (-17, 2.15), (-12.5, 2.85), (-8, 3.0), (-5, 2.75), (-3.3, 2.5), (-2.75, 2.62), (-2.45, 2.45)]
    xs = np.concatenate([np.linspace(-23.5, -4, 44), np.linspace(-3.8, -2.45, 9)]); A = np.linspace(0, 2 * math.pi, q, endpoint=False)
    w = lambda x: smooth(-2.6, -8, x) * smooth(-23.5, -16, x)
    m.grid([[[x, ip(x, prof) * .92 * math.sin(a), ip(x, prof) * math.cos(a)] for a in A] for x in xs], lambda i, j, p: skin(math.sin(A[j])), lambda i, j: (0, w(xs[i])), close_v=True)
    # collar: the mantle's rim, rolled inward, then the dark gap behind the head
    rim = [(-2.45, 2.45), (-2.28, 2.30), (-2.35, 2.05), (-2.9, 1.85)]
    m.grid([[[x, r * .92 * math.sin(a), r * math.cos(a)] for a in A] for x, r in rim], lambda i, j, p: mix(skin(math.sin(A[j])), H("2a1024"), [.0, .2, .7, .95][i]), close_v=True)
    # head: broad behind the eyes, knuckled where the arms leave
    hp = [(-3.4, 1.55), (-2.4, 1.7), (-1.5, 1.92), (-.5, 1.98), (.4, 1.80), (1.2, 1.62), (1.9, 1.42), (2.4, 1.0), (2.6, .3)]
    hx = np.linspace(-3.4, 2.6, 34)
    def hr(x, a): return ip(x, hp) * (1 + .055 * smooth(.2, 1.6, x) * math.cos(a * 8))
    m.grid([[[x, hr(x, a) * .95 * math.sin(a), hr(x, a) * math.cos(a)] for a in A] for x in hx], lambda i, j, p: mix(skin(math.sin(A[j]) * .8), WINE, .35 * abs(math.sin(hx[i] * 3.1))), close_v=True)
    # folds behind the eye and brow
    for s in (1, -1):
        for k, (x, r) in enumerate([(-1.55, 1.98), (-1.95, 1.9), (-2.3, 1.84)]):
            m.tube([[x - .25 * math.sin(a * .5 + .8), r * .97 * math.sin(a), s * r * 1.02 * math.cos(a)] for a in np.linspace(-1.15, 1.25, 16)], [.17 * math.sin(math.pi * min(max(t, .05), .95)) + .04 for t in np.linspace(0, 1, 16)], lambda t, u: mix(WINE, RED, .5 + .5 * math.sin(u)), 7)
        # lids: a heavy ring around the eye
        R = 1.02; n = 30
        m.tube([[.05 + R * math.cos(a), .18 + R * .92 * math.sin(a), s * (1.72 - .16 * math.cos(a) ** 2 - .34 * math.sin(a) ** 2 + (.10 if math.sin(a) > 0 else 0))] for a in np.linspace(0, 2 * math.pi, n)], [.24 + .08 * max(0, math.sin(a)) for a in np.linspace(0, 2 * math.pi, n)],
               lambda t, u: mix(PLUM, EMBER, .5 + .5 * math.sin(u + 1)), 8, cap=False)
        # fins: long skirts along the back half, one above and one below as the animal leans to the lens
        N, K = 40, 9
        def fin(t, d): 
            x = -21.8 + 15.6 * t; wd = 3.6 * math.sin(math.pi * min(max(t * .93 + .04, 0), 1)) ** .75 * (1 - .25 * t); r = ip(x, prof) * .9
            ang = .30 * s; return [x - .8 * d * (1 - t), s * (r * math.cos(ang) + wd * d * math.cos(.2)), abs(r * math.sin(ang)) * .6 - .5 * d]
        m.grid([[fin(t, d) for d in np.linspace(0, 1, K)] for t in np.linspace(0, 1, N)], lambda i, j, p, s=s: mix(mix(WINE, RED, .3 if s > 0 else .8), H("8a3a5c") if s > 0 else H("e08a6a"), (j / (K - 1)) ** 2 * .7), lambda i, j: (1, (j / (K - 1))))
    # warts and old scars
    for _ in range(170):
        x = rng.uniform(-20, 1.2); a = rng.uniform(-math.pi, math.pi); r = ip(x, prof) if x < -2.6 else ip(x, hp); s = rng.uniform(.05, .16)
        m.ellipsoid([x, r * .92 * math.sin(a), r * math.cos(a)], [s * 1.3, s, s], mix(skin(math.sin(a)), PALE, rng.uniform(.15, .5)), 5, 7, rig=(0, w(x) if x < -2.6 else 0))
    return m


def eye():
    m = Mesh(); n, k = 30, 12; A = np.linspace(0, 2 * math.pi, n, endpoint=False)
    def col(i, j, p):
        r = math.hypot(p[0] * 1.0, p[1]); g = .5 + .5 * math.sin(j * 5.1) * math.sin(j * 2.3 + 1)
        if r > .80: return H("2a1218")
        return mix(mix(H("f7c65a"), H("b8702a"), smooth(.25, .78, r)), H("7a3a1c"), g * .5 * smooth(.3, .7, r))
    m.grid([[[1.0 * t * math.cos(a), 1.0 * t * math.sin(a), .42 * math.sqrt(max(0, 1 - t * t))] for a in A] for t in np.linspace(.02, 1, k)], col, close_v=True, emit=.10)
    return m


def pupil():
    m = Mesh(); m.ellipsoid([0, 0, .40], [.34, .30, .07], H("06060c"), 8, 18); m.ellipsoid([-.22, .25, .47], [.13, .11, .04], H("fff6dc"), 6, 10, emit=.6); m.ellipsoid([.17, -.20, .47], [.06, .05, .03], H("ffe2a0"), 5, 8, emit=.4)
    return m


def arm(L=24.0, r0=.86, seed=1):
    """Straight along +X in metres; suckers on -Y, turned a little towards the lens so they read."""
    m = Mesh(); g = np.random.default_rng(seed); R = lambda t: r0 * (1 - t) ** .85 + .045; seg = 12
    ts = np.linspace(0, 1, 76); A = np.linspace(0, 2 * math.pi, seg, endpoint=False)
    spots = g.random((76, seg))
    def col(i, j, p):
        u = math.sin(A[j]); c = mix(skin(u * .9), H("c86a78"), smooth(-.25, -.9, u) * .75); c = mix(c, WINE, .35 * (i % 5 == 0)); return mix(c, PALE, .55 * (spots[i, j] > .93))
    m.grid([[[t * L, R(t) * (1 + .05 * math.sin(i * 1.3)) * math.sin(a), R(t) * math.cos(a)] for a in A] for i, t in enumerate(ts)], col, close_v=True)
    x = .9
    while x < L * .97:
        r = R(x / L); s = r * .40
        for a in (-1.5, -.62):
            c = np.array([x + (.5 * s if a < -1 else 0), r * math.sin(a), r * math.cos(a)]); d = np.array([0, math.sin(a), math.cos(a)]); e = np.array([1.0, 0, 0]); f = np.cross(d, e); k = 8
            ring = lambda q, h: [(c + d * h * s + (e * math.cos(b) + f * math.sin(b)) * q * s).tolist() for b in np.linspace(0, 2 * math.pi, k, endpoint=False)]
            m.grid([ring(.95, -.2), ring(1.0, .35), ring(.62, .48), ring(.40, .10), ring(.02, .05)], lambda i, j, p: [H("8a5a86"), H("d8c4e6"), H("efe2f2"), H("7a4a7a"), H("4a2850")][i], close_v=True)
        x += s * 2.25
    return m


def tentacle(L=34.0):
    m = Mesh(); seg = 9; ts = np.linspace(0, 1, 96); A = np.linspace(0, 2 * math.pi, seg, endpoint=False)
    R = lambda t: .30 - .10 * smooth(0, .3, t) + .36 * smooth(.80, .88, t) * smooth(1.0, .93, t) - .17 * smooth(.95, 1, t)
    m.grid([[[t * L, R(t) * math.sin(a), R(t) * math.cos(a) * (1 + .5 * smooth(.8, .88, t))] for a in A] for t in ts], lambda i, j, p: mix(skin(math.sin(A[j]) * .8), H("e08a8a"), .35), close_v=True)
    x = L * .80
    while x < L * .985:
        r = R(x / L); s = r * .42
        for a in (-1.3, -.55, .1):
            m.ellipsoid([x, r * math.sin(a), r * math.cos(a) * 1.4], [s, s * .7, s * .7], H("eadcf0"), 5, 7)
        x += s * 2.1
    return m


export("emperor_arm", {"Arm": arm().bake_ao(.8, .4, 8)}); export("emperor_tentacle", {"Arm": tentacle()})
export("emperor", {"Body": body().bake_ao(2.6, .55, 14), "Eye": eye(), "Pupil": pupil()})
