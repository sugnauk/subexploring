"""Lantern Harbour: timber piles, a steel berth cradle, hanging lamps and the keel of a moored trawler."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
H = hexc; m, lamps = Mesh(), Mesh(); rng = np.random.default_rng(4)
W0, W1, W2, ST, RU, YE = H("6b4a30"), H("8f6a44"), H("4a3324"), H("5c7078"), H("9a5230"), H("e8ae22")
def pile(x, z, y0, y1, r=.38):
    n = 12; pts = [[x + rng.normal(0, .02), y0 + (y1 - y0) * i / n, z] for i in range(n + 1)]
    m.tube(pts, [r * rng.uniform(.93, 1.06) for _ in pts], lambda t, a: mix(H("4d6a34"), mix(W0, W1, .5 + .5 * math.sin(a * 5)), smooth(.15, .6, t + .1 * math.sin(a * 3))), 9)
    for y in np.arange(y0 + 1.2, y1, 3.1): m.tube([[x, y, z], [x, y + .22, z]], r * 1.12, ST * .8, 9)
    for _ in range(14):
        a = rng.uniform(0, 6.28); y = rng.uniform(y0, y0 + (y1 - y0) * .8); m.ellipsoid([x + math.cos(a) * r, y, z + math.sin(a) * r], rng.uniform(.06, .13), H("d8d4c0"), 4, 6)
# local origin = berth centre; surface is 6 m above
for x in (-8.5, -3, 3, 8.5):
    for z in (-2.6, -6.5): pile(x, z, -11.5, 7.5)
for z in (-2.6, -6.5): m.box([-9.6, 4.6, z - .22], [9.6, 5.1, z + .22], W1); m.box([-9.6, -3.4, z - .18], [9.6, -3.0, z + .18], W0)
for x0, x1 in ((-8.5, -3), (-3, 3), (3, 8.5)):
    m.tube([[x0, -3.2, -2.5], [x1, 4.6, -2.5]], .14, W0, 6); m.tube([[x1, -3.2, -2.9], [x0, 4.6, -2.9]], .14, W2, 6)
for i in range(26): m.box([-9.6 + i * .74, 5.1, -7.2], [-9.6 + i * .74 + .66, 5.3, -1.6], mix(W0, W1, rng.random()))
# berth cradle
for z in (-1.7,): m.box([-5, -2.75, z - .3], [5, -2.4, z + .3], YE); 
for x in (-3.4, 3.4):
    m.box([x - .28, -3.1, -2.4], [x + .28, -2.6, 1.3], ST); m.tube([[x, -2.5, -1.4], [x, -1.2, -1.75]], .16, YE, 7)
    for i in range(4): m.box([x - .29, -3.0, -2.2 + i * .8], [x + .29, -2.58, -1.9 + i * .8], H("20262c"))
m.tube([[-5.2, 4.7, -2.4], [-5.2, 1.6, -2.4], [-4.6, .4, -1.9], [-3.6, .2, -1.6]], .09, H("20262c"), 6)       # charging hose
# hanging lanterns
for x, y in ((-6.0, 2.0), (0, 2.9), (6.0, 2.0), (9.4, 3.0)):
    m.tube([[x, 5, -1.9], [x, y + .55, -1.9]], .035, H("20262c"), 4); m.box([x - .26, y + .42, -2.16], [x + .26, y + .56, -1.64], ST); m.box([x - .22, y - .32, -2.12], [x + .22, y - .22, -1.68], ST)
    lamps.ellipsoid([x, y + .1, -1.9], [.20, .30, .20], H("ffd88a"), 8, 10, emit=1)
# sign board
m.box([-3.3, 3.35, -2.35], [3.3, 4.5, -2.15], H("14304c")); m.box([-3.4, 3.25, -2.4], [3.4, 3.37, -2.1], YE); m.box([-3.4, 4.48, -2.4], [3.4, 4.6, -2.1], YE)
F = {"L": "1111000", "A": 0}
GL = {"L": ["10000"] * 6 + ["11111"], "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"], "N": ["10001", "11001", "11001", "10101", "10011", "10011", "10001"], "T": ["11111"] + ["00100"] * 6, "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"], "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"]}
cx = -2.9
for ch in "LANTERN":
    for r, row in enumerate(GL[ch]):
        for c, b in enumerate(row):
            if b == "1": lamps.box([cx + c * .125, 4.28 - r * .115, -2.16], [cx + c * .125 + .125, 4.28 - r * .115 + .115, -2.06], H("ffe9b0"), emit=.55)
    cx += .84
# trawler hull riding above
rows = []
for t in np.linspace(0, 1, 18):
    x = -17 + 14.5 * t - 4; b = math.sin(math.pi * min(1, t * .85 + .1)) ** .6; rows.append([[x, 7.0 if s in (0, 8) else 7.0 - 3.4 * b * math.sin(math.pi * s / 8) ** .7, -4 + 2.4 * b * math.cos(math.pi * s / 8)] for s in range(9)])
m.grid(rows, lambda i, j, p: H("b03a30") * rng.uniform(.8, 1.05) if p[1] < 5.6 else H("e6e2d6")); m.box([-20.6, 3.4, -4.1], [-19.6, 5.6, -3.9], RU)
# crates on the sea bed
for x, y, z, s in ((-6.4, -9.9, .6, 1.0), (-5.2, -9.9, -.8, 1.2), (6.0, -9.9, .2, 1.1)): m.box([x, y, z], [x + s, y + s, z + s], W1); [m.box([x - .03, y + k * s, z - .03], [x + s + .03, y + k * s + .12, z + s + .03], W2) for k in (0, .82)]
export("harbour", {"Body": m.bake_ao(1.2, .5, 16), "Lamps": lamps})
