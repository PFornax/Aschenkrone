class_name Interactable
extends Node3D

var prompt: = ""
var action: Callable
var cond: Callable

func _init(p: = "", act: = Callable(), reach: = 0.0):
	prompt = p
	action = act
	set_meta("reach", reach)
	add_to_group("interact")

func can_interact() -> bool:
	return visible and ( not cond.is_valid() or cond.call())

# Koop: gleiche Stelle = gleiches Ding auf allen Rechnern
func net_key() -> String:
	return str((global_position * 10.0).round())

func interact():
	if Net.active and has_meta("shared"):
		Net.used(net_key())
	if action.is_valid():
		action.call()
