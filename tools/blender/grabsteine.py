#!/usr/bin/env python3
"""Grabsteine und Totenkopf -> assets/models/grabsteine.glb

Aufruf ohne Fenster:  blender -b --python tools/blender/grabsteine.py
Mit Vorschau:         GRAB_VORSCHAU=/tmp/grab.png blender -b --python tools/blender/grabsteine.py
Achsen wie Godot: y nach oben, +z ist die Vorderseite, Ursprung am Boden in der Mitte.
Sechs Grabsteine mit den Maßen der alten Modelle, damit die Aufrufe im Spiel gleich bleiben:
  grave_A            breiter Bogenstein mit Rahmen, Totenkopfrelief und Klammern (2,0 x 2,1 m)
  grave_B            hoher Rundbogenstein mit Rahmen, Totenkopf und Schriftleisten (2,0 x 2,2 m)
  gravestone         schlichter, nach vorn geneigter Bogenstein auf Sockel (1,4 x 1,6 m)
  grave_A_destroyed  zerbrochener Bogenstein, linke Hälfte steht, rechts Schutt (2,0 x 2,1 m)
  gravemarker_A      schiefes Holzkreuz auf Steinfuß (0,8 x 1,2 m)
  gravemarker_B      schiefes Holzkreuz mit kleinem Totenkopf (0,8 x 1,2 m)
  totenkopf          Schädel mit Kiefer, Kiefer unten am Boden, schaut nach +z (0,46 m breit)
Materialnamen vergibt das Spiel in Lib.named(): stone, stone_dark, iron, darksteel, bronze, wood, bone, char.
Die Scheitelfarben multipliziert Lib._vc mit der Materialfarbe (heller oben, Moos/Dreck unten).
"""
import math, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from netz import Netz, v, norm, fbm, rot, export

HIER = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(os.path.join(HIER, "..", "..", "assets", "models", "grabsteine.glb"))
TAU = math.tau
W = (1.0, 1.0, 1.0)


# ================================================================ Scheitelfarben

def klemme(x):
    return max(0.0, min(1.0, x))


def stein(p):
    """Helligkeit oben, Moos unten (wie tafeln.py)."""
    x, y, z = float(p[0]), float(p[1]), float(p[2])
    h = 0.86 + 0.12 * (0.5 + 0.5 * fbm(v(x * 5.0 + 2.0, y * 5.0, z * 5.0), 3))
    fleck = 0.5 + 0.5 * fbm(v(x * 2.2, y * 2.2 + 7.0, z * 2.2), 3)
    moos = klemme((0.30 - y) / 0.24) * (0.35 + 0.65 * fleck) * 0.55
    return (h * (1 - 0.30 * moos), h * (1 - 0.10 * moos), h * (1 - 0.46 * moos))


def holz(p, basis=0.92):
    x, y, z = float(p[0]), float(p[1]), float(p[2])
    h = basis + 0.07 * fbm(v(x * 6.0 + 1.0, y * 3.0, z * 6.0), 3)
    dreck = klemme((0.50 - y) / 0.45) * 0.30
    h = klemme(h - dreck * 0.30)
    return (h, h * 0.95, h * 0.88)


def eisen(p):
    n = 0.5 + 0.5 * fbm(v(float(p[0]) * 7.0, float(p[1]) * 7.0 + 3.0, float(p[2]) * 7.0), 3)
    h = 0.82 + 0.18 * n
    return (h, h, h)


def knochen(d):
    """Hell oben, schmutzig unten, hinten etwas dunkler."""
    h = 0.76 + 0.24 * max(-1.0, min(1.0, float(d[1]))) - 0.10 * max(0.0, float(-d[2]))
    h = klemme(h) * 0.92 + 0.08
    return (h, h * 0.97, h * 0.90)


def stein_relief(d):
    """Scheitelfarbe eines gemeißelten Reliefs aus Stein."""
    h = 0.80 + 0.18 * max(-1.0, min(1.0, float(d[1])))
    return (h, h, h * 0.97)


# ================================================================ Formen (wie tafeln.py)

def umriss_ccw(o):
    a = 0.0
    for i in range(len(o)):
        x0, y0 = o[i]
        x1, y1 = o[(i + 1) % len(o)]
        a += x0 * y1 - x1 * y0
    return list(o) if a > 0 else list(o)[::-1]


def einruecken(o, d):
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
    return [(-w + e, -t), (w - e, -t), (w, -t + e), (w, t - e), (w - e, t), (-w + e, t), (-w, t - e), (-w, -t + e)]


