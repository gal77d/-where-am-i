"""python build.py [Name ...]   ->  src/shared/Sculpts/<Name>/*.luau"""
import sys, os, time, base64, json
from multiprocessing import Pool
from core import *
import paint, species

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../src/shared/Sculpts")
PREVIEW = os.environ.get("SCULPT_PREVIEW")
SLOTS = dict(eye=0, lid=1, tooth=2, claw=3, horn=4)
TRIS = dict(Compy=2300, Ptero=2300, Quetzal=2400, HydraRex=3300, Ankylo=2600, Brachio=3000)


def raster(uv, tri, size):
    """For each texel inside the charts: which triangle and barycentrics."""
    own = np.full((size, size), -1, int)
    bar = np.zeros((size, size, 3))
    P = uv * size - 0.5
    for t, (a, b, c) in enumerate(tri):
        A, B, C = P[a], P[b], P[c]
        lo = np.maximum(np.floor(np.minimum(np.minimum(A, B), C)).astype(int), 0)
        hi = np.minimum(np.ceil(np.maximum(np.maximum(A, B), C)).astype(int), size - 1)
        det = (B[0] - A[0]) * (C[1] - A[1]) - (C[0] - A[0]) * (B[1] - A[1])
        if abs(det) < 1e-9 or (hi < lo).any():
            continue
        X, Y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        u = ((X - A[0]) * (C[1] - A[1]) - (C[0] - A[0]) * (Y - A[1])) / det
        v = ((B[0] - A[0]) * (Y - A[1]) - (X - A[0]) * (B[1] - A[1])) / det
        m = (u > -0.02) & (v > -0.02) & (u + v < 1.02)
        own[Y[m], X[m]] = t
        bar[Y[m], X[m]] = np.stack([1 - u - v, u, v], -1)[m]
    return own, bar


def unwrap(v, n, f, focus, zoom, square):
    at = xatlas.Atlas()
    cen = v[f].mean(1)
    near = np.linalg.norm(cen - focus[:3], axis=1) < focus[3] * 1.05
    maps = []
    for mask, z in ((~near, 1.0), (near, zoom)):
        used, inv = np.unique(f[mask], return_inverse=True)
        if not len(used):
            continue
        maps.append((used, inv.reshape(-1, 3)))
        at.add_mesh((v[used] * z).astype(np.float32), inv.reshape(-1, 3).astype(np.uint32), n[used].astype(np.float32))
    co = xatlas.ChartOptions()
    co.max_cost, co.normal_deviation_weight, co.roundness_weight, co.straightness_weight, co.normal_seam_weight, co.max_iterations = 9.0, 1.0, 0.01, 3.0, 1.0, 3
    area = sum((np.linalg.norm(np.cross(v[f[m, 1]] - v[f[m, 0]], v[f[m, 2]] - v[f[m, 0]]), axis=1) / 2).sum() * z * z for m, z in ((~near, 1.0), (near, zoom)))
    tpu = (square ** 2 * 0.86 / area) ** 0.5
    while True:
        po = xatlas.PackOptions()
        po.resolution, po.texels_per_unit, po.padding, po.bruteForce, po.bilinear = square, tpu, 2, True, True
        at.generate(co, po)
        if at.atlas_count == 1 and at.width <= square and at.height <= square:
            break
        tpu *= 0.965
    V_, N_, F_, U_, I_, base = [], [], [], [], [], 0
    for i, (used, inv) in enumerate(maps):
        vm, idx, uv = at[i]
        I_.append(used[vm])
        U_.append(uv * V(at.width, at.height) / TEX)
        F_.append(idx.astype(int) + base)
        base += len(vm)
    return np.concatenate(I_), np.vstack(F_), np.vstack(U_), at.chart_count, tpu


