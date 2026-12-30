extends Node
# Gemeinsames Bearbeiten im Level-Editor (Knoten "editor" unter dem Autoload Net).
# Die Karten des Gastgebers gelten: Wer beitritt, bekommt seinen Stand, und nur er speichert.
# Alle Änderungen laufen über den Gastgeber, seine Reihenfolge entscheidet. Jeder hat seine
# eigene Rückgängig-Liste; fremde Änderungen werden darin nachgeführt, nicht zurückgenommen.
# Beim Testspielen (Editor-Szene weg) bleibt die Verbindung, Nachrichten warten.

const Lang = preload("res://scripts/editor/ed_lang.gd")
const F = preload("res://scripts/editor/ed_fields.gd")
const COLORS = [Color(1.0, 0.6, 0.2), Color(0.25, 0.85, 1.0), Color(1.0, 0.4, 0.75), Color(0.45, 1.0, 0.45)]
const CHUNK := 30000

var ed = null					# der offene Editor, null während Testspiel
var running := false
var epoch := 0					# zählt die Gebietswechsel des Gastgebers
var sync_area := ""
var resume_area := ""
var members: Dictionary = {}	# Gastgeber: Peer -> Name
var peers: Dictionary = {}		# Peer -> [Name, Ort, Gier, Neigung, Auswahl, Epoche]
var inbox: Array = []			# [Absender, Art, Daten]
var pending: Dictionary = {}	# Gast: eigene, noch nicht bestätigte Änderungen je Schlüssel
var shadow: Dictionary = {}		# zuletzt abgeglichene Gruppen, Stimmung, Cutscenes, Spieldaten
var _chunks: Array = []
var _acked := false
var _wait := 0.0
var _retry := 0.0
var _pres_t := 0.0
var _holder: Node3D
var _boxes: MeshInstance3D
var _marks: Dictionary = {}
var _label: Label


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.server_disconnected.connect(_on_server_lost)
	Net.failed.connect(_on_failed)


func is_guest() -> bool:
	return running and not Net.hosting


# ---------------------------------------------------------------- Editor an- und abmelden

func attach(e) -> void:
	ed = e
	ed.doc.changed.connect(_on_local_change)
	if not running:
		return
	Net.active = true
	_tag()
	var p := multiplayer.multiplayer_peer
	if p == null or p is OfflineMultiplayerPeer or p.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		leave.call_deferred()


# Editor-Szene wird verlassen: fürs Testspiel verbunden bleiben, sonst beenden
func detach() -> void:
	ed = null
	if not running:
		return
	if G.editor_test.is_empty():
		leave()
	else:
		resume_area = sync_area
		Net.active = false		# das Testspiel läuft allein, wie im Einzelspieler


# ---------------------------------------------------------------- Sitzung

func host(use_epic: bool) -> void:
	ed.status("Verbinde …")
	var err: String = await Net.host(use_epic)
	if err != "":
		_say(err, true)
		return
	_reset()
	running = true
	if ed == null:
		return
	_tag()
	if ed.world != null:
		sync_area = ed.doc.area
		epoch = 1
		_reset_shadow()
	ed.refresh_menus()
	if use_epic:
		DisplayServer.clipboard_set(Net.room_code)
		_say(Lang.t("Sitzung offen. Raumcode %s (in die Zwischenablage kopiert).") % Net.room_code)
	else:
		_say(Lang.t("Sitzung offen. Adresse für die anderen: %s") % ", ".join(_addresses()))


func join(use_epic: bool, target: String) -> void:
	ed.status("Verbinde …")
	var err: String = await Net.join(use_epic, target)
	if err != "":
		_say(err, true)
		return
	_reset()
	running = true
	_wait = 25.0
	if ed != null:
		_tag()
		ed.refresh_menus()
		ed.status("Verbunden. Warte auf den Stand des Gastgebers …")


func leave() -> void:
	if not running:
		return
	var guest := is_guest()
	running = false
	Net.active = true
	Net.leave()
	_end(guest)


func _end(guest: bool) -> void:
	_reset()
	if ed == null or not is_instance_valid(ed):
		return
	ed.doc.id_tag = ""
	ed.coop_state = {}
	_clear_marks()
	if _label != null and is_instance_valid(_label):
		_label.visible = false
	ed.refresh_menus()
	# Gäste kehren zu ihren eigenen Karten zurück
	if guest and ed.world != null and not ed.loading:
		ed.doc.saved_revision = ed.doc.revision
		LevelContent.reload()
		ed.open_area(ed.doc.area if Areas.all_names().has(ed.doc.area) else "hub")


