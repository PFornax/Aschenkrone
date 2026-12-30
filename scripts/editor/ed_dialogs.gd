extends Node
const Lang = preload("res://scripts/editor/ed_lang.gd")
# Fenster des Level-Editors: Hinzufügen-Menü, Asset-Browser, Material-Auswahl, Import,
# Einstellungen, Tastenkürzel, Himmel & Atmosphäre, Glutmal-Reihenfolge, Cutscenes, Hilfe.

const F = preload("res://scripts/editor/ed_fields.gd")
const C = preload("res://scripts/editor/ed_catalog.gd")
const T = preload("res://scripts/editor/ed_theme.gd")
const Prefs = preload("res://scripts/editor/ed_prefs.gd")
const Visuals = preload("res://scripts/editor/ed_visuals.gd")
const LevelEdits = preload("res://scripts/world/level_edits.gd")
const MODEL_EXTS = ["glb", "gltf", "tscn", "scn", "fbx", "obj", "dae"]
const KIT_FILES = [
	"res://assets/models/props.glb", "res://assets/models/props2.glb", "res://assets/models/props3.glb",
	"res://assets/models/world.glb", "res://assets/models/weapons.glb", "res://assets/models/boss_extra.glb",
	"res://assets/models/fackelhalter.glb", "res://assets/models/tafeln.glb", "res://assets/models/glutmal/glutmal.gltf",
]
const KIT_ALIASES = {"glutmal": "bonfire", "breaking": "breaking_wheel"}

var ed
var current: Window = null
var assets: Array = []		# [{key, name, category, scene, child, shape}]


func setup(editor) -> void:
	ed = editor


func open() -> bool:
	return current != null and is_instance_valid(current) and current.visible


func close() -> void:
	if current != null and is_instance_valid(current):
		current.queue_free()
	current = null


# Gemeinsames Fenster mit Inhalt und "Schließen"
func _window(title: String, size: Vector2i) -> VBoxContainer:
	close()
	var w := AcceptDialog.new()
	w.title = title
	w.ok_button_text = Lang.t("Schließen")
	w.theme = ed.ui_theme
	w.exclusive = false
	w.unresizable = false
	w.content_scale_factor = ed.ui_scale
	add_child(w)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	w.add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	w.close_requested.connect(func(): w.queue_free())
	w.confirmed.connect(func(): w.queue_free())
	w.canceled.connect(func(): w.queue_free())
	var max_ := get_tree().root.size - Vector2i(60, 80)
	var s := Vector2i(Vector2(size) * ed.ui_scale)
	w.popup_centered(Vector2i(mini(s.x, max_.x), mini(s.y, max_.y)))
	current = w
	return v


