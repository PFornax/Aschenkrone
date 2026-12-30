class_name BloodBody

# Blut an Figuren: Ruestung und Koerper werden bei Treffern dunkelrot getoent und
# bekommen nasse Blut-Decals, die grossflaechig auf das Modell projiziert werden,
# an der getroffenen Knochenposition kleben und der Animation folgen.

const BLOOD_COL: = Color(0.26, 0.02, 0.016)
const MAX_SPLATS: = 8
# Blut-Texturen fuer die Decals auf der Figur (dieselben wie am Boden)
const DECAL_TEX: = ["blood_pool.png", "blood_splat_1.png", "blood_splat_2.png", "blood_splat_3.png", "blood_spray.png"]
# Texturen mit klarer Spritzrichtung (+X der Textur); sie werden entlang der Schlagrichtung gedreht
const DIR_TEX: = ["blood_splat_3.png", "blood_spray.png"]
# Tonstaerke je Blutmenge (0 = wenig, 1 = mittel, 2 = viel)
const TINT_K: = [0.55, 0.85, 1.0]
const TINT_CAP: = [0.45, 0.68, 0.82]
# Maximale Zahl der Blut-Decals je Figur (wenig, mittel, viel)
const SPLAT_CAP: = [6, 10, 14]
# Knochen, an denen Spritzer haengen duerfen, mit ungefaehrem Abstand zur Koerperoberflaeche
const ATTACH_BONES: = {"pelvis": 0.19, "spine_01": 0.19, "spine_02": 0.2, "spine_03": 0.21, "neck_01": 0.11, "Head": 0.145, 
	"clavicle_l": 0.16, "clavicle_r": 0.16, "upperarm_l": 0.105, "upperarm_r": 0.105, "lowerarm_l": 0.085, "lowerarm_r": 0.085, 
	"thigh_l": 0.13, "thigh_r": 0.13, "calf_l": 0.095, "calf_r": 0.095}

static var _mats: = {}


# Decal, das sich selbst fest an einen Knochen setzt und dabei immer den Knochenstand
# desselben Bildes nimmt. Ein BoneAttachment3D aktualisiert seinen Transform erst nach
# dem Skelett und haengt dadurch ein Bild hinterher; dadurch rutschten die Blutflecken
# beim Laufen und Drehen ueber die Figur. Hier folgt das Decal starr dem Knochen.
class BodyDecal extends Decal:
	var skel: Skeleton3D = null
	var bone_idx: int = -1
	var bone_local: Transform3D = Transform3D.IDENTITY

	func _process(_delta: float) -> void:
		if skel == null or not is_instance_valid(skel) or bone_idx < 0 or bone_idx >= skel.get_bone_count():
			return
		global_transform = skel.global_transform * skel.get_bone_global_pose(bone_idx) * bone_local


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


# Nasses Blut-Decall: projiziert die Textur auf das Modell, glaenzt ueber die ORM-Textur
static func _new_decal(tex: String, s: float, thick: float) -> BodyDecal:
	var dec = BodyDecal.new()
	var bt = _tex(tex)
	dec.texture_albedo = bt.tex
	var orm = _tex("blood_orm.png")
	if orm.tex != null:
		dec.texture_orm = orm.tex
	dec.size = Vector3(s, thick, s)
	dec.albedo_mix = 1.0
	dec.upper_fade = 0.25
	dec.lower_fade = 0.25
	dec.normal_fade = 0.2
	if "modulate" in dec:
		dec.modulate = Color(bt.tint.r, bt.tint.g, bt.tint.b, 1.0)
	return dec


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
static func _bone_attach(root: Node3D, hit_world: Vector3, normal_world: Vector3, flow_world: Vector3, roll: float, directional: bool, reach: float = 1.0) -> Dictionary:
	var wb: Basis = _world_basis(normal_world, flow_world, roll, directional)
	var skel = root.get("skel")
	if skel == null or not is_instance_valid(skel) or not skel is Skeleton3D:
		return {"parent": root, "local": root.to_local(hit_world), "basis": root.global_transform.basis.orthonormalized().inverse() * wb}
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
		return {"parent": root, "local": root.to_local(hit_world), "basis": root.global_transform.basis.orthonormalized().inverse() * wb}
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
	var b_local: Vector3 = bone_pose.affine_inverse() * anchor
	var bone_global: Transform3D = sk.global_transform * bone_pose
	return {"skel": sk, "bone": sk.get_bone_name(best), "bone_idx": best, "local": b_local, "basis": bone_global.basis.orthonormalized().inverse() * wb}


