class_name SitPose
# Bodensitz am Glutmal. Die Bibliothek kennt nur einen Stuhlsitz (Sitting_*), darum werden
# Hinsetzen, Ruhen, Handwärmen und Aufstehen hier per IK gebaut und als Animation gebacken.
# Alles im Skelettraum: +Z ist vorn, +X ist links, Boden liegt bei y = 0.
# Sitz: rechtes Knie aufgestellt, Unterarm darauf; linkes Bein liegt angewinkelt am Boden.

const FPS: = 30.0
const DOWN_TIME: = 1.7
const UP_TIME: = 1.2
const IDLE_TIME: = 8.0
const WARM_TIME: = 3.8
const FLOOR: = 0.012

static var lib: AnimationLibrary = null
static var seat: Array = []    # globale Knochenlagen der Sitzhaltung
static var shaped: = {}        # Netz -> Netz mit Sitz-Blendshape


static func _stand() -> Dictionary:
	return {
		"pelvis": Vector3(0, 0.9, -0.03), "tilt": 0.0, "lean": 0.03, "head": Vector2(0.0, 0.0), "shrug": 0.0,
		"foot_l": Vector3(0.14, 0.104, 0.02), "toe_l": Vector2(0.15, 0.0), "pole_l": Vector3(0.1, 0, 1),
		"foot_r": Vector3(-0.14, 0.104, -0.06), "toe_r": Vector2(-0.2, 0.0), "pole_r": Vector3(-0.1, 0, 1),
		"hand_l": Vector3(0.28, 0.9, 0.04), "hdir_l": Vector3(0.05, -1, 0.1), "hback_l": Vector3(1, 0, 0), "elbow_l": Vector3(0.4, 0, -1),
		"hand_r": Vector3(-0.28, 0.9, 0.04), "hdir_r": Vector3(-0.05, -1, 0.1), "hback_r": Vector3(-1, 0, 0), "elbow_r": Vector3(-0.4, 0, -1),
		"curl_l": 0.45, "curl_r": 0.45,
	}

static func _crouch() -> Dictionary:
	var p: = _stand()
	p.merge({
		"pelvis": Vector3(0, 0.62, -0.1), "lean": 0.5, "head": Vector2(0.0, -0.15),
		"foot_l": Vector3(0.17, 0.104, -0.05), "toe_l": Vector2(0.3, 0.0), "pole_l": Vector3(0.4, 0, 1),
		"foot_r": Vector3(-0.19, 0.104, 0.24), "toe_r": Vector2(-0.2, 0.0), "pole_r": Vector3(-0.2, 0.2, 1),
		"hand_l": Vector3(0.36, 0.55, 0.22), "hdir_l": Vector3(0, -0.8, 0.6), "hback_l": Vector3(0.6, 0.5, 0.5),
		"hand_r": Vector3(-0.2, 0.62, 0.34), "hdir_r": Vector3(0, -0.6, 1), "hback_r": Vector3(0, 1, 0.6),
	}, true)
	return p

static func _low() -> Dictionary:
	var p: = _stand()
	p.merge({
		"pelvis": Vector3(0, 0.33, -0.16), "tilt": -0.1, "lean": 0.42, "head": Vector2(0.0, -0.12),
		"foot_l": Vector3(0.1, 0.11, 0.14), "toe_l": Vector2(-0.6, 0.45), "pole_l": Vector3(1, 0.15, 0.4),
		"foot_r": Vector3(-0.19, 0.104, 0.33), "toe_r": Vector2(-0.15, 0.0), "pole_r": Vector3(-0.25, 1, 0.3),
		"hand_l": Vector3(0.52, 0.16, -0.02), "hdir_l": Vector3(0.3, -0.5, 1), "hback_l": Vector3(0, 1, 0.4), "elbow_l": Vector3(0.6, 0.2, -1),
		"hand_r": Vector3(-0.2, 0.55, 0.28), "hdir_r": Vector3(0, -0.6, 1), "hback_r": Vector3(0, 1, 0.6),
		"curl_l": 0.2,
	}, true)
	return p

