"""Aschenhund -> assets/models/hund.glb

Aufruf:  blender -b --python tools/blender/hund.py
Vorschau: HUND_VORSCHAU=/tmp/hund.png blender -b --python tools/blender/hund.py

Baut die neun Teile, die scripts/dog_rig.gd zusammensetzt und bewegt. Jeder Teil hat
seinen Ursprung im Gelenk des Rigs; die Formen sind in der Ruhestellung des Hundes
gezeichnet (Godot-Achsen: y oben, +z vorn, +x die linke Seite) und dann in die lokale
Achse des Teils gedreht. Alle Gelenke überlappen sich kräftig, damit nichts auseinanderfällt.

  dog_body        Rumpf mit Schulter- und Keulenmassen, Rückenmähne        Ursprung (0, 0.66, 0)
  dog_neck        Hals mit Nackenmähne und Kehlzotte                        Ursprung (0, 0.74, 0.34)
  dog_head        Schädel, Schnauze, Ohren, Augen, Reißzähne                Ursprung (0, 0.86, 0.58)
  dog_jaw         Unterkiefer mit Zähnen und Kinnzotte                      Ursprung (0, 0.83, 0.50)
  dog_tail        buschiger Schweif                                         Ursprung (0, 0.71, -0.38)
  dog_leg_up      vorderer Oberschenkel (Schulter)                          Ursprung (0.14, 0.62, 0.24)
  dog_leg_lo      vorderer Unterschenkel mit Pfote und Krallen              Ursprung (0.14, 0.36, 0.19)
  dog_leg_rear_up hinterer Oberschenkel (Keule)                             Ursprung (0.13, 0.64, -0.28)
  dog_leg_rear_lo hinterer Unterschenkel mit Sprunggelenk, Pfote, Krallen   Ursprung (0.13, 0.38, -0.33)

Materialnamen vergibt das Spiel in Lib.named(): fur, fur_white, leather_dark, bone, black, ember.
Die Scheitelfarben multipliziert Lib._vc mit der Materialfarbe (heller oben, dunkler unten).
"""
import math, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from meshkit import Bau, smooth, lerp, curve, noise1, TAU, export, leeren, tris

HIER = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HIER, "..", ".."))
OUT = os.path.join(ROOT, "assets", "models", "hund.glb")

SPIEGEL = np.diag([-1.0, 1.0, -1.0])      # dreht ein Teil um 180 Grad um y (Rig: neck, tail, legs)
DREH = np.eye(3)


def lok(pivot, M=DREH):
    """Weltpunkt -> lokale Achse des Teils mit diesem Gelenk."""
    P = np.array(pivot, float)
    return lambda p: (np.asarray(p, float) - P) @ M.T


# ================================================================ Scheitelfarben

def klemme(x):
    return max(0.0, min(1.10, x))


def fell(hell=1.0, seed=0.0, oben=0.20):
    """Fellfarbe: fleckig, Rücken etwas heller, Bauch und Beine dunkler."""
    def t(p):
        x, y, z = float(p[0]), float(p[1]), float(p[2])
        n = noise1(z * 13.0 + x * 7.0 + seed, 3.7) * 0.6 + noise1(y * 17.0 + z * 5.0 + seed * 2.0, 9.1) * 0.4
        h = 0.80 + 0.15 * n
        r = smooth(0.52, 0.92, y)
        return klemme(hell * h * ((1.0 - oben) + 2.0 * oben * r))
    return t


def asche(p):
    """Mähne: helle Aschengardine, an den Wurzeln dunkler."""
    x, y, z = float(p[0]), float(p[1]), float(p[2])
    n = noise1(z * 16.0 + x * 9.0, 5.5) * 0.5 + 0.5
    h = 0.82 + 0.16 * noise1(z * 22.0 + x * 9.0, 2.2)
    return klemme(h * (0.62 + 0.26 * n))


def pfote(p):
    """Unterschenkel: oben Fell, nach unten fast schwarz."""
    y = float(p[1])
    return klemme(lerp(0.52, 1.0, smooth(0.10, 0.42, y)) * (0.86 + 0.12 * noise1(float(p[2]) * 20.0, 6.0)))


# ================================================================ Bausteine

