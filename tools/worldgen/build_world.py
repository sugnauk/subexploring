"""Bakes the handcrafted ocean into streamable chunks.  python3 tools/worldgen/build_world.py

layout.py   geography as signed-distance shapes in the gameplay plane (z = 0)
this file   3D expansion, stone block carving, marching cubes, AO, collision, dressing
Output (game/world/): world.pack (zstd blobs), world.json (index), solid.png (navigation raster)
"""
import json, os, sys, numpy as np, zstandard
from concurrent.futures import ProcessPoolExecutor
from scipy import ndimage as ndi
from skimage import measure
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
import layout as L
import wreck as K

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "world")
H = 0.5
Z0, Z1 = -14.0, 6.0
CH = 32
nx, ny, nz = int((L.X1 - L.X0) / H) + 1, int((L.Y1 - L.Y0) / H) + 1, int((Z1 - Z0) / H) + 1
zs = np.linspace(Z0, Z1, nz, dtype=np.float32)


def hash3(i, j, k, s=0):
    n = (i * 73856093) ^ (j * 19349663) ^ (k * 83492791) ^ (s * 2654435)
    n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
    return ((n ^ (n >> 16)) & 0xffff).astype(np.float32) / 65535


def vnoise(shape, cell, seed, h=H):
    """Smooth value noise on a (h*index) grid."""
    r = np.random.default_rng(seed)
    dims = [int(s * h / c) + 4 for s, c in zip(shape, cell)]
    g = r.random(dims, dtype=np.float32)
    zoom = [np.arange(s) * h / c + 1 for s, c in zip(shape, cell)]
    for ax in range(len(shape)):
        x = zoom[ax]; i = np.floor(x).astype(int); f = x - i; f = (f * f * (3 - 2 * f)).astype(np.float32)
        sh = [1] * len(shape); sh[ax] = -1
        g = np.take(g, i, ax) * (1 - f.reshape(sh)) + np.take(g, i + 1, ax) * f.reshape(sh)
    return g * 2 - 1


def anoise(org, shape, cell, seed, h=H):
    """The same noise on a lattice fixed to the world, so separately baked tiles meet exactly."""
    ax = []
    for o, s, c in zip(org, shape, cell):
        x = (o + np.arange(s) * h) / c; i = np.floor(x).astype(np.int64); f = x - i; ax.append((i, (f * f * (3 - 2 * f)).astype(np.float32)))
    lo = [a[0][0] for a in ax]; n = [a[0][-1] - a[0][0] + 2 for a in ax]
    I = np.meshgrid(*[np.arange(l, l + k) for l, k in zip(lo, n)], indexing="ij"); g = hash3(*I, seed + 77)
    for d in range(3):
        i, f = ax[d]; sh = [1] * 3; sh[d] = -1; f = f.reshape(sh)
        g = np.take(g, i - lo[d], d) * (1 - f) + np.take(g, i - lo[d] + 1, d) * f
    return g * 2 - 1


def blocks(X, Y, Z, size, seed):
    """Per-block random protrusion: columnar masonry-like jointing, rows offset like real strata."""
    j = np.floor(Y / size[1] + .3 * np.floor(X / 7.0)).astype(np.int64)
    i = np.floor(X / size[0] + hash3(j, j * 0, j * 0, seed) * .9).astype(np.int64)
    k = np.floor(Z / size[2] + hash3(i, j, j * 0, seed + 1) * .5).astype(np.int64)
    return hash3(i, j, k, seed + 2) - .5


