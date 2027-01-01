extends RefCounted
# Änderungen aus dem Level-Editor (level_editor.tscn) über den erzeugten Gebieten.
#
# Die Gebiete werden weiter aus Code gebaut. maps/<gebiet>_edits.json legt darüber:
#   moved, removed     - Objekte aus dem Generator verschoben / gelöscht
#   added              - neu gesetzte Assets und Grundformen
#   mats, hitbox       - geänderte Materialien und Kollisionen
#   overrides,
#   removed_entities   - geänderte / gelöschte Spielobjekte aus dem Code (Gegner, Truhen ...)
#   entities           - neu gesetzte Spielobjekte
#   env, cutscenes     - Himmel, Licht, Wetter; eigene Kamerafahrten
#   groups             - Gruppen (nur für den Editor)
# Ein Codeänderung überschreibt diese Datei nicht.
#
# Jedes bearbeitbare Objekt (direkte Kinder von nav/ und deco/) bekommt im Meta-Feld
# "edit_key" eine inhaltsbasierte Kennung aus Gruppe, Klasse, Lage und Mesh-/Formdaten.


# Koop-Gast: Karten des Gastgebers (Dateiname -> JSON), vom Netzwerk gefüllt
static var host_maps := {}


static func edits_path(area: String) -> String:
	return "res://maps/%s_edits.json" % area


static func load_edits(area: String) -> Dictionary:
	# Testspiel aus dem Editor: der ungespeicherte Stand
	if G.editor_test.get("area", "") == area and G.editor_test.has("data"):
		return G.editor_test.data.duplicate(true)
	var p = edits_path(area)
	var text := ""
	if Net.is_client():
		text = String(host_maps.get(p.get_file(), "{}"))
	elif FileAccess.file_exists(p):
		text = FileAccess.get_file_as_string(p)
	else:
		return {}
	var parsed = JSON.parse_string(text)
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
			if not (c is Node3D) or c.has_meta("edit_key") or c.has_meta("ent"):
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
			# Unter dem Fels-Halter ("felsen", das ist der Elternteil aller Geländefelsen) bekommt
			# jeder einzelne Fels eine eigene Kennung, damit er im Editor einzeln wählbar ist.
			if String(c.name) == "felsen":
				_assign_rock_keys(c)


static func _assign_rock_keys(holder: Node3D) -> void:
	var pkey := String(holder.get_meta("edit_key", ""))
	var counts := {}
	var i := 0
	for ch in holder.get_children():
		if not (ch is MeshInstance3D) or ch.has_meta("edit_key"):
			continue
		i += 1
		var sig = _signature(ch, "fels") + "|" + pkey
		var h = sig.md5_text().substr(0, 10)
		var n: int = counts.get(h, 0) + 1
		counts[h] = n
		ch.set_meta("edit_key", "fels:MeshInstance3D:%s%s" % [h, "" if n == 1 else "#%d" % n])
		ch.set_meta("edit_parent", pkey)
		ch.set_meta("edit_name", "Fels %d" % i)


# Alle bearbeitbaren Knoten unter nav/ oder deco/: direkte Kinder und einzelne Felsen
static func edit_nodes(root: Node) -> Array:
	var out: Array = []
	if root == null:
		return out
	for c in root.get_children():
		if not (c is Node3D):
			continue
		if c.has_meta("edit_key"):
			out.append(c)
		for ch in c.get_children():
			if ch is Node3D and ch.has_meta("edit_key"):
				out.append(ch)
	return out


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


static func _node_map(w: Node) -> Dictionary:
	var out = {}
	for group in ["nav", "deco"]:
		for c in edit_nodes(w.get_node_or_null(group)):
			out[String(c.get_meta("edit_key"))] = c
	return out


# ---------------------------------------------------------------- Werte für Gegner und Bosse

