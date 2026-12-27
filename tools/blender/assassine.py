"""Assassine (Spielermodell) -> assets/models/assassine/

Grundfigur: MakeHuman (CC0), vorbereitet in assassine_mensch.npz (Haltung und Gewichte passen zum Spielskelett).
Kleidung: sparsame Netze, die dem Körper folgen. Alles Feine (Falten, Nähte, Schnallen, Kettchen) steckt in
einer gemeinsamen 2K-Textur. Umhang und Mantelschöße sind ein eigenes Netz "assassine_stoff", dessen
Gitterpunkte in Godot von scripts/cloth_sim.gd bewegt werden.

Aufruf ohne Fenster:  python3 tools/blender/assassine.py [Zielordner]
Mit Zuschauen:        in Blender unter "Scripting" öffnen und ausführen (leert die geöffnete Datei).
ASS_PX verkleinert Probeläufe. Achsen: z nach oben, Blick nach -y, T-Haltung.
"""
import hashlib
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HIER = os.path.dirname(os.path.abspath(bpy.path.abspath(globals().get("__file__", "//"))))
if os.environ.get("ASS_QUELLE"):
    HIER = os.environ["ASS_QUELLE"]
if bpy.app.background:
    ZIEL = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HIER, "..", "..", "assets", "models", "assassine")
else:
    HIER = os.path.join(os.path.expanduser("~"), "Documents", "Blender", "Projekte", "Assassine")
    ZIEL = HIER
ZIEL = os.path.abspath(ZIEL)
PX = int(os.environ.get("ASS_PX", 2048))
TAU = math.tau
M = np.load(os.path.join(HIER, "assassine_mensch.npz"))
KNOCHEN = [str(k) for k in M["knochen"]]
KV, KF, KW = M["koerper_v"].astype(float), M["koerper_f"], M["koerper_w"].astype(float)
rng = np.random.default_rng(7)


# ================================================================ Rauschen

def _hash(i, j, k, s):
    h = (i * 374761393 + j * 668265263 + k * 1274126177 + s * 974711) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1103515245) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF).astype(np.float32) / float(0xFFFFFF)


def rausch(p, f=1.0, s=0):
    p = np.asarray(p, np.float32) * np.asarray(f, np.float32) + 100.0
    i = np.floor(p).astype(np.int64)
    t = p - i
    t = t * t * (3 - 2 * t)
    r = 0.0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (t[..., 0] if a else 1 - t[..., 0]) * (t[..., 1] if b else 1 - t[..., 1]) * (t[..., 2] if c else 1 - t[..., 2])
                r = r + w * _hash(i[..., 0] + a, i[..., 1] + b, i[..., 2] + c, s)
    return r * 2 - 1


def fbm(p, f=1.0, okt=4, s=0):
    r, a = 0.0, 1.0
    f = np.asarray(f, np.float32)
    for o in range(okt):
        r = r + a * rausch(p, f * 2 ** o, s + o * 17)
        a *= 0.5
    return r / 1.7


def zellen(p, f, s=0):
    """F2-F1 und Zellwert (Ledernarbung, Risse)."""
    p = np.asarray(p, np.float32) * f + 50.0
    i = np.floor(p).astype(np.int64)
    f1 = np.full(p.shape[:-1], 9.0, np.float32)
    f2 = f1.copy()
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                q = i + (a, b, c)
                d = 0.0
                for ax in range(3):
                    d = d + (q[..., ax] + _hash(q[..., 0], q[..., 1], q[..., 2], s + ax * 31) - p[..., ax]) ** 2
                d = np.sqrt(d)
                neu = d < f1
                f2 = np.where(neu, f1, np.minimum(f2, d))
                f1 = np.where(neu, d, f1)
    return f2 - f1


def glatt(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def misch(a, b, t):
    if np.ndim(t) and np.ndim(b) == 1:
        t = t[..., None]
    return a + (np.asarray(b, np.float32) - a) * t


# ================================================================ Körper abtasten

IDX = {k: i for i, k in enumerate(KNOCHEN)}


def gew(*anf):
    return KW[:, [i for k, i in IDX.items() if any(k.startswith(a) for a in anf)]].sum(1)


ARM_L = gew("upperarm_l", "lowerarm_l", "hand_l", "index", "thumb", "middle", "ring", "pinky")
ARM = gew("upperarm", "lowerarm", "hand", "index", "thumb", "middle", "ring", "pinky")
BEIN_L = gew("thigh_l", "calf_l", "foot_l", "ball_l")
KOPF = gew("Head")


def bvh(maske):
    ok = maske[KF].all(1)
    return BVHTree.FromPolygons([Vector(p) for p in KV], [tuple(q) for q in KF[ok]])


BAUM = {
    "rumpf": bvh((ARM < 0.45) & (KOPF < 0.5)),
    "arm": bvh((KV[:, 0] > 0.1) & (gew("Head", "neck") < 0.3)),
    "bein": bvh((KV[:, 0] > -0.002) & (KV[:, 2] < 1.02)),
    "schulter": bvh((KOPF < 0.6) & (np.abs(KV[:, 0]) < 0.5)),
    "kopf": bvh(KV[:, 2] > 1.42),
    "alles": bvh(KV[:, 2] > -9),
}


def strahl(baum, von, zu, sonst):
    d = Vector(zu) - Vector(von)
    h = baum.ray_cast(Vector(von), d.normalized(), d.length)
    return (Vector(h[0]) - Vector(zu)).length if h[0] is not None else sonst


def gauss1(a, s, ax, wrap):
    if s <= 0:
        return a
    r = max(1, int(s * 3))
    k = np.exp(-0.5 * (np.arange(-r, r + 1) / s) ** 2)
    k /= k.sum()
    p = [(0, 0)] * a.ndim
    p[ax] = (r, r)
    b = np.pad(a, p, mode="wrap" if wrap else "edge")
    return np.apply_along_axis(lambda x: np.convolve(x, k, "valid"), ax, b)


class Schlauch:
    """Fläche um eine Achse: Mitte c(t), Richtungen a(t), b(t); Radius = Körper + Auftrag."""

    def __init__(self, baum, mitte, a, b, weit=0.4, nt=40, nw=72, weich=(1.0, 1.5), sonst=0.1, kleinst=0.0):
        self.mitte, self.a, self.b = mitte, a, b
        self.r = np.zeros((nt, nw))
        for i in range(nt):
            t = i / (nt - 1)
            c, A, B_ = (np.array(f(t), float) for f in (mitte, a, b))
            for j in range(nw):
                w = TAU * j / nw
                d = A * math.cos(w) + B_ * math.sin(w)
                self.r[i, j] = strahl(baum, c + d * weit, c, sonst)
        self.r = np.maximum(self.r, kleinst)
        self.r = gauss1(gauss1(self.r, weich[0], 0, False), weich[1], 1, True)

    def radius(self, t, w):
        nt, nw = self.r.shape
        y = np.clip(t, 0, 1) * (nt - 1)
        x = (w / TAU % 1.0) * nw
        i = np.minimum(y.astype(int), nt - 2)
        j = x.astype(int) % nw
        fy, fx = y - i, x - np.floor(x)
        r, k = self.r, (j + 1) % nw
        return (r[i, j] * (1 - fx) + r[i, k] * fx) * (1 - fy) + (r[i + 1, j] * (1 - fx) + r[i + 1, k] * fx) * fy

    def __call__(self, t, w, auf):
        t, w = np.broadcast_arrays(np.asarray(t, float), np.asarray(w, float))
        f = t.ravel()
        u, inv = np.unique(f, return_inverse=True)
        c = np.array([self.mitte(x) for x in u])[inv].reshape(t.shape + (3,))
        A = np.array([self.a(x) for x in u])[inv].reshape(t.shape + (3,))
        B_ = np.array([self.b(x) for x in u])[inv].reshape(t.shape + (3,))
        r = (self.radius(t, w) + auf)[..., None]
        return c + (A * np.cos(w)[..., None] + B_ * np.sin(w)[..., None]) * r


# ================================================================ Teile

TEILE = []
_BKD = None


def koerpergewichte(p, art="alles", k=8):
    """Gewichte vom nächstgelegenen Körperbereich, weich gemittelt."""
    maske = {"alles": np.ones(len(KV), bool), "rumpf": ARM < 0.3, "arm": (KV[:, 0] > 0.12), "bein": (KV[:, 0] > 0) & (KV[:, 2] < 1.1),
             "schulter": KOPF < 0.3, "kopf": KV[:, 2] > 1.4}[art]
    v, w = KV[maske], KW[maske]
    out = np.zeros((len(p), len(KNOCHEN)))
    for a in range(0, len(p), 256):
        d = ((p[a:a + 256, None] - v[None]) ** 2).sum(-1)
        i = np.argpartition(d, k * 3, axis=1)[:, :k * 3]
        g = 1 / (np.take_along_axis(d, i, 1) + 2e-4) ** 1.5
        out[a:a + 256] = (w[i] * g[..., None]).sum(1)
    return fertig(out)


def fertig(w):
    """Höchstens vier Knochen je Ecke."""
    s = np.sort(w, axis=1)[:, -4][:, None]
    w = np.where((w >= s) & (w > 0), w, 0)
    w[w < 0.02 * w.max(1, keepdims=True)] = 0
    return w / w.sum(1, keepdims=True)


def fest(n, **kn):
    w = np.zeros((n, len(KNOCHEN)))
    for k, x in kn.items():
        w[:, IDX[k]] = x
    return w


def teil(name, ecken, flaechen, uv, gewichte, masse, malen, spiegeln=False, dichte=1.0, stoff=False, zusatz=None):
    """uv je Flächenecke in Metern, masse = (Breite, Höhe) des Texturfelds in Metern."""
    TEILE.append(dict(name=name, v=np.asarray(ecken, float), f=[list(q) for q in flaechen], uv=[list(q) for q in uv], w=gewichte,
                      m=masse, malen=malen, spiegeln=spiegeln, dichte=dichte, stoff=stoff, zusatz=zusatz or {}))
    zeigen(TEILE[-1])


def gitter(P, ts, ws, breite, hoehe, rund=True, umkehren=False):
    """Netz aus Punktgitter P[i, j]. Bei rund=True ist die letzte Spalte gleich der ersten."""
    ni, nj = P.shape[:2]
    mj = nj - 1 if rund else nj
    v = P[:, :mj].reshape(-1, 3)
    f, uv = [], []
    for i in range(ni - 1):
        for j in range(nj - 1):
            q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
            if umkehren:
                q = q[::-1]
            f.append([a * mj + b % mj for a, b in q])
            uv.append([(ws[b] * breite, ts[a] * hoehe) for a, b in q])
    return v, f, uv


def rohr(name, S, ts, nw, auf, hoehe, malen, art, w0=0.0, umkehren=False, breite=None, **kw):
    """Umlaufendes Kleidungsstück aus einem Schlauch. auf(t, w, p) = Auftrag in Metern (grob)."""
    ts = np.array(ts, float)
    T, Wn = np.meshgrid(ts, np.linspace(0, 1, nw + 1), indexing="ij")
    Wk = w0 + Wn * TAU
    P = S(T, Wk, auf(T, Wk))
    n = np.linalg.norm(np.diff(P, axis=1), axis=-1).sum(1)
    breite = breite or float(n.mean())
    s0, s1 = ts[0], ts[-1]
    v, f, uv = gitter(P, (ts - s0) / (s1 - s0), np.linspace(0, 1, nw + 1), breite, hoehe, True, umkehren)

    def lage(u, q):  # u, q in 0..1 -> Punkte auf der Fläche
        t = s0 + (s1 - s0) * q
        return S(t, w0 + u * TAU, auf(t, w0 + u * TAU))
    teil(name, v, f, uv, koerpergewichte(v, art), (breite, hoehe), lambda F: malen(F), zusatz={"lage": lage}, **kw)


# ================================================================ Malen

class Feld:
    """Texturfeld eines Teils: x, y in Metern, p im Raum, dazu Farbe, Höhe, Rauheit, Metall, Deckung."""

    def __init__(self, b, h, m, lage):
        self.u, self.q = np.meshgrid((np.arange(b) + 0.5) / b, (np.arange(h) + 0.5) / h)
        self.u, self.q = self.u.astype(np.float32), self.q.astype(np.float32)
        self.x, self.y = self.u * m[0], self.q * m[1]
        self.m = m
        self.px = m[0] / b
        if lage:
            # grob abtasten und strecken: spart Zeit
            n = 48
            U, V = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, n))
            g = lage(U, V).astype(np.float32)
            fx, fy = self.u * (n - 1), self.q * (n - 1)
            i, j = np.minimum(fy.astype(int), n - 2), np.minimum(fx.astype(int), n - 2)
            a, c = (fy - i)[..., None], (fx - j)[..., None]
            self.p = (g[i, j] * (1 - c) + g[i, j + 1] * c) * (1 - a) + (g[i + 1, j] * (1 - c) + g[i + 1, j + 1] * c) * a
        else:
            self.p = np.stack([self.x, self.y, self.x * 0], -1).astype(np.float32)
        s = self.u.shape
        self.farbe = np.zeros(s + (3,), np.float32)
        self.h = np.zeros(s, np.float32)
        self.rau = np.full(s, 0.9, np.float32)
        self.met = np.zeros(s, np.float32)
        self.a = np.ones(s, np.float32)


