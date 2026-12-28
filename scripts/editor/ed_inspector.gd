extends ScrollContainer
const Lang = preload("res://scripts/editor/ed_lang.gd")
# Eigenschaften der Auswahl (rechts unten).

const F = preload("res://scripts/editor/ed_fields.gd")
const C = preload("res://scripts/editor/ed_catalog.gd")
const T = preload("res://scripts/editor/ed_theme.gd")
const Doc = preload("res://scripts/editor/ed_doc.gd")
const LevelEdits = preload("res://scripts/world/level_edits.gd")

var ed			# Level-Editor
var box: VBoxContainer
var open_sections: Dictionary = {}
var transform_spins: Array = []


func setup(editor) -> void:
	ed = editor
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(box)


func rebuild() -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	transform_spins = []
	if ed.world == null:
		return
	var ids: Array = ed.selection.filter(func(i): return ed.doc.alive(i))
	if ids.is_empty():
		F.hint(box, Lang.t("Nichts ausgewählt.\n\nLinksklick wählt ein Objekt, Shift+Klick mehrere. Erneuter Klick an derselben Stelle wählt das Objekt dahinter.\n\n%s öffnet das Hinzufügen-Menü.") % ed.prefs.combo_of("add"))
		return
	var id: String = ed.active if ed.active in ids else ids[0]
	var rec: Dictionary = ed.doc.recs[id]
	var group: Dictionary = ed.doc.group_of(id)
	if not group.is_empty() and ids.size() > 1:
		_group(group)
	_header(rec, ids)
	if rec.type != "collider":
		_transform(rec)
	if ids.size() == 1:
		_props(rec)
		_hitbox(rec)
	if rec.kind != "ent" and rec.type in ["object"]:
		_material(rec, ids)


# Nur die Zahlen der Lage neu schreiben (während des Ziehens)
func update_transform() -> void:
	if transform_spins.is_empty() or not ed.doc.alive(ed.active):
		return
	var rec: Dictionary = ed.doc.recs[ed.active]
	var vals := [rec.p, rec.r * (180.0 / PI), rec.s]
	for i in transform_spins.size():
		for k in 3:
			transform_spins[i][k].set_value_no_signal(vals[i][k])


func _header(rec: Dictionary, ids: Array) -> void:
	var title := Label.new()
	title.add_theme_font_override("font", T.font(700))
	title.add_theme_font_size_override("font_size", 14)
	title.text = ed.display_name(rec.id) if ids.size() == 1 else Lang.t("%d Objekte ausgewählt") % ids.size()
	title.clip_text = true
	box.add_child(title)
	F.hint(box, "%s · %s" % [C.TYPE_NAMES.get(rec.type, rec.type), "neu gesetzt" if rec.kind == "add" or rec.get("custom", false) else "aus dem Gebiet"])
	var h := HBoxContainer.new()
	h.add_child(F.button("Duplizieren", ed.duplicate_selection, ed.prefs.combo_of("duplicate")))
	h.add_child(F.button("Löschen", ed.delete_selection, ed.prefs.combo_of("delete")))
	if ids.size() > 1:
		h.add_child(F.button("Gruppieren", ed.group_selection, ed.prefs.combo_of("group")))
	h.add_child(F.button("Fokus", ed.focus_selection, ed.prefs.combo_of("focus")))
	box.add_child(h)


func _group(g: Dictionary) -> void:
	var s := F.section(box, "Gruppe", open_sections)
	F.row(s, "Name", F.text(g.name, "Gruppe", func(t):
		ed.change("Gruppe umbenennen", [], func(): g_by_id(g.id).name = t)
		ed.refresh_outliner()))
	F.vec(s, "Ursprung", g.origin, -5000, 5000, 0.01, func(v):
		ed.change("Ursprung verschieben", [], func(): g_by_id(g.id).origin = v, true))
	var h := HBoxContainer.new()
	h.add_child(F.button("Mitte", ed.set_origin.bind("center"), "Ursprung in die Mitte der Gruppe"))
	h.add_child(F.button("Aktives", ed.set_origin.bind("active"), "Ursprung auf das zuletzt angeklickte Objekt"))
	h.add_child(F.button("Boden", ed.set_origin.bind("floor"), "Ursprung unten in die Mitte"))
	h.add_child(F.button("Mit Maus setzen", ed.start_origin_move, Lang.t("Nur den Ursprung verschieben (%s)") % ed.prefs.combo_of("move")))
	s.add_child(h)
	s.add_child(F.button("Gruppe lösen", ed.ungroup_selection, ed.prefs.combo_of("ungroup")))