def koerper_ringe(specs, n=16, cx=0.0, ridge=0.0, belly=0.20):
    """Ringe in der x/y-Ebene entlang z. specs: [(z, cy, w, h, bot), ...]"""
    rows = []
    for z, cy, w, h, bot in specs:
        row = []
        for k in range(n):
            a = k / n * TAU
            ca, sa = math.cos(a), math.sin(a)
            # unten schmaler (Brustkiel), oben leichter Grat
            xx = w * ca * (1.0 - belly * max(0.0, -sa) ** 1.6)
            yy = cy + h * sa * (1.0 if sa >= 0 else bot) + ridge * max(0.0, sa) ** 4
            row.append((cx + xx, yy, z))
        rows.append(row)
    return np.array(rows)


def ball(b, r, mat, pos, sc=(1, 1, 1), n=10, m=7, tint=1.0):
    b.ball(r, mat, n, m, tuple(pos), sc, tint=tint)


def zotte(b, wurzel, spitze, breit, dick, mat, tint=1.0, bogen=(0.0, 0.0, 0.0), n=8, power=0.78):
    """Flache Fellzotte: breit in x, dünn in der Sagittalebene, gebogen, läuft spitz aus."""
    w = np.array(wurzel, float)
    s = np.array(spitze, float)
    mitte = (w + s) * 0.5 + np.array(bogen, float)
    pfad = curve([w, mitte, s], 7)
    rad = lambda u: dick * (1.0 - u) ** power * (0.45 + 0.55 * math.sin(math.pi * min(1.0, 0.24 + u * 0.9)))
    b.tube(pfad, rad, n, mat, flat=breit / max(dick, 1e-6), tint=tint, ref=(1, 0, 0))


def locke(b, wurzel, spitze, hoch, dick, mat, tint=1.0, bogen=(0.0, 0.0, 0.0), n=6, power=0.78):
    """Seitenlocke: dünn in x, hoch in der Sagittalebene, liegt an der Flanke an."""
    w = np.array(wurzel, float)
    s = np.array(spitze, float)
    mitte = (w + s) * 0.5 + np.array(bogen, float)
    pfad = curve([w, mitte, s], 7)
    rad = lambda u: hoch * (1.0 - u) ** power * (0.45 + 0.55 * math.sin(math.pi * min(1.0, 0.24 + u * 0.9)))
    b.tube(pfad, rad, n, mat, flat=dick / max(hoch, 1e-6), tint=tint, ref=(1, 0, 0))


def kralle_drei(b, x, y, z, r, groesse=1.0):
    """Drei Zehen mit Krallen an einer Pfote. x = Mitte, y = Sohle, z = Zehenansatz."""
    tint = pfote((0, 0.09, 0))
    for dx, dz in ((-r, -0.010 * groesse), (0.0, 0.008 * groesse), (r, -0.010 * groesse)):
        ball(b, 0.023 * groesse, "leather_dark", (x + dx, y + 0.014 * groesse, z + dz), (1.0, 0.86, 1.25), 8, 6, tint=tint)
        p0 = np.array((x + dx, y + 0.018 * groesse, z + dz + 0.016 * groesse))
        p1 = p0 + np.array((dx * 0.10, -0.012 * groesse, 0.020 * groesse))
        p2 = p1 + np.array((dx * 0.08, -0.011 * groesse, 0.013 * groesse))
        b.tube(curve([p0, p1, p2], 5), lambda u: (0.0100 * (1.0 - u ** 1.2) + 0.0012) * groesse, 5, "bone", tint=lambda p: 0.95)


# ================================================================ Rumpf

TORSO = [
    (-0.430, 0.725, 0.030, 0.030, 1.00),
    (-0.405, 0.725, 0.100, 0.090, 0.95),
    (-0.345, 0.730, 0.162, 0.132, 0.88),
    (-0.285, 0.725, 0.186, 0.156, 0.87),
    (-0.235, 0.722, 0.192, 0.166, 0.86),
    (-0.130, 0.715, 0.176, 0.165, 0.82),
    (0.000, 0.705, 0.176, 0.172, 0.80),
    (0.120, 0.700, 0.194, 0.188, 0.88),
    (0.195, 0.710, 0.206, 0.192, 0.96),
    (0.250, 0.716, 0.200, 0.192, 1.00),
    (0.320, 0.730, 0.152, 0.165, 0.95),
    (0.380, 0.745, 0.085, 0.105, 0.90),
    (0.405, 0.750, 0.030, 0.035, 1.00),
]