func _reset() -> void:
	running = false
	epoch = 0
	sync_area = ""
	resume_area = ""
	members.clear()
	peers.clear()
	inbox.clear()
	pending.clear()
	shadow.clear()
	_chunks.clear()
	_acked = false
	_wait = 0.0
	_retry = 0.0


func _tag() -> void:
	ed.doc.id_tag = "p%d" % (multiplayer.get_unique_id() % 1000000)


func _on_peer_left(id: int) -> void:
	if not running or not Net.hosting:
		return
	if members.has(id):
		_say(Lang.t("%s hat das Spiel verlassen") % members[id])
	members.erase(id)
	peers.erase(id)


func _on_server_lost() -> void:
	if running and not Net.hosting:
		running = false
		Net.active = true
		Net.leave()
		_end(true)
		_say("Die Verbindung zum Gastgeber ist getrennt.", true)


func _on_failed(msg: String) -> void:
	if running:
		leave()
		_say(msg, true)


func _say(text: String, window := false) -> void:
	if ed == null or not is_instance_valid(ed):
		return
	ed.status(text)
	if window:
		ed.dialogs.message("Koop", Lang.t(text))


static func _addresses() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


func participants() -> Array:
	var out: Array = [Net.my_name()]
	if Net.hosting:
		out.append_array(members.values())
	else:
		for p in peers.values():
			out.append(p[0])
	return out


# ---------------------------------------------------------------- Nachrichten

@rpc("any_peer", "reliable")
func _msg(kind: String, data = null) -> void:
	if not running:
		return
	var id := multiplayer.get_remote_sender_id()
	if Net.hosting:
		if kind == "hello":
			if String(data.version) != Net.VERSION:
				_msg.rpc_id(id, "refused", "Der Gastgeber hat eine andere Spielversion. Bitte beide auf denselben Stand bringen.")
				return
			if members.size() >= Net.MAX_PLAYERS - 1 and not members.has(id):
				_msg.rpc_id(id, "refused", "Die Sitzung ist voll.")
				return
			_msg.rpc_id(id, "ack")
		elif not members.has(id):
			return
	elif id != 1:
		return
	if kind == "ack":
		_acked = true
		_wait = 0.0
		if ed != null:
			ed.status("Verbunden. Warte auf den Stand des Gastgebers …")
	elif kind == "refused":
		leave.call_deferred()
		_say.call_deferred(String(data), true)
	else:
		if kind == "hello":
			members[id] = String(data.name).left(20)
		inbox.append([id, kind, data])


func _handle(id: int, kind: String, data) -> void:
	match kind:
		"hello":
			_say(Lang.t("%s ist beigetreten") % members.get(id, ""))
			if ed.world != null and epoch > 0:
				_send_state(id)
		"op":
			if int(data.epoch) != epoch:
				return
			if Net.hosting:
				_apply(data.recs, data.meta)
				data.from = id
				for m in members:
					_msg.rpc_id(m, "op", data)
			else:
				_receive(data)
		"chunk":
			_chunk(data)
		"save":
			if Net.hosting and ed.world != null:
				ed.save()
		"saved":
			if not Net.hosting:
				ed.doc.saved_revision = ed.doc.revision
				ed._update_title()
				ed.status("Der Gastgeber hat gespeichert.")


func _send_state(id: int) -> void:
	var d := {"area": ed.doc.area, "data": ed.doc.to_data(), "game": LevelContent.game_data()}
	d.game = d.game.duplicate(true)
	d.game.merge(ed.doc.game, true)
	var raw := var_to_bytes(d)
	var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var n := ceili(packed.size() / float(CHUNK))
	for i in n:
		_msg.rpc_id(id, "chunk", [epoch, i, n, raw.size(), packed.slice(i * CHUNK, (i + 1) * CHUNK)])


func _chunk(c: Array) -> void:
	if Net.hosting:
		return
	if c[1] == 0:
		_chunks.clear()
	_chunks.append(c[4])
	if _chunks.size() < c[2]:
		return
	var packed := PackedByteArray()
	for part in _chunks:
		packed.append_array(part)
	_chunks.clear()
	var d = bytes_to_var(packed.decompress(c[3], FileAccess.COMPRESSION_ZSTD))
	if not (d is Dictionary):
		return
	epoch = c[0]
	pending.clear()
	ed.dialogs.close()
	ed.pending = {}
	ed.coop_state = d
	ed.open_area(d.area)


