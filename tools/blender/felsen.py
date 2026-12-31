"""Felsen (Terrain-Baustein) -> assets/models/felsen/

Ein einziger Fels, aus dem sich durch Drehen, Skalieren und Eingraben ganze Klippen und Flächen
bauen lassen. Oben Gras, rundum und unten Stein. Jede Seite ist anders gebrochen, damit man die
Wiederholung nicht sieht. Der feine Fels samt Grashalmen dient nur zum Backen, ins Spiel kommt
ein sparsames Netz mit einem Material.

Aufruf ohne Fenster:  python3 tools/blender/felsen.py [Zielordner]
Mit Zuschauen:        in Blender unter "Scripting" öffnen und ausführen. Die Szene baut sich
                      dann Schritt für Schritt auf. Achtung: leert die geöffnete Datei.
Braucht Blender ab 5.0 und rock_alb.jpg / ground_alb.jpg (assets/tex oder neben dem Skript).
FELSEN_PX, FELSEN_AO und FELSEN_VOXEL vergröbern Probeläufe, FELSEN_TRIS setzt die Dreieckszahl.
Achsen: z nach oben, Ursprung in der Mitte: auf den Boden gesetzt, steckt er halb in der Erde.
"""
import math
import os
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Vector

HIER = os.path.dirname(os.path.abspath(bpy.path.abspath(globals().get("__file__", "//"))))
if bpy.app.background:
    ZIEL = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HIER, "..", "..", "assets", "models", "felsen")
else:
    ZIEL = os.environ.get("FELSEN_ZIEL") or os.path.join(os.path.expanduser("~"), "Documents", "Blender", "Projekte", "Felsen")
ZIEL = os.path.abspath(ZIEL)
IM_SPIEL = os.path.exists(os.path.join(ZIEL, "..", "..", "..", "project.godot"))
GROESSE = int(os.environ.get("FELSEN_PX", 2048))
PROBEN_AO = int(os.environ.get("FELSEN_AO", 48))
VOXEL = float(os.environ.get("FELSEN_VOXEL", 0.03))
DREIECKE = int(os.environ.get("FELSEN_TRIS", 900))
TAU = math.tau
RNG = np.random.default_rng(11)


# ================================================================ Rauschen

def _hash(i, j, k, s):
    h = (i * 374761393 + j * 668265263 + k * 1274126177 + s * 974711) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1103515245) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF) / float(0xFFFFFF)


def rausch(p, f=1.0, s=0):
    """Glattes Rauschen, ungefähr -1..1."""
    p = np.asarray(p, float) * f + 100.0
    i = np.floor(p).astype(np.int64)
    t = p - i
    t = t * t * t * (t * (t * 6 - 15) + 10)
    r = 0.0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (t[..., 0] if a else 1 - t[..., 0]) * (t[..., 1] if b else 1 - t[..., 1]) * (t[..., 2] if c else 1 - t[..., 2])
                r = r + w * _hash(i[..., 0] + a, i[..., 1] + b, i[..., 2] + c, s)
    return r * 2 - 1


def fbm(p, f=1.0, okt=4, s=0):
    r, a = 0.0, 1.0
    for o in range(okt):
        r = r + a * rausch(p, f * 2 ** o, s + o * 17)
        a *= 0.5
    return r / 1.6


def bruch(p, s=0):
    """Zellmuster: jede Zelle ist eine schräge Bruchfläche. Gibt (Fläche, Abstand zur Fuge)."""
    p = np.asarray(p, float) + 50.0
    i = np.floor(p).astype(np.int64)
    f1 = np.full(p.shape[:-1], 9.0)
    f2 = f1.copy()
    fl = np.zeros_like(f1)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                q = i + (a, b, c)
                h = [_hash(q[..., 0], q[..., 1], q[..., 2], s + n * 31) for n in range(7)]
                d = np.stack([p[..., x] - q[..., x] - h[x] for x in range(3)], -1)
                e = np.sqrt((d ** 2).sum(-1))
                neu = e < f1
                f2 = np.where(neu, f1, np.minimum(f2, e))
                f1 = np.where(neu, e, f1)
                w = sum(d[..., x] * (h[3 + x] * 2 - 1) for x in range(3)) + (h[6] - 0.5) * 0.9
                fl = np.where(neu, w, fl)
    return fl, f2 - f1


