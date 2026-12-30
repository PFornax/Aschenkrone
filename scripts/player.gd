class_name Player
extends Actor

var stamina: = 100.0
var max_stamina: = 100.0
var stam_delay: = 0.0
var mp: = 50.0
var max_mp: = 50.0
var flask_hp: = 4
var flask_mp: = 1
var cam
var lock: Node3D = null
var buffer: = ""
var buffer_t: = 0.0
var combo: = 0
var sprinting: = false
var sprint_lock: = false      # Sprint gesperrt, bis sich die Ausdauer wieder erholt hat
const SPRINT_RECOVER: = 0.15  # Anteil der Ausdauer, ab dem Sprint wieder geht
var iframes: = 0.0
# Eigene Clips (assets/anim/held.glb): Tempo in m/s, bei dem die Füße genau mit dem Boden laufen
const RICHTUNGEN: = ["vor", "vor_l", "l", "rueck_l", "rueck", "rueck_r", "r", "vor_r"]
const TEMPO_LAUF: = 3.8
const TEMPO_BLOCK: = 2.2
const TEMPO_GEHEN: = 1.65
const SPRINT: = 1.66
const BLOCK_SPEED: = 2.2
var gang_i: = 0
var schritt_i: = -1
var land_t: = 0.0
var abwehr_b: = false
# Anteil der Ausdauerkosten, der bei einem normalen Block (Parade verpasst) anfaellt
const BLOCK_STAM: = 0.3
const SPAM_FACTOR: = [1.0, 0.45, 0.15, 0.03]
const SPAM_RECOVER: = 1.0
var deflect_age: = 99.0
var deflect_win: = 0.2
var deflect_spam: = 0
var deflect_done: = true
var god: = false
var grace: = 0.0
var evade_dir: = Vector3.ZERO
var evade_len: = 0.6
var evade_dist: = 4.0
var heavy_held: = false
var charge: = 0.0
var drink_done: = false
var riposte_target = null
var step_acc: = 0.0
var ghost_t: = 0.0
var interact_obj = null
var slow: = 0.0
var burn_t: = 0.0
var burn_dps: = 0.0
var burn_fx: Node3D = null
var control: = true
var rest: BonfireRest
var fall_start: = 0.0
var item_id: = ""
var was_floor: = true
# Sprung aus dem Sprint
const HOP_HEIGHT: = 0.7
const HOP_SPEED: = 6.6
const HOP_COST: = 14.0
var hop_dir: = Vector3.ZERO
var last_floor: = Vector3.ZERO
# Kampferkennung: solange Gegner jagen, und noch kurz danach
const COMBAT_LINGER: = 3.0
var combat_t: = 0.0
var combat_check: = 0.0

func _ready():
	add_to_group("player")
	target_group = "enemy"
	setup_body(0.38, 1.8, 2)
	rig = Rig.new()
	rig.alias = Rig.HELD
	add_child(rig)
	rest = BonfireRest.new(self)
	add_child(rest)

	var fill = OmniLight3D.new()
	fill.light_color = Color(1.0, 0.92, 0.82)
	fill.light_energy = 0.7
	fill.omni_range = 4.5
	fill.position = Vector3(0, 2.6, 0)
	add_child(fill)
	refresh_equipment()
	full_restore()

func refresh_equipment():
	var S = G.S
	rig.outfit(Rig.ARMOR_SETS[S.armor])
	rig.set_weapon(G.WEAPONS[S.weapon].mesh)
	rig.set_shield(G.SHIELDS[S.shield].mesh)
	rig.haltung(G.WEAPONS[S.weapon].mesh, G.SHIELDS[S.shield].mesh)
	max_hp = G.max_hp()
	max_mp = G.max_mp()
	max_stamina = G.max_stam()
	max_poise = G.ARMORS[S.armor].poise
	poise = max_poise
	hp = min(hp, max_hp)
	mp = min(mp, max_mp)

# Beim Rasten, in Menüs und kurz danach kann niemand angreifen.
func resting() -> bool:
	return not dead and (grace > 0.0 or state == "sit" or (G.main.menus != null and G.main.menus.open and not Net.active))

# Entwicklermodus "Unverwundbar" (god allein wird von Zwischensequenzen benutzt)
func cheat() -> bool:
	return G.cfg.get("dev", false) and G.cfg.get("god", false)

func full_restore():
	refresh_equipment()
	hp = max_hp
	mp = max_mp
	stamina = max_stamina
	flask_hp = G.S.flask_hp
	flask_mp = G.S.flask_total - G.S.flask_hp
	slow = 0.0
	sprint_lock = false
	burn_t = 0.0
	burn_dps = 0.0
	if burn_fx:
		Fx.extinguish(burn_fx)
		burn_fx = null
	for k in G.buffs:
		G.buffs[k] = 0.0
	move_vel = Vector3.ZERO
	push = Vector3.ZERO
	# Stufenaufstieg und Flaschen am Glutmal lassen die Figur sitzen
	if not dead and state == "sit" and rest and rest.holding():
		return
	dead = false
	if rest:
		rest.abort()
	set_state("idle")
	rig.restart("Sword_Idle", 0.0)

func current_target():
	if riposte_target:
		return riposte_target
	if lock and is_instance_valid(lock) and not lock.dead:
		return lock
	return null


func _unhandled_input(e):
	if not control or dead:
		C.forget_hold()
		return
	# Ausweichen zuerst: auf einer geteilten Controller-Taste heißt kurz Rolle, halten Sprint
	if C.evade_event(e):
		buffer = "evade"
		buffer_t = 0.4
	for a in ["light", "heavy", "skill", "art", "use", "knife", "item"]:
		if C.pressed(e, a):
			buffer = a
			buffer_t = 0.4

	if C.pressed(e, "light") and _try_finisher():
		buffer = ""
	if C.pressed(e, "block"):
		press_deflect()
	if C.pressed(e, "swap"):
		G.S.flask_sel = 1 - G.S.flask_sel
		A.play("click_001", -4)
	if C.pressed(e, "item_next"):
		Items.cycle()
		A.play("click_001", -4)
	if C.pressed(e, "lock"):
		toggle_lock()
	if lock and C.pressed(e, "next_target"):
		switch_lock(1)
	if lock and C.pressed(e, "prev_target"):
		switch_lock(-1)
	var used: = false
	if C.pressed(e, "interact") and state in ["idle", "move"] and interact_obj and not (sprinting and C.pressed(e, "jump")):
		used = true
		interact_obj.interact()
	if not used and C.pressed(e, "jump") and sprinting:
		buffer = "jump"
		buffer_t = 0.3

