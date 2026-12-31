"""Sculpting core: implicit muscle/bone shapes -> smooth mesh -> bone weights -> baked skin.

Authoring space: x = sideways (only x >= 0 is sculpted, the other half is mirrored),
y = up, f = forward. Exported space is Roblox: (x, y, -f).
"""
import numpy as np
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
import fast_simplification, xatlas

V = lambda *a: np.array(a, float)
TEX = 512
STRIP = 64  # bottom rows of the texture hold shared charts: eye, lid, teeth, claws, horns


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


def catmull(pts, n):
    """Smooth curve through rows of pts (any number of columns), n samples per span."""
    p = np.array(pts, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = p[i - 1:i + 3]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(p[-2])
    return np.array(out)


# ------------------------------------------------------------------ noise
_rng = np.random.default_rng(7)
_perm = np.tile(_rng.permutation(256), 3)
_grad = _rng.normal(size=(256, 3))
_grad /= np.linalg.norm(_grad, axis=1)[:, None]


def noise(p):
    i = np.floor(p).astype(int)
    f = p - i
    i &= 255
    u = f * f * f * (f * (f * 6 - 15) + 10)
    r = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                h = _perm[_perm[_perm[i[:, 0] + dx] + i[:, 1] + dy] + i[:, 2] + dz]
                g = (_grad[h] * (f - V(dx, dy, dz))).sum(1)
                w = np.where(dx, u[:, 0], 1 - u[:, 0]) * np.where(dy, u[:, 1], 1 - u[:, 1]) * np.where(dz, u[:, 2], 1 - u[:, 2])
                r = r + w * g
    return r * 1.6


def fbm(p, octaves=4):
    r, a = 0, 1.0
    for o in range(octaves):
        r = r + a * noise(p * 2 ** o + o * 17.3)
        a *= 0.5
    return r


# ------------------------------------------------------------------ shapes
class Shape:
    """Elliptical capsule from A to B. ra/rb = (sideways, vertical) radii at each end."""

    def __init__(s, A, B, ra, rb, bone, k, up=None, op="add"):
        s.A, s.B, s.bone, s.k, s.op = V(*A), V(*B), bone, k, op
        s.ra, s.rb = np.broadcast_to(np.array(ra, float), 2).copy(), np.broadcast_to(np.array(rb, float), 2).copy()
        ax = s.B - s.A
        s.L = np.linalg.norm(ax)
        s.ax = ax / s.L if s.L > 1e-9 else V(0, 0, 1)
        side = V(1, 0, 0) if up is None else np.cross(V(*up), s.ax)
        side = side - s.ax * side.dot(s.ax)
        if np.linalg.norm(side) < 1e-3:
            side = np.cross(s.ax, V(0, 0, 1))
        s.side = side / np.linalg.norm(side)
        s.nor = np.cross(s.ax, s.side)
        m = max(s.ra.max(), s.rb.max()) + k + 0.02
        s.lo, s.hi = np.minimum(s.A, s.B) - m, np.maximum(s.A, s.B) + m

    def dist(s, p):
        q = p - s.A
        t = np.clip(q @ s.ax / s.L, 0, 1) if s.L > 1e-9 else np.zeros(len(p))
        r = s.ra + (s.rb - s.ra) * t[:, None]
        w = q @ s.ax - t * s.L
        u, v = q @ s.side, q @ s.nor
        rm = r.min(1)
        k0 = np.sqrt((u / r[:, 0]) ** 2 + (v / r[:, 1]) ** 2 + (w / rm) ** 2)
        k1 = np.sqrt((u / r[:, 0] ** 2) ** 2 + (v / r[:, 1] ** 2) ** 2 + (w / rm ** 2) ** 2)
        return np.where(k1 > 1e-6, k0 * (k0 - 1) / np.maximum(k1, 1e-6), -rm)


class Blob:
    """Ellipsoid. radii along (forward axis, up axis, sideways axis)."""

    def __init__(s, c, r, bone, k, fwd=(0, 0, 1), up=(0, 1, 0), op="add"):
        s.c, s.r, s.bone, s.k, s.op = V(*c), V(*r), bone, k, op
        f = V(*fwd) / np.linalg.norm(fwd)
        u = V(*up) - f * V(*up).dot(f)
        u /= np.linalg.norm(u)
        s.M = np.stack([f, u, np.cross(u, f)], 1)
        m = s.r.max() + k + 0.02
        s.lo, s.hi = s.c - m, s.c + m

    def dist(s, p):
        q = (p - s.c) @ s.M
        k0 = np.sqrt(((q / s.r) ** 2).sum(1))
        k1 = np.sqrt(((q / s.r ** 2) ** 2).sum(1))
        return np.where(k1 > 1e-6, k0 * (k0 - 1) / np.maximum(k1, 1e-6), -s.r.min())


class Group:
    """Shapes blended together, optionally trimmed by a plane, then blended into the whole."""

    def __init__(s, shapes, bone, k, plane=None, pk=0.03):
        s.shapes, s.bone, s.k, s.plane, s.pk, s.op = shapes, bone, k, plane, pk, "add"
        s.lo = np.min([a.lo for a in shapes], 0) - k
        s.hi = np.max([a.hi for a in shapes], 0) + k

    def dist(s, p):
        d = np.full(len(p), 9.0)
        for a in s.shapes:
            m = ((p > a.lo) & (p < a.hi)).all(1)
            if m.any():
                e = a.dist(p[m])
                d[m] = smin(d[m], e, a.k) if a.op == "add" else smax(d[m], -e, a.k)
        if s.plane is not None:
            c, n = s.plane
            d = smax(d, (p - c) @ n, s.pk)
        return d


class Sculpt:
    def __init__(s):
        s.shapes, s.bones, s.extra, s.meta = [], {}, [], {}
        s.order = []

    def bone(s, name, parent, pivot, **kw):
        s.bones[name] = dict(parent=parent, pivot=V(*pivot), **kw)
        s.order.append(name)

    def add(s, *shapes):
        s.shapes.extend(shapes)

    def field(s, p):
        d = np.full(len(p), 9.0)
        for a in s.shapes:
            m = ((p > a.lo) & (p < a.hi)).all(1)
            if m.any():
                e = a.dist(p[m])
                d[m] = smin(d[m], e, a.k) if a.op == "add" else smax(d[m], -e, a.k)
        return d

    def mesh(s, step, tris, focus, zoom):
        lo = np.min([a.lo for a in s.shapes if a.op == "add"], 0)
        hi = np.max([a.hi for a in s.shapes if a.op == "add"], 0)
        axes = [np.arange(0, hi[0] + step, step), np.arange(lo[1], hi[1], step), np.arange(lo[2], hi[2], step)]
        D = np.full([len(a) for a in axes], 9.0, np.float32)
        for a in s.shapes:
            ix = [slice(max(np.searchsorted(ax, l) - 1, 0), np.searchsorted(ax, h) + 1) for ax, l, h in zip(axes, a.lo, a.hi)]
            sub = D[tuple(ix)]
            if not sub.size:
                continue
            P = np.stack(np.meshgrid(*[ax[i] for ax, i in zip(axes, ix)], indexing="ij"), -1).reshape(-1, 3)
            e = a.dist(P).reshape(sub.shape).astype(np.float32)
            sub[...] = smin(sub, e, a.k) if a.op == "add" else smax(sub, -e, a.k)
        v, f, _, _ = marching_cubes(D, 0, spacing=(step,) * 3)
        v += V(0, axes[1][0], axes[2][0])
        # keep the biggest piece only
        import scipy.sparse as sp
        from scipy.sparse.csgraph import connected_components
        n = len(v)
        g = sp.coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (n, n))
        lab = connected_components(g, False)[1]
        big = np.bincount(lab).argmax()
        f = f[lab[f[:, 0]] == big]
        used, inv = np.unique(f, return_inverse=True)
        v, f = v[used], inv.reshape(-1, 3)
        # simplify in a space where the head is magnified, so it keeps more detail
        c, R = V(*focus[:3]), focus[3]
        rad = np.linalg.norm(v - c, axis=1)
        warp = lambda r: r * 1.0 + (zoom - 1) * R * (1 - np.exp(-r / R))
        w = c + (v - c) * (warp(rad) / np.maximum(rad, 1e-6))[:, None]
        w[:, 0] = np.where(v[:, 0] < 1e-6, 0, w[:, 0])
        w2, f2 = fast_simplification.simplify(w.astype(np.float32), f.astype(np.int32), 1 - tris / len(f), agg=3)
        rr = np.linalg.norm(w2 - c, axis=1)
        tab = np.linspace(0, 60, 60000)
        back = np.interp(rr, warp(tab), tab)
        v2 = c + (w2 - c) * (back / np.maximum(rr, 1e-6))[:, None]
        # close the middle seam exactly
        e = np.sort(np.vstack([f2[:, [0, 1]], f2[:, [1, 2]], f2[:, [2, 0]]]), 1)
        ue, cnt = np.unique(e, axis=0, return_counts=True)
        v2[np.unique(ue[cnt == 1]), 0] = 0
        v2[:, 0] = np.maximum(v2[:, 0], 0)
        # drop slivers and make faces point outwards
        a, b, d = v2[f2[:, 0]], v2[f2[:, 1]], v2[f2[:, 2]]
        nrm = np.cross(b - a, d - a)
        ok = np.linalg.norm(nrm, axis=1) > 1e-9
        f2, nrm, a, b, d = f2[ok], nrm[ok], a[ok], b[ok], d[ok]
        g = s.grad((a + b + d) / 3)
        if (np.einsum("ij,ij->i", g, nrm) > 0).mean() < 0.5:
            f2 = f2[:, ::-1]
        return v2, f2.astype(np.int64)

    def grad(s, p, e=0.012):
        g = np.stack([s.field(p + d) - s.field(p - d) for d in np.eye(3) * e], 1)
        return g / np.maximum(np.linalg.norm(g, axis=1), 1e-9)[:, None]

    def weights(s, v, faces):
        names = s.order
        D = np.full((len(v), len(names)), 1e3)

        def visit(a, bone):
            if isinstance(a, Group):
                for c in a.shapes:
                    if c.op == "add":
                        visit(c, c.bone or a.bone)
                return
            if a.op == "add":
                j = names.index(bone)
                D[:, j] = np.minimum(D[:, j], a.dist(v))
        for a in s.shapes:
            visit(a, a.bone)
        sig = np.array([s.bones[n].get("soft", 0.2) for n in names])
        near = D.min(1)[:, None]
        W = np.exp(-(np.maximum(D - near, 0) / sig) ** 1.5)
        side = np.array([bool(s.bones[n].get("side")) for n in names])
        W[:, side] *= smooth(0.0, s.meta.get("mid", 0.25), v[:, 0])[:, None]
        W[D > 100] = 0
        W /= np.maximum(W.sum(1), 1e-9)[:, None]
        # soften across the surface
        import scipy.sparse as sp
        n = len(v)
        i = np.r_[faces[:, 0], faces[:, 1], faces[:, 2]]
        j = np.r_[faces[:, 1], faces[:, 2], faces[:, 0]]
        A = sp.coo_matrix((np.ones(len(i)), (i, j)), (n, n)).tocsr()
        A = ((A + A.T) > 0).astype(float)
        A = sp.diags(1 / np.maximum(np.asarray(A.sum(1)).ravel(), 1)) @ A
        jaw = np.array([n in s.meta.get("crisp", ()) for n in names])
        for _ in range(3):
            W2 = 0.5 * W + 0.5 * (A @ W)
            keep = (W[:, jaw].sum(1) > 0.02)
            W = np.where(keep[:, None], 0.8 * W + 0.2 * W2, W2)
        W[np.ix_(v[:, 0] < 1e-6, side)] = 0
        return top4(W)


