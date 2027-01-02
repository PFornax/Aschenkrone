"""Steingargoyle -> assets/models/gargoyle/

Gemeisselter Steinwaechter: wuchtiger Plattenkoerper aus verwittertem, bemoostem Graugestein,
gehoernter Steinschaedel mit Fratze und gluehenden Augen, gebrochene Fluegelansaetze und
Stachelkamm am Ruecken, steinerne Faeuste. Dazu ein zerlumpter, bemooster Steintabard und
ein kurzer Fetzenumhang.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

STEIN = (0.108, 0.110, 0.106)
STEIN_HELL = (0.182, 0.184, 0.174)
STEIN_D = (0.034, 0.036, 0.035)
MOOS = (0.052, 0.076, 0.026)
MOOS_HELL = (0.108, 0.152, 0.042)
LUMPE = (0.088, 0.090, 0.084)
LUMPE_D = (0.040, 0.042, 0.038)
GLUT = (0.62, 0.28, 0.06)
KOERPER.update(rumpf=0.045, arme=0.034, beine=0.030)


def stufen(*paare):
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


def stein(F, maske=None, s=0, hell=1.0, moos_menge=0.40):
    """Verwitterter Graugestein: Koernung, Risse, helle Flechten, Moos in den Fugen."""
    p = F.p
    grob = fbm(p, 5.0, 4, s + 3)
    mittel = fbm(p, 18.0, 4, s + 5)
    fein = fbm(p, 70.0, 3, s + 7)
    korn = fbm(p, 200.0, 2, s + 19)
    riss = zellen(p, 17.0, s + 11)
    r2 = zellen(p, 46.0, s + 13)
    c = np.asarray(STEIN, np.float32) * (0.70 + 0.42 * (grob * 0.5 + 0.5) + 0.24 * mittel + 0.12 * fein + 0.16 * korn)[..., None] * hell
    # warme und kuehle Gesteinsadern
    c = misch(c, np.array([0.128, 0.112, 0.092], np.float32) * hell, glatt(0.10, 0.55, -mittel + 0.3 * grob) * 0.45)
    c = misch(c, np.asarray(STEIN_HELL, np.float32) * hell, glatt(0.18, 0.62, mittel + 0.30 * fein) * 0.40)
    # Flechten (matte, helle Flecken)
    fle = glatt(0.32, 0.74, fbm(p, 28.0, 3, s + 17)) * 0.30
    c = misch(c, np.array([0.205, 0.218, 0.185], np.float32) * hell, fle)
    rr = np.maximum(1 - glatt(0.0, 0.042, riss), 0.60 * (1 - glatt(0.0, 0.030, r2)))
    h = 0.0028 * grob + 0.0012 * mittel + 0.0005 * fein + 0.0004 * korn - 0.0036 * rr
    c = c * (1 - 0.72 * rr)[..., None]
    # dunkle Koernung
    spk = glatt(0.50, 0.90, fbm(p, 130.0, 2, s + 23))
    c = c * (1 - 0.22 * spk)[..., None]
    mm = np.clip(rr * glatt(0.02, 0.55, grob + 0.35 * mittel) * moos_menge * 2.6, 0, 1)
    c = misch(c, np.asarray(MOOS, np.float32) * (0.8 + 0.4 * fein)[..., None], mm * 0.88)
    h += 0.0014 * mm
    # abgeplatzte helle Kanten
    ab = glatt(0.58, 0.86, -grob + 0.3 * mittel)
    c = misch(c, np.asarray(STEIN_HELL, np.float32) * 1.20 * hell, ab * 0.38)
    return auftragen(F, maske, c, h, 0.94 - 0.22 * rr + 0.05 * fein, 0.0)


def moos(F, maske=None, s=0):
    p = F.p
    n = fbm(p, 40.0, 4, s + 3)
    fein = fbm(p, 115.0, 2, s + 7)
    flock = glatt(0.05, 0.75, n + 0.35 * fein)
    c = np.asarray(MOOS, np.float32) * (0.68 + 0.55 * (n * 0.5 + 0.5) + 0.30 * fein)[..., None]
    c = misch(c, np.asarray(MOOS_HELL, np.float32), flock * 0.50)
    return auftragen(F, maske, c, 0.0036 * n + 0.0012 * fein + 0.0020, 0.96, 0.0)


def schnitz(F, d, s=0, tiefe=0.0040, breite=0.007, hell=0.30):
    """Eingemeisselte Furche/Rille. d = Abstand zur Linie."""
    m = 1 - glatt(breite * 0.55, breite * 1.20, np.abs(d))
    r = np.exp(-(np.abs(d) / breite) ** 2)
    F.h -= tiefe * m
    dunkel(F, r * 0.85, 0.75)
    F.farbe = misch(F.farbe, np.asarray(STEIN_HELL) * hell * 2.0, glatt(breite * 1.1, breite * 2.0, np.abs(d)) * 0.30)
    return m


def horn(name, a, b, mitte, rw0, rt0, rw1, rt1, malen, s=0, n=8, seg=10, knochen=None):
    """Gebogenes, kantiges Horn/Fluegelstueck: breiter als dick, laeuft zur Spitze aus."""
    a, b, m = np.array(a, float), np.array(b, float), np.array(mitte, float)
    ts = np.linspace(0, 1, seg + 1)
    pfad = np.array([(1 - t) ** 2 * a + 2 * (1 - t) * t * m + t * t * b for t in ts])
    P = np.zeros((seg + 1, n + 1, 3))
    for i, t in enumerate(ts):
        tan = (1 - t) * 2 * (m - a) + t * 2 * (b - m)
        tan = tan / np.linalg.norm(tan)
        u = np.cross(tan, [0, 0, 1.0])
        if np.linalg.norm(u) < 0.2:
            u = np.cross(tan, [0, 1.0, 0])
        u = u / np.linalg.norm(u)
        v = np.cross(tan, u)
        w_ = rw0 + (rw1 - rw0) * t ** 0.8
        d_ = rt0 + (rt1 - rt0) * t ** 0.8
        for j in range(n + 1):
            ang = TAU * j / n
            P[i, j] = pfad[i] + (u * math.cos(ang) * w_ + v * math.sin(ang) * d_)
    breite, hoehe = 0.30, 0.55
    v, f, uv = gitter(P, ts, np.linspace(0, 1, n + 1), breite, hoehe, True, False)
    teil(name, v, f, uv, fest(len(v), **(knochen or dict(spine_03=1.0))), (breite, hoehe), malen, dichte=0.9)


# ---------------------------------------------------------------- Beine

def beinzeug():
    """Wuchtige Steinsaeulen mit gemeisselten Baendern und kantigen Knien."""
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.008), (0.90, 0.030), (0.80, 0.024), (0.795, 0.036), (0.72, 0.028), (0.64, 0.034),
                   (0.60, 0.030), (0.595, 0.014), (0.52, 0.016), (0.515, 0.040), (0.47, 0.032), (0.40, 0.030),
                   (0.36, 0.038), (0.345, 0.030), (0.24, 0.028), (0.18, 0.036), (0.155, 0.028), (0.085, 0.040))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        knie = np.exp(-((z - 0.525) / 0.045) ** 2)
        schiene = glatt(0.585, 0.60, z) * glatt(0.42, 0.40, z)
        return f(z) + 0.016 * knie * vorn(w) ** 2 + 0.012 * schiene * vorn(w) ** 2 + 0.006 * np.abs(np.sin(w * 2 + 0.4))

    def malen(F):
        z = 0.985 - 0.903 * F.q
        w = F.u * TAU
        stein(F, None, 301, 1.0, 0.35)
        # Kniescheibe als vorstehender Block
        kn = np.exp(-(((z - 0.525) / 0.045) ** 2 + ((w - math.pi) / 0.62) ** 2))
        F.h += 0.0070 * kn
        schnitz(F, np.maximum(np.abs(z - 0.60), np.abs(z - 0.46)) * 0 - 1.0, 303) if False else None
        # Fugen ueber und unter dem Knie
        for z0 in (0.598, 0.455, 0.335, 0.165):
            schnitz(F, z - z0 + 0.004 * np.sin(w * 4), 301 + int(z0 * 100), 0.0036, 0.007)
        # Schienbeinplatte: eingemeisselte Mittellinie
        sch = (z < 0.585) * (z > 0.42)
        schnitz(F, (w - math.pi) * 0.060, 305, 0.0030, 0.004)
        # Abrieb und Moos unten
        mm = glatt(0.30, 0.08, z) * (0.45 + 0.55 * fbm(F.p, 20.0, 3, 41))
        moos(F, glatt(0.30, 0.70, mm), 307)
        schmutz(F, 0.26 - 2.2 * (z - 0.28), (0.032, 0.033, 0.030), 21)
        F.rau = np.clip(F.rau, 0.88, 1)
    rohr("beinzeug", S, tb(zs), 12, auf, 0.903, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def fuesze():
    """Breite Steinpranken mit drei Klauenzehen."""
    def malen(F, w, y):
        stein(F, None, 331, 0.98, 0.45)
        # Klauen: drei Zehen mit scharfen Graten
        for xx in (0.048, 0.092, 0.136):
            d = np.abs(F.x - xx - 0.10 * (y + 0.10))
            m = np.exp(-(d / 0.014) ** 2) * glatt(-0.02, -0.10, y)
            F.h += 0.0070 * m
            F.farbe = misch(F.farbe, np.asarray(STEIN_HELL) * 1.15, m * 0.45)
            dunkel(F, np.exp(-((np.abs(d) - 0.017) / 0.006) ** 2) * glatt(-0.03, -0.10, y), 0.7)
        # Ferse und Sohlenrand
        dunkel(F, glatt(0.55, 0.15, y), 0.35)
        mm = glatt(-0.02, -0.13, y) * (0.5 + 0.5 * fbm(F.p, 26.0, 3, 43))
        moos(F, glatt(0.35, 0.75, mm), 333)
        schmutz(F, 0.55 - 0.55 * glatt(0.6, 2.2, np.minimum(w, TAU - w)), (0.034, 0.035, 0.032), 23)
    schuh(malen, 0.008, 0.136)


# ---------------------------------------------------------------- Rumpf

def bruststein():
    """Breiter Steinbrustkorb mit schweren Platten, gemeisseltem Gurtband und Rueckenkamm."""
    S = FORM["rumpf"]
    zs = [0.840, 0.90, 0.97, 1.04, 1.11, 1.18, 1.26, 1.33, 1.40, 1.448]
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        brust = glatt(1.08, 1.16, z) * glatt(1.43, 1.36, z) * vorn(w) ** 1.4
        bauch = glatt(1.05, 0.95, z) * glatt(0.86, 0.92, z)
        kamm = np.zeros_like(np.asarray(w, float))
        for z0 in (0.96, 1.05, 1.14, 1.23, 1.32):
            kamm = np.maximum(kamm, np.exp(-((z - z0) / 0.026) ** 2))
        return rumpfauf(t, w) + 0.030 + 0.030 * brust + 0.012 * bauch + 0.020 * kamm * (1 - vorn(w)) ** 3

    def malen(F):
        z = 0.840 + (1.445 - 0.840) * F.q
        w = F.u * TAU
        stein(F, None, 501, 1.0, 0.35)
        # grosse Brustplatte: gemeisselte Umrandung
        bd = np.minimum(np.minimum(z - 1.10, 1.40 - z), (0.5 - np.abs(F.u - 0.50) * 0.0) * 0 + 9)
        X = (F.u - 0.5) * F.m[0]
        rand = np.minimum(np.minimum(z - 1.095, 1.405 - z), 0.115 - np.abs(X))
        schnitz(F, rand, 503, 0.0040, 0.008)
        F.h += 0.0050 * glatt(0.0, 0.006, rand) * vorn(w) ** 1.0
        # Gurtband mit grosser Steinschnalle
        for z0 in (0.955, 1.015):
            schnitz(F, z - z0, 505 + int(z0 * 100), 0.0040, 0.007)
        bd2 = np.maximum(np.abs(X) / 0.052, np.abs(z - 0.985) / 0.030)
        ring = np.abs(bd2 - 1.0)
        schnitz(F, ring * 0.04, 509, 0.0042, 0.006)
        F.h += 0.0060 * (1 - glatt(0.75, 1.0, bd2))
        # Rippen-/Brustmuskel-Fugen
        for z0 in (1.14, 1.20, 1.26):
            schnitz(F, (z - (z0 + 0.030 * np.cos((w - math.pi)))) * 0.8, 511 + int(z0 * 100), 0.0030, 0.005)
        # Wirbelkamm am Ruecken
        for z0 in (0.96, 1.05, 1.14, 1.23, 1.32):
            d = np.hypot((z - z0) / 0.026, (1 - vorn(w)) * 1.4)
            F.h += 0.0075 * np.exp(-d * d)
            F.farbe = misch(F.farbe, np.asarray(STEIN_HELL) * 1.1, np.exp(-d * d) * 0.4)
        # Moos auf Schultern und im Nacken
        mm = glatt(1.34, 1.43, z) * (0.4 + 0.6 * fbm(F.p, 16.0, 3, 21)) + glatt(0.40, 0.85, fbm(F.p, 12.0, 3, 27)) * (1 - vorn(w)) ** 2 * 0.9
        moos(F, glatt(0.28, 0.66, mm), 521)
        schmutz(F, 0.24 - 2.0 * (z - 0.84), (0.032, 0.033, 0.030), 9)
        F.rau = np.clip(F.rau, 0.88, 1)
    rohr("bruststein", S, ts, 22, auf, 0.605, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.95)


def schulterplatten():
    """Zwei klobige Steinplatten auf den Schultern."""
    S = FORM["arm"]
    m = math.pi - 0.10
    st = [dict(von=0.185, bis=0.305, a0=0.060, a1=0.066, mitte=m, halb=1.60, k=dict(clavicle_l=0.20, upperarm_l=0.80)),
          dict(von=0.150, bis=0.265, a0=0.074, a1=0.092, mitte=m, halb=1.82, wolb=0.030, einzug=0.008, k=dict(clavicle_l=0.55, upperarm_l=0.45))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(np.minimum(F.y + 0.001, F.m[1] * 0.97 - F.y), F.m[0] / 2 - np.abs(X) + 0.004)
        stein(F, None, 391, 1.0, 0.45) if False else None
        # Platte mit Randwulst
        m_ = glatt(-F.px, F.px, d)
        F.h *= 1 - m_
        stein(F, m_, 391, 1.02, 0.30)
        F.h += 0.0050 * m_ * glatt(0.0, 0.006, d)
        schnitz(F, d - 0.010, 393, 0.0035, 0.006)
        # gemeisselte Strahlen auf der Platte
        for sg in (-1, 1):
            schnitz(F, X - sg * 0.055, 395, 0.0028, 0.004)
        for k in range(3):
            F.h += 0.0040 * np.exp(-((X - (k - 1) * 0.050) / 0.010) ** 2) * (F.y > 0.03) * (F.y < 0.085)
        mm = glatt(0.25, 0.75, fbm(F.p, 18.0, 3, 23))
        moos(F, glatt(0.25, 0.65, mm * glatt(0.55, 0.95, F.y / F.m[1])), 397)
        schmutz(F, -0.10 - F.y * 0.5, (0.032, 0.033, 0.030), 25)
        F.rau = np.clip(F.rau, 0.88, 1)
    lamellen("schulter", S, ta, st, 9, 0.42, 0.130, malen, spiegeln=True, dichte=1.0)


# ---------------------------------------------------------------- Arme

def armzeug():
    """Massige Steinarmschienen mit gemeisselten Ringen und breiten Faeusten."""
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.030), (0.24, 0.046), (0.32, 0.040), (0.335, 0.054), (0.41, 0.046), (0.435, 0.034),
                   (0.50, 0.036), (0.505, 0.052), (0.58, 0.046), (0.66, 0.048), (0.71, 0.054), (0.752, 0.044))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        kante = 0.008 * np.exp(-((x - 0.50) / 0.03) ** 2)
        return f(x) + kante + 0.006 * np.abs(np.sin(w * 2 + x * 10))

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        stein(F, None, 371, 1.0, 0.32)
        for x0 in (0.335, 0.435, 0.505, 0.66, 0.72):
            schnitz(F, (x - x0) * 0.9, 373 + int(x0 * 100), 0.0036, 0.006)
        # Armbinde: Steg mit Mittellinie
        schnitz(F, (w - math.pi) * 0.05, 381, 0.0028, 0.004)
        mm = glatt(0.34, 0.20, x) * (0.45 + 0.55 * fbm(F.p, 22.0, 3, 45))
        moos(F, glatt(0.30, 0.70, mm), 377)
        schmutz(F, -0.12 + 0 * x, (0.032, 0.033, 0.030), 13)
        F.rau = np.clip(F.rau, 0.88, 1)
    ts = ta(xs)
    rohr("armzeug", S, ts, 11, auf, 0.592, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def steinhaende():
    v, f, uv, fu, w = M["spar_v"].astype(float), M["spar_f"], M["spar_uv"], M["spar_fu"], M["spar_w"].astype(float)
    ok = [i for i, q in enumerate(f) if v[q][:, 0].min() > 0.722]
    V, F_, U, W_ = netzstueck(ok, v, f, uv, fu, w)
    n = np.zeros_like(V)
    for q in F_:
        a = np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]])
        for i in q:
            n[i] += a
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    V = V + n * 0.010
    a = np.array([u for q in U for u in q])
    lo, hi = a.min(0) - 0.002, a.max(0) + 0.002
    U = [[tuple((np.array(u) - lo) * 1.25) for u in q] for q in U]

    def malen(F):
        F.p = F.p * 0.9
        stein(F, None, 151, 0.98, 0.25)
        for x0 in (0.020, 0.042, 0.064):
            F.h += 0.0024 * np.exp(-((F.x - x0) / 0.007) ** 2)
            dunkel(F, np.exp(-((np.abs(F.x - x0) - 0.008) / 0.004) ** 2), 0.5)
        schmutz(F, -0.16 + 0 * F.x, (0.032, 0.033, 0.030), 17)
    teil("steinhand", V, F_, U, fertig(W_), tuple((hi - lo) * 1.25), malen, spiegeln=True, dichte=0.62)


# ---------------------------------------------------------------- Kopf

def schaedel():
    """Steinerner, gehoernter Schaedel mit schwerer Braue, Fratze und gluehenden Augen."""
    S = FORM["haube"]
    zs = [1.585, 1.63, 1.675, 1.71, 1.745, 1.785, 1.82, 1.85, 1.866]
    ts = tz(zs, 1.48, 1.875)

    def daten(w, z):
        fr = vorn(w)
        braue = 0.024 * np.exp(-((z - 1.712) / 0.020) ** 2) * glatt(0.45, 0.85, fr)
        nase = 0.020 * np.exp(-((z - 1.678) / 0.038) ** 2) * np.exp(-((w - math.pi) / 0.20) ** 2)
        backe = 0.014 * np.exp(-(((z - 1.640) / 0.030) ** 2 + ((np.abs(w - math.pi)) - 0.62) ** 2 / 0.10)) * fr
        kinn = 0.016 * glatt(1.60, 1.635, z) * glatt(1.69, 1.64, z) * np.exp(-((w - math.pi) / 0.45) ** 2)
        auge = -0.012 * np.exp(-(((z - 1.688) / 0.014) ** 2 + ((np.abs(w - math.pi) - 0.40) ** 2) / 0.055)) * fr
        mund = -0.010 * np.exp(-((z - 1.625) / 0.010) ** 2) * np.exp(-((w - math.pi) / 0.42) ** 2)
        ohr = 0.016 * np.exp(-(((z - 1.700) / 0.022) ** 2 + ((w - 0.22) / 0.16) ** 2))
        return braue + nase + backe + kinn + auge + mund + ohr

    def auf(t, w):
        z = 1.48 + (1.875 - 1.48) * np.asarray(t, float)
        return 0.046 + daten(w, z) + 0.005 * np.sin(w * 5 + z * 25)

    def malen(F):
        w = F.u * TAU
        t = F.q
        z = 1.585 + (1.866 - 1.585) * t
        fr = vorn(w)
        stein(F, None, 601, 1.0, 0.30)
        # Braue und Wangenknochen heller, Augenhöhlen und Mund tief dunkel
        braue = np.exp(-((z - 1.712) / 0.020) ** 2) * glatt(0.45, 0.85, fr)
        F.farbe = misch(F.farbe, np.asarray(STEIN_HELL) * 1.15, braue * 0.45)
        F.h += 0.0020 * braue
        for s in (-1, 1):
            d = np.hypot((z - 1.688) / 0.017, (w - math.pi - s * 0.40) / 0.22)
            dunkel(F, 1 - glatt(0.55, 1.35, d), 0.88)
            F.h -= 0.0040 * (1 - glatt(0.4, 1.0, d))
            # glimmende Augen in der Hoehle
            a = np.hypot((z - 1.688) / 0.0075, (w - math.pi - s * 0.40) / 0.085)
            F.farbe = misch(F.farbe, np.asarray(GLUT) * 1.8, (1 - glatt(0.6, 1.1, a)) * 0.95)
        mund = np.exp(-((z - 1.625) / 0.010) ** 2) * np.exp(-((w - math.pi) / 0.42) ** 2)
        dunkel(F, mund, 0.92)
        F.h -= 0.0050 * mund
        # Zaehne ueber der Mundspalte angedeutet
        for k in range(-3, 4):
            zt = np.exp(-((w - math.pi - k * 0.115) / 0.030) ** 2) * glatt(1.618, 1.628, z) * glatt(1.648, 1.632, z)
            F.farbe = misch(F.farbe, np.asarray(STEIN_HELL) * 1.2, zt * 0.6)
        # Nase
        nase = np.exp(-(((z - 1.678) / 0.036) ** 2 + ((w - math.pi) / 0.20) ** 2))
        F.h += 0.0040 * nase
        F.farbe = misch(F.farbe, np.asarray(STEIN_HELL) * 1.05, nase * 0.3)
        # Stirnrunzeln und Schnittnarben
        for z0 in (1.760, 1.790, 1.818):
            schnitz(F, z - z0 + 0.004 * np.sin(w * 6), 603 + int(z0 * 100), 0.0022, 0.005)
        # Moos auf dem Schaedel
        mm = glatt(1.79, 1.86, z) * (0.45 + 0.55 * fbm(F.p, 16.0, 3, 607))
        moos(F, glatt(0.30, 0.70, mm), 609)
        schmutz(F, 0.05 - 0.5 * t, (0.032, 0.033, 0.030), 27)
        F.rau = np.clip(F.rau, 0.88, 1)
    rohr("schaedel", S, ts, 26, auf, 0.40, malen, "kopf", umkehren=drehsinn(S, ts), dichte=1.0)


def hoerner():
    def malen(F):
        stein(F, None, 621, 1.02, 0.25)

        # Querringe auf dem Horn
        for q0 in (0.20, 0.34, 0.48, 0.62, 0.76):
            d = (F.q - q0) * 0.55
            F.h += 0.0040 * np.exp(-(d / 0.012) ** 2)
            dunkel(F, np.exp(-((d - 0.014) / 0.009) ** 2), 0.6)
        F.farbe = misch(F.farbe, np.asarray(STEIN_HELL) * 1.1, glatt(0.6, 0.95, F.q) * 0.45)
        mm = glatt(0.45, 0.15, F.q) * (0.5 + 0.5 * fbm(F.p, 20.0, 3, 623))
        moos(F, glatt(0.30, 0.70, mm), 625)
        F.rau = np.clip(F.rau, 0.88, 1)
    # grosse Widderhoerner: seitlich am Schaedel, rollen nach aussen, oben und vorn
    horn("horn_l", (0.080, 0.020, 1.745), (0.235, -0.115, 2.055), (0.235, 0.015, 1.900), 0.050, 0.044, 0.010, 0.008, malen, 627, knochen=dict(Head=1.0))
    horn("horn_r", (-0.080, 0.020, 1.745), (-0.235, -0.115, 2.055), (-0.235, 0.015, 1.900), 0.050, 0.044, 0.010, 0.008, malen, 629, knochen=dict(Head=1.0))


def fluegel():
    def malen(F):
        stein(F, None, 641, 0.98, 0.40)
        # Rippen laufen laengs wie Fluegelknochen, dazwischen Vertiefungen
        for k in range(4):
            u = (F.x / F.m[0] - (k + 0.5) / 4.0)
            d = np.sin(u * TAU) * 0.030
            F.h += 0.0050 * np.exp(-(u / 0.055) ** 2)
            F.farbe = misch(F.farbe, np.asarray(STEIN_HELL) * 1.15, np.exp(-(u / 0.045) ** 2) * 0.4)
            dunkel(F, np.exp(-((u - 0.10) / 0.050) ** 2), 0.45)
        # abgebrochene Unterkante
        F.farbe = misch(F.farbe, np.asarray(STEIN_D) * 1.5, glatt(0.55, 0.95, F.q) * 0.4)
        mm = glatt(0.35, 0.75, fbm(F.p, 16.0, 3, 643))
        moos(F, glatt(0.30, 0.68, mm), 645)
        F.rau = np.clip(F.rau, 0.88, 1)
    # gebrochene Steinschwingen, faltig nach oben hinten ragend
    horn("fluegel_l", (0.090, 0.155, 1.380), (0.360, 0.370, 1.800), (0.305, 0.310, 1.470), 0.105, 0.030, 0.038, 0.013, malen, 647, n=8, seg=12)
    horn("fluegel_r", (-0.090, 0.155, 1.380), (-0.345, 0.355, 1.780), (-0.300, 0.305, 1.465), 0.100, 0.030, 0.036, 0.013, malen, 649, n=8, seg=12)


def rueckenstacheln():
    def malen(F):
        stein(F, None, 661, 1.0, 0.20)
        F.farbe = misch(F.farbe, np.asarray(STEIN_HELL) * 1.1, glatt(0.5, 0.95, F.q) * 0.35)
        F.rau = np.clip(F.rau, 0.88, 1)
    for i, (x0, h0, h1) in enumerate(((0.0, 1.30, 1.56), (0.0, 1.17, 1.39), (0.0, 1.043, 1.24))):
        horn("stachel_%d" % i, (x0, 0.155, h0), (x0, 0.30, h1), (x0, 0.26, (h0 + h1) / 2 - 0.03), 0.034, 0.030, 0.006, 0.006, malen, 663 + i, n=6, seg=7)


# ---------------------------------------------------------------- Stoff

def steintabard():
    """Zerlumpter, bemooster Steintabard um die Huefte (Stoff)."""
    def malen(F):
        t = 1 - F.q
        tuch(F, LUMPE, None, 0.0040, 0.0006, 421, 0.5)
        n = fbm(np.stack([(F.u - 0.5) * 10, t * 0.6, t * 0], -1), 1.0, 3, 423)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0070 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 15, 425)
        # eingenaehte Zeichenbahn (wie ein altes Wappenband)
        band = kante(F.y - 0.18, 0.032, F.px)
        tuch(F, LUMPE_D, band, 0.0034, 0.0005, 427, 0.5)
        F.h += 0.0020 * band
        naehte(F, F.y - 0.214, F.x)
        naehte(F, F.y - 0.146, F.x)
        # Moos am oberen Bund und an den Seiten
        mm = glatt(0.55, 0.90, fbm(F.p, 18.0, 3, 429)) * glatt(0.15, 0.55, t)
        moos(F, glatt(0.30, 0.70, mm), 431)
        schmutz(F, 0.46 * glatt(0.42, 1.0, t) + 0.03, (0.036, 0.037, 0.034), 27)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.115, 433, 8.5)
        for x, y, r, s in ((0.36, 0.12, 0.016, 1), (0.85, 0.14, 0.020, 2), (0.62, 0.24, 0.012, 3)):
            loch(F, x, y, r, 435 + s)
    schoss(malen, z=0.955, auf=0.010, winkel=0.36, lang=0.46, weit=0.130, masse=(1.38, 0.46))


def steinumhang():
    """Kurzer, zerfetzter, bemooster Fetzenumhang am Ruecken (Stoff)."""
    def malen(F):
        t = 1 - F.q
        tuch(F, LUMPE_D, None, 0.0042, 0.0006, 201, 0.5)
        n = fbm(np.stack([(F.u - 0.5) * (8.0 - 2.0 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0080 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        d = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.016, 0.020, d))
        naehte(F, d - 0.018, F.y)
        mm = glatt(0.35, 0.85, fbm(F.p, 20.0, 3, 207) + 0.30 * (1 - t))
        moos(F, glatt(0.30, 0.68, mm), 209)
        schmutz(F, 0.46 * glatt(0.45, 1.0, t) + 0.04, (0.036, 0.037, 0.034), 25)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.16, 211, 7.5)
        saum(F, d + 0.008, 0.020, 213, 6)
        for x, y, r, s in ((0.18, 0.26, 0.022, 1), (0.50, 0.21, 0.028, 2), (0.33, 0.36, 0.013, 3), (0.64, 0.29, 0.016, 4)):
            loch(F, x, y, r, 215 + s)
    umhang(malen, 0.66, (0.210, 0.170), 0.020)


BAU = [("Beinzeug", beinzeug), ("Pranken", fuesze), ("Bruststein", bruststein), ("Schulterplatten", schulterplatten),
       ("Arme", armzeug), ("Steinhaende", steinhaende), ("Schaedel", schaedel), ("Hoerner", hoerner), ("Fluegel", fluegel),
       ("Rueckenstacheln", rueckenstacheln), ("Steintabard", steintabard), ("Fetzenumhang", steinumhang)]

start("gargoyle", BAU)
