"""Mater Seraphine, Phase 2: der Engel aus Gebein -> assets/models/mutter_knochen/

Nur noch Gebein: Schädel mit leeren Augenhöhlen, Brustkorb mit freiliegenden Rippen und Wirbelsäule,
dünne Knochenarme, Becken und ein Stummel Schwanzwirbel. Die Flügelarme, der Heiligenschein und der
Knochenschweif kommen weiter als Anbauten aus dem Boss-Kit (mutter.gd, look()).
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

BEIN = (0.370, 0.342, 0.300)
BEIN_HELL = (0.470, 0.438, 0.386)
BEIN_DUNKEL = (0.150, 0.128, 0.105)
INNEN = (0.010, 0.010, 0.011)
GLUT = (0.300, 0.860, 0.560)
KOERPER.update(rumpf=-0.028, arme=-0.030, beine=-0.020)


def knochen(F, stark=1.0):
    """Elfenbeinfarbener Knochen mit Flecken, Rissen und dunklen Adern."""
    n1 = fbm(F.p, 26.0, 4, 801)
    n2 = fbm(F.p, 90.0, 3, 803)
    c = np.array(BEIN, np.float32)[None, None, :] * (0.72 + 0.42 * n1[..., None]) * (0.90 + 0.20 * n2[..., None])
    F.farbe = misch(F.farbe, c.astype(np.float32), np.clip(stark, 0, 1))
    F.farbe = misch(F.farbe, np.array(BEIN_HELL), glatt(0.25, 0.75, n1) * 0.35 * stark)
    F.farbe = misch(F.farbe, np.array(BEIN_DUNKEL), glatt(0.15, 0.55, fbm(F.p, 15.0, 3, 805)) * 0.45 * stark)
    # Haarrisse
    ri = np.exp(-(np.abs(fbm(F.p, 46.0, 3, 807)) / 0.018) ** 2) * glatt(0.05, 0.4, fbm(F.p, 17.0, 3, 809))
    F.farbe = misch(F.farbe, np.array([0.045, 0.038, 0.030]), ri * 0.75 * stark)
    F.h -= 0.0010 * ri * stark
    F.rau[:] = 0.56 + 0.10 * n2
    F.met[:] = 0.0


# ---------------------------------------------------------------- Rumpf

def brustkorb():
    """Brustkorb: Rippen, Brustbein, Wirbelsäule; in der Taille eng, darunter das Becken."""
    S = FORM["rumpf"]
    zs = [0.80, 0.84, 0.875, 0.91, 0.95, 1.00, 1.05, 1.10, 1.15, 1.20, 1.26, 1.32, 1.38, 1.43, 1.46]
    ts = tz(zs, *RZ)
    H = 1.46 - 0.80

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        v = vorn(w)
        brust = glatt(1.08, 1.24, z) * glatt(1.48, 1.36, z)
        taille = glatt(0.86, 0.98, z) * glatt(1.12, 1.02, z)
        becken = glatt(0.90, 0.82, z)
        return -0.030 + 0.034 * brust * (0.55 + 0.45 * v) - 0.038 * taille + 0.026 * becken

    def malen(F):
        z = 0.80 + H * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        v = vorn(w)
        # Rippenbögen: hinten flach, vorne tief nach unten geschwungen
        q = (z + 0.10 - 0.085 * v ** 0.8) / 0.044
        k = np.floor(q)
        ph = q - k
        brust = glatt(1.075, 1.13, z) * glatt(1.435, 1.38, z)
        rippe = glatt(-0.02, 0.12, ph) * glatt(0.62, 0.42, ph) * brust
        # Die obersten Rippen sind kürzer, die untersten schweben frei
        breit = glatt(0.12, 0.30, v)
        kurzm = np.clip(1.0 - 0.25 * (k > 6) - 0.15 * (k < 1), 0, 1)
        rippe = rippe * np.where(v < 0.10, 0.0, 1.0)
        # Brustbein in der Mitte
        st = kante(np.abs(X), 0.013, F.px) * (v > 0.55) * brust
        knochen(F, np.clip(rippe * kurzm + st, 0, 1))
        F.h += 0.0065 * rippe * kurzm + 0.0040 * st
        # Knorpelspitzen am Übergang zum Brustbein
        dunkel(F, (1 - glatt(0.045, 0.085, np.abs(X))) * rippe * (v > 0.5), 0.35)
        # Wirbelsäule hinten: Dornfortsätze und Wirbelkörper, in der Taille frei stehend
        hinten = v < 0.42
        wz = (z / 0.038) % 1
        wirbel = hinten * glatt(0.02, 0.16, wz) * glatt(0.86, 0.66, wz) * (np.abs(X) < 0.032)
        quer = hinten * np.exp(-((np.abs(X) - 0.034) / 0.010) ** 2) * glatt(0.10, 0.30, wz) * glatt(0.80, 0.60, wz)
        knochen(F, np.clip(wirbel + 0.8 * quer, 0, 1))
        F.h += 0.0060 * wirbel + 0.0040 * quer
        # Beckenschaufeln
        becken = glatt(0.895, 0.865, z)
        schaufel = becken * np.where(v > 0.55, glatt(0.10, 0.22, v) * glatt(0.022, 0.045, np.abs(np.abs(X) - 0.085)), 0.65)
        knochen(F, np.clip(schaufel, 0, 1) * 0.95)
        F.h += 0.0060 * schaufel
        # Schlüsselbeine oben
        schl = kante(np.abs(z - (1.435 - 0.030 * np.abs(X) ** 0.7)), 0.011, F.px) * (v > 0.30) * (np.abs(X) < 0.15) * (np.abs(X) > 0.018)
        knochen(F, np.clip(schl, 0, 1))
        F.h += 0.0055 * schl
        # Vertiefungen zwischen den Rippen bleiben schwarz und tief
        tief = (1 - glatt(-0.05, 0.10, ph)) * brust
        F.h -= 0.0040 * tief
        schmutz(F, 0.05 + 0.0 * z, (0.045, 0.040, 0.033), 9)
        F.farbe = np.where((F.farbe.sum(-1) < 0.02)[..., None], np.array(INNEN, np.float32), F.farbe)
    rohr("brustkorb", S, ts, 20, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.05)


def beckenschwanz():
    """Stummel des Rückgrats unter dem Becken (der Knochenschweif des Kits setzt daran an)."""
    zs = np.linspace(0.84, 0.70, 7)
    P = []
    for i, z in enumerate(zs):
        t = i / (len(zs) - 1)
        r = 0.044 * (1 - 0.62 * t) + 0.010 * t
        y0 = 0.018 + 0.020 * t
        ring = []
        for j in range(11):
            a = TAU * j / 10
            ring.append((math.sin(a) * r, y0 + math.cos(a) * r * 0.85, z))
        P.append(ring)
    P = np.array(P)
    b, h = 0.30, 0.16
    v, f, uv = gitter(P, np.linspace(0, 1, len(zs)), np.linspace(0, 1, 11), b, h, True, False)
    if np.dot(np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]]), v[f[0][0]] - np.array([0, 0.03, 0.77])) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen2(F):
        z = 0.84 - 0.14 * F.q
        wz = (z / 0.034) % 1
        F.farbe[:] = np.array(INNEN, np.float32)
        w = glatt(0.06, 0.22, wz) * glatt(0.88, 0.64, wz)
        knochen(F, w)
        F.h += 0.005 * w
        schmutz(F, 0.1, (0.04, 0.035, 0.03), 11)
    teil("beckenschwanz", v, f, uv, fest(len(v), pelvis=1.0), (b, h), malen2, dichte=1.0)


# ---------------------------------------------------------------- Arme

def armknochen():
    S = FORM["arm"]
    xs = [0.16, 0.24, 0.31, 0.345, 0.372, 0.40, 0.44, 0.52, 0.60, 0.66, 0.70, 0.735, 0.76, 0.785]

    def auf(t, w):
        x = 0.13 + 0.65 * t
        # Gelenkköpfe an Schulter, Ellbogen, Handgelenk; dazwischen dünne Knochenschäfte
        g = 0.014 * np.exp(-((x - 0.19) / 0.035) ** 2) + 0.017 * np.exp(-((x - 0.365) / 0.030) ** 2) + 0.011 * np.exp(-((x - 0.735) / 0.028) ** 2)
        schaft = -0.020 + 0.006 * (np.cos((w - math.pi) * 2) ** 2) * glatt(0.40, 0.44, x) * glatt(0.75, 0.70, x)
        return schaft + g

    def malen(F):
        x = 0.16 + 0.625 * F.q
        w = F.u * TAU
        F.farbe[:] = np.array(INNEN, np.float32)
        knochen(F, 1.0)
        # Gelenke dunkler und breiter
        for x0, s in ((0.19, 0.032), (0.365, 0.028), (0.735, 0.026)):
            g = np.exp(-((x - x0) / s) ** 2)
            dunkel(F, g * 0.45, 0.5)
            F.h += 0.0030 * g * (0.5 + 0.5 * np.cos(w * 5))
        # Speiche und Elle: zwei Längsrillen am Unterarm
        rill = np.exp(-((np.abs(w - math.pi) - 0.55) * 0.03 / 0.006) ** 2) * glatt(0.42, 0.48, x) * glatt(0.72, 0.68, x)
        F.h -= 0.0025 * rill
        dunkel(F, rill, 0.7)
        # getrocknete Sehnenreste am Oberarm
        sehne = glatt(0.5, 0.8, fbm(np.stack([F.u * 9, x * 14, F.u * 0], -1), 1.0, 3, 813)) * glatt(0.22, 0.27, x) * glatt(0.36, 0.31, x)
        F.farbe = misch(F.farbe, np.array([0.060, 0.048, 0.038]), sehne * 0.8)
        schmutz(F, -0.15 + 0 * x, s=13)
    ts = ta(xs)
    rohr("armknochen", S, ts, 12, auf, 0.625, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.1)
    starr(0.45, 0.03, 0, "upperarm_l", "lowerarm_l")


def haende():
    handschuh(BEIN, 0.0022)


# ---------------------------------------------------------------- Kopf

HZ = [1.556, 1.575, 1.600, 1.630, 1.660, 1.695, 1.730, 1.770, 1.810, 1.845, 1.868]
#      halbe Breite, vorne, hinten (Achse y = -0.030)
HP = [(0.028, 0.052, 0.042), (0.038, 0.062, 0.052), (0.050, 0.073, 0.064), (0.060, 0.080, 0.080), (0.066, 0.084, 0.092),
      (0.070, 0.083, 0.100), (0.070, 0.078, 0.100), (0.062, 0.068, 0.092), (0.046, 0.050, 0.074), (0.024, 0.026, 0.044), (0.004, 0.005, 0.010)]


def schaedelpunkt(z, w, auf=0.0):
    z, w = np.broadcast_arrays(np.asarray(z, float), np.asarray(w, float))
    b, v, h = (np.interp(z, HZ, [p[k] for p in HP]) for k in range(3))
    c, s = np.cos(w), np.sin(w)                      # w = 0 hinten, pi vorne
    r = 1 + auf / 0.07
    return np.stack([b * s * r, -0.030 + np.where(c > 0, h, v) * c * r, z + 0 * c], -1)


def schaedel():
    n = 18
    ws = np.linspace(0, TAU, n + 1)
    P = np.array([schaedelpunkt(z, ws) for z in HZ])
    b, h = 0.62, 0.34
    ys = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, 5], axis=0), axis=-1))]
    ys = ys / ys[-1]
    v, f, uv = gitter(P, ys, ws / TAU, b, h, True, False)
    if np.cross(v[f[40][1]] - v[f[40][0]], v[f[40][2]] - v[f[40][0]]) @ (v[f[40][0]] - [0, -0.03, 1.70]) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        X = F.x - b / 2
        z = np.interp(F.q, ys, HZ)
        F.farbe[:] = np.array(INNEN, np.float32)
        knochen(F, 1.0)
        # Stirnnaht und Kranznaht, feine Schädelnähte
        naht = np.exp(-((np.abs(X) - 0.004 * np.sin(z * 300)) / 0.0016) ** 2) * (z > 1.755)
        naht = np.maximum(naht, np.exp(-((z - 1.782 - 0.02 * np.sin(X * 90)) / 0.0018) ** 2) * (np.abs(X) < 0.10))
        dunkel(F, naht, 0.6)
        F.h -= 0.0012 * naht
        # Schläfen eingesunken
        schl = np.exp(-(((np.abs(X) - 0.062) / 0.018) ** 2 + ((z - 1.685) / 0.030) ** 2))
        dunkel(F, schl * 0.6, 0.45)
        F.h -= 0.0040 * schl
        # Jochbögen
        joch = np.exp(-((z - (1.648 + 0.25 * np.abs(X) ** 1.2)) / 0.0055) ** 2) * (np.abs(X) > 0.030) * (np.abs(X) < 0.082)
        F.farbe = misch(F.farbe, np.array(BEIN_HELL), joch * 0.4)
        F.h += 0.0025 * joch
        # Augenhöhlen: tief und schwarz, mit einem Rest grünem Schimmer
        for sx in (-1, 1):
            e = np.hypot((X - sx * 0.031) / 0.0245, (z - 1.690) / 0.0215)
            m = 1 - glatt(0.78, 1.04, e + 0.06 * fbm(F.p, 60, 2, 821))
            F.farbe = misch(F.farbe, np.array(INNEN), m * 0.96)
            F.h -= 0.0125 * m
            F.met *= 1 - m
            gl = np.exp(-((e - 0.30) / 0.16) ** 2) * m
            F.farbe = misch(F.farbe, np.array(GLUT) * 0.55, gl * 0.55)
            rand_ = np.exp(-((e - 1.02) / 0.11) ** 2)
            dunkel(F, rand_ * 0.5, 0.4)
            F.farbe = misch(F.farbe, np.array(BEIN_HELL), rand_ * 0.25)
        # Nasenöffnung: Dreieck
        nz = 1.652 - 0.018 * np.clip(1 - np.abs(X) / 0.017, 0, 1)
        no = np.maximum(np.abs(X) - 0.017 * np.clip((z - 1.618) / 0.034, 0, 1), np.maximum(1.618 - z, z - 1.655))
        nm = 1 - glatt(-0.002, 0.004, no + 0.5 * fbm(F.p, 70, 2, 823))
        F.farbe = misch(F.farbe, np.array(INNEN), nm * 0.95)
        F.h -= 0.009 * nm
        F.met *= 1 - nm
        # Kiefer und Zähne
        lade = (1 - glatt(1.596, 1.604, z)) * 1.0
        zahn = np.abs(((X / 0.0125) % 1) - 0.5) * 0.0125
        zr = (1 - glatt(0.0035, 0.0055, zahn)) * lade * (z > 1.574) * (z < 1.606) * (np.abs(X) < 0.048)
        dunkel(F, zr * 0.75, 0.55)
        F.h -= 0.0010 * zr
        mund = np.exp(-((z - 1.607) / 0.0026) ** 2) * (np.abs(X) < 0.050)
        F.farbe = misch(F.farbe, np.array(INNEN), mund * 0.95)
        F.h -= 0.005 * mund
        kim = np.exp(-((z - 1.566) / 0.008) ** 2) * (np.abs(X) < 0.034)
        F.farbe = misch(F.farbe, np.array([0.16, 0.14, 0.11]), kim * 0.5)
        schmutz(F, 0.10 - 0.6 * glatt(1.58, 1.72, z), (0.040, 0.034, 0.028), 27)
    teil("schaedel", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.25,
         zusatz={"lage": lambda u, q: schaedelpunkt(np.interp(q, ys, HZ), u * TAU)})


def halswirbel():
    S = FORM["hals"]
    zs = [1.44, 1.50, 1.56, 1.60]

    def malen(F):
        z = 1.44 + 0.16 * F.q
        wz = (z / 0.030) % 1
        F.farbe[:] = np.array(INNEN, np.float32)
        w = glatt(0.08, 0.25, wz) * glatt(0.88, 0.62, wz)
        knochen(F, w)
        F.h += 0.004 * w
    rohr("halswirbel", S, tz(zs, 1.46, 1.68), 10, lambda t, w: 0.004 + 0.012 * np.exp(-((t - 0.6) / 0.5) ** 2), 0.16, malen, "kopf", umkehren=drehsinn(S, tz(zs, 1.46, 1.68)), dichte=0.9)


BAU = [("Brustkorb", brustkorb), ("Beckenschwanz", beckenschwanz), ("Armknochen", armknochen), ("Hände", haende),
       ("Schädel", schaedel), ("Halswirbel", halswirbel)]

start("mutter_knochen", BAU)
