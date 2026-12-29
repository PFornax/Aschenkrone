class_name GameCamera
extends Node3D
# Verfolgerkamera: nah an der Figur. Sie läuft ihr hinterher und muss dabei erst beschleunigen:
# läuft die Figur weg, liegt sie weiter zurück, läuft sie auf die Kamera zu, kommt sie näher. Beim
# Seitwärtslaufen dreht sie leicht mit. Bei Bossen und großen Gegnern geht sie auf die Übersicht.

# Abstand hinter der Figur in Metern. Beim Laufen kommt der Nachlauf (FOLLOW) dazu oder geht ab.
const DIST_IDLE: = 2.5
const DIST_BOSS: = 4.6        # dazu je nach Größe des Gegners mehr
# Einstellung "Kameraabstand": Zuschlag zum Abstand in Metern (0 = nah, 1 = mittel, 2 = weit)
const DIST_STEPS: = [0.0, 1.0, 2.2]
const FOV_NEAR: = 55.0
const FOV_BOSS: = 62.0
const PIVOT_H: = 1.5          # Blickpunkt über dem Boden
const PIVOT_H_BOSS: = 1.7
const PITCH_START: = -0.17
# Nachlauf: eine gedämpfte Feder. Bei gleichmäßigem Lauf liegt der Blickpunkt um Tempo mal diese
# Zeit zurück (in Sekunden), höchstens um LAG_MAX Meter. Im Bosskampf folgt er straffer.
const FOLLOW: = 0.2
const FOLLOW_BOSS: = 0.08
const LAG_MAX: = 1.3
const FOLLOW_UP: = 8.0
# Mitdrehen beim Seitwärtslaufen, setzt nach der letzten Mausbewegung wieder ein
const TURN: = 0.24
const TURN_WAIT: = 0.7
# Kugeln, mit denen die Kamera die Wände abtastet: die kleine darf nie hinein,
# die große bremst schon kurz vorher weich ab
const R_HARD: = 0.2
const R_SOFT: = 0.32
const FOV_MAX: = 80.0
const FRAME_H: = 1.5         # dieser Punkt der Figur bleibt beim Anvisieren im Bild
const FRAME_EDGE: = 0.9      # Anteil des Bildes bis zum Rand, der dafür genutzt wird
const ROOM: = 1.6             # darunter sucht die Kamera beim Anvisieren seitlich Platz
const SWING_GAIN: = 0.7
const SWINGS: = [0.5, 0.8, 1.1]
const LOOK_AHEAD: = [0.09, 0.18, 0.27]   # Sekunden
const DIST_MIN: = 1.2                    # näher geht es nur, wenn wirklich eine Wand da ist

var player
var smooth: MotionSmooth
var yaw: = 0.0
var pitch: = PITCH_START
var cam: Camera3D
var goal: = DIST_IDLE         # gewünschter Abstand, weich nachgeführt
var goal_v: = 0.0
var cur_dist: = DIST_IDLE     # tatsächlicher Abstand, von Wänden verkürzt
var over: = 0.0               # 0 = nah hinter der Figur, 1 = Übersicht im Bosskampf
var over_v: = 0.0
var fov: = FOV_NEAR
var squeeze: = 0.0           # 1 = Kamera ist ganz an die Figur gedrückt
var swing: = 0.0             # Schwenk zur Seite, wenn beim Anvisieren hinten kein Platz ist
var tilt: = 0.0              # zusätzliche Neigung, damit die Figur im Bild bleibt
var widen: = 0.0             # zusätzlicher Bildwinkel aus demselben Grund
var look_t: = 99.0            # Zeit seit der letzten Blickbewegung
var turn_k: = 0.0
var yaw_v: = 0.0
var yaw_old: = 0.0
var stick_v: = Vector2.ZERO
var lock_was = null
var lock_t: = 0.0
var faded: = 0.0
var shake_amt: = 0.0
var shake_axis: Vector3 = Vector3.ZERO
var shake_t: = 0.0
var fov_kick: = 0.0
var focus: = Vector3.ZERO
var focus_v: = Vector2.ZERO    # Tempo, mit dem der Blickpunkt gerade nachzieht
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

var ball: = SphereShape3D.new()
var probe: = PhysicsShapeQueryParameters3D.new()

func _init():
	process_priority = -90        # nach MotionSmooth, vor den Anzeigen
	probe.shape = ball
	smooth = MotionSmooth.new()
	add_child(smooth)

func _ready():
	cam = Camera3D.new()
	cam.fov = fov
	cam.far = 900
	add_child(cam)
	cam.top_level = true
	cam.current = true

