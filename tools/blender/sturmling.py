"""Sturmling (Gewittersucher, Klinge aus dem Land hinter dem Gewitter) -> assets/models/sturmling/

Dunkles Leder unter blassem, windzerzaustem Tuch: helle Kapuze, weißgrauer Schulterkragen,
zerfetzte helle Mantelschöße und ein langer blasser Umhang mit aufgestickten blauen Blitzen.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

LEDER = (0.030, 0.030, 0.034)
LEDER_HELL = (0.048, 0.048, 0.054)
TUCH = (0.300, 0.318, 0.360)
TUCH_HELL = (0.420, 0.445, 0.500)
TUCH_DUNKEL = (0.090, 0.100, 0.125)
BINDE = (0.360, 0.380, 0.420)
STURM = (0.120, 0.360, 0.820)
RIEMEN_D = (0.030, 0.030, 0.034)
HOSE_D = (0.022, 0.022, 0.026)
KOERPER.update(rumpf=0.018, arme=0.014, beine=0.010)


def blitz(F, x, y, laenge=0.16, dicke=0.0035, s=0, farbe=STURM):
    """Aufgestickter Blitz: Zickzack-Linie auf dem Stoff."""
    n = fbm(F.p, 60.0, 2, s)
    yy = (F.y - y) / laenge
    schritt = np.floor(yy * 3.0 + 0.5)
    xs = x + 0.022 * np.where(np.mod(schritt, 2.0) > 0.5, 1.0, -1.0)
    m = (np.abs(F.x - xs) < dicke) * (yy > 0.0) * (yy < 1.0)
    m = m * (1.0 - glatt(0.25, 0.5, np.abs(n)))
    F.h += 0.0016 * m
    F.farbe = misch(F.farbe, np.asarray(farbe), m * 0.85)
    F.rau = np.clip(F.rau - 0.15 * m, 0.05, 1.0)
    return m


def beinzeug():
    """Dunkle Beinkleider unter dem hellen Umhang."""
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
        tuch(F, HOSE_D, None, 0.0034, 0.0005, 161, 0.4)
        n = fbm(np.stack([np.sin(w) * 0.45, np.cos(w) * 0.45, z * 5], -1), 3.0, 3, 163)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0060 * k
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0020, (20, 20, 40), 165)
        naehte(F, F.x - F.m[0] * 0.25, F.y)
        for z0 in (0.745, 0.705):
            riemen(F, z - z0 - 0.012 * np.sin(w), F.x, 0.013, RIEMEN_D, 0.0035, 167)
            schnalle(F, F.x - F.m[0] * 0.40, z - z0 - 0.012 * np.sin(w), 0.010, 0.012, 0.0025, (0.38, 0.41, 0.46))
        d = np.hypot((F.u - 0.5) * F.m[0] / 0.065, (z - 0.530) / 0.075) - 1
        m = 1 - glatt(-0.02, 0.02, d)
        leder(F, LEDER, m, 0.0006, 0.62, 0.9, 169)
        F.h += 0.0024 * m
        naehte(F, (d + 0.10) * 0.065, np.arctan2(z - 0.53, F.u - 0.5) * 0.065)
        schmutz(F, 0.1 - 2.2 * (z - 0.42), (0.10, 0.10, 0.115), 19)
    rohr("hose", S, ts, 11, auf, 0.575, malen, "bein", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.85)


def stiefelwerk():
    """Dunkle Lederstiefel mit hellen Schnallengurten."""
    S = FORM["bein"]
    ts = tb([0.462, 0.466, 0.435, 0.37, 0.29, 0.21, 0.145, 0.10, 0.065])
    ts = np.sort(np.r_[ts[2:], tb(0.470), tb(0.466)])
    f = reihe([0.05, 0.065, 0.10, 0.145, 0.21, 0.29, 0.37, 0.435, 0.466, 0.470], [0.014, 0.014, 0.014, 0.014, 0.013, 0.013, 0.015, 0.018, 0.026, 0.008])

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.003 * np.sin(z * 150) * np.exp(-((z - 0.13) / 0.04) ** 2) + 0.008 * vorn(w) * np.exp(-((z - 0.45) / 0.05) ** 2)

    def malen(F):
        z = 0.470 - 0.405 * F.q
        X = (F.u - 0.5) * F.m[0]
        leder(F, LEDER, None, 0.0007, 0.58, 0.9, 171)
        falten(F, 0.0022, (16, 16, 34), 173)
        F.h += 0.0030 * np.sin(z * 260 + 2 * np.sin(F.u * TAU)) * np.exp(-((z - 0.12) / 0.035) ** 2)
        for z0 in (0.405, 0.305, 0.205, 0.135):
            riemen(F, z - z0 + 0.006 * np.sin(F.u * TAU), F.x, 0.0085, LEDER_HELL, 0.0042, 177)
            schnalle(F, F.x - F.m[0] * 0.27, z - z0 + 0.006, 0.0095, 0.0105, 0.0024, (0.40, 0.43, 0.48))
        naehte(F, z - 0.460, F.x)
        naehte(F, F.x - F.m[0] * 0.03, F.y)
        schmutz(F, 0.3 - 2.6 * (z - 0.065), (0.10, 0.10, 0.115), 21)
    rohr("stiefel", S, ts, 11, auf, 0.405, malen, "bein", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.95)
    schuh()


def maske():
    """Helles Tuch über Mund und Nase, an den Rändern fransig."""
    S = FORM["hals"]
    zs = [1.462, 1.482, 1.512, 1.548, 1.585, 1.620, 1.650, 1.666]

    def auf(t, w):
        z = 1.46 + 0.22 * t
        v = vorn(w)
        wulst = 0.034 * (1 - glatt(1.50, 1.575, z)) * glatt(0.25, 0.65, v) + 0.0075
        return wulst + 0.010 * np.exp(-((w - math.pi) / 0.42) ** 2) * glatt(1.60, 1.645, z) + 0.005 * np.sin(w * 3 + z * 90) * (1 - glatt(1.51, 1.57, z))
    ts = tz(zs, 1.46, 1.68)

    def flaeche(t, w, a):
        z = t - 0.16 * glatt(0.55, 1.0, t) * (1 - vorn(w)) ** 0.8
        return S(z, w, a)
    H = type("H", (), {"__call__": lambda s, t, w, a: flaeche(np.asarray(t), np.asarray(w), a), "mitte": staticmethod(S.mitte), "a": staticmethod(S.a), "b": staticmethod(S.b)})()

    def malen(F):
        tuch(F, BINDE, None, 0.0030, 0.0005, 11, 0.5)
        q = F.y + 0.010 * np.sin(F.u * TAU) + 0.004 * fbm(F.p, 14, 3, 5)
        for y0, st in ((0.048, 1), (0.079, 1), (0.110, 1), (0.142, 0.7), (0.172, 0.7)):
            d = q - y0
            F.h += 0.0032 * st * glatt(0.0, 0.0015, d) * np.exp(-np.clip(d, 0, 1) * 55)
            dunkel(F, np.exp(-np.abs(d - 0.0) * 260) * (d < 0.001), 0.45)
        falten(F, 0.0032, (13, 13, 46), 21)
        # blaue Stickerei an der Kante
        rand = 1 - glatt(0.15, 0.24, np.minimum(F.u, 1 - F.u))
        F.farbe = misch(F.farbe, np.asarray(TUCH_DUNKEL), rand * 0.5)
        schmutz(F, 0.22 - F.q * 0.5, (0.14, 0.145, 0.16), 3)
    rohr("maske", H, ts, 14, auf, 0.215, malen, "kopf", umkehren=drehsinn(S, ts), dichte=1.1)


def wams():
    """Dunkles Wams mit schmalem hellem Bruststreifen und Blitzstickerei."""
    S = FORM["rumpf"]
    ts = tz([0.825, 0.90, 0.965, 1.03, 1.10, 1.18, 1.26, 1.34, 1.42], *RZ)

    def malen(F):
        z = 0.825 + (1.42 - 0.825) * F.q
        X = (F.u - 0.5) * F.m[0]
        leder(F, LEDER, None, 0.0006, 0.62, 0.7, 71)
        falten(F, 0.0022, (10, 10, 26), 73)
        # helle Schärpe schräg über die Brust
        d = (z - (1.20 + 0.150 * np.sin(F.u * TAU - math.pi) * -1)) * 0.80
        m = kante(d, 0.030, F.px)
        tuch(F, TUCH, m, 0.0034, 0.0005, 74, 0.35)
        F.h += 0.0040 * m
        naehte(F, np.abs(d) - 0.031, F.x, m)
        blitz(F, X - 0.06, 1.02, 0.18, 0.0040, 76)
        blitz(F, X + 0.09, 1.11, 0.15, 0.0038, 78)
        blitz(F, X + 0.02, 0.92, 0.13, 0.0034, 80)
        # Steppbahnen
        q = np.abs(((X + 0.02 * np.sin(z * 6)) / 0.052) % 1 - 0.5) * 0.052
        F.h -= 0.0030 * (1 - glatt(0.0, 0.009, 0.026 - q)) * (1 - m)
        dunkel(F, (1 - glatt(0.0, 0.004, 0.026 - q)) * (1 - m), 0.45)
        naehte(F, 0.026 - q - 0.0025, F.y, 1 - m)
        # Schnürung vorne
        sp = kante(X, 0.009, F.px) * (1 - m)
        dunkel(F, sp, 0.8)
        F.h -= 0.003 * sp
        for sx in (-1, 1):
            b = kante(X - sx * 0.020, 0.010, F.px) * (1 - m)
            leder(F, LEDER_HELL, b, 0.0005, 0.55, 0.8, 75)
            F.h += 0.0018 * b
            naehte(F, X - sx * 0.029, F.y, 1 - m)
        # zweiter Gurt, eng um den Rumpf
        d2 = (z - (1.05 + 0.03 * np.sin(F.u * TAU))) * 0.80
        riemen(F, d2, X, 0.016, RIEMEN_D, 0.004, 81)
        schmutz(F, 0.38 - 2.4 * (z - 0.825), (0.12, 0.12, 0.13), 9)
        naehte(F, F.y - 0.014, X)
    rohr("wams", S, ts, 18, rumpfauf, 0.595, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.92)


def guertel():
    S = FORM["rumpf"]
    g = 0.028
    ts = tz([0.985 - g, 0.988 - g, 0.985 + g - 0.003, 0.985 + g], *RZ)

    def auf(t, w):
        i = np.abs(t - tz(0.985, *RZ)) * (RZ[1] - RZ[0])
        return rumpfauf(t, w) + np.where(i > g - 0.0015, 0.004, 0.013)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        y = F.y - F.m[1] / 2
        leder(F, RIEMEN_D, None, 0.0006, 0.55, 0.85, 91)
        naehte(F, np.abs(y) - 0.024, X)
        d = np.abs(np.abs(y) - 0.027)
        F.farbe = misch(F.farbe, np.array(TUCH_HELL), (1 - glatt(0.0, 0.006, d)) * 0.35)
        q = ((X / 0.055) % 1 - 0.5) * 0.055
        niete(F, np.where(np.abs(X) > 0.09, np.hypot(q, y), 1), 0.0056, (0.36, 0.38, 0.42))
        # helle Binde um den Gurt
        mb = kante(X - 0.10 + 0.03 * np.sin(y * 20), 0.020, F.px)
        tuch(F, TUCH, mb, 0.0032, 0.0005, 93, 0.35)
        F.h += 0.0022 * mb
        schnalle(F, X, y, 0.024, 0.026, 0.0042, (0.40, 0.43, 0.48))
    rohr("guertel", S, ts, 18, auf, 0.060, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


def taschen():
    S = FORM["rumpf"]
    st, gw, masse = [], [], None
    for w, z, k in ((1.15, 0.950, 1.0), (-1.30, 0.948, 0.85)):
        p, n, up = rahmen(S, z, w, 0.012)
        X = np.cross(up, n)
        v, f, uv, m = quader(p, X, up, n, 0.078, 0.096, 0.032, 0.86)
        if k != 1.0:
            v = [p + (q - p) * k for q in v]
        st.append((v, f, uv))
        gw.append(koerpergewichte(p[None], "rumpf")[0])
        masse = m

    def malen(F):
        x, y = F.x - F.m[0] / 2, F.y - F.m[1] / 2
        leder(F, RIEMEN_D, None, 0.0006, 0.6, 0.9, 101)
        d = np.maximum(np.abs(x) - 0.034, np.abs(y) - 0.044)
        naehte(F, d + 0.004, x + y)
        F.farbe = misch(F.farbe, np.array(TUCH_HELL), (1 - glatt(0.0, 0.004, np.abs(d))) * 0.45)
        ky = y - (0.002 + 0.35 * np.abs(x))
        dunkel(F, np.exp(-np.clip(-ky, 0, 1) * 160) * (ky < 0), 0.75)
        F.h += 0.0030 * glatt(-0.001, 0.001, ky)
        naehte(F, ky - 0.006, x)
        riemen(F, x, y, 0.0085, LEDER_HELL, 0.003, 103)
        schnalle(F, x, y + 0.012, 0.011, 0.008, 0.0022, (0.40, 0.43, 0.48))
        schmutz(F, -0.1 - y * 4, s=11)
    sammle("taschen", st, masse, malen, gw, 0.8)


def aermel():
    """Helle Stoffärmel, darunter dunkles Leder am Oberarm, gewickelte Bänder."""
    S = FORM["arm"]
    ts = ta([0.16, 0.22, 0.29, 0.36, 0.415, 0.45, 0.48, 0.515, 0.55])

    def auf(t, w):
        x = 0.13 + 0.65 * t
        b = np.exp(-((x - 0.34) / 0.10) ** 2)
        return 0.011 + 0.008 * b + 0.004 * np.sin(x * 120 + 1.2 * np.sin(w)) * glatt(0.30, 0.42, x)

    def malen(F):
        x = 0.16 + 0.39 * F.q
        w = F.u * TAU
        tuch(F, TUCH, None, 0.0032, 0.0005, 121, 0.35)
        falten(F, 0.0022, 26, 125)
        # dunkle Lederkappe am Oberarm
        mk = glatt(0.30, 0.24, x)
        leder(F, LEDER, mk, 0.0006, 0.62, 0.75, 123)
        F.h += 0.0040 * mk
        naehte(F, x - 0.305, F.x, mk)
        # Stickereiband am Ärmelrand
        mr = kante(x - 0.462, 0.010, F.px)
        F.farbe = misch(F.farbe, np.asarray(STURM), mr * 0.8)
        F.h += 0.0014 * mr
        # gewickelte Bänder am Unterarm
        mw = glatt(0.335, 0.35, x) * (1 - glatt(0.47, 0.485, x))
        qq = (x + 0.014 * np.sin(w + 0.6)) / 0.027
        ph = qq - np.floor(qq)
        F.h += mw * 0.0034 * (1 - ph * 0.72) * (ph > 0.07)
        dunkel(F, mw * np.exp(-ph * 12) * (ph < 0.26), 0.5)
        for x0 in (0.300, 0.332):
            riemen(F, x - x0, F.x, 0.0085, RIEMEN_D, 0.0032, 127)
            schnalle(F, F.x - F.m[0] * 0.62, F.y - (0.300 - 0.16), 0.009, 0.010, 0.0022, (0.40, 0.43, 0.48))
            schnalle(F, F.x - F.m[0] * 0.62, F.y - (0.332 - 0.16), 0.009, 0.010, 0.0022, (0.40, 0.43, 0.48))
        schmutz(F, 0.25 - 3.0 * (x - 0.16), (0.11, 0.11, 0.12), 13)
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
        leder(F, LEDER, None, 0.0006, 0.58, 0.9, 131)
        falten(F, 0.0012, 18, 133)
        # Stickerei: blaue Linie über den Handrücken
        mb = kante((w - math.pi) * 0.046, 0.0045, F.px)
        F.farbe = misch(F.farbe, np.asarray(STURM), mb * 0.8)
        F.h += 0.0012 * mb
        for x0 in (0.548, 0.615, 0.682):
            riemen(F, x - x0, F.x, 0.0075, RIEMEN_D, 0.0038, 141)
            schnalle(F, F.x - F.m[0] * 0.18, x - x0, 0.0085, 0.0095, 0.0022, (0.40, 0.43, 0.48))
        for x0 in (0.4985, 0.7465):
            naehte(F, x - x0, F.x)
        schmutz(F, 0.2 - 2.0 * (x - 0.49), (0.11, 0.11, 0.12), 15)
    rohr("armschiene", S, ts, 10, auf, 0.26, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.15)


def schulter():
    """Heller Tuchkragen über der linken Schulter, mit Blitzstickerei."""
    S = FORM["arm"]
    m = math.pi - 0.10
    st = [dict(von=0.262, bis=0.360, a0=0.030, a1=0.036, mitte=m, halb=1.45, k=dict(clavicle_l=0.10, upperarm_l=0.90)),
          dict(von=0.185, bis=0.292, a0=0.036, a1=0.050, mitte=m, halb=1.70, wolb=0.022, k=dict(clavicle_l=0.52, upperarm_l=0.48))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(F.m[1] * 0.96 - F.y, F.m[0] / 2 - np.abs(X) + 0.002)
        tuch(F, TUCH_HELL, d > 0, 0.0034, 0.0005, 391, 0.35)
        F.h += 0.0040 * glatt(0.0, 0.003, d)
        naehte(F, d - 0.012, F.y)
        blitz(F, X + 0.01, 0.035, 0.075, 0.0038, 393)
        for sx in (-0.11, 0.11):
            niete(F, np.hypot(X - sx, F.y - 0.058), 0.0046, (0.40, 0.43, 0.48))
        dunkel(F, 1 - glatt(0.0, 0.022, F.y), 0.35)
        schmutz(F, 0.1 - F.y * 0.5, (0.12, 0.12, 0.13), 23)
    lamellen("schulter", S, ta, st, 8, 0.30, 0.105, malen, spiegeln=False, dichte=1.0)


def maentel():
    """Zerfetzte helle Mantelschöße mit blauem Saumbesatz."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0038, 0.0006, 221, 0.4)
        n = fbm(np.stack([(F.u - 0.5) * 11, t * 0.6, t * 0], -1), 1.0, 3, 223)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0062 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.28 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0022, 14, 225)
        # dunkle Bahnen, blaue Ziernaht
        for u0 in (0.22, 0.50, 0.78):
            X = (F.u - u0) * F.m[0]
            F.h += 0.0018 * glatt(-0.0008, 0.0008, X) * np.exp(-np.clip(X, 0, 1) * 60)
            dunkel(F, np.exp(-np.abs(X) * 300) * (X < 0.001), 0.4)
            naehte(F, X - 0.006, F.y)
        d = np.minimum(F.x, F.m[0] - F.x)
        mb = kante(d - 0.040, 0.006, F.px)
        F.farbe = misch(F.farbe, np.asarray(STURM), mb * 0.7)
        blitz(F, (F.u - 0.36) * F.m[0], 0.20, 0.16, 0.0040, 226)
        blitz(F, (F.u - 0.66) * F.m[0], 0.24, 0.13, 0.0036, 228)
        schmutz(F, 0.40 * glatt(0.45, 1.0, t) + 0.02, (0.10, 0.10, 0.115), 27)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.15, 229, 8.0)
        for x, y, r, s in ((0.44, 0.16, 0.016, 1), (0.92, 0.14, 0.020, 2), (0.68, 0.30, 0.011, 3)):
            loch(F, x, y, r, 231 + s)
    schoss(malen, z=0.962, auf=0.007, winkel=0.48, lang=0.54, weit=0.132, masse=(1.40, 0.56))


