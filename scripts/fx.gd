class_name Fx

# HDR-Verstaerkung fuer additive Partikel: laesst sie im Bloom/Glow leuchten.
const ADD_BOOST: = 2.0

static var mats: = {}
static var ramps: = {}
static var curves: = {}
static var ring_shader: Shader = null

static func pmat(col: Color, add: = true, tex: = "soft.png") -> StandardMaterial3D:
	var k = "%s|%s|%s" % [str(col), add, tex]
	if mats.has(k):
		return mats[k]
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_texture = Lib.tex(tex)
	var c = col
	if add:
		c = Color(col.r * ADD_BOOST, col.g * ADD_BOOST, col.b * ADD_BOOST, col.a)
	m.albedo_color = c
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.particles_anim_h_frames = 1
	m.particles_anim_v_frames = 1
	m.vertex_color_use_as_albedo = true
	if not add:
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mats[k] = m
	return m

static func flat(col: Color, add: = true) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_color = col
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _fade() -> Gradient:
	return _ramp("soft.png")

static func _ramp(tex: String) -> Gradient:
	if ramps.has(tex):
		return ramps[tex]
	var g = Gradient.new()
	if tex == "smoke.png":
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.55, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	else:
		g.offsets = PackedFloat32Array([0.0, 0.06, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.92), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	ramps[tex] = g
	return g

static func _curve(key: String, pts: Array) -> Curve:
	if curves.has(key):
		return curves[key]
	var c = Curve.new()
	for p in pts:
		c.add_point(Vector2(p[0], p[1]))
	curves[key] = c
	return c

static func _scale_curve(tex: String) -> Curve:
	match tex:
		"smoke.png":
			return _curve("smoke", [[0.0, 0.5], [0.35, 0.95], [1.0, 1.32]])
		"flame.png":
			return _curve("flame", [[0.0, 0.55], [0.25, 1.0], [1.0, 0.22]])
		"spark.png":
			return _curve("spark", [[0.0, 1.0], [0.55, 0.85], [1.0, 0.2]])
		"droplet.png":
			return _curve("droplet", [[0.0, 0.7], [0.15, 1.0], [1.0, 0.9]])
		"leaf.png":
			return _curve("leaf", [[0.0, 0.85], [0.5, 1.0], [1.0, 0.9]])
		"bloodsplat.png":
			return _curve("bloodsplat", [[0.0, 0.5], [0.22, 1.0], [1.0, 1.3]])
		"gore.png":
			return _curve("gore", [[0.0, 0.7], [0.3, 1.0], [1.0, 1.1]])
		_:
			return _curve("soft", [[0.0, 0.55], [0.18, 1.0], [1.0, 0.82]])

static func particles(col: Color, n: int, size: float, life: float, add: = true, tex: = "soft.png") -> CPUParticles3D:
	var p = CPUParticles3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(size * 2.0, size * 2.0)
	q.material = pmat(col, add, tex)
	p.mesh = q
	p.amount = n
	p.lifetime = life
	p.color_ramp = _ramp(tex)
	p.scale_amount_curve = _scale_curve(tex)
	p.scale_amount_min = 0.78
	p.scale_amount_max = 1.22
	if tex == "flame.png":
		p.angle_min = -10.0
		p.angle_max = 10.0
	elif tex == "smoke.png":
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -20.0
		p.angular_velocity_max = 20.0
	else:
		p.angle_min = -180.0
		p.angle_max = 180.0
	return p

static func _spawn(parent: Node, p: CPUParticles3D, pos: Vector3, t: float) -> void:
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	_free_later(p, t)

# Koop: Was beim Anlegen klingt, spielen die anderen selbst ab
static func _net_quiet() -> int:
	var was: int = Net.scope
	Net.scope = 0
	return was

static func burst(parent: Node, pos: Vector3, col: Color, n: int, speed: float, size: float, life: float, add: = true, grav: = -4.0):
	if Net.scope > 0:
		Net.sync.fx("burst", [pos, col, n, speed, size, life, add, grav])
	if not add and size >= 0.1:
		# Staub-/Rauchwolke: weiche Schwaden statt harter Punkte
		var d = particles(col, n, size, life, false, "smoke.png")
		d.one_shot = true
		d.explosiveness = 0.9
		d.direction = Vector3.UP
		d.spread = 180
		d.initial_velocity_min = speed * 0.2
		d.initial_velocity_max = speed
		d.gravity = Vector3(0, grav, 0)
		d.damping_min = 2.0
		d.damping_max = 5.0
		_spawn(parent, d, pos, life + 0.4)
		return
	# Hauptfunken
	var p = particles(col, n, max(size, 0.05) * 1.3, life, add, "spark.png")
	p.one_shot = true
	p.explosiveness = 0.93
	p.direction = Vector3.UP
	p.spread = 180
	p.initial_velocity_min = speed * 0.25
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, grav, 0)
	p.damping_min = 1.5
	p.damping_max = 4.5
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.3
	_spawn(parent, p, pos, life + 0.35)
	if not add:
		return
	# Kurzer heller Blitz im Kern
	var f = particles(col.lerp(Color(1, 1, 1, col.a), 0.45), 1, max(0.26, size * 4.2), min(0.34, life * 0.6), true, "soft.png")
	f.one_shot = true
	f.explosiveness = 1.0
	f.direction = Vector3.UP
	f.spread = 0.0
	f.initial_velocity_min = 0.0
	f.initial_velocity_max = 0.0
	f.gravity = Vector3.ZERO
	_spawn(parent, f, pos, 0.5)
	# Langsam aufsteigende Glutflecken
	var e = particles(col, max(3, int(n * 0.18)), size * 0.75, life * 1.8, true, "spark.png")
	e.one_shot = true
	e.explosiveness = 0.55
	e.direction = Vector3.UP
	e.spread = 85
	e.initial_velocity_min = 0.15
	e.initial_velocity_max = max(0.4, speed * 0.32)
	e.gravity = Vector3(0, grav * 0.3 + 0.7, 0)
	e.damping_min = 0.8
	e.damping_max = 2.2
	_spawn(parent, e, pos, life * 1.8 + 0.35)