# Am Ende von open_area: Gastgeber verteilt das Gebiet, Gast gleicht seinen Merkstand an
func area_opened(from_host: bool) -> void:
	if not running:
		return
	if not Net.hosting:
		if from_host:
			_reset_shadow()
		return
	sync_area = ed.doc.area
	if epoch > 0 and resume_area == sync_area:
		resume_area = ""
		return
	resume_area = ""
	epoch += 1
	_reset_shadow()
	for m in members:
		_send_state(m)


func saved() -> void:
	if running and Net.hosting:
		for m in members:
			_msg.rpc_id(m, "saved")


func request_save() -> void:
	_msg.rpc_id(1, "save")


# ---------------------------------------------------------------- Änderungen

func _sections(doc) -> Dictionary:
	var groups := {}
	for g in doc.groups:
		groups[g.id] = g
	return {"groups": groups, "env": doc.env, "cutscenes": doc.cutscenes, "game": doc.game}


func _reset_shadow() -> void:
	shadow = _sections(ed.doc).duplicate(true)


func _on_local_change(ids: Array, _meta: bool) -> void:
	if not running or epoch == 0 or ed == null:
		return
	# Ein Wert steht als [Wert], Gelöschtes als []
	var recs := {}
	for id in ids:
		recs[id] = [ed.doc.recs[id].duplicate(true)] if ed.doc.recs.has(id) else []
	var meta := {}
	var now := _sections(ed.doc)
	for s in now:
		var old: Dictionary = shadow.get(s, {})
		var cur: Dictionary = now[s]
		var diff := {}
		for k in cur:
			if not old.has(k) or old[k] != cur[k]:
				diff[k] = [_copy(cur[k])]
		for k in old:
			if not cur.has(k):
				diff[k] = []
		if not diff.is_empty():
			meta[s] = diff
	shadow = now.duplicate(true)
	if recs.is_empty() and meta.is_empty():
		return
	var op := {"epoch": epoch, "from": multiplayer.get_unique_id(), "recs": recs, "meta": meta}
	if Net.hosting:
		for m in members:
			_msg.rpc_id(m, "op", op)
	else:
		for k in _keys(recs, meta):
			pending[k] = int(pending.get(k, 0)) + 1
		_msg.rpc_id(1, "op", op)


static func _copy(v):
	return v.duplicate(true) if v is Array or v is Dictionary else v


static func _keys(recs: Dictionary, meta: Dictionary) -> Array:
	var out: Array = []
	for id in recs:
		out.append("r:" + str(id))
	for s in meta:
		for k in meta[s]:
			out.append("%s:%s" % [s, k])
	return out


# Gast: eigene Änderungen sind schon da; fremde Werte für Unbestätigtes werden später überholt
func _receive(op: Dictionary) -> void:
	if int(op.from) == multiplayer.get_unique_id():
		for k in _keys(op.recs, op.meta):
			pending[k] = int(pending.get(k, 0)) - 1
			if pending[k] <= 0:
				pending.erase(k)
		return
	var recs := {}
	for id in op.recs:
		if not pending.has("r:" + str(id)):
			recs[id] = op.recs[id]
	var meta := {}
	for s in op.meta:
		for k in op.meta[s]:
			if not pending.has("%s:%s" % [s, k]):
				if not meta.has(s):
					meta[s] = {}
				meta[s][k] = op.meta[s][k]
	_apply(recs, meta)


static func _set_in(dict: Dictionary, key, v: Array) -> void:
	if v.is_empty():
		dict.erase(key)
	else:
		dict[key] = _copy(v[0])


static func _set_group(groups: Array, id, v: Array) -> void:
	for i in groups.size():
		if groups[i].id == id:
			if v.is_empty():
				groups.remove_at(i)
			else:
				groups[i] = v[0].duplicate(true)
			return
	if not v.is_empty():
		groups.append(v[0].duplicate(true))