func g_by_id(id: String) -> Dictionary:
	for g in ed.doc.groups:
		if g.id == id:
			return g
	return {}


func _transform(rec: Dictionary) -> void:
	var s := F.section(box, "Transformation", open_sections)
	var id: String = rec.id
	transform_spins.append(F.vec(s, "Position", rec.p, -5000, 5000, 0.001, func(v):
		ed.change("Position", [id], func(): ed.doc.recs[id].p = v, true)))
	transform_spins.append(F.vec(s, "Drehung °", rec.r * (180.0 / PI), -360, 360, 0.1, func(v):
		ed.change("Drehung", [id], func(): ed.doc.recs[id].r = v * (PI / 180.0), true)))
	if rec.kind != "ent":
		transform_spins.append(F.vec(s, "Skalierung", rec.s, -100, 100, 0.001, func(v):
			ed.change("Skalierung", [id], func(): ed.doc.recs[id].s = v, true)))


# ---------------------------------------------------------------- Eigenschaften je Art

func _prop(id: String, key: String, value, rebuild_ := false) -> void:
	ed.change(Lang.t("Eigenschaft %s") % key, [id], func(): ed.doc.recs[id].props[key] = value, true)
	if rebuild_:
		rebuild.call_deferred()


func _unprop(id: String, key: String) -> void:
	ed.change(Lang.t("Zurücksetzen %s") % key, [id], func(): ed.doc.recs[id].props.erase(key))
	rebuild.call_deferred()


func _text(s: Node, id: String, p: Dictionary, key: String, name: String, ph: String) -> void:
	F.row(s, name, F.text(String(p.get(key, "")), ph, func(t):
		if t == "" and not ed.doc.recs[id].get("custom", false):
			_unprop(id, key)
		else:
			_prop(id, key, t)))


func _num(s: Node, id: String, p: Dictionary, key: String, name: String, fallback: float, lo: float, hi: float, step: float) -> void:
	F.row(s, name, F.spin(float(p.get(key, fallback)), lo, hi, step, func(v): _prop(id, key, v)))


func _enum(s: Node, id: String, p: Dictionary, key: String, name: String, items: Array, fallback, rebuild_ := false) -> void:
	F.row(s, name, F.option(items, p.get(key, fallback), func(v): _prop(id, key, v, rebuild_)))


func _bool(s: Node, id: String, p: Dictionary, key: String, name: String, fallback: bool) -> void:
	F.row(s, name, F.check(bool(p.get(key, fallback)), func(v): _prop(id, key, v, true)))


