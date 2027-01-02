class_name Enemy
extends Actor

const BMod = preload("res://scripts/bosses/bmodels.gd")
const DragonRigScript = preload("res://scripts/dragon_rig.gd")

# Eigene Vollmodelle je Gegnerart (assets/models/<name>, tools/blender/<name>.py).
# Fehlt das Modell noch, gilt die alte Ruestung aus den Daten.
const VOLLMODELLE: = {
	"archer": "archer", "spear": "spear", "assassin": "assassin", "cultist": "cultist", "knight": "knight", "brute": "brute",
	"gargoyle": "gargoyle", "ghoul": "ghoul", "penitent": "penitent", "wraith": "wraith", "priest": "priest", "reaper": "reaper",
	"burned": "burned", "jaeger": "jaeger", "moench": "moench", "moosling": "moosling", "aschling": "aschling", "sturmling": "sturmling",
	"wolkenritter": "wolkenritter", "henker": "henker", "knochenritter": "knochenritter", "aschekoloss": "aschekoloss", "frostwaechter": "frostwaechter",
	"glocke": "glocke", "mutter": "mutter", "frost": "frost", "koenig": "koenig", "klinge": "klinge", "geist": "geist",
	"zwillinge": "zwillinge", "wendel": "wendel",
}


var type: = ""
var d: Dictionary
var home: = Vector3.ZERO
var home_yaw: = 0.0
var aggro: = false
var cd: = 0.0
var strafe_dir: = 1.0
var strafe_t: = 0.0
var think: = 0.0
var nav: NavigationAgent3D
var repath: = 0.0
var last_hurt: = 99.0
var shown_dmg: = 0.0
var player: Player
var leash: = 26.0
var chain = null
var uid: = ""
var shot_done: = false
var leap_from: = Vector3.ZERO
var leap_to: = Vector3.ZERO
var scl: = 1.0
var guard_t: = 0.0
var sleeping: = false
var flame: Node3D = null
var fuse_light: OmniLight3D = null
# Drehgeschwindigkeit in rad/s (0 = Standard); grosse Gegner drehen langsamer
var turn: = 0.0

const FUSE_T: = 1.3
const RUHE_ABSTAND: = 6.0    # näher am Spieler wird ein ruhender Gegner wieder voll berechnet
const TELL_T: = 0.32
var told: = false
var red_fx: Node3D = null
# Trefferfeedback: kurzes Zurueckzucken, Funken und Blut
var flinch_until: = 0
var hit_tilt_tw: Tween = null
# Zustaende durch Elementschaden (Brand, Frost, Ueberladung)
var buildup: = {}
var burn_t: = 0.0
var burn_dps: = 0.0
var burn_fx: Node3D = null
var chill_t: = 0.0
var last_eff: = 1.0
var netp: = false # Koop beim Gast: nur Abbild, der Gastgeber rechnet

static func is_red(a: Dictionary) -> bool:
	return a.get("red", false) or a.get("unblockable", false) or (not a.get("parry", true) and a.get("dmg", 0.0) > 0.0)

func start_attack(a: Dictionary, blend: = 0.12):
	super.start_attack(a, blend)
	told = false
	_end_red()
	if is_red(a):
		_start_red()
		if Net.active:
			Net.sync.tell(self, "red")

# Sichtbare Ankuendigung: weissgoldenes Blitzen kurz vor parierbaren Treffern
func update_attack(delta: float) -> bool:
	var done = super.update_attack(delta)
	var a = atk
	if aphase == 0 and not told and (a.get("dmg", 0.0) > 0.0 or a.get("shoot", "") == "arrow") and not is_red(a):
		var h = a.get("hit", [0.2, 0.3])
		var left = max(0.0, h[0] - at) / max(0.05, a.get("wind", 1.0))
		if a.has("hold"):
			left += max(0.0, a.hold - held)
		if left <= TELL_T:
			told = true
			glint()
			# Feiner Tick zum Parierfenster, nur für den Gegner vor einem
			if global_position.distance_to(player.global_position) < 6.0:
				C.rumble(0.12, 0.0, 0.05)
	elif aphase >= 1:
		_end_red()
	return done

func tip_pos() -> Vector3:
	if rig is Rig and rig.weapon and rig.weapon.is_inside_tree():
		return rig.weapon.global_transform * Vector3(0, rig.blade_len * 0.8, 0)
	return global_position + Vector3(0, height * 0.75, 0) + forward() * (radius + 0.3)

func glint():
	if Net.active:
		Net.sync.tell(self, "glint")
	var quiet: int = Net.scope
	Net.scope = 0
	_glint()
	Net.scope = quiet

func _glint():
	var pos = tip_pos()
	var root = Node3D.new()
	G.main.fx_root.add_child(root)
	root.global_position = pos
	var m = Fx.flat(Color(1.0, 0.93, 0.7, 1.0))
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Lib.tex("soft.png")
	m.no_depth_test = true
	for s in [Vector2(1.5, 0.11), Vector2(0.11, 1.5), Vector2(0.55, 0.55)]:
		var mi = MeshInstance3D.new()
		var q = QuadMesh.new()
		q.size = s * clamp(height / 2.0, 0.8, 1.8)
		q.material = m
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.9, 0.6)
	l.light_energy = 4.0
	l.omni_range = 4.0
	root.add_child(l)
	var tw = root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE * 0.2, TELL_T).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)
	A.at("impactMetal_light_000", pos, 3, 2.0, 0.02)

func _start_red():
	red_fx = Node3D.new()
	add_child(red_fx)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.03, 0.0)
	l.light_energy = 7.0
	l.omni_range = 3.0 + height
	l.position = Vector3(0, height * 0.6, 0)
	red_fx.add_child(l)
	var p = Fx.particles(Color(1.0, 0.05, 0.02, 0.9), 60, 0.13, 0.65, true, "spark.png")
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius + 0.35
	p.gravity = Vector3(0, 2.0, 0)
	p.position.y = height * 0.55
	red_fx.add_child(p)
	# Warnring am Boden
	var ring = Fx.rune_ring(red_fx, global_position, radius + 0.9, Color(1.0, 0.08, 0.03, 0.85), 0.07)
	ring.position.y = 0.07
	var pr = Fx.ring_plane(red_fx, Fx.ring_mat(Color(1.0, 0.08, 0.03, 0.8), 1, 2.6, 0.92, 0.04), global_position, 1.0)
	pr.scale = Vector3(radius + 1.0, 1.0, radius + 1.0)
	pr.position.y = 0.08
	A.at("impactBell_heavy_000", global_position, -2, 2.2, 0.01)

