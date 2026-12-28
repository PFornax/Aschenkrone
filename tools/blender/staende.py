#!/usr/bin/env python3
"""Marktstaende aus Einzelteilen -> assets/models/staende.glb

Aufruf ohne Fenster:  blender -b --python tools/blender/staende.py
Mit Vorschau:         STAENDE_VORSCHAU=/tmp/stand.png blender -b --python tools/blender/staende.py
Achsen wie Godot: y nach oben, +z ist die Vorderseite (Kundenseite), Ursprung am Boden in der Mitte.
Jedes Netz ist ein eigener Baustein; der Stand wird im Spiel (World.stall) daraus zusammengesetzt:
  stand_pfosten       Pfosten mit Steinsockel und Eisenbaendern
  stand_balken        Querbalken fuer das Dach (entlang x)
  stand_plane         Stoffdach mit Wellen und Fransensaum (Material cloth_red, im Spiel umgefaerbt)
  stand_tresen        Verkaufstresen mit Platte, Brettern und Stoffbehang
  stand_schild        Haengendes Schild mit Ketten und Glutmedaillon (Ursprung am Haken)
  stand_laterne       Haengende Laterne (Ursprung am Haken)
  stand_waren_brot    Brett mit Broten und Mehlsaecken
  stand_waren_krug    Tablett mit Krugen, Flasche und Bechern
  stand_waren_tuch    Gefaltete Stoffe und eine Rolle
Materialnamen vergibt das Spiel in Lib.named(): wood, iron, bronze, darksteel, stone_dark, char,
cloth, cloth_red, cloth_blue, cloth_white, leather, straw, ember, lanternglow.
Die Scheitelfarben multipliziert Lib._vc mit der Materialfarbe (heller oben, Dreck unten, Falten).
"""
import math, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from netz import Netz, v, norm, fbm, rot, export

HIER = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(os.path.join(HIER, "..", "..", "assets", "models", "staende.glb"))
TAU = math.tau
W = (1.0, 1.0, 1.0)


# ================================================================ Scheitelfarben und kleine Helfer

def klemme(x):
    return max(0.0, min(1.0, x))


def holz(p, basis=0.92):
    """Helligkeit mit Maserung, unten dunkler vom Dreck."""
    x, y, z = float(p[0]), float(p[1]), float(p[2])
    h = basis + 0.06 * fbm(v(x * 3.1 + 1.0, y * 7.0, z * 3.1), 3)
    dreck = klemme((0.42 - y) / 0.42) * 0.45
    h = klemme(h - dreck * 0.32)
    return (h, h * 0.96, h * 0.9)


def stein(p):
    x, y, z = float(p[0]), float(p[1]), float(p[2])
    h = 0.86 + 0.12 * (0.5 + 0.5 * fbm(v(x * 5.0 + 2.0, y * 5.0, z * 5.0), 3))
    fleck = 0.5 + 0.5 * fbm(v(x * 2.2, y * 2.2 + 7.0, z * 2.2), 3)
    moos = klemme((0.16 - y) / 0.16) * (0.35 + 0.65 * fleck) * 0.5
    return (h * (1 - 0.30 * moos), h * (1 - 0.10 * moos), h * (1 - 0.40 * moos))


def niete(m, p, r, mat="bronze", col=(0.95, 0.95, 0.95)):
    """Halbkugeliger Knopf."""
    m.blob(np.asarray(p, float), (r, r, r * 0.72), mat, res=1, amp=0.04, freq=1.0, col=lambda d: col)


def zylinder(m, cx, cz, prof, mat, col=W, seiten=14, uv=1.0):
    """Drehkoerper um die Hochachse: Profil [(r, y), ...] von unten nach oben."""
    ringe = []
    for r, y in prof:
        ring = []
        for k in range(seiten + 1):
            a = k / seiten * TAU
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


def d_werk(p):
    return float(fbm(v(p[0] * 4 + 3.0, p[1] * 4, p[2] * 4), 2))


# ================================================================ Pfosten

