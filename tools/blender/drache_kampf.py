"""Schattendrache: neue Kampf-Animationen -> assets/drache/Schattendrache_kampf.glb

Aufruf:  blender -b -P tools/blender/drache_kampf.py
Vorschau: blender -b -P tools/blender/drache_kampf.py -- --vorschau

Lädt das vorhandene Schattendrache.glb, behält alle bisherigen Clips und legt die
Clip-Sammlung für den Bosskampf an:

  Drache_Klaue_Zweihieb    Doppelter Klauenhieb (Phase 1 + 2)
  Drache_Biss              Zuschnappen mit dem Rachen
  Drache_Schweifhieb       Peitschender Schweif, fegt um den Körper
  Drache_Fluegelschlag     Flügelschlag, Windstoß nach vorn
  Drache_Atemfeger         Schattenatem schwenkt über die Arena
  Drache_Schattennova      Aufladen, Aufbäumen, Schattenexplosion
  Drache_Schattenregen     Ruf in den Himmel, Schatten regnen herab
  Drache_Landen            Landung aus dem Sturzflug
  Drache_Tod               Zusammenbruch

Achsen im Blender-Raum: -Y ist vorn (Kopf), +Z hoch, +X die linke Seite des Drachen.
Die Posen werden als Abweichung von der Lauerhaltung (Drache_Lauern) gesetzt,
rückwärts gelesene Posen (Landung) zusätzlich aus Drache_Sturzflug_Einschlag.
"""
import math
import os
import sys

import bpy
from mathutils import Quaternion, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
QUELLE = os.path.join(ROOT, "assets", "drache", "Schattendrache.glb")
ZIEL = os.path.join(ROOT, "assets", "drache", "Schattendrache_kampf.glb")
FPS = 24
VORSCHAU = "/tmp/drache" if "--vorschau" in sys.argv else ""

NECK = ["neck%d" % i for i in range(1, 7)]
TAIL = ["tail%d" % i for i in range(1, 13)]
WING = ["wing%d_%d" % (w, i) for w in (1, 2, 3, 4) for i in (1, 2, 3)]

arm = None
B = {}


# ---------------------------------------------------------------- Grundlagen

def lade():
    global arm
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=QUELLE)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for o in list(bpy.data.objects):
        if o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o, do_unlink=True)
    B.update({b.name: b.matrix_local.to_quaternion() for b in arm.data.bones})
    arm.animation_data_create()


def schnapp(name, frame):
    """Haltung eines bestehenden Clips an einem Bild als lokale Knochenrotationen."""
    a = bpy.data.actions[name]
    arm.animation_data.action = a
    if len(a.slots) > 0:
        arm.animation_data.action_slot = a.slots[0]
    bpy.context.scene.frame_set(int(frame))
    bpy.context.view_layer.update()
    return {pb.name: pb.rotation_quaternion.copy() for pb in arm.pose.bones}


def lage(name, frame):
    """Zusätzlich die Knochenverschiebungen (für Clips mit Bewegung im Clip)."""
    a = bpy.data.actions[name]
    arm.animation_data.action = a
    if len(a.slots) > 0:
        arm.animation_data.action_slot = a.slots[0]
    bpy.context.scene.frame_set(int(frame))
    bpy.context.view_layer.update()
    return {pb.name: (pb.rotation_quaternion.copy(), pb.location.copy()) for pb in arm.pose.bones}


def mix(a, b, t):
    if t <= 0.0:
        return {k: v.copy() for k, v in a.items()}
    if t >= 1.0:
        return {k: v.copy() for k, v in b.items()}
    return {k: a[k].slerp(b[k], t) for k in a}


def pose(base, mods=None):
    """Haltung mit Abweichungen: Knochen -> (rx, ry, rz) in Grad um die Raumachsen."""
    out = {k: v.copy() for k, v in base.items()}
    if not mods:
        return out
    for bone, r in mods.items():
        if bone.startswith("wing_") or bone == "wings":
            continue
        rx, ry, rz = r
        Q = Quaternion((0, 0, 1), math.radians(rz)) @ Quaternion((0, 1, 0), math.radians(ry)) @ Quaternion((1, 0, 0), math.radians(rx))
        Bq = B[bone]
        out[bone] = (Bq.inverted() @ Q @ Bq) @ out[bone]
    return out


