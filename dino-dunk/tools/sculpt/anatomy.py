"""Body plans. Everything is measured in hip heights (hip = 1), then scaled to studs."""
from core import *

# neutral pose helpers -------------------------------------------------------


def spine(s, rows, bones, k=0.05, n=7):
    """rows: (f, y, half width, half height); bones: list of (from f, name), ascending f."""
    c = catmull(rows, n)
    c[:, 2:] = np.maximum(c[:, 2:], 0.006)
    for a, b in zip(c[:-1], c[1:]):
        f = (a[0] + b[0]) / 2
        name = [nm for f0, nm in bones if f >= f0][-1]
        s.add(Shape((0, a[1], a[0]), (0, b[1], b[0]), a[2:], b[2:], name, k * min(1, a[3] * 5 + 0.1)))
    return c


def seg(s, pts, radii, bone, k=0.03, up=None):
    """Limb segment through points with (side, depth) radii."""
    c = catmull([list(p) + list(np.broadcast_to(r, 2)) for p, r in zip(pts, radii)], 4)
    for a, b in zip(c[:-1], c[1:]):
        s.add(Shape(a[:3], b[:3], a[3:], b[3:], bone, k, up))


def hard(s, chart, bone, v, n, uv, f):
    s.extra.append(dict(v=v, n=n, uv=uv, f=orient(v, n, f), bone=bone, chart=chart))


def cone(s, chart, bone, base, tip, r, bend=(0, 0, 0), sides=6, n=4, flat=1.0, flat_dir=(1, 0, 0)):
    base, tip, bend = V(*base), V(*tip), V(*bend)
    t = np.linspace(0, 1, n)
    pts = [lerp(base, tip, x) + bend * (4 * x * (1 - x)) for x in t]
    hard(s, chart, bone, *tube_mesh(pts, [r * (1 - x) ** 0.75 + 1e-4 for x in t], sides, flat, flat_dir))


# feet -----------------------------------------------------------------------


def toes(s, bone, T, length, r, claw, spread=0.42, count=3, y=None, k=0.02, chart="claw"):
    """T = ball of the foot. Toes fan out forwards, ending in claws."""
    T = V(*T)
    y = r * 0.8 if y is None else y
    for i in range(count):
        a = (i - (count - 1) / 2) * spread * 2 / max(count - 1, 1) + 0.06
        d = V(np.sin(a), 0, np.cos(a))
        L = length * (1 if i == (count - 1) / 2 else 0.8)
        p0, p1, p2 = T + V(0, 0, 0), T * V(1, 0, 1) + d * L * 0.55 + V(0, y * 1.25, 0), T * V(1, 0, 1) + d * L + V(0, y * 0.95, 0)
        s.add(Shape(p0, p1, r * 1.05, r * 0.95, bone, k), Shape(p1, p2, r * 0.9, r * 0.72, bone, k))
        for q, w in ((0.55, 0.95), (0.95, 0.75)):  # toe pads
            s.add(Blob(T * V(1, 0, 1) + d * L * q + V(0, y * 0.75, 0), (r * 1.1, r * 0.7, r * w), bone, k, d))
        cone(s, chart, bone, p2 - d * r * 0.2, p2 + d * claw - V(0, y * 0.7, 0), r * 0.55, V(0, claw * 0.13, 0), 5, 4, 0.7)
    s.add(Blob(T * V(1, 0, 1) + V(0, y * 0.9, -r * 0.3), (r * 1.7, r * 0.95, r * 1.5), bone, k * 1.5))