def baue_pfosten():
    m = Netz("stand_pfosten")
    # Steinsockel, zweistufig
    m.box(v(0, 0.08, 0), (0.38, 0.16, 0.38), "stone_dark", uv=0.7, col=stein(v(0, 0.08, 0)))
    m.box(v(0, 0.185, 0), (0.30, 0.05, 0.30), "stone_dark", uv=0.7, col=stein(v(0, 0.185, 0)))
    # Holzpfosten
    m.box(v(0, 1.40, 0), (0.15, 2.38, 0.15), "wood", uv=0.65, col=holz(v(0, 1.4, 0)))
    # Eisenbaender mit Bronzenieten
    for y in (0.36, 2.26):
        m.box(v(0, y, 0), (0.19, 0.07, 0.19), "iron", uv=1.4, col=(0.9, 0.9, 0.92))
        for sx in (-1, 1):
            for sz in (-1, 1):
                niete(m, v(sx * 0.055, y, sz * 0.098), 0.014, "bronze")
    # Sims und Spitze oben
    m.box(v(0, 2.62, 0), (0.22, 0.06, 0.22), "wood", uv=0.65, col=holz(v(0, 2.62, 0)))
    m.box(v(0, 2.685, 0), (0.20, 0.08, 0.20), "wood", uv=0.65, col=holz(v(0, 2.685, 0)), taper=0.42)
    return m


# ================================================================ Querbalken

def baue_balken():
    m = Netz("stand_balken")
    m.box(v(0, 0, 0), (3.6, 0.15, 0.13), "wood", uv=0.6, col=holz(v(0, 0, 0)))
    for sx in (-1, 1):
        c = v(sx * 1.56, 0, 0)
        m.box(c, (0.06, 0.18, 0.165), "iron", uv=1.4, col=(0.9, 0.9, 0.92))
        for sy in (-1, 1):
            for sz in (-1, 1):
                niete(m, v(sx * 1.56, sy * 0.045, sz * 0.088), 0.014, "bronze")
    # kleine Kerben an den Enden (dunkle Leisten)
    for sx in (-1, 1):
        m.box(v(sx * 1.79, 0, 0), (0.02, 0.11, 0.09), "char", uv=1.0, col=(0.85, 0.85, 0.85))
    return m


# ================================================================ Stoffdach

def baue_plane():
    m = Netz("stand_plane")
    HW, HD = 1.84, 1.32

    def y_dach(t):
        # hinten hoch, vorn tief
        return 0.13 - 0.20 * t

    def dach(u, w):
        x = -HW + u * 2 * HW
        z = -HD + w * 2 * HD
        t = w
        y = y_dach(t) - 0.065 * math.sin(math.pi * u) * (0.35 + 0.65 * math.sin(math.pi * t))
        y += 0.018 * math.cos(u * math.pi * 8.0 + t * 2.0) * (0.3 + 0.7 * math.sin(math.pi * t))
        return v(x, y, z)

    def dach_col(u, w):
        f = 0.90 + 0.09 * math.cos(u * math.pi * 8.0 + w * 2.0)
        h = klemme(f * (0.98 - 0.10 * w))
        return (h, h * 0.97, h * 0.93)

    m.sheet(dach, 32, 12, "cloth_red", col=dach_col, uv=0.55, flip=True)

    # Fransensaum vorn, in Boegen ausgeschnitten
    def falte(u, t):
        x = -HW + u * 2 * HW
        top = dach(u, 1.0)
        tiefe = 0.30 + 0.07 * abs(math.sin(u * math.pi * 4.0))
        y = top[1] - tiefe * t
        z = top[2] + 0.008 + 0.032 * math.sin(math.pi * t * 0.5) + 0.022 * math.sin(u * 41.0) * (0.3 + 0.7 * t)
        return v(x, y, z)

    def falte_col(u, t):
        f = 0.92 + 0.07 * math.sin(u * 41.0)
        h = klemme(f * (1.0 - 0.26 * t))
        return (h, h * 0.97, h * 0.93)

    m.sheet(falte, 36, 6, "cloth_red", col=falte_col, uv=0.6, flip=True)

    # schmaler Saum hinten
    def saum(u, t):
        top = dach(u, 0.0)
        return v(top[0], top[1] - 0.10 * t, top[2] - 0.008 - 0.02 * math.sin(math.pi * t))

    m.sheet(saum, 24, 3, "cloth_red", col=lambda u, t: (0.9 - 0.12 * t, 0.87 - 0.12 * t, 0.84 - 0.12 * t), uv=0.6, flip=True)
    return m