static func _sit() -> Dictionary:
	var p: = _stand()
	p.merge({
		"pelvis": Vector3(0, 0.155, -0.1), "tilt": -0.2, "lean": 0.2, "head": Vector2(0.0, 0.04),
		"foot_l": Vector3(-0.03, 0.085, 0.25), "toe_l": Vector2(-1.25, 0.9), "pole_l": Vector3(1, 0.0, 0.3),
		"foot_r": Vector3(-0.2, 0.104, 0.35), "toe_r": Vector2(-0.15, 0.0), "pole_r": Vector3(-0.22, 1, 0.2),
		"hand_l": Vector3(0.27, 0.25, 0.1), "hdir_l": Vector3(-0.15, -0.35, 1), "hback_l": Vector3(0.15, 1, 0.2), "elbow_l": Vector3(1, 0.1, -0.7),
		"hand_r": Vector3(-0.17, 0.555, 0.25), "hdir_r": Vector3(0.15, -0.75, 0.7), "hback_r": Vector3(-0.1, 0.7, 0.75), "elbow_r": Vector3(-1, -0.3, -0.3),
		"curl_l": 0.3, "curl_r": 0.4,
	}, true)
	return p

# Weiche Kurve durch mehrere Schlüsselposen: keys = [[t, Pose], ...]
static func _sample(keys: Array, t: float) -> Dictionary:
	var i: = 0
	while i < keys.size() - 2 and t > keys[i + 1][0]:
		i += 1
	var a: Dictionary = keys[max(i - 1, 0)][1]
	var b: Dictionary = keys[i][1]
	var c: Dictionary = keys[i + 1][1]
	var d: Dictionary = keys[min(i + 2, keys.size() - 1)][1]
	var w: float = clamp((t - keys[i][0]) / (keys[i + 1][0] - keys[i][0]), 0.0, 1.0)
	var out: = {}
	for k in b:
		if b[k] is float:
			out[k] = lerpf(b[k], c[k], smoothstep(0.0, 1.0, w))
		else:
			# Catmull-Rom, gedämpft, damit nichts überschwingt
			var s: = w * w * (3.0 - 2.0 * w)
			var smooth_v = b[k].cubic_interpolate(c[k], a[k], d[k], w)
			out[k] = smooth_v.lerp(b[k].lerp(c[k], s), 0.6)
	return out


# Ruhehaltung zum Zeitpunkt t (Schleife über IDLE_TIME): Atmen, Blick zum Feuer
static func _idle(t: float) -> Dictionary:
	var p: = _sit()
	var br: = sin(t / IDLE_TIME * TAU * 2.0)
	var br1: = 0.5 - 0.5 * cos(t / IDLE_TIME * TAU * 2.0)
	p.lean += br * 0.018
	p.shrug = br1 * 0.022
	p.pelvis.y += br1 * 0.002
	# Körper sitzt leicht zur Kamera gedreht, der Kopf schaut gemächlich zum Feuer
	var look: float = smoothstep(1.2, 2.8, t) - smoothstep(5.4, 7.2, t)
	p.head = Vector2(-0.3 * look, 0.04 + 0.1 * look - br * 0.012)
	p.hand_r += Vector3(0, br * 0.004, 0)
	p.hand_l += Vector3(0, br1 * 0.004, 0)
	return p

# Gelegentliche Geste: die linke Hand zum Feuer strecken und wärmen
static func _warm(t: float) -> Dictionary:
	var p: = _idle(0.0)
	var w: float = smoothstep(0.0, 1.1, t) - smoothstep(WARM_TIME - 1.1, WARM_TIME, t)
	var br: = sin(t / WARM_TIME * TAU)
	var rub: = sin(t * 5.0) * smoothstep(1.1, 1.6, t) * (1.0 - smoothstep(2.2, 2.7, t))
	p.lean += 0.16 * w + br * 0.012
	p.head = Vector2(-0.18 * w, 0.04 + 0.1 * w)
	var goal: = Vector3(0.1 + rub * 0.012, 0.56 + rub * 0.01, 0.45)
	p.hand_l = p.hand_l.lerp(goal, w) + Vector3(0.07, 0.04, 0) * sin(w * PI)
	p.hdir_l = p.hdir_l.lerp(Vector3(-0.2, 0.35, 1), w)
	p.hback_l = p.hback_l.lerp(Vector3(0.1, 1, -0.45), w)
	p.elbow_l = p.elbow_l.lerp(Vector3(1, -0.7, -0.2), w)
	p.curl_l = lerpf(p.curl_l, 0.06, w)
	return p