# Fremde Änderung übernehmen, ohne eigenen Rückgängig-Schritt
func _apply(recs: Dictionary, meta: Dictionary) -> void:
	if ed.world == null or (recs.is_empty() and meta.is_empty()):
		return
	var doc = ed.doc
	var states: Array = []
	for step in doc.undo_stack + doc.redo_stack:
		states.append(step.before)
		states.append(step.after)
	for id in recs:
		var v: Array = recs[id]
		_set_in(doc.recs, id, v)
		for st in states:
			if st.recs.has(id):
				st.recs[id] = null if v.is_empty() else v[0].duplicate(true)
	for s in meta:
		for k in meta[s]:
			var v: Array = meta[s][k]
			if s == "groups":
				_set_group(doc.groups, k, v)
				for st in states:
					_set_group(st.groups, k, v)
				_set_in(shadow.get_or_add(s, {}), k, v)
			else:
				_set_in(doc.get(s), k, v)
				for st in states:
					_set_in(st[s], k, v)
				_set_in(shadow.get_or_add(s, {}), k, v)
	# Schritte, die dadurch nichts mehr bewirken, fallen aus der Rückgängig-Liste
	var useful := func(step): return step.before != step.after
	doc.undo_stack = doc.undo_stack.filter(useful)
	doc.redo_stack = doc.redo_stack.filter(useful)
	if Net.hosting:
		doc.revision += 1
	if meta.has("game"):
		LevelContent._game = doc.game.duplicate(true)
		ed.BONFIRES = LevelContent.bonfires(preload("res://scripts/main.gd").BASE_BONFIRES)
		ed.refresh_menus()
		if meta.game.has("materials"):
			MatLib.clear_cache()
			ed.remat()
	var kept: Array = ed.selection.filter(func(i): return doc.alive(i))
	var lost: bool = kept.size() != ed.selection.size()
	ed.selection = kept
	if not kept.has(ed.active):
		ed.active = kept.back() if not kept.is_empty() else ""
		ed.face_edit = false
		ed.face_sel = -1
		ed.hitbox_edit = false
	ed._on_doc_changed(recs.keys(), not meta.is_empty())
	if meta.has("env"):
		ed.queue_env()
	if meta.has("cutscenes") and ed.cine_panel.visible:
		ed.cine_panel.refresh.call_deferred()
	ed.outliner_dirty = true
	if lost or (not ed._typing() and (not meta.is_empty() or recs.keys().any(func(i): return i in kept))):
		ed.inspector.rebuild.call_deferred()


# ---------------------------------------------------------------- Laufend

func _process(delta: float) -> void:
	if not running:
		return
	if ed == null or not is_instance_valid(ed):
		ed = null
		# Aus dem Testspiel ins Menü gegangen: Sitzung beenden
		if G.editor_test.is_empty():
			leave()
		return
	if not Net.hosting and not _acked:
		_retry -= delta
		if _retry <= 0.0:
			_retry = 3.0
			_msg.rpc_id(1, "hello", {"version": Net.VERSION, "name": Net.my_name()})
		_wait -= delta
		if _wait <= 0.0:
			leave()
			_say("Der Gastgeber antwortet nicht. Hat er den Editor mit offener Koop-Sitzung an?", true)
			return
	# Während des Ladens oder eines laufenden Verschiebens warten die Nachrichten
	while running and not inbox.is_empty() and not ed.loading and ed.xf.is_empty() and ed.extrude.is_empty():
		var m: Array = inbox.pop_front()
		_handle(m[0], m[1], m[2])
	_pres_t -= delta
	if running and _pres_t <= 0.0:
		_pres_t = 0.1
		_send_presence()
		_show_presence()


func _my_presence() -> Array:
	var shown: bool = ed.world != null and not ed.loading
	return [Net.my_name(), ed.camera.global_position, ed.cam_yaw, ed.cam_pitch, ed.selection.slice(0, 100), epoch if shown else 0]


func _send_presence() -> void:
	if not Net.hosting:
		if _acked:
			_presence.rpc_id(1, _my_presence())
		return
	for m in members:
		var all := {1: _my_presence()}
		for other in peers:
			if other != m:
				all[other] = peers[other]
		_everyone.rpc_id(m, all)


