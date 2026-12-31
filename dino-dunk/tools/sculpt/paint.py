"""Skin: pigment pattern, scales, wrinkles, mouth, eyes, claws. Colours are sRGB 0..1."""
from core import *

rgb = lambda r, g, b: V(r, g, b) / 255
mix = lambda a, b, t: a + (b - a) * np.asarray(t)[..., None]

IVORY, KERATIN = rgb(226, 212, 178), rgb(46, 40, 36)
# back, side, belly, marking colour, marking style, eye, plus optional extras
SKINS = dict(
    Compy=dict(back=(74, 96, 48), side=(128, 142, 78), belly=(216, 208, 162), mark=(42, 56, 32), style="stripes", freq=26, eye=(232, 170, 40)),
    Raptor=dict(back=(56, 74, 84), side=(112, 128, 126), belly=(208, 200, 180), mark=(26, 32, 40), style="tiger", freq=17, eye=(240, 190, 40), face=(152, 76, 44)),
    Gallimimus=dict(back=(150, 104, 62), side=(194, 150, 100), belly=(236, 220, 188), mark=(92, 56, 34), style="spots", freq=9, eye=(190, 110, 40), horn=(120, 98, 70)),
    Protoceratops=dict(back=(142, 88, 62), side=(184, 130, 94), belly=(226, 200, 164), mark=(98, 52, 38), style="blotch", freq=4, eye=(210, 130, 40), face=(200, 96, 62), horn=(176, 156, 124)),
    Parasaur=dict(back=(52, 88, 78), side=(104, 138, 112), belly=(214, 212, 172), mark=(28, 52, 50), style="bands", freq=9, eye=(200, 140, 50), crest=(188, 74, 52), horn=(120, 110, 90)),
    Pachy=dict(back=(92, 72, 96), side=(136, 114, 126), belly=(214, 196, 186), mark=(56, 42, 62), style="spots", freq=8, eye=(220, 120, 40), crest=(196, 150, 98), horn=(150, 128, 100)),
    Stego=dict(back=(88, 96, 52), side=(130, 132, 80), belly=(204, 192, 142), mark=(56, 62, 36), style="blotch", freq=3.5, eye=(180, 120, 40), wide=((92, 84, 56), (196, 96, 48)), horn=(206, 190, 150)),
    Dilo=dict(back=(58, 74, 52), side=(100, 112, 78), belly=(200, 194, 144), mark=(30, 40, 30), style="spots", freq=7, eye=(236, 196, 50), crest=(204, 88, 50)),
    Ptero=dict(back=(110, 62, 44), side=(168, 110, 76), belly=(226, 200, 164), mark=(70, 38, 30), style="bands", freq=9, eye=(236, 180, 50), crest=(214, 92, 44), horn=(196, 160, 96), wide=((150, 92, 66), (92, 52, 42)), smooth=1),
    Trike=dict(back=(86, 88, 84), side=(124, 120, 108), belly=(190, 178, 152), mark=(54, 56, 58), style="blotch", freq=3, eye=(190, 130, 50), crest=(168, 92, 62), horn=(198, 182, 146)),
    Ankylo=dict(back=(120, 96, 64), side=(152, 126, 88), belly=(206, 188, 146), mark=(82, 62, 42), style="blotch", freq=4, eye=(200, 140, 50), horn=(172, 150, 110)),
    Quetzal=dict(back=(70, 72, 92), side=(134, 128, 136), belly=(224, 214, 204), mark=(38, 40, 58), style="bands", freq=8, eye=(236, 170, 50), crest=(196, 70, 58), horn=(208, 180, 128), wide=((112, 100, 116), (62, 56, 78)), smooth=1),
    Carno=dict(back=(118, 44, 34), side=(158, 78, 56), belly=(214, 180, 142), mark=(62, 24, 24), style="tiger", freq=11, eye=(240, 190, 50), horn=(86, 74, 64)),
    Spino=dict(back=(62, 78, 74), side=(108, 120, 102), belly=(206, 196, 150), mark=(34, 44, 46), style="bands", freq=7, eye=(236, 200, 60), wide=((78, 84, 76), (188, 78, 42)), face=(120, 92, 66)),
    Rex=dict(back=(74, 62, 42), side=(118, 100, 68), belly=(196, 176, 132), mark=(44, 36, 28), style="tiger", freq=8, eye=(236, 170, 40), face=(96, 70, 48)),
    Brachio=dict(back=(96, 104, 104), side=(134, 138, 130), belly=(196, 192, 172), mark=(66, 74, 80), style="giraffe", freq=5, eye=(170, 110, 50), crest=(150, 112, 92)),
    Cyber=dict(back=(16, 18, 22), side=(34, 38, 46), belly=(74, 82, 92), mark=(24, 196, 220), style="veins", freq=5, eye=(40, 240, 255), horn=(30, 170, 200), claw=(120, 140, 150)),
    RainbowRex=dict(back=(80, 60, 150), side=(60, 150, 150), belly=(224, 210, 190), mark=(30, 30, 60), style="iris", freq=8, eye=(255, 210, 80)),
    Therizino=dict(back=(56, 92, 100), side=(110, 138, 134), belly=(222, 214, 190), mark=(30, 54, 66), style="stripes", freq=13, eye=(220, 140, 50), claw=(196, 178, 138), horn=(150, 130, 96)),
    MagmaTrike=dict(back=(30, 27, 27), side=(46, 40, 38), belly=(80, 56, 44), mark=(255, 116, 24), style="cracks", freq=5, eye=(255, 190, 40), horn=(58, 46, 42), crest=(74, 40, 30)),
    FrostRex=dict(back=(132, 160, 178), side=(176, 196, 206), belly=(232, 238, 240), mark=(74, 108, 138), style="tiger", freq=8, eye=(120, 220, 255), horn=(196, 230, 244), face=(150, 176, 192)),
    HydraRex=dict(back=(20, 84, 92), side=(40, 128, 126), belly=(214, 190, 116), mark=(10, 42, 54), style="tiger", freq=9, eye=(255, 200, 40), horn=(214, 196, 150), face=(120, 56, 84)),
    MegaRex=dict(back=(38, 34, 38), side=(70, 60, 58), belly=(150, 122, 94), mark=(16, 14, 18), style="tiger", freq=8, eye=(255, 110, 30), horn=(120, 104, 84), face=(96, 38, 30)),
)


