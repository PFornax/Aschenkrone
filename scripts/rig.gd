class_name Rig
extends Node3D


var skel: Skeleton3D
var ap: AnimationPlayer
var body: MeshInstance3D
var weapon: Node3D
var shield: Node3D
var flask: Node3D
var hand_r: BoneAttachment3D
var hand_l: BoneAttachment3D
var arm_l: BoneAttachment3D
var cur: = ""
var pieces: Array = []
var cloth: ClothSim = null
var trail: MeshInstance3D = null
var trail_pts: Array = []
var trail_on: = false
var blade_len: = 1.0

const ARMOR_SETS: = {
	"leder": ["assassine"], 
	"robe": ["hexer"], 
	"ritter": ["ritter"], 
	"koloss": ["koloss"], 
	"wache": ["helm_knight", "chest_plate", "belt_plate", "skirt_red", "pauldron_plate", "arm_upper_plate", "vambrace_plate", "couter_plate", "gauntlet_plate", "cuisse_plate", "knee_plate", "greave_plate", "boot_plate", "cape_red"],      # Ritter der Wache in Zwischenszenen
	"gawen": ["helm_sallet", "chest_plate", "belt_king", "skirt_white", "pauldron_plate", "arm_upper_plate", "vambrace_king", "couter_plate", "gauntlet_plate", "cuisse_plate", "knee_plate", "greave_plate", "boot_plate", "mantle_white", "cape_white"], 
}

func _init(female: = false):
	var scene = load("res://assets/anim/Mannequin_F.glb" if female else "res://assets/anim/UAL1.glb").instantiate()
	add_child(scene)
	skel = scene.find_children("*", "Skeleton3D", true, false)[0]
	for m in scene.find_children("*", "MeshInstance3D", true, false):
		body = m
		m.material_override = Lib.named("leather_dark")
	var old = scene.find_children("*", "AnimationPlayer", true, false)
	for o in old:
		o.get_parent().remove_child(o)
		o.free()
	ap = AnimationPlayer.new()
	scene.add_child(ap)
	ap.root_node = ap.get_path_to(scene) if ap.is_inside_tree() else NodePath("..")
	ap.add_animation_library("", Lib.animations())
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	hand_r = _attach("hand_r")
	hand_l = _attach("hand_l")
	arm_l = _attach("lowerarm_l")

func _attach(bone: String) -> BoneAttachment3D:
	var b = BoneAttachment3D.new()
	skel.add_child(b)
	b.bone_name = bone
	return b

func outfit(list: Array, override: = {}, body_mat: Material = null):
	for p in pieces:
		p.queue_free()
	pieces.clear()
	if cloth:
		cloth.queue_free()
		cloth = null
	# Die Spielerklassen sind eigene, vollständige Modelle samt Körper
	body.visible = not list.any(func(n): return Lib.ist_modell(n))
	for n in list:
		if Lib.ist_modell(n):
			pieces.append(Lib.armor_piece(n, skel, override))
			cloth = ClothSim.new(skel, n)
			add_child(cloth)
			continue
		var mi = Lib.armor_piece(n, skel, override)
		if mi:
			pieces.append(mi)
	if body_mat:
		body.material_override = body_mat

# Sitz der Waffe in der rechten Faust. Die Klinge ist um die Faustmitte leicht nach vorn
# geneigt, damit Parierstangen nicht in Handschuh und Unterarm schneiden.
const GRIP_TILT: = 0.21

static func grip_transform(scl: = 1.0) -> Transform3D:
	var b = Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)) * Basis(Vector3(0, 0, 1), -GRIP_TILT)
	return Transform3D(b.scaled(Vector3.ONE * scl), Vector3(-0.025, 0.085, 0.0))

func set_weapon(mesh: String, override: = {}, scl: = 1.0):
	if weapon:
		weapon.queue_free()
		weapon = null
	if mesh == "":
		return
	weapon = Node3D.new()
	hand_r.add_child(weapon)
	var mi = Lib.prop(mesh, override)
	mi.layers = 2      # kein Blutfleck-Projektionsziel fuer Decals am Koerper
	weapon.add_child(mi)

	weapon.transform = grip_transform(scl)
	var bb = mi.get_aabb()
	blade_len = bb.position.y + bb.size.y

