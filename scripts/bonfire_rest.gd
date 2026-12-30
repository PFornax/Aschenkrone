class_name BonfireRest
extends Node
# Rast am Glutmal: die Figur geht zum Sitzplatz neben dem Feuer, setzt sich auf den Boden,
# die Kamera gleitet in eine nahe Einstellung (Feuer links, Figur rechts, Hintergrund
# unscharf) und beim Aufstehen wieder zurück. Kind des Spielers.

const RADIUS: = 1.55       # Abstand Feuer - Sitzplatz
const FOV: = 42.0
const BODY_TURN: = 0.32    # Körper leicht zur Kamera gedreht

enum {OFF, APPROACH, DOWN, SEATED, UP}

var player
var phase: = OFF
var t: = 0.0
var plan_data: = {}
var from_pos: = Vector3.ZERO
var from_yaw: = 0.0
var approach_time: = 0.0
var gesture_t: = 0.0
var sit_k: = 0.0
var dressed: Array = []    # [MeshInstance3D, altes Netz]
var dressed_for: Array = []
var gear: Array = []       # abgelegte Waffe und Schild

func _init(p):
	player = p
	name = "rest"

# Solange true, bleibt die Figur auch nach full_restore() sitzen
func holding() -> bool:
	return phase == APPROACH or phase == DOWN or phase == SEATED

func start(id: String):
	abort()
	var world = G.main.world
	if world == null or not world.bonfire_nodes.has(id):
		return
	var rig: Rig = player.rig
	if not rig.ap.has_animation_library("rest"):
		rig.ap.add_animation_library("rest", SitPose.library(rig))
	var vp: Vector2 = player.get_viewport().get_visible_rect().size
	plan_data = plan(world, world.bonfire_nodes[id].pos, player.global_position, vp.x / max(1.0, vp.y))
	from_pos = player.global_position
	from_yaw = player.yaw
	approach_time = clamp(_path_length() / 2.4, 0.15, 0.75)
	phase = APPROACH
	t = 0.0
	sit_k = 0.0
	if _path_length() > 0.35:
		rig.play("Walk", 0.2, 1.3)
	else:
		rig.play("Sword_Idle", 0.2)
	player.cam.rest_begin(plan_data.cam, FOV, plan_data.focus_dist)

func stand():
	if not holding():
		return
	var rig: Rig = player.rig
	var was: = phase
	phase = UP
	t = 0.0
	player.grace = 1.5
	G.main.set_control(false)
	if was == APPROACH:
		t = SitPose.UP_TIME
		rig.play("Sword_Idle", 0.25)
	else:
		rig.restart("rest/up", 0.3)
	player.cam.rest_end(player.yaw)

# Mitspieler: Sitzhaltung auf der fremden Figur zeigen (ohne Kamera, Menue und Steuerung)
func remote_pose(cur: String, at: float, done: bool) -> void:
	var rig: Rig = player.rig
	if not cur.begins_with("rest/"):
		if sit_k != 0.0 or not dressed.is_empty() or not gear.is_empty():
			sit_k = 0.0
			_undress()
		return
	if not rig.ap.has_animation_library("rest"):
		rig.ap.add_animation_library("rest", SitPose.library(rig))
	match cur:
		"rest/down":
			sit_k = 1.0 if done or at >= SitPose.DOWN_TIME else smoothstep(0.3, 1.4, at)
		"rest/up":
			sit_k = 0.0 if done else 1.0 - smoothstep(0.1, 0.8, at)
		_:
			sit_k = 1.0
	_dress()

# Sofort und restlos beenden (Reise, Tod, Gebietswechsel, fremder Zustand)
func abort():
	if phase == OFF:
		return
	phase = OFF
	_undress()
	if player.cam and is_instance_valid(player.cam):
		player.cam.rest_reset()

func _path(k: float) -> Vector3:
	var fire: Vector3 = plan_data.fire
	var a: = Vector2(from_pos.x - fire.x, from_pos.z - fire.z)
	var b: = Vector2(plan_data.spot.x - fire.x, plan_data.spot.z - fire.z)
	# im Bogen um das Feuer herum, nie hindurch
	var ang: = lerp_angle(a.angle(), b.angle(), k)
	var r: = lerpf(a.length(), b.length(), k) + sin(k * PI) * 0.2
	return Vector3(fire.x + cos(ang) * r, lerpf(from_pos.y, plan_data.spot.y, k), fire.z + sin(ang) * r)