func message(title: String, text: String) -> void:
	var v := _window(title, Vector2i(460, 160))
	var l := F.label(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 420
	v.add_child(l)


func confirm(title: String, text: String, ok: String, action: Callable, other := "", other_action := Callable()) -> void:
	close()
	var w := ConfirmationDialog.new()
	w.title = title
	w.dialog_text = text
	w.ok_button_text = ok
	w.cancel_button_text = Lang.t("Abbrechen")
	w.theme = ed.ui_theme
	w.content_scale_factor = ed.ui_scale
	if other != "":
		w.add_button(other, false, "other")
		w.custom_action.connect(func(_a):
			w.queue_free()
			other_action.call())
	w.confirmed.connect(func():
		w.queue_free()
		action.call())
	w.canceled.connect(func(): w.queue_free())
	add_child(w)
	# Breit genug für alle drei Knöpfe, auch bei vergrößerter Oberfläche
	w.popup_centered(Vector2i(Vector2(460 if other != "" else 360, 120) * ed.ui_scale))
	current = w


# ================================================================ Asset-Liste

static func _scan(dir_path: String, out: Array) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for sub in d.get_directories():
		if not sub.begins_with("."):
			_scan(dir_path.path_join(sub), out)
	for f in d.get_files():
		var n := f.trim_suffix(".remap")
		if n.get_extension().to_lower() in MODEL_EXTS:
			out.append(dir_path.path_join(n))


func refresh_assets() -> void:
	assets.clear()
	for s in C.SHAPES:
		assets.append({"key": "shape:" + s[0], "name": s[1], "category": "Grundformen", "shape": s[0], "scene": "", "child": ""})
	var files: Array = []
	_scan("res://assets", files)
	files.sort()
	for path: String in files:
		var rel := path.trim_prefix("res://assets/")
		var dir := rel.get_base_dir()
		var base := rel.get_file().get_basename()
		if path in KIT_FILES:
			var src := LevelContent.load_scene(path)
			if src == null:
				continue
			var added := false
			for c in src.get_children():
				if c is Node3D:
					var cname := String(c.name)
					assets.append({"key": path + "#" + cname, "name": KIT_ALIASES.get(cname, cname), "category": "Requisiten", "scene": path, "child": cname, "shape": ""})
					added = true
			src.free()
			if added:
				continue
		if dir.begins_with("anim") or dir.begins_with("models/ritter") or dir.begins_with("models/hexer") or dir.begins_with("models/koloss") or dir.begins_with("models/assassine"):
			continue
		var cat := "Importiert" if dir.begins_with("custom") else (dir if dir != "" else "assets")
		assets.append({"key": path, "name": base, "category": cat, "scene": path, "child": "", "shape": ""})


func thumb_for_asset(a: Dictionary, done: Callable) -> void:
	ed.thumbs.request(a.key, func():
		return LevelEdits.make_object(a), done)


func thumb_for_entity(type: String, sub: String, done: Callable) -> void:
	ed.thumbs.request("ent:%s:%s" % [type, sub], func():
		match type:
			"tablet":
				return LevelEdits.make_asset("res://assets/models/tafeln.glb", "stein_tafel")
			"bonfire":
				return LevelEdits.make_asset("res://assets/models/glutmal/glutmal.gltf", "glutmal")
			"chest":
				return Lib.dungeon("chest_gold")
			"door", "lever", "light", "item", "event", "teleport":
				return Visuals.make_entity(type, C.default_props(type))
		return Visuals.make_entity(type, C.default_props(type, sub)), done)


# ================================================================ Hinzufügen-Menü (wie in Blender)

func add_entries() -> Array:
	if assets.is_empty():
		refresh_assets()
	var out: Array = []
	for s in C.SHAPES:
		out.append({"path": "Formen", "name": s[1], "asset": _asset("shape:" + s[0])})
	for e in C.enemies():
		out.append({"path": "Gegner", "name": e[1], "type": "enemy", "sub": e[0]})
	for e in C.bosses():
		out.append({"path": "Bosse", "name": e[1], "type": "boss", "sub": e[0]})
	for e in C.npcs():
		out.append({"path": "NPCs", "name": e[1], "type": "npc", "sub": e[0]})
	for e in C.GAMEPLAY:
		out.append({"path": "Spielobjekte", "name": e[1], "type": e[0], "sub": ""})
	for a in assets:
		if a.shape == "":
			out.append({"path": "Assets/" + a.category, "name": a.name, "asset": a})
	return out


func _asset(key: String) -> Dictionary:
	for a in assets:
		if a.key == key:
			return a
	return {}


# Importierte Dateien liegen nur auf dem eigenen Rechner, darum nicht während Koop
func _coop_block() -> bool:
	if ed.coop == null or not ed.coop.running:
		return false
	message("Koop", "Assets und Materialien lassen sich nicht während einer Koop-Sitzung anlegen oder ändern.")
	return true


# Die Texte, die beim Betreten eines Gebiets erscheinen
func area_names() -> void:
	var v := _window("Ortsnamen", Vector2i(520, 560))
	F.hint(v, "Dieser Text wird eingeblendet, wenn man ein Gebiet betritt. Leer = Name aus dem Spiel.")
	for a in Areas.all_names():
		F.row(v, Areas.all_names()[a], F.text(String(ed.doc.game.get("area_names", {}).get(a, "")), Areas.all_names()[a], func(t):
			ed.change("Ortsname", [], func():
				var names: Dictionary = ed.doc.game.get("area_names", {}).duplicate()
				if t == "":
					names.erase(a)
				else:
					names[a] = t
				ed.doc.game["area_names"] = names)), 220)


# Neues, leeres Gebiet anlegen
func new_area() -> void:
	if ed.coop.is_guest():
		message("Koop", "Gebiete legt nur der Gastgeber an oder löscht sie.")
		return
	var v := _window("Neues Gebiet", Vector2i(460, 420))
	var d := {"name": "Neues Gebiet", "width": 60.0, "depth": 60.0, "floor": "cobble", "sky": "tag", "walls": true, "music": "area1"}
	var name_edit := LineEdit.new()
	name_edit.text = d.name
	F.row(v, "Name", name_edit, 150)
	F.row(v, "Breite (m)", F.spin(60, 10, 500, 1, func(x): d.width = x), 150)
	F.row(v, "Tiefe (m)", F.spin(60, 10, 500, 1, func(x): d.depth = x), 150)
	F.row(v, "Boden", F.option(MatLib.WORLD_MATS.map(func(m): return [m, m]), d.floor, func(x): d.floor = x), 150)
	F.row(v, "Himmel", F.option([["tag", "Tag"], ["abend", "Abend"], ["nacht", "Nacht"], ["hoehle", "Höhle"]], d.sky, func(x): d.sky = x), 150)
	F.row(v, "Musik", F.option(C.MUSIC.map(func(n): return [n, n if n != "" else "Stille"]), d.music, func(x): d.music = x), 150)
	F.row(v, "Randmauern", F.check(true, func(x): d.walls = x), 150)
	F.hint(v, "Man erreicht das Gebiet über eine Teleporter-Box in einem anderen Gebiet. Für den Rückweg braucht es hier ebenfalls eine.")
	v.add_child(F.button("Anlegen und öffnen", func():
		d.name = name_edit.text if name_edit.text != "" else "Neues Gebiet"
		var g := LevelContent.game_data().duplicate(true)
		var areas: Dictionary = g.get("areas", {})
		var n := 1
		while areas.has("eigen%d" % n):
			n += 1
		var id := "eigen%d" % n
		areas[id] = d
		g["areas"] = areas
		LevelContent.save_game_data(g)
		ed.doc.game["areas"] = areas.duplicate(true)
		close()
		ed.refresh_menus()
		ed.switch_area(id)))


func delete_area() -> void:
	if ed.coop.is_guest():
		message("Koop", "Gebiete legt nur der Gastgeber an oder löscht sie.")
		return
	var id: String = ed.doc.area
	if not Areas.custom_areas().has(id):
		message("Gebiet löschen", "Nur selbst angelegte Gebiete lassen sich löschen.")
		return
	confirm("Gebiet löschen", "Dieses Gebiet mit allem darin löschen?", "Löschen", func():
		var g := LevelContent.game_data().duplicate(true)
		g.areas.erase(id)
		LevelContent.save_game_data(g)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LevelEdits.edits_path(id)))
		ed.doc.game["areas"] = g.areas.duplicate(true)
		ed.doc.saved_revision = ed.doc.revision
		ed.refresh_menus()
		ed.open_area("hub"))


