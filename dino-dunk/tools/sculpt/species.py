"""Every dinosaur's proportions, based on real skeletons (the fantasy ones are built on a real animal)."""
from anatomy import *


def T_SPINE(b=1.0, d=1.0, tail=1.0, tb=1.0, neck=((1.07, 1.17, 0.15, 0.2), (1.19, 1.33, 0.135, 0.18))):
    return [(-2.0 * tail, 1.0, 0.012, 0.016), (-1.6 * tail, 0.985, 0.045 * tb, 0.055 * tb), (-1.15 * tail, 0.985, 0.085 * tb, 0.115 * tb),
            (-0.7 * tail, 1.0, 0.14 * tb, 0.185 * tb), (-0.28, 1.01, 0.19 * b, 0.26 * d), (0.08, 0.99, 0.215 * b, 0.3 * d),
            (0.4, 0.955, 0.25 * b, 0.33 * d), (0.68, 0.965, 0.235 * b, 0.31 * d), (0.9, 1.03, 0.19 * b, 0.255 * d)] + list(neck)


def rex(**kw):
    p = dict(
        spine=T_SPINE(1.12, 1.08, 1.0, 1.1, ((1.08, 1.17, 0.175, 0.235), (1.2, 1.31, 0.165, 0.215))), J=(1.24, 1.37), legw=1.3, shin=1.15, arm=0.2, armw=0.95, fingers=2, finger=0.35, handclaw=0.3,
        shoulder=(0.17, 0.9, 0.9), beef=1.15,
        head=dict(L=0.72, pitch=-0.12, upper=[(-0.08, 0.1, 0.2, 0.2), (0.12, 0.12, 0.27, 0.225), (0.33, 0.13, 0.265, 0.215), (0.55, 0.11, 0.185, 0.185), (0.78, 0.09, 0.155, 0.16), (0.96, 0.05, 0.115, 0.115)],
                  lower=[(0.06, -0.05, 0.22, 0.13), (0.3, -0.07, 0.205, 0.125), (0.6, -0.06, 0.145, 0.095), (0.88, -0.04, 0.105, 0.075)], brow=1.75, eye=(0.36, 0.21), eyer=0.036, teeth=12, tooth=0.1, open=0.34, rest=0.14))
    p.update(kw)
    return p


def build_rex(p=None):
    return theropod(p or rex())


def build_mega():
    s = theropod(rex())
    fr = s.meta["heads"][0]["fr"]
    for a, r in ((0.3, 0.05), (0.2, 0.06), (0.1, 0.055)):  # battle scarred crown of horns
        cone(s, "horn", "Head", fr.at(a, 0.29, 0.13), fr.at(a - 0.1, 0.29 + r * 2.6, 0.18), r * fr.L * 0.7, fr.F * -0.01, 7, 5)
    back_spikes(s, 0.085, 16, -1.5, 1.05)
    return s


def back_spikes(s, size, n, f0, f1, chart="horn", lean=0.6, bone=None, rows=(0.0,)):
    """Row of spikes along the spine, biggest over the shoulders."""
    c = s.curve
    for i in range(n):
        f = lerp(f0, f1, i / (n - 1))
        j = np.argmin(abs(c[:, 0] - f))
        y, h = c[j, 1], c[j, 3]
        z = size * (0.35 + 0.65 * np.sin(np.pi * (i + 0.8) / (n + 0.6)))
        for x in rows:
            w = c[j, 2] * x
            yy = y + h * (1 - x * x) ** 0.5
            hit = np.array([[w, q, c[j, 0]] for q in np.linspace(yy - 0.12, yy + 0.2, 120)])
            d = s.field(hit)
            top = hit[np.argmax(d > 0), 1]
            b = bone or nearest_bone(s, (w, top, c[j, 0]))
            cone(s, chart, b, (w, top - z * 0.25, c[j, 0]), (w * 1.25, top + z, c[j, 0] - z * lean), z * 0.34, (0, 0, z * 0.12), 6, 4, 0.55 if x == 0 else 0.9)


def nearest_bone(s, p):
    best, name = 9, "Body"
    for a in s.shapes:
        if isinstance(a, Shape) and a.bone and not s.bones[a.bone].get("side"):
            d = a.dist(V(*p)[None])[0]
            if d < best:
                best, name = d, a.bone
    return name


def raptor(**kw):
    p = dict(
        spine=T_SPINE(0.74, 0.72, 1.12, 0.72, ((1.02, 1.2, 0.092, 0.115), (1.12, 1.38, 0.074, 0.095), (1.2, 1.53, 0.07, 0.088))), J=(1.24, 1.57), neckstart=0.86, legw=0.82, arm=0.42, armw=0.72, fingers=3, finger=0.36, handclaw=0.22,
        shoulder=(0.115, 0.98, 0.82), stance=0.14, sickle=True, toe=0.19, beef=0.75, claw=0.06,
        head=dict(L=0.5, pitch=-0.18, upper=[(-0.08, 0.08, 0.13, 0.15), (0.12, 0.11, 0.185, 0.175), (0.33, 0.11, 0.18, 0.165), (0.55, 0.075, 0.115, 0.125), (0.78, 0.06, 0.085, 0.1), (0.97, 0.035, 0.06, 0.07)],
                  lower=[(0.06, -0.04, 0.15, 0.09), (0.3, -0.05, 0.14, 0.08), (0.6, -0.04, 0.09, 0.055), (0.9, -0.025, 0.055, 0.04)], brow=0.9, eye=(0.34, 0.16), eyer=0.05, teeth=13, tooth=0.055, open=0.26, rest=0.08, nose=0.09))
    p.update(kw)
    return p


def build_raptor():
    return theropod(raptor())


def build_cyber():
    s = theropod(raptor())
    back_spikes(s, 0.07, 18, -1.6, 0.95)
    return s


