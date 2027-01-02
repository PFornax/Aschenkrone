"""Klagender Schemen (Gegner) -> assets/models/wraith/

Schwebende, verhüllte Klagegestalt: langer Schleier über Kopf und Rücken, zerrissenes Leichentuch
über den Schultern, weite Ärmel, langer zerfetzter Rock und langer Umhang als Stoff für ClothSim.
Läuft mit Spell_Simple_Idle / Walk_Formal; das Spiel legt eine geisterhafte Hülle darüber.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

TUCH = (0.205, 0.225, 0.250)            # fahles Graublau
TUCH_HELL = (0.265, 0.285, 0.310)
TUCH_DUNKEL = (0.060, 0.070, 0.085)
HAUT = (0.150, 0.165, 0.190)
KORDEL = (0.085, 0.092, 0.105)
KOERPER.update(rumpf=-0.006, arme=0.018, beine=0.028, rock=0.16)


def fallfalten(F, u, f, laengs, staerke, s, stark=1.0, dunkler=0.32):
    n = fbm(np.stack([u * f, laengs, laengs * 0], -1), 1.0, 3, s)
    k = 1 - 2 * np.abs(n)
    F.h += staerke * k * stark
    F.farbe *= (1 + dunkler * np.clip(k, -1, 1) * stark)[..., None]


def wasser(F, s=0):
    """Nasse Flecken und altes Blut am Saum."""
    n = glatt(0.15, 0.65, fbm(F.p, 9.0, 4, s) + 0.3 * fbm(F.p, 30.0, 2, s + 3))
    F.farbe = misch(F.farbe, np.array(TUCH_DUNKEL, np.float32), n * 0.45)
    F.rau = F.rau - 0.25 * n


# ---------------------------------------------------------------- Beine

def beinlinge():
    S = FORM["bein"]
    ts = tb([0.930, 0.80, 0.68, 0.59, 0.545, 0.505, 0.455, 0.41])

    def malen(F):
        tuch(F, np.array(TUCH) * 0.55, None, 0.0034, 0.0005, 505, 0.2)
        falten(F, 0.0045, (12, 12, 34), 507)
    rohr("beinlinge", S, ts, 9, lambda t, w: 0.003 + 0.010 * glatt(0.12, 0.35, t), 0.52, malen, "bein", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.6)


# ---------------------------------------------------------------- Kleid

def kleid():
    """Eng anliegendes Leichentuch bis zur Hüfte, vorne zerrissen."""
    S = FORM["rumpf"]
    ts = tz([0.845, 0.92, 0.985, 1.05, 1.12, 1.20, 1.29, 1.36, 1.42], *RZ)
    H = 1.42 - 0.845

    def auf(t, w):
        return rumpfauf(t, w) + 0.004 + 0.003 * np.sin(5 * w + 1)

    def malen(F):
        z = 0.845 + H * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        tuch(F, TUCH, None, 0.0036, 0.0006, 511, 0.15, alt=0.65)
        n = fbm(np.stack([np.sin(w) * 1.5, np.cos(w) * 1.5, z * 1.1], -1), 3.0, 3, 513)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0055 * k
        F.farbe *= (1 + 0.30 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0020, (16, 16, 30), 515)
        # übereinanderfallende Vorderbahn mit Riss
        d = X + 0.36 * (z - 1.16)
        vo = np.abs(X) < 0.24
        F.h += 0.0028 * glatt(-0.001, 0.001, d) * np.exp(-np.clip(d, 0, 1) * 50) * vo
        dunkel(F, np.exp(-np.abs(d) * 260) * (d < 0.001) * vo, 0.6)
        naehte(F, np.where(vo, d - 0.010, 1), z)
        # ausgefranster breiter Saum
        ris = z - (0.905 + 0.030 * np.sin(X * 60 + 0.7) + 0.025 * fbm(F.p, 30.0, 2, 3))
        F.farbe = misch(F.farbe, np.array(TUCH_DUNKEL) * 0.7, (1 - glatt(0.0, 0.030, ris)) * 0.7)
        for x0 in (-0.080, 0.080):
            naehte(F, X - x0, z)
        schmutz(F, 0.22 - 2.2 * (z - 0.845), (0.090, 0.096, 0.104), 9)
        wasser(F, 9)
    rohr("kleid", S, ts, 18, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.92)


def schaerpe():
    """Gewickelter Stoffgürtel mit langen herabhängenden Enden."""
    S = FORM["rumpf"]
    zs = [0.940, 0.944, 0.965, 0.990, 1.012, 1.045, 1.049]
    f = reihe(zs, [0.010, 0.021, 0.026, 0.021, 0.026, 0.022, 0.008])
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpfauf(t, w) + f(z)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        tuch(F, TUCH_DUNKEL, None, 0.0030, 0.0005, 521, 0.30)
        q = F.y + 0.007 * np.sin(F.u * TAU * 2 + 1) + 0.003 * fbm(F.p, 12, 3, 523)
        for y0 in (0.022, 0.046, 0.068, 0.090):
            d = q - y0
            F.h += 0.0040 * glatt(0, 0.0015, d) * np.exp(-np.clip(d, 0, 1) * 70)
            dunkel(F, np.exp(-np.abs(d) * 260) * (d < 0.001), 0.65)
        falten(F, 0.0022, (14, 14, 60), 525)
        y = F.y - 0.050 - 0.010 * np.sin(F.u * TAU)
        riemen(F, y, X, 0.0135, KORDEL, 0.0050, 527)
        niete(F, np.where(np.abs(X) > 0.07, np.hypot(((X / 0.046) % 1 - 0.5) * 0.046, y), 1), 0.0045, (0.22, 0.22, 0.24))
        schmutz(F, -0.10 + 0 * X, (0.080, 0.085, 0.092), 11)
    rohr("schaerpe", S, ts, 18, auf, 0.109, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.95)


def schaerpenenden():
    """Zwei lange, zerrissene Stoffenden, die von der Schärpe vorn herabhängen."""
    S = FORM["rumpf"]
    V, F_, U, W = [], [], [], []
    for k, (w0, zc, ln, br) in enumerate(((3.55, 0.95, 0.52, 0.085), (3.85, 0.94, 0.44, 0.070))):
        p, n, up = rahmen(S, zc, w0, 0.020)
        X = np.cross(up, n)
        # Bahn: 6 Reihen nach unten, leicht nach vorn ausgestellt
        rows = 7
        cols = 3
        for i in range(rows):
            t = i / (rows - 1)
            for j in range(cols):
                u = j / (cols - 1) - 0.5
                q = p + X * u * br * (0.9 + 0.35 * t) + up * (-ln * t) + n * (0.012 * t + 0.010 * math.sin(t * 3.0 + k))
                V.append(q)
                w = koerpergewichte(np.array([q]), "rumpf")[0]
                W.append(w)
        for i in range(rows - 1):
            for j in range(cols - 1):
                a = i * cols + j
                F_.append([a, a + 1, a + cols + 1, a + cols])
                t0, t1 = i / (rows - 1) * ln, (i + 1) / (rows - 1) * ln
                u0, u1 = j / (cols - 1) * br, (j + 1) / (cols - 1) * br
                U.append([(u0, t0), (u1, t0), (u1, t1), (u0, t1)])

    def malen(F):
        # F.x quer (0..2*br), F.y Länge nach unten; zwei Bahnen hintereinander im Feld
        tuch(F, TUCH_DUNKEL, None, 0.0034, 0.0005, 531, 0.2)
        fallfalten(F, F.u, 9, F.q * 1.4, 0.0040, 533)
        falten(F, 0.0022, 18, 535)
        schmutz(F, 0.2 + F.q * 0.4, (0.080, 0.084, 0.090), 537)
        wasser(F, 539)
        # zerrissenes Ende
        zack = 0.060 * (0.45 + 0.6 * np.clip(fbm(np.stack([F.x * 30.0, F.y * 2.0, F.x * 0], -1), 1.0, 4, 541), -0.6, 0.9))
        ende = (F.y - (F.m[1] - 0.10 - zack))
        F.a *= glatt(-0.002, 0.002, ende)
        dunkel(F, 1 - glatt(0.0, 0.040, ende), 0.35)
        naehte(F, np.abs(F.x - F.m[0] * 0.5) - 0.070, F.y)
    teil("schaerpenenden", np.array(V), F_, U, fertig(np.array(W)), (0.34, 0.56), malen, dichte=0.75, fransen=True)


# ---------------------------------------------------------------- Arme

def aermel():
    """Weite, zerlumpte Glockenärmel im Grau des Leichentuchs."""
    S = FORM["arm"]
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
        tuch(F, TUCH, None, 0.0036, 0.0006, 551, 0.15, alt=0.6)
        n1 = fbm(np.stack([np.sin(w) * 1.1, np.cos(w) * 1.1, x * 2.4], -1), 3.0, 3, 553)
        k = 1 - 2 * np.abs(n1)
        F.h += 0.0062 * k
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0020, 24, 555)
        naehte(F, F.x - b * 0.02, F.y)
        for x0 in (0.330, 0.352):
            riemen(F, x - x0 - 0.006 * np.sin(w), F.x, 0.0075, KORDEL, 0.0034, 557)
        innen = glatt(-0.001, -0.006, d)
        F.farbe = misch(F.farbe, np.array(TUCH_DUNKEL) * 0.5, innen)
        schmutz(F, np.where(d > 0, 0.30 - 5.0 * np.abs(d), -1), (0.070, 0.076, 0.084), 13)
        wasser(F, 559)
        # ausgefranste Kante (Alpha)
        zack = 0.055 * (0.45 + 0.65 * np.clip(fbm(np.stack([F.u * 26.0, F.y * 3.0, F.u * 0], -1), 1.0, 4, 561), -0.5, 0.9))
        F.a *= glatt(-0.002, 0.002, d - zack)
        dunkel(F, 1 - glatt(0.0, 0.035, d - zack), 0.35)
    gw = koerpergewichte(v, "arm")
    for i, k in enumerate(KNOCHEN):
        if k.endswith("_l") and k.split("_")[0] in ("hand", "index", "thumb", "middle", "ring", "pinky"):
            gw[:, IDX["lowerarm_l"]] += gw[:, i]
            gw[:, i] = 0
    teil("aermel", v, f, uv, fertig(gw), (b, H), malen, spiegeln=True, dichte=0.88, fransen=True)


def unterarm():
    """Schmale, blasse Unterarme in Tuchbinden."""
    S = FORM["arm"]
    xs = [0.56, 0.66, 0.728, 0.732, 0.756, 0.760]
    f = reihe(xs, [0.006, 0.006, 0.007, 0.012, 0.012, 0.004])
    ts = ta(xs)

    def malen(F):
        x = 0.56 + 0.20 * F.q
        tuch(F, TUCH_HELL, None, 0.0030, 0.0005, 561, 0.25, alt=0.55)
        q = ((x + 0.018 * F.u) / 0.022) % 1
        F.h += 0.0028 * q
        dunkel(F, np.exp(-q * 9), 0.55)
        naehte(F, (q - 0.5) * 0.022, F.x)
        # ausgefranste Binden
        F.a *= glatt(0.0, 0.20, q) * 0.6 + 0.4
        schmutz(F, 0.15 + 0 * x, (0.07, 0.075, 0.08), 5)
    rohr("unterarm", S, ts, 8, lambda t, w: f(0.13 + 0.65 * t), 0.20, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.85, fransen=True)


def haende():
    handschuh((0.145, 0.160, 0.190), 0.0026)


# ---------------------------------------------------------------- Kopf und Schleier

def spitze():
    """Spitzes, verhülltes Haupt: die Haube schließt über dem Gesicht zu einer leeren Bahre."""
    S = FORM["haube"]
    zs = np.array([1.440, 1.52, 1.58, 1.64, 1.69, 1.727, 1.757, 1.781, 1.806, 1.830, 1.843])
    luecke = reihe([1.40, 1.46, 1.53, 1.585, 1.64, 1.69, 1.725, 1.752, 1.775, 1.795, 1.9], [1.0, 0.82, 0.62, 0.60, 0.58, 0.52, 0.42, 0.28, 0.12, 0.0, 0.0])
    nu = 14
    U1 = np.linspace(-1, 1, nu + 1)
    U1 = np.sign(U1) * np.abs(U1) ** 0.9

    def ort(u, z, tief=0.0):
        g = luecke(z)
        w = TAU + u * (math.pi - g) * (1 - 0.04 * tief)
        rand = glatt(0.55, 1.0, np.abs(u))
        oben = glatt(1.64, 1.76, z) * (1 - glatt(1.79, 1.85, z))
        a = 0.020 + (0.026 + 0.010 * glatt(0.55, 0.1, np.abs(u))) * (1 - glatt(1.46, 1.58, z)) + rand * (0.014 + 0.034 * oben) + 0.014 * (1 - np.abs(u)) * glatt(1.62, 1.74, z) * (1 - glatt(1.78, 1.86, z))
        a = a + 0.004 * np.sin(u * 9 + z * 40) * (1 - glatt(1.60, 1.75, z))
        a = a - 0.028 * tief
        return S(tz(z, 1.48, 1.875), w, a)
    Us = np.concatenate([[U1[0]], U1, [U1[-1]]])
    tf = np.concatenate([[1.0], np.zeros(nu + 1), [1.0]])
    P = np.stack([ort(Us, np.full_like(Us, z), tf) for z in zs])
    for i in range(len(zs)):
        P[i, :, 1] += 0.035 * glatt(1.77, 1.85, zs[i])
    P[-1] = P[-1].mean(0) + (P[-1] - P[-1].mean(0)) * 0.05 + np.array([0, 0.012, 0.006])
    n = P.shape[1]
    xs = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[4], axis=0), axis=-1))])
    ys = (zs - zs[0]) / (zs[-1] - zs[0])
    v, f, uv = gitter(P, ys, xs / xs[-1], xs[-1], 0.44, False, True)
    k = glatt(1.50, 1.60, v[:, 2])
    un = koerpergewichte(v, "schulter")
    q = un * (1 - k)[:, None]
    q[:, IDX["Head"]] += k

    def lage(u, qq):
        s = np.interp(u, xs / xs[-1], Us)
        return ort(s, zs[0] + qq * (zs[-1] - zs[0]))

    def malen(F):
        tuch(F, TUCH, None, 0.0036, 0.0005, 31, 0.2, alt=0.6)
        s = np.interp(F.u, xs / xs[-1], Us)
        falten(F, 0.0046, (9, 9, 5), 41)
        falten(F, 0.0026, (24, 24, 12), 43)
        # Öffnung: tiefer Schatten, dahinter nur Dunkelheit
        d = (1 - np.abs(s)) * 0.26
        F.farbe = misch(F.farbe, np.array([0.010, 0.012, 0.018], np.float32), (1 - glatt(0.0, 0.030, d)) * 0.92)
        F.h += 0.0022 * (1 - glatt(0.014, 0.018, d))
        naehte(F, d - 0.0165, F.y)
        naehte(F, s * 0.26, F.y)
        F.farbe = misch(F.farbe, np.array(TUCH_HELL, np.float32), (1 - glatt(0.0, 0.010, d)) * 0.45)
        # Stickmuster am Schleierrand
        for k0, r in ((0.10, 0.0), (0.16, 0.0)):
            rr = np.abs(d - k0)
            mm = (1 - glatt(0.0016, 0.0032, rr)) * glatt(0.05, 0.25, 0.5 + 0.5 * np.sin(F.y * 70.0))
            F.farbe = misch(F.farbe, np.array([0.085, 0.095, 0.115], np.float32), mm * 0.55)
        schmutz(F, 0.10 - F.q * 0.35, (0.080, 0.086, 0.095), 5)
        wasser(F, 7)
    teil("schleierhaube", v, f, uv, fertig(q), (xs[-1], 0.44), malen, dichte=0.95, zusatz={"lage": lage})


def schleier():
    """Langer Schleier vom Hinterkopf über den Rücken bis über die Hüfte, unten zerfetzt."""
    ze, sp = 12, 7
    P = np.zeros((ze, sp, 3))
    for i in range(ze):
        t = i / (ze - 1)
        z = 1.78 - 0.86 * t
        breit = 0.095 + 0.11 * t ** 0.8
        for j in range(sp):
            k = j / (sp - 1) * 2 - 1
            x = k * breit + 0.012 * math.sin(t * 6.0 + k * 2.0)
            # folgt dem Rücken mit Abstand: oben am Kopf, unten weiter hinten
            y = 0.055 + 0.105 * t ** 0.7 + 0.030 * (1 - k * k) * t + 0.012 * math.sin(k * 3.0 + 1.0) * t
            P[i, j] = (x, y, z)
    P[0, :, 1] = 0.060 + 0.012 * (1 - (np.linspace(-1, 1, sp)) ** 2)
    v, f, uv = gitter(P, np.linspace(0, 1, ze), np.linspace(0, 1, sp), 0.42, 0.90, False, False)
    # außen = vom Rücken weg zeigen
    i = 5 * (sp - 1) + 3
    if np.cross(v[f[i][1]] - v[f[i][0]], v[f[i][2]] - v[f[i][0]])[1] < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]

    def malen(F):
        t = F.q                                     # 0 oben, 1 unten
        tuch(F, TUCH, None, 0.0034, 0.0005, 71, 0.15, alt=0.65)
        fallfalten(F, F.u - 0.5, 13, t * 0.7, 0.0065, 73, glatt(0.0, 0.20, t) + 0.15, 0.30)
        falten(F, 0.0022, 22, 75)
        d = np.minimum(F.x, F.m[0] - F.x)
        naehte(F, d - 0.016, F.y)
        naehte(F, d - 0.030, F.y)
        # dunkle Stickborte mit Zeichen
        b = kante(d - 0.060, 0.020, F.px)
        F.farbe = misch(F.farbe, np.array([0.070, 0.080, 0.100], np.float32), b * 0.65)
        zei = glatt(0.55, 0.80, 0.5 + 0.5 * np.sin(F.y * 120.0 + 1.0 * np.sin(d * 180.0)))
        F.farbe = misch(F.farbe, np.array(TUCH_HELL) * 0.9, b * zei * 0.50)
        F.h += 0.0012 * b * zei
        schmutz(F, 0.35 * glatt(0.45, 1.0, t) + 0.03, (0.080, 0.086, 0.096), 77)
        wasser(F, 79)
        # zerfetzter Saum und Risse
        zack = 0.14 * (0.42 + 0.72 * np.clip(fbm(np.stack([F.x * 26.0, F.y * 2.2, F.x * 0], -1), 1.0, 4, 81), -0.5, 0.9))
        ende = F.y - (F.m[1] - 0.05 - zack)
        F.a *= glatt(-0.002, 0.002, ende)
        dunkel(F, 1 - glatt(0.0, 0.06, ende), 0.35)
        for x, y, r0, s in ((0.16, 0.52, 0.022, 1), (0.30, 0.66, 0.028, 2), (0.23, 0.44, 0.013, 3)):
            loch(F, x, y, r0, 83 + s)
    gw = fertig(koerpergewichte(v, "alles"))
    kopf = glatt(1.62, 1.76, v[:, 2])
    gw = gw * (1 - kopf)[:, None]
    gw[:, IDX["Head"]] += kopf
    teil("schleier", v, f, uv, fertig(gw), (0.42, 0.90), malen, dichte=0.85, fransen=True,
         zusatz={"lage": lambda u, q: np.stack([(u - 0.5) * (0.19 + 0.22 * q), 0.055 + 0.16 * q ** 0.7 + 0.05 * (1 - (2 * u - 1) ** 2) * q, 1.78 - 0.86 * q], -1)})


def schultertuch():
    """Zerrissenes Leichentuch über Schultern und Oberarme."""
    def malen(F, w, s):
        tuch(F, TUCH, None, 0.0038, 0.0006, 591, 0.15, alt=0.65)
        n = fbm(np.stack([np.sin(w) * 1.3, np.cos(w) * 1.3, s * 0.35], -1), 3.2, 3, 593)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0072 * k * glatt(0.05, 0.4, s)
        F.farbe *= (1 + 0.32 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 22, 595)
        naehte(F, F.y - 0.012, F.x)
        naehte(F, F.y - 0.026, F.x)
        X = (F.u - 0.5) * 1.15
        for sx in (-1, 1):
            r = np.hypot(X - sx * 0.046, F.y - 0.215)
            niete(F, r, 0.0155, (0.26, 0.27, 0.30))
            niete(F, r, 0.0062, (0.055, 0.060, 0.075))
        schmutz(F, 0.02 + 0.2 * s, (0.080, 0.086, 0.094), 7)
        wasser(F, 97)
        # zerrissener Saum
        zack = 0.11 * (0.45 + 0.65 * np.clip(fbm(np.stack([F.x * 28.0, F.y * 3.0, F.x * 0], -1), 1.0, 4, 99), -0.5, 0.9))
        ende = F.y - (F.m[1] - 0.02 - zack)
        F.a *= glatt(-0.002, 0.002, ende)
        dunkel(F, 1 - glatt(0.0, 0.045, ende), 0.35)
    ueberwurf(bemalung=malen, auf0=0.034, lang=1.16, name="schultertuch", ss=(0.02, 0.18, 0.36, 0.54, 0.72, 0.88, 1.0), nw=26,
              form=lambda s, w: 0.016 * s ** 2 + 0.006 * np.sin(11 * w) * s ** 2, fransen=True, dichte=0.85)


# ---------------------------------------------------------------- Stoff (ClothSim)

def rock():
    masse = (1.70, 0.84)

    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0040, 0.0006, 601, 0.15, alt=0.65)
        fallfalten(F, F.u - 0.5, 19, t * 0.55, 0.0090, 603, glatt(0.0, 0.12, t) * 1.0, 0.34)
        falten(F, 0.0026, 13, 605)
        d = np.minimum(F.x, F.m[0] - F.x)
        naehte(F, d - 0.004, F.y)
        for u0 in (0.24, 0.41, 0.59, 0.76):
            naehte(F, (F.u - u0) * F.m[0], F.y)
        # aufgenähter Flicken
        q = np.maximum(np.abs(F.x - 0.52) / 0.060, np.abs(F.y - 0.34) / 0.070)
        m = 1 - glatt(0.98, 1.02, q)
        tuch(F, TUCH_DUNKEL, m, 0.0032, 0.0006, 607, 0.3)
        F.h += 0.0016 * m
        naehte(F, (q - 0.90) * 0.06, F.x + F.y, 1.0, 0.012)
        schmutz(F, 0.55 * glatt(0.45, 1.0, t), (0.080, 0.085, 0.094), 27)
        wasser(F, 609)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.10, 611, 7.5)
        for x, y, r, s in ((0.66, 0.15, 0.018, 1), (1.22, 0.17, 0.022, 2), (0.95, 0.32, 0.014, 3)):
            loch(F, x, y, r, 613 + s)
    schoss(malen, z=0.985, auf=0.014, winkel=0.14, lang=0.82, weit=0.185, sp=10, ze=6, masse=masse, fein=(18, 10), dichte=0.70)


def splitterumhang():
    def malen(F):
        t = 1 - F.q
        tuch(F, TUCH, None, 0.0040, 0.0006, 621, 0.15, alt=0.65)
        fallfalten(F, F.u - 0.5, 8, t * 0.5, 0.0080, 623)
        falten(F, 0.0030, 11, 625)
        X, Y = F.x - F.m[0] / 2, F.y - 0.52
        r, a = np.hypot(X, Y), np.arctan2(Y, X)
        d = np.minimum(np.abs(r - 0.115), np.abs(r - 0.100))
        d = np.minimum(d, np.where((r > 0.100) & (r < 0.115), np.abs(np.sin(a * 12)) * r / 12, 1))
        d = np.minimum(d, np.abs(r - 0.026))
        for k in range(12):
            b = TAU * k / 12
            u = X * math.cos(b) + Y * math.sin(b)
            q = np.abs(-X * math.sin(b) + Y * math.cos(b)) + 0.10 * np.clip(u - 0.120, 0, 1)
            d = np.minimum(d, np.where((u > 0.121) & (u < (0.165 if k % 2 else 0.146)), q, 1))
        m = (1 - glatt(0.0016, 0.0034, d)) * glatt(-0.10, 0.30, fbm(F.p, 26.0, 4, 77))
        F.farbe = misch(F.farbe, np.array([0.045, 0.052, 0.072], np.float32), m * 0.80)
        e = np.minimum(F.x, F.m[0] - F.x)
        F.h += 0.002 * (1 - glatt(0.014, 0.018, e))
        naehte(F, e - 0.016, F.y)
        naehte(F, e - 0.028, F.y)
        schmutz(F, 0.25 * glatt(0.4, 0.9, t), (0.080, 0.086, 0.094), 25)
        wasser(F, 627)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.20, 629, 8.5)
        saum(F, e + 0.010, 0.022, 631, 6)
        for x, y, r0, s in ((0.18, 0.26, 0.026, 1), (0.55, 0.22, 0.030, 2), (0.40, 0.27, 0.014, 3), (0.66, 0.36, 0.018, 4)):
            loch(F, x, y, r0, 633 + s)
    umhang(malen, 0.98, (0.19, 0.175), 0.020)


BAU = [("Beinlinge", beinlinge), ("Kleid", kleid), ("Schärpe", schaerpe), ("Schärpenenden", schaerpenenden), ("Unterarme", unterarm), ("Hände", haende),
       ("Ärmel", aermel), ("Spitze", spitze), ("Schleier", schleier), ("Schultertuch", schultertuch), ("Rock", rock), ("Umhang", splitterumhang)]

start("wraith", BAU)
