"""Glockenpriester -> assets/models/priest/

Schmutzig-weißes Gewand mit vergilbten Borten, Sackhaube über dem Gesicht, schwere Kette mit
Bronzeglöckchen um den Hals, weite Ärmel, Seilschärpe, zerschlissene Schöße und Umhang.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

GEWAND = (0.335, 0.305, 0.255)     # schmutziges Leinen
GEWAND_D = (0.185, 0.165, 0.135)    # Schatten und Futter
BORTE = (0.270, 0.195, 0.075)       # vergilbte Goldborte
BORTE_D = (0.095, 0.068, 0.030)
SACK = (0.230, 0.205, 0.160)        # Sackhaube
ASCH = (0.070, 0.062, 0.050)        # Ruß
GLOCKE = (0.300, 0.215, 0.085)      # Bronzeglöckchen
KETTE = (0.150, 0.135, 0.105)
SCHWARZ = (0.014, 0.012, 0.011)
BRONZE = (0.270, 0.170, 0.070)
MESSING = (0.215, 0.150, 0.070)
KOERPER.update(rumpf=-0.014, arme=0.028, beine=0.034, rock=0.21)


def borte(F, d, l, b, s=0):
    """Mattrote Webborte mit goldenen Zeichen. d = Abstand zur Mittellinie, l = Länge, b = halbe Breite."""
    m = kante(d, b, F.px)
    dunkel(F, (1 - glatt(b, b + 0.007, np.abs(d))) * (1 - m), 0.55)
    tuch(F, BORTE, m, 0.0026, 0.0005, 501 + s, 0.45)
    F.h += 0.0018 * m
    ab = glatt(-0.30, 0.15, fbm(F.p, 34.0, 3, 503 + s))
    gold = np.array(BORTE_D, np.float32)
    # ausgewaschene Stellen und Ruß
    wasch = glatt(0.15, 0.55, fbm(F.p, 24.0, 4, 505 + s))
    F.farbe = misch(F.farbe, np.array(GEWAND, np.float32) * 0.9, m * wasch * 0.55)
    r = kante(np.abs(d) - b * 0.82, b * 0.07 + 0.0004, F.px)
    takt = b * 2.1
    i = np.floor(l / takt)
    q, y = (l / takt - i - 0.5) * takt / b, d / b
    # je Feld ein anderes Zeichen aus Strichen und Bögen
    a = np.mod(np.sin(i * 12.9898 + s) * 43758.5453, 1.0)
    z = np.minimum(np.abs(np.hypot(q, y) - 0.42), np.maximum(np.abs(q - (a - 0.5) * 0.5), np.abs(y) - 0.60))
    z = np.minimum(z, np.maximum(np.abs(y + (a - 0.5) * 0.9 + 0.6 * q * np.sign(a - 0.5)), np.abs(q) - 0.55))
    r = np.maximum(r, 1 - glatt(0.055, 0.11 + F.px / b * 0.6, z))
    F.farbe = misch(F.farbe, gold, r * m * ab * 0.80)
    F.h += 0.0006 * r * m * ab
    # vergilbte Flecken in der Borte
    fl = glatt(0.35, 0.65, fbm(F.p, 50.0, 3, 507 + s)) * m
    F.farbe = misch(F.farbe, np.array(ASCH, np.float32), fl * 0.4)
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
    farbe = GEWAND_D if farbe is None else farbe
    q = np.maximum(np.abs(F.x - x) / b, np.abs(F.y - y) / h)
    m = 1 - glatt(0.95, 1.02, q + 0.05 * fbm(F.p, 55, 2, s))
    tuch(F, farbe, m, 0.0032, 0.0006, s, 0.4)
    F.h += 0.0014 * m
    naehte(F, (q - 0.90) * min(b, h), F.x + F.y, 1.0, 0.011)
    return m


def ruß(F, d, breite=0.05, s=0, stark=0.8):
    """Ruß-/Schmutzrand. d = Abstand nach innen (Meter)."""
    n = fbm(F.p, 28.0, 4, s)
    k = 1 - glatt(0.0, breite, d + 0.35 * breite * n)
    F.farbe = misch(F.farbe, np.array(ASCH, np.float32), k * stark)
    F.rau = F.rau + (1 - F.rau) * k * 0.5
    return k


# ---------------------------------------------------------------- Beine

def beinlinge():
    """Schmale Beinlinge im Ton der Kutte, damit sie unter dem Rock nicht auffallen."""
    S = FORM["bein"]
    ts = tb([0.930, 0.80, 0.68, 0.59, 0.545, 0.505, 0.455, 0.41])

    def malen(F):
        tuch(F, np.array(GEWAND_D), None, 0.0034, 0.0005, 505, 0.2)
        falten(F, 0.0045, (12, 12, 34), 507)
        schmutz(F, 0.20 - 0.3 * F.q, (0.09, 0.08, 0.065), 5)
    rohr("beinlinge", S, ts, 9, lambda t, w: 0.003 + 0.010 * glatt(0.12, 0.35, t), 0.52, malen, "bein", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.6)


# ---------------------------------------------------------------- Rumpf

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
        tuch(F, GEWAND, None, 0.0036, 0.0006, 511, 0.25)
        n = fbm(np.stack([np.sin(w) * 1.5, np.cos(w) * 1.5, z * 1.1], -1), 3.0, 3, 513)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0060 * k
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0020, (16, 16, 30), 515)
        # übereinandergeschlagene Vorderteile mit vergilbter Borte
        d = X + 0.42 * (z - 1.18)
        vo = np.abs(X) < 0.25
        F.h += 0.0030 * glatt(-0.001, 0.001, d) * np.exp(-np.clip(d, 0, 1) * 50) * vo
        dunkel(F, np.exp(-np.abs(d) * 260) * (d < 0.001) * vo, 0.6)
        naehte(F, np.where(vo, d - 0.010, 1), z)
        for sg in (-1, 1):
            borte(F, np.where(vo, X - sg * (0.066 + 0.10 * np.clip(z - 1.15, 0, 1)), 1.0), z + 0.3 * sg, 0.030, 3 + sg)
        # Stockflecken, Wachsflecke und Ruß an den Schultern
        fl = glatt(0.18, 0.58, fbm(F.p, 13.0, 4, 519))
        F.farbe = misch(F.farbe, np.array([0.165, 0.125, 0.055], np.float32), fl * 0.42 * (1 - vo * 0.5))
        ruß(F, 1.445 - z - 0.03 * (1 - np.abs(X) / 0.28), 0.09, 521, 0.55)
        # Flicken
        fleck(F, F.m[0] * 0.72, 0.30, 0.050, 0.045, GEWAND_D, 523)
        fleck(F, F.m[0] * 0.30, 0.42, 0.040, 0.036, GEWAND_D, 527)
        # Seilschärpe liegt darüber (guertel), hier nur der Saum
        naehte(F, F.y - 0.010, X)
        schmutz(F, 0.05 - 2.2 * (z - 0.845), (0.070, 0.062, 0.050), 9)
    rohr("kutte", S, ts, 18, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.92)


def guertel():
    """Dicke Seilschärpe mit Knoten vorn und zwei herabhängenden Enden."""
    S = FORM["rumpf"]
    zs = [0.940, 0.944, 0.965, 0.990, 1.012, 1.045, 1.049]
    f = reihe(zs, [0.010, 0.021, 0.026, 0.021, 0.026, 0.022, 0.008])
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpfauf(t, w) + f(z)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        tuch(F, (0.165, 0.130, 0.082), None, 0.0030, 0.0005, 521, 0.35)
        # Seilwicklungen: schräge Stränge mit Furchen
        q = (F.y + 0.016 * np.sin(w * 2 + 1) + (X * 0.45)) / 0.022
        ph = q - np.floor(q)
        F.h += 0.0042 * (1 - ph * 0.7) * (ph > 0.05)
        dunkel(F, np.exp(-ph * 11) * (ph < 0.30), 0.6)
        F.farbe *= (1 + 0.22 * np.sin(ph * TAU))[..., None]
        # Knoten vorn: dicker Wulst mit Schleife
        d = np.hypot(X / 0.048, (F.y - 0.055) / 0.036)
        kn = 1 - glatt(0.55, 1.05, d + 0.25 * fbm(F.p, 40, 2, 3))
        F.h += 0.012 * kn * (1 - 0.35 * d)
        F.farbe = misch(F.farbe, np.array([0.205, 0.165, 0.105], np.float32), kn * 0.55)
        dunkel(F, (1 - glatt(0.0, 0.09, np.abs(d - 0.72))) * kn, 0.35)
        # zwei Strangenden hängen herunter (links und rechts unter dem Knoten)
        for sx in (-1, 1):
            xx = X - sx * 0.036 - 0.008 * np.sin(F.y * 70 * sx)
            str = kante(xx, 0.010, F.px) * (F.y > 0.016) * (F.y < 0.098)
            tuch(F, (0.150, 0.118, 0.074), str, 0.0026, 0.0005, 525 + sx, 0.4)
            F.h += 0.0040 * str * (1 + 0.2 * np.sin(F.y * 190))
            dunkel(F, kante(np.abs(xx) - 0.010, 0.0016, F.px) * (F.y > 0.016) * (F.y < 0.098), 0.5)
        schmutz(F, -0.10 + 0 * X, s=11)
    rohr("guertel", S, ts, 18, auf, 0.109, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.95)


def glockenkette():
    """Schwere Kette um Hals und Brust mit haengenden Bronzegloeckchen."""
    S = FORM["rumpf"]
    st, gw = [], []
    prof = [(-0.004, 0.0045), (-0.008, 0.010), (-0.016, 0.013), (-0.026, 0.016), (-0.038, 0.019),
            (-0.048, 0.023), (-0.054, 0.028), (-0.057, 0.031), (-0.054, 0.030)]
    H = 0.060
    plätze = [(0.30, 1.395), (1.10, 1.375), (2.10, 1.390), (3.15, 1.365), (4.20, 1.390), (5.15, 1.375), (5.85, 1.398)]
    for w, z in plätze:
        p, n, up = rahmen(S, z, w, 0.030)
        X = np.cross(up, n)
        # leichte Neigung nach außen
        n2 = n
        v, f, uv = [], [], []
        for y, r in prof:
            for k in range(8):
                a = TAU * k / 8
                v.append(p + up * (y - 0.006) + (X * math.cos(a) + n2 * math.sin(a)) * r)
        m = len(prof)
        for a in range(m - 1):
            for k in range(8):
                f.append([a * 8 + k, a * 8 + (k + 1) % 8, (a + 1) * 8 + (k + 1) % 8, (a + 1) * 8 + k])
                u0, u1 = k / 8.0, (k + 1) / 8.0
                y0, y1 = (prof[a][0] + 0.060) / 0.125, (prof[a + 1][0] + 0.060) / 0.125
                uv.append([(u0, y0), (u1, y0), (u1, y1), (u0, y1)])
        # Oese oben
        q0 = p + up * 0.004
        for k in range(4):
            for r in (0.003, 0.008):
                pass
        st.append((v, f, uv))
        gw.append(koerpergewichte(p[None], "rumpf")[0])

    def malen(F):
        y = F.y
        i = np.floor(F.x * 8.0)
        x = (F.x * 8.0 - i - 0.5) * 0.062
        stahl(F, GLOCKE, None, 0.55, 541)
        # Grünspan und Schatten in den Falten
        n = fbm(F.p, 40.0, 4, 543)
        F.farbe = misch(F.farbe, np.array([0.040, 0.055, 0.038], np.float32), glatt(0.1, 0.6, n) * 0.55)
        F.met *= 1 - 0.55 * glatt(0.1, 0.6, n)
        # profiliertes Band am Rand und Glockenbuckel
        for y0 in (0.086, 0.104, 0.118):
            g = kante(y - y0, 0.0016, F.px)
            F.h += 0.0016 * g
            F.farbe = misch(F.farbe, np.array([0.36, 0.27, 0.11], np.float32), g * 0.5)
        g = kante(y - 0.062, 0.010, F.px)
        F.farbe = misch(F.farbe, np.array([0.34, 0.25, 0.10], np.float32), g * 0.35)
        # Klöppel lugt unten heraus
        kl = (y > 0.026) * (y < 0.052) * (np.abs(x) < 0.008)
        dunkel(F, kl, 0.55)
        stahl(F, (0.11, 0.09, 0.06), kl * 1.0, 0.8, 545)
        # Oese
        oe = np.hypot(x, (y - 0.122) / 1.6) < 0.007
        stahl(F, GLOCKE, oe * 1.0, 0.6, 547)
        schmutz(F, 0.02 + 0 * y, (0.06, 0.05, 0.04), 549)
    sammle("glocken", st, (0.062, 0.13), malen, gw, 1.1)


# ---------------------------------------------------------------- Arme

def aermel():
    """Weiter Glockenärmel; der Rand ist nach innen umgeschlagen, damit man nicht hindurchsieht."""
    S = FORM["arm"]
    # Lage, Auftrag, wie stark der Ärmel nach unten hängt
    r = [(0.160, 0.013, 0.0), (0.24, 0.017, 0.003), (0.33, 0.019, 0.010), (0.42, 0.020, 0.018), (0.50, 0.021, 0.036), (0.58, 0.026, 0.072), (0.655, 0.030, 0.118), (0.700, 0.033, 0.145), (0.692, 0.026, 0.130), (0.610, 0.006, 0.010)]
    n = 12
    ws = np.linspace(0, TAU, n + 1)
    P = []
    for i, (x, a, h) in enumerate(r):
        unten = np.clip(np.cos(ws), 0, 1) ** 1.4
        wo = 0.004 * np.sin(3 * ws + x * 45) * glatt(0.25, 0.5, x) * (i < 8)
        P.append(S(np.full(n + 1, ta(x)), ws, a + h * unten + wo) + np.array([[0.020 * u * (i in (7, 8)), 0, 0] for u in unten]))
    P = np.array(P)
    b = 0.50
    ys = np.r_[0, np.cumsum([math.hypot(r[i + 1][0] - r[i][0], (r[i + 1][2] - r[i][2]) * 0.5) for i in range(len(r) - 1)])]
    H = float(ys[-1])
    v, f, uv = gitter(P, ys / H, ws / TAU, b, H, True, drehsinn(S, [0.1, 0.4]))
    rand = float(ys[7])

    def malen(F):
        w = F.u * TAU
        d = rand - F.y
        x = 0.16 + F.y
        tuch(F, GEWAND, None, 0.0036, 0.0006, 551, 0.25)
        n1 = fbm(np.stack([np.sin(w) * 1.1, np.cos(w) * 1.1, x * 2.4], -1), 3.0, 3, 553)
        k = 1 - 2 * np.abs(n1)
        F.h += 0.0065 * k
        F.farbe *= (1 + 0.34 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0020, 24, 555)
        borte(F, d - 0.026, F.x, 0.021, 9)
        naehte(F, F.x - b * 0.02, F.y)
        # Bänder um den Oberarm
        for x0 in (0.330, 0.352):
            riemen(F, x - x0 - 0.006 * np.sin(w), F.x, 0.0075, RIEMEN, 0.0034, 557)
        innen = glatt(-0.001, -0.006, d)
        F.farbe = misch(F.farbe, np.array(GEWAND_D) * 0.55, innen)
        # Flicken am Oberarm, Wachs- und Rußrand am Aermelmund
        fleck(F, 0.115, 0.30, 0.036, 0.042, GEWAND_D, 553)
        ruß(F, -d + 0.006 + 0.012 * fbm(F.p, 30, 2, 7), 0.045, 559, 0.55)
        schmutz(F, np.where(d > 0, 0.30 - 5.0 * np.abs(d), -1), (0.070, 0.062, 0.050), 13)
    gw = koerpergewichte(v, "arm")
    for i, k in enumerate(KNOCHEN):       # der Ärmel folgt dem Unterarm, nicht der Hand
        if k.endswith("_l") and k.split("_")[0] in ("hand", "index", "thumb", "middle", "ring", "pinky"):
            gw[:, IDX["lowerarm_l"]] += gw[:, i]
            gw[:, i] = 0
    teil("aermel", v, f, uv, fertig(gw), (b, H), malen, spiegeln=True, dichte=0.88)


def unterarm():
    """Verbundene Unterarme im Ärmel, Armreif am Handgelenk."""
    S = FORM["arm"]
    xs = [0.60, 0.68, 0.728, 0.732, 0.756, 0.760]
    f = reihe(xs, [0.007, 0.007, 0.008, 0.013, 0.013, 0.004])
    ts = ta(xs)

    def malen(F):
        x = 0.60 + 0.16 * F.q
        tuch(F, GEWAND_D, None, 0.0030, 0.0005, 561, 0.5)
        q = ((x + 0.018 * F.u) / 0.018) % 1
        F.h += 0.0026 * q
        dunkel(F, np.exp(-q * 9), 0.6)
        schmutz(F, 0.15 + 0 * x, (0.05, 0.043, 0.036), 5)
    rohr("unterarm", S, ts, 8, lambda t, w: f(0.13 + 0.65 * t), 0.16, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.85)


def haende():
    handschuh((0.050, 0.036, 0.027), 0.0026)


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


def maske():
    zs = np.array([1.540, 1.572, 1.606, 1.640, 1.668, 1.690, 1.716, 1.745, 1.780])
    us = np.array([-1.0, -0.72, -0.50, -0.34, -0.20, -0.085, 0, 0.085, 0.20, 0.34, 0.50, 0.72, 1.0])
    P = np.array([maskenpunkt(z, us) for z in zs])
    P[0] += np.array([0, 0.030, 0.004])
    b, h = 0.30, 0.260
    v, f, uv = gitter(P, (zs - zs[0]) / (zs[-1] - zs[0]), (us + 1) / 2, b, h, False, False)
    i = 4 * 12 + 6
    if np.cross(v[f[i][1]] - v[f[i][0]], v[f[i][2]] - v[f[i][0]])[1] > 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        z = zs[0] + F.q * (zs[-1] - zs[0])
        w = (F.u * 2 - 1) * MW
        x = 0.088 * np.sin(w)
        ax = np.abs(x)
        # grober Sack (Jute): starke Faser, grobe Webart
        tuch(F, SACK, None, 0.0052, 0.0009, 571, 0.55, 0.7)
        falten(F, 0.0022, (15, 15, 45), 573)
        n = fbm(F.p, 22.0, 4, 575)
        F.farbe *= (1 + 0.18 * n)[..., None]
        # grobe Mittelnaht ueber das Gesicht, mit Stichen
        naehte(F, x, z, 1.0, 0.016, (0.085, 0.070, 0.050))
        F.h += 0.0022 * (1 - glatt(0.004, 0.010, np.abs(x)))
        # eingesetzte Stoffstücke (Augenloecher)
        for sx in (-1, 1):
            xe = (x - sx * 0.036) / 0.026
            ze = (z - 1.686) / 0.017
            d = np.hypot(xe, ze)
            m = 1 - glatt(0.80, 1.0, d + 0.22 * fbm(F.p, 60, 2, 577))
            # ausgefranster Rand um das Loch
            rand = 1 - glatt(0.0, 0.30, np.abs(d - 1.0) + 0.25 * fbm(F.p, 70, 2, 579))
            F.farbe = misch(F.farbe, np.array([0.060, 0.050, 0.036], np.float32), rand * 0.6)
            F.farbe = misch(F.farbe, np.array(SCHWARZ, np.float32), m)
            F.h -= 0.004 * m
            F.rau = F.rau + (1 - F.rau) * m
        # Mundloch als eingerissener Schlitz
        dm = np.maximum(np.abs(z - 1.602) - 0.0035, ax - 0.024)
        mm = 1 - glatt(-0.0015, 0.0015, dm + 0.0015 * fbm(F.p, 66, 2, 581))
        F.farbe = misch(F.farbe, np.array(SCHWARZ, np.float32), mm)
        F.h -= 0.003 * mm
        # durchscheinende Flicken und Flecken
        fl = glatt(0.25, 0.60, fbm(F.p, 16.0, 4, 583))
        F.farbe = misch(F.farbe, np.array([0.135, 0.110, 0.070], np.float32), fl * 0.40)
        # Senkfalten vom Kinn
        falten(F, 0.0030, (7, 7, 60), 585)
        schmutz(F, 0.20 + 0.2 * (1 - F.q), (0.060, 0.052, 0.040), 587)
    teil("maske", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.45, zusatz={"lage": lambda u, q: maskenpunkt(zs[0] + q * (zs[-1] - zs[0]), u * 2 - 1)})


def halstuch():
    """Dunkles Tuch um Hals und Kopf: füllt die Kapuze hinter der Maske."""
    S = FORM["hals"]
    zs = [1.470, 1.500, 1.545, 1.60, 1.655]

    def auf(t, w):
        z = 1.46 + 0.22 * t
        return 0.034 * (1 - glatt(1.49, 1.56, z)) * glatt(0.25, 0.65, vorn(w)) + 0.008 - 0.022 * glatt(1.56, 1.62, z) * glatt(0.6, 0.9, vorn(w))

    def malen(F):
        tuch(F, np.array(SCHWARZ), None, 0.0030, 0.0005, 581, 0.3)
        falten(F, 0.0042, (12, 12, 40), 583)
        dunkel(F, F.q, 0.5)
    ts = tz(zs, 1.46, 1.68)
    rohr("halstuch", S, ts, 12, auf, 0.185, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.6)


def kapuze():
    def rand(F, s, d):
        # grober umgenaehter Rand, kein Gold
        naehte(F, d - 0.020, F.y, 1.0, 0.015, (0.085, 0.070, 0.050))
        F.farbe = misch(F.farbe, np.array([0.11, 0.09, 0.065], np.float32), (1 - glatt(0.0, 0.010, d)) * 0.5)
        # geflickte Stelle
        fleck(F, F.m[0] * 0.35, 0.26, 0.045, 0.050, np.array(SACK) * 0.75, 23)
    haube(np.array(SACK) * 0.92, (0.105, 0.085, 0.062), rand)


def mantel():
    """Langer Überwurf mit roter Borte, bis über die Oberarme."""
    def malen(F, w, s):
        tuch(F, GEWAND, None, 0.0038, 0.0006, 591, 0.3)
        n = fbm(np.stack([np.sin(w) * 1.3, np.cos(w) * 1.3, s * 0.35], -1), 3.2, 3, 593)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0075 * k * glatt(0.05, 0.4, s)
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 22, 595)
        borte(F, F.y - 0.034, F.x, 0.0175, 31)
        naehte(F, F.y - 0.010, F.x)
        fl = glatt(0.2, 0.6, fbm(F.p, 15.0, 4, 597))
        F.farbe = misch(F.farbe, np.array([0.150, 0.120, 0.055], np.float32), fl * 0.35)
        ruß(F, -F.y + 0.012 + 0.012 * fbm(F.p, 30, 2, 7), 0.07, 599, 0.55)
        schmutz(F, 0.02 + 0.25 * s, (0.070, 0.062, 0.050), 7)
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
    masse = (1.75, 0.82)

    def malen(F):
        t = 1 - F.q
        tuch(F, GEWAND, None, 0.0040, 0.0006, 601, 0.3)
        fallfalten(F, F.u - 0.5, 19, t * 0.55, 0.0095, 603, glatt(0.0, 0.12, t) * 1.0, 0.34)
        falten(F, 0.0026, 13, 605)
        d = np.minimum(F.x, F.m[0] - F.x)
        borte(F, d - 0.040, F.y + 0.15 * (F.u > 0.5), 0.030, 41)
        naehte(F, d - 0.004, F.y)
        for u0 in (0.24, 0.41, 0.59, 0.76):
            naehte(F, (F.u - u0) * F.m[0], F.y)
        # Stopfen: vergilbte Flecken, Ruß am Saum
        fl = glatt(0.15, 0.60, fbm(F.p, 12.0, 4, 617))
        F.farbe = misch(F.farbe, np.array([0.150, 0.118, 0.052], np.float32), fl * 0.42)
        # aufgenaehter Flicken
        fleck(F, 0.62, 0.40, 0.060, 0.070, GEWAND_D, 607)
        fleck(F, 1.20, 0.26, 0.045, 0.052, GEWAND_D, 609)
        schmutz(F, 0.50 * glatt(0.40, 1.0, t), (0.065, 0.058, 0.046), 27)
        ruß(F, F.y - 0.02 + 0.03 * np.sin(F.x * 70) + 0.02 * fbm(F.p, 30, 2, 5), 0.075, 619, 0.75)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.085, 611, 7.0)
        for x, y, r, s0 in ((0.66, 0.15, 0.018, 1), (1.22, 0.17, 0.022, 2), (0.95, 0.33, 0.013, 3)):
            loch(F, x, y, r, 613 + s0)
    schoss(malen, z=0.985, auf=0.016, winkel=0.19, lang=0.82, weit=0.190, sp=10, ze=6, masse=masse, fein=(18, 10), dichte=0.72)


def angesengter_umhang():
    def malen(F):
        t = 1 - F.q
        tuch(F, np.array(GEWAND_D) * 0.95, None, 0.0040, 0.0006, 621, 0.4)
        fallfalten(F, F.u - 0.5, 8, t * 0.5, 0.0085, 623)
        falten(F, 0.0030, 11, 625)
        # verblasstes Glockenzeichen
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
        F.farbe = misch(F.farbe, np.array([0.230, 0.165, 0.062]), m * 0.80)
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


BAU = [("Beinlinge", beinlinge), ("Stiefel", stiefel), ("Kutte", kutte), ("Unterarme", unterarm), ("Handschuhe", haende), ("Ärmel", aermel), ("Seilschärpe", guertel),
       ("Glockenkette", glockenkette), ("Halstuch", halstuch), ("Maske", maske), ("Mantel", mantel), ("Kapuze", kapuze), ("Rock", rock), ("Umhang", angesengter_umhang)]

start("priest", BAU)