def build_compy():
    p = raptor(sickle=False, legw=0.72, arm=0.3, fingers=2, armw=0.6)
    p["spine"] = T_SPINE(0.66, 0.66, 1.18, 0.62, ((1.0, 1.18, 0.075, 0.095), (1.1, 1.38, 0.056, 0.07), (1.17, 1.56, 0.052, 0.064)))
    p["J"] = (1.2, 1.6)
    p["head"] = dict(p["head"], L=0.42, eyer=0.066, tooth=0.04, teeth=10, brow=0.6)
    return theropod(p)


def build_galli():
    p = raptor(sickle=False, legw=0.74, arm=0.44, armw=0.55, toe=0.17, beaked=True, necks=3)
    p["spine"] = T_SPINE(0.78, 0.74, 0.9, 0.7, ((0.98, 1.16, 0.085, 0.11), (1.07, 1.38, 0.055, 0.07), (1.12, 1.62, 0.046, 0.056), (1.16, 1.84, 0.045, 0.053)))
    p["J"] = (1.19, 1.89)
    p["head"] = dict(L=0.4, pitch=-0.16, upper=[(-0.06, 0.07, 0.12, 0.14), (0.14, 0.1, 0.165, 0.155), (0.34, 0.09, 0.155, 0.14), (0.6, 0.04, 0.085, 0.085), (0.95, 0.015, 0.05, 0.045)],
                     lower=[(0.06, -0.03, 0.12, 0.07), (0.35, -0.035, 0.11, 0.055), (0.65, -0.02, 0.07, 0.04), (0.92, -0.012, 0.045, 0.028)], eye=(0.3, 0.13), eyer=0.075, beak=0.5, brow=0.6, open=0.12, nostril=(0.7, 0.07))
    return theropod(p)


def build_dilo():
    p = raptor(sickle=False, legw=0.86, arm=0.4, armw=0.75)
    p["head"] = dict(p["head"], L=0.56, teeth=14, tooth=0.075, eyer=0.042)
    s = theropod(p)
    fr = s.meta["heads"][0]["fr"]
    for a0, a1, h in ((0.12, 0.4, 0.17), (0.32, 0.62, 0.2), (0.52, 0.84, 0.12)):  # twin crests
        s.add(Blob(fr.at((a0 + a1) / 2, 0.24, 0.085), ((a1 - a0) * 0.62 * fr.L, h * fr.L, 0.02 * fr.L), "Head", 0.03 * fr.L, fr.F, fr.U + fr.X * 0.28))
    s.meta["crest"] = fr
    return s


def build_carno():
    p = rex(arm=0.13, armw=0.6, fingers=3, legw=1.15, beef=1.0)
    p["spine"] = T_SPINE(0.98, 0.92, 1.06, 1.05, ((1.06, 1.16, 0.15, 0.2), (1.2, 1.32, 0.145, 0.185)))
    p["J"] = (1.26, 1.39)
    p["head"] = dict(L=0.56, pitch=-0.16, upper=[(-0.08, 0.12, 0.2, 0.21), (0.12, 0.16, 0.24, 0.245), (0.33, 0.17, 0.235, 0.25), (0.55, 0.15, 0.185, 0.22), (0.78, 0.12, 0.155, 0.19), (0.95, 0.07, 0.115, 0.14)],
                     lower=[(0.06, -0.05, 0.21, 0.11), (0.3, -0.06, 0.19, 0.1), (0.6, -0.05, 0.14, 0.08), (0.88, -0.035, 0.1, 0.06)], brow=1.1, eye=(0.38, 0.26), eyer=0.045, teeth=12, tooth=0.075, open=0.32, rest=0.12, nose=0.16)
    s = theropod(p)
    fr = s.meta["heads"][0]["fr"]
    cone(s, "horn", "Head", fr.at(0.33, 0.33, 0.15), fr.at(0.31, 0.6, 0.4), 0.085 * fr.L, fr.U * -0.02 + fr.X * 0.02, 9, 6)
    s.add(Blob(fr.at(0.33, 0.35, 0.17), (0.11 * fr.L, 0.08 * fr.L, 0.09 * fr.L), "Head", 0.05 * fr.L, fr.F, fr.U))
    for x in (0.35, 0.75):
        back_spikes(s, 0.022, 26, -1.3, 0.95, rows=(x,), lean=0.2)
    return s


def build_spino():
    p = rex(arm=0.34, armw=0.95, fingers=3, legw=1.08, beef=0.95)
    p["spine"] = T_SPINE(0.98, 0.95, 1.08, 1.0, ((1.1, 1.16, 0.125, 0.17), (1.27, 1.33, 0.105, 0.14), (1.38, 1.47, 0.1, 0.13)))
    p["J"] = (1.42, 1.51)
    p["head"] = dict(L=0.86, pitch=-0.14, upper=[(-0.06, 0.07, 0.12, 0.13), (0.1, 0.09, 0.16, 0.15), (0.26, 0.09, 0.15, 0.14), (0.42, 0.06, 0.095, 0.1), (0.62, 0.045, 0.075, 0.075), (0.8, 0.045, 0.072, 0.075), (0.97, 0.03, 0.065, 0.062)],
                     lower=[(0.06, -0.035, 0.14, 0.085), (0.26, -0.045, 0.125, 0.075), (0.5, -0.035, 0.075, 0.05), (0.75, -0.03, 0.062, 0.045), (0.93, -0.022, 0.058, 0.04)], brow=0.7, eye=(0.27, 0.15), eyer=0.032, teeth=20, tooth=0.05, open=0.24, rest=0.09, nose=0.09)
    s = theropod(p)
    fr = s.meta["heads"][0]["fr"]
    s.add(Blob(fr.at(0.36, 0.17), (0.1 * fr.L, 0.055 * fr.L, 0.016 * fr.L), "Head", 0.03 * fr.L, fr.F, fr.U))
    sail(s, -0.75, 1.0, 0.62)
    return s