def bird_leg(s, p):
    """Theropod leg: big thigh, drumstick, long ankle, three toes."""
    w, x = p.get("legw", 1), p.get("stance", 0.17)
    H, K, A, T = V(x * 0.8, 0.97, 0.02), V(x * 1.25, 0.6, 0.26), V(x * 1.1, 0.27, -0.1), V(x * 1.12, 0.055 * w ** 0.5, 0.06)
    s.meta["legs"] = [dict(name="LegFR", joints=[H, K, A, T])]
    s.bone("LegFR", "Body", H, side=True, soft=0.11)
    s.bone("LegFR2", "LegFR", K, side=True, soft=0.06)
    s.bone("LegFR3", "LegFR2", A, side=True, soft=0.04)
    s.bone("LegFR4", "LegFR3", T, side=True, soft=0.025)
    seg(s, [H + V(-0.02, 0.03, -0.02), lerp(H, K, 0.45) + V(0.015, 0, 0.0), lerp(H, K, 0.8), K], [(0.105 * w, 0.2 * w), (0.105 * w, 0.17 * w), (0.078 * w, 0.115 * w), (0.06 * w, 0.075 * w)], "LegFR", 0.07)
    s.add(Blob(lerp(H, K, 0.35) + V(0.035 * w, 0.02, 0.07), (0.17 * w, 0.075 * w, 0.06 * w), "LegFR", 0.05, K - H))  # front of thigh
    s.add(Blob(lerp(H, K, 0.4) + V(0.02 * w, -0.04, -0.1), (0.18 * w, 0.07 * w, 0.055 * w), "LegFR", 0.05, K - H + V(0, -0.1, -0.25)))  # hamstring
    s.add(Blob(K + V(0.004, 0.0, 0.03 * w), (0.045 * w, 0.05 * w, 0.045 * w), "LegFR2", 0.04))  # knee cap
    t0, w = w, w * p.get("shin", 1)
    seg(s, [K, lerp(K, A, 0.3), lerp(K, A, 0.7), A], [(0.058 * w, 0.075 * w), (0.06 * w, 0.088 * w), (0.036 * w, 0.048 * w), (0.036 * w, 0.042 * w)], "LegFR2", 0.035)
    s.add(Blob(lerp(K, A, 0.28) + V(0.012 * w, 0.0, -0.05 * w), (0.12 * w, 0.045 * w, 0.045 * w), "LegFR2", 0.035, A - K))  # calf
    seg(s, [A, lerp(A, T, 0.5), T], [(0.037 * w, 0.044 * w), (0.034 * w, 0.032 * w), (0.045 * w, 0.034 * w)], "LegFR3", 0.02)
    s.add(Shape(lerp(K, A, 0.72) + V(0, 0, -0.028 * w), A + V(0, 0.01, -0.035 * w), 0.012 * w, 0.02 * w, "LegFR2", 0.02))  # tendon
    toes(s, "LegFR4", T, p.get("toe", 0.2), 0.034 * w, p.get("claw", 0.075))
    if p.get("sickle"):
        q = T + V(-0.035, 0.03, 0.03)
        s.add(Shape(q, q + V(-0.005, 0.045, 0.045), 0.02, 0.017, "LegFR4", 0.015))
        cone(s, "claw", "LegFR4", q + V(-0.005, 0.05, 0.045), q + V(-0.005, 0.0, 0.15), 0.02, (0, 0.055, 0.02), 6, 6, 0.6)


def arm(s, p):
    a, w = p["arm"], p.get("armw", 1)
    S = V(*p.get("shoulder", (0.17, 0.95, 0.82)))
    E = S + V(0.05, -0.75, -0.42) * a * 0.55
    W = E + V(-0.02, -0.2, 0.85) * a * 0.5
    s.bone("WingR", "Body", S, side=True, soft=0.07)
    s.bone("WingR2", "WingR", E, side=True, soft=0.03)
    r = 0.055 * w
    s.add(Blob(S + V(-0.02, 0.0, 0), (0.08 * w, 0.12 * w, 0.055 * w), "WingR", 0.06, E - S))
    seg(s, [S, lerp(S, E, 0.5), E], [r * 1.25, r * 1.05, r * 0.72], "WingR", 0.04)
    seg(s, [E, lerp(E, W, 0.35), W], [r * 0.78, r * 0.82, r * 0.5], "WingR2", 0.02)
    s.add(Blob(W + V(0, -0.005, r * 0.4), (r * 0.8, r * 0.5, r * 0.6), "WingR2", 0.015))
    n = p.get("fingers", 3)
    fl, cl = p.get("finger", 0.3) * a, p.get("handclaw", 0.2) * a
    for i in range(n):
        q = (i - (n - 1) / 2) * 0.35
        d = V(np.sin(q) * 0.9, -0.45, 0.8)
        d /= np.linalg.norm(d)
        b = W + V((i - (n - 1) / 2) * r * 0.55, 0, r * 0.6)
        m = b + d * fl * (0.75 if i == 0 else 1)
        s.add(Shape(b, m, r * 0.33, r * 0.27, "WingR2", 0.01))
        cone(s, "claw", "WingR2", m - d * r * 0.1, m + d * cl * 0.6 + V(0, -cl * 0.7, 0), r * 0.27, V(0, cl * 0.22, cl * 0.18), 5, 5, 0.65)
    s.meta["hand"] = W + V(0, -0.02, fl * 0.6)