static func blood(parent: Node, pos: Vector3, dir: Vector3):
	blood_burst(parent, pos, dir, 34, 1.0)
	_blood_stain(parent, pos, dir)

# Kraeftige Blutfontaine ohne Bodenfleck (fuer zusaetzliche Treffer-Effekte).
static func blood_burst(parent: Node, pos: Vector3, dir: Vector3, n: = 40, power: = 1.0):
	if Net.scope > 0:
		Net.sync.fx("blood_burst", [pos, dir, n, power])
	var d = (dir + Vector3(0, 0.35, 0)).normalized()
	var pwr = power * randf_range(0.85, 1.25)
	# Einsatzpunkt und -hoehe leicht streuen, damit nicht jeder Treffer gleich aussieht
	pos += Vector3(randf_range(-0.18, 0.18), randf_range(-0.15, 0.15), randf_range(-0.18, 0.18))
	# Zentraler Blutspritzer: zufaellige Textur, Groesse, Drehung
	var use_gore = randf() < 0.45
	var s = particles(Color(0.3, 0.007, 0.005, 0.96) if use_gore else Color(0.62, 0.46, 0.46, 0.95), 1 + int(randf() < 0.4), randf_range(0.26, 0.42) * pwr, randf_range(0.26, 0.36), false, "gore.png" if use_gore else "bloodsplat.png")
	s.one_shot = true
	s.explosiveness = 0.85
	s.direction = d
	s.spread = randf_range(18, 38)
	s.initial_velocity_min = 0.4
	s.initial_velocity_max = randf_range(1.3, 2.2) * pwr
	s.gravity = Vector3(0, -2.5, 0)
	s.damping_min = 1.0
	s.damping_max = 2.5
	s.angular_velocity_min = -70.0
	s.angular_velocity_max = 70.0
	s.scale_amount_min = 0.65
	s.scale_amount_max = 1.35
	_spawn(parent, s, pos, 0.75)
	# Schnelle Tropfen
	var p = particles(Color(0.32, 0.006, 0.005, 1.0), n, randf_range(0.048, 0.07) * pwr, 0.8, false, "droplet.png")
	p.one_shot = true
	p.explosiveness = 0.96
	p.direction = d
	p.spread = randf_range(26, 44)
	p.initial_velocity_min = 2.2 * pwr
	p.initial_velocity_max = randf_range(7.8, 9.6) * pwr
	p.gravity = Vector3(0, -16, 0)
	p.damping_min = 0.5
	p.damping_max = 1.8
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.4
	_spawn(parent, p, pos, 1.5)
	# Schwere, langsamere Batzen (CC0-Spritzerform, dunkel eingefaerbt)
	var g = particles(Color(0.3, 0.007, 0.005, 0.95), max(2, int(n * randf_range(0.1, 0.2))), randf_range(0.09, 0.15) * pwr, 0.75, false, "gore.png")
	g.one_shot = true
	g.explosiveness = 0.9
	g.direction = d
	g.spread = randf_range(38, 58)
	g.initial_velocity_min = 0.8 * pwr
	g.initial_velocity_max = randf_range(3.0, 4.2) * pwr
	g.gravity = Vector3(0, -14, 0)
	g.damping_min = 1.0
	g.damping_max = 2.5
	g.scale_amount_min = 0.5
	g.scale_amount_max = 1.5
	_spawn(parent, g, pos, 1.3)
	# Dunkelroter Nebel
	var m = particles(Color(0.18, 0.009, 0.007, 0.34), max(3, int(n * 0.22)), randf_range(0.16, 0.24) * pwr, randf_range(0.45, 0.65), false, "smoke.png")
	m.one_shot = true
	m.explosiveness = 0.9
	m.direction = d
	m.spread = randf_range(38, 56)
	m.initial_velocity_min = 0.5 * pwr
	m.initial_velocity_max = randf_range(2.4, 3.4) * pwr
	m.gravity = Vector3(0, -3, 0)
	m.damping_min = 2.0
	m.damping_max = 4.5
	m.scale_amount_min = 0.55
	m.scale_amount_max = 1.2
	_spawn(parent, m, pos, 1.25)

