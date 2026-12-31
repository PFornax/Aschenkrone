"""Gras und Stein des Felsens in Weltgröße -> felsen_gras_farbe.jpg, _gras_normal.png, _gras_maske.png, _grob.jpg

Die Wiese auf dem Felsen ist mit gebacken und würde beim Skalieren mitwachsen. Deshalb gibt es eine
kachelbare Wiese (3 x 3 m) und eine Maske, wo auf dem Felsen Gras liegt. felsen.gdshader legt die
Kachel in Weltkoordinaten auf. Beim Stein genauso: Körnung aus rock_alb/rock_nrm in Weltgröße,
felsen_grob.jpg behält nur die groben Flecken und Schatten der gebackenen Farbe.
Aufruf nach felsen.py:  python3 tools/blender/felsen_gras.py
"""
import os
import sys

import bpy
import numpy as np

HIER = os.path.dirname(os.path.abspath(__file__))
sys.argv = sys.argv[:1]
quelle = open(os.path.join(HIER, "felsen.py"), encoding="utf-8").read()
f = {"__name__": "felsen", "__file__": os.path.join(HIER, "felsen.py")}
exec(compile(quelle[:quelle.index("# ================================================================ Ablauf")], "felsen.py", "exec"), f)
ZIEL, KACHEL, PX = f["ZIEL"], 3.0, 1024
f["GROESSE"] = PX
r = np.random.default_rng(3)

for d in (bpy.data.objects, bpy.data.meshes):
    for x in list(d):
        d.remove(x)
f["materialien"]()


# Halme auf einer Kachel, am Rand herum fortgesetzt. Bewusst ohne große Flecken, die würden das
# Kachelmuster verraten; die Flecken macht der Shader.
n = 60000
o = np.concatenate([r.uniform(0, KACHEL, (n, 2)), np.full((n, 1), -0.015)], 1)
h = r.uniform(0.07, 0.16, n)
w = r.uniform(0, 2 * np.pi, n)
neig = np.stack([np.cos(w), np.sin(w)], 1) * (r.uniform(0.35, 1.2, n) * h)[:, None]
q = np.concatenate([np.stack([-np.sin(w), np.cos(w)], 1) * r.uniform(0.004, 0.008, n)[:, None], np.zeros((n, 1))], 1)
mitte = o + np.concatenate([neig * 0.35, (h * 0.62)[:, None]], 1)
spitze = o + np.concatenate([neig, h[:, None]], 1)
v = np.stack([o - q, o + q, mitte - q * 0.75, mitte + q * 0.75, spitze], 1)
ton = np.clip(r.normal(0.5, 0.2, n), 0, 1)
vs, ts = [], []
for dx in (-1, 0, 1):
    for dy in (-1, 0, 1):
        u = v + np.array([dx, dy, 0]) * KACHEL
        nah = ((u[:, 0, :2] > -0.3) & (u[:, 0, :2] < KACHEL + 0.3)).all(1)
        vs.append(u[nah])
        ts.append(ton[nah])
v, ton = np.concatenate(vs), np.concatenate(ts)
b = np.arange(len(v))[:, None] * 5
halme = f["netz"]("Halme", v.reshape(-1, 3), np.concatenate([b + (0, 3, 1), b + (0, 2, 3), b + (2, 4, 3)], 0), "K")
f["wert"](halme.data, "hoch", np.tile([0, 0, 0.6, 0.6, 1.0], len(v)))
f["wert"](halme.data, "ton", np.repeat(ton, 5))
halme.data.materials.append(f["MAT"]["halm"])
K = KACHEL
grund = f["netz"]("Grund", [(-1, -1, 0), (K + 1, -1, 0), (K + 1, K + 1, 0), (-1, K + 1, 0)], [(0, 1, 2, 3)], "K")
erde = f["Bau"]("erde")
erde.fertig(erde.misch((0.050, 0.052, 0.024), (0.075, 0.073, 0.033), 0.5), 0.95)
grund.data.materials.append(f["MAT"]["erde"])
ziel = f["netz"]("Kachel", [(0, 0, 0), (K, 0, 0), (K, K, 0), (0, K, 0)], [(0, 1, 2, 3)], "K")
ziel.data.uv_layers.new(name="UVMap").data.foreach_set("uv", np.array([0, 0, 1, 0, 1, 1, 0, 1], np.float32))
f["SPIEL"]["ob"], f["FEIN"]["fels"], f["FEIN"]["halme"] = ziel, grund, halme
f["backen_start"]()
f["backen"]("normal")
f["backen"]("farbe")
farbe = f["_lies"](f["BILD"]["farbe"])[..., :3]
f["_bild"]("felsen_gras_farbe", f["_srgb"](farbe), "sRGB", ".jpg")
f["_bild"]("felsen_gras_normal", f["_lies"](f["BILD"]["normal"])[..., :3], "Non-Color", ".png")
print("GRAS Mittelwert (linear):", farbe.mean((0, 1)).round(4))

