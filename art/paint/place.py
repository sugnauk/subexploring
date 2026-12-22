"""Shared by the painted places. A painting becomes a set in layers: far plate, middle ground, near ground, dark front, and everything in it that moves.
43 painting pixels to the metre, so a painting fills the screen at the usual camera height and the painted boat is the size of the real one."""
from cutter import *
RND = np.random.default_rng(7)
def tele(img, hole, r=5): return cv2.inpaint((np.clip(img, 0, 1) * 255).astype(np.uint8), nd.binary_dilation(hole, iterations=2).astype(np.uint8), r, cv2.INPAINT_TELEA).astype(np.float32) / 255
def smooth(img, hole, grain=.008, avoid=None):
    """Open water behind something removed: the surrounding colour drawn across the gap (pyramid fill)."""
    ok = ~nd.binary_dilation(hole, iterations=3); ok = (ok if avoid is None else ok & ~avoid).astype(np.float32); lv = [(img * ok[..., None], ok)]
    while min(lv[-1][1].shape) > 4: c, w = lv[-1]; s = (max(1, w.shape[1] // 2), max(1, w.shape[0] // 2)); lv.append((cv2.resize(c, s, interpolation=cv2.INTER_AREA), cv2.resize(w, s, interpolation=cv2.INTER_AREA)))
    f = lv[-1][0] / np.maximum(lv[-1][1], 1e-4)[..., None]
    for c, w in lv[-2::-1]: up = cv2.GaussianBlur(cv2.resize(f, (w.shape[1], w.shape[0]), interpolation=cv2.INTER_LINEAR), (0, 0), 1.2); k = np.clip(w, 0, 1)[..., None]; f = c + up * (1 - k)
    k = blur(nd.binary_dilation(hole, iterations=4).astype(np.float32), 2)[..., None]; return img * (1 - k) + (f + RND.normal(0, grain, img.shape[:2])[..., None]) * k

class Place(Cut):
    def __init__(self, name, painting, ppm=43.0): super().__init__(name, painting, ppm)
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
