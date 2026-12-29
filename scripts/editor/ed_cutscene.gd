extends PanelContainer
const Lang = preload("res://scripts/editor/ed_lang.gd")
# Cutscene-Leiste rechts. Die 3D-Ansicht bleibt dabei voll bedienbar: Kamera hinfliegen,
# als Start oder Ende übernehmen, direkt in der Ansicht abspielen.

const F = preload("res://scripts/editor/ed_fields.gd")
const T = preload("res://scripts/editor/ed_theme.gd")

var ed
var box: VBoxContainer
var selected := ""
var playing: Array = []		# Einstellungen, die gerade laufen
var play_i := 0
var play_t := 0.0
var back: Array = []		# Kamera vor dem Abspielen
var subtitle: Label


func setup(editor) -> void:
	ed = editor
	custom_minimum_size.x = 390
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	subtitle = F.label("")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	subtitle.add_theme_constant_override("outline_size", 6)
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	subtitle.offset_top = -70
	ed.overlay.add_child(subtitle)


func shots() -> Array:
	return ed.doc.cutscenes.get(selected, [])


func refresh(pick := "") -> void:
	if pick != "":
		selected = pick
	var names: Array = ed.doc.cutscenes.keys()
	if not names.has(selected):
		selected = names[0] if not names.is_empty() else ""
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := F.label("Cutscenes")
	title.add_theme_font_override("font", T.font(700))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(F.button("✕", func(): ed.show_cutscenes(false), "Schließen"))
	var bar := HBoxContainer.new()
	box.add_child(bar)
	if not names.is_empty():
		var o := F.option(names.map(func(n): return [n, n]), selected, func(x): refresh.call_deferred(x))
		o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(o)
	bar.add_child(F.button("+ Neu", _new))
	if selected != "":
		bar.add_child(F.button("Löschen", func():
			var gone := selected
			ed.change("Cutscene löschen", [], func(): ed.doc.cutscenes.erase(gone))
			refresh.call_deferred()))
		F.row(box, "Name", F.text(selected, "Name", _rename), 100)
		var play := HBoxContainer.new()
		box.add_child(play)
		play.add_child(F.button("▶ Abspielen", func(): start(shots()), "In der Ansicht abspielen"))
		play.add_child(F.button("■ Stopp", stop))
		play.add_child(F.button("Im Spiel ansehen", func(): ed.test_here(selected), "Mit Balken und Untertiteln im Testspiel"))
		_shot_list()
	else:
		F.hint(box, "Eine Cutscene besteht aus Einstellungen: Kamera von A nach B, Blickziel, Dauer und Text. Abspielen lassen sie sich über Hebel, Event-Boxen oder Teleporter.")
	box.add_child(HSeparator.new())
	box.add_child(F.label("Cutscenes aus dem Spiel", true))
	for s in LevelEvents.story_cutscenes():
		var h := HBoxContainer.new()
		var l := F.label(s[1])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		h.add_child(l)
		h.add_child(F.button("Ansehen", func(): ed.test_here(s[0]), "Im Testspiel ansehen"))
		box.add_child(h)
	F.hint(box, "Diese lassen sich in jedem Hebel, Event und Teleporter unter „Cutscene abspielen“ auswählen. Boss-Auftritte laufen nur im Gebiet des Bosses.")
	ed.lines_dirty = true


func _new() -> void:
	var n := 1
	while ed.doc.cutscenes.has(Lang.t("Cutscene %d") % n):
		n += 1
	var nm := Lang.t("Cutscene %d") % n
	ed.change("Cutscene anlegen", [], func(): ed.doc.cutscenes[nm] = [_from_camera()])
	refresh.call_deferred(nm)


func _rename(t: String) -> void:
	var old := selected
	if t == "" or ed.doc.cutscenes.has(t):
		return
	ed.change("Cutscene umbenennen", [], func():
		ed.doc.cutscenes[t] = ed.doc.cutscenes[old]
		ed.doc.cutscenes.erase(old))
	refresh.call_deferred(t)


func _from_camera() -> Dictionary:
	var c: Array = ed.camera_shot()
	return {"from": c[0], "look": c[1], "to": c[0], "look_to": c[1], "time": 3.0, "text": "", "speaker": "", "fov": float(ed.prefs.v("fov"))}


func _put(i: int, k: String, val) -> void:
	var name := selected
	ed.change("Einstellung ändern", [], func(): ed.doc.cutscenes[name][i][k] = val, true)
	ed.lines_dirty = true


func _move(i: int, d: int) -> void:
	var name := selected
	if i + d < 0 or i + d >= shots().size():
		return
	ed.change("Einstellungen tauschen", [], func():
		var list: Array = ed.doc.cutscenes[name]
		var x = list[i]
		list[i] = list[i + d]
		list[i + d] = x)
	refresh.call_deferred()