def bogen(p0, p1, p2, n):
    out = []
    for i in range(n + 1):
        t = i / n
        a, b, c = (1 - t) ** 2, 2 * t * (1 - t), t * t
        out.append((a * p0[0] + b * p1[0] + c * p2[0], a * p0[1] + b * p1[1] + c * p2[1]))
    return out


def rohr(m, pts, rad, mat, col=None, seiten=6, flat=1.0, ref=None, geschlossen=False):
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


def niete(m, x, y, z, r, mat="bronze", col=W):
    m.blob(v(x, y, z), (r, r, r * 0.62), mat, res=1, amp=0.04, freq=1.0, col=lambda d: col)


def geroll(m, liste):
    """Steinbrocken: (x, y, z, (rx, ry, rz), Mat, saat, hell)."""
    for (c, r, mat, saat, hell) in liste:
        m.blob(v(*c), r, mat, res=2, amp=0.36, freq=1.8, facet=True, seed=saat + 11.0,
               col=lambda d, h=hell: (h, h * 1.04, h * 0.88))


def riss(m, pts, dicke=0.0085):
    rohr(m, pts, dicke, "char", col=W, seiten=4, flat=0.45, ref=(0, 0, 1))


# ================================================================ Totenkopf

def kopf(m, c, s, tiefe=1.0, mat="bone", auge="char", kinn=True, col=None):
    """Schädel, Blick nach +z. c = Mitte unten, s = Größe (1 -> 0,40 m breit), tiefe = Tiefe (Relief < 1)."""
    cx, cy, cz = c

    def P(x, y, z):
        return v(cx + s * x, cy + s * y, cz + s * z * tiefe)

    def R(x, y, z):
        return (s * x, s * y, s * z * tiefe)

    cf = col if col else knochen
    dunkel = lambda d: W

    # Hirnschale
    m.blob(P(0, 0.33, -0.02), R(0.195, 0.19, 0.225), mat, res=3, amp=0.05, freq=1.3, col=cf, uv=0.8)
    # Stirn und Brauen
    m.blob(P(0, 0.30, 0.11), R(0.17, 0.068, 0.09), mat, res=2, amp=0.08, freq=1.6, col=cf)
    # Wangenbeine
    for sx in (-1, 1):
        m.blob(P(sx * 0.115, 0.185, 0.10), R(0.085, 0.062, 0.088), mat, res=2, amp=0.08, freq=1.8, col=cf)
    # Augenhöhlen und Nasenloch (dunkel)
    for sx in (-1, 1):
        m.blob(P(sx * 0.078, 0.252, 0.152), R(0.058, 0.052, 0.045), auge, res=2, amp=0.10, freq=1.5, col=dunkel)
    m.blob(P(0, 0.205, 0.172), R(0.030, 0.044, 0.034), auge, res=1, amp=0.10, freq=1.5, col=dunkel)
    # Oberkiefer
    m.blob(P(0, 0.14, 0.13), R(0.105, 0.078, 0.092), mat, res=2, amp=0.07, freq=1.7, col=cf)
    # Zähne oben und unten
    for i in range(6):
        tx = (i - 2.5) * 0.030
        m.blob(P(tx, 0.095, 0.186), R(0.013, 0.026, 0.022), mat, res=1, amp=0.05, freq=1.0, col=lambda d: (0.95, 0.93, 0.88))
        m.blob(P(tx, 0.042, 0.178), R(0.013, 0.024, 0.022), mat, res=1, amp=0.05, freq=1.0, col=lambda d: (0.92, 0.9, 0.85))
    # Mundspalt
    m.box(P(0, 0.068, 0.196), (s * 0.165, s * 0.013, max(0.012, s * 0.03 * tiefe)), auge, col=W)
    if kinn:
        # Unterkiefer mit breitem Kinn
        m.blob(P(0, 0.028, 0.075), R(0.125, 0.050, 0.095), mat, res=2, amp=0.07, freq=1.7, col=cf)
        for sx in (-1, 1):
            m.beam(P(sx * 0.135, 0.045, 0.03), P(sx * 0.165, 0.20, -0.05), s * 0.05, s * 0.065, mat, up=(0, 0, 1), col=cf(v(sx, 0.3, 0)))
    # Sprung im Knochen
    riss(m, [P(0.05, 0.50, 0.06), P(0.08, 0.44, 0.13), P(0.06, 0.38, 0.17), P(0.10, 0.34, 0.18)], dicke=0.007 * max(s, 0.5))


# ================================================================ Bausteine für Grabsteine