def _ruecken(z):
    """Oberkante des Rumpfes bei z."""
    ys = [cy + h for zz, cy, w, h, bot in TORSO]
    zs = [zz for zz, cy, w, h, bot in TORSO]
    return float(np.interp(z, zs, ys))


def baue_body(b):
    tint = fell(1.0, 1.0, 0.20)
    b.loft(koerper_ringe(TORSO, 16, ridge=0.014, belly=0.24), "fur", tint=tint)
    for s in (1, -1):
        # Schulterblatt und Keule: sitzen fast ganz im Rumpf, nur leichte Muskeln
        ball(b, 0.075, "fur", (s * 0.155, 0.770, 0.240), (0.72, 1.05, 1.00), 10, 7, tint=fell(1.02, 2.0, 0.22))
        ball(b, 0.085, "fur", (s * 0.145, 0.730, -0.270), (0.72, 1.05, 1.05), 10, 7, tint=fell(1.02, 2.0, 0.22))
    # Rückenmähne: dichte, helle Aschezotten, flach nach hinten gekämmt, leicht wirr
    i = 0
    z = 0.345
    while z > -0.385:
        oben = _ruecken(z)
        L = 0.090 + 0.030 * math.sin(math.pi * min(1.0, i / 13.0))
        sx = 0.010 * (1 if i % 2 else -1)
        zotte(b, (sx * 0.4, oben - 0.030, z), (sx, oben + 0.028 + 0.012 * math.sin(i * 1.7), z - L), 0.048, 0.017, "fur_white",
              tint=asche, bogen=(sx * 0.5, 0.020, 0.0), n=8)
        z -= 0.045
        i += 1


# ================================================================ Hals

def baue_neck(b):
    pfad = curve([(0.0, 0.735, 0.225), (0.0, 0.795, 0.355), (0.0, 0.858, 0.445), (0.0, 0.900, 0.545)], 10)
    rad = lambda u: 0.152 - 0.060 * u + 0.010 * math.sin(math.pi * u)
    b.tube(pfad, rad, 14, "fur", flat=0.96, tint=fell(0.98, 8.0, 0.16), ref=(1, 0, 0))
    # Nackenmähne: sitzt auf der Oberseite des Halses
    for i, (y, z, L, br) in enumerate(((0.922, 0.335, 0.095, 0.054), (0.948, 0.385, 0.095, 0.054), (0.968, 0.435, 0.090, 0.052),
                                       (0.986, 0.478, 0.085, 0.050), (1.000, 0.515, 0.075, 0.046))):
        zotte(b, (0.0, y - 0.020, z), (0.0, y + 0.028, z - L), br, 0.016, "fur_white", tint=asche, bogen=(0.0, 0.022, 0.0), n=8)
    for s in (1, -1):
        locke(b, (s * 0.128, 0.895, 0.335), (s * 0.146, 0.860, 0.255), 0.034, 0.013, "fur", tint=fell(0.92, 11.0, 0.16), bogen=(s * 0.008, 0.006, 0.0), n=6)
        locke(b, (s * 0.118, 0.845, 0.295), (s * 0.140, 0.790, 0.220), 0.034, 0.013, "fur", tint=fell(0.90, 12.0, 0.10), bogen=(s * 0.008, 0.006, 0.0), n=6)
    # Kehlzotte vorn am Hals
    zotte(b, (0.0, 0.700, 0.372), (0.0, 0.580, 0.330), 0.064, 0.024, "fur", tint=fell(0.86, 13.0, 0.08), bogen=(0.0, -0.01, 0.045))


# ================================================================ Kopf

MAUL = [
    (0.565, 0.934, 0.064, 0.056, 0.92),
    (0.625, 0.924, 0.052, 0.045, 0.95),
    (0.680, 0.917, 0.041, 0.036, 1.00),
    (0.712, 0.914, 0.034, 0.029, 1.00),
    (0.726, 0.914, 0.018, 0.015, 1.00),
]