def sturmumhang():
    """Langer, windzerzauster heller Umhang mit Blitzstickerei."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0040, 0.0006, 201, 0.45)
        n = fbm(np.stack([(F.u - 0.5) * (7.5 - 2.0 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0084 * k
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0028, 11, 205)
        X = F.x - F.m[0] / 2
        for sx in (-0.13, 0.13):
            naehte(F, X - sx, F.y)
        d = np.minimum(F.x, F.m[0] - F.x)
        mb = kante(d - 0.034, 0.006, F.px)
        F.farbe = misch(F.farbe, np.asarray(STURM), mb * 0.75)
        blitz(F, X - 0.02, 0.30, 0.26, 0.0046, 206)
        blitz(F, X - 0.12, 0.58, 0.22, 0.0042, 208)
        blitz(F, X + 0.10, 0.52, 0.20, 0.0040, 210)
        schmutz(F, 0.44 * glatt(0.45, 1.0, t) + 0.03, (0.10, 0.10, 0.115), 25)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.18, 209, 7.5)
        saum(F, d + 0.010, 0.020, 211, 6)
        for x, y, r, s in ((0.20, 0.27, 0.020, 1), (0.52, 0.21, 0.024, 2), (0.35, 0.36, 0.012, 3), (0.66, 0.30, 0.014, 4)):
            loch(F, x, y, r, 213 + s)
    umhang(malen, 0.92, (0.200, 0.180), 0.012)


def kragen_hell():
    ueberwurf(farbe=TUCH, auf0=0.024, lang=0.86)


def kapuze_hell():
    def stick(F, s, d):
        m = kante(d - 0.026, 0.006, F.px) * (np.abs(s) > 0.22)
        F.farbe = misch(F.farbe, np.asarray(STURM), m * 0.85)
        F.h += 0.0012 * m
        blitz(F, (F.u - 0.42) * F.m[0], 0.20, 0.10, 0.0040, 47)
    haube(farbe=TUCH_HELL, rand=(0.10, 0.11, 0.135), extra=stick)


BAU = [("Hose", beinzeug), ("Stiefel", stiefelwerk), ("Wams", wams), ("Ärmel", aermel), ("Handschuhe", handschuh), ("Armschienen", armschiene), ("Gürtel", guertel),
       ("Taschen", taschen), ("Kopf und Augen", kopf), ("Tuch vor dem Gesicht", maske), ("Überwurf", kragen_hell), ("Kapuze", kapuze_hell),
       ("Schulter", schulter), ("Mantelschöße", maentel), ("Umhang", sturmumhang)]

start("sturmling", BAU)
