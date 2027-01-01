extends CanvasLayer
# Live bearbeiten im Testspiel (F4): Das Spiel läuft weiter, eine freie Kamera wählt
# Dinge an und verschiebt sie. Beim Zurückkehren (F5) übernimmt der Editor die Änderungen.

const T = preload("res://scripts/editor/ed_theme.gd")
const F = preload("res://scripts/editor/ed_fields.gd")
const Lang = preload("res://scripts/editor/ed_lang.gd")

var main
var active := false
var camera: Camera3D
var yaw := 0.0
var pitch := 0.0
var flying := false
var picked: Dictionary = {}		# {id, nodes: [Node3D], ent: String}
var dragging := false
var drag_plane := 0.0
var drag_last := Vector3.ZERO
var label: Label
var marker: MeshInstance3D
var undo: Array = []			# [id, Verschiebung, Drehung, gelöscht, Knoten, ent]
var speed := 14.0


func setup(m) -> void:
	main = m
	layer = 60
	label = F.label("")
	label.position = Vector2(16, 12)
	label.add_theme_font_override("font", T.font(600))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func toggle() -> void:
	if main.world == null or main.world.area != G.editor_test.get("area", ""):
		main.hud.notify(Lang.t("Live bearbeiten geht nur im Gebiet, das im Editor offen ist."), 4.0)
		return
	active = not active
	visible = active
	picked = {}
	dragging = false
	if active:
		var cur: Camera3D = main.get_viewport().get_camera_3d()
		camera = Camera3D.new()
		camera.far = cur.far if cur else 1800.0
		main.add_child(camera)
		if cur:
			camera.global_transform = cur.global_transform
		yaw = camera.rotation.y
		pitch = camera.rotation.x
		camera.current = true
		main.set_control(false)
		main.player.god = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_show_marker(null)
		_text()
	else:
		if marker != null and is_instance_valid(marker):
			marker.queue_free()
		if camera != null and is_instance_valid(camera):
			camera.queue_free()
		main.cam_rig.cam.current = true
		main.set_control(true)
		main.player.god = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _text() -> void:
	var sel := Lang.t("nichts ausgewählt") if picked.is_empty() else String(picked.name)
	label.text = Lang.t("LIVE BEARBEITEN  (F4 zurück ins Spiel, F5 zurück zum Editor)") + "\n" \
		+ Lang.t("Rechte Maustaste + WASD/QE fliegen · Linksklick wählt, Ziehen verschiebt (Shift: Höhe) · R dreht · X löscht · Strg+Z zurück") + "\n" \
		+ Lang.t("Auswahl: %s") % sel + "  ·  " + Lang.t("%d Änderungen") % G.editor_test.get("live", {}).size()