def sail(s, f0, f1, height, bones=None):
    """Thin skin sail held up by long spines."""
    c, n, m = s.curve, 30, 6
    vs, uv = [], []
    for i in range(n):
        t = i / (n - 1)
        f = lerp(f0, f1, t)
        j = np.argmin(abs(c[:, 0] - f) + (c[:, 1] > 1.35) * 9)
        y0 = c[j, 1] + c[j, 3] * 0.72
        h = height * np.sin(np.pi * np.clip(t * 0.94 + 0.03, 0, 1)) ** 0.55 * (1 + 0.035 * (i % 2))
        for q in range(m):
            z = q / (m - 1)
            vs.append((lerp(0.03, 0.006, z ** 0.6) * (1.35 if i % 2 else 0.8), y0 + (h + c[j, 3] * 0.28) * z, f - 0.05 * z))
            uv.append((t, z))
    vs = np.array(vs)
    fs = []
    for i in range(n - 1):
        for q in range(m - 1):
            a, b, d, e = i * m + q, i * m + q + 1, (i + 1) * m + q, (i + 1) * m + q + 1
            fs += [(a, b, d), (b, e, d)]
    # top edge closes to the middle
    base = len(vs)
    top = [vs[i * m + m - 1] * V(0, 1, 1) + V(0, 0.01, 0) for i in range(n)]
    uv += [(i / (n - 1), 1.0) for i in range(n)]
    vs = np.vstack([vs, top])
    for i in range(n - 1):
        a, b, d, e = i * m + m - 1, base + i, (i + 1) * m + m - 1, base + i + 1
        fs += [(a, b, d), (b, e, d)]
    fs = np.array(fs)
    nrm = vnormals(vs, fs)
    nrm[nrm[:, 0] < 0] *= -1
    parts = [nearest_bone(s, v * V(0, 1, 1) if v[1] < 1.3 else (0, 1.0, v[2])) for v in vs]
    hard(s, "wide", parts, vs, nrm, np.array(uv), fs)


def build_thero():
    p = raptor(sickle=False, legw=1.08, arm=0.78, armw=0.95, fingers=3, finger=0.2, handclaw=0.62, beaked=True, necks=3, stance=0.19, beef=1.15, toe=0.17)
    p["shoulder"] = (0.16, 1.22, 0.62)
    p["spine"] = [(-1.5, 0.78, 0.012, 0.016), (-1.15, 0.8, 0.05, 0.06), (-0.75, 0.86, 0.1, 0.13), (-0.35, 0.95, 0.18, 0.24), (0.0, 1.02, 0.26, 0.33), (0.28, 1.1, 0.29, 0.36), (0.52, 1.24, 0.23, 0.3), (0.68, 1.42, 0.14, 0.18),
                  (0.76, 1.66, 0.085, 0.1), (0.82, 1.92, 0.066, 0.076), (0.88, 2.16, 0.06, 0.068)]
    p["neckstart"], p["J"], p["tailcuts"] = 0.6, (0.91, 2.21), [-0.3, -0.62, -0.92, -1.2]
    p["head"] = dict(L=0.36, pitch=-0.2, upper=[(-0.06, 0.07, 0.13, 0.15), (0.14, 0.1, 0.18, 0.165), (0.34, 0.09, 0.16, 0.15), (0.6, 0.05, 0.1, 0.105), (0.95, 0.02, 0.06, 0.055)],
                     lower=[(0.06, -0.035, 0.14, 0.08), (0.35, -0.04, 0.125, 0.065), (0.65, -0.03, 0.08, 0.05), (0.92, -0.015, 0.05, 0.032)], eye=(0.32, 0.14), eyer=0.06, beak=0.62, brow=0.7, open=0.14, nostril=(0.75, 0.08))
    return theropod(p)


def build_pachy():
    p = raptor(sickle=False, legw=0.98, arm=0.3, armw=0.7, beaked=True, beef=1.0, stance=0.16)
    p["spine"] = T_SPINE(0.95, 0.88, 0.86, 1.0, ((1.03, 1.18, 0.12, 0.15), (1.13, 1.34, 0.105, 0.135), (1.2, 1.46, 0.1, 0.13)))
    p["J"] = (1.23, 1.5)
    p["head"] = dict(L=0.46, pitch=-0.3, upper=[(-0.08, 0.1, 0.18, 0.18), (0.12, 0.13, 0.225, 0.21), (0.33, 0.12, 0.21, 0.19), (0.58, 0.07, 0.145, 0.135), (0.92, 0.02, 0.09, 0.075)],
                     lower=[(0.06, -0.05, 0.19, 0.1), (0.35, -0.055, 0.17, 0.085), (0.65, -0.04, 0.11, 0.06), (0.9, -0.02, 0.07, 0.04)], eye=(0.38, 0.13), eyer=0.052, beak=0.76, brow=1.1, open=0.14, nostril=(0.78, 0.09))
    s = theropod(p)
    fr = s.meta["heads"][0]["fr"]
    s.add(Blob(fr.at(0.17, 0.32), (0.25 * fr.L, 0.2 * fr.L, 0.19 * fr.L), "Head", 0.05 * fr.L, fr.F, fr.U))  # the dome
    for i in range(7):  # knobs around the dome
        t = i / 6
        a, x = lerp(0.36, -0.1, t), lerp(0.2, 0.14, t) + 0.05 * np.sin(np.pi * t)
        cone(s, "horn", "Head", fr.at(a, 0.24 - 0.05 * t, x), fr.at(a - 0.05 - 0.05 * t, 0.27 - 0.04 * t, x + 0.075), 0.035 * fr.L, (0, 0, 0), 6, 3)
    s.meta["dome"] = fr
    return s


