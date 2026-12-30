class_name BloodBody

# Blut an Figuren: Ruestung und Koerper werden bei Treffern dunkelrot getoent und
# bekommen Blutspritzer, die an der getroffenen Knochenposition kleben und der Animation folgen.

const BLOOD_COL: = Color(0.26, 0.02, 0.016)
const MAX_SPLATS: = 8
const SPLAT_TEX: = ["blood_splat_1.png", "blood_splat_2.png", "blood_splat_3.png", "blood_spray.png"]
# Tonstaerke je Blutmenge (0 = wenig, 1 = mittel, 2 = viel)
const TINT_K: = [0.5, 0.8, 1.0]
const TINT_CAP: = [0.4, 0.62, 0.74]
# Maximale Zahl der Blutspritzer je Figur (wenig, mittel, viel)
const SPLAT_CAP: = [5, 9, 14]
# Knochen, an denen Spritzer haengen duerfen, mit ungefaehrem Abstand zur Koerperoberflaeche
const ATTACH_BONES: = {"pelvis": 0.19, "spine_01": 0.19, "spine_02": 0.2, "spine_03": 0.21, "neck_01": 0.11, "Head": 0.145, 
	"clavicle_l": 0.16, "clavicle_r": 0.16, "upperarm_l": 0.105, "upperarm_r": 0.105, "lowerarm_l": 0.085, "lowerarm_r": 0.085, 
	"thigh_l": 0.13, "thigh_r": 0.13, "calf_l": 0.095, "calf_r": 0.095}

static var _mats: = {}


static func level() -> int:
	return clampi(int(G.cfg.get("blood", 1)), 0, 2)


# Blut-Textur laden (mit Fallback, damit nichts weiss bleibt)
static func _tex(tex: String) -> Dictionary:
	if _mats.has("tex|" + tex):
		return _mats["tex|" + tex]
	var path = "res://assets/tex/" + tex
	var out = {}
	if ResourceLoader.exists(path):
		var t = load(path)
		if t != null:
			out = {"tex": t, "tint": Color(1, 1, 1, 1)}
	if out.is_empty() and FileAccess.file_exists(path):
		var img = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			out = {"tex": ImageTexture.create_from_image(img), "tint": Color(1, 1, 1, 1)}
	if out.is_empty():
		out = {"tex": Lib.tex("gore.png"), "tint": Color(0.55, 0.03, 0.035, 1.0)}
	_mats["tex|" + tex] = out
	return out