# heads ----------------------------------------------------------------------


class Frame:
    def __init__(s, J, pitch, L, yaw=0):
        s.J, s.L = V(*J), L
        s.F = V(np.sin(yaw) * np.cos(pitch), np.sin(pitch), np.cos(yaw) * np.cos(pitch))
        s.X = V(np.cos(yaw), 0, -np.sin(yaw))
        s.U = np.cross(s.F, s.X)

    def at(s, a, b, x=0):
        return s.J + (s.F * a + s.U * b + s.X * x) * s.L

    def turned(s, hinge, angle):
        """Same frame rotated about a hinge (a, b), angle > 0 = nose down."""
        g = Frame.__new__(Frame)
        c, n = np.cos(angle), np.sin(angle)
        g.L, g.X = s.L, s.X
        g.F, g.U = s.F * c - s.U * n, s.U * c + s.F * n
        h = s.at(*hinge)
        g.J = h - (g.F * hinge[0] + g.U * hinge[1]) * s.L
        return g


def head_tube(fr, rows, bone, k, n=5):
    c = catmull(rows, n)
    return [Shape(fr.at(a[0], a[1]), fr.at(b[0], b[1]), a[2:] * fr.L, b[2:] * fr.L, bone, k * fr.L, fr.U) for a, b in zip(c[:-1], c[1:])]


def width_at(rows, a, b=0.0):
    r = np.array(rows, float)
    f = lambda j: np.interp(a, r[:, 0], r[:, j])
    q = np.clip(1 - ((b - f(1)) / f(3)) ** 2, 0.05, 1)
    return f(2) * q ** 0.5


def eye(s, fr, bone, group, a, b, r, slit=True, out=0.35, lidname="LidR", side=1):
    """Finds the skin at (a, b), sinks an eyeball in it and adds a moving eyelid."""
    L = fr.L
    xs = np.linspace(0, 0.6, 400)
    d = group.dist(np.array([fr.at(a, b, x * side) for x in xs]))
    x = xs[np.argmax(d > 0)]
    R = r * L
    axis = fr.X * side * 0.92 + fr.F * 0.3 + fr.U * 0.16
    axis /= np.linalg.norm(axis)
    c = fr.at(a, b, x * side) - axis * R * (1 - out)
    s.add(Blob(c + axis * R * 0.95, (R * 1.12, R * 1.0, R * 0.9), bone, R * 0.35, fr.F, fr.U, op="cut"))
    # lids: soft rolls of skin around the eye
    s.add(Shape(c + fr.F * R * 1.05 + fr.U * R * 0.75 + axis * R * 0.2, c - fr.F * R * 1.15 + fr.U * R * 0.8 + axis * R * 0.2, R * 0.42, R * 0.36, bone, R * 0.5, fr.U))
    s.add(Shape(c + fr.F * R * 0.95 - fr.U * R * 0.9 + axis * R * 0.1, c - fr.F * R * 1.05 - fr.U * R * 0.8 + axis * R * 0.1, R * 0.32, R * 0.26, bone, R * 0.5, fr.U))
    hard(s, "eye", bone, *ball_mesh(c, R, axis))
    if lidname:
        s.bone(lidname, bone, c, side=True, soft=0.01, lid=True)
        hard(s, "lid", lidname, *ball_mesh(c, R * 1.07, fr.U * 0.98 - axis * 0.2, 4, 12, np.pi * 0.42))
    s.meta.setdefault("eyes", []).append(c)
    return c


