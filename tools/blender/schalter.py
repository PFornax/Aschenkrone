#!/usr/bin/env python3
"""Schalter im Spiel (Hebel und Winde) -> assets/models/schalter.glb

Aufruf ohne Fenster:  blender -b --python tools/blender/schalter.py
Mit Vorschau:         SCHALTER_VORSCHAU=/tmp/schalter.png blender -b --python tools/blender/schalter.py
Achsen wie Godot: y nach oben, +z ist die Vorderseite, Ursprung am Boden in der Mitte.
Jeder Schalter besteht aus zwei Netzen; das bewegte Teil hat seinen Ursprung im Drehpunkt:
  hebel         Sockel (Stein, Eisen, Bronze) mit Lagerbock, Drehpunkt bei (0, 0.83, 0)
  hebel_griff   Hebelarm mit Lederwicklung und Bronzeknauf, dreht um x (Godot: 0.65 -> -0.65)
  winde         Sockel mit Windenrahmen, Achse und Seiltrommel, Radmitte bei (0, 1.05, 0.40)
  winde_rad     Rad mit sechs Speichen, Krone am Rand, Kurbel und Glutnabe, dreht um z
Materialnamen vergibt das Spiel in Lib.named(): stone, stone_dark, iron, darksteel, bronze, wood,
leather_dark, chain, ember, char.
Die Scheitelfarben multipliziert Lib._vc mit der Materialfarbe (heller oben, Dreck unten).
"""
import math, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from netz import Netz, v, norm, fbm, rot, export

HIER = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(os.path.join(HIER, "..", "..", "assets", "models", "schalter.glb"))
TAU = math.tau
W = (1.0, 1.0, 1.0)
METALL = (0.95, 0.95, 0.97)


# ================================================================ Scheitelfarben

def klemme(x):
    return max(0.0, min(1.0, x))


def stein(p):
    """Helligkeit oben, Moos unten (wie tafeln.py)."""
    x, y, z = float(p[0]), float(p[1]), float(p[2])
    h = 0.86 + 0.12 * (0.5 + 0.5 * fbm(v(x * 5.0 + 2.0, y * 5.0, z * 5.0), 3))
    fleck = 0.5 + 0.5 * fbm(v(x * 2.2, y * 2.2 + 7.0, z * 2.2), 3)
    moos = klemme((0.22 - y) / 0.20) * (0.35 + 0.65 * fleck) * 0.55
    return (h * (1 - 0.30 * moos), h * (1 - 0.10 * moos), h * (1 - 0.46 * moos))


def holz(p, basis=0.92):
    x, y, z = float(p[0]), float(p[1]), float(p[2])
    h = basis + 0.07 * fbm(v(x * 6.0 + 1.0, y * 3.0, z * 6.0), 3)
    dreck = klemme((0.80 - y) / 0.60) * 0.30
    h = klemme(h - dreck * 0.30)
    return (h, h * 0.95, h * 0.88)


def eisen(p):
    n = 0.5 + 0.5 * fbm(v(float(p[0]) * 7.0, float(p[1]) * 7.0 + 3.0, float(p[2]) * 7.0), 3)
    h = 0.82 + 0.18 * n
    return (h, h, h)


# ================================================================ Bausteine

def zylinder(m, cx, cz, prof, mat, col=W, seiten=14, uv=1.0, dreh=0.0):
    """Drehkoerper um die Hochachse: Profil [(r, y), ...] von unten nach oben."""
    ringe = []
    for r, y in prof:
        ring = []
        for k in range(seiten + 1):
            a = k / seiten * TAU + dreh
            p = v(cx + r * math.sin(a), y, cz + r * math.cos(a))
            ring.append(m.vert(p, None, col(p) if callable(col) else col))
        ringe.append(ring)
    lauf = 0.0
    for i in range(len(ringe) - 1):
        a, b = ringe[i], ringe[i + 1]
        dl = abs(prof[i + 1][1] - prof[i][1])
        for k in range(seiten):
            q = (a[k], a[k + 1], b[k + 1], b[k])
            u0 = k / seiten * uv * (TAU * max(prof[i][0], 0.05))
            u1 = (k + 1) / seiten * uv * (TAU * max(prof[i][0], 0.05))
            m.face(q, [(u0, lauf), (u1, lauf), (u1, lauf + dl), (u0, lauf + dl)], mat)
        lauf += dl
    kappe_unten = ringe[0][::-1]
    m.face(kappe_unten, [(m.P[q][0], m.P[q][2]) for q in kappe_unten], mat)
    kappe_oben = ringe[-1][:seiten]
    m.face(kappe_oben, [(m.P[q][0], m.P[q][2]) for q in kappe_oben], mat)


