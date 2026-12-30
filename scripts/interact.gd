class_name Interactable
extends Node3D

var prompt: = ""
var action: Callable
var cond: Callable
var cooldown: = 0.3	# Sperre nach jeder Benutzung; die Aktion kann eine längere Dauer zurückgeben
var busy: = false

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

# Aktion läuft erst wieder, wenn die vorige "fertig" ist.
func interact():
	if busy or not action.is_valid():
		return
	if Net.active and has_meta("shared"):
		Net.used(net_key())
	var r = action.call()
	var t: float = cooldown
	if (r is float or r is int) and float(r) > 0.0:
		t = maxf(t, float(r))
	if t > 0.0:
		_hold(t)

func _hold(t: float):
	busy = true
	var tw = create_tween()
	tw.tween_interval(t)
	tw.tween_callback(func(): busy = false)