def leder(F, farbe, maske=None, narbe=0.0006, glanz=0.62, alt=0.6, s=0):
    p = F.p
    z = zellen(p, 210.0, s)
    grob = fbm(p, 9.0, 4, s + 3)
    fein = fbm(p, 60.0, 3, s + 5)
    kn = 1 - np.abs(fbm(p, (26, 26, 40), 3, s + 9))        # Knitterfalten
    kn = glatt(0.86, 1.0, kn)
    h = narbe * glatt(0.0, 0.35, z) - 0.0006 * kn + 0.0006 * grob
    c = np.asarray(farbe, np.float32) * (1 + 0.30 * grob + 0.16 * fein)[..., None]
    c = c * (0.72 + 0.28 * glatt(0.0, 0.3, z))[..., None]
    ab = glatt(0.25, 0.75, grob + 0.5 * fein) * alt
    c = misch(c, np.asarray(farbe) * 1.9 + 0.015, ab * 0.45)
    c = c * (1 - 0.22 * kn)[..., None]
    r = glanz + 0.16 * fein + 0.1 * kn - 0.1 * ab
    return auftragen(F, maske, c, h, r, 0.0)


def tuch(F, farbe, maske=None, faden=0.0034, tief=0.00045, s=0, staub=0.3, alt=0.5):
    x, y, p = F.x, F.y, F.p
    ver = 0.0012 * rausch(p, 45.0, s + 2)
    a = np.sin((x + ver) * TAU / faden)
    b = np.sin((y + ver) * TAU / faden)
    webe = np.maximum(a * np.sign(b), b * np.sign(-a) * 0.9)
    grob = fbm(p, 7.0, 4, s + 3)
    fein = fbm(p, 90.0, 2, s + 7)
    faser = rausch(np.stack([x * 30, y * 420, x * 0], -1), 1.0, s + 8) * 0.5 + rausch(np.stack([x * 420, y * 30, x * 0], -1), 1.0, s + 9) * 0.5
    c = np.asarray(farbe, np.float32) * (1 + 0.28 * grob + 0.14 * fein + 0.22 * faser + 0.10 * webe)[..., None]
    c = misch(c, np.array([0.13, 0.12, 0.105]), np.clip(glatt(0.15, 0.8, grob + 0.4 * fein) * staub * 0.5, 0, 1))
    return auftragen(F, maske, c, tief * webe + 0.0004 * grob, 0.93 + 0.05 * fein, 0.0)


def stahl(F, farbe=(0.20, 0.195, 0.19), maske=None, rost=0.5, s=0):
    p = F.p
    grob = fbm(p, 14.0, 4, s + 3)
    fein = fbm(p, 110.0, 3, s + 5)
    kr = rausch(np.stack([F.x * 40, F.y * 900, F.x * 0], -1), 1.0, s) * 0.5 + rausch(np.stack([F.x * 700 + F.y * 500, F.y * 30, F.x * 0], -1), 1.0, s + 1) * 0.5
    ro = glatt(0.1, 0.55, grob + 0.45 * fein) * rost
    c = np.asarray(farbe, np.float32) * (1 + 0.25 * grob + 0.12 * kr)[..., None]
    c = misch(c, np.array([0.085, 0.045, 0.026]), ro * 0.85)
    beule = 0.0010 * fbm(p, 22.0, 2, s + 11)
    return auftragen(F, maske, c, beule + 0.00012 * kr + 0.0003 * ro * fein, 0.42 + 0.35 * ro + 0.08 * kr, 0.92 - 0.65 * ro)


def auftragen(F, maske, c, h, r, m):
    k = 1.0 if maske is None else np.clip(maske, 0, 1).astype(np.float32)
    kk = k if np.isscalar(k) else k[..., None]
    F.farbe = F.farbe * (1 - kk) + c * kk
    F.h = F.h * (1 - k) + (F.h * (0 if maske is None else 0.35) + h) * k
    F.rau = F.rau * (1 - k) + np.clip(r, 0.05, 1) * k
    F.met = F.met * (1 - k) + m * k
    return F


def dunkel(F, m, k=0.6):
    F.farbe *= (1 - np.clip(m, 0, 1) * k)[..., None]


def kante(d, b, px):
    """Maske eines Streifens: |d| < b mit weicher Kante."""
    return 1 - glatt(b - px, b + px, np.abs(d))


def riemen(F, d, l, b, farbe, dick=0.0032, s=0, naht=True, loecher=0.0):
    """Lederriemen: d = Abstand zur Mittellinie, l = Länge entlang (Meter)."""
    schatten = (1 - glatt(b, b + 0.010, np.abs(d))) * (1 - kante(d, b, F.px))
    dunkel(F, schatten, 0.65)
    m = kante(d, b, F.px)
    leder(F, farbe, m, 0.0005, 0.52, 0.8, s)
    F.h += dick * m * (1 - 0.35 * glatt(b * 0.6, b, np.abs(d)))
    rand = m * glatt(b * 0.72, b * 0.98, np.abs(d))
    F.farbe = misch(F.farbe, np.asarray(farbe) * 2.1 + 0.02, rand * 0.35)
    if naht:
        naehte(F, np.abs(d) - b * 0.72, l, m)
    if loecher:
        q = (l / loecher + 0.5) % 1 - 0.5
        lo = 1 - glatt(0.0015, 0.0028, np.hypot(q * loecher, d))
        F.h -= 0.002 * lo
        dunkel(F, lo, 0.9)
    return m


def naehte(F, d, l, maske=1.0, takt=0.0085, farbe=(0.17, 0.15, 0.115)):
    rille = (1 - glatt(0.0006, 0.0022, np.abs(d))) * maske
    st = rille * glatt(0.18, 0.3, np.abs((l / takt) % 1 - 0.5) * -1 + 0.5)
    F.h += 0.0007 * st - 0.0010 * rille * (1 - st)
    F.farbe = misch(F.farbe, np.asarray(farbe), st * 0.7)
    dunkel(F, rille * (1 - st), 0.5)


def niete(F, d, r=0.004, farbe=(0.24, 0.19, 0.12)):
    m = 1 - glatt(r - F.px, r + F.px, d)
    dunkel(F, (1 - glatt(r, r * 2.0, d)) * (1 - m), 0.6)
    k = np.sqrt(np.clip(1 - (d / r) ** 2, 0, 1))
    auftragen(F, m, np.asarray(farbe, np.float32) * (0.7 + 0.5 * k)[..., None], F.h + 0.0022 * k, 0.42, 0.85)


def schnalle(F, x, y, b, h, dick=0.0035, farbe=(0.25, 0.205, 0.14)):
    """Rahmenschnalle mit Dorn, x/y = Koordinaten relativ zur Mitte."""
    q = np.maximum(np.abs(x) / b, np.abs(y) / h)
    d = np.maximum(np.abs(x) - b, np.abs(y) - h)
    ra = kante(d, dick, F.px)
    dunkel(F, (1 - glatt(dick, dick + 0.006, np.abs(d))) * (1 - ra), 0.6)
    auftragen(F, ra, np.asarray(farbe, np.float32) * (1 + 0.25 * fbm(F.p, 60, 2, 5))[..., None], F.h * 0 + 0.0055 + 0.0015 * (1 - np.abs(d) / dick), 0.4, 0.9)
    do = kante(y, 0.0018, F.px) * (x > -b) * (x < b * 1.05)
    auftragen(F, do, np.asarray(farbe, np.float32) * np.ones(F.u.shape + (3,), np.float32), F.h * 0 + 0.006, 0.4, 0.9)


def falten(F, staerke, f, s=0, okt=3):
    """Stofffalten als Höhe, dazu leichte Schattierung."""
    n = fbm(F.p, f, okt, s)
    k = 1 - 2 * np.abs(n)
    F.h += staerke * k
    F.farbe *= (1 + 0.28 * np.clip(k, -1, 1))[..., None]


def schmutz(F, m, farbe=(0.115, 0.098, 0.078), s=0):
    n = fbm(F.p, 30.0, 4, s + 40)
    k = np.clip(glatt(0.0, 0.6, m + 0.35 * n), 0, 1)
    F.farbe = misch(F.farbe, np.asarray(farbe) * (1 + 0.3 * n)[..., None], k * 0.75) if False else F.farbe + (np.asarray(farbe, np.float32) * (1 + 0.3 * n)[..., None] - F.farbe) * (k * 0.75)[..., None]
    F.rau = F.rau + (0.97 - F.rau) * k
    F.met *= 1 - 0.8 * k
    F.h += 0.0006 * k * n


# Farben: verrußtes Leder, aschgraues Tuch, stumpfer Stahl
SCHWARZLEDER = (0.040, 0.033, 0.029)
BRAUNLEDER = (0.082, 0.050, 0.031)
RIEMEN = (0.066, 0.042, 0.027)
UMHANG = (0.026, 0.026, 0.028)
WAMS = (0.043, 0.035, 0.030)
BINDE = (0.105, 0.088, 0.070)
HOSE = (0.047, 0.043, 0.039)


# ================================================================ Kleidungsstücke

def reihe(xs, ys):
    xs, ys = np.array(xs, float), np.array(ys, float)
    o = np.argsort(xs)
    return lambda x: np.interp(x, xs[o], ys[o])


def z_achse(z0, z1, xm, ym):
    fx, fy = reihe(*zip(*xm)), reihe(*zip(*ym))
    return lambda t: (float(fx(z0 + (z1 - z0) * t)), float(fy(z0 + (z1 - z0) * t)), z0 + (z1 - z0) * t)


HINTEN, LINKS = (lambda t: (0, 1, 0)), (lambda t: (1, 0, 0))
RZ = (0.80, 1.48)
FORM = {}


