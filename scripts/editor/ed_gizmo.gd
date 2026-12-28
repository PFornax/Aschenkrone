extends Node3D
# Griffe zum Verschieben (Pfeile), Drehen (Ringe) und Skalieren (Würfel).
# Achsen: "x", "y", "z", "xyz" (frei / gleichmäßig).

const COLORS = {"x": Color(0.96, 0.28, 0.32), "y": Color(0.5, 0.84, 0.2), "z": Color(0.27, 0.55, 0.96), "xyz": Color(0.9, 0.9, 0.92)}

var mode := "move"
var axes_basis := Basis.IDENTITY	# Weltachsen oder Achsen des aktiven Objekts
var mats: Dictionary = {}
var parts: Dictionary = {}			# Modus -> Node3D


func _init():
	for k in COLORS:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = COLORS[k]
		m.no_depth_test = true
		m.disable_fog = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.render_priority = 100
		mats[k] = m
	for md in ["move", "rotate", "scale"]:
		var holder := Node3D.new()
		add_child(holder)
		parts[md] = holder
		for k in ["x", "y", "z"]:
			var axis := Node3D.new()
			holder.add_child(axis)
			if k == "x":
				axis.rotation.z = -PI / 2.0
			elif k == "z":
				axis.rotation.x = PI / 2.0
			if md == "rotate":
				var t := TorusMesh.new()
				t.inner_radius = 0.975
				t.outer_radius = 1.01
				t.rings = 64
				t.ring_segments = 8
				_add(axis, t, k, Vector3.ZERO)
			else:
				var c := CylinderMesh.new()
				c.top_radius = 0.014
				c.bottom_radius = 0.014
				c.height = 0.82
				c.radial_segments = 8
				_add(axis, c, k, Vector3(0, 0.55, 0))
				if md == "move":
					var tip := CylinderMesh.new()
					tip.top_radius = 0.0
					tip.bottom_radius = 0.085
					tip.height = 0.26
					tip.radial_segments = 16
					_add(axis, tip, k, Vector3(0, 1.08, 0))
				else:
					var cube := BoxMesh.new()
					cube.size = Vector3.ONE * 0.13
					_add(axis, cube, k, Vector3(0, 1.02, 0))
		var center := BoxMesh.new()
		center.size = Vector3.ONE * (0.11 if md != "rotate" else 0.0)
		_add(holder, center, "xyz", Vector3.ZERO)


func _add(parent: Node3D, mesh: Mesh, key: String, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mats[key]
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func update_view(cam: Camera3D, pivot: Vector3, active: String) -> void:
	var dist := cam.global_position.distance_to(pivot)
	var s := maxf(dist * tan(deg_to_rad(cam.fov * 0.5)) * 0.2, 0.05)
	global_transform = Transform3D(axes_basis * Basis.from_scale(Vector3.ONE * s), pivot)
	for md in parts:
		parts[md].visible = md == mode
	for k in mats:
		var c: Color = COLORS[k]
		if active == k:
			c = Color(1.0, 0.85, 0.2)
		elif active != "" and k != "xyz":
			c.a = 0.35
		mats[k].albedo_color = c


func axis_vector(k: String) -> Vector3:
	match k:
		"x": return axes_basis.x.normalized()
		"y": return axes_basis.y.normalized()
		"z": return axes_basis.z.normalized()
	return Vector3.ZERO


static func _segment_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0))


# Welcher Griff liegt unter der Maus?
func handle_at(cam: Camera3D, mouse: Vector2) -> String:
	if not visible:
		return ""
	var o := global_position
	if cam.is_position_behind(o):
		return ""
	var s := global_basis.x.length()
	var so := cam.unproject_position(o)
	if mode != "rotate" and mouse.distance_to(so) < 10.0:
		return "xyz"
	var best := ""
	var best_d := 11.0
	for k in ["x", "y", "z"]:
		var dir := axis_vector(k)
		if mode == "rotate":
			var u := axis_vector("y" if k != "y" else "z")
			var w := dir.cross(u).normalized()
			var prev := Vector2.ZERO
			for i in 49:
				var a := i * TAU / 48.0
				var q := o + (u * cos(a) + w * sin(a)) * s
				if cam.is_position_behind(q):
					prev = Vector2.ZERO
					continue
				var sq := cam.unproject_position(q)
				if i > 0 and prev != Vector2.ZERO:
					var d := _segment_dist(mouse, prev, sq)
					if d < best_d:
						best_d = d
						best = k
				prev = sq
		else:
			var tip := o + dir * s * 1.18
			if cam.is_position_behind(tip):
				continue
			var d := _segment_dist(mouse, so.lerp(cam.unproject_position(tip), 0.15), cam.unproject_position(tip))
			if d < best_d:
				best_d = d
				best = k
	return best