def stufe(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ================================================================ Kleinkram

def sammlung(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c


def netz(name, v, f, samml):
    me = bpy.data.meshes.new(name)
    v, f = np.asarray(v, np.float32), np.asarray(f, np.int32)
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.ravel())
    me.loops.add(f.size)
    me.loops.foreach_set("vertex_index", f.ravel())
    me.polygons.add(len(f))
    me.polygons.foreach_set("loop_start", np.arange(len(f)) * f.shape[1])
    me.update(calc_edges=True)
    ob = bpy.data.objects.new(name, me)
    sammlung(samml).objects.link(ob)
    return ob


def aktiv(ob, *weitere):
    bpy.context.view_layer.update()
    for o in [x for x in bpy.context.view_layer.objects.selected if x]:
        o.select_set(False)
    for o in (*weitere, ob):
        o.select_set(True)
    bpy.context.view_layer.objects.active = ob


def ecken(me):
    a = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", a)
    return a.reshape(-1, 3).astype(float)


def normalen(me):
    a = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("normal", a)
    return a.reshape(-1, 3).astype(float)


def setzen(me, v):
    me.vertices.foreach_set("co", np.asarray(v, np.float32).ravel())
    me.update()


def wert(me, name, x):
    a = me.attributes.get(name) or me.attributes.new(name, "FLOAT", "POINT")
    a.data.foreach_set("value", np.asarray(x, np.float32))


# ================================================================ Rohform aus Blöcken

# Umriss von oben, gegen den Uhrzeigersinn, kantig und unregelmäßig
UMRISS = np.array([(-4.35, -1.1), (-3.3, -2.75), (-1.1, -3.05), (1.2, -3.3), (3.35, -2.3), (4.5, -0.35),
                   (3.95, 1.75), (2.0, 2.65), (-0.2, 2.9), (-2.6, 2.55), (-4.1, 1.15)])
GRASHOEHE = 1.35


def gras_z(x, y):
    """Höhe der Grasfläche: leicht wellig, nach hinten ansteigend."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    p = np.stack([x, y, np.zeros_like(x)], -1)
    return GRASHOEHE + 0.05 * y - 0.025 * x + 0.16 * rausch(p, 0.45, 5) + 0.05 * rausch(p, 1.3, 6)


def block(name, mitte, masse, dreh=(0, 0, 0), rund=0.16, spitz=0.0, s=0):
    """Kantiger Brocken: konvexe Hülle eines verbeulten Quaders. spitz verjüngt ihn nach unten."""
    r = np.random.default_rng(1000 + s)
    p = []
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1):
                q = np.array([x, y, z], float)
                # jede Ecke wird durch drei Punkte gebrochen, das gibt schräge Kanten
                for ax in range(3):
                    e = q.copy()
                    e[ax] -= q[ax] * r.uniform(0.0, rund * 3.2)
                    e += r.uniform(-rund, rund, 3) * 0.55
                    if z < 0:
                        e[:2] *= 1 - spitz
                    p.append(e)
    p = np.array(p) * np.array(masse) / 2
    p = p @ np.array(Euler(dreh).to_matrix()).T + mitte
    bm = bmesh.new()
    vs = [bm.verts.new(q) for q in p]
    aus = bmesh.ops.convex_hull(bm, input=vs)
    weg = {g for g in aus["geom_interior"] + aus["geom_unused"] if isinstance(g, bmesh.types.BMVert)}
    for q in list(bm.verts):
        if q in weg or not q.link_faces:
            bm.verts.remove(q)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    sammlung("Felsen_Bloecke").objects.link(ob)
    ob.data.materials.append(tonmaterial())
    return ob


def tonmaterial():
    m = bpy.data.materials.get("Rohstein")
    if m is None:
        m = bpy.data.materials.new("Rohstein")
        m.diffuse_color = (0.30, 0.30, 0.31, 1)
        m.roughness = 0.9
    return m


def kern():
    """Tragender Körper: Umriss nach unten verjüngt, oben die wellige Grasfläche."""
    n, m = 72, 14
    w = np.arange(n) / n * len(UMRISS)
    i = w.astype(int)
    t = (w - i)[:, None]
    rand = UMRISS[i] * (1 - t) + UMRISS[(i + 1) % len(UMRISS)] * t
    v, f = [], []
    hoehen = [(-2.35, 0.5), (-1.9, 0.7), (-0.9, 0.86), (0.3, 0.93), (1.0, 0.95)]
    for z, k in hoehen:
        for q in rand:
            v.append((q[0] * k + 0.18 * (z - 1) * 0.6, q[1] * k, z))
    for r in range(m):
        k = 0.95 * (1 - r / m)
        for q in rand:
            x, y = q * k
            v.append((x, y, float(gras_z(np.array(x), np.array(y)))))
    ringe = len(hoehen) + m
    for r in range(ringe - 1):
        for j in range(n):
            a, b = r * n + j, r * n + (j + 1) % n
            f += [(a, b, b + n), (a, b + n, a + n)]
    for ring, c, um in ((0, (0, 0, -2.45), True), (ringe - 1, (0, 0, float(gras_z(np.array(0.0), np.array(0.0)))), False)):
        v.append(c)
        for j in range(n):
            a, b = ring * n + j, ring * n + (j + 1) % n
            f.append((len(v) - 1, b, a) if um else (len(v) - 1, a, b))
    ob = netz("Kern", v, f, "Felsen_Bloecke")
    ob.data.materials.append(tonmaterial())


def randbloecke(teil):
    """Säulenartige Brocken rundum. Ihre Fugen werden zu Klüften, ihre Köpfe zum steinigen Rand."""
    k = len(UMRISS)
    for i in range(k):
        if i % 3 != teil:
            continue
        a, b = UMRISS[i], UMRISS[(i + 1) % k]
        l = np.linalg.norm(b - a)
        t = (b - a) / l
        aussen = np.array([t[1], -t[0]])
        w = math.atan2(t[1], t[0])
        r = np.random.default_rng(40 + i)
        n = 2 if l > 2.0 else 1
        for j in range(n):
            br = l / n * r.uniform(1.0, 1.25)
            q = a + (b - a) * ((j + 0.5) / n) - aussen * r.uniform(0.2, 0.5)
            oben = float(gras_z(q[0], q[1])) + r.choice([-0.15, 0.0, 0.08, 0.15, 0.36], p=[0.2, 0.25, 0.25, 0.2, 0.1])
            unten = r.uniform(-1.9, -1.2)
            block("Rand", (q[0], q[1], (oben + unten) / 2), (br, r.uniform(1.0, 1.5), oben - unten),
                  (r.uniform(-0.05, 0.12), r.uniform(-0.07, 0.07), w + r.uniform(-0.12, 0.12)), 0.17, r.uniform(0.2, 0.4), 100 + i * 7 + j)


def platten():
    """Schräge Felsrippen, die oben durchs Gras stoßen."""
    for n, (x, y, z, l, b, h, dreh, kipp) in enumerate((
            (-2.2, 1.35, 1.55, 3.0, 0.8, 1.0, -0.42, 0.34), (0.1, 1.95, 1.6, 2.7, 0.75, 0.95, -0.36, 0.32),
            (-3.5, -0.5, 1.3, 1.6, 0.9, 0.9, -0.9, 0.25),
            (3.5, 0.9, 1.05, 1.5, 0.8, 0.8, 1.2, -0.2), (-0.35, 0.55, 1.22, 1.3, 0.45, 0.5, -0.5, 0.3))):
        block("Rippe", (x, y, z), (l, b, h), (kipp, 0.05, dreh), 0.2, 0.0, 300 + n)


def unterseite():
    r = np.random.default_rng(77)
    for n, (x, y, z, g) in enumerate(((-2.0, -0.6, -1.55, 2.4), (0.4, 0.7, -1.75, 2.7), (2.2, -0.5, -1.35, 2.3),
                                      (0.3, -1.5, -1.45, 2.3), (-1.0, 1.4, -1.3, 2.2), (2.3, 1.1, -1.1, 1.9))):
        block("Unten", (x, y, z), (g, g * 0.85, g * 0.8), tuple(r.uniform(-0.5, 0.5, 3)), 0.22, 0.25, 400 + n)


# ================================================================ Feiner Fels

FEIN = {}


def verschmelzen():
    obs = list(bpy.data.collections["Felsen_Bloecke"].objects)
    aktiv(obs[0], *obs[1:])
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = ob.data.name = "Felsen_fein"
    ob.data.remesh_voxel_size = VOXEL
    ob.data.remesh_voxel_adaptivity = 0
    aktiv(ob)
    bpy.ops.object.voxel_remesh()
    ob.data.shade_smooth()
    FEIN["fels"] = ob


def _maske(p, n):
    """Wo Gras wächst: auf der Grasfläche, flach, mit ausgefranstem Rand."""
    g = gras_z(p[:, 0], p[:, 1])
    d = p[:, 2] - g
    franse = 0.045 * rausch(p, 2.2, 21) + 0.03 * rausch(p, 6.0, 22)
    return stufe(0.10, 0.02, np.abs(d) + franse) * stufe(0.72, 0.9, n[:, 2])


def verwittern(stufe_nr):
    me = FEIN["fels"].data
    p, n = ecken(me), normalen(me)
    if stufe_nr == 0:
        FEIN["maske"] = _maske(p, n)
    halt = 1 - FEIN["maske"]
    if stufe_nr == 0:       # große Verwerfung und Bruchflächen
        q = p + 0.35 * np.stack([rausch(p, 0.7, 1), rausch(p, 0.7, 2), rausch(p, 0.7, 3)], -1)
        fl, fuge = bruch(q * (0.75, 0.75, 0.62), 4)
        h = 0.27 * fl + 0.13 * fbm(p, 0.5, 2, 8) - 0.10 * stufe(0.09, 0.0, fuge)
    elif stufe_nr == 1:     # Schichten und kleinere Brüche
        q = p + 0.12 * np.stack([rausch(p, 1.7, 11), rausch(p, 1.7, 12), rausch(p, 1.7, 13)], -1)
        fl, fuge = bruch(q * (1.7, 1.7, 2.3), 14)
        z = (p[:, 2] + 0.13 * p[:, 0] + 0.06 * p[:, 1] + 0.16 * rausch(p, 0.8, 15)) / 0.33
        i = np.floor(z)
        t = z - i
        lage = lambda j: _hash(j.astype(np.int64), j.astype(np.int64) * 0 + 3, j.astype(np.int64) * 0, 16)
        schicht = lage(i) * (1 - stufe(0.82, 1.0, t)) + lage(i + 1) * stufe(0.82, 1.0, t)
        h = 0.10 * fl + 0.10 * (schicht - 0.5) * stufe(-0.3, 0.4, rausch(p, 0.6, 17)) * (1 - np.abs(n[:, 2])) - 0.05 * stufe(0.07, 0.0, fuge)
    else:                   # Splitter und Rauheit
        fl, fuge = bruch((p + 0.05 * rausch(p, 4.0, 23)[:, None]) * (4.2, 4.2, 5.5), 24)
        h = 0.034 * fl + 0.020 * (0.5 - np.abs(rausch(p, 5.0, 25))) + 0.014 * fbm(p, 9.0, 3, 26)
    setzen(me, p + n * (h * halt)[:, None])


def gras_anlegen():
    """Maske auf den fertigen Fels schreiben und Grasboden aufrauen."""
    me = FEIN["fels"].data
    p, n = ecken(me), normalen(me)
    m = FEIN["maske"]
    p[:, 2] += m * (0.03 * rausch(p, 2.5, 31) + 0.02 * rausch(p, 7.0, 32))
    setzen(me, p)
    wert(me, "gras", m)
    ob = FEIN["fels"]
    ob.data.materials.clear()
    ob.data.materials.append(MAT["fels"])


def halme():
    """Kurze Grashalme in Büscheln. Sie werden nur in die Textur gebacken."""
    me = FEIN["fels"].data
    p, m = ecken(me), FEIN["maske"]
    r = RNG
    dichte = m * (0.15 + 0.85 * stufe(-0.75, 0.0, rausch(p, 1.6, 41) + 0.5 * rausch(p, 5.0, 42) + (m - 0.6)))
    anzahl = 150000
    i = r.choice(len(p), anzahl, p=dichte / dichte.sum())
    o = p[i] + np.concatenate([r.normal(0, VOXEL * 0.6, (anzahl, 2)), np.full((anzahl, 1), -0.015)], 1)
    buesch = rausch(o, 2.6, 43)
    h = r.uniform(0.07, 0.16, anzahl) * (1 + 0.5 * buesch) * (0.45 + 0.55 * m[i])
    # Büschel neigen sich gemeinsam, einzelne Halme streuen
    w = 3.0 * rausch(o, 0.9, 44) + r.normal(0, 1.0, anzahl)
    neig = np.stack([np.cos(w), np.sin(w)], 1) * (r.uniform(0.35, 1.2, anzahl) * h)[:, None]
    q = np.stack([-np.sin(w), np.cos(w)], 1) * (r.uniform(0.005, 0.010, anzahl))[:, None]
    q = np.concatenate([q, np.zeros((anzahl, 1))], 1)
    mitte = o + np.concatenate([neig * 0.35, (h * 0.62)[:, None]], 1)
    spitze = o + np.concatenate([neig, h[:, None]], 1)
    v = np.stack([o - q, o + q, mitte - q * 0.75, mitte + q * 0.75, spitze], 1).reshape(-1, 3)
    b = np.arange(anzahl)[:, None] * 5
    f = np.concatenate([b + (0, 3, 1), b + (0, 2, 3), b + (2, 4, 3)], 0)
    ob = netz("Halme", v, f, "Felsen_Bloecke")
    wert(ob.data, "hoch", np.tile([0, 0, 0.6, 0.6, 1.0], anzahl))
    wert(ob.data, "ton", np.repeat(np.clip(0.5 + 0.35 * rausch(o, 0.8, 45) + r.normal(0, 0.16, anzahl), 0, 1), 5))
    ob.data.materials.append(MAT["halm"])
    ob.data.shade_smooth()
    FEIN["halme"] = ob


# ================================================================ Material zum Backen

MAT = {}
KANAELE = {}


def bildpfad(name):
    for d in (HIER, os.path.join(HIER, "..", "..", "assets", "tex"), ZIEL):
        if os.path.exists(os.path.join(d, name)):
            return os.path.abspath(os.path.join(d, name))
    raise FileNotFoundError(name)


class Bau:
    """Kleine Hilfe, um Knotenmaterialien als Formeln zu schreiben."""

    def __init__(s, name):
        s.mat = bpy.data.materials.new(name)
        s.mat.use_nodes = True
        s.nt = s.mat.node_tree
        s.nt.nodes.clear()
        geo = s.k("ShaderNodeNewGeometry")
        s.P = geo.outputs["Position"]
        s.spitz = geo.outputs["Pointiness"]
        s.oben = s.k("ShaderNodeSeparateXYZ", Vector=geo.outputs["Normal"]).outputs[2]

    def setz(s, n, ein, w):
        if hasattr(w, "is_output"):
            s.nt.links.new(w, ein)
        elif isinstance(w, (tuple, list)):
            ein.default_value = (*w, 1.0) if len(ein.default_value) == 4 and len(w) == 3 else w
        else:
            ein.default_value = w

    def k(s, typ, attr=None, **ein):
        n = s.nt.nodes.new(typ)
        for a, b in (attr or {}).items():
            setattr(n, a, b)
        for a, b in ein.items():
            s.setz(n, n.inputs[a.replace("_", " ")], b)
        return n

    def m(s, op, a, b=0.0):
        n = s.k("ShaderNodeMath", {"operation": op})
        s.setz(n, n.inputs[0], a)
        s.setz(n, n.inputs[1], b)
        return n.outputs[0]

    def mal(s, *a):
        r = a[0]
        for b in a[1:]:
            r = s.m("MULTIPLY", r, b)
        return r

    def plus(s, *a):
        r = a[0]
        for b in a[1:]:
            r = s.m("ADD", r, b)
        return r

    def rampe(s, x, a, b, c=0.0, d=1.0):
        n = s.k("ShaderNodeMapRange", {"interpolation_type": "SMOOTHSTEP"})
        if a > b:
            a, b, c, d = b, a, d, c
        for i, w in enumerate((x, a, b, c, d)):
            s.setz(n, n.inputs[i], w)
        return n.outputs[0]

    def rausch(s, f, det=6, rau=0.55, verz=0.0):
        return s.k("ShaderNodeTexNoise", None, Vector=s.P, Scale=f, Detail=det, Roughness=rau, Distortion=verz).outputs[0]

    def attribut(s, name):
        return s.k("ShaderNodeAttribute", {"attribute_name": name}).outputs["Fac"]

    def foto(s, datei, f, dreh=(0, 0, 0)):
        """Kachelbild von allen drei Seiten auf den Körper gelegt."""
        v = s.k("ShaderNodeMapping", None, Vector=s.P, Scale=(f, f, f), Rotation=dreh).outputs[0]
        n = s.k("ShaderNodeTexImage", {"projection": "BOX", "projection_blend": 0.35}, Vector=v)
        n.image = bpy.data.images.load(bildpfad(datei), check_existing=True)
        return n.outputs[0], s.k("ShaderNodeRGBToBW", None, Color=n.outputs[0]).outputs[0]

    def misch(s, a, b, t, art="MIX"):
        n = s.k("ShaderNodeMix", {"data_type": "RGBA", "blend_type": art})
        s.setz(n, n.inputs[0], t)
        s.setz(n, n.inputs[6], a)
        s.setz(n, n.inputs[7], b)
        return n.outputs[2]

    def fertig(s, farbe, rau, hoehe=None):
        bsdf = s.k("ShaderNodeBsdfPrincipled", None, Base_Color=farbe, Roughness=rau)
        if hoehe is not None:
            s.nt.links.new(s.k("ShaderNodeBump", None, Height=hoehe, Distance=1.0, Strength=1.0).outputs[0], bsdf.inputs["Normal"])
        aus = s.k("ShaderNodeOutputMaterial")
        s.nt.links.new(bsdf.outputs[0], aus.inputs[0])
        KANAELE[s.mat.name] = {"farbe": farbe, "rau": rau, "haut": bsdf, "aus": aus, "em": s.k("ShaderNodeEmission"), "nt": s.nt}
        MAT[s.mat.name] = s.mat


def materialien():
    b = Bau("fels")
    b.mat.diffuse_color = (0.30, 0.30, 0.31, 1)
    foto, hell = b.foto("rock_alb.jpg", 0.30, (0.06, -0.05, 0.4))
    foto2, hell2 = b.foto("rock_alb.jpg", 0.83, (0.1, 0.08, 1.3))
    gross, mittel, fein = b.rausch(0.8, 6), b.rausch(5.0, 9, 0.65), b.rausch(45, 5, 0.7)
    g = b.attribut("gras")
    # kaltes, dunkles Grau; das Foto liefert Risse und Körnung
    korn = b.plus(b.mal(hell, 0.55), b.mal(hell2, 0.45))
    f = b.misch((0.036, 0.039, 0.044), (0.185, 0.189, 0.194), b.rampe(b.plus(b.mal(korn, 0.75), b.mal(mittel, 0.25)), 0.16, 0.46))
    f = b.misch(f, (0.16, 0.135, 0.105), b.mal(b.rampe(gross, 0.52, 0.72), 0.35))
    # abgestoßene Kanten heller, Klüfte dunkel und feucht
    f = b.misch(f, (0.29, 0.295, 0.30), b.mal(b.rampe(b.spitz, 0.505, 0.56), b.rampe(mittel, 0.3, 0.6), 0.6))
    f = b.misch(f, (0.026, 0.027, 0.029), b.rampe(b.spitz, 0.49, 0.41, 0, 0.75))
    # Flechten und Moos auf allem, was nach oben zeigt
    flechte = b.mal(b.rampe(b.oben, 0.15, 0.8), b.rampe(b.plus(b.mal(mittel, 0.6), b.mal(fein, 0.4)), 0.5, 0.6))
    f = b.misch(f, (0.33, 0.33, 0.295), b.mal(flechte, 0.55))
    moos = b.mal(b.rampe(b.oben, 0.35, 0.85), b.rampe(b.plus(b.mal(b.rausch(1.7, 7), 0.7), b.mal(fein, 0.3)), 0.50, 0.60))
    f = b.misch(f, b.misch((0.055, 0.062, 0.026), (0.120, 0.126, 0.055), fein), b.mal(moos, 0.6))
    # Erde unter dem Gras
    erde, erdhell = b.foto("ground_alb.jpg", 0.42)
    e = b.misch((0.050, 0.054, 0.024), (0.135, 0.132, 0.058), b.rampe(b.plus(b.mal(erdhell, 0.7), b.mal(fein, 0.3)), 0.18, 0.5))
    rand = b.rampe(b.plus(g, b.mal(b.plus(mittel, -0.5), 0.7)), 0.30, 0.55)
    f = b.misch(f, e, rand)
    hoehe = b.plus(b.mal(hell, 0.055), b.mal(hell2, 0.022), b.mal(mittel, 0.018), b.mal(fein, 0.005))
    b.fertig(f, b.rampe(mittel, 0.3, 0.7, 0.8, 0.96), hoehe)

    b = Bau("halm")
    b.mat.diffuse_color = (0.16, 0.18, 0.06, 1)
    t, h = b.attribut("ton"), b.attribut("hoch")
    f = b.misch((0.062, 0.078, 0.032), (0.170, 0.160, 0.074), b.rampe(t, 0.15, 0.9))
    f = b.misch(b.misch(f, (0, 0, 0), 0.45), b.misch(f, (0.27, 0.26, 0.12), 0.25), b.rampe(h, 0.0, 1.0))
    # Halme fast wie der Boden beleuchten, sonst wird die gebackene Wiese fleckig schwarz
    q = b.k("ShaderNodeVectorMath", {"operation": "MULTIPLY_ADD"})
    b.nt.links.new(b.k("ShaderNodeNewGeometry").outputs["Normal"], q.inputs[0])
    q.inputs[1].default_value = (0.5, 0.5, 0.15)
    q.inputs[2].default_value = (0, 0, 1)
    b.fertig(f, 0.88)
    b.nt.links.new(b.k("ShaderNodeVectorMath", {"operation": "NORMALIZE"}, Vector=q.outputs[0]).outputs[0], KANAELE["halm"]["haut"].inputs["Normal"])


# ================================================================ Spielnetz

SPIEL = {}


def ausduennen():
    fein = FEIN["fels"]
    mod = fein.modifiers.new("d", "DECIMATE")
    mod.ratio = DREIECKE / (2 * len(fein.data.polygons))
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(fein.evaluated_get(dg))
    fein.modifiers.clear()
    me.name = "felsen"
    me.materials.clear()
    for a in list(me.attributes):
        if a.name == "gras":
            me.attributes.remove(a)
    ob = bpy.data.objects.new("felsen", me)
    sammlung("Felsen").objects.link(ob)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.01)
    bm.to_mesh(me)
    bm.free()
    # Halmspitzen und Bruchkanten treffen: die Grasfläche um halbe Halmhöhe anheben
    p = ecken(me)
    n = normalen(me)
    p[:, 2] += 0.03 * _maske(p, n)
    setzen(me, p)
    me.validate()
    me.shade_smooth()
    SPIEL["ob"] = ob
    ob.data.materials.append(tonmaterial())


def uv():
    ob = SPIEL["ob"]
    aktiv(ob)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.context.scene.tool_settings.use_uv_select_sync = True
    bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=0.0, area_weight=0.3)
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin_method="ADD", margin=0.0022, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")


# ================================================================ Backen

BILD = {}


def backen_start():
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.use_denoising = False
    sc.cycles.use_adaptive_sampling = False
    z = bpy.data.materials.new("Backziel")
    z.use_nodes = True
    n = z.node_tree.nodes.new("ShaderNodeTexImage")
    z.node_tree.nodes.active = n
    BILD["knoten"] = n
    for k in ("farbe", "rau", "normal", "ao"):
        im = bpy.data.images.new("back_" + k, GROESSE, GROESSE, alpha=True, float_buffer=True)
        im.colorspace_settings.name = "Non-Color"
        im.generated_color = (0, 0, 0, 0)
        BILD[k] = im
    me = SPIEL["ob"].data
    me.materials.clear()
    me.materials.append(z)
    if sc.world is None:
        sc.world = bpy.data.worlds.new("Welt")
    sc.world.light_settings.distance = 1.1


def backen(kanal):
    sc = bpy.context.scene
    for k in KANAELE.values():
        nt, em, aus = k["nt"], k["em"], k["aus"]
        if kanal in ("normal", "ao"):
            nt.links.new(k["haut"].outputs[0], aus.inputs[0])
            continue
        w = k[kanal]
        for l in list(em.inputs[0].links):
            nt.links.remove(l)
        if hasattr(w, "is_output"):
            nt.links.new(w, em.inputs[0])
        else:
            em.inputs[0].default_value = (w, w, w, 1)
        nt.links.new(em.outputs[0], aus.inputs[0])
    BILD["knoten"].image = BILD[kanal]
    sc.cycles.samples = PROBEN_AO if kanal == "ao" else 8
    ob = SPIEL["ob"]
    FEIN["halme"].hide_render = kanal == "ao"        # zwischen den Halmen wäre alles schwarz
    aktiv(ob, FEIN["fels"], *([] if kanal == "ao" else [FEIN["halme"]]))
    bpy.ops.object.bake(type={"normal": "NORMAL", "ao": "AO"}.get(kanal, "EMIT"), use_selected_to_active=True, use_cage=True,
                        cage_extrusion=0.46, max_ray_distance=1.1, margin=0, use_clear=False, normal_space="TANGENT")


def _lies(im):
    a = np.empty(GROESSE * GROESSE * 4, np.float32)
    im.pixels.foreach_get(a)
    return a.reshape(GROESSE, GROESSE, 4)


def _fuellen(a, maske, runden=24):
    """Ränder der UV-Inseln nach außen ziehen, damit die Mipmaps nicht ausbluten."""
    a, m = a.copy(), maske.copy()
    for _ in range(runden):
        sa, sm = np.zeros_like(a), np.zeros(m.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            q = np.roll(m, (dy, dx), (0, 1))
            sa += np.roll(a, (dy, dx), (0, 1)) * q[..., None]
            sm += q
        neu = ~m & (sm > 0)
        a[neu] = sa[neu] / sm[neu][:, None]
        m |= neu
    a[~m] = a[maske].mean(0)
    return a


def _srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - 0.055)


def _bild(name, rgb, farbraum, endung):
    im = bpy.data.images.new(name, GROESSE, GROESSE, alpha=False)
    im.colorspace_settings.name = farbraum
    im.pixels.foreach_set(np.concatenate([np.clip(rgb, 0, 1), np.ones((GROESSE, GROESSE, 1))], 2).astype(np.float32).ravel())
    im.filepath_raw = os.path.join(ZIEL, name + endung)
    im.file_format = "PNG" if endung == ".png" else "JPEG"
    im.save(quality=92)
    im.source = "FILE"
    im.filepath = im.filepath_raw
    im.reload()
    im.pack()
    return im


def texturen():
    os.makedirs(ZIEL, exist_ok=True)
    roh = {k: _lies(BILD[k]) for k in ("farbe", "rau", "normal", "ao")}
    treffer = np.linalg.norm(roh["normal"][..., :3], axis=2) > 0.1
    print("FELSEN UV-Belegung: %.0f %%" % (treffer.mean() * 100))
    d = {k: _fuellen(v[..., :3], treffer) for k, v in roh.items()}
    # Überhänge des feinen Felsens zeigen vom sparsamen Netz weg und würden schwarz: begradigen
    n = d["normal"] * 2 - 1
    n[..., 2] = np.maximum(n[..., 2], 0.4 * np.linalg.norm(n[..., :2], axis=2) + 0.05)
    d["normal"] = n / np.linalg.norm(n, axis=2)[..., None] * 0.5 + 0.5
    ao = d["ao"][..., :1]
    ao = (ao + sum(np.roll(ao, s, a) for s in (1, -1) for a in (0, 1))) / 5
    BILD["f"] = _bild("felsen_farbe", _srgb(d["farbe"] * (0.45 + 0.55 * ao)), "sRGB", ".jpg")
    BILD["o"] = _bild("felsen_orm", np.concatenate([ao, d["rau"][..., :1], np.zeros_like(ao)], 2), "Non-Color", ".jpg")
    BILD["n"] = _bild("felsen_normal", d["normal"], "Non-Color", ".png")


def spielmaterial():
    m = bpy.data.materials.new("felsen")
    m.use_backface_culling = True
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]

    def bild(k, y):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = BILD[k]
        n.location = (-700, y)
        return n
    f, o, n = bild("f", 400), bild("o", 100), bild("n", -200)
    tr = nt.nodes.new("ShaderNodeSeparateColor")
    tr.location = (-350, 100)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.location = (-350, -200)
    L = nt.links.new
    L(f.outputs[0], b.inputs["Base Color"])
    L(o.outputs[0], tr.inputs[0])
    L(tr.outputs[1], b.inputs["Roughness"])
    L(tr.outputs[2], b.inputs["Metallic"])
    L(n.outputs[0], nm.inputs[1])
    L(nm.outputs[0], b.inputs["Normal"])
    grp = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree")
    grp.interface.new_socket("Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
    gn = nt.nodes.new("ShaderNodeGroup")
    gn.node_tree = grp
    gn.location = (0, -400)
    L(tr.outputs[0], gn.inputs[0])
    return m


def abschluss():
    ob = SPIEL["ob"]
    ob.data.materials.clear()
    ob.data.materials.append(spielmaterial())
    c = bpy.data.collections["Felsen_Bloecke"]
    for o in list(c.objects):
        me = o.data
        bpy.data.objects.remove(o)
        bpy.data.meshes.remove(me)
    bpy.data.collections.remove(c)
    for k in ["Backziel", "Rohstein", *KANAELE]:
        bpy.data.materials.remove(bpy.data.materials[k])
    for im in list(bpy.data.images):
        if im.name.startswith("back_") or im.name in ("rock_alb.jpg", "ground_alb.jpg"):
            bpy.data.images.remove(im)
    aktiv(ob)
    print("FELSEN Dreiecke:", len(ob.data.polygons), "Ecken:", len(ob.data.vertices), "Maße:", [round(q, 2) for q in ob.dimensions])
    endung, art = (".gltf", "GLTF_SEPARATE") if IM_SPIEL else (".glb", "GLB")
    bpy.ops.export_scene.gltf(filepath=os.path.join(ZIEL, "felsen" + endung), export_format=art, use_selection=True,
                              export_tangents=False, export_image_format="AUTO", export_yup=True, export_animations=False)


def licht():
    """Vorschaulicht in eigener Sammlung (gehört nicht zum Modell)."""
    c = sammlung("Vorschau")
    sc = bpy.context.scene
    l = bpy.data.lights.new("Sonne", "SUN")
    l.energy, l.color, l.angle = 5.0, (1.0, 0.96, 0.9), 0.05
    o = bpy.data.objects.new("Sonne", l)
    o.rotation_euler = (math.radians(50), math.radians(8), math.radians(38))
    c.objects.link(o)
    kam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
    kam.data.lens = 50
    kam.location = (5.5, -13.5, 7.5)
    kam.rotation_euler = (Vector((0, 0, -0.1)) - kam.location).to_track_quat("-Z", "Y").to_euler()
    c.objects.link(kam)
    sc.camera = kam
    w = sc.world
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.47, 0.52, 1)
    sc.view_settings.view_transform = "AgX"


def speichern():
    if IM_SPIEL:        # Godot würde eine .blend im Projekt selbst importieren wollen
        return
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ZIEL, "felsen.blend"), compress=True)


# ================================================================ Ablauf

def leeren():
    for d in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.collections, bpy.data.lights,
              bpy.data.cameras, bpy.data.images, bpy.data.node_groups):
        for x in list(d):
            if getattr(x, "type", "") != "RENDER_RESULT":
                d.remove(x)


SCHRITTE = [("Aufräumen", leeren), ("Kern", kern)]
SCHRITTE += [("Randblöcke", lambda i=i: randbloecke(i)) for i in range(3)]
SCHRITTE += [("Felsrippen", platten), ("Unterseite", unterseite), ("Verschmelzen", verschmelzen)]
SCHRITTE += [("Verwittern", lambda i=i: verwittern(i)) for i in range(3)]
SCHRITTE += [("Materialien", materialien), ("Grasboden", gras_anlegen), ("Grashalme", halme),
             ("Ausdünnen", ausduennen), ("UV", uv), ("Backen vorbereiten", backen_start)]
SCHRITTE += [("Backen: " + k, lambda k=k: backen(k)) for k in ("normal", "farbe", "rau", "ao")]
SCHRITTE += [("Texturen", texturen), ("Export", abschluss), ("Licht", licht), ("Speichern", speichern)]


def _ansicht(shading, r_=None):
    for w in bpy.context.window_manager.windows:
        for a in w.screen.areas:
            if a.type == "VIEW_3D":
                sp = a.spaces.active
                sp.shading.type = shading
                if shading == "SOLID":
                    sp.shading.color_type = "MATERIAL"
                    sp.shading.show_cavity = True
                    sp.shading.cavity_type = "BOTH"
                if r_ is None:
                    r = sp.region_3d
                    r.view_perspective = "PERSP"
                    r.view_location = (0, 0, 0)
                    r.view_distance = 15.0
                    r.view_rotation = (Vector((0, 0, 0)) - Vector((5.5, -13.5, 7.5))).to_track_quat("-Z", "Y")


def _live():
    """Ein Schritt je Aufruf, damit das Fenster dazwischen neu zeichnet."""
    i = _live.i
    if i >= len(SCHRITTE):
        bpy.context.scene.render.engine = "BLENDER_EEVEE"
        _ansicht("RENDERED", 1)
        return None
    name, fn = SCHRITTE[i]
    print("[%d/%d] %s" % (i + 1, len(SCHRITTE), name))
    fn()
    if i == 0:
        _ansicht("SOLID")
    if name == "Ausdünnen":         # das sparsame Netz zeigen
        FEIN["fels"].hide_set(True)
        FEIN["halme"].hide_set(True)
    if name == "Backen vorbereiten":
        FEIN["fels"].hide_set(False)
        FEIN["halme"].hide_set(False)
    _live.i += 1
    return 2.5 if name in ("Grashalme", "UV") else 1.0


if bpy.app.background:
    import time
    for name, fn in SCHRITTE:
        t0 = time.time()
        fn()
        print("%-20s %.1f s" % (name, time.time() - t0), flush=True)
else:
    _live.i = 0
    bpy.app.timers.register(_live, first_interval=0.5)
