"""Leichenghul (Gegner) -> assets/models/ghoul/

Kauernder, ausgezehrter Leichenfresser: bloße, fahle Leichenhaut mit Rippen, Wirbelsäule, Wunden und
Blutspuren, wirre Haarsträhnen, zerrissener Lendenschurz und kurze Lumpen (Stoff für ClothSim),
lange schwarze Krallen an den Fingern. Läuft mit Zombie_Idle / Zombie_Walk_Fwd / Jog_Fwd.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

HAUT = np.array([0.190, 0.205, 0.172], np.float32)       # fahles, grünliches Leichengrau
HAUT_TIEF = np.array([0.050, 0.056, 0.046], np.float32)
LIVOR = np.array([0.150, 0.140, 0.205], np.float32)     # Totenflecken, bläulich-violett
KNOCHEN_TON = np.array([0.380, 0.325, 0.215], np.float32)
BLUT = np.array([0.090, 0.016, 0.011], np.float32)
BLUT_HELL = np.array([0.205, 0.042, 0.024], np.float32)
FETZEN = (0.026, 0.022, 0.018)
FETZEN_HELL = (0.052, 0.044, 0.033)
SEIL = (0.095, 0.075, 0.048)
KOERPER.update(rumpf=0.010, arme=0.006, beine=0.010, rock=0.02)

# ---------------------------------------------------------------- Haut (voller Körper aus dem Grundmensch)

BV = M["spar_v"].astype(float).copy()
BF = M["spar_f"]
BU = M["spar_uv"].astype(float)
BFU = M["spar_fu"]
BW = M["spar_w"].astype(float)
# ausgezehrt: Bauch und Taille einfallen lassen
_z = BV[:, 2]
_bauch = np.exp(-((_z - 1.13) / 0.17) ** 2)
BV[:, 0] = BV[:, 0] * (1.0 - 0.13 * _bauch * (np.abs(BV[:, 0]) < 0.32))
BV[:, 1] = BV[:, 1] * (1.0 - 0.22 * _bauch)
_taille = np.exp(-((_z - 0.93) / 0.10) ** 2)
BV[:, 0] = BV[:, 0] * (1.0 - 0.07 * _taille)
# (Rippenbogen leicht hervortreten lassen)
_brust = np.exp(-((_z - 1.24) / 0.12) ** 2) * (BV[:, 1] < -0.02)
BV[:, 1] = BV[:, 1] - 0.010 * _brust * np.exp(-(BV[:, 0] / 0.15) ** 2)

LO = BU.min(0) - 0.006
HI = BU.max(0) + 0.006
SKALA = 0.80                      # Meter je UV-Einheit
_N = 64


def _raster():
    """3D-Punkt je UV-Stützstelle (lo + (u, q) * (hi - lo))."""
    grid = np.zeros((_N, _N, 3), np.float32)
    fu = BU[BFU]
    uu = LO[0] + (np.arange(_N) + 0.5) / _N * (HI[0] - LO[0])
    vv = LO[1] + (np.arange(_N) + 0.5) / _N * (HI[1] - LO[1])
    for f, u, w in zip(BF, fu, BW):
        P3 = BV[f]
        for a, b, c in ((0, 1, 2), (0, 2, 3)):
            pa, pb, pc = u[a], u[b], u[c]
            x0, x1 = min(pa[0], pb[0], pc[0]), max(pa[0], pb[0], pc[0])
            y0, y1 = min(pa[1], pb[1], pc[1]), max(pa[1], pb[1], pc[1])
            i0 = max(0, int((x0 - LO[0]) / (HI[0] - LO[0]) * _N) - 1)
            i1 = min(_N - 1, int((x1 - LO[0]) / (HI[0] - LO[0]) * _N) + 1)
            j0 = max(0, int((y0 - LO[1]) / (HI[1] - LO[1]) * _N) - 1)
            j1 = min(_N - 1, int((y1 - LO[1]) / (HI[1] - LO[1]) * _N) + 1)
            if i1 < i0 or j1 < j0:
                continue
            ii, jj = np.meshgrid(np.arange(i0, i1 + 1), np.arange(j0, j1 + 1))
            pu = uu[ii]
            pv = vv[jj]
            den = (pb[1] - pc[1]) * (pa[0] - pc[0]) + (pc[0] - pb[0]) * (pa[1] - pc[1])
            if abs(den) < 1e-12:
                continue
            w0 = ((pb[1] - pc[1]) * (pu - pc[0]) + (pc[0] - pb[0]) * (pv - pc[1])) / den
            w1 = ((pc[1] - pa[1]) * (pu - pc[0]) + (pa[0] - pc[0]) * (pv - pc[1])) / den
            w2 = 1.0 - w0 - w1
            ok = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
            if ok.any():
                grid[jj[ok], ii[ok]] = (P3[a] * w0[ok, None] + P3[b] * w1[ok, None] + P3[c] * w2[ok, None]).astype(np.float32)
    return grid


_GRID = _raster()


def lage_haut(u, q):
    """(u, q) im Texturfeld -> 3D-Ort auf dem Körper."""
    u = np.asarray(u, float) * (_N - 1)
    q = np.asarray(q, float) * (_N - 1)
    i = np.minimum(u.astype(int), _N - 2)
    j = np.minimum(q.astype(int), _N - 2)
    a, c = (u - i)[..., None], (q - j)[..., None]
    g = _GRID
    return (g[j, i] * (1 - a) + g[j, i + 1] * a) * (1 - c) + (g[j + 1, i] * (1 - a) + g[j + 1, i + 1] * a) * c


HAUTBILD = []


def _hautbild():
    if not HAUTBILD:
        HAUTBILD.append(bild_lesen("assassine_haut.jpg"))
    return HAUTBILD[0]


def wunde(F, c, r, s=0, tiefe=1.0):
    """Offene Wunde mit geschwollenem Rand. c = Mittelpunkt, r = Größe."""
    d = F.p - np.asarray(c, np.float32)
    rr = np.linalg.norm(d, axis=-1) / r + 0.34 * fbm(F.p, 40.0, 3, s)
    rand = np.exp(-((rr - 1.0) / 0.18) ** 2)
    innen = 1 - glatt(0.70, 0.94, rr)
    fleisch = fbm(F.p, 60.0, 3, s + 5)
    F.farbe = misch(F.farbe, np.array([0.155, 0.058, 0.045], np.float32) * (1 + 0.25 * fleisch)[..., None], rand * 0.70)
    F.farbe = misch(F.farbe, BLUT * (0.8 + 0.5 * fleisch)[..., None], innen * 0.95)
    F.farbe = misch(F.farbe, BLUT_HELL * 0.8, np.exp(-((rr - 0.52) / 0.14) ** 2) * 0.65 * innen)
    F.h -= 0.0045 * innen * tiefe
    F.h += 0.0020 * rand * tiefe
    F.rau = F.rau * (1 - innen) + 0.40 * innen
    F.met[:] = 0.0
    return rr


def hautflecken(F, c, r, farbe, k=0.8, s=0):
    d = np.linalg.norm(F.p - np.asarray(c, np.float32), axis=-1) / r + 0.5 * fbm(F.p, 22.0, 3, s)
    m = 1 - glatt(0.5, 1.0, d)
    F.farbe = misch(F.farbe, farbe, m * k)


def koerperhaut():
    U = [[((u[0] - LO[0]) * SKALA, (u[1] - LO[1]) * SKALA) for u in BU[BFU[i]]] for i in range(len(BF))]

    def malen(F):
        x, y, z = F.p[..., 0], F.p[..., 1], F.p[..., 2]
        bild = _hautbild()
        c0 = abtasten(bild, np.clip(LO[0] + F.x / SKALA, 0, 0.999), np.clip(LO[1] + F.y / SKALA, 0, 0.999))
        g = c0.mean(-1, keepdims=True)
        gm = float(g.mean())
        n1 = fbm(F.p, 8.0, 4, 3)
        n2 = fbm(F.p, 33.0, 3, 7)
        n3 = fbm(F.p, 95.0, 2, 11)
        basis = HAUT * (0.34 + 0.66 * g / max(gm, 0.05)) * (1 + 0.46 * n1 + 0.22 * n2 + 0.10 * n3)[..., None]
        basis = basis * (0.70 + 0.52 * fbm(F.p, 2.8, 4, 17))[..., None]
        F.farbe = basis.astype(np.float32)
        F.h = 0.0012 * (gauss1(gauss1(g[..., 0], 1, 0, False), 1, 1, False) - gm) * 2.2
        F.rau[:] = 0.72 + 0.10 * n2
        F.met[:] = 0.0

        # Totenflecken (bläulich) an Rücken, Flanken und Beinen
        liv = glatt(0.05, 0.55, fbm(F.p, 5.5, 4, 31) + 0.25 * fbm(F.p, 20.0, 2, 33))
        liv *= np.clip(0.35 + 0.65 * glatt(0.0, 0.10, y) + 0.5 * glatt(0.45, 0.20, z), 0, 1)
        F.farbe = misch(F.farbe, LIVOR * (0.85 + 0.3 * n2)[..., None], liv * 0.45)

        vorn = glatt(-0.005, -0.055, y)
        hinten = glatt(0.020, 0.065, y)
        rumpf = glatt(0.235, 0.165, np.abs(x)) * glatt(0.86, 0.955, z) * glatt(1.46, 1.395, z)

        # Rippenbogen: zwischen den Rippen dunkel und eingesunken
        xr = np.abs(x) / 0.138
        rippe = np.zeros_like(z)
        for k in range(6):
            zk = 1.118 + k * 0.047
            dz = z - (zk - 0.052 * xr ** 1.55 + 0.012 * np.exp(-(xr / 0.32) ** 2))
            rippe = np.maximum(rippe, np.exp(-(dz / 0.0105) ** 2) * (xr < 1.04) * glatt(0.0, 0.28, 1.04 - xr))
        rb = rippe * vorn * rumpf
        zwischen = vorn * rumpf * glatt(1.07, 1.11, z) * glatt(1.44, 1.40, z) * (1 - glatt(0.10, 0.70, rippe))
        F.farbe = misch(F.farbe, HAUT_TIEF * 0.55, zwischen * 0.88)
        F.h -= 0.0036 * zwischen
        F.farbe = misch(F.farbe, KNOCHEN_TON * (0.82 + 0.22 * n3)[..., None], rb * 0.90)
        F.h += 0.0034 * rb
        F.rau = F.rau * (1 - rb) + 0.56 * rb
        # Brustbein
        brust = np.exp(-(x / 0.011) ** 2) * vorn * rumpf * glatt(1.09, 1.16, z) * glatt(1.44, 1.37, z)
        F.farbe = misch(F.farbe, KNOCHEN_TON * 0.92, brust * 0.9)
        F.h += 0.0032 * brust
        # Schlüsselbeine
        schl = np.exp(-((z - (1.425 - 0.25 * np.abs(x))) / 0.010) ** 2) * glatt(0.02, 0.055, np.abs(x)) * glatt(0.17, 0.12, np.abs(x)) * vorn
        F.farbe = misch(F.farbe, KNOCHEN_TON, schl * 0.55)
        F.h += 0.0018 * schl

        # Wirbelsäule hinten
        wirbel = np.exp(-(x / 0.019) ** 2) * hinten * rumpf * glatt(0.96, 1.02, z) * glatt(1.45, 1.40, z)
        wirbel *= 0.55 + 0.45 * np.cos((z - 0.99) / 0.047 * TAU)
        F.farbe = misch(F.farbe, KNOCHEN_TON * 0.85, wirbel * 0.72)
        F.h += 0.0026 * wirbel
        # Schulterblätter
        schbl = np.exp(-((np.abs(x) - 0.095) / 0.035) ** 2) * np.exp(-((z - 1.31) / 0.075) ** 2) * hinten
        F.farbe = misch(F.farbe, KNOCHEN_TON * 0.8, schbl * 0.35)
        F.h += 0.0016 * schbl

        # Brustkorb-Seiten: hungrige, eingesunkene Flanken
        flanke = glatt(0.12, 0.16, np.abs(x)) * glatt(0.21, 0.17, np.abs(x)) * glatt(0.90, 0.97, z) * glatt(1.22, 1.12, z)
        F.farbe = misch(F.farbe, HAUT_TIEF * 0.8, flanke * 0.45)
        F.h -= 0.0020 * flanke

        # Wunden
        wunde(F, (0.205, -0.020, 1.405), 0.060, 3)              # Schulterschrot
        wunde(F, (-0.150, -0.070, 1.235), 0.045, 7)             # Biss in die Flanke
        wunde(F, (-0.105, -0.035, 1.505), 0.034, 11)            # Halsbiss
        wunde(F, (0.105, 0.055, 0.560), 0.052, 13)              # Schenkel
        wunde(F, (-0.245, -0.030, 1.430), 0.036, 17)            # anderer Oberarm
        wunde(F, (0.080, -0.075, 1.545), 0.030, 19, 0.7)        # Wange
        wunde(F, (0.062, -0.095, 1.060), 0.036, 23)             # Bauch, flach
        # Kratzspuren am Bauch
        for k in range(4):
            z0 = 1.16 - k * 0.020
            d = np.abs(z - (z0 + 0.25 * (x - 0.02))) * 1.2
            m = np.exp(-(d / 0.0045) ** 2) * glatt(-0.02, -0.06, y) * (np.abs(x - 0.045 - k * 0.006) < 0.050)
            F.farbe = misch(F.farbe, BLUT * 1.25, m * 0.8)
            F.h -= 0.0018 * m

        # Gesicht: tiefe Augenhöhlen, blutiges Maul, eingefallene Wangen
        au = np.exp(-(((np.abs(x) - 0.034) / 0.031) ** 2 + ((z - 1.687) / 0.023) ** 2)) * glatt(-0.045, -0.085, y)
        F.farbe = misch(F.farbe, np.array([0.020, 0.018, 0.016], np.float32), au * 0.85)
        F.h -= 0.0034 * au
        wange = np.exp(-(((np.abs(x) - 0.048) / 0.022) ** 2 + ((z - 1.622) / 0.032) ** 2)) * glatt(-0.035, -0.070, y)
        F.farbe = misch(F.farbe, HAUT_TIEF * 0.8, wange * 0.62)
        F.h -= 0.0018 * wange
        stirn = np.exp(-((z - 1.745) / 0.020) ** 2) * (np.abs(x) < 0.06) * glatt(-0.04, -0.08, y) * (0.5 + 0.5 * np.cos(x * 240))
        F.farbe = misch(F.farbe, HAUT_TIEF * 0.7, stirn * 0.35)
        # Maul und Blut
        maul = np.exp(-((x / 0.047) ** 2 + ((z - 1.596) / 0.034) ** 2)) * glatt(-0.050, -0.078, y)
        lippen = np.exp(-((x / 0.036) ** 2 + ((z - 1.599) / 0.012) ** 2)) * glatt(-0.055, -0.080, y)
        F.farbe = misch(F.farbe, np.array([0.035, 0.026, 0.024], np.float32), lippen * 0.85)
        blut_maul = np.exp(-((x / 0.055) ** 2 + ((z - 1.574) / 0.050) ** 2)) * glatt(-0.045, -0.072, y)
        F.farbe = misch(F.farbe, BLUT * 1.1, np.clip(blut_maul * (0.45 + 0.8 * glatt(0.0, 0.6, fbm(F.p, 55.0, 3, 9))), 0, 1) * 0.88)
        rinnen = glatt(0.22, 0.62, 0.5 + 0.5 * np.sin(x * 300.0 + 1.3)) * glatt(1.605, 1.575, z) * glatt(1.46, 1.52, z) * (x < 0.040) * glatt(-0.045, -0.072, y)
        F.farbe = misch(F.farbe, BLUT, rinnen * 0.82)
        F.h += 0.0006 * blut_maul

        # Hände und Füße: Schmutz, Blut an den Fingern
        haende = glatt(0.735, 0.800, np.abs(x))
        fuesse = glatt(0.115, 0.040, z)
        schmutz(F, 0.65 * haende + 0.55 * fuesse + 0.10 * liv, (0.048, 0.045, 0.038), 13)
        finger = glatt(0.875, 0.960, np.abs(x))
        F.farbe = misch(F.farbe, BLUT * 1.15, finger * (0.45 + 0.4 * fbm(F.p, 65.0, 2, 15)))
        F.h += 0.0005 * finger
        # Kratzer an Unterarmen und Schienbeinen
        for k in range(7):
            zc = 0.28 + k * 0.055
            m = np.exp(-(((z - zc) / 0.0035) ** 2)) * glatt(0.06, 0.10, np.abs(x)) * glatt(0.17, 0.13, np.abs(x)) * glatt(0.0, -0.02, y)
            F.farbe = misch(F.farbe, BLUT * 0.9, m * 0.35)
    teil("haut", BV, BF, U, BW, ((HI[0] - LO[0]) * SKALA, (HI[1] - LO[1]) * SKALA), malen, dichte=0.86,
         zusatz={"lage": lage_haut})


def augen():
    """Trübe, blinde Augen."""
    v, f, uv, fu = M["auge_v"].astype(float), M["auge_f"], M["auge_uv"], M["auge_fu"]
    m = np.array([v[v[:, 0] > 0].mean(0), v[v[:, 0] < 0].mean(0)])
    ok = [i for i, q in enumerate(f) if v[q][:, 0].mean() > 0 and v[q][:, 1].mean() < m[0][1] - 0.002]
    V, F_, U, _ = netzstueck(ok, v, f, uv, fu, None)
    a = np.array([u for q in U for u in q])
    lo2, hi2 = a.min(0) - 0.01, a.max(0) + 0.01
    U = [[tuple((np.array(u) - lo2) * 0.05) for u in q] for q in U]

    def malen(F):
        c = abtasten(bild_lesen("assassine_auge.jpg"), lo2[0] + F.x / 0.05, lo2[1] + F.y / 0.05).astype(np.float32)
        g = c.mean(-1, keepdims=True)
        F.farbe = (np.array([0.38, 0.37, 0.30], np.float32) * (0.45 + 0.9 * g)).astype(np.float32)
        # blutunterlaufen
        r = np.hypot(F.x - F.m[0] * 0.5, F.y - F.m[1] * 0.5) / max(F.m[0] * 0.5, 1e-6)
        F.farbe = misch(F.farbe, BLUT_HELL * 0.9, glatt(0.35, 1.0, r) * 0.55)
        F.rau[:] = 0.10
    teil("auge", V, F_, U, fest(len(V), Head=1.0), tuple((hi2 - lo2) * 0.05), malen, spiegeln=True, dichte=0.85)


# ---------------------------------------------------------------- Haare, Krallen (kleine Röhren)

def zylinder(V, F_, U, W, pfad, radien, kn, breite=0.05, n=6, lage=None):
    """Röhre entlang pfad; uv u = quer (0..breite), v = Länge (Meter)."""
    p = np.asarray(pfad, float)
    k = len(p)
    dist = np.r_[0.0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    o = len(V)
    for i in range(k):
        t = p[min(i + 1, k - 1)] - p[max(i - 1, 0)]
        t = t / (np.linalg.norm(t) + 1e-12)
        a = np.cross(t, [0.0, 0.0, 1.0])
        if np.linalg.norm(a) < 1e-3:
            a = np.array([1.0, 0.0, 0.0])
        a /= np.linalg.norm(a)
        b = np.cross(t, a)
        for j in range(n):
            ang = TAU * j / n
            V.append(p[i] + (a * math.cos(ang) + b * math.sin(ang)) * radien[i])
            w = np.zeros(len(KNOCHEN))
            if isinstance(kn, dict):
                for kk, vv in kn.items():
                    w[IDX[kk]] = vv
            else:
                w[IDX[kn]] = 1.0
            W.append(w)
    for i in range(k - 1):
        for j in range(n):
            j2 = (j + 1) % n
            a0, a1, b0, b1 = o + i * n + j, o + i * n + j2, o + (i + 1) * n + j, o + (i + 1) * n + j2
            F_.append([a0, a1, b1, b0])
            u0, u1 = j / n * breite, (j + 1) / n * breite
            U.append([(u0, dist[i]), (u1, dist[i]), (u1, dist[i + 1]), (u0, dist[i + 1])])


def bezier(a, m, b, n=6):
    t = np.linspace(0, 1, n)[:, None]
    return (1 - t) ** 2 * np.asarray(a, float) + 2 * t * (1 - t) * np.asarray(m, float) + t ** 2 * np.asarray(b, float)


def haare():
    """Wirre, verfilzte Haarsträhnen am Hinterkopf und an den Schläfen."""
    V, F_, U, W = [], [], [], []
    zufall = np.random.default_rng(5)
    # (Lage am Kopf, Richtung)
    kopf_mitte = np.array([0.0, 0.010, 1.715])
    straehnen = []
    # Hinterkopf und Nacken: verfilzte Strähnen fallen am Rücken hinab
    for k in range(12):
        w = math.pi * (0.14 + 0.72 * k / 11)        # Winkel um den Hinterkopf (0 = Mitte hinten)
        # Grundpunkt am Hinterkopf, leicht nach innen unter den Schädel
        dir_v = np.array([math.sin(w) * 0.078, math.cos(w) * 0.092, 0.020])
        root = np.array([0.0, 0.012, 1.700 + 0.055 * math.cos(w * 1.0)]) + dir_v
        laenge = zufall.uniform(0.18, 0.28)
        x0, y0, z0 = root
        tip = np.array([x0 * 0.78 + zufall.uniform(-0.012, 0.012), max(y0, 0.050) + 0.020, z0 - laenge])
        mitte = np.array([x0 * 0.92, max(y0, 0.045) + 0.030, z0 - laenge * 0.42])
        straehnen.append((root, mitte, tip, zufall.uniform(0.008, 0.013)))
    # Schläfen und Seiten: hängen an der Wange vorbei
    for sx in (-1, 1):
        for k in range(3):
            z0 = 1.715 - k * 0.034
            root = np.array([sx * (0.080 - k * 0.006), 0.025 + k * 0.022, z0])
            tip = root + np.array([sx * 0.012 + zufall.uniform(-0.01, 0.01), 0.022 + zufall.uniform(-0.01, 0.02), -zufall.uniform(0.11, 0.18)])
            mitte = root + np.array([sx * 0.020, 0.030, -0.050])
            straehnen.append((root, mitte, tip, zufall.uniform(0.007, 0.011)))
    # wirre Strähne über die Stirn ins Gesicht
    for k, (sx, dx) in enumerate(((1, 0.030), (-1, -0.026))):
        root = np.array([sx * 0.042, -0.040, 1.788])
        tip = root + np.array([dx, -0.080, -0.085 + k * 0.012])
        mitte = root + np.array([dx * 0.7, -0.050, -0.030])
        straehnen.append((root, mitte, tip, 0.008))
    for root, mitte, tip, r in straehnen:
        pfad = bezier(root, mitte, tip, 6)
        rad = [r * x for x in (0.85, 1.0, 0.92, 0.76, 0.55, 0.28)]
        zylinder(V, F_, U, W, pfad, rad, "Head", breite=0.050, n=6)

    def malen(F):
        # dunkles, fettiges Haar mit grauen Strähnen und Knoten
        n = fbm(np.stack([F.x * 30.0, F.y * 6.0, F.x * 0], -1), 1.0, 3, 3)
        f = 0.5 + 0.5 * np.sin(F.x * TAU / 0.0038 + 2.0 * n)
        c = np.array([0.028, 0.024, 0.020], np.float32) * (0.65 + 0.75 * f + 0.35 * n)[..., None]
        grau = glatt(0.55, 0.85, 0.5 + 0.5 * np.sin(F.y * 70.0 + 2.5 * n))
        c = misch(c, np.array([0.16, 0.15, 0.13], np.float32), grau * 0.45)
        F.farbe = c.astype(np.float32)
        F.h = 0.0009 * f + 0.0005 * n
        F.rau[:] = 0.82
        F.met[:] = 0.0
    teil("haare", np.array(V), F_, U, fertig(np.array(W)), (0.050, 0.30), malen, dichte=0.7)


def krallen():
    """Lange, schwarze Krallen an allen zehn Fingern."""
    V, F_, U, W = [], [], [], []
    namen = [str(n) for n in M["sk_namen"]]
    NI = {n: i for i, n in enumerate(namen)}
    for seite in ("l", "r"):
        for finger in ("index", "middle", "ring", "pinky", "thumb"):
            leaf = finger + "_04_leaf_" + seite
            a = np.array(M["sk_kopf"][NI[leaf]], float)
            b = np.array(M["sk_ende"][NI[leaf]], float)
            d = b - a
            d /= np.linalg.norm(d)
            # Krallenfinger: länger, leicht nach unten gekrümmt (Handfläche zeigt in T-Haltung nach unten)
            laenge = 0.062 if finger != "thumb" else 0.050
            tip = b + d * laenge + np.array([0.0, 0.0, -0.030]) + np.array([d[0] * 0.010, 0.0, 0.0])
            kn = finger + "_03_" + seite
            pfad = bezier(a - d * 0.012, b + d * 0.010 + np.array([0, 0, 0.001]), tip, 7)
            rad = [0.0082, 0.0088, 0.0082, 0.0072, 0.0058, 0.0040, 0.0014]
            n0 = len(V)
            zylinder(V, F_, U, W, pfad, rad, {kn: 1.0}, breite=0.045, n=6)
            # Ende schließen
            last = n0 + (len(pfad) - 1) * 6
            tipindex = len(V)
            V.append(tip + d * 0.008)
            W.append(W[last].copy())
            for j in range(6):
                F_.append([last + j, last + (j + 1) % 6, tipindex])
                U.append([(0.0, 0.045), (0.008, 0.045), (0.004, 0.052)])

    def malen(F):
        t = np.clip(F.y / 0.070, 0, 1)
        n = fbm(np.stack([F.x * 40.0, F.y * 9.0, F.x * 0], -1), 1.0, 3, 3)
        c = np.array([0.030, 0.026, 0.022], np.float32) * (0.8 + 0.5 * n)[..., None]
        c = misch(c, np.array([0.235, 0.200, 0.150], np.float32), glatt(0.45, 1.0, t) * 0.85)   # helle Spitze
        c = misch(c, BLUT * 1.2, glatt(0.30, 0.0, t) * 0.55)                                     # Blut am Ansatz
        F.farbe = c.astype(np.float32)
        F.h = 0.0004 * np.sin(F.x * TAU / 0.002) + 0.0003 * n
        F.rau[:] = 0.32 + 0.12 * n
        F.met[:] = 0.0
    teil("krallen", np.array(V), F_, U, fertig(np.array(W)), (0.045, 0.070), malen, dichte=1.0)


# ---------------------------------------------------------------- Lumpen (Stoff für ClothSim)

def lendenschurz():
    def malen(F):
        t = 1 - F.q
        tuch(F, FETZEN, None, 0.0040, 0.0006, 601, 0.4)
        n = fbm(np.stack([(F.u - 0.5) * 10, t * 0.6, t * 0], -1), 1.0, 3, 603)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0070 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.34 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 14, 605)
        # aufgenähter heller Flicken
        q = np.maximum(np.abs(F.x - 0.50) / 0.060, np.abs(F.y - 0.17) / 0.070)
        fk = 1 - glatt(0.95, 1.02, q + 0.05 * fbm(F.p, 55, 2, 607))
        tuch(F, FETZEN_HELL, fk, 0.0032, 0.0006, 609, 0.4)
        F.h += 0.0015 * fk
        naehte(F, (q - 0.90) * 0.06, F.x + F.y, 1.0, 0.011)
        # schmutziger Saum, Blutspritzer
        schmutz(F, 0.55 * glatt(0.40, 1.0, t) + 0.05, (0.070, 0.052, 0.036), 27)
        bl = glatt(0.55, 0.75, fbm(F.p, 22.0, 3, 611))
        F.farbe = misch(F.farbe, BLUT * 0.9, bl * 0.45)
        F.rau = np.clip(F.rau, 0.84, 1)
        saum(F, F.y, 0.095, 613, 8.0)
        for x, y, r, s in ((0.36, 0.14, 0.016, 1), (0.86, 0.16, 0.019, 2), (0.62, 0.26, 0.012, 3)):
            loch(F, x, y, r, 615 + s)
    schoss(malen, z=0.948, auf=0.008, winkel=0.36, lang=0.42, weit=0.105, sp=10, ze=5, masse=(1.30, 0.42), fein=(18, 8), dichte=0.72)


def fetten_umhang():
    def malen(F):
        t = 1 - F.q
        tuch(F, FETZEN, None, 0.0042, 0.0006, 201, 0.45)
        n = fbm(np.stack([(F.u - 0.5) * (8.0 - 2.2 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0080 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        d = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.018, 0.022, d))
        naehte(F, d - 0.020, F.y)
        q = np.maximum(np.abs(F.x - F.m[0] * 0.36) / 0.055, np.abs(F.y - 0.28) / 0.065)
        fk = 1 - glatt(0.95, 1.02, q + 0.05 * fbm(F.p, 50, 2, 207))
        tuch(F, FETZEN_HELL, fk, 0.0032, 0.0006, 209, 0.4)
        F.h += 0.0015 * fk
        schmutz(F, 0.46 * glatt(0.45, 1.0, t) + 0.04, (0.066, 0.052, 0.040), 25)
        bl = glatt(0.60, 0.78, fbm(F.p, 24.0, 3, 211))
        F.farbe = misch(F.farbe, BLUT * 0.9, bl * 0.42 * (1 - t * 0.5))
        F.rau = np.clip(F.rau, 0.84, 1)
        saum(F, F.y, 0.11, 213, 9.5)
        saum(F, d + 0.010, 0.020, 215, 6)
        for x, y, r, s in ((0.18, 0.26, 0.020, 1), (0.50, 0.21, 0.026, 2), (0.33, 0.35, 0.012, 3), (0.64, 0.29, 0.015, 4)):
            loch(F, x, y, r, 217 + s)
    umhang(malen, 0.30, (0.140, 0.105), -0.022)


def seil():
    """Geknotetes Seil um die Hüfte."""
    S = FORM["rumpf"]
    z0 = 0.955
    g = 0.016
    ts = tz([z0 - g, z0 - g + 0.004, z0 + g - 0.004, z0 + g], *RZ)

    def auf(t, w):
        i = np.abs(t - tz(z0, *RZ)) * (RZ[1] - RZ[0])
        return rumpfauf(t, w) + np.where(i > g - 0.003, 0.006, 0.017)

    def malen(F):
        w = F.u * TAU
        y = F.y - F.m[1] / 2
        n = fbm(F.p, 30.0, 3, 41)
        # gedrehte Stränge
        q = np.sin((y / 0.012 + w * 2.0) * TAU)
        c = np.array(SEIL, np.float32) * (0.75 + 0.45 * q + 0.25 * n)[..., None]
        c = misch(c, np.array([0.030, 0.026, 0.020], np.float32), glatt(0.2, -0.8, q) * 0.65)
        F.farbe = c.astype(np.float32)
        F.h = 0.0026 * q + 0.0008 * n
        F.rau[:] = 0.90
        F.met[:] = 0.0
        schmutz(F, 0.10 + 0.3 * np.abs(y) / g, (0.060, 0.048, 0.036), 43)
        # Knoten vorne
        kn = np.exp(-((F.u - 0.5) * F.m[0] / 0.032) ** 2 - (y / 0.024) ** 2)
        F.h += 0.007 * kn
        F.farbe = misch(F.farbe, np.array([0.135, 0.108, 0.070], np.float32), kn * 0.65)
    rohr("seil", S, ts, 14, auf, 0.034, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.9)


BAU = [("Haut", koerperhaut), ("Augen", augen), ("Haare", haare), ("Krallen", krallen),
       ("Seil", seil), ("Lendenschurz", lendenschurz), ("Fetzenumhang", fetten_umhang)]

start("ghoul", BAU)
