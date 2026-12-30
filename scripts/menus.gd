class_name Menus
extends CanvasLayer


var root: Control
var open: = false
var back_cb: Callable
var on_close: Callable
var pausing: = false
var dialog_lines: Array = []
var dialog_i: = 0
var dialog_done: Callable
var dialog_label: Label
var pending: = {}
var dialog_choices: Array = []
var choice_box: VBoxContainer
var choosing: = false
var dialog_hint: Label
var screen: = ""
var inv_tab: = "weapon"
var inv_sel: = ""
var capture: = {}              # laufende Neubelegung
var capture_box: Control
var _nav_dir: = Vector2i.ZERO
var _nav_t: = 0.0
var _last_list: = ""
var _last_row: = 0
var help_pad: = false
var rename: = {}		# umbenannte NPCs (Level-Editor): alter Name -> neuer Name

const GOLD: = Color(0.72, 0.6, 0.36)

func _ready():
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

func theme() -> Theme:
	return UI.theme()

func _box(bg: Color, border: Color, bw: int, margin: = 9) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_content_margin_all(margin)
	return s

# Hervorgehobene Zeile (angelegt, gewählter Reiter, aktueller Ort)
func _marked() -> StyleBoxTexture:
	return UI.box(UI.GLOW_TEX, 130, 4)

# Überschrift in der Zierschrift, mittig, darunter die Trennlinie
func _title(parent: Node, text: String, sz: = 34) -> Label:
	var l: = _label(parent, text, sz, UI.TITLE, true)
	UI.heading(l, sz)
	return l

# Kopfzeile wie an den Glutmalen: Zeichen und Name nebeneinander
func _header(parent: Node, text: String) -> Label:
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	parent.add_child(h)
	var mark: = TextureRect.new()
	mark.texture = UI.EMBLEM_TEX
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(52, 52)
	h.add_child(mark)
	var l: = _label(h, text, 34)
	UI.heading(l, 34)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

# Tastenhinweise unten: [[Art, Text], ...] mit Art "nav", "ok", "back", "tabs", "clear", "next"
func _keys(spec: Array):
	var h: = HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(h)
	h.anchor_top = 1.0
	h.anchor_bottom = 1.0
	h.anchor_right = 1.0
	h.offset_top = -42
	h.offset_bottom = -10
	_fill_keys(h, spec)
	var refill: = func(): _fill_keys(h, spec)
	for sig in [C.device_changed, C.pad_changed]:
		sig.connect(refill)
		h.tree_exiting.connect(func(): sig.disconnect(refill))

func _hint_codes(kind: String) -> Array:
	var pad: bool = C.device == "pad"
	match kind:
		"nav":
			return ["b:11", "b:12"] if pad else [C.code_for("forward"), C.code_for("back")]
		"ok":
			return ["b:%d" % C.confirm_button()] if pad else [C.code_for("interact")]
		"next":
			return ["b:%d" % C.confirm_button()] if pad else [C.code_for("interact")]
		"back":
			return ["b:%d" % C.cancel_button()] if pad else ["k:Escape"]
		"tabs":
			return ["b:9", "b:10"] if pad else []
		"clear":
			return ["b:2"] if pad else ["k:Delete"]
	return []

func _fill_keys(h: HBoxContainer, spec: Array):
	for c in h.get_children():
		h.remove_child(c)
		c.queue_free()
	for item in spec:
		var codes: = _hint_codes(item[0])
		if codes.is_empty():
			continue
		for code in codes:
			h.add_child(Glyph.make(code, 24))
		var l: = Label.new()
		l.text = item[1]
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", UI.DIM)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 5)
		h.add_child(l)
		var gap: = Control.new()
		gap.custom_minimum_size = Vector2(22, 0)
		h.add_child(gap)

func close():
	if root:
		root.queue_free()
		root = null
	dialog_lines = []
	choosing = false
	screen = ""
	capture = {}
	capture_box = null
	_last_list = ""
	open = false
	if pausing:
		get_tree().paused = false
		pausing = false
	if G.main.in_game:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		G.main.set_control(true)
	if on_close.is_valid():
		var f = on_close
		on_close = Callable()
		f.call()

func _begin(dim: = 0.35, pause: = false) -> Control:
	if root:
		root.queue_free()
	dialog_lines = []
	choosing = false
	screen = ""
	capture = {}
	capture_box = null
	# Was beim Öffnen schon gedrückt ist, zählt nicht als Eingabe
	_nav_dir = _pad_dir()
	_nav_t = 0.4
	open = true
	if pause and not Net.active:
		pausing = true
		get_tree().paused = true
		if screen != "pad" and G.main.in_game:
			C.stop_vibration()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if G.main.in_game:
		G.main.set_control(false)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = theme()
	add_child(root)
	var bg = ColorRect.new()
	bg.color = Color(0, 0, 0, dim)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	return root

func _label(parent: Node, text: String, sz: = 18, col: = Color(0.86, 0.83, 0.75), center: = false) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l

# Kleines Wertzeichen links neben Text (gleiche Bilder wie im HUD).
func _value_icon(parent: Node, kind: String, px: = 20.0, col: = Color(0, 0, 0, 0)) -> Control:
	var ic: = UIIcon.new(kind, px, col)
	parent.add_child(ic)
	return ic

func _panel(anchor_x: float, w: float) -> VBoxContainer:
	var s = get_viewport().get_visible_rect().size
	var pc = preload("res://scripts/center_panel.gd").new()
	pc.anchor_x = anchor_x
	w = min(w, s.x - 40)
	root.add_child(pc)
	pc.custom_minimum_size = Vector2(w, 0)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	return v


func show_list(title: String, entries: Array, back: Callable, info: = "", anchor: = 0.27, pause: = false, dim: = 0.3, width: = 480.0):
	_begin(dim, pause)
	back_cb = back
	var v = _panel(anchor, width)
	v.add_theme_constant_override("separation", 6)
	_header(v, title)
	UI.divider(v)
	if info != "":
		_label(v, info, 18, UI.DIM)
	var s = get_viewport().get_visible_rect().size
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, min(entries.size() * 44.0 + 4.0, s.y - 340.0))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	v.add_child(sc)
	var list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	UI.divider(v)
	var desc = _label(v, "", 18, UI.DIM)
	desc.add_theme_font_override("font", UI.ITALIC_FONT)
	desc.custom_minimum_size = Vector2(0, 54)
	var first: Button = null
	var again: Button = null
	var same: = title == _last_list
	_last_list = title
	var row: = 0
	for e in entries:
		var b = Button.new()
		b.text = e.text
		b.disabled = e.get("disabled", false)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 42)
		b.clip_text = true
		list.add_child(b)
		var d = e.get("desc", "")
		var idx: = row
		row += 1
		b.focus_entered.connect( func():
			desc.text = d
			_last_row = idx)
		b.mouse_entered.connect( func(): desc.text = d)
		if e.has("cb"):
			b.pressed.connect( func():
				A.play("click_001", -6)
				e.cb.call())
		if first == null and not b.disabled:
			first = b
		if same and idx <= _last_row and not b.disabled:
			again = b
	if again:
		first = again
	var bb: Button = null
	if back.is_valid():
		bb = _back_button(v, back)
	_keys([["nav", "Wählen"], ["ok", "Bestätigen"], ["back", "Zurück"]])
	if first or bb:
		(first if first else bb).grab_focus.call_deferred()

# Titelbild: großes Logo, darunter die Einträge ohne Fenster
func show_title(entries: Array):
	_begin(0.18)
	screen = "title"
	back_cb = Callable()
	_last_list = ""
	var s: = get_viewport().get_visible_rect().size
	var shade: = TextureRect.new()
	var g: = GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.gradient.colors = PackedColorArray([Color(0, 0, 0, 0.8), Color(0, 0, 0, 0.15), Color(0, 0, 0, 0.9)])
	g.fill_to = Vector2(0, 1)
	shade.texture = g
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var logo: = TextureRect.new()
	logo.texture = UI.LOGO_TEX
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lw: float = min(s.x * 0.74, s.y * 0.6 * 2.5)
	logo.size = Vector2(lw, lw * 0.4)
	logo.position = Vector2((s.x - lw) / 2.0, s.y * 0.04)
	root.add_child(logo)
	var sub: = Label.new()
	sub.text = "Ein Soulslike in einem Reich ohne Sonne"
	sub.add_theme_font_override("font", UI.ITALIC_FONT)
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", UI.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	sub.add_theme_constant_override("outline_size", 6)
	sub.size = Vector2(s.x, 32)
	sub.position = Vector2(0, logo.position.y + lw * 0.4 * 0.80)
	root.add_child(sub)
	var list: = VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	list.size = Vector2(520, entries.size() * 44.0)
	list.position = Vector2((s.x - 520) / 2.0, min(s.y * 0.66, s.y - entries.size() * 44.0 - 70.0))
	root.add_child(list)
	var clear: = StyleBoxEmpty.new()
	var first: Button = null
	for e in entries:
		var b: = Button.new()
		b.text = e.text
		b.custom_minimum_size = Vector2(0, 42)
		b.add_theme_stylebox_override("normal", clear)
		b.add_theme_font_override("font", UI.TITLE_FONT)
		b.add_theme_font_size_override("font_size", 27)
		b.pressed.connect( func():
			A.play("click_001", -6)
			e.cb.call())
		list.add_child(b)
		if first == null:
			first = b
	# Kleiner Update-Knopf oben rechts, sichtbar sobald auf dem Server etwas Neues liegt.
	var ub: = Button.new()
	ub.name = "UpdateButton"
	ub.focus_mode = Control.FOCUS_NONE
	ub.add_theme_font_size_override("font_size", 15)
	ub.add_theme_stylebox_override("normal", UI.box(UI.SLOT_TEX, 20, 20, 14, 5))
	ub.add_theme_stylebox_override("hover", UI.box(UI.SLOT_LIT_TEX, 20, 20, 14, 5))
	ub.add_theme_stylebox_override("pressed", UI.box(UI.SLOT_LIT_TEX, 20, 20, 14, 5))
	ub.add_theme_color_override("font_color", UI.GOLD_HI)
	ub.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.76))
	ub.anchor_left = 1.0
	ub.anchor_right = 1.0
	ub.offset_left = -232
	ub.offset_right = -20
	ub.offset_top = 16
	ub.offset_bottom = 50
	ub.pressed.connect(_on_update_pressed)
	root.add_child(ub)
	var sync: = func():
		ub.visible = AutoUpdate.has_update()
		ub.text = AutoUpdate.button_text()
		ub.tooltip_text = AutoUpdate.tooltip_text()
	sync.call()
	AutoUpdate.changed.connect(sync)
	ub.tree_exiting.connect( func():
		if AutoUpdate.changed.is_connected(sync):
			AutoUpdate.changed.disconnect(sync))
	var foot: = Label.new()
	foot.text = "Crown of Ashes"
	foot.add_theme_font_size_override("font_size", 16)
	foot.add_theme_color_override("font_color", Color(0.5, 0.47, 0.4))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.size = Vector2(s.x, 24)
	foot.position = Vector2(0, s.y - 36)
	root.add_child(foot)
	first.grab_focus.call_deferred()