func input_dir() -> Vector3:
	if not control:
		return Vector3.ZERO
	var v = Input.get_vector("left", "right", "forward", "back", C.move_deadzone())
	if v.length() < 0.1:
		return Vector3.ZERO
	var b = Basis(Vector3.UP, cam.yaw)
	return (b * Vector3(v.x, 0, v.y)).limit_length(1.0)


func lock_candidates() -> Array:
	var out = []
	var space = get_world_3d().direct_space_state
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or not e.visible:
			continue
		var lp: Vector3 = e.lock_point()
		var d = lp - global_position
		if d.length() > (40.0 if e.is_in_group("boss") else 22.0):
			continue
		var q = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.5, 0), lp, 1)
		if space.intersect_ray(q):
			continue
		out.append(e)
	return out

func _screen_score(e) -> float:
	var f = Vector3(sin(cam.yaw), 0, cos(cam.yaw)) * -1.0
	var d = e.lock_point() - global_position
	d.y = 0
	return f.angle_to(d.normalized()) * 8.0 + d.length() * 0.35

func toggle_lock():
	if lock:
		lock = null
		return
	var best = null
	var bs = 1000000000.0
	for e in lock_candidates():
		var s = _screen_score(e)
		if s < bs:
			bs = s
			best = e
	lock = best
	if lock:
		A.play("click_001", -8, 1.4)
		if lock.has_method("reset_part"):
			lock.reset_part()
	else:
		cam.recenter(yaw)

func switch_lock(dir: int):
	# Beim Drachen wechselt das Ziel zwischen Kopf und den beiden Beinen
	if lock and is_instance_valid(lock) and lock.has_method("switch_part") and lock.switch_part(dir):
		A.play("click_001", -8, 1.5)
		return
	var c = lock_candidates()
	if c.size() < 2:
		return
	var f = Vector3( - sin(cam.yaw), 0, - cos(cam.yaw))
	var ang = func(e):
		var d = e.lock_point() - global_position
		return atan2(f.cross(d).y, f.dot(d))
	c.sort_custom( func(a, b): return ang.call(a) > ang.call(b))
	var i = c.find(lock)
	lock = c[posmod(i + dir, c.size())]


func _physics_process(delta):
	if G.main == null or cam == null:
		return
	if not Net.active:
		_step(delta)
		return
	Net.scope += 1
	_step(delta)
	Net.scope -= 1

func _step(delta):
	st += delta
	_track_combat(delta)
	buffer_t -= delta
	if buffer_t <= 0:
		buffer = ""
	iframes -= delta
	grace -= delta
	deflect_age += delta
	slow = max(0.0, slow - delta)
	if not dead:
		_tick_burn(delta)
	tick_poise(delta)
	if lock and ( not is_instance_valid(lock) or lock.dead or lock.lock_point().distance_to(global_position) > 45):
		var was = lock
		lock = null
		if is_instance_valid(was) and was.dead:
			var c = lock_candidates()
			c.sort_custom( func(a, b): return a.lock_point().distance_to(global_position) < b.lock_point().distance_to(global_position))
			if c.size() > 0 and c[0].lock_point().distance_to(global_position) < 9.0:
				lock = c[0]
	_regen(delta)
	_pad_feel(delta)
	move_vel = Vector3.ZERO
	if dead:
		physics_move(delta)
		return
	match state:
		"idle", "move":
			_locomotion(delta)
		"block":
			_block(delta)
		"evade":
			_evade(delta)
		"hop":
			_hop(delta)
		"attack":
			_attack(delta)
		"charge":
			_charge(delta)
		"drink":
			_drink(delta)
		"cast":
			_cast(delta)
		"art":
			if st > 0.8:
				set_state("idle")
		"knife":
			if st > 0.35 and not drink_done:
				drink_done = true
				_throw_knife()
			if st > 0.7:
				set_state("idle")
		"hit":
			if st > 0.38:
				set_state("idle")
			elif st > 0.25:
				_try_actions(["evade"])
		"stagger":
			if st > 0.9:
				set_state("idle")
		"down":
			if st > 1.5:
				set_state("idle")
				iframes = 0.5
			elif st > 1.0:
				_try_actions(["evade"])
		"item":
			move_vel = input_dir() * 1.4
			if st > 0.45 and not drink_done:
				drink_done = true
				_apply_item()
			if st > 0.85:
				rig.show_flask(false)
				set_state("idle")
		"sit":
			pass
	physics_move(delta)
	if cheat() and G.main.world and global_position.y < G.main.world.kill_y:
		_rescue()
	_falling()
	_find_interact()

func _falling():
	if is_on_floor():
		if not was_floor:
			var h = fall_start - global_position.y
			if h > 9.0:
				die()
			elif h > 4.0:
				C.rumble(0.45, 0.75, 0.3, true)
				damage_raw((h - 4.0) * 40.0)
				set_state("stagger")
				rig.restart("Held_Landung", 0.06, 0.6)
			elif h > 0.7 and state in ["idle", "move"]:
				land_t = 0.15 if input_dir() != Vector3.ZERO else 0.42
				rig.restart("Held_Landung", 0.06)
		was_floor = true
		fall_start = global_position.y
		last_floor = global_position
	else:
		was_floor = false
		fall_start = max(fall_start, global_position.y)
	if G.main.world and global_position.y < G.main.world.kill_y and not dead:
		die()

func _rescue():
	var p = G.main.get("safe_pos")
	if p == null or p == Vector3.ZERO or p.y < G.main.world.kill_y:
		p = last_floor
	global_position = p + Vector3(0, 0.3, 0)
	velocity = Vector3.ZERO
	fall_start = global_position.y
	was_floor = true

var _beat_t: = 0.0

# Vibration, die vom Zustand kommt: Herzschlag bei wenig Leben, Brennen
func _pad_feel(delta: float):
	_beat_t -= delta
	if dead or _beat_t > 0.0:
		return
	if burn_t > 0.0:
		_beat_t = 0.18
		C.rumble(randf_range(0.08, 0.22), 0.0, 0.1)
	elif hp < max_hp * 0.25 and in_combat():
		_beat_t = 1.1
		C.rumble_double(0.0, 0.3, 0.09, 0.14)

# Rechter Stick: kurz zur Seite schlagen wechselt das Ziel
func _process(_delta):
	var f: = C.flick()
	if f != 0 and lock and control and not dead:
		switch_lock(f)

func in_combat() -> bool:
	return combat_t > 0.0

# Im Kampf ist, wer gejagt wird, im Bosskampf steht oder gerade getroffen hat oder wurde
func _track_combat(delta: float):
	combat_t -= delta
	combat_check -= delta
	if combat_check > 0.0:
		return
	combat_check = 0.2
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or not e.aggro or e.state == "return":
			continue
		if e.is_in_group("boss") or e.global_position.distance_to(global_position) < 32.0:
			combat_t = COMBAT_LINGER
			return