func _path_length() -> float:
	var len_: = 0.0
	var prev: = from_pos
	for i in range(1, 9):
		var p: = _path(i / 8.0)
		len_ += prev.distance_to(p)
		prev = p
	return len_

func _place(at: Vector3, yaw: float):
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.push = Vector3.ZERO
	player.fall_start = at.y
	player.was_floor = true
	player.yaw = yaw
	player.rig.rotation.y = yaw

func _physics_process(delta):
	if phase == OFF:
		return
	if player.dead or player.state != "sit":
		abort()
		return
	t += delta
	var rig: Rig = player.rig
	match phase:
		APPROACH:
			var k: = clampf(t / approach_time, 0.0, 1.0)
			var at: = _path(smoothstep(0.0, 1.0, k))
			var dir: Vector3 = at - player.global_position
			var yaw: float = player.yaw
			if rig.cur == "Walk" and Vector2(dir.x, dir.z).length() > 0.004 and k < 0.7:
				yaw = lerp_angle(yaw, atan2(dir.x, dir.z), min(1.0, delta * 14.0))
			else:
				yaw = lerp_angle(yaw, plan_data.yaw, min(1.0, delta * 14.0))
			_place(at, yaw)
			if k >= 1.0:
				phase = DOWN
				t = 0.0
				rig.restart("rest/down", 0.25)
		DOWN:
			_place(plan_data.spot, lerp_angle(player.yaw, plan_data.yaw, min(1.0, delta * 8.0)))
			sit_k = smoothstep(0.3, 1.4, t)
			if t >= SitPose.DOWN_TIME:
				phase = SEATED
				t = 0.0
				gesture_t = randf_range(5.0, 8.0)
				rig.play("rest/idle", 0.25)
		SEATED:
			sit_k = 1.0
			# Geste nur zum Beginn einer Schleife, damit die Haltungen nahtlos anschließen
			if rig.cur == "rest/idle":
				gesture_t -= delta
				if gesture_t <= 0.0 and rig.ap.current_animation_position < 0.6:
					rig.restart("rest/warm", 0.4)
			elif rig.cur == "rest/warm":
				if not rig.ap.is_playing() or rig.ap.current_animation_position >= SitPose.WARM_TIME - 0.02:
					rig.restart("rest/idle", 0.3)
					gesture_t = randf_range(8.0, 15.0)
			else:
				rig.play("rest/idle", 0.3)
			# Sicherheitsnetz gegen Hängenbleiben: ohne offenes Menü steht die Figur auf
			if not G.main.menus.open and not G.main.busy:
				stand()
		UP:
			sit_k = 1.0 - smoothstep(0.1, 0.8, t)
			if t >= SitPose.UP_TIME:
				_undress()
				phase = OFF
				player.set_state("idle")
				rig.restart("Sword_Idle", 0.25)
				if not G.main.menus.open and not G.main.busy:
					G.main.set_control(true)
				return
	if phase != APPROACH:
		_dress()


# Bodenform der Rüstung und abgelegte Waffen an den Fortschritt anpassen
func _dress():
	var rig: Rig = player.rig
	var now: Array = rig.pieces.duplicate()
	now.append(rig.weapon)
	now.append(rig.shield)
	if now != dressed_for:
		_undress()
		dressed_for = now
		for mi in [rig.body] + rig.pieces:
			if not is_instance_valid(mi) or mi.is_queued_for_deletion() or mi.skin == null:
				continue
			var old: Mesh = mi.mesh
			_swap(mi, SitPose.floor_mesh(mi, rig.skel, mi.get_meta("piece", "")))
			dressed.append([mi, old])
		_lay_down(rig.weapon, Vector3(0.72, 0, 0.12), 0.06)
		_lay_down(rig.shield, Vector3(-0.72, 0, -0.02), -0.3)
	for d in dressed:
		if is_instance_valid(d[0]):
			d[0].set("blend_shapes/sit", sit_k)
	# Waffe wandert in der Mitte der Bewegung aus der Hand auf den Boden
	var down: = sit_k > 0.5
	if rig.weapon:
		rig.weapon.visible = not down
	if rig.shield:
		rig.shield.visible = not down
	for g in gear:
		g.visible = down

func _swap(mi: MeshInstance3D, mesh: Mesh):
	var over: = []
	for i in mi.get_surface_override_material_count():
		over.append(mi.get_surface_override_material(i))
	mi.mesh = mesh
	for i in over.size():
		mi.set_surface_override_material(i, over[i])

