#!/usr/bin/env python3
"""Fackelhalter (Feuerschale, im Spiel `w.brazier`) und Wandfackel (`w.torch`) -> assets/models/fackelhalter.glb

Aufruf ohne Fenster:  <Blender> -b --python tools/blender/fackelhalter.py
Mit Vorschau:         FACKEL_VORSCHAU=/tmp/fackel.png <Blender> -b --python tools/blender/fackelhalter.py
Achsen: y nach oben, Ursprung am Boden in der Mitte, +z ist "vorne" (wie Godot).
Die Wandfackel hat den Ursprung an der Flamme (wie `w.torch(pos)`), der Schaft haengt nach unten.
Materialnamen vergibt das Spiel in Lib.named(): iron, bronze, stone_dark, char, ember, ember_dim.
Die Scheitelfarben sind neutral (1,1,1), damit die Materialfarben des Spiels voll durchkommen.
"""
import math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from netz import Netz, v, norm, export

HIER = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(os.path.join(HIER, "..", "..", "assets", "models", "fackelhalter.glb"))
TAU = math.tau
W = (1.0, 1.0, 1.0)


# ================================================================ Bausteine
def lathe(m, prof, mat, sides=16, us=1.0, vs=1.0):
    """Profil [(r, y), ...] von unten nach oben um die Hochachse drehen. Geschlossene Ringe, glatte Normalen."""
    rings, L = [], 0.0
    for i, (r, y) in enumerate(prof):
        if i:
            L += math.hypot(r - prof[i - 1][0], y - prof[i - 1][1])
        ring = []
        for k in range(sides + 1):
            a = k * TAU / sides
            p = v(r * math.sin(a), y, r * math.cos(a))
            ring.append((m.vert(p, None, W), k / sides * us * 2.0, L * vs))
        rings.append(ring)
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(sides):
            q = (a[k][0], a[k + 1][0], b[k + 1][0], b[k][0])
            uv = [(a[k][1], a[k][2]), (a[k + 1][1], a[k + 1][2]), (b[k + 1][1], b[k + 1][2]), (b[k][1], b[k][2])]
            m.face(q, uv, mat)


def torus(m, R, y, r, mat, sides=8, seg=24):
    """Wulst um die Hochachse."""
    rings = []
    for i in range(seg + 1):
        a = i * TAU / seg
        ca, sa = math.cos(a), math.sin(a)
        ring = []
        for j in range(sides + 1):
            b = j * TAU / sides
            rr = R + r * math.cos(b)
            n = norm(v(math.cos(b) * sa, math.sin(b), math.cos(b) * ca))
            ring.append(m.vert(v(rr * sa, y + r * math.sin(b), rr * ca), n, W))
        rings.append(ring)
    for i in range(seg):
        a, b = rings[i], rings[i + 1]
        for j in range(sides):
            m.face((a[j], b[j], b[j + 1], a[j + 1]),
                   [(i / seg * 6.0, j / sides), ((i + 1) / seg * 6.0, j / sides), ((i + 1) / seg * 6.0, (j + 1) / sides), (i / seg * 6.0, (j + 1) / sides)], mat)


def zahn(m, a, R, y, b, t, h, lean, mat):
    """Kronenzahn: Grundflaeche b (tangential) x t (radial) auf dem Ring, Spitze h hoch, lean nach aussen."""
    rad, tan = v(math.sin(a), 0, math.cos(a)), v(math.cos(a), 0, -math.sin(a))
    base = rad * R + v(0, y, 0)
    corners = [base - tan * b / 2 - rad * t / 2, base + tan * b / 2 - rad * t / 2, base + tan * b / 2 + rad * t / 2, base - tan * b / 2 + rad * t / 2]
    ids = [m.vert(c, None, W) for c in corners]
    it = m.vert(base + rad * lean + v(0, h, 0), None, W)
    for k in range(4):
        m.face((ids[(k + 1) % 4], ids[k], it), [(0.4, 0.4), (0.6, 0.4), (0.5, 0.6)], mat)


def glutflecken(m, liste):
    """Glimmende Brocken: (x, y, z, r, Mat)."""
    for i, (x, y, z, r, mat) in enumerate(liste):
        m.blob(v(x, y, z), (r, r * 0.6, r * 0.85), mat, res=2, amp=0.35, freq=1.0, col=lambda d: W, facet=True, seed=11.0 + i)