def formen():
    FORM["rumpf"] = Schlauch(BAUM["rumpf"], z_achse(*RZ, [(0, 0), (9, 0)], [(0.8, 0.03), (1.0, 0.03), (1.2, 0.02), (1.48, 0.035)]), HINTEN, LINKS,
                             nt=44, nw=80, weich=(1.6, 1.6), sonst=0.13)
    # Oberkante: Schultern nicht einsinken lassen
    FORM["arm"] = Schlauch(BAUM["arm"], lambda t: (0.13 + 0.65 * t, 0.066, 1.441), lambda t: (0, 0, -1), lambda t: (0, -1, 0), 0.25,
                           nt=60, nw=48, weich=(1.6, 1.4), sonst=0.06)
    FORM["bein"] = Schlauch(BAUM["bein"], z_achse(1.0, 0.05, [(0.05, 0.089), (0.53, 0.089), (0.85, 0.100), (1.0, 0.085)],
                                                  [(0.05, 0.028), (0.2, 0.030), (0.40, 0.020), (0.53, 0.004), (0.9, 0.02), (1.0, 0.03)]), HINTEN, LINKS, 0.3,
                            nt=70, nw=48, weich=(1.6, 1.4), sonst=0.085)
    FORM["fuss"] = Schlauch(BAUM["bein"], lambda t: (0.089, 0.085 - 0.30 * t, float(np.interp(t, [0, 0.35, 0.6, 1], [0.065, 0.062, 0.05, 0.042]))),
                            lambda t: (0, 0, -1), LINKS, 0.055, nt=40, nw=40, weich=(1.2, 1.4), sonst=0.012)
    k = Schlauch(BAUM["kopf"], z_achse(1.46, 1.68, [(0, 0), (9, 0)], [(1.46, 0.02), (1.53, 0.0), (1.6, -0.03), (1.68, -0.035)]), HINTEN, LINKS, 0.2,
                 nt=48, nw=72, weich=(0, 0), sonst=0.07)
    k.r = np.minimum(k.r, 0.125)
    w = gauss1(gauss1(k.r, 1.5, 0, False), 2.0, 1, True)
    k.r = gauss1(gauss1(np.maximum(k.r, w), 0.8, 0, False), 1.0, 1, True)
    FORM["hals"] = k
    h = Schlauch(BAUM["kopf"], z_achse(1.48, 1.875, [(0, 0), (9, 0)], [(1.48, 0.015), (1.6, -0.012), (1.875, -0.025)]), HINTEN, LINKS, 0.24,
                 nt=48, nw=72, weich=(0, 0), sonst=0.0)
    h.r = np.minimum(h.r, 0.13)
    h.r = gauss1(gauss1(h.r, 2.4, 0, False), 4.0, 1, True)
    FORM["haube"] = h


def tz(z, a, b):
    return (np.asarray(z, float) - a) / (b - a)


def vorn(w):
    """1 vorne, 0 hinten (w = 0 ist hinten)."""
    return 0.5 - 0.5 * np.cos(w)


def drehsinn(S, ts):
    c0, c1 = np.array(S.mitte(float(ts[0]))), np.array(S.mitte(float(ts[-1])))
    A, B_ = np.array(S.a(0), float), np.array(S.b(0), float)
    return float(np.dot(np.cross(B_, c1 - c0), A)) < 0      # True: Flächen umdrehen


# ---------------------------------------------------------------- Kopf

def netzstueck(faces_ok, v, f, uv, fu, w):
    ids = np.unique(np.concatenate([f[i] for i in faces_ok]))
    neu = {int(a): i for i, a in enumerate(ids)}
    F_, U = [], []
    for i in faces_ok:
        q, u = [], []
        for a, b in zip(f[i], fu[i]):
            if neu[int(a)] in q:
                continue
            q.append(neu[int(a)])
            u.append(uv[b])
        F_.append(q)
        U.append(u)
    return v[ids].copy(), F_, U, (w[ids] if w is not None else None)


def bild_lesen(name):
    im = bpy.data.images.load(os.path.join(HIER, name))
    b, h = im.size
    a = np.empty(b * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    a = a.reshape(h, b, 4)[..., :3]
    return np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)      # linear


def abtasten(bild, u, v):
    h, b = bild.shape[:2]
    x, y = np.clip(u * b - 0.5, 0, b - 1.001), np.clip(v * h - 0.5, 0, h - 1.001)
    i, j = y.astype(int), x.astype(int)
    a, c = (y - i)[..., None], (x - j)[..., None]
    return (bild[i, j] * (1 - c) + bild[i, j + 1] * c) * (1 - a) + (bild[i + 1, j] * (1 - c) + bild[i + 1, j + 1] * c) * a


def kopf():
    v, f, uv, fu, w = M["spar_v"].astype(float), M["spar_f"], M["spar_uv"], M["spar_fu"], M["spar_w"].astype(float)
    ok = [i for i, q in enumerate(f) if v[q][:, 2].max() > 1.625 and v[q][:, 1].min() < -0.035 and w[q][:, IDX["Head"]].min() > 0.5 and abs(v[q][:, 0]).min() < 0.075]
    V, F_, U, W_ = netzstueck(ok, v, f, uv, fu, w)
    alle = np.array([u for q in U for u in q])
    lo, hi = alle.min(0) - 0.004, alle.max(0) + 0.004
    masse = ((hi - lo)[0] * 1.0, (hi - lo)[1] * 1.0)
    U = [[(u[0] - lo[0], u[1] - lo[1]) for u in q] for q in U]

    def malen(F):
        haut = bild_lesen("assassine_haut.jpg")
        c = abtasten(haut, lo[0] + F.x, lo[1] + F.y)
        g = c.mean(-1, keepdims=True)
        F.farbe = ((c * 0.6 + g * 0.4) * np.array([0.27, 0.225, 0.205])).astype(np.float32)
        # Ruß um die Augen (Augen liegen im Texturfeld symmetrisch zur Mitte)
        F.h = 0.0011 * (gauss1(gauss1(g[..., 0], 1, 0, False), 1, 1, False) - g[..., 0].mean()) * 3
        n = fbm(F.p, 90.0, 4, 3)
        for au in AUGENFELD:
            d = np.hypot((F.x + lo[0] - au[0]) / 0.040, (F.y + lo[1] - au[1]) / 0.034)
            dunkel(F, (1 - glatt(0.35, 1.5, d + 0.35 * n)), 0.80)
        F.farbe *= (1 + 0.18 * n)[..., None]
        F.rau[:] = 0.58 + 0.1 * n
    # Wo liegen die Augen in der Textur?
    AUGENFELD.clear()
    for s in (1, -1):
        m = np.array([s * 0.033, -0.118, 1.688])
        i = np.argsort(((v[f].mean(1) - m) ** 2).sum(1))[:6]
        AUGENFELD.append(uv[fu[i]].reshape(-1, 2).mean(0))
    teil("kopf", V, F_, U, fertig(W_), masse, malen, dichte=0.50)
    # Augen: nur die sichtbare Vorderseite
    v, f, uv, fu = M["auge_v"].astype(float), M["auge_f"], M["auge_uv"], M["auge_fu"]
    m = np.array([v[v[:, 0] > 0].mean(0), v[v[:, 0] < 0].mean(0)])
    ok = [i for i, q in enumerate(f) if v[q][:, 0].mean() > 0 and v[q][:, 1].mean() < m[0][1] - 0.002]
    V, F_, U, _ = netzstueck(ok, v, f, uv, fu, None)
    a = np.array([u for q in U for u in q])
    lo2, hi2 = a.min(0) - 0.01, a.max(0) + 0.01
    U = [[tuple((np.array(u) - lo2) * 0.05) for u in q] for q in U]

    def augen(F):
        F.farbe = abtasten(bild_lesen("assassine_auge.jpg"), lo2[0] + F.x / 0.05, lo2[1] + F.y / 0.05).astype(np.float32) * 0.30
        F.rau[:] = 0.12
    teil("auge", V, F_, U, fest(len(V), Head=1.0), tuple((hi2 - lo2) * 0.05), augen, spiegeln=True, dichte=0.9)


AUGENFELD = []


def maske():
    S = FORM["hals"]
    zs = [1.475, 1.495, 1.525, 1.56, 1.595, 1.628, 1.655, 1.668]

    def auf(t, w):
        z = 1.46 + 0.22 * t
        v = vorn(w)
        wulst = 0.034 * (1 - glatt(1.50, 1.575, z)) * glatt(0.25, 0.65, v) + 0.0075      # im Nacken flach, sonst drückt es durch
        return wulst + 0.013 * np.exp(-((w - math.pi) / 0.42) ** 2) * glatt(1.60, 1.645, z) + 0.006 * np.sin(w * 3 + z * 90) * (1 - glatt(1.52, 1.58, z)) 
    ts = tz(zs, 1.46, 1.68)

    def flaeche(t, w, a):     # Oberkante fällt zu den Seiten hin ab
        z = t - 0.16 * glatt(0.55, 1.0, t) * (1 - vorn(w)) ** 0.8
        return S(z, w, a)
    H = type("H", (), {"__call__": lambda s, t, w, a: flaeche(np.asarray(t), np.asarray(w), a), "mitte": staticmethod(S.mitte), "a": staticmethod(S.a), "b": staticmethod(S.b)})()

    def malen(F):
        tuch(F, BINDE, None, 0.0030, 0.0005, 11, 0.5)
        # gewickelte Bahnen, quer mit leichter Neigung
        q = F.y + 0.010 * np.sin(F.u * TAU) + 0.004 * fbm(F.p, 14, 3, 5)
        for y0, st in ((0.052, 1), (0.083, 1), (0.112, 1), (0.146, 0.7), (0.178, 0.7)):
            d = q - y0
            F.h += 0.0032 * st * glatt(0.0, 0.0015, d) * np.exp(-np.clip(d, 0, 1) * 55)
            dunkel(F, np.exp(-np.abs(d - 0.0) * 260) * (d < 0.001), 0.6)
        falten(F, 0.0032, (13, 13, 46), 21)
        schmutz(F, 0.25 - F.q * 0.5, (0.06, 0.05, 0.042), 3)
        F.farbe = misch(F.farbe, np.asarray(UMHANG), 1 - glatt(0.15, 0.27, np.minimum(F.u, 1 - F.u)))    # hinten wie die Kapuze
    rohr("maske", H, ts, 14, auf, 0.215, malen, "kopf", umkehren=drehsinn(S, ts), dichte=1.1)


def haube():
    S = FORM["haube"]
    zs = np.array([1.440, 1.52, 1.58, 1.64, 1.69, 1.727, 1.757, 1.781, 1.806, 1.830, 1.843])
    luecke = reihe([1.40, 1.46, 1.53, 1.585, 1.64, 1.69, 1.725, 1.752, 1.775, 1.795, 1.9], [1.0, 0.90, 0.80, 0.82, 0.84, 0.80, 0.68, 0.48, 0.24, 0.0, 0.0])
    nu = 14
    U1 = np.linspace(-1, 1, nu + 1)
    U1 = np.sign(U1) * np.abs(U1) ** 0.9

    def ort(u, z, tief=0.0):
        """u = -1..1 von Kante zu Kante über den Hinterkopf."""
        g = luecke(z)
        w = TAU + u * (math.pi - g) * (1 - 0.04 * tief)
        rand = glatt(0.55, 1.0, np.abs(u))
        oben = glatt(1.64, 1.76, z) * (1 - glatt(1.79, 1.85, z))
        a = 0.019 + (0.026 + 0.010 * glatt(0.55, 0.1, np.abs(u))) * (1 - glatt(1.46, 1.58, z)) + rand * (0.012 + 0.044 * oben) + 0.022 * (1 - np.abs(u)) * glatt(1.62, 1.74, z) * (1 - glatt(1.78, 1.86, z))
        a = a + 0.005 * np.sin(u * 9 + z * 40) * (1 - glatt(1.60, 1.75, z))
        a = a - 0.030 * tief
        return S(tz(z, 1.48, 1.875), w, a)
    Us = np.concatenate([[U1[0]], U1, [U1[-1]]])
    tf = np.concatenate([[1.0], np.zeros(nu + 1), [1.0]])
    P = np.stack([ort(Us, np.full_like(Us, z), tf) for z in zs])
    # Spitze schließen
    for i in range(len(zs)):          # Zipfel sinkt nach hinten
        P[i, :, 1] += 0.030 * glatt(1.77, 1.85, zs[i])
    P[-1] = P[-1].mean(0) + (P[-1] - P[-1].mean(0)) * 0.05 + np.array([0, 0.004, 0.002])
    n = P.shape[1]
    xs = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[4], axis=0), axis=-1))])
    ys = (zs - zs[0]) / (zs[-1] - zs[0])
    v, f, uv = gitter(P, ys, xs / xs[-1], xs[-1], 0.44, False, True)
    q = koerpergewichte(v, "kopf") * 0
    k = glatt(1.50, 1.60, v[:, 2])
    un = koerpergewichte(v, "schulter")
    q = un * (1 - k)[:, None]
    q[:, IDX["Head"]] += k
    uu = np.interp

    def lage(u, qq):
        s = np.interp(u, xs / xs[-1], Us)
        return ort(s, zs[0] + qq * (zs[-1] - zs[0]))

    def malen(F):
        tuch(F, UMHANG, None, 0.0036, 0.0005, 31, 0.35)
        s = np.interp(F.u, xs / xs[-1], Us)
        falten(F, 0.0050, (9, 9, 5), 41)
        falten(F, 0.0030, (24, 24, 12), 43)
        # umgenähter Saum an der Gesichtsöffnung, Scheitelnaht
        d = (1 - np.abs(s)) * 0.26
        F.h += 0.0022 * (1 - glatt(0.014, 0.018, d))
        naehte(F, d - 0.0165, F.y)
        naehte(F, s * 0.26, F.y)
        F.farbe = misch(F.farbe, np.array([0.085, 0.08, 0.074]), (1 - glatt(0.0, 0.010, d)) * 0.5)
        schmutz(F, 0.05 - F.q * 0.5, (0.075, 0.066, 0.056), 5)
    teil("haube", v, f, uv, fertig(q), (xs[-1], 0.44), malen, dichte=0.95, zusatz={"lage": lage})


