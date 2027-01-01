class_name Sparer
extends Node
# Hält an, was gerade niemand sehen kann: Partikel und ruhende Figuren außerhalb des Bildes oder
# jenseits ihrer Sichtweite. Sie frieren nur ein und laufen an derselben Stelle weiter, sobald sie
# wieder ins Bild kommen. Am Aussehen ändert sich dadurch nichts.

const RAND: = 5.0          # so viel Meter neben dem Bildrand läuft noch alles
const TEILE: = 6           # jede Sache kommt jeden sechsten Durchgang dran
const PAUSE: = 0.03        # Sekunden zwischen zwei Durchgängen, auch bei hoher Bildrate

var w: World
var partikel: Array = []
var bild: = 0
var pause_t: = 0.0

func _init(world: World):
	w = world
	name = "sparer"
	process_priority = 200     # nach der Kamera

# Einmal alles einsammeln, danach meldet der Baum neue Partikel. Die ganze Welt jede Sekunde zu
# durchsuchen, kostet bis zu 10 ms am Stück und wäre als Ruckler zu sehen.
func _ready():
	partikel = w.find_children("*", "CPUParticles3D", true, false)
	get_tree().node_added.connect(_neu)

func _exit_tree():
	if get_tree().node_added.is_connected(_neu):
		get_tree().node_added.disconnect(_neu)

func _neu(n: Node):
	if n is CPUParticles3D and w.is_ancestor_of(n):
		partikel.append(n)

func _process(delta: float):
	pause_t -= delta
	if pause_t > 0.0:
		return
	pause_t = PAUSE
	bild += 1
	if bild % 300 == 0:
		partikel = partikel.filter(func(p): return is_instance_valid(p))
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var ort: = cam.global_position
	var rand: = cam.get_frustum()
	# reihum, damit sich die Arbeit auf mehrere Bilder verteilt
	for i in range(bild % TEILE, partikel.size(), TEILE):
		var p = partikel[i]
		# nur Dauerläufer: einmalige Stöße (Treffer, Staub) müssen ablaufen, damit sie enden
		if is_instance_valid(p) and not p.one_shot and p.is_visible_in_tree():
			_halten(p, _zu_sehen(p, ort, rand, _radius(p)))
	for i in range(bild % TEILE, w.enemies.size(), TEILE):
		var e = w.enemies[i]
		if is_instance_valid(e) and e.is_inside_tree() and e.rig is Rig:
			_figur(e, ort, rand)

func _radius(p: CPUParticles3D) -> float:
	if not p.has_meta("spar_r"):
		var weg: = (p.initial_velocity_max + 0.5 * p.gravity.length() * p.lifetime) * p.lifetime
		var feld: = p.emission_box_extents.length() if p.emission_shape == CPUParticles3D.EMISSION_SHAPE_BOX else p.emission_sphere_radius
		p.set_meta("spar_r", weg + feld)
	return float(p.get_meta("spar_r")) * p.global_basis.get_scale().x + RAND

func _zu_sehen(n: Node3D, ort: Vector3, rand: Array[Plane], r: float) -> bool:
	var at: = n.global_position
	if n is GeometryInstance3D and n.visibility_range_end > 0.0 and at.distance_to(ort) > n.visibility_range_end + r:
		return false
	for e in rand:
		if e.distance_to(at) > r:
			return false
	return true

func _halten(p: CPUParticles3D, an: bool):
	if an:
		if p.has_meta("spar_halt"):
			p.remove_meta("spar_halt")
			p.set_process_internal(true)
	elif p.is_processing_internal():
		p.set_meta("spar_halt", true)
		p.set_process_internal(false)

# Ruhende Gegner im Rücken der Kamera brauchen keine Atembewegung
func _figur(e, ort: Vector3, rand: Array[Plane]):
	var ruht: bool = not Net.active and not e.dead and not e.aggro and e.state in ["idle", "lurk"] and not G.main.cine.running
	var an: = not ruht or _zu_sehen(e, ort, rand, e.height + RAND)
	if e.rig.ap.active != an:
		e.rig.ap.active = an