func _on_update_pressed():
	A.play("click_001", -6)
	var err: String = AutoUpdate.apply()
	if err != "":
		show_list("Update nicht möglich", [{"text": "OK", "cb": func(): G.main.title_menu()}], Callable(), err, 0.4, false, 0.4, 640)

func _unhandled_input(e):
	if not open or choosing:
		return
	if dialog_lines.size() > 0:
		if e.is_action_pressed("interact") or e.is_action_pressed("ui_accept") or e.is_action_pressed("light") or e.is_action_pressed("evade"):
			get_viewport().set_input_as_handled()
			_advance()
		return
	if (screen == "inventory" and C.pressed(e, "inventory")) or (screen == "quests" and C.pressed(e, "quests")):
		get_viewport().set_input_as_handled()
		if back_cb.is_valid():
			back_cb.call()
		return
	if e.is_action_pressed("menu") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT):
		get_viewport().set_input_as_handled()
		_go_back()

# Controller und Tastatur in Menüs, vor der eingebauten Fokussteuerung
func _input(e):
	if not open:
		return
	C.observe(e)
	if not capture.is_empty():
		_capture_input(e)
		return
	if e is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		if e.pressed:
			_pad_button(e.button_index)
		return
	if not (e is InputEventKey and e.pressed) or dialog_lines.size() > 0 and not choosing:
		return
	# Textfelder bekommen alle Buchstaben, auch W, A, S, D, E und Leertaste
	if _text_focused():
		return
	var dir: = Vector2i.ZERO
	if e.is_action("forward") or e.is_action("ui_up"):
		dir.y = -1
	elif e.is_action("back") or e.is_action("ui_down"):
		dir.y = 1
	elif e.is_action("left") or e.is_action("ui_left"):
		dir.x = -1
	elif e.is_action("right") or e.is_action("ui_right"):
		dir.x = 1
	if dir != Vector2i.ZERO:
		get_viewport().set_input_as_handled()
		_nav(dir)
	elif e.is_action("interact") and not e.echo:
		get_viewport().set_input_as_handled()
		_accept()
	elif e.physical_keycode == KEY_DELETE and not e.echo:
		_clear_focused()

func _text_focused() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit

func _pad_button(i: int):
	if dialog_lines.size() > 0 and not choosing:
		if i in [C.confirm_button(), C.cancel_button(), JOY_BUTTON_RIGHT_SHOULDER]:
			_advance()
		return
	if i == C.confirm_button():
		_accept()
	elif choosing:
		return
	elif i == C.cancel_button() or i == JOY_BUTTON_START:
		_go_back()
	elif i == JOY_BUTTON_LEFT_SHOULDER:
		_shoulder(-1)
	elif i == JOY_BUTTON_RIGHT_SHOULDER:
		_shoulder(1)
	elif i == JOY_BUTTON_X:
		_clear_focused()
	elif (screen == "inventory" and C.binds("inventory", true).has("b:%d" % i)) or (screen == "quests" and C.binds("quests", true).has("b:%d" % i)):
		_go_back()

func _go_back():
	if back_cb.is_valid():
		A.play("back_001", -6)
		back_cb.call()

func _shoulder(d: int):
	match screen:
		"inventory":
			var keys: = TABS.map(func(t): return t[0])
			var i: = posmod(keys.find(inv_tab) + d, keys.size())
			inv_tab = keys[i]
			inv_sel = ""
			A.play("click_001", -8)
			inventory(back_cb, pausing)
		"keys":
			A.play("click_001", -8)
			pad_page(back_cb, pausing)
		"pad":
			A.play("click_001", -8)
			mouse_page(back_cb, pausing)
		"controls":
			A.play("click_001", -8)
			help_pad = not help_pad
			_controls_page(back_cb, pausing)

func _focus() -> Control:
	var f: = get_viewport().gui_get_focus_owner()
	return f if f and root and root.is_ancestor_of(f) else null

func _focusables() -> Array:
	return root.find_children("*", "Control", true, false).filter(func(c):
		return c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not (c is BaseButton and c.disabled) and not c is ScrollBar)

func _accept():
	var f: = _focus()
	if f is BaseButton and not f.disabled:
		f.pressed.emit()

# Zum nächsten Feld in der Richtung; oben und unten geht es im Kreis
func _nav(dir: Vector2i):
	var list: = _focusables()
	if list.is_empty():
		return
	var f: = _focus()
	if f == null:
		list[0].grab_focus()
		return
	if dir.x != 0:
		if f is HSlider:
			f.value += f.step * dir.x
			return
		if f.has_meta("cycle"):
			f.get_meta("cycle").call(dir.x)
			return
	# Innerhalb einer Rollliste zählt erst die Liste, auch ihre gerade verdeckten Zeilen.
	# Von außen zählen nur die Zeilen, die man sieht.
	var home: = _scroll_of(f)
	var best: Control = null
	if home:
		best = _closest(f, list.filter(func(c): return _scroll_of(c) == home), dir)
	if best == null:
		best = _closest(f, list.filter(func(c):
			var sc: = _scroll_of(c)
			return sc == null or (sc != home and sc.get_global_rect().has_point(c.get_global_rect().get_center()))), dir)
	if best == null and dir.y != 0:
		best = list[0] if dir.y > 0 else list[-1]
	if best and best != f:
		best.grab_focus()
		A.play("click_001", -16, 1.3)

func _scroll_of(c: Node) -> ScrollContainer:
	var n: = c.get_parent()
	while n and n != root:
		if n is ScrollContainer:
			return n
		n = n.get_parent()
	return null

# Das nächste Feld von f aus in dieser Richtung, sonst null
func _closest(f: Control, list: Array, dir: Vector2i) -> Control:
	var from: = f.get_global_rect()
	var at: = from.get_center()
	var best: Control = null
	var score: = INF
	for c in list:
		if c == f:
			continue
		var r: Rect2 = c.get_global_rect()
		var m: = r.get_center()
		var s: = INF
		if dir.y != 0:
			var dy: = (m.y - at.y) * dir.y
			if dy > 6.0:
				# erst die nächste Zeile, darin das Feld unter dem jetzigen
				var dx: = maxf(0.0, maxf(r.position.x - at.x, at.x - r.end.x)) + absf(m.x - at.x) * 0.01
				# aus einer breiten Zeile in eine Reihe schmaler Felder: beim ersten beginnen
				if from.size.x > r.size.x * 1.8 and c.has_meta("bind"):
					dx = r.position.x * 0.001
				s = roundf(dy / 12.0) * 10000.0 + dx
		else:
			var dx: = (m.x - at.x) * dir.x
			if dx > 6.0 and absf(m.y - at.y) < from.size.y:
				s = dx
		if s < score:
			score = s
			best = c
	return best

func _pad_dir() -> Vector2i:
	if not C.connected():
		return Vector2i.ZERO
	var d: = C.pad_id
	var v: = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP) or (v.y < -0.6 and absf(v.y) >= absf(v.x)):
		return Vector2i.UP
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN) or (v.y > 0.6 and absf(v.y) >= absf(v.x)):
		return Vector2i.DOWN
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT) or v.x < -0.6:
		return Vector2i.LEFT
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT) or v.x > 0.6:
		return Vector2i.RIGHT
	return Vector2i.ZERO

func _process(delta):
	if not open:
		return
	delta = minf(delta / maxf(Engine.time_scale, 0.05), 0.1)
	var mode: = Input.MOUSE_MODE_HIDDEN if C.device == "pad" else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode
	if not capture.is_empty():
		capture.t -= delta
		if capture.t <= 0.0:
			_end_capture()
		return
	var dir: = _pad_dir()
	if dir != _nav_dir:
		_nav_dir = dir
		_nav_t = 0.38
		if dir != Vector2i.ZERO and (dialog_lines.is_empty() or choosing):
			_nav(dir)
	elif dir != Vector2i.ZERO:
		_nav_t -= delta
		if _nav_t <= 0.0:
			_nav_t = 0.1
			_nav(dir)
	# Rechter Stick rollt lange Seiten
	if C.connected() and root:
		var y: = Input.get_joy_axis(C.pad_id, JOY_AXIS_RIGHT_Y)
		if absf(y) > 0.3:
			for sc in root.find_children("*", "ScrollContainer", true, false):
				sc.scroll_vertical += int(y * 900.0 * delta)


# Gespräch: Zeilen nacheinander, am Ende Antworten [[Text, Callable], ...].
func dialog(speaker: String, lines: Array, done: = Callable(), choices: Array = []):
	for k in rename:
		if speaker == k or speaker == G.t(k):
			speaker = G.t(rename[k])
	_begin(0.1)
	back_cb = Callable()
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.panel(90, 22))
	root.add_child(pc)
	pc.anchor_left = 0.14
	pc.anchor_right = 0.86
	pc.anchor_top = 0.96
	pc.anchor_bottom = 0.96
	pc.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	_title(v, speaker, 28)
	UI.divider(v)
	dialog_label = _label(v, lines[0], 23, UI.TEXT, true)
	dialog_label.custom_minimum_size = Vector2(0, 70)
	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 5)
	v.add_child(choice_box)
	dialog_hint = _label(v, "", 16, UI.DIM, true)
	dialog_hint.visible = false
	_keys([["next", "Weiter"]])
	dialog_lines = lines
	dialog_choices = choices
	dialog_i = 0
	dialog_done = done
	if lines.size() == 1 and choices.size() > 0:
		_show_choices()

