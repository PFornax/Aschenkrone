class_name BloodGround
# Boden-Blut: projizierte Decals mit fester Obergrenze.
# Flecken bleiben lange liegen, aelteste werden bei Platzmangel sanft ausgeblendet.
# Haengt nur an Lib.tex, G.cfg und den Blut-Texturen unter res://assets/tex.

const MAX_DECALS: int = 160
const STAIN_LIFE: float = 75.0
const STAIN_FADE: float = 12.0
const SPLAT_LIFE: float = 45.0
const SPLAT_FADE: float = 10.0
const POOL_LIFE: float = 75.0
const POOL_FADE: float = 12.0

static var tex_cache: = {}
static var entries: Array = []

static func level() -> int:
	return clampi(int(G.cfg.get("blood", 1)), 0, 2)

# Textur laden, mit Rueckfall auf alte Texturen (nie weisse Flaechen).
static func _tex(tex: String) -> Dictionary:
	if tex_cache.has(tex):
		return tex_cache[tex]
	var out = {}
	var path = "res://assets/tex/" + tex
	if ResourceLoader.exists(path):
		var t = load(path)
		if t != null:
			out = {"tex": t, "tint": Color(1, 1, 1, 1)}
	if out.is_empty() and FileAccess.file_exists(path):
		var img = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			out = {"tex": ImageTexture.create_from_image(img), "tint": Color(1, 1, 1, 1)}
	if out.is_empty():
		if tex == "blood_orm.png" or tex == "blood_normal.png":
			out = {"tex": null, "tint": Color(1, 1, 1, 1)}
		else:
			var r = 0.42 if tex == "blood_pool.png" else 0.55
			out = {"tex": Lib.tex("gore.png"), "tint": Color(r, 0.03, 0.035, 1.0)}
	tex_cache[tex] = out
	return out

# Boden unter einem Punkt suchen (nach unten, nur Flaechen mit normal.y >= min_y)
static func _ground(parent: Node3D, at: Vector3, from_h: float = 0.4, to_h: float = -3.0, min_y: float = 0.7) -> Dictionary:
	var q = PhysicsRayQueryParameters3D.create(at + Vector3(0, from_h, 0), at + Vector3(0, to_h, 0), 1)
	var hit = parent.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.normal.y < min_y:
		return {}
	return hit

# Neues Decal aufsetzen und an die Wurzel haengen.
static func _decal(root: Node3D, tex: String, size: float, tint_out: Array) -> Decal:
	var dec = Decal.new()
	dec.size = Vector3(size, 1.2, size)
	var bt = _tex(tex)
	tint_out[0] = bt.tint
	dec.texture_albedo = bt.tex
	var orm = _tex("blood_orm.png")
	if orm.tex != null:
		dec.texture_orm = orm.tex
	var nrm = _tex("blood_normal.png")
	if nrm.tex != null:
		dec.texture_normal = nrm.tex
	dec.albedo_mix = 1.0
	dec.upper_fade = 0.4
	dec.lower_fade = 0.4
	dec.normal_fade = 0.3
	root.add_child(dec)
	if "modulate" in dec:
		dec.modulate = Color(bt.tint.r, bt.tint.g, bt.tint.b, 1.0)
	return dec

# Anzahl der gueltigen Decals; raeumt dabei kaputte Eintraege auf.
static func _count() -> int:
	var n: int = 0
	var i: int = entries.size() - 1
	while i >= 0:
		var e: Dictionary = entries[i]
		if not is_instance_valid(e.root) or not e.root.is_inside_tree():
			entries.remove_at(i)
		elif not e.get("retiring", false):
			for dec in e.decals:
				if is_instance_valid(dec):
					n += 1
		i -= 1
	return n

# Sanft ausblenden (alpha ueber modulate, sonst albedo_mix) und danach freigeben.
static func _fade_after(e: Dictionary, delay: float, dur: float) -> void:
	var root: Node3D = e.root
	if not is_instance_valid(root) or not root.is_inside_tree():
		return
	if e.get("tw") != null and e.tw is Tween and e.tw.is_valid():
		e.tw.kill()
	var decals: Array = e.decals
	var tint: Color = e.tint
	var has_mod: bool = decals.size() > 0 and "modulate" in decals[0]
	var fade := func(v: float):
		for dec in decals:
			if is_instance_valid(dec):
				if has_mod:
					dec.modulate = Color(tint.r, tint.g, tint.b, v)
				else:
					dec.albedo_mix = v
	var tw = root.create_tween()
	tw.tween_interval(delay)
	tw.tween_method(fade, 1.0, 0.0, dur)
	tw.tween_callback(root.queue_free)
	e.tw = tw

# Platz schaffen: aelteste Eintraege zuerst schnell ausblenden.
static func _make_room(need: int) -> void:
	var active: int = _count()
	while active + need > MAX_DECALS and not entries.is_empty():
		var old: Dictionary = entries.pop_front()
		if not is_instance_valid(old.root):
			continue
		old.retiring = true
		if old.get("sub", null) != null and old.sub is Tween and old.sub.is_valid():
			old.sub.kill()
		_fade_after(old, 0.0, 1.5)
		active = _count()

