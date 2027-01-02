"""Stabmönch -> assets/models/moench/

Erdbraune, geflickte Mönchskutte mit Stola, Seilgürtel und Knoten, fest geschnürte Kapuze
über dem Gesicht, geflickte Ärmel mit Lederstulpen, Wickelgamaschen und Stiefel,
kurze zerschlissene Schöße und Umhang.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

KUTTE = (0.068, 0.044, 0.024)       # erdbraune Kutte
DUNKEL = (0.046, 0.032, 0.021)
FLECK = (0.090, 0.068, 0.045)       # hellerer Flicken
STOLA = (0.225, 0.160, 0.072)       # ockerfarbene Stola
STOLA_D = (0.100, 0.030, 0.020)     # eingewebte dunkelrote Zeichen
LEDER = (0.062, 0.038, 0.022)
BINDE = (0.092, 0.078, 0.056)
SEIL = (0.190, 0.150, 0.092)        # Hanfseil
ZIER = (0.200, 0.155, 0.085)
BRONZE = (0.270, 0.170, 0.070)
MESSING = (0.215, 0.150, 0.070)
KOERPER.update(rumpf=-0.010, arme=0.022, beine=0.022, rock=0.12)


def borte(F, d, l, b, s=0):
    """Mattrote Webborte mit goldenen Zeichen. d = Abstand zur Mittellinie, l = Länge, b = halbe Breite."""
    m = kante(d, b, F.px)
    dunkel(F, (1 - glatt(b, b + 0.007, np.abs(d))) * (1 - m), 0.55)
    tuch(F, STOLA, m, 0.0026, 0.0005, 501 + s, 0.4)
    F.h += 0.0018 * m
    ab = glatt(-0.30, 0.15, fbm(F.p, 34.0, 3, 503 + s))
    gold = np.array(STOLA_D, np.float32)
    r = kante(np.abs(d) - b * 0.82, b * 0.07 + 0.0004, F.px)
    takt = b * 2.1
    i = np.floor(l / takt)
    q, y = (l / takt - i - 0.5) * takt / b, d / b
    # je Feld ein anderes Zeichen aus Strichen und Bögen
    a = np.mod(np.sin(i * 12.9898 + s) * 43758.5453, 1.0)
    z = np.minimum(np.abs(np.hypot(q, y) - 0.42), np.maximum(np.abs(q - (a - 0.5) * 0.5), np.abs(y) - 0.60))
    z = np.minimum(z, np.maximum(np.abs(y + (a - 0.5) * 0.9 + 0.6 * q * np.sign(a - 0.5)), np.abs(q) - 0.55))
    r = np.maximum(r, 1 - glatt(0.055, 0.11 + F.px / b * 0.6, z))
    F.farbe = misch(F.farbe, gold, r * m * ab * 0.85)
    F.h += 0.0006 * r * m * ab
    # abgeschabte Stellen in der Stola
    abg = glatt(0.35, 0.65, fbm(F.p, 46.0, 3, 507 + s)) * m
    F.farbe = misch(F.farbe, np.array(KUTTE, np.float32) * 0.8, abg * 0.5)
    return m


def fallfalten(F, u, f, laengs, staerke, s, stark=1.0, dunkler=0.32):
    n = fbm(np.stack([u * f, laengs, laengs * 0], -1), 1.0, 3, s)
    k = 1 - 2 * np.abs(n)
    F.h += staerke * k * stark
    F.farbe *= (1 + dunkler * np.clip(k, -1, 1) * stark)[..., None]


def glut(F, d, s=0):
    """Angesengte Kante: verkohlt, dazwischen letzte Glutfäden. d = Abstand zur Kante."""
    n = fbm(F.p, 26.0, 4, s)
    k = 1 - glatt(0.010, 0.085, d + 0.045 * n)
    F.farbe = misch(F.farbe, np.array([0.0065, 0.0055, 0.005]), k * 0.94)
    ri = np.exp(-(np.abs(fbm(F.p, 48.0, 3, s + 3)) / 0.035) ** 2) * k * (1 - glatt(0.0, 0.030, d + 0.02 * n))
    F.farbe = misch(F.farbe, np.array([0.30, 0.060, 0.012]), ri * 0.65)
    F.h -= 0.0012 * k * np.abs(n)


def fleck(F, x, y, b, h, farbe=None, s=0):
    """Aufgenähter Flicken mit umlaufender Naht."""
    farbe = FLECK if farbe is None else farbe
    q = np.maximum(np.abs(F.x - x) / b, np.abs(F.y - y) / h)
    m = 1 - glatt(0.95, 1.02, q + 0.05 * fbm(F.p, 55, 2, s))
    tuch(F, farbe, m, 0.0032, 0.0006, s, 0.4)
    F.h += 0.0014 * m
    naehte(F, (q - 0.90) * min(b, h), F.x + F.y, 1.0, 0.011)
    return m


# ---------------------------------------------------------------- Beine

def beinzeug():
    """Zerzauste Hose ueber Wickelgamaschen bis zum Knoechel (unter den kurzen Schoessen sichtbar)."""
    S = FORM["bein"]
    xs = [0.985, 0.85, 0.66, 0.58, 0.52, 0.505, 0.500, 0.42, 0.30, 0.17, 0.082]
    f = reihe(xs, [0.005, 0.012, 0.012, 0.011, 0.010, 0.012, 0.007, 0.008, 0.007, 0.008, 0.015])
    zs = xs

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.004 * glatt(0.493, 0.502, z) * glatt(0.515, 0.504, z)

    def malen(F):
        z = 0.985 - 0.903 * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        tuch(F, KUTTE, None, 0.0034, 0.0005, 301, 0.3)
        falten(F, 0.0042, (14, 14, 40), 303)
        fleck(F, F.m[0] * 0.58, 0.72, 0.042, 0.052, FLECK, 305)
        # aufgerissene Hosenkante ueber den Wickeln
        ris = glatt(-0.001, 0.001, 0.500 + 0.018 * np.sin(X * 95 + 0.8) + 0.012 * fbm(F.p, 40, 2, 7) - z)
        F.farbe = misch(F.farbe, np.array(DUNKEL) * 0.7, ris * 0.7)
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
    """Abgetretener Lederstiefel mit Lederkappe und Schnalle."""
    def malen(F, w, y):
        leder(F, LEDER, None, 0.0007, 0.62, 0.9, 331)
        falten(F, 0.0022, (15, 15, 30), 333)
        q = np.maximum(np.abs(F.x - 0.10) / 0.050, np.abs(y + 0.085) / 0.038)
        m = 1 - glatt(0.95, 1.02, q)
        leder(F, (0.050, 0.033, 0.022), m, 0.0005, 0.7, 0.9, 335)
        F.h += 0.0016 * m
        naehte(F, (q - 0.9) * 0.04, F.x + y, 1.0, 0.010)
        # verstaerkte Lederkappe mit Naht
        v = glatt(-0.108, -0.122, y)
        leder(F, (0.046, 0.030, 0.020), v, 0.0005, 0.55, 0.9, 337)
        F.h += v * 0.0040
        g = np.exp(-((F.x - 0.10) / 0.0035) ** 2) * v
        F.h += 0.0020 * g
        F.farbe = misch(F.farbe, np.array([0.115, 0.092, 0.066]), g * 0.4)
        rand = np.exp(-((y + 0.108) / 0.004) ** 2) * v
        F.farbe = misch(F.farbe, np.array([0.105, 0.082, 0.058]), rand * 0.5)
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


def kutte():
    S = FORM["rumpf"]
    ts = tz([0.845, 0.92, 0.985, 1.05, 1.12, 1.20, 1.29, 1.36, 1.42], *RZ)
    H = 1.42 - 0.845

    def auf(t, w):
        return rumpfauf(t, w) + 0.004 + 0.003 * np.sin(5 * w + 1)

    def malen(F):
        z = 0.845 + H * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        tuch(F, KUTTE, None, 0.0036, 0.0006, 511, 0.25)
        n = fbm(np.stack([np.sin(w) * 1.5, np.cos(w) * 1.5, z * 1.1], -1), 3.0, 3, 513)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0060 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0020, (16, 16, 30), 515)
        # uebereinandergeschlagene Vorderteile
        d = X + 0.42 * (z - 1.18)
        vo = np.abs(X) < 0.25
        F.h += 0.0030 * glatt(-0.001, 0.001, d) * np.exp(-np.clip(d, 0, 1) * 50) * vo
        dunkel(F, np.exp(-np.abs(d) * 260) * (d < 0.001) * vo, 0.6)
        naehte(F, np.where(vo, d - 0.010, 1), z)
        # Stola: zwei breite Baender ueber die Schultern, vorn herunterhaengend
        for sg in (-1, 1):
            sb = np.where(vo, X - sg * (0.062 + 0.06 * np.clip(z - 1.15, 0, 1)), 1.0)
            borte(F, sb, z + 0.3 * sg, 0.036, 3 + sg)
            # Fransen am unteren Ende der Stola
            fr = (z < 0.875) * kante(np.abs(X - sg * 0.062) - 0.038, 0.004, F.px)
            F.farbe = misch(F.farbe, np.array(STOLA, np.float32) * 0.8, fr * 0.7)
        # Flicken und abgewetzte Stellen
        fleck(F, F.m[0] * 0.68, 0.25, 0.055, 0.050, FLECK, 523)
        fleck(F, F.m[0] * 0.36, 0.44, 0.040, 0.036, np.array(FLECK) * 0.8, 527)
        fleck(F, F.m[0] * 0.82, 0.52, 0.034, 0.030, FLECK, 529)
        # Rueckennaht
        naehte(F, np.abs(X) - 0.20, z, 1.0, 0.012)
        schmutz(F, 0.05 - 2.0 * (z - 0.845), (0.055, 0.046, 0.034), 9)
    rohr("kutte", S, ts, 18, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.92)


def guertel():
    """Hanfseil als Guertel, vorn verknotet, zwei Enden haengen herab."""
    S = FORM["rumpf"]
    zs = [0.955, 0.960, 0.980, 1.000, 1.020, 1.030]
    f = reihe(zs, [0.008, 0.022, 0.028, 0.024, 0.022, 0.008])
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpfauf(t, w) + f(z)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        y = F.y - 0.038
        w = F.u * TAU
        tuch(F, SEIL, None, 0.0030, 0.0005, 521, 0.4)
        # Seilstrang: schraeg laufende Windungen
        q = (F.y + X * 0.55) / 0.024
        ph = q - np.floor(q)
        F.h += 0.0045 * (1 - ph * 0.7) * (ph > 0.04)
        dunkel(F, np.exp(-ph * 10) * (ph < 0.28), 0.65)
        F.farbe *= (1 + 0.24 * np.sin(ph * TAU))[..., None]
        # Knoten vorn
        dn = np.hypot(X / 0.050, y / 0.034)
        kn = 1 - glatt(0.55, 1.05, dn + 0.25 * fbm(F.p, 40, 2, 3))
        F.h += 0.011 * kn * (1 - 0.35 * dn)
        F.farbe = misch(F.farbe, np.array(SEIL, np.float32) * 1.25, kn * 0.5)
        dunkel(F, (1 - glatt(0.0, 0.09, np.abs(dn - 0.74))) * kn, 0.35)
        # zwei herabhaengende Seilenden mit Knoten am Schluss
        for sx in (-1, 1):
            xx = X - sx * 0.030 - 0.008 * np.sin(y * 85 * sx)
            yy = y + 0.058
            se = kante(xx, 0.0105, F.px) * (yy > 0.020) * (yy < 0.155)
            tuch(F, SEIL, se, 0.0026, 0.0005, 525 + sx, 0.4)
            qq = (yy * 3.0 + sx * 0.3) / 0.021
            pp = qq - np.floor(qq)
            F.h += 0.0042 * se * (1 - pp * 0.7)
            dunkel(F, se * np.exp(-pp * 9) * (pp < 0.3), 0.55)
            # Knoten am Ende der Seile
            ke = np.hypot(xx, (yy - 0.150) / 0.8) - 0.013
            mk = 1 - glatt(-0.002, 0.002, ke)
            F.h += 0.007 * mk
            F.farbe = misch(F.farbe, np.array(SEIL, np.float32) * 1.2, mk * 0.5)
            schmutz(F, 0.05 + 0 * yy, (0.05, 0.042, 0.032), 7)
    rohr("guertel", S, ts, 18, auf, 0.086, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.95)


def amulett():
    """Kleines Holz-Amulett mit Schnur auf der Brust."""
    S = FORM["rumpf"]
    p, n, up = rahmen(S, 1.300, 0.0, 0.030)
    X = np.cross(up, n)
    v, f, uv, masse = quader(p, X, up, n, 0.050, 0.062, 0.014, 0.82)

    def malen(F):
        x, y = F.x - F.m[0] / 2, F.y - F.m[1] / 2
        leder(F, (0.105, 0.072, 0.040), None, 0.0007, 0.6, 0.9, 141)
        q = np.maximum(np.abs(x) / 0.021, np.abs(y) / 0.026)
        m = 1 - glatt(0.92, 1.04, q)
        dunkel(F, (1 - m), 0.65)
        F.h += 0.0030 * m
        # eingeritztes Rad/Sonnenzeichen
        r = np.hypot(x, y)
        a = np.arctan2(y, x)
        for d in (r - 0.013, np.where(r < 0.013, np.abs(np.sin(a * 4)) * r - 0.0009, 1)):
            g = 1 - glatt(0.0008, 0.0018, np.abs(d))
            dunkel(F, g, 0.6)
            F.h -= 0.0010 * g
        schmutz(F, -0.1 - y * 2, s=13)
    sammle("amulett", [(v, f, uv)], masse, malen, [koerpergewichte(p[None], "rumpf")[0]], 0.9)


# ---------------------------------------------------------------- Arme

def aermel():
    """Geflickter Kuttenaermel mit Lederstulpe am Handgelenk."""
    S = FORM["arm"]
    xs = [0.16, 0.25, 0.34, 0.345, 0.415, 0.42, 0.492, 0.498, 0.57, 0.655, 0.70, 0.735, 0.748]
    f = reihe(xs, [0.010, 0.015, 0.012, 0.022, 0.020, 0.010, 0.011, 0.021, 0.022, 0.018, 0.020, 0.023, 0.006])
    ts = ta(xs)

    def auf(t, w):
        x = 0.13 + 0.65 * t
        return f(x) + 0.004 * np.exp(-((w - math.pi) / 0.4) ** 2) * glatt(0.49, 0.53, x)

    def malen(F):
        x = 0.16 + 0.588 * F.q
        w = F.u * TAU
        tuch(F, KUTTE, None, 0.0034, 0.0005, 371, 0.3)
        falten(F, 0.0024, (28, 9, 9), 373)
        # Ellbogenflicken und Aermelflicken
        fleck(F, F.m[0] * 0.40, 0.37, 0.040, 0.036, FLECK, 375)
        fleck(F, F.m[0] * 0.78, 0.58, 0.032, 0.030, np.array(FLECK) * 0.85, 377)
        # Stulpe am Handgelenk aus Leder
        d2 = np.minimum(x - 0.700, 0.748 - x)
        leder(F, LEDER, (d2 > 0.0) * 1.0, 0.0006, 0.6, 0.9, 379)
        naehte(F, np.where(d2 > 0.0, x - 0.706, 1), F.x)
        # Lederriemen am Oberarm und ueber der Stulpe
        for x0 in (0.352, 0.720):
            riemen(F, x - x0, F.x, 0.0080, LEDER, 0.0036, 381)
            schnalle(F, F.x - F.m[0] * 0.16, x - x0, 0.0085, 0.0095, 0.0022, ZIER)
        # Ellbogenflicken
        schmutz(F, -0.15 + 0 * x, s=13)
    rohr("aermel", S, ts, 10, auf, 0.588, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def unterarm():
    """Lederne Stulpe ueber dem Handgelenk."""
    S = FORM["arm"]
    xs = [0.725, 0.735, 0.756, 0.762]
    f = reihe(xs, [0.008, 0.016, 0.015, 0.005])
    ts = ta(xs)

    def malen(F):
        x = 0.72 + 0.045 * F.q
        leder(F, LEDER, None, 0.0006, 0.58, 0.9, 561)
        naehte(F, x - 0.746, F.x)
        riemen(F, x - 0.738, F.x, 0.0050, (0.045, 0.030, 0.020), 0.0028, 563)
        schmutz(F, 0.10 + 0 * x, (0.05, 0.043, 0.036), 5)
    rohr("unterarm", S, ts, 8, lambda t, w: f(0.13 + 0.65 * t), 0.075, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.85)


def haende():
    handschuh(LEDER, 0.0030)


# ---------------------------------------------------------------- Kopf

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
    braue = 0.012 * np.exp(-((z - 1.715 - 0.10 * np.abs(x)) / 0.013) ** 2) * (np.abs(x) < 0.075)
    auge = -0.010 * np.exp(-((np.abs(x) - 0.036) / 0.022) ** 2 - ((z - 1.690) / 0.015) ** 2)
    wange = 0.007 * np.exp(-((np.abs(x) - 0.050) / 0.020) ** 2 - ((z - 1.650) / 0.022) ** 2)
    kinn = 0.012 * np.exp(-(x / 0.026) ** 2 - ((z - 1.572) / 0.020) ** 2)
    mund = 0.004 * np.exp(-(x / 0.030) ** 2 - ((z - 1.605) / 0.010) ** 2)
    return np.stack([x, y - nase - braue - auge - wange - kinn - mund + tief, z + 0 * x], -1)


def kragen():
    """Grober Kragen aus der Kutte, mit Kordel zusammengezogen."""
    S = FORM["hals"]
    zs = [1.455, 1.495, 1.535, 1.575, 1.600]
    f = reihe([1.45, 1.49, 1.54, 1.60, 1.62], [0.040, 0.032, 0.026, 0.022, 0.018])
    ts = tz(zs, 1.46, 1.68)

    def malen(F):
        z = 1.455 + 0.145 * F.q
        w = F.u * TAU
        tuch(F, KUTTE, None, 0.0036, 0.0005, 361, 0.35)
        falten(F, 0.0038, (10, 10, 44), 363)
        # Kordelzug um den Hals
        for z0 in (1.512, 1.522):
            d = z - z0 - 0.004 * np.sin(w * 2)
            m = kante(d, 0.0045, F.px)
            tuch(F, SEIL, m, 0.0026, 0.0005, 365, 0.4)
            F.h += 0.0030 * m
            dunkel(F, kante(d, 0.0045, F.px + 0.002) * (1 - kante(d, 0.0030, F.px)), 0.55)
        schmutz(F, 0.10 - 1.2 * (z - 1.455), (0.055, 0.046, 0.034), 7)
    rohr("kragen", S, ts, 12, lambda t, w: f(1.46 + 0.22 * t), 0.150, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.9)


def kapuze():
    def rand(F, s, d):
        # Kordel rings um die Gesichtsoeffnung
        kd = d - 0.018
        m = kante(kd, 0.0070, F.px)
        tuch(F, SEIL, m, 0.0026, 0.0005, 21, 0.4)
        F.h += 0.0034 * m
        dunkel(F, kante(kd, 0.0070, F.px + 0.002) * (1 - kante(kd, 0.0040, F.px)), 0.5)
        # Flicken auf der Haube
        fleck(F, F.m[0] * 0.34, 0.24, 0.042, 0.046, FLECK, 23)
    haube(np.array(KUTTE) * 0.92, (0.10, 0.072, 0.044), rand)


def mantel():
    """Langer Überwurf mit roter Borte, bis über die Oberarme."""
    def malen(F, w, s):
        tuch(F, np.array(KUTTE) * 0.90, None, 0.0038, 0.0006, 591, 0.25)
        n = fbm(np.stack([np.sin(w) * 1.3, np.cos(w) * 1.3, s * 0.35], -1), 3.2, 3, 593)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0075 * k * glatt(0.05, 0.4, s)
        F.farbe *= (1 + 0.34 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 22, 595)
        # schmaler Lederbesatz am Rand statt Borte
        br = kante(F.y - 0.028, 0.011, F.px)
        leder(F, LEDER, br, 0.0005, 0.6, 0.9, 31)
        F.h += 0.0022 * br
        naehte(F, F.y - 0.040, F.x)
        fleck(F, F.m[0] * 0.62, 0.20, 0.040, 0.032, FLECK, 33)
        schmutz(F, 0.02 + 0.25 * s, (0.055, 0.046, 0.034), 7)
        X = (F.u - 0.5) * 1.15
        # Fibel mit Kette
        for sx in (-1, 1):
            r = np.hypot(X - sx * 0.046, F.y - 0.215)
            niete(F, r, 0.0165, BRONZE)
            niete(F, r, 0.0070, (0.07, 0.009, 0.007))
        for c, h0 in ((0.012, 0.215), (0.026, 0.210)):
            ke = np.abs(F.y - h0 + c * (1 - (X / 0.034) ** 2))
            m = (ke < 0.0030) * (np.abs(X) < 0.034) * (np.abs(((X / 0.0062) % 1) - 0.5) < 0.40)
            auftragen(F, m, np.full(F.u.shape + (3,), 0.24, np.float32) * np.array([1, 0.72, 0.36], np.float32), 0.003, 0.4, 0.9)
    ueberwurf(bemalung=malen, auf0=0.034, lang=1.17, name="mantel", ss=(0.02, 0.18, 0.36, 0.54, 0.72, 0.88, 1.0), nw=26, form=lambda s, w: 0.016 * s ** 2 + 0.006 * np.sin(11 * w) * s ** 2)


# ---------------------------------------------------------------- Stoff

def rock():
    masse = (1.70, 0.60)

    def malen(F):
        t = 1 - F.q
        tuch(F, KUTTE, None, 0.0040, 0.0006, 601, 0.25)
        fallfalten(F, F.u - 0.5, 17, t * 0.55, 0.0090, 603, glatt(0.0, 0.12, t) * 1.0, 0.34)
        falten(F, 0.0026, 13, 605)
        d = np.minimum(F.x, F.m[0] - F.x)
        # Lederbesatz an den Seitenkanten und Seitenschlitze
        b = 1 - glatt(0.020, 0.024, d)
        leder(F, LEDER, b, 0.0005, 0.6, 0.9, 621)
        F.h += 0.0022 * b
        naehte(F, d - 0.018, F.y)
        for u0 in (0.26, 0.74):
            naehte(F, (F.u - u0) * F.m[0], F.y)
        # Flicken
        fleck(F, 0.52, 0.30, 0.058, 0.066, FLECK, 607)
        fleck(F, 0.98, 0.22, 0.046, 0.052, np.array(FLECK) * 0.82, 609)
        fleck(F, 0.78, 0.12, 0.036, 0.034, FLECK, 611)
        schmutz(F, 0.55 * glatt(0.40, 1.0, t), (0.050, 0.042, 0.030), 27)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.070, 613, 8.0)
        for x, y, r, s0 in ((0.64, 0.13, 0.016, 1), (1.06, 0.14, 0.019, 2), (0.86, 0.24, 0.011, 3)):
            loch(F, x, y, r, 615 + s0)
    # Kurze Schoesse: bis knapp unters Knie, vorn offen
    schoss(malen, z=0.955, auf=0.008, winkel=0.36, lang=0.56, weit=0.135, sp=10, ze=5, masse=masse, fein=(16, 8), dichte=0.80)


def angesengter_umhang():
    def malen(F):
        t = 1 - F.q
        tuch(F, np.array(KUTTE) * 0.86, None, 0.0040, 0.0006, 621, 0.4)
        fallfalten(F, F.u - 0.5, 8, t * 0.5, 0.0085, 623)
        falten(F, 0.0030, 11, 625)
        # verblasstes Aschezeichen
        X, Y = F.x - F.m[0] / 2, F.y - 0.52
        r, a = np.hypot(X, Y), np.arctan2(Y, X)
        d = np.minimum(np.abs(r - 0.120), np.abs(r - 0.104))
        d = np.minimum(d, np.where((r > 0.104) & (r < 0.120), np.abs(np.sin(a * 12)) * r / 12, 1))
        d = np.minimum(d, np.where(r < 0.104, np.abs(np.abs(X) * 0.866 + Y * 0.5 - 0.052) , 1))
        d = np.minimum(d, np.where(r < 0.104, np.abs(Y + 0.052), 1))
        d = np.minimum(d, np.abs(r - 0.026))
        for k in range(12):
            b = TAU * k / 12
            u = X * math.cos(b) + Y * math.sin(b)
            q = np.abs(-X * math.sin(b) + Y * math.cos(b)) + 0.10 * np.clip(u - 0.125, 0, 1)
            d = np.minimum(d, np.where((u > 0.126) & (u < (0.170 if k % 2 else 0.150)), q, 1))
        m = (1 - glatt(0.0016, 0.0034, d)) * glatt(-0.30, 0.20, fbm(F.p, 26.0, 4, 77) + 0.05)
        F.farbe = misch(F.farbe, np.array([0.185, 0.030, 0.018]), m * 0.95)
        e = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.014, 0.018, e))
        naehte(F, e - 0.016, F.y)
        schmutz(F, 0.25 * glatt(0.4, 0.9, t), (0.045, 0.040, 0.035), 25)
        glut(F, F.y - 0.06, 627)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.19, 629, 8.5)
        saum(F, e + 0.010, 0.022, 631, 6)
        for x, y, r0, s in ((0.18, 0.26, 0.026, 1), (0.55, 0.22, 0.030, 2), (0.40, 0.27, 0.014, 3), (0.66, 0.36, 0.018, 4)):
            loch(F, x, y, r0, 633 + s)
    umhang(malen, 0.74, (0.180, 0.150), 0.004)


BAU = [("Beinzeug", beinzeug), ("Stiefel", schuhwerk), ("Kutte", kutte), ("Handschuhe", haende), ("Ärmel", aermel), ("Stulpen", unterarm), ("Seilgürtel", guertel),
       ("Amulett", amulett), ("Kragen", kragen), ("Kopf und Augen", kopf), ("Mantel", mantel), ("Kapuze", kapuze), ("Schöße", rock), ("Umhang", angesengter_umhang)]

start("moench", BAU)
