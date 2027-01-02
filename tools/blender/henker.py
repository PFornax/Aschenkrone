"""Henker Gorm (Miniboss "henker") -> assets/models/henker/

Großer, breitschultriger Henker: dunkle, abgewetzte Henkerhaube mit lederner Fratzmaske (Augenlöcher,
Mundschlitz, Blut), grobe braun-schwarze Wollkutte mit Lederbrustpolster und Kettensträngen, schwere
eiserne Schulterkacheln, lederne Unterarmschienen, breiter Gurt mit Kettenschnalle, lange, blutige
Lederschürze (Stoff für ClothSim) und zerlumpter Wollumhang (Stoff).
Die Waffe (w_axe) hält das Spiel in die Hand.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

EISEN = (0.082, 0.077, 0.072)
KANTE = (0.275, 0.265, 0.245)
LDR = (0.040, 0.026, 0.017)          # abgewetztes, dunkles Leder
LDR_HELL = (0.062, 0.041, 0.026)
RIEMEN = (0.032, 0.020, 0.013)
TUCH = (0.034, 0.029, 0.024)          # grobe, dunkle Wolle
TUCH_HELL = (0.052, 0.044, 0.035)
TUCH_DUNKEL = (0.019, 0.016, 0.013)
BINDE = (0.068, 0.055, 0.040)
KETTE = (0.082, 0.078, 0.072)
NIET = (0.205, 0.162, 0.098)
HAUT = (0.098, 0.066, 0.046)
HAUT_HELL = (0.138, 0.096, 0.068)
BLUT = (0.062, 0.012, 0.010)
BLUT_TROCKEN = (0.036, 0.013, 0.010)
KOERPER.update(rumpf=0.050, arme=0.048, beine=0.048)


def stufen(*paare):
    """Auftrag aus Stützpunkten (Lage, Auftrag); gleiche Lage zweimal ergibt eine Kante."""
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


# ---------------------------------------------------------------- Haut malen

def haut(F, s=0, hell=1.0, schmutz_m=-1.0):
    """Grobe, verschmutzte, vernarbte Haut mit Adern und Poren."""
    grob = fbm(F.p, 8.0, 4, s)
    fein = fbm(F.p, 52.0, 3, s + 2)
    c = np.asarray(HAUT, np.float32) * hell * (1 + 0.32 * grob + 0.16 * fein)[..., None]
    ad = glatt(0.50, 0.95, 1 - np.abs(fbm(F.p, 20.0, 3, s + 7)))
    c = misch(c, np.asarray([0.060, 0.055, 0.068], np.float32), ad * 0.32)
    bl = glatt(0.30, 0.9, fbm(F.p, 6.0, 3, s + 11))
    c = misch(c, np.asarray(HAUT_HELL, np.float32) * hell, bl * 0.28)
    F.farbe = c.astype(np.float32)
    F.h = F.h + 0.0007 * fein + 0.0004 * grob
    F.rau = 0.66 + 0.13 * fein + 0.08 * grob
    F.met = F.met * 0.0
    if schmutz_m >= 0:
        schmutz_m2(F, schmutz_m, s=s + 3)


def schmutz_m2(F, m, farbe=(0.030, 0.022, 0.016), s=0):
    n = fbm(F.p, 13.0, 3, s)
    k = np.clip(m * (0.55 + 0.75 * n), 0, 1.2)
    F.farbe = misch(F.farbe, np.asarray(farbe, np.float32), k * 0.75)
    F.rau = F.rau + (1.0 - F.rau) * k * 0.5


def narbe(F, x, y, a, l, w=0.0014, farbe=(0.150, 0.104, 0.082)):
    u = (F.x - x) * math.cos(a) + (F.y - y) * math.sin(a)
    d = -(F.x - x) * math.sin(a) + (F.y - y) * math.cos(a)
    m = (1 - glatt(0.0, 1.0, np.abs(d) / w)) * (np.abs(u) < l / 2)
    F.h = F.h + 0.0016 * m
    F.farbe = misch(F.farbe, np.asarray(farbe, np.float32), m * 0.72)
    dunkel(F, np.exp(-(np.abs(d) / (w * 2.6)) ** 2) * (np.abs(u) < l / 2 + 0.004) * (1 - m), 0.35)


def kette_band(F, m, s=0, farbe=KETTE, dick=0.008, ring=0.011):
    """Aufgeschnürte Kette: dunkler Grund, darauf glänzende Glieder."""
    dunkel(F, m, 0.80)
    F.farbe = misch(F.farbe, np.asarray([0.026, 0.022, 0.018], np.float32), m * 0.70)
    ketten(F, m, farbe, ring, 0.72, s)
    F.h = F.h + dick * m * (0.55 + 0.45 * np.abs(fbm(F.p, 60.0, 2, s + 1)))


def eisen(F, d, s=0, dick=0.0050, wulst=0.010, rost=0.60):
    """Schwere geschmiedete Platte: Beulen, blanke Kante, viel Rost."""
    m = blech(F, d, EISEN, rost, s, dick, wulst, KANTE)
    z = zellen(F.p, 40.0, s + 7)
    F.h += m * 0.0012 * glatt(0.0, 0.7, z)
    return m


def fleck(F, x, y, b, h, farbe=LDR_HELL, s=0):
    """Aufgenähter Lederflicken mit umlaufender Naht."""
    q = np.maximum(np.abs(F.x - x) / b, np.abs(F.y - y) / h)
    m = 1 - glatt(0.95, 1.02, q + 0.05 * fbm(F.p, 55, 2, s))
    leder(F, farbe, m, 0.0007, 0.62, 0.9, s)
    F.h += 0.0018 * m
    naehte(F, (q - 0.90) * min(b, h), F.x + F.y, 1.0, 0.012)
    return m


# ---------------------------------------------------------------- Beine

def beinzeug():
    """Dicke Lederhose, ab Knie stramme Wickel mit Eisenbeinschiene."""
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.008), (0.86, 0.022), (0.74, 0.021), (0.62, 0.019), (0.500, 0.021), (0.494, 0.013), (0.44, 0.015),
                   (0.30, 0.014), (0.15, 0.016), (0.082, 0.028))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        muskel = 0.012 * np.exp(-((z - 0.70) / 0.10) ** 2) + 0.008 * np.exp(-((z - 0.42) / 0.06) ** 2)
        return f(z) + muskel + 0.008 * vorn(w) ** 6 * glatt(0.10, 0.22, z) * glatt(0.47, 0.42, z)

    def malen(F):
        z = 0.985 - 0.903 * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        leder(F, LDR, None, 0.0008, 0.60, 0.9, 301)
        falten(F, 0.0048, (13, 13, 38), 303)
        # Lederhose: Längsnaht, Flicken, Risse
        naehte(F, X - F.m[0] * 0.06, F.y, 1.0, 0.012)
        fleck(F, F.m[0] * 0.62, 0.70, 0.048, 0.060, LDR_HELL, 305)
        fleck(F, F.m[0] * 0.34, 0.85, 0.038, 0.046, (0.058, 0.037, 0.024), 307)
        # Knie: genarbter Lederschutz mit Naht
        kn = np.hypot((X) / 0.062, (z - 0.505) / 0.072) - 1
        mk = 1 - glatt(-0.02, 0.02, kn)
        leder(F, LDR_HELL, mk, 0.0008, 0.55, 0.9, 309)
        F.h += 0.0030 * mk
        naehte(F, (kn + 0.08) * 0.06, np.arctan2(z - 0.505, X) * 0.06, 1.0, 0.012)
        # zerfetzte Hosenkante über den Wickeln
        ris = glatt(-0.001, 0.001, 0.496 + 0.020 * np.sin(X * 90 + 0.8) + 0.014 * fbm(F.p, 40, 2, 7) - z)
        F.farbe = misch(F.farbe, np.array(TUCH_DUNKEL) * 0.7, ris * 0.7)
        # Wickel unter dem Knie
        mw = glatt(0.499, 0.492, z)
        tuch(F, BINDE, mw, 0.0032, 0.0006, 307, 0.5)
        qq = (z + 0.028 * np.sin(w + 0.6) + 0.010 * np.sin(w * 2)) / 0.034
        ph = qq - np.floor(qq)
        F.h += mw * 0.0040 * (1 - ph * 0.75) * (ph > 0.06)
        dunkel(F, mw * np.exp(-ph * 13) * (ph < 0.26), 0.55)
        # Eisenbeinschiene auf dem Schienbein
        d2 = np.minimum(0.448 - z, z - 0.135)
        sch = np.minimum(d2, np.abs(w - math.pi) * 0.085 - 0.040)
        eisen(F, np.where(sch > 0.0, np.minimum(sch, 0.016), -1.0), 311, 0.0055, 0.008)
        g = np.exp(-(((w - math.pi) * 0.085) / 0.0042) ** 2) * (d2 > 0.012)
        F.h += 0.0040 * g
        F.farbe = misch(F.farbe, np.array(KANTE), g * 0.42)
        for z0 in (0.400, 0.290, 0.180):
            riemen(F, z - z0 - 0.008 * np.sin(w), F.x, 0.0105, RIEMEN, 0.0042, 313)
            schnalle(F, F.x - F.m[0] * 0.22, z - z0 - 0.008 * np.sin(w), 0.010, 0.012, 0.0026, NIET)
        kratzer(F, 34, 11, beulen=10, maske=(d2 > 0.01) * 1.0)
        schmutz(F, 0.22 - 2.2 * (z - 0.40), s=21)
    rohr("beinzeug", S, tb(zs), 12, auf, 0.903, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def schuhwerk():
    """Schwerer Stiefel mit eiserner Kappe und dicker Sohle."""
    def malen(F, w, y):
        leder(F, LDR, None, 0.0008, 0.60, 0.9, 331)
        falten(F, 0.0030, (14, 14, 28), 333)
        q = np.maximum(np.abs(F.x - 0.10) / 0.056, np.abs(y + 0.080) / 0.044)
        m = 1 - glatt(0.95, 1.02, q)
        leder(F, (0.052, 0.033, 0.022), m, 0.0005, 0.7, 0.9, 335)
        F.h += 0.0022 * m
        naehte(F, (q - 0.90) * 0.045, F.x + y, 1.0, 0.011)
        # eiserne Schuhkappe
        v = glatt(-0.104, -0.120, y)
        eisen(F, np.where(v > 0.04, 0.022, -1.0), 337, 0.0045, 0.007)
        F.h += v * 0.0050
        g = np.exp(-((F.x - 0.10) / 0.0042) ** 2) * v
        F.h += 0.0030 * g
        F.farbe = misch(F.farbe, np.array(KANTE), g * 0.42)
        rand = np.exp(-((y + 0.106) / 0.005) ** 2) * v
        F.farbe = misch(F.farbe, np.array(KANTE), rand * 0.5)
        for xx in (0.060, 0.140):
            niete(F, np.hypot(F.x - xx, y + 0.126), 0.0052, NIET)
        kratzer(F, 14, 3, maske=v)
        # dicke Sohle mit Nagelreihe
        randw = np.minimum(w, TAU - w)
        sohle = 1 - glatt(0.76, 0.84, randw)
        leder(F, (0.030, 0.021, 0.015), sohle, 0.0004, 0.88, 0.5, 183)
        F.h += sohle * 0.0030
        niete(F, np.where(sohle > 0.3, np.hypot((F.x / 0.040) % 1 - 0.5, (y + 0.04) / 0.10), 1), 0.0042, NIET)
        for y0 in (0.020, -0.036):
            riemen(F, y - y0, F.x, 0.011, RIEMEN, 0.0045, 185)
            schnalle(F, F.x - F.m[0] * 0.33, y - y0, 0.012, 0.013, 0.0028, NIET)
        schmutz(F, 0.40 - 0.45 * glatt(0.6, 2.2, randw), s=23)
    schuh(malen, 0.005, 0.135)


# ---------------------------------------------------------------- Rumpf

HZ = [1.700, 1.712, 1.758, 1.812, 1.852, 1.878, 1.892]
HP = [(0.132, 0.150, 0.140), (0.126, 0.142, 0.133), (0.112, 0.126, 0.120), (0.097, 0.109, 0.104),
      (0.074, 0.083, 0.081), (0.042, 0.048, 0.048), (0.005, 0.007, 0.008)]


def hutpunkt(z, w, auf=0.0):
    z, w = np.broadcast_arrays(np.asarray(z, float), np.asarray(w, float))
    b, v, h = (np.interp(z, HZ, [p[k] for p in HP]) for k in range(3))
    c, s = np.cos(w), np.sin(w)                      # w = 0 hinten, pi vorne
    kamm = 0.009 * (np.exp(-(np.minimum(w % TAU, TAU - w % TAU) / 0.15) ** 2) + np.exp(-((w - math.pi) / 0.15) ** 2)) * glatt(1.74, 1.86, z)
    rand = glatt(1.728, 1.704, z)
    zz = z - rand * (0.014 * np.abs(c) + 0.004)
    r = 1 + (auf + kamm + 0.008 * rand) / 0.12
    return np.stack([b * s * r, -0.030 + np.where(c > 0, h, v) * c * r, zz], -1)


def buckel(z, w):
    """Auftrag des Rückenhöckers (Meter)."""
    hinten = 1 - vorn(w)
    return 0.105 * glatt(1.06, 1.21, z) * glatt(1.44, 1.33, z) * hinten ** 1.8


def rumpf_auf_z(z, w):
    t = tz(z, *RZ)
    v = vorn(w)
    brust = 0.022 * v ** 2 * glatt(1.10, 1.28, z) * glatt(1.44, 1.36, z)
    bauch = 0.014 * v ** 2 * glatt(0.88, 1.00, z) * glatt(1.14, 1.04, z)
    return rumpfauf(t, w) + 0.020 + brust + bauch + buckel(z, w)


def harnisch():
    """Dicker Lederharnisch: Bauchbänder, Brustplatte aus Eisen, Buckel mit Ketten."""
    S = FORM["rumpf"]
    zs = [0.850, 0.90, 0.955, 0.965, 1.03, 1.045, 1.10, 1.16, 1.23, 1.30, 1.365, 1.415, 1.448]
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpf_auf_z(z, w)

    def malen(F):
        z = 0.850 + (1.448 - 0.850) * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        v = vorn(w)
        hinten = 1 - v
        # Grund: grobe dunkle Wollkutte
        tuch(F, TUCH, None, 0.0044, 0.0006, 501, 0.38)
        falten(F, 0.0040, (10, 10, 26), 503)
        n_k = fbm(np.stack([(F.u - 0.5) * 9, z * 2.2, z * 0], -1), 1.0, 3, 502)
        F.h += 0.0070 * (1 - 2 * np.abs(n_k))
        F.farbe *= (1 + 0.30 * np.clip(1 - 2 * np.abs(n_k), -1, 1))[..., None]
        # Bauchbänder (Lederstreifen mit Naht und Nieten)
        for k, (za, zb) in enumerate(((0.852, 0.945), (0.949, 1.032), (1.036, 1.105))):
            e = np.minimum(z - za, zb - z)
            m = glatt(-0.0012, 0.0012, e)
            dunkel(F, np.exp(-np.clip(-e, 0, 1) * 150) * (1 - m), 0.75)
            leder(F, LDR_HELL if k % 2 else LDR, m, 0.0008, 0.55, 0.9, 505 + k)
            F.h += 0.0050 * m * glatt(0, 0.004, e)
            naehte(F, e - 0.014, X, m, 0.014)
            q = ((X / 0.085 + 0.5 * k) % 1 - 0.5) * 0.085
            niete(F, np.where(e > 0.022, np.hypot(q, z - (za + 0.036)), 1), 0.0060, NIET)
            F.farbe = misch(F.farbe, np.array(KANTE), m * (1 - glatt(0, 0.004, e)) * 0.25)
        # Brust: aufgenähtes, dickes Lederbrustpolster (vorne), darunter Kutte
        seite = np.abs(np.abs(F.u - 0.5) - 0.25) * F.m[0]
        arm = 1.425 - 0.140 * np.exp(-((np.abs(np.abs(X) - F.m[0] * 0.25)) / 0.080) ** 2)
        pl = np.minimum(np.minimum(z - 1.098, arm - z), np.minimum(seite - 0.004, (v - 0.30) * 0.20))
        mp = glatt(-F.px, F.px, pl)
        dunkel(F, (1 - glatt(0, 0.012, -pl)) * (1 - mp), 0.7)
        leder(F, LDR, mp, 0.0009, 0.56, 0.95, 511)
        F.h += 0.0042 * mp * glatt(0, 0.006, pl)
        naehte(F, pl - 0.022, X + z, mp, 0.013)
        # Mittelgrat als Naht
        g = np.exp(-(X / 0.0030) ** 2) * (pl > 0.012)
        F.h += 0.0036 * g
        F.farbe = misch(F.farbe, np.array(TUCH_DUNKEL), g * 0.55)
        # aufgesetzte untere Platte läuft in der Mitte spitz hoch
        sp = 1.185 + 0.100 * np.exp(-np.abs(X) / 0.060) - 0.05 * np.abs(X)
        d2 = np.minimum(np.minimum(sp - z, z - 1.098), np.minimum(seite - 0.008, (v - 0.34) * 0.20))
        m2 = glatt(-F.px, F.px, d2)
        dunkel(F, (1 - glatt(0, 0.010, -d2)) * (1 - m2), 0.7)
        F.h += 0.0045 * m2 * glatt(0, 0.004, d2)
        leder(F, LDR_HELL, m2, 0.0008, 0.54, 0.92, 512)
        naehte(F, d2 - 0.018, X - z, m2, 0.012)
        for sx in (-1, 1):
            for z0 in (1.130, 1.210, 1.290):
                for kx in (0.070, 0.150):
                    niete(F, np.where((pl > 0.02), np.hypot(np.abs(X) - kx, z - z0), 1), 0.0068, NIET)
        kratzer(F, 80, 24, beulen=22, maske=(pl > 0.012) * 0.9)
        # Kettenstränge quer über Brust und Buckel
        for zc, steig, dicke in ((1.300, 0.30, 0.026), (1.215, -0.34, 0.026)):
            zl = zc + steig * X
            band = glatt(dicke, dicke - 0.006, np.abs(z - zl)) * glatt(0.27, 0.22, np.abs(X)) * glatt(1.06, 1.10, z) * glatt(1.44, 1.40, z)
            band = band * (0.35 + 0.65 * glatt(0.35, 0.65, v))
            kette_band(F, band, 515, KETTE, 0.009, 0.012)
        # Ketten über den Buckel (Rücken)
        for zb, xb in ((1.290, 0.0), (1.200, 0.09), (1.200, -0.09)):
            band = glatt(0.025, 0.019, np.abs(z - (zb + 0.55 * np.abs(X - xb)))) * glatt(0.16, 0.20, hinten) * glatt(1.08, 1.14, z) * glatt(1.43, 1.38, z)
            kette_band(F, band, 517, KETTE, 0.008, 0.012)
        # Lederne Schulterpasse
        my = glatt(1.350, 1.372, z)
        leder(F, LDR_HELL, my, 0.0008, 0.58, 0.9, 519)
        F.h += 0.0036 * my
        naehte(F, z - 1.358, F.y, my, 0.012)
        # Rücken: genarbte Lederplatten mit Nähten auf dem Buckel
        for k in range(3):
            z0 = 1.150 + k * 0.085
            m = kante(z - z0, 0.012, F.px) * glatt(0.55, 0.85, hinten) * glatt(0.17, 0.10, np.abs(X))
            dunkel(F, kante(z - z0, 0.022, F.px) * (1 - m) * glatt(0.55, 0.85, hinten) * (np.abs(X) < 0.16) * (np.abs(X) > 0.07), 0.5)
            naehte(F, z - z0, X, glatt(0.55, 0.85, hinten) * (np.abs(X) < 0.16), 0.014)
        # ausgefranste Unterkante
        naehte(F, F.y - 0.014, X)
        schmutz(F, 0.26 - 2.4 * (z - 0.850), s=9)
    rohr("harnisch", S, ts, 20, auf, 0.598, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.96)


def dornen():
    """Eiserne Dornen auf dem Buckel (an die Wirbelsäule gebunden)."""
    S = FORM["rumpf"]
    V, F_, U, W_ = [], [], [], []
    # (winkel, Höhe, Länge, halbe Basis, Neigung nach oben, Drehung)
    liste = [(0.02, 1.345, 0.150, 0.030, 0.35, 0.3), (0.46, 1.300, 0.120, 0.026, 0.45, 1.1), (-0.46, 1.300, 0.120, 0.026, 0.45, 2.3),
             (0.24, 1.250, 0.115, 0.026, 0.35, 0.8), (-0.26, 1.245, 0.110, 0.025, 0.35, 1.9),
             (0.02, 1.215, 0.100, 0.024, 0.20, 0.2), (0.50, 1.205, 0.095, 0.022, 0.25, 2.8), (-0.50, 1.200, 0.095, 0.022, 0.25, 1.4),
             (0.26, 1.160, 0.085, 0.021, 0.20, 0.6), (-0.26, 1.160, 0.085, 0.021, 0.20, 2.0)]
    for w0, z0, laenge, rb, neig, dreh in liste:
        t0 = float(tz(z0, *RZ))
        p = S(np.array(t0), np.array(w0), np.array(rumpf_auf_z(z0, w0) - 0.012))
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
    # Gewichte je Ecke neu (oben hatte nur der letzte Block 5 Ecken)
    W2 = []
    for i in range(0, len(V), 5):
        W2.append(fest(5, spine_02=0.75, spine_03=0.25))
    W2 = np.concatenate(W2)

    def malen(F):
        blech(F, F.y * 0.5 + 0.02, EISEN, 0.55, 471, 0.004, 0.006, KANTE)
        # Rost und Spitzen
        rost = glatt(0.30, 0.85, fbm(F.p, 24.0, 3, 473))
        F.farbe = misch(F.farbe, np.array([0.095, 0.050, 0.028]), rost * 0.6)
        kratzer(F, 20, 475, lang=(0.010, 0.03), beulen=4)
        schmutz(F, 0.05, s=27)
    teil("dornen", V, F_, U, W2, (0.06, 0.16), malen, dichte=1.15)


def guertel():
    """Breiter Ledergurt mit großer Eisenschnalle, Nieten und Kettengehänge."""
    S = FORM["rumpf"]
    g = 0.032
    z0 = 0.985

    def lage(t, w):
        return z0 - g + 2 * g * t
    qs = np.array([0.0, 0.07, 0.93, 1.0])
    ws = np.linspace(0, TAU, 21)
    a = np.array([0.040, 0.066, 0.062, 0.036])
    P = np.array([S(tz(lage(q, ws), *RZ), ws, rumpf_auf_z(lage(q, ws), ws) + a[i]) for i, q in enumerate(qs)])
    b = 1.42
    v, f, uv = gitter(P, qs, np.linspace(0, 1, 21), b, 0.064, True, drehsinn(S, [0.3, 0.4]))

    def malen(F):
        X, y = F.x - b / 2, F.y - 0.032
        leder(F, RIEMEN, None, 0.0008, 0.52, 0.95, 91)
        F.h += 0.0030 * (1 - glatt(0.022, 0.024, np.abs(y)))
        naehte(F, np.abs(y) - 0.026, X, 1.0, 0.012)
        q = ((X / 0.080) % 1 - 0.5) * 0.080
        niete(F, np.where(np.abs(X) > 0.10, np.hypot(q, y), 1), 0.0072, NIET)
        # große Eisenschnalle
        e = np.maximum(np.abs(X) - 0.036, np.abs(y) - 0.028)
        m = 1 - glatt(-F.px, F.px, e)
        dunkel(F, (1 - glatt(0, 0.010, -e)) * (1 - m), 0.7)
        stahl(F, (0.16, 0.155, 0.15), m, 0.75, 93)
        F.h += 0.0060 * m
        # Kettenöse mit Dorn
        F.farbe = misch(F.farbe, np.array(KANTE), kante(y, 0.0042, F.px) * (np.abs(X) < 0.036) * 0.5)
        # Kettengehänge an der linken Hüfte (gemalt)
        for sx, zc in ((0.20, 0.0), (-0.22, 0.0)):
            for k in range(3):
                yy = -0.040 - k * 0.026
                mm = np.exp(-(((X - sx) / 0.013) ** 2 + ((F.y - 0.030 - yy) / 0.013) ** 2))
                kette_band(F, mm, 95 + k, KETTE, 0.005, 0.012)
        schmutz(F, 0.10 + 0.5 * np.abs(y), s=19)
    teil("guertel", v, f, uv, koerpergewichte(v, "rumpf"), (b, 0.064), malen, dichte=0.96)


def halsberge():
    """Kettenkragen (Aventail) um den Hals, bis auf die Schultern gezogen."""
    S = FORM["hals"]
    zs = [1.438, 1.472, 1.512, 1.552, 1.592, 1.622]
    f = reihe([1.43, 1.47, 1.52, 1.57, 1.62, 1.64], [0.050, 0.038, 0.028, 0.022, 0.018, 0.015])
    ts = tz(zs, 1.46, 1.68)

    def malen(F):
        ketten(F, None, KETTE, 0.0115, 0.85, 361)
        z = 1.438 + 0.184 * F.q
        # ausgerissene Kante unten
        ris = glatt(-0.001, 0.001, 1.460 + 0.012 * np.sin(F.x * 100) + 0.010 * fbm(F.p, 40, 2, 5) - z)
        F.farbe = misch(F.farbe, np.array([0.018, 0.016, 0.014]), ris * 0.8)
        schmutz(F, 0.28 - 1.5 * (z - 1.43), s=7)
    rohr("halskette", S, ts, 14, lambda t, w: f(1.46 + 0.22 * t), 0.184, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.9)


# ---------------------------------------------------------------- Arme

def armzeug():
    """Nackter, muskulöser Oberarm mit Narben, dicker Lederstulp mit Eisenbändern am Unterarm."""
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.014), (0.25, 0.026), (0.34, 0.022), (0.40, 0.018), (0.455, 0.016), (0.505, 0.018), (0.515, 0.036),
                   (0.60, 0.036), (0.68, 0.028), (0.725, 0.026), (0.752, 0.040))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        bizeps = 0.014 * np.exp(-((x - 0.30) / 0.060) ** 2) * vorn(w) ** 2
        trizeps = 0.010 * np.exp(-((x - 0.33) / 0.060) ** 2) * (1 - vorn(w)) ** 2
        unterarm = 0.008 * np.exp(-((x - 0.60) / 0.050) ** 2)
        return f(x) + bizeps + trizeps + unterarm

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        v = vorn(w)
        # Oberarm und Ellbogen: Ärmel aus dunkler Wolle, unten blutig und ausgefranst
        ms = glatt(0.448, 0.420, x)
        tuch(F, TUCH, ms, 0.0044, 0.0006, 371, 0.40)
        falten(F, 0.0032, (22, 9, 9), 373)
        n_k = fbm(np.stack([(w / TAU) * 4, x * 14, x * 0], -1), 1.0, 3, 374)
        F.h += 0.0055 * ms * (1 - 2 * np.abs(n_k))
        F.farbe *= (1 + 0.28 * np.clip(1 - 2 * np.abs(n_k), -1, 1) * ms)[..., None]
        naehte(F, x - 0.452, F.y, 1.0, 0.013)
        blutspritzer(F, 375, 0.55 * glatt(0.30, 0.44, x))
        # schmutzige Haut am Ellbogen unter dem gerissenen Ärmel
        mh = 1 - ms
        haut(F, 371, schmutz_m=-1)
        F.farbe = misch(F.farbe, np.asarray(TUCH, np.float32), ms)
        schmutz_m2(F, 0.40 + 0.25 * glatt(0.25, 0.17, x), s=15)
        # Lederstulp am Unterarm
        ms = glatt(0.505, 0.515, x)
        leder(F, LDR, ms, 0.0009, 0.58, 0.9, 377)
        falten(F, 0.0028, (28, 10, 10), 379)
        F.h += 0.0055 * ms * glatt(0, 0.015, x - 0.500)
        naehte(F, x - 0.530, F.y, ms, 0.013)
        for x0 in (0.560, 0.635, 0.706):
            m = kante(x - x0, 0.015, F.px) * (x > 0.515)
            eisen(F, np.where(m > 0.04, 0.013, -1.0), 381, 0.0040, 0.0)
            F.h += 0.0040 * m
            F.farbe = misch(F.farbe, np.array(KANTE), (1 - glatt(0.0, 0.003, np.abs(np.abs(x - x0) - 0.015))) * m * 0.4)
            q = ((w / 0.9) % 1 - 0.5) * 0.9
            niete(F, np.where(m > 0.4, np.hypot((w - math.pi) * 0.052, x - x0), 1), 0.0058, NIET)
        kratzer(F, 30, 5, beulen=8, maske=ms)
        # Lederarmband: Handgelenk mit Riemen
        riemen(F, x - 0.742, F.x, 0.012, RIEMEN, 0.0042, 383)
        blutspritzer(F, 385, 0.45)
    ts = ta(xs)
    rohr("armzeug", S, ts, 12, auf, 0.592, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def haende():
    """Dicke Lederhandschuhe."""
    handschuh(LDR, 0.0042)


# ---------------------------------------------------------------- Kopf: Henkerhaube und Ledermaske

def henkerhaube():
    """Dunkle Wollhaube (Henkerkapuze) mit Flicken, Nähten und Ruß."""
    def extra(F, s, d):
        q = np.maximum(np.abs(s - 0.52) / 0.34, np.abs(F.y - 0.170) / 0.075)
        m = 1 - glatt(0.95, 1.02, q)
        tuch(F, TUCH_HELL, m, 0.0034, 0.0005, 47, 0.4)
        F.h += 0.0018 * m
        naehte(F, (q - 0.90) * 0.085, s + F.y, 1.0, 0.012)
        q2 = np.maximum(np.abs(s + 0.48) / 0.26, np.abs(F.y - 0.260) / 0.060)
        m2 = 1 - glatt(0.95, 1.02, q2)
        tuch(F, LDR_HELL, m2, 0.0030, 0.0005, 48, 0.4)
        F.h += 0.0022 * m2
        naehte(F, (q2 - 0.90) * 0.065, s - F.y, 1.0, 0.011)
        schmutz(F, 0.22 - 0.5 * F.q, (0.034, 0.028, 0.023), 49)
    haube(TUCH, (0.050, 0.042, 0.034), extra)


MZ = [1.572, 1.592, 1.626, 1.666, 1.700, 1.728, 1.742]
MR = [0.046, 0.064, 0.080, 0.089, 0.094, 0.092, 0.086]       # halbe Breite
MF = [0.074, 0.092, 0.106, 0.117, 0.123, 0.120, 0.112]       # Vorstoß nach vorn
AMAX = 1.16


def maskenpunkt(z, a, auf=0.0):
    z, a = np.broadcast_arrays(np.asarray(z, float), np.asarray(a, float))
    r = np.interp(z, MZ, MR) + auf
    f = np.interp(z, MZ, MF) + auf
    return np.stack([r * np.sin(a), -0.030 - f * np.cos(a), z + 0 * a], -1)


def blutspritzer(F, s, menge=1.0):
    """Getrocknete und frische Blutspritzer."""
    n = fbm(F.p, 26.0, 3, s)
    m = glatt(0.50, 0.68, n) * menge
    F.farbe = misch(F.farbe, np.asarray(BLUT_TROCKEN, np.float32), np.clip(m, 0, 1) * 0.8)
    n2 = fbm(F.p, 44.0, 2, s + 3)
    m2 = glatt(0.62, 0.74, n2) * menge
    F.farbe = misch(F.farbe, np.asarray(BLUT, np.float32), np.clip(m2, 0, 1) * 0.85)
    F.rau = F.rau - 0.18 * np.clip(m2, 0, 1)
    F.h += 0.0004 * np.clip(m, 0, 1)


def maske():
    """Lederne Fratzmaske mit runden Augenlöchern, Mundschlitz, Nähten und Blut."""
    n = 12
    aa = np.linspace(-AMAX, AMAX, n + 1)
    P = np.array([maskenpunkt(z, aa) for z in MZ])
    b, h = 0.26, 0.175
    ys = np.linspace(0, 1, len(MZ))
    v, f, uv = gitter(P, ys, np.linspace(0, 1, n + 1), b, h, False, False)
    i = 3 * (n + 1)
    if np.cross(v[f[i][1]] - v[f[i][0]], v[f[i][2]] - v[f[i][0]]) @ (v[f[i][0]] - [0, -0.03, 1.66]) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        X = F.x - b / 2                       # links/rechts, 0 = Mitte
        z = np.interp(F.q, ys, MZ)
        leder(F, LDR, None, 0.0010, 0.50, 0.95, 411)
        falten(F, 0.0026, (12, 12, 26), 413)
        # Mittelnaht über die Nase und Randnaht
        naehte(F, X, z, 1.0, 0.012)
        rand = np.minimum(np.minimum(F.y * (h * 0.5), (1 - F.y) * (h * 0.5)), (0.5 - np.abs(F.u - 0.5)) * b)
        naehte(F, rand - 0.012, X + z, 1.0, 0.011)
        # genähter Riss quer über die Wange
        riss = np.exp(-((z - 1.632 - 0.35 * X - 0.004 * np.sin(X * 180)) / 0.0022) ** 2) * (X < 0.0) * (X > -0.095)
        F.h -= 0.0040 * riss
        dunkel(F, riss, 0.85)
        F.farbe = misch(F.farbe, np.array(BLUT_TROCKEN), riss * 0.8)
        # runde Augenlöcher, dahinter Schwärze
        ra = np.hypot(X / 0.030, (z - 1.698) / 0.021)
        m = 1 - glatt(0.92, 1.02, ra + 0.06 * fbm(F.p, 90, 2, 415))
        F.farbe = misch(F.farbe, np.array([0.0012, 0.0012, 0.0012]), m)
        F.h -= 0.012 * m
        F.met *= 1 - m
        F.rau = F.rau + (1 - F.rau) * m
        ring = np.exp(-((ra - 1.06) / 0.06) ** 2)
        F.h += 0.0024 * ring
        F.farbe = misch(F.farbe, np.asarray(LDR_HELL, np.float32), ring * 0.55)
        # Mundschlitz, grob umsäumt
        ms = np.maximum(np.abs(z - 1.612) - 0.0045, np.abs(X) - 0.042)
        mm = 1 - glatt(-0.0008, 0.0008, ms)
        F.farbe = misch(F.farbe, np.array([0.0012, 0.0012, 0.0012]), mm)
        F.h -= 0.010 * mm
        F.met *= 1 - mm
        F.rau = F.rau + (1 - F.rau) * mm
        F.h += 0.0016 * np.exp(-((ms - 0.0035) / 0.002) ** 2)
        # Blut läuft aus Augen und Mund
        lauf = np.exp(-((X - 0.034) / 0.007) ** 2) * glatt(1.676, 1.668, z) * glatt(1.585, 1.605, z)
        lauf += np.exp(-((X + 0.018) / 0.005) ** 2) * glatt(1.606, 1.598, z) * glatt(1.560, 1.575, z)
        F.farbe = misch(F.farbe, np.asarray(BLUT, np.float32), np.clip(lauf, 0, 1) * 0.85)
        F.rau = F.rau - 0.2 * np.clip(lauf, 0, 1)
        blutspritzer(F, 417, 0.8)
        schmutz(F, 0.12 - 0.3 * F.y, s=419)
    teil("maske", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.2,
         zusatz={"lage": lambda u, q: maskenpunkt(np.interp(q, ys, MZ), -AMAX + 2 * AMAX * u)})


# ---------------------------------------------------------------- Stoff

def schurz():
    """Lange, blutige Lederschürze des Henkers (Stoff für ClothSim)."""
    def malen(F):
        t = 1 - F.q
        leder(F, LDR, None, 0.0009, 0.56, 0.95, 421)
        falten(F, 0.0042, (11, 11, 34), 423)
        n = fbm(np.stack([(F.u - 0.5) * 9, t * 0.55, t * 0], -1), 1.0, 3, 425)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0065 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        # umlaufende Naht entlang der Ränder
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.026, 0.028, d)
        leder(F, LDR_HELL, b, 0.0006, 0.58, 0.9, 427)
        F.h += 0.0028 * b
        naehte(F, d - 0.021, F.y, 1.0, 0.012)
        naehte(F, F.y - 0.022, F.x, 1.0, 0.013)
        # Bauchlasche mit zwei Nieten
        q = np.maximum(np.abs(F.x - F.m[0] * 0.30) / 0.085, np.abs(F.y - 0.20) / 0.070)
        fl = 1 - glatt(0.97, 1.02, q)
        leder(F, LDR_HELL, fl, 0.0008, 0.55, 0.9, 429)
        F.h += 0.0026 * fl
        naehte(F, (q - 0.92) * 0.075, F.x + F.y, fl, 0.012)
        niete(F, np.hypot(F.x - F.m[0] * 0.30, F.y - 0.18), 0.0070, NIET)
        # Kette am Bund
        band = glatt(0.016, 0.009, np.abs(F.y - 0.10 - 0.03 * np.sin(F.u * 6)))
        kette_band(F, band * glatt(0.06, 0.11, d), 431, KETTE, 0.007, 0.013)
        # große Blutlachen und Spritzer
        blutspritzer(F, 433, 0.55 + 0.65 * glatt(0.25, 0.75, t))
        schmutz(F, 0.52 * glatt(0.35, 1.0, t) + 0.06, (0.032, 0.024, 0.017), 27)
        F.rau = np.clip(F.rau, 0.65, 1)
        saum(F, F.y, 0.11, 435, 7.0)
        saum(F, d + 0.016, 0.024, 437, 6.0)
        for x, y, r, s in ((0.36, 0.15, 0.020, 1), (0.98, 0.18, 0.024, 2), (0.68, 0.30, 0.013, 3)):
            loch(F, x, y, r, 439 + s)
    schoss(malen, z=0.950, auf=0.048, winkel=0.26, lang=0.66, weit=0.145, masse=(1.52, 0.50))


def umhang_kurz():
    """Zerlumpter, dunkler Wollumhang des Henkers."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0048, 0.0007, 451, 0.30)
        n = fbm(np.stack([(F.u - 0.5) * (6.5 - 1.8 * t), t * 0.5, t * 0], -1), 1.0, 3, 453)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0100 * k
        F.farbe *= (1 + 0.36 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0032, 10, 455)
        X = F.x - F.m[0] / 2
        for sx in (-0.16, 0.0, 0.16):
            F.h += 0.0025 * glatt(-0.0008, 0.0008, X - sx) * np.exp(-np.clip(X - sx, 0, 1) * 60)
            naehte(F, X - sx - 0.006, F.y, 1.0, 0.014)
        # geflickte Stelle
        q = np.maximum(np.abs(X - 0.20) / 0.075, np.abs(F.y - 0.34) / 0.085)
        fl = 1 - glatt(0.98, 1.02, q)
        tuch(F, TUCH_HELL, fl, 0.0032, 0.0006, 457, 0.4)
        F.h += 0.0018 * fl
        naehte(F, (q - 0.90) * 0.075, X + F.y, 1.0, 0.012)
        d = np.minimum(F.x, F.m[0] - F.x)
        b = 1 - glatt(0.026, 0.028, d)
        leder(F, LDR_HELL, b, 0.0006, 0.66, 0.8, 459)
        F.h += 0.0025 * b
        naehte(F, d - 0.023, F.y, 1.0, 0.012)
        blutspritzer(F, 461, 0.45 * glatt(0.45, 0.9, t))
        schmutz(F, 0.52 * glatt(0.40, 1.0, t) + 0.05, (0.042, 0.036, 0.030), 25)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.125, 463, 6.0)
        for x, y, r, s in ((0.22, 0.22, 0.020, 1), (0.60, 0.19, 0.026, 2), (0.47, 0.33, 0.012, 3)):
            loch(F, x, y, r, 465 + s)
    umhang(malen, 0.98, (0.225, 0.190), 0.036)


BAU = [("Beinzeug", beinzeug), ("Schuhwerk", schuhwerk), ("Kutte", harnisch), ("Gürtel", guertel), ("Halskette", halsberge), ("Armzeug", armzeug), ("Handschuhe", haende),
       ("Kopf und Augen", kopf), ("Henkerhaube", henkerhaube), ("Maske", maske), ("Schürze", schurz), ("Umhang", umhang_kurz)]

start("henker", BAU)