func _lay_down(holder: Node3D, at: Vector3, yaw: float):
	if holder == null or not is_instance_valid(holder) or holder.get_child_count() == 0:
		return
	var src: = holder.get_child(0) as MeshInstance3D
	if src == null:
		return
	var mi: = src.duplicate() as MeshInstance3D
	var bb: = mi.mesh.get_aabb()
	# längste Achse nach vorn, dünnste nach oben
	var axes: = [0, 1, 2]
	axes.sort_custom(func(a, b): return bb.size[a] > bb.size[b])
	var dirs: = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	dirs[axes[0]] = Vector3.BACK
	dirs[axes[1]] = Vector3.RIGHT
	dirs[axes[2]] = Vector3.UP
	var b: = Basis(dirs[0], dirs[1], dirs[2])
	if b.determinant() < 0.0:
		dirs[axes[1]] = Vector3.LEFT
		b = Basis(dirs[0], dirs[1], dirs[2])
	b = Basis(Vector3.UP, yaw) * b.scaled(Vector3.ONE * holder.scale.x)
	var mid: Vector3 = b * bb.get_center()
	var pos: = at - Vector3(mid.x, 0, mid.z)
	pos.y = bb.size[axes[2]] * holder.scale.x * 0.5 - mid.y + 0.012
	mi.transform = Transform3D(b, pos)
	mi.visible = false
	player.rig.add_child(mi)
	gear.append(mi)

func _undress():
	for d in dressed:
		if is_instance_valid(d[0]) and not d[0].is_queued_for_deletion():
			_swap(d[0], d[1])
	dressed.clear()
	dressed_for = []
	for g in gear:
		if is_instance_valid(g):
			g.queue_free()
	gear.clear()
	var rig: Rig = player.rig
	if rig.weapon:
		rig.weapon.visible = true
	if rig.shield:
		rig.shield.visible = true


# ---------- Sitzplatz und Einstellung wählen ----------

# Sichtbare kleine Objekte in der Nähe (viele Requisiten haben keine Kollision)
static func _props_near(world: Node3D, fire: Vector3) -> Array:
	var out: = []
	for n in world.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.skin != null:
			continue
		var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
		if bb.get_longest_axis_size() > 5.0 or bb.size.y < 0.25 or bb.end.y < fire.y + 0.2:
			continue
		if bb.get_center().distance_to(fire) > 9.0 or bb.grow(0.1).has_point(fire + Vector3(0, 0.3, 0)):
			continue
		out.append(bb)
	return out

static func _ray(space, a: Vector3, b: Vector3) -> Dictionary:
	var q: = PhysicsRayQueryParameters3D.create(a, b, 1)
	q.hit_from_inside = true
	return space.intersect_ray(q)

static func _free(space, at: Vector3, r: float) -> bool:
	var q: = PhysicsShapeQueryParameters3D.new()
	var s: = SphereShape3D.new()
	s.radius = r
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, at)
	q.collision_mask = 1
	return space.intersect_shape(q, 1).is_empty()

static func _people(world: Node3D) -> Array:
	var out: = []
	for c in world.get_children():
		if c is Npc or c is Enemy or c is Rig:
			if c.visible:
				out.append(c.global_position)
	return out

