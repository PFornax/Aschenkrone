"""Baut ein Haus Stueck fuer Stueck in Blender auf, damit man zuschauen kann."""
import bpy
import bmesh
import math
import os
import time
from mathutils import Euler, Vector

OUT_DIR = os.path.dirname(os.path.abspath(__file__))
OUT_FILE = os.path.join(OUT_DIR, "haus.blend")

# ---------------------------------------------------------------- Szene leeren
for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
for block in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
    for item in list(block):
        if item.users == 0:
            block.remove(item)


# ---------------------------------------------------------------- Materialien
def make_mat(name, rgb, rough=0.6, metallic=0.0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (rgb[0], rgb[1], rgb[2], 1.0)
    m.roughness = rough
    m.metallic = metallic
    try:
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
            bsdf.inputs["Roughness"].default_value = rough
            bsdf.inputs["Metallic"].default_value = metallic
    except Exception:
        pass
    return m


MAT = {
    "grass": make_mat("Gras", (0.20, 0.45, 0.14)),
    "stone": make_mat("Stein", (0.45, 0.45, 0.48)),
    "wall": make_mat("Putz", (0.93, 0.88, 0.78)),
    "roof": make_mat("Dachziegel", (0.55, 0.16, 0.10)),
    "ridge": make_mat("Dachfirst", (0.33, 0.09, 0.06)),
    "brick": make_mat("Klinker", (0.50, 0.24, 0.16)),
    "wood": make_mat("Holz", (0.36, 0.20, 0.09)),
    "frame": make_mat("Fensterrahmen", (0.95, 0.95, 0.95)),
    "glass": make_mat("Glas", (0.25, 0.55, 0.80), rough=0.15),
    "gold": make_mat("Messing", (0.85, 0.68, 0.20), rough=0.3, metallic=0.8),
    "bush": make_mat("Busch", (0.12, 0.36, 0.12)),
    "trunk": make_mat("Stamm", (0.30, 0.19, 0.10)),
    "leaf": make_mat("Baumkrone", (0.10, 0.38, 0.10)),
    "path": make_mat("Wegstein", (0.60, 0.60, 0.62)),
}

# ---------------------------------------------------------------- Grundmaße
BASE_TOP = 0.25
W, D, WALL_H = 8.0, 6.0, 3.2
WALL_TOP = BASE_TOP + WALL_H          # 3.45
OVER = 0.5                            # Dachüberstand
RIDGE_Z = WALL_TOP + 2.2              # 5.65
ROOF_X = W / 2 + OVER                 # 4.5
ROOF_Y = D / 2 + OVER                 # 3.5


# ---------------------------------------------------------------- Bauhelfer
def new_obj(name, bm, mat, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), smooth=False):
    if smooth:
        for f in bm.faces:
            f.smooth = True
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if mat is not None:
        me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    ob.rotation_euler = rot
    ob.scale = scale
    bpy.context.scene.collection.objects.link(ob)
    return ob


def box(name, size, loc, mat, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    return new_obj(name, bm, mat, loc, rot, size)


def sphere(name, radius, loc, mat, scale=(1, 1, 1)):
    bm = bmesh.new()
    try:
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=radius)
    except TypeError:
        bmesh.ops.create_icosphere(bm, subdivisions=2, diameter=radius)
    return new_obj(name, bm, mat, loc, (0, 0, 0), scale, smooth=True)


def cylinder(name, radius, depth, loc, mat, rot=(0, 0, 0), scale=(1, 1, 1)):
    bm = bmesh.new()
    try:
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=32,
                              radius1=radius, radius2=radius, depth=depth)
    except TypeError:
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=32,
                              diameter1=radius * 2, diameter2=radius * 2, depth=depth)
    return new_obj(name, bm, mat, loc, rot, scale, smooth=True)


# ---------------------------------------------------------------- Bauteile
def b_ground():
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=20.0)
    return new_obj("Wiese", bm, MAT["grass"], (0, 0, 0))


def b_slab():
    return box("Fundament", (9.0, 7.0, BASE_TOP), (0, 0, BASE_TOP / 2), MAT["stone"])


def b_walls():
    return box("Waende", (W, D, WALL_H), (0, 0, BASE_TOP + WALL_H / 2), MAT["wall"])