func set_shield(mesh: String, override: = {}, scl: = 1.0):
	if shield:
		shield.queue_free()
		shield = null
	if mesh == "":
		return
	shield = Node3D.new()
	arm_l.add_child(shield)
	var smi = Lib.prop(mesh, override)
	smi.layers = 2      # kein Blutfleck-Projektionsziel fuer Decals am Koerper
	shield.add_child(smi)
	var h = skel.get_bone_global_rest(skel.find_bone("lowerarm_l"))
	var inv = h.basis.inverse()
	var normal = (inv * Vector3(0, 1, 0)).normalized()
	var up = (inv * Vector3(0, 0, 1)).normalized()
	var side = up.cross(normal).normalized()
	var mid = skel.get_bone_rest(skel.find_bone("hand_l")).origin * 0.72
	shield.transform = Transform3D(Basis(side, up, normal).scaled(Vector3.ONE * scl), mid + normal * (0.075 + (cloth.dicker.arme if cloth else 0.0)))      # dicke Armschienen halten den Schild weiter weg

func show_flask(v: bool):
	if v and flask == null:
		flask = Node3D.new()
		hand_l.add_child(flask)
		var fmi = Lib.prop("flask")
		fmi.layers = 2
		flask.add_child(fmi)
		flask.position = Vector3(0.03, 0.09, 0.0)
		flask.rotation = Vector3(PI / 2, 0, 0)
	if flask:
		flask.visible = v
	if shield:
		shield.visible = not v

# Die Spielfigur hat eigene Clips für Stand und Gehen (tools/blender/animationen.py). Zwischensequenzen
# und Glutmal nennen weiter die alten Namen; cur behält den Namen, der verlangt wurde.
const HELD: = {"Sword_Idle": "Held_Idle", "Walk": "Held_Gehen"}
var alias: = {}

# Dieselben Clips gibt es ohne Schild, mit Zauberstab und für beides zusammen
const STAEBE: = ["w_staff", "w_bellstaff", "w_starstaff", "w_lanternstaff", "w_antlerstaff", "w_sunstaff", "w_riftstaff",
	"w_stormscepter", "w_stormspear", "w_sunlance"]
var stil: = ""

func haltung(waffe: String, schild: String):
	var neu: = ("_stab" if waffe in STAEBE else "") + ("frei" if schild == "" else "")
	if neu == "frei":
		neu = "_frei"
	if neu == stil:
		return
	stil = neu
	if cur != "" and not locked and ap.is_playing() and ap.current_animation != clip(cur) and ap.get_animation(clip(cur)).loop_mode != Animation.LOOP_NONE:
		ap.play(clip(cur), 0.25)

func clip(n: String) -> String:
	n = alias.get(n, n)
	if stil == "":
		return n
	for k in [n + stil, "Held_" + n + stil]:
		if ap.has_animation(k):
			return k
	return n