def build_para():
    p = raptor(sickle=False, legw=1.12, arm=0.62, armw=1.0, fingers=3, finger=0.12, handclaw=0.05, beaked=True, beef=1.12, stance=0.18, toe=0.16, claw=0.04)
    p["shoulder"] = (0.15, 0.95, 0.82)
    p["spine"] = T_SPINE(1.05, 1.05, 0.9, 1.15, ((1.06, 1.18, 0.13, 0.19), (1.18, 1.36, 0.105, 0.155), (1.26, 1.52, 0.095, 0.135)))
    p["J"] = (1.29, 1.56)
    p["head"] = dict(L=0.6, pitch=-0.3, upper=[(-0.08, 0.08, 0.13, 0.15), (0.12, 0.1, 0.155, 0.17), (0.33, 0.1, 0.145, 0.155), (0.58, 0.055, 0.105, 0.11), (0.8, 0.03, 0.12, 0.08), (0.95, 0.015, 0.115, 0.05)],
                     lower=[(0.06, -0.04, 0.14, 0.1), (0.35, -0.05, 0.13, 0.09), (0.65, -0.035, 0.095, 0.055), (0.9, -0.02, 0.1, 0.035)], eye=(0.33, 0.15), eyer=0.04, beak=0.8, brow=0.8, open=0.12, nostril=(0.82, 0.07))
    s = theropod(p)
    fr = s.meta["heads"][0]["fr"]
    c = catmull([(0.62, 0.13, 0.03, 0.035), (0.42, 0.24, 0.05, 0.06), (0.15, 0.36, 0.055, 0.075), (-0.18, 0.5, 0.052, 0.075), (-0.52, 0.58, 0.045, 0.062), (-0.8, 0.6, 0.032, 0.04)], 5)
    for a, b in zip(c[:-1], c[1:]):
        s.add(Shape(fr.at(a[0], a[1]), fr.at(b[0], b[1]), a[2:] * fr.L, b[2:] * fr.L, "Head", 0.035 * fr.L, fr.U))
    s.meta["crest"] = fr
    return s


def build_hydra():
    base = rex(necks=3, legw=1.42, beef=1.3)
    base["spine"] = T_SPINE(1.3, 1.12, 1.05, 1.2, ((1.06, 1.24, 0.17, 0.22), (1.14, 1.5, 0.13, 0.165), (1.2, 1.78, 0.115, 0.145), (1.3, 2.02, 0.11, 0.135)))
    base["J"] = (1.35, 2.07)
    base["head"] = dict(base["head"], L=0.6, pitch=-0.2, tooth=0.1)
    s = theropod(base)
    # a second neck sculpted on one side; mirroring gives the third head
    rows = [(0.1, 1.05, 0.85, 0.17), (0.3, 1.2, 1.02, 0.155), (0.5, 1.4, 1.16, 0.125), (0.62, 1.6, 1.28, 0.112), (0.68, 1.72, 1.42, 0.108)]
    last = "Body"
    for i in range(3):
        nm = "SideNeckR" + ("" if i == 0 else str(i + 1))
        s.bone(nm, last, rows[i + 1][:3], side=True, copy="Head", share=0.25, move=i == 0, soft=0.1, flip=True)
        last = nm
    c = catmull(rows, 6)
    for i, (a, b) in enumerate(zip(c[:-1], c[1:])):
        t = i / (len(c) - 2)
        nm = "Body" if t < 0.22 else "SideNeckR" if t < 0.48 else "SideNeckR2" if t < 0.75 else "SideNeckR3"
        s.add(Shape(a[:3], b[:3], a[3] * 0.9, b[3] * 0.9, nm, 0.06))
    q = dict(head=dict(base["head"], pitch=-0.24, L=0.56))
    meat_head(s, q, J=V(0.7, 1.76, 1.46), bone="SideHeadR", jaw="SideJawR", parent=last, side=True, lid=None, yaw=0.3)
    s.bones["SideHeadR"].update(copy="Head", share=0.25, flip=True)
    s.bones["SideJawR"].update(copy="Jaw", share=1.0)
    for h in s.meta["heads"]:
        fr = h["fr"]
        for sd in ((1,) if h["bone"] == "Head" else (1, -1)):
            cone(s, "horn", h["bone"], fr.at(0.12, 0.3, 0.13 * sd), fr.at(-0.28, 0.5, 0.26 * sd), 0.055 * fr.L, fr.U * -0.03, 7, 6)
    back_spikes(s, 0.11, 18, -1.6, 0.95)
    return s


def build_frost():
    s = theropod(rex())
    back_spikes(s, 0.17, 13, -1.35, 1.0, lean=0.75)
    back_spikes(s, 0.09, 11, -1.1, 0.9, lean=0.6, rows=(0.45,))
    fr = s.meta["heads"][0]["fr"]
    for i in range(4):
        cone(s, "horn", "Head", fr.at(0.3 - i * 0.09, 0.28 - i * 0.02, 0.14 + i * 0.015), fr.at(0.12 - i * 0.12, 0.42 - i * 0.03, 0.2 + i * 0.03), 0.032 * fr.L, (0, 0, 0), 5, 4)
    return s


# ---------------------------------------------------------------- four-legged