func recenter(y: float):
	yaw_goal = y + PI

func snap():
	yaw = player.yaw + PI
	pitch = PITCH_START
	yaw_goal = null
	focus = _target()
	shake_amt = 0.0
	shake_axis = Vector3.ZERO
	shake_t = 0.0
	fov_kick = 0.0
	rest_reset()
	settle()

# Abstand und Übersicht sofort einnehmen, ohne Fahrt (nach Schnitten)
func settle():
	var want: = _wanted()
	goal = want[0]
	goal_v = 0.0
	over = want[1]
	over_v = 0.0
	cur_dist = goal
	swing = 0.0
	tilt = 0.0
	widen = 0.0
	yaw_old = yaw
	yaw_v = 0.0
	focus = _target()
	focus_v = Vector2.ZERO
	_place(0.0)

# Nahtloser Gebietswechsel: gleiche Einstellung am neuen Ort, um "turn" gedreht
func carry(turn: float, at: Vector3, focus_off: Vector3):
	yaw = wrapf(yaw + turn, -PI, PI)
	yaw_goal = null
	focus = at + focus_off
	focus_v = focus_v.rotated(-turn)
	yaw_old = yaw
	_place(0.0)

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
	pitch = PITCH_START

func rest_reset():
	rest_on = false
	rest_k = 0.0
	rest_attr = null
	if cam:
		cam.attributes = _far_attr()
		cam.fov = fov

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
		cam.fov = fov
		return
	var from: = cam.global_transform
	var pos: = from.origin.lerp(rest_xf.origin, e)
	if rest_k < 1.0:
		pos = _sweep(focus, pos - focus, R_HARD)
	var q: = from.basis.get_rotation_quaternion().slerp(rest_xf.basis.get_rotation_quaternion(), e)
	cam.global_transform = Transform3D(Basis(q), pos)
	cam.fov = lerpf(fov, rest_fov, e)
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
	C.rumble(a * 0.5, a * 1.1, 0.12 + a * 0.35, true)
	if a >= shake_amt:
		shake_amt = a
		shake_axis = Vector3.ZERO
		shake_t = 0.0

# Gerichteter Stoss: kickt entlang der Treffrichtung und schwingt weich nach.
func shake_dir(a: float, dir: Vector3):
	if dir == Vector3.ZERO:
		shake(a)
		return
	C.rumble(a * 0.6, a * 1.1, 0.1 + a * 0.3, true)
	if a >= shake_amt:
		shake_amt = a
		var flat = Vector3(dir.x, 0.0, dir.z)
		shake_axis = flat.normalized() if flat.length() > 0.01 else Vector3.ZERO
		shake_t = 0.0

func _unhandled_input(e):
	if player == null or not player.control:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if player.lock == null:
			yaw -= e.relative.x * 0.0028 * G.cfg.sens * (-1.0 if G.cfg.invert_x else 1.0)
			pitch -= e.relative.y * 0.0024 * G.cfg.sens_y * (-1.0 if G.cfg.invert_y else 1.0)
			pitch = clamp(pitch, -1.2, 0.55)
			yaw_goal = null
			look_t = 0.0

func _process(delta):
	if player == null or not is_instance_valid(player):
		return
	if rest_on or rest_k > 0.0:
		# während der Rast keine Eingaben, die Verfolgerkamera läuft nur mit
		_follow(delta)
		_place(delta)
		_rest_blend(delta)
		return
	look_t += delta
	_stick(delta)
	if yaw_goal != null:
		yaw = lerp_angle(yaw, yaw_goal, _ease(12.0, delta))
		if abs(angle_difference(yaw, yaw_goal)) < 0.03:
			yaw_goal = null
	var tg = player.lock
	if tg != lock_was:
		lock_was = tg
		lock_t = 0.0
	if tg and is_instance_valid(tg):
		_aim(tg, delta)
	else:
		_turn_along(delta)
	_follow(delta)
	_place(delta)

# Anteil, um den man sich in dieser Zeit einem Ziel nähert, unabhängig von der Bildrate
func _ease(rate: float, delta: float) -> float:
	return 1.0 - exp(-rate * delta)

# Gedämpfte Feder ohne Überschwingen: [Wert, Geschwindigkeit]
func _spring(x: float, v: float, to: float, time: float, delta: float) -> Array:
	var w: = 2.0 / time
	var e: = exp(-w * delta)
	var d: = x - to
	var k: = (v + w * d) * delta
	return [to + (d + k) * e, (v - w * k) * e]