# Einmalige Bewegung des Oberkörpers über dem laufenden Clip (Parade, Abwehr, Schlag auf den Schild).
# Die Beine machen nur mit, solange die Figur steht, sonst laufen sie einfach weiter.
const OBEN: = ["spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l",
	"clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]
const UNTEN: = ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
const OBEN_AUS: = 0.12
var oben: = ""
var oben_t: = 0.0
var oben_k: = 0.0
var oben_ein: = 0.04
var oben_ende: = false
var beine: = 1.0                # 1 = Beine machen mit
var beine_ziel: = 1.0
var oben_spur: = {}             # Knochen -> Spur im Clip
var becken_spur: = -1

func overlay(n: String, ein: = 0.04):
	n = clip(n)
	if locked or not ap.has_animation(n):
		return
	oben = n
	oben_t = 0.0
	oben_k = 0.0
	oben_ein = ein
	oben_ende = false
	beine = beine_ziel
	oben_spur.clear()
	var a: = ap.get_animation(n)
	for i in a.get_track_count():
		var bone: = String(a.track_get_path(i).get_concatenated_subnames())
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			oben_spur[bone] = i
		elif bone == "pelvis":
			becken_spur = i
	if not ap.mixer_applied.is_connected(_overlay):
		ap.mixer_applied.connect(_overlay)

func overlay_end():
	oben_ende = true

func _overlay():
	if oben == "":
		return
	var delta: = get_physics_process_delta_time()
	var a: = ap.get_animation(oben)
	oben_t += delta
	var aus: = oben_ende or oben_t > a.length - OBEN_AUS
	oben_k = move_toward(oben_k, 0.0 if aus else 1.0, delta / (OBEN_AUS if aus else maxf(oben_ein, 0.001)))
	beine = move_toward(beine, beine_ziel, delta * 8.0)
	if aus and oben_k <= 0.0:
		oben = ""
		return
	var t: = minf(oben_t, a.length)
	var pel: = skel.find_bone("pelvis")
	var soll: = a.rotation_track_interpolate(oben_spur["pelvis"], t)
	if beine > 0.0:
		for n in UNTEN:
			_misch(skel.find_bone(n), a.rotation_track_interpolate(oben_spur[n], t), oben_k * beine)
		skel.set_bone_pose_position(pel, skel.get_bone_pose_position(pel).lerp(a.position_track_interpolate(becken_spur, t), oben_k * beine))
	for n in OBEN:
		var q: = a.rotation_track_interpolate(oben_spur[n], t)
		if n == "spine_01":
			# Der Rumpf bleibt nach vorn gerichtet, auch wenn das Becken seitlich läuft
			q = skel.get_bone_pose_rotation(pel).inverse() * soll * q
		_misch(skel.find_bone(n), q, oben_k)

func _misch(i: int, q: Quaternion, k: float):
	skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(q.normalized(), k))

# Nach dem Tod eines Gegners darf nichts mehr die Todesanimation überschreiben
var locked: = false

func play(n: String, blend: = 0.15, speed: = 1.0, from: = -1.0):
	if locked:
		return
	if not ap.has_animation(clip(n)):
		return
	if not n.begins_with("Held_Block"):
		overlay_end()
	if cur == n and ap.is_playing() and from < 0.0:
		ap.speed_scale = speed
		return
	cur = n
	ap.speed_scale = speed
	ap.play(clip(n), blend)
	if from >= 0.0:
		ap.seek(from, false)

func restart(n: String, blend: = 0.1, speed: = 1.0):
	if locked:
		return
	cur = n
	if not n.begins_with("Held_Block"):
		overlay_end()
	ap.stop(true)
	ap.speed_scale = speed
	ap.play(clip(n), blend)

func length(n: String) -> float:
	return ap.get_animation(clip(n)).length if ap.has_animation(clip(n)) else 1.0


func set_trail(on: bool, col: = Color(1, 0.9, 0.7)):
	if on and not trail:
		trail = MeshInstance3D.new()
		trail.mesh = ImmediateMesh.new()
		trail.top_level = true
		var m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		trail.material_override = m
		add_child(trail)
		trail.global_transform = Transform3D.IDENTITY
	trail_on = on
	if on:
		trail.set_meta("col", col)

func _process(_d):
	if not trail:
		return
	if trail_on and weapon and weapon.is_inside_tree():
		var t = weapon.global_transform
		trail_pts.push_front([t * Vector3(0, blade_len * 0.35, 0), t * Vector3(0, blade_len * 0.98, 0)])
	elif trail_pts.size() > 0:
		trail_pts.pop_back()
	while trail_pts.size() > 9:
		trail_pts.pop_back()
	var im: ImmediateMesh = trail.mesh
	im.clear_surfaces()
	if trail_pts.size() < 2:
		return
	var col: Color = trail.get_meta("col", Color.WHITE)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in trail_pts.size():
		var a = 0.42 * (1.0 - float(i) / trail_pts.size())
		im.surface_set_color(Color(col.r, col.g, col.b, a * 0.15))
		im.surface_add_vertex(trail_pts[i][0])
		im.surface_set_color(Color(col.r, col.g, col.b, a))
		im.surface_add_vertex(trail_pts[i][1])
	im.surface_end()