# Brustpanzer und Helm des Spielers stehen weiter vor als der nackte Koerper
static func _reach(actor: Node3D, root: Node3D) -> float:
	if actor.is_in_group("player") or (root.get_parent() != null and root.get_parent().is_in_group("player")):
		return 1.32
	return 1.0


# Welt-Basis fuer das Decal: Y ist die Projektionsachse (zeigt nach aussen), X zeigt bei
# gerichteten Texturen in die Schlagrichtung (auf die Oberflaeche projiziert).
static func _world_basis(normal_world: Vector3, flow_world: Vector3, roll: float, directional: bool) -> Basis:
	var n: Vector3 = normal_world
	if n.length() < 0.01:
		n = Vector3(0, 0, 1)
	n = n.normalized()
	var flow: Vector3 = flow_world - n * flow_world.dot(n)
	var x: Vector3
	if directional and flow.length() > 0.05:
		x = flow.normalized()
	else:
		var up: Vector3 = Vector3.UP if absf(n.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
		x = up.cross(n).normalized()
	var z: Vector3 = x.cross(n).normalized()
	var b: Basis = Basis(x, n, z).orthonormalized()
	if absf(roll) > 0.0001:
		b = b.rotated(n, roll)
	return b


# Textur passend zur Blutmenge: frueh kleine Spritzer, spaeter grosse Flaechen und Pfuetzen
static func _pick_tex(amt: float) -> String:
	var r: float = randf()
	if amt > 0.35 and r < 0.32:
		return "blood_pool.png"
	if r < 0.66:
		return ["blood_splat_1.png", "blood_splat_2.png"][randi() % 2]
	if r < 0.86:
		return "blood_splat_3.png"
	return "blood_spray.png"


static func _add_decal(actor: Node3D, root: Node3D, hit_world: Vector3, out_normal: Vector3, flow_dir: Vector3, strength: float, amt: float, lv: int) -> void:
	var tex: String = _pick_tex(amt)
	var dir_tex: bool = tex in DIR_TEX
	var roll: float = randf_range(-0.5, 0.5) if dir_tex else randf_range(-PI, PI)
	var info: Dictionary = _bone_attach(root, hit_world, out_normal, flow_dir, roll, dir_tex, _reach(actor, root))
	var lv_m: float = [0.85, 1.0, 1.18][lv]
	var amt_m: float = 0.75 + 0.55 * clampf(amt, 0.0, 1.0)
	var s: float = randf_range(0.42, 0.72) * lv_m * (0.85 + 0.2 * strength) * amt_m
	if tex == "blood_pool.png":
		s *= 1.2
	elif tex == "blood_spray.png":
		s *= 1.1
	# Flache Projektionsbox, damit das Blut nicht auf weit entfernte Koerperteile faellt
	var thick: float = clampf(s * 0.55, 0.22, 0.45)
	var local_xf: Transform3D = Transform3D(info.basis, info.local + info.basis.y * thick * 0.18)
	var dec: BodyDecal = _new_decal(tex, s, thick)
	var attach: Node3D
	if info.has("skel"):
		# Das Decal haengt an der Figur und setzt sich jeden Bild selbst starr auf den Knochen.
		var sk: Skeleton3D = info.skel
		var bi: int = int(info.bone_idx)
		root.add_child(dec)
		dec.global_transform = sk.global_transform * sk.get_bone_global_pose(bi) * local_xf
		dec.bone_local = local_xf
		dec.bone_idx = bi
		dec.skel = sk
		attach = dec
	else:
		root.add_child(dec)
		dec.transform = local_xf
		attach = dec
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
	var add: float = 0.25 * strength * (1.25 if lv == 2 else 1.0)
	var amt: float = clampf(float(actor.get_meta("blood_amt", 0.0)) + add, 0.0, 1.0)
	actor.set_meta("blood_amt", amt)
	_apply_tint(actor, lv)
	# d zeigt in die Figur hinein; die Oberflaeche schaut zum Angreifer
	var out_n: Vector3 = -d
	var surf: Vector3 = hit_world_pos + out_n * 0.05
	# Mehrere Decals je Treffer, locker um die Trefferstelle verteilt; mit steigender Blutmenge groesser und weiter
	var count: int = 4 if lv >= 2 else 3
	if amt > 0.55:
		count += 1
	var spread: float = 0.14 + 0.18 * amt
	for i in count:
		var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-spread, spread), randf_range(-spread * 1.2, spread * 1.2), randf_range(-spread * 0.7, spread * 0.7))
		_add_decal(actor, root, surf + off, out_n, d, strength * (1.0 if i == 0 else 0.85), amt, lv)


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
