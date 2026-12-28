class_name UI
# Gemeinsames Aussehen der Oberfläche: Farben, Schriften, Theme und Zierat.

const GOLD: = Color(0.70, 0.59, 0.38)
const GOLD_HI: = Color(0.93, 0.83, 0.58)
const TITLE: = Color(0.91, 0.83, 0.64)
const TEXT: = Color(0.85, 0.82, 0.74)
const DIM: = Color(0.62, 0.58, 0.50)
const FRAME: = Color(0.46, 0.40, 0.29)

const BODY_FONT: = preload("res://assets/fonts/EBGaramond.ttf")
const ITALIC_FONT: = preload("res://assets/fonts/EBGaramond-Italic.ttf")
const TITLE_FONT: = preload("res://assets/fonts/CormorantSC-SemiBold.ttf")
const PANEL_TEX: = preload("res://assets/ui/panel.png")
const PANEL_SOFT_TEX: = preload("res://assets/ui/panel_soft.png")
const GLOW_TEX: = preload("res://assets/ui/glow.png")
const GLOW_SOFT_TEX: = preload("res://assets/ui/glow_soft.png")
const ROW_TEX: = preload("res://assets/ui/row.png")
const SLOT_TEX: = preload("res://assets/ui/slot.png")
const SLOT_LIT_TEX: = preload("res://assets/ui/slot_lit.png")
const DIVIDER_TEX: = preload("res://assets/ui/divider.png")
const MEDAL_TEX: = preload("res://assets/ui/medal.png")
const EMBLEM_TEX: = preload("res://assets/ui/emblem.png")
const LOGO_TEX: = preload("res://assets/ui/logo.png")

static func box(tex: Texture2D, mx: float, my: float, cx: = 14.0, cy: = 4.0) -> StyleBoxTexture:
	var s: = StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = mx
	s.texture_margin_right = mx
	s.texture_margin_top = my
	s.texture_margin_bottom = my
	s.content_margin_left = cx
	s.content_margin_right = cx
	s.content_margin_top = cy
	s.content_margin_bottom = cy
	return s

static func panel(cx: = 30.0, cy: = 24.0, soft: = false) -> StyleBoxTexture:
	return box(PANEL_SOFT_TEX if soft else PANEL_TEX, 40, 16, cx, cy)

# Schlichte Zeilen, die erst beim Wählen aufleuchten.
static func theme() -> Theme:
	var t: = Theme.new()
	t.default_font = BODY_FONT
	t.default_font_size = 20
	var normal: = box(ROW_TEX, 120, 4)
	var hover: = box(GLOW_SOFT_TEX, 130, 4)
	var focus: = box(GLOW_TEX, 130, 4)
	for st in ["normal", "disabled"]:
		t.set_stylebox(st, "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", focus)
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color(1.0, 0.94, 0.76))
	t.set_color("font_focus_color", "Button", Color(1.0, 0.94, 0.76))
	t.set_color("font_hover_pressed_color", "Button", Color(1.0, 0.94, 0.76))
	t.set_color("font_pressed_color", "Button", Color(1.0, 0.94, 0.76))
	t.set_color("font_disabled_color", "Button", Color(0.44, 0.42, 0.38))
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.6))
	t.set_constant("outline_size", "Button", 4)
	t.set_font_size("font_size", "Button", 21)
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.8))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_font_size("font_size", "Label", 19)
	t.set_stylebox("panel", "PanelContainer", panel())
	var sep: = StyleBoxTexture.new()
	sep.texture = DIVIDER_TEX
	sep.content_margin_top = 9
	sep.content_margin_bottom = 9
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 18)
	var groove: = StyleBoxFlat.new()
	groove.bg_color = Color(0, 0, 0, 0)
	t.set_stylebox("scroll", "VScrollBar", _bar(Color(0.3, 0.26, 0.18, 0.25)))
	t.set_stylebox("grabber", "VScrollBar", _bar(Color(0.7, 0.59, 0.38, 0.7)))
	t.set_stylebox("grabber_highlight", "VScrollBar", _bar(GOLD_HI))
	t.set_stylebox("grabber_pressed", "VScrollBar", _bar(GOLD_HI))
	return t

static func _bar(c: Color) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = c
	s.content_margin_left = 2
	s.content_margin_right = 2
	return s

static func heading(l: Label, size: int, col: = TITLE):
	l.add_theme_font_override("font", TITLE_FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)

static func divider(parent: Node, height: = 18.0) -> TextureRect:
	var r: = TextureRect.new()
	r.texture = DIVIDER_TEX
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = Vector2(0, height)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r

static func diamond(c: CanvasItem, at: Vector2, r: float, col: Color):
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), col)

# Waagrechte Goldlinie, die zu beiden Enden ausläuft.
static func fade_line(c: CanvasItem, from: Vector2, w: float, col: Color, width: = 1.0):
	var clear: = Color(col.r, col.g, col.b, 0.0)
	var pts: = PackedVector2Array([from, from + Vector2(w * 0.3, 0), from + Vector2(w * 0.7, 0), from + Vector2(w, 0)])
	c.draw_polyline_colors(pts, PackedColorArray([clear, col, col, clear]), width)

# Dunkler Streifen mit weichen Enden und Zierlinien (Meldungen, Aufforderungen).
static func band(c: CanvasItem, r: Rect2, alpha: = 1.0):
	var w: = r.size.x
	var dark: = Color(0.04, 0.035, 0.028, 0.86 * alpha)
	var clear: = Color(dark.r, dark.g, dark.b, 0.0)
	var xs: = [0.0, 0.22, 0.78, 1.0]
	var cols: = [clear, dark, dark, clear]
	for i in 3:
		var a: float = r.position.x + w * xs[i]
		var b: float = r.position.x + w * xs[i + 1]
		c.draw_polygon(PackedVector2Array([Vector2(a, r.position.y), Vector2(b, r.position.y), Vector2(b, r.end.y), Vector2(a, r.end.y)]),
			PackedColorArray([cols[i], cols[i + 1], cols[i + 1], cols[i]]))
	fade_line(c, r.position, w, Color(GOLD.r, GOLD.g, GOLD.b, 0.85 * alpha))
	fade_line(c, Vector2(r.position.x, r.end.y), w, Color(GOLD.r, GOLD.g, GOLD.b, 0.85 * alpha))
