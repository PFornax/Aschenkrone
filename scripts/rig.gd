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
	"robe": ["helm_hood", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe", "glove_leather", "boot_leather", "cape_dark"], 
	"ritter": ["helm_knight", "chest_plate", "belt_plate", "skirt_red", "pauldron_plate", "arm_upper_plate", "vambrace_plate", "couter_plate", "gauntlet_plate", "cuisse_plate", "knee_plate", "greave_plate", "boot_plate", "cape_red"], 
	"koloss": ["helm_great", "chest_dark", "belt_dark", "skirt_cloth", "pauldron_dark", "arm_upper_dark", "vambrace_dark", "couter_dark", "gauntlet_dark", "cuisse_dark", "knee_dark", "greave_dark", "boot_dark", "mantle_fur", "cape_dark"], 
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
	# Der Assassine ist ein eigenes, vollständiges Modell samt Körper
	body.visible = not list.has("assassine")
	for n in list:
		if n == "assassine":
			pieces.append(Lib.armor_piece(n, skel, override))
			cloth = ClothSim.new(skel, Lib.stoffe())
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
	shield.add_child(Lib.prop(mesh, override))
	var h = skel.get_bone_global_rest(skel.find_bone("lowerarm_l"))
	var inv = h.basis.inverse()
	var normal = (inv * Vector3(0, 1, 0)).normalized()
	var up = (inv * Vector3(0, 0, 1)).normalized()
	var side = up.cross(normal).normalized()
	var mid = skel.get_bone_rest(skel.find_bone("hand_l")).origin * 0.72
	shield.transform = Transform3D(Basis(side, up, normal).scaled(Vector3.ONE * scl), mid + normal * 0.075)

func show_flask(v: bool):
	if v and flask == null:
		flask = Node3D.new()
		hand_l.add_child(flask)
		flask.add_child(Lib.prop("flask"))
		flask.position = Vector3(0.03, 0.09, 0.0)
		flask.rotation = Vector3(PI / 2, 0, 0)
	if flask:
		flask.visible = v
	if shield:
		shield.visible = not v

# Nach dem Tod eines Gegners darf nichts mehr die Todesanimation überschreiben
var locked: = false

func play(n: String, blend: = 0.15, speed: = 1.0, from: = -1.0):
	if locked:
		return
	if not ap.has_animation(n):
		return
	if cur == n and ap.is_playing() and from < 0.0:
		ap.speed_scale = speed
		return
	cur = n
	ap.speed_scale = speed
	ap.play(n, blend)
	if from >= 0.0:
		ap.seek(from, false)

func restart(n: String, blend: = 0.1, speed: = 1.0):
	if locked:
		return
	cur = n
	ap.stop(true)
	ap.speed_scale = speed
	ap.play(n, blend)

func length(n: String) -> float:
	return ap.get_animation(n).length if ap.has_animation(n) else 1.0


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
