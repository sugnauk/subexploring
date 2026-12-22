"""The atlas pages and the seven who answer at the end, both made from the paintings.  python3 art/paint/story.py [preview.png]"""
import os, sys, json, glob
import numpy as np, cv2
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../..")); OUT = os.path.join(ROOT, "game/art/story/"); os.makedirs(OUT, exist_ok=True); W, H = 440, 248
rng = np.random.default_rng(8)
# painting, crop as centre x, centre y, width in painting shares; the first page is drawn from the home reef
PAGES = dict(arch=("reef", .5, .5, 1), yard=("sawfish", .5, .46, 1), city=("city_octopus", .5, .5, 1), door=("vault", .5, .5, 1), fleet=("old_whale", .56, .45, .92), canyon=("squid", .5, .5, 1), anvil=("anvil_crab", .5, .5, 1), magma=("volcano", .5, .5, 1), nave=("lantern_jelly", .5, .5, 1), ribbon=("oarfish", .5, .5, 1), orchard=("orchard", .5, .5, 1))
INK, WASH, PAPER, GOLD = [np.array(c, np.float32) / 255 for c in ((13, 34, 58), (72, 128, 142), (232, 220, 188), (214, 140, 52))]
def blur(a, s): return cv2.GaussianBlur(a.astype(np.float32), (0, 0), s)
def find(n): f = glob.glob(os.path.join(ROOT, "art/paintings", n + ".*")); assert f, n; return f[0]
def page(name, src, cx, cy, k):
    im = Image.open(find(src)).convert("RGB"); w, h = im.size; cw = w * k; ch = cw * H / W
    if ch > h: ch = h; cw = ch * W / H
    b = np.asarray(im).copy(); m = np.zeros((h, w), np.uint8); m[:int(h * .135), :int(w * .17)] = 1; cv2.circle(m, (int(w * .945), int(h * .09)), int(h * .098), 1, -1); im = Image.fromarray(cv2.inpaint(b, m, 9, cv2.INPAINT_TELEA))          # the instruments are not part of the sea
    x, y = np.clip(cx * w - cw / 2, 0, w - cw), np.clip(cy * h - ch / 2, 0, h - ch); a = np.asarray(im.crop((int(x), int(y), int(x + cw), int(y + ch))).resize((W * 2, H * 2), Image.LANCZOS)).astype(np.float32) / 255
    g = a.max(-1) * .5 + a.mean(-1) * .5; lo, hi = np.percentile(g, 3), np.percentile(g, 97); g = np.clip((g - lo) / (hi - lo), 0, 1); loc = np.clip(.5 + (g - blur(g, 26)) * 1.5, 0, 1); g = np.clip(g * .5 + loc * .5, 0, 1)
    line = np.clip((blur(g, 2.4) - blur(g, .9)) * 9, 0, 1); yy, xx = np.mgrid[:H * 2, :W * 2]
    hatch = ((xx + yy) % 7 < 2) * (g < .36) + ((xx - yy) % 7 < 2) * (g < .2); warm = np.clip((a[..., 0] - a[..., 2]) * 1.6 - .12, 0, 1) * np.clip(g * 1.6, 0, 1)
    grain = 1 - .05 * blur(rng.random((H * 2, W * 2)), 1.2) - .06 * blur(rng.random((H * 2, W * 2)), 30) * 4 * 0; o = PAPER[None, None] * grain[..., None]
    wash = np.clip(1.12 - g * 1.25, 0, 1)[..., None] * .82; o = o * (1 - wash) + WASH * wash; o = o * (1 - warm[..., None] * .8) + GOLD * warm[..., None] * .8; o = o * (1 - np.clip(hatch, 0, 1)[..., None] * .55) + INK * np.clip(hatch, 0, 1)[..., None] * .55; o = o * (1 - line[..., None] * .95) + INK * line[..., None] * .95
    e = np.minimum(np.minimum(xx, W * 2 - 1 - xx), np.minimum(yy, H * 2 - 1 - yy)) + 7 * blur(rng.random((H * 2, W * 2)), 5) * 2; fade = np.clip((e - 22) / 14, 0, 1)[..., None]; o = o * fade + PAPER * grain[..., None] * (1 - fade); rule = (np.minimum(np.minimum(xx, W * 2 - 1 - xx), np.minimum(yy, H * 2 - 1 - yy)) // 2 == 6)[..., None]; o = np.where(rule, INK * .7 + PAPER * .3, o)
    q = Image.fromarray((np.clip(o, 0, 1) * 255).astype(np.uint8)).resize((W, H), Image.BOX).quantize(48, dither=Image.Dither.NONE); q.save(OUT + "page_%s.png" % name); return q.convert("RGB")
# --- the seven, as shapes of light
def rigged(folder, names, w=760):
    r = json.load(open(os.path.join(ROOT, "game/art", folder, "rig.json"))); big = np.zeros((1700, 3000), np.float32); lum = np.zeros((1700, 3000), np.float32)
    for k in names:
        if k not in r: continue
        t = np.asarray(Image.open(os.path.join(ROOT, "game/art", folder, k + ".png")).convert("RGBA")).astype(np.float32) / 255; x, y = r[k]["at"][0] + 500, r[k]["at"][1] + 400; h, ww = t.shape[:2]; a = np.clip(t[..., 3] * 2 - 1, 0, 1); big[y:y + h, x:x + ww] = np.maximum(big[y:y + h, x:x + ww], a); lum[y:y + h, x:x + ww] = lum[y:y + h, x:x + ww] * (1 - a) + t[..., :3].mean(-1) * a
    return big, lum
def shape(name, a, l, w, fade=None):
    if fade is not None: a = a * fade
    ys, xs = np.where(a > .4); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1; a, l = a[y0:y1, x0:x1], l[y0:y1, x0:x1]; h = int(w * a.shape[0] / a.shape[1]); a = cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA); l = cv2.resize(l, (w, h), interpolation=cv2.INTER_AREA); l = np.clip((l - np.percentile(l[a > .5], 5)) / (np.percentile(l[a > .5], 97) - np.percentile(l[a > .5], 5) + 1e-3), 0, 1)
    rim = np.clip(a - blur(a, 3), 0, 1) * 1.6; c = np.dstack([.30 + .7 * l] * 3); t = Image.fromarray((np.clip(np.dstack([c, np.clip(a * 1.2, 0, 1) * np.clip(.42 + .5 * l + rim, 0, 1)]), 0, 1) * 255).astype(np.uint8)); t.save(OUT + "shape_%s.png" % name, optimize=True); return t
