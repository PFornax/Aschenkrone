"""Der Aschekoloss (Miniboss "aschekoloss") -> assets/models/aschekoloss/

Gewaltiger Riese aus verschlacktem Gestein und erstarrter Asche: brockige Felsplatten über dem ganzen
Körper, ein mächtiger Buckel, riesige Schulterschollen, gewaltige Unterarme und Fäuste, ein in die
Schultern gesunkener, kantiger Steinschädel mit Hornstummeln, Schlackendornen auf Rücken und Schultern,
krustige Beinschienen, breiter Felsgurt. Zerlumpte, angesengte Stoffschöße und ein verbranntes Umhangstuch
(Stoff für ClothSim). Die Glutrisse legt das Spiel als Material über das Modell (cracks).
Die Waffe (w_maul) hält das Spiel in die Hand.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

FELS = (0.060, 0.055, 0.050)          # dunkles Schlackengestein
FELS_HELL = (0.098, 0.090, 0.082)
FELS_KALT = (0.040, 0.041, 0.044)     # blauschwarze Basaltschollen
ASCHE = (0.082, 0.076, 0.068)         # graue Aschekruste
GLUT = (0.120, 0.045, 0.016)
RUSS = (0.018, 0.016, 0.015)
TUCH = (0.004, 0.0035, 0.003)
TUCH_HELL = (0.009, 0.007, 0.006)
TUCH_DUNKEL = (0.0025, 0.002, 0.0018)
KETTE = (0.082, 0.076, 0.068)
NIET = (0.190, 0.150, 0.092)
KOERPER.update(rumpf=0.064, arme=0.060, beine=0.056)


def stufen(*paare):
    """Auftrag aus Stützpunkten (Lage, Auftrag); gleiche Lage zweimal ergibt eine Kante."""
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


def klumpen(x, y, z, s=0, amp=0.010, f=9.0):
    """Brockige Oberflächenwölbung (Meter) aus mehreren Rauschlagen."""
    n = fbm(np.stack([x * f, y * f, z * f + s], -1), 1.0, 3, s)
    n2 = fbm(np.stack([x * f * 2.6, y * f * 2.6, z * f * 2.6], -1), 1.0, 2, s + 5)
    return amp * (1.6 * n + 0.9 * (n2 - 0.5))


def gestein(F, d, s=0, farbe=FELS, hell=1.0, riss=1.0, asche=0.5):
    """Brockiges Gestein: körnige Fläche, Aschekruste, Risse; d = Abstand zur Kante (Meter, innen > 0)."""
    m = glatt(-F.px, F.px, d)
    dunkel(F, (1 - glatt(0, 0.016, -d)) * (1 - m), 0.85)
    n1 = fbm(F.p, (11.0, 16.0, 13.0), 4, s)
    n2 = fbm(F.p, (48.0, 44.0, 40.0), 3, s + 3)
    z = zellen(F.p, 26.0, s + 7)
    k = 0.60 + 0.80 * glatt(0.18, 0.86, n1) + 0.26 * n2 + 0.20 * (z - 0.5)
    c = np.asarray(farbe, np.float32) * (hell * k)[..., None]
    c = misch(c, np.asarray(ASCHE, np.float32) * hell, asche * glatt(0.55, 0.15, n2) * 0.65)
    # Risse: dünne dunkle Linien mit Glutkante
    r = np.abs(fbm(F.p, (5.5, 7.0, 6.0), 3, s + 11) - 0.5)
    rl = np.exp(-(r / 0.016) ** 2) * riss
    c = misch(c, np.asarray(GLUT, np.float32) * (0.5 + 0.8 * glatt(0.3, 0.7, fbm(F.p, 30, 2, s + 2)))[..., None], rl * 0.55)
    c = misch(c, np.asarray(RUSS, np.float32), np.power(rl, 3.0) * 0.7)
    auftragen(F, m, c, 0.0016 * n2 + 0.0022 * (z - 0.5) + 0.0008 * (1 - rl), 0.90 + 0.06 * n2, 0.0)
    saum = np.exp(-((np.minimum(np.abs(d), 0.03) - 0.03) / 0.0035) ** 2)
    F.farbe = misch(F.farbe, np.asarray(FELS_HELL, np.float32) * hell, saum * m * 0.5)
    F.h += m * 0.0030 * saum
    return m


def schmutz_m2(F, m, farbe=RUSS, s=0):
    n = fbm(F.p, 13.0, 3, s)
    k = np.clip(m * (0.55 + 0.75 * n), 0, 1.2)
    F.farbe = misch(F.farbe, np.asarray(farbe, np.float32), k * 0.75)
    F.rau = F.rau + (1.0 - F.rau) * k * 0.5


def kette_band(F, m, s=0, farbe=KETTE, dick=0.008, ring=0.011):
    dunkel(F, m, 0.80)
    F.farbe = misch(F.farbe, np.asarray([0.022, 0.019, 0.016], np.float32), m * 0.70)
    ketten(F, m, farbe, ring, 0.72, s)
    F.h = F.h + dick * m * (0.55 + 0.45 * np.abs(fbm(F.p, 60.0, 2, s + 1)))


# ---------------------------------------------------------------- Beine

def beinzeug():
    """Krustige Schlackenbeine: brockige Felsplatten, Kieselschienen, Risse und Asche."""
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.010), (0.86, 0.028), (0.74, 0.030), (0.62, 0.026), (0.500, 0.030), (0.494, 0.018), (0.44, 0.022),
                   (0.30, 0.020), (0.15, 0.024), (0.082, 0.038))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        x = np.cos(w) * 0.10
        muskel = 0.014 * np.exp(-((z - 0.70) / 0.10) ** 2) + 0.010 * np.exp(-((z - 0.42) / 0.06) ** 2)
        kn = 0.016 * np.exp(-((z - 0.500) / 0.045) ** 2) * vorn(w) ** 2
        return f(z) + muskel + kn + 0.009 * vorn(w) ** 6 * glatt(0.10, 0.22, z) * glatt(0.47, 0.42, z) + klumpen(x, z, z * 0.3, 301, 0.016, 10.0)

    def malen(F):
        z = 0.985 - 0.903 * F.q
        w = F.u * TAU
        gestein(F, F.y * 0 + 1.0, 303, FELS_KALT, 0.8, 0.7, 0.4)
        d1 = np.minimum(0.855 - z, z - 0.600)
        gestein(F, np.where(d1 > 0.0, np.minimum(d1, 0.02 + 0.01 * np.sin(w * 3 + z * 30)), -1.0), 305, FELS, 1.0, 1.0, 0.55)
        kn = 0.070 + 0.014 * np.sin(w * 2 + 0.5)
        dk = np.minimum(np.minimum(0.565 - z, z - 0.440), np.abs(w - math.pi) * 0.085 - kn * 0.55)
        gestein(F, np.where(dk > 0.0, np.minimum(dk, 0.028), -1.0), 307, FELS_HELL, 1.05, 0.8, 0.6)
        F.h += 0.010 * glatt(-F.px, F.px, dk) * glatt(0, 0.02, dk)
        d2 = np.minimum(0.432 - z, z - 0.100)
        sch = np.minimum(d2, np.abs(w - math.pi) * 0.090 - 0.052)
        gestein(F, np.where(sch > 0.0, np.minimum(sch, 0.030), -1.0), 311, FELS_KALT, 1.0, 1.0, 0.5)
        F.h += 0.012 * glatt(-F.px, F.px, sch) * glatt(0, 0.025, sch)
        for z0, ww in ((0.395, 0.014), (0.300, 0.012), (0.195, 0.013)):
            m = kante(z - z0 - 0.010 * np.sin(w * 2), ww, F.px)
            gestein(F, np.where(m > 0.04, np.minimum(ww, 0.02), -1.0), 313, FELS, 1.1, 0.6, 0.65)
            F.h += 0.006 * m
        kratzer(F, 34, 11, beulen=10, lang=(0.02, 0.07))
        schmutz(F, 0.25 + 0.35 * glatt(0.5, 0.1, z), RUSS, 21)
    rohr("beinzeug", S, tb(zs), 14, auf, 0.903, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.95)


def schuhwerk():
    """Schwerer Felsstiefel mit Steinplatten und dicker Sohle."""
    def malen(F, w, y):
        gestein(F, F.y * 0 + 1.0, 331, FELS_KALT, 0.9, 0.8, 0.5)
        q = np.maximum(np.abs(F.x - 0.10) / 0.060, np.abs(y + 0.078) / 0.048)
        m = 1 - glatt(0.95, 1.02, q)
        gestein(F, (1 - q) * 0.05, 335, FELS_HELL, 1.05, 0.9, 0.5)
        F.h += 0.0040 * m
        for y0 in (0.020, -0.036):
            mm = kante(y - y0, 0.013, F.px)
            gestein(F, np.where(mm > 0.04, 0.02, -1.0), 337, FELS, 1.05, 0.6, 0.6)
            F.h += 0.004 * mm
        randw = np.minimum(w, TAU - w)
        sohle = 1 - glatt(0.76, 0.84, randw)
        gestein(F, np.where(sohle > 0.3, 0.02, -1.0), 339, RUSS, 1.0, 0.4, 0.3)
        F.h += sohle * 0.0045
        schmutz(F, 0.45 - 0.40 * glatt(0.6, 2.2, randw), RUSS, 23)
    schuh(malen, 0.012, 0.145)


# ---------------------------------------------------------------- Rumpf

def rumpf_auf_z(z, w):
    t = tz(z, *RZ)
    v = vorn(w)
    brust = 0.034 * v ** 2 * glatt(1.10, 1.28, z) * glatt(1.46, 1.38, z)
    bauch = 0.026 * v ** 2 * glatt(0.86, 1.00, z) * glatt(1.16, 1.04, z)
    buckel = 0.125 * glatt(1.02, 1.20, z) * glatt(1.46, 1.33, z) * (1 - v) ** 1.6
    return rumpfauf(t, w) + 0.030 + brust + bauch + buckel


def harnisch():
    """Leib aus verschmolzenen Felsbrocken: Brustplatte, Bauchschollen, Buckel mit Schlackenkämmen."""
    S = FORM["rumpf"]
    zs = [0.840, 0.895, 0.955, 0.965, 1.03, 1.045, 1.10, 1.16, 1.23, 1.30, 1.365, 1.415, 1.448]
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpf_auf_z(z, w) + klumpen(np.cos(w) * 0.15, z, z * 0.2, 501, 0.020, 8.0)

    def malen(F):
        z = 0.840 + (1.448 - 0.840) * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        v = vorn(w)
        hinten = 1 - v
        gestein(F, F.y * 0 + 1.0, 503, FELS_KALT, 0.8, 1.0, 0.5)
        # drei wulstige Bauchschollen
        for k, (za, zb) in enumerate(((0.845, 0.948), (0.952, 1.040), (1.044, 1.112))):
            e = np.minimum(z - za, zb - z)
            m = glatt(-F.px, F.px, e)
            dunkel(F, (1 - glatt(0, 0.016, -e)) * (1 - m), 0.85)
            gestein(F, np.where(e > 0, np.minimum(e, 0.03), -1.0), 505 + k, FELS if k % 2 else FELS_HELL, 1.05, 0.9, 0.55)
            F.h += 0.011 * m * glatt(0, 0.012, e)
        # mächtige Brustplatte vorn, in der Mitte gespalten
        seite = np.abs(np.abs(F.u - 0.5) - 0.25) * F.m[0]
        arm = 1.425 - 0.145 * np.exp(-((np.abs(np.abs(X) - F.m[0] * 0.25)) / 0.085) ** 2)
        pl = np.minimum(np.minimum(z - 1.100, arm - z), np.minimum(seite - 0.004, (v - 0.28) * 0.20))
        gestein(F, np.where(pl > 0, np.minimum(pl, 0.04), -1.0), 511, FELS, 1.08, 1.1, 0.45)
        F.h += 0.012 * glatt(-F.px, F.px, pl) * glatt(0, 0.03, pl)
        g = np.exp(-(X / 0.007) ** 2) * (pl > 0.012)
        F.h -= 0.012 * g
        F.farbe = misch(F.farbe, np.asarray(GLUT, np.float32), g * 0.7)
        dunkel(F, np.exp(-(X / 0.0022) ** 2) * (pl > 0.012), 0.9)
        # untere Platte schiebt sich über die Bauchschollen
        sp = 1.200 + 0.095 * np.exp(-np.abs(X) / 0.070) - 0.05 * np.abs(X)
        d2 = np.minimum(np.minimum(sp - z, z - 1.100), np.minimum(seite - 0.008, (v - 0.32) * 0.20))
        m2 = glatt(-F.px, F.px, d2)
        dunkel(F, (1 - glatt(0, 0.014, -d2)) * (1 - m2), 0.85)
        F.h += 0.008 * m2 * glatt(0, 0.010, d2)
        gestein(F, np.where(d2 > 0, np.minimum(d2, 0.03), -1.0), 513, FELS_HELL, 1.05, 1.0, 0.55)
        # Buckel: großer Felsgrat auf dem Rücken mit Schlackenplatten
        bk = glatt(1.10, 1.30, z) * glatt(1.44, 1.32, z) * hinten ** 1.4
        for z0 in (1.170, 1.255, 1.335):
            mm = kante(z - z0, 0.018, F.px) * bk * glatt(0.42, 0.26, np.abs(X))
            gestein(F, np.where(mm > 0.04, 0.03, -1.0), 515, FELS, 1.1, 1.0, 0.45)
            F.h += 0.010 * mm
        # Kettenstränge über Brust und Buckel
        for zc, steig, dicke in ((1.320, 0.26, 0.024), (1.225, -0.30, 0.024)):
            zl = zc + steig * X
            band = glatt(dicke, dicke - 0.006, np.abs(z - zl)) * glatt(0.26, 0.21, np.abs(X)) * glatt(1.06, 1.10, z) * glatt(1.44, 1.40, z)
            band = band * (0.35 + 0.65 * glatt(0.35, 0.65, v))
            kette_band(F, band, 517, KETTE, 0.009, 0.013)
        for zb, xb in ((1.290, 0.0), (1.190, 0.10), (1.190, -0.10)):
            band = glatt(0.024, 0.018, np.abs(z - (zb + 0.55 * np.abs(X - xb)))) * glatt(0.16, 0.20, hinten) * glatt(1.08, 1.14, z) * glatt(1.43, 1.38, z)
            kette_band(F, band, 519, KETTE, 0.008, 0.013)
        kratzer(F, 80, 24, beulen=22, maske=(pl > 0.012) * 0.9)
        schmutz(F, 0.28 + 0.30 * glatt(0.95, 0.84, z), RUSS, 9)
    rohr("harnisch", S, ts, 20, auf, 0.608, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.98)


def dornen():
    """Schlackendornen und Felszacken auf dem Buckel (an die Wirbelsäule gebunden)."""
    S = FORM["rumpf"]
    V, F_, U, W_ = [], [], [], []
    # (Winkel, Höhe, Länge, halbe Basis, Neigung nach oben, Drehung)
    liste = [(0.02, 1.360, 0.300, 0.050, 0.40, 0.3), (0.50, 1.310, 0.240, 0.044, 0.50, 1.1), (-0.50, 1.310, 0.240, 0.044, 0.50, 2.3),
             (0.26, 1.255, 0.230, 0.042, 0.45, 0.8), (-0.26, 1.250, 0.220, 0.040, 0.45, 1.9),
             (0.02, 1.190, 0.200, 0.040, 0.30, 0.2), (0.55, 1.195, 0.190, 0.038, 0.35, 2.8), (-0.55, 1.190, 0.190, 0.038, 0.35, 1.4),
             (0.28, 1.130, 0.170, 0.036, 0.25, 0.6), (-0.28, 1.130, 0.170, 0.036, 0.25, 2.0),
             (0.72, 1.240, 0.150, 0.032, 0.40, 1.5), (-0.72, 1.240, 0.150, 0.032, 0.40, 2.6),
             (0.02, 1.060, 0.130, 0.032, 0.20, 0.1), (0.42, 1.075, 0.130, 0.030, 0.25, 0.9), (-0.42, 1.075, 0.130, 0.030, 0.25, 2.1)]
    for w0, z0, laenge, rb, neig, dreh in liste:
        t0 = float(tz(z0, *RZ))
        p = S(np.array(t0), np.array(w0), np.array(rumpf_auf_z(z0, w0) - 0.020))
        c = np.array(S.mitte(t0))
        d = p - np.array([c[0], c[1], z0])
        d /= np.linalg.norm(d)
        d = d + np.array([0, 0, neig])
        d /= np.linalg.norm(d)
        a = np.cross(d, [0, 0, 1.0])
        if np.linalg.norm(a) < 1e-3:
            a = np.array([1.0, 0, 0])
        a /= np.linalg.norm(a)
        b = np.cross(d, a)
        a, b = a * math.cos(dreh) + b * math.sin(dreh), b * math.cos(dreh) - a * math.sin(dreh)
        tip = p + d * laenge
        o = len(V)
        for q in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
            V.append(p + a * q[0] * rb + b * q[1] * rb * 0.85)
        V.append(tip)
        for k in range(4):
            tri = [o + k, o + (k + 1) % 4, o + 4]
            if np.dot(np.cross(V[tri[1]] - V[tri[0]], V[tri[2]] - V[tri[0]]), V[tri[0]] - (p + d * 0.3 * laenge)) < 0:
                tri = tri[::-1]
            F_.append(tri)
            U.append([(0.0, 0.0), (0.05, 0.0), (0.025, 0.08)])
    W2 = []
    for i in range(0, len(V), 5):
        W2.append(fest(5, spine_02=0.75, spine_03=0.25))
    W2 = np.concatenate(W2)

    def malen(F):
        gestein(F, F.y * 0.5 + 0.02, 471, FELS, 1.05, 1.2, 0.4)
        dunkel(F, glatt(0.10, 0.16, F.y * 0.5 + 0.02), 0.55)
        kratzer(F, 20, 475, lang=(0.010, 0.04), beulen=4)
        schmutz(F, 0.05, s=27)
    teil("dornen", V, F_, U, W2, (0.10, 0.24), malen, dichte=1.15)


def guertel():
    """Breiter Felsgürtel aus verschmolzenen Platten mit Eisenringen und Kettengehänge."""
    S = FORM["rumpf"]
    g = 0.038
    z0 = 0.985

    def lage(t, w):
        return z0 - g + 2 * g * t
    qs = np.array([0.0, 0.07, 0.93, 1.0])
    ws = np.linspace(0, TAU, 21)
    a = np.array([0.046, 0.076, 0.070, 0.040])
    P = np.array([S(tz(lage(q, ws), *RZ), ws, rumpf_auf_z(lage(q, ws), ws) + a[i]) for i, q in enumerate(qs)])
    b = 1.46
    v, f, uv = gitter(P, qs, np.linspace(0, 1, 21), b, 0.070, True, drehsinn(S, [0.3, 0.4]))

    def malen(F):
        X, y = F.x - b / 2, F.y - 0.035
        gestein(F, F.y * 0 + 1.0, 91, FELS_KALT, 0.9, 0.9, 0.5)
        for yy in (-0.026, 0.026):
            mm = kante(y - yy, 0.009, F.px)
            gestein(F, np.where(mm > 0.04, 0.02, -1.0), 93, FELS, 1.15, 0.5, 0.5)
            F.h += 0.004 * mm
            niete(F, np.where(mm > 0.3, np.hypot(((X / 0.085) % 1 - 0.5) * 0.085, y - yy), 1), 0.0080, NIET)
        e = np.maximum(np.abs(X) - 0.044, np.abs(y) - 0.030)
        m = 1 - glatt(-F.px, F.px, e)
        dunkel(F, (1 - glatt(0, 0.012, -e)) * (1 - m), 0.8)
        stahl(F, (0.085, 0.075, 0.066), m, 0.75, 95)
        F.h += 0.0070 * m
        for sx in (0.24, -0.24):
            for k in range(3):
                yy = -0.040 - k * 0.028
                mm = np.exp(-(((X - sx) / 0.014) ** 2 + ((F.y - 0.035 - yy) / 0.014) ** 2))
                kette_band(F, mm, 97 + k, KETTE, 0.005, 0.013)
        schmutz(F, 0.10 + 0.5 * np.abs(y), RUSS, 19)
    teil("guertel", v, f, uv, koerpergewichte(v, "rumpf"), (b, 0.070), malen, dichte=0.96)


def halskragen():
    """Krustiger Felskragen um den Hals, zwischen die Schultern gewachsen."""
    S = FORM["hals"]
    zs = [1.425, 1.455, 1.490, 1.525, 1.560, 1.590]
    f = reihe([1.42, 1.46, 1.51, 1.56, 1.60], [0.050, 0.046, 0.040, 0.034, 0.028])
    ts = tz(zs, 1.46, 1.68)

    def auf(t, w):
        z = 1.46 + 0.22 * t
        return f(z) + 0.010 * np.sin(w * 5 + z * 30) + 0.008 * np.cos(w * 3)

    def malen(F):
        z = 1.425 + 0.165 * F.q
        gestein(F, F.y * 0 + 1.0, 361, FELS, 1.0, 1.0, 0.5)
        for z0 in (1.460, 1.515, 1.560):
            mm = kante(z - z0, 0.014, F.px)
            gestein(F, np.where(mm > 0.04, 0.025, -1.0), 363, FELS_HELL, 1.05, 0.6, 0.6)
            F.h += 0.008 * mm
        schmutz(F, 0.15 + 0.4 * glatt(0.50, 0.43, z), RUSS, 7)
    rohr("halskragen", S, ts, 16, auf, 0.165, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.92)


# ---------------------------------------------------------------- Arme

def armzeug():
    """Gewaltige Arme: Felsbrocken über dem Bizeps, riesige stückige Unterarme, kantige Fäuste."""
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.016), (0.25, 0.032), (0.34, 0.030), (0.40, 0.024), (0.455, 0.022), (0.505, 0.030), (0.515, 0.056),
                   (0.60, 0.066), (0.68, 0.060), (0.725, 0.056), (0.760, 0.070))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        bizeps = 0.020 * np.exp(-((x - 0.30) / 0.060) ** 2) * vorn(w) ** 2
        trizeps = 0.014 * np.exp(-((x - 0.33) / 0.060) ** 2) * (1 - vorn(w)) ** 2
        unterarm = 0.026 * np.exp(-((x - 0.60) / 0.050) ** 2)
        return f(x) + bizeps + trizeps + unterarm + klumpen(np.cos(w) * 0.05 + x, x, x * 0.2, 371, 0.016, 11.0)

    def malen(F):
        x = 0.16 + 0.600 * F.q
        w = F.u * TAU
        gestein(F, F.y * 0 + 1.0, 373, FELS_KALT, 0.8, 0.9, 0.4)
        d1 = np.minimum(x - 0.245, 0.425 - x)
        gestein(F, np.where(d1 > 0, np.minimum(d1, 0.025), -1.0), 375, FELS, 1.05, 0.9, 0.55)
        F.h += 0.008 * glatt(-F.px, F.px, d1) * glatt(0, 0.02, d1)
        d2 = np.minimum(x - 0.520, 0.755 - x)
        gestein(F, np.where(d2 > 0, np.minimum(d2, 0.028), -1.0), 377, FELS_HELL, 1.0, 1.1, 0.5)
        F.h += 0.010 * glatt(-F.px, F.px, d2) * glatt(0, 0.025, d2)
        for x0 in (0.565, 0.635, 0.705):
            mm = kante(x - x0, 0.014, F.px) * (x > 0.515)
            gestein(F, np.where(mm > 0.04, 0.025, -1.0), 379, FELS_KALT, 1.1, 0.7, 0.55)
            F.h += 0.007 * mm
        for x0 in (0.545, 0.690):
            riemen(F, x - x0, F.x, 0.013, (0.050, 0.044, 0.038), 0.0050, 381)
            niete(F, np.where(np.abs(x - x0) < 0.014, np.hypot((w - math.pi) * 0.070, x - x0), 1), 0.0060, NIET)
        kratzer(F, 30, 5, beulen=8, maske=(d2 > 0.01) * 1.0)
        schmutz(F, 0.25 + 0.25 * glatt(0.25, 0.17, x), RUSS, 15)
    ts = ta(xs)
    rohr("armzeug", S, ts, 12, auf, 0.600, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.030, 0, "upperarm_l", "lowerarm_l")


def haende():
    """Gewaltige Steinfausthandschuhe."""
    handschuh((0.040, 0.036, 0.033), 0.0080)


def schultern():
    """Riesige Schulterschollen aus Fels, mit hochgezogenem Brechrand."""
    S = FORM["arm"]
    m = math.pi - 0.05

    def kragen(P, ww):
        q = np.clip(1 - np.abs(ww - m) / 1.3, 0, 1) ** 0.7
        P[0, :, 2] += 0.070 * q
        P[0, :, 0] -= 0.006
        return P
    st = [dict(von=0.330, bis=0.430, a0=0.056, a1=0.060, mitte=m, halb=1.45, k=dict(clavicle_l=0.02, upperarm_l=0.98)),
          dict(von=0.270, bis=0.382, a0=0.070, a1=0.080, mitte=m, halb=1.52, k=dict(clavicle_l=0.15, upperarm_l=0.85)),
          dict(von=0.205, bis=0.332, a0=0.082, a1=0.102, mitte=m, halb=1.60, wolb=0.016, k=dict(clavicle_l=0.35, upperarm_l=0.65)),
          dict(von=0.140, bis=0.270, a0=0.080, a1=0.118, mitte=m, halb=1.68, wolb=0.044, form=kragen, k=dict(clavicle_l=0.60, upperarm_l=0.40))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(F.m[1] * 0.96 - F.y, F.m[0] / 2 - np.abs(X) + 0.002)
        gestein(F, np.where(d > 0, np.minimum(d, 0.03), -1.0), 611, FELS, 1.05, 1.0, 0.5)
        mm = kante(F.m[1] * 0.96 - F.y - 0.016, 0.014, F.px)
        gestein(F, np.where(mm > 0.04, 0.025, -1.0), 613, FELS_HELL, 1.1, 0.6, 0.55)
        F.h += 0.008 * mm
        grat = np.exp(-(X / 0.008) ** 2) * (F.y < 0.10)
        F.h += 0.007 * grat
        F.farbe = misch(F.farbe, np.asarray(FELS_HELL, np.float32), grat * 0.45)
        for sg in (-1, 1):
            grat2 = np.exp(-((X - sg * (0.060 + 0.2 * F.y)) / 0.005) ** 2) * (F.y < 0.10)
            F.h += 0.005 * grat2
        kratzer(F, 26, 27, beulen=7)
        dunkel(F, 1 - glatt(0.0, 0.030, F.y), 0.55)
        schmutz(F, 0.25, RUSS, 31)
    lamellen("schultern", S, ta, st, 9, 0.46, 0.135, malen, spiegeln=True, dichte=0.95, einzug=0.012)


# ---------------------------------------------------------------- Kopf: Steinschädel

HZ = [1.700, 1.712, 1.758, 1.812, 1.852, 1.878, 1.892]
HP = [(0.140, 0.160, 0.148), (0.134, 0.152, 0.141), (0.120, 0.136, 0.128), (0.105, 0.118, 0.112),
      (0.082, 0.092, 0.090), (0.046, 0.052, 0.052), (0.006, 0.008, 0.009)]


def hutpunkt(z, w, auf=0.0):
    z, w = np.broadcast_arrays(np.asarray(z, float), np.asarray(w, float))
    b, v, h = (np.interp(z, HZ, [p[k] for p in HP]) for k in range(3))
    c, s = np.cos(w), np.sin(w)                      # w = 0 hinten, pi vorne
    kamm = 0.012 * (np.exp(-(np.minimum(w % TAU, TAU - w % TAU) / 0.13) ** 2) + np.exp(-((w - math.pi) / 0.10) ** 2)) * glatt(1.72, 1.86, z)
    rand = glatt(1.735, 1.700, z)
    kl = klumpen(np.sin(w) * 0.12, z, z * 0.1, 401, 0.014, 12.0)
    zz = z - rand * (0.016 * np.abs(c) + 0.005)
    r = 1 + (auf + kamm + kl + 0.008 * rand) / 0.12
    return np.stack([b * s * r, -0.030 + np.where(c > 0, h, v) * c * r, zz], -1)


def helm():
    """Kantiger Schlackenschädel mit tiefen Augenhöhlen, Mundspalt und Aschekruste."""
    n = 20
    ws = np.linspace(0, TAU, n + 1)
    P = np.array([hutpunkt(z, ws) for z in HZ])
    b, h = 0.92, 0.34
    ys = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, 4], axis=0), axis=-1))]
    ys = ys / ys[-1]
    v, f, uv = gitter(P, ys, ws / TAU, b, h, True, False)
    if np.cross(v[f[40][1]] - v[f[40][0]], v[f[40][2]] - v[f[40][0]]) @ (v[f[40][0]] - [0, -0.03, 1.78]) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        X = F.x - b / 2
        front = glatt(0.25, 0.45, vorn(F.u * TAU))
        gestein(F, F.y * 0.6 + 0.02, 401, FELS, 1.05, 1.2, 0.5)
        band = kante(F.y - 0.080, 0.016, F.px)
        gestein(F, np.where(band > 0.04, 0.02, -1.0), 403, FELS_HELL, 1.08, 0.8, 0.55)
        F.h += 0.006 * band
        # Augenhöhlen (vorn): dunkle Mulden mit Glutkante
        for sx in (-0.038, 0.038):
            r = np.hypot((X - sx) / 0.026, (F.y - 0.165) / 0.026)
            mm = (1 - glatt(0.85, 1.05, r)) * front
            F.h -= 0.022 * mm
            F.farbe = misch(F.farbe, np.asarray(RUSS, np.float32), mm * 0.9)
            gl = glatt(0.85, 1.15, r) * (1 - glatt(1.15, 1.5, r)) * 0.6 * front
            F.farbe = misch(F.farbe, np.asarray(GLUT, np.float32), gl)
        # Mundspalt mit Steinstiften
        ms = np.maximum(np.abs(F.y - 0.055) - 0.007, np.abs(X) - 0.050)
        mm = (1 - glatt(-0.001, 0.001, ms)) * front
        F.h -= 0.014 * mm
        F.farbe = misch(F.farbe, np.asarray(RUSS, np.float32), mm * 0.95)
        for sx in (-0.030, 0.0, 0.030):
            zahn = np.exp(-((X - sx) / 0.004) ** 2) * (np.abs(F.y - 0.055) < 0.009) * front
            F.h += 0.006 * zahn
            F.farbe = misch(F.farbe, np.asarray(ASCHE, np.float32), zahn * 0.7)
        kamm = np.exp(-(X / 0.008) ** 2) * (F.y < 0.16)
        F.h += 0.010 * kamm
        F.farbe = misch(F.farbe, np.asarray(FELS_HELL, np.float32), kamm * 0.5)
        kratzer(F, 44, 9, beulen=14, maske=(F.y > 0.02) * 1.0)
        schmutz(F, 0.10 - 0.6 * F.y, RUSS, 27)
    teil("helm", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.15,
         zusatz={"lage": lambda u, q: hutpunkt(np.interp(q, ys, HZ), u * TAU)})


def hoerner():
    """Kurze, abgebrochene Steinhörner am Schädel."""
    V, F_, U = [], [], []
    for sx, neig, laenge, rb in ((0.085, 0.55, 0.130, 0.034), (-0.085, 0.50, 0.100, 0.030)):
        p = np.array([sx, -0.020, 1.845])
        d = np.array([sx * 2.2, 0.15, neig])
        d /= np.linalg.norm(d)
        a = np.array([0, 1.0, 0.0])
        a = a - d * np.dot(a, d)
        a /= np.linalg.norm(a)
        b = np.cross(d, a)
        o = len(V)
        n = 6
        for ring, (t, r) in enumerate(((0.0, rb), (0.55, rb * 0.72), (1.0, rb * 0.42))):
            for k in range(n):
                ang = TAU * k / n
                V.append(p + d * laenge * t + (a * math.cos(ang) + b * math.sin(ang)) * r * (1 + 0.18 * math.sin(ang * 3 + ring)))
        for ring in range(2):
            for k in range(n):
                q = [o + ring * n + k, o + ring * n + (k + 1) % n, o + (ring + 1) * n + (k + 1) % n, o + (ring + 1) * n + k]
                if np.dot(np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]]), V[q[0]] - (p + d * laenge * 0.3)) < 0:
                    q = q[::-1]
                F_.append(q)
                U.append([(0.0, 0.0), (0.04, 0.0), (0.04, 0.05), (0.0, 0.05)])
        o2 = o + 2 * n
        V.append(p + d * laenge * 1.04)
        tip = len(V) - 1
        for k in range(n):
            F_.append([o2 + k, o2 + (k + 1) % n, tip])
            U.append([(0.0, 0.0), (0.02, 0.0), (0.01, 0.02)])

    def malen(F):
        gestein(F, F.y * 0.5 + 0.02, 451, FELS_HELL, 1.08, 1.0, 0.6)
        schmutz(F, 0.10, RUSS, 453)
    teil("hoerner", np.array(V), F_, U, fest(len(V), Head=1.0), (0.22, 0.15), malen, dichte=1.1)


# ---------------------------------------------------------------- Stoff

def schurz():
    """Zerlumpte, angesengte Stoffschöße (Stoff für ClothSim), mit Aschekruste und Brandlöchern."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0052, 0.0007, 421, 0.02)
        n = fbm(np.stack([(F.u - 0.5) * 10, t * 0.6, t * 0], -1), 1.0, 3, 423)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0085 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.20 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0028, 13, 425)
        asch = glatt(0.72, 1.10, t + 0.14 * fbm(F.p, 9, 3, 427))
        F.farbe = misch(F.farbe, np.asarray(ASCHE, np.float32) * 0.55, asch * 0.45)
        F.rau = F.rau + (1 - F.rau) * asch * 0.3
        q = np.maximum(np.abs(F.x - F.m[0] * 0.34) / 0.075, np.abs(F.y - 0.24) / 0.090)
        fl = 1 - glatt(0.96, 1.02, q)
        tuch(F, TUCH_HELL, fl, 0.0032, 0.0006, 429, 0.03)
        F.h += 0.0022 * fl
        naehte(F, (q - 0.90) * 0.080, F.x + F.y, fl, 0.013)
        q2 = np.maximum(np.abs(F.x - F.m[0] * 0.68) / 0.060, np.abs(F.y - 0.36) / 0.070)
        fl2 = 1 - glatt(0.96, 1.02, q2)
        tuch(F, TUCH_DUNKEL, fl2, 0.0030, 0.0006, 431, 0.03)
        naehte(F, (q2 - 0.90) * 0.065, F.x - F.y, fl2, 0.012)
        band = glatt(0.016, 0.009, np.abs(F.y - 0.055 - 0.02 * np.sin(F.u * 6)))
        kette_band(F, band, 433, KETTE, 0.006, 0.013)
        schmutz(F, 0.50 * glatt(0.35, 1.0, t) + 0.08, RUSS, 27)
        F.rau = np.clip(F.rau, 0.85, 1)
        saum(F, F.y, 0.12, 435, 7.5)
        for x, y, r, s in ((0.30, 0.16, 0.022, 1), (0.95, 0.20, 0.026, 2), (0.64, 0.31, 0.015, 3), (0.16, 0.33, 0.012, 4), (1.16, 0.34, 0.018, 5)):
            loch(F, x, y, r, 439 + s)
    schoss(malen, z=0.955, auf=0.050, winkel=0.30, lang=0.56, weit=0.160, sp=10, ze=6, masse=(1.60, 0.52))


