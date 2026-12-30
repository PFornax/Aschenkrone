extends Node3D
var vel: = Vector3.ZERO
var o: = {}
var life: = 4.0
var hit: = {}

func _ready():
	if o.has("mesh"):
		var m = Lib.prop(o.mesh)
		add_child(m)
		m.rotation.x = PI / 2
	else:
		var col: Color = o.get("color", Color(1, 0.5, 0.1))
		var s = o.get("size", 0.25)
		var mi = MeshInstance3D.new()
		var sp = SphereMesh.new()
		sp.radius = s * 0.55
		sp.height = s * 1.1
		mi.mesh = sp
		mi.material_override = Fx.flat(Color(col.r, col.g, col.b, 0.95))
		mi.scale.z = o.get("stretch", 1.0)
		add_child(mi)
		# Additiver Glutschein um den Kern
		var gq = QuadMesh.new()
		gq.size = Vector2(s * 3.2, s * 3.2)
		var gm = Fx.flat(Color(col.r * 2.0, col.g * 2.0, col.b * 2.0, 0.7), true)
		gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		gm.billboard_keep_scale = true
		gm.albedo_texture = Lib.tex("soft.png")
		gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		gq.material = gm
		var glow = MeshInstance3D.new()
		glow.mesh = gq
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glow)
		var p = Fx.particles(col, 30, s * 0.55, 0.42, true, "spark.png")
		p.local_coords = false
		p.gravity = Vector3(0, 0.25, 0)
		p.spread = 180
		p.initial_velocity_min = 0.1
		p.initial_velocity_max = 0.6
		p.damping_min = 0.6
		p.damping_max = 1.6
		add_child(p)
		var l = OmniLight3D.new()
		l.light_color = col
		l.light_energy = 2.0
		l.omni_range = 5.0
		add_child(l)
	if vel.length() > 0.1:
		look_at(global_position + vel, Vector3.UP if abs(vel.normalized().y) < 0.99 else Vector3.RIGHT, true)

func _physics_process(delta):
	life -= delta
	var owner_actor = o.get("owner")
	if life <= 0:
		_end()
		return
	var home = o.get("home")
	if home != null and is_instance_valid(home) and not home.dead and life > 2.6:
		var want = (home.lock_point() - global_position)
		if want.length() > 1.5:
			var sp = vel.length()
			vel = vel.normalized().slerp(want.normalized(), min(1.0, o.get("homing", 1.0) * delta)) * sp
			look_at(global_position + vel, Vector3.UP, true)
	var next = global_position + vel * delta
	var q = PhysicsRayQueryParameters3D.create(global_position, next, 1)
	var wall = get_world_3d().direct_space_state.intersect_ray(q)
	if wall:
		_end()
		return
	global_position = next
	if owner_actor == null or not is_instance_valid(owner_actor):
		return
	for t in get_tree().get_nodes_in_group(owner_actor.target_group):
		if t.dead or hit.has(t):
			continue
		# Grosse Gegner mit eigener Koerperform (Drache): Abstand zum naechsten Koerperteil
		var luft: float = 0.0
		if t.has_method("push_spheres"):
			var ps = t.push_spheres(global_position)
			if ps.size() == 2:
				var pd: Vector3 = global_position - ps[0]
				luft = Vector3(pd.x, 0.0, pd.z).length() - ps[1]
			else:
				luft = 999.0
		else:
			var d = global_position - t.global_position
			var h = clamp(d.y, 0.2, t.height)
			luft = Vector3(d.x, d.y - h, d.z).length() - t.radius
		if luft < o.get("size", 0.15) + 0.1:
			hit[t] = true
			var i = t.get("iframes")
			if i != null and i > 0:
				continue
			t.receive_hit(owner_actor, o.dmg, o.get("poise", 15.0), false, o.merged({"projectile": true}))
			if o.get("el", "") == "feuer" and t.has_method("ignite"):
				t.ignite(1.0)
			if not o.get("pierce", false):
				_end(t)
				return

func _ground_point() -> Vector3:
	var q = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.6, 0), global_position + Vector3(0, -4.0, 0), 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.normal.y > 0.5:
		return hit.position
	return global_position

func _end(direct = null):
	var fire: bool = o.get("el", "") == "feuer"
	if o.has("explode"):
		var col: Color = o.get("color", Color(1, 0.5, 0.1))
		Fx.burst(get_parent(), global_position, col, 60, 7.0, 0.14, 0.6)
		Fx.pulse(get_parent(), global_position + Vector3(0, 0.05, 0), o.explode * 1.25, Color(col.r, col.g, col.b, 0.9), 0.38)
		# Treffer auf einer Figur: die Figur brennt, es bleibt kein Feuer an ihr stehen.
		# Nur wenn die Explosion den Boden trifft, entsteht eine Brandstelle.
		if direct == null:
			Fx.burn_out(Fx.ground_fire(get_parent(), _ground_point(), clampf(o.explode * 0.85, 0.9, 2.6), col, 3.0, true), 2.5)
		A.at("impactSoft_heavy_000", global_position, 4, 0.6)
		var owner_actor = o.get("owner")
		if owner_actor != null and is_instance_valid(owner_actor):
			for t in get_tree().get_nodes_in_group(owner_actor.target_group):
				var i = t.get("iframes")
				if t == direct or t.dead or (i != null and i > 0):
					continue
				if global_position.distance_to(t.global_position + Vector3(0, 1, 0)) < o.explode + t.radius:
					t.receive_hit(owner_actor, o.dmg * 0.6, 20.0, false, o.merged({"splash": true}))
					if fire and t.has_method("ignite"):
						t.ignite(0.7)
	else:
		Fx.burst(get_parent(), global_position, o.get("color", Color(0.8, 0.7, 0.5)), 8, 3.0, 0.04, 0.3)
	queue_free()
