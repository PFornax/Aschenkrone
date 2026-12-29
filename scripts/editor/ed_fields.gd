extends RefCounted
const Lang = preload("res://scripts/editor/ed_lang.gd")
# Kleine Bausteine für Formulare.

const T = preload("res://scripts/editor/ed_theme.gd")


static func label(text: String, dim := false) -> Label:
	var l := Label.new()
	l.text = text
	if dim:
		l.add_theme_color_override("font_color", T.DIM)
	return l


static func hint(parent: Node, text: String) -> Label:
	var l := label(text, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 12)
	parent.add_child(l)
	return l


# Aufklappbarer Abschnitt; merkt sich den Zustand im Dictionary "open"
static func section(parent: Node, title: String, open: Dictionary) -> VBoxContainer:
	title = Lang.t(title)
	var head := Button.new()
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.focus_mode = Control.FOCUS_NONE
	head.add_theme_font_override("font", T.font(650))
	parent.add_child(head)
	var body := VBoxContainer.new()
	parent.add_child(body)
	body.visible = open.get(title, true)
	head.text = ("▾  " if body.visible else "▸  ") + title
	head.pressed.connect(func():
		body.visible = not body.visible
		open[title] = body.visible
		head.text = ("▾  " if body.visible else "▸  ") + title)
	return body


static func row(parent: Node, name: String, control: Control, width := 96) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := label(name, true)
	l.custom_minimum_size.x = width
	l.clip_text = true
	l.tooltip_text = name
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(control)
	parent.add_child(h)
	return h


static func spin(value: float, lo: float, hi: float, step: float, cb: Callable, suffix := "") -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.allow_greater = true
	s.value = value
	s.suffix = suffix
	s.select_all_on_focus = true
	s.get_line_edit().custom_minimum_size.x = 40
	s.value_changed.connect(func(v): cb.call(v))
	return s


static func vec(parent: Node, name: String, v: Vector3, lo: float, hi: float, step: float, cb: Callable, width := 96) -> Array:
	var h := HBoxContainer.new()
	var spins: Array = []
	var current := [v]
	for i in 3:
		var s := spin(v[i], lo, hi, step, func(x):
			var n: Vector3 = current[0]
			n[i] = x
			current[0] = n
			cb.call(n))
		s.tooltip_text = ["X", "Y", "Z"][i]
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.get_line_edit().add_theme_color_override("font_color", [Color("ff7a80"), Color("a9e05a"), Color("6ea8ff")][i])
		h.add_child(s)
		spins.append(s)
	row(parent, name, h, width)
	return spins


# Text wird beim Verlassen oder mit Enter übernommen
static func text(value: String, placeholder: String, cb: Callable) -> LineEdit:
	var e := LineEdit.new()
	e.text = value
	e.placeholder_text = placeholder
	var last := [value]
	var apply := func():
		if e.text != last[0]:
			last[0] = e.text
			cb.call(e.text)
	e.text_submitted.connect(func(_t):
		apply.call()
		e.release_focus())
	e.focus_exited.connect(apply)
	return e


static func multiline(value: String, cb: Callable, lines := 5) -> TextEdit:
	var e := TextEdit.new()
	e.text = value
	e.custom_minimum_size.y = lines * 20
	e.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	var last := [value]
	e.focus_exited.connect(func():
		if e.text != last[0]:
			last[0] = e.text
			cb.call(e.text))
	return e


# items: [[Wert, Anzeige], ...]
static func option(items: Array, value, cb: Callable) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.fit_to_longest_item = false
	o.clip_text = true
	var sel := -1
	for i in items.size():
		o.add_item(String(items[i][1]))
		if str(items[i][0]) == str(value):
			sel = i
	if sel < 0 and str(value) != "":
		o.add_item(str(value))
		items = items + [[value, str(value)]]
		sel = o.item_count - 1
	o.select(sel)
	o.item_selected.connect(func(i): cb.call(items[i][0]))
	return o


static func check(value: bool, cb: Callable, text_ := "") -> CheckBox:
	var c := CheckBox.new()
	c.button_pressed = value
	c.text = text_
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(v): cb.call(v))
	return c


static func color(value: Color, cb: Callable, alpha := false) -> ColorPickerButton:
	var c := ColorPickerButton.new()
	c.color = value
	c.edit_alpha = alpha
	c.focus_mode = Control.FOCUS_NONE
	c.custom_minimum_size.y = 24
	c.color_changed.connect(func(v): cb.call(v))
	return c


static func button(text_: String, cb: Callable, tooltip := "") -> Button:
	var b := Button.new()
	b.text = text_
	b.tooltip_text = tooltip
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): cb.call())
	return b