def ueberwurf():
    """Kragen der Kapuze über den Schultern."""
    C = np.array([0, 0.03, 1.33])
    nw, ph = 22, [0.30, 0.44, 0.60, 0.76, 0.90, 1.0]
    baum = BAUM["schulter"]
    n1, n2 = 30, 96
    R = np.zeros((n1, n2))
    ende = lambda w: 1.24 + 0.52 * np.abs(np.cos(w)) ** 1.5 + 0.03 * np.sin(5 * w)       # Winkel von oben, seitlich kürzer
    for i in range(n1):
        for j in range(n2):
            w = TAU * j / n2
            fi = 0.22 + (ende(w) - 0.22) * i / (n1 - 1)
            d = np.array([math.sin(fi) * math.sin(w) * 1.0, math.sin(fi) * math.cos(w), math.cos(fi)])
            R[i, j] = strahl(baum, C + d * 0.36, C, 0.16)
    R = np.minimum(R, 0.345)
    R = gauss1(gauss1(R, 2.0, 0, False), 2.6, 1, True)

    def ort(s, w, auf=0.022):
        s, w = np.broadcast_arrays(np.asarray(s, float), np.asarray(w, float))
        fi = 0.22 + (ende(w) - 0.22) * s
        y = np.clip(s, 0, 1) * (n1 - 1)
        x = (w / TAU % 1) * n2
        i, j = np.minimum(y.astype(int), n1 - 2), x.astype(int) % n2
        a, c = y - i, x - np.floor(x)
        r = (R[i, j] * (1 - c) + R[i, (j + 1) % n2] * c) * (1 - a) + (R[i + 1, j] * (1 - c) + R[i + 1, (j + 1) % n2] * c) * a
        r = r + auf + 0.012 * s + 0.007 * np.sin(w * 7 + 1) * s
        return C + np.stack([np.sin(fi) * np.sin(w), np.sin(fi) * np.cos(w), np.cos(fi)], -1) * r[..., None]
    ss = [0.02, 0.22, 0.42, 0.62, 0.82, 1.0]
    P = np.stack([ort(s, np.linspace(0, TAU, nw + 1)) for s in ss])
    breite = 1.15
    v, f, uv = gitter(P, 1 - np.array(ss), np.linspace(0, 1, nw + 1), breite, 0.30, True, False)

    def malen(F):
        tuch(F, UMHANG, None, 0.0036, 0.0005, 51, 0.4)
        w = F.u * TAU
        s = 1 - F.q
        x = F.x
        # Fallfalten laufen vom Hals nach außen
        n = fbm(np.stack([np.sin(w) * 1.0, np.cos(w) * 1.0, s * 0.25], -1), 3.2, 3, 61)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0065 * k * glatt(0.05, 0.5, s)
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0025, 22, 63)
        # ausgefranster Saum: Transparenz im Stoffteil, hier nur Färbung und Naht
        naehte(F, F.y - 0.022, x)
        F.farbe = misch(F.farbe, np.array([0.080, 0.074, 0.066]), (1 - glatt(0.0, 0.014, F.y + 0.004 * fbm(F.p, 60, 2, 3))) * 0.6)
        schmutz(F, 0.02 + 0.25 * s, (0.075, 0.066, 0.056), 7)
        # Schließe vorne: zwei Scheiben mit Kette
        for sx in (-1, 1):
            niete(F, np.hypot((F.u - 0.5) * breite - sx * 0.040, F.y - 0.232), 0.0135, (0.22, 0.18, 0.115))
            niete(F, np.hypot((F.u - 0.5) * breite - sx * 0.040, F.y - 0.232), 0.0055, (0.30, 0.25, 0.17))
        X = (F.u - 0.5) * breite
        ke = np.abs(F.y - 0.232 + 0.010 * (1 - (X / 0.03) ** 2))
        m = (ke < 0.0032) * (np.abs(X) < 0.030) * (np.abs(((X / 0.0062) % 1) - 0.5) < 0.40)
        auftragen(F, m, np.full(F.u.shape + (3,), 0.22, np.float32) * np.array([1, 0.85, 0.58], np.float32), 0.003, 0.4, 0.9)
    teil("ueberwurf", v, f, uv, koerpergewichte(v, "schulter", 10), (breite, 0.30), malen, dichte=0.9,
         zusatz={"lage": lambda u, q: ort(1 - q, u * TAU)}, spiegeln=False)


# ---------------------------------------------------------------- Rumpf

def rumpfauf(t, w):
    z = RZ[0] + (RZ[1] - RZ[0]) * t
    # Unter dem Umhang liegt das Wams an den Schulterblättern dünner, sonst drückt es beim Beugen durch
    flach = 0.011 * glatt(1.20, 1.29, z) * glatt(0.55, 0.30, vorn(w))
    return 0.012 + 0.020 * (1 - glatt(0.82, 0.98, z)) + 0.004 * np.sin(w * 4) * (1 - glatt(0.84, 0.97, z)) - flach


def wams():
    S = FORM["rumpf"]
    ts = tz([0.825, 0.90, 0.965, 1.03, 1.10, 1.18, 1.26, 1.34, 1.42], *RZ)

    def malen(F):
        z = 0.825 + (1.42 - 0.825) * F.q
        X = (F.u - 0.5) * F.m[0]          # 0 = vorne Mitte
        leder(F, WAMS, None, 0.0006, 0.66, 0.7, 71)
        falten(F, 0.0022, (10, 10, 26), 73)
        # Steppbahnen am Rumpf
        q = np.abs(((X + 0.02 * np.sin(z * 6)) / 0.052) % 1 - 0.5) * 0.052
        polster = glatt(0, 0.018, 0.026 - q)
        F.h -= 0.0038 * (1 - glatt(0.0, 0.009, 0.026 - q))
        dunkel(F, 1 - glatt(0.0, 0.004, 0.026 - q), 0.45)
        naehte(F, 0.026 - q - 0.0025, F.y)
        # Schnürung vorne
        sp = kante(X, 0.010, F.px)
        dunkel(F, sp, 0.8)
        F.h -= 0.003 * sp
        for sx in (-1, 1):
            b = kante(X - sx * 0.021, 0.0105, F.px)
            leder(F, SCHWARZLEDER, b, 0.0005, 0.55, 0.8, 75)
            F.h += 0.0018 * b
            naehte(F, X - sx * 0.029, F.y)
            yy = (F.y / 0.030) % 1 - 0.5
            niete(F, np.hypot(X - sx * 0.020, yy * 0.030), 0.0032, (0.20, 0.16, 0.10))
        ph = (F.y / 0.030) % 1
        for sg in (-1, 1):
            d = X - sg * (ph - 0.5) * 0.040
            m = kante(d, 0.0022, F.px) * (np.abs(X) < 0.021)
            auftragen(F, m, np.full(F.u.shape + (3,), 1, np.float32) * np.array([0.11, 0.09, 0.066], np.float32), 0.0035, 0.8, 0.0)
        # Schräger Brustgurt für die Wurfmesser und Gegengurt (um den Körper herum)
        for a, z0, b, sd in ((1, 1.235, 0.021, 81), (-1, 1.225, 0.013, 83)):
            d = (z - (z0 + a * 0.155 * np.sin(F.u * TAU - math.pi) * -1)) * 0.80
            riemen(F, d, X, b, RIEMEN, 0.004, sd, True, 0.03 if a < 0 else 0)
        # Saum unten
        naehte(F, F.y - 0.014, X)
        schmutz(F, 0.25 - 3.0 * (z - 0.825), s=9)
    rohr("wams", S, ts, 18, rumpfauf, 0.595, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.92)