static func tune(d: Dictionary, over: Dictionary) -> void:
	for k in ["name", "hp", "runes"]:
		if over.has(k):
			d[k] = over[k]
	if over.has("name") and d.has("title"):
		d.title = over.name
	if over.has("size"):
		var f := float(over.size)
		d["scale"] = float(d.get("scale", 1.0)) * f
		d["radius"] = float(d.get("radius", 0.42)) * f
		d["height"] = float(d.get("height", 1.8)) * f
	if over.has("dmg"):
		for a in d.get("attacks", []):
			for k in ["dmg", "pdmg"]:
				if a.has(k):
					a[k] = float(a[k]) * float(over.dmg)
	if over.has("loot"):
		d["loot"] = over.loot


static func tune_enemy(e: Enemy, over: Dictionary) -> void:
	if not over.is_empty():
		tune(e.d, over)


# ---------------------------------------------------------------- Runtime apply

static func apply(w: Node, area: String = "") -> void:
	var data: Dictionary = w.edits
	if data.is_empty():
		return
	var map = _node_map(w)
	var copies := {}
	for a in data.get("added", []):
		if a is Dictionary and String(a.get("source", "")) != "":
			copies[String(a.get("id", ""))] = make_object(a, w)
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
	for key in data.get("mats", {}):
		if map.has(key):
			MatLib.apply(map[key], data["mats"][key])
	for key in data.get("hitbox", {}):
		if map.has(key):
			set_hitbox(map[key], data["hitbox"][key])
	for a in data.get("added", []):
		if a is Dictionary:
			add_object(w, a, copies.get(String(a.get("id", ""))))


static func add_object(w: Node, a: Dictionary, copy: Node3D = null) -> void:
	var n := copy if copy != null else make_object(a, w)
	if n == null:
		push_warning("Level-Änderung: Objekt nicht ladbar (%s)" % str(a.get("scene", a.get("shape", ""))))
		return
	# Nur in einer Bossphase sichtbare Objekte kommen in eine eigene Kiste
	var tag := String(a.get("phase", ""))
	var home: Node = w.deco if tag == "" else w.phase_box(tag)
	n.set_meta("edit_id", String(a.get("id", "")))
	home.add_child(n)
	n.position = _v(a.get("p", [0, 0, 0]))
	n.rotation = _v(a.get("r", [0, 0, 0]))
	n.scale = _v(a.get("s", [1, 1, 1]))
	var mat: Dictionary = data_mat(w, a)
	if not mat.is_empty():
		MatLib.apply(n, mat)
	var mode := String(a.get("collision", "none"))
	if mode != "none":
		var body := make_body(n, mode, a.get("hitbox", {}))
		if body:
			(w.nav if tag == "" else home).add_child(body)


static func data_mat(w: Node, a: Dictionary) -> Dictionary:
	return w.edits.get("mats", {}).get(String(a.get("id", "")), {})


static func local_aabb(n: Node3D) -> AABB:
	var out := AABB()
	var has := false
	for mi: MeshInstance3D in MatLib.meshes_of(n):
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != n and p != null:
			if p is Node3D:
				xf = p.transform * xf
			p = p.get_parent()
		var bb: AABB = xf * mi.mesh.get_aabb()
		out = out.merge(bb) if has else bb
		has = true
	return out


# Eigener Körper für ein gesetztes Objekt (Physikkörper dürfen nicht skaliert werden)
static func make_body(n: Node3D, mode: String, hit: Dictionary) -> StaticBody3D:
	var body := StaticBody3D.new()
	var basis := n.transform.basis
	var s := basis.get_scale()
	body.transform = Transform3D(basis.orthonormalized(), n.position)
	var cs := CollisionShape3D.new()
	if mode == "mesh":
		var faces := PackedVector3Array()
		for mi: MeshInstance3D in MatLib.meshes_of(n):
			if mi.mesh == null:
				continue
			var xf := Transform3D.IDENTITY
			var p: Node = mi
			while p != n and p != null:
				if p is Node3D:
					xf = p.transform * xf
				p = p.get_parent()
			for v in mi.mesh.get_faces():
				faces.append((xf * v) * s)
		if faces.is_empty():
			body.free()
			return null
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(faces)
		cs.shape = sh
	else:
		var bb := local_aabb(n)
		var size: Vector3 = LevelContent.v3(hit.get("size"), bb.size)
		var off: Vector3 = LevelContent.v3(hit.get("off"), bb.get_center())
		var box := BoxShape3D.new()
		box.size = (size * s).abs().max(Vector3(0.02, 0.02, 0.02))
		cs.shape = box
		cs.position = off * s
	body.add_child(cs)
	return body


