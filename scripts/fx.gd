class_name Fx


static var mats: = {}

static func pmat(col: Color, add: = true, tex: = "soft.png") -> StandardMaterial3D:
	var k = "%s%s%s" % [col.to_html(), add, tex]
	if mats.has(k):
		return mats[k]
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_texture = Lib.tex(tex)
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.particles_anim_h_frames = 1
	m.particles_anim_v_frames = 1
	m.vertex_color_use_as_albedo = true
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
	var g = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	return g

static func particles(col: Color, n: int, size: float, life: float, add: = true, tex: = "soft.png") -> CPUParticles3D:
	var p = CPUParticles3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(size * 2.0, size * 2.0)
	q.material = pmat(col, add, tex)
	p.mesh = q
	p.amount = n
	p.lifetime = life
	p.color_ramp = _fade()
	return p

static func burst(parent: Node, pos: Vector3, col: Color, n: int, speed: float, size: float, life: float, add: = true, grav: = -4.0):
	var p = particles(col, n, size, life, add)
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 180
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, grav, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	_free_later(p, life + 0.3)

static func blood(parent: Node, pos: Vector3, dir: Vector3):
	var p = particles(Color(0.32, 0.01, 0.005, 0.95), 26, 0.07, 0.55, false)
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = (dir + Vector3(0, 0.35, 0)).normalized()
	p.spread = 35
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -13, 0)
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	_free_later(p, 1.0)
	_blood_stain(parent, pos, dir)

# Kleiner Blutfleck am Boden, verschwindet nach einiger Zeit.
static func _blood_stain(parent: Node, pos: Vector3, dir: Vector3):
	if not parent is Node3D or not parent.is_inside_tree():
		return
	var at = pos + Vector3(dir.x, 0, dir.z) * 0.6
	var q = PhysicsRayQueryParameters3D.create(at, at + Vector3(0, -3.0, 0), 1)
	var hit = parent.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.normal.y < 0.8:
		return
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.09, 0.0, 0.0, 0.85)
	mat.roughness = 0.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var root = Node3D.new()
	parent.add_child(root)
	root.global_position = hit.position + Vector3(0, 0.015 + randf() * 0.01, 0)
	for i in 5:
		var mi = MeshInstance3D.new()
		var disc = CylinderMesh.new()
		disc.top_radius = randf_range(0.06, 0.24) if i == 0 else randf_range(0.02, 0.08)
		disc.bottom_radius = disc.top_radius
		disc.height = 0.002
		disc.radial_segments = 9
		mi.mesh = disc
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		if i > 0:
			mi.position = Vector3(randf_range(-0.45, 0.45), 0, randf_range(-0.45, 0.45))
	var tw = root.create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(mat, "albedo_color:a", 0.0, 4.0)
	tw.tween_callback(root.queue_free)

static func _free_later(n: Node, t: float):
	var tw = n.create_tween()
	tw.tween_interval(t)
	tw.tween_callback(n.queue_free)

static func fire(parent: Node, pos: Vector3, scale: = 1.0, col: = Color(1.0, 0.45, 0.08), light: = true) -> Node3D:
	var root = Node3D.new()
	parent.add_child(root)
	root.position = pos
	var p = particles(col, 22, 0.16 * scale, 0.8, true, "smoke.png")
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.1 * scale
	p.direction = Vector3.UP
	p.spread = 15
	p.initial_velocity_min = 0.4 * scale
	p.initial_velocity_max = 1.1 * scale
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.preprocess = 1.0
	root.add_child(p)
	var s = particles(Color(1.0, 0.6, 0.2), 8, 0.025 * scale, 1.6)
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	s.emission_sphere_radius = 0.2 * scale
	s.direction = Vector3.UP
	s.spread = 30
	s.initial_velocity_min = 0.6
	s.initial_velocity_max = 1.4
	s.gravity = Vector3(0, 0.3, 0)
	root.add_child(s)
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
		if not is_instance_valid(mi) or mi.get_skin_reference() == null:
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

static func shockwave(parent: Node, pos: Vector3, max_r: float, dmg: float, owner, col: Color, speed: = 14.0, warn: = true):
	var w = preload("res://scripts/shockwave.gd").new()
	w.max_r = max_r
	w.dmg = dmg
	w.owner_actor = owner
	w.col = col
	w.speed = speed
	parent.add_child(w)
	w.global_position = pos

static func projectile(parent: Node, pos: Vector3, vel: Vector3, o: Dictionary):
	var p = preload("res://scripts/projectile.gd").new()
	p.vel = vel
	p.o = o
	parent.add_child(p)
	p.global_position = pos
	return p


static func strike(parent: Node, pos: Vector3, r: float, delay: float, dmg: float, owner, kind: String):
	var s = preload("res://scripts/strike.gd").new()
	s.r = r
	s.delay = delay
	s.dmg = dmg
	s.owner_actor = owner
	s.kind = kind
	parent.add_child(s)
	s.global_position = pos

static func bolt(parent: Node, top: Vector3, bottom: Vector3, col: = Color(0.75, 0.85, 1.0)):
	var mi = MeshInstance3D.new()
	var im = ImmediateMesh.new()
	mi.mesh = im
	var m = flat(col)
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	parent.add_child(mi)
	for branch in 3:
		var w = 0.22 if branch == 0 else 0.07
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var n = 12
		for i in n + 1:
			var t = float(i) / n
			var p = top.lerp(bottom, t)
			if i > 0 and i < n:
				p += Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1)) * (0.7 if branch == 0 else 1.8)
			im.surface_set_color(Color.WHITE)
			im.surface_add_vertex(p + Vector3(w, 0, 0))
			im.surface_add_vertex(p - Vector3(w, 0, 0))
		im.surface_end()
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = 8.0
	l.omni_range = 16.0
	mi.add_child(l)
	l.global_position = bottom + Vector3(0, 1.5, 0)
	var tw = mi.create_tween()
	tw.tween_property(mi, "transparency", 1.0, 0.35)
	tw.parallel().tween_property(l, "light_energy", 0.0, 0.35)
	tw.tween_callback(mi.queue_free)