func _props(rec: Dictionary) -> void:
	if rec.kind != "ent":
		if rec.kind == "add":
			var s0 := F.section(box, "Objekt", open_sections)
			var id0: String = rec.id
			F.row(s0, "Name", F.text(rec.get("name", ""), "Name", func(t):
				ed.change("Umbenennen", [id0], func(): ed.doc.recs[id0]["name"] = t)
				ed.refresh_outliner()))
			var tags: Array = ed.phase_tags()
			if tags.size() > 1:
				F.row(s0, "Sichtbar in", F.option(tags, rec.get("phase", ""), func(v):
					ed.change("Sichtbarkeit", [id0], func(): ed.doc.recs[id0]["phase"] = v)))
			F.hint(s0, String(rec.get("shape", "")) if rec.get("shape", "") != "" else "%s %s" % [rec.get("scene", ""), rec.get("child", "")])
		return
	var id: String = rec.id
	var p: Dictionary = rec.props
	var custom: bool = rec.get("custom", false)
	var s := F.section(box, C.TYPE_NAMES.get(rec.type, rec.type), open_sections)
	match rec.type:
		"enemy":
			s.add_child(F.button("Animationen ansehen …", ed.show_animations))
			var d: Dictionary = EnemyData.get_type(String(p.get("kind", "hollow")))
			_enum(s, id, p, "kind", "Art", C.enemies(), "hollow", true)
			_text(s, id, p, "name", "Name", String(d.get("name", "")))
			_num(s, id, p, "hp", "Lebenspunkte", float(d.get("hp", 100)), 1, 100000, 1)
			_num(s, id, p, "runes", "Runen", float(d.get("runes", 100)), 0, 1000000, 1)
			_num(s, id, p, "size", "Größe ×", 1.0, 0.2, 6, 0.05)
			_num(s, id, p, "dmg", "Schaden ×", 1.0, 0, 20, 0.05)
			_enum(s, id, p, "spawn", "Erscheint", [["start", "von Anfang an"], ["event", "erst durch ein Event"]], "start")
			_items(F.section(box, "Beute beim Tod", open_sections), id, "loot", true)
		"boss":
			s.add_child(F.button("Animationen ansehen …", ed.show_animations))
			var bid := String(p.get("boss", "wendel"))
			Boss.over = {}
			var info: Dictionary = Boss.info(bid)
			var st: Dictionary = Boss.KITS[bid].new().stats() if Boss.KITS.has(bid) else {}
			if custom:
				_enum(s, id, p, "boss", "Boss", C.bosses(), "wendel", true)
				_num(s, id, p, "radius", "Arena-Radius", 14.0, 6, 60, 0.5)
				F.hint(s, "Nebeltor und Arena liegen um die Position. Jeder Boss kann pro Spielstand nur einmal besiegt werden.")
			_text(s, id, p, "name", "Name", String(info.get("name", "")))
			_num(s, id, p, "hp", "Lebenspunkte", float(st.get("hp", 1000)), 1, 1000000, 10)
			_num(s, id, p, "runes", "Runen", float(info.get("runes", 1000)), 0, 10000000, 100)
			_num(s, id, p, "glut", "Glutsteine", float(info.get("glut", 0)), 0, 99, 1)
			_num(s, id, p, "size", "Größe ×", 1.0, 0.3, 4, 0.05)
			_num(s, id, p, "dmg", "Schaden ×", 1.0, 0, 20, 0.05)
			_items(F.section(box, "Zusätzliche Beute", open_sections), id, "loot", true)
			_phases(F.section(box, "Phasen und Arenen", open_sections), id, p, int(info.get("phases", 1)))
		"npc":
			s.add_child(F.button("Animationen ansehen …", ed.show_animations))
			var look: Dictionary = Npc.LOOK.get(String(p.get("look", "lenz")), {})
			if custom:
				_enum(s, id, p, "look", "Aussehen", C.npcs(), "lenz", true)
			_text(s, id, p, "name", "Name", String(look.get("name", "")))
			_num(s, id, p, "hp", "Lebenspunkte", float(look.get("hp", 200)), 1, 100000, 10)
			_num(s, id, p, "scale", "Größe ×", float(look.get("scale", 1.0)), 0.3, 4, 0.02)
			s.add_child(F.label("Eigener Dialog (eine Zeile je Textfeld)", true))
			s.add_child(F.multiline(String(p.get("lines", "")), func(t): _prop(id, "lines", t)))
			if not custom:
				F.hint(s, "Leer = Gespräch aus der Geschichte.")
			_items(F.section(box, "Zusätzliche Beute beim Tod", open_sections), id, "loot", false)
		"item", "chest":
			_items(s, id, "items", false)
		"tablet":
			_text(s, id, p, "title", "Überschrift", "Steintafel")
			s.add_child(F.label("Text (eine Zeile je Textfeld)", true))
			s.add_child(F.multiline(String(p.get("text", "")), func(t): _prop(id, "text", t)))
		"bonfire":
			_text(s, id, p, "title", "Name", "Glutmal")
			s.add_child(F.button("Reihenfolge aller Glutmale …", ed.dialogs.bonfire_order))
		"door":
			_enum(s, id, p, "look", "Aussehen", C.LOOKS_DOOR, "gitter")
			_num(s, id, p, "width", "Breite", 4.0, 0.5, 60, 0.1)
			_num(s, id, p, "height", "Höhe", 4.0, 0.5, 40, 0.1)
			F.hint(s, Lang.t("Kennung für Hebel und Events: %s") % ed.ent_name(id))
		"lever":
			_enum(s, id, p, "look", "Aussehen", C.LOOKS_LEVER, "hebel")
			_text(s, id, p, "prompt", "Aufforderung", "Hebel ziehen")
			_text(s, id, p, "msg", "Meldung", "")
			_bool(s, id, p, "once", "Nur einmal", true)
			_actions(F.section(box, "Löst aus", open_sections), id)
		"wall", "illusion":
			var wsize := LevelContent.v3(p.get("size"), Vector3(4, 3, 0.5))
			F.vec(s, "Größe", wsize, 0.1, 500, 0.1, func(v): _prop(id, "size", LevelContent.arr(v), true))
			if rec.type == "illusion":
				_enum(s, id, p, "mat", "Material", MatLib.WORLD_MATS.map(func(m): return [m, m]), "brick", true)
				F.hint(s, "Sieht wie eine Wand aus und verschwindet, wenn die Spielfigur sie untersucht.")
		"torch":
			_enum(s, id, p, "kind", "Art", C.TORCHES, "torch", true)
		"hint":
			_num(s, id, p, "radius", "Radius", 4.0, 0.5, 60, 0.5)
			s.add_child(F.label("Text", true))
			s.add_child(F.multiline(String(p.get("text", "")), func(t): _prop(id, "text", t)))
		"inspect", "keyitem", "keyhole":
			if rec.type == "keyitem":
				_text(s, id, p, "label", "Name", "Schlüssel")
			else:
				_text(s, id, p, "prompt", "Aufforderung", "Untersuchen")
			s.add_child(F.label("Text", true))
			s.add_child(F.multiline(String(p.get("text", "")), func(t): _prop(id, "text", t)))
			if rec.type == "keyhole":
				_text(s, id, p, "msg", "Meldung beim Öffnen", "")
		"puzzle":
			F.hint(s, "Teil eines Rätsels oder einer Abkürzung. Er lässt sich verschieben, die Lösung bleibt wie im Spiel.")
		"passage":
			_teleport_target(s, id, p)
			_text(s, id, p, "banner", "Text bei Ankunft", "leer = Ortsname")
			F.hint(s, "Unverändert ist das der nahtlose Gang ins Nachbargebiet. Wird er geändert oder verschoben, arbeitet er wie eine Teleporter-Box. Löschen verschließt ihn.")
			s.add_child(F.button("Ortsnamen ändern …", ed.dialogs.area_names))
		"teleport", "event":
			var size := LevelContent.v3(p.get("size"), Vector3(2, 2, 2))
			F.vec(s, "Größe", size, 0.1, 500, 0.1, func(v): _prop(id, "size", LevelContent.arr(v)))
			_enum(s, id, p, "trigger", "Auslösen", [["enter", "beim Betreten"], ["key", "mit Interaktionstaste"]], "enter", true)
			if p.get("trigger", "enter") == "key":
				_text(s, id, p, "prompt", "Aufforderung", "Benutzen")
			_bool(s, id, p, "once", "Nur einmal", rec.type == "event")
			if rec.type == "teleport":
				_teleport_target(s, id, p)
				_text(s, id, p, "banner", "Text bei Ankunft", "leer = Ortsname")
			_actions(F.section(box, "Löst zusätzlich aus" if rec.type == "teleport" else "Löst aus", open_sections), id)
		"light":
			F.row(s, "Farbe", F.color(Color.from_string(String(p.get("color", "")), Color(1, 0.75, 0.45)), func(c): _prop(id, "color", c.to_html(false))))
			_num(s, id, p, "energy", "Stärke", 2.0, 0, 50, 0.1)
			_num(s, id, p, "range", "Reichweite", 8.0, 0.5, 100, 0.5)