def carve(d2, floor, xs, ys, zs, seed=0, thin=False, slope=None, world=False, seal=None, hollow=None, town=None):
    """d2: rock sdf in plane (neg inside); floor: height per column. -> solid field (neg inside), rock mask"""
    shp = (len(xs), len(ys), len(zs))
    vnoise = (lambda sh, c, sd: anoise((xs[0], ys[0], zs[0]), sh, c, sd)) if world else globals()["vnoise"]
    X, Y, Z = np.meshgrid(xs, ys, zs, indexing="ij", sparse=False)
    wx = vnoise(shp, (5, 4, 5), seed + 1) * .7
    wy = vnoise(shp, (6, 5, 6), seed + 2) * .45
    back = np.where(zs < 0, -np.minimum(-zs, 12) * (.10 if thin else .36), 0)
    front = np.where(zs > 0, (zs / 4.6) ** 2 * 2.6, 0)
    if thin: back = np.where(zs < -2, ((-zs - 2) / 5) ** 2 * 3, 0)
    # deep interiors must still close with a face in front of the camera, never run out of grid
    zk = np.clip(zs / 2.0, 0, 1)[None, None, :]
    r = np.maximum(d2[:, :, None], -30 + zk * 28.2) + (back + front)[None, None, :]
    if slope is not None: r = r - np.where(zs < 0, np.minimum(-zs, 12), 0)[None, None, :] * (slope[:, :, None] - .36)
    if seal is not None: r = r - (np.clip((-zs - 4.5) / 7.5, 0, 1) ** 1.4)[None, None, :] * seal[:, :, None] * 24       # chambers end in a rear wall
    amp = np.clip(1 - np.abs(r) / 6, .15, 1)
    r = r + amp * (blocks(X + wx, Y + wy, Z, (1.6, 2.2, 1.7), seed + 3) * 1.5
                   + blocks(X + wx, Y + wy, Z + wx, (.8, 1.1, .9), seed + 9) * .7
                   + vnoise(shp, (7, 6, 7), seed + 4) * .9)
    # ledge undercut: strata stick out every ~3.4 m
    r = r - .45 * np.clip(np.sin((Y + wy * 1.5) * 1.85) - .3, 0, 1)
    r[:, :, -1] = np.maximum(r[:, :, -1], .5)
    if floor is None: return r, r < 9
    f = Y - floor[:, None, None] + np.where(zs > 0, zs * .16, zs * .02)[None, None, :] + vnoise(shp, (9, 9, 5), seed + 6) * .35
    if hollow is not None: f = np.maximum(f, (3 - hollow)[:, :, None])           # great rooms open below the general floor
    if town is not None: w = (town * np.clip((-d2 - 1) / 2, 0, 1))[:, :, None]; f = f * (1 - w) + np.maximum(f, .5) * w       # under the city the rock is solid by itself: no step where sand would take over
    k = 1.1  # smooth union so rock sinks into sand
    h = np.clip(.5 + .5 * (r - f) / k, 0, 1)
    return r * (1 - h) + f * h - k * h * (1 - h) * .5, r < f


def mesh_from(field, rock, org, h=H):
    if field.min() > 0 or field.max() < 0: return None
    v, f, n, _ = measure.marching_cubes(field, 0.0, gradient_direction="ascent")
    return v, f


def extract(field, rock, occ, org, lo, hi, h=H):
    """Mesh for index box lo..hi (inclusive of shared border)."""
    s = tuple(slice(a, b) for a, b in zip(lo, hi))
    sub = field[s]
    if sub.min() > 0 or sub.max() < 0: return None
    v, f, _, _ = measure.marching_cubes(sub, 0.0)
    v = v + np.array(lo)
    c = v.T
    g = np.stack([ndi.map_coordinates(G, c, order=1, mode="nearest") for G in GRAD_FN(field, lo, hi, v)], 1)
    n = g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-9)
    # AO from blurred occupancy sampled just off the surface
    p1, p2 = (v + n * 1.6).T, (v + n * 4.5).T
    ao = 1 - .75 * np.clip((ndi.map_coordinates(occ[0], p1, order=1, mode="nearest") - .22) * 1.7, 0, 1) \
           - .55 * np.clip((ndi.map_coordinates(occ[1], p2, order=1, mode="nearest") - .25) * 1.6, 0, 1)
    rk = ndi.map_coordinates(rock, c, order=1, mode="nearest")
    # winding: make faces agree with outward normals (Godot: clockwise front)
    a, b, e = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    fl = (np.cross(b - a, e - a) * n[f[:, 0]]).sum(1) > 0
    f = f.copy(); f[fl] = f[fl][:, ::-1]
    pos = v * h + np.array(org)
    return pos.astype(np.float32), n.astype(np.float32), np.clip(ao, .12, 1), np.clip(rk, 0, 1), f.astype(np.int32)