static func _frame(d: Vector3, pole: Vector3) -> Basis:
	var x: = d.normalized()
	var y: = pole - x * pole.dot(x)
	if y.length() < 0.001:
		y = x.cross(Vector3.RIGHT)
	y = y.normalized()
	return Basis(x, y, x.cross(y))

# Zwei-Knochen-IK: liefert [Gelenk, erreichbarer Endpunkt]
static func _ik(root: Vector3, goal: Vector3, l1: float, l2: float, pole: Vector3, min_y: float) -> Array:
	var to: = goal - root
	var d: float = clamp(to.length(), abs(l1 - l2) + 0.01, l1 + l2 - 0.002)
	var x: = to.normalized()
	var a: = (d * d + l1 * l1 - l2 * l2) / (2.0 * d)
	var h: = sqrt(max(0.0, l1 * l1 - a * a))
	var mid: = root + x * a
	var p: = pole.normalized()
	var joint: = mid
	for i in 12:
		var y: = (p - x * p.dot(x)).normalized()
		joint = mid + y * h
		if joint.y >= min_y:
			break
		p = (p + Vector3.UP * 0.25).normalized()
	return [joint, root + x * d]


# Löst eine Pose auf und liefert die globalen Knochenlagen
static func solve(sk: Skeleton3D, p: Dictionary) -> Array:
	var n: = sk.get_bone_count()
	var rest: = []
	var glob: = []
	rest.resize(n)
	glob.resize(n)
	for i in n:
		rest[i] = sk.get_bone_global_rest(i)
	var id: = {}
	for i in n:
		id[sk.get_bone_name(i)] = i
	var rx: = func(a: float) -> Basis: return Basis(Vector3.RIGHT, a)
	var spine: float = p.tilt
	var turned: = {"pelvis": rx.call(p.tilt)}
	for b in ["spine_01", "spine_02", "spine_03"]:
		spine += p.lean / 3.0 + (p.tilt * -1.0) / 3.0
		turned[b] = rx.call(spine)
	var chest: Basis = turned.spine_03
	turned["neck_01"] = Basis(Vector3.UP, p.head.x * 0.45) * rx.call(spine * 0.5 + p.head.y * 0.45)
	turned["Head"] = Basis(Vector3.UP, p.head.x) * rx.call(p.head.y)
	for s in ["l", "r"]:
		var sg: = 1.0 if s == "l" else -1.0
		turned["clavicle_" + s] = chest * Basis(Vector3.BACK, p.shrug * sg)
		var toe: Vector2 = p["toe_" + s]
		turned["foot_" + s] = Basis(Vector3.UP, toe.x) * Basis(Vector3.BACK, toe.y * sg)
	var fixed: = {}   # globale Basis, von der IK vorgegeben
	for i in n:
		var name: = sk.get_bone_name(i)
		var par: = sk.get_bone_parent(i)
		if par < 0:
			glob[i] = rest[i]
			continue
		var local: Transform3D = rest[par].affine_inverse() * rest[i]
		var t: Transform3D = glob[par] * local
		if name == "pelvis":
			t.origin = p.pelvis
		if turned.has(name):
			t.basis = turned[name] * rest[i].basis
		elif fixed.has(name):
			t.basis = fixed[name]
		elif name.begins_with("index_") or name.begins_with("middle_") or name.begins_with("ring_") or name.begins_with("pinky_"):
			var sg: = 1.0 if name.ends_with("_r") else -1.0
			var curl: float = p["curl_r" if sg > 0 else "curl_l"]
			var axis: Vector3 = (rest[i].basis.inverse() * Vector3.BACK).normalized()
			t.basis = t.basis * Basis(axis, curl * sg * (0.6 if name.contains("_01_") else 1.0))
		glob[i] = t
		if name.begins_with("thigh_") or name.begins_with("upperarm_"):
			var s: = name.right(1)
			var leg: = name.begins_with("thigh_")
			var mid: int = id[("calf_" if leg else "lowerarm_") + s]
			var tip: int = id[("foot_" if leg else "hand_") + s]
			var l1: float = rest[i].origin.distance_to(rest[mid].origin)
			var l2: float = rest[mid].origin.distance_to(rest[tip].origin)
			var goal: Vector3 = p[("foot_" if leg else "hand_") + s]
			var pole: Vector3 = p[("pole_" if leg else "elbow_") + s]
			if leg:
				goal.y = max(goal.y, 0.075)
			var r: = _ik(t.origin, goal, l1, l2, pole, 0.085 if leg else 0.05)
			var rest_pole: = Vector3.BACK if leg else Vector3.FORWARD  # Knie vorn (+Z), Ellbogen hinten
			var d1: Vector3 = rest[mid].origin - rest[i].origin
			var d2: Vector3 = rest[tip].origin - rest[mid].origin
			var j: Vector3 = r[0]
			var e: Vector3 = r[1]
			# Beugerichtung = Lot des Gelenks auf die Strecke Wurzel -> Ende
			var x: Vector3 = (e - t.origin).normalized()
			var bend: Vector3 = (j - t.origin) - x * (j - t.origin).dot(x)
			if bend.length() < 0.02:
				bend = pole
			glob[i].basis = _frame(j - t.origin, bend) * _frame(d1, rest_pole).inverse() * rest[i].basis
			fixed[sk.get_bone_name(mid)] = _frame(e - j, bend) * _frame(d2, rest_pole).inverse() * rest[mid].basis
			if not leg:
				var hd: Vector3 = p["hdir_" + s]
				var back: Vector3 = p["hback_" + s]
				var rd: = Vector3(1 if s == "l" else -1, 0, 0)
				fixed["hand_" + s] = _frame(hd, back) * _frame(rd, Vector3.UP).inverse() * rest[tip].basis
	return glob