const THEMES = [["", "wie im Spiel"], ["none", "keine (normales Gebiet)"], ["inferno", "Flammenhof"], ["dream", "Traum"], ["blizzard", "Schneesturm"], ["clouds", "Wolkenmeer"], ["cosmos", "Sternenraum"], ["kluft", "Aschesturm"]]


func _phases(s: Node, id: String, p: Dictionary, count: int) -> void:
	var h := HBoxContainer.new()
	var shown: int = ed.phase_view.get("phase", 0) if ed.phase_view.get("id", "") == id else 0
	for n in count + 1:
		var b := F.button("Aus" if n == 0 else ["Phase I", "Phase II", "Phase III"][n - 1], func():
			ed.show_boss_phase(id, n)
			rebuild.call_deferred())
		b.toggle_mode = true
		b.set_pressed_no_signal(n == shown)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	s.add_child(h)
	for n in range(2, count + 1):
		_enum(s, id, p, "theme%d" % n, Lang.t("Arena %s") % ["II", "III"][n - 2], THEMES, "")
	F.hint(s, "„Phase“ zeigt Gestalt und Arena direkt in der Ansicht. Eigene Objekte erscheinen nur in einer Phase, wenn man bei ihnen „Sichtbar in“ einstellt. Ihre Animationen: Menü Ansicht, Animationsvorschau.")


