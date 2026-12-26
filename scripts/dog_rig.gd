class_name DogRig
extends Node3D


class FakeAP:
	var speed_scale: = 1.0
	var t: = 0.0
	var current_animation_position: float:
		get:
			return t
	func seek(v: float, _u: = false):
		t = v

var ap: = FakeAP.new()
var cur: = "Idle"
var root: Node3D
var body: Node3D
var neck: Node3D
var head: Node3D
var jaw: Node3D
var tail: Node3D
var legs: Array = []
var pieces: Array = []
var phase: = 0.0

const LEN: = {"Idle": 2.0, "Run": 0.6, "Walk": 1.0, "Bite": 1.0, "Pounce": 1.1, "Hit": 0.4, "Death": 1.0, "Howl": 1.5}

func _init():
	root = Node3D.new()
	add_child(root)
	body = _part(root, "dog_body", Vector3(0, 0.66, 0))
	neck = _part(body, "dog_neck", Vector3(0, 0.08, 0.34))
	neck.rotation.y = PI
	head = _part(neck, "dog_head", Vector3(0, 0.12, -0.24))
	jaw = _part(head, "dog_jaw", Vector3(0, -0.04, -0.07))
	tail = _part(body, "dog_tail", Vector3(0, 0.05, -0.38))
	tail.rotation.y = PI
	for p in [Vector3(0.14, -0.04, 0.24), Vector3(-0.14, -0.04, 0.24), Vector3(0.13, -0.02, -0.28), Vector3(-0.13, -0.02, -0.28)]:
		var up = _part(body, "dog_leg_up", p)
		up.rotation.y = PI
		var lo = _part(up, "dog_leg_lo", Vector3(0, -0.26, 0.05))
		legs.append([up, lo])

func _part(parent: Node3D, mesh: String, pos: Vector3) -> Node3D:
	var n = Node3D.new()
	parent.add_child(n)
	n.position = pos
	var mi = Lib.prop(mesh)
	n.add_child(mi)
	pieces.append(mi)

	return n

func play(n: String, _blend: = 0.15, speed: = 1.0, _from: = -1.0):
	ap.speed_scale = speed
	if cur != n:
		cur = n
		ap.t = 0.0

func restart(n: String, _blend: = 0.1, speed: = 1.0):
	cur = n
	ap.t = 0.0
	ap.speed_scale = speed

func length(n: String) -> float:
	return LEN.get(n, 1.0)

func set_trail(_on, _col = null):
	pass

func _process(delta):
	ap.t += delta * ap.speed_scale
	var t = ap.t
	var body_y: = 0.66
	var pitch: = 0.0
	var roll: = 0.0
	var head_p: = 0.0
	var jaw_o: = 0.12
	var leg: = [0.0, 0.0, 0.0, 0.0]
	var knee: = [0.15, 0.15, 0.35, 0.35]
	match cur:
		"Idle":
			body_y += sin(t * 3.0) * 0.012
			head_p = 0.15 + sin(t * 1.7) * 0.08
			jaw_o = 0.15 + abs(sin(t * 3.0)) * 0.1
		"Run", "Walk":
			var run = cur == "Run"
			var w = t * TAU / LEN[cur]
			var amp = 0.85 if run else 0.45
			var off = [0.0, 0.5, PI, PI + 0.5] if run else [0.0, PI, PI, 0.0]
			for i in 4:
				leg[i] = sin(w + off[i]) * amp
				knee[i] = 0.2 + max(0.0, cos(w + off[i])) * (1.0 if run else 0.6)
			body_y += abs(sin(w)) * (0.09 if run else 0.025) - 0.03
			pitch = sin(w) * (0.1 if run else 0.02)
			head_p = 0.1
		"Bite", "Pounce":

			if t < 0.45:
				var f = t / 0.45
				body_y -= 0.17 * f
				pitch = -0.12 * f
				head_p = 0.35 * f
				jaw_o = 0.5 * f
				leg = [-0.3 * f, -0.3 * f, 0.4 * f, 0.4 * f]
				knee = [0.5 * f, 0.5 * f, 1.0 * f, 1.0 * f]
			elif t < 0.72:
				var f = (t - 0.45) / 0.27
				body_y += (sin(f * PI) * (0.55 if cur == "Pounce" else 0.16)) - 0.1 * (1.0 - f)
				pitch = 0.3 - 0.45 * f
				head_p = -0.25
				jaw_o = 0.7 * (1.0 - f * f)
				leg = [-1.2, -1.1, 0.9, 1.0]
				knee = [0.1, 0.1, 0.2, 0.2]
			else:
				jaw_o = 0.05
				head_p = 0.1
		"Hit":
			roll = sin(t * 18.0) * 0.18 * max(0.0, 1.0 - t / 0.4)
			head_p = -0.4
			jaw_o = 0.5
		"Death":
			var f = min(1.0, t / 0.5)
			roll = f * 1.5
			body_y = 0.66 - f * 0.46
			head_p = 0.5 * f
			jaw_o = 0.5
		"Howl":
			head_p = -0.9 * min(1.0, t * 3.0)
			jaw_o = 0.6
			pitch = -0.1
	body.position.y = body_y
	body.rotation = Vector3( - pitch, 0, roll)
	neck.rotation = Vector3( - head_p * 0.6, PI, 0)
	head.rotation = Vector3(head_p * 0.5 if cur != "Howl" else head_p * 0.4, 0, 0)
	jaw.rotation = Vector3( - jaw_o, 0, 0)
	tail.rotation = Vector3(-0.2 + sin(t * 9.0) * 0.1, PI, 0)
	for i in 4:
		legs[i][0].rotation = Vector3( - leg[i], PI, 0)
		legs[i][1].rotation = Vector3( - knee[i] if i < 2 else knee[i], 0, 0)