def baue_head(b):
    # Schädel
    ball(b, 0.092, "fur", (0.0, 0.955, 0.545), (1.00, 0.90, 0.94), 14, 9, tint=fell(1.02, 21.0, 0.22))
    # Schnauze
    b.loft(koerper_ringe(MAUL, 12, belly=0.16), "fur", tint=fell(0.96, 23.0, 0.12))
    # Nasenrücken dunkel
    b.tube(curve([(0.0, 0.998, 0.590), (0.0, 0.978, 0.638), (0.0, 0.955, 0.690), (0.0, 0.941, 0.720)], 8),
           lambda u: 0.019 - 0.007 * u, 8, "leather_dark", flat=0.55, tint=lambda p: 0.9 + 0.1 * noise1(p[2] * 30, 2))
    # Nase
    ball(b, 0.023, "black", (0.0, 0.917, 0.728), (1.06, 0.82, 0.78), 8, 6)
    # Mundhöhle (dunkel, zwischen Ober- und Unterkiefer)
    b.tube(curve([(0.0, 0.886, 0.600), (0.0, 0.890, 0.660), (0.0, 0.893, 0.708)], 6), lambda u: 0.034 - 0.015 * u, 8, "black", flat=0.34)
    # Lefzen: dunkler Strich an der Mundlinie
    for s in (1, -1):
        b.tube(curve([(s * 0.055, 0.900, 0.590), (s * 0.046, 0.896, 0.645), (s * 0.034, 0.895, 0.700), (s * 0.015, 0.901, 0.725)], 8),
               lambda u: 0.010 * (1.0 - 0.45 * u), 6, "leather_dark", tint=0.72)
    # Augen: Glut in dunkler Fassung, schräg gestellt
    for s in (1, -1):
        ball(b, 0.024, "black", (s * 0.060, 0.964, 0.596), (0.85, 0.86, 1.25), 8, 6)
        ball(b, 0.016, "ember", (s * 0.067, 0.966, 0.601), (0.80, 0.70, 1.25), 8, 6)
        # zornige Braue darüber
        b.tube(curve([(s * 0.026, 0.994, 0.630), (s * 0.058, 0.996, 0.604), (s * 0.086, 0.984, 0.566)], 6),
               lambda u: 0.018 * (1.0 - 0.40 * u), 6, "fur", flat=0.85, tint=fell(0.84, 25.0, 0.2))
    # Ohren: große Wolfsohren, außen Fell, innen Leder
    for s in (1, -1):
        wurzel = np.array((s * 0.056, 1.002, 0.522))
        spitze = np.array((s * 0.084, 1.120, 0.476))
        p = curve([wurzel, (s * 0.067, 1.052, 0.512), (s * 0.078, 1.092, 0.494), spitze], 8)
        b.tube(p, lambda u: 0.047 * (1.0 - u) ** 0.62 + 0.004, 8, "fur", flat=0.38, tint=fell(0.90, 26.0 + s, 0.2), ref=(0, 1, 0))
        p2 = curve([wurzel + (s * 0.004, 0.010, 0.020), (s * 0.065, 1.050, 0.530), (s * 0.074, 1.082, 0.516)], 6)
        b.tube(p2, lambda u: 0.027 * (1.0 - u) ** 0.8 + 0.002, 6, "leather_dark", flat=0.32, tint=0.75, ref=(0, 1, 0))
    # Reißzähne oben
    for s in (1, -1):
        p0 = np.array((s * 0.033, 0.897, 0.660))
        b.tube(curve([p0, p0 + (s * 0.002, -0.016, 0.003), p0 + (s * 0.003, -0.032, 0.001)], 6),
               lambda u: 0.0090 * (1.0 - u ** 1.1) + 0.0012, 6, "bone", tint=lambda p: 0.95)
        for k in range(2):
            q = np.array((s * 0.029, 0.895, 0.684 + k * 0.011))
            b.tube([q, q + (s * 0.001, -0.012, 0.002)], lambda u: 0.0058 * (1.0 - u) + 0.001, 5, "bone", tint=lambda p: 0.9)
    # Schneidezähne oben
    for k in (-1, 0, 1):
        q = np.array((k * 0.012, 0.899, 0.713))
        b.tube([q, q + (0.0, -0.011, 0.002)], lambda u: 0.0050 * (1.0 - u) + 0.001, 5, "bone", tint=lambda p: 0.9)
    # Wangenlöckchen: liegen flach am Schädel an und laufen nach hinten aus
    for s in (1, -1):
        for k, (y, z, dy, dz, L) in enumerate(((0.958, 0.552, -0.036, -0.088, 0.088), (0.932, 0.558, -0.054, -0.090, 0.090),
                                                (0.906, 0.566, -0.070, -0.086, 0.084), (0.882, 0.574, -0.076, -0.072, 0.070))):
            locke(b, (s * 0.082, y, z), (s * 0.094, y + dy, z + dz), 0.026, 0.009, "fur", tint=fell(0.94, 28.0 + k, 0.12),
                  bogen=(s * 0.008, 0.0, 0.0), n=6)
    # Stirnzotte zwischen den Ohren
    zotte(b, (0.0, 1.028, 0.535), (0.0, 1.066, 0.464), 0.046, 0.018, "fur_white", tint=asche, bogen=(0.0, 0.018, 0.0), n=6)