def guertel():
    S = FORM["rumpf"]
    g = 0.030
    ts = tz([1.000 - g, 1.003 - g, 1.0 + g - 0.003, 1.0 + g], *RZ)
    ts = tz([0.985 - g, 0.988 - g, 0.985 + g - 0.003, 0.985 + g], *RZ)

    def auf(t, w):
        i = np.abs(t - tz(0.985, *RZ)) * (RZ[1] - RZ[0])
        return rumpfauf(t, w) + np.where(i > g - 0.0015, 0.004, 0.014)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        y = F.y - F.m[1] / 2
        leder(F, RIEMEN, None, 0.0006, 0.5, 0.9, 91)
        naehte(F, np.abs(y) - 0.026, X)
        d = np.abs(np.abs(y) - 0.029)
        F.farbe = misch(F.farbe, np.array(RIEMEN) * 2.2 + 0.02, (1 - glatt(0.0, 0.006, d)) * 0.4)
        q = ((X / 0.055) % 1 - 0.5) * 0.055
        niete(F, np.where(np.abs(X) > 0.09, np.hypot(q, y), 1), 0.0062)
        for xx in (0.052, 0.076):
            lo = 1 - glatt(0.002, 0.0034, np.hypot(X - xx, y))
            dunkel(F, lo, 0.9)
            F.h -= 0.002 * lo
        schnalle(F, X, y, 0.024, 0.027, 0.0042)
    rohr("guertel", S, ts, 18, auf, 0.066, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


def rahmen(S, z, w, auf):
    """Ort, Außenrichtung und Tangente auf der Rumpffläche."""
    t = float(tz(z, *RZ))
    p = S(t, w, rumpfauf(np.array(t), np.array(w)) + auf)
    d = 1e-2
    a = S(t, w + d, rumpfauf(np.array(t), np.array(w + d)) + auf) - p
    b = S(t + d, w, rumpfauf(np.array(t + d), np.array(w)) + auf) - p
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    n = np.cross(b, a)
    if np.dot(n, p - np.array(S.mitte(t))) < 0:
        n = -n
    n /= np.linalg.norm(n)
    up = np.array([0, 0, 1.0]) - n * n[2]
    up /= np.linalg.norm(up)
    return p, n, up


def quader(o, X, Y, Z, b, h, t, zu=0.8, oben=0.0):
    """Kasten ohne Rückseite: b x h auf der Fläche, t nach außen; Vorderseite um "zu" kleiner."""
    v = []
    for k, (s, d) in enumerate(((1.0, 0.0), (zu, t))):
        for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            v.append(o + X * x * b / 2 * s + Y * y * h / 2 * s + Z * (d + (oben if (k and y > 0) else 0)))
    f = [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
    B_, H = b + 2 * t, h + 2 * t
    k = [(0, 0), (B_, 0), (B_, H), (0, H), (t, t), (t + b, t), (t + b, t + h), (t, t + h)]
    return v, f, [[k[i] for i in q] for q in f], (B_, H)


def sammle(name, stuecke, masse, malen, gewicht, dichte):
    V, F_, U, G = [], [], [], []
    for (v, f, uv), g in zip(stuecke, gewicht):
        n = len(V)
        V += list(v)
        F_ += [[i + n for i in q] for q in f]
        U += uv
        G += [g] * len(v)
    if np.linalg.det(np.eye(3)) < 0:
        pass
    teil(name, V, F_, U, np.array(G), masse, malen, dichte=dichte)


def taschen():
    S = FORM["rumpf"]
    st, gw, masse = [], [], None
    for w, z, k in ((1.45, 0.955, 1.0), (0.85, 0.950, 0.85), (-1.05, 0.955, 1.0), (-1.75, 0.95, 0.8)):
        p, n, up = rahmen(S, z, w, 0.012)
        X = np.cross(up, n)
        v, f, uv, m = quader(p, X, up, n, 0.088, 0.100, 0.034, 0.86)
        if k != 1.0:
            v = [p + (q - p) * k for q in v]
        st.append((v, f, uv))
        gw.append(koerpergewichte(p[None], "rumpf")[0])
        masse = m

    def malen(F):
        x, y = F.x - F.m[0] / 2, F.y - F.m[1] / 2
        leder(F, BRAUNLEDER, None, 0.0006, 0.6, 0.9, 101)
        d = np.maximum(np.abs(x) - 0.040, np.abs(y) - 0.046)
        naehte(F, d + 0.004, x + y)
        F.farbe = misch(F.farbe, np.array(BRAUNLEDER) * 2.0 + 0.02, (1 - glatt(0.0, 0.004, np.abs(d))) * 0.5)
        # Klappe
        ky = y - (0.002 + 0.55 * np.abs(x) ** 1.0 * 0.35)
        dunkel(F, np.exp(-np.clip(-ky, 0, 1) * 160) * (ky < 0), 0.75)
        F.h += 0.0030 * glatt(-0.001, 0.001, ky)
        naehte(F, ky - 0.006, x)
        riemen(F, x, y, 0.0085, SCHWARZLEDER, 0.003, 103)
        schnalle(F, x, y + 0.012, 0.011, 0.008, 0.0022)
        schmutz(F, -0.1 - y * 4, s=11)
    sammle("taschen", st, masse, malen, gw, 0.8)


def messer():
    """Wurfmesser am Brustgurt: Scheide und Griff."""
    S = FORM["rumpf"]
    st, gw = [], []
    for i, w in enumerate((3.24, 3.52, 3.80, 4.08)):
        z = 1.235 + 0.155 * math.sin(w - math.pi) * -1
        p, n, up = rahmen(S, z, w, 0.006)
        q = up * math.cos(0.5) + np.cross(up, n) * math.sin(0.5) * -1
        X = np.cross(q, n)
        v, f, uv = [], [], []
        #        Lage, halbe Breite, Dicke
        prof = [(-0.066, 0.003, 0.003), (-0.045, 0.011, 0.006), (0.022, 0.0135, 0.008), (0.026, 0.0075, 0.012), (0.074, 0.006, 0.012), (0.086, 0.010, 0.013), (0.092, 0.006, 0.009)]
        for y, b, d in prof:
            v += [p + q * y - X * b, p + q * y + n * d, p + q * y + X * b]
        for k in range(len(prof) - 1):
            for s in (0, 1):
                f.append([k * 3 + s, k * 3 + s + 1, k * 3 + s + 4, k * 3 + s + 3])
                y0, y1 = prof[k][0] + 0.066, prof[k + 1][0] + 0.066
                x0, x1 = 0.018 * s, 0.018 * (s + 1)
                uv.append([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
        st.append((v, f, uv))
        gw.append(koerpergewichte(p[None], "rumpf")[0])

    def malen(F):
        x, y = F.x - 0.018, F.y - 0.066
        leder(F, SCHWARZLEDER, None, 0.0004, 0.5, 0.9, 111)
        naehte(F, np.abs(x) - 0.013, y)
        gr = (y > 0.026) * (y < 0.078)
        leder(F, (0.055, 0.030, 0.018), gr * 1.0, 0.0004, 0.6, 0.8, 113)
        F.h += gr * 0.0012 * np.abs(np.sin((y + 0.25 * x) * 420))
        dunkel(F, gr * (np.abs(np.sin((y + 0.25 * x) * 420)) < 0.35), 0.5)
        stahl(F, (0.24, 0.22, 0.19), ((y > 0.076) | ((y > 0.018) & (y < 0.028))) * 1.0, 0.5, 115)
        stahl(F, (0.2, 0.19, 0.18), (y < -0.048) * 1.0, 0.5, 117)
    sammle("messer", st, (0.036, 0.158), malen, gw, 1.0)


# ---------------------------------------------------------------- Arme und Beine (links, rechts wird gespiegelt)

def ta(x):
    return (np.asarray(x, float) - 0.13) / 0.65


def aermel():
    S = FORM["arm"]
    ts = ta([0.16, 0.22, 0.29, 0.36, 0.415, 0.45, 0.48, 0.515, 0.55])

    def auf(t, w):
        x = 0.13 + 0.65 * t
        b = np.exp(-((x - 0.34) / 0.10) ** 2)
        return 0.011 + 0.008 * b + 0.004 * np.sin(x * 120 + 1.2 * np.sin(w)) * glatt(0.30, 0.42, x) + 0.004 * b * np.sin(w * 3 + x * 30)

    def malen(F):
        x = 0.16 + 0.39 * F.q
        w = F.u * TAU
        tuch(F, WAMS, None, 0.0032, 0.0005, 121, 0.35)
        n = fbm(np.stack([np.sin(w) * 0.5, np.cos(w) * 0.5, x * 9], -1), 3.0, 3, 123)
        k = 1 - 2 * np.abs(n)
        sta = 0.35 + 0.65 * np.exp(-((x - 0.45) / 0.09) ** 2)
        F.h += 0.0055 * k * sta
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1) * sta)[..., None]
        falten(F, 0.0018, 26, 125)
        # Lederriemen um den Oberarm
        for x0 in (0.300, 0.332):
            riemen(F, x - x0, F.x, 0.0085, RIEMEN, 0.0032, 127)
        schnalle(F, F.x - F.m[0] * 0.62, F.y - (0.300 - 0.16), 0.009, 0.010, 0.0022)
        schnalle(F, F.x - F.m[0] * 0.62, F.y - (0.332 - 0.16), 0.009, 0.010, 0.0022)
        schmutz(F, -0.15 + 0 * x, s=13)
    rohr("aermel", S, ts, 10, auf, 0.39, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.95)


def armschiene():
    S = FORM["arm"]
    ts = ta([0.492, 0.496, 0.545, 0.61, 0.675, 0.735, 0.752])
    f = reihe([0.49, 0.494, 0.545, 0.61, 0.675, 0.735, 0.752, 0.8], [0.004, 0.026, 0.021, 0.018, 0.016, 0.016, 0.019, 0.019])

    def auf(t, w):
        return f(0.13 + 0.65 * t)

    def malen(F):
        x = 0.492 + 0.26 * F.q
        w = F.u * TAU
        leder(F, SCHWARZLEDER, None, 0.0006, 0.55, 0.9, 131)
        falten(F, 0.0012, 18, 133)
        # drei Stahlschienen außen, oben liegt bei w = pi
        for k, w0 in enumerate((math.pi - 0.95, math.pi, math.pi + 0.95)):
            d = np.maximum(np.abs(w - w0) * 0.046 - 0.0165, np.maximum(0.512 - x, x - 0.722 + 0.8 * np.abs(w - w0) * 0.02))
            m = 1 - glatt(-F.px, F.px, d)
            dunkel(F, (1 - glatt(0, 0.007, d)) * (1 - m), 0.75)
            stahl(F, (0.17, 0.165, 0.16), m, 0.55, 135 + k)
            F.h += m * 0.0045 * glatt(0.0, 0.0035, -d) + m * 0.0022 * np.exp(-(np.abs(w - w0) * 0.046 / 0.004) ** 2)
            F.farbe = misch(F.farbe, np.array([0.42, 0.41, 0.39]), m * (1 - glatt(0.0, 0.003, -d)) * 0.55)
            for x0 in (0.523, 0.710):
                niete(F, np.hypot((w - w0) * 0.046, x - x0), 0.0036, (0.26, 0.21, 0.13))
        for x0 in (0.548, 0.615, 0.682):
            m = riemen(F, x - x0, F.x, 0.0075, RIEMEN, 0.0038, 141)
            schnalle(F, F.x - F.m[0] * 0.18, x - x0, 0.0085, 0.0095, 0.0022)
        for x0 in (0.4985, 0.7465):
            naehte(F, x - x0, F.x)
        schmutz(F, -0.12 + 0 * x, s=15)
    rohr("armschiene", S, ts, 10, auf, 0.26, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.15)


def handschuh():
    v, f, uv, fu, w = M["spar_v"].astype(float), M["spar_f"], M["spar_uv"], M["spar_fu"], M["spar_w"].astype(float)
    ok = [i for i, q in enumerate(f) if v[q][:, 0].min() > 0.722]
    V, F_, U, W_ = netzstueck(ok, v, f, uv, fu, w)
    n = np.zeros_like(V)
    for q in F_:
        a = np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]])
        for i in q:
            n[i] += a
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    V = V + n * 0.0032
    a = np.array([u for q in U for u in q])
    lo, hi = a.min(0) - 0.002, a.max(0) + 0.002
    U = [[tuple((np.array(u) - lo) * 1.25) for u in q] for q in U]

    def malen(F):
        F.p = F.p * 0.9
        leder(F, SCHWARZLEDER, None, 0.0005, 0.6, 0.9, 151)
        falten(F, 0.0014, 34, 153)
        z = np.abs((F.y / 0.016) % 1 - 0.5)
        schmutz(F, -0.18 + 0 * z, s=17)
    teil("handschuh", V, F_, U, fertig(W_), tuple((hi - lo) * 1.25), malen, spiegeln=True, dichte=0.62)


def tb(z):
    return (1.0 - np.asarray(z, float)) / 0.95


def hose():
    S = FORM["bein"]
    ts = tb([0.985, 0.88, 0.77, 0.66, 0.59, 0.545, 0.505, 0.455, 0.41])

    def auf(t, w):
        z = 1.0 - 0.95 * t
        b = glatt(0.95, 0.80, z) * glatt(0.44, 0.56, z)
        kn = np.exp(-((z - 0.50) / 0.05) ** 2)
        return 0.005 + 0.012 * b + 0.006 * kn + 0.004 * b * np.sin(3 * w + z * 22) + 0.004 * kn * np.sin(z * 130)

    def malen(F):
        z = 0.985 - 0.575 * F.q
        w = F.u * TAU
        tuch(F, HOSE, None, 0.0034, 0.0005, 161, 0.4)
        n = fbm(np.stack([np.sin(w) * 0.45, np.cos(w) * 0.45, z * 5], -1), 3.0, 3, 163)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0060 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0020, 20, 165)
        # Seitennaht außen und Riemen am Oberschenkel
        naehte(F, F.x - F.m[0] * 0.25, F.y)
        for z0 in (0.745, 0.705):
            riemen(F, z - z0 - 0.012 * np.sin(w), F.x, 0.010, RIEMEN, 0.0035, 167)
            schnalle(F, F.x - F.m[0] * 0.40, z - z0 - 0.012 * np.sin(w), 0.010, 0.012, 0.0025)
        # Lederbesatz am Knie
        d = np.hypot((F.u - 0.5) * F.m[0] / 0.065, (z - 0.530) / 0.075) - 1
        m = 1 - glatt(-0.02, 0.02, d)
        leder(F, BRAUNLEDER, m, 0.0006, 0.62, 0.9, 169)
        F.h += 0.0024 * m
        naehte(F, (d + 0.10) * 0.065, np.arctan2(z - 0.53, F.u - 0.5) * 0.065)
        schmutz(F, 0.20 - 2.2 * (z - 0.42), s=19)
    rohr("hose", S, ts, 11, auf, 0.575, malen, "bein", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.85)


