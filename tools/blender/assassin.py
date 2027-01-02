"""Schattenmeuchler (Nahkämpfer mit zwei Dolchen) -> assets/models/assassin/

Verbrauchte, fast schwarze Lederrüstung, tief ins Gesicht gezogene Kapuze mit dunklem Tuch,
Stoffwickel an den Armen, zerrissener kurzer Mantelsaum und Fetzenumhang.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

LEDER = (0.012, 0.010, 0.009)
LEDER_HELL = (0.021, 0.018, 0.016)
TUCH = (0.009, 0.009, 0.011)
TUCH_HELL = (0.013, 0.013, 0.015)
TUCH_DUNKEL = (0.005, 0.005, 0.007)
BINDE = (0.020, 0.018, 0.016)
RIEMEN_D = (0.018, 0.013, 0.010)
HOSE_D = (0.014, 0.013, 0.013)
KOERPER.update(rumpf=0.018, arme=0.014, beine=0.010)


def beinzeug():
    """Dunkle Beinkleider, am Knie geflickt."""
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
            riemen(F, z - z0 - 0.012 * np.sin(w), F.x, 0.015, RIEMEN_D, 0.0035, 167)
            schnalle(F, F.x - F.m[0] * 0.40, z - z0 - 0.012 * np.sin(w), 0.010, 0.012, 0.0025, (0.13, 0.12, 0.10))
        # Lederne Knieschleife
        d = np.hypot((F.u - 0.5) * F.m[0] / 0.065, (z - 0.530) / 0.075) - 1
        m = 1 - glatt(-0.02, 0.02, d)
        leder(F, LEDER_HELL, m, 0.0006, 0.62, 0.9, 169)
        F.h += 0.0024 * m
        naehte(F, (d + 0.10) * 0.065, np.arctan2(z - 0.53, F.u - 0.5) * 0.065)
        schmutz(F, 0.25 - 2.2 * (z - 0.42), s=19)
    rohr("hose", S, ts, 11, auf, 0.575, malen, "bein", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.85)


def stiefelwerk():
    """Weiche dunkle Lederstiefel mit Schnallengurten."""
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
            riemen(F, z - z0 + 0.006 * np.sin(F.u * TAU), F.x, 0.0085, RIEMEN_D, 0.0042, 177)
            schnalle(F, F.x - F.m[0] * 0.27, z - z0 + 0.006, 0.0095, 0.0105, 0.0024, (0.13, 0.12, 0.10))
        naehte(F, z - 0.460, F.x)
        naehte(F, F.x - F.m[0] * 0.03, F.y)
        schmutz(F, 0.42 - 2.6 * (z - 0.065), s=21)
    rohr("stiefel", S, ts, 11, auf, 0.405, malen, "bein", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.95)
    schuh()


def kopf_finster():
    """Kopf im Schatten der Kapuze: dunkle Haut, fast schwarze Augen."""
    v, f, uv, fu, w = M["spar_v"].astype(float), M["spar_f"], M["spar_uv"], M["spar_fu"], M["spar_w"].astype(float)
    ok = [i for i, q in enumerate(f) if v[q][:, 2].max() > 1.625 and v[q][:, 1].min() < -0.035 and w[q][:, IDX["Head"]].min() > 0.5 and abs(v[q][:, 0]).min() < 0.075]
    V, F_, U, W_ = netzstueck(ok, v, f, uv, fu, w)
    alle = np.array([u for q in U for u in q])
    lo, hi = alle.min(0) - 0.004, alle.max(0) + 0.004
    masse = ((hi - lo)[0] * 1.0, (hi - lo)[1] * 1.0)
    U = [[(u[0] - lo[0], u[1] - lo[1]) for u in q] for q in U]

    def malen(F):
        haut = bild_lesen("assassine_haut.jpg")
        c = abtasten(haut, lo[0] + F.x, lo[1] + F.y)
        g = c.mean(-1, keepdims=True)
        F.farbe = ((c * 0.6 + g * 0.4) * np.array([0.085, 0.072, 0.066])).astype(np.float32)
        F.h = 0.0011 * (gauss1(gauss1(g[..., 0], 1, 0, False), 1, 1, False) - g[..., 0].mean()) * 3
        n = fbm(F.p, 90.0, 4, 3)
        for au in AUGENFELD:
            d = np.hypot((F.x + lo[0] - au[0]) / 0.040, (F.y + lo[1] - au[1]) / 0.034)
            dunkel(F, (1 - glatt(0.35, 1.5, d + 0.35 * n)), 0.90)
        F.farbe *= (1 + 0.18 * n)[..., None]
        F.rau[:] = 0.58 + 0.1 * n
    AUGENFELD.clear()
    for s in (1, -1):
        m = np.array([s * 0.033, -0.118, 1.688])
        i = np.argsort(((v[f].mean(1) - m) ** 2).sum(1))[:6]
        AUGENFELD.append(uv[fu[i]].reshape(-1, 2).mean(0))
    teil("kopf", V, F_, U, fertig(W_), masse, malen, dichte=0.50)
    v, f, uv, fu = M["auge_v"].astype(float), M["auge_f"], M["auge_uv"], M["auge_fu"]
    m = np.array([v[v[:, 0] > 0].mean(0), v[v[:, 0] < 0].mean(0)])
    ok = [i for i, q in enumerate(f) if v[q][:, 0].mean() > 0 and v[q][:, 1].mean() < m[0][1] - 0.002]
    V, F_, U, _ = netzstueck(ok, v, f, uv, fu, None)
    a = np.array([u for q in U for u in q])
    lo2, hi2 = a.min(0) - 0.01, a.max(0) + 0.01
    U = [[tuple((np.array(u) - lo2) * 0.05) for u in q] for q in U]

    def augen(F):
        F.farbe = abtasten(bild_lesen("assassine_auge.jpg"), lo2[0] + F.x / 0.05, lo2[1] + F.y / 0.05).astype(np.float32) * 0.05
        F.rau[:] = 0.12
    teil("auge", V, F_, U, fest(len(V), Head=1.0), tuple((hi2 - lo2) * 0.05), augen, spiegeln=True, dichte=0.9)


def fleck(F, x, y, b, h, farbe=TUCH_DUNKEL, s=0):
    """Aufgenähter Lederfleck mit umlaufender Naht."""
    q = np.maximum(np.abs(F.x - x) / b, np.abs(F.y - y) / h)
    m = 1 - glatt(0.95, 1.02, q + 0.05 * fbm(F.p, 55, 2, s))
    leder(F, farbe, m, 0.0005, 0.68, 0.85, s)
    F.h += 0.0016 * m
    naehte(F, (q - 0.90) * min(b, h), F.x + F.y, 1.0, 0.011)
    return m


def maske():
    """Dunkles Tuch bis über die Nase, wirft das Gesicht in Schwärze."""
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
        # gewickelte Bahnen, quer mit leichter Neigung
        q = F.y + 0.010 * np.sin(F.u * TAU) + 0.004 * fbm(F.p, 14, 3, 5)
        for y0, st in ((0.048, 1), (0.079, 1), (0.110, 1), (0.142, 0.7), (0.172, 0.7)):
            d = q - y0
            F.h += 0.0032 * st * glatt(0.0, 0.0015, d) * np.exp(-np.clip(d, 0, 1) * 55)
            dunkel(F, np.exp(-np.abs(d - 0.0) * 260) * (d < 0.001), 0.6)
        falten(F, 0.0032, (13, 13, 46), 21)
        # das Tuch liegt im Schatten des Gesichts: vorn fast schwarz
        schatten = vorn(F.u * TAU)
        F.farbe = misch(F.farbe, np.asarray(TUCH_DUNKEL), 0.72 * schatten)
        F.farbe = misch(F.farbe, np.asarray(TUCH), (1 - glatt(0.15, 0.27, np.minimum(F.u, 1 - F.u))) * 0.8)
        schmutz(F, 0.25 - F.q * 0.5, (0.06, 0.05, 0.042), 3)
    rohr("maske", H, ts, 14, auf, 0.215, malen, "kopf", umkehren=drehsinn(S, ts), dichte=1.1)


def wams():
    """Enges schwarzes Lederwams mit Rissen, Nähten und Riemen."""
    S = FORM["rumpf"]
    ts = tz([0.825, 0.90, 0.965, 1.03, 1.10, 1.18, 1.26, 1.34, 1.42], *RZ)

    def malen(F):
        z = 0.825 + (1.42 - 0.825) * F.q
        X = (F.u - 0.5) * F.m[0]
        leder(F, LEDER, None, 0.0006, 0.66, 0.7, 71)
        falten(F, 0.0022, (10, 10, 26), 73)
        # Steppbahnen am Rumpf
        q = np.abs(((X + 0.02 * np.sin(z * 6)) / 0.052) % 1 - 0.5) * 0.052
        F.h -= 0.0036 * (1 - glatt(0.0, 0.009, 0.026 - q))
        dunkel(F, 1 - glatt(0.0, 0.004, 0.026 - q), 0.45)
        naehte(F, 0.026 - q - 0.0025, F.y)
        # Risse: darunter kommt die dunkle Weste zum Vorschein
        rmin = np.full_like(F.h, 9.0)
        for cx, cz, rx, rz in ((-0.085, 1.29, 0.060, 0.040), (0.12, 1.21, 0.045, 0.065), (0.015, 1.07, 0.070, 0.026), (-0.13, 1.04, 0.038, 0.034)):
            rmin = np.minimum(rmin, np.hypot((X - cx) / rx, (z - cz) / rz) + 0.45 * fbm(F.p, 42, 3, 77))
        mr = 1 - glatt(0.80, 1.00, rmin)
        tuch(F, TUCH_DUNKEL, mr, 0.0030, 0.0005, 79, 0.4)
        F.h -= 0.0022 * mr
        dunkel(F, glatt(0.95, 1.02, rmin) * (1 - glatt(1.06, 1.18, rmin)), 0.65)
        # Schnürung vorne
        sp = kante(X, 0.009, F.px)
        dunkel(F, sp, 0.8)
        F.h -= 0.003 * sp
        for sx in (-1, 1):
            b = kante(X - sx * 0.020, 0.010, F.px)
            leder(F, LEDER_HELL, b, 0.0005, 0.55, 0.8, 75)
            F.h += 0.0018 * b
            naehte(F, X - sx * 0.029, F.y)
            yy = (F.y / 0.030) % 1 - 0.5
            niete(F, np.hypot(X - sx * 0.020, yy * 0.030), 0.0032, (0.17, 0.15, 0.11))
        ph = (F.y / 0.030) % 1
        for sg in (-1, 1):
            d = X - sg * (ph - 0.5) * 0.040
            m = kante(d, 0.0022, F.px) * (np.abs(X) < 0.021) * (z > 0.87) * (z < 1.34)
            auftragen(F, m, np.full(F.u.shape + (3,), 1, np.float32) * np.array([0.085, 0.075, 0.060], np.float32), 0.0035, 0.8, 0.0)
        # Schräger Brustgurt und Gegengurt
        for a, z0, b, sd in ((1, 1.235, 0.020, 81), (-1, 1.225, 0.012, 83)):
            d = (z - (z0 + a * 0.155 * np.sin(F.u * TAU - math.pi) * -1)) * 0.80
            riemen(F, d, X, b, RIEMEN_D, 0.004, sd, True, 0.03 if a < 0 else 0)
        # Flicken an der Flanke
        fleck(F, F.m[0] * 0.28, 1.14, 0.038, 0.048, TUCH_HELL, 85)
        fleck(F, F.m[0] * 0.72, 1.01, 0.034, 0.040, LEDER_HELL, 87)
        # ausgefranster Saum unten
        naehte(F, F.y - 0.014, X)
        schmutz(F, 0.25 - 3.0 * (z - 0.825), s=9)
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
        leder(F, RIEMEN_D, None, 0.0006, 0.52, 0.9, 91)
        naehte(F, np.abs(y) - 0.024, X)
        d = np.abs(np.abs(y) - 0.027)
        F.farbe = misch(F.farbe, np.array(RIEMEN_D) * 2.2 + 0.02, (1 - glatt(0.0, 0.006, d)) * 0.4)
        q = ((X / 0.055) % 1 - 0.5) * 0.055
        niete(F, np.where(np.abs(X) > 0.09, np.hypot(q, y), 1), 0.0058, (0.17, 0.15, 0.11))
        for xx in (0.050, 0.074):
            lo = 1 - glatt(0.002, 0.0034, np.hypot(X - xx, y))
            dunkel(F, lo, 0.9)
            F.h -= 0.002 * lo
        schnalle(F, X, y, 0.023, 0.025, 0.0040, (0.15, 0.14, 0.125))
        schmutz(F, 0.10 + 0.6 * np.abs(y), s=19)
    rohr("guertel", S, ts, 18, auf, 0.060, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


def taschen():
    """Zwei schmale dolchbestückte Gürteltaschen und eine leere Scheide."""
    S = FORM["rumpf"]
    st, gw, masse = [], [], None
    for w, z, k in ((1.20, 0.955, 1.0), (-1.35, 0.950, 0.85)):
        p, n, up = rahmen(S, z, w, 0.012)
        X = np.cross(up, n)
        v, f, uv, m = quader(p, X, up, n, 0.070, 0.092, 0.030, 0.86)
        if k != 1.0:
            v = [p + (q - p) * k for q in v]
        st.append((v, f, uv))
        gw.append(koerpergewichte(p[None], "rumpf")[0])
        masse = m

    def malen(F):
        x, y = F.x - F.m[0] / 2, F.y - F.m[1] / 2
        leder(F, (0.052, 0.036, 0.026), None, 0.0006, 0.62, 0.9, 101)
        d = np.maximum(np.abs(x) - 0.030, np.abs(y) - 0.042)
        naehte(F, d + 0.004, x + y)
        F.farbe = misch(F.farbe, np.array([0.11, 0.08, 0.055]), (1 - glatt(0.0, 0.004, np.abs(d))) * 0.5)
        ky = y - (0.002 + 0.35 * np.abs(x))
        dunkel(F, np.exp(-np.clip(-ky, 0, 1) * 160) * (ky < 0), 0.75)
        F.h += 0.0030 * glatt(-0.001, 0.001, ky)
        naehte(F, ky - 0.006, x)
        riemen(F, x, y, 0.0085, LEDER, 0.003, 103)
        schnalle(F, x, y + 0.012, 0.011, 0.008, 0.0022, (0.15, 0.14, 0.125))
        schmutz(F, -0.1 - y * 4, s=11)
    sammle("taschen", st, masse, malen, gw, 0.8)


def aermel():
    """Stoffwickel am Unterarm, Leder am Oberarm, Riemen darum."""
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
        # Lederne Schulterkappe über dem Oberarm
        mk = glatt(0.30, 0.24, x)
        leder(F, LEDER, mk, 0.0006, 0.62, 0.75, 123)
        F.h += 0.0040 * mk
        naehte(F, x - 0.305, F.x, mk)
        # gewickelte Stoffbahnen am Unterarm (sichtbare Binde)
        mw = glatt(0.335, 0.35, x)
        F.farbe = misch(F.farbe, np.asarray(BINDE), mw * 0.75)
        qq = (x + 0.014 * np.sin(w + 0.6)) / 0.027
        ph = qq - np.floor(qq)
        F.h += mw * 0.0034 * (1 - ph * 0.72) * (ph > 0.07)
        dunkel(F, mw * np.exp(-ph * 12) * (ph < 0.26), 0.55)
        # Lederriemen um den Oberarm
        for x0 in (0.300, 0.332):
            riemen(F, x - x0, F.x, 0.0085, RIEMEN_D, 0.0032, 127)
            schnalle(F, F.x - F.m[0] * 0.62, F.y - (0.300 - 0.16), 0.009, 0.010, 0.0022, (0.15, 0.14, 0.125))
            schnalle(F, F.x - F.m[0] * 0.62, F.y - (0.332 - 0.16), 0.009, 0.010, 0.0022, (0.15, 0.14, 0.125))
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
        leder(F, LEDER, None, 0.0006, 0.58, 0.9, 131)
        falten(F, 0.0012, 18, 133)
        # zwei schmale Eisenleisten außen, abgenutzt und schmutzig
        for k, w0 in enumerate((math.pi - 0.85, math.pi + 0.85)):
            d = np.maximum(np.abs(w - w0) * 0.046 - 0.013, np.maximum(0.512 - x, x - 0.722))
            m = 1 - glatt(-F.px, F.px, d)
            dunkel(F, (1 - glatt(0, 0.007, d)) * (1 - m), 0.75)
            stahl(F, (0.125, 0.12, 0.115), m, 0.9, 135 + k)
            F.h += m * 0.0036 * glatt(0.0, 0.0035, -d)
            F.farbe = misch(F.farbe, np.array([0.30, 0.29, 0.27]), m * (1 - glatt(0.0, 0.003, -d)) * 0.4)
            for x0 in (0.523, 0.710):
                niete(F, np.hypot((w - w0) * 0.046, x - x0), 0.0034, (0.19, 0.17, 0.12))
        for x0 in (0.548, 0.615, 0.682):
            riemen(F, x - x0, F.x, 0.0075, RIEMEN_D, 0.0038, 141)
            schnalle(F, F.x - F.m[0] * 0.18, x - x0, 0.0085, 0.0095, 0.0022, (0.15, 0.14, 0.125))
        for x0 in (0.4985, 0.7465):
            naehte(F, x - x0, F.x)
        schmutz(F, -0.12 + 0 * x, s=15)
    rohr("armschiene", S, ts, 10, auf, 0.26, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.15)


def schulter():
    """Zerfetzter Lederschulterling auf der linken Schulter."""
    S = FORM["arm"]
    m = math.pi - 0.10
    st = [dict(von=0.262, bis=0.360, a0=0.030, a1=0.034, mitte=m, halb=1.45, k=dict(clavicle_l=0.10, upperarm_l=0.90)),
          dict(von=0.185, bis=0.292, a0=0.034, a1=0.046, mitte=m, halb=1.70, wolb=0.020, k=dict(clavicle_l=0.52, upperarm_l=0.48))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(F.m[1] * 0.96 - F.y, F.m[0] / 2 - np.abs(X) + 0.002)
        leder(F, LEDER_HELL, d > 0, 0.0007, 0.66, 0.8, 391)
        F.h += 0.0038 * glatt(0.0, 0.003, d)
        naehte(F, d - 0.010, F.y)
        for sx in (-0.10, 0.10):
            niete(F, np.hypot(X - sx, F.y - 0.058), 0.0048, (0.19, 0.17, 0.12))
        kratzer(F, 16, 6, maske=(d > 0) * 1.0)
        dunkel(F, 1 - glatt(0.0, 0.022, F.y), 0.5)
        schmutz(F, -0.1 - F.y * 0.5, s=23)
    lamellen("schulter", S, ta, st, 8, 0.30, 0.105, malen, spiegeln=False, dichte=1.0)


def maentel():
    """Zerrissene Mantelschöße aus dunklem Tuch."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0038, 0.0006, 221, 0.4)
        n = fbm(np.stack([(F.u - 0.5) * 11, t * 0.6, t * 0], -1), 1.0, 3, 223)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0062 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0022, 14, 225)
        # Bahnen
        for u0 in (0.22, 0.50, 0.78):
            X = (F.u - u0) * F.m[0]
            F.h += 0.0018 * glatt(-0.0008, 0.0008, X) * np.exp(-np.clip(X, 0, 1) * 60)
            dunkel(F, np.exp(-np.abs(X) * 300) * (X < 0.001), 0.5)
            naehte(F, X - 0.006, F.y)
        # Lederbesatz an den Rändern
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.024, 0.026, d)
        leder(F, RIEMEN_D, b, 0.0005, 0.6, 0.9, 227)
        F.h += 0.0022 * b
        naehte(F, d - 0.021, F.y)
        naehte(F, d - 0.006, F.y)
        q = ((F.y / 0.06) % 1 - 0.5) * 0.06
        niete(F, np.where(F.y > 0.13, np.hypot(d - 0.014, q), 1), 0.0042, (0.17, 0.15, 0.11))
        schmutz(F, 0.44 * glatt(0.45, 1.0, t) + 0.02, (0.05, 0.045, 0.04), 27)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.16, 229, 8.0)
        for x, y, r, s in ((0.40, 0.17, 0.017, 1), (0.94, 0.15, 0.021, 2), (0.66, 0.30, 0.012, 3), (0.22, 0.33, 0.010, 4)):
            loch(F, x, y, r, 231 + s)
    schoss(malen, z=0.960, auf=0.007, winkel=0.48, lang=0.52, weit=0.130, masse=(1.38, 0.54))