func _show_choices():
	choosing = true
	var foot: Node = root.get_child(root.get_child_count() - 1)
	if foot is HBoxContainer:
		foot.queue_free()
	_keys([["nav", "Wählen"], ["ok", "Antworten"]])
	var first: Button = null
	for c in dialog_choices:
		var b = Button.new()
		b.text = c[0]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 36)
		b.disabled = true
		var cb: Callable = c[1]
		b.pressed.connect( func():
			A.play("click_001", -8)
			cb.call())
		choice_box.add_child(b)
		if first == null:
			first = b
	# Kurz sperren, damit die Weiter-Taste nicht gleich antwortet.
	var timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = 0.25
	timer.ignore_time_scale = true
	timer.autostart = true
	timer.timeout.connect(_unlock_choices)
	choice_box.get_parent().add_child(timer)

func _unlock_choices():
	if not is_instance_valid(choice_box) or choice_box.get_child_count() == 0:
		return
	for b in choice_box.get_children():
		b.disabled = false
	choice_box.get_child(0).grab_focus()

func _advance():
	dialog_i += 1
	A.play("click_001", -12)
	if dialog_i >= dialog_lines.size():
		var done = dialog_done
		close()
		if done.is_valid():
			done.call()
		return
	dialog_label.text = dialog_lines[dialog_i]
	if dialog_i == dialog_lines.size() - 1 and dialog_choices.size() > 0:
		_show_choices()


func bonfire(id: String):
	var p = G.main.player
	show_list(G.main.BONFIRES[id][1], [
		{"text": "Stufe aufsteigen", "cb": func(): pending = {};level_up(id), "desc": "Verwandle Runen in Attributpunkte."}, 
		{"text": "Reisen", "cb": func(): travel(id), "desc": "Zu einem entfachten Glutmal reisen."}, 
		{"text": "Flaschen aufteilen", "cb": func(): flasks(id), "desc": "Ladungen zwischen Lebens- und Manaflaschen verteilen."}, 
		{"text": "Inventar", "cb": func(): inventory( func(): bonfire(id)), "desc": "Waffen, Schild, Rüstung, Talisman, Zauber und Gegenstände."}, 
		{"text": "Aufstehen", "cb": func(): close()}, 
	], func(): close(), G.t("Runen: %d") % G.S.runes, 0.89, false, 0.0, 320)

func level_up(id: String):
	_begin(0.4)
	back_cb = func(): bonfire(id)
	var v = _panel(0.5, 820)
	_title(v, "Stufe aufsteigen")
	var n = 0
	var cost = 0
	for k in pending:
		n += pending[k]
	for i in n:
		cost += G.level_cost(G.S.level + i)
	var next_cost = G.level_cost(G.S.level + n)
	var sum = HBoxContainer.new()
	sum.alignment = BoxContainer.ALIGNMENT_CENTER
	sum.add_theme_constant_override("separation", 7)
	v.add_child(sum)
	var sum_parts = [["level", G.t("Stufe %d → %d") % [G.S.level, G.S.level + n]], ["runes", G.t("Runen: %d") % G.S.runes],
		["runes", G.t("Kosten: %d") % cost], ["level", G.t("Nächste Stufe: %d") % next_cost]]
	for i in sum_parts.size():
		if i > 0:
			var gap = Control.new()
			gap.custom_minimum_size = Vector2(14, 0)
			sum.add_child(gap)
		_value_icon(sum, sum_parts[i][0], 20.0)
		_label(sum, sum_parts[i][1], 18, Color(0.9, 0.87, 0.75)).autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(HSeparator.new())
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 28)
	v.add_child(h)
	var left = VBoxContainer.new()
	left.custom_minimum_size = Vector2(390, 0)
	h.add_child(left)
	var right = GridContainer.new()
	right.columns = 3
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.add_theme_constant_override("h_separation", 22)
	right.add_theme_constant_override("v_separation", 8)
	h.add_child(right)
	var newst = G.S.stats.duplicate()
	for k in pending:
		newst[k] += pending[k]
	var first: Button = null
	for k in G.STAT_NAMES:
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		left.add_child(row)
		_value_icon(row, k, 22.0)
		var name_l = _label(row, G.STAT_NAMES[k], 19)
		name_l.custom_minimum_size = Vector2(108, 0)
		name_l.tooltip_text = G.STAT_DESC[k]
		var minus = Button.new()
		minus.text = "–"
		minus.custom_minimum_size = Vector2(46, 36)
		minus.disabled = pending.get(k, 0) <= 0
		var key: String = k
		minus.name = "minus_" + key
		minus.pressed.connect( func():
			pending[key] -= 1
			level_up(id)
			_refocus("minus_" + key, "plus_" + key))
		row.add_child(minus)
		var val = _label(row, str(newst[k]), 21, Color(0.55, 0.8, 1.0) if pending.get(k, 0) > 0 else Color.WHITE, true)
		val.custom_minimum_size = Vector2(60, 0)
		var plus = Button.new()
		plus.text = "+"
		plus.custom_minimum_size = Vector2(46, 36)
		plus.disabled = G.S.runes < cost + next_cost or newst[k] >= 60
		plus.name = "plus_" + key
		plus.pressed.connect( func():
			pending[key] = pending.get(key, 0) + 1
			A.play("select_001", -6)
			level_up(id)
			_refocus("plus_" + key, "minus_" + key))
		row.add_child(plus)
		if first == null and not plus.disabled:
			first = plus
	var rows = [["Leben", G.max_hp(), G.max_hp(newst), "hp"], ["Mana", G.max_mp(), G.max_mp(newst), "mp"], ["Ausdauer", G.max_stam(), G.max_stam(newst), "stamina"], 
		["Traglast", int(G.max_load()), int(G.max_load(newst)), "weight"], ["Angriffskraft", int(G.attack_power()), int(G.attack_power("", -1, newst)), "attack"], 
		["Zauberkraft %", int(G.spell_power() * 100), int(G.spell_power() * 100 * (1.0 + max(0, newst["int"] - 8) * 0.055) / (1.0 + max(0, G.stat("int") - 8) * 0.055)), "magic"]]
	for r in rows:
		var head = HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		right.add_child(head)
		_value_icon(head, r[3], 18.0)
		_label(head, r[0], 18).autowrap_mode = TextServer.AUTOWRAP_OFF
		for cell in [_label(right, str(r[1]), 18, Color(0.7, 0.7, 0.7)), 
				_label(right, "→ " + str(r[2]), 18, Color(0.55, 0.8, 1.0) if r[2] != r[1] else Color(0.8, 0.8, 0.8))]:

			cell.autowrap_mode = TextServer.AUTOWRAP_OFF
	var ok = Button.new()
	ok.text = "Bestätigen"
	ok.disabled = n == 0
	ok.pressed.connect( func():
		G.S.runes -= cost
		G.S.level += n
		G.S.stats = newst
		pending = {}
		G.main.player.full_restore()
		G.save_game()
		A.play("confirmation_001", -2)
		A.play("bell-1", -10)
		level_up(id))
	v.add_child(ok)
	var bb = Button.new()
	bb.text = "Zurück"
	bb.pressed.connect( func(): bonfire(id))
	v.add_child(bb)
	(first if first else bb).grab_focus.call_deferred()

const PLACES: = [
	["friedhof", "Die Gräber der Torwache, unter dem großen Tor."],
	["hub", "Die letzte Zuflucht rund um das große Glutmal."],
	["vorstadt", "Stumme Gassen unter Vharoks Glocke."],
	["gruft", "Wo Seraphine die Atemzüge der Toten sammelt."],
	["mond", "Frost und Mondlicht über dem Grab der Königin."],
	["felder", "Hundert Tage Feuer. Asche, so weit man sieht."],
	["sturm", "Die Burg des Königs im ewigen Gewitter."],
	["wald", "Alte Bäume, stille Wasser, ein verlassener Schrein."],
	["gipfel", "Kloster und Sternwarte über den Wolken."],
]

# Entfachte Glutmale eines Ortes, in der Reihenfolge des Weges.
func _fires(area: String) -> Array:
	return G.main.BONFIRES.keys().filter( func(k): return G.main.BONFIRES[k][0] == area and G.S.bonfires.has(k))

func _total(area: String) -> int:
	return G.main.BONFIRES.values().filter( func(v): return v[0] == area).size()

func travel(id: String):
	_begin(0.45)
	screen = "travel"
	back_cb = func(): bonfire(id)
	var v = _panel(0.5, 760)
	_title(v, "Reisen")
	_label(v, "Wähle zuerst den Ort.", 16, Color(0.7, 0.67, 0.6), true)
	v.add_child(HSeparator.new())
	var list = _scroll(v, 0.0)
	var here: String = G.main.BONFIRES[id][0]
	var first: Button = null
	var count: = 0
	for place in PLACES:
		var area: String = place[0]
		var fires = _fires(area)
		if fires.is_empty():
			continue
		count += 1
		var total = _total(area)
		var tag = G.t("%d/%d Glutmale") % [fires.size(), total] if total > 1 else G.t("1 Glutmal")
		var b = _card(list, LevelContent.area_name(area), place[1], tag + (G.t("  ·  du bist hier") if area == here else ""), area == here)
		b.set_meta("area", area)
		b.pressed.connect( func():
			A.play("click_001", -6)
			travel_area(id, area))
		if first == null or area == here:
			first = b
	list.get_parent().custom_minimum_size.y = _list_height(count, 74.0, 240.0)
	var bb = _back_button(v, func(): bonfire(id))
	(first if first else bb).grab_focus.call_deferred()

func travel_area(id: String, area: String):
	_begin(0.45)
	screen = "travel_area"
	back_cb = func(): travel(id)
	var v = _panel(0.5, 640)
	_title(v, LevelContent.area_name(area))
	for place in PLACES:
		if place[0] == area:
			_label(v, place[1], 16, Color(0.7, 0.67, 0.6), true)
	v.add_child(HSeparator.new())
	var list = _scroll(v, 0.0)
	var fires = _fires(area)
	var first: Button = null
	for k in fires:
		var bid: String = k
		var b = _card(list, G.main.BONFIRES[k][1], "", "hier rastest du" if k == id else "", false, 52.0)
		b.disabled = k == id
		b.set_meta("bonfire", bid)
		b.pressed.connect( func():
			A.play("click_001", -6)
			close()
			G.main.travel(G.main.BONFIRES[bid][0], bid, true))
		if first == null and not b.disabled:
			first = b
	list.get_parent().custom_minimum_size.y = _list_height(fires.size(), 58.0, 240.0)
	var bb = _back_button(v, func(): travel(id))
	(first if first else bb).grab_focus.call_deferred()