# Liefert {spot, yaw, cam: Transform3D, focus_dist, fire, penalty}
static func plan(world: Node3D, fire: Vector3, from: Vector3, aspect: float) -> Dictionary:
	var space = world.get_world_3d().direct_space_state
	var hit: = _ray(space, fire + Vector3(0.6, 1.2, 0), fire + Vector3(0.6, -1.5, 0))
	var ground: float = hit.position.y if hit else fire.y
	var props: = _props_near(world, fire)
	var people: = _people(world)
	var half: = tan(deg_to_rad(FOV) * 0.5) * clampf(aspect, 1.25, 2.4)
	var best: = {}
	var best_score: = -INF
	var came: = atan2(from.z - fire.z, from.x - fire.x)
	for i in 36:
		var ang: = i * TAU / 36.0
		var u: = Vector3(cos(ang), 0, sin(ang))  # Feuer -> Sitzplatz = Bildrichtung rechts
		var spot: = fire + u * RADIUS
		var base: = 0.0
		var floor_hit: = _ray(space, spot + Vector3(0, 1.0, 0), spot + Vector3(0, -1.5, 0))
		if floor_hit.is_empty() or floor_hit.normal.y < 0.9 or absf(floor_hit.position.y - ground) > 0.4:
			base -= 1000.0
			spot.y = ground
		else:
			spot.y = floor_hit.position.y
		for j in 8:
			var o: = Vector3(cos(j * TAU / 8.0), 0, sin(j * TAU / 8.0)) * 0.7
			var h: = _ray(space, spot + o + Vector3(0, 0.45, 0), spot + o + Vector3(0, -0.6, 0))
			if h.is_empty():
				base -= 40.0
			else:
				base -= minf(absf(h.position.y - spot.y), 0.4) * 60.0
		if not _free(space, spot + Vector3(0, 0.75, 0), 0.6):
			base -= 300.0
		var body: = AABB(spot + Vector3(-0.6, 0.08, -0.6), Vector3(1.2, 1.0, 1.2))
		for bb in props:
			if bb.intersects(body):
				base -= 120.0
		for p in people:
			var d: float = Vector2(p.x - spot.x, p.z - spot.z).length()
			if d < 2.0 and absf(p.y - spot.y) < 2.0:
				base -= (2.0 - d) * 90.0
		base -= absf(angle_difference(came, ang)) * 2.0
		var fwd: = Vector3.UP.cross(u).normalized()
		for opt in [[0.36, 1.0, 1.3, 0.0], [0.18, 1.0, 1.35, 3.0], [0.55, 1.0, 1.3, 3.0], [0.36, 0.82, 1.55, 12.0], [0.18, 0.66, 1.75, 25.0], [0.36, 1.0, 2.1, 18.0]]:
			var dist: float = RADIUS / (0.82 * half) * float(opt[1])
			# Blickpunkt: Feuer links von der Mitte, Figur rechts davon (rechts liegt das Menü)
			var look: Vector3 = spot.lerp(fire, 0.0) - u * (RADIUS - minf(0.45 * half * dist, RADIUS * 0.8))
			look.y = spot.y + 0.4
			# zur Feuerseite geschwenkt, damit man das Gesicht sieht
			var back: Vector3 = (-fwd).rotated(Vector3.UP, 0.0)
			var toward: = 1.0 if back.rotated(Vector3.UP, 0.1).dot(-u) > back.dot(-u) else -1.0
			back = back.rotated(Vector3.UP, toward * float(opt[0]))
			var pos: Vector3 = look + back * dist
			pos.y = spot.y + float(opt[2])
			var score: float = base - float(opt[3])
			if not _free(space, pos, 0.3):
				score -= 500.0
			var head: = spot + Vector3(0, 0.95, 0)
			var targets: = [head, spot + Vector3(0, 0.45, 0), fire + Vector3(0, 0.55, 0)]
			for target in targets:
				var stop: Vector3 = target + (pos - target).normalized() * 0.45
				if _ray(space, pos, stop):
					score -= 180.0
				for bb in props:
					if bb.intersects_segment(pos, stop):
						score -= 70.0
			for side in [-0.5, 0.5]:
				if _ray(space, look, pos + u * side):
					score -= 30.0
			for bb in props:
				if bb.grow(0.35).has_point(pos):
					score -= 300.0
			for p in people:
				var head_p: Vector3 = p + Vector3(0, 1.0, 0)
				var near: = Geometry3D.get_closest_point_to_segment(head_p, pos, look)
				if near.distance_to(head_p) < 0.9:
					score -= 90.0
			# je tiefer der Raum dahinter, desto schöner die Unschärfe
			var deep: = _ray(space, head, head + Vector3(fwd.x, 0.05, fwd.z) * 14.0)
			score += 12.0 if deep.is_empty() else minf(head.distance_to(deep.position), 14.0) * 0.8
			if score > best_score:
				best_score = score
				var basis: = Basis.looking_at(look - pos, Vector3.UP)
				var face: = -u
				var cam_side: = (pos - spot)
				cam_side.y = 0
				var turn: float = clampf(face.signed_angle_to(cam_side.normalized(), Vector3.UP), -BODY_TURN, BODY_TURN)
				face = face.rotated(Vector3.UP, turn)
				best = {
					"spot": spot, "fire": fire, "yaw": atan2(face.x, face.z),
					"cam": Transform3D(basis, pos), "focus_dist": pos.distance_to(spot + Vector3(0, 0.6, 0)),
					"score": score, "angle": ang,
				}
	return best
