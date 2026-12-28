class_name Glyph
extends Control
# Gezeichnete Tastensymbole: Controller-Tasten je nach Art, Tastenkappen und Maus.

var code: = "":
	set(v):
		code = v
		update_minimum_size()
		queue_redraw()
var h: = 26.0

static func make(c: String, height: = 26.0) -> Glyph:
	var g: = Glyph.new()
	g.h = height
	g.code = c
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return g

func _ready():
	C.device_changed.connect(queue_redraw)
	C.pad_changed.connect(queue_redraw)

func _get_minimum_size() -> Vector2:
	return Vector2(width(code, h), h)

func _draw():
	draw(self, Vector2(0, size.y / 2.0), code, h)

const INK: = Color(0.93, 0.90, 0.82)
const BODY: = Color(0.09, 0.08, 0.065, 0.96)
const RIM: = Color(0.70, 0.60, 0.40)

static func _round(c: CanvasItem, r: Rect2, radius: float, a: float, fill: = BODY):
	var s: = StyleBoxFlat.new()
	s.bg_color = Color(fill, fill.a * a)
	s.border_color = Color(RIM, a)
	s.set_border_width_all(2)
	s.set_corner_radius_all(int(radius))
	s.anti_aliasing = true
	c.draw_style_box(s, r)

static func _label_in(c: CanvasItem, r: Rect2, text: String, sz: int, col: Color, font: Font = null):
	if font == null:
		font = UI.BODY_FONT
	var asc: = font.get_ascent(sz)
	var desc: = font.get_descent(sz)
	c.draw_string(font, Vector2(r.position.x, r.position.y + r.size.y / 2.0 + (asc - desc) / 2.0), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, sz, col)

static func width(c: String, height: float) -> float:
	if c == "":
		return height
	var kind: = c.substr(0, 1)
	if kind == "k":
		var t: = C.key_label(c.substr(2))
		return maxf(height, UI.BODY_FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(height * 0.62)).x + height * 0.55)
	if kind == "m":
		return height * (0.85 if c.substr(2).to_int() <= 5 else 1.25)
	if kind == "b":
		var i: = c.substr(2).to_int()
		if i in [9, 10]:
			return height * 1.5
		if i == 20 or i == 15:
			return height * 2.6
		if i > 15:
			return height * 2.2
		return height
	return height * (1.35 if c.substr(2).left(-1).to_int() >= 4 else 1.0)