func _list_height(n: int, row: float, other: float) -> float:
	return min(n * row + 4.0, get_viewport().get_visible_rect().size.y - other - 60.0)

func _scroll(parent: Node, height: float) -> VBoxContainer:
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, height)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	parent.add_child(sc)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	return list

# Breiter Knopf mit Titel, Beschreibung links und Vermerk rechts.
func _card(parent: Node, title: String, desc: String, tag: String, marked: bool, height: = 68.0) -> Button:
	var b = Button.new()
	b.custom_minimum_size = Vector2(0, height)
	if marked:
		b.add_theme_stylebox_override("normal", _marked())
	parent.add_child(b)
	var h = HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 16
	h.offset_right = -16
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var left = VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_constant_override("separation", 2)
	h.add_child(left)
	var lines = [[title, 22, Color(0.95, 0.9, 0.75)]]
	if desc != "":
		lines.append([desc, 15, Color(0.66, 0.63, 0.56)])
	for t in lines:
		var l = _label(left, t[0], t[1], t[2])
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tag != "":
		var r = _label(h, tag, 15, Color(0.85, 0.68, 0.38))
		r.autowrap_mode = TextServer.AUTOWRAP_OFF
		r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func _back_button(parent: Node, back: Callable) -> Button:
	var bb = Button.new()
	bb.text = "Zurück"
	bb.custom_minimum_size = Vector2(0, 40)
	bb.pressed.connect( func():
		A.play("back_001", -6)
		back.call())
	parent.add_child(bb)
	return bb

func flasks(id: String):
	var S = G.S
	var p = G.main.player
	var change = func(d: int):
		S.flask_hp = clamp(S.flask_hp + d, 0, S.flask_total)
		p.full_restore()
		G.save_game()
		flasks(id)
	show_list("Flaschen aufteilen", [
		{"text": "Mehr Leben (+1 Karmesin)", "cb": func(): change.call(1), "disabled": S.flask_hp >= S.flask_total}, 
		{"text": "Mehr Mana (+1 Azur)", "cb": func(): change.call(-1), "disabled": S.flask_hp <= 0}, 
	], func(): bonfire(id), G.t("Karmesin: %d    Azur: %d\nHeilt %d Leben oder %d Mana pro Schluck.") % [S.flask_hp, S.flask_total - S.flask_hp, G.flask_heal(), G.flask_mana()], 0.27)


const TABS: = [["weapon", "Waffen"], ["shield", "Schilde"], ["armor", "Rüstungen"], ["ring", "Talismane"], ["spell", "Künste"], ["item", "Gegenstände"], ["key", "Wichtiges"]]

func equipment(back: Callable, pause: = false):
	inventory(back, pause)

func _owned(tab: String) -> Array:
	var S = G.S
	match tab:
		"weapon":
			return S.weapons.keys()
		"shield":
			return S.shields
		"armor":
			return S.armors.keys()
		"ring":
			return S.rings
		"spell":
			return S.spells
		"item":
			return Items.usable()
	return Items.DATA.keys().filter( func(i): return Items.DATA[i].kind == "key" and Items.count(i) > 0)

func _info(tab: String, id: String) -> Dictionary:
	var table = {"weapon": G.WEAPONS, "shield": G.SHIELDS, "armor": G.ARMORS, "ring": G.RINGS, "spell": G.SPELLS}
	return Items.DATA[id] if tab in ["item", "key"] else table[tab][id]

func _icon(tab: String, id: String, size: float) -> Control:
	var it = _info(tab, id)
	if tab in ["weapon", "shield"] and it.get("mesh", "") != "":
		var t = TextureRect.new()
		t.texture = G.main.hud.icon(it.mesh, {"steel": Lib.emat("icon_steel", Color(0.62, 0.66, 0.74), 0.35)} if tab == "weapon" else {}, "", 0.75 if tab == "weapon" else 0.0)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(size, size)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return t
	var c = preload("res://scripts/item_icon.gd").new()
	c.kind = it.get("icon", tab)
	c.col = it.get("col", {"armor": Color(0.7, 0.72, 0.76), "ring": Color(0.95, 0.75, 0.35), "spell": Color(1.0, 0.5, 0.2), "shield": Color(0.6, 0.6, 0.65)}.get(tab, Color(0.8, 0.8, 0.8)))
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _equipped(tab: String, id: String) -> bool:
	if tab == "item":
		return G.S.get("item_sel", "") == id
	return tab != "key" and G.S[tab] == id

func inventory(back: Callable, pause: = false):
	_begin(0.75, pause)
	screen = "inventory"
	back_cb = back
	var S = G.S
	var frame = PanelContainer.new()
	root.add_child(frame)
	frame.anchor_left = 0.02
	frame.anchor_right = 0.98
	frame.anchor_top = 0.02
	frame.anchor_bottom = 0.945
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	frame.add_child(v)
	_header(v, "Inventar")
	UI.divider(v)
	var tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	for t in TABS:
		var key: String = t[0]
		var b = Button.new()
		b.text = t[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if key == inv_tab:
			b.add_theme_stylebox_override("normal", _marked())
		b.pressed.connect( func():
			A.play("click_001", -8)
			inv_tab = key
			inv_sel = ""
			inventory(back, pause))
		tabs.add_child(b)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var sc = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_stretch_ratio = 1.3
	h.add_child(sc)
	var grid = GridContainer.new()
	grid.columns = 5 if get_viewport().get_visible_rect().size.x >= 1500 else 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(grid)
	var side = PanelContainer.new()
	side.add_theme_stylebox_override("panel", UI.panel(20, 18, true))
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(side)
	if get_viewport().get_visible_rect().size.x >= 1350:
		_status(h)
	var detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 8)
	side.add_child(detail)

	var ids = _owned(inv_tab)
	if not ids.has(inv_sel):
		inv_sel = ""
		for id in ids:
			if inv_sel == "" or _equipped(inv_tab, id):
				inv_sel = id
	var focus: Button = null
	for id in ids:
		var key: String = id
		var it = _info(inv_tab, id)
		var card = Button.new()
		card.custom_minimum_size = Vector2(128, 144)
		var normal: = UI.box(UI.SLOT_LIT_TEX if _equipped(inv_tab, id) else UI.SLOT_TEX, 20, 20)
		var lit: = UI.box(UI.SLOT_LIT_TEX, 20, 20)
		card.add_theme_stylebox_override("normal", normal)
		for st in ["hover", "focus", "pressed"]:
			card.add_theme_stylebox_override(st, lit)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var eq = _equipped(inv_tab, id)
		var cv = VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 6
		cv.offset_right = -6
		cv.offset_top = 4
		cv.offset_bottom = -4
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cv)
		var ic = _icon(inv_tab, id, 80)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(ic)
		var name = G.t(it.name)
		if inv_tab in ["weapon", "armor"] and int(S[inv_tab + "s"].get(id, 0)) > 0:
			name += " +%d" % int(S[inv_tab + "s"][id])
		if inv_tab in ["item", "key"] and Items.count(id) > 1:
			name += " ×%d" % Items.count(id)
		var l = _label(cv, name, 16, Color(1.0, 0.9, 0.6) if eq else Color(0.86, 0.83, 0.75), true)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.focus_entered.connect( func():
			inv_sel = key
			_detail(detail, inv_tab, key))
		card.mouse_entered.connect( func(): _detail(detail, inv_tab, key))
		card.pressed.connect( func():
			_use_card(key)
			inventory(back, pause))
		grid.add_child(card)
		if key == inv_sel:
			focus = card
	if ids.is_empty():
		_label(grid, "Hier ist noch nichts.", 18, Color(0.6, 0.58, 0.5)).autowrap_mode = TextServer.AUTOWRAP_OFF
	else:
		_detail(detail, inv_tab, inv_sel)

	var foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 20)
	v.add_child(foot)
	var info = HBoxContainer.new()
	info.add_theme_constant_override("separation", 6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(info)
	var foot_parts = [["weight", G.t("Traglast %.0f / %.0f  →  %s") % [G.equip_weight(), G.max_load(), G.t(G.weight_name())]],
		["runes", G.t("Runen %d") % S.runes], ["ember", G.t("Glutsteine %d") % S.glut]]
	for i in foot_parts.size():
		if i > 0:
			var gap = Control.new()
			gap.custom_minimum_size = Vector2(14, 0)
			info.add_child(gap)
		_value_icon(info, foot_parts[i][0], 20.0)
		_label(info, foot_parts[i][1], 17, Color(0.75, 0.72, 0.65)).autowrap_mode = TextServer.AUTOWRAP_OFF
	var bb = Button.new()
	bb.text = "Zurück"
	bb.custom_minimum_size = Vector2(220, 40)
	bb.pressed.connect( func():
		A.play("back_001", -6)
		back.call())
	foot.add_child(bb)
	(focus if focus else bb).grab_focus.call_deferred()

# Werte der Spielfigur neben dem Inventar
func _status(parent: Node):
	var S = G.S
	var v: = VBoxContainer.new()
	v.custom_minimum_size = Vector2(250, 0)
	v.add_theme_constant_override("separation", 1)
	parent.add_child(v)
	_section(v, "Werte")
	var g: = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 0)
	v.add_child(g)
	var rows: = [["Stufe", S.level, "level"], ["Runen", S.runes, "runes"], ["", "", ""]]
	for k in G.STAT_NAMES:
		rows.append([G.STAT_NAMES[k], G.stat(k), k])
	rows.append_array([["", "", ""], ["Leben", G.max_hp(), "hp"], ["Mana", G.max_mp(), "mp"], ["Ausdauer", G.max_stam(), "stamina"],
		["Angriffskraft", int(G.attack_power()), "attack"], ["Schutz %", int(G.defense() * 100), "defense"],
		["Gewicht", "%.0f / %.0f" % [G.equip_weight(), G.max_load()], "weight"]])
	for r in rows:
		if r[0] == "":
			_label(g, "", 18)
			_label(g, "", 18)
			continue
		var head = HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(head)
		_value_icon(head, r[2], 18.0)
		var name_l: = _label(head, r[0], 18)
		name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var val: = _label(g, str(r[1]), 18, Color(0.95, 0.92, 0.85))
		val.autowrap_mode = TextServer.AUTOWRAP_OFF
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _use_card(id: String):
	A.play("click_001", -6)
	if inv_tab == "key":
		return
	if inv_tab == "item":
		G.S.item_sel = id
	else:
		G.S[inv_tab] = id
		G.main.player.refresh_equipment()
	inv_sel = id
	G.save_game()