func _regen(delta):
	if cheat() and not dead:
		hp = max_hp
	for k in G.buffs:
		G.buffs[k] = max(0.0, G.buffs[k] - delta)
	if G.buffs.heal > 0 and not dead:
		hp = min(max_hp, hp + max_hp * 0.05 * delta)
	stam_delay -= delta
	if stam_delay <= 0 and not dead:
		var r = 42.0
		if state == "block":
			r = 9.0
		if G.S.ring == "windring":
			r *= 1.25
		if G.weight_class() == 2:
			r *= 0.85
		if G.buffs.stam > 0:
			r *= 1.6
		stamina = min(max_stamina, stamina + r * delta)
	var mr = G.ARMORS[G.S.armor].get("mp_regen", 0.0)
	mp = min(max_mp, mp + mr * delta)

func use_stam(v: float):
	stamina = max(-20.0, stamina - v)
	stam_delay = 0.75
	if stamina <= 0.0:
		sprint_lock = true

func _locomotion(delta):
	if _try_actions(["jump", "evade", "light", "heavy", "skill", "art", "use", "knife", "item"]):
		return
	if control and Input.is_action_pressed("block") and is_on_floor():
		set_state("block")
		rig.play("Held_Block", 0.14)
		return
	var dir = input_dir()
	var wc = G.weight_class()
	var base = [4.4, 3.85, 3.1][wc]
	if sprint_lock and stamina >= max_stamina * SPRINT_RECOVER:
		sprint_lock = false
	sprinting = C.sprint_wanted(dir != Vector3.ZERO) and control and dir != Vector3.ZERO and stamina > 0.0 and not sprint_lock
	if sprinting:
		if in_combat():
			use_stam(11.0 * delta)
			stam_delay = 0.2
		if sprint_lock:
			sprinting = false
		else:
			base *= SPRINT
	if slow > 0:
		base *= 0.55
	land_t -= delta
	var faellt: = not is_on_floor() and air_t > 0.22
	var tg = current_target()
	if dir != Vector3.ZERO:
		move_vel = dir * base
		state = "move"
		if tg and not sprinting:
			move_vel *= 0.86
			face_dir(tg.lock_point() - global_position, 12.0, delta)
		else:
			face_dir(dir, 11.0, delta)
		if faellt:
			rig.play("Held_Fall", 0.25)
		elif land_t > 0.0:
			pass
		elif sprinting:
			rig.play("Sprint", 0.18, clampf(base / 7.6, 0.78, 0.95))
		elif tg:
			_gang("Held_Lauf_", dir, move_vel.length() / TEMPO_LAUF)
		elif dir.length() < 0.55:
			rig.play("Walk", 0.2, clampf(move_vel.length() / TEMPO_GEHEN, 0.6, 1.5))
		else:
			gang_i = 0
			_gang("Held_Lauf_", forward(), move_vel.length() / TEMPO_LAUF)
		_schritte(delta, wc)
	else:
		state = "idle"
		if tg:
			face_dir(tg.lock_point() - global_position, 12.0, delta)
		if faellt:
			rig.play("Held_Fall", 0.25)
		elif land_t <= 0.0:
			rig.play("Sword_Idle", 0.3)

# Clip für die Laufrichtung relativ zur Blickrichtung. Beim Wechsel läuft der Schritt an derselben Stelle weiter.
func _gang(art: String, dir: Vector3, tempo: float):
	var l: Vector3 = Basis(Vector3.UP, - yaw) * dir
	var w: = atan2(l.x, l.z)
	if absf(angle_difference(gang_i * PI / 4.0, w)) > deg_to_rad(29.0) or not rig.cur.begins_with(art):
		gang_i = posmod(roundi(w / (PI / 4.0)), 8)
	var n: String = art + RICHTUNGEN[gang_i]
	tempo = clampf(tempo, 0.55, 1.4)
	if rig.cur == n:
		rig.play(n, 0.0, tempo)
		return
	var von: = -1.0
	if rig.cur.begins_with("Held_Lauf_") or rig.cur.begins_with("Held_Block_"):
		von = rig.ap.current_animation_position / rig.length(rig.cur) * rig.length(n)
	rig.play(n, 0.2, tempo, von)

# Schrittgeräusche, wenn in den eigenen Clips ein Fuß aufsetzt (bei 0 und bei der Hälfte)
func _schritte(delta: float, wc: int, leiser: = 0.0):
	var tritt: = false
	if rig.cur.begins_with("Held_") or rig.cur == "Walk":
		var i: = int(rig.ap.current_animation_position / rig.length(rig.cur) * 2.0 + 0.1) % 2
		tritt = i != schritt_i
		schritt_i = i
	else:
		step_acc += delta * move_vel.length()
		tritt = step_acc > 1.9
		if tritt:
			step_acc = 0.0
	if not tritt or not is_on_floor():
		return
	A.at(A.rnd(G.main.world.step_sound, 3), global_position, (-12.0 if wc == 0 else -8.0) - leiser)
	if wc == 2:
		A.at(A.rnd("impactPlate_medium", 1), global_position, -18.0 - leiser, 1.3)

func _can_deflect() -> bool:
	if not is_on_floor():
		return false
	match state:
		"idle", "move", "block", "charge":
			return true
		"attack":
			return not atk.get("crit", false)
		"evade":
			return st > evade_len * 0.55
		"hit":
			return st > 0.12
		"knife":
			return st > 0.35
	return false

func press_deflect():
	if not control or dead:
		return
	if not _can_deflect():
		buffer = "block"
		buffer_t = 0.3
		return
	buffer = ""
	# Wiederholtes Drücken ohne Treffer schrumpft das Fenster stark; nach 1 s Ruhe ist es wieder voll.
	if deflect_age < SPAM_RECOVER and not deflect_done:
		deflect_spam = mini(deflect_spam + 1, SPAM_FACTOR.size() - 1)
	else:
		deflect_spam = 0
	deflect_done = false
	deflect_age = 0.0
	deflect_win = G.deflect_window(G.S.shield) * SPAM_FACTOR[deflect_spam]
	combo = 0
	riposte_target = null
	sprinting = false
	rig.set_trail(false)
	var tg = current_target()
	if not tg:
		var best: = 7.0
		for e in get_tree().get_nodes_in_group("enemy"):
			var d: float = e.global_position.distance_to(global_position)
			if not e.dead and e.state == "attack" and d < best:
				best = d
				tg = e
	if tg:
		face_now(tg.lock_point() - global_position)
	set_state("block")

	if not rig.cur.begins_with("Held_Block"):
		rig.play("Held_Block", 0.08)
	rig.overlay("Held_Parade", 0.03)
	Net.send_overlay("Held_Parade", 0.03)
	A.at("cloth1", global_position, -8, 1.3)

