"""Things to do on a dive: sunseeds, course gates, Harrow drones, nets and supply drops. Surfaces as in kit.py.
usage: python3 art/blender/play.py [name-prefix ...]"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from kit import *
CORAL, CREAM, HULL, HULL2, WARN = H("ff7a3c"), H("fff3cf"), H("5b2436"), H("8c3440"), H("f2b632")


def sunseed():
    """A drifting seed: burning kernel held in five curled bracts."""
    m = K(); m.ellipsoid([0, 0, 0], [.20, .27, .20], lambda p: mix(H("ffab2e"), CREAM, smooth(-.2, .24, p[1])), 9, 12, emit=.85)
    for i in range(5):
        a = i * 1.2566 + .2; d = np.array([math.cos(a), 0, math.sin(a)])
        m.tube([[0, -.34, 0], d * .22 + [0, -.18, 0], d * .34 + [0, .06, 0], d * .27 + [0, .30, 0], d * .38 + [0, .44, 0]], [.05, .085, .07, .045, .012], lambda t, u: mix(H("b9581f"), H("ffd66e"), t), 6, emit=.25)
    m.tube([[0, -.32, 0], [.03, -.5, 0], [-.02, -.68, 0]], [.035, .02, .006], H("8a4a22"), 5); return m


def gate():
    """A course ring: striped buoyant hoop, lamps round the rim, a float on top and a weight below."""
    m = K().on(ALLOY); n = 12
    for i in range(n): m.torus([0, 0, 0], 2.7, .23, CORAL if i % 2 else H("f3ead6"), 0, 6, 9, 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n + .02)
    m.on(BRASS)
    for i in range(n): a = 2 * math.pi * i / n; m.torus([0, math.cos(a) * 2.7, math.sin(a) * 2.7], .27, .05, GOLD, 1 if abs(math.cos(a)) < .7 else 2, 10, 5)
    lamp = K()
    for i in range(6): a = 2 * math.pi * (i + .5) / 6; p = np.array([0, math.cos(a) * 2.7, math.sin(a) * 2.7]); lamp.ellipsoid(p * 1.10, .15, H("8ff7ff"), 7, 9, emit=.9)
    m.on(ALLOY).lathe([(2.9, .1), (3.05, .5), (3.35, .62), (3.7, .5), (3.85, .1)], lambda i, j, p: CORAL if i != 2 else H("f3ead6"), n=14)
    m.on(RUST).tube([[0, -2.9, 0], [0, -4.3, 0]], .05, STEEL, 5); m.lathe([(-4.9, .05), (-4.85, .42), (-4.4, .36), (-4.3, .08)], DARK, n=9)
    return {"Ring": m, "Lamps": lamp}


def drone():
    """Harrow collector: a riveted wine-red pressure pot, one wide lens, ducted fans and folded cutters. Faces +X."""
    m = K().on(ALLOY)
    prof = [(-1.05, .10), (-1.0, .34), (-.72, .56), (-.2, .68), (.35, .66), (.72, .50), (.86, .40)]
    m.lathe(prof, lambda i, j, p: HULL2 if p[1] > .18 else HULL, ax=0, n=18)
    m.on(BRASS); m.torus([.84, 0, 0], .42, .085, H("b98a3c"), 0, 20, 7); m.torus([-.2, 0, 0], .69, .045, H("6d4a26"), 0, 22, 5); m.torus([.36, 0, 0], .67, .04, H("6d4a26"), 0, 22, 5)
    m.on(ALLOY)
    for i in range(6): m.box([-.12 + i * .075, .60, -.18], [-.08 + i * .075, .73, .18], WARN if i % 2 else DARK)   # hazard louvre
    m.beam([-.5, .55, 0], [-.85, 1.02, 0], .22, .07, HULL2); m.beam([-.5, -.5, 0], [-.8, -.86, 0], .2, .07, HULL)
    m.on(RUST)
    for z in (-1, 1):     # ducted fans
        m.tube([[-.25, .05, z * .6], [-.3, .08, z * .92]], .09, STEEL, 6); m.lathe([(-.62, .30), (-.55, .36), (.0, .37), (.08, .30), (.0, .29), (-.55, .28)], lambda i, j, p: WARN if 1 < i < 3 and int((math.atan2(p[1] - .08, p[2] - z * 1.12) + 3.2) * 2.4) % 2 else H("6a3340"), c=(-.05, .08, z * 1.12), ax=0, n=16)
    for s in (-1, 1):     # cutters
        m.tube([[.35, -.52, s * .25], [.75, -.95, s * .32], [1.15, -.78, s * .25]], [.075, .07, .05], STEEL, 6); m.tube([[1.15, -.78, s * .25], [1.45, -.62, s * .18], [1.62, -.70, s * .06]], [.06, .05, .01], H("c3cbd8"), 5)
    m.tube([[-.1, .7, 0], [-.18, 1.25, 0]], [.03, .015], DARK, 5)
    for a in np.linspace(0, 6.28, 9)[:-1]: m.on(BRASS).riv([.72, .54 * math.sin(a), .54 * math.cos(a)], .035, GOLD)
    m = m.bake_ao(.35, .5, 10); eye = K(); eye.ellipsoid([.86, 0, 0], [.16, .33, .33], lambda p: mix(H("ff3a2a"), H("ffd9a0"), smooth(.9, 1.02, p[0])), 9, 14, emit=.95); eye.ellipsoid([-.18, 1.28, 0], .07, H("ff4a30"), 6, 7, emit=.95)
    fan = K().on(RUST)
    for z in (-1, 1):
        for k in range(3): a = k * 2.094; d = np.array([0, math.cos(a), math.sin(a)]); c = np.array([-.3, .08, z * 1.12]); fan.tube([c, c + d * .26], [.05, .07], H("c9a24a"), 5, squash=(.35, 1))
    return {"Body": m, "Eye": eye, "Fans": fan}


def net():
    """Drag net gathered round something alive: knotted mesh, cork line and a hauling ring."""
    m = K().on(WOOD); R = np.array([2.0, 1.35, 1.2]); rope = H("b69a6a")
    P = lambda a, b: np.array([math.cos(b) * math.cos(a), math.sin(b), math.sin(a) * math.cos(b)]) * R * (1 + .05 * math.sin(a * 5 + b * 7))
    for k in range(11):
        for s in (-1, 1): m.tube([P(k * 2 * math.pi / 11 + s * t * 1.5, -1.25 + 2.5 * t) for t in np.linspace(0, 1, 13)], .034, rope, 4, cap=False)
    for b in (-1.2, 1.2): m.tube([P(a, b) for a in np.linspace(0, 6.2832, 15)], .06, H("8a6a3a"), 5, cap=False)
    for k in range(11): m.on(PLAIN).ellipsoid(P(k * .571, .1), [.13, .1, .1], CORAL if k % 2 else H("f3ead6"), 5, 7)
    m.on(RUST).torus([0, 1.55, 0], .24, .06, STEEL, 2, 12, 5); return m


def drop():
    """Supply crate under a ribbed lift bag."""
    m = K(); crate(m, np.array([0, -.2, 0]), 1.25, 3, .25)
    m.on(ALLOY).lathe([(1.15, .22), (1.35, .55), (1.8, .92), (2.35, .98), (2.8, .72), (3.05, .22), (3.08, .02)], lambda i, j, p: CORAL if int((math.atan2(p[2], p[0]) + 3.2) * 1.6) % 2 else H("f6ecd2"), n=20)
    for x in (-.55, .55): m.on(RUST).tube([[x, .42, .5], [x * .35, 1.25, .2]], .03, STEEL, 4); m.tube([[x, .42, -.5], [x * .35, 1.25, -.2]], .03, STEEL, 4)
    lamp = K(); lamp.ellipsoid([0, 3.2, 0], .12, H("9affd8"), 6, 8, emit=.95); lamp.box([-.35, -.35, .63], [.35, .05, .66], H("9affd8"), emit=.55); return {"Drop": m, "Lamp": lamp}


def bulwark():
    """Harrow bulwark: a squat boiler pot pushing a battered dozer shield. The back is all pipes, and that is where it is soft."""
    m = K().on(ALLOY); m.lathe([(-1.15, .12), (-1.1, .55), (-.8, .86), (-.1, .95), (.45, .86), (.62, .5)], lambda i, j, p: HULL2 if p[1] > .1 else HULL, ax=0, n=16)
    m.on(BRASS)
    for x in (-.75, -.1, .4): m.torus([x, 0, 0], .93 if x == -.1 else .85, .06, H("6d4a26"), 0, 20, 5)
    m.on(RUST)
    for z in (-1, 1): m.tube([[-.4, .7, z * .45], [-1.2, .95, z * .5], [-1.5, .3, z * .4], [-1.2, -.4, z * .4]], .13, STEEL, 7); m.tube([[.3, z * .5, .5], [1.1, z * .62, .35]], .11, STEEL, 6)
    m.lathe([(-1.75, .36), (-1.65, .46), (-1.2, .46), (-1.1, .36)], lambda i, j, p: WARN if int((math.atan2(p[1], p[2]) + 3.2) * 2.4) % 2 else H("6a3340"), ax=0, n=16)
    m = m.bake_ao(.35, .5, 10); eye = K(); eye.ellipsoid([-.2, 1.0, 0], [.2, .2, .2], H("ff5a3a"), 8, 10, emit=.95); eye.ellipsoid([-1.55, 0, 0], [.14, .3, .3], H("ffd27a"), 8, 10, emit=.95)
    sh = K().on(ALLOY)
    for i in range(9):
        a, b = [(-1.15 + 2.3 * k / 9) for k in (i, i + 1)]; c = (a + b) / 2; x = lambda t: 1.62 - .52 * abs(math.sin(t)) ** 1.6
        sh.beam([x(a), 1.75 * math.sin(a), 0], [x(b), 1.75 * math.sin(b), 0], .2, 1.5, WARN if i % 2 else H("4b4f5c"))
    for t in (-.9, -.45, 0, .45, .9): sh.on(BRASS).riv([1.76 - .5 * abs(math.sin(t)) ** 1.6, 1.75 * math.sin(t), .5], .07, GOLD)
    return {"Body": m, "Eye": eye, "Shield": sh.bake_ao(.35, .5, 10)}


def layer():
    """Harrow minelayer: a fat bell on two fans with its next mine showing in the hatch."""
    m = K().on(ALLOY); m.lathe([(-.55, .55), (-.45, .82), (.05, .86), (.5, .62), (.75, .28), (.82, .05)], lambda i, j, p: HULL2 if p[1] > .1 else (WARN if int((math.atan2(p[2], p[0]) + 3.2) * 2.2) % 2 else DARK), n=18)
    m.on(BRASS).torus([0, -.52, 0], .62, .08, GOLD, 1, 18, 6)
    for s in (-1, 1): m.on(RUST).tube([[s * .7, .1, 0], [s * 1.15, .3, 0]], .09, STEEL, 6); m.lathe([(.05, .36), (.1, .42), (.5, .42), (.55, .36), (.5, .34), (.1, .34)], lambda i, j, p: H("6a3340"), c=(s * 1.35, 0, 0), n=14)
    m.tube([[0, .8, 0], [-.05, 1.3, 0]], [.035, .015], DARK, 5); m = m.bake_ao(.35, .5, 10)
    eye = K(); eye.ellipsoid([.6, .2, .3], [.2, .2, .16], H("ffb03a"), 8, 10, emit=.95); eye.ellipsoid([-.05, 1.33, 0], .08, H("ff4a30"), 6, 7, emit=.95); eye.ellipsoid([0, -.55, 0], [.34, .22, .34], H("ff5a30"), 8, 10, emit=.7); return {"Body": m, "Eye": eye}


def mine():
    """A mine: iron ball, brass horns, a lamp that hurries when it is about to go."""
    m = K().on(RUST); m.ellipsoid([0, 0, 0], .62, lambda p: H("3b3f4d") if abs(p[1]) > .12 else H("8c3440"), 11, 16)
    for a in np.linspace(0, 6.2832, 9)[:-1]:
        d = np.array([math.cos(a), math.sin(a), 0]); m.on(BRASS).tube([d * .55, d * .92], [.10, .06], GOLD, 6)
    m = m.bake_ao(.35, .5, 10); eye = K(); eye.ellipsoid([0, 0, .55], [.22, .22, .14], H("ff5a30"), 8, 10, emit=.95); return {"Body": m, "Eye": eye}


PLAY = {"play_sunseed": sunseed, "play_gate": gate, "play_drone": drone, "play_net": net, "play_drop": drop, "play_bulwark": bulwark, "play_layer": layer, "play_mine": mine}
if __name__ == "__main__":
    want = sys.argv[1:]
    for k in PLAY:
        if not want or any(k.startswith(w) for w in want): r = PLAY[k](); export(k, r if isinstance(r, dict) else {k: r})
