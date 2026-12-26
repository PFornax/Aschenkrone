extends Node3D
# Langsame Drehung um die x-Achse (Mühlenflügel)

var speed: = 0.11

func _process(d: float):
	rotate_object_local(Vector3.RIGHT, speed * d)