func add_menu(at: Vector2, drop := Vector2.INF) -> void:
	close()
	var w := PopupPanel.new()
	w.theme = ed.ui_theme
	w.content_scale_factor = ed.ui_scale
	add_child(w)
	var h := HBoxContainer.new()
	w.add_child(h)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 270
	h.add_child(left)
	var search := LineEdit.new()
	search.placeholder_text = Lang.t("Hinzufügen – tippen zum Suchen")
	left.add_child(search)
	var tree := Tree.new()
	tree.hide_root = true
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(tree)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 232
	h.add_child(right)
	var preview := TextureRect.new()
	preview.custom_minimum_size = Vector2(232, 232)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right.add_child(preview)
	var info := F.hint(right, "Enter fügt hinzu, Esc schließt.")
	info.custom_minimum_size.x = 232
	var entries := add_entries()
	var wanted := [""]
	var show := func(e: Dictionary):
		var key := str(e.get("type", "")) + str(e.get("sub", "")) + str(e.get("asset", {}).get("key", ""))
		wanted[0] = key
		info.text = "%s\n%s" % [Lang.t(e.name), Lang.t(e.path)]
		var done := func(tex):
			if is_instance_valid(preview) and wanted[0] == key:
				preview.texture = tex
		if e.has("asset"):
			thumb_for_asset(e.asset, done)
		else:
			thumb_for_entity(e.type, e.sub, done)
	var choose := func(item: TreeItem):
		if item == null:
			return
		var e = item.get_metadata(0)
		if e == null:
			item.collapsed = not item.collapsed
			return
		w.queue_free()
		ed.add_entry(e, drop)
	var fill := func(q: String):
		tree.clear()
		var root := tree.create_item()
		var folders := {}
		var first: TreeItem = null
		q = q.strip_edges().to_lower()
		for e in entries:
			if q != "" and not (String(e.name) + " " + String(e.path)).to_lower().contains(q):
				continue
			var parent := root
			var acc := ""
			for part in String(e.path).split("/"):
				acc += part + "/"
				if not folders.has(acc):
					var f := tree.create_item(parent)
					f.set_text(0, Lang.t(part))
					f.set_custom_color(0, T.DIM)
					f.collapsed = q == ""
					folders[acc] = f
				parent = folders[acc]
			var it := tree.create_item(parent)
			it.set_text(0, Lang.t(e.name))
			it.set_metadata(0, e)
			# Namenstreffer vor Ordnertreffern
			if q != "" and (first == null or (String(e.name).to_lower().begins_with(q) and not String(first.get_text(0)).to_lower().begins_with(q))):
				first = it
		if first:
			first.select(0)
			tree.scroll_to_item(first)
	tree.item_selected.connect(func():
		var e = tree.get_selected().get_metadata(0)
		if e != null:
			show.call(e))
	tree.item_mouse_selected.connect(func(_p, button):
		if button == MOUSE_BUTTON_LEFT:
			choose.call(tree.get_selected()))
	tree.item_activated.connect(func(): choose.call(tree.get_selected()))
	search.text_changed.connect(fill)
	search.text_submitted.connect(func(_t): choose.call(tree.get_selected()))
	search.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.keycode in [KEY_DOWN, KEY_UP]:
			var cur := tree.get_selected()
			var next := cur.get_next_visible() if cur and e.keycode == KEY_DOWN else (cur.get_prev_visible() if cur else tree.get_root().get_first_child())
			if next:
				next.select(0)
				tree.scroll_to_item(next)
			search.accept_event())
	fill.call("")
	var size := Vector2i(Vector2(530, 470) * ed.ui_scale)
	var win := get_tree().root.size
	var p := Vector2i(at)
	p.x = clampi(p.x, 0, maxi(0, win.x - size.x))
	p.y = clampi(p.y, 0, maxi(0, win.y - size.y))
	w.popup(Rect2i(p, size))
	current = w
	search.grab_focus()


# ================================================================ Content-Browser

func asset_browser() -> void:
	ed.show_browser(true)


func thumb_for_material(id: String, done: Callable) -> void:
	ed.thumbs.request("mat:" + id, func():
		var n := LevelEdits.make_shape("sphere")
		MatLib.apply(n, {"base": id})
		return n, done)


# ================================================================ Material-Auswahl

