"""Shared by the painted places. A painting becomes a set in layers: far plate, middle ground, near ground, dark front, and everything in it that moves.
43 painting pixels to the metre, so a painting fills the screen at the usual camera height and the painted boat is the size of the real one."""
from cutter import *
RND = np.random.default_rng(7)
def tele(img, hole, r=5): return cv2.inpaint((np.clip(img, 0, 1) * 255).astype(np.uint8), nd.binary_dilation(hole, iterations=2).astype(np.uint8), r, cv2.INPAINT_TELEA).astype(np.float32) / 255
def sprite(id, rgb, a, turn=False, pivot=None, bends=(), ppm=43.0, pad=4):
    """One animal, facing right, for the living creatures (life/painted_skin.gd)."""
    ys, xs = np.where(a > .5); y0, y1, x0, x1 = max(ys.min() - pad, 0), min(ys.max() + pad, H), max(xs.min() - pad, 0), min(xs.max() + pad, W); t = np.dstack([np.clip(bleed(rgb, a), 0, 1), np.clip(a, 0, 1)])[y0:y1, x0:x1]; px = pivot or ((x0 + x1) / 2, (y0 + y1) / 2); q = [px[0] - x0, px[1] - y0]; bb = [[b[0] - x0, b[1] - y0] + list(b[2:]) for b in bends]
    if turn: t = t[:, ::-1]; w = x1 - x0; q[0] = w - q[0]; bb = [[w - b[0], b[1], -b[2]] + b[3:5] + [-b[5]] + b[6:] for b in bb]
    d = os.path.join(ROOT, "game/art/animals"); os.makedirs(d, exist_ok=True); Image.fromarray((t * 255).astype(np.uint8)).save(os.path.join(d, id + ".png")); f = os.path.join(d, "animals.json"); import json; j = json.load(open(f)) if os.path.exists(f) else {}; j[id] = {"size": [int(x1 - x0), int(y1 - y0)], "pivot": [float(v) for v in q], "bends": [[float(v) for v in b] for b in bb]}; json.dump(j, open(f, "w"), indent=1)

def smooth(img, hole, grain=.008, avoid=None):
    """Open water behind something removed: the surrounding colour drawn across the gap (pyramid fill)."""
    ok = ~nd.binary_dilation(hole, iterations=3); ok = (ok if avoid is None else ok & ~avoid).astype(np.float32); lv = [(img * ok[..., None], ok)]
    while min(lv[-1][1].shape) > 4: c, w = lv[-1]; s = (max(1, w.shape[1] // 2), max(1, w.shape[0] // 2)); lv.append((cv2.resize(c, s, interpolation=cv2.INTER_AREA), cv2.resize(w, s, interpolation=cv2.INTER_AREA)))
    f = lv[-1][0] / np.maximum(lv[-1][1], 1e-4)[..., None]
    for c, w in lv[-2::-1]: up = cv2.GaussianBlur(cv2.resize(f, (w.shape[1], w.shape[0]), interpolation=cv2.INTER_LINEAR), (0, 0), 1.2); k = np.clip(w, 0, 1)[..., None]; f = c + up * (1 - k)
    k = blur(nd.binary_dilation(hole, iterations=4).astype(np.float32), 2)[..., None]; return img * (1 - k) + (f + RND.normal(0, grain, img.shape[:2])[..., None]) * k

def upright(img, hole, foot=1.0):
    """Fill each column of a hole from what stands above and below it: for trunks, posts and still water."""
    out = img.copy(); r = np.random.default_rng(4)
    for x in np.where(hole.any(0))[0]:
        y = np.where(hole[:, x])[0]; a, b = max(y[0] - 3, 0), min(y[-1] + 3, H - 1); u = ((y - a) / max(b - a, 1))[:, None]; u = u * u * (3 - 2 * u); up = img[max(a - 9, 0):a + 1, x]; dn = img[b:b + 10, x] if foot else up; out[y, x] = up[r.integers(0, len(up), len(y))] * (1 - u) + dn[r.integers(0, len(dn), len(y))] * u
    k = nd.binary_erosion(hole, iterations=1)[..., None]; return np.where(k, blur3(out, .9), out)
def blur3(a, s): return np.dstack([blur(a[..., i], s) for i in range(a.shape[-1])])
class Place(Cut):
    sea = None          # (left, right, top) in pixels: a painting in open water breaks up into grains at these sides instead of ending in a line
    def __init__(self, name, painting, ppm=43.0): super().__init__(name, painting, ppm)
    def save(self, name, rgb, a, pivot, z, **more):
        if self.sea:
            h, w = a.shape; r = np.random.default_rng(9); n = blur(r.random((h // 4 + 2, w // 4 + 2)), 2.2); n = (n - n.min()) / (n.max() - n.min()); n = n * .75 + r.random(n.shape) * .25; g = np.repeat(np.repeat(n, 4, 0), 4, 1)[:h, :w]; y, x = np.mgrid[:h, :w]; le, ri, to = self.sea
            k = np.minimum(np.minimum(x / le, (W - 1 - x) / ri), y / to); a = np.where(k > g * .96 + .02, a, 0)
        super().save(name, rgb, a, pivot, z, **more)
    def wipe(self, polys, stamp=False, src=None):
        """Take the painted boat, its beam and the instruments out of the picture."""
        h = np.max([poly(o) for o in polys], 0) > .5
        self.src = heal(self.src, h, np.ones_like(h) if src is None else src, 260, 56, 260, 2) if stamp else smooth(self.src, h); self.lum = self.src.mean(-1)
    def edges(self, l=90, r=90, t=60, b=0):
        """1 inside, 0 at the frame: where the painting ends in open water it thins out into it."""
        k = np.ones((H, W), np.float32)
        if l: k *= ramp(0, l, XX)
        if r: k *= ramp(W, W - r, XX)
        if t: k *= ramp(0, t, YY)
        if b: k *= ramp(H, H - b, YY)
        return k * k * (3 - 2 * k)
    def layer(self, name, a, z, k=1.0, rgb=None, pivot=None, down=0, **fx):
        rgb = self.src if rgb is None else rgb; al = np.where(a > .5, .5 + .5 * np.clip(k, 0, 1), 0).astype(np.float32)
        if down: rgb = np.concatenate([rgb, np.repeat(rgb[-6:-5], down, 0)], 0); al = np.concatenate([al, np.repeat(al[-6:-5], down, 0)], 0)
        ys, xs = np.where(al > .02); self.save(name, rgb, al, pivot or ((xs.min() + xs.max()) / 2, ys.max()), z, **fx)
    def light(self, name, a, z, rgb=None, pivot=None, **fx):      # glowing threads and dots: how bright decides how solid
        a = np.clip(a, 0, 1); ys, xs = np.where(a > .1); self.save(name, self.src if rgb is None else rgb, np.where(a > .1, .5 + .5 * a, 0).astype(np.float32), pivot or ((xs.min() + xs.max()) / 2, ys.max()), z, **fx)