# Blutfleck am Boden: unregulaeres Spritzbild, verschwindet nach einiger Zeit.
static func _blood_stain(parent: Node, pos: Vector3, dir: Vector3):
	if not parent is Node3D or not parent.is_inside_tree():
		return
	var at = pos + Vector3(dir.x, 0, dir.z) * 0.6
	var q = PhysicsRayQueryParameters3D.create(at, at + Vector3(0, -3.0, 0), 1)
	var hit = parent.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.normal.y < 0.8:
		return
	# Hauptfleck: dunkel eingefaerbtes Spritzbild
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.011, 0.009, 0.92)
	mat.roughness = 0.3
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = Lib.tex("splat.png")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	# Kleine Nebenflecken aus der CC0-Spritzerform
	var mat2 = StandardMaterial3D.new()
	mat2.albedo_color = Color(0.16, 0.011, 0.009, 0.86)
	mat2.roughness = 0.3
	mat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat2.albedo_texture = Lib.tex("gore.png")
	mat2.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat2.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var root = Node3D.new()
	parent.add_child(root)
	root.global_position = hit.position + Vector3(0, 0.015 + randf() * 0.008, 0)
	var yaw = atan2(dir.x, dir.z) + randf_range(-0.7, 0.7)
	root.rotation.y = yaw
	for i in 3:
		var mi = MeshInstance3D.new()
		var plane = PlaneMesh.new()
		var s = randf_range(1.0, 1.9) if i == 0 else randf_range(0.35, 0.85)
		plane.size = Vector2(s, s)
		mi.mesh = plane
		mi.material_override = mat if i == 0 else mat2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		if i > 0:
			var off = Vector2(randf_range(-0.85, 0.85), randf_range(0.25, 1.3)) * (0.9 + i * 0.15)
			off = off.rotated(yaw)
			mi.position = Vector3(off.x, -0.001 * i, off.y)
			mi.rotation.y = randf_range(-PI, PI)
		mi.rotation.y = randf_range(-PI, PI)
	var tw = root.create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(mat, "albedo_color:a", 0.0, 4.0)
	tw.parallel().tween_property(mat2, "albedo_color:a", 0.0, 4.0)
	tw.tween_callback(root.queue_free)

