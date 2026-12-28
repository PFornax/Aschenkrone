extends Control
# Zeigt beide Sticks live samt Totzone, damit man sie einstellen kann.

func _ready():
	custom_minimum_size = Vector2(0, 120)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_d):
	queue_redraw()

func _draw():
	var p: = C.pad_cfg()
	for i in 2:
		var left: = i == 0
		var moving: = left != bool(p.swap_sticks)
		var mid: = Vector2(size.x * (0.3 if left else 0.7), 50)
		var dead: float = p.dead_l if moving else p.dead_r
		draw_circle(mid, 46, Color(0.06, 0.052, 0.04, 0.95))
		draw_circle(mid, 46 * dead, Color(0.62, 0.3, 0.16, 0.45))
		draw_arc(mid, 46, 0, TAU, 48, Color(UI.GOLD, 0.8), 1.5, true)
		var v: = Vector2.ZERO
		if C.connected():
			v = Vector2(Input.get_joy_axis(C.pad_id, i * 2), Input.get_joy_axis(C.pad_id, i * 2 + 1)).limit_length(1.0)
		draw_circle(mid + v * 46, 6, UI.GOLD_HI if v.length() > dead else UI.DIM)
		var text: = G.t("Linker Stick" if left else "Rechter Stick") + " (" + G.t("Bewegen" if moving else "Kamera") + ")"
		draw_string(UI.BODY_FONT, Vector2(mid.x - 150, 114), text, HORIZONTAL_ALIGNMENT_CENTER, 300, 15, UI.DIM)
