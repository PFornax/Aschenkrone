"""Speerwächter -> assets/models/spear/

Abgerüsteter, schwerer Wächter: stumpfer Eisenhut mit Wangen- und Nackenschutz,
Kettenhemd unter verbeultem Brustharnisch, Kettenbeine mit Schienen, knotiger
Speerarm, blaugrauer, ausgefranster Waffenrock und ein langer, verwitterter Umhang.
Speer (w_spear) und Langschild (s_kite) setzt das Spiel an den Händen.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

STAHL = (0.132, 0.130, 0.124)      # abgewetzter, matter Stahl
EISEN = (0.086, 0.083, 0.078)      # gealtertes Eisen
KETTE = (0.138, 0.126, 0.110)
LEDER = (0.066, 0.043, 0.029)
RIEMEN = (0.058, 0.038, 0.025)
MESSING = (0.195, 0.142, 0.070)
TUCH = (0.040, 0.050, 0.058)       # blaugrauer Waffenrock
TUCH_HELL = (0.058, 0.070, 0.080)
TUCH_DUNKEL = (0.024, 0.030, 0.036)
UMHANG_F = (0.036, 0.032, 0.027)
KOERPER.update(rumpf=0.032, arme=0.024, beine=0.020)


def stufen(*paare):
    """Auftrag aus Stützpunkten (Höhe, Auftrag); gleiche Höhe zweimal ergibt eine Kante."""
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


# ---------------------------------------------------------------- Beine

def beinzeug():
    """Kettenhose bis zum Knie, darunter Beinröhre und Schiene aus Eisen."""
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.005), (0.83, 0.010), (0.790, 0.009), (0.784, 0.024), (0.69, 0.022), (0.592, 0.018), (0.586, 0.006), (0.532, 0.006),
                   (0.478, 0.006), (0.472, 0.019), (0.37, 0.020), (0.24, 0.016), (0.125, 0.013), (0.082, 0.022))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.008 * vorn(w) ** 6 * glatt(0.15, 0.25, z) * glatt(0.48, 0.44, z)

    def malen(F):
        z = 0.985 - 0.903 * F.q
        X = (F.u - 0.5) * F.m[0]
        tuch(F, (0.034, 0.033, 0.030), None, 0.0034, 0.0005, 301, 0.3)
        falten(F, 0.0040, (14, 14, 40), 303)
        ketten(F, glatt(0.86, 0.85, z) * glatt(0.780, 0.784, z), KETTE, 0.0095, 0.72, 305)
        ketten(F, glatt(0.60, 0.59, z) * glatt(0.47, 0.475, z), KETTE, 0.0095, 0.72, 307)
        # Beinröhre
        d = np.minimum(0.7845 - z, z - 0.5885)
        blech(F, d, STAHL, 0.72, 309, 0.004, 0.009)
        a = (d > 0.012) * 1.0
        for x0 in (-0.085, 0.085):
            r = np.exp(-((np.abs(X) - 0.075 - 0.10 * (0.78 - z) * -0.2) / 0.0035) ** 2) * a
            F.h += 0.0030 * r
            F.farbe = misch(F.farbe, np.array([0.31, 0.30, 0.28]), r * 0.30)
        # Schiene mit Grat
        d2 = np.minimum(0.4725 - z, z - 0.082)
        blech(F, d2, STAHL, 0.78, 311, 0.004, 0.008)
        b = (d2 > 0.010) * 1.0
        g = np.exp(-(X / 0.0035) ** 2) * b
        F.h += 0.0030 * g
        F.farbe = misch(F.farbe, np.array([0.34, 0.33, 0.31]), g * 0.45)
        # hintere Hälften: Scharnier und Riemen
        for sx in (0.235, 0.765):
            n = np.exp(-((F.u - sx) * F.m[0] / 0.0013) ** 2) * ((d > 0) | (d2 > 0))
            F.h -= 0.0024 * n
            dunkel(F, n, 0.85)
        hinten = 1 - glatt(0.20, 0.215, np.minimum(F.u, 1 - F.u))
        for z0 in (0.735, 0.640, 0.405, 0.300, 0.180):
            m = kante(z - z0, 0.0085, F.px) * hinten
            leder(F, RIEMEN, m, 0.0005, 0.55, 0.8, 313)
            F.h += 0.0030 * m
            schnalle(F, F.x - F.m[0] * 0.19, z - z0, 0.0085, 0.0105, 0.0022)
        kratzer(F, 44, 1, beulen=14, maske=((d > 0.01) | (d2 > 0.01)) * 1.0)
        schmutz(F, 0.16 - 1.6 * (z - 0.065), s=21)
    rohr("beinzeug", S, tb(zs), 11, auf, 0.903, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def knie():
    """Eiserne Knieplatten mit Fächerrippen."""
    S = FORM["bein"]
    st = [dict(von=0.655, bis=0.575, a0=0.021, a1=0.028, mitte=math.pi, halb=1.45, k=dict(thigh_l=0.85, calf_l=0.15)),
          dict(von=0.425, bis=0.500, a0=0.024, a1=0.030, mitte=math.pi, halb=1.45, k=dict(thigh_l=0.12, calf_l=0.88)),
          dict(von=0.602, bis=0.468, a0=0.030, a1=0.030, mitte=math.pi + 0.10, halb=1.75, wolb=0.020, einzug=0.004, k=dict(thigh_l=0.5, calf_l=0.5))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(np.minimum(F.y, F.m[1] - F.y) + 0.003, F.m[0] / 2 - np.abs(X) + 0.002)
        blech(F, d, STAHL, 0.74, 321, 0.003, 0.007)
        g = np.exp(-(X / 0.004) ** 2)
        F.h += 0.0035 * g
        F.farbe = misch(F.farbe, np.array([0.35, 0.34, 0.32]), g * 0.45)
        for k in (0.30, 0.55, 0.80):
            for sg in (-1, 1):
                r = np.exp(-((X - sg * (0.045 + 0.055 * k + 0.5 * k * np.abs(F.y - F.m[1] / 2))) / 0.0024) ** 2) * (np.abs(X) > 0.04)
                F.h += 0.0016 * r
        kratzer(F, 16, 2, beulen=5)
        for sx in (-1, 1):
            niete(F, np.hypot(X - sx * 0.112, F.y - F.m[1] / 2), 0.0062, MESSING)
        schmutz(F, 0.05 + 0 * X, s=23)
    lamellen("knie", S, tb, st, 8, 0.25, 0.125, malen, spiegeln=True, dichte=1.0)


def eisenschuh():
    """Geschuppter Eisenschuh mit rostiger Kappe."""
    def malen(F, w, y):
        blech(F, F.y * 0 + 0.02, STAHL, 0.74, 331, 0.0)
        q = (y + 0.02) / 0.026
        ph = q - np.floor(q)
        vo = (y < 0.032) * (y > -0.135)
        F.h += vo * 0.0050 * (1 - ph)
        dunkel(F, vo * np.exp(-ph * 9), 0.7)
        F.farbe = misch(F.farbe, np.array([0.32, 0.31, 0.29]), vo * np.exp(-(1 - ph) * 14) * 0.5)
        g = np.exp(-((w - math.pi) / 0.10) ** 2)
        F.h += 0.0025 * g
        kratzer(F, 18, 3)
        rand = np.minimum(w, TAU - w)
        sohle = 1 - glatt(0.80, 0.86, rand)
        leder(F, (0.050, 0.037, 0.027), sohle, 0.0004, 0.85, 0.4, 183)
        riemen(F, y - 0.045, F.x, 0.008, RIEMEN, 0.0040, 185)
        schmutz(F, 0.36 - 0.42 * glatt(0.6, 2.2, rand), s=23)
    schuh(malen, 0.003, 0.128)


# ---------------------------------------------------------------- Rumpf

TA, TB = [0.862, 1.072, 1.19, 1.27, 1.418], [0.897, 1.106, 1.206, 1.27, 1.418]


def harnisch():
    """Kettenhemd mit verbeultem Brustharnisch und Bauchreifen."""
    S = FORM["rumpf"]
    zs, f = stufen((0.862, 0.016), (0.868, 0.050), (0.935, 0.040), (0.940, 0.026), (0.946, 0.044), (1.005, 0.033), (1.010, 0.022), (1.016, 0.036), (1.072, 0.024),
                   (1.12, 0.022), (1.19, 0.027), (1.27, 0.031), (1.335, 0.027), (1.385, 0.018), (1.418, 0.006))

    def auf(t, w):
        z = np.interp(RZ[0] + (RZ[1] - RZ[0]) * t, TB, TA)
        v = vorn(w)
        bauch = np.exp(-((z - 1.215) / 0.105) ** 2)
        grat = np.exp(-((w - math.pi) / 0.22) ** 2) * glatt(1.06, 1.14, z) * glatt(1.40, 1.32, z)
        return f(z) + 0.020 * bauch * v ** 3 + 0.010 * grat - 0.006 * glatt(0.45, 0.2, v) * glatt(1.10, 1.2, z)
    H = 1.418 - 0.862

    def malen(F):
        z = np.interp(0.897 + (1.418 - 0.897) * F.q, TB, TA)
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        ketten(F, s=341, farbe=KETTE, rost=0.72)
        for k, (za, zb) in enumerate(((0.862, 0.938), (0.941, 1.008), (1.011, 1.075))):
            blech(F, np.minimum(z - za, zb - z), STAHL, 0.74, 343 + k, 0.003, 0.007)
        v = vorn(w)
        arm = 1.405 - 0.135 * np.exp(-((np.abs(np.abs(X) - F.m[0] * 0.25)) / 0.075) ** 2)
        seite = np.abs(np.abs(F.u - 0.5) - 0.25) * F.m[0]
        d = np.minimum(np.minimum(z - 1.066, arm - z), seite)
        blech(F, d, STAHL, 0.70, 347, 0.005, 0.010)
        # aufgelegte untere Brustplatte läuft in der Mitte spitz hoch
        sp = 1.165 + 0.115 * np.exp(-np.abs(X) / 0.055) - 0.05 * np.abs(X)
        fv = glatt(0.55, 0.60, v)
        d2 = np.minimum(np.minimum(sp - z, z - 1.066), seite - 0.004)
        m = glatt(-F.px, F.px, d2) * fv
        dunkel(F, (1 - glatt(0, 0.010, -d2)) * (1 - m) * fv, 0.7)
        F.h += 0.0045 * m * glatt(0, 0.004, d2)
        zierrat(F, np.where(fv > 0.5, (d2 - 0.010), 1.0), X + z, 0.0060, MESSING, 349)
        g = np.exp(-(X / 0.004) ** 2) * (d > 0.012)
        F.h += 0.0035 * g
        F.farbe = misch(F.farbe, np.array([0.34, 0.33, 0.31]), g * 0.45)
        for k in (0.35, 0.62, 0.90, 1.2):
            r = np.exp(-((np.abs(X) - k * (0.030 + 0.55 * np.clip(z - 1.16, 0, 1))) / 0.0026) ** 2) * (z > sp + 0.012) * (d > 0.014) * fv
            F.h += 0.0024 * r
            F.farbe = misch(F.farbe, np.array([0.29, 0.28, 0.26]), r * 0.3)
        kratzer(F, 74, 4, beulen=18, maske=(d > 0.012) * 1.0)
        for z0 in (1.115, 1.175, 1.235):
            m = kante(z - z0, 0.0095, F.px) * (seite < 0.036)
            dunkel(F, (np.abs(z - z0) < 0.016) * (seite < 0.042) * (1 - m), 0.5)
            leder(F, RIEMEN, m, 0.0005, 0.55, 0.8, 351)
            F.h += 0.0035 * m
            for sg in (-1, 1):
                schnalle(F, X - sg * F.m[0] * 0.25 - sg * 0.012, z - z0, 0.009, 0.0115, 0.0024)
        for k, z0 in enumerate((0.900, 0.975, 1.045)):
            q = ((X / 0.125 + 0.5) % 1 - 0.5) * 0.125
            niete(F, np.hypot(q, z - z0), 0.0046, MESSING)
        schmutz(F, 0.12 - 2.2 * (z - 0.862), s=9)
    ts = tz(np.interp(zs, TA, TB), *RZ)
    rohr("harnisch", S, ts, 18, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


def guertel():
    """Breiter abgewetzter Gurt mit Eisenschnalle und Lederriemenzunge."""
    S = FORM["rumpf"]
    g = 0.026
    ts = tz([0.980 - g, 0.983 - g, 0.980 + g - 0.003, 0.980 + g], *RZ)

    def auf(t, w):
        i = np.abs(t - tz(0.980, *RZ)) * (RZ[1] - RZ[0])
        return rumpfauf(t, w) + np.where(i > g - 0.0015, 0.004, 0.013)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        y = F.y - F.m[1] / 2
        leder(F, LEDER, None, 0.0006, 0.55, 0.9, 91)
        naehte(F, np.abs(y) - 0.022, X)
        d = np.abs(np.abs(y) - 0.025)
        F.farbe = misch(F.farbe, np.array(LEDER) * 2.2 + 0.02, (1 - glatt(0.0, 0.006, d)) * 0.4)
        q = ((X / 0.055) % 1 - 0.5) * 0.055
        niete(F, np.where(np.abs(X) > 0.09, np.hypot(q, y), 1), 0.0058, MESSING)
        for xx in (0.050, 0.074):
            lo = 1 - glatt(0.002, 0.0034, np.hypot(X - xx, y))
            dunkel(F, lo, 0.9)
            F.h -= 0.002 * lo
        schnalle(F, X, y, 0.024, 0.026, 0.0042, (0.20, 0.185, 0.16))
        schmutz(F, 0.10 + 0.6 * np.abs(y), s=19)
    rohr("guertel", S, ts, 18, auf, 0.060, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


def halsberge():
    """Kettenkragen unter dem Helm."""
    S = FORM["hals"]
    zs = [1.450, 1.495, 1.540, 1.585, 1.612]
    f = reihe([1.45, 1.49, 1.54, 1.60, 1.62], [0.040, 0.030, 0.024, 0.019, 0.015])
    ts = tz(zs, 1.46, 1.68)

    def malen(F):
        ketten(F, None, KETTE, 0.0095, 0.75, 361)
        z = 1.450 + 0.162 * F.q
        ris = glatt(-0.001, 0.001, 1.462 + 0.008 * np.sin(F.x * 110) + 0.010 * fbm(F.p, 40, 2, 5) - z)
        F.farbe = misch(F.farbe, np.array([0.020, 0.018, 0.016]), ris * 0.8)
        schmutz(F, 0.25 - 1.5 * (z - 1.45), s=7)
    rohr("halskette", S, ts, 12, lambda t, w: f(1.46 + 0.22 * t), 0.16, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.9)


# ---------------------------------------------------------------- Arme

def armzeug():
    """Kettenärmel, Oberarm- und Unterarmschiene."""
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.012), (0.24, 0.016), (0.318, 0.012), (0.322, 0.025), (0.405, 0.022), (0.410, 0.009), (0.445, 0.009), (0.497, 0.008), (0.502, 0.022), (0.57, 0.024),
                   (0.67, 0.016), (0.712, 0.018), (0.752, 0.031))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        return f(x) + 0.004 * np.exp(-((w - math.pi) / 0.35) ** 2) * glatt(0.49, 0.53, x)

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        ketten(F, s=371, farbe=KETTE, rost=0.72)
        falten(F, 0.0022, (30, 9, 9), 373)
        d1 = np.minimum(x - 0.3195, 0.4075 - x)
        d2 = np.minimum(x - 0.4995, 0.754 - x)
        blech(F, d1, STAHL, 0.72, 375, 0.004, 0.007)
        blech(F, d2, STAHL, 0.74, 377, 0.004, 0.008)
        zierrat(F, x - 0.706, F.x, 0.0065, MESSING, 379)
        g = np.exp(-((w - math.pi) * 0.05 / 0.0035) ** 2) * ((d2 > 0.012) & (x < 0.695))
        F.h += 0.0030 * g
        F.farbe = misch(F.farbe, np.array([0.32, 0.31, 0.29]), g * 0.45)
        for u0 in (0.02, 0.27):
            n = np.exp(-((F.u - u0) * F.m[0] / 0.0013) ** 2) * ((d1 > 0) | (d2 > 0))
            F.h -= 0.0022 * n
            dunkel(F, n, 0.85)
        unten = (F.u > 0.02) * (F.u < 0.27)
        for x0 in (0.365, 0.545, 0.640):
            m = kante(x - x0, 0.0075, F.px) * unten
            leder(F, RIEMEN, m, 0.0005, 0.55, 0.8, 381)
            F.h += 0.0030 * m
            schnalle(F, F.x - F.m[0] * 0.15, x - x0, 0.008, 0.0095, 0.0022)
        kratzer(F, 38, 5, beulen=9, maske=((d1 > 0.008) | (d2 > 0.01)) * 1.0)
        schmutz(F, -0.15 + 0 * x, s=13)
    ts = ta(xs)
    rohr("armzeug", S, ts, 10, auf, 0.592, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def schultern():
    """Zwei übergreifende Schulterplatten je Seite."""
    S = FORM["arm"]
    m = math.pi - 0.10
    st = [dict(von=0.285, bis=0.372, a0=0.034, a1=0.034, mitte=m, halb=1.45, k=dict(clavicle_l=0.04, upperarm_l=0.96)),
          dict(von=0.238, bis=0.322, a0=0.040, a1=0.043, mitte=m, halb=1.50, k=dict(clavicle_l=0.25, upperarm_l=0.75)),
          dict(von=0.140, bis=0.275, a0=0.036, a1=0.055, mitte=m, halb=1.75, wolb=0.026, k=dict(clavicle_l=0.62, upperarm_l=0.38))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(F.m[1] * 0.96 - F.y, F.m[0] / 2 - np.abs(X) + 0.002)
        blech(F, d, STAHL, 0.72, 391, 0.003, 0.0)
        zierrat(F, F.m[1] * 0.96 - F.y - 0.009, F.x, 0.0070, MESSING, 393)
        for k in (0, 0.040, 0.080):
            r = np.exp(-((np.abs(X) - k * (0.55 + 5 * F.y)) / 0.0026) ** 2) * (F.y < 0.082)
            F.h += 0.0024 * r
            F.farbe = misch(F.farbe, np.array([0.31, 0.30, 0.28]), r * 0.35)
        kratzer(F, 24, 6, beulen=7)
        for sx in (-0.125, 0.125):
            niete(F, np.hypot(X - sx, F.y - 0.070), 0.0055, MESSING)
        dunkel(F, 1 - glatt(0.0, 0.026, F.y), 0.55)
    lamellen("schultern", S, ta, st, 8, 0.30, 0.108, malen, spiegeln=True, dichte=1.0)


def haende():
    handschuh(LEDER, 0.0032)


# ---------------------------------------------------------------- Helm

# Eisenhut mit Krempe: offen für das Gesicht, darunter Wangen- und Nackenschutz
HZ = [1.676, 1.690, 1.706, 1.746, 1.792, 1.828, 1.850, 1.864]
#        halbe Breite, vorne, hinten (Achse y = -0.030)
HP = [(0.148, 0.164, 0.150), (0.140, 0.155, 0.145), (0.100, 0.114, 0.106), (0.094, 0.106, 0.103),
      (0.084, 0.095, 0.094), (0.060, 0.068, 0.070), (0.030, 0.034, 0.036), (0.004, 0.006, 0.008)]


def hutpunkt(z, w, auf=0.0):
    z, w = np.broadcast_arrays(np.asarray(z, float), np.asarray(w, float))
    b, v, h = (np.interp(z, HZ, [p[k] for p in HP]) for k in range(3))
    c, s = np.cos(w), np.sin(w)                      # w = 0 hinten, pi vorne
    kamm = 0.009 * (np.exp(-(np.minimum(w % TAU, TAU - w % TAU) / 0.14) ** 2) + np.exp(-((w - math.pi) / 0.14) ** 2)) * glatt(1.70, 1.83, z)
    krempe = glatt(1.706, 1.690, z)
    zz = z - krempe * (0.012 * np.abs(c) + 0.005)
    r = 1 + (auf + kamm) / 0.12
    return np.stack([b * s * r, -0.030 + np.where(c > 0, h, v) * c * r, zz], -1)


def helm():
    """Rostiger Eisenhut mit Krempe und Mittelgrat."""
    n = 20
    ws = np.linspace(0, TAU, n + 1)
    P = np.array([hutpunkt(z, ws) for z in HZ])
    b, h = 0.92, 0.34
    ys = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, 6], axis=0), axis=-1))]
    ys = ys / ys[-1]
    v, f, uv = gitter(P, ys, ws / TAU, b, h, True, False)
    if np.cross(v[f[40][1]] - v[f[40][0]], v[f[40][2]] - v[f[40][0]]) @ (v[f[40][0]] - [0, -0.03, 1.76]) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        X = F.x - b / 2
        blech(F, F.y + 0.001, STAHL, 0.74, 401, 0.003, 0.012)
        # verstärkter Stirnreif über der Krempe
        band = kante(F.y - 0.075, 0.010, F.px)
        F.h += 0.0032 * band
        stahl(F, MESSING, band * 0.85, 0.45, 403)
        naehte(F, F.y - 0.082, F.x, 1.0, 0.012)
        kratzer(F, 52, 9, beulen=14, maske=(F.y > 0.02) * 1.0)
        for k in range(10):
            niete(F, np.hypot(X - (k + 0.5) * b / 10, F.y - 0.036), 0.0052, (0.24, 0.20, 0.14))
        schmutz(F, 0.06 - 0.6 * F.y, s=27)
    teil("helm", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.15,
         zusatz={"lage": lambda u, q: hutpunkt(np.interp(q, ys, HZ), u * TAU)})


def wangenschutz():
    """Wangen- und Nackenplatten unter dem Hut, vorne offen, mit Kettenbehang."""
    n = 18
    ws = np.linspace(0.95, TAU - 0.95, n + 1)      # 0 = hinten; vorne bleibt frei
    zs = [1.598, 1.616, 1.652, 1.694, 1.712]
    P = np.zeros((len(zs), n + 1, 3))
    for i, z in enumerate(zs):
        for j, w in enumerate(ws):
            p = hutpunkt(np.array([z]), np.array([w]))[0]
            # unterhalb des Hutes etwas schmaler am Hals anliegen
            k = 1.0 - 0.10 * glatt(1.69, 1.60, z)
            P[i, j] = (p[0] * k, -0.030 + (p[1] + 0.030) * k, z - (0.020 if z < 1.65 else 0.0) * abs(math.cos(w)) ** 2)
    b, h = 0.62, 0.14
    ys = np.array([0.0, 0.30, 0.62, 0.88, 1.0])
    v, f, uv = gitter(P, ys, np.linspace(0, 1, n + 1), b, h, False, False)
    i = 3 * (n + 1) + 4
    if np.cross(v[f[i][1]] - v[f[i][0]], v[f[i][2]] - v[f[i][0]]) @ (v[f[i][0]] - [0, -0.03, 1.66]) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        X = F.x - b / 2
        d = np.minimum(np.minimum(F.y, h - F.y) + 0.001, np.minimum(X, b - X) + 0.001)
        blech(F, d, STAHL, 0.78, 411, 0.003, 0.008)
        # senkrechte Treibrippen
        for k in range(7):
            x0 = (k + 0.5) * b / 7
            r = np.exp(-((X - x0) / 0.0030) ** 2)
            F.h += 0.0022 * r
            F.farbe = misch(F.farbe, np.array([0.33, 0.32, 0.30]), r * 0.35)
        kratzer(F, 22, 11, beulen=5)
        naehte(F, F.y - 0.018, F.x, 1.0, 0.010)
        for k in range(8):
            niete(F, np.hypot(X - (k + 0.5) * b / 8, F.y - 0.020), 0.0040, (0.22, 0.18, 0.12))
        schmutz(F, 0.05 - 0.8 * F.y, s=29)
    teil("wangenschutz", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.25)


def nasal():
    """Eiserner Nasenschutz vor dem Gesicht."""
    rows = [(1.712, -0.120, 0.023), (1.694, -0.138, 0.022), (1.666, -0.145, 0.019), (1.640, -0.140, 0.016), (1.620, -0.130, 0.011)]
    n = 4
    P = np.zeros((len(rows), n + 1, 3))
    for i, (z, y, hw) in enumerate(rows):
        for j in range(n + 1):
            q = -1 + 2 * j / n
            P[i, j] = (q * hw, y - 0.006 * (1 - q * q), z)
    b, h = 0.050, 0.095
    ys = np.array([0, 0.30, 0.62, 0.85, 1.0])
    v, f, uv = gitter(P, ys, np.linspace(0, 1, n + 1), b, h, False, False)
    i = 6
    if np.cross(v[f[i][1]] - v[f[i][0]], v[f[i][2]] - v[f[i][0]]) @ (v[f[i][0]] - [0, -0.03, 1.66]) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        X = F.x - b / 2
        d = np.minimum(np.minimum(F.y, h - F.y) + 0.001, b / 2 - np.abs(X) + 0.001)
        blech(F, d, STAHL, 0.78, 413, 0.003, 0.0)
        g = np.exp(-(X / 0.0032) ** 2)
        F.h += 0.0026 * g
        F.farbe = misch(F.farbe, np.array([0.33, 0.32, 0.30]), g * 0.35)
        kratzer(F, 12, 10, (0.008, 0.022), beulen=2)
        for sx in (-1, 1):
            niete(F, np.hypot(X - sx * 0.016, F.y - 0.014), 0.0042, (0.24, 0.20, 0.14))
        schmutz(F, 0.05 - 0.8 * F.y, s=29)
    teil("nasal", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.2)


# ---------------------------------------------------------------- Stoff

def waffenrock():
    """Knöchellanger, ausgefranster Waffenrock aus blaugrauem Wolltuch."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0040, 0.0006, 421, 0.35)
        n = fbm(np.stack([(F.u - 0.5) * (11 - 2 * t), t * 0.6, t * 0], -1), 1.0, 3, 423)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0075 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 14, 425)
        # eingenähter, blasser Mittelstreifen
        band = kante(F.x - F.m[0] * 0.5, 0.030, F.px)
        tuch(F, TUCH_HELL, band, 0.0034, 0.0005, 427, 0.4)
        naehte(F, np.abs(F.x - F.m[0] * 0.5) - 0.031, F.y)
        # Stopfflicken und vertikale Nähe
        for u0 in (0.28, 0.72):
            naehte(F, (F.u - u0) * F.m[0], F.y)
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.024, 0.026, d)
        leder(F, LEDER, b, 0.0005, 0.6, 0.9, 429)
        F.h += 0.0022 * b
        naehte(F, d - 0.021, F.y)
        q = np.maximum(np.abs(F.x - F.m[0] * 0.68) / 0.055, np.abs(F.y - 0.22) / 0.060)
        m = 1 - glatt(0.95, 1.02, q)
        tuch(F, TUCH_DUNKEL, m, 0.0032, 0.0006, 431, 0.4)
        F.h += 0.0016 * m
        naehte(F, (q - 0.90) * 0.055, F.x + F.y, 1.0, 0.011)
        schmutz(F, 0.52 * glatt(0.40, 1.0, t) + 0.03, (0.055, 0.050, 0.042), 27)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.115, 433, 8.0)
        for x, y, r, s in ((0.38, 0.16, 0.017, 1), (0.90, 0.18, 0.021, 2), (0.62, 0.34, 0.012, 3)):
            loch(F, x, y, r, 435 + s)
    schoss(malen, z=0.948, auf=0.008, winkel=0.40, lang=0.52, weit=0.135, masse=(1.38, 0.52))