func _block(delta):
	if not control or ( not Input.is_action_pressed("block") and deflect_age > 0.28):
		set_state("idle")
		return
	if _try_actions(["evade", "light", "heavy", "skill", "art", "use", "item"]):
		return
	var dir = input_dir()
	var tg = current_target()
	if tg:
		face_dir(tg.lock_point() - global_position, 14.0, delta)
	elif dir != Vector3.ZERO:
		face_dir(dir, 8.0, delta)
	move_vel = dir * BLOCK_SPEED * (0.55 if slow > 0 else 1.0)
	if dir != Vector3.ZERO:
		rig.beine_ziel = 0.0
		_gang("Held_Block_", dir, move_vel.length() / TEMPO_BLOCK)
		_schritte(delta, G.weight_class(), 5.0)
	else:
		rig.beine_ziel = 1.0
		rig.play("Held_Block", 0.2)

func _deflect(from, poise_dmg: float, info: Dictionary, dir: Vector3):
	deflect_done = true
	deflect_spam = 0
	var spot: = global_position + Vector3(0, 1.3, 0) + forward() * 0.65
	A.at("impactMetal_heavy_000", global_position, 6, 1.3, 0.12)
	A.at("impactMetal_medium_000", global_position, 1, 1.55, 0.1)
	A.at("impactBell_heavy_000", global_position, -9, 2.1, 0.05)
	# Parade: harter, kurzer Schlag mit Nachklang
	C.rumble_double(0.55, 0.5, 0.08, 0.03)
	push = - dir * min(5.0, 1.5 + poise_dmg * 0.04)
	stamina = min(max_stamina, stamina + 10.0)
	iframes = 0.07
	HitFx.screenshake(0.32, -dir)
	HitFx.impact_sparks(G.main.fx_root, spot, -dir, Color(0.95, 0.52, 0.18), 18, 6.0)

	# Abwechselnd nach außen und nach innen abgelenkt
	rig.overlay("Held_Abwehr_B" if abwehr_b else "Held_Abwehr_A", 0.0)
	Net.send_overlay("Held_Abwehr_B" if abwehr_b else "Held_Abwehr_A", 0.0)
	abwehr_b = not abwehr_b
	if from is Actor and from.has_method("deflected") and not info.get("projectile", false):
		from.deflected()

func _try_actions(list: Array) -> bool:
	if buffer == "" or not list.has(buffer) or not control or not is_on_floor():
		return false
	var b = buffer
	match b:
		"jump":
			if stamina <= 0 or state != "move" or input_dir() == Vector3.ZERO:
				return false
			_start_hop()
		"evade":
			if stamina <= 0:
				return false
			if sprinting and state == "move" and input_dir() != Vector3.ZERO:
				_start_hop()
			else:
				_start_evade()
		"block":
			press_deflect()
			return true
		"light":
			if _try_finisher():
				buffer = ""
				return true
			if stamina <= 0:
				return false
			if not _try_critical():
				if sprinting:
					_swing("sprint")
				else:
					_swing("light")
		"heavy":
			if stamina <= 0:
				return false
			charge = 0.0
			combo = 0
			set_state("charge")
			var great = G.WEAPONS[G.S.weapon].moves == "great"
			rig.restart("Sword_Heavy_D" if great else "Sword_Heavy_C", 0.15, 0.7)
		"skill":
			if not _start_skill():
				buffer = ""
				return false
		"art":
			if not Arts.perform(self):
				buffer = ""
				return false
		"use":
			_start_drink()
		"item":
			if not _start_item():
				buffer = ""
				return false
		"knife":
			if G.S.knives <= 0:
				buffer = ""
				return false
			G.S.knives -= 1
			drink_done = false
			set_state("knife")
			_face_input_or_target()
			rig.restart("OverhandThrow", 0.1, 1.4)
	buffer = ""
	return true

func _face_input_or_target():
	var tg = current_target()
	if tg:
		face_now(tg.lock_point() - global_position)
	else:
		var d = input_dir()
		if d != Vector3.ZERO:
			face_now(d)


func _start_evade():
	var wc = G.weight_class()
	var dir = input_dir().normalized()
	var backstep = dir == Vector3.ZERO
	evade_len = [0.6, 0.74, 0.98][wc]
	evade_dist = [4.8, 4.1, 3.0][wc]
	iframes = [0.36, 0.31, 0.22][wc]
	use_stam([16.0, 21.0, 30.0][wc])
	combo = 0
	set_state("evade")
	rig.set_trail(false)
	if backstep:
		var tg = current_target()
		if tg:
			face_now(tg.lock_point() - global_position)
		evade_dir = - forward()
		evade_len *= 0.7
		evade_dist *= 0.55
		iframes *= 0.6
		rig.restart("Jog_Bwd", 0.05, 1.8)
		set_meta("evade_kind", "back")
	else:
		evade_dir = dir
		face_now(dir)
		rig.restart("Roll", 0.05, 1.47 / (evade_len * [1.18, 1.22, 1.3][wc]))
		set_meta("evade_kind", "roll")
	A.at("cloth2", global_position, -2)
	A.at(A.rnd("impactPlate_medium", 1), global_position, -14 if wc < 2 else -8, 1.2 if wc == 0 else 0.9)
	C.rumble(0.14, 0.05 if wc == 2 else 0.0, 0.08)

func _evade(delta):
	var f = st / evade_len
	var curve = (1.0 - f * f) * 1.5 if f < 1.0 else 0.0
	move_vel = evade_dir * (evade_dist / evade_len) * max(curve, 0.0)
	if f > 0.72:
		if buffer in ["light", "heavy"] and stamina > 0:
			if buffer == "light" and not _try_critical():
				_swing("roll")
				buffer = ""
				return
		if f > 0.88 and _try_actions(["evade", "heavy", "use", "skill", "art"]):
			return
	if f >= 1.0:
		set_state("idle")


# Kurzer Sprung nach vorne aus dem Sprint; Angriffe daraus sind Sprungangriffe
func _start_hop():
	hop_dir = input_dir().normalized()
	face_now(hop_dir)
	use_stam(HOP_COST)
	combo = 0
	sprinting = false
	set_state("hop")
	rig.set_trail(false)
	lift = sqrt(2.0 * GRAVITY * HOP_HEIGHT)
	iframes = max(iframes, 0.12)
	rig.play("Held_Sprung", 0.14, 1.0, 0.0)      # blendet aus dem laufenden Schritt über, restart würde springen
	A.at("cloth2", global_position, -2, 1.2)

