extends RefCounted
const Lang = preload("res://scripts/editor/ed_lang.gd")
# 3D-Darstellung der Datensätze im Editor und Vorschaubilder.
# entry: {roots: [Node3D], rel: [Transform3D], sig: String, bounds: AABB|null, own: bool}

const LevelEdits = preload("res://scripts/world/level_edits.gd")
const Doc = preload("res://scripts/editor/ed_doc.gd")
const REBUILD_PROPS = {
	"enemy": ["kind", "size"], "boss": ["boss", "size"], "npc": ["look", "scale", "name"],
	"teleport": ["size"], "event": ["size"], "light": ["color", "energy", "range"],
	"door": ["width", "height", "look"], "lever": ["look"], "bonfire": [], "tablet": [], "wall": ["size"], "illusion": ["size", "mat"], "torch": ["kind"], "hint": ["radius"], "inspect": [], "passage": ["size", "area"], "keyitem": [], "keyhole": [], "puzzle": [], "chest": [], "item": [],
}

const MARKERS = ["wall", "hint", "inspect", "passage", "keyitem", "keyhole"]

var world: World
var entries: Dictionary = {}	# id -> entry
var root: Node3D				# eigene Darstellungen (nicht Teil der Welt-Bündel)


func setup(w: World) -> void:
	world = w
	entries.clear()
	root = Node3D.new()
	root.name = "editor_visuals"
	w.add_child(root)


# Knoten des Generators den Datensätzen zuordnen
func adopt(doc) -> void:
	for grp in ["nav", "deco"]:
		for c in world.get_node(grp).get_children():
			if c is Node3D and c.has_meta("edit_key"):
				var id := String(c.get_meta("edit_key"))
				if doc.base.has(id):
					_entry(id, [c], doc.base[id], "")
	for key in world.ents:
		var nodes: Array = world.ents[key].nodes
		# Unsichtbares bekommt eine eigene Darstellung
		if world.ents[key].type in MARKERS:
			for n in nodes:
				n.visible = false
			continue
		if not nodes.is_empty() and doc.base.has(key):
			_entry(key, nodes, doc.base[key], _sig(doc.base[key]))


func _entry(id: String, nodes: Array, rec: Dictionary, sig: String, own := false) -> void:
	var inv: Transform3D = Doc.xform(rec).affine_inverse()
	var rel: Array = []
	var vis: Array = []
	for n in nodes:
		rel.append(inv * n.transform)
		vis.append(n.visible)
	entries[id] = {"roots": nodes, "rel": rel, "vis": vis, "sig": sig, "own": own}


func _sig(rec: Dictionary) -> String:
	if rec.kind != "ent":
		var mesh_sig := ""
		if rec.get("mesh", {}) is Dictionary and not (rec.get("mesh", {}) as Dictionary).is_empty():
			mesh_sig = "|m%d" % int(rec.mesh.get("ver", 0))
		return String(rec.get("scene", "")) + String(rec.get("child", "")) + String(rec.get("shape", "")) + String(rec.get("source", "")) + mesh_sig
	var s := String(rec.type)
	for k in REBUILD_PROPS.get(rec.type, []):
		s += "|" + str(rec.props.get(k, ""))
	return s


func _free_entry(id: String) -> void:
	if not entries.has(id):
		return
	for n in entries[id].roots:
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.queue_free()
	entries.erase(id)


func sync(doc, id: String) -> void:
	if not doc.alive(id):
		if entries.has(id):
			for n in entries[id].roots:
				if is_instance_valid(n):
					n.visible = false
			entries[id]["hidden"] = true
			if doc.recs.get(id) == null and entries[id].own:
				_free_entry(id)
		return
	var rec: Dictionary = doc.recs[id]
	var e = entries.get(id)
	var sig := _sig(rec)
	var needs_build: bool = e == null
	if e != null and rec.kind != "obj" and e.sig != sig:
		needs_build = true
	if needs_build:
		_free_entry(id)
		_build(rec)
		e = entries.get(id)
		if e == null:
			return
	var xf: Transform3D = Doc.xform(rec)
	for i in e.roots.size():
		var n: Node3D = e.roots[i]
		if not is_instance_valid(n):
			continue
		n.transform = xf * e.rel[i]
		if e.get("hidden", false) or needs_build:
			n.visible = e.vis[i]
	e.erase("hidden")
	if rec.kind != "ent":
		for n in e.roots:
			MatLib.apply(n, rec.mat)


