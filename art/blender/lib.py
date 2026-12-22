"""Mesh toolkit shared by every Abyssal Atlas asset script (Blender 5.x / bpy).

Vertex data contract (read by game/shaders/*):
  COLOR.rgb  albedo in sRGB, already multiplied by baked ambient occlusion
  COLOR.a    1 - emission strength
  UV.x       rig channel   (meaning depends on the asset, 0 = rigid)
  UV.y       rig weight    (0 at the anchor, 1 at the free end)
Assets face +X, up is +Y, +Z points at the camera (Godot axes).
"""
import math, os, random
import bpy, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "models")


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def mix(a, b, t):
    return np.asarray(a) * (1 - t) + np.asarray(b) * t


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


class Mesh:
    """Accumulates verts plus per-face colours and rig data."""

    def __init__(self):
        self.v, self.rig, self.f, self.fc, self.fs = [], [], [], [], []

    def vert(self, p, rig=(0, 0)):
        self.v.append((float(p[0]), float(p[1]), float(p[2])))
        self.rig.append(rig)
        return len(self.v) - 1

    def face(self, idx, col, shade_smooth=True, emit=0.0):
        """col: one rgb, or one rgb per corner."""
        c = np.asarray(col, float)
        if c.ndim == 1:
            c = np.tile(c, (len(idx), 1))
        self.f.append(tuple(idx))
        self.fc.append([(x[0], x[1], x[2], 1.0 - emit) for x in c])
        self.fs.append(shade_smooth)

    def grid(self, pts, col, rig=None, close_u=False, close_v=False, emit=0.0, sm=True):
        """pts[i][j] surface. col(i, j, p) -> rgb evaluated per corner."""
        n, m = len(pts), len(pts[0])
        ids = [[self.vert(pts[i][j], rig(i, j) if rig else (0, 0)) for j in range(m)] for i in range(n)]
        cs = [[col(i, j, pts[i][j]) if callable(col) else col for j in range(m)] for i in range(n)]
        for i in range(n if close_u else n - 1):
            for j in range(m if close_v else m - 1):
                a, b = (i + 1) % n, (j + 1) % m
                self.face([ids[i][j], ids[a][j], ids[a][b], ids[i][b]],
                          [cs[i][j], cs[a][j], cs[a][b], cs[i][b]], sm, emit)
        return ids

    def tube(self, path, radii, col, seg=7, rig=None, cap=True, emit=0.0, squash=(1, 1), sm=True):
        """Sweep a ring along path. col(t, ang) or rgb. rig(t)->(channel, weight)."""
        P = [np.asarray(p, float) for p in path]
        n = len(P)
        if np.isscalar(radii):
            radii = [radii] * n
        up = np.array([0.123, 0.2, 1.0])
        rings, prev = [], None
        for i in range(n):
            t = P[min(i + 1, n - 1)] - P[max(i - 1, 0)]
            t = t / (np.linalg.norm(t) + 1e-9)
            u = np.cross(t, up if prev is None else np.cross(prev, t))
            if np.linalg.norm(u) < 1e-5:
                u = np.cross(t, [1, 0.1, 0])
            u /= np.linalg.norm(u)
            w = np.cross(t, u)
            prev = u
            rings.append([P[i] + radii[i] * (math.cos(a) * u * squash[0] + math.sin(a) * w * squash[1])
                          for a in np.linspace(0, 2 * math.pi, seg, endpoint=False)])
        if cap:  # rounded ends
            for end, nb in ((n - 1, n - 2), (0, 1)):
                d = P[end] - P[nb]
                d = d / (np.linalg.norm(d) + 1e-9)
                extra = []
                for k in (0.75,):
                    s = math.sqrt(1 - k * k)
                    extra.append([P[end] + d * radii[end] * k + (q - P[end]) * s for q in rings[end if end else 0]])
                if end:
                    tail = extra
                else:
                    head = extra[::-1]
            rings = head + rings + tail
        k = len(rings)
        off = 1 if cap else 0
        tt = lambda i: min(max((i - off) / max(n - 1, 1), 0), 1)
        ids = self.grid(rings, (lambda i, j, p: col(tt(i), 2 * math.pi * j / seg)) if callable(col) else col,
                        (lambda i, j: rig(tt(i))) if rig else None, close_v=True, emit=emit, sm=sm)
        if cap:
            for r in (ids[0], ids[-1]):
                c = col(0 if r is ids[0] else 1, 0) if callable(col) else col
                self.face(r, c, sm, emit)
        return ids

    def ellipsoid(self, c, r, col, nu=10, nv=14, rig=(0, 0), emit=0.0, sm=True):
        c, r = np.asarray(c, float), np.broadcast_to(np.asarray(r, float), 3)
        pts = [[c + r * np.array([math.cos(b) * math.cos(a), math.sin(a), math.sin(b) * math.cos(a)])
                for b in np.linspace(0, 2 * math.pi, nv, endpoint=False)]
               for a in np.linspace(-math.pi / 2 + .02, math.pi / 2 - .02, nu)]
        return self.grid(pts, (lambda i, j, p: col(p)) if callable(col) else col, lambda i, j: rig,
                         close_v=True, emit=emit, sm=sm)

    def box(self, lo, hi, col, rig=(0, 0), emit=0.0, taper=0.0):
        lo, hi = np.minimum(lo, hi).astype(float), np.maximum(lo, hi).astype(float)
        vs = []
        for y in (0, 1):
            ins = taper * y
            for x, z in ((0, 0), (1, 0), (1, 1), (0, 1)):
                p = [hi[0] - ins if x else lo[0] + ins, hi[1] if y else lo[1], hi[2] - ins * .5 if z else lo[2] + ins * .5]
                vs.append(self.vert(p, rig))
        for q in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
            self.face([vs[i] for i in q], col, False, emit)

    def merge(self, other, xf=lambda p: p, colf=None):
        o = len(self.v)
        self.v += [tuple(map(float, xf(np.array(p)))) for p in other.v]
        self.rig += other.rig
        self.f += [tuple(i + o for i in f) for f in other.f]
        self.fc += [[(*colf(np.array(c[:3])), c[3]) for c in fc] for fc in other.fc] if colf else other.fc
        self.fs += other.fs

    # ---- finishing -------------------------------------------------------
    def bake_ao(self, dist=1.2, strength=0.6, rays=20, seed=1, floor=False):
        rng = np.random.default_rng(seed)
        tree = BVHTree.FromPolygons([Vector(v) for v in self.v], self.f)
        N = np.zeros((len(self.v), 3))
        V = np.array(self.v)
        import bmesh
        bm = bmesh.new()
        bv = [bm.verts.new(v) for v in self.v]
        for f in self.f:
            try: bm.faces.new([bv[i] for i in f])
            except ValueError: pass
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.verts.index_update()
        for f in bm.faces:
            n = np.array(f.normal) * f.calc_area()
            for v in f.verts: N[v.index] += n
        bm.free()
        N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
        d = rng.normal(size=(rays, 3))
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        occ = np.zeros(len(V))
        for i in range(len(V)):
            D = np.where((d @ N[i])[:, None] < 0, -d, d)
            h = 0.0
            o = Vector(V[i] + N[i] * 0.02 * dist)
            for q in D:
                r = tree.ray_cast(o, Vector(q), dist)
                if r[0] is not None:
                    h += 1 - 0.6 * r[3] / dist
                elif floor and q[1] < 0 and V[i][1] < dist:
                    h += 0.5
            occ[i] = 1 - strength * h / rays
        tint = np.array([1.0, 1.06, 1.18])  # occlusion drifts towards blue, like the reference shadows
        for k, f in enumerate(self.f):
            self.fc[k] = [(*np.clip(np.array(c[:3]) * mix(tint * occ[i], [1, 1, 1], occ[i]) * mix(occ[i], 1, .15), 0, 1), c[3])
                          if c[3] > .5 else c for c, i in zip(self.fc[k], f)]
        return self

    def to_object(self, name, fix_normals=True):
        me = bpy.data.meshes.new(name)
        me.from_pydata([(v[0], -v[2], v[1]) for v in self.v], [], self.f)  # Godot -> Blender axes
        ca = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        ca.data.foreach_set("color", np.array([c for fc in self.fc for c in fc], np.float32).ravel())
        uv = me.uv_layers.new(name="UVMap")
        # glTF flips V, so pre-flip to receive the raw weight in Godot
        uv.data.foreach_set("uv", np.array([(self.rig[i][0], 1 - self.rig[i][1]) for f in self.f for i in f], np.float32).ravel())
        me.polygons.foreach_set("use_smooth", self.fs)
        me.update()
        if fix_normals:
            import bmesh
            bm = bmesh.new(); bm.from_mesh(me)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export(name, parts, origins=None):
    """parts: {node_name: Mesh}. origins: {node_name: pivot} for animated parts."""
    reset()
    tris = 0
    for n, m in parts.items():
        o = (origins or {}).get(n)
        if o is not None:
            m.v = [tuple(np.array(v) - o) for v in m.v]
        ob = m.to_object(n)
        if o is not None:
            ob.location = (o[0], -o[2], o[1])
        tris += sum(len(f) - 2 for f in m.f)
    path = os.path.abspath(os.path.join(OUT, name + ".glb"))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_materials="NONE",
                              export_active_vertex_color_when_no_material=True, export_yup=True)
    print(f"ASSET {name:18s} tris={tris}")


def rnd_dir(rng, up=0.5):
    d = rng.normal(size=3); d /= np.linalg.norm(d); d[1] = abs(d[1]) + up
    return d / np.linalg.norm(d)
