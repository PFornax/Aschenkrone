extends PanelContainer

var anchor_x: = 0.5

func _ready():
	resized.connect(_place)
	minimum_size_changed.connect(_place, CONNECT_DEFERRED)
	_place.call_deferred()

func _place():


	var want = get_combined_minimum_size()
	if not size.is_equal_approx(want):
		size = want
	var s = get_viewport_rect().size
	var p = Vector2(clamp(s.x * anchor_x - size.x / 2.0, 20.0, max(20.0, s.x - size.x - 20.0)), max(20.0, (s.y - size.y) / 2.0))
	if not position.is_equal_approx(p):
		position = p
