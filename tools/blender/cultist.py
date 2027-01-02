"""Flammenkultist -> assets/models/cultist/

Tiefrote, angesengte Kutte mit eingebrannten Flammenzeichen und Goldstickerei, Kapuze mit Schatten,
Ledergürtel mit Beuteln und glühenden Amuletten, zerlumpte Glockenärmel, zerfetzte Schöße und Umhang.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

KUTTE = (0.056, 0.015, 0.012)       # tief blutrote Kutte
DUNKEL = (0.031, 0.014, 0.011)      # Futter und Kapuzenschatten
ROT = (0.104, 0.016, 0.011)         # Borten
ASCHE = (0.011, 0.0095, 0.0085)     # verkohlte Stellen
GLUT = (0.42, 0.105, 0.022)         # letzte Glut in den Rissen
GOLD = (0.245, 0.160, 0.060)
EISEN = (0.078, 0.068, 0.060)
LEDER = (0.058, 0.031, 0.020)
ZIER = (0.245, 0.170, 0.075)
BRONZE = (0.270, 0.170, 0.070)
MESSING = (0.215, 0.150, 0.070)
KOERPER.update(rumpf=-0.012, arme=0.022, beine=0.032, rock=0.21)


def borte(F, d, l, b, s=0):
    """Mattrote Webborte mit goldenen Zeichen. d = Abstand zur Mittellinie, l = Länge, b = halbe Breite."""
    m = kante(d, b, F.px)
    dunkel(F, (1 - glatt(b, b + 0.007, np.abs(d))) * (1 - m), 0.55)
    tuch(F, ROT, m, 0.0026, 0.0005, 501 + s, 0.25)
    F.h += 0.0018 * m
    ab = glatt(-0.30, 0.15, fbm(F.p, 34.0, 3, 503 + s))
    gold = np.array(GOLD, np.float32)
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
    # eingebrannte Glutfunken in der Borte
    fu = glatt(0.42, 0.68, fbm(F.p, 46.0, 3, 507 + s)) * m
    F.farbe = misch(F.farbe, np.array(GLUT, np.float32) * 0.6, fu * 0.25)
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


def brand(F, d, breite=0.03, s=0, stark=0.92):
    """Verkohlte Stelle mit glühenden Rissen. d = Abstand zur Kante/Flamme (Meter)."""
    n = fbm(F.p, 30.0, 4, s)
    k = 1 - glatt(0.0, breite, d + 0.35 * breite * n)
    F.farbe = misch(F.farbe, np.array(ASCHE, np.float32), k * stark)
    ri = np.exp(-(np.abs(fbm(F.p, 56.0, 3, s + 3)) / 0.045) ** 2) * k
    F.farbe = misch(F.farbe, np.array(GLUT, np.float32), ri * 0.72)
    F.h -= 0.0009 * k * np.abs(n)
    F.rau = F.rau + (1 - F.rau) * k * 0.4
    return k


def flammenzeichen(F, X, z, z0, b, h, s=0, farbe=None, stark=0.88):
    """Flammenzunge an fester Stelle: X/z = Lage auf dem Teil (Meter), z0 = unteres Ende, b/h = Breite/Höhe."""
    farbe = np.array(GOLD if farbe is None else farbe, np.float32)
    x = X / b
    y = (z - z0) / h
    yc = np.clip(y, 0, 1)
    sway = 0.40 * np.sin(yc * 4.4 + s * 1.3) * yc
    w = 0.92 * (1 - yc) ** 0.62 + 0.10
    d = np.abs(x - sway) - w
    m = (1 - glatt(-0.14, 0.14, d)) * (y > 0.0) * (y < 1.02)
    # innere Zunge aussparen
    w2 = 0.30 * (1 - yc) ** 0.7 + 0.03
    inn = (1 - glatt(-0.12, 0.12, np.abs(x - sway * 0.82) - w2)) * (y > 0.10) * (y < 0.80)
    m = m * (1 - inn * 0.92)
    F.farbe = misch(F.farbe, np.array([0.022, 0.010, 0.008], np.float32), m * 0.65)
    F.farbe = misch(F.farbe, farbe, m * stark)
    F.h += 0.0016 * m
    F.met *= 1 - 0.6 * m
    return m


# ---------------------------------------------------------------- Beine

def beinlinge():
    """Schmale Beinlinge im Ton der Kutte, damit sie unter dem Rock nicht auffallen."""
    S = FORM["bein"]
    ts = tb([0.930, 0.80, 0.68, 0.59, 0.545, 0.505, 0.455, 0.41])

    def malen(F):
        tuch(F, np.array(KUTTE) * 0.85, None, 0.0034, 0.0005, 505, 0.2)
        falten(F, 0.0045, (12, 12, 34), 507)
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
        tuch(F, KUTTE, None, 0.0036, 0.0006, 511, 0.2)
        n = fbm(np.stack([np.sin(w) * 1.5, np.cos(w) * 1.5, z * 1.1], -1), 3.0, 3, 513)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0060 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0020, (16, 16, 30), 515)
        # übereinandergeschlagene Vorderteile und Borten
        d = X + 0.42 * (z - 1.18)
        vo = np.abs(X) < 0.25
        F.h += 0.0030 * glatt(-0.001, 0.001, d) * np.exp(-np.clip(d, 0, 1) * 50) * vo
        dunkel(F, np.exp(-np.abs(d) * 260) * (d < 0.001) * vo, 0.6)
        naehte(F, np.where(vo, d - 0.010, 1), z)
        for sg in (-1, 1):
            borte(F, np.where(vo, X - sg * (0.066 + 0.10 * np.clip(z - 1.15, 0, 1)), 1.0), z + 0.3 * sg, 0.030, 3 + sg)
        # eingebrannte Flammenzeichen auf Brust und Rücken
        for X0, zb, bb, hh, s0 in ((0.0, 1.13, 0.085, 0.25, 1), (-0.125, 1.17, 0.052, 0.16, 5), (0.125, 1.17, 0.052, 0.16, 9),
                                   (0.0, 1.14, 0.080, 0.24, 13), (-0.13, 1.19, 0.050, 0.15, 17), (0.13, 1.19, 0.050, 0.15, 21)):
            flammenzeichen(F, X, z, zb, bb, hh, s0)
        # angesengter unterer Rand
        brand(F, z - 0.878 - 0.016 * np.sin(w * 3) - 0.010 * fbm(F.p, 36, 2, 3), 0.040, 531)
        schmutz(F, 0.05 - 2.0 * (z - 0.845), (0.050, 0.034, 0.028), 9)
    rohr("kutte", S, ts, 18, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.92)


def guertel():
    """Breiter Ledergurt mit Eisenschnalle und haengenden Glutamuletten."""
    S = FORM["rumpf"]
    zs = [0.940, 0.944, 0.965, 0.990, 1.012, 1.045, 1.049]
    f = reihe(zs, [0.010, 0.021, 0.026, 0.021, 0.026, 0.022, 0.008])
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpfauf(t, w) + f(z)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        y = F.y - F.m[1] / 2
        leder(F, LEDER, None, 0.0006, 0.55, 0.9, 91)
        naehte(F, np.abs(y) - 0.019, X)
        q = ((X / 0.052) % 1 - 0.5) * 0.052
        niete(F, np.where(np.abs(X) > 0.08, np.hypot(q, y), 1), 0.0050, ZIER)
        # eiserne Schnalle vorn
        schnalle(F, X, y, 0.026, 0.027, 0.0045, (0.20, 0.185, 0.16))
        # Haengende Amulette: Lederschnur mit Scheibe, in der eine Glut steckt
        for x0, r in ((-0.145, 0.0135), (-0.100, 0.0095), (0.130, 0.0115), (0.172, 0.0085), (0.046, 0.0105), (-0.048, 0.0080)):
            yy = y + 0.010
            schnur = (1 - glatt(-0.0012, 0.0012, np.abs(X - x0) - 0.0016)) * (yy > -0.024) * (yy < 0.002)
            dunkel(F, schnur, 0.7)
            sd = np.hypot(X - x0, yy) - r
            m = 1 - glatt(-0.0016, 0.0016, sd)
            ring = 1 - glatt(-0.004, 0.0, sd + r * 0.35)
            col = np.array(ZIER, np.float32) * (1 - ring)[..., None] + np.array(GLUT, np.float32) * ring[..., None]
            auftragen(F, m, col, F.h * 0.3 + 0.0032 * np.sqrt(np.clip(1 - (sd / r + 0.2) ** 2, 0, 1)), 0.4, 0.75)
        schmutz(F, -0.10 + 0 * X, s=11)
    rohr("guertel", S, ts, 18, auf, 0.109, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.95)


def beutel():
    """Lederne Guerteltasche mit kleinem Riemen und Schnalle."""
    S = FORM["rumpf"]
    p, n, up = rahmen(S, 0.925, 1.15, 0.020)
    X = np.cross(up, n)
    v, f, uv, masse = quader(p, X, up, n, 0.100, 0.115, 0.042, 0.86)

    def malen(F):
        x, y = F.x - F.m[0] / 2, F.y - F.m[1] / 2
        leder(F, LEDER, None, 0.0006, 0.60, 0.9, 101)
        d = np.maximum(np.abs(x) - 0.047, np.abs(y) - 0.054)
        naehte(F, d + 0.004, x + y)
        F.farbe = misch(F.farbe, np.array(LEDER) * 2.0 + 0.02, (1 - glatt(0.0, 0.004, np.abs(d))) * 0.5)
        ky = y - (0.004 + 0.36 * np.abs(x))
        dunkel(F, np.exp(-np.clip(-ky, 0, 1) * 160) * (ky < 0), 0.75)
        F.h += 0.0030 * glatt(-0.001, 0.001, ky)
        naehte(F, ky - 0.006, x)
        riemen(F, x, y + 0.030, 0.0085, (0.040, 0.030, 0.022), 0.003, 103)
        schnalle(F, x, y - 0.006, 0.011, 0.009, 0.0022, ZIER)
        schmutz(F, -0.1 - y * 4, s=11)
    sammle("beutel", [(v, f, uv)], masse, malen, [koerpergewichte(p[None], "rumpf")[0]], 0.8)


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
        tuch(F, KUTTE, None, 0.0036, 0.0006, 551, 0.2)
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
        F.farbe = misch(F.farbe, np.array(DUNKEL) * 0.35, innen)
        # angesengter Rand und ausgerissene Loecher am Aermel
        brand(F, np.abs(d) + 0.002 + 0.012 * np.sin(w * 3) + 0.008 * fbm(F.p, 34, 2, 7), 0.028, 559)
        for xh, yh, rh, s0 in ((0.30, 0.06, 0.020, 1), (0.52, 0.11, 0.014, 2)):
            loch(F, xh, yh, rh, 563 + s0)
        schmutz(F, np.where(d > 0, 0.30 - 5.0 * np.abs(d), -1), (0.050, 0.043, 0.036), 13)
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
        tuch(F, BINDE, None, 0.0030, 0.0005, 561, 0.5)
        q = ((x + 0.018 * F.u) / 0.018) % 1
        F.h += 0.0026 * q
        dunkel(F, np.exp(-q * 9), 0.6)
        schmutz(F, 0.15 + 0 * x, (0.05, 0.043, 0.036), 5)
        m = (x > 0.7300) * 1.0
        stahl(F, BRONZE, m, 0.45, 563)
        g = np.abs(np.sin(F.x * 160)) * (np.abs(x - 0.745) < 0.007)
        F.h += m * 0.0012 * g
        dunkel(F, m * (1 - glatt(0.0, 0.0012, np.abs(np.abs(x - 0.745) - 0.0085))), 0.6)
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
        stahl(F, EISEN, None, 0.88, 571)
        # Hammerschläge und Ruß
        q = zellen(F.p, 62.0, 573)
        F.h += 0.0022 * glatt(0.0, 0.6, q)
        F.farbe *= (0.84 + 0.26 * glatt(0.0, 0.45, q))[..., None]
        n = fbm(F.p, 26.0, 4, 575)
        k = glatt(0.05, 0.55, n)
        F.farbe = misch(F.farbe, np.array(ASCHE, np.float32) * 1.6, k * 0.75)
        F.met *= 1 - 0.55 * k
        # eingebranntes Flammenzeichen auf der Stirn
        fl = flammenzeichen(F, x, z, 1.728, 0.040, 0.050, 577, GOLD, 0.85)
        # Glutfäden in den Rissen der Wangen
        ri = np.exp(-(np.abs(fbm(F.p, 52.0, 3, 579)) / 0.05) ** 2) * glatt(1.60, 1.64, z) * (1 - glatt(1.71, 1.74, z)) * glatt(0.25, 0.6, np.abs(w))
        F.farbe = misch(F.farbe, np.array(GLUT, np.float32), ri * 0.55)
        # Augenschlitze und Mund klaffen dunkel, von innen glimmt es
        au = np.maximum(np.abs(z - 1.6895 - 0.16 * (ax - 0.036)) - 0.0056 * np.sqrt(np.clip(1 - ((ax - 0.037) / 0.024) ** 2, 0, 1)) - 0.0004, np.abs(ax - 0.037) - 0.0235)
        mu = np.maximum(np.abs(z - 1.6045 + 0.0009 * ax * 0.0) - 0.0022, ax - 0.023)
        for j, d in enumerate((au, mu)):
            m = 1 - glatt(-0.0010, 0.0010, d)
            inn = 1 - glatt(0.0, 0.0055, d)
            F.farbe = misch(F.farbe, np.array([0.002, 0.001, 0.001]), m * (1 - inn * 0.55))
            F.farbe = misch(F.farbe, np.array(GLUT, np.float32), inn * (0.75 if j == 0 else 0.6))
            F.h -= 0.006 * m
            F.met *= 1 - m
            F.rau = F.rau + (1 - F.rau) * m
        kratzer(F, 14, 11, (0.010, 0.035))
        dunkel(F, glatt(0.65, 1.0, np.abs(F.u * 2 - 1)), 0.75)
        dunkel(F, glatt(1.745, 1.785, z), 0.65)
    teil("maske", v, f, uv, fest(len(v), Head=1.0), (b, h), malen, dichte=1.45, zusatz={"lage": lambda u, q: maskenpunkt(zs[0] + q * (zs[-1] - zs[0]), u * 2 - 1)})


def halstuch():
    """Dunkles Tuch um Hals und Kopf: füllt die Kapuze hinter der Maske."""
    S = FORM["hals"]
    zs = [1.470, 1.500, 1.545, 1.60, 1.655]

    def auf(t, w):
        z = 1.46 + 0.22 * t
        return 0.034 * (1 - glatt(1.49, 1.56, z)) * glatt(0.25, 0.65, vorn(w)) + 0.008 - 0.022 * glatt(1.56, 1.62, z) * glatt(0.6, 0.9, vorn(w))

    def malen(F):
        tuch(F, np.array(DUNKEL) * 0.55, None, 0.0030, 0.0005, 581, 0.3)
        falten(F, 0.0042, (12, 12, 40), 583)
        dunkel(F, F.q, 0.5)
    ts = tz(zs, 1.46, 1.68)
    rohr("halstuch", S, ts, 12, auf, 0.185, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.6)


def kapuze():
    def rand(F, s, d):
        borte(F, d - 0.021, F.y, 0.0150, 21)
        # angesengte Spitze des Zipfels
        brand(F, 0.44 - F.y - 0.05 * (1 - np.abs(s)) + 0.015 * fbm(F.p, 34, 2, 5), 0.035, 23, 0.8)
    haube(np.array(KUTTE) * 0.90, (0.105, 0.070, 0.040), rand)


def mantel():
    """Langer Überwurf mit roter Borte, bis über die Oberarme."""
    def malen(F, w, s):
        tuch(F, DUNKEL, None, 0.0038, 0.0006, 591, 0.2)
        n = fbm(np.stack([np.sin(w) * 1.3, np.cos(w) * 1.3, s * 0.35], -1), 3.2, 3, 593)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0075 * k * glatt(0.05, 0.4, s)
        F.farbe *= (1 + 0.34 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 22, 595)
        borte(F, F.y - 0.034, F.x, 0.0175, 31)
        naehte(F, F.y - 0.010, F.x)
        # angesengter Saum mit Glutrissen
        brand(F, F.y - 0.004 + 0.012 * np.sin(w * 5) + 0.008 * fbm(F.p, 30, 2, 5), 0.030, 37, 0.85)
        schmutz(F, 0.02 + 0.2 * s, (0.050, 0.036, 0.030), 7)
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
        tuch(F, KUTTE, None, 0.0040, 0.0006, 601, 0.2)
        fallfalten(F, F.u - 0.5, 19, t * 0.55, 0.0095, 603, glatt(0.0, 0.12, t) * 1.0, 0.36)
        falten(F, 0.0026, 13, 605)
        d = np.minimum(F.x, F.m[0] - F.x)
        borte(F, d - 0.040, F.y + 0.15 * (F.u > 0.5), 0.030, 41)
        naehte(F, d - 0.004, F.y)
        for u0 in (0.24, 0.41, 0.59, 0.76):
            naehte(F, (F.u - u0) * F.m[0], F.y)
        # geflickte Stelle
        q = np.maximum(np.abs(F.x - 0.52) / 0.060, np.abs(F.y - 0.34) / 0.070)
        m = 1 - glatt(0.98, 1.02, q)
        tuch(F, (0.052, 0.044, 0.036), m, 0.0032, 0.0006, 607, 0.4)
        F.h += 0.0016 * m
        naehte(F, (q - 0.90) * 0.06, F.x + F.y, 1.0, 0.012)
        # grosse Flammenzeichen auf den Schößen (vorn und hinten)
        zr = 0.985 - 0.80 * (1 - F.q) + 0.0 * F.x
        # F.y ist die Höhe im Feld (0 unten am Saum, bis ~0.80 oben)
        for X0, yb, bb, hh, s0 in ((0.30, 0.14, 0.050, 0.24, 31), (0.86, 0.15, 0.050, 0.23, 37), (0.58, 0.12, 0.042, 0.19, 41)):
            y = (F.y - yb) / hh
            x = (F.x - X0) / bb
            yc = np.clip(y, 0, 1)
            sway = 0.40 * np.sin(yc * 4.4 + s0 * 1.3) * yc
            wf = 0.92 * (1 - yc) ** 0.62 + 0.10
            dd = np.abs(x - sway) - wf
            mf = (1 - glatt(-0.14, 0.14, dd)) * (y > 0) * (y < 1.02)
            w2 = 0.30 * (1 - yc) ** 0.7 + 0.03
            inn = (1 - glatt(-0.12, 0.12, np.abs(x - sway * 0.82) - w2)) * (y > 0.10) * (y < 0.80)
            mf = mf * (1 - inn * 0.92)
            F.farbe = misch(F.farbe, np.array([0.022, 0.010, 0.008], np.float32), mf * 0.62)
            F.farbe = misch(F.farbe, np.array(GOLD, np.float32), mf * 0.86)
            F.h += 0.0016 * mf
        schmutz(F, 0.60 * glatt(0.45, 1.0, t), (0.040, 0.035, 0.030), 27)
        brand(F, F.y - 0.03 + 0.018 * np.sin(F.x * 90) + 0.012 * fbm(F.p, 34, 2, 5), 0.050, 619, 0.9)
        glut(F, F.y - 0.02, 609)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.075, 611, 7.0)
        for x, y, r, s in ((0.66, 0.15, 0.018, 1), (1.22, 0.17, 0.022, 2)):
            loch(F, x, y, r, 613 + s)
    schoss(malen, z=0.985, auf=0.016, winkel=0.17, lang=0.80, weit=0.185, sp=10, ze=6, masse=masse, fein=(18, 10), dichte=0.72)


def angesengter_umhang():
    def malen(F):
        t = 1 - F.q
        tuch(F, DUNKEL, None, 0.0040, 0.0006, 621, 0.35)
        fallfalten(F, F.u - 0.5, 8, t * 0.5, 0.0085, 623)
        falten(F, 0.0030, 11, 625)
        # Aschekreis als Zeichen, fast verblasst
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
        F.farbe = misch(F.farbe, np.array([0.115, 0.016, 0.010]), m * 0.95)
        gl = np.exp(-(d / 0.006) ** 2) * glatt(-0.30, 0.20, fbm(F.p, 26.0, 4, 77) + 0.05)
        F.farbe = misch(F.farbe, np.array(GLUT, np.float32) * 0.7, gl * (1 - m) * 0.35)
        e = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.014, 0.018, e))
        naehte(F, e - 0.016, F.y)
        schmutz(F, 0.25 * glatt(0.4, 0.9, t), (0.045, 0.040, 0.035), 25)
        brand(F, F.y - 0.05 + 0.020 * np.sin(F.x * 80) + 0.014 * fbm(F.p, 32, 2, 5), 0.060, 627, 0.9)
        glut(F, F.y - 0.06, 627)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.19, 629, 8.5)
        saum(F, e + 0.010, 0.022, 631, 6)
        for x, y, r0, s in ((0.18, 0.26, 0.026, 1), (0.55, 0.22, 0.030, 2), (0.40, 0.27, 0.014, 3), (0.66, 0.36, 0.018, 4)):
            loch(F, x, y, r0, 633 + s)
    umhang(malen, 0.74, (0.180, 0.150), 0.004)


BAU = [("Beinlinge", beinlinge), ("Stiefel", stiefel), ("Kutte", kutte), ("Unterarme", unterarm), ("Handschuhe", haende), ("Ärmel", aermel), ("Gürtel", guertel),
       ("Beutel", beutel), ("Halstuch", halstuch), ("Maske", maske), ("Mantel", mantel), ("Kapuze", kapuze), ("Rock", rock), ("Umhang", angesengter_umhang)]

start("cultist", BAU)