def rahmen_bogen(m, hw, y_start, y_ende, z, mat, sf, dick=0.085, tiefe=0.055, spann=0.36):
    """Erhabener Rahmen um ein Bogenfeld: senkrechte Leisten und Bogenrohr."""
    h = y_ende - y_start
    for sx in (-1, 1):
        m.box(v(sx * hw, (y_start + y_ende) / 2.0, z), (dick, h + dick, tiefe), mat, uv=0.7, col=sf(v(sx * hw, (y_start + y_ende) / 2.0, z)))
    m.box(v(0, y_start, z), (2 * hw + dick, dick, tiefe), mat, uv=0.7, col=sf(v(0, y_start, z)))
    links = bogen((hw, y_ende), (hw * (1 - spann), y_ende + spann * (y_ende - y_start) + 0.32), (0.0, y_ende + 0.42), 14)
    pts = links + [(-x, y) for x, y in reversed(links)][1:]
    rohr(m, [(x, y, z) for x, y in pts], dick * 0.5, mat, col=lambda p: sf(v(p[0], y_ende, p[2])), seiten=6, ref=(0, 0, 1))


def klammer(m, x, y, z, breit=0.16, hoch=0.06):
    """Eisenklammer mit drei Bronzenieten."""
    m.box(v(x, y, z), (breit, hoch, 0.028), "iron", uv=1.6, col=eisen(v(x, y, z)))
    for dx in (-breit * 0.36, 0.0, breit * 0.36):
        niete(m, x + dx, y, z + 0.014, hoch * 0.24, "bronze")


def bogen_umriss(hw, y0, y_schulter, y_spitze, spann=0.44):
    r_seite = bogen((hw, y_schulter), (hw * (1 - spann), y_schulter + (y_spitze - y_schulter) * 0.72), (0.0, y_spitze), 14)
    u = [(-hw + 0.02, y0), (hw - 0.02, y0), (hw, y0 + 0.04), (hw, y_schulter)]
    u += r_seite[1:]
    u += [(-x, y) for x, y in reversed(r_seite)][1:]
    u += [(-hw, y_schulter), (-hw, y0 + 0.04)]
    return u


# ================================================================ Die Grabsteine

def baue_grave_a():
    """Breiter Bogenstein mit Rahmen, Totenkopfrelief und Klammern (2,0 x 2,1 m)."""
    m = Netz("grave_A")
    sf = stein
    # Sockel: zwei abgestufte Platten
    sockel(m, achteck(1.0, 0.27, 0.08), 0.0, 0.17, "stone_dark", sf, bevel=0.03)
    sockel(m, achteck(0.93, 0.21, 0.06), 0.17, 0.31, "stone_dark", sf, bevel=0.025)
    # Platte mit Bogen
    koerper(m, bogen_umriss(0.89, 0.29, 1.48, 2.12, 0.42), -0.15, 0.15, "stone", sf, bevel=0.035, uv=0.5)
    # Dunkles Schriftfeld
    m.box(v(0, 1.00, 0.152), (1.42, 1.04, 0.022), "stone_dark", uv=0.9, col=(0.72, 0.74, 0.78))
    # Erhabener Rahmen über dem Feld (Seiten, unten) und Bogen darum
    hw = 0.77
    for sx in (-1, 1):
        m.box(v(sx * hw, 1.02, 0.172), (0.085, 1.20, 0.055), "stone_dark", uv=0.7, col=sf(v(sx * hw, 1.02, 0.17)))
    m.box(v(0, 0.445, 0.172), (1.625, 0.085, 0.055), "stone_dark", uv=0.7, col=sf(v(0, 0.45, 0.17)))
    links = bogen((hw, 1.59), (hw * 0.86, 1.96), (0.0, 2.03), 16)
    pts = links + [(-x, y) for x, y in reversed(links)][1:]
    rohr(m, [(x, y, 0.172) for x, y in pts], 0.045, "stone_dark", col=lambda p: sf(v(p[0], 1.6, p[2])), seiten=6, ref=(0, 0, 1))
    # Goldene Innenleisten
    for sx in (-1, 1):
        m.box(v(sx * 0.705, 1.0, 0.158), (0.018, 0.98, 0.02), "bronze", uv=1.2, col=W)
    m.box(v(0, 0.515, 0.158), (1.41, 0.018, 0.02), "bronze", uv=1.2, col=W)
    # Totenkopfrelief im Bogen
    kopf(m, (0.0, 1.10, 0.152 - 0.20 * 0.72 * 0.55 + 0.035), 0.72, tiefe=0.55, mat="stone", col=stein_relief)
    # Zwei gemeißelte Zeilen unter dem Kopf
    for cy, br in ((0.86, 0.62), (0.74, 0.48)):
        m.box(v(0, cy, 0.168), (br, 0.055, 0.022), "stone_dark", uv=0.9, col=(0.80, 0.82, 0.86))
    # Eisenklammern mit Nieten am Fuß
    for sx in (-0.62, -0.22, 0.22, 0.62):
        klammer(m, sx, 0.36, 0.158)
    # Nieten an den Rahmenecken
    for sx in (-1, 1):
        niete(m, sx * 0.735, 1.57, 0.202, 0.030, "bronze")
    # Risse
    riss(m, [(-0.86, 0.48, 0.153), (-0.83, 0.60, 0.153), (-0.87, 0.70, 0.153), (-0.82, 0.80, 0.153)])
    riss(m, [(0.80, 1.72, 0.153), (0.74, 1.80, 0.151), (0.70, 1.88, 0.147), (0.62, 1.94, 0.140)])
    riss(m, [(0.42, 2.02, 0.13), (0.36, 1.94, 0.150), (0.40, 1.86, 0.153), (0.33, 1.80, 0.153)])
    # Geröll
    geroll(m, [((0.98, 0.055, 0.26), (0.105, 0.070, 0.085), "stone", 1.0, 0.62),
               ((-0.95, 0.050, 0.24), (0.085, 0.060, 0.072), "stone_dark", 2.0, 0.64),
               ((0.72, 0.035, 0.40), (0.060, 0.040, 0.050), "stone", 3.0, 0.60),
               ((-0.66, 0.032, 0.38), (0.050, 0.034, 0.042), "stone", 4.0, 0.58)])
    return m


