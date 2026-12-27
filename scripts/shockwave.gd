extends MeshInstance3D

var max_r: = 8.0
var dmg: = 100.0
var owner_actor = null
var col: = Color(1, 0.5, 0.2)
var speed: = 14.0
var info: = {}
var r: = 0.5
var hit: = {}
var mat: ShaderMaterial

func _ready():
	var pm = PlaneMesh.new()
	pm.size = Vector2(2.0, 2.0)
	mesh = pm
	mat = Fx.ring_mat(Color(col.r, col.g, col.b, 0.95), 1, 3.0, 0.92, 0.03)
	material_override = mat
	mat.set_shader_parameter("fade", 1.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y += 0.12
	var s = r / 0.92
	scale = Vector3(s, 1.0, s)

# Ist diese Druckwelle von b noch auf dem Weg zum Spieler?
func droht(b) -> bool:
	if owner_actor != b or is_queued_for_deletion():
		return false
	var p = G.main.player
	var fl: = Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
	return not hit.has(p) and r - 1.3 - p.radius <= fl

func _physics_process(delta):
	r += speed * delta
	var s = r / 0.92
	scale = Vector3(s, 1.0, s)
	mat.set_shader_parameter("fade", clampf(1.0 - r / max_r, 0.0, 1.0))
	mat.set_shader_parameter("spin", r * 0.12)
	if owner_actor != null and is_instance_valid(owner_actor):
		for t in get_tree().get_nodes_in_group(owner_actor.target_group):
			if t.dead or hit.has(t):
				continue
			var d = t.global_position - global_position
			if abs(d.y) > 2.0:
				continue
			# Im Sprung ueber die Welle hinweg
			if t is Player and d.y > 0.25 and not t.is_on_floor():
				continue
			var fl = Vector2(d.x, d.z).length()
			if fl <= r + t.radius and fl >= r - 1.3 - t.radius:
				hit[t] = true
				var i = t.get("iframes")
				if i != null and i > 0:
					continue
				t.receive_hit(owner_actor, dmg, 45.0, false, info.merged({"unblockable": false, "dt": "wucht", "wave": true}))
	if r >= max_r:
		queue_free()