# Maske aus der gebackenen Farbe: Gras ist oliv, Stein grau
im = bpy.data.images.load(os.path.join(ZIEL, "felsen_farbe.jpg"))
g = im.size[0]
a = np.empty(g * g * 4, np.float32)
im.pixels.foreach_get(a)
a = a.reshape(g, g, 4)[..., :3]
satt = (a[..., :2].mean(2) - a[..., 2]) / (a.max(2) + 0.02)
for _ in range(6):
    satt = (satt + sum(np.roll(satt, s, x) for s in (1, -1) for x in (0, 1))) / 5
satt = satt[::2, ::2]
m = f["stufe"](0.20, 0.32, satt)
f["_bild"]("felsen_gras_maske", np.repeat(m[..., None], 3, 2), "Non-Color", ".png")
print("GRAS Anteil: %.0f %%" % (m.mean() * 100), "Farbe:", (a[::2, ::2][m > 0.9] ** 2.2).mean(0).round(4))


# Grobe Steinfarbe: weichgezeichnet, die Körnung kommt von der Kachel. Gras mit Stein auffüllen.
lin = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
halb = lambda x: (x[::2, ::2] + x[1::2, ::2] + x[::2, 1::2] + x[1::2, 1::2]) / 4
lin, stein = halb(lin), (1 - m)[..., None]
MITTEL = lin[m < 0.05].mean(0)
zahl = halb(lin * stein + MITTEL * 0.02) / halb(stein + 0.02)
for _ in range(1):
    zahl = (zahl + sum(np.roll(zahl, s, x) for s in (1, -1) for x in (0, 1))) / 5
f["GROESSE"] = zahl.shape[0]
f["_bild"]("felsen_grob", f["_srgb"](zahl), "sRGB", ".jpg")
print("GROB Mittelwert (linear):", ", ".join("%.4f" % q for q in MITTEL))