def GRAD_FN(field, lo, hi, v):
    l = [max(a - 2, 0) for a in lo]
    s = tuple(slice(a, b + 2) for a, b in zip(l, hi))
    sub = ndi.gaussian_filter(field[s], .4)
    out = []
    for G in np.gradient(sub):
        full = np.zeros(1)
        out.append(_Off(G, l))
    return out


class _Off:
    def __init__(s, a, o): s.a, s.o = a, o


_mc = ndi.map_coordinates
def _map(a, c, **k):
    if isinstance(a, _Off): return _mc(a.a, np.asarray(c) - np.array(a.o)[:, None], **k)
    return _mc(a, c, **k)
ndi.map_coordinates = _map


class Pack:
    def __init__(s): s.b = bytearray(); s.z = zstandard.ZstdCompressor(level=15)
    def add(s, arr):
        raw = np.ascontiguousarray(arr).tobytes(); c = s.z.compress(raw)
        o = len(s.b); s.b += c
        return [o, len(c), len(raw)]


def pack_mesh(P, m):
    pos, n, ao, rk, f = m
    col = np.zeros((len(pos), 4), np.uint8)
    col[:, 0] = (ao * 255).astype(np.uint8); col[:, 1] = (rk * 255).astype(np.uint8); col[:, 3] = 255
    return dict(v=P.add(pos), n=P.add(n), c=P.add(col.astype(np.float32) / 255), i=P.add(f), lo=pos.min(0).round(2).tolist(), hi=pos.max(0).round(2).tolist())


