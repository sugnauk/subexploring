"""Shared by the painted animals: traced outlines refined by the paint, hidden parts healed, pieces written with a rig sheet.
Space everywhere: painting pixels. rig.json holds, per piece: at [x, y, w, h], pivot, z (metres toward the viewer), unit scale and middle under "_"."""
import os, sys, json
import numpy as np, cv2
from PIL import Image
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, "../.."); sys.path.insert(0, HERE)
from octopus import heal, blur, poly, W, H
YY, XX = np.mgrid[:H, :W]
soft = lambda m: np.clip(blur(np.asarray(m, np.float32), .7) * 1.6 - .3, 0, 1)
ramp = lambda a, b, t: np.clip((t - a) / (b - a), 0, 1)
disc = lambda x, y, r: np.clip(r + .5 - np.hypot(XX - x, YY - y), 0, 1)
def bleed(rgb, a): i = nd.distance_transform_edt(a < .6, return_distances=False, return_indices=True); return np.where((a < .6)[..., None], rgb[i[0], i[1]], rgb)
def veil(a, k): return np.where(a > .5, .5 + .5 * np.clip(k, 0, 1), a)          # .5 .. 1: how far the paint stands out of the water

class Cut:
    def __init__(self, name, painting, ppm):
        self.name, self.ppm = name, ppm; self.out = os.path.join(ROOT, "game/art", name) + "/"; os.makedirs(self.out, exist_ok=True)
        self.src = np.asarray(Image.open(os.path.join(ROOT, "art/paintings", painting)).convert("RGB")).astype(np.float32) / 255; self.lum = self.src.mean(-1); self.info, self.pic = {"_": dict(ppm=ppm)}, {}
    def grab(self, polys, band=8, holes=False, keep=None, least=200):
        """GrabCut inside a narrow band round traced outlines: the trace says where, the paint says exactly."""
        m = np.zeros((H, W), np.float32)
        for o in polys: m = np.maximum(m, poly(o))
        s = nd.binary_closing(m > .5, iterations=2); inner = nd.binary_erosion(s, iterations=band)
        if keep is not None: inner |= keep & s
        gc = np.where(inner, cv2.GC_FGD, np.where(s, cv2.GC_PR_FGD, cv2.GC_BGD)).astype(np.uint8); gc[~nd.binary_dilation(s, iterations=45)] = cv2.GC_BGD; img = (self.src[..., ::-1] * 255).astype(np.uint8)
        cv2.grabCut(img, gc, None, np.zeros((1, 65)), np.zeros((1, 65)), 6, cv2.GC_INIT_WITH_MASK); f = ((gc == 1) | (gc == 3)); f = nd.binary_opening(f) | (inner & f); lab, n = nd.label(f); sz = nd.sum(f, lab, range(1, n + 1)); f = np.isin(lab, 1 + np.where(sz > least)[0])
        return soft(nd.binary_fill_holes(f) if holes else f)
    def save(self, name, rgb, a, pivot, z, **more):
        """rgb and a may be larger than the painting: they then run past its right and bottom edges."""
        ys, xs = np.where(a > .02); x0, x1, y0, y1 = max(xs.min() - 3, 0), min(xs.max() + 4, a.shape[1]), max(ys.min() - 3, 0), min(ys.max() + 4, a.shape[0]); al = a[y0:y1, x0:x1]; p = np.concatenate([bleed(rgb[y0:y1, x0:x1], al), al[..., None]], -1); self.pic[name] = p
        self.info[name] = dict(at=[int(x0), int(y0), int(x1 - x0), int(y1 - y0)], pivot=[float(pivot[0]), float(pivot[1])], z=z, **more); Image.fromarray((np.clip(p, 0, 1) * 255 + .5).astype(np.uint8)).save(self.out + name + ".png"); f = self.out + name + ".png.import"
        if not os.path.exists(f): open(f, "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://art/%s/%s.png"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n' % (self.name, name))
    def fronts(self, polys, down=110, gain=.8, z=7.0):
        for k, o in polys.items(): m = poly(o); self.save(k, np.concatenate([self.src * gain, np.repeat(self.src[-2:-1] * gain * .5, down, 0)], 0), np.concatenate([m, np.repeat(m[-1:], down, 0)], 0), (0 if min(x for x, y in o) < 100 else W, H), z)
    def done(self, preview=None, w=W + 300, h=H + 110, up=0):
        for f in os.listdir(self.out):
            if f.split(".")[0] not in self.info and f.split(".")[-1] in ("png", "import"): os.remove(self.out + f)
        json.dump(self.info, open(self.out + "rig.json", "w")); print(self.name, len(self.info) - 1, "pieces", sum(os.path.getsize(self.out + f) for f in os.listdir(self.out)) // 1024, "KB")
        if not preview: return
        im = np.zeros((h, w, 3), np.float32) + np.array([.55, .1, .6])
        for k in sorted(self.pic, key=lambda k: self.info[k]["z"]):
            x, y, pw, ph = self.info[k]["at"]; y += up; q = self.pic[k][:max(0, h - y), :max(0, w - x)]; al = np.clip(q[..., 3:], 0, 1); s = im[y:y + q.shape[0], x:x + q.shape[1]]; s[:] = s * (1 - al) + q[..., :3] * al
        Image.fromarray((im * 255).astype(np.uint8)).save(preview)
