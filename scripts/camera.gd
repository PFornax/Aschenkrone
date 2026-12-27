class_name GameCamera
extends Node3D


var player
var yaw: = 0.0
var pitch: = -0.22
var cam: Camera3D
var dist: = 4.6
var cur_dist: = 4.6
var shake_amt: = 0.0
var shake_axis: Vector3 = Vector3.ZERO
var shake_t: = 0.0
var fov_kick: = 0.0
var cine: = false
var focus: = Vector3.ZERO
var yaw_goal = null
# Rast am Glutmal: Überblendung zwischen Verfolgerkamera und fester Einstellung
const REST_TIME: = 1.6
const REST_BLUR: = 0.14
const FAR_DOF: = [34.0, 30.0, 0.035] # Beginn, Übergang, Stärke
var rest_on: = false
var rest_k: = 0.0
var rest_xf: = Transform3D.IDENTITY
var rest_fov: = 42.0
var rest_focus: = 3.5
var rest_attr: CameraAttributesPractical = null

func _ready():
	cam = Camera3D.new()
	cam.fov = 62
	cam.far = 900
	add_child(cam)
	cam.top_level = true
	cam.current = true

func recenter(y: float):
	yaw_goal = y + PI

func snap():
	yaw = player.yaw + PI
	pitch = -0.2
	focus = player.global_position + Vector3(0, 1.55, 0)
	cur_dist = dist
	shake_amt = 0.0
	shake_axis = Vector3.ZERO
	shake_t = 0.0
	fov_kick = 0.0
	cam.fov = 62.0
	rest_reset()
	_apply(1.0)

func rest_begin(xf: Transform3D, fov: float, focus_dist: float):
	rest_on = true
	rest_xf = xf
	rest_fov = fov
	rest_focus = focus_dist
	yaw_goal = null

# Zurück hinter die Figur, ohne Sprung: die Überblendung läuft rückwärts
func rest_end(player_yaw: float):
	rest_on = false
	yaw = wrapf(player_yaw + PI, -PI, PI)
	pitch = -0.2

func rest_reset():
	rest_on = false
	rest_k = 0.0
	rest_attr = null
	if cam:
		cam.attributes = _far_attr()
		cam.fov = 62.0

# Ferne leicht weich zeichnen, wenn "Tiefenunschärfe auch im Spiel" an ist
var far_attr: CameraAttributesPractical = null

func _far_attr() -> CameraAttributesPractical:
	if Gfx.v("g_dof") < 2:
		return null
	if far_attr == null:
		far_attr = CameraAttributesPractical.new()
		far_attr.dof_blur_far_enabled = true
		far_attr.dof_blur_far_distance = FAR_DOF[0]
		far_attr.dof_blur_far_transition = FAR_DOF[1]
		far_attr.dof_blur_amount = FAR_DOF[2]
	return far_attr

func _rest_blend(delta: float):
	rest_k = move_toward(rest_k, 1.0 if rest_on else 0.0, delta / REST_TIME)
	var e: = rest_k * rest_k * rest_k * (rest_k * (rest_k * 6.0 - 15.0) + 10.0)
	if rest_k <= 0.0:
		rest_attr = null
		cam.attributes = _far_attr()
		cam.fov = 62.0
		return
	var from: = cam.global_transform
	var pos: = from.origin.lerp(rest_xf.origin, e)
	if rest_k < 1.0:
		var hit: = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(focus, pos, 1))
		if hit:
			pos = hit.position + (focus - pos).normalized() * 0.2
	var q: = from.basis.get_rotation_quaternion().slerp(rest_xf.basis.get_rotation_quaternion(), e)
	cam.global_transform = Transform3D(Basis(q), pos)
	cam.fov = lerpf(62.0, rest_fov, e)
	# Tiefenschärfe: nur fern unscharf (sichtbar in Forward+ und Mobile)
	if Gfx.v("g_dof") < 1:
		cam.attributes = null
		rest_attr = null
		return
	var ferne: = Gfx.v("g_dof") >= 2
	if rest_attr == null:
		rest_attr = CameraAttributesPractical.new()
		rest_attr.dof_blur_far_enabled = true
		cam.attributes = rest_attr
	rest_attr.dof_blur_far_distance = lerpf(FAR_DOF[0] if ferne else 30.0, rest_focus + 0.9, e)
	rest_attr.dof_blur_far_transition = lerpf(FAR_DOF[1] if ferne else 20.0, 2.6, e)
	rest_attr.dof_blur_amount = lerpf(FAR_DOF[2] if ferne else 0.0, REST_BLUR, e)

# Kurzer Zoom-Stoss (z. B. beim toedlichen Treffer), federt weich zurueck.
func punch(a: float):
	fov_kick = max(fov_kick, a)

func shake(a: float):
	if a >= shake_amt:
		shake_amt = a
		shake_axis = Vector3.ZERO
		shake_t = 0.0