def top4(W):
    idx = np.argsort(-W, 1)[:, :4]
    w = np.take_along_axis(W, idx, 1)
    w[w < 0.02] = 0
    w /= np.maximum(w.sum(1), 1e-9)[:, None]
    q = np.round(w * 255).astype(int)
    q[:, 0] += 255 - q.sum(1)
    return idx, q


# ------------------------------------------------------------------ hard parts (teeth, claws, horns, plates, eyes)
def tube_mesh(pts, radii, sides=6, flat=1.0, flat_dir=(1, 0, 0)):
    """Curved cone. Returns verts, normals, uv (u along, v around), faces."""
    p = np.array(pts, float)
    r = np.array(radii, float)
    n = len(p)
    T = np.gradient(p, axis=0)
    T /= np.linalg.norm(T, axis=1)[:, None]
    ref = V(*flat_dir)
    vs, uvs, fs = [], [], []
    for i in range(n):
        a = ref - T[i] * ref.dot(T[i])
        if np.linalg.norm(a) < 1e-3:
            a = np.cross(T[i], V(0, 0, 1)) if abs(T[i][2]) < 0.9 else np.cross(T[i], V(0, 1, 0))
        a /= np.linalg.norm(a)
        b = np.cross(T[i], a)
        for k in range(sides + 1):
            t = 2 * np.pi * k / sides
            vs.append(p[i] + r[i] * (a * np.cos(t) * flat + b * np.sin(t)))
            uvs.append((i / (n - 1), k / sides))
    m = sides + 1
    for i in range(n - 1):
        for k in range(sides):
            a, b, c, d = i * m + k, i * m + k + 1, (i + 1) * m + k, (i + 1) * m + k + 1
            fs.append((a, b, c))
            if r[i + 1] > 1e-6 or True:
                fs.append((b, d, c))
    vs, fs = np.array(vs), np.array(fs)
    area = np.linalg.norm(np.cross(vs[fs[:, 1]] - vs[fs[:, 0]], vs[fs[:, 2]] - vs[fs[:, 0]]), axis=1)
    fs = fs[area > 1e-10]
    return vs, vnormals(vs, fs, m), np.array(uvs), fs


