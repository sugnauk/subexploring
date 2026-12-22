"""Original soundscape, synthesised from scratch (no samples).  python3 tools/audio/synth.py"""
import numpy as np, subprocess, os, sys
from scipy.signal import butter, sosfilt, fftconvolve
SR = 44100; OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "audio"); rng = np.random.default_rng(1)
T = lambda d: np.arange(int(SR * d)) / SR
def bp(x, lo=None, hi=None, o=2):
    if lo and hi: s = butter(o, [lo, hi], "band", fs=SR, output="sos")
    elif lo: s = butter(o, lo, "high", fs=SR, output="sos")
    else: s = butter(o, hi, "low", fs=SR, output="sos")
    return sosfilt(s, x)
nz = lambda n: rng.normal(size=n)
def rev(x, d=2.5, wet=.35, dark=2600):
    n = int(SR * d); ir = np.stack([bp(nz(n) * np.exp(-np.arange(n) / SR * 5.5 / d), hi=dark) for _ in range(2)]); ir /= np.sqrt((ir ** 2).sum(1, keepdims=True))
    if x.ndim == 1: x = np.stack([x, x])
    w = np.stack([fftconvolve(x[c], ir[c]) for c in range(2)]); o = np.zeros_like(w); o[:, :x.shape[1]] = x * (1 - wet); return o + w * wet
def loop(x, f=2.0):
    n = int(SR * f); x = x if x.ndim == 2 else np.stack([x, x]); k = np.linspace(0, 1, n); b = x[:, :-n].copy(); b[:, :n] = b[:, :n] * np.sqrt(k) + x[:, -n:] * np.sqrt(1 - k); return b
def save(name, x, peak=.8, q=5):
    if x.ndim == 1: x = np.stack([x, x])
    x = x / (np.abs(x).max() + 1e-9) * peak; raw = (x.T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), os.path.join(OUT, name + ".ogg")], input=raw, check=True)
env = lambda t, a, d: np.minimum(t / a, 1) * np.exp(-np.maximum(t - a, 0) / d)
def tone(t, f, h=((1, 1),)): return sum(a * np.sin(2 * np.pi * f * k * t) for k, a in h)

def motor():
    t = T(8); w = 1 + .004 * np.sin(2 * np.pi * .5 * t); x = sum(a * np.sin(2 * np.pi * np.cumsum(f * w) / SR + p) for f, a, p in ((55, 1, 0), (110, .55, 1), (165, .22, 2), (220.5, .16, 0), (331, .07, 1)))
    return loop(x * (1 + .16 * np.sin(2 * np.pi * 11 * t)) + bp(nz(len(t)), 90, 520) * .5, 1.5)
def reef():
    t = T(26); L = []
    for c in range(2):
        x = bp(nz(len(t)), hi=420) * (.75 + .25 * np.sin(2 * np.pi * t / 7.3 + c)) * 1.6
        for s in rng.uniform(0, 25.5, 900):                       # snapping shrimp crackle
            i = int(s * SR); n = 220; x[i:i + n] += nz(n) * np.exp(-np.arange(n) / 26) * rng.gamma(1.2, .12)
        for s in rng.uniform(0, 24, 26):                          # rising bubbles
            i = int(s * SR); u = T(.09); f = rng.uniform(420, 1100); x[i:i + len(u)] += np.sin(2 * np.pi * (f * u + f * 3.5 * u * u)) * np.exp(-u * 45) * .25
        L.append(x)
    return loop(np.stack(L), 2)
def deep():
    t = T(30); L = []
    for c in range(2):
        x = bp(nz(len(t)), hi=130) * 3 * (.6 + .4 * np.sin(2 * np.pi * t / 11 + c * 2)); x += tone(t, 41.2 + c * .3) * .35 + tone(t, 61.7) * .14 * np.sin(2 * np.pi * t / 9) ** 2; L.append(x)
    return loop(np.stack(L), 3)