func _build(rec: Dictionary) -> void:
	var id: String = rec.id
	var node: Node3D = null
	match rec.kind:
		"add":
			node = LevelEdits.make_object(rec, world)
		"obj":
			return
		"ent":
			match rec.type:
				"bonfire", "chest", "door", "lever", "tablet", "illusion", "torch":
					_build_real(rec)
					return
				_:
					node = make_entity(rec.type, rec.props)
	if node == null:
		node = _marker(Color.MAGENTA, 0.4)
	root.add_child(node)
	entries[id] = {"roots": [node], "rel": [Transform3D.IDENTITY], "vis": [true], "sig": _sig(rec), "own": true}
	_play_idle(node)
	_freeze(node)


# Glutmal, Truhe, Tür und Hebel entstehen über dieselben Fabriken wie im Spiel
func _build_real(rec: Dictionary) -> void:
	var tmp := "preview%d" % Time.get_ticks_usec()
	var p: Vector3 = rec.p
	LevelEdits.spawn_entity(world, {"id": tmp, "type": rec.type, "p": [p.x, p.y, p.z], "r": [0, rec.r.y, 0], "props": rec.props})
	var key := "%s:%s" % [rec.type, tmp]
	if not world.ents.has(key):
		return
	var nodes: Array = world.ents[key].nodes
	world.ents.erase(key)
	world.bonfire_nodes.erase(tmp)
	world.spawns.erase(tmp)
	var made := rec.duplicate()
	made.r = Vector3(0, rec.r.y, 0)
	made.s = Vector3.ONE
	_entry(rec.id, nodes, made, _sig(rec), true)
	for n in nodes:
		_freeze(n)


static func _freeze(n: Node) -> void:
	if not (n is AnimationPlayer):
		n.set_process(false)
		n.set_physics_process(false)
	for c in n.get_children():
		_freeze(c)


static func _play_idle(node: Node3D) -> void:
	if node.has_meta("rig"):
		var rig = node.get_meta("rig")
		if is_instance_valid(rig):
			rig.play(String(node.get_meta("idle", "Idle")), 0.0)


static func _marker(col: Color, r: float) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	mi.material_override = m
	mi.position.y = r
	n.add_child(mi)
	return n


static func _volume(size: Vector3, col: Color) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, 0.16)
	mi.material_override = m
	mi.set_meta("volume", true)
	n.add_child(mi)
	return n


static func enemy_data(type: String, props: Dictionary) -> Dictionary:
	var d: Dictionary = {}
	if type == "boss":
		var bid := String(props.get("boss", "wendel"))
		if Boss.KITS.has(bid):
			d = {"runes": 0, "idle": "Sword_Idle", "weapon": "", "scale": 1.0, "radius": 0.6, "height": 2.2}
			d.merge(Boss.KITS[bid].new().stats(), true)
	else:
		d = EnemyData.get_type(String(props.get("kind", "hollow")))
	if not d.is_empty() and props.has("size"):
		LevelEdits.tune(d, {"size": props.size})
	return d


static func make_actor(d: Dictionary) -> Node3D:
	var holder := Node3D.new()
	if d.is_empty() or not (d.has("outfit") or d.get("dog", false) or d.get("dragon", false)):
		var m := _marker(Color(0.8, 0.2, 0.2), float(d.get("radius", 0.5)))
		holder.add_child(m)
		return holder
	var e: Enemy = DogEnemy.new() if d.get("dog", false) else Enemy.new()
	e.d = d
	e.scl = d.get("scale", 1.0)
	e._build_visual()
	var rig: Node = e.rig
	if rig != null and rig.get_parent() == e:
		e.remove_child(rig)
		holder.add_child(rig)
		holder.set_meta("rig", rig)
		holder.set_meta("idle", d.get("idle", "Idle"))
	e.free()
	return holder


