"""Hohler Soldat (Standard-Nahkämpfer) -> assets/models/hollow/

Zerlumpter Fußsoldat: verrosteter Eisenhut mit Nasenschutz, geflickter Wams mit Kettenresten,
Lederne Armschiene, Wickelgamaschen, zerfetzter Tabard und kurzer Umhang.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

EISEN = (0.108, 0.102, 0.096)
LEDER = (0.074, 0.046, 0.029)
TUCH = (0.066, 0.060, 0.050)
TUCH_HELL = (0.092, 0.083, 0.068)
TUCH_DUNKEL = (0.042, 0.036, 0.030)
BINDE = (0.100, 0.088, 0.070)
KETTE = (0.132, 0.110, 0.092)
ZIER = (0.215, 0.160, 0.080)
KOERPER.update(rumpf=0.024, arme=0.020, beine=0.016)


def stufen(*paare):
    """Auftrag aus Stützpunkten (Höhe, Auftrag); gleiche Höhe zweimal ergibt eine Kante."""
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


def fleck(F, x, y, b, h, farbe=TUCH_DUNKEL, s=0):
    """Aufgenähter Flicken mit umlaufender Naht."""
    q = np.maximum(np.abs(F.x - x) / b, np.abs(F.y - y) / h)
    m = 1 - glatt(0.95, 1.02, q + 0.05 * fbm(F.p, 55, 2, s))
    tuch(F, farbe, m, 0.0032, 0.0006, s, 0.4)
    F.h += 0.0014 * m
    naehte(F, (q - 0.90) * min(b, h), F.x + F.y, 1.0, 0.011)
    return m


# ---------------------------------------------------------------- Beine

def beinzeug():
    """Zerlumpte Hose, darunter Wickel bis zum Knöchel."""
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.005), (0.85, 0.011), (0.62, 0.010), (0.505, 0.012), (0.500, 0.007), (0.42, 0.008),
                   (0.30, 0.007), (0.17, 0.008), (0.082, 0.015))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.004 * glatt(0.493, 0.502, z) * glatt(0.515, 0.504, z)

    def malen(F):
        z = 0.985 - 0.903 * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        tuch(F, TUCH, None, 0.0034, 0.0005, 301, 0.3)
        falten(F, 0.0042, (14, 14, 40), 303)
        fleck(F, F.m[0] * 0.58, 0.70, 0.042, 0.052, TUCH_DUNKEL, 305)
        # aufgerissene Hosenkante über den Wickeln
        ris = glatt(-0.001, 0.001, 0.500 + 0.018 * np.sin(X * 95 + 0.8) + 0.012 * fbm(F.p, 40, 2, 7) - z)
        F.farbe = misch(F.farbe, np.array(TUCH_DUNKEL) * 0.7, ris * 0.7)
        # Beinwickel
        mw = glatt(0.503, 0.498, z)
        tuch(F, BINDE, mw, 0.0028, 0.0005, 307, 0.45)
        qq = (z + 0.026 * np.sin(w + 0.6) + 0.008 * np.sin(w * 2)) / 0.030
        ph = qq - np.floor(qq)
        F.h += mw * 0.0032 * (1 - ph * 0.75) * (ph > 0.06)
        dunkel(F, mw * np.exp(-ph * 13) * (ph < 0.28), 0.55)
        # Lederriemen um die Wickel
        for z0 in (0.400, 0.250, 0.135):
            riemen(F, z - z0 - 0.006 * np.sin(w), F.x, 0.0075, LEDER, 0.0032, 311)
            schnalle(F, F.x - F.m[0] * 0.24, z - z0 - 0.006 * np.sin(w), 0.008, 0.009, 0.0022, ZIER)
        schmutz(F, 0.16 - 2.0 * (z - 0.40), s=21)
    rohr("beinzeug", S, tb(zs), 11, auf, 0.903, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def schuhwerk():
    """Abgetretener Lederstiefel mit eiserner Kappe."""
    def malen(F, w, y):
        leder(F, LEDER, None, 0.0007, 0.62, 0.9, 331)
        falten(F, 0.0022, (15, 15, 30), 333)
        # geflickter Spann
        q = np.maximum(np.abs(F.x - 0.10) / 0.050, np.abs(y + 0.085) / 0.038)
        m = 1 - glatt(0.95, 1.02, q)
        leder(F, (0.056, 0.037, 0.024), m, 0.0005, 0.7, 0.9, 335)
        F.h += 0.0016 * m
        naehte(F, (q - 0.9) * 0.04, F.x + y, 1.0, 0.010)
        # eiserne Schuhkappe, verrostet
        v = glatt(-0.108, -0.122, y)
        stahl(F, EISEN, v, 0.9, 337)
        F.h += v * 0.0045
        g = np.exp(-((F.x - 0.10) / 0.0035) ** 2) * v
        F.h += 0.0020 * g
        F.farbe = misch(F.farbe, np.array([0.29, 0.28, 0.26]), g * 0.35)
        rand = np.exp(-((y + 0.108) / 0.004) ** 2) * v
        F.farbe = misch(F.farbe, np.array([0.30, 0.29, 0.27]), rand * 0.5)
        for xx in (0.065, 0.135):
            niete(F, np.hypot(F.x - xx, y + 0.128), 0.0042, ZIER)
        kratzer(F, 14, 3, maske=v)
        randw = np.minimum(w, TAU - w)
        sohle = 1 - glatt(0.80, 0.86, randw)
        leder(F, (0.050, 0.037, 0.027), sohle, 0.0004, 0.85, 0.4, 183)
        riemen(F, y + 0.030, F.x, 0.010, LEDER, 0.0040, 185)
        schnalle(F, F.x - F.m[0] * 0.36, y + 0.030, 0.010, 0.012, 0.0024, ZIER)
        schmutz(F, 0.36 - 0.42 * glatt(0.6, 2.2, randw), s=23)
    schuh(malen, 0.003, 0.128)


# ---------------------------------------------------------------- Rumpf

def wams():
    """Geflickter Steppwams, an den Schultern Leder, durch Risse Kettenhemd."""
    S = FORM["rumpf"]
    zs = [0.850, 0.90, 0.965, 1.03, 1.10, 1.18, 1.26, 1.34, 1.42, 1.445]
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpfauf(t, w) + 0.006 * glatt(1.39, 1.445, z)

    def malen(F):
        z = 0.850 + (1.445 - 0.850) * F.q
        X = (F.u - 0.5) * F.m[0]
        tuch(F, TUCH, None, 0.0036, 0.0005, 501, 0.3)
        falten(F, 0.0022, (10, 10, 26), 503)
        # Steppbahnen
        q = np.abs(((X + 0.015 * np.sin(z * 7)) / 0.058) % 1 - 0.5) * 0.058
        F.h -= 0.0034 * (1 - glatt(0.0, 0.010, 0.030 - q))
        dunkel(F, 1 - glatt(0.0, 0.004, 0.030 - q), 0.42)
        naehte(F, 0.030 - q - 0.003, F.y)
        # Risse: das Kettenhemd schaut durch
        rmin = np.full_like(F.h, 9.0)
        for cx, cz, rx, rz in ((-0.10, 1.30, 0.070, 0.050), (0.115, 1.235, 0.050, 0.075), (0.02, 1.10, 0.085, 0.030), (-0.14, 1.06, 0.045, 0.040)):
            rmin = np.minimum(rmin, np.hypot((X - cx) / rx, (z - cz) / rz) + 0.45 * fbm(F.p, 42, 3, 507))
        mk = 1 - glatt(0.82, 1.00, rmin)
        ketten(F, mk, KETTE, 0.0095, 0.9, 509)
        dunkel(F, glatt(0.95, 1.02, rmin) * (1 - glatt(1.06, 1.16, rmin)), 0.55)
        # Lederne Schulterpasse
        my = glatt(1.345, 1.365, z)
        leder(F, LEDER, my, 0.0006, 0.62, 0.9, 511)
        F.h += 0.0030 * my
        naehte(F, z - 1.352, F.y, my)
        qn = ((F.x / 0.050) % 1 - 0.5) * 0.050
        niete(F, np.where((z > 1.375) & (z < 1.425), np.hypot(qn, z - 1.398), 1), 0.0050, ZIER)
        # Schnürung vorne
        sp = kante(X, 0.008, F.px)
        dunkel(F, sp, 0.8)
        F.h -= 0.003 * sp
        for sx in (-1, 1):
            b = kante(X - sx * 0.019, 0.0095, F.px)
            leder(F, (0.050, 0.033, 0.022), b, 0.0005, 0.55, 0.8, 75)
            F.h += 0.0018 * b
            naehte(F, X - sx * 0.027, F.y)
            yy = (F.y / 0.032) % 1 - 0.5
            niete(F, np.hypot(X - sx * 0.018, yy * 0.032), 0.0030, (0.20, 0.16, 0.10))
        ph = (F.y / 0.032) % 1
        for sg in (-1, 1):
            d = X - sg * (ph - 0.5) * 0.038
            m = kante(d, 0.0022, F.px) * (np.abs(X) < 0.019) * (z > 0.88) * (z < 1.33)
            auftragen(F, m, np.full(F.u.shape + (3,), 1, np.float32) * np.array([0.10, 0.085, 0.062], np.float32), 0.0035, 0.8, 0.0)
        # schräger Brustriemen mit Tasche
        riemen(F, (z - (1.20 + 0.150 * np.sin(F.u * TAU - math.pi) * -1)) * 0.80, X, 0.020, LEDER, 0.004, 81)
        # ausgefranster Saum unten
        naehte(F, F.y - 0.012, X)
        schmutz(F, 0.28 - 3.0 * (z - 0.850), s=9)
    rohr("wams", S, ts, 18, auf, 0.595, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.92)


def guertel():
    """Breiter, abgewetzter Ledergurt mit Eisenschnalle."""
    S = FORM["rumpf"]
    g = 0.026
    ts = tz([0.982 - g, 0.985 - g, 0.982 + g - 0.003, 0.982 + g], *RZ)

    def auf(t, w):
        i = np.abs(t - tz(0.982, *RZ)) * (RZ[1] - RZ[0])
        return rumpfauf(t, w) + np.where(i > g - 0.0015, 0.004, 0.013)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        y = F.y - F.m[1] / 2
        leder(F, LEDER, None, 0.0006, 0.55, 0.9, 91)
        naehte(F, np.abs(y) - 0.022, X)
        d = np.abs(np.abs(y) - 0.025)
        F.farbe = misch(F.farbe, np.array(LEDER) * 2.2 + 0.02, (1 - glatt(0.0, 0.006, d)) * 0.4)
        q = ((X / 0.055) % 1 - 0.5) * 0.055
        niete(F, np.where(np.abs(X) > 0.09, np.hypot(q, y), 1), 0.0058, ZIER)
        for xx in (0.050, 0.074):
            lo = 1 - glatt(0.002, 0.0034, np.hypot(X - xx, y))
            dunkel(F, lo, 0.9)
            F.h -= 0.002 * lo
        schnalle(F, X, y, 0.024, 0.026, 0.0042, (0.20, 0.185, 0.16))
        schmutz(F, 0.10 + 0.6 * np.abs(y), s=19)
    rohr("guertel", S, ts, 18, auf, 0.060, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


def tasche():
    """Lederne Gürteltasche an der rechten Hüfte."""
    S = FORM["rumpf"]
    p, n, up = rahmen(S, 0.945, 1.15, 0.016)
    X = np.cross(up, n)
    v, f, uv, masse = quader(p, X, up, n, 0.095, 0.105, 0.036, 0.86)

    def malen(F):
        x, y = F.x - F.m[0] / 2, F.y - F.m[1] / 2
        leder(F, LEDER, None, 0.0006, 0.62, 0.9, 101)
        d = np.maximum(np.abs(x) - 0.044, np.abs(y) - 0.050)
        naehte(F, d + 0.004, x + y)
        F.farbe = misch(F.farbe, np.array(LEDER) * 2.0 + 0.02, (1 - glatt(0.0, 0.004, np.abs(d))) * 0.5)
        ky = y - (0.002 + 0.35 * np.abs(x))
        dunkel(F, np.exp(-np.clip(-ky, 0, 1) * 160) * (ky < 0), 0.75)
        F.h += 0.0030 * glatt(-0.001, 0.001, ky)
        naehte(F, ky - 0.006, x)
        riemen(F, x, y, 0.0085, (0.040, 0.030, 0.022), 0.003, 103)
        schnalle(F, x, y + 0.012, 0.011, 0.008, 0.0022, ZIER)
        schmutz(F, -0.1 - y * 4, s=11)
    sammle("tasche", [(v, f, uv)], masse, malen, [koerpergewichte(p[None], "rumpf")[0]], 0.8)


def halsberge():
    """Zerrissener Kettenkragen aus dem Wams."""
    S = FORM["hals"]
    zs = [1.450, 1.495, 1.540, 1.585, 1.612]
    f = reihe([1.45, 1.49, 1.54, 1.60, 1.62], [0.036, 0.026, 0.020, 0.016, 0.013])
    ts = tz(zs, 1.46, 1.68)

    def malen(F):
        ketten(F, None, KETTE, 0.0095, 0.88, 361)
        z = 1.450 + 0.162 * F.q
        # ausgerissene Kante unten
        ris = glatt(-0.001, 0.001, 1.472 + 0.012 * np.sin(F.x * 110) + 0.010 * fbm(F.p, 40, 2, 5) - z)
        F.farbe = misch(F.farbe, np.array([0.020, 0.018, 0.016]), ris * 0.8)
        schmutz(F, 0.25 - 1.5 * (z - 1.45), s=7)
    rohr("halskette", S, ts, 12, lambda t, w: f(1.46 + 0.22 * t), 0.16, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.9)


# ---------------------------------------------------------------- Arme

def armzeug():
    """Zerlumpter Ärmel, darunter Leder und eine rostige Eisenschiene am Unterarm."""
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.010), (0.25, 0.014), (0.34, 0.011), (0.345, 0.022), (0.415, 0.019), (0.42, 0.009),
                   (0.492, 0.009), (0.498, 0.021), (0.57, 0.023), (0.66, 0.016), (0.705, 0.018), (0.752, 0.028))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        return f(x) + 0.004 * np.exp(-((w - math.pi) / 0.35) ** 2) * glatt(0.49, 0.53, x)

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        tuch(F, TUCH, None, 0.0034, 0.0005, 371, 0.3)
        falten(F, 0.0022, (28, 9, 9), 373)
        # Riss am Oberarm, Kettenhemd darunter
        r = np.hypot((x - 0.262) / 0.052, ((w - 2.3) % TAU - math.pi) * 0.045 / 0.055) + 0.4 * fbm(F.p, 45, 2, 5)
        mk = 1 - glatt(0.82, 1.00, r)
        ketten(F, mk, KETTE, 0.0095, 0.9, 375)
        dunkel(F, glatt(0.95, 1.02, r) * (1 - glatt(1.06, 1.16, r)), 0.55)
        # Ärmelbündchen über der Schiene
        # Unterarmschiene aus Eisen, an der Innenseite Leder
        d2 = np.minimum(x - 0.4985, 0.752 - x)
        leder(F, LEDER, (d2 > 0.0) * 1.0, 0.0006, 0.6, 0.9, 377)
        innen = glatt(0.35, 0.55, vorn(w)) * 0.0
        blech(F, np.minimum(d2, np.abs(w - math.pi) * 0.052 - 0.030), EISEN, 0.88, 379, 0.004, 0.008)
        g = np.exp(-((w - math.pi) * 0.052 / 0.0035) ** 2) * (d2 > 0.012)
        F.h += 0.0030 * g
        F.farbe = misch(F.farbe, np.array([0.30, 0.29, 0.27]), g * 0.35)
        kratzer(F, 36, 5, beulen=8, maske=(d2 > 0.01) * 1.0)
        for x0 in (0.535, 0.615, 0.695):
            riemen(F, x - x0, F.x, 0.0075, LEDER, 0.0035, 381)
            schnalle(F, F.x - F.m[0] * 0.16, x - x0, 0.0085, 0.0095, 0.0022, ZIER)
        # Ellbogenflicken
        fleck(F, 0.045, 0.362, 0.036, 0.034, TUCH_DUNKEL, 383)
        schmutz(F, -0.15 + 0 * x, s=13)
    ts = ta(xs)
    rohr("armzeug", S, ts, 10, auf, 0.592, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def haende():
    handschuh(LEDER, 0.0032)


# ---------------------------------------------------------------- Helm

HZ = [1.676, 1.688, 1.704, 1.744, 1.790, 1.826, 1.848, 1.862]
#        halbe Breite, vorne, hinten (Achse y = -0.030)
HP = [(0.150, 0.166, 0.152), (0.143, 0.158, 0.147), (0.104, 0.118, 0.110), (0.098, 0.110, 0.107),
      (0.087, 0.098, 0.097), (0.062, 0.070, 0.072), (0.030, 0.034, 0.036), (0.004, 0.006, 0.008)]


def hutpunkt(z, w, auf=0.0):
    z, w = np.broadcast_arrays(np.asarray(z, float), np.asarray(w, float))
    b, v, h = (np.interp(z, HZ, [p[k] for p in HP]) for k in range(3))
    c, s = np.cos(w), np.sin(w)                      # w = 0 hinten, pi vorne
    kamm = 0.007 * (np.exp(-(np.minimum(w % TAU, TAU - w % TAU) / 0.14) ** 2) + np.exp(-((w - math.pi) / 0.14) ** 2)) * glatt(1.74, 1.83, z)
    krempe = glatt(1.708, 1.688, z)
    zz = z - krempe * (0.014 * np.abs(c) + 0.006)
    r = 1 + (auf + kamm) / 0.12
    return np.stack([b * s * r, -0.030 + np.where(c > 0, h, v) * c * r, zz], -1)


def helm():
    """Verrosteter Eisenhut mit breiter Krempe."""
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
        blech(F, F.y + 0.001, EISEN, 0.88, 401, 0.003, 0.012)
        # verstärkter Rand über der Krempe
        band = kante(F.y - 0.075, 0.008, F.px)
        F.h += 0.0028 * band
        F.farbe = misch(F.farbe, np.array([0.29, 0.28, 0.26]), band * 0.35)
        naehte(F, F.y - 0.075, F.x, 1.0, 0.012)
        # Buckel und Dellen
        kratzer(F, 48, 9, beulen=12, maske=(F.y > 0.02) * 1.0)
        # Nieten entlang der Krempe
        for k in range(10):
            niete(F, np.hypot(X - (k + 0.5) * b / 10, F.y - 0.034), 0.0050, (0.24, 0.20, 0.14))
        schmutz(F, 0.06 - 0.6 * F.y, s=27)
    teil("helm", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.15,
         zusatz={"lage": lambda u, q: hutpunkt(np.interp(q, ys, HZ), u * TAU)})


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
        blech(F, d, EISEN, 0.88, 411, 0.003, 0.0)
        g = np.exp(-(X / 0.0032) ** 2)
        F.h += 0.0026 * g
        F.farbe = misch(F.farbe, np.array([0.30, 0.29, 0.27]), g * 0.35)
        kratzer(F, 10, 10, (0.008, 0.022), beulen=2)
        for sx in (-1, 1):
            niete(F, np.hypot(X - sx * 0.016, F.y - 0.014), 0.0042, (0.24, 0.20, 0.14))
        schmutz(F, 0.05 - 0.8 * F.y, s=29)
    teil("nasal", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.2)


# ---------------------------------------------------------------- Schulter

def schulter():
    """Rostige Schulterplatte auf der linken Schulter."""
    S = FORM["arm"]
    m = math.pi - 0.10
    st = [dict(von=0.262, bis=0.360, a0=0.032, a1=0.036, mitte=m, halb=1.45, k=dict(clavicle_l=0.10, upperarm_l=0.90)),
          dict(von=0.185, bis=0.292, a0=0.036, a1=0.050, mitte=m, halb=1.70, wolb=0.022, k=dict(clavicle_l=0.52, upperarm_l=0.48))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(F.m[1] * 0.96 - F.y, F.m[0] / 2 - np.abs(X) + 0.002)
        blech(F, d, EISEN, 0.88, 391, 0.003, 0.0)
        g = np.exp(-(X / 0.0035) ** 2) * (F.y < 0.085)
        F.h += 0.0024 * g
        F.farbe = misch(F.farbe, np.array([0.30, 0.29, 0.27]), g * 0.35)
        kratzer(F, 20, 6, beulen=6)
        for sx in (-0.11, 0.11):
            niete(F, np.hypot(X - sx, F.y - 0.066), 0.0052, (0.24, 0.20, 0.14))
        dunkel(F, 1 - glatt(0.0, 0.024, F.y), 0.5)
        schmutz(F, -0.1 - F.y * 0.5, s=23)
    lamellen("schulter", S, ta, st, 8, 0.30, 0.105, malen, spiegeln=False, dichte=1.0)


# ---------------------------------------------------------------- Stoff

def tabard():
    """Zerfetzter Tabard um die Hüfte."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0040, 0.0006, 421, 0.35)
        n = fbm(np.stack([(F.u - 0.5) * 11, t * 0.6, t * 0], -1), 1.0, 3, 423)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0070 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 14, 425)
        # verblasster Streifen und Lederbesatz am Rand
        band = kante(F.y - 0.20, 0.030, F.px)
        tuch(F, TUCH_HELL, band, 0.0034, 0.0005, 427, 0.4)
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.026, 0.028, d)
        leder(F, LEDER, b, 0.0005, 0.6, 0.9, 429)
        F.h += 0.0022 * b
        naehte(F, d - 0.023, F.y)
        for u0 in (0.30, 0.62):
            naehte(F, (F.u - u0) * F.m[0], F.y)
        fleck(F, 0.62, 0.22, 0.055, 0.060, TUCH_HELL, 431)
        schmutz(F, 0.50 * glatt(0.40, 1.0, t) + 0.03, (0.060, 0.050, 0.040), 27)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.110, 433, 8.0)
        for x, y, r, s in ((0.40, 0.15, 0.016, 1), (0.92, 0.17, 0.020, 2), (0.68, 0.30, 0.011, 3)):
            loch(F, x, y, r, 435 + s)
    schoss(malen, z=0.952, auf=0.007, winkel=0.44, lang=0.46, weit=0.120, masse=(1.36, 0.46))