# ================================================================ Tresen

def baue_tresen():
    m = Netz("stand_tresen")
    # Vier Beine
    for sx in (-1, 1):
        for sz in (-1, 1):
            c = v(sx * 1.54, 0.46, sz * 0.36)
            m.box(c, (0.12, 0.92, 0.12), "wood", uv=0.7, col=holz(c))
    # Vorderfront: acht senkrechte Bretter
    for i in range(8):
        x = -1.4 + i * 0.4
        c = v(x, 0.46, 0.41)
        col = holz(c, 0.84 + 0.07 * ((i * 5) % 3))
        m.box(c, (0.375, 0.86, 0.05), "wood", uv=0.6, col=col)
        # Fugenlinie
        m.box(v(x + 0.2, 0.46, 0.432), (0.012, 0.84, 0.012), "char", uv=1.0, col=(0.9, 0.9, 0.9))
    # Seitenwaende
    for sx in (-1, 1):
        for k in (-0.2, 0.2):
            c = v(sx * 1.59, 0.46, k)
            m.box(c, (0.05, 0.86, 0.35), "wood", uv=0.6, col=holz(c, 0.88))
    # Rueckwand: drei Bretter, rechts eine Luecke (dahinter stehen Kisten)
    for i in range(3):
        x = -1.0 + i * 0.8
        c = v(x, 0.46, -0.41)
        m.box(c, (0.76, 0.86, 0.05), "wood", uv=0.6, col=holz(c, 0.82 + 0.05 * (i % 2)))
    # Zarge unter der Platte
    m.box(v(0, 0.875, 0), (3.28, 0.07, 0.90), "wood", uv=0.6, col=holz(v(0, 0.875, 0), 0.86))
    # Platte aus drei Brettern
    for k in (-1, 0, 1):
        c = v(0, 0.945, k * 0.285)
        R = rot((0, 1, 0), k * 0.01)
        m.box(c, (3.26, 0.065, 0.275), "wood", R, uv=0.6, col=holz(c, 0.97))
    # Bronze-Stange fuer den Stoffbehang
    m.box(v(0, 0.885, 0.462), (3.04, 0.035, 0.035), "bronze", uv=1.2, col=W)
    for sx in (-1, 1):
        m.blob(v(sx * 1.54, 0.885, 0.462), (0.04, 0.04, 0.04), "bronze", res=2, amp=0.03, freq=1.0, col=lambda d: W)
    # Stoffbehang vorn, in vier Boegen
    def behang(u, t):
        x = -1.5 + u * 3.0
        kante = 0.595 + 0.055 * abs(math.sin(u * math.pi * 4.0))
        y = 0.875 + (kante - 0.875) * t
        z = 0.470 + 0.030 * math.sin(math.pi * t) + 0.012 * math.sin(u * 37.0) * (0.3 + 0.7 * t)
        return v(x, y, z)

    def behang_col(u, t):
        f = 0.90 + 0.08 * math.sin(u * 37.0)
        h = klemme(f * (1.0 - 0.24 * t))
        return (h, h * 0.96, h * 0.88)

    m.sheet(behang, 32, 5, "cloth", col=behang_col, uv=0.8, flip=True)
    # Eisenwinkel an den vorderen Pfosten
    for sx in (-1, 1):
        c = v(sx * 1.54, 0.80, 0.445)
        m.box(c, (0.16, 0.07, 0.03), "iron", uv=1.4, col=(0.9, 0.9, 0.92))
        niete(m, v(sx * 1.54, 0.80, 0.462), 0.016, "bronze")
    return m


# ================================================================ Schild