static func _splat_mat(tex: String) -> StandardMaterial3D:
	var k = "splat|" + tex
	if _mats.has(k):
		return _mats[k]
	var bt = _tex(tex)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.albedo_texture = bt.tex
	m.albedo_color = bt.tint * Color(1.0, 1.0, 1.0, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	_mats[k] = m
	return m


static func _root(actor: Node3D) -> Node3D:
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		return null
	var r = actor.get("rig")
	if r != null and is_instance_valid(r) and r is Node3D and r.is_inside_tree():
		return r
	return actor


# Alle sichtbaren Meshes der Figur sammeln (ohne Waffe und Schild)
static func _meshes(actor: Node3D, root: Node3D) -> Array:
	var out: Array = []
	var skip: Array = []
	for k in ["weapon", "shield", "flask"]:
		var n = root.get(k)
		if n != null and is_instance_valid(n) and n is Node:
			skip.append(n)
	for m in root.find_children("*", "MeshInstance3D", true, false):
		if not m is MeshInstance3D or not m.visible or m.mesh == null:
			continue
		var skipped: bool = false
		for s in skip:
			if s == m or s.is_ancestor_of(m):
				skipped = true
				break
		if not skipped:
			out.append(m)
	return out


# Materialien einmalig duplizieren und die Originale fuer clear() merken
static func _prepare(actor: Node3D, root: Node3D) -> void:
	if actor.has_meta("bb_entries"):
		return
	var entries: Array = []
	for mi in _meshes(actor, root):
		var mesh = mi.mesh
		if mesh == null:
			continue
		# Ein Material fuer alle Flaechen (material_override)
		if mi.material_override != null:
			if mi.material_override is BaseMaterial3D:
				var src: BaseMaterial3D = mi.material_override
				var dup: BaseMaterial3D = src.duplicate()
				entries.append({"mi": mi, "surf": -1, "mat": dup, "base": src.albedo_color, "orig": src})
				mi.material_override = dup
			continue
		for i in mesh.get_surface_count():
			var cur: Material = mi.get_surface_override_material(i)
			if cur == null:
				cur = mesh.surface_get_material(i)
			if cur == null or not cur is BaseMaterial3D:
				continue
			var src2: BaseMaterial3D = cur
			var dup2: BaseMaterial3D = src2.duplicate()
			entries.append({"mi": mi, "surf": i, "mat": dup2, "base": src2.albedo_color, "orig": cur, "had_override": mi.get_surface_override_material(i) != null, "base_m": src2.metallic, "base_r": src2.roughness})
			mi.set_surface_override_material(i, dup2)
	actor.set_meta("bb_entries", entries)
	if not actor.has_meta("blood_amt"):
		actor.set_meta("blood_amt", 0.0)


static func _apply_tint(actor: Node3D, lv: int) -> void:
	if not actor.has_meta("bb_entries"):
		return
	var entries = actor.get_meta("bb_entries")
	var amt: float = clampf(float(actor.get_meta("blood_amt", 0.0)), 0.0, 1.0)
	var k: float = clampf(amt * TINT_K[lv], 0.0, TINT_CAP[lv])
	for e in entries:
		var mi = e.mi
		if not is_instance_valid(mi) or e.mat == null:
			continue
		var base: Color = e.base
		var c: Color = base.lerp(BLOOD_COL, k)
		c.a = base.a
		e.mat.albedo_color = c
		# Blut ist matt und nicht metallisch: Stahl und Kettenhemd verlieren ihren Glanz
		if e.has("base_m"):
			var kk: float = clampf(k * 1.6, 0.0, 1.0)
			e.mat.metallic = lerpf(float(e.base_m), 0.05, kk)
			e.mat.roughness = lerpf(float(e.base_r), 0.78, kk)


# Naechsten Knochen zur Trefferstelle finden, Punkt auf die Koerperoberflaeche legen und Anhaenger bauen
static func _bone_attach(root: Node3D, hit_world: Vector3, normal_world: Vector3, reach: float = 1.0) -> Dictionary:
	var skel = root.get("skel")
	if skel == null or not is_instance_valid(skel) or not skel is Skeleton3D:
		return {"parent": root, "local": root.to_local(hit_world), "basis": _basis_for(root.global_basis, normal_world)}
	var sk: Skeleton3D = skel
	var inv: Transform3D = sk.global_transform.affine_inverse()
	var local_hit: Vector3 = inv * hit_world
	var out_local: Vector3 = (inv.basis * normal_world).normalized()
	var best: int = -1
	var best_d: float = 1e20
	for i in sk.get_bone_count():
		var bn: String = String(sk.get_bone_name(i))
		if not ATTACH_BONES.has(bn):
			continue
		var d: float = sk.get_bone_global_pose(i).origin.distance_squared_to(local_hit)
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		return {"parent": root, "local": root.to_local(hit_world), "basis": _basis_for(root.global_basis, normal_world)}
	var bone_pose: Transform3D = sk.get_bone_global_pose(best)
	var b_origin: Vector3 = bone_pose.origin
	var r_lim: float = float(ATTACH_BONES[String(sk.get_bone_name(best))]) * reach
	# Vom Knochen nach aussen zur Trefferstelle; bei Treffern tief im Koerper in Schlagrichtung.
	# Ein Teil Schlagrichtung bleibt drin, damit Spritzer nicht seitlich neben dem Knochen schweben.
	var radial: Vector3 = local_hit - b_origin
	if radial.length() < r_lim * 0.8:
		radial = out_local
	else:
		radial = (radial.normalized() * 0.3 + out_local * 0.7).normalized()
	# Auf die ungefaehre Oberflaeche setzen, nicht in die Luft oder ins Modell
	var anchor: Vector3 = b_origin + radial * r_lim * randf_range(0.9, 1.06)
	var world_n: Vector3 = (sk.global_basis.orthonormalized() * radial).normalized()
	var b_local: Vector3 = bone_pose.affine_inverse() * anchor
	var b_basis: Basis = _basis_for(sk.global_basis, world_n)
	var bone_basis: Basis = bone_pose.basis.orthonormalized()
	return {"skel": sk, "bone": sk.get_bone_name(best), "local": b_local, "basis": bone_basis.inverse() * b_basis}


# Brustpanzer und Helm des Spielers stehen weiter vor als der nackte Koerper
static func _reach(actor: Node3D, root: Node3D) -> float:
	if actor.is_in_group("player") or (root.get_parent() != null and root.get_parent().is_in_group("player")):
		return 1.32
	return 1.0


static func _basis_for(parent_basis: Basis, normal_world: Vector3) -> Basis:
	var n: Vector3 = normal_world
	if n.length() < 0.01:
		n = Vector3(0, 0, 1)
	n = n.normalized()
	# Normal in den lokalen Raum der Figur drehen
	var pn: Basis = parent_basis.orthonormalized()
	var local_n: Vector3 = (pn.inverse() * n).normalized()
	var up: Vector3 = Vector3.UP if absf(local_n.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var x: Vector3 = up.cross(local_n).normalized()
	var y: Vector3 = local_n.cross(x).normalized()
	return Basis(x, y, local_n)


static func _add_splat(actor: Node3D, root: Node3D, hit_world: Vector3, out_normal: Vector3, strength: float, lv: int) -> void:
	var info: Dictionary = _bone_attach(root, hit_world, out_normal, _reach(actor, root))
	var mi: MeshInstance3D = MeshInstance3D.new()
	var q: QuadMesh = QuadMesh.new()
	var s: float = randf_range(0.17, 0.3) * (1.0 + 0.15 * float(lv - 1)) * clampf(0.85 + 0.25 * strength, 0.8, 1.4)
	q.size = Vector2(s, s)
	mi.mesh = q
	mi.material_override = _splat_mat(SPLAT_TEX[randi() % SPLAT_TEX.size()])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("bb_splat", true)
	var attach: Node3D
	if info.has("skel"):
		# BoneAttachment3D folgt nur dem Knochen und ignoriert eigene Transforms.
		# Der Spritzer selbst sitzt deshalb versetzt am Anhaenger.
		var ba: BoneAttachment3D = BoneAttachment3D.new()
		info.skel.add_child(ba)
		ba.bone_name = info.bone
		var bn: String = String(info.bone)
		if bn == "":
			return
		attach = ba
		var pb: Basis = info.basis.orthonormalized().rotated(Vector3(0, 0, 1), randf_range(-PI, PI))
		mi.transform = Transform3D(pb, info.local + info.basis.z * 0.025)
		attach.add_child(mi)
	else:
		root.add_child(mi)
		mi.transform = Transform3D(info.basis, info.local + info.basis.z * 0.025)
		mi.rotate_object_local(Vector3(0, 0, 1), randf_range(-PI, PI))
		attach = mi
	var splats: Array = actor.get_meta("bb_splats") if actor.has_meta("bb_splats") else []
	splats = splats.filter(func(x): return is_instance_valid(x))
	splats.append(attach)
	var cap: int = SPLAT_CAP[lv]
	while splats.size() > cap:
		var old = splats.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	actor.set_meta("bb_splats", splats)


static func apply_hit(actor: Node3D, hit_world_pos: Vector3, dir: Vector3, strength: float = 1.0) -> void:
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	var root: Node3D = _root(actor)
	if root == null:
		return
	var lv: int = level()
	var d: Vector3 = dir
	if d.length() < 0.01:
		# ohne Richtung: von der Trefferstelle nach aussen
		d = hit_world_pos - root.global_position
	d = d.normalized()
	_prepare(actor, root)
	var add: float = 0.22 * strength * (1.25 if lv == 2 else 1.0)
	var amt: float = clampf(float(actor.get_meta("blood_amt", 0.0)) + add, 0.0, 1.0)
	actor.set_meta("blood_amt", amt)
	_apply_tint(actor, lv)
	# d zeigt in die Figur hinein; die Oberflaeche schaut zum Angreifer
	var out_n: Vector3 = -d
	var surf: Vector3 = hit_world_pos + out_n * 0.06
	# Mehrere Spritzer je Treffer, locker um die Trefferstelle verteilt
	var count: int = 3 if lv >= 2 else 2
	for i in count:
		var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-0.11, 0.11), randf_range(-0.14, 0.14), randf_range(-0.09, 0.09))
		_add_splat(actor, root, surf + off, out_n, strength * (1.0 if i == 0 else 0.8), lv)