def ping(): t = T(1.4); f = 1180; return rev(np.sin(2 * np.pi * f * t) * env(t, .004, .16) + .3 * np.sin(2 * np.pi * f * 2 * t) * env(t, .003, .05), 2.8, .5, 4500)
def echo(): t = T(.5); return rev(np.sin(2 * np.pi * 1180 * t) * env(t, .02, .06), 1.2, .5, 2500)
def shutter(): t = T(.22); x = nz(len(t)) * (np.exp(-t * 260) + .7 * np.exp(-np.maximum(t - .07, 0) * 240) * (t > .07)); return bp(x, 900, 7000)
def thud(): t = T(.9); return rev(np.sin(2 * np.pi * (62 * t + 9 * np.exp(-t * 14))) * np.exp(-t * 7) + bp(nz(len(t)), 120, 900) * np.exp(-t * 26) * .7, .8, .2, 900)
def boost(): t = T(1.3); x = bp(nz(len(t)), 80, 1300) * env(t, .05, .42); return x + np.sin(2 * np.pi * (70 * t + 45 * t * t)) * env(t, .08, .35) * .5
def creak():
    t = T(2.2); x = np.zeros(len(t))
    for s in np.sort(rng.uniform(0, 1.3, 60)): i = int(s * SR); n = 700; x[i:i + n] += np.sin(2 * np.pi * rng.uniform(150, 210) * np.arange(n) / SR) * np.exp(-np.arange(n) / 130) * rng.uniform(.3, 1)
    return rev(bp(x, 80, 1100), 1.8, .45, 1100)
def ui(): t = T(.08); return np.sin(2 * np.pi * 880 * t) * np.exp(-t * 60) + .4 * np.sin(2 * np.pi * 1760 * t) * np.exp(-t * 90)
def bell(f, d): t = T(d); return (np.sin(2 * np.pi * f * t) + .45 * np.sin(2 * np.pi * 2.76 * f * t) * np.exp(-t * 5) + .25 * np.sin(2 * np.pi * 2 * f * t)) * np.exp(-t * 2.4) * np.minimum(t / .004, 1)
def seq(ns, gap, d=2.2, wet=.4): 
    x = np.zeros(int(SR * (gap * len(ns) + d)))
    for i, f in enumerate(ns): b = bell(f, d); k = int(i * gap * SR); x[k:k + len(b)] += b
    return rev(x, 3, wet)
N = lambda m: 440 * 2 ** ((m - 69) / 12)
def whale():
    t = T(11); x = np.zeros(len(t))
    for s, d, f0, f1, a in ((0, 2.6, 180, 330, 1), (2.9, 1.6, 320, 240, .8), (4.8, 3.0, 140, 410, 1), (8.0, 1.0, 420, 300, .5), (9.1, 1.7, 210, 120, .8)):
        u = T(d); f = f0 + (f1 - f0) * (.5 - .5 * np.cos(np.pi * u / d)) + 5 * np.sin(2 * np.pi * 5 * u); p = 2 * np.pi * np.cumsum(f) / SR
        k = int(s * SR); y = (np.sin(p) + .45 * np.sin(2 * p) + .2 * np.sin(3 * p)) * np.sin(np.pi * u / d) ** .7 * a; x[k:k + len(y)] += y[:len(x) - k]
    return rev(bp(x, hi=1300), 5, .65, 1200)
def clicks():
    t = T(4); x = np.zeros(len(t))
    for i, s in enumerate(np.cumsum(np.full(9, .42))): k = int(s * SR); n = 500; x[k:k + n] += bp(nz(n), 700, 6000) * np.exp(-np.arange(n) / 55)
    return rev(x, 2.5, .4, 5000)
def pad(chords, d, bright, vib=.12, bells=None):
    n = int(SR * d); out = np.zeros((2, n * len(chords) + SR * 4)); t = T(d + 4)
    for i, ch in enumerate(chords):
        e = np.minimum(t / 2.8, 1) * np.minimum((d + 4 - t) / 4, 1)
        for m in ch:
            for c in (0, 1):
                y = sum(np.sin(2 * np.pi * N(m) * k * (1 + dt) * t + rng.uniform(0, 6) + vib * np.sin(2 * np.pi * .21 * t + k)) / k ** bright for k in (1, 2, 3, 4) for dt in (-.0018, .0014 * (1 + c)))
                out[c, i * n:i * n + len(t)] += y * e * (.55 if m < 48 else .3)
        if bells:
            for _ in range(bells[1]):
                k = i * n + int(rng.uniform(.3, d - .5) * SR); b = bell(N(rng.choice(ch) + 24), 3.0) * rng.uniform(.10, .28) * bells[0]; pan = rng.uniform(.25, .75); e_ = min(len(b), out.shape[1] - k); out[0, k:k + e_] += b[:e_] * (1 - pan); out[1, k:k + e_] += b[:e_] * pan
    o = rev(out, 4.5, .45, 3500)[:, :out.shape[1]]; tail = SR * 4; b = o[:, :-tail].copy(); b[:, :tail] += o[:, -tail:]; return b
