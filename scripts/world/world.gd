class_name World
extends Node3D

const LevelEdits = preload("res://scripts/world/level_edits.gd")


var area: = ""
var kill_y: = -30.0
var step_sound: = "footstep_concrete"
var arena_center: = Vector3.ZERO
var arena_radius: = 0.0
var cam_blocks: Array = []    # [Ort, Radius, Höhe]: Säulen nur für die Kamera (camera_walls.gd)
var wandfackeln: Array = []    # [Knoten, Fackelposition, Schaftlänge]: werden zur Wand geneigt
var boss: Boss = null
var spawns: = {}
var enemy_list: Array = []
var enemies: Array = []
var nav: NavigationRegion3D
var deco: Node3D
var weather: Node3D = null
var fog_gate: Node3D = null
var fog_wall: StaticBody3D = null
var fog_exit: = Vector3.ZERO
var arena_entry: = Vector3.ZERO
var env: Environment
var sun: DirectionalLight3D
var nav_climb: = 0.5       # höchste Stufe im Navigationsnetz
var nav_slope: = 45.0      # steilster Hang im Navigationsnetz (Grad)
var shadow_reach: = 1.0    # weite, offene Gebiete zeigen Sonnenschatten weiter weg
var sparsam: = false # dicht bebaute Gebiete: Kleinkram und Gegner in der Ferne ausblenden
var auto_occluders: = true # offene Gebiete ohne Häuser: keine Verdecker aus beliebigen Requisiten ableiten
var bonfire_nodes: = {}
var seed_rng: = RandomNumberGenerator.new()
var arenas: = {}
var theme_node: Node3D = null
var theme_id: = ""
var theme_saved: = {}
var reactors: = {}
var gate_levers: = {}	# Kennung -> {gate, handle, n, gate_pos, opened}: Gitter mit einzelnem Hebel
var open_ids: = {}
var hints: = []

# ---- Level-Editor (siehe level_edits.gd)
var edits: Dictionary = {}		# geladene Änderungsdatei
var editor: = false				# im Level-Editor gebaut: nichts überspringen, Knoten merken
var ents: Dictionary = {}		# Kennung -> {type, id, p, yaw, props, nodes}
var forced: Dictionary = {}		# Werte für ein gerade erzeugtes eigenes Objekt
var env_opts: Dictionary = {}
var cutscenes: Dictionary = {}
var weather_kinds: Array = []	# vom Gebietscode gewähltes Wetter
var waiting: Dictionary = {}	# Gegner, die erst durch ein Event erscheinen

func _init(a: String, edit_data: Dictionary = {}, in_editor: = false):
	area = a
	edits = edit_data
	editor = in_editor
	cutscenes = edits.get("cutscenes", {})
	seed_rng.seed = hash(a)
	cuts = Links.cuts(a)
	nav = NavigationRegion3D.new()
	nav.name = "nav"
	add_child(nav)
	deco = Node3D.new()
	deco.name = "deco"
	add_child(deco)

# Meldet ein Spielobjekt an und legt die Änderungen aus dem Editor darüber.
# Rückgabe leer = im Editor gelöscht, nicht erzeugen.
func _ent(type: String, id: String, pos: Vector3, yaw: float, props: Dictionary) -> Dictionary:
	var key: = "%s:%s" % [type, id]
	var n: = 2
	while ents.has(key):
		key = "%s:%s#%d" % [type, id, n]
		n += 1
	var e: = {"type": type, "id": id, "p": pos, "yaw": yaw, "props": props.duplicate(true), "nodes": []}
	ents[key] = e
	var r: = {"key": key, "p": pos, "yaw": yaw, "props": props.duplicate(true), "over": {}}
	var ov: Dictionary = {}
	if not forced.is_empty():
		ov = forced
		e["custom"] = true
	elif not editor:
		if key in edits.get("removed_entities", []):
			return {}
		ov = edits.get("overrides", {}).get(key, {})
	if ov.has("p"):
		r.p = LevelContent.v3(ov.p, pos)
	if ov.has("r"):
		r.yaw = LevelContent.v3(ov.r).y
	for k in ov.get("props", {}):
		r.props[k] = ov.props[k]
		r.over[k] = ov.props[k]
	return r

# Teil eines Rätsels: verschiebbar, aber nicht löschbar
func _part(id: String, i: int, pos: Vector3) -> Dictionary:
	var r: = _ent("puzzle", "%s_%d" % [id, i], pos, 0.0, {})
	return r if not r.is_empty() else {"key": "", "p": pos, "yaw": 0.0, "props": {}, "over": {}}

# Knoten merken, die zu einem Spielobjekt gehören (nur im Editor gebraucht)
func _mark() -> Array:
	return [get_child_count(), nav.get_child_count(), deco.get_child_count()]

func _capture(key: String, mark: Array) -> void:
	if not ents.has(key):
		return
	var roots: = [self, nav, deco]
	for i in 3:
		var root: Node = roots[i]
		for k in range(mark[i], root.get_child_count()):
			var c: = root.get_child(k)
			if c is Node3D and c != nav and c != deco:
				c.set_meta("ent", key)
				ents[key].nodes.append(c)

func set_weather(kind: String) -> void:
	if weather:
		for c in weather.get_children():
			c.queue_free()
	if kind != "none" and kind != "":
		make_weather(kind, true)

func spawn_waiting(id: String) -> void:
	for spec in waiting.get(id, []):
		_make_enemy(spec)

func _make_enemy(spec: Array) -> void:
	var over: Dictionary = spec[3] if spec.size() > 3 else {}
	var type: String = String(over.get("kind", spec[0]))
	if EnemyData.get_type(type).is_empty():
		push_warning(G.t("Unbekannter Gegnertyp: ") + type)
		return
	var e: Enemy = DogEnemy.new() if type == "dog" else Enemy.new()
	e.init_type(type)
	LevelEdits.tune_enemy(e, over)
	e.position = spec[1]
	e.yaw = spec[2]
	if spec.size() > 4:
		e.set_meta("ent", spec[4])
	add_child(e)
	enemies.append(e)

func rf(a: float, b: float) -> float:
	return seed_rng.randf_range(a, b)


func environment(o: Dictionary):
	env_opts = o.duplicate(true)
	var eo: Dictionary = edits.get("env", {})
	for k in eo:
		var v = eo[k]
		if k in ["top", "hor", "bottom", "amb", "sun", "fog"]:
			o[k] = Color.from_string(String(v), o.get(k, Color.WHITE))
		elif k == "sun_rot":
			o[k] = LevelContent.v3(v)
		elif k != "weather" and k != "sky_image":
			o[k] = float(v)
	var we = WorldEnvironment.new()
	we.name = "WorldEnvironment"
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Gfx.make_sky(o)
	var pano: = LevelContent.load_texture(String(eo.get("sky_image", "")))
	if pano:
		var ps: = PanoramaSkyMaterial.new()
		ps.panorama = pano
		env.sky = Sky.new()
		env.sky.sky_material = ps
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = o.amb
	env.ambient_light_energy = o.get("amb_e", 0.9) * 1.25
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = o.get("exposure", 1.05) * 1.08
	env.fog_enabled = true
	env.fog_light_color = o.fog
	env.fog_density = o.get("fog_d", 0.008)
	env.fog_sky_affect = o.get("fog_sky", 0.25)
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.95
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_brightness = float(G.cfg.brightness)
	env.adjustment_saturation = o.get("sat", 0.95) * 0.68
	# Volumetrischer Nebel für Tiefe
	env.volumetric_fog_density = o.get("vol_d", 0.018)
	env.volumetric_fog_albedo = o.fog.lerp(Color(0.8, 0.8, 0.82), 0.5)
	env.volumetric_fog_emission = o.fog
	env.volumetric_fog_emission_energy = 0.1
	env.volumetric_fog_length = 70.0
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_sky_affect = 0.2
	Gfx.apply_env(env)
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = o.sun
	sun.light_energy = o.get("sun_e", 1.2)
	sun.rotation = o.get("sun_rot", Vector3(-0.7, 2.6, 0))
	sun.shadow_enabled = Gfx.v("g_shadows") > 0
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)

# Örtliche Nebelschwade (Bodennebel, Lichtschächte)
func note(id: String, pos: Vector3):
	var t = Story.NOTES[id]
	var paper = box(pos + Vector3(0, 0.02, 0), Vector3(0.34, 0.02, 0.44), "cloth_white", Vector3(0, 0.4, 0), false)
	paper.name = "note_" + id
	var p = Fx.particles(Color(1.0, 0.75, 0.4), 8, 0.035, 1.6)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18
	p.gravity = Vector3(0, 0.3, 0)
	p.position = pos + Vector3(0, 0.2, 0)
	add_child(p)
	var n = Interactable.new(G.t("Lesen: ") + G.t(t[0]), func(): G.main.menus.dialog(t[0], t[1], Callable()), 0.4)
	add_child(n)
	n.position = pos

func mist(center: Vector3, size: Vector3, density: float, col: Color):
	var f = FogVolume.new()
	f.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	f.size = size
	var m = FogMaterial.new()
	m.density = density
	m.albedo = col
	m.height_falloff = 0.2
	m.edge_fade = 0.4
	f.material = m
	add_child(f)
	f.position = center

func moon(pos: Vector3, r: float, col: Color):
	var mi = MeshInstance3D.new()
	var s = SphereMesh.new()
	s.radius = r
	s.height = r * 2
	mi.mesh = s
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.albedo_texture = Lib.tex("noise.jpg")
	m.disable_fog = true
	mi.material_override = m
	add_child(mi)
	mi.position = pos

func make_weather(kind: String, forced_: = false):
	# Ein im Editor gewähltes Wetter ersetzt das aus dem Gebietscode
	if not forced_ and String(edits.get("env", {}).get("weather", "")) != "":
		return
	if not forced_:
		weather_kinds.append(kind)
	if weather == null:
		weather = Node3D.new()
		weather.name = "Weather"
		add_child(weather)
	var p: CPUParticles3D
	match kind:
		"snow":
			p = Fx.particles(Color(0.85, 0.9, 1.0, 0.85), 600, 0.042, 7.0, true, "snow.png")
			p.gravity = Vector3(0.35, -0.55, 0.2)
			p.damping_min = 0.1
			p.damping_max = 0.4
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.6
			p.spread = 180
		"rain":
			p = CPUParticles3D.new()
			var q = QuadMesh.new()
			q.size = Vector2(0.07, 0.8)
			var m = Fx.flat(Color(0.62, 0.72, 0.92, 0.4))
			m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			m.albedo_texture = Lib.tex("rain.png")
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			q.material = m
			p.mesh = q
			p.amount = 900
			p.lifetime = 0.9
			p.gravity = Vector3(1.0, -18, 0)
			p.spread = 2
			p.direction = Vector3.DOWN
			p.initial_velocity_min = 6
			p.initial_velocity_max = 9
			p.color_ramp = Fx._ramp("soft.png")
		"asche", "glutasche", "sporen", "gold", "hof", "blaetter":
			# Schwebeteilchen je Biom: [Farbe, Anzahl, Größe, Bild, Schwerkraft]
			var d: Array = {
				"asche": [Color(0.62, 0.56, 0.52, 0.55), 260, 0.035, "snow.png", Vector3(0.2, -0.18, 0.12)],
				"glutasche": [Color(0.34, 0.24, 0.2, 0.7), 200, 0.04, "snow.png", Vector3(0.35, -0.1, 0.15)],
				"sporen": [Color(0.62, 1.0, 0.72, 0.55), 180, 0.022, "soft.png", Vector3(0.02, 0.04, 0.02)],
				"gold": [Color(1.0, 0.78, 0.36, 0.75), 160, 0.022, "flare.png", Vector3(0.3, 0.02, 0.1)],
				"hof": [Color(1.0, 0.72, 0.34, 0.6), 110, 0.02, "soft.png", Vector3(0.05, 0.16, 0.03)],
				"blaetter": [Color(0.3, 0.34, 0.2, 0.9), 90, 0.06, "leaf.png", Vector3(3.2, -0.5, 1.2)],
			}[kind]
			p = Fx.particles(d[0], d[1], d[2], 7.0, kind == "sporen" or kind == "gold" or kind == "hof", d[3])
			p.gravity = d[4]
			p.spread = 180
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.45
		_:
			p = Fx.particles(Color(1.0, 0.55, 0.2, 0.85), 200, 0.022, 7.0, true, "spark.png")
			p.gravity = Vector3(0.25, 0.12, 0.1)
			p.spread = 180
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(18, 1.0 if kind == "rain" else 6.0, 18)
	p.position.y = 11.0 if kind == "rain" else 5.0
	p.local_coords = false
	p.preprocess = 5.0
	weather.add_child(p)

func _process(_d):
	_check_hints()
	if weather and G.main and G.main.cam_rig:
		var c = get_viewport().get_camera_3d()
		if c:
			weather.global_position = Vector3(c.global_position.x, c.global_position.y - 2.0, c.global_position.z)


func box(center: Vector3, size: Vector3, mat: String, rot: = Vector3.ZERO, collide: = true, visible_mesh: = true) -> Node3D:
	if _carve(center, size, mat, rot, collide, visible_mesh):
		return Node3D.new()
	mat = ground_name(mat)
	var root: Node3D
	if collide:
		root = StaticBody3D.new()
		var cs = CollisionShape3D.new()
		var sh = BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		root.add_child(cs)
		nav.add_child(root)
	else:
		root = Node3D.new()
		deco.add_child(root)
	if visible_mesh:
		var mi = MeshInstance3D.new()
		mi.mesh = unit_box()
		mi.scale = size
		mi.material_override = Lib.world(mat)
		root.add_child(mi)
	root.position = center
	root.rotation = rot
	return root


# Gebiete ersetzen die Standardböden durch ihren eigenen (flora.gd)
func ground_name(mat: String) -> String:
	if raw_mats:
		return mat
	return Flora.AREA_GROUND.get(area, {}).get(mat, mat)


func floor_(x0: float, z0: float, x1: float, z1: float, y: = 0.0, mat: = "cobble", thick: = 1.0):
	box(Vector3((x0 + x1) / 2.0, y - thick / 2.0, (z0 + z1) / 2.0), Vector3(x1 - x0, thick, z1 - z0), mat)


func cliff(x0: float, z0: float, x1: float, z1: float, y: float, depth: = 40.0, mat: = "rock_dark"):
	box(Vector3((x0 + x1) / 2.0, y - 1.0 - depth / 2.0, (z0 + z1) / 2.0), Vector3((x1 - x0) * 0.96, depth, (z1 - z0) * 0.96), mat, Vector3.ZERO, false)

	for side in 4:
		var length = (x1 - x0) if side < 2 else (z1 - z0)
		var n = int(length / 9.0)
		for i in n:
			var t = (i + 0.5) / n
			var p = Vector3(lerp(x0, x1, t), 0, lerp(z0, z1, 0.02 if side == 0 else 0.98))
			if side >= 2:
				p = Vector3(lerp(x0, x1, 0.02 if side == 2 else 0.98), 0, lerp(z0, z1, t))
			var top = y - rf(2.0, 3.5)
			box(Vector3(p.x, top - depth / 2.0, p.z), Vector3(1.4, depth, 1.4), mat, Vector3.ZERO, false)
			box(Vector3(p.x, top + 0.2, p.z), Vector3(1.7, 0.4, 1.7), "stone_dark", Vector3.ZERO, false)


func wall(a: Vector2, b: Vector2, y: = 0.0, h: = 4.0, mat: = "brick", thick: = 0.8, crenel: = false):
	var d = b - a
	var l = d.length()
	var ang = - atan2(d.y, d.x)
	var c = (a + b) / 2.0
	box(Vector3(c.x, y + h / 2.0, c.y), Vector3(l, h, thick), mat, Vector3(0, ang, 0))
	box(Vector3(c.x, y + h + 0.15, c.y), Vector3(l + 0.1, 0.3, thick + 0.25), "stone", Vector3(0, ang, 0), false)
	box(Vector3(c.x, y + 0.25, c.y), Vector3(l + 0.05, 0.5, thick + 0.2), "stone_dark", Vector3(0, ang, 0), false)
	var n = int(l / 5.0)
	for i in n:
		var p = a + d * ((i + 0.5) / n)
		var nrm = Vector2( - d.y, d.x).normalized() * (thick / 2.0 + 0.1)
		for s in [1.0, -1.0]:
			box(Vector3(p.x + nrm.x * s, y + h * 0.45, p.y + nrm.y * s), Vector3(0.5, h * 0.9, 0.35), "stone", Vector3(0, ang, 0), false)
	if crenel:
		var k = int(l / 1.6)
		for i in k:
			var p = a + d * ((i + 0.5) / k)
			box(Vector3(p.x, y + h + 0.7, p.y), Vector3(0.8, 0.8, thick), mat, Vector3(0, ang, 0), false)