JAW = [
    (0.498, 0.828, 0.060, 0.034, 1.00),
    (0.560, 0.828, 0.056, 0.036, 1.00),
    (0.620, 0.840, 0.045, 0.030, 1.00),
    (0.676, 0.849, 0.036, 0.026, 1.00),
    (0.710, 0.853, 0.025, 0.020, 1.00),
    (0.723, 0.853, 0.012, 0.010, 1.00),
]


def baue_jaw(b):
    tint = fell(0.82, 40.0, 0.05)
    b.loft(koerper_ringe(JAW, 12, belly=0.15), "fur", tint=tint)
    # Unterlippe dunkel
    b.tube(curve([(0.0, 0.876, 0.600), (0.0, 0.880, 0.662), (0.0, 0.882, 0.712)], 6), lambda u: 0.023 - 0.009 * u, 8, "leather_dark", flat=0.35, tint=0.80)
    # Reißzähne unten
    for s in (1, -1):
        p0 = np.array((s * 0.026, 0.876, 0.672))
        b.tube(curve([p0, p0 + (s * 0.002, 0.017, 0.003), p0 + (s * 0.003, 0.033, 0.000)], 6),
               lambda u: 0.0086 * (1.0 - u ** 1.1) + 0.0012, 6, "bone", tint=lambda p: 0.95)
        q = np.array((s * 0.029, 0.874, 0.640))
        b.tube([q, q + (s * 0.001, 0.014, 0.0)], lambda u: 0.0058 * (1.0 - u) + 0.001, 5, "bone", tint=lambda p: 0.9)
    for k in (-1, 0, 1):
        q = np.array((k * 0.011, 0.880, 0.710))
        b.tube([q, q + (0.0, 0.010, 0.002)], lambda u: 0.0048 * (1.0 - u) + 0.001, 5, "bone", tint=lambda p: 0.9)
    # Kinnzotte
    zotte(b, (0.0, 0.804, 0.560), (0.0, 0.744, 0.486), 0.046, 0.019, "fur", tint=fell(0.86, 41.0, 0.05), bogen=(0.0, 0.0, 0.025), n=6)


# ================================================================ Schweif