# ---------------------------------------------------------------- Bequeme Mods

def nacken(m, rx=0.0, rz=0.0, ry=0.0, kopf=None, kopf_rz=0.0, kopf_ry=0.0, kiefer=0.0, ende=1.0):
    """Halskette beugen. rx < 0 hebt den Kopf, rz > 0 dreht ihn zur linken Seite."""
    for i, n in enumerate(NECK):
        w = ende + (1.0 - ende) * (i / (len(NECK) - 1.0))
        m[n] = (rx * w, ry * w, rz * w)
    m["head"] = (rx * 0.6 if kopf is None else kopf, kopf_ry, kopf_rz)
    m["jaw"] = (kiefer, 0.0, 0.0)
    return m


def fluegel(m, ry=0.0, rz=0.0, finger=None, rx=0.0, faecher=0.0):
    """ry < 0 hebt beide Schwingen, rz < 0 zieht sie nach vorn, rz > 0 nach hinten."""
    f = ry * 0.45 if finger is None else finger
    for s, sgn in (("L", 1.0), ("R", -1.0)):
        m["upperarm." + s] = (rx, ry * sgn, rz * sgn)
        m["forearm." + s] = (0.0, ry * 0.25 * sgn, rz * 0.3 * sgn)
        for k in WING:
            m[k + "." + s] = (0.0, f * sgn, (rz * 0.5 + faecher) * sgn)
    return m


def schweif(m, rx=0.0, rz=0.0, kringel=0.0, ab=0.0):
    """Schweifkette schwingen. rz > 0 schlägt nach links, kringel rollt ihn weiter ein."""
    for i, n in enumerate(TAIL):
        w = ab + (1.0 - ab) * (i / (len(TAIL) - 1.0))
        m[n] = (rx * w, 0.0, (rz + kringel * i) * w)
    return m


def rumpf(m, rx=0.0, rz=0.0, ry=0.0, huefte=None, brust=None):
    m["body"] = (rx, ry, rz)
    m["hips"] = (rx * 0.4 if huefte is None else huefte, 0.0, rz * 0.4)
    m["spine"] = (rx * 0.3, 0.0, rz * 0.2)
    m["chest"] = (rx * 0.3 if brust is None else brust, 0.0, rz * 0.3)
    return m


def klaue(m, seite, hoch=0.0, vorn=0.0, griff=0.0):
    """Vorderfuß heben und schlagen. hoch > 0 hebt, vorn > 0 führt nach vorn."""
    sgn = 1.0 if seite == "L" else -1.0
    m["upperarm." + seite] = (0.0, -hoch * sgn, -vorn * sgn)
    m["forearm." + seite] = (0.0, -hoch * 0.3 * sgn, -vorn * 0.5 * sgn)
    m["hand." + seite] = (0.0, griff, -vorn * 0.4 * sgn)
    return m


# ---------------------------------------------------------------- Clips