def achse(m, a, b, rad, mat, seiten=12, col=W, rund=False):
    """Drehkoerper von Punkt a nach Punkt b (Achse beliebig), rad Zahl oder Liste."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    n = 6 if rund else 1
    pts = [a + (b - a) * (i / n) for i in range(n + 1)]
    rr = [rad] * (n + 1)
    m.tube(pts, rr, mat, sides=seiten, col=lambda t: col)


def ring_xy(m, cy, cz, R, r, mat, seg=28, seiten=8, col=W, achse_y=0.0, cx=0.0):
    """Wulst in der x/y-Ebene um (cx, cy, cz), zeigt nach +z."""
    pts = [v(cx + math.cos(i / seg * TAU) * R, cy + math.sin(i / seg * TAU) * R, cz) for i in range(seg + 1)]
    m.tube(pts, [r] * len(pts), mat, sides=seiten, col=lambda t: col, cap=False)


def niete(m, p, r, mat="bronze", col=METALL):
    m.blob(np.asarray(p, float), (r, r, r * 0.7), mat, res=1, amp=0.04, freq=1.0, col=lambda d: col)


def funke(m, p, r, mat="ember", col=W):
    """Facettierter Glutstein, zeigt nach +z."""
    x, y, z = p
    pts = [v(x + math.cos(i / 6 * TAU) * r, y + math.sin(i / 6 * TAU) * r, z) for i in range(6)]
    spitze = m.vert(v(x, y, z + r * 1.1), None, col)
    ids = [m.vert(q, None, col) for q in pts]
    for i in range(6):
        m.face((ids[i], ids[(i + 1) % 6], spitze), [(0.5, 0.0), (0.6, 0.2), (0.5, 0.5)], mat)


def schraeg_plakette(m, y, z, hoch, breit, winkel, col=W, raid=0.17):
    """Bronzerahmen mit dunklem Feld und Glutstein, leicht geneigt (Winkel um x)."""
    R = rot((1, 0, 0), winkel)
    m.box(v(0, y, z), (breit + 0.05, hoch + 0.05, 0.022), "bronze", R, uv=1.2, col=col)
    m.box(v(0, y, z + 0.010), (breit, hoch, 0.022), "iron", R, uv=1.0, col=METALL)
    # Glutraute in der Mitte
    R2 = R @ rot((0, 0, 1), math.pi / 4)
    m.box(v(0, y, z + 0.022), (raid * 0.86, raid * 0.86, 0.016), "ember", R2, uv=2.0, col=W)
    # zwei kleine Leisten darunter und darueber
    for s in (-1, 1):
        m.box(R @ v(0, s * hoch * 0.36, 0.020) + v(0, y, z), (breit * 0.62, 0.018, 0.014), "rune_line", R, uv=2.0, col=W)


def geroll(m, liste):
    """Steinbrocken am Sockel: (x, y, z, (rx, ry, rz), Mat, saat, hell)."""
    for (c, r, mat, saat, hell) in liste:
        m.blob(v(*c), r, mat, res=2, amp=0.36, freq=1.8, facet=True, seed=saat + 11.0,
               col=lambda d, h=hell: (h, h * 1.04, h * 0.88))


# ================================================================ Hebel

def baue_hebel():
    """Sockel des Hebels. Drehpunkt des Griffs: (0, 0.83, 0)."""
    m = Netz("hebel")
    sf = stein
    # Achteckige Steinplatte
    zylinder(m, 0, 0, [(0.02, 0.0), (0.40, 0.0), (0.44, 0.035), (0.44, 0.10), (0.38, 0.16), (0.02, 0.16)], "stone_dark", sf, seiten=8)
    # Eisenkragen ueber der Platte, mit Bronzewulst
    zylinder(m, 0, 0, [(0.02, 0.14), (0.32, 0.14), (0.35, 0.17), (0.35, 0.25), (0.30, 0.29), (0.02, 0.29)], "iron", eisen, seiten=8)
    zylinder(m, 0, 0, [(0.335, 0.195), (0.355, 0.205), (0.355, 0.225), (0.335, 0.235)], "bronze", METALL, seiten=8)
    # Steinerner Schaft, nach oben verjuengt (12 cm tiefer als zuvor)
    m.box(v(0, 0.47, 0), (0.44, 0.44, 0.44), "stone", uv=0.6, col=sf(v(0, 0.47, 0.2)), taper=0.80)
    # Traeger-Band aus Bronze unter dem Lager
    zylinder(m, 0, 0, [(0.02, 0.60), (0.215, 0.60), (0.235, 0.62), (0.235, 0.67), (0.20, 0.70), (0.02, 0.70)], "bronze", METALL, seiten=8)
    # Eisenkappe mit Lagerbock (zwei Wangen)
    zylinder(m, 0, 0, [(0.02, 0.68), (0.22, 0.68), (0.245, 0.71), (0.245, 0.765), (0.19, 0.80), (0.02, 0.80)], "iron", eisen, seiten=8)
    for sx in (-1, 1):
        m.box(v(sx * 0.115, 0.835, 0.0), (0.055, 0.19, 0.24), "darksteel", uv=1.4, col=METALL, taper=0.86)
        niete(m, v(sx * 0.115, 0.78, 0.125), 0.022, "bronze")
        niete(m, v(sx * 0.115, 0.78, -0.125), 0.022, "bronze")
    # Achse durch die Wangen, mit Bronzekappen
    achse(m, (-0.17, 0.83, 0.0), (0.17, 0.83, 0.0), 0.055, "darksteel", seiten=12, col=METALL, rund=True)
    for sx in (-1, 1):
        niete(m, v(sx * 0.175, 0.83, 0.0), 0.045, "bronze")
    # Schild vorn: Bronzerahmen, dunkles Feld, Glutraute (wie die Tafeln)
    neigung = -math.atan2(0.44 * 0.20 * 0.5, 0.44)
    schraeg_plakette(m, 0.47, 0.208, 0.15, 0.18, neigung, sf(v(0, 0.47, 0.2)))
    # Nieten an den Ecken des Schafts
    for sy in (0.31, 0.635):
        for sx in (-1, 1):
            hw = 0.22 - 0.044 * ((sy - 0.25) / 0.44)
            niete(m, v(sx * (hw - 0.045), sy, hw), 0.018, "bronze")
    # Riss im Stein
    m.tube([v(-0.18, 0.29, 0.221), v(-0.15, 0.35, 0.213), v(-0.17, 0.41, 0.205)], [0.008] * 3, "char", sides=4, col=lambda t: W)
    # Geroell am Fuss
    geroll(m, [((0.46, 0.045, 0.26), (0.085, 0.055, 0.070), "stone", 1.0, 0.62),
               ((-0.44, 0.040, 0.22), (0.070, 0.048, 0.062), "stone_dark", 2.0, 0.66),
               ((0.30, 0.028, 0.46), (0.048, 0.032, 0.040), "stone", 3.0, 0.60)])
    return m


def baue_hebel_griff():
    """Hebelarm, Ursprung im Drehpunkt (0, 0.83, 0) des Sockels."""
    m = Netz("hebel_griff")
    # Arm aus dunklem Stahl, nach oben schmaler; reicht durchgehend bis in den Knauf
    m.box(v(0, 0.40, 0), (0.078, 0.88, 0.088), "darksteel", uv=1.4, col=METALL, taper=0.82)
    # Unteres Ende: kleiner Eisenklotz unter der Achse
    m.box(v(0, -0.055, 0), (0.10, 0.10, 0.10), "iron", uv=1.4, col=METALL)
    # Lederwicklung um den Griff
    prof = []
    for i in range(10):
        y = 0.39 + i * 0.044
        r = 0.066 if i % 2 == 0 else 0.056
        prof.append((r, y))
    zylinder(m, 0, 0, prof, "leather_dark", lambda p: (0.95, 0.92, 0.9), seiten=10)
    # Eisenbaender ueber und unter der Wicklung, das obere sitzt am Knauf
    for y in (0.375, 0.775):
        zylinder(m, 0, 0, [(0.060, y), (0.072, y + 0.012), (0.072, y + 0.03), (0.060, y + 0.042)], "iron", METALL, seiten=10)
    # Bronzeknauf mit kleiner Krone (wie die Feuerschale) und Glutstein, sitzt auf dem Arm
    zylinder(m, 0, 0, [(0.045, 0.80), (0.058, 0.82), (0.088, 0.855), (0.094, 0.895), (0.080, 0.93), (0.050, 0.955), (0.035, 0.965)], "bronze", METALL, seiten=12)
    zylinder(m, 0, 0, [(0.060, 0.89), (0.078, 0.91), (0.062, 0.94), (0.03, 0.95)], "iron", METALL, seiten=12)
    m.blob(v(0, 0.975, 0), (0.040, 0.045, 0.040), "ember", res=2, amp=0.25, freq=1.2, facet=True, col=lambda d: W)
    return m


# ================================================================ Winde

def baue_winde():
    """Windenrahmen. Radmitte: (0, 1.05, 0.40)."""
    m = Netz("winde")
    sf = stein
    # Achteckige Steinplatte, zweistufig
    zylinder(m, 0, 0, [(0.02, 0.0), (0.48, 0.0), (0.53, 0.04), (0.53, 0.12), (0.46, 0.19), (0.02, 0.19)], "stone_dark", sf, seiten=8)
    zylinder(m, 0, 0, [(0.02, 0.19), (0.38, 0.19), (0.41, 0.22), (0.41, 0.30), (0.34, 0.36), (0.02, 0.36)], "stone_dark", sf, seiten=8)
    # Eisenkragen mit Bronzewulst
    zylinder(m, 0, 0, [(0.02, 0.33), (0.31, 0.33), (0.34, 0.36), (0.34, 0.43), (0.28, 0.47), (0.02, 0.47)], "iron", eisen, seiten=16)
    zylinder(m, 0, 0, [(0.325, 0.38), (0.35, 0.39), (0.35, 0.41), (0.325, 0.42)], "bronze", METALL, seiten=16)
    # Zwei hölzerne Wangen mit Eisenbaendern
    for sx in (-1, 1):
        x = sx * 0.31
        c = v(x, 0.78, 0.10)
        m.box(c, (0.13, 0.66, 0.22), "wood", uv=0.7, col=holz(c, 0.92))
        for sy in (0.53, 1.02):
            m.box(v(x, sy, 0.10), (0.155, 0.075, 0.245), "iron", uv=1.4, col=METALL)
            for sz in (-1, 1):
                for sxx in (-1, 1):
                    niete(m, v(x + sxx * 0.0, sy, 0.10 + sz * 0.125), 0.016, "bronze")
        # Strebe schraeg nach hinten
        m.beam(v(x, 0.48, -0.22), v(x, 1.0, 0.02), 0.09, 0.09, "wood", up=(0, 1, 0), col=holz(v(x, 0.7, -0.1)), uv=0.7)
    # Querbalken oben mit eisernem Lager
    m.box(v(0, 1.07, 0.10), (0.80, 0.13, 0.24), "wood", uv=0.7, col=holz(v(0, 1.07, 0.10)))
    for sx in (-1, 1):
        m.box(v(sx * 0.36, 1.07, 0.10), (0.07, 0.155, 0.265), "iron", uv=1.4, col=METALL)
    m.box(v(0, 1.05, 0.235), (0.28, 0.42, 0.05), "iron", uv=1.2, col=eisen(v(0, 1.05, 0.24)), lie=True)
    for sx in (-1, 1):
        for sy in (0.90, 1.20):
            niete(m, v(sx * 0.10, sy, 0.262), 0.020, "bronze")
    # Welle nach vorn zur Radnabe, mit Bronzelager
    achse(m, (0, 1.05, 0.20), (0, 1.05, 0.40), 0.070, "darksteel", seiten=12, col=METALL, rund=True)
    pts = [v(0, 1.05, z) for z in (0.285, 0.295, 0.325, 0.335)]
    m.tube(pts, [0.105, 0.125, 0.125, 0.105], "bronze", sides=14, col=lambda t: METALL)
    # Seiltrommel quer dahinter (Achse x) mit Kettenwicklung
    for sx in (-1, 1):
        achse(m, (sx * 0.27, 0.92, -0.06), (sx * 0.23, 0.92, -0.06), 0.17, "wood", seiten=14, col=holz(v(0, 0.92, -0.06)), rund=True)
    achse(m, (-0.23, 0.92, -0.06), (0.23, 0.92, -0.06), 0.115, "chain", seiten=14, col=METALL, rund=True)
    achse(m, (-0.33, 0.92, -0.06), (0.33, 0.92, -0.06), 0.035, "darksteel", seiten=10, col=METALL, rund=True)
    # Kette, die von der Trommel zum Boden laeuft
    kette = [v(0.10, 0.82, 0.0), v(0.12, 0.66, 0.03), v(0.13, 0.48, 0.06), v(0.12, 0.30, 0.10), v(0.14, 0.17, 0.14), v(0.20, 0.08, 0.20), v(0.30, 0.045, 0.26)]
    m.tube(kette, [0.030, 0.032, 0.032, 0.032, 0.031, 0.030, 0.028], "chain", sides=6, col=lambda t: METALL)
    # Geroell
    geroll(m, [((0.56, 0.05, 0.24), (0.085, 0.055, 0.070), "stone", 4.0, 0.62),
               ((-0.55, 0.042, 0.20), (0.070, 0.048, 0.062), "stone_dark", 5.0, 0.66),
               ((-0.36, 0.028, 0.46), (0.048, 0.032, 0.040), "stone", 6.0, 0.60)])
    return m


def baue_winde_rad():
    """Windenrad, Ursprung in der Radmitte (0, 1.05, 0.40) des Rahmens."""
    m = Netz("winde_rad")
    # Holzfelge und eiserner Radreifen
    ring_xy(m, 0, 0, 0.66, 0.062, "wood", seg=32, seiten=8, col=holz(v(0.5, 0.3, 0)))
    ring_xy(m, 0, 0, 0.725, 0.028, "darksteel", seg=32, seiten=6, col=METALL)
    # Sechs Speichen
    for i in range(6):
        a = i * TAU / 6 + TAU / 12
        d = v(math.cos(a), math.sin(a), 0)
        m.beam(d * 0.09, d * 0.63, 0.085, 0.075, "wood", up=(0, 0, 1), col=holz(v(d[0] * 0.35, 0.3, d[1] * 0.35)), uv=0.7)
    # Krone am Rand: acht Bronzezähne (wie die Feuerschale), versetzt zu den Speichen
    for i in range(8):
        a = i * TAU / 8 + TAU / 16
        d = v(math.cos(a), math.sin(a), 0)
        R = rot((0, 0, 1), a - math.pi / 2)
        m.box(d * 0.735, (0.095, 0.14, 0.13), "bronze", R, uv=1.2, col=METALL, taper=0.62)
        niete(m, d * 0.665 + v(0, 0, 0.07), 0.022, "bronze")
    # Nabe: Eisenring, Bronzering, Glutstein vorn
    achse(m, (0, 0, -0.075), (0, 0, 0.075), 0.145, "iron", seiten=16, col=eisen(v(0, 0, 0.05)), rund=True)
    achse(m, (0, 0, 0.055), (0, 0, 0.10), 0.115, "bronze", seiten=16, col=METALL, rund=True)
    achse(m, (0, 0, 0.09), (0, 0, 0.115), 0.060, "darksteel", seiten=14, col=METALL, rund=True)
    m.blob(v(0, 0, 0.125), (0.048, 0.048, 0.030), "ember", res=2, amp=0.2, freq=1.2, facet=True, col=lambda d: W)
    for i in range(6):
        a = i * TAU / 6
        niete(m, v(math.cos(a) * 0.088, math.sin(a) * 0.088, 0.098), 0.018, "bronze")
    # Kurbel: Eisenarm mit Holzgriff, schraeg unten links
    a = math.radians(205)
    d = v(math.cos(a), math.sin(a), 0)
    achse(m, d * 0.60 + v(0, 0, 0.03), d * 0.60 + v(0, 0, 0.17), 0.030, "darksteel", seiten=10, col=METALL, rund=True)
    achse(m, d * 0.60 + v(0, 0, 0.10), d * 0.60 + v(0, 0, 0.27), 0.045, "wood", seiten=10, col=holz(v(0, 0.5, 0.2)), rund=True)
    achse(m, d * 0.60 + v(0, 0, 0.255), d * 0.60 + v(0, 0, 0.29), 0.052, "bronze", seiten=10, col=METALL, rund=True)
    m.box(d * 0.60 + v(0, 0, 0.01), (0.11, 0.11, 0.05), "iron", rot((0, 0, 1), a), uv=1.4, col=METALL)
    for i in range(4):
        b = i * TAU / 4 + math.pi / 4
        niete(m, d * 0.60 + v(math.cos(b) * 0.038, math.sin(b) * 0.038, 0.038), 0.013, "bronze")
    return m


# ================================================================ Export
export([baue_hebel(), baue_hebel_griff(), baue_winde(), baue_winde_rad()], OUT)

# ================================================================ Vorschau (nur mit SCHALTER_VORSCHAU)
vorschau = os.environ.get("SCHALTER_VORSCHAU")
if vorschau:
    import bpy
    from mathutils import Vector
    farben = {
        "stone": ((0.62, 0.59, 0.54), 0.0, 0.9), "stone_dark": ((0.40, 0.40, 0.43), 0.0, 0.92),
        "iron": ((0.20, 0.19, 0.18), 0.75, 0.55), "darksteel": ((0.27, 0.27, 0.29), 0.8, 0.45),
        "bronze": ((0.66, 0.46, 0.27), 0.9, 0.42), "wood": ((0.44, 0.32, 0.21), 0.0, 0.8),
        "leather_dark": ((0.15, 0.11, 0.09), 0.0, 0.65), "chain": ((0.42, 0.42, 0.44), 0.7, 0.55),
        "char": ((0.08, 0.07, 0.06), 0.2, 0.8),
    }
    glue = {"ember": ((1.0, 0.36, 0.05), 3.2), "rune_line": ((1.0, 0.75, 0.35), 1.2)}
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
    # Blender-Achsen nach der Ausgabe: x rechts, -y ist vorn, z oben. Hebel und Winde nebeneinander.
    hebel_g = bpy.data.objects["hebel_griff"]
    hebel_g.rotation_euler = (math.radians(37.0), 0, 0)   # Godot rotation.x = 0.65
    winde_r = bpy.data.objects["winde_rad"]
    winde_r.location = (1.45, -0.40, 1.05)
    winde_r.rotation_euler = (0, 0, math.radians(70.0))
    bpy.data.objects["winde"].location = (1.45, 0, 0)
    sc = bpy.context.scene
    try:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    except Exception:
        sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 1400, 900
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.035, 0.04, 0.055, 1.0)
    sc.world = world

    def licht(name, ort, energie, col, groesse, ziel=(0.75, 0, 0.95)):
        d = bpy.data.lights.new(name, "AREA")
        d.energy, d.color, d.size = energie, col, groesse
        o = bpy.data.objects.new(name, d)
        sc.collection.objects.link(o)
        o.location = ort
        o.rotation_euler = (Vector(ziel) - Vector(ort)).to_track_quat("-Z", "Y").to_euler()
    licht("key", (2.8, -3.2, 3.4), 560, (1.0, 0.78, 0.55), 2.6)
    licht("fill", (-3.0, -2.6, 2.2), 200, (0.55, 0.68, 1.0), 3.2)
    licht("kante", (-1.0, 2.6, 3.0), 320, (0.6, 0.72, 1.0), 2.2)
    cam_d = bpy.data.cameras.new("cam")
    cam_d.lens = 48
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    ziel = Vector((0.75, 0.0, 0.92))
    for n, pos in enumerate([(0.75, -4.9, 1.5), (0.75, -3.9, 2.5), (-1.7, -3.7, 1.25)]):
        cam.location = pos
        cam.rotation_euler = (ziel - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = vorschau if n == 0 else vorschau.replace(".png", "_%d.png" % (n + 1))
        bpy.ops.render.render(write_still=True)
        print("Vorschau", sc.render.filepath)