# Zeichnet das Symbol ab pos (links, Mitte der Zeile) und liefert die Breite
static func draw(ci: CanvasItem, pos: Vector2, c: String, height: float, a: = 1.0) -> float:
	var w: = width(c, height)
	var r: = Rect2(pos.x, pos.y - height / 2.0, w, height)
	var mid: = r.get_center()
	var ink: = Color(INK, a)
	var fs: = int(height * 0.62)
	if c == "":
		_label_in(ci, r, "–", fs, Color(UI.DIM, a))
		return w
	var kind: = c.substr(0, 1)
	if kind == "k":
		_round(ci, r.grow(-1), 5, a)
		ci.draw_line(Vector2(r.position.x + 4, r.end.y - 4), Vector2(r.end.x - 4, r.end.y - 4), Color(RIM, 0.45 * a), 1.0)
		_label_in(ci, r.grow_individual(0, 1, 0, -1), C.key_label(c.substr(2)), fs, ink)
		return w
	if kind == "m":
		_mouse(ci, mid, height, c.substr(2).to_int(), a)
		return w
	var type: = C.glyph_type()
	if kind == "a":
		var ax: = c.substr(2).left(-1).to_int()
		if ax >= 4:
			# Trigger: oben stark gerundet
			var s: = StyleBoxFlat.new()
			s.bg_color = Color(BODY, BODY.a * a)
			s.border_color = Color(RIM, a)
			s.set_border_width_all(2)
			s.corner_radius_top_left = int(height * 0.5)
			s.corner_radius_top_right = int(height * 0.5)
			s.corner_radius_bottom_left = 3
			s.corner_radius_bottom_right = 3
			ci.draw_style_box(s, r.grow(-1))
			_label_in(ci, r.grow_individual(0, -2, 0, 2), C.code_label(c), int(height * 0.54), ink)
		else:
			var plus: = c.ends_with("+")
			var d: = Vector2(1 if plus else -1, 0) if ax % 2 == 0 else Vector2(0, 1 if plus else -1)
			ci.draw_circle(mid, height * 0.48, Color(BODY, BODY.a * a))
			ci.draw_arc(mid, height * 0.47, 0, TAU, 32, Color(RIM, a), 2.0, true)
			_label_in(ci, r, "L" if ax < 2 else "R", int(height * 0.48), ink)
			var tip: = mid + d * height * 0.47
			var n: = Vector2(-d.y, d.x) * height * 0.13
			ci.draw_colored_polygon(PackedVector2Array([tip + d * height * 0.12, tip - d * height * 0.07 + n, tip - d * height * 0.07 - n]), Color(UI.GOLD_HI, a))
		return w
	var i: = c.substr(2).to_int()
	if i < 4:
		ci.draw_circle(mid, height * 0.49, Color(BODY, BODY.a * a))
		ci.draw_arc(mid, height * 0.47, 0, TAU, 32, Color(RIM, 0.8 * a), 1.5, true)
		if type == "ps":
			_ps_symbol(ci, mid, height * 0.23, i, a)
		else:
			var col: = ink
			if type == "xbox":
				col = Color([Color(0.55, 0.82, 0.35), Color(0.92, 0.38, 0.32), Color(0.38, 0.65, 0.95), Color(0.95, 0.78, 0.28)][i], a)
			_label_in(ci, r, C.button_label(i), int(height * 0.68), col, UI.TITLE_FONT)
	elif i in [9, 10]:
		_round(ci, r.grow_individual(-1, -height * 0.1, -1, -height * 0.1), height * 0.22, a)
		_label_in(ci, r, C.button_label(i), int(height * 0.54), ink)
	elif i in [7, 8]:
		ci.draw_circle(mid, height * 0.49, Color(BODY, BODY.a * a))
		ci.draw_arc(mid, height * 0.47, 0, TAU, 32, Color(RIM, a), 2.0, true)
		ci.draw_arc(mid, height * 0.31, 0, TAU, 24, Color(RIM, 0.5 * a), 1.0, true)
		_label_in(ci, r, "L3" if i == 7 else "R3", int(height * 0.44), ink)
	elif i >= 11 and i <= 14:
		_dpad(ci, mid, height, i, a)
	elif i == 4 or i == 6:
		ci.draw_circle(mid, height * 0.45, Color(BODY, BODY.a * a))
		ci.draw_arc(mid, height * 0.44, 0, TAU, 32, Color(RIM, a), 1.5, true)
		var u: = height * 0.2
		if type == "nintendo":
			ci.draw_line(mid - Vector2(u, 0), mid + Vector2(u, 0), ink, 2.0)
			if i == 6:
				ci.draw_line(mid - Vector2(0, u), mid + Vector2(0, u), ink, 2.0)
		elif i == 6:
			for k in [-1, 0, 1]:
				ci.draw_line(mid + Vector2(-u, k * u * 0.75), mid + Vector2(u, k * u * 0.75), ink, 1.5)
		else:
			ci.draw_rect(Rect2(mid - Vector2(u, u * 0.8), Vector2(u * 1.3, u * 1.1)), ink, false, 1.5)
			ci.draw_rect(Rect2(mid - Vector2(u * 0.3, u * 0.3), Vector2(u * 1.3, u * 1.1)), ink, false, 1.5)
	else:
		_round(ci, r.grow_individual(-1, -height * 0.08, -1, -height * 0.08), height * 0.3, a)
		_label_in(ci, r, C.button_label(i), int(height * 0.52), ink)
	return w

