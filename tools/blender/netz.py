"""Kleine Netzwerkstatt für die Weltmodelle: Netze aus Zahlen bauen, ohne Blender-Operatoren.

Koordinaten wie in Godot (y nach oben, z nach vorn). Beim Ausgeben wird nach Blender gedreht,
der glTF-Export dreht zurück. Eckfarben: r = Windbeweglichkeit, g = Helligkeit, b = Schnee/Moos oben.
"""
import math, os, random
import numpy as np

ATLAS = {n: i for i, n in enumerate(["nadel", "laub", "farn", "gras", "weizen", "dorn", "kraut", "moos"])}


def v(*a):
    return np.array(a, float)


def norm(a):
    l = np.linalg.norm(a)
    return a / l if l > 1e-9 else v(0, 1, 0)


def rot(axis, ang):
    x, y, z = norm(np.asarray(axis, float))
    c, s = math.cos(ang), math.sin(ang)
    C = 1 - c
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s], [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def euler(rx, ry, rz):
    """Reihenfolge wie Godot (YXZ)"""
    return rot((0, 1, 0), ry) @ rot((1, 0, 0), rx) @ rot((0, 0, 1), rz)


# ---- Rauschen
_r = np.random.default_rng(5)
_G = _r.random((32, 32, 32))


def noise(p):
    """Wertrauschen -1..1"""
    p = np.asarray(p, float)
    i = np.floor(p).astype(int)
    f = p - i
    f = f * f * (3 - 2 * f)
    o = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[0] if dx else 1 - f[0]) * (f[1] if dy else 1 - f[1]) * (f[2] if dz else 1 - f[2])
                o += w * _G[(i[0] + dx) % 32, (i[1] + dy) % 32, (i[2] + dz) % 32]
    return o * 2 - 1


def fbm(p, n=3):
    a, s, o = 1.0, 0.0, 0.0
    p = np.asarray(p, float)
    for k in range(n):
        o += a * noise(p * 2 ** k + 17.3 * k)
        s += a
        a *= 0.5
    return o / s