def baue_tail(b):
    p = curve([(0.0, 0.725, -0.355), (0.0, 0.765, -0.465), (0.0, 0.845, -0.575), (0.0, 0.925, -0.675), (0.0, 0.972, -0.752), (0.0, 0.955, -0.815)], 16)
    st = [0.0, 0.22, 0.48, 0.72, 0.88, 1.0]
    sr = [0.046, 0.060, 0.064, 0.054, 0.038, 0.020]
    rad = lambda u: float(np.interp(u, st, sr))
    b.tube(p, rad, 12, "fur", tint=fell(0.98, 50.0, 0.22), ref=(1, 0, 0))
    # helle Aschezotten auf dem Schweif, flach anliegend
    for i, (u, L, br) in enumerate(((0.16, 0.080, 0.046), (0.32, 0.088, 0.048), (0.48, 0.088, 0.046), (0.63, 0.084, 0.044), (0.78, 0.076, 0.040))):
        q = p[int(u * 15)]
        r = rad(u)
        zotte(b, (0.0, q[1] + r * 0.72, q[2]), (0.0, q[1] + r * 0.72 + L * 0.26, q[2] - L), br, 0.015, "fur_white", tint=asche,
              bogen=(0.0, L * 0.36, 0.0), n=6)
    # dunkle Unterwolle am Schweif
    for i, u in enumerate((0.24, 0.46, 0.68)):
        q = p[int(u * 15)]
        r = rad(u)
        zotte(b, (0.0, q[1] - r * 0.68, q[2]), (0.0, q[1] - r * 0.68 + 0.014, q[2] - 0.075), 0.042, 0.015, "fur", tint=fell(0.86, 51.0 + i, 0.1), n=6)
    # Endbuschel: spitzer Pinsel
    e = p[-1]
    for dx, dy, dz in ((0.0, 0.036, -0.070), (0.022, 0.020, -0.062), (-0.022, 0.020, -0.062), (0.014, -0.006, -0.058), (-0.014, -0.006, -0.058)):
        zotte(b, (e[0] + dx * 0.4, e[1] + dy * 0.4, e[2] + 0.020), (e[0] + dx * 1.5, e[1] + dy * 1.7, e[2] + dz), 0.034, 0.015,
              "fur" if dx else "fur_white", tint=asche if not dx else fell(0.94, 52.0, 0.2), bogen=(0.0, 0.018, 0.0), n=6)


# ================================================================ Beine
# Alle Beinteile sind um ihren Gelenkpunkt gezeichnet (0 = Gelenk), x = 0 ist die Mitte.
# Das Rig setzt sie bei +x und -x ein, ohne zu spiegeln; darum sind sie in x symmetrisch.

def baue_leg_up(b):
    """Vorderer Oberschenkel: oben schmal in den Rumpf hinein, in der Mitte die Schultermuskel."""
    tint = fell(1.0, 60.0, 0.14)
    p = curve([(0.0, 0.200, 0.022), (0.0, 0.140, 0.016), (0.0, 0.070, 0.010), (0.0, -0.020, 0.0), (0.0, -0.140, -0.030), (0.0, -0.260, -0.050)], 12)
    breite = np.interp([0.0, 0.16, 0.32, 0.50, 0.80, 1.0], [0.0, 0.16, 0.32, 0.50, 0.80, 1.0], [0.048, 0.080, 0.090, 0.082, 0.058, 0.045])
    rad = lambda u: float(np.interp(u, np.linspace(0.0, 1.0, len(breite)), breite))
    b.tube(p, rad, 12, "fur", flat=1.12, tint=tint, ref=(0, 0, 1))


def baue_leg_lo(b):
    """Vorderer Unterschenkel (Pfote, Zehen, Krallen). Ursprung im Ellbogen."""
    # Fellmanschette am Knie
    b.tube(curve([(0.0, 0.086, 0.014), (0.0, 0.032, 0.008), (0.0, -0.014, 0.006)], 6), lambda u: 0.058 - 0.013 * u, 12, "fur",
           tint=fell(0.96, 62.0, 0.08), ref=(0, 0, 1))
    # dunkler Lauf
    p = curve([(0.0, 0.012, 0.006), (0.0, -0.070, 0.010), (0.0, -0.170, 0.014), (0.0, -0.240, 0.018), (0.0, -0.258, 0.020)], 9)
    rad = lambda u: 0.046 - 0.012 * smooth(0.0, 0.55, u) + 0.006 * smooth(0.62, 1.0, u)
    b.tube(p, rad, 12, "leather_dark", flat=1.05, tint=pfote, ref=(0, 0, 1))
    # Pfote
    ball(b, 0.050, "leather_dark", (0.0, -0.256, 0.052), (1.28, 0.58, 1.48), 10, 7, tint=pfote)
    kralle_drei(b, 0.0, -0.276, 0.112, 0.033)