def build(name):
    t0 = time.time()
    fn, studs = species.ALL[name]
    s = fn()
    s.meta["crisp"] = [b for b in s.order if "Jaw" in b or b == "Head" or "SideHead" in b]
    h = s.meta["heads"][0]["fr"]
    focus = [*h.at(0.42, 0.05), h.L * 0.8]
    fly = s.meta.get("fly")
    f0, f1 = s.curve[0, 0], max(h.at(1, 0)[2], s.curve[:, 0].max())
    scale = studs / (f1 - f0)
    step = 0.0125 if not fly else 0.0075
    v, f = s.mesh(step, TRIS.get(name, 3000), focus, 2.0 if name != "HydraRex" else 1.6)
    n = s.grad(v)
    n[v[:, 0] < 1e-6, 0] = 0
    n /= np.linalg.norm(n, axis=1)[:, None]
    idx, wt = s.weights(v, f)
    square = 352 if fly else 400 if name == "Spino" else 448
    I, F, U, charts, tpu = unwrap(v, n, f, focus, 1.7, square)
    P, N, B, W = v[I], n[I], idx[I], wt[I]
    # bake
    own, bar = raster(U, F, TEX)
    yy, xx = np.nonzero(own >= 0)
    tri = F[own[yy, xx]]
    b = bar[yy, xx][:, :, None]
    pos, nor = (P[tri] * b).sum(1), (N[tri] * b).sum(1)
    nor /= np.linalg.norm(nor, axis=1)[:, None]
    col, hei = paint.skin(s, name, pos, nor, v, f)
    img, bump = np.zeros((TEX, TEX, 3)), np.full((TEX, TEX), 0.5)
    img[yy, xx], bump[yy, xx] = col, hei
    done = own >= 0
    # shared charts
    cell = TEX - square if not fly else 64
    rect = {k: (i * 64, square, 64, min(cell, 64)) for k, i in SLOTS.items()}
    rect["wide"] = (square, 0, TEX - square, square)
    for k in {e["chart"] for e in s.extra}:
        x, y, w, hh = rect[k]
        Y, X = np.mgrid[y:y + hh, x:x + w]
        a, c = ((X - x + 0.5) / w - 0.06) / 0.88, ((Y - y + 0.5) / hh - 0.06) / 0.88
        if k == "wide":
            a, c = c, a
        q, z = paint.chart(name, k, np.clip(a, 0, 1).ravel(), np.clip(c, 0, 1).ravel())
        img[Y, X], bump[Y, X] = q.reshape(hh, w, 3), z.reshape(hh, w)
        done[Y, X] = True
    from scipy.ndimage import distance_transform_edt
    near = distance_transform_edt(~done, return_distances=False, return_indices=True)
    img, bump = img[near[0], near[1]], bump[near[0], near[1]]
    # add teeth, claws, horns...
    names = s.order
    vs, ns, us, fs, bs, ws, base = [P], [N], [U], [F], [B], [W], len(P)
    for e in s.extra:
        m = len(e["v"])
        x, y, w, hh = rect[e["chart"]]
        q = e["uv"] * 0.88 + 0.06
        if e["chart"] == "wide":
            q = q[:, ::-1]
        us.append((q * V(w, hh) + V(x, y)) / TEX)
        vs.append(e["v"]), ns.append(e["n"]), fs.append(e["f"] + base)
        full = np.zeros((m, len(names)))
        if isinstance(e["bone"], str):
            full[:, names.index(e["bone"])] = 1
        elif isinstance(e["bone"], tuple):
            for i, nm in enumerate(e["bone"][0]):
                full[:, names.index(nm)] = e["bone"][1][:, i]
        else:
            for i, nm in enumerate(e["bone"]):
                full[i, names.index(nm)] = 1
        bi, bw = top4(full)
        bs.append(bi), ws.append(bw)
        base += m
    P, N, U, F, B, W = np.vstack(vs), np.vstack(ns), np.vstack(us), np.vstack(fs), np.vstack(bs), np.vstack(ws)
    # hard parts that sit on the centre line are drawn twice by the mirror; harmless, they overlap exactly
    ground = 0 if fly else P[:, 1].min()
    P = (P - V(0, ground, 0)) * scale * V(1, 1, -1)
    N = N * V(1, 1, -1)
    F = F[:, ::-1]  # flipping one axis flips the winding
    lo, hi = P.min(0), P.max(0)
    assert len(P) < 32000 and len(F) * 2 < 20000, (name, len(P), len(F))
    # ---- mesh blob
    ext = np.maximum(hi - lo, 1e-6)
    q = np.round((P - lo) / ext * 65535).astype("<u2")
    nn = np.round(N * 127).astype(np.int8)
    uv = np.round(U * 65535).astype("<u2")
    seam = (P[:, 0] < 1e-4)
    blob = b"".join([np.array([len(P), len(F)], "<u2").tobytes(), np.r_[lo, hi].astype("<f4").tobytes(), q.tobytes(), nn.tobytes(), uv.tobytes(), B.astype(np.uint8).tobytes(), W.astype(np.uint8).tobytes(), F.astype("<u2").tobytes()])
    # ---- rig
    piv = {k: (b_["pivot"] - V(0, ground, 0)) * scale * V(1, 1, -1) for k, b_ in s.bones.items()}
    hits = {}
    main = B[:, 0]
    for i, nm in enumerate(names):
        pts = P[main == i]
        if len(pts) < 8 or "Lid" in nm:
            continue
        a, c = np.percentile(pts, 4, 0), np.percentile(pts, 96, 0)
        if not s.bones[nm].get("side"):
            c[0] = max(c[0], np.abs(pts[:, 0]).max() * 0.85)
            a[0] = -c[0]
        hits[nm] = (a, c)
    out = os.path.join(OUT, name)
    os.makedirs(out, exist_ok=True)
    fmt = lambda x: ("%.3f" % x).rstrip("0").rstrip(".") if abs(x) > 5e-4 else "0"
    vec = lambda x: "v(%s)" % ", ".join(fmt(t) for t in x)
    L = ["-- Generated by tools/sculpt/build.py. Bones, hit boxes and measurements.", "local v = Vector3.new", "return {", "\tbones = {"]
    for nm in names:
        b_ = s.bones[nm]
        L.append("\t\t{ name = %r, %spivot = %s%s%s%s%s%s },".replace("%r", '"%s"') % (
            nm, 'parent = "%s", ' % b_["parent"] if b_["parent"] else "", vec(piv[nm]), ", side = true" if b_.get("side") else "",
            ', copy = "%s"' % b_["copy"] if b_.get("copy") else "", ", share = %s" % fmt(b_["share"]) if "share" in b_ else "",
            ", still = true" if "copy" in b_ and not b_.get("move") and not nm.startswith("Tail") else "", ", rest = %s" % fmt(b_["rest"]) if "rest" in b_ else ""))
    L.append("\t},\n\thits = {")
    for nm, (a, c) in hits.items():
        L.append('\t\t{ "%s", %s, %s%s },' % (nm, vec((a + c) / 2), vec(np.maximum(c - a, 0.15)), ", true" if s.bones[nm].get("side") else ""))
    L.append("\t},\n\tlegs = {")
    for g in s.meta.get("legs", []):
        L.append('\t\t{ "%s", %s },' % (g["name"], ", ".join(vec((q_ - V(0, ground, 0)) * scale * V(1, 1, -1)) for q_ in g["joints"])))
    hd = s.meta["heads"][0]
    T = lambda q_: (q_ - V(0, ground, 0)) * scale * V(1, 1, -1)
    hand = T(s.meta["hand"]) if "hand" in s.meta else None
    L.append("\t},\n\tlow = %s, high = %s," % (vec(lo), vec(hi)))
    L.append("\theight = %s, headPos = %s, headRadius = %s, snout = %s, size = %s," % (fmt(P[:, 1].max() if name not in ("Spino", "Stego") else P[:, 1].max()), vec(T(hd["fr"].at(0.4, 0.05))), fmt(hd["fr"].L * 0.34 * scale), vec(T(hd["fr"].at(0.82, 0.2))), fmt(scale)))
    if hand is not None:
        L.append("\thand = %s," % vec(hand))
    c0 = [tuple(int(x_) for x_ in paint.SKINS[name][z]) for z in ("side", "back")]
    L.append("\ttint = Color3.fromRGB(%d, %d, %d), dark = Color3.fromRGB(%d, %d, %d)," % (*c0[0], *c0[1]))
    L.append("}")
    open(os.path.join(out, "init.luau"), "w").write("\n".join(L) + "\n")
    rgb8 = np.round(np.clip(img, 0, 1) * 255).astype(np.uint8)
    for part, data in (("Mesh", blob), ("Color", bc1(rgb8)), ("Bump", bump4(bump))):
        enc = base64.b64encode(data).decode()
        assert len(enc) < 199000, (name, part, len(enc))
        open(os.path.join(out, part + ".luau"), "w").write('return "%s"\n' % enc)
    return "%s: %d verts %d tris x2, %d charts, %.0f texels/hip, height %.1f, %.0fs" % (name, len(P), len(F), charts, tpu, P[:, 1].max(), time.time() - t0)


if __name__ == "__main__":
    todo = sys.argv[1:] or list(species.ALL)
    with Pool(4) as pool:
        for r in pool.imap_unordered(build, todo):
            print(r, flush=True)