func _teleport_target(s: Node, id: String, p: Dictionary) -> void:
	var areas: Array = [["", "dieses Gebiet"]]
	for a in Areas.all_names():
		areas.append([a, LevelContent.area_name(a)])
	F.row(s, "Zielgebiet", F.option(areas, p.get("area", ""), func(v):
		ed.change("Zielgebiet", [id], func():
			ed.doc.recs[id].props.area = v
			ed.doc.recs[id].props.target = "")
		rebuild.call_deferred()))
	var has_pos: bool = p.has("pos")
	F.row(s, "Ziel", F.option([["spot", "Glutmal / Teleporter"], ["pos", "freie Position"]], "pos" if has_pos else "spot", func(v):
		ed.change("Zielart", [id], func():
			if v == "pos":
				var rec: Dictionary = ed.doc.recs[id]
				rec.props["pos"] = LevelContent.arr(rec.p + Vector3(0, 0, 4))
			else:
				ed.doc.recs[id].props.erase("pos"))
		rebuild.call_deferred()))
	if has_pos:
		F.vec(s, "Position", LevelContent.v3(p.pos), -5000, 5000, 0.01, func(v): _prop(id, "pos", LevelContent.arr(v)))
		if String(p.get("area", "")) == "":
			s.add_child(F.button("Ziel = Kamerablickpunkt", func(): _prop(id, "pos", LevelContent.arr(ed.view_point()), true)))
	else:
		F.row(s, "Zielpunkt", F.option(ed.targets_of(String(p.get("area", "")), id), p.get("target", ""), func(v): _prop(id, "target", v)))
	_bool(s, id, p, "fade", "Überblenden", true)


# ---------------------------------------------------------------- Listen: Gegenstände und Aktionen

func _list_of(id: String, key: String) -> Array:
	return (ed.doc.recs[id].props.get(key, []) as Array).duplicate(true)


func _store(id: String, key: String, list: Array, rebuild_ := true) -> void:
	_prop(id, key, list, rebuild_)


func _value_control(kind: String, value, cb: Callable) -> Control:
	if LevelContent.is_countable(kind):
		return F.spin(float(value), 1, 1000000, 1, func(v): cb.call(int(v)))
	var values := LevelContent.item_values(kind)
	if values.is_empty():
		return F.label("")
	return F.option(values.keys().map(func(k): return [k, values[k]]), value, cb)


static func _default_value(kind: String):
	if LevelContent.is_countable(kind):
		return 500 if kind == "runes" else 1
	var values := LevelContent.item_values(kind)
	return values.keys()[0] if not values.is_empty() else 1


func _items(s: Node, id: String, key: String, with_chance: bool) -> void:
	var list := _list_of(id, key)
	var kinds: Array = LevelContent.ITEM_KINDS.keys().map(func(k): return [k, LevelContent.ITEM_KINDS[k]])
	for i in list.size():
		var it: Dictionary = list[i]
		var h := HBoxContainer.new()
		var kind := String(it.get("kind", "runes"))
		var k_opt := F.option(kinds, kind, func(v):
			var l := _list_of(id, key)
			l[i] = {"kind": v, "value": _default_value(v), "chance": l[i].get("chance", 1.0)}
			_store(id, key, l))
		k_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(k_opt)
		var val := _value_control(kind, it.get("value", 1), func(v):
			var l := _list_of(id, key)
			l[i]["value"] = v
			l[i].erase("label")
			_store(id, key, l, false))
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(val)
		h.add_child(F.button("✕", func():
			var l := _list_of(id, key)
			l.remove_at(i)
			_store(id, key, l), "Entfernen"))
		s.add_child(h)
		if with_chance:
			F.row(s, "Chance %", F.spin(float(it.get("chance", 1.0)) * 100.0, 0, 100, 1, func(v):
				var l := _list_of(id, key)
				l[i]["chance"] = v / 100.0
				_store(id, key, l, false)))
	s.add_child(F.button("+ Gegenstand", func():
		var l := _list_of(id, key)
		l.append({"kind": "runes", "value": 500})
		_store(id, key, l)))


