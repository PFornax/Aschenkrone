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
	jaw = _part(head, "dog_jaw", Vector3(0, -0.03, 0.08))
	tail = _part(body, "dog_tail", Vector3(0, 0.05, -0.38))
	tail.rotation.y = PI
	for p in [Vector3(0.14, -0.04, 0.24), Vector3(-0.14, -0.04, 0.24), Vector3(0.13, -0.02, -0.28), Vector3(-0.13, -0.02, -0.28)]:
		# die ersten beiden sind vorn, die anderen hinten (eigene Netze mit Sprunggelenk)
		var hinten = legs.size() >= 2
		var up = _part(body, "dog_leg_rear_up" if hinten else "dog_leg_up", p)
		up.rotation.y = PI
		var lo = _part(up, "dog_leg_rear_lo" if hinten else "dog_leg_lo", Vector3(0, -0.26, 0.05))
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
	var pos := Vector3(0.0, 0.66, 0.0)
	var rot := Vector3.ZERO
	var head_nod := 0.0
	var head_yaw := 0.0
	var jaw_o := 0.12
	var leg := [0.0, 0.0, 0.0, 0.0]
	var knee := [0.15, 0.15, 0.35, 0.35]
	var splay := [0.0, 0.0, 0.0, 0.0]
	var tail_x := -0.2
	var tail_y := 0.0
	var tail_z := 0.0
	match cur:
		"Idle":
			pos.y += sin(t * 3.0) * 0.012
			pos.x = sin(t * 1.1) * 0.014
			rot.z = sin(t * 1.1 + 0.5) * 0.03
			rot.y = sin(t * 0.8) * 0.05
			head_nod = 0.15 + sin(t * 1.7) * 0.08
			head_yaw = sin(t * 0.7) * 0.22
			jaw_o = 0.15 + abs(sin(t * 3.0)) * 0.1
			tail_x = -0.25 + sin(t * 2.2) * 0.06
			tail_z = sin(t * 2.6) * 0.28
		"Run", "Walk":
			var run = cur == "Run"
			var w = t * TAU / LEN[cur]
			var amp = 0.85 if run else 0.45
			var off = [0.0, 0.5, PI, PI + 0.5] if run else [0.0, PI, PI, 0.0]
			for i in 4:
				var rear = i >= 2
				# die Hinterhand schiebt kräftiger an
				leg[i] = sin(w + off[i]) * amp * (1.18 if (run and rear) else 1.0)
				knee[i] = 0.2 + max(0.0, cos(w + off[i] + (0.35 if rear else 0.0))) * (1.05 if run else 0.6)
				# Hüftschwung: die Beine pendeln im Takt leicht nach außen und innen
				splay[i] = sin(w + off[i] + 0.7) * (0.13 if run else 0.06) * (1.25 if rear else 0.75)
			# Rumpf: zwei Federungen je Schritt, Rollen um die Längsachse, Drehen um die Hochachse
			pos.y += abs(sin(w)) * (0.085 if run else 0.025) - 0.03
			pos.x = sin(w + 0.9) * (0.035 if run else 0.016)
			pos.z = sin(w * 2.0 + 0.6) * (0.018 if run else 0.006)
			rot.x = -sin(w) * (0.10 if run else 0.02)
			rot.y = sin(w + 0.5) * (0.085 if run else 0.045)
			rot.z = sin(w + 0.9) * (0.085 if run else 0.04)
			head_nod = 0.1 + sin(w * 2.0 + 0.5) * (0.07 if run else 0.03)
			head_yaw = -sin(w + 0.5) * (0.12 if run else 0.06)
			jaw_o = (0.22 + 0.14 * (0.5 + 0.5 * sin(w * 2.0))) if run else 0.14
			tail_x = (-0.34 if run else -0.24) + sin(w * 2.0) * 0.09
			tail_y = sin(w * 2.0 + 1.0) * 0.12
			tail_z = sin(w + 0.3) * (0.34 if run else 0.24)
		"Bite", "Pounce":
			var pounce = cur == "Pounce"
			if t < 0.45:
				# ducken: Gewicht nach hinten, die Hinterhand spannt sich wie eine Feder
				var f = t / 0.45
				pos.y -= 0.17 * f
				pos.z -= 0.06 * f
				pos.x = sin(f * PI) * 0.02
				rot.x = 0.12 * f
				rot.y = sin(f * PI * 0.5) * 0.10
				rot.z = sin(f * PI) * 0.06
				head_nod = 0.35 * f
				head_yaw = sin(f * PI) * 0.12
				jaw_o = 0.5 * f
				leg = [-0.3 * f, -0.3 * f, 0.45 * f, 0.45 * f]
				knee = [0.5 * f, 0.5 * f, 1.0 * f, 1.0 * f]
				splay = [0.08 * f, 0.08 * f, 0.16 * f, 0.16 * f]
			elif t < 0.72:
				# Vorstoß: Vorderbeine greifen vor, die Hinterhand drückt ab, der Rumpf dreht sich ein
				var f = (t - 0.45) / 0.27
				var s = sin(f * PI)
				var ext = sin(min(1.0, f * 1.2) * PI * 0.5)
				pos.y += s * (0.55 if pounce else 0.16) - 0.1 * (1.0 - f)
				pos.z = 0.06 * (1.0 - f) + 0.13 * s
				pos.x = -s * 0.02
				rot.x = -0.3 + 0.45 * f
				rot.y = -0.08 * s
				rot.z = -0.05 * s
				head_nod = -0.25
				jaw_o = 0.7 * (1.0 - f * f)
				leg = [-1.25 * ext, -1.15 * ext, 1.05 * ext, 1.15 * ext]
				knee = [0.1 + 0.25 * (1.0 - ext), 0.1 + 0.25 * (1.0 - ext), 0.2 + 0.5 * (1.0 - ext), 0.2 + 0.5 * (1.0 - ext)]
				splay = [0.05 * s, 0.05 * s, 0.16 * s, 0.16 * s]
				tail_x = -0.25 - 0.25 * s
				tail_z = sin(f * PI * 2.0) * 0.22
			else:
				# Landung: kurz nachfedern
				var f = min(1.0, (t - 0.72) / 0.28)
				var s = sin(f * PI)
				pos.y -= 0.05 * s
				pos.z = 0.05 * (1.0 - f)
				rot.x = 0.05 * s
				rot.z = 0.05 * s
				head_nod = 0.1 + sin(f * PI) * 0.12
				jaw_o = 0.05 + 0.12 * s
				leg = [-0.3 * s, -0.28 * s, 0.35 * s, 0.32 * s]
				knee = [0.15 + 0.3 * s, 0.15 + 0.3 * s, 0.35 + 0.35 * s, 0.35 + 0.35 * s]
				splay = [0.06 * s, 0.06 * s, 0.10 * s, 0.10 * s]
				tail_z = -sin(f * PI) * 0.25
		"Hit":
			var f = max(0.0, 1.0 - t / 0.4)
			rot.z = sin(t * 18.0) * 0.20 * f
			rot.y = sin(t * 14.0) * 0.12 * f
			pos.x = sin(t * 16.0) * 0.04 * f
			head_nod = -0.4
			head_yaw = sin(t * 12.0) * 0.15 * f
			jaw_o = 0.5
			leg = [-0.12 * f, 0.1 * f, 0.15 * f, -0.1 * f]
			splay = [0.12 * f, 0.2 * f, 0.2 * f, 0.12 * f]
			tail_z = sin(t * 15.0) * 0.35 * f
		"Death":
			var f = min(1.0, t / 0.5)
			var k = max(0.0, 1.0 - t / 0.35)
			rot.z = f * 1.5
			rot.y = f * 0.12
			pos.x = f * 0.06
			pos.y = 0.66 - f * 0.46
			head_nod = 0.5 * f
			jaw_o = 0.5
			# die Beine treten kurz aus und fallen dann zur Seite
			leg = [sin(t * 20.0) * 0.35 * k, 0.2 * f, 0.35 * f, -sin(t * 17.0) * 0.3 * k + 0.25 * f]
			knee = [0.3 + 0.5 * f, 0.3 + 0.4 * f, 0.35 + 0.6 * f, 0.35 + 0.5 * f]
			splay = [0.25 * f, 0.15 * f, 0.3 * f, 0.2 * f]
			tail_x = -0.2 + 0.25 * f
			tail_z = 0.35 * f
		"Howl":
			var f = min(1.0, t * 3.0)
			pos.y += 0.03 * f + sin(t * 5.0) * 0.006
			rot.x = 0.08 * f
			head_nod = -0.9 * f + sin(t * 9.0) * 0.02
			jaw_o = 0.6 + sin(t * 9.0) * 0.05
			leg = [-0.12 * f, -0.12 * f, 0.16 * f, 0.16 * f]
			splay = [0.06 * f, 0.06 * f, 0.10 * f, 0.10 * f]
			tail_x = -0.2 + 0.35 * f
			tail_z = sin(t * 4.0) * 0.12
	body.position = pos
	body.rotation = rot
	neck.rotation = Vector3(-head_nod * 0.55, PI + head_yaw * 0.5, 0)
	head.rotation = Vector3(head_nod * 0.55, head_yaw * 0.5, 0)
	jaw.rotation = Vector3(-jaw_o, 0, 0)
	tail.rotation = Vector3(tail_x + tail_y, PI, tail_z)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		legs[i][0].rotation = Vector3(-leg[i], PI, -splay[i] * side)
		legs[i][1].rotation = Vector3(-knee[i] if i < 2 else knee[i], 0, 0)
