class_name Actor
extends CharacterBody3D


const GRAVITY: = 22.0
# Kanten bis zu dieser Hoehe werden beim Gehen einfach ueberstiegen
const STEP_UP: = 0.47

var rig
var hp: = 100.0
var max_hp: = 100.0
var poise: = 30.0
var max_poise: = 30.0
var poise_timer: = 0.0
var dead: = false
var state: = "idle"
var st: = 0.0
var yaw: = 0.0
var radius: = 0.45
var height: = 1.8
var target_group: = "enemy"
var move_vel: = Vector3.ZERO
var push: = Vector3.ZERO
var atk: Dictionary = {}
var at: = 0.0
var aphase: = 0
var rec_t: = 0.0
var held: = 0.0
var hit_done: = {}
var fx_fired: = false
# Absprunggeschwindigkeit fuer den naechsten Schritt (0 = kein Sprung)
var lift: = 0.0
var air_t: = 0.0

func setup_body(r: float, h: float, layer: int):
	radius = r
	height = h
	var cs = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = r
	cap.height = max(h, r * 2.0)
	cs.shape = cap
	cs.position.y = cap.height / 2.0
	add_child(cs)
	collision_layer = layer
	# Figuren kollidieren nur mit der Welt. Gegeneinander wird nur waagerecht geschoben,
	# damit niemand auf dem Kopf eines anderen stehen (oder schweben) bleibt.
	collision_mask = 1
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(50)

func set_state(s: String):
	if rig is Rig and not rig.ap.active:     # vom Sparer angehalten (world/sparer.gd): sofort weiter
		rig.ap.active = true
	state = s
	st = 0.0

func forward() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))

# Punkt, an dem Kamera und Anvisieren den Gegner fassen (Standard: Koerpermitte)
func lock_point() -> Vector3:
	return global_position + Vector3(0, height * 0.62, 0)

# Zuschlag zum Kameraabstand in Metern fuer sehr grosse Gegner
func cam_extra() -> float:
	return 0.0

func face_dir(d: Vector3, rate: float, delta: float):
	if Vector2(d.x, d.z).length() < 0.01:
		return
	var t = atan2(d.x, d.z)
	yaw = rotate_toward(yaw, t, rate * delta)

func face_now(d: Vector3):
	if Vector2(d.x, d.z).length() > 0.01:
		yaw = atan2(d.x, d.z)
		if rig:
			rig.rotation.y = yaw

func physics_move(delta: float):
	velocity.x = move_vel.x + push.x
	velocity.z = move_vel.z + push.z
	if lift > 0.0:
		velocity.y = lift
		lift = 0.0
	elif is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	if is_on_floor() and velocity.y <= 0.0 and _step_up(delta):
		var v = velocity
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		velocity.x = v.x
		velocity.z = v.z
	else:
		move_and_slide()
	_separate()
	air_t = 0.0 if is_on_floor() else air_t + delta
	push = push.move_toward(Vector3.ZERO, delta * 30.0)
	if rig:
		rig.rotation.y = lerp_angle(rig.rotation.y, yaw, min(1.0, delta * 18.0))

func _step_up(delta: float) -> bool:
	var motion = Vector3(velocity.x, 0, velocity.z) * delta
	if motion.length() < 0.0005:
		return false
	var from = global_transform
	var hit = KinematicCollision3D.new()
	if not test_move(from, motion, hit):
		return false
	if hit.get_normal().angle_to(Vector3.UP) <= floor_max_angle:
		return false
	var up = Vector3(0, STEP_UP, 0)
	if test_move(from, up):
		return false
	var ahead = motion.normalized() * max(motion.length(), radius * 0.35)
	var raised = from.translated(up)
	if test_move(raised, ahead):
		return false
	var down = KinematicCollision3D.new()
	var over = raised.translated(ahead)
	if not test_move(over, - up, down):
		return false
	if down.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return false
	var rise = STEP_UP + down.get_travel().y
	if rise < 0.02:
		return false
	global_position = over.origin + down.get_travel()
	return true

func _separate():
	if dead or collision_layer == 0:
		return
	# Grosse Gegner mit eigener Koerperform (Drache) schieben nur aus, sie werden selbst nicht geschoben
	if has_method("push_spheres") and call("push_spheres", global_position).size() == 2:
		return
	for o in get_tree().get_nodes_in_group(target_group):
		if o == self or not o is Actor or o.dead or o.collision_layer == 0:
			continue
		# Grosse Gegner mit eigener Koerperform (Drache): kein Schieben. Der Spieler kann
		# zwischen den Beinen stehen und wird nur von Angriffen getroffen.
		if o.has_method("body_spheres") and o.body_spheres().size() > 0:
			continue
		if o.has_method("push_spheres"):
			var ps = o.push_spheres(global_position)
			if ps.size() == 2:
				var pd: Vector3 = global_position - ps[0]
				pd.y = 0
				var pneed: float = radius + ps[1]
				var pl: = pd.length()
				if pl < pneed:
					# Steckt die Figur mittig in einem Koerperteil, seitlich heraus schieben statt nach vorn
					var dir: Vector3
					if pl > 0.05:
						dir = pd / pl
					else:
						dir = global_position - o.global_position
						dir.y = 0
						dir = dir.normalized() if dir.length() > 0.05 else Vector3.UP.cross(o.forward()).normalized()
					move_and_collide(dir * (pneed - pl))
				continue
		var d: Vector3 = global_position - o.global_position
		if d.y > o.height * 0.9 or - d.y > height * 0.9:
			continue
		d.y = 0
		var need: float = radius + o.radius
		var l: = d.length()
		if l < need:
			var dir = d / l if l > 0.01 else - forward()
			move_and_collide(dir * (need - l))