def umhang_kurz():
    """Verbranntes, zerlumptes Umhangstuch (Stoff für ClothSim)."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0050, 0.0007, 451, 0.02)
        n = fbm(np.stack([(F.u - 0.5) * (6.5 - 1.8 * t), t * 0.5, t * 0], -1), 1.0, 3, 453)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0100 * k
        F.farbe *= (1 + 0.36 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0032, 10, 455)
        asch = glatt(0.76, 1.12, t + 0.16 * fbm(F.p, 8, 3, 457))
        F.farbe = misch(F.farbe, np.asarray(ASCHE, np.float32) * 0.50, asch * 0.40)
        streifen = glatt(0.62, 0.72, fbm(np.stack([(F.u - 0.5) * 30, t * 2.0, t * 0], -1), 1.0, 2, 459)) * glatt(0.3, 0.9, t)
        F.a *= 1 - 0.85 * streifen
        q = np.maximum(np.abs(F.x - F.m[0] * 0.34) / 0.080, np.abs(F.y - 0.30) / 0.090)
        fl = 1 - glatt(0.96, 1.02, q)
        tuch(F, TUCH_HELL, fl, 0.0032, 0.0006, 461, 0.03)
        F.h += 0.0020 * fl
        naehte(F, (q - 0.90) * 0.085, F.x + F.y, fl, 0.013)
        naehte(F, F.y - 0.040, F.x, 1.0, 0.014)
        schmutz(F, 0.50 * glatt(0.35, 1.0, t) + 0.06, RUSS, 25)
        F.rau = np.clip(F.rau, 0.85, 1)
        for x, y, r, s in ((0.24, 0.24, 0.022, 1), (0.62, 0.20, 0.028, 2), (0.48, 0.36, 0.014, 3), (0.80, 0.34, 0.016, 4)):
            loch(F, x, y, r, 465 + s)
    umhang(malen, 0.86, (0.235, 0.200), 0.040)


BAU = [("Beinzeug", beinzeug), ("Schuhwerk", schuhwerk), ("Leib", harnisch), ("Schlackendornen", dornen), ("Gürtel", guertel), ("Felskragen", halskragen),
       ("Arme", armzeug), ("Fäuste", haende), ("Schulterschollen", schultern), ("Kopf und Augen", kopf), ("Steinschädel", helm), ("Hörner", hoerner),
       ("Schöße", schurz), ("Umhang", umhang_kurz)]

start("aschekoloss", BAU)