def cells(s, v, f, size, seed=1):
    """Evenly spread points over the skin; each one becomes a scale. size(points) = wanted spacing."""
    rng = np.random.default_rng(seed)
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2
    want = area / (size((a + b + c) / 3) ** 2 * 0.87)
    n = int(want.sum())

    def sample(m):
        t = rng.choice(len(f), m, p=want / want.sum())
        u = rng.random((m, 2))
        u = np.where((u.sum(1) > 1)[:, None], 1 - u, u)
        return a[t] + (b - a)[t] * u[:, :1] + (c - a)[t] * u[:, 1:]
    pts, cand = sample(n), sample(n * 14)
    for _ in range(5):
        own = cKDTree(pts).query(cand)[1]
        cnt = np.maximum(np.bincount(own, minlength=n), 1)[:, None]
        new = np.stack([np.bincount(own, cand[:, i], minlength=n) for i in range(3)], 1) / cnt
        pts = np.where(cnt > 1, new, pts)
    return pts


def skin(s, name, p, n, v, f):
    k = SKINS[name]
    C = {q: V(*k[q]) / 255 for q in ("back", "side", "belly", "mark", "eye")}
    heads = s.meta["heads"]
    H0 = heads[0]
    c = s.curve
    j = cKDTree(c[:, :2]).query(np.stack([p[:, 2], p[:, 1]], 1))[1]
    tz, ty = np.gradient(c[:, 0]), np.gradient(c[:, 1])
    ln = np.maximum(np.hypot(tz, ty), 1e-9)
    tz, ty = np.convolve(np.pad(tz / ln, 4, "edge"), np.ones(9) / 9, "valid"), np.convolve(np.pad(ty / ln, 4, "edge"), np.ones(9) / 9, "valid")
    if tz.mean() < 0:
        tz, ty = -tz, -ty
    # "up" for the skin follows the spine, so a tall neck has its dark side at the back
    rel = ((p[:, 1] - c[j, 1]) * tz[j] - (p[:, 2] - c[j, 0]) * ty[j]) / c[j, 3]
    top = n[:, 1] * tz[j] - n[:, 2] * ty[j]
    trunk = smooth(1.5, 1.05, np.abs(p[:, 0]) / c[j, 2]) * smooth(1.6, 1.1, np.abs(rel))
    N1, N2 = fbm(p * 3.1, 4), fbm(p * 11, 3)
    up = (rel * 0.65 + top * 0.4) * trunk + (n[:, 1] * 0.6 + 0.15) * (1 - trunk) + N1 * 0.22 + N2 * 0.06
    for h in heads:  # heads: dark on top, pale under the jaw
        for sd in (1, -1) if h["bone"] != "Head" else (1,):
            fr = h["fr"]
            ha, hb, hx = (p - fr.J) @ fr.F / fr.L, (p - fr.J) @ fr.U / fr.L, (p - fr.J) @ fr.X / fr.L
            on = smooth(-0.12, 0.1, ha) * smooth(0.95, 0.75, np.abs(hb + 0.0)) * smooth(0.6, 0.45, np.abs(hx)) * smooth(1.4, 1.2, ha)
            on = on * smooth(-0.32, -0.12, hb + ha * 0.3)
            up = lerp(up, (n @ fr.U) * 0.35 + hb * 1.9 + 0.12 + N1 * 0.16 + N2 * 0.06, on)
    col = mix(mix(np.tile(C["belly"], (len(p), 1)), C["side"], smooth(-0.6, -0.12, up)), C["back"], smooth(0.12, 0.62, up))
    col = col * (1 + 0.16 * N1 + 0.09 * N2)[:, None]
    warm = fbm(p * 1.3 + 40, 3)
    col = col * (1 + np.outer(warm, V(0.07, 0.0, -0.07)))
    # markings
    f_, st = k["freq"], k["style"]
    along = np.where(p[:, 1] > 1.45, p[:, 1] * 0.9 + p[:, 2] * 0.4, p[:, 2])
    fade = smooth(-0.35, 0.2, up)
    glow = np.zeros(len(p))
    if st in ("stripes", "tiger", "bands"):
        w = np.sin(along * f_ * 1.6 + fbm(p * V(2, 2.2, 2.6), 3) * (2.6 if st == "tiger" else 1.1) + rel * 0.6)
        thr = {"stripes": 0.25, "tiger": 0.35, "bands": -0.1}[st]
        m = smooth(thr, thr + 0.35, w - (1 - fade) * 0.9) * (0.8 if st != "bands" else 0.6)
        m = m * smooth(-0.9, 0.1, fbm(p * 5 + 9, 3) + 0.3)
    elif st == "spots":
        q = cells(s, v, f, lambda x: np.full(len(x), 1.05 / f_), 5)
        d = cKDTree(q).query(p)[0] * f_
        m = smooth(0.42, 0.24, d + N2 * 0.12) * fade * 0.8
    elif st == "giraffe":
        q = cells(s, v, f, lambda x: np.full(len(x), 1.0 / f_), 5)
        d = cKDTree(q).query(p, 2)[0]
        m = smooth(0.05, 0.16, (d[:, 1] - d[:, 0]) * f_ + N2 * 0.05) * fade * 0.55
    elif st == "blotch":
        m = smooth(0.08, 0.42, fbm(p * f_ + 3, 4)) * fade * 0.65
    elif st in ("veins", "cracks"):
        q = cells(s, v, f, lambda x: np.full(len(x), 1.0 / f_), 5)
        d = cKDTree(q).query(p + 0.03 * np.stack([N2, N1, N2], 1), 2)[0]
        e = (d[:, 1] - d[:, 0]) * f_
        m = smooth(0.12, 0.03, e) * smooth(-0.3, 0.25, fbm(p * 2.2 + 5, 2) + (up if st == "veins" else 0.12))
        halo = smooth(0.4, 0.0, e) * 0.35 * (m > 0)
        col = mix(col, C["mark"] * V(1, 0.45, 0.3) if st == "cracks" else C["mark"] * 0.5, halo)
        glow = m
    elif st == "iris":  # oil-slick shimmer, like a beetle or a hummingbird
        import colorsys
        hue = (along * 0.42 + rel * 0.13 + N1 * 0.09) % 1
        t = np.array([colorsys.hsv_to_rgb(h, 0.62, 0.7) for h in np.linspace(0, 1, 256)])
        col = mix(col, t[(hue * 255).astype(int)], smooth(-0.45, 0.05, up) * 0.8)
        m = smooth(0.35, 0.7, np.sin(along * 13 + N1 * 3)) * fade * 0.6
    col = mix(col, C["mark"], m)
    # limbs get darker and dustier towards the ground
    low = smooth(0.34, 0.02, p[:, 1]) * (0 if s.meta.get("fly") else 1)
    col = mix(col, col * 0.62 + rgb(96, 78, 56) * 0.18, low * 0.8)

    # scales
    L = H0["fr"].L
    near_head = np.zeros(len(p))
    head_c = [h["fr"].at(0.45, 0.05) for h in heads]

    def spacing(x):
        d = np.min([np.linalg.norm(x - q, axis=1) - 0.6 * L for q in head_c], 0)
        body = 0.0275 + 0.009 * smooth(0.9, 1.25, x[:, 1]) - 0.008 * smooth(0.3, 0.05, x[:, 1])
        return lerp(0.0185 * (L / 0.6) ** 0.5, body, smooth(-0.05, 0.25, d)) * k.get("scale", 1)
    pts = cells(s, v, f, spacing)
    d, own = cKDTree(pts).query(p, 2)
    sp = spacing(p)
    crack = np.clip((d[:, 1] - d[:, 0]) / (sp * 0.42), 0, 1)
    dome = 1 - np.clip(d[:, 0] / (sp * 0.75), 0, 1) ** 2
    sc = crack ** 0.6 * (0.7 + 0.3 * dome)
    rnd = np.random.default_rng(3).random((len(pts), 2))
    big = (rnd[own[:, 0], 1] > 0.93) * smooth(-0.1, 0.5, up) * dome  # scattered larger bumps
    # wrinkles gather at the neck and joints
    wr = np.zeros(len(p))
    joints = [q for l in s.meta.get("legs", []) for q in l["joints"][:3]] + [V(0.1, c[np.argmin(abs(c[:, 0] - s.bones["Neck"]["pivot"][2])), 1], s.bones["Neck"]["pivot"][2])]
    for q in joints:
        wr = np.maximum(wr, np.exp(-(np.linalg.norm(p - q, axis=1) / 0.16) ** 2))
    fold = 1 - np.abs(np.sin((p[:, 1] * 0.75 + p[:, 2] * 0.65) * 62 + fbm(p * 6, 3) * 4))
    wr = wr * smooth(0.72, 1, fold)
    soft = 0.55 if k.get("smooth") else 1
    height = 0.5 + 0.3 * (sc - 0.6) * soft + 0.16 * big - 0.3 * wr + 0.05 * N2
    tone = 0.95 + 0.14 * (rnd[own[:, 0], 0] - 0.5)
    col = col * (tone * lerp(1, lerp(0.68, 1.05, sc), 0.75 * soft))[:, None] * (1 - 0.35 * wr)[:, None]
    col = col * (1 + 0.12 * big)[:, None]

    # head details: gums, tongue, lips, beak, crest, eye rings
    rough = np.zeros(len(p))
    for h in heads:
        for sd in (1, -1) if h["bone"] != "Head" else (1,):
            fr, jf = h["fr"], h["jf"]
            la = lambda g: ((p - g.J) @ g.F / g.L, (p - g.J) @ g.U / g.L, (p - g.J) @ g.X / g.L)
            a, b, x = la(fr)
            aj, bj, _ = la(jf)
            inh = smooth(-0.15, 0.1, a) * (np.abs(b) < 0.75) * (np.abs(x) < 0.5) * (a < 1.15)
            if "face" in k:
                col = mix(col, V(*k["face"]) / 255 * (0.8 + 0.35 * sc)[:, None] * (1 + 0.2 * N2)[:, None], inh * smooth(0.0, 0.5, a) * 0.6 * smooth(-0.1, 0.1, b))
            if "beak" in h:
                bk = np.maximum(smooth(h["beak"] - 0.03, h["beak"] + 0.05, a) * (b > -0.02), smooth(h["beak"] - 0.05, h["beak"] + 0.05, aj) * (bj < 0.02)) * (inh > 0.5) * (np.abs(x) < 0.3)
                hc = V(*k.get("horn", (110, 96, 74))) / 255
                streak = noise(np.stack([x * 40, b * 30, a * 5], 1))
                col = mix(col, hc * (0.82 + 0.16 * streak + 0.25 * np.clip(a - h["beak"], 0, 1))[:, None], bk)
                height = lerp(height, 0.55 + 0.05 * streak, bk)
            roof = smooth(0.4, 0.8, -(n @ fr.U)) * smooth(0.035, 0.012, np.abs(b)) * (a > 0.1) * inh
            floor = smooth(0.3, 0.75, n @ jf.U) * smooth(-0.06, -0.02, bj) * smooth(0.07, 0.03, bj) * (aj > 0.12) * inh
            inner = np.maximum(roof, floor)
            col = mix(col, mix(np.tile(rgb(150, 72, 72), (len(p), 1)), rgb(92, 34, 40), smooth(0.6, 0.2, a)) * (1 + 0.15 * N2)[:, None], inner)
            height = lerp(height, 0.5 + 0.03 * N2, inner)
            for e in s.meta["eyes"]:
                r = np.linalg.norm(p - e, axis=1) / L
                col = mix(col, col * 0.55, smooth(0.1, 0.045, r))
            ao_mouth = smooth(0.05, 0.0, np.abs(b)) * (a > 0.2) * inh * (1 - inner)
            col = col * (1 - 0.25 * ao_mouth)[:, None]
    if "crest" in s.meta and "crest" in k:
        a, b = (p - s.meta["crest"].J) @ s.meta["crest"].F / s.meta["crest"].L, (p - s.meta["crest"].J) @ s.meta["crest"].U / s.meta["crest"].L
        base = {"Parasaur": 0.24, "Dilo": 0.27, "Ptero": 0.15, "Quetzal": 0.16}.get(name, 0.3)
        m = smooth(base, base + 0.1, b) * (a < 0.9)
        band = 0.75 + 0.25 * np.sin(a * 16 + N1 * 2)
        col = mix(col, V(*k["crest"]) / 255 * (band * (0.75 + 0.3 * sc))[:, None], m * 0.88)
    if "dome" in s.meta:
        fr = s.meta["dome"]
        r = (((p - fr.at(0.17, 0.32)) @ fr.F / fr.L / 0.25) ** 2 + ((p - fr.at(0.17, 0.32)) @ fr.U / fr.L / 0.21) ** 2 + (p[:, 0] / fr.L / 0.2) ** 2) ** 0.5
        m = smooth(1.12, 0.98, r) * smooth(0.2, 0.3, (p - fr.J) @ fr.U / fr.L)
        col = mix(col, V(*k["crest"]) / 255 * (0.9 + 0.2 * N2)[:, None], m)
        height = lerp(height, 0.55 + 0.08 * N2, m)
    if "frill" in s.meta and "crest" in k:
        q, F, U, size = s.meta["frill"]
        d = p - q
        r = ((d @ F / 0.73) ** 2 + (d[:, 0] / 0.82) ** 2) ** 0.5 / size
        m = smooth(0.32, 0.55, r) * smooth(1.1, 0.95, r) * (np.abs(d @ U) < 0.12) * (d @ F > -0.12 * size)
        ring = 0.55 + 0.45 * np.sin(r * 16 + N1 * 3)
        col = mix(col, V(*k["crest"]) / 255 * (0.78 + 0.28 * sc)[:, None], m * ring * 0.8)
    # shadows in the creases
    ao = np.zeros(len(p))
    for r in (0.03, 0.08, 0.18):
        ao += np.clip(s.field(p + n * r) / r, 0, 1) / 3
    col = col * lerp(0.42, 1.04, smooth(0.15, 0.95, ao))[:, None]
    if glow.any():
        col = mix(col, C["mark"], glow * 0.95)
    return np.clip(col, 0, 1), np.clip(height, 0, 1)