static func _ps_symbol(ci: CanvasItem, m: Vector2, u: float, i: int, a: float):
	var cols: = [Color(0.55, 0.70, 0.98), Color(0.98, 0.45, 0.42), Color(0.93, 0.60, 0.82), Color(0.45, 0.85, 0.66)]
	var col: = Color(cols[i], a)
	var lw: = maxf(1.6, u * 0.34)
	match i:
		0:
			ci.draw_line(m + Vector2(-u, -u), m + Vector2(u, u), col, lw, true)
			ci.draw_line(m + Vector2(-u, u), m + Vector2(u, -u), col, lw, true)
		1:
			ci.draw_arc(m, u * 1.18, 0, TAU, 28, col, lw, true)
		2:
			ci.draw_rect(Rect2(m - Vector2(u, u), Vector2(u, u) * 2.0), col, false, lw)
		3:
			var p: = PackedVector2Array([m + Vector2(0, -u * 1.3), m + Vector2(u * 1.2, u * 0.8), m + Vector2(-u * 1.2, u * 0.8), m + Vector2(0, -u * 1.3)])
			ci.draw_polyline(p, col, lw, true)

static func _dpad(ci: CanvasItem, m: Vector2, height: float, i: int, a: float):
	var t: = height * 0.17
	var l: = height * 0.47
	var pts: = PackedVector2Array([m + Vector2(-t, -l), m + Vector2(t, -l), m + Vector2(t, -t), m + Vector2(l, -t), m + Vector2(l, t), m + Vector2(t, t),
		m + Vector2(t, l), m + Vector2(-t, l), m + Vector2(-t, t), m + Vector2(-l, t), m + Vector2(-l, -t), m + Vector2(-t, -t)])
	ci.draw_colored_polygon(pts, Color(BODY, BODY.a * a))
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(RIM, a), 1.5, true)
	var d: Vector2 = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][i - 11]
	var arm: = Rect2(m + d * (t + (l - t) / 2.0) - Vector2(t, t), Vector2(t, t) * 2.0).grow(-1.0)
	ci.draw_rect(arm, Color(UI.GOLD_HI, a))

static func _mouse(ci: CanvasItem, m: Vector2, height: float, button: int, a: float):
	var w: = height * 0.66
	var r: = Rect2(m.x - w / 2.0, m.y - height * 0.48, w, height * 0.96)
	_round(ci, r, w * 0.5, a)
	var lit: = Color(UI.GOLD_HI, a)
	var split: = r.position.y + r.size.y * 0.42
	if button == 1:
		ci.draw_rect(Rect2(r.position.x + 3, r.position.y + 4, w / 2.0 - 4, split - r.position.y - 5), lit)
	elif button == 2:
		ci.draw_rect(Rect2(m.x + 1, r.position.y + 4, w / 2.0 - 4, split - r.position.y - 5), lit)
	ci.draw_line(Vector2(r.position.x + 2, split), Vector2(r.end.x - 2, split), Color(RIM, a), 1.0)
	ci.draw_line(Vector2(m.x, r.position.y + 2), Vector2(m.x, split), Color(RIM, a), 1.0)
	var wheel: = Rect2(m.x - 2.5, r.position.y + r.size.y * 0.13, 5, r.size.y * 0.22)
	ci.draw_rect(wheel, lit if button in [3, 4, 5] else Color(RIM, a))
	if button in [4, 5]:
		var d: = -1.0 if button == 4 else 1.0
		var tip: = Vector2(m.x, m.y + height * 0.14 + d * height * 0.16)
		ci.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-4, -d * 5), tip + Vector2(4, -d * 5)]), lit)
	if button > 5:
		# Daumentasten sitzen links
		ci.draw_rect(Rect2(r.position.x - 3, split + (0 if button == 8 else height * 0.22), 5, height * 0.18), lit)