func stairs(a: Vector3, b: Vector3, width: float, mat: = "stone"):
	var d = b - a
	var flat = Vector2(d.x, d.z).length()
	var l = d.length()
	var yw = atan2(d.x, d.z)
	var pitch = - atan2(d.y, flat)
	var mid = (a + b) / 2.0
	var basis = Basis(Vector3.UP, yw) * Basis(Vector3.RIGHT, pitch)
	var body = box(mid - basis.y * 0.25, Vector3(width, 0.5, l + 0.3), mat, Vector3.ZERO, true, false)
	body.basis = basis
	var steps = max(2, int(abs(d.y) / 0.3))
	# Jede Stufe reicht bis unter das untere Ende, damit man nicht unter die Treppe schauen kann
	var base = minf(a.y, b.y) - 0.6
	for i in steps:
		var f = (i + 0.5) / steps
		var p = a.lerp(b, f)
		var top = a.y + d.y * (float(i + 1) / steps if d.y > 0 else float(i) / steps) - 0.075
		box(Vector3(p.x, (top + base) / 2.0, p.z), Vector3(width, top - base, flat / steps + 0.04), mat, Vector3(0, yw, 0), false)

func prop(n: String, pos: Vector3, yaw: = 0.0, scale: = Vector3.ONE, collide: = false, override: = {}) -> Node3D:
	if n.begins_with("spire") or n == "cathedral":

		override = override.merged({"glass": Lib.emat("far_glass", Color(0.75, 0.36, 0.1), 0.55)})
	for k in override.keys():
		if override[k] is String and (String(override[k]).begins_with("rock") or String(override[k]) in ["obsidian", "ash_rock", "ash_floor", "ash_dark"]):
			override = override.merged({k: Lib.world(override[k])}, true)
	var mi = Lib.prop(n, override)
	deco.add_child(mi)
	mi.position = pos
	mi.rotation.y = yaw
	mi.scale = scale
	if collide:
		var bb = mi.mesh.get_aabb()
		var size = bb.size * scale
		if n.begins_with("pillar") or n.begins_with("statue"):
			cylinder_col(pos, min(size.x, size.z) * 0.4, size.y)
		else:
			var c = pos + Basis(Vector3.UP, yaw) * (bb.get_center() * scale)
			box(c, size * Vector3(0.9, 1.0, 0.9), "stone", Vector3(0, yaw, 0), true, false)
	return mi

func cylinder_col(pos: Vector3, r: float, h: float):
	var sb = StaticBody3D.new()
	var cs = CollisionShape3D.new()
	var sh = CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	cs.position.y = h / 2.0
	sb.add_child(cs)
	nav.add_child(sb)
	sb.position = pos


static var aged: = {}
static func _age(root: Node):
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == Lib.fass_mesh:
			continue  # behält seine eigenen Farben
		for i in mi.mesh.get_surface_count():
			var src = mi.mesh.surface_get_material(i)
			if src == null:
				continue
			if not aged.has(src):
				var m = src.duplicate()
				m.albedo_color = Color(0.46, 0.38, 0.32)
				m.roughness = 0.9
				m.normal_enabled = true
				m.normal_texture = Lib.tex("wood_nrm.jpg")
				m.uv1_triplanar = false
				m.detail_enabled = false
				aged[src] = m
			mi.set_surface_override_material(i, aged[src])

func dungeon(n: String, pos: Vector3, yaw: = 0.0, s: = 0.75, collide: = 0.0) -> Node3D:
	var m = Lib.dungeon(n)
	deco.add_child(m)
	m.position = pos
	m.rotation.y = yaw
	m.scale = Vector3.ONE * s
	if Lib.FASS.has(n):
		# Das neue Fass bringt eigene Farben mit und ist schlanker als das alte
		if n in ["barrel_large", "barrel_small"]:
			collide = minf(collide, Lib.fass_mesh.get_aabb().size.x * 0.5 * Lib.FASS[n] * s + 0.03)
	else:
		_age(m)
	if collide > 0:
		cylinder_col(pos, collide, 1.2)
	return m

func nature(n: String, pos: Vector3, s: = 1.0, yaw: = -100.0, collide: = 0.0) -> Node3D:
	var rep = Flora.replacement(area, n, pos)
	var m: Node3D = Lib.nature(n) if rep.is_empty() else Lib.prop(rep[0])
	if not rep.is_empty():
		s *= rep[1]
	deco.add_child(m)
	m.position = pos
	m.rotation.y = rf(0, TAU) if yaw == -100.0 else yaw
	m.scale = Vector3.ONE * s
	if collide > 0:
		cylinder_col(pos, collide, 3.0)
	return m

func scatter(names: Array, x0: float, z0: float, x1: float, z1: float, y: float, count: int, smin: = 0.6, smax: = 1.2):
	for i in count:
		nature(names[i % names.size()], Vector3(rf(x0, x1), y, rf(z0, z1)), rf(smin, smax))

func balustrade(a: Vector3, b: Vector3, collide: = true):
	var d = b - a
	var l = Vector2(d.x, d.z).length()
	var n = max(1, int(round(l / 3.0)))
	var yw = atan2(d.x, d.z) + PI / 2.0
	for i in n:
		prop("balustrade", a.lerp(b, (i + 0.5) / n), yw, Vector3(l / n / 3.0, 1, 1))
	if collide:
		box((a + b) / 2.0 + Vector3(0, 0.6, 0), Vector3(0.3, 1.2, l), "stone", Vector3(0, atan2(d.x, d.z), 0), true, false)


func rail(a: Vector3, b: Vector3):
	var d = b - a
	var flat = Vector2(d.x, d.z).length()
	var yw = atan2(d.x, d.z)
	var basis = Basis(Vector3.UP, yw) * Basis(Vector3.RIGHT, - atan2(d.y, flat))
	var mid = (a + b) / 2.0
	var col = box(mid + Vector3(0, 0.6, 0), Vector3(0.24, 1.5, d.length()), "stone", Vector3.ZERO, true, false)
	col.basis = basis
	var mat: String = {"mond": "brick_blue", "vorstadt": "brick", "hub": "brick", "sturm": "brick_dark"}.get(area, "stone")
	if abs(d.y) < 0.2 and flat >= 2.4:
		var n = max(1, int(round(flat / 3.0)))
		for i in n:
			prop("balustrade", a.lerp(b, (i + 0.5) / n), yw + PI / 2.0, Vector3(flat / n / 3.0, 1, 1))
		return

	for part in [[0.3, Vector3(0.34, 0.75, d.length()), mat], [0.74, Vector3(0.46, 0.14, d.length() + 0.04), "stone"]]:
		var m = box(mid + Vector3(0, part[0], 0), part[1], part[2], Vector3.ZERO, false)
		m.basis = basis

func rails():
	for s in Rails.SEGMENTS.get(area, []):
		rail(Vector3(s[0], s[1], s[2]), Vector3(s[3], s[4], s[5]))


func house(x0: float, z0: float, x1: float, z1: float, h: float, y: = 0.0, mat: = "brick"):
	var c = Vector3((x0 + x1) / 2.0, y + h / 2.0, (z0 + z1) / 2.0)
	var w = x1 - x0
	var dz = z1 - z0
	box(c, Vector3(w, h, dz), mat)
	box(Vector3(c.x, y + h + 0.15, c.z), Vector3(w + 0.5, 0.35, dz + 0.5), "stone_dark", Vector3.ZERO, false)
	var roof = MeshInstance3D.new()
	var pm = PrismMesh.new()
	var along_z = dz >= w
	pm.size = Vector3((w if along_z else dz) + 0.6, min(w, dz) * 0.55, (dz if along_z else w) + 0.4)
	roof.mesh = pm
	roof.material_override = Lib.world("roof")
	deco.add_child(roof)
	roof.position = Vector3(c.x, y + h + pm.size.y / 2.0 + 0.3, c.z)
	roof.rotation.y = 0.0 if along_z else PI / 2.0

	for side in 4:
		var length = w if side < 2 else dz
		var n = int(length / 3.2)
		for i in n:
			for level in max(1, int((h - 1.0) / 3.0)):
				var t = (i + 0.5) / n
				var p: Vector3
				var yw: = 0.0
				match side:
					0:
						p = Vector3(lerp(x0, x1, t), 0, z0 - 0.02);yw = PI
					1:
						p = Vector3(lerp(x0, x1, t), 0, z1 + 0.02);yw = 0.0
					2:
						p = Vector3(x0 - 0.02, 0, lerp(z0, z1, t));yw = - PI / 2
					_:
						p = Vector3(x1 + 0.02, 0, lerp(z0, z1, t));yw = PI / 2
				p.y = y + 1.4 + level * 3.0
				var lit = rf(0, 1) < 0.12
				box(p, Vector3(0.9, 1.5, 0.12), "stone_dark", Vector3(0, yw, 0), false)
				var g = box(p + Basis(Vector3.UP, yw) * Vector3(0, 0, 0.07), Vector3(0.6, 1.2, 0.02), "iron", Vector3(0, yw, 0), false)
				if lit:
					g.get_child(0).material_override = Lib.emat("window_lit", Color(0.85, 0.42, 0.12), 0.75)
				box(p + Vector3(0, 0.85, 0), Vector3(1.15, 0.2, 0.28), "stone", Vector3(0, yw, 0), false)


# ---- Bauten aus assets/haus. Jeder Typ hat eine intakte und eine verfallene Fassung.
# x, z: Grundfläche im Modell (Haustür nach +z), max_h: größte Höhenskalierung.
const BAUTEN: = {
	"haus": {"ganz": "Duesterhaus_3755", "ruine": "Ruine_Duesterhaus_1192", "x": Vector2(-4.3, 3.45), "z": Vector2(-3.1, 3.55), "max_h": 1.45},
	"gut": {"ganz": "Duestergut_3932", "ruine": "Ruine_Duestergut_1966", "x": Vector2(-4.3, 4.9), "z": Vector2(-2.5, 5.3), "max_h": 1.35},
	"turm": {"ganz": "Duesterturm_3068", "ruine": "Ruine_Duesterturm_1546", "x": Vector2(-2.2, 3.6), "z": Vector2(-2.4, 2.5), "max_h": 1.25},
	"huette": {"ganz": "Duesterhuette_1302", "ruine": "Ruine_Duesterhuette_786", "x": Vector2(-2.6, 2.3), "z": Vector2(-2.05, 2.2), "max_h": 1.5},
}
static var bau_mesh: = {}
static func bau(typ: String, art: = "ganz") -> Mesh:
	var n: String = BAUTEN[typ][art]
	if not bau_mesh.has(n):
		var src = Lib.model("res://assets/haus/%s.glb" % n)
		bau_mesh[n] = (src if src is MeshInstance3D else src.find_children("*", "MeshInstance3D", true, false)[0]).mesh
		src.free()
	return bau_mesh[n]

# Füllt das Grundstück x0..x1, z0..z1 mit Häusern. front: Himmelsrichtung der Haustüren
# ("n" = -z, "s" = +z, "e" = +x, "w" = -x). reihen: Bautypen je Reihe, vordere zuerst,
# von der Straße aus gesehen links nach rechts; die hintere Reihe schaut nach hinten.
# Die Sperren füllen das ganze Grundstück, nur der Vorhof eines Guts bleibt offen.
func haus(x0: float, z0: float, x1: float, z1: float, h: float, front: String, reihen: Array, y: = 0.0):
	var w = x1 - x0
	var dz = z1 - z0
	var c = Vector3((x0 + x1) / 2.0, y, (z0 + z1) / 2.0)
	# Zufallszahlen wie die Fenster in house() verbrauchen, damit alle übrigen Requisiten stehen bleiben
	for length in [w, w, dz, dz]:
		for i in int(length / 3.2) * max(1, int((h - 1.0) / 3.0)):
			rf(0, 1)
	var yaw: float = {"s": 0.0, "e": PI / 2, "n": PI, "w": -PI / 2}[front]
	var breit = w if front in ["n", "s"] else dz
	var tief = dz if front in ["n", "s"] else w
	var tiefen = []
	var summe = 0.0
	for r in reihen:
		var t = 0.0
		for typ in r:
			t = maxf(t, BAUTEN[typ].z.y - BAUTEN[typ].z.x)
		tiefen.append(t)
		summe += t
	var z = tief / 2.0
	for j in reihen.size():
		var d: float = tief * tiefen[j] / summe
		var rot = yaw if j == 0 else yaw + PI
		var o = c + Basis(Vector3.UP, yaw) * Vector3(0, 0, z - d / 2.0)
		z -= d
		var anteil = 0.0
		for typ in reihen[j]:
			anteil += (BAUTEN[typ].x.y - BAUTEN[typ].x.x) / (BAUTEN[typ].z.y - BAUTEN[typ].z.x)
		var u = -breit / 2.0
		for typ in reihen[j]:
			var t: Dictionary = BAUTEN[typ]
			var mx: float = t.x.y - t.x.x
			var mz: float = t.z.y - t.z.x
			var b0: float = breit * mx / mz / anteil
			_hausteil(typ, o, rot, u + b0 / 2.0, Vector2(b0, d), h)
			u += b0

func _hausteil(typ: String, o: Vector3, rot: float, u: float, g: Vector2, h: float):
	var t: Dictionary = BAUTEN[typ]
	var b = Basis(Vector3.UP, rot)
	var sx: float = g.x / (t.x.y - t.x.x)
	var sz: float = g.y / (t.z.y - t.z.x)
	var sy = minf(sqrt(sx * sz), t.max_h)
	var mi = MeshInstance3D.new()
	mi.mesh = bau(typ)
	deco.add_child(mi)
	mi.transform = Transform3D(b * Basis.from_scale(Vector3(sx, sy, sz)), o + b * Vector3(u - (t.x.x + t.x.y) / 2.0 * sx, 0, -(t.z.x + t.z.y) / 2.0 * sz))
	if typ == "gut":
		# Haupthaus und linker Flügel, dazwischen bleibt der Vorhof frei
		var haupt = 5.1 * sz
		var fluegel = 4.1 * sx
		box(o + b * Vector3(u, h / 2.0, -g.y / 2.0 + haupt / 2.0), Vector3(g.x, h, haupt), "brick_dark", Vector3(0, rot, 0), true, false)
		box(o + b * Vector3(u - g.x / 2.0 + fluegel / 2.0, h / 2.0, haupt / 2.0), Vector3(fluegel, h, g.y - haupt), "brick_dark", Vector3(0, rot, 0), true, false)
	else:
		box(o + b * Vector3(u, h / 2.0, 0), Vector3(g.x, h, g.y), "brick_dark", Vector3(0, rot, 0), true, false)
	if typ == "haus":
		# Hofmauer hinter dem Unterstand schließt die Lücke zum Nachbarn
		deco_box(o + b * Vector3(u - g.x / 2.0 + sx, 1.3, -g.y / 2.0 + 0.3 * sz), Vector3(2.0 * sx, 2.6, 0.4), "brick_dark", Vector3(0, rot, 0))

# Begehbare Ruine eines Bautyps, Tür nach +z bei yaw 0. Fest sind Mauern, Kamin und Schutt;
# Balken, Ranken und Bodenplatten nicht, damit niemand an Kleinteilen hängen bleibt.
# Vorderwand: [Dreiecke der Wand im Modell, x links, x rechts, Türöffnung links, rechts, z vorn/hinten Mitte, Dicke].
# Die Öffnung ist in der Kollision etwas breiter als im Bild, damit auch Gegner hindurchpassen.
const RUINEN_TOR: = {
	"haus": [154, -2.3, 2.32, -1.25, 0.25, 2.71, 0.45],
	"gut": [168, -0.7, 4.32, -0.2, 1.45, 2.01, 0.45],
	"turm": [202, -1.75, 1.8, -0.72, 0.72, 1.57, 0.5],
	"huette": [122, -1.75, 1.76, -1.05, 0.35, 1.9, 0.45],
}
static var ruinen_kol: = {}
static func _ruinen_flaechen(typ: String) -> PackedVector3Array:
	if ruinen_kol.has(typ):
		return ruinen_kol[typ]
	var arr = bau(typ, "ruine").surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var an_ort = {}
	var chef = PackedInt32Array()
	var ecke = PackedInt32Array()
	for v in vs:
		var k = Vector3i((v * 1000.0).round())
		if not an_ort.has(k):
			an_ort[k] = chef.size()
			chef.append(chef.size())
		ecke.append(an_ort[k])
	var find = func(a: int) -> int:
		while chef[a] != a:
			chef[a] = chef[chef[a]]
			a = chef[a]
		return a
	for i in range(0, ids.size(), 3):
		var a = find.call(ecke[ids[i]])
		chef[find.call(ecke[ids[i + 1]])] = a
		chef[find.call(ecke[ids[i + 2]])] = find.call(a)
	var teile = {}
	for i in range(0, ids.size(), 3):
		var a = find.call(ecke[ids[i]])
		if not teile.has(a):
			teile[a] = PackedVector3Array()
		for k in 3:
			teile[a].append(vs[ids[i + k]])
	var out = PackedVector3Array()
	for t in teile.values():
		var n: int = t.size() / 3
		var bb = AABB(t[0], Vector3.ZERO)
		for v in t:
			bb = bb.expand(v)
		if n > 100 and absf(bb.get_center().z - RUINEN_TOR[typ][5]) < 0.15 and absf(bb.position.x - RUINEN_TOR[typ][1]) < 0.15:
			continue # Vorderwand kommt als zwei Kästen aus ruine()
		if typ == "turm" and n == 50 and t[0].x > 0.6 and t[0].z > -0.6 and t[1].x > 0.6:
			continue # der Schutthügel am Turm ragt sonst in die Tür
		if n >= 22 and not n in [70, 90]:
			out.append_array(t)
	ruinen_kol[typ] = out
	return out