func _stick(delta: float):
	var stick: = C.look_vector()
	if player.lock != null or not player.control:
		stick = Vector2.ZERO
	elif stick != Vector2.ZERO:
		look_t = 0.0
	stick_v = stick_v.lerp(stick, _ease(16.0, delta))
	if stick_v.length() > 0.01:
		var p: = C.pad_cfg()
		yaw -= stick_v.x * 3.0 * delta * p.sens_x * (-1.0 if p.invert_x else 1.0)
		pitch = clamp(pitch - stick_v.y * 2.0 * delta * p.sens_y * (-1.0 if p.invert_y else 1.0), -1.2, 0.55)
		yaw_goal = null

# Ort der Figur, wie er gerade gezeichnet wird
func _player_pos() -> Vector3:
	return player.global_position + smooth.offset(player)

func _target() -> Vector3:
	return _player_pos() + Vector3(0, lerpf(PIVOT_H, PIVOT_H_BOSS, over), 0)

func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()

# Anvisieren: Gegner in der Mitte halten, die ersten Augenblicke weich anfahren
func _aim(tg, delta: float):
	lock_t += delta
	var soft: = smoothstep(0.0, 0.25, lock_t)
	# Anvisieren auf den Körpermittelpunkt (Kit: lock_point), nicht auf den Platz am Boden
	var d: Vector3 = tg.lock_point() + smooth.offset(tg) - _player_pos()
	var h: = Vector2(d.x, d.z).length()
	if h > 0.6:
		yaw = lerp_angle(yaw, atan2(-d.x, -d.z), _ease(lerpf(2.0, 7.0, soft), delta))
	var big: float = max(0.0, tg.height - 2.2)
	var p: float = clamp(-0.26 + atan2(d.y - tg.height * 0.62 + big * 0.3, max(2.0, h)) * 0.5 - big * 0.02, -0.7, 0.3)
	pitch = lerp(pitch, p, _ease(lerpf(1.5, 5.0, soft), delta))

# Beim Laufen zur Seite schwenkt die Kamera langsam hinter die Figur
func _turn_along(delta: float):
	var on: bool = G.cfg.get("cam_turn", true) and player.control and look_t > TURN_WAIT \
		and player.state in ["move", "hop"] and not player.in_combat() and yaw_goal == null
	turn_k = move_toward(turn_k, 1.0 if on else 0.0, delta * (1.2 if on else 5.0))
	if turn_k <= 0.0:
		return
	var side: float = player.velocity.dot(Basis(Vector3.UP, yaw).x)
	yaw -= side / maxf(cur_dist, 2.5) * TURN * smoothstep(0.0, 1.0, turn_k) * delta

# Der Gegner, für den die Kamera weiter zurückgeht
func _big_foe():
	var tg = player.lock
	if tg and is_instance_valid(tg):
		return tg
	var b = G.main.world.boss if G.main.world else null
	if b and is_instance_valid(b) and b.active and not b.dead and not player.dead:
		return b
	return null

# [Abstand, Übersicht 0..1, Zuschlag für große Gegner]. Kleine Gegner ändern nichts, auch nicht
# beim Anvisieren.
func _dist_add() -> float:
	return DIST_STEPS[clampi(int(G.cfg.get("cam_dist", 1)), 0, DIST_STEPS.size() - 1)]

func _wanted() -> Array:
	var add: = _dist_add()
	var foe = _big_foe()
	if foe == null:
		return [DIST_IDLE + add, 0.0, 0.0]
	var big: float = max(0.0, foe.height - 2.2)
	var o: = 1.0 if foe.is_in_group("boss") else clampf(big / 0.7, 0.0, 1.0)
	var zus: float = foe.cam_extra() if foe.has_method("cam_extra") else 0.0
	return [lerpf(DIST_IDLE, DIST_BOSS + big * 0.9 + zus, o) + add, o, big]

func _follow(delta: float):
	var want: = _wanted()
	var s: = _spring(goal, goal_v, want[0], 0.55, delta)
	goal = s[0]
	goal_v = s[1]
	s = _spring(over, over_v, want[1], 0.6, delta)
	over = s[0]
	over_v = s[1]
	var to: = _target()
	if focus.distance_to(to) > 6.0:
		focus = to
		focus_v = Vector2.ZERO
		return
	var time: = lerpf(FOLLOW, FOLLOW_BOSS, clampf(over, 0.0, 1.0))
	var x: = _spring(focus.x, focus_v.x, to.x, time, delta)
	var z: = _spring(focus.z, focus_v.y, to.z, time, delta)
	var lag: = Vector2(x[0] - to.x, z[0] - to.z).limit_length(LAG_MAX)
	focus.x = to.x + lag.x
	focus.z = to.z + lag.y
	focus_v = Vector2(x[1], z[1])
	focus.y = lerpf(focus.y, to.y, _ease(maxf(FOLLOW_UP, FOLLOW_BOSS * over), delta))

