"""Seelenschnitter (Gegner) -> assets/models/reaper/

Hochgewachsener, dürrer Sensenmann: schwarze, zerlumpte Robe mit offenem Brustkorb (freiliegende
Rippen), tiefe Kapuze mit leerer Schwärze, hoher Kragen, dunkle Armschienen, Knochenhände,
zerfetzter langer Rock und langer Umhang als Stoff für ClothSim. Läuft mit Sword_Idle / Walk_Carry / Jog_Fwd
und trägt die Sense (w_scythe) aus den Daten. Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

SCHWARZ = (0.006, 0.006, 0.007)
LUMPEN = (0.010, 0.0095, 0.010)
GRAU = (0.020, 0.019, 0.019)
BONE = np.array([0.390, 0.340, 0.235], np.float32)
KNOCHENHELL = np.array([0.470, 0.420, 0.295], np.float32)
BLUT = np.array([0.070, 0.013, 0.010], np.float32)
EISEN = (0.032, 0.031, 0.031)
BRONZE = (0.150, 0.100, 0.048)
KORDEL = (0.034, 0.027, 0.018)
KOERPER.update(rumpf=0.008, arme=0.016, beine=0.030, rock=0.18)


def fallfalten(F, u, f, laengs, staerke, s, stark=1.0, dunkler=0.34):
    n = fbm(np.stack([u * f, laengs, laengs * 0], -1), 1.0, 3, s)
    k = 1 - 2 * np.abs(n)
    F.h += staerke * k * stark
    F.farbe *= (1 + dunkler * np.clip(k, -1, 1) * stark)[..., None]


def asche(F, m, s=0):
    """Ruß und Aschestaub auf dem Stoff."""
    n = fbm(F.p, 24.0, 4, s)
    k = np.clip(glatt(0.05, 0.60, m + 0.35 * n), 0, 1)
    F.farbe = misch(F.farbe, np.array([0.042, 0.040, 0.037], np.float32), k * 0.45)
    F.rau = F.rau + (0.98 - F.rau) * k
    F.h += 0.0006 * k * n


# ---------------------------------------------------------------- Beine

def beinlinge():
    S = FORM["bein"]
    ts = tb([0.930, 0.80, 0.68, 0.59, 0.545, 0.505, 0.455, 0.41])

    def malen(F):
        tuch(F, np.array(LUMPEN) * 0.85, None, 0.0034, 0.0005, 505, 0.2)
        falten(F, 0.0045, (12, 12, 34), 507)
    rohr("beinlinge", S, ts, 9, lambda t, w: 0.004 + 0.010 * glatt(0.12, 0.35, t), 0.52, malen, "bein", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.6)


# ---------------------------------------------------------------- Rumpf mit offenem Brustkorb

def brust():
    """Schwarze Robe, vorn aufgeplatzt: darunter ein kahler Brustkorb aus bleichen Rippen."""
    S = FORM["rumpf"]
    ts = tz([0.835, 0.91, 0.975, 1.04, 1.10, 1.17, 1.24, 1.31, 1.38, 1.425], *RZ)
    H = 1.425 - 0.835

    def auf(t, w):
        return rumpfauf(t, w) + 0.006 + 0.003 * np.sin(5 * w + 1)

    def malen(F):
        z = 0.835 + H * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        # ---------------- Stoff
        tuch(F, LUMPEN, None, 0.0038, 0.0006, 511, 0.25)
        n = fbm(np.stack([np.sin(w) * 1.5, np.cos(w) * 1.5, z * 1.1], -1), 3.0, 3, 513)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0060 * k
        F.farbe *= (1 + 0.34 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0020, (16, 16, 30), 515)
        # übereinanderfallende Vorderbahn
        d = X + 0.34 * (z - 1.16)
        vo = np.abs(X) < 0.26
        F.h += 0.0028 * glatt(-0.001, 0.001, d) * np.exp(-np.clip(d, 0, 1) * 50) * vo
        dunkel(F, np.exp(-np.abs(d) * 260) * (d < 0.001) * vo, 0.6)
        naehte(F, np.where(vo, d - 0.010, 1), z)
        for x0 in (-0.095, 0.095):
            naehte(F, np.abs(X) - x0, z)
        asche(F, 0.04 - 2.2 * (z - 0.835), 9)
        asche(F, 0.25 + 0.25 * fbm(F.p, 8.0, 3, 3), 11)

        # ---------------- Brustkorb im Riss
        vorn = glatt(-0.02, -0.075, np.sin(w) * 0.0 - 0.0) * 0.0   # Platzhalter
        # Vorne liegt bei w = pi, also u = 0.5
        front = glatt(0.30, 0.42, 1.0 - np.abs(F.u - 0.5) * 2.0)   # 1 in der Mitte vorne
        # Rissform: breite Wunde, oben schmaler
        riss_r = 0.128 + 0.022 * np.sin(z * 24.0) + 0.020 * fbm(np.stack([X * 22.0, z * 30.0, X * 0], -1), 1.0, 3, 517)
        riss_z = np.abs(z - 1.225) / 0.175 + 0.10 * fbm(np.stack([X * 26.0, z * 22.0, X * 0], -1), 1.0, 3, 519)
        dr = np.maximum(np.abs(X) - riss_r, (riss_z - 1.0) * 0.175)
        offen = (1 - glatt(0.0, 0.012, dr)) * front
        rand = glatt(0.0, 0.030, dr) * (1 - glatt(0.030, 0.075, dr)) * front
        # Stoffkante: versengt, ausgefranste Fäden, aufgeworfener Saum
        F.farbe = misch(F.farbe, np.array([0.008, 0.007, 0.007], np.float32), (1 - glatt(0.0, 0.020, dr)) * front * 0.9)
        F.h += 0.0040 * rand * (0.6 + 0.4 * fbm(np.stack([X * 60.0, z * 60.0, X * 0], -1), 1.0, 2, 521))
        faden = glatt(0.55, 0.80, 0.5 + 0.5 * np.sin(X * 420.0 + z * 60.0 + 2.0 * fbm(F.p, 30.0, 2, 5)))
        F.farbe = misch(F.farbe, np.array([0.075, 0.068, 0.060], np.float32), rand * faden * 0.75)

        # Höhle: fast schwarz
        F.farbe = misch(F.farbe, np.array([0.008, 0.009, 0.010], np.float32), offen * 0.96)
        F.rau = F.rau * (1 - offen) + 0.95 * offen
        F.met *= 1 - offen
        F.h -= 0.010 * offen

        # Rippen: sechs Bogenpaare, die zur Mitte (Brustbein) absteigen
        xr = np.abs(X) / 0.118
        rippe = np.zeros_like(z)
        for j in range(6):
            zk = 1.108 + j * 0.046
            dz = z - (zk - 0.040 * xr ** 1.5 + 0.014 * np.exp(-(xr / 0.30) ** 2))
            rippe = np.maximum(rippe, np.exp(-(dz / 0.0115) ** 2) * glatt(0.0, 0.22, 1.0 - xr))
        rb = rippe * offen
        F.farbe = misch(F.farbe, BONE * (0.85 + 0.25 * fbm(F.p, 70.0, 2, 523))[..., None], rb * 0.94)
        F.h += 0.0048 * rb
        F.rau = F.rau * (1 - rb) + 0.55 * rb
        # Knorpelkanten heller
        F.farbe = misch(F.farbe, KNOCHENHELL, np.exp(-((rippe - 0.92) / 0.10) ** 2) * offen * np.exp(-((dz) / 0.02) ** 2) * 0.3)
        # Brustbein
        brustbein = np.exp(-(X / 0.012) ** 2) * offen * glatt(1.075, 1.12, z) * glatt(1.395, 1.33, z)
        F.farbe = misch(F.farbe, KNOCHENHELL * 0.9, brustbein * 0.9)
        F.h += 0.0040 * brustbein
        F.rau = F.rau * (1 - brustbein) + 0.5 * brustbein
        # Reste vertrockneten Fleisches und Blut an den unteren Rippen
        rest = offen * (1 - rippe) * glatt(1.50, 1.54, z * 0.0 + 1.0) * glatt(1.14, 1.07, z) * 0.9
        F.farbe = misch(F.farbe, np.array([0.048, 0.018, 0.014], np.float32), rest * 0.42)
        blut = offen * glatt(0.42, 0.80, fbm(np.stack([X * 30.0, z * 22.0, X * 0], -1), 1.0, 3, 525)) * glatt(1.22, 1.10, z)
        F.farbe = misch(F.farbe, BLUT * 1.1, blut * 0.50)
        # Riemen über dem Riss (halten die Robe notdürftig zusammen)
        for zo, st in ((1.115, -0.012), (1.345, 0.012)):
            y = z - zo - st * X
            m = kante(y, 0.011, F.px) * front
            riemen(F, y, X, 0.011, KORDEL, 0.004, 527)
            dunkel(F, glatt(-0.011, 0.0, y) * front * 0.4, 0.5)
        schmutz(F, 0.20 - 2.0 * (z - 0.835), (0.060, 0.056, 0.050), 13)
    rohr("brust", S, ts, 18, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.94)


def gurt():
    """Abgewetzter Ledergurt mit eiserner Schnalle."""
    S = FORM["rumpf"]
    z0 = 0.965
    g = 0.027
    ts = tz([z0 - g, z0 - g + 0.004, z0 + g - 0.004, z0 + g], *RZ)

    def auf(t, w):
        i = np.abs(t - tz(z0, *RZ)) * (RZ[1] - RZ[0])
        return rumpfauf(t, w) + np.where(i > g - 0.002, 0.004, 0.014)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        y = F.y - F.m[1] / 2
        leder(F, (0.045, 0.032, 0.022), None, 0.0006, 0.55, 0.9, 91)
        naehte(F, np.abs(y) - 0.022, X)
        d = np.abs(np.abs(y) - 0.025)
        F.farbe = misch(F.farbe, np.array([0.115, 0.090, 0.060], np.float32), (1 - glatt(0.0, 0.006, d)) * 0.4)
        q = ((X / 0.055) % 1 - 0.5) * 0.055
        niete(F, np.where(np.abs(X) > 0.09, np.hypot(q, y), 1), 0.0058, BRONZE)
        # große Eisenschnalle vorn
        schnalle(F, X, y, 0.030, 0.032, 0.0050, EISEN)
        schmutz(F, 0.10 + 0.6 * np.abs(y), (0.060, 0.048, 0.036), 19)
    rohr("gurt", S, ts, 18, auf, 0.060, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


# ---------------------------------------------------------------- Arme

def aermel():
    """Enger, zerlumpter Ärmel."""
    S = FORM["arm"]
    ts = ta([0.16, 0.22, 0.29, 0.36, 0.415, 0.45, 0.48, 0.515, 0.55])

    def auf(t, w):
        x = 0.13 + 0.65 * t
        b = np.exp(-((x - 0.34) / 0.10) ** 2)
        return 0.011 + 0.007 * b + 0.004 * np.sin(x * 120 + 1.2 * np.sin(w)) * glatt(0.30, 0.42, x) + 0.003 * b * np.sin(w * 3 + x * 30)

    def malen(F):
        x = 0.16 + 0.39 * F.q
        w = F.u * TAU
        tuch(F, LUMPEN, None, 0.0034, 0.0005, 121, 0.25)
        n = fbm(np.stack([np.sin(w) * 0.5, np.cos(w) * 0.5, x * 9], -1), 3.0, 3, 123)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0055 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0018, 26, 125)
        asche(F, 0.15 + 0 * x, 127)
        # ausgefranstes Ende zum Ellbogen (Alpha)
        zack = 0.045 * (0.42 + 0.65 * np.clip(fbm(np.stack([F.u * 24.0, F.y * 3.0, F.u * 0], -1), 1.0, 4, 129), -0.5, 0.9))
        ende = (F.m[1] - F.y) - (0.020 + zack)
        F.a *= glatt(-0.002, 0.002, ende)
        dunkel(F, 1 - glatt(0.0, 0.032, ende), 0.35)
        naehte(F, F.y - 0.015, F.x)
    rohr("aermel", S, ts, 10, auf, 0.39, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.92, fransen=True)


def armschienen():
    """Dunkle Eisen- und Lederarmschienen mit Bronzeringen."""
    S = FORM["arm"]
    xs = [0.492, 0.497, 0.545, 0.61, 0.675, 0.735, 0.752]
    f = reihe([0.49, 0.494, 0.545, 0.61, 0.675, 0.735, 0.752, 0.8], [0.004, 0.024, 0.019, 0.016, 0.015, 0.016, 0.019, 0.019])
    ts = ta(xs)

    def auf(t, w):
        return f(0.13 + 0.65 * t) + 0.002 * np.sin(w * 3 + t * 30)

    def malen(F):
        x = 0.492 + 0.26 * F.q
        w = F.u * TAU
        leder(F, (0.038, 0.032, 0.027), None, 0.0006, 0.55, 0.9, 131)
        falten(F, 0.0014, 18, 133)
        # drei Eisenrohre außen (w = pi zeigt nach außen oben)
        for k, w0 in enumerate((math.pi - 0.95, math.pi, math.pi + 0.95)):
            d = np.maximum(np.abs(w - w0) * 0.048 - 0.017, np.maximum(0.512 - x, x - 0.722 + 0.8 * np.abs(w - w0) * 0.02))
            m = 1 - glatt(-F.px, F.px, d)
            dunkel(F, (1 - glatt(0, 0.007, d)) * (1 - m), 0.78)
            blech(F, d, EISEN, 0.60, 135 + k, 0.0045, 0.0)
            F.h += m * 0.0024 * np.exp(-(np.abs(w - w0) * 0.048 / 0.004) ** 2)
            for x0 in (0.523, 0.710):
                niete(F, np.hypot((w - w0) * 0.048, x - x0), 0.0038, BRONZE)
        # Bronzeringe an den Enden und in der Mitte
        for x0, br in ((0.508, 0.0085), (0.628, 0.0065), (0.738, 0.0085)):
            m = kante(x - x0, br, F.px)
            stahl(F, BRONZE, m, 0.4, 137)
            F.h += 0.0026 * m
        kratzer(F, 26, 139, beulen=6, maske=((x > 0.512) & (x < 0.724)) * 1.0)
        for x0 in (0.548, 0.615, 0.682):
            riemen(F, x - x0, F.x, 0.0075, (0.045, 0.034, 0.024), 0.0038, 141)
            schnalle(F, F.x - F.m[0] * 0.18, x - x0, 0.0085, 0.0095, 0.0022, BRONZE)
        for x0 in (0.4985, 0.7465):
            naehte(F, x - x0, F.x)
        schmutz(F, -0.12 + 0 * x, (0.050, 0.044, 0.036), 15)
    rohr("armschienen", S, ts, 10, auf, 0.26, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.12)


def haende():
    """Bleiche Knochenhände."""
    handschuh((0.180, 0.155, 0.108), 0.0026)


# ---------------------------------------------------------------- Kopf

def kragen():
    """Hoher, steifer Kragen um den Hals."""
    S = FORM["hals"]
    zs = [1.445, 1.48, 1.52, 1.56, 1.60]
    ts = tz(zs, 1.46, 1.68)

    def auf(t, w):
        z = 1.46 + 0.22 * t
        return 0.030 * (1 - glatt(1.46, 1.55, z)) + 0.016 + 0.010 * glatt(1.54, 1.60, z) * (0.4 + 0.6 * np.abs(np.sin(w * 2 + 0.4))) - 0.030 * glatt(1.57, 1.63, z) * glatt(0.5, 0.9, vorn(w))

    def malen(F):
        w = F.u * TAU
        tuch(F, LUMPEN, None, 0.0032, 0.0005, 581, 0.25)
        fallfalten(F, w, 9, F.q * 1.6, 0.0042, 583)
        falten(F, 0.0024, 16, 585)
        # versengte, ausgefranste Oberkante
        F.farbe = misch(F.farbe, np.array([0.008, 0.008, 0.008], np.float32), glatt(0.72, 0.98, F.q) * 0.85)
        asche(F, 0.05 + 0 * w, 587)
        naehte(F, F.y - 0.018, F.x)
    rohr("kragen", S, ts, 14, auf, 0.20, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.75)


def kapuze():
    """Tiefe Kapuze, innen nur Schwärze mit zwei erloschenen Augenpunkten."""
    def extra(F, s, d):
        # Gesichtsöffnung: pechschwarz, die Haut darunter ist nie zu sehen
        F.farbe = misch(F.farbe, np.array([0.006, 0.006, 0.008], np.float32), (1 - glatt(0.0, 0.040, d)) * 0.97)
        F.h -= 0.008 * (1 - glatt(0.0, 0.030, d))
        # zwei kaum sichtbare Augen: kalte Glut
        for sx in (-0.20, 0.20):
            r = np.hypot((s - sx) / 0.055, (F.y - 0.115) / 0.016)
            m = np.exp(-r * r) * (1 - glatt(0.0, 0.030, d))
            F.farbe = misch(F.farbe, np.array([0.90, 0.42, 0.14], np.float32), m * 0.92)
        # ausgefranster breiter Rand, Staub
        F.farbe = misch(F.farbe, np.array([0.085, 0.078, 0.070], np.float32), (1 - glatt(0.0, 0.012, d)) * 0.55)
        asche(F, 0.05 - F.q * 0.3, 5)
    haube(LUMPEN, (0.062, 0.056, 0.050), extra)


def mantel():
    """Zerfetzter, schwerer Schulterumhang."""
    def malen(F, w, s):
        tuch(F, LUMPEN, None, 0.0038, 0.0006, 591, 0.22)
        n = fbm(np.stack([np.sin(w) * 1.3, np.cos(w) * 1.3, s * 0.35], -1), 3.2, 3, 593)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0072 * k * glatt(0.05, 0.4, s)
        F.farbe *= (1 + 0.34 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 22, 595)
        naehte(F, F.y - 0.020, F.x)
        X = (F.u - 0.5) * 1.15
        for sx in (-1, 1):
            r = np.hypot(X - sx * 0.046, F.y - 0.215)
            niete(F, r, 0.0165, BRONZE)
            niete(F, r, 0.0070, (0.040, 0.030, 0.022))
        for c, h0 in ((0.012, 0.215), (0.026, 0.210)):
            ke = np.abs(F.y - h0 + c * (1 - (X / 0.034) ** 2))
            m = (ke < 0.0030) * (np.abs(X) < 0.034) * (np.abs(((X / 0.0062) % 1) - 0.5) < 0.40)
            auftragen(F, m, np.full(F.u.shape + (3,), 0.16, np.float32) * np.array([1, 0.66, 0.30], np.float32), 0.003, 0.4, 0.9)
        asche(F, 0.05 + 0.2 * s, 7)
        # zerrissener Saum
        zack = 0.13 * (0.42 + 0.68 * np.clip(fbm(np.stack([F.x * 26.0, F.y * 3.0, F.x * 0], -1), 1.0, 4, 99), -0.5, 0.9))
        ende = F.y - (F.m[1] - 0.02 - zack)
        F.a *= glatt(-0.002, 0.002, ende)
        dunkel(F, 1 - glatt(0.0, 0.045, ende), 0.35)
        for x, y, r0, sp in ((0.30, 0.20, 0.016, 1), (0.76, 0.18, 0.019, 2), (0.52, 0.23, 0.011, 3)):
            loch(F, x, y, r0, 101 + sp)
    ueberwurf(bemalung=malen, auf0=0.032, lang=0.70, name="mantel", ss=(0.02, 0.18, 0.36, 0.54, 0.72, 0.88, 1.0), nw=26,
              form=lambda s, w: 0.016 * s ** 2 + 0.006 * np.sin(11 * w) * s ** 2, fransen=True, dichte=0.86)


# ---------------------------------------------------------------- Stoff (ClothSim)

def rock():
    masse = (1.75, 0.86)

    def malen(F):
        t = 1 - F.q
        tuch(F, LUMPEN, None, 0.0040, 0.0006, 601, 0.22)
        fallfalten(F, F.u - 0.5, 19, t * 0.55, 0.0095, 603, glatt(0.0, 0.12, t) * 1.0, 0.36)
        falten(F, 0.0026, 13, 605)
        d = np.minimum(F.x, F.m[0] - F.x)
        naehte(F, d - 0.006, F.y)
        for u0 in (0.24, 0.41, 0.59, 0.76):
            naehte(F, (F.u - u0) * F.m[0], F.y)
        # geflickte Stelle im Grau
        q = np.maximum(np.abs(F.x - 0.52) / 0.060, np.abs(F.y - 0.34) / 0.070)
        m = 1 - glatt(0.98, 1.02, q)
        tuch(F, GRAU, m, 0.0032, 0.0006, 607, 0.4)
        F.h += 0.0016 * m
        naehte(F, (q - 0.90) * 0.06, F.x + F.y, 1.0, 0.012)
        asche(F, 0.62 * glatt(0.40, 1.0, t), 609)
        asche(F, 0.16 + 0.2 * fbm(F.p, 9.0, 3, 3), 611)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.095, 613, 7.5)
        for x, y, r, s in ((0.66, 0.15, 0.018, 1), (1.22, 0.17, 0.022, 2), (0.95, 0.33, 0.014, 3)):
            loch(F, x, y, r, 615 + s)
    schoss(malen, z=0.985, auf=0.014, winkel=0.15, lang=0.82, weit=0.185, sp=10, ze=6, masse=masse, fein=(18, 10), dichte=0.70)


def umhang():
    def malen(F):
        t = 1 - F.q
        tuch(F, LUMPEN, None, 0.0040, 0.0006, 621, 0.30)
        fallfalten(F, F.u - 0.5, 8, t * 0.5, 0.0085, 623)
        falten(F, 0.0030, 11, 625)
        # verblasstes Totenrad: Kreis mit Speichen aus Knochen, kaum noch zu sehen
        X, Y = F.x - F.m[0] / 2, F.y - 0.50
        r, a = np.hypot(X, Y), np.arctan2(Y, X)
        d = np.minimum(np.abs(r - 0.108), np.abs(r - 0.094))
        d = np.minimum(d, np.where((r > 0.094) & (r < 0.108), np.abs(np.sin(a * 10)) * r / 10, 1))
        d = np.minimum(d, np.abs(r - 0.024))
        for k in range(1, 5):
            b = TAU * k / 5
            u = X * math.cos(b) + Y * math.sin(b)
            q = np.abs(-X * math.sin(b) + Y * math.cos(b))
            d = np.minimum(d, np.where((u > -0.095) & (u < 0.095), q, 1))
        m = (1 - glatt(0.0016, 0.0034, d)) * glatt(-0.05, 0.35, fbm(F.p, 26.0, 4, 77))
        F.farbe = misch(F.farbe, np.array([0.135, 0.118, 0.092], np.float32), m * 0.85)
        F.h += 0.0008 * m
        e = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.014, 0.018, e))
        naehte(F, e - 0.016, F.y)
        asche(F, 0.30 * glatt(0.4, 0.9, t), 79)
        asche(F, 0.16 + 0.2 * fbm(F.p, 10.0, 3, 3), 81)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.20, 82, 8.5)
        saum(F, e + 0.010, 0.022, 83, 6)
        for x, y, r0, s in ((0.18, 0.26, 0.026, 1), (0.55, 0.22, 0.030, 2), (0.40, 0.27, 0.014, 3), (0.66, 0.36, 0.018, 4)):
            loch(F, x, y, r0, 84 + s)
    umhang_teil(malen)


def umhang_teil(malen):
    # eigener Name, damit die Funktion umhang() oben nicht verdeckt wird
    globals()["umhang_orig"](malen, 0.96, (0.185, 0.170), 0.020)


from figur import umhang as umhang_orig  # noqa: E402

BAU = [("Beinlinge", beinlinge), ("Stiefel", stiefel), ("Brust", brust), ("Gurt", gurt), ("Ärmel", aermel), ("Armschienen", armschienen), ("Hände", haende),
       ("Kragen", kragen), ("Kapuze", kapuze), ("Mantel", mantel), ("Rock", rock), ("Umhang", umhang)]

start("reaper", BAU)