func material_picker(done: Callable) -> void:
	var v := _window("Material wählen", Vector2i(760, 560))
	var search := LineEdit.new()
	search.placeholder_text = Lang.t("Suchen …")
	v.add_child(search)
	var list := ItemList.new()
	list.icon_mode = ItemList.ICON_MODE_TOP
	list.fixed_icon_size = Vector2i(104, 104)
	list.fixed_column_width = 120
	list.max_columns = 0
	list.same_column_width = true
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(list)
	var ids := [""] + MatLib.ids()
	var fill := func():
		if not is_instance_valid(list):
			return
		list.clear()
		var q := search.text.to_lower()
		for id in ids:
			if q != "" and not String(id).to_lower().contains(q):
				continue
			var i := list.add_item(String(id).trim_prefix("custom:") if id != "" else "Original")
			list.set_item_metadata(i, id)
			if id == "":
				continue
			ed.thumbs.request("mat:" + id, func():
				var n := LevelEdits.make_shape("sphere")
				MatLib.apply(n, {"base": id})
				return n, func(tex):
					if is_instance_valid(list) and i < list.item_count and list.get_item_metadata(i) == id:
						list.set_item_icon(i, tex))
	list.item_activated.connect(func(i):
		var id = list.get_item_metadata(i)
		close()
		done.call(id))
	list.item_clicked.connect(func(i, _p, b):
		if b == MOUSE_BUTTON_LEFT:
			var id = list.get_item_metadata(i)
			close()
			done.call(id))
	search.text_changed.connect(func(_t): fill.call())
	fill.call()


# ================================================================ Material-Editor

const MAT_PREVIEW = "__vorschau"

# id "" = neues Material; sonst wird von diesem ausgegangen
func material_editor(id: String) -> void:
	if _coop_block():
		return
	var custom := id.begins_with("custom:")
	var all: Dictionary = LevelContent.game_data().get("materials", {})
	var d: Dictionary = all.get(id.substr(7), {}).duplicate(true) if custom else {"base": id if id != "" else "stone"}
	var v := _window("Material-Editor", Vector2i(760, 620))
	var h := HBoxContainer.new()
	v.add_child(h)
	var form := VBoxContainer.new()
	form.custom_minimum_size.x = 380
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(form)
	var right := VBoxContainer.new()
	h.add_child(right)
	# Vorschau mit eigener kleiner Bühne: Kugel und Würfel
	var box := SubViewportContainer.new()
	box.custom_minimum_size = Vector2(320, 320)
	box.stretch = true
	right.add_child(box)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	box.add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1d1f25")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.72, 0.8)
	env.ambient_light_energy = 0.6
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	view.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.7, 0)
	sun.light_energy = 1.5
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 35.0
	cam.position = Vector3(0, 0.9, 4.2)
	cam.rotation.x = -0.2
	view.add_child(cam)
	var shapes: Array = []
	for spec in [["sphere", Vector3(-0.6, 0, 0)], ["box", Vector3(0.75, 0, 0)]]:
		var m := LevelEdits.make_shape(spec[0])
		m.position = spec[1]
		view.add_child(m)
		shapes.append(m)
	shapes[1].rotation.y = 0.7
	var show := func():
		var g := LevelContent.game_data()
		var mats: Dictionary = g.get("materials", {})
		mats[MAT_PREVIEW] = d
		g["materials"] = mats
		MatLib.clear_cache()
		for m in shapes:
			MatLib.apply(m, {"base": "custom:" + MAT_PREVIEW})
		mats.erase(MAT_PREVIEW)
		MatLib.clear_cache()
	F.hint(right, "Mit der Maus über die Vorschau ziehen dreht die Formen.")
	box.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			for m in shapes:
				m.rotate_y(e.relative.x * 0.01)
				m.rotate_x(e.relative.y * 0.01))
	var name_edit := LineEdit.new()
	name_edit.text = id.substr(7) if custom else ""
	name_edit.placeholder_text = Lang.t("Name des Materials")
	F.row(form, "Name", name_edit, 130)
	var bases: Array = [["", "keine (nur Farbe / eigene Texturen)"]]
	for b in MatLib.WORLD_MATS + MatLib.NAMED_MATS:
		bases.append([b, b])
	var src := func() -> Dictionary:
		return MatLib.sources(String(d.get("base", "")), null)
	F.row(form, "Grundlage", F.option(bases, d.get("base", ""), func(x):
		d["base"] = x
		show.call()), 130)
	F.row(form, "Farbton", F.color(Color.from_string(String(d.get("tint", "")), src.call().get("tint", Color.WHITE)), func(c):
		d["tint"] = c.to_html(false)
		show.call()), 130)
	var num := func(label: String, key: String, fallback: float, lo: float, hi: float, step: float):
		F.row(form, label, F.spin(float(d.get(key, fallback)), lo, hi, step, func(x):
			d[key] = x
			show.call()), 130)
	var s0: Dictionary = src.call()
	num.call("Rauheit", "roughness", float(s0.get("roughness", 0.9)), 0, 1, 0.01)
	num.call("Metall", "metallic", float(s0.get("metallic", 0.0)), 0, 1, 0.01)
	num.call("Normal-Stärke", "normal_strength", float(s0.get("normal_strength", 1.0)), 0, 4, 0.05)
	num.call("Kacheln je Meter", "scale", float(s0.get("scale", Vector2.ONE).x) if not custom else 0.5, 0.02, 20, 0.02)
	F.row(form, "Leuchtfarbe", F.color(Color.from_string(String(d.get("emission", "")), Color.BLACK), func(c):
		d["emission"] = c.to_html(false)
		show.call()), 130)
	num.call("Leuchtstärke", "emission_energy", 0.0, 0, 30, 0.1)
	for k in MAP_NAMES:
		var b := F.button(String(d.get(k, "")).get_file() if d.has(k) else "wählen …", func(): pass)
		b.pressed.connect(func():
			_file_dialog(MAP_NAMES[k], PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Bilder"]), false, func(p):
				var n := _safe(name_edit.text if name_edit.text != "" else "material")
				var dest := "res://assets/custom/materials/%s/%s.%s" % [n, k, String(p).get_extension().to_lower()]
				if _copy(p, dest):
					d[k] = dest
					if is_instance_valid(b):
						b.text = dest.get_file()
					show.call()))
		F.row(form, MAP_NAMES[k], b, 130)
	v.add_child(F.button("Speichern", func():
		var n := _safe(name_edit.text) if name_edit.text != "" else ""
		if n == "":
			ed.status(Lang.t("Bitte einen Namen für das Material eingeben."))
			return
		var g := LevelContent.game_data().duplicate(true)
		if not g.has("materials"):
			g["materials"] = {}
		g.materials[n] = d
		LevelContent.save_game_data(g)
		ed.doc.game["materials"] = g.materials
		MatLib.clear_cache()
		ed.thumbs.cache.erase("mat:custom:" + n)
		ed.remat()
		close()
		ed.status(Lang.t("Material „%s“ gespeichert.") % n)))
	show.call()