def ceratops(**kw):
    p = dict(
        spine=[(-1.15, 0.62, 0.015, 0.02), (-0.9, 0.68, 0.06, 0.075), (-0.6, 0.78, 0.11, 0.14), (-0.28, 0.9, 0.2, 0.25), (0.05, 0.95, 0.28, 0.34), (0.45, 0.93, 0.34, 0.4), (0.85, 0.88, 0.33, 0.38), (1.15, 0.86, 0.26, 0.3), (1.36, 0.88, 0.2, 0.23)],
        J=(1.42, 0.9), tailcuts=[-0.32, -0.56, -0.78, -0.98], neckstart=1.1, necks=1, legr=0.115, stance=0.25, hipY=0.84, shoulderY=0.7, frontF=1.02, beef=1.2,
        head=dict(L=0.72, pitch=-0.42, upper=[(-0.1, 0.1, 0.2, 0.2), (0.12, 0.13, 0.235, 0.22), (0.34, 0.13, 0.215, 0.2), (0.58, 0.1, 0.135, 0.165), (0.8, 0.05, 0.075, 0.12), (0.97, -0.01, 0.028, 0.06)],
                  lower=[(0.06, -0.05, 0.19, 0.11), (0.35, -0.065, 0.165, 0.095), (0.62, -0.05, 0.1, 0.07), (0.85, -0.03, 0.04, 0.04)], eye=(0.36, 0.17), eyer=0.036, beak=0.68, brow=1.2, open=0.14, nostril=(0.68, 0.11)))
    p.update(kw)
    return p


def frill(s, fr, size, tilt, bumps, wide=1.0, thick=0.035):
    """Bony shield behind the head."""
    F = -fr.F * np.cos(tilt) + fr.U * np.sin(tilt)
    N = fr.U * np.cos(tilt) + fr.F * np.sin(tilt)
    base = fr.at(0.1, 0.24)
    c = base + F * size * 0.55
    s.add(Blob(c, (size * 0.72, thick, size * 0.8 * wide), "Head", 0.05, F, N))
    s.add(Blob(c + V(size * 0.42 * wide, 0, 0) - N * 0.02, (size * 0.6, thick * 1.1, size * 0.4 * wide), "Head", 0.04, F, N + V(0.35, 0, 0)))
    s.add(Shape(base, c + F * size * 0.6, thick * 1.3, thick, "Head", 0.05, N))
    for i in range(bumps):
        a = lerp(-0.55, np.pi / 2 - 0.05, i / (bumps - 1))
        d = V(np.cos(a) * 0.81 * wide, 0, 0) + F * np.sin(a) * 0.73
        q = c + d * size
        u = d / np.linalg.norm(d)
        cone(s, "horn", "Head", q - u * 0.035, q + u * size * 0.12, size * 0.075, (0, 0, 0), 6, 3, 0.55, N)
    s.meta["frill"] = (c, F, N, size)


def build_trike():
    s = quad(ceratops())
    fr = s.meta["heads"][0]["fr"]
    frill(s, fr, 0.5, 0.75, 9)
    L = fr.L
    s.add(Blob(fr.at(0.34, 0.31, 0.13), (0.09 * L, 0.1 * L, 0.08 * L), "Head", 0.06 * L, fr.F, fr.U))
    cone(s, "horn", "Head", fr.at(0.34, 0.3, 0.13), fr.at(0.95, 0.86, 0.24), 0.075 * L, fr.F * -0.04 + fr.U * -0.05, 9, 8)
    s.add(Blob(fr.at(0.72, 0.17), (0.08 * L, 0.06 * L, 0.05 * L), "Head", 0.05 * L, fr.F, fr.U))
    cone(s, "horn", "Head", fr.at(0.72, 0.16), fr.at(0.82, 0.4), 0.06 * L, fr.F * -0.015, 8, 5)
    return s


def build_magma():
    s = build_trike()
    back_spikes(s, 0.13, 11, -0.8, 1.0, lean=0.5)
    back_spikes(s, 0.09, 9, -0.6, 0.9, lean=0.4, rows=(0.5,))
    return s


def build_proto():
    p = ceratops(legr=0.095, beef=1.0, stance=0.22)
    p["spine"] = [(-1.3, 0.58, 0.015, 0.02), (-0.95, 0.68, 0.05, 0.075), (-0.6, 0.8, 0.09, 0.14), (-0.28, 0.9, 0.17, 0.23), (0.05, 0.94, 0.23, 0.29), (0.42, 0.91, 0.28, 0.34), (0.76, 0.87, 0.26, 0.31), (1.0, 0.88, 0.2, 0.24), (1.16, 0.92, 0.16, 0.19)]
    p["J"], p["frontF"], p["neckstart"] = (1.21, 0.95), 0.86, 0.95
    p["head"] = dict(p["head"], L=0.62, eyer=0.048)
    s = quad(p)
    fr = s.meta["heads"][0]["fr"]
    frill(s, fr, 0.34, 0.95, 6, 0.85, 0.028)
    s.add(Blob(fr.at(0.62, 0.2), (0.12 * fr.L, 0.07 * fr.L, 0.045 * fr.L), "Head", 0.05 * fr.L, fr.F, fr.U))
    return s


