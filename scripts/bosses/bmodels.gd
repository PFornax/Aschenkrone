# Loader fuer assets/models/bosses.glb und Anbau an Rig-Knochen.
extends RefCounted

static var meshes: = {}

static func mesh(n: String, override: = {}) -> MeshInstance3D:
	if meshes.is_empty():
		var s = load("res://assets/models/bosses.glb").instantiate()
		for c in s.find_children("*", "MeshInstance3D", true, false):
			meshes[String(c.name)] = c.mesh
		s.free()
	var mi = MeshInstance3D.new()
	mi.mesh = meshes.get(n)
	if mi.mesh == null:
		push_warning("Bossmodell fehlt: " + n)
		mi.mesh = BoxMesh.new()
		return mi
	Lib.skin_materials(mi, override)
	mi.name = n
	return mi

# off in Metern im Modellraum der Figur (y hoch, z vorne, unskaliert)
static func attach(rig: Rig, bone: String, n: String, off: = Vector3.ZERO, scl: = 1.0, rot: = Vector3.ZERO, override: = {}) -> Node3D:
	var i = rig.skel.find_bone(bone)
	var b = BoneAttachment3D.new()
	rig.skel.add_child(b)
	b.bone_name = bone
	var mi = mesh(n, override)
	b.add_child(mi)
	var rest = rig.skel.get_bone_global_rest(i)
	mi.transform = rest.affine_inverse() * Transform3D(Basis.from_euler(rot).scaled(Vector3.ONE * scl), rest.origin + off)
	return b

static func weapon(rig: Rig, n: String, scl: = 1.0, override: = {}):
	rig.set_weapon("")
	rig.weapon = Node3D.new()
	rig.hand_r.add_child(rig.weapon)
	var mi = mesh(n, override)
	rig.weapon.add_child(mi)
	rig.weapon.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)).scaled(Vector3.ONE * scl), Vector3(-0.025, 0.085, 0.0))
	var bb = mi.get_aabb()
	rig.blade_len = bb.position.y + bb.size.y

static func offhand(rig: Rig, n: String, scl: = 1.0) -> Node3D:
	var w = Node3D.new()
	rig.hand_l.add_child(w)
	w.add_child(mesh(n))
	w.transform = Transform3D(Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)).scaled(Vector3.ONE * scl), Vector3(0.025, 0.085, 0.0))
	return w

static func starry() -> StandardMaterial3D:
	if Lib.mats.has("starry"):
		return Lib.mats["starry"]
	var n = FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = 0.09
	var g = Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 0.7))
	g.set_color(1, Color(0.02, 0.015, 0.07))
	g.set_offset(1, 0.22)
	var t = NoiseTexture2D.new()
	t.noise = n
	t.color_ramp = g
	t.seamless = true
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.01, 0.05)
	m.emission_enabled = true
	m.emission_texture = t
	m.emission = Color(0, 0, 0)
	m.emission_energy_multiplier = 2.2
	m.rim_enabled = true
	m.rim = 1.0
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 1.3
	Lib.mats["starry"] = m
	return m
