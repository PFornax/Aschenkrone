extends Control
# Zeichnung des erkannten Controllers mit der aktuellen Belegung an jeder Taste.

const W: = 1000.0
const H: = 430.0

func _ready():
	custom_minimum_size = Vector2(0, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	C.pad_changed.connect(queue_redraw)

# Bezeichnungen aller Aktionen auf dieser Taste
func _what(code: String) -> String:
	var out: = []
	for r in C.ACTIONS:
		if C.binds(r[0], true).has(code):
			var n: String = r[1]
			if r[0] == "sprint" and C.binds("evade", true).has(code):
				n = "Sprinten (halten)"
			elif r[0] == "evade" and C.binds("sprint", true).has(code):
				n = "Rolle (tippen)"
			elif r[0] == "jump" and C.binds("interact", true).has(code):
				n = "Sprung"
			elif r[0] == "block":
				n = "Parieren / Blocken"
			elif r[0] == "interact":
				n = "Benutzen"
			out.append(G.t(n))
	if code == "b:6":
		out.append(G.t("Pause"))
	return " · ".join(out)

func _callout(code: String, at: Vector2, row_y: float, right: bool, o: Vector2, k: float):
	var label: = _what(code)
	var x: = 705.0 if right else 295.0
	var p: = o + at * k
	var elbow: = o + Vector2(x - (40 if right else -40), row_y) * k
	var end: = o + Vector2(x - (8 if right else -8), row_y) * k
	var line: = Color(UI.GOLD, 0.55 if label != "" else 0.2)
	draw_polyline(PackedVector2Array([p, elbow, end]), line, 1.0, true)
	draw_circle(p, 2.5, line)
	var gh: = 26.0 * k
	var gw: = Glyph.width(code, gh)
	var gx: = o.x + x * k - (0.0 if right else gw)
	Glyph.draw(self, Vector2(gx, o.y + row_y * k), code, gh)
	var fs: = int(18 * k)
	var tx: = gx + gw + 8.0 * k if right else gx - 8.0 * k - 300.0 * k
	draw_string(UI.BODY_FONT, Vector2(tx, o.y + row_y * k + fs * 0.34), label if label != "" else "–",
		HORIZONTAL_ALIGNMENT_LEFT if right else HORIZONTAL_ALIGNMENT_RIGHT, 300.0 * k, fs, UI.TEXT if label != "" else UI.DIM)

func _draw():
	var k: = minf(size.x / W, size.y / H)
	var o: = Vector2((size.x - W * k) / 2.0, (size.y - H * k) / 2.0)
	var type: = C.glyph_type()
	var ps: = type == "ps"
	# Umriss: zwei Griffe und ein Mittelteil
	var half: = [Vector2(500, 112), Vector2(560, 112), Vector2(588, 96), Vector2(645, 100), Vector2(680, 135), Vector2(708, 225), Vector2(722, 320), Vector2(702, 362), Vector2(668, 366), Vector2(634, 334), Vector2(590, 272), Vector2(550, 262), Vector2(500, 262)]
	var pts: = PackedVector2Array()
	for p in half:
		pts.append(o + p * k)
	for i in range(half.size() - 2, 0, -1):
		pts.append(o + Vector2(W - half[i].x, half[i].y) * k)
	draw_colored_polygon(pts, Color(0.12, 0.105, 0.085, 0.95))
	pts.append(pts[0])
	draw_polyline(pts, Color(UI.GOLD, 0.9), 2.0, true)
	# Schultertasten und Trigger
	for side in [-1, 1]:
		var cx: float = 500.0 + side * 112.0
		for q in [[72.0, 16.0, 62.0], [88.0, 14.0, 90.0]]:
			var r: = Rect2(o + Vector2(cx - q[2] / 2.0, q[0]) * k, Vector2(q[2], q[1]) * k)
			draw_rect(r, Color(0.16, 0.14, 0.11))
			draw_rect(r, Color(UI.GOLD, 0.7), false, 1.0)
	# Sticks: PlayStation unten symmetrisch, sonst versetzt
	var ls: = Vector2(438, 222) if ps else Vector2(392, 165)
	var dp: = Vector2(382, 165) if ps else Vector2(440, 222)
	var rs: = Vector2(562, 222)
	var face: = Vector2(618, 165)
	for s in [ls, rs]:
		draw_circle(o + s * k, 28 * k, Color(0.05, 0.045, 0.035))
		draw_arc(o + s * k, 28 * k, 0, TAU, 32, Color(UI.GOLD, 0.8), 1.5, true)
		draw_circle(o + s * k, 17 * k, Color(0.2, 0.175, 0.14))
	for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var r: = Rect2(o + (dp + d * 16 - Vector2(8, 8)) * k, Vector2(16, 16) * k)
		draw_rect(r, Color(0.22, 0.19, 0.15))
	draw_rect(Rect2(o + (dp - Vector2(8, 8)) * k, Vector2(16, 16) * k), Color(0.22, 0.19, 0.15))
	var fp: = {0: face + Vector2(0, 27), 1: face + Vector2(27, 0), 2: face + Vector2(-27, 0), 3: face + Vector2(0, -27)}
	for i in fp:
		var gh: = 27.0 * k
		Glyph.draw(self, o + fp[i] * k - Vector2(gh / 2.0, 0), "b:%d" % i, gh)
	var view: = Vector2(440, 142) if ps else Vector2(470, 165)
	var menu: = Vector2(560, 142) if ps else Vector2(530, 165)
	for p in [view, menu]:
		draw_circle(o + p * k, 8 * k, Color(0.25, 0.215, 0.16))
	if ps:
		var tp: = Rect2(o + Vector2(460, 128) * k, Vector2(80, 46) * k)
		draw_rect(tp, Color(0.17, 0.15, 0.12))
		draw_rect(tp, Color(UI.GOLD, 0.6), false, 1.0)
	# Links
	_callout("a:4+", Vector2(388, 78), 24, false, o, k)
	_callout("b:9", Vector2(346, 94), 62, false, o, k)
	_callout("b:4", view, 102, false, o, k)
	_callout("b:11", dp + Vector2(0, -20), 150, false, o, k)
	_callout("b:13", dp + Vector2(-20, 0), 188, false, o, k)
	_callout("b:14", dp + Vector2(16, 0), 226, false, o, k)
	_callout("b:12", dp + Vector2(0, 20), 264, false, o, k)
	_callout("b:7", ls, 320, false, o, k)
	# Rechts
	_callout("a:5+", Vector2(612, 78), 24, true, o, k)
	_callout("b:10", Vector2(654, 94), 62, true, o, k)
	_callout("b:6", menu, 102, true, o, k)
	_callout("b:3", fp[3], 142, true, o, k)
	_callout("b:1", fp[1], 184, true, o, k)
	_callout("b:0", fp[0], 226, true, o, k)
	_callout("b:2", fp[2], 268, true, o, k)
	_callout("b:8", rs, 320, true, o, k)
	if ps:
		_callout("b:20", Vector2(500, 150), 380, true, o, k)
	elif _what("b:15") != "":
		_callout("b:15", Vector2(500, 190), 380, true, o, k)
	var move: = "R" if C.pad_cfg().swap_sticks else "L"
	var fs: = int(17 * k)
	var moves: = G.t("Linker Stick: Bewegen · Rechter Stick: Kamera und Zielwechsel") if move == "L" else G.t("Rechter Stick: Bewegen · Linker Stick: Kamera und Zielwechsel")
	draw_string(UI.ITALIC_FONT, o + Vector2(0, H - 12) * k, moves, HORIZONTAL_ALIGNMENT_CENTER, W * k, fs, UI.DIM)