static func make_entity(type: String, props: Dictionary) -> Node3D:
	if type in ["illusion", "torch"]:
		# nur für Vorschaubilder; in der Karte entstehen sie über die Spielfabriken
		if type == "illusion":
			var box := _volume(Vector3(3, 3, 0.5), Color(0.8, 0.8, 1.0))
			return box
		return _marker(Color(1.0, 0.6, 0.2), 0.3)
	var holder: Node3D
	var title := ""
	var height := 2.0
	match type:
		"enemy", "boss":
			var d := enemy_data(type, props)
			holder = make_actor(d)
			height = float(d.get("height", 1.8)) * 1.1
			title = String(props.get("name", Boss.info(String(props.get("boss", ""))).get("name", "Boss") if type == "boss" else d.get("name", props.get("kind", "?"))))
			holder.set_meta("capsule", Vector2(float(d.get("radius", 0.42)), float(d.get("height", 1.8))))
		"npc":
			var look: Dictionary = Npc.LOOK.get(String(props.get("look", "lenz")), Npc.LOOK["lenz"])
			holder = Node3D.new()
			var rig := Rig.new(look.get("female", false))
			holder.add_child(rig)
			var scl := float(props.get("scale", look.get("scale", 1.0)))
			rig.scale = Vector3.ONE * scl
			rig.outfit(Npc.outfit_of(look), look.get("override", {}), Lib.named(look.body))
			rig.set_weapon(look.get("weapon", ""))
			holder.set_meta("rig", rig)
			holder.set_meta("idle", look.anim)
			height = 2.1 * scl
			title = String(props.get("name", look.name))
			holder.set_meta("capsule", Vector2(0.4, 1.7 * scl))
		"item":
			holder = _marker(Color(0.65, 0.82, 1.0), 0.14)
			var l := OmniLight3D.new()
			l.light_color = Color(0.6, 0.8, 1.0)
			l.light_energy = 0.9
			l.omni_range = 3.0
			l.position.y = 0.5
			holder.add_child(l)
			height = 0.7
			var items: Array = props.get("items", [])
			title = LevelContent.item_label(items[0]) if not items.is_empty() else "Item"
		"teleport", "event":
			var size := LevelContent.v3(props.get("size"), Vector3(2, 2, 2))
			holder = _volume(size, Color(0.2, 0.9, 1.0) if type == "teleport" else Color(1.0, 0.62, 0.15))
			height = size.y * 0.5 + 0.2
			title = "Teleporter" if type == "teleport" else "Event"
		"wall":
			var wsize := LevelContent.v3(props.get("size"), Vector3(4, 3, 0.5))
			holder = _volume(wsize, Color(1.0, 0.25, 0.3))
			height = wsize.y * 0.5 + 0.2
			title = "Unsichtbare Wand"
		"passage":
			var psize := LevelContent.v3(props.get("size"), Vector3(2, 6, 6))
			holder = _volume(psize, Color(0.3, 1.0, 0.45))
			height = psize.y * 0.5 + 0.2
			title = Lang.t("Durchgang → %s") % LevelContent.area_name(String(props.get("area", "")))
		"hint":
			var rad := float(props.get("radius", 4.0))
			holder = _volume(Vector3(rad * 1.4, 2.0, rad * 1.4), Color(0.6, 0.5, 1.0))
			height = 1.2
			title = "Hinweis"
		"inspect", "keyitem", "keyhole":
			holder = _marker(Color(1.0, 0.85, 0.3), 0.16)
			height = 0.6
			title = {"inspect": "Untersuchen", "keyitem": "Schlüssel", "keyhole": "Schloss"}[type]
		"light":
			var col := Color.from_string(String(props.get("color", "")), Color(1.0, 0.75, 0.45))
			holder = _marker(col, 0.12)
			holder.get_child(0).position.y = 0.0
			var l := OmniLight3D.new()
			l.light_color = col
			l.light_energy = float(props.get("energy", 2.0))
			l.omni_range = float(props.get("range", 8.0))
			holder.add_child(l)
			height = 0.3
			title = "Licht"
		_:
			holder = _marker(Color.MAGENTA, 0.3)
	var tag := Label3D.new()
	tag.text = Lang.t(title)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.fixed_size = true
	tag.pixel_size = 0.0011
	tag.font = LevelContent.load_font("res://assets/fonts/editor/Inter.ttf")
	tag.font_size = 14
	tag.outline_size = 6
	tag.position.y = height
	tag.set_meta("tag", true)
	holder.add_child(tag)
	return holder


