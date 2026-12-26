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
		var p = Fx.particles(col, 24, s * 0.7, 0.35)
		p.local_coords = false
		p.gravity = Vector3.ZERO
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
		var want = (home.global_position + Vector3(0, home.height * 0.55, 0) - global_position)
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
		var d = global_position - t.global_position
		var h = clamp(d.y, 0.2, t.height)
		if Vector3(d.x, d.y - h, d.z).length() < t.radius + o.get("size", 0.15) + 0.1:
			hit[t] = true
			var i = t.get("iframes")
			if i != null and i > 0:
				continue
			t.receive_hit(owner_actor, o.dmg, o.get("poise", 15.0), false, o.merged({"projectile": true}))
			if not o.get("pierce", false):
				_end(t)
				return

func _end(direct = null):
	if o.has("explode"):
		var col: Color = o.get("color", Color(1, 0.5, 0.1))
		Fx.burst(get_parent(), global_position, col, 60, 7.0, 0.14, 0.6)
		A.at("impactSoft_heavy_000", global_position, 4, 0.6)
		var owner_actor = o.get("owner")
		if owner_actor != null and is_instance_valid(owner_actor):
			for t in get_tree().get_nodes_in_group(owner_actor.target_group):
				var i = t.get("iframes")
				if t == direct or t.dead or (i != null and i > 0):
					continue
				if global_position.distance_to(t.global_position + Vector3(0, 1, 0)) < o.explode + t.radius:
					t.receive_hit(owner_actor, o.dmg * 0.6, 20.0, false, o)
	else:
		Fx.burst(get_parent(), global_position, o.get("color", Color(0.8, 0.7, 0.5)), 8, 3.0, 0.04, 0.3)
	queue_free()