static func _free_later(n: Node, t: float):
	var tw = n.create_tween()
	tw.tween_interval(t)
	tw.tween_callback(n.queue_free)

# Brandstelle nach einer Weile erlöschen lassen
static func burn_out(f: Node3D, after: float):
	var tw: = f.create_tween()
	tw.tween_interval(after + randf() * 0.8)
	tw.tween_callback(func():
		for c in f.get_children():
			if c is CPUParticles3D:
				c.emitting = false
			elif c is OmniLight3D:
				c.set_script(null) # sonst flackert es gegen das Ausblenden an
				c.create_tween().tween_property(c, "light_energy", 0.0, 1.2)
			elif c is MeshInstance3D and c.material_override is ShaderMaterial:
				var m: ShaderMaterial = c.material_override
				c.create_tween().tween_method(func(v): m.set_shader_parameter("fade", v), 1.0, 0.0, 1.4))
	tw.tween_interval(2.5)
	tw.tween_callback(f.queue_free)

# Oertliche Brandstelle: verkohlter Boden mit gluehenden Rissen, mehreren Feuerzungen,
# Glutfunken, Rauch und Licht. Ersetzt das alte einzelne Feuer-Objekt am Boden.
static func ground_fire(parent: Node, pos: Vector3, radius: = 1.6, col: = Color(1.0, 0.42, 0.08), life: = 3.5, light: = true) -> Node3D:
	var root = Node3D.new()
	parent.add_child(root)
	var at: Vector3 = pos
	if parent is Node3D and parent.is_inside_tree():
		var q = PhysicsRayQueryParameters3D.create(pos + Vector3(0, 0.8, 0), pos + Vector3(0, -4.0, 0), 1)
		var hit = parent.get_world_3d().direct_space_state.intersect_ray(q)
		if hit and hit.normal.y > 0.55:
			at = hit.position
	root.global_position = at
	var r: float = max(radius, 0.7)
	var bed = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(r * 2.9, r * 2.9)
	bed.mesh = plane
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bed.material_override = ground_fire_mat(col)
	bed.position.y = 0.035
	bed.rotation.y = randf() * TAU
	root.add_child(bed)
	# Flammenzungen: ein grosser Kern und ein Kranz kleiner Feuer
	var core: float = clampf(r * 0.52, 0.75, 2.4)
	var f0 = _flame_cluster(col, core)
	f0.position = Vector3(0, 0.04, 0)
	root.add_child(f0)
	var ring_n: int = clampi(int(r * 1.4) + 2, 4, 9)
	for i in ring_n:
		var a = i * TAU / ring_n + randf_range(-0.3, 0.3)
		var rr = r * randf_range(0.48, 0.74)
		var f = _flame_cluster(col, core * randf_range(0.42, 0.7))
		f.position = Vector3(cos(a) * rr, 0.04, sin(a) * rr)
		root.add_child(f)
	# Aufsteigende Glut
	var e = particles(Color(1.0, 0.6, 0.2), clampi(int(18.0 * r), 14, 60), 0.03, 2.0, true, "spark.png")
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = r * 0.62
	e.direction = Vector3.UP
	e.spread = 28
	e.initial_velocity_min = 0.7
	e.initial_velocity_max = 2.2
	e.gravity = Vector3(0.1, 1.1, 0.05)
	e.damping_min = 0.3
	e.damping_max = 1.2
	e.position.y = 0.15
	e.preprocess = 1.0
	root.add_child(e)
	# Rauchfahne
	var w = particles(Color(0.08, 0.065, 0.06, 0.32), clampi(int(9.0 * r), 6, 28), 0.24 * core, 2.6, false, "smoke.png")
	w.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	w.emission_sphere_radius = r * 0.5
	w.direction = Vector3.UP
	w.spread = 16
	w.initial_velocity_min = 0.8
	w.initial_velocity_max = 1.7
	w.gravity = Vector3(0.1, 0.45, 0)
	w.position.y = 0.45 * core
	w.preprocess = 1.2
	root.add_child(w)
	if light:
		var l = OmniLight3D.new()
		l.light_color = col.lightened(0.2)
		l.light_energy = 2.4 * clampf(r * 0.5, 0.8, 2.2)
		l.omni_range = 7.5 * clampf(r * 0.7, 1.0, 2.4)
		l.position.y = 0.6
		l.set_script(load("res://scripts/flicker.gd"))
		root.add_child(l)
	return root