func _shot_list() -> void:
	var list := shots()
	var name := selected
	for i in list.size():
		var s: Dictionary = list[i]
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", T.box(T.FIELD, T.LINE, 4, 6, 4))
		box.add_child(panel)
		var v := VBoxContainer.new()
		panel.add_child(v)
		var head := HBoxContainer.new()
		v.add_child(head)
		var l := F.label(Lang.t("Einstellung %d") % (i + 1))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(l)
		head.add_child(F.button("▶", func(): start([shots()[i]]), "Nur diese abspielen"))
		head.add_child(F.button("↑", func(): _move(i, -1)))
		head.add_child(F.button("↓", func(): _move(i, 1)))
		head.add_child(F.button("⧉", func():
			ed.change("Einstellung kopieren", [], func(): ed.doc.cutscenes[name].insert(i + 1, ed.doc.cutscenes[name][i].duplicate(true)))
			refresh.call_deferred(), "Verdoppeln"))
		head.add_child(F.button("✕", func():
			ed.change("Einstellung löschen", [], func(): ed.doc.cutscenes[name].remove_at(i))
			refresh.call_deferred()))
		for part in [["Start", "from", "look"], ["Ende", "to", "look_to"]]:
			var h := HBoxContainer.new()
			var pl := F.label(part[0], true)
			pl.custom_minimum_size.x = 45
			h.add_child(pl)
			var a := F.button("= Kamera", func():
				var c: Array = ed.camera_shot()
				_put(i, part[1], c[0])
				_put(i, part[2], c[1]), "Aktuellen Blick übernehmen")
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(a)
			var g := F.button("hinfliegen", func():
				var cur: Dictionary = shots()[i]
				ed.fly_to(cur.get(part[1], cur.get("from")), cur.get(part[2], cur.get("look"))))
			g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(g)
			v.add_child(h)
		F.row(v, "Dauer (s)", F.spin(float(s.get("time", 3.0)), 0.3, 60, 0.1, func(x): _put(i, "time", x)), 90)
		F.row(v, "Sichtfeld °", F.spin(float(s.get("fov", 50)), 15, 110, 1, func(x): _put(i, "fov", x)), 90)
		F.row(v, "Sprecher", F.text(String(s.get("speaker", "")), "leer = niemand", func(x): _put(i, "speaker", x)), 90)
		F.row(v, "Text", F.text(String(s.get("text", "")), "Untertitel", func(x): _put(i, "text", x)), 90)
	box.add_child(F.button("+ Einstellung aus aktueller Kamera", func():
		ed.change("Einstellung anlegen", [], func(): ed.doc.cutscenes[name].append(_from_camera()))
		refresh.call_deferred()))


# Kamerawege der ausgewählten Cutscene in der Ansicht
func draw_paths(segs: Array) -> void:
	if not playing.is_empty():
		return
	for s in shots():
		var a := LevelContent.v3(s.get("from"))
		var b := LevelContent.v3(s.get("to"), a)
		segs.append([a, b, Color(1.0, 0.85, 0.2)])
		for pair in [[a, LevelContent.v3(s.get("look"), a)], [b, LevelContent.v3(s.get("look_to"), b)]]:
			var dir: Vector3 = (pair[1] - pair[0]).normalized()
			segs.append([pair[0], pair[0] + dir * 1.2, Color(1.0, 0.5, 0.2)])


# ---------------------------------------------------------------- Abspielen in der Ansicht

func start(list: Array) -> void:
	if list.is_empty():
		return
	if playing.is_empty():
		back = [ed.camera.global_transform, ed.camera.fov]
	playing = list.duplicate(true)
	play_i = 0
	play_t = 0.0
	ed.lines_dirty = true


func stop() -> void:
	if playing.is_empty():
		return
	playing = []
	subtitle.text = ""
	ed.camera.global_transform = back[0]
	ed.camera.fov = back[1]
	ed.lines_dirty = true


func _process(delta: float) -> void:
	if playing.is_empty():
		return
	var s: Dictionary = playing[play_i]
	var dur := maxf(float(s.get("time", 3.0)), 0.3)
	play_t += delta
	var k := smoothstep(0.0, 1.0, clampf(play_t / dur, 0.0, 1.0))
	var a := LevelContent.v3(s.get("from"))
	var la := LevelContent.v3(s.get("look"))
	var p := a.lerp(LevelContent.v3(s.get("to"), a), k)
	var target := la.lerp(LevelContent.v3(s.get("look_to"), la), k)
	ed.camera.fov = float(s.get("fov", 50))
	if p.distance_to(target) > 0.01:
		ed.camera.look_at_from_position(p, target)
	var who := String(s.get("speaker", ""))
	var text := String(s.get("text", ""))
	subtitle.text = "" if text == "" else (who + ": " if who != "" else "") + text
	if play_t >= dur:
		play_t = 0.0
		play_i += 1
		if play_i >= playing.size():
			stop()
