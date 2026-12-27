# Sichelwelle: ein Halbmond aus Licht, der geradeaus über die Arena fährt.
# Liegend ist er breit (hindurchrollen), stehend schmal und hoch (zur Seite gehen).
extends Node3D

var vel: = Vector3(0, 0, 14)
var breite: = 6.0
var steht: = false
var dmg: = 200.0
var col: = Color(0.65, 0.85, 1.0)
var boss = null
var weg: = 0.0
var getroffen: = false

static var cache: = {}

# Halbmond in der XZ-Ebene, Bauch nach +z, Breite 2 (wird skaliert)
static func _mond() -> ArrayMesh:
	if cache.has("m"):
		return cache.m
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 25:
		var u: = i / 24.0 * 2.0 - 1.0
		var vorn: = 0.55 * (1.0 - u * u)
		var dick: = 0.34 * (1.0 - u * u) + 0.01
		st.set_color(Color(1, 1, 1, 1))
		st.add_vertex(Vector3(u, 0, vorn))
		st.set_color(Color(1, 1, 1, 0))
		st.add_vertex(Vector3(u * 0.96, 0, vorn - dick))
	cache["m"] = st.commit()
	return cache.m

func _ready():
	rotation.y = atan2(vel.x, vel.z)
	var m: = Fx.flat(Color(col.r * 2.6, col.g * 2.6, col.b * 2.6, 0.95))
	m.vertex_color_use_as_albedo = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for i in 2:
		var mi: = MeshInstance3D.new()
		mi.mesh = _mond()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		if steht:
			mi.rotation.z = PI / 2.0
			mi.scale = Vector3(1.8, 1.0, 2.2)
			mi.position = Vector3(i * 0.12 - 0.06, 1.7, 0)
		else:
			mi.scale = Vector3(breite / 2.0, 1.0, breite / 3.0)
			mi.position = Vector3(0, 0.7 + i * 0.35, -i * 0.3)
	var p: = Fx.particles(col, 40, 0.07, 0.45, true, "spark.png")
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.1, 1.6, 0.1) if steht else Vector3(breite / 2.2, 0.1, 0.1)
	p.gravity = Vector3.ZERO
	p.position.y = 1.7 if steht else 0.8
	add_child(p)
	A.at("whoosh-3", global_position, 2, 0.7)

# Ist diese Welle von b noch auf dem Weg zum Spieler?
func droht(b) -> bool:
	if boss != b or getroffen or is_queued_for_deletion():
		return false
	var d: Vector3 = G.main.player.global_position - global_position
	d.y = 0
	return d.dot(vel.normalized()) > -1.0

func _physics_process(delta):
	if boss == null or not is_instance_valid(boss) or boss.dead:
		queue_free()
		return
	global_position += vel * delta
	weg += vel.length() * delta
	if weg > 48.0:
		queue_free()
		return
	var p = G.main.player
	if getroffen or p.dead or absf(p.global_position.y - global_position.y) > 2.5:
		return
	var d: Vector3 = p.global_position - global_position
	d.y = 0
	var vor: = vel.normalized()
	var seit: = vor.cross(Vector3.UP)
	var quer: = absf(d.dot(seit))
	var halb: float = 0.55 if steht else breite / 2.0
	if quer > halb + p.radius * 0.5:
		return
	# der Bauch des Halbmonds liegt vorn, die Spitzen hängen zurück
	var bauch: float = 0.0 if steht else 0.55 * breite / 3.0 * (1.0 - pow(quer / maxf(halb, 0.1), 2.0))
	if absf(d.dot(vor) - bauch) < 0.6:
		getroffen = true
		if p.iframes <= 0:
			p.receive_hit(boss, dmg, 40.0, false, {"projectile": true, "dt": "schnitt", "el": "blitz", "elp": 0.5})
