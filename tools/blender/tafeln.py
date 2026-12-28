#!/usr/bin/env python3
"""Steintafel mit Glutschrift für die Hinweise im Spiel -> assets/models/tafeln.glb

Aufruf ohne Fenster:  <Blender> -b --python tools/blender/tafeln.py
Mit Vorschau:         TAFEL_VORSCHAU=/tmp/tafel.png <Blender> -b --python tools/blender/tafeln.py
Achsen wie Godot: y nach oben, +z ist die Leseseite, Ursprung am Boden in der Mitte.
Ein Netz mit dem Namen "stein_tafel". Materialnamen vergibt das Spiel in Lib.named():
stone, stone_dark, bronze, iron, char, rune_line, ember.
Die Scheitelfarben färben Moos unten und Helligkeit oben (Lib._vc multipliziert sie mit der Farbe).
"""
import math, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from netz import Netz, v, norm, fbm, rot, export

HIER = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(os.path.join(HIER, "..", "..", "assets", "models", "tafeln.glb"))
TAU = math.tau
W = (1.0, 1.0, 1.0)


# ================================================================ Scheitelfarben

def steinfarbe(p):
    """Helligkeit oben, Moos unten (wird mit der Materialfarbe multipliziert)."""
    x, y, z = p
    hell = 0.84 + 0.16 * (0.5 + 0.5 * fbm(v(x * 5.0 + 2.0, y * 5.0, z * 5.0), 3))
    fleck = 0.5 + 0.5 * fbm(v(x * 2.2, y * 2.2 + 7.0, z * 2.2), 3)
    moos = max(0.0, min(1.0, (0.34 - y) / 0.22)) * (0.35 + 0.65 * fleck)
    moos *= 0.55
    return (hell * (1 - 0.30 * moos), hell * (1 - 0.10 * moos), hell * (1 - 0.46 * moos))


# ================================================================ Formen

def umriss_ccw(o):
    """Sichert die Drehrichtung des Umrisses (Gegenzeiger im x/y- bzw. x/z-Bild)."""
    a = 0.0
    for i in range(len(o)):
        x0, y0 = o[i]
        x1, y1 = o[(i + 1) % len(o)]
        a += x0 * y1 - x1 * y0
    return list(o) if a > 0 else list(o)[::-1]


def einruecken(o, d):
    """Umriss um d nach innen versetzen (für die Fase)."""
    n, out = len(o), []
    for i in range(n):
        p0, p1, p2 = o[i - 1], o[i], o[(i + 1) % n]
        e1 = (p1[0] - p0[0], p1[1] - p0[1])
        e2 = (p2[0] - p1[0], p2[1] - p1[1])
        l1 = max(1e-9, math.hypot(*e1))
        l2 = max(1e-9, math.hypot(*e2))
        n1 = (-e1[1] / l1, e1[0] / l1)
        n2 = (-e2[1] / l2, e2[0] / l2)
        den = max(0.4, 1.0 + n1[0] * n2[0] + n1[1] * n2[1])
        out.append((p1[0] + d * (n1[0] + n2[0]) / den, p1[1] + d * (n1[1] + n2[1]) / den))
    return out