def baue_schild():
    m = Netz("stand_schild")
    # Ketten vom Haken zu den Ringen
    for sx in (-1, 1):
        m.tube([v(0, 0, 0), v(sx * 0.16, -0.06, 0), v(sx * 0.30, -0.15, 0)], [0.011, 0.011, 0.011], "iron", sides=5,
               col=lambda t: (0.9, 0.9, 0.92))
        m.blob(v(sx * 0.30, -0.17, 0), (0.034, 0.034, 0.022), "iron", res=2, amp=0.03, freq=1.0, col=lambda d: (0.9, 0.9, 0.92))
    # Schild aus zwei Brettern
    for sx in (-1, 1):
        c = v(sx * 0.215, -0.48, 0)
        R = rot((0, 1, 0), sx * 0.018)
        m.box(c, (0.42, 0.54, 0.055), "wood", R, uv=0.7, col=holz(c, 0.86))
        m.box(v(sx * 0.215, -0.48, -0.03), (0.012, 0.52, 0.012), "char", uv=1.0, col=(0.9, 0.9, 0.9))
    # Eisenband oben und unten
    for y in (-0.205, -0.755):
        m.box(v(0, y, 0), (0.92, 0.055, 0.07), "iron", uv=1.4, col=(0.88, 0.88, 0.9))
        for sx in (-1, 1):
            niete(m, v(sx * 0.39, y, 0.04), 0.018, "bronze")
            niete(m, v(sx * 0.39, y, -0.04), 0.018, "bronze")
    # Medaillon mit Glutstein
    m.blob(v(0, -0.48, 0.034), (0.115, 0.115, 0.024), "bronze", res=3, amp=0.02, freq=1.0, col=lambda d: (0.95, 0.95, 0.95))
    m.box(v(0, -0.48, 0.056), (0.10, 0.10, 0.018), "ember", rot((0, 0, 1), math.pi / 4), uv=1.0, col=W)
    # vier Ziernieten um das Medaillon
    for i in range(4):
        a = i * TAU / 4 + TAU / 8
        niete(m, v(math.cos(a) * 0.155, -0.48 + math.sin(a) * 0.155, 0.036), 0.016, "bronze")
    return m


# ================================================================ Laterne (Ursprung am Haken)

def baue_laterne():
    m = Netz("stand_laterne")
    eisen = lambda t: (0.9, 0.9, 0.92)
    # Oese oben
    loop = [v(math.cos(i / 8 * TAU) * 0.028, -0.03 + math.sin(i / 8 * TAU) * 0.028, 0) for i in range(9)]
    m.tube(loop, [0.008] * 9, "iron", sides=5, col=eisen, cap=False)
    # Kette
    m.box(v(0, -0.095, 0), (0.02, 0.09, 0.02), "iron", uv=1.5, col=(0.9, 0.9, 0.92))
    # Dach
    zylinder(m, 0.0, 0.0, [(0.025, -0.14), (0.10, -0.185), (0.135, -0.205), (0.135, -0.22), (0.09, -0.23)], "iron", W, seiten=6)
    # Laternenkoerper: vier Pfosten, vier Glaeser
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box(v(sx * 0.078, -0.33, sz * 0.078), (0.022, 0.20, 0.022), "darksteel", uv=1.5, col=(0.95, 0.95, 0.95))
    for sx in (-1, 1):
        m.box(v(sx * 0.078, -0.325, 0), (0.012, 0.17, 0.13), "lanternglow", uv=1.0, col=W)
    for sz in (-1, 1):
        m.box(v(0, -0.325, sz * 0.078), (0.13, 0.17, 0.012), "lanternglow", uv=1.0, col=W)
    # Boden und Zierknopf
    m.box(v(0, -0.44, 0), (0.20, 0.035, 0.20), "iron", uv=1.4, col=(0.9, 0.9, 0.92))
    m.box(v(0, -0.48, 0), (0.07, 0.06, 0.07), "bronze", uv=1.2, col=W, taper=0.5)
    return m


# ================================================================ Ware: Brot und Saecke