static func ground_fire_mat(col: Color) -> ShaderMaterial:
	var m = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/brand.gdshader")
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("glow", 2.6)
	m.set_shader_parameter("fade", 1.0)
	m.set_shader_parameter("noise_tex", Lib.tex("noise.jpg"))
	m.set_shader_parameter("time_offset", randf() * 10.0)
	m.render_priority = 1
	return m

static func _flame_cluster(col: Color, scale: float) -> Node3D:
	var n = Node3D.new()
	var p = particles(col, int(clamp(20.0 * scale, 10.0, 44.0)), 0.2 * scale, 0.72, true, "flame.png")
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.14 * scale
	p.direction = Vector3.UP
	p.spread = 12
	p.initial_velocity_min = 0.5 * scale + 0.15
	p.initial_velocity_max = 1.15 * scale + 0.25
	p.gravity = Vector3(0.08, 0.75, 0.04)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.25
	p.damping_min = 0.3
	p.damping_max = 0.9
	p.preprocess = 1.0
	n.add_child(p)
	var k = particles(col.lerp(Color(1.0, 0.9, 0.6), 0.5), int(clamp(6.0 * scale, 3.0, 14.0)), 0.11 * scale, 0.55, true, "spark.png")
	k.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	k.emission_sphere_radius = 0.09 * scale
	k.direction = Vector3.UP
	k.spread = 14
	k.initial_velocity_min = 0.35 * scale
	k.initial_velocity_max = 0.9 * scale
	k.gravity = Vector3(0.05, 0.65, 0)
	n.add_child(k)
	return n