def koerper(m, umriss, z0, z1, mat, col=None, bevel=0.02, uv=0.6):
    """Senkrechte Platte: Umriss in x/y, Dicke in z von z0 bis z1, umlaufende Fase."""
    o = umriss_ccw([(float(a), float(b)) for a, b in umriss])
    N = len(o)
    if bevel > 0 and z1 - z0 > 3 * bevel:
        riss = [einruecken(o, bevel), o, o, einruecken(o, bevel)]
        zs = [z0, z0 + bevel, z1 - bevel, z1]
    else:
        riss, zs = [o, o], [z0, z1]
    kante = [0.0]
    for i in range(N):
        a, b = o[i], o[(i + 1) % N]
        kante.append(kante[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    ringe = []
    for rz, z in zip(riss, zs):
        ring = []
        for x, y in rz:
            p = v(x, y, z)
            ring.append(m.vert(p, None, col(p) if callable(col) else (col or W)))
        ringe.append(ring)
    for r in range(len(ringe) - 1):
        a, b = ringe[r], ringe[r + 1]
        for j in range(N):
            k = (j + 1) % N
            ids = (a[j], a[k], b[k], b[j])
            u0, u1, w0, w1 = kante[j] * uv, kante[j + 1] * uv, zs[r] * uv, zs[r + 1] * uv
            m.face(ids, [(u0, w0), (u1, w0), (u1, w1), (u0, w1)], mat)
    vorne = ringe[-1]
    m.face(vorne, [(m.P[q][0] * uv, m.P[q][1] * uv) for q in vorne], mat)
    hinten = ringe[0][::-1]
    m.face(hinten, [(m.P[q][0] * uv, m.P[q][1] * uv) for q in hinten], mat)


def sockel(m, umriss, y0, y1, mat, col=None, bevel=0.02, uv=0.6):
    """Waagerechte Platte: Umriss in x/z, Höhe in y von y0 bis y1, umlaufende Fase."""
    o = umriss_ccw([(float(a), float(b)) for a, b in umriss])
    N = len(o)
    if bevel > 0 and y1 - y0 > 3 * bevel:
        riss = [einruecken(o, bevel), o, o, einruecken(o, bevel)]
        ys = [y0, y0 + bevel, y1 - bevel, y1]
    else:
        riss, ys = [o, o], [y0, y1]
    kante = [0.0]
    for i in range(N):
        a, b = o[i], o[(i + 1) % N]
        kante.append(kante[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    ringe = []
    for rz, y in zip(riss, ys):
        ring = []
        for x, z in rz:
            p = v(x, y, z)
            ring.append(m.vert(p, None, col(p) if callable(col) else (col or W)))
        ringe.append(ring)
    for r in range(len(ringe) - 1):
        a, b = ringe[r], ringe[r + 1]
        for j in range(N):
            k = (j + 1) % N
            ids = (a[k], a[j], b[j], b[k])
            u0, u1, w0, w1 = kante[j] * uv, kante[j + 1] * uv, ys[r] * uv, ys[r + 1] * uv
            m.face(ids, [(u1, w0), (u0, w0), (u0, w1), (u1, w1)], mat)
    oben = ringe[-1][::-1]
    m.face(oben, [(m.P[q][0] * uv, m.P[q][2] * uv) for q in oben], mat)
    unten = ringe[0]
    m.face(unten, [(m.P[q][0] * uv, m.P[q][2] * uv) for q in unten], mat)


def achteck(w, t, e):
    """Abgeschrägtes Rechteck (Grundriss x/z)."""
    return [(-w + e, -t), (w - e, -t), (w, -t + e), (w, t - e), (w - e, t), (-w + e, t), (-w, t - e), (-w, -t + e)]


def zylinder(m, cx, cz, prof, mat, col=None, seiten=14, uv=1.0):
    """Drehkörper um die Hochachse: Profil [(r, y), ...] von unten nach oben."""
    ringe = []
    for r, y in prof:
        ring = []
        for k in range(seiten + 1):
            a = k / seiten * TAU
            p = v(cx + r * math.sin(a), y, cz + r * math.cos(a))
            ring.append(m.vert(p, None, col(p) if callable(col) else (col or W)))
        ringe.append(ring)
    lauf = 0.0
    for i in range(len(ringe) - 1):
        a, b = ringe[i], ringe[i + 1]
        dl = abs(prof[i + 1][1] - prof[i][1])
        for k in range(seiten):
            q = (a[k], a[k + 1], b[k + 1], b[k])
            u0, u1 = k / seiten * uv * (TAU * max(prof[i][0], 0.05)), (k + 1) / seiten * uv * (TAU * max(prof[i][0], 0.05))
            m.face(q, [(u0, lauf), (u1, lauf), (u1, lauf + dl), (u0, lauf + dl)], mat)
        lauf += dl
    kappe_unten = ringe[0][::-1]
    m.face(kappe_unten, [(m.P[q][0], m.P[q][2]) for q in kappe_unten], mat)
    kappe_oben = ringe[-1][:seiten]
    m.face(kappe_oben, [(m.P[q][0], m.P[q][2]) for q in kappe_oben], mat)


def bogen(p0, p1, p2, n):
    """Quadratische Bézierkurve."""
    out = []
    for i in range(n + 1):
        t = i / n
        a, b, c = (1 - t) ** 2, 2 * t * (1 - t), t * t
        out.append((a * p0[0] + b * p1[0] + c * p2[0], a * p0[1] + b * p1[1] + c * p2[1]))
    return out


def rohr(m, pts, rad, mat, col=None, seiten=6, flat=1.0, ref=None, geschlossen=False):
    """Schlauch entlang eines Pfads mit eigenem Bezug für den Querschnitt."""
    P = [v(*p) for p in pts]
    L = len(P)
    if geschlossen:
        T = [norm(P[(i + 1) % L] - P[(i - 1) % L]) for i in range(L)]
    else:
        T = [norm(P[min(i + 1, L - 1)] - P[max(i - 1, 0)]) for i in range(L)]
    nr = v(*(ref if ref is not None else ((0, 0, 1) if abs(T[0][2]) < 0.8 else (1, 0, 0))))
    ringe = []
    for i in range(L):
        t = T[i]
        nr = nr - t * float(np.dot(nr, t))
        if np.linalg.norm(nr) < 1e-6:
            nr = np.cross(t, v(1, 0, 0))
        nr = norm(nr)
        bi = np.cross(t, nr)
        rr = rad(i / max(1, L - 1)) if callable(rad) else rad
        ring = []
        for k in range(seiten + 1):
            a = k / seiten * TAU
            q = P[i] + nr * (math.cos(a) * rr) + bi * (math.sin(a) * rr * flat)
            ring.append(m.vert(q, None, col(q) if callable(col) else (col or W)))
        ringe.append(ring)
    anz = L if geschlossen else L - 1
    for i in range(anz):
        a, b_ = ringe[i], ringe[(i + 1) % L]
        for k in range(seiten):
            m.face((a[k], a[k + 1], b_[k + 1], b_[k]),
                   [(k / seiten, i / L), ((k + 1) / seiten, i / L), ((k + 1) / seiten, (i + 1) / L), (k / seiten, (i + 1) / L)], mat)
    if not geschlossen:
        oben = ringe[-1][:seiten]
        m.face(oben, [(m.P[q][0], m.P[q][1]) for q in oben], mat)
        unten = ringe[0][:seiten][::-1]
        m.face(unten, [(m.P[q][0], m.P[q][1]) for q in unten], mat)


def ring(m, cx, cy, cz, R, r, mat, seg=28, seiten=6, col=None):
    """Wulst in der x/y-Ebene (zeigt nach +z)."""
    pts = [v(cx + math.cos(i / seg * TAU) * R, cy + math.sin(i / seg * TAU) * R, cz) for i in range(seg)]
    rohr(m, pts, r, mat, col, seiten=seiten, ref=(0, 0, 1), geschlossen=True)


def niete(m, x, y, z, r, mat="iron", col=W):
    """Halbkugeliger Niet auf der Fläche z."""
    m.blob(v(x, y, z), (r, r, r * 0.62), mat, res=2, amp=0.04, freq=1.0, col=lambda d: col if callable(col) is False else col(d))


def funke(m, x, y, z, r, mat="ember"):
    """Facettierter Glutstein (flach, zeigt nach +z)."""
    pts = [v(x + math.cos(i / 8 * TAU) * r, y + math.sin(i / 8 * TAU) * r, z) for i in range(8)]
    spitze = m.vert(v(x, y, z + r * 1.15), None, W)
    ids = [m.vert(p, None, W) for p in pts]
    for i in range(8):
        m.face((ids[i], ids[(i + 1) % 8], spitze), [(0.5, 0.0), (0.6, 0.2), (0.5, 0.5)], mat)


# ================================================================ Runen

RUNEN = [
    [[(0, 0), (0, 2)], [(0, 2), (1, 1.4)], [(0, 1.3), (1, 0.7)]],
    [[(0, 0), (0, 2)], [(0, 2), (1, 1.5), (0, 1), (1, 0)]],
    [[(0, 0), (0.5, 2), (1, 0)], [(0.2, 0.8), (0.8, 0.8)]],
    [[(0.5, 0), (0.5, 2)], [(0, 1.5), (0.5, 2), (1, 1.5)]],
    [[(0, 0), (1, 2)], [(1, 0), (0, 2)]],
    [[(0, 0), (0, 2), (1, 1), (0, 0)]],
    [[(0, 2), (0, 0.6), (1, 1.4), (1, 0)]],
    [[(0.5, 0), (0.5, 1), (0, 2)], [(0.5, 1), (1, 2)]],
    [[(0, 0), (0, 2), (1, 2)], [(0, 1), (0.8, 1)]],
    [[(0, 0), (1, 2)], [(1, 2), (1, 0)], [(0, 1), (1, 1)]],
]


def hsh(i, k=0.0):
    x = math.sin(i * 127.1 + k * 311.7) * 43758.5453
    return x - math.floor(x)


def rune(m, cx, cy, nr, h, z, mat="rune_line", breite=0.0125, tiefe=0.016):
    """Eine Rune aus glühenden Leisten, z = Mitte der Leisten."""
    g = RUNEN[nr % len(RUNEN)]
    s = h / 2.0
    for zug in g:
        for k in range(len(zug) - 1):
            a, b = zug[k], zug[k + 1]
            x0, y0 = cx + (a[0] - 0.5) * s * 0.86, cy + (a[1] - 1.0) * s
            x1, y1 = cx + (b[0] - 0.5) * s * 0.86, cy + (b[1] - 1.0) * s
            dx, dy = x1 - x0, y1 - y0
            L = math.hypot(dx, dy)
            if L < 1e-6:
                continue
            R = rot((0, 0, 1), math.atan2(dy, dx))
            m.box(v((x0 + x1) / 2, (y0 + y1) / 2, z), (L + breite * 0.85, breite, tiefe), mat, R, uv=2.0, col=W)


def runenzeile(m, cx, cy, anzahl, h, z, saat, zentriert=True):
    """Zeile aus Runen, mittig um cx; saat wählt die Zeichen."""
    schritt = h * 1.06
    x0 = cx - (anzahl - 1) * schritt / 2 if zentriert else cx
    for i in range(anzahl):
        nr = int(hsh(i + saat * 3.7, saat) * len(RUNEN)) % len(RUNEN)
        rune(m, x0 + i * schritt, cy, nr, h, z)


# ================================================================ Die Tafel

def baue_tafel():
    m = Netz("stein_tafel")
    sf = steinfarbe

    # ---- Sockel: zwei abgestufte Achteckplatten
    sockel(m, achteck(0.76, 0.34, 0.11), 0.0, 0.15, "stone_dark", sf, bevel=0.028)
    sockel(m, achteck(0.62, 0.25, 0.085), 0.15, 0.31, "stone_dark", sf, bevel=0.022)
    # Zierleiste aus Bronze zwischen den Stufen
    for s in (-1, 1):
        m.box(v(s * 0.50, 0.152, 0.0), (0.16, 0.022, 0.44), "bronze", uv=1.0, col=W)

    # ---- Stele mit Spitzbogenhaube
    r_seite = bogen((0.47, 1.10), (0.42, 1.56), (0.0, 1.80), 16)
    umriss = [(-0.43, 0.24), (0.43, 0.24), (0.47, 0.28), (0.47, 1.10)]
    umriss += r_seite[1:]
    umriss += [(-x, y) for x, y in reversed(r_seite)][1:]
    umriss += [(-0.47, 0.28)]
    koerper(m, umriss, -0.10, 0.10, "stone", sf, bevel=0.028, uv=0.5)

    # ---- Strebepfeiler hinten (drei Stufen)
    m.box(v(0, 0.47, -0.185), (0.74, 0.34, 0.25), "stone_dark", uv=0.6, col=sf(v(0, 0.47, -0.2)), taper=0.86)
    m.box(v(0, 0.74, -0.165), (0.58, 0.28, 0.18), "stone_dark", uv=0.6, col=sf(v(0, 0.74, -0.2)), taper=0.86)
    m.box(v(0, 0.98, -0.14), (0.42, 0.24, 0.12), "stone_dark", uv=0.6, col=sf(v(0, 0.98, -0.2)), taper=0.86)

    # ---- Eingesetzte Schriftplatte (dunkler Stein) und Rahmen
    m.box(v(0, 0.945, 0.098), (0.575, 0.80, 0.018), "stone_dark", uv=0.9, col=(0.72, 0.74, 0.78))
    for s in (-1, 1):
        # steinerne Rahmenbalken
        m.box(v(s * 0.36, 0.935, 0.1235), (0.078, 0.87, 0.052), "stone_dark", uv=0.7, col=sf(v(s * 0.36, 0.935, 0.12)))
        # goldene Innenleiste
        m.box(v(s * 0.295, 0.945, 0.104), (0.018, 0.80, 0.026), "bronze", uv=1.2, col=W)
    m.box(v(0, 1.40, 0.125), (0.80, 0.078, 0.056), "stone_dark", uv=0.7, col=sf(v(0, 1.40, 0.12)))
    m.box(v(0, 0.47, 0.128), (0.86, 0.082, 0.062), "stone_dark", uv=0.7, col=sf(v(0, 0.47, 0.12)))
    m.box(v(0, 1.345, 0.104), (0.608, 0.018, 0.026), "bronze", uv=1.2, col=W)
    m.box(v(0, 0.545, 0.104), (0.608, 0.018, 0.026), "bronze", uv=1.2, col=W)
    # Eckknäufe am Rahmen
    for sx in (-1, 1):
        for sy in (0.47, 1.40):
            niete(m, sx * 0.352, sy, 0.152, 0.034, "bronze")
    # Zargen-Konsolen unter dem Sims
    for sx in (-1, 1):
        m.box(v(sx * 0.30, 0.415, 0.128), (0.10, 0.06, 0.05), "stone_dark", uv=0.8, col=sf(v(sx * 0.30, 0.42, 0.12)), taper=0.7)

    # ---- Glutschrift
    zr = 0.108
    runenzeile(m, 0.0, 1.268, 6, 0.080, zr, 1.0)
    # Trenner mit Raute
    m.box(v(0, 1.196, 0.108), (0.54, 0.012, 0.014), "rune_line", uv=2.0, col=W)
    m.box(v(0, 1.196, 0.110), (0.044, 0.044, 0.016), "rune_line", rot((0, 0, 1), math.pi / 4), uv=2.0, col=W)
    for sy, anzahl, saat in ((1.115, 7, 2.0), (0.995, 6, 3.0), (0.875, 7, 4.0), (0.755, 6, 5.0), (0.635, 4, 6.0)):
        runenzeile(m, 0.0, sy, anzahl, 0.068, zr, saat)
    # kleiner Abschlussstrich unten
    m.box(v(0, 0.572, 0.108), (0.34, 0.009, 0.014), "rune_line", uv=2.0, col=W)

    # ---- Zierbogen über der Schrift, Medaillon mit Glutstein
    links = bogen((-0.385, 1.08), (-0.35, 1.55), (0.0, 1.715), 20)
    rechts = [(-x, y) for x, y in reversed(links)]
    rohr(m, [(x, y, 0.105) for x, y in (links + rechts[1:])], 0.021, "stone_dark", col=lambda p: sf(v(p[0], 1.5, p[2])), seiten=6, ref=(0, 0, 1))
    # Medaillon: Steinschild, Bronzering, Strahlenkranz, Glutstein
    m.blob(v(0, 1.565, 0.108), (0.122, 0.122, 0.022), "stone_dark", res=3, amp=0.02, freq=1.0, col=lambda d: (0.85, 0.86, 0.9))
    ring(m, 0, 1.565, 0.124, 0.100, 0.020, "bronze", seg=28, seiten=6)
    funke(m, 0, 1.565, 0.132, 0.052, "ember")
    for i in range(8):
        a = i * TAU / 8 + TAU / 16
        rr = 0.078
        m.box(v(math.cos(a) * rr, 1.565 + math.sin(a) * rr, 0.132), (0.030, 0.012, 0.016), "bronze", rot((0, 0, 1), a), uv=1.5, col=W)

    # ---- Eingestellte Säulen an den Flanken mit Bronzeringen
    for s in (-1, 1):
        cx = s * 0.492
        prof = [(0.088, 0.31), (0.088, 0.365), (0.070, 0.385), (0.060, 0.42), (0.057, 1.03), (0.066, 1.055),
                (0.088, 1.075), (0.088, 1.115), (0.050, 1.135)]
        zylinder(m, cx, 0.0, prof, "stone_dark", sf, seiten=14)
        for y in (0.64, 0.86):
            zylinder(m, cx, 0.0, [(0.061, y - 0.022), (0.069, y - 0.012), (0.069, y + 0.012), (0.061, y + 0.022)], "bronze", W, seiten=14)
        # Kapitellknopf
        niete(m, cx, 1.12, 0.088, 0.028, "bronze")
        # eiserne Bänder unten an der Säule
        zylinder(m, cx, 0.0, [(0.090, 0.315), (0.096, 0.325), (0.096, 0.355), (0.090, 0.365)], "iron", W, seiten=14)

    # ---- Zierknauf auf der Spitze
    zylinder(m, 0.0, -0.005, [(0.078, 1.775), (0.090, 1.815), (0.062, 1.845)], "stone_dark", W, seiten=8)
    zylinder(m, 0.0, -0.005, [(0.014, 1.775), (0.066, 1.865), (0.014, 1.965)], "bronze", W, seiten=6)
    m.blob(v(0, 1.90, -0.005), (0.026, 0.040, 0.026), "ember", res=2, amp=0.03, freq=1.0, col=lambda d: W)

    # ---- Eisenklammern mit Nieten am Fuß der Stele
    for s in (-1, 1):
        m.box(v(s * 0.30, 0.372, 0.108), (0.17, 0.062, 0.026), "iron", uv=1.6, col=W)
        for dx in (-0.062, 0.0, 0.062):
            niete(m, s * 0.30 + dx, 0.372, 0.121, 0.0145, "iron")
    # Eisenwinkel an den Schultern
    for s in (-1, 1):
        m.box(v(s * 0.372, 1.30, 0.106), (0.085, 0.046, 0.024), "iron", uv=1.6, col=W)
        niete(m, s * 0.372, 1.30, 0.119, 0.014, "bronze")

    # ---- Risse im Stein (dunkle Leisten)
    risse = [
        [(-0.428, 0.42, 0.101), (-0.405, 0.50, 0.101), (-0.418, 0.57, 0.101), (-0.392, 0.64, 0.101), (-0.402, 0.70, 0.101)],
        [(0.398, 1.23, 0.101), (0.424, 1.32, 0.101), (0.368, 1.40, 0.101), (0.358, 1.47, 0.101), (0.305, 1.54, 0.101)],
        [(-0.58, 0.135, 0.341), (-0.53, 0.10, 0.341), (-0.47, 0.115, 0.341), (-0.42, 0.07, 0.341)],
    ]
    for p in risse:
        rohr(m, p, 0.0085, "char", col=W, seiten=4, flat=0.45, ref=(0, 0, 1))

    # ---- Geröll am Sockel
    ger = [
        ((0.70, 0.055, 0.25), (0.115, 0.070, 0.090), "stone", 1.0, 0.60),
        ((-0.64, 0.050, 0.26), (0.090, 0.062, 0.078), "stone_dark", 2.0, 0.64),
        ((0.55, 0.032, 0.35), (0.062, 0.040, 0.050), "stone", 3.0, 0.58),
        ((-0.74, 0.030, 0.10), (0.070, 0.048, 0.060), "stone_dark", 4.0, 0.62),
        ((0.33, 0.030, 0.40), (0.048, 0.032, 0.040), "stone", 5.0, 0.58),
    ]
    for (c, r, mat, saat, hell) in ger:
        m.blob(v(*c), r, mat, res=2, amp=0.36, freq=1.8, facet=True, seed=saat + 11.0,
               col=lambda d, h=hell: (h, h * 1.06, h * 0.86))
    return m


# ================================================================ Fernversion (LOD1)

def baue_fern():
    """Grobe Fassung für die Ferne: gleiche Silhouette, nur 4 Materialien, ohne Kleinteile."""
    m = Netz("stein_tafel_fern")
    sf = steinfarbe

    # Sockel
    sockel(m, achteck(0.76, 0.34, 0.11), 0.0, 0.15, "stone_dark", sf, bevel=0.028)
    sockel(m, achteck(0.62, 0.25, 0.085), 0.15, 0.31, "stone_dark", sf, bevel=0.022)

    # Stele mit Spitzbogen (nur 6 Stützpunkte je Schulter)
    r_seite = bogen((0.47, 1.10), (0.42, 1.56), (0.0, 1.80), 6)
    umriss = [(-0.43, 0.24), (0.43, 0.24), (0.47, 0.28), (0.47, 1.10)]
    umriss += r_seite[1:]
    umriss += [(-x, y) for x, y in reversed(r_seite)][1:]
    umriss += [(-0.47, 0.28)]
    koerper(m, umriss, -0.10, 0.10, "stone", sf, bevel=0.028, uv=0.5)

    # Strebepfeiler als ein grober Klotz
    m.box(v(0, 0.52, -0.18), (0.70, 0.46, 0.24), "stone_dark", uv=0.6, col=sf(v(0, 0.52, -0.2)), taper=0.72)

    # Schriftfeld: dunkle Platte, Rahmen, grobe Glutzeilen statt Runen
    m.box(v(0, 0.945, 0.098), (0.575, 0.80, 0.018), "stone_dark", uv=0.9, col=(0.72, 0.74, 0.78))
    for s in (-1, 1):
        m.box(v(s * 0.36, 0.935, 0.1235), (0.078, 0.87, 0.052), "stone_dark", uv=0.7, col=sf(v(s * 0.36, 0.935, 0.12)))
    m.box(v(0, 1.40, 0.125), (0.80, 0.078, 0.056), "stone_dark", uv=0.7, col=sf(v(0, 1.40, 0.12)))
    m.box(v(0, 0.47, 0.128), (0.86, 0.082, 0.062), "stone_dark", uv=0.7, col=sf(v(0, 0.47, 0.12)))
    # Kopfzeile, drei Textzeilen und Strich (anstelle der Runen)
    for cy, breite in ((1.268, 0.40), (1.10, 0.48), (0.90, 0.42), (0.70, 0.30)):
        m.box(v(0, cy, 0.108), (breite, 0.050, 0.016), "rune_line", uv=2.0, col=W)
    m.box(v(0, 1.196, 0.108), (0.54, 0.012, 0.014), "rune_line", uv=2.0, col=W)
    m.box(v(0, 0.572, 0.108), (0.34, 0.010, 0.014), "rune_line", uv=2.0, col=W)

    # Zierbogen, Medaillon (grober Ring), Glutstein
    links = bogen((-0.385, 1.08), (-0.35, 1.55), (0.0, 1.715), 6)
    rechts = [(-x, y) for x, y in reversed(links)]
    rohr(m, [(x, y, 0.105) for x, y in (links + rechts[1:])], 0.024, "stone_dark", col=lambda p: sf(v(p[0], 1.5, p[2])), seiten=4, ref=(0, 0, 1))
    m.blob(v(0, 1.565, 0.108), (0.122, 0.122, 0.022), "stone_dark", res=1, amp=0.02, freq=1.0, col=lambda d: (0.85, 0.86, 0.9))
    ring(m, 0, 1.565, 0.124, 0.100, 0.024, "bronze", seg=12, seiten=4)
    funke(m, 0, 1.565, 0.132, 0.052, "rune_line")

    # Säulen: sechs Seiten, ein Bronzering
    for s in (-1, 1):
        cx = s * 0.492
        prof = [(0.086, 0.31), (0.062, 0.40), (0.057, 1.03), (0.086, 1.075), (0.086, 1.115), (0.050, 1.135)]
        zylinder(m, cx, 0.0, prof, "stone_dark", sf, seiten=6)
        zylinder(m, cx, 0.0, [(0.061, 0.64), (0.069, 0.655), (0.069, 0.68), (0.061, 0.695)], "bronze", W, seiten=6)

    # Knauf
    zylinder(m, 0.0, -0.005, [(0.078, 1.775), (0.086, 1.825), (0.016, 1.955)], "bronze", W, seiten=6)
    return m


# ================================================================ Export und Vorschau
export([baue_tafel(), baue_fern()], OUT)

vorschau = os.environ.get("TAFEL_VORSCHAU")
if vorschau:
    import bpy
    from mathutils import Vector
    if os.environ.get("TAFEL_FERN"):
        for name in ("stein_tafel",):
            ob = bpy.data.objects.get(name)
            if ob:
                ob.hide_render = True
    farben = {
        "stone": ((0.62, 0.59, 0.54), 0.0, 0.88), "stone_dark": ((0.40, 0.40, 0.43), 0.0, 0.9),
        "bronze": ((0.66, 0.46, 0.27), 0.9, 0.42), "iron": ((0.22, 0.20, 0.19), 0.75, 0.55),
        "char": ((0.06, 0.055, 0.05), 0.1, 0.9),
    }
    glue = {"rune_line": ((1.0, 0.75, 0.35), 1.4), "ember": ((1.0, 0.36, 0.05), 3.2)}
    for mat in bpy.data.materials:
        mat.use_nodes = True
        nt = mat.node_tree
        p = nt.nodes["Principled BSDF"]
        if mat.name in glue:
            col, kraft = glue[mat.name]
            p.inputs["Base Color"].default_value = (*col, 1.0)
            p.inputs["Emission Color"].default_value = (*col, 1.0)
            p.inputs["Emission Strength"].default_value = kraft
            continue
        if mat.name not in farben:
            continue
        col, metal, rough = farben[mat.name]
        p.inputs["Metallic"].default_value = metal
        p.inputs["Roughness"].default_value = rough
        attr = nt.nodes.new("ShaderNodeAttribute")
        attr.attribute_name = "Col"
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1.0
        mix.inputs[6].default_value = (*col, 1.0)
        nt.links.new(attr.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], p.inputs["Base Color"])
    sc = bpy.context.scene
    try:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    except Exception:
        sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 900, 1100
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.035, 0.04, 0.055, 1.0)
    sc.world = world

    def licht(name, ort, energie, col, groesse, ziel=(0, 0, 1.0)):
        d = bpy.data.lights.new(name, "AREA")
        d.energy, d.color, d.size = energie, col, groesse
        o = bpy.data.objects.new(name, d)
        sc.collection.objects.link(o)
        o.location = ort
        o.rotation_euler = (Vector(ziel) - Vector(ort)).to_track_quat("-Z", "Y").to_euler()
    licht("key", (2.4, -3.0, 3.0), 420, (1.0, 0.78, 0.55), 2.2)
    licht("fill", (-2.8, -2.2, 1.8), 130, (0.55, 0.68, 1.0), 3.0)
    licht("kante", (-1.2, 2.4, 2.6), 260, (0.6, 0.72, 1.0), 2.0)
    for y in (1.2,):
        punkt = bpy.data.lights.new("glut", "POINT")
        punkt.energy = 26
        punkt.color = (1.0, 0.5, 0.16)
        po = bpy.data.objects.new("glut", punkt)
        sc.collection.objects.link(po)
        po.location = (0.0, -0.55, y)
    cam_d = bpy.data.cameras.new("cam")
    cam_d.lens = 52
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    ziel = Vector((0.0, 0.0, 0.98))
    for n, pos in enumerate([(1.9, -4.4, 1.55), (-2.6, -3.6, 1.35), (3.6, 3.2, 1.7)]):
        cam.location = pos
        cam.rotation_euler = (ziel - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = vorschau if n == 0 else vorschau.replace(".png", "_%d.png" % (n + 1))
        bpy.ops.render.render(write_still=True)
        print("Vorschau", sc.render.filepath)