func _hop(_delta):
	move_vel = hop_dir * HOP_SPEED * (0.7 if slow > 0 else 1.0)
	if buffer in ["light", "heavy"] and stamina > 0 and st > 0.05:
		if buffer == "light" and _try_finisher():
			buffer = ""
			return
		_jump_attack(buffer == "heavy")
		buffer = ""
		return
	if st > 0.5 and not is_on_floor():
		rig.play("Held_Fall", 0.2)
	if st > 0.12 and is_on_floor():
		set_state("idle")
		step_acc = 0.0
		C.rumble(0.0, 0.18, 0.07)
		# Wer weiterläuft, federt nur kurz ein
		land_t = 0.15 if input_dir() != Vector3.ZERO else 0.42
		rig.restart("Held_Landung", 0.06)
		A.at(A.rnd(G.main.world.step_sound, 3), global_position, -5.0)

func _jump_attack(heavy: bool):
	var a = _moves("heavy" if heavy else "light")
	a.merge({"an": "Sword_GroundPound" if heavy else "Sword_Heavy_A", "rec": "" if heavy else "Sword_Heavy_A_Rec", 
		"hit": [0.25, 0.45] if heavy else [0.36, 0.56], "wind": (0.9 if heavy else 1.5) * G.WEAPONS[G.S.weapon].spd, 
		"end": 1.0, "lunge": 0.0, "kind": "jump", "arc": 100.0, "air": true}, true)
	a.dmg *= 1.1 if heavy else 1.35
	a.poise *= 1.3 if heavy else 1.6
	use_stam(a.cost)
	start_attack(a, 0.08)

# Todesstoss an einem am Boden knienden Boss
func _try_finisher() -> bool:
	if not control or dead or (G.main.get("busy") == true):
		return false
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.has_method("can_finish") or not e.can_finish():
			continue
		var d: Vector3 = e.global_position - global_position
		if abs(d.y) > 2.5:
			continue
		d.y = 0
		if d.length() > e.radius + radius + 2.2:
			continue
		face_now(d)
		set_state("idle")
		rig.set_trail(false)
		e.finishing = true
		if G.main.has_method("boss_finisher"):
			G.main.boss_finisher(e)
		else:
			e.finish()
		return true
	return false

func _moves(kind: String) -> Dictionary:
	var w = G.WEAPONS[G.S.weapon]
	var sp: float = w.spd
	var great = w.moves == "great"
	var a: Dictionary
	if kind == "light":
		if great:
			a = [
				{"an": "Sword_Heavy_A", "rec": "Sword_Heavy_A_Rec", "hit": [0.36, 0.56], "wind": 0.72, "lunge": 0.8, "m": 1.0}, 
				{"an": "Sword_Heavy_B", "rec": "Sword_Heavy_B_Rec", "hit": [0.3, 0.48], "wind": 0.6, "lunge": 0.8, "m": 1.05}, 
				{"an": "Sword_Regular_C", "hit": [0.56, 0.74], "wind": 0.9, "end": 1.35, "lunge": 1.4, "m": 1.25}, 
			][combo % 3]
		else:
			a = [
				{"an": "Sword_Regular_A", "rec": "Sword_Regular_A_Rec", "hit": [0.16, 0.34], "wind": 0.8, "lunge": 0.7, "m": 1.0}, 
				{"an": "Sword_Regular_B", "rec": "Sword_Regular_B_Rec", "hit": [0.17, 0.34], "wind": 0.8, "lunge": 0.7, "m": 1.05}, 
				{"an": "Sword_Regular_C", "hit": [0.55, 0.76], "wind": 1.3, "end": 1.3, "lunge": 1.3, "m": 1.3}, 
			][combo % 3]
		a.cost = 24.0 if great else 14.0
	elif kind == "heavy":
		a = {"an": "Sword_Heavy_D" if great else "Sword_Heavy_C", "hit": [0.55, 0.75] if great else [0.4, 0.62], "wind": 0.9, "lunge": 1.2, "m": 1.75, 
			"end": 1.4 if great else 0.7, "rec": "" if great else "Sword_Heavy_C_Rec", "arc": 90.0}
		a.cost = 36.0 if great else 26.0
	elif kind == "sprint":
		a = {"an": "Sword_Dash", "hit": [0.25, 0.45], "wind": 0.9, "end": 1.0, "lunge": 2.6, "lunge_t": [0.0, 0.45], "m": 1.25}
		a.cost = 24.0
	else:
		a = {"an": "Sword_UpperCut", "rec": "", "hit": [0.14, 0.36], "wind": 0.9, "lunge": 0.9, "m": 1.0}
		a.cost = 16.0
	a.wind *= sp
	a.swing = sp * (0.9 if great else 1.0)
	a.rs = sp * 1.25
	a.rec_part = 0.7
	a.dmg = G.attack_power() * a.m
	a.reach = w.reach
	a.arc = a.get("arc", 75.0)
	a.poise = w.poise * a.m
	a.trail_col = Color(0.55, 0.8, 1.0) if G.S.weapon == "frostblade" else Color(1, 0.9, 0.7)
	a.pitch = 0.75 if great else 1.1
	a.kind = kind
	a.merge(G.weapon_type())
	return a

func _swing(kind: String):
	if kind != "light":
		combo = 0
	var a = _moves(kind)
	use_stam(a.cost)
	_face_input_or_target()
	start_attack(a, 0.1)

func _charge(delta):
	var great = G.WEAPONS[G.S.weapon].moves == "great"
	var hold_at = 0.42 if great else 0.26
	var t = rig.ap.current_animation_position
	if t >= hold_at:
		rig.ap.speed_scale = 0.02
		charge += delta
		# Aufladen: die Spannung steigt spürbar an
		C.rumble(0.08 + 0.24 * minf(charge / 0.9, 1.0), 0.0, 0.09)
		if charge > 0.25 and Engine.get_physics_frames() % 4 == 0:
			Fx.burst(G.main.fx_root, rig.weapon.global_position, Color(1.0, 0.6, 0.2), 3, 1.2, 0.04, 0.35)
	var tg = current_target()
	if tg:
		face_dir(tg.lock_point() - global_position, 8.0, delta)
	else:
		face_dir(input_dir(), 8.0, delta)
	if t >= hold_at and ( not Input.is_action_pressed("heavy") or charge > 0.9):
		var a = _moves("heavy")
		var full = charge > 0.85
		if full:
			a.dmg *= 1.45
			a.poise *= 1.6
			A.at("impactMetal_heavy_002", global_position, -4, 0.7)
			C.rumble(0.22, 0.4, 0.12)
		use_stam(a.cost)
		a.from = t
		atk = a
		at = t
		aphase = 0
		held = 0.0
		fx_fired = false
		hit_done = {}
		set_state("attack")
		rig.ap.speed_scale = a.wind

