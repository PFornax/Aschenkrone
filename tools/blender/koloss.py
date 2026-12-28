"""Koloss (Spielermodell) -> assets/models/koloss/

Wuchtige, fast schwarze Eisenrüstung mit Bronze, Topfhelm mit Kreuz, Fellkragen über schwerem Umhang.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *
from figur import _hash

EISEN = (0.129, 0.125, 0.125)
RAND = (0.27, 0.26, 0.25)
BRONZE = (0.222, 0.134, 0.062)
HELLBRONZE = (0.27, 0.175, 0.085)
WOLLE = (0.058, 0.048, 0.043)
FELL = (0.061, 0.043, 0.032)
KOERPER.update(rumpf=0.050, arme=0.040, beine=0.045)


def stufen(*paare):
    """Auftrag aus Stützpunkten (Lage, Auftrag)."""
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


def eisen(F, d, s=0, dick=0.005, wulst=0.010, rost=0.55):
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


def fell(F, x, y, s=0, farbe=FELL):
    """Zottiges Fell. y = Länge entlang des Haars, unten 0 (Spitzen)."""
    o = x * 0
    zug = 0.010 * rausch(np.stack([x * 24, y * 9, o + s], -1), 1.0, s)
    straehne = rausch(np.stack([(x + zug) * 130, y * 10, o], -1), 1.0, s + 1)
    haar = 0.6 * rausch(np.stack([(x + zug) * 420, y * 18, o], -1), 1.0, s + 2) + 0.5 * rausch(np.stack([(x + 1.6 * zug) * 800, y * 24, o], -1), 1.0, s + 4)
    grob = fbm(np.stack([x * 5, y * 9, o + s], -1), 1.0, 3, s + 3)
    k = 0.5 + 0.45 * straehne + 0.55 * haar
    c = np.asarray(farbe, np.float32) * np.clip(0.30 + 1.25 * k + 0.45 * grob, 0.12, 3)[..., None]
    grau = glatt(0.15, 0.75, straehne * 0.6 + grob * 0.7 + 0.2) * 0.45
    c = misch(c, np.array([0.115, 0.095, 0.078], np.float32), grau * np.clip(k, 0, 1))
    return auftragen(F, None, c, 0.0045 * straehne + 0.0022 * haar, 0.88, 0.0)


# ---------------------------------------------------------------- Beine

def beinzeug():
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.006), (0.83, 0.016), (0.802, 0.016), (0.796, 0.037), (0.69, 0.035), (0.596, 0.028), (0.590, 0.012), (0.532, 0.010),
                   (0.478, 0.012), (0.472, 0.030), (0.38, 0.034), (0.24, 0.028), (0.135, 0.023), (0.074, 0.040))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.010 * vorn(w) ** 6 * glatt(0.13, 0.23, z) * glatt(0.48, 0.44, z) - 0.010 * np.clip(-np.sin(w), 0, 1) * glatt(0.62, 0.80, z)

    def malen(F):
        z = 0.985 - 0.911 * F.q
        X = (F.u - 0.5) * F.m[0]
        leder(F, (0.034, 0.027, 0.023), None, 0.0006, 0.7, 0.5, 501)
        falten(F, 0.0040, (14, 14, 40), 503)
        ketten(F, glatt(0.62, 0.60, z) * glatt(0.46, 0.475, z), (0.095, 0.092, 0.088), s=505)
        d = np.minimum(0.7965 - z, z - 0.5925)
        d2 = np.minimum(0.4725 - z, z - 0.074)
        eisen(F, d, 509)
        eisen(F, d2, 511)
        # breite aufgenietete Mittelschiene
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
            leder(F, BRAUNLEDER, m, 0.0005, 0.55, 0.8, 517)
            F.h += 0.0032 * m
            schnalle(F, F.x - F.m[0] * 0.19, z - z0, 0.010, 0.013, 0.0027)
        kratzer(F, 46, 21, beulen=14, maske=((d > 0.01) | (d2 > 0.01)) * 0.8)
        schmutz(F, 0.45 - 2.4 * (z - 0.065), s=21)
    rohr("beinzeug", S, tb(zs), 12, auf, 0.911, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def knie():
    S = FORM["bein"]
    p = math.pi
    st = [dict(von=0.665, bis=0.580, a0=0.031, a1=0.040, mitte=p, halb=1.40, k=dict(thigh_l=0.88, calf_l=0.12)),
          dict(von=0.418, bis=0.498, a0=0.036, a1=0.042, mitte=p, halb=1.40, k=dict(thigh_l=0.12, calf_l=0.88)),
          dict(von=0.618, bis=0.452, a0=0.042, a1=0.043, mitte=p + 0.08, halb=1.65, wolb=0.030, einzug=0.004, k=dict(thigh_l=0.5, calf_l=0.5))]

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
        eisen(F, F.y * 0 + 0.03, 531, 0.0, 0.0, 0.65)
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
        leder(F, (0.040, 0.030, 0.022), sohle, 0.0004, 0.85, 0.4, 183)
        schmutz(F, 0.55 - 0.45 * glatt(0.6, 2.2, rand), s=23)
    schuh(malen, 0.011, 0.140)


# ---------------------------------------------------------------- Rumpf

def harnisch():
    """Fassförmiger Kürass aus drei Gürteln, darunter schwere Hüftreifen."""
    S = FORM["rumpf"]
    zs, f = stufen((0.822, 0.022), (0.829, 0.074), (0.912, 0.060), (0.918, 0.040), (0.925, 0.063), (0.998, 0.050), (1.004, 0.036), (1.012, 0.050), (1.080, 0.040),
                   (1.15, 0.044), (1.22, 0.050), (1.30, 0.049), (1.37, 0.034), (1.420, 0.014))

    def auf(t, w):
        z = np.interp(RZ[0] + (RZ[1] - RZ[0]) * t, TB, TA)
        v = vorn(w)
        bauch = np.exp(-((z - 1.21) / 0.13) ** 2)
        return f(z) + 0.028 * bauch * v ** 2 - 0.012 * glatt(0.45, 0.2, v) * glatt(1.12, 1.24, z) - 0.010 * np.abs(np.sin(w)) ** 4 * glatt(1.18, 1.28, z)
    H = 1.420 - 0.822
    TA, TB = [0.822, 1.080, 1.20, 1.30, 1.420], [0.868, 1.115, 1.215, 1.30, 1.420]       # Taille sitzt höher: gemalte Höhe -> echte Höhe

    def malen(F):
        z = np.interp(0.868 + (1.420 - 0.868) * F.q, TB, TA)
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        ketten(F, None, (0.095, 0.092, 0.088), s=541)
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
        # Mittelsteg mit Bronzekreuz auf der Brust
        fv = v > 0.5
        steg = np.minimum(0.026 - np.abs(X), np.minimum(1.375 - z, z - 1.09))
        quer = np.minimum(0.095 - np.abs(X), 0.022 - np.abs(z - 1.305))
        kr = np.where(fv, np.maximum(steg, quer), -1)
        m = glatt(-F.px, F.px, kr)
        dunkel(F, np.exp(-np.clip(-kr, 0, 1) * 150) * (1 - m) * fv, 0.7)
        stahl(F, BRONZE, m, 0.55, 551)
        F.h += 0.0060 * m * glatt(0, 0.003, kr)
        F.farbe = misch(F.farbe, np.asarray(HELLBRONZE), m * (1 - glatt(0, 0.003, kr)) * 0.6)
        rille = np.exp(-((kr - 0.007) / 0.0014) ** 2)
        F.h -= 0.002 * rille
        dunkel(F, rille, 0.6)
        bolzen(F, np.where(fv, np.hypot(X, z - 1.305), 1), 0.013)
        kratzer(F, 70, 24, beulen=20, maske=(d > 0.012) * 0.8)
        for z0 in (1.125, 1.195, 1.262):
            m = kante(z - z0, 0.0125, F.px) * (seite < 0.045)
            dunkel(F, (np.abs(z - z0) < 0.019) * (seite < 0.050) * (1 - m), 0.5)
            leder(F, BRAUNLEDER, m, 0.0005, 0.55, 0.8, 553)
            F.h += 0.0040 * m
            for sg in (-1, 1):
                schnalle(F, X - sg * F.m[0] * 0.25 - sg * 0.014, z - z0, 0.012, 0.015, 0.003)
        schmutz(F, 0.12 - 2.0 * (z - 0.822), s=9)
    ts = tz(np.interp(zs, TA, TB), *RZ)
    rohr("harnisch", S, ts, 18, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


def guertel():
    """Breiter Kampfgurt mit gegossener Bronzescheibe."""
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
        leder(F, (0.060, 0.037, 0.024), None, 0.0008, 0.55, 0.9, 561)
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

    # Scheibe vorne
    n = 12
    mit = S(np.array(float(tz(z0 + 0.002, *RZ))), np.array(math.pi), np.array(0.092))
    V = [mit + [0, -0.024, 0]]
    for r, t in ((0.030, -0.021), (0.050, -0.012), (0.056, 0.012)):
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
        for r0 in (0.021, 0.041):
            k = np.exp(-((r - r0) / 0.0015) ** 2)
            F.h -= 0.003 * k
            dunkel(F, k, 0.7)
        st = np.cos(a * 8) * (r > 0.022) * (r < 0.040)
        F.h += 0.002 * st
        F.farbe *= (1 + 0.35 * st)[..., None]
        k = 1 - glatt(0.018, 0.020, r)
        F.h += 0.005 * np.sqrt(np.clip(1 - (r / 0.021) ** 2, 0, 1))
        F.farbe = misch(F.farbe, np.asarray(HELLBRONZE), k * 0.5)
        kratzer(F, 8, 25, (0.008, 0.02))
    teil("scheibe", V, F_, [[U(i) for i in q] for q in F_], np.repeat(koerpergewichte(mit[None], "rumpf"), len(V), 0), (0.12, 0.12), scheibe, dichte=1.0)


def fellkragen():
    """Dicker Fellmantel: gemaltes Fell als Untergrund, darüber drei Lagen Zotteln mit durchbrochenem Rand."""
    def grund(F, w, s):
        fell(F, F.x, F.y, 571)
        dunkel(F, 0.35 + 0 * s, 0.6)
    ueberwurf(bemalung=grund, auf0=0.050, lang=0.92, name="fellgrund", ss=(0.02, 0.28, 0.55, 0.80, 1.0), nw=20, dichte=0.45,
              form=lambda s, w: 0.018 * np.sin(np.clip(s, 0, 1) * math.pi) - 0.010 * glatt(0.75, 1.0, s))
    ort = TEILE[-1]["zusatz"]["lage"]
    nw = 30
    V, F_, U = [], [], []
    b, h = 1.25, 0.135
    for lage, (s0, s1, weg) in enumerate(((0.00, 0.36, 0.020), (0.24, 0.62, 0.026), (0.48, 0.88, 0.026), (0.76, 1.20, 0.024))):
        us = np.linspace(0, 1, nw + 1) + 0.27 * lage
        P = []
        for q in (0.0, 0.5, 1.0):
            s = s0 + (s1 - s0) * q
            p = ort(us, np.full(nw + 1, 1 - min(s, 1.0)))
            if s > 1:
                p = p + (p - ort(us, np.full(nw + 1, 0.12))) * (s - 1) * 1.1
            r = p - np.array([0, 0.03, 1.33])
            r /= np.linalg.norm(r, axis=1, keepdims=True)
            wellig = 0.010 * np.sin(us * TAU * 7 + lage * 2) * q
            p = p + r * (0.004 + weg * math.sin(min(1.0, q * 1.25) * math.pi * 0.62) + wellig)[:, None]
            P.append(p)
        P = np.array(P)
        P[:, -1] = P[:, 0]
        v, f, uv = gitter(P, [1.0, 0.5, 0.0], np.linspace(0, 1, nw + 1), b, h, True, False)
        o = len(V)
        V += list(v)
        F_ += [[i + o for i in q] for q in f]
        U += uv

    def zotteln(F):
        fell(F, F.x, F.y, 573)
        o = F.x * 0
        # Strähnen laufen spitz zu: Büschel mit unterschiedlicher Länge
        a = 0.0
        for k, br in enumerate((0.036, 0.021, 0.009)):
            x = F.x / br + 0.8 * rausch(np.stack([F.x * 14, F.y * 7, o + k], -1), 1.0, 580 + k)
            i = np.floor(x)
            l = _hash(i.astype(np.int64), i.astype(np.int64) * 0 + k, i.astype(np.int64) * 0, 581)
            l = (l - l.min()) / max(1e-6, float(l.max() - l.min()))
            ende = (0.004, 0.014, 0.020)[k] + (0.034, 0.030, 0.034)[k] * l
            sp = np.abs(x - i - 0.5) * 2
            a = np.maximum(a, (F.y > ende + (0.050, 0.040, 0.024)[k] * sp ** 1.2) * 1.0)
        F.a *= a
        F.farbe *= (0.30 + 0.95 * glatt(0.125, 0.03, F.y))[..., None]
        F.farbe = misch(F.farbe, np.array([0.13, 0.105, 0.085]), glatt(0.060, 0.0, F.y) * 0.30)
    V = np.array(V)
    teil("fell", V, F_, U, koerpergewichte(V, "schulter", 10), (b, h), zotteln, dichte=1.0, fransen=True)


# ---------------------------------------------------------------- Arme

def armzeug():
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.014), (0.24, 0.022), (0.312, 0.018), (0.318, 0.036), (0.425, 0.034), (0.431, 0.016), (0.456, 0.016), (0.478, 0.016), (0.484, 0.038), (0.57, 0.041),
                   (0.66, 0.031), (0.705, 0.033), (0.762, 0.050))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        return f(x) + 0.005 * np.exp(-((w - math.pi) / 0.40) ** 2) * glatt(0.49, 0.53, x)

    def malen(F):
        x = 0.16 + 0.602 * F.q
        w = F.u * TAU
        ketten(F, None, (0.095, 0.092, 0.088), s=591)
        falten(F, 0.0022, (30, 9, 9), 593)
        d1 = np.minimum(x - 0.3155, 0.4275 - x)
        d2 = np.minimum(x - 0.4815, 0.763 - x)
        eisen(F, d1, 595)
        eisen(F, d2, 597)
        borte(F, x - 0.690, F.x, 0.0095, 599)
        borte(F, x - 0.512, F.x, 0.0085, 601)
        # drei dicke Längsschienen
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
            leder(F, BRAUNLEDER, m, 0.0005, 0.55, 0.8, 603)
            F.h += 0.0030 * m
            schnalle(F, F.x - F.m[0] * 0.15, x - x0, 0.0095, 0.012, 0.0025)
        kratzer(F, 36, 26, beulen=8, maske=((d1 > 0.008) | (d2 > 0.01)) * 0.8)
        schmutz(F, -0.15 + 0 * x, s=13)
    ts = ta(xs)
    rohr("armzeug", S, ts, 10, auf, 0.602, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.95)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def schultern():
    """Gewaltige Schulterkacheln mit aufgestelltem Brechrand."""
    S = FORM["arm"]
    m = math.pi - 0.05

    def kragen(P, ww):            # innere Kante als Stoßkragen hochgezogen
        q = np.clip(1 - np.abs(ww - m) / 1.3, 0, 1) ** 0.7
        P[0, :, 2] += 0.060 * q
        P[0, :, 0] -= 0.004
        return P
    st = [dict(von=0.330, bis=0.425, a0=0.048, a1=0.050, mitte=m, halb=1.45, k=dict(clavicle_l=0.02, upperarm_l=0.98)),
          dict(von=0.275, bis=0.378, a0=0.058, a1=0.066, mitte=m, halb=1.52, k=dict(clavicle_l=0.15, upperarm_l=0.85)),
          dict(von=0.215, bis=0.330, a0=0.068, a1=0.082, mitte=m, halb=1.60, wolb=0.012, k=dict(clavicle_l=0.35, upperarm_l=0.65)),
          dict(von=0.150, bis=0.278, a0=0.066, a1=0.096, mitte=m, halb=1.68, wolb=0.034, form=kragen, k=dict(clavicle_l=0.60, upperarm_l=0.40))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(F.m[1] * 0.96 - F.y, F.m[0] / 2 - np.abs(X) + 0.002)
        eisen(F, d, 611, 0.004, 0.0)
        borte(F, F.m[1] * 0.96 - F.y - 0.012, F.x, 0.0105, 613)
        q = ((X / 0.064) % 1 - 0.5) * 0.064
        bolzen(F, np.hypot(q, F.y - 0.094), 0.0068)
        grat(F, X, F.y < 0.084, 0.0055, 0.004)
        for sg in (-1, 1):
            grat(F, X - sg * (0.055 + 0.2 * F.y), F.y < 0.084, 0.0035, 0.0025)
        kratzer(F, 26, 27, beulen=7)
        dunkel(F, 1 - glatt(0.0, 0.028, F.y), 0.50)
    lamellen("schultern", S, ta, st, 9, 0.40, 0.130, malen, spiegeln=True, dichte=0.95, einzug=0.012)


def ellbogen():
    S = FORM["arm"]
    m = math.pi + 0.55
    st = [dict(von=0.388, bis=0.530, a0=0.040, a1=0.045, mitte=m, halb=1.65, wolb=0.026, einzug=0.004, k=dict(upperarm_l=0.82, lowerarm_l=0.18))]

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


# ---------------------------------------------------------------- Topfhelm

HZ = [1.532, 1.539, 1.613, 1.694, 1.699, 1.768, 1.806, 1.818, 1.822]
MZ = [1.520, 1.528, 1.610, 1.700, 1.706, 1.790, 1.838, 1.852, 1.856]      # Höhen, in denen gemalt wird
#      halbe Breite, vorne, hinten (Achse y = -0.028)
HP = [(0.080, 0.103, 0.090), (0.092, 0.117, 0.102), (0.095, 0.122, 0.108), (0.097, 0.122, 0.114), (0.101, 0.126, 0.118), (0.098, 0.120, 0.114), (0.087, 0.105, 0.100), (0.067, 0.082, 0.079), (0.005, 0.007, 0.007)]


def helmpunkt(z, w, auf=0.0):
    z, w = np.broadcast_arrays(np.asarray(z, float), np.asarray(w, float))
    b, v, h = (np.interp(z, HZ, [p[k] for p in HP]) for k in range(3))
    c, s = np.cos(w), np.sin(w)
    n = 2.35                                          # etwas kantiger als eine Ellipse
    r = (np.abs(s) ** n + np.abs(c) ** n) ** (-1 / n) * (1 + auf / 0.12)
    y = np.where(c > 0, h, v) * c * r
    y = y - 0.012 * np.exp(-((w - math.pi) / 0.22) ** 2) * glatt(1.850, 1.80, z)           # Kante in der Mitte
    zz = z - 0.022 * np.clip(-c, 0, 1) ** 3 * glatt(1.60, 1.52, z)                        # vorn tiefer
    return np.stack([b * s * r, -0.028 + y, zz], -1)


def helm():
    n = 20
    ws = np.linspace(0, TAU, n + 1)
    P = np.array([helmpunkt(z, ws) for z in HZ])
    b, h = 0.78, 0.44
    ys = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, 4], axis=0), axis=-1))]
    ys = ys / ys[-1]
    v, f, uv = gitter(P, ys, ws / TAU, b, h, True, False)
    if np.cross(v[f[50][1]] - v[f[50][0]], v[f[50][2]] - v[f[50][0]]) @ (v[f[50][0]] - [0, -0.028, 1.69]) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        X = F.x - b / 2
        z = np.interp(F.q, ys, MZ)
        eisen(F, F.y + 0.001, 641, 0.004, 0.011, 0.45)
        # obere Hälfte liegt über der unteren
        k = np.exp(-np.clip(1.703 - z, 0, 1) * 200) * (z < 1.703)
        dunkel(F, k, 0.8)
        q = ((X / 0.044) % 1 - 0.5) * 0.044
        for z0 in (1.722, 1.826):
            niete(F, np.where(np.abs(X) > 0.055, np.hypot(q, z - z0), 1), 0.0046, BRONZE)
        # Bronzekreuz: Steg und Querbalken, die Balkenenden laufen aus
        br = 0.0155 + 0.010 * glatt(0.05, 0.10, np.abs(z - 1.700))
        steg = np.minimum(br - np.abs(X), np.minimum(1.832 - z, z - 1.532))
        quer = np.minimum(0.0215 + 0.05 * np.clip(np.abs(X) - 0.08, 0, 1) - np.abs(z - 1.700), 0.150 - np.abs(X))
        kr = np.maximum(steg, quer)
        m = glatt(-F.px, F.px, kr)
        dunkel(F, np.exp(-np.clip(-kr, 0, 1) * 150) * (1 - m), 0.75)
        stahl(F, BRONZE, m, 0.5, 643)
        F.h += 0.0065 * m * glatt(0, 0.0035, kr)
        F.farbe = misch(F.farbe, np.asarray(HELLBRONZE), m * (1 - glatt(0, 0.0035, kr)) * 0.65)
        for z0 in (1.555, 1.600, 1.645, 1.755, 1.805):
            niete(F, np.hypot(X, z - z0), 0.0045, HELLBRONZE)
        for sg in (-1, 1):
            niete(F, np.hypot(X - sg * 0.138, z - 1.700), 0.0055, HELLBRONZE)
        grat(F, X, m, 0.004, 0.002)
        kratzer(F, 44, 30, beulen=12)
        # Sehschlitze im Querbalken, darunter Atemlöcher
        ax = np.abs(X)
        sl = np.maximum(np.abs(z - 1.7005) - 0.0062, np.maximum(0.0165 - ax, ax - 0.122))
        for i in range(4):
            for j in range(4):
                if i + j < 6:
                    r = np.hypot(ax - 0.042 - 0.020 * i - 0.010 * (j % 2), z - 1.655 + 0.019 * j)
                    sl = np.minimum(sl, r - 0.0046)
        m = 1 - glatt(-0.0010, 0.0010, sl)
        dunkel(F, (1 - glatt(0, 0.004, sl)) * (1 - m), 0.45)
        F.farbe = misch(F.farbe, np.array([0.0015, 0.0015, 0.0015]), m)
        F.h -= 0.010 * m
        F.rau = F.rau + (1 - F.rau) * m
        F.met *= 1 - m
        schmutz(F, -0.12 + 0 * X, s=27)
    teil("helm", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.15, zusatz={"lage": lambda u, q: helmpunkt(np.interp(q, ys, HZ), u * TAU)})


def halskette():
    S = FORM["hals"]
    zs = [1.462, 1.50, 1.54, 1.575]
    f = reihe([1.46, 1.50, 1.54, 1.60], [0.034, 0.028, 0.022, 0.020])
    ts = tz(zs, 1.46, 1.68)
    rohr("halskette", S, ts, 12, lambda t, w: f(1.46 + 0.22 * t), 0.12, lambda F: ketten(F, None, (0.095, 0.092, 0.088), s=651), "kopf", umkehren=drehsinn(S, ts), dichte=0.6)


# ---------------------------------------------------------------- Stoff

def dunkler_umhang():
    def malen(F):
        t = 1 - F.q
        tuch(F, WOLLE, None, 0.0052, 0.0008, 661, 0.22)
        n = fbm(np.stack([(F.u - 0.5) * (6.5 - 1.5 * t), t * 0.5, t * 0], -1), 1.0, 3, 663)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0100 * k
        F.farbe *= (1 + 0.36 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0032, 10, 665)
        X = F.x - F.m[0] / 2
        for sx in (-0.19, 0.0, 0.19):         # zusammengenähte Bahnen
            F.h += 0.0025 * glatt(-0.0008, 0.0008, X - sx) * np.exp(-np.clip(X - sx, 0, 1) * 60)
            naehte(F, X - sx - 0.006, F.y, 1.0, 0.014)
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.026, 0.028, d)
        leder(F, (0.050, 0.033, 0.023), b, 0.0006, 0.7, 0.8, 667)
        F.h += 0.0025 * b
        naehte(F, d - 0.023, F.y, 1.0, 0.012)
        schmutz(F, 0.52 * glatt(0.40, 1.0, t) + 0.05, (0.056, 0.042, 0.032), 25)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.115, 669, 6.0)
        for x, y, r, s in ((0.22, 0.22, 0.020, 1), (0.60, 0.19, 0.026, 2), (0.47, 0.33, 0.012, 3)):
            loch(F, x, y, r, 671 + s)
    umhang(malen, 0.96, (0.215, 0.175), 0.036)


def rock():
    def malen(F):
        t = 1 - F.q
        tuch(F, (0.064, 0.042, 0.032), None, 0.0052, 0.0008, 681, 0.20)
        n = fbm(np.stack([(F.u - 0.5) * 11, t * 0.6, t * 0], -1), 1.0, 3, 683)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0080 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.34 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0026, 13, 685)
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.030, 0.032, d)
        leder(F, (0.050, 0.033, 0.023), b, 0.0006, 0.65, 0.8, 687)
        F.h += 0.0025 * b
        naehte(F, d - 0.027, F.y, 1.0, 0.012)
        q = ((F.y / 0.055) % 1 - 0.5) * 0.055
        niete(F, np.where(F.y > 0.13, np.hypot(d - 0.015, q), 1), 0.0052, BRONZE)
        schmutz(F, 0.50 * glatt(0.35, 1.0, t) + 0.04, (0.056, 0.042, 0.032), 27)
        F.rau = np.clip(F.rau, 0.75, 1)
        saum(F, F.y, 0.090, 689, 7.0)
        for x, y, r, s in ((0.45, 0.16, 0.017, 1), (1.02, 0.14, 0.020, 2)):
            loch(F, x, y, r, 691 + s)
    schoss(malen, z=0.925, auf=0.004, winkel=0.34, lang=0.52, weit=0.130, masse=(1.50, 0.50))


BAU = [("Beinzeug", beinzeug), ("Kniekacheln", knie), ("Eisenschuhe", eisenschuh), ("Harnisch", harnisch), ("Gürtel", guertel), ("Armzeug", armzeug), ("Ellbogen", ellbogen),
       ("Panzerhandschuhe", handplatten), ("Halskette", halskette), ("Fellkragen", fellkragen), ("Schulterkacheln", schultern), ("Topfhelm", helm), ("Rock", rock),
       ("Umhang", dunkler_umhang)]

start("koloss", BAU)