def meat_head(s, p, J=None, bone="Head", jaw="Jaw", parent=None, side=False, lid="LidR", yaw=0.0):
    """Predator skull with separate jaw, gums, teeth, nostrils and brow."""
    h = p["head"]
    L, op = h["L"], h.get("open", 0.3)
    fr = Frame(J if J is not None else p["J"], h.get("pitch", -0.1), L, yaw)
    up, lo = h["upper"], h["lower"]
    kw = dict(side=True) if side else {}
    s.bone(bone, parent, fr.at(0.0, 0.05), soft=0.09 * L + 0.02, **kw)
    s.bone(jaw, bone, fr.at(0.1, -0.01), soft=0.035 * L, rest=op + h.get("shut", 0.03), **kw)
    g = head_tube(fr, up, bone, 0.06)
    bw = h.get("brow", 1)
    ea, eb = h.get("eye", (0.36, 0.2))
    ew = width_at(up, ea, eb)
    for sd in ((1, -1) if side else (1,)):
        g += [
            Shape(fr.at(ea - 0.1, eb + 0.07, sd * ew * 0.85), fr.at(ea + 0.13, eb + 0.055, sd * ew * 0.78), 0.035 * bw * L, 0.03 * bw * L, bone, 0.05 * L, fr.U),  # brow
            Blob(fr.at(ea - 0.18, 0.06, sd * ew * 0.92), (0.13 * L, 0.1 * L, 0.05 * L), bone, 0.08 * L, fr.F, fr.U),  # jaw muscle
            Shape(fr.at(ea + 0.05, 0.05, sd * width_at(up, ea + 0.05, 0.05) * 0.94), fr.at(0.9, 0.035, sd * width_at(up, 0.9, 0.035) * 0.92), 0.03 * L, 0.028 * L, bone, 0.04 * L, fr.U),  # lip
        ]
        xa = ea + (0.95 - ea) * 0.38
        g.append(Blob(fr.at(xa, eb * 0.62, sd * (width_at(up, xa, eb * 0.62) + 0.035)), (0.09 * L, 0.04 * L, 0.045 * L), bone, 0.05 * L, fr.F, fr.U, op="cut"))  # hollow in front of eye
        g.append(Blob(fr.at(0.9, h.get("nose", 0.13), sd * (width_at(up, 0.9, h.get("nose", 0.13)) + 0.0)), (0.03 * L, 0.016 * L, 0.02 * L), bone, 0.012 * L, fr.F + fr.U * 0.5, fr.U, op="cut"))  # nostril
    if h.get("ridge", 1):
        for i in range(5):
            a = ea + 0.12 + i * 0.09
            top = np.interp(a, np.array(up)[:, 0], np.array(up)[:, 1] + np.array(up)[:, 3])
            g.append(Blob(fr.at(a, top - 0.012, 0), (0.05 * L, 0.03 * L, 0.035 * L), bone, 0.03 * L, fr.F, fr.U))
    upper = Group(g, bone, 0.05 * L, (fr.at(0, 0), -fr.U), 0.012 * L)
    s.add(upper)
    jf = fr.turned((0.1, -0.01), op)
    low = Group(head_tube(jf, lo, jaw, 0.05), jaw, 0.035 * L, (jf.at(0, -0.004), jf.U), 0.012 * L)
    s.add(low)
    mid = lerp(fr.at(0.16, 0.03), jf.at(0.14, -0.05), 0.5)
    for sd in ((1, -1) if side else (1,)):
        cw = width_at(up, 0.16, 0.02) * 0.86
        s.add(Shape(fr.at(0.16, 0.06, sd * cw), jf.at(0.15, -0.07, sd * cw * 0.95), (0.05 * L, 0.09 * L), (0.045 * L, 0.08 * L), None or bone, 0.05 * L, fr.X))  # cheek
    s.add(Blob(fr.at(0.02, -0.02), (0.14 * L, 0.17 * L, 0.15 * L), bone, 0.08 * L, fr.F, fr.U))  # back of mouth
    s.add(Shape(jf.at(0.24, -0.02), jf.at(0.72, -0.018), (0.085 * L, 0.03 * L), (0.05 * L, 0.018 * L), jaw, 0.012 * L, jf.U))  # tongue
    # teeth
    n, tl = h.get("teeth", 13), h.get("tooth", 0.075)
    for sd in ((1, -1) if side else (1,)):
        for i in range(n):
            t = i / max(n - 1, 1)
            a = lerp(0.3, 0.955, t)
            size = tl * (0.55 + 0.6 * np.sin(np.pi * min(t * 1.25, 1)) + 0.18 * ((i * 7) % 3 - 1) * 0.6)
            x = width_at(up, a, 0.03) * 0.86 * (1 if a < 0.9 else 0.72)
            b0 = fr.at(a, 0.03, sd * x)
            cone(s, "tooth", bone, b0, fr.at(a - 0.012, -size, sd * x * 0.97), size * 0.27 * L, fr.F * 0.012 * L, 5, 4, 0.75, fr.X)
        for i in range(max(n - 2, 0)):
            t = i / max(n - 3, 1)
            a = lerp(0.32, 0.86, t)
            size = tl * 0.72 * (0.6 + 0.5 * np.sin(np.pi * min(t * 1.2, 1)))
            x = width_at(lo, a, -0.03) * 0.8 * (1 if a < 0.8 else 0.75)
            cone(s, "tooth", jaw, jf.at(a, -0.01, sd * x), jf.at(a - 0.01, size * 1.45 + 0.01, sd * x * 1.02), size * 0.28 * L, jf.F * 0.01 * L, 5, 4, 0.75, fr.X)
        eye(s, fr, bone, upper, ea, eb, h.get("eyer", 0.045), lidname=lid, side=sd, out=h.get("bulge", 0.35))
    s.meta.setdefault("heads", []).append(dict(fr=fr, jf=jf, bone=bone, jaw=jaw))
    return fr, jf


