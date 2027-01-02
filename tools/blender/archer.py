"""Aschenschütze (Bogenschütze) -> assets/models/archer/

Kapuzenbogenschütze: dunkle Kapuze mit Schatten im Gesicht, geflickter Lederwams,
Wickelgamaschen, Köcher mit Pfeilen am Rücken, kurzer zerfetzter Umhang und ein
zerrissener Rock. Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

KAPPE = (0.027, 0.027, 0.023)
TUCH = (0.046, 0.044, 0.035)
TUCH_HELL = (0.066, 0.061, 0.047)
TUCH_DUNKEL = (0.024, 0.023, 0.019)
LEDER = (0.072, 0.046, 0.028)
LEDER_HELL = (0.108, 0.070, 0.042)
LEDER_DUNKEL = (0.044, 0.031, 0.021)
BINDE = (0.098, 0.086, 0.068)
RIEM = (0.060, 0.040, 0.026)
HOLZ = (0.125, 0.086, 0.050)
FEDER = (0.40, 0.38, 0.34)
ZIER = (0.205, 0.155, 0.080)
KOERPER.update(rumpf=0.026, arme=0.020, beine=0.018)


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


def lederflicken(F, x, y, b, h, farbe=LEDER_HELL, s=0):
    q = np.maximum(np.abs(F.x - x) / b, np.abs(F.y - y) / h)
    m = 1 - glatt(0.95, 1.02, q + 0.05 * fbm(F.p, 50, 2, s))
    leder(F, farbe, m, 0.0005, 0.62, 0.9, s)
    F.h += 0.0016 * m
    naehte(F, (q - 0.90) * min(b, h), F.x + F.y, 1.0, 0.011)
    return m


def orient(V, F_, U):
    """Flächen nach außen drehen (geschlossene Körper)."""
    V = np.asarray(V, float)
    c = V.mean(0)
    F2, U2 = [], []
    for q, u in zip(F_, U):
        p0, p1, p2 = V[q[0]], V[q[1]], V[q[2]]
        n = np.cross(p1 - p0, p2 - p0)
        if np.dot(n, p0 - c) < 0:
            q, u = q[::-1], u[::-1]
        F2.append(list(q))
        U2.append(list(u))
    return V, F2, U2


def stab(v0, v1, r, X, u0=0.0, u_breit=0.012):
    """Vierkantiger Stab von v0 nach v1."""
    v0, v1 = np.asarray(v0, float), np.asarray(v1, float)
    d = v1 - v0
    L = float(np.linalg.norm(d))
    d /= L
    X = np.asarray(X, float)
    X = X - d * np.dot(X, d)
    X /= np.linalg.norm(X)
    Y = np.cross(d, X)
    V, F_, U = [], [], []
    for k in range(4):
        a = TAU * k / 4 + math.pi / 4
        o = (X * math.cos(a) + Y * math.sin(a)) * r
        V.append(v0 + o)
        V.append(v1 + o)
    for k in range(4):
        a0, b0 = 2 * k, 2 * k + 1
        a1, b1 = 2 * ((k + 1) % 4), 2 * ((k + 1) % 4) + 1
        F_.append([a0, b0, b1, a1])
        U.append([(u0, 0.0), (u0, L), (u0 + u_breit, L), (u0 + u_breit, 0.0)])
    return V, F_, U


def feder(v0, d, X, breit, lang, u0=0.04):
    """Federnfahne: zwei gekreuzte Flächen entlang d."""
    v0 = np.asarray(v0, float)
    d = np.asarray(d, float)
    d = d / np.linalg.norm(d)
    X = np.asarray(X, float)
    X = X - d * np.dot(X, d)
    X /= np.linalg.norm(X)
    Y = np.cross(d, X)
    V, F_, U = [], [], []
    for A in (X, Y):
        i = len(V)
        V += [v0 + A * breit, v0 - A * breit, v0 + d * lang - A * breit * 0.45, v0 + d * lang + A * breit * 0.45]
        F_.append([i, i + 1, i + 2, i + 3])
        U.append([(u0, 0.0), (u0 + breit * 2, 0.0), (u0 + breit * 2, lang), (u0, lang)])
    return V, F_, U


def stueck(teile, V, F_, U, u0=0.0):
    o = len(V)
    V += list(VV for VV in np.asarray(teile[0], float))
    F_ += [[i + o for i in q] for q in teile[1]]
    U += teile[2]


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
            riemen(F, z - z0 - 0.006 * np.sin(w), F.x, 0.0075, RIEM, 0.0032, 311)
            schnalle(F, F.x - F.m[0] * 0.24, z - z0 - 0.006 * np.sin(w), 0.008, 0.009, 0.0022, ZIER)
        schmutz(F, 0.16 - 2.0 * (z - 0.40), s=21)
    rohr("beinzeug", S, tb(zs), 11, auf, 0.903, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def schuhwerk():
    """Abgetretener Lederstiefel mit genähter Kappe."""
    def malen(F, w, y):
        leder(F, LEDER, None, 0.0007, 0.62, 0.9, 331)
        falten(F, 0.0022, (15, 15, 30), 333)
        # geflickter Spann
        q = np.maximum(np.abs(F.x - 0.10) / 0.050, np.abs(y + 0.085) / 0.038)
        m = 1 - glatt(0.95, 1.02, q)
        leder(F, LEDER_DUNKEL, m, 0.0005, 0.7, 0.9, 335)
        F.h += 0.0016 * m
        naehte(F, (q - 0.9) * 0.04, F.x + y, 1.0, 0.010)
        # dicke Lederkappe, doppelt genäht
        v = glatt(-0.108, -0.122, y)
        leder(F, LEDER_DUNKEL, v, 0.0007, 0.55, 0.9, 337)
        F.h += v * 0.0040
        g = np.exp(-((F.x - 0.10) / 0.0035) ** 2) * v
        F.h += 0.0016 * g
        naehte(F, y + 0.112, F.x, 1.0, 0.010)
        naehte(F, y + 0.125, F.x, 1.0, 0.010)
        for xx in (0.065, 0.135):
            niete(F, np.hypot(F.x - xx, y + 0.128), 0.0042, ZIER)
        kratzer(F, 14, 3, maske=v)
        randw = np.minimum(w, TAU - w)
        sohle = 1 - glatt(0.80, 0.86, randw)
        leder(F, (0.050, 0.037, 0.027), sohle, 0.0004, 0.85, 0.4, 183)
        riemen(F, y + 0.030, F.x, 0.010, RIEM, 0.0040, 185)
        schnalle(F, F.x - F.m[0] * 0.36, y + 0.030, 0.010, 0.012, 0.0024, ZIER)
        schmutz(F, 0.36 - 0.42 * glatt(0.6, 2.2, randw), s=23)
    schuh(malen, 0.003, 0.128)


# ---------------------------------------------------------------- Rumpf

def wams():
    """Geflickter Lederwams mit Steppbahnen, Schnürung und Umhängegurt."""
    S = FORM["rumpf"]
    zs = [0.850, 0.90, 0.965, 1.03, 1.10, 1.18, 1.26, 1.34, 1.42, 1.445]
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpfauf(t, w) + 0.006 * glatt(1.39, 1.445, z)

    def malen(F):
        z = 0.850 + (1.445 - 0.850) * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        leder(F, LEDER, None, 0.0006, 0.62, 0.75, 501)
        falten(F, 0.0022, (10, 10, 26), 503)
        # Steppbahnen
        q = np.abs(((X + 0.015 * np.sin(z * 7)) / 0.058) % 1 - 0.5) * 0.058
        F.h -= 0.0034 * (1 - glatt(0.0, 0.010, 0.030 - q))
        dunkel(F, 1 - glatt(0.0, 0.004, 0.030 - q), 0.42)
        naehte(F, 0.030 - q - 0.003, F.y)
        # dunklere Lederschulterpasse
        my = glatt(1.345, 1.365, z)
        leder(F, LEDER_DUNKEL, my, 0.0006, 0.58, 0.8, 511)
        F.h += 0.0030 * my
        naehte(F, z - 1.352, F.y, my)
        qn = ((F.x / 0.050) % 1 - 0.5) * 0.050
        niete(F, np.where((z > 1.375) & (z < 1.425), np.hypot(qn, z - 1.398), 1), 0.0050, ZIER)
        # Flicken
        lederflicken(F, F.m[0] * 0.34, 0.31, 0.050, 0.060, LEDER_HELL, 521)
        lederflicken(F, F.m[0] * 0.63, 0.17, 0.040, 0.045, LEDER_DUNKEL, 523)
        # Schnürung vorne
        sp = kante(X, 0.008, F.px)
        dunkel(F, sp, 0.8)
        F.h -= 0.003 * sp
        for sx in (-1, 1):
            b = kante(X - sx * 0.019, 0.0095, F.px)
            leder(F, LEDER_DUNKEL, b, 0.0005, 0.55, 0.8, 75)
            F.h += 0.0018 * b
            naehte(F, X - sx * 0.027, F.y)
            yy = (F.y / 0.032) % 1 - 0.5
            niete(F, np.hypot(X - sx * 0.018, yy * 0.032), 0.0030, ZIER)
        ph = (F.y / 0.032) % 1
        for sg in (-1, 1):
            d = X - sg * (ph - 0.5) * 0.038
            m = kante(d, 0.0022, F.px) * (np.abs(X) < 0.019) * (z > 0.88) * (z < 1.33)
            auftragen(F, m, np.full(F.u.shape + (3,), 1, np.float32) * np.array([0.10, 0.085, 0.062], np.float32), 0.0035, 0.8, 0.0)
        # schräger Gurt für den Köcher (vorn links nach hinten rechts)
        riemen(F, (z - (1.20 + 0.155 * np.sin(F.u * TAU - math.pi) * -1)) * 0.80, X, 0.022, RIEM, 0.004, 81)
        schmutz(F, 0.28 - 3.0 * (z - 0.850), s=9)
    rohr("wams", S, ts, 18, auf, 0.595, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.92)


def guertel():
    """Breiter Ledergurt mit Eisenschnalle und kleinem Beutel."""
    S = FORM["rumpf"]
    g = 0.026
    ts = tz([0.982 - g, 0.985 - g, 0.982 + g - 0.003, 0.982 + g], *RZ)

    def auf(t, w):
        i = np.abs(t - tz(0.982, *RZ)) * (RZ[1] - RZ[0])
        return rumpfauf(t, w) + np.where(i > g - 0.0015, 0.004, 0.013)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        y = F.y - F.m[1] / 2
        leder(F, RIEM, None, 0.0006, 0.55, 0.9, 91)
        naehte(F, np.abs(y) - 0.022, X)
        d = np.abs(np.abs(y) - 0.025)
        F.farbe = misch(F.farbe, np.array(RIEM) * 2.2 + 0.02, (1 - glatt(0.0, 0.006, d)) * 0.4)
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
    """Lederne Gürteltasche an der linken Hüfte."""
    S = FORM["rumpf"]
    p, n, up = rahmen(S, 0.945, 1.95, 0.016)
    X = np.cross(up, n)
    v, f, uv, masse = quader(p, X, up, n, 0.090, 0.105, 0.036, 0.86)

    def malen(F):
        x, y = F.x - F.m[0] / 2, F.y - F.m[1] / 2
        leder(F, LEDER, None, 0.0006, 0.62, 0.9, 101)
        d = np.maximum(np.abs(x) - 0.042, np.abs(y) - 0.050)
        naehte(F, d + 0.004, x + y)
        F.farbe = misch(F.farbe, np.array(LEDER) * 2.0 + 0.02, (1 - glatt(0.0, 0.004, np.abs(d))) * 0.5)
        ky = y - (0.002 + 0.35 * np.abs(x))
        dunkel(F, np.exp(-np.clip(-ky, 0, 1) * 160) * (ky < 0), 0.75)
        F.h += 0.0030 * glatt(-0.001, 0.001, ky)
        naehte(F, ky - 0.006, x)
        riemen(F, x, y, 0.0085, RIEM, 0.003, 103)
        schnalle(F, x, y + 0.012, 0.011, 0.008, 0.0022, ZIER)
        schmutz(F, -0.1 - y * 4, s=11)
    sammle("tasche", [(v, f, uv)], masse, malen, [koerpergewichte(p[None], "rumpf")[0]], 0.8)


def koecher():
    """Köcher am Rücken, rechts an der Schulter."""
    S = FORM["rumpf"]
    p, n, up = rahmen(S, 1.285, -0.60, 0.030)
    X = np.cross(up, n)
    kipp = math.radians(16)
    Y = up * math.cos(kipp) + X * math.sin(kipp)
    X2 = X * math.cos(kipp) - up * math.sin(kipp)
    o = p + n * 0.006
    v, f, uv, masse = quader(o, X2, Y, n, 0.080, 0.330, 0.058, 0.88)

    def malen(F):
        x, y = F.x - F.m[0] / 2, F.y - F.m[1] / 2
        leder(F, LEDER, None, 0.0006, 0.62, 0.85, 111)
        # Deckel oben, mit Wulst und Naht
        deck = glatt(0.100, 0.112, y)
        leder(F, LEDER_DUNKEL, deck, 0.0005, 0.55, 0.9, 113)
        F.h += 0.0045 * deck
        naehte(F, y - 0.104, x, 1.0, 0.010)
        # zwei Riemen um den Köcher
        for y0 in (-0.085, 0.030):
            riemen(F, y - y0, x, 0.011, RIEM, 0.0035, 115)
            schnalle(F, x - 0.036, y - y0, 0.010, 0.012, 0.0024, ZIER)
        # eingeschnittene Zierlinien und Kratzer
        for sx in (-0.021, 0.021):
            k = kante(x - sx, 0.0014, F.px)
            F.h -= 0.0012 * k
            dunkel(F, k, 0.5)
        kratzer(F, 22, 117, beulen=5)
        schmutz(F, -0.15 - y * 0.6, s=15)
    sammle("koecher", [(v, f, uv)], masse, malen, [koerpergewichte(p[None], "rumpf")[0]], 0.95, )

    # Pfeile: Schäfte und Federn, oben aus dem Köcher ragend
    top = o + Y * 0.160 + n * 0.030
    V, F_, U = [], [], []
    g = koerpergewichte(p[None], "rumpf")[0]
    for i, (tx, tz_) in enumerate(((-0.026, 0.004), (-0.010, 0.012), (0.008, 0.006), (0.024, 0.016), (0.002, 0.024))):
        d = (Y + X2 * (tx * 3.0) + n * (tz_ * 2.4 - 0.05)).astype(float)
        d /= np.linalg.norm(d)
        base = top + X2 * tx + n * tz_ - d * 0.07
        tip = base + d * (0.175 + 0.010 * (i % 3))
        for q in (stab(base, tip, 0.0042, X2, 0.0), feder(base + d * 0.115, d, X2, 0.013, 0.060, 0.032)):
            o0 = len(V)
            V += list(np.asarray(q[0], float))
            F_ += [[j + o0 for j in a] for a in q[1]]
            U += q[2]
    V, F_, U = orient(V, F_, U)

    def malen2(F):
        R_ = 0.016
        fed = F.x > 0.028
        # Schaft: Eschenholz mit dunklem Ring
        leder(F, HOLZ, 1 - fed, 0.0004, 0.55, 0.7, 131)
        ringe = (np.abs(((F.y / 0.045) % 1) - 0.5) < 0.08) & (~fed)
        dunkel(F, ringe * 1.0, 0.5)
        # Federn: aschgrau, mit Schaftlinie
        tuch(F, FEDER, fed, 0.0020, 0.0005, 133, 0.3)
        F.rau = np.where(fed, 0.95, F.rau)
        schaft = fed * (np.abs(F.y - 0.045) < 0.006)
        dunkel(F, schaft, 0.5)
    sammle("pfeile", [(V, F_, U)], (0.10, 0.24), malen2, [g] * len(V), 1.2)


# ---------------------------------------------------------------- Arme

def armzeug():
    """Lederner Ärmel mit Armschiene aus Leder und Riemen."""
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.010), (0.25, 0.014), (0.36, 0.012), (0.365, 0.022), (0.48, 0.017), (0.487, 0.010),
                   (0.495, 0.010), (0.500, 0.020), (0.62, 0.021), (0.70, 0.016), (0.750, 0.026))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        return f(x) + 0.004 * np.exp(-((w - math.pi) / 0.35) ** 2) * glatt(0.49, 0.53, x)

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        tuch(F, TUCH, None, 0.0034, 0.0005, 371, 0.3)
        falten(F, 0.0022, (28, 9, 9), 373)
        # Ellbogenflicken
        fleck(F, 0.045, 0.362, 0.036, 0.034, TUCH_DUNKEL, 383)
        # lederner Unterarmschutz mit drei Riemen
        d2 = np.minimum(x - 0.4975, 0.752 - x)
        ml = (d2 > 0.0) * 1.0
        leder(F, LEDER_HELL, ml, 0.0006, 0.58, 0.9, 377)
        F.h += 0.0024 * ml * glatt(0.0, 0.004, d2)
        # Mittelgrat
        g = np.exp(-((w - math.pi) * 0.052 / 0.0035) ** 2) * (d2 > 0.010)
        F.h += 0.0028 * g
        F.farbe = misch(F.farbe, np.array(LEDER_HELL) * 1.8 + 0.01, g * 0.35)
        naehte(F, d2 - 0.010, F.x, ml, 0.010)
        naehte(F, d2 - 0.078, F.x, ml, 0.010)
        for x0 in (0.535, 0.615, 0.695):
            riemen(F, x - x0, F.x, 0.0075, RIEM, 0.0035, 381)
            schnalle(F, F.x - F.m[0] * 0.16, x - x0, 0.0085, 0.0095, 0.0022, ZIER)
        kratzer(F, 20, 5, beulen=6, maske=ml)
        schmutz(F, -0.15 + 0 * x, s=13)
    ts = ta(xs)
    rohr("armzeug", S, ts, 10, auf, 0.592, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def haende():
    handschuh(LEDER_DUNKEL, 0.0032)


# ---------------------------------------------------------------- Kopf

def schal():
    """Dunkles Halstuch, das den Übergang zur Kapuze verdeckt."""
    S = FORM["hals"]
    zs = [1.450, 1.490, 1.530, 1.575, 1.610]

    def auf(t, w):
        z = 1.46 + 0.22 * t
        return 0.030 * (1 - glatt(1.49, 1.56, z)) * glatt(0.25, 0.65, vorn(w)) + 0.008 + 0.006 * np.sin(w * 5 + z * 60)

    def malen(F):
        tuch(F, TUCH_DUNKEL, None, 0.0032, 0.0005, 361, 0.35)
        falten(F, 0.0040, (12, 12, 40), 363)
        q = F.y / 0.026
        ph = q - np.floor(q)
        F.h += 0.0028 * (1 - ph * 0.7) * (ph > 0.05)
        dunkel(F, np.exp(-ph * 12) * (ph < 0.28), 0.5)
        schmutz(F, 0.20 - F.q * 0.4, s=7)
    ts = tz(zs, 1.46, 1.68)
    rohr("schal", S, ts, 12, auf, 0.165, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.95)


def kapuze():
    def extra(F, s, d):
        # breiter Saum mit sichtbarer Naht und ein paar Flicken
        b = kante(d - 0.030, 0.008, F.px)
        F.h += 0.0022 * b
        naehte(F, d - 0.030, F.y, 1.0, 0.011)
        lederflicken(F, 0.36, 0.20, 0.040, 0.046, TUCH_DUNKEL, 521)
    haube(KAPPE, (0.060, 0.054, 0.044), extra)


def schulter():
    """Kleine lederne Schulterplatte auf der Bogenschützen-Schulter."""
    S = FORM["arm"]
    m = math.pi - 0.10
    st = [dict(von=0.262, bis=0.360, a0=0.032, a1=0.036, mitte=m, halb=1.40, k=dict(clavicle_l=0.10, upperarm_l=0.90)),
          dict(von=0.190, bis=0.292, a0=0.034, a1=0.044, mitte=m, halb=1.60, wolb=0.020, k=dict(clavicle_l=0.52, upperarm_l=0.48))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(F.m[1] * 0.96 - F.y, F.m[0] / 2 - np.abs(X) + 0.002)
        leder(F, LEDER, None, 0.0007, 0.58, 0.9, 391)
        F.h += 0.0025 * glatt(0.0, 0.004, d)
        naehte(F, d - 0.010, F.x, 1.0, 0.011)
        g = np.exp(-(X / 0.0035) ** 2) * (F.y < 0.085)
        F.h += 0.0020 * g
        dunkel(F, g, 0.4)
        for sx in (-0.10, 0.10):
            niete(F, np.hypot(X - sx, F.y - 0.066), 0.0048, ZIER)
        schmutz(F, -0.1 - F.y * 0.5, s=23)
    lamellen("schulter", S, ta, st, 8, 0.30, 0.105, malen, spiegeln=False, dichte=1.0)


# ---------------------------------------------------------------- Stoff

def rock():
    """Kurzer, zerfetzter Stoffrock um die Hüfte."""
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
    schoss(malen, z=0.955, auf=0.007, winkel=0.46, lang=0.44, weit=0.115, masse=(1.36, 0.46))


def umhang_kurz():
    """Kurzer, zerfetzter Umhang der Bogenschützen."""
    def malen(F):
        t = 1 - F.q
        tuch(F, KAPPE, None, 0.0042, 0.0006, 201, 0.45)
        n = fbm(np.stack([(F.u - 0.5) * (8.0 - 2.2 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0080 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        d = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.018, 0.022, d))
        naehte(F, d - 0.020, F.y)
        fleck(F, F.m[0] * 0.36, 0.30, 0.060, 0.070, TUCH_DUNKEL, 207)
        # eingenähter Lederstreifen im Rücken
        band = kante(F.y - 0.14, 0.022, F.px)
        leder(F, RIEM, band, 0.0005, 0.6, 0.8, 215)
        F.h += 0.0018 * band
        schmutz(F, 0.44 * glatt(0.45, 1.0, t) + 0.04, (0.070, 0.058, 0.046), 25)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.17, 209, 7.5)
        saum(F, d + 0.010, 0.020, 211, 6)
        for x, y, r, s in ((0.18, 0.28, 0.020, 1), (0.50, 0.22, 0.026, 2), (0.33, 0.38, 0.012, 3), (0.64, 0.31, 0.015, 4)):
            loch(F, x, y, r, 213 + s)
    umhang(malen, 0.74, (0.195, 0.165), 0.014)


BAU = [("Beinzeug", beinzeug), ("Schuhwerk", schuhwerk), ("Wams", wams), ("Gürtel", guertel), ("Tasche", tasche), ("Köcher", koecher),
       ("Armzeug", armzeug), ("Handschuhe", haende), ("Kopf und Augen", kopf), ("Schal", schal), ("Kapuze", kapuze),
       ("Schulter", schulter), ("Rock", rock), ("Umhang", umhang_kurz)]

start("archer", BAU)