func _input(e: InputEvent) -> void:
	if not active:
		return
	if e is InputEventKey and e.keycode in [KEY_F4, KEY_F5]:
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT:
			flying = e.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if flying else Input.MOUSE_MODE_VISIBLE
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_pick(e.position)
			else:
				dragging = false
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			speed = minf(speed * 1.25, 80.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			speed = maxf(speed / 1.25, 2.0)
	elif e is InputEventMouseMotion:
		if flying:
			yaw -= e.relative.x * 0.003
			pitch = clampf(pitch - e.relative.y * 0.003, -1.5, 1.5)
			camera.rotation = Vector3(pitch, yaw, 0)
		elif dragging:
			_drag(e.position, e.shift_pressed, e.relative)
	elif e is InputEventKey and e.pressed and not picked.is_empty() and e.keycode == KEY_R:
		_apply(Vector3.ZERO, deg_to_rad(15.0) * (-1.0 if e.shift_pressed else 1.0), true)
	elif e is InputEventKey and e.pressed and not picked.is_empty() and e.keycode in [KEY_X, KEY_DELETE]:
		_delete()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_Z and e.ctrl_pressed:
		_undo()
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not active or camera == null:
		return
	camera.current = true
	if flying:
		var b := camera.global_basis
		var move := Vector3.ZERO
		if Input.is_physical_key_pressed(KEY_W): move -= b.z
		if Input.is_physical_key_pressed(KEY_S): move += b.z
		if Input.is_physical_key_pressed(KEY_A): move -= b.x
		if Input.is_physical_key_pressed(KEY_D): move += b.x
		if Input.is_physical_key_pressed(KEY_E): move.y += 1.0
		if Input.is_physical_key_pressed(KEY_Q): move.y -= 1.0
		var fast := 3.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0
		camera.global_position += move.normalized() * speed * fast * delta
	if not picked.is_empty():
		var first: Node3D = picked.nodes[0]
		if is_instance_valid(first):
			marker.visible = true
			marker.global_position = first.global_position


# Alles, was eine Kennung hat: Gebietsobjekte, gesetzte Assets und Spielobjekte
func _candidates() -> Array:
	var w: World = main.world
	var out: Array = []
	for root in [w.nav, w.deco]:
		var nodes: Array = []
		for c in root.get_children():
			if not (c is Node3D):
				continue
			# Einzelne Felsen zuerst, damit der Klick den Fels wählt und nicht den Halter
			for ch in c.get_children():
				if ch is Node3D and ch.has_meta("edit_key"):
					nodes.append(ch)
			nodes.append(c)
		for c in nodes:
			if c.visible and (c.has_meta("edit_key") or c.has_meta("edit_id")) and not c.has_meta("ent"):
				out.append({"id": String(c.get_meta("edit_id", c.get_meta("edit_key", ""))), "nodes": [c], "ent": ""})
	var by_key := {}
	var stack: Array = [w]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			if c.has_meta("ent") and c is Node3D:
				var key := String(c.get_meta("ent"))
				if not by_key.has(key):
					by_key[key] = []
				by_key[key].append(c)
			else:
				stack.append(c)
	for key in by_key:
		var info: Dictionary = w.ents.get(key, {})
		if info.is_empty():
			continue
		var id := String(info.id) if info.get("custom", false) else String(key)
		out.append({"id": id, "nodes": by_key[key], "ent": key})
	return out


func _pick(mouse: Vector2) -> void:
	var ro := camera.project_ray_origin(mouse)
	var rd := camera.project_ray_normal(mouse)
	var best := INF
	var hit: Dictionary = {}
	for c in _candidates():
		for n: Node3D in c.nodes:
			if not is_instance_valid(n):
				continue
			var d := INF
			if n is CharacterBody3D:
				d = _ray_box(Transform3D(Basis.IDENTITY, n.global_position + Vector3(0, 0.9, 0)), Vector3(0.9, 1.8, 0.9), ro, rd)
			else:
				for mi: MeshInstance3D in MatLib.meshes_of(n):
					if mi.mesh == null or not mi.is_visible_in_tree():
						continue
					var box := mi.mesh.get_aabb()
					var size := box.size * mi.global_basis.get_scale()
					# riesige Böden und Felsen sollen kleine Dinge davor nicht verdecken
					if size.length() > 60.0:
						continue
					d = minf(d, _ray_box(mi.global_transform * Transform3D(Basis.IDENTITY, box.get_center()), box.size, ro, rd))
			if d < best:
				best = d
				hit = c
	picked = hit
	if not picked.is_empty():
		var first: Node3D = picked.nodes[0]
		picked["name"] = String(picked.ent).get_slice(":", 0) if picked.ent != "" else String(first.name).trim_prefix("@")
		if picked.ent == "":
			for mi: MeshInstance3D in MatLib.meshes_of(first):
				for k in Lib.props:
					if Lib.props[k] == mi.mesh:
						picked.name = k
				break
		_show_marker(picked)
		dragging = true
		drag_plane = first.global_position.y
		var p = Plane(Vector3.UP, drag_plane).intersects_ray(ro, rd)
		drag_last = p if p != null else first.global_position
		undo.append([picked, Vector3.ZERO, 0.0, false])
	else:
		_show_marker(null)
	_text()


static func _ray_box(xform: Transform3D, size: Vector3, ro: Vector3, rd: Vector3) -> float:
	var inv := xform.affine_inverse()
	var o := inv * ro
	var d := inv.basis * rd
	var box := AABB(-size * 0.5, size)
	if box.has_point(o):
		return INF
	var hit = box.intersects_ray(o, d)
	if hit == null:
		return INF
	return (hit - o).dot(d) / d.length_squared()


func _show_marker(sel) -> void:
	if marker == null or not is_instance_valid(marker):
		marker = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.18
		s.height = 0.36
		marker.mesh = s
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.65, 0.1)
		m.no_depth_test = true
		marker.material_override = m
		main.add_child(marker)
	marker.visible = sel != null and not sel.is_empty()