# So weit kommt eine Kugel von "from" in Richtung "motion", ohne etwas zu berühren
func _reach(from: Vector3, motion: Vector3, r: float) -> float:
	var l: = motion.length()
	if l < 0.001:
		return 0.0
	ball.radius = r
	probe.transform = Transform3D(Basis.IDENTITY, from)
	probe.motion = motion
	var hit: = get_world_3d().direct_space_state.cast_motion(probe)
	return l if hit.is_empty() else l * hit[0]

func _touches(at: Vector3, r: float) -> bool:
	ball.radius = r
	probe.transform = Transform3D(Basis.IDENTITY, at)
	probe.motion = Vector3.ZERO
	return not get_world_3d().direct_space_state.intersect_shape(probe, 1).is_empty()

# Schaut voraus, wohin sich Figur und Blick gerade bewegen. So fährt die Kamera schon an eine
# Ecke heran, bevor diese im Weg steht, und muss nicht springen.
func _ahead(pivot: Vector3, delta: float) -> float:
	var v: = angle_difference(yaw_old, yaw) / delta
	yaw_old = yaw
	yaw_v = lerpf(yaw_v, clampf(v, -5.0, 5.0), _ease(12.0, delta))
	var run: = Vector3(player.velocity.x, 0, player.velocity.z)
	var out: = goal
	if absf(yaw_v) < 0.15 and run.length() < 0.5:
		return out
	for t in LOOK_AHEAD:
		var at: = _sweep(pivot, run * t, R_HARD)
		var dir: Vector3 = (Basis(Vector3.UP, yaw + yaw_v * t) * Basis(Vector3.RIGHT, pitch)).z
		out = minf(out, _reach(at, dir * goal, R_HARD))
	return maxf(out, DIST_MIN)

func _sweep(from: Vector3, motion: Vector3, r: float) -> Vector3:
	return from + motion.normalized() * _reach(from, motion, r)

func _place(delta: float):
	var b = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var back: Vector3 = b.z
	# Der Blickpunkt läuft der Figur nach und könnte dabei hinter einer Ecke liegen. Darum
	# führt der Weg zur Kamera immer vom Kopf der Figur aus, der sicher frei ist.
	var head: = _player_pos() + Vector3(0, PIVOT_H, 0)
	# Vor festen Wänden wird sofort gehalten. An bloßen Modellen ohne eigene Kollision (Heu, Wurzeln,
	# Dachkanten) fährt die Kamera zügig heran, statt zu springen. Steht die Figur selbst in einem
	# solchen Modell, zählt es nicht.
	probe.collision_mask = CameraWalls.LAYER
	var models: = 0 if _touches(head, R_SOFT) else CameraWalls.LAYER
	probe.collision_mask = 1
	var pivot: = _sweep(head, focus + b.x * 0.28 * over - head, R_HARD)
	_swing_aside(pivot, back, delta)
	back = back.rotated(Vector3.UP, swing)
	var hard: = _reach(pivot, back * goal, R_HARD)
	# Feuerschalen zählen immer, außer die Figur steht selbst direkt an einer
	probe.collision_mask = CameraWalls.BLOCKS
	if not _touches(head, R_SOFT):
		models |= CameraWalls.BLOCKS
	probe.collision_mask = 1 | models
	var soft: = _reach(pivot, back * goal, R_SOFT)
	if soft < 0.05:
		# die große Kugel streift schon am Start eine Wand: mit der kleinen nach Modellen tasten
		soft = _reach(pivot, back * goal, R_HARD)
	var want: = minf(soft, hard)
	if delta > 0.0:
		want = minf(want, _ahead(pivot, delta))
	probe.collision_mask = 1
	if delta <= 0.0:
		cur_dist = want
	else:
		cur_dist = lerpf(cur_dist, want, _ease(14.0 if want < cur_dist else 3.5, delta))
	cur_dist = minf(cur_dist, hard)
	var pos: = pivot + back * cur_dist
	# Steht die Figur mit dem Rücken dicht an der Wand, hebt sich die Kamera ein Stück, die Figur
	# wird durchsichtig (_fade).
	var tight: = 1.0 - smoothstep(0.5, 2.0, cur_dist)
	squeeze = tight if delta <= 0.0 else lerpf(squeeze, tight, _ease(7.0, delta))
	if squeeze > 0.005:
		pos = _sweep(pos, Vector3(0, 0.4 * squeeze, 0), R_HARD * 0.9)
	b = _keep_framed(pos, delta)
	var j: = _shake_offset(delta)
	if j != Vector3.ZERO:
		pos = _sweep(pos, j, R_HARD * 0.8)
	cam.global_transform = Transform3D(b, pos)
	_fade(pos)
	fov = lerpf(FOV_NEAR, FOV_BOSS, over)
	fov_kick = fov_kick * exp(-delta * 13.0) if fov_kick > 0.01 else 0.0
	cam.fov = fov + widen - fov_kick