func _attack(delta):
	if atk.get("crit", false):
		iframes = 0.1
	var done = update_attack(delta)
	if state != "attack":
		return
	if atk.get("air", false) and ( not is_on_floor() or lift > 0.0):
		move_vel = hop_dir * HOP_SPEED * 0.85
	if aphase >= 2 and not atk.get("crit", false):
		if buffer == "light" and atk.get("kind", "") == "light" and stamina > 0 and (aphase == 3 or at > atk.hit[1] + 0.02):
			combo += 1
			buffer = ""
			if not _try_critical():
				_swing("light")
			return
		if (aphase == 3 and rec_t > 0.12) or at > atk.hit[1] + 0.15:
			if _try_actions(["evade"]):
				return
		if aphase == 3 and rec_t > 0.3:
			if _try_actions(["light", "heavy", "use", "skill", "art", "item"]):
				return
			if input_dir() != Vector3.ZERO and rec_t > 0.42:
				done = true
	if done:
		combo = 0
		riposte_target = null
		rig.set_trail(false)
		set_state("idle")

func _try_critical() -> bool:
	var w = G.WEAPONS[G.S.weapon]
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead:
			continue
		var d = e.global_position - global_position
		d.y = 0
		if d.length() > e.radius + 2.0:
			continue
		var riposte = e.state == "parried"
		var back = not riposte and e.can_backstab() and e.forward().dot(d.normalized()) > 0.6 and forward().dot(d.normalized()) > 0.5 and d.length() < e.radius + 1.5
		if not (riposte or back):
			continue
		face_now(d)
		riposte_target = e
		var mult = (3.2 if riposte else 2.4) * w.get("crit", 1.0)
		var a = {"an": "Sword_Dash", "hit": [0.3, 0.45], "wind": 0.75, "swing": 1.0, "rs": 1.2, "end": 1.0, "dmg": 0.0, 
			"reach": 3.0, "arc": 90.0, "crit": true, "kind": "crit", "lunge": 0.0, "snd": "knifeSlice", "victim": e, "cdmg": G.attack_power() * mult}
		e.hold_for_critical()
		start_attack(a, 0.08)
		iframes = 0.2
		return true
	return false

func on_attack_fx(a: Dictionary):
	if a.get("crit", false):
		var e = a.victim
		if is_instance_valid(e) and not e.dead:
			e.receive_critical(self, a.cdmg)
			A.at(A.rnd("impactFlesh", 2), e.global_position, 3, 0.9, 0.06)
			A.at("impactPunch_heavy_000", e.global_position, 2, 0.8)
			A.at("impactMetal_heavy_001", e.global_position, 0, 0.7)
	elif a.has("wave"):
		Fx.shockwave(G.main.fx_root, global_position + forward() * 1.2, a.wave, a.wave_dmg, self, a.get("wave_col", Color(1.0, 0.7, 0.3)), 14.0, {"el": a.get("el", ""), "elp": a.get("elp", 0.0)})
		A.at("impactMining_000", global_position, 4, 0.6)
		cam.shake(0.4)


func _start_item() -> bool:
	var id: String = G.S.get("item_sel", "")
	if id == "" or Items.count(id) <= 0:
		G.main.hud.notify("Kein Gegenstand bereit.", 1.5)
		return false
	if id == "heimstein" and G.main.world and G.main.world.boss and is_instance_valid(G.main.world.boss) and G.main.world.boss.active:
		G.main.hud.notify("Nicht vor diesem Feind.", 1.5)
		return false
	item_id = id
	drink_done = false
	set_state("item")
	if Items.DATA[id].get("throw", false):
		_face_input_or_target()
		rig.restart("OverhandThrow", 0.1, 1.2)
	else:
		rig.restart("Consume", 0.1, 1.3)
	return true

func _apply_item():
	var id: = item_id
	if not Items.take(id):
		return
	var it = Items.DATA[id]
	var at_body: = global_position + Vector3(0, 1.0, 0)
	if it.get("throw", false):
		var tg = current_target()
		var from = global_position + Vector3(0, 1.4, 0) + forward() * 0.6
		var aim = forward()
		if tg:
			aim = (tg.lock_point() - from).normalized()
		var fire = id == "brandkrug"
		Fx.projectile(G.main.fx_root, from, aim * 20.0, {"dmg": (120.0 if fire else 70.0) + G.S.level * 3.0, "poise": 25.0 if fire else 80.0, "owner": self, "color": it.col, "size": 0.22, "explode": 2.6, "el": "feuer" if fire else "frost", "elp": 1.0, "home": tg, "homing": 0.8})
		A.at("arrow-1", global_position, -2, 0.8)
		G.save_game()
		return
	Fx.burst(G.main.fx_root, at_body, it.col, 34, 1.8, 0.05, 0.9)
	match id:
		"heilkraut":
			G.buffs.heal = 6.0
		"bitterwurz":
			G.buffs.stam = 45.0
		"blutharz":
			G.buffs.atk = 30.0
		"eisensalbe":
			G.buffs.def = 30.0
		"mondtau":
			mp = min(max_mp, mp + max_mp * 0.5)
		"aschebeutel":
			lock = null
			grace = 2.0
			for e in get_tree().get_nodes_in_group("enemy"):
				if not e.is_in_group("boss") and not e.dead and e.aggro and not String(e.type).begins_with("npc_") and e.global_position.distance_to(global_position) < 14.0:
					e.aggro = false
					e.chain = null
					e.set_state("return")
					if Net.active and e.netp:
						Net.sync.action(e, "calm")
		"heimstein":
			var b: String = G.S.bonfire
			if G.main.BONFIRES.has(b):
				G.main.travel.call_deferred(G.main.BONFIRES[b][0], b, false)
	A.at(A.rnd1("drink", 2), global_position, 0)
	G.save_game()

func _start_drink():
	drink_done = false
	set_state("drink")
	rig.show_flask(true)
	rig.restart("Consume", 0.12, 1.05)

