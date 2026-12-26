"""Zusatzmodelle fuer die Bosskaempfe: Knochenhaende und Eiskristall.
Aufruf: python3 tools/blender/boss_extra.py  ->  assets/models/boss_extra.glb
Koordinaten in Blender (z oben, -y ist in Godot +z, also "vorne")."""
import bpy, bmesh, math, os, random
from mathutils import Vector

random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, col):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = (*col, 1.0)
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*col, 1.0)
    return m


def objekt(name, verts, edges=(), faces=()):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, edges, faces)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def knochen_strang(name, ketten):
    """Skelettstraenge (Liste von Punktfolgen mit Radien) als glatte Huelle."""
    teile = []
    for n, kette in enumerate(ketten):
        verts, edges, radien = [], [], []
        for i in range(len(kette) - 1):
            (a, ra), (b, rb) = kette[i], kette[i + 1]
            a, b = Vector(a), Vector(b)
            # Knochen: dicke Gelenke, schlanker Schaft
            for t, r in ((0.0, ra * 1.25), (0.16, ra * 0.78), (0.5, (ra + rb) * 0.3), (0.84, rb * 0.78)):
                verts.append(a.lerp(b, t))
                radien.append(r)
        verts.append(Vector(kette[-1][0]))
        radien.append(kette[-1][1])
        edges = [(i, i + 1) for i in range(len(verts) - 1)]
        ob = objekt("%s_%d" % (name, n), verts, edges)
        sk = ob.modifiers.new("skin", "SKIN")
        sk.use_smooth_shade = True
        for i, v in enumerate(ob.data.skin_vertices[0].data):
            v.radius = (radien[i], radien[i])
            v.use_root = i == 0
        sub = ob.modifiers.new("sub", "SUBSURF")
        sub.levels = sub.render_levels = 1
        teile.append(ob)
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    for ob in teile:
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        bm.from_mesh(me)
    for v in bm.verts:  # leichte Unebenheit, damit es nach altem Bein aussieht
        v.co += Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1))) * 0.006
    ziel = bpy.data.meshes.new(name)
    bm.to_mesh(ziel)
    bm.free()
    for ob in teile:
        bpy.data.objects.remove(ob)
    ziel.materials.append(mat("bone", (0.78, 0.72, 0.6)))
    for p in ziel.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, ziel)
    bpy.context.collection.objects.link(ob)
    return ob


# Grosse Hand aus dem Boden: Unterarm (Elle und Speiche), offene Handflaeche nach oben,
# die Finger kruemmen sich um die Getragene. Handflaeche liegt bei z = 3.0.
ketten = [
    # ein wuchtiger Unterarm: beide Knochen dicht beieinander, breite Handwurzel
    [((-0.2, 0.05, -0.8), 0.44), ((-0.17, 0.02, 1.1), 0.3), ((-0.2, 0.0, 2.4), 0.42)],
    [((0.24, 0.0, -0.8), 0.36), ((0.2, 0.06, 1.2), 0.24), ((0.22, 0.0, 2.4), 0.38)],
    [((-0.45, 0.0, 2.55), 0.3), ((0.45, 0.0, 2.55), 0.3)],
]
for k, ang in enumerate((-58, -20, 18, 56)):
    a = math.radians(ang)
    d = Vector((math.sin(a), -math.cos(a), 0))
    basis = Vector((math.sin(a) * 0.14, 0.0, 2.65))
    ketten.append([
        (basis, 0.22),
        (basis + d * 0.75 + Vector((0, 0, 0.12)), 0.2),
        (basis + d * 1.35 + Vector((0, 0, 0.45)), 0.16),
        (basis + d * 1.62 + Vector((0, 0, 0.95)), 0.12),
        (basis + d * 1.55 + Vector((0, 0, 1.38)), 0.02),
    ])
ketten.append([((0.1, 0.05, 2.6), 0.24), ((0.55, 0.55, 2.85), 0.21), ((0.75, 0.95, 3.35), 0.14), ((0.66, 1.0, 3.9), 0.02)])
knochen_strang("knochenhand", ketten)

# Greifarm aus der Wand: Ursprung in der Oeffnung, greift in Blender nach -y (Godot +z)
ketten = [
    [((0.0, 0.5, 0.0), 0.16), ((0.06, -0.9, 0.14), 0.09), ((0.0, -2.0, 0.0), 0.11)],
]
for x, l in ((-0.27, 0.7), (-0.09, 0.85), (0.09, 0.82), (0.27, 0.62)):
    basis = Vector((x * 0.5, -2.05, 0.0))
    ketten.append([
        (basis, 0.06),
        (basis + Vector((x * 0.7, -0.32, 0.06)), 0.055),
        (basis + Vector((x, -l * 0.78, -0.04)), 0.042),
        (basis + Vector((x * 0.95, -l, -0.24)), 0.012),
    ])
ketten.append([((0.06, -1.9, -0.05), 0.065), ((0.34, -2.2, -0.2), 0.05), ((0.36, -2.55, -0.32), 0.012)])
knochen_strang("wandhand", ketten)


def kristall(bm, fuss, richtung, laenge, radius, seiten=6):
    d = Vector(richtung).normalized()
    q = d.to_track_quat("Z", "Y")
    fuss = Vector(fuss)
    ringe = []
    for h, r in ((0.0, radius * 0.8), (0.72, radius), (1.0, 0.0)):
        if r == 0.0:
            ringe.append([bm.verts.new(fuss + d * laenge * h)])
            continue
        ringe.append([bm.verts.new(fuss + d * laenge * h + q @ Vector((math.cos(i / seiten * math.tau) * r, math.sin(i / seiten * math.tau) * r, random.uniform(-0.05, 0.05)))) for i in range(seiten)])
    for i in range(seiten):
        j = (i + 1) % seiten
        bm.faces.new((ringe[0][i], ringe[0][j], ringe[1][j], ringe[1][i]))
        bm.faces.new((ringe[1][i], ringe[1][j], ringe[2][0]))


def kristallgruppe(name, plan):
    bm = bmesh.new()
    for p in plan:
        kristall(bm, *p)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat("ice", (0.6, 0.85, 1.0)))
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)


# Huelle um Isolde (etwa 2,2 m gross): ein grosser Kristall und ein Kranz am Fuss
kristallgruppe("kristall_huelle", [((0, 0, -0.1), (0, 0, 1), 3.5, 0.95, 7)])
kranz = []
for i in range(14):
    a = i / 14 * math.tau + random.uniform(-0.1, 0.1)
    r = random.uniform(0.85, 1.35)
    kranz.append(((math.cos(a) * r, math.sin(a) * r, -0.15), (math.cos(a) * 0.45, math.sin(a) * 0.45, 1.0), random.uniform(0.8, 2.1), random.uniform(0.13, 0.27)))
kristallgruppe("kristall_kranz", kranz)

ziel = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "boss_extra.glb")
bpy.ops.export_scene.gltf(filepath=os.path.normpath(ziel), export_format="GLB", export_yup=True)
print("ok", sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH"))
