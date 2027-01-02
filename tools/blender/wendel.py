"""Wendel, der Letzte der Torwache (Boss) -> assets/models/wendel/

Rostiger Plattenharnisch über Kettenhemd, geschlossener Rosthelm mit Sehschlitz, zerfetzter dunkler Umhang,
schmutziger Wappenrock mit verblasstem Tor, Laterne am Gurt.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

STAHL = (0.118, 0.078, 0.050)
KARMIN = (0.050, 0.043, 0.036)
TUCH = (0.050, 0.043, 0.036)
MESSING = (0.165, 0.112, 0.056)
GLAS = (0.90, 0.58, 0.17)
KOERPER.update(rumpf=0.030, arme=0.022, beine=0.018)

# Alle Platten sind stark verrostet: der Rostgrad wird hier fest vorgegeben.
_blech = blech


def blech(F, d, farbe=None, rost=0.5, s=0, *a, **k):
    _blech(F, d, STAHL if farbe is None else farbe, 0.90, s, *a, **k)


def stufen(*paare):
    """Auftrag aus Stützpunkten (Höhe, Auftrag); gleiche Höhe zweimal ergibt eine Kante."""
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


# ---------------------------------------------------------------- Beine

def beinzeug():
    """Gepolsterte Hose, Beinröhre und Schiene in einem Schlauch, das Knie bekommt eigene Platten."""
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.005), (0.83, 0.010), (0.790, 0.009), (0.784, 0.026), (0.69, 0.023), (0.592, 0.017), (0.586, 0.006), (0.532, 0.006),
                   (0.478, 0.006), (0.472, 0.019), (0.37, 0.020), (0.24, 0.016), (0.125, 0.013), (0.082, 0.022))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.008 * vorn(w) ** 6 * glatt(0.15, 0.25, z) * glatt(0.48, 0.44, z)

    def malen(F):
        z = 0.985 - 0.903 * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        tuch(F, (0.040, 0.034, 0.030), None, 0.0034, 0.0005, 301, 0.3)
        falten(F, 0.0040, (14, 14, 40), 303)
        ketten(F, glatt(0.86, 0.85, z) * glatt(0.780, 0.784, z), s=305)
        ketten(F, glatt(0.60, 0.59, z) * glatt(0.47, 0.475, z), s=307)
        # Beinröhre
        d = np.minimum(0.7845 - z, z - 0.5885)
        blech(F, d, STAHL, 0.5, 309, 0.004, 0.009)
        a = (d > 0.012) * 1.0
        for x0 in (-0.085, 0.085):       # Kehlungen
            r = np.exp(-((np.abs(X) - 0.075 - 0.10 * (0.78 - z) * -0.2) / 0.0035) ** 2) * a
        F.h += 0.0030 * r
        F.farbe = misch(F.farbe, np.array([0.40, 0.39, 0.37]), r * 0.30)
        # Schiene mit Grat
        d2 = np.minimum(0.4725 - z, z - 0.082)
        blech(F, d2, STAHL, 0.6, 311, 0.004, 0.008)
        b = (d2 > 0.010) * 1.0
        g = np.exp(-(X / 0.0035) ** 2) * b
        F.h += 0.0030 * g
        F.farbe = misch(F.farbe, np.array([0.44, 0.43, 0.41]), g * 0.45)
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
        kratzer(F, 40, 1, beulen=12, maske=((d > 0.01) | (d2 > 0.01)) * 1.0)
        schmutz(F, 0.16 - 1.6 * (z - 0.065), s=21)
    rohr("beinzeug", S, tb(zs), 11, auf, 0.903, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def knie():
    S = FORM["bein"]
    st = [dict(von=0.655, bis=0.575, a0=0.021, a1=0.028, mitte=math.pi, halb=1.45, k=dict(thigh_l=0.85, calf_l=0.15)),
          dict(von=0.425, bis=0.500, a0=0.024, a1=0.030, mitte=math.pi, halb=1.45, k=dict(thigh_l=0.12, calf_l=0.88)),
          dict(von=0.602, bis=0.468, a0=0.030, a1=0.030, mitte=math.pi + 0.10, halb=1.75, wolb=0.020, einzug=0.004, k=dict(thigh_l=0.5, calf_l=0.5))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(np.minimum(F.y, F.m[1] - F.y) + 0.003, F.m[0] / 2 - np.abs(X) + 0.002)
        blech(F, d, STAHL, 0.45, 321, 0.003, 0.007)
        g = np.exp(-(X / 0.004) ** 2)
        F.h += 0.0035 * g
        F.farbe = misch(F.farbe, np.array([0.46, 0.45, 0.43]), g * 0.45)
        for k in (0.30, 0.55, 0.80):       # Fächerrippen zur Muschel hin
            for sg in (-1, 1):
                r = np.exp(-((X - sg * (0.045 + 0.055 * k + 0.5 * k * np.abs(F.y - F.m[1] / 2))) / 0.0024) ** 2) * (np.abs(X) > 0.04)
                F.h += 0.0016 * r
        kratzer(F, 14, 2, beulen=4)
        for sx in (-1, 1):
            niete(F, np.hypot(X - sx * 0.112, F.y - F.m[1] / 2), 0.0062, MESSING)
        schmutz(F, 0.05 + 0 * X, s=23)
    lamellen("knie", S, tb, st, 8, 0.25, 0.125, malen, spiegeln=True, dichte=1.0)


def eisenschuh():
    def malen(F, w, y):
        blech(F, F.y * 0 + 0.02, STAHL, 0.65, 331, 0.0)
        q = (y + 0.02) / 0.026                      # quer liegende Schuppen
        ph = q - np.floor(q)
        vo = (y < 0.032) * (y > -0.135)
        F.h += vo * 0.0050 * (1 - ph)
        dunkel(F, vo * np.exp(-ph * 9), 0.7)
        F.farbe = misch(F.farbe, np.array([0.40, 0.39, 0.37]), vo * np.exp(-(1 - ph) * 14) * 0.5)
        g = np.exp(-((w - math.pi) / 0.10) ** 2)
        F.h += 0.0025 * g
        kratzer(F, 16, 3)
        rand = np.minimum(w, TAU - w)
        sohle = 1 - glatt(0.80, 0.86, rand)
        leder(F, (0.050, 0.037, 0.027), sohle, 0.0004, 0.85, 0.4, 183)
        for y0 in (0.045,):
            riemen(F, y - y0, F.x, 0.008, RIEMEN, 0.0040, 185)
        schmutz(F, 0.36 - 0.42 * glatt(0.6, 2.2, rand), s=23)
    schuh(malen, 0.003, 0.128)


# ---------------------------------------------------------------- Rumpf

def harnisch():
    """Brust und Rücken, darunter die Bauchreifen."""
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
    TA, TB = [0.862, 1.072, 1.19, 1.27, 1.418], [0.897, 1.106, 1.206, 1.27, 1.418]       # Taille sitzt höher: gemalte Höhe -> echte Höhe

    def malen(F):
        z = np.interp(0.897 + (1.418 - 0.897) * F.q, TB, TA)
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        ketten(F, s=341)
        # Bauchreifen, vorne spitz nach unten
        for k, (za, zb) in enumerate(((0.862, 0.938), (0.941, 1.008), (1.011, 1.075))):
            blech(F, np.minimum(z - za, zb - z), STAHL, 0.55, 343 + k, 0.003, 0.007)
        # Rücken- und Brustplatte
        v = vorn(w)
        arm = 1.405 - 0.135 * np.exp(-((np.abs(np.abs(X) - F.m[0] * 0.25)) / 0.075) ** 2)       # Ausschnitt unter dem Arm
        seite = np.abs(np.abs(F.u - 0.5) - 0.25) * F.m[0]
        d = np.minimum(np.minimum(z - 1.066, arm - z), seite)
        blech(F, d, STAHL, 0.45, 347, 0.005, 0.010)
        # Aufgelegte untere Brustplatte läuft in der Mitte spitz hoch
        sp = 1.165 + 0.115 * np.exp(-np.abs(X) / 0.055) - 0.05 * np.abs(X)
        fv = glatt(0.55, 0.60, v)
        d2 = np.minimum(np.minimum(sp - z, z - 1.066), seite - 0.004)
        m = glatt(-F.px, F.px, d2) * fv
        dunkel(F, (1 - glatt(0, 0.010, -d2)) * (1 - m) * fv, 0.7)
        F.h += 0.0045 * m * glatt(0, 0.004, d2)
        zierrat(F, np.where(fv > 0.5, (d2 - 0.010), 1.0), X + z, 0.0065, MESSING, 349)
        # Grat und Kehlungen, strahlenförmig
        g = np.exp(-(X / 0.004) ** 2) * (d > 0.012)
        F.h += 0.0035 * g
        F.farbe = misch(F.farbe, np.array([0.46, 0.45, 0.43]), g * 0.45)
        for k in (0.35, 0.62, 0.90, 1.2):
            r = np.exp(-((np.abs(X) - k * (0.030 + 0.55 * np.clip(z - 1.16, 0, 1))) / 0.0026) ** 2) * (z > sp + 0.012) * (d > 0.014) * fv
            F.h += 0.0024 * r
            F.farbe = misch(F.farbe, np.array([0.38, 0.37, 0.35]), r * 0.3)
        kratzer(F, 70, 4, beulen=16, maske=(d > 0.012) * 1.0)
        # Seitenriemen und Gürtel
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
    """Breiter Ledergurt schräg über den Bauchreifen, mit Messingschnalle und hängendem Ende."""
    S = FORM["rumpf"]
    g = 0.021

    def lage(t, w):       # links tiefer
        return 1.064 - 0.026 * np.sin(w - math.pi)
    qs = np.array([0.0, 0.06, 0.94, 1.0])
    ws = np.linspace(0, TAU, 19)
    a = np.array([0.030, 0.052, 0.052, 0.030])
    P = np.array([S(tz(lage(0, ws) - g + 2 * g * q, *RZ), ws, a[i] + 0.012 * vorn(ws) ** 3) for i, q in enumerate(qs)])
    b = 1.16
    v, f, uv = gitter(P, qs, np.linspace(0, 1, 19), b, 0.050, True, drehsinn(S, [0.3, 0.4]))

    def malen(F):
        X = F.x - b / 2
        y = F.y - 0.025
        leder(F, RIEMEN, None, 0.0006, 0.5, 0.9, 91)
        naehte(F, np.abs(y) - 0.0185, X)
        q = ((X / 0.060) % 1 - 0.5) * 0.060
        niete(F, np.where(np.abs(X) > 0.09, np.hypot(q, y), 1), 0.0080, MESSING)
        niete(F, np.where(np.abs(X) > 0.09, np.hypot(q, y), 1), 0.0035, (0.32, 0.24, 0.13))
        schnalle(F, X, y, 0.026, 0.0185, 0.0045, (0.30, 0.215, 0.105))
    teil("guertel", v, f, uv, koerpergewichte(v, "rumpf"), (b, 0.050), malen, dichte=0.95)


def halsberge():
    """Kettenkragen aus dem Helm bis über die Schultern."""
    S = FORM["hals"]
    zs = [1.462, 1.50, 1.54, 1.585]
    f = reihe([1.46, 1.50, 1.54, 1.60], [0.030, 0.022, 0.018, 0.016])
    ts = tz(zs, 1.46, 1.68)
    rohr("halskette", S, ts, 12, lambda t, w: f(1.46 + 0.22 * t), 0.13, lambda F: ketten(F, s=361), "kopf", umkehren=drehsinn(S, ts), dichte=0.8)

    def kragen(F, w, s):
        ketten(F, s=363)
        falten(F, 0.0030, 9, 365)
        r = F.y - 0.010            # Messingringe am Saum
        F.farbe = misch(F.farbe, np.array([0.21, 0.15, 0.075]) * (0.25 + F.h * 700)[..., None].clip(0, 1.4), (1 - glatt(0.0, 0.006, r)) * 0.85)
        schmutz(F, -0.05 + 0.15 * s, s=7)
    ueberwurf(bemalung=kragen, auf0=0.034, lang=0.90, name="kettenkragen", ss=(0.02, 0.28, 0.55, 0.80, 1.0), nw=20)


# ---------------------------------------------------------------- Arme

def armzeug():
    """Kettenärmel, Oberarmröhre und Unterarmschiene in einem Schlauch."""
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.012), (0.24, 0.016), (0.318, 0.012), (0.322, 0.025), (0.405, 0.022), (0.410, 0.009), (0.445, 0.009), (0.497, 0.008), (0.502, 0.022), (0.57, 0.024),
                   (0.67, 0.016), (0.712, 0.018), (0.752, 0.031))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        return f(x) + 0.004 * np.exp(-((w - math.pi) / 0.35) ** 2) * glatt(0.49, 0.53, x)

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        ketten(F, s=371)
        falten(F, 0.0022, (30, 9, 9), 373)
        d1 = np.minimum(x - 0.3195, 0.4075 - x)
        d2 = np.minimum(x - 0.4995, 0.754 - x)
        blech(F, d1, STAHL, 0.45, 375, 0.004, 0.007)
        blech(F, d2, STAHL, 0.45, 377, 0.004, 0.008)
        zierrat(F, x - 0.706, F.x, 0.0065, MESSING, 379)
        g = np.exp(-((w - math.pi) * 0.05 / 0.0035) ** 2) * ((d2 > 0.012) & (x < 0.695))
        F.h += 0.0030 * g
        F.farbe = misch(F.farbe, np.array([0.44, 0.43, 0.41]), g * 0.45)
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
        kratzer(F, 36, 5, beulen=7, maske=((d1 > 0.008) | (d2 > 0.01)) * 1.0)
        schmutz(F, -0.15 + 0 * x, s=13)
    ts = ta(xs)
    rohr("armzeug", S, ts, 10, auf, 0.592, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def schultern():
    S = FORM["arm"]
    m = math.pi - 0.10
    st = [dict(von=0.285, bis=0.372, a0=0.034, a1=0.034, mitte=m, halb=1.45, k=dict(clavicle_l=0.04, upperarm_l=0.96)),
          dict(von=0.238, bis=0.322, a0=0.040, a1=0.043, mitte=m, halb=1.50, k=dict(clavicle_l=0.25, upperarm_l=0.75)),
          dict(von=0.140, bis=0.275, a0=0.036, a1=0.055, mitte=m, halb=1.75, wolb=0.026, k=dict(clavicle_l=0.62, upperarm_l=0.38))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(F.m[1] * 0.96 - F.y, F.m[0] / 2 - np.abs(X) + 0.002)
        blech(F, d, STAHL, 0.45, 391, 0.003, 0.0)
        zierrat(F, F.m[1] * 0.96 - F.y - 0.009, F.x, 0.0075, MESSING, 393)
        for k in (0, 0.040, 0.080):
            r = np.exp(-((np.abs(X) - k * (0.55 + 5 * F.y)) / 0.0026) ** 2) * (F.y < 0.082)
            F.h += 0.0024 * r
            F.farbe = misch(F.farbe, np.array([0.42, 0.41, 0.39]), r * 0.35)
        kratzer(F, 22, 6, beulen=5)
        for sx in (-0.125, 0.125):
            niete(F, np.hypot(X - sx, F.y - 0.070), 0.0055, MESSING)
        dunkel(F, 1 - glatt(0.0, 0.026, F.y), 0.55)
    lamellen("schultern", S, ta, st, 8, 0.30, 0.108, malen, spiegeln=True, dichte=1.0)


def ellbogen():
    S = FORM["arm"]
    m = math.pi + 0.55             # Außenseite des Ellbogens
    st = [dict(von=0.400, bis=0.525, a0=0.027, a1=0.029, mitte=m, halb=1.70, wolb=0.017, einzug=0.004, k=dict(upperarm_l=0.82, lowerarm_l=0.18))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(np.minimum(F.y, F.m[1] - F.y) + 0.002, F.m[0] / 2 - np.abs(X) + 0.002)
        blech(F, d, STAHL, 0.45, 395, 0.003, 0.007)
        g = np.exp(-(X / 0.004) ** 2)
        F.h += 0.003 * g
        F.farbe = misch(F.farbe, np.array([0.44, 0.43, 0.41]), g * 0.4)
        kratzer(F, 8, 7)
        for sx in (-1, 1):
            niete(F, np.hypot(X - sx * 0.085, F.y - F.m[1] / 2), 0.0055, MESSING)
    lamellen("ellbogen", S, ta, st, 7, 0.22, 0.125, malen, spiegeln=True, dichte=0.9)


def handplatten():
    """Lederhandschuh, darüber drei Platten auf dem Handrücken."""
    handschuh(SCHWARZLEDER, 0.0032)
    V, F_, U = [], [], []
    ys = np.linspace(0.004, 0.110, 6)
    b, h = 0.115, 0.045
    for x0, x1, z in ((0.742, 0.786, 1.4715), (0.780, 0.822, 1.4685), (0.816, 0.862, 1.4635)):
        P = np.zeros((3, 6, 3))
        for i, (x, dz) in enumerate(((x0, -0.004), ((x0 + x1) / 2, 0.003), (x1, -0.001))):
            eng = 1.0 - 0.18 * (1 - glatt(0.74, 0.80, x))
            for j, y in enumerate(ys):
                q = (y - 0.057) / 0.053
                P[i, j] = (x, 0.057 + (y - 0.057) * eng, z + dz - 0.020 * abs(q) ** 2.4 - 0.006 * (q < 0) * q * q)
        v, f, uv = gitter(P, [0, 0.5, 1.0], np.linspace(0, 1, 6), b, h, False, False)
        n = np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]])
        if n[2] < 0:
            f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]
        o = len(V)
        V += list(v)
        F_ += [[i + o for i in q] for q in f]
        U += uv

    def malen(F):
        d = np.minimum(np.minimum(h - F.y, F.y + 0.004), np.minimum(F.x, b - F.x)) + 0.001
        blech(F, d, STAHL, 0.45, 397, 0.002, 0.005)
        for k in range(4):
            niete(F, np.hypot(F.x - b * (0.17 + 0.22 * k), F.y - 0.026), 0.0036, MESSING)
        kratzer(F, 6, 8, (0.008, 0.02))
    teil("handplatten", V, F_, U, fest(len(V), hand_l=1.0), (b, h), malen, spiegeln=True, dichte=0.9)


# ---------------------------------------------------------------- Helm

HZ = [1.556, 1.563, 1.606, 1.656, 1.708, 1.752, 1.792, 1.824, 1.844]
MZ = [1.545, 1.553, 1.602, 1.657, 1.716, 1.764, 1.810, 1.843, 1.865]      # Höhen, in denen gemalt wird
#      halbe Breite, vorne, hinten (von der Achse y = -0.030)
HP = [(0.072, 0.090, 0.078), (0.080, 0.100, 0.086), (0.083, 0.110, 0.094), (0.090, 0.115, 0.108), (0.091, 0.112, 0.112), (0.086, 0.103, 0.107), (0.070, 0.084, 0.088), (0.040, 0.048, 0.054), (0.005, 0.009, 0.011)]


def helmpunkt(z, w, auf=0.0):
    z, w = np.broadcast_arrays(np.asarray(z, float), np.asarray(w, float))
    b, v, h = (np.interp(z, HZ, [p[k] for p in HP]) for k in range(3))
    c, s = np.cos(w), np.sin(w)                      # w = 0 hinten, pi vorne
    kamm = 0.010 * (np.exp(-(np.minimum(w % TAU, TAU - w % TAU) / 0.16) ** 2) + np.exp(-((w - math.pi) / 0.16) ** 2)) * glatt(1.70, 1.79, z)
    r = 1 + (auf + kamm) / 0.11
    return np.stack([b * s * r, -0.030 + np.where(c > 0, h, v) * c * r, z + 0 * c], -1)


def helm():
    n = 18
    ws = np.linspace(0, TAU, n + 1)
    P = np.array([helmpunkt(z, ws) for z in HZ])
    b, h = 0.68, 0.36
    ys = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, 4], axis=0), axis=-1))]
    ys = ys / ys[-1]
    v, f, uv = gitter(P, ys, ws / TAU, b, h, True, False)
    if np.cross(v[f[40][1]] - v[f[40][0]], v[f[40][2]] - v[f[40][0]]) @ (v[f[40][0]] - [0, -0.03, 1.69]) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        X = F.x - b / 2
        z = np.interp(F.q, ys, MZ)
        blech(F, F.y + 0.001, STAHL, 0.9, 401, 0.003, 0.009)
        # Sehschlitz: schmal, leicht schräg, mit wulstigem Brauenrand darüber
        mitte = 1.704 + 0.05 * np.abs(X) ** 1.4
        sl = np.maximum(np.abs(z - mitte) - 0.0068, np.abs(X) - 0.112)
        br = glatt(-F.px, F.px, np.minimum(z - (mitte + 0.008), (mitte + 0.034) - z)) * (1 - glatt(0.112, 0.124, np.abs(X)))
        F.h += 0.0042 * br
        F.farbe = misch(F.farbe, np.array([0.16, 0.135, 0.11]), br * 0.35)
        # Mittelgrat vom Scheitel zur Braue
        g = np.exp(-(X / 0.0045) ** 2) * glatt(1.735, 1.79, z)
        F.h += 0.0032 * g
        F.farbe = misch(F.farbe, np.array([0.175, 0.148, 0.12]), g * 0.35)
        # Nietenreihe am Rand und zwei Zierbänder aus Messing
        zierrat(F, np.where(np.abs(X) < 0.190, z - 1.598, 1), X, 0.0065, MESSING, 403)
        for k in range(9):
            niete(F, np.hypot(np.abs(X) - 0.03 - k * 0.036, z - 1.582), 0.0046, MESSING)
        dk = np.minimum(np.abs(X), b / 2 - np.abs(X))
        zierrat(F, np.where(z > 1.79, dk, 1), F.y, 0.0085, MESSING, 405)
        kratzer(F, 46, 9, beulen=10)
        m = 1 - glatt(-0.0015, 0.0015, sl)
        F.farbe = misch(F.farbe, np.array([0.0015, 0.0015, 0.0015]), m)
        F.h -= 0.010 * m
        F.rau = F.rau + (1 - F.rau) * m
        F.met *= 1 - m
        schmutz(F, -0.12 + 0 * X, s=27)
    teil("helm", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.15, zusatz={"lage": lambda u, q: helmpunkt(np.interp(q, ys, HZ), u * TAU)})


def visier():
    """Spitz zulaufendes Visier vor dem Kinn, seitlich am Scharnier."""
    n = 12
    ws = np.linspace(math.pi - 1.62, math.pi + 1.62, n + 1)
    zs = [1.564, 1.569, 1.609, 1.647, 1.6835, 1.685]
    a = [0.003, 0.010, 0.013, 0.014, 0.011, 0.000]
    spitz = [0.007, 0.010, 0.026, 0.037, 0.026, 0.020]

    def ort(z, w):
        z, w = np.broadcast_arrays(np.asarray(z, float), np.asarray(w, float))
        q = (w - math.pi) / 1.62
        p = helmpunkt(z, w, np.interp(z, zs, a) * (1 - 0.35 * np.abs(q) ** 3))
        p[..., 1] -= np.interp(z, zs, spitz) * np.clip(1 - np.abs(q) * 1.45, 0, 1) ** 1.15
        # hinten schmaler: zum Scharnier hin
        p[..., 2] = p[..., 2] + (1.662 - p[..., 2]) * 0.45 * np.abs(q) ** 3
        return p
    P = np.array([ort(z, ws) for z in zs])
    b, h = 0.42, 0.150
    ys = np.array([0, 0.05, 0.36, 0.66, 0.96, 1.0])
    v, f, uv = gitter(P, ys, np.linspace(0, 1, n + 1), b, h, False, False)
    i = 2 * n + 5
    if np.cross(v[f[i][1]] - v[f[i][0]], v[f[i][2]] - v[f[i][0]]) @ (v[f[i][0]] - [0, -0.03, 1.65]) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        X = F.x - b / 2
        d = np.minimum(np.minimum(F.y, h - F.y) + 0.001, b / 2 - np.abs(X) + 0.001)
        blech(F, d, STAHL, 0.45, 411, 0.003, 0.007)
        g = np.exp(-(X / 0.0035) ** 2)
        F.h += 0.0030 * g
        F.farbe = misch(F.farbe, np.array([0.46, 0.45, 0.43]), g * 0.45)
        # Atemlöcher, schräge Schlitze
        for sg in (-1, 1):
            for k in range(7):
                x0, y0 = sg * (0.024 + 0.0135 * k), 0.066 - 0.0012 * k * k * 0.5
                q = np.maximum(np.abs(X - x0 - sg * 0.25 * (F.y - y0)) - 0.0024, np.abs(F.y - y0) - 0.019 + 0.0016 * k)
                m = 1 - glatt(-0.0008, 0.0008, q)
                F.farbe = misch(F.farbe, np.array([0.002, 0.002, 0.002]), m)
                F.h -= 0.006 * m
                F.met *= 1 - m
        for sx in (-1, 1):
            niete(F, np.hypot(X - sx * 0.190, F.y - 0.092), 0.0095, MESSING)
            niete(F, np.hypot(X - sx * 0.190, F.y - 0.092), 0.0042, (0.32, 0.24, 0.13))
        kratzer(F, 16, 10, beulen=3)
        schmutz(F, -0.1 - F.y, s=29)
    teil("visier", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.25)


# ---------------------------------------------------------------- Stoff

def krone(F, x, y, g, stark):
    """Verblasstes Wappen der Torwache: ein Turm mit Zinnen und einem Tor darin."""
    X, Y = (F.x - x) / g, (F.y - y) / g
    ko = np.maximum(np.abs(X) - 0.62 + 0.16 * np.clip(Y + 0.35, 0, 1), np.maximum(-Y - 0.95, Y - 0.48))
    # Zinnen: drei Kerben oben
    kerbe = (np.abs(((X / 0.41 + 0.5) % 1) - 0.5) < 0.18) * (Y > 0.30) * (Y < 0.72)
    ko = np.where(kerbe, 1.0, ko)
    # Sockelband
    band = np.maximum(np.abs(Y + 0.72) - 0.08, np.abs(X) - 0.86)
    d = np.minimum(ko, band)
    # Toröffnung dunkel lassen
    tor = np.maximum(np.abs(X) - 0.20, np.maximum(-Y - 0.98, Y - 0.05))
    m = (1 - glatt(-0.03, 0.03, d)) * glatt(-0.25, 0.20, fbm(F.p, 24.0, 4, 77) + 0.25) * stark * (1 - (1 - glatt(-0.02, 0.02, tor)))
    F.farbe = misch(F.farbe, np.array([0.235, 0.160, 0.062]), m)
    F.farbe = misch(F.farbe, np.array([0.018, 0.015, 0.012]), (1 - glatt(-0.02, 0.02, tor)) * stark * 0.85)


def roter_umhang():
    def malen(F):
        t = 1 - F.q
        tuch(F, KARMIN, None, 0.0040, 0.0006, 201, 0.22)
        krone(F, F.m[0] / 2, 0.560, 0.150, 0.62)
        n = fbm(np.stack([(F.u - 0.5) * (7.5 - 2.0 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0085 * k
        F.farbe *= (1 + 0.34 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        d = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.020, 0.024, d))
        F.farbe = misch(F.farbe, np.array([0.155, 0.105, 0.045]), (1 - glatt(0.018, 0.021, d)) * glatt(-0.3, 0.2, fbm(F.p, 30, 3, 8)) * 0.65)
        naehte(F, d - 0.022, F.y)
        schmutz(F, 0.52 * glatt(0.45, 1.0, t) + 0.02, (0.060, 0.040, 0.032), 25)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.17, 409, 7.0)
        saum(F, d + 0.012, 0.020, 411, 6)
        for x, y, r, s in ((0.17, 0.30, 0.022, 1), (0.56, 0.23, 0.028, 2), (0.36, 0.25, 0.013, 3), (0.63, 0.40, 0.016, 4)):
            loch(F, x, y, r, 413 + s)
    umhang(malen, 0.94, (0.185, 0.180), 0.020)


def waffenrock():
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0040, 0.0006, 421, 0.22)
        krone(F, F.m[0] / 2, 0.20, 0.085, 0.75)
        n = fbm(np.stack([(F.u - 0.5) * 12, t * 0.6, t * 0], -1), 1.0, 3, 423)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0070 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.34 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 14, 425)
        for u0 in (0.2, 0.4, 0.6, 0.8):
            naehte(F, (F.u - u0) * F.m[0], F.y)
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.020, 0.022, d)
        F.farbe = misch(F.farbe, np.array([0.150, 0.100, 0.044]), b * glatt(-0.3, 0.2, fbm(F.p, 30, 3, 8)) * 0.7)
        F.h += 0.0018 * b
        schmutz(F, 0.50 * glatt(0.40, 1.0, t) + 0.02, (0.060, 0.040, 0.032), 27)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.105, 429, 8.0)
        for x, y, r, s in ((0.42, 0.17, 0.017, 1), (0.95, 0.15, 0.021, 2)):
            loch(F, x, y, r, 431 + s)
    schoss(malen, z=0.945, auf=0.008, winkel=0.42, lang=0.46, weit=0.125, masse=(1.35, 0.46))


def laterne():
    """Eiserne Torlaterne am linken Gurt: vergittertes Gehäuse mit warmem Glas, Messingdach."""
    S = FORM["rumpf"]
    p, n, up = rahmen(S, 0.935, 1.55, 0.036)
    # Mittelpunkt des Gehäuses hängt unter dem Gurt, leicht nach außen
    c = p + np.array([0.0, 0.0, -0.115])
    achse = np.array([0.0, 0.0, 1.0])
    quer = np.cross(up, n)
    quer /= np.linalg.norm(quer)
    # Zeilen von oben nach unten: Öse, Dachspitze, Dachrand, Gehäuse oben/Mitte/unten, Boden
    prof = [(0.105, 0.006), (0.070, 0.018), (0.062, 0.062), (0.036, 0.060), (-0.030, 0.056), (-0.070, 0.050), (-0.082, 0.030), (-0.086, 0.004)]
    k = 8
    P = []
    for y, r in prof:
        ring = []
        for i in range(k + 1):
            a = TAU * i / k
            ring.append(c + achse * y + (n * math.cos(a) + quer * math.sin(a)) * r)
        P.append(ring)
    P = np.array(P)
    ys = np.linspace(0, 1, len(prof))
    b, h = 0.40, 0.20
    v, f, uv = gitter(P, ys, np.linspace(0, 1, k + 1), b, h, True, False)
    # Außenseite prüfen
    if np.dot(np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]]), v[f[0][0]] - c) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        y = 0.105 - 0.191 * F.q          # Höhe im Profil: +0.105 Öse ... -0.086 Boden
        X = (F.u - 0.5) * F.m[0]
        tuch(F, (0.020, 0.017, 0.015), None, 0.0020, 0.0004, 701, 0.3)
        # Gehäuse: Glas zwischen Eisenstreben
        gl = (y < 0.040) * (y > -0.068) * 1.0
        # Flammen im Innern: warmes Gelb bis Rotbraun
        fl = fbm(F.p * 60.0, 1.0, 4, 711)
        glascol = np.array(GLAS, np.float32)[None, None, :] * (0.55 + 0.75 * glatt(-0.25, 0.35, fl + 0.35 * np.sin(y * 90 + F.u * 18)))[..., None]
        auftragen(F, gl, glascol, -0.006 * gl, 0.16, 0.0)
        # Streben: senkrecht an jeder Ecke, waagrecht oben/unten/Mitte
        u = (F.u * k) % 1 - 0.5
        strebe = np.maximum(1 - glatt(0.055, 0.095, np.abs(u)), np.maximum(kante(y - 0.040, 0.007, F.px), np.maximum(kante(y + 0.068, 0.007, F.px), kante(y + 0.012, 0.004, F.px))))
        strebe = np.clip(strebe, 0, 1) * gl
        auftragen(F, strebe, np.array([0.030, 0.024, 0.020], np.float32), 0.0035, 0.62, 0.85)
        F.farbe = misch(F.farbe, np.array([0.095, 0.062, 0.040]), np.clip(strebe, 0, 1) * 0.6)
        # Dach aus Messing, mit Patina
        dach = glatt(0.040, 0.046, y) * 1.0
        bohne = np.array([0.210, 0.140, 0.062], np.float32)[None, None, :] * (0.72 + 0.40 * fbm(F.p, 40.0, 3, 713))[..., None]
        auftragen(F, dach, bohne, 0.0022 * dach, 0.38, 0.85)
        pat = dach * glatt(0.05, 0.45, fbm(F.p, 26.0, 4, 715))
        F.farbe = misch(F.farbe, np.array([0.030, 0.060, 0.048]), pat * 0.65)
        F.h -= 0.0012 * pat
        for u0 in (0.125, 0.375, 0.625, 0.875):
            naehte(F, (F.u - u0) * F.m[0], y, maske=dach)
        # Boden und Öse aus Eisen
        bod = glatt(-0.064, -0.072, y) * 1.0
        auftragen(F, bod, np.array([0.030, 0.024, 0.020], np.float32), 0.0024, 0.7, 0.8)
        ose = glatt(0.086, 0.094, y) * 1.0
        auftragen(F, ose, np.array([0.105, 0.070, 0.046], np.float32), 0.0, 0.72, 0.7)
        kratzer(F, 10, 717, (0.006, 0.014))
        schmutz(F, -0.2 + 0 * y, s=719)
    teil("laterne", v, f, uv, np.repeat(koerpergewichte(c[None], "rumpf"), len(v), 0), (b, h), malen, dichte=1.15)


BAU = [("Beinzeug", beinzeug), ("Kniekacheln", knie), ("Eisenschuhe", eisenschuh), ("Harnisch", harnisch), ("Gürtel", guertel), ("Armzeug", armzeug), ("Ellbogen", ellbogen),
       ("Handschuhe", handplatten), ("Kettenkragen", halsberge), ("Schulterplatten", schultern), ("Helm", helm), ("Waffenrock", waffenrock),
       ("Laterne", laterne), ("Umhang", roter_umhang)]

start("wendel", BAU)
