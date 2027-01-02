"""Isolde, Klinge des ewigen Winters (Boss) -> assets/models/frost/

Eiskönigin im Mondlicht: silbernes Mieder mit Frostgravur über blauer Seide, langes Silberhaar,
weißer Fellkragen, eisige Schienen und Stulpen, volle Seidenschöße und langer Schneemantel als Stoff.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

MOND = (0.330, 0.380, 0.480)
MOND_TIEF = (0.140, 0.180, 0.270)
BLAU = (0.026, 0.050, 0.115)
BLAU_HELL = (0.060, 0.105, 0.220)
EIS = (0.190, 0.420, 0.700)
EIS_HELL = (0.470, 0.700, 0.900)
SILBER = (0.290, 0.330, 0.400)
RAND_S = (0.640, 0.700, 0.800)
FADEN = (0.520, 0.580, 0.680)
FELL_D = (0.290, 0.330, 0.410)
FELL_H = (0.620, 0.660, 0.740)
HAAR = (0.440, 0.480, 0.560)
HAAR_HELL = (0.700, 0.740, 0.820)
STRUMPF = (0.085, 0.100, 0.145)
KOERPER.update(rumpf=0.020, arme=0.016, beine=0.012, rock=0.16)


def stufen(*paare):
    """Auftrag aus Stützpunkten (Lage, Auftrag); gleiche Lage zweimal ergibt eine Kante."""
    xs = [p[0] for p in paare]
    return sorted(set(xs), reverse=xs[0] > xs[-1]), reihe(xs, [p[1] for p in paare])


def stick(F, m, farbe=FADEN, s=0):
    """Gestickter Faden: Farbe mit Faser-Unruhe, leicht erhaben."""
    m = np.clip(m, 0, 1)
    fas = 0.74 + 0.48 * rausch(F.p, 190.0, s)
    F.farbe = misch(F.farbe, np.asarray(farbe, np.float32) * fas[..., None], m)
    F.h += 0.0007 * m
    F.rau = F.rau + (0.52 - F.rau) * m * 0.6
    F.met = F.met * (1 - 0.5 * m)


def flocke(F, x0, y0, r, s=0, farbe=EIS_HELL, staerke=0.9, w=0.0024, stickerei=True):
    """Sechszackiger Stern / Schneeflocke als Stickerei oder Gravur."""
    X, Y = F.x - x0, F.y - y0
    rr = np.hypot(X, Y)
    a = np.arctan2(Y, X)
    seg = math.pi / 3
    perp = rr * np.abs(np.sin(a - np.round(a / seg) * seg))
    m = (1 - glatt(0.55 * w, 1.45 * w, perp)) * (1 - glatt(0.90 * r, 1.0 * r, rr))
    perp2 = rr * np.abs(np.sin(a - seg * (np.floor(a / seg + 0.5))))
    m = np.maximum(m, (1 - glatt(0.55 * w, 1.45 * w, perp2)) * (1 - glatt(0.34 * r, 0.42 * r, rr)))
    along = rr * np.cos(a - np.round(a / seg) * seg)
    perp3 = np.abs(a - np.round(a / seg) * seg) * rr
    m = np.maximum(m, (1 - glatt(0.45 * w, 1.3 * w, np.abs(along - 0.62 * r - perp3 * 0.9))) * (along > 0.50 * r) * (along < 0.84 * r) * (rr < r))
    m = np.maximum(m, 1 - glatt(0.6 * w, 1.6 * w, rr))          # Auge
    m = m * staerke
    if stickerei:
        stick(F, m, farbe, s)
    else:
        dunkel(F, m, 0.55)
        F.h -= 0.0008 * m
        F.farbe = misch(F.farbe, np.asarray(farbe, np.float32), m * 0.35)
        F.h += 0.0005 * m
    return m


def gravur(F, d, b=0.0018, s=0):
    """Feine Frostgravur in Silberblech: dunkle Rille mit hellem Eisrand."""
    rille = kante(d, b, F.px)
    rand = kante(d - b * 2.0, b, F.px) * 0.6
    F.h -= 0.0009 * rille
    dunkel(F, rille, 0.42)
    stick(F, rand, EIS_HELL, s)


# ---------------------------------------------------------------- Beine

def beinzeug():
    """Seidenstrumpf bis zum Knie, darunter silberne Beinschiene."""
    S = FORM["bein"]
    zs, f = stufen((0.985, 0.005), (0.88, 0.008), (0.62, 0.007), (0.560, 0.008), (0.552, 0.021), (0.47, 0.020), (0.40, 0.018), (0.15, 0.016), (0.085, 0.019))

    def auf(t, w):
        z = 1.0 - 0.95 * t
        return f(z) + 0.004 * vorn(w) ** 6 * glatt(0.12, 0.22, z) * glatt(0.46, 0.43, z)

    def malen(F):
        z = 0.985 - 0.900 * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        # Seidenstrumpf
        tuch(F, STRUMPF, None, 0.0028, 0.0004, 301, 0.10)
        F.rau[:] = 0.52 + 0.08 * fbm(F.p, 30, 2, 302)
        falten(F, 0.0018, (14, 14, 40), 303)
        for sx in (-1, 1):
            stick(F, kante(X - sx * F.m[0] * 0.25, 0.0018, F.px) * 0.8 * glatt(0.560, 0.580, z), FADEN, 305)
        # silberne Beinschiene
        d = np.minimum(0.5525 - z, z - 0.086)
        blech(F, d, SILBER, 0.20, 311, 0.005, 0.009, RAND_S)
        g = np.exp(-(X / 0.0038) ** 2) * (d > 0.012)
        F.h += 0.0036 * g
        F.farbe = misch(F.farbe, np.asarray(RAND_S, np.float32), g * 0.42)
        for sx in (-1, 1):       # zwei feine Zierlinien längs der Schiene
            gravur(F, X - sx * 0.022 * (0.6 + 0.4 * glatt(0.55, 0.12, z)), 0.0017, 313 + sx)
        # Scharnier und Riemen auf der Rückseite
        hinten = 1 - glatt(0.20, 0.215, np.minimum(F.u, 1 - F.u))
        for z0 in (0.505, 0.420, 0.300, 0.180):
            m = kante(z - z0, 0.0085, F.px) * hinten
            leder(F, BLAU, m, 0.0005, 0.55, 0.8, 315)
            F.h += 0.0030 * m
            schnalle(F, F.x - F.m[0] * 0.19, z - z0, 0.0085, 0.0105, 0.0022, RAND_S)
        kratzer(F, 34, 1, beulen=10, maske=(d > 0.01) * 1.0)
        # Stickmuster auf der Schiene
        flocke(F, 0.0, 0.352, 0.0105, 317, w=0.0014, staerke=0.8)
        schmutz(F, 0.20 - 2.2 * (z - 0.06), (0.14, 0.17, 0.24), 21)
    rohr("beinzeug", S, tb(zs), 11, auf, 0.900, malen, "bein", umkehren=drehsinn(S, tb(zs)), spiegeln=True, dichte=0.88)


def knie():
    """Polierte silberne Kniekacheln mit Eisgravur."""
    S = FORM["bein"]
    p = math.pi
    st = [dict(von=0.650, bis=0.575, a0=0.016, a1=0.022, mitte=p, halb=1.40, k=dict(thigh_l=0.88, calf_l=0.12)),
          dict(von=0.428, bis=0.492, a0=0.018, a1=0.024, mitte=p, halb=1.40, k=dict(thigh_l=0.12, calf_l=0.88)),
          dict(von=0.600, bis=0.462, a0=0.024, a1=0.024, mitte=p + 0.08, halb=1.62, wolb=0.022, einzug=0.004, k=dict(thigh_l=0.5, calf_l=0.5))]

    def malen(F):
        X = F.x - F.m[0] / 2
        d = np.minimum(np.minimum(F.y, F.m[1] - F.y) + 0.003, F.m[0] / 2 - np.abs(X) + 0.002)
        blech(F, d, SILBER, 0.18, 321, 0.003, 0.008, RAND_S)
        g = np.exp(-(X / 0.004) ** 2)
        F.h += 0.0035 * g
        F.farbe = misch(F.farbe, np.asarray(RAND_S, np.float32), g * 0.45)
        for k in (0.30, 0.55, 0.80):
            for sg in (-1, 1):
                r = np.exp(-((X - sg * (0.040 + 0.050 * k + 0.5 * k * np.abs(F.y - F.m[1] / 2))) / 0.0020) ** 2) * (np.abs(X) > 0.036)
                F.h += 0.0016 * r
                stick(F, r * 0.55, EIS_HELL, 323)
        kratzer(F, 10, 2, beulen=3)
        for sx in (-1, 1):
            niete(F, np.hypot(X - sx * 0.098, F.y - F.m[1] / 2), 0.0050, RAND_S)
        schmutz(F, 0.05 + 0 * X, (0.14, 0.17, 0.24), 23)
    lamellen("knie", S, tb, st, 8, 0.24, 0.125, malen, spiegeln=True, dichte=1.0)


def schuhwerk():
    """Eiserner Schnabelschuh mit Schuppen und eisblauer Kante."""
    def malen(F, w, y):
        m = blech(F, np.minimum(0.050 - y, 0.20), SILBER, 0.20, 331, 0.0, 0.0, RAND_S)
        q = (y + 0.02) / 0.028
        ph = q - np.floor(q)
        vo = (y < 0.042) * (y > -0.140)
        F.h += vo * 0.0048 * (1 - ph) * m
        dunkel(F, vo * np.exp(-ph * 9) * (1 - 0.3 * (1 - m)), 0.7)
        F.farbe = misch(F.farbe, np.asarray(RAND_S, np.float32), vo * np.exp(-(1 - ph) * 14) * 0.5 * m)
        g = np.exp(-((w - math.pi) / 0.10) ** 2) * m
        F.h += 0.0024 * g
        stick(F, kante(y + 0.150, 0.006, F.px) * m, EIS_HELL, 333)
        kratzer(F, 14, 3, maske=m)
        rand = np.minimum(w, TAU - w)
        sohle = 1 - glatt(0.80, 0.86, rand)
        leder(F, (0.050, 0.037, 0.027), sohle, 0.0004, 0.85, 0.4, 183)
        riemen(F, y + 0.036, F.x, 0.008, BLAU, 0.0040, 185)
        schnalle(F, F.x - F.m[0] * 0.36, y + 0.036, 0.009, 0.011, 0.0024, RAND_S)
        schmutz(F, 0.40 - 0.45 * glatt(0.6, 2.2, rand), (0.14, 0.17, 0.24), 23)
    schuh(malen, 0.006, 0.128)


# ---------------------------------------------------------------- Rumpf

def mieder():
    """Enges Seidenmieder mit silberner Brustplatte, Frostgravur und Schnürung."""
    S = FORM["rumpf"]
    H = 1.425 - 0.860
    zs = [0.860, 0.92, 0.99, 1.055, 1.115, 1.18, 1.25, 1.32, 1.38, 1.425]
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        brust = (np.exp(-((w - math.pi - 0.52) / 0.36) ** 2) + np.exp(-((w - math.pi + 0.52) / 0.36) ** 2)) * glatt(1.15, 1.25, z) * glatt(1.395, 1.30, z)
        taille = np.exp(-((z - 1.075) / 0.075) ** 2)
        huefte = glatt(1.02, 0.87, z)
        return rumpfauf(t, w) + 0.003 - 0.016 * taille + 0.026 * brust + 0.010 * huefte * (0.6 - 0.4 * np.cos(w * 2))

    def malen(F):
        z = 0.860 + H * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        v = vorn(w)
        # Seide
        tuch(F, MOND, None, 0.0030, 0.0004, 501, 0.10)
        F.rau[:] = 0.46 + 0.08 * fbm(F.p, 30, 2, 502)
        falten(F, 0.0018, (14, 14, 30), 503)
        for sx in (-1, 1):       # Seitennähte
            stick(F, kante(X - sx * F.m[0] * 0.24, 0.0020, F.px) * 0.8, FADEN, 505)
        # Rückennaht
        stick(F, kante(np.minimum(F.x, F.m[0] - F.x) - 0.004, 0.0018, F.px) * 0.8 * (z > 0.88), FADEN, 507)
        # Schnürung unten am Mieder
        for sx in (-1, 1):
            b = kante(X - sx * 0.034, 0.0055, F.px) * glatt(1.150, 1.140, z)
            tuch(F, BLAU, b, 0.0030, 0.0005, 509, 0.10)
            F.h += 0.0018 * b
            qy = ((z - 0.880) / 0.048) % 1 - 0.5
            niete(F, np.where((z < 1.13) & (z > 0.895), np.hypot(X - sx * 0.036, qy * 0.048), 1), 0.0030, RAND_S)
        ph = ((z - 0.880) / 0.048) % 1
        for sg in (-1, 1):
            dl = X - sg * (ph - 0.5) * 2.0 * 0.030
            m = kante(dl, 0.0016, F.px) * (np.abs(X) < 0.033) * (z > 0.885) * (z < 1.135)
            stick(F, m, EIS_HELL, 511)
        # silberne Brustplatte
        hw = 0.094 - 0.30 * np.abs(z - 1.268)
        dpl = np.minimum(np.minimum(z - 1.128, 1.398 - z), hw - np.abs(X))
        blech(F, dpl, SILBER, 0.20, 513, 0.004, 0.010, RAND_S)
        kratzer(F, 26, 4, beulen=6, maske=(dpl > 0.012) * 1.0)
        g = np.exp(-(X / 0.004) ** 2) * (dpl > 0.012)
        F.h += 0.0034 * g
        F.farbe = misch(F.farbe, np.asarray(RAND_S, np.float32), g * 0.40)
        # Gravur: Strahlen aus der Mitte, Zackenborte oben
        r = np.hypot(X * 1.35, z - 1.268)
        a = np.arctan2(X * 1.35, z - 1.268)
        step = TAU / 14
        raym = kante((a - np.round(a / step) * step) * r, 0.0015, F.px) * glatt(0.032, 0.040, r) * glatt(0.092, 0.078, r) * (dpl > 0.012)
        dunkel(F, raym, 0.42)
        F.h -= 0.0009 * raym
        stick(F, raym * 0.45, EIS_HELL, 515)
        qz = ((z - 1.268 - 0.42 * np.abs(X)) / 0.040) % 1
        chev = kante((qz - 0.5) * 0.040, 0.0016, F.px) * (dpl > 0.012) * (z > 1.285)
        dunkel(F, chev, 0.42)
        F.h -= 0.0009 * chev
        stick(F, chev * 0.45, EIS_HELL, 517)
        flocke(F, 0.0, 1.268, 0.038, 519, w=0.0020, staerke=0.85)
        # Mondstein in der Mitte
        rg = np.hypot(X, z - 1.268)
        niete(F, rg, 0.0135, RAND_S)
        gm = 1 - glatt(0.0085, 0.0105, rg)
        auftragen(F, gm, np.asarray([0.055, 0.280, 0.560], np.float32) * (0.65 + 0.9 * glatt(0.008, 0.0, np.hypot(X - 0.0025, z - 1.271)))[..., None], F.h * 0 + 0.0080, 0.06, 0.4)
        for sx in (-1, 1):
            niete(F, np.hypot(X - sx * 0.070, z - 1.378), 0.0046, RAND_S)
            niete(F, np.hypot(X - sx * 0.058, z - 1.160), 0.0042, RAND_S)
        # silberne Halsborte
        stahl(F, SILBER, kante(z - 1.408, 0.007, F.px), 0.20, 521)
        F.h += 0.0022 * kante(z - 1.408, 0.007, F.px)
        # Abschluss unten
        naehte(F, z - 0.897, X, 1.0, 0.0085, (0.20, 0.235, 0.30))
        dunkel(F, glatt(0.890, 0.860, z) * 0.5, 1.0)
        schmutz(F, 0.10 - 1.5 * (z - 0.86), (0.13, 0.16, 0.22), 9)
    rohr("mieder", S, ts, 18, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.95)


def kragen():
    """Hoher Spitzenkragen aus Seide mit Samtband und Mondstein."""
    S = FORM["hals"]
    zs = [1.430, 1.465, 1.500, 1.535, 1.570, 1.600, 1.630, 1.655]
    f = reihe([1.43, 1.47, 1.50, 1.54, 1.58, 1.62, 1.66], [0.030, 0.022, 0.020, 0.022, 0.026, 0.030, 0.030])
    ts = tz(zs, 1.46, 1.68)
    z0, z1 = zs[0], zs[-1]

    def auf(t, w):
        z = 1.46 + 0.22 * t
        v = vorn(w)
        return f(z) - 0.036 * glatt(1.535, 1.600, z) * glatt(0.40, 0.78, v) - 0.040 * glatt(1.612, 1.655, z)

    def malen(F):
        z = z0 + (z1 - z0) * F.q
        X = (F.u - 0.5) * F.m[0]
        tuch(F, MOND, None, 0.0030, 0.0004, 531, 0.08)
        falten(F, 0.0022, (12, 12, 40), 533)
        # Spitzenbesatz oben
        ml = glatt(1.552, 1.578, z)
        tuch(F, BLAU_HELL, ml, 0.0028, 0.0004, 535, 0.08)
        a = (X + z * 0.85) / 0.015
        bq = (X - z * 0.85) / 0.015
        lat = np.maximum(kante((a % 1 - 0.5) * 0.015, 0.0015, F.px), kante((bq % 1 - 0.5) * 0.015, 0.0015, F.px))
        stick(F, lat * ml, EIS_HELL, 537)
        stick(F, kante(z - (z1 - 0.006), 0.0022, F.px), FADEN, 539)
        # Samtband mit Mondstein
        band = kante(z - 1.486, 0.0115, F.px)
        tuch(F, BLAU, band, 0.0030, 0.0005, 541, 0.08)
        F.h += 0.0020 * band
        stick(F, kante(z - 1.4735, 0.0016, F.px) + kante(z - 1.4985, 0.0016, F.px), FADEN, 543)
        rg = np.hypot(X / 0.012, (z - 1.486) / 0.016)
        ring = kante(rg - 0.95, 0.16, 0.0009)
        stick(F, ring, RAND_S, 545)
        gm = 1 - glatt(0.80, 1.0, rg)
        auftragen(F, gm, np.asarray([0.055, 0.280, 0.560], np.float32) * (0.65 + 0.9 * glatt(0.6, 0.0, np.hypot(rg + 0.2, 0.2 * 0)))[..., None], F.h * 0 + 0.0045, 0.06, 0.4)
        dunkel(F, glatt(1.455, 1.430, z) * 0.55, 1.0)
    rohr("kragen", S, ts, 14, auf, z1 - z0, malen, "kopf", umkehren=drehsinn(S, ts), dichte=1.05)


def schaerpe():
    """Blaue Seidenschärpe mit silberner Mondscheibe und Knoten an der Hüfte."""
    S = FORM["rumpf"]
    zs = [0.988, 0.994, 1.012, 1.034, 1.054, 1.066]
    f = reihe(zs, [0.010, 0.024, 0.030, 0.028, 0.026, 0.012])
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        knoten = 0.022 * np.exp(-((w - (math.pi + 1.05)) / 0.22) ** 2) * np.exp(-((z - 1.028) / 0.032) ** 2)
        return rumpfauf(t, w) + f(z) + knoten

    def malen(F):
        z = zs[0] + (zs[-1] - zs[0]) * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        tuch(F, BLAU, None, 0.0028, 0.0005, 551, 0.08)
        F.rau[:] = 0.48 + 0.08 * fbm(F.p, 30, 2, 552)
        # gewickelte Falten
        q = F.y + 0.006 * np.sin(w * 2 + 0.8) + 0.003 * fbm(F.p, 12, 3, 553)
        for y0 in (0.016, 0.036, 0.058, 0.078):
            d = q - y0
            F.h += 0.0042 * glatt(0.0, 0.0015, d) * np.exp(-np.clip(d, 0, 1) * 60)
            dunkel(F, np.exp(-np.abs(d) * 240) * (d < 0.001), 0.65)
        # Silberfäden am Rand
        stick(F, kante(F.y - 0.010, 0.0018, F.px) + kante(F.y - (zs[-1] - zs[0]) + 0.010, 0.0018, F.px), FADEN, 555)
        # Mondscheibe vorne (X = 0 ist vorn)
        y = F.y - (zs[-1] - zs[0]) * 0.5
        r = np.hypot(X, y)
        niete(F, r, 0.033, RAND_S)
        dunkel(F, kante(r - 0.030, 0.0025, F.px), 0.6)
        # Halbmond: Scheibe minus versetzte Scheibe
        m1 = 1 - glatt(0.0215, 0.0235, r)
        m2 = 1 - glatt(0.0175, 0.0195, np.hypot(X - 0.009, y - 0.005))
        mo = np.clip(m1 - m2, 0, 1)
        stick(F, mo, EIS_HELL, 557)
        F.h += 0.0020 * mo
        # Knoten an der linken Hüfte
        kx = (w - (math.pi + 1.05)) * 0.15
        kn = np.exp(-((kx / 0.050) ** 2 + (y / 0.036) ** 2))
        dunkel(F, kn * 0.35, 1.0)
        stick(F, kante(np.hypot(kx, y) - 0.042, 0.0018, F.px) * 0.7, FADEN, 559)
        schmutz(F, -0.10 + 0 * X, (0.10, 0.13, 0.19), 11)
    rohr("schaerpe", S, ts, 18, auf, zs[-1] - zs[0], malen, "rumpf", umkehren=drehsinn(S, ts), dichte=1.0)


# ---------------------------------------------------------------- Arme

def armzeug():
    """Geschlitzter Seidenpuff am Oberarm, silberne Stulpe am Unterarm."""
    S = FORM["arm"]
    xs, f = stufen((0.16, 0.010), (0.230, 0.013), (0.248, 0.012), (0.266, 0.030), (0.300, 0.033), (0.335, 0.031), (0.368, 0.016),
                   (0.385, 0.011), (0.430, 0.010), (0.495, 0.011), (0.503, 0.023), (0.570, 0.023), (0.650, 0.018), (0.735, 0.019), (0.752, 0.026))

    def auf(t, w):
        x = 0.13 + 0.65 * t
        puff = glatt(0.242, 0.262, x) * glatt(0.372, 0.352, x)
        return f(x) + 0.006 * puff * (0.5 + 0.5 * np.cos(w * 9 + 0.5)) + 0.004 * np.exp(-((w - math.pi) / 0.35) ** 2) * glatt(0.50, 0.53, x)

    def malen(F):
        x = 0.16 + 0.592 * F.q
        w = F.u * TAU
        # Seide am Oberarm
        tuch(F, MOND, None, 0.0030, 0.0004, 371, 0.10)
        F.rau[:] = 0.48 + 0.08 * fbm(F.p, 30, 2, 372)
        falten(F, 0.0020, (26, 9, 9), 373)
        # Puff: geschlitzte Bahnen, darunter blauer Samt
        pu = glatt(0.240, 0.256, x) * glatt(0.376, 0.360, x)
        sb = np.abs(((w / TAU * 9 + 0.5) % 1) - 0.5)
        schlitz = (1 - glatt(0.10, 0.19, sb)) * pu * glatt(0.262, 0.276, x) * glatt(0.352, 0.338, x)
        tuch(F, BLAU, schlitz, 0.0028, 0.0005, 375, 0.10)
        F.h -= 0.0030 * schlitz
        stick(F, kante(sb - 0.17, 0.012, 0.01) * pu, FADEN, 376)
        # feine Stickpunkte auf den Puffbahnen
        flocke(F, F.m[0] * 0.5, 0.118, 0.011, 377, w=0.0014, staerke=0.7)
        # silberne Stulpe
        d2 = np.minimum(x - 0.503, 0.752 - x)
        blech(F, d2, SILBER, 0.20, 379, 0.004, 0.009, RAND_S)
        g = np.exp(-(((w - math.pi) * 0.047) / 0.0038) ** 2) * (d2 > 0.012)
        F.h += 0.0032 * g
        F.farbe = misch(F.farbe, np.asarray(RAND_S, np.float32), g * 0.45)
        for sg in (-1, 1):
            gravur(F, (w - math.pi - sg * 0.42) * 0.047, 0.0016, 381 + sg)
        kratzer(F, 20, 5, beulen=5, maske=(d2 > 0.010) * 1.0)
        for x0 in (0.545, 0.612, 0.686):
            riemen(F, x - x0, F.x, 0.0075, BLAU, 0.0036, 383)
            schnalle(F, F.x - F.m[0] * 0.16, x - x0, 0.0085, 0.0095, 0.0022, RAND_S)
        schmutz(F, -0.15 + 0 * x, (0.13, 0.16, 0.22), 13)
    ts = ta(xs)
    rohr("armzeug", S, ts, 13, auf, 0.592, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=1.0)
    starr(0.456, 0.026, 0, "upperarm_l", "lowerarm_l")


def haende():
    handschuh((0.042, 0.050, 0.070), 0.0026)


# ---------------------------------------------------------------- Kopf

def kopf_frost():
    """Kaltes, blasses Gesicht mit eisblauen Augen."""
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
    augen_uv = list(AUGENFELD)

    def malen(F):
        haut = bild_lesen("assassine_haut.jpg")
        c = abtasten(haut, lo[0] + F.x, lo[1] + F.y)
        g = c.mean(-1, keepdims=True)
        F.farbe = ((c * 0.6 + g * 0.4) * np.array([0.40, 0.42, 0.48])).astype(np.float32)
        F.h = 0.0011 * (gauss1(gauss1(g[..., 0], 1, 0, False), 1, 1, False) - g[..., 0].mean()) * 3
        n = fbm(F.p, 90.0, 4, 3)
        for au in augen_uv:
            d = np.hypot((F.x + lo[0] - au[0]) / 0.040, (F.y + lo[1] - au[1]) / 0.034)
            dunkel(F, (1 - glatt(0.35, 1.5, d + 0.35 * n)), 0.62)
        # blasser, kalter Hauch auf Wangen und Lippen
        nd = fbm(F.p, 26.0, 3, 9)
        F.farbe = misch(F.farbe, np.array([0.46, 0.52, 0.62], np.float32), np.clip(nd * 0.5, 0, 1) * 0.30)
        F.farbe *= (1 + 0.16 * n)[..., None]
        F.rau[:] = 0.46 + 0.1 * n
        # feine Frostadern an den Schläfen
        for sg in (-1, 1):
            d = np.hypot((F.x + lo[0] - (0.5 + sg * 0.050)) / 0.05, (F.y - 0.115) / 0.05)
            F.farbe = misch(F.farbe, np.array([0.42, 0.62, 0.82], np.float32), (1 - glatt(0.0, 0.6, d)) * 0.18 * glatt(-0.2, 0.3, fbm(F.p, 55, 3, 11)))
    teil("kopf", V, F_, U, fertig(W_), masse, malen, dichte=0.55)

    v, f, uv, fu = M["auge_v"].astype(float), M["auge_f"], M["auge_uv"], M["auge_fu"]
    m = np.array([v[v[:, 0] > 0].mean(0), v[v[:, 0] < 0].mean(0)])
    ok = [i for i, q in enumerate(f) if v[q][:, 0].mean() > 0 and v[q][:, 1].mean() < m[0][1] - 0.002]
    V, F_, U, _ = netzstueck(ok, v, f, uv, fu, None)
    a = np.array([u for q in U for u in q])
    lo2, hi2 = a.min(0) - 0.01, a.max(0) + 0.01
    U = [[tuple((np.array(u) - lo2) * 0.05) for u in q] for q in U]

    def augen(F):
        F.farbe = abtasten(bild_lesen("assassine_auge.jpg"), lo2[0] + F.x / 0.05, lo2[1] + F.y / 0.05).astype(np.float32) * np.array([0.50, 0.80, 1.05], np.float32)
        F.rau[:] = 0.12
    teil("auge", V, F_, U, fest(len(V), Head=1.0), tuple((hi2 - lo2) * 0.05), augen, spiegeln=True, dichte=0.9)


# ---------------------------------------------------------------- Haar

HC = np.array([0.0, -0.025, 1.742])
HR = (0.100, 0.114, 0.126)


def _haarrand(psi):
    """Winkel vom Scheitel bis zum Haaransatz: vorn klein (Stirn), hinten groß (Nacken)."""
    a = np.abs(psi)
    return 0.775 + 1.05 * glatt(0.30, 1.45, a) + 0.25 * glatt(1.45, 2.55, a)


def haar_mal(F, s=0, farbe=HAAR, hell=HAAR_HELL):
    p = F.p
    st = rausch(np.stack([p[..., 0] * 520, p[..., 1] * 520, p[..., 2] * 9], -1), 1.0, s) * 0.55 + rausch(np.stack([p[..., 0] * 1300 + 3.1, p[..., 1] * 1300, p[..., 2] * 20], -1), 1.0, s + 1) * 0.45
    grob = fbm(np.stack([p[..., 0] * 55, p[..., 1] * 55, p[..., 2] * 3.0], -1), 1.0, 3, s + 2)
    k = np.clip(0.30 + 0.90 * st + 0.35 * grob, 0.0, 1.8)
    c = misch(np.asarray(farbe, np.float32), np.asarray(hell, np.float32), np.clip(k * 0.55, 0, 1))
    c = c * (0.50 + 0.80 * k)[..., None]
    gl = glatt(1.10, 1.72, p[..., 2])
    c = c * (0.76 + 0.30 * gl)[..., None]
    auftragen(F, None, c, 0.0016 * (st - 0.5) + 0.0010 * grob, 0.36 + 0.24 * np.abs(st - 0.5), 0.30)


def haar_kappe():
    """Haube aus langem Silberhaar über dem Schädel, mit Stirnansatz."""
    psis = np.linspace(-math.pi, math.pi, 17)
    fs = np.array([0.03, 0.12, 0.24, 0.37, 0.50, 0.63, 0.76, 0.88, 1.0])
    B = _haarrand(psis)[None, :] * fs[:, None]
    PS = np.broadcast_to(psis[None, :], B.shape)
    r = 0.004
    P = np.stack([(HR[0] + r) * np.sin(B) * np.sin(PS), HC[1] - (HR[1] + r) * np.sin(B) * np.cos(PS), HC[2] + (HR[2] + r) * np.cos(B)], -1)
    b, h = 0.60, 0.42
    v, f, uv = gitter(P, fs, (psis + math.pi) / TAU, b, h, False, False)
    i = 3 * 16 + 4
    if np.cross(v[f[i][1]] - v[f[i][0]], v[f[i][2]] - v[f[i][0]]) @ (v[f[i][0]] - HC) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def lage(u, q):
        ph = -math.pi + u * TAU
        be = _haarrand(ph) * np.interp(q, fs, fs)
        return np.stack([(HR[0] + r) * np.sin(be) * np.sin(ph), HC[1] - (HR[1] + r) * np.sin(be) * np.cos(ph), HC[2] + (HR[2] + r) * np.cos(be)], -1)

    def malen(F):
        haar_mal(F, 601)
    teil("haarkappe", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.0, zusatz={"lage": lage})


def haar_fall():
    """Langer Haarfall von den Schläfen über den Rücken bis zur Mitte des Rückens."""
    a0 = 1.16
    psis = np.linspace(a0, TAU - a0, 15)
    us = np.linspace(0, 1, len(psis))
    ts = np.linspace(0, 1, 8)
    r = 0.004

    def lage(u, q):
        u, q = np.asarray(u, float), np.asarray(q, float)
        ph = a0 + u * (TAU - 2 * a0)
        be = _haarrand(ph)
        ox = (HR[0] + r) * np.sin(be) * np.sin(ph)
        oy = HC[1] - (HR[1] + r) * np.sin(be) * np.cos(ph)
        oz = HC[2] + (HR[2] + r) * np.cos(be)
        tip = 1.10 + 0.055 * np.sin(ph * 2.3 + 0.6) + 0.030 * np.sin(ph * 5.1)
        g = glatt(0.0, 0.42, q)
        x = ox * (1.0 + 0.24 * q)
        y = oy * (1 - g) + (0.150 + 0.042 * q) * g + 0.010 * np.sin(q * 8.0 + ph * 2.4) * q
        z = oz + (tip - oz) * q
        return np.stack([x, y, z], -1)

    P = lage(us[None, :], ts[:, None])
    b, h = 0.62, 0.74
    v, f, uv = gitter(P, ts, us, b, h, False, False)
    i = 2 * (len(psis) - 1) + 4
    if np.cross(v[f[i][1]] - v[f[i][0]], v[f[i][2]] - v[f[i][0]]) @ (v[f[i][0]] - np.array([0.0, 0.06, 1.50])) < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]
    t_of = np.repeat(ts, len(psis))
    alpha = glatt(0.10, 0.62, t_of)
    w = (1 - alpha)[:, None] * fest(len(v), Head=1.0) + alpha[:, None] * koerpergewichte(v, "rumpf")

    def malen(F):
        haar_mal(F, 621)
        # Spitzen dunkler und dünner wirkend
        dunkel(F, glatt(0.86, 1.0, F.q) * 0.45, 1.0)
    teil("haarfall", v, f, uv, fertig(w), (b, h), malen, dichte=0.95, zusatz={"lage": lage})


# ---------------------------------------------------------------- Stoff

def fellkragen():
    """Weißer Fellkragen über den Schultern, mit eisblauem Samtbesatz am Rand."""
    def malen(F, w, s):
        p = F.p
        o = F.x * 0
        zug = 0.012 * rausch(np.stack([F.x * 26, s * 9, o + 3], -1), 1.0, 5)
        str1 = rausch(np.stack([(F.x + zug) * 150, s * 12, o], -1), 1.0, 6)
        haar = 0.55 * rausch(np.stack([(F.x + 1.5 * zug) * 460, s * 22, o], -1), 1.0, 7) + 0.5 * rausch(np.stack([(F.x + 2.0 * zug) * 900, s * 26, o], -1), 1.0, 8)
        grob = fbm(np.stack([F.x * 6, s * 9, o + 1], -1), 1.0, 3, 9)
        k = np.clip(0.32 + 0.55 * str1 + 0.55 * haar + 0.35 * grob, 0.0, 1.6)
        c = misch(np.asarray(FELL_D, np.float32), np.asarray(FELL_H, np.float32), np.clip(k, 0, 1))
        c = c * np.clip(0.50 + 0.85 * k, 0.2, 2.2)[..., None]
        auftragen(F, None, c, 0.0048 * str1 + 0.0024 * haar, 0.90, 0.0)
        # Samtbesatz am Saum (F.y = 0 am Rand)
        rz = 0.030 + 0.010 * fbm(F.p, 40.0, 2, 11)
        band = 1 - glatt(-0.0012, 0.0012, F.y - rz)
        tuch(F, BLAU, band, 0.0028, 0.0005, 13, 0.10)
        F.h = F.h * (1 - band) + 0.0020 * band
        stick(F, kante(F.y - rz - 0.004, 0.0018, F.px), FADEN, 15)
        stick(F, kante(F.y - 0.010, 0.0018, F.px), FADEN, 17)
        flocke(F, F.m[0] * 0.5, 0.105, 0.022, 19, w=0.0018, staerke=0.8)
        flocke(F, F.m[0] * 0.24, 0.085, 0.016, 21, w=0.0016, staerke=0.7)
        flocke(F, F.m[0] * 0.76, 0.085, 0.016, 23, w=0.0016, staerke=0.7)
    ueberwurf(bemalung=malen, auf0=0.034, lang=0.82, name="fellkragen", ss=(0.02, 0.22, 0.45, 0.68, 0.88, 1.0), nw=24,
              form=lambda s, w: 0.016 * s ** 2 + 0.007 * np.sin(8 * w + 1) * s ** 2)


def rock():
    """Volle Seidenschöße mit Samtbesatz, Silberborte und Schneeflockenstickerei."""
    def malen(F):
        t = 1 - F.q
        m0 = F.m[0]
        tuch(F, MOND, None, 0.0034, 0.0005, 601, 0.08)
        F.rau[:] = 0.58 + 0.08 * fbm(F.p, 30, 2, 602)
        n = fbm(np.stack([(F.u - 0.5) * (16.0 - 3.0 * (1 - t)), t * 0.60, t * 0], -1), 1.0, 3, 603)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0090 * k * glatt(0.02, 0.22, t)
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 13, 605)
        d = np.minimum(F.x, m0 - F.x)
        # Samtbesatz an den offenen Vorderkanten
        band = 1 - glatt(0.026, 0.030, d)
        tuch(F, BLAU, band, 0.0030, 0.0005, 607, 0.08)
        F.h += 0.0022 * band
        stick(F, kante(d - 0.032, 0.0022, F.px), FADEN, 609)
        # Stickmuster: Schneeflocken und kleine Sterne
        for i, (cx, cy, r) in enumerate(((0.115, 0.20, 0.024), (0.115, 0.44, 0.019), (0.115, 0.66, 0.022),
                                         (m0 - 0.115, 0.20, 0.024), (m0 - 0.115, 0.44, 0.019), (m0 - 0.115, 0.66, 0.022),
                                         (0.50, 0.33, 0.020), (0.50, 0.58, 0.026), (0.30, 0.48, 0.015), (0.70, 0.48, 0.015))):
            flocke(F, cx, cy, r, 611 + i, w=0.0019, staerke=0.82)
        for xx in (0.20, 0.33, 0.67, 0.80):
            for yy, rr in ((0.72, 0.008), (0.78, 0.006)):
                flocke(F, xx, yy, rr, 631, w=0.0014, staerke=0.7)
        # Saum: Samtband, Silberfaden, Raureif
        b = kante(F.y - 0.030, 0.012, F.px)
        tuch(F, BLAU, b, 0.0030, 0.0005, 641, 0.08)
        F.h += 0.0022 * b
        stick(F, kante(F.y - 0.046, 0.0020, F.px), FADEN, 643)
        rime = 0.5 + 0.5 * fbm(F.p, 22.0, 3, 645)
        F.farbe = misch(F.farbe, np.array([0.52, 0.66, 0.80], np.float32), glatt(0.55, 1.0, t) * 0.35 * rime)
        schmutz(F, 0.45 * glatt(0.60, 1.0, t), (0.12, 0.15, 0.21), 27)
        F.rau = np.clip(F.rau, 0.55, 1)
        saum(F, F.y, 0.060, 647, 7.5)
        for x, y, r, s in ((0.42, 0.10, 0.016, 1), (0.86, 0.12, 0.020, 2), (0.62, 0.07, 0.012, 3)):
            loch(F, x, y, r, 649 + s)
    schoss(malen, z=0.945, auf=0.008, winkel=0.36, lang=0.78, weit=0.145, sp=10, ze=6, masse=(1.60, 0.90), fein=(18, 10), dichte=0.85)


def umhang_weiss():
    """Langer Schneemantel mit großem Froststern, Silberborte und ausgefranstem Saum."""
    def malen(F):
        t = 1 - F.q
        m0 = F.m[0]
        tuch(F, (0.335, 0.385, 0.485), None, 0.0038, 0.0005, 201, 0.10)
        F.rau[:] = 0.60 + 0.08 * fbm(F.p, 30, 2, 202)
        n = fbm(np.stack([(F.u - 0.5) * (7.5 - 2.0 * t), t * 0.55, t * 0], -1), 1.0, 3, 203)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0090 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0030, 11, 205)
        d = np.minimum(F.x, m0 - F.x)
        F.h += 0.002 * (1 - glatt(0.022, 0.026, d))
        # Silberne Stickborte am Rand
        stick(F, kante(d - 0.026, 0.0022, F.px), FADEN, 207)
        stick(F, kante(d - 0.042, 0.0016, F.px), FADEN, 209)
        stick(F, kante(F.y - 0.052, 0.0022, F.px), FADEN, 211)
        stick(F, kante(F.y - 0.068, 0.0016, F.px), FADEN, 213)
        # großes Frostrad auf dem Rücken
        cx, cy = m0 * 0.5, 0.50
        r = np.hypot(F.x - cx, F.y - cy)
        stick(F, kante(r - 0.150, 0.0030, F.px), FADEN, 215)
        stick(F, kante(r - 0.136, 0.0016, F.px), FADEN, 217)
        flocke(F, cx, cy, 0.120, 219, w=0.0034, staerke=0.95)
        for i in range(12):
            a = TAU * i / 12
            flocke(F, cx + math.cos(a) * 0.168, cy + math.sin(a) * 0.168, 0.012, 221, w=0.0018, staerke=0.8)
        for xx, yy, rr in ((0.14, 0.24, 0.018), (0.14, 0.72, 0.016), (m0 - 0.14, 0.24, 0.018), (m0 - 0.14, 0.72, 0.016),
                           (0.26, 0.12, 0.014), (0.58, 0.12, 0.016)):
            flocke(F, xx, yy, rr, 223, w=0.0018, staerke=0.75)
        # Raureif am Saum
        rime = 0.5 + 0.5 * fbm(F.p, 20.0, 3, 225)
        F.farbe = misch(F.farbe, np.array([0.54, 0.68, 0.82], np.float32), glatt(0.62, 1.0, t) * 0.40 * rime)
        schmutz(F, 0.50 * glatt(0.50, 1.0, t) + 0.02, (0.11, 0.14, 0.20), 25)
        F.rau = np.clip(F.rau, 0.55, 1)
        saum(F, F.y, 0.15, 227, 7.5)
        saum(F, d + 0.012, 0.020, 229, 6)
        for x, y, r0, s in ((0.20, 0.30, 0.020, 1), (0.56, 0.23, 0.026, 2), (0.36, 0.25, 0.013, 3), (0.63, 0.38, 0.016, 4)):
            loch(F, x, y, r0, 231 + s)
    umhang(malen, 1.02, (0.205, 0.200), 0.010)


BAU = [("Beinzeug", beinzeug), ("Kniekacheln", knie), ("Schuhwerk", schuhwerk), ("Mieder", mieder), ("Kragen", kragen), ("Schärpe", schaerpe),
       ("Armzeug", armzeug), ("Handschuhe", haende), ("Kopf und Augen", kopf_frost), ("Haarkappe", haar_kappe), ("Haarfall", haar_fall),
       ("Fellkragen", fellkragen), ("Rock", rock), ("Umhang", umhang_weiss)]

start("frost", BAU)
