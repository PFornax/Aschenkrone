class_name BloodFx

# Schneller Blut-Partikel-Kern: GPUParticles3D mit Pooling statt CPUParticles3D.
# Uebernimmt den Look aus Fx.blood_burst (dunkles Rot, harte Alpha-Scissor-Partikel,
# gerichteter Strahl, rote Wolke) und ergaenzt eine ferne, weiche Tiefen-Schicht.
# Aufruf: BloodFx.burst(parent, pos, dir, n, power)

const MAX_PER_KEY: = 24     # hoechstens so viele Knoten je Schicht-Typ im Pool
const MAX_TOTAL: = 240      # Gesamt-Obergrenze aller Pool-Knoten

static var _mats: = {}      # Material-Cache
static var _texs: = {}      # Textur-Cache
static var _ramps: = {}     # GradientTexture1D-Cache
static var _curve: Curve = null
static var _curve_tex: CurveTexture = null
static var _pool: = {}      # key -> Array[{n: GPUParticles3D, until: float}]
static var _total: = 0

# Blutmenge aus den Einstellungen: 0 = wenig, 1 = mittel, 2 = viel
static func level() -> int:
	return clampi(int(G.cfg.get("blood", 1)), 0, 2)

# ---------------------------------------------------------------- Ressourcen

static func _tex(tex: String) -> Dictionary:
	var ck = "t|" + tex
	if _texs.has(ck):
		return _texs[ck]
	var path = "res://assets/tex/" + tex
	var out = {}
	if ResourceLoader.exists(path):
		var t = load(path)
		if t != null:
			out = {"tex": t, "tint": Color(1, 1, 1, 1)}
	if out.is_empty() and FileAccess.file_exists(path):
		# Noch nicht importiert: PNG direkt von der Platte laden
		var img = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			out = {"tex": ImageTexture.create_from_image(img), "tint": Color(1, 1, 1, 1)}
	if out.is_empty():
		# Fehlt die Datei: alte Textur nehmen und dunkelrot toenen
		var old: String = "gore.png"
		if tex == "blood_mist.png" or tex.begins_with("blood_splat") or tex == "blood_spray.png":
			old = "smoke.png" if tex == "blood_mist.png" else "gore.png"
		elif tex.begins_with("blood_drop") or tex.begins_with("blood_streak"):
			old = "droplet.png"
		out = {"tex": Lib.tex(old), "tint": Color(0.55, 0.03, 0.035, 1.0)}
	_texs[ck] = out
	return out

static func _bmat(tex: String, mix: bool = false) -> StandardMaterial3D:
	var k = "%s|%s" % [tex, mix]
	if _mats.has(k):
		return _mats[k]
	var bt = _tex(tex)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = bt.tex
	m.albedo_color = bt.tint
	m.disable_fog = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.particles_anim_h_frames = 1
	m.particles_anim_v_frames = 1
	m.vertex_color_use_as_albedo = true
	if mix:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	else:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
	_mats[k] = m
	return m