# Blutfleck nach einem Treffer: Hauptpfuetze plus Satelliten in Wurfrichtung.
static func stain(parent: Node, pos: Vector3, dir: Vector3, scale_mult: float = 1.0) -> void:
	if not parent is Node3D or not parent.is_inside_tree():
		return
	var at = pos + Vector3(dir.x, 0, dir.z) * 0.6
	var hit = _ground(parent, at)
	if hit.is_empty():
		return
	var lv: int = level()
	var dm: float = [0.85, 1.0, 1.15][lv]
	var sats: int = [2, 4, 7][lv]
	var texs: Array = ["blood_splat_1.png", "blood_splat_2.png", "blood_splat_3.png", "blood_spray.png"]
	var defs: Array = [[0.0, 0.0, randf_range(0.7, 1.05) * dm, "blood_pool.png", randf_range(-PI, PI)]]
	for i in sats:
		var off = Vector2(randf_range(-0.55, 0.55), randf_range(0.25, 1.6 + i * 0.15))
		defs.append([off.x, off.y, randf_range(0.3, 0.75) * dm, texs[i % 4], randf_range(-PI, PI)])
	_make_room(defs.size())
	var root = Node3D.new()
	parent.add_child(root)
	root.global_position = hit.position + Vector3(0, 0.05, 0)
	var yaw = atan2(dir.x, dir.z)
	var decals: Array = []
	var tint_arr: Array = [Color(1, 1, 1, 1)]
	for df in defs:
		var sz: float = df[2] * scale_mult * 2.0
		var dec = _decal(root, df[3], sz, tint_arr)
		var off = Vector2(df[0], df[1]).rotated(yaw) * scale_mult
		dec.position = Vector3(off.x, 0, off.y)
		dec.rotation.y = yaw + df[4]
		decals.append(dec)
	var e: Dictionary = {"root": root, "decals": decals, "tint": tint_arr[0], "retiring": false}
	entries.append(e)
	_fade_after(e, STAIN_LIFE, STAIN_FADE)

# Kleiner Spritzer, wo ein Flugtropfen gelandet ist.
static func splat(parent: Node, hit_pos: Vector3, normal: Vector3, size: float = 0.25, dir: Vector3 = Vector3.ZERO) -> void:
	if not parent is Node3D or not parent.is_inside_tree():
		return
	var lv: int = level()
	var hit = _ground(parent, hit_pos + normal * 0.1, 0.6, -2.0, 0.6)
	if hit.is_empty():
		return
	_make_room(1)
	var root = Node3D.new()
	parent.add_child(root)
	root.global_position = hit.position + Vector3(0, 0.04, 0)
	var texs: Array = ["blood_splat_1.png", "blood_splat_2.png", "blood_splat_3.png", "blood_spray.png"]
	var tex: String = texs[randi() % texs.size()]
	var tint_arr: Array = [Color(1, 1, 1, 1)]
	var dm: float = [0.8, 1.0, 1.15][lv]
	var dec = _decal(root, tex, clampf(size, 0.08, 1.2) * 2.0 * dm, tint_arr)
	var yaw: float = atan2(dir.x, dir.z) if dir != Vector3.ZERO else randf_range(-PI, PI)
	dec.rotation.y = yaw + randf_range(-0.6, 0.6)
	var e: Dictionary = {"root": root, "decals": [dec], "tint": tint_arr[0], "retiring": false}
	entries.append(e)
	_fade_after(e, SPLAT_LIFE, SPLAT_FADE)

# Pfuetze, die langsam auf ihre Endgroesse waechst (z. B. unter einer Leiche).
static func grow_pool(parent: Node, pos: Vector3, scale: float = 1.6, time: float = 1.2) -> void:
	if not parent is Node3D or not parent.is_inside_tree():
		return
	var hit = _ground(parent, pos + Vector3(0, 0, 0), 0.5, -3.0, 0.7)
	if hit.is_empty():
		return
	_make_room(1)
	var root = Node3D.new()
	parent.add_child(root)
	root.global_position = hit.position + Vector3(0, 0.05, 0)
	var tint_arr: Array = [Color(1, 1, 1, 1)]
	var full: float = 1.4 * scale * [0.85, 1.0, 1.15][level()]
	var dec = _decal(root, "blood_pool.png", 0.3, tint_arr)
	dec.rotation.y = randf_range(-PI, PI)
	var e: Dictionary = {"root": root, "decals": [dec], "tint": tint_arr[0], "retiring": false}
	entries.append(e)
	# Wachsen
	var grow = root.create_tween()
	grow.tween_property(dec, "size", Vector3(full, 1.2, full), maxf(time, 0.05)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	e.sub = grow
	# Danach liegen lassen und ausblenden
	var tw = root.create_tween()
	tw.tween_interval(time + POOL_LIFE)
	tw.tween_callback(func(): _fade_after(e, 0.0, POOL_FADE))
	e.tw = tw

# Alle verwalteten Boden-Decals sofort entfernen.
static func clear() -> void:
	for e in entries:
		var root = e.get("root", null)
		if e.get("tw") != null and e.tw is Tween and e.tw.is_valid():
			e.tw.kill()
		if e.get("sub", null) != null and e.sub is Tween and e.sub.is_valid():
			e.sub.kill()
		if is_instance_valid(root):
			root.queue_free()
	entries.clear()