def beak_head(s, p, bone="Head", jaw="Jaw", parent=None):
    """Plant eater skull: beak, cheeks, small eyes."""
    h = p["head"]
    L, op = h["L"], h.get("open", 0.16)
    fr = Frame(p["J"], h.get("pitch", -0.35), L)
    up, lo = h["upper"], h["lower"]
    s.bone(bone, parent, fr.at(0.0, 0.05), soft=0.1 * L + 0.02)
    s.bone(jaw, bone, fr.at(0.12, -0.02), soft=0.035 * L, rest=op + h.get("shut", 0.19))
    ea, eb = h.get("eye", (0.38, 0.2))
    ew = width_at(up, ea, eb)
    na, nb = h.get("nostril", (0.8, 0.12))
    g = head_tube(fr, up, bone, 0.06)
    g += [
        Shape(fr.at(ea - 0.1, eb + 0.075, ew * 0.85), fr.at(ea + 0.12, eb + 0.06, ew * 0.8), 0.035 * L * h.get("brow", 1), 0.03 * L, bone, 0.05 * L, fr.U),
        Blob(fr.at(ea - 0.12, 0.05, ew * 0.95), (0.16 * L, 0.08 * L, 0.05 * L), bone, 0.07 * L, fr.F - fr.U * 0.2, fr.U),
        Blob(fr.at(na, nb, width_at(up, na, nb)), (0.035 * L, 0.02 * L, 0.02 * L), bone, 0.015 * L, fr.F, fr.U, op="cut"),
    ]
    upper = Group(g, bone, 0.05 * L, (fr.at(0, 0), -fr.U), 0.014 * L)
    s.add(upper)
    jf = fr.turned((0.12, -0.02), op)
    s.add(Group(head_tube(jf, lo, jaw, 0.05), jaw, 0.035 * L, (jf.at(0, -0.004), jf.U), 0.014 * L))
    ck = width_at(up, 0.34, 0.02) * 0.8  # fleshy cheek covers the back half of the mouth
    s.add(Shape(fr.at(0.18, 0.05, ck), jf.at(0.42, -0.06, ck * 0.9), (0.045 * L, 0.1 * L), (0.035 * L, 0.07 * L), jaw, 0.05 * L, fr.X))
    s.add(Blob(fr.at(0.05, -0.03), (0.16 * L, 0.17 * L, 0.16 * L), bone, 0.09 * L, fr.F, fr.U))
    s.add(Shape(jf.at(0.3, -0.02), jf.at(0.7, -0.015), (0.07 * L, 0.03 * L), (0.04 * L, 0.018 * L), jaw, 0.012 * L, jf.U))
    eye(s, fr, bone, upper, ea, eb, h.get("eyer", 0.042), out=h.get("bulge", 0.35))
    s.meta.setdefault("heads", []).append(dict(fr=fr, jf=jf, bone=bone, jaw=jaw, beak=h.get("beak", 0.72)))
    return fr, jf