func _detail(box: VBoxContainer, tab: String, id: String):
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var it = _info(tab, id)
	var S = G.S
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	head.add_child(_icon(tab, id, 110))
	var title = _label(head, it.name, 30)
	UI.heading(title, 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if it.get("desc", "") != "":
		_label(box, it.desc, 17, Color(0.78, 0.75, 0.68))
	box.add_child(HSeparator.new())
	var rows: = []
	var cur: String = S.get(tab, "") if tab not in ["item", "key"] else ""
	match tab:
		"weapon":
			var w = G.WEAPONS[cur]
			rows = [["Angriff", int(G.attack_power(cur)), int(G.attack_power(id)), 1], ["Tempo", w.spd, it.spd, 1], ["Reichweite", w.reach, it.reach, 1],
				["Haltungsschaden", w.poise, it.poise, 1], ["Todesstoß ×", w.get("crit", 1.0), it.get("crit", 1.0), 1], ["Gewicht", w.weight, it.weight, -1]]
		"shield":
			var w = G.SHIELDS[cur]
			rows = [["Block %", int(w.block * 100), int(it.block * 100), 1], ["Parierfenster ms", int(G.deflect_window(cur) * 1000), int(G.deflect_window(id) * 1000), 1], ["Gewicht", w.weight, it.weight, -1]]
		"armor":
			var w = G.ARMORS[cur]
			rows = [["Schutz %", int((w.def + 0.025 * int(S.armors.get(cur, 0))) * 100), int((it.def + 0.025 * int(S.armors.get(id, 0))) * 100), 1], ["Standfestigkeit", w.poise, it.poise, 1], ["Gewicht", w.weight, it.weight, -1]]
		"spell":
			rows = [["Mana", G.SPELLS[cur].cost, it.cost, -1]]
	if rows.size() > 0:
		var g = GridContainer.new()
		g.columns = 4
		g.add_theme_constant_override("h_separation", 24)
		box.add_child(g)
		for t in ["", "Angelegt", "Neu", ""]:
			_label(g, t, 14, Color(0.6, 0.57, 0.5)).autowrap_mode = TextServer.AUTOWRAP_OFF
		for r in rows:
			var diff = (float(r[2]) - float(r[1])) * r[3]
			var col = Color(0.5, 0.9, 0.5) if diff > 0.001 else (Color(0.95, 0.45, 0.4) if diff < -0.001 else Color(0.85, 0.85, 0.85))
			var f = func(x): return str(x) if x is int else "%.2f" % x
			for cell in [_label(g, r[0], 18), _label(g, f.call(r[1]), 18, Color(0.7, 0.7, 0.7)), _label(g, f.call(r[2]), 18, col), _label(g, "▲" if diff > 0.001 else ("▼" if diff < -0.001 else ""), 16, col)]:
				cell.autowrap_mode = TextServer.AUTOWRAP_OFF
	if tab == "weapon":
		var grades: = []
		for st in [["str", "Stärke"], ["dex", "Geschick"], ["int", "Weisheit"]]:
			if it.get(st[0], 0.0) > 0.0:
				grades.append("%s %s" % [G.t(st[1]), G.scaling_grade(it[st[0]])])
		_label(box, G.t("Skalierung: ") + "  ·  ".join(grades), 17, Color(0.85, 0.8, 0.6))
		_label(box, G.t("Schaden: ") + Dmg.label(it), 17, Color(0.85, 0.8, 0.6))
		var art: = Arts.of(id)
		if not art.is_empty():
			_label(box, C.fmt(G.t("Waffenkunst ({art}): %s  (%d Mana)\n%s")) % [G.t(art.name), art.mp, G.t(art.desc)], 17, Color(0.7, 0.85, 1.0))
	elif tab == "armor":
		var parts: = []
		for k in it.get("res", {}):
			var v: int = int(round((1.0 - it.res[k]) * 100.0))
			parts.append("%s %s%d %%" % [G.t(Dmg.name_of(k)), "+" if v > 0 else "", v])
		if not parts.is_empty():
			_label(box, G.t("Schutz je Art: ") + ", ".join(parts), 16, Color(0.85, 0.8, 0.6))
	var hint: = ""
	if tab == "item":
		hint = C.fmt(G.t("Anzahl: %d\nWählen legt den Gegenstand auf die Schnelltaste ({item}). {item_next} wechselt.")) % Items.count(id)
	elif tab == "key":
		hint = "Wichtiger Gegenstand."
	else:
		hint = "Angelegt." if _equipped(tab, id) else "Wählen zum Anlegen."
	_label(box, hint, 16, Color(0.95, 0.85, 0.55))

func quest_log(back: Callable, pause: = false):
	Quests.sync()
	_begin(0.75, pause)
	screen = "quests"
	back_cb = back
	var v = _panel(0.5, 900)
	_title(v, "Aufgaben")
	v.add_child(HSeparator.new())
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, min(560.0, get_viewport().get_visible_rect().size.y - 260.0))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	var entries = Quests.log_entries()
	if entries.is_empty():
		_label(list, "Noch keine Aufgaben. Sprich mit den Menschen, denen du begegnest.", 18, Color(0.7, 0.68, 0.6), true)
	for q in entries:
		var done = q.stage == Quests.DONE
		var failed = q.stage == Quests.FAILED
		var col = Color(0.55, 0.8, 0.5) if done else (Color(0.8, 0.45, 0.4) if failed else Color(1.0, 0.88, 0.55))
		_label(list, G.t(q.name) + G.t("  –  erfüllt" if done else ("  –  gescheitert" if failed else "")), 22, col)
		_label(list, q.text, 17, Color(0.82, 0.79, 0.72) if not (done or failed) else Color(0.6, 0.58, 0.52))
		list.add_child(HSeparator.new())
	var bb = Button.new()
	bb.text = "Zurück"
	bb.pressed.connect( func(): back.call())
	v.add_child(bb)
	bb.grab_focus.call_deferred()


func upgrade_cost(lvl: int) -> Array:
	return [lvl + 1, int(600 * pow(lvl + 1, 1.5))]

func smith():
	var S = G.S
	var maxw = 7 if G.flag("npc_orin") else 3
	var maxa = 5 if G.flag("npc_orin") else 3
	var list = []
	for kind in ["weapons", "armors"]:
		var table = G.WEAPONS if kind == "weapons" else G.ARMORS
		var mx = maxw if kind == "weapons" else maxa
		for id in S[kind]:
			var l = int(S[kind][id])
			var cost = upgrade_cost(l)
			var key: String = id
			var k: String = kind
			var text = "%s +%d" % [G.t(table[id].name), l]
			var desc: = ""
			if l >= mx:
				text += "   (Maximum)"
				desc = "" if G.flag("npc_orin") else "Ein Meisterschmied könnte mehr herausholen."
			else:
				text += G.t("  →  +%d    %d Glut · %d Runen") % [l + 1, cost[0], cost[1]]
				if kind == "weapons":
					desc = G.t("Angriff %d → %d") % [int(G.attack_power(id, l)), int(G.attack_power(id, l + 1))]
				else:
					desc = G.t("Schutz %.1f%% → %.1f%%") % [(G.ARMORS[id].def + 0.025 * l) * 100, (G.ARMORS[id].def + 0.025 * (l + 1)) * 100]
			list.append({"text": text, "desc": desc, "disabled": l >= mx or S.glut < cost[0] or S.runes < cost[1], "cb": func():
				S.glut -= cost[0]
				S.runes -= cost[1]
				S[k][key] = l + 1
				A.play("impactMetal_heavy_001", 2, 1.1)
				A.play("impactBell_heavy_000", -6, 1.4)
				G.main.player.refresh_equipment()
				G.save_game()
				smith()})
	show_list(G.t("Schmiede"), list, func(): close(), G.t("Glutsteine: %d    Runen: %d") % [S.glut, S.runes], 0.3, false, 0.3, 640)


const STOCK: = {
	"falk": [["use", "heilkraut", 300], ["use", "frostflakon", 700], ["use", "aschebeutel", 500], ["knives", "Wurfmesser x10", 300, 10]], 
	"kraemer": [["use", "heilkraut", 350], ["use", "brandkrug", 600], ["use", "eisensalbe", 800], ["use", "blutharz", 900], ["use", "heimstein", 1200], ["knives", "Wurfmesser x8", 250, 8], ["glut", "Glutstein", 1500, 1], ["shield", "wood"], ["ring", "blutring"], ["weapon", "greataxe"]], 
	"mira": [["weapon", "rapier"], ["ring", "lastring"], ["knives", "Wurfmesser x12", 300, 12]], 
	"gawen": [["weapon", "claymore"], ["armor", "gawen"], ["glut", "Glutstein", 2200, 1]], 
	"morwen": [["spell", "aschenlanze"], ["spell", "glutnova"], ["spell", "feuerball", 1800]], 
}

func shop(vendor: String):
	var S = G.S
	var list = [{"text": "Verkaufen ...", "desc": "Trage, was du nicht brauchst, gegen Runen ein.", "cb": func(): sell(vendor)}]
	for entry in STOCK[vendor]:
		var e = entry
		var kind: String = e[0]
		var name: = ""
		var price: = 0
		var desc: = ""
		var disabled: = false
		var value = null
		if kind == "use":
			var it = Items.DATA[e[1]]
			name = "%s  (%d)" % [G.t(it.name), Items.count(e[1])]
			price = e[2]
			value = e[1]
			desc = it.desc
			disabled = Items.count(e[1]) >= 9
		elif kind in ["knives", "glut"]:
			name = e[1]
			price = e[2]
			value = e[3]
			if kind == "glut":
				var bought = int(S.flags.get("glut_" + vendor, 0))
				desc = G.t("Zum Schmieden. Noch %d auf Lager.") % (6 - bought)
				disabled = bought >= 6
		else:
			var table = {"weapon": G.WEAPONS, "shield": G.SHIELDS, "ring": G.RINGS, "armor": G.ARMORS, "spell": G.SPELLS}[kind]
			var it = table[e[1]]
			name = G.t(it.name)
			price = e[2] if e.size() > 2 else it.get("price", 2000)
			desc = it.get("desc", "")
			value = e[1]
			var owned = S[kind + "s"].has(e[1])
			if owned:
				disabled = true
				name += "  (im Besitz)"
		list.append({"text": G.t("%s    —    %d Runen") % [G.t(name), price], "desc": desc, "disabled": disabled or S.runes < price, "cb": func():
			S.runes -= price
			if kind == "glut":
				S.flags["glut_" + vendor] = int(S.flags.get("glut_" + vendor, 0)) + 1
			A.play("handleCoins", 2)
			G.main.give(kind, value, e[1] if kind in ["knives", "glut"] else (Items.DATA[value].name if kind == "use" else name))
			G.save_game()
			shop(vendor)})
	show_list(G.t("Handel"), list, func(): close(), G.t("Runen: %d") % S.runes, 0.3, false, 0.3, 600)


