"""Assassine (Spielermodell) -> assets/models/assassine/

Schwarzes Leder, Kapuze, Wurfmesser, zerschlissener Umhang. Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *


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


def maentel():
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
    schoss(malen)


BAU = [("Hose", hose), ("Stiefel", stiefel), ("Wams", wams), ("Ärmel", aermel), ("Handschuhe", handschuh), ("Armschienen", armschiene), ("Gürtel", guertel),
       ("Taschen", taschen), ("Wurfmesser", messer), ("Kopf und Augen", kopf), ("Tuch vor dem Gesicht", maske), ("Überwurf", ueberwurf), ("Kapuze", haube),
       ("Schulterplatten", schulterplatte), ("Mantelschöße", maentel), ("Umhang", umhang)]

start("assassine", BAU)
