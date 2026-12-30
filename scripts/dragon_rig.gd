extends "res://scripts/rig.gd"
# Steuert den Schattendrachen (assets/drache/Schattendrache.glb).
# Die Clips kommen aus der GLB-Datei selbst. Namen, die der Drache nicht kennt
# (Walk_R, Death01, ...), fallen auf das Lauern zurück; der Tod auf das Finale.

const PATH = "res://assets/drache/Schattendrache_kampf.glb"
const IDLE = "Drache_Lauern"
const FALL = "Drache_Tod"

var model: Node3D
var model_offset = Vector3.ZERO
# Im Bosskampf bleibt der Wurzelknochen an seinem Platz. Sonst verschieben die Clips den
# ganzen Drachen (Lauern ~11 m nach hinten, Flug-Clips bis 30 m aus der Arena)
# und Koerper, Trefferform und Kamera passen nicht mehr zusammen.
var lock_root: = false
var _root_bone: = -1
var _root_pos: = Vector3.ZERO
var _root_rot: = Quaternion.IDENTITY
var _root_free: = true
var _blend_from_p: = Vector3.ZERO
var _blend_from_r: = Quaternion.IDENTITY
var _blend_t0: = 0
# Diese Clips brauchen ihre Wurzelbewegung (Einleitungs-Flugsequenz)
const FREE: = ["Schattendrache_Phase2", "Drache_Flug", "Drache_Steigflug", "Drache_Vorbeiflug"]

func _init():
	# Die Grundfigur aus Rig._init wird nicht gebraucht.
	for c in get_children():
		remove_child(c)
		c.free()
	skel = null
	ap = null
	body = null
	hand_r = null
	hand_l = null
	arm_l = null
	pieces.clear()
	var scene = load(PATH if ResourceLoader.exists(PATH) else "res://assets/drache/Schattendrache.glb").instantiate()
	model = Node3D.new()
	add_child(model)
	model.add_child(scene)
	var sks = scene.find_children("*", "Skeleton3D", true, false)
	if sks.size() > 0:
		skel = sks[0]
	var aps = scene.find_children("*", "AnimationPlayer", true, false)
	if aps.size() > 0:
		ap = aps[0]
	if skel:
		_root_bone = skel.find_bone("body")
		if _root_bone >= 0:
			var rest: Transform3D = skel.get_bone_rest(_root_bone)
			_root_pos = rest.origin
			_root_rot = rest.basis.get_rotation_quaternion()
	if ap:
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		if ap.has_animation(IDLE):
			ap.get_animation(IDLE).loop_mode = Animation.LOOP_LINEAR
		ap.mixer_applied.connect(_root_lock)

# Rückt das Modell gegenüber der Spielposition des Bosses zurecht.
func set_model_offset(v: Vector3):
	model_offset = v
	if model:
		model.position = v

func _root_lock():
	if not lock_root or skel == null or _root_bone < 0:
		return
	if cur in FREE:
		_root_free = true
		return
	if _root_free:
		_root_free = false
		_blend_from_p = skel.get_bone_pose_position(_root_bone)
		_blend_from_r = skel.get_bone_pose_rotation(_root_bone)
		_blend_t0 = Time.get_ticks_msec()
	var t: float = clampf(float(Time.get_ticks_msec() - _blend_t0) / 450.0, 0.0, 1.0)
	if t < 1.0:
		var e: float = t * t * (3.0 - 2.0 * t)
		skel.set_bone_pose_position(_root_bone, _blend_from_p.lerp(_root_pos, e))
		skel.set_bone_pose_rotation(_root_bone, _blend_from_r.slerp(_root_rot, e))
	else:
		skel.set_bone_pose_position(_root_bone, _root_pos)
		skel.set_bone_pose_rotation(_root_bone, _root_rot)

func _clip(n: String) -> String:
	if ap == null:
		return n
	if ap.has_animation(n):
		return n
	if n == "Death01" or n == "Death02":
		return FALL
	return IDLE

func play(n: String, blend: = 0.15, speed: = 1.0, from: = -1.0):
	if ap == null:
		return
	n = _clip(n)
	if cur == n and ap.is_playing() and from < 0.0:
		ap.speed_scale = speed
		return
	cur = n
	ap.speed_scale = speed
	ap.play(n, blend)
	if from >= 0.0:
		ap.seek(from, false)

func restart(n: String, blend: = 0.1, speed: = 1.0):
	if ap == null:
		return
	n = _clip(n)
	cur = n
	ap.stop(true)
	ap.speed_scale = speed
	ap.play(n, blend)

func length(n: String) -> float:
	if ap == null:
		return 1.0
	n = _clip(n)
	return ap.get_animation(n).length if ap.has_animation(n) else 1.0

# Weltposition eines Knochens (z. B. "body" = Brustkorb).
func body_point(bone: String = "body") -> Vector3:
	if skel:
		var i = skel.find_bone(bone)
		if i >= 0:
			return skel.global_transform * skel.get_bone_global_pose(i).origin
	return global_position + Vector3(0, 3.0, 0)

func set_trail(_on: bool, _col: Color = Color(1, 0.9, 0.7)):
	pass