def b_roof():
    verts = [
        (-ROOF_X, -ROOF_Y, WALL_TOP),
        (ROOF_X, -ROOF_Y, WALL_TOP),
        (ROOF_X, ROOF_Y, WALL_TOP),
        (-ROOF_X, ROOF_Y, WALL_TOP),
        (-ROOF_X, 0.0, RIDGE_Z),
        (ROOF_X, 0.0, RIDGE_Z),
    ]
    faces = [
        (0, 3, 2, 1),   # Unterseite
        (0, 1, 5, 4),   # Vorderseite (Schräge)
        (2, 3, 4, 5),   # Rückseite (Schräge)
        (0, 4, 3),      # Giebel links
        (1, 2, 5),      # Giebel rechts
    ]
    me = bpy.data.meshes.new("Dach")
    me.from_pydata(verts, [], faces)
    me.update()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MAT["roof"])
    me.materials.append(MAT["wall"])
    for p in me.polygons:
        if abs(p.normal.x) > 0.9:
            p.material_index = 1
    ob = bpy.data.objects.new("Dach", me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def b_ridge():
    return cylinder("Dachfirst", 0.13, 2 * ROOF_X + 0.1, (0, 0, RIDGE_Z), MAT["ridge"],
                    rot=(0, math.radians(90), 0))


def b_chimney():
    return box("Schornstein", (0.7, 0.7, 2.3), (2.3, 1.2, 5.4), MAT["brick"])


def b_chimney_cap():
    return box("Schornsteinhaube", (0.86, 0.86, 0.16), (2.3, 1.2, 6.6), MAT["stone"])


def b_door_frame():
    return box("Tuerrahmen", (1.42, 0.09, 2.38), (0, -2.99, BASE_TOP + 1.19), MAT["frame"])


def b_door():
    return box("Tuer", (1.14, 0.11, 2.14), (0, -3.04, BASE_TOP + 1.07), MAT["wood"])


def b_handle():
    return sphere("Tuerklingel", 0.065, (0.40, -3.11, BASE_TOP + 1.05), MAT["gold"])


def b_step():
    return box("Tuerstufe", (1.8, 0.75, 0.14), (0, -3.78, 0.07), MAT["stone"])


def window_parts(tag, pos, facing, w=1.2, h=1.25, mullion=False):
    """pos = Mittelpunkt an der Aussenwand. facing = '-Y', '+Y', '+X', '-X'."""
    x, y, z = pos
    parts = []

    def build(name, mat, along, thick, height, offset):
        # along = Breite entlang der Wand, offset = Versatz nach außen
        if facing in ("-Y", "+Y"):
            size = (along, thick, height)
            loc = (x, y + offset, z)
        else:
            size = (thick, along, height)
            loc = (x + offset, y, z)
        ob = box(f"{tag}_{name}", size, loc, mat)
        parts.append(ob)

    sgn = -1.0 if facing in ("-Y", "-X") else 1.0
    build("Rahmen", MAT["frame"], w + 0.3, 0.10, h + 0.3, 0.0)
    build("Glas", MAT["glass"], w, 0.08, h, sgn * 0.035)
    if mullion:
        build("SprosseV", MAT["frame"], 0.07, 0.08, h, sgn * 0.065)
        build("SprosseH", MAT["frame"], w, 0.08, 0.07, sgn * 0.065)
    return parts


# ---------------------------------------------------------------- Bauplan
builders = []
builders.append(b_ground)
builders.append(b_slab)
builders.append(b_walls)
builders.append(b_roof)
builders.append(b_ridge)
builders.append(b_chimney)
builders.append(b_chimney_cap)
builders.append(b_door_frame)
builders.append(b_door)
builders.append(b_handle)
builders.append(b_step)

# Fenster vorne (mit Sprossen)
for tag, x in (("Fenster_VL", -2.5), ("Fenster_VR", 2.5)):
    for ob_factory in window_parts(tag, (x, -3.0, 2.15), "-Y", mullion=True):
        builders.append(lambda f=ob_factory: f)

# Fenster hinten
for tag, x in (("Fenster_HL", -2.0), ("Fenster_HR", 2.0)):
    for ob_factory in window_parts(tag, (x, 3.0, 2.15), "+Y"):
        builders.append(lambda f=ob_factory: f)

# Fenster links (-X)
for tag, y in (("Fenster_L1", -1.5), ("Fenster_L2", 1.5)):
    for ob_factory in window_parts(tag, (-4.0, y, 2.15), "-X"):
        builders.append(lambda f=ob_factory: f)

# Fenster rechts (+X)
for tag, y in (("Fenster_R1", -1.5), ("Fenster_R2", 1.5)):
    for ob_factory in window_parts(tag, (4.0, y, 2.15), "+X"):
        builders.append(lambda f=ob_factory: f)

# Wegsteine zum Eingang
for i, (px, py) in enumerate(((-0.15, -4.55), (0.18, -5.35), (-0.12, -6.15), (0.2, -6.95))):
    builders.append(lambda px=px, py=py, i=i: cylinder(
        f"Wegstein_{i+1}", 0.38, 0.07, (px, py, 0.035), MAT["path"], scale=(1.0, 0.85, 1.0)))

# Büsche
for i, (px, py, r) in enumerate(((-3.5, -4.1, 0.55), (-2.75, -4.35, 0.45),
                                 (3.5, -4.1, 0.55), (2.8, -4.35, 0.45))):
    builders.append(lambda px=px, py=py, r=r, i=i: sphere(
        f"Busch_{i+1}", r, (px, py, r * 0.85), MAT["bush"], scale=(1.3, 1.3, 1.0)))

# Baum
builders.append(lambda: cylinder("Baumstamm", 0.22, 1.9, (-6.3, -1.3, 0.95), MAT["trunk"]))
builders.append(lambda: sphere("Baumkrone", 1.35, (-6.3, -1.3, 2.85), MAT["leaf"], scale=(1.0, 1.0, 1.15)))


# ---------------------------------------------------------------- Ansicht einstellen
def setup_view():
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type != 'VIEW_3D':
                continue
            for space in area.spaces:
                if space.type != 'VIEW_3D':
                    continue
                try:
                    space.shading.type = 'SOLID'
                    space.shading.light = 'STUDIO'
                    space.shading.color_type = 'MATERIAL'
                    space.shading.show_shadows = True
                    space.shading.show_cavity = True
                except Exception:
                    pass
                try:
                    ov = space.overlay
                    ov.show_floor = False
                    ov.show_axis_x = False
                    ov.show_axis_y = False
                    ov.show_cursor = False
                    ov.show_relationship_lines = False
                except Exception:
                    pass
                try:
                    rv = space.region_3d
                    rv.view_perspective = 'PERSP'
                    rv.view_location = Vector((0.0, 0.0, 2.3))
                    rv.view_distance = 18.5
                    rv.view_rotation = Euler(
                        (math.radians(67), 0.0, math.radians(24)), 'XYZ').to_quaternion()
                except Exception:
                    pass


setup_view()

# ---------------------------------------------------------------- Ablaufsteuerung
SPAWN_INTERVAL = 0.50   # Sekunden zwischen zwei Bauteilen
ANIM_DUR = 0.28         # Sekunden fuer das Einblenden eines Bauteils

state = {"i": 0, "active": None, "t": 0.0, "done": False}
last_time = time.perf_counter()


def apply_scale(ob, base, k):
    ob.scale = (base[0] * k, base[1] * k, base[2] * k)


def tick():
    global last_time
    now = time.perf_counter()
    dt = min(now - last_time, 0.1)
    last_time = now

    # laufendes Einblenden
    act = state["active"]
    if act is not None:
        state["t"] += dt
        k = min(state["t"] / ANIM_DUR, 1.0)
        e = 1.0 - (1.0 - k) ** 3
        apply_scale(act[0], act[1], max(e, 0.001))
        if k >= 1.0:
            act[0].scale = act[1]
            state["active"] = None

    # naechstes Bauteil
    if state["active"] is None and state["i"] < len(builders):
        ob = builders[state["i"]]()
        state["i"] += 1
        base = tuple(ob.scale)
        apply_scale(ob, base, 0.001)
        state["active"] = (ob, base)
        state["t"] = 0.0
        bpy.context.view_layer.update()

    if state["i"] >= len(builders) and state["active"] is None and not state["done"]:
        state["done"] = True
        try:
            bpy.ops.wm.save_as_mainfile(filepath=OUT_FILE)
            print("HAUS_FERTIG:", OUT_FILE)
        except Exception as exc:
            print("HAUS_FERTIG (Speichern fehlgeschlagen):", exc)
        return None

    return 0.02


bpy.app.timers.register(tick, first_interval=0.5)
print("Baue Haus mit", len(builders), "Bauteilen ...")