# Steht beim Anvisieren eine Wand im Rücken, schwenkt die Kamera zur Seite, wo Platz ist, und
# sieht Figur und Gegner nebeneinander. Gesteuert wird weiter in Richtung Gegner.
func _swing_aside(pivot: Vector3, back: Vector3, delta: float):
	var want: = 0.0
	var straight: = _reach(pivot, back * goal, R_HARD) if player.lock != null and is_instance_valid(player.lock) else ROOM
	if straight < ROOM:
		var side: = signf(swing) if absf(swing) > 0.05 else 1.0
		var best: = straight + SWING_GAIN     # nur schwenken, wenn es wirklich Platz bringt
		for a in SWINGS:
			for sg in [side, -side]:
				var r: = _reach(pivot, back.rotated(Vector3.UP, a * sg) * goal, R_HARD)
				# die bisherige Seite nur verlassen, wenn die andere deutlich mehr Platz hat
				var worth: = minf(r, ROOM + SWING_GAIN) - (0.0 if sg == side else 0.35)
				if worth > best + 0.15:
					best = worth
					want = a * sg
	swing = want if delta <= 0.0 else lerpf(swing, want, _ease(4.0, delta))

# Beim Anvisieren müssen Figur und Gegner im Bild bleiben, auch wenn die Kamera dicht an der
# Figur ist: sie blickt zwischen beide, neigt sich zur Figur, und reicht das für den Gegner
# nicht, weitet sich das Bild.
func _keep_framed(pos: Vector3, delta: float) -> Basis:
	var look: = yaw
	var want_tilt: = 0.0
	var want_wide: = 0.0
	var foe = player.lock
	if foe != null and is_instance_valid(foe):
		var me: Vector3 = _player_pos() + Vector3(0, FRAME_H, 0) - pos
		var it: Vector3 = foe.lock_point() + smooth.offset(foe) + Vector3(0, foe.height * 0.23, 0) - pos
		if absf(swing) > 0.01:
			var between: = lerp_angle(atan2(-me.x, -me.z), atan2(-it.x, -it.z), 0.5)
			look = lerp_angle(yaw, between, clampf(absf(swing) / SWINGS[0], 0.0, 1.0))
		var ahead: = Basis(Vector3.UP, look) * Vector3.FORWARD
		var down: = atan2(-me.y, maxf(me.dot(ahead), 0.05))
		var up: = atan2(it.y, maxf(Vector2(it.x, it.z).length(), 0.5))
		want_wide = clampf(rad_to_deg(down + up) / FRAME_EDGE - fov, 0.0, FOV_MAX - fov)
		var half: = deg_to_rad(fov + want_wide) * 0.5 * FRAME_EDGE
		want_tilt = maxf(minf(pitch, half - down), -1.3) - pitch
	var k: = 1.0 if delta <= 0.0 else _ease(8.0, delta)
	tilt = lerpf(tilt, want_tilt, k)
	widen = lerpf(widen, want_wide, k)
	return Basis(Vector3.UP, look) * Basis(Vector3.RIGHT, pitch + tilt)

func _shake_offset(delta: float) -> Vector3:
	if shake_amt <= 0.001:
		return Vector3.ZERO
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
	j *= shake_amt * 0.55
	shake_amt *= exp(-delta * 9.0)
	if shake_amt < 0.002:
		shake_amt = 0.0
		shake_axis = Vector3.ZERO
	return j

# Kommt die Kamera der Figur zu nah, wird sie durchsichtig, statt das Bild zu füllen
func _fade(pos: Vector3):
	var p: = _player_pos()
	var near: = Geometry3D.get_closest_point_to_segment(pos, p + Vector3(0, 0.4, 0), p + Vector3(0, 1.65, 0))
	var f: = 0.0 if rest_on or rest_k > 0.0 else 0.85 * (1.0 - smoothstep(0.55, 1.05, near.distance_to(pos)))
	if f < 0.02:
		f = 0.0
	if f == 0.0 and faded == 0.0:
		return
	faded = f
	for g in player.rig.find_children("*", "GeometryInstance3D", true, false):
		g.transparency = f