def clip_klaue_zweihieb(stance):
    """Zwei Klauenhiebe: rechts außen, dann links innen."""
    def hieb(seite, hoch, vorn):
        m = {}
        nacken(m, rx=-5.0, rz=-10.0 if seite == "R" else 10.0, kiefer=14.0)
        rumpf(m, rx=-4.0, rz=-8.0 if seite == "R" else 8.0)
        klaue(m, seite, hoch, vorn)
        return m
    a = hieb("R", 42.0, 26.0)
    b = hieb("R", -30.0, 58.0)
    nacken(b, rx=12.0, rz=14.0, kiefer=26.0)
    rumpf(b, rx=6.0, rz=16.0)
    c = hieb("R", -38.0, 66.0)
    nacken(c, rx=14.0, rz=20.0, kiefer=10.0)
    rumpf(c, rx=8.0, rz=20.0)
    d = hieb("L", 44.0, 26.0)
    nacken(d, rx=-6.0, rz=12.0, kiefer=16.0)
    e = hieb("L", -30.0, 58.0)
    nacken(e, rx=12.0, rz=-16.0, kiefer=26.0)
    rumpf(e, rx=6.0, rz=-18.0)
    f = hieb("L", -38.0, 66.0)
    nacken(f, rx=14.0, rz=-22.0, kiefer=10.0)
    rumpf(f, rx=8.0, rz=-22.0)
    g = {}
    nacken(g, rx=4.0, rz=-4.0, kiefer=2.0)
    rumpf(g, rx=2.0, rz=-4.0)
    return [
        (0.0, {}), (0.45, hieb("R", 20.0, 10.0)), (0.85, a), (1.0, a),
        (1.25, b), (1.45, c), (1.75, c), (2.05, d), (2.2, d),
        (2.45, e), (2.65, f), (3.15, f), (3.5, g), (4.1, {}), (4.6, {}),
    ]


def clip_biss(stance):
    auf = {}
    nacken(auf, rx=-16.0, kopf=-14.0, kiefer=34.0)
    rumpf(auf, rx=-8.0)
    fluegel(auf, ry=-18.0, rz=-6.0)
    zu = {}
    nacken(zu, rx=11.0, kopf=9.0, kiefer=40.0)
    rumpf(zu, rx=5.0)
    fluegel(zu, ry=4.0, rz=12.0)
    schnapp = {}
    nacken(schnapp, rx=10.0, kopf=10.0, kiefer=2.0)
    rumpf(schnapp, rx=4.0)
    fluegel(schnapp, ry=6.0, rz=14.0)
    hoch = {}
    nacken(hoch, rx=-4.0, kopf=-2.0, kiefer=6.0)
    rumpf(hoch, rx=-2.0)
    return [
        (0.0, {}), (0.35, hoch), (0.72, auf), (0.92, auf),
        (1.08, zu), (1.22, schnapp), (1.55, schnapp), (2.05, hoch), (3.0, {}),
    ]


def clip_schweifhieb(stance):
    links = {}
    rumpf(links, rz=14.0, rx=3.0)
    schweif(links, rz=7.0, kringel=1.4)
    nacken(links, rz=-12.0, rx=-4.0)
    mitte = {}
    rumpf(mitte, rz=-6.0)
    schweif(mitte, rz=-5.0, kringel=-1.1)
    nacken(mitte, rz=4.0)
    fluegel(mitte, ry=-10.0)
    rechts = {}
    rumpf(rechts, rz=-20.0, rx=2.0)
    schweif(rechts, rz=-8.0, kringel=-1.5)
    nacken(rechts, rz=16.0, rx=-4.0)
    fluegel(rechts, ry=-16.0, rz=8.0)
    nach = {}
    rumpf(nach, rz=-24.0)
    schweif(nach, rz=-9.0, kringel=-1.3)
    nacken(nach, rz=20.0)
    fluegel(nach, ry=-8.0, rz=6.0)
    zurueck = {}
    rumpf(zurueck, rz=-4.0)
    schweif(zurueck, rz=-2.0, kringel=-0.4)
    return [
        (0.0, {}), (0.5, links), (0.95, links), (1.2, mitte), (1.42, rechts), (1.65, nach),
        (2.15, nach), (2.65, zurueck), (3.6, {}),
    ]


def clip_fluegelschlag(stance):
    hoch = {}
    fluegel(hoch, ry=-58.0, finger=-16.0, rz=10.0)
    rumpf(hoch, rx=-9.0)
    nacken(hoch, rx=-12.0, kiefer=20.0)
    schweif(hoch, rx=6.0)
    schlag = {}
    fluegel(schlag, ry=20.0, finger=18.0, rz=-16.0)
    rumpf(schlag, rx=4.0)
    nacken(schlag, rx=6.0, kiefer=30.0)
    schweif(schlag, rx=-4.0)
    tief = {}
    fluegel(tief, ry=16.0, finger=10.0, rz=-12.0)
    rumpf(tief, rx=3.0)
    nacken(tief, rx=4.0, kiefer=10.0)
    return [
        (0.0, {}), (0.4, hoch), (0.85, hoch), (1.08, schlag), (1.3, tief), (1.85, tief), (2.4, {}), (3.0, {}),
    ]


