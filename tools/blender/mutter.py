"""Mater Seraphine, die Mutter der Gruft (Boss, Phase 1) -> assets/models/mutter/

Schwebende, blasse Frau im zerschlissenen Leichengewand: langer Schleier, Schultertuch, weite
Glockenärmel, geschnürte Schärpe mit Rosenkranz, bodenlanger Rock und zerfetzter Umhang als Stoff.
Werkzeuge und Aufruf: siehe figur.py.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.pop("figur", None)
from figur import *

LEINEN = (0.185, 0.172, 0.155)
LEINEN_HELL = (0.250, 0.235, 0.212)
DUNKEL = (0.040, 0.036, 0.036)
INNEN = (0.022, 0.020, 0.022)
GOLD = (0.190, 0.140, 0.062)
GOLD_BLASS = (0.130, 0.098, 0.050)
HAUT = (0.330, 0.270, 0.245)
KNOCHENFARBE = (0.360, 0.335, 0.295)
KOERPER.update(rumpf=-0.020, arme=-0.010, beine=0.012, rock=0.22)


def borte(F, d, l, b, s=0, stark=1.0):
    """Blasse Goldborte mit eingenähten Zeichen. d = Abstand zur Mitte, b = halbe Breite."""
    m = kante(d, b, F.px) * stark
    dunkel(F, (1 - glatt(b, b + 0.007, np.abs(d))) * (1 - m), 0.45)
    tuch(F, GOLD_BLASS, m, 0.0024, 0.0005, 501 + s, 0.3)
    F.h += 0.0016 * m
    ab = glatt(-0.30, 0.15, fbm(F.p, 34.0, 3, 503 + s))
    r = kante(np.abs(d) - b * 0.82, b * 0.07 + 0.0004, F.px)
    takt = b * 2.2
    i = np.floor(l / takt)
    q, y = (l / takt - i - 0.5) * takt / b, d / b
    a = np.mod(np.sin(i * 12.9898 + s) * 43758.5453, 1.0)
    z = np.minimum(np.abs(np.hypot(q, y) - 0.42), np.maximum(np.abs(q - (a - 0.5) * 0.5), np.abs(y) - 0.58))
    z = np.minimum(z, np.maximum(np.abs(y + (a - 0.5) * 0.9 + 0.6 * q * np.sign(a - 0.5)), np.abs(q) - 0.55))
    r = np.maximum(r, 1 - glatt(0.055, 0.12 + F.px / b * 0.6, z))
    F.farbe = misch(F.farbe, GOLD, r * m * ab * 0.85)
    F.h += 0.0006 * r * m * ab
    return m


def fallfalten(F, u, f, laengs, staerke, s, stark=1.0, dunkler=0.30):
    n = fbm(np.stack([u * f, laengs, laengs * 0], -1), 1.0, 3, s)
    k = 1 - 2 * np.abs(n)
    F.h += staerke * k * stark
    F.farbe *= (1 + dunkler * np.clip(k, -1, 1) * stark)[..., None]


def atem(F, x, y, g, stark=1.0):
    """Verblasstes Zeichen der Mutter: Mandel mit Strahlen (der Atem)."""
    X, Y = (F.x - x) / g, (F.y - y) / g
    mandel = np.maximum(np.abs(X) - 0.52 * np.clip(1 - Y * Y * 1.3, 0, 1), np.abs(Y) - 0.90)
    r, a = np.hypot(X, Y * 0.9), np.arctan2(Y * 0.9, X)
    strahl = np.where(r > 0.98, np.where(r < 1.42, np.abs(np.sin(a * 7)) * r * 0.30, 1.0), 1.0)
    k = np.minimum(mandel, np.minimum(np.abs(r - 0.62), strahl))
    k = np.minimum(k, np.abs(r - 0.06))
    m = (1 - glatt(-0.04, 0.04, k)) * glatt(-0.30, 0.20, fbm(F.p, 26.0, 4, 73) + 0.22) * stark
    F.farbe = misch(F.farbe, GOLD, m)
    F.farbe = misch(F.farbe, np.array(INNEN), (1 - glatt(-0.05, 0.05, r - 0.30)) * stark * 0.75)
    return m


# ---------------------------------------------------------------- Beine und Füße

def beinlinge():
    S = FORM["bein"]
    ts = tb([0.930, 0.80, 0.68, 0.59, 0.545, 0.505, 0.455, 0.41])

    def malen(F):
        tuch(F, np.array(DUNKEL) * 0.9, None, 0.0034, 0.0005, 505, 0.2)
        falten(F, 0.0045, (12, 12, 34), 507)
    rohr("beinlinge", S, ts, 9, lambda t, w: 0.003 + 0.010 * glatt(0.12, 0.35, t), 0.52, malen, "bein", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.6)


def fusslumpen():
    def malen(F, w, y):
        tuch(F, np.array(DUNKEL) * 1.1, None, 0.0030, 0.0005, 331, 0.4)
        q = ((y + 0.03) / 0.024 + 0.25 * np.sin(F.x * 90)) % 1
        F.h += 0.0022 * q
        dunkel(F, np.exp(-q * 9), 0.55)
        schmutz(F, 0.30 - 0.42 * glatt(0.6, 2.2, np.minimum(w, TAU - w)), s=23)
    schuh(malen, 0.002, 0.128)


# ---------------------------------------------------------------- Rumpf

def kutte():
    """Enges Obergewand aus gebleichtem Leinen, vorne übereinandergeschlagen."""
    S = FORM["rumpf"]
    ts = tz([0.845, 0.92, 0.985, 1.05, 1.12, 1.20, 1.29, 1.36, 1.42], *RZ)
    H = 1.42 - 0.845

    def auf(t, w):
        return rumpfauf(t, w) + 0.003 + 0.002 * np.sin(5 * w + 1)

    def malen(F):
        z = 0.845 + H * F.q
        X = (F.u - 0.5) * F.m[0]
        w = F.u * TAU
        tuch(F, LEINEN, None, 0.0034, 0.0005, 511, 0.25)
        # Brustfalten: von der Mitte nach außen sinkend
        n = fbm(np.stack([np.sin(w) * 1.6, np.cos(w) * 1.6, z * 1.2], -1), 3.0, 3, 513)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0050 * k
        F.farbe *= (1 + 0.26 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0020, (16, 16, 30), 515)
        # übereinandergeschlagene Vorderteile
        d = X + 0.42 * (z - 1.18)
        vo = np.abs(X) < 0.25
        F.h += 0.0030 * glatt(-0.001, 0.001, d) * np.exp(-np.clip(d, 0, 1) * 50) * vo
        dunkel(F, np.exp(-np.abs(d) * 260) * (d < 0.001) * vo, 0.6)
        naehte(F, np.where(vo, d - 0.010, 1), z)
        for sg in (-1, 1):
            borte(F, np.where(vo, X - sg * (0.060 + 0.09 * np.clip(z - 1.15, 0, 1)), 1.0), z + 0.3 * sg, 0.024, 3 + sg, 0.85)
        # Fältchen unter der Brust (Schnürung der Schärpe)
        for zz in (1.055, 1.085):
            ri = np.exp(-((z - zz) / 0.0035) ** 2) * (np.abs(X) < 0.11)
            F.h -= 0.0024 * ri
            dunkel(F, ri, 0.55)
        # Zeichen auf der Brust, fast verblasst
        atem(F, -0.055, 1.275, 0.048, 0.55)
        # alte Flecken und Nähte
        for cx, cz, r in ((0.10, 1.20, 0.055), (-0.12, 1.10, 0.045), (0.03, 0.98, 0.070)):
            fl = 1 - glatt(0.55, 1.0, np.hypot((X - cx) / r, (z - cz) / (r * 0.8)) + 0.45 * fbm(F.p, 38, 3, 517))
            F.farbe = misch(F.farbe, np.array([0.070, 0.052, 0.038]), fl * 0.55)
            F.h -= 0.0012 * fl
        schmutz(F, 0.06 - 2.2 * (z - 0.845), (0.075, 0.066, 0.056), 9)
        naehte(F, F.y - 0.012, X)
    rohr("kutte", S, ts, 18, auf, H, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.94)


def schaerpe():
    """Gewickelter Seidengürtel mit Kordel, Knoten und kleinem Rosenkranz."""
    S = FORM["rumpf"]
    zs = [0.940, 0.944, 0.965, 0.990, 1.012, 1.045, 1.049]
    f = reihe(zs, [0.010, 0.021, 0.026, 0.021, 0.026, 0.022, 0.008])
    ts = tz(zs, *RZ)

    def auf(t, w):
        z = RZ[0] + (RZ[1] - RZ[0]) * t
        return rumpfauf(t, w) + f(z)

    def malen(F):
        X = (F.u - 0.5) * F.m[0]
        tuch(F, (0.072, 0.064, 0.056), None, 0.0030, 0.0005, 521, 0.35)
        q = F.y + 0.007 * np.sin(F.u * TAU * 2 + 1) + 0.003 * fbm(F.p, 12, 3, 523)
        for y0 in (0.022, 0.046, 0.068, 0.090):
            d = q - y0
            F.h += 0.0040 * glatt(0, 0.0015, d) * np.exp(-np.clip(d, 0, 1) * 70)
            dunkel(F, np.exp(-np.abs(d) * 260) * (d < 0.001), 0.65)
        falten(F, 0.0022, (14, 14, 60), 525)
        borte(F, F.y - 0.014, F.x, 0.008, 5, 0.7)
        # Kordel mit Knoten und herabhängenden Enden
        y = 0.056 + 0.006 * np.sin(F.u * TAU)
        riemen(F, y, X, 0.0075, LEINEN_HELL, 0.0040, 527)
        kn = np.hypot(X - 0.012, y - 0.004)
        F.h += 0.007 * np.exp(-(kn / 0.022) ** 2)
        dunkel(F, np.exp(-((kn - 0.024) / 0.005) ** 2), 0.5)
        schmutz(F, -0.10 + 0 * X, s=11)
    rohr("schaerpe", S, ts, 18, auf, 0.109, malen, "rumpf", umkehren=drehsinn(S, ts), dichte=0.95)


def rosenkranz():
    """Rosenkranz aus kleinen Knochen und Perlen am Gürtel, links hängend."""
    S = FORM["rumpf"]
    st, gw = [], []
    # Kette aus Kugeln entlang einer Schlinge: Punkte (w-Winkel, z-Höhe) auf der Hüfte
    bahn = [(2.05, 0.962), (1.98, 0.925), (1.90, 0.880), (1.84, 0.835), (1.80, 0.790), (1.84, 0.748), (1.92, 0.718), (2.02, 0.706), (2.12, 0.715), (2.20, 0.742), (2.24, 0.782)]
    for i, (w, z) in enumerate(bahn):
        p, n, up = rahmen(S, z, w + 0.22, 0.030 + (0.012 if z < 0.86 else 0.0))
        r = 0.0125 if i % 4 else 0.017
        # Kugel aus 6x4 Gitter
        k, m = 6, 4
        v, f, uv = [], [], []
        for iz in range(m + 1):
            th = math.pi * iz / m
            for iw in range(k + 1):
                ph = TAU * iw / k
                v.append(p + (n * math.sin(th) * math.cos(ph) + np.cross(up, n) * math.sin(th) * math.sin(ph) + up * math.cos(th)) * r)
        for iz in range(m):
            for iw in range(k):
                a, b = iz * k + iw, iz * k + (iw + 1) % k
                c, d = (iz + 1) * k + (iw + 1) % k, (iz + 1) * k + iw
                f.append([a, b, c, d])
                uv.append([(0.0, iz / m * 0.01), (0.01, iz / m * 0.01), (0.01, (iz + 1) / m * 0.01), (0.0, (iz + 1) / m * 0.01)])
        st.append((v, f, uv))
        gw.append(koerpergewichte(p[None], "rumpf")[0])

    def malen(F):
        # Perle oder Knochenperle, je nach Spalte
        i = np.floor(F.x / 0.01) % 2
        F.farbe[:] = np.where(i[..., None] > 0.5, np.array(KNOCHENFARBE, np.float32), np.array((0.055, 0.040, 0.034), np.float32))
        n = fbm(F.p, 90.0, 3, 541)
        F.farbe *= (1 + 0.22 * n)[..., None]
        F.rau[:] = 0.45
        F.met[:] = 0.0
    sammle("rosenkranz", st, (0.32, 0.10), malen, gw, 1.0)


# ---------------------------------------------------------------- Arme

def aermel():
    """Weiter Glockenärmel im Ton des Gewandes, Rand umgeschlagen."""
    S = FORM["arm"]
    r = [(0.160, 0.013, 0.0), (0.24, 0.016, 0.003), (0.33, 0.018, 0.010), (0.42, 0.019, 0.018), (0.50, 0.020, 0.036), (0.58, 0.025, 0.070), (0.655, 0.029, 0.116), (0.700, 0.032, 0.142), (0.692, 0.025, 0.128), (0.610, 0.006, 0.010)]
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
        tuch(F, LEINEN, None, 0.0034, 0.0006, 551, 0.25)
        n1 = fbm(np.stack([np.sin(w) * 1.1, np.cos(w) * 1.1, x * 2.4], -1), 3.0, 3, 553)
        k = 1 - 2 * np.abs(n1)
        F.h += 0.0060 * k
        F.farbe *= (1 + 0.28 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0020, 24, 555)
        borte(F, d - 0.026, F.x, 0.019, 9, 0.8)
        naehte(F, F.x - b * 0.02, F.y)
        for x0 in (0.330, 0.352):
            riemen(F, x - x0 - 0.006 * np.sin(w), F.x, 0.0075, (0.075, 0.062, 0.055), 0.0034, 557)
        innen = glatt(-0.001, -0.006, d)
        F.farbe = misch(F.farbe, np.array(INNEN) * 1.4, innen)
        schmutz(F, np.where(d > 0, 0.26 - 5.0 * np.abs(d), -1), (0.060, 0.050, 0.042), 13)
    gw = koerpergewichte(v, "arm")
    for i, k in enumerate(KNOCHEN):
        if k.endswith("_l") and k.split("_")[0] in ("hand", "index", "thumb", "middle", "ring", "pinky"):
            gw[:, IDX["lowerarm_l"]] += gw[:, i]
            gw[:, i] = 0
    teil("aermel", v, f, uv, fertig(gw), (b, H), malen, spiegeln=True, dichte=0.9)


def unterarm():
    """Unterarme in Leinenbinden."""
    S = FORM["arm"]
    xs = [0.60, 0.68, 0.728, 0.732, 0.756, 0.760]
    f = reihe(xs, [0.007, 0.007, 0.008, 0.012, 0.012, 0.004])
    ts = ta(xs)

    def malen(F):
        x = 0.60 + 0.16 * F.q
        tuch(F, (0.150, 0.140, 0.126), None, 0.0030, 0.0005, 561, 0.5)
        q = ((x + 0.018 * F.u) / 0.018) % 1
        F.h += 0.0026 * q
        dunkel(F, np.exp(-q * 9), 0.55)
        schmutz(F, 0.15 + 0 * x, (0.05, 0.043, 0.036), 5)
    rohr("unterarm", S, ts, 8, lambda t, w: f(0.13 + 0.65 * t), 0.16, malen, "arm", umkehren=drehsinn(S, ts), spiegeln=True, dichte=0.85)


def haende():
    handschuh((0.270, 0.225, 0.205), 0.0024)


# ---------------------------------------------------------------- Kopf

def kopf_bleich():
    """Blasses Frauenantlitz: hohle Wangen, dunkle Augenhöhlen, blutleere Lippen."""
    v, f, uv, fu, w = M["spar_v"].astype(float), M["spar_f"], M["spar_uv"], M["spar_fu"], M["spar_w"].astype(float)
    ok = [i for i, q in enumerate(f) if v[q][:, 2].max() > 1.625 and v[q][:, 1].min() < -0.035 and w[q][:, IDX["Head"]].min() > 0.5 and abs(v[q][:, 0]).min() < 0.075]
    V, F_, U, W_ = netzstueck(ok, v, f, uv, fu, w)
    alle = np.array([u for q in U for u in q])
    lo, hi = alle.min(0) - 0.004, alle.max(0) + 0.004
    masse = ((hi - lo)[0] * 1.0, (hi - lo)[1] * 1.0)
    U = [[(u[0] - lo[0], u[1] - lo[1]) for u in q] for q in U]
    augen = []
    for s in (1, -1):
        m = np.array([s * 0.033, -0.118, 1.688])
        i = np.argsort(((v[f].mean(1) - m) ** 2).sum(1))[:6]
        augen.append(uv[fu[i]].reshape(-1, 2).mean(0))

    def malen(F):
        c = abtasten(bild_lesen("assassine_haut.jpg"), lo[0] + F.x, lo[1] + F.y)
        g = c.mean(-1, keepdims=True)
        # kalkweiße Haut, leicht ins Blaugraue
        F.farbe = ((c * 0.5 + g * 0.5) * np.array([0.300, 0.268, 0.268])).astype(np.float32)
        x, y = F.x + lo[0], F.y + lo[1]
        n = fbm(F.p, 90.0, 4, 3)
        # eingefallene Wangen und Schläfen
        hohl = np.exp(-(((np.abs(x) - 0.052) / 0.030) ** 2 + ((y - 1.648) / 0.032) ** 2))
        dunkel(F, 1 - glatt(0.1, 1.0, hohl + 0.35 * n), 0.45)
        F.h -= 0.0022 * hohl
        # tiefe, dunkle Augenhöhlen
        for au in augen:
            d = np.hypot((x - au[0]) / 0.044, (y - au[1]) / 0.040)
            dunkel(F, (1 - glatt(0.30, 1.45, d + 0.35 * n)), 0.88)
            F.h -= 0.0018 * (1 - glatt(0.2, 1.0, d))
        # blutleere Lippen mit dunklem Strich
        li = np.hypot(x / 0.026, (y - 1.607) / 0.0075)
        F.farbe = misch(F.farbe, np.array([0.085, 0.060, 0.070]), (1 - glatt(0.7, 1.1, li)) * 0.8)
        mu = np.exp(-((y - 1.6065) / 0.0018) ** 2) * (np.abs(x) < 0.025)
        dunkel(F, mu, 0.85)
        F.h -= 0.0010 * mu
        # Brauen: fein und dunkel
        br = np.exp(-((y - (1.712 + 0.06 * np.abs(x))) / 0.0035) ** 2) * (np.abs(x) < 0.052) * glatt(0.012, 0.020, np.abs(x))
        dunkel(F, br, 0.62)
        F.farbe *= (1 + 0.14 * n)[..., None]
        F.rau[:] = 0.50 + 0.12 * n
    teil("kopf", V, F_, U, fertig(W_), masse, malen, dichte=0.55)
    # Augen: milchig trüb
    v, f, uv, fu = M["auge_v"].astype(float), M["auge_f"], M["auge_uv"], M["auge_fu"]
    m = np.array([v[v[:, 0] > 0].mean(0), v[v[:, 0] < 0].mean(0)])
    ok = [i for i, q in enumerate(f) if v[q][:, 0].mean() > 0 and v[q][:, 1].mean() < m[0][1] - 0.002]
    V, F_, U, _ = netzstueck(ok, v, f, uv, fu, None)
    a = np.array([u for q in U for u in q])
    lo2, hi2 = a.min(0) - 0.01, a.max(0) + 0.01
    U = [[tuple((np.array(u) - lo2) * 0.05) for u in q] for q in U]

    def augen_malen(F):
        c = abtasten(bild_lesen("assassine_auge.jpg"), lo2[0] + F.x / 0.05, lo2[1] + F.y / 0.05)
        F.farbe = (c * 0.55 + np.array([0.20, 0.21, 0.21]) * 0.18).astype(np.float32)
        F.rau[:] = 0.10
    teil("auge", V, F_, U, fest(len(V), Head=1.0), tuple((hi2 - lo2) * 0.05), augen_malen, spiegeln=True, dichte=0.9)


def schleierhaube():
    """Weißer Leinenschleier über Kopf und Nacken, Gesicht frei."""
    def rand(F, s, d):
        borte(F, d - 0.018, F.y, 0.012, 21, 0.8)
        # dunkles Innenfutter am Gesichtsrand
        F.farbe = misch(F.farbe, np.array(INNEN), (1 - glatt(0.0, 0.006, d)) * 0.65)
    haube(LEINEN, (0.085, 0.078, 0.070), rand)


def schleier():
    """Langer Schleier, der vom Hinterkopf über den Rücken bis über die Hüften fällt."""
    ze, sp = 11, 9
    u = np.linspace(-1, 1, sp)
    N = np.zeros((ze, sp, 3))
    for i in range(ze):
        t = i / (ze - 1)
        z = 1.815 - 0.90 * t
        for j, k in enumerate(u):
            hw = 0.085 + 0.150 * t ** 0.8
            x = k * hw
            y = 0.012 + 0.115 * glatt(0.0, 0.22, t) + 0.075 * t + 0.020 * t * math.cos(k * 3 * math.pi)
            y += (0.030 + 0.055 * t) * k * k          # fällt nach außen um die Schultern
            N[i, j] = (x, y, z)
    b, h = 0.62, 0.92
    ys = np.linspace(0, 1, ze)
    v, f, uv = gitter(N, ys, np.linspace(0, 1, sp), b, h, False, False)
    # Außenfläche nach hinten (+y)
    if np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]])[1] < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]
    q = np.zeros((len(v), len(KNOCHEN)))
    k = glatt(1.76, 1.58, v[:, 2])
    q[:, IDX["Head"]] = k
    rest = 1 - k
    k2 = glatt(1.42, 1.16, v[:, 2])
    q[:, IDX["spine_03"]] = rest * (1 - k2) * 0.55
    q[:, IDX["spine_02"]] = rest * (1 - k2) * 0.45
    q[:, IDX["spine_01"]] = rest * k2 * 0.55
    q[:, IDX["pelvis"]] = rest * k2 * 0.45

    def malen(F):
        t = F.q
        tuch(F, LEINEN, None, 0.0036, 0.0006, 601, 0.3)
        fallfalten(F, F.u - 0.5, 9, t * 0.5, 0.0070, 603)
        falten(F, 0.0026, 12, 605)
        d = np.minimum(F.x, F.m[0] - F.x)
        borte(F, d - 0.030, F.y + 0.10 * (F.u > 0.5), 0.022, 41, 0.75)
        naehte(F, d - 0.004, F.y)
        schmutz(F, 0.55 * glatt(0.5, 1.0, t), (0.060, 0.050, 0.040), 27)
        # ausgefranste Kante (gemalt, der Schleier ist kein Stoffnetz)
        zahn = 0.05 * (0.4 + 0.6 * np.clip(fbm(np.stack([F.x * 9, F.x * 0 - 1, F.x * 1], -1), 1.0, 3, 607) + 0.3, -0.3, 1))
        rand = glatt(-0.001, 0.001, (F.m[1] - F.y) - zahn)
        F.farbe = misch(F.farbe, np.array([0.035, 0.030, 0.027]), 1 - rand)
        naehte(F, F.y - 0.075, F.x)
        for x, y, r, s in ((0.16, 0.30, 0.020, 1), (0.44, 0.56, 0.026, 2), (0.34, 0.72, 0.014, 3)):
            loch(F, x, y, r, 609 + s)
    teil("schleier", v, f, uv, fertig(q), (b, h), malen, dichte=0.86)


def schultertuch():
    """Weites Schultertuch mit Borte und langem Rand über den Oberarmen."""
    def malen(F, w, s):
        tuch(F, LEINEN, None, 0.0036, 0.0006, 591, 0.25)
        n = fbm(np.stack([np.sin(w) * 1.3, np.cos(w) * 1.3, s * 0.35], -1), 3.2, 3, 593)
        k = 1 - 2 * np.abs(n)
        F.h += 0.0070 * k * glatt(0.05, 0.4, s)
        F.farbe *= (1 + 0.28 * np.clip(k, -1, 1))[..., None]
        falten(F, 0.0024, 22, 595)
        borte(F, F.y - 0.032, F.x, 0.018, 31, 0.85)
        naehte(F, F.y - 0.010, F.x)
        schmutz(F, 0.02 + 0.22 * s, (0.070, 0.060, 0.050), 7)
    ueberwurf(bemalung=malen, auf0=0.034, lang=1.08, name="schultertuch", ss=(0.02, 0.18, 0.36, 0.54, 0.72, 0.88, 1.0), nw=26, form=lambda s, w: 0.014 * s ** 2 + 0.005 * np.sin(11 * w) * s ** 2)


# ---------------------------------------------------------------- Stoff

def rock():
    masse = (1.90, 0.92)

    def malen(F):
        t = 1 - F.q
        tuch(F, LEINEN, None, 0.0040, 0.0006, 611, 0.25)
        fallfalten(F, F.u - 0.5, 21, t * 0.55, 0.0105, 613, glatt(0.0, 0.10, t) * 1.0, 0.34)
        falten(F, 0.0026, 13, 615)
        d = np.minimum(F.x, F.m[0] - F.x)
        borte(F, d - 0.050, F.y + 0.18 * (F.u > 0.5), 0.034, 41, 0.8)
        borte(F, d - 0.050, F.y + 0.18 * (F.u > 0.5) + 0.095, 0.010, 43, 0.6)
        naehte(F, d - 0.004, F.y)
        for u0 in (0.22, 0.39, 0.61, 0.78):
            naehte(F, (F.u - u0) * F.m[0], F.y)
        # Stopfstelle
        q = np.maximum(np.abs(F.x - 0.62) / 0.060, np.abs(F.y - 0.34) / 0.070)
        m = 1 - glatt(0.98, 1.02, q)
        tuch(F, (0.130, 0.120, 0.108), m, 0.0032, 0.0006, 617, 0.4)
        F.h += 0.0016 * m
        naehte(F, (q - 0.90) * 0.06, F.x + F.y, 1.0, 0.012)
        # Blutflecken und Schmutz am Saum
        for cx, cy, rx, ry in ((0.30, 0.80, 0.09, 0.12), (0.96, 0.70, 0.07, 0.10)):
            fl = 1 - glatt(0.5, 1.0, np.hypot((F.x - cx) / rx, (F.y - cy) / ry) + 0.45 * fbm(F.p, 30, 3, 619))
            F.farbe = misch(F.farbe, np.array([0.060, 0.026, 0.020]), fl * 0.6)
        schmutz(F, 0.62 * glatt(0.45, 1.0, t), (0.060, 0.050, 0.040), 27)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.085, 619, 7.0)
        for x, y, r, s in ((0.66, 0.15, 0.018, 1), (1.30, 0.17, 0.024, 2), (0.95, 0.42, 0.013, 3)):
            loch(F, x, y, r, 621 + s)
    schoss(malen, z=0.988, auf=0.014, winkel=0.12, lang=0.93, weit=0.205, sp=10, ze=6, masse=masse, fein=(18, 10), dichte=0.70)


def leichentuch():
    """Zerfetzter, langer Leichenschleier als Umhang."""
    def malen(F):
        t = 1 - F.q
        tuch(F, LEINEN, None, 0.0040, 0.0006, 631, 0.35)
        fallfalten(F, F.u - 0.5, 8, t * 0.5, 0.0085, 633)
        falten(F, 0.0030, 11, 635)
        atem(F, F.m[0] / 2, 0.50, 0.150, 0.50)
        d = np.minimum(F.x, F.m[0] - F.x)
        borte(F, d - 0.030, F.y, 0.020, 71, 0.75)
        F.h += 0.002 * (1 - glatt(0.014, 0.018, d))
        naehte(F, d - 0.016, F.y)
        schmutz(F, 0.55 * glatt(0.4, 0.95, t) + 0.03, (0.060, 0.050, 0.040), 25)
        for cx, cy, rx, ry in ((1.00, 0.82, 0.10, 0.14), (0.36, 0.86, 0.07, 0.09)):
            fl = 1 - glatt(0.5, 1.0, np.hypot((F.x - cx) / rx, (F.y - cy) / ry) + 0.45 * fbm(F.p, 30, 3, 637))
            F.farbe = misch(F.farbe, np.array([0.055, 0.026, 0.020]), fl * 0.6)
        F.rau = np.clip(F.rau, 0.82, 1)
        saum(F, F.y, 0.22, 639, 7.5)
        saum(F, d + 0.010, 0.024, 641, 6)
        for x, y, r, s in ((0.20, 0.30, 0.026, 1), (0.55, 0.24, 0.032, 2), (0.40, 0.34, 0.015, 3), (0.68, 0.44, 0.020, 4), (0.30, 0.60, 0.018, 5)):
            loch(F, x, y, r, 643 + s)
    umhang(malen, 1.04, (0.185, 0.165), 0.012)


BAU = [("Beinlinge", beinlinge), ("Fußlumpen", fusslumpen), ("Kutte", kutte), ("Schärpe", schaerpe), ("Rosenkranz", rosenkranz),
       ("Unterarme", unterarm), ("Hände", haende), ("Ärmel", aermel), ("Kopf", kopf_bleich), ("Schleierhaube", schleierhaube),
       ("Schleier", schleier), ("Schultertuch", schultertuch), ("Leichentuch", leichentuch), ("Rock", rock)]

start("mutter", BAU)