# Kollision eines Objekts aus dem Generator ändern: {size, off} oder {none: true}
static func set_hitbox(n: Node3D, hit: Dictionary) -> void:
	for cs in n.find_children("*", "CollisionShape3D", true, false):
		if hit.get("none", false):
			cs.disabled = true
		elif cs.shape is BoxShape3D:
			var box := BoxShape3D.new()
			box.size = _v(hit.get("size", _arr(cs.shape.size)))
			cs.shape = box
			cs.position = _v(hit.get("off", _arr(cs.position)))


# w wird nur für Kopien von Gebietsobjekten gebraucht (Feld "source" = edit_key)
static func make_object(a: Dictionary, w: Node = null) -> Node3D:
	if String(a.get("shape", "")) != "":
		return make_shape(String(a.shape))
	if w != null and String(a.get("source", "")) != "":
		var copy := copy_of(w, String(a.source))
		if copy != null:
			return copy
	return make_asset(String(a.get("scene", "")), String(a.get("child", "")))


# Exakte Kopie eines Gebietsobjekts samt Materialien und Kollision
static func copy_of(w: Node, key: String) -> Node3D:
	var src: Node3D = null
	for group in ["nav", "deco"]:
		var root = w.get_node_or_null(group)
		if root == null:
			continue
		for c in edit_nodes(root):
			if String(c.get_meta("edit_key")) == key:
				src = c
	if src == null:
		return null
	var n: Node3D = src.duplicate()
	n.remove_meta("edit_key")
	n.remove_meta("edit_parent")
	n.remove_meta("edit_name")
	n.transform = Transform3D.IDENTITY
	n.visible = true
	for mi in MatLib.meshes_of(n):
		if mi.has_meta("orig_mat"):
			mi.material_override = mi.get_meta("orig_mat")
			mi.remove_meta("orig_mat")
	return n


# Die Modelle tragen nur Platzhalter-Materialien; das Spiel ersetzt sie beim Laden.
static func dress(n: Node, path: String) -> void:
	if path.begins_with("res://assets/dungeon/"):
		World._age(n)
		return
	if not path.begins_with("res://assets/models/") or path.contains("/glutmal/"):
		return
	for mi: MeshInstance3D in MatLib.meshes_of(n):
		if mi.mesh != null and mi.material_override == null and mi.skin == null:
			Lib.skin_materials(mi)


static func make_shape(kind: String) -> Node3D:
	var mesh: Mesh
	match kind:
		"box":
			mesh = BoxMesh.new()
		"sphere":
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			mesh = s
		"plane":
			var p := PlaneMesh.new()
			p.size = Vector2(1, 1)
			mesh = p
		"cylinder", "cone":
			var c := CylinderMesh.new()
			c.top_radius = 0.0 if kind == "cone" else 0.5
			c.bottom_radius = 0.5
			c.height = 1.0
			mesh = c
		"torus":
			var t := TorusMesh.new()
			t.inner_radius = 0.3
			t.outer_radius = 0.5
			mesh = t
		_:
			return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Lib.world("stone")
	mi.name = kind
	return mi


static func make_asset(scene_path: String, child: String) -> Node3D:
	if scene_path == "":
		return null
	var src := LevelContent.load_scene(scene_path)
	if src == null:
		return null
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
	dress(node, scene_path)
	return node


# ---------------------------------------------------------------- Spielobjekte

