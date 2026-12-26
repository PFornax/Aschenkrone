"""Alle Spielerwaffen -> assets/models/weapons.glb

Aufruf:  python3 tools/blender/weapons.py [name ...]     (ohne Namen: alle)

Achsen: y = Klinge (nach oben), x = Schneide, z = Fläche. Der Ursprung liegt mitten
in der Faust; zwischen y = -0.065 und +0.065 ist nur Griff (dort sitzt die Hand).
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from meshkit import *

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WAFFEN = {}


def waffe(fn):
    WAFFEN[fn.__name__] = fn
    return fn


Z = (0, 0, 1)


# ================================================================ Bausteine

def bund(b, y, r, h, mat, rx=1.12, rz=0.9, n=14):
    """Griffring mit Fase."""
    b.lathe([(y - h / 2, r * 0.86), (y - h / 4, r), (y + h / 4, r), (y + h / 2, r * 0.86)], n, mat, rx, rz)


def griff(b, y0, y1, r=0.0145, mat="leather_dark", bunde="darksteel", art="wickel", draht=None):
    if art == "kreuz":
        b.braid(y0 + 0.008, y1 - 0.008, r, mat, "cloth", turns=max(3, (y1 - y0) * 30))
    else:
        b.grip(y0 + 0.006, y1 - 0.006, r, mat, turns=(y1 - y0) * 62)
    if draht:
        for s in (1, -1):
            b.wire(y0 + 0.01, y1 - 0.01, r + 0.0019, 0.0009, (y1 - y0) * 24, draht, sgn=s, res=9, n=4)
    for y in (y0 + 0.007, y1 - 0.007):
        bund(b, y, r * 1.28, 0.016, bunde)


def parier(b, y, span, mat, hub=0.0, r0=0.0135, r1=0.0085, flach=0.72, ende="knauf", tief=0.0, n=8, arm=0.028):
    """Geschwungene Parierstange. hub: Enden Richtung Klinge gebogen.
    arm: die unterarmseitige Hälfte (-x) wird zusätzlich zur Klinge hin gezogen."""
    ha = hub + arm
    pts = [(-span * 0.92, y + ha, 0), (-span * 0.6, y + ha * 0.45, tief), (-span * 0.2, y + arm * 0.06, 0), (0, y - 0.002, 0),
           (span * 0.2, y, 0), (span * 0.62, y + hub * 0.38, tief), (span, y + hub, 0)]
    p = curve(pts, 29)
    rad = lambda u: lerp(r0, r1, min(1, abs(u - 0.5) * 2) ** 0.7)
    b.tube(p, rad, n, mat, flat=flach, ref=Z)
    for s, q, q2 in ((-1, p[0], p[1]), (1, p[-1], p[-2])):
        d = q - q2
        with b.at(align(d, q)):
            if ende == "knauf":
                b.lathe([(-0.004, r1 * 0.9), (0.002, r1 * 1.55), (0.009, r1 * 1.45), (0.016, r1 * 0.5), (0.021, r1 * 0.15)], 8, mat)
            elif ende == "spitze":
                b.lathe([(-0.004, r1), (0.006, r1 * 1.4), (0.042, r1 * 0.12)], 6, mat)
            elif ende == "platt":
                b.lathe([(-0.004, r1), (0.004, r1 * 1.7), (0.012, r1 * 1.7), (0.014, r1 * 0.4)], 8, mat, sz=0.55)


def mitte(b, y, w, h, d, mat, stein=None, r=0.008):
    """Parierblock mit Spitzen nach oben und unten, optional Stein."""
    b.plate([(-w, y - h * 0.3), (-w * 0.45, y - h * 0.55), (0, y - h), (w * 0.45, y - h * 0.55), (w, y - h * 0.3),
             (w * 0.75, y + h * 0.5), (w * 0.3, y + h * 0.65), (0, y + h * 1.3), (-w * 0.3, y + h * 0.65), (-w * 0.75, y + h * 0.5)],
            d, mat, 0.0045)
    if stein:
        for s in (1, -1):
            with b.at(xf((0, y, s * d * 0.5))):
                with b.at(align((0, 0, s))):
                    b.lathe([(-0.002, r * 1.35), (0.002, r * 1.3), (0.003, r * 1.02)], 10, "darksteel")
                    b.lathe([(0.001, r), (0.0055, r * 0.62), (0.0072, r * 0.12)], 8, stein)


def kreis(cx, cy, r, n=24, a0=0.0):
    return [(cx + math.cos(a0 + i / n * TAU) * r, cy + math.sin(a0 + i / n * TAU) * r) for i in range(n)]


def radknauf(b, y, r, th, mat, einlage="gold", stein=None):
    """Scheibenknauf (Fläche zeigt nach z) mit Nietknopf."""
    b.plate(kreis(0, y, r, 22), th * 0.62, mat, 0.004)
    b.plate(kreis(0, y, r * 0.68, 22), th, mat, 0.004)
    for s in (1, -1):
        with b.at(xf((0, y, s * th * 0.5))):
            b.ring(r * 0.47, 0.0017, einlage, n=22, m=5)
            if stein:
                with b.at(align((0, 0, s))):
                    b.lathe([(-0.001, r * 0.3), (0.003, r * 0.22), (0.005, r * 0.05)], 8, stein)
            else:
                b.rivets([(0, 0, 0)], r * 0.17, einlage, (0, 0, s), 8)
    b.lathe([(y - r - 0.012, 0.002), (y - r - 0.009, 0.007), (y - r - 0.003, 0.0055), (y - r + 0.004, 0.009)], 10, mat)
    b.lathe([(y + r - 0.006, 0.011), (y + r + 0.009, 0.0105)], 10, mat)


def knauf(b, y1, r, mat, n=8, lang=1.0, einlage=None):
    """Facettierter Birnenknauf, hängt unter y1."""
    L = r * 2.2 * lang
    b.lathe([(y1 - L - 0.008, 0.002), (y1 - L - 0.003, r * 0.32), (y1 - L + L * 0.08, r * 0.3), (y1 - L + L * 0.22, r * 0.8),
             (y1 - L * 0.52, r), (y1 - L * 0.22, r * 0.66), (y1 - L * 0.08, r * 0.5), (y1, r * 0.72), (y1 + 0.004, r * 0.6)],
            n, mat, 1.0, 0.82, turn=math.pi / n)
    if einlage:
        with b.at(xf((0, y1 - L * 0.52, 0), scale=(1, 1, 0.82))):
            with b.at(xf(axis=(1, 0, 0), ang=math.pi / 2)):
                b.ring(r * 1.01, 0.0016, einlage, n=24, m=5)


def strahlen(b, y, r0, r1, anzahl, mat, th=0.008, br=0.09, winkel=0.0, lang=None, z=0.0):
    """Sonnenstrahlen als gefaste Keile in der xy-Ebene."""
    for i in range(anzahl):
        a = winkel + i / anzahl * TAU
        L = r1 * (lang(i) if lang else 1.0)
        c, s = math.cos(a), math.sin(a)
        e = lambda rr, q: (c * rr - s * q, y + s * rr + c * q)
        with b.at(xf((0, 0, z))):
            b.plate([e(r0, -br * r0 * 2.2), e(lerp(r0, L, 0.4), -br * r0 * 1.5), e(L, 0), e(lerp(r0, L, 0.4), br * r0 * 1.5), e(r0, br * r0 * 2.2)],
                    th, mat, min(0.003, th * 0.4))


def schaft(b, y0, y1, r=0.0165, mat="wood", n=10, knoten=0.0, seed=1.0, krumm=0.0, ymin_krumm=0.15):
    """Langer Schaft; krumm/knoten geben ihm Wuchs, im Griffbereich bleibt er gerade."""
    S = max(8, int((y1 - y0) / 0.05))
    path = []
    for i in range(S + 1):
        y = lerp(y0, y1, i / S)
        k = krumm * smooth(0.08, ymin_krumm + 0.2, abs(y))
        path.append((noise1(y * 5.0, seed) * k, y, noise1(y * 5.0, seed + 9) * k))
    path = np.array(path)
    b.tube(path, r, n, mat, ref=Z, shape=(lambda a, u: 1 + knoten * noise1(a * 2.2 + u * 31, seed) * smooth(0.06, 0.2, abs(lerp(y0, y1, u)))) if knoten else None,
           tint=lambda p: 0.82 + 0.18 * noise1(p[1] * 23 + p[0] * 300, seed))
    return path


def schaftring(b, y, r, mat, h=0.022, nieten=0):
    b.lathe([(y - h / 2, r * 0.9), (y - h * 0.3, r * 1.18), (y - h * 0.12, r * 1.07), (y + h * 0.12, r * 1.07), (y + h * 0.3, r * 1.18), (y + h / 2, r * 0.9)], 14, mat)
    for i in range(nieten):
        a = i / nieten * TAU
        b.rivets([(math.cos(a) * r * 1.08, y, math.sin(a) * r * 1.08)], r * 0.2, mat, (math.cos(a), 0, math.sin(a)))


def stangengriff(b, y0=-0.13, y1=0.11, r=0.018, mat="leather_dark", bunde="iron"):
    griff(b, y0, y1, r, mat, bunde)


def schuh(b, y, r, mat, spitz=0.09):
    b.lathe([(y - spitz, 0.002), (y - spitz * 0.55, r * 0.6), (y - 0.01, r * 1.15), (y + 0.012, r * 1.25), (y + 0.03, r * 1.05), (y + 0.06, r * 1.0)], 10, mat)


def dorn(b, pos, richtung, L, r, mat, n=6, haken=0.0):
    with b.at(align(richtung, pos)):
        if haken:
            p = curve([(0, -0.005, 0), (0, L * 0.45, 0), (haken * L * 0.25, L * 0.8, 0), (haken * L * 0.6, L, 0)], 8)
            b.tube(p, lambda u: r * (1 - u) + 0.0006, n, mat)
        else:
            b.lathe([(-r * 0.3, r * 1.15), (L * 0.12, r), (L * 0.55, r * 0.45), (L, 0.0006)], n, mat)


def blattform(y0, y1, w, taille=0.9, bauch=0.55, spitze=0.14):
    W = keys([(0, w * 0.92), (0.12, w * taille), (bauch, w), (1 - spitze, w * 0.74), (1 - spitze * 0.45, w * 0.46), (1, 0.0008)])
    return W


def schwertform(w, spitze=0.16, verj=0.78):
    return keys([(0, w), (0.5, w * lerp(1, verj, 0.6)), (1 - spitze, w * verj), (1 - spitze * 0.6, w * verj * 0.72), (1 - spitze * 0.25, w * verj * 0.4), (1, 0.0006)])


def dicke(t0, t1=None):
    t1 = t0 * 0.55 if t1 is None else t1
    return keys([(0, t0), (0.8, t1), (0.95, t1 * 0.7), (1, 0.0006)])


def fehlschaerfe(b, y, w, h, t, mat, leder=False):
    """Zwinge am Klingenansatz."""
    b.plate([(-w, y), (w, y), (w * 0.92, y + h * 0.45), (w * 0.35, y + h * 0.7), (0, y + h), (-w * 0.35, y + h * 0.7), (-w * 0.92, y + h * 0.45)],
            t * 2 + 0.005, mat, 0.0025)


def ranke(b, pts, r0, r1, mat, n=6, seed=0, blatt=0, res=30):
    p = curve(pts, res)
    b.tube(p, lambda u: lerp(r0, r1, u) * (1 + 0.18 * noise1(u * 19, seed)), n, mat, tint=lambda q: 0.8 + 0.2 * noise1(q[1] * 40, seed))
    return p


# ================================================================ Schwerter

@waffe
def w_longsword(b):
    """Ritterschwert: Hohlkehle, geschwungene Parierstange, Radknauf."""
    griff(b, -0.108, 0.072, draht=None)
    radknauf(b, -0.14, 0.033, 0.026, "darksteel", "bronze")
    mitte(b, 0.086, 0.028, 0.017, 0.03, "darksteel", "bronze")
    parier(b, 0.087, 0.128, "darksteel", hub=0.022)
    kl = Klinge(b, 0.098, 1.028, schwertform(0.029), dicke(0.0058), fuller=(0.34, 0.55, 0.74), ts=None, n=30)
    fehlschaerfe(b, 0.095, 0.031, 0.05, 0.0062, "darksteel")
    runen(kl, b, 0.18, 0.036, 6, 0.016, "darksteel", 3, w=0.0009, h=0.0002)


@waffe
def w_greatsword(b):
    """Großschwert: breite Klinge, Parierhaken, lange Lederfehlschärfe."""
    griff(b, -0.195, 0.074, 0.0155, draht=None)
    bund(b, -0.06, 0.02, 0.014, "darksteel")
    knauf(b, -0.195, 0.034, "iron", 8, 1.05)
    mitte(b, 0.092, 0.04, 0.022, 0.04, "iron")
    parier(b, 0.093, 0.19, "iron", hub=-0.01, r0=0.018, r1=0.011, ende="platt", arm=0.06)
    for s in (1, -1):
        b.tube(curve([(s * 0.075, 0.095, 0), (s * 0.105, 0.14, 0), (s * 0.088, 0.175, 0), (s * 0.068, 0.168, 0)], 14), lambda u: 0.009 - 0.006 * u, 7, "iron", flat=0.7, ref=Z)
    kl = Klinge(b, 0.105, 1.584, schwertform(0.05, 0.14, 0.84), dicke(0.0085, 0.0058), fuller=(0.42, 0.6, 0.68), twin=True, n=34, mats=("steel", "edge", "darksteel"))
    # Lederfehlschärfe mit Parierhaken
    b.loft([[(math.cos(a) * 0.046 * q, y, math.sin(a) * 0.0135 * q) for a in [i / 14 * TAU for i in range(14)]]
            for y, q in ((0.108, 1.04), (0.14, 1.0), (0.17, 1.05), (0.2, 1.0), (0.245, 1.04), (0.29, 1.0))], "leather")
    for y in (0.114, 0.284):
        b.lathe([(y - 0.008, 1.0), (y, 1.06), (y + 0.008, 1.0)], 14, "darksteel", 0.05, 0.0142)
    for s in (1, -1):
        b.plate([(s * 0.04, 0.29), (s * 0.108, 0.318), (s * 0.112, 0.338), (s * 0.07, 0.33), (s * 0.043, 0.37)], 0.012, "darksteel", 0.003)
    runen(kl, b, 0.36, 0.055, 9, 0.028, "iron", 11, w=0.0016, h=0.0003)


@waffe
def w_claymore(b):
    """Gawens Zweihänder: schräge Parierstange mit Vierpass-Enden."""
    griff(b, -0.18, 0.074, 0.0152, "leather", "bronze", draht="bronze")
    radknauf(b, -0.218, 0.036, 0.03, "bronze", "gold")
    mitte(b, 0.09, 0.033, 0.022, 0.036, "bronze", "cloth_red", 0.009)
    parier(b, 0.092, 0.152, "bronze", hub=0.07, r0=0.014, r1=0.0095, ende="keins", arm=0.04)
    for s in (1, -1):
        cx, cy = (0.155, 0.17) if s > 0 else (-0.142, 0.21)
        for k in range(4):
            a = k / 4 * TAU + math.pi / 4
            with b.at(xf((cx + math.cos(a) * 0.015, cy + math.sin(a) * 0.015, 0))):
                b.ring(0.0125, 0.0042, "bronze", n=14, m=6)
    kl = Klinge(b, 0.102, 1.356, schwertform(0.037, 0.15, 0.82), dicke(0.007), fuller=(0.3, 0.55, 0.72), n=32)
    fehlschaerfe(b, 0.1, 0.04, 0.085, 0.0072, "bronze")
    kl.einlage(b, [(0.21 + i * 0.05, 0) for i in range(13)], 0.0012, "gold", h=0.0002)


@waffe
def w_rapier(b):
    """Mondrapier: nadelfeine Klinge, Korb aus silbernen Sicheln."""
    griff(b, -0.092, 0.07, 0.0132, "cloth_blue", "silver", draht="silver")
    knauf(b, -0.092, 0.022, "silver", 10, 1.1, "gold")
    mitte(b, 0.082, 0.02, 0.012, 0.024, "silver", "moonglow", 0.006)
    parier(b, 0.083, 0.094, "silver", hub=-0.018, r0=0.0085, r1=0.0048, flach=1.0, arm=0.04)
    # Korb: Ringe und Bügel
    for yy, rr in ((0.098, 0.043), (0.128, 0.03)):
        with b.at(xf((0, yy, 0), (1, 0, 0), math.pi / 2)):
            b.ring(rr, 0.0042, "silver", n=28, m=6)
    for k in (0, 1, 2, 3):
        a = k * math.pi / 2 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        b.tube(curve([(c * 0.014, 0.084, s * 0.014), (c * 0.044, 0.099, s * 0.044), (c * 0.03, 0.129, s * 0.03), (c * 0.008, 0.16, s * 0.008)], 16), 0.0034, 6, "silver")
    # Handbügel als Mondsichel
    b.tube(curve([(0.042, 0.085, 0), (0.07, 0.04, 0), (0.072, -0.03, 0), (0.05, -0.085, 0), (0.016, -0.1, 0)], 26),
           lambda u: 0.0035 + 0.0028 * math.sin(u * math.pi), 8, "silver", ref=Z)
    kl = Klinge(b, 0.09, 1.072, keys([(0, 0.0135), (0.4, 0.0105), (0.9, 0.0065), (1, 0.0004)]), keys([(0, 0.0065), (0.6, 0.0048), (1, 0.0004)]),
                fuller=(0.32, 0.4, 0.5), n=28)
    kl.einlage(b, [(0.14 + i * 0.03, math.sin(i * 1.1) * 0.0035) for i in range(12)], 0.0008, "moonglow", h=0.0002)


@waffe
def w_sabre(b):
    """Dämmersäbel: einschneidig, breite Spitze (Yelman), Handschutzbügel."""
    griff(b, -0.096, 0.07, 0.014, draht="bronze")
    b.tube(curve([(0, -0.094, 0), (0.002, -0.118, 0), (0.014, -0.137, 0), (0.033, -0.142, 0)], 12), lambda u: 0.0195 - 0.006 * u, 10, "darksteel", flat=0.8, ref=Z)
    b.ball(0.0135, "bronze", 10, 6, (0.036, -0.142, 0), (1, 1, 0.9))
    mitte(b, 0.084, 0.024, 0.014, 0.028, "darksteel", "ember_dim", 0.0065)
    b.tube(curve([(-0.058, 0.066, 0), (-0.03, 0.082, 0), (0.0, 0.085, 0), (0.042, 0.087, 0), (0.07, 0.068, 0), (0.075, 0.0, 0), (0.062, -0.085, 0), (0.036, -0.134, 0)], 40),
           lambda u: 0.0095 - 0.005 * u, 8, "darksteel", flat=0.75, ref=Z)
    b.ball(0.009, "bronze", 8, 6, (-0.06, 0.064, 0))
    bend = keys([(0, 0), (0.25, 0.006), (0.5, 0.028), (0.75, 0.068), (1, 0.13)])
    W = keys([(0, 0.024), (0.35, 0.022), (0.6, 0.023), (0.68, 0.031), (0.84, 0.029), (0.93, 0.018), (1, 0.0006)])
    kl = Klinge(b, 0.096, 0.93, W, dicke(0.0058, 0.0034), bend=lambda t: float(bend(t)) + 0.004 * t, einseitig=True, n=34)
    fehlschaerfe(b, 0.094, 0.026, 0.04, 0.006, "bronze")
    kl.einlage(b, [(0.14 + i * 0.045, -0.009) for i in range(12)], 0.0016, "darksteel", h=0.0002)
    kl.einlage(b, [(0.16 + i * 0.045, -0.002) for i in range(10)], 0.0007, "bronze", h=0.0002)


@waffe
def w_frostblade(b):
    """Isoldes Frostklinge: Eiskern in Silberfassung, Kristallzacken an der Parier."""
    griff(b, -0.1, 0.072, 0.0138, "cloth_white", "silver", draht="silver")
    with b.at(xf((0, -0.126, 0))):
        b.gem(0.022, 0.03, "frost", 6, low=0.048)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        b.tube(curve([(math.cos(a) * 0.016, -0.098, math.sin(a) * 0.016), (math.cos(a) * 0.028, -0.122, math.sin(a) * 0.028), (math.cos(a) * 0.012, -0.156, math.sin(a) * 0.012)], 10), 0.0035, 6, "silver")
    b.lathe([(-0.108, 0.02), (-0.098, 0.022), (-0.09, 0.017)], 10, "silver")
    mitte(b, 0.088, 0.03, 0.022, 0.034, "silver", "frost", 0.0105)
    for s in (1, -1):
        parier_pts = curve([(s * 0.02, 0.088, 0), (s * 0.072, 0.096, 0), (s * 0.108, 0.13, 0), (s * 0.116, 0.178, 0)], 18)
        b.tube(parier_pts, lambda u: 0.012 - 0.01 * u, 7, "silver", flat=0.7, ref=Z)
        for px, py, ang, h in ((0.055, 0.104, 0.5, 0.05), (0.085, 0.12, 0.85, 0.038), (0.04, 0.1, 0.15, 0.062)):
            with b.at(align((s * math.sin(ang), math.cos(ang), 0), (s * px, py, 0))):
                b.gem(0.0085, h, "frost", 5, low=0.008)
    kl = Klinge(b, 0.1, 1.12, keys([(0, 0.03), (0.15, 0.026), (0.62, 0.033), (0.72, 0.024), (0.76, 0.03), (0.9, 0.019), (1, 0.0006)]), dicke(0.0062),
                fuller=(0.45, 0.42, 0.82), mats=("silver", "edge", "frost"), n=40)
    kl.einlage(b, riss(0.16, 0.86, 0.008, 18, 7), 0.0009, "frost_glow", h=0.0003)


@waffe
def w_cleaver(b):
    """Henkersbeil: schweres Hackblatt mit Loch, Zahnung und Lumpenwicklung."""
    griff(b, -0.2, 0.09, 0.017, "cloth_red", "iron")
    b.lathe([(-0.3, 0.004), (-0.292, 0.022), (-0.262, 0.024), (-0.24, 0.016), (-0.196, 0.018)], 8, "iron", 1.1, 0.85)
    schaft(b, 0.085, 0.24, 0.018, "wood")
    for y in (0.1, 0.19):
        schaftring(b, y, 0.02, "iron", 0.02)
    # Blatt: Schneide bei +x, Dicke läuft zur Schneide aus
    rows = []
    for i in range(29):
        u = i / 28
        y = lerp(0.19, 0.86, u)
        back = float(keys([(0, -0.026), (0.6, -0.034), (0.9, -0.046), (1, -0.02)])(u))
        edge = float(keys([(0, 0.03), (0.1, 0.095), (0.45, 0.12), (0.85, 0.158), (0.95, 0.12), (1, 0.03)])(u))
        if 6 <= i <= 22:
            edge -= 0.006 * max(0, noise1(i * 1.7, 4))
        T = 0.0125
        prof = [(back, T * 0.6), (back + 0.012, T), (lerp(back, edge, 0.5), T * 0.82), (edge - 0.028, T * 0.42), (edge, 0.0)]
        rows.append([(x, y, z) for x, z in prof] + [(x, y, -z) for x, z in prof[::-1][1:]])
    b.loft(rows, lambda i, j: "edge" if j in (3, 4) else ("rust" if j in (0, 8) else "iron"),
           tint=lambda p: 0.8 + 0.2 * noise1(p[1] * 17 + p[0] * 29, 3))
    for s in (1, -1):
        with b.at(xf((0.045, 0.76, s * 0.0105))):
            b.ring(0.019, 0.0045, "rust", n=18, m=6)
            b.plate(kreis(0, 0, 0.017, 14), 0.004, "black", 0.001)
        b.rivets([(-0.008, 0.24, s * 0.0122), (-0.008, 0.32, s * 0.0122)], 0.0085, "bronze", (0, 0, s), 8)
    dorn(b, (-0.04, 0.8, 0), (-1, 0.25, 0), 0.07, 0.012, "iron", haken=0.5)
    b.tube(curve([(0.018, -0.255, 0.004), (0.05, -0.29, 0.012), (0.052, -0.34, 0.006), (0.06, -0.37, 0.01)], 12), 0.006, 4, "cloth_red", flat=0.25)


@waffe
def w_needle(b):
    """Klagenadel: vierkantige Trauernadel mit Öhr und rotem Faden."""
    griff(b, -0.094, 0.07, 0.0122, "leather_dark", "silver", draht="silver")
    b.lathe([(-0.13, 0.004), (-0.116, 0.015), (-0.102, 0.011), (-0.092, 0.015)], 8, "silver")
    # Öhr
    with b.at(xf((0, -0.19, 0))):
        b.tube([(math.sin(a) * 0.028, math.cos(a) * 0.062, 0) for a in np.linspace(0, TAU, 33)[:-1]], 0.0068, 8, "silver", closed=True, ref=Z)
    with b.at(xf((0, -0.27, 0))):
        b.gem(0.011, 0.018, "blood", 6, low=0.03)
    mitte(b, 0.08, 0.018, 0.012, 0.022, "silver", "blood", 0.0055)
    for s in (1, -1):
        b.tube(curve([(s * 0.01, 0.082, 0), (s * 0.06, 0.075, 0), (s * 0.092, 0.1, 0), (s * 0.075, 0.125, 0), (s * 0.058, 0.11, 0)], 20), lambda u: 0.0062 - 0.004 * u, 7, "silver")
    Klinge(b, 0.09, 1.05, keys([(0, 0.011), (0.1, 0.0075), (0.85, 0.0055), (1, 0.0003)]), keys([(0, 0.0095), (0.1, 0.0068), (0.85, 0.0048), (1, 0.0003)]),
           n=20, mats=("silver", "edge", "darksteel"))
    p = curve([(0.012, -0.21, 0.006), (-0.04, -0.245, 0.012), (-0.07, -0.3, 0.0), (-0.048, -0.34, -0.006), (-0.085, -0.385, 0.004)], 30)
    b.tube(p, 0.0022, 5, "cloth_red")


@waffe
def w_katana(b):
    """Rens Nachtklinge: geschwungene Klinge mit Härtelinie, durchbrochene Tsuba."""
    griff(b, -0.165, 0.072, 0.0138, "leather_dark", "darksteel", art="kreuz")
    b.lathe([(-0.19, 0.008), (-0.184, 0.019), (-0.162, 0.019), (-0.156, 0.016)], 14, "darksteel", 1.12, 0.9)
    for s in (1, -1):
        b.rivets([(0, -0.06, s * 0.0158), (0, 0.028, s * 0.0158)], 0.0055, "gold", (0, 0, s))
    # Tsuba: Ring mit drei Speichenblättern, liegt quer zur Klinge
    with b.at(xf((0, 0.083, 0), (1, 0, 0), math.pi / 2)):
        b.tube([(math.cos(a) * 0.046, math.sin(a) * 0.04, 0) for a in np.linspace(0, TAU, 37)[:-1]], 0.0052, 8, "darksteel", flat=0.9, closed=True, ref=Z)
        for k in range(3):
            a = k / 3 * TAU + math.pi / 2
            c, s = math.cos(a), math.sin(a)
            b.plate([(-s * 0.006 + c * 0.01, c * 0.006 + s * 0.01), (c * 0.028 - s * 0.013, s * 0.028 + c * 0.013),
                     (c * 0.044, s * 0.038), (c * 0.028 + s * 0.013, s * 0.028 - c * 0.013), (s * 0.006 + c * 0.01, -c * 0.006 + s * 0.01)], 0.005, "darksteel", 0.0012)
        b.plate(kreis(0, 0, 0.02, 16), 0.007, "darksteel", 0.0015)
        b.ring(0.046, 0.0016, "gold", n=36, m=5, flat=1.0)
    b.lathe([(0.086, 0.0185), (0.092, 0.019), (0.118, 0.017)], 12, "gold", 1.0, 0.5)
    bend = lambda t: -0.075 * t ** 1.7 + 0.02 * t
    bk = lambda t: 0.072 * t ** 1.8
    W = keys([(0, 0.0175), (0.7, 0.0145), (0.9, 0.0135), (0.95, 0.011), (1, 0.0006)])
    kl = Klinge(b, 0.095, 0.98, W, dicke(0.0052, 0.0036), bend=bk, einseitig=True, n=32, mats=("darksteel", "edge", "darksteel"))
    kl.einlage(b, [(0.13 + i * 0.02, W((0.13 + i * 0.02 - 0.095) / 0.885) * (0.42 + 0.13 * math.sin(i * 1.9))) for i in range(40)], 0.0007, "edge", h=0.00015)
    b.tube(curve([(0.014, -0.18, 0.012), (0.04, -0.21, 0.02), (0.035, -0.25, 0.012)], 10), 0.004, 5, "cloth_red")
    with b.at(xf((0.035, -0.258, 0.012))):
        b.lathe([(-0.04, 0.009), (-0.03, 0.0075), (-0.006, 0.0048), (0.004, 0.0065), (0.012, 0.002)], 9, "cloth_red", shape=lambda a, i: 1 + 0.22 * math.sin(a * 9))


@waffe
def w_ashbrand(b):
    """Aschenbrand, Corvins Schwert: verkohlte Klinge mit Glutader, die zerbrochene
    Sonnenkrone als Parier, abgebrochene Spitze."""
    griff(b, -0.36, 0.075, 0.017, "leather_dark", "gold")
    for y in (-0.2, -0.08):
        bund(b, y, 0.0215, 0.02, "gold")
    # Knauf: halbe Sonne mit Glutstein
    with b.at(xf((0, -0.395, 0))):
        b.gem(0.022, 0.026, "ember", 6, low=0.03)
    for k in range(5):
        a = math.pi + (k - 2) * 0.55
        b.tube(curve([(math.sin((k - 2) * 0.55) * 0.012, -0.362, 0), (math.sin((k - 2) * 0.55) * 0.036, -0.392, 0),
                      (math.sin((k - 2) * 0.55) * (0.052 if k != 3 else 0.03), -0.432 - (0.018 if k == 2 else 0) + (0.014 if k == 3 else 0), 0)], 8),
               lambda u: 0.0085 - 0.0075 * u, 6, "gold")
    # Parier: Kronenzacken, links heil, rechts gebrochen
    mitte(b, 0.098, 0.052, 0.028, 0.05, "char", "ember", 0.015)
    for s in (1, -1):
        L = 1.0 if s > 0 else 0.55
        up = 0.0 if s > 0 else 0.07
        b.tube(curve([(s * 0.03, 0.098, 0), (s * 0.1 * L, 0.092 + up * 0.6, 0), (s * 0.16 * L, 0.11 + up, 0), (s * 0.2 * L, 0.15 + up, 0)], 20), lambda u: 0.021 - 0.012 * u, 8, "gold", flat=0.6, ref=Z,
               tint=lambda p: 0.45 + 0.55 * smooth(-0.5, 0.6, noise1(p[0] * 60, 5)))
    # heile Zacken außen (+x), abgebrochene Stümpfe auf der Armseite
    for x, y, h, gebr in ((0.2, 0.143, 0.13, False), (0.145, 0.108, 0.1, False), (0.092, 0.108, 0.17, False),
                          (-0.082, 0.165, 0.075, True), (-0.108, 0.19, 0.035, True)):
        sx = 0.015 if abs(x) < 0.18 else 0.011
        spitze = [(x - sx, y), (x + sx, y), (x + sx * 0.5 + x * 0.04, y + h * 0.6), (x + x * 0.14, y + h), (x - sx * 0.5 + x * 0.05, y + h * 0.55)]
        if gebr:
            spitze = [(x - sx, y), (x + sx, y), (x + sx * 0.8, y + h * 0.7), (x + sx * 0.15, y + h * 0.55), (x - sx * 0.3, y + h), (x - sx * 0.7, y + h * 0.72)]
        b.plate(spitze, 0.013, "gold", 0.004, tint=lambda p: 0.4 + 0.6 * smooth(-0.6, 0.5, noise1(p[0] * 50 + p[1] * 40, 8)))
    W = keys([(0, 0.05), (0.06, 0.043), (0.3, 0.054), (0.62, 0.066), (0.86, 0.062), (0.93, 0.05), (1, 0.013)])
    kl = Klinge(b, 0.115, 1.86, W, keys([(0, 0.0125), (0.8, 0.0085), (1, 0.003)]), fuller=(0.36, 0.55, 0.88), n=56, nick=0.2, seed=13,
                mats=("char", "ash_edge", "char"), tint=lambda p: 0.75 + 0.25 * noise1(p[1] * 30 + p[0] * 60, 6))
    kl.einlage(b, riss(0.17, 1.72, 0.012, 36, 21), 0.0042, "ember", h=0.0012)
    for k in range(9):
        y = 0.3 + k * 0.16 + hsh(k, 3) * 0.05
        s = 1 if k % 2 else -1
        w = W((y - 0.115) / 1.745)
        kl.einlage(b, [(y, s * 0.006), (y + 0.03, s * w * 0.4), (y + 0.045, s * w * 0.62), (y + 0.085, s * w * 0.92)], 0.0017, "ember", h=0.0007)
    # abgebrochene, glühende Spitze
    for x, h, r in ((-0.012, 0.075, 0.014), (0.016, 0.04, 0.011)):
        with b.at(xf((x, 1.85, 0), scale=(1, 1, 0.45))):
            b.lathe([(-0.02, r), (h * 0.5, r * 0.55), (h, 0.0006)], 5, "char")
    for x, y, r in ((0.02, 1.93, 0.012), (-0.03, 1.95, 0.008), (0.005, 2.0, 0.006)):
        with b.at(xf((x, y - 0.06, 0), (0, 0, 1), x * 12, (1, 1, 0.4))):
            b.gem(r, r * 2, "ember", 4, low=r)


@waffe
def w_gravesword(b):
    """Grabritter: Bronzeklinge mit Grabschrift, sargförmiger Knauf, Scharten."""
    griff(b, -0.13, 0.072, 0.015, "leather", "bronze")
    b.plate([(-0.016, -0.195), (0.016, -0.195), (0.031, -0.155), (0.022, -0.128), (-0.022, -0.128), (-0.031, -0.155)], 0.028, "bronze", 0.006)
    for s in (1, -1):
        b.strip([(0, -0.188, s * 0.0145), (0, -0.138, s * 0.0145)], (0, 0, s), 0.003, 0.0016, "verdigris")
        b.strip([(-0.014, -0.155, s * 0.0145), (0.014, -0.155, s * 0.0145)], (0, 0, s), 0.003, 0.0016, "verdigris")
    mitte(b, 0.09, 0.032, 0.02, 0.036, "bronze", "soul", 0.008)
    for s in (1, -1):
        up = 0.0 if s > 0 else 0.05
        b.plate([(s * x, y + up * min(1.0, x / 0.11)) for x, y in ((0.02, 0.08), (0.1, 0.074), (0.145, 0.052), (0.162, 0.062), (0.146, 0.094), (0.154, 0.122), (0.125, 0.11), (0.09, 0.103), (0.02, 0.104))], 0.019, "bronze", 0.0045,
                tint=lambda p: 0.55 + 0.45 * smooth(-0.6, 0.6, noise1(p[0] * 45, 2)))
    W = keys([(0, 0.034), (0.1, 0.03), (0.55, 0.031), (0.8, 0.035), (0.93, 0.022), (1, 0.001)])
    kl = Klinge(b, 0.102, 1.15, W, dicke(0.0075, 0.0052), fuller=(0.46, 0.45, 0.7), n=46, nick=0.3, seed=4, mats=("bronze", "bronze_edge", "verdigris"),
                tint=lambda p: 0.55 + 0.45 * smooth(-0.7, 0.5, noise1(p[1] * 14 + p[0] * 50, 9)))
    runen(kl, b, 0.17, 0.046, 12, 0.025, "bronze_edge", 17, w=0.0013, h=0.0005)
    fehlschaerfe(b, 0.1, 0.037, 0.05, 0.0078, "bronze")


@waffe
def w_sunblade(b):
    """Edles Sonnenschwert: Strahlenparier, angesengte Klinge."""
    griff(b, -0.118, 0.072, 0.0142, "cloth_red", "gold", draht="gold")
    b.lathe([(-0.13, 0.014), (-0.116, 0.019)], 12, "gold")
    b.plate(kreis(0, -0.155, 0.027, 20), 0.022, "gold", 0.005)
    strahlen(b, -0.155, 0.024, 0.046, 12, "gold", 0.008, winkel=math.pi / 2)
    for s in (1, -1):
        b.rivets([(0, -0.155, s * 0.011)], 0.011, "ember_dim", (0, 0, s), 10)
    mitte(b, 0.094, 0.03, 0.024, 0.038, "gold")
    parier(b, 0.093, 0.135, "gold", hub=0.028, r0=0.013, r1=0.0075)
    for s in (1, -1):
        with b.at(xf((0, 0, s * 0.018))):
            b.plate(kreis(0, 0.094, 0.022, 20), 0.008, "gold", 0.002)
            strahlen(b, 0.094, 0.019, 0.052, 10, "gold", 0.004, winkel=math.pi / 2, lang=lambda i: 1.0 if i % 2 == 0 else 0.7)
        b.rivets([(0, 0.094, s * 0.022)], 0.012, "sunglow", (0, 0, s), 10)
    W = schwertform(0.033, 0.17, 0.82)
    kl = Klinge(b, 0.108, 1.15, W, dicke(0.0064), fuller=(0.36, 0.5, 0.7), n=36, mats=("steel", "edge", "scorch"),
                tint=lambda p: lerp(0.35, 1.0, smooth(0.55, 0.95, 1.0 - (p[1] - 0.1) * 0.55 + 0.3 * noise1(p[1] * 16 + p[0] * 80, 3) + abs(p[0]) * 4)))
    kl.einlage(b, [(0.14 + i * 0.05, 0.0) for i in range(12)], 0.0016, "gold", h=0.0004)
    for k in range(5):
        y = 0.2 + k * 0.11
        kl.einlage(b, [(y, -0.008), (y + 0.03, 0), (y, 0.008)], 0.0009, "gold", h=0.0003)


@waffe
def w_rootsword(b):
    """Von Wurzeln durchwachsenes Schwert."""
    griff(b, -0.11, 0.072, 0.0142, "leather", "bronze")
    knauf(b, -0.11, 0.028, "rust", 7, 1.0)
    mitte(b, 0.09, 0.03, 0.02, 0.03, "rust")
    parier(b, 0.09, 0.13, "rust", hub=0.01, r0=0.0135, r1=0.009)
    W = keys([(0, 0.033), (0.3, 0.028), (0.55, 0.036), (0.8, 0.03), (0.92, 0.02), (1, 0.0008)])
    kl = Klinge(b, 0.1, 1.3, W, dicke(0.0068), fuller=(0.3, 0.5, 0.72), n=44, nick=0.24, seed=7, mats=("rust", "steel", "darksteel"),
                tint=lambda p: 0.6 + 0.4 * noise1(p[1] * 21 + p[0] * 70, 12))
    # Hauptwurzeln winden sich um Griffschutz und Klinge
    for k, (hoch, ph, r) in enumerate(((0.93, 0.0, 0.0115), (0.66, 2.3, 0.0095), (0.47, 4.2, 0.008))):
        pts = [(0.015 * math.cos(ph), 0.07, 0.022 * math.sin(ph) + 0.001)]
        for i in range(1, 15):
            u = i / 14
            y = lerp(0.09, 0.1 + 1.2 * hoch, u)
            a = ph + u * (9 + k)
            w = W((y - 0.1) / 1.2)
            pts.append(((w + 0.004) * math.cos(a) * 0.95, y, 0.014 * math.sin(a) * (1 - 0.4 * u)))
        p = ranke(b, pts, r, 0.0012, "bark", 6, k, res=60)
        for j in range(9, 56, 7):
            q = p[j]
            d = (math.copysign(1, q[0]) * 0.8, 0.6 + hsh(j, k), (hsh(j, k + 2) - 0.5))
            tip = q + np.array(d) / np.linalg.norm(d) * (0.035 + 0.035 * hsh(j, k + 1))
            ranke(b, [q, (q + tip) / 2 + np.array((0, 0.012, 0)), tip], r * 0.45, 0.0006, "bark", 5, j, res=8)
            if j % 14 == 9:
                with b.at(align(np.array(d), tip)):
                    b.slab(lambda u, v: (((v - 0.5) * 0.022) * math.sin(math.pi * u * 0.92 + 0.08), u * 0.034, 0), lambda u, v: 0.0012 * math.sin(math.pi * v) + 0.0002, 6, 4, "leaf")
    # Wurzelballen an der Parier
    for k in range(7):
        a = k / 7 * TAU
        s = 1 if math.cos(a) > 0 else -1
        ranke(b, [(0.0, 0.11, 0.008 * math.sin(a)), (s * 0.04, 0.09 + 0.03 * math.sin(a), 0.026 * math.sin(a * 2)),
                  (s * (0.07 + 0.07 * hsh(k)), 0.08 + 0.05 * (hsh(k, 2) - 0.6), 0.012 * math.sin(a))], 0.009, 0.001, "bark", 6, k + 9, res=14)


@waffe
def w_riftblade(b):
    """Rissklinge: dunkles Glasmetall, blauweiße Blitzadern, schwebende Splitter."""
    riss_griff(b, -0.112, 0.072)
    riss_knauf(b, -0.112, 0.03)
    riss_parier(b, 0.09, 0.13)
    W = keys([(0, 0.03), (0.08, 0.023), (0.45, 0.033), (0.68, 0.041), (0.73, 0.027), (0.86, 0.033), (1, 0.0006)])
    kl = Klinge(b, 0.1, 1.08, W, dicke(0.0072, 0.005), fuller=(0.3, 0.45, 0.8), n=46, mats=("voidsteel", "rift_edge", "voidsteel"), nick=0.14, seed=31)
    riss_adern(b, kl, 0.13, 1.0, W, 31)
    splitter(b, [(0.052, 0.82, 0.02, 0.06, -0.25), (0.047, 1.02, 0.011, 0.04, -0.45), (-0.05, 0.93, 0.009, 0.034, 0.35), (-0.014, 1.13, 0.008, 0.032, 0.1)])


def riss_griff(b, y0, y1, r=0.0142):
    griff(b, y0, y1, r, "leather_dark", "voidsteel", draht="rift_dim")


def riss_knauf(b, y1, r):
    b.lathe([(y1 - 0.016, r * 0.45), (y1 - 0.006, r * 0.62), (y1 + 0.002, r * 0.5)], 7, "voidsteel")
    with b.at(xf((0, y1 - 0.047, 0))):
        b.gem(r * 0.5, 0.026, "rift", 5, low=0.03)
    for k in range(3):
        a = k / 3 * TAU
        b.tube(curve([(math.cos(a) * r * 0.5, y1 - 0.012, math.sin(a) * r * 0.5), (math.cos(a) * r, y1 - 0.042, math.sin(a) * r), (math.cos(a) * r * 0.3, y1 - 0.088, math.sin(a) * r * 0.3)], 10),
               lambda u: 0.006 - 0.005 * u, 5, "voidsteel")


def riss_parier(b, y, span):
    mitte(b, y, 0.03, 0.022, 0.034, "voidsteel", "rift", 0.009)
    for s in (1, -1):
        up = 0.0 if s > 0 else 0.052
        b.plate([(s * x, yy + up * min(1.0, x / (span * 0.7))) for x, yy in ((0.018, y - 0.012), (span * 0.55, y - 0.008), (span, y - 0.04), (span * 0.8, y + 0.004), (span * 1.02, y + 0.07), (span * 0.56, y + 0.022), (0.02, y + 0.016))],
                0.015, "voidsteel", 0.0055)
        for z in (1, -1):
            b.strip([(s * x, yy + up * min(1.0, x / (span * 0.7)), z * 0.0078) for x, yy in ((0.03, y + 0.003), (span * 0.45, y + 0.01), (span * 0.62, y - 0.004), (span * 0.86, y + 0.004))],
                    (0, 0, z), 0.0016, 0.0008, "rift")


def riss_adern(b, kl, y0, y1, W, seed):
    kl.einlage(b, riss(y0, y1, 0.009, 24, seed), 0.0019, "rift", h=0.0007)
    for k in range(7):
        y = lerp(y0 + 0.05, y1 - 0.12, k / 6) + hsh(k, seed) * 0.03
        s = 1 if k % 2 else -1
        w = W((y - kl.y0) / (kl.y1 - kl.y0))
        kl.einlage(b, [(y, s * 0.002), (y + 0.022, s * w * 0.35), (y + 0.028, s * w * 0.62), (y + 0.06, s * w * 0.88)], 0.0009, "rift", h=0.0005)


def splitter(b, liste):
    for x, y, r, h, ang in liste:
        with b.at(xf((x, y, 0), (0, 0, 1), ang, (1, 1, 0.45))):
            b.gem(r, h, "voidsteel", 4, low=h * 0.6)
            b.strip([(0, -h * 0.45, r * 0.98), (r * 0.15, 0, r * 0.98), (-r * 0.05, h * 0.7, r * 0.5)], Z, 0.0014, 0.001, "rift")


@waffe
def w_riftkatana(b):
    """Risskatana: Glasklinge mit Blitzrücken."""
    griff(b, -0.168, 0.072, 0.0136, "leather_dark", "voidsteel", art="kreuz")
    b.lathe([(-0.2, 0.002), (-0.19, 0.017), (-0.164, 0.019), (-0.156, 0.016)], 7, "voidsteel", 1.12, 0.9)
    with b.at(xf((0, 0.084, 0), (1, 0, 0), math.pi / 2)):
        aussen = [(math.cos(a) * r, math.sin(a) * r) for i in range(24) for a, r in [(i / 24 * TAU, 0.053 if i % 6 == 0 else (0.038 if i % 3 else 0.043))]]
        b.plate(aussen, 0.007, "voidsteel", 0.002)
        for z in (-0.0037, 0.0037):
            with b.at(xf((0, 0, z))):
                b.ring(0.027, 0.0015, "rift", n=24, m=5)
    b.lathe([(0.086, 0.0185), (0.092, 0.019), (0.12, 0.017)], 8, "voidsteel", 1.0, 0.5)
    bk = lambda t: 0.08 * t ** 1.8
    W = keys([(0, 0.019), (0.6, 0.0155), (0.88, 0.0145), (0.95, 0.012), (1, 0.0006)])
    kl = Klinge(b, 0.095, 1.0, W, dicke(0.0056, 0.0038), bend=bk, einseitig=True, n=34, mats=("voidsteel", "rift_edge", "voidsteel"))
    kl.einlage(b, riss(0.13, 0.9, 0.0045, 30, 8, x0=-0.004), 0.0012, "rift", h=0.0005)
    kl.einlage(b, [(0.11 + i * 0.04, -W((0.11 + i * 0.04 - 0.095) / 0.905) * 0.86) for i in range(21)], 0.0012, "rift", h=0.0007)
    splitter(b, [(bk(0.68) - 0.034, 0.71, 0.006, 0.028, 0.15), (bk(0.8) - 0.036, 0.82, 0.005, 0.02, 0.2), (bk(0.9) - 0.028, 0.91, 0.004, 0.016, 0.3)])


# ================================================================ Dolche

@waffe
def w_moonsickle(b):
    """Mondsichel: silberner Sicheldolch."""
    griff(b, -0.095, 0.07, 0.0135, "cloth_blue", "silver", draht="silver")
    b.lathe([(-0.108, 0.012), (-0.096, 0.018)], 10, "silver")
    with b.at(xf((0, -0.135, 0))):
        b.tube([(math.sin(a) * 0.028, math.cos(a) * 0.028, 0) for a in np.linspace(0.45, TAU - 0.45, 28)], lambda u: 0.0028 + 0.0075 * math.sin(u * math.pi), 8, "silver", ref=Z)
        b.gem(0.008, 0.01, "moonglow", 6)
    mitte(b, 0.082, 0.022, 0.014, 0.028, "silver", "moonglow", 0.0075)
    for s in (1, -1):
        b.tube(curve([(s * 0.015, 0.082, 0), (s * 0.048, 0.076, 0), (s * 0.062, 0.052, 0)], 10), lambda u: 0.008 - 0.0065 * u, 7, "silver")
    pfad = [(0, 0.092), (-0.022, 0.17), (-0.012, 0.262), (0.045, 0.335), (0.128, 0.352), (0.2, 0.31), (0.232, 0.232)]
    W = keys([(0, 0.022), (0.1, 0.034), (0.35, 0.056), (0.6, 0.05), (0.85, 0.028), (1, 0.001)])
    auf = bogenklinge(b, pfad, W, keys([(0, 0.0065), (0.8, 0.0042), (1, 0.0005)]), ("silver", "edge"), 48, innen=-1)
    for s in (1, -1):
        p = [auf(t, -0.16, s) for t in np.linspace(0.08, 0.86, 30)]
        b.strip(p, (0, 0, s), 0.0014, 0.0005, "moonglow")
        for k, t in enumerate((0.25, 0.4, 0.55, 0.7)):
            q = auf(t, -0.34, s)
            with b.at(xf(q)):
                b.ring(0.0055 - k * 0.0008, 0.001, "gold", n=14, m=4, a0=0.6 + k, a1=TAU * 0.72 + k)


@waffe
def w_featherblade(b):
    """Federklinge: leichter Krummdolch, Parier aus Federn."""
    griff(b, -0.095, 0.07, 0.013, "leather", "silver", draht="silver")
    b.lathe([(-0.108, 0.012), (-0.096, 0.017)], 10, "silver")

    def feder(x0, y0, ang, L, w, mat, z=0.0, th=0.0035):
        with b.at(align((math.cos(ang), math.sin(ang), 0), (x0, y0, z))):
            out = []
            for i, u in enumerate(np.linspace(0, 1, 10)):
                out.append((w * math.sin(math.pi * min(1, u * 0.88 + 0.08)) * (1 - 0.18 * (i % 2)), u * L))
            poly = out + [(-x * 0.72, y) for x, y in out[::-1][1:]]
            b.plate(poly, th, mat, 0.0012)
            for s in (1, -1):
                b.strip([(0, 0.004, s * th * 0.5), (0, L * 0.9, s * th * 0.5)], (0, 0, s), 0.0011, 0.0008, "gold")
                for k in range(1, 5):
                    for q in (1, -0.72):
                        b.strip([(0, L * k / 6, s * th * 0.5), (q * w * 0.72, L * (k / 6 + 0.13), s * th * 0.5)], (0, 0, s), 0.0005, 0.0005, "darksteel")

    for s in (1, -1):
        for k, (a, L) in enumerate(((0.02, 0.085), (-0.38, 0.068), (-0.8, 0.05))):
            ang = a if s > 0 else math.pi - a - 0.75
            feder(s * 0.012, 0.085 - k * 0.006, ang, L, 0.0125, "silver", z=(k - 1) * 0.0018 * s)
    mitte(b, 0.084, 0.018, 0.014, 0.026, "silver", "soul", 0.006)
    feder(0.004, -0.108, -math.pi / 2 - 0.4, 0.07, 0.012, "silver")
    bend = lambda t: 0.085 * t ** 2 - 0.012 * math.sin(t * math.pi)
    W = keys([(0, 0.019), (0.3, 0.022), (0.65, 0.024), (0.85, 0.017), (1, 0.0005)])
    kl = Klinge(b, 0.094, 0.62, W, dicke(0.0052, 0.0032), bend=bend, einseitig=True, n=30, mats=("silver", "edge", "darksteel"))
    kl.einlage(b, [(0.12 + i * 0.035, -0.004) for i in range(13)], 0.0011, "gold", h=0.0003)
    for k in range(9):
        y = 0.15 + k * 0.042
        kl.einlage(b, [(y, -0.004), (y + 0.03, 0.007)], 0.0007, "gold", h=0.00025)
        kl.einlage(b, [(y, -0.004), (y + 0.025, -0.013)], 0.0007, "gold", h=0.00025)


@waffe
def w_sundagger(b):
    """Sonnenstilett: dreikantige Klinge, Strahlenkranz."""
    griff(b, -0.092, 0.068, 0.0132, "cloth_red", "gold", draht="gold")
    b.plate(kreis(0, -0.118, 0.019, 18), 0.018, "gold", 0.004)
    strahlen(b, -0.118, 0.017, 0.034, 8, "gold", 0.006, winkel=math.pi / 2)
    for s in (1, -1):
        b.rivets([(0, -0.118, s * 0.009)], 0.008, "sunglow", (0, 0, s), 8)
    b.plate(kreis(0, 0.086, 0.025, 20), 0.022, "gold", 0.005)
    strahlen(b, 0.086, 0.022, 0.075, 16, "gold", 0.007, br=0.07, lang=lambda i: (1.0 if i % 4 == 0 else 0.74 if i % 2 == 0 else 0.52) if not 10 <= i <= 14 else 0.4)
    for s in (1, -1):
        with b.at(xf((0, 0.086, s * 0.0115))):
            b.ring(0.016, 0.0018, "bronze", n=18, m=5)
        b.rivets([(0, 0.086, s * 0.011)], 0.0105, "sunglow", (0, 0, s), 10)
    kl = Klinge(b, 0.098, 0.45, keys([(0, 0.016), (0.1, 0.0125), (0.8, 0.0085), (1, 0.0003)]), keys([(0, 0.0085), (0.8, 0.0055), (1, 0.0003)]),
                fuller=(0.34, 0.5, 0.75), n=22, mats=("steel", "edge", "gold"))


# ================================================================ Stäbe

def klauen(b, y, r, hoehe, n, mat, winkel=0.0, dick=0.009, aus=1.5, spitz=0.45):
    for k in range(n):
        a = winkel + k / n * TAU
        c, s = math.cos(a), math.sin(a)
        p = curve([(c * r * 0.5, y, s * r * 0.5), (c * r * aus, y + hoehe * 0.34, s * r * aus), (c * r * aus * 0.9, y + hoehe * 0.72, s * r * aus * 0.9), (c * r * spitz, y + hoehe, s * r * spitz)], 16)
        b.tube(p, lambda u: dick * (1 - 0.86 * u), 7, mat)


@waffe
def w_staff(b):
    """Glutklinge (Zauberstab): Klauenspitze um einen Glutkern."""
    schaft(b, -0.55, 0.86, 0.017, "wood", knoten=0.12, seed=3, krumm=0.008)
    stangengriff(b, -0.11, 0.1)
    schuh(b, -0.55, 0.018, "bronze", 0.07)
    for y in (-0.3, 0.3, 0.62):
        schaftring(b, y, 0.0185, "bronze")
    b.lathe([(0.82, 0.019), (0.86, 0.03), (0.885, 0.026), (0.9, 0.034), (0.915, 0.02)], 12, "bronze")
    klauen(b, 0.9, 0.05, 0.215, 4, "bronze", math.pi / 4, 0.011)
    with b.at(xf((0, 0.995, 0))):
        b.gem(0.036, 0.062, "ember", 7, low=0.062)
    for k in range(4):
        dorn(b, (math.cos(k * math.pi / 2) * 0.02, 0.89, math.sin(k * math.pi / 2) * 0.02), (math.cos(k * math.pi / 2), 0.9, math.sin(k * math.pi / 2)), 0.06, 0.006, "bronze", haken=0.6)
    for k in range(2):
        p = [(math.cos(i * 0.42 + k * math.pi) * 0.0185, 0.45 + i * 0.008, math.sin(i * 0.42 + k * math.pi) * 0.0185) for i in range(46)]
        b.tube(p, 0.0022, 4, "ember_dim")


@waffe
def w_starstaff(b):
    """Sternenstab: Astrolabium mit verschränkten Ringen."""
    schaft(b, -0.7, 0.82, 0.0165, "ebony", n=12)
    stangengriff(b, -0.12, 0.11, mat="cloth_blue", bunde="gold")
    schuh(b, -0.7, 0.018, "gold", 0.08)
    for y in (-0.45, -0.26, 0.28, 0.52, 0.74):
        schaftring(b, y, 0.018, "gold", 0.018)
    b.lathe([(0.8, 0.019), (0.84, 0.028), (0.86, 0.018), (0.9, 0.012), (0.93, 0.022), (0.945, 0.006)], 12, "gold")
    C = (0, 1.075, 0)
    for s in (1, -1):
        b.tube(curve([(s * 0.012, 0.84, 0), (s * 0.085, 0.9, 0), (s * 0.142, 1.0, 0), (s * 0.15, 1.075, 0)], 16), lambda u: 0.0095 - 0.004 * u, 8, "gold")
        b.ball(0.012, "gold", 8, 6, (s * 0.151, 1.077, 0))
    for R, ax, ang, mat, flach in ((0.135, (0, 1, 0), 0.0, "gold", 0.55), (0.108, (1, 0.25, 0), 1.15, "silver", 0.55), (0.082, (0.3, 0, 1), 0.85, "gold", 0.6)):
        with b.at(xf(C, ax, ang)):
            b.ring(R, 0.0062, mat, n=48, m=6, flat=flach)
            for i in range(16):
                a = i / 16 * TAU
                b.rivets([(math.cos(a) * R, math.sin(a) * R, 0.0036)], 0.003, "starlight", n=5)
    with b.at(xf(C)):
        b.ball(0.034, "starlight", 14, 10)
        strahlen(b, 0, 0.026, 0.066, 4, "starlight", 0.006, winkel=math.pi / 4)
    b.tube([(0, 0.94, 0), (0, 1.04, 0)], 0.0035, 6, "gold")
    b.tube([(0, 1.11, 0), (0, 1.215, 0)], 0.0035, 6, "gold")
    with b.at(xf((0, 1.232, 0))):
        b.gem(0.016, 0.042, "starlight", 4, low=0.02)


@waffe
def w_lanternstaff(b):
    """Erntestab mit hängender Laterne."""
    schaft(b, -0.7, 0.98, 0.019, "wood", knoten=0.2, seed=6, krumm=0.011)
    stangengriff(b, -0.12, 0.11, mat="cloth")
    schuh(b, -0.7, 0.02, "iron", 0.09)
    for y in (-0.42, 0.34, 0.9):
        schaftring(b, y, 0.021, "iron", 0.026, 5)
    # Krummhals
    hals = curve([(0, 0.95, 0), (0, 1.11, 0), (0.035, 1.22, 0), (0.12, 1.265, 0), (0.205, 1.232, 0), (0.228, 1.15, 0), (0.205, 1.11, 0)], 40)
    b.tube(hals, lambda u: 0.019 - 0.012 * u, 9, "wood", tint=0.85)
    b.tube(curve([(0.01, 1.16, 0), (0.075, 1.195, 0), (0.09, 1.155, 0), (0.06, 1.135, 0), (0.05, 1.16, 0)], 18), lambda u: 0.0065 - 0.004 * u, 6, "iron")
    for k, (y, ry) in enumerate(((1.128, 0.0), (1.096, math.pi / 2), (1.064, 0.0))):
        with b.at(xf((0.206, y, 0), (0, 1, 0), ry)):
            b.tube([(math.cos(a) * 0.012, math.sin(a) * 0.021, 0) for a in np.linspace(0, TAU, 17)[:-1]], 0.0038, 6, "iron", closed=True, ref=Z)
    with b.at(xf((0.206, 0.9, 0))):
        b.lathe([(0.11, 0.008), (0.135, 0.018), (0.142, 0.01), (0.152, 0.008)], 8, "iron")
        b.lathe([(0.07, 0.078), (0.082, 0.072), (0.11, 0.02), (0.114, 0.012)], 6, "iron", turn=math.pi / 6)
        b.lathe([(-0.085, 0.012), (-0.078, 0.05), (-0.064, 0.062), (-0.052, 0.05)], 6, "iron", turn=math.pi / 6)
        for k in range(6):
            a = k / 6 * TAU + math.pi / 6
            c, s = math.cos(a), math.sin(a)
            b.tube([(c * 0.052, -0.055, s * 0.052), (c * 0.066, 0.01, s * 0.066), (c * 0.07, 0.072, s * 0.07)], 0.0055, 6, "iron")
            dorn(b, (c * 0.074, 0.076, s * 0.074), (c, 0.45, s), 0.028, 0.006, "iron", haken=0.7)
        for yy, rr in ((-0.02, 0.059), (0.04, 0.066)):
            with b.at(xf((0, yy, 0), (1, 0, 0), math.pi / 2)):
                b.tube([(math.cos(a) * rr, math.sin(a) * rr, 0) for a in np.linspace(0, TAU, 7)[:-1] + math.pi / 6], 0.0025, 5, "iron", closed=True, ref=Z)
        b.lathe([(-0.052, 0.028), (-0.022, 0.044), (0.022, 0.048), (0.058, 0.032), (0.068, 0.012)], 6, "lanternglow", turn=math.pi / 6)
        b.lathe([(-0.13, 0.003), (-0.1, 0.014), (-0.082, 0.008)], 6, "iron")
    # Ährenbündel und Bänder unter dem Kopf
    for k in range(16):
        a = k / 16 * TAU
        c, s = math.cos(a), math.sin(a)
        l = 0.16 + 0.07 * hsh(k, 2)
        p = curve([(c * 0.021, 0.93, s * 0.021), (c * 0.04, 0.86, s * 0.04), (c * 0.058, 0.93 - l, s * 0.058)], 8)
        b.tube(p, 0.0019, 4, "straw")
        with b.at(align(p[-1] - p[-2], p[-1])):
            b.gem(0.007, 0.032, "straw", 5, low=0.008)
    schaftring(b, 0.93, 0.026, "cloth_red", 0.03)
    for s, x in ((1, -0.02), (-1, -0.01)):
        p = curve([(x, 0.93, s * 0.022), (x - 0.04, 0.83, s * 0.035), (x - 0.025, 0.7, s * 0.02), (x - 0.055, 0.6, s * 0.03)], 14)
        b.tube(p, 0.012, 4, "cloth_red", flat=0.14)


@waffe
def w_antlerstaff(b):
    """Geweihstab."""
    schaft(b, -0.62, 0.92, 0.019, "bark", knoten=0.28, seed=11, krumm=0.014)
    stangengriff(b, -0.12, 0.11, mat="leather", bunde="bone")
    schuh(b, -0.62, 0.02, "bone", 0.1)
    for y in (-0.36, 0.4):
        schaftring(b, y, 0.022, "leather", 0.05)
    b.lathe([(0.86, 0.022), (0.9, 0.036), (0.95, 0.032), (0.99, 0.042), (1.0, 0.02)], 10, "bone")

    def spross(pts, r0, r1):
        p = curve(pts, 26)
        b.tube(p, lambda u: lerp(r0, r1, u), 8, "antler", shape=lambda a, u: 1 + 0.16 * noise1(a * 3 + u * 9, 4),
               tint=lambda q: lerp(0.62, 1.12, smooth(1.0, 1.33, q[1])))
        return p

    for s in (1, -1):
        h = spross([(s * 0.012, 0.95, 0), (s * 0.09, 1.02, -0.01), (s * 0.15, 1.12, -0.02), (s * 0.155, 1.23, 0.0), (s * 0.11, 1.33, 0.02)], 0.023, 0.003)
        spross([h[5], h[5] + (s * 0.075, 0.01, 0.02), h[5] + (s * 0.115, 0.075, 0.035)], 0.012, 0.0015)
        spross([h[12], h[12] + (-s * 0.045, 0.035, 0.035), h[12] + (-s * 0.052, 0.11, 0.045)], 0.011, 0.0015)
        spross([h[18], h[18] + (s * 0.052, 0.04, -0.01), h[18] + (s * 0.068, 0.115, -0.006)], 0.0095, 0.0012)
        # Anhänger
        q = h[5] + (s * 0.07, 0.012, 0.018)
        b.tube([q, q + (s * 0.004, -0.11, 0)], 0.0017, 4, "cloth_red")
        with b.at(xf(q + (s * 0.004, -0.125, 0))):
            b.gem(0.009, 0.018, "soul", 5, low=0.022)
    # Schädelzier und Seelenstein
    with b.at(xf((0, 1.085, 0))):
        b.gem(0.027, 0.055, "soul", 7, low=0.045)
    klauen(b, 0.99, 0.034, 0.1, 3, "antler", 0.5, 0.008, 1.35, 0.5)


@waffe
def w_sunstaff(b):
    """Sonnenstab mit Heiligenscheinkrone."""
    schaft(b, -0.68, 0.9, 0.0165, "ivory", n=12)
    stangengriff(b, -0.12, 0.11, mat="cloth_red", bunde="gold")
    schuh(b, -0.68, 0.018, "gold", 0.09)
    for y in (-0.4, 0.3, 0.62, 0.86):
        schaftring(b, y, 0.0185, "gold", 0.022)
    for k in range(2):
        p = [(math.cos(i * 0.3 + k * math.pi) * 0.0172, 0.33 + i * 0.0048, math.sin(i * 0.3 + k * math.pi) * 0.0172) for i in range(58)]
        b.tube(p, 0.0021, 4, "gold")
    b.lathe([(0.89, 0.018), (0.93, 0.032), (0.955, 0.02), (0.98, 0.036), (1.0, 0.03), (1.01, 0.008)], 12, "gold")
    C = 1.13
    for s in (1, -1):
        b.tube(curve([(s * 0.02, 0.95, 0), (s * 0.09, 0.99, 0), (s * 0.125, 1.08, 0), (s * 0.122, 1.135, 0)], 16), lambda u: 0.011 - 0.005 * u, 8, "gold", flat=0.7, ref=Z)
    with b.at(xf((0, C, 0))):
        b.ring(0.122, 0.0095, "gold", n=56, m=8, flat=0.6)
        b.ring(0.092, 0.0035, "sunglow", n=48, m=5)
    strahlen(b, C, 0.128, 0.215, 20, "gold", 0.007, br=0.038, winkel=math.pi / 2, lang=lambda i: (1.0 if i % 2 == 0 else 0.76) if not (9 <= i <= 11) else 0.62)
    for a in (math.pi / 2, math.pi / 2 + TAU / 3, math.pi / 2 - TAU / 3):
        b.tube([(math.cos(a) * 0.04, C + math.sin(a) * 0.04, 0), (math.cos(a) * 0.095, C + math.sin(a) * 0.095, 0)], 0.004, 6, "gold")
    with b.at(xf((0, C, 0))):
        b.ball(0.035, "sunglow", 16, 10)
        b.ring(0.044, 0.005, "gold", n=28, m=6)
        with b.at(xf(axis=(0, 1, 0), ang=math.pi / 2)):
            b.ring(0.044, 0.003, "gold", n=28, m=5)


@waffe
def w_riftstaff(b):
    """Rissstab: gespaltene Glasfinger um einen Blitzkern."""
    schaft(b, -0.66, 0.86, 0.0165, "voidsteel", n=7)
    stangengriff(b, -0.12, 0.11, bunde="voidsteel")
    for y in (-0.45, -0.25, 0.3, 0.55, 0.8):
        schaftring(b, y, 0.0175, "voidsteel", 0.03)
        with b.at(xf((0, y, 0), (1, 0, 0), math.pi / 2)):
            b.ring(0.0208, 0.0016, "rift", n=21, m=4)
    with b.at(xf((0, -0.72, 0), (1, 0, 0), math.pi)):
        b.gem(0.018, 0.09, "voidsteel", 5, low=0.04)
    for k in (0, 1):
        b.tube([(noise1(i * 1.3, k) * 0.004 + (0.0168 if k else -0.0168), 0.13 + i * 0.04, noise1(i * 1.9, k + 3) * 0.004) for i in range(17)], 0.0018, 4, "rift")
    b.lathe([(0.84, 0.019), (0.89, 0.034), (0.92, 0.02)], 7, "voidsteel")
    for k, (a, h, r) in enumerate(((0.0, 0.37, 0.105), (math.pi, 0.31, 0.095), (math.pi / 2 + 0.2, 0.22, 0.07), (-math.pi / 2 + 0.2, 0.25, 0.07))):
        c, s = math.cos(a), math.sin(a)
        p = curve([(c * 0.014, 0.89, s * 0.014), (c * r * 0.75, 0.96, s * r * 0.75), (c * r, 0.9 + h * 0.62, s * r), (c * r * 0.42, 0.9 + h, s * r * 0.42)], 14)
        b.tube(p, lambda u: max(0.0008, 0.018 * (1 - u) ** 0.6 * (0.7 + 0.6 * math.sin(u * 3.1))), 4, "voidsteel", flat=0.6)
        b.tube([q + np.array((c, 0, s)) * 0.011 * (1 - i / 13) for i, q in enumerate(p[2:13])], 0.0017, 4, "rift")
    with b.at(xf((0, 1.075, 0))):
        b.gem(0.033, 0.075, "rift", 5, low=0.065)
    for k in range(3):
        y0 = 0.94 + k * 0.035
        b.tube([(math.cos(i * 1.7 + k * 2) * (0.03 + 0.035 * hsh(i, k)), y0 + i * 0.022, math.sin(i * 1.7 + k * 2) * (0.03 + 0.035 * hsh(i, k + 4))) for i in range(8)], 0.0015, 4, "rift")
    splitter(b, [(0.0, 1.3, 0.014, 0.05, 0.1), (-0.075, 1.25, 0.008, 0.03, 0.5)])


@waffe
def w_bellstaff(b):
    """Glockenstab: Bronzeglocke unter einem eisernen Joch."""
    schaft(b, -0.74, 0.72, 0.0195, "wood", knoten=0.08, seed=2)
    stangengriff(b, -0.13, 0.11)
    schuh(b, -0.74, 0.021, "iron", 0.06)
    for y in (-0.5, -0.26, 0.3, 0.55):
        schaftring(b, y, 0.022, "iron", 0.026, 5)
    b.lathe([(0.7, 0.022), (0.74, 0.04), (0.775, 0.028), (0.79, 0.014)], 10, "iron")
    for s in (1, -1):
        b.tube(curve([(s * 0.012, 0.75, 0), (s * 0.105, 0.8, 0), (s * 0.14, 0.92, 0), (s * 0.122, 1.04, 0), (s * 0.06, 1.1, 0), (0, 1.09, 0)], 26),
               lambda u: 0.015 - 0.005 * u, 8, "iron", flat=0.75, ref=Z)
        dorn(b, (s * 0.137, 0.93, 0), (s, 0.15, 0), 0.085, 0.012, "iron", haken=-0.4 * s)
    b.ball(0.022, "bronze", 10, 8, (0, 1.095, 0))
    dorn(b, (0, 1.105, 0), (0, 1, 0), 0.07, 0.01, "iron")
    b.lathe([(1.04, 0.008), (1.075, 0.014)], 8, "iron")
    prof = [(0.845, 0.086), (0.852, 0.093), (0.87, 0.088), (0.9, 0.068), (0.95, 0.055), (1.0, 0.05), (1.028, 0.038), (1.04, 0.012)]
    b.lathe([(0.862, 0.072)] + prof[:], 20, "bronze")
    for yy, rr in ((0.875, 0.0855), (0.985, 0.0515)):
        with b.at(xf((0, yy, 0), (1, 0, 0), math.pi / 2)):
            b.ring(rr, 0.0036, "gold", n=30, m=5)
    for i in range(10):
        a = i / 10 * TAU
        b.rivets([(math.cos(a) * 0.058, 0.94, math.sin(a) * 0.058)], 0.0065, "gold", (math.cos(a), 0.25, math.sin(a)))
    b.tube([(0, 0.95, 0), (0, 0.83, 0)], 0.004, 5, "iron")
    b.ball(0.019, "iron", 10, 8, (0, 0.822, 0))
    for s, L in ((1, 0.2), (-1, 0.13)):
        p = curve([(s * 0.035, 0.73, 0), (s * 0.07, 0.68, 0.01), (s * 0.06, 0.73 - L, 0)], 12)
        b.tube(p, 0.016, 4, "cloth", flat=0.16)


@waffe
def w_censer(b):
    """Weihrauchgeißel: Griff, Kette und durchbrochenes Räuchergefäß."""
    griff(b, -0.15, 0.09, 0.0165, "leather_dark", "bronze")
    knauf(b, -0.15, 0.024, "bronze", 8)
    b.lathe([(0.088, 0.02), (0.11, 0.03), (0.13, 0.022), (0.3, 0.017), (0.33, 0.028), (0.35, 0.012)], 10, "iron")
    schaftring(b, 0.22, 0.021, "gold", 0.02)

    def glied(y, quer):
        with b.at(xf((0, y, 0), (0, 1, 0), math.pi / 2 if quer else 0)):
            b.tube([(math.cos(a) * 0.017, math.sin(a) * 0.033, 0) for a in np.linspace(0, TAU, 19)[:-1]], 0.0057, 7, "iron", closed=True, ref=Z)

    for i in range(6):
        glied(0.375 + i * 0.05, i % 2)
    with b.at(xf((0, 0.78, 0))):
        b.lathe([(-0.135, 0.012), (-0.12, 0.03), (-0.1, 0.022)], 10, "gold")
        b.lathe([(-0.105, 0.025), (-0.085, 0.085), (-0.05, 0.125), (-0.012, 0.135), (0.0, 0.142), (0.006, 0.134)], 16, "bronze")
        b.lathe([(0.02, 0.134), (0.028, 0.142), (0.042, 0.132), (0.052, 0.126)], 16, "bronze")
        for k in range(8):
            a = k / 8 * TAU
            c, s = math.cos(a), math.sin(a)
            b.tube(curve([(c * 0.126, 0.045, s * 0.126), (c * 0.105, 0.09, s * 0.105), (c * 0.055, 0.128, s * 0.055), (c * 0.012, 0.14, s * 0.012)], 12), 0.0085, 6, "bronze", flat=0.55, ref=(c, 0, s))
            dorn(b, (c * 0.138, 0.012, s * 0.138), (c, 0.05, s), 0.032, 0.008, "gold")
        b.ball(0.088, "ember_dim", 12, 8, (0, 0.03, 0), (1, 0.85, 1), shape=lambda d: 1 + 0.12 * noise1(d[0] * 9 + d[1] * 13 + d[2] * 7, 1))
        for k in range(9):
            a = k * 2.4
            b.gem(0.017, 0.02, "ember", 4, pos=(math.cos(a) * 0.05, 0.075 + 0.028 * hsh(k), math.sin(a) * 0.05))
        b.lathe([(0.134, 0.016), (0.15, 0.028), (0.17, 0.01), (0.18, 0.003)], 10, "gold")


# ================================================================ Stangenwaffen

@waffe
def w_stormspear(b):
    """Sturmspeer mit Flügeln."""
    schaft(b, -0.82, 1.3, 0.017, "ebony", n=12)
    stangengriff(b, -0.13, 0.11, mat="cloth_blue", bunde="silver")
    schuh(b, -0.82, 0.019, "silver", 0.04)
    for y in (-0.55, 0.42, 0.9, 1.22):
        schaftring(b, y, 0.019, "silver", 0.022)
    for s in (1, -1):
        p = [(math.cos(i * 0.36) * 0.0178 * s, 0.93 + i * 0.0065, math.sin(i * 0.36) * 0.0178) for i in range(44)]
        b.tube(p, 0.0022, 4, "storm")
    b.lathe([(1.25, 0.019), (1.29, 0.031), (1.34, 0.022), (1.38, 0.016)], 10, "silver")
    with b.at(xf((0, 1.335, 0))):
        b.ball(0.014, "storm", 8, 6, (0, 0, 0.022))
        b.ball(0.014, "storm", 8, 6, (0, 0, -0.022))
    for s in (1, -1):
        # Flügel: gestaffelte Schwungfedern
        for k, (x1, y1, w) in enumerate(((0.17, 1.55, 0.026), (0.14, 1.46, 0.022), (0.105, 1.385, 0.018))):
            y0 = 1.34 - k * 0.022
            b.plate([(s * 0.018, y0 - w * 0.5), (s * x1 * 0.6, y0 + (y1 - y0) * 0.14), (s * x1, y1), (s * x1 * 0.62, y0 + (y1 - y0) * 0.55), (s * 0.02, y0 + w)], 0.009 - k * 0.001, "silver", 0.003)
            for z in (1, -1):
                b.strip([(s * 0.025, y0 + 0.004, z * (0.0047 - k * 0.0005)), (s * x1 * 0.6, y0 + (y1 - y0) * 0.33, z * (0.0047 - k * 0.0005)), (s * x1 * 0.9, y0 + (y1 - y0) * 0.82, z * (0.0047 - k * 0.0005))], (0, 0, z), 0.0016, 0.0008, "darksteel")
    kl = Klinge(b, 1.36, 1.78, keys([(0, 0.016), (0.12, 0.024), (0.38, 0.047), (0.6, 0.036), (1, 0.0006)]), keys([(0, 0.012), (0.6, 0.007), (1, 0.0005)]), n=24, mats=("steel", "edge", "darksteel"))
    kl.einlage(b, riss(1.39, 1.68, 0.006, 9, 5), 0.0018, "storm", h=0.0006)
    for s in (1, -1):
        p = curve([(s * 0.02, 1.27, 0), (s * 0.06, 1.17, 0.012), (s * 0.04, 1.05, 0), (s * 0.075, 0.97, 0.008)], 14)
        b.tube(p, 0.014, 4, "cloth_blue", flat=0.14)


@waffe
def w_sunlance(b):
    """Goldene Sonnenlanze."""
    schaft(b, -1.05, 0.2, 0.019, "ivory", n=12)
    stangengriff(b, -0.14, 0.11, r=0.0195, mat="cloth_red", bunde="gold")
    schuh(b, -1.05, 0.022, "gold", 0.1)
    for y in (-0.8, -0.5, -0.22):
        schaftring(b, y, 0.021, "gold", 0.028)
    # Vamplatte (Handschutz) als Sonnenschale
    b.lathe([(0.135, 0.022), (0.145, 0.052), (0.158, 0.088), (0.178, 0.108), (0.186, 0.104), (0.178, 0.085), (0.18, 0.03), (0.21, 0.028)], 24, "gold")
    for i in range(12):
        a = i / 12 * TAU
        dorn(b, (math.cos(a) * 0.105, 0.18, math.sin(a) * 0.105), (math.cos(a), 1.1, math.sin(a)), 0.055, 0.008, "gold")
        b.rivets([(math.cos(a + 0.26) * 0.078, 0.151, math.sin(a + 0.26) * 0.078)], 0.008, "sunglow", (math.cos(a) * 0.4, -1, math.sin(a) * 0.4))
    prof = [(0.2, 0.03), (0.26, 0.036), (0.7, 0.028), (1.3, 0.02), (1.72, 0.014)]
    b.lathe(prof, 16, "gold", shape=lambda a, i: 1.0 if int(a / TAU * 16 + 0.5) % 2 == 0 else 0.82)
    R = keys(prof)
    for k in range(2):
        pts = [(math.cos(i * 0.21 + k * math.pi) * (R(0.27 + i * 0.012) + 0.001), 0.27 + i * 0.012, math.sin(i * 0.21 + k * math.pi) * (R(0.27 + i * 0.012) + 0.001)) for i in range(118)]
        b.tube(pts, 0.0032, 4, "ivory")
    for y in (0.27, 1.7):
        schaftring(b, y, float(R(y)) * 1.15, "gold", 0.035)
    Klinge(b, 1.715, 1.95, keys([(0, 0.014), (0.25, 0.033), (1, 0.0006)]), keys([(0, 0.014), (0.3, 0.012), (1, 0.0005)]), n=12, mats=("sunsteel", "sunglow", "gold"))
    for s in (1, -1):
        b.tube(curve([(s * 0.015, 1.71, 0), (s * 0.055, 1.73, 0), (s * 0.062, 1.8, 0), (s * 0.048, 1.84, 0)], 12), lambda u: 0.007 - 0.0058 * u, 6, "gold")


# ================================================================ Äxte, Hämmer, Keulen

def axtblatt(b, yc, x0, reich, h_in, h_aus, T, mats, seite=1, bart=0.0, n=20, m=8, nick=0.0, seed=1, tint=1.0):
    """Gebogenes Axtblatt: vom Auge (schmal, dick) zur Schneide (breit, dünn)."""
    def P(u, v):
        h = lerp(h_in, h_aus, v ** 1.7)
        y = yc + (u - 0.5) * h - bart * v ** 2 * max(0, 0.5 - u) * 2
        bogen = math.sqrt(max(0.0, 1 - ((u - 0.5) * 1.62) ** 2))
        x = lerp(x0, x0 + reich * (0.52 + 0.48 * bogen), v)
        if nick and v > 0.99:
            x -= nick * max(0, noise1(u * 23, seed))
        return (seite * x, y, 0)

    def D(u, v):
        return float(np.interp(v, [0, 0.12, 0.45, 0.72, 0.8, 1.0], [T, T * 0.7, T * 0.42, T * 0.5, T * 0.34, 0.0004]))
    b.slab(P, D, n, m, lambda u, v: mats[1] if v > 0.74 else mats[0], tint=tint)
    return P, D


@waffe
def w_greataxe(b):
    """Henkersaxt: Doppelblatt mit Bart, Langschäftung mit Federn aus Eisen."""
    schaft(b, -0.45, 1.2, 0.022, "wood", n=12)
    stangengriff(b, -0.2, 0.11, r=0.0215)
    b.lathe([(-0.51, 0.004), (-0.495, 0.03), (-0.455, 0.036), (-0.425, 0.026), (-0.4, 0.025)], 8, "iron")
    for y in (-0.32, 0.25, 0.55):
        schaftring(b, y, 0.025, "iron", 0.03, 6)
    for k in range(4):
        a = k / 4 * TAU
        c, s = math.cos(a), math.sin(a)
        b.tube([(c * 0.022, 0.72, s * 0.022), (c * 0.023, 1.0, s * 0.023)], 0.0055, 5, "iron", flat=0.6, ref=(c, 0, s))
        b.rivets([(c * 0.027, 0.76, s * 0.027), (c * 0.028, 0.88, s * 0.028)], 0.006, "iron", (c, 0, s))
    b.lathe([(0.98, 0.026), (1.0, 0.04), (1.02, 0.032), (1.18, 0.032), (1.2, 0.042), (1.22, 0.028)], 8, "iron", turn=math.pi / 8)
    for seite, reich, h_aus, bart in ((1, 0.35, 0.56, 0.1), (-1, 0.24, 0.32, 0.02)):
        P, D = axtblatt(b, 1.1, 0.024, reich, 0.1, h_aus, 0.02, ("darksteel", "edge"), seite, bart, n=28, nick=0.007, seed=seite + 3,
                        tint=lambda p: 0.75 + 0.25 * noise1(p[0] * 30 + p[1] * 21, 4))
        for z in (1, -1):
            pts = []
            for u in np.linspace(0.14, 0.86, 22):
                p = P(u, 0.62)
                pts.append((p[0], p[1], z * D(u, 0.62)))
            b.strip(pts, (0, 0, z), 0.0035, 0.0012, "bronze")
            for u in (0.33, 0.5, 0.67):
                p = P(u, 0.36)
                b.rivets([(p[0], p[1], z * (D(u, 0.36) - 0.001))], 0.0095, "bronze", (0, 0, z), 8)
    dorn(b, (0, 1.215, 0), (0, 1, 0), 0.125, 0.022, "iron", 4)


@waffe
def w_riftaxe(b):
    """Rissaxt: gesprungenes Glasblatt mit Blitzadern."""
    schaft(b, -0.4, 1.06, 0.019, "voidsteel", n=8)
    stangengriff(b, -0.17, 0.1, r=0.0195, bunde="voidsteel")
    riss_knauf(b, -0.4, 0.034)
    for y in (0.3, 0.55, 0.78):
        schaftring(b, y, 0.021, "voidsteel", 0.035)
        with b.at(xf((0, y, 0), (1, 0, 0), math.pi / 2)):
            b.ring(0.0248, 0.0018, "rift", n=24, m=4)
    b.lathe([(0.84, 0.022), (0.87, 0.038), (1.05, 0.034), (1.08, 0.02)], 7, "voidsteel")
    P, D = axtblatt(b, 0.97, 0.022, 0.27, 0.12, 0.46, 0.019, ("voidsteel", "rift_edge"), 1, 0.07, n=30, nick=0.026, seed=9)
    for z in (1, -1):
        for k, (u1, v1) in enumerate(((0.86, 0.86), (0.56, 0.92), (0.2, 0.84), (0.05, 0.7))):
            pts = []
            for i in range(11):
                t = i / 10
                u = lerp(0.5, u1, t) + (hsh(i, k + 2) - 0.5) * 0.09 * math.sin(t * math.pi)
                v = lerp(0.03, v1, t)
                p = P(u, v)
                pts.append((p[0], p[1], z * D(u, v)))
            b.strip(pts, (0, 0, z), np.linspace(0.0032, 0.001, 11), 0.001, "rift")
    b.plate([(-0.025, 0.9), (-0.15, 0.95), (-0.21, 1.04), (-0.12, 1.0), (-0.1, 1.07), (-0.025, 1.04)], 0.016, "voidsteel", 0.006)
    with b.at(xf((0, 1.1, 0))):
        b.gem(0.018, 0.1, "voidsteel", 4, low=0.03)
    with b.at(xf((0, 0.97, 0))):
        b.gem(0.02, 0.022, "rift", 6, pos=(0, 0, 0.033))
        b.gem(0.02, 0.022, "rift", 6, pos=(0, 0, -0.033))
    splitter(b, [(0.31, 1.22, 0.012, 0.04, -0.6), (0.33, 0.74, 0.009, 0.032, -2.4)])


def hammerkopf(b, y, prof, n, mat, turn=None, sz=1.0):
    """Drehkörper quer zum Schaft (Achse = x)."""
    with b.at(align((1, 0, 0), (0, y, 0))):
        b.lathe(prof, n, mat, 1.0, sz, turn=math.pi / n if turn is None else turn)


@waffe
def w_thunderhammer(b):
    """Donnerhammer mit Kupferspulen."""
    schaft(b, -0.55, 1.12, 0.022, "ebony", n=12)
    stangengriff(b, -0.2, 0.12, r=0.0215, bunde="copper")
    b.lathe([(-0.62, 0.004), (-0.6, 0.032), (-0.56, 0.038), (-0.54, 0.024)], 8, "iron")
    for y in (-0.38, 0.32, 0.72, 0.98):
        schaftring(b, y, 0.025, "copper", 0.03)
    p = [(math.cos(i * 0.7) * 0.0238, 0.74 + i * 0.0037, math.sin(i * 0.7) * 0.0238) for i in range(63)]
    b.tube(p, 0.0036, 5, "copper")
    Y = 1.19
    hammerkopf(b, Y, [(-0.075, 0.09), (-0.06, 0.108), (0.06, 0.108), (0.075, 0.09)], 8, "iron")
    for s in (1, -1):
        hammerkopf(b, Y, [(s * 0.07, 0.07), (s * 0.165, 0.07)], 8, "darksteel")
        for k in range(5):
            with b.at(xf((s * (0.088 + k * 0.017), Y, 0), (0, 1, 0), math.pi / 2)):
                b.ring(0.082, 0.0085, "copper", n=22, m=5)
        hammerkopf(b, Y, [(s * 0.165, 0.092), (s * 0.18, 0.118), (s * 0.245, 0.118), (s * 0.262, 0.1), (s * 0.27, 0.06)], 8, "iron")
        with b.at(xf((s * 0.205, Y, 0), (0, 1, 0), math.pi / 2)):
            b.ring(0.117, 0.006, "copper", n=8, m=6, a0=math.pi / 8, a1=TAU + math.pi / 8)
        for z in (1, -1):
            b.strip([(s * 0.186, Y + 0.05, z * 0.108), (s * 0.214, Y + 0.012, z * 0.108), (s * 0.198, Y + 0.004, z * 0.108), (s * 0.232, Y - 0.052, z * 0.108)], (0, 0, z), 0.0055, 0.0016, "storm")
            b.rivets([(s * 0.045, Y + 0.06, z * 0.098), (s * 0.045, Y - 0.06, z * 0.098)], 0.012, "copper", (0, 0, z), 8)
        for k in range(4):
            a = k * math.pi / 2 + math.pi / 4
            dorn(b, (s * 0.262, Y + math.cos(a) * 0.072, math.sin(a) * 0.072), (s, 0, 0), 0.045, 0.014, "copper", 4)
    for z in (1, -1):
        with b.at(xf((0, Y, z * 0.103))):
            b.ring(0.042, 0.008, "copper", n=24, m=6)
            b.ball(0.028, "storm", 12, 8, sc=(1, 1, 0.45))
    b.lathe([(1.28, 0.042), (1.3, 0.03), (1.32, 0.036)], 8, "copper")
    dorn(b, (0, 1.315, 0), (0, 1, 0), 0.07, 0.018, "iron", 4)
    b.lathe([(1.06, 0.026), (1.09, 0.045), (1.1, 0.05)], 8, "copper")


@waffe
def w_bonemaul(b):
    """Knochenkoloss: Riesenschädelblock mit Eisenbändern und Hörnern."""
    schaft(b, -0.55, 1.1, 0.026, "bone", n=10, knoten=0.16, seed=14, krumm=0.01)
    stangengriff(b, -0.21, 0.12, r=0.023, mat="leather", bunde="iron")
    b.ball(0.05, "bone", 12, 9, (-0.018, -0.57, 0), (1, 0.9, 0.9))
    b.ball(0.042, "bone", 12, 9, (0.025, -0.58, 0), (1, 0.9, 0.9))
    for y in (-0.4, 0.28, 0.62, 0.95):
        schaftring(b, y, 0.03, "iron", 0.035, 5)
    # Wirbel als Manschette
    for y in (1.02, 1.085, 1.15):
        b.lathe([(y - 0.028, 0.035), (y - 0.012, 0.06), (y + 0.012, 0.058), (y + 0.028, 0.034)], 10, "bone", shape=lambda a, i: 1 + 0.18 * math.sin(a * 3 + y * 50))
        for s in (1, -1):
            dorn(b, (0, y, s * 0.05), (0, 0.2, s), 0.06, 0.014, "bone")
    Y = 1.3
    hammerkopf(b, Y, [(-0.19, 0.105), (-0.14, 0.14), (-0.04, 0.122), (0.04, 0.122), (0.14, 0.14), (0.19, 0.105)], 9, "bone")
    for s in (1, -1):
        # zwei Gelenkrollen als Schlagfläche, mit Knochenwarzen
        hammerkopf(b, Y, [(s * 0.18, 0.102), (s * 0.215, 0.128), (s * 0.235, 0.12)], 10, "bone")
        for dy in (0.056, -0.056):
            b.ball(0.07, "bone", 11, 8, (s * 0.228, Y + dy, 0), (0.9, 0.92, 1.45), tint=0.82)
        for k in range(5):
            a = k / 5 * TAU + 0.3
            dorn(b, (s * 0.27, Y + math.cos(a) * 0.075, math.sin(a) * 0.075), (s, math.cos(a) * 0.4, math.sin(a) * 0.4), 0.05, 0.017, "antler", 5)
        with b.at(xf((s * 0.12, 0, 0))):
            hammerkopf(b, Y, [(-0.022, 0.141), (-0.012, 0.152), (0.012, 0.152), (0.022, 0.141)], 9, "iron")
        for k in range(9):
            a = k / 9 * TAU
            b.rivets([(s * 0.12, Y + math.cos(a) * 0.152, math.sin(a) * 0.152)], 0.013, "iron", (0, math.cos(a), math.sin(a)))
        # Hörner nach oben
        p = curve([(s * 0.07, Y + 0.09, 0), (s * 0.17, Y + 0.17, 0), (s * 0.27, Y + 0.17, 0.01), (s * 0.33, Y + 0.27, 0.02)], 22)
        b.tube(p, lambda u: 0.036 * (1 - u) + 0.002, 8, "antler", shape=lambda a, u: 1 + 0.12 * math.sin(u * 40))
    # Eisernes Joch mit Glutauge
    for z in (1, -1):
        with b.at(xf((0, Y, z * 0.128))):
            b.plate([(-0.05, -0.075), (0.05, -0.075), (0.066, 0.02), (0.035, 0.07), (-0.035, 0.07), (-0.066, 0.02)], 0.016, "iron", 0.005)
            for x in (-0.028, 0.028):
                b.plate([(x - 0.018, 0.008), (x + 0.018, 0.02 if x < 0 else 0.004), (x + 0.012, -0.012), (x - 0.012, -0.014)] if x < 0 else
                        [(x - 0.018, 0.02), (x + 0.018, 0.008), (x + 0.012, -0.014), (x - 0.012, -0.012)], 0.02, "black", 0.002)
                b.ball(0.0065, "ember", 8, 6, (x, 0.0, z * 0.009))
            for i in range(5):
                dorn(b, (-0.032 + i * 0.016, -0.072, 0), (0, -1, z * 0.25), 0.04, 0.008, "bone", 5)
    for k in range(3):
        a = (k - 1) * 0.6
        dorn(b, (math.sin(a) * 0.05, Y + 0.11, 0), (math.sin(a), 1, 0), 0.11 if k == 1 else 0.075, 0.022, "bone")


@waffe
def w_treeclub(b):
    """Wurzelkeule mit Eisenbändern."""
    def keil(y):
        return float(keys([(-0.3, 0.028), (-0.1, 0.0225), (0.12, 0.024), (0.45, 0.04), (0.8, 0.08), (1.05, 0.11), (1.24, 0.098), (1.33, 0.04)])(y))
    path = [(noise1(y * 4, 3) * 0.022 * smooth(0.15, 0.6, y), y, noise1(y * 4, 8) * 0.022 * smooth(0.15, 0.6, y)) for y in np.linspace(-0.3, 1.33, 44)]
    b.tube(path, lambda u: keil(lerp(-0.3, 1.33, u)), 16, "bark", ref=Z,
           shape=lambda a, u: 1 + (0.2 * noise1(a * 4 + u * 6, 5) + 0.13 * math.sin(a * 5 + u * 14)) * smooth(0.14, 0.4, u),
           tint=lambda p: 0.7 + 0.3 * noise1(p[1] * 13 + p[0] * 40 + p[2] * 23, 2))
    stangengriff(b, -0.21, 0.12, r=0.0245, mat="leather", bunde="iron")
    b.ball(0.042, "bark", 12, 9, (0, -0.32, 0), shape=lambda d: 1 + 0.2 * noise1(d[0] * 6 + d[2] * 9 + d[1] * 4, 1))
    # umschlingende Wurzeln
    for k in range(5):
        ph = k / 5 * TAU
        pts = []
        for i in range(9):
            u = i / 8
            y = lerp(0.2 + 0.08 * k, 1.28, u)
            a = ph + u * 3.6
            r = keil(y) * 1.1
            pts.append((math.cos(a) * r, y, math.sin(a) * r))
        ranke(b, pts, 0.006, 0.024, "bark", 6, k + 3, res=28)
        e = np.array(pts[-1])
        ranke(b, [e, e * (1.3, 1, 1.3) + (0, 0.07, 0), e * (1.75, 1, 1.75) + (0, 0.09 + 0.05 * hsh(k), 0)], 0.022, 0.002, "bark", 6, k, res=14)
    for y, m in ((0.76, 0), (1.14, 1)):
        r = keil(y) * 1.16
        b.lathe([(y - 0.036, r * 0.95), (y - 0.028, r * 1.06), (y + 0.028, r * 1.06), (y + 0.036, r * 0.95)], 18, "iron", tint=lambda p: 0.7 + 0.3 * noise1(p[0] * 60 + p[2] * 40, 2))
        for i in range(6):
            a = i / 6 * TAU + m * 0.5
            dorn(b, (math.cos(a) * r, y, math.sin(a) * r), (math.cos(a), 0.0, math.sin(a)), 0.065, 0.017, "iron", 4)
    for k in range(9):
        a, y = k * 2.4, 0.55 + 0.085 * k
        r = keil(y)
        dorn(b, (math.cos(a) * r, y, math.sin(a) * r), (math.cos(a), 0.55, math.sin(a)), 0.075, 0.019, "bark")


@waffe
def w_sunmaul(b):
    """Sonnenhammer: Kopf als Sonnenscheibe."""
    schaft(b, -0.55, 1.15, 0.022, "ivory", n=12)
    stangengriff(b, -0.2, 0.12, r=0.0218, mat="cloth_red", bunde="gold")
    b.lathe([(-0.63, 0.004), (-0.61, 0.026), (-0.575, 0.042), (-0.55, 0.024)], 12, "gold")
    for y in (-0.38, 0.32, 0.72, 1.0):
        schaftring(b, y, 0.025, "gold", 0.032)
    b.lathe([(1.02, 0.028), (1.06, 0.05), (1.1, 0.038), (1.14, 0.06)], 12, "gold")
    Y = 1.27
    # Trommel mit Schlagflächen zur Seite
    for s in (1, -1):
        hammerkopf(b, Y, [(s * 0.02, 0.08), (s * 0.1, 0.072), (s * 0.14, 0.092), (s * 0.17, 0.098), (s * 0.195, 0.08), (s * 0.205, 0.03)], 16, "sunsteel", sz=0.9)
        with b.at(xf((s * 0.166, Y, 0), (0, 1, 0), math.pi / 2)):
            b.ring(0.096, 0.007, "gold", n=24, m=5)
        dorn(b, (s * 0.2, Y, 0), (s, 0, 0), 0.075, 0.028, "gold", 8)
        for k in range(8):
            a = k / 8 * TAU
            b.rivets([(s * 0.148, Y + math.cos(a) * 0.092, math.sin(a) * 0.092 * 0.9)], 0.01, "gold", (s * 0.3, math.cos(a), math.sin(a)))
    for z in (1, -1):
        with b.at(xf((0, 0, z * 0.062))):
            b.plate(kreis(0, Y, 0.13, 32), 0.03, "gold", 0.008)
            strahlen(b, Y, 0.125, 0.235, 16, "gold", 0.012, br=0.05, winkel=math.pi / 2, lang=lambda i: (1.0 if i % 2 == 0 else 0.74) if not (i % 8 == 4) else 0.7)
        with b.at(xf((0, Y, z * 0.079))):
            b.ring(0.098, 0.0065, "bronze", n=28, m=5)
            b.ring(0.064, 0.004, "sunglow", n=24, m=4)
            b.ball(0.044, "sunglow", 12, 8, sc=(1, 1, 0.4))
            for k in range(12):
                a = k / 12 * TAU
                b.strip([(math.cos(a) * 0.07, math.sin(a) * 0.07, 0), (math.cos(a + 0.1) * 0.092, math.sin(a + 0.1) * 0.092, 0)], (0, 0, z), 0.0032, 0.0014, "bronze")
    hammerkopf(b, Y, [(-0.03, 0.126), (0.03, 0.126)], 20, "bronze", sz=0.5)


@waffe
def w_stormscepter(b):
    """Sturmzepter: gegabelte Zinken um einen Kristall."""
    schaft(b, -0.28, 0.5, 0.0165, "darksteel", n=12)
    griff(b, -0.12, 0.1, 0.017, "cloth_blue", "copper", draht="silver")
    b.lathe([(-0.34, 0.003), (-0.31, 0.022), (-0.285, 0.018), (-0.27, 0.025), (-0.255, 0.016)], 8, "silver")
    for y in (-0.19, 0.2, 0.36, 0.48):
        schaftring(b, y, 0.019, "silver", 0.022)
    p = [(math.cos(i * 0.5) * 0.0178, 0.22 + i * 0.0027, math.sin(i * 0.5) * 0.0178) for i in range(46)]
    b.tube(p, 0.0028, 5, "copper")
    b.lathe([(0.49, 0.02), (0.53, 0.04), (0.555, 0.028), (0.575, 0.034), (0.59, 0.012)], 10, "silver")
    for s in (1, -1):
        p = curve([(s * 0.015, 0.55, 0), (s * 0.075, 0.6, 0), (s * 0.108, 0.7, 0), (s * 0.085, 0.8, 0), (s * 0.095, 0.95, 0)], 26)
        b.tube(p, lambda u: 0.0165 * (1 - u * 0.82), 6, "silver", flat=0.65, ref=Z)
        b.plate([(s * 0.098, 0.68), (s * 0.158, 0.72), (s * 0.12, 0.735), (s * 0.165, 0.83), (s * 0.095, 0.765)], 0.01, "silver", 0.0035)
    for s in (1, -1):
        b.tube(curve([(0, 0.55, s * 0.02), (0, 0.63, s * 0.06), (0, 0.74, s * 0.05)], 12), lambda u: 0.0095 - 0.008 * u, 6, "copper")
    with b.at(xf((0, 0.73, 0))):
        b.gem(0.042, 0.095, "crystal_storm", 6, low=0.085)
    for k in range(4):
        s = 1 if k % 2 else -1
        y = 0.66 + 0.045 * k
        pts = [(s * 0.035, y, 0)] + [(s * lerp(0.035, 0.09, i / 4), y + (hsh(i, k) - 0.5) * 0.05, (hsh(i, k + 5) - 0.5) * 0.04) for i in range(1, 5)]
        b.tube(pts, 0.0015, 4, "storm")


# ================================================================ Sense

@waffe
def w_scythe(b):
    """Seelensense: Knochenmanschette, langes Sichelblatt, Gegendorn."""
    path = schaft(b, -0.98, 1.18, 0.0185, "ebony", n=10, krumm=0.016, seed=19, knoten=0.1)
    stangengriff(b, -0.13, 0.11, mat="cloth", bunde="iron")
    schuh(b, -0.98, 0.02, "iron", 0.05)
    for y in (-0.62, -0.34, 0.34, 0.68, 1.0):
        schaftring(b, y, 0.022, "iron", 0.028)
    griff_q = curve([(0.015, 0.42, 0), (0.075, 0.45, 0), (0.09, 0.52, 0)], 10)
    b.tube(griff_q, lambda u: 0.014 - 0.002 * u, 8, "ebony")
    b.ball(0.017, "bone", 10, 8, (0.091, 0.525, 0))
    b.lathe([(1.09, 0.02), (1.13, 0.042), (1.19, 0.036), (1.23, 0.046), (1.26, 0.022)], 9, "iron")
    # Schädel an der Manschette
    for z in (1, -1):
        with b.at(xf((0, 1.17, z * 0.038))):
            b.ball(0.038, "bone", 14, 10, (0, 0.008, 0), (1, 1.05, 0.75))
            b.plate([(-0.022, -0.02), (0.022, -0.02), (0.015, -0.052), (-0.015, -0.052)], 0.026, "bone", 0.004)
            for x in (-0.014, 0.014):
                b.ball(0.0105, "black", 8, 6, (x, 0.004, z * 0.025), (1, 0.85, 0.5))
                b.ball(0.0036, "soul", 6, 4, (x, 0.004, z * 0.031))
            for i in range(4):
                b.strip([(-0.011 + i * 0.0073, -0.022, z * 0.013), (-0.011 + i * 0.0073, -0.048, z * 0.013)], (0, 0, z), 0.0012, 0.0007, "black")
    pfad = [(0.01, 1.2), (0.2, 1.29), (0.44, 1.3), (0.66, 1.22), (0.83, 1.07), (0.93, 0.88)]
    W = keys([(0, 0.075), (0.15, 0.13), (0.4, 0.12), (0.75, 0.072), (1, 0.001)])
    auf = bogenklinge(b, pfad, W, keys([(0, 0.0105), (0.7, 0.0065), (1, 0.0005)]), ("darksteel", "edge"), 56, innen=-1,
                      tint=lambda p: 0.72 + 0.28 * noise1(p[0] * 19 + p[1] * 33, 6))
    for s in (1, -1):
        b.strip([auf(t, -0.3, s) for t in np.linspace(0.03, 0.88, 36)], (0, 0, s), 0.005, 0.0016, "iron")
        for k in range(9):
            t = 0.1 + k * 0.082
            b.strip([auf(t, -0.22, s), auf(t + 0.035, -0.03, s), auf(t + 0.052, -0.12, s)], (0, 0, s), 0.0014, 0.0008, "soul")
    for t in (0.1, 0.19, 0.28):
        q = auf(t, -0.46, 1)
        dorn(b, (q[0], q[1], 0), (-0.25 + t, 1, 0), 0.075 - t * 0.1, 0.012, "iron", 4, haken=0.5)
    b.plate([(-0.02, 1.16), (-0.11, 1.19), (-0.18, 1.3), (-0.1, 1.24), (-0.02, 1.235)], 0.012, "darksteel", 0.004)
    for s, L in ((1, 0.34), (-1, 0.24)):
        p = curve([(-0.02, 1.08, s * 0.02), (-0.09, 1.0, s * 0.035), (-0.07, 1.08 - L * 0.7, s * 0.02), (-0.12, 1.08 - L, s * 0.035)], 16)
        b.tube(p, lambda u: 0.02 * (1 - 0.7 * u), 4, "cloth", flat=0.12)


# ================================================================ Lauf

def bauen(name, ziel=None):
    b = Bau()
    WAFFEN[name](b)
    sharp = 32.0
    ob = b.object(name, sharp=sharp, uv=3.0, ao=0.6, ao_dist=0.06)
    return ob


def main(namen):
    leeren()
    gesamt = 0
    for n in namen or list(WAFFEN):
        ob = bauen(n)
        co = [v.co for v in ob.data.vertices]
        t = tris(ob)
        gesamt += t
        print("%-16s %5d Dreiecke   y %.3f .. %.3f" % (n, t, min(c.z for c in co), max(c.z for c in co)))
    ziel = os.path.join(ROOT, "assets", "models", "weapons.glb")
    export(ziel)
    print("->", ziel, len(namen or WAFFEN), "Waffen,", gesamt, "Dreiecke")


if __name__ == "__main__":
    main(sys.argv[1:])