static func _bake(sk: Skeleton3D, path: String, length: float, loop: bool, pose: Callable) -> Animation:
	var a: = Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks: = []
	for i in sk.get_bone_count():
		var tr: = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr, NodePath("%s:%s" % [path, sk.get_bone_name(i)]))
		tracks.append(tr)
	var pel: = sk.find_bone("pelvis")
	var ptr: = a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(ptr, NodePath("%s:pelvis" % path))
	var frames: = int(ceil(length * FPS))
	for f in frames + 1:
		var t: = minf(length, f / FPS)
		var glob: = solve(sk, pose.call(t))
		for i in sk.get_bone_count():
			var par: = sk.get_bone_parent(i)
			var local: Transform3D = glob[i] if par < 0 else glob[par].affine_inverse() * glob[i]
			a.rotation_track_insert_key(tracks[i], t, local.basis.orthonormalized().get_rotation_quaternion())
			if i == pel:
				a.position_track_insert_key(ptr, t, local.origin)
	return a


static func library(rig: Rig) -> AnimationLibrary:
	if lib:
		return lib
	var sk: = rig.skel
	var base: = Lib.animations().get_animation("Sword_Idle")
	var path: = String(base.track_get_path(0).get_concatenated_names())
	lib = AnimationLibrary.new()
	var down: = [[0.0, _stand()], [0.5, _crouch()], [1.0, _low()], [DOWN_TIME, _idle(0.0)]]
	lib.add_animation("down", _bake(sk, path, DOWN_TIME, false, func(t): return _sample(down, t)))
	var up: = [[0.0, _sit()], [0.42, _low()], [0.78, _crouch()], [UP_TIME, _stand()]]
	lib.add_animation("up", _bake(sk, path, UP_TIME, false, func(t): return _sample(up, t)))
	lib.add_animation("idle", _bake(sk, path, IDLE_TIME, true, func(t): return _idle(t)))
	lib.add_animation("warm", _bake(sk, path, WARM_TIME, false, func(t): return _warm(t)))
	seat = solve(sk, _idle(0.0))
	return lib