func ruine(typ: String, pos: Vector3, yaw: float, s: = 1.0):
	var mi = MeshInstance3D.new()
	mi.mesh = bau(typ, "ruine")
	deco.add_child(mi)
	mi.position = pos
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	var fl = _ruinen_flaechen(typ).duplicate()
	for i in fl.size():
		fl[i] *= s
	var sh = ConcavePolygonShape3D.new()
	sh.set_faces(fl)
	var cs = CollisionShape3D.new()
	cs.shape = sh
	var sb = StaticBody3D.new()
	sb.add_child(cs)
	nav.add_child(sb)
	sb.position = pos
	sb.rotation.y = yaw
	var b = Basis(Vector3.UP, yaw)
	var tor: Array = RUINEN_TOR[typ]
	for k in [[tor[1], tor[3]], [tor[4], tor[2]]]:
		box(pos + b * Vector3((k[0] + k[1]) / 2.0, 1.5, tor[5]) * s, Vector3(k[1] - k[0], 3.0, tor[6]) * s, "stone", Vector3(0, yaw, 0), true, false)
	if typ == "turm":
		box(pos + b * Vector3(2.7, 0.4, 1.2) * s, Vector3(2.0, 0.8, 2.2) * s, "stone", Vector3(0, yaw, 0), true, false)
		# Der Turmboden liegt höher: Podest und Rampe über den Stufen
		box(pos + b * Vector3(0, 0.26, 0.2) * s, Vector3(3.0, 0.52, 3.4) * s, "stone", Vector3(0, yaw, 0), true, false)
		var laenge = Vector2(1.7, 0.52).length() * s
		var steil = atan2(0.52, 1.7)
		var r = box(pos + b * Vector3(0, 0.26 - 0.1, 2.72) * s, Vector3(1.9 * s, 0.2 * s, laenge), "stone", Vector3.ZERO, true, false)
		r.basis = b * Basis(Vector3.RIGHT, steil)


func torch(pos: Vector3, col: = Color(1.0, 0.5, 0.15), s: = 0.7):
	# Wandfackel aus Blender (tools/blender/fackelhalter.py): Feuerkorb mit Glutbett und Krone, Schaft mit Spitze nach unten
	var k = 0.8 + 0.4 * s
	# Eigener Drehpunkt um die Flamme; "dynamic" haelt sie aus dem Zusammenfassen heraus,
	# damit sie in finish() zur Wand geneigt werden kann.
	var piv = Node3D.new()
	piv.position = pos
	piv.set_meta("dynamic", true)
	deco.add_child(piv)
	var n = Lib.prop("fackel")
	n.rotation.y = rf(0.0, TAU)
	n.scale = Vector3.ONE * k
	piv.add_child(n)
	Lib.follow(piv)
	wandfackeln.append([piv, pos, 1.02 * k])
	Fx.fire(deco, pos + Vector3(0, -0.06 * k, 0), s, col, true)

# Wandfackeln lehnen sich mit dem Schaft an die naechste Wand (Drehpunkt ist die Flamme),
# damit sie nicht frei an der Wand haengen. Laeuft, sobald die Waende im Physikraum stehen.
func _neige_fackeln():
	await get_tree().physics_frame
	await get_tree().physics_frame
	if wandfackeln.is_empty() or not is_inside_tree():
		return
	var space = get_world_3d().direct_space_state
	for f in wandfackeln:
		var n: Node3D = f[0]
		if not is_instance_valid(n) or not n.is_inside_tree():
			continue
		var pos: Vector3 = f[1]
		var L: float = f[2]
		var from: Vector3 = pos + Vector3(0, -0.45 * L, 0)
		var best_d: float = 2.5
		var dir: Vector3 = Vector3.ZERO
		for i in 8:
			var a: float = i * TAU / 8.0
			var d: Vector3 = Vector3(sin(a), 0, cos(a))
			var q = PhysicsRayQueryParameters3D.create(from, from + d * best_d, 1)
			q.hit_from_inside = true    # Fackel steckt schon in der Wand: Abstand 0, keine Neigung
			var hit = space.intersect_ray(q)
			if hit.is_empty() or absf(hit.normal.y) > 0.6:
				continue
			var dist: float = from.distance_to(hit.position)
			if dist < best_d:
				best_d = dist
				dir = d
		if dir == Vector3.ZERO:
			continue
		# Je weiter die Wand weg ist, desto staerker die Neigung (hoechstens rund 37 Grad)
		var winkel: float = asin(clampf(best_d / L, 0.0, 0.6))
		var achse: Vector3 = Vector3(-dir.z, 0.0, dir.x)
		n.basis = Basis(achse, winkel)

func brazier(pos: Vector3, col: = Color(1.0, 0.45, 0.1)):
	# Neue Feuerschale aus Blender (tools/blender/fackelhalter.py): Krone auf der Schale, Glutbett, Steinplatte
	prop("fackelhalter", pos, rf(0.0, TAU))
	cylinder_col(pos, 0.5, 1.2)
	cam_blocks.append([pos, 1.0, 2.6])    # auch nicht durch die Flammen schauen
	Fx.fire(deco, pos + Vector3(0, 1.06, 0), 1.3, col, true)

func lantern(pos: Vector3, col: = Color(1.0, 0.65, 0.3), energy: = 2.2):
	prop("lantern", pos)
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = 11.0
	deco.add_child(l)
	l.position = pos + Vector3(0, 2.6, 0)


func spawn(id: String, pos: Vector3, yaw: = 0.0):
	spawns[id] = [pos, yaw]

func bonfire(id: String, pos: Vector3, title: String):
	var r: = _ent("bonfire", id, pos, 0.0, {"title": title})
	if r.is_empty():
		return
	pos = r.p
	title = r.props.title
	var m: = _mark()
	prop("bonfire", pos)
	var fire = Fx.fire(deco, pos + Vector3(0, 0.25, 0), 0.85, Color(1.0, 0.55, 0.12), true)
	cylinder_col(pos, 0.35, 0.6)
	var it = Interactable.new("", func(): G.main.use_bonfire(id), 0.3)
	it.prompt = "Am Glutmal rasten"
	add_child(it)
	it.position = pos
	bonfire_nodes[id] = {"pos": pos, "title": title, "fire": fire}
	spawns[id] = [pos + Vector3(0, 0.1, -1.6), 0.0]
	fire.visible = editor or G.S.bonfires.has(id)
	_capture(r.key, m)

func light_bonfire(id: String):
	if bonfire_nodes.has(id) and is_instance_valid(bonfire_nodes[id].fire):
		bonfire_nodes[id].fire.visible = true

func enemy(type: String, pos: Vector3, yaw: = PI):
	var r: = _ent("enemy", "%s@%.1f,%.1f,%.1f" % [type, pos.x, pos.y, pos.z], pos, yaw, {"kind": type})
	if r.is_empty():
		return
	var spec: = [type, r.p, r.yaw, r.over, r.key]
	if String(r.props.get("spawn", "start")) == "event":
		var id: String = forced.get("id", ents[r.key].id)
		if not waiting.has(id):
			waiting[id] = []
		waiting[id].append(spec)
	else:
		enemy_list.append(spec)

func respawn():
	for e in enemies:
		if is_instance_valid(e):
			e.remove_from_group("enemy")
			e.queue_free()
	enemies.clear()
	for spec in enemy_list:
		_make_enemy(spec)

func item(id: String, pos: Vector3, kind: String, value, label: String):
	var r: = _ent("item", id, pos, 0.0, {"items": [{"kind": kind, "value": value, "label": label}]})
	if r.is_empty() or (not editor and G.flag("item_" + id)):
		return
	pos = r.p
	var m: = _mark()
	var n = Interactable.new()
	add_child(n)
	n.position = pos
	n.prompt = "Aufheben"
	var glow = Fx.particles(Color(0.7, 0.85, 1.0), 24, 0.06, 1.4)
	glow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	glow.emission_sphere_radius = 0.15
	glow.gravity = Vector3(0, 0.45, 0)
	glow.position.y = 0.25
	n.add_child(glow)
	var l = OmniLight3D.new()
	l.light_color = Color(0.6, 0.8, 1.0)
	l.light_energy = 0.9
	l.omni_range = 3.0
	l.position.y = 0.5
	n.add_child(l)
	n.action = func():
		G.set_flag("item_" + id)
		_give_all(r.props.items)
		n.remove_from_group("interact")
		n.queue_free()
	_capture(r.key, m)

func _give_all(items: Array):
	for it in items:
		var label: String = it.get("label", "")
		G.main.give(String(it.kind), it.get("value", 1), label if label != "" else LevelContent.item_label(it))

func chest(id: String, pos: Vector3, yaw: float, kind: String, value, label: String):
	var r: = _ent("chest", id, pos, yaw, {"items": [{"kind": kind, "value": value, "label": label}]})
	if r.is_empty():
		return
	pos = r.p
	yaw = r.yaw
	var m: = _mark()
	var opened = not editor and G.flag("item_" + id)
	var c = dungeon("chest_gold", pos, yaw, 0.7, 0.55)
	if opened:
		_capture(r.key, m)
		return
	var n = Interactable.new("Truhe öffnen", Callable(), 0.6)
	add_child(n)
	n.position = pos
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.4)
	l.light_energy = 0.8
	l.omni_range = 3.5
	l.position.y = 1.2
	n.add_child(l)
	n.action = func():
		G.set_flag("item_" + id)
		A.at("creak1", pos, 4)
		_give_all(r.props.items)
		Fx.burst(G.main.fx_root, pos + Vector3(0, 1, 0), Color(1.0, 0.8, 0.3), 40, 2.0, 0.05, 1.2, true, 1.0)
		n.remove_from_group("interact")
		n.queue_free()
	_capture(r.key, m)


func figure(pos: Vector3, yaw: float, outfit: Array, anim: String, override: = {}, body: = "cloth", female: = false, weapon: = "", scl: = 1.0) -> Rig:
	var r = Rig.new(female)
	add_child(r)
	r.position = pos
	r.rotation.y = yaw
	r.scale = Vector3.ONE * scl
	r.outfit(outfit, override, Lib.named(body))
	r.set_weapon(weapon)
	r.play(anim, 0.0)
	cylinder_col(pos, 0.4, 1.6)
	return r


func illusory_wall(id: String, center: Vector3, size: Vector3, mat: = "brick"):
	var r: = _ent("illusion", id, center, 0.0, {"size": [size.x, size.y, size.z], "mat": mat})
	if r.is_empty() or G.flag("wall_" + id):
		return
	center = r.p
	size = LevelContent.v3(r.props.size, size)
	mat = String(r.props.mat)
	var m: = _mark()
	var w = box(center, size, mat)
	nav.remove_child(w)
	add_child(w)
	var n = Interactable.new("Die Wand untersuchen", Callable(), 0.4)
	n.set_meta("shared", true)
	add_child(n)
	n.add_to_group("secret")
	n.position = Vector3(center.x, center.y - size.y / 2.0, center.z)
	n.action = func():
		G.set_flag("wall_" + id)
		A.at("magic-3", n.global_position, 4, 0.7)
		A.play("confirmation_001", -2)
		Fx.burst(G.main.fx_root, center, Color(0.7, 0.8, 1.0), 80, 3.0, 0.1, 1.2, true, 0.0)
		G.main.hud.subtitle("Die Wand war nur eine Illusion.", 2.5)
		w.queue_free()
		n.remove_from_group("interact")
		n.queue_free()
	_capture(r.key, m)


func gate_and_lever(id: String, gate_pos: Vector3, gate_yaw: float, lever_pos: Vector3):
	var opened = G.flag("gate_" + id)
	var rg: = _part(id, 0, gate_pos)
	var rl: = _part(id, 1, lever_pos)
	gate_pos = rg.p
	lever_pos = rl.p
	var m: = _mark()
	var gate = StaticBody3D.new()
	add_child(gate)
	gate.position = gate_pos
	gate.rotation.y = gate_yaw
	gate.add_child(Lib.prop("portcullis"))
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(4.2, 4.6, 0.35)
	cs.shape = sh
	cs.position.y = 2.3
	gate.add_child(cs)
	_capture(rg.key, m)
	m = _mark()
	# Hebel aus Blender (tools/blender/schalter.py): Steinsockel mit Lagerbock, Arm dreht um x
	var post = Node3D.new()
	post.set_meta("hide_in_theme", true)
	add_child(post)
	post.position = lever_pos
	post.add_child(Lib.prop("hebel"))
	var handle = Node3D.new()
	handle.position = Vector3(0, 0.83, 0)
	handle.rotation.x = 0.65
	handle.set_meta("dynamic", true)
	handle.add_child(Lib.prop("hebel_griff"))
	post.add_child(handle)
	Lib.follow(gate)
	Lib.follow(handle)
	var n = Interactable.new("Hebel ziehen", Callable(), 0.3)
	n.set_meta("shared", true)
	add_child(n)
	n.position = lever_pos
	gate_levers[id] = {"gate": gate, "handle": handle, "n": n, "gate_pos": gate_pos, "opened": opened}
	_capture(rl.key, m)
	if opened:
		gate.position.y -= 4.6
		handle.rotation.x = -0.65
		n.remove_from_group("interact")
		return
	n.action = func():
		G.set_flag("gate_" + id)
		n.remove_from_group("interact")
		A.at("creak2", lever_pos, 6, 0.7)
		A.at("impactMetal_heavy_002", gate_pos, 8, 0.6)
		create_tween().tween_property(handle, "rotation:x", -0.65, 0.4)
		create_tween().tween_property(gate, "position:y", gate_pos.y - 4.6, 2.0)
		G.main.hud.subtitle("Irgendwo fährt ein Gitter in den Boden. Eine Abkürzung ist offen.", 3.0)
		G.save_game()


# Gänge zu den Nachbargebieten (siehe links.gd)
var cuts: = []
var raw_mats: = false	# Gänge sehen in jedem Gebiet gleich aus
var gates: = []
var tunnel_env: = {}
var phase_boxes: = {}	# "boss:phase" -> Node3D mit Objekten nur dieser Phase
var passage_off: = {}	# Zielgebiet -> im Editor geänderter oder gelöschter Durchgang

# Ein Tor in einem abgetragenen Gang verschwindet, sobald seine Bedingung erfüllt ist
func open_passages():
	for e in gates.duplicate():
		if Links.is_open(e[0]) and is_instance_valid(e[1]):
			gates.erase(e)
			var g: Node3D = e[1]
			var tw: = g.create_tween()
			tw.tween_property(g, "position:y", g.position.y - Links.H - 0.5, 2.5)
			tw.tween_callback(g.queue_free)
			A.at("creak1", g.position, 4, 0.6)

func in_cut(p: Vector3) -> bool:
	for c in cuts:
		if c.has_point(p):
			return true
	return false

# Achsparallelen Quader um die Gänge herum zerlegen; liefert false, wenn nichts zu schneiden ist
func _carve(center: Vector3, size: Vector3, mat: String, rot: Vector3, collide: bool, visible_mesh: bool) -> bool:
	if cuts.is_empty() or absf(rot.x) > 0.01 or absf(rot.z) > 0.01:
		return false
	var q: = fposmod(rot.y, PI / 2.0)
	if q > 0.02 and q < PI / 2.0 - 0.02:
		return false
	var s: = size
	if absf(sin(rot.y)) > 0.7:
		s = Vector3(size.z, size.y, size.x)
	var box_: = AABB(center - s / 2.0, s)
	for c in cuts:
		if not box_.intersects(c.grow(-0.01)):
			continue
		var i: AABB = box_.intersection(c)
		var lo: = box_.position
		var hi: = box_.end
		var parts: = [[lo, Vector3(i.position.x, hi.y, hi.z)], [Vector3(i.end.x, lo.y, lo.z), hi],
			[Vector3(i.position.x, lo.y, lo.z), Vector3(i.end.x, hi.y, i.position.z)], [Vector3(i.position.x, lo.y, i.end.z), Vector3(i.end.x, hi.y, hi.z)],
			[Vector3(i.position.x, lo.y, i.position.z), Vector3(i.end.x, i.position.y, i.end.z)], [Vector3(i.position.x, i.end.y, i.position.z), Vector3(i.end.x, hi.y, i.end.z)]]
		for p in parts:
			var d: Vector3 = p[1] - p[0]
			if d.x > 0.05 and d.y > 0.05 and d.z > 0.05:
				box((p[0] + p[1]) / 2.0, d, mat, Vector3.ZERO, collide, visible_mesh)
		return true
	return false

# Im Gang gleicht sich die Stimmung an ein neutrales Dunkel an und die Spielfigur wechselt das Gebiet
func _physics_process(_delta):
	var p = G.main.player
	if p == null or env == null or not G.main.in_game:
		return
	var f: = 0.0
	var deep: = false
	for l in Links.of(area):
		if passage_off.has(l.to[0]):
			continue
		var q: = Links.local_pos(l.mouth, l.yaw, p.global_position)
		if not Links.inside(q):
			continue
		f = clampf((q.z - 1.0) / 8.0, 0.0, 1.0)
		deep = q.z > 9.0
		if q.x > Links.MID.x + 0.3 and q.z > 9.0 and q.z < 17.0:
			G.main.walk_through.call_deferred(l)
	_tunnel_mood(f)
	# tief im Gang spiegelt nichts mehr den Himmel des Gebiets
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if deep else Environment.REFLECTION_SOURCE_BG

