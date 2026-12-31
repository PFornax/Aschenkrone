"""Baut das Fass (assets/fass/Fass_100.glb) im Stil der Spielwelt neu.

Low-Poly-Fass mit Holzbohlen (assets/tex/wood_alb.jpg + wood_nrm.jpg),
drei Eisenreifen und Deckel (assets/tex/metal_alb.jpg + metal_nrm.jpg).
Masse wie das alte Fass: Hoehe 0,983 m, Radius 0,323 m, stehend, Ursprung
unten in der Mitte (der Code in scripts/lib.gd: FASS, _fass, _load_fass).

Aufruf:  blender -b -P tools/blender/fass.py
Danach werden die Materialien im glb auf feste Faktoren und relative
Texturpfade gesetzt (../tex/wood_alb.jpg usw.).
"""
import json
import math
import os
import struct
import sys

import bpy
import bmesh
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "fass", "Fass_100.glb")

H = 0.983          # Hoehe
R_MID = 0.3234     # groesster Radius (Bauch)
R_END = 0.283      # Radius an Boden und Rand
SEG = 14           # Segmente um den Umfang
WOOD_TILE = 0.90   # Meter je Texturwiederholung (Holz)
IRON_TILE = 0.45   # Meter je Texturwiederholung (Eisen)
# Farbtoene in sRGB (wie Godot-Farbe), im glb als lineare Faktoren geschrieben.
# Vergleich: Weltmaterial "wood" in scripts/lib.gd = Color(0.55, 0.45, 0.38).
TINT_WOOD = [0.58, 0.47, 0.39]
TINT_IRON = [0.30, 0.29, 0.28]


def lin(c):
    return [x ** 2.2 for x in c]


def radius(y):
    """Aussenradius des Fasses an der Hoehe y (leichte Woelbung)."""
    t = max(0.0, min(1.0, y / H))
    return R_END + (R_MID - R_END) * math.sin(math.pi * t) ** 0.85


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for c in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.objects):
        for b in list(c):
            c.remove(b)