class Netz:
    def __init__(self, name, seed=0):
        self.name = name
        self.R = random.Random(seed or name)
        self.P, self.N, self.C = [], [], []
        self.F, self.U, self.M = [], [], []
        self.mats = []

    def mat(self, n):
        if n not in self.mats:
            self.mats.append(n)
        return self.mats.index(n)

    def vert(self, p, n=None, c=(0, 1, 0)):
        self.P.append(np.asarray(p, float))
        self.N.append(None if n is None else norm(np.asarray(n, float)))
        self.C.append(c)
        return len(self.P) - 1

    def face(self, idx, uv, m):
        self.F.append(tuple(idx))
        self.U.append([tuple(u) for u in uv])
        self.M.append(self.mat(m))

    # ---- Grundkörper
    def tube(self, pts, rad, mat, sides=7, vs=1.0, us=1.0, col=None, cap=True, ridge=0.0, tip=False):
        """Schlauch entlang pts. col(t) -> Eckfarbe"""
        pts = [np.asarray(p, float) for p in pts]
        n = len(pts)
        t0 = norm(pts[1] - pts[0])
        u = norm(np.cross(t0, v(0, 0, 1) if abs(t0[2]) < 0.9 else v(1, 0, 0)))
        rings, L = [], 0.0
        ph = [self.R.uniform(-1, 1) for _ in range(sides)]
        for i in range(n):
            t = norm(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
            u = norm(u - t * np.dot(u, t))
            w = np.cross(t, u)
            if i:
                L += np.linalg.norm(pts[i] - pts[i - 1])
            c = col(i / (n - 1)) if col else (0, 1, 0)
            ring = []
            for k in range(sides + 1):
                a = k * math.tau / sides
                d = u * math.cos(a) + w * math.sin(a)
                r = rad[i] * (1 + ridge * ph[k % sides])
                ring.append(self.vert(pts[i] + d * r, d, c))
            rings.append((ring, L))
        for i in range(n - 1):
            a, la = rings[i]
            b, lb = rings[i + 1]
            for k in range(sides):
                self.face((a[k], a[k + 1], b[k + 1], b[k]), [(k / sides * us, la * vs), ((k + 1) / sides * us, la * vs), ((k + 1) / sides * us, lb * vs), (k / sides * us, lb * vs)], mat)
        if cap:
            for (ring, l), s in ((rings[-1], 1), (rings[0], -1)):
                if s < 0 and tip:
                    continue
                i = -1 if s > 0 else 0
                t = norm(pts[-1] - pts[-2]) if s > 0 else norm(pts[0] - pts[1])
                c = col(1.0 if s > 0 else 0.0) if col else (0, 1, 0)
                m = self.vert(pts[i], t, c)
                ids = [self.vert(self.P[q], t, c) for q in ring[:-1]]
                for k in range(sides):
                    a, b = ids[k], ids[(k + 1) % sides]
                    f = (m, a, b) if s > 0 else (m, b, a)
                    self.face(f, [(0.5, 0.5), (0.4, 0.4), (0.6, 0.4)], mat)

    def box(self, c, size, mat, R=None, uv=0.5, col=(0, 1, 0), taper=1.0, lie=False):
        """Quader mit passend skalierten UVs. taper verjüngt die Oberseite."""
        c = np.asarray(c, float)
        h = np.asarray(size, float) / 2
        R = np.eye(3) if R is None else R
        o = self.R.random()
        for ax in range(3):
            for s in (-1, 1):
                n = np.zeros(3); n[ax] = s
                a, b = [(1, 2), (2, 0), (0, 1)][ax]
                ids, uvs = [], []
                for sa, sb in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = np.zeros(3)
                    p[ax] = s * h[ax]; p[a] = sa * h[a]; p[b] = sb * h[b]
                    if p[1] > 0:
                        p[0] *= taper; p[2] *= taper
                    ids.append(self.vert(c + R @ p, R @ n, col))
                    # Maserung entlang der längsten Kante
                    la, lb = p[a], p[b]
                    if lie:
                        # Mauerwerk: Schichten immer waagerecht
                        uvs.append((lb * uv + o, la * uv + o) if a == 1 else (la * uv + o, lb * uv + o))
                    elif h[b] >= h[a]:
                        uvs.append((lb * uv + o, la * uv + o))
                    else:
                        uvs.append((la * uv + o, lb * uv + o))
                if s < 0:
                    ids, uvs = ids[::-1], uvs[::-1]
                self.face(ids, uvs, mat)

    def beam(self, a, b, w, h, mat, up=(0, 1, 0), uv=0.5, col=(0, 1, 0)):
        """Balken von a nach b"""
        a, b = np.asarray(a, float), np.asarray(b, float)
        z = norm(b - a)
        upv = np.asarray(up, float)
        if abs(np.dot(z, upv)) > 0.97:
            upv = v(1, 0, 0)
        x = norm(np.cross(upv, z))
        y = np.cross(z, x)
        self.box((a + b) / 2, (w, h, np.linalg.norm(b - a)), mat, np.column_stack([x, y, z]), uv, col)

    def card(self, p, d, side, l, w, cell, mat, droop=0.0, seg=2, fold=0.0, sway=(0.2, 1.0), n=None, bright=1.0, snow=0.0, flip=False):
        """Blattkarte aus dem Atlas: Fuß p, Richtung d, Breite entlang side. fold = Dachfaltung."""
        p = np.asarray(p, float); d = norm(np.asarray(d, float)); side = norm(np.asarray(side, float))
        side = norm(side - d * np.dot(side, d))
        up = np.cross(side, d)
        if up[1] < 0:
            up = -up
        i = ATLAS[cell]
        u0, v0 = (i % 4) / 4, 1 - (i // 4) / 2       # oben links in Blender-UV
        cols = 3 if fold else 2
        rows, pos, dd = [], p.copy(), d.copy()
        for k in range(seg + 1):
            t = k / seg
            ids = []
            for j in range(cols):
                x = j / (cols - 1) - 0.5
                q = pos + side * x * w - up * abs(x) * 2 * fold * w * 0.5
                nn = up if n is None else n(q)
                ids.append((self.vert(q, nn, (sway[0] + (sway[1] - sway[0]) * t, bright * (0.62 + 0.38 * t), snow)), (u0 + (0.004 + 0.992 * (0.5 - x if flip else 0.5 + x)) / 4, v0 - (0.004 + 0.992 * (t if cell == "moos" else 1 - t)) / 2)))
            rows.append(ids)
            pos = pos + dd * l / seg
            dd = norm(dd + v(0, -droop / seg, 0))
        for k in range(seg):
            for j in range(cols - 1):
                q = [rows[k][j], rows[k][j + 1], rows[k + 1][j + 1], rows[k + 1][j]]
                self.face([a[0] for a in q], [a[1] for a in q], mat)

    def tuft(self, r, h, w, cell, mat, n=3, lean=0.25, c=(0, 0, 0), snow=0.0, seg=2, bright=1.0, up_n=0.8):
        """Büschel aus gekreuzten Karten"""
        o = self.R.random() * math.tau
        for k in range(n):
            a = o + k * math.pi / n + self.R.uniform(-0.2, 0.2)
            s = v(math.cos(a), 0, math.sin(a))
            f = v(-math.sin(a), 0, math.cos(a)) * self.R.choice([-1, 1])
            hh = h * self.R.uniform(0.82, 1.1)
            self.card(np.asarray(c, float) + f * self.R.uniform(-r, r) - v(0, 0.04 * h, 0), norm(v(0, 1, 0) + f * self.R.uniform(0, lean)), s, hh, w * self.R.uniform(0.85, 1.1), cell, mat,
                      droop=self.R.uniform(-0.1, 0.25), seg=seg, sway=(0.0, 1.0), n=lambda q: v(q[0] * 0.5, up_n, q[2] * 0.5) + f * 0.25, snow=snow, flip=self.R.random() < 0.5, bright=bright)

    def blob(self, c, r, mat, res=6, amp=0.25, freq=1.0, col=None, uv=0.6, squash=1.0, facet=False, seed=0.0, flat_bottom=None, flat_top=None):
        """Verformte Kugel (Würfelkugel) für Steine, Pilzhüte, Schneehauben. r = (x, y, z)"""
        c = np.asarray(c, float); r = np.asarray(r, float)
        grid = {}
        for ax in range(3):
            for s in (-1, 1):
                a, b = [(1, 2), (2, 0), (0, 1)][ax]
                for i in range(res):
                    for j in range(res):
                        q = []
                        for di, dj in ((0, 0), (1, 0), (1, 1), (0, 1)):
                            p = np.zeros(3)
                            p[ax] = s; p[a] = (i + di) / res * 2 - 1; p[b] = (j + dj) / res * 2 - 1
                            key = tuple(np.round(p, 5))
                            if key not in grid:
                                d = norm(np.tan(p * math.pi / 4))
                                k = 1 + amp * fbm(d * freq + seed + 3.1, 3)
                                pp = d * r * k
                                if flat_bottom is not None and pp[1] < flat_bottom:
                                    pp[1] = flat_bottom + (pp[1] - flat_bottom) * 0.15
                                if flat_top is not None and pp[1] > flat_top:
                                    pp[1] = flat_top + (pp[1] - flat_top) * 0.08
                                pp += c
                                grid[key] = (self.vert(pp, None, col(d) if col else (0, 1, max(0, d[1]))), pp)
                            q.append(grid[key])
                        if s < 0:
                            q = q[::-1]
                        pts = [x[1] for x in q]
                        if facet:
                            m = [self.vert(x, None, self.C[y[0]]) for x, y in zip(pts, q)]
                        else:
                            m = [x[0] for x in q]
                        self.face(m, [(pt[a] * uv, pt[b] * uv) for pt in pts], mat)

    def sheet(self, fn, nu, nv, mat, col=None, uv=0.5, flip=False, double=False):
        """Fläche aus fn(u, v) -> Punkt, u und v von 0 bis 1"""
        ids = [[self.vert(fn(i / nu, j / nv), None, col(i / nu, j / nv) if col else (0, 1, 0)) for j in range(nv + 1)] for i in range(nu + 1)]
        for i in range(nu):
            for j in range(nv):
                q = [ids[i][j], ids[i + 1][j], ids[i + 1][j + 1], ids[i][j + 1]]
                lu = np.linalg.norm(self.P[ids[nu][0]] - self.P[ids[0][0]]) or 1
                lv = np.linalg.norm(self.P[ids[0][nv]] - self.P[ids[0][0]]) or 1
                t = [(i / nu * lu * uv, j / nv * lv * uv), ((i + 1) / nu * lu * uv, j / nv * lv * uv), ((i + 1) / nu * lu * uv, (j + 1) / nv * lv * uv), (i / nu * lu * uv, (j + 1) / nv * lv * uv)]
                if flip:
                    q, t = q[::-1], t[::-1]
                self.face(q, t, mat)

    def merge(self, o, R=None, t=(0, 0, 0), s=1.0):
        R = np.eye(3) if R is None else R
        k = len(self.P)
        for p, n, c in zip(o.P, o.N, o.C):
            self.P.append(R @ (p * s) + np.asarray(t, float)); self.N.append(None if n is None else R @ n); self.C.append(c)
        for f, u, m in zip(o.F, o.U, o.M):
            self.F.append(tuple(i + k for i in f)); self.U.append(u); self.M.append(self.mat(o.mats[m]))

    def finish(self):
        """Fehlende Normalen aus den Flächen mitteln"""
        acc = [np.zeros(3) for _ in self.P]
        for f in self.F:
            a = self.P[f[1]] - self.P[f[0]]; b = self.P[f[-1]] - self.P[f[0]]
            n = np.cross(a, b)
            if len(f) == 4:
                n = n + np.cross(self.P[f[2]] - self.P[f[1]], self.P[f[0]] - self.P[f[1]])
            for i in f:
                acc[i] = acc[i] + n
        for i, n in enumerate(self.N):
            if n is None:
                self.N[i] = norm(acc[i])

    @property
    def tris(self):
        return sum(len(f) - 2 for f in self.F)


def export(netze, path):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = {}
    B = lambda p: (p[0], -p[2], p[1])
    total = 0
    for o in netze:
        o.finish()
        me = bpy.data.meshes.new(o.name)
        me.from_pydata([B(p) for p in o.P], [], o.F)
        for m in o.mats:
            if m not in mats:
                mats[m] = bpy.data.materials.new(m)
                mats[m].use_backface_culling = True
            me.materials.append(mats[m])
        me.polygons.foreach_set("material_index", o.M)
        me.polygons.foreach_set("use_smooth", [True] * len(o.F))
        uv = me.uv_layers.new(name="UVMap")
        flat = []
        for u in o.U:
            for a in u:
                flat += [a[0], a[1]]
        uv.data.foreach_set("uv", flat)
        ca = me.color_attributes.new(name="Col", type="FLOAT_COLOR", domain="POINT")
        cc = []
        for c in o.C:
            cc += [min(1, max(0, c[0])), min(1, max(0, c[1])), min(1, max(0, c[2])), 1.0]
        ca.data.foreach_set("color", cc)
        me.color_attributes.active_color = ca
        me.normals_split_custom_set_from_vertices([B(n) for n in o.N])
        me.validate()
        ob = bpy.data.objects.new(o.name, me)
        bpy.context.scene.collection.objects.link(ob)
        total += o.tris
        print("%-22s %6d Dreiecke  %s" % (o.name, o.tris, ",".join(o.mats)))
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(path), export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_normals=True, export_texcoords=True, export_animations=False, export_apply=False)
    print("gesamt", total, "->", path, os.path.getsize(path) // 1024, "KB")