# ================================================================ Fackelhalter (Feuerschale, steht am Boden)
def baue_fackelhalter():
    m = Netz("fackelhalter")
    # Achteckige Steinplatte mit abgeschraegter Kante
    lathe(m, [(0.02, 0.0), (0.47, 0.0), (0.50, 0.03), (0.50, 0.09), (0.45, 0.14), (0.02, 0.14)], "stone_dark", sides=8)
    # Eiserner Kragen darueber
    lathe(m, [(0.02, 0.12), (0.39, 0.12), (0.42, 0.15), (0.42, 0.21), (0.37, 0.27), (0.30, 0.30), (0.02, 0.30)], "iron", sides=16)
    # Zierwulst auf dem Kragen
    torus(m, 0.385, 0.165, 0.028, "bronze", sides=8, seg=24)
    # Schaft mit Knäufen
    lathe(m, [(0.02, 0.28), (0.29, 0.28), (0.29, 0.32), (0.20, 0.35), (0.17, 0.40), (0.22, 0.43), (0.245, 0.46), (0.245, 0.49),
              (0.22, 0.52), (0.165, 0.55), (0.15, 0.60), (0.20, 0.63), (0.25, 0.66), (0.26, 0.69), (0.22, 0.72), (0.02, 0.72)], "iron", sides=14)
    # Vier Rippen, die den Schaft zum Schalenboden hin abstuetzen
    for i in range(4):
        a = i * TAU / 4 + TAU / 8
        rad = v(math.sin(a), 0, math.cos(a))
        pts = [(0.34, 0.20), (0.41, 0.27), (0.45, 0.37), (0.44, 0.48), (0.39, 0.59), (0.32, 0.68), (0.24, 0.73)]
        rads = [0.062, 0.060, 0.054, 0.050, 0.046, 0.042, 0.038]
        m.tube([rad * r + v(0, y, 0) for r, y in pts], rads, "iron", sides=6, vs=1.2, us=1.0, col=lambda t: W)
    # Schale: aussen eng am Fuss, weit am Rand; innen bis zum Glutbett
    lathe(m, [(0.02, 0.70), (0.22, 0.70), (0.30, 0.73), (0.42, 0.80), (0.51, 0.90), (0.565, 0.99), (0.585, 1.05), (0.575, 1.09),
              (0.54, 1.105), (0.51, 1.08), (0.47, 1.00), (0.39, 0.92), (0.30, 0.86), (0.20, 0.83), (0.02, 0.82)], "iron", sides=18)
    # Rolliger Rand und Zierring
    torus(m, 0.555, 1.095, 0.036, "bronze", sides=8, seg=28)
    torus(m, 0.40, 0.795, 0.026, "iron", sides=6, seg=24)
    # Krone: acht Zähne auf dem Rand, vier hohe, vier niedrige dazwischen (die "Aschenkrone")
    for i in range(8):
        a = i * TAU / 8
        if i % 2 == 0:
            zahn(m, a, 0.555, 1.105, 0.200, 0.070, 0.230, 0.055, "bronze")
        else:
            zahn(m, a, 0.555, 1.105, 0.150, 0.060, 0.130, 0.035, "bronze")
    # Glutbett: verkohlte Scheite, Asche, glimmende Brocken
    m.blob(v(0, 0.965, 0), (0.435, 0.10, 0.435), "char", res=4, amp=0.32, freq=1.6, col=lambda d: W, facet=True, seed=1.0)
    for i in range(7):
        a = i * TAU / 7 + 0.4
        r = 0.24 + 0.05 * (i % 2)
        m.blob(v(math.sin(a) * r, 0.975 + 0.02 * (i % 3), math.cos(a) * r), (0.17, 0.085, 0.15), "char", res=3, amp=0.38, freq=2.2,
               col=lambda d: W, facet=True, seed=3.0 + i)
    glutflecken(m, [(0.00, 0.995, 0.03, 0.085, "ember_dim"), (0.17, 1.01, 0.10, 0.065, "ember"), (-0.19, 0.995, 0.07, 0.070, "ember"),
                    (0.05, 1.0, -0.21, 0.075, "ember_dim"), (-0.10, 0.99, -0.16, 0.055, "ember"), (0.25, 0.975, -0.12, 0.050, "ember"),
                    (-0.26, 0.975, -0.05, 0.045, "ember_dim")])
    return m