# ================================================================ Import

func _file_dialog(title: String, filters: PackedStringArray, multi: bool, done: Callable) -> void:
	var d := FileDialog.new()
	d.title = title
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILES if multi else FileDialog.FILE_MODE_OPEN_FILE
	d.filters = filters
	d.use_native_dialog = true
	d.theme = ed.ui_theme
	d.content_scale_factor = ed.ui_scale
	if multi:
		d.files_selected.connect(func(p):
			d.queue_free()
			done.call(Array(p)))
	else:
		d.file_selected.connect(func(p):
			d.queue_free()
			done.call(p))
	d.canceled.connect(func(): d.queue_free())
	add_child(d)
	d.popup_centered(Vector2i(mini(900, get_tree().root.size.x - 80), mini(600, get_tree().root.size.y - 80)))


static func _safe(name: String) -> String:
	var out := ""
	for ch in name.to_lower():
		out += ch if ch in "abcdefghijklmnopqrstuvwxyz0123456789_-" else "_"
	return out if out != "" else "datei"


static func _copy(from: String, to: String) -> bool:
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	return DirAccess.copy_absolute(from, ProjectSettings.globalize_path(to)) == OK


func import_asset() -> void:
	if _coop_block():
		return
	close()
	_file_dialog("3D-Modell importieren (glTF)", PackedStringArray(["*.glb, *.gltf ; glTF-Modelle"]), false, func(path: String):
		var res := import_model(path)
		if res == "":
			message("Import", Lang.t("Die Datei konnte nicht importiert werden:\n") + path)
			return
		refresh_assets()
		ed.status(Lang.t("Importiert: %s (im Asset-Browser unter „Importiert“)") % res.get_file())
		ed.add_entry({"asset": _asset(res), "name": res.get_file().get_basename()}))


static func import_model(path: String) -> String:
	var dir := "res://assets/custom/models/" + _safe(path.get_file().get_basename())
	var dest := dir.path_join(path.get_file())
	if not _copy(path, dest):
		return ""
	if path.get_extension().to_lower() == "gltf":
		# verknüpfte Puffer und Texturen mitnehmen
		var j = JSON.parse_string(FileAccess.get_file_as_string(path))
		if j is Dictionary:
			for group in ["buffers", "images"]:
				for e in j.get(group, []):
					var uri := String(e.get("uri", ""))
					if uri != "" and not uri.begins_with("data:") and not uri.contains(".."):
						_copy(path.get_base_dir().path_join(uri.uri_decode()), dir.path_join(uri.uri_decode()))
	var test := LevelContent.load_scene(dest)
	if test == null:
		return ""
	test.free()
	return dest


const MAP_KEYS = {
	"albedo": ["albedo", "basecolor", "base_color", "diffuse", "color", "_col", "_alb"],
	"normal": ["normal", "_nrm", "_nor"],
	"rough": ["rough"],
	"metal": ["metal"],
	"ao": ["_ao", "occlusion", "ambient"],
	"height": ["height", "disp", "bump"],
}
const MAP_NAMES = {"albedo": "Farbe (Albedo)", "normal": "Normal-Map", "rough": "Rauheit", "metal": "Metall", "ao": "Verschattung (AO)", "height": "Height-Map"}


static func guess_map(file: String) -> String:
	var f := file.to_lower().get_basename()
	for k in ["normal", "rough", "metal", "height", "ao", "albedo"]:
		for word in MAP_KEYS[k]:
			if f.contains(word):
				return k
	return ""