def vnormals(v, f, ring=None):
    n = np.zeros_like(v)
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for i in range(3):
        np.add.at(n, f[:, i], fn)
    if ring:  # weld the wrap-around seam
        for s in range(0, len(v), ring):
            t = n[s] + n[s + ring - 1]
            n[s] = n[s + ring - 1] = t
    l = np.linalg.norm(n, axis=1)[:, None]
    return np.where(l > 1e-12, n / np.maximum(l, 1e-12), V(0, 1, 0))


def ball_mesh(c, r, axis, rings=7, sides=14, cap=np.pi * 0.62):
    """Part of a sphere around `axis`; uv is a polar map so an iris can be painted in the middle."""
    ax = V(*axis) / np.linalg.norm(axis)
    a = np.cross(V(0, 1, 0), ax)
    a /= np.linalg.norm(a)
    b = np.cross(ax, a)
    vs, uv, fs = [c + ax * r], [(0.5, 0.5)], []
    for i in range(1, rings + 1):
        t = cap * i / rings
        for k in range(sides):
            q = 2 * np.pi * k / sides
            d = a * np.cos(q) + b * np.sin(q)
            vs.append(c + r * (ax * np.cos(t) + d * np.sin(t)))
            e = 0.5 * i / rings
            uv.append((0.5 + e * np.cos(q), 0.5 - e * np.sin(q)))
    for k in range(sides):
        fs.append((0, 1 + k, 1 + (k + 1) % sides))
    for i in range(rings - 1):
        for k in range(sides):
            p, q = 1 + i * sides + k, 1 + i * sides + (k + 1) % sides
            fs += [(p, p + sides, q), (q, p + sides, q + sides)]
    vs = np.array(vs)
    return vs, (vs - c) / r, np.array(uv), np.array(fs)


