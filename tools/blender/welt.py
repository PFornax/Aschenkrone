#!/usr/bin/env python3
"""Baut alle Weltmodelle nach assets/models/world.glb.

Flora je Biom, Mühle und Hof-Requisiten der Hundert-Tage-Felder, Trümmer für den "Riss".
Materialnamen beginnen mit "x_" und werden in scripts/world/flora.gd aufgelöst.
Aufruf: python3 tools/blender/welt.py
"""
import math, os, random, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from netz import Netz, v, norm, rot, euler, export

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "world.glb")
TAU = math.tau
UP = v(0, 1, 0)
ALL = []


def neu(name):
    n = Netz(name)
    ALL.append(n)
    return n


def around(a):
    return v(math.sin(a), 0, math.cos(a))


def perp(d):
    u = np.cross(d, v(0, 0, 1) if abs(d[2]) < 0.9 else v(1, 0, 0))
    return norm(u)


# ================================================================ Bausteine

def limb(m, p, d, length, r0, mat, depth, R, sides=6, bend=0.35, grav=0.0, kids=(2, 3), leaves=None, wind=0.0):
    """Ast mit Verzweigungen. grav > 0 zieht nach oben, < 0 lässt hängen. leaves(m, punkt, richtung) an den Spitzen."""
    segs = max(2, int(length / 0.55))
    pts, rad = [np.asarray(p, float)], [r0]
    dd = norm(d)
    for i in range(segs):
        dd = norm(dd + v(R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1)) * bend / segs * 2.2 + UP * grav / segs)
        pts.append(pts[-1] + dd * length / segs)
        rad.append(max(0.012, r0 * (1 - (i + 1) / segs * (0.55 if depth > 0 else 0.85))))
    m.tube(pts, rad, mat, sides=sides, vs=0.45, us=max(1, round(r0 * 5)), col=lambda t: (wind * t, 0.9, 0), ridge=0.12 if r0 > 0.12 else 0.0, cap=True)
    if depth <= 0:
        if leaves:
            leaves(m, pts[-1], dd)
        return
    n = R.randint(*kids)
    for k in range(n):
        i = R.randint(max(1, segs // 3), segs) if k else segs
        base = pts[i]
        side = norm(rot(dd, R.uniform(0, TAU) + k * TAU / n) @ perp(dd))
        nd = norm(dd * R.uniform(0.35, 0.8) + side * R.uniform(0.7, 1.1))
        limb(m, base, nd, length * R.uniform(0.55, 0.75), rad[i] * R.uniform(0.62, 0.78), mat, depth - 1, R,
             max(3, sides - 1), bend * 1.2, grav, kids, leaves, wind + 0.12)


def roots(m, r, mat, n, R, length=2.4):
    for k in range(n):
        a = k * TAU / n + R.uniform(-0.3, 0.3)
        d = around(a)
        pts = [d * r * 0.3 + v(0, r * 1.5, 0), d * r * 1.15 + v(0, r * 0.45, 0), d * r * length * 0.75 + v(0, r * 0.12, 0), d * r * length + v(0, -0.12, 0)]
        m.tube(pts, [r * 0.55, r * 0.38, r * 0.2, r * 0.05], mat, sides=6, vs=0.4)


def stem(h, lean, R, segs=6, wobble=0.15):
    pts = [v(0, -0.15, 0)]
    off = v(0, 0, 0)
    for i in range(1, segs + 1):
        t = i / segs
        off = off + v(R.uniform(-1, 1), 0, R.uniform(-1, 1)) * wobble
        pts.append(off + v(lean * t * t * h, h * t, 0))
    return pts


# ================================================================ Bäume

def dead_tree(name, seed, h, r, mat, lean=0.05, depth=2, broken=False, nest=0):
    m = neu(name)
    R = random.Random(seed)
    pts = stem(h, R.uniform(-lean, lean), R)
    n = len(pts) - 1
    rad = [r * (1.55 if i == 0 else 1.0 - i / n * (0.35 if broken else 0.72)) for i in range(n + 1)]
    m.tube(pts, rad, mat, sides=9, vs=0.4, us=3, ridge=0.16, cap=True)
    roots(m, r, mat, 5, R)
    if broken:
        top = pts[-1]
        for k in range(5):
            d = around(k * TAU / 5 + R.random())
            m.tube([top + d * rad[-1] * 0.6 - v(0, 0.1, 0), top + d * rad[-1] * 0.45 + v(0, R.uniform(0.35, 1.1), 0)], [rad[-1] * 0.38, 0.015], mat, sides=4)
    for k in range(R.randint(4, 6)):
        t = 0.42 + 0.58 * (k + R.random()) / 6
        i = min(n - 1, int(t * n))
        p = pts[i] + (pts[i + 1] - pts[i]) * (t * n - i)
        d = norm(around(k * 2.4 + R.random()) + v(0, R.uniform(0.25, 1.0), 0))
        limb(m, p, d, h * R.uniform(0.24, 0.42), rad[i] * 0.55, mat, depth - 1, R, bend=0.55, grav=0.25)
    if not broken:
        limb(m, pts[-1], UP, h * 0.28, rad[-1], mat, depth - 1, R, bend=0.5, grav=0.3)
    return m


def conifer(name, seed, h, leaf_mat, bark="x_rinde", lean=0.0, wind_dir=None, spread=0.34, snow=0.0, bare=0.18, whorls=11):
    """Nadelbaum aus Kartenquirlen. wind_dir: Windflüchter (Zweige zeigen nach Lee)."""
    m = neu(name)
    R = random.Random(seed)
    pts = stem(h, lean, R, 7, 0.04 if wind_dir is None else 0.1)
    n = len(pts) - 1
    rad = [h * 0.035 * (1.4 if i == 0 else 1.0 - i / n * 0.88) for i in range(n + 1)]
    m.tube(pts, rad, bark, sides=7, vs=0.5, us=2, ridge=0.1)
    roots(m, rad[1], bark, 4, R, 2.8)

    def at(t):
        i = min(n - 1, int(t * n))
        return pts[i] + (pts[i + 1] - pts[i]) * (t * n - i)
    for w in range(whorls):
        t = bare + (1 - bare) * w / whorls
        base = at(t)
        L = h * spread * (1.0 - (t - bare) / (1 - bare)) ** 0.75 + h * 0.07
        cnt = 6 if wind_dir is None else 5
        a0 = R.random() * TAU
        for k in range(cnt):
            a = a0 + k * TAU / cnt + R.uniform(-0.25, 0.25)
            d = around(a)
            if wind_dir is not None:
                d = norm(d * 0.45 + wind_dir * (1.0 + 0.3 * t))
            d = norm(d + v(0, R.uniform(-0.12, 0.2), 0))
            l = L * R.uniform(0.75, 1.15)
            ctr = base.copy()
            roll = rot(d, R.uniform(-0.75, 0.75))
            m.card(base + v(0, R.uniform(-0.12, 0.12), 0), d, roll @ norm(np.cross(UP, d)), l, l * 0.92, "nadel", leaf_mat,
                   droop=0.45 - 0.3 * t, seg=2, fold=0.22, sway=(0.05, 0.6), snow=snow * R.uniform(0.6, 1.0),
                   n=lambda q, c=ctr: norm(norm(q - c) * 0.55 + UP))
    # Kern: gekreuzte Karten geben dem Baum von jeder Seite eine volle Silhouette
    for k in range(4):
        a = k * TAU / 4 + 0.4
        for t0, hh in ((bare, 0.5), (bare + 0.3, 0.42)):
            hh = min(hh, 1.02 - t0)
            m.card(at(t0) + around(a) * h * 0.02, norm(UP + around(a) * 0.04), around(a), h * hh, h * spread * (1.25 if t0 == bare else 0.85), "nadel", leaf_mat,
                   seg=3, sway=(0.0, 0.45), snow=snow * 0.6, n=lambda q: norm(v(q[0], 0.8, q[2])))
    for k in range(3):
        a = k * TAU / 3
        m.card(at(0.9), norm(UP + around(a) * 0.18), around(a + TAU / 4), h * 0.2, h * 0.13, "nadel", leaf_mat, sway=(0.1, 0.8), snow=snow)
    return m


def latsche(name, seed, size, leaf_mat, snow=0.0):
    """Gedrungene Bergkiefer: verdrehte Äste dicht über dem Boden"""
    m = neu(name)
    R = random.Random(seed)

    def tips(mm, p, d):
        for k in range(4):
            dd = norm(d * 0.5 + v(R.uniform(-1, 1), R.uniform(0.3, 1.2), R.uniform(-1, 1)))
            c = p.copy()
            mm.card(p - dd * 0.15, dd, perp(dd), size * R.uniform(0.5, 0.7), size * 0.48, "nadel", leaf_mat,
                    seg=2, fold=0.2, sway=(0.1, 0.7), snow=snow, n=lambda q, c=c: norm(norm(q - c) * 0.6 + UP))
    for k in range(5):
        d = norm(around(k * TAU / 5 + R.random()) + v(0, R.uniform(0.35, 0.9), 0))
        limb(m, v(0, -0.05, 0), d, size * R.uniform(0.8, 1.2), 0.09 * size, "x_rinde", 1, R, sides=5, bend=0.7, grav=0.35, kids=(2, 2), leaves=tips)
    return m


def laubbaum(name, seed, h, r, leaf_mat, bark="x_rinde", leaf="laub", snow=0.0, hang=False, lsize=1.0):
    m = neu(name)
    R = random.Random(seed)
    pts = stem(h * 0.55, R.uniform(-0.1, 0.1), R, 5, 0.12)
    m.tube(pts, [r * 1.5, r, r * 0.9, r * 0.82, r * 0.72, r * 0.62], bark, sides=8, vs=0.4, us=3, ridge=0.14)
    roots(m, r, bark, 5, R)

    def crown(mm, p, d):
        for k in range(5):
            dd = norm(v(R.uniform(-1, 1), R.uniform(-0.2, 1), R.uniform(-1, 1)) + d * 0.6)
            c = p - v(0, 0.3, 0)
            mm.card(p - dd * 0.25, dd, perp(dd), h * 0.17 * lsize * R.uniform(0.8, 1.2), h * 0.16 * lsize, leaf, leaf_mat,
                    seg=2, fold=0.18, droop=0.3, sway=(0.25, 1.0), snow=snow, n=lambda q, c=c: norm(norm(q - c) + UP * 0.6))
        if hang:
            for k in range(2):
                q = p + v(R.uniform(-0.4, 0.4), 0, R.uniform(-0.4, 0.4))
                mm.card(q, v(R.uniform(-0.1, 0.1), -1, R.uniform(-0.1, 0.1)), around(R.random() * TAU), h * R.uniform(0.18, 0.3), h * 0.12, "moos", "x_bl_moos",
                        seg=3, sway=(0.0, 1.0), n=lambda q: UP)
    for k in range(5):
        d = norm(around(k * TAU / 5 + R.random() * 0.5) + v(0, R.uniform(0.5, 1.3), 0))
        limb(m, pts[-1 - (k % 2)], d, h * R.uniform(0.3, 0.42), r * 0.55, bark, 1, R, bend=0.5, grav=0.2, kids=(2, 3), leaves=crown)
    return m


def riesenstamm(name, seed, hanging=10, canopy=True):
    """Urwaldriese: Radius 1, Höhe 10. Wird mit (r, h/10, r) skaliert."""
    m = neu(name)
    R = random.Random(seed)
    ys = [-0.4, 0.25, 0.9, 2.2, 4.0, 5.8, 7.6, 10.2]
    rr = [1.75, 1.35, 1.08, 0.94, 0.86, 0.8, 0.72, 0.55]
    pts = [v(R.uniform(-0.12, 0.12) * (i > 2), y, R.uniform(-0.12, 0.12) * (i > 2)) for i, y in enumerate(ys)]
    m.tube(pts, rr, "x_rinde_moos", sides=11, vs=0.3, us=5, ridge=0.17, cap=True)
    for k in range(6):
        a = k * TAU / 6 + R.uniform(-0.3, 0.3)
        d = around(a)
        m.tube([d * 0.5 + v(0, R.uniform(1.6, 2.4), 0), d * 1.15 + v(0, 0.7, 0), d * 2.0 + v(0, 0.2, 0), d * R.uniform(2.7, 3.4) + v(0, -0.2, 0)],
               [0.42, 0.36, 0.22, 0.07], "x_rinde_moos", sides=7, vs=0.3, ridge=0.1)

    def crown(mm, p, d):
        for k in range(4):
            dd = norm(v(R.uniform(-1, 1), R.uniform(-0.25, 0.6), R.uniform(-1, 1)) + d * 0.5)
            c = p.copy()
            mm.card(p - dd * 0.4, dd, perp(dd), R.uniform(1.7, 2.5), 1.9, "laub", "x_bl_laub_wald", seg=2, fold=0.18, droop=0.5,
                    sway=(0.2, 0.7), n=lambda q, c=c: norm(norm(q - c) + UP * 0.8))
    for k in range(5):
        a = k * TAU / 5 + R.random()
        y = R.uniform(5.6, 9.6)
        d = norm(around(a) + v(0, R.uniform(0.15, 0.7), 0))
        limb(m, around(a) * 0.4 + v(0, y, 0), d, R.uniform(2.4, 3.6), 0.3, "x_rinde_moos", 1, R, sides=5, bend=0.5, grav=0.1, kids=(2, 2), leaves=crown if canopy else None)
    for k in range(hanging):
        a = R.random() * TAU
        rad = R.uniform(0.9, 2.6)
        p = around(a) * rad + v(0, R.uniform(4.6, 8.4), 0)
        m.card(p, v(R.uniform(-0.1, 0.1), -1, R.uniform(-0.1, 0.1)), around(a + TAU / 4), R.uniform(1.0, 2.4), R.uniform(0.6, 1.0), "moos", "x_bl_moos",
               seg=3, sway=(0.0, 0.5), n=lambda q: norm(v(q[0], 1.5, q[2])))
    # Baumpilze am Stamm
    for k in range(5):
        a = R.uniform(0, TAU)
        y = R.uniform(0.8, 3.4)
        m.blob(around(a) * 0.98 + v(0, y, 0), (0.28, 0.07, 0.28), "x_pilzholz", res=3, amp=0.2, seed=k)


# ================================================================ Büsche, Gras, Kraut

def busch(name, seed, w, h, cell, mat, snow=0.0, cards=16, twigs=True):
    m = neu(name)
    R = random.Random(seed)
    ctr = v(0, h * 0.25, 0)
    if twigs:
        for k in range(6):
            d = norm(around(k * TAU / 6 + R.random()) * 0.7 + UP * R.uniform(0.5, 1.2))
            m.tube([v(0, -0.05, 0), d * h * 0.35 + v(R.uniform(-.08, .08), 0, R.uniform(-.08, .08)), d * h * 0.66], [0.035, 0.022, 0.006], "x_rinde", sides=4)
    for k in range(cards):
        a = k * 2.399 + R.uniform(-0.3, 0.3)
        up = R.uniform(0.25, 1.5) if k > 3 else 2.5
        d = norm(around(a) + UP * up)
        base = around(a) * w * R.uniform(0.02, 0.2) + v(0, h * R.uniform(0.02, 0.25), 0)
        m.card(base, d, norm(np.cross(UP, around(a))), h * R.uniform(0.62, 0.92), w * R.uniform(0.55, 0.75), cell, mat, seg=2, fold=0.14,
               droop=R.uniform(0.1, 0.55), sway=(0.1, 1.0), snow=snow, n=lambda q: norm(norm(q - ctr) + UP * 0.5), flip=R.random() < 0.5)
    return m


def buschel(name, seed, r, h, w, cell, mat, n=5, lean=0.45, snow=0.0, count=1, spread=0.0):
    m = neu(name)
    m.R = random.Random(seed)
    for c in range(count):
        o = (m.R.uniform(-spread, spread), 0, m.R.uniform(-spread, spread))
        m.tuft(r, h, w, cell, mat, n=n, lean=lean, snow=snow, c=o)
    return m


def farn(name, seed, size, mat, n=9):
    m = neu(name)
    R = random.Random(seed)
    for k in range(n):
        a = k * TAU / n + R.uniform(-0.25, 0.25)
        inner = k % 3 == 0
        d = norm(around(a) + UP * (R.uniform(1.6, 2.2) if inner else R.uniform(0.75, 1.15)))
        l = size * R.uniform(0.85, 1.2) * (0.8 if inner else 1.0)
        m.card(v(0, 0.02, 0) + around(a) * 0.05, d, norm(np.cross(UP, around(a))), l * 1.15, l * 0.55, "farn", mat, seg=4, fold=0.1,
               droop=0.9 if inner else 1.35, sway=(0.0, 0.8), n=lambda q: norm(v(q[0] * 0.4, 1, q[2] * 0.4)))
    return m


def eisblume(name, seed, n, size, glow="x_glut_eis"):
    m = neu(name)
    R = random.Random(seed)
    for k in range(n):
        a = R.random() * TAU
        base = around(a) * R.uniform(0, 0.28) * (k > 0)
        top = base + around(a) * R.uniform(0, 0.14) + v(0, size * R.uniform(0.55, 1.0), 0)
        m.tube([base, (base + top) / 2 + v(R.uniform(-.03, .03), 0, R.uniform(-.03, .03)), top], [0.012, 0.009, 0.006], "x_frost", sides=3)
        petals = 6
        for p in range(petals):
            pa = p * TAU / petals + a
            d = norm(around(pa) + UP * 0.45)
            L = size * R.uniform(0.17, 0.24)
            side = norm(np.cross(UP, around(pa))) * L * 0.24
            i0 = m.vert(top, UP)
            i1 = m.vert(top + d * L * 0.55 + side, UP)
            i2 = m.vert(top + d * L, UP)
            i3 = m.vert(top + d * L * 0.55 - side, UP)
            m.face((i0, i1, i2, i3), [(0, 0), (1, 0), (1, 1), (0, 1)], glow)
            m.face((i3, i2, i1, i0), [(0, 1), (1, 1), (1, 0), (0, 0)], glow)
        m.blob(top + v(0, 0.015, 0), (0.022, 0.022, 0.022), glow, res=2, amp=0)
    m.tuft(0.2, size * 0.45, size * 0.6, "gras", "x_bl_gras_frost", n=3, snow=0.6)
    return m


def pilze(name, seed, n, size, cap_mat, stem_mat="x_pilzstiel", spots=True):
    m = neu(name)
    R = random.Random(seed)
    for k in range(n):
        a = k * 2.399
        base = around(a) * (0.0 if k == 0 else R.uniform(0.15, 0.45) * size * 2)
        hh = size * (1.0 if k == 0 else R.uniform(0.3, 0.75))
        top = base + v(R.uniform(-.1, .1) * hh, hh, R.uniform(-.1, .1) * hh)
        m.tube([base - v(0, 0.05, 0), (base + top) / 2 + around(a) * 0.04 * hh, top], [hh * 0.11, hh * 0.075, hh * 0.065], stem_mat, sides=6)
        cr = hh * R.uniform(0.3, 0.44)
        m.blob(top, (cr, cr * 0.62, cr), cap_mat, res=3, amp=0.08, seed=seed + k, flat_bottom=-cr * 0.05)
        if spots and k < 3:
            for s in range(5):
                sa = R.random() * TAU
                q = top + around(sa) * cr * 0.6 + v(0, cr * 0.47, 0)
                m.blob(q, (cr * 0.09, cr * 0.05, cr * 0.09), stem_mat, res=2, amp=0)
    return m


def stein(name, seed, r, mat, flat=0.6, facet=True):
    m = neu(name)
    m.blob(v(0, r * flat * 0.45, 0), (r, r * flat, r * 0.85), mat, res=5, amp=0.45, freq=1.3, seed=seed, facet=facet, uv=0.5, flat_bottom=-r * flat * 0.45)
    return m


def wurzeln(name, seed, n, length, mat="x_wurzel"):
    """Krallende Wurzeln, die aus Wand/Boden kriechen (Ursprung hinten, +z nach vorn)"""
    m = neu(name)
    R = random.Random(seed)
    for k in range(n):
        x = (k - (n - 1) / 2) * 0.42 + R.uniform(-0.15, 0.15)
        y0 = R.uniform(1.2, 2.8)
        L = length * R.uniform(0.6, 1.1)
        pts = [v(x * 0.4, y0 + 0.5, -0.15), v(x * 0.7, y0 * 0.7, 0.12), v(x + R.uniform(-.2, .2), y0 * 0.28, 0.2 + L * 0.2),
               v(x * 1.4 + R.uniform(-.3, .3), 0.1, L * 0.6), v(x * 1.9 + R.uniform(-.4, .4), -0.05, L)]
        r = R.uniform(0.07, 0.14)
        m.tube(pts, [r * 1.4, r, r * 0.85, r * 0.55, 0.012], mat, sides=6, vs=0.6)
        for j in (1, 2, 3):
            d = norm(v(R.uniform(-1, 1), R.uniform(-0.7, 0.3), R.uniform(0, 1)))
            m.tube([pts[j], pts[j] + d * 0.35, pts[j] + d * 0.6 + v(0, -0.2, 0)], [r * 0.45, r * 0.25, 0.008], mat, sides=4)


# ================================================================ Felder: Hof, Feld, Fluss

def brett(m, a, b, w, t, mat="x_holz", up=(0, 1, 0), uv=0.55):
    m.beam(a, b, w, t, mat, up, uv)


def zaun(name, seed, broken):
    m = neu(name)
    R = random.Random(seed)
    for x in (-1.5, 0.0, 1.5):
        lean = R.uniform(-0.05, 0.05) * (4 if broken else 1)
        h = R.uniform(1.0, 1.2) * (0.6 if broken and x == 0 else 1.0)
        m.beam((x, -0.15, 0), (x + lean, h, lean * 0.5), 0.14, 0.14, "x_holz_dunkel", (0, 0, 1))
    for y, x0, x1 in ((0.85, -1.5, 0.0), (0.45, -1.5, 0.0), (0.85, 0.0, 1.5), (0.45, 0.0, 1.5)):
        if broken and R.random() < 0.5:
            brett(m, (x0, y, 0.08), ((x0 + x1) / 2 + R.uniform(0, 0.3), 0.03, 0.3), 0.04, 0.11)
        else:
            brett(m, (x0 - 0.08, y + R.uniform(-.04, .04), 0.08), (x1 + 0.08, y + R.uniform(-.04, .04), 0.08), 0.045, 0.12, "x_holz", (0, 1, 0))
    return m


def rad(m, c, r, axis_x, mat="x_holz_dunkel", spokes=8, frac=1.0):
    c = np.asarray(c, float)
    n = 14
    pt = lambda a, rr: c + v(0, math.cos(a) * rr, math.sin(a) * rr)
    for i in range(int(n * frac)):
        a0, a1 = i * TAU / n, (i + 1) * TAU / n
        m.beam(pt(a0, r), pt(a1 + 0.03, r), 0.1, 0.1, mat, (1, 0, 0))
    for i in range(int(spokes * frac)):
        m.beam(c, pt(i * TAU / spokes, r - 0.04), 0.05, 0.05, mat, (1, 0, 0))
    m.tube([c - v(0.14, 0, 0), c + v(0.14, 0, 0)], [0.12, 0.12], "x_eisen", sides=8)


def karren(name, seed, broken):
    m = neu(name)
    R = random.Random(seed)
    tilt = euler(0, 0, 0.14 if broken else 0.0)
    for i in range(6):
        x = -0.6 + i * 0.24
        m.box(tilt @ v(x, 0.72, 0), (0.22, 0.07, 2.2), "x_holz", tilt)
    for s in (-1, 1):
        for i, y in enumerate((0.9, 1.12)):
            if not (broken and s > 0 and i):
                m.box(tilt @ v(s * 0.73, y, R.uniform(-.05, .05)), (0.06, 0.18, 2.2), "x_holz", tilt)
        for z in (-1.0, 0.0, 1.0):
            m.box(tilt @ v(s * 0.76, 0.95, z), (0.07, 0.55, 0.09), "x_holz_dunkel", tilt)
    m.box(tilt @ v(0, 0.92, -1.1), (1.5, 0.4, 0.06), "x_holz", tilt)
    rad(m, (-0.92, 0.6, -0.25), 0.62, True)
    if broken:
        rm = Netz("tmp")
        rad(rm, (0, 0, 0), 0.62, True)
        m.merge(rm, euler(0, 0.6, TAU / 4 - 0.12), (1.5, 0.1, 0.5))
    else:
        rad(m, (0.92, 0.6, -0.25), 0.62, True)
    for s in (-0.42, 0.42):
        m.beam(tilt @ v(s, 0.68, 1.0), (s * 0.7, 0.08, 2.5), 0.09, 0.09, "x_holz_dunkel")


def heu(name, seed, r, h):
    m = neu(name)
    R = random.Random(seed)
    res = 16
    def pt(u, t):
        a = u * TAU
        rr = r * (1.0 - t ** 2.2 * 0.92) * (1 + 0.14 * math.sin(a * 3 + seed) * (1 - t) + 0.07 * math.sin(a * 7 + t * 9))
        return v(math.sin(a) * rr, t * h - 0.05 + 0.08 * math.sin(a * 5) * t, math.cos(a) * rr)
    m.sheet(pt, res, 7, "x_stroh", col=lambda u, t: (0, 0.7 + 0.35 * t, 0), uv=0.5, flip=False)
    for k in range(110):
        a = R.random() * TAU
        t = R.uniform(0.0, 0.9)
        p = pt(a / TAU, t)
        d = norm(around(a) * 0.55 + v(0, -0.8 if k % 3 else 0.3, 0) + around(a + TAU / 4) * R.uniform(-0.4, 0.4))
        m.card(p + around(a) * 0.05 + v(0, 0.12, 0), d, around(a + TAU / 4), R.uniform(0.45, 0.7), 0.4, "gras", "x_bl_stroh", droop=0.3, sway=(0, 0.25), n=lambda q: norm(q * v(1, 0, 1) + UP * 1.2))
    m.tube([v(0, h - 0.3, 0), v(0.05, h + 0.45, 0)], [0.06, 0.03], "x_holz_dunkel", sides=5)


def ballen(name, seed):
    m = neu(name)
    R = random.Random(seed)
    for p, ry in (((0, 0.28, 0), 0.1), ((0.1, 0.28, 0.62), -0.08), ((0.03, 0.82, 0.3), 0.35)):
        M = euler(R.uniform(-.04, .04), ry, R.uniform(-.04, .04))
        m.box(p, (1.1, 0.54, 0.56), "x_stroh", M, 0.7)
        for x in (-0.3, 0.3):
            m.box(v(*p) + M @ v(x, 0, 0), (0.035, 0.56, 0.58), "x_holz_dunkel", M)


def scheuche(name):
    m = neu(name)
    m.beam((0, -0.1, 0), (0.04, 1.9, 0), 0.11, 0.11, "x_holz_dunkel", (0, 0, 1))
    m.beam((-0.85, 1.42, 0), (0.85, 1.55, 0.02), 0.08, 0.08, "x_holz_dunkel")
    m.blob(v(0.04, 1.93, 0), (0.19, 0.24, 0.18), "x_sack", res=5, amp=0.18, seed=3)
    m.tube([v(0.04, 2.08, 0), v(0.04, 2.1, 0)], [0.36, 0.36], "x_holz_dunkel", sides=10)
    m.tube([v(0.04, 2.1, 0), v(0.09, 2.42, 0.02)], [0.2, 0.05], "x_holz_dunkel", sides=9)
    R = random.Random(4)
    # zerfetzter Mantel
    for k in range(14):
        a = k * TAU / 14
        top = v(math.sin(a) * 0.17, 1.6, math.cos(a) * 0.13)
        L = R.uniform(0.6, 1.15)
        m.sheet(lambda u, t, a=a, top=top, L=L: top + v(math.sin(a + (u - 0.5) * 0.46) * (t * 0.2), -t * L * (1 - 0.25 * abs(u - 0.5) * t), math.cos(a + (u - 0.5) * 0.46) * t * 0.14) + v(math.cos(a), 0, -math.sin(a)) * (u - 0.5) * (0.13 + 0.12 * t), 1, 3, "x_stoff_dunkel")
    for s in (-1, 1):
        for k in range(3):
            x = s * (0.25 + k * 0.18)
            L = R.uniform(0.25, 0.55)
            m.sheet(lambda u, t, x=x, s=s, L=L: v(x + (u - 0.5) * 0.2 * (1 - t * 0.5), 1.48 + s * x * 0.04 - t * L, 0.03 + t * 0.06), 1, 2, "x_stoff_dunkel")
        for k in range(5):
            d = norm(v(s, R.uniform(-0.8, 0.2), R.uniform(-0.5, 0.5)))
            m.card(v(s * 0.8, 1.52, 0), d, perp(d), 0.34, 0.22, "gras", "x_bl_stroh", sway=(0, 0.5))


def dach(m, x0, x1, z0, z1, y_eave, rise, holes, R, mat="x_dach", rows=7):
    """Satteldach mit Ziegelreihen; holes = Liste (seite, u0, u1, v0, v1) fehlender Bereiche. First entlang x."""
    zc = (z0 + z1) / 2
    for s in (-1, 1):
        ze = z0 - 0.35 if s < 0 else z1 + 0.35
        n = int((x1 - x0 + 0.6) / 0.42)
        for i in range(n):
            u = (i + 0.5) / n
            x = x0 - 0.3 + (x1 - x0 + 0.6) * u
            for j in range(rows):
                tv = (j + 0.5) / rows
                if any(h[0] == s and h[1] < u < h[2] and h[3] < tv + R.uniform(-0.12, 0.12) < h[4] for h in holes):
                    continue
                a = v(x, y_eave - 0.12 + rise * (j / rows), ze + (zc - ze) * (j / rows))
                b = v(x, y_eave - 0.12 + rise * ((j + 1.12) / rows), ze + (zc - ze) * ((j + 1.12) / rows))
                off = v(0, 0.06 + R.uniform(-0.015, 0.02), 0)
                m.beam(a + off, b + off * 0.4, 0.4, 0.05, mat, (0, 1, 0), 0.8, col=(0, R.uniform(0.6, 1.1), 0))
        # Sparren und Latten
        for i in range(6):
            x = x0 + (x1 - x0) * i / 5
            m.beam((x, y_eave - 0.1, ze), (x, y_eave + rise - 0.05, zc), 0.13, 0.13, "x_kohle")
        for j in (0.33, 0.68):
            m.beam((x0 - 0.2, y_eave + rise * j - 0.08, ze + (zc - ze) * j), (x1 + 0.2, y_eave + rise * j - 0.08, ze + (zc - ze) * j), 0.07, 0.07, "x_kohle")
    m.beam((x0 - 0.4, y_eave + rise, zc), (x1 + 0.4, y_eave + rise, zc), 0.18, 0.18, "x_kohle")


def mauer(m, a, b, h_fn, t, mat="x_mauer", seg=0.55, R=None):
    """Mauer mit unregelmäßiger Krone: Säulen aus Steinen. h_fn(u) -> Höhe, 0 = Lücke"""
    a, b = np.asarray(a, float), np.asarray(b, float)
    L = np.linalg.norm(b - a)
    n = max(1, int(L / seg))
    d = (b - a) / L
    M = np.column_stack([d, UP, np.cross(d, UP)])
    for i in range(n):
        u = (i + 0.5) / n
        h = h_fn(u)
        if h <= 0.05:
            continue
        m.box(a + d * (u * L) + v(0, h / 2 - 0.05, 0), (L / n + 0.01, h, t), mat, M, 0.45, lie=True)
        if R is not None and R.random() < 0.6:
            m.box(a + d * (u * L) + v(0, h - 0.02, 0), (L / n * R.uniform(0.5, 0.9), R.uniform(0.08, 0.2), t * 0.9), mat, M, 0.45)


def hof(name, seed, variant):
    """Gehöftruine, Grundfläche 6.2 x 5.2 (wie die Kollision), First entlang x, Tür nach +z"""
    m = neu(name)
    R = random.Random(seed)
    x0, x1, z0, z1 = -3.0, 3.0, -2.5, 2.5
    H = 2.7
    def jag(lo, hi, ph):
        return lambda u: max(lo, min(hi, hi - 0.5 * (hi - lo) * (1 + math.sin(u * 7 + ph)) * R.uniform(0.2, 1.0)))
    full = lambda u: H
    mauer(m, (x0, 0, z1), (x1, 0, z1), lambda u: 0 if 0.4 < u < 0.6 else (0.9 if 0.15 < u < 0.3 else H), 0.34, R=None)
    mauer(m, (x0, 0, z0), (x1, 0, z0), full if variant != 2 else jag(0.8, H, seed), 0.34, R=R)
    mauer(m, (x0, 0, z0), (x0, 0, z1), full, 0.34)
    mauer(m, (x1, 0, z0), (x1, 0, z1), full if variant == 0 else jag(0.9, H, seed + 2), 0.34, R=R)
    # Fachwerk, Fensterhöhlen, Türsturz
    for x in (x0, -1.6, -0.6, 0.6, 1.7, x1):
        for z, s in ((z1, 1), (z0, -1)):
            if variant == 2 and s < 0 and x > 0:
                continue
            m.beam((x, 0, z + s * 0.19), (x, H, z + s * 0.19), 0.18, 0.07, "x_holz_dunkel", (0, 0, 1))
    for z, s in ((z1, 1), (z0, -1)):
        m.beam((x0, H, z + s * 0.2), (x1 if variant != 2 or s > 0 else 0.2, H, z + s * 0.2), 0.1, 0.2, "x_holz_dunkel")
        m.beam((x0, 1.35, z + s * 0.2), (-0.6, 1.35, z + s * 0.2), 0.07, 0.12, "x_holz_dunkel")
        for x in (-2.3, 1.15):
            m.box((x, 1.75, z + s * 0.19), (0.7, 0.75, 0.03), "x_dunkel")
            for dx in (-0.4, 0.4):
                m.box((x + dx, 1.75, z + s * 0.23), (0.09, 0.92, 0.07), "x_holz")
            for dy in (-0.43, 0.43):
                m.box((x, 1.75 + dy, z + s * 0.23), (0.9, 0.09, 0.09), "x_holz")
    m.beam((-0.75, 2.2, z1 + 0.22), (0.75, 2.2, z1 + 0.22), 0.1, 0.2, "x_holz")
    door = euler(0, 0.9, 0)
    m.box(v(-0.55, 1.05, z1 + 0.2) + door @ v(0.45, 0, 0), (0.9, 2.05, 0.07), "x_holz", door)
    # Giebel
    for x in (x0, x1):
        if variant != 0 and x == x1:
            for z in (-1.2, 0, 1.2):
                m.beam((x, H, z), (x, H + (1.8 - abs(z)) * R.uniform(0.6, 1.0), z), 0.16, 0.16, "x_kohle", (0, 0, 1))
            continue
        for k in range(5):
            hw = 2.5 * (1 - k / 5.0)
            m.box((x, H + 0.18 + k * 0.36, 0), (0.22, 0.36, 2 * hw - 0.18), "x_holz", uv=0.6)
    holes = {0: [(1, 0.55, 0.9, 0.1, 0.75)], 1: [(1, 0.45, 1.1, -0.1, 1.2), (-1, 0.7, 1.1, 0.3, 1.2)], 2: [(-1, 0.4, 1.1, -0.2, 1.2), (1, -0.1, 0.35, 0.35, 0.9), (1, 0.6, 1.1, -0.2, 1.2)]}[variant]
    dach(m, x0, x1, z0, z1, H + 0.05, 1.95, holes, R)
    # Schornstein, herabgestürzte Balken, Schutt
    m.box((x0 + 0.7, 2.9, -0.9), (0.6, 3.6 if variant != 1 else 3.0, 0.6), "x_mauer", uv=0.45)
    m.box((x0 + 0.7, 4.75 if variant != 1 else 4.45, -0.9), (0.76, 0.14, 0.76), "x_stein")
    for k in range(3 + variant * 2):
        a = v(R.uniform(0.4, 2.8), R.uniform(1.4, 2.9), R.uniform(-2.0, 1.5))
        b = v(a[0] + R.uniform(-1.6, 0.9), 0.05, a[2] + R.uniform(-1.2, 1.4))
        m.beam(a, b, 0.15, 0.15, "x_kohle")
    for k in range(16):
        side = R.choice([(x0 - 0.45, R.uniform(z0, z1)), (x1 + 0.45, R.uniform(z0, z1)), (R.uniform(x0, x1), z0 - 0.45)])
        m.blob(v(side[0], 0.05, side[1]), (R.uniform(.12, .3), R.uniform(.08, .2), R.uniform(.12, .3)), "x_mauer", res=2, amp=0.35, seed=k, facet=True)


def bruecke(name, seed, span, width):
    """Flacher Holzsteg: Deck oben bei y=0, Länge entlang x"""
    m = neu(name)
    R = random.Random(seed)
    n = int(span / 0.34)
    for i in range(n):
        x = -span / 2 + (i + 0.5) * span / n
        if i in (n // 3,):
            m.box((x, -0.13, R.uniform(-.2, .2)), (0.26, 0.07, width * 0.55), "x_holz_dunkel", euler(0, 0.3, 0.2))
            continue
        m.box((x, -0.045 + R.uniform(-.012, .012), R.uniform(-.06, .06)), (span / n - 0.04, 0.08, width + R.uniform(-.2, .15)), "x_holz", euler(0, R.uniform(-.02, .02), 0), 0.6)
    for s in (-1, 1):
        z = s * (width / 2 - 0.18)
        m.beam((-span / 2 - 0.2, -0.17, z), (span / 2 + 0.2, -0.17, z), 0.2, 0.18, "x_holz_dunkel")
        for x in (-span / 2 + 0.3, -span / 6, span / 6, span / 2 - 0.3):
            m.beam((x, -0.9, z * 1.16), (x, 0.82 + R.uniform(-.06, .1), z * 1.16), 0.15, 0.15, "x_holz_dunkel", (0, 0, 1))
        m.beam((-span / 2 + 0.2, 0.72, z * 1.16), (span / 6 + 0.1, 0.76, z * 1.16), 0.08, 0.1, "x_holz")
        m.beam((span / 6, 0.74, z * 1.16), (span / 2 - 0.3, 0.45 if s > 0 else 0.73, z * 1.16), 0.08, 0.1, "x_holz")


def schilf(name, seed, dead):
    m = neu(name)
    R = random.Random(seed)
    m.R = R
    mat = "x_bl_schilf_tot" if dead else "x_bl_schilf"
    for k in range(3):
        m.tuft(0.18, R.uniform(1.1, 1.6), 0.75, "gras", mat, n=3, lean=0.3, c=(R.uniform(-.35, .35), 0, R.uniform(-.35, .35)))
    for k in range(5):
        p = v(R.uniform(-.4, .4), 0, R.uniform(-.4, .4))
        top = p + v(R.uniform(-.2, .2), R.uniform(1.0, 1.7), R.uniform(-.2, .2))
        m.tube([p, top], [0.012, 0.009], "x_stroh", sides=3, col=lambda t: (t, 1, 0))
        d = norm(top - p)
        m.tube([top - d * 0.24, top - d * 0.2, top - d * 0.02, top], [0.008, 0.035, 0.035, 0.006], "x_kolben", sides=6, col=lambda t: (1, 1, 0))


# ================================================================ Windmühle
MH = 9.6          # Höhe des gemauerten Turms
MR0, MR1 = 3.9, 2.85
DOOR_A = TAU / 4  # Tür nach +x


def turm_r(y):
    return MR0 + (MR1 - MR0) * (y / MH) ** 0.85


def muehle():
    m = neu("muehle_turm")
    R = random.Random(11)
    n = 40
    door_half = 0.3
    rows = int(MH / 0.4)
    # Mauerwerk aus einzelnen Steinen (außen) mit Türöffnung, Fenstern und Brandschaden oben
    for j in range(rows):
        y = (j + 0.5) * MH / rows
        r = turm_r(y)
        count = max(18, int(TAU * r / 0.72))
        off = (j % 2) * 0.5
        for i in range(count):
            a = (i + off) * TAU / count
            w = TAU * r / count
            if y < 2.75:
                # Steine an den Türkanten passend zuschneiden
                d = (a - DOOR_A + math.pi) % TAU - math.pi
                half = w / r / 2
                lo, hi = d - half, d + half
                if lo < door_half and hi > -door_half:
                    if lo < -door_half - 0.03:
                        hi = -door_half
                    elif hi > door_half + 0.03:
                        lo = door_half
                    else:
                        continue
                    a = DOOR_A + (lo + hi) / 2
                    w = (hi - lo) * r
            win = any(abs(y - wy) < 0.55 and abs((a - wa + math.pi) % TAU - math.pi) < 0.14 for wa, wy in ((DOOR_A, 5.9), (0.3, 3.4), (-2.0, 6.6), (2.7, 4.6)))
            if win:
                continue
            if y > MH - 2.2 and abs((a - 3.9 + math.pi) % TAU - math.pi) < 0.34 * (y - (MH - 2.2)) / 2.2 + R.uniform(-0.06, 0.06):
                continue
            M = euler(0, a, 0)
            t = 0.42
            out = R.uniform(-0.025, 0.035)
            m.box(around(a) * (r - t / 2 + out) + v(0, y, 0), (w * R.uniform(0.94, 1.02), MH / rows * 1.02, t), "x_stein" if j < 2 else "x_putz" if (R.random() < 0.62 and j > 4) else "x_mauer", M, 0.35, col=(0, R.uniform(0.75, 1.08), 0), lie=True)
    # Innenwand (glatt, Blick nach innen)
    def inner(u, t):
        a = DOOR_A + door_half + u * (TAU - 2 * door_half)
        y = t * MH
        return around(a) * (turm_r(y) - 0.45) + v(0, y, 0)
    m.sheet(inner, 34, 8, "x_mauer_innen", uv=0.35)
    def lintel(u, t):
        a = DOOR_A - door_half + u * 2 * door_half
        y = 2.7 + t * (MH - 2.7)
        return around(a) * (turm_r(y) - 0.45) + v(0, y, 0)
    m.sheet(lintel, 4, 6, "x_mauer_innen", uv=0.35)
    # Sockelring
    for i in range(30):
        a = i * TAU / 30
        if abs((a - DOOR_A + math.pi) % TAU - math.pi) < door_half + 0.08:
            continue
        m.box(around(a) * (MR0 + 0.04) + v(0, 0.2, 0), (TAU * MR0 / 30, 0.55 + R.uniform(-.08, .1), 0.4), "x_stein", euler(0, a, 0), 0.4)
    # Türrahmen und halb offene Tür
    side = around(DOOR_A + TAU / 4)
    front = around(DOOR_A)
    w2 = math.sin(door_half) * MR0 * 0.98
    for s in (-1, 1):
        m.beam(front * (turm_r(0) - 0.12) + side * s * w2, front * (turm_r(2.7) - 0.1) + side * s * w2, 0.24, 0.34, "x_holz_dunkel", tuple(front))
    m.beam(front * (turm_r(2.75) - 0.08) - side * (w2 + 0.3), front * (turm_r(2.75) - 0.08) + side * (w2 + 0.3), 0.4, 0.3, "x_holz_dunkel")
    hinge = front * (turm_r(0.2) + 0.02) + side * (w2 - 0.1)
    M = euler(0, DOOR_A + 1.95, 0)
    for k in range(6):
        px = 0.1 + k * 0.19
        m.box(hinge + M @ v(-px, 1.28 - (0.1 if k == 5 else 0), 0), (0.18, 2.5 - (0.22 if k == 5 else 0), 0.07), "x_holz", M, 0.6, col=(0, R.uniform(0.7, 1.0), 0))
    for y in (0.45, 2.05):
        m.box(hinge + M @ v(-0.6, y, 0.05), (1.18, 0.09, 0.03), "x_eisen", M)
    # Fensterrahmen
    for wa, wy in ((DOOR_A, 5.9), (0.3, 3.4), (-2.0, 6.6), (2.7, 4.6)):
        M = euler(0, wa, 0)
        c = around(wa) * (turm_r(wy) - 0.02) + v(0, wy, 0)
        for dy in (-0.55, 0.55):
            m.box(c + v(0, dy, 0), (0.95, 0.16, 0.26), "x_holz_dunkel", M)
        for dx in (-0.4, 0.4):
            m.box(c + M @ v(dx, 0, 0), (0.12, 1.0, 0.2), "x_holz_dunkel", M)
        m.box(c - around(wa) * 0.3, (0.75, 0.95, 0.04), "x_dunkel", M)
        sh = euler(0, wa + 0.7, 0.04)
        m.box(c + M @ v(0.46, 0, 0.1) + sh @ v(0.2, 0, 0), (0.38, 0.96, 0.05), "x_holz", sh)

    # ---- Galerie
    g = neu("muehle_galerie")
    gy = 3.95
    r = turm_r(gy)
    rg = r + 1.25
    n = 20
    for i in range(n):
        a0, a1 = i * TAU / n, (i + 1) * TAU / n
        am = (a0 + a1) / 2
        gone = i in (11, 12)
        g.beam(around(a0) * (r - 0.2) + v(0, gy - 0.14, 0), around(a0) * rg + v(0, gy - 0.14, 0), 0.16, 0.16, "x_holz_dunkel")
        g.beam(around(a0) * (turm_r(gy - 1.1) - 0.1) + v(0, gy - 1.2, 0), around(a0) * (rg - 0.3) + v(0, gy - 0.2, 0), 0.12, 0.12, "x_holz_dunkel")
        if gone:
            g.beam(around(am) * (r + 0.3) + v(0, gy - 0.1, 0), around(am) * (rg + 0.1) + v(0, gy - 1.3, 0), 0.3, 0.07, "x_holz")
            continue
        for k in range(3):
            rr = r + 0.2 + k * 0.4
            g.beam(around(a0 - 0.01) * rr + v(0, gy - 0.03 + R.uniform(-.015, .015), 0), around(a1 + 0.01) * rr + v(0, gy - 0.03 + R.uniform(-.015, .015), 0), 0.38, 0.06, "x_holz", (0, 1, 0))
        g.beam(around(a0) * (rg - 0.06) + v(0, gy - 0.1, 0), around(a0) * (rg - 0.06) + v(0, gy + 0.98, 0), 0.11, 0.11, "x_holz_dunkel", (0, 0, 1))
        if i not in (5,):
            g.beam(around(a0) * (rg - 0.06) + v(0, gy + 0.92, 0), around(a1) * (rg - 0.06) + v(0, gy + 0.92, 0), 0.1, 0.09, "x_holz")
        g.beam(around(a0) * (rg - 0.06) + v(0, gy + 0.5, 0), around(a1) * (rg - 0.06) + v(0, gy + 0.5 - (0.35 if i in (5, 14) else 0), 0), 0.06, 0.07, "x_holz")

    # ---- Kappe: Satteldach-Haube, Achse entlang x (Flügel bei +x)
    k = neu("muehle_kappe")
    y0 = MH
    for i in range(24):
        a = i * TAU / 24
        k.box(around(a) * (MR1 + 0.06) + v(0, y0 + 0.1, 0), (TAU * MR1 / 24 + 0.06, 0.34, 0.45), "x_holz_dunkel", euler(0, a, 0))
    X0, X1, Zw = -3.1, 2.9, 3.0
    def cap_pt(u, t, s):
        x = X0 + (X1 - X0) * u
        bulge = 1.0 - 0.16 * (2 * u - 1) ** 2
        ang = t * TAU / 4
        return v(x, y0 + 0.2 + math.sin(ang) ** 1.15 * 2.9 * bulge, s * math.cos(ang) * Zw * bulge)
    for s in (-1, 1):
        nu, nv = 17, 9
        for i in range(nu):
            for j in range(nv):
                if s < 0 and 3 <= i <= 6 and 2 <= j <= 6 and R.random() < 0.85:
                    continue
                if R.random() < 0.03:
                    continue
                a = cap_pt((i + 0.5) / nu, j / nv, s)
                b = cap_pt((i + 0.5) / nu, min(1.0, (j + 1.16) / nv), s)
                nn = norm(v(0, a[1] - y0 - 0.2, a[2]))
                k.beam(a + nn * 0.05, b + nn * 0.02, (X1 - X0) / nu * 1.04, 0.05, "x_schindel", tuple(nn), 0.8, col=(0, R.uniform(0.55, 1.1), 0))
        for i in range(6):
            u = i / 5
            for j in range(5):
                k.beam(cap_pt(u, j / 5, s), cap_pt(u, (j + 1) / 5, s), 0.14, 0.14, "x_kohle", (1, 0, 0))
    k.beam((X0 - 0.15, y0 + 2.75, 0), (X1 + 0.15, y0 + 2.75, 0), 0.22, 0.24, "x_holz_dunkel")
    for x, s in ((X0 + 0.05, -1), (X1 - 0.05, 1)):
        for i in range(12):
            z = -2.4 + i * 0.44
            hh = max(0.1, 2.55 * math.cos(z / 2.75 * TAU / 4) ** 0.8)
            k.box((x, y0 + 0.2 + hh / 2, z), (0.1, hh, 0.42), "x_holz", uv=0.6, col=(0, R.uniform(0.7, 1.0), 0))
    k.tube([v(1.6, y0 + 1.0, 0), v(X1 + 1.05, y0 + 1.15, 0)], [0.34, 0.3], "x_holz_dunkel", sides=10)
    for z in (-1.0, 1.0):
        k.beam((X0, y0 + 1.6, z), (X0 - 2.3, y0 - 2.4, z * 0.35), 0.16, 0.16, "x_holz_dunkel")

    # ---- Flügel: Nabe im Ursprung, Drehung um x
    f = neu("muehle_fluegel")
    f.tube([v(-0.25, 0, 0), v(0.3, 0, 0), v(0.55, 0, 0)], [0.55, 0.5, 0.18], "x_holz_dunkel", sides=10)
    for c in (-0.1, 0.22):
        f.tube([v(c, 0, 0), v(c + 0.09, 0, 0)], [0.6, 0.6], "x_eisen", sides=10)
    L = 8.0
    for b in range(4):
        M = rot((1, 0, 0), b * TAU / 4)
        P = lambda x, y, z: M @ v(x, y, z)
        ll = L if b != 2 else L * 0.72
        f.beam(P(0.15, 0, 0), P(0.05, ll, 0), 0.2, 0.24, "x_holz_dunkel", tuple(M @ v(1, 0, 0)))
        # Gatter
        nbar = int((ll - 1.6) / 0.62)
        for i in range(nbar + 1):
            y = 1.6 + i * 0.62
            tw = 0.16 * (1 - y / L)
            if b == 2 and i > nbar - 2:
                continue
            f.beam(P(0.04 - tw, y, -0.34), P(0.04 + tw, y + R.uniform(-.03, .03), 1.62), 0.07, 0.06, "x_holz", tuple(M @ v(0, 1, 0)))
        for z in (-0.34, 0.62, 1.6):
            end = 1.6 + nbar * 0.62 - (R.uniform(0.4, 1.4) if (b + int(z * 3)) % 3 == 0 else 0)
            f.beam(P(0.04, 1.6, z), P(0.04, end, z), 0.06, 0.07, "x_holz", tuple(M @ v(1, 0, 0)))
        # zerrissene Bespannung: Stoffbahnen mit ausgefransten Enden
        bahnen = {0: [(1.7, 4.4), (4.9, 7.4)], 1: [(1.7, 6.2)], 2: [(2.0, 3.1)], 3: [(2.4, 3.6), (4.3, 7.6)]}[b]
        for y0c, y1c in bahnen:
            for col in range(3):
                z0c = 0.02 + col * 0.52
                jag0, jag1 = R.uniform(0, 0.5), R.uniform(-0.2, 0.9)
                def cloth(u, t, y0c=y0c, y1c=y1c, z0c=z0c, jag0=jag0, jag1=jag1, M=M):
                    lo = y0c + jag0 * (1 - u) * 0.8
                    hi = y1c - jag1 * (u if col % 2 else 1 - u)
                    y = lo + (hi - lo) * t
                    return M @ v(0.09 + math.sin(t * math.pi) * 0.12 + math.sin(u * 3 + t * 5) * 0.03, y, z0c + u * (0.5 - 0.08 * t * (col == 2)))
                f.sheet(cloth, 2, 6, "x_segel", uv=0.5)

    # ---- Inneres: Mühlsteine, Welle, Zahnrad, Säcke, Leiter, Zwischendecke
    i = neu("muehle_innen")
    i.tube([v(0, 0, 0), v(0, 0.55, 0)], [1.0, 1.0], "x_holz_dunkel", sides=12)
    i.tube([v(0, 0.55, 0), v(0, 0.85, 0)], [0.95, 0.95], "x_stein", sides=18, us=4)
    i.tube([v(0.05, 0.87, 0), v(0.05, 1.15, 0)], [0.85, 0.85], "x_stein", sides=18, us=4)
    i.tube([v(0, 1.1, 0), v(0, 4.6, 0)], [0.17, 0.17], "x_holz_dunkel", sides=8)
    for q in range(16):
        a = q * TAU / 16
        i.box(around(a) * 0.95 + v(0, 3.7, 0), (0.12, 0.18, 0.28), "x_holz", euler(0, a, 0))
        i.beam(around(a) * 0.83 + v(0, 3.7, 0), around(a + TAU / 16) * 0.83 + v(0, 3.7, 0), 0.12, 0.14, "x_holz_dunkel")
    for q in range(4):
        i.beam(v(0, 3.7, 0), around(q * TAU / 4) * 0.85 + v(0, 3.7, 0), 0.1, 0.1, "x_holz_dunkel")
    for q in range(-9, 10):
        z = q * 0.32
        half = math.sqrt(max(0.0, 3.05 ** 2 - z * z))
        for x0, x1 in ((-half, -1.15), (1.15, half)) if abs(z) < 1.15 else ((-half, half),):
            if x1 - x0 > 0.3:
                i.box(((x0 + x1) / 2, 4.55, z), (x1 - x0, 0.07, 0.3), "x_holz", uv=0.6, col=(0, R.uniform(0.55, 0.9), 0))
    for x in (-1.7, 1.7):
        i.beam((x, 4.4, -2.6), (x, 4.4, 2.6), 0.22, 0.22, "x_holz_dunkel")
    a = v(-1.2, 0.0, -2.3)
    b = v(0.2, 4.5, -1.1)
    for s in (-0.28, 0.28):
        i.beam(a + v(s, 0, 0), b + v(s, 0, 0), 0.08, 0.08, "x_holz")
    for q in range(1, 12):
        p = a + (b - a) * q / 12
        i.beam(p + v(-0.3, 0, 0), p + v(0.3, 0, 0), 0.07, 0.05, "x_holz")

    s = neu("saecke")
    R = random.Random(5)
    for p, rr, sd in (((0, 0.34, 0), 0.36, 1), ((0.6, 0.3, 0.15), 0.32, 2), ((0.28, 0.82, 0.05), 0.3, 3), ((-0.55, 0.22, 0.35), 0.26, 4)):
        s.blob(v(*p), (rr, rr * 1.15, rr * 0.9), "x_sack", res=5, amp=0.16, seed=sd, flat_bottom=-rr * 0.8, uv=1.2)
        s.tube([v(*p) + v(0, rr * 0.95, 0), v(*p) + v(0.03, rr * 1.4, 0)], [rr * 0.2, rr * 0.32], "x_sack", sides=6)


# ================================================================ Der Riss
def riss():
    for i in range(4):
        R = random.Random(60 + i)
        m = neu("v_riss_brocken%d" % (i + 1))
        r = [3.0, 2.2, 4.2, 1.3][i]
        m.blob(v(0, -r * 0.45, 0), (r, r * [0.9, 1.1, 0.75, 1.2][i], r * 0.85), "x_risstein", res=8, amp=0.55, freq=1.6, seed=40 + i, facet=True, flat_top=r * 0.4, uv=0.35)
        m.blob(v(0, 0.0, 0), (r * 0.95, r * 0.12, r * 0.8), "x_risspflaster", res=6, amp=0.35, freq=2.0, seed=50 + i, facet=True, uv=0.45)
        for k in range(5):
            a = R.random() * TAU
            p = around(a) * r * R.uniform(0.2, 0.7) + v(0, -r * R.uniform(0.8, 1.2), 0)
            m.blob(p, (r * 0.18, r * 0.45, r * 0.18), "x_risstein", res=3, amp=0.5, seed=k, facet=True)
        for k in range(3):
            a = R.random() * TAU
            p = around(a) * r * 0.75 + v(0, -r * R.uniform(0.3, 0.7), 0)
            kristall(m, p, norm(around(a) + v(0, -0.4, 0)), r * 0.35, r * 0.07, R)
    for i in range(3):
        R = random.Random(70 + i)
        m = neu("v_riss_kristall%d" % (i + 1))
        n = [5, 8, 3][i]
        h = [1.4, 1.0, 2.6][i]
        for k in range(n):
            a = k * 2.399
            d = norm(around(a) * (0.0 if k == 0 else R.uniform(0.3, 0.9)) + UP)
            kristall(m, around(a) * (0 if k == 0 else R.uniform(0.1, 0.45)), d, h * (1.0 if k == 0 else R.uniform(0.35, 0.7)), h * 0.11 * (1 if k == 0 else 0.7), R)
        m.blob(v(0, 0.05, 0), (0.65, 0.22, 0.6), "x_risstein", res=4, amp=0.5, seed=i, facet=True)
    for i in range(2):
        R = random.Random(80 + i)
        m = neu("v_riss_saeule%d" % (i + 1))
        m.box((0, 0.2, 0), (1.5, 0.4, 1.5), "x_stein", uv=0.4)
        y = 0.4
        for k in range(5 if i == 0 else 3):
            hh = R.uniform(0.7, 1.0)
            off = v(R.uniform(-.06, .06), 0, R.uniform(-.06, .06))
            m.tube([off + v(0, y, 0), off + v(0, y + hh - 0.04, 0)], [0.55, 0.53], "x_stein", sides=12, us=4, ridge=0.05 )
            y += hh
        for k in range(7):
            a = k * TAU / 7
            m.tube([around(a) * 0.33 + v(0, y - 0.1, 0), around(a) * 0.3 + v(0, y + R.uniform(0.1, 0.8), 0)], [0.24, 0.02], "x_stein", sides=4)
        for k in range(3):
            m.blob(around(k * 2.2) * 1.2 + v(0, 0.18, 0), (0.42, 0.3, 0.34), "x_stein", res=3, amp=0.5, seed=k + i * 3, facet=True)
    for i in range(2):
        t = dead_tree("v_riss_baum%d" % (i + 1), 90 + i, [4.6, 3.4][i], [0.32, 0.26][i], "x_kohle", lean=0.3, depth=2, broken=True)
        R = random.Random(i)
        for k in range(5):
            y = R.uniform(0.4, 2.4)
            a = R.random() * TAU
            r = 0.24
            t.tube([around(a) * r + v(0, y, 0), around(a + 0.3) * (r + 0.03) + v(0, y + 0.35, 0), around(a + 0.1) * r + v(0, y + 0.7, 0)], [0.012, 0.025, 0.008], "x_glut_blitz", sides=3)


def kristall(m, p, d, h, r, R):
    d = norm(d)
    p = np.asarray(p, float)
    m.tube([p - d * h * 0.1, p + d * h * 0.72, p + d * h], [r, r * 0.82, 0.004], "x_glut_blitz", sides=5, vs=0.5)


# ================================================================ Alles bauen

def alles():
    wind = v(1, 0, 0)
    # ---- Schneewehen
    for i in range(3):
        n = neu("v_schnee%d" % (i + 1))
        n.blob(v(0, 0.0, 0), ([0.7, 0.45, 1.0][i], [0.16, 0.13, 0.22][i], [0.55, 0.4, 0.7][i]), "x_schnee", res=5, amp=0.35, freq=1.4, seed=900 + i, flat_bottom=-0.02, uv=0.6)
    # ---- Vorstadt: aschgraue Stadtbäume, Dornen, Disteln
    for i in range(3):
        dead_tree("v_stadt_baum%d" % (i + 1), 101 + i, [5.2, 6.4, 4.0][i], [0.24, 0.3, 0.27][i], "x_asche", depth=3 if i < 2 else 2, broken=i == 2)
        busch("v_stadt_dorn%d" % (i + 1), 110 + i, [1.3, 1.7, 0.9][i], [0.95, 1.2, 0.7][i], "dorn", "x_bl_dorn_asche", cards=12)
    for i in range(2):
        buschel("v_stadt_kraut%d" % (i + 1), 120 + i, 0.16, [0.65, 0.45][i], [0.55, 0.5][i], "kraut", "x_bl_kraut_asche", n=4)
        buschel("v_stadt_gras%d" % (i + 1), 125 + i, 0.14, [0.42, 0.3][i], 0.55, "gras", "x_bl_gras_asche", n=4)

    # ---- Mond: verschneite Tannen, bereifte Büsche, Eisblumen
    for i in range(4):
        conifer("v_mond_tanne%d" % (i + 1), 130 + i, [7.0, 8.6, 5.6, 4.2][i], "x_bl_nadel_schnee", snow=1.0, spread=[0.3, 0.27, 0.34, 0.36][i], bare=0.14, whorls=[11, 13, 9, 8][i])
    for i in range(3):
        busch("v_mond_busch%d" % (i + 1), 140 + i, [1.2, 1.5, 0.85][i], [1.0, 1.15, 0.75][i], "laub", "x_bl_laub_frost", snow=0.85, cards=15)
        eisblume("v_mond_eisblume%d" % (i + 1), 150 + i, [5, 8, 3][i], [0.55, 0.45, 0.7][i])
    for i in range(2):
        buschel("v_mond_gras%d" % (i + 1), 155 + i, 0.14, [0.55, 0.36][i], 0.55, "gras", "x_bl_gras_frost", n=4, snow=0.5)
    dead_tree("v_mond_kahl1", 160, 5.0, 0.24, "x_rinde_schnee", depth=3)
    laubbaum("v_mond_weide1", 161, 6.0, 0.34, "x_bl_laub_frost", "x_rinde_schnee", snow=0.9, lsize=0.95)

    # ---- Felder: verkohlte Bäume, dürre Büsche, Weizen, Stoppeln
    for i in range(4):
        dead_tree("v_feld_baum%d" % (i + 1), 200 + i, [5.6, 4.4, 6.8, 3.0][i], [0.34, 0.3, 0.38, 0.33][i], "x_kohle", lean=0.14, depth=3 if i in (0, 2) else 2, broken=i in (1, 3))
    for i in range(3):
        busch("v_feld_busch%d" % (i + 1), 210 + i, [1.1, 1.4, 0.8][i], [0.8, 1.0, 0.55][i], "dorn", "x_bl_dorn_duerr", cards=11)
        buschel("v_feld_weizen%d" % (i + 1), 220 + i, 0.3, [1.05, 0.9, 1.2][i], [0.75, 0.7, 0.66][i], "weizen", "x_bl_weizen", n=4, lean=0.3)
        buschel("v_feld_weizen_brand%d" % (i + 1), 225 + i, 0.3, [0.75, 0.6, 0.9][i], 0.7, "weizen", "x_bl_weizen_brand", n=3, lean=0.6)
    for i in range(2):
        buschel("v_feld_stoppel%d" % (i + 1), 230 + i, 0.3, [0.24, 0.17][i], 0.5, "gras", "x_bl_stroh", n=4, count=2, spread=0.35)
        buschel("v_feld_gras%d" % (i + 1), 235 + i, 0.14, [0.55, 0.4][i], 0.6, "gras", "x_bl_gras_duerr", n=4)

    # ---- Sturm: Windflüchter und Berggras
    for i in range(3):
        conifer("v_sturm_kiefer%d" % (i + 1), 240 + i, [6.0, 4.6, 7.4][i], "x_bl_nadel_sturm", lean=[0.28, 0.4, 0.2][i], wind_dir=wind, bare=0.38, spread=0.3, whorls=[8, 7, 9][i])
    latsche("v_sturm_latsche1", 244, 1.1, "x_bl_nadel_sturm")
    for i in range(3):
        buschel("v_sturm_gras%d" % (i + 1), 250 + i, 0.18, [0.6, 0.42, 0.8][i], 0.6, "gras", "x_bl_gras_sturm", n=5, lean=0.85)

    # ---- Wald: Riesen, Farne, Leuchtpilze
    for i in range(3):
        riesenstamm("v_wald_stamm%d" % (i + 1), 300 + i, hanging=[10, 6, 14][i])
        farn("v_wald_farn%d" % (i + 1), 310 + i, [1.1, 0.75, 1.5][i], "x_bl_farn", n=[9, 8, 11][i])
        pilze("v_wald_pilz%d" % (i + 1), 320 + i, [5, 9, 3][i], [0.42, 0.22, 0.85][i], ["x_glut_pilz", "x_glut_pilz2", "x_glut_pilz"][i], spots=i != 1)
    for i in range(2):
        laubbaum("v_wald_baum%d" % (i + 1), 330 + i, [8.0, 6.4][i], [0.4, 0.3][i], "x_bl_laub_wald", "x_rinde_moos", hang=True, lsize=1.15)
        busch("v_wald_busch%d" % (i + 1), 335 + i, [1.6, 1.1][i], [1.2, 0.85][i], "laub", "x_bl_laub_wald", cards=17)
        buschel("v_wald_gras%d" % (i + 1), 338 + i, 0.16, [0.55, 0.36][i], 0.6, "gras", "x_bl_gras_wald", n=4)
    stein("v_wald_moosfels1", 341, 1.1, "x_fels_moos", 0.7)

    # ---- Gipfel: goldene Höhenflora
    for i in range(3):
        latsche("v_gipfel_latsche%d" % (i + 1), 400 + i, [1.2, 0.9, 1.6][i], "x_bl_nadel_gold", snow=0.35)
        buschel("v_gipfel_gras%d" % (i + 1), 410 + i, 0.18, [0.5, 0.34, 0.66][i], 0.6, "gras", "x_bl_gras_gold", n=5, lean=0.6)
    for i in range(2):
        conifer("v_gipfel_zirbe%d" % (i + 1), 420 + i, [6.4, 5.0][i], "x_bl_nadel_gold", lean=0.12, snow=0.45, bare=0.24, spread=0.3, whorls=9)
        buschel("v_gipfel_blume%d" % (i + 1), 425 + i, 0.16, [0.4, 0.28][i], 0.42, "kraut", "x_bl_kraut_gold", n=4, count=2, spread=0.2)

    # ---- Gruft: Wurzeln, Pilze, bleiche Pflanzen
    for i in range(3):
        wurzeln("v_gruft_wurzel%d" % (i + 1), 500 + i, [4, 6, 3][i], [1.6, 2.2, 1.1][i])
        pilze("v_gruft_pilz%d" % (i + 1), 510 + i, [6, 11, 4][i], [0.3, 0.16, 0.5][i], "x_glut_gruft" if i != 2 else "x_pilzbleich", spots=False)
    farn("v_gruft_bleich1", 520, 0.6, "x_bl_farn_bleich", n=7)
    buschel("v_gruft_bleich2", 521, 0.14, 0.55, 0.45, "kraut", "x_bl_kraut_bleich", n=4)
    busch("v_gruft_bleich3", 522, 0.9, 0.6, "dorn", "x_bl_dorn_bleich", cards=9, twigs=False)

    # ---- Hub: stille Hoffnung
    for i in range(2):
        laubbaum("v_hub_baum%d" % (i + 1), 600 + i, [6.0, 4.4][i], [0.3, 0.22][i], "x_bl_laub_hub", "x_rinde", lsize=1.05)
        busch("v_hub_busch%d" % (i + 1), 610 + i, [1.1, 0.8][i], [0.8, 0.6][i], "laub", "x_bl_laub_hub2", cards=13)
    for i in range(3):
        buschel("v_hub_blume%d" % (i + 1), 620 + i, 0.16, [0.42, 0.3, 0.55][i], 0.46, "kraut", ["x_bl_kraut_weiss", "x_bl_kraut_rot", "x_bl_kraut_weiss"][i], n=4)
    buschel("v_hub_gras1", 630, 0.16, 0.34, 0.55, "gras", "x_bl_gras_hub", n=5)

    # ---- Steine
    for i in range(3):
        stein("v_stein%d" % (i + 1), 700 + i, [0.45, 0.25, 0.8][i], "x_fels", [0.6, 0.5, 0.75][i])

    # ---- Felder-Requisiten
    zaun("v_zaun", 1, False)
    zaun("v_zaun_kaputt", 2, True)
    karren("v_karren", 3, False)
    karren("v_karren_kaputt", 4, True)
    heu("v_heuhaufen1", 1, 1.35, 2.3)
    heu("v_heuhaufen2", 2, 1.0, 1.7)
    ballen("v_ballen", 3)
    scheuche("v_scheuche")
    for i in range(3):
        hof("v_hof%d" % (i + 1), 40 + i, i)
    bruecke("v_steg", 8, 11.6, 3.6)
    for i in range(3):
        schilf("v_schilf%d" % (i + 1), 800 + i, False)
        schilf("v_schilf_tot%d" % (i + 1), 800 + i, True)
    muehle()
    riss()


if __name__ == "__main__":
    alles()
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    export(ALL, OUT)
