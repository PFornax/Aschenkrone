# Angekündigter Schnitt entlang einer Linie: erst füllt sich die Bahn am Boden, dann schlägt sie zu.
extends Node3D

var to: = Vector3.ZERO
var breite: = 2.0
var delay: = 0.9
var dmg: = 200.0
var col: = Color(0.6, 0.8, 1.0)
var boss = null
var gen: = 0
var t: = 0.0
var done: = false
var fuell: MeshInstance3D
var mat: StandardMaterial3D
var rand_mat: StandardMaterial3D

func _quad(w: float, l: float, m: Material) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = Vector2(w, l)
	pm.center_offset = Vector3(0, 0, l / 2.0)
	mi.mesh = pm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _ready():
	var d: = to - global_position
	d.y = 0
	rotation.y = atan2(d.x, d.z)
	var l: = d.length()
	mat = Fx.flat(Color(col.r, col.g, col.b, 0.1))
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	rand_mat = Fx.flat(Color(col.r * 1.8, col.g * 1.8, col.b * 1.8, 0.85))
	rand_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_quad(breite, l, mat).position.y = 0.08
	for s in [-0.5, 0.5]:
		_quad(0.07, l, rand_mat).position = Vector3(s * breite, 0.1, 0)
	fuell = _quad(breite, l, mat)
	fuell.position.y = 0.09
	fuell.scale.z = 0.01

func _physics_process(delta):
	if boss == null or not is_instance_valid(boss) or boss.dead or (not done and boss.gen != gen):
		queue_free()
		return
	t += delta
	if not done:
		fuell.scale.z = clampf(t / delay, 0.01, 1.0)
		if t >= delay:
			_zu()
	elif t > delay + 0.4:
		queue_free()

# Kann dieser Schnitt von b noch treffen?
func droht(b) -> bool:
	return boss == b and not done and not is_queued_for_deletion()

# Abstand (waagerecht) eines Punkts zur Schnittlinie
func abstand(p: Vector3) -> float:
	var a: = Vector2(global_position.x, global_position.z)
	var b: = Vector2(to.x, to.z)
	return Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b).distance_to(Vector2(p.x, p.z))

func _zu():
	done = true
	for c in get_children():
		c.visible = false
	var a: = global_position
	var par: = get_parent()
	var weiss: = col.lerp(Color.WHITE, 0.6)
	# die Klinge selbst: ein gleißender Strich in Brusthöhe
	var klinge: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = Vector3(0.09, 0.09, a.distance_to(to))
	klinge.mesh = bm
	var km: = Fx.flat(Color(weiss.r * 3.0, weiss.g * 3.0, weiss.b * 3.0, 1.0))
	klinge.material_override = km
	klinge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(klinge)
	klinge.global_position = (a + to) / 2.0 + Vector3(0, 1.0, 0)
	var tw: = klinge.create_tween().set_parallel()
	tw.tween_property(klinge, "scale", Vector3(breite * 5.0, 0.15, 1.0), 0.28)
	tw.tween_property(km, "albedo_color:a", 0.0, 0.32)
	var n: = clampi(int(a.distance_to(to) / 5.0), 2, 7)
	for i in n:
		Fx.burst(par, a.lerp(to, (i + 0.5) / n) + Vector3(0, 0.5, 0), weiss, 14, 6.0, 0.07, 0.35)
	A.at("knifeSlice2", (a + to) / 2.0, -2, 0.8)
	var p = G.main.player
	if p.dead or p.iframes > 0 or absf(p.global_position.y - a.y) > 2.5:
		return
	if abstand(p.global_position) < breite / 2.0 + p.radius * 0.5:
		p.receive_hit(boss, dmg, 45.0, false, {"unblockable": true, "dt": "schnitt", "el": "blitz", "elp": 0.6})
