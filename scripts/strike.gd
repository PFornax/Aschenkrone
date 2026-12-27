extends Node3D

var r: = 2.0
var delay: = 1.0
var dmg: = 100.0
var owner_actor = null
var kind: = "fire"
var t: = 0.0
var done: = false
var mat: ShaderMaterial
var ring: MeshInstance3D
var falling: Node3D

const COLS: = {"lightning": Color(0.55, 0.7, 1.0), "bell": Color(1.0, 0.65, 0.2), "ice": Color(0.45, 0.8, 1.0), "fire": Color(1.0, 0.35, 0.05), "meteor": Color(1.0, 0.3, 0.05), "hands": Color(0.55, 0.85, 0.65), "mist": Color(0.45, 0.6, 0.35), "heal": Color(0.55, 1.0, 0.4), "slash": Color(1.0, 0.75, 0.7), "star": Color(0.65, 0.6, 1.0), "sun": Color(1.0, 0.75, 0.25)}

func _ready():
	var c: Color = COLS[kind]
	mat = Fx.ring_mat(Color(c.r, c.g, c.b, 0.95), 0, 2.4, 0.88, 0.02)
	ring = Fx.ring_plane(self, mat, global_position, r / 0.88)
	ring.position.y = 0.07
	mat.set_shader_parameter("fill", 0.02)
	if kind == "bell":
		falling = Lib.prop("bell")
		falling.scale = Vector3.ONE * (r / 2.4)
		add_child(falling)
		falling.position.y = 18
	elif kind == "meteor":
		falling = Node3D.new()
		add_child(falling)
		var m = Lib.prop("rock1", {"stone": "ember"})
		m.scale = Vector3.ONE * r * 0.45
		falling.add_child(m)
		Fx.fire(falling, Vector3.ZERO, 2.0, Color(1.0, 0.4, 0.05), true)
		falling.position = Vector3(6, 20, 4)

# Kann dieser Einschlag von b noch treffen?
func droht(b) -> bool:
	return owner_actor == b and dmg > 0.0 and not done and not is_queued_for_deletion()

func _physics_process(delta):
	t += delta
	if not done and dmg <= 0.0 and owner_actor != null and is_instance_valid(owner_actor) and owner_actor.dead:
		queue_free()
		return
	if not done:
		var f = clamp(t / delay, 0.01, 1.0)
		mat.set_shader_parameter("fill", f)
		mat.set_shader_parameter("spin", t * 0.06)
		mat.set_shader_parameter("glow", 2.4 + 2.0 * smoothstep(0.75, 1.0, f))
		if falling:
			var ff = clamp((t - delay + 0.45) / 0.45, 0.0, 1.0)
			var from = Vector3(6, 20, 4) if kind == "meteor" else Vector3(0, 18, 0)
			falling.position = from.lerp(Vector3.ZERO, ff * ff)
		if t >= delay:
			_impact()
	elif t > delay + {"ice": 1.6, "bell": 1.6, "hands": 1.5, "mist": 2.0}.get(kind, 0.35):
		queue_free()