def orient(v, n, f):
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    flip = (fn * (n[f].sum(1))).sum(1) < 0
    f = f.copy()
    f[flip] = f[flip][:, ::-1]
    return f


# ------------------------------------------------------------------ texture block compression
def bc1(img):
    """RGB uint8 image -> BC1-style blocks (2 x RGB565 + 32 bits of indices)."""
    h, w, _ = img.shape
    b = img.reshape(h // 4, 4, w // 4, 4, 3).transpose(0, 2, 1, 3, 4).reshape(-1, 16, 3).astype(float)
    mean = b.mean(1, keepdims=True)
    c = b - mean
    cov = np.einsum("nij,nik->njk", c, c)
    ax = np.ones((len(b), 3)) / 3 ** 0.5
    for _ in range(8):
        ax = np.einsum("nij,nj->ni", cov, ax) + 1e-6
        ax /= np.linalg.norm(ax, axis=1)[:, None]
    t = np.einsum("nij,nj->ni", c, ax)
    inset = (t.max(1) - t.min(1)) / 24
    hi = mean[:, 0] + ax * (t.max(1) - inset)[:, None]
    lo = mean[:, 0] + ax * (t.min(1) + inset)[:, None]

    def q(x):
        x = np.clip(x, 0, 255)
        r, g, bl = np.round(x[:, 0] / 255 * 31).astype(int), np.round(x[:, 1] / 255 * 63).astype(int), np.round(x[:, 2] / 255 * 31).astype(int)
        return r << 11 | g << 5 | bl, np.stack([r / 31, g / 63, bl / 31], 1) * 255
    c0, e0 = q(hi)
    c1, e1 = q(lo)
    pal = np.stack([e0, e1, (2 * e0 + e1) / 3, (e0 + 2 * e1) / 3], 1)
    d = ((b[:, :, None] - pal[:, None]) ** 2).sum(-1).argmin(-1)
    bits = (d.astype(np.uint64) << (np.arange(16, dtype=np.uint64) * np.uint64(2))).sum(1).astype(np.uint32)
    out = np.zeros(len(b), dtype=[("a", "<u2"), ("b", "<u2"), ("c", "<u4")])
    out["a"], out["b"], out["c"] = c0, c1, bits
    return out.tobytes()


def bump4(img):
    """Height 0..1 -> blocks of min, max and 16 x 3-bit steps (8 bytes per 4x4 block)."""
    h, w = img.shape
    b = (np.clip(img, 0, 1) * 255).reshape(h // 4, 4, w // 4, 4).transpose(0, 2, 1, 3).reshape(-1, 16)
    lo, hi = np.floor(b.min(1)), np.ceil(b.max(1))
    s = np.round((b - lo[:, None]) / np.maximum(hi - lo, 1)[:, None] * 7).astype(np.uint64)
    bits = (s << (np.arange(16, dtype=np.uint64) * np.uint64(3))).sum(1)
    out = np.zeros((len(b), 8), np.uint8)
    out[:, 0], out[:, 1] = lo, hi
    for i in range(6):
        out[:, 2 + i] = (bits >> np.uint64(8 * i)) & np.uint64(255)
    return out.tobytes()