const DARK: = {"ambient_light_color": Color(0.6, 0.52, 0.45), "ambient_light_energy": 2.5, "fog_light_color": Color(0.05, 0.045, 0.045), "fog_density": 0.012,
	"tonemap_exposure": 1.3, "adjustment_saturation": 0.6, "glow_intensity": 0.6, "volumetric_fog_density": 0.012, "volumetric_fog_albedo": Color(0.3, 0.3, 0.3), "volumetric_fog_emission": Color(0.05, 0.045, 0.045)}

func _tunnel_mood(f: float):
	if f <= 0.0 and tunnel_env.is_empty():
		return
	if tunnel_env.is_empty():
		for k in DARK:
			tunnel_env[k] = env.get(k)
		tunnel_env["sun"] = sun.light_energy
	for k in DARK:
		env.set(k, lerp(tunnel_env[k], DARK[k], f))
	sun.light_energy = lerpf(tunnel_env.sun, 0.0, f)
	if weather:
		weather.visible = f < 0.3
	if f <= 0.0:
		tunnel_env = {}

# Gewitter über einer Lichtung: hier wartet etwas
func thunder_spot(c: Vector3, r: float):
	var t: = Timer.new()
	t.wait_time = 1.7
	t.autostart = true
	add_child(t)
	t.timeout.connect(func():
		var at: = c + Vector3(randf_range(-r, r), 0.1, randf_range(-r, r))
		Fx.bolt(G.main.fx_root, at + Vector3(randf_range(-3, 3), 34.0, randf_range(-3, 3)), at, Color(0.7, 0.85, 1.0))
		if G.main.player and G.main.player.global_position.distance_to(at) < 50.0:
			A.at("thunder-1", at, -6, randf_range(0.8, 1.2)))
	glow(c + Vector3(0, 6, 0), Color(0.55, 0.7, 1.0), 2.5, 24.0)

func fog(pos: Vector3, width: float, boss_id: String, boss_pos: Vector3, center: Vector3, radius: float):
	var r: = _ent("boss", boss_id, boss_pos, PI, {"boss": boss_id})
	if r.is_empty():
		return
	boss_pos = r.p
	Boss.over[boss_id] = r.over
	var a = {"center": center, "radius": radius, "exit": pos + Vector3(0, 0.1, -2.5), "entry": pos + Vector3(0, 0.1, 3.5), "boss": null, "gate": null, "wall": null}
	arenas[boss_id] = a
	# Zeiger zeigen zunächst auf die erste (Haupt-)Arena
	if arenas.size() == 1:
		_point(a)
	if editor or G.flag("boss_" + boss_id):
		return
	if Boss.info(boss_id).is_empty():
		push_warning(G.t("Boss fehlt noch: ") + boss_id)
		return
	var b = Boss.new()
	b.init_boss(boss_id)
	b.position = boss_pos
	b.yaw = r.yaw
	b.set_meta("ent", r.key)
	add_child(b)
	var gate = Node3D.new()
	add_child(gate)
	gate.position = pos
	for i in 3:
		var p = Fx.particles(Color(0.85, 0.88, 0.95, 0.2), 40, 0.8, 3.0, false, "smoke.png")
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(width / 2.0, 2.0, 0.2)
		p.position = Vector3(0, 1.0 + i, 0)
		p.gravity = Vector3(0, 0.1, 0)
		p.preprocess = 3.0
		gate.add_child(p)
	var q = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(width, 6.0, 0.05)
	q.mesh = bm
	q.material_override = Fx.flat(Color(0.8, 0.82, 0.9, 0.22), false)
	q.position.y = 3.0
	gate.add_child(q)
	var sbody = StaticBody3D.new()
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(width + 0.5, 14.0, 0.6)
	cs.shape = sh
	cs.position.y = 7.0
	sbody.add_child(cs)
	gate.add_child(sbody)
	a.boss = b
	a.gate = gate
	a.wall = sbody
	if boss == null:
		_point(a)
	var n = Interactable.new("Den Nebel durchschreiten", Callable(), 1.6)
	add_child(n)
	n.position = pos + Vector3(0, 0, -0.6)
	n.cond = func(): return is_instance_valid(b) and not b.active and not b.dead and G.main.player.global_position.z < pos.z
	n.action = func():
		var seal: Array = SEALS.get(boss_id, [])
		if not seal.is_empty() and not G.flag(seal[0]):
			G.main.hud.subtitle(seal[1], 4.5)
			A.play("error_004", -6)
			return
		select_arena(b)
		G.main.enter_boss(b)

# Runen bleiben im Bossraum: am Todesort, sonst kurz hinter dem Nebel
func arena_drop_spot(at: Vector3) -> Vector3:
	var flat: = Vector2(at.x - arena_center.x, at.z - arena_center.z)
	if flat.length() < arena_radius - 2.0:
		var hit: = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at + Vector3(0, -5.0, 0), 1))
		if hit and absf(hit.position.y - arena_entry.y) < 1.5:
			return hit.position + Vector3(0, 0.1, 0)
	return arena_entry

# Manche Nebel hält ein Siegel, das ein besonderer Feind trägt
const SEALS: = {
	"prinz": ["mini_aschekoloss", "Ein Siegel aus Asche hält den Nebel. Der Aschekoloss auf den westlichen Feldern trägt es."],
	"zwillinge": ["mini_frostwaechter", "Ein Siegel aus Frost hält den Nebel. Der Frostwächter an der Sternwarte trägt es."],
}

func _point(a: Dictionary):
	arena_center = a.center
	arena_radius = a.radius
	fog_exit = a.exit
	arena_entry = a.entry
	boss = a.boss if a.boss != null and is_instance_valid(a.boss) else null
	fog_gate = a.gate if a.gate != null and is_instance_valid(a.gate) else null
	fog_wall = a.wall if a.wall != null and is_instance_valid(a.wall) else null

func select_arena(b):
	var id = b if b is String else b.id
	if arenas.has(id):
		reset_arena_theme()
		_point(arenas[id])


func ring_wall(center: Vector3, r: float, gap: = 0.2, h: = 12.0):
	var n = 40
	for i in n:
		var a = i * TAU / n
		if abs(angle_difference(a, PI)) < gap:
			continue
		box(center + Vector3(sin(a) * r, h / 2.0, cos(a) * r), Vector3(TAU * r / n + 0.3, h, 0.5), "stone", Vector3(0, a, 0), true, false)

func disc_floor(center: Vector3, r: float, mat: String, thick: = 1.0, mat_override: Material = null) -> MeshInstance3D:
	var sb = StaticBody3D.new()
	var cs = CollisionShape3D.new()
	var sh = CylinderShape3D.new()
	sh.radius = r
	sh.height = thick
	cs.shape = sh
	sb.add_child(cs)
	var mi = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = thick
	cm.radial_segments = 64
	mi.mesh = cm
	mi.material_override = mat_override if mat_override != null else Lib.world(ground_name(mat))
	sb.add_child(mi)
	nav.add_child(sb)
	sb.position = center - Vector3(0, thick / 2.0, 0)
	return mi

func finish():
	_neige_fackeln()
	var nm = NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = nav_climb
	nm.agent_max_slope = nav_slope
	nav.navigation_mesh = nm
	nav.bake_navigation_mesh(false)


# ================================================================ Helfer für große Gebiete

static var _ubox: BoxMesh = null
static func unit_box() -> BoxMesh:
	if _ubox == null:
		_ubox = BoxMesh.new()
	return _ubox

func npc(id: String, pos: Vector3, yaw: = 0.0, look: = ""):
	var base: = look if look != "" else id
	if not Npc.LOOK.has(base):
		push_warning("Unbekannter NPC: " + base)
		return
	var L: Dictionary = Npc.LOOK[base]
	var r: = _ent("npc", id, pos, yaw, {"look": base, "name": L.name, "hp": L.hp, "scale": L.get("scale", 1.0)})
	if r.is_empty() or editor:
		return
	var person: = Npc.spawn(self, id, r.p, r.yaw, r.props, r.over)
	if person != null:
		person.set_meta("ent", r.key)

# KayKit Halloween Bits (CC0), entsättigt/abgedunkelt
# Grabsteine und Totenkopf aus Blender (tools/blender/grabsteine.py) ersetzen die alten Modelle gleichen Namens
const HW_NEU: = ["grave_A", "grave_B", "gravestone", "grave_A_destroyed", "gravemarker_A", "gravemarker_B", "skull"]

func hw(n: String, pos: Vector3, yaw: = 0.0, s: = 1.0, collide: = 0.0, tint: = Color(0.42, 0.38, 0.36)) -> Node3D:
	if n in HW_NEU:
		var p = prop(n, pos, yaw, Vector3.ONE * s)
		if collide > 0.0:
			cylinder_col(pos, collide, 2.0)
		return p
	var m = Lib.model("res://assets/halloween/%s.gltf" % n)
	deco.add_child(m)
	m.position = pos
	m.rotation.y = yaw
	m.scale = Vector3.ONE * s
	for mi in ([m] if m is MeshInstance3D else []) + m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src = mi.mesh.surface_get_material(i)
			if src == null:
				continue
			var key = [src, tint]
			if not aged.has(key):
				var d = src.duplicate()
				d.albedo_color = tint
				d.roughness = 0.9
				aged[key] = d
			mi.set_surface_override_material(i, aged[key])
	if collide > 0.0:
		cylinder_col(pos, collide, 2.0)
	return m

# Sitzbank (assets/bank/Bank_100.glb) mit eigenen Texturen und einer Kollision in Bankform.
# Die Sperre ist wie bei anderen Requisiten 2 m hoch, damit niemand auf der Bank landet.
static var bench_mesh: Mesh = null
func bench(pos: Vector3, yaw: = 0.0, s: = 1.0) -> Node3D:
	if bench_mesh == null:
		var src = Lib.model("res://assets/bank/Bank_100.glb")
		bench_mesh = (src if src is MeshInstance3D else src.find_children("*", "MeshInstance3D", true, false)[0]).mesh
		src.free()
	var mi = MeshInstance3D.new()
	mi.mesh = bench_mesh
	deco.add_child(mi)
	mi.position = pos
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	var bb = bench_mesh.get_aabb()
	var sb = StaticBody3D.new()
	sb.name = "bank_kol"
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(bb.size.x * s, 2.0, bb.size.z * s)
	cs.shape = sh
	cs.position.y = 1.0
	sb.add_child(cs)
	nav.add_child(sb, true)
	sb.position = pos
	sb.rotation.y = yaw
	return mi

func deco_box(c: Vector3, size: Vector3, mat: String, rot: = Vector3.ZERO) -> Node3D:
	return box(c, size, mat, rot, false)

# Unsichtbare Sperre (nicht Teil des Navigationsnetzes)
func blocker(c: Vector3, size: Vector3, yaw: = 0.0):
	var r: = _ent("wall", _at(c), c, yaw, {"size": [size.x, size.y, size.z]})
	if r.is_empty():
		return
	c = r.p
	yaw = r.yaw
	size = LevelContent.v3(r.props.size, size)
	var m: = _mark()
	var sb = StaticBody3D.new()
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	add_child(sb)
	sb.position = c
	sb.rotation.y = yaw
	_capture(r.key, m)

static func _at(p: Vector3) -> String:
	return "%.1f,%.1f,%.1f" % [p.x, p.y, p.z]

func glow(pos: Vector3, col: Color, energy: float, reach: float):
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	deco.add_child(l)
	l.position = pos

# Wandstück mit Lücken entlang einer Achse; gaps: [[von, bis], ...] aufsteigend
func side(along_x: bool, fixed: float, from: float, to: float, gaps: Array, h: float, mat: String, y: = 0.0, thick: = 0.8):
	var cur = from
	for g in gaps + [[to, to]]:
		if g[0] - cur > 0.05:
			if along_x:
				wall(Vector2(cur, fixed), Vector2(g[0], fixed), y, h, mat, thick)
			else:
				wall(Vector2(fixed, cur), Vector2(fixed, g[0]), y, h, mat, thick)
		cur = g[1]

# Boden + Umfassung. gaps: "s"/"n"/"w"/"e" -> Liste von Öffnungen oder false (Seite offen lassen)
func district(x0: float, z0: float, x1: float, z1: float, gaps: Dictionary = {}, h: = 5.0, mat: = "brick_dark", floor_mat: = "cobble", y: = 0.0, rock: = ""):
	floor_(x0, z0, x1, z1, y, floor_mat, 1.5)
	if rock != "":
		cliff(x0, z0, x1, z1, y - 0.5, 40.0, rock)
	for s in [["s", true, z0, x0, x1], ["n", true, z1, x0, x1], ["w", false, x0, z0, z1], ["e", false, x1, z0, z1]]:
		var g = gaps.get(s[0], [])
		if g is bool:
			continue
		side(s[1], s[2], s[3], s[4], g, h, mat, y)

func _free_spot(x0: float, z0: float, x1: float, z1: float, avoid: Array) -> Vector3:
	for t in 12:
		var p = Vector3(rf(x0, x1), 0, rf(z0, z1))
		var ok = true
		for r in avoid:
			if r.has_point(Vector2(p.x, p.z)):
				ok = false
				break
		if ok:
			return p
	return Vector3.INF

# Kleinteiliger Boden-Müll ohne Kollision (wird zu MultiMesh zusammengefasst)
func litter(x0: float, z0: float, x1: float, z1: float, y: float, count: int, kind: = "stone", avoid: = []):
	for i in count:
		var p = _free_spot(x0, z0, x1, z1, avoid)
		if p == Vector3.INF:
			continue
		p.y = y
		match kind:
			"stone":
				if i % 6 == 0:
					prop("rubble", p, rf(0, TAU), Vector3.ONE * rf(0.2, 0.55))
				else:
					box(p + Vector3(0, 0.04, 0), Vector3(rf(0.1, 0.45), rf(0.06, 0.2), rf(0.1, 0.4)), "stone_dark" if i % 2 == 0 else "stone", Vector3(rf(-0.2, 0.2), rf(0, TAU), rf(-0.2, 0.2)), false)
			"bone":
				if i % 5 == 0:
					hw("skull", p + Vector3(0, 0.02, 0), rf(0, TAU), rf(0.5, 0.8), 0.0, Color(0.6, 0.55, 0.45))
				else:
					hw("bone_A", p + Vector3(0, 0.05, 0), rf(0, TAU), rf(0.5, 1.0), 0.0, Color(0.55, 0.5, 0.42))
			"grass":
				nature(["Grass_Common_Short", "Grass_Wispy_Tall", "Grass_Common_Tall", "Fern_1", "Plant_1", "Pebble_Round_1"][i % 6], p, rf(0.45, 0.95))
			"wood":
				box(p + Vector3(0, 0.05, 0), Vector3(rf(0.8, 2.0), 0.09, rf(0.1, 0.22)), "wood", Vector3(rf(-0.08, 0.08), rf(0, TAU), rf(-0.08, 0.08)), false)
			"snow":
				if i % 4 == 0:
					prop("rock%d" % (i % 4), p - Vector3(0, 0.1, 0), rf(0, TAU), Vector3.ONE * rf(0.2, 0.5), false, {"stone": "rock_snow"})
				else:
					# zerfranste Wehe aus mehreren flachen, überlappenden Stücken
					var yaw = rf(0, TAU)
					for k in 3:
						var off = Vector3(cos(yaw), 0, -sin(yaw)) * (k - 1) * rf(0.35, 0.6) + Vector3(rf(-0.2, 0.2), 0, rf(-0.2, 0.2))
						var drift = plant("v_schnee%d" % (1 + (i + k) % 3), p + off - Vector3(0, 0.015 * k, 0), rf(0.4, 0.85), yaw + rf(-0.5, 0.5))
						drift.scale *= Vector3(rf(1.0, 1.5), rf(0.2, 0.4), rf(0.6, 0.95))

# Fässer, Kisten usw. entlang der Innenwände eines Rechtecks
func edge_dress(x0: float, z0: float, x1: float, z1: float, y: float, step: = 4.0, kinds: = ["barrel_large", "crates_stacked", "box_large", "keg", "barrel_small_stack", "box_stacked", "rubble_half"], avoid: = []):
	var spots = []
	var x = x0 + 2.5
	while x < x1 - 2.0:
		spots.append(Vector3(x, y, z0 + 1.3))
		spots.append(Vector3(x, y, z1 - 1.3))
		x += step
	var z = z0 + 3.5
	while z < z1 - 3.0:
		spots.append(Vector3(x0 + 1.3, y, z))
		spots.append(Vector3(x1 - 1.3, y, z))
		z += step
	for p in spots:
		if rf(0, 1) > 0.55:
			continue
		var skip = false
		for r in avoid:
			if r.has_point(Vector2(p.x, p.z)):
				skip = true
		if skip:
			continue
		var k = kinds[seed_rng.randi() % kinds.size()]
		dungeon(k, p + Vector3(rf(-0.6, 0.6), 0, rf(-0.3, 0.3)), rf(0, TAU), 0.65, 0.55)
		if rf(0, 1) < 0.4:
			dungeon(["barrel_small", "box_small", "candle_melted", "stool"][seed_rng.randi() % 4], p + Vector3(rf(-1.3, 1.3), 0, rf(-0.4, 0.4)), rf(0, TAU), 0.7)