static func _ramp_tex(kind: String) -> GradientTexture1D:
	if _ramps.has(kind):
		return _ramps[kind]
	var g = Gradient.new()
	if kind == "soft":
		g.offsets = PackedFloat32Array([0.0, 0.06, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.92), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	else:
		# Deckend bis kurz vor dem Ende, dann schneller Abfall
		g.offsets = PackedFloat32Array([0.0, 0.04, 0.86, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var t = GradientTexture1D.new()
	t.gradient = g
	_ramps[kind] = t
	return t

static func _scale_tex() -> CurveTexture:
	if _curve_tex == null:
		_curve = Curve.new()
		_curve.add_point(Vector2(0.0, 0.9))
		_curve.add_point(Vector2(0.15, 1.0))
		_curve.add_point(Vector2(1.0, 1.0))
		_curve_tex = CurveTexture.new()
		_curve_tex.curve = _curve
	return _curve_tex

# ---------------------------------------------------------------- Pooling

static func _acquire(parent: Node3D, key: String) -> GPUParticles3D:
	var now: float = Time.get_ticks_msec() / 1000.0
	var list: Array = _pool.get(key, [])
	var i: int = 0
	while i < list.size():
		if not is_instance_valid(list[i].n):
			list.remove_at(i)
			_total -= 1
		else:
			i += 1
	var pick = null
	var oldest = null
	for it in list:
		if oldest == null or it.until < oldest.until:
			oldest = it
		if not it.n.emitting and it.until <= now:
			pick = it
			break
	if pick == null:
		if list.size() < MAX_PER_KEY and _total < MAX_TOTAL:
			var p = GPUParticles3D.new()
			p.one_shot = true
			p.emitting = false
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
			p.fixed_fps = 60
			p.interpolate = true
			pick = {"n": p, "until": 0.0}
			list.append(pick)
			_total += 1
		else:
			pick = oldest
	_pool[key] = list
	var node: GPUParticles3D = pick.n
	if node.get_parent() != parent:
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		parent.add_child(node)
	node.emitting = false
	return node

static func _shoot(parent: Node, pos: Vector3, dir: Vector3, key: String, tex: String, o: Dictionary) -> void:
	if not parent is Node3D or not parent.is_inside_tree():
		return
	var parent3d: Node3D = parent
	var mix: bool = o.get("mix", false) or o.get("soft", false)
	var ck: String = key + "|" + tex + "|" + str(mix)
	var node: GPUParticles3D = _acquire(parent3d, ck)
	var amount: int = max(1, int(o.get("amount", 10)))
	var size: float = o.get("size", 0.02)
	var aspect: float = o.get("aspect", 1.0)
	var life: float = o.get("life", 1.0)
	var align: bool = o.get("align", false)
	# Quad: Groesse ueber den Partikel-Skalierungsfaktor des Prozessmaterials
	var q = node.draw_pass_1 as QuadMesh
	if q == null:
		q = QuadMesh.new()
		node.draw_pass_1 = q
	q.size = Vector2(2.0, 2.0 * aspect)
	q.material = _bmat(tex, mix)
	node.amount = amount
	node.lifetime = life
	node.explosiveness = o.get("expl", 0.96)
	node.randomness = 0.0
	node.speed_scale = 1.0
	var pm = node.process_material as ParticleProcessMaterial
	if pm == null:
		pm = ParticleProcessMaterial.new()
		node.process_material = pm
	pm.direction = dir
	pm.spread = o.get("spread", 20.0)
	pm.initial_velocity_min = o.get("vmin", 1.0)
	pm.initial_velocity_max = o.get("vmax", 5.0)
	pm.gravity = o.get("grav", Vector3(0, -12, 0))
	pm.damping_min = o.get("dmin", 0.5)
	pm.damping_max = o.get("dmax", 1.5)
	pm.scale_min = size * o.get("scmin", 0.78)
	pm.scale_max = size * o.get("scmax", 1.25)
	pm.scale_curve = _scale_tex()
	pm.color = o.get("col", Color(1, 1, 1, 1))
	pm.color_ramp = _ramp_tex("soft" if mix else "opaque")
	pm.particle_flag_align_y = align
	if align:
		pm.angle_min = 0.0
		pm.angle_max = 0.0
	else:
		pm.angle_min = -180.0
		pm.angle_max = 180.0
	pm.angular_velocity_min = -float(o.get("spin", 0.0))
	pm.angular_velocity_max = float(o.get("spin", 0.0))
	pm.flatness = 0.0
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.04
	var list: Array = _pool.get(ck, [])
	node.global_position = pos
	node.restart()
	node.emitting = true
	var until: float = Time.get_ticks_msec() / 1000.0 + life + 0.3
	for it in list:
		if it.n == node:
			it.until = until
			break

# ---------------------------------------------------------------- Blutschwall

# Elden-Ring-Stil: harter, dunkelroter Schwall mit gerichtetem Strahl.
static func burst(parent: Node, pos: Vector3, dir: Vector3, n: int = 40, power: float = 1.0) -> void:
	if not parent is Node3D or not parent.is_inside_tree():
		return
	var d: Vector3 = (dir + Vector3(0, 0.5, 0)).normalized()
	if d.length() < 0.01:
		d = Vector3.UP
	var lv: int = level()
	var nm: float = [0.5, 1.0, 1.65][lv]
	var sm: float = [0.85, 1.0, 1.18][lv]
	var pwr: float = power * randf_range(0.85, 1.25)
	n = int(n * 1.35 * nm)
	# Einsatzpunkt und -hoehe leicht streuen, damit nicht jeder Treffer gleich aussieht
	pos += Vector3(randf_range(-0.18, 0.18), randf_range(-0.15, 0.15), randf_range(-0.18, 0.18))
	# Startpunkt leicht in Schlagrichtung, damit der Schwall aus der Wunde kommt
	pos += d * 0.12

	# 1. Kurzer, dunkler Spritzer-Kern direkt am Einschlag
	_shoot(parent, pos, d, "core", "blood_splat_2.png", {
		"amount": 1 + int(randf() < 0.6), "size": randf_range(0.16, 0.26) * pwr * sm,
		"life": 0.09, "expl": 1.0, "spread": randf_range(10, 20),
		"vmin": 1.0, "vmax": randf_range(2.2, 3.4) * pwr, "grav": Vector3(0, -4.0, 0),
		"dmin": 2.0, "dmax": 4.0, "scmin": 0.85, "scmax": 1.15,
	})
	# 1b. Kurzer Spritzschleier direkt am Einschlag
	_shoot(parent, pos, d, "veil", "blood_spray.png", {
		"amount": [2, 3, 4][lv], "size": randf_range(0.32, 0.46) * pwr * sm, "aspect": 1.6,
		"life": 0.16, "expl": 1.0, "spread": randf_range(8, 16),
		"vmin": 1.5 * pwr, "vmax": randf_range(3.0, 4.5) * pwr, "grav": Vector3(0, -4.0, 0),
		"dmin": 1.5, "dmax": 3.0, "align": true, "scmin": 0.7, "scmax": 1.3,
	})
	# 1c. Radialer Spritzer rund um die Wunde: bleibt sichtbar, auch wenn der Schlag vom Betrachter weg geht
	_shoot(parent, pos, d, "radial", "blood_drop.png", {
		"amount": max(8, int(n * 0.6)), "size": randf_range(0.016, 0.032) * pwr * sm, "aspect": 1.7,
		"life": 0.7, "expl": 0.97, "spread": 180.0,
		"vmin": 1.5 * pwr, "vmax": randf_range(4.5, 5.8) * pwr, "grav": Vector3(0, -8, 0),
		"dmin": 1.2, "dmax": 2.8, "align": true, "scmin": 0.55, "scmax": 1.4,
	})
	# 2. Feiner, gerichteter Strahl: lange, duenne Tropfenschweife, eng in Schlagrichtung
	_shoot(parent, pos, d, "jet", "blood_streak.png", {
		"amount": max(8, int(n * 0.8)), "size": randf_range(0.026, 0.046) * pwr * sm, "aspect": 3.6,
		"life": 1.05, "expl": 0.98, "spread": randf_range(7, 13),
		"vmin": 5.5 * pwr, "vmax": randf_range(11.0, 14.0) * pwr, "grav": Vector3(0, -14, 0),
		"dmin": 0.05, "dmax": 0.35, "align": true, "scmin": 0.6, "scmax": 1.35,
	})
	# 3. Hauptwolke aus kleineren Tropfen, faechert sich weiter auf
	_shoot(parent, pos, d, "main", "blood_streak.png", {
		"amount": max(12, int(n * 1.8)), "size": randf_range(0.024, 0.05) * pwr * sm, "aspect": 2.2,
		"life": 1.1, "expl": 0.96, "spread": randf_range(14, 26),
		"vmin": 2.8 * pwr, "vmax": randf_range(7.5, 10.0) * pwr, "grav": Vector3(0, -13, 0),
		"dmin": 0.2, "dmax": 0.9, "align": true, "scmin": 0.5, "scmax": 1.5,
	})
	# 4. Feiner Spruehnebel: kleine Tropfen, langsamer, breiter Kegel
	_shoot(parent, pos, d, "spray", "blood_drop.png", {
		"amount": max(10, int(n * 1.3)), "size": randf_range(0.014, 0.026) * pwr * sm, "aspect": 1.7,
		"life": 0.8, "expl": 0.95, "spread": randf_range(18, 34),
		"vmin": 1.4 * pwr, "vmax": randf_range(4.2, 6.2) * pwr, "grav": Vector3(0, -7, 0),
		"dmin": 1.0, "dmax": 2.5, "align": true, "scmin": 0.5, "scmax": 1.3,
	})
	# 5. Einzelne schwere Tropfen und Fetzen, drehen sich im Flug
	_shoot(parent, pos, d, "drops", "blood_drop.png", {
		"amount": max(2, int(n * randf_range(0.08, 0.14))), "size": randf_range(0.04, 0.08) * pwr * sm, "aspect": 1.25,
		"life": 0.75, "expl": 0.92, "spread": randf_range(22, 40),
		"vmin": 1.8 * pwr, "vmax": randf_range(5.0, 7.0) * pwr, "grav": Vector3(0, -15, 0),
		"dmin": 0.6, "dmax": 1.6, "spin": 220.0, "scmin": 0.5, "scmax": 1.4,
	})
	_shoot(parent, pos, d, "chunks", ["blood_splat_1.png", "blood_splat_2.png", "blood_splat_3.png"][randi() % 3], {
		"amount": [1, 2, 3][lv], "size": randf_range(0.06, 0.1) * pwr * sm,
		"life": 0.7, "expl": 0.92, "spread": randf_range(20, 38),
		"vmin": 1.6 * pwr, "vmax": randf_range(4.5, 6.0) * pwr, "grav": Vector3(0, -15, 0),
		"dmin": 0.6, "dmax": 1.6, "spin": 200.0, "scmin": 0.6, "scmax": 1.3,
	})
	# 6. Rote Blutwolke: macht den Schwall auch in der Luft gut sichtbar
	_shoot(parent, pos, d, "mist", "blood_mist.png", {
		"amount": max(3, int(n * 0.22)), "size": randf_range(0.28, 0.42) * pwr * sm,
		"life": randf_range(0.45, 0.65), "expl": 0.95, "spread": 180.0,
		"vmin": 0.4 * pwr, "vmax": randf_range(1.4, 2.2) * pwr, "grav": Vector3(0, -1.2, 0),
		"dmin": 1.5, "dmax": 3.0, "mix": true, "col": Color(0.55, 0.04, 0.035, 0.42),
		"scmin": 0.65, "scmax": 1.3,
	})
	# 7. Tiefen-Schicht: ferne, weiche Tropfen (groesser, langsamer, weicher Rand)
	_shoot(parent, pos, d, "far", "blood_droplet_gloss.png", {
		"amount": max(6, int(n * 0.55)), "size": randf_range(0.045, 0.08) * pwr * sm, "aspect": 1.5,
		"life": 1.35, "expl": 0.95, "spread": randf_range(20, 36),
		"vmin": 1.2 * pwr, "vmax": randf_range(3.8, 4.8) * pwr, "grav": Vector3(0, -6, 0),
		"dmin": 0.8, "dmax": 2.0, "align": true, "soft": true, "col": Color(1, 1, 1, 0.8),
		"scmin": 0.6, "scmax": 1.25,
	})