def stiefel():
    S = FORM["bein"]
    ts = tb([0.462, 0.466, 0.435, 0.37, 0.29, 0.21, 0.145, 0.10, 0.065])
    ts = np.sort(np.r_[ts[2:], tb(0.470), tb(0.466)])
    f = reihe([0.05, 0.065, 0.10, 0.145, 0.21, 0.29, 0.37, 0.435, 0.466, 0.470], [0.014, 0.014, 0.014, 0.014, 0.013, 0.013, 0.015, 0.018, 0.026, 0.008])

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.003 * np.sin(z * 150) * np.exp(-((z - 0.13) / 0.04) ** 2) + 0.010 * vorn(w) * np.exp(-((z - 0.45) / 0.05) ** 2)

    def malen(F):
        z = 0.470 - 0.405 * F.q
        X = (F.u - 0.5) * F.m[0]
        leder(F, SCHWARZLEDER, None, 0.0007, 0.58, 0.9, 171)
        falten(F, 0.0022, (16, 16, 34), 173)
        F.h += 0.0030 * np.sin(z * 260 + 2 * np.sin(F.u * TAU)) * np.exp(-((z - 0.12) / 0.035) ** 2)
        # Schienbeinplatte
        b = np.interp(z, [0.14, 0.18, 0.40, 0.452], [0.018, 0.034, 0.050, 0.030])
        d = np.maximum(np.abs(X) - b, np.maximum(0.145 - z, z - 0.452))
        m = 1 - glatt(-F.px, F.px, d)
        dunkel(F, (1 - glatt(0, 0.010, d)) * (1 - m), 0.75)
        stahl(F, (0.165, 0.16, 0.155), m, 0.65, 175)
        F.h += m * (0.0050 * glatt(0.0, 0.004, -d) + 0.0045 * np.exp(-(X / 0.006) ** 2))
        F.farbe = misch(F.farbe, np.array([0.40, 0.39, 0.37]), m * np.maximum(1 - glatt(0.0, 0.0035, -d), np.exp(-(X / 0.003) ** 2) * 0.7) * 0.5)
        for z0 in (0.405, 0.325, 0.245, 0.170):
            riemen(F, z - z0 + 0.006 * np.sin(F.u * TAU), F.x, 0.0085, RIEMEN, 0.0042, 177)
            schnalle(F, F.x - F.m[0] * 0.27, z - z0 + 0.006, 0.0095, 0.0105, 0.0024)
        naehte(F, z - 0.460, F.x)
        naehte(F, F.x - F.m[0] * 0.03, F.y)
        schmutz(F, 0.42 - 2.6 * (z - 0.065), s=21)
    rohr("stiefel", S, ts, 11, auf, 0.405, malen, "bein", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.95)

    G = FORM["fuss"]
    ys = [0.077, 0.062, 0.025, -0.030, -0.085, -0.130, -0.160, -0.176]
    ts2 = (0.085 - np.array(ys)) / 0.30
    skal = np.array([0.55, 0.95, 1, 1, 1, 1, 0.86, 0.45])
    nw = 10
    W_ = np.linspace(0, TAU, nw + 1)

    def ort(t, w):
        unten = np.clip(np.cos(w), 0, 1) ** 0.6
        r = np.interp(t, ts2, skal)
        P = G(t, w, 0.012 + 0.03 * unten)
        c = np.stack([np.full_like(P[..., 0], 0.089), P[..., 1], np.interp(t, [0, 0.35, 0.6, 1], [0.065, 0.055, 0.04, 0.032])], -1)
        P = c + (P - c) * r[..., None]
        P[..., 2] = np.maximum(P[..., 2], 0.004 + 0.010 * glatt(-0.12, -0.18, P[..., 1]))
        P[..., 2] = np.minimum(P[..., 2], 0.125)
        return P
    T, Wk = np.meshgrid(ts2, W_, indexing="ij")
    P = ort(T, Wk)
    breite, hoehe = 0.30, 0.27
    v, fl, uv = gitter(P, (ts2 - ts2[0]) / (ts2[-1] - ts2[0]), W_ / TAU, breite, hoehe, True, drehsinn(G, ts2))
    # Kappen an Ferse und Spitze
    for ring, s in ((0, 1), (len(ts2) - 1, -1)):
        q = [ring * nw + k for k in range(nw)]
        u = [(breite * (k + 0.5) / nw, 0.004 if s > 0 else hoehe - 0.004) for k in range(nw)]
        if (s > 0) != drehsinn(G, ts2):
            q, u = q[::-1], u[::-1]
        fl.append(q)
        uv.append(u)

    def malen2(F):
        w = F.u * TAU
        y = 0.077 - 0.253 * F.q
        leder(F, SCHWARZLEDER, None, 0.0007, 0.6, 0.9, 181)
        F.h += 0.0024 * np.sin(y * 210 + 0.8 * np.cos(2 * w)) * np.exp(-((y + 0.085) / 0.028) ** 2)
        sohle = 1 - glatt(0.80, 0.86, np.minimum(w, TAU - w))
        rand = np.minimum(w, TAU - w) - 0.93
        leder(F, (0.055, 0.040, 0.028), sohle, 0.0004, 0.85, 0.4, 183)
        F.h += sohle * 0.004
        naehte(F, rand * 0.05, F.y)
        naehte(F, y + 0.115 + 0.010 * np.cos(w), F.x)
        riemen(F, y + 0.030, F.x, 0.010, RIEMEN, 0.0040, 185)
        schnalle(F, F.x - F.m[0] * 0.36, y + 0.030, 0.010, 0.012, 0.0024)
        schmutz(F, 0.55 - 0.45 * glatt(0.6, 2.2, np.minimum(w, TAU - w)), s=23)
    teil("fuss", v, fl, uv, koerpergewichte(v, "bein"), (breite, hoehe), malen2, spiegeln=True, dichte=0.85, zusatz={"lage": lambda u, q: ort(ts2[0] + q * (ts2[-1] - ts2[0]), u * TAU)})


def schulterplatte():
    """Drei Stahlplatten auf der linken Schulter, über dem Überwurf."""
    S = FORM["arm"]
    V, F_, U, W_ = [], [], [], []
    b, h1 = 0.30, 0.100
    n = 7
    for k, (x0, x1, a0, a1) in enumerate(((0.255, 0.365, 0.034, 0.030), (0.205, 0.300, 0.046, 0.045), (0.150, 0.240, 0.050, 0.058))):
        ww = np.linspace(math.pi - 1.35, math.pi + 1.35, n + 1)
        reihen = [(x0, a0), ((x0 + x1) / 2, (a0 + a1) / 2 + 0.006), (x1 - 0.006, a1 + 0.002), (x1, a1 - 0.010)]
        P = []
        for x, a in reihen:
            P.append(S(np.full(n + 1, ta(x)), ww, np.full(n + 1, a) + 0.004 * np.cos((ww - math.pi) * 1.2)))
        P = np.array(P)
        v, f, uv = gitter(P, np.array([0, 0.45, 0.93, 1.0]), np.linspace(0, 1, n + 1), b, h1, False, drehsinn(S, ta(np.array([x0, x1]))))
        o = len(V)
        V += list(v)
        F_ += [[i + o for i in q] for q in f]
        U += uv
        g = {0: (0.05, 0.95), 1: (0.40, 0.60), 2: (0.72, 0.28)}[k]
        W_ += list(fest(len(v), clavicle_l=g[0], upperarm_l=g[1]))

    def malen(F):
        X = F.x - b / 2
        stahl(F, (0.175, 0.17, 0.162), None, 0.6, 191)
        for y0, y1 in ((0.0, 0.1),):
            d = 0.093 - F.y
            F.farbe = misch(F.farbe, np.array([0.42, 0.41, 0.39]), np.exp(-np.abs(d) / 0.0025) * 0.6)
            r = kante(d - 0.012, 0.0018, F.px)
            F.h -= 0.0018 * r
            dunkel(F, r, 0.55)
        # geätztes Rankenband und Kratzer
        q = np.sin(X * 95) * 0.010
        for sg in (-1, 1):
            m = kante(F.y - 0.052 - sg * q, 0.0011, F.px * 0.8)
            F.h -= 0.0010 * m
            dunkel(F, m, 0.55)
        for i in range(16):
            x, y, a, l = rng.uniform(-0.13, 0.13), rng.uniform(0.02, 0.09), rng.uniform(-1, 1), rng.uniform(0.01, 0.04)
            u = (X - x) * math.cos(a) + (F.y - y) * math.sin(a)
            d = -(X - x) * math.sin(a) + (F.y - y) * math.cos(a)
            m = (1 - glatt(0.0002, 0.0011, np.abs(d))) * (np.abs(u) < l / 2)
            F.h -= 0.0010 * m
            F.farbe = misch(F.farbe, np.array([0.46, 0.45, 0.43]), m * 0.55)
        for sx in (-0.125, 0, 0.125):
            niete(F, np.hypot(X - sx, F.y - 0.072), 0.0050, (0.27, 0.215, 0.13))
        dunkel(F, 1 - glatt(0.0, 0.030, F.y), 0.55)
    teil("schulterplatte", V, F_, U, np.array(W_), (b, h1), malen, dichte=1.0)


# ================================================================ Stoff (Umhang und Mantelschöße)

STOFF = {}


def cr(P, x, ax):
    """Catmull-Rom entlang einer Achse, genau wie im Shader."""
    n = P.shape[ax]
    P = np.moveaxis(P, ax, 0)
    y = np.clip(np.asarray(x, float), 0, 1) * (n - 1)
    i = np.minimum(y.astype(int), n - 2)
    t = (y - i).reshape((-1,) + (1,) * (P.ndim - 1))
    e = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]])
    a, b, c, d = e[i], e[i + 1], e[i + 2], e[i + 3]
    r = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
    return np.moveaxis(r, 0, ax)


def stoffteil(name, N, feinx, feiny, masse, malen, dichte):
    """N[zeile, spalte] = Gitterpunkte in Ruhe. Das Netz liegt auf der glatten Fläche durch diese Punkte."""
    qy, qx = np.linspace(0, 1, feiny + 1), np.linspace(0, 1, feinx + 1)
    P = cr(cr(N, qy, 0), qx, 1)
    v, f, uv = gitter(P, 1 - qy, qx, masse[0], masse[1], False, False)
    zw = np.stack(np.meshgrid(qy, qx, indexing="ij"), -1).reshape(-1, 2)[:, ::-1]
    # Richtung prüfen: außen = weg vom Körper
    n0 = np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]])
    mitte = v.mean(0) - np.array([0, 0.02, 0])
    if name == "stoff_umhang" and n0[1] < 0 or name == "stoff_schoss" and np.dot(n0, v[f[0][0]] * [1, 1, 0]) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]
    oben = N[0]
    w = koerpergewichte(oben, "schulter" if name == "stoff_umhang" else "rumpf", 10)
    if name == "stoff_umhang":           # Schlüsselbeine führen den Umhang, nicht die Oberarme
        for s in "lr":
            w[:, IDX["clavicle_" + s]] += w[:, IDX["upperarm_" + s]]
            w[:, IDX["upperarm_" + s]] = 0
    STOFF[name] = {"spalten": N.shape[1], "zeilen": N.shape[0],
                   "punkte": [[round(float(x), 5) for x in (p[0], p[2], -p[1])] for p in N.reshape(-1, 3)],
                   "halt": [{KNOCHEN[i]: round(float(g), 4) for i, g in enumerate(r) if g > 0} for r in w]}
    teil(name, v, f, uv, None, masse, malen, dichte=dichte, stoff=True, zusatz={"uv2": zw})


def saum(F, y, tiefe, s, f=9.0):
    """Ausgefranste Kante: y = Abstand zur Kante in Metern."""
    x = F.x
    o = x * 0
    n = fbm(np.stack([x * f, o, o + s], -1), 1.0, 4, s)
    zahn = tiefe * (0.42 + 0.75 * np.clip(n + 0.25, -0.5, 1)) + 0.010 * rausch(np.stack([x * 130, y * 9, o], -1), 1.0, s + 2)
    a = glatt(-0.0015, 0.0015, y - zahn)
    F.a *= a
    F.farbe = misch(F.farbe, np.array([0.070, 0.062, 0.052]), (1 - glatt(0.0, 0.03, y - zahn)) * 0.55)
    # Fäden
    fd = np.abs((x / 0.0032) % 1 - 0.5)
    F.h -= 0.0006 * (1 - glatt(0, 0.03, y - zahn)) * (fd > 0.25)


def loch(F, x, y, r, s):
    d = np.hypot(F.x - x, (F.y - y) * 0.55) / r + 0.5 * fbm(F.p, 38, 3, s)
    F.a *= glatt(0.92, 1.0, d)
    F.farbe = misch(F.farbe, np.array([0.075, 0.066, 0.056]), (1 - glatt(1.0, 1.7, d)) * 0.5)