func import_material(paths: Dictionary = {}, name_ := "") -> void:
	if _coop_block():
		return
	var v := _window("Material importieren", Vector2i(560, 440))
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = Lang.t("Name des Materials")
	name_edit.text = name_
	F.row(v, "Name", name_edit, 130)
	var scale := F.spin(0.5, 0.02, 20, 0.02, func(_x): pass)
	F.row(v, "Kacheln je Meter", scale, 130)
	var keep := func() -> Array:
		return [name_edit.text]
	for k in MAP_NAMES:
		var b := F.button(String(paths.get(k, "")).get_file() if paths.has(k) else "wählen …", func():
			var n: Array = keep.call()
			_file_dialog(MAP_NAMES[k], PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Bilder"]), false, func(p):
				paths[k] = p
				import_material(paths, n[0])))
		F.row(v, MAP_NAMES[k], b, 130)
	v.add_child(F.button("Mehrere Dateien wählen (wird nach Namen zugeordnet)", func():
		var n: Array = keep.call()
		_file_dialog("Texturen wählen", PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Bilder"]), true, func(files: Array):
			for f in files:
				var k := guess_map(f.get_file())
				if k == "" and not paths.has("albedo"):
					k = "albedo"
				if k != "":
					paths[k] = f
			import_material(paths, n[0] if n[0] != "" else String(files[0].get_file()).get_basename().get_slice("_", 0)))))
	v.add_child(F.button("Material anlegen", func():
		var n := _safe(name_edit.text if name_edit.text != "" else String(paths.get("albedo", "material")).get_file().get_basename())
		if not paths.has("albedo"):
			ed.status(Lang.t("Bitte mindestens die Farb-Textur wählen."))
			return
		var entry := {"scale": scale.value}
		for k in paths:
			var dest := "res://assets/custom/materials/%s/%s.%s" % [n, k, String(paths[k]).get_extension().to_lower()]
			if _copy(paths[k], dest):
				entry[k] = dest
		var g := LevelContent.game_data().duplicate(true)
		if not g.has("materials"):
			g["materials"] = {}
		g.materials[n] = entry
		LevelContent.save_game_data(g)
		ed.doc.game["materials"] = g.materials
		MatLib.clear_cache()
		close()
		ed.status(Lang.t("Material „%s“ angelegt. Es steht jetzt in der Material-Auswahl.") % n)
		ed.inspector.rebuild()))


# ================================================================ Einstellungen und Tastenkürzel

func settings() -> void:
	var v := _window("Editor-Einstellungen", Vector2i(500, 620))
	var p = ed.prefs
	var num := func(label: String, key: String, lo: float, hi: float, step: float):
		F.row(v, label, F.spin(float(p.v(key)), lo, hi, step, func(x):
			p.put(key, x)
			ed.apply_prefs()), 190)
	var chk := func(label: String, key: String):
		F.row(v, label, F.check(bool(p.v(key)), func(x):
			p.put(key, x)
			ed.apply_prefs()), 190)
	v.add_child(F.label("Oberfläche"))
	var langs := OptionButton.new()
	langs.add_item("Deutsch")
	langs.add_item("English")
	langs.select(1 if String(p.v("language")) == "en" else 0)
	langs.item_selected.connect(func(i): ed.set_language("en" if i == 1 else "de"))
	F.row(v, "Sprache / Language", langs, 190)
	num.call("Größe der Oberfläche (0 = automatisch)", "ui_scale", 0, 3, 0.05)
	F.row(v, Lang.t("Vollbild (%s)") % p.combo_of("fullscreen"), F.check(bool(p.v("fullscreen")), func(x): ed.toggle_fullscreen()), 190)
	chk.call("Nach Löschen fragen", "confirm_delete")
	num.call("Automatisch speichern (Min.)", "autosave_min", 0, 60, 1)
	v.add_child(HSeparator.new())
	v.add_child(F.label("Kamera"))
	num.call("Flugtempo", "fly_speed", 1, 100, 1)
	num.call("Maus-Empfindlichkeit", "look_sens", 0.1, 4, 0.05)
	chk.call("Y-Achse umkehren", "invert_y")
	num.call("Sichtfeld °", "fov", 30, 110, 1)
	num.call("Sichtweite (m)", "far", 100, 4000, 50)
	v.add_child(HSeparator.new())
	v.add_child(F.label("Raster und Einrasten"))
	chk.call(Lang.t("Raster zeigen (%s)") % p.combo_of("toggle_grid"), "grid")
	num.call("Rasterweite (m)", "grid_step", 0.1, 20, 0.1)
	chk.call(Lang.t("Einrasten (%s)") % p.combo_of("toggle_snap"), "snap")
	num.call("Schritt Verschieben (m)", "snap_move", 0.01, 20, 0.01)
	num.call("Schritt Drehen (°)", "snap_rot", 1, 90, 1)
	num.call("Schritt Skalieren", "snap_scale", 0.01, 2, 0.01)
	F.hint(v, "Strg beim Verschieben kehrt das Einrasten kurz um.")
	v.add_child(HSeparator.new())
	v.add_child(F.label("Anzeige"))
	chk.call(Lang.t("Hitboxen (%s)") % p.combo_of("toggle_hitboxes"), "hitboxes")
	chk.call(Lang.t("Namen (%s)") % p.combo_of("toggle_labels"), "labels")
	chk.call("Event- und Teleport-Boxen", "triggers")
	v.add_child(HSeparator.new())
	v.add_child(F.button("Tastenkürzel …", keymap))