def clip_atemfeger(stance):
    links = {}
    rumpf(links, rz=14.0, rx=-5.0)
    nacken(links, rz=12.0, rx=-8.0, kopf=-6.0, kiefer=26.0, kopf_rz=8.0)
    fluegel(links, ry=-20.0, rz=6.0)
    mitte = {}
    rumpf(mitte, rz=0.0, rx=1.0)
    nacken(mitte, rz=0.0, rx=8.0, kiefer=38.0)
    fluegel(mitte, ry=-12.0, rz=-6.0)
    rechts = {}
    rumpf(rechts, rz=-15.0, rx=3.0)
    nacken(rechts, rz=-13.0, rx=9.0, kopf=6.0, kiefer=38.0, kopf_rz=-8.0)
    fluegel(rechts, ry=-10.0, rz=-10.0)
    zu = {}
    nacken(zu, rx=5.0, kiefer=4.0)
    return [
        (0.0, {}), (0.55, links), (0.9, links), (1.15, mitte), (1.7, mitte), (2.15, rechts), (2.45, rechts),
        (2.8, zu), (3.8, {}),
    ]


def clip_schattennova(stance):
    kauer = {}
    rumpf(kauer, rx=10.0)
    nacken(kauer, rx=18.0, kopf=16.0, kiefer=4.0)
    fluegel(kauer, ry=24.0, finger=10.0, rz=22.0)
    schweif(kauer, rz=4.0, kringel=0.6)
    knapp = {}
    rumpf(knapp, rx=13.0)
    nacken(knapp, rx=22.0, kopf=20.0, kiefer=0.0)
    fluegel(knapp, ry=28.0, finger=12.0, rz=24.0)
    schweif(knapp, rz=5.0, kringel=0.8)
    auf = {}
    rumpf(auf, rx=-13.0)
    nacken(auf, rx=-19.0, kopf=-16.0, kiefer=40.0)
    fluegel(auf, ry=-60.0, finger=-20.0, rz=6.0)
    schweif(auf, rx=9.0, rz=2.0)
    auf2 = {}
    rumpf(auf2, rx=-11.0)
    nacken(auf2, rx=-17.0, kopf=-14.0, kiefer=36.0)
    fluegel(auf2, ry=-54.0, finger=-18.0, rz=2.0)
    schweif(auf2, rx=7.0, rz=-2.0)
    auf3 = {}
    rumpf(auf3, rx=-13.0)
    nacken(auf3, rx=-19.0, kopf=-18.0, kiefer=42.0)
    fluegel(auf3, ry=-62.0, finger=-22.0, rz=8.0)
    schweif(auf3, rx=9.0, rz=2.0)
    runter = {}
    rumpf(runter, rx=4.0)
    nacken(runter, rx=4.0, kiefer=6.0)
    fluegel(runter, ry=-8.0, rz=0.0)
    return [
        (0.0, {}), (0.5, kauer), (1.15, knapp), (1.25, knapp), (1.65, auf), (1.95, auf2), (2.25, auf3),
        (2.7, auf2), (3.2, runter), (3.8, {}), (4.4, {}),
    ]