# Brennender Koerper: Flammen, die an der Figur haengen und mit ihr mitlaufen.
static func burning(parent: Node3D, scale: = 1.0) -> Node3D:
	var root = Node3D.new()
	parent.add_child(root)
	var body = particles(Color(1.0, 0.45, 0.08), int(clamp(26.0 * scale, 14.0, 60.0)), 0.2 * scale, 0.62, true, "flame.png")
	body.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	body.emission_box_extents = Vector3(0.28 * scale, 0.34 * scale, 0.2 * scale)
	body.direction = Vector3.UP
	body.spread = 14
	body.initial_velocity_min = 0.5 * scale + 0.2
	body.initial_velocity_max = 1.15 * scale + 0.35
	body.gravity = Vector3(0, 0.9, 0)
	body.scale_amount_min = 0.55
	body.scale_amount_max = 1.15
	body.damping_min = 0.3
	body.damping_max = 0.8
	body.position = Vector3(0, 0.62 * scale, 0)
	body.preprocess = 0.8
	root.add_child(body)
	var core = particles(Color(1.0, 0.82, 0.45), int(clamp(10.0 * scale, 5.0, 20.0)), 0.11 * scale, 0.5, true, "spark.png")
	core.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	core.emission_box_extents = Vector3(0.22 * scale, 0.4 * scale, 0.16 * scale)
	core.direction = Vector3.UP
	core.spread = 16
	core.initial_velocity_min = 0.4 * scale
	core.initial_velocity_max = 0.95 * scale
	core.gravity = Vector3(0, 0.7, 0)
	core.position = Vector3(0, 0.7 * scale, 0)
	root.add_child(core)
	var s = particles(Color(1.0, 0.62, 0.22), int(clamp(14.0 * scale, 8.0, 28.0)), 0.022 * scale + 0.006, 1.5, true, "spark.png")
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	s.emission_box_extents = Vector3(0.3 * scale, 0.5 * scale, 0.22 * scale)
	s.direction = Vector3.UP
	s.spread = 26
	s.initial_velocity_min = 0.5 * scale
	s.initial_velocity_max = 1.5 * scale + 0.2
	s.gravity = Vector3(0.15, 0.9, 0.05)
	s.damping_min = 0.3
	s.damping_max = 1.0
	s.position = Vector3(0, 0.8 * scale, 0)
	root.add_child(s)
	var w = particles(Color(0.09, 0.075, 0.07, 0.28), int(clamp(6.0 * scale, 4.0, 14.0)), 0.2 * scale, 1.6, false, "smoke.png")
	w.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	w.emission_box_extents = Vector3(0.2 * scale, 0.45 * scale, 0.15 * scale)
	w.direction = Vector3.UP
	w.spread = 12
	w.initial_velocity_min = 0.7 * scale
	w.initial_velocity_max = 1.3 * scale
	w.gravity = Vector3(0.1, 0.5, 0)
	w.position = Vector3(0, 1.1 * scale, 0)
	w.preprocess = 1.0
	root.add_child(w)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.22)
	l.light_energy = 1.5 * clampf(scale, 0.6, 2.0)
	l.omni_range = 5.5 * clampf(scale, 0.7, 2.0)
	l.position.y = 0.9 * scale
	l.set_script(load("res://scripts/flicker.gd"))
	root.add_child(l)
	return root

# Brennen beenden: Flammen hoeren auf, Licht blendet aus, danach wird der Effekt frei gegeben.
static func extinguish(f: Node3D):
	if f == null or not is_instance_valid(f) or f.has_meta("out"):
		return
	f.set_meta("out", true)
	for c in f.get_children():
		if c is CPUParticles3D:
			c.emitting = false
		elif c is OmniLight3D:
			c.set_script(null)
			c.create_tween().tween_property(c, "light_energy", 0.0, 0.5)
	var tw = f.create_tween()
	tw.tween_interval(2.2)
	tw.tween_callback(f.queue_free)

static func fire(parent: Node, pos: Vector3, scale: = 1.0, col: = Color(1.0, 0.45, 0.08), light: = true) -> Node3D:
	var root = Node3D.new()
	parent.add_child(root)
	root.position = pos
	# Flammenzungen
	var p = particles(col, int(clamp(26.0 * scale, 14.0, 60.0)), 0.22 * scale, 0.78, true, "flame.png")
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.1 * scale
	p.direction = Vector3.UP
	p.spread = 10
	p.initial_velocity_min = 0.5 * scale + 0.2
	p.initial_velocity_max = 1.2 * scale + 0.3
	p.gravity = Vector3(0, 0.7, 0)
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.25
	p.damping_min = 0.3
	p.damping_max = 0.9
	p.preprocess = 1.0
	root.add_child(p)
	# Heller Kern
	var k = particles(col.lerp(Color(1.0, 0.9, 0.6), 0.5), int(clamp(8.0 * scale, 5.0, 18.0)), 0.12 * scale, 0.6, true, "spark.png")
	k.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	k.emission_sphere_radius = 0.07 * scale
	k.direction = Vector3.UP
	k.spread = 14
	k.initial_velocity_min = 0.4 * scale
	k.initial_velocity_max = 1.0 * scale
	k.gravity = Vector3(0, 0.6, 0)
	root.add_child(k)
	# Aufsteigende Glutfunken
	var s = particles(Color(1.0, 0.62, 0.22), int(clamp(14.0 * scale, 8.0, 30.0)), 0.022 * scale + 0.006, 1.9, true, "spark.png")
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	s.emission_sphere_radius = 0.16 * scale
	s.direction = Vector3.UP
	s.spread = 26
	s.initial_velocity_min = 0.5 * scale
	s.initial_velocity_max = 1.5 * scale + 0.3
	s.gravity = Vector3(0.15, 0.9, 0.05)
	s.damping_min = 0.3
	s.damping_max = 1.0
	root.add_child(s)
	# Duenner Rauchfaden
	var w = particles(Color(0.09, 0.075, 0.07, 0.3), int(clamp(6.0 * scale, 4.0, 16.0)), 0.24 * scale, 2.4, false, "smoke.png")
	w.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	w.emission_sphere_radius = 0.12 * scale
	w.direction = Vector3.UP
	w.spread = 12
	w.initial_velocity_min = 0.7 * scale
	w.initial_velocity_max = 1.4 * scale
	w.gravity = Vector3(0.12, 0.45, 0)
	w.position.y = 0.3 * scale
	w.preprocess = 1.2
	root.add_child(w)
	if light:
		var l = OmniLight3D.new()
		l.light_color = col.lightened(0.2)
		l.light_energy = 2.0 * scale
		l.omni_range = 9.0 * scale
		l.position.y = 0.5
		l.set_script(load("res://scripts/flicker.gd"))
		root.add_child(l)
	return root