def make_material(name, alb, nrm, tint, metal, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rough
    ta = nt.nodes.new("ShaderNodeTexImage")
    ta.image = bpy.data.images.load(os.path.join(ROOT, "assets", "tex", alb))
    ta.image.filepath = "//../tex/" + alb
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = bpy.data.images.load(os.path.join(ROOT, "assets", "tex", nrm))
    tn.image.filepath = "//../tex/" + nrm
    tn.image.colorspace_settings.name = "Non-Color"
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    nt.links.new(ta.outputs["Color"], mix.inputs["A"])
    lt = lin(tint)
    mix.inputs["B"].default_value = (lt[0], lt[1], lt[2], 1.0)
    nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    m.use_backface_culling = True
    return m


def build():
    clear()
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")

    mat_wood = make_material("fass_wood", "wood_alb.jpg", "wood_nrm.jpg", TINT_WOOD, 0.0, 0.85)
    mat_iron = make_material("fass_iron", "metal_alb.jpg", "metal_nrm.jpg", TINT_IRON, 0.7, 0.6)

    def quad_uv(a, b, c, d, mat, uvs, smooth=True):
        vs = [bm.verts.new(p) for p in (a, b, c, d)]
        f = bm.faces.new(vs)
        f.material_index = mat
        f.smooth = smooth
        for loop, uv in zip(f.loops, uvs):
            loop[uv_layer].uv = uv
        return f

    # --- Rumpf: vertikale Dauben (Bohlen), Maserung senkrecht ---
    ys = [0.0, 0.10, 0.25, 0.37, 0.49, 0.61, 0.73, 0.87, 0.955]
    circ = 2.0 * math.pi * 0.305
    vrep = circ / WOOD_TILE
    for i in range(len(ys) - 1):
        y0, y1 = ys[i], ys[i + 1]
        r0, r1 = radius(y0), radius(y1)
        for s in range(SEG):
            a0 = 2 * math.pi * s / SEG
            a1 = 2 * math.pi * (s + 1) / SEG
            # u = Hoehe (Maserung laeuft senkrecht), v = Umfang
            u0, u1 = y0 / WOOD_TILE, y1 / WOOD_TILE
            v0, v1 = vrep * s / SEG, vrep * (s + 1) / SEG
            p = lambda a, r, y: (r * math.cos(a), r * math.sin(a), y)
            # Reihenfolge: unten-links, unten-rechts, oben-rechts, oben-links
            quad_uv(p(a0, r0, y0), p(a1, r0, y0), p(a1, r1, y1), p(a0, r1, y1), 0,
                    [(u0, v0), (u0, v1), (u1, v1), (u1, v0)])

    # --- Deckel: Rand, Lippe und Plankenflaeche ---
    y_top = 0.955
    r_top = radius(y_top)
    lip = 0.022
    for s in range(SEG):
        a0 = 2 * math.pi * s / SEG
        a1 = 2 * math.pi * (s + 1) / SEG
        p = lambda a, r, y: (r * math.cos(a), r * math.sin(a), y)
        # schraege Lippe vom Rand nach innen unten
        quad_uv(p(a0, radius(H), H), p(a1, radius(H), H), p(a1, r_top - lip, y_top), p(a0, r_top - lip, y_top), 0,
                [(0.0, 0.0), (0.0, 0.2), (0.02, 0.2), (0.02, 0.0)], smooth=True)
    # Deckelflaeche als Faecher, planar gemappt -> Texturbohlen laufen quer
    lid_tile = 0.62
    c = bm.verts.new((0.0, 0.0, y_top))
    ring = [bm.verts.new(((r_top - lip) * math.cos(2 * math.pi * s / SEG), (r_top - lip) * math.sin(2 * math.pi * s / SEG), y_top)) for s in range(SEG)]
    for s in range(SEG):
        a, b = ring[s], ring[(s + 1) % SEG]
        f = bm.faces.new((c, a, b))
        f.material_index = 0
        f.smooth = False
        f.normal_update()
        if f.normal.z < 0:
            f.normal_flip()
        for loop in f.loops:
            co = loop.vert.co
            loop[uv_layer].uv = (co.x / lid_tile + 0.5, co.y / lid_tile + 0.5)

    # --- Eisenreifen ---
    hoops = [(0.115, 0.036), (0.4915, 0.040), (0.855, 0.036)]
    thick = 0.008
    for yc, hh in hoops:
        for s in range(SEG):
            a0 = 2 * math.pi * s / SEG
            a1 = 2 * math.pi * (s + 1) / SEG
            seg = []
            for (yy, aa) in ((yc - hh, a0), (yc - hh, a1), (yc + hh, a1), (yc + hh, a0)):
                r = radius(yy) + thick
                seg.append((r * math.cos(aa), r * math.sin(aa), yy))
            vrep2 = circ / IRON_TILE
            quad_uv(seg[0], seg[1], seg[2], seg[3], 1,
                    [((s / SEG) * vrep2, 0.0), (((s + 1) / SEG) * vrep2, 0.0),
                     (((s + 1) / SEG) * vrep2, 2 * hh / IRON_TILE), ((s / SEG) * vrep2, 2 * hh / IRON_TILE)],
                    smooth=True)

    bm.normal_update()
    me = bpy.data.meshes.new("SM_Fass_100")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat_wood)
    me.materials.append(mat_iron)
    ob = bpy.data.objects.new("SM_Fass_100", me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    return ob


def patch_glb(path):
    """Materialfaktoren und Texturpfade fest im glb setzen."""
    b = open(path, "rb").read()
    l = struct.unpack("<I", b[12:16])[0]
    d = json.loads(b[20:20 + l])
    rest = b[20 + l:]
    tex = {
        "fass_wood": ("../tex/wood_alb.jpg", "../tex/wood_nrm.jpg", TINT_WOOD, 0.0, 0.85),
        "fass_iron": ("../tex/metal_alb.jpg", "../tex/metal_nrm.jpg", TINT_IRON, 0.7, 0.6),
    }
    images = []
    textures = []
    for m in d.get("materials", []):
        name = m["name"]
        alb, nrm, tint, metal, rough = tex[name]
        for uri in (nrm, alb):
            if uri not in images:
                images.append(uri)
        m.clear()
        m.update({
            "name": name,
            "pbrMetallicRoughness": {
                "baseColorTexture": {"index": images.index(alb)},
                "baseColorFactor": lin(tint) + [1.0],
                "metallicFactor": metal,
                "roughnessFactor": rough,
            },
            "normalTexture": {"index": images.index(nrm), "scale": 1.0},
        })
    textures = [{"sampler": 0, "source": i} for i in range(len(images))]
    d["images"] = [{"uri": u} for u in images]
    d["textures"] = textures
    d["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    d.pop("extensionsUsed", None)
    d.pop("extensionsRequired", None)
    js = json.dumps(d, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    total = 12 + 8 + len(js) + len(rest)
    with open(path, "wb") as f:
        f.write(b"glTF" + struct.pack("<II", 2, total))
        f.write(struct.pack("<I", len(js)) + b"JSON" + js)
        f.write(rest)


def main():
    build()
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True,
                              export_apply=True, export_image_format="NONE",
                              export_materials="EXPORT", use_selection=False)
    patch_glb(OUT)
    d = json.load(open(__file__)) if False else None
    st = os.stat(OUT)
    print("Fass geschrieben:", OUT, st.st_size, "Bytes")


if __name__ == "__main__":
    main()