def umhang_lang():
    """Langer, verwitterter graubrauner Umhang mit Flicken und Rissen."""
    def malen(F):
        t = 1 - F.q
        tuch(F, UMHANG_F, None, 0.0042, 0.0006, 201, 0.45)
        n = fbm(np.stack([(F.u - 0.5) * (8.5 - 2.2 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0085 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        d = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.018, 0.022, d))
        naehte(F, d - 0.020, F.y)
        # geflickte Stelle
        q = np.maximum(np.abs(F.x - F.m[0] * 0.34) / 0.060, np.abs(F.y - 0.42) / 0.070)
        m = 1 - glatt(0.95, 1.02, q)
        tuch(F, (0.052, 0.048, 0.042), m, 0.0032, 0.0006, 207, 0.4)
        F.h += 0.0016 * m
        naehte(F, (q - 0.90) * 0.060, F.x + F.y, 1.0, 0.011)
        schmutz(F, 0.46 * glatt(0.45, 1.0, t) + 0.04, (0.068, 0.058, 0.046), 25)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.16, 209, 7.5)
        saum(F, d + 0.010, 0.020, 211, 6)
        for x, y, r, s in ((0.19, 0.29, 0.021, 1), (0.52, 0.23, 0.027, 2), (0.35, 0.40, 0.013, 3), (0.66, 0.33, 0.016, 4)):
            loch(F, x, y, r, 213 + s)
    umhang(malen, 0.98, (0.200, 0.175), 0.018)


BAU = [("Beinzeug", beinzeug), ("Knieplatten", knie), ("Eisenschuhe", eisenschuh), ("Harnisch", harnisch), ("Gürtel", guertel),
       ("Kettenkragen", halsberge), ("Armzeug", armzeug), ("Schulterplatten", schultern), ("Handschuhe", haende),
       ("Kopf und Augen", kopf), ("Helm", helm), ("Wangenschutz", wangenschutz), ("Nasenschutz", nasal),
       ("Waffenrock", waffenrock), ("Umhang", umhang_lang)]

start("spear", BAU)