func _end_red():
	if red_fx:
		red_fx.queue_free()
		red_fx = null

func init_type(t: String):
	type = t
	d = EnemyData.get_type(t)

func _ready():
	add_to_group("enemy")
	target_group = "player"
	player = G.main.player
	scl = d.get("scale", 1.0)
	turn = float(d.get("turn", 0.0))
	setup_body(d.get("radius", 0.42), d.get("height", 1.8), 4)
	_build_visual()
	max_hp = d.hp
	hp = max_hp
	max_poise = d.poise
	poise = max_poise
	nav = NavigationAgent3D.new()
	nav.path_desired_distance = 0.7
	nav.target_desired_distance = 0.8
	nav.radius = radius
	nav.path_max_distance = 3.0
	add_child(nav)
	home = global_position
	home_yaw = yaw
	rig.rotation.y = yaw
	rig.play(d.idle, 0.0)
	think = randf() * 0.3
	if d.has("lurk"):
		_lie_down()
		rig.ap.seek(rig.length("Death01"), true)
	if Net.active:
		Net.sync.register(self)
		netp = Net.is_client()

func _build_visual():
	if d.get("dragon", false):
		rig = DragonRigScript.new()
		add_child(rig)
		rig.scale = Vector3.ONE * scl
		rig.set_model_offset(d.get("model_offset", Vector3(0, 0, 11)))
		return
	if d.get("dog", false):
		rig = DogRig.new()
		add_child(rig)
		if d.get("fire", false):
			var black = Lib.emat("dog_char", Color(0.16, 0.03, 0.01), 0.8)
			for mi in rig.pieces:
				mi.material_overlay = Fx.flat(Color(0.9, 0.25, 0.03, 0.22))
				mi.material_override = black
			flame = Node3D.new()
			rig.body.add_child(flame)
			Fx.fire(flame, Vector3(0, 0.22, 0.15), 0.9, Color(1.0, 0.4, 0.05))
			Fx.fire(flame, Vector3(0, 0.2, -0.3), 0.7, Color(1.0, 0.25, 0.03), false)
		if d.has("antlers"):
			var an = BMod.mesh("stag_antlers")
			an.position = Vector3(0, 0.08, 0.02)
			an.scale = Vector3.ONE * 0.8
			rig.head.add_child(an)
			an.rotation.y = PI
			rig.scale = Vector3.ONE * scl
		return
	rig = Rig.new(d.get("female", false))
	add_child(rig)
	rig.scale = Vector3.ONE * scl
	var mname: String = String(d.get("model", VOLLMODELLE.get(type, "")))
	var voll: bool = Lib.ist_modell(mname)
	rig.outfit([mname] if voll else d.outfit, {} if voll else d.get("override", {}), Lib.named(d.get("body", "leather_dark")))
	rig.set_weapon(d.get("weapon", ""), d.get("weapon_override", {}), d.get("weapon_scale", 1.0))
	rig.set_shield(d.get("shield", ""))
	for x in d.get("bm", []):
		BMod.attach(rig, x[0], x[1], x[2], x[3])
	if d.has("weapon2"):
		var w = Node3D.new()
		rig.hand_l.add_child(w)
		w.add_child(Lib.prop(d.weapon2, d.get("weapon_override", {})))
		w.transform = Transform3D(Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)), Vector3(0.025, 0.085, 0.0))
	if d.get("bow", false):
		var b = Node3D.new()
		rig.hand_l.add_child(b)
		b.add_child(Lib.prop("w_bow"))
		b.transform = Transform3D(Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)), Vector3(0.03, 0.08, 0.0))
	if d.get("ghost", false):
		var g = Fx.flat(Color(0.35, 0.65, 0.85, 0.22))
		for mi in rig.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = g
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glow(Color(0.45, 0.75, 1.0), 1.2, 3.5, 1.3)
	if d.get("cracks", false):
		var m = _crack_mat()
		if voll and not rig.pieces.is_empty():
			rig.pieces[0].material_override = m
			flame = _glow(Color(1.0, 0.4, 0.08), 1.5, 4.0, 1.1)
		else:
			rig.body.material_override = m
			for p in rig.pieces:
				if p.name == "chest_ribs":
					p.material_overlay = Fx.flat(Color(1.0, 0.3, 0.02, 0.25))
			flame = _glow(Color(1.0, 0.4, 0.08), 1.5, 4.0, 1.1)

func _glow(col: Color, energy: float, rng: float, y: float) -> OmniLight3D:
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.position.y = y
	add_child(l)
	return l

static func _crack_mat() -> StandardMaterial3D:
	if Lib.mats.has("ember_cracks"):
		return Lib.mats["ember_cracks"]
	var n = FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.frequency = 0.05
	var g = Gradient.new()
	g.set_color(0, Color(1.0, 0.5, 0.08))
	g.set_color(1, Color(0, 0, 0))
	g.set_offset(1, 0.14)
	var t = NoiseTexture2D.new()
	t.noise = n
	t.color_ramp = g
	t.seamless = true
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.035, 0.03)
	m.emission_enabled = true
	m.emission_texture = t
	m.emission_energy_multiplier = 3.0
	m.emission = Color(0, 0, 0)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 1.6
	Lib.mats["ember_cracks"] = m
	return m

func _lie_down():
	set_state("lurk")
	collision_layer = 0
	rig.restart("Death01", 0.2, 1.0)

func rise():
	aggro = true
	collision_layer = 4
	set_state("rise")
	rig.restart("Death01", 0.0, -0.75)
	rig.ap.seek(rig.length("Death01"), true)
	A.at(A.rnd1("aggro", 3), global_position, 0, 0.7)
	Fx.burst(G.main.fx_root, global_position + Vector3(0, 0.3, 0), Color(0.35, 0.3, 0.25, 0.8), 25, 2.5, 0.15, 0.8, false, -4.0)

func _ally_alert():
	if state != "lurk":
		alert()

func current_target():
	return player if aggro else null

func can_backstab() -> bool:
	return not d.get("dog", false) and not is_in_group("boss") and state in ["idle", "chase", "strafe", "guard", "attack"]