@rpc("any_peer", "unreliable")
func _presence(d: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if running and Net.hosting and members.has(id) and d.size() == 6:
		peers[id] = d


@rpc("authority", "unreliable")
func _everyone(all: Dictionary) -> void:
	if running and not Net.hosting:
		peers = all


func _clear_marks() -> void:
	if _holder != null and is_instance_valid(_holder):
		_holder.queue_free()
	_holder = null
	_marks.clear()


func _make_mark(color: Color) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.no_depth_test = true
	mat.disable_fog = true
	mat.render_priority = 40
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.28
	cone.height = 0.7
	cone.radial_segments = 4
	var mi := MeshInstance3D.new()
	mi.mesh = cone
	mi.material_override = mat
	mi.rotation.x = -PI / 2.0
	root.add_child(mi)
	var l := Label3D.new()
	l.name = "name"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.001
	l.font_size = 28
	l.outline_size = 8
	l.modulate = color
	l.position.y = 0.55
	root.add_child(l)
	return root


func _show_presence() -> void:
	if _label == null or not is_instance_valid(_label):
		_label = F.label("")
		_label.add_theme_font_override("font", preload("res://scripts/editor/ed_theme.gd").font(600))
		_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 10)
		_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		ed.overlay.add_child(_label)
	_label.visible = true
	var head := "Koop" + ((" · Code " + Net.room_code) if Net.room_code != "" else "")
	_label.text = head + " · " + ", ".join(participants())
	if ed.world == null:
		return
	if _holder == null or not is_instance_valid(_holder) or _holder.get_parent() != ed.sub:
		_clear_marks()
		_holder = Node3D.new()
		ed.sub.add_child(_holder)
		_boxes = MeshInstance3D.new()
		_boxes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.no_depth_test = true
		mat.disable_fog = true
		mat.render_priority = 40
		_boxes.material_override = mat
		_holder.add_child(_boxes)
	var ids: Array = peers.keys()
	ids.sort()
	for id in _marks.keys():
		if not ids.has(id):
			_marks[id].queue_free()
			_marks.erase(id)
	var mesh := ImmediateMesh.new()
	var lines := 0
	for i in ids.size():
		var p: Array = peers[ids[i]]
		var color: Color = COLORS[(i + 1) % COLORS.size()]
		if not _marks.has(ids[i]):
			_marks[ids[i]] = _make_mark(color)
			_holder.add_child(_marks[ids[i]])
		var mark: Node3D = _marks[ids[i]]
		mark.visible = p[5] == epoch
		if not mark.visible:
			continue
		mark.position = p[1]
		mark.rotation = Vector3(p[3], p[2], 0)
		mark.get_node("name").text = p[0]
		for rec_id in p[4]:
			if not ed.doc.alive(rec_id):
				continue
			var box: AABB = ed._world_box(rec_id)
			if lines == 0:
				mesh.surface_begin(Mesh.PRIMITIVE_LINES)
			for e in [[0, 1], [1, 3], [3, 2], [2, 0], [4, 5], [5, 7], [7, 6], [6, 4], [0, 4], [1, 5], [2, 6], [3, 7]]:
				for c in e:
					mesh.surface_set_color(color)
					mesh.surface_add_vertex(box.get_endpoint(c))
				lines += 1
	if lines > 0:
		mesh.surface_end()
	_boxes.mesh = mesh


# ---------------------------------------------------------------- Menü

func menu_items() -> Array:
	if not running:
		return [["Sitzung hosten (Epic)", func(): host(true)], ["Sitzung hosten (LAN)", func(): host(false)],
			["Beitreten …", func(): ed._guard("Koop beitreten?", ask_join)]]
	var items: Array = []
	if Net.room_code != "":
		items.append([Lang.t("Raumcode kopieren: %s") % Net.room_code, func(): DisplayServer.clipboard_set(Net.room_code)])
	elif Net.hosting:
		items.append(["Adresse anzeigen …", func(): ed.dialogs.message("Koop", ", ".join(_addresses()))])
	items.append(["Sitzung beenden" if Net.hosting else "Sitzung verlassen", leave])
	return items


func ask_join() -> void:
	var v: VBoxContainer = ed.dialogs._window("Koop beitreten", Vector2i(460, 260))
	var code := LineEdit.new()
	code.placeholder_text = Lang.t("Raumcode oder IP-Adresse")
	v.add_child(code)
	var go := func(use_epic: bool):
		if code.text.strip_edges() == "":
			return
		var target := code.text
		ed.dialogs.close()
		join(use_epic, target)
	v.add_child(F.button("Mit Raumcode beitreten (Epic)", func(): go.call(true)))
	v.add_child(F.button("Mit IP-Adresse beitreten (LAN)", func(): go.call(false)))