def clip_schattenregen(stance):
    ruf = {}
    nacken(ruf, rx=-18.0, kopf=-24.0, kiefer=32.0)
    rumpf(ruf, rx=-9.0)
    fluegel(ruf, ry=-30.0, finger=-10.0, rz=4.0)
    schweif(ruf, rx=5.0)
    ruf2 = {}
    nacken(ruf2, rx=-19.0, kopf=-26.0, kiefer=36.0)
    rumpf(ruf2, rx=-10.0)
    fluegel(ruf2, ry=-36.0, finger=-12.0, rz=2.0)
    schweif(ruf2, rx=6.0, rz=4.0)
    ruf3 = {}
    nacken(ruf3, rx=-18.0, kopf=-24.0, kiefer=34.0)
    rumpf(ruf3, rx=-9.0)
    fluegel(ruf3, ry=-30.0, finger=-10.0, rz=6.0)
    schweif(ruf3, rx=5.0, rz=-4.0)
    schlag = {}
    nacken(schlag, rx=15.0, kopf=12.0, kiefer=20.0)
    rumpf(schlag, rx=8.0)
    fluegel(schlag, ry=16.0, rz=14.0)
    schweif(schlag, rx=-4.0, rz=2.0)
    hoch = {}
    nacken(hoch, rx=2.0, kiefer=6.0)
    return [
        (0.0, {}), (0.6, ruf), (1.0, ruf), (1.35, ruf2), (1.7, ruf3), (2.05, ruf2), (2.35, ruf), (2.6, ruf),
        (2.85, schlag), (3.15, schlag), (3.6, hoch), (4.2, {}),
    ]


def clip_landen(landung, stance):
    """landung ist die Haltung am Ende des Sturzflugs (Bild 50)."""
    # Flügel im Sturz noch weit offen, dann falten
    m = {}
    fluegel(m, ry=-26.0, finger=-8.0, rz=-10.0)
    nacken(m, rx=-6.0, kiefer=8.0)
    tief = pose(landung, m)
    fast = {}
    fluegel(fast, ry=-10.0)
    return [
        (0.0, pose(landung, {})), (0.25, tief), (0.8, tief), (1.45, pose(stance, fast)), (1.95, {}), (2.4, {}),
    ]


def clip_tod(stance):
    auf = {}
    nacken(auf, rx=-14.0, kopf=-10.0, kiefer=30.0)
    rumpf(auf, rx=-7.0)
    fluegel(auf, ry=-28.0, finger=-10.0)
    sinkt = {}
    nacken(sinkt, rx=10.0, kopf=12.0, kiefer=16.0)
    rumpf(sinkt, rx=5.0)
    fluegel(sinkt, ry=14.0, finger=10.0, rz=6.0)
    stuerzt = {}
    nacken(stuerzt, rx=22.0, kopf=20.0, kiefer=12.0)
    rumpf(stuerzt, rx=14.0, ry=4.0)
    fluegel(stuerzt, ry=40.0, finger=26.0, rz=18.0)
    schweif(stuerzt, rx=-8.0, rz=6.0)
    liegt = {}
    nacken(liegt, rx=25.0, kopf=24.0, kiefer=4.0, kopf_rz=6.0)
    rumpf(liegt, rx=16.0, ry=5.0)
    fluegel(liegt, ry=44.0, finger=28.0, rz=20.0)
    schweif(liegt, rx=-10.0, rz=8.0, kringel=0.4)
    return [
        (0.0, {}), (0.5, auf), (0.9, auf), (1.6, sinkt), (2.2, stuerzt), (3.0, liegt), (3.6, liegt), (4.0, liegt),
    ]


def clip_anlegen(name, bauteile, stance):
    """Schreibt die Posefolge als neuen Clip in die Armatur."""
    alt = bpy.data.actions.get(name)
    if alt:
        bpy.data.actions.remove(alt)
    act = bpy.data.actions.new(name)
    arm.animation_data.action = act
    if hasattr(act, "slots"):
        try:
            slot = act.slots.new(id_type="OBJECT", name="DrachenRig")
            arm.animation_data.action_slot = slot
        except Exception:
            pass
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    letzte = 0
    for t, mods in bauteile:
        # Leere oder Mod-Dicts sind Abweichungen von der Lauerhaltung, ein Dict voller
        # Quaternionen ist bereits eine fertige Haltung.
        if mods and all(isinstance(v, Quaternion) for v in mods.values()):
            snap = mods
        else:
            snap = pose(stance, mods or {})
        f = round(t * FPS)
        letzte = max(letzte, f)
        for pb in arm.pose.bones:
            pb.rotation_quaternion = snap[pb.name]
            pb.keyframe_insert("rotation_quaternion", frame=f)
    for fc in act_fcurves(act):
        for kp in fc.keyframe_points:
            kp.interpolation = "BEZIER"
            kp.handle_left_type = "AUTO_CLAMPED"
            kp.handle_right_type = "AUTO_CLAMPED"
    print("Clip %s: %.2f s" % (name, letzte / FPS))
    return act