func _default_action(type: String) -> Dictionary:
	match type:
		"open_door":
			var d: Array = ed.door_ids()
			return {"type": type, "door": d[0][0] if not d.is_empty() else ""}
		"cutscene": return {"type": type, "name": ed.doc.cutscenes.keys()[0] if not ed.doc.cutscenes.is_empty() else "story:arrival"}
		"message": return {"type": type, "text": "…"}
		"sound": return {"type": type, "name": "bell-2"}
		"music": return {"type": type, "name": "boss1"}
		"spawn":
			var e: Array = ed.event_enemies()
			return {"type": type, "enemy": e[0][0] if not e.is_empty() else ""}
		"give": return {"type": type, "kind": "runes", "value": 500}
		"teleport": return {"type": type, "area": "", "target": "hub_fire", "fade": true}
		"weather": return {"type": type, "kind": "rain"}
		"flag": return {"type": type, "flag": "meine_flagge"}
		"wait": return {"type": type, "time": 1.0}
	return {"type": type}


func _actions(s: Node, id: String) -> void:
	var list := _list_of(id, "actions")
	var types: Array = LevelEvents.ACTION_TYPES.keys().map(func(k): return [k, LevelEvents.ACTION_TYPES[k]])
	for i in list.size():
		var a: Dictionary = list[i]
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", T.box(T.FIELD, T.LINE, 4, 6, 4))
		var v := VBoxContainer.new()
		panel.add_child(v)
		s.add_child(panel)
		var h := HBoxContainer.new()
		var t := F.option(types, a.type, func(nt):
			var l := _list_of(id, "actions")
			l[i] = _default_action(nt)
			_store(id, "actions", l))
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		h.add_child(F.button("↑", func():
			var l := _list_of(id, "actions")
			if i > 0:
				var x = l[i]
				l[i] = l[i - 1]
				l[i - 1] = x
				_store(id, "actions", l), "Nach oben"))
		h.add_child(F.button("✕", func():
			var l := _list_of(id, "actions")
			l.remove_at(i)
			_store(id, "actions", l), "Entfernen"))
		v.add_child(h)
		var put := func(k: String, val, rb := false):
			var l := _list_of(id, "actions")
			l[i][k] = val
			_store(id, "actions", l, rb)
		match String(a.type):
			"open_door":
				F.row(v, "Tür", F.option(ed.door_ids(), a.get("door", ""), func(x): put.call("door", x)), 70)
			"cutscene":
				F.row(v, "Cutscene", F.option(ed.doc.cutscenes.keys().map(func(n): return [n, n]) + LevelEvents.story_cutscenes(), a.get("name", ""), func(x): put.call("name", x)), 70)
				v.add_child(F.button("Cutscenes bearbeiten …", ed.dialogs.cutscenes))
			"message":
				F.row(v, "Text", F.text(String(a.get("text", "")), "Text", func(x): put.call("text", x)), 70)
			"sound":
				F.row(v, "Klang", F.option(C.SOUNDS.map(func(n): return [n, n]), a.get("name", ""), func(x): put.call("name", x)), 70)
			"music":
				F.row(v, "Stück", F.option(C.MUSIC.map(func(n): return [n, n if n != "" else "Stille"]), a.get("name", ""), func(x): put.call("name", x)), 70)
			"spawn":
				F.row(v, "Gegner", F.option(ed.event_enemies(), a.get("enemy", ""), func(x): put.call("enemy", x)), 70)
				F.hint(v, "Zur Auswahl stehen Gegner mit „Erscheint: erst durch ein Event“.")
			"give":
				F.row(v, "Art", F.option(LevelContent.ITEM_KINDS.keys().map(func(k): return [k, LevelContent.ITEM_KINDS[k]]), a.get("kind", "runes"), func(x):
					var l := _list_of(id, "actions")
					l[i] = {"type": "give", "kind": x, "value": _default_value(x)}
					_store(id, "actions", l)), 70)
				F.row(v, "Wert", _value_control(String(a.get("kind", "runes")), a.get("value", 1), func(x): put.call("value", x)), 70)
			"teleport":
				var areas: Array = [["", "dieses Gebiet"]]
				for ar in Areas.all_names():
					areas.append([ar, LevelContent.area_name(ar)])
				F.row(v, "Gebiet", F.option(areas, a.get("area", ""), func(x): put.call("area", x, true)), 70)
				F.row(v, "Ziel", F.option(ed.targets_of(String(a.get("area", "")), id), a.get("target", ""), func(x): put.call("target", x)), 70)
			"weather":
				F.row(v, "Wetter", F.option(C.WEATHER.slice(1), a.get("kind", "rain"), func(x): put.call("kind", x)), 70)
			"flag":
				F.row(v, "Flagge", F.text(String(a.get("flag", "")), "name", func(x): put.call("flag", x)), 70)
			"wait":
				F.row(v, "Sekunden", F.spin(float(a.get("time", 1.0)), 0, 120, 0.1, func(x): put.call("time", x)), 70)
	s.add_child(F.button("+ Aktion", func():
		var l := _list_of(id, "actions")
		l.append(_default_action("message"))
		_store(id, "actions", l)))