# Gerichteter Stoss: kickt entlang der Treffrichtung und schwingt weich nach.
func shake_dir(a: float, dir: Vector3):
	if dir == Vector3.ZERO:
		shake(a)
		return
	if a >= shake_amt:
		shake_amt = a
		var flat = Vector3(dir.x, 0.0, dir.z)
		shake_axis = flat.normalized() if flat.length() > 0.01 else Vector3.ZERO
		shake_t = 0.0

func _unhandled_input(e):
	if cine or player == null or not player.control:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if player.lock == null:
			yaw -= e.relative.x * 0.0028 * G.cfg.sens
			pitch -= e.relative.y * 0.0024 * G.cfg.sens * (-1.0 if G.cfg.invert_y else 1.0)
			pitch = clamp(pitch, -1.2, 0.55)
			yaw_goal = null

func _physics_process(delta):
	if player == null or cine:
		return
	if rest_on or rest_k > 0.0:
		# während der Rast keine Eingaben, die Verfolgerkamera läuft nur mit
		_apply(delta, dist)
		_rest_blend(delta)
		return
	var stick = Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.2 and player.lock == null:
		yaw -= stick.x * 2.8 * delta * G.cfg.sens
		pitch = clamp(pitch - stick.y * 1.8 * delta * G.cfg.sens, -1.2, 0.55)
	if yaw_goal != null:
		yaw = lerp_angle(yaw, yaw_goal, min(1.0, delta * 12.0))
		if abs(angle_difference(yaw, yaw_goal)) < 0.03:
			yaw_goal = null
	var goal_dist = dist
	var tg = player.lock
	if tg and is_instance_valid(tg):
		var d = tg.global_position - player.global_position
		var want = atan2( - d.x, - d.z)
		if Vector2(d.x, d.z).length() > 0.6:
			yaw = lerp_angle(yaw, want, min(1.0, delta * 7.0))
		var h = Vector2(d.x, d.z).length()
		var big = max(0.0, tg.height - 2.2)
		var p = clamp(-0.26 + atan2(d.y + big * 0.3, max(2.0, h)) * 0.5 - big * 0.02, -0.7, 0.3)
		pitch = lerp(pitch, p, min(1.0, delta * 5.0))
		goal_dist = dist + big * 0.9
	elif Vector2(player.velocity.x, player.velocity.z).length() > 1.0 and player.control:
		pass
	_apply(delta, goal_dist)

func _apply(delta, goal_dist: = 4.6):
	var target = player.global_position + Vector3(0, 1.55, 0)
	focus = focus.lerp(target, min(1.0, delta * 14.0))
	var b = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var back = b * Vector3(0, 0, 1)
	var right = b * Vector3(1, 0, 0)
	var pivot = focus + right * 0.28 + Vector3(0, 0.15, 0)
	var space = get_world_3d().direct_space_state
	var want = goal_dist
	for off in [Vector3.ZERO, right * 0.25, - right * 0.25]:
		var q = PhysicsRayQueryParameters3D.create(focus, pivot + off + back * goal_dist, 1)
		var r = space.intersect_ray(q)
		if r:
			want = min(want, max(0.7, focus.distance_to(r.position) - 0.3))
	cur_dist = want if want < cur_dist else lerp(cur_dist, want, min(1.0, delta * 4.0))
	var pos = pivot + back * cur_dist
	if shake_amt > 0.001:
		# Weiche Schwingung statt Zufalls-Zittern pro Frame, klingt exponentiell ab
		shake_t += delta
		var j: Vector3
		if shake_axis != Vector3.ZERO:
			var side = shake_axis.cross(Vector3.UP)
			side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
			# Voller Stoss in Treffrichtung, danach sanftes Nachschwingen
			j = shake_axis * cos(shake_t * 64.0) * 0.85 + side * sin(shake_t * 49.0 + 1.0) * 0.3 + Vector3.UP * sin(shake_t * 73.0 + 2.2) * 0.25
		else:
			j = Vector3(
				sin(shake_t * 57.0 + 0.6) * 0.55 + sin(shake_t * 89.0 + 1.7) * 0.3,
				sin(shake_t * 63.0 + 2.4) * 0.55 + sin(shake_t * 81.0 + 0.3) * 0.3,
				sin(shake_t * 51.0 + 4.1) * 0.4
			)
		pos += j * shake_amt * 0.55
		shake_amt *= exp(-delta * 9.0)
		if shake_amt < 0.002:
			shake_amt = 0.0
			shake_axis = Vector3.ZERO
	cam.global_position = pos
	cam.global_transform.basis = b
	if fov_kick > 0.01:
		fov_kick *= exp(-delta * 13.0)
		cam.fov = 62.0 - fov_kick
	elif cam.fov != 62.0:
		fov_kick = 0.0
		cam.fov = 62.0