def claw():
    t = T(.7); x = bp(nz(len(t)), 900, 4200) * np.exp(-t * 26) + .7 * np.sin(2 * np.pi * 310 * t) * np.exp(-t * 18)
    for s in (.12, .19, .26): k = int(s * SR); n = 2200; x[k:k + n] += bp(nz(n), 1400, 5000) * np.exp(-np.arange(n) / 260) * .5
    return rev(x, 1.2, .3)
def torch():
    t = T(5); x = bp(nz(len(t)), 600, 3800) * (.7 + .3 * np.sin(2 * np.pi * 27 * t)) + bp(nz(len(t)), 60, 260) * 1.4 + .25 * np.sin(2 * np.pi * 122 * t); return loop(x, 1)
def rumble():
    t = T(5); x = bp(nz(len(t)), 22, 120) * 5 * np.minimum(t / .12, 1) * np.exp(-t * .75) + bp(nz(len(t)), 120, 700) * np.exp(-t * 2.4) * .8; return rev(x, 4, .5, 500)
def squid():
    t = T(3.4); f = 46 + 22 * np.exp(-t * .9) + 3 * np.sin(2 * np.pi * 5.3 * t); ph = 2 * np.pi * np.cumsum(f) / SR; x = (np.sin(ph) + .5 * np.sin(2 * ph + .6) + .28 * np.sin(3.02 * ph)) * np.minimum(t / .5, 1) * np.exp(-t * .8) + bp(nz(len(t)), 90, 500) * .5 * np.exp(-((t - .9) / .5) ** 2); return rev(x, 4, .55, 900)
def heart():
    t = T(1.6); x = sum(a * np.sin(2 * np.pi * (44 - 9 * np.clip(t - s, 0, .3)) * t) * np.where(t > s, np.exp(-(t - s) * 13) * np.minimum((t - s) / .012, 1), 0) for s, a in ((.02, 1), (.32, .7))); return rev(x, 2, .35, 300)
def slap():
    t = T(1.0); x = bp(nz(len(t)), 40, 420) * np.exp(-t * 9) * 3 + np.sin(2 * np.pi * (70 - 30 * t) * t) * np.exp(-t * 7); return rev(x, 2, .4, 1200)
def jet():
    t = T(2.6); return rev(bp(nz(len(t)), 70, 900) * np.minimum(t / .1, 1) * np.exp(-t * 1.7) * 2, 3, .4, 1500)
J = {"squid": (squid, .8), "heart": (heart, .8), "slap": (slap, .85), "jet": (jet, .7), "claw": (claw, .5), "torch": (torch, .4), "rumble": (rumble, .9), "motor": (motor, .7), "amb_reef": (reef, .55), "amb_deep": (deep, .7), "ping": (ping, .6), "echo": (echo, .4), "shutter": (shutter, .6), "thud": (thud, .9), "boost": (boost, .7), "creak": (creak, .7), "ui": (ui, .3),
     "discover": (lambda: seq([N(m) for m in (62, 69, 74, 78, 81)], .13), .6), "rare": (lambda: seq([N(m) for m in (57, 64, 69, 73, 76, 81, 85)], .16, 3.2, .5), .7), "coin": (lambda: seq([N(81), N(88)], .07, .8, .2), .4), "deny": (lambda: seq([N(52), N(49)], .1, .4, .1), .4), "whale": (whale, .8), "clicks": (clicks, .5),
     "mus_reef": (lambda: pad([(38, 50, 57, 62, 66, 69), (43, 50, 59, 62, 66, 71), (35, 47, 54, 62, 66, 69), (45, 52, 57, 61, 64, 71)], 9, 1.7, bells=(1, 7)), .5),
     "mus_deep": (lambda: pad([(33, 45, 52, 57, 60), (29, 41, 48, 57, 64), (31, 43, 50, 55, 62), (28, 40, 47, 55, 59)], 12, 2.3, .3, bells=(.7, 3)), .55),
     "mus_harbour": (lambda: pad([(41, 53, 57, 60, 64), (38, 50, 57, 60, 65), (46, 53, 58, 62, 65), (48, 52, 55, 60, 67)], 6, 1.9, bells=(1.3, 9)), .5)}
if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    pick = sys.argv[1:] or list(J)
    global go
    def go(k): save(k, J[k][0](), J[k][1]); return k
    import multiprocessing as mp
    with mp.get_context("fork").Pool(4) as p: print("AUDIO", *p.map(go, pick))