def baue_brot():
    m = Netz("stand_waren_brot")
    # Brett und Tuch
    m.box(v(0, 0.02, 0), (0.94, 0.04, 0.52), "wood", uv=0.7, col=holz(v(0, 0.02, 0)))
    m.box(v(0, 0.048, 0.02), (0.88, 0.016, 0.44), "cloth", uv=0.8, col=(0.95, 0.92, 0.86))
    # Brote, Laibe mit Mehl oben
    laibe = [((-0.24, 0.135, 0.0), (0.215, 0.095, 0.125), 0.35, 1.0),
             ((0.08, 0.14, 0.05), (0.205, 0.10, 0.12), -0.25, 1.7),
             ((0.30, 0.125, -0.05), (0.17, 0.085, 0.105), 0.9, 2.6)]
    for (c, r, yaw, seed) in laibe:
        m.blob(v(*c), r, "wood", res=3, amp=0.14, freq=1.6, col=lambda d: (klemme(0.94 + 0.06 * d[1]), klemme(0.82 + 0.10 * d[1]), klemme(0.64 + 0.12 * d[1])), seed=seed)
        # Einschnitte oben
        for k in (-1, 1):
            R = rot((0, 1, 0), yaw + k * 0.7)
            m.box(v(c[0] + k * 0.04 * math.cos(yaw), c[1] + r[1] * 0.87, c[2] + k * 0.03), (0.13, 0.014, 0.022), "char", R, uv=1.0, col=(0.85, 0.85, 0.85))
    # Mehlsaecke hinten
    for (sx, seed, zz) in ((-0.34, 1.2, -0.16), (0.35, 2.4, -0.15)):
        m.blob(v(sx, 0.19, zz), (0.135, 0.185, 0.11), "straw", res=3, amp=0.22, freq=1.5, col=lambda d: (klemme(0.9 + 0.06 * d[1]), klemme(0.88 + 0.06 * d[1]), klemme(0.8 + 0.06 * d[1])), seed=seed)
        zylinder(m, sx, zz, [(0.055, 0.35), (0.045, 0.39), (0.07, 0.405), (0.05, 0.425)], "straw", (0.88, 0.86, 0.78), seiten=8)
        zylinder(m, sx, zz, [(0.052, 0.383), (0.058, 0.39), (0.058, 0.40), (0.052, 0.407)], "leather", W, seiten=8)
    return m


# ================================================================ Ware: Kruge, Flasche, Becher

def baue_krug():
    m = Netz("stand_waren_krug")
    # Tablett
    m.box(v(0, 0.015, 0), (0.86, 0.03, 0.50), "wood", uv=0.7, col=holz(v(0, 0.015, 0)))
    for sz in (-1, 1):
        m.box(v(0, 0.03, sz * 0.235), (0.86, 0.032, 0.03), "wood", uv=0.8, col=holz(v(0, 0.03, sz * 0.235)))
    # Grosser Tonkrug
    cx, cz = -0.25, 0.02
    prof = [(0.085, 0.03), (0.10, 0.06), (0.125, 0.17), (0.115, 0.27), (0.075, 0.34), (0.062, 0.39), (0.085, 0.42), (0.07, 0.43)]
    zylinder(m, cx, cz, prof, "leather", col=lambda p: (klemme(0.92 + 0.05 * fbm(v(p[0] * 9, p[1] * 7, p[2] * 9), 2)), 0.86, 0.78), seiten=12)
    hp = [v(cx + 0.10, 0.34, cz), v(cx + 0.16, 0.33, cz), v(cx + 0.175, 0.26, cz), v(cx + 0.15, 0.20, cz), v(cx + 0.10, 0.19, cz)]
    m.tube(hp, [0.019, 0.019, 0.018, 0.018, 0.018], "leather", sides=5, col=lambda t: (0.9, 0.84, 0.76))
    # Mittlerer Steinzeugkrug
    cx, cz = 0.05, -0.07
    prof = [(0.07, 0.03), (0.082, 0.06), (0.10, 0.15), (0.088, 0.23), (0.055, 0.28), (0.048, 0.32), (0.066, 0.345), (0.055, 0.355)]
    zylinder(m, cx, cz, prof, "stone_dark", col=lambda p: (klemme(0.82 + 0.06 * fbm(v(p[0] * 9, p[1] * 7, p[2] * 9), 2)), klemme(0.86 + 0.05 * d_werk(p)), 0.98), seiten=12)
    hp = [v(cx + 0.078, 0.29, cz), v(cx + 0.125, 0.28, cz), v(cx + 0.135, 0.22, cz), v(cx + 0.11, 0.17, cz), v(cx + 0.08, 0.16, cz)]
    m.tube(hp, [0.015, 0.015, 0.014, 0.014, 0.014], "stone_dark", sides=5, col=lambda t: (0.88, 0.9, 1.0))
    # Schlanke Flasche (gruenliches Glas)
    cx, cz = 0.28, 0.10
    prof = [(0.045, 0.03), (0.052, 0.07), (0.050, 0.13), (0.030, 0.20), (0.022, 0.28), (0.028, 0.31), (0.022, 0.33)]
    zylinder(m, cx, cz, prof, "stone_dark", col=(0.58, 0.72, 0.60), seiten=10)
    # Zwei Becher
    for (cx, cz) in ((0.22, -0.13), (0.34, -0.06)):
        zylinder(m, cx, cz, [(0.038, 0.03), (0.042, 0.04), (0.045, 0.11), (0.048, 0.115), (0.036, 0.115), (0.033, 0.11), (0.03, 0.04), (0.001, 0.035)], "darksteel", W, seiten=10)
    # ein paar Muenzen auf dem Tablett
    for (cx, cz, n) in ((0.14, 0.18, 3), (-0.04, 0.19, 2)):
        for k in range(n):
            zylinder(m, cx + 0.004 * k, cz - 0.003 * k, [(0.022, 0.03 + k * 0.008), (0.024, 0.034 + k * 0.008), (0.022, 0.038 + k * 0.008)], "gold", W, seiten=8)
    return m