# In Blender dasselbe Verhalten: Kachel in Weltkoordinaten über den Stein mischen
def blendermaterial(mat):
    nt = mat.node_tree
    b = nt.nodes["Principled BSDF"]
    if "Stein_Welt" in nt.nodes:
        return

    def knoten(typ, ort, **a):
        k = nt.nodes.new(typ)
        k.location = ort
        for x, y in a.items():
            setattr(k, x, y)
        return k

    def bild(name, ort, farbraum):
        k = knoten("ShaderNodeTexImage", ort)
        k.image = bpy.data.images.load(os.path.join(ZIEL, name))
        k.image.colorspace_settings.name = farbraum
        k.image.pack()
        return k
    L = nt.links.new

    def rechne(op, ort, x, y):
        k = knoten("ShaderNodeMath", ort, operation=op)
        for i, q in enumerate((x, y)):
            if isinstance(q, (int, float)):
                k.inputs[i].default_value = q
            else:
                L(q, k.inputs[i])
        return k.outputs[0]

    def farbmisch(ort, x, y, t, art="MIX"):
        k = knoten("ShaderNodeMix", ort, data_type="RGBA", blend_type=art)
        for i, q in ((0, t), (6, x), (7, y)):
            if hasattr(q, "is_output"):
                L(q, k.inputs[i])
            else:
                k.inputs[i].default_value = q
        return k.outputs[2]
    # Stein: Körnung in Weltgröße mal grobe Flecken
    ort = knoten("ShaderNodeNewGeometry", (-2300, 1700))
    korn = []
    for i, meter in enumerate((3.3, 1.22)):
        k = knoten("ShaderNodeVectorMath", (-2050, 1700 - i * 300), operation="SCALE", label="1 / %.1f m" % meter)
        k.inputs["Scale"].default_value = 1 / meter
        t = knoten("ShaderNodeTexImage", (-1850, 1700 - i * 300), projection="BOX", projection_blend=0.3)
        t.image = bpy.data.images.load(f["bildpfad"]("rock_alb.jpg"), check_existing=True)
        if not t.image.packed_file:
            t.image.pack()
        L(ort.outputs["Position"], k.inputs[0])
        L(k.outputs[0], t.inputs[0])
        g = knoten("ShaderNodeRGBToBW", (-1550, 1700 - i * 300))
        L(t.outputs[0], g.inputs[0])
        korn.append(g.outputs[0])
    summe = rechne("ADD", (-1200, 1600), rechne("MULTIPLY", (-1370, 1700), korn[0], 0.55), rechne("MULTIPLY", (-1370, 1450), korn[1], 0.45))
    rampe = knoten("ShaderNodeMapRange", (-1000, 1600), interpolation_type="SMOOTHSTEP")
    L(rechne("MULTIPLY_ADD", (-1100, 1400), summe, 0.75), rampe.inputs[0])
    rampe.inputs[0].links[0].from_node.inputs[2].default_value = 0.125
    rampe.inputs[1].default_value, rampe.inputs[2].default_value = 0.16, 0.46
    stein = farbmisch((-750, 1600), (0.026, 0.028, 0.032, 1), (0.158, 0.162, 0.167, 1), rampe.outputs[0])
    grob = bild("felsen_grob.jpg", (-1100, 2000), "sRGB")
    teil = farbmisch((-750, 2000), grob.outputs[0], (*[float(q) for q in MITTEL], 1), 1.0, "DIVIDE")
    neu = farbmisch((-500, 1700), stein, teil, 1.0, "MULTIPLY")
    neu.node.name = "Stein_Welt"
    bump = knoten("ShaderNodeBump", (-150, -200))
    bump.inputs["Strength"].default_value, bump.inputs["Distance"].default_value = 0.8, 0.07
    L(summe, bump.inputs["Height"])
    alt_n = b.inputs["Normal"].links[0].from_socket
    L(alt_n, bump.inputs["Normal"])
    L(bump.outputs[0], b.inputs["Normal"])
    if "Grasmaske" in nt.nodes:
        L(neu, next(l.to_node for l in nt.nodes["Grasmaske"].outputs[0].links).inputs[6])
        return
    maske = bild("felsen_gras_maske.png", (-700, 750), "Non-Color")
    maske.name = maske.label = "Grasmaske"
    geo = knoten("ShaderNodeNewGeometry", (-1300, 1050))
    mal = knoten("ShaderNodeVectorMath", (-1000, 1050), operation="SCALE", label="Weltgröße (1 / 3 m)")
    mal.inputs["Scale"].default_value = 1 / KACHEL
    gras = bild("felsen_gras_farbe.jpg", (-700, 1050), "sRGB")
    gras.projection, gras.projection_blend = "BOX", 0.3
    misch = knoten("ShaderNodeMix", (-250, 700), data_type="RGBA")
    L(geo.outputs["Position"], mal.inputs[0])
    L(mal.outputs[0], gras.inputs[0])
    L(maske.outputs[0], misch.inputs[0])
    L(neu, misch.inputs[6])
    L(gras.outputs[0], misch.inputs[7])
    L(misch.outputs[2], b.inputs["Base Color"])


if os.environ.get("FELSEN_BLEND"):          # vorhandene .blend umrüsten und speichern
    bpy.ops.wm.open_mainfile(filepath=os.environ["FELSEN_BLEND"])
    blendermaterial(bpy.data.materials["felsen"])
    bpy.ops.wm.save_mainfile(compress=True)