def act_fcurves(act):
    if hasattr(act, "fcurves") and len(getattr(act, "fcurves", [])) > 0:
        return act.fcurves
    out = []
    for layer in act.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                out.extend(bag.fcurves)
    return out


def vorschau(name, stand, zeiten):
    sc = bpy.context.scene
    if not sc.camera:
        cam_d = bpy.data.cameras.new("cam")
        cam = bpy.data.objects.new("cam", cam_d)
        sc.collection.objects.link(cam)
        cam_d.lens = 30
        sc.camera = cam
        cam.location = (19.0, -17.0, 9.0)
        cam.rotation_euler = (Vector((0.0, 1.0, 3.4)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.engine = "BLENDER_WORKBENCH"
        sc.display.shading.light = "STUDIO"
        sc.display.shading.color_type = "TEXTURE"
        sc.render.resolution_x = 520
        sc.render.resolution_y = 360
    a = bpy.data.actions[name]
    arm.animation_data.action = a
    if len(a.slots) > 0:
        arm.animation_data.action_slot = a.slots[0]
    os.makedirs(VORSCHAU, exist_ok=True)
    for i, t in enumerate(zeiten):
        sc.frame_set(round(t * FPS))
        sc.render.filepath = os.path.join(VORSCHAU, "p_%s_%d.png" % (name.replace("Drache_", ""), i))
        bpy.ops.render.render(write_still=True)


def exportiere():
    for o in bpy.data.objects:
        o.select_set(o == arm or o.parent == arm)
    bpy.ops.export_scene.gltf(
        filepath=ZIEL, export_format="GLB", use_selection=True,
        export_animations=True, export_animation_mode="ACTIONS",
        export_nla_strips=False, export_texture_dir="",
        export_apply=False, export_optimize_animation_size=False,
        export_anim_single_armature=True, export_reset_pose_bones=True,
        export_yup=True,
    )
    print("Export:", ZIEL)


def main():
    lade()
    bpy.context.scene.render.fps = FPS
    stance = schnapp("Drache_Lauern", 1)
    # Sicher: die Lauerhaltung ist Bild 1 des Clips und hat keine Verschiebung
    for pb in arm.pose.bones:
        pb.location = Vector((0, 0, 0))
    landing = schnapp("Drache_Sturzflug_Einschlag", 50)
    neu = [
        ("Drache_Klaue_Zweihieb", clip_klaue_zweihieb(stance), [0.85, 1.25, 2.2, 2.45]),
        ("Drache_Biss", clip_biss(stance), [0.72, 1.08, 1.22, 1.55]),
        ("Drache_Schweifhieb", clip_schweifhieb(stance), [0.95, 1.2, 1.42, 1.65]),
        ("Drache_Fluegelschlag", clip_fluegelschlag(stance), [0.85, 1.08, 1.3, 1.85]),
        ("Drache_Atemfeger", clip_atemfeger(stance), [0.9, 1.15, 1.7, 2.15]),
        ("Drache_Schattennova", clip_schattennova(stance), [1.15, 1.65, 1.95, 2.7]),
        ("Drache_Schattenregen", clip_schattenregen(stance), [1.0, 1.7, 2.85, 3.6]),
        ("Drache_Landen", clip_landen(landing, stance), [0.0, 0.25, 1.45, 1.95]),
        ("Drache_Tod", clip_tod(stance), [0.5, 1.6, 2.2, 3.0]),
    ]
    for name, teile, _ in neu:
        act = clip_anlegen(name, teile, stance)
    if VORSCHAU:
        for name, _, zeiten in neu:
            vorschau(name, stance, zeiten)
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.location = Vector((0, 0, 0))
    exportiere()


if __name__ == "__main__":
    main()