# Auf den Boden unter den Fuessen setzen (Sicherung gegen haengende Figuren)
func settle():
	var q = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.5, 0), global_position + Vector3(0, -40.0, 0), 1)
	var r = get_world_3d().direct_space_state.intersect_ray(q)
	if r:
		global_position.y = r.position.y
		velocity = Vector3.ZERO
	air_t = 0.0

func tick_poise(delta: float):
	if poise_timer > 0:
		poise_timer -= delta
		if poise_timer <= 0:
			poise = max_poise



func start_attack(a: Dictionary, blend: = 0.12):
	atk = a
	at = a.get("from", 0.0)
	aphase = 0
	rec_t = 0.0
	held = 0.0
	fx_fired = false
	hit_done = {}
	set_state("attack")
	rig.restart(a.an, blend, a.get("wind", 1.0))
	if at > 0.0:
		rig.ap.seek(at, false)


func update_attack(delta: float) -> bool:
	var a = atk
	var h = a.get("hit", [0.2, 0.3])
	var alen = rig.length(a.an)
	move_vel = Vector3.ZERO
	var spd: = 1.0
	if aphase == 0:
		spd = a.get("wind", 1.0)
		if a.has("hold") and at >= a.get("hold_at", h[0] * 0.6) and held < a.hold:
			held += delta
			spd = 0.04
		rig.ap.speed_scale = spd
		at += delta * spd
		if at >= h[0]:
			aphase = 1
			if a.has("snd"):
				A.at(a.snd, global_position, -2.0, a.get("pitch", 1.0))
			else:
				A.at(A.rnd1("whoosh", 5), global_position, -4.0, a.get("pitch", 1.0))
			rig.set_trail(a.get("trail", true), a.get("trail_col", Color(1, 0.92, 0.75)))
	elif aphase == 1:
		spd = a.get("swing", 1.0)
		rig.ap.speed_scale = spd
		at += delta * spd
		if not fx_fired:
			fx_fired = true
			on_attack_fx(a)
		if a.get("dmg", 0.0) > 0:
			check_hits(a)
		if at >= h[1]:
			aphase = 2
			rig.set_trail(false)
	elif aphase == 2:
		spd = a.get("rs", 1.0)
		rig.ap.speed_scale = spd
		at += delta * spd
		if at >= min(alen, a.get("end", alen)):
			aphase = 3
			if a.get("rec", "") != "":
				rig.restart(a.rec, 0.06, spd)
	else:
		spd = a.get("rs", 1.0)
		rec_t += delta * spd
		var rl = rig.length(a.rec) * a.get("rec_part", 0.8) if a.get("rec", "") != "" else 0.0
		if rec_t >= rl:
			return true

	if a.has("lunge") and aphase <= 1:
		var lt = a.get("lunge_t", [h[0] - 0.18, h[1]])
		if at >= lt[0] and at <= lt[1]:
			var dur = max(0.05, (lt[1] - lt[0]) / max(0.1, spd))
			var sp = a.lunge / dur
			var tg = current_target()
			if tg and is_instance_valid(tg):
				var d = tg.global_position - global_position
				d.y = 0
				if d.length() < radius + tg.radius + 0.55:
					sp = 0.0
			move_vel = forward() * sp

	if aphase == 0:
		var tg2 = current_target()
		if tg2 and is_instance_valid(tg2):
			face_dir(tg2.global_position - global_position, a.get("track", 4.0), delta)
	return false

func current_target():
	return null

func on_attack_fx(_a: Dictionary):
	pass

func in_arc(t, reach: float, arc: float) -> bool:
	# Ziele mit eigener Trefferform (der Drache) entscheiden selbst
	if t.has_method("target_arc"):
		return t.target_arc(self, reach, arc)
	var d: Vector3 = t.global_position - global_position
	if abs(d.y) > 2.6:
		return false
	d.y = 0
	var dist = d.length() - t.radius
	if dist > reach:
		return false
	if dist < 0.35:
		return true
	return rad_to_deg(forward().angle_to(d.normalized())) <= arc

func check_hits(a: Dictionary):
	for t in get_tree().get_nodes_in_group(target_group):
		if t.dead or hit_done.has(t) or not in_arc(t, a.get("reach", 2.0), a.get("arc", 70.0)):
			continue
		hit_done[t] = true
		t.receive_hit(self, a.dmg, a.get("poise", 20.0), a.get("parry", true), a)
		if a.has("on_hit"):
			a.on_hit.call(t)

func receive_hit(_from, _dmg: float, _poise: float, _parry: bool, _info: = {}):
	pass