# ================================================================ Wandfackel (Ursprung an der Flamme, Schaft haengt nach unten)
def baue_fackel():
    m = Netz("fackel")
    # Feuerkorb: kleine Schale, oben offen, Glut darin
    lathe(m, [(0.008, -0.265), (0.045, -0.265), (0.06, -0.235), (0.115, -0.12), (0.148, -0.06), (0.158, -0.032), (0.150, -0.008),
              (0.122, -0.022), (0.104, -0.062), (0.07, -0.10), (0.008, -0.105)], "iron", sides=12)
    # Bronzerand
    torus(m, 0.150, -0.030, 0.020, "bronze", sides=6, seg=18)
    # Vier Bronzezähne um die Flamme (kleine Schwester der Schalenkrone)
    for i in range(4):
        a = i * TAU / 4 + TAU / 8
        zahn(m, a, 0.150, -0.028, 0.075, 0.030, 0.095, 0.030, "bronze")
    # Schaft mit Knopf, Zierring und Spitze nach unten
    lathe(m, [(0.006, -1.02), (0.020, -0.995), (0.034, -0.94), (0.028, -0.90), (0.028, -0.69), (0.050, -0.66), (0.050, -0.625),
              (0.030, -0.595), (0.028, -0.45), (0.054, -0.42), (0.054, -0.385), (0.030, -0.355), (0.034, -0.315), (0.052, -0.285),
              (0.052, -0.245), (0.008, -0.245)], "iron", sides=10)
    torus(m, 0.031, -0.76, 0.014, "bronze", sides=6, seg=14)
    # Glut im Korb
    m.blob(v(0, -0.078, 0), (0.125, 0.035, 0.125), "char", res=3, amp=0.32, freq=1.8, col=lambda d: W, facet=True, seed=1.0)
    glutflecken(m, [(0.03, -0.058, 0.02, 0.038, "ember"), (-0.05, -0.06, 0.03, 0.030, "ember_dim"), (0.00, -0.058, -0.055, 0.032, "ember"),
                    (0.075, -0.065, -0.03, 0.026, "ember_dim"), (-0.07, -0.062, -0.04, 0.028, "ember")])
    return m


# ================================================================ Export
export([baue_fackelhalter(), baue_fackel()], OUT)

# ================================================================ Vorschau (nur mit FACKEL_VORSCHAU)
vorschau = os.environ.get("FACKEL_VORSCHAU")
if vorschau:
    import bpy
    from mathutils import Vector
    farben = {"iron": ((0.22, 0.20, 0.19), 0.75, 0.55), "bronze": ((0.66, 0.46, 0.27), 0.9, 0.45), "stone_dark": ((0.42, 0.42, 0.45), 0.0, 0.9),
              "char": ((0.10, 0.085, 0.08), 0.45, 0.6), "ember": ((1.0, 0.36, 0.05), 0.0, 0.5), "ember_dim": ((0.5, 0.13, 0.03), 0.0, 0.5)}
    for mat in bpy.data.materials:
        if mat.name not in farben:
            continue
        col, metal, rough = farben[mat.name]
        mat.use_nodes = True
        p = mat.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = (*col, 1.0)
        p.inputs["Metallic"].default_value = metal
        p.inputs["Roughness"].default_value = rough
        if mat.name.startswith("ember"):
            p.inputs["Emission Color"].default_value = (*col, 1.0)
            p.inputs["Emission Strength"].default_value = 3.0
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE_NEXT"
    sc.render.resolution_x, sc.render.resolution_y = 1100, 1000
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.05, 0.06, 1.0)
    sc.world = world
    # Wandfackel neben die Schale stellen (Blender: x, -z, y; Flamme bei y = 0)
    bpy.data.objects["fackel"].location = (1.25, 0.1, 1.02)

    def licht(name, art, loc, energy, col, size=1.0, rot=None):
        d = bpy.data.lights.new(name, art)
        d.energy = energy
        d.color = col
        if art == "AREA":
            d.size = size
        o = bpy.data.objects.new(name, d)
        sc.collection.objects.link(o)
        o.location = loc
        if rot:
            o.rotation_euler = rot
        return o
    licht("key", "AREA", (2.2, 2.6, 2.4), 260, (1.0, 0.72, 0.45), 2.0, (math.radians(52), 0, math.radians(135)))
    licht("fill", "AREA", (-2.6, 1.6, 1.6), 110, (0.55, 0.65, 1.0), 3.0, (math.radians(70), 0, math.radians(-125)))
    for x in (0.0, 1.25):
        punkt = bpy.data.lights.new("glut", "POINT")
        punkt.energy = 50
        punkt.color = (1.0, 0.45, 0.1)
        po = bpy.data.objects.new("glut", punkt)
        sc.collection.objects.link(po)
        po.location = (x, -0.05, 1.35 if x == 0 else 1.05)
    cam_d = bpy.data.cameras.new("cam")
    cam_d.lens = 50
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    ziel = Vector((0.55, 0.0, 0.72))
    for n, pos in enumerate([(2.9, -4.3, 1.85), (-3.2, -3.1, 1.25)]):
        cam.location = pos
        cam.rotation_euler = (ziel - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = vorschau if n == 0 else vorschau.replace(".png", "_2.png")
        bpy.ops.render.render(write_still=True)
        print("Vorschau", sc.render.filepath)
