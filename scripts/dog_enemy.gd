class_name DogEnemy
extends Enemy

func _brain(delta, to: Vector3, dist: float):
	super._brain(delta, to, dist)
	if state == "parried" and st < delta * 2.0:
		rig.restart("Hit", 0.05, 0.3)