# ---------------------------------------------------------------- Vorschaubilder

# Kleine eigene Bühne; queue wird nacheinander abgearbeitet
class Thumbs extends Node:
	var view: SubViewport
	var cam: Camera3D
	var holder: Node3D
	var cache: Dictionary = {}
	var queue: Array = []	# [key, Callable -> Node3D, Array von Rückrufen]
	var busy := false

	func _ready():
		view = SubViewport.new()
		view.size = Vector2i(192, 192)
		view.own_world_3d = true
		view.transparent_bg = false
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(view)
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("24262d")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.75, 0.77, 0.82)
		env.ambient_light_energy = 0.7
		var we := WorldEnvironment.new()
		we.environment = env
		view.add_child(we)
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.8, 0.7, 0)
		sun.light_energy = 1.3
		view.add_child(sun)
		cam = Camera3D.new()
		cam.fov = 35.0
		view.add_child(cam)

	func request(key: String, make: Callable, done: Callable) -> void:
		if cache.has(key):
			done.call(cache[key])
			return
		for q in queue:
			if q[0] == key:
				q[2].append(done)
				return
		queue.append([key, make, [done]])

	func _process(_d):
		if not busy and not queue.is_empty():
			_next()

	func _next() -> void:
		busy = true
		var q: Array = queue.pop_front()
		var node: Node3D = q[1].call()
		if node == null:
			busy = false
			return
		view.add_child(node)
		if node.has_meta("rig"):
			var rig = node.get_meta("rig")
			rig.play(String(node.get_meta("idle", "Idle")), 0.0)
		for t in node.find_children("*", "Label3D", true, false):
			t.visible = false
		var box := _bounds(node)
		var center := box.get_center()
		var radius := maxf(box.size.length() * 0.5, 0.15)
		var dir := Vector3(0.75, 0.55, 1.0).normalized()
		if node.has_meta("rig"):
			dir = Vector3(0.35, 0.25, 1.0).normalized()
		var dist := radius / sin(deg_to_rad(cam.fov * 0.5)) * 1.05
		cam.position = center + dir * dist
		cam.look_at_from_position(cam.position, center)
		cam.far = dist * 3.0 + radius * 4.0
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := view.get_texture().get_image()
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		view.remove_child(node)
		node.queue_free()
		if img != null and not img.is_empty():
			var tex := ImageTexture.create_from_image(img)
			cache[q[0]] = tex
			for cb: Callable in q[2]:
				if cb.is_valid():
					cb.call(tex)
		busy = false

	func _bounds(node: Node3D) -> AABB:
		if node.has_meta("capsule") or node.has_meta("rig"):
			var c: Vector2 = node.get_meta("capsule", Vector2(0.5, 1.8))
			return AABB(Vector3(-c.x, 0, -c.x), Vector3(c.x * 2.0, c.y * 1.1, c.x * 2.0))
		var out := AABB()
		var has := false
		var inv := node.global_transform.affine_inverse()
		for v in node.find_children("*", "VisualInstance3D", true, false) + [node]:
			if v is MeshInstance3D and v.mesh != null:
				var bb: AABB = inv * v.global_transform * v.mesh.get_aabb()
				out = out.merge(bb) if has else bb
				has = true
		return out if has else AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