def chart(name, kind, u, w):
    """Shared little textures. u, w in 0..1 (u along the part, w around/up it)."""
    k = SKINS[name]
    p = np.stack([u * 6, w * 6, np.full_like(u, 3.3)], 1)
    N1, N2 = fbm(p, 4), fbm(p * 5, 3)
    if kind == "eye":
        x, y = (u - 0.5) * 2, (0.5 - w) * 2
        r = np.hypot(x, y)
        a = np.arctan2(y, x)
        iris = V(*k["eye"]) / 255
        fib = 0.82 + 0.28 * noise(np.stack([np.cos(a) * 9, np.sin(a) * 9, r * 5], 1))
        col = mix(np.tile(rgb(58, 44, 34), (len(u), 1)), iris * fib[:, None] * lerp(1.12, 0.6, smooth(0.12, 0.42, r))[:, None], smooth(0.47, 0.42, r))
        slit = np.hypot(x / 0.1, y / 0.36) if name not in ("Trike", "Protoceratops", "Stego", "Ankylo", "Brachio", "Parasaur", "Gallimimus", "Pachy", "Therizino", "MagmaTrike") else r / 0.2
        col = mix(col, rgb(6, 5, 6), smooth(1.12, 0.92, slit))
        col = mix(col, rgb(255, 255, 250), smooth(0.11, 0.06, np.hypot(x + 0.17, y - 0.2)))
        return col, np.full(len(u), 0.5)
    if kind == "lid":
        base = V(*k.get("face", k["back"])) / 255
        ridge = 0.5 + 0.5 * np.sin(np.hypot(u - 0.5, w - 0.5) * 70)
        return np.clip(np.tile(base * 0.72, (len(u), 1)) * (0.85 + 0.2 * ridge + 0.1 * N1)[:, None], 0, 1), 0.45 + 0.15 * ridge
    streak = noise(np.stack([u * 3, np.cos(w * 6.283) * 5, np.sin(w * 6.283) * 5], 1))
    if kind == "tooth":
        col = mix(np.tile(rgb(150, 118, 76), (len(u), 1)), IVORY, smooth(0.0, 0.45, u + 0.15 * streak))
        return np.clip(col * (0.95 + 0.1 * streak)[:, None], 0, 1), 0.5 + 0.05 * streak
    if kind in ("claw", "horn"):
        c0 = V(*k.get(kind, (52, 45, 40) if kind == "claw" else (190, 172, 136))) / 255
        tip = c0 * 0.55 if c0.mean() > 0.4 else c0 * 1.7
        ring = np.sin(u * 46 + streak * 2) * smooth(0.6, 0.1, u)
        col = mix(np.tile(c0 * 0.8, (len(u), 1)), c0, smooth(0, 0.3, u))
        col = mix(col, tip, smooth(0.62, 1.0, u))
        if k["style"] == "cracks" and kind == "horn":
            col = mix(col, V(*k["mark"]) / 255, smooth(0.35, 0.0, u + 0.2 * N1))
        return np.clip(col * (1 + 0.12 * streak + 0.07 * ring)[:, None], 0, 1), np.clip(0.5 + 0.12 * ring + 0.12 * streak, 0, 1)
    # wide: plates, sails, wing skin
    c0, c1 = [V(*q) / 255 for q in k.get("wide", ((110, 96, 70), (180, 100, 60)))]
    if name == "Stego":
        r = np.hypot((u - 0.5) * 1.3, w - 0.35)
        vein = np.abs(noise(np.stack([u * 9 + N1, w * 5, u * 0 + 1], 1)))
        col = mix(np.tile(c1, (len(u), 1)), c0, smooth(0.15, 0.55, r + 0.12 * N1))
        col = mix(col, c0 * 0.5, smooth(0.08, 0.0, vein) * 0.6)
        return np.clip(col * (0.95 + 0.18 * N2)[:, None], 0, 1), np.clip(0.5 + 0.8 * np.minimum(vein, 0.3) - 0.1 + 0.1 * N2, 0, 1)
    if name == "Spino":
        rib = np.cos(u * 2 * np.pi * 14.5)
        col = mix(np.tile(c0, (len(u), 1)), c1, smooth(0.25, 0.85, w + 0.22 * N1) * (0.62 + 0.38 * smooth(-0.2, 0.7, np.sin(u * 40 + N1 * 3))))
        col = mix(col, c0 * 0.45, smooth(0.86, 1.0, w))
        return np.clip(col * (0.92 + 0.14 * rib + 0.14 * N2)[:, None], 0, 1), np.clip(0.5 + 0.22 * rib + 0.1 * N2, 0, 1)
    fibre = np.sin(w * 95 + N1 * 5 + u * 14)  # wing membrane: stiffening fibres and blood vessels
    vein = np.abs(noise(np.stack([u * 14 + N1, w * 4 + N1, u * 0 + 1], 1)))
    col = mix(np.tile(c0, (len(u), 1)), c1, smooth(0.45, 1.05, w + 0.3 * N1))
    col = mix(col, c1 * 0.8, smooth(0.07, 0.0, vein) * 0.55)
    col = mix(col, c1 * 0.7, smooth(0.12, 0.0, w) * 0.6)
    return np.clip(col * (0.96 + 0.05 * fibre + 0.14 * N2)[:, None], 0, 1), np.clip(0.5 + 0.12 * fibre + 0.5 * np.minimum(vein, 0.2) - 0.05, 0, 1)