def umhang_kurz():
    """Kurzer, zerfetzter Umhang."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH_DUNKEL, None, 0.0042, 0.0006, 201, 0.45)
        n = fbm(np.stack([(F.u - 0.5) * (8.0 - 2.2 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0080 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        d = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.018, 0.022, d))
        naehte(F, d - 0.020, F.y)
        fleck(F, F.m[0] * 0.36, 0.30, 0.060, 0.070, TUCH, 207)
        schmutz(F, 0.44 * glatt(0.45, 1.0, t) + 0.04, (0.070, 0.058, 0.046), 25)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.17, 209, 7.5)
        saum(F, d + 0.010, 0.020, 211, 6)
        for x, y, r, s in ((0.18, 0.28, 0.020, 1), (0.50, 0.22, 0.026, 2), (0.33, 0.38, 0.012, 3), (0.64, 0.31, 0.015, 4)):
            loch(F, x, y, r, 213 + s)
    umhang(malen, 0.82, (0.205, 0.170), 0.016)


BAU = [("Beinzeug", beinzeug), ("Schuhwerk", schuhwerk), ("Wams", wams), ("Gürtel", guertel), ("Tasche", tasche), ("Halskette", halsberge),
       ("Armzeug", armzeug), ("Handschuhe", haende), ("Kopf und Augen", kopf), ("Helm", helm), ("Nasenschutz", nasal),
       ("Schulterplatte", schulter), ("Tabard", tabard), ("Umhang", umhang_kurz)]

start("hollow", BAU)