def baue_grave_b():
    """Hoher Rundbogenstein mit Rahmen, Totenkopf und Schriftleisten (2,0 x 2,2 m)."""
    m = Netz("grave_B")
    sf = stein
    sockel(m, achteck(1.0, 0.27, 0.08), 0.0, 0.17, "stone_dark", sf, bevel=0.03)
    sockel(m, achteck(0.92, 0.21, 0.06), 0.17, 0.32, "stone_dark", sf, bevel=0.025)
    # Platte mit hoch liegendem Rundbogen
    hw = 0.80
    koerper(m, bogen_umriss(hw, 0.30, 1.50, 2.19, 0.36), -0.14, 0.14, "stone", sf, bevel=0.035, uv=0.5)
    # Eingesetztes Feld
    m.box(v(0, 1.02, 0.142), (1.28, 1.08, 0.022), "stone_dark", uv=0.9, col=(0.68, 0.70, 0.75))
    # Strebepfeiler hinten
    m.box(v(0, 0.55, -0.20), (1.20, 0.46, 0.22), "stone_dark", uv=0.6, col=sf(v(0, 0.55, -0.2)), taper=0.86)
    # Rahmen: senkrechte Steine, Bogen
    for sx in (-1, 1):
        m.box(v(sx * 0.68, 0.98, 0.162), (0.085, 1.10, 0.055), "stone_dark", uv=0.7, col=sf(v(sx * 0.68, 0.98, 0.16)))
    m.box(v(0, 0.46, 0.162), (1.445, 0.085, 0.055), "stone_dark", uv=0.7, col=sf(v(0, 0.46, 0.16)))
    links = bogen((0.68, 1.52), (0.60, 1.96), (0.0, 2.07), 16)
    pts = links + [(-x, y) for x, y in reversed(links)][1:]
    rohr(m, [(x, y, 0.162) for x, y in pts], 0.045, "stone_dark", col=lambda p: sf(v(p[0], 1.55, p[2])), seiten=6, ref=(0, 0, 1))
    for sx in (-1, 1):
        m.box(v(sx * 0.622, 1.0, 0.150), (0.018, 1.02, 0.02), "bronze", uv=1.2, col=W)
    # Totenkopfrelief
    kopf(m, (0.0, 1.21, 0.142 - 0.20 * 0.72 * 0.55 + 0.035), 0.72, tiefe=0.55, mat="stone", col=stein_relief)
    # Schriftleisten: Kopfzeile, Trenner, drei Zeilen
    for cy, br, hh in ((0.98, 0.72, 0.060), (0.885, 0.84, 0.016), (0.79, 0.86, 0.052), (0.70, 0.80, 0.052), (0.61, 0.62, 0.052), (0.515, 0.32, 0.014)):
        m.box(v(0, cy, 0.158), (br, hh, 0.024), "stone_dark", uv=0.9, col=(0.80, 0.82, 0.86))
    # Eisenklammern am Fuß und an den Schultern
    for sx in (-0.52, 0.0, 0.52):
        klammer(m, sx, 0.365, 0.148)
    for sx in (-1, 1):
        m.box(v(sx * 0.62, 1.56, 0.150), (0.10, 0.05, 0.03), "iron", uv=1.6, col=eisen(v(sx * 0.62, 1.56, 0.15)))
        niete(m, sx * 0.62, 1.56, 0.168, 0.016, "bronze")
    # Eckknäufe
    for sx in (-1, 1):
        niete(m, sx * 0.648, 1.42, 0.192, 0.026, "bronze")
    # Risse
    riss(m, [(0.78, 0.60, 0.143), (0.75, 0.70, 0.143), (0.79, 0.80, 0.143), (0.74, 0.90, 0.143)])
    riss(m, [(-0.66, 1.74, 0.143), (-0.60, 1.82, 0.141), (-0.54, 1.90, 0.133), (-0.50, 1.97, 0.120)])
    riss(m, [(-0.20, 2.16, 0.10), (-0.15, 2.07, 0.135), (-0.20, 1.99, 0.143)])
    # Geröll
    geroll(m, [((-0.99, 0.055, 0.24), (0.10, 0.068, 0.082), "stone", 5.0, 0.62),
               ((0.96, 0.050, 0.26), (0.088, 0.058, 0.070), "stone_dark", 6.0, 0.64),
               ((-0.60, 0.034, 0.40), (0.058, 0.038, 0.048), "stone", 7.0, 0.60),
               ((0.70, 0.032, 0.39), (0.050, 0.034, 0.042), "stone_dark", 8.0, 0.58)])
    return m