def baue_leg_rear_up(b):
    """Hinterer Oberschenkel: oben schmal in der Hüfte, in der Mitte die kräftige Keule."""
    tint = fell(1.0, 70.0, 0.16)
    p = curve([(0.0, 0.165, 0.022), (0.0, 0.110, 0.012), (0.0, 0.040, 0.0), (0.0, -0.050, -0.020), (0.0, -0.160, -0.045), (0.0, -0.260, -0.055)], 12)
    breite = np.interp([0.0, 0.15, 0.34, 0.52, 0.80, 1.0], [0.0, 0.15, 0.34, 0.52, 0.80, 1.0], [0.048, 0.082, 0.096, 0.090, 0.062, 0.044])
    rad = lambda u: float(np.interp(u, np.linspace(0.0, 1.0, len(breite)), breite))
    b.tube(p, rad, 12, "fur", flat=1.20, tint=tint, ref=(0, 0, 1))


def baue_leg_rear_lo(b):
    """Hinterer Unterschenkel mit Sprunggelenk (Hacke), Pfote und Krallen."""
    b.tube(curve([(0.0, 0.094, 0.008), (0.0, 0.036, 0.0), (0.0, -0.008, -0.008)], 6), lambda u: 0.060 - 0.013 * u, 12, "fur",
           tint=fell(0.96, 72.0, 0.08), ref=(0, 0, 0.02))
    p = curve([(0.0, 0.014, -0.004), (0.0, -0.050, -0.034), (0.0, -0.125, -0.012), (0.0, -0.215, 0.024), (0.0, -0.272, 0.040)], 9)
    rad = lambda u: 0.047 - 0.016 * smooth(0.0, 0.55, u) + 0.006 * smooth(0.65, 1.0, u)
    b.tube(p, rad, 12, "leather_dark", flat=1.10, tint=pfote, ref=(0, 0, 1))
    # Hacke (Sprunggelenk)
    ball(b, 0.032, "leather_dark", (0.0, -0.043, -0.048), (0.85, 1.12, 1.18), 8, 6, tint=pfote)
    # Pfote
    ball(b, 0.050, "leather_dark", (0.0, -0.272, 0.045), (1.26, 0.58, 1.46), 10, 7, tint=pfote)
    kralle_drei(b, 0.0, -0.292, 0.105, 0.033)


# ================================================================ Zusammenbau

GELENKE = []


def teil(name, baue, pivot, M=DREH, zeichnen=None, sharp=42.0, ao=0.75):
    """zeichnen: Punkt, um den die Form gezeichnet ist. Standard = Gelenk (Weltkoordinaten)."""
    b = Bau()
    with b.at(lok(pivot if zeichnen is None else zeichnen, M)):
        baue(b)
    ob = b.object(name, sharp=sharp, uv=3.0, ao=ao, ao_dist=0.07)
    print("%-18s %6d Dreiecke" % (name, tris(ob)))
    GELENKE.append((ob, pivot, M))
    return ob