func alert():
	if dead or aggro or (player and player.resting()):
		return
	aggro = true
	sleeping = false
	if state == "lurk":
		rise()
		return
	if d.get("dog", false):
		A.at(A.rnd1("dog", 3), global_position, 2)
	elif not is_in_group("boss"):
		A.at(A.rnd1("aggro", 3), global_position, -2)
	cd = 0.3 + randf() * 0.5
	set_state("chase")
	for e in get_tree().get_nodes_in_group("enemy"):
		if e != self and not e.is_in_group("boss") and e.global_position.distance_to(global_position) < 6.0 and abs(e.global_position.y - global_position.y) < 2.0:
			e.call_deferred("_ally_alert")

func sees_player() -> bool:
	var to = player.global_position - global_position
	var dist = to.length()
	if dist > d.sight or abs(to.y) > 7.0 or player.dead or player.resting():
		return false
	if dist > 4.5 and forward().angle_to(Vector3(to.x, 0, to.z).normalized()) > deg_to_rad(75):
		return false
	var q = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, height * 0.85, 0), player.global_position + Vector3(0, 1.4, 0), 1)
	return not get_world_3d().direct_space_state.intersect_ray(q)

func _physics_process(delta):
	if player == null:
		return
	if netp:
		Net.sync.puppet_tick(self, delta)
		return
	if not Net.active:
		_simulate(delta)
		return
	Net.sync.retarget(self)
	Net.scope += 1
	_simulate(delta)
	Net.scope -= 1

func _simulate(delta):
	st += delta
	last_hurt += delta
	cd -= delta
	move_vel = Vector3.ZERO
	tick_poise(delta)
	var to = player.global_position - global_position
	var dist = Vector2(to.x, to.z).length()

	if not aggro and state in ["idle", "lurk"] and to.length() > 45.0:
		return
	if dead:
		if st < 2.5:
			physics_move(delta)
		elif st > 90.0 and not is_in_group("boss"): # Leichen bleiben lange liegen; Bosse blendet die Todesszene aus
			visible = false
			set_physics_process(false)
		return
	if player.dead and aggro and state != "attack":
		aggro = false
		set_state("return")
	# Kurzes Zurueckzucken nach einem Treffer unterbricht nur Bewegung, keinen Angriff (echte Uhrzeit)
	if flinch_until > 0 and state in ["chase", "strafe", "idle", "guard", "return"]:
		if Time.get_ticks_msec() < flinch_until:
			move_vel = Vector3.ZERO
			physics_move(delta)
			return
		flinch_until = 0
	_tick_status(delta)
	if dead:
		return
	_brain(delta, to, dist)
	if chill_t > 0.0 and state != "attack":
		move_vel *= 0.65
	if red_fx and state != "attack":
		_end_red()
	if state != "attack" and rig.position.y != 0.0:
		rig.position.y = 0.0
	if d.has("float") and state != "attack":
		rig.position.y = d.float * (1.0 + 0.5 * sin(Time.get_ticks_msec() * 0.003))
	if _ruht(dist):
		rig.rotation.y = lerp_angle(rig.rotation.y, yaw, min(1.0, delta * 18.0))
	else:
		physics_move(delta)
	if air_t > 1.5:
		settle()
	if global_position.y < G.main.world.kill_y:
		hp = 0
		die()

# Wer unbehelligt auf seinem Posten steht, muss nicht in jedem Takt neu gegen den Boden geprüft werden.
# Jeder zwölfte Takt genügt, damit er mitfällt, falls unter ihm etwas verschwindet.
func _ruht(dist: float) -> bool:
	if aggro or dist < RUHE_ABSTAND or not (state in ["idle", "lurk"]) or not is_on_floor():
		return false
	if lift > 0.0 or move_vel != Vector3.ZERO or push != Vector3.ZERO:
		return false
	return (Engine.get_physics_frames() + get_instance_id()) % 12 != 0

func _brain(delta, to: Vector3, dist: float):
	match state:
		"lurk":
			think -= delta
			if think <= 0:
				think = 0.15
				if to.length() < d.lurk and not player.dead and not player.resting():
					alert()
		"rise":
			face_dir(to, 2.0, delta)
			if st > rig.length("Death01") / 0.75:
				set_state("chase")
				cd = 0.2
		"fuse":
			face_dir(to, 1.5, delta)
			if fuse_light:
				fuse_light.light_energy = 1.0 + st / FUSE_T * 8.0
			if st >= FUSE_T:
				_explode()
		"idle":
			if d.has("lurk"):
				_lie_down()
				return
			rig.play(d.idle, 0.25)
			think -= delta
			if think <= 0:
				think = 0.2
				if sees_player() or (to.length() < 2.5 and player.sprinting):
					alert()
		"chase":
			_chase(delta, to, dist)
		"strafe":
			_strafe(delta, to, dist)
		"guard":
			face_dir(to, 3.5, delta)
			move_vel = - forward() * 0.5
			rig.play("Idle_Shield", 0.12)
			if st > guard_t:
				set_state("chase")
				cd = min(cd, 0.15)
		"evade":
			move_vel = - forward() * 5.5 * max(0.0, 1.0 - st / 0.5)
			face_dir(to, 6.0, delta)
			if st > 0.55:
				set_state("chase")
				cd = randf() * 0.3
		"attack":
			_do_attack(delta)
		"hit":
			if st > 0.45:
				set_state("chase")
				cd = min(cd, 0.35)
		"parried":
			if st > (2.6 if is_in_group("boss") else 2.2):
				poise = max_poise
				set_state("chase")
				cd = 0.4
		"crit":
			if st > 1.2:
				poise = max_poise
				set_state("chase")
				cd = 0.6
		"return":
			var back = home - global_position
			if Vector2(back.x, back.z).length() < 0.8:
				set_state("idle")
				hp = max_hp
				yaw = home_yaw
			else:
				_walk_to(home, d.walk, delta)
				rig.play(d.walk_an, 0.2, 1.0)
				if not player.dead and to.length() < 8.0 and sees_player():
					aggro = false
					alert()

func _walk_to(target: Vector3, speed: float, delta: float):
	repath -= delta
	if repath <= 0:
		repath = 0.35
		nav.target_position = target
	var next = nav.get_next_path_position()
	var dir = next - global_position
	dir.y = 0
	var direct = target - global_position
	if dir.length() < 0.15 or nav.is_navigation_finished():
		dir = direct
		dir.y = 0
		if abs(direct.y) > 1.5:
			return
	dir = dir.normalized()
	move_vel = dir * speed
	face_dir(dir, turn if turn > 0.0 else 8.0, delta)

