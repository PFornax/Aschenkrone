extends MeshInstance3D

var max_r: = 8.0
var dmg: = 100.0
var owner_actor = null
var col: = Color(1, 0.5, 0.2)
var speed: = 14.0
var r: = 0.5
var hit: = {}
var mat: StandardMaterial3D

func _ready():
	var t = TorusMesh.new()
	t.inner_radius = 0.82
	t.outer_radius = 1.0
	t.rings = 48
	t.ring_segments = 8
	mesh = t
	mat = Fx.flat(Color(col.r, col.g, col.b, 0.8))
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y += 0.15

func _physics_process(delta):
	r += speed * delta
	scale = Vector3(r, 1.0 + r * 0.05, r)
	mat.albedo_color.a = 0.85 * (1.0 - r / max_r)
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
				t.receive_hit(owner_actor, dmg, 45.0, false, {"unblockable": false})
	if r >= max_r:
		queue_free()
