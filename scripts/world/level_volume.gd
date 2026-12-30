class_name LevelVolume
extends Node3D
# Unsichtbarer Quader im Spiel: Teleporter oder Event-Box.

var world: World
var key := ""
var kind := "event"	# "event" oder "teleport"
var size := Vector3(2, 2, 2)
var props: Dictionary = {}
var armed := false	# erst scharf, wenn die Spielfigur einmal draußen war
var prompt_node: Interactable


func setup(w: World, k: String, t: String, p: Dictionary) -> void:
	world = w
	key = k
	kind = t
	props = p
	size = LevelContent.v3(p.get("size"), Vector3(2, 2, 2))


func _ready():
	add_to_group("level_volume")
	if bool(props.get("once", false)) and G.flag("used_" + key):
		set_physics_process(false)
		return
	if String(props.get("trigger", "enter")) == "key":
		prompt_node = Interactable.new(String(props.get("prompt", "Benutzen")), _fire, maxf(size.x, size.z) * 0.5)
		add_child(prompt_node)
		prompt_node.position.y = -size.y * 0.5
		set_physics_process(false)


func contains(p: Vector3) -> bool:
	var l := global_transform.affine_inverse() * p
	return absf(l.x) <= size.x * 0.5 and absf(l.y) <= size.y * 0.5 and absf(l.z) <= size.z * 0.5


func _physics_process(_d):
	if G.main == null or G.main.player == null or G.main.busy:
		return
	var inside := contains(G.main.player.global_position + Vector3(0, 0.9, 0))
	if not inside:
		armed = true
		return
	if armed:
		armed = false
		_fire()


func _fire():
	if Net.active and kind != "teleport":
		Net.sync.volume(key)
	if bool(props.get("once", false)):
		G.set_flag("used_" + key)
		set_physics_process(false)
		if prompt_node:
			prompt_node.remove_from_group("interact")
	if kind == "teleport":
		G.main.teleport(String(props.get("area", "")), String(props.get("target", "")), props.get("pos", []), bool(props.get("fade", true)), String(props.get("banner", "")))
	LevelEvents.run(world, props.get("actions", []))
