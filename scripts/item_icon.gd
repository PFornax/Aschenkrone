extends Control
# Gezeichnetes Symbol für Gegenstände ohne 3D-Modell.

var kind: = "stone"
var col: = Color.WHITE

func _draw():
	var c = size / 2.0
	var r = min(size.x, size.y) * 0.4
	var P = func(a: Array) -> PackedVector2Array:
		var out = PackedVector2Array()
		for p in a:
			out.append(c + Vector2(p[0], p[1]) * r)
		return out
	var dark = col.darkened(0.45)
	var light = col.lightened(0.4)
	draw_circle(c, r * 1.15, Color(col.r, col.g, col.b, 0.1))
	match kind:
		"leaf", "root":
			draw_colored_polygon(P.call([[0, -1], [0.6, -0.3], [0.35, 0.5], [0, 0.75], [-0.35, 0.5], [-0.6, -0.3]]), col)
			draw_polyline(P.call([[0, -0.8], [0, 1.0]]), dark, 3.0)
		"drop":
			draw_circle(c + Vector2(0, r * 0.25), r * 0.6, col)
			draw_colored_polygon(P.call([[0, -1], [0.55, 0.05], [-0.55, 0.05]]), col)
			draw_circle(c + Vector2(-r * 0.2, r * 0.15), r * 0.14, light)
		"jar":
			draw_circle(c + Vector2(0, r * 0.25), r * 0.7, col)
			draw_rect(Rect2(c + Vector2(-r * 0.28, -r * 0.85), Vector2(r * 0.56, r * 0.55)), dark)
			draw_circle(c + Vector2(-r * 0.25, r * 0.05), r * 0.14, light)
		"bag":
			draw_colored_polygon(P.call([[-0.3, -0.5], [0.3, -0.5], [0.8, 0.6], [0.5, 0.9], [-0.5, 0.9], [-0.8, 0.6]]), col)
			draw_colored_polygon(P.call([[-0.45, -0.95], [0.45, -0.95], [0.25, -0.5], [-0.25, -0.5]]), dark)
		"stone":
			draw_colored_polygon(P.call([[0, -0.9], [0.8, -0.2], [0.55, 0.8], [-0.55, 0.8], [-0.8, -0.2]]), col)
			draw_colored_polygon(P.call([[0, -0.9], [0.2, 0.0], [-0.8, -0.2]]), light)
		"ring":
			draw_arc(c + Vector2(0, r * 0.15), r * 0.65, 0, TAU, 40, col, r * 0.22)
			draw_circle(c + Vector2(0, -r * 0.55), r * 0.22, light)
		"horse":
			draw_colored_polygon(P.call([[-0.8, 0.5], [-0.7, -0.1], [0.2, -0.15], [0.45, -0.85], [0.95, -0.55], [0.6, -0.3], [0.55, 0.5], [0.35, 0.5], [0.25, 0.15], [-0.45, 0.15], [-0.55, 0.5]]), col)
			draw_arc(c + Vector2(0, -r * 0.1), r * 0.95, 0.6, 2.54, 24, dark, 4.0)
		"bell":
			draw_colored_polygon(P.call([[-0.35, -0.7], [0.35, -0.7], [0.55, 0.35], [0.85, 0.65], [-0.85, 0.65], [-0.55, 0.35]]), col)
			draw_circle(c + Vector2(0, r * 0.8), r * 0.17, dark)
		"cord":
			draw_arc(c, r * 0.65, 0.3, TAU - 0.3, 32, col, 4.0)
			for k in 9:
				draw_circle(c + Vector2.from_angle(0.5 + k * 0.62) * r * 0.65, r * 0.1, light)
		"scroll":
			draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.75), Vector2(r * 1.2, r * 1.5)), col)
			for k in 5:
				draw_line(c + Vector2(-r * 0.4, -r * 0.5 + k * r * 0.25), c + Vector2(r * 0.4, -r * 0.5 + k * r * 0.25), dark, 2.0)
		"star":
			var pts = []
			for k in 16:
				var rr = 1.0 if k % 2 == 0 else 0.3
				pts.append([cos(k * TAU / 16) * rr, sin(k * TAU / 16) * rr])
			draw_colored_polygon(P.call(pts), col)
		"armor":
			draw_colored_polygon(P.call([[-0.85, -0.7], [-0.3, -0.9], [0, -0.65], [0.3, -0.9], [0.85, -0.7], [0.55, -0.2], [0.5, 0.85], [0, 1.0], [-0.5, 0.85], [-0.55, -0.2]]), col.darkened(0.2))
			draw_polyline(P.call([[0, -0.6], [0, 0.9]]), light, 2.0)
		"spell":
			for k in 3:
				draw_arc(c, r * (0.35 + k * 0.25), k * 2.1, k * 2.1 + 3.2, 24, light if k == 0 else col, 4.0)
		_:
			draw_colored_polygon(P.call([[-0.75, -0.8], [0.75, -0.8], [0.7, 0.2], [0, 1.0], [-0.7, 0.2]]), col.darkened(0.3))
			draw_polyline(P.call([[0, -0.75], [0, 0.85]]), light, 3.0)
