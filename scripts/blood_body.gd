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
# Render-Ebenen 3..14 (Bitwerte) fuer Koerper-/Ruestungs-Meshes je Figur, damit ein
# Blut-Decall nur auf die eigene Figur projiziert und nicht auf nahe Objekte.
const LAYER_POOL: = [4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192]
static var _layer_owner: = {}    # Bitwert -> WeakRef auf Actor


# Decal, das sich selbst fest an einen Knochen setzt und dabei immer den Knochenstand
# desselben Bildes nimmt. Ein BoneAttachment3D aktualisiert seinen Transform erst nach
# dem Skelett und haengt dadurch ein Bild hinterher; dadurch rutschten die Blutflecken
# beim Laufen und Drehen ueber die Figur. Hier folgt das Decal starr dem Knochen.
class BodyDecal extends Decal:
	var skel: Skeleton3D = null
	var bone_idx: int = -1
	var bone_local: Transform3D = Transform3D.IDENTITY

	func _init() -> void:
		process_priority = 100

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
static func _new_decal(tex: String, s: float, thick: float, layer_mask: int = 1) -> BodyDecal:
	var dec = BodyDecal.new()
	var bt = _tex(tex)
	dec.texture_albedo = bt.tex
	var orm = _tex("blood_orm.png")
	if orm.tex != null:
		dec.texture_orm = orm.tex
	dec.size = Vector3(s, thick, s)
	dec.albedo_mix = 1.0
	# Nur Koerper und Ruestung der eigenen Figur bemalen (eigene Ebene je Actor),
	# nicht Stoff, Waffe, Schild (Ebene 2) und nicht fremde Figuren oder Weltobjekte.
	dec.cull_mask = layer_mask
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


# Eigene Render-Ebene fuer die Koerper-/Ruestungs-Meshes eines Actors waehlen
# (Schluessel: Actor-Instanz-ID -> [Bitwert, WeakRef]).
static func _actor_layer(actor: Node3D) -> int:
	var id: int = actor.get_instance_id()
	var cat = _layer_owner.get(id)
	if cat != null:
		var ref = cat[1] as WeakRef
		if ref != null and ref.get_ref() == actor:
			return int(cat[0])
		_layer_owner.erase(id)
	var used: = {}
	for k in _layer_owner.keys():
		var c = _layer_owner[k]
		var r = c[1] as WeakRef
		if r == null or r.get_ref() == null:
			_layer_owner.erase(k)
			continue
		used[int(c[0])] = true
	var pick: int = LAYER_POOL[0]
	for v in LAYER_POOL:
		if not used.has(v):
			pick = v
			break
	_layer_owner[id] = [pick, weakref(actor)]
	return pick


# Koerper-/Ruestungs-Meshes auf die eigene Ebene legen; alte layers fuer clear() merken.
# Stoff, Waffe, Schild und Flasche (Ebene 2) bleiben unberuehrt.
static func _ensure_layers(actor: Node3D, root: Node3D) -> int:
	var mask: int = _actor_layer(actor)
	if not actor.has_meta("bb_layers"):
		actor.set_meta("bb_layers", [])
	var saved: Array = actor.get_meta("bb_layers")
	for mi in _meshes(actor, root):
		if mi.layers == 2:
			continue
		if mi.layers == mask:
			continue
		var known: bool = false
		for s in saved:
			if is_instance_valid(s[0]) and s[0] == mi:
				known = true
				break
		if not known:
			saved.append([mi, mi.layers])
		mi.layers = mask
	actor.set_meta("bb_layers", saved)
	return mask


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


