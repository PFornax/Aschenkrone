extends "res://scripts/rig.gd"
# Steuert den Schattendrachen (assets/drache/Schattendrache.glb).
# Die Clips kommen aus der GLB-Datei selbst. Namen, die der Drache nicht kennt
# (Walk_R, Death01, ...), fallen auf das Lauern zurück; der Tod auf das Finale.

const PATH = "res://assets/drache/Schattendrache_kampf.glb"
const IDLE = "Drache_Lauern"
const FALL = "Drache_Tod"

var model: Node3D
var model_offset = Vector3.ZERO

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
	if ap:
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		if ap.has_animation(IDLE):
			ap.get_animation(IDLE).loop_mode = Animation.LOOP_LINEAR

# Rückt das Modell gegenüber der Spielposition des Bosses zurecht.
func set_model_offset(v: Vector3):
	model_offset = v
	if model:
		model.position = v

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
