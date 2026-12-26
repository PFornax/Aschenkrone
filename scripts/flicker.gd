extends OmniLight3D
var base: = -1.0
var t: = 0.0
func _process(d):
	if base < 0:
		base = light_energy
		t = randf() * 10
	t += d
	light_energy = base * (0.88 + 0.08 * sin(t * 11.0) + 0.06 * sin(t * 23.7))