def baue_gravestone():
    """Schlichter, nach vorn geneigter Bogenstein auf kleinem Sockel (1,4 x 1,6 m)."""
    m = Netz("gravestone")
    sf = stein
    sockel(m, achteck(0.72, 0.24, 0.07), 0.0, 0.15, "stone_dark", sf, bevel=0.028)
    sockel(m, achteck(0.64, 0.19, 0.055), 0.15, 0.26, "stone_dark", sf, bevel=0.02)
    # Steinplatte in einem eigenen Netz, dann geneigt eingesetzt
    u = Netz("gravestone_platte")
    koerper(u, bogen_umriss(0.55, 0.0, 0.95, 1.44, 0.40), -0.11, 0.11, "stone", sf, bevel=0.03, uv=0.5)
    # Eingesetztes dunkles Feld
    u.box(v(0, 0.66, 0.112), (0.86, 0.86, 0.02), "stone_dark", uv=0.9, col=(0.70, 0.72, 0.77))
    # Gemeißeltes Kreuz
    u.box(v(0, 0.80, 0.126), (0.075, 0.56, 0.028), "stone_dark", uv=0.8, col=(0.84, 0.86, 0.9))
    u.box(v(0, 0.90, 0.126), (0.36, 0.075, 0.028), "stone_dark", uv=0.8, col=(0.84, 0.86, 0.9))
    # Rahmen
    for sx in (-1, 1):
        u.box(v(sx * 0.43, 0.58, 0.122), (0.06, 0.76, 0.04), "stone_dark", uv=0.7, col=sf(v(sx * 0.43, 0.58, 0.12)))
    u.box(v(0, 0.205, 0.122), (0.92, 0.06, 0.04), "stone_dark", uv=0.7, col=sf(v(0, 0.205, 0.12)))
    # Risse und Bruchkante
    riss(u, [(-0.50, 0.30, 0.118), (-0.46, 0.42, 0.118), (-0.50, 0.52, 0.118), (-0.45, 0.62, 0.118)])
    riss(u, [(0.46, 1.08, 0.118), (0.40, 1.16, 0.112), (0.34, 1.24, 0.096), (0.28, 1.30, 0.076)])
    klammer(u, 0.0, 0.19, 0.118, 0.14, 0.05)
    # geneigt und leicht gedreht auf den Sockel
    R = rot((0, 0, 1), 0.06) @ rot((1, 0, 0), 0.11)
    m.merge(u, R, t=(0.0, 0.235, -0.03))
    # Geröll und ein abgebrochenes Stück am Fuß
    geroll(m, [((0.76, 0.045, 0.20), (0.085, 0.055, 0.070), "stone", 9.0, 0.62),
               ((-0.74, 0.042, 0.16), (0.065, 0.045, 0.058), "stone_dark", 10.0, 0.64),
               ((0.42, 0.050, 0.36), (0.090, 0.050, 0.075), "stone", 11.0, 0.60)])
    return m