func _drag(mouse: Vector2, height: bool, rel: Vector2) -> void:
	if picked.is_empty():
		return
	if height:
		var dist := camera.global_position.distance_to(picked.nodes[0].global_position)
		_apply(Vector3(0, -rel.y * dist * 0.0015, 0), 0.0, false)
		drag_plane = picked.nodes[0].global_position.y
		return
	var p = Plane(Vector3.UP, drag_plane).intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if p == null:
		p = Plane(camera.global_basis.z, picked.nodes[0].global_position).intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
		if p == null:
			return
	var delta: Vector3 = p - drag_last
	delta.y = 0
	if delta.length() > 40.0:
		return
	drag_last = p
	_apply(delta, 0.0, false)


func _move_nodes(sel: Dictionary, delta: Vector3, turn: float) -> void:
	var pivot: Vector3 = sel.nodes[0].global_position
	for n: Node3D in sel.nodes:
		if not is_instance_valid(n):
			continue
		if turn != 0.0:
			n.global_position = pivot + Basis(Vector3.UP, turn) * (n.global_position - pivot)
			n.rotate_y(turn)
		n.global_position += delta
		if n is Enemy:
			n.home += delta
			n.home_yaw += turn
			n.yaw += turn
	if sel.ent != "":
		# damit auch nach dem Rasten am neuen Ort erscheint
		for spec in main.world.enemy_list:
			if spec.size() > 4 and spec[4] == sel.ent:
				spec[1] += delta
				spec[2] += turn


func _record(sel: Dictionary) -> Dictionary:
	var live: Dictionary = G.editor_test.get("live", {})
	G.editor_test["live"] = live
	if not live.has(sel.id):
		var base: Dictionary = G.editor_test.get("stash", {}).get("recs", {}).get(sel.id, {})
		var first: Node3D = sel.nodes[0]
		var p: Vector3 = base.get("p", first.global_position)
		var r: Vector3 = base.get("r", first.rotation)
		live[sel.id] = {"p": p, "r": r}
	return live[sel.id]


func _apply(delta: Vector3, turn: float, own_step: bool) -> void:
	var c := _record(picked)
	if own_step:
		undo.append([picked, delta, turn, false])
	elif not undo.is_empty():
		undo.back()[1] += delta
	_move_nodes(picked, delta, turn)
	c.p += delta
	c.r = Vector3(c.r.x, c.r.y + turn, c.r.z)
	_text()


func _delete() -> void:
	var c := _record(picked)
	c["deleted"] = true
	for n: Node3D in picked.nodes:
		if is_instance_valid(n):
			n.visible = false
			n.process_mode = Node.PROCESS_MODE_DISABLED
			for cs in n.find_children("*", "CollisionShape3D", true, false):
				cs.disabled = true
	undo.append([picked, Vector3.ZERO, 0.0, true])
	picked = {}
	_show_marker(null)
	_text()


func _undo() -> void:
	while not undo.is_empty():
		var step: Array = undo.pop_back()
		var sel: Dictionary = step[0]
		if not step[3] and step[1] == Vector3.ZERO and step[2] == 0.0:
			continue
		var c := _record(sel)
		if step[3]:
			c.erase("deleted")
			for n: Node3D in sel.nodes:
				if is_instance_valid(n):
					n.visible = true
					n.process_mode = Node.PROCESS_MODE_INHERIT
					for cs in n.find_children("*", "CollisionShape3D", true, false):
						cs.disabled = false
		else:
			_move_nodes(sel, -step[1], -step[2])
			c.p -= step[1]
			c.r = Vector3(c.r.x, c.r.y - step[2], c.r.z)
		break
	_text()
