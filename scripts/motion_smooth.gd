class_name MotionSmooth
extends Node
# Weiche Darstellung zwischen zwei Physiktakten: Die Figuren bewegen sich 60-mal je Sekunde,
# das Bild wird aber öfter oder zu anderen Zeiten gezeichnet. Hier wird nur das sichtbare Modell
# (rig) dazwischen geschoben. Die Figur selbst, Treffer und Kollision bleiben unberührt.

const JUMP: = 1.2        # weiter in einem Takt: versetzt, nicht gelaufen

var track: = {}          # Figur -> [Ort im vorletzten Takt, Ort im letzten Takt]
var moved: Array = []    # [Node3D, Ort davor, geschobener Ort]

func _init():
	name = "smooth"
	process_physics_priority = 1000    # nach allen Figuren und dem Stoff
	process_priority = -100            # vor Kamera und Anzeigen

func _ready():
	get_tree().physics_frame.connect(_restore)

func _exit_tree():
	_restore()

# Vor dem Takt stehen alle Modelle wieder dort, wo das Spiel sie hingestellt hat
func _restore():
	for m in moved:
		if is_instance_valid(m[0]) and m[0].position == m[2]:
			m[0].position = m[1]
	moved.clear()

func _actors() -> Array:
	return get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("enemy")

func _physics_process(_delta):
	var now: = {}
	for a in _actors():
		var p: Vector3 = a.global_position
		var old = track.get(a)
		now[a] = [p if old == null or p.distance_to(old[1]) > JUMP else old[1], p]
	track = now

# Abstand zwischen dem Ort der Figur und dem Ort, an dem sie gerade gezeichnet wird
func offset(a) -> Vector3:
	var t = track.get(a)
	if t == null or not a.global_position.is_equal_approx(t[1]):
		return Vector3.ZERO
	return (t[0] - t[1]) * (1.0 - clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))

func _process(_delta):
	_restore()
	if G.main == null or G.main.cine.running:
		return
	for a in _actors():
		if not a is Actor or a.rig == null or not is_instance_valid(a.rig):
			continue
		var o: = offset(a)
		if o.length_squared() < 0.000001:
			continue
		_shift(a.rig, a.global_transform.basis.inverse() * o)
		var cloth = a.rig.get("cloth")
		if cloth != null and is_instance_valid(cloth):
			_shift(cloth, o)      # hängt nicht am Modell, sondern rechnet in Weltkoordinaten

func _shift(n: Node3D, o: Vector3):
	var from: = n.position
	n.position = from + o
	moved.append([n, from, n.position])
