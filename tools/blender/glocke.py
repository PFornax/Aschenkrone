"""Vharok, der Glockenwächter (Boss "glocke") -> assets/models/glocke/

Massiger Henker der stummen Stadt: geschwärzte Eisenplatten über Kettenhemd, dunkle Wolle,
gehörnte Henkerhaube mit eiserner Fratzenmaske, Glockenzeichen auf der Brust, breiter Mantel,
zerfetzter Umhang und Rockschöße (Stoff), eisernes Joch mit Ring auf dem Rücken für die Glocke.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

EISEN = (0.102, 0.098, 0.096)
RAND = (0.255, 0.245, 0.235)
BRONZE = (0.232, 0.140, 0.058)
HELLBRONZE = (0.300, 0.195, 0.085)
WOLLE = (0.027, 0.021, 0.018)
TUCH = (0.044, 0.032, 0.025)
TUCH_DUNKEL = (0.023, 0.018, 0.016)
LEDER = (0.058, 0.037, 0.025)
KETTE = (0.104, 0.100, 0.096)
BEIN = (0.033, 0.028, 0.024)
BEINLEDER = (0.040, 0.030, 0.023)
KOERPER.update(rumpf=0.050, arme=0.050, beine=0.050, rock=0.16)


def stufen(*paare):
    """Auftrag aus Stützpunkten (Lage, Auftrag)."""
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


def eisen(F, d, s=0, dick=0.005, wulst=0.010, rost=0.50):
    """Schwere geschmiedete Platte: grobe Hammerschläge, blanke Kante."""
    m = blech(F, d, EISEN, rost, s, dick, wulst, RAND)
    z = zellen(F.p, 42.0, s + 7)
    F.h += m * 0.0009 * glatt(0.0, 0.7, z)
    return m


def borte(F, d, l, b=0.010, s=0):
    return zierrat(F, d, l, b, BRONZE, s)


def grat(F, d, maske=1.0, b=0.005, hoch=0.0035):
    g = np.exp(-(d / b) ** 2) * maske
    F.h += hoch * g
    F.farbe = misch(F.farbe, np.asarray(RAND), g * 0.45)


def bolzen(F, d, r=0.0075):
    niete(F, d, r, BRONZE)
    niete(F, d, r * 0.45, HELLBRONZE)


def glockenzeichen(F, bx, bz, x0, z0, s, s_farbe=BRONZE, seed=0):
    """Aufgesetztes Glockenzeichen (Bronze) in einer Fläche; bx/bz sind die Flächenkoordinaten."""
    X, Z = (bx - x0) / s, (bz - z0) / s
    t = np.clip((0.50 - Z) / 0.85, 0, 1)
    w = 0.08 + 0.36 * t ** 1.6
    sd = np.minimum(w - np.abs(X), np.minimum(Z + 0.35, 0.50 - Z))
    sd = np.minimum(sd, np.maximum(np.abs(X) - 0.50, np.abs(Z + 0.35) - 0.055))
    sd = np.minimum(sd, np.maximum(np.abs(X) - 0.14, np.abs(Z - 0.56) - 0.085))
    sd = np.minimum(sd, np.hypot(X, Z + 0.56) - 0.10)
    sd = sd * s
    m = glatt(-F.px, F.px, sd)
    dunkel(F, (1 - glatt(0.0, 0.006, sd)) * (1 - m), 0.65)
    stahl(F, s_farbe, m, 0.45, seed)
    F.h += 0.0040 * m * glatt(0.0, 0.004, sd)
    F.farbe = misch(F.farbe, np.asarray(HELLBRONZE), m * (1 - glatt(0.0, 0.004, sd)) * 0.6)
    for zz in (-0.04, 0.16):
        g = np.exp(-((Z - zz) / 0.020) ** 2) * m
        F.h -= 0.0022 * g
        dunkel(F, g, 0.55)
    return m


# ---------------------------------------------------------------- Beine

def beinzeug():
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.006), (0.83, 0.018), (0.802, 0.018), (0.796, 0.042), (0.69, 0.040), (0.596, 0.032), (0.590, 0.014), (0.532, 0.012),
                   (0.478, 0.014), (0.472, 0.034), (0.38, 0.038), (0.24, 0.030), (0.135, 0.024), (0.074, 0.044))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.010 * vorn(w) ** 6 * glatt(0.13, 0.23, z) * glatt(0.48, 0.44, z) - 0.010 * np.clip(-np.sin(w), 0, 1) * glatt(0.62, 0.80, z)

    def malen(F):
        z = 0.985 - 0.911 * F.q
        X = (F.u - 0.5) * F.m[0]
        leder(F, BEINLEDER, None, 0.0006, 0.7, 0.5, 501)
        falten(F, 0.0040, (14, 14, 40), 503)
        ketten(F, glatt(0.62, 0.60, z) * glatt(0.46, 0.475, z), KETTE, s=505)
        d = np.minimum(0.7965 - z, z - 0.5925)
        d2 = np.minimum(0.4725 - z, z - 0.074)
        eisen(F, d, 509)
        eisen(F, d2, 511)
        for dd, z1, z0 in ((d, 0.775, 0.61), (d2, 0.455, 0.105)):
            b = 0.024 + 0.012 * glatt(z0, z1, z)
            e = np.minimum(b - np.abs(X), dd - 0.016)
            m = glatt(-F.px, F.px, e)
            dunkel(F, (1 - glatt(0, 0.009, -e)) * (1 - m) * (dd > 0), 0.7)
            F.h += 0.0045 * m * glatt(0, 0.004, e)
            F.farbe = misch(F.farbe, np.asarray(RAND), m * (1 - glatt(0, 0.003, e)) * 0.6)
            q = ((z / 0.052) % 1 - 0.5) * 0.052
            niete(F, np.where(e > 0.004, np.hypot(np.abs(X) - b + 0.0095, q), 1), 0.0040, BRONZE)
        borte(F, 0.443 - z, F.x, 0.0095, 513)
        borte(F, 0.768 - z, F.x, 0.0095, 515)
        hinten = 1 - glatt(0.20, 0.215, np.minimum(F.u, 1 - F.u))
        for sx in (0.235, 0.765):
            n = np.exp(-((F.u - sx) * F.m[0] / 0.0015) ** 2) * ((d > 0) | (d2 > 0))
            F.h -= 0.0026 * n
            dunkel(F, n, 0.85)
        for z0 in (0.715, 0.635, 0.390, 0.285, 0.165):
            m = kante(z - z0, 0.0105, F.px) * hinten
            leder(F, LEDER, m, 0.0005, 0.55, 0.8, 517)
            F.h += 0.0032 * m
            schnalle(F, F.x - F.m[0] * 0.19, z - z0, 0.010, 0.013, 0.0027)
        kratzer(F, 46, 21, beulen=14, maske=((d > 0.01) | (d2 > 0.01)) * 0.8)
        schmutz(F, 0.45 - 2.4 * (z - 0.065), s=21)
    rohr("beinzeug", S, tb(zs), 12, auf, 0.911, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def knie():
    S = FORM["bein"]
    p = math.pi
    st = [dict(von=0.665, bis=0.580, a0=0.033, a1=0.044, mitte=p, halb=1.40, k=dict(thigh_l=0.88, calf_l=0.12)),
          dict(von=0.418, bis=0.498, a0=0.040, a1=0.046, mitte=p, halb=1.40, k=dict(thigh_l=0.12, calf_l=0.88)),
          dict(von=0.618, bis=0.452, a0=0.046, a1=0.047, mitte=p + 0.08, halb=1.65, wolb=0.032, einzug=0.004, k=dict(thigh_l=0.5, calf_l=0.5))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(np.minimum(F.y, F.m[1] - F.y) + 0.003, F.m[0] / 2 - np.abs(X) + 0.002)
        eisen(F, d, 521, 0.004, 0.0)
        borte(F, d - 0.010, X + F.y, 0.0080, 523)
        r = np.hypot(X, F.y - F.m[1] / 2)
        F.h += 0.004 * (1 - glatt(0.030, 0.034, r))
        dunkel(F, np.exp(-((r - 0.035) / 0.002) ** 2), 0.6)
        bolzen(F, r, 0.013)
        kratzer(F, 14, 22, beulen=4)
        for sx in (-1, 1):
            bolzen(F, np.hypot(X - sx * 0.105, F.y - F.m[1] / 2), 0.0075)
        schmutz(F, 0.05 + 0 * X, s=23)
    lamellen("knie", S, tb, st, 8, 0.28, 0.150, malen, spiegeln=True, dichte=0.9)


def eisenschuh():
    def malen(F, w, y):
        eisen(F, F.y * 0 + 0.03, 531, 0.0, 0.0, 0.60)
        q = (y + 0.02) / 0.036
        ph = q - np.floor(q)
        vo = (y < 0.040) * (y > -0.125)
        F.h += vo * 0.0065 * (1 - ph)
        dunkel(F, vo * np.exp(-ph * 11), 0.75)
        F.farbe = misch(F.farbe, np.asarray(RAND), vo * np.exp(-(1 - ph) * 14) * 0.55)
        borte(F, y + 0.132, F.x, 0.008, 533)
        rand = np.minimum(w, TAU - w)
        niete(F, np.where(vo > 0, np.hypot((rand - 1.35) * 0.05, (ph - 0.6) * 0.036), 1), 0.0042, BRONZE)
        kratzer(F, 16, 23)
        sohle = 1 - glatt(0.80, 0.86, rand)
        leder(F, (0.036, 0.028, 0.021), sohle, 0.0004, 0.85, 0.4, 183)
        schmutz(F, 0.55 - 0.45 * glatt(0.6, 2.2, rand), s=23)
    schuh(malen, 0.011, 0.140)


# ---------------------------------------------------------------- Rumpf

def harnisch():
    """Schwerer, geschwärzter Kürass aus drei Gürteln mit Glockenzeichen auf der Brust."""
    S = FORM["rumpf"]
    zs, f = stufen((0.822, 0.022), (0.829, 0.074), (0.912, 0.060), (0.918, 0.040), (0.925, 0.063), (0.998, 0.050), (1.004, 0.036), (1.012, 0.050), (1.080, 0.040),
                   (1.15, 0.044), (1.22, 0.050), (1.30, 0.049), (1.37, 0.034), (1.420, 0.014))

    TA, TB = [0.822, 1.080, 1.20, 1.30, 1.420], [0.868, 1.115, 1.215, 1.30, 1.420]       # Taille sitzt höher: gemalte Höhe -> echte Höhe

    def auf(t, w):
        z = np.interp(RZ[0] + (RZ[1] - RZ[0]) * t, TB, TA)
        v = vorn(w)
        bauch = np.exp(-((z - 1.21) / 0.13) ** 2)
        return f(z) + 0.028 * bauch * v ** 2 - 0.012 * glatt(0.45, 0.2, v) * glatt(1.12, 1.24, z) - 0.010 * np.abs(np.sin(w)) ** 4 * glatt(1.18, 1.28, z)
    H = 1.420 - 0.822

    def malen(F):
        z = np.interp(0.868 + (1.420 - 0.868) * F.q, TB, TA)
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        ketten(F, None, KETTE, s=541)
        for k, (za, zb) in enumerate(((0.822, 0.915), (0.919, 1.001), (1.005, 1.085))):
            d = np.minimum(z - za, zb - z)
            eisen(F, d, 543 + k, 0.004, 0.0)
            borte(F, z - za - 0.012, X, 0.0090, 545 + k)
            q = ((X / 0.105 + 0.5 * (k % 2)) % 1 - 0.5) * 0.105
            bolzen(F, np.where(d > 0, np.hypot(q, z - za - 0.046), 1), 0.0070)
        v = vorn(w)
        arm = 1.408 - 0.130 * np.exp(-((np.abs(np.abs(X) - F.m[0] * 0.25)) / 0.080) ** 2)
        seite = np.abs(np.abs(F.u - 0.5) - 0.25) * F.m[0]
        d = np.minimum(np.minimum(z - 1.078, arm - z), seite)
        eisen(F, d, 549, 0.006, 0.012)
        # zwei quer aufgesetzte Bruststücke
        for k, ho in enumerate((1.180, 1.265)):
            e = np.minimum(np.minimum(ho + 0.035 * np.abs(X) / 0.2 * -1 + 0.018 - z, z - 1.078), seite)
            m = glatt(-F.px, F.px, e)
            F.h += 0.0042 * m
            dunkel(F, np.exp(-np.clip(-e, 0, 1) * 180) * (1 - m) * (d > 0), 0.75)
            F.farbe = misch(F.farbe, np.asarray(RAND), m * (1 - glatt(0, 0.003, ho - 0.175 * np.abs(X) + 0.018 - z)) * 0.6)
            q = ((X / 0.062) % 1 - 0.5) * 0.062
            niete(F, np.where((d > 0.02), np.hypot(q, (ho - 0.175 * np.abs(X) + 0.018 - z) - 0.013), 1), 0.0048, BRONZE)
        # Glockenzeichen aus Bronze auf der Brust
        fv = v > 0.45
        glockenzeichen(F, X, z, 0.0, 1.232, 0.215, BRONZE, 551)
        bolzen(F, np.where(fv, np.hypot(X, z - 1.318), 1), 0.011)
        bolzen(F, np.where(fv, np.hypot(X, z - 1.118), 1), 0.011)
        kratzer(F, 70, 24, beulen=20, maske=(d > 0.012) * 0.8)
        for z0 in (1.125, 1.195, 1.262):
            m = kante(z - z0, 0.0125, F.px) * (seite < 0.045)
            dunkel(F, (np.abs(z - z0) < 0.019) * (seite < 0.050) * (1 - m), 0.5)
            leder(F, LEDER, m, 0.0005, 0.55, 0.8, 553)
            F.h += 0.0040 * m
            for sg in (-1, 1):
                schnalle(F, X - sg * F.m[0] * 0.25 - sg * 0.014, z - z0, 0.012, 0.015, 0.003)
        schmutz(F, 0.12 - 2.0 * (z - 0.822), s=9)
    ts = tz(np.interp(zs, TA, TB), *RZ)
    rohr("harnisch", S, ts, 18, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


def guertel():
    """Breiter Kampfgurt mit gegossener Bronzescheibe und Kettenring."""
    S = FORM["rumpf"]
    g, z0 = 0.034, 1.088
    qs = np.array([0.0, 0.05, 0.95, 1.0])
    ws = np.linspace(0, TAU, 19)
    a = np.array([0.044, 0.068, 0.064, 0.040])
    P = np.array([S(tz(np.full(19, z0 - g + 2 * g * q), *RZ), ws, a[i] + 0.022 * vorn(ws) ** 2) for i, q in enumerate(qs)])
    b = 1.30
    v, f, uv = gitter(P, qs, np.linspace(0, 1, 19), b, 0.078, True, drehsinn(S, [0.3, 0.4]))

    def malen(F):
        X, y = F.x - b / 2, F.y - 0.039
        leder(F, LEDER, None, 0.0008, 0.55, 0.9, 561)
        F.h += 0.0025 * (1 - glatt(0.027, 0.029, np.abs(y)))
        naehte(F, np.abs(y) - 0.0315, X)
        q = ((X / 0.085) % 1 - 0.5) * 0.085
        e = np.where(np.abs(X) > 0.10, np.maximum(np.abs(q) - 0.021, np.abs(y) - 0.021), 1)      # gegossene Beschläge
        m = 1 - glatt(-F.px, F.px, e)
        dunkel(F, (1 - glatt(0, 0.008, e)) * (1 - m), 0.7)
        stahl(F, BRONZE, m, 0.6, 563)
        F.h += m * 0.004
        bolzen(F, np.where(m > 0, np.hypot(q, y), 1), 0.0095)
    teil("guertel", v, f, uv, koerpergewichte(v, "rumpf"), (b, 0.078), malen, dichte=0.95)

    # Scheibe vorne mit Glockenzeichen
    n = 14
    mit = S(np.array(float(tz(z0 + 0.002, *RZ))), np.array(math.pi), np.array(0.092))
    V = [mit + [0, -0.024, 0]]
    for r, t in ((0.030, -0.021), (0.052, -0.012), (0.060, 0.012)):
        V += [mit + [r * math.sin(TAU * k / n), t, r * math.cos(TAU * k / n)] for k in range(n)]
    U = lambda i: (0.06 + (V[i][0] - mit[0]) * 1.05, 0.06 + (V[i][2] - mit[2]) * 1.05)
    F_ = [[0, 1 + (k + 1) % n, 1 + k] for k in range(n)]
    for r in range(2):
        F_ += [[1 + r * n + k, 1 + r * n + (k + 1) % n, 1 + (r + 1) * n + (k + 1) % n, 1 + (r + 1) * n + k] for k in range(n)]
    V = np.array(V)
    nor = np.cross(V[F_[0][1]] - V[F_[0][0]], V[F_[0][2]] - V[F_[0][0]])
    if nor[1] > 0:
        F_ = [q[::-1] for q in F_]

    def scheibe(F):
        x, y = F.x - 0.06, F.y - 0.06
        r, a = np.hypot(x, y), np.arctan2(y, x)
        stahl(F, BRONZE, None, 0.6, 565)
        for r0 in (0.022, 0.056):
            k = np.exp(-((r - r0) / 0.0015) ** 2)
            F.h -= 0.003 * k
            dunkel(F, k, 0.7)
        glockenzeichen(F, x, -y, 0.0, -0.002, 0.072, EISEN, 566)
        kratzer(F, 8, 25, (0.008, 0.02))
    teil("scheibe", V, F_, [[U(i) for i in q] for q in F_], np.repeat(koerpergewichte(mit[None], "rumpf"), len(V), 0), (0.12, 0.12), scheibe, dichte=1.0)


def kloeppel():
    """Abgebrochener Glockenklöppel am Gürtel (rechte Hüfte)."""
    S = FORM["rumpf"]
    p, nrm, up = rahmen(S, 0.975, 2.45, 0.040)
    X = np.cross(up, nrm)
    n_s, n_w = 8, 8
    prof = [(0.000, 0.009), (-0.030, 0.009), (-0.090, 0.011), (-0.150, 0.014), (-0.172, 0.030), (-0.196, 0.034), (-0.222, 0.028), (-0.240, 0.012)]  # (Höhe ab Gurt, Radius)
    P = np.zeros((len(prof), n_w + 1, 3))
    for i, (y, r) in enumerate(prof):
        for j in range(n_w + 1):
            a = TAU * j / n_w
            P[i, j] = p + up * y + (nrm * math.cos(a) + X * math.sin(a)) * r
    b, h = 0.19, 0.26
    v, f, uv = gitter(P, np.linspace(0, 1, len(prof)), np.linspace(0, 1, n_w + 1), b, h, True, False)
    n0 = np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]])
    if np.dot(n0, v[f[0][0]] - p) < 0:
        f = [q[::-1] for q in f]
        uv = [q[::-1] for q in uv]

    def malen(F):
        y = -F.y
        stahl(F, EISEN, None, 0.55, 571)
        kugel = glatt(-0.148, -0.162, y)
        F.h += 0.0012 * np.sin(y * 260) * (1 - kugel)
        for y0 in (-0.020, -0.060, -0.100, -0.140):
            k = kante(y - y0, 0.0045, F.px)
            stahl(F, BRONZE, k, 0.45, 573)
            F.h += 0.0020 * k
        # Riss im Klöppel
        cr = np.exp(-((F.x - 0.10 - 0.05 * np.sin(y * 90)) / 0.0028) ** 2) * (y > -0.150) * (y < -0.020)
        dunkel(F, cr, 0.85)
        F.h -= 0.0028 * cr
        kratzer(F, 10, 31, (0.006, 0.02))
        schmutz(F, 0.15 - y * 1.2, s=33)
    teil("kloeppel", v, f, uv, np.repeat(koerpergewichte(p[None], "rumpf"), len(v), 0), (b, h), malen, dichte=1.1)


# ---------------------------------------------------------------- Arme

def armzeug():
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.014), (0.24, 0.024), (0.312, 0.020), (0.318, 0.040), (0.425, 0.038), (0.431, 0.016), (0.456, 0.016), (0.478, 0.016), (0.484, 0.042), (0.57, 0.045),
                   (0.66, 0.033), (0.705, 0.035), (0.762, 0.054))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        return f(x) + 0.005 * np.exp(-((w - math.pi) / 0.40) ** 2) * glatt(0.49, 0.53, x)

    def malen(F):
        x = 0.16 + 0.602 * F.q
        w = F.u * TAU
        ketten(F, None, KETTE, s=591)
        falten(F, 0.0022, (30, 9, 9), 593)
        d1 = np.minimum(x - 0.3155, 0.4275 - x)
        d2 = np.minimum(x - 0.4815, 0.763 - x)
        eisen(F, d1, 595)
        eisen(F, d2, 597)
        borte(F, x - 0.690, F.x, 0.0095, 599)
        borte(F, x - 0.512, F.x, 0.0085, 601)
        for k, w0 in enumerate((math.pi - 0.95, math.pi, math.pi + 0.95)):
            e = np.minimum(0.0135 - np.abs(w - w0) * 0.085, np.minimum(x - 0.527, 0.675 - x))
            m = glatt(-F.px, F.px, e)
            dunkel(F, (1 - glatt(0, 0.007, -e)) * (1 - m), 0.7)
            F.h += 0.0050 * m * glatt(0, 0.004, e)
            F.farbe = misch(F.farbe, np.asarray(RAND), m * (1 - glatt(0, 0.003, e)) * 0.6)
            for x0 in (0.538, 0.600, 0.664):
                niete(F, np.hypot((w - w0) * 0.085, x - x0), 0.0052, BRONZE)
        for u0 in (0.02, 0.27):
            n = np.exp(-((F.u - u0) * F.m[0] / 0.0013) ** 2) * ((d1 > 0) | (d2 > 0))
            F.h -= 0.0022 * n
            dunkel(F, n, 0.85)
        unten = (F.u > 0.02) * (F.u < 0.27)
        for x0 in (0.360, 0.555, 0.640):
            m = kante(x - x0, 0.0095, F.px) * unten
            leder(F, LEDER, m, 0.0005, 0.55, 0.8, 603)
            F.h += 0.0030 * m
            schnalle(F, F.x - F.m[0] * 0.15, x - x0, 0.0095, 0.012, 0.0025)
        kratzer(F, 36, 26, beulen=8, maske=((d1 > 0.008) | (d2 > 0.01)) * 0.8)
        schmutz(F, -0.15 + 0 * x, s=13)
    ts = ta(xs)
    rohr("armzeug", S, ts, 10, auf, 0.602, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.95)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def schultern():
    """Gewaltige Schulterkacheln mit aufgestelltem Brechrand und Bronzenieten."""
    S = FORM["arm"]
    m = math.pi - 0.05

    def kragen(P, ww):            # innere Kante als Stoßkragen hochgezogen
        q = np.clip(1 - np.abs(ww - m) / 1.3, 0, 1) ** 0.7
        P[0, :, 2] += 0.070 * q
        P[0, :, 0] -= 0.004
        return P
    st = [dict(von=0.330, bis=0.428, a0=0.052, a1=0.056, mitte=m, halb=1.45, k=dict(clavicle_l=0.02, upperarm_l=0.98)),
          dict(von=0.272, bis=0.380, a0=0.064, a1=0.074, mitte=m, halb=1.52, k=dict(clavicle_l=0.15, upperarm_l=0.85)),
          dict(von=0.212, bis=0.330, a0=0.076, a1=0.090, mitte=m, halb=1.60, wolb=0.014, k=dict(clavicle_l=0.35, upperarm_l=0.65)),
          dict(von=0.148, bis=0.276, a0=0.074, a1=0.104, mitte=m, halb=1.70, wolb=0.038, form=kragen, k=dict(clavicle_l=0.60, upperarm_l=0.40))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(F.m[1] * 0.96 - F.y, F.m[0] / 2 - np.abs(X) + 0.002)
        eisen(F, d, 611, 0.004, 0.0)
        borte(F, F.m[1] * 0.96 - F.y - 0.013, F.x, 0.0120, 613)
        q = ((X / 0.068) % 1 - 0.5) * 0.068
        bolzen(F, np.hypot(q, F.y - 0.100), 0.0072)
        grat(F, X, F.y < 0.090, 0.0055, 0.004)
        for sg in (-1, 1):
            grat(F, X - sg * (0.058 + 0.2 * F.y), F.y < 0.090, 0.0035, 0.0025)
        kratzer(F, 26, 27, beulen=7)
        dunkel(F, 1 - glatt(0.0, 0.030, F.y), 0.50)
    lamellen("schultern", S, ta, st, 10, 0.42, 0.132, malen, spiegeln=True, dichte=0.95, einzug=0.012)


def ellbogen():
    S = FORM["arm"]
    m = math.pi + 0.55
    st = [dict(von=0.388, bis=0.530, a0=0.042, a1=0.047, mitte=m, halb=1.65, wolb=0.026, einzug=0.004, k=dict(upperarm_l=0.82, lowerarm_l=0.18))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(np.minimum(F.y, F.m[1] - F.y) + 0.002, F.m[0] / 2 - np.abs(X) + 0.002)
        eisen(F, d, 621, 0.004, 0.0)
        borte(F, d - 0.010, X + F.y, 0.0075, 623)
        bolzen(F, np.hypot(X, F.y - F.m[1] / 2), 0.012)
        kratzer(F, 8, 28)
        for sx in (-1, 1):
            bolzen(F, np.hypot(X - sx * 0.090, F.y - F.m[1] / 2), 0.0065)
    lamellen("ellbogen", S, ta, st, 7, 0.25, 0.142, malen, spiegeln=True, dichte=0.8)


def handplatten():
    """Dicker Handschuh mit schweren Platten und Knöchelreihe."""
    handschuh((0.034, 0.027, 0.022), 0.0060)
    V, F_, U = [], [], []
    ys = np.linspace(-0.004, 0.118, 6)
    b, h = 0.130, 0.050
    for x0, x1, z in ((0.738, 0.790, 1.482), (0.782, 0.828, 1.479), (0.820, 0.872, 1.474)):
        P = np.zeros((3, 6, 3))
        for i, (x, dz) in enumerate(((x0, -0.006), ((x0 + x1) / 2, 0.005), (x1, -0.002))):
            eng = 1.0 - 0.14 * (1 - glatt(0.74, 0.80, x))
            for j, y in enumerate(ys):
                q = (y - 0.057) / 0.061
                P[i, j] = (x, 0.057 + (y - 0.057) * eng, z + dz - 0.026 * abs(q) ** 2.2 - 0.006 * (q < 0) * q * q)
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
        eisen(F, d, 631, 0.003, 0.006)
        for k in range(4):
            bolzen(F, np.hypot(F.x - b * (0.17 + 0.22 * k), F.y - 0.028), 0.0056)
        kratzer(F, 6, 29, (0.008, 0.02))
    teil("handplatten", V, F_, U, fest(len(V), hand_l=1.0), (b, h), malen, spiegeln=True, dichte=0.9)


# ---------------------------------------------------------------- Kragen und Kopf

def halskette():
    S = FORM["hals"]
    zs = [1.462, 1.50, 1.54, 1.575]
    f = reihe([1.46, 1.50, 1.54, 1.60], [0.036, 0.030, 0.024, 0.022])
    ts = tz(zs, 1.46, 1.68)
    rohr("halskette", S, ts, 12, lambda t, w: f(1.46 + 0.22 * t), 0.12, lambda F: ketten(F, None, KETTE, s=651), "kopf", umkehren=drehsinn(S, ts), dichte=0.6)


def kragen():
    """Glockenförmiger Eisenkragen über der Halskette."""
    S = FORM["hals"]
    zs = [1.432, 1.452, 1.492, 1.536, 1.576, 1.602]
    f = reihe([1.43, 1.46, 1.50, 1.55, 1.60, 1.61], [0.034, 0.028, 0.026, 0.034, 0.050, 0.055])
    ts = tz(zs, 1.46, 1.68)

    def auf(t, w):
        z = 1.46 + 0.22 * t
        return f(z) + 0.004 * np.sin(6 * w + 0.4) * glatt(1.50, 1.58, z)

    def malen(F):
        z = 1.432 + (1.602 - 1.432) * F.q
        X = (F.u - 0.5) * F.m[0]
        eisen(F, np.minimum(z - 1.432, 1.602 - z) * 3.0 + 0.008, 661, 0.004, 0.0)
        # zwei umlaufende Wulste
        for z0 in (1.470, 1.512, 1.548):
            g = np.exp(-((z - z0) / 0.0045) ** 2)
            F.h += 0.0036 * g
            F.farbe = misch(F.farbe, np.asarray(RAND), g * 0.45)
        m = kante(z - 1.586, 0.011, F.px)
        stahl(F, BRONZE, m, 0.45, 663)
        F.h += 0.0024 * m
        q = ((F.u * F.m[0]) / 0.050) % 1 - 0.5
        bolzen(F, np.where(z > 1.560, np.hypot(q * 0.050, z - 1.572), 1), 0.0048)
        kratzer(F, 12, 37)
        schmutz(F, 0.08 - 0.4 * (z - 1.432), s=39)
    rohr("kragen", S, ts, 16, auf, 0.17, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.95)


def henkerhaube():
    """Dunkle Wollhaube (Henkerkapuze) mit Flicken und Ruß."""
    def extra(F, s, d):
        q = np.maximum(np.abs(s - 0.52) / 0.34, np.abs(F.y - 0.170) / 0.075)
        m = 1 - glatt(0.95, 1.02, q)
        tuch(F, TUCH, m, 0.0034, 0.0005, 47, 0.4)
        F.h += 0.0018 * m
        naehte(F, (q - 0.90) * 0.085, s + F.y, 1.0, 0.012)
        schmutz(F, 0.22 - 0.5 * F.q, (0.036, 0.030, 0.025), 49)
    haube(WOLLE, (0.042, 0.036, 0.031), extra)


MW = 1.50           # halber Winkel der Maske


def maskenpunkt(z, u, tief=0.0):
    """u = -1..1 von Ohr zu Ohr. Stirn, Brauen, Nase, Wangen und Kinn als Relief."""
    z, u = np.broadcast_arrays(np.asarray(z, float), np.asarray(u, float))
    w = u * MW
    b = np.interp(z, [1.545, 1.575, 1.62, 1.67, 1.72, 1.77, 1.80], [0.046, 0.062, 0.078, 0.088, 0.090, 0.078, 0.060])
    v = np.interp(z, [1.545, 1.575, 1.62, 1.67, 1.72, 1.77, 1.80], [0.104, 0.118, 0.122, 0.122, 0.121, 0.104, 0.080])
    x = b * np.sin(w)
    y = -0.030 - v * np.clip(np.cos(w), 0, 1) ** 0.80
    nase = 0.034 * np.exp(-(x / 0.0135) ** 2) * np.interp(z, [1.618, 1.632, 1.645, 1.70, 1.722], [0, 0.75, 1, 0.42, 0.10])
    braue = 0.014 * np.exp(-((z - 1.716 - 0.10 * np.abs(x)) / 0.013) ** 2) * (np.abs(x) < 0.078)
    auge = -0.012 * np.exp(-((np.abs(x) - 0.036) / 0.023) ** 2 - ((z - 1.690) / 0.016) ** 2)
    wange = 0.008 * np.exp(-((np.abs(x) - 0.050) / 0.020) ** 2 - ((z - 1.650) / 0.022) ** 2)
    kinn = 0.014 * np.exp(-(x / 0.028) ** 2 - ((z - 1.572) / 0.020) ** 2)
    mund = 0.004 * np.exp(-(x / 0.032) ** 2 - ((z - 1.606) / 0.010) ** 2)
    return np.stack([x, y - nase - braue - auge - wange - kinn - mund + tief, z + 0 * x], -1)


def maske():
    """Geschmiedete Eisenmaske mit Glutaugen und Gitter über dem Mund."""
    us = np.array([-1.0, -0.72, -0.50, -0.34, -0.20, -0.085, 0, 0.085, 0.20, 0.34, 0.50, 0.72, 1.0])
    zs = np.array([1.540, 1.572, 1.606, 1.640, 1.668, 1.690, 1.716, 1.745, 1.780])
    P = np.array([maskenpunkt(z, us) for z in zs])
    P[0] += np.array([0, 0.030, 0.004])
    b, h = 0.30, 0.260
    v, f, uv = gitter(P, (zs - zs[0]) / (zs[-1] - zs[0]), (us + 1) / 2, b, h, False, False)
    i = 4 * 12 + 6
    if np.cross(v[f[i][1]] - v[f[i][0]], v[f[i][2]] - v[f[i][0]])[1] > 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        z = zs[0] + F.q * (zs[-1] - zs[0])
        w = (F.u * 2 - 1) * MW
        x = 0.088 * np.sin(w)
        ax = np.abs(x)
        stahl(F, EISEN, None, 0.55, 571)
        # Hammerschläge
        q = zellen(F.p, 62.0, 573)
        F.h += 0.0022 * glatt(0.0, 0.6, q)
        F.farbe *= (0.84 + 0.26 * glatt(0.0, 0.45, q))[..., None]
        # Ruß
        n = fbm(F.p, 28.0, 4, 575)
        F.farbe = misch(F.farbe, np.array([0.020, 0.017, 0.015]), glatt(0.15, 0.60, n) * 0.6)
        # Bronzeborte am Rand der Maske
        dv = np.minimum(z - zs[0], zs[-1] - z)
        du = (1 - np.abs(F.u * 2 - 1)) * 0.155
        d = np.minimum(dv, du)
        mb = 1 - glatt(0.014, 0.017, d)
        stahl(F, BRONZE, mb, 0.45, 577)
        F.h += 0.0032 * mb
        naehte(F, d - 0.019, x + z, 1.0, 0.013)
        q2 = ((z / 0.040) % 1 - 0.5) * 0.040
        bolzen(F, np.where((d > 0.003) & (d < 0.012) & (np.abs(F.u * 2 - 1) > 0.55), np.hypot(np.minimum(dv, 0.02) - 0.008, q2), 1), 0.0040)
        # Falten um die Augen
        F.h += 0.0030 * np.exp(-((z - 1.726 - 0.12 * ax) / 0.010) ** 2) * (ax < 0.080)
        # Augenschlitze, tief und dunkel, darin Glut
        au = np.maximum(np.abs(z - 1.6895 - 0.16 * (ax - 0.036)) - 0.0072 * np.sqrt(np.clip(1 - ((ax - 0.037) / 0.024) ** 2, 0, 1)) - 0.0004, np.abs(ax - 0.037) - 0.0235)
        m = 1 - glatt(-0.0008, 0.0008, au)
        F.farbe = misch(F.farbe, np.array([0.0015, 0.001, 0.001]), m)
        F.h -= 0.007 * m
        F.met *= 1 - m
        F.rau = F.rau + (1 - F.rau) * m
        gl = 1 - glatt(-0.0042, -0.0022, au)
        F.farbe = misch(F.farbe, np.array([0.95, 0.34, 0.05]), gl)
        F.rau = F.rau - 0.4 * gl
        # Mund: dunkle Öffnung mit Eisengitter
        mr = np.hypot(x / 0.036, (z - 1.604) / 0.021)
        mm = 1 - glatt(0.94, 1.02, mr)
        F.farbe = misch(F.farbe, np.array([0.002, 0.002, 0.002]), mm)
        F.h -= 0.006 * mm
        F.met *= 1 - mm
        bx_ = ((x + 0.036) / 0.012) % 1 - 0.5
        bar = (1 - glatt(0.26, 0.34, np.abs(bx_))) * glatt(1.04, 0.94, mr) * (mr < 1.02)
        stahl(F, EISEN, bar, 0.5, 579)
        F.h += 0.006 * bar
        # Narben und Kratzer
        kratzer(F, 16, 11, (0.010, 0.038))
        dunkel(F, glatt(0.65, 1.0, np.abs(F.u * 2 - 1)), 0.75)
        dunkel(F, glatt(1.750, 1.790, z), 0.65)
    teil("maske", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.45, zusatz={"lage": lambda u, q: maskenpunkt(zs[0] + q * (zs[-1] - zs[0]), u * 2 - 1)})


def _bezier(P, t):
    a, b, c, d = P
    return ((1 - t) ** 3) * a + 3 * ((1 - t) ** 2) * t * b + 3 * (1 - t) * t * t * c + t ** 3 * d


def hoerner():
    """Zwei große, geschwungene Hörner an der Henkerhaube, mit Eisenmanschette."""
    ns, nw = 18, 10
    pts = [(0.082, -0.015, 1.760), (0.218, 0.022, 1.786), (0.330, 0.020, 1.940), (0.262, -0.090, 2.125)]
    V, F_, U, G = [], [], [], []
    b, h = 0.31, 0.60
    for seite in (1, -1):
        P0 = [np.array([seite * x, y, z]) for x, y, z in pts]
        P = np.zeros((ns + 1, nw + 1, 3))
        for i in range(ns + 1):
            s = i / ns
            c = _bezier(P0, s)
            t = _bezier(P0, min(s + 0.01, 1.0)) - _bezier(P0, max(s - 0.01, 0.0))
            t = t / np.linalg.norm(t)
            n1 = np.cross(t, np.array([0.0, 1.0, 0.0]))
            n1 = n1 / np.linalg.norm(n1)
            n2 = np.cross(t, n1)
            r = 0.046 * (1 - s) ** 0.8 + 0.0045
            for j in range(nw + 1):
                a = TAU * j / nw
                P[i, j] = c + (n1 * math.cos(a) + n2 * math.sin(a)) * r
        v, f, uv = gitter(P, np.linspace(0, 1, ns + 1), np.linspace(0, 1, nw + 1), b, h, True, False)
        n0 = np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]])
        if np.dot(n0, v[f[0][0]] - _bezier(P0, 0.0)) < 0:
            f = [q[::-1] for q in f]
            uv = [q[::-1] for q in uv]
        o = len(V)
        V += list(v)
        F_ += [[i + o for i in q] for q in f]
        U += uv
        G += [None] * len(v)
    V = np.array(V)

    def malen(F):
        s = F.y / h
        a = F.x / b * TAU
        schraeg = a + 0.5 * s
        col = np.asarray((0.215, 0.190, 0.150), np.float32)
        n = fbm(F.p, 30.0, 4, 711)
        F.farbe = col * (0.70 + 0.46 * n)[..., None]
        rief = 0.5 + 0.5 * np.cos(schraeg * 7 + 0.4 * np.sin(F.y * 30))
        F.h += 0.0018 * rief * (1 - glatt(0.85, 1.0, s))
        F.farbe *= (0.82 + 0.24 * rief)[..., None]
        # Querwülste wie bei Rinderhörnern
        q = (s * 11.0) % 1.0
        F.h += 0.0032 * (1 - glatt(0.0, 0.45, q)) * glatt(0.05, 0.13, s)
        dunkel(F, np.exp(-q * 6) * glatt(0.06, 0.16, s) * 0.5, 0.45)
        # Spitze dunkel und glatt
        tip = glatt(0.72, 1.0, s)
        F.farbe = misch(F.farbe, np.array([0.030, 0.025, 0.021]), tip * 0.92)
        F.h *= 1 - 0.6 * tip
        # Eisenmanschette am Ansatz
        cap = 1 - glatt(0.050, 0.070, s)
        stahl(F, EISEN, cap, 0.45, 713)
        F.h += 0.0042 * cap
        for y0 in (0.014, 0.030):
            niete(F, np.where((s > 0.015) & (s < 0.055), np.hypot((F.x / b + 0.5 * (y0 > 0.02)) % 0.34 - 0.17, F.y - y0), 1), 0.0048, BRONZE)
        kratzer(F, 14, 41)
        schmutz(F, 0.20 * (1 - s), s=43)
    teil("hoerner", V, F_, U, fest(len(V), Head=1.0), (b, h), malen, dichte=1.0)


# ---------------------------------------------------------------- Rücken: Joch für die Glocke

def joch():
    """Eisernes Joch auf dem oberen Rücken, an dem die Glocke hängt."""
    nu, nv = 14, 5
    us = np.linspace(-1, 1, nu + 1)
    vs = np.linspace(0, 1, nv + 1)
    P = np.zeros((nv + 1, nu + 1, 3))
    for i, vv in enumerate(vs):
        z = 1.225 + 0.200 * vv
        for j, u in enumerate(us):
            x = 0.215 * u
            y = 0.252 - 0.075 * u * u + 0.014 * (2 * vv - 1) ** 2
            P[i, j] = (x, y, z)
    b, h = 0.46, 0.21
    v, f, uv = gitter(P, vs, (us + 1) / 2, b, h, False, False)
    n0 = np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]])
    if n0[1] < 0:
        f = [q[::-1] for q in f]
        uv = [q[::-1] for q in uv]

    def malen(F):
        X = (F.u - 0.5) * b
        d = np.minimum(np.minimum(F.x, b - F.x), np.minimum(F.y, h - F.y)) + 0.002
        eisen(F, d, 721, 0.005, 0.012)
        borte(F, d - 0.014, F.x + F.y, 0.0105, 723)
        # Verstärkung in der Mitte
        r = np.hypot(X, F.y - h / 2)
        F.h += 0.006 * (1 - glatt(0.058, 0.068, r))
        dunkel(F, np.exp(-((r - 0.070) / 0.004) ** 2), 0.6)
        bolzen(F, r, 0.022)
        for sx in (-1, 1):
            bolzen(F, np.hypot(X - sx * 0.140, F.y - h / 2), 0.011)
        q = ((F.x / 0.060) % 1 - 0.5) * 0.060
        bolzen(F, np.where((F.y > 0.020) & (F.y < 0.055), np.hypot(q, F.y - 0.036), 1), 0.0068)
        kratzer(F, 18, 45, beulen=6)
        schmutz(F, 0.10 - F.y * 0.4, s=47)
    teil("joch", v, f, uv, fest(len(v), spine_03=1.0), (b, h), malen, dichte=1.05)

    # Hängering
    nm, nt = 18, 8
    Rm, rm = 0.060, 0.012
    P = np.zeros((nm + 1, nt + 1, 3))
    for i in range(nm + 1):
        a = TAU * i / nm
        for j in range(nt + 1):
            b_ = TAU * j / nt
            rr = Rm + rm * math.cos(b_)
            P[i, j] = (rr * math.sin(a), 0.292 + rm * math.sin(b_), 1.300 + rr * math.cos(a))
    b, h = 0.42, 0.08
    v, f, uv = gitter(P, np.linspace(0, 1, nm + 1), np.linspace(0, 1, nt + 1), b, h, True, False)
    n0 = np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]])
    c0 = _bezier([np.array([0, 0.292, 1.300 + Rm])] * 4, 0.0)
    if np.dot(n0, v[f[0][0]] - c0) < 0:
        f = [q[::-1] for q in f]
        uv = [q[::-1] for q in uv]

    def ringmalen(F):
        d = np.hypot(F.x - b / 2, F.y - h / 2)
        stahl(F, EISEN, None, 0.55, 731)
        q = zellen(F.p, 70.0, 733)
        F.h += 0.0016 * glatt(0.0, 0.6, q)
        F.farbe *= (0.84 + 0.26 * glatt(0.0, 0.45, q))[..., None]
        glatt_ = np.exp(-((d - 0.018) / 0.0045) ** 2)
        F.farbe = misch(F.farbe, np.asarray(RAND), glatt_ * 0.45)
        F.h *= 1 - 0.5 * glatt_
        kratzer(F, 10, 49)
        schmutz(F, 0.05 + 0 * d, s=51)
    teil("jochring", v, f, uv, fest(len(v), spine_03=1.0), (b, h), ringmalen, dichte=1.0)


# ---------------------------------------------------------------- Mantel und Stoff

def mantel():
    """Breiter Wollmantel über den Schultern mit Bronzeborte und Kettenschließe."""
    def malen(F, w, s):
        tuch(F, WOLLE, None, 0.0040, 0.0006, 591, 0.25)
        n = fbm(np.stack([np.sin(w) * 1.3, np.cos(w) * 1.3, s * 0.35], -1), 3.0, 3, 593)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0075 * k * glatt(0.05, 0.4, s)
        F.farbe *= (1 + 0.34 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 22, 595)
        m = kante(F.y - 0.034, 0.017, F.px)
        stahl(F, BRONZE, m, 0.45, 597)
        F.h += 0.0022 * m
        naehte(F, F.y - 0.054, F.x)
        schmutz(F, 0.02 + 0.25 * s, (0.040, 0.033, 0.028), 7)
        X = (F.u - 0.5) * 1.15
        for sx in (-1, 1):
            r = np.hypot(X - sx * 0.050, F.y - 0.215)
            niete(F, r, 0.020, BRONZE)
            niete(F, r, 0.0085, EISEN)
        for c, h0 in ((0.014, 0.215), (0.030, 0.209)):
            ke = np.abs(F.y - h0 + c * (1 - (X / 0.036) ** 2))
            m = (ke < 0.0032) * (np.abs(X) < 0.036) * (np.abs(((X / 0.0066) % 1) - 0.5) < 0.40)
            auftragen(F, m, np.full(F.u.shape + (3,), 0.22, np.float32) * np.array([1, 0.78, 0.42], np.float32), 0.003, 0.4, 0.9)
    ueberwurf(bemalung=malen, auf0=0.058, lang=1.16, name="mantel", ss=(0.02, 0.18, 0.36, 0.54, 0.72, 0.88, 1.0), nw=26,
              form=lambda s, w: 0.020 * s ** 2 + 0.006 * np.sin(11 * w) * s ** 2)


def rock():
    """Zerfetzte Henkerschürze um die Hüfte, Stoff für ClothSim."""
    masse = (1.70, 0.70)

    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0042, 0.0006, 601, 0.28)
        n = fbm(np.stack([(F.u - 0.5) * 11, t * 0.6, t * 0], -1), 1.0, 3, 603)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0085 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.34 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0026, 13, 605)
        # Bronzeborte am Saum
        d = F.y - 0.070
        m = kante(d, 0.022, F.px)
        stahl(F, BRONZE, m, 0.45, 607)
        F.h += 0.0024 * m
        naehte(F, F.y - 0.105, F.x)
        for u0 in (0.22, 0.40, 0.60, 0.80):
            naehte(F, (F.u - u0) * F.m[0], F.y, 1.0, 0.013)
        # geflickte Stelle
        q = np.maximum(np.abs(F.x - F.m[0] * 0.34) / 0.070, np.abs(F.y - 0.33) / 0.080)
        fl = 1 - glatt(0.98, 1.02, q)
        tuch(F, TUCH_DUNKEL, fl, 0.0032, 0.0006, 609, 0.4)
        F.h += 0.0018 * fl
        naehte(F, (q - 0.90) * 0.07, F.x + F.y, 1.0, 0.012)
        schmutz(F, 0.55 * glatt(0.40, 1.0, t) + 0.04, (0.036, 0.029, 0.024), 27)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.10, 611, 7.0)
        for x, y, r, s in ((0.55, 0.20, 0.020, 1), (1.10, 0.18, 0.024, 2), (0.85, 0.36, 0.014, 3)):
            loch(F, x, y, r, 613 + s)
    schoss(malen, z=0.955, auf=0.014, winkel=0.36, lang=0.66, weit=0.170, sp=10, ze=6, masse=masse, fein=(18, 10), dichte=0.72)


def umhang_lang():
    """Langer, schwerer Umhang mit Bronzeborte und großem Glockenzeichen."""
    def malen(F):
        t = 1 - F.q
        tuch(F, WOLLE, None, 0.0046, 0.0008, 621, 0.25)
        n = fbm(np.stack([(F.u - 0.5) * (6.5 - 1.8 * t), t * 0.5, t * 0], -1), 1.0, 3, 623)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0100 * k
        F.farbe *= (1 + 0.36 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0032, 10, 625)
        X = F.x - F.m[0] / 2
        for sx in (-0.17, 0.0, 0.17):
            F.h += 0.0025 * glatt(-0.0008, 0.0008, X - sx) * np.exp(-np.clip(X - sx, 0, 1) * 60)
            naehte(F, X - sx - 0.006, F.y, 1.0, 0.014)
        # Bronzeborte an den Seitenrändern
        d = np.minimum(F.x, F.m[0] - F.x)
        b = kante(d - 0.026, 0.014, F.px)
        stahl(F, BRONZE, b, 0.45, 627)
        F.h += 0.0024 * b
        naehte(F, d - 0.050, F.y, 1.0, 0.013)
        # Glockenzeichen auf dem Rücken
        glockenzeichen(F, X, F.y, 0.0, 0.42, 0.36, BRONZE, 629)
        schmutz(F, 0.50 * glatt(0.40, 1.0, t) + 0.05, (0.040, 0.032, 0.026), 25)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.15, 631, 6.5)
        saum(F, d + 0.008, 0.018, 633, 6)
        for x, y, r, s in ((0.20, 0.24, 0.020, 1), (0.58, 0.20, 0.026, 2), (0.42, 0.36, 0.013, 3), (0.66, 0.32, 0.016, 4)):
            loch(F, x, y, r, 641 + s)
    umhang(malen, 1.04, (0.250, 0.220), 0.040)


BAU = [("Beinzeug", beinzeug), ("Kniekacheln", knie), ("Eisenschuhe", eisenschuh), ("Harnisch", harnisch), ("Gürtel", guertel), ("Klöppel", kloeppel),
       ("Armzeug", armzeug), ("Ellbogen", ellbogen), ("Panzerhandschuhe", handplatten), ("Halskette", halskette), ("Kragen", kragen), ("Schulterkacheln", schultern),
       ("Mantel", mantel), ("Henkerhaube", henkerhaube), ("Maske", maske), ("Hörner", hoerner), ("Joch", joch), ("Rock", rock), ("Umhang", umhang_lang)]

start("glocke", BAU)