def fetzenumhang():
    """Kurzer, zerfetzter Umhang, unten fast schwarz."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0040, 0.0006, 201, 0.45)
        n = fbm(np.stack([(F.u - 0.5) * (7.5 - 2.0 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0082 * k
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0028, 11, 205)
        X = F.x - F.m[0] / 2
        for sx in (-0.12, 0.12):
            naehte(F, X - sx, F.y)
        d = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.016, 0.020, d))
        naehte(F, d - 0.018, F.y)
        fleck(F, F.m[0] * 0.40, 0.30, 0.052, 0.062, TUCH_HELL, 207)
        schmutz(F, 0.46 * glatt(0.45, 1.0, t) + 0.04, (0.05, 0.045, 0.04), 25)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.17, 209, 7.5)
        saum(F, d + 0.010, 0.020, 211, 6)
        for x, y, r, s in ((0.20, 0.27, 0.020, 1), (0.52, 0.21, 0.026, 2), (0.35, 0.36, 0.012, 3), (0.66, 0.30, 0.015, 4)):
            loch(F, x, y, r, 213 + s)
    umhang(malen, 0.80, (0.195, 0.170), 0.012)


def kragen_dunkel():
    ueberwurf(farbe=TUCH, auf0=0.022, lang=0.92)


def kapuze_dunkel():
    haube(farbe=TUCH_HELL, rand=(0.045, 0.042, 0.040))


BAU = [("Hose", beinzeug), ("Stiefel", stiefelwerk), ("Wams", wams), ("Ärmel", aermel), ("Handschuhe", handschuh), ("Armschienen", armschiene), ("Gürtel", guertel),
       ("Taschen", taschen), ("Kopf und Augen", kopf_finster), ("Tuch vor dem Gesicht", maske), ("Überwurf", kragen_dunkel), ("Kapuze", kapuze_dunkel),
       ("Schulter", schulter), ("Mantelschöße", maentel), ("Umhang", fetzenumhang)]

start("assassin", BAU)