func _drink(delta):
	var dir = input_dir()
	move_vel = dir * 1.4
	if dir != Vector3.ZERO:
		var tg = current_target()
		face_dir(tg.lock_point() - global_position if tg else dir, 6.0, delta)
	if st > 0.62 and not drink_done:
		drink_done = true
		var sel = G.S.flask_sel
		if sel == 0 and flask_hp > 0:
			flask_hp -= 1
			hp = min(max_hp, hp + G.flask_heal())
			C.rumble_double(0.2, 0.08, 0.1, 0.1)
			A.at(A.rnd1("drink", 2), global_position, 2)
			Fx.burst(G.main.fx_root, global_position + Vector3(0, 1.0, 0), Color(1.0, 0.75, 0.25), 30, 1.6, 0.05, 0.9)
		elif sel == 1 and flask_mp > 0:
			flask_mp -= 1
			mp = min(max_mp, mp + G.flask_mana())
			C.rumble_double(0.2, 0.0, 0.1, 0.1)
			A.at(A.rnd1("drink", 2), global_position, 2, 1.2)
			Fx.burst(G.main.fx_root, global_position + Vector3(0, 1.0, 0), Color(0.3, 0.55, 1.0), 30, 1.6, 0.05, 0.9)
		else:
			A.play("error_004", -6)
	if st > 1.15:
		rig.show_flask(false)
		set_state("idle")


func _start_skill() -> bool:
	var sp = G.SPELLS[G.S.spell]
	if mp < sp.cost or stamina <= 0:
		G.main.hud.flash_mp()
		A.play("error_004", -6)
		return false
	mp -= sp.cost
	drink_done = false
	_face_input_or_target()
	combo = 0
	match G.S.spell:
		"klingensturm":
			use_stam(20)
			var a = _moves("light")
			a = {"an": "Sword_Regular_Combo", "hit": [0.66, 1.0], "wind": 1.5, "swing": 1.1, "rs": 1.5, "end": 1.9, "dmg": G.attack_power() * 2.2 * (1.0 + (G.spell_power() - 1.0) * 0.5), 
				"reach": 3.2, "arc": 170.0, "poise": 60.0, "lunge": 2.5, "lunge_t": [0.0, 0.8], "kind": "skill", "wave": 5.0, "wave_dmg": G.attack_power() * 0.8, "trail_col": Color(1.0, 0.55, 0.15)}
			A.at("magic-2", global_position)
			start_attack(a.merged(G.weapon_type()), 0.1)
		"erdstoss":
			use_stam(24)
			var a = {"an": "Sword_GroundPound", "hit": [0.25, 0.42], "wind": 0.45, "swing": 0.9, "rs": 1.1, "dmg": G.attack_power() * 1.4, 
				"reach": 2.8, "arc": 120.0, "poise": 90.0, "lunge": 1.5, "kind": "skill", "wave": 8.0, "wave_dmg": G.attack_power() * 1.3}
			A.at("magic-4", global_position)
			start_attack(a.merged({"dt": "wucht"}), 0.1)
		"schattenschritt":
			use_stam(16)
			var tg = current_target()
			Fx.burst(G.main.fx_root, global_position + Vector3(0, 0.9, 0), Color(0.4, 0.2, 0.8), 30, 3.0, 0.08, 0.5)
			Fx.afterimage(G.main.fx_root, rig, Color(0.5, 0.3, 1.0))
			if tg:
				var behind = tg.global_position - tg.forward() * (tg.radius + 1.0)
				var q = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1, 0), behind + Vector3(0, 1, 0), 1)
				if not get_world_3d().direct_space_state.intersect_ray(q):
					global_position = behind
				face_now(tg.lock_point() - global_position)
			else:
				move_and_collide(forward() * 6.0)
			iframes = 0.4
			A.at("magic-1", global_position, 0, 1.4)
			var a = {"an": "Sword_UpperCut", "hit": [0.14, 0.38], "wind": 0.8, "swing": 1.0, "rs": 1.4, "dmg": G.attack_power() * 1.8 * G.WEAPONS[G.S.weapon].get("crit", 1.0), 
				"reach": 2.8, "arc": 110.0, "poise": 45.0, "kind": "skill", "trail_col": Color(0.6, 0.3, 1.0)}
			start_attack(a.merged({"dt": G.weapon_type().dt, "el": "seele", "elp": 0.3}), 0.05)
		_:
			use_stam(12)
			set_state("cast")
			rig.restart("Spell_Simple_Enter", 0.12, 1.4)
			A.at("magic-3", global_position, -2)
	return true

func _cast(delta):
	var tg = current_target()
	if tg and st < 0.4:
		face_dir(tg.lock_point() - global_position, 12.0, delta)
	if st > 0.36 and not drink_done:
		drink_done = true
		rig.restart("Spell_Simple_Shoot", 0.05, 0.9)
		C.rumble(0.32, 0.12, 0.15, true)
		var from = global_position + Vector3(0, 1.35, 0) + forward() * 0.8
		var aim = forward()
		if tg:
			aim = (tg.lock_point() - from).normalized()
		var p = G.spell_power()
		match G.S.spell:
			"feuerball":
				Fx.projectile(G.main.fx_root, from, aim * 20.0, {"dmg": 100.0 * p, "poise": 35.0, "owner": self, "color": Color(1.0, 0.42, 0.08), "size": 0.3, "explode": 2.4, "el": "feuer", "elp": 1.0, "home": tg, "homing": 1.4})
				A.at("magic-5", global_position)
			"aschenlanze":
				Fx.projectile(G.main.fx_root, from, aim * 42.0, {"dmg": 185.0 * p, "poise": 55.0, "owner": self, "color": Color(0.85, 0.9, 1.0), "size": 0.18, "el": "seele", "elp": 1.0, "pierce": true, "stretch": 6.0})
				A.at("magic-2", global_position, 0, 1.3)
			"glutnova":
				Fx.shockwave(G.main.fx_root, global_position, 8.0, 170.0 * p, self, Color(1.0, 0.35, 0.05), 14.0, {"el": "feuer", "elp": 1.0})
				Fx.burst(G.main.fx_root, global_position + Vector3(0, 0.5, 0), Color(1.0, 0.4, 0.05), 120, 9.0, 0.12, 0.8)
				A.at("magic-4", global_position, 3, 0.7)
				cam.shake(0.4)
	if st > 0.85:
		set_state("idle")

func _throw_knife():
	var tg = current_target()
	var from = global_position + Vector3(0, 1.4, 0) + forward() * 0.6
	var aim = forward()
	if tg:
		aim = (tg.lock_point() - from).normalized()
	Fx.projectile(G.main.fx_root, from, aim * 30.0, {"dmg": 38.0 + G.stat("dex") * 2.0, "poise": 6.0, "dt": "stich", "owner": self, "mesh": "knife", "home": tg, "homing": 0.8})
	A.at("arrow-1", global_position, -2, 1.4)