# whole animals ---------------------------------------------------------------


def neck_bones(s, rows, start, J, count, parent="Body"):
    """Bones along the neck; together they add up to the pose of 'Head'."""
    r = np.array(rows, float)
    path = [q for q in r if start <= q[0] <= J[2] + 1e-6 or (q[1] > r[:, 1].max() * 0.4 and q[0] >= start)]
    path = np.array([(q[0], q[1]) for q in path] + [(J[2], J[1])])
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    out, last = [], parent
    for i in range(count):
        t = d[-1] * i / count
        f, y = np.interp(t, d, path[:, 0]), np.interp(t, d, path[:, 1])
        name = "Neck" + ("" if i == 0 else str(i + 1))
        s.bone(name, last, (0, y, f), copy="Head", share=1 / (count + 1), move=i == 0, soft=0.13)
        out.append((f, y, name))
        last = name
    return out, last


def tail_bones(s, rows, cuts):
    r = np.array(rows, float)
    o = np.argsort(r[:, 0])
    last, out = "Body", []
    for i, f in enumerate(cuts):
        name = "Tail" + ("" if i == 0 else str(i + 1))
        kw = dict(copy="Tail3", share=0.55) if i >= 3 else dict(copy=name, share=[0.55, 0.6, 0.55][i])
        s.bone(name, last, (0, np.interp(f, r[o, 0], r[o, 1]), f), soft=0.16, **kw)
        out.append((f, name))
        last = name
    return out


def assign_spine(s, rows, tail, neck, k=0.05, n=7):
    c = catmull(rows, n)
    c[:, 2:] = np.maximum(c[:, 2:], 0.006)
    # arc position decides the bone (long necks go straight up, so f alone is not enough)
    arc = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c[:, :2], axis=0), axis=1))]
    where = lambda f, y: arc[np.argmin((c[:, 0] - f) ** 2 + (c[:, 1] - y) ** 2)]
    r = np.array(rows, float)
    o = np.argsort(r[:, 0])
    marks = [(0, tail[-1][1])] + [(where(f, np.interp(f, r[o, 0], r[o, 1])), None) for f, _ in tail[::-1]]
    names = [t[1] for t in tail[::-1]] + ["Body"]
    cuts = [m[0] for m in marks[1:]]
    seq = list(zip([0] + cuts, names)) + [(where(f, y), nm) for f, y, nm in neck]
    for i, (a, b) in enumerate(zip(c[:-1], c[1:])):
        t = (arc[i] + arc[i + 1]) / 2
        name = [nm for q, nm in seq if t >= q][-1]
        s.add(Shape((0, a[1], a[0]), (0, b[1], b[0]), a[2:], b[2:], name, k * min(1, a[3] * 5 + 0.1)))
    return c


def theropod(p):
    s = Sculpt()
    J = V(0, p["J"][1], p["J"][0])
    p["J"] = J
    rows = p["spine"]
    s.bone("Body", None, (0, 0.95, 0.15), soft=0.16)
    tail = tail_bones(s, rows, p.get("tailcuts", [-0.45, -0.85, -1.25, -1.65]))
    neck, last = neck_bones(s, rows, p.get("neckstart", 0.85), J, p.get("necks", 2))
    s.curve = assign_spine(s, rows, tail, neck)
    bird_leg(s, p)
    arm(s, p)
    b = p.get("beef", 1)
    s.add(Blob((0.1 * b, 1.06, 0.0), (0.26, 0.13, 0.09 * b), "Body", 0.09))  # hip bone
    s.add(Blob((0.1 * b, 0.9, 0.62), (0.26, 0.2, 0.12 * b), "Body", 0.09))  # ribs
    s.add(Blob((0.045 * b, 0.95, -0.42), (0.3, 0.09, 0.07 * b), "Tail", 0.07))  # tail muscle
    if "head" in p:
        (beak_head if p.get("beaked") else meat_head)(s, p, parent=last)
        s.bones["Head"].update(copy="Head", share=1 / (p.get("necks", 2) + 1))
    return s