# ------------------------------------------------------------------ dressing
def scatter(mesh, rng, dens, table, zlim=(-12, 4.4), scale=1.0):
    """Area-weighted candidates -> clustered species choice -> spacing rejection."""
    pos, n, ao, rk, f = mesh
    a, b, c = pos[f[:, 0]], pos[f[:, 1]], pos[f[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2
    cnt = int(area.sum() * dens)
    if cnt == 0: return []
    t = rng.choice(len(f), cnt, p=area / area.sum())
    u, w = rng.random(cnt), rng.random(cnt); s = u + w > 1; u[s], w[s] = 1 - u[s], 1 - w[s]
    p = a[t] + (b[t] - a[t]) * u[:, None] + (c[t] - a[t]) * w[:, None]
    nn = n[f[t, 0]]; r = rk[f[t, 0]]; o = ao[f[t, 0]]
    out, grid = [], {}
    for i in range(cnt):
        x, y, z = p[i]
        if not zlim[0] < z < zlim[1]: continue
        slot = "top" if nn[i][1] > .62 else ("under" if nn[i][1] < -.45 else "wall")
        if slot == "top" and r[i] < .4: slot = "sand"
        if slot == "top" and rng.random() < .16 and nn[i][2] > -.2: slot = "lip"
        zone = L.zone(x, y)
        opts = table.get(zone, {}).get(slot)
        if not opts: continue
        # low frequency patches: neighbours favour the same species
        cl = hash3(*(np.array(q, np.int64) for q in (int(x // 6), int(y // 5), int(z // 6))), 5)
        ws = np.array([k[1] * (3.5 if abs((j / len(opts)) - float(cl)) < .22 else .55) for j, k in enumerate(opts)])
        k = opts[rng.choice(len(opts), p=ws / ws.sum())]
        kind, _, (s0, s1), rad = k
        if kind is None: continue
        s_ = rng.uniform(s0, s1) * scale; rr = rad * s_
        key = (int(x // 3), int(y // 3), int(z // 3))
        if any((q[0] - x) ** 2 + (q[1] - y) ** 2 + (q[2] - z) ** 2 < (max(rr, q[3]) * (1.0 if q[4] != kind else .8)) ** 2
               for dx in (-1, 0, 1) for dy in (-1, 0, 1) for dz in (-1, 0, 1) for q in grid.get((key[0] + dx, key[1] + dy, key[2] + dz), ())): continue
        grid.setdefault(key, []).append((x, y, z, rr, kind))
        out.append((kind, x, y, z, s_, rng.uniform(-.7, .7) if slot != "lip" else rng.uniform(-.2, .2), float(nn[i][0]) * (.5 if slot in ("top", "sand") and not kind.startswith("table") else 0), rng.random()))
    return out


def group(insts):
    g = {}
    for k, *r in insts: g.setdefault(k, []).append([round(float(v), 3) for v in r])
    return g


def backdrop(job):
    """Free-standing rock pieces (arches, mounds, spires) used in the parallax layers."""
    name, w, h_, fn, seed, base = job
    h = .5; xs = np.arange(-w / 2 - 2, w / 2 + 2 + h, h, dtype=np.float32); ys = np.arange(base - 2, h_ + 3 + h, h, dtype=np.float32); z = np.arange(-6, 6 + h, h, dtype=np.float32)
    X, Y = np.meshgrid(xs, ys, indexing="ij")
    d, rock = carve(fn(X, Y).astype(np.float32), None, xs, ys, z, seed, thin=True)
    d = np.pad(d, 1, constant_values=5)
    occ = [ndi.gaussian_filter((d < 0).astype(np.float32), s) for s in (1.6, 4)]
    m = extract(d, np.ones_like(d), occ, (xs[0] - h, ys[0] - h, z[0] - h), (0, 0, 0), d.shape)
    rng = np.random.default_rng(seed)
    L.FORCE_ZONE = "backdrop"
    ins = scatter(m, rng, 1.6, L.DRESS, (-5, 6), 1.0)
    return name, m, ins


def shared(name, dtype):
    return np.memmap("/dev/shm/atlas_" + name, dtype, "w+", shape=(nx, ny, nz))


TILE = 128                                                  # voxels per side when carving in parallel
def carve_tile(job):
    i, j = job; a, b = np.s_[i:min(i + TILE, nx)], np.s_[j:min(j + TILE, ny)]
    d, f = D2[a, b], FL[a]; near = np.abs(d).min() < 13 or np.abs(YS[b][None] - f[:, None]).min() < 5
    town = np.clip((44 - L.quarter(*np.meshgrid(XS[a], YS[b], indexing="ij"))) / 6, 0, 1).astype(np.float32); near = near or town.max() > 0
    if not near:
        FIELD[a, b] = np.minimum(d, np.maximum(YS[b][None] - f[:, None], 3 - VD[a, b]))[:, :, None].clip(-6, 6); ROCK[a, b] = 1; return
    F, R = carve(d, f, XS[a], YS[b], zs, slope=SL[a, b], world=True, seal=L.sealed(*np.meshgrid(XS[a], YS[b], indexing="ij")).astype(np.float32), hollow=VD[a, b], town=town if town.max() > 0 else None)
    FIELD[a, b] = F; ROCK[a, b] = R * (1 - L.sandy(*np.meshgrid(XS[a], YS[b], indexing="ij")))[:, :, None]


def carve_reef(_):
    """The reef block keeps its original stones: baked on its own grid, blended into the wider sea."""
    rx, ry = int((L.REEF[1] - L.X0) / H) + 1, int((L.Y1 - L.REEF[2]) / H) + 1
    a, b = np.s_[:rx], np.s_[ny - ry:]
    F2, R2 = carve(D2[a, b], FL[a], XS[a], YS[b], zs, slope=SL[a, b])
    w = (np.clip((414 - XS[a]) / 8, 0, 1)[:, None] * np.clip((YS[b] + 142) / 4, 0, 1)[None])[:, :, None].astype(np.float32)
    return F2.astype(np.float32), R2, w


def region_chunk(args):
    cx, cy = args
    n = int(CH / H); lo = (cx * n, cy * n, 0); hi = (min(cx * n + n + 1, nx), min(cy * n + n + 1, ny), nz)
    c = FIELD[lo[0]:hi[0], lo[1]:hi[1]]
    if c.min() > 0 or c.max() < 0 or FARR[lo[0]:hi[0], lo[1]:hi[1]].min() > 40: return cx, cy, None, None     # rock no camera ever reaches
    o = [max(lo[0] - 17, 0), max(lo[1] - 17, 0)]; s = np.s_[o[0]:hi[0] + 17, o[1]:hi[1] + 17]
    F = np.array(FIELD[s]); sol = (F < 0).astype(np.float32); occ = [ndi.gaussian_filter(sol, k) for k in (1.6, 4)]
    m = extract(F, np.array(ROCK[s], np.float32), occ, (L.X0 + o[0] * H, L.Y0 + o[1] * H, Z0), (lo[0] - o[0], lo[1] - o[1], 0), (hi[0] - o[0], hi[1] - o[1], nz))
    if m is None: return cx, cy, None, None
    m = (np.round(m[0] * 128) / 128, np.round(m[1] * 32) / 32, *m[2:])          # compresses far better, invisible at this scale
    L.FORCE_ZONE = None                                 # this worker may just have dressed a backdrop
    rng = np.random.default_rng((cx * 977 + round((cy * CH + L.Y0 + 144) / CH) * 31 + 5) % 2**32)
    ins = [i for i in scatter(m, rng, 1.5, L.DRESS) if not L.clear(i[0], i[1], i[2], i[3])]
    return cx, cy, m, ins


def main():
    global FARR, FIELD, ROCK, D2, FL, SL, XS, YS, VD
    os.makedirs(OUT, exist_ok=True)
    xs, ys = np.linspace(L.X0, L.X1, nx, dtype=np.float32), np.linspace(L.Y0, L.Y1, ny, dtype=np.float32)
    X, Y = np.meshgrid(xs, ys, indexing="ij"); XS, YS = xs, ys
    D2 = L.rock(X, Y).astype(np.float32); FL = fl = L.floor(xs).astype(np.float32); SL = L.back(X, Y).astype(np.float32); VD = L.U(L.hollow(X, Y), L.quarter(X, Y)).astype(np.float32)
    FIELD, ROCK = shared("field", np.float32), shared("rock", np.float32)
    with ProcessPoolExecutor(4) as ex:
        reef = ex.submit(carve_reef, 0); list(ex.map(carve_tile, [(i, j) for i in range(0, nx, TILE) for j in range(0, ny, TILE)])); F2, R2, w = reef.result()
    a, b = np.s_[:F2.shape[0]], np.s_[ny - F2.shape[1]:]
    FIELD[a, b] = F2 * w + FIELD[a, b] * (1 - w); ROCK[a, b] = R2 * w + ROCK[a, b] * (1 - w); del F2, R2, w
    FIELD[:, :, 0] = np.maximum(FIELD[:, :, 0], .0) + .01  # close the back
    P, idx = Pack(), dict(h=H, chunk=CH, bounds=[L.X0, L.Y0, L.X1, L.Y1], chunks={}, backdrops={}, layers=[], landmarks=L.LANDMARKS)
    # collision: contour of a thin slab around the gameplay plane
    k0 = int(round(-Z0 / H)); slab = np.minimum(FIELD[:, :, k0], np.minimum(FIELD[:, :, k0 - 1], FIELD[:, :, k0 + 1]))
    slab = np.pad(slab, 1, constant_values=3.0); solid = slab[1:-1, 1:-1].copy()
    wst, wpl = K.build(OUT); steel = np.minimum(wst, wpl)
    for i, j in ((i, j) for i in range(nx) if K.X0 < xs[i] < K.X1 for j in range(ny) if K.Y0 < ys[j] < K.Y1): solid[i, j] = min(solid[i, j], steel[min(int((K.Y1 - ys[j]) * K.R), K.H - 1), min(int((xs[i] - K.X0) * K.R), K.W - 1)])
    segs = {}
    for c in measure.find_contours(slab, 0.0):
        c = measure.approximate_polygon(c, .22); c = (c - 1) * H + [L.X0, L.Y0]
        for a, b in zip(c[:-1], c[1:]):
            m_ = (a + b) / 2; segs.setdefault((int((m_[0] - L.X0) // CH), int((m_[1] - L.Y0) // CH)), []).append([*a, *b])
    for q in K.collision(wst) + K.collision(wpl):
        segs.setdefault((int(((q[0] + q[2]) / 2 - L.X0) // CH), int(((q[1] + q[3]) / 2 - L.Y0) // CH)), []).append(q)
    open_ = np.clip(solid * 40 + 128, 0, 255).astype(np.uint8)  # signed distance-ish raster, >128 = water
    Image.fromarray(open_.T[::-1]).save(os.path.join(OUT, "solid.png"))
    # cutaway raster: R = interior depth, G = openness of the surroundings (cave walls darken so passages read)
    from scipy.ndimage import gaussian_filter, distance_transform_edt
    wet = slab[1:-1, 1:-1] > 0
    sky = np.logical_and.accumulate(wet[:, ::-1], axis=1)[:, ::-1]          # water with a clear column to the surface
    sky |= L.rooms(X, Y) < 1.5                                              # rooms this size read as open water
    blur = lambda a: gaussian_filter(a.astype(np.float32), 4.5 / H, mode="nearest")
    wide = (blur(sky) + .02) / (blur(wet) + .02)
    FARR = distance_transform_edt(~wet); deep = np.clip(FARR * H * 50, 0, 255).astype(np.uint8)
    Image.fromarray(np.dstack([deep.T[::-1], (wide.T[::-1].clip(0, 1) * 255).astype(np.uint8), open_.T[::-1] * 0])).resize((nx // 2, ny // 2)).save(os.path.join(OUT, "cutaway.png"))
    jobs = [(i, j) for i in range(int(np.ceil((L.X1 - L.X0) / CH))) for j in range(int(np.ceil((L.Y1 - L.Y0) / CH)))]
    total = [0, 0]
    with ProcessPoolExecutor(4) as ex:
        bd = list(ex.map(backdrop, L.BACKDROPS))
        for cx, cy, m, ins in ex.map(region_chunk, jobs):
            if m is None: continue
            e = pack_mesh(P, m); e["props"] = group(ins)
            e["seg"] = P.add(np.array(segs.get((cx, cy), np.zeros((0, 4))), np.float32))
            idx["chunks"][f"{cx},{cy}"] = e; total[0] += len(m[4]); total[1] += len(ins)
    for name, m, ins in bd:
        e = pack_mesh(P, m); e["props"] = group(ins); idx["backdrops"][name] = e; total[0] += len(m[4])
    snap = lambda x, y, z: snap_y(FIELD, x, y, z)
    hero = []
    for kind, x, y, z, s, yaw, tilt in L.HERO: hero.append((kind, x, snap(x, y, z), z, s, yaw, tilt, .5))
    idx["hero"] = group(hero)
    idx["layers"] = L.LAYERS; idx["deeps"] = L.DEEPS
    Q = L.Q; drop = lambda x, y, z=0: round(float(snap(x, y, z)), 2)
    idx["clams"] = [[x, drop(x, y, z), z, s, p, i] for i, (x, y, z, s, p) in enumerate(Q.CLAMS)]
    idx["vault"], idx["lava"], idx["heat"], idx["lamps"], idx["shafts"] = Q.VAULT, Q.LAVA, Q.HEAT, Q.LAMPS, Q.SHAFTS
    idx["loot"] = [[k, item, x, drop(x, y)] for k, item, x, y in Q.LOOT]
    rng = np.random.default_rng(99); nodes = []
    at = lambda x, y: solid[min(int(round((x - L.X0) / H)), nx - 1), min(int(round((y - L.Y0) / H)), ny - 1)]
    for item, (x0, x1), (y0, y1), want in Q.NODES:
        got = tries = 0
        while got < want and tries < 9000:
            tries += 1; x, y = float(rng.uniform(x0, x1)), float(rng.uniform(y0, y1))
            if at(x, y) < 1.2: continue
            g = drop(x, y)
            if g < y0 - 3 or at(x, g + 1.4) < .7 or any(abs(x - q[2]) + abs(g - q[3]) < 6 for q in nodes): continue
            nodes.append([f"{item}_{len(nodes)}", item, round(x, 2), g]); got += 1
    from scipy.ndimage import label
    sea, _ = label(solid > 1.25); home = sea[int((30 - L.X0) / H), int((-6 - L.Y0) / H)]          # water a hull can sail to from the harbour
    def reach(x, y, r=14):                                                                        # 14 cells is the claw's length
        i, j = int((x - L.X0) / H), int((y - L.Y0) / H); return bool((sea[max(i - r, 0):i + r + 1, max(j - r, 0):j + r + 1] == home).any())
    for q in L.LANDMARKS: assert reach(q["x"], q["y"], 8), f"landmark {q['id']} is sealed in rock"
    for q in idx["loot"]: assert reach(q[2], q[3]), f"loot {q[0]} cannot be reached"
    idx["nodes"] = [q for q in nodes if reach(q[2], q[3])]; print("nodes", len(idx["nodes"]), "of", len(nodes))
    idx["wreck"] = dict(rect=[K.X0, K.Y0, K.X1, K.Y1], deck=pack_mesh(P, K.sides(wst, 1.0, -9.0, .05)), plate=pack_mesh(P, K.sides(wpl, .5, -.4, .05)),
        props=K.PROPS, lights=K.LIGHTS, loot=K.LOOT, weak=K.WEAK, ports=[[*K.wall(k, x, y), r, k] for k, x, y, r in K.PORTS])
    idx["floor"] = [round(float(v), 2) for v in fl[::4]]; idx["floor_step"] = H * 4
    idx["bed"] = [round(float(v), 2) for v in L.bed(xs[::4])]
    open(os.path.join(OUT, "world.pack"), "wb").write(P.b)
    json.dump(idx, open(os.path.join(OUT, "world.json"), "w"), separators=(",", ":"))
    print("tris", total[0], "props", total[1], "chunks", len(idx["chunks"]), "pack MB", round(len(P.b) / 1e6, 1), "json KB", os.path.getsize(os.path.join(OUT, "world.json")) // 1024)


def snap_y(F, x, y, z):
    i, k = int(round((x - L.X0) / H)), int(round((z - Z0) / H)); j = int(round((y - L.Y0) / H))
    k = min(max(k, 1), nz - 1)
    while j > 0 and F[i, j, k] > 0: j -= 1
    while j < ny - 1 and F[i, j, k] <= 0: j += 1
    a, b = F[i, j - 1, k], F[i, j, k]
    return L.Y0 + (j - 1 + a / (a - b + 1e-9)) * H - .06


if __name__ == "__main__":
    main()
    for n in ("field", "rock"): os.remove("/dev/shm/atlas_" + n)