def build_stego():
    p = ceratops(legr=0.105, frontr=0.8, stance=0.23, hipY=0.95, shoulderY=0.52, frontF=0.98, beef=1.0)
    p["spine"] = [(-1.45, 0.72, 0.015, 0.02), (-1.1, 0.78, 0.05, 0.065), (-0.72, 0.88, 0.09, 0.13), (-0.35, 1.02, 0.17, 0.25), (0.02, 1.08, 0.25, 0.36), (0.42, 0.98, 0.3, 0.42), (0.8, 0.8, 0.27, 0.34), (1.08, 0.66, 0.18, 0.22), (1.28, 0.6, 0.11, 0.14), (1.42, 0.58, 0.09, 0.11)]
    p["J"], p["neckstart"], p["necks"], p["tailcuts"] = (1.46, 0.59), 1.0, 2, [-0.36, -0.66, -0.95, -1.2]
    p["head"] = dict(L=0.38, pitch=-0.22, upper=[(-0.08, 0.06, 0.13, 0.14), (0.15, 0.08, 0.155, 0.155), (0.35, 0.075, 0.145, 0.14), (0.62, 0.045, 0.105, 0.105), (0.95, 0.015, 0.065, 0.06)],
                     lower=[(0.06, -0.035, 0.14, 0.08), (0.35, -0.04, 0.125, 0.07), (0.65, -0.03, 0.09, 0.05), (0.9, -0.015, 0.055, 0.032)], eye=(0.35, 0.12), eyer=0.05, beak=0.72, brow=0.9, open=0.12, nostril=(0.8, 0.07))
    s = quad(p)
    c = s.curve
    n = 17
    for i in range(n):  # two staggered rows of plates
        t = i / (n - 1)
        f = lerp(-1.02, 1.2, t)
        j = np.argmin(abs(c[:, 0] - f))
        size = 0.09 + 0.33 * np.sin(np.pi * np.clip(t * 1.05, 0, 1)) ** 1.6
        x = 0.035 + 0.02 * np.sin(np.pi * t)
        plate(s, nearest_bone(s, (0, c[j, 1], c[j, 0])), V(x, c[j, 1] + c[j, 3] * 0.9, c[j, 0]), size, 0.16 + 0.1 * (i % 2))
    for f, L in ((-1.2, 0.3), (-1.33, 0.27)):  # thagomizer
        y = np.interp(f, c[:, 0], c[:, 1])
        cone(s, "horn", "Tail4", (0.02, y + 0.01, f), (0.24, y + 0.16, f - L * 0.6), 0.028, (0.01, 0.01, 0.02), 7, 5)
    return s


def plate(s, bone, base, size, lean):
    """Kite-shaped bony plate, thick in the middle with sharp edges."""
    out = np.array([(-0.16, 0), (-0.42, 0.42), (-0.3, 0.72), (0.02, 1.08), (0.34, 0.66), (0.42, 0.36), (0.2, 0)]) * size
    tilt = V(np.sin(lean), np.cos(lean), 0)
    side = V(np.cos(lean), -np.sin(lean), 0)
    vs, uv, fs = [], [], []
    for sgn in (1, -1):
        b = len(vs)
        for z, h in out:
            vs.append(base + tilt * (h - size * 0.12) + V(0, 0, -z) + side * sgn * 0.002)
            uv.append((0.5 + z / size, np.clip(h / size / 1.08, 0, 1)))
        vs.append(base + tilt * size * 0.4 + side * sgn * size * 0.055)
        uv.append((0.5, 0.4))
        m = len(out)
        fs += [(b + i, b + i + 1, b + m) for i in range(m - 1)] + [(b + m - 1, b, b + m)]
    vs, fs = np.array(vs), np.array(fs)
    n = np.zeros_like(vs)
    m = len(out) + 1
    n[:m], n[m:] = side, -side
    e = vs - (base + tilt * size * 0.4)
    n[[i for i in range(len(vs)) if (i + 1) % m]] += 0.5 * (e / np.linalg.norm(e, axis=1).clip(1e-6)[:, None])[[i for i in range(len(vs)) if (i + 1) % m]]
    n /= np.linalg.norm(n, axis=1)[:, None]
    hard(s, "wide", bone, vs, n, np.array(uv), fs)


def build_ankylo():
    p = ceratops(legr=0.12, stance=0.32, hipY=0.74, shoulderY=0.6, frontF=1.05, beef=1.6)
    p["spine"] = [(-1.5, 0.62, 0.05, 0.055), (-1.2, 0.63, 0.055, 0.06), (-0.85, 0.7, 0.085, 0.09), (-0.45, 0.78, 0.2, 0.19), (0.0, 0.83, 0.38, 0.29), (0.45, 0.82, 0.47, 0.32), (0.9, 0.77, 0.41, 0.28), (1.2, 0.72, 0.25, 0.2), (1.36, 0.71, 0.18, 0.16)]
    p["J"], p["tailcuts"], p["neckstart"] = (1.4, 0.72), [-0.45, -0.75, -1.02, -1.28], 1.12
    p["head"] = dict(L=0.46, pitch=-0.3, upper=[(-0.08, 0.1, 0.27, 0.17), (0.15, 0.12, 0.31, 0.185), (0.4, 0.11, 0.27, 0.17), (0.68, 0.06, 0.19, 0.13), (0.94, 0.02, 0.12, 0.08)],
                     lower=[(0.06, -0.05, 0.26, 0.1), (0.35, -0.055, 0.24, 0.09), (0.65, -0.04, 0.16, 0.065), (0.9, -0.02, 0.1, 0.04)], eye=(0.42, 0.11), eyer=0.04, beak=0.8, brow=1.3, open=0.12, nostril=(0.86, 0.07))
    s = quad(p)
    fr = s.meta["heads"][0]["fr"]
    for a, b, d in ((0.08, 0.2, 0.2), (0.02, 0.02, 0.16)):  # cheek horns
        cone(s, "horn", "Head", fr.at(a, b, 0.24), fr.at(a - 0.2, b + (0.1 if b > 0.1 else -0.07), 0.24 + d), 0.08 * fr.L, (0, 0, 0), 7, 4)
    s.add(Blob((0.085, 0.63, -1.56), (0.14, 0.075, 0.1), "Tail4", 0.04), Blob((0, 0.63, -1.66), (0.09, 0.07, 0.07), "Tail4", 0.04))  # tail club
    # armour: rows of bony knobs over the back, longer spikes down the sides
    c = s.curve
    for r, (x, size, chart) in enumerate(((0.1, 0.055, "horn"), (0.36, 0.062, "horn"), (0.62, 0.066, "horn"), (0.86, 0.075, "horn"))):
        for i in range(13):
            f = -1.1 + i * 0.185 + (r % 2) * 0.09
            j = np.argmin(abs(c[:, 0] - f))
            w = c[j, 2]
            z = size * np.clip(w / 0.3, 0.45, 1.15)
            y = c[j, 1] + c[j, 3] * (1 - x * x) ** 0.5
            P = V(w * x, y, c[j, 0])
            hit = np.array([V(0, c[j, 1], c[j, 0]) + (P - V(0, c[j, 1], c[j, 0])) * q for q in np.linspace(0.6, 1.6, 160)])
            P = hit[np.argmax(s.field(hit) > 0)]
            N = s.grad(P[None])[0]
            tip = N * z * (0.75 if r < 3 else 1.9) + V(0, 0, -z * (0.35 if r < 3 else 0.9))
            cone(s, chart, nearest_bone(s, P), P - N * z * 0.22, P + tip, z * 0.78, N * z * 0.1, 7, 4, 0.72, (1, 0, 0))
    return s


