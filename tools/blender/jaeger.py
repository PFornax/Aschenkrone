"""Verlorener Jäger -> assets/models/jaeger/

Wettergegerbter Waldläufer: Kapuze mit Pelzbesatz, schwerer Fellkragen über den Schultern,
Lederwams und Lederhosen mit Beinschienen, hohe Stiefel, langer zerfetzter Umhang und
lederne Rockschöße. Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

KAPPE = (0.036, 0.036, 0.029)
TUCH = (0.050, 0.047, 0.036)
TUCH_HELL = (0.070, 0.064, 0.048)
TUCH_DUNKEL = (0.026, 0.025, 0.019)
LEDER = (0.070, 0.048, 0.030)
LEDER_HELL = (0.100, 0.068, 0.040)
LEDER_DUNKEL = (0.042, 0.030, 0.020)
FELL = (0.092, 0.072, 0.050)
FELL_HELL = (0.158, 0.126, 0.086)
FELL_DUNKEL = (0.046, 0.036, 0.026)
BINDE = (0.098, 0.086, 0.068)
RIEM = (0.060, 0.040, 0.026)
ZIER = (0.205, 0.155, 0.080)
KOERPER.update(rumpf=0.030, arme=0.024, beine=0.020)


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


def pelz(F, s=0, farbe=FELL, dichte=1.0, hell=FELL_HELL, maske=None):
    """Dichtes Fell: dunkle Wurzeln, helle Spitzen, Strähnen längs nach unten."""
    p = F.p
    x, y = F.x, F.y
    # Strähnen: feine Rillen entlang y, leicht versetzt
    r = rausch(np.stack([x * 160 + y * 22, y * 26, x * 0], -1), 1.0, s) * 0.6 + rausch(np.stack([x * 420, y * 60, x * 0], -1), 1.0, s + 1) * 0.4
    lang = fbm(np.stack([x * 42, y * 9, x * 0], -1), 1.0, 3, s + 2)
    grob = fbm(p, 16.0, 3, s + 3)
    c = np.asarray(farbe, np.float32) * (1 + 0.34 * grob + 0.42 * r)[..., None]
    # helle Spitzen an den Rillenkämmen
    kamm = glatt(0.05, 0.55, r + 0.30 * lang)
    c = misch(c, np.asarray(hell, np.float32), kamm * 0.48)
    # dunkle Tiefe zwischen den Strähnen
    c = c * (1 - 0.42 * glatt(0.0, -0.55, r))[..., None]
    return auftragen(F, maske, c, dichte * (0.0030 * r + 0.0020 * lang), 0.96, 0.0)


# ---------------------------------------------------------------- Beine

def beinzeug():
    """Lederne Hose mit genähten Diechlingen und Knieplatten."""
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.006), (0.86, 0.012), (0.80, 0.011), (0.795, 0.022), (0.62, 0.020), (0.61, 0.011),
                   (0.54, 0.011), (0.535, 0.020), (0.475, 0.016), (0.468, 0.009), (0.40, 0.010))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.004 * glatt(0.53, 0.54, z) * glatt(0.545, 0.538, z) + 0.005 * np.exp(-((w - math.pi) / 0.5) ** 2) * glatt(0.53, 0.60, z)

    def malen(F):
        z = 0.985 - 0.585 * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        tuch(F, TUCH, None, 0.0034, 0.0005, 301, 0.3)
        falten(F, 0.0040, (14, 14, 40), 303)
        # lederner Diechling über dem Oberschenkel
        d = np.minimum(0.795 - z, z - 0.612)
        ml = (d > 0.0) * 1.0
        leder(F, LEDER_HELL, ml, 0.0006, 0.58, 0.9, 305)
        F.h += 0.0030 * ml * glatt(0.0, 0.004, d)
        # Mittelgrat und Nähnaht
        g = np.exp(-((w - math.pi) * 0.052 / 0.0032) ** 2) * (d > 0.012)
        F.h += 0.0030 * g
        F.farbe = misch(F.farbe, np.array(LEDER_HELL) * 1.9 + 0.01, g * 0.4)
        naehte(F, d - 0.010, F.x, ml, 0.010)
        # zwei Riemen um den Diechling
        for z0 in (0.745, 0.675):
            riemen(F, z - z0 - 0.006 * np.sin(w), F.x, 0.0085, RIEM, 0.0034, 307)
            schnalle(F, F.x - F.m[0] * 0.22, z - z0 - 0.006 * np.sin(w), 0.009, 0.010, 0.0024, ZIER)
        # Knieplatte: geschwärztes Leder mit Buckel
        dk = np.hypot((F.u - 0.5) * F.m[0] / 0.062, (z - 0.536) / 0.060) - 1
        mk = 1 - glatt(-0.04, 0.04, dk + 0.05 * fbm(F.p, 60, 2, 3))
        leder(F, LEDER_DUNKEL, mk, 0.0007, 0.52, 0.9, 309)
        F.h += mk * 0.0040 * glatt(0.0, 0.10, -dk)
        kratzer(F, 14, 311, beulen=4, maske=mk)
        naehte(F, (dk + 0.16) * 0.062, np.arctan2(z - 0.536, F.u - 0.5) * 0.062, mk, 0.010)
        # Riss im Tuch unter dem Diechling
        ris = glatt(-0.001, 0.001, 0.612 + 0.014 * np.sin(X * 90 + 0.7) + 0.010 * fbm(F.p, 40, 2, 7) - z) * (z < 0.62)
        F.farbe = misch(F.farbe, np.array(TUCH_DUNKEL) * 0.65, ris * 0.7)
        schmutz(F, 0.16 - 2.0 * (z - 0.40), s=21)
    rohr("beinzeug", S, tb(zs), 11, auf, 0.615, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def stiefel():
    """Hohe, abgewetzte Waldläuferstiefel mit umgeschlagenem Schaftrand."""
    S = FORM["bein"]
    zs, f = stufen((0.470, 0.026), (0.464, 0.015), (0.40, 0.013), (0.30, 0.013), (0.20, 0.014), (0.13, 0.013), (0.085, 0.017))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.004 * glatt(0.435, 0.445, z) * glatt(0.460, 0.452, w * 0 + z) + 0.010 * vorn(w) * np.exp(-((z - 0.44) / 0.05) ** 2)

    def malen(F):
        z = 0.470 - 0.385 * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        leder(F, LEDER, None, 0.0007, 0.58, 0.9, 331)
        falten(F, 0.0022, (16, 16, 34), 333)
        # umgeschlagener Schaftrand, mit Fell gefüttert
        mf = glatt(0.447, 0.455, z)
        pelz(F, 335, FELL, 0.8, maske=mf)
        F.h += mf * 0.0065
        dunkel(F, (1 - mf) * (z > 0.43) * (z < 0.447), 0.6)
        schmutz(F, 0.42 - 2.6 * (z - 0.065), s=21)
        # Riemen um den Knöchel und die Wade
        for z0 in (0.355, 0.215):
            riemen(F, z - z0 - 0.006 * np.sin(w), F.x, 0.0085, RIEM, 0.0036, 337)
            schnalle(F, F.x - F.m[0] * 0.25, z - z0 - 0.006 * np.sin(w), 0.009, 0.010, 0.0024, ZIER)
        kratzer(F, 24, 339, beulen=8)
    rohr("stiefel", S, tb(zs), 11, auf, 0.405, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.95)
    schuh(stiefel_schuh, 0.003, 0.128)


def stiefel_schuh(F, w, y):
    leder(F, LEDER, None, 0.0007, 0.60, 0.9, 181)
    falten(F, 0.0022, (15, 15, 30), 183)
    # dicke, doppelt genähte Kappe
    v = glatt(-0.106, -0.120, y)
    leder(F, LEDER_DUNKEL, v, 0.0007, 0.55, 0.9, 185)
    F.h += v * 0.0040
    naehte(F, y + 0.110, F.x, 1.0, 0.010)
    g = np.exp(-((F.x - 0.10) / 0.0035) ** 2) * v
    F.h += 0.0016 * g
    kratzer(F, 16, 187, maske=v)
    randw = np.minimum(w, TAU - w)
    sohle = 1 - glatt(0.80, 0.86, randw)
    leder(F, (0.048, 0.036, 0.026), sohle, 0.0004, 0.85, 0.4, 189)
    F.h += sohle * 0.003
    riemen(F, y + 0.028, F.x, 0.011, RIEM, 0.0042, 191)
    schnalle(F, F.x - F.m[0] * 0.36, y + 0.028, 0.011, 0.013, 0.0025, ZIER)
    schmutz(F, 0.40 - 0.44 * glatt(0.6, 2.2, randw), s=23)


# ---------------------------------------------------------------- Rumpf

def wams():
    """Schwerer Lederwams mit Steppbahnen, Schnürung, Riemen und Flicken."""
    S = FORM["rumpf"]
    zs = [0.850, 0.90, 0.965, 1.03, 1.10, 1.18, 1.26, 1.34, 1.42, 1.445]
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpfauf(t, w) + 0.006 * glatt(1.39, 1.445, z) + 0.004

    def malen(F):
        z = 0.850 + (1.445 - 0.850) * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        leder(F, LEDER, None, 0.0006, 0.60, 0.78, 501)
        falten(F, 0.0022, (10, 10, 26), 503)
        # Steppbahnen
        q = np.abs(((X + 0.015 * np.sin(z * 7)) / 0.062) % 1 - 0.5) * 0.062
        F.h -= 0.0036 * (1 - glatt(0.0, 0.010, 0.032 - q))
        dunkel(F, 1 - glatt(0.0, 0.004, 0.032 - q), 0.44)
        naehte(F, 0.032 - q - 0.003, F.y)
        # dunklere Lederschulterpasse
        my = glatt(1.340, 1.360, z)
        leder(F, LEDER_DUNKEL, my, 0.0006, 0.56, 0.82, 511)
        F.h += 0.0032 * my
        naehte(F, z - 1.348, F.y, my)
        qn = ((F.x / 0.052) % 1 - 0.5) * 0.052
        niete(F, np.where((z > 1.372) & (z < 1.428), np.hypot(qn, z - 1.398), 1), 0.0052, ZIER)
        # Flicken
        lederflicken(F, F.m[0] * 0.32, 0.28, 0.052, 0.062, LEDER_HELL, 521)
        lederflicken(F, F.m[0] * 0.66, 0.16, 0.042, 0.048, LEDER_DUNKEL, 523)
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
            niete(F, np.hypot(X - sx * 0.018, yy * 0.030), 0.0032, ZIER)
        ph = (F.y / 0.032) % 1
        for sg in (-1, 1):
            d = X - sg * (ph - 0.5) * 0.038
            m = kante(d, 0.0022, F.px) * (np.abs(X) < 0.019) * (z > 0.88) * (z < 1.32)
            auftragen(F, m, np.full(F.u.shape + (3,), 1, np.float32) * np.array([0.10, 0.085, 0.062], np.float32), 0.0035, 0.8, 0.0)
        # schräger Brustriemen mit Schnalle
        dri = (z - (1.20 + 0.150 * np.sin(F.u * TAU - math.pi) * -1)) * 0.80
        riemen(F, dri, X, 0.021, RIEM, 0.0042, 81)
        schnalle(F, X + F.m[0] * 0.10, dri * 0.8, 0.014, 0.013, 0.0030, ZIER)
        # Saum unten
        naehte(F, F.y - 0.012, X)
        schmutz(F, 0.28 - 3.0 * (z - 0.850), s=9)
    rohr("wams", S, ts, 18, auf, 0.595, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.92)


def guertel():
    """Schwerer Ledergurt mit großer Schnalle, Beutel und Horn."""
    S = FORM["rumpf"]
    g = 0.030
    ts = tz([0.980 - g, 0.984 - g, 0.980 + g - 0.003, 0.980 + g], *RZ)

    def auf(t, w):
        i = np.abs(t - tz(0.980, *RZ)) * (RZ[1] - RZ[0])
        return rumpfauf(t, w) + 0.010 + np.where(i > g - 0.0015, 0.004, 0.014)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        y = F.y - F.m[1] / 2
        leder(F, RIEM, None, 0.0006, 0.55, 0.9, 91)
        naehte(F, np.abs(y) - 0.025, X)
        d = np.abs(np.abs(y) - 0.028)
        F.farbe = misch(F.farbe, np.array(RIEM) * 2.2 + 0.02, (1 - glatt(0.0, 0.006, d)) * 0.4)
        q = ((X / 0.058) % 1 - 0.5) * 0.058
        niete(F, np.where(np.abs(X) > 0.095, np.hypot(q, y), 1), 0.0060, ZIER)
        for xx in (0.052, 0.078):
            lo = 1 - glatt(0.002, 0.0036, np.hypot(X - xx, y))
            dunkel(F, lo, 0.9)
            F.h -= 0.002 * lo
        schnalle(F, X, y, 0.028, 0.030, 0.0048, (0.22, 0.20, 0.16))
        schmutz(F, 0.10 + 0.6 * np.abs(y), s=19)
    rohr("guertel", S, ts, 18, auf, 0.068, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


def tasche():
    """Beutel und ein kleines Trinkhorn am Gurt."""
    S = FORM["rumpf"]
    p, n, up = rahmen(S, 0.935, 1.90, 0.030)
    X = np.cross(up, n)
    v, f, uv, masse = quader(p, X, up, n, 0.098, 0.115, 0.042, 0.84)

    def malen(F):
        x, y = F.x - F.m[0] / 2, F.y - F.m[1] / 2
        leder(F, LEDER, None, 0.0006, 0.62, 0.9, 101)
        d = np.maximum(np.abs(x) - 0.046, np.abs(y) - 0.054)
        naehte(F, d + 0.004, x + y)
        F.farbe = misch(F.farbe, np.array(LEDER) * 2.0 + 0.02, (1 - glatt(0.0, 0.004, np.abs(d))) * 0.5)
        # Fellklappe am Deckel
        ky = y - (0.004 + 0.30 * np.abs(x))
        pelz(F, 103, FELL, 0.8, maske=glatt(-0.001, 0.001, ky))
        F.h += 0.0040 * glatt(-0.001, 0.001, ky)
        dunkel(F, np.exp(-np.clip(-ky, 0, 1) * 150) * (ky < 0), 0.75)
        naehte(F, ky - 0.008, x)
        riemen(F, x, y, 0.0095, RIEM, 0.0034, 105)
        schnalle(F, x, y + 0.014, 0.012, 0.009, 0.0024, ZIER)
        schmutz(F, -0.1 - y * 4, s=11)
    sammle("tasche", [(v, f, uv)], masse, malen, [koerpergewichte(p[None], "rumpf")[0]], 0.8)


def koeder():
    """Kleines Horn und eine Rollenschnur an der rechten Hüfte."""
    S = FORM["rumpf"]
    st, gw = [], []
    p, n, up = rahmen(S, 0.930, 4.30, 0.032)
    X = np.cross(up, n)
    # Horn: gekrümmter Schlauch in sechs Ringen
    H = 0.135
    prof = [(0.0, 0.010), (0.020, 0.018), (0.055, 0.028), (0.095, 0.032), (0.130, 0.036), (0.140, 0.030)]
    v, f, uv = [], [], []
    ax = up * 0.92 + X * -0.38
    for y, r in prof:
        c = p + ax * y + n * (0.010 + 0.030 * math.sin(y / H * 2.2))
        for k in range(8):
            a = TAU * k / 8
            v.append(c + (n * math.cos(a) + X * math.sin(a)) * r)
    m = len(prof)
    for a in range(m - 1):
        for k in range(8):
            f.append([a * 8 + k, a * 8 + (k + 1) % 8, (a + 1) * 8 + (k + 1) % 8, (a + 1) * 8 + k])
            uv.append([(k * 0.014, prof[a][0]), ((k + 1) * 0.014, prof[a][0]), ((k + 1) * 0.014, prof[a + 1][0]), (k * 0.014, prof[a + 1][0])])
    # Deckel
    f.append(list(range(8)))
    uv.append([(0.02 + k * 0.014, H + 0.012) for k in range(8)])
    V, F_, U = orient(np.array(v), f, uv)
    st.append((V, F_, U))
    gw.append(koerpergewichte(p[None], "rumpf")[0])

    def malen(F):
        y = F.y
        x = F.x
        # Horn: gelbliches Bein, versilberte Mundstückspange
        leder(F, (0.20, 0.17, 0.115), None, 0.0004, 0.55, 0.6, 111)
        F.farbe *= (1 + 0.22 * np.sin(y / 0.010 + 0.6 * np.sin(x * 90)))[..., None]
        band = kante(y - 0.028, 0.006, F.px) + kante(y - 0.108, 0.007, F.px)
        stahl(F, ZIER, band, 0.4, 113)
        F.h += 0.0016 * band
        riemen(F, y - 0.070, x, 0.014, RIEM, 0.0036, 115)
        deck = y > 0.132
        leder(F, LEDER_DUNKEL, deck, 0.0005, 0.6, 0.9, 117)
        schmutz(F, -0.1 - 0.2 * y, s=13)
    sammle("horn", st, (0.42, H + 0.02), malen, gw, 1.0)


def schnur():
    """Aufgerollte Seilringe am Gurt."""
    S = FORM["rumpf"]
    st, gw = [], []
    p, n, up = rahmen(S, 0.930, 5.05, 0.030)
    X = np.cross(up, n)
    for j, (yy, rr) in enumerate(((0.0, 0.036), (0.012, 0.040), (0.024, 0.037))):
        v, f, uv = [], [], []
        for k in range(12):
            a = TAU * k / 12
            c = p + up * (yy - 0.020) + (X * math.cos(a) + n * math.sin(a)) * 0.0
        # einfacher Ring: Torus in der Ebene X/n, leicht nach vorn versetzt
        seg = 12
        for k in range(seg):
            a = TAU * k / seg
            c = p + X * (0.062 + math.cos(a) * rr) + up * (yy + math.sin(a) * rr) + n * 0.008
            for kk in range(4):
                b = TAU * kk / 4
                v.append(c + (n * math.cos(b) + np.cross(up, X) * math.sin(b)) * 0.0075)
        for k in range(seg):
            a0 = (k % seg) * 4
            a1 = ((k + 1) % seg) * 4
            for kk in range(4):
                f.append([a0 + kk, a0 + (kk + 1) % 4, a1 + (kk + 1) % 4, a1 + kk])
                uv.append([(kk * 0.015, k * 0.02), ((kk + 1) * 0.015, k * 0.02), ((kk + 1) * 0.015, (k + 1) * 0.02), (kk * 0.015, (k + 1) * 0.02)])
        V, F_, U = orient(np.array(v), f, uv)
        st.append((V, F_, U))
        gw.append(koerpergewichte(p[None], "rumpf")[0])

    def malen(F):
        tuch(F, (0.12, 0.10, 0.07), None, 0.0026, 0.0005, 121, 0.3)
        # Wicklung quer
        q = F.y / 0.010
        ph = q - np.floor(q)
        F.h += 0.0018 * (1 - ph * 0.7)
        dunkel(F, np.exp(-ph * 10), 0.5)
        schmutz(F, 0.1, s=15)
    sammle("schnur", st, (0.24, 0.10), malen, gw, 1.0)


# ---------------------------------------------------------------- Arme

def armzeug():
    """Lederner Ärmel mit Fellstulpe und Armschiene."""
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.010), (0.25, 0.014), (0.36, 0.012), (0.365, 0.022), (0.48, 0.017), (0.487, 0.010),
                   (0.495, 0.010), (0.500, 0.020), (0.52, 0.026), (0.545, 0.018), (0.62, 0.020), (0.70, 0.016), (0.750, 0.026))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        return f(x) + 0.004 * np.exp(-((w - math.pi) / 0.35) ** 2) * glatt(0.49, 0.53, x) + 0.003 * np.sin(w * 4) * glatt(0.50, 0.55, x) * glatt(0.60, 0.54, x)

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        tuch(F, TUCH, None, 0.0034, 0.0005, 371, 0.3)
        falten(F, 0.0022, (28, 9, 9), 373)
        # Ellbogenflicken
        fleck(F, 0.045, 0.362, 0.036, 0.034, TUCH_DUNKEL, 383)
        # Fellstulpe über dem Ellbogen
        mf = glatt(0.495, 0.510, x) * glatt(0.560, 0.535, x)
        pelz(F, 385, FELL, 0.8, maske=mf)
        F.h += mf * 0.0055
        # lederner Unterarmschutz mit drei Riemen
        d2 = np.minimum(x - 0.560, 0.752 - x)
        ml = (d2 > 0.0) * 1.0 * (1 - mf)
        leder(F, LEDER_HELL, ml, 0.0006, 0.58, 0.9, 377)
        F.h += 0.0024 * ml * glatt(0.0, 0.004, d2)
        g = np.exp(-((w - math.pi) * 0.052 / 0.0035) ** 2) * (d2 > 0.010) * (1 - mf)
        F.h += 0.0028 * g
        F.farbe = misch(F.farbe, np.array(LEDER_HELL) * 1.8 + 0.01, g * 0.35)
        naehte(F, d2 - 0.008, F.x, ml, 0.010)
        for x0 in (0.600, 0.668, 0.730):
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
    """Dunkles Halstuch unter der Kapuze."""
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
        # Fellbesatz am Gesichtsrand: breiter Streifen, nach innen dunkel
        m = 1 - glatt(0.030, 0.075, d)
        pelz(F, 521, FELL, 1.0, maske=m)
        F.h += m * 0.0060
        naehte(F, d - 0.034, F.y, 1.0, 0.011)
        lederflicken(F, 0.52, 0.22, 0.036, 0.042, TUCH_DUNKEL, 523)
    haube(KAPPE, (0.095, 0.080, 0.058), extra)


def schulter():
    """Lederne Schulterplatte mit Fellrand auf der linken Schulter."""
    S = FORM["arm"]
    m = math.pi - 0.10
    st = [dict(von=0.262, bis=0.360, a0=0.032, a1=0.036, mitte=m, halb=1.40, k=dict(clavicle_l=0.10, upperarm_l=0.90)),
          dict(von=0.190, bis=0.292, a0=0.036, a1=0.048, mitte=m, halb=1.62, wolb=0.022, k=dict(clavicle_l=0.52, upperarm_l=0.48))]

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


# ---------------------------------------------------------------- Fellkragen und Stoff

def pelzkragen():
    """Schwerer Fellkragen über Schultern und Nacken."""
    def malen(F, w, s):
        pelz(F, 601, FELL, 1.0)
        # längere Zotteln zum Saum hin
        n = fbm(np.stack([F.u * 9.0, s * 4.0, F.u * 0], -1), 1.0, 3, 603)
        F.h += 0.006 * n * s
        F.farbe *= (1 + 0.25 * np.clip(n, -1, 1) * s)[..., None]
        # dunkler Saum
        d = F.y
        dunkel(F, 1 - glatt(0.0, 0.030, d), 0.55)
        # Fellbänder vorn
        for sx in (-1, 1):
            X = (F.u - 0.5) * 1.15
            riemen(F, np.hypot((X - sx * 0.11) * 0.7, d - 0.045) - 0.012, X, 0.010, RIEM, 0.003, 605)
        schmutz(F, 0.1 + 0.2 * s, s=7)
    ueberwurf(bemalung=malen, auf0=0.046, lang=0.66, name="pelzkragen", ss=(0.02, 0.18, 0.36, 0.56, 0.78, 1.0), nw=26, dichte=1.0,
              form=lambda s, w: 0.020 * s ** 1.6 + 0.008 * np.sin(9 * w) * s)


def rockschoesse():
    """Lederne Rockschöße mit Fransen."""
    def malen(F):
        t = 1 - F.q
        leder(F, LEDER, None, 0.0007, 0.66, 0.72, 221)
        n = fbm(np.stack([(F.u - 0.5) * 11, t * 0.6, t * 0], -1), 1.0, 3, 223)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0060 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0022, 14, 225)
        for u0 in (0.18, 0.38, 0.62, 0.82):
            X = (F.u - u0) * F.m[0]
            F.h += 0.0020 * glatt(-0.0008, 0.0008, X) * np.exp(-np.clip(X, 0, 1) * 60)
            dunkel(F, np.exp(-np.abs(X) * 300) * (X < 0.001), 0.5)
            naehte(F, X - 0.006, F.y)
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.026, 0.028, d)
        leder(F, RIEM, b, 0.0005, 0.6, 0.9, 227)
        F.h += 0.0022 * b
        naehte(F, d - 0.023, F.y)
        q = ((F.y / 0.06) % 1 - 0.5) * 0.06
        niete(F, np.where(F.y > 0.13, np.hypot(d - 0.014, q), 1), 0.0042, ZIER)
        schmutz(F, 0.42 * glatt(0.45, 1.0, t) + 0.02, s=27)
        saum(F, F.y, 0.085, 229, 8.0)
        for x, y, r, s in ((0.42, 0.15, 0.015, 1), (0.95, 0.13, 0.019, 2)):
            loch(F, x, y, r, 231 + s)
    schoss(malen)


def umhang_lang():
    """Langer, wettergegerbter Umhang mit Flicken und Moosflecken."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0042, 0.0006, 201, 0.45)
        n = fbm(np.stack([(F.u - 0.5) * (7.5 - 2.0 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0085 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        X = F.x - F.m[0] / 2
        for sx in (-0.13, 0.13):
            naehte(F, X - sx, F.y)
        d = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.014, 0.018, d))
        naehte(F, d - 0.016, F.y)
        # eingenähter Fellstreifen am Kragen
        mf = glatt(0.20, 0.24, F.y) * glatt(0.34, 0.30, F.y)
        pelz(F, 207, FELL, 0.9, maske=mf)
        F.h += mf * 0.0045
        # großer Flicken und ein kleiner
        q = np.maximum(np.abs(X - 0.15) / 0.070, np.abs(F.y - 0.86) / 0.090)
        m = 1 - glatt(0.97, 1.02, q + 0.05 * fbm(F.p, 50, 2, 3))
        leder(F, LEDER_DUNKEL, m, 0.0006, 0.62, 0.9, 211)
        F.h += 0.0022 * m
        naehte(F, (q - 0.90) * 0.070, X + F.y, 1.0, 0.012)
        # Moos-/Schmutzflecken
        n2 = fbm(F.p, 9.0, 3, 25)
        m2 = glatt(0.28, 0.60, n2) * glatt(0.35, 1.0, t)
        F.farbe = misch(F.farbe, np.array([0.036, 0.048, 0.026]), m2 * 0.55)
        schmutz(F, 0.40 * glatt(0.55, 1.0, t) + 0.05, (0.075, 0.062, 0.050), 27)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.16, 209, 7.5)
        saum(F, d + 0.012, 0.020, 213, 6)
        for x, y, r, s in ((0.20, 0.27, 0.020, 1), (0.52, 0.21, 0.026, 2), (0.35, 0.36, 0.012, 3), (0.66, 0.30, 0.015, 4)):
            loch(F, x, y, r, 215 + s)
    umhang(malen, 0.92, (0.200, 0.185), 0.020)


BAU = [("Beinzeug", beinzeug), ("Stiefel", stiefel), ("Wams", wams), ("Gürtel", guertel), ("Tasche", tasche), ("Horn", koeder),
       ("Schnur", schnur), ("Armzeug", armzeug), ("Handschuhe", haende), ("Kopf und Augen", kopf), ("Schal", schal), ("Kapuze", kapuze),
       ("Schulter", schulter), ("Fellkragen", pelzkragen), ("Rockschöße", rockschoesse), ("Umhang", umhang_lang)]

start("jaeger", BAU)