func keymap() -> void:
	var v := _window("Tastenkürzel", Vector2i(480, 640))
	F.hint(v, "Knopf drücken, dann die neue Tastenkombination. Esc bricht ab.")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var win := current
	var waiting := [null]
	for a in Prefs.ACTIONS:
		var id: String = a[0]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.text = ed.prefs.combo_of(id)
		b.custom_minimum_size.x = 170
		b.pressed.connect(func():
			waiting[0] = [id, b]
			b.text = Lang.t("Taste drücken …"))
		F.row(list, a[1], b, 230)
	win.window_input.connect(func(e):
		if waiting[0] == null or not (e is InputEventKey) or not e.pressed:
			return
		if e.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
			return
		var id: String = waiting[0][0]
		var b: Button = waiting[0][1]
		if e.keycode != KEY_ESCAPE:
			var keys: Dictionary = ed.prefs.v("keys").duplicate()
			keys[id] = Prefs.event_combo(e)
			ed.prefs.put("keys", keys)
			ed.refresh_menus()
		b.text = ed.prefs.combo_of(id)
		waiting[0] = null
		win.set_input_as_handled())
	v.add_child(F.button("Alle auf Standard", func():
		ed.prefs.put("keys", {})
		ed.refresh_menus()
		keymap()))


# ================================================================ Himmel und Atmosphäre