# ---------------------------------------------------------------- Waffe

# Wie lange Blut auf der Waffe sichtbar bleibt, bevor es sich langsam abwaescht
const WEAPON_HOLD: = 8.0
const WEAPON_FADE: = 14.0
const WEAPON_CAP: = [0.35, 0.55, 0.7]

static func _weapon_meshes(actor: Node3D) -> Array:
	var root = _root(actor)
	if root == null:
		return []
	var w = root.get("weapon")
	if w == null or not is_instance_valid(w) or not w is Node3D:
		return []
	var out: Array = []
	for m in w.find_children("*", "MeshInstance3D", true, false):
		if m is MeshInstance3D and m.mesh != null:
			out.append(m)
	return out


static func _prepare_weapon(actor: Node3D) -> void:
	if actor.has_meta("bw_entries"):
		return
	var entries: Array = []
	for mi in _weapon_meshes(actor):
		var mesh = mi.mesh
		if mesh == null:
			continue
		if mi.material_override != null:
			if mi.material_override is BaseMaterial3D:
				var src: BaseMaterial3D = mi.material_override
				var dup: BaseMaterial3D = src.duplicate()
				dup.resource_name = "bw_dup"
				entries.append({"mi": mi, "surf": -1, "mat": dup, "base": src.albedo_color, "orig": src})
				mi.material_override = dup
			continue
		for i in mesh.get_surface_count():
			var cur: Material = mi.get_surface_override_material(i)
			if cur == null:
				cur = mesh.surface_get_material(i)
			if cur == null or not cur is BaseMaterial3D:
				continue
			var src2: BaseMaterial3D = cur
			if String(src2.resource_name) == "bw_dup":
				continue
			var dup2: BaseMaterial3D = src2.duplicate()
			dup2.resource_name = "bw_dup"
			entries.append({"mi": mi, "surf": i, "mat": dup2, "base": src2.albedo_color, "orig": cur, "had_override": mi.get_surface_override_material(i) != null})
			mi.set_surface_override_material(i, dup2)
	actor.set_meta("bw_entries", entries)
	if not actor.has_meta("weapon_blood"):
		actor.set_meta("weapon_blood", 0.0)