func _confirm_dev(back: Callable, p: bool):
	var yes: = func():
		G.cfg.dev = true
		G.save_cfg()
		settings(back, p)
	show_list("Entwicklermodus einschalten?", [{"text": "Ja, ich will testen", "desc": "Öffnet Werkzeuge, die das Spiel aushebeln.", "cb": yes}], func(): settings(back, p), "Nur zum Testen gedacht. Er verändert deinen Spielstand.", 0.5, p, 0.55, 520)

func sell(vendor: String):
	var list: = []
	for offer in Trade.offers():
		var o: Dictionary = offer
		var do: = func():
			if Trade.sell(o):
				A.play("handleCoins", 2)
				G.save_game()
			sell(vendor)
		var cb: = do
		if o.gear:
			cb = func():
				show_list(G.t("Wirklich verkaufen?"), [{"text": G.t("%s verkaufen für %d Runen") % [G.t(o.name), o.value], "cb": do}], func(): sell(vendor), G.t("Ausrüstung ist danach weg, auch ihre Verstärkung."), 0.3, false, 0.3, 600)
		list.append({"text": G.t("%s    —    %d Runen") % [G.t(o.name), o.value], "cb": cb})
	var info: = G.t("Runen: %d") % G.S.runes
	if list.is_empty():
		info += "    Du hast nichts, was er kaufen würde."
	show_list("Verkaufen", list, func(): shop(vendor), info, 0.3, false, 0.3, 600)

func pause():
	var entries = [
		{"text": "Weiterspielen", "cb": func(): close()}, 
		{"text": "Inventar", "cb": func(): inventory( func(): pause(), true)}, 
		{"text": "Aufgaben", "cb": func(): quest_log( func(): pause(), true)}, 
		{"text": "Steuerung", "cb": func(): controls( func(): pause(), true)}, 
		{"text": "Einstellungen", "cb": func(): settings( func(): pause(), true)}, 
		{"text": "Zum Hauptmenü", "cb": func():
			G.save_game()
			close()
			G.main.to_title()}, 
	]
	if G.main.can_unstuck():
		entries.insert(entries.size() - 1, {"text": "Zum letzten Glutmal", "desc": "Falls du festhängst: zurück an das Feuer, an dem du zuletzt gerastet hast.", "cb": func():
			close()
			G.main.unstuck()})
	if G.cfg.dev:
		entries.insert(1, {"text": "Entwicklermenü", "desc": "Werkzeuge zum Testen.", "cb": func(): DevMenu.open(self)})
	var line: String = G.t("Spielzeit %d:%02d · Tode: %d") % [int(G.S.time) / 60, int(G.S.time) % 60, G.S.deaths]
	if Net.active:
		var names: Array = [Net.my_name()]
		for info in Net.roster.values():
			names.append(info.name)
		line += "\n" + (G.main.CoopMenu.invite_text() if Net.hosting else "") + "\n" + ", ".join(names)
	show_list("Pause", entries, func(): close(), line, 0.5, true, 0.55, 420)

func _refocus(first: String, second: = ""):
	await get_tree().process_frame
	if not root:
		return
	for n in [first, second]:
		var c = root.find_child(n, true, false) if n != "" else null
		if c and not (c is BaseButton and c.disabled):
			c.grab_focus()
			return

# Übersicht der aktuellen Belegung, mit Umschalter zwischen beiden Geräten
func controls(back: Callable, p: = false):
	help_pad = C.device == "pad"
	_controls_page(back, p)

func _controls_page(back: Callable, p: bool):
	_begin(0.7, p)
	screen = "controls"
	back_cb = back
	var v = _panel(0.5, 1040)
	_title(v, "Steuerung")
	_tab_bar(v, [["Tastatur & Maus", not help_pad], ["Controller", help_pad]], func(i):
		help_pad = i == 1
		_controls_page(back, p))
	if help_pad:
		_label(v, G.t(C.TYPES[C.glyph_type()]) + ("" if C.connected() else "  –  " + G.t("nicht verbunden")), 17, UI.DIM, true)
		v.add_child(preload("res://scripts/pad_diagram.gd").new())
	else:
		var h: = HBoxContainer.new()
		h.add_theme_constant_override("separation", 40)
		v.add_child(h)
		var cols: = [["Bewegung", "Gegenstände", "Sonstiges"], ["Kampf"]]
		for groups in cols:
			var col: = VBoxContainer.new()
			col.add_theme_constant_override("separation", 3)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(col)
			for group in groups:
				var head: = _label(col, group, 19, UI.GOLD_HI)
				UI.heading(head, 19, UI.GOLD_HI)
				for r in C.ACTIONS:
					if r[2] != group or r[0] == "jump":
						continue
					var row: = HBoxContainer.new()
					row.add_theme_constant_override("separation", 6)
					row.custom_minimum_size = Vector2(0, 24)
					col.add_child(row)
					var l: = _label(row, r[1], 16)
					l.autowrap_mode = TextServer.AUTOWRAP_OFF
					l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					for code in C.binds(r[0], false).slice(0, 2):
						row.add_child(Glyph.make(code, 22))
	_label(v, "Parieren im Moment des Treffers füllt die Haltung des Gegners. Ist sie voll, folgt mit dem leichten Angriff der Todesstoß. Im Sprint: Sprung nach vorn.", 15, UI.DIM, true)
	var bottom: = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	v.add_child(bottom)
	var change: = Button.new()
	change.text = "Belegung ändern"
	change.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	change.custom_minimum_size = Vector2(0, 40)
	change.pressed.connect(func():
		A.play("click_001", -8)
		var here: = func(): _controls_page(back, p)
		if help_pad:
			pad_page(here, p)
		else:
			mouse_page(here, p))
	bottom.add_child(change)
	var bb: = _back_button(bottom, back)
	bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_keys([["tabs", "Gerät wechseln"], ["ok", "Bestätigen"], ["back", "Zurück"]])
	bb.grab_focus.call_deferred()

func _tab_bar(parent: Node, tabs: Array, pick: Callable):
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	parent.add_child(h)
	for i in tabs.size():
		var b: = Button.new()
		b.text = tabs[i][0]
		b.name = "tab%d" % i
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if tabs[i][1]:
			b.add_theme_stylebox_override("normal", _marked())
		b.pressed.connect(func():
			A.play("click_001", -8)
			pick.call(i))
		h.add_child(b)

func _grabber(col: Color) -> ImageTexture:
	var img = Image.create(22, 22, false, Image.FORMAT_RGBA8)
	for y in 22:
		for x in 22:
			var d = abs(x - 10.5) + abs(y - 10.5)
			if d <= 10.0:
				img.set_pixel(x, y, col if d > 4.0 and d < 8.0 else col.lightened(0.35))
	return ImageTexture.create_from_image(img)

func _section(parent: Node, text: String):
	var l = _label(parent, text, 22, UI.GOLD_HI)
	UI.heading(l, 22, UI.GOLD_HI)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	UI.divider(parent, 14.0)