def build_brachio():
    p = ceratops(legr=0.105, frontr=0.92, stance=0.23, hipY=0.9, shoulderY=1.0, frontF=1.12, beef=1.1, necks=5, k=0.07)
    p["spine"] = [(-1.7, 0.45, 0.012, 0.015), (-1.35, 0.55, 0.035, 0.045), (-0.95, 0.72, 0.075, 0.1), (-0.5, 0.88, 0.14, 0.19), (-0.1, 0.99, 0.24, 0.29), (0.35, 1.02, 0.31, 0.38), (0.8, 1.12, 0.31, 0.38), (1.15, 1.3, 0.23, 0.29), (1.38, 1.56, 0.145, 0.19),
                  (1.55, 1.92, 0.1, 0.125), (1.69, 2.33, 0.078, 0.095), (1.82, 2.74, 0.067, 0.08), (1.97, 3.08, 0.063, 0.073)]
    p["J"], p["neckstart"], p["tailcuts"] = (2.02, 3.13), 1.12, [-0.4, -0.75, -1.08, -1.4]
    p["head"] = dict(L=0.36, pitch=-0.3, upper=[(-0.08, 0.07, 0.15, 0.17), (0.15, 0.1, 0.19, 0.19), (0.36, 0.1, 0.18, 0.18), (0.62, 0.05, 0.15, 0.12), (0.93, 0.02, 0.12, 0.08)],
                     lower=[(0.06, -0.04, 0.17, 0.1), (0.35, -0.05, 0.16, 0.085), (0.65, -0.035, 0.13, 0.06), (0.9, -0.02, 0.1, 0.045)], eye=(0.32, 0.15), eyer=0.052, beak=2, brow=0.9, open=0.13, nostril=(0.55, 0.13))
    s = quad(p)
    fr = s.meta["heads"][0]["fr"]
    s.add(Blob(fr.at(0.36, 0.26), (0.16 * fr.L, 0.11 * fr.L, 0.07 * fr.L), "Head", 0.06 * fr.L, fr.F, fr.U))
    return s


# ---------------------------------------------------------------- flying


