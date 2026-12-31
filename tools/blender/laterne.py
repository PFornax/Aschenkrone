#!/usr/bin/env python3
"""Strassenlaterne (`lantern`, im Spiel w.lantern()) -> assets/models/laterne.glb

Ersetzt das alte Laternen-Modell aus props.glb: das hatte einen sehr duennen
Eisenstab und der Laternenkopf schwebte mit Abstand darueber.
Neu: achteckiger Steinsockel, kraeftiger Eisenschaft mit Ringen, Kopfplatte,
Laternenkasten mit Eckpfosten und Rahmen, Dach mit Ueberstand, Knopf und
schraege Streben, die den Kasten am Schaft halten.

Aufruf ohne Fenster:  /opt/homebrew/bin/blender -b --python tools/blender/laterne.py
Mit Vorschau:         LATERNE_VORSCHAU=/tmp/laterne.png /opt/homebrew/bin/blender -b --python tools/blender/laterne.py
Achsen: y nach oben, Ursprung am Boden in der Mitte (wie Godot).
Materialnamen vergibt das Spiel in Lib.named(): stone_dark, iron, bronze, glass.
Die Eckfarben sind neutral (1,1,1), damit die Materialfarben des Spiels voll durchkommen.
"""
import math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from netz import Netz, v, norm, export

HIER = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(os.path.join(HIER, "..", "..", "assets", "models", "laterne.glb"))
TAU = math.tau
W = (1.0, 1.0, 1.0)


# ================================================================ Bausteine
def lathe(m, prof, mat, sides=16, phase=0.0, us=2.0, vs=1.0, facet=False):
    """Profil [(r, y), ...] von unten nach oben um die Hochachse drehen.

    facet: jede Flaeche bekommt eigene Normalen (harte Kanten, fuer Dacher).
    """
    def P(r, y, k):
        a = phase + k * TAU / sides
        return v(r * math.sin(a), y, r * math.cos(a))

    if facet:
        for i in range(len(prof) - 1):
            (r0, y0), (r1, y1) = prof[i], prof[i + 1]
            for k in range(sides):
                pts = [P(r0, y0, k), P(r0, y0, k + 1), P(r1, y1, k + 1), P(r1, y1, k)]
                if r0 < 1e-6:
                    pts = [P(r0, y0, k), P(r1, y1, k + 1), P(r1, y1, k)]
                if r1 < 1e-6:
                    pts = [P(r0, y0, k), P(r0, y0, k + 1), P(r1, y1, k)]
                n = norm(np_cross(pts[1] - pts[0], pts[-1] - pts[0]))
                ids = [m.vert(p, n, W) for p in pts]
                m.face(ids, [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)][:len(pts)], mat)
        return
    rings, L = [], 0.0
    for i, (r, y) in enumerate(prof):
        if i:
            L += math.hypot(r - prof[i - 1][0], y - prof[i - 1][1])
        ring = []
        for k in range(sides + 1):
            ring.append((m.vert(P(r, y, k), None, W), k / sides * us, L * vs))
        rings.append(ring)
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(sides):
            q = (a[k][0], a[k + 1][0], b[k + 1][0], b[k][0])
            uv = [(a[k][1], a[k][2]), (a[k + 1][1], a[k + 1][2]), (b[k + 1][1], b[k + 1][2]), (b[k][1], b[k][2])]
            m.face(q, uv, mat)