# Material fuer einen Blut-Flicken (Alpha-Mischung, nass und leicht glaenzend)
static func _patch_mat(tex: String) -> StandardMaterial3D:
	var key: String = "pmat|" + tex
	if _mats.has(key):
		return _mats[key]
	var bt: Dictionary = _tex(tex)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = bt.tex
	m.albedo_color = Color(bt.tint.r, bt.tint.g, bt.tint.b, 1.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.3
	m.metallic = 0.0
	m.metallic_specular = 0.6
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m


# Blut als Haut-Flicken: eine Kopie der getroffenen Dreiecke der Ruestung, mit derselben
# Skin und demselben Skelett wie das Original. Der Flicken wird also von der GPU genau
# wie die Ruestung verformt und bleibt beim Laufen starr auf derselben Stelle kleben.
# Gibt null zurueck, wenn keine geskinnte Flaeche in der Naehe liegt.
static func _skin_patch(actor: Node3D, root: Node3D, hit_world: Vector3, out_normal: Vector3, flow_world: Vector3, roll: float, directional: bool, s: float, tex: String, layer_mask: int) -> MeshInstance3D:
	var sk = root.get("skel")
	if sk == null or not is_instance_valid(sk) or not sk is Skeleton3D:
		return null
	var skel: Skeleton3D = sk
	if skel.get_bone_count() == 0:
		return null
	var g: Transform3D = skel.global_transform
	var pose_m: Array = []
	for i in skel.get_bone_count():
		pose_m.append(g * skel.get_bone_global_pose(i))
	# Naechsten geskinnten Vertex zur Trefferstelle suchen (in der jetzigen Pose)
	var best_d: float = INF
	var best: Dictionary = {}
	for m in _meshes(actor, root):
		if not (m is MeshInstance3D) or m.mesh == null or m.skin == null or m.layers != layer_mask:
			continue
		var mi: MeshInstance3D = m
		var mesh: Mesh = mi.mesh
		var skin: Skin = mi.skin
		var nb: int = skin.get_bind_count()
		var bb: PackedInt32Array = PackedInt32Array()
		bb.resize(nb)
		var bp: Array = []
		for b in nb:
			var bn: String = String(skin.get_bind_name(b))
			bb[b] = skel.find_bone(bn) if bn != "" else skin.get_bind_bone(b)
			bp.append(skin.get_bind_pose(b))
		for si in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(si)
			if arr[Mesh.ARRAY_VERTEX] == null or arr[Mesh.ARRAY_NORMAL] == null or arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null:
				continue
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var stride: int = 8 if (mesh.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0 else 4
			if verts.is_empty() or bones.size() < verts.size() * stride or wts.size() < verts.size() * stride:
				continue
			for v in verts.size():
				var pos: Vector3 = Vector3.ZERO
				var wsum: float = 0.0
				var mb: Basis = Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
				for k in stride:
					var w: float = wts[v * stride + k]
					if w <= 0.0:
						continue
					var b: int = bones[v * stride + k]
					if b < 0 or b >= nb or bb[b] < 0:
						continue
					var wm: Transform3D = pose_m[bb[b]] * (bp[b] as Transform3D)
					pos += w * (wm * verts[v])
					mb.x += wm.basis.x * w
					mb.y += wm.basis.y * w
					mb.z += wm.basis.z * w
					wsum += w
				if wsum <= 0.0:
					continue
				pos /= wsum
				var d: float = pos.distance_squared_to(hit_world)
				if d < best_d:
					best_d = d
					best = {"mi": mi, "surf": si, "vi": v, "basis": mb.orthonormalized()}
	if best.is_empty():
		return null
	# Dreiecke rund um den Treffer in die Flaeche legen (im Ruheraum des Modells)
	var mi: MeshInstance3D = best.mi
	var mesh: Mesh = mi.mesh
	var si: int = best.surf
	var vi: int = best.vi
	var arr: Array = mesh.surface_get_arrays(si)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var indices = arr[Mesh.ARRAY_INDEX]
	var stride: int = 8 if (mesh.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0 else 4
	var rest_c: Vector3 = verts[vi]
	var rest_n: Vector3 = normals[vi].normalized()
	if rest_n.length() < 0.5:
		rest_n = Vector3.UP
	# Weltrichtungen (Schlagrichtung, Rollwinkel) in den Ruheraum drehen
	var inv_b: Basis = (best.basis as Basis).inverse()
	var rb: Basis = _world_basis(rest_n, inv_b * flow_world, roll, directional)
	var tx: Vector3 = rb.x
	var tz: Vector3 = rb.z
	var max_r: float = s * 0.8
	var pv: PackedVector3Array = PackedVector3Array()
	var pn: PackedVector3Array = PackedVector3Array()
	var puv: PackedVector2Array = PackedVector2Array()
	var pidx: PackedInt32Array = PackedInt32Array()
	var pb: PackedInt32Array = PackedInt32Array()
	var pw: PackedFloat32Array = PackedFloat32Array()
	var vmap: Dictionary = {}
	var has_idx: bool = indices != null and indices.size() >= 3
	var tri_count: int = (indices.size() if has_idx else verts.size()) / 3
	for t in tri_count:
		var ti0: int = indices[t * 3] if has_idx else t * 3
		var ti1: int = indices[t * 3 + 1] if has_idx else t * 3 + 1
		var ti2: int = indices[t * 3 + 2] if has_idx else t * 3 + 2
		var tri: Array = [ti0, ti1, ti2]
		var tuv: Array = []
		var ok: bool = true
		for ti in tri:
			var dv: Vector3 = verts[ti] - rest_c
			if dv.length_squared() > max_r * max_r:
				ok = false
				break
			var u: float = dv.dot(tx) / s + 0.5
			var v: float = dv.dot(tz) / s + 0.5
			if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0:
				ok = false
				break
			tuv.append(Vector2(u, v))
		if not ok:
			continue
		# Rueckseiten (z. B. Innenseite eines Arms) nicht mitnehmen
		var fn: Vector3 = (verts[ti1] - verts[ti0]).cross(verts[ti2] - verts[ti0])
		if fn.length_squared() > 0.0000000001 and fn.normalized().dot(rest_n) < 0.0:
			continue
		for j in 3:
			var src_i: int = tri[j]
			if vmap.has(src_i):
				pidx.append(int(vmap[src_i]))
				continue
			var ni: int = pv.size()
			vmap[src_i] = ni
			var nn: Vector3 = normals[src_i].normalized()
			pv.append(verts[src_i] + nn * 0.004)
			pn.append(nn)
			puv.append(tuv[j])
			for k in stride:
				pb.append(bones[src_i * stride + k])
				pw.append(wts[src_i * stride + k])
			pidx.append(ni)
	if pidx.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pv
	arrays[Mesh.ARRAY_NORMAL] = pn
	arrays[Mesh.ARRAY_TEX_UV] = puv
	arrays[Mesh.ARRAY_BONES] = pb
	arrays[Mesh.ARRAY_WEIGHTS] = pw
	arrays[Mesh.ARRAY_INDEX] = pidx
	var am: ArrayMesh = ArrayMesh.new()
	var mflags: int = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride == 8 else 0
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mflags)
	var pmi: MeshInstance3D = MeshInstance3D.new()
	pmi.mesh = am
	pmi.skin = mi.skin
	pmi.material_override = _patch_mat(tex)
	# Flicken selbst ist kein Ziel fuer Decals
	pmi.layers = 2
	pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pmi.custom_aabb = AABB(rest_c - Vector3(1.2, 1.2, 1.2), Vector3(2.4, 2.4, 2.4))
	mi.get_parent().add_child(pmi)
	pmi.transform = mi.transform
	pmi.skeleton = pmi.get_path_to(skel)
	return pmi


static func _add_decal(actor: Node3D, root: Node3D, hit_world: Vector3, out_normal: Vector3, flow_dir: Vector3, strength: float, amt: float, lv: int, layer_mask: int = 1) -> void:
	var tex: String = _pick_tex(amt)
	var dir_tex: bool = tex in DIR_TEX
	var roll: float = randf_range(-0.5, 0.5) if dir_tex else randf_range(-PI, PI)
	var lv_m: float = [0.85, 1.0, 1.18][lv]
	var amt_m: float = 0.75 + 0.55 * clampf(amt, 0.0, 1.0)
	var s: float = randf_range(0.42, 0.72) * lv_m * (0.85 + 0.2 * strength) * amt_m
	if tex == "blood_pool.png":
		s *= 1.2
	elif tex == "blood_spray.png":
		s *= 1.1
	var attach: Node3D = _skin_patch(actor, root, hit_world, out_normal, flow_dir, roll, dir_tex, s, tex, layer_mask)
	if attach == null:
		# Rueckfall ohne geskinnte Flaeche: projizierendes Decal, das am Knochen haengt
		var info: Dictionary = _bone_attach(root, hit_world, out_normal, flow_dir, roll, dir_tex, _reach(actor, root))
		# Flache Projektionsbox, damit das Blut nicht auf weit entfernte Koerperteile faellt
		var thick: float = clampf(s * 0.55, 0.22, 0.45)
		var local_xf: Transform3D = Transform3D(info.basis, info.local + info.basis.y * thick * 0.18)
		var dec: BodyDecal = _new_decal(tex, s, thick, layer_mask)
		if info.has("skel"):
			var sk: Skeleton3D = info.skel
			var bi: int = int(info.bone_idx)
			root.add_child(dec)
			dec.skel = sk
			dec.global_transform = (sk.global_transform * sk.get_bone_global_pose(bi)) * local_xf
			dec.bone_local = local_xf
			dec.bone_idx = bi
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
	var layer_mask: int = _ensure_layers(actor, root)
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
		_add_decal(actor, root, surf + off, out_n, d, strength * (1.0 if i == 0 else 0.85), amt, lv, layer_mask)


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
	if actor.has_meta("bb_layers"):
		for s in actor.get_meta("bb_layers"):
			if is_instance_valid(s[0]):
				s[0].layers = int(s[1])
		actor.remove_meta("bb_layers")
	var lid: int = actor.get_instance_id()
	if _layer_owner.has(lid):
		_layer_owner.erase(lid)
	if actor.has_meta("bb_splats"):
		for s in actor.get_meta("bb_splats"):
			if is_instance_valid(s):
				s.queue_free()
		actor.remove_meta("bb_splats")
	actor.set_meta("blood_amt", 0.0)