def flyer(span, crest, beak_len, legs=0.5, neck=1.0, ratio=1.0):
    s = Sculpt()
    ny = 0.28 * neck
    rows = [(-0.42, 0.93, 0.01, 0.014), (-0.3, 0.95, 0.03, 0.034), (-0.14, 0.99, 0.08, 0.085), (0.08, 1.02, 0.12, 0.13), (0.3, 1.04, 0.14, 0.15), (0.48, 1.07, 0.1, 0.115),
            (0.6, 1.07 + ny * 0.35, 0.06, 0.07), (0.68, 1.07 + ny * 0.75, 0.05, 0.056), (0.76, 1.07 + ny * 1.05, 0.048, 0.054)]
    J = V(0, rows[-1][1] + 0.02, 0.79)
    s.bone("Body", None, (0, 1.0, 0.15), soft=0.09)
    tail = tail_bones(s, rows, [-0.2, -0.27, -0.33, -0.38])
    neck_b, last = neck_bones(s, rows, 0.48, J, 2)
    s.curve = assign_spine(s, rows, tail, neck_b, 0.04)
    s.add(Blob((0.07, 0.98, 0.33), (0.17, 0.12, 0.08), "Body", 0.05))
    # wing: shoulder -> elbow -> wrist -> endless fourth finger, spread out sideways
    S, E, W = V(0.12, 1.08, 0.36), V(0.12 + span * 0.17, 1.07, 0.2), V(0.12 + span * 0.36, 1.1, 0.46)
    X, Y = V(0.12 + span * 0.7, 1.08, 0.2), V(0.12 + span, 1.05, -0.2)
    s.bone("WingR", "Body", S, side=True, soft=0.05)
    s.bone("WingR2", "WingR", W, side=True, soft=0.05)
    seg(s, [S, lerp(S, E, 0.5), E], [0.062, 0.048, 0.036], "WingR", 0.04)
    seg(s, [E, lerp(E, W, 0.4), W], [0.036, 0.036, 0.026], "WingR", 0.03)
    seg(s, [W, lerp(W, X, 0.5), X, Y], [0.026, 0.02, 0.015, 0.006], "WingR2", 0.02)
    for i in range(3):
        d = V(0.3 - i * 0.3, -0.35, 0.8)
        d /= np.linalg.norm(d)
        s.add(Shape(W, W + d * 0.08, 0.013, 0.009, "WingR2", 0.012))
        cone(s, "claw", "WingR2", W + d * 0.075, W + d * 0.12 + V(0, -0.03, 0), 0.011, (0, 0.01, 0.006), 5, 4)
    # membrane from the finger back to the hip
    lead = catmull([S, E, W, X, Y], 6)
    t = np.linspace(0, 1, 26)
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(lead, axis=0), axis=1))]
    lead = np.stack([np.interp(t * d[-1], d, lead[:, i]) for i in range(3)], 1)
    trail = catmull([V(0.07, 0.95, -0.28), V(0.12 + span * 0.2, 0.98, -0.2 * ratio), V(0.12 + span * 0.45, 1.02, -0.12 * ratio), V(0.12 + span * 0.75, 1.04, -0.16), Y - V(0, 0, 0.004)], 8)
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(trail, axis=0), axis=1))]
    trail = np.stack([np.interp(t * d[-1], d, trail[:, i]) for i in range(3)], 1)
    m = 8
    for sgn in (1, -1):
        vs, uv, fs, bw = [], [], [], []
        for i in range(26):
            for q in range(m):
                z = q / (m - 1)
                v = lerp(lead[i], trail[i], z)
                v = v + V(0, 0.05 * np.sin(np.pi * z) * (1 - t[i] * 0.6) + sgn * 0.003, 0)
                vs.append(v)
                uv.append((t[i], z))
        for i in range(25):
            for q in range(m - 1):
                a, b, c, e = i * m + q, i * m + q + 1, (i + 1) * m + q, (i + 1) * m + q + 1
                fs += [(a, b, c), (b, e, c)]
        vs, fs = np.array(vs), np.array(fs)
        n = vnormals(vs, fs)
        n = np.where(n[:, 1:2] * sgn < 0, -n, n)
        k = np.stack([1 - smooth(0.06, 0.26, vs[:, 0]), smooth(0.06, 0.26, vs[:, 0]) * (1 - smooth(W[0] - 0.12, W[0] + 0.12, vs[:, 0])), smooth(W[0] - 0.12, W[0] + 0.12, vs[:, 0])], 1)
        s.extra.append(dict(v=vs, n=n, uv=np.array(uv), f=orient(vs, n, fs), bone=(["Body", "WingR", "WingR2"], k), chart="wide"))
    # legs trail behind
    H, K, A = V(0.055, 0.96, -0.12), V(0.1, 0.8, -0.05), V(0.09, 0.62, -0.17)
    s.bone("LegFR", "Body", H, side=True, soft=0.03)
    s.bone("LegFR2", "LegFR", K, side=True, soft=0.02)
    seg(s, [H, lerp(H, K, 0.5), K], [0.04, 0.034, 0.02], "LegFR", 0.03)
    seg(s, [K, lerp(K, A, 0.4), A], [0.021, 0.023, 0.012], "LegFR2", 0.015)
    toes(s, "LegFR2", A + V(0, 0, 0.0), 0.0001, 0.0001, 0.0001, count=0) if False else None
    for i in range(4):
        dd = V((i - 1.5) * 0.28, -0.75, 0.5)
        dd /= np.linalg.norm(dd)
        s.add(Shape(A, A + dd * 0.09, 0.011, 0.008, "LegFR2", 0.008))
        cone(s, "claw", "LegFR2", A + dd * 0.085, A + dd * 0.12, 0.008, (0, 0, 0.004), 5, 3)
    b = beak_len
    p = dict(J=J, head=dict(L=0.62 * b, pitch=-0.2, upper=[(-0.05, 0.05, 0.07, 0.08), (0.1, 0.07, 0.085, 0.09), (0.24, 0.06, 0.078, 0.082), (0.42, 0.03, 0.045, 0.05), (0.7, 0.012, 0.026, 0.03), (0.99, 0.0, 0.006, 0.01)],
                            lower=[(0.05, -0.02, 0.07, 0.04), (0.25, -0.025, 0.062, 0.035), (0.5, -0.015, 0.035, 0.024), (0.75, -0.01, 0.022, 0.016), (0.96, -0.004, 0.006, 0.008)], eye=(0.2, 0.085), eyer=0.026, beak=0.33, brow=0.5, open=0.2, rest=0.08, nostril=(0.42, 0.045)))
    fr, _ = beak_head(s, p, parent=last)
    s.bones["Head"].update(copy="Head", share=1 / 3)
    c = catmull(crest, 5)
    for a, e in zip(c[:-1], c[1:]):
        s.add(Shape(fr.at(a[0], a[1]), fr.at(e[0], e[1]), a[2:] * fr.L, e[2:] * fr.L, "Head", 0.02 * fr.L, fr.U))
    s.meta.update(crest=fr, fly=True, mid=0.03, wing=(S, W))
    return s


def build_ptero():
    return flyer(1.9, [(0.3, 0.1, 0.012, 0.03), (0.1, 0.17, 0.016, 0.05), (-0.15, 0.27, 0.014, 0.05), (-0.42, 0.36, 0.01, 0.035), (-0.62, 0.41, 0.006, 0.012)], 1.0)


def build_quetzal():
    return flyer(2.0, [(0.45, 0.06, 0.01, 0.02), (0.28, 0.13, 0.013, 0.05), (0.12, 0.17, 0.012, 0.045), (0.0, 0.17, 0.008, 0.015)], 1.35, neck=2.0, ratio=1.1)


# name -> (builder, length in studs)
ALL = dict(
    Compy=(build_compy, 5.5), Raptor=(build_raptor, 10), Gallimimus=(build_galli, 12.5), Protoceratops=(build_proto, 8.5), Parasaur=(build_para, 17), Pachy=(build_pachy, 11.5),
    Stego=(build_stego, 16.5), Dilo=(build_dilo, 14), Ptero=(build_ptero, 5.6), Trike=(build_trike, 17), Ankylo=(build_ankylo, 15.5), Quetzal=(build_quetzal, 9.5), Carno=(build_carno, 18.5),
    Spino=(build_spino, 26), Rex=(build_rex, 24), Brachio=(build_brachio, 25), Cyber=(build_cyber, 15), RainbowRex=(build_rex, 24), Therizino=(build_thero, 15), MagmaTrike=(build_magma, 21),
    FrostRex=(build_frost, 24), HydraRex=(build_hydra, 28), MegaRex=(build_mega, 76),
)
