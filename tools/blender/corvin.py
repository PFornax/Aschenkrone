"""Corvin, der Aschenprinz -> assets/models/corvin.glb

Aufruf:  python3 tools/blender/corvin.py

Alle Teile sind an das Skelett der Grundfigur (UAL1) gebunden und werden im Spiel
wie Rüstungsteile über Lib.armor_piece() angezogen.
Achsen wie im Modell: y hoch, z vorne, +x = Corvins linke Seite.

cv_*  Phase 1: verkohlter Prinz, halb vergoldete Maske, zerbrochene Sonnenkrone
cv2_* Phase 2: die Maske ist weg, die Strahlen wachsen als Hörner und Rückenkranz
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
from meshkit import *

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


# ------------------------------------------------------------ Grundfigur

class Koerper:
    def __init__(self):
        bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "anim", "UAL1.glb"))
        self.arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
        me = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
        M = me.matrix_world
        g = lambda p: Vector((p.x, p.z, -p.y))
        self.P = [g(M @ v.co) for v in me.data.vertices]
        N = M.to_3x3()
        self.N = [g((N @ v.normal).normalized()) for v in me.data.vertices]
        me.data.calc_loop_triangles()
        self.T = [tuple(t.vertices) for t in me.data.loop_triangles]
        names = [x.name for x in me.vertex_groups]
        self.W = []
        for v in me.data.vertices:
            gs = sorted(((x.weight, names[x.group]) for x in v.groups), reverse=True)[:4]
            s = sum(w for w, _ in gs) or 1.0
            self.W.append({n: w / s for w, n in gs})
        self.bvh = BVHTree.FromPolygons(self.P, self.T)
        self.kd = KDTree(len(self.P))
        for i, p in enumerate(self.P):
            self.kd.insert(p, i)
        self.kd.balance()
        self.bone = {b.name: np.array(g(self.arm.matrix_world @ b.head_local)) for b in self.arm.data.bones}
        for o in list(bpy.data.objects):
            if o is not self.arm:
                bpy.data.objects.remove(o)
        for a in list(bpy.data.actions):
            bpy.data.actions.remove(a)
        for m in list(bpy.data.materials):
            bpy.data.materials.remove(m)
        self.arm.animation_data_clear()

    def gewicht(self, p, k=6):
        """Knochengewichte aus den nächsten Punkten der Grundfigur."""
        out = {}
        for _, i, d in self.kd.find_n(Vector(p), k):
            q = 1.0 / (d * d + 1e-5)
            for n, w in self.W[i].items():
                out[n] = out.get(n, 0.0) + w * q
        best = sorted(out.items(), key=lambda x: -x[1])[:4]
        s = sum(w for _, w in best)
        return {n: w / s for n, w in best}

    def radius(self, c, d, rmax):
        """Abstand der äußersten Körperfläche vom Achsenpunkt c in Richtung d."""
        o = Vector(c)
        d = Vector(d).normalized()
        best, weg = 0.0, 0.0
        for _ in range(6):
            h = self.bvh.ray_cast(o + d * weg, d, rmax - weg)
            if h[0] is None:
                break
            best = (h[0] - o).length
            weg = best + 0.0015
        return best


K = None


def teil(name, bau, sharp=38.0, ao=0.6):
    ob = bau.object(name, sharp=sharp, uv=3.0, ao=ao, ao_dist=0.07)
    ob.parent = K.arm
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = K.arm
    return ob


class Stueck(Bau):
    """Bau mit Gewichten: fest (dict), Funktion(p) oder von der Grundfigur."""

    def mit(self, w):
        b = self

        class C:
            def __enter__(s):
                s.alt = b.bones
                b.bones = K.gewicht if w is None else w

            def __exit__(s, *a):
                b.bones = s.alt
        return C()


def russ(staerke=0.55, f=16.0, seed=1.0):
    """Scheitelfarbe: fleckiger Ruß."""
    def t(p):
        n = noise1(p[0] * f + p[1] * f * 0.7, seed) * 0.6 + noise1(p[1] * f * 1.9 + p[2] * f, seed + 3) * 0.4
        return 1.0 - staerke * float(smooth(-0.35, 0.55, n))
    return t


# ------------------------------------------------------------ Schalen

def achse_y(x=0.0, z=-0.015):
    return lambda v: (np.array((x, v, z)), np.array((1.0, 0, 0)), np.array((0, 0, 1.0)))


def achse_arm(seite):
    # Winkel 0 = vorne, pi/2 = oben
    return lambda v: (np.array((seite * v, 1.442, -0.068)), np.array((0, 0, 1.0)), np.array((0, 1.0, 0)))


def schale(b, achse, v0, v1, a0, a1, nv, na, off, th, mat, rmax=0.2, rand=None, tint=1.0, rmin=0.02, glatt=2):
    """Platte, die der Körperform folgt. off(u, a) Abstand zur Haut, rand(a) -> (du0, du1)
    ausgefranste Kanten. mat: Name oder fn(u, a, punkt). Liefert das Außengitter."""
    voll = abs(a1 - a0 - TAU) < 1e-6
    cols = na if voll else na + 1
    R = np.zeros((nv + 1, cols))
    V0 = np.zeros((nv + 1, cols))
    A = np.array([a0 + (a1 - a0) * j / na for j in range(cols)])
    for j, a in enumerate(A):
        lo, hi = v0, v1
        if rand:
            d0, d1 = rand(a)
            lo, hi = v0 + d0, v1 + d1
        for i in range(nv + 1):
            v = lerp(lo, hi, i / nv)
            V0[i, j] = v
            c, e1, e2 = achse(v)
            d = e1 * math.cos(a) + e2 * math.sin(a)
            R[i, j] = max(K.radius(c, d, rmax), rmin)
    for _ in range(glatt):
        Q = R.copy()
        for i in range(nv + 1):
            for j in range(cols):
                nb = [Q[max(0, i - 1), j], Q[min(nv, i + 1), j],
                      Q[i, (j - 1) % cols if voll else max(0, j - 1)], Q[i, (j + 1) % cols if voll else min(cols - 1, j + 1)]]
                # nur anheben: die Platte darf nie unter die Haut rutschen
                R[i, j] = max(Q[i, j], (Q[i, j] * 2 + sum(nb)) / 6)
    aus = np.zeros((nv + 1, cols, 3))
    inn = np.zeros((nv + 1, cols, 3))
    for i in range(nv + 1):
        for j, a in enumerate(A):
            c, e1, e2 = achse(V0[i, j])
            d = e1 * math.cos(a) + e2 * math.sin(a)
            o = off(i / nv, a) if callable(off) else off
            aus[i, j] = c + d * (R[i, j] + o + th)
            inn[i, j] = c + d * (R[i, j] + o)
    verts = np.vstack([aus.reshape(-1, 3), inn.reshape(-1, 3)])
    n = (nv + 1) * cols
    idx = lambda s, i, j: s * n + i * cols + j % cols
    faces, mats = [], []
    mf = (lambda i, j: mat((i + 0.5) / nv, a0 + (a1 - a0) * (j + 0.5) / na, aus[i, j])) if callable(mat) else (lambda i, j: mat)
    for i in range(nv):
        for j in range(cols if voll else cols - 1):
            faces.append([idx(0, i, j), idx(0, i, j + 1), idx(0, i + 1, j + 1), idx(0, i + 1, j)])
            mats.append(mf(i, j))
            faces.append([idx(1, i, j), idx(1, i + 1, j), idx(1, i + 1, j + 1), idx(1, i, j + 1)])
            mats.append(mf(i, j))
    for j in range(cols if voll else cols - 1):
        for i, ii in ((0, 0), (nv, nv - 1)):
            faces.append([idx(0, i, j), idx(1, i, j), idx(1, i, j + 1), idx(0, i, j + 1)])
            mats.append(mf(ii, j))
    if not voll:
        for j, jj in ((0, 0), (cols - 1, cols - 2)):
            for i in range(nv):
                faces.append([idx(0, i, j), idx(0, i + 1, j), idx(1, i + 1, j), idx(1, i, j)])
                mats.append(mf(i, jj))
    b.add(verts, faces, mats, tint)
    return aus


def saum(b, g, i, r, mat, tint=1.0, voll=False):
    """Wulst entlang einer Gitterreihe."""
    p = g[i]
    b.tube(p, r, 5, mat, closed=voll, tint=tint, ref=(0, 1, 0) if abs(p[1][1] - p[0][1]) < 0.02 else (0, 0, 1))


def haut(b, maske, off, mat, tint=1.0):
    """Teile der Grundfigur entlang der Normalen aufgebläht (Handschuhe, Stiefel)."""
    keep = [t for t in K.T if all(maske(K.P[i]) for i in t)]
    ids = sorted({i for t in keep for i in t})
    neu = {i: n for n, i in enumerate(ids)}
    v = [np.array(K.P[i]) + np.array(K.N[i]) * (off(K.P[i]) if callable(off) else off) for i in ids]
    b.add(v, [[neu[i] for i in t] for t in keep], mat, tint)


def riss_auf(b, achse, punkte, off, w, mat="cv_glow", rmax=0.2, n=5):
    """Glutriss auf der Körperform: punkte = [(v, winkel), ...]."""
    pts, nrm = [], []
    for k in range(len(punkte) - 1):
        for s in range(n):
            u = s / n
            v = lerp(punkte[k][0], punkte[k + 1][0], u)
            a = lerp(punkte[k][1], punkte[k + 1][1], u)
            c, e1, e2 = achse(v)
            d = e1 * math.cos(a) + e2 * math.sin(a)
            pts.append(c + d * (K.radius(c, d, rmax) + off))
            nrm.append(d)
    breit = [w * math.sin(math.pi * (0.1 + 0.8 * i / max(1, len(pts) - 1))) for i in range(len(pts))]
    b.strip(pts, np.array(nrm), breit, w * 0.5, mat)


def zickzack(v0, v1, a0, a1, n, amp, seed):
    return [(lerp(v0, v1, i / n), lerp(a0, a1, i / n) + (hsh(i, seed) - 0.5) * 2 * amp) for i in range(n + 1)]


def stachel(b, pfad, r, mat, n=4, flach=0.45, tint=1.0, ref=(0, 0, 1), m=14):
    p = curve(pfad, m)
    b.tube(p, lambda u: r * (1.0 - u ** 1.6) * (1.0 + 0.25 * math.sin(u * math.pi)) + 0.0006, n, mat, flat=flach, ref=ref, tint=tint)


def klaue(b, seite, laenge, r, mat, spitzmat):
    """Krallen an allen Fingerspitzen, jeweils an den letzten Fingerknochen gebunden."""
    s = "l" if seite > 0 else "r"
    for f in ("thumb", "index", "middle", "ring", "pinky"):
        a, c = K.bone.get("%s_03_%s" % (f, s)), K.bone.get("%s_04_leaf_%s" % (f, s))
        if a is None or c is None:
            continue
        d = (c - a) / np.linalg.norm(c - a)
        unten = np.array((0, -1.0, 0))
        with b.mit({"%s_03_%s" % (f, s): 1.0}):
            start = c - d * 0.02
            pfad = [start, start + d * laenge * 0.45 + unten * laenge * 0.04, start + d * laenge * 0.8 + unten * laenge * 0.2, start + d * laenge + unten * laenge * 0.45]
            p = curve(pfad, 9)
            b.tube(p, lambda u: r * (1 - u) + 0.0006, 6, mat, ref=(0, 1, 0))
            b.tube(p[4:], lambda u: r * 0.6 * (1 - u) + 0.0009, 5, spitzmat, ref=(0, 1, 0))


# ------------------------------------------------------------ Phase 1: Teile

def t_torso():
    b = Stueck()
    ach = achse_y()
    vorn = math.pi / 2
    spalt = keys([(1.09, 0.04), (1.18, 0.2), (1.3, 0.52), (1.4, 0.34), (1.47, 0.1)])
    with b.mit(None):
        # Unterzeug: verkohltes Leder
        schale(b, ach, 1.0, 1.5, 0, TAU, 14, 36, 0.001, 0.004, "cv_skin", rmax=0.19)
        # Glut im aufgebrochenen Brustkorb
        schale(b, ach, 1.13, 1.45, vorn - 0.5, vorn + 0.5, 10, 10, lambda u, a: 0.006, 0.002,
               lambda u, a, p: "cv_glow" if abs(a - vorn) < 0.2 + 0.16 * noise1(u * 9, 3) and 0.2 < u < 0.9 else "ember_dim",
               tint=lambda p: 0.55 + 0.45 * noise1(p[1] * 60 + p[0] * 90, 5))

        # Kürass: zwei Hälften, links vergoldet, rechts verkohlt
        def plattenmat(u, a, p):
            gold = math.cos(a) > 0.12 * noise1(p[1] * 25, 4) - 0.05
            return "cv_gold" if gold else "cv_char"

        for seite in (1, -1):
            nv, na = 14, 18
            # Gitter je Höhe neu: Spaltweite hängt von der Höhe ab
            aus = np.zeros((nv + 1, na + 1, 3))
            inn = np.zeros((nv + 1, na + 1, 3))
            for i in range(nv + 1):
                y = lerp(1.12, 1.47, i / nv)
                for j in range(na + 1):
                    u = j / na
                    g = float(spalt(y)) + 0.05 * noise1(y * 80, seite + 5) * (1 - u)
                    a = vorn - seite * lerp(g, math.pi, u)
                    c, e1, e2 = ach(y)
                    d = e1 * math.cos(a) + e2 * math.sin(a)
                    r = max(K.radius(c, d, 0.185), 0.1)
                    kiel = 0.014 * max(0, 1 - u * 5) + 0.006 * math.exp(-((y - 1.34) / 0.08) ** 2)
                    aus[i, j] = c + d * (r + 0.024 + kiel)
                    inn[i, j] = c + d * (r + 0.011)
            rows = [list(aus[i]) + list(inn[i][::-1]) for i in range(nv + 1)]
            b.loft(rows, lambda i, j: plattenmat((i + .5) / nv, vorn - seite * (j / na) * math.pi, aus[i, min(j, na)]) if j < na else "cv_char", tint=russ(0.75, 17, seite + 2))
            b.tube(aus[:, 0], 0.0075, 6, "cv_gold_dark", ref=(0, 0, 1))
            b.tube(aus[0], 0.007, 5, "cv_gold_dark", ref=(0, 1, 0))
            b.tube(aus[-1], 0.008, 5, "cv_gold_dark", ref=(0, 1, 0))
        # Rippen über der Glut
        for k, y in enumerate((1.19, 1.245, 1.3, 1.355, 1.405)):
            g = float(spalt(y))
            pts = []
            for j in range(9):
                u = j / 8 * 2 - 1
                a = vorn + u * (g + 0.06)
                c, e1, e2 = ach(y)
                d = e1 * math.cos(a) + e2 * math.sin(a)
                r = K.radius(c, d, 0.185) + 0.02 + 0.004 * (1 - u * u)
                p = c + d * r
                p[1] += 0.022 * (abs(u) - 0.5) * (1 if k % 2 else 0.6)
                pts.append(p)
            halb = pts[:4] if k == 2 else pts      # eine Rippe ist gebrochen
            b.tube(halb, lambda u: 0.0085 - 0.002 * math.sin(u * math.pi), 6, "cv_char", flat=0.6, ref=(0, 1, 0))
        # Bauchreifen
        for k, y in enumerate((1.02, 1.062, 1.104)):
            g = schale(b, ach, y, y + 0.052, 0, TAU, 2, 40, 0.012 + k * 0.001, 0.008, "cv_char", rmax=0.185,
                       rand=lambda a, k=k: (-0.008 * max(0, noise1(a * 7, k)), 0), tint=russ(0.4, 25, k))
            saum(b, g, 0, 0.0038, "cv_gold_dark", voll=True, tint=russ(0.7, 30, k))
        # Glutrisse im Rücken und an den Flanken
        for k, (a0, a1) in enumerate(((-1.6, -1.1), (-2.0, -2.5), (-1.2, -0.3), (3.6, 3.2))):
            riss_auf(b, ach, zickzack(1.16, 1.42, a0, a1, 6, 0.2, k + 4), 0.027, 0.0038, rmax=0.185)
        # verbrannte Halssehnen und Halsberge
        for k, a in enumerate((0.5, 1.1, 1.45, 1.7, 2.05, 2.65)):
            pts = []
            for i in range(6):
                u = i / 5
                y = lerp(1.6, 1.475, u)
                q = vorn + (a - vorn) * (0.7 + 0.5 * u)
                c = np.array((0.0, y, -0.005))
                d = np.array((math.cos(q), 0, math.sin(q)))
                pts.append(c + d * (K.radius(c, d, 0.09 if y > 1.5 else 0.11) + 0.004))
            b.tube(pts, lambda u: 0.006 + 0.004 * u, 5, "ember_dim" if k in (1, 4) else "cv_char")
        hals2 = lambda v: (np.array((0.0, v, -0.005)), np.array((1.0, 0, 0)), np.array((0, 0, 1.0)))
        g = schale(b, hals2, 1.455, 1.515, 0, TAU, 4, 28, lambda u, a: 0.016 - 0.008 * u, 0.008, "cv_gold_dark", rmax=0.12, rmin=0.062, tint=russ(0.6, 33, 2))
        saum(b, g, -1, 0.005, "cv_gold", voll=True, tint=russ(0.6, 33, 3))
        # hoher, zerfressener Kragen
        hals = lambda v: (np.array((0.0, v, -0.03)), np.array((1.0, 0, 0)), np.array((0, 0, 1.0)))
        g = schale(b, hals, 1.47, 1.585, vorn + 0.75, vorn + TAU - 0.75, 6, 28, lambda u, a: 0.022 + 0.04 * u * u, 0.009,
                   lambda u, a, p: "cv_gold" if math.cos(a) > 0.2 else "cv_char", rmax=0.12, rmin=0.07,
                   rand=lambda a: (0, 0.02 * noise1(a * 5, 2) + 0.045 * max(0, -math.sin(a)) - 0.02), tint=russ(0.6, 22, 7))
        saum(b, g, -1, 0.0065, "cv_gold_dark")
    return teil("cv_torso", b)


def t_schulter():
    b = Stueck()
    mitte_ = np.array((0.21, 1.452, -0.062))

    def kuppel(cx, rx, ry, rz, a0, a1, mat, w, seed, kipp):
        nu, nv = 10, 18
        rows_o, rows_i = [], []
        for i in range(nu + 1):
            u = i / nu
            x = lerp(-1, 1, u)
            ro, ri = [], []
            for j in range(nv + 1):
                a = lerp(a0, a1, j / nv)
                k = 1.0 - 0.18 * x * x
                p = np.array((cx + x * rx, math.sin(a) * ry * k, math.cos(a) * rz * k))
                if j in (0, nv):
                    p[1] -= 0.014 * max(0, noise1(u * 9, seed + j))
                if i == nu:
                    p[1] -= 0.012 * max(0, noise1(j * 0.9, seed))
                R = rot((0, 0, 1), kipp)
                q = R @ (p - np.array((cx, 0, 0))) + np.array((cx, 0, 0))
                ro.append(q + mitte_)
                ri.append(R @ (p * np.array((1, 0.86, 0.86)) - np.array((cx, 0, 0))) + np.array((cx, 0, 0)) + mitte_)
            rows_o.append(ro)
            rows_i.append(ri)
        rows = [o + i[::-1] for o, i in zip(rows_o, rows_i)]
        with b.mit(w):
            b.loft(rows, mat, tint=russ(0.72, 19, seed))
            for i in (0, nu):
                b.tube(np.array(rows_o[i]), 0.008, 6, "cv_gold_dark", ref=(1, 0, 0))

    kuppel(0.0, 0.085, 0.118, 0.13, -0.25, math.pi + 0.25, "cv_gold", {"upperarm_l": 0.55, "clavicle_l": 0.45}, 1, -0.12)
    kuppel(0.082, 0.062, 0.1, 0.112, -0.15, math.pi + 0.15, "cv_char", {"upperarm_l": 0.85, "clavicle_l": 0.15}, 2, -0.3)
    kuppel(0.142, 0.05, 0.085, 0.094, 0.0, math.pi, "cv_gold", {"upperarm_l": 1.0}, 3, -0.42)
    # Strahlenkranz der Schulter: der Sonnenprinz, den niemand ansah
    with b.mit({"clavicle_l": 0.75, "spine_03": 0.25}):
        for k, (x, hoch, aus, z, r) in enumerate(((-0.05, 0.19, 0.03, -0.05, 0.024), (0.0, 0.31, 0.085, -0.04, 0.032), (0.05, 0.23, 0.14, -0.03, 0.028),
                                                  (0.085, 0.085, 0.14, -0.01, 0.022), (-0.01, 0.16, 0.05, -0.105, 0.022))):
            a = mitte_ + np.array((x, 0.085, z))
            e = a + np.array((aus, hoch, z * 0.4))
            m = a + (e - a) * 0.5 + np.array((-aus * 0.16, hoch * 0.06, -0.01))
            stachel(b, [a - (0, 0.03, 0), m, e], r, "cv_gold", tint=lambda p: float(lerp(1.0, 0.25, smooth(1.62, 1.82, p[1] + 0.03 * noise1(p[0] * 90, 2)))))
            b.tube(curve([a, m, a + (e - a) * 0.82], 10) + (0, 0, r * 0.42), lambda u: 0.0032 * (1 - u) + 0.0006, 4, "ember_dim")
        # abgebrochener Strahl
        a = mitte_ + np.array((0.11, 0.05, -0.04))
        with b.at(align((0.75, 0.65, -0.15), a)):
            b.lathe([(-0.02, 0.022), (0.05, 0.016), (0.062, 0.015)], 4, "cv_gold", sz=0.5, tint=0.8)
            b.gem(0.011, 0.012, "cv_glow", 4, pos=(0, 0.062, 0), low=0.006)
    return teil("cv_pauldron", b, 34.0)


def t_arm_links():
    b = Stueck()
    ach = achse_arm(1)
    with b.mit(None):
        schale(b, ach, 0.22, 0.73, 0, TAU, 24, 18, 0.001, 0.003, "cv_skin", rmax=0.1)
        for k, (v0, v1) in enumerate(((0.28, 0.335), (0.325, 0.385), (0.375, 0.43))):
            g = schale(b, ach, v0, v1, -0.9, math.pi + 0.9, 3, 16, 0.008 + 0.002 * (2 - k), 0.007, "cv_char", rmax=0.1,
                       rand=lambda a, k=k: (0, 0.01 * noise1(a * 6, k)), tint=russ(0.4, 25, k))
        g = schale(b, ach, 0.48, 0.705, 0, TAU, 9, 20, lambda u, a: 0.006 + 0.016 * u ** 1.5, 0.008,
                   lambda u, a, p: "cv_gold", rmax=0.1, tint=russ(0.65, 21, 11))
        saum(b, g, 0, 0.0065, "cv_gold_dark", voll=True)
        saum(b, g, -1, 0.0085, "cv_gold_dark", voll=True)
        for k, a in enumerate((0.5, 1.9, 3.8)):
            riss_auf(b, ach, zickzack(0.5, 0.68, a, a + 0.5, 6, 0.28, k + 9), 0.028, 0.0036, rmax=0.1)
        # Handschuh mit Krallen
        haut(b, lambda p: p.x > 0.69, 0.006, "cv_char", tint=russ(0.45, 40, 3))
    with b.mit({"lowerarm_l": 0.5, "upperarm_l": 0.5}):
        b.ball(0.058, "cv_gold", 12, 9, (0.462, 1.443, -0.072), (0.9, 1, 1.05), tint=russ(0.6, 30, 2))
    with b.mit({"lowerarm_l": 1.0}):
        stachel(b, [(0.462, 1.44, -0.11), (0.44, 1.452, -0.18), (0.39, 1.47, -0.22)], 0.022, "cv_gold", ref=(0, 1, 0), tint=0.7)
        for k in range(3):
            x = 0.55 + k * 0.05
            stachel(b, [(x, 1.49, -0.08), (x - 0.025, 1.53 - k * 0.006, -0.095), (x - 0.07, 1.55 - k * 0.01, -0.1)], 0.015, "cv_gold_dark", ref=(1, 0, 0))
    klaue(b, 1, 0.055, 0.009, "cv_char", "cv_gold_dark")
    return teil("cv_arm_l", b)


def t_arm_rechts():
    b = Stueck()
    ach = achse_arm(-1)
    with b.mit(None):
        schale(b, ach, 0.19, 0.73, 0, TAU, 26, 18, 0.002, 0.003, "cv_skin", rmax=0.1, tint=russ(0.35, 35, 4))
        # verkohlte Binden, spiralig
        for k, (v0, v1, n, st) in enumerate(((0.27, 0.42, 6, 0.35), (0.5, 0.71, 8, -0.3))):
            for i in range(n):
                v = lerp(v0, v1, i / n)
                schale(b, ach, v, v + (v1 - v0) / n * 0.8, 0, TAU, 2, 18, lambda u, a: 0.006 + 0.002 * (i % 2) + 0.002 * u, 0.004,
                       "cv_cloth", rmax=0.1, rand=lambda a, i=i: (st * 0.04 * math.sin(a + i), st * 0.04 * math.sin(a + i) + 0.004 * noise1(a * 5, i)),
                       tint=russ(0.45, 45, i + k))
        # eingeschmolzene Goldscherben
        for k, (v0, v1, a0, a1) in enumerate(((0.52, 0.66, 0.6, 1.9), (0.57, 0.7, 2.6, 3.7), (0.53, 0.6, 4.4, 5.3), (0.29, 0.36, 1.2, 2.3))):
            schale(b, ach, v0, v1, a0, a1, 5, 7, 0.012, 0.006, "cv_gold", rmax=0.1,
                   rand=lambda a, k=k: (0.03 * noise1(a * 6, k), 0.035 * noise1(a * 5, k + 4)), tint=russ(0.7, 28, k + 20))
        for k, a in enumerate((0.0, 1.4, 2.4, 4.0)):
            riss_auf(b, ach, zickzack(0.22 + 0.06 * k, 0.5 + 0.06 * k, a, a + 0.7, 7, 0.35, k + 30), 0.014, 0.0036, rmax=0.1)
        haut(b, lambda p: p.x < -0.69, 0.004, "cv_skin", tint=russ(0.3, 40, 8))
        schale(b, ach, 0.655, 0.715, 0, TAU, 2, 18, 0.014, 0.008, "cv_gold_dark", rmax=0.1, rand=lambda a: (0.006 * noise1(a * 7, 1), 0))
    klaue(b, -1, 0.05, 0.0085, "cv_skin", "black")
    # kleine, verbogene Schulterscherbe
    with b.mit({"upperarm_r": 0.6, "clavicle_r": 0.4}):
        for k, (dx, dy, s) in enumerate(((0.0, 0.0, 1.0), (-0.055, -0.018, 0.8))):
            c = np.array((-0.2 + dx, 1.452 + dy, -0.062))
            P = lambda u, v: c + (lerp(-0.06, 0.06, u) * s, math.sin(lerp(0.35, 2.75, v)) * 0.098 * s - 0.008 * max(0, noise1(u * 8 + v * 3, k)), math.cos(lerp(0.35, 2.75, v)) * 0.11 * s)
            b.slab(P, lambda u, v: 0.0045, 6, 10, "cv_char", side=(0, 1, 0), tint=russ(0.4, 30, k))
            b.tube([P(0, j / 8) for j in range(9)], 0.0055, 5, "cv_gold_dark", ref=(1, 0, 0))
    return teil("cv_arm_r", b)


def t_gurt():
    b = Stueck()
    ach = achse_y()
    with b.mit(None):
        schale(b, ach, 0.86, 1.03, 0, TAU, 6, 36, 0.004, 0.004, "cv_cloth", rmax=0.18)
        g = schale(b, ach, 0.975, 1.035, 0, TAU, 3, 40, 0.026, 0.01, "leather_dark", rmax=0.18)
        saum(b, g, 0, 0.0055, "cv_gold_dark", voll=True)
        saum(b, g, -1, 0.0055, "cv_gold_dark", voll=True)
    # zerbrochene Sonnenschließe
    with b.mit({"pelvis": 1.0}):
        c, e1, e2 = ach(1.0)
        z = c[2] + K.radius(c, e2, 0.18) + 0.04
        b.plate(kreis(0, 1.0, 0.052, 24), 0.014, "cv_gold", 0.004, tint=russ(0.5, 40, 2))
        with b.at(xf((0, 0, z))):
            b.plate(kreis(0, 1.0, 0.048, 24), 0.016, "cv_gold", 0.005, tint=russ(0.5, 40, 2))
            for i in range(9):
                a = -0.4 + i * 0.52
                L = 0.098 if i % 2 == 0 else 0.078
                e = lambda rr, q: (math.cos(a) * rr - math.sin(a) * q, 1.0 + math.sin(a) * rr + math.cos(a) * q)
                b.plate([e(0.044, -0.011), e(L, 0), e(0.044, 0.011)], 0.008, "cv_gold_dark", 0.0025)
            b.ball(0.022, "ember_dim", 10, 8, (0, 1.0, 0.008), (1, 1, 0.5))
        # hängende Platten vorn und seitlich
        for k, (a, L, mat) in enumerate(((math.pi / 2, 0.29, "cv_char"), (math.pi / 2 - 0.9, 0.22, "cv_gold"), (math.pi / 2 + 0.95, 0.17, "cv_char"))):
            d = e1 * math.cos(a) + e2 * math.sin(a)
            seit = np.array((-d[2], 0, d[0]))
            w = 0.052 if k == 0 else 0.062
            r0 = K.radius(ach(0.96)[0], d, 0.19) + 0.038
            P = lambda u, v: ach(0.975)[0] + d * (r0 + 0.035 * u) + seit * ((v - 0.5) * 2 * w * (1 - 0.45 * u ** 2)) + np.array((0, -u * L * (1 - 0.14 * max(0, noise1(v * 7, k)) if u > 0.9 else 1), 0))
            bn = {"pelvis": 0.55, "thigh_l": 0.45} if d[0] > 0.3 else ({"pelvis": 0.55, "thigh_r": 0.45} if d[0] < -0.3 else {"pelvis": 0.6, "thigh_l": 0.2, "thigh_r": 0.2})
            with b.mit(bn):
                b.slab(P, lambda u, v: 0.0055, 8, 6, mat, side=tuple(d), tint=russ(0.6, 26, k + 3))
                for v in (0, 1):
                    b.tube([P(i / 8, v) for i in range(9)], 0.0065, 5, "cv_gold_dark", ref=tuple(d))
                b.tube([P(1, j / 6) for j in range(7)], 0.0065, 5, "cv_gold_dark", ref=tuple(d))
                b.tube([P(0.12 + 0.7 * i / 6, 0.5) + d * 0.007 for i in range(7)], lambda u: 0.0035 * math.sin(math.pi * (u * 0.9 + 0.05)), 4, "ember_dim", ref=tuple(d))
    return teil("cv_waist", b)


def kreis(cx, cy, r, n=24):
    return [(cx + math.cos(i / n * TAU) * r, cy + math.sin(i / n * TAU) * r) for i in range(n)]


def t_beine():
    b = Stueck()
    for seite, s in ((1, "l"), (-1, "r")):
        ach = lambda v, seite=seite: (np.array((seite * 0.089, v, lerp(-0.012, 0.0, (v - 0.1) / 0.85))), np.array((1.0, 0, 0)), np.array((0, 0, 1.0)))
        innen = math.pi if seite > 0 else 0.0
        gold = seite > 0
        with b.mit(None):
            schale(b, ach, 0.09, 0.93, 0, TAU, 30, 16, 0.001, 0.003, "cv_cloth" if not gold else "cv_skin", rmax=0.1)
            # Oberschenkel: vordere Halbschale mit Spitze
            g = schale(b, ach, 0.6, 0.855, math.pi / 2 - 1.55, math.pi / 2 + 1.55, 8, 16, 0.012, 0.008, "cv_char" if seite > 0 else "cv_gold", rmax=0.1,
                       rand=lambda a: (-0.035 * max(0, math.sin(a)) ** 4, 0.03 * math.sin(a) + 0.012 * noise1(a * 6, 2)), tint=russ(0.65, 20, 5 + seite))
            saum(b, g, 0, 0.0055, "cv_gold_dark")
            saum(b, g, -1, 0.0055, "cv_gold_dark")
            # Unterschenkel
            g = schale(b, ach, 0.105, 0.49, 0, TAU, 14, 18, lambda u, a: 0.008 + 0.008 * u ** 3 + 0.01 * max(0, math.sin(a)) ** 12, 0.008,
                       "cv_gold" if gold else "cv_char", rmax=0.1, rand=lambda a: (0, 0.04 * max(0, math.sin(a)) ** 3), tint=russ(0.65, 18, 9 + seite))
            saum(b, g, 0, 0.0065, "cv_gold_dark", voll=True)
            saum(b, g, -1, 0.0065, "cv_gold_dark", voll=True)
            riss_auf(b, ach, zickzack(0.16, 0.45, math.pi / 2 - seite * 0.6, math.pi / 2 - seite * 1.2, 7, 0.3, 40 + seite), 0.028, 0.0034, rmax=0.1)
            # Stiefel
            haut(b, lambda p, seite=seite: p.y < 0.13 and p.x * seite > 0, 0.009, "cv_char", tint=russ(0.4, 30, 7))
        with b.mit({"calf_" + s: 0.5, "thigh_" + s: 0.5}):
            x = seite * 0.089
            b.ball(0.062, "cv_gold_dark", 12, 9, (x, 0.525, 0.028), (0.92, 1.15, 0.8), tint=russ(0.5, 30, 3))
            stachel(b, [(x, 0.53, 0.07), (x + seite * 0.012, 0.57, 0.12), (x + seite * 0.025, 0.65, 0.135)], 0.024, "cv_gold", ref=(1, 0, 0), tint=russ(0.6, 40, 4))
        with b.mit({"ball_" + s: 0.7, "foot_" + s: 0.3}):
            stachel(b, [(seite * 0.089, 0.035, 0.17), (seite * 0.089, 0.025, 0.235), (seite * 0.089, 0.055, 0.285)], 0.028, "cv_gold_dark", ref=(1, 0, 0), flach=0.6)
    return teil("cv_legs", b)


# ------------------------------------------------------------ Mantel

def mantelgewicht(p):
    x, y = p[0], p[1]
    s = float(smooth(-0.07, 0.07, x))
    if y > 1.36:
        return {"spine_03": 1.0}
    if y > 1.2:
        t = float(smooth(1.2, 1.36, y))
        return {"spine_02": 1 - t, "spine_03": t}
    if y > 1.0:
        t = float(smooth(1.0, 1.2, y))
        return {"pelvis": 1 - t, "spine_02": t}
    q = float(1 - smooth(0.6, 0.98, y))
    w = q * 0.75
    k = float(1 - smooth(0.25, 0.6, y)) * 0.6
    return {"pelvis": 1 - w, "thigh_l": w * s * (1 - k), "thigh_r": w * (1 - s) * (1 - k), "calf_l": w * s * k, "calf_r": w * (1 - s) * k}


def bahn(b, oben, unten, nu, nv, mat, seed, glut=True, falten=0.018, tint=None):
    """Stoffbahn zwischen zwei Kurven oben(v)/unten(v), Saum ausgefranst und glühend."""
    def P(u, v):
        a, c = np.array(oben(v), float), np.array(unten(v), float)
        zack = (0.55 * hsh(int(v * nv + 0.5), seed) + 0.45 * max(0, noise1(v * 5.3, seed + 2))) * 0.2
        p = a + (c - a) * u * (1 - zack * u ** 3)
        aus = np.array((p[0], 0, p[2] + 0.02))
        aus /= np.linalg.norm(aus) + 1e-9
        return p + aus * math.sin(v * nv * 1.45 + seed) * falten * smooth(0.0, 0.5, u)

    def farbe(p):
        t = 0.75 + 0.25 * noise1(p[0] * 30 + p[1] * 9, seed)
        h = float(1 - smooth(0.2, 0.55, p[1]))
        return t * (1.0 - 0.6 * h)

    b.slab(P, lambda u, v: 0.0028, nu, nv, mat, tint=tint or farbe, side=(0, 0, 1) if abs(P(0.5, 0.5)[2]) > abs(P(0.5, 0.5)[0]) else (1, 0, 0))
    if glut:
        rand = [P(1.0, j / (nv * 2)) for j in range(nv * 2 + 1)]
        b.tube(rand, lambda u: 0.0028 + 0.0045 * max(0, noise1(u * 23, seed + 7)), 4, "ember_dim")
        for k in range(3):
            v = 0.15 + 0.3 * k + 0.1 * hsh(k, seed)
            b.tube([P(u, v + 0.04 * noise1(u * 9, seed + k)) for u in (0.82, 0.9, 0.96, 1.0)], lambda u: 0.0012 + 0.0022 * u, 4, "cv_glow")


def t_mantel():
    b = Stueck()
    vorn = math.pi / 2

    def ring(a, y, r):
        return (math.cos(a) * r, y, math.sin(a) * r * 0.92 - 0.02)

    with b.mit(mantelgewicht):
        # Schöße rund um die Hüfte, vorne offen
        for k, (a0, a1, lang) in enumerate(((0.62, -0.12, 0.34), (-0.16, -0.95, 0.2), (math.pi + 0.16, math.pi - 0.62, 0.4), (math.pi + 0.95, math.pi + 0.2, 0.24))):
            oben = lambda v, a0=a0, a1=a1: ring(vorn - (vorn - lerp(a0, a1, v)), 0.99, 0.172)
            unten = lambda v, a0=a0, a1=a1, lang=lang: ring(lerp(a0, a1, v) + 0.03 * math.sin(v * 7), lang, 0.33)
            bahn(b, oben, unten, 14, 9, "cv_cloth", k + 3)
        # Rückenschleppe von den Schultern bis fast zum Boden
        oben = lambda v: (lerp(-0.17, 0.17, v), 1.485 - 0.03 * (2 * v - 1) ** 2, -0.165 - 0.02 * math.sin(v * math.pi))
        unten = lambda v: (lerp(-0.34, 0.34, v), 0.13 + 0.05 * math.sin(v * 9), -0.4 + 0.09 * (2 * v - 1) ** 2)
        mid = lambda v: np.array((lerp(-0.23, 0.23, v), 0.99, -0.215 + 0.03 * (2 * v - 1) ** 2))
        for o, u_, nu, saum_ in ((oben, mid, 9, False), (mid, unten, 14, True)):
            bahn(b, o, u_, nu, 14, "cv_cloth_red", 11, glut=saum_, falten=0.02 if saum_ else 0.008)
    return teil("cv_coat", b, 50.0, ao=0.4)


# ------------------------------------------------------------ Kopf

KOPF = np.array((0.0, 1.705, 0.008))
NUR_KOPF = {"Head": 1.0}


def schaedel(b, voll=False):
    """Verbranntes Gesicht: rechte Hälfte (bei voll=True das ganze), mit Glutauge und Zähnen."""
    b.ball(0.096, "cv_skin", 22, 16, tuple(KOPF), (0.93, 1.16, 1.04), tint=russ(0.5, 45, 3),
           shape=lambda d: 1.0 - 0.17 * float(smooth(0.3, 0.9, d[2]) * (1 - smooth(-0.55, -0.1, d[1]))))
    seiten = (1, -1) if voll else (-1,)
    for s in seiten:
        x = s * 0.036
        # Höhle mit Brauenwulst und Wangenknochen
        b.ball(0.023, "black", 10, 8, (x, 1.722, 0.093), (1.1, 0.82, 0.7))
        b.ball(0.0078, "cv_glow", 8, 6, (x * 0.96, 1.721, 0.109))
        b.tube(curve([(s * 0.008, 1.737, 0.108), (s * 0.036, 1.749, 0.108), (s * 0.072, 1.734, 0.082)], 10), 0.0085, 6, "cv_bone", tint=russ(0.75, 70, 2))
        b.tube(curve([(s * 0.082, 1.71, 0.05), (s * 0.063, 1.692, 0.087), (s * 0.026, 1.686, 0.102)], 10), lambda u: 0.01 - 0.004 * u, 6, "cv_bone", tint=russ(0.75, 60, 4))
        b.tube([(x, 1.71, 0.105), (s * 0.05, 1.688, 0.103), (s * 0.045, 1.668, 0.098), (s * 0.062, 1.648, 0.083)], 0.0022, 4, "cv_glow")
    b.gem(0.012, 0.014, "black", 4, pos=(-0.004 if not voll else 0, 1.685, 0.106))
    ganz = voll
    for i in range(10):
        x = lerp(-0.043, 0.043 if ganz else 0.008, i / 9)
        z = 0.109 - x * x * 7
        h = 0.022 if i % 3 else 0.031
        with b.at(align((0, -1, 0.1), (x, 1.664, z))):
            b.lathe([(-0.004, 0.0048), (h * 0.5, 0.0038), (h, 0.0005)], 5, "cv_bone")
    b.tube(curve([(-0.064, 1.662, 0.064), (-0.038, 1.667, 0.101), (0, 1.67, 0.111)] + ([(0.035, 1.664, 0.098), (0.06, 1.66, 0.062)] if ganz else [(0.012, 1.67, 0.108)]), 16), 0.0066, 6, "cv_bone", tint=russ(0.75, 55, 6))


def kiefer(b, offen):
    R = rot((1, 0, 0), offen)
    c = np.array((0, 1.665, 0.02))
    d = lambda p: R @ (np.array(p) - c) + c
    b.tube([d(p) for p in curve([(-0.066, 1.668, 0.025), (-0.052, 1.628, 0.066), (-0.022, 1.615, 0.098), (0.022, 1.615, 0.098), (0.052, 1.628, 0.066), (0.066, 1.668, 0.025)], 22)],
           lambda u: 0.009 + 0.006 * math.sin(u * math.pi), 7, "cv_char")
    for i in range(8):
        x = lerp(-0.032, 0.032, i / 7)
        with b.at(align(R @ np.array((0, 1, 0.08)), d((x, 1.622, 0.098 - x * x * 8)))):
            b.lathe([(-0.003, 0.0044), (0.012, 0.0032), (0.02 if i not in (1, 6) else 0.032, 0.0005)], 5, "cv_bone")


def strahl(b, winkel, laenge, r, z=-0.06, bruch=False, seed=0, mat="cv_gold", vor=0.0, y0=1.75):
    """Ein Sonnenstrahl der Krone, hinter dem Kopf in der xy-Ebene."""
    c, s = math.cos(winkel), math.sin(winkel)
    a = np.array((c * 0.078, y0 + s * 0.078, z))
    d = np.array((c, s, 0))
    quer = np.array((-s, c, 0))
    e = a + d * laenge
    farbe = lambda p: float(lerp(1.0, 0.22, smooth(0.45, 1.0, np.linalg.norm(np.array(p) - a) / max(laenge, 0.01) + 0.18 * noise1(p[0] * 70 + p[1] * 90, seed))))
    if bruch:
        o = [a[:2] + quer[:2] * r, a[:2] + d[:2] * laenge * 0.92 + quer[:2] * r * 0.6, a[:2] + d[:2] * laenge * 0.7 + quer[:2] * r * 0.1,
             a[:2] + d[:2] * laenge - quer[:2] * r * 0.55, a[:2] - quer[:2] * r]
        with b.at(xf((0, 0, z))):
            b.plate([tuple(q) for q in o], 0.012, mat, 0.004, tint=farbe)
        b.tube([a + d * laenge * 0.88 + quer * r * 0.45, a + d * laenge * 0.72, a + d * laenge * 0.93 - quer * r * 0.45], 0.0032, 4, "cv_glow")
        return
    pfad = [a - d * 0.02, a + d * laenge * 0.3 + quer * r * 0.12, a + d * laenge * 0.66 - quer * r * 0.1 + (0, 0, vor * 0.5), e + (0, 0, vor)]
    stachel(b, pfad, r, mat, 4, 0.42, farbe, ref=(0, 0, 1))
    # Grat und Glutader
    p = curve(pfad, 14)
    b.tube(p[1:-3] + (0, 0, r * 0.5), lambda u: 0.0026 * (1 - u) + 0.0007, 4, "ember_dim" if int(seed) % 2 else "cv_gold_dark")


def t_maske():
    b = Stueck()
    vorn = math.pi / 2
    with b.mit(NUR_KOPF):
        schaedel(b)
        b.tube(curve([(-0.066, 1.668, 0.03), (-0.052, 1.628, 0.07), (-0.024, 1.614, 0.098), (0.004, 1.613, 0.103)], 14), lambda u: 0.009 + 0.003 * u, 7, "cv_bone", tint=russ(0.75, 50, 8))
        for i in range(5):
            x = -0.033 + i * 0.008
            with b.at(align((0, 1, 0.08), (x, 1.62, 0.103 - x * x * 7))):
                b.lathe([(-0.003, 0.0042), (0.011, 0.0032), (0.02, 0.0005)], 5, "cv_bone")
        # Helmschale: hinten und oben geschlossen, vorne offen, rechts aufgebrochen
        def helm(u, v):
            a = lerp(vorn + 0.95, vorn + TAU - 0.95, v)
            lat = lerp(-0.62, 1.05, u)
            return KOPF + np.array((math.cos(lat) * math.cos(a) * 0.108, math.sin(lat) * 0.138, math.cos(lat) * math.sin(a) * 0.119))
        rows_o, rows_i = [], []
        for i in range(11):
            u = i / 10
            o = []
            for j in range(31):
                v = j / 30
                p = helm(u, v)
                if i == 0:
                    p[1] -= 0.022 * max(0, noise1(j * 1.3, 2))
                o.append(p)
            rows_o.append(o)
            rows_i.append([KOPF + (p - KOPF) * 0.93 for p in o])
        rows = [o + i[::-1] for o, i in zip(rows_o, rows_i)]
        b.loft(rows, lambda i, j: "cv_char", tint=russ(0.45, 30, 5))
        b.tube([r[0] for r in rows_o], 0.0065, 6, "cv_gold_dark")
        b.tube([r[-1] for r in rows_o], 0.0065, 6, "cv_gold_dark")
        # Scheitel
        b.ball(0.094, "cv_char", 18, 10, (0, 1.77, 0.004), (1.03, 0.78, 1.14), tint=russ(0.45, 30, 5))
        b.tube(curve([(0, 1.772, 0.111), (0, 1.838, 0.062), (0, 1.853, 0.0), (0, 1.825, -0.085), (0, 1.76, -0.122)], 24), lambda u: 0.009, 6, "cv_gold_dark")

        # goldene Kindermaske über der linken Gesichtshälfte, mit Bruchkante
        def maske(u, v):
            y = lerp(1.618, 1.786, u)
            w = float(keys([(1.618, 0.012), (1.64, 0.045), (1.69, 0.074), (1.73, 0.086), (1.77, 0.08), (1.786, 0.06)])(y))
            bruch = -0.006 + 0.017 * noise1(u * 11, 9) + (0.022 if u > 0.86 else 0)
            x = lerp(bruch, w, v)
            z = 0.119 - 7.2 * x * x
            z += 0.02 * math.exp(-(x / 0.011) ** 2) * float(smooth(1.667, 1.695, y)) * float(1 - smooth(1.715, 1.752, y))   # Nase
            z += 0.007 * math.exp(-((y - 1.738) / 0.008) ** 2)                                                             # Braue
            z -= 0.008 * math.exp(-((x - 0.036) / 0.022) ** 2 - ((y - 1.72) / 0.012) ** 2)                                  # Auge
            z += 0.006 * math.exp(-((y - 1.663) / 0.006) ** 2 - (x / 0.022) ** 2)                                          # Lippe
            return np.array((x, y, z))

        b.slab(maske, lambda u, v: 0.0035, 30, 14, "cv_mask", tint=lambda p: float(1 - 0.6 * (1 - smooth(-0.005, 0.04, p[0]))))
        rand = [maske(i / 20, 0) + (0, 0, 0.003) for i in range(21)]
        b.tube(rand, 0.0026, 4, "cv_glow")
        b.tube([maske(i / 16, 1) for i in range(17)], 0.0045, 5, "cv_gold_dark")
        auf_maske = lambda x, y: maske((y - 1.618) / 0.168, min(1, max(0, x / 0.085))) + (0, 0, 0.0045)
        b.tube(curve([auf_maske(0.018, 1.722), auf_maske(0.036, 1.7165), auf_maske(0.056, 1.723)], 8), 0.0021, 4, "black")   # geschlossenes Auge
        b.tube(curve([auf_maske(0.004, 1.662), auf_maske(0.018, 1.6605), auf_maske(0.031, 1.665)], 8), 0.0016, 4, "black")
        b.tube(curve([auf_maske(0.04, 1.708), auf_maske(0.043, 1.684), auf_maske(0.038, 1.652), auf_maske(0.044, 1.64)], 10), lambda u: 0.0016 * (1 - u) + 0.0005, 4, "black")   # Ruß-Träne
    return teil("cv_mask", b)


def t_krone():
    b = Stueck()
    with b.mit(NUR_KOPF):
        # eingewachsener Reif
        ring_ = [(math.cos(a) * 0.104, 1.782 + 0.012 * math.sin(a), math.sin(a) * 0.116 + 0.006) for a in np.linspace(0, TAU, 37)[:-1]]
        b.tube(ring_, 0.011, 7, "cv_gold", closed=True, ref=(0, 1, 0), tint=russ(0.6, 40, 2))
        for k, a in enumerate((0.45, 0.95, math.pi / 2, 2.2, 2.7)):
            p = np.array((math.cos(a) * 0.104, 1.782, math.sin(a) * 0.116 + 0.006))
            stachel(b, [p, p + (math.cos(a) * 0.01, 0.035, math.sin(a) * 0.012), p + (math.cos(a) * 0.012, 0.072 if k != 3 else 0.035, math.sin(a) * 0.006)], 0.013, "cv_gold", ref=(1, 0, 0), tint=0.75)
        # Strahlenkranz hinter dem Kopf: links heil, rechts gebrochen
        for k, (grad, L, r, br) in enumerate(((-12, 0.17, 0.02, False), (8, 0.27, 0.025, False), (29, 0.2, 0.022, False), (49, 0.37, 0.03, False),
                                              (70, 0.24, 0.022, False), (90, 0.33, 0.028, False), (111, 0.16, 0.026, True), (131, 0.29, 0.026, False),
                                              (151, 0.09, 0.024, True), (171, 0.13, 0.022, True), (192, 0.07, 0.018, True))):
            strahl(b, math.radians(grad), L, r, -0.085 - 0.004 * (k % 2), br, k, vor=-0.02)
        halbring = [(math.cos(a) * 0.14, 1.75 + math.sin(a) * 0.14, -0.092) for a in np.linspace(-0.3, 2.05, 24)]
        b.tube(halbring, 0.0085, 6, "cv_gold_dark", tint=russ(0.6, 30, 6))
        b.tube([(math.cos(a) * 0.14, 1.75 + math.sin(a) * 0.14, -0.092) for a in np.linspace(2.45, 2.9, 6)], 0.0085, 6, "cv_gold_dark")
        # geschmolzene Tropfen
        for k, x in enumerate((-0.085, 0.07, 0.096)):
            L = 0.045 + 0.02 * k
            b.tube([(x, 1.778, 0.055), (x * 1.05, 1.778 - L * 0.6, 0.062), (x * 1.06, 1.778 - L, 0.062)], lambda u: 0.006 - 0.003 * u, 6, "cv_gold")
            b.ball(0.0055, "cv_gold", 8, 6, (x * 1.06, 1.778 - L, 0.062))
    return teil("cv_crown", b, 34.0)


# ------------------------------------------------------------ Phase 2

def t2_kopf():
    b = Stueck()
    with b.mit(NUR_KOPF):
        schaedel(b, voll=True)
        kiefer(b, 0.38)
        b.ball(0.102, "cv_char", 18, 12, (0, 1.745, -0.022), (1.02, 0.98, 1.08), tint=russ(0.45, 30, 9))
        b.ball(0.05, "cv_glow", 10, 8, (0, 1.645, 0.045), (0.8, 0.45, 0.8))   # Glut im Rachen
        # Rest der Maske, in die Wange geschmolzen
        P = lambda u, v: np.array((lerp(0.042, 0.082, v), lerp(1.668, 1.765, u) - 0.012 * noise1(v * 7 + u * 3, 4), 0.116 - 6.6 * lerp(0.042, 0.082, v) ** 2))
        b.slab(P, lambda u, v: 0.003, 8, 5, "cv_mask", tint=russ(0.7, 60, 1))
        # zwei große Hörner: die Kronenstrahlen, weitergewachsen
        for s in (1, -1):
            h = curve([(s * 0.065, 1.775, 0.02), (s * 0.2, 1.82, -0.02), (s * 0.33, 1.93, -0.035), (s * 0.36, 2.1, 0.02), (s * 0.29, 2.26 if s > 0 else 2.17, 0.14)], 30)
            b.tube(h, lambda u: 0.052 * (1 - u ** 1.3) + 0.0012, 8, "cv_char", shape=lambda a, u: 1 + 0.14 * math.sin(u * 46) + 0.08 * noise1(a * 3, 2),
                   tint=russ(0.4, 40, 2))
            b.tube(h[2:20] + (0, 0, 0.046), lambda u: 0.007 * (1 - u) + 0.0008, 4, "cv_glow")
            for k, (i, L) in enumerate(((7, 0.13), (14, 0.1), (20, 0.07))):
                stachel(b, [h[i], h[i] + (s * L * 0.7, L * 0.45, -0.01), h[i] + (s * L * 0.8, L * 1.15, 0.01)], 0.019 - k * 0.003, "cv_gold", ref=(0, 0, 1),
                        tint=lambda p: float(lerp(1.0, 0.3, smooth(1.95, 2.15, p[1]))))
            # Stirndornen
            stachel(b, [(s * 0.03, 1.79, 0.085), (s * 0.042, 1.85, 0.105), (s * 0.075, 1.9, 0.095)], 0.014, "cv_gold_dark", ref=(1, 0, 0))
        for k, (grad, L) in enumerate(((52, 0.24), (72, 0.3), (93, 0.19), (112, 0.34), (134, 0.2))):
            strahl(b, math.radians(grad), L, 0.02, -0.08, k == 2, k, vor=-0.07)
    return teil("cv2_head", b, 36.0)


def t2_ruecken():
    b = Stueck()
    ach = achse_y()
    # Wirbeldornen, die aus dem Rücken brechen
    wirbel = [("pelvis", 1.01, 0.075), ("spine_01", 1.09, 0.11), ("spine_02", 1.18, 0.16), ("spine_03", 1.28, 0.23), ("spine_03", 1.37, 0.29), ("spine_03", 1.45, 0.22), ("neck_01", 1.53, 0.11)]
    for k, (bn, y, L) in enumerate(wirbel):
        with b.mit({bn: 1.0}):
            c, e1, e2 = ach(y)
            z = c[2] - K.radius(c, -e2, 0.19) - 0.015
            b.ball(0.033, "cv_bone", 10, 8, (0, y, z), (1.2, 0.75, 0.9), tint=russ(0.6, 35, k))
            stachel(b, [(0, y, z), (0, y + L * 0.28, z - L * 0.72), (0, y + L * 0.72, z - L * 0.98)], 0.033 + L * 0.02, "cv_char", 5, 0.55, ref=(1, 0, 0), tint=russ(0.4, 30, k))
            b.tube(curve([(0, y + 0.015, z - 0.02), (0, y + L * 0.3, z - L * 0.66), (0, y + L * 0.55, z - L * 0.85)], 10), lambda u: 0.0075 * (1 - u) + 0.0012, 4, "cv_glow")
    # aufgebrochene Rippen
    for s in (1, -1):
        for k, (y, L) in enumerate(((1.19, 0.13), (1.27, 0.18), (1.35, 0.2))):
            with b.mit({"spine_02" if k == 0 else "spine_03": 1.0}):
                c, e1, e2 = ach(y)
                a = -math.pi / 2 + s * 0.72
                d = e1 * math.cos(a) + e2 * math.sin(a)
                p = c + d * (K.radius(c, d, 0.19) + 0.004)
                q = [p, p + (s * L * 0.62, 0.015, -L * 0.45), p + (s * L * 1.02, 0.045, -L * 0.05), p + (s * L * 0.95, 0.075, L * 0.42)]
                stachel(b, q, 0.022, "cv_bone", 5, 0.6, russ(0.7, 28, k + 2), ref=(0, 1, 0), m=18)
                b.tube([p - d * 0.01, p + (s * 0.03, 0.025, -0.025)], 0.012, 6, "cv_glow")
    # Schwingen aus Strahlen: der zerbrochene Sonnenkranz wächst aus den Schulterblättern
    with b.mit({"spine_03": 1.0}):
        for s in (1, -1):
            wurzel = np.array((s * 0.08, 1.39, -0.175))
            b.ball(0.07, "cv_char", 12, 9, tuple(wurzel), (1.0, 1.25, 0.7), tint=russ(0.5, 25, 4))
            for k, (grad, L) in enumerate(((68, 0.82), (44, 1.02), (20, 0.86), (-4, 0.62), (-28, 0.4))):
                if s < 0:
                    L *= (0.8, 0.62, 1.0, 0.45, 0.9)[k]
                a = math.radians(grad)
                d = np.array((s * math.cos(a), math.sin(a), -0.34))
                e = wurzel + d * L
                m = wurzel + d * L * 0.52 + (0, 0.07, -0.06)
                farbe = lambda p, w=wurzel.copy(), L=L: float(lerp(1.0, 0.4, smooth(0.45, 1.0, np.linalg.norm(np.array(p) - w) / L)))
                stachel(b, [wurzel, m, e], 0.062, "cv_gold" if (k + (s > 0)) % 2 == 0 else "cv_char", 4, 0.35, farbe, ref=(0, 0, 1), m=18)
                p = curve([wurzel, m, e], 18)
                b.tube(p[1:-3] + (0, 0, 0.012), lambda u: 0.0105 * (1 - u) + 0.0015, 4, "cv_glow" if k % 2 == 0 else "ember_dim")
    # Glutherz zwischen den Schultern
    with b.mit({"spine_03": 1.0}):
        b.gem(0.042, 0.07, "cv_glow", 6, pos=(0, 1.345, -0.175), low=0.07)
        with b.at(xf((0, 1.345, -0.175))):
            for k in range(6):
                a = k / 6 * TAU
                b.tube([(math.cos(a) * 0.075, math.sin(a) * 0.1, 0.01), (math.cos(a) * 0.06, math.sin(a) * 0.075, -0.045), (math.cos(a + 0.2) * 0.02, math.sin(a + 0.2) * 0.03, -0.075)], lambda u: 0.014 - 0.009 * u, 6, "cv_char")
    return teil("cv2_back", b, 36.0)


def t2_klauen():
    b = Stueck()
    for seite, s in ((1, "l"), (-1, "r")):
        ach = achse_arm(seite)
        with b.mit(None):
            # aufgequollene, verkohlte Unterarme
            dick = lambda u, a: 0.006 + 0.05 * math.sin(math.pi * min(1, u * 0.86 + 0.02)) * (0.75 + 0.25 * noise1(a * 3 + u * 7, 3 + seite)) + 0.012 * u
            schale(b, ach, 0.19, 0.735, 0, TAU, 30, 20, dick, 0.004, "cv_skin", rmax=0.1, tint=russ(0.55, 24, seite + 5))
            for k, a in enumerate((0.2, 1.5, 2.9, 4.4)):
                pfad = zickzack(0.24 + 0.05 * k, 0.6 + 0.04 * k, a, a + 0.8 * seite, 8, 0.3, k + 50 + seite)
                pts, nrm = [], []
                for i in range(len(pfad) - 1):
                    for q in range(3):
                        v = lerp(pfad[i][0], pfad[i + 1][0], q / 3)
                        an = lerp(pfad[i][1], pfad[i + 1][1], q / 3)
                        c, e1, e2 = ach(v)
                        d = e1 * math.cos(an) + e2 * math.sin(an)
                        pts.append(c + d * (K.radius(c, d, 0.1) + dick((v - 0.19) / 0.545, an) + 0.006))
                        nrm.append(d)
                b.strip(pts, np.array(nrm), [0.007 * math.sin(math.pi * (0.1 + 0.8 * i / len(pts))) for i in range(len(pts))], 0.003, "cv_glow")
            schale(b, ach, 0.51, 0.66, 0.5, 2.5, 6, 10, lambda u, a: dick((0.32 + 0.14 * u) / 0.545, a) + 0.007, 0.009, "cv_gold", rmax=0.1,
                   rand=lambda a: (0.035 * noise1(a * 6, seite), 0.04 * noise1(a * 5, 4)), tint=russ(0.75, 28, 14))
            haut(b, lambda p, seite=seite: p.x * seite > 0.69, 0.02, "cv_char", tint=russ(0.45, 40, 8))
        with b.mit({"lowerarm_" + s: 1.0}):
            # Dornen am Unterarm, die alten Strahlen
            for k in range(4):
                x = seite * (0.49 + k * 0.055)
                L = 0.17 - k * 0.025
                stachel(b, [(x, 1.47, -0.1), (x - seite * L * 0.45, 1.47 + L * 0.6, -0.1 - L * 0.35), (x - seite * L, 1.47 + L * 0.8, -0.1 - L * 0.55)], 0.022, "cv_gold_dark" if k % 2 else "cv_char", 4, 0.45, ref=(1, 0, 0))
        klaue(b, seite, 0.09, 0.02, "cv_char", "cv_glow")
        # lange Sensenkrallen aus den Knöcheln (am Handknochen, damit die Faust sie nicht verschluckt)
        with b.mit({"hand_" + s: 1.0}):
            for k, f in enumerate(("index", "middle", "ring", "pinky")):
                q = K.bone["%s_01_%s" % (f, s)] + (0, 0.014, 0)
                L = (0.34, 0.4, 0.36, 0.27)[k]
                z = (0.022, 0.006, -0.008, -0.02)[k]
                p = curve([q - (seite * 0.03, 0.01, 0), q + (seite * L * 0.38, 0.045, z), q + (seite * L * 0.75, 0.012, z * 2), q + (seite * L, -0.095, z * 2.4)], 16)
                b.tube(p, lambda u: 0.022 * (1 - u ** 1.4) + 0.0008, 5, "cv_char", flat=0.55, ref=(0, 0, 1))
                b.tube(p[3:] - (0, 0.012, 0), lambda u: 0.0062 * (1 - u) + 0.0008, 4, "cv_glow")
    return teil("cv2_claws", b)


def t2_fetzen():
    b = Stueck()

    def ring(a, y, r):
        return (math.cos(a) * r, y, math.sin(a) * r * 0.92 - 0.02)

    with b.mit(mantelgewicht):
        for k, (a0, a1, lang) in enumerate(((0.45, -0.2, 0.62), (-0.5, -1.3, 0.48), (-1.75, -2.4, 0.4), (math.pi + 0.45, math.pi - 0.2, 0.55), (math.pi / 2 - 0.3, math.pi / 2 + 0.25, 0.68))):
            oben = lambda v, a0=a0, a1=a1: ring(lerp(a0, a1, v), 0.985, 0.185)
            unten = lambda v, a0=a0, a1=a1, lang=lang: ring(lerp(a0, a1, v), lang + 0.06 * math.sin(v * 5), 0.27)
            bahn(b, oben, unten, 7, 6, "cv_cloth_red" if k == 2 else "cv_cloth", k + 21, falten=0.014)
    return teil("cv2_coat", b, 50.0, ao=0.4)


def main():
    global K
    leeren()
    K = Koerper()
    teile = [t_torso(), t_schulter(), t_arm_links(), t_arm_rechts(), t_gurt(), t_beine(), t_mantel(), t_maske(), t_krone(),
             t2_kopf(), t2_ruecken(), t2_klauen(), t2_fetzen()]
    for o in teile:
        print("%-12s %6d Dreiecke" % (o.name, tris(o)))
    print("Phase 1:", sum(tris(o) for o in teile if o.name.startswith("cv_")))
    ziel = os.path.join(ROOT, "assets", "models", "corvin.glb")
    export(ziel, export_skins=True, export_def_bones=False)
    print("->", ziel, os.path.getsize(ziel) // 1024, "KB")


if __name__ == "__main__":
    main()
