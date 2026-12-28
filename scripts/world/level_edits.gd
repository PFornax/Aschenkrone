extends RefCounted
# Hand edits on top of generated levels.
#
# The level is still built from code (Areas.build). Small changes made in the own
# level editor (level_editor.tscn) are stored separately in res://maps/<area>_edits.json:
#   moved   - objects from the generator with a new position/rotation/scale
#   removed - objects from the generator that were deleted in the editor
#   added   - assets placed in the editor (scene path + transform)
# At runtime the generated world is built first, then these changes are applied.
# A code change never overwrites the edits file.
#
# For editing, cleanup_for_editor() hides effects and runtime-only nodes that would
# only clutter the view.
#
# Every editable object (direct child of nav/ or deco/) gets a content-based key in its
# "edit_key" metadata. The key is computed from group, class, transform and mesh/shape
# data, so it stays the same between two generations of the same code.


static func edits_path(area: String) -> String:
	return "res://maps/%s_edits.json" % area


static func load_edits(area: String) -> Dictionary:
	var p = edits_path(area)
	if not FileAccess.file_exists(p):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
	if parsed is Dictionary:
		return parsed
	push_warning("Level-Änderungen nicht lesbar: " + p)
	return {}


# ---------------------------------------------------------------- Keys

static func assign_keys(w: Node) -> void:
	for group in ["nav", "deco"]:
		var root = w.get_node_or_null(group)
		if root == null:
			continue
		var counts = {}
		for c in root.get_children():
			if not (c is Node3D) or c.has_meta("edit_key"):
				continue
			# Effekte und gebündelte Meshes werden im Editor ausgeblendet;
			# sie sind nicht bearbeitbar und dürfen nicht als "gelöscht" gespeichert werden.
			if c is CPUParticles3D or c is GPUParticles3D or c is FogVolume or c is MultiMeshInstance3D:
				continue
			var sig = _signature(c, group)
			var h = sig.md5_text().substr(0, 10)
			var n: int = counts.get(h, 0) + 1
			counts[h] = n
			var suffix: String = "" if n == 1 else "#%d" % n
			c.set_meta("edit_key", "%s:%s:%s%s" % [group, c.get_class(), h, suffix])


static func _signature(n: Node3D, group: String) -> String:
	var parts = [group, n.get_class(), _rv(n.position), _rv(n.rotation), _rv(n.scale)]
	if n.get_script() != null:
		parts.append("script:" + String(n.get_script().resource_path))
	if n is MeshInstance3D:
		parts.append(_mesh_sig(n))
	elif n is StaticBody3D:
		for ch in n.get_children():
			if ch is CollisionShape3D and ch.shape != null:
				parts.append("shape:" + ch.shape.get_class() + ":" + _shape_sig(ch.shape))
			elif ch is MeshInstance3D:
				parts.append(_mesh_sig(ch))
	elif n is OmniLight3D:
		parts.append("light:%.2f,%.2f,%.2f:%.2f" % [n.light_color.r, n.light_color.g, n.light_color.b, n.omni_range])
	elif n is Light3D:
		parts.append("light:" + n.get_class())
	else:
		var ms = n.find_children("*", "MeshInstance3D", true, false)
		if not ms.is_empty():
			parts.append(_mesh_sig(ms[0]))
	return "|".join(parts)


static func _shape_sig(sh: Shape3D) -> String:
	if sh is BoxShape3D:
		return _rv(sh.size)
	if sh is CylinderShape3D:
		return "%.3f,%.3f" % [sh.radius, sh.height]
	if sh is SphereShape3D:
		return "%.3f" % sh.radius
	if sh is CapsuleShape3D:
		return "%.3f,%.3f" % [sh.radius, sh.height]
	return sh.get_class()


static func _mesh_sig(mi: MeshInstance3D) -> String:
	var s = "mesh:" + _mesh_res_sig(mi.mesh)
	s += "|mat:" + _mat_sig(mi.material_override)
	for i in mi.get_surface_override_material_count():
		s += "|ov%d:" % i + _mat_sig(mi.get_surface_override_material(i))
	return s


static func _mesh_res_sig(mesh) -> String:
	if mesh == null:
		return "null"
	if mesh.resource_path != "":
		return mesh.resource_path
	var s = mesh.get_class() + ":" + _rv(mesh.get_aabb().size)
	if mesh is PrimitiveMesh:
		s += ":" + _mat_sig(mesh.material)
	if mesh.get_surface_count() > 0:
		s += ":" + _mat_sig(mesh.surface_get_material(0))
	return s