# ---------------------------------------------------------------- Material

func _material(rec: Dictionary, ids: Array) -> void:
	var s := F.section(box, "Material", open_sections)
	var m: Dictionary = rec.mat
	var targets: Array = ids.filter(func(i): return ed.doc.recs[i].kind != "ent" and ed.doc.recs[i].type == "object")
	var preview := TextureRect.new()
	preview.custom_minimum_size = Vector2(120, 120)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	s.add_child(preview)
	var rid: String = rec.id
	var draw_preview := func():
		var cur: Dictionary = (ed.doc.recs[rid].mat as Dictionary).duplicate(true)
		var key := "spec:%s:%s" % [rid if String(cur.get("base", "")) == "" else "", JSON.stringify(cur)]
		ed.thumbs.request(key, func():
			var n := LevelEdits.make_shape("sphere")
			if String(cur.get("base", "")) == "":
				var source: Dictionary = ed.material_sources(rid)
				if source.has("albedo"):
					var sm := StandardMaterial3D.new()
					sm.albedo_texture = source.albedo
					sm.albedo_color = source.get("tint", Color.WHITE)
					sm.uv1_scale = Vector3(2, 2, 2)
					n.material_override = sm
			if not cur.is_empty():
				MatLib.apply(n, cur)
			return n, func(tex):
				if is_instance_valid(preview):
					preview.texture = tex)
	draw_preview.call()
	var put := func(key: String, value, rb := false):
		ed.change("Material", targets, func():
			for i in targets:
				ed.doc.recs[i].mat[key] = value, true)
		draw_preview.call()
		if rb:
			rebuild.call_deferred()
	var h := HBoxContainer.new()
	var pick := F.button("", ed.dialogs.material_picker.bind(func(v): put.call("base", v, true)), "Material wählen")
	pick.text = String(m.get("base", "")).trim_prefix("custom:") if String(m.get("base", "")) != "" else Lang.t("Original")
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(pick)
	h.add_child(F.button("Importieren …", ed.dialogs.import_material))
	F.row(s, "Material", h)
	s.add_child(F.button("Im Material-Editor öffnen", ed.dialogs.material_editor.bind(String(m.get("base", "")))))
	var src: Dictionary = ed.material_sources(rec.id)
	F.row(s, "Farbton", F.color(Color.from_string(String(m.get("tint", "")), src.get("tint", Color.WHITE)), func(c): put.call("tint", c.to_html(false))))
	var sc: Array = m.get("uv_scale", [1.0, 1.0])
	var sh := HBoxContainer.new()
	for k in 2:
		var sp := F.spin(float(sc[k]), 0.01, 100, 0.01, func(v):
			var cur: Array = (ed.doc.recs[rec.id].mat.get("uv_scale", [1.0, 1.0]) as Array).duplicate()
			cur[k] = v
			put.call("uv_scale", cur))
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.tooltip_text = [Lang.t("Wiederholung X"), Lang.t("Wiederholung Y")][k]
		sh.add_child(sp)
	F.row(s, "Skalierung", sh)
	F.row(s, "Drehung °", F.spin(float(m.get("uv_rot", 0.0)), -180, 180, 1, func(v): put.call("uv_rot", v)))
	var off: Array = m.get("uv_off", [0.0, 0.0])
	var oh := HBoxContainer.new()
	for k in 2:
		var sp := F.spin(float(off[k]), -10, 10, 0.01, func(v):
			var cur: Array = (ed.doc.recs[rec.id].mat.get("uv_off", [0.0, 0.0]) as Array).duplicate()
			cur[k] = v
			put.call("uv_off", cur))
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		oh.add_child(sp)
	F.row(s, "Versatz", oh)
	F.row(s, "Rauheit", F.spin(float(m.get("rough", src.get("roughness", 0.9))), 0, 1, 0.01, func(v): put.call("rough", v)))
	F.row(s, "Metall", F.spin(float(m.get("metal", src.get("metallic", 0.0))), 0, 1, 0.01, func(v): put.call("metal", v)))
	F.row(s, "Normal-Stärke", F.spin(float(m.get("normal_strength", src.get("normal_strength", 1.0))), 0, 4, 0.05, func(v): put.call("normal_strength", v)))
	if src.has("height"):
		F.row(s, "Höhe (Relief)", F.spin(float(m.get("height_scale", src.get("height_scale", 0.03))), 0, 0.3, 0.005, func(v): put.call("height_scale", v)))
	F.row(s, "Leuchtfarbe", F.color(Color.from_string(String(m.get("emission", "")), Color.BLACK), func(c): put.call("emission", c.to_html(false))))
	F.row(s, "Leuchtstärke", F.spin(float(m.get("emission_energy", 0.0)), 0, 30, 0.1, func(v): put.call("emission_energy", v)))
	F.row(s, "Welt-Projektion", F.check(bool(m.get("triplanar", src.get("triplanar", false))), func(v): put.call("triplanar", v), "triplanar"))
	s.add_child(F.button("Originalmaterial wiederherstellen", func():
		ed.change("Material zurücksetzen", targets, func():
			for i in targets:
				ed.doc.recs[i].mat = {})
		rebuild.call_deferred()))