def umhang():
    sp, ze = 7, 7
    N = np.zeros((ze, sp, 3))
    u = np.linspace(-1, 1, sp)
    for i in range(ze):
        t = i / (ze - 1)
        for j in range(sp):
            k = u[j]
            x = k * (0.185 + 0.165 * t ** 0.8)
            zz = 1.415 - 0.015 * abs(k) - 0.90 * t
            ruecken = -0.2 + strahl(BAUM["schulter"], (k * 0.17, 0.45, 1.415), (k * 0.17, -0.2, 1.415), 0.3) + 0.006     # liegt unter dem Überwurf
            y = ruecken + 0.010 * min(1, t * 6) + 0.085 * t + 0.030 * t * math.cos(k * 3 * math.pi)
            if 0 < i < 4:       # über dem Lederwams bleiben, auch zwischen den Gitterpunkten
                for dz in (-0.05, 0.0, 0.05):
                    q = strahl(BAUM["rumpf"], (min(max(x, -0.13), 0.13), 0.45, zz + dz), (min(max(x, -0.13), 0.13), -0.2, zz + dz), 0.0)
                    y = max(y, -0.2 + q + 0.032)
            N[i, j] = (x, y, zz)
    masse = (0.80, 0.90)

    def malen(F):
        t = 1 - F.q
        tuch(F, UMHANG, None, 0.0040, 0.0006, 201, 0.45)
        # lange Fallfalten, unten breiter
        n = fbm(np.stack([(F.u - 0.5) * (7.5 - 2.0 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0085 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        X = F.x - F.m[0] / 2
        for sx in (-0.13, 0.13):
            naehte(F, X - sx, F.y)
        d = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.014, 0.018, d))
        naehte(F, d - 0.016, F.y)
        # geflickte Stelle
        q = np.maximum(np.abs(X - 0.16) / 0.055, np.abs(F.y - 0.40) / 0.065)
        m = 1 - glatt(0.98, 1.02, q)
        tuch(F, (0.058, 0.050, 0.043), m, 0.0032, 0.0006, 207, 0.4)
        F.h += 0.0016 * m
        naehte(F, (q - 0.90) * 0.055, X + F.y, 1.0, 0.012)
        schmutz(F, 0.40 * glatt(0.55, 1.0, t) + 0.05, (0.075, 0.062, 0.050), 25)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.16, 209, 7.5)
        saum(F, d + 0.012, 0.020, 211, 6)
        for x, y, r, s in ((0.20, 0.27, 0.020, 1), (0.52, 0.21, 0.026, 2), (0.35, 0.36, 0.012, 3), (0.66, 0.30, 0.015, 4)):
            loch(F, x, y, r, 213 + s)
    stoffteil("stoff_umhang", N, 12, 12, masse, malen, 0.80)


def schoss():
    S = FORM["rumpf"]
    sp, ze = 10, 5
    N = np.zeros((ze, sp, 3))
    ws = np.linspace(math.pi + 0.52, 3 * math.pi - 0.52, sp)
    for j, w in enumerate(ws):
        t0 = float(tz(0.975, *RZ))
        p = S(np.array(t0), np.array(w), rumpfauf(np.array(t0), np.array(w)) + 0.006)
        d = np.array([p[0], p[1] - 0.03, 0])
        d /= np.linalg.norm(d)
        for i in range(ze):
            t = i / (ze - 1)
            N[i, j] = p + d * (0.012 * min(1, t * 6) + 0.120 * t ** 0.9 + 0.012 * t * math.cos(j * math.pi)) + np.array([0, 0, -0.50 * t])
    masse = (1.35, 0.50)

    def malen(F):
        t = 1 - F.q
        leder(F, (0.037, 0.028, 0.023), None, 0.0007, 0.70, 0.7, 221)
        n = fbm(np.stack([(F.u - 0.5) * 11, t * 0.6, t * 0], -1), 1.0, 3, 223)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0060 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0022, 14, 225)
        # Bahnen: genähte Paneele
        for u0 in (0.18, 0.38, 0.62, 0.82):
            X = (F.u - u0) * F.m[0]
            F.h += 0.0020 * glatt(-0.0008, 0.0008, X) * np.exp(-np.clip(X, 0, 1) * 60)
            dunkel(F, np.exp(-np.abs(X) * 300) * (X < 0.001), 0.5)
            naehte(F, X - 0.006, F.y)
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.026, 0.028, d)
        leder(F, RIEMEN, b, 0.0005, 0.6, 0.9, 227)
        F.h += 0.0022 * b
        naehte(F, d - 0.023, F.y)
        naehte(F, d - 0.006, F.y)
        q = ((F.y / 0.06) % 1 - 0.5) * 0.06
        niete(F, np.where(F.y > 0.13, np.hypot(d - 0.014, q), 1), 0.0042)
        schmutz(F, 0.42 * glatt(0.45, 1.0, t) + 0.02, s=27)
        saum(F, F.y, 0.085, 229, 8.0)
        for x, y, r, s in ((0.42, 0.15, 0.015, 1), (0.95, 0.13, 0.019, 2)):
            loch(F, x, y, r, 231 + s)
    stoffteil("stoff_schoss", N, 18, 8, masse, malen, 0.80)


# ================================================================ Zusammenbau in Blender

BILD = {}
FELD = {}
SPIEGEL = {i: IDX[k[:-2] + "_r"] if k.endswith("_l") else IDX[k[:-2] + "_l"] if k.endswith("_r") else i for i, k in enumerate(KNOCHEN)}


def sammlung(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c


def leeren():
    for d in (bpy.data.objects, bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.collections, bpy.data.lights, bpy.data.cameras, bpy.data.images):
        for x in list(d):
            d.remove(x)


def grundfigur():
    """Der geladene Mensch als Vorlage (gehört nicht zum Spielmodell)."""
    me = bpy.data.meshes.new("Mensch_MakeHuman")
    me.from_pydata(M["spar_v"].tolist(), [], [list(dict.fromkeys(q)) for q in M["spar_f"].tolist()])
    uv = me.uv_layers.new(name="UVMap")
    k = 0
    for q, u in zip(M["spar_f"].tolist(), M["spar_fu"].tolist()):
        da = []
        for a, b in zip(q, u):
            if a not in da:
                da.append(a)
                uv.data[k].uv = M["spar_uv"][b]
                k += 1
    me.shade_smooth()
    m = bpy.data.materials.new("Haut")
    m.use_nodes = True
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(HIER, "assassine_haut.jpg"))
    m.node_tree.links.new(t.outputs[0], m.node_tree.nodes["Principled BSDF"].inputs[0])
    me.materials.append(m)
    ob = bpy.data.objects.new("Mensch_MakeHuman", me)
    sammlung("Vorlage").objects.link(ob)


def packen():
    """Texturfelder in Reihen legen, größtmöglicher Maßstab."""
    rand = max(2, round(6 * PX / 2048))
    ord_ = sorted(TEILE, key=lambda t: -t["m"][1] * t["dichte"])

    def versuch(sk):
        x = y = h = 0
        out = {}
        offen = []        # Restflächen rechts/unten in einer Reihe
        for t in ord_:
            b, a = int(t["m"][0] * t["dichte"] * sk) + 2 * rand, int(t["m"][1] * t["dichte"] * sk) + 2 * rand
            platz = None
            for i, (ox, oy, ob, oh) in enumerate(offen):
                if b <= ob and a <= oh:
                    platz = (ox, oy)
                    offen[i] = (ox + b, oy, ob - b, oh)
                    if oh - a > 8 * rand:
                        offen.append((ox, oy + a, b, oh - a))
                    break
            if platz is None:
                if x + b > PX:
                    offen.append((x, y, PX - x, h))
                    x, y, h = 0, y + h, 0
                if h == 0:
                    h = a
                if b > PX or y + a > PX:
                    return None
                platz = (x, y)
                if h - a > 8 * rand:
                    offen.append((x, y + a, b, h - a))
                x += b
            out[t["name"]] = (platz[0] + rand, platz[1] + rand, b - 2 * rand, a - 2 * rand)
        return out
    lo, hi = 100.0, 6000.0
    best = None
    for _ in range(30):
        mi = (lo + hi) / 2
        r = versuch(mi)
        if r:
            best, lo = r, mi
        else:
            hi = mi
    print("ASSASSINE Pixel je Meter:", round(lo), "Fläche belegt: %.0f %%" % (100 * sum(r[2] * r[3] for r in best.values()) / PX ** 2))
    for t in TEILE:
        t["feld"] = best[t["name"]]


def zeigen(t):
    me = bpy.data.meshes.new(t["name"])
    v, f, uv, w = t["v"], t["f"], t["uv"], t["w"]
    if t["spiegeln"]:
        n = len(v)
        v = np.concatenate([v, v * [-1, 1, 1]])
        f = f + [[i + n for i in q[::-1]] for q in f]
        uv = uv + [q[::-1] for q in uv]
        w2 = np.zeros_like(w)
        for a, b in SPIEGEL.items():
            w2[:, b] = w[:, a]
        w = np.concatenate([w, w2])
    me.from_pydata([tuple(p) for p in v], [], f)
    l = me.uv_layers.new(name="UVMap")
    l.data.foreach_set("uv", np.array([c for q in uv for c in q], np.float32).ravel())
    if "uv2" in t["zusatz"]:
        l2 = me.uv_layers.new(name="Gitter")
        z = t["zusatz"]["uv2"]
        l2.data.foreach_set("uv", np.array([z[i] for q in f for i in q], np.float32).ravel())
    me.shade_smooth()
    if "Rohling" not in bpy.data.materials:
        m = bpy.data.materials.new("Rohling")
        m.diffuse_color = (0.32, 0.30, 0.28, 1)
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (0.25, 0.23, 0.21, 1)
    me.materials.append(bpy.data.materials["Rohling"])
    ob = bpy.data.objects.new(t["name"], me)
    sammlung("Assassine").objects.link(ob)
    if w is not None:
        for i, k in enumerate(KNOCHEN):
            ids = np.nonzero(w[:, i] > 0.004)[0]
            if len(ids):
                g = ob.vertex_groups.new(name=k)
                for j in ids:
                    g.add([int(j)], float(w[j, i]), "REPLACE")
    t["ob"] = ob


def texturstart():
    packen()
    for k, farbig in (("farbe", True), ("orm", False), ("normal", False)):
        im = bpy.data.images.new("assassine_" + k, PX, PX, alpha=farbig)
        if not farbig:
            im.colorspace_settings.name = "Non-Color"
        FELD[k] = np.zeros((PX, PX, 4), np.float32)
        FELD[k][..., 3] = 1
        BILD[k] = im
    FELD["farbe"][..., :3] = 0.03
    FELD["orm"][..., :3] = (1, 0.9, 0)
    FELD["normal"][..., :3] = (0.5, 0.5, 1)
    mk = material("assassine", False)
    ms = material("assassine_stoff", True)
    for t in TEILE:
        x, y, b, h = t["feld"]
        me = t["ob"].data
        n = len(me.loops)
        a = np.empty(n * 2, np.float32)
        me.uv_layers["UVMap"].data.foreach_get("uv", a)
        a = a.reshape(-1, 2) / np.array(t["m"], np.float32)
        a = (a * [b, h] + [x, y]) / PX
        me.uv_layers["UVMap"].data.foreach_set("uv", a.astype(np.float32).ravel())
        me.materials[0] = ms if t["stoff"] else mk


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def bemalen(t):
    x, y, b, h = t["feld"]
    F = Feld(b, h, t["m"], t["zusatz"].get("lage"))
    t["malen"](F)
    # Normale aus der Höhe
    gy, gx = np.gradient(F.h, t["m"][1] / h, t["m"][0] / b)
    n = np.stack([-gx, -gy, np.ones_like(gx)], -1)
    n[..., :2] *= 0.85
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    # Vertiefungen dunkler
    k = max(1.0, 0.004 / F.px)
    weich = gauss1(gauss1(F.h, k, 0, False), k, 1, False)
    hoehl = np.clip(1 + (F.h - weich) * 260, 0.45, 1.12)
    orm = np.stack([np.clip(hoehl, 0, 1), np.clip(F.rau, 0.05, 1), np.clip(F.met, 0, 1), np.ones_like(F.h)], -1)
    farbe = np.concatenate([srgb(F.farbe * (0.55 + 0.45 * hoehl)[..., None]), F.a[..., None]], -1)
    r = max(2, round(6 * PX / 2048))
    for k_, a in (("farbe", farbe), ("orm", orm), ("normal", np.concatenate([n * 0.5 + 0.5, np.ones(n.shape[:2] + (1,))], -1))):
        FELD[k_][y - r:y + h + r, x - r:x + b + r] = np.pad(a, ((r, r), (r, r), (0, 0)), mode="edge")
        BILD[k_].pixels.foreach_set(FELD[k_].astype(np.float32).ravel())
        BILD[k_].update()


