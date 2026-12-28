"""Aschenhexer (Spielermodell) -> assets/models/hexer/

Aschegraue Kutte mit weitem Überwurf, gehämmerte Bronzemaske, Stola, Zauberbuch und Phiolen, angesengter Umhang.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

KUTTE = (0.045, 0.031, 0.020)
DUNKEL = (0.026, 0.019, 0.014)
ROT = (0.085, 0.012, 0.009)
BRONZE = (0.270, 0.170, 0.070)
MESSING = (0.215, 0.150, 0.070)
KOERPER.update(rumpf=-0.012, arme=0.020, beine=0.032, rock=0.21)


def borte(F, d, l, b, s=0):
    """Mattrote Webborte mit goldenen Zeichen. d = Abstand zur Mittellinie, l = Länge, b = halbe Breite."""
    m = kante(d, b, F.px)
    dunkel(F, (1 - glatt(b, b + 0.007, np.abs(d))) * (1 - m), 0.55)
    tuch(F, ROT, m, 0.0026, 0.0005, 501 + s, 0.25)
    F.h += 0.0018 * m
    ab = glatt(-0.30, 0.15, fbm(F.p, 34.0, 3, 503 + s))
    gold = np.array([0.215, 0.145, 0.060])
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
        # übereinandergeschlagene Vorderteile und Stola
        d = X + 0.42 * (z - 1.18)
        vo = np.abs(X) < 0.25
        F.h += 0.0030 * glatt(-0.001, 0.001, d) * np.exp(-np.clip(d, 0, 1) * 50) * vo
        dunkel(F, np.exp(-np.abs(d) * 260) * (d < 0.001) * vo, 0.6)
        naehte(F, np.where(vo, d - 0.010, 1), z)
        for sg in (-1, 1):
            borte(F, np.where(vo, X - sg * (0.066 + 0.10 * np.clip(z - 1.15, 0, 1)), 1.0), z + 0.3 * sg, 0.030, 3 + sg)
        schmutz(F, 0.05 - 2.0 * (z - 0.845), (0.075, 0.066, 0.056), 9)
    rohr("kutte", S, ts, 18, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.92)


def guertel():
    """Gewickelte Schärpe, darüber ein schmaler Gurt."""
    S = FORM["rumpf"]
    zs = [0.940, 0.944, 0.965, 0.990, 1.012, 1.045, 1.049]
    f = reihe(zs, [0.010, 0.021, 0.026, 0.021, 0.026, 0.022, 0.008])
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpfauf(t, w) + f(z)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        tuch(F, (0.060, 0.013, 0.010), None, 0.0030, 0.0005, 521, 0.35)
        q = F.y + 0.007 * np.sin(F.u * TAU * 2 + 1) + 0.003 * fbm(F.p, 12, 3, 523)
        for y0 in (0.022, 0.046, 0.068, 0.090):
            d = q - y0
            F.h += 0.0040 * glatt(0, 0.0015, d) * np.exp(-np.clip(d, 0, 1) * 70)
            dunkel(F, np.exp(-np.abs(d) * 260) * (d < 0.001), 0.65)
        falten(F, 0.0022, (14, 14, 60), 525)
        y = F.y - 0.050 - 0.010 * np.sin(F.u * TAU)
        riemen(F, y, X, 0.0135, RIEMEN, 0.0050, 527)
        niete(F, np.where(np.abs(X) > 0.07, np.hypot(((X / 0.046) % 1 - 0.5) * 0.046, y), 1), 0.0045, MESSING)
        # runde Gürtelscheibe mit Sonne
        r = np.hypot(X, y)
        a = np.arctan2(y, X)
        niete(F, r, 0.031, BRONZE)
        F.h += 0.0018 * np.cos(a * 8) * glatt(0.012, 0.016, r) * (1 - glatt(0.024, 0.027, r))
        dunkel(F, kante(r - 0.0255, 0.0012, F.px) + kante(r - 0.0125, 0.0012, F.px), 0.7)
        niete(F, r, 0.0095, (0.06, 0.008, 0.006))
        F.met *= glatt(0.008, 0.010, r)
        schmutz(F, -0.10 + 0 * X, s=11)
    rohr("guertel", S, ts, 18, auf, 0.109, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.95)


def buch():
    """Zauberbuch an der linken Hüfte."""
    S = FORM["rumpf"]
    p, n, up = rahmen(S, 0.905, 1.72, 0.030)
    X = np.cross(up, n)
    kipp = math.radians(9)
    X, up = X * math.cos(kipp) + up * math.sin(kipp), up * math.cos(kipp) - X * math.sin(kipp)
    v, f, uv, m = quader(p, X, up, n, 0.128, 0.172, 0.046, 0.97)

    def malen(F):
        x, y = F.x - F.m[0] / 2, F.y - F.m[1] / 2
        innen = np.maximum(np.abs(x) - 0.064, np.abs(y) - 0.086)
        leder(F, (0.062, 0.024, 0.016), None, 0.0007, 0.58, 0.9, 531)
        # Schnitt: Pergamentseiten zwischen den Deckeln
        s = (innen > 0.008) * (innen < 0.038) * (x > -0.064)
        auftragen(F, s * 1.0, np.asarray([0.20, 0.155, 0.095], np.float32) * (0.65 + 0.35 * np.sin(innen * 3200))[..., None] * (1 + 0.4 * fbm(F.p, 60, 3, 7))[..., None], -0.002 + 0.0004 * np.sin(innen * 3200), 0.9, 0.0)
        r = np.hypot(x, y)
        a = np.arctan2(y, x)
        # Beschläge, Rahmen und Sigel
        eck = 1 - glatt(-F.px, F.px, np.maximum(innen, (0.064 - np.abs(x)) + (0.086 - np.abs(y)) - 0.036))
        stahl(F, BRONZE, eck, 0.45, 533)
        F.h += 0.0030 * eck
        naehte(F, np.where(eck > 0.5, 1, innen + 0.012), x + y)
        for d in (r - 0.034, r - 0.027, np.where(r < 0.027, np.abs(np.sin(a * 2.5)) * r - 0.0, 1), np.where(r < 0.045, np.where(r > 0.034, np.abs(np.sin(a * 6)) * r, 1), 1)):
            g = 1 - glatt(0.0008, 0.0020, np.abs(d))
            F.farbe = misch(F.farbe, np.array([0.25, 0.165, 0.065]), g * 0.85)
            F.h -= 0.0010 * g
        for y0 in (-0.050, 0.050):
            riemen(F, np.where(innen < 0.045, y - y0, 1), x, 0.0080, SCHWARZLEDER, 0.003, 535)
        schnalle(F, x - 0.045, y - 0.050, 0.009, 0.0095, 0.0022)
        schnalle(F, x - 0.045, y + 0.050, 0.009, 0.0095, 0.0022)
        schmutz(F, -0.18 - y, s=13)
    teil("buch", v, f, uv, np.repeat(koerpergewichte(p[None], "rumpf"), len(v), 0), m, malen, dichte=1.1)


def phiolen():
    """Drei Glasphiolen und ein Schriftrollenköcher am Gurt."""
    S = FORM["rumpf"]
    st, gw = [], []
    H = 0.118
    #        Höhe, Radius
    prof = [(-0.058, 0.010), (-0.052, 0.0165), (-0.010, 0.0185), (0.012, 0.0100), (0.032, 0.0095), (0.036, 0.0125), (0.050, 0.0110)]
    for i, (w, z, g) in enumerate(((3.92, 0.918, 1.0), (4.17, 0.908, 0.9), (4.42, 0.918, 1.0), (4.85, 0.900, 1.75))):
        p, n, up = rahmen(S, z, w, 0.040 if i < 3 else 0.046)
        X = np.cross(up, n)
        kipp = (0.10, -0.06, 0.12, 0.30)[i]
        X, up = X * math.cos(kipp) + up * math.sin(kipp), up * math.cos(kipp) - X * math.sin(kipp)
        v, f, uv = [], [], []
        for y, r in prof:
            if i == 3:
                r = 0.0135 if y < 0.03 else 0.0155
            for k in range(6):
                a = TAU * k / 6
                v.append(p + up * y * g + (n * math.cos(a) + X * math.sin(a)) * r * (1.25 if i == 3 else 1))
        m = len(prof)
        for a in range(m - 1):
            for k in range(6):
                f.append([a * 6 + k, a * 6 + (k + 1) % 6, (a + 1) * 6 + (k + 1) % 6, (a + 1) * 6 + k])
                u0, u1 = i * 0.115 + k * 0.018 + 0.002, i * 0.115 + (k + 1) * 0.018 + 0.002
                y0, y1 = prof[a][0] + 0.062, prof[a + 1][0] + 0.062
                uv.append([(u0, y0), (u1, y0), (u1, y1), (u0, y1)])
        if np.dot(np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]]), v[f[0][0]] - p) < 0:
            f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]
        st.append((v, f, uv))
        gw.append(koerpergewichte(p[None], "rumpf")[0])

    def malen(F):
        i = np.floor(F.x / 0.115)
        y = F.y - 0.062
        x = F.x - i * 0.115
        glas = (i < 3) * 1.0
        farben = np.array([[0.16, 0.030, 0.008], [0.012, 0.055, 0.050], [0.10, 0.070, 0.012], [0, 0, 0]], np.float32)
        c = farben[np.clip(i, 0, 3).astype(int)]
        fuell = glatt(-0.012, -0.018, y)
        c = np.array([0.030, 0.034, 0.030], np.float32) * (1 - fuell)[..., None] + c * (fuell * (0.7 + 0.5 * glatt(-0.06, -0.02, y)))[..., None]
        auftragen(F, glas, c, 0.0, 0.10, 0.0)
        # Korken mit Wachs, Drahtfassung
        leder(F, (0.11, 0.070, 0.038), glas * (y > 0.034), 0.0006, 0.9, 0.5, 541)
        F.farbe = misch(F.farbe, np.array(ROT), glas * glatt(0.041, 0.043, y + 0.003 * np.sin(x * 260)))
        for y0 in (0.012, 0.026):
            stahl(F, BRONZE, glas * kante(y - y0, 0.0028, F.px), 0.4, 543)
        dr = np.minimum(np.abs(((x / 0.036) % 1) - 0.5) * 0.036, 1)
        stahl(F, BRONZE, glas * (y < 0.012) * (1 - glatt(0.0012, 0.0020, dr)), 0.4, 545)
        stahl(F, BRONZE, glas * (y < -0.050), 0.4, 545)
        # Köcher
        k = (i >= 3) * 1.0
        leder(F, BRAUNLEDER, k, 0.0006, 0.6, 0.9, 547)
        for y0 in (-0.045, 0.028):
            stahl(F, BRONZE, k * kante(y - y0, 0.0050, F.px), 0.45, 549)
            F.h += 0.002 * k * kante(y - y0, 0.0050, F.px)
        naehte(F, np.where(k > 0, x - 0.050, 1), y)
    sammle("phiolen", st, (0.46, H), malen, gw, 1.0)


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
    us = np.array([-1.0, -0.72, -0.50, -0.34, -0.20, -0.085, 0, 0.085, 0.20, 0.34, 0.50, 0.72, 1.0])
    zs = np.array([1.540, 1.572, 1.606, 1.640, 1.668, 1.690, 1.716, 1.745, 1.780])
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
        stahl(F, BRONZE, None, 0.35, 571)
        # Hammerschläge
        q = zellen(F.p, 62.0, 573)
        F.h += 0.0022 * glatt(0.0, 0.6, q)
        F.farbe *= (0.84 + 0.26 * glatt(0.0, 0.45, q))[..., None]
        # Grünspan und Ruß in den Tiefen
        n = fbm(F.p, 28.0, 4, 575)
        F.farbe = misch(F.farbe, np.array([0.030, 0.042, 0.030]), glatt(0.10, 0.55, n) * 0.6)
        F.met *= 1 - 0.6 * glatt(0.10, 0.55, n)
        # gravierte Strahlen auf der Stirn, Tränenlinien unter den Augen
        a = np.arctan2(x, z - 1.722)
        r = np.hypot(x, z - 1.722)
        gr = (1 - glatt(0.0007, 0.0018, np.abs(((a / 0.30 + 0.5) % 1) - 0.5) * 0.30 * r)) * (z > 1.735) * (r < 0.060)
        for k in (0.030, 0.038, 0.046):
            gr = np.maximum(gr, (1 - glatt(0.0007, 0.0017, np.abs(ax - k - 0.10 * (1.680 - z)))) * (z < 1.676) * (z > 1.585 + 0.4 * (k - 0.03)))
        F.h -= 0.0016 * gr
        dunkel(F, gr, 0.75)
        # Augenschlitze und Mund
        au = np.maximum(np.abs(z - 1.6895 - 0.16 * (ax - 0.036)) - 0.0056 * np.sqrt(np.clip(1 - ((ax - 0.037) / 0.024) ** 2, 0, 1)) - 0.0004, np.abs(ax - 0.037) - 0.0235)
        mu = np.maximum(np.abs(z - 1.6045 - 0.9 * ax * ax * -6) - 0.0016, ax - 0.021)
        dunkel(F, np.exp(-np.clip(au, 0, 1) / 0.0055), 0.75)
        for d in (au, mu):
            m = 1 - glatt(-0.0008, 0.0008, d)
            F.farbe = misch(F.farbe, np.array([0.0015, 0.001, 0.001]), m)
            F.h -= 0.006 * m
            F.met *= 1 - m
            F.rau = F.rau + (1 - F.rau) * m
        F.farbe = misch(F.farbe, np.array([0.50, 0.36, 0.17]), np.exp(-(x / 0.0035) ** 2) * (z > 1.632) * (z < 1.700) * 0.5)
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
        tuch(F, np.array(DUNKEL) * 0.8, None, 0.0030, 0.0005, 581, 0.3)
        falten(F, 0.0042, (12, 12, 40), 583)
        dunkel(F, F.q, 0.5)
    ts = tz(zs, 1.46, 1.68)
    rohr("halstuch", S, ts, 12, auf, 0.185, malen, "kopf", umkehren=drehsinn(S, ts), dichte=0.6)


def kapuze():
    def rand(F, s, d):
        borte(F, d - 0.021, F.y, 0.0150, 21)
    haube(DUNKEL, (0.12, 0.09, 0.05), rand)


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
        schmutz(F, 0.02 + 0.2 * s, (0.075, 0.066, 0.056), 7)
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
        schmutz(F, 0.60 * glatt(0.45, 1.0, t), (0.040, 0.035, 0.030), 27)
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
        F.farbe = misch(F.farbe, np.array([0.185, 0.030, 0.018]), m * 0.95)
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


BAU = [("Beinlinge", beinlinge), ("Stiefel", stiefel), ("Kutte", kutte), ("Unterarme", unterarm), ("Handschuhe", haende), ("Ärmel", aermel), ("Schärpe", guertel), ("Zauberbuch", buch),
       ("Phiolen", phiolen), ("Halstuch", halstuch), ("Maske", maske), ("Mantel", mantel), ("Kapuze", kapuze), ("Rock", rock), ("Umhang", angesengter_umhang)]

start("hexer", BAU)