# Selbst gesetztes Spielobjekt über die gleichen Fabriken erzeugen wie im Gebietscode
static func spawn_entity(w: Node, e: Dictionary) -> void:
	var type := String(e.get("type", ""))
	var id := String(e.get("id", ""))
	var p := _v(e.get("p", [0, 0, 0]))
	var yaw: float = LevelContent.v3(e.get("r", [0, 0, 0])).y
	var props: Dictionary = e.get("props", {})
	var first: Dictionary = (props.get("items", []) as Array).front() if not (props.get("items", []) as Array).is_empty() else {"kind": "runes", "value": 100}
	w.forced = e
	match type:
		"enemy":
			w.enemy(String(props.get("kind", "hollow")), p, yaw)
		"bonfire":
			w.bonfire(id, p, String(props.get("title", "Glutmal")))
		"wall":
			w.blocker(p, LevelContent.v3(props.get("size"), Vector3(4, 3, 0.5)), yaw)
		"hint":
			w.hint(p, float(props.get("radius", 4.0)), String(props.get("text", "")))
		"inspect":
			w.locked_hint(id, p, String(props.get("prompt", "Untersuchen")), String(props.get("text", "")))
		"illusion":
			w.illusory_wall(id, p, LevelContent.v3(props.get("size"), Vector3(4, 4, 0.6)), String(props.get("mat", "brick")))
		"torch":
			var mark: Array = w._mark()
			var r: Dictionary = w._ent("torch", id, p, yaw, {"kind": String(props.get("kind", "torch"))})
			match String(props.get("kind", "torch")):
				"brazier":
					w.brazier(r.p)
				"lantern":
					w.lantern(r.p)
				_:
					w.torch(r.p)
			w._capture(r.key, mark)
		"tablet":
			w.tablet(p, yaw, String(props.get("title", "Steintafel")), Array(String(props.get("text", "")).split("\n", false)), id)
		"item":
			w.item(id, p, String(first.kind), first.get("value", 1), "")
		"chest":
			w.chest(id, p, yaw, String(first.kind), first.get("value", 1), "")
		"npc":
			w.npc(id, p, yaw, String(props.get("look", "lenz")))
		"boss":
			var radius := float(props.get("radius", 14.0))
			var basis := Basis(Vector3.UP, yaw)
			w.fog(p + basis * Vector3(0, 0, -radius), 7.6, String(props.get("boss", "wendel")), p, p, radius)
		"door":
			w.barrier(id, p, yaw, float(props.get("width", 4.0)), float(props.get("height", 4.0)), String(props.get("look", "gitter")))
		"lever":
			w.lever(id, p, String(props.get("msg", "")), String(props.get("prompt", "Hebel ziehen")), String(props.get("look", "hebel")))
		"teleport", "event":
			if not w.editor:
				var v := LevelVolume.new()
				v.setup(w, id, type, props)
				v.position = p
				v.rotation.y = yaw
				w.add_child(v)
			if type == "teleport":
				w.spawns["tp:" + id] = [p - Vector3(0, LevelContent.v3(props.get("size"), Vector3(2, 2, 2)).y * 0.5 - 0.1, 0), yaw]
		"light":
			if not w.editor:
				var l := OmniLight3D.new()
				l.light_color = Color.from_string(String(props.get("color", "")), Color(1.0, 0.75, 0.45))
				l.light_energy = float(props.get("energy", 2.0))
				l.omni_range = float(props.get("range", 8.0))
				l.position = p
				w.deco.add_child(l)
	w.forced = {}


static func spawn_entities(w: Node) -> void:
	for tag in w.phase_boxes:
		w.show_phase(tag.get_slice(":", 0), 1)
	for e in w.edits.get("entities", []):
		spawn_entity(w, e)


static func _has_visual(n: Node) -> bool:
	if n is VisualInstance3D:
		return true
	return not n.find_children("*", "VisualInstance3D", true, false).is_empty()