def material(name, stoff):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    L = nt.links.new

    def bild(k, y):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = BILD[k]
        n.location = (-700, y)
        return n
    f, o, n = bild("farbe", 500), bild("orm", 200), bild("normal", -300)
    tr = nt.nodes.new("ShaderNodeSeparateColor")
    tr.location = (-350, 200)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.location = (-350, -300)
    nm.uv_map = "UVMap"
    L(f.outputs[0], b.inputs["Base Color"])
    L(o.outputs[0], tr.inputs[0])
    L(tr.outputs[1], b.inputs["Roughness"])
    L(tr.outputs[2], b.inputs["Metallic"])
    L(n.outputs[0], nm.inputs[1])
    L(nm.outputs[0], b.inputs["Normal"])
    if stoff:
        r = nt.nodes.new("ShaderNodeMath")
        r.operation = "GREATER_THAN"
        r.inputs[1].default_value = 0.5
        L(f.outputs[1], r.inputs[0])
        L(r.outputs[0], b.inputs["Alpha"])
    grp = bpy.data.node_groups.get("glTF Material Output")
    if grp is None:
        grp = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree")
        grp.interface.new_socket("Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
    gn = nt.nodes.new("ShaderNodeGroup")
    gn.node_tree = grp
    gn.location = (0, -500)
    L(tr.outputs[0], gn.inputs[0])
    return m


def aktiv(ob, *mehr):
    bpy.ops.object.select_all(action="DESELECT")
    for o in (ob,) + mehr:
        o.select_set(True)
    bpy.context.view_layer.objects.active = ob


def verschatten():
    """Große Verschattung (Achsel, Kapuze, unter dem Gürtel) mit Cycles, dann in die Texturen."""
    sc = bpy.context.scene
    alt = sc.render.engine
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.render.bake.margin = 6
    n = PX // 4
    im = bpy.data.images.new("ao", n, n)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(np.ones(n * n * 4, np.float32))
    m = bpy.data.materials.new("ao")
    m.use_nodes = True
    k = m.node_tree.nodes.new("ShaderNodeTexImage")
    k.image = im
    m.node_tree.nodes.active = k
    w = sc.world or bpy.data.worlds.new("World")
    sc.world = w
    w.light_settings.distance = 0.35
    vor = bpy.data.collections.get("Vorlage")
    for o in vor.objects if vor else []:
        o.hide_render = True
    sichtbar = []
    for t in TEILE:
        t["ob"].hide_render = t["stoff"]
        if t["stoff"]:
            continue
        me = t["ob"].data.copy()
        if t["spiegeln"]:         # nur die linke Seite belegt das Texturfeld
            import bmesh
            bm = bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().x < 0], context="FACES")
            bm.to_mesh(me)
            bm.free()
        me.materials[0] = m
        o = bpy.data.objects.new("ao_" + t["name"], me)
        sc.collection.objects.link(o)
        t["ob"].hide_render = not t["spiegeln"]
        sichtbar.append((o, t))
    for o, t in sichtbar:
        if t["spiegeln"]:         # Original (beide Seiten) verdeckt sonst sich selbst
            t["ob"].hide_render = True
    for o, t in sichtbar:
        aktiv(o)
        bpy.ops.object.bake(type="AO", use_clear=False, margin=6)
    a = np.empty(n * n * 4, np.float32)
    im.pixels.foreach_get(a)
    a = a.reshape(n, n, 4)[..., 0]
    a = gauss1(gauss1(a, 1.2, 0, False), 1.2, 1, False)
    a = np.kron(a, np.ones((4, 4), np.float32))
    a = gauss1(gauss1(a, 2.0, 0, False), 2.0, 1, False)
    a = np.clip(0.12 + 1.05 * a, 0, 1)
    FELD["orm"][..., 0] *= a
    FELD["farbe"][..., :3] *= (0.62 + 0.38 * a)[..., None]
    for o, t in sichtbar:
        me = o.data
        bpy.data.objects.remove(o)
        bpy.data.meshes.remove(me)
    for t in TEILE:
        t["ob"].hide_render = False
    bpy.data.materials.remove(m)
    bpy.data.images.remove(im)
    sc.render.engine = alt


def texturen():
    for k, end, art in (("farbe", ".png", "PNG"), ("orm", ".jpg", "JPEG"), ("normal", ".png", "PNG")):
        im = BILD[k]
        im.pixels.foreach_set(FELD[k].astype(np.float32).ravel())
        im.update()
        sc = bpy.context.scene
        sc.render.image_settings.file_format = art
        sc.render.image_settings.color_mode = "RGBA" if k == "farbe" else "RGB"
        sc.render.image_settings.quality = 93
        im.filepath_raw = os.path.join(ZIEL, "assassine_" + k + end)
        im.file_format = art
        im.save()


def skelett():
    a = bpy.data.armatures.new("Skelett")
    o = bpy.data.objects.new("Skelett", a)
    sammlung("Assassine").objects.link(o)
    aktiv(o)
    bpy.ops.object.mode_set(mode="EDIT")
    for n, e, k, s in zip(M["sk_namen"], M["sk_eltern"], M["sk_kopf"], M["sk_ende"]):
        b = a.edit_bones.new(str(n))
        b.head, b.tail = Vector([float(q) for q in k]), Vector([float(q) for q in s])
        if str(e):
            b.parent = a.edit_bones[str(e)]
    bpy.ops.object.mode_set(mode="OBJECT")
    o.show_in_front = True
    a.display_type = "STICK"
    return o


def abschluss():
    obs = [t["ob"] for t in TEILE if not t["stoff"]]
    stoffe = [t["ob"] for t in TEILE if t["stoff"]]
    aktiv(obs[0], *obs[1:])
    bpy.ops.object.join()
    k = obs[0]
    k.name = k.data.name = "assassine_koerper"
    sk = skelett()
    k.parent = sk
    md = k.modifiers.new("Skelett", "ARMATURE")
    md.object = sk
    vor = bpy.data.collections.get("Vorlage")
    if vor:
        for o in list(vor.objects):
            bpy.data.objects.remove(o)
        bpy.data.collections.remove(vor)
    zahl = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("ASSASSINE Dreiecke: Körper", zahl(k), "Stoff", [zahl(o) for o in stoffe], "gesamt", zahl(k) + sum(map(zahl, stoffe)))
    with open(os.path.join(ZIEL, "assassine_stoff.json"), "w") as d:
        json.dump(STOFF, d, separators=(",", ":"))
    aktiv(k, sk, *stoffe)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ZIEL, "assassine.gltf"), export_format="GLTF_SEPARATE", use_selection=True, export_tangents=False,
                              export_image_format="AUTO", export_yup=True, export_animations=False, export_skins=True, export_keep_originals=True)
    # Godot prüft nur die .gltf auf Änderungen: Die Prüfsumme der .bin gehört deshalb mit hinein
    pfad = os.path.join(ZIEL, "assassine.gltf")
    with open(os.path.join(ZIEL, "assassine.bin"), "rb") as f:
        summe = hashlib.md5(f.read()).hexdigest()
    with open(pfad, encoding="utf-8") as f:
        text = f.read()
    with open(pfad, "w", encoding="utf-8", newline="\n") as f:
        f.write(text.replace('"version":"2.0"', '"version":"2.0",\n\t\t"extras":{"bin":"%s"}' % summe, 1))
    aktiv(k)


def licht():
    c = sammlung("Vorschau")
    sc = bpy.context.scene

    def lampe(name, ort, energie, farbe, groesse, ziel=(0, 0, 1.1)):
        l = bpy.data.lights.new(name, "AREA")
        l.energy, l.color, l.size = energie, farbe, groesse
        o = bpy.data.objects.new(name, l)
        o.location = ort
        o.rotation_euler = (Vector(ziel) - Vector(ort)).to_track_quat("-Z", "Y").to_euler()
        c.objects.link(o)
    lampe("Mondlicht", (-2.4, 1.8, 3.0), 260, (0.62, 0.74, 1.0), 1.0)
    lampe("Feuerschein", (1.9, -2.6, 1.5), 150, (1.0, 0.72, 0.45), 0.8)
    lampe("Himmel", (-1.6, -3.0, 2.8), 110, (0.8, 0.86, 1.0), 2.5)
    kam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
    kam.data.lens = 50
    kam.location = (1.4, -4.1, 1.45)
    kam.rotation_euler = (Vector((0, 0, 0.98)) - kam.location).to_track_quat("-Z", "Y").to_euler()
    c.objects.link(kam)
    sc.camera = kam
    w = sc.world or bpy.data.worlds.new("World")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.022, 0.025, 0.031, 1)
    sc.view_settings.view_transform = "AgX"


def speichern():
    if os.path.exists(os.path.join(ZIEL, "..", "..", "..", "project.godot")):
        return
    for im in BILD.values():
        im.pack()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ZIEL, "assassine.blend"), compress=True)


# ================================================================ Ablauf

BAU = [("Hose", hose), ("Stiefel", stiefel), ("Wams", wams), ("Ärmel", aermel), ("Handschuhe", handschuh), ("Armschienen", armschiene), ("Gürtel", guertel),
       ("Taschen", taschen), ("Wurfmesser", messer), ("Kopf und Augen", kopf), ("Tuch vor dem Gesicht", maske), ("Überwurf", ueberwurf), ("Kapuze", haube),
       ("Schulterplatten", schulterplatte), ("Mantelschöße", schoss), ("Umhang", umhang)]


def ablauf():
    """Liste der Schritte. Die Malschritte stehen erst fest, wenn alle Teile gebaut sind."""
    yield "Aufräumen", leeren
    yield "Mensch laden", grundfigur
    yield "Körper abtasten", formen
    yield from BAU
    yield "Texturfelder anordnen", texturstart
    for t in TEILE:
        yield "Bemalen: " + t["name"], (lambda t=t: bemalen(t))
    yield "Verschattung", verschatten
    yield "Texturen sichern", texturen
    yield "Zusammenfügen und Export", abschluss
    yield "Licht", licht
    yield "Speichern", speichern


def _ansicht(shading, abstand=4.2, ziel=(0, 0, 0.98), von=(1.5, -4.1, 1.5)):
    for w in bpy.context.window_manager.windows:
        for a in w.screen.areas:
            if a.type == "VIEW_3D":
                sp = a.spaces.active
                sp.shading.type = shading
                sp.overlay.show_relationship_lines = False
                r = sp.region_3d
                r.view_perspective = "PERSP"
                r.view_location = ziel
                r.view_distance = abstand
                r.view_rotation = (Vector(ziel) - Vector(von)).to_track_quat("-Z", "Y")


def _live():
    """Ein Schritt je Aufruf, damit das Fenster dazwischen neu zeichnet."""
    try:
        name, fn = next(_live.folge)
    except StopIteration:
        bpy.context.scene.render.engine = "BLENDER_EEVEE"
        _ansicht("RENDERED")
        return None
    print("Schritt:", name)
    fn()
    if name == "Aufräumen":
        _ansicht("SOLID")
    if name in ("Mensch laden", "Texturfelder anordnen"):
        _ansicht("MATERIAL")
    if name == "Zusammenfügen und Export":
        for o in bpy.context.selected_objects:
            o.select_set(False)
        bpy.data.objects["Skelett"].hide_set(True)
    return 1.2


if bpy.app.background:
    import time
    os.makedirs(ZIEL, exist_ok=True)
    for name, fn in ablauf():
        t0 = time.time()
        fn()
        print("%-26s %.1f s" % (name, time.time() - t0), flush=True)
else:
    _live.folge = ablauf()
    bpy.app.timers.register(_live, first_interval=0.5)
