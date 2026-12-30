class_name UIIcons
# Kleine Wertzeichen fuer die Spielerwerte in HUD und Menues.
# Alles wird als Vektor gezeichnet: scharf in jeder Groesse, keine Bilddateien noetig.

const GOLD: = Color(0.93, 0.83, 0.58)
const HP: = Color(0.86, 0.24, 0.18)
const MP: = Color(0.40, 0.60, 0.95)
const STAM: = Color(0.50, 0.78, 0.44)
const MAGIC: = Color(0.76, 0.62, 0.98)
const EMBER: = Color(0.98, 0.56, 0.18)

static func tint(kind: String) -> Color:
	match kind:
		"hp", "vig":
			return HP
		"mp", "mind":
			return MP
		"stamina", "end":
			return STAM
		"magic", "int":
			return MAGIC
		"ember":
			return EMBER
	return GOLD

static func _pts(at: Vector2, r: float, arr: Array) -> PackedVector2Array:
	var out: = PackedVector2Array()
	for q in arr:
		out.append(at + Vector2(q[0], q[1]) * r)
	return out

static func _drop(ci: CanvasItem, at: Vector2, r: float, col: Color):
	ci.draw_circle(at + Vector2(0, 0.26) * r, 0.54 * r, col)
	ci.draw_colored_polygon(_pts(at, r, [[-0.48, 0.08], [0.48, 0.08], [0, -0.90]]), col)
	ci.draw_circle(at + Vector2(-0.20, 0.10) * r, 0.14 * r, col.lightened(0.5))

# Zeichnet das Zeichen fuer "kind" um "at" mit Kantenlaenge "s".
static func draw(ci: CanvasItem, kind: String, at: Vector2, s: float, col: = Color(0, 0, 0, 0)):
	if col.a <= 0.0:
		col = tint(kind)
	var r: = s * 0.5
	var w: = maxf(1.3, s * 0.1)
	match kind:
		"hp", "vig":
			ci.draw_circle(at + Vector2(-0.33, -0.18) * r, 0.42 * r, col)
			ci.draw_circle(at + Vector2(0.33, -0.18) * r, 0.42 * r, col)
			ci.draw_colored_polygon(_pts(at, r, [[-0.70, -0.04], [0.70, -0.04], [0, 0.84]]), col)
			ci.draw_circle(at + Vector2(-0.36, -0.26) * r, 0.13 * r, col.lightened(0.5))
		"mp", "mind":
			_drop(ci, at, r, col)
		"stamina", "end":
			ci.draw_colored_polygon(_pts(at, r, [[0.18, -0.92], [-0.50, 0.10], [-0.06, 0.10], [-0.20, 0.92], [0.50, -0.10], [0.06, -0.10]]), col)
		"magic", "int":
			var pts: = PackedVector2Array()
			for i in 8:
				var rr: float = 0.92 if i % 2 == 0 else 0.30
				pts.append(at + Vector2.from_angle(-PI / 2.0 + i * PI / 4.0) * rr * r)
			ci.draw_colored_polygon(pts, col)
			ci.draw_circle(at, 0.15 * r, col.darkened(0.4))
		"attack", "str":
			ci.draw_colored_polygon(_pts(at, r, [[0, -0.92], [-0.17, -0.60], [-0.17, 0.24], [0.17, 0.24], [0.17, -0.60]]), col)
			ci.draw_rect(Rect2(at + Vector2(-0.54, 0.22) * r, Vector2(1.08, 0.18) * r), col)
			ci.draw_rect(Rect2(at + Vector2(-0.10, 0.40) * r, Vector2(0.20, 0.34) * r), col)
			ci.draw_circle(at + Vector2(0, 0.84) * r, 0.16 * r, col)
		"dex":
			ci.draw_line(at + Vector2(-0.34, 0.34) * r, at + Vector2(0.46, -0.46) * r, col, w * 2.0, true)
			ci.draw_line(at + Vector2(-0.52, 0.08) * r, at + Vector2(-0.08, 0.52) * r, col, w * 1.7, true)
			ci.draw_line(at + Vector2(-0.66, 0.66) * r, at + Vector2(-0.38, 0.38) * r, col, w * 2.2, true)
			ci.draw_colored_polygon(_pts(at, r, [[0.60, -0.32], [0.92, -0.92], [0.32, -0.60]]), col)
		"level":
			ci.draw_colored_polygon(_pts(at, r, [[-0.80, 0.52], [0.80, 0.52], [0.92, -0.34], [0.46, 0.12], [0, -0.76], [-0.46, 0.12], [-0.92, -0.34]]), col)
			ci.draw_rect(Rect2(at + Vector2(-0.80, 0.62) * r, Vector2(1.60, 0.16) * r), col)
		"runes":
			ci.draw_arc(at, 0.80 * r, 0, TAU, 32, col, w, true)
			UI.diamond(ci, at, 0.42 * r, col.lightened(0.2))
			UI.diamond(ci, at, 0.15 * r, col.darkened(0.55))
		"weight":
			ci.draw_arc(at + Vector2(0, -0.26) * r, 0.36 * r, PI, TAU, 18, col, w * 1.4, true)
			ci.draw_colored_polygon(_pts(at, r, [[-0.62, -0.24], [0.62, -0.24], [0.48, 0.68], [-0.48, 0.68]]), col)
		"defense":
			ci.draw_colored_polygon(_pts(at, r, [[0, -0.88], [0.72, -0.62], [0.72, 0.04], [0.46, 0.54], [0, 0.88], [-0.46, 0.54], [-0.72, 0.04], [-0.72, -0.62]]), col)
			UI.diamond(ci, at + Vector2(0, -0.02) * r, 0.24 * r, col.darkened(0.45))
		"ember":
			_drop(ci, at, r, col)
			_drop(ci, at + Vector2(0, 0.12) * r, 0.55 * r, col.lightened(0.35))
		_:
			UI.diamond(ci, at, 0.5 * r, col)