# Fertiges Bauwerk aus einem Modell: Bilder nach deco, Kollisionskörper ("-colonly") nach nav,
# damit sie in die Wegfindung eingehen.
func kulisse(pfad: String, t: Transform3D):
	var src = Lib.model(pfad)
	var stapel = [[src, t]]
	while stapel.size():
		var e = stapel.pop_back()
		var n: Node = e[0]
		var g: Transform3D = e[1]
		if n is Node3D and n != src:
			g = g * n.transform
		if n is MeshInstance3D:
			var mi = MeshInstance3D.new()
			mi.mesh = n.mesh
			deco.add_child(mi)
			mi.transform = g
		elif n is CollisionShape3D:
			var sb = StaticBody3D.new()
			var cs = CollisionShape3D.new()
			cs.shape = n.shape
			sb.add_child(cs)
			nav.add_child(sb)
			sb.transform = g
		for k in n.get_children():
			stapel.append([k, g])
	src.free()

# Ruinengrundstück: teile = [[Typ, dx, dz, Größe, Drehung], ...]. Ohne Drehung zeigt die Tür nach -z
func ruin(c: Vector3, wx: float, dz: float, teile: Array):
	# Zufallszahlen der früheren Balken und Möbel verbrauchen, damit alle übrigen Requisiten stehen bleiben
	for i in 18:
		rf(0, 1)
	for t in teile:
		ruine(t[0], c + Vector3(t[1], 0, t[2]), PI + (t[4] if t.size() > 4 else 0.0) + sin(c.x + c.z * 1.7 + t[1]) * 0.12, t[3])
	litter(c.x - wx / 2.0 + 0.8, c.z - dz / 2.0 + 0.8, c.x + wx / 2.0 - 0.8, c.z + dz / 2.0 - 0.8, c.y, 10, "wood")

# Marktstand aus Einzelteilen (assets/models/staende.glb, tools/blender/staende.py)
func stall(pos: Vector3, yaw: float, cloth: = "cloth_red"):
	var b = Basis(Vector3.UP, yaw)
	for x in [-1.55, 1.55]:
		for z in [-0.95, 0.95]:
			prop("stand_pfosten", pos + b * Vector3(x, 0, z), yaw)
	for z in [-0.95, 0.95]:
		prop("stand_balken", pos + b * Vector3(0, 2.52, z), yaw)
	prop("stand_plane", pos + b * Vector3(0, 2.52, 0), yaw, Vector3.ONE, false, {"cloth_red": cloth})
	prop("stand_tresen", pos + b * Vector3(0, 0, 0.5), yaw)
	box(pos + b * Vector3(0, 0.49, 0.5), Vector3(3.2, 0.98, 0.85), "wood", Vector3(0, yaw, 0), true, false)
	prop("stand_schild", pos + b * Vector3(0, 2.40, 1.02), yaw)
	prop("stand_laterne", pos + b * Vector3(1.28, 2.44, 0.95), yaw)
	glow(pos + b * Vector3(1.28, 2.05, 0.95), Color(1.0, 0.6, 0.28), 0.8, 4.0)
	# Waren auf dem Tresen: zwei Sorten je Stand, fest nach Position gewaehlt
	var k = int(absf(pos.x * 0.37 + pos.z * 0.53) * 10.0) % 3
	var waren = [["stand_waren_brot", "stand_waren_krug"], ["stand_waren_tuch", "stand_waren_brot"], ["stand_waren_krug", "stand_waren_tuch"]][k]
	prop(waren[0], pos + b * Vector3(-0.82, 0.977, 0.5), yaw + 0.06)
	prop(waren[1], pos + b * Vector3(0.84, 0.977, 0.5), yaw - 0.05)
	dungeon("crates_stacked", pos + b * Vector3(-0.8, 0, -0.6), yaw, 0.5)
	dungeon("barrel_large", pos + b * Vector3(1.0, 0, -0.6), yaw, 0.55)

# Banner an einer Wand
func banner(pos: Vector3, yaw: float, kind: = "banner_patternA_red", s: = 1.0):
	dungeon(kind, pos, yaw, s)

# Ferne Kulisse: Boden tief unten und ein Ring aus Bergen, damit nirgends Leere zu sehen ist
func vista(c: Vector3, r0: float, r1: float, base_y: float, mat: = "rock_dark", ground: = "rock_dark", count: = 46, tall: = 30.0):
	var mi = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(1100, 1100)
	mi.mesh = pm
	mi.material_override = Lib.world(ground)
	deco.add_child(mi)
	mi.position = Vector3(c.x, base_y, c.z)
	for i in count:
		var a = i * TAU / count + rf(-0.05, 0.05)
		var d = Vector3(sin(a), 0, cos(a))
		var r = rf(r0, r1)
		prop("rock%d" % (i % 4), c + d * r + Vector3(0, base_y - c.y + 2.0, 0), rf(0, TAU), Vector3(rf(10, 18), rf(tall * 0.6, tall * 1.3), rf(10, 18)), false, {"stone": mat})
		prop("rock%d" % ((i + 1) % 4), c + d * (r + 35.0) + Vector3(0, base_y - c.y, 0), rf(0, TAU), Vector3(rf(16, 26), rf(tall * 1.2, tall * 2.2), rf(16, 26)), false, {"stone": mat})

func statue_pair(n: String, c: Vector3, dx: float):
	for s in [-1.0, 1.0]:
		prop(n, c + Vector3(s * dx, 0, 0), -s * PI / 2, Vector3.ONE * 1.3, true)

# Wasserfläche (nur optisch). col = Tiefenfarbe des Gebiets, flow = Fließrichtung.
func water(x0: float, z0: float, x1: float, z1: float, y: float, col: = Color(0.04, 0.07, 0.09), flow: = Vector2(0.06, 0.12)) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(x1 - x0, z1 - z0)
	pm.subdivide_width = clampi(int(pm.size.x / 3.0), 0, 40)
	pm.subdivide_depth = clampi(int(pm.size.y / 3.0), 0, 60)
	mi.mesh = pm
	var m = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/water.gdshader")
	m.set_shader_parameter("wave_nrm", Lib.tex("ice_nrm.jpg"))
	m.set_shader_parameter("noise_tex", Lib.tex("noise.jpg"))
	m.set_shader_parameter("deep", col)
	m.set_shader_parameter("shallow", col.lightened(0.16))
	m.set_shader_parameter("sky", env.fog_light_color.lightened(0.12) if env else Color(0.3, 0.3, 0.35))
	m.set_shader_parameter("foam", Color(0.62, 0.64, 0.66) if env == null else env.ambient_light_color.lightened(0.25))
	m.set_shader_parameter("flow", flow)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deco.add_child(mi)
	mi.position = Vector3((x0 + x1) / 2.0, y, (z0 + z1) / 2.0)
	return mi

# Einzelne Pflanze oder Requisite aus world.glb, optional mit Stammkollision
func plant(n: String, pos: Vector3, s: = 1.0, yaw: = -100.0, collide: = 0.0) -> MeshInstance3D:
	var mi = Lib.prop(n)
	deco.add_child(mi)
	mi.position = pos
	mi.rotation.y = fposmod(pos.x * 2.7 + pos.z * 1.9, TAU) if yaw == -100.0 else yaw
	mi.scale = Vector3.ONE * s
	if collide > 0:
		cylinder_col(pos, collide, 3.0)
	return mi

# Bodenbewuchs eines Bioms (Satz aus Flora.SETS) über ein Rechteck verteilen
func vegetation(set_name: String, x0: float, z0: float, x1: float, z1: float, y: float, count: int, avoid: = [], smin: = 0.75, smax: = 1.25, clump: = 4):
	Flora.scatter(self, set_name, x0, z0, x1, z1, y, count, avoid, smin, smax, clump)

# ---------------------------------------------------------------- Bossarenen

# Vollständig geschlossene Arena mit Tor im Süden (-z) und Gang ab from_z.
# style: mat, floor, h, deco ("pillar","rock","trees","pyre","ossuary","ice","throne"), ceil
func arena(c: Vector3, r: float, from_z: float, style: Dictionary = {}):
	var mat: String = style.get("mat", "brick_dark")
	var h: float = style.get("h", 13.0)
	var door: float = style.get("door", 7.0)
	var deco_kind: String = style.get("deco", "pillar")
	var R = r + 1.0
	var half = asin((door / 2.0 + 0.6) / R)
	disc_floor(c, r + 2.0, style.get("floor", "cobble"), 2.0)
	var exit: = Links.of(area).any(func(l): return l.yaw == 0.0 and absf(l.mouth.x - c.x) < 0.1 and absf(l.mouth.z - (c.z + R)) < 2.5)
	var arcs: = [[PI + half, TAU - 2.0 * half]]
	if exit:
		arcs = [[PI + half, PI - 2.0 * half], [half, PI - 2.0 * half]]
	var segs: = []
	for arc in arcs:
		var m: = int(ceil(arc[1] * R / 4.5))
		for k in m:
			segs.append([arc[0] + arc[1] * k / m, arc[0] + arc[1] * (k + 1) / m])
	for i in segs.size():
		var a0: float = segs[i][0]
		var a1: float = segs[i][1]
		var am = (a0 + a1) / 2.0
		var d = Vector3(sin(am), 0, cos(am))
		var chord = 2.0 * R * sin((a1 - a0) / 2.0)
		var rot = Vector3(0, am, 0)
		box(c + d * (R + 0.2) + Vector3(0, h / 2.0 - 1.0, 0), Vector3(chord + 0.9, h + 2.0, 1.6), mat, rot)
		deco_box(c + d * (R - 0.55) + Vector3(0, 0.4, 0), Vector3(chord + 0.3, 0.8, 0.5), "stone_dark", rot)
		deco_box(c + d * (R - 0.5) + Vector3(0, h * 0.55, 0), Vector3(chord + 0.3, 0.35, 0.45), "stone", rot)
		deco_box(c + d * (R + 0.2) + Vector3(0, h + 0.2, 0), Vector3(chord + 1.0, 0.45, 2.1), "stone", rot)
		var joint = c + Vector3(sin(a0), 0, cos(a0)) * (R - 0.5)
		match deco_kind:
			"pillar", "throne", "pyre":
				if i > 0:
					prop("pillar_tall", joint, a0, Vector3(1.0, h / 11.0, 1.0))
				deco_box(c + d * R + Vector3(0, h + 0.9, 0), Vector3(1.2, 1.1, 1.4), mat, rot)
				if i % 3 == 1:
					banner(c + d * (R - 0.75) + Vector3(0, h * 0.5, 0), am + PI, "banner_patternA_red" if deco_kind != "throne" else "banner_red", 1.3)
				if deco_kind == "pyre" and i % 2 == 0:
					prop("pyre", c + d * (r - 1.6), am, Vector3.ONE * 0.8, true)
					if i % 4 == 0:
						Fx.fire(deco, c + d * (r - 1.6) + Vector3(0, 1.4, 0), 1.6, Color(1.0, 0.4, 0.08), i % 8 == 0)
			"rock", "ice", "trees":
				var rm = "rock_snow" if deco_kind == "ice" else "rock_dark"
				box(c + d * (R + 2.6) + Vector3(0, h * 0.5, 0), Vector3(chord + 2.0, h + rf(1.0, 7.0), 3.0), rm, Vector3(rf(-0.04, 0.08), am, rf(-0.08, 0.08)), false)
				prop("rock%d" % (i % 4), c + d * (R - 0.4), rf(0, TAU), Vector3(1.3, rf(0.8, 2.2), 1.0), false, {"stone": rm})
				prop("rock%d" % ((i + 2) % 4), c + d * (R + 1.0) + Vector3(0, h - 0.5, 0), rf(0, TAU), Vector3(2.2, rf(1.5, 3.5), 2.2), false, {"stone": rm})
				if deco_kind == "ice" and i % 2 == 0:
					prop("icespike", c + d * (R - 1.2), rf(0, TAU), Vector3.ONE * rf(0.8, 2.0))
				if deco_kind == "trees":
					for k in 2:
						var ak = lerp(a0, a1, 0.25 + 0.5 * k)
						var pk = c + Vector3(sin(ak), 0, cos(ak)) * (R - 0.6 + rf(-0.3, 0.3))
						trunk(pk, rf(0.6, 1.2), rf(h + 1.0, h + 7.0))
					nature("Pine_%d" % [1, 3, 5][i % 3], c + d * (R + 4.5) + Vector3(0, h * 0.4, 0), rf(1.8, 2.6))
					nature("Fern_1", c + d * (r - 0.3), rf(0.9, 1.6))
			"ossuary":
				for lv in 3:
					prop("ossuary_wall", c + d * (R - 0.7) + Vector3(0, lv * 3.0, 0), am + PI, Vector3(chord / 3.0, 1.0, 0.7))
				if i % 3 == 0:
					prop("pillar", joint, a0, Vector3(1.0, h / 7.0, 1.0))
		if i % 5 == 2 and deco_kind != "trees":
			torch(c + d * (R - 1.0) + Vector3(0, 3.2, 0), style.get("torch", Color(1.0, 0.5, 0.15)), 0.8)
	# Torbogen: Pfosten und Sturz
	var zd = c.z - R * cos(half)
	for s in [-1.0, 1.0]:
		box(Vector3(c.x + s * (door / 2.0 + 0.8), c.y + h / 2.0 - 1.0, zd), Vector3(1.6, h + 2.0, 2.0), mat)
		prop("pillar_tall", Vector3(c.x + s * (door / 2.0 + 0.5), c.y, zd + 1.0), 0.0, Vector3(0.9, h / 11.0, 0.9))
		brazier(Vector3(c.x + s * (door / 2.0 + 1.6), c.y, zd + 3.0), style.get("torch", Color(1.0, 0.45, 0.1)))
	_high(Vector3(c.x, c.y + 6.0 + (h - 6.0) / 2.0, zd), Vector3(door + 0.4, h - 6.0, 1.8), mat)
	if exit:
		var zn = c.z + R * cos(half)
		for sd in [-1.0, 1.0]:
			box(Vector3(c.x + sd * (door / 2.0 + 0.8), c.y + h / 2.0 - 1.0, zn), Vector3(1.6, h + 2.0, 2.0), mat)
			brazier(Vector3(c.x + sd * (door / 2.0 + 1.6), c.y, zn - 3.0), style.get("torch", Color(1.0, 0.45, 0.1)))
		_high(Vector3(c.x, c.y + 6.0 + (h - 6.0) / 2.0, zn), Vector3(door + 0.4, h - 6.0, 1.8), mat)
	# Gang
	var len_ = zd + 1.6 - from_z
	floor_(c.x - door / 2.0 - 0.3, from_z, c.x + door / 2.0 + 0.3, zd + 1.6, c.y - 0.01, style.get("floor", "cobble"), 1.0)
	for s in [-1.0, 1.0]:
		box(Vector3(c.x + s * (door / 2.0 + 0.9), c.y + h / 2.0 - 1.0, from_z + len_ / 2.0 - 0.4), Vector3(1.2, h + 2.0, len_), mat)
	if style.has("ceil"):
		_high(c + Vector3(0, style.ceil, 0), Vector3(2.0 * R + 3.0, 1.0, 2.0 * R + 3.0), "stone_dark")

# Kollision außerhalb des Navigationsnetzes (Stürze, Decken)
func _high(c: Vector3, size: Vector3, mat: String):
	var b = box(c, size, mat)
	if b.get_parent() == nav:
		nav.remove_child(b)
		add_child(b)
	else:
		b.free()

# Urwaldriese mit Wurzeln, Moos und Krone (Modell: Radius 1, Höhe 10)
func trunk(pos: Vector3, r: float, h: float, collide: = false):
	var mi = Lib.prop("v_wald_stamm%d" % (1 + absi(hash(Vector3i((pos * 3.0).round()))) % 3))
	deco.add_child(mi)
	mi.position = pos + Vector3(0, -0.2, 0)
	mi.scale = Vector3(r, h / 10.0, r)
	mi.rotation.y = rf(0, TAU)
	if collide:
		cylinder_col(pos, r * 1.05, 6.0)

func root_(a: Vector3, b: Vector3, r: float):
	if a.distance_to(b) <= 4.0:
		_root_piece(a, b, r)
		return
	# lange Wurzeln knorrig in Stücke brechen
	var d = b - a
	var side_dir = d.cross(Vector3.UP).normalized()
	var n = int(ceil(d.length() / 2.6))
	var last = a
	for i in n:
		var t = float(i + 1) / n
		var p = a + d * t
		if i < n - 1:
			p += side_dir * rf(-0.7, 0.7) + Vector3(0, sin(t * PI) * 0.9 + rf(-0.3, 0.3), 0)
		_root_piece(last, p + (p - last) * 0.08, r * lerp(1.25, 0.75, t))
		last = p