# ---------------------------------------------------------------- Hitbox

func _hitbox(rec: Dictionary) -> void:
	if rec.kind == "ent":
		return
	var id: String = rec.id
	var info: Dictionary = ed.hitbox_of(id)
	if rec.kind == "obj" and info.is_empty():
		return
	var s := F.section(box, "Hitbox", open_sections)
	if rec.kind == "add":
		F.row(s, "Kollision", F.option([["none", "keine"], ["box", "Box"], ["mesh", "genau wie das Modell"]], rec.get("collision", "none"), func(v):
			ed.change("Kollision", [id], func(): ed.doc.recs[id]["collision"] = v)
			ed.refresh_lines()
			rebuild.call_deferred()))
		if rec.get("collision", "none") != "box":
			return
	else:
		F.row(s, "Kollision", F.check(not rec.hit.get("none", false), func(v):
			ed.change("Kollision", [id], func():
				if v:
					ed.doc.recs[id].hit.erase("none")
				else:
					ed.doc.recs[id].hit["none"] = true)
			ed.refresh_lines(), "aktiv"))
	if info.is_empty() or not info.has("size"):
		return
	F.vec(s, "Größe", info.size, 0.01, 1000, 0.01, func(v):
		ed.change("Hitbox-Größe", [id], func():
			ed.doc.recs[id].hit["size"] = LevelContent.arr(v)
			if not ed.doc.recs[id].hit.has("off"):
				ed.doc.recs[id].hit["off"] = LevelContent.arr(info.off), true)
		ed.refresh_lines())
	F.vec(s, "Versatz", info.off, -1000, 1000, 0.01, func(v):
		ed.change("Hitbox-Versatz", [id], func():
			ed.doc.recs[id].hit["off"] = LevelContent.arr(v)
			if not ed.doc.recs[id].hit.has("size"):
				ed.doc.recs[id].hit["size"] = LevelContent.arr(info.size), true)
		ed.refresh_lines())
	var h := HBoxContainer.new()
	h.add_child(F.button("Mit Griffen bearbeiten", ed.toggle_hitbox_edit, ed.prefs.combo_of("edit_hitbox")))
	h.add_child(F.button("Zurücksetzen", func():
		ed.change("Hitbox zurücksetzen", [id], func(): ed.doc.recs[id].hit = {})
		ed.refresh_lines()
		rebuild.call_deferred()))
	s.add_child(h)