func _chase(delta, to: Vector3, dist: float):
	if global_position.distance_to(home) > leash and not is_in_group("boss"):
		aggro = false
		set_state("return")
		return
	if to.length() > 40.0:
		aggro = false
		set_state("return")
		return
	var ranged = d.get("ranged", false)
	if d.has("explode"):
		if dist < 2.3 and abs(to.y) < 1.5 and not player.dead:
			_start_fuse()
		else:
			_walk_to(player.global_position, d.run if dist < 11.0 else d.walk, delta)
			rig.play(d.run_an if dist < 11.0 else d.walk_an, 0.2, 1.0)
		return
	# Ortsfester Gegner (Drache): bleibt stehen, dreht sich sanft zum Spieler und schlaegt zu
	if d.get("walk", 0.0) <= 0.0 and d.get("run", 0.0) <= 0.0:
		face_dir(to, turn if turn > 0.0 else 3.0, delta)
		rig.play(d.idle, 0.2)
		if cd <= 0:
			_choose_attack(dist, to)
		return
	if cd <= 0:
		if _choose_attack(dist, to):
			return
	var pref = 9.0 if ranged else max(1.4, radius + 1.0)
	if ranged and dist < 4.5 and cd > 0.3:
		face_dir(to, turn if turn > 0.0 else 6.0, delta)
		move_vel = - forward() * d.walk * 1.4
		rig.play("Jog_Bwd" if not d.get("dog", false) else d.walk_an, 0.2, 0.7)
		return
	if dist > pref or abs(to.y) > 1.5:
		var run = dist > 5.0
		_walk_to(player.global_position, d.run if run else d.walk, delta)
		rig.play(d.run_an if run else d.walk_an, 0.2, 1.0)
		if dist < 6.0 and cd > 0.5 and randf() < delta * 0.9:
			_begin_strafe()
	else:
		if cd > 0.25:
			_begin_strafe()
		else:
			face_dir(to, turn if turn > 0.0 else 7.0, delta)
			rig.play(d.idle, 0.2)

func _begin_strafe():
	set_state("strafe")
	strafe_dir = 1.0 if randf() < 0.5 else -1.0
	strafe_t = randf_range(0.6, 1.6)

func _strafe(delta, to: Vector3, dist: float):
	face_dir(to, turn if turn > 0.0 else 7.0, delta)
	var right = forward().cross(Vector3.UP)
	if d.walk > 0.0:
		move_vel = right * strafe_dir * d.walk * 0.8 + forward() * (0.6 if dist > 3.2 else (-0.5 if dist < 1.8 else 0.0))
	else:
		move_vel = Vector3.ZERO
	rig.play(d.walk_an if d.get("dog", false) else ("Walk_R" if strafe_dir > 0 else "Walk_L"), 0.2, 1.0)
	if get_slide_collision_count() > 1:
		strafe_dir *= -1.0
	if cd <= 0 and (st > 0.3):
		if _choose_attack(dist, to):
			return
	if st > strafe_t or dist > 8.0:
		set_state("chase")

func attack_pool() -> Array:
	return d.attacks

func _choose_attack(dist: float, to: Vector3) -> bool:
	if player.dead or abs(to.y) > 2.2 and not d.get("ranged", false):
		return false
	var pool = []
	var total = 0.0
	for a in attack_pool():
		var r = a.get("range", [0.0, 2.5])
		if a.has("heal") and _hurt_allies().is_empty():
			continue
		if dist >= r[0] and dist <= r[1] + (player.radius if r[1] < 4 else 0.0) and a.get("ready", 0.0) <= Time.get_ticks_msec():
			pool.append(a)
			total += a.get("w", 1.0)
	if pool.is_empty():
		return false
	var x = randf() * total
	for a in pool:
		x -= a.get("w", 1.0)
		if x <= 0:
			do_attack(a)
			return true
	do_attack(pool[0])
	return true

func do_attack(a: Dictionary):
	_attack_face()
	if a.has("cooldown"):
		a["ready"] = Time.get_ticks_msec() + a.cooldown * 1000.0
	shot_done = false
	chain = null
	if a.has("next") and randf() < a.get("nextp", 0.5):
		chain = a.next
	if a.has("say"):
		G.main.hud.subtitle(a.say, 2.0)
	if a.has("tp"):
		if _tp_vorlauf(a):
			return # der Angriff beginnt erst nach der Ankuendigung
		_teleport(a.tp)
	if a.has("leap"):
		leap_from = global_position
		var to = player.global_position - global_position
		to.y = 0
		leap_to = global_position + to.normalized() * max(0.0, to.length() - 1.4)
	if a.has("heal"):
		var h0: float = a.hit[0]
		Fx.strike(G.main.fx_root, global_position, 1.8, h0 / a.wind + a.get("hold", 0.0), 0.0, self, "heal")
		A.at("bell-2", global_position, -6, 1.6)
	start_attack(a)

# Blick zum Spieler beim Angriffsbeginn (der Drache dreht sich sanft statt zu schnappen)
func _attack_face():
	face_now(player.global_position - global_position)

# Manche Bosse kuendigen ihren Schritt an, bevor sie erscheinen (Boss ueberschreibt das)
func _tp_vorlauf(_a: Dictionary) -> bool:
	return false

func _do_attack(delta):
	var a = atk
	var done = update_attack(delta)
	var h = a.get("hit", [0.2, 0.3])
	if a.has("leap"):
		var f = clamp(at / h[0], 0.0, 1.0) if aphase == 0 else 1.0
		if aphase == 0:
			if f < 0.55:
				var to = player.global_position - leap_from
				to.y = 0
				leap_to = leap_from + to.normalized() * clamp(to.length() - 1.4, 0.0, 16.0)
			var goal = leap_from.lerp(leap_to, f)
			var diff = goal - global_position
			diff.y = 0
			move_vel = diff / max(delta, 0.001)
			move_vel = move_vel.limit_length(30.0)
			rig.position.y = sin(f * PI) * a.leap
		else:
			rig.position.y = 0.0
	if chain != null and aphase >= 2 and at > h[1] + a.get("chain_delay", 0.04):
		var n = chain
		var to2 = player.global_position - global_position
		if to2.length() < n.get("reach", 2.0) + radius + 3.0 and not player.dead:
			chain = null
			shot_done = false
			if n.has("next") and randf() < n.get("nextp", 0.5):
				chain = n.next
			if n.has("tp"):
				if _tp_vorlauf(n):
					return
				_teleport(n.tp)
			start_attack(n, 0.14)
			return
		chain = null
	if done:
		rig.set_trail(false)
		rig.position.y = 0.0
		set_state("chase")
		cd = randf_range(0.35, 1.3) * d.get("aggr", 1.0)