# ================================================================ Ware: Stoffe

def baue_tuch():
    m = Netz("stand_waren_tuch")
    # Brett
    m.box(v(0, 0.02, 0), (0.90, 0.04, 0.54), "wood", uv=0.7, col=holz(v(0, 0.02, 0)))
    # Zwei Stapel gefalteter Stoffe
    stapel = [(-0.21, 0.01, ["cloth_red", "cloth_white", "cloth_red", "cloth_blue"], 1.0),
              (0.20, -0.02, ["cloth_blue", "cloth", "cloth_white"], 2.0)]
    for (cx, cz, mat_liste, saat) in stapel:
        y = 0.04
        for i, mat in enumerate(mat_liste):
            h = 0.062
            c = v(cx + 0.02 * math.sin(i * 2.1 + saat), y + h / 2.0, cz + 0.015 * math.cos(i * 1.7 + saat))
            R = rot((0, 1, 0), 0.06 * math.sin(i * 1.9 + saat * 2.0))
            m.box(c, (0.42 - 0.02 * i, h, 0.38 - 0.015 * i), mat, R, uv=0.9, col=(0.94, 0.94, 0.94))
            y += h
    # Rolle naturfarbener Stoff obenauf, quer
    y0, z0 = 0.283, 0.09
    m.tube([v(0.06, y0, z0), v(0.12, y0, z0), v(0.24, y0, z0), v(0.34, y0, z0)], [0.055, 0.058, 0.056, 0.055], "cloth", sides=10,
           col=lambda t: (0.9, 0.88, 0.84))
    return m


# ================================================================ Export

TEILE = [baue_pfosten(), baue_balken(), baue_plane(), baue_tresen(), baue_schild(), baue_laterne(),
         baue_brot(), baue_krug(), baue_tuch()]
export(TEILE, OUT)