func _row(parent: Node, text: String) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.custom_minimum_size = Vector2(0, 38)
	parent.add_child(h)
	var l = _label(h, text, 19)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size = Vector2(250, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return h

func _slider(parent: Node, key: String, text: String, lo: float, hi: float, step: float, fmt: Callable, store = null) -> HSlider:
	if store == null:
		store = G.cfg
	var h = _row(parent, text)
	var sl = HSlider.new()
	sl.name = key
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = store[key]
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size = Vector2(0, 24)
	sl.focus_mode = Control.FOCUS_ALL
	h.add_child(sl)
	var val = _label(h, fmt.call(sl.value), 18, Color(1.0, 0.9, 0.62))
	val.autowrap_mode = TextServer.AUTOWRAP_OFF
	val.custom_minimum_size = Vector2(66, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sl.value_changed.connect( func(x: float):
		store[key] = snapped(x, step)
		val.text = fmt.call(x)
		A.update_volume()
		if key == "brightness":
			G.main.apply_quality()
		elif key in ["dead_l", "dead_r", "trigger"]:
			C.apply()
		G.save_cfg())
	if key == "sfx":
		sl.drag_ended.connect( func(_c): A.play("click_001", -4))
	if key == "vib_level":
		sl.value_changed.connect( func(_x): C.test_rumble())
	return sl

# Auswahl mit Pfeilen: Klick auf die Mitte oder die Pfeile blättert.
func _selector(parent: Node, key: String, text: String, shown: String, step: Callable, back: Callable, p: bool):
	_cycle(parent, key, text, shown, step, func(): settings(back, p))

# Wie _selector, baut danach aber die angegebene Seite neu auf und bleibt an der Stelle
func _cycle(parent: Node, key: String, text: String, shown: String, step: Callable, redraw: Callable):
	var h = _row(parent, text)
	var apply: = func(dir: int, focus: String):
		A.play("click_001", -8)
		step.call(dir)
		G.save_cfg()
		var pos: = 0
		var old = h.get_parent()
		while old and not old is ScrollContainer:
			old = old.get_parent()
		if old:
			pos = old.scroll_vertical
		redraw.call()
		# Erst nach dem Aufbau stimmen die Maße, dann Fokus und Position setzen
		await get_tree().process_frame
		var again = root.find_child(focus, true, false) if root else null
		if again:
			again.grab_focus()
		if root:
			for sc in root.find_children("*", "ScrollContainer", true, false):
				sc.scroll_vertical = pos
	for d in [-1, 0, 1]:
		var b = Button.new()
		b.text = "‹" if d < 0 else ("›" if d > 0 else shown)
		b.name = key + str(d + 1)
		b.custom_minimum_size = Vector2(44, 34)
		if d == 0:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.set_meta("cycle", func(dir: int): apply.call(dir, key + "1"))
		else:
			b.focus_mode = Control.FOCUS_NONE
		var dir = d if d != 0 else 1
		b.pressed.connect( func(): apply.call(dir, key + "1"))
		h.add_child(b)

# Scrollbare Einstellungsseite: liefert [Außenfeld, Liste]
func _settings_page(title: String, p: bool, width: = 780.0) -> Array:
	_begin(0.7, p)
	var t: Theme = root.theme
	var groove = _box(Color(0.1, 0.085, 0.06, 1.0), Color(0.4, 0.33, 0.2), 1, 4)
	var filled = _box(Color(0.62, 0.45, 0.17, 1.0), Color(0.85, 0.68, 0.36), 1, 4)
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	t.set_icon("grabber", "HSlider", _grabber(Color(0.82, 0.66, 0.34)))
	t.set_icon("grabber_highlight", "HSlider", _grabber(Color(1.0, 0.86, 0.52)))
	var v = _panel(0.5, width)
	_title(v, title)
	var list = _scroll(v, min(620.0, get_viewport().get_visible_rect().size.y - 250.0))
	list.add_theme_constant_override("separation", 7)
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_right", 14)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc = list.get_parent()
	sc.remove_child(list)
	sc.add_child(margin)
	margin.add_child(list)
	return [v, list]

# Voreinstellung: eine Wahl setzt alle Einzelwerte
func _preset_selector(list: Node, redraw: Callable):
	var id: String = G.cfg.get("preset", "hoch")
	_cycle(list, "preset", "Grafik-Voreinstellung", Gfx.NAMES.get(id, id), func(d):
		var i: int = Gfx.ORDER.find(G.cfg.get("preset", "hoch"))
		if i < 0:
			i = 2 if d < 0 else 1
		Gfx.set_preset(Gfx.ORDER[posmod(i + d, Gfx.ORDER.size())])
		G.main.apply_quality(), redraw)

# Erweiterte Grafikeinstellungen: jeder Effekt einzeln
func graphics(back: Callable, p: = false):
	var zurueck: = func():
		settings(back, p)
		var b = root.find_child("gfx_more", true, false)
		if b:
			b.grab_focus.call_deferred()
	var page: = _settings_page("Erweiterte Grafik", p)
	var v: VBoxContainer = page[0]
	var list: VBoxContainer = page[1]
	screen = "graphics"
	back_cb = zurueck
	var redraw: = func(): graphics(back, p)
	_preset_selector(list, redraw)
	for group in Gfx.OPTIONS:
		_section(list, group[0])
		for o in group[1]:
			var key: String = o[0]
			var steps: Array = o[2]
			_cycle(list, key, o[1], steps[clampi(Gfx.v(key), 0, steps.size() - 1)], func(d):
				Gfx.step_option(key, steps.size(), d)
				G.main.apply_quality(), redraw)
	_section(list, "Blut")
	var blood_names = ["Wenig", "Mittel", "Viel"]
	_slider(list, "blood", "Blutmenge", 0, blood_names.size() - 1, 1, func(x): return G.t(blood_names[clampi(roundi(x), 0, blood_names.size() - 1)]))
	_label(list, "* wirkt erst, wenn ein Gebiet neu geladen wird. Cinematisch ist für starke Grafikkarten gedacht.", 14, Color(0.6, 0.57, 0.5))
	_back_button(v, zurueck)
	_keys([["nav", "Wählen"], ["ok", "Ändern"], ["back", "Zurück"]])
	var f = root.find_child("preset1", true, false)
	if f:
		f.grab_focus.call_deferred()

func _open_level_editor():
	A.play("click_001", -8)
	if not G.S.is_empty():
		G.save_game()
	close()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://level_editor.tscn")

func settings(back: Callable, p: = false):
	var cfg = G.cfg
	var page: = _settings_page("Einstellungen", p)
	var v: VBoxContainer = page[0]
	var list: VBoxContainer = page[1]
	screen = "settings"
	back_cb = back

	_section(list, "Sprache / Language")
	_selector(list, "lang", "Sprache / Language", G.LANGS[G.cfg.lang], func(_d):
		G.set_lang("en" if G.cfg.lang == "de" else "de"), back, p)

	_section(list, "Ton")
	var percent = func(x): return "%d %%" % roundi(x * 100)
	var first = _slider(list, "music", "Musik", 0.0, 1.0, 0.05, percent)
	_slider(list, "sfx", "Effekte", 0.0, 1.0, 0.05, percent)

	_section(list, "Steuerung")
	for entry in [["to_keys", "Tastatur & Maus  ›", mouse_page], ["to_pad", "Controller  ›", pad_page]]:
		var go: = Button.new()
		go.name = entry[0]
		go.text = entry[1]
		go.custom_minimum_size = Vector2(0, 40)
		var page_fn: Callable = entry[2]
		var button_name: String = entry[0]
		go.pressed.connect(func():
			A.play("click_001", -8)
			page_fn.call(func():
				settings(back, p)
				_refocus(button_name), p))
		list.add_child(go)
	_selector(list, "camturn", "Kamera dreht mit", "Ja" if cfg.cam_turn else "Nein", func(_d):
		cfg.cam_turn = not cfg.cam_turn, back, p)
	var dist_names = ["Nah", "Mittel", "Weit"]
	_slider(list, "cam_dist", "Kameraabstand", 0, dist_names.size() - 1, 1, func(x): return G.t(dist_names[clampi(roundi(x), 0, dist_names.size() - 1)]))

	_section(list, "Anzeige")
	_selector(list, "window", "Anzeigemodus", "Vollbild" if cfg.fullscreen else "Fenster", func(_d):
		cfg.fullscreen = not cfg.fullscreen
		G.main.apply_quality(), back, p)
	var options: Array = G.main.resolution_options()
	var cur: String = cfg.get("res", "native") if options.has(cfg.get("res", "native")) else "native"
	var native: Vector2i = G.main.screen_size()
	_selector(list, "res", G.t("Auflösung"), G.t("Nativ (%d × %d)") % [native.x, native.y] if cur == "native" else cur.replace("x", " × "), func(d):
		cfg.res = options[posmod(options.find(cur) + d, options.size())]
		G.main.apply_quality(), back, p)
	_preset_selector(list, func(): settings(back, p))
	# Aus und An; wie fein sie gerechnet werden, steht in den erweiterten Einstellungen
	_selector(list, "relief", "Heightmaps (3D-Relief)", "An" if Gfx.v("g_relief") > 0 else "Aus", func(_d):
		Gfx.toggle_relief()
		G.main.apply_quality(), back, p)
	var mehr = Button.new()
	mehr.name = "gfx_more"
	mehr.text = "Erweiterte Grafikeinstellungen  ›"
	mehr.custom_minimum_size = Vector2(0, 36)
	mehr.pressed.connect(func():
		A.play("click_001", -8)
		graphics(back, p))
	list.add_child(mehr)
	_slider(list, "brightness", "Helligkeit", 0.7, 1.6, 0.05, percent)
	_label(list, "Vollbild: Die Auflösung bestimmt die Schärfe der Spielwelt. Manche Effekte gelten erst im nächsten Gebiet.", 14, Color(0.6, 0.57, 0.5))

	_section(list, "Werkzeuge")
	var editor = Button.new()
	editor.name = "level_editor"
	editor.text = "Level-Editor  ›"
	editor.tooltip_text = "Eigenen Level-Editor öffnen (speichert vorher das Spiel)"
	editor.custom_minimum_size = Vector2(0, 40)
	editor.pressed.connect(_open_level_editor)
	list.add_child(editor)

	_section(list, "Entwickler")
	_selector(list, "dev", "Entwicklermodus", "An" if cfg.dev else "Aus", func(_d):
		if cfg.dev:
			cfg.dev = false
			cfg.god = false
			cfg.dev_show = false
		else:
			_confirm_dev.call_deferred(back, p), back, p)
	if cfg.dev:
		_selector(list, "god", "Unverwundbar  [F4]", "An" if cfg.get("god", false) else "Aus", func(_d):
			G.main.toggle_god(), back, p)
		_label(list, "[F7] Bossphase überspringen   ·   [F9] Boss überspringen (auch im Pausemenü)", 14, Color(0.6, 0.57, 0.5))
	_back_button(v, back)
	_keys([["nav", "Wählen"], ["ok", "Ändern"], ["back", "Zurück"]])
	first.grab_focus.call_deferred()


# ---------------------------------------------------------------- Steuerungsseiten

func _yes(v: bool) -> String:
	return "Ja" if v else "Nein"

# Kopf beider Seiten: Umschalter; back führt dorthin, wo man herkam
func _input_page(title: String, pad: bool, back: Callable, p: bool, width: float) -> Array:
	var page: = _settings_page(title, p, width)
	screen = "pad" if pad else "keys"
	back_cb = back
	_tab_bar(page[0], [["Tastatur & Maus", not pad], ["Controller", pad]], func(i):
		if i == 0:
			mouse_page(back, p)
		else:
			pad_page(back, p))
	page[0].move_child(page[0].get_child(page[0].get_child_count() - 1), 1)
	return page

func mouse_page(back: Callable, p: = false):
	var cfg = G.cfg
	var page: = _input_page("Tastatur & Maus", false, back, p, 860.0)
	var v: VBoxContainer = page[0]
	var list: VBoxContainer = page[1]
	var redraw: = func(): mouse_page(back, p)
	var num = func(x): return "%.1f" % x
	_section(list, "Maus")
	var first = _slider(list, "sens", "Empfindlichkeit waagrecht", 0.1, 3.0, 0.1, num)
	_slider(list, "sens_y", "Empfindlichkeit senkrecht", 0.1, 3.0, 0.1, num)
	_cycle(list, "m_invx", "X-Achse umkehren", _yes(cfg.invert_x), func(_d): cfg.invert_x = not cfg.invert_x, redraw)
	_cycle(list, "m_invy", "Y-Achse umkehren", _yes(cfg.invert_y), func(_d): cfg.invert_y = not cfg.invert_y, redraw)
	_bind_rows(list, false, redraw)
	_reset_button(list, "Tastatur & Maus zurücksetzen", func():
		C.reset_mouse()
		redraw.call())
	_back_button(v, back)
	_keys([["tabs", "Gerät wechseln"], ["ok", "Ändern"], ["clear", "Belegung entfernen"], ["back", "Zurück"]])
	_focus_top(first)

func pad_page(back: Callable, p: = false):
	var c: Dictionary = C.pad_cfg()
	var page: = _input_page("Controller", true, back, p, 1000.0)
	var v: VBoxContainer = page[0]
	var list: VBoxContainer = page[1]
	var redraw: = func(): pad_page(back, p)
	var percent = func(x): return "%d %%" % roundi(x * 100)
	var num = func(x): return "%.1f" % x
	var flip = func(key: String): return func(_d):
		c[key] = not c[key]
		C.apply()

	var status: = _label(list, "", 21, UI.GOLD_HI, true)
	if C.connected():
		status.text = G.t("Erkannt: %s") % G.t(C.TYPES[C.pad_type])
		_label(list, C.pad_name + "  –  " + G.t("Diese Einstellungen gelten für diese Controller-Art."), 15, UI.DIM, true)
	else:
		status.text = G.t("Kein Controller verbunden")
		_label(list, G.t("Die Einstellungen gelten für: %s. Ein neuer Controller wird sofort erkannt.") % G.t(C.TYPES[C.pad_type]), 15, UI.DIM, true)
	list.add_child(preload("res://scripts/pad_diagram.gd").new())

	_section(list, "Kamera und Sticks")
	var first = _slider(list, "sens_x", "Kamera waagrecht", 0.2, 3.0, 0.1, num, c)
	_slider(list, "sens_y", "Kamera senkrecht", 0.2, 3.0, 0.1, num, c)
	_cycle(list, "p_invx", "X-Achse umkehren", _yes(c.invert_x), flip.call("invert_x"), redraw)
	_cycle(list, "p_invy", "Y-Achse umkehren", _yes(c.invert_y), flip.call("invert_y"), redraw)
	_cycle(list, "curve", "Ansprechkurve der Kamera", C.CURVES[int(c.curve)][0], func(d):
		c.curve = posmod(int(c.curve) + d, C.CURVES.size()), redraw)
	_slider(list, "dead_l", "Totzone Bewegen", 0.05, 0.5, 0.01, percent, c)
	_slider(list, "dead_r", "Totzone Kamera", 0.05, 0.5, 0.01, percent, c)
	list.add_child(preload("res://scripts/stick_view.gd").new())
	_cycle(list, "swap_sticks", "Sticks tauschen", _yes(c.swap_sticks), flip.call("swap_sticks"), redraw)

	_section(list, "Spielgefühl")
	_cycle(list, "sprint", "Sprinten", "Umschalten" if c.sprint_toggle else "Halten", flip.call("sprint_toggle"), redraw)
	_cycle(list, "flick", "Zielwechsel mit dem Kamera-Stick", _yes(c.flick), flip.call("flick"), redraw)
	_slider(list, "trigger", "Auslösepunkt der Trigger", 0.1, 0.9, 0.05, percent, c)
	_cycle(list, "camturn", "Kamera dreht mit", _yes(G.cfg.cam_turn), func(_d): G.cfg.cam_turn = not G.cfg.cam_turn, redraw)

	_section(list, "Vibration")
	_cycle(list, "vib", "Vibration", "An" if c.vib else "Aus", func(_d):
		c.vib = not c.vib
		if c.vib:
			C.test_rumble()
		else:
			C.stop_vibration(), redraw)
	_slider(list, "vib_level", "Stärke", 0.1, 1.0, 0.1, percent, c)
	var test: = Button.new()
	test.text = "Vibration testen"
	test.disabled = not c.vib
	test.custom_minimum_size = Vector2(0, 36)
	test.pressed.connect(func(): C.test_rumble())
	list.add_child(test)

	_section(list, "Anzeige")
	var styles: = ["auto", "xbox", "ps", "nintendo", "generic"]
	var style_names: = {"auto": "Automatisch", "xbox": "Xbox", "ps": "PlayStation", "nintendo": "Nintendo", "generic": "Neutral"}
	_cycle(list, "glyphs", "Tastensymbole", style_names[c.glyphs], func(d):
		c.glyphs = styles[posmod(styles.find(c.glyphs) + d, styles.size())], redraw)
	var sides: = ["auto", "bottom", "right"]
	var side_names: = {"auto": "Automatisch", "bottom": "Untere Taste", "right": "Rechte Taste"}
	_cycle(list, "confirm", "Bestätigen in Menüs", side_names[c.confirm], func(d):
		c.confirm = sides[posmod(sides.find(c.confirm) + d, sides.size())], redraw)

	_bind_rows(list, true, redraw)
	_reset_button(list, "Controller zurücksetzen", func():
		C.reset_pad()
		redraw.call())
	_back_button(v, back)
	_keys([["tabs", "Gerät wechseln"], ["ok", "Ändern"], ["clear", "Belegung entfernen"], ["back", "Zurück"]])
	_focus_top(first)

# Erst fokussieren, wenn die Zeilen ihre Maße haben, sonst springt die Seite beim Öffnen nach unten
func _focus_top(first: Control):
	await get_tree().process_frame
	if not root or not is_instance_valid(first) or not first.is_inside_tree():
		return
	var sc: Node = first.get_parent()
	while sc and not sc is ScrollContainer:
		sc = sc.get_parent()
	if sc:
		sc.scroll_vertical = 0
	first.grab_focus()

func _reset_button(list: Node, text: String, cb: Callable):
	var b: = Button.new()
	b.name = "reset"
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(func():
		A.play("confirmation_001", -6)
		cb.call()
		_refocus("reset"))
	list.add_child(b)

func _bind_rows(list: Node, pad: bool, redraw: Callable):
	var slots: int = 2 if pad else C.MAX_SLOTS
	var group: = ""
	_section(list, "Tastenbelegung")
	_label(list, "Feld wählen und dann die neue Taste drücken. Ist sie schon vergeben, werden die beiden getauscht.", 15, UI.DIM)
	if pad:
		_label(list, "Bewegen, Kamera und Start (Pause) sind fest auf Sticks und Start gelegt.", 15, UI.DIM)
	for r in C.ACTIONS:
		var a: String = r[0]
		if pad and a in C.PAD_MOVES:
			continue
		if r[2] != group:
			group = r[2]
			var head: = _label(list, group, 18, UI.GOLD)
			UI.heading(head, 18, UI.GOLD)
		var h: = _row(list, r[1])
		var codes: = C.binds(a, pad)
		for slot in slots:
			var b: = Button.new()
			b.name = "bind_%s_%d" % [a, slot]
			b.custom_minimum_size = Vector2(0, 36)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.set_meta("bind", [a, pad, slot, redraw])
			var code: String = codes[slot] if slot < codes.size() else ""
			var g: = Glyph.make(code, 26)
			g.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			g.grow_horizontal = Control.GROW_DIRECTION_BOTH
			g.grow_vertical = Control.GROW_DIRECTION_BOTH
			b.add_child(g)
			b.pressed.connect(func(): _start_capture(a, pad, slot, r[1], redraw))
			h.add_child(b)

func _clear_focused():
	var f: = _focus()
	if f == null or not f.has_meta("bind"):
		return
	var m: Array = f.get_meta("bind")
	C.unbind(m[0], m[1], m[2])
	A.play("back_001", -6)
	_redraw_at(m[3], String(f.name))

func _scroll_pos() -> int:
	for sc in root.find_children("*", "ScrollContainer", true, false):
		return sc.scroll_vertical
	return 0

func _redraw_at(redraw: Callable, focus: String):
	var pos: = _scroll_pos()
	redraw.call()
	await get_tree().process_frame
	if not root:
		return
	var again = root.find_child(focus, true, false)
	if again:
		again.grab_focus()
	for sc in root.find_children("*", "ScrollContainer", true, false):
		sc.scroll_vertical = pos

func _start_capture(a: String, pad: bool, slot: int, label: String, redraw: Callable):
	if pad and not C.connected():
		C.toast(G.t("Kein Controller verbunden"))
		return
	A.play("select_001", -6)
	capture = {"a": a, "pad": pad, "slot": slot, "t": 7.0, "redraw": redraw, "focus": "bind_%s_%d" % [a, slot]}
	capture_box = ColorRect.new()
	capture_box.color = Color(0, 0, 0, 0.72)
	capture_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(capture_box)
	var center: = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	capture_box.add_child(center)
	var pc: = PanelContainer.new()
	pc.custom_minimum_size = Vector2(620, 0)
	center.add_child(pc)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	_title(v, label, 30)
	UI.divider(v)
	_label(v, "Drücke jetzt eine Taste am Controller." if pad else "Drücke jetzt eine Taste oder Maustaste.", 22, UI.TEXT, true)
	_label(v, "Start oder Esc bricht ab." if pad else "Esc bricht ab, Entf entfernt die Belegung.", 16, UI.DIM, true)

func _end_capture():
	if capture.is_empty():
		return
	var redraw: Callable = capture.redraw
	var focus: String = capture.focus
	capture = {}
	capture_box = null
	_nav_dir = _pad_dir()
	_nav_t = 0.4
	_redraw_at(redraw, focus)

func _capture_input(e: InputEvent):
	if e is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	var a: String = capture.a
	var pad: bool = capture.pad
	var slot: int = capture.slot
	var code: = ""
	if e is InputEventKey:
		if not e.pressed or e.echo:
			return
		if e.physical_keycode == KEY_ESCAPE:
			_end_capture()
			return
		if pad:
			return
		if e.physical_keycode == KEY_DELETE:
			C.unbind(a, pad, slot)
			_end_capture()
			return
		if e.physical_keycode in [KEY_F4, KEY_F7, KEY_F9]:
			return
		code = C.code_of(e)
	elif e is InputEventMouseButton:
		if not e.pressed or pad:
			return
		code = C.code_of(e)
	elif e is InputEventJoypadButton:
		if not e.pressed:
			return
		if e.button_index == JOY_BUTTON_START or e.button_index == JOY_BUTTON_GUIDE:
			_end_capture()
			return
		if not pad:
			return
		code = C.code_of(e)
	elif e is InputEventJoypadMotion:
		# Trigger immer; Stickrichtungen nur für den Zielwechsel (rechter Stick)
		if not pad or absf(e.axis_value) < 0.65:
			return
		var stick: bool = e.axis in [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y] and a in ["next_target", "prev_target"]
		if not (e.axis >= JOY_AXIS_TRIGGER_LEFT or stick):
			return
		code = C.code_of(e)
	if code == "":
		return
	var moved: = C.rebind(a, pad, slot, code)
	if not moved.is_empty():
		C.toast(G.t("Getauscht mit: %s") % ", ".join(moved.map(func(n): return G.t(n))), 3.0)
	A.play("confirmation_001", -4)
	_end_capture()