# Kopie des Rüstungsnetzes mit Blendshape "sit": in der Sitzhaltung liegt kein Punkt unter
# dem Boden, Umhänge und Röcke legen sich flach aus. Die Materialien bleiben unverändert.
static func floor_mesh(mi: MeshInstance3D, sk: Skeleton3D, key: String) -> ArrayMesh:
	var src: = mi.mesh
	if shaped.has(src):
		return shaped[src]
	var cape: = key.begins_with("cape") or key.begins_with("mantle")
	var skirt: = key.begins_with("skirt")
	# Gürtel und kurze Röcke hängen beim Sitzen am Becken, sonst spannen sich Stoffbahnen zwischen den Knien
	var hang: = (skirt and key != "skirt_long") or key.begins_with("belt")
	var skin: = mi.skin
	var xf: = []
	var drape: = []
	for i in skin.get_bind_count():
		var bn: = String(skin.get_bind_name(i))
		var bi: int = sk.find_bone(bn) if bn != "" else skin.get_bind_bone(i)
		xf.append(seat[bi] * skin.get_bind_pose(i))
		var bone: = sk.get_bone_name(bi)
		if hang and (bone.begins_with("thigh") or bone.begins_with("calf")):
			var pel: = sk.find_bone("pelvis")
			drape.append(seat[pel] * sk.get_bone_global_rest(pel).affine_inverse())
		else:
			drape.append(xf[i])
	var out: = ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	out.add_blend_shape("sit")
	for s in src.get_surface_count():
		var arr: = src.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones = arr[Mesh.ARRAY_BONES]
		var weights = arr[Mesh.ARRAY_WEIGHTS]
		var normals = arr[Mesh.ARRAY_NORMAL]
		var per: int = bones.size() / verts.size()
		var moved: = verts.duplicate()
		var new_normals = normals.duplicate()
		for v in verts.size():
			var x: = Vector3.ZERO
			var y: = Vector3.ZERO
			var z: = Vector3.ZERO
			var o: = Vector3.ZERO
			var sum: = 0.0
			var hung: = Vector3.ZERO
			for j in per:
				var w: float = weights[v * per + j]
				if w <= 0.0:
					continue
				var t: Transform3D = xf[bones[v * per + j]]
				x += t.basis.x * w
				y += t.basis.y * w
				z += t.basis.z * w
				o += t.origin * w
				sum += w
				hung += (drape[bones[v * per + j]] * verts[v]) * w
			if sum <= 0.0:
				continue
			var m: = Transform3D(Basis(x / sum, y / sum, z / sum), o / sum)
			var at: Vector3 = hung / sum if hang else m * verts[v]
			if abs(m.basis.determinant()) < 0.05 or (at.y >= FLOOR and at.is_equal_approx(m * verts[v])):
				continue
			var under: = maxf(0.0, FLOOR - at.y)
			# Falten, damit ausgelegter Stoff nicht wie eine flache Platte liegt
			at.y = maxf(at.y, FLOOR)
			if (cape or skirt) and under > 0.0:
				var fold: = 0.5 + 0.5 * sin(at.x * 26.0 + sin(at.z * 11.0) * 2.0)
				at.y += (0.006 + 0.04 * fold * fold) * minf(under * 5.0, 1.0) + minf(under, 0.4) * 0.02
			if cape:
				at.z -= minf(under, 0.3) * 0.55 + maxf(0.0, under - 0.3) * 0.2
				at.x *= 1.0 + minf(under, 0.4) * 0.08
			elif skirt:
				var flat: = Vector2(at.x, at.z - seat[1].origin.z)
				flat += flat.normalized() * under * 0.45
				at.x = flat.x
				at.z = flat.y + seat[1].origin.z
			var inv: = m.affine_inverse()
			moved[v] = inv * at
			if new_normals != null and (cape or skirt):
				new_normals[v] = (inv.basis * Vector3.UP).normalized()
		var blend: = []
		blend.resize(Mesh.ARRAY_MAX)
		blend[Mesh.ARRAY_VERTEX] = moved
		blend[Mesh.ARRAY_NORMAL] = new_normals
		blend[Mesh.ARRAY_TANGENT] = arr[Mesh.ARRAY_TANGENT]
		var flags: = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [blend], {}, flags)
		out.surface_set_material(s, src.surface_get_material(s))
	shaped[src] = out
	return out