def baue_grave_destroyed():
    """Zerbrochener Bogenstein: linke Hälfte steht, rechts Schutt (2,0 x 2,1 m)."""
    m = Netz("grave_A_destroyed")
    sf = stein
    # Sockel, in der Mitte gebrochen
    sockel(m, [(-1.0, -0.27), (-0.04, -0.27), (0.03, -0.10), (-0.02, 0.06), (-0.10, 0.27), (-1.0, 0.27), (-0.96, 0.0)][::-1], 0.0, 0.17, "stone_dark", sf, bevel=0.03)
    sockel(m, [(0.12, -0.26), (1.0, -0.26), (0.97, 0.02), (1.0, 0.26), (0.08, 0.26), (0.15, 0.10), (0.10, -0.06)], 0.0, 0.16, "stone_dark", sf, bevel=0.03)
    # Linke stehende Hälfte mit Bogenrest
    links = [(-0.90, 0.16), (-0.08, 0.16), (-0.04, 0.62), (-0.16, 0.95), (-0.02, 1.28), (-0.12, 1.56), (-0.34, 1.82), (-0.64, 1.92), (-0.88, 1.74)]
    koerper(m, links, -0.15, 0.15, "stone", sf, bevel=0.035, uv=0.5)
    # Rechte niedrige Hälfte mit Bruchkante
    rechts = [(0.14, 0.16), (0.93, 0.16), (0.93, 0.90), (0.68, 0.84), (0.46, 1.00), (0.26, 0.80), (0.12, 0.88)]
    koerper(m, rechts, -0.14, 0.14, "stone", sf, bevel=0.035, uv=0.5)
    # Rahmenteile, die stehen geblieben sind
    m.box(v(-0.78, 1.22, 0.172), (0.085, 0.86, 0.055), "stone_dark", uv=0.7, col=sf(v(-0.78, 1.22, 0.17)))
    m.box(v(-0.44, 0.36, 0.172), (0.74, 0.085, 0.055), "stone_dark", uv=0.7, col=sf(v(-0.44, 0.36, 0.17)))
    m.box(v(-0.10, 0.86, 0.165), (0.07, 0.56, 0.05), "stone_dark", uv=0.7, col=sf(v(-0.1, 0.86, 0.16)))
    # Rest des Bogens links oben
    lb = bogen((-0.78, 1.64), (-0.70, 1.90), (-0.54, 1.98), 8)
    rohr(m, [(x, y, 0.172) for x, y in lb], 0.045, "stone_dark", col=lambda p: sf(v(p[0], 1.7, p[2])), seiten=6, ref=(0, 0, 1))
    # Totenkopfrelief, halb vom Bruch getroffen, auf dem linken Teil
    kopf(m, (-0.50, 1.02, 0.152 - 0.20 * 0.58 * 0.55 + 0.035), 0.58, tiefe=0.55, mat="stone", col=stein_relief, kinn=False)
    # Einschubfeld-Rest
    m.box(v(-0.44, 0.62, 0.152), (0.70, 0.44, 0.022), "stone_dark", uv=0.9, col=(0.68, 0.70, 0.75))
    for cy, br in ((0.72, 0.46), (0.60, 0.34)):
        m.box(v(-0.44, cy, 0.166), (br, 0.05, 0.022), "stone_dark", uv=0.9, col=(0.80, 0.82, 0.86))
    # Umgestürztes Bruchstück vorn
    f = Netz("grab_bruch")
    koerper(f, [(-0.42, 0.0), (0.40, 0.0), (0.44, 0.52), (0.22, 0.70), (-0.20, 0.62), (-0.44, 0.36)], -0.11, 0.11, "stone", sf, bevel=0.03)
    f.box(v(0.0, 0.28, 0.112), (0.52, 0.07, 0.022), "stone_dark", uv=0.9, col=(0.80, 0.82, 0.86))
    f.box(v(0.0, 0.40, 0.112), (0.34, 0.07, 0.022), "stone_dark", uv=0.9, col=(0.80, 0.82, 0.86))
    riss(f, [(-0.30, 0.10, 0.118), (-0.22, 0.24, 0.118), (-0.28, 0.38, 0.118), (-0.18, 0.46, 0.118)])
    m.merge(f, rot((0, 0, 1), 0.28) @ rot((1, 0, 0), -1.28), t=(0.28, 0.20, 0.34))
    # Einsinkende Plattenstücke hinten rechts
    g = Netz("grab_stueck")
    koerper(g, [(-0.30, -0.22), (0.32, -0.20), (0.26, 0.14), (0.04, 0.26), (-0.26, 0.10)], -0.08, 0.08, "stone", sf, bevel=0.025)
    m.merge(g, rot((0, 0, 1), -0.5) @ rot((1, 0, 0), -1.45), t=(0.60, 0.09, -0.30))
    # Risse
    riss(m, [(-0.86, 0.42, 0.153), (-0.82, 0.54, 0.153), (-0.86, 0.66, 0.153), (-0.80, 0.76, 0.153)])
    riss(m, [(0.80, 0.30, 0.143), (0.76, 0.42, 0.143), (0.82, 0.54, 0.143), (0.76, 0.64, 0.143)])
    # Klammern an den heilen Stellen
    klammer(m, -0.60, 0.215, 0.158)
    klammer(m, 0.48, 0.21, 0.148)
    # viel Geröll
    geroll(m, [((0.06, 0.07, 0.30), (0.13, 0.085, 0.10), "stone", 12.0, 0.62),
               ((-0.12, 0.05, 0.44), (0.08, 0.055, 0.065), "stone_dark", 13.0, 0.64),
               ((0.90, 0.06, 0.36), (0.11, 0.070, 0.085), "stone_dark", 14.0, 0.60),
               ((-0.98, 0.05, 0.28), (0.085, 0.058, 0.070), "stone", 15.0, 0.60),
               ((0.44, 0.04, 0.58), (0.060, 0.040, 0.050), "stone", 16.0, 0.58),
               ((-0.55, 0.035, 0.42), (0.052, 0.034, 0.044), "stone_dark", 17.0, 0.58)])
    return m


