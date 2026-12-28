extends RefCounted
# Nüchternes, dichtes Aussehen mit der Schrift Inter, unabhängig vom Aussehen des Spiels.

const BG = Color("17181c")
const PANEL = Color("1f2127")
const PANEL_2 = Color("272a32")
const FIELD = Color("15161a")
const LINE = Color("353945")
const TEXT = Color("dfe2e8")
const DIM = Color("8b919e")
const ACCENT = Color("4c8dff")


static func box(bg: Color, border := Color.TRANSPARENT, radius := 4, mx := 8, my := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border.a > 0:
		s.set_border_width_all(1)
		s.border_color = border
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	return s


static func font(weight := 400) -> Font:
	var f := FontVariation.new()
	f.base_font = LevelContent.load_font("res://assets/fonts/editor/Inter.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
	return f


static func make() -> Theme:
	var t := Theme.new()
	t.default_font = font(420)
	t.default_font_size = 13
	for type in ["Button", "OptionButton", "MenuButton", "CheckBox", "CheckButton", "ColorPickerButton"]:
		t.set_stylebox("normal", type, box(PANEL_2, LINE))
		t.set_stylebox("hover", type, box(Color("333844"), Color("4a5060")))
		t.set_stylebox("pressed", type, box(Color("2d4f87"), ACCENT))
		t.set_stylebox("hover_pressed", type, box(Color("34599a"), ACCENT))
		t.set_stylebox("disabled", type, box(PANEL, LINE))
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, Color.WHITE)
	for type in ["CheckBox", "CheckButton"]:
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			t.set_stylebox(st, type, box(Color.TRANSPARENT, Color.TRANSPARENT, 4, 4, 2))
	t.set_stylebox("normal", "LineEdit", box(FIELD, LINE))
	t.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, ACCENT))
	t.set_stylebox("normal", "TextEdit", box(FIELD, LINE))
	t.set_stylebox("focus", "TextEdit", box(Color.TRANSPARENT, ACCENT))
	t.set_stylebox("panel", "PanelContainer", box(PANEL, LINE, 0, 6, 6))
	t.set_stylebox("panel", "Panel", box(PANEL))
	t.set_stylebox("panel", "PopupMenu", box(PANEL_2, LINE, 6, 6, 6))
	t.set_stylebox("panel", "PopupPanel", box(PANEL_2, LINE, 6, 8, 8))
	t.set_stylebox("hover", "PopupMenu", box(Color("2d4f87")))
	t.set_constant("v_separation", "PopupMenu", 6)
	t.set_stylebox("panel", "AcceptDialog", box(PANEL, LINE, 0, 10, 10))
	t.set_stylebox("normal", "MenuBar", box(Color.TRANSPARENT, Color.TRANSPARENT, 4, 10, 4))
	t.set_stylebox("hover", "MenuBar", box(Color("333844"), Color.TRANSPARENT, 4, 10, 4))
	t.set_stylebox("pressed", "MenuBar", box(Color("2d4f87"), Color.TRANSPARENT, 4, 10, 4))
	t.set_stylebox("panel", "Tree", box(FIELD, LINE))
	t.set_stylebox("panel", "ItemList", box(FIELD, LINE))
	t.set_stylebox("focus", "Tree", StyleBoxEmpty.new())
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_stylebox("selected", "Tree", box(Color("2d4f87")))
	t.set_stylebox("selected_focus", "Tree", box(Color("2d4f87")))
	t.set_stylebox("selected", "ItemList", box(Color("2d4f87")))
	t.set_stylebox("selected_focus", "ItemList", box(Color("2d4f87")))
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "Tree", TEXT)
	t.set_constant("separation", "VBoxContainer", 4)
	t.set_constant("separation", "HBoxContainer", 4)
	t.set_constant("separation", "VSplitContainer", 6)
	t.set_constant("separation", "HSplitContainer", 6)
	return t
