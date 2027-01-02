"""Rens Blitzgeist (Boss) -> assets/models/geist/

Was vom Schwertmeister im Gewitter geblieben ist: bleiche, zerschlissene Gewänder mit eingenähten
Sturmblitzen, verbundene Gesichtshälfte, silbriges Haar mit dunklem Band, langer Fetzenumhang.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

KIMONO = (0.128, 0.136, 0.158)
KIMONO_HELL = (0.180, 0.190, 0.220)
HAORI = (0.082, 0.090, 0.112)
ROT = (0.066, 0.104, 0.178)
ROT_DUNKEL = (0.036, 0.056, 0.100)
CREME = (0.160, 0.156, 0.146)
CREME_SCHMUTZ = (0.100, 0.100, 0.100)
LEDER = (0.048, 0.048, 0.056)
LEDER_HELL = (0.068, 0.070, 0.084)
BINDE = (0.115, 0.110, 0.102)
STROH = (0.095, 0.088, 0.072)
STROH_DUNKEL = (0.055, 0.050, 0.042)
STAHL = (0.165, 0.175, 0.195)
GOLD = (0.180, 0.220, 0.295)
HAAR = (0.090, 0.096, 0.115)
BLAU = (0.30, 0.44, 0.70)
KOERPER.update(rumpf=0.018, arme=0.016, beine=0.024)


def stufen(*paare):
    """Auftrag aus Stützpunkten (Lage, Auftrag); gleiche Lage zweimal ergibt eine Kante."""
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


def borte(F, d, l, b, s=0, farbe=ROT):
    """Mattrote Webborte mit schmalen Goldfäden. d = Abstand zur Kante, l = Länge, b = halbe Breite."""
    m = kante(d, b, F.px)
    dunkel(F, (1 - glatt(b, b + 0.006, np.abs(d))) * (1 - m), 0.5)
    tuch(F, farbe, m, 0.0026, 0.0005, 501 + s, 0.3)
    F.h += 0.0016 * m
    faden = kante(np.abs(d) - b * 0.80, b * 0.07 + 0.0004, F.px)
    gold = np.array(GOLD)
    ab = glatt(-0.45, 0.15, fbm(F.p, 30.0, 3, 503 + s))
    F.farbe = misch(F.farbe, gold, faden * m * ab * 0.7)
    return m


def fallfalten(F, u, f, laengs, staerke, s, stark=1.0, dunkler=0.32):
    n = fbm(np.stack([u * f, laengs, laengs * 0], -1), 1.0, 3, s)
    k = 1 - 2 * np.abs(n)
    F.h += staerke * k * stark
    F.farbe *= (1 + dunkler * np.clip(k, -1, 1) * stark)[..., None]


def webmuster(F, s=0, stark=0.20):
    """Feines Webmuster für Kimonostoff."""
    a = np.sin(F.x * TAU * 90.0)
    b = np.sin(F.y * TAU * 70.0)
    n = fbm(np.stack([F.x * 14, F.y * 9, F.x * 0], -1), 1.5, 3, s)
    F.farbe *= (1 + stark * (0.55 * a * b + 0.6 * n))[..., None]
    F.h += 0.0005 * a * b


def blitze(F, s=0, stark=0.45, f=9.0):
    """Eingenähte Sturmblitze: meandernde, blassblaue Linien entlang der Länge."""
    n = fbm(np.stack([(F.u - 0.5) * f, F.y * 1.5, F.y * 0], -1), 1.0, 3, s)
    r = np.exp(-(np.abs(n) / 0.040) ** 2)
    r *= glatt(0.10, 0.24, fbm(np.stack([(F.u - 0.5) * (f * 0.6) + 3.0, F.y * 0.8 + 5.0, F.y * 0], -1), 1.0, 2, s + 1) + 0.45)
    F.farbe = misch(F.farbe, np.array(BLAU) * (0.85 + 0.6 * np.clip(1 - np.abs(n) * 5, 0, 1))[..., None], r * stark)
    F.h += 0.0012 * r * stark


# ---------------------------------------------------------------- Beine

def hakama():
    """Weite, dunkle Hakama mit sieben Falten, bis unter das Knie."""
    S = FORM["bein"]
    zs = [0.985, 0.90, 0.80, 0.70, 0.60, 0.50, 0.42, 0.36, 0.325]
    f = reihe([0.985, 0.90, 0.80, 0.70, 0.60, 0.50, 0.42, 0.36, 0.325], [0.007, 0.010, 0.013, 0.017, 0.021, 0.026, 0.031, 0.035, 0.036])

    def auf(t, w):
        z = 1.0 - 0.95 * t
        b = glatt(0.90, 0.34, z)
        return f(z) + 0.006 * b * np.cos(w * 9 + 0.3) + 0.003 * b * np.sin(w * 3 + z * 14)

    def malen(F):
        H = 0.985 - 0.325
        z = 0.985 - H * F.q
        w = F.u * TAU
        X = (F.u - 0.5) * F.m[0]
        tuch(F, KIMONO, None, 0.0036, 0.0006, 601, 0.3)
        webmuster(F, 603, 0.16)
        p = np.cos(w * 9 + 0.3)
        b = glatt(0.90, 0.38, z)
        F.h += 0.0036 * glatt(0.25, 0.95, p) * b
        dunkel(F, glatt(0.30, 0.98, -p) * b, 0.55)
        # Quetschfalten an der Hüfte (von der Schärpe gehalten)
        falten(F, 0.0038, (10, 22, 5), 605)
        blitze(F, 612, 0.45, 8.0)
        # versengte, abgewetzte Knie
        F.farbe = misch(F.farbe, np.array(KIMONO_HELL) * 0.8, np.exp(-((z - 0.50) / 0.06) ** 2) * glatt(0.1, 0.7, fbm(F.p, 20, 3, 607)) * 0.5)
        schmutz(F, 0.55 * glatt(0.50, 0.34, z), (0.050, 0.045, 0.038), 21)
        saum(F, F.m[1] - F.y, 0.050, 609, 8.0)
        for x, y, r, s in ((0.20, 0.72, 0.020, 1), (0.52, 0.80, 0.014, 2)):
            loch(F, x, y, r, 611 + s)
    rohr("hakama", S, tb(zs), 13, auf, 0.660, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.80)


def beingewickel():
    """Gewickelte Schienbeine unter der Hakama."""
    S = FORM["bein"]
    zs = [0.47, 0.40, 0.32, 0.24, 0.16, 0.10, 0.070]
    f = reihe(zs, [0.006, 0.012, 0.012, 0.010, 0.009, 0.010, 0.016])

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.0026 * np.sin(z * 130 + w * 1.0)

    def malen(F):
        H = 0.47 - 0.070
        z = 0.47 - H * F.q
        w = F.u * TAU
        tuch(F, BINDE, None, 0.0030, 0.0005, 621, 0.45)
        # übereinanderlaufende Wickelbahnen
        q = (z + 0.022 * np.sin(w + z * 5)) / 0.032
        ph = q - np.floor(q)
        F.h += 0.0034 * glatt(0.0, 0.0015, ph) * np.exp(-np.clip(ph, 0, 1) * 30)
        dunkel(F, np.exp(-ph * 16) * (ph < 0.30), 0.55)
        falten(F, 0.0022, (18, 18, 40), 623)
        for z0 in (0.335, 0.175):
            riemen(F, z - z0 - 0.005 * np.sin(w), F.x, 0.0070, LEDER, 0.0032, 625 + int(z0 * 100))
            schnalle(F, F.x - F.m[0] * 0.22, z - z0, 0.008, 0.009, 0.0022, GOLD)
        schmutz(F, 0.30 - 1.8 * (z - 0.10), (0.055, 0.048, 0.040), 627)
    rohr("beingewickel", S, tb(zs), 11, auf, 0.400, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.9)


def waraji():
    """Tabi-Socken mit Strohsandalen und gekreuzten Stricken."""
    def malen(F, w, y):
        top = glatt(0.75, 1.35, np.abs(w - math.pi) * -1 + math.pi)
        tuch(F, CREME, None, 0.0026, 0.0005, 641, 0.45)
        # Zehenspalt und schmutzige Sohle
        sp = np.exp(-((w - math.pi) / 0.12) ** 2) * glatt(-0.105, -0.145, y)
        dunkel(F, sp, 0.85)
        F.h -= 0.0022 * sp
        naehte(F, np.abs(w - math.pi) * 0.050, y)
        # Strohsohle: geflochten, unter der Sohle und als Rand ringsum
        randw = np.minimum(w, TAU - w)
        sohle = 1 - glatt(0.42, 0.62, randw)
        str = 0.5 + 0.5 * np.sin(y * 170 + 0.9 * np.sin(w * 9))
        F.farbe = misch(F.farbe, np.array(STROH) * (0.55 + 0.65 * str)[..., None], sohle)
        F.h += 0.0045 * sohle * (0.5 + 0.5 * str)
        F.rau = F.rau + (1 - F.rau) * sohle
        F.met *= 1 - sohle
        rand = np.exp(-((randw - 0.62) / 0.035) ** 2)
        F.farbe = misch(F.farbe, np.array(STROH_DUNKEL), rand * 0.85)
        F.h += 0.0024 * rand
        # Strohstricke: zwei Schrägstricke über den Spann, einer längs, einer ums Gelenk
        ob = glatt(-0.155, -0.13, y) * glatt(0.070, 0.045, y)
        for y0, neig in ((-0.085, 0.22), (-0.030, -0.22)):
            d = y - y0 - neig * (F.x - 0.15) * 10.0 * 0.05
            m = kante(d, 0.0085, F.px) * (np.abs(w - math.pi) < 1.35) * ob
            auftragen(F, m, np.full(F.u.shape + (3,), 1, np.float32) * np.array(STROH, np.float32), 0.0050, 0.9, 0.0)
            F.h += 0.0032 * m
            dunkel(F, np.exp(-np.abs(np.abs(d) - 0.009) * 300) * (np.abs(w - math.pi) < 1.35) * ob, 0.6)
        m = kante(F.x - 0.150, 0.0075, F.px) * (np.abs(w - math.pi) < 1.1) * glatt(-0.16, -0.13, y) * glatt(0.02, -0.01, y)
        auftragen(F, m, np.full(F.u.shape + (3,), 1, np.float32) * np.array(STROH, np.float32), 0.0040, 0.9, 0.0)
        F.h += 0.0026 * m
        m = kante(y - 0.004, 0.011, F.px)
        auftragen(F, m, np.full(F.u.shape + (3,), 1, np.float32) * np.array(STROH_DUNKEL, np.float32) * 1.35, 0.0045, 0.9, 0.0)
        F.h += 0.0030 * m
        schmutz(F, 0.30 - 0.5 * np.abs(y + 0.05), (0.060, 0.052, 0.042), 23)
    schuh(malen, 0.003, 0.118)


# ---------------------------------------------------------------- Rumpf

def kimono():
    """Kurz geschnittener Kimono, links über rechts geschlagen, mit gekreuztem Kragen."""
    S = FORM["rumpf"]
    ts = tz([0.830, 0.90, 0.965, 1.03, 1.10, 1.18, 1.26, 1.34, 1.42, 1.445], *RZ)
    H = 1.445 - 0.830

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpfauf(t, w) + 0.006 + 0.003 * np.cos(w * 5 + 0.8) * glatt(1.42, 1.15, z)

    def malen(F):
        z = 0.830 + H * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        tuch(F, KIMONO, None, 0.0036, 0.0006, 651, 0.3)
        webmuster(F, 653, 0.20)
        falten(F, 0.0028, (12, 12, 28), 655)
        blitze(F, 658, 0.38, 7.0)
        # Schlitze unter den Armen
        for sg in (-1, 1):
            d = np.abs(X - sg * 0.215)
            m = kante(d, 0.0026, F.px) * glatt(1.30, 1.26, z) * glatt(1.02, 1.08, z)
            dunkel(F, m, 0.75)
        # Kragen: zwei gekreuzte Bahnen, vorne (|X| < 0.20)
        vorne = glatt(0.215, 0.185, np.abs(X))
        X1 = 0.112 + 0.44 * (z - 1.44)          # untere Bahn von der Schulter zur Mitte
        X2 = -0.112 - 0.42 * (z - 1.44)         # obere Bahn, läuft bis unter die Schärpe
        for Xc, zmin, s in ((X1, 1.175, 661), (X2, 0.84, 663)):
            m = kante(X - Xc, 0.036, F.px) * vorne * glatt(zmin - 0.004, zmin + 0.004, z)
            dunkel(F, (1 - glatt(0.036, 0.046, np.abs(X - Xc))) * (1 - m) * vorne, 0.55)
            tuch(F, KIMONO_HELL, m, 0.0030, 0.0005, s, 0.3)
            F.h += 0.0042 * m * glatt(0.0, 0.004, 0.036 - np.abs(X - Xc))
            naehte(F, np.abs(X - Xc) - 0.030, z * 1.0, 1.0, 0.010)
            # Webkante der Bahn
            r = np.exp(-((np.abs(X - Xc) - 0.021) / 0.003) ** 2) * m
            F.h += 0.0016 * r
            F.farbe = misch(F.farbe, np.array(GOLD) * 0.8, r * 0.35)
        # helles Unterkleid am Hals
        m = kante(X - (X2 - 0.022), 0.006, F.px) * vorne * glatt(1.06, 1.12, z)
        tuch(F, CREME, m, 0.0024, 0.0004, 665, 0.4)
        F.h += 0.0022 * m
        # Falten, die vom Kragen zur Schärpe laufen
        n = fbm(np.stack([X * 22, z * 2.2, z * 0], -1), 1.0, 3, 667)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0030 * k * glatt(1.22, 1.02, z) * (z > 0.95)
        # abgewetzte Stellen und Ruß
        schmutz(F, 0.26 - 3.0 * (z - 0.83), (0.062, 0.054, 0.045), 9)
        F.farbe = misch(F.farbe, np.array(HAORI), glatt(0.2, 0.7, fbm(F.p, 18, 3, 669)) * glatt(1.24, 1.34, z) * 0.35)
    rohr("kimono", S, ts, 20, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.92)


def obi():
    """Breite Schärpe mit Knoten an der linken Hüfte, umwickelt und von einer Kordel gehalten."""
    S = FORM["rumpf"]
    zs = [0.922, 0.927, 0.952, 0.982, 1.012, 1.042, 1.068, 1.073]
    f = reihe(zs, [0.007, 0.021, 0.028, 0.024, 0.027, 0.024, 0.021, 0.007])
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        kn = np.exp(-((w - 5.30) / 0.30) ** 2) * glatt(0.945, 0.985, z) * glatt(1.055, 1.015, z)
        return rumpfauf(t, w) + f(z) + 0.026 * kn + 0.004 * np.exp(-((w - 5.30) / 0.10) ** 2)

    def malen(F):
        z = 0.922 + 0.151 * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        tuch(F, ROT, None, 0.0030, 0.0005, 671, 0.3)
        # Rippen der Seide: quer laufende Fäden
        rib = 0.5 + 0.5 * np.sin(z * TAU * 120 + 0.4 * np.sin(w * 5))
        F.h += 0.0010 * rib
        F.farbe *= (1 + 0.16 * (rib - 0.5))[..., None]
        webmuster(F, 673, 0.14)
        # Waagerechte Bruchkanten der Wickellagen
        for z0 in (0.962, 1.000, 1.035):
            d = z - z0 - 0.006 * np.sin(w + z0 * 30)
            dunkel(F, np.exp(-np.abs(d) * 180), 0.55)
            F.h -= 0.0024 * np.exp(-(d / 0.004) ** 2)
            F.farbe = misch(F.farbe, np.array(ROT) * 1.5 + 0.012, np.exp(-np.abs(d + 0.006) * 160) * 0.45)
        # Saumkanten oben und unten
        for zz in (0.926, 1.069):
            m = kante(z - zz, 0.005, F.px)
            F.farbe = misch(F.farbe, np.array(ROT_DUNKEL), m * 0.7)
            F.h += 0.0014 * m
        # Knoten: gestauchte Falten und herabhängendes Ende
        kn = np.exp(-((w - 5.30) / 0.30) ** 2) * glatt(0.945, 0.985, z) * glatt(1.055, 1.015, z)
        n = fbm(np.stack([np.sin(w * 7) * 1.6, z * 16, z * 0], -1), 1.0, 3, 675)
        F.h += 0.0030 * (1 - 2 * np.abs(n)) * kn
        dunkel(F, kn * (1 - glatt(0.2, 0.9, n)) * 0.5, 0.5)
        # Kordel (Obijime) mit Knoten
        d = z - 1.000 - 0.003 * np.sin(w * 2)
        m = kante(d, 0.0055, F.px)
        auftragen(F, m, np.full(F.u.shape + (3,), 1, np.float32) * np.array(CREME, np.float32) * 0.9, 0.0040, 0.8, 0.0)
        F.h += 0.0024 * m
        kn2 = np.hypot((w - 5.30) * 0.13, d)
        niete(F, kn2, 0.012, CREME)
        niete(F, kn2, 0.006, GOLD)
        schmutz(F, 0.10 + 0.35 * np.abs(z - 1.0), (0.050, 0.035, 0.030), 19)
    rohr("obi", S, ts, 20, auf, 0.151, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


# ---------------------------------------------------------------- Arme

def aermel():
    """Weite Kimono-Ärmel, die zum Ellbogen hin wie ein Sack herabhängen."""
    S = FORM["arm"]
    xs = [0.16, 0.22, 0.29, 0.36, 0.42, 0.47, 0.51, 0.545, 0.565]

    def auf(t, w):
        x = 0.13 + 0.65 * t
        sack = glatt(0.26, 0.565, x) * (0.026 + 0.028 * np.exp(-((w - 0.0) / 0.80) ** 2))
        return 0.013 + 0.007 * glatt(0.16, 0.30, x) + sack + 0.004 * np.sin(x * 60 + w * 2.0) * glatt(0.30, 0.52, x)

    def malen(F):
        H = 0.565 - 0.160
        x = 0.160 + H * F.q
        w = F.u * TAU
        tuch(F, KIMONO, None, 0.0036, 0.0006, 681, 0.3)
        webmuster(F, 683, 0.18)
        # hängende Fallfalten im Ärmelsack (unten, w um 0)
        n = fbm(np.stack([np.sin(w) * 1.4, np.cos(w) * 1.4, x * 9], -1), 2.8, 3, 685)
        k = 1 - 2 * np.abs(n)
        sack = glatt(0.30, 0.52, x)
        F.h += 0.0060 * k * sack
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1) * sack)[..., None]
        falten(F, 0.0022, (24, 9, 9), 687)
        # Ärmelbündel am Oberarm
        naehte(F, x - 0.300, F.x, 1.0, 0.010)
        # Saum mit rotem Futter, ausgefranst
        d = H - F.y
        borte(F, d - 0.026, F.x, 0.018, 2)
        naehte(F, d - 0.048, F.x)
        dunkel(F, glatt(0.010, 0.004, d), 0.5)
        schmutz(F, -0.10 + 0.2 * glatt(0.3, 0.56, x), (0.058, 0.050, 0.042), 13)
        blitze(F, 690, 0.42, 7.0)
        saum(F, d - 0.006, 0.040, 689, 9.0)
    rohr("aermel", S, ta(xs), 11, auf, 0.405, malen, "arm", umkehren=drehsinn(S, ta(xs)), spiegeln=True, dichte=0.95)


def armwickel():
    """Gewickelter Unterarm mit lederner Kote und Schienen."""
    S = FORM["arm"]
    xs = [0.475, 0.490, 0.520, 0.560, 0.600, 0.640, 0.680, 0.718, 0.740, 0.752]
    f = reihe(xs, [0.005, 0.020, 0.018, 0.015, 0.014, 0.014, 0.015, 0.017, 0.019, 0.012])

    def auf(t, w):
        x = 0.13 + 0.65 * t
        kote = kante(w - math.pi, 1.25, 1.0) * 0.0
        return f(x) + 0.004 * glatt(0.492, 0.505, x) * glatt(0.752, 0.74, x) * glatt(0.9, 0.2, np.abs(w - math.pi))

    def malen(F):
        H = 0.752 - 0.475
        x = 0.475 + H * F.q
        w = F.u * TAU
        tuch(F, BINDE, None, 0.0030, 0.0005, 691, 0.45)
        # Wickelbahnen über dem ganzen Unterarm
        q = (x + 0.020 * np.sin(w + x * 24)) / 0.030
        ph = q - np.floor(q)
        F.h += 0.0030 * glatt(0.0, 0.0015, ph) * np.exp(-np.clip(ph, 0, 1) * 28)
        dunkel(F, np.exp(-ph * 15) * (ph < 0.30), 0.5)
        # Kote auf dem Handrücken: dunkles Leder mit drei Schienen, außen (w um pi)
        dx = np.minimum(x - 0.508, 0.712 - x)
        dw = np.abs(w - math.pi)
        m = glatt(-F.px, F.px, np.minimum(dx, 1.05 - dw + 0.14 * glatt(0.56, 0.71, x)))
        leder(F, LEDER, m, 0.0006, 0.55, 0.85, 693)
        F.h += 0.0036 * m * glatt(0.0, 0.004, np.minimum(dx, 1.05 - dw))
        naehte(F, np.abs(dx - 0.010), F.x, m, 0.010)
        for w0 in (math.pi - 0.62, math.pi, math.pi + 0.62):
            d = np.abs(w - w0)
            sch = kante(d, 0.16, 1.0) * m * glatt(0.010, 0.018, dx)
            blech(F, np.minimum(dx - 0.016, 0.155 - d + 0.02 * np.abs(x - 0.61)), STAHL, 0.55, 695 + int(w0 * 10), 0.003, 0.006)
            g = np.exp(-(d / 0.025) ** 2) * m
            F.h += 0.0018 * g
            F.farbe = misch(F.farbe, np.array([0.32, 0.31, 0.29]), g * 0.3)
            for x0 in (0.522, 0.698):
                niete(F, np.hypot(d * 0.050, x - x0), 0.0036, GOLD)
        for x0 in (0.500, 0.562, 0.652, 0.726):
            riemen(F, x - x0, F.x, 0.0065, LEDER_HELL, 0.0032, 705 + int(x0 * 100))
            schnalle(F, F.x - F.m[0] * 0.20, x - x0, 0.008, 0.009, 0.0022, GOLD)
        schmutz(F, -0.10 + 0 * x, (0.060, 0.052, 0.042), 15)
    rohr("armwickel", S, ta(xs), 11, auf, 0.277, malen, "arm", umkehren=drehsinn(S, ta(xs)), spiegeln=True, dichte=1.15)


def haende():
    handschuh(LEDER, 0.0028)


# ---------------------------------------------------------------- Kopf

def maske():
    """Verbundene Gesichtshälfte aus bleichem Tuch, vorne eine blau glühende Naht."""
    S = FORM["hals"]
    zs = [1.475, 1.495, 1.525, 1.56, 1.595, 1.628, 1.655, 1.670]

    def auf(t, w):
        z = 1.46 + 0.22 * t
        v = vorn(w)
        wulst = 0.034 * (1 - glatt(1.50, 1.575, z)) * glatt(0.25, 0.65, v) + 0.0075
        return wulst + 0.013 * np.exp(-((w - math.pi) / 0.42) ** 2) * glatt(1.60, 1.645, z) + 0.006 * np.sin(w * 3 + z * 90) * (1 - glatt(1.52, 1.58, z))
    ts = tz(zs, 1.46, 1.68)

    def flaeche(t, w, a):
        z = t - 0.16 * glatt(0.55, 1.0, t) * (1 - vorn(w)) ** 0.8
        return S(z, w, a)
    H = type("H", (), {"__call__": lambda s, t, w, a: flaeche(np.asarray(t), np.asarray(w), a), "mitte": staticmethod(S.mitte), "a": staticmethod(S.a), "b": staticmethod(S.b)})()

    def malen(F):
        tuch(F, CREME, None, 0.0030, 0.0005, 11, 0.5)
        vv = vorn(F.u * TAU)
        # übereinanderlaufende Wickelbahnen
        q = F.y + 0.010 * np.sin(F.u * TAU) + 0.004 * fbm(F.p, 14, 3, 5)
        for y0, st in ((0.052, 1), (0.083, 1), (0.112, 1), (0.146, 0.7), (0.178, 0.7)):
            d = q - y0
            F.h += 0.0032 * st * glatt(0.0, 0.0015, d) * np.exp(-np.clip(d, 0, 1) * 55)
            dunkel(F, np.exp(-np.abs(d) * 260) * (d < 0.001), 0.6)
        falten(F, 0.0032, (13, 13, 46), 21)
        # dunkler Schatten über dem Mund, blau glühende Mittelnaht vorne
        dunkel(F, np.exp(-((F.y - 0.126) / 0.020) ** 2) * glatt(0.45, 0.75, vv), 0.45)
        r = np.exp(-((F.u - 0.5) * F.m[0] / 0.0024) ** 2) * glatt(0.40, 0.68, vv) * glatt(0.030, 0.048, F.y)
        F.farbe = misch(F.farbe, np.array(BLAU) * 1.35, r * 0.85)
        F.h += 0.0012 * r
        schmutz(F, 0.22 - F.q * 0.35, (0.050, 0.050, 0.052), 3)
        F.farbe = misch(F.farbe, np.asarray(HAORI), 1 - glatt(0.15, 0.27, np.minimum(F.u, 1 - F.u)))
    rohr("maske", H, ts, 14, auf, 0.215, malen, "kopf", umkehren=drehsinn(S, ts), dichte=1.1)


def haar():
    """Kurzes, dunkles Haar an Hinterkopf, Schläfen und Scheitel; das Gesicht bleibt frei."""
    S = FORM["haube"]
    n = 15
    U = np.linspace(-1, 1, n + 1)
    zs = np.array([1.575, 1.61, 1.65, 1.69, 1.73, 1.77, 1.805, 1.835, 1.858, 1.870])
    luecke = reihe([1.55, 1.60, 1.66, 1.70, 1.722, 1.738, 1.752, 1.90], [0.62, 0.60, 0.56, 0.50, 0.34, 0.14, 0.0, 0.0])

    def ort(z, u):
        z, u = np.broadcast_arrays(np.asarray(z, float), np.asarray(u, float))
        g = luecke(z)
        w = TAU + u * (math.pi - g)
        n1 = fbm(np.stack([np.cos(w) * 2.2, np.sin(w) * 2.2, z * 34], -1), 1.0, 3, 711)
        auf = 0.012 + 0.006 * n1 + 0.004 * glatt(1.88, 1.79, z) * glatt(1.60, 1.68, z)
        return S(tz(z, 1.48, 1.875), w, auf)
    P = np.array([ort(z, U) for z in zs])
    ys = (zs - zs[0]) / (zs[-1] - zs[0])
    breite = 0.50
    v, f, uv = gitter(P, ys, np.linspace(0, 1, n + 1), breite, 0.31, False, True)
    c0 = np.array([0.0, 0.0, 1.74])
    if np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]]) @ (v[f[0][0]] - c0) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        X = (F.u - 0.5) * breite
        stra = fbm(np.stack([F.x * 76, F.y * 7, F.x * 0], -1), 1.0, 3, 713)
        k = 0.5 + 0.5 * stra
        F.farbe = np.asarray(HAAR, np.float32) * (0.55 + 1.3 * k)[..., None]
        F.h = 0.0026 * (1 - 2 * np.abs(stra))
        grau = glatt(0.40, 0.90, stra) * 0.22
        F.farbe = misch(F.farbe, np.array([0.10, 0.095, 0.095], np.float32), grau)
        F.rau[:] = 0.55
        F.met[:] = 0.0
        # Haaransatz: weiche, ausgefranste Kante zum Gesicht und im Nacken
        zack = fbm(np.stack([F.x * 85, F.x * 0 + 1.0, F.x * 0], -1), 1.0, 3, 715)
        F.a *= glatt(-0.02, 0.02, F.y - 0.040 - 0.050 * zack * (1 - glatt(0.0, 0.30, F.y)))
        rand_k = np.minimum(F.u, 1 - F.u) * breite
        F.a *= glatt(-0.01, 0.02, rand_k - 0.012 + 0.030 * zack * glatt(0.25, 0.0, F.y))
        F.farbe = misch(F.farbe, np.array([0.007, 0.007, 0.008], np.float32), 1 - glatt(0.0, 0.03, F.y))
    teil("haar", v, f, uv, fest(len(v), Head=1.0), (breite, 0.31), malen, dichte=1.0)


def knoten():
    """Haarknoten am Hinterkopf."""
    c = np.array([0.0, 0.055, 1.852])
    n1, n2 = 10, 12
    P = np.zeros((n1, n2, 3))
    for i in range(n1):
        a = math.pi * i / (n1 - 1)
        for j in range(n2):
            b = TAU * j / (n2 - 1)
            P[i, j] = c + np.array([0.040 * math.sin(a) * math.sin(b), 0.034 * math.sin(a) * math.cos(b), 0.038 * math.cos(a) - 0.012 * math.sin(a) * math.cos(b)])
    v, f, uv = gitter(P, np.linspace(0, 1, n1), np.linspace(0, 1, n2), 0.24, 0.22, True, False)
    if np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]]) @ (v[f[0][0]] - c) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        stra = fbm(np.stack([F.x * 65, F.y * 10, F.x * 0], -1), 1.0, 3, 721)
        F.farbe = np.asarray(HAAR, np.float32) * (0.55 + 1.25 * (0.5 + 0.5 * stra))[..., None]
        F.h = 0.0024 * (1 - 2 * np.abs(stra))
        F.rau[:] = 0.55
        F.met[:] = 0.0
        # Strohband um den Knoten
        m = kante(F.y - 0.052, 0.012, F.px)
        tuch(F, ROT_DUNKEL, m, 0.0024, 0.0004, 723, 0.4)
        F.h += 0.0026 * m
    teil("knoten", v, f, uv, fest(len(v), Head=1.0), (0.24, 0.22), malen, dichte=1.0)


def stirnband():
    """Verschlissenes Stoffband um die Stirn, hinten verknotet."""
    S = FORM["haube"]
    zs = [1.684, 1.690, 1.720, 1.742, 1.750]
    ts = tz(zs, 1.48, 1.875)

    def auf(t, w):
        z = 1.48 + 0.395 * t
        kn = np.exp(-((np.minimum(w % TAU, TAU - w % TAU)) / 0.26) ** 2)
        return 0.014 + 0.0035 * np.sin(z * 90 + w * 2) + 0.014 * kn * glatt(1.70, 1.72, z) * glatt(1.745, 1.725, z)

    def malen(F):
        tuch(F, CREME_SCHMUTZ, None, 0.0028, 0.0005, 731, 0.45)
        rib = 0.5 + 0.5 * np.sin(F.y * TAU * 110)
        F.h += 0.0008 * rib
        w = F.u * TAU
        # eingewebte rote Linie in der Mitte
        d = F.y - F.m[1] * 0.5
        m = kante(d, 0.0045, F.px)
        tuch(F, ROT, m, 0.0024, 0.0004, 733, 0.3)
        F.h += 0.0010 * m
        kn = np.exp(-((np.minimum(w % TAU, TAU - w % TAU)) / 0.26) ** 2)
        falten(F, 0.0032, 30, 735, 2)
        F.h += 0.0020 * kn * (1 - 2 * np.abs(fbm(F.p, 22, 3, 737)))
        schmutz(F, 0.05 + 0.2 * F.q, (0.055, 0.048, 0.040), 739)
        naehte(F, np.minimum(F.y, F.m[1] - F.y) - 0.004, F.x, 1.0, 0.008)
    rohr("stirnband", S, ts, 16, auf, 0.056, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.95)


# ---------------------------------------------------------------- Stoff

def haori():
    """Zerfetzter Haori-Überwurf über den Schultern mit matter Borte."""
    def malen(F, w, s):
        tuch(F, HAORI, None, 0.0038, 0.0006, 741, 0.3)
        n = fbm(np.stack([np.sin(w) * 1.3, np.cos(w) * 1.3, s * 0.35], -1), 3.0, 3, 743)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0070 * k * glatt(0.05, 0.4, s)
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 22, 745)
        borte(F, F.y - 0.030, F.x, 0.018, 5)
        naehte(F, F.y - 0.054, F.x)
        blitze(F, 747, 0.40, 9.0)
        schmutz(F, 0.04 + 0.30 * s, (0.055, 0.048, 0.042), 7)
    ueberwurf(bemalung=malen, auf0=0.030, lang=0.96, name="haori", ss=(0.02, 0.18, 0.36, 0.54, 0.72, 0.88, 1.0), nw=24,
              form=lambda s, w: 0.016 * s ** 2 + 0.006 * np.sin(9 * w) * s ** 2)


def kimonoschoss():
    """Kimonoschöße (vorne offen), mit breiter Borte."""
    def malen(F):
        t = 1 - F.q
        tuch(F, KIMONO, None, 0.0040, 0.0006, 751, 0.3)
        fallfalten(F, F.u - 0.5, 16, t * 0.55, 0.0090, 753, glatt(0.0, 0.14, t), 0.34)
        falten(F, 0.0024, 13, 755)
        d = np.minimum(F.x, F.m[0] - F.x)
        borte(F, d - 0.040, F.y, 0.024, 7)
        naehte(F, d - 0.068, F.y)
        for u0 in (0.28, 0.44, 0.62, 0.78):
            naehte(F, (F.u - u0) * F.m[0], F.y, 1.0, 0.010)
        # geflickte Stelle
        q = np.maximum(np.abs(F.x - 0.74) / 0.060, np.abs(F.y - 0.26) / 0.070)
        m = 1 - glatt(0.96, 1.02, q)
        tuch(F, KIMONO_HELL, m, 0.0032, 0.0005, 757, 0.4)
        F.h += 0.0016 * m
        naehte(F, (q - 0.90) * 0.06, F.x + F.y, 1.0, 0.012)
        schmutz(F, 0.55 * glatt(0.45, 1.0, t), (0.050, 0.044, 0.038), 27)
        blitze(F, 758, 0.42, 10.0)
        saum(F, F.y, 0.150, 759, 8.5)
        for x, y, r, s in ((0.36, 0.15, 0.018, 1), (0.86, 0.19, 0.023, 2), (0.60, 0.31, 0.012, 3)):
            loch(F, x, y, r, 761 + s)
    schoss(malen, z=0.962, auf=0.014, winkel=0.38, lang=0.74, weit=0.150, sp=10, ze=6, masse=(1.58, 0.74), fein=(18, 10), dichte=0.78)


def umhang_lang():
    """Langer, zerfetzter Umhang, innen mattrot gesäumt."""
    def malen(F):
        t = 1 - F.q
        tuch(F, HAORI, None, 0.0040, 0.0006, 771, 0.4)
        n = fbm(np.stack([(F.u - 0.5) * (7.5 - 2.0 * t), t * 0.55, t * 0], -1), 1.0, 3, 773)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0085 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 775)
        d = np.minimum(F.x, F.m[0] - F.x)
        borte(F, d - 0.028, F.y, 0.016, 9)
        naehte(F, d - 0.048, F.y)
        F.h += 0.002 * (1 - glatt(0.018, 0.022, d))
        # rotes Futter schimmert durch einen langen Riss
        riss = np.maximum(np.abs(F.x - 0.64 - 0.04 * np.sin(F.y * 12)) / 0.018, np.abs(F.y - 0.38) / 0.16)
        mr = 1 - glatt(0.85, 1.0, riss + 0.3 * fbm(F.p, 30, 3, 777))
        tuch(F, ROT_DUNKEL, mr, 0.0024, 0.0005, 779, 0.3)
        dunkel(F, glatt(0.95, 1.05, riss) * (1 - glatt(1.06, 1.16, riss)), 0.55)
        schmutz(F, 0.48 * glatt(0.45, 1.0, t) + 0.03, (0.050, 0.044, 0.038), 25)
        blitze(F, 780, 0.42, 9.0)
        saum(F, F.y, 0.21, 781, 7.5)
        saum(F, d + 0.010, 0.030, 783, 6)
        for x, y, r, s in ((0.18, 0.28, 0.020, 1), (0.50, 0.22, 0.026, 2), (0.33, 0.38, 0.012, 3), (0.64, 0.31, 0.015, 4)):
            loch(F, x, y, r, 785 + s)
    umhang(malen, 1.16, (0.200, 0.200), 0.022)


BAU = [("Hakama", hakama), ("Beingewickel", beingewickel), ("Strohsandalen", waraji), ("Kimono", kimono), ("Schärpe", obi),
       ("Ärmel", aermel), ("Armwickel", armwickel), ("Hände", haende), ("Kopf und Augen", kopf), ("Haar", haar), ("Haarknoten", knoten),
       ("Stirnband", stirnband), ("Maske", maske), ("Haori", haori), ("Kimonoschöße", kimonoschoss), ("Umhang", umhang_lang)]

start("geist", BAU)