func receive_hit(from, dmg: float, poise_dmg: float, parryable: bool, info: = {}):
	if dead or god or resting():
		return
	if iframes > 0:
		return
	var front = true
	var dir = Vector3.ZERO
	if from and is_instance_valid(from):
		dir = from.global_position - global_position
		dir.y = 0
		dir = dir.normalized()
		front = forward().dot(dir) > 0.15
	var guard_ok: bool = not info.get("unblockable", false) and ( not (from and is_instance_valid(from)) or forward().dot(dir) > -0.1)
	if state == "block" and deflect_age <= deflect_win and guard_ok and (parryable or info.get("projectile", false)):
		_deflect(from, poise_dmg, info, dir)
		return
	combat_t = COMBAT_LINGER
	if cheat():
		return
	if from is Enemy:
		info = Dmg.of_enemy(info, from.type)
	dmg *= Dmg.factor(info, G.armor_res())
	if state == "block" and front and not info.get("unblockable", false):
		var sh = G.SHIELDS[G.S.shield]
		var guard: float = max(sh.block, 0.55)
		use_stam((dmg * (1.05 - guard) * 0.9 + poise_dmg * 0.55) * BLOCK_STAM)
		damage_raw(dmg * (1.0 - guard) * (1.0 - G.defense()))
		A.at("impactMetal_medium_000", global_position, 3, 0.9)
		Fx.burst(G.main.fx_root, global_position + Vector3(0, 1.2, 0) + forward() * 0.6, Color(1.0, 0.8, 0.5), 14, 4.0, 0.04, 0.3)
		push = - dir * min(6.0, poise_dmg * 0.09)
		rig.overlay("Held_Blocktreffer", 0.02)
		Net.send_overlay("Held_Blocktreffer", 0.02)
		cam.shake(0.15)
		C.rumble(0.18, clampf(0.18 + poise_dmg / 260.0, 0.18, 0.55), 0.14)
		if stamina <= 0 and not dead:
			set_state("stagger")
			rig.restart("Idle_Shield_Break", 0.05, 0.9)
		return
	damage_raw(dmg * (1.0 - G.defense()))
	Fx.blood(G.main.fx_root, global_position + Vector3(0, 1.1, 0), - dir)
	A.at(A.rnd("impactFlesh", 2), global_position, 2, 0.92, 0.06)
	A.at(A.rnd("impactPunch_heavy", 2), global_position, 1)
	A.at(A.rnd1("hurt", 3), global_position, -2)
	A.at(A.rnd("impactPlate_medium", 1), global_position, -6, 0.8)
	# Gerichtete Funken und weicher Kamera-Stoss
	var hit_dir = Vector3.ZERO
	if from and is_instance_valid(from):
		hit_dir = global_position - from.global_position
		hit_dir.y = 0
		if hit_dir.length() > 0.05:
			hit_dir = hit_dir.normalized()
		else:
			hit_dir = - forward()
	var hp = global_position + Vector3(0, 1.1, 0)
	HitFx.impact_sparks(G.main.fx_root, hp, hit_dir, Color(1.0, 0.78, 0.42), 16, 5.0)
	BloodBody.apply_hit(self, hp, hit_dir, 1.0)
	if from != null and is_instance_valid(from) and from is Node3D:
		BloodBody.apply_weapon(from, 0.8)
	HitFx.screenshake(clamp(dmg / 400.0, 0.1, 0.42), hit_dir)
	G.main.hud.hurt()
	var wucht: = clampf(dmg / max_hp, 0.0, 0.6)
	C.rumble(0.2 + wucht * 0.8, 0.22 + wucht * 0.65, 0.12 + wucht * 0.4, true)
	if info.get("frost", false):
		slow = 2.5
	if info.get("el", "") == "feuer" and info.get("elp", 0.0) >= 0.45:
		ignite(1.0 if info.get("elp", 0.0) >= 0.9 else 0.7)
	if dead:
		return
	rig.show_flask(false)
	rig.set_trail(false)
	riposte_target = null
	poise -= poise_dmg
	poise_timer = 4.0
	push = - dir * min(9.0, poise_dmg * 0.11)
	if poise_dmg >= 55.0 and poise <= 0:
		poise = max_poise
		set_state("down")
		rig.restart("Hit_Knockback", 0.05, 0.6)
		iframes = 0.9
	elif poise <= 0:
		poise = max_poise
		set_state("hit")
		rig.restart("Hit_Chest", 0.04, 0.8)
	elif G.ARMORS[G.S.armor].poise < 30 or state in ["drink", "cast", "idle", "move", "block", "knife"]:
		set_state("hit")
		rig.restart("Hit_Chest", 0.04, 0.9)
	iframes = max(iframes, 0.25)

func ignite(power: float = 1.0):
	if dead or cheat():
		return
	var k: float = clampf(G.armor_res().get("feuer", 1.0), 0.2, 2.0)
	burn_t = max(burn_t, 4.0)
	burn_dps = max_hp * 0.035 * k * power
	if burn_fx == null or not is_instance_valid(burn_fx):
		burn_fx = Fx.burning(self, 1.0)
	G.main.hud.effect(self, "Brennt", Dmg.color_of("feuer"))

func _tick_burn(delta: float):
	if burn_t <= 0.0:
		return
	var before: = int(burn_t * 2.0)
	burn_t -= delta
	if int(max(0.0, burn_t) * 2.0) != before:
		damage_raw(burn_dps * 0.5)
		Fx.burst(G.main.fx_root, global_position + Vector3(0, 1.0, 0), Dmg.color_of("feuer"), 10, 2.0, 0.07, 0.5, true, 2.0)
	if burn_t <= 0.0:
		burn_t = 0.0
		if burn_fx:
			Fx.extinguish(burn_fx)
			burn_fx = null

func damage_raw(v: float):
	if god or cheat() or dead or resting():
		return
	hp -= v
	if hp <= 0:
		die()

func die():
	if dead or cheat():
		return
	dead = true
	hp = 0
	lock = null
	burn_t = 0.0
	if burn_fx:
		Fx.extinguish(burn_fx)
		burn_fx = null
	set_state("dead")
	C.stop_vibration()
	C.rumble(0.5, 0.8, 1.15, true)
	rig.show_flask(false)
	rig.set_trail(false)
	rig.restart("Death01", 0.1, 1.0)
	A.at("roar-2", global_position, -6, 0.6)
	G.main.player_died()

func _find_interact():
	interact_obj = null
	var best = 2.4
	for o in get_tree().get_nodes_in_group("interact"):
		var d = o.global_position.distance_to(global_position)
		if d < best + o.get_meta("reach", 0.0) and o.can_interact():
			best = d
			interact_obj = o