static func afterimage(parent: Node, rig, col: Color):
	if not (rig is Rig):
		return
	var m = flat(Color(col.r, col.g, col.b, 0.35))
	var list = [rig.body] + rig.pieces
	for mi in list:
		if not is_instance_valid(mi) or not mi.visible or mi.get_skin_reference() == null:
			continue
		var copy = MeshInstance3D.new()
		copy.mesh = mi.bake_mesh_from_current_skeleton_pose()
		if copy.mesh == null:
			continue
		parent.add_child(copy)
		copy.global_transform = mi.global_transform
		copy.material_override = m
		var tw = copy.create_tween()
		tw.tween_property(copy, "transparency", 1.0, 0.28)
		tw.tween_callback(copy.queue_free)
		if list.size() > 6 and mi != rig.body:
			break

# ---------------------------------------------------------------- Bodenringe (Shader)

static func ring_mat(col: Color, style: int, glow: = 2.2, ring_r: = 0.88, ring_w: = 0.022) -> ShaderMaterial:
	if ring_shader == null:
		ring_shader = load("res://assets/shaders/ring.gdshader")
	var m = ShaderMaterial.new()
	m.shader = ring_shader
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("style", float(style))
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("ring_r", ring_r)
	m.set_shader_parameter("ring_w", ring_w)
	m.set_shader_parameter("noise_tex", Lib.tex("noise.jpg"))
	m.set_shader_parameter("time_offset", randf() * 10.0)
	m.render_priority = 2
	return m

static func ring_plane(parent: Node, mat: ShaderMaterial, pos: Vector3, half: float) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(half * 2.0, half * 2.0)
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos
	return mi

# Dekorativer Runenring auf dem Boden (Arena-Themes, Portale).
static func rune_ring(parent: Node, pos: Vector3, radius: float, col: Color, w: = 0.12) -> MeshInstance3D:
	var half = radius / 0.88
	var m = ring_mat(col, 2, 2.6, 0.88, clampf(w / half, 0.008, 0.08))
	return ring_plane(parent, m, pos, half)

# Schnell auslaufender Lichtring am Boden (Treffer, Teleport, Explosion).
static func pulse(parent: Node, pos: Vector3, end_r: float, col: Color, life: = 0.4, glow: = 2.8) -> void:
	if Net.scope > 0:
		Net.sync.fx("pulse", [pos, end_r, col, life, glow])
	var half = 1.0 / 0.88
	var m = ring_mat(col, 1, glow, 0.88, 0.03)
	var mi = ring_plane(parent, m, pos, half)
	mi.scale = Vector3(0.2, 1.0, 0.2)
	var tw = mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(end_r, 1.0, end_r), life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v): m.set_shader_parameter("fade", v), 1.0, 0.0, life)
	tw.chain().tween_callback(mi.queue_free)