func _root_piece(a: Vector3, b: Vector3, r: float):
	var mi = MeshInstance3D.new()
	mi.mesh = _trunk_mesh()
	mi.material_override = Flora.mat("x_rinde_moos") if area == "wald" else _bark()
	deco.add_child(mi)
	var d = b - a
	var y = d.normalized()
	var x = y.cross(Vector3.UP if abs(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z = x.cross(y)
	mi.transform = Transform3D(Basis(x * r, y * d.length(), z * r), (a + b) / 2.0)

static var _tm: CylinderMesh = null
static func _trunk_mesh() -> CylinderMesh:
	if _tm == null:
		_tm = CylinderMesh.new()
		_tm.bottom_radius = 1.0
		_tm.top_radius = 0.62
		_tm.height = 1.0
		_tm.radial_segments = 10
		_tm.rings = 1
	return _tm

static func _bark() -> StandardMaterial3D:
	return Lib.wmat("bark_giant", "wood_alb.jpg", "wood_nrm.jpg", 0.35, Color(0.2, 0.16, 0.13), 0.95, 0.0, 1.6)

# ---------------------------------------------------------------- Phasen-Looks

# Stärke und Radius der leuchtenden Schattenadern im Boden der Schattenkluft-Arena
func phase_box(tag: String) -> Node3D:
	if not phase_boxes.has(tag):
		var n: = Node3D.new()
		n.name = "phase_" + tag.replace(":", "_")
		add_child(n)
		phase_boxes[tag] = n
	return phase_boxes[tag]

# Zeigt die Objekte der laufenden Phase, die der anderen Phasen desselben Bosses verschwinden
func show_phase(bid: String, phase: int):
	for tag in phase_boxes:
		if tag.get_slice(":", 0) != bid:
			continue
		var on: = int(tag.get_slice(":", 1)) == phase
		phase_boxes[tag].visible = on
		for cs in phase_boxes[tag].find_children("*", "CollisionShape3D", true, false):
			cs.set_deferred("disabled", not on)

func _kluft_riss(g: float, r: float):
	for n in get_tree().get_nodes_in_group("kluft_riss"):
		var m = n.material_override
		if m is ShaderMaterial:
			m.set_shader_parameter("glow_intensity", g)
			m.set_shader_parameter("glow_radius", r)

func reset_arena_theme():
	for tag in phase_boxes:
		show_phase(tag.get_slice(":", 0), 1)
	_kluft_riss(1.8 if G.flag("boss_drache") else 2.2, 20.0 if G.flag("boss_drache") else 24.0)
	if theme_node == null:
		return
	theme_node.queue_free()
	theme_node = null
	for n in theme_saved.get("hidden", []):
		if is_instance_valid(n):
			n.visible = true
	if env:
		var sm: ShaderMaterial = env.sky.sky_material
		for k in theme_saved.get("sky", {}):
			sm.set_shader_parameter(k, theme_saved.sky[k])
		for k in theme_saved.get("env", {}):
			env.set(k, theme_saved.env[k])
		sun.light_color = theme_saved.sun[0]
		sun.light_energy = theme_saved.sun[1]
	theme_saved = {}
	if has_node("gfx"):
		get_node("gfx").refresh.call_deferred()

func _mood(top: Color, hor: Color, amb: Color, amb_e: float, fog_col: Color, fog_d: float, sun_col: Color, sun_e: float):
	var sm: ShaderMaterial = env.sky.sky_material
	sm.set_shader_parameter("sky_top_color", top)
	sm.set_shader_parameter("sky_horizon_color", hor)
	sm.set_shader_parameter("ground_horizon_color", hor)
	sm.set_shader_parameter("ground_bottom_color", hor.darkened(0.6))
	env.ambient_light_color = amb
	env.ambient_light_energy = amb_e
	env.fog_light_color = fog_col
	env.fog_density = fog_d
	env.fog_sky_affect = 0.1
	env.volumetric_fog_enabled = false
	sun.light_color = sun_col
	sun.light_energy = sun_e

func _tmesh(mesh: Mesh, mat: Material, pos: Vector3, rot: = Vector3.ZERO, scl: = Vector3.ONE) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	theme_node.add_child(mi)
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _multi(mesh: Mesh, mat: Material, list: Array):
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var n = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	theme_node.add_child(n)

func _flat(col: Color, add: = false, tex: = "", billboard: = false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.disable_fog = true
	if col.a < 1.0 or add or tex != "":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if tex != "":
		m.albedo_texture = Lib.tex(tex)
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
	return m

func _theme_floor(r: float, col: Color, metal: float, rough: float, tex: = "", emit: = Color.BLACK) -> MeshInstance3D:
	var cm = CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.1
	cm.radial_segments = 72
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	if tex != "":
		m.albedo_texture = Lib.tex(tex)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.15
	if emit != Color.BLACK:
		m.emission_enabled = true
		m.emission = emit
	return _tmesh(cm, m, arena_center + Vector3(0, -0.03, 0))

func _ring_line(r: float, col: Color, y: = 0.04, w: = 0.12):
	var c = Color(col.r, col.g, col.b, clampf(col.a * 1.5, 0.0, 0.9))
	Fx.rune_ring(theme_node, arena_center + Vector3(0, y + 0.02, 0), r, c, w)

func _storm(col: Color, n: int, size: float, grav: Vector3, height: float, add: = false):
	var p = Fx.particles(col, n, size, 4.0, add)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(arena_radius, height, arena_radius)
	p.gravity = grav
	p.spread = 180
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 1.2
	p.preprocess = 4.0
	theme_node.add_child(p)
	p.position = arena_center + Vector3(0, height, 0)

func _hide_world():
	var list = []
	for c in get_children():
		if c != theme_node and (c == nav or c == deco or c == weather or c is StaticBody3D or c is FogVolume or c is MultiMeshInstance3D or c.has_meta("hide_in_theme")) and c.visible:
			c.visible = false
			list.append(c)
	for a in arenas.values():
		if a.gate != null and is_instance_valid(a.gate):
			a.gate.visible = false
			list.append(a.gate)
	theme_saved.hidden = list

func arena_theme(theme: String):
	reset_arena_theme()
	var sm: ShaderMaterial = env.sky.sky_material
	theme_saved = {"sky": {}, "env": {}, "sun": [sun.light_color, sun.light_energy], "hidden": []}
	for k in ["sky_top_color", "sky_horizon_color", "ground_horizon_color", "ground_bottom_color"]:
		theme_saved.sky[k] = sm.get_shader_parameter(k)
	for k in ["ambient_light_color", "ambient_light_energy", "fog_light_color", "fog_density", "fog_sky_affect", "volumetric_fog_enabled", "glow_intensity", "glow_bloom"]:
		theme_saved.env[k] = env.get(k)
	theme_node = Node3D.new()
	theme_node.name = "theme_" + theme
	theme_id = theme
	add_child(theme_node)
	if weather and weather.visible and theme != "blizzard":
		weather.visible = false
		theme_saved.hidden.append(weather)
	var c = arena_center
	var r = arena_radius
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(theme)
	var sph = SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	sph.radial_segments = 12
	sph.rings = 6
	var quad = QuadMesh.new()
	quad.size = Vector2(1, 1)
	var dir = func() -> Vector3:
		var a = rng.randf_range(0, TAU)
		var u = rng.randf_range(-0.55, 1.0)
		var k = sqrt(1.0 - u * u)
		return Vector3(cos(a) * k, u, sin(a) * k)
	match theme:
		"cosmos":
			_hide_world()
			# wenig Leuchtschleier: die Figur und ihre Zeichen sollen scharf bleiben
			env.glow_intensity = 0.35
			env.glow_bloom = 0.0
			_mood(Color(0.0, 0.0, 0.015), Color(0.03, 0.015, 0.07), Color(0.42, 0.4, 0.68), 1.3, Color(0.05, 0.02, 0.1), 0.0, Color(0.85, 0.75, 1.0), 1.0)
			_theme_floor(r + 2.0, Color(0.06, 0.06, 0.14), 0.7, 0.12, "", Color(0.02, 0.018, 0.055))
			for i in 4:
				_ring_line((r + 1.0) * (i + 1) / 4.0, Color(0.5, 0.4, 0.9, 0.25 + 0.15 * int(i == 3)))
			var stars = []
			var warm = []
			for i in 1700:
				var t = Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.08, 0.3)), c + dir.call() * rng.randf_range(90, 180))
				(warm if i % 7 == 0 else stars).append(t)
			_multi(sph, _flat(Color(0.85, 0.9, 1.0)), stars)
			_multi(sph, _flat(Color(1.0, 0.75, 0.4)), warm)
			for i in 42:
				var col = [Color(0.45, 0.15, 0.7, 0.13), Color(0.12, 0.25, 0.75, 0.13), Color(0.8, 0.25, 0.3, 0.09)][i % 3]
				_tmesh(quad, _flat(col, true, "smoke.png", true), c + dir.call() * rng.randf_range(70, 130), Vector3.ZERO, Vector3.ONE * rng.randf_range(30, 80))
			_tmesh(sph, _flat(Color(1.0, 0.62, 0.25)), c + Vector3(-50, 45, 110), Vector3.ZERO, Vector3.ONE * 14.0)
			for i in 5:
				_tmesh(quad, _flat(Color(1.0, 0.5, 0.15, 0.16), true, "soft.png", true), c + Vector3(-50, 45, 110), Vector3.ZERO, Vector3.ONE * (40.0 + i * 18.0))
			var rm = Lib.world("rock_dark")
			for i in 26:
				var a = i * TAU / 26
				var p = c + Vector3(sin(a), 0, cos(a)) * (r + rng.randf_range(8, 30)) + Vector3(0, rng.randf_range(-12, 16), 0)
				var mi = Lib.prop("rock%d" % (i % 4), {"stone": rm})
				theme_node.add_child(mi)
				mi.position = p
				mi.rotation = Vector3(rng.randf(), rng.randf() * TAU, rng.randf())
				mi.scale = Vector3.ONE * rng.randf_range(0.8, 3.2)
			_storm(Color(0.7, 0.65, 1.0, 0.45), 160, 0.05, Vector3(0, 0.12, 0), 7.0, true)
		"clouds":
			_hide_world()
			_mood(Color(0.25, 0.38, 0.62), Color(1.0, 0.7, 0.4), Color(0.7, 0.6, 0.58), 0.7, Color(1.0, 0.72, 0.48), 0.001, Color(1.0, 0.8, 0.52), 1.0)
			_theme_floor(r + 1.5, Color(0.36, 0.32, 0.3), 0.1, 0.7, "rock_alb.jpg")
			for i in 3:
				_ring_line((r + 1.2) * (i + 1) / 3.0, Color(1.0, 0.75, 0.3, 0.5))
			var puffs = []
			for i in 650:
				var a = rng.randf_range(0, TAU)
				var d = r + 2.0 + pow(rng.randf(), 1.6) * 170.0
				var s = rng.randf_range(10, 26)
				puffs.append(Transform3D(Basis().scaled(Vector3(s, s * 0.5, s)), c + Vector3(sin(a) * d, rng.randf_range(-9.0, -4.0), cos(a) * d)))
			_multi(quad, _flat(Color(0.86, 0.68, 0.56, 0.5), false, "smoke.png", true), puffs)
			var sea = PlaneMesh.new()
			sea.size = Vector2(900, 900)
			_tmesh(sea, _flat(Color(0.66, 0.48, 0.44)), c + Vector3(0, -14, 0))
			_tmesh(sph, _flat(Color(1.0, 0.9, 0.65)), c + Vector3(20, 22, 170), Vector3.ZERO, Vector3.ONE * 16.0)
			_storm(Color(1.0, 0.85, 0.6, 0.6), 200, 0.04, Vector3(0.3, 0.05, 0), 5.0, true)
		"dream":
			_hide_world()
			_mood(Color(0.06, 0.02, 0.16), Color(0.3, 0.14, 0.45), Color(0.62, 0.5, 0.85), 1.2, Color(0.25, 0.12, 0.4), 0.004, Color(0.8, 0.7, 1.0), 0.9)
			_theme_floor(r + 2.0, Color(0.2, 0.12, 0.3), 0.0, 0.9, "cloth_alb.jpg")
			for i in 5:
				_ring_line((r + 1.0) * (i + 1) / 5.0, Color(1.0, 0.8, 0.4, 0.22))
			var cols = [Color(0.45, 0.12, 0.12), Color(0.12, 0.22, 0.45), Color(0.5, 0.36, 0.1), Color(0.14, 0.34, 0.2)]
			var nb = int(ceil(TAU * (r + 3.0) / 4.6))
			for i in nb:
				var a = i * TAU / nb
				var p = c + Vector3(sin(a), 0, cos(a)) * (r + 3.6)
				for lv in (2 if i % 3 != 0 else 3):
					var s = 5.2 - lv * 0.7
					var m = Lib.wmat("toy%d" % ((i + lv) % 4), "wood_alb.jpg", "wood_nrm.jpg", 0.3, cols[(i + lv) % 4] * 1.4, 0.7)
					var rot = Vector3(0, a + rng.randf_range(-0.12, 0.12) * lv, 0)
					_tmesh(unit_box(), m, p + Vector3(0, 2.5 + lv * 4.6, 0), rot, Vector3.ONE * s)
					_tmesh(sph, _flat(Color(1.0, 0.85, 0.55)), p + Vector3(0, 2.5 + lv * 4.6, 0) - Vector3(sin(a), 0, cos(a)) * (s * 0.52), Vector3.ZERO, Vector3.ONE * (0.18 if (i + lv) % 3 else 0.42))
			for spec in [["child_bed", Vector3(0, -1, r + 22), PI, 11.0], ["toy_horse", Vector3(-r - 12, 0, 8), 1.9, 34.0], ["toy_horse", Vector3(r + 14, 6, -12), -2.3, 22.0], ["candle_cluster", Vector3(r + 9, 0, 14), 0.0, 7.0]]:
				var mi = Lib.prop(spec[0])
				theme_node.add_child(mi)
				mi.position = c + spec[1]
				mi.rotation.y = spec[2]
				mi.scale = Vector3.ONE * spec[3]
			var pr = PrismMesh.new()
			for i in 90:
				var p = c + Vector3(rng.randf_range(-r - 20, r + 20), rng.randf_range(9, 30), rng.randf_range(-r - 20, r + 20))
				var s = rng.randf_range(0.4, 1.2)
				var sm2 = _flat(Color(1.0, 0.85, 0.5, 0.9))
				_tmesh(pr, sm2, p, Vector3(0, i, 0), Vector3(s, s, 0.08))
				_tmesh(pr, sm2, p - Vector3(0, s * 0.33, 0), Vector3(0, i, PI), Vector3(s, s, 0.08))
				_tmesh(unit_box(), _flat(Color(0.7, 0.65, 0.9, 0.3)), p + Vector3(0, 12, 0), Vector3.ZERO, Vector3(0.02, 24, 0.02))
			_tmesh(sph, _flat(Color(0.95, 0.92, 0.8)), c + Vector3(30, 40, 90), Vector3.ZERO, Vector3.ONE * 9.0)
			_storm(Color(0.85, 0.75, 1.0, 0.7), 250, 0.05, Vector3(0, 0.1, 0), 5.0, true)
		"blizzard":
			_mood(Color(0.1, 0.16, 0.28), Color(0.55, 0.66, 0.8), Color(0.6, 0.72, 0.95), 1.2, Color(0.4, 0.52, 0.74), 0.009, Color(0.75, 0.85, 1.0), 1.0)
			var f = _theme_floor(r + 0.9, Color(0.45, 0.62, 0.85, 1.0), 0.4, 0.1, "ice_alb.jpg")
			f.position.y = c.y - 0.04
			var ice = Lib.named("ice")
			var ni = int(ceil(TAU * r / 2.6))
			for i in ni:
				var a = i * TAU / ni
				var p = c + Vector3(sin(a), 0, cos(a)) * (r + 0.7)
				_tmesh(unit_box(), ice, p + Vector3(0, 2.0, 0), Vector3(rng.randf_range(-0.12, 0.12), a, rng.randf_range(-0.15, 0.15)), Vector3(2.8, rng.randf_range(4.0, 8.5), 0.7))
				var mi = Lib.prop("icespike", {"ice": ice})
				theme_node.add_child(mi)
				mi.position = c + Vector3(sin(a), 0, cos(a)) * (r + 0.4)
				mi.scale = Vector3.ONE * rng.randf_range(0.8, 2.4)
				mi.rotation = Vector3(rng.randf_range(-0.2, 0.2), a, rng.randf_range(-0.2, 0.2))
				mi.material_override = ice
			_storm(Color(0.92, 0.95, 1.0, 0.85), 1100, 0.05, Vector3(5.0, -1.6, 2.0), 5.0)
		"kluft":
			# Die Felskulisse der Schattenkluft bleibt stehen; Licht, Himmel, Aschesturm und
			# die leuchtenden Schattenadern im Boden ziehen mit dem Kampf mit.
			env.glow_intensity = 0.62
			env.glow_bloom = 0.06
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = 0.0085
			_mood(Color(0.20, 0.26, 0.35), Color(0.58, 0.64, 0.70), Color(0.58, 0.63, 0.72), 1.2, Color(0.44, 0.49, 0.56), 0.0062, Color(0.76, 0.84, 0.95), 1.15)
			_storm(Color(0.72, 0.76, 0.84, 0.5), 420, 0.055, Vector3(1.6, -0.35, 0.7), 6.0)
			_storm(Color(0.86, 0.89, 0.96, 0.3), 90, 0.09, Vector3(2.2, -0.9, 1.0), 8.0, true)
			_kluft_riss(2.4, 24.0)
		"inferno":
			_mood(Color(0.08, 0.01, 0.0), Color(0.75, 0.22, 0.04), Color(0.85, 0.4, 0.25), 1.1, Color(0.5, 0.14, 0.04), 0.012, Color(1.0, 0.45, 0.2), 1.4)
			_theme_floor(r + 0.9, Color(0.07, 0.045, 0.04), 0.0, 0.95, "ground_alb.jpg").position.y = c.y - 0.04
			var cracks = []
			for i in 150:
				var a = rng.randf_range(0, TAU)
				var d = sqrt(rng.randf()) * (r - 1.0)
				cracks.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis.from_scale(Vector3(rng.randf_range(0.6, 2.6), 0.02, 0.07)), c + Vector3(sin(a) * d, 0.02, cos(a) * d)))
			_multi(unit_box(), _flat(Color(1.0, 0.35, 0.05)), cracks)
			var nf = int(TAU * r / 6.0)
			for i in nf:
				var a = i * TAU / nf
				Fx.fire(theme_node, c + Vector3(sin(a), 0, cos(a)) * (r + 0.3), 3.2, Color(1.0, 0.38, 0.06), i % 4 == 0)
			_storm(Color(1.0, 0.5, 0.12, 0.9), 450, 0.04, Vector3(0.3, 0.9, 0.2), 4.0, true)