func _teleport(kind: String):
	_tp_sprung(_tp_ziel(kind))

func _tp_ziel(kind: String) -> Vector3:
	var p = player.global_position
	var target = p - player.forward() * 2.2
	if kind == "side":
		target = p + player.forward().cross(Vector3.UP) * (3.0 if randf() < 0.5 else -3.0)
	elif kind == "far":
		var a = randf() * TAU
		target = p + Vector3(cos(a), 0, sin(a)) * 9.0
	if is_in_group("boss") and G.main.world.arena_radius > 0.0:
		var c = G.main.world.arena_center
		var off = target - c
		off.y = 0
		target = c + off.limit_length(G.main.world.arena_radius - 1.0)
	target.y = global_position.y
	return target

func _tp_sprung(target: Vector3):
	var p = player.global_position
	if not is_in_group("boss"):
		var space = get_world_3d().direct_space_state
		var up = Vector3(0, 1.2, 0)
		var wall = space.intersect_ray(PhysicsRayQueryParameters3D.create(p + up, target + up, 1))
		var floor_hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(target + up, target - Vector3(0, 2.0, 0), 1))
		if wall or floor_hit.is_empty():
			return
		target.y = floor_hit.position.y
	Fx.burst(G.main.fx_root, global_position + Vector3(0, 1.2, 0), Color(0.5, 0.8, 1.0), 45, 3.5, 0.12, 0.6, true, 0.0)
	global_position = target
	face_now(p - target)
	Fx.burst(G.main.fx_root, target + Vector3(0, 1.2, 0), Color(0.5, 0.8, 1.0), 45, 3.5, 0.12, 0.6, true, 0.0)
	A.at("ice-2", target, 0, 1.4)

func on_attack_fx(a: Dictionary):
	if a.has("shoot"):
		shoot(a)
	if a.has("heal"):
		for e in _hurt_allies():
			e.hp = min(e.max_hp, e.hp + e.max_hp * a.heal)
			Fx.burst(G.main.fx_root, e.global_position + Vector3(0, e.height * 0.6, 0), Color(0.6, 1.0, 0.45), 35, 2.0, 0.1, 1.0, true, 2.0)
		A.at("magic-4", global_position, 0, 1.3)
	if a.has("shock"):
		Fx.shockwave(G.main.fx_root, Vector3(global_position.x, global_position.y, global_position.z) + forward() * min(2.0, radius + 1.0), a.shock[0], a.shock[1], self, a.get("shock_col", Color(1.0, 0.6, 0.25)))
		A.at("impactMining_000", global_position, 5, 0.6)
		Fx.burst(G.main.fx_root, global_position + forward() * 1.6, Color(0.45, 0.4, 0.34, 0.8), 40, 7.0, 0.2, 0.8, false, -9.0)
		if G.main.player.global_position.distance_to(global_position) < 12:
			G.main.cam_rig.shake(0.35)

func _hurt_allies() -> Array:
	return get_tree().get_nodes_in_group("enemy").filter( func(e): return e != self and not e.dead and not e.is_in_group("boss") and e.hp < e.max_hp * 0.95 and e.global_position.distance_to(global_position) < 11.0)

func _start_fuse():
	set_state("fuse")
	rig.restart("Spell_Double_Enter", 0.15, 0.3)
	Fx.strike(G.main.fx_root, global_position, d.explode[0], FUSE_T, 0.0, self, "fire")
	fuse_light = _glow(Color(1.0, 0.45, 0.05), 1.0, 7.0, 1.2)
	A.at("roar-3", global_position, 2, 1.4)

func _explode():
	var pos = global_position + Vector3(0, 1.0, 0)
	Fx.burst(G.main.fx_root, pos, Color(1.0, 0.45, 0.05), 140, 10.0, 0.18, 0.8)
	A.at("impactMining_000", global_position, 6, 0.6)
	var off = player.global_position - global_position
	var i = player.get("iframes")
	if not player.dead and (i == null or i <= 0) and Vector2(off.x, off.z).length() < d.explode[0] + player.radius * 0.5 and abs(off.y) < 2.5:
		player.receive_hit(self, d.explode[1], 70.0, false, {"unblockable": true})
	if Net.active:
		for other in Net.players():
			var o2: Vector3 = other.global_position - global_position
			if other != player and not other.dead and other.iframes <= 0 and Vector2(o2.x, o2.z).length() < d.explode[0] + other.radius * 0.5 and abs(o2.y) < 2.5:
				other.receive_hit(self, d.explode[1], 70.0, false, {"unblockable": true})
	d.runes = 0
	rig.visible = false
	die()

func shoot(a: Dictionary):
	var from = global_position + Vector3(0, height * 0.75, 0) + forward() * (radius + 0.4)
	var aim_at = player.global_position + Vector3(0, 1.1, 0)
	var dir = (aim_at - from).normalized()
	match a.shoot:
		"arrow":
			var lead = aim_at + player.velocity * from.distance_to(aim_at) / 32.0 * 0.7
			Fx.projectile(G.main.fx_root, from, (lead - from).normalized() * 32.0, {"dmg": a.pdmg, "poise": 18.0, "owner": self, "mesh": "arrow"})
		"fireball":
			Fx.projectile(G.main.fx_root, from, dir * 12.0, {"dmg": a.pdmg, "poise": 30.0, "owner": self, "color": Color(1.0, 0.35, 0.05), "size": 0.35, "explode": 2.0, "home": player, "homing": 1.6, "el": "feuer", "elp": 1.0})
		"pillar":
			for i in 3:
				var off = player.velocity * (0.3 * i) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (0.0 if i == 0 else 2.0)
				Fx.strike(G.main.fx_root, player.global_position + off, 2.0, 0.9 + i * 0.3, a.pdmg, self, "fire")
		"breath":
			for i in 9:
				var spread = dir.rotated(Vector3.UP, randf_range(-0.28, 0.28))
				Fx.projectile(G.main.fx_root, from, spread * randf_range(6.0, 10.0), {"dmg": a.pdmg * 0.55, "poise": 8.0, "owner": self, "color": Color(1.0, 0.4, 0.05), "size": 0.3})