if __name__ == "__main__":
    P = [page(k, *v) for k, v in PAGES.items()]; T = []
    T.append(shape("yard", *rigged("sawfish", ["fin_far", "fish"]), 560)); T.append(shape("fleet", *rigged("whale", ["body", "jaw", "fin"]), 760, 1 - np.clip((np.arange(3000)[None] - 1750) / 420, 0, 1))); T.append(shape("nave", *rigged("jelly", ["threads%d" % i for i in range(7)] + ["arm_" + c for c in "abcdefg"] + ["under", "bell"]), 520)); T.append(shape("ribbon", *rigged("oarfish", ["loop", "body", "fins", "crest", "head"]), 640))
    t = np.asarray(Image.open(os.path.join(ROOT, "game/art/octopus/body.png")).convert("RGBA")).astype(np.float32) / 255; h, w = t.shape[:2]; yy, xx = np.mgrid[:h, :w]; T.append(shape("city", np.clip(t[..., 3] * 2 - 1, 0, 1), t[..., :3].mean(-1), 520, np.clip((h - yy) / (h * .45), 0, 1) * np.clip((w - xx) / (w * .35), 0, 1)))
    t = np.asarray(Image.open(find("squid")).convert("RGB")).astype(np.float32) / 255; h, w = t.shape[:2]; red = blur((t[..., 0] > t[..., 2] * .92) & (t[..., 0] > t[..., 1] * 1.25) & (t[..., 0] > .16), 1.4); n, lab, st, _ = cv2.connectedComponentsWithStats((red > .4).astype(np.uint8)); k = 1 + np.argmax(st[1:, 4]); keep = np.isin(lab, [i for i in range(1, n) if st[i, 4] > 500 and st[i, 0] > w * .22 and st[i, 1] < h * .8]); T.append(shape("canyon", blur(red * keep, .8) * 1.3, t.mean(-1), 640, np.clip((w - np.arange(w)[None]) / (w * .16), 0, 1)))
    J = json.load(open(os.path.join(ROOT, "game/art/crab/rig.json"))); T.append(shape("anvil", *rigged("crab", [k for k in J if k != "_" and k.split("_")[0].rstrip("0123456789") in ("far", "leg", "arm", "palm", "gullet", "jaw", "body", "claw", "eye", "head")]), 560)); print([k for k in J][:60])
    print("pages", len(P), "shapes", [t.size for t in T], sum(os.path.getsize(f) for f in glob.glob(OUT + "*.png")) // 1024, "KB")
    if len(sys.argv) > 1:
        o = Image.new("RGB", (W * 4, H * 3 + 620), (12, 40, 80))
        for i, p in enumerate(P): o.paste(p, (i % 4 * W, i // 4 * H))
        x = 0
        for t in T: q = t.resize((t.width * 340 // 560, t.height * 340 // 560)); o.paste(q, (x, H * 3 + 10), q); x += q.width + 6
        o.save(sys.argv[1])