# ---------------------------------------------------------------- Zusammenfassen

# Gleiche, unbewegte Meshes je Rasterzelle zu MultiMeshes bündeln (weniger Zeichenaufrufe)
func optimize():
	if not sparsam and auto_occluders:
		build_occluders() # sparsame Gebiete setzen ihre Verdecker selbst
	var groups = {}
	for root in [nav, deco]:
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if not mi.visible or mi.mesh == null or mi.skin != null or mi.get_script() != null:
				continue
			var xf: Transform3D = mi.transform
			var p = mi.get_parent()
			var skip = false
			while p != self:
				if p.has_meta("dynamic") or not p.visible:
					skip = true
				if p is Node3D:
					xf = p.transform * xf
				p = p.get_parent()
			if skip:
				continue
			var ov = []
			for i in mi.mesh.get_surface_count():
				ov.append(mi.get_surface_override_material(i))
			var key = [mi.mesh, mi.material_override, ov, mi.cast_shadow, int(floor(xf.origin.x / 36.0)), int(floor(xf.origin.z / 36.0))]
			if not groups.has(key):
				groups[key] = []
			groups[key].append([mi, xf])
	var meshes = {}
	for key in groups:
		var list: Array = groups[key]
		if list.size() < 3:
			continue
		var mesh: Mesh = key[0]
		var mk = [key[0], key[2]]
		if key[2].any(func(m): return m != null):
			if not meshes.has(mk):
				var d = mesh.duplicate()
				for i in key[2].size():
					if key[2][i] != null:
						d.surface_set_material(i, key[2][i])
				meshes[mk] = d
			mesh = meshes[mk]
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][1])
			list[i][0].get_parent().remove_child(list[i][0])
			list[i][0].queue_free()
		var n = MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = key[1]
		n.cast_shadow = key[3]
		var tall: float = mesh.get_aabb().size.y
		if tall < 1.3 and mesh != Lib.fass_mesh:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		deco.add_child(n)
	# Ferne Lichter und Partikel ausblenden
	for l in find_children("*", "OmniLight3D", true, false):
		l.distance_fade_enabled = true
		l.distance_fade_begin = 45.0
		l.distance_fade_length = 15.0
		l.shadow_enabled = false
	for pt in deco.find_children("*", "CPUParticles3D", true, false):
		pt.visibility_range_end = 75.0
	if sparsam:
		_ausduennen()

func _ausduennen():
	for g in find_children("*", "GeometryInstance3D", true, false):
		if g.visibility_range_end > 0.0 or g is CPUParticles3D or g is Label3D:
			continue
		if g.get_parent() is Skeleton3D:
			g.visibility_range_end = 80.0
			continue
		var gross: float
		var zelle: = 0.0
		if g is MultiMeshInstance3D and g.multimesh != null and g.multimesh.mesh != null:
			var t: Transform3D = g.multimesh.get_instance_transform(0)
			gross = (t.basis * g.multimesh.mesh.get_aabb().size).abs().length()
			zelle = 18.0
		elif g is MeshInstance3D and g.mesh != null:
			gross = (g.global_basis * g.mesh.get_aabb().size).abs().length() if g.is_inside_tree() else (g.basis * g.mesh.get_aabb().size).abs().length()
		else:
			continue
		if gross < 3.2:
			g.visibility_range_end = (34.0 if gross < 0.9 else (55.0 if gross < 1.8 else 85.0)) + zelle
			if gross < 1.8:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------------------------------------------------------- Sichtverdeckung
# Große, feste, undurchsichtige Meshes (Mauern, Felsen, Häuser) als Sichtblocker eintragen, damit
# Godot alles, was dahinter liegt, nicht zeichnet (Occlusion Culling). Der Blocker hat genau die
# Form des Modells: Durch Tore, Fenster und Mauerlücken sieht man weiterhin hindurch.
const OCCLUDER_MIN_HEIGHT: = 2.5
const OCCLUDER_MIN_WIDTH: = 1.5
const OCCLUDER_MAX_FACES: = 1500       # je Modell, feinere lohnen den Rechenaufwand nicht
const OCCLUDER_FACE_BUDGET: = 120000   # je Gebiet, die größten Modelle zuerst

static var occluder_shapes: = {}       # Netz -> ArrayOccluder3D oder null, gilt für alle Gebiete

# Vor dem Zusammenfassen in optimize() aufrufen, solange die Modelle noch einzeln sind
func build_occluders() -> int:
	if not ProjectSettings.get_setting("rendering/occlusion_culling/use_occlusion_culling", false):
		return 0
	var found: = []
	for root in [nav, deco]:
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if not mi.visible or mi.mesh == null or mi.skin != null or mi.get_script() != null:
				continue
			if mi.mesh is PlaneMesh or mi.mesh is QuadMesh:
				continue
			var xf: Transform3D = mi.transform
			var p = mi.get_parent()
			var skip = false
			while p != self:
				if p.has_meta("dynamic") or not p.visible:
					skip = true
				if p is Node3D:
					xf = p.transform * xf
				p = p.get_parent()
			if skip:
				continue
			var size: Vector3 = (xf * mi.mesh.get_aabb()).size
			if size.y < OCCLUDER_MIN_HEIGHT or maxf(size.x, size.z) < OCCLUDER_MIN_WIDTH:
				continue
			if not _opaque(mi):
				continue
			found.append([size.y * maxf(size.x, size.z), mi])
	found.sort_custom(func(a, b): return a[0] > b[0])
	var faces: = 0
	var count: = 0
	for f in found:
		var mi: MeshInstance3D = f[1]
		var shape: ArrayOccluder3D = _occluder_shape(mi.mesh)
		if shape == null or faces + shape.indices.size() / 3 > OCCLUDER_FACE_BUDGET:
			continue
		faces += shape.indices.size() / 3
		var oi: = OccluderInstance3D.new()
		oi.occluder = shape
		oi.transform = mi.transform
		# neben das Modell hängen: wird es mit seiner Gruppe ausgeblendet, blockt auch nichts mehr
		mi.get_parent().add_child(oi)
		count += 1
	return count

func _occluder_shape(mesh: Mesh) -> ArrayOccluder3D:
	if not occluder_shapes.has(mesh):
		var verts: PackedVector3Array = mesh.get_faces()
		var shape: ArrayOccluder3D = null
		if verts.size() >= 3 and verts.size() / 3 <= OCCLUDER_MAX_FACES:
			shape = ArrayOccluder3D.new()
			shape.set_arrays(verts, PackedInt32Array(range(verts.size())))
		occluder_shapes[mesh] = shape
	return occluder_shapes[mesh]

# Durchsichtiges, Ausgeschnittenes und vom Shader Bewegtes darf nichts verdecken
func _opaque(mi: MeshInstance3D) -> bool:
	if mi.transparency > 0.0:
		return false
	for i in mi.mesh.get_surface_count():
		var m: Material = mi.get_active_material(i)
		if m is BaseMaterial3D:
			if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED or m.grow:
				return false
		elif m is ShaderMaterial and m.shader:
			var code: String = m.shader.code
			for word in ["ALPHA", "discard", "VERTEX =", "VERTEX +=", "blend_add", "blend_mix"]:
				if code.contains(word):
					return false
	return true

# ================================================================ Hindernisse & Rätsel
# Ein Hindernis (id) ist offen, wenn sein Flag gesetzt ist, der Gebietsboss schon besiegt
# wurde oder ein Glutmal dahinter bereits brennt (alte Spielstände sperren nie ein).

const AREA_BOSS: = {"vorstadt": "glocke", "gruft": "mutter", "mond": "frost", "felder": "prinz", "kluft": "drache", "sturm": "koenig", "wald": "klinge", "gipfel": "zwillinge", "friedhof": "wendel"}

func is_open(id: String, beyond: = []) -> bool:
	if open_ids.get(id, false) or G.flag("m_" + id):
		return true
	if AREA_BOSS.has(area) and G.flag("boss_" + AREA_BOSS[area]):
		return true
	for b in beyond:
		if G.S.get("bonfires", []).has(b):
			return true
	return false

# cb(animiert: bool) läuft beim Öffnen; ist schon offen, sofort und ohne Animation
func when_open(id: String, beyond: Array, cb: Callable):
	if is_open(id, beyond):
		open_ids[id] = true
	if open_ids.get(id, false):
		cb.call(false)
		return
	if not reactors.has(id):
		reactors[id] = []
	reactors[id].append(cb)

# Entwicklermenü: löst alle Rätsel dieses Gebiets (Sperren, Schalter, Winden, Flammen, Wächter, Banner)
func solve_puzzles() -> int:
	var count: = 0
	for id in reactors.keys():
		if not open_ids.get(id, false):
			open_obstacle(String(id), "")
			count += 1
	for id in gate_levers.keys():
		var gl: Dictionary = gate_levers[id]
		if gl.opened:
			continue
		gl.opened = true
		G.set_flag("gate_" + String(id))
		gl.n.remove_from_group("interact")
		gl.handle.rotation.x = -0.65
		gl.gate.position.y = gl.gate_pos.y - 4.6
		count += 1
	G.save_game()
	return count

func open_obstacle(id: String, msg: = ""):
	if open_ids.get(id, false):
		return
	open_ids[id] = true
	G.set_flag("m_" + id)
	for cb in reactors.get(id, []):
		cb.call(true)
	reactors.erase(id)
	if msg != "":
		say(msg, 4.0)
	A.play("bell-2", -8, 0.8)
	G.save_game()

func say(text: String, t: = 3.0):
	if G.main and G.main.hud:
		G.main.hud.subtitle(text, t)

# Sperre, die sich öffnet. look: "gitter", "holz", "stein", "eis" (fährt in den Boden), "feuer"
func barrier(id: String, pos: Vector3, yaw: float, width: float, h: float, look: = "gitter", beyond: = [], check: = "") -> StaticBody3D:
	var r: = _ent("door", id, pos, yaw, {"width": width, "height": h, "look": look})
	if r.is_empty():
		var none: = StaticBody3D.new()
		add_child(none)
		return none
	pos = r.p
	yaw = r.yaw
	width = float(r.props.width)
	h = float(r.props.height)
	look = String(r.props.look)
	var m: = _mark()
	var g = StaticBody3D.new()
	g.name = "barrier_" + id
	add_child(g)
	g.position = pos
	g.rotation.y = yaw
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(width, h, 0.6)
	cs.shape = sh
	cs.position.y = h / 2.0
	g.add_child(cs)
	var vis = Node3D.new()
	g.add_child(vis)
	var piece = func(c: Vector3, size: Vector3, m: Material, rot: = Vector3.ZERO):
		var mi = MeshInstance3D.new()
		mi.mesh = unit_box()
		mi.scale = size
		mi.material_override = m
		vis.add_child(mi)
		mi.position = c
		mi.rotation = rot
	match look:
		"gitter":
			var iron = Lib.named("darksteel")
			var n = int(width / 0.5)
			for i in n + 1:
				var x = -width / 2.0 + i * width / n
				piece.call(Vector3(x, h / 2.0, 0), Vector3(0.11, h, 0.11), iron)
				piece.call(Vector3(x, h + 0.12, 0), Vector3(0.16, 0.3, 0.16), iron)
			for k in int(h / 1.1) + 1:
				piece.call(Vector3(0, min(h - 0.15, 0.4 + k * 1.1), 0), Vector3(width, 0.14, 0.16), iron)
		"holz":
			var n = int(ceil(width / 0.55))
			for i in n:
				var x = -width / 2.0 + (i + 0.5) * width / n
				piece.call(Vector3(x, h / 2.0, 0), Vector3(width / n - 0.04, h - 0.1 * (i % 3), 0.35), Lib.world("wood"))
			for y in [h * 0.22, h * 0.75]:
				piece.call(Vector3(0, y, 0), Vector3(width, 0.3, 0.5), Lib.named("darksteel"))
		"stein":
			piece.call(Vector3(0, h / 2.0, 0), Vector3(width, h, 0.55), Lib.world("stone_dark"))
			for y in [h * 0.15, h * 0.5, h * 0.85]:
				piece.call(Vector3(0, y, 0), Vector3(width * 0.92, 0.16, 0.66), Lib.world("stone"))
			for i in 3:
				piece.call(Vector3(-width * 0.25 + i * width * 0.25, h * 0.66, 0), Vector3(0.42, 0.42, 0.7), Lib.emat("seal_glow", Color(0.5, 0.85, 0.7), 1.2), Vector3(0, 0, PI / 4))
		"eis":
			var ice = Lib.named("ice")
			var n = int(ceil(width / 0.9))
			for i in n:
				var x = -width / 2.0 + (i + 0.5) * width / n
				piece.call(Vector3(x, h / 2.0, 0), Vector3(width / n + 0.2, h - 0.4 * (i % 3), 0.55), ice, Vector3(0, 0, sin(i * 2.3) * 0.06))
		"feuer":
			var n = int(width / 2.2)
			for i in n:
				var x = -width / 2.0 + (i + 0.5) * width / n
				Fx.fire(vis, Vector3(x, 0.2, 0), 2.6, Color(1.0, 0.42, 0.08), i % 5 == 2)
				piece.call(Vector3(x, 0.15, 0), Vector3(width / n, 0.3, 1.0), Lib.emat("ember_bed", Color(0.75, 0.16, 0.02), 0.6))
				piece.call(Vector3(x, 0.45, 0), Vector3(2.0, 0.22, 0.22), Lib.world("wood"), Vector3(0, sin(i * 3.1) * 0.8, 0.3))
	Lib.follow(g)
	_capture(r.key, m)
	when_open(id, beyond, func(anim: bool):
		if look == "feuer":
			if anim:
				cs.set_deferred("disabled", true)
			else:
				cs.disabled = true
			vis.visible = false
			if anim:
				for i in 6:
					Fx.burst(G.main.fx_root, pos + Vector3(-width / 2.0 + i * width / 5.0, 1.0, 0), Color(0.8, 0.82, 0.85), 40, 2.5, 0.2, 1.8, false, -1.0)
			return
		var to = pos.y - h - 0.8
		if anim:
			A.at("creak2", pos, 8, 0.6)
			A.at("impactMetal_heavy_002", pos, 8, 0.5)
			create_tween().tween_property(g, "position:y", to, 2.2)
		else:
			g.position.y = to)
	return g

# Hebel oder Winde aus Blender (tools/blender/schalter.py). Steht dauerhaft; wirkt einmal.
func lever(id: String, pos: Vector3, msg: String, prompt: = "Hebel ziehen", kind: = "hebel", beyond: = []):
	var r: = _ent("lever", id, pos, 0.0, {"msg": msg, "prompt": prompt, "look": kind, "once": true, "actions": [{"type": "open_door", "door": id}]})
	if r.is_empty():
		return
	pos = r.p
	msg = String(r.props.msg)
	prompt = String(r.props.prompt)
	kind = String(r.props.look)
	var m: = _mark()
	var yaw_: float = r.yaw
	var post = Node3D.new()
	post.set_meta("hide_in_theme", true)
	add_child(post)
	post.position = pos
	post.add_child(Lib.prop(kind))
	var handle = Node3D.new()
	post.add_child(handle)
	if kind == "winde":
		# Windenrad in der Radmitte (tools/blender/schalter.py), dreht um z
		handle.position = Vector3(0, 1.05, 0.40)
		handle.add_child(Lib.prop("winde_rad"))
	else:
		# Hebelarm im Drehpunkt des Lagerbocks, ruht nach vorn gelehnt
		handle.position = Vector3(0, 0.83, 0)
		handle.rotation.x = 0.65
		post.rotation.y = yaw_
		cylinder_col(pos, 0.35, 1.0)
	Lib.follow(handle)
	glow(pos + Vector3(0, 2.0, 0), Color(1.0, 0.75, 0.4), 0.9, 5.0)
	var n = Interactable.new(prompt, Callable(), 0.6)
	n.set_meta("shared", true)
	add_child(n)
	n.position = pos
	n.name = "lever_" + id
	_capture(r.key, m)
	var prop_ = "rotation:z" if kind == "winde" else "rotation:x"
	var val = TAU if kind == "winde" else -0.65
	var move: = func(anim: bool):
		if anim:
			create_tween().tween_property(handle, prop_, val, 1.6 if kind == "winde" else 0.4)
		else:
			handle.set_indexed(prop_, val)
	if r.over.has("actions"):
		# Im Editor geänderte Auslöser
		var flag_: String = "used_" + r.key
		if bool(r.props.once) and G.flag(flag_):
			n.remove_from_group("interact")
			move.call(false)
			return
		n.action = func():
			A.at("creak2", pos, 6, 0.8)
			move.call(true)
			if bool(r.props.once):
				G.set_flag(flag_)
				n.remove_from_group("interact")
			if msg != "":
				say(msg, 4.0)
			LevelEvents.run(self, r.props.actions)
			G.save_game()
			return 1.7 if kind == "winde" else 0.5
		return
	when_open(id, beyond, func(anim: bool):
		n.remove_from_group("interact")
		move.call(anim))
	n.action = func():
		A.at("creak2", pos, 6, 0.8)
		open_obstacle(id, msg)

