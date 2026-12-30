class_name UIIcon
extends Control
# Kleines Wertzeichen fuer Menuezeilen; zeichnet dasselbe Bild wie die Symbole im HUD.

var kind: = ""
var px: = 20.0
var col: = Color(0, 0, 0, 0)

func _init(k: = "", p: = 20.0, c: = Color(0, 0, 0, 0)):
	kind = k
	px = p
	col = c
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _draw():
	UIIcons.draw(self, kind, Vector2(px, px) * 0.5, px, col)
