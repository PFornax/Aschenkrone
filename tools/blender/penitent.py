"""Büßer in Ketten -> assets/models/penitent/

Abgemagerter Büßer mit nacktem, vernarbtem Oberkörper, schweren Ketten um Brust und Hüfte,
einem Eisenkäfig um den Kopf (Gesicht bleibt sichtbar), Eisenfesseln an Hand- und Fußgelenken,
Wickelfetzen an den Schienbeinen und einem zerfetzten Lendenschurz mit Stoffphysik.
Das Beil (w_cleaver) hält das Spiel in die Hand.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

HAUT = (0.105, 0.066, 0.044)       # schmutzige, blasse Haut
HAUT_BLASS = (0.150, 0.100, 0.070)
KETTE = (0.058, 0.052, 0.042)
EISEN = (0.032, 0.030, 0.027)
LEDER = (0.034, 0.022, 0.015)
RIEMEN = (0.030, 0.019, 0.013)
TUCH = (0.028, 0.023, 0.017)
TUCH_DUNKEL = (0.012, 0.010, 0.008)
BINDE = (0.058, 0.047, 0.034)
KOERPER.update(rumpf=0.010, arme=0.006, beine=0.008)


def stufen(*paare):
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


# ---------------------------------------------------------------- Haut malen

def haut(F, s=0, hell=1.0, schmutz=1.0):
    """Schmutzige, blasse Haut mit Adern, Poren und Dreck."""
    grob = fbm(F.p, 9.0, 4, s)
    fein = fbm(F.p, 48.0, 3, s + 2)
    c = np.asarray(HAUT, np.float32) * hell * (1 + 0.30 * grob + 0.14 * fein)[..., None]
    # bläuliche Adern
    ad = glatt(0.50, 0.95, 1 - np.abs(fbm(F.p, 21.0, 3, s + 7)))
    c = misch(c, np.asarray([0.062, 0.058, 0.074], np.float32), ad * 0.35)
    # blasse, hochgezogene Stellen
    bl = glatt(0.30, 0.9, fbm(F.p, 6.0, 3, s + 11))
    c = misch(c, np.asarray(HAUT_BLASS, np.float32) * hell, bl * 0.30)
    # fahle Druckstellen (Ketten, Fesseln)
    faul = glatt(0.55, 0.95, fbm(F.p, 4.0, 3, s + 17))
    c = misch(c, np.asarray([0.060, 0.050, 0.052], np.float32), faul * 0.30)
    F.farbe = c.astype(np.float32)
    F.h = F.h + 0.0005 * fein + 0.0003 * grob
    F.rau = 0.62 + 0.14 * fein + 0.08 * grob
    F.met = F.met * 0.0
    if schmutz > 0:
        schmutz_m(F, schmutz, s=s + 3)


def schmutz_m(F, m, farbe=(0.026, 0.019, 0.013), s=0):
    """Ruß und getrockneter Schlamm in Mulden und unten."""
    n = fbm(F.p, 14.0, 3, s)
    k = np.clip(m * (0.55 + 0.75 * n), 0, 1.2)
    F.farbe = misch(F.farbe, np.asarray(farbe, np.float32), k * 0.75)
    F.rau = F.rau + (1.0 - F.rau) * k * 0.5


def narbe(F, x, y, a, l, w=0.0012, farbe=(0.135, 0.088, 0.070)):
    """Vernarbte Strieme: heller Grat mit dunkler Kante."""
    u = (F.x - x) * math.cos(a) + (F.y - y) * math.sin(a)
    d = -(F.x - x) * math.sin(a) + (F.y - y) * math.cos(a)
    m = (1 - glatt(0.0, 1.0, np.abs(d) / w)) * (np.abs(u) < l / 2)
    F.h = F.h + 0.0014 * m
    F.farbe = misch(F.farbe, np.asarray(farbe, np.float32), m * 0.72)
    dunkel(F, np.exp(-(np.abs(d) / (w * 2.6)) ** 2) * (np.abs(u) < l / 2 + 0.004) * (1 - m), 0.35)


def kette_band(F, m, s=0, farbe=KETTE, dick=0.006):
    """Aufgeschnürte Kette auf der Haut: dunkler Grund, darauf glänzende Glieder."""
    dunkel(F, m, 0.80)
    F.farbe = misch(F.farbe, np.asarray([0.030, 0.026, 0.020], np.float32), m * 0.70)
    ketten(F, m, farbe, 0.0085, 0.72, s)
    F.h = F.h + dick * m * (0.55 + 0.45 * np.abs(fbm(F.p, 60.0, 2, s + 1)))


# ---------------------------------------------------------------- Beine

def beinzeug():
    """Zerlumpte kurze Hose, nackte Beine, Wickel am Schienbein, Eisenfessel am Knöchel."""
    S = FORM["bein"]
    zs, f = stufen((0.952, 0.004), (0.91, 0.012), (0.862, 0.012), (0.856, 0.004), (0.70, 0.006), (0.56, 0.007), (0.50, 0.012),
                   (0.42, 0.011), (0.30, 0.010), (0.20, 0.011), (0.182, 0.021), (0.124, 0.022), (0.118, 0.009), (0.082, 0.013))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        beule = 0.134 + 0.085 * np.exp(-((z - 0.42) / 0.045) ** 2)          # Wade / Knie
        return f(z) + 0.004 * (beule - 0.13) / 0.09

    def malen(F):
        z = zs[0] - (zs[0] - zs[-1]) * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        haut(F, 601, schmutz=0.0)
        # Knie, Schienbein, Wade: helle und dunkle Flächen
        schien = np.exp(-((X / 0.022) ** 2)) * glatt(0.52, 0.44, z) * glatt(0.12, 0.18, z)
        F.farbe = misch(F.farbe, np.asarray(HAUT_BLASS, np.float32), schien * 0.30)
        F.h = F.h + 0.0012 * schien
        # Schienbein-Kante mit dunkler Rinne daneben
        for sg in (-1, 1):
            rinne = np.exp(-((X - sg * 0.036) / 0.012) ** 2) * glatt(0.52, 0.44, z) * glatt(0.12, 0.18, z)
            dunkel(F, rinne, 0.38)
        # Knieknochen
        kn = np.exp(-(((z - 0.50) / 0.035) ** 2)) * glatt(0.10, 0.02, np.abs(X))
        F.h = F.h + 0.0030 * kn
        dunkel(F, np.exp(-(((z - 0.448) / 0.016) ** 2)) * glatt(0.12, 0.03, np.abs(X)), 0.32)
        # Narben
        for xx, zz, aa, ll in ((0.03, 0.72, 0.5, 0.05), (-0.04, 0.66, -0.4, 0.045), (0.02, 0.31, 0.9, 0.055)):
            narbe(F, xx, zz, aa, ll, 0.0010)
        # zerlumpte Hose über dem Knie: unregelmäßige Kante
        ris = 0.858 + 0.016 * np.sin(X * 70 + 0.8) + 0.012 * fbm(F.p, 38, 2, 603)
        mh = glatt(-0.001, 0.001, z - ris)
        tuch(F, TUCH, mh, 0.0034, 0.0005, 605, 0.4)
        falten(F, 0.0034, (16, 16, 40), 607)
        F.farbe = misch(F.farbe, np.asarray(TUCH_DUNKEL, np.float32), mh * (1 - glatt(0.0, 0.03, z - ris)) * 0.6)
        # Fransen an der Kante
        fr = kante(z - ris, 0.004, F.px) * (1 - mh)
        dunkel(F, fr, 0.6)
        # Beinwickel: nur halb, gerissen, von links unten nach rechts oben gewickelt
        wt = (z + 0.030 * np.sin(w + 0.5) + 0.012 * np.sin(w * 2 + 1.0)) / 0.032
        ph = wt - np.floor(wt)
        mw = glatt(0.515, 0.505, z) * glatt(0.205, 0.235, z + 0.018 * np.sin(w * 2.0 + 0.4))
        tuch(F, BINDE, mw, 0.0030, 0.0007, 609, 0.45)
        F.h = F.h + mw * 0.0034 * (1 - ph * 0.7) * (ph > 0.05)
        dunkel(F, mw * np.exp(-ph * 12) * (ph < 0.25), 0.5)
        schmutz_m(F, mw * 0.7 + 0.35 * glatt(0.30, 0.12, z), s=21)
        # Eisenfessel am Knöchel
        mf = glatt(0.186, 0.180, z) * glatt(0.120, 0.128, z)
        d = np.minimum(0.181 - z, z - 0.123) + 0.002
        blech(F, d, EISEN, 0.88, 611, 0.0045, 0.006)
        for k in range(5):
            niete(F, np.hypot((F.u - 0.1 - k * 0.2) * F.m[0], z - 0.152), 0.0048, (0.20, 0.17, 0.12))
        # kurzer Kettenstummel am Rist (gemalt)
        mk = (np.abs(X - 0.0) < 0.016) * glatt(0.152, 0.146, z) * glatt(0.085, 0.10, z)
        ketten(F, mk, KETTE, 0.010, 0.8, 613)
        F.h = F.h + 0.004 * mk
    rohr("beinzeug", S, tb(zs), 12, auf, 0.903, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.85)


def schuhwerk():
    """Fuß in schmutzigen Stoffwickeln, offene Ledersohle, Riemen über dem Spann."""
    def malen(F, w, y):
        tuch(F, BINDE, None, 0.0030, 0.0007, 331, 0.45)
        falt = (y + 0.02) / 0.030
        ph = falt - np.floor(falt)
        F.h = F.h + 0.0028 * (1 - ph * 0.7)
        dunkel(F, np.exp(-ph * 11) * (ph < 0.3), 0.45)
        # Zehen werden frei
        zh = glatt(-0.118, -0.142, y)
        F.farbe = misch(F.farbe, np.asarray(HAUT, np.float32) * 0.92, zh * 0.85)
        F.rau = F.rau + (0.55 - F.rau) * zh
        for k in range(4):
            xz = 0.062 + k * 0.025
            dunkel(F, np.exp(-((F.x - xz) / 0.0028) ** 2) * zh, 0.55)
        rand = np.minimum(w, TAU - w)
        sohle = 1 - glatt(0.79, 0.86, rand)
        leder(F, (0.046, 0.033, 0.024), sohle, 0.0004, 0.85, 0.4, 183)
        # zwei Riemen über den Spann
        for y0 in (-0.020, -0.072):
            riemen(F, y - y0, F.x, 0.009, RIEMEN, 0.0040, 185)
            schnalle(F, F.x - F.m[0] * 0.36, y - y0, 0.009, 0.011, 0.0022)
        schmutz_m(F, 0.55 - 0.42 * glatt(0.6, 2.2, rand), s=23)
    schuh(malen, 0.003, 0.128)


# ---------------------------------------------------------------- Rumpf

def koerper():
    """Nackter, dürrer Oberkörper: Rippen, Brustbein, Dreck, Kettenstränge."""
    S = FORM["rumpf"]
    zs = [0.930, 0.955, 0.99, 1.03, 1.075, 1.12, 1.17, 1.23, 1.29, 1.35, 1.40, 1.445]
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        v = vorn(w)
        # Brustkorb und Bauch bleiben flach, Rücken leicht gerundet
        return 0.004 + 0.006 * v ** 2 * glatt(1.10, 1.28, z) * glatt(1.42, 1.36, z) - 0.002 * glatt(1.08, 1.00, z) * glatt(0.90, 0.95, z)

    def malen(F):
        z = zs[0] + (zs[-1] - zs[0]) * F.q
        X = (F.u - 0.5) * F.m[0]
        v = vorn(F.u * TAU)
        haut(F, 501, schmutz=0.0)
        vornm = glatt(0.35, 0.60, v)
        # Rippenbögen: helle Bögen mit dunklen Mulden darunter
        for k in range(4):
            z0 = 1.115 + k * 0.030
            xm = np.minimum(np.abs(X), 0.20)
            zb = z0 - 0.018 * (xm / 0.16) ** 2
            d = z - zb
            rippe = np.exp(-((d - 0.004) / 0.0060) ** 2) * (xm > 0.018) * (xm < 0.168) * vornm
            mulde = np.exp(-((d + 0.012) / 0.0090) ** 2) * (xm > 0.010) * (xm < 0.165) * vornm
            F.h = F.h + 0.0036 * rippe
            dunkel(F, mulde, 0.55)
            F.farbe = misch(F.farbe, np.asarray(HAUT_BLASS, np.float32), rippe * 0.40)
        # Brustbein und Bauchgrübchen
        dunkel(F, np.exp(-(X / 0.007) ** 2) * glatt(1.08, 1.16, z) * glatt(1.40, 1.32, z) * vornm, 0.45)
        nabel = np.exp(-(np.hypot(X / 0.010, (z - 1.045) / 0.012) ** 2)) * vornm
        dunkel(F, nabel, 0.65)
        F.h = F.h - 0.0022 * nabel
        # Schlüsselbeine
        for sg in (-1, 1):
            d = np.abs(z - (1.398 + 0.10 * np.abs(np.abs(X) - 0.065))) * 1.0
            kb = np.exp(-(d / 0.007) ** 2) * glatt(0.015, 0.035, np.abs(X)) * glatt(0.125, 0.095, np.abs(X)) * vornm
            F.h = F.h + 0.0028 * kb
            dunkel(F, np.exp(-((d + 0.012) / 0.008) ** 2) * glatt(0.01, 0.03, np.abs(X)) * glatt(0.13, 0.10, np.abs(X)) * vornm, 0.35)
        # Magenmulde unter der Brust
        dunkel(F, np.exp(-(((z - 1.235) / 0.040) ** 2)) * glatt(0.11, 0.02, np.abs(X)) * vornm, 0.30)
        # Peitschennarben über Rücken und Flanken
        for xx, zz, aa, ll in ((0.10, 1.33, 0.75, 0.10), (0.14, 1.28, 0.75, 0.09), (-0.12, 1.31, -0.78, 0.10), (-0.16, 1.22, -0.70, 0.08),
                               (0.42, 1.28, 0.55, 0.11), (0.46, 1.19, 0.55, 0.10), (-0.43, 1.25, -0.6, 0.11), (-0.47, 1.14, -0.6, 0.09),
                               (0.06, 1.03, 0.35, 0.06)):
            narbe(F, xx, zz, aa, ll, 0.0012)
        # Kettenstränge über die Brust (gekreuzt) und um den Rücken
        for zc, steig, dicke in ((1.205, 1.14, 0.030), (1.205, -1.14, 0.030)):
            zl = zc + steig * X
            band = glatt(dicke, dicke - 0.006, np.abs(z - zl)) * glatt(0.24, 0.20, np.abs(X)) * glatt(1.06, 1.10, z) * glatt(1.40, 1.36, z)
            kette_band(F, band, 511, KETTE, 0.0075)
            # dunkler Schattenrand unter der Kette
            schr = glatt(0.008, 0.0, np.abs(np.abs(z - zl) - dicke)) * vornm
            dunkel(F, schr, 0.45)
        # Kettenstrang über den Rücken
        for xb, sb in ((0.45, 1.0),):
            band = glatt(0.026, 0.020, np.abs(z - (1.26 + 0.55 * (np.abs(X) - xb)))) * glatt(0.25, 0.30, np.abs(X))
            kette_band(F, band, 513, KETTE, 0.006)
        schmutz_m(F, 0.40 * glatt(0.34, 0.0, z) + 0.12, s=9)
    rohr("koerper", S, ts, 20, auf, 0.585, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.98)


def kettenringe():
    """Schwerer Kettenbund um die Hüfte, mit herabhängenden Enden."""
    S = FORM["rumpf"]
    zs = [0.932, 0.946, 0.966, 0.988, 1.010, 1.030]

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return 0.014 + 0.010 * glatt(0.930, 0.948, z) * glatt(1.032, 1.014, z)

    ts = tz(zs, *RZ)

    def malen(F):
        z = zs[0] + (zs[-1] - zs[0]) * F.q
        X = (F.u - 0.5) * F.m[0]
        ketten(F, None, KETTE, 0.0125, 0.80, 521)
        # zwei Lagen Glieder übereinander
        q = (z / 0.028) % 1
        F.h = F.h + 0.0045 * np.sin(q * TAU) ** 2 * 0.5
        dunkel(F, np.exp(-((q - 0.5) / 0.16) ** 2), 0.4)
        # Kette hängt vorne in zwei Strähnen herunter
        for sx in (-0.045, 0.045):
            for k in range(3):
                zz = 0.926 - k * 0.022
                m = np.exp(-(((X - sx) / 0.014) ** 2 + ((z - zz) / 0.011) ** 2))
                ketten(F, m, KETTE, 0.011, 0.8, 523)
                F.h = F.h + 0.004 * m
        schmutz_m(F, 0.30 + 0.2 * np.abs(F.y - 0.042), s=11)
    rohr("kettenbund", S, ts, 20, auf, 0.092, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


def hals():
    """Nackter Hals zwischen Schultern und Eisenring."""
    S = FORM["hals"]
    zs = [1.432, 1.462, 1.495, 1.530, 1.565, 1.600, 1.630]
    ts = tz(zs, 1.46, 1.68)

    def auf(t, w):
        z = 1.46 + 0.22 * t
        return 0.008 + 0.004 * glatt(1.50, 1.56, z) * vorn(w)

    def malen(F):
        z = zs[0] + (zs[-1] - zs[0]) * F.q
        haut(F, 561, schmutz=0.0)
        # Halssehnen und Kehlgrube
        for sg in (-1, 1):
            d = (F.u - 0.5) * F.m[0] - sg * 0.026
            sehne = np.exp(-(d / 0.008) ** 2) * glatt(1.64, 1.60, z) * glatt(1.47, 1.50, z)
            F.h = F.h + 0.0020 * sehne
            dunkel(F, np.exp(-((d + sg * 0.016) / 0.009) ** 2) * glatt(1.64, 1.60, z) * glatt(1.47, 1.50, z), 0.35)
        schmutz_m(F, 0.40, s=13)
    rohr("hals", S, ts, 14, auf, 0.198, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.9)


def halseisen():
    """Breiter Eisenring um den Hals mit Nieten und Kettenöse."""
    S = FORM["hals"]
    zs = [1.462, 1.472, 1.488, 1.512, 1.526, 1.536]
    ts = tz(zs, 1.46, 1.68)

    def auf(t, w):
        z = 1.46 + 0.22 * t
        return 0.030 + 0.010 * glatt(1.468, 1.486, z) * glatt(1.533, 1.516, z) + 0.004 * vorn(w) ** 4

    def malen(F):
        z = 1.462 + 0.074 * F.q
        y = F.y
        d = np.minimum(0.472 - F.q * 0.5, 0.5 - F.q * 0.5) * 0.08
        blech(F, np.minimum(np.minimum(F.y, F.m[1] - F.y) + 0.001, 0.006), EISEN, 0.96, 531, 0.0040, 0.008)
        # Mittelgrat und Rostnarben
        grat = np.exp(-((F.y - 0.037) / 0.0040) ** 2)
        F.h = F.h + 0.0022 * grat
        rost = glatt(0.35, 0.85, fbm(F.p, 24.0, 3, 533))
        F.farbe = misch(F.farbe, np.array([0.075, 0.040, 0.022]), rost * 0.55)
        kratzer(F, 18, 12, beulen=5)
        # Öse vorne
        oese = np.exp(-(((F.x - F.m[0] * 0.5) / 0.022) ** 2 + ((F.y - 0.026) / 0.024) ** 2))
        dunkel(F, oese, 0.55)
        F.h = F.h - 0.002 * oese
        niete(F, np.hypot((F.x - F.m[0] * 0.5) % 0.08 - 0.04, F.y - 0.020), 0.0042, (0.20, 0.17, 0.12))
        schmutz(F, 0.12 - 0.6 * F.y, s=13)
    rohr("halseisen", S, ts, 14, auf, 0.074, malen, "kopf", umkehren=drehsinn(S, ts), dichte=1.0)


# ---------------------------------------------------------------- Arme

def armzeug():
    """Nackte, sehnige Arme mit Eisenfessel am Handgelenk."""
    S = FORM["arm"]
    xs, f = stufen((0.155, 0.011), (0.195, 0.020), (0.24, 0.021), (0.30, 0.015), (0.36, 0.010), (0.42, 0.008), (0.47, 0.008), (0.51, 0.010),
                   (0.58, 0.012), (0.63, 0.010), (0.646, 0.020), (0.712, 0.020), (0.720, 0.012), (0.752, 0.014))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        bizeps = 0.010 * np.exp(-((x - 0.30) / 0.055) ** 2) * vorn(w) ** 2
        unterarm = 0.008 * np.exp(-((x - 0.60) / 0.045) ** 2)
        return f(x) + bizeps + unterarm

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        # Muskelflächen: Bizeps vorne, Trizeps hinten
        haut(F, 371, schmutz=0.0)
        v = vorn(w)
        F.h = F.h + 0.0016 * np.exp(-((x - 0.30) / 0.05) ** 2) * np.sin(v * math.pi) ** 1.5
        dunkel(F, np.exp(-((x - 0.375) / 0.022) ** 2) * (0.4 + 0.6 * np.abs(np.cos(w))), 0.30)
        # Sehne am Unterarm
        sehne = np.exp(-(((v - 0.5) * 0.08) / 0.008) ** 2) * glatt(0.50, 0.54, x) * glatt(0.63, 0.58, x)
        F.h = F.h + 0.0020 * sehne
        F.farbe = misch(F.farbe, np.asarray(HAUT_BLASS, np.float32), sehne * 0.25)
        for xx, ww, aa, ll in ((0.29, 2.4, 0.5, 0.05), (0.36, 3.6, 0.9, 0.045), (0.55, 2.1, 0.3, 0.05)):
            narbe(F, xx, (ww / TAU) * F.m[0], aa, ll, 0.0010)
        schmutz_m(F, 0.35 + 0.4 * glatt(0.24, 0.16, x), s=15)
        # Eisenfessel am Handgelenk
        d = np.minimum(x - 0.647, 0.7125 - x) + 0.002
        blech(F, d, EISEN, 0.88, 377, 0.0045, 0.007)
        for k in range(4):
            niete(F, np.hypot((F.u - 0.125 - k * 0.25) * F.m[0], x - 0.680), 0.0050, (0.20, 0.17, 0.12))
        # kurzer Kettenring am Handgelenk (gemalt, unter der Fessel hervor)
        mk = glatt(0.010, 0.004, np.abs(x - 0.637)) * glatt(0.22, 0.32, v)
        kette_band(F, mk, 379, KETTE, 0.005)
    ts = ta(xs)
    rohr("armzeug", S, ts, 12, auf, 0.592, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def haende():
    handschuh((0.060, 0.043, 0.032), 0.0026)


# ---------------------------------------------------------------- Kopf und Käfig

def kaefig():
    """Eisenkäfig um den Kopf: senkrechte Stäbe und drei Bänder, Gesicht bleibt frei."""
    # Kopfprofil des Käfigs (Höhe -> Halbmesser), Achse y = -0.025
    zs = [1.566, 1.600, 1.650, 1.700, 1.750, 1.790, 1.825, 1.848, 1.862]
    rs = [0.126, 0.139, 0.147, 0.145, 0.137, 0.119, 0.090, 0.055, 0.020]
    rf = reihe(zs, rs)

    def ort(a, z, r_extra=0.0):
        r = float(rf(z)) + r_extra
        return np.array([r * math.sin(a), -0.025 - r * math.cos(a), float(z)])

    V, F_, U = [], [], []

    def streifen(P, breite, hoehe, flip_check):
        v, f, uv = gitter(P, np.linspace(0, 1, P.shape[0]), np.linspace(0, 1, P.shape[1]), breite, hoehe, False, False)
        # Außenrichtung prüfen
        mid = P[P.shape[0] // 2, P.shape[1] // 2]
        d = mid - np.array([0, -0.025, mid[2]])
        n = np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]])
        if np.dot(n, d) < 0:
            f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]
        o = len(V)
        V.extend(list(v))
        F_.extend([[i + o for i in q] for q in f])
        U.extend(uv)

    # senkrechte Stäbe: vorne in der Mitte und beidseitig herum
    for a in (0.0, 0.52, -0.52, 1.04, -1.04, 1.56, -1.56, 2.10, -2.10, 2.66, -2.66):
        ta_ = np.array([math.cos(a), math.sin(a), 0.0])
        P = np.zeros((len(zs), 2, 3))
        for i, z in enumerate(zs):
            c = ort(a, z)
            w = 0.0065 + 0.0025 * glatt(1.80, 1.62, z)
            P[i, 0] = c - ta_ * w
            P[i, 1] = c + ta_ * w
        streifen(P, 0.014, 0.30, True)

    # waagerechte Bänder
    for zb in (1.596, 1.665, 1.745, 1.812):
        n = 24
        aa = np.linspace(0, TAU, n + 1)
        P = np.zeros((2, n + 1, 3))
        for j, a in enumerate(aa):
            c = ort(a, zb, 0.006)
            P[0, j] = c + np.array([0, 0, 0.0085])
            P[1, j] = c - np.array([0, 0, 0.0085])
        streifen(P, 0.017, 0.10, True)

    # Verschlussplatte über dem Scheitel
    P = np.zeros((2, 5, 3))
    for j, a in enumerate(np.linspace(0, TAU, 5)):
        c = ort(a, 1.850, 0.006)
        P[0, j] = c
        P[1, j] = ort(a, 1.862, 0.002)
    streifen(P, 0.10, 0.06, True)

    b, h = 0.10, 0.30

    def malen(F):
        blech(F, F.y * 0.5 + 0.014, EISEN, 0.90, 403, 0.0032, 0.009)
        # Rost und Hammerspuren
        rost = glatt(0.35, 0.85, fbm(F.p, 26.0, 3, 405))
        F.farbe = misch(F.farbe, np.array([0.135, 0.070, 0.036]), rost * 0.45)
        kratzer(F, 30, 9, lang=(0.008, 0.03), beulen=6)
        for k in range(4):
            niete(F, np.hypot((F.x % 0.025) - 0.0125, F.y - 0.075 * (k + 0.5)), 0.0036, (0.20, 0.17, 0.12))
        schmutz(F, 0.10, s=27)
    teil("kaefig", V, F_, U, fest(len(V), Head=1.0), (b, h), malen, dichte=1.15)


# ---------------------------------------------------------------- Stoff

def lendenschurz():
    """Zerfetzter, schmutziger Lendenschurz aus grobem Wolltuch."""
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0042, 0.0006, 421, 0.4)
        n = fbm(np.stack([(F.u - 0.5) * 11, t * 0.6, t * 0], -1), 1.0, 3, 423)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0075 * k * glatt(0.0, 0.3, t)
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0028, 15, 425)
        # eingenähter, dunklerer Streifen
        band = kante(F.y - 0.14, 0.026, F.px)
        tuch(F, TUCH_DUNKEL, band, 0.0034, 0.0005, 427, 0.4)
        naehte(F, F.y - 0.17, F.x)
        # Stopfflicken
        q = np.maximum(np.abs(F.x - F.m[0] * 0.34) / 0.050, np.abs(F.y - 0.21) / 0.055)
        m = 1 - glatt(0.95, 1.02, q)
        tuch(F, (0.058, 0.049, 0.038), m, 0.0032, 0.0006, 429, 0.4)
        F.h += 0.0016 * m
        naehte(F, (q - 0.90) * 0.05, F.x + F.y, 1.0, 0.010)
        # eingetrockneter Schmutz und Blut
        schmutz(F, 0.60 * glatt(0.30, 1.0, t) + 0.05, (0.048, 0.037, 0.028), 27)
        bl = glatt(0.55, 0.9, fbm(F.p, 12.0, 3, 31)) * glatt(0.55, 0.95, t)
        F.farbe = misch(F.farbe, np.array([0.045, 0.010, 0.008]), bl * 0.55)
        F.rau = np.clip(F.rau, 0.8, 1)
        saum(F, F.y, 0.12, 433, 7.5)
        for x, y, r, s in ((0.32, 0.14, 0.016, 1), (0.84, 0.19, 0.022, 2), (0.60, 0.28, 0.012, 3), (0.12, 0.24, 0.014, 4)):
            loch(F, x, y, r, 435 + s)
    schoss(malen, z=0.955, auf=0.008, winkel=0.36, lang=0.44, weit=0.10, masse=(1.28, 0.44))


BAU = [("Beinzeug", beinzeug), ("Schuhwerk", schuhwerk), ("Körper", koerper), ("Kettenbund", kettenringe), ("Hals", hals), ("Halseisen", halseisen),
       ("Armzeug", armzeug), ("Handschuhe", haende), ("Kopf und Augen", kopf), ("Käfig", kaefig), ("Lendenschurz", lendenschurz)]

start("penitent", BAU)