def baue_kreuz(name, hoehe, quer_y, quer_breit, neigung_z, neigung_x, saat, kopf_dran=False):
    """Holzkreuz auf Steinfuß, schief in den Boden gesetzt."""
    m = Netz(name)
    sf = stein
    # Steinfuß: zwei Brocken und ein flacher Stein
    m.box(v(0, 0.06, 0), (0.44, 0.12, 0.36), "stone_dark", uv=0.6, col=sf(v(0, 0.06, 0.1)), taper=0.82)
    geroll(m, [((0.20, 0.05, 0.12), (0.08, 0.05, 0.065), "stone", saat + 1.0, 0.62),
               ((-0.19, 0.045, -0.06), (0.07, 0.045, 0.06), "stone_dark", saat + 2.0, 0.64)])
    k = Netz(name + "_holz")
    # Pfosten
    k.box(v(0, hoehe / 2.0, 0), (0.105, hoehe, 0.10), "wood", uv=0.6, col=holz(v(0, hoehe * 0.5, 0)), taper=0.78)
    # Querbalken, leicht durchhängend
    k.box(v(0, quer_y, 0.005), (quer_breit, 0.105, 0.095), "wood", uv=0.6, col=holz(v(0, quer_y, 0.0)))
    # abgeschrägte Enden
    for sx in (-1, 1):
        k.box(v(sx * (quer_breit / 2.0 + 0.025), quer_y, 0.005), (0.07, 0.07, 0.085), "wood", rot((0, 0, 1), sx * 0.5), uv=0.6, col=holz(v(sx * 0.3, quer_y, 0.0)))
    # Eisenband am Fuß und an der Kreuzung
    k.box(v(0, 0.30, 0.0), (0.135, 0.065, 0.13), "iron", uv=1.6, col=eisen(v(0, 0.30, 0.0)))
    for sy, sz in ((0.27, 0.068), (0.33, 0.068), (0.27, -0.068), (0.33, -0.068)):
        niete(k, 0.0, sy, sz, 0.014, "bronze")
    k.box(v(0, quer_y, 0.0), (0.135, 0.14, 0.13), "iron", uv=1.6, col=eisen(v(0, quer_y, 0.0)))
    for sy in (-0.045, 0.045):
        niete(k, 0.068, quer_y + sy, 0.0, 0.014, "bronze")
    # Riss im Holz
    riss(k, [(0.02, hoehe - 0.22, 0.052), (-0.015, hoehe - 0.34, 0.052), (0.01, hoehe - 0.46, 0.052)], dicke=0.007)
    R = rot((0, 0, 1), neigung_z) @ rot((1, 0, 0), neigung_x)
    m.merge(k, R, t=(0.0, 0.10, 0.0))
    if kopf_dran:
        # kleiner Totenkopf vor der Kreuzung, mit Eisenlasche
        w = Netz(name + "_kopf")
        kopf(w, (0, 0, 0), 0.46, tiefe=0.95, mat="bone")
        m.merge(w, R, t=(0.0, quer_y - 0.19, 0.075))
        m.merge(_lasche(), R, t=(0.0, quer_y - 0.12, 0.045))
    return m