def main():
    leeren()
    teile = [
        teil("dog_body", baue_body, (0.0, 0.66, 0.0)),
        teil("dog_neck", baue_neck, (0.0, 0.74, 0.34), SPIEGEL),
        teil("dog_head", baue_head, (0.0, 0.86, 0.58), SPIEGEL),
        teil("dog_jaw", baue_jaw, (0.0, 0.83, 0.50), SPIEGEL),
        teil("dog_tail", baue_tail, (0.0, 0.71, -0.38), SPIEGEL),
        teil("dog_leg_up", baue_leg_up, (0.14, 0.62, 0.24), SPIEGEL, (0.0, 0.0, 0.0)),
        teil("dog_leg_lo", baue_leg_lo, (0.14, 0.36, 0.19), SPIEGEL, (0.0, 0.0, 0.0)),
        teil("dog_leg_rear_up", baue_leg_rear_up, (0.13, 0.64, -0.28), SPIEGEL, (0.0, 0.0, 0.0)),
        teil("dog_leg_rear_lo", baue_leg_rear_lo, (0.13, 0.38, -0.33), SPIEGEL, (0.0, 0.0, 0.0)),
    ]
    print("gesamt", sum(tris(o) for o in teile), "Dreiecke")
    export(OUT)
    print("->", OUT, os.path.getsize(OUT) // 1024, "KB")


if __name__ == "__main__":
    main()
    vorschau = os.environ.get("HUND_VORSCHAU")
    if vorschau:
        import bpy
        from mathutils import Vector
        # Teile in die Ruhestellung des Rigs setzen (Godot-Pivot -> Blender)
        def setze(ob, pivot, M):
            ob.location = (pivot[0], -pivot[2], pivot[1])
            ob.rotation_euler = (0.0, 0.0, math.pi if M is SPIEGEL else 0.0)
        for ob, pivot, M in GELENKE:
            setze(ob, pivot, M)
        # Beine je Seite als Kopien des je einen Netzes
        for name, pivot in (("dog_leg_up", (-0.14, 0.62, 0.24)), ("dog_leg_lo", (-0.14, 0.36, 0.19)),
                            ("dog_leg_rear_up", (-0.13, 0.64, -0.28)), ("dog_leg_rear_lo", (-0.13, 0.38, -0.33))):
            q = bpy.data.objects[name].copy()
            q.data = bpy.data.objects[name].data
            bpy.context.scene.collection.objects.link(q)
            setze(q, pivot, SPIEGEL)
        farben = {
            "fur": ((0.30, 0.22, 0.16), 0.0, 1.0), "fur_white": ((0.72, 0.80, 0.86), 0.0, 0.9),
            "leather_dark": ((0.15, 0.11, 0.09), 0.0, 0.65), "bone": ((0.78, 0.72, 0.60), 0.0, 0.7),
            "black": ((0.008, 0.008, 0.008), 0.0, 1.0),
        }
        for mat in bpy.data.materials:
            mat.use_nodes = True
            nt = mat.node_tree
            p = nt.nodes["Principled BSDF"]
            if mat.name == "ember":
                col = (1.0, 0.36, 0.05)
                p.inputs["Base Color"].default_value = (*col, 1.0)
                p.inputs["Emission Color"].default_value = (*col, 1.0)
                p.inputs["Emission Strength"].default_value = 4.0
                continue
            if mat.name not in farben:
                continue
            col, metal, rough = farben[mat.name]
            p.inputs["Metallic"].default_value = metal
            p.inputs["Roughness"].default_value = rough
            attr = nt.nodes.new("ShaderNodeAttribute")
            attr.attribute_name = "Color"
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs[0].default_value = 1.0
            mix.inputs[6].default_value = (*col, 1.0)
            nt.links.new(attr.outputs["Color"], mix.inputs[7])
            nt.links.new(mix.outputs[2], p.inputs["Base Color"])
        sc = bpy.context.scene
        sc.render.engine = "BLENDER_EEVEE"
        sc.render.resolution_x, sc.render.resolution_y = 900, 650
        world = bpy.data.worlds.new("w")
        world.use_nodes = True
        world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.055, 0.07, 1.0)
        sc.world = world

        def licht(name, ort, energie, col, groesse, ziel=(0, 0, 0.6)):
            d = bpy.data.lights.new(name, "AREA")
            d.energy, d.color, d.size = energie, col, groesse
            o = bpy.data.objects.new(name, d)
            sc.collection.objects.link(o)
            o.location = ort
            o.rotation_euler = (Vector(ziel) - Vector(ort)).to_track_quat("-Z", "Y").to_euler()
        # Blender-Achsen: vorn ist -y, oben +z
        licht("key", (2.2, -2.6, 2.6), 95, (1.0, 0.8, 0.6), 2.0)
        licht("fill", (-2.4, -2.0, 1.6), 40, (0.55, 0.68, 1.0), 2.4)
        licht("kante", (-1.0, 2.2, 2.4), 75, (0.6, 0.72, 1.0), 2.0)
        cam_d = bpy.data.cameras.new("cam")
        cam_d.lens = 52
        cam = bpy.data.objects.new("cam", cam_d)
        sc.collection.objects.link(cam)
        sc.camera = cam
        ziel = Vector((0, 0, 0.62))
        for n, pos in enumerate([(3.2, -0.9, 1.0), (2.3, -2.4, 1.45), (-2.4, -2.3, 1.4), (0.25, -3.0, 1.25), (1.7, -1.3, 1.9)]):
            cam.location = pos
            cam.rotation_euler = (Vector(ziel if n < 4 else (0, -0.15, 0.85)) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
            sc.render.filepath = vorschau if n == 0 else vorschau.replace(".png", "_%d.png" % (n + 1))
            bpy.ops.render.render(write_still=True)
            print("Vorschau", sc.render.filepath)
