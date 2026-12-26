"""Kleiner Baukasten für prozedurale Spielmodelle (numpy + bpy).

Achsen wie im Spiel: x = Schneidenrichtung, y = Klinge/oben, z = Fläche/vorne.
Alle Formen landen als Punkte und Flächen in einem Mesh-Objekt `Bau`; am Ende
werden Kanten geschärft, UVs projiziert, Verschattung in Scheitelfarben gebacken
und alles als GLB geschrieben. Die Materialien tragen nur Namen, die Farben
vergibt im Spiel Lib.named().
"""
import math
import numpy as np
import bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

TAU = math.tau
V = lambda *a: np.array(a, float)


# ------------------------------------------------------------------ Rechnen

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def keys(ks):
    """Weiche Stützstellenfunktion [(t, wert), ...], linear mit gerundeten Übergängen."""
    xs = np.array([k[0] for k in ks], float)
    ys = np.array([k[1] for k in ks], float)
    return lambda t: np.interp(t, xs, ys)


def curve(pts, n, closed=False):
    """Catmull-Rom durch die Punkte, n Abtastungen."""
    p = np.array(pts, float)
    if closed:
        p = np.vstack([p[-1], p, p[0], p[1]])
    else:
        p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    segs = len(p) - 3
    out = []
    for k in range(n):
        u = k / (n if closed else n - 1) * segs
        i = min(int(u), segs - 1)
        f = u - i
        a, b, c, d = p[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


def hsh(i, k=0.0):
    """Deterministischer Zufall 0..1."""
    x = math.sin(i * 127.1 + k * 311.7) * 43758.5453
    return x - math.floor(x)


def noise1(x, k=0.0):
    i = math.floor(x)
    f = x - i
    f = f * f * (3 - 2 * f)
    return (hsh(i, k) * (1 - f) + hsh(i + 1, k) * f) * 2 - 1


def rot(axis, ang):
    a = np.array(axis, float)
    a /= np.linalg.norm(a)
    c, s = math.cos(ang), math.sin(ang)
    x, y, z = a
    return np.array([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
                     [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
                     [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])


def xf(pos=(0, 0, 0), axis=None, ang=0.0, scale=1.0):
    """Abbildung Punktliste -> Punktliste (skalieren, drehen, schieben)."""
    R = rot(axis, ang) if axis is not None else np.eye(3)
    s = np.array(scale, float) * np.ones(3)
    p = np.array(pos, float)
    return lambda v: (np.asarray(v, float) * s) @ R.T + p


def align(direction, pos=(0, 0, 0), roll=0.0):
    """Dreht +y auf `direction`."""
    d = np.array(direction, float)
    d /= np.linalg.norm(d)
    h = V(0, 0, 1) if abs(d[2]) < 0.9 else V(1, 0, 0)
    x = np.cross(d, h)
    x /= np.linalg.norm(x)
    z = np.cross(x, d)
    B = np.stack([x, d, z], 1) @ rot((0, 1, 0), roll)
    p = np.array(pos, float)
    return lambda v: np.asarray(v, float) @ B.T + p


# ------------------------------------------------------------------ Bauteile

class Bau:
    def __init__(self):
        self.v, self.f, self.m, self.c = [], [], [], []
        self.w = []            # optionale Knochengewichte je Punkt
        self.bones = None
        self._xf = []

    # Mehrfach verwenden: with b.at(xf): ...
    def at(self, *fs):
        b = self

        class C:
            def __enter__(s):
                b._xf.extend(fs)

            def __exit__(s, *a):
                del b._xf[len(b._xf) - len(fs):]
        return C()

    def add(self, verts, faces, mat, tint=1.0):
        v = np.asarray(verts, float).reshape(-1, 3)
        raw = v
        for f in reversed(self._xf):
            v = f(v)
        o = len(self.v)
        self.v.extend(v)
        for p in raw:
            t = tint(p) if callable(tint) else tint
            self.c.append(tuple(t) if np.ndim(t) else (t, t, t))
            self.w.append(self.bones)
        for i, fc in enumerate(faces):
            self.f.append([o + k for k in fc])
            self.m.append(mat[i] if isinstance(mat, list) else mat)
        return o

    def loft(self, rows, mat, closed=True, caps=True, tint=1.0):
        """rows: Reihen gleich vieler Punkte. mat: Name oder fn(reihe, spalte)."""
        rows = np.asarray(rows, float)
        S, N = rows.shape[:2]
        fs, ms = [], []
        for i in range(S - 1):
            for j in range(N if closed else N - 1):
                k = (j + 1) % N
                fs.append([i * N + j, i * N + k, (i + 1) * N + k, (i + 1) * N + j])
                ms.append(mat(i, j) if callable(mat) else mat)
        if caps and closed:
            fs.append(list(range(N))[::-1])
            ms.append(mat(0, 0) if callable(mat) else mat)
            fs.append([(S - 1) * N + j for j in range(N)])
            ms.append(mat(S - 2, 0) if callable(mat) else mat)
        return self.add(rows.reshape(-1, 3), fs, ms, tint)

    def lathe(self, prof, n, mat, sx=1.0, sz=1.0, tint=1.0, shape=None, turn=0.0):
        """Drehkörper um y. prof: [(y, r), ...]. shape(winkel, i) -> Radiusfaktor."""
        rows = []
        for i, (y, r) in enumerate(prof):
            row = []
            for k in range(n):
                a = k / n * TAU + turn
                q = r * (shape(a, i) if shape else 1.0)
                row.append((math.cos(a) * q * sx, y, math.sin(a) * q * sz))
            rows.append(row)
        return self.loft(rows, mat, tint=tint)

    def tube(self, path, rad, n, mat, flat=1.0, tint=1.0, twist=0.0, ref=None, closed=False, shape=None):
        """Schlauch entlang eines Pfads. rad: Zahl, Liste oder fn(t). flat: Stauchung quer."""
        p = np.asarray(path, float)
        L = len(p)
        if closed:
            t = np.roll(p, -1, 0) - np.roll(p, 1, 0)
        else:
            t = np.gradient(p, axis=0)
        t /= np.linalg.norm(t, axis=1)[:, None] + 1e-12
        if ref is None:
            ref = V(0, 0, 1) if abs(t[0][2]) < 0.8 else V(1, 0, 0)
        nrm = np.asarray(ref, float)
        rows = []
        for i in range(L):
            nrm = nrm - t[i] * np.dot(nrm, t[i])
            nrm /= np.linalg.norm(nrm) + 1e-12
            bi = np.cross(t[i], nrm)
            u = i / max(1, L - 1)
            r = rad(u) if callable(rad) else (rad[i] if np.ndim(rad) else rad)
            tw = twist * u
            row = []
            for k in range(n):
                a = k / n * TAU + tw
                q = r * (shape(a, u) if shape else 1.0)
                row.append(p[i] + bi * math.cos(a) * q + nrm * math.sin(a) * q * flat)
            rows.append(row)
        if closed:
            rows.append(rows[0])
        return self.loft(rows, mat, caps=not closed, tint=tint)

    def slab(self, P, T, nu, nv, mat, tint=1.0, side=(0, 0, 1)):
        """Beidseitige Platte: Fläche P(u,v), halbe Dicke T(u,v) entlang `side`."""
        s = np.array(side, float)
        rows = []
        for i in range(nu + 1):
            u = i / nu
            q = [np.array(P(u, j / nv), float) for j in range(nv + 1)]
            h = [T(u, j / nv) for j in range(nv + 1)]
            rows.append([q[j] + s * h[j] for j in range(nv + 1)] + [q[j] - s * h[j] for j in range(nv, -1, -1)])
        m = mat
        if callable(mat):
            def m(i, j):
                jj = j if j < nv else (nv - 1 if j == nv else (2 * nv - j if j <= 2 * nv else 0))
                return mat((i + 0.5) / nu, (jj + 0.5) / nv)
        return self.loft(rows, m, tint=tint)

    def plate(self, outline, th, mat, bevel=0.003, tint=1.0, face=None):
        """Platte aus 2D-Umriss (x, y), Dicke th in z, umlaufend gefast."""
        o = np.asarray(outline, float)
        if np.sum(o[:, 0] * np.roll(o[:, 1], -1) - np.roll(o[:, 0], -1) * o[:, 1]) < 0:
            o = o[::-1]
        a = o - np.roll(o, 1, 0)
        b = np.roll(o, -1, 0) - o
        a /= np.linalg.norm(a, axis=1)[:, None] + 1e-12
        b /= np.linalg.norm(b, axis=1)[:, None] + 1e-12
        na = np.stack([-a[:, 1], a[:, 0]], 1)
        nb = np.stack([-b[:, 1], b[:, 0]], 1)
        m = na + nb
        m /= np.maximum(np.sum(m * na, 1), 0.45)[:, None] * np.linalg.norm(m, axis=1)[:, None] ** 0 + 1e-12
        ins = o + m * bevel / np.maximum(1.0, np.linalg.norm(m, axis=1))[:, None]
        h = th / 2
        bz = min(bevel, h * 0.9)
        z = lambda q, k: np.column_stack([q, np.full(len(q), k)])
        N = len(o)
        rows = [z(ins, -h), z(o, -h + bz), z(o, h - bz), z(ins, h)]
        k = self.loft(rows, mat, caps=False, tint=tint)
        cap = face or mat
        self.f.append([k + j for j in range(N)][::-1]); self.m.append(cap)
        self.f.append([k + 3 * N + j for j in range(N)]); self.m.append(cap)

    def box(self, size, mat, bevel=0.003, tint=1.0):
        x, y, z = [s / 2 for s in size]
        self.plate([(-x, -y), (x, -y), (x, y), (-x, y)], z * 2, mat, bevel, tint)

    def ball(self, r, mat, n=12, m=8, pos=(0, 0, 0), sc=(1, 1, 1), tint=1.0, shape=None):
        rows = []
        for i in range(m + 1):
            a = -math.pi / 2 + math.pi * i / m
            a = max(-math.pi / 2 + 0.02, min(math.pi / 2 - 0.02, a))
            row = []
            for k in range(n):
                b = k / n * TAU
                d = V(math.cos(a) * math.cos(b), math.sin(a), math.cos(a) * math.sin(b))
                q = r * (shape(d) if shape else 1.0)
                row.append(d * q * np.array(sc) + np.array(pos))
            rows.append(row)
        return self.loft(rows, mat, tint=tint)

    def gem(self, r, h, mat, n=6, pos=(0, 0, 0), waist=0.35, tint=1.0, turn=0.0, low=None):
        """Kristall: Doppelspitze mit Schulter."""
        low = h if low is None else low
        with self.at(xf(pos)):
            self.lathe([(-low, r * 0.06), (-low * waist, r), (h * waist, r * 0.92), (h, r * 0.05)], n, mat, tint=tint, turn=turn)

    def ring(self, R, r, mat, n=28, m=6, flat=1.0, tint=1.0, a0=0.0, a1=TAU):
        """Ring in der xy-Ebene."""
        full = abs(a1 - a0 - TAU) < 1e-6
        k = n if full else n + 1
        p = [(math.cos(a0 + (a1 - a0) * i / n) * R, math.sin(a0 + (a1 - a0) * i / n) * R, 0) for i in range(k)]
        return self.tube(p, r, m, mat, flat=flat, tint=tint, closed=full, ref=(0, 0, 1))

    def strip(self, pts, nrms, w, h, mat, tint=1.0):
        """Aufgelegte Leiste mit dreieckigem Querschnitt (Einlage, Gravur, Riss).
        pts: Punkte auf der Oberfläche, nrms: Normale(n), w: halbe Breite (Zahl/Liste)."""
        p = np.asarray(pts, float)
        N = np.asarray(nrms, float)
        if N.ndim == 1:
            N = np.tile(N, (len(p), 1))
        t = np.gradient(p, axis=0)
        t /= np.linalg.norm(t, axis=1)[:, None] + 1e-12
        s = np.cross(N, t)
        w = np.ones(len(p)) * w
        rows = [[p[i] - s[i] * w[i] - N[i] * h, p[i] + N[i] * h, p[i] + s[i] * w[i] - N[i] * h] for i in range(len(p))]
        return self.loft(rows, mat, tint=tint)

    # ---------------------------------------------------------------- Griffe

    def grip(self, y0, y1, r=0.0145, mat="leather_dark", turns=9, depth=0.0016, rx=1.12, rz=0.9, n=12, belly=0.0008, core=None, res=4):
        """Gewickelter, leicht bauchiger Griff mit schraubenförmigen Wülsten."""
        rows = []
        S = max(6, int(turns * res))
        for i in range(S + 1):
            u = i / S
            y = lerp(y0, y1, u)
            row = []
            for k in range(n):
                a = k / n * TAU
                ph = (u * turns - k / n) % 1.0
                q = r + belly * math.sin(u * math.pi) + depth * (1 - (2 * ph - 1) ** 2) - depth * 0.5
                row.append((math.cos(a) * q * rx, y, math.sin(a) * q * rz))
            rows.append(row)
        tint = lambda p: 0.8 + 0.2 * noise1(p[1] * 90, 2)
        self.loft(rows, mat, tint=tint)

    def wire(self, y0, y1, r, th, turns, mat, rx=1.12, rz=0.9, sgn=1, n=5, res=12):
        S = int(turns * res)
        p = [(math.cos(sgn * i / res * TAU) * r * rx, lerp(y0, y1, i / S), math.sin(sgn * i / res * TAU) * r * rz) for i in range(S + 1)]
        self.tube(p, th, n, mat)

    def braid(self, y0, y1, r=0.0145, mat="leather_dark", under="cloth", turns=5, rx=1.15, rz=0.85, w=0.0042, th=0.0014):
        """Gekreuzte Bandwicklung (Tsuka-ito)."""
        self.lathe([(y0, r), (y1, r)], 12, under, rx, rz)
        for sgn, ph in ((1, 0.0), (-1, 0.0), (1, 0.5), (-1, 0.5)):
            S = int(turns * 9)
            rows = []
            for i in range(S + 1):
                a = sgn * i / 9 * TAU + ph * TAU
                y = lerp(y0, y1, i / S)
                c, s = math.cos(a), math.sin(a)
                lift = th * (1.0 + 0.45 * sgn * math.cos(2 * a))
                e = lambda q, dy: (c * (r + q) * rx, min(max(y + dy, y0), y1), s * (r + q) * rz)
                rows.append([e(-0.001, -w), e(lift, -w * 0.6), e(lift, w * 0.6), e(-0.001, w)])
            self.loft(rows, mat)

    def rivets(self, pts, r, mat, nrm=(0, 0, 1), n=6):
        for p in pts:
            with self.at(align(nrm, p)):
                self.lathe([(-r * 0.3, r), (r * 0.3, r * 0.85), (r * 0.65, r * 0.3)], n, mat)

    # ---------------------------------------------------------------- Abschluss

    def object(self, name, sharp=34.0, uv=3.0, ao=0.75, ao_dist=0.09, bones=None, xform=None):
        """Erzeugt das Blender-Objekt. Spielachsen -> Blender (z oben)."""
        P = np.array(self.v)
        W = lambda p: (p[0], -p[2], p[1])
        me = bpy.data.meshes.new(name)
        bm = bmesh.new()
        idx = bm.verts.layers.int.new("orig")
        vs = [bm.verts.new(W(p)) for p in P]
        for i, v in enumerate(vs):
            v[idx] = i
        names = []
        for fc, mt in zip(self.f, self.m):
            if mt not in names:
                names.append(mt)
            try:
                f = bm.faces.new([vs[i] for i in fc])
            except ValueError:
                continue
            f.material_index = names.index(mt)
            f.smooth = True
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-6)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        # Verschattung in den Ecken
        bm.normal_update()
        shade = {}
        if ao > 0:
            tree = BVHTree.FromBMesh(bm)
            dirs = []
            for k in range(22):
                z = (k + 0.5) / 22
                a = k * 2.39996
                q = math.sqrt(1 - z * z)
                dirs.append((math.cos(a) * q, math.sin(a) * q, z))
            for v in bm.verts:
                n = v.normal
                if n.length < 0.5:
                    shade[v[idx]] = 1.0
                    continue
                t = n.orthogonal().normalized()
                b = n.cross(t)
                o = v.co + n * 0.0012
                hit = 0.0
                for d in dirs:
                    r = tree.ray_cast(o, t * d[0] + b * d[1] + n * d[2], ao_dist)
                    if r[0] is not None:
                        hit += 1.0 - 0.6 * r[3] / ao_dist
                shade[v[idx]] = 1.0 - ao * hit / len(dirs)
        uvl = bm.loops.layers.uv.new("UVMap")
        orig = {}
        for f in bm.faces:
            n = f.normal
            ax = max(range(3), key=lambda k: abs(n[k]))
            for l in f.loops:
                c = l.vert.co
                q = [(c.y, c.z), (c.x, c.z), (c.x, c.y)][ax]
                # Holzmaserung läuft entlang des Schafts
                if names[f.material_index] in ("wood", "ebony", "ivory", "bark"):
                    q = (q[1], q[0])
                l[uvl].uv = (q[0] * uv + ax * 0.31, q[1] * uv)
        order = [v[idx] for v in bm.verts]
        bm.to_mesh(me)
        bm.free()
        me.set_sharp_from_angle(angle=math.radians(sharp))
        col = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        for i, o in enumerate(order):
            s = shade.get(o, 1.0)
            c = self.c[o]
            col.data[i].color = (c[0] * s, c[1] * s, c[2] * s, 1.0)
        for n in names:
            me.materials.append(material(n))
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        if any(w is not None for w in self.w):
            for i, o in enumerate(order):
                w = self.w[o]
                if callable(w):
                    w = w(self.v[o])
                for bn, val in (w or {}).items():
                    if val > 0.001:
                        g = ob.vertex_groups.get(bn) or ob.vertex_groups.new(name=bn)
                        g.add([i], float(val), "REPLACE")
        return ob


def material(n):
    m = bpy.data.materials.get(n)
    if m is None:
        m = bpy.data.materials.new(n)
    return m


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def leeren():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export(path, **kw):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=False,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_materials="EXPORT", export_image_format="NONE", **kw)


# ------------------------------------------------------------------ Klingen

class Klinge:
    """Klinge mit echtem Querschnitt.

    W(t), T(t): halbe Breite und halbe Dicke entlang t = 0..1, fuller = (Breite, Tiefe, Ende)
    in Anteilen, bend(t) -> x-Versatz der Mittellinie. einseitig: Rücken bei -x.
    """

    def __init__(self, b, y0, y1, W, T, n=26, fuller=None, bend=None, bevel=0.3, einseitig=False,
                 mats=("steel", "edge", "darksteel"), ts=None, nick=0.0, seed=1.0, twin=False, tint=1.0, wave=None, caps=True):
        self.y0, self.y1, self.W, self.T = y0, y1, W, T
        self.bend = bend or (lambda t: 0.0)
        self.fuller = fuller
        self.bevel = bevel
        self.eins = einseitig
        if ts is None:
            ts = [1 - (1 - i / n) ** 1.35 for i in range(n + 1)]
        self.twin = twin
        rows = []
        for t in ts:
            c, dx, dy = self._frame(t)
            row = []
            cols = self.cols(t)
            for i, (s, h) in enumerate(cols):
                w = W(t)
                q = s * w
                if nick and abs(s) > 0.97:
                    q -= math.copysign(nick * max(0.0, noise1(t * 60 + s * 17, seed)) ** 2 * w, s)
                if wave and abs(s) > 0.97:
                    q += wave(t, math.copysign(1, s))
                row.append((c[0] + dx[0] * q, c[1] + dx[1] * q, h * T(t)))
            rows.append(row)
        half = len(rows[0]) // 2
        kinds = self.kinds()
        m = lambda i, j: {"b": mats[0], "e": mats[1], "f": mats[2]}[kinds[j]]
        b.loft(rows, m, tint=tint, caps=caps)

    def _frame(self, t):
        e = 1e-3
        L = self.y1 - self.y0
        t0, t1 = max(0.0, t - e), min(1.0, t + e)
        d = V(self.bend(t1) - self.bend(t0), (t1 - t0) * L)
        d /= np.linalg.norm(d)
        return V(self.bend(t), self.y0 + t * L), V(d[1], -d[0]), d

    def half(self, t):
        """Oberseite von Schneide +1 bis -1: (Breitenanteil, Höhenanteil, Art)."""
        k = 1 - self.bevel
        if self.eins:
            return [(1, 0, "e"), (k, 0.62, "b"), (0.05, 1.0, "b"), (-0.78, 0.9, "b"), (-1, 0.55, "b")]
        if not self.fuller:
            return [(1, 0, "e"), (k, 0.55, "b"), (0.0, 1.0, "b"), (-k, 0.55, "e")]
        fw, fd, fe = self.fuller
        g = 1 - smooth(fe - 0.12, fe, t)
        d = 1 - fd * g
        if self.twin:
            r = fw * 0.32
            return [(1, 0, "e"), (k, 0.6, "b"), (fw, 1, "f"), (fw * 0.72, d, "f"), (r, 1.0, "b"), (-r, 1.0, "f"), (-fw * 0.72, d, "f"), (-fw, 1, "b"), (-k, 0.6, "e")]
        return [(1, 0, "e"), (k, 0.6, "b"), (fw, 1, "f"), (fw * 0.6, d, "f"), (-fw * 0.6, d, "f"), (-fw, 1, "b"), (-k, 0.6, "e")]

    def cols(self, t):
        h = self.half(t)
        up = [(a, z) for a, z, _ in h]
        lo = [(a, -z) for a, z, _ in h[::-1]]
        if self.eins:
            return up + lo[:-1]
        return up + [(-1, 0)] + lo[:-1]

    def kinds(self):
        k = [x[2] for x in self.half(0.0)]
        if self.eins:
            return k[:-1] + ["b"] + k[:-1][::-1]
        return k + k[::-1]

    def auf(self, y, x, side=1):
        """Punkt auf der Fläche bei Höhe y und Querversatz x (Meter)."""
        t = (y - self.y0) / (self.y1 - self.y0)
        c, dx, _ = self._frame(t)
        w = self.W(t)
        s = max(-1, min(1, x / max(w, 1e-6)))
        h = [(a, z) for a, z, _ in self.half(t)][::-1]
        if not self.eins:
            h = [(-1, 0)] + h
        z = np.interp(s, [a for a, _ in h], [z for _, z in h]) * self.T(t)
        return V(c[0] + dx[0] * x, c[1] + dx[1] * x, z * side)

    def einlage(self, b, pfad, w, mat, h=0.0007, sides=(1, -1), tint=1.0):
        """Leiste auf der Klinge, pfad: [(y, x), ...]."""
        for s in sides:
            p = [self.auf(y, x, s) for y, x in pfad]
            b.strip(p, (0, 0, s), w, h, mat, tint)


def riss(y0, y1, amp, n, seed, x0=0.0, drift=0.0):
    """Gezackter Pfad (y, x) entlang der Klinge."""
    out = []
    for i in range(n + 1):
        u = i / n
        out.append((lerp(y0, y1, u) + (hsh(i, seed + 5) - 0.5) * (y1 - y0) / n * 0.7,
                    x0 + drift * u + (hsh(i, seed) - 0.5) * 2 * amp * (0.35 + 0.65 * math.sin(math.pi * min(1, u + 0.12)))))
    return out


RUNEN = [
    [[(0, 0), (0, 2)], [(0, 2), (1, 1.4)], [(0, 1.3), (1, 0.7)]],
    [[(0, 0), (0, 2)], [(0, 2), (1, 1.5), (0, 1), (1, 0)]],
    [[(0, 0), (0.5, 2), (1, 0)], [(0.2, 0.8), (0.8, 0.8)]],
    [[(0.5, 0), (0.5, 2)], [(0, 1.5), (0.5, 2), (1, 1.5)]],
    [[(0, 0), (1, 2)], [(1, 0), (0, 2)]],
    [[(0, 0), (0, 2), (1, 1), (0, 0)]],
    [[(0, 2), (0, 0.6), (1, 1.4), (1, 0)]],
    [[(0.5, 0), (0.5, 1), (0, 2)], [(0.5, 1), (1, 2)]],
]


def runen(kl, b, y0, dy, count, size, mat, seed=0, w=0.0011, h=0.0007):
    for i in range(count):
        g = RUNEN[int(hsh(i, seed) * len(RUNEN)) % len(RUNEN)]
        for st in g:
            kl.einlage(b, [(y0 + i * dy + p[1] * size * 0.5, (p[0] - 0.5) * size * 0.62) for p in st], w, mat, h)


# ------------------------------------------------------------ Bogenklingen

def bogenklinge(b, pfad, W, T, mats=("steel", "edge"), n=40, innen=1, tint=1.0):
    """Klinge entlang eines 2D-Pfads [(x, y), ...]. W(t) volle Breite, T(t) halbe Dicke.
    innen=+1: Schneide links der Laufrichtung, -1: rechts. Liefert Funktion für Punkte auf der Fläche."""
    p = curve(pfad, n + 1)
    d = np.gradient(p, axis=0)
    d /= np.linalg.norm(d, axis=1)[:, None] + 1e-12
    nr = np.stack([-d[:, 1], d[:, 0]], 1) * innen
    # (Breite -0.5 Rücken .. +0.5 Schneide, Dicke)
    prof = [(-0.5, 0.45), (-0.34, 0.95), (0.0, 1.0), (0.24, 0.62), (0.5, 0.0), (0.24, -0.62), (0.0, -1.0), (-0.34, -0.95), (-0.5, -0.45)]
    rows = []
    for i in range(n + 1):
        t = i / n
        rows.append([(p[i][0] + nr[i][0] * a * W(t), p[i][1] + nr[i][1] * a * W(t), h * T(t)) for a, h in prof])
    b.loft(rows, lambda i, j: mats[1] if j in (3, 4) else mats[0], tint=tint)

    def auf(t, a, side=1):
        i = int(round(min(1, max(0, t)) * n))
        h = np.interp(a, [q for q, _ in prof[:5]], [z for _, z in prof[:5]])
        return V(p[i][0] + nr[i][0] * a * W(i / n), p[i][1] + nr[i][1] * a * W(i / n), h * T(i / n) * side)
    return auf