# Zugbrücke / umstürzender Stamm: Drehpunkt "hinge", gesenkt reicht das Deck bis "tip" (gleiche Höhe)
func drawbridge(id: String, hinge: Vector3, tip: Vector3, width: float, beyond: = [], trunk_: = false):
	var d = tip - hinge
	var len_ = d.length()
	var piv = Node3D.new()
	piv.name = "bridge_" + id
	piv.set_meta("hide_in_theme", true)
	add_child(piv)
	piv.position = hinge
	piv.rotation.y = atan2(d.x, d.z)
	var tilt = Node3D.new()
	piv.add_child(tilt)
	var body = StaticBody3D.new()
	tilt.add_child(body)
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(width, 0.4, len_ + 0.7)
	cs.shape = sh
	cs.position = Vector3(0, -0.2, len_ / 2.0)
	body.add_child(cs)
	var mk = func(c: Vector3, size: Vector3, m: Material, rot: = Vector3.ZERO):
		var mi = MeshInstance3D.new()
		mi.mesh = unit_box()
		mi.scale = size
		mi.material_override = m
		tilt.add_child(mi)
		mi.position = c
		mi.rotation = rot
	if trunk_:
		for i in 3:
			var mi = MeshInstance3D.new()
			mi.mesh = _trunk_mesh()
			mi.material_override = Flora.mat("x_rinde_moos") if area == "wald" else _bark()
			tilt.add_child(mi)
			mi.position = Vector3((i - 1) * width * 0.3, -0.75 if i == 1 else -0.95, len_ / 2.0)
			mi.rotation.x = PI / 2
			mi.scale = Vector3(0.75 if i == 1 else 0.55, len_ + 1.0, 0.75 if i == 1 else 0.55)
		mk.call(Vector3(0, -0.12, len_ / 2.0), Vector3(width * 0.8, 0.2, len_), _bark())
		for s in [-1.0, 1.0]:
			mk.call(Vector3(s * width * 0.45, 0.1, len_ * 0.6), Vector3(0.14, 0.14, len_ * 0.5), _bark(), Vector3(0.1, s * 0.05, 0))
	else:
		var n = int(len_ / 0.6)
		for i in n + 1:
			mk.call(Vector3(0, -0.08, i * len_ / n), Vector3(width, 0.16, len_ / n - 0.05), Lib.world("wood"))
		for s in [-1.0, 1.0]:
			mk.call(Vector3(s * (width / 2.0 - 0.15), -0.3, len_ / 2.0), Vector3(0.3, 0.3, len_), Lib.named("darksteel"))
			for i in int(len_ / 2.0) + 1:
				mk.call(Vector3(s * (width / 2.0 - 0.1), 0.45, i * 2.0), Vector3(0.14, 0.9, 0.14), Lib.world("wood"))
			mk.call(Vector3(s * (width / 2.0 - 0.1), 0.9, len_ / 2.0), Vector3(0.1, 0.1, len_), Lib.world("wood"))
	# Geländer (Kollision), damit niemand seitlich ins Leere tritt
	for s in [-1.0, 1.0]:
		var c2 = CollisionShape3D.new()
		var b2 = BoxShape3D.new()
		b2.size = Vector3(0.15, 1.3, len_)
		c2.shape = b2
		c2.position = Vector3(s * (width / 2.0 + 0.02), 0.65, len_ / 2.0)
		body.add_child(c2)
	Lib.follow(tilt)
	tilt.rotation.x = -1.45
	when_open(id, beyond, func(anim: bool):
		if anim:
			A.at("creak1", hinge, 10, 0.5)
			var t = create_tween()
			t.tween_property(tilt, "rotation:x", 0.0, 2.6).set_trans(Tween.TRANS_BOUNCE if trunk_ else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if trunk_ else Tween.EASE_IN_OUT)
			t.tween_callback(func():
				A.at("impactMetal_heavy_002", tip, 10, 0.5)
				Fx.burst(G.main.fx_root, tip + Vector3(0, 0.3, 0), Color(0.6, 0.55, 0.48), 50, 3.0, 0.15, 1.2, false, 1.0))
		else:
			tilt.rotation.x = 0.0)

# Lesbare Steintafel für Hinweise (Modell aus tools/blender/tafeln.py)
const TAFEL_LOD: = 14.0      # ab hier die grobe Fernversion
const TAFEL_WEG: = 36.0      # ab hier ganz ausblenden
func tablet(pos: Vector3, yaw: float, title: String, lines: Array, id: = ""):
	var key_id: = id if id != "" else "%.1f,%.1f,%.1f" % [pos.x, pos.y, pos.z]
	var r: = _ent("tablet", key_id, pos, yaw, {"title": title, "text": "\n".join(PackedStringArray(lines))})
	if r.is_empty():
		return
	pos = r.p
	yaw = r.yaw
	title = r.props.title
	if r.over.has("text"):
		lines = Array(String(r.props.text).split("\n", false))
	var m: = _mark()
	var t = prop("stein_tafel", pos, yaw)
	t.visibility_range_end = TAFEL_LOD
	t.visibility_range_end_margin = 1.5
	var f = prop("stein_tafel_fern", pos, yaw)
	f.visibility_range_begin = TAFEL_LOD
	f.visibility_range_begin_margin = 1.5
	f.visibility_range_end = TAFEL_WEG
	f.visibility_range_end_margin = 2.0
	cylinder_col(pos, 0.45, 2.0)
	var n = Interactable.new(G.t("Lesen: ") + G.t(title), func(): G.main.menus.dialog(title, lines, Callable()), 0.6)
	add_child(n)
	n.position = pos
	_capture(r.key, m)

# Verschlossene Stelle, die nur Text zeigt (bis das Hindernis offen ist)
func locked_hint(id: String, pos: Vector3, prompt: String, text: String, beyond: = []):
	var r: = _ent("inspect", id, pos, 0.0, {"prompt": prompt, "text": text})
	if r.is_empty():
		return
	pos = r.p
	prompt = String(r.props.prompt)
	text = String(r.props.text)
	var m: = _mark()
	var n = Interactable.new(prompt, func(): say(text, 4.5), 0.8)
	n.name = "locked_" + id
	add_child(n)
	n.position = pos
	when_open(id, beyond, func(_a: bool): n.remove_from_group("interact"))
	_capture(r.key, m)

# Schlüsselgegenstand; setzt "key_<id>"
func key_item(id: String, pos: Vector3, label: String, text: String, mesh: = ""):
	var r: = _ent("keyitem", id, pos, 0.0, {"label": label, "text": text})
	if r.is_empty() or G.flag("key_" + id):
		return
	pos = r.p
	label = String(r.props.label)
	text = String(r.props.text)
	var mark: = _mark()
	var n = Interactable.new(G.t(label) + G.t(" aufheben"), Callable(), 0.6)
	add_child(n)
	n.position = pos
	n.name = "key_" + id
	if mesh != "":
		var mp = Lib.prop(mesh)
		n.add_child(mp)
		mp.position.y = 0.7
		mp.rotation = Vector3(0, 0.6, 2.4)
	var p = Fx.particles(Color(1.0, 0.85, 0.4), 24, 0.06, 1.4)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15
	p.gravity = Vector3(0, 0.45, 0)
	p.position.y = 0.3
	n.add_child(p)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.4)
	l.light_energy = 1.2
	l.omni_range = 4.0
	l.position.y = 0.8
	n.add_child(l)
	n.action = func():
		G.set_flag("key_" + id)
		A.play("confirmation_001", -2)
		say(text, 4.5)
		G.save_game()
		n.remove_from_group("interact")
		n.queue_free()
	_capture(r.key, mark)

# Schloss: öffnet "id" nur mit dem Schlüssel
func keyhole(id: String, key: String, pos: Vector3, locked_text: String, msg: String, beyond: = [], prompt: = "Aufschließen"):
	var r: = _ent("keyhole", id, pos, 0.0, {"prompt": prompt, "text": locked_text, "msg": msg})
	if r.is_empty():
		return
	pos = r.p
	prompt = String(r.props.prompt)
	locked_text = String(r.props.text)
	msg = String(r.props.msg)
	var m: = _mark()
	var n = Interactable.new(prompt, Callable(), 0.8)
	n.set_meta("shared", true)
	n.name = "lock_" + id
	add_child(n)
	n.position = pos
	n.action = func():
		if G.flag("key_" + key):
			open_obstacle(id, msg)
		else:
			A.play("error_004", -6)
			say(locked_text, 4.5)
	when_open(id, beyond, func(_a: bool): n.remove_from_group("interact"))
	_capture(r.key, m)

# Feuerschalen in der richtigen Reihenfolge entzünden. order = Indizes in spots
func flame_puzzle(id: String, spots: Array, order: Array, names: Array, msg: String, beyond: = [], col: = Color(0.45, 1.0, 0.75)):
	var lit: Array = []
	var fires: Array = []
	for i in spots.size():
		var part: = _part(id, i, spots[i])
		var p: Vector3 = part.p
		var m: = _mark()
		# Dieselbe Feuerschale wie ueberall im Level (tools/blender/fackelhalter.py)
		prop("fackelhalter", p, rf(0.0, TAU))
		cylinder_col(p, 0.5, 1.2)
		var f = Fx.fire(self, p + Vector3(0, 1.06, 0), 1.0, col, true)
		f.set_meta("hide_in_theme", true)
		f.visible = false
		fires.append(f)
		var n = Interactable.new(G.t("%s entzünden") % G.t(names[i]), Callable(), 0.7)
		n.set_meta("shared", true)
		n.name = "flame_%s_%d" % [id, i]
		add_child(n)
		n.position = p
		when_open(id, beyond, func(_a: bool):
			fires[i].visible = true
			n.remove_from_group("interact"))
		n.action = func():
			if lit.has(i):
				return
			if not order.is_empty() and order[lit.size()] != i:
				for f2 in fires:
					f2.visible = false
				lit.clear()
				A.play("error_004", -6)
				say("Die Flammen verlöschen. Das war nicht die Reihenfolge.", 3.5)
				return
			lit.append(i)
			fires[i].visible = true
			A.at("magic-1", p, 6, 0.7 + 0.2 * lit.size())
			if lit.size() == (spots.size() if order.is_empty() else order.size()):
				open_obstacle(id, msg)
			return 0.45
		_capture(part.key, m)

# Drehbare Wächterstatuen: jede Drehung 90°. facing: 0=Nord(+z) 1=Ost(+x) 2=Süd 3=West
func turn_puzzle(id: String, spots: Array, start: Array, want: Array, msg: String, beyond: = [], names: = []):
	var state = start.duplicate()
	var heads: Array = []
	for i in spots.size():
		var part: = _part(id, i, spots[i])
		var p: Vector3 = part.p
		var m: = _mark()
		box(p + Vector3(0, 0.3, 0), Vector3(1.4, 0.6, 1.4), "stone", Vector3.ZERO, false)
		cylinder_col(p, 0.75, 2.0)
		var h = Node3D.new()
		h.set_meta("hide_in_theme", true)
		add_child(h)
		h.position = p + Vector3(0, 0.6, 0)
		var s = Lib.prop("statue_knight")
		h.add_child(s)
		s.scale = Vector3.ONE * 0.85
		Lib.follow(s)
		var beam = MeshInstance3D.new()
		beam.mesh = unit_box()
		beam.scale = Vector3(0.14, 0.05, 2.4)
		beam.material_override = Lib.emat("moon_beam", Color(0.55, 0.75, 1.0), 2.2)
		h.add_child(beam)
		beam.position = Vector3(0, -0.55, 1.7)
		h.rotation.y = state[i] * PI / 2.0
		heads.append(h)
		var n = Interactable.new(G.t(names[i] if i < names.size() else "Wächter") + G.t(" drehen"), Callable(), 0.9)
		n.set_meta("shared", true)
		n.name = "turn_%s_%d" % [id, i]
		add_child(n)
		n.position = p
		when_open(id, beyond, func(_a: bool):
			heads[i].rotation.y = want[i] * PI / 2.0
			n.remove_from_group("interact"))
		n.action = func():
			state[i] = (state[i] + 1) % 4
			A.at("creak1", p, 5, 0.6)
			var tw = create_tween()
			tw.tween_property(heads[i], "rotation:y", heads[i].rotation.y + PI / 2.0, 0.45)
			if state == want:
				tw.tween_callback(func(): open_obstacle(id, msg))
			return 0.55
		_capture(part.key, m)

# Bannerwinden: jede schaltet ihr Banner oben/unten; die richtige Stellung öffnet
func banner_puzzle(id: String, spots: Array, want: Array, names: Array, msg: String, beyond: = []):
	var state: Array = []
	var flags_: Array = []
	for i in spots.size():
		var part: = _part(id, i, spots[i])
		var p: Vector3 = part.p
		var m: = _mark()
		state.append(false)
		box(p + Vector3(0, 3.0, 0.6), Vector3(0.18, 6.0, 0.18), "wood", Vector3.ZERO, false)
		box(p + Vector3(0, 0.55, 0), Vector3(0.5, 1.1, 0.5), "wood", Vector3.ZERO, false)
		cylinder_col(p + Vector3(0, 0, 0.2), 0.4, 1.4)
		var f = MeshInstance3D.new()
		f.mesh = unit_box()
		f.scale = Vector3(1.5, 1.9, 0.06)
		f.material_override = Lib.named(["cloth_red", "cloth_white", "cloth_blue"][i % 3])
		f.set_meta("hide_in_theme", true)
		add_child(f)
		f.position = p + Vector3(0, 2.2, 0.48)
		Lib.follow(f)
		flags_.append(f)
		var n = Interactable.new(G.t("%s: Winde drehen") % G.t(names[i]), Callable(), 0.7)
		n.set_meta("shared", true)
		n.name = "banner_%s_%d" % [id, i]
		add_child(n)
		n.position = p
		when_open(id, beyond, func(_a: bool):
			flags_[i].position.y = p.y + (5.0 if want[i] else 2.2)
			n.remove_from_group("interact"))
		n.action = func():
			state[i] = not state[i]
			A.at("creak1", p, 5, 0.9)
			var tw = create_tween()
			tw.tween_property(flags_[i], "position:y", p.y + (5.0 if state[i] else 2.2), 0.6)
			say(G.t("%s: Banner %s.") % [G.t(names[i]), G.t("gehisst" if state[i] else "eingeholt")], 2.0)
			if state == want:
				tw.tween_callback(func(): open_obstacle(id, msg))
			return 0.7
		_capture(part.key, m)

# Tutorial-/Orientierungshinweis, sobald der Spieler näher als radius kommt
func hint(pos: Vector3, radius: float, text: String):
	var r: = _ent("hint", _at(pos), pos, 0.0, {"radius": radius, "text": text})
	if r.is_empty():
		return
	pos = r.p
	radius = float(r.props.radius)
	text = String(r.props.text)
	hints.append({"pos": pos, "r": radius, "text": text, "done": false})

func _check_hints():
	if hints.is_empty() or G.main == null or G.main.player == null or G.main.busy:
		return
	var p: Vector3 = G.main.player.global_position
	for h in hints:
		if not h.done and p.distance_to(h.pos) < h.r:
			h.done = true
			if G.main.hud.has_method("hint"):
				G.main.hud.call("hint", h.text)
			else:
				G.main.hud.subtitle(h.text, 5.0)
			return

# Nebel-/Wolkenmeer tief unten, damit Türme und Klippen darin versinken
func cloud_sea(c: Vector3, y: float, col: Color, under: Color, inner: = 0.0, count: = 520, radius: = 260.0):
	var q = QuadMesh.new()
	q.size = Vector2(1, 1)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Lib.tex("smoke.png")
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.disable_fog = true
	q.material = m
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		var a = rf(0, TAU)
		var d = inner + sqrt(rf(0, 1)) * (radius - inner)
		var s = rf(20, 46)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s * 0.45, s)), c + Vector3(sin(a) * d, y - c.y + rf(-3, 3), cos(a) * d)))
	var n = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deco.add_child(n)
	var sea = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	sea.mesh = pm
	var sm = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = under
	sm.albedo_texture = Lib.tex("noise.jpg")
	sm.uv1_scale = Vector3.ONE * 9.0
	sea.material_override = sm
	deco.add_child(sea)
	sea.position = Vector3(c.x, y - 13.0, c.z)

# Flacher Übergang (Kollision + Sicht), damit man aus Gräben wieder herauskommt
func ramp(a: Vector3, b: Vector3, width: float, mat: = "stone", visible_: = true):
	var d = b - a
	var flat = Vector2(d.x, d.z).length()
	var basis_ = Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, - atan2(d.y, flat))
	var body = box((a + b) / 2.0 - basis_.y * 0.2, Vector3(width, 0.4, d.length() + 0.05), mat, Vector3.ZERO, true, visible_)
	body.basis = basis_
