extends Node3D

# Abgetrennte Gliedmasse: fliegt mit Schwerkraft weg, dreht sich, verliert Blut
# und hinterlaesst beim Aufprall Blutflaechen am Boden.

var kind := "arm"
var side := 1.0
var vel := Vector3.ZERO
var ang_vel := Vector3.ZERO
var bleed := 0.0
var landed := false
var rest := 0.0
var bounce := 2
var fading := false
var age := 0.0

static var _mats := {}


static func _mat(col: Color, rough: = 0.6) -> StandardMaterial3D:
	var k: String = "%s|%s" % [str(col), str(rough)]
	if _mats.has(k):
		return _mats[k]
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	_mats[k] = m
	return m


func _ready():
	var flesh = _mat(Color(0.45, 0.1, 0.075), 0.55)
	var dark = _mat(Color(0.22, 0.02, 0.02), 0.35)
	var bone = _mat(Color(0.87, 0.81, 0.69), 0.7)
	match kind:
		"arm":
			_capsule(flesh, Vector3(0, -0.21, 0), 0.058, 0.34)
			_capsule(bone, Vector3(0, -0.03, 0), 0.028, 0.1)
			_capsule(dark, Vector3(0, -0.002, 0), 0.06, 0.02)
			_capsule(dark, Vector3(0, -0.39, 0), 0.055, 0.09)
		"hand":
			_capsule(flesh, Vector3(0, -0.11, 0), 0.05, 0.14)
			_capsule(bone, Vector3(0, -0.02, 0), 0.022, 0.08)
			_capsule(dark, Vector3(0, 0.0, 0), 0.045, 0.015)
			for i in 4:
				_capsule(flesh, Vector3((i - 1.5) * 0.025, -0.21, 0.0), 0.016, 0.09)
		"leg":
			_capsule(flesh, Vector3(0, -0.28, 0), 0.08, 0.46)
			_capsule(bone, Vector3(0, -0.04, 0), 0.04, 0.12)
			_capsule(dark, Vector3(0, 0.0, 0), 0.085, 0.02)
			_capsule(dark, Vector3(0, -0.54, 0), 0.075, 0.12)
		"foot":
			_capsule(flesh, Vector3(0, -0.11, 0.02), 0.055, 0.16)
			_capsule(bone, Vector3(0, -0.02, 0), 0.028, 0.1)
			_capsule(dark, Vector3(0, 0.0, 0), 0.05, 0.015)
			_box(dark, Vector3(0, -0.2, 0.06), Vector3(0.11, 0.09, 0.24))
		_:
			_capsule(flesh, Vector3(0, -0.21, 0), 0.058, 0.34)


func _capsule(mat: Material, pos: Vector3, radius: float, height: float):
	var mi = MeshInstance3D.new()
	var cm = CapsuleMesh.new()
	cm.radius = radius
	cm.height = maxf(height, radius * 2.0)
	cm.radial_segments = 8
	cm.rings = 3
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.z = side * 0.15
	add_child(mi)


func _box(mat: Material, pos: Vector3, size: Vector3):
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3) -> Dictionary:
	var q = PhysicsRayQueryParameters3D.create(from, from + dir, 1)
	return space.intersect_ray(q)


func _physics_process(delta):
	if not is_inside_tree():
		return
	age += delta
	var space = get_world_3d().direct_space_state
	if not landed:
		vel.y -= 19.0 * delta
		global_position += vel * delta
		rotation += ang_vel * delta
		# Blut tropft waehrend des Flugs
		bleed -= delta
		if bleed <= 0.0:
			bleed = randf_range(0.04, 0.09)
			_drip(space)
		var hit = _ray(space, global_position + Vector3(0, 0.5, 0), Vector3(0, -1.6, 0))
		if not hit.is_empty() and hit.normal.y > 0.55:
			global_position = hit.position + Vector3(0, 0.07, 0)
			if bounce > 0 and vel.length() > 2.2:
				bounce -= 1
				_splat(hit.position, vel)
				vel = Vector3(vel.x * 0.45, maxf(absf(vel.y) * 0.32, 1.2), vel.z * 0.45)
				ang_vel *= 0.55
			else:
				_land(hit.position)
	else:
		rest += delta
		# Glied bleibt liegen und verschwindet spaeter
		if rest > 20.0 and not fading:
			fading = true
			var tw = create_tween()
			tw.tween_property(self, "scale", Vector3.ONE * 0.001, 0.6)
			tw.tween_callback(queue_free)


func _drip(space: PhysicsDirectSpaceState3D):
	var par = get_parent()
	if par == null or not is_instance_valid(par):
		return
	var p = Fx.bparticles(2, randf_range(0.018, 0.03), 0.45, "blood_drop.png", true, 1.7)
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.DOWN
	p.spread = 25.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.9
	p.gravity = Vector3(0, -10, 0)
	par.add_child(p)
	p.global_position = global_position
	p.emitting = true
	Fx._free_later(p, 0.9)
	# Blutspur am Boden unter dem Glied
	var hit = _ray(space, global_position + Vector3(0, 0.4, 0), Vector3(0, -4.0, 0))
	if not hit.is_empty() and hit.normal.y > 0.7:
		var d = Vector3(vel.x, 0, vel.z)
		d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
		Fx.blood_stain(par, hit.position, d, randf_range(0.22, 0.38))


func _splat(pos: Vector3, v: Vector3):
	var par = get_parent()
	if par == null or not is_instance_valid(par):
		return
	var d = Vector3(v.x, 0, v.z)
	d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
	Fx.blood_stain(par, pos, d, randf_range(0.4, 0.6))


func _land(pos: Vector3):
	landed = true
	rest = 0.0
	ang_vel = Vector3.ZERO
	var par = get_parent()
	if par == null or not is_instance_valid(par):
		return
	var d = Vector3(vel.x, 0, vel.z)
	d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
	Fx.blood_stain(par, pos, d, 1.35)
	Fx.blood_stain(par, pos + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35)), d, 0.75)
	Fx.blood_burst(par, pos + Vector3(0, 0.12, 0), d, 16, 0.6)