func hold_for_critical():
	if netp:
		Net.sync.action(self, "hold")
	set_state("crit")
	rig.set_trail(false)


func deflected():
	if dead or state in ["parried", "crit", "broken"]:
		return
	if netp:
		Net.sync.action(self, "deflect")
		return
	var k: = 0.55
	if is_in_group("boss"):
		k = {"glocke": 0.15, "mutter": 0.14, "frost": 0.13, "prinz": 0.12, "koenig": 0.11, "klinge": 0.13, "geist": 0.1, "zwillinge": 0.12, "wendel": 0.17}.get(get("id"), 0.14)
	elif d.get("miniboss", false):
		k = 0.2
	elif d.get("parry_resist", 0) > 0 or max_poise >= 90:
		k = 0.36
	poise -= max_poise * k
	poise_timer = 4.0
	if poise <= 0:
		break_posture()

func break_posture():
	poise = 0.0
	chain = null
	rig.set_trail(false)
	rig.position.y = 0.0
	set_state("parried")
	rig.restart(d.get("hit_an", "Idle_Shield_Break"), 0.05, 0.45)
	A.at("impactBell_heavy_000", global_position, 3, 1.4)
	A.at("impactGlass_heavy_000", global_position, -4, 0.8)
	Fx.burst(G.main.fx_root, global_position + Vector3(0, height * 0.6, 0), Color(1.0, 0.2, 0.05), 50, 5.0, 0.07, 0.6)
	G.main.hud.subtitle("Haltung gebrochen!", 1.2)
	C.rumble(0.5, 0.7, 0.25, true)
	HitFx.screenshake(0.6, -forward())


func tick_poise(delta: float):
	if state in ["parried", "crit"]:
		return
	if poise_timer > 0:
		poise_timer -= delta
	else:
		poise = min(max_poise, poise + max_poise * 0.2 * delta)

func receive_critical(from, dmg: float):
	if netp:
		Net.sync.critical(self, dmg)
		HitFx.impact_sparks(G.main.fx_root, global_position + Vector3(0, height * 0.6, 0), Vector3.UP, Color(1.0, 0.4, 0.05), 40, 9.0, true)
		return
	dmg /= Net.toughness()
	_apply_damage(dmg, from)
	if not dead:
		set_state("crit")
		rig.restart(d.get("hit_an", "Hit_Knockback"), 0.05, 0.6)
	var hit_dir = Vector3.ZERO
	if from and is_instance_valid(from):
		hit_dir = global_position - from.global_position
		hit_dir.y = 0
		if hit_dir.length() > 0.05:
			hit_dir = hit_dir.normalized()
		else:
			hit_dir = - forward()
	HitFx.screenshake(0.7, hit_dir)
	HitFx.impact_sparks(G.main.fx_root, global_position + Vector3(0, height * 0.6, 0), hit_dir, Color(1.0, 0.4, 0.05), 40, 9.0, true)
	# Auch der toedliche Krit bekommt den Abschluss-Effekt
	if dead:
		HitFx.finisher(G.main.fx_root, global_position + Vector3(0, height * 0.6, 0), hit_dir, Color(1.0, 0.5, 0.15))

func receive_hit(from, dmg: float, poise_dmg: float, _parryable: bool, info: = {}):
	if dead:
		return
	if netp:
		_puppet_hit(from, dmg, poise_dmg, info)
		return
	var own: bool = Net.active and G.main.player != null and from == G.main.player
	if own:
		Net.scope += 1
	_take_hit(from, dmg, poise_dmg, info)
	if own:
		Net.scope -= 1

# Koop beim Gast: Treffer sofort zeigen, den Schaden rechnet der Gastgeber
func _puppet_hit(from, dmg: float, poise_dmg: float, info: Dictionary):
	Net.sync.hit(self, dmg, poise_dmg, info)
	var quiet: int = Net.scope
	Net.scope = 0
	last_eff = Dmg.factor(info, res_table())
	_hit_react(from, dmg * last_eff, poise_dmg, info, false)
	_impact_sound(false)
	Net.scope = quiet

func _take_hit(from, dmg: float, poise_dmg: float, info: Dictionary):
	if not aggro or state == "lurk":
		alert()
		if state == "lurk":
			rise()
	dmg = _typed(dmg, info)
	if last_eff >= 1.12:
		G.main.hud.effect(self, "Schwäche!", Color(1.0, 0.8, 0.35))
	elif last_eff <= 0.8:
		G.main.hud.effect(self, "Widerstand", Color(0.62, 0.65, 0.7))
	if state == "fuse":
		_apply_damage(dmg, from)
		# Auch der toedliche Treffer bekommt die volle Trefferwirkung
		_hit_react(from, dmg, poise_dmg, info, dead)
		_impact_sound(dead)
		return
	var front = from != null and is_instance_valid(from) and forward().dot((from.global_position - global_position).normalized()) > 0.2
	if state == "guard" and front:
		var heavy = poise_dmg >= 38.0 or info.get("kind", "") == "heavy"
		A.at("impactMetal_heavy_001", global_position, 2, 1.0)
		if from == G.main.player:
			C.rumble(0.22, 0.12, 0.08)
		Fx.burst(G.main.fx_root, global_position + Vector3(0, 1.3, 0) + forward() * 0.6, Color(1.0, 0.8, 0.45), 18, 5.0, 0.04, 0.3)
		if heavy:
			poise = max_poise
			poise = 0.0
			set_state("parried")
			rig.restart("Idle_Shield_Break", 0.05, 0.45)
			G.main.hud.subtitle("Deckung gebrochen!", 1.0)
		else:
			_apply_damage(dmg * (1.0 - d.block), from)
			if not dead and randf() < 0.45:
				cd = 0.0
				set_state("chase")
		return

	if front and state in ["chase", "strafe"] and info.get("kind", "") == "light":
		if d.get("block", 0.0) > 0 and randf() < 0.3:
			_apply_damage(dmg * 0.5, from)
			if not dead:
				set_state("guard")
				guard_t = randf_range(0.8, 1.5)
			return
	_apply_damage(dmg, from)
	var killed = dead
	# Auch der toedliche Treffer bekommt die volle Trefferwirkung
	_hit_react(from, dmg, poise_dmg, info, killed)
	_impact_sound(killed)
	if killed:
		return
	if state in ["parried", "crit"]:
		return
	poise -= poise_dmg * (1.25 if last_eff > 1.12 else (0.8 if last_eff < 0.8 else 1.0))
	poise_timer = 4.0
	if poise <= 0:
		if is_in_group("boss") or max_poise >= 90:
			break_posture()
		else:
			poise = max_poise
			chain = null
			rig.set_trail(false)
			set_state("hit")
			rig.restart(d.get("hit_an", "Hit_Chest"), 0.04, 0.75)
			if from and is_instance_valid(from):
				push = (global_position - from.global_position).normalized() * 3.0
	elif state in ["idle", "return"]:
		set_state("chase")
	elif state in ["chase", "strafe"] and d.get("dodge", 0.0) > randf():
		set_state("evade")
		rig.restart("Jog_Bwd", 0.05, 2.0)