# ================================================================ Vorschau (nur mit STAENDE_VORSCHAU)
vorschau = os.environ.get("STAENDE_VORSCHAU")
if vorschau:
    import bpy
    from mathutils import Vector

    farben = {
        "wood": ((0.42, 0.30, 0.20), 0.0, 0.8), "iron": ((0.22, 0.20, 0.19), 0.75, 0.55),
        "bronze": ((0.66, 0.46, 0.27), 0.9, 0.45), "darksteel": ((0.27, 0.27, 0.29), 0.8, 0.45),
        "stone_dark": ((0.42, 0.42, 0.45), 0.0, 0.9), "cloth": ((0.29, 0.25, 0.21), 0.0, 0.95),
        "cloth_red": ((0.42, 0.06, 0.045), 0.0, 0.92), "cloth_blue": ((0.09, 0.17, 0.38), 0.0, 0.9),
        "cloth_white": ((0.78, 0.8, 0.88), 0.0, 0.9), "leather": ((0.33, 0.21, 0.13), 0.0, 0.7),
        "straw": ((0.75, 0.57, 0.26), 0.0, 0.85), "gold": ((1.0, 0.74, 0.34), 0.95, 0.35),
        "char": ((0.10, 0.085, 0.08), 0.45, 0.6),
    }
    glue = {"ember": ((1.0, 0.36, 0.05), 3.2), "lanternglow": ((1.0, 0.6, 0.2), 2.6)}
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

    def stelle(tname, pos, rot_z=0.0, swap=None):
        """Kopie eines Bausteins an Stelle pos (Godot: x, y, z) setzen."""
        ob = bpy.data.objects[tname]
        cp = ob.copy()
        cp.data = ob.data.copy()
        if swap:
            for i, mm in enumerate(cp.data.materials):
                if mm and mm.name == swap[0]:
                    cp.data.materials[i] = bpy.data.materials[swap[1]]
        cp.hide_render = False
        cp.hide_viewport = False
        cp.location = (pos[0], -pos[2], pos[1])
        cp.rotation_euler = (0, 0, -rot_z)
        bpy.context.scene.collection.objects.link(cp)
        return cp

    bpy.data.objects["stand_pfosten"].hide_render = True
    bpy.data.objects["stand_balken"].hide_render = True
    bpy.data.objects["stand_plane"].hide_render = True
    bpy.data.objects["stand_tresen"].hide_render = True
    bpy.data.objects["stand_schild"].hide_render = True
    bpy.data.objects["stand_laterne"].hide_render = True
    bpy.data.objects["stand_waren_brot"].hide_render = True
    bpy.data.objects["stand_waren_krug"].hide_render = True
    bpy.data.objects["stand_waren_tuch"].hide_render = True

    staende = [(0.0, 0.0, "cloth_blue", ["stand_waren_brot", "stand_waren_krug"]),
               (4.0, 0.0, "cloth_red", ["stand_waren_tuch", "stand_waren_krug"])]
    for (sx, sz, tuch, waren) in staende:
        swap = ("cloth_red", tuch) if tuch != "cloth_red" else None
        for px in (-1.55, 1.55):
            for pz in (-0.95, 0.95):
                stelle("stand_pfosten", (sx + px, 0, sz + pz))
        for pz in (-0.95, 0.95):
            stelle("stand_balken", (sx, 2.52, sz + pz))
        stelle("stand_plane", (sx, 2.52, sz), swap=swap)
        stelle("stand_tresen", (sx, 0, sz + 0.5))
        stelle("stand_schild", (sx, 2.40, sz + 1.02))
        stelle("stand_laterne", (sx + 1.28, 2.44, sz + 0.95))
        stelle(waren[0], (sx - 0.82, 0.977, sz + 0.5), 0.06)
        stelle(waren[1], (sx + 0.84, 0.977, sz + 0.5), -0.05)

    sc = bpy.context.scene
    try:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    except Exception:
        sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 1400, 900
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.06, 0.065, 0.08, 1.0)
    sc.world = world

    def licht(name, art, ort, energie, col, groesse=2.0, ziel=(1.5, 0, 1.3)):
        d = bpy.data.lights.new(name, art)
        d.energy, d.color = energie, col
        if art == "AREA":
            d.size = groesse
        o = bpy.data.objects.new(name, d)
        sc.collection.objects.link(o)
        o.location = ort
        o.rotation_euler = (Vector(ziel) - Vector(ort)).to_track_quat("-Z", "Y").to_euler()
    licht("key", "AREA", (3.2, -5.5, 5.0), 1700, (1.0, 0.82, 0.62), 3.0)
    licht("fill", "AREA", (-3.5, -4.0, 2.5), 600, (0.6, 0.7, 1.0), 4.0)
    licht("kante", "AREA", (2.0, 4.0, 4.0), 900, (0.7, 0.8, 1.0), 3.0)
    for (mx, my, mz) in ((1.28, 0.95, 2.15), (5.28, 0.95, 2.15)):
        d = bpy.data.lights.new("glut", "POINT")
        d.energy = 30
        d.color = (1.0, 0.55, 0.2)
        o = bpy.data.objects.new("glut", d)
        sc.collection.objects.link(o)
        o.location = (mx, -mz, my)

    cam_d = bpy.data.cameras.new("cam")
    cam_d.lens = 42
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    ziel = Vector((2.0, 0.0, 1.35))
    for n, pos in enumerate([(2.0, -7.6, 2.9), (-2.6, -5.4, 2.3), (6.4, -4.8, 2.2)]):
        cam.location = pos
        cam.rotation_euler = (ziel - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = vorschau if n == 0 else vorschau.replace(".png", "_%d.png" % (n + 1))
        bpy.ops.render.render(write_still=True)
        print("Vorschau", sc.render.filepath)