def _lasche():
    """Kurze Eisenlasche mit nieten, die den Kopf am Kreuz hält."""
    w = Netz("lasche")
    w.box(v(0, 0.0, 0.0), (0.11, 0.05, 0.02), "iron", uv=1.6, col=eisen(v(0, 0, 0)))
    for sx in (-0.035, 0.035):
        niete(w, sx, 0.0, 0.014, 0.014, "bronze")
    return w


def baue_gravemarker_a():
    return baue_kreuz("gravemarker_A", 1.10, 0.80, 0.66, 0.06, 0.05, 21.0)


def baue_gravemarker_b():
    return baue_kreuz("gravemarker_B", 1.04, 0.84, 0.66, -0.11, 0.09, 31.0, kopf_dran=True)


def baue_totenkopf():
    """Schädel, Kiefer unten am Boden, schaut nach +z."""
    m = Netz("skull")
    w = Netz("skull_kopf")
    kopf(w, (0.0, 0.0, 0.0), 1.12, tiefe=1.0, mat="bone")
    m.merge(w, None, t=(0.0, 0.035, 0.0))
    return m


# ================================================================ Export
export([baue_grave_a(), baue_grave_b(), baue_gravestone(), baue_grave_destroyed(),
        baue_gravemarker_a(), baue_gravemarker_b(), baue_totenkopf()], OUT)

# ================================================================ Vorschau (nur mit GRAB_VORSCHAU)
vorschau = os.environ.get("GRAB_VORSCHAU")
if vorschau:
    import bpy
    from mathutils import Vector
    farben = {
        "stone": ((0.62, 0.59, 0.54), 0.0, 0.9), "stone_dark": ((0.40, 0.40, 0.43), 0.0, 0.92),
        "iron": ((0.20, 0.19, 0.18), 0.75, 0.55), "darksteel": ((0.27, 0.27, 0.29), 0.8, 0.45),
        "bronze": ((0.66, 0.46, 0.27), 0.9, 0.42), "wood": ((0.42, 0.30, 0.20), 0.0, 0.8),
        "bone": ((0.78, 0.72, 0.60), 0.0, 0.7), "char": ((0.08, 0.07, 0.06), 0.2, 0.8),
    }
    for mat in bpy.data.materials:
        mat.use_nodes = True
        nt = mat.node_tree
        p = nt.nodes["Principled BSDF"]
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
    # Blender-Achsen: x rechts, -y vorn, z oben. Alle nebeneinander aufstellen.
    felder = [("grave_A", 0.0), ("grave_B", 2.35), ("gravestone", 4.7), ("grave_A_destroyed", 6.55),
              ("gravemarker_A", 8.95), ("gravemarker_B", 10.15), ("skull", 11.55)]
    for name, x in felder:
        bpy.data.objects[name].location = (x, 0.0, 0.0)
    sc = bpy.context.scene
    try:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    except Exception:
        sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 1800, 900
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.035, 0.04, 0.055, 1.0)
    sc.world = world

    def licht(name, ort, energie, col, groesse, ziel=(5.8, 0, 1.0)):
        d = bpy.data.lights.new(name, "AREA")
        d.energy, d.color, d.size = energie, col, groesse
        o = bpy.data.objects.new(name, d)
        sc.collection.objects.link(o)
        o.location = ort
        o.rotation_euler = (Vector(ziel) - Vector(ort)).to_track_quat("-Z", "Y").to_euler()
    licht("key", (8.5, -9.0, 6.0), 2600, (1.0, 0.78, 0.55), 5.0)
    licht("fill", (-2.0, -8.0, 3.5), 900, (0.55, 0.68, 1.0), 6.0)
    licht("kante", (5.0, 3.0, 5.0), 1100, (0.6, 0.72, 1.0), 5.0)
    cam_d = bpy.data.cameras.new("cam")
    cam_d.lens = 42
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    ziel = Vector((5.9, 0.0, 1.0))
    for n, pos in enumerate([(5.9, -12.5, 3.2), (5.9, -8.5, 4.0), (11.0, -9.0, 2.6)]):
        cam.location = pos
        cam.rotation_euler = (Vector(ziel if n < 2 else (9.5, 0, 0.8)) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = vorschau if n == 0 else vorschau.replace(".png", "_%d.png" % (n + 1))
        bpy.ops.render.render(write_still=True)
        print("Vorschau", sc.render.filepath)
