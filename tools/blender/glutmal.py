"""Glutmal (Rastfeuer) -> assets/models/glutmal/

Baut jedes Teil doppelt: fein (nur zum Backen) und sparsam (fürs Spiel). Farbe, Normalen,
Verschattung, Rauheit, Metall und Glut werden vom feinen auf das sparsame Netz gebacken.
Ergebnis: ein Netz, ein Material, ein Draw Call.

Aufruf ohne Fenster:  python3 tools/blender/glutmal.py [Zielordner]
Mit Zuschauen:        in Blender unter "Scripting" öffnen und ausführen. Die Szene baut sich
                      dann Schritt für Schritt auf. Achtung: leert die geöffnete Datei.
Braucht Blender ab 5.0, sonst nichts. GLUTMAL_PX und GLUTMAL_AO verkleinern Probeläufe. Achsen: z nach oben, Ursprung am Boden in der Mitte.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector, geometry

HIER = os.path.dirname(os.path.abspath(bpy.path.abspath(globals().get("__file__", "//"))))
if bpy.app.background:
    ZIEL = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HIER, "..", "..", "assets", "models", "glutmal")
else:
    ZIEL = os.environ.get("GLUTMAL_ZIEL") or os.path.join(os.path.expanduser("~"), "Documents", "Blender", "Projekte", "Glutmal")
ZIEL = os.path.abspath(ZIEL)
IM_SPIEL = os.path.exists(os.path.join(ZIEL, "..", "..", "..", "project.godot"))
GROESSE = int(os.environ.get("GLUTMAL_PX", 2048))
PROBEN_AO = int(os.environ.get("GLUTMAL_AO", 48))
TAU = math.tau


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


def zellen(p, s=0):
    """Abstand zur Zellgrenze (F2 - F1) eines Zellmusters."""
    p = np.asarray(p, float) + 50.0
    i = np.floor(p).astype(np.int64)
    f1 = np.full(p.shape[:-1], 9.0)
    f2 = f1.copy()
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                q = i + (a, b, c)
                d2 = 0.0
                for ax in range(3):
                    d2 = d2 + (q[..., ax] + _hash(q[..., 0], q[..., 1], q[..., 2], s + ax * 31) - p[..., ax]) ** 2
                d = np.sqrt(d2)
                neu = d < f1
                f2 = np.where(neu, f1, np.minimum(f2, d))
                f1 = np.where(neu, d, f1)
    return f2 - f1


def stufe(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ================================================================ Netze

TEILE = []          # {name, fein, spar, abstand}


def sammlung(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c


def objekt(name, v, f, samml, mat=None, uv=None, riss=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata(np.asarray(v, float).tolist(), [], f if isinstance(f, list) else f.tolist())
    if uv is not None:
        lay = me.uv_layers.new(name="UVMap")
        lay.data.foreach_set("uv", np.asarray(uv, np.float32).ravel())
    if riss is not None:
        me.attributes.new("riss", "FLOAT", "POINT").data.foreach_set("value", np.asarray(riss, np.float32))
    me.shade_smooth()
    me.validate()
    ob = bpy.data.objects.new(name, me)
    sammlung(samml).objects.link(ob)
    if mat:
        me.materials.append(MAT[mat])
    return ob


def loft(P, deckel=True, naht=(0,)):
    """Schlauch aus Ringen P[n, m, 3]. naht: Umlaufstellen, an denen die UV aufgetrennt wird."""
    n, m = P.shape[:2]
    v = P.reshape(-1, 3)
    um = np.linalg.norm(np.roll(P, -1, 1) - P, axis=2).mean(0)
    la = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=2).mean(1))])
    fs, uv = [], []
    if n * m > 4000:       # feines Netz: ohne UV, schnell
        a = (np.arange(n - 1)[:, None] * m + np.arange(m)).ravel()
        b = (np.arange(n - 1)[:, None] * m + (np.arange(m) + 1) % m).ravel()
        fs = np.stack([a, b, b + m, a + m], 1).tolist()
        uv = None
    else:
        u = 0.0
        for j in range(m):
            if j in naht:
                u += 0.05
            for i in range(n - 1):
                a, b = i * m + j, i * m + (j + 1) % m
                fs.append([a, b, b + m, a + m])
                uv += [(u, la[i]), (u + um[j], la[i]), (u + um[j], la[i + 1]), (u, la[i + 1])]
            u += um[j]
    if deckel:
        v = list(map(tuple, v))
        for ring, um_ in ((0, True), (n - 1, False)):
            c = P[ring].mean(0)
            v.append(tuple(c))
            k = len(v) - 1
            e1 = P[ring][0] - c
            e1 = e1 / (np.linalg.norm(e1) + 1e-9)
            nn = np.cross(P[ring][0] - c, P[ring][m // 4 or 1] - c)
            e2 = np.cross(nn / (np.linalg.norm(nn) + 1e-9), e1)
            fl = lambda q: (float((q - c) @ e1) + (3 if um_ else 4), float((q - c) @ e2) - 2)
            for j in range(m):
                a, b = ring * m + j, ring * m + (j + 1) % m
                tri = [k, b, a] if um_ else [k, a, b]
                fs.append(tri)
                if uv is not None:
                    uv += [fl(np.asarray(v[q])) for q in tri]
    return np.asarray(v), fs, uv


def rahmen(pfad):
    """Tangente und zwei Querachsen entlang eines Pfads, ohne Verdrehung."""
    t = np.gradient(pfad, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None]
    a = np.cross(t[0], (0.31, 0.2, 0.93) if abs(t[0][2]) < 0.8 else (1, 0, 0))
    A = []
    for q in t:
        a = a - q * (a @ q)
        a = a / np.linalg.norm(a)
        A.append(a)
    A = np.array(A)
    return A, np.cross(t, A)


def pfad(punkte, s):
    """Weiche Kurve durch Stützpunkte, s in 0..1."""
    p = np.asarray(punkte, float)
    x = np.asarray(s) * (len(p) - 1)
    i = np.clip(np.floor(x).astype(int), 0, len(p) - 2)
    t = (x - i)[:, None]
    g = np.pad(p, ((1, 1), (0, 0)), "reflect", reflect_type="odd")
    a, b, c, d = g[i], g[i + 1], g[i + 2], g[i + 3]
    return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)


def rohr(punkte, s, m, radius, flach=1.0, bruch=None):
    """Ringe um einen Pfad. radius(s, winkel) in Metern, bruch: Versatz längs der Achse."""
    dicht = np.linspace(0, 1, 200)
    Q = pfad(punkte, dicht)
    A, B = rahmen(Q)
    s = np.asarray(s, float)
    hol = lambda F: np.stack([np.interp(s, dicht, F[:, k]) for k in range(3)], 1)
    C, A, B = hol(Q), hol(A), hol(B)
    w = np.arange(m) / m * TAU
    S, W = np.meshgrid(s, w, indexing="ij")
    r = radius(S, W)
    if bruch:
        C = C[:, None] + np.gradient(C, s, axis=0)[:, None] * bruch(S, W)[..., None]
    else:
        C = C[:, None]
    return C + A[:, None] * (r * np.cos(W))[..., None] + B[:, None] * (r * np.sin(W) * flach)[..., None]


def strahlnetz(sdf, stufen=6, weite=1.0):
    """Netz einer sternförmigen Form: Strahlen aus der Mitte bis zur Oberfläche."""
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=stufen, radius=1.0)
    d = np.array([q.co[:] for q in bm.verts])
    d /= np.linalg.norm(d, axis=1)[:, None]
    f = [[q.index for q in x.verts] for x in bm.faces]
    bm.free()
    # erster Austritt von innen, danach Halbierung
    lo = np.zeros(len(d))
    hi = np.full(len(d), weite)
    offen = np.ones(len(d), bool)
    for t in np.linspace(0, weite, 60)[1:]:
        aus = offen & (sdf(d * t) > 0)
        hi[aus] = t
        lo[aus] = t - weite / 59
        offen &= ~aus
    for _ in range(14):
        mi = (lo + hi) / 2
        innen = sdf(d * mi[:, None]) < 0
        lo = np.where(innen, mi, lo)
        hi = np.where(innen, hi, mi)
    return d * hi[:, None], f


def drehung(x=0.0, y=0.0, z=0.0):
    from mathutils import Euler
    return np.array(Euler((x, y, z)).to_matrix())


def boden(x, y):
    """Höhe des Aschehaufens (grobe Form)."""
    r = np.hypot(x, y)
    p = np.stack([x, y, np.zeros_like(x)], -1)
    h = 0.15 * np.exp(-(r / 0.36) ** 2) + 0.055 * (1 - stufe(0.45, 0.95, r))
    return h + 0.022 * rausch(p, 4.0, 3) * (1 - stufe(0.7, 0.95, r)) - 0.05 * stufe(0.82, 1.0, r)


def ausgeduennt(fein, name, ziel, tiefe=0.03):
    """Sparsames Netz: Kanten zusammenfallen lassen, Vergrabenes entfernen."""
    mod = fein.modifiers.new("d", "DECIMATE")
    mod.ratio = ziel / len(fein.data.polygons)
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    me = fein.evaluated_get(dg).to_mesh()
    v = np.array([q.co[:] for q in me.vertices])
    f = [list(p.vertices) for p in me.polygons]
    fein.evaluated_get(dg).to_mesh_clear()
    fein.modifiers.clear()
    unten = v[:, 2] < boden(v[:, 0], v[:, 1]) - tiefe
    f = [q for q in f if not all(unten[i] for i in q)]
    used = sorted({i for q in f for i in q})
    neu = {a: b for b, a in enumerate(used)}
    ob = objekt(name, v[used], [[neu[i] for i in q] for q in f], "Glutmal_Spiel")
    aktiv(ob)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(72), island_margin=0.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def aktiv(ob, *weitere):
    for o in bpy.context.view_layer.objects.selected:
        o.select_set(False)
    for o in (*weitere, ob):
        o.select_set(True)
    bpy.context.view_layer.objects.active = ob


def teil(name, fein, spar, abstand=0.02):
    TEILE.append({"name": name, "fein": fein, "spar": spar, "abstand": abstand})


# ================================================================ Material zum Backen

MAT = {}
KANAELE = {}        # Material -> {farbe, rau, metall, glut, haut, aus}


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
        t = s.k("ShaderNodeSeparateXYZ", Vector=s.P)
        s.z = t.outputs[2]
        s.r = s.m("SQRT", s.m("ADD", s.m("MULTIPLY", t.outputs[0], t.outputs[0]), s.m("MULTIPLY", t.outputs[1], t.outputs[1])))
        s.oben = s.k("ShaderNodeSeparateXYZ", Vector=geo.outputs["Normal"]).outputs[2]

    def setz(s, n, ein, wert):
        if hasattr(wert, "is_output"):
            s.nt.links.new(wert, ein)
        elif isinstance(wert, (tuple, list)):
            ein.default_value = (*wert, 1.0) if len(ein.default_value) == 4 and len(wert) == 3 else wert
        else:
            ein.default_value = wert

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
        """a -> c, b -> d, weich."""
        n = s.k("ShaderNodeMapRange", {"interpolation_type": "SMOOTHSTEP"})
        if a > b:
            a, b, c, d = b, a, d, c
        for i, w in enumerate((x, a, b, c, d)):
            s.setz(n, n.inputs[i], w)
        return n.outputs[0]

    def rausch(s, f, det=6, rau=0.55, verz=0.0):
        return s.k("ShaderNodeTexNoise", None, Vector=s.P, Scale=f, Detail=det, Roughness=rau, Distortion=verz).outputs[0]

    def risse(s, f, breit, verz=0.03):
        n = s.k("ShaderNodeTexNoise", None, Vector=s.P, Scale=9.0, Detail=5.0)
        q = s.k("ShaderNodeVectorMath", {"operation": "MULTIPLY_ADD"})
        s.nt.links.new(n.outputs[1], q.inputs[0])
        q.inputs[1].default_value = (verz * 2,) * 3
        s.nt.links.new(s.P, q.inputs[2])
        v = s.k("ShaderNodeTexVoronoi", {"feature": "DISTANCE_TO_EDGE"}, Vector=q.outputs[0], Scale=f)
        return s.rampe(v.outputs[0], breit, 0.0)

    def misch(s, a, b, t):
        n = s.k("ShaderNodeMix", {"data_type": "RGBA"})
        s.setz(n, n.inputs[0], t)
        s.setz(n, n.inputs[6], a)
        s.setz(n, n.inputs[7], b)
        return n.outputs[2]

    def glut(s, t):
        """0..1 -> dunkelrot, orange, gelb."""
        n = s.k("ShaderNodeValToRGB")
        s.setz(n, n.inputs[0], t)
        e = n.color_ramp.elements
        e[0].color = (0, 0, 0, 1)
        e[1].color = (1.0, 0.42, 0.09, 1)
        for o, c in ((0.3, (0.16, 0.012, 0.001, 1)), (0.65, (0.75, 0.12, 0.012, 1))):
            e.new(o).color = c
        return n.outputs[0]

    def fertig(s, farbe, rau, metall, glut, hoehe, staerke=1.0):
        beides = s.k("ShaderNodeCombineColor", None, Red=rau, Green=metall).outputs[0]
        bump = s.k("ShaderNodeBump", None, Height=hoehe, Distance=1.0, Strength=staerke)
        bsdf = s.k("ShaderNodeBsdfPrincipled", None, Base_Color=farbe, Roughness=rau, Metallic=metall,
                   Normal=bump.outputs[0], Emission_Color=glut, Emission_Strength=2.4)
        aus = s.k("ShaderNodeOutputMaterial")
        em = s.k("ShaderNodeEmission")
        s.nt.links.new(bsdf.outputs[0], aus.inputs[0])
        KANAELE[s.mat.name] = {"farbe": farbe, "raumetall": beides, "glut": glut, "haut": bsdf, "aus": aus, "em": em, "nt": s.nt}
        MAT[s.mat.name] = s.mat


def materialien():
    b = Bau("asche")
    gross, mittel, fein = b.rausch(6, 8, 0.6), b.rausch(38, 8, 0.65), b.rausch(150, 4)
    nah = b.rampe(b.plus(b.r, b.mal(b.plus(gross, -0.5), 0.35)), 0.46, 0.14)
    ri = b.mal(b.risse(15, 0.16), b.rampe(b.r, 0.44, 0.16), b.rampe(b.rausch(7, 3), 0.44, 0.6))
    f = b.misch((0.075, 0.07, 0.066), (0.27, 0.258, 0.245), b.rampe(b.plus(b.mal(gross, 0.7), b.mal(mittel, 0.3)), 0.36, 0.64))
    f = b.misch(f, (0.018, 0.016, 0.015), b.mal(nah, 0.85))
    f = b.misch(f, (0.46, 0.44, 0.41), b.rampe(fein, 0.6, 0.72, 0, 0.6))
    f = b.misch(f, (0.012, 0.01, 0.01), b.rampe(b.rausch(64, 3), 0.66, 0.74))
    b.fertig(f, 0.96, 0.0, b.glut(ri), b.plus(b.mal(mittel, 0.02), b.mal(fein, 0.005), b.mal(ri, -0.008)))

    b = Bau("stein")
    gross, mittel, fein = b.rausch(5, 8, 0.6), b.rausch(30, 8, 0.7), b.rausch(130, 5)
    ri = b.mal(b.risse(7, 0.035, 0.06), b.rampe(gross, 0.4, 0.55))
    f = b.misch((0.075, 0.07, 0.066), (0.205, 0.19, 0.172), b.rampe(b.plus(b.mal(gross, 0.5), b.mal(mittel, 0.5)), 0.36, 0.66))
    f = b.misch(f, (0.3, 0.285, 0.26), b.rampe(b.spitz, 0.52, 0.6, 0, 0.55))
    russ = b.rampe(b.plus(b.r, b.mal(b.plus(mittel, -0.5), 0.3)), 0.86, 0.62)
    f = b.misch(f, (0.02, 0.018, 0.017), b.mal(russ, 0.88))
    f = b.misch(f, (0.3, 0.285, 0.265), b.mal(b.rampe(b.oben, 0.6, 0.95), b.rampe(mittel, 0.5, 0.66), 0.6))
    f = b.misch(f, (0.012, 0.011, 0.01), b.mal(ri, 0.9))
    b.fertig(f, b.rampe(mittel, 0.3, 0.7, 0.78, 0.95), 0.0, (0, 0, 0), b.plus(b.mal(mittel, 0.016), b.mal(fein, 0.004), b.mal(ri, -0.01)))

    b = Bau("kohle")
    ri = b.k("ShaderNodeAttribute", {"attribute_name": "riss"}).outputs["Fac"]
    gross, mittel, fein = b.rausch(9, 6), b.rausch(48, 8, 0.65), b.rausch(170, 4)
    f = b.misch((0.010, 0.0095, 0.009), (0.036, 0.031, 0.028), b.rampe(mittel, 0.35, 0.65))
    asche = b.mal(b.rampe(b.plus(b.mal(gross, 0.6), b.mal(mittel, 0.4)), 0.5, 0.62), b.rampe(b.oben, -0.2, 0.7), b.rampe(ri, 0.6, 0.1))
    f = b.misch(f, (0.25, 0.235, 0.22), b.mal(asche, 0.8))
    heiss = b.mal(b.rampe(ri, 0.45, 1.0), b.rampe(b.rausch(17, 3), 0.36, 0.6, 0.35, 0.95), b.rampe(b.plus(b.r, b.mal(b.plus(gross, -0.5), 0.5)), 0.40, 0.08))
    b.fertig(f, b.rampe(asche, 0, 1, 0.6, 0.95), 0.0, b.glut(heiss), b.plus(b.mal(mittel, 0.008), b.mal(fein, 0.002)))

    b = Bau("knochen")
    gross, mittel, fein = b.rausch(11, 7), b.rausch(55, 8, 0.65), b.rausch(210, 4)
    ri = b.mal(b.risse(24, 0.03, 0.05), b.rampe(gross, 0.48, 0.6))
    f = b.misch((0.2, 0.135, 0.078), (0.5, 0.41, 0.285), b.rampe(b.plus(b.mal(gross, 0.6), b.mal(mittel, 0.4)), 0.36, 0.6))
    f = b.misch(f, (0.6, 0.52, 0.4), b.rampe(b.spitz, 0.52, 0.6, 0, 0.5))
    f = b.misch(f, (0.028, 0.02, 0.015), b.mal(b.rampe(b.plus(b.r, b.mal(b.plus(gross, -0.5), 0.7)), 0.52, 0.2), 0.95))
    f = b.misch(f, (0.05, 0.035, 0.024), b.rampe(b.spitz, 0.48, 0.42, 0, 0.8))
    f = b.misch(f, (0.03, 0.02, 0.014), b.mal(ri, 0.85))
    f = b.misch(f, (0.012, 0.009, 0.007), b.mal(b.k("ShaderNodeAttribute", {"attribute_name": "riss"}).outputs["Fac"], 0.95))
    b.fertig(f, b.rampe(mittel, 0.3, 0.7, 0.55, 0.85), 0.0, (0, 0, 0), b.plus(b.mal(mittel, 0.004), b.mal(fein, 0.0012), b.mal(ri, -0.003)))

    b = Bau("eisen")
    gross, mittel, fein = b.rausch(13, 8, 0.6), b.rausch(70, 8, 0.7), b.rausch(240, 4)
    rost = b.rampe(b.plus(b.mal(gross, 0.6), b.mal(mittel, 0.4)), 0.45, 0.56)
    f = b.misch((0.13, 0.125, 0.12), (0.24, 0.23, 0.215), mittel)
    f = b.misch(f, (0.42, 0.4, 0.37), b.rampe(b.spitz, 0.53, 0.62, 0, 0.8))
    f = b.misch(f, b.misch((0.04, 0.023, 0.016), (0.12, 0.052, 0.024), b.rampe(mittel, 0.38, 0.62)), rost)
    russ = b.rampe(b.plus(b.z, b.mal(b.plus(gross, -0.5), 0.4)), 0.62, 0.2)
    f = b.misch(f, (0.022, 0.018, 0.016), b.mal(russ, 0.8))
    heiss = b.mal(b.rampe(b.plus(b.z, b.mal(b.plus(gross, -0.5), 0.16)), 0.275, 0.13), b.rampe(mittel, 0.34, 0.62, 0.15, 1.0), 0.8)
    b.fertig(f, b.rampe(rost, 0, 1, 0.42, 0.86), b.m("MAXIMUM", b.rampe(rost, 0, 1, 0.9, 0.12), 0.0), b.glut(heiss),
             b.plus(b.mal(mittel, 0.0035), b.mal(fein, 0.0008), b.mal(rost, 0.0012)))

    b = Bau("leder")
    ri = b.k("ShaderNodeAttribute", {"attribute_name": "riss"}).outputs["Fac"]
    mittel, fein = b.rausch(60, 7), b.rausch(230, 4)
    f = b.misch((0.03, 0.018, 0.012), (0.105, 0.06, 0.036), b.rampe(mittel, 0.35, 0.65))
    f = b.misch(f, (0.012, 0.008, 0.006), ri)
    b.fertig(f, 0.82, 0.0, (0, 0, 0), b.plus(b.mal(mittel, 0.003), b.mal(fein, 0.001)))


# ================================================================ Teile

def haufen():
    n = 420
    r = np.linspace(0, 1, n) ** 0.8
    w = np.arange(720) / 720 * TAU

    def rand(w):
        c = np.stack([np.cos(w), np.sin(w), 0 * w], -1)
        return 0.92 + 0.07 * rausch(c, 1.7, 5)

    def fein(x, y):
        p = np.stack([x, y, 0 * x], -1)
        rr = np.hypot(x, y)
        kl = stufe(0.0, 0.5, zellen(p * 13 + 0.35 * rausch(p, 20, 9)[..., None], 4))
        return boden(x, y) + (0.017 * kl + 0.013 * fbm(p, 17, 4, 8)) * (1 - 0.6 * stufe(0.6, 0.95, rr)) - 0.012

    R, W = np.meshgrid(r[1:], w, indexing="ij")
    R = R * rand(W)
    X, Y = R * np.cos(W), R * np.sin(W)
    P = np.stack([X, Y, fein(X, Y)], -1)
    i = (np.arange(n - 2)[:, None] * 720 + np.arange(720)).ravel()
    j = (np.arange(n - 2)[:, None] * 720 + (np.arange(720) + 1) % 720).ravel()
    f = np.stack([i, i + 720, j + 720, j], 1).tolist()
    v = np.concatenate([P.reshape(-1, 3), [[0, 0, float(P[0, :, 2].mean())]]])
    f += [[len(v) - 1, q, (q + 1) % 720] for q in range(720)]
    H = objekt("Asche_fein", v, f, "Glutmal_Fein", "asche")

    rng = np.random.default_rng(4)
    pts = [(0.0, 0.0)]
    for rad, zahl in ((0.17, 6), (0.36, 9), (0.6, 11), (1.0, 15)):
        for q in range(zahl):
            a = (q + rng.uniform(-0.2, 0.2) + rad) / zahl * TAU
            rr = rad * (float(rand(np.array(a))) if rad == 1.0 else rng.uniform(0.92, 1.08))
            pts.append((rr * math.cos(a), rr * math.sin(a)))
    pv, _, pf, *_ = geometry.delaunay_2d_cdt([Vector(p) for p in pts], [], [], 0, 1e-5)
    xy = np.array([p[:] for p in pv])
    z = boden(xy[:, 0], xy[:, 1])
    tris = [t if (xy[t[1]] - xy[t[0]])[0] * (xy[t[2]] - xy[t[0]])[1] - (xy[t[1]] - xy[t[0]])[1] * (xy[t[2]] - xy[t[0]])[0] > 0 else t[::-1]
            for t in (list(q) for q in pf)]
    L = objekt("Asche", np.column_stack([xy, z]), tris, "Glutmal_Spiel", uv=[xy[i] for t in tris for i in t])
    teil("Asche", H, L, abstand=0.05)


STEINE = [  # Winkel, Abstand, Größe x/y/z, Dreiecke
    (12, 0.78, (0.17, 0.12, 0.12), 44), (50, 0.80, (0.13, 0.12, 0.15), 40), (88, 0.77, (0.19, 0.11, 0.10), 44),
    (128, 0.80, (0.14, 0.13, 0.13), 40), (166, 0.78, (0.18, 0.12, 0.17), 48), (207, 0.79, (0.13, 0.10, 0.09), 34),
    (241, 0.80, (0.17, 0.13, 0.12), 44), (322, 0.80, (0.16, 0.11, 0.14), 44), (281, 0.80, (0.11, 0.09, 0.075), 30)]


def stein(nr):
    w, ab, g, ziel = STEINE[nr]
    rng = np.random.default_rng(60 + nr)
    n = rng.normal(size=(15, 3))
    n /= np.linalg.norm(n, axis=1)[:, None]
    d = rng.uniform(0.66, 0.95, 15)
    g = np.array(g)

    def sdf(p):
        q = p / g
        a = q @ n.T - d
        k = 26.0
        return np.maximum(np.log(np.exp(np.clip(a * k, -60, 60)).sum(1)) / k, np.linalg.norm(q, axis=1) - 1.12) + 0.05 * fbm(q, 2.6, 4, nr) + 0.05 * stufe(0.12, 0.0, zellen(q * 1.3, nr))

    v, f = strahlnetz(sdf, 6, 0.32)
    a = math.radians(w)
    M = drehung(rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), a + math.pi / 2 + rng.uniform(-0.3, 0.3))
    v = v @ M.T + np.array([ab * math.cos(a), ab * math.sin(a), g[2] * 0.42])
    H = objekt("Stein%d_fein" % nr, v, f, "Glutmal_Fein", "stein")
    teil("Stein%d" % nr, H, ausgeduennt(H, "Stein%d" % nr, ziel), 0.03)


AESTE = [  # Stützpunkte, Radius
    ([(-0.60, 0.17, 0.09), (-0.30, 0.09, 0.165), (0.10, -0.05, 0.245)], 0.050),
    ([(0.25, 0.56, 0.08), (0.13, 0.28, 0.175), (-0.05, -0.05, 0.29)], 0.044),
    ([(0.58, -0.10, 0.08), (0.32, -0.02, 0.15), (0.02, 0.10, 0.215)], 0.053),
    ([(-0.32, -0.52, 0.07), (-0.17, -0.27, 0.16), (0.06, 0.02, 0.30)], 0.041),
    ([(-0.42, 0.50, 0.07), (-0.13, 0.44, 0.12), (0.18, 0.31, 0.13)], 0.036)]


def ast(nr):
    pk, r0 = AESTE[nr]
    lang = np.linalg.norm(np.subtract(pk[2], pk[0]))

    def radius(grob):
        def f(S, W):
            c = np.stack([np.cos(W), np.sin(W), S * lang / r0], -1)
            r = r0 * (1.08 - 0.3 * S) * (1 + 0.16 * rausch(c * (1, 1, 0.35), 0.9, nr))
            r = r * (0.72 + 0.28 * stufe(0, 0.16, S)) * (0.5 + 0.5 * stufe(1.0, 0.8, S))
            if grob:
                return r
            z = zellen(c * (2.3, 2.3, 1.15) + 0.22 * rausch(c, 2.5, nr + 5)[..., None], nr)
            f.riss = stufe(0.24, 0.03, z)
            return r + r0 * (0.10 - 0.24 * f.riss + 0.09 * fbm(c, 3.2, 4, nr + 9)) * stufe(0, 0.01, S)
        return f

    def bruch(S, W):
        """Schräg gesplitterte Enden."""
        c = np.stack([np.cos(W), np.sin(W), 0 * W + nr], -1)
        z = 0.055 * np.cos(W * 1 + nr) + 0.06 * rausch(c, 1.5, nr + 30)
        return z * (np.clip(1 - S / 0.16, 0, 1) - np.clip((S - 0.84) / 0.16, 0, 1))

    fr = radius(False)
    P = rohr(pk, np.linspace(0, 1, 460), 220, fr, bruch=bruch)
    v, f, _ = loft(P)
    rs = np.concatenate([fr.riss.ravel(), [0.6, 1.0]])
    H = objekt("Ast%d_fein" % nr, v, f, "Glutmal_Fein", "kohle", riss=rs)
    P = rohr(pk, [0, 0.16, 0.5, 0.84, 1], 6, radius(True), bruch=bruch)
    v, f, uv = loft(P, naht=(0,))
    L = objekt("Ast%d" % nr, v, f, "Glutmal_Spiel", uv=uv)
    teil("Ast%d" % nr, H, L, abstand=0.022)


RIPPEN = [(-0.50, -0.15, 0.27, 0.0), (-0.44, -0.27, 0.31, 0.1), (-0.36, -0.385, 0.27, -0.12), (-0.62, -0.04, 0.17, 0.25)]


def rippe(nr):
    x, y, h, neig = RIPPEN[nr]
    zur = np.array([0.82, 0.38, 0]) / 0.904       # Bogen neigt sich zur Glut
    quer = np.array([-0.38, 0.82, 0]) / 0.904
    fuss = np.array([x, y, 0.0])
    pk = [fuss + zur * 0.03 + (0, 0, -0.03), fuss - zur * 0.035 + (0, 0, h * 0.42), fuss + zur * 0.005 + quer * neig * 0.2 + (0, 0, h * 0.82),
          fuss + zur * 0.105 + quer * neig * 0.45 + (0, 0, h)]

    def radius(fein):
        def f(S, W):
            r = 0.0205 * (1 - 0.45 * S) * (0.35 + 0.65 * stufe(1.0, 0.93, S))
            if fein:
                c = np.stack([np.cos(W), np.sin(W), S * 14], -1)
                r = r * (1 + 0.12 * fbm(c, 1.4, 4, nr) - 0.22 * stufe(0.6, 1.0, np.cos(W)))
            return r
        return f

    H = objekt("Rippe%d_fein" % nr, *loft(rohr(pk, np.linspace(0, 1, 260), 72, radius(True), 0.62))[:2], "Glutmal_Fein", "knochen")
    v, f, uv = loft(rohr(pk, [0.05, 0.3, 0.55, 0.8, 1], 4, radius(False), 0.62))
    L = objekt("Rippe%d" % nr, v, f[:-8] + f[-4:], "Glutmal_Spiel", uv=uv[:-24] + uv[-12:])
    teil("Rippe%d" % nr, H, L, 0.009)


def knochen(nr):
    a, b, r0 = [((0.10, -0.62, 0.075), (0.52, -0.50, 0.085), 0.0165), ((0.40, 0.36, 0.10), (0.62, 0.10, 0.075), 0.0145)][nr]
    a, b = np.array(a), np.array(b)
    lang = np.linalg.norm(b - a)

    def radius(S, W):
        e0, e1 = np.exp(-(S * lang / 0.026) ** 2), np.exp(-((1 - S) * lang / 0.03) ** 2)
        r = r0 * (0.92 + 0.3 * (2 * S - 1) ** 2)
        r = r + r0 * (e0 * (0.75 + 0.45 * np.cos(2 * W + 0.5)) + e1 * (0.95 + 0.6 * np.cos(2 * W)))
        r = r * np.sqrt(np.clip(np.minimum(S, 1 - S) * lang / 0.016, 0.02, 1))
        c = np.stack([np.cos(W), np.sin(W), S * 16], -1)
        return r * (1 + 0.07 * fbm(c, 1.3, 4, nr + 40))

    m = (a + b) / 2 + (0, 0, 0.012)
    H = objekt("Knochen%d_fein" % nr, *loft(rohr([a, m, b], np.linspace(0, 1, 360), 110, radius))[:2], "Glutmal_Fein", "knochen")
    teil("Knochen%d" % nr, H, ausgeduennt(H, "Knochen%d" % nr, 72, 0.02), 0.012)


def schaedel():
    L = np.linalg.norm

    def ell(p, c, r):
        q = (p - c) / r
        k = L(q, axis=1)
        return k * (k - 1) / (L(q / r, axis=1) + 1e-9)

    def kap(p, a, b, r):
        a, b = np.array(a), np.array(b)
        t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        return L(p - a - t[:, None] * (b - a), axis=1) - r

    def zu(a, b, k):
        h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
        return b + (a - b) * h - k * h * (1 - h)

    def weg(a, b, k):
        return -zu(-a, b, k)

    def sdf(p):
        q = p.copy()
        q[:, 0] = np.abs(q[:, 0])
        d = ell(q, (0, 0.022, 0.036), (0.069, 0.092, 0.070))
        d = zu(d, ell(q, (0, -0.042, 0.040), (0.052, 0.040, 0.046)), 0.02)
        d = zu(d, ell(q, (0, -0.046, 0.002), (0.057, 0.036, 0.038)), 0.012)                   # Mittelgesicht
        d = zu(d, kap(q, (0.010, -0.078, 0.027), (0.047, -0.064, 0.029), 0.0088), 0.012)      # Brauen
        d = zu(d, kap(q, (0.052, -0.060, 0.022), (0.052, -0.058, -0.014), 0.0080), 0.010)     # Augenrand
        d = zu(d, kap(q, (0.032, -0.074, -0.022), (0.054, -0.050, -0.018), 0.0100), 0.010)    # Jochbein
        d = zu(d, kap(q, (0.054, -0.050, -0.018), (0.060, 0.000, -0.012), 0.0080), 0.012)
        d = zu(d, ell(q, (0, -0.056, -0.034), (0.034, 0.036, 0.036)), 0.014)                  # Oberkiefer
        d = zu(d, kap(q, (0, -0.080, 0.020), (0, -0.092, 0.004), 0.0070), 0.008)              # Nasenbein
        d = weg(d, ell(q, (0.0295, -0.088, 0.004), (0.0185, 0.034, 0.0170)), 0.004)           # Augen
        d = weg(d, ell(q, (0.0062, -0.098, -0.018), (0.0088, 0.030, 0.0150)), 0.003)          # Nase
        d = weg(d, ell(q, (0.084, -0.030, 0.020), (0.022, 0.026, 0.026)), 0.012)              # Schläfe
        w = np.arctan2(q[:, 0], -(q[:, 1] + 0.05))
        kerb = np.abs(np.mod(w / 0.235, 1.0) - 0.5)
        d = d + 0.0042 * stufe(0.36, 0.5, kerb) * stufe(-0.044, -0.052, q[:, 2]) * stufe(-0.03, -0.055, q[:, 1])   # Zähne
        d = d + 0.0022 * stufe(0.0028, 0, np.abs(q[:, 2] + 0.047)) * stufe(-0.05, -0.07, q[:, 1])
        d = d + 0.0016 * stufe(0.05, 0.0, zellen(p * 17 + 0.3 * rausch(p, 90, 3)[:, None], 6))                    # Risse
        return d + 0.0014 * fbm(p, 45, 3, 2)

    mitte = np.array([0, -0.026, 0.004])
    v, f = strahlnetz(lambda p: sdf(p + mitte), 7, 0.15)
    v = v + mitte
    # Augen- und Nasenhöhle nach hinten schwärzen
    q = np.abs(v * (1, 0, 0)) + v * (0, 1, 1)
    auge = np.abs(L((q - (0.0295, -0.088, 0.004)) / (0.0185, 0.034, 0.0170), axis=1) - 1)
    nase = np.abs(L((q - (0.0062, -0.098, -0.018)) / (0.0088, 0.030, 0.0150), axis=1) - 1)
    dunkel = np.maximum(stufe(0.25, 0.08, auge) * stufe(-0.080, -0.062, v[:, 1]), stufe(0.3, 0.1, nase) * stufe(-0.092, -0.080, v[:, 1]))
    v = v * 1.12
    M = drehung(0, 0, math.radians(34)) @ drehung(math.radians(-13), math.radians(15), 0)
    x, y = 0.30, -0.44
    v = v @ M.T + np.array([x, y, float(boden(np.array(x), np.array(y))) + 0.052])
    H = objekt("Schaedel_fein", v, f, "Glutmal_Fein", "knochen", riss=dunkel)
    teil("Schaedel", H, ausgeduennt(H, "Schaedel", 300, 0.015), abstand=0.012)


SCHWERT = (drehung(math.radians(-5), math.radians(8.5), math.radians(24)), np.array([-0.035, 0.02, 0.06]))


def ins_schwert(P):
    M, o = SCHWERT
    return P @ M.T + o


def klinge():
    lang = 0.90
    scharten = [(0.36, 0, 0.018, 0.035), (0.70, 2, 0.025, 0.045), (0.55, 2, 0.008, 0.02), (0.84, 0, 0.007, 0.02)]

    def ringe(s, u, fein):
        S, U = np.meshgrid(np.asarray(s, float), np.asarray(u, float), indexing="ij")
        q = np.mod(U, 4)
        x = np.where(q < 2, 1 - q, q - 3)                   # 1 .. -1 .. 1
        y = np.where(q < 2, 1.0, -1.0) * (1 - np.abs(x))
        b = 0.031 + 0.013 * S
        for ort, seite, tief, weit in scharten:
            if fein or tief > 0.01:
                b = b - tief * np.clip(1 - np.abs(S - ort) / weit, 0, 1) * np.clip(x * (1 if seite == 0 else -1) * 3, 0, 1)
        d = 0.0095
        X, Y = x * b, y * d
        if fein:
            p = np.stack([X * 30, Y * 30 + 5 * np.sign(y), S * 27], -1)
            X = X * (1 - 0.05 * np.abs(rausch(p, 2.2, 1)) - 0.09 * stufe(0.35, 0.8, rausch(p, 1.1, 7)) * stufe(0.6, 1, np.abs(x)))
            hohl = stufe(0.42, 0.26, np.abs(x))
            Y = np.sign(y) * np.minimum(np.abs(Y), d * 0.74) * (1 - 0.4 * hohl) + np.sign(y) * 0.0009 * fbm(p, 1.6, 4, 2) * (1 - np.abs(x) ** 4)
        w = 0.55 * (1 - S)                                  # vom Feuer verzogen
        gerade = stufe(1.0, 0.55, S)                        # am Heft wieder genau auf der Mittelachse
        ax, ay = 0.020 * np.sin(S * 5.2) * gerade, 0.012 * np.sin(S * 3.1 + 1) * gerade
        return np.stack([X * np.cos(w) - Y * np.sin(w) + ax, X * np.sin(w) + Y * np.cos(w) + ay, S * lang], -1)

    H = objekt("Klinge_fein", *loft(ins_schwert(ringe(np.linspace(0, 1, 900), np.arange(0, 4, 0.04), True)))[:2], "Glutmal_Fein", "eisen")
    s = [0.0, 0.325, 0.36, 0.395, 0.655, 0.70, 0.745, 1.0]
    v, f, uv = loft(ins_schwert(ringe(s, [0, 1, 2, 3], False)), deckel=False, naht=(0, 2))
    teil("Klinge", H, objekt("Klinge", v, f, "Glutmal_Spiel", uv=uv), abstand=0.010)


def griff():
    # Parierstange: links abgebrochen, rechts nach unten gebogen
    pk = [(-0.095, 0, 0.900), (-0.04, 0, 0.915), (0.04, 0, 0.915), (0.115, 0, 0.895), (0.155, 0, 0.850)]

    def stange(fein):
        def f(S, W):
            r = 0.0135 + 0.006 * np.exp(-((S - 0.4) / 0.13) ** 2) + 0.0055 * np.exp(-((S - 0.96) / 0.06) ** 2)
            r = r * (1 - 0.35 * stufe(0.985, 1, S))
            if fein:
                c = np.stack([np.cos(W), np.sin(W), S * 14], -1)
                r = r / np.maximum(np.abs(np.cos(W)), np.abs(np.sin(W))) ** 0.5 * 0.95 * (1 + 0.07 * fbm(c, 1.5, 4, 3))
                r = r * (1 - 0.35 * stufe(0.035, 0, S + 0.02 * rausch(c, 2.5, 4)))
            return r
        return f

    H = objekt("Parier_fein", *loft(ins_schwert(rohr(pk, np.linspace(0, 1, 340), 120, stange(True))))[:2], "Glutmal_Fein", "eisen")
    v, f, uv = loft(ins_schwert(rohr(pk, [0, 0.4, 0.75, 0.93, 1], 5, stange(False))))
    teil("Parier", H, objekt("Parier", v, f, "Glutmal_Spiel", uv=uv), abstand=0.010)

    gk = [(0, 0, 0.92), (0, 0, 1.03), (0, 0, 1.145)]

    def wickel(S, W):
        k = np.mod(S * 11 + W / TAU, 1.0)
        wickel.riss = stufe(0.14, 0.0, np.minimum(k, 1 - k))
        c = np.stack([np.cos(W), np.sin(W), S * 9], -1)
        return 0.0158 * (1.06 - 0.16 * S + 0.12 * np.sin(k * math.pi) ** 0.6 - 0.1) * (1 + 0.05 * fbm(c, 2, 3, 6))

    P = rohr(gk, np.linspace(0, 1, 420), 110, wickel)
    v, f, _ = loft(ins_schwert(P))
    H = objekt("Griff_fein", v, f, "Glutmal_Fein", "leder", riss=np.concatenate([wickel.riss.ravel(), [0, 0]]))
    v, f, uv = loft(ins_schwert(rohr(gk, [0, 1], 5, lambda S, W: 0.0168 * (1.06 - 0.16 * S))), deckel=False)
    teil("Griff", H, objekt("Griff", v, f, "Glutmal_Spiel", uv=uv), abstand=0.008)

    kk = [(0, 0, 1.140), (0, 0, 1.168), (0, 0, 1.200)]

    def knauf(fein):
        def f(S, W):
            r = np.interp(S, [0, 0.12, 0.55, 0.85, 1], [0.016, 0.022, 0.031, 0.024, 0.012])
            if fein:
                c = np.stack([np.cos(W), np.sin(W), S * 2], -1)
                r = r * (1 - 0.13 * np.abs(np.cos(W * 3)) ** 6) * (1 + 0.05 * fbm(c, 2, 4, 8))
            return r
        return f

    H = objekt("Knauf_fein", *loft(ins_schwert(rohr(kk, np.linspace(0, 1, 160), 200, knauf(True))))[:2], "Glutmal_Fein", "eisen")
    v, f, uv = loft(ins_schwert(rohr(kk, [0, 0.55, 1], 6, knauf(False))))
    teil("Knauf", H, objekt("Knauf", v, f[:-12] + f[-6:], "Glutmal_Spiel", uv=uv[:-36] + uv[-18:]), abstand=0.008)


def krone():
    """Die geborstene Aschenkrone, um die Klinge in die Glut gesunken."""
    zacken, bogen = 7, math.radians(318)
    R = 0.150
    M = drehung(math.radians(15), math.radians(-13), math.radians(-150))
    o = np.array([0.0, -0.01, 0.205])
    hoch = [0.085, 0.112, 0.07, 0.125, 0.045, 0.108, 0.082]      # eine Zacke ist abgebrochen

    def ringe(t, u, fein):
        """t: Lauf 0..7 entlang der Zacken, u: Umlauf im Querschnitt 0..4 (außen, oben, innen, unten)."""
        T, U = np.meshgrid(np.asarray(t, float), np.asarray(u, float), indexing="ij")
        i = np.clip(T.astype(int), 0, zacken - 1)
        k = np.clip(1 - np.abs(T - i - 0.5) * 2, 0, 1)
        spitze = np.array(hoch)[i] * np.interp(k, [0, 0.45, 1], [0, 0.38, 1])
        h = 0.052 + spitze
        q = np.mod(U, 4)
        auf = np.interp(q, [0, 1, 2, 3, 4], [0, 1, 1, 0, 0])    # Höhe im Querschnitt
        innen = np.interp(q, [0, 1, 2, 3, 4], [0, 0, 1, 1, 0])
        z = auf * h
        dick = 0.0095 * (1 - 0.5 * z / 0.18)
        r = R + 0.16 * z + 0.5 * z * z - innen * dick
        w = T / zacken * bogen
        if fein:
            c = np.stack([np.cos(w) * 5, np.sin(w) * 5, z * 34], -1)
            leiste = stufe(0.004, 0, np.abs(z - 0.010) - 0.004) + stufe(0.004, 0, np.abs(z - 0.043) - 0.0035)
            niet = stufe(0.0085, 0.006, np.hypot((T - i - 0.5) * R * bogen / zacken, z - 0.0265))
            aussen = np.where(q < 1, 1.0, 0.0)
            r = r + aussen * (0.0028 * leiste + 0.0045 * niet) + 0.0014 * fbm(c, 1.5, 4, 12)
        return np.stack([r * np.cos(w), r * np.sin(w), z], -1) @ M.T + o

    u = np.concatenate([np.linspace(0, 1, 90, False), np.linspace(1, 2, 8, False), np.linspace(2, 3, 60, False), np.linspace(3, 4, 6, False)])
    H = objekt("Krone_fein", *loft(ringe(np.linspace(0, zacken, 1500), u, True))[:2], "Glutmal_Fein", "eisen")
    t = sorted({q + d for q in range(zacken) for d in (0, 0.225, 0.5, 0.775)} | {zacken})
    P = ringe(t, [0, 1, 2, 3], False)
    n, m = P.shape[:2]
    # Die Schneide oben ist im Spielnetz nur eine Kante, unten liegt nichts Sichtbares.
    A = P[:, [0, 1, 3]].copy()
    A[:, 1] = (P[:, 1] + P[:, 2]) / 2
    v, f, uv = loft(A, deckel=False, naht=(0, 1, 2))
    f = f[:2 * (n - 1)]
    teil("Krone", H, objekt("Krone", v, f, "Glutmal_Spiel", uv=uv[:8 * (n - 1)]), abstand=0.010)


# ================================================================ Zusammensetzen und Backen

def zusammen():
    """Alle Spielnetze in einem UV-Raum anordnen."""
    obs = [t["spar"] for t in TEILE]
    import bmesh
    for o in obs:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY")
        bm.to_mesh(o.data)
        bm.free()
        o.data.shade_smooth()
        o.data.set_sharp_from_angle(angle=math.radians(64))
    aktiv(obs[0], *obs[1:])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.context.scene.tool_settings.use_uv_select_sync = True
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin_method="ADD", margin=0.0022, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")


BILD = {}


def backen_start():
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.use_denoising = False
    sc.cycles.use_adaptive_sampling = False
    zielmat = bpy.data.materials.new("Backziel")
    zielmat.use_nodes = True
    n = zielmat.node_tree.nodes.new("ShaderNodeTexImage")
    zielmat.node_tree.nodes.active = n
    BILD["knoten"] = n
    for k in ("farbe", "raumetall", "glut", "normal", "ao"):
        im = bpy.data.images.new("back_" + k, GROESSE, GROESSE, alpha=True, float_buffer=True)
        im.colorspace_settings.name = "Non-Color"
        im.generated_color = (0, 0, 0, 0)
        BILD[k] = im
    for t in TEILE:
        t["spar"].data.materials.clear()
        t["spar"].data.materials.append(zielmat)
    if sc.world is None:
        sc.world = bpy.data.worlds.new("Welt")
    sc.world.light_settings.distance = 0.22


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
            em.inputs[0].default_value = (*w, 1) if isinstance(w, tuple) else (w, w, w, 1)
        nt.links.new(em.outputs[0], aus.inputs[0])
    BILD["knoten"].image = BILD[kanal]
    sc.cycles.samples = PROBEN_AO if kanal == "ao" else 6
    typ = {"normal": "NORMAL", "ao": "AO"}.get(kanal, "EMIT")
    # Verschattung: die übrigen Teile werfen Schatten, dafür genügen ihre sparsamen Netze.
    for t in TEILE:
        t["fein"].hide_render = True
        t["spar"].hide_render = kanal != "ao"
    for t in TEILE:
        t["fein"].hide_render = t["spar"].hide_render = False
        aktiv(t["spar"], t["fein"])
        bpy.ops.object.bake(type=typ, use_selected_to_active=True, use_cage=True, cage_extrusion=t["abstand"],
                            max_ray_distance=t["abstand"] * 2.6, margin=0, use_clear=False, normal_space="TANGENT")
        t["fein"].hide_render = True
        t["spar"].hide_render = kanal != "ao"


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
    roh = {k: _lies(BILD[k]) for k in ("farbe", "raumetall", "glut", "normal", "ao")}
    treffer = np.linalg.norm(roh["normal"][..., :3], axis=2) > 0.1
    d = {k: _fuellen(v[..., :3], treffer) for k, v in roh.items()}
    ao = d["ao"][..., :1]
    ao = (ao + sum(np.roll(ao, s, a) for s in (1, -1) for a in (0, 1))) / 5      # Körnung glätten
    farbe = d["farbe"] * (0.5 + 0.5 * ao)
    BILD["f"] = _bild("glutmal_farbe", _srgb(farbe), "sRGB", ".jpg")
    BILD["o"] = _bild("glutmal_orm", np.concatenate([ao, d["raumetall"][..., :2]], 2), "Non-Color", ".jpg")
    BILD["g"] = _bild("glutmal_glut", _srgb(d["glut"]), "sRGB", ".jpg")
    BILD["n"] = _bild("glutmal_normal", d["normal"], "Non-Color", ".png")


def spielmaterial():
    m = bpy.data.materials.new("glutmal")
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]

    def bild(k, y):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = BILD[k]
        n.location = (-700, y)
        return n
    f, o, g, n = bild("f", 500), bild("o", 200), bild("g", -100), bild("n", -400)
    tr = nt.nodes.new("ShaderNodeSeparateColor")
    tr.location = (-350, 200)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.location = (-350, -400)
    L = nt.links.new
    L(f.outputs[0], b.inputs["Base Color"])
    L(o.outputs[0], tr.inputs[0])
    L(tr.outputs[1], b.inputs["Roughness"])
    L(tr.outputs[2], b.inputs["Metallic"])
    L(g.outputs[0], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = 2.4
    L(n.outputs[0], nm.inputs[1])
    L(nm.outputs[0], b.inputs["Normal"])
    # Verschattung für den glTF-Export
    grp = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree")
    grp.interface.new_socket("Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
    gn = nt.nodes.new("ShaderNodeGroup")
    gn.node_tree = grp
    gn.location = (0, -500)
    L(tr.outputs[0], gn.inputs[0])
    return m


def abschluss():
    m = spielmaterial()
    obs = [t["spar"] for t in TEILE]
    for o in obs:
        o.hide_render = False
        o.data.materials.clear()
        o.data.materials.append(m)
    aktiv(obs[0], *obs[1:])
    bpy.ops.object.join()
    ob = obs[0]
    ob.name = ob.data.name = "glutmal"
    for t in TEILE:
        t["fein"].hide_render = True
    # Backhilfen entfernen, übrig bleibt nur das Spielmodell
    fein = bpy.data.collections["Glutmal_Fein"]
    for o in list(fein.objects):
        bpy.data.objects.remove(o)
    bpy.data.collections.remove(fein)
    bpy.data.collections["Glutmal_Spiel"].name = "Glutmal"
    bpy.data.materials.remove(bpy.data.materials["Backziel"])
    for k in list(KANAELE):
        bpy.data.materials.remove(bpy.data.materials[k])
    for im in list(bpy.data.images):
        if im.name.startswith("back_"):
            bpy.data.images.remove(im)
    aktiv(ob)
    print("GLUTMAL Dreiecke:", len(ob.data.polygons), "Ecken:", len(ob.data.vertices),
          "Maße:", [round(q, 3) for q in ob.dimensions], "Boden:", round(min(q.co.z for q in ob.data.vertices), 3))
    # Im Spiel liegen die Texturen einzeln daneben, zum Weitergeben ist eine Datei bequemer.
    endung, art = (".gltf", "GLTF_SEPARATE") if IM_SPIEL else (".glb", "GLB")
    bpy.ops.export_scene.gltf(filepath=os.path.join(ZIEL, "glutmal" + endung), export_format=art, use_selection=True,
                              export_tangents=False, export_image_format="AUTO", export_yup=True, export_animations=False)


def licht():
    """Vorschaulicht in eigener Sammlung (gehört nicht zum Modell)."""
    c = sammlung("Vorschau")
    sc = bpy.context.scene

    def lampe(name, typ, ort, energie, farbe, groesse, ziel=(0, 0, 0.4)):
        l = bpy.data.lights.new(name, typ)
        l.energy, l.color = energie, farbe
        if typ == "AREA":
            l.size = groesse
        else:
            l.shadow_soft_size = groesse
        o = bpy.data.objects.new(name, l)
        o.location = ort
        o.rotation_euler = (Vector(ziel) - Vector(ort)).to_track_quat("-Z", "Y").to_euler()
        c.objects.link(o)
    lampe("Mondlicht", "AREA", (-2.6, 1.6, 3.2), 90, (0.62, 0.74, 1.0), 1.2)
    lampe("Himmel", "AREA", (1.5, -3.0, 2.8), 32, (0.8, 0.85, 1.0), 3.0)
    lampe("Glutschein", "POINT", (0.05, -0.10, 0.62), 11, (1.0, 0.45, 0.14), 0.14)
    kam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
    kam.data.lens = 50
    kam.location = (1.45, -2.75, 1.35)
    kam.rotation_euler = (Vector((0, 0, 0.42)) - kam.location).to_track_quat("-Z", "Y").to_euler()
    c.objects.link(kam)
    sc.camera = kam
    w = sc.world
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.012, 0.014, 0.018, 1)
    sc.view_settings.view_transform = "AgX"


def speichern():
    if IM_SPIEL:        # Godot würde eine .blend im Projekt selbst importieren wollen
        return
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ZIEL, "glutmal.blend"), compress=True)


# ================================================================ Ablauf

def leeren():
    for d in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.collections, bpy.data.lights, bpy.data.cameras):
        for x in list(d):
            d.remove(x)


SCHRITTE = [("Aufräumen", leeren), ("Materialien", materialien), ("Asche", haufen)]
SCHRITTE += [("Stein %d" % (i + 1), lambda i=i: stein(i)) for i in range(len(STEINE))]
SCHRITTE += [("Ast %d" % (i + 1), lambda i=i: ast(i)) for i in range(len(AESTE))]
SCHRITTE += [("Rippe %d" % (i + 1), lambda i=i: rippe(i)) for i in range(len(RIPPEN))]
SCHRITTE += [("Knochen", lambda: knochen(0)), ("Knochen", lambda: knochen(1)), ("Schädel", schaedel),
             ("Klinge", klinge), ("Griff", griff), ("Krone", krone), ("UV anordnen", zusammen), ("Backen vorbereiten", backen_start)]
SCHRITTE += [("Backen: " + k, lambda k=k: backen(k)) for k in ("normal", "farbe", "raumetall", "glut", "ao")]
SCHRITTE += [("Texturen", texturen), ("Zusammenfügen und Export", abschluss), ("Licht", licht), ("Speichern", speichern)]


def _ansicht(shading):
    for w in bpy.context.window_manager.windows:
        for a in w.screen.areas:
            if a.type == "VIEW_3D":
                sp = a.spaces.active
                sp.shading.type = shading
                sp.overlay.show_relationship_lines = False
                r = sp.region_3d
                r.view_perspective = "PERSP"
                r.view_location = (0, 0, 0.42)
                r.view_distance = 3.2
                r.view_rotation = (Vector((0, 0, 0.42)) - Vector((1.45, -2.75, 1.45))).to_track_quat("-Z", "Y")


def _live():
    """Ein Schritt je Aufruf, damit das Fenster dazwischen neu zeichnet."""
    i = _live.i
    if i >= len(SCHRITTE):
        _ansicht("RENDERED")
        bpy.context.scene.render.engine = "BLENDER_EEVEE"
        return None
    name, fn = SCHRITTE[i]
    print("[%d/%d] %s" % (i + 1, len(SCHRITTE), name))
    if name == "UV anordnen":
        for t in TEILE:
            t["spar"].hide_set(False)
    fn()
    if i < [n for n, _ in SCHRITTE].index("UV anordnen"):
        for t in TEILE:                 # beim Aufbau nur die feinen Teile zeigen
            t["spar"].hide_set(True)
    if i == 0:
        _ansicht("SOLID")
    _live.i += 1
    return 0.5


if bpy.app.background:
    import time
    for name, fn in SCHRITTE:
        t0 = time.time()
        fn()
        print("%-26s %.1f s" % (name, time.time() - t0), flush=True)
else:
    _live.i = 0
    bpy.app.timers.register(_live, first_interval=0.5)
