"""Aschling (kleiner, duerrer Diener der Asche) -> assets/models/aschling/

Ausgemergelter Ascheknecht: graue, rissige Haut mit vorstehenden Rippen und Wirbelsaeule,
zerlumpte Hose, Beinwickel, zerfetzte Kapuze und kurzer Aschetabard.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

ASCH = (0.050, 0.046, 0.043)
ASCH_HELL = (0.112, 0.104, 0.095)
KNOCHEN = (0.170, 0.155, 0.130)
LUMPE = (0.076, 0.068, 0.058)
LUMPE_D = (0.036, 0.032, 0.028)
BINDE = (0.092, 0.084, 0.071)
KOERPER.update(rumpf=0.010, arme=0.008, beine=0.006)


def stufen(*paare):
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


def asche(F, maske=None, s=0, hell=1.0):
    """Aschegraue, rissige Haut mit dunklen Rissen und hellen Flecken."""
    p = F.p
    grob = fbm(p, 8.0, 4, s + 3)
    fein = fbm(p, 62.0, 3, s + 7)
    riss = zellen(p, 52.0, s + 11)
    c = np.asarray(ASCH, np.float32) * (0.72 + 0.45 * (grob * 0.5 + 0.5) + 0.22 * fein)[..., None] * hell
    fl = glatt(0.10, 0.55, grob + 0.35 * fein)
    c = misch(c, np.asarray(ASCH_HELL, np.float32) * (0.85 + 0.30 * fein)[..., None] * hell, fl * 0.55)
    rr = 1 - glatt(0.0, 0.10, riss)
    c = c * (1 - 0.55 * rr)[..., None]
    h = 0.0008 * grob + 0.0003 * fein - 0.0010 * rr
    return auftragen(F, maske, c, h, 0.84 + 0.12 * fein, 0.0)


def knochen(F, d, s=0, farbe=KNOCHEN):
    """Freiliegender Knochen: heller, glatter, mit dunklem Saum."""
    m = glatt(-F.px, F.px, d)
    dunkel(F, (1 - glatt(0, 0.008, -d)) * (1 - m), 0.7)
    c = np.asarray(farbe, np.float32) * (0.82 + 0.35 * fbm(F.p, 50.0, 3, s))[..., None]
    auftragen(F, m, c, 0.0022 * glatt(0.0, 0.004, d), 0.62, 0.0)


# ---------------------------------------------------------------- Beine

def beinzeug():
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.004), (0.86, 0.009), (0.70, 0.008), (0.660, 0.014), (0.630, 0.007), (0.57, 0.006),
                   (0.505, 0.012), (0.495, 0.006), (0.40, 0.006), (0.30, 0.005), (0.20, 0.006), (0.082, 0.011))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        r0 = 0.650 + 0.020 * np.sin(w * 3.0)
        hose = glatt(r0, r0 + 0.030, z)
        kn = np.exp(-((z - 0.50) / 0.045) ** 2)
        return f(z) + 0.004 * hose + 0.006 * kn * vorn(w)

    def malen(F):
        z = 0.985 - 0.903 * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        asche(F, None, 301)
        # Knochiges Knie
        kn = np.exp(-(((z - 0.50) / 0.040) ** 2 + ((w - math.pi) / 0.60) ** 2))
        F.h += 0.0045 * kn
        F.farbe = misch(F.farbe, np.asarray(KNOCHEN) * (0.9 + 0.2 * fbm(F.p, 55, 2, 9))[..., None], kn * 0.55)
        # Zerfetzte Hose oben
        rand_o = 0.650 + 0.020 * np.sin(w * 3.0) + 0.016 * fbm(F.p, 42, 2, 7)
        hose = glatt(rand_o, rand_o + 0.012, z)
        tuch(F, LUMPE, hose, 0.0034, 0.0005, 303, 0.55)
        falten(F, 0.0042, (14, 14, 40), 305)
        dunkel(F, np.exp(-((z - rand_o) / 0.013) ** 2) * hose, 0.6)
        # Fransen haengen an der Kante herunter
        frans = glatt(0.60, 0.655, z) * (1 - hose) * (0.5 + 0.5 * np.sin(X * 190 + 1.3 * np.sin(w * 5)))
        F.farbe = misch(F.farbe, np.asarray(LUMPE_D) * 1.6, glatt(0.35, 0.8, frans) * 0.8)
        # Beinwickel unten
        mw = glatt(0.400, 0.395, z) * glatt(0.065, 0.085, z)
        qq = (z + 0.026 * np.sin(w + 0.7) + 0.007 * np.sin(w * 2)) / 0.032
        ph = qq - np.floor(qq)
        tuch(F, BINDE, mw, 0.0030, 0.0005, 307, 0.5)
        F.h += mw * 0.0030 * (1 - ph * 0.7) * (ph > 0.08)
        dunkel(F, mw * np.exp(-ph * 13) * (ph < 0.26), 0.55)
        for z0 in (0.365, 0.235):
            riemen(F, z - z0 - 0.005 * np.sin(w), F.x, 0.0075, LUMPE_D, 0.0030, 311)
        schmutz(F, 0.14 - 2.0 * (z - 0.36), (0.046, 0.042, 0.038), 21)
        F.rau = np.clip(F.rau, 0.7, 1)
    rohr("beinzeug", S, tb(zs), 11, auf, 0.903, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def fuesze():
    """Nackter, aschgrauer Fuss mit langen Zehen."""
    def malen(F, w, y):
        asche(F, None, 331)
        F.p = F.p * 1.0
        # Sehnen auf dem Spann
        g = np.exp(-((F.x - 0.10) / 0.004) ** 2) * glatt(0.02, -0.06, y)
        F.h += 0.0018 * g * (0.5 + 0.5 * np.sin(F.x * 900))
        zeh = np.exp(-((y + 0.145) / 0.012) ** 2)
        F.h += 0.0030 * zeh * (0.5 + 0.5 * np.sin(w * 6))
        dunkel(F, (1 - zeh) * 0.25, 0.5)
        schmutz(F, 0.55 - 0.50 * glatt(0.6, 2.2, np.minimum(w, TAU - w)), (0.042, 0.038, 0.034), 23)
    schuh(malen, 0.0, 0.112)


# ---------------------------------------------------------------- Rumpf

def brustkorb():
    """Duerrer Rumpf mit Rippen, Wirbel und eingefallener Bauch."""
    S = FORM["rumpf"]
    zs = [0.845, 0.90, 0.95, 1.00, 1.05, 1.10, 1.15, 1.20, 1.26, 1.32, 1.38, 1.43, 1.448]
    ts = tz(zs, *RZ)

    def rippen(z, w):
        r = np.zeros_like(np.asarray(w, float))
        for z0, k in ((1.00, 0.80), (1.045, 0.92), (1.09, 1.0), (1.135, 1.0), (1.18, 0.94), (1.225, 0.82), (1.27, 0.66)):
            d = (z - (z0 + 0.030 * np.cos((w - math.pi))) ) / 0.019
            r = np.maximum(r, k * np.exp(-d * d))
        return r * vorn(w) ** 1.4

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        wirbel = np.zeros_like(np.asarray(w, float))
        for z0 in (0.95, 1.01, 1.07, 1.13, 1.19, 1.25, 1.31, 1.37):
            wirbel = np.maximum(wirbel, np.exp(-((z - z0) / 0.022) ** 2))
        bauch = glatt(0.99, 0.90, z)
        return rumpfauf(t, w) - 0.010 * bauch * vorn(w) ** 1.5 + 0.010 * rippen(z, w) + 0.012 * wirbel * (1 - vorn(w)) ** 3

    def malen(F):
        z = 0.845 + (1.448 - 0.845) * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        asche(F, None, 501)
        # Rippen tragen Knochenfarbe, die Zischenraeume bleiben dunkel
        r = rippen(z, w)
        knochen(F, (r - 0.42) * 0.030, 503)
        for z0, k in ((1.00, 0.80), (1.045, 0.92), (1.09, 1.0), (1.135, 1.0), (1.18, 0.94), (1.225, 0.82), (1.27, 0.66)):
            d = (z - (z0 + 0.030 * np.cos((w - math.pi)))) / 0.019
            gr = np.exp(-d * d) * vorn(w) ** 1.4
            dunkel(F, np.exp(-((z - z0 - 0.030 * np.cos((w - math.pi)) - 0.024) / 0.012) ** 2) * vorn(w) ** 1.4 * k, 0.5)
            F.h += 0.0020 * gr * k
        # eingefallener Bauch
        balg = glatt(1.00, 0.90, z) * vorn(w) ** 1.6
        asche(F, balg * 0.8, 507, 0.85)
        # Wirbelsaeule am Ruecken
        for z0 in (0.95, 1.01, 1.07, 1.13, 1.19, 1.25, 1.31, 1.37):
            d = np.hypot((z - z0) / 0.022, (1 - vorn(w)) * 1.6)
            knochen(F, (np.exp(-d * d) * (1 - vorn(w)) ** 2 - 0.30) * 0.06, 509)
        # Schlüsselbeine
        kh = np.exp(-((z - 1.405) / 0.020) ** 2) * glatt(0.55, 0.75, vorn(w))
        knochen(F, (kh - 0.40) * 0.030, 511)
        schmutz(F, 0.10 - 1.6 * (z - 0.95), (0.05, 0.046, 0.042), 9)
        F.rau = np.clip(F.rau, 0.72, 1)
    rohr("brustkorb", S, ts, 20, auf, 0.603, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.95)


def lappen():
    """Zerfetzter, schmaler Aschetabard um die Huefte."""
    def malen(F):
        t = 1 - F.q
        tuch(F, LUMPE, None, 0.0040, 0.0006, 421, 0.45)
        n = fbm(np.stack([(F.u - 0.5) * 10, t * 0.6, t * 0], -1), 1.0, 3, 423)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0065 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 15, 425)
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.022, 0.024, d)
        tuch(F, LUMPE_D, b, 0.0034, 0.0005, 427, 0.5)
        F.h += 0.0020 * b
        for u0 in (0.34, 0.66):
            naehte(F, (F.u - u0) * F.m[0], F.y)
        schmutz(F, 0.42 * glatt(0.42, 1.0, t) + 0.03, (0.052, 0.046, 0.038), 27)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.115, 433, 8.5)
        for x, y, r, s in ((0.36, 0.12, 0.016, 1), (0.85, 0.14, 0.020, 2), (0.62, 0.22, 0.012, 3)):
            loch(F, x, y, r, 435 + s)
    schoss(malen, z=0.948, auf=0.007, winkel=0.36, lang=0.40, weit=0.095, masse=(1.24, 0.40))


# ---------------------------------------------------------------- Arme

def armzeug():
    """Duerrer, sehniger Arm; Unterarm teilweise umwickelt."""
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.008), (0.26, 0.010), (0.35, 0.009), (0.43, 0.008), (0.47, 0.013), (0.49, 0.008),
                   (0.54, 0.009), (0.62, 0.009), (0.70, 0.010), (0.752, 0.020))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        sehne = 0.0025 * np.exp(-((w - math.pi) / 0.30) ** 2)
        return f(x) + sehne * glatt(0.20, 0.28, x) * glatt(0.46, 0.40, x)

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        asche(F, None, 371)
        # Ellenknochen am Ellbogen
        ell = np.exp(-(((x - 0.455) / 0.026) ** 2 + ((w - math.pi) / 0.55) ** 2))
        F.h += 0.0042 * ell
        F.farbe = misch(F.farbe, np.asarray(KNOCHEN) * (0.9 + 0.2 * fbm(F.p, 60, 2, 5))[..., None], ell * 0.5)
        # Unterarmwickel
        mw = glatt(0.492, 0.498, x) * glatt(0.665, 0.650, x)
        qq = (x + 0.020 * np.sin(w + 0.5)) / 0.030
        ph = qq - np.floor(qq)
        tuch(F, BINDE, mw, 0.0030, 0.0005, 373, 0.5)
        F.h += mw * 0.0028 * (1 - ph * 0.7) * (ph > 0.08)
        dunkel(F, mw * np.exp(-ph * 13) * (ph < 0.25), 0.55)
        for x0 in (0.515, 0.625):
            riemen(F, x - x0, F.x, 0.0065, LUMPE_D, 0.0028, 375)
        schmutz(F, -0.12 + 0 * x, (0.046, 0.042, 0.038), 13)
        F.rau = np.clip(F.rau, 0.72, 1)
    ts = ta(xs)
    rohr("armzeug", S, ts, 10, auf, 0.592, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def haende():
    handschuh((0.052, 0.047, 0.043), 0.0028)


# ---------------------------------------------------------------- Kapuze

def kapuze():
    def rand(F, s, d):
        # zerrissener Saum: unregelmaessige Fransen
        zahn = 0.030 + 0.018 * fbm(np.stack([np.arctan2(s, 1.0) * 3.0, F.y * 6.0, F.y * 0], -1), 1.0, 3, 33)
        F.farbe = misch(F.farbe, np.array([0.026, 0.023, 0.020]), (1 - glatt(0.0, 0.02, d - zahn)) * 0.7)
        naehte(F, d - 0.022, F.y)
        naehte(F, d - 0.040, F.y)
    haube(LUMPE_D, (0.060, 0.054, 0.046), rand)


def umhang_rest():
    """Kurzer, zerfetzter Aschefetzen am Ruecken."""
    def malen(F):
        t = 1 - F.q
        tuch(F, LUMPE_D, None, 0.0042, 0.0006, 201, 0.45)
        n = fbm(np.stack([(F.u - 0.5) * (8.0 - 2.0 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0080 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        d = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.016, 0.020, d))
        naehte(F, d - 0.018, F.y)
        schmutz(F, 0.46 * glatt(0.45, 1.0, t) + 0.04, (0.058, 0.052, 0.044), 25)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.20, 209, 7.0)
        saum(F, d + 0.008, 0.020, 211, 6)
        for x, y, r, s in ((0.18, 0.24, 0.020, 1), (0.50, 0.19, 0.026, 2), (0.33, 0.33, 0.012, 3), (0.64, 0.27, 0.015, 4)):
            loch(F, x, y, r, 213 + s)
    umhang(malen, 0.66, (0.180, 0.140), 0.010)


BAU = [("Beinzeug", beinzeug), ("Fuesse", fuesze), ("Brustkorb", brustkorb), ("Tabard", lappen),
       ("Armzeug", armzeug), ("Handschuhe", haende), ("Kopf und Augen", kopf), ("Kapuze", kapuze), ("Umhang", umhang_rest)]

start("aschling", BAU)