# Treffersound: fleischiger Schnitt plus Wucht-Anteil (Stein- und Geistergegner nur Wucht).
# killed = toedlicher Treffer: tieferer, schwererer Abschluss-Sound.
func _impact_sound(killed: bool = false):
	if not d.get("ghost", false) and d.get("body", "") != "stone_dark":
		A.at(A.rnd("impactFlesh", 2), global_position, 1, 0.85 if killed else 1.0, 0.06)
		A.at(A.rnd("impactPunch_medium", 2), global_position, -2, 1.0)
		if killed:
			A.at(A.rnd("impactPunch_heavy", 2), global_position, 2, 0.7, 0.04)
			A.at("impactSoft_heavy_000", global_position, 1, 0.8, 0.04)
	else:
		A.at(A.rnd("impactPunch_medium", 2), global_position, 3)
		if killed:
			A.at(A.rnd("impactPunch_heavy", 2), global_position, 3, 0.7, 0.04)

# Sichtbare Trefferwirkung: gerichtete Funken, Blut, Rueckstoss, Zurueckzucken.
# killed = toedlicher Treffer: volle Wirkung plus Abschluss-Effekt, ohne die Todesanimation zu stoeren.
func _hit_react(from, dmg: float, poise_dmg: float, info: = {}, killed: bool = false):
	if rig == null or (dead and not killed):
		return
	var dir = Vector3.ZERO
	if from and is_instance_valid(from):
		dir = global_position - from.global_position
		dir.y = 0
		if dir.length() > 0.05:
			dir = dir.normalized()
		else:
			dir = - forward()
	var boss: bool = is_in_group("boss")
	var k: float = 0.3 if boss else 1.0
	# Rueckstoss wegschieben (nicht mehr noetig, wenn der Gegner faellt)
	if not killed and dir != Vector3.ZERO:
		push += dir * clampf(2.4 + dmg * 0.045, 2.4, 6.5) * k
	var hit_pos = global_position + Vector3(0, height * 0.62, 0) - dir * radius * 0.8
	var heavy: bool = poise_dmg >= 35.0 or info.get("kind", "") == "heavy" or dmg >= 55.0
	# HitFx-Paket: Funken, Impact-Blitz, Lichtimpuls, gerichteter Kamera-Stoss
	HitFx.hit_package(self, hit_pos, dir, dmg, poise_dmg, from, info)
	# Toedlicher Treffer: eigener Abschluss-Effekt, damit man den letzten Schlag spuert
	if killed:
		var fin_col = Color(1.0, 0.82, 0.5)
		if d.get("body", "") == "stone_dark":
			fin_col = Color(0.78, 0.72, 0.62)
		elif d.get("ghost", false):
			fin_col = Color(0.65, 0.85, 1.0)
		HitFx.finisher(G.main.fx_root, hit_pos, dir, fin_col)
	# Zusaetzlicher Blutschwall in Schlagrichtung (Stein- und Geistergegner bluten nicht)
	if not d.get("ghost", false) and d.get("body", "") != "stone_dark":
		var bdir = dir if dir != Vector3.ZERO else forward()
		if killed:
			Fx.blood_burst(G.main.fx_root, hit_pos, bdir, 50, 1.5)
			Fx.blood_stain(G.main.fx_root, hit_pos, bdir)
		else:
			Fx.blood_burst(G.main.fx_root, hit_pos, bdir, 26 if heavy else 18, 1.15 if heavy else 0.9)
		# Blut klebt an der Figur und an der Waffe des Angreifers
		BloodBody.apply_hit(self, hit_pos, bdir, 1.2 if heavy else 0.8)
		if from != null and is_instance_valid(from):
			BloodBody.apply_weapon(from, 1.0 if heavy else 0.6)
		# Gore: Bei einem Treffer kann zufaellig eine Gliedmasse abgetrennt werden
		load("res://scripts/gore.gd").try_sever(self, hit_pos, bdir, 1.0 if heavy else 0.7, heavy or killed)
	if killed:
		return
	if not boss and rig is Rig and state in ["chase", "strafe", "idle", "return"]:
		flinch_until = Time.get_ticks_msec() + int(clampf(0.17 + dmg * 0.004, 0.17, 0.34) * 1000.0)
		rig.restart(d.get("hit_an", "Hit_Chest"), 0.05, 1.8)
		# Schon die Trefferpose zeigen, damit der Treffer sofort sichtbar wird
		rig.ap.seek(0.09, true)
	# Kurzes Zurueckkippen des Oberkoerpers
	if hit_tilt_tw and hit_tilt_tw.is_valid():
		hit_tilt_tw.kill()
	rig.rotation.x = -0.26 if not boss else -0.1
	hit_tilt_tw = rig.create_tween()
	hit_tilt_tw.tween_property(rig, "rotation:x", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func res_table() -> Dictionary:
	return d.get("res", Dmg.RES.get(type, {}))

# Schadensart gegen Schwaechen und Resistenzen, dazu der Aufbau von Zustaenden
func _typed(dmg: float, info: Dictionary) -> float:
	last_eff = Dmg.factor(info, res_table())
	if chill_t > 0.0:
		dmg *= 1.12
	var el: String = info.get("el", "")
	var share: float = info.get("elp", 0.0)
	if el != "" and share > 0.0:
		var k: float = res_table().get(el, 1.0)
		if k > 0.25:
			buildup[el] = buildup.get(el, 0.0) + dmg * share * k
			if buildup[el] >= 90.0 + max_hp * 0.07:
				buildup[el] = 0.0
				_status(el, k)
	return (dmg * last_eff) / Net.toughness()

func _status(el: String, k: float):
	var at_body: = global_position + Vector3(0, height * 0.6, 0)
	var big: bool = is_in_group("boss") or d.get("miniboss", false)
	Fx.burst(G.main.fx_root, at_body, Dmg.color_of(el), 60, 5.0, 0.09, 0.8, true, 1.0)
	match el:
		"feuer":
			ignite(k)
		"frost":
			chill_t = 6.0
			A.at("ice-1", global_position, 0, 1.2)
			G.main.hud.effect(self, "Unterkühlt", Dmg.color_of(el))
		"blitz":
			A.at("thunder-1", global_position, -4, 1.6)
			G.main.hud.effect(self, "Überladen", Dmg.color_of(el))
			if not state in ["parried", "crit"]:
				poise -= max_poise * (0.18 if big else 0.4)
				poise_timer = 4.0
		"seele":
			player.mp = min(player.max_mp, player.mp + 14.0)
			A.at("magic-1", global_position, -2, 1.5)
			G.main.hud.effect(self, "Seele entrissen", Dmg.color_of(el))

func ignite(power: float = 1.0):
	if dead:
		return
	if netp:
		Net.sync.action(self, "ignite")
		return
	var k: float = clampf(res_table().get("feuer", 1.0), 0.0, 2.0)
	if k <= 0.25:
		return
	var big: bool = is_in_group("boss") or d.get("miniboss", false)
	burn_t = max(burn_t, 4.0)
	burn_dps = max_hp * (0.008 if big else 0.045) * k * power
	if burn_fx == null or not is_instance_valid(burn_fx):
		burn_fx = Fx.burning(self, clampf(height / 1.8, 0.5, 3.0))
	A.at("impactSoft_heavy_000", global_position, 2, 1.1)
	G.main.hud.effect(self, "Brennt", Dmg.color_of("feuer"))

func _tick_status(delta: float):
	chill_t -= delta
	for k in buildup:
		buildup[k] = max(0.0, buildup[k] - delta * (8.0 + max_hp * 0.004))
	if burn_t <= 0.0:
		return
	var before: = int(burn_t * 2.0)
	burn_t -= delta
	if int(max(0.0, burn_t) * 2.0) != before:
		Fx.burst(G.main.fx_root, global_position + Vector3(0, height * 0.6, 0), Dmg.color_of("feuer"), 10, 2.0, 0.07, 0.5, true, 2.0)
		_apply_burn(burn_dps * 0.5)
	if burn_t <= 0.0:
		burn_t = 0.0
		Fx.extinguish(burn_fx)
		burn_fx = null

func _apply_burn(v: float):
	hp -= v
	last_hurt = 0.0
	shown_dmg += v
	if hp <= 0:
		die()

func _apply_damage(dmg: float, from):
	hp -= dmg
	last_hurt = 0.0
	shown_dmg = shown_dmg + dmg if shown_dmg > 0 else dmg
	var dir = Vector3.ZERO
	if from and is_instance_valid(from):
		dir = (from.global_position - global_position).normalized()
	if d.get("body", "") == "stone_dark":
		Fx.burst(G.main.fx_root, global_position + Vector3(0, height * 0.6, 0) + dir * radius, Color(0.5, 0.47, 0.42, 0.9), 18, 4.0, 0.06, 0.5, false, -10.0)
	else:
		Fx.blood(G.main.fx_root, global_position + Vector3(0, height * 0.6, 0) + dir * radius, - dir)
	if hp <= 0:
		die()

func die():
	if dead:
		return
	if Net.active:
		Net.sync.died(self)
	var quiet: int = Net.scope
	Net.scope = 0
	_die_now()
	Net.scope = quiet

# Koop: beim Gast schon tote Gegner wegräumen (späterer Beitritt)
func net_remove():
	dead = true
	hp = 0
	aggro = false
	visible = false
	collision_layer = 0
	set_meta("looted", true)
	set_physics_process(false)

func _die_now():
	dead = true
	hp = 0
	aggro = false
	chain = null
	rig.set_trail(false)
	rig.position.y = 0.0
	set_state("dead")
	burn_t = 0.0
	if burn_fx:
		Fx.extinguish(burn_fx)
		burn_fx = null
	if flame:
		flame.queue_free()
		flame = null
	if fuse_light:
		fuse_light.queue_free()
		fuse_light = null
	push = Vector3.ZERO
	flinch_until = 0
	if hit_tilt_tw and hit_tilt_tw.is_valid():
		hit_tilt_tw.kill()
	rig.rotation.x = 0.0
	rig.restart(d.get("death_an", "Death01" if randf() < 0.5 else "Death02"), 0.08, 1.2)
	if rig is Rig and not is_in_group("boss"):
		rig.locked = true
	collision_layer = 0
	collision_mask = 1
	_end_red()
	if d.has("drop") and not is_in_group("boss"):
		var dr = d.drop
		if G.WEAPONS.has(dr[0]) and not G.S.weapons.has(dr[0]) and randf() < dr[1]:
			G.main.give("weapon", dr[0], dr[2])
	if not is_in_group("boss") or d.has("loot"):
		for it in d.get("loot", []):
			if randf() <= float(it.get("chance", 1.0)):
				G.main.give(String(it.kind), it.get("value", 1), LevelContent.item_label(it))
	if not is_in_group("boss"):
		G.add_runes(d.runes)
		Fx.burst(G.main.fx_root, global_position + Vector3(0, 1.0, 0), Color(1.0, 0.8, 0.35), 24, 1.5, 0.05, 1.4, true, 1.5)
		if not d.get("ghost", false) and d.get("body", "") != "stone_dark":
			Fx.blood_burst(G.main.fx_root, global_position + Vector3(0, height * 0.55, 0), forward() * 0.3, 46, 1.3)
			Fx.blood_stain(G.main.fx_root, global_position, forward(), 1.6)
		A.at(d.get("death_snd", "dog-3" if d.get("dog", false) else A.rnd1("foe_die", 3)), global_position, 0, 0.9)
		A.at("impactSoft_heavy_001", global_position, -3, 0.8)
