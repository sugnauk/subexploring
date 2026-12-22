"""The great animals and what they carry (the City Octopus has its own file, octopus.py).  python3 art/blender/giants.py [name-prefix ...]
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
def crab_leg(L, r0, r1, seed, foot=False):
    m = Mesh(); q = [(0, 0, r0 * .75, r0 * .75), (.25, 0, r0 * 1.12, r0), (L * .3, .04 * L, r0, r0 * .85), (L * .8, .02 * L, r1 * 1.05, r1 * .9), (L * .93, 0, r1 * 1.3, r1 * 1.1), (L, 0, r1 * .9, r1 * .8)] if not foot else [(0, 0, r0 * .8, r0 * .8), (.3, 0, r0 * 1.1, r0), (L * .5, .06 * L, r0 * .62, r0 * .55), (L * .85, .03 * L, r0 * .26, r0 * .24), (L, -.02 * L, .03, .03)]
    shell(m, q, lambda p, u, t: mix(crimson(p, u, t), mix(BONE, ORANGE, .35), smooth(.45, .95, t) * .85 if foot else 0), 16, seed)
    for i in range(3 if not foot else 1): x = L * (.25 + .28 * i); m.tube([[x, r0 * .85, 0], [x + .22, r0 * 1.45, .05]], [.16, .02], BONE * .9, 6)
    if not foot: barnacles(m, [([L * .88, r1 * 1.0, r1 * .6], [0, .8, .6], .22)], seed)
    return m
def crab_palm():
    """Claw hand with its fixed lower finger. Hinge for the thumb at (4.6, 1.5)."""
    m = Mesh(); shell(m, [(0, 0, .9, .8), (.6, .1, 1.45, 1.1), (2.2, .3, 2.35, 1.5), (4.0, .1, 2.45, 1.5), (5.2, -.6, 1.75, 1.25), (6.6, -1.55, 1.05, .85), (8.4, -1.75, .72, .6), (10.2, -1.15, .34, .3), (11.0, -.55, .04, .04)], lambda p, u, t: mix(mix(crimson(p, u, t), SLATE, smooth(.0, .7, u + (vn(p, 1.2, 4) - .5)) * smooth(.62, .3, t) * .9), BONE, max(smooth(.62, .98, t) * .85, smooth(.55, 1.0, u) * smooth(.45, .6, t) * .8)), 26, 21, .12)
    for i in range(11): x = 5.9 + i * .43; y = ip(x, [(5.2, .9), (6.6, -.55), (8.4, -1.06), (10.2, -.82), (11, -.5)]); s = .34 + .22 * (i % 3 == 0) - .012 * i; m.tube([[x, y - .2, .05], [x + .06, y + s * 1.5, .1]], [s * .62, .03], lambda t, a: mix(H("b89a80"), H("f4e4cc"), t), 7)
    for i in range(6): x = .8 + i * .62; m.tube([[x, 1.5 + .28 * i ** .7, 0], [x - .15, 2.5 + .28 * i ** .7, .1]], [.34, .02], SLATE, 6, sm=False)
    barnacles(m, [([3.4, 2.1, 1.0], [0, .8, .7], .42), ([4.6, -1.3, 1.1], [0, -.2, 1], .36), ([1.4, .9, 1.1], [0, .5, 1], .3)], 3); return m.bake_ao(1.6, .5, 12)
def crab_thumb():
    m = Mesh(); shell(m, [(-.6, 0, .9, .8), (.2, .2, 1.4, 1.1), (2.0, .75, 1.35, 1.0), (4.0, .75, 1.0, .75), (5.8, -.05, .58, .5), (7.0, -1.05, .20, .2), (7.5, -1.6, .03, .03)], lambda p, u, t: mix(mix(crimson(p, u, t), SLATE, smooth(.2, .8, u) * smooth(.5, .2, t) * .8), BONE, max(smooth(.55, .97, t) * .85, smooth(-.4, -.9, u) * .8)), 22, 31, .12)
    for i in range(9): x = .9 + i * .62; y = ip(x, [(0, -1.1), (2, -.6), (4, -.25), (5.8, -.6), (7, -1.2)]); s = .36 + .2 * (i % 3 == 1) - .02 * i; m.tube([[x, y + .2, .05], [x + .05, y - s * 1.4, .1]], [s * .6, .03], lambda t, a: mix(H("b89a80"), H("f4e4cc"), t), 7)
    for i in range(4): x = .2 + i * .8; m.tube([[x, 1.5, 0], [x + .2, 2.3 - .1 * i, .1]], [.3, .02], SLATE, 6, sm=False)
    return m.bake_ao(1.4, .45, 12)
def crab_body():
    """Carapace seen three quarters on, 19 m across. Limb sockets sit under the brow line."""
    m = Mesh(); n, q = 84, 40
    top = [(-9.6, .2), (-8, 1.8), (-5, 2.9), (-1, 4.0), (3, 4.7), (6, 4.2), (9, 2.6), (10.6, .3)]; bot = [(-9.6, -.2), (-8, -1.6), (-5.5, -2.9), (0, -3.3), (5, -2.9), (8.6, -1.5), (10.6, -.1)]
    def pt(i, j):
        x = -9.6 + 20.2 * i / n; a = math.pi * 1.1 * j / q - .15; T, B = ip(x, top), ip(x, bot); w = math.sqrt(max(0, 1 - ((x - .5) / 10.25) ** 2))
        y = (B if a < math.pi / 2 else T) * abs(math.cos(a)) ** .8; z = 5.4 * w * max(math.sin(a), -.25)
        if a > math.pi / 2: z *= 1.12; y += .55 * math.exp(-((a - math.pi / 2) / .16) ** 2)      # overhanging rim
        r = vn((x, y * 1.5, z), .9, 41); y += (round(r * 5) / 5 - .5) * .9 * (a > math.pi / 2); z += (vn((x, y, z), 1.9, 42) - .5) * .5
        return [x, y, z]
    def col(i, j, p):
        a = math.pi * 1.1 * j / q - .15; r = vn(p, 1.3, 43)
        if a > math.pi / 2 + .05: return mix(mix(SLATE2, SLATE, smooth(.25, .7, r)), H("7c80a0"), smooth(.66, .82, vn(p, 3.0, 44)) * .7)
        c = mix(H("5a3a34"), H("8a5a3e"), r); return mix(mix(c, CRIM, smooth(-2.0, -.2, p[1]) * .5), H("241820"), smooth(-1.2, -2.6, p[1]) * .5)
    m.grid([[pt(i, j) for j in range(q + 1)] for i in range(n + 1)], col); g = np.random.default_rng(8)
    for i in range(30):     # spines along the crest and rim
        x = -9.0 + i * .65; yy = ip(x, top); s = g.uniform(.5, 1.0) * (1.5 if i % 4 == 0 else 1); z = 1.0 if i % 2 else 3.4; hh = yy * (1 if i % 2 else .78); m.tube([[x, hh - .4, z], [x + .15, hh + s * 1.25, z + .1]], [s * .55, .03], lambda t, a: mix(SLATE2, H("8a8ca8"), t), 6, sm=False)
    CX, CY = 3.4, 4.2; A = np.linspace(0, TAU, 26, endpoint=False)       # it carries its own small volcano
    m.grid([[[CX + r * math.cos(a) * (1 + .10 * math.sin(a * 5)), CY + h + .22 * math.sin(a * 7 + r), r * .85 * math.sin(a)] for a in A] for r, h in ((4.3, -1.7), (3.2, .2), (2.4, 1.9), (1.75, 3.0), (1.3, 3.1), (.9, 2.3))], lambda i, j, p: H("ff7a22") if i > 4 else mix(SLATE2, SLATE, vn(p, 1.8, 47)) * (1 - .1 * (j % 2)), close_v=True, sm=False)
    m.ellipsoid([CX, CY + 2.75, 0], [1.25, .2, 1.05], H("ffa840"), 5, 16, emit=.95)
    for i in range(6): a = -.9 + i * .62; m.tube([[CX + 1.4 * math.sin(a), CY + 3.0, 1.15 * math.cos(a)], [CX + 1.7 * math.sin(a), CY + 1.6, 2.0 * math.cos(a)], [CX + 2.7 * math.sin(a), CY - .1, 3.0 * math.cos(a) + .1]], [.16, .13, .04], H("ff8a2a"), 5, emit=.8)
    for x, z, s in ((-7.4, 1.6, 1.0), (-6.4, 2.6, 1.5), (-5.3, 1.4, 1.9), (-4.4, 2.8, 1.2), (8.0, 1.6, 1.1), (7.1, 2.6, 1.3)): h = ip(x, top) * .85; m.tube([[x, h - .5, z], [x - .1 * s, h + 1.0 * s, z + .1], [x - .32 * s, h + 2.0 * s, z]], [.44 * s ** .5, .36 * s ** .5, .02], lambda t, a: mix(H("1c1a34"), H("7a78c8"), t * .6 + .3 * (a % 1.3)), 5, sm=False)
    for i in range(18): x = -8.6 + i * 1.02; w = math.sqrt(max(0, 1 - ((x - .5) / 10.25) ** 2)); m.tube([[x, .35, 5.7 * w], [x - .1 + .02 * i, -.35, 6.4 * w + .4]], [.42, .03], lambda t, a: mix(SLATE, BONE, t), 6, sm=False)
    for i in range(16): x = -2.6 + i * .27; m.tube([[x, -.4, 5.6], [x * .8 - .1, -1.5 - .3 * math.sin(i * .2 * math.pi), 6.0], [x * .5 - .35, -2.3, 5.8]], [.13, .11, .03], lambda t, a: mix(CRIM, BONE, t * .8), 5)          # mouth
    for s in (-1, 1): m.tube([[s * 1.9 - .5, -1.0, 5.6], [s * 2.6 - .5, -1.7, 6.2], [s * 1.9 - .5, -3.0, 6.3]], [.42, .40, .10], lambda t, a: mix(CRIM, BONE, t), 8)
    barnacles(m, [([-6.5, 2.0, 3.2], [-.2, .8, .6], .38), ([5.6, 2.8, 3.6], [.1, .7, .7], .5), ([7.4, 2.0, 2.8], [.2, .8, .5], .4), ([-3.6, -2.4, 3.9], [0, -.6, .8], .35), ([2.4, 4.3, 1.8], [0, 1, .3], .4)], 6); return m.bake_ao(2, .5, 12)
def crab_eye():
    m = Mesh(); m.tube([[0, 0, 0], [-.10, .7, .1], [-.18, 1.5, .1]], [.26, .20, .24], lambda t, a: mix(CRIM, ORANGE, t), 9); m.ellipsoid([-.2, 1.85, .1], [.47, .50, .47], lambda p: mix(H("8a5c10"), H("f8c83c"), smooth(1.45, 2.2, p[1])), 12, 16, emit=.12); m.ellipsoid([-.34, 2.06, .48], [.15, .12, .08], H("fffadc"), 5, 8, emit=.7); m.ellipsoid([-.24, 1.78, .52], [.14, .20, .06], H("160c08"), 6, 8); return m


# ==================================================================== the old whale
WB, WB2, WD, WL = H("5476a8"), H("7c9cc8"), H("24406e"), H("c8b8a4")
WT = [(0, .5), (.012, 2.2), (.04, 3.5), (.10, 4.3), (.2, 4.7), (.32, 4.75), (.42, 4.6), (.55, 4.1), (.68, 3.1), (.8, 2.0), (.9, 1.1), (1, .5)]
WU = [(0, .5), (.012, 1.5), (.04, 2.2), (.10, 2.5), (.2, 2.5), (.30, 2.6), (.38, 3.4), (.48, 4.2), (.58, 3.9), (.68, 3.0), (.8, 1.8), (.9, .95), (1, .45)]
WW = [(0, .6), (.012, 1.6), (.04, 2.5), (.10, 3.0), (.22, 3.2), (.34, 3.5), (.45, 4.1), (.58, 3.7), (.7, 2.6), (.82, 1.5), (.92, .7), (1, .3)]
WLEN = 43.0
def whale_body():
    """Facing +X, nose at x = 17. UV.x = 0, UV.y tail weight."""
    m = Mesh(); n, q = 170, 64; A = np.linspace(0, TAU, q, endpoint=False); X = lambda t: 17 - WLEN * t; ts = np.concatenate([np.linspace(0, .06, 14), np.linspace(.065, 1, n - 13)])
    ex, ey = 17 - WLEN * .30, -1.0       # eye
    def pt(t, a):
        s, c = math.sin(a), math.cos(a); x = X(t); y = math.copysign(abs(s) ** .78, s) * ip(t, WT if s > 0 else WU); z = math.copysign(abs(c) ** .82, c) * ip(t, WW); d = math.hypot((x - ex) / 1.9, (y - ey) / 1.35)
        k = .16 * math.sin(d * 7.5) * smooth(3.6, 1.0, d) + .5 * math.exp(-((d - .9) / .32) ** 2) - .7 * math.exp(-(d / .5) ** 2)                                   # folds ringing the eye
        k += .20 * math.sin(x * 2.6 + 1.6 * math.sin(y * .8) + y * .5) * smooth(.30, .40, t) * smooth(.62, .44, t) * (1 - .5 * abs(s))                                   # wrinkles where the neck would be
        k += .10 * math.sin(x * 1.5 + 2.5 * math.sin(y * 1.1)) * smooth(.4, .6, t)
        if s > .8: k += (.5 * max(0, math.sin((t - .64) * 62)) * smooth(.64, .68, t) * smooth(.95, .85, t) + .9 * math.exp(-((t - .63) / .02) ** 2))
        k += .26 * (vn((x, y, z), .8, 51) - .5) + .16 * (vn((x, y, z), 2.4, 52) - .5); return [x, y + k * s * .5, z + k * (1 if c > 0 else -1) * max(abs(c), .2)]
    P = [[pt(t, a) for a in A] for t in ts]
    def col(i, j, p):
        t, s = ts[i], math.sin(A[j]); a, b = vn(p, .7, 53), vn(p, 2.6, 54); c = mix(WB, WB2, smooth(.0, 1, s) * .7); c = mix(c, WD, smooth(-.1, -.8, s) * .55); c = c * (.82 + .36 * b); c = mix(c, WD, smooth(.55, .75, a) * .35)
        c = mix(c, WL, smooth(.62, .74, vn(p, 1.5, 55)) * smooth(.3, .7, a) * .5 + smooth(.06, .0, t) * smooth(.2, -.8, s) * .5); d = math.hypot((p[0] - ex) / 1.9, (p[1] - ey) / 1.35); return mix(c, WD * .7, smooth(.75, .3, d) * .8)
    m.grid(P, col, lambda i, j: (0, smooth(.42, 1, ts[i])), close_v=True); m.face([m.vert(p) for p in P[0]], WB)
    for s in (1, -1):         # flukes
        rows = []
        for t in np.linspace(0, 1, 14): z = s * t * 7.4; rows.append([[-23.0 - .5 * t - 3.6 * t ** 1.8, .15, z], [-24.4 - 3.4 * t ** 1.5, .30 * (1 - t), z], [-26.4 + 1.3 * math.exp(-t * 7) - 1.6 * t ** 1.3, 0, z]])
        m.grid(rows, lambda i, j, p: mix(WB, WD, j * .3), lambda i, j: (0, 1))
    return m.bake_ao(2.2, .5, 12)
def whale_jaw():      # hinge at the origin, reaching +X
    m = Mesh(); L = 13.6; S = [(0, 0, .8, 1.5), (2, -.15, .75, 1.3), (5, -.2, .56, .80), (9, -.02, .46, .56), (12.6, .12, .36, .40), (L, .2, .10, .12)]
    shell(m, S, lambda p, u, t: mix(mix(WB, WL, smooth(.05, .5, t) * .75), H("ece0cc"), smooth(.25, .8, u + (vn(p, 2, 3) - .5)) * .7), 20, 61, .05)
    for i in range(20):
        for s in (1, -1): x = 3.6 + i * .48; y = ip(x, [(2, .5), (5, .3), (9, .4), (13, .42)]); m.tube([[x, y - .1, s * .3], [x - .05, y + .42, s * .34]], [.13, .03], H("fff2dc"), 6)
    return m
def whale_fin():      # root at the origin, hanging to -Y
    m = Mesh(); n, k = 26, 12
    def pt(t, u): w = ip(t, [(0, 1.6), (.2, 1.9), (.55, 1.75), (.85, 1.1), (1, .25)]); x = -.6 * t * 9 * .45 + (u - .5) * 2 * w; return [x + .12 * math.sin(t * 40) * (u < .08) + .25 * math.sin(t * 30) * (u < .02), -9.0 * t + .25 * math.sin(u * math.pi), 0]
    for s in (1, -1): m.grid([[(lambda p: [p[0], p[1], s * (.55 * (1 - .75 * t) * math.sin(math.pi * u) ** .6 + .02)])(pt(t, u)) for u in np.linspace(0, 1, k)] for t in np.linspace(0, 1, n)], lambda i, j, p: mix(mix(WB2, WB, vn(p, 1.4, 5)), WL, smooth(.62, .8, vn(p, 2.2, 6)) * .6) * (.8 + .3 * vn(p, 4, 7)), lambda i, j: (1, i / (n - 1)))
    return m
def whale_eye():
    m = Mesh(); m.ellipsoid([0, 0, 0], [.52, .42, .3], lambda p: mix(H("7a3c14"), H("c87828"), smooth(.0, .3, abs(p[0]))), 10, 16, emit=.10); m.ellipsoid([.03, 0, .22], [.21, .24, .12], H("060508"), 7, 10); m.ellipsoid([.16, .16, .30], [.09, .07, .04], H("fff6e0"), 5, 8, emit=.8)
    for s in (1, -1): m.tube([[-.85, .02 * s, .02], [-.45, .36 * s, .22], [.05, .47 * s, .26], [.5, .30 * s, .2], [.86, 0, .02]], [.05, .19, .22, .17, .05], mix(WB, WD, .5 if s > 0 else .3), 8)
    return m


# ==================================================================== the lantern jelly: UV is texture space for shaders/medusa.gdshader
def flat(m):  # keep raw uv
    return m
def bell(R=15.0, Ht=8.2, lobes=16):
    m = Mesh(); n, q = 34, 192
    def pt(i, j):
        v = i / n; a = TAU * j / q; f = abs(math.sin(a * lobes / 2)); rr = R * math.sin(min(v * 1.12, 1) * math.pi / 2) ** .92; y = Ht * math.cos(min(v * 1.02, 1) * math.pi / 2) ** .8
        k = smooth(.72, 1, v); rr *= 1 + .035 * f * k + .015 * math.sin(a * 5 + v * 4); y -= k * (1.9 * f ** .7 + .8) + .35 * math.sin(a * 3 + 1) * v; return [rr * math.cos(a), y, rr * .62 * math.sin(a)]
    m.grid([[pt(i, j) for j in range(q + 1)] for i in range(n + 1)], H("ffffff"), lambda i, j: (j / q, i / n)); return m
def core():
    m = Mesh(); g = np.random.default_rng(3); m.ellipsoid([0, -1.2, 0], [2.6, 1.7, 1.8], H("ffffff"), 14, 24, rig=(0, 0))
    def branch(p, d, r, k):
        e = p + d * (.85 + .75 * r); m.tube([p, (p + e) / 2 + g.normal(size=3) * .12, e], [.13 * r, .10 * r, .075 * r], H("ffffff"), 5, rig=lambda t: (1, k / 7 + t / 7))
        if k < 6:
            for s in ((-1, 1) if g.random() < .42 or k == 1 else (g.choice([-1, 1]),)): ang = s * g.uniform(.12, .42); c, q = math.cos(ang), math.sin(ang); branch(e, np.array([d[0] * c - d[1] * q, d[0] * q + d[1] * c + .02, d[2] * .9]), r * .84, k + 1)
    for i in range(15): a = math.pi * (i + .5) / 15 + g.uniform(-.06, .06); branch(np.array([math.cos(a) * 1.5, -1.0 + math.sin(a) * .8, .9 * math.sin(i * 2.1)]), np.array([math.cos(a) * 1.25, math.sin(a) * .62, .3 * math.sin(i * 1.7)]), 1.0, 0)
    return m
def frill(L=17.0, W=1.7, seed=0, ruff=1.0):
    """An oral arm: a hanging ribbon whose edges are longer than its spine. UV.y down, UV.x across."""
    m = Mesh(); n, k = 130, 13; g = np.random.default_rng(seed); ph = g.uniform(0, 6, 5)
    def pt(i, j):
        t = i / n; u = j / (k - 1) * 2 - 1; w = W * (ip(t, [(0, .55), (.12, 1.0), (.35, 1.1), (.7, .7), (1, .08)])) * (1 + .22 * math.sin(t * 21 + ph[0])); e = abs(u) ** 2.2
        x = u * w + e * ruff * .42 * math.sin(t * 74 + ph[1] + (u > 0) * 2) ; z = e * ruff * .85 * math.sin(t * 58 + ph[2] + (u > 0) * 1.7) + .3 * math.sin(u * 3 + t * 9); return [x, -L * t + e * .25 * math.sin(t * 66 + ph[3]), z]
    m.grid([[pt(i, j) for j in range(k)] for i in range(n + 1)], H("ffffff"), lambda i, j: (j / (k - 1), i / n)); return m
def threads():     # one unit thread, instanced: x -.5..,.5 across, y 0..-1 down
    m = Mesh(); n = 46; m.grid([[[s, -i / n, 0] for s in (-.5, .5)] for i in range(n + 1)], H("ffffff"), lambda i, j: (j, i / n)); return m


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


JOBS = {"grave_mast": lambda: mast(), "grave_bow": lambda: bow(), "grave_ribs": lambda: ribs(),
        "anvil_crab": lambda: {"Body": crab_body(), "Eye": crab_eye(), "Upper": crab_leg(5.6, 1.25, 1.15, 71), "Palm": crab_palm(), "Thumb": crab_thumb(), "Femur": crab_leg(7.2, 1.0, .82, 72), "Shin": crab_leg(5.6, .84, .66, 73), "Foot": crab_leg(6.6, .72, .1, 74, True)},
        "old_whale": lambda: {"Body": whale_body(), "Jaw": whale_jaw(), "Fin": whale_fin(), "Eye": whale_eye()},
        "lantern_jelly": lambda: {"Bell": bell(), "Core": core(), "FrillA": frill(17, 1.75, 1), "FrillB": frill(13, 1.35, 2), "FrillC": frill(21, 1.2, 3), "Collar": frill(5.0, 1.5, 4, 1.3), "Thread": threads()}}
if __name__ == "__main__":
    want = sys.argv[1:]
    for k in JOBS:
        if want and not any(k.startswith(w) for w in want): continue
        r = JOBS[k](); export(k, r if isinstance(r, dict) else {k: r})