static func _mat_sig(mat) -> String:
	if mat == null:
		return "null"
	if mat is Material and mat.resource_path != "":
		return mat.resource_path
	if mat is ShaderMaterial:
		return "shader:" + (mat.shader.resource_path if mat.shader != null else "")
	if mat is BaseMaterial3D:
		var t = mat.albedo_texture
		return "std:%s:%s:%s" % [t.resource_path if t != null else "", mat.albedo_color.to_html(), _rv(mat.uv1_scale)]
	return mat.get_class()


static func _rv(v: Vector3) -> String:
	return "%.2f,%.2f,%.2f" % [v.x, v.y, v.z]


static func _v(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func _arr(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


# ---------------------------------------------------------------- Editor view

static func cleanup_for_editor(w: Node) -> void:
	# No fog/volumetric fog in the editor view; the game adds its own atmosphere.
	var we = w.get_node_or_null("WorldEnvironment")
	if we != null and we is WorldEnvironment and we.environment != null:
		var env: Environment = we.environment.duplicate()
		env.fog_enabled = false
		env.volumetric_fog_enabled = false
		env.ssr_enabled = false
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.glow_enabled = false
		we.environment = env
	# Remove effects and runtime-only nodes that only clutter the editor.
	var drop = []
	for n in w.find_children("*", "", true, false):
		if n is FogVolume or n is CPUParticles3D or n is GPUParticles3D or n is MultiMeshInstance3D:
			drop.append(n)
	for n in drop:
		if is_instance_valid(n) and n.get_parent() != null:
			n.get_parent().remove_child(n)
			n.free()
	for c in w.get_children():
		var nm = String(c.name)
		if nm == "Weather" or nm == "gfx":
			w.remove_child(c)
			c.free()
		elif c is Node3D and nm not in ["nav", "deco", "WorldEnvironment", "Sun"]:
			# gameplay nodes (interactables, gates, bonfires ...) are not editable here
			c.visible = false
	# Collision helpers and collision-only bodies are hidden.
	for cs in w.find_children("*", "CollisionShape3D", true, false):
		cs.visible = false
	for sb in w.find_children("*", "StaticBody3D", true, false):
		if not _has_visual(sb):
			sb.visible = false
	# Empty wrapper nodes (carved or meshless boxes) are hidden.
	for group in ["nav", "deco"]:
		var root = w.get_node_or_null(group)
		if root == null:
			continue
		for c in root.get_children():
			if c is Node3D and c.visible and not _has_visual(c) and not (c is Light3D):
				c.visible = false
	# Readable names instead of @MeshInstance3D@123.
	var counters = {}
	for n in w.find_children("*", "", true, false):
		if String(n.name).begins_with("@"):
			var base = _nice_name(n)
			var i: int = counters.get(base, 0) + 1
			counters[base] = i
			n.name = "%s_%04d" % [base, i]


static func _nice_name(n: Node) -> String:
	if n is StaticBody3D:
		return "body"
	if n is MeshInstance3D:
		return "mesh"
	if n is CollisionShape3D:
		return "col"
	if n is OmniLight3D:
		return "light"
	if n is Node3D:
		return "grp"
	return String(n.get_class()).to_lower()


static func _has_visual(n: Node) -> bool:
	if n is VisualInstance3D:
		return true
	return not n.find_children("*", "VisualInstance3D", true, false).is_empty()


# ---------------------------------------------------------------- Diff / save

# Save the changes of a world that is open in the level editor (built with
# Areas.build_edit_base and already changed by the user).
static func save_edits_from_world(area: String, world: Node) -> bool:
	return _write_edits(area, world)

static func _write_edits(area: String, edited: Node) -> bool:
	var base = Areas.build_unedited_base(area)
	var base_map = _node_map(base)
	var edit_map = {}
	var added = []
	_collect_edited(edited, edit_map, added)
	var data = {"version": 1, "area": area, "moved": {}, "removed": [], "added": []}
	for key in base_map:
		var b: Node3D = base_map[key]
		if not edit_map.has(key):
			data["removed"].append(key)
			continue
		var n: Node3D = edit_map[key]
		var m = {}
		if b.position.distance_to(n.position) > 0.001:
			m["p"] = _arr(n.position)
		var qa = b.transform.basis.orthonormalized().get_rotation_quaternion()
		var qb = n.transform.basis.orthonormalized().get_rotation_quaternion()
		if qa.angle_to(qb) > 0.002:
			m["r"] = _arr(n.rotation)
		if b.scale.distance_to(n.scale) > 0.001:
			m["s"] = _arr(n.scale)
		if not m.is_empty():
			data["moved"][key] = m
	for n in added:
		var meta = n.get_meta("edit_added")
		if not (meta is Dictionary) or String(meta.get("scene", "")) == "":
			continue
		data["added"].append({
			"scene": String(meta.get("scene", "")),
			"child": String(meta.get("child", "")),
			"p": _arr(n.position),
			"r": _arr(n.rotation),
			"s": _arr(n.scale),
		})
	var f = FileAccess.open(edits_path(area), FileAccess.WRITE)
	if f == null:
		push_error("Kann %s nicht schreiben" % edits_path(area))
		base.free()
		return false
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	print("EDIT_SAVED: %s (moved=%d, removed=%d, added=%d)" % [area, data["moved"].size(), data["removed"].size(), data["added"].size()])
	base.free()
	return true


static func _node_map(w: Node) -> Dictionary:
	var out = {}
	for group in ["nav", "deco"]:
		var root = w.get_node_or_null(group)
		if root == null:
			continue
		for c in root.get_children():
			if c is Node3D and c.has_meta("edit_key"):
				out[String(c.get_meta("edit_key"))] = c
	return out


static func _collect_edited(node: Node, map: Dictionary, added: Array) -> void:
	if node != null and node != node.get_parent():
		if node is Node3D and node.has_meta("edit_key"):
			var k = String(node.get_meta("edit_key"))
			if not map.has(k):
				map[k] = node
		if node.has_meta("edit_added"):
			added.append(node)
	for c in node.get_children():
		_collect_edited(c, map, added)


# ---------------------------------------------------------------- Runtime apply

static func apply(w: Node, area: String = "") -> void:
	if area == "":
		area = String(w.get("area"))
	var data = load_edits(area)
	if data.is_empty():
		return
	var map = _node_map(w)
	for key in data.get("removed", []):
		if map.has(key):
			var n: Node = map[key]
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
			map.erase(key)
	for key in data.get("moved", {}):
		if not map.has(key):
			push_warning("Level-Änderung: Objekt nicht gefunden (%s)" % key)
			continue
		var m: Dictionary = data["moved"][key]
		var n: Node3D = map[key]
		if m.has("p"):
			n.position = _v(m["p"])
		if m.has("r"):
			n.rotation = _v(m["r"])
		if m.has("s"):
			n.scale = _v(m["s"])
	var deco = w.get_node_or_null("deco")
	if deco == null:
		return
	for a in data.get("added", []):
		if not (a is Dictionary):
			continue
		var scene_path = String(a.get("scene", ""))
		var child = String(a.get("child", ""))
		var n = make_asset(scene_path, child)
		if n == null:
			push_warning("Level-Änderung: Asset nicht gefunden (%s)" % scene_path)
			continue
		n.set_meta("edit_added", {"scene": scene_path, "child": child})
		deco.add_child(n)
		n.position = _v(a.get("p", [0, 0, 0]))
		n.rotation = _v(a.get("r", [0, 0, 0]))
		n.scale = _v(a.get("s", [1, 1, 1]))


static func make_asset(scene_path: String, child: String) -> Node3D:
	if scene_path == "" or not ResourceLoader.exists(scene_path):
		return null
	var ps = load(scene_path) as PackedScene
	if ps == null:
		return null
	var src = ps.instantiate()
	var node: Node = null
	if child != "":
		for c in src.get_children():
			if String(c.name) == child:
				node = c
				break
	else:
		node = src
	if node == null:
		src.free()
		return null
	if node == src:
		src = null
	elif node is MeshInstance3D:
		var mi = MeshInstance3D.new()
		mi.mesh = node.mesh
		mi.material_override = node.material_override
		for i in node.get_surface_override_material_count():
			mi.set_surface_override_material(i, node.get_surface_override_material(i))
		mi.cast_shadow = node.cast_shadow
		mi.gi_mode = node.gi_mode
		mi.name = String(node.name)
		src.free()
		node = mi
	else:
		node.get_parent().remove_child(node)
		src.free()
	if not (node is Node3D):
		node.free()
		return null
	return node