def np_cross(a, b):
    return v(a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def torus(m, R, y, r, mat, sides=8, seg=20):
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


# ================================================================ Laterne
def baue_laterne():
    m = Netz("lantern")
    # Achteckiger Steinsockel, zwei Stufen
    lathe(m, [(0.02, 0.0), (0.33, 0.0), (0.33, 0.09), (0.30, 0.13), (0.30, 0.21), (0.24, 0.25),
              (0.22, 0.25), (0.22, 0.30), (0.02, 0.30)], "stone_dark", sides=8, phase=TAU / 16)
    # Eiserner Fuss und kraeftiger Schaft mit Knauf
    lathe(m, [(0.02, 0.28), (0.17, 0.28), (0.17, 0.34), (0.14, 0.39), (0.115, 0.45), (0.095, 0.50), (0.080, 0.58),
              (0.080, 1.30), (0.105, 1.34), (0.105, 1.42), (0.080, 1.46),
              (0.080, 2.30), (0.092, 2.34), (0.092, 2.40), (0.080, 2.44),
              (0.080, 2.50), (0.13, 2.54), (0.15, 2.57), (0.15, 2.61), (0.02, 2.61)], "iron", sides=12)
    # Bronzene Zierringe
    torus(m, 0.172, 0.31, 0.020, "bronze", sides=8, seg=20)
    torus(m, 0.083, 1.62, 0.018, "bronze", sides=6, seg=16)
    torus(m, 0.108, 1.38, 0.020, "bronze", sides=6, seg=20)
    torus(m, 0.150, 2.60, 0.018, "bronze", sides=8, seg=20)
    # Kopfplatte, auf der der Laternenkasten steht
    m.box(v(0, 2.64, 0), (0.42, 0.05, 0.42), "iron", uv=1.0, col=W)
    m.box(v(0, 2.675, 0), (0.36, 0.03, 0.36), "iron", uv=1.0, col=W)
    # Glaskasten (leuchtet im Spiel)
    m.box(v(0, 2.90, 0), (0.29, 0.44, 0.29), "glass", uv=1.0, col=W)
    # Vier Eckpfosten und Rahmen oben/unten
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box(v(0.155 * sx, 2.90, 0.155 * sz), (0.055, 0.50, 0.055), "iron", uv=1.0, col=W)
    for y in (2.70, 3.10):
        for s in (-1, 1):
            m.box(v(0, y, 0.155 * s), (0.365, 0.05, 0.05), "iron", uv=1.0, col=W)
            m.box(v(0.155 * s, y, 0), (0.05, 0.05, 0.365), "iron", uv=1.0, col=W)
    # Vier schraege Streben vom Schaft zur Kopfplatte
    for i in range(4):
        a = TAU / 8 + i * TAU / 4
        d = v(math.sin(a), 0, math.cos(a))
        pts = [d * 0.085 + v(0, 2.30, 0), d * 0.15 + v(0, 2.45, 0), d * 0.215 + v(0, 2.62, 0)]
        m.tube(pts, [0.024, 0.021, 0.019], "iron", sides=6, us=1.0, vs=2.0, col=lambda t: W)
    # Dach mit Ueberstand, harte Kanten
    lathe(m, [(0.372, 3.085), (0.372, 3.11), (0.39, 3.135), (0.365, 3.175), (0.30, 3.24), (0.16, 3.375), (0.06, 3.45), (0.02, 3.46)],
          "iron", sides=4, phase=TAU / 8, facet=True)
    # Dachunterseite
    lathe(m, [(0.02, 3.085), (0.372, 3.085)], "iron", sides=4, phase=TAU / 8, facet=True)
    # Knopf auf dem Dach
    lathe(m, [(0.02, 3.44), (0.062, 3.46), (0.072, 3.51), (0.056, 3.56), (0.036, 3.60), (0.052, 3.63), (0.052, 3.67),
              (0.030, 3.71), (0.006, 3.74), (0.02, 3.74)], "iron", sides=10)
    torus(m, 0.068, 3.47, 0.016, "bronze", sides=6, seg=14)
    return m


# ================================================================ Export
export([baue_laterne()], OUT)

# ================================================================ Vorschau (nur mit LATERNE_VORSCHAU)
vorschau = os.environ.get("LATERNE_VORSCHAU")
if vorschau:
    import bpy
    from mathutils import Vector
    farben = {"iron": ((0.22, 0.20, 0.19), 0.75, 0.55), "bronze": ((0.66, 0.46, 0.27), 0.9, 0.45),
              "stone_dark": ((0.42, 0.42, 0.45), 0.0, 0.9), "glass": ((1.0, 0.62, 0.22), 0.0, 0.5)}
    for mat in bpy.data.materials:
        if mat.name not in farben:
            continue
        col, metal, rough = farben[mat.name]
        mat.use_nodes = True
        p = mat.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = (*col, 1.0)
        p.inputs["Metallic"].default_value = metal
        p.inputs["Roughness"].default_value = rough
        if mat.name == "glass":
            p.inputs["Emission Color"].default_value = (*col, 1.0)
            p.inputs["Emission Strength"].default_value = 3.0
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 800, 1200
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.32, 0.36, 0.42, 1.0)
    sc.world = world

    def licht(name, art, loc, energy, col, size=1.0):
        d = bpy.data.lights.new(name, art)
        d.energy = energy
        d.color = col
        if art == "AREA":
            d.size = size
        o = bpy.data.objects.new(name, d)
        sc.collection.objects.link(o)
        o.location = loc
        o.rotation_euler = (Vector((0, 0, 1.6)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        return o
    licht("key", "AREA", (3.0, -4.0, 4.0), 700, (1.0, 0.78, 0.55), 2.5)
    licht("fill", "AREA", (-3.2, -2.0, 2.0), 250, (0.55, 0.65, 1.0), 3.0)
    punkt = bpy.data.lights.new("glut", "POINT")
    punkt.energy = 30
    punkt.color = (1.0, 0.5, 0.15)
    po = bpy.data.objects.new("glut", punkt)
    sc.collection.objects.link(po)
    po.location = (0.5, 0.45, 2.9)   # Blender: x, -z, y
    cam_d = bpy.data.cameras.new("cam")
    cam_d.lens = 40
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    ziel = Vector((0.0, 0.0, 1.85))
    for n, pos in enumerate([(2.2, -5.2, 2.6), (4.6, -2.6, 2.0)]):
        cam.location = pos
        cam.rotation_euler = (ziel - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = vorschau if n == 0 else vorschau.replace(".png", "_2.png")
        bpy.ops.render.render(write_still=True)
        print("Vorschau", sc.render.filepath)
