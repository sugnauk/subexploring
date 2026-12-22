"""The City Octopus and everything it wears, holds and suffers from.  python3 art/blender/octopus.py [name-prefix ...]
Head space: facing -X, eye at EYE, front of the animal toward +Z. Everything is seated on surf(x, y), so nothing floats.
Lids: UV.x = 2, UV.y = signed travel in units of 4 m from shut to wide open (rig 10 in creature.gdshader)."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from giants import *
SEA, SEA2, RUST_, PLUM, SHADE, LILAC = H("6c9a4a"), H("23564c"), H("c27a3a"), H("6a3a5c"), H("14242e"), H("d6bcd0")
TOP = [(-19, -10.8), (-16, -8.6), (-13, -5.6), (-10.5, -2.6), (-8.2, .2), (-6, 2.7), (-3, 4.5), (0, 5.5), (4, 6.6), (8, 8.0), (12, 9.2), (17, 9.4), (22, 8.2), (27, 5), (31, 0), (34, -8)]
LOW = [(-19, -11.6), (-16, -12.4), (-13, -13.2), (-10, -13.8), (34, -14.4)]
EYE = (-3.0, .3); EW, EH = 3.3, 1.55
top, low = (lambda x: ip(x, TOP)), (lambda x: ip(x, LOW))
def fold(x, y):      # the web between the arms: deep curtains that deepen toward the ground
    w = smooth(-.5, -6.5, y + max(0, 3 - x) * .35) * smooth(-17, -9, x); return w, math.sin(x * .74 + 1.7 * math.sin(y * .22 + x * .12))
def surf(x, y, detail=True):
    T, B = top(x), low(x); mid = -2.0 if T > 1 else (T + B) / 2; up = T - mid; t = (y - mid) / up if y > mid else 0; dep = min(8.0, 1.6 + (x + 19) * .55) * smooth(34, 24, x) + .3
    z = dep * max(0, 1 - t * t) ** .55 + max(0, mid - y) * .20
    if detail:
        w, f = fold(x, y); z += w * 2.1 * (abs(f) ** .7 * (1 if f > 0 else -1)); d = math.hypot((x - EYE[0]) / 5.4, (y - EYE[1]) / 3.6)
        z += .75 * math.exp(-((d - .98) / .20) ** 2) * smooth(-2.6, 1.5, y - EYE[1] + 1) + .30 * math.exp(-((d - 1.4) / .13) ** 2)                 # brow roll and the crease beyond it
        z += 1.0 * (vn((x, y, 0), .42, 5) - .5) + .42 * (vn((x, y, 0), 1.1, 6) - .5)
    return z
def tone(p, up=.5):
    a, b, c = vn(p, .30, 1), vn(p, .85, 2), vn(p, 2.2, 3); col = mix(SEA2, SEA, smooth(.25, .75, a * .5 + up * .6)); col = mix(col, RUST_, smooth(.50, .66, b * .7 + c * .3) * .75); col = mix(col, PLUM, smooth(.56, .74, vn(p, .42, 4)) * .65); return col
def head():
    m = Mesh(); n, q = 128, 78; P = []
    for i in range(n + 1):
        x = -19 + 53 * i / n; T, B = top(x), low(x); row = []
        for j in range(q + 1):
            t = j / q
            if t < .9: y = B + (T - B) * (t / .9) ** .92; row.append([x, y, surf(x, y)])
            else: k = (t - .9) / .1; row.append([x, T + .35 * math.sin(k * math.pi) + .3 * vn((x, 0, 0), 1.2, 7), surf(x, T) - 5.5 * k])        # rolls over the back
        P.append(row)
    def col(i, j, p):
        x, y = p[0], p[1]; h = (y - low(x)) / (top(x) - low(x) + .01); c = tone((x, y, 0), h); w, f = fold(x, y); c = mix(c, PLUM * .32, w * smooth(.25, -.6, f) * .95); c = mix(c, SHADE, smooth(.42, .0, h) * .6)
        d = math.hypot((x - EYE[0]) / 5.4, (y - EYE[1]) / 3.6); c = mix(c, H("c99a4c"), smooth(1.5, .8, d) * .55); return c * (1 - .35 * math.exp(-((d - 1.2) / .07) ** 2))
    m.grid(P, col, lambda i, j: (0, 0)); g = np.random.default_rng(12)
    for i in range(520):        # moss cushions and warts: the outline is never clean
        x = g.uniform(-17.5, 28); T, B = top(x), low(x); k = g.random(); y = T - (T - B) * (k ** 2.2 * .8) if i % 3 else T - g.uniform(0, .5)
        if ((x - EYE[0]) / 4.4) ** 2 + ((y - EYE[1]) / 2.7) ** 2 < 1.05 or fold(x, y)[0] > .6 and fold(x, y)[1] < .2: continue
        r = g.uniform(.16, .46) * (1.25 if i % 3 == 0 else 1); z = surf(x, y); w = g.random() < .22; m.ellipsoid([x, y, z - r * .15], [r * 1.25, r * .85, r * .8], (lambda p, a=mix(RUST_, H("e0a868"), g.random()) if w else mix(SEA2, H("86b04e"), g.random()), y0=y, r0=r: a * (.72 + .5 * smooth(-r0, r0, p[1] - y0))), 5, 7)
    for i in range(11):         # horned brow
        x = -8.0 + i * 1.08; y = min(top(x) - .15, EYE[1] + 3.4 + .28 * (x + 8)); s = (.8 + 1.5 * math.exp(-((x + 1.5) / 3.0) ** 2)) * g.uniform(.85, 1.15); z = surf(x, y); m.tube([[x, y - .45, z - .3], [x + .3 * s, y + .75 * s, z + .35], [x + 1.05 * s, y + 1.25 * s, z + .15]], [.58 * s ** .5, .36 * s ** .5, .04], lambda t, a: mix(mix(SEA2, PLUM, .6), H("eab48a"), t ** 1.5), 8)
    m.tube([[-9.0 + .55 * k, -3.0 + .30 * k + .3 * math.sin(k * 1.1), surf(-9.0 + .55 * k, -3.0 + .30 * k) + .05] for k in range(8)], [.05] + [.2] * 6 + [.05], H("d8a89a"), 6)                          # an old scar
    return m.bake_ao(2.4, .55, 14)

ZE = surf(EYE[0], EYE[1], False) - 1.55; BR = (3.5, 2.5, 2.15)       # eyeball centre depth and radii
bz = lambda x, y: ZE + BR[2] * math.sqrt(max(0, 1 - (x / BR[0]) ** 2 - (y / BR[1]) ** 2))
seam = lambda x: -.42 - .10 * x + .10 * x * x * .4                                                    # where the lids meet, corner to corner
def lid(up):
    m = Mesh(); nx, nv = 46, 15; s = 1 if up else -1
    def pt(i, j):
        u = -1 + 2 * i / nx; v = j / nv; x = u * (EW + 1.35 * v); arc = max(0, 1 - u * u); y0 = seam(max(-EW, min(EW, x))); reach = (3.7 if up else 2.9) * arc ** .55 * v ** .9; y = y0 + s * reach
        lipz = bz(x * .98, max(-2.2, min(2.2, y))) + .34; zz = max(lipz * (1 - v ** 2.5) + v ** 2.5 * (surf(EYE[0] + x, EYE[1] + y) - .15), -99); zz += .24 * math.sin(v * 15.5 + 1.2) * (1 - v) * arc + .28 * math.exp(-(v / .07) ** 2) * arc ** .3
        return [EYE[0] + x, EYE[1] + y, zz]
    def travel(i, j): u = -1 + 2 * i / nx; v = j / nv; return s * (2.25 if up else 1.35) * max(0, 1 - u * u) ** .8 * (1 - v) ** 1.25 / 4
    def col(i, j, p): v = j / nv; c = mix(mix(H("8a5a48"), H("6c7a4a"), smooth(0, .6, v)), tone(p, .7), smooth(.6, 1, v)); return c * (.42 + .72 * (.5 + .5 * math.sin(v * 15.5 + 1.2 - .8 * s))) if j else H("e8b07a")
    m.grid([[pt(i, j) for j in range(nv + 1)] for i in range(nx + 1)], col, lambda i, j: (2, travel(i, j))); return m
def eyeball():
    m = Mesh(); A = np.linspace(0, TAU, 60, endpoint=False)
    def col(i, j, p):
        t = i / 23; f = .5 + .5 * math.sin(j * 2.51 + 2.2 * math.sin(i * .5)) * math.sin(j * .84 + i * .35); c = mix(H("ffd84a"), H("f0941a"), smooth(.10, .55, t)); return mix(mix(c, H("a8480c"), smooth(.5, .95, t)), H("6a2606"), f * smooth(.12, .5, t) * .6)
    m.grid([[[EYE[0] + BR[0] * t * math.cos(a), EYE[1] + BR[1] * t * math.sin(a), ZE + BR[2] * math.sqrt(max(0, 1 - t * t))] for a in A] for t in np.linspace(.01, 1, 24)], col, close_v=True, emit=.30); return m
def pupil():
    m = Mesh(); X = np.linspace(-2.35, 2.35, 41); y = lambda x: .20 * math.sin(x * 1.35 + .4) - .1 - .08 * x; h = lambda x: (.46 + .09 * math.sin(x * 3.1 + 1)) * (1 - (abs(x) / 2.36) ** 3.2)
    m.grid([[[EYE[0] + x, EYE[1] + y(x) + h(x) * s, bz(x, y(x) + h(x) * s) + .05] for s in np.linspace(-1, 1, 7)] for x in X], H("06060a"))
    for x, yy, a, b in ((-1.25, .62, .30, .12), (.55, .52, .14, .07)): m.ellipsoid([EYE[0] + x, EYE[1] + yy, bz(x, yy) + .08], [a, b, .05], H("fff6d8"), 6, 12, emit=.85)
    return m

def cup(m, c, d, e, s, g):          # a fleshy disc with a small dark well
    f = np.cross(d, e); k = 16; ring = lambda q, h: [(np.array(c) + d * h * s + (e * math.cos(b) + f * math.sin(b)) * q * s).tolist() for b in np.linspace(0, TAU, k, endpoint=False)]; t = g.uniform(.9, 1.08)
    C = [H("5c3a52"), H("b48ca4"), H("eadbe2"), H("e2cdd8"), H("cdb0c0"), H("b793ab"), H("8a6480"), H("4a2a42")]
    m.grid([ring(.90, -.35), ring(1.04, .10), ring(.98, .34), ring(.78, .40), ring(.52, .30), ring(.30, .24), ring(.20, .10), ring(.04, .02)], lambda i, j, p: C[i] * t * (1 - .06 * (j % 2)), close_v=True)
def arm(L=42.0, r0=1.75, seed=1, SEG=20):
    m = Mesh(); g = np.random.default_rng(seed); R = lambda t: r0 * (1 - t) ** .74 + .08; N = 150; A = np.linspace(0, TAU, SEG, endpoint=False)
    def col(i, j, p):
        u = math.sin(A[j]); x = i / (N - 1) * L; c = tone((x, u * 2, math.cos(A[j]) * 2), .5 + u * .5); c = mix(c, PLUM * .7, smooth(.35, -.15, u) * .85); return mix(c, H("8a5c78"), smooth(-.2, -.7, u) * .8)
    m.grid([[[t * L, R(t) * (1 + .16 * (vn((t * L * 1.2, math.sin(a) * 2, math.cos(a) * 2), 1.0, seed) - .5) * (math.sin(a) > -.1)) * math.sin(a), R(t) * math.cos(a)] for a in A] for t in np.linspace(0, 1, N)], col, close_v=True); x = 1.4; k = 0
    while x < L * .985:          # two rows, staggered, sized unevenly
        r = R(x / L); s = r * .42 * g.uniform(.86, 1.06)
        for a, o in ((-1.34, .5), (-.62, 0)): sx = x + o * s * 2.0; cup(m, [sx, r * .96 * math.sin(a), r * .96 * math.cos(a)], np.array([0, math.sin(a), math.cos(a)]), np.array([1.0, 0, 0]), s * (1 if o == 0 else .9), g)
        x += s * 2.16
    for i in range(330):         # moss along the back
        x = L * g.random() ** 1.15; r = R(x / L); a = g.normal(1.45, .52); q = r * g.uniform(.10, .26) + .03; m.ellipsoid([x, r * math.sin(a), r * math.cos(a)], [q * 1.5, q * .9, q], mix(SEA2, H("8cb452"), g.random() ** 1.3) if g.random() > .16 else RUST_, 4, 6)
    for x, a0, k in ((4.5, .55, .40), (6.8, .38, .26), (8.3, .72, .20), (13.6, .50, .38), (15.6, .72, .22), (21.5, .46, .36), (23.2, .70, .24), (28.5, .52, .34), (33, .5, .34), (36.6, .5, .32)):       # few rings, in families
        r = R(x / L); q = r * k; P = lambda u, v, h: [x + u * 1.3, (r * 1.03 + h) * math.sin(a0 + v / r), (r * 1.03 + h) * math.cos(a0 + v / r)]
        m.grid([[P(t * q * math.cos(b), t * q * math.sin(b), .08 - .06 * (t > 1.3)) for b in np.linspace(0, TAU, 18, endpoint=False)] for t in (.02, .60, 1.25, 1.55)], lambda i, j, p: [H("2c1626"), H("a8682c"), H("c88a3c"), RUST_ * .8][i], close_v=True)
        for w in range(9): b0, b1 = TAU * w / 9 + .06, TAU * (w + 1) / 9 - .06; m.grid([[P(t * q * math.cos(b), t * q * math.sin(b), .11) for b in (b0, (b0 + b1) / 2, b1)] for t in (.66, 1.02)], H("5a38e8"), emit=.42)
    return m

SUN = H("d8c49a")
def temple(m, x, y, z, w=6.0, h=4.2, n=3, seed=0, roof=True):
    """Arcade front on a stepped base; stands where you put its feet."""
    g = np.random.default_rng(seed); m.on(STONE); m.box([x - w / 2 - .5, y - 1.6, z - 2.2], [x + w / 2 + .5, y, z + 1.0], ST2); m.box([x - w / 2, y, z - 2.0], [x + w / 2, y + h * 1.05, z - 1.5], ST2 * .5)
    for i in range(n + 1):
        cx = x - w / 2 + w * i / n; m.box([cx - .36, y, z - .3], [cx + .36, y + h * .6, z + .3], SUN * g.uniform(.8, 1.05)); m.box([cx - .5, y + h * .58, z - .42], [cx + .5, y + h * .66, z + .42], SUN)
    r = w / n / 2
    for i in range(n):
        cx = x - w / 2 + w * (i + .5) / n
        for k in range(7):
            a, b = math.pi * k / 7 + .02, math.pi * (k + 1) / 7 - .02; q = [[cx + rr * math.cos(t), y + h * .66 + rr * math.sin(t) * .8] for rr, t in ((r - .34, a), (r + .3, a), (r + .3, b), (r - .34, b))]; f = [m.vert([*p, z + .32]) for p in q]; e = [m.vert([*p, z - .32]) for p in q]; c = SUN * g.uniform(.78, 1.08)
            m.face(f, c, False); m.face(e[::-1], c, False); [m.face([f[k2], e[k2], e[(k2 + 1) % 4], f[(k2 + 1) % 4]], c * .85, False) for k2 in range(4)]
    if roof: m.box([x - w / 2 - .7, y + h * 1.05, z - 2.0], [x + w / 2 + .7, y + h * 1.18, z + .7], SUN); m.box([x - w / 2 - .3, y + h * 1.18, z - 1.8], [x + w * .1, y + h * 1.42, z + .4], ST)
def pillar(m, x, y, z, h, s=.5, cap=True):
    m.on(STONE); m.box([x - s * 1.6, y - .8, z - s * 1.6], [x + s * 1.6, y + s * .7, z + s * 1.6], ST); m.lathe([(s * .7 + (h - s * .7) * t, s * (1 - .1 * t)) for t in np.linspace(0, 1, 6)], lambda i, j, p: SUN * (1.05 if j % 2 else .72), [x, y, z], n=16)
    if cap: m.box([x - s * 1.6, y + h, z - s * 1.6], [x + s * 1.6, y + h + s, z + s * 1.6], SUN)
def moss_on(m, pts, seed=0):
    g = np.random.default_rng(seed); m.on(PLAIN)
    for p in pts:
        for _ in range(5): r = g.uniform(.2, .5); m.ellipsoid(np.array(p) + [g.uniform(-1.3, 1.3), g.uniform(0, .15), g.uniform(-.6, .4)], [r * 1.6, r * .5, r], mix(H("6f9a3a"), H("2c5a3a"), g.random()), 4, 6)
        for _ in range(9): q = np.array(p) + [g.uniform(-1.3, 1.3), 0, g.uniform(-.3, .7)]; l = g.uniform(.5, 1.9); m.tube([q, q + [.05, -l * .5, .1], q + [g.uniform(-.1, .1), -l, .12]], [.11, .09, .02], lambda t, a: mix(H("7a9c3a"), H("2c5a3a"), t), 4)
def coral_on(m, p, col, s=1.0, seed=0):
    g = np.random.default_rng(seed); m.on(PLAIN)
    for _ in range(9): a = g.uniform(-1, 1); q = np.array(p) + [a * .5 * s, 0, 0]; e = q + [a * 1.1 * s, g.uniform(.8, 1.6) * s, g.uniform(-.3, .3)]; m.tube([q, (q + e) / 2 + [a * .1, .1, 0], e], [.13 * s, .10 * s, .08 * s], lambda t, u: mix(col * .7, col * 1.25, t), 5, emit=.12)
def slab(m, x, y, z, w, h, d, g, tilt=0.0, col=None):
    k = len(m.v); m.on(STONE); m.box([-w, -h, -d], [w, h, d], (ST if col is None else col) * g.uniform(.82, 1.14)); c, s = math.cos(tilt), math.sin(tilt)
    m.v[k:] = [(lambda p: [x + p[0] * c - p[1] * s, y + p[0] * s + p[1] * c, z + p[2]])(np.array(v) + g.uniform(-.06, .06, 3)) for v in m.v[k:]]
def town():
    m = K(); g = np.random.default_rng(5); seat = lambda x, d=0: top(x) - d
    for x0, x1, d, z0 in ((3.2, 30, 0.2, 0), (6.4, 27, 2.6, 0), (9.6, 23, 5.0, 0)):              # terraces laid in courses across the shoulder
        x = x0
        while x < x1: w = g.uniform(.55, 1.15); y = seat(x, d); slab(m, x + w, y, surf(x + w, y) - .3, w * .96, g.uniform(.34, .5), 1.0, g, g.uniform(-.05, .05), SUN if d < 1 else None); x += w * 2
    for i in range(9): slab(m, 4.6 + i * .62, seat(4.6) - 2.5 + i * .42, surf(4.6 + i * .62, seat(4.6) - 2.5 + i * .42) + .5 - .05 * i, 1.0, .20, .8, g, 0, SUN)                                              # a stair that climbs its neck
    def court(x, d, w, h, n, s, roof): y = seat(x, d); temple(m, x, y, surf(x, y) + .2, w, h, n, s, roof)
    court(10.6, 3.4, 5.6, 3.8, 3, 1, True); court(17.4, 4.6, 6.6, 4.0, 3, 3, True); court(24.0, 3.0, 5.0, 3.6, 2, 6, False); court(20.8, -1.2, 6.8, 4.6, 3, 8, True)
    for x, h, s in ((2.2, 2.8, .40), (3.9, 3.5, .44), (5.6, 2.4, .42), (6.9, 3.9, .46), (24.6, 4.0, .46), (26.4, 2.4, .42)): pillar(m, x, seat(x, .3), surf(x, seat(x, .6)) - .8, h, s)
    X, Y, R = 13.2, seat(13.2) + .5, 3.7; Z = surf(13.2, seat(13.2)) - 3.2; m.on(STONE); m.lathe([(-1.6, R + .6), (0, R + .6), (.05, R), (2.2, R), (2.3, R + .4), (2.75, R + .4), (2.75, R)], lambda i, j, p: SUN * (1.02 if j % 2 else .84), [X, Y, Z], n=30, sm=False)
    for k in range(10):            # the observatory: half its dome is gone, the telescope still looks up
        a0, a1 = math.pi * (.99 - k * .072), math.pi * (.99 - (k + .88) * .072); m.on(BRASS if k % 3 == 1 else STONE); hg = 1 if k < 6 else max(.18, .66 - .16 * (k - 6))
        m.grid([[[X + R * math.cos(a) * math.cos(b), Y + 2.75 + R * .95 * math.sin(b), Z + R * abs(math.sin(a)) * math.cos(b)] for a in (a0, (a0 + a1) / 2, a1)] for b in np.linspace(0, math.pi / 2 * hg, 8)], lambda i, j, p: (SUN if k % 3 != 1 else H("76b096")) * (.82 + .05 * i))
    m.on(BRASS); m.tube([[X + .3, Y + 3.0, Z + .8], [X + 2.8, Y + 6.2, Z + 1.3]], [.60, .46], H("86a884"), 12); m.tube([[X + 2.7, Y + 6.1, Z + 1.28], [X + 3.0, Y + 6.45, Z + 1.34]], [.62, .62], GOLD_, 12)
    drips = [[x, seat(x, d) + .4, surf(x, seat(x, d)) + .7] for x, d in ((9, 1.0), (12, 1.0), (16, 1.4), (19, 1.2), (22, .6), (25, 1.0), (7, .4), (14, 3.2), (20, 4.0), (11, 5.0), (17, 6.0))]; moss_on(m, drips + [[X - 2, Y + 2.6, Z + 3.4], [X + 2.4, Y + 2.4, Z + 3.2]], 3)
    for x, d, c, s, k in ((8.6, .4, H("f0803a"), 1.0, 1), (15.8, .3, H("b050e8"), 1.0, 2), (21.6, 1.6, H("f0783a"), .9, 3), (18.4, 4.9, H("b050e8"), .9, 4), (5.0, -.1, H("e8622c"), .7, 5), (26, 1.0, H("b050e8"), 1.0, 6)): coral_on(m, [x, seat(x, d), surf(x, seat(x, d)) + .6], c, s, k)
    return m.bake_ao(1.2, .5, 10)
GOLD_ = H("d8aa4a")
def block(k):
    m = K().on(STONE); g = np.random.default_rng(20 + k); m.box([-.8 + .15 * k, -.42, -.5], [.75, .40 + .06 * k, .5], SUN); m.v = [(np.array(v) + g.uniform(-.17, .17, 3)).tolist() for v in m.v]
    if k == 1: m.box([-.3, .3, -.3], [.4, .62, .35], ST)
    return m
def anchor():
    """Admiralty anchor, fluke first in the flesh: origin where the shank leaves the skin, ring up."""
    m = K().on(RUST); C, C2 = H("9a5638"), H("6a3a34"); m.tube([[0, -1.3, 0], [0, 0, 0], [0, 2.9, 0]], [.30, .24, .19], C, 8); m.tube([[-1.5, 2.45, .1], [0, 2.55, .1], [1.5, 2.45, .1]], [.11, .18, .11], C2, 7); [m.ellipsoid([s * 1.55, 2.45, .1], .22, C, 6, 8) for s in (-1, 1)]
    m.torus([0, 3.35, 0], .46, .12, C, 2, 18, 6); m.tube([[-1.7, -.35, 0], [-1.05, -1.05, 0], [0, -1.35, 0], [1.05, -1.05, 0], [1.7, -.35, 0]], [.08, .24, .30, .24, .08], C2, 8)
    for s in (-1, 1): m.face([m.vert(p) for p in ([s * 1.85, .05, 0], [s * 1.0, -.45, .35], [s * 1.05, -.75, 0], [s * 1.0, -.45, -.35])], C)
    chain(m, [.1, 3.7, .1], [1.9, 2.6, .5], .5, .30, .08, C2); m.on(PLAIN); g = np.random.default_rng(4)
    for _ in range(22): t = g.uniform(-.2, 2.6); r = g.uniform(.08, .17); m.ellipsoid([g.uniform(-.2, .2), t, g.uniform(.1, .26)], r, mix(H("d8d0c4"), H("8a94a8"), g.random()), 5, 7, sm=False)
    return m.bake_ao(.5, .4, 8)
def ring():
    """The piece of carved ring it holds up: origin at the grip, its right-hand end."""
    m = K().on(STONE); g = np.random.default_rng(7); R = 7.2; a0, a1 = 1.02, 2.62; C = np.array([-R * math.cos(1.18), -R * math.sin(1.18), 0]); n = 11
    for i in range(n):
        a, b = a0 + (a1 - a0) * i / n + .010, a0 + (a1 - a0) * (i + 1) / n - .010
        for r0, r1, z in ((R - 1.7, R - 1.35, 1.25), (R - 1.35, R - .15, 1.0), (R - .15, R + .25, 1.25), (R + .25, R + .8, .95)):
            q = [[C[0] + r * math.cos(t), C[1] + r * math.sin(t)] for r, t in ((r0, a), (r1, a), (r1, b), (r0, b))]; f = [m.vert([*p, z]) for p in q]; e = [m.vert([*p, -z]) for p in q]; c = SUN * g.uniform(.82, 1.08); m.face(f, c, False); m.face(e[::-1], c, False); [m.face([f[k], e[k], e[(k + 1) % 4], f[(k + 1) % 4]], c * .85, False) for k in range(4)]
        t = (a + b) / 2
        if i not in (4, 5): u, v = np.array([-math.sin(t), math.cos(t), 0]), np.array([math.cos(t), math.sin(t), 0]); p = C + (R - .75) * v + [0, 0, 1.02]; k = i % 3; m.beam(p - v * .38, p + v * .38, .12, .10, ST2 * .5); m.beam(p + v * (.3 if k else -.3), p + v * (.05 if k == 1 else .3) + u * .3, .11, .10, ST2 * .5); m.beam(p - v * .05, p - v * .3 - u * .28, .11, .10, ST2 * .5)
    t = a0 + (a1 - a0) * 5 / n; p = C + [(R - .6) * math.cos(t), (R - .6) * math.sin(t), 1.2]; m.on(BRASS); m.torus(p, 1.02, .16, SUN, 2, 28, 7); m.torus(p, .36, .10, SUN, 2, 16, 5); m.ellipsoid(p + [0, 0, -.06], [1.0, 1.0, .08], ST2 * .7, 5, 20)
    for i in range(8): b = i * TAU / 8; m.tube([p, p + [.95 * math.cos(b), .95 * math.sin(b), 0]], .06, SUN, 5)
    moss_on(m, [C + [(R + .6) * math.cos(t), (R + .6) * math.sin(t), .5] for t in np.linspace(1.1, 2.5, 7)] + [C + [(R - 1.6) * math.cos(t), (R - 1.6) * math.sin(t), .5] for t in (1.15, 1.4, 1.9, 2.4)], 9); coral_on(m, C + [(R + .8) * math.cos(2.3), (R + .8) * math.sin(2.3), 0], H("f07038"), .9, 5); return m.bake_ao(1, .5, 10)
def column():
    m = K(); m.on(STONE); g = np.random.default_rng(3); [slab(m, 0, .45 + .8 * i, 0, 2.5 - .35 * i, .42, 2.1 - .3 * i, g, 0, ST) for i in range(3)]
    m.lathe([(2.5 + t * 8.8, 1.42 - .012 * t * 10) for t in np.linspace(0, 1, 12)], lambda i, j, p: (SUN if j % 2 else ST2 * .8) * (.93 + .07 * (i % 3)), n=28); slab(m, .1, 11.5, 0, 1.2, .35, 1.1, g, .12, SUN); moss_on(m, [[0, 11.4, 1.0], [-.5, 7.5, 1.3], [1, 2.6, 1.2], [-1.4, 2.4, 1.3]], 2); coral_on(m, [1.9, 2.2, 1.2], H("b050e8"), .8, 4); return m.bake_ao(1, .45, 8)
JOBS = {"titan_head": lambda: {"Head": head(), "Eye": eyeball(), "Pupil": pupil(), "LidA": lid(True), "LidB": lid(False), "Town": town()}, "titan_arm": lambda: {"Arm": arm()}, "ruin_block": lambda: {"A": block(0), "B": block(1), "C": block(2)}, "ruin_ring": ring, "ruin_pillar": column, "ruin_anchor": anchor}
if __name__ == "__main__":
    want = sys.argv[1:]
    for k in JOBS:
        if want and not any(k.startswith(w) for w in want): continue
        r = JOBS[k](); export(k, r if isinstance(r, dict) else {k: r})
