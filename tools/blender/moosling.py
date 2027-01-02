"""Moosling (kleiner Waldwicht) -> assets/models/moosling/

Zwergenhafter Wicht aus Rinde und Wurzeln: knorriger Holzkoerper, bemooste Schultern und Scheitel,
zwei Zweige am Ruecken, Mooskragen, Blattroestchen und kurzer Moosumhang.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

RINDE = (0.034, 0.024, 0.015)
RINDE_HELL = (0.105, 0.074, 0.044)
RINDE_D = (0.008, 0.006, 0.005)
MOOS = (0.024, 0.042, 0.013)
MOOS_HELL = (0.064, 0.094, 0.026)
MOOS_HELL_D = (0.050, 0.074, 0.022)
BLATT = (0.046, 0.076, 0.022)
BLATT_D = (0.022, 0.038, 0.012)
PILZ = (0.240, 0.195, 0.125)
KOERPER.update(rumpf=0.030, arme=0.016, beine=0.020)


def stufen(*paare):
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


def rinde(F, maske=None, s=0, hell=1.0, faerbung=RINDE):
    """Knorrige Rinde: langgestreckte Rindenplatten mit tiefen Furchen, lange Fasern, helle Grate."""
    p = F.p
    fas = fbm(np.stack([p[..., 0] * 2.2, p[..., 1] * 2.2, p[..., 2] * 0.45], -1), 15.0, 4, s + 3)
    grob = fbm(p, 8.0, 4, s + 5)
    fein = fbm(p, 70.0, 3, s + 9)
    # Rindenplatten: senkrecht gestreckte Zellen, an den Raendern tiefe Risse
    plt = zellen(np.stack([p[..., 0], p[..., 1], p[..., 2] * 0.32], -1), 24.0, s + 11)
    plt1 = glatt(0.015, 0.135, plt + 0.05 * fein)
    plt2 = glatt(0.020, 0.110, zellen(np.stack([p[..., 0], p[..., 1], p[..., 2] * 0.55], -1), 11.0, s + 13) + 0.05 * grob)
    riss = (1 - plt1) * 0.75 + (1 - plt2) * 0.45
    riss = np.clip(riss + 0.30 * glatt(0.35, 0.85, np.abs(fas) + 0.25 * fein), 0, 1)
    h = 0.0052 * fas * (0.30 + 0.70 * plt1) - 0.0030 * grob + 0.0006 * fein - 0.0048 * riss
    c = np.asarray(faerbung, np.float32) * (0.46 + 0.66 * (fas * 0.5 + 0.5) + 0.22 * grob)[..., None] * hell
    c = misch(c, np.asarray(RINDE_HELL, np.float32) * hell, glatt(0.22, 0.72, fas) * 0.48 * (0.55 + 0.45 * plt1))
    c = c * (1 - 0.80 * riss * (0.50 + 0.50 * (grob * 0.5 + 0.5)))[..., None]
    r = 0.92 + 0.08 * fein
    return auftragen(F, maske, c, h, r, 0.0)


def moos(F, maske=None, s=0, farbe=MOOS, staerke=1.0):
    """Dicker Moosbelag: flockig, weich, mit hellen Spitzen."""
    p = F.p
    n = fbm(p, 42.0, 4, s + 3)
    fein = fbm(p, 120.0, 2, s + 7)
    flock = glatt(0.05, 0.75, n + 0.35 * fein)
    c = np.asarray(farbe, np.float32) * (0.62 + 0.50 * (n * 0.5 + 0.5) + 0.26 * fein)[..., None]
    c = misch(c, np.asarray(MOOS_HELL, np.float32), flock * 0.40)
    c = c * (1 - 0.45 * glatt(0.25, 0.85, -n))[..., None]
    return auftragen(F, maske, c, staerke * (0.0034 * n + 0.0012 * fein + 0.0020), 0.96, 0.0)


def blatt(F, x, y, laenge, breite, winkel, s=0, farbe=BLATT):
    """Einzelnes Blatt im Texturfeld: breit in der Mitte, spitz zulaufend, mit Mittelrippe."""
    ca, sa = math.cos(winkel), math.sin(winkel)
    X, Y = F.x - x, F.y - y
    u = X * ca + Y * sa
    v = -X * sa + Y * ca
    d = np.abs(v) / (breite * 0.5 * np.clip(1 - (u / laenge * 2) ** 2, 0.05, 1)) + (u < 0) * 9 + (u > laenge) * 9
    m = 1 - glatt(0.80, 1.02, d)
    c = np.asarray(farbe, np.float32) * (0.70 + 0.35 * fbm(F.p, 60.0, 2, s))[..., None]
    c = misch(c, np.asarray(MOOS_HELL) * 0.7, np.exp(-(v / (breite * 0.10)) ** 2) * 0.30)
    auftragen(F, m, c, 0.0016 * m + 0.0010 * np.exp(-(v / (breite * 0.10)) ** 2) * m, 0.72, 0.0)


def knorren(F, x, y, r, s=0):
    """Astauge/Knorren: dunkles Loch mit wulstigem Ring."""
    d = np.hypot(F.x - x, F.y - y) + 0.30 * r * fbm(F.p, 40.0, 2, s)
    ring = np.exp(-((d - r * 0.9) / (r * 0.35)) ** 2)
    lochm = 1 - glatt(r * 0.55, r * 0.75, d)
    F.h += 0.0030 * ring - 0.0040 * lochm
    F.farbe = misch(F.farbe, np.asarray(RINDE_HELL) * 1.20, ring * 0.55)
    F.farbe = misch(F.farbe, np.asarray(RINDE_D), lochm * 0.9)


def pilz(F, x, y, r, s=0, stil=True):
    """Konsolenpilz an der Rinde: heller fruchtkoerper mit dunklerem Rand."""
    d = np.hypot((F.x - x) / r, (F.y - y) / (r * 0.55)) + 0.20 * fbm(F.p, 44.0, 2, s)
    m = 1 - glatt(0.90, 1.02, d)
    c = np.asarray(PILZ, np.float32) * (0.80 + 0.30 * fbm(F.p, 80.0, 2, s + 3))[..., None]
    c = c * (1 - 0.35 * glatt(0.55, 0.95, d))[..., None]
    auftragen(F, m, c, 0.0040 * np.sqrt(np.clip(1 - (d * 0.9) ** 2, 0, 1)) + 0.001, 0.78, 0.0)


def hozhand_teile():
    """Holzige Hand mit Wurzelfingern (statt Lederhandschuh)."""
    v, f, uv, fu, w = M["spar_v"].astype(float), M["spar_f"], M["spar_uv"], M["spar_fu"], M["spar_w"].astype(float)
    ok = [i for i, q in enumerate(f) if v[q][:, 0].min() > 0.722]
    V, F_, U, W_ = netzstueck(ok, v, f, uv, fu, w)
    n = np.zeros_like(V)
    for q in F_:
        a = np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]])
        for i in q:
            n[i] += a
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    V = V + n * 0.0042
    a = np.array([u for q in U for u in q])
    lo, hi = a.min(0) - 0.002, a.max(0) + 0.002
    U = [[tuple((np.array(u) - lo) * 1.25) for u in q] for q in U]

    def malen(F):
        F.p = F.p * 0.9
        rinde(F, None, 151, 0.95)
        for x0 in (0.020, 0.042, 0.064):
            F.h += 0.0018 * np.exp(-((F.x - x0) / 0.007) ** 2)
        schmutz(F, -0.16 + 0 * F.x, (0.04, 0.034, 0.026), 17)
    teil("holzhand", V, F_, U, fertig(W_), tuple((hi - lo) * 1.25), malen, spiegeln=True, dichte=0.62)


# ---------------------------------------------------------------- Beine

def beinzeug():
    """Knorrige Wurzelbeine mit Moos ueber den Fuessen."""
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.004), (0.86, 0.016), (0.74, 0.014), (0.66, 0.018), (0.54, 0.014), (0.505, 0.022),
                   (0.49, 0.014), (0.40, 0.014), (0.28, 0.012), (0.16, 0.016), (0.082, 0.022))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        kn = np.exp(-((z - 0.50) / 0.05) ** 2)
        wurz = 0.009 * np.sin(w * 3 + z * 14) * glatt(0.30, 0.10, z)
        # dickere Wurzelstraenge, die sich um das Bein winden
        strang = 0.0045 * np.sin(w * 3 + z * 20) * (0.35 + 0.65 * glatt(0.90, 0.65, z))
        return f(z) + 0.014 * kn * vorn(w) + 0.010 * kn * (1 - vorn(w)) - wurz + strang

    def malen(F):
        z = 0.985 - 0.903 * F.q
        w = F.u * TAU
        rinde(F, None, 301)
        knorren(F, F.m[0] * 0.35, 0.72, 0.026, 303)
        knorren(F, F.m[0] * 0.70, 0.57, 0.020, 305)
        # Wurzelfalten am Knie
        kn = np.exp(-(((z - 0.50) / 0.045) ** 2 + ((w - math.pi) / 0.70) ** 2))
        F.h += 0.0055 * kn
        F.farbe = misch(F.farbe, np.asarray(RINDE_HELL) * 1.15, kn * 0.4)
        # Moosbewuchs unten (Schienbein und Knöchel)
        mm = glatt(0.30, 0.16, z) * (0.55 + 0.45 * fbm(F.p, 22.0, 3, 41))
        moos(F, glatt(0.25, 0.65, mm), 307)
        schmutz(F, 0.18 - 2.2 * (z - 0.30), (0.045, 0.036, 0.024), 21)
        F.rau = np.clip(F.rau, 0.86, 1)
    rohr("beinzeug", S, tb(zs), 12, auf, 0.903, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def fuesze():
    """Breite Wurzelfuesse mit Zehen wie Wurzelspitzen."""
    def malen(F, w, y):
        rinde(F, None, 331, 0.95)
        # Wurzelstraenge nach vorn
        for x0 in (0.055, 0.10, 0.145):
            F.h += 0.0030 * np.exp(-((F.x - x0 - 0.03 * (y + 0.05)) / 0.012) ** 2) * glatt(0.05, -0.04, y)
        zeh = np.exp(-((y + 0.150) / 0.016) ** 2)
        F.h += 0.0040 * zeh * (0.5 + 0.5 * np.sin(w * 7))
        mm = glatt(-0.04, -0.13, y) * (0.5 + 0.5 * fbm(F.p, 26.0, 3, 43))
        moos(F, glatt(0.30, 0.70, mm), 333)
        schmutz(F, 0.60 - 0.55 * glatt(0.6, 2.2, np.minimum(w, TAU - w)), (0.034, 0.028, 0.020), 23)
    schuh(malen, 0.004, 0.130)


# ---------------------------------------------------------------- Rumpf

def rumpf_holz():
    """Kurzer, fassartiger Rumpf aus Rinde mit Mooschultern, Knorren und Pilzen."""
    S = FORM["rumpf"]
    zs = [0.840, 0.90, 0.97, 1.04, 1.11, 1.18, 1.26, 1.33, 1.40, 1.445]
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        bauch = np.exp(-((z - 0.96) / 0.09) ** 2)
        schult = glatt(1.30, 1.42, z)
        knorr = 0.016 * np.exp(-(((w - 0.6) / 0.25) ** 2 + ((z - 1.12) / 0.08) ** 2))
        # Knorrige Rindenstraenge am Rumpf
        strang = 0.008 * np.sin(w * 4 + z * 22) * (0.4 + 0.6 * glatt(1.40, 1.10, z))
        # Rindenkoller (Bast- und Rindenbahn) mit unregelmaessiger Unterkante, liegt wie eine Weste auf
        rand = 0.925 + 0.028 * np.sin(w * 2.5 + 0.6) + 0.012 * np.sin(w * 6.0 + 1.7)
        koller = glatt(1.40, 1.33, z) * glatt(rand - 0.020, rand + 0.012, z)
        return rumpfauf(t, w) + 0.022 + 0.014 * bauch * (0.5 + 0.5 * vorn(w)) + 0.016 * schult + knorr + strang + 0.016 * koller * (0.45 + 0.55 * vorn(w))

    def malen(F):
        z = 0.840 + (1.445 - 0.840) * F.q
        w = F.u * TAU
        rinde(F, None, 501)
        knorren(F, F.m[0] * 0.24, 1.16, 0.034, 503)
        knorren(F, F.m[0] * 0.74, 0.98, 0.026, 505)
        # Bauchfurchen (Rindenringe)
        for z0 in (0.90, 0.95, 1.00, 1.05):
            F.h += 0.0022 * np.exp(-((z - z0) / 0.012) ** 2) * vorn(w) ** 1.5
            dunkel(F, np.exp(-((z - z0 - 0.018) / 0.010) ** 2) * vorn(w) ** 1.5, 0.45)
        # Rindenkoller: Bast- und Rindenbahn ueber Brust und Bauch, unregelmaessige Unterkante
        rand = 0.925 + 0.028 * np.sin(w * 2.5 + 0.6) + 0.012 * np.sin(w * 6.0 + 1.7)
        koller = glatt(1.40, 1.33, z) * glatt(rand - 0.020, rand + 0.012, z)
        # senkrechte Baststreifen und kurze Querfasern
        str_ = np.sin(w * 9.0 + 0.9 * np.sin(z * 9.0)) * 0.8 + 0.35 * np.sin(w * 17.0 + z * 24.0)
        F.h += koller * (0.0034 * str_ + 0.0008 * fbm(F.p, 90.0, 2, 515))
        F.farbe = misch(F.farbe, np.asarray((0.086, 0.060, 0.035)), koller * 0.42)
        F.farbe = misch(F.farbe, np.asarray(RINDE_HELL) * 0.96, koller * glatt(0.20, 0.95, str_) * 0.46)
        F.farbe = misch(F.farbe, np.asarray(RINDE_D), koller * glatt(0.15, 0.85, -str_) * 0.48)
        # grobe, ausgefranste Unterkante des Kollers
        kante = koller * (1 - glatt(0.0, 0.032, z - rand)) * (0.7 + 0.3 * np.sin(w * 13.0 + 0.4))
        F.h -= 0.0045 * kante
        F.farbe = misch(F.farbe, np.asarray(RINDE_D), kante * 0.85)
        # gekreuzte Wurzelstraenge ueber der Brust (X)
        wf = (w - math.pi + math.pi) % TAU - math.pi
        for sgn in (1.0, -1.0):
            d = np.abs(z - (1.135 + sgn * 0.46 * wf))
            band = np.exp(-(d / 0.032) ** 2) * glatt(1.15, 0.62, np.abs(wf)) * koller
            F.h += 0.0052 * band
            F.farbe = misch(F.farbe, np.asarray(RINDE_HELL) * 1.20, band * 0.55)
            F.farbe = misch(F.farbe, np.asarray(RINDE_D), band * np.exp(-(d / 0.011) ** 2) * 0.55)
            # kleine Querwurzeln seitlich abzweigend
            for k0 in range(3):
                zs0 = 0.99 + 0.095 * k0
                d2 = np.abs(z - (zs0 + sgn * 0.46 * wf))
                b2 = np.exp(-(d2 / 0.017) ** 2) * glatt(0.55, 0.95, np.abs(wf)) * glatt(1.15, 0.95, np.abs(wf)) * koller
                F.h += 0.0026 * b2
                F.farbe = misch(F.farbe, np.asarray(RINDE_HELL) * 1.05, b2 * 0.45)
        # grobe Bastflecken als Flicken
        for k0, (a0, z0, r0) in enumerate(((2.4, 1.20, 0.16), (-2.1, 1.06, 0.14), (1.1, 1.28, 0.13))):
            dd = np.hypot((wf - a0) / r0, (z - z0) / (r0 * 0.60)) + 0.25 * fbm(F.p, 50.0, 2, 517 + k0)
            fl = (1 - glatt(0.78, 1.02, dd)) * koller
            F.h += 0.0022 * fl
            F.farbe = misch(F.farbe, np.asarray((0.150, 0.104, 0.058)), fl * 0.50)
        # Moospolster: flache, unregelmaessige Flecken auf Schultern und oberem Ruecken (kein Ring)
        fleck = fbm(F.p, 9.0, 3, 27)
        schult = glatt(1.365, 1.435, z) * (0.25 + 0.80 * fleck)
        ruecken = glatt(0.30, 0.72, fbm(F.p, 12.0, 3, 29)) * glatt(0.55, 0.05, vorn(w)) * glatt(1.42, 1.30, z) * glatt(0.95, 1.05, z)
        polster = np.clip(schult + ruecken, 0, 1)
        moos(F, glatt(0.32, 0.66, polster), 507)
        # kleiner Moosfleck an der Flanke und auf der Brust
        for a0, z0 in ((-1.9, 1.16), (1.6, 0.99), (3.0, 1.24)):
            dd = np.hypot((wf - a0) / 0.20, (z - z0) / 0.10) + 0.30 * fbm(F.p, 46.0, 2, 521)
            moos(F, glatt(0.62, 0.95, 1 - dd * 0.55) * (1 - glatt(0.85, 1.05, dd)), 523)
        # Pilze an der Flanke
        pilz(F, F.m[0] * 0.80, 1.20, 0.040, 509)
        pilz(F, F.m[0] * 0.84, 1.13, 0.028, 511)
        pilz(F, F.m[0] * 0.16, 1.28, 0.030, 513)
        schmutz(F, 0.20 - 2.0 * (z - 0.84), (0.036, 0.030, 0.022), 9)
        F.rau = np.clip(F.rau, 0.86, 1)
    rohr("rumpf", S, ts, 20, auf, 0.605, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.95)


# ---------------------------------------------------------------- Arme

def armzeug():
    """Zweigartige Arme mit Aesten, Moos am Oberarm."""
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.012), (0.25, 0.017), (0.34, 0.014), (0.40, 0.016), (0.46, 0.022), (0.50, 0.014),
                   (0.56, 0.016), (0.65, 0.016), (0.715, 0.018), (0.752, 0.026))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        knorr = 0.010 * np.sin(w * 3 + x * 24) + 0.006 * np.sin(w * 2 - x * 17)
        return f(x) + knorr * glatt(0.20, 0.30, x) * glatt(0.72, 0.62, x)

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        rinde(F, None, 371)
        knorren(F, F.m[0] * 0.40, 0.44, 0.020, 373)
        knorren(F, F.m[0] * 0.66, 0.30, 0.016, 375)
        ell = np.exp(-(((x - 0.46) / 0.030) ** 2 + ((w - math.pi) / 0.60) ** 2))
        F.h += 0.0045 * ell
        F.farbe = misch(F.farbe, np.asarray(RINDE_HELL) * 1.1, ell * 0.4)
        # Moos am Oberarm
        mm = glatt(0.36, 0.24, x) * (0.5 + 0.5 * fbm(F.p, 22.0, 3, 45))
        moos(F, glatt(0.32, 0.68, mm), 377)
        # kleiner Seitentrieb am Oberarm
        tr = glatt(0.60, 0.70, x) * glatt(0.75, 0.55, x) * glatt(0.55, 0.75, np.abs(w - 2.0))
        F.h += 0.007 * tr
        schmutz(F, -0.12 + 0 * x, (0.04, 0.033, 0.024), 13)
        F.rau = np.clip(F.rau, 0.86, 1)
    ts = ta(xs)
    rohr("armzeug", S, ts, 10, auf, 0.592, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


# ---------------------------------------------------------------- Zweige

def zweig(name, a, b, mitte, r0, r1, malen, s=0, n=7, seg=10):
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
        # knorriger Wuchs: Knoten unterwegs, duenne Spitze
        rad = (r0 + (r1 - r0) * t) * (1.0 + 0.22 * np.sin(t * 15.0 + 0.7) * (1 - t))
        for j in range(n + 1):
            ang = TAU * j / n
            P[i, j] = pfad[i] + (u * math.cos(ang) + v * math.sin(ang)) * rad
    v, f, uv = gitter(P, ts, np.linspace(0, 1, n + 1), 0.10, 0.36, True, False)
    teil(name, v, f, uv, fest(len(v), spine_03=1.0), (0.10, 0.36), malen, dichte=0.85)


def zweige():
    def malen(F):
        rinde(F, None, 601, 0.95)
        t = F.q
        blatt(F, F.m[0] * 0.50, 0.15, 0.040, 0.022, 0.5, 603, BLATT)
        blatt(F, F.m[0] * 0.30, 0.19, 0.036, 0.020, -0.5, 605, BLATT_D)
        blatt(F, F.m[0] * 0.72, 0.21, 0.036, 0.020, 2.4, 607, BLATT)
        moos(F, glatt(0.75, 0.50, t) * 0.6, 609)
    zweig("zweig_l", (0.11, 0.15, 1.33), (0.25, 0.44, 1.68), (0.22, 0.30, 1.50), 0.022, 0.004, malen, 611)
    zweig("zweig_r", (-0.11, 0.15, 1.33), (-0.22, 0.42, 1.64), (-0.21, 0.29, 1.49), 0.020, 0.004, malen, 613)


# ---------------------------------------------------------------- Kopf

def kopf_holz():
    """Holzkopf mit Rindengesicht, dunklen Augenhöhlen und hellen Augen; Moos auf dem Scheitel."""
    v, f, uv, fu, w = M["spar_v"].astype(float), M["spar_f"], M["spar_uv"], M["spar_fu"], M["spar_w"].astype(float)
    ok = [i for i, q in enumerate(f) if v[q][:, 2].max() > 1.625 and v[q][:, 1].min() < -0.035 and w[q][:, IDX["Head"]].min() > 0.5 and abs(v[q][:, 0]).min() < 0.075]
    V, F_, U, W_ = netzstueck(ok, v, f, uv, fu, w)
    alle = np.array([u for q in U for u in q])
    lo, hi = alle.min(0) - 0.004, alle.max(0) + 0.004
    masse = ((hi - lo)[0] * 1.0, (hi - lo)[1] * 1.0)
    U = [[(u[0] - lo[0], u[1] - lo[1]) for u in q] for q in U]
    AUGENFELD.clear()
    for s in (1, -1):
        m = np.array([s * 0.033, -0.118, 1.688])
        i = np.argsort(((v[f].mean(1) - m) ** 2).sum(1))[:6]
        AUGENFELD.append(uv[fu[i]].reshape(-1, 2).mean(0))

    def malen(F):
        rinde(F, None, 701, 0.92, (0.070, 0.048, 0.030))
        n = fbm(F.p, 80.0, 4, 3)
        # Brauenbogen und Mundritze
        zb = F.p[..., 2]
        for au in AUGENFELD:
            d = np.hypot((F.x + lo[0] - au[0]) / 0.046, (F.y + lo[1] - au[1]) / 0.040)
            dunkel(F, (1 - glatt(0.30, 1.45, d + 0.35 * n)), 0.85)
            F.h -= 0.0030 * (1 - glatt(0.3, 1.1, d))
        X = F.x + lo[0] - 0.5 * (lo[0] + hi[0])
        mund = np.exp(-((zb - 1.585) / 0.012) ** 2) * glatt(0.045, 0.012, np.abs(X))
        dunkel(F, mund, 0.85)
        F.h -= 0.0030 * mund
        # starke Brauenwulst ueber den Augen (Rindengesicht)
        pw = F.p
        braue = np.exp(-((pw[..., 2] - 1.722) / 0.012) ** 2) * glatt(0.080, 0.030, np.abs(pw[..., 0])) * glatt(-0.030, -0.055, pw[..., 1])
        F.h += 0.0038 * braue
        F.farbe = misch(F.farbe, np.asarray(RINDE_HELL) * 1.20, braue * 0.45)
        # Moos auf dem Scheitel
        mm = glatt(1.705, 1.775, zb + 0.020 * n)
        moos(F, glatt(0.25, 0.60, mm), 705)
        # Wurzelstriemen an den Schlaefen
        for sx in (-1, 1):
            d = np.abs(F.x + lo[0] - 0.5 * (lo[0] + hi[0]) - sx * 0.074)
            F.h += 0.0022 * np.exp(-(d / 0.008) ** 2) * glatt(1.56, 1.62, zb)
        F.farbe *= (1 + 0.14 * n)[..., None]
    teil("kopf", V, F_, U, fertig(W_), masse, malen, dichte=0.55)
    # Augen: heller, gruener Schimmer
    v, f, uv, fu = M["auge_v"].astype(float), M["auge_f"], M["auge_uv"], M["auge_fu"]
    m = np.array([v[v[:, 0] > 0].mean(0), v[v[:, 0] < 0].mean(0)])
    ok = [i for i, q in enumerate(f) if v[q][:, 0].mean() > 0 and v[q][:, 1].mean() < m[0][1] - 0.002]
    V, F_, U, _ = netzstueck(ok, v, f, uv, fu, None)
    a = np.array([u for q in U for u in q])
    lo2, hi2 = a.min(0) - 0.01, a.max(0) + 0.01
    U = [[tuple((np.array(u) - lo2) * 0.05) for u in q] for q in U]

    def augen(F):
        r = np.hypot(F.x - F.m[0] * 0.5, F.y - F.m[1] * 0.5) / (F.m[0] * 0.45)
        c = np.array([0.82, 0.86, 0.30]) * (1.0 - 0.65 * glatt(0.25, 1.0, r))[..., None]
        F.farbe = c.astype(np.float32)
        F.rau[:] = 0.18
    teil("auge", V, F_, U, fest(len(V), Head=1.0), tuple((hi2 - lo2) * 0.05), augen, spiegeln=True, dichte=0.9)


# ---------------------------------------------------------------- Stoff

def blattroestchen():
    """Blattroestchen um die Huefte (Stoff)."""
    def malen(F):
        t = 1 - F.q
        tuch(F, BLATT_D, None, 0.0040, 0.0006, 421, 0.35)
        n = fbm(np.stack([(F.u - 0.5) * 9, t * 0.6, t * 0], -1), 1.0, 3, 423)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0060 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        # ueberlappende Blaetter
        z = np.random.default_rng(77)
        for i in range(46):
            x, y = z.uniform(0.02, F.m[0] - 0.02), z.uniform(0.03, F.m[1] * 0.92)
            blatt(F, x, y, z.uniform(0.055, 0.085), z.uniform(0.030, 0.046), z.uniform(-1.3, 1.3), 425 + i, BLATT if i % 3 else MOOS_HELL_D)
        # Moos oben am Bund
        moos(F, glatt(F.m[1] * 0.55, F.m[1] * 0.95, F.y) * 0.8, 427)
        F.rau = np.clip(F.rau, 0.80, 1)
        saum(F, F.y, 0.12, 433, 9.0)
        for x, y, r, s in ((0.36, 0.12, 0.016, 1), (0.85, 0.15, 0.020, 2)):
            loch(F, x, y, r, 435 + s)
    schoss(malen, z=0.948, auf=0.008, winkel=0.36, lang=0.38, weit=0.100, masse=(1.24, 0.40), fein=(18, 8))


def moosumhang():
    """Kurzer Moos- und Blattumhang vom Nacken ueber den Ruecken."""
    def malen(F):
        t = 1 - F.q
        tuch(F, BLATT_D, None, 0.0042, 0.0006, 201, 0.4)
        n = fbm(np.stack([(F.u - 0.5) * (8.0 - 2.0 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0075 * k
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        d = np.minimum(F.x, F.m[0] - F.x)
        # Moos ueber den oberen Teil, Blaetter darunter
        moos(F, glatt(0.30, 0.85, fbm(F.p, 16.0, 3, 207) + 0.55 * t - 0.15), 209)
        z = np.random.default_rng(91)
        for i in range(54):
            x, y = z.uniform(0.02, F.m[0] - 0.02), z.uniform(0.04, F.m[1] * 0.9)
            if y < F.m[1] * 0.42:
                continue
            blatt(F, x, y, z.uniform(0.05, 0.08), z.uniform(0.028, 0.042), z.uniform(-1.4, 1.4), 211 + i, BLATT if i % 4 else MOOS_HELL_D)
        schmutz(F, 0.40 * glatt(0.45, 1.0, t) + 0.04, (0.045, 0.040, 0.026), 25)
        F.rau = np.clip(F.rau, 0.84, 1)
        saum(F, F.y, 0.17, 215, 8.0)
        saum(F, d + 0.010, 0.020, 217, 6)
    umhang(malen, 0.60, (0.165, 0.150), 0.011)


BAU = [("Beinzeug", beinzeug), ("Fuesse", fuesze), ("Rumpf", rumpf_holz), ("Arme", armzeug),
       ("Holzhaende", hozhand_teile), ("Zweige", zweige), ("Kopf und Augen", kopf_holz), ("Blattroestchen", blattroestchen), ("Moosumhang", moosumhang)]

start("moosling", BAU)