func _impact():
	done = true
	for ch in get_children():
		if ch is MeshInstance3D and ch != falling:
			ch.visible = false
	var c: Color = COLS[kind]
	var par = get_parent()
	Fx.pulse(par, global_position + Vector3(0, 0.09, 0), r * 1.3, Color(c.r, c.g, c.b, 0.9), 0.4, 2.8)
	match kind:
		"slash":
			for i in 3:
				Fx.bolt(par, global_position + Vector3(randf_range(-r, r), randf_range(1.6, 2.6), randf_range(-r, r)), global_position + Vector3(randf_range(-r, r), 0.1, randf_range(-r, r)), Color(1.0, 0.92, 0.9))
			A.at("knifeSlice2", global_position, -4, 1.4)
		"star":
			Fx.bolt(par, global_position + Vector3(0, 16, 0), global_position, Color(0.7, 0.65, 1.0))
			A.at("magic-2", global_position, -5, 1.2)
		"sun":
			var pillar = MeshInstance3D.new()
			var cm = CylinderMesh.new()
			cm.top_radius = r * 0.55
			cm.bottom_radius = r * 0.8
			cm.height = 14.0
			pillar.mesh = cm
			var pm = Fx.flat(Color(1.6, 1.1, 0.4, 0.55), true)
			pm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			pillar.material_override = pm
			pillar.position.y = 7.0
			par.add_child(pillar)
			pillar.global_position = global_position + Vector3(0, 7.0, 0)
			var tw = pillar.create_tween()
			tw.tween_property(pm, "albedo_color:a", 0.0, 0.5)
			tw.tween_callback(pillar.queue_free)
			A.at("impactMining_000", global_position, -2, 1.2)
		"lightning":
			Fx.bolt(par, global_position + Vector3(randf_range(-2, 2), 22, randf_range(-2, 2)), global_position)
			A.at("thunder-1", global_position, 3, 1.3)
		"ice":
			var s = Lib.prop("icespike")
			add_child(s)
			s.scale = Vector3(r * 0.7, 0.05, r * 0.7)
			create_tween().tween_property(s, "scale", Vector3(r * 0.7, r * 0.75, r * 0.7), 0.12)
			A.at("impactGlass_heavy_000", global_position, 2, 0.8)
		"bell":
			A.at("impactBell_heavy_001", global_position, 5, 0.6)
			if falling:
				falling.position = Vector3.ZERO
		"meteor":
			A.at("impactMining_000", global_position, 6, 0.5)
			if falling:
				falling.queue_free()
				falling = null
		"hands":
			_hands()
			A.at("impactSoft_heavy_001", global_position, 2, 1.3)
		"mist":
			var m = Fx.particles(Color(0.4, 0.55, 0.3, 0.45), int(18 * r), 0.5, 1.8, false, "smoke.png")
			m.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			m.emission_sphere_radius = r * 0.8
			m.gravity = Vector3(0, 0.15, 0)
			m.position.y = 0.7
			m.one_shot = true
			m.explosiveness = 0.8
			add_child(m)
			m.emitting = true
			A.at("magic-5", global_position, -4, 0.6)
		"heal":
			A.at("magic-4", global_position, -6, 1.5)
		_:
			A.at("impactSoft_heavy_001", global_position, 2, 0.6)
	Fx.burst(par, global_position + Vector3(0, 0.3, 0), c, 40, 7.0, 0.13, 0.6)
	if kind == "fire" or kind == "meteor":
		Fx.burn_out(Fx.fire(par, global_position + Vector3(0, 0.15, 0), clampf(r * 0.55, 0.7, 1.8), Color(1.0, 0.42, 0.08), true), 3.5)
	if G.main and G.main.cam_rig:
		var d = global_position.distance_to(G.main.player.global_position)
		if d < 10:
			G.main.cam_rig.shake(0.25 * (1.0 - d / 10.0))
	if dmg > 0.0 and owner_actor != null and is_instance_valid(owner_actor):
		for tg in get_tree().get_nodes_in_group(owner_actor.target_group):
			var i = tg.get("iframes")
			if tg.dead or (i != null and i > 0):
				continue
			var d2 = tg.global_position - global_position
			if Vector2(d2.x, d2.z).length() < r + tg.radius * 0.5 and abs(d2.y) < 2.5:
				tg.receive_hit(owner_actor, dmg, 45.0, false, {"unblockable": true, "frost": kind == "ice", "strike": true, "el": Dmg.STRIKES.get(kind, ""), "elp": 1.0, "dt": Dmg.STRIKES.get(kind, "wucht")})


# Skeletthände, die aus dem Boden brechen.
func _hands():
	var bone = Lib.named("bone")
	for i in clampi(int(r * 3.0), 3, 9):
		var h = Node3D.new()
		add_child(h)
		var a = randf() * TAU
		var rr = 0.0 if i == 0 else randf_range(0.3, 0.9) * r
		var at_pos = Vector3(cos(a) * rr, 0, sin(a) * rr)
		h.position = at_pos - Vector3(0, 1.4, 0)
		h.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.3, 0.3))
		h.scale = Vector3.ONE * randf_range(0.9, 1.4)
		_bone(h, bone, Vector3(-0.04, 0.3, 0), 0.03, 0.6, 0.0, 0.0)
		_bone(h, bone, Vector3(0.04, 0.3, 0), 0.025, 0.6, 0.0, 0.0)
		_bone(h, bone, Vector3(0, 0.64, 0), 0.07, 0.12, 0.0, 0.0)
		for f in 4:
			var x = (f - 1.5) * 0.055
			_bone(h, bone, Vector3(x * 1.4, 0.8, 0.02), 0.018, 0.24, -x * 2.0, 0.25)
			_bone(h, bone, Vector3(x * 1.9, 0.96, 0.1), 0.012, 0.18, -x * 2.0, 1.0)
		_bone(h, bone, Vector3(0.12, 0.7, 0.04), 0.016, 0.2, -0.9, 0.5)
		var tw = h.create_tween()
		tw.tween_property(h, "position", at_pos, 0.12).set_delay(randf() * 0.1)
		tw.tween_interval(0.8)
		tw.tween_property(h, "position", at_pos - Vector3(0, 1.5, 0), 0.4)

func _bone(parent: Node3D, mat: Material, pos: Vector3, rad: float, length: float, rz: float, rx: float):
	var mi = MeshInstance3D.new()
	var c = CylinderMesh.new()
	c.top_radius = rad * 0.7
	c.bottom_radius = rad
	c.height = length
	c.radial_segments = 6
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.rotation = Vector3(rx, 0, rz)
	parent.add_child(mi)