def pillar(s, name, H, K, A, r, soft=0.1, front=False, nails=3):
    """Column leg with a padded foot (sauropods, horned and armoured dinosaurs)."""
    H, K, A = V(*H), V(*K), V(*A)
    F = V(A[0], 0.035, A[2] + (0.03 if front else 0.045))
    s.meta.setdefault("legs", []).append(dict(name=name, joints=[H, K, A, F]))
    s.bone(name, "Body", H, side=True, soft=soft)
    s.bone(name + "2", name, K, side=True, soft=0.05)
    s.bone(name + "3", name + "2", A, side=True, soft=0.03)
    seg(s, [H, lerp(H, K, 0.5), K], [(r * 1.25, r * (1.7 if not front else 1.5)), (r * 1.15, r * 1.45), (r * 0.82, r * 0.95)], name, 0.09)
    s.add(Blob(H + V(0.01, -0.03, 0), (r * 1.9, r * 2.3, r * 0.95), name, 0.09))
    s.add(Blob(K + V(0.01, 0, 0.02 if not front else -0.02), (r * 0.7, r * 0.75, r * 0.75), name + "2", 0.05))
    seg(s, [K, lerp(K, A, 0.4), A], [(r * 0.8, r * 0.95), (r * 0.76, r * 0.86), (r * 0.66, r * 0.68)], name + "2", 0.05)
    ft = name + "3"
    s.add(Shape(A, F, (r * 0.72, r * 0.76), (r * 0.98, r * 1.05), ft, 0.04), Blob(F + V(0, 0.012, 0.01), (r * 1.18, 0.05 + r * 0.15, r * 1.05), ft, 0.03))
    for i in range(nails):
        q = (i - (nails - 1) / 2) * 0.62
        d = V(np.sin(q), 0, np.cos(q))
        c = V(F[0], 0.03 + r * 0.12, F[2]) + d * r * 0.98
        s.add(Blob(c, (r * 0.36, r * 0.26, r * 0.28), ft, 0.02, d))
        cone(s, "claw", ft, c + d * r * 0.1 + V(0, r * 0.1, 0), c + d * r * 0.55 - V(0, r * 0.16, 0), r * 0.25, V(0, r * 0.08, 0), 6, 3, 1.0)


def quad(p):
    s = Sculpt()
    J = V(0, p["J"][1], p["J"][0])
    p["J"] = J
    rows = p["spine"]
    s.bone("Body", None, (0, p.get("bodyY", 0.95), p.get("bodyF", 0.4)), soft=0.16)
    tail = tail_bones(s, rows, p["tailcuts"])
    neck, last = neck_bones(s, rows, p["neckstart"], J, p.get("necks", 1))
    s.curve = assign_spine(s, rows, tail, neck, p.get("k", 0.06))
    r, x = p.get("legr", 0.11), p.get("stance", 0.24)
    hy, fy, ff = p.get("hipY", 0.86), p.get("shoulderY", 0.72), p.get("frontF", 1.05)
    pillar(s, "LegBR", (x * 0.92, hy, 0.02), (x * 1.08, hy * 0.53, 0.13), (x * 1.05, hy * 0.17, 0.0), r)
    pillar(s, "LegFR", (x * 1.0, fy, ff), (x * 1.22, fy * 0.52, ff - 0.09), (x * 1.08, fy * 0.17, ff + 0.03), r * p.get("frontr", 0.85), front=True)
    w = p.get("beef", 1)
    s.add(Blob((x * 0.55, hy * 1.12, 0.0), (0.3, 0.16, 0.13 * w), "Body", 0.1), Blob((x * 0.6, fy * 1.2, ff - 0.05), (0.22, 0.24, 0.1 * w), "Body", 0.1))
    (meat_head if p.get("meat") else beak_head)(s, p, parent=last)
    s.bones["Head"].update(copy="Head", share=1 / (p.get("necks", 1) + 1))
    return s