static func _weapon_tint(actor: Node3D, k: float) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if not actor.has_meta("bw_entries"):
		return
	var entries = actor.get_meta("bw_entries")
	for e in entries:
		var mi = e.mi
		if not is_instance_valid(mi) or e.mat == null:
			continue
		var base: Color = e.base
		var c: Color = base.lerp(BLOOD_COL, clampf(k, 0.0, 1.0))
		c.a = base.a
		e.mat.albedo_color = c


static func _clear_weapon(actor: Node3D) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if actor.has_meta("bw_tw"):
		var tw = actor.get_meta("bw_tw")
		if tw != null and tw is Tween and tw.is_valid():
			tw.kill()
		actor.remove_meta("bw_tw")
	if actor.has_meta("bw_entries"):
		for e in actor.get_meta("bw_entries"):
			var mi = e.mi
			if not is_instance_valid(mi):
				continue
			if e.surf == -1:
				mi.material_override = e.orig
			elif e.get("had_override", false):
				mi.set_surface_override_material(e.surf, e.orig)
			else:
				mi.set_surface_override_material(e.surf, null)
		actor.remove_meta("bw_entries")
	actor.remove_meta("bw_node")
	actor.set_meta("weapon_blood", 0.0)


# Waffe des Angreifers blutig machen; das Blut bleibt einige Sekunden und waescht sich langsam ab.
static func apply_weapon(actor: Node3D, strength: float = 1.0) -> void:
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	var root = _root(actor)
	if root == null:
		return
	var w = root.get("weapon")
	if w == null or not is_instance_valid(w) or not w is Node3D:
		return
	# Neue Waffe (z. B. nach Waffenwechsel): alte Eintraege verwerfen
	if actor.has_meta("bw_node") and actor.get_meta("bw_node") != w:
		_clear_weapon(actor)
	if not actor.has_meta("bw_node"):
		actor.set_meta("bw_node", w)
	_prepare_weapon(actor)
	var lv: int = level()
	var add: float = 0.3 * strength * (1.25 if lv == 2 else 1.0)
	var amt: float = clampf(float(actor.get_meta("weapon_blood", 0.0)) + add, 0.0, 1.0)
	actor.set_meta("weapon_blood", amt)
	var k: float = clampf(amt * [0.5, 0.75, 0.95][lv], 0.0, WEAPON_CAP[lv])
	_weapon_tint(actor, k)
	if actor.has_meta("bw_tw"):
		var old = actor.get_meta("bw_tw")
		if old != null and old is Tween and old.is_valid():
			old.kill()
	var tw = w.create_tween()
	tw.tween_interval(WEAPON_HOLD)
	tw.tween_method(func(v: float): _weapon_tint(actor, v), k, 0.0, WEAPON_FADE)
	tw.tween_callback(func(): _clear_weapon_tint_only(actor))
	actor.set_meta("bw_tw", tw)


static func _clear_weapon_tint_only(actor: Node3D) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	actor.set_meta("weapon_blood", 0.0)
	actor.remove_meta("bw_tw")


static func clear(actor: Node3D) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	_clear_weapon(actor)
	if actor.has_meta("bb_entries"):
		for e in actor.get_meta("bb_entries"):
			var mi = e.mi
			if not is_instance_valid(mi):
				continue
			if e.surf == -1:
				mi.material_override = e.orig
			elif e.get("had_override", false):
				mi.set_surface_override_material(e.surf, e.orig)
			else:
				mi.set_surface_override_material(e.surf, null)
		actor.remove_meta("bb_entries")
	if actor.has_meta("bb_splats"):
		for s in actor.get_meta("bb_splats"):
			if is_instance_valid(s):
				s.queue_free()
		actor.remove_meta("bb_splats")
	actor.set_meta("blood_amt", 0.0)
