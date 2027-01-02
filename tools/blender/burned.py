"""Glutgeborener (brennender Selbstmörder) -> assets/models/burned/

Verkohlter, ausgemergelter Koerper: Aschekruste, freiliegende Rippen, versengte Stummelhaare,
zerfetzte Hose, verbrannte Lumpen und kurzer Brandumhang. Das Spiel legt im Kampf ein
Glutriss-Material ueber den Koerper; Form und Stoffe tragen das Aussehen.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

KOHLE = (0.030, 0.026, 0.024)
KOHLE_HELL = (0.070, 0.058, 0.050)
ASCH = (0.098, 0.090, 0.080)
KNOCHEN = (0.120, 0.105, 0.088)
LUMPE = (0.040, 0.034, 0.028)
LUMPE_D = (0.022, 0.019, 0.017)
KOERPER.update(rumpf=0.010, arme=0.008, beine=0.006)


def stufen(*paare):
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


def kohle(F, maske=None, s=0, hell=1.0):
    """Verkohlte Haut: schwarze Kruste, graue Asche, breite Risse."""
    p = F.p
    grob = fbm(p, 8.0, 4, s + 3)
    fein = fbm(p, 64.0, 3, s + 7)
    riss = zellen(p, 38.0, s + 11)
    c = np.asarray(KOHLE, np.float32) * (0.70 + 0.50 * (grob * 0.5 + 0.5) + 0.25 * fein)[..., None] * hell
    fl = glatt(0.05, 0.50, grob + 0.35 * fein)
    c = misch(c, np.asarray(ASCH, np.float32) * (0.8 + 0.3 * fein)[..., None] * hell, fl * 0.45)
    rr = 1 - glatt(0.0, 0.13, riss)
    c = c * (1 - 0.6 * rr)[..., None]
    # Glut in den tiefsten Rissen (auch ohne Ueberlagerung sichtbar)
    gl = glatt(0.04, 0.0, riss) * glatt(0.0, 0.45, grob + 0.4)
    c = misch(c, np.array([0.55, 0.16, 0.02], np.float32), gl * 0.75)
    h = 0.0010 * grob + 0.0004 * fein - 0.0014 * rr
    r = 0.84 + 0.12 * fein - 0.35 * gl
    return auftragen(F, maske, c, h, r, 0.0)


def knochen(F, d, s=0, farbe=KNOCHEN):
    m = glatt(-F.px, F.px, d)
    dunkel(F, (1 - glatt(0, 0.009, -d)) * (1 - m), 0.75)
    c = np.asarray(farbe, np.float32) * (0.78 + 0.34 * fbm(F.p, 46.0, 3, s))[..., None]
    c = misch(c, np.asarray(KOHLE), glatt(0.2, 0.6, fbm(F.p, 30.0, 3, s + 5)) * 0.55)
    auftragen(F, m, c, 0.0024 * glatt(0.0, 0.004, d), 0.66, 0.0)


# ---------------------------------------------------------------- Beine

def beinzeug():
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.004), (0.86, 0.009), (0.72, 0.008), (0.620, 0.014), (0.585, 0.007), (0.51, 0.006),
                   (0.500, 0.012), (0.49, 0.006), (0.40, 0.006), (0.30, 0.005), (0.20, 0.007), (0.082, 0.012))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        r0 = 0.610 + 0.028 * np.sin(w * 3.0 + 0.6)
        kn = np.exp(-((z - 0.50) / 0.045) ** 2)
        return f(z) + 0.005 * glatt(r0, r0 + 0.035, z) + 0.006 * kn * vorn(w)

    def malen(F):
        z = 0.985 - 0.903 * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        kohle(F, None, 301)
        kn = np.exp(-(((z - 0.50) / 0.040) ** 2 + ((w - math.pi) / 0.60) ** 2))
        F.h += 0.0048 * kn
        F.farbe = misch(F.farbe, np.asarray(ASCH) * 1.3, kn * 0.55)
        # angesengte, zerrissene Hose (ungleichmaessig, rechts laenger)
        r0 = 0.610 + 0.028 * np.sin(w * 3.0 + 0.6) + 0.020 * fbm(F.p, 40, 2, 7)
        hose = glatt(r0, r0 + 0.012, z)
        tuch(F, LUMPE, hose, 0.0034, 0.0005, 303, 0.55)
        falten(F, 0.0042, (14, 14, 40), 305)
        dunkel(F, np.exp(-((z - r0) / 0.013) ** 2) * hose, 0.65)
        # versengte Fransen
        fr = (1 - hose) * glatt(0.54, 0.60, z) * (0.5 + 0.5 * np.sin(X * 170 + 1.3 * np.sin(w * 5)))
        auftragen(F, glatt(0.30, 0.75, fr), np.asarray(LUMPE) * 1.5, 0.002, 0.9, 0.0)
        # glimmende Adern an den Schienbeinen
        gl = np.exp(-((X - 0.02) / 0.012) ** 2) * glatt(0.10, 0.35, z) * (1 - glatt(0.08, 0.02, np.abs(z - 0.30))) * (0.5 + 0.5 * np.sin(z * 90))
        F.farbe = misch(F.farbe, np.array([0.5, 0.14, 0.02]), gl * 0.55)
        schmutz(F, 0.14 - 2.0 * (z - 0.36), (0.03, 0.028, 0.026), 21)
        F.rau = np.clip(F.rau, 0.72, 1)
    rohr("beinzeug", S, tb(zs), 11, auf, 0.903, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def fuesze():
    def malen(F, w, y):
        kohle(F, None, 331)
        zeh = np.exp(-((y + 0.145) / 0.012) ** 2)
        F.h += 0.0030 * zeh * (0.5 + 0.5 * np.sin(w * 6))
        sohle = 1 - glatt(0.80, 0.86, np.minimum(w, TAU - w))
        F.h += sohle * 0.004
        schmutz(F, 0.55 - 0.50 * glatt(0.6, 2.2, np.minimum(w, TAU - w)), (0.028, 0.025, 0.023), 23)
    schuh(malen, 0.002, 0.112)


# ---------------------------------------------------------------- Rumpf

def brustkorb():
    S = FORM["rumpf"]
    zs = [0.845, 0.90, 0.95, 1.00, 1.05, 1.10, 1.15, 1.20, 1.26, 1.32, 1.38, 1.43, 1.448]
    ts = tz(zs, *RZ)

    def rippen(z, w):
        r = np.zeros_like(np.asarray(w, float))
        for z0, k in ((1.00, 0.80), (1.045, 0.92), (1.09, 1.0), (1.135, 1.0), (1.18, 0.94), (1.225, 0.82), (1.27, 0.66)):
            d = (z - (z0 + 0.030 * np.cos((w - math.pi)))) / 0.019
            r = np.maximum(r, k * np.exp(-d * d))
        return r * vorn(w) ** 1.4

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        wirbel = np.zeros_like(np.asarray(w, float))
        for z0 in (0.95, 1.01, 1.07, 1.13, 1.19, 1.25, 1.31, 1.37):
            wirbel = np.maximum(wirbel, np.exp(-((z - z0) / 0.022) ** 2))
        bauch = glatt(0.99, 0.90, z)
        return rumpfauf(t, w) - 0.010 * bauch * vorn(w) ** 1.5 + 0.011 * rippen(z, w) + 0.013 * wirbel * (1 - vorn(w)) ** 3

    def malen(F):
        z = 0.845 + (1.448 - 0.845) * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        kohle(F, None, 501)
        r = rippen(z, w)
        knochen(F, (r - 0.40) * 0.032, 503)
        for z0, k in ((1.00, 0.80), (1.045, 0.92), (1.09, 1.0), (1.135, 1.0), (1.18, 0.94), (1.225, 0.82), (1.27, 0.66)):
            gr = np.exp(-((z - (z0 + 0.030 * np.cos((w - math.pi)))) / 0.019) ** 2) * vorn(w) ** 1.4
            dunkel(F, np.exp(-((z - z0 - 0.030 * np.cos((w - math.pi)) - 0.025) / 0.012) ** 2) * vorn(w) ** 1.4 * k, 0.6)
            F.h += 0.0022 * gr * k
        # eingefallener Bauch, darunter glimmender Brand
        balg = glatt(1.00, 0.90, z) * vorn(w) ** 1.6
        asch = glatt(0.35, 0.85, fbm(F.p, 22, 3, 41)) * balg
        F.farbe = misch(F.farbe, np.asarray(ASCH) * 0.9, asch * 0.5)
        gl = np.exp(-((z - 0.965) / 0.030) ** 2) * vorn(w) ** 2 * (0.6 + 0.4 * np.sin(X * 120)) * glatt(0.2, 0.7, fbm(F.p, 26, 3, 43))
        F.farbe = misch(F.farbe, np.array([0.55, 0.16, 0.02]), gl * 0.7)
        # Wirbelsaeule
        for z0 in (0.95, 1.01, 1.07, 1.13, 1.19, 1.25, 1.31, 1.37):
            d = np.hypot((z - z0) / 0.022, (1 - vorn(w)) * 1.6)
            knochen(F, (np.exp(-d * d) * (1 - vorn(w)) ** 2 - 0.30) * 0.07, 509)
        # Schlüsselbeine
        kh = np.exp(-((z - 1.405) / 0.020) ** 2) * glatt(0.55, 0.75, vorn(w))
        knochen(F, (kh - 0.40) * 0.032, 511)
        schmutz(F, 0.12 - 1.6 * (z - 0.95), (0.03, 0.028, 0.026), 9)
        F.rau = np.clip(F.rau, 0.74, 1)
    rohr("brustkorb", S, ts, 20, auf, 0.603, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.95)


def lappen():
    """Verbrennter, unregelmaessiger Lendenschurz mit Aschegraeten."""
    def malen(F):
        t = 1 - F.q
        tuch(F, LUMPE, None, 0.0040, 0.0006, 421, 0.5)
        n = fbm(np.stack([(F.u - 0.5) * 10, t * 0.6, t * 0], -1), 1.0, 3, 423)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0065 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 15, 425)
        # Brandloecher mit glimmendem Rand
        for x, y, r, s in ((0.36, 0.14, 0.034, 1), (0.80, 0.17, 0.040, 2), (0.60, 0.26, 0.022, 3)):
            d = np.hypot(F.x - x, (F.y - y) * 0.55) / r + 0.5 * fbm(F.p, 34, 3, s + 9)
            rand = np.exp(-((d - 0.85) / 0.14) ** 2)
            F.farbe = misch(F.farbe, np.array([0.48, 0.13, 0.02]), rand * 0.8)
            loch(F, x, y, r, 430 + s)
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.022, 0.024, d)
        tuch(F, LUMPE_D, b, 0.0034, 0.0005, 427, 0.5)
        F.h += 0.0020 * b
        schmutz(F, 0.44 * glatt(0.42, 1.0, t) + 0.03, (0.03, 0.028, 0.026), 27)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.130, 433, 8.5)
    schoss(malen, z=0.945, auf=0.007, winkel=0.40, lang=0.38, weit=0.095, masse=(1.24, 0.40))


# ---------------------------------------------------------------- Arme

def armzeug():
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.008), (0.26, 0.010), (0.35, 0.009), (0.43, 0.008), (0.46, 0.014), (0.49, 0.008),
                   (0.54, 0.010), (0.63, 0.011), (0.705, 0.012), (0.752, 0.022))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        sehne = 0.0025 * np.exp(-((w - math.pi) / 0.30) ** 2)
        return f(x) + sehne * glatt(0.20, 0.28, x) * glatt(0.46, 0.40, x)

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        kohle(F, None, 371)
        ell = np.exp(-(((x - 0.460) / 0.030) ** 2 + ((w - math.pi) / 0.55) ** 2))
        F.h += 0.0046 * ell
        F.farbe = misch(F.farbe, np.asarray(ASCH) * 1.25, ell * 0.6)
        # glimmende Risse am Unterarm
        gl = np.exp(-((x - 0.60) / 0.05) ** 2) * (0.5 + 0.5 * np.sin(w * 5 + x * 40)) * glatt(0.2, 0.75, fbm(F.p, 28, 3, 45))
        F.farbe = misch(F.farbe, np.array([0.5, 0.14, 0.02]), gl * 0.55)
        # angesengter Aermelrest am Oberarm
        rest = glatt(0.34 + 0.03 * np.sin(w * 4), 0.32, x) * glatt(0.16, 0.20, x)
        tuch(F, LUMPE, rest, 0.0032, 0.0005, 373, 0.5)
        falten(F, 0.0020, (26, 9, 9), 373)
        dunkel(F, np.exp(-((x - (0.34 + 0.03 * np.sin(w * 4))) / 0.012) ** 2) * rest, 0.6)
        schmutz(F, -0.12 + 0 * x, (0.03, 0.028, 0.026), 13)
        F.rau = np.clip(F.rau, 0.74, 1)
    ts = ta(xs)
    rohr("armzeug", S, ts, 10, auf, 0.592, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def haende():
    handschuh((0.034, 0.029, 0.026), 0.0028)


# ---------------------------------------------------------------- Kopf

def stoppeln():
    """Versengte, stoppelige Kopfhaut mit kurzen Flammenzipfeln."""
    S = FORM["haube"]
    zs = [1.690, 1.720, 1.752, 1.782, 1.808, 1.832, 1.850, 1.864]
    ts = tz(zs, 1.48, 1.875)

    def auf(t, w):
        z = 1.48 + (1.875 - 1.48) * np.asarray(t, float)
        spitze = (0.5 + 0.5 * np.sin(w * 19.0 + z * 30.0)) * glatt(1.72, 1.84, z)
        buendel = np.exp(-((z - 1.845) / 0.020) ** 2)
        return 0.010 + 0.006 * glatt(1.70, 1.80, z) + 0.012 * spitze + 0.010 * buendel * (0.5 + 0.5 * np.sin(w * 9.0))

    def malen(F):
        z = 1.690 + (1.864 - 1.690) * F.q
        kohle(F, None, 601)
        # helle Aschespitzen an den Stummeln
        sp = (0.5 + 0.5 * np.sin(F.u * TAU * 19.0 + z * 30.0)) * glatt(1.72, 1.84, z)
        F.farbe = misch(F.farbe, np.asarray(KOHLE_HELL) * 1.6, sp * 0.45)
        F.h += 0.0012 * sp
        naehte(F, F.y - 0.010, F.x, 1.0, 0.012)
        F.farbe = misch(F.farbe, np.asarray(LUMPE_D), glatt(1.70, 1.69, z) * 0.6)
    rohr("stoppeln", S, ts, 26, auf, 0.26, malen, "kopf", umkehren=drehsinn(S, ts), dichte=1.0)


# ---------------------------------------------------------------- Stoff

def umhang_brand():
    """Kurzer, an den Raendern verbrennter Umhang."""
    def malen(F):
        t = 1 - F.q
        tuch(F, LUMPE_D, None, 0.0042, 0.0006, 201, 0.5)
        n = fbm(np.stack([(F.u - 0.5) * (8.0 - 2.0 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0080 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        d = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.016, 0.020, d))
        naehte(F, d - 0.018, F.y)
        # angesengter Saum mit Glutkante
        gl = np.exp(-((F.y - 0.160) / 0.030) ** 2) * (0.5 + 0.5 * fbm(F.p, 26, 3, 23))
        F.farbe = misch(F.farbe, np.array([0.42, 0.11, 0.02]), gl * 0.75)
        schmutz(F, 0.46 * glatt(0.45, 1.0, t) + 0.04, (0.03, 0.028, 0.026), 25)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.17, 209, 7.5)
        saum(F, d + 0.008, 0.020, 211, 6)
        for x, y, r, s in ((0.18, 0.26, 0.022, 1), (0.50, 0.21, 0.028, 2), (0.33, 0.36, 0.013, 3), (0.64, 0.29, 0.016, 4)):
            loch(F, x, y, r, 213 + s)
    umhang(malen, 0.60, (0.195, 0.155), 0.012)


BAU = [("Beinzeug", beinzeug), ("Fueße", fuesze), ("Brustkorb", brustkorb), ("Lappen", lappen),
       ("Armzeug", armzeug), ("Haende", haende), ("Kopf und Augen", kopf), ("Stoppeln", stoppeln), ("Umhang", umhang_brand)]

start("burned", BAU)