static func shockwave(parent: Node, pos: Vector3, max_r: float, dmg: float, owner, col: Color, speed: = 14.0, info: = {}):
	var w = preload("res://scripts/shockwave.gd").new()
	w.max_r = max_r
	w.dmg = dmg
	w.owner_actor = owner
	w.col = col
	w.speed = speed
	w.info = info
	var quiet: = _net_quiet()
	parent.add_child(w)
	w.global_position = pos
	if Net.active:
		Net.scope = quiet
		if not Net.applying:
			Net.sync.out_shock(pos, max_r, dmg, owner, col, speed, info)

static func projectile(parent: Node, pos: Vector3, vel: Vector3, o: Dictionary):
	var p = preload("res://scripts/projectile.gd").new()
	p.vel = vel
	p.o = o
	var quiet: = _net_quiet()
	parent.add_child(p)
	p.global_position = pos
	if Net.active:
		Net.scope = quiet
		if not Net.applying:
			Net.sync.out_projectile(p, pos, vel, o)
	return p


static func strike(parent: Node, pos: Vector3, r: float, delay: float, dmg: float, owner, kind: String):
	var s = preload("res://scripts/strike.gd").new()
	s.r = r
	s.delay = delay
	s.dmg = dmg
	s.owner_actor = owner
	s.kind = kind
	var quiet: = _net_quiet()
	parent.add_child(s)
	s.global_position = pos
	if Net.active:
		Net.scope = quiet
		if not Net.applying:
			Net.sync.out_strike(pos, r, delay, dmg, owner, kind)

static func bolt(parent: Node, top: Vector3, bottom: Vector3, col: = Color(0.75, 0.85, 1.0)):
	if Net.scope > 0:
		Net.sync.fx("bolt", [top, bottom, col])
	var mi = MeshInstance3D.new()
	var im = ImmediateMesh.new()
	mi.mesh = im
	var m = flat(Color(col.r * 2.4, col.g * 2.4, col.b * 2.4, 1.0))
	m.vertex_color_use_as_albedo = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = m
	parent.add_child(mi)
	for branch in 4:
		var w = 0.2 if branch == 0 else (0.085 if branch == 1 else 0.045)
		var a = top
		var b = bottom
		if branch > 0:
			# Abzweig: startet irgendwo auf dem Hauptblitz und zuckt zur Seite
			a = top.lerp(bottom, randf_range(0.3, 0.7))
			b = a.lerp(bottom, randf_range(0.2, 0.45)) + Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * 3.0
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var n = 12
		for i in n + 1:
			var t = float(i) / n
			var p = a.lerp(b, t)
			if i > 0 and i < n:
				p += Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1)) * (0.55 if branch == 0 else 1.1) * sin(t * PI)
			var taper = pow(sin(clamp(t, 0.02, 0.98) * PI), 0.6) if branch > 0 else 0.9 + 0.1 * sin(t * 9.0)
			im.surface_set_color(Color(1.0, 1.0, 1.0, 1.0))
			im.surface_add_vertex(p + Vector3(w * taper, 0, 0))
			im.surface_add_vertex(p - Vector3(w * taper, 0, 0))
		im.surface_end()
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = 8.0
	l.omni_range = 16.0
	mi.add_child(l)
	l.global_position = bottom + Vector3(0, 1.5, 0)
	var spark = particles(col.lerp(Color.WHITE, 0.4), 22, 0.07, 0.5, true, "spark.png")
	spark.one_shot = true
	spark.explosiveness = 0.9
	spark.spread = 180
	spark.initial_velocity_min = 1.0
	spark.initial_velocity_max = 5.0
	spark.gravity = Vector3(0, -5, 0)
	parent.add_child(spark)
	spark.global_position = bottom + Vector3(0, 0.1, 0)
	spark.emitting = true
	_free_later(spark, 0.9)
	var tw = mi.create_tween()
	tw.tween_property(mi, "transparency", 1.0, 0.35)
	tw.parallel().tween_property(l, "light_energy", 0.0, 0.35)
	tw.tween_callback(mi.queue_free)