func atmosphere() -> void:
	var v := _window(Lang.t("Himmel, Wetter und Atmosphäre – ") + Lang.t(LevelContent.area_name(ed.doc.area)), Vector2i(500, 680))
	F.hint(v, Lang.t("Änderungen gelten sofort in der Ansicht „wie im Spiel“ (%s). ↺ stellt den Wert des Gebiets wieder her.") % ed.prefs.combo_of("view_game"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	var o: Dictionary = ed.world.env_opts
	var g: Dictionary = Gfx.AREAS.get(ed.doc.area, Gfx.AREAS.hub)
	var env: Dictionary = ed.doc.env
	var put := func(k: String, val):
		ed.change("Atmosphäre", [], func():
			if val == null:
				ed.doc.env.erase(k)
			else:
				ed.doc.env[k] = val, true)
		ed.queue_env()
	var reset := func(h: HBoxContainer, k: String):
		h.add_child(F.button("↺", func():
			put.call(k, null)
			atmosphere.call_deferred(), "Wert des Gebiets"))
	var col := func(label: String, k: String, fallback: Color):
		var c := F.color(Color.from_string(String(env.get(k, "")), fallback), func(x): put.call(k, x.to_html(false)))
		reset.call(F.row(box, label, c, 180), k)
	var num := func(label: String, k: String, fallback: float, lo: float, hi: float, step: float):
		reset.call(F.row(box, label, F.spin(float(env.get(k, fallback)), lo, hi, step, func(x): put.call(k, x)), 180), k)
	box.add_child(F.label("Himmel (Skybox)"))
	col.call("Himmel oben", "top", o.get("top", Color.BLACK))
	col.call("Horizont", "hor", o.get("hor", Color.GRAY))
	col.call("Unter dem Horizont", "bottom", o.get("bottom", o.get("hor", Color.GRAY).darkened(0.5)))
	num.call("Wolken-Deckung", "cloud_cover", g.cloud[0], 0, 1, 0.01)
	col.call("Wolken hell", "cloud_light", g.cloud[1])
	col.call("Wolken dunkel", "cloud_shadow", g.cloud[2])
	num.call("Wolken-Zug", "cloud_speed", g.cloud[3], 0, 10, 0.1)
	num.call("Sterne", "stars", g.cloud[5], 0, 1, 0.05)
	num.call("Wetterleuchten", "flash", g.get("flash", 0.0), 0, 3, 0.1)
	var img := F.button(String(env.get("sky_image", "")).get_file() if env.has("sky_image") else "Panoramabild wählen …", func():
		_file_dialog("Himmelsbild (360°-Panorama)", PackedStringArray(["*.png, *.jpg, *.jpeg, *.hdr, *.exr, *.webp ; Bilder"]), false, func(path: String):
			var dest := "res://assets/custom/sky/" + path.get_file()
			if _copy(path, dest):
				put.call("sky_image", dest)
			atmosphere()))
	reset.call(F.row(box, "Eigenes Himmelsbild", img, 180), "sky_image")
	box.add_child(HSeparator.new())
	box.add_child(F.label("Wetter"))
	reset.call(F.row(box, "Wetter / Teilchen", F.option(C.WEATHER, env.get("weather", ""), func(x): put.call("weather", x if x != "" else null)), 180), "weather")
	box.add_child(HSeparator.new())
	box.add_child(F.label("Nebel"))
	col.call("Nebelfarbe", "fog", o.get("fog", Color.GRAY))
	num.call("Nebeldichte", "fog_d", o.get("fog_d", 0.008), 0, 0.2, 0.001)
	num.call("Dunst (volumetrisch)", "vol_d", o.get("vol_d", 0.018), 0, 0.3, 0.001)
	num.call("Bodennebel", "mist", g.mist, 0, 0.5, 0.005)
	col.call("Bodennebel-Farbe", "mist_col", g.mist_col)
	box.add_child(HSeparator.new())
	box.add_child(F.label("Licht und Farbe"))
	col.call("Sonnenfarbe", "sun", o.get("sun", Color.WHITE))
	num.call("Sonnenstärke", "sun_e", o.get("sun_e", 1.2), 0, 8, 0.05)
	var rot: Vector3 = LevelContent.v3(env.get("sun_rot"), o.get("sun_rot", Vector3(-0.7, 2.6, 0)))
	reset.call(F.row(box, "Sonnenhöhe °", F.spin(-rad_to_deg(rot.x), 0, 90, 1, func(x):
		var r: Vector3 = LevelContent.v3(ed.doc.env.get("sun_rot"), o.get("sun_rot", Vector3(-0.7, 2.6, 0)))
		r.x = -deg_to_rad(x)
		put.call("sun_rot", LevelContent.arr(r))), 180), "sun_rot")
	reset.call(F.row(box, "Sonnenrichtung °", F.spin(rad_to_deg(rot.y), -180, 180, 1, func(x):
		var r: Vector3 = LevelContent.v3(ed.doc.env.get("sun_rot"), o.get("sun_rot", Vector3(-0.7, 2.6, 0)))
		r.y = deg_to_rad(x)
		put.call("sun_rot", LevelContent.arr(r))), 180), "sun_rot")
	col.call("Umgebungslicht", "amb", o.get("amb", Color.GRAY))
	num.call("Umgebungsstärke", "amb_e", o.get("amb_e", 0.9), 0, 6, 0.05)
	num.call("Belichtung", "exposure", o.get("exposure", 1.05), 0.2, 3, 0.02)
	num.call("Sättigung", "sat", o.get("sat", 0.95), 0, 2, 0.02)


# ================================================================ Glutmal-Reihenfolge

func bonfire_order() -> void:
	var v := _window("Glutmale: Reihenfolge und Namen", Vector2i(620, 640))
	F.hint(v, "So erscheinen die Glutmale beim Reisen. Gilt für alle Gebiete; gespeichert beim nächsten Speichern.")
	var all: Dictionary = ed.all_bonfires()
	var ids: Array = all.keys()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var move := func(i: int, d: int):
		# nur innerhalb desselben Gebiets vertauschen
		var j := i + d
		while j >= 0 and j < ids.size() and all[ids[j]][0] != all[ids[i]][0]:
			j += d
		if j < 0 or j >= ids.size():
			return
		var x = ids[i]
		ids[i] = ids[j]
		ids[j] = x
		ed.change("Glutmal-Reihenfolge", [], func(): ed.doc.game["bonfire_order"] = ids.duplicate())
		bonfire_order.call_deferred()
	var area := ""
	var sorted: Array = []
	for a in Areas.all_names():
		for id in ids:
			if all[id][0] == a:
				sorted.append(id)
	for n in sorted.size():
		var id: String = sorted[n]
		if all[id][0] != area:
			area = all[id][0]
			var head := F.label(Lang.t(LevelContent.area_name(area)))
			head.add_theme_font_override("font", T.font(700))
			list.add_child(head)
		var h := HBoxContainer.new()
		var name_edit := F.text(all[id][1], "Name", func(t):
			ed.change("Glutmal benennen", [], func():
				if not ed.doc.game.has("bonfire_names"):
					ed.doc.game["bonfire_names"] = {}
				ed.doc.game.bonfire_names[id] = t))
		name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(name_edit)
		var idl := F.label(id, true)
		idl.custom_minimum_size.x = 110
		idl.clip_text = true
		h.add_child(idl)
		h.add_child(F.button("↑", func(): move.call(ids.find(id), -1)))
		h.add_child(F.button("↓", func(): move.call(ids.find(id), 1)))
		if area == ed.doc.area:
			h.add_child(F.button("Zeigen", func():
				close()
				ed.show_record(id)))
		list.add_child(h)


# ================================================================ Cutscenes

func cutscenes(selected := "") -> void:
	close()
	ed.show_cutscenes(true, selected)


# ================================================================ Hilfe

func help() -> void:
	var p = ed.prefs
	var v := _window("Kurzanleitung", Vector2i(620, 600))
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.custom_minimum_size = Vector2(560, 440)
	var lines: Array = ["[b]Kamera[/b]",
		"Rechte Maustaste halten: umsehen, dabei W A S D fliegen, Q/E runter/hoch, Shift schneller, Mausrad Tempo",
		"Mausrad: vor/zurück · mittlere Taste (oder Alt+Linksklick): um den Blickpunkt drehen · mit Shift: verschieben",
		"Trackpad: zwei Finger drehen, mit Shift verschieben, Spreizen zoomt", "",
		"[b]Auswählen[/b]",
		"Linksklick wählt, Shift+Klick oder Strg/Kommando+Klick (Mac) ergänzt, Alt+Klick auf Gruppen wählt das einzelne Objekt",
		"Erneuter Klick an derselben Stelle: das Objekt dahinter · Rechtsklick (kurz): Liste aller Objekte unter der Maus", "",
		"[b]Bearbeiten[/b]",
		Lang.t("%s / %s / %s: verschieben, drehen, skalieren. Dann X, Y, Z (oder Klick auf eine Achse), mit Shift die Ebene.") % [p.combo_of("move"), p.combo_of("rotate"), p.combo_of("scale")],
		"Zahl tippen für genaue Werte. Linksklick/Enter bestätigt, Rechtsklick/Esc bricht ab. Strg rastet ein.",
		Lang.t("Flächen: %s wechselt vom Objekt in die Flächenauswahl, Klick wählt eine Fläche, %s extrudiert (X/Y/Z für die Richtung, Zahl tippen, Enter).") % [p.combo_of("face_mode"), p.combo_of("extrude")], "",
		"[b]Alle Tasten[/b]"]
	lines = lines.map(func(l): return Lang.t(l))
	for a in Prefs.ACTIONS:
		lines.append("%s  —  %s" % [p.combo_of(a[0]), Lang.t(a[1])])
	t.text = "\n".join(lines)
	v.add_child(t)
