class_name Lib


static var mats: = {}
static var props: = {}
static var armor: = {}
static var anim_lib: AnimationLibrary = null
static var scenes: = {}

static func tex(n: String) -> Texture2D:
	return load("res://assets/tex/" + n)


# Bewegtes Objekt: Texturen sollen mit dem Objekt mitgehen statt in der Welt stehen zu bleiben.
# Für alle Mesh-Kinder: Welt-Triplanar wird zu lokalem Triplanar mit passender Skalierung,
# Editor-Materialien bekommen die Kennzeichnung follow_object. Nichts wird für statische Objekte geändert.
static var _follow_mats: = {}

static func follow(root: Node) -> void:
	var list: Array = []
	if root is MeshInstance3D:
		list.append(root)
	for c in root.find_children("*", "MeshInstance3D", true, false):
		list.append(c)
	for mi: MeshInstance3D in list:
		if mi.mesh == null:
			continue
		var s: Vector3 = mi.global_transform.basis.get_scale().abs() if mi.is_inside_tree() else Vector3.ONE
		var k: String = "%.4f,%.4f,%.4f" % [s.x, s.y, s.z]
		if mi.material_override != null:
			var m: Material = _follow_mat(mi.material_override, s, k)
			if m != null:
				mi.material_override = m
		else:
			for i in mi.mesh.get_surface_count():
				var src: Material = mi.get_surface_override_material(i)
				if src == null:
					src = mi.mesh.surface_get_material(i)
				var m: Material = _follow_mat(src, s, k)
				if m != null:
					mi.set_surface_override_material(i, m)

static func _follow_mat(src: Material, s: Vector3, k: String) -> Material:
	if src is StandardMaterial3D:
		var st: StandardMaterial3D = src
		if not st.uv1_world_triplanar:
			return null
		var key: String = "std:%d:%s" % [src.get_instance_id(), k]
		if not _follow_mats.has(key):
			var d: StandardMaterial3D = st.duplicate()
			d.uv1_world_triplanar = false
			d.uv1_triplanar = true
			d.uv1_scale = Vector3(st.uv1_scale.x * s.x, st.uv1_scale.y * s.y, st.uv1_scale.z * s.z)
			_follow_mats[key] = d
		return _follow_mats[key]
	if src is ShaderMaterial:
		var sm: ShaderMaterial = src
		if sm.shader == null or not (sm.shader.resource_path in ["res://assets/shaders/editor_mat.gdshader", "res://assets/shaders/mauer.gdshader"]):
			return null
		if sm.get_shader_parameter("follow_object") == true:
			return null
		var key: String = "sh:%d" % src.get_instance_id()
		if not _follow_mats.has(key):
			var d: ShaderMaterial = sm.duplicate()
			d.set_shader_parameter("follow_object", true)
			_follow_mats[key] = d
		return _follow_mats[key]
	return null


static func wmat(name: String, alb: String, nrm: String, scale: float, tint: Color, rough: = 0.92, metal: = 0.0, nstr: = 1.0) -> StandardMaterial3D:
	if mats.has(name):
		return mats[name]
	var m = StandardMaterial3D.new()
	m.albedo_texture = tex(alb)
	m.albedo_color = tint
	if nrm != "":
		m.normal_enabled = true
		m.normal_texture = tex(nrm)
		m.normal_scale = nstr
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats[name] = m
	return m

# Boden mit Relief aus der Höhenkarte (Höhenkarten: tools/blender/bodenziegel.py, tools/mauerziegel.py, tools/erdboden.py),
# ohne zweite Schicht (die Böden je Biom stehen in flora.gd). base = cobble, ground oder gravel
static func pflaster(name: String, scale: float, tint: Color, rough: float, nstr: float, base: String = "cobble", depth: float = 0.07) -> ShaderMaterial:
	if mats.has(name):
		return mats[name]
	var m = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/pflaster.gdshader")
	m.set_shader_parameter("a_tex", tex(base + "_alb.jpg"))
	m.set_shader_parameter("a_nrm", tex(base + "_nrm.jpg"))
	m.set_shader_parameter("a_orh", tex(base + "_orh.png"))
	m.set_shader_parameter("a_scale", scale)
	m.set_shader_parameter("a_tint", tint)
	m.set_shader_parameter("c_tint", tint)
	m.set_shader_parameter("roughness", rough)
	m.set_shader_parameter("nstr", nstr)
	m.set_shader_parameter("depth", depth)
	m.set_shader_parameter("cover", 0.0)
	mats[name] = m
	return m

# Mauerziegel mit Relief aus der Höhenkarte
static func mauer(name: String, scale: float, tint: Color, rough: = 0.92) -> ShaderMaterial:
	if mats.has(name):
		return mats[name]
	var m = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/mauer.gdshader")
	m.set_shader_parameter("a_tex", tex("mauer_alb.jpg"))
	m.set_shader_parameter("a_nrm", tex("mauer_nrm.jpg"))
	m.set_shader_parameter("a_orh", tex("mauer_orh.png"))
	m.set_shader_parameter("noise_tex", tex("noise.jpg"))
	m.set_shader_parameter("a_scale", scale)
	m.set_shader_parameter("a_tint", tint)
	m.set_shader_parameter("roughness", rough)
	mats[name] = m
	return m

static func world(n: String) -> Material:
	var g = Flora.ground(n)
	if g:
		return g
	match n:
		"cobble": return pflaster("cobble", 0.2, Color(0.78, 0.76, 0.74), 0.9, 1.0)
		"cobble_wet": return pflaster("cobble_wet", 0.2, Color(0.45, 0.47, 0.52), 0.35, 1.0)
		"cobble_snow": return pflaster("cobble_snow", 0.2, Color(0.72, 0.8, 1.0), 0.6, 1.0)
		"brick": return mauer("brick", 0.28, Color(0.82, 0.78, 0.72))
		"brick_dark": return mauer("brick_dark", 0.24, Color(0.45, 0.44, 0.45))
		"brick_blue": return mauer("brick_blue", 0.26, Color(0.48, 0.54, 0.7))
		"rock": return wmat("rock", "rock_alb.jpg", "rock_nrm.jpg", 0.16, Color(0.62, 0.6, 0.57), 0.95, 0.0, 1.3)
		"rock_dark": return wmat("rock_dark", "rock_alb.jpg", "rock_nrm.jpg", 0.12, Color(0.34, 0.35, 0.38), 0.9, 0.0, 1.3)
		"rock_snow": return wmat("rock_snow", "rock_alb.jpg", "rock_nrm.jpg", 0.14, Color(0.55, 0.63, 0.8), 0.85)
		"ground": return pflaster("ground", 0.2, Color(0.62, 0.58, 0.48), 0.92, 1.0, "ground", 0.035)
		"gravel": return pflaster("gravel", 0.25, Color(0.55, 0.5, 0.45), 0.92, 1.0, "gravel", 0.045)
		"wood": return wmat("wood", "wood_alb.jpg", "wood_nrm.jpg", 0.4, Color(0.55, 0.45, 0.38), 0.8)
		"snow": return wmat("snow", "snow_alb.jpg", "snow_nrm.jpg", 0.14, Color(0.78, 0.83, 0.95), 0.6, 0.0, 0.7)
		"ice": return wmat("ice", "ice_alb.jpg", "ice_nrm.jpg", 0.055, Color(0.34, 0.47, 0.66), 0.14, 0.3, 0.22)
		"stone": return wmat("stone", "rock_alb.jpg", "rock_nrm.jpg", 0.45, Color(0.66, 0.63, 0.58), 0.9)
		"stone_dark": return mauer("stone_dark", 0.35, Color(0.42, 0.42, 0.45), 0.9)
		"roof": return wmat("roof", "brick_alb.jpg", "brick_nrm.jpg", 0.7, Color(0.16, 0.19, 0.27), 0.65, 0.15)
		"iron": return wmat("iron", "metal_alb.jpg", "metal_nrm.jpg", 1.0, Color(0.14, 0.13, 0.12), 0.5, 0.7)
		"ash_floor": return pflaster("ash_floor", 0.1, Color(0.68, 0.71, 0.78), 0.95, 1.2)
		"ash_rock": return wmat("ash_rock", "rock_alb.jpg", "rock_nrm.jpg", 0.1, Color(0.58, 0.62, 0.72), 0.95, 0.0, 1.4)
		"obsidian": return wmat("obsidian", "rock_alb.jpg", "rock_nrm.jpg", 0.22, Color(0.07, 0.07, 0.1), 0.35, 0.2, 1.6)
		"ash_dark": return pflaster("ash_dark", 0.14, Color(0.22, 0.23, 0.28), 0.95, 1.2)
	return wmat("fallback", "noise.jpg", "", 0.3, Color(0.5, 0.5, 0.5))


static func umat(key: String, alb: String, nrm: String, col: Color, metal: float, rough: float, uvs: = 1.0) -> StandardMaterial3D:
	if mats.has(key):
		return mats[key]
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	if alb != "":
		m.albedo_texture = tex(alb)
	if nrm != "":
		m.normal_enabled = true
		m.normal_texture = tex(nrm)
		m.normal_scale = 0.8
	m.metallic = metal
	m.roughness = rough
	m.uv1_scale = Vector3.ONE * uvs
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	mats[key] = m
	return m

static func emat(key: String, col: Color, energy: float) -> StandardMaterial3D:
	if mats.has(key):
		return mats[key]
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	mats[key] = m
	return m

static func named(n: String) -> Material:
	if n.begins_with("x_"):
		return Flora.mat(n)
	match n:
		"steel": return umat("steel", "metal_alb.jpg", "metal_nrm.jpg", Color(0.66, 0.68, 0.72), 0.85, 0.42)
		"darksteel": return umat("darksteel", "metal_alb.jpg", "metal_nrm.jpg", Color(0.27, 0.27, 0.29), 0.8, 0.45)
		"gold": return umat("gold", "metal_alb.jpg", "metal_nrm.jpg", Color(1.0, 0.74, 0.34), 0.95, 0.35)
		"bronze": return umat("bronze", "metal_alb.jpg", "metal_nrm.jpg", Color(0.66, 0.46, 0.27), 0.9, 0.45)
		"rust": return umat("rust", "metal_alb.jpg", "metal_nrm.jpg", Color(0.42, 0.26, 0.17), 0.55, 0.75)
		# Eigene Schlüssel: "wood" und "iron" vergibt Lib.world() schon an die Weltmaterialien.
		# Mit demselben Schlüssel bekäme ein bewegtes Teil das Welt-Material (Textur bleibt in der Welt stehen).
		"iron": return umat("u_iron", "metal_alb.jpg", "metal_nrm.jpg", Color(0.22, 0.2, 0.19), 0.75, 0.55)
		"chain": return umat("chain", "chain_alb.jpg", "chain_nrm.jpg", Color(0.42, 0.42, 0.44), 0.7, 0.55, 3.0)
		"leather": return umat("leather", "leather_alb.jpg", "leather_nrm.jpg", Color(0.33, 0.21, 0.13), 0.0, 0.7)
		"leather_dark": return umat("leather_dark", "leather_alb.jpg", "leather_nrm.jpg", Color(0.15, 0.11, 0.09), 0.0, 0.65)
		"cloth": return umat("cloth", "cloth_alb.jpg", "cloth_nrm.jpg", Color(0.29, 0.25, 0.21), 0.0, 0.95, 2.0)
		"cloth_red": return umat("cloth_red", "cloth_alb.jpg", "cloth_nrm.jpg", Color(0.42, 0.06, 0.045), 0.0, 0.92, 2.0)
		"cloth_blue": return umat("cloth_blue", "cloth_alb.jpg", "cloth_nrm.jpg", Color(0.09, 0.17, 0.38), 0.0, 0.9, 2.0)
		"cloth_white": return umat("cloth_white", "cloth_alb.jpg", "cloth_nrm.jpg", Color(0.78, 0.8, 0.88), 0.0, 0.9, 2.0)
		"fur": return umat("fur", "fur_alb.jpg", "fur_nrm.jpg", Color(0.3, 0.22, 0.16), 0.0, 1.0)
		"fur_white": return umat("fur_white", "fur_alb.jpg", "fur_nrm.jpg", Color(0.72, 0.8, 0.86), 0.0, 0.9)
		"bone": return umat("bone", "leather_alb.jpg", "leather_nrm.jpg", Color(0.78, 0.72, 0.6), 0.0, 0.7)
		"skin": return umat("skin", "leather_alb.jpg", "leather_nrm.jpg", Color(0.5, 0.36, 0.28), 0.0, 0.75)
		"black": return umat("black", "", "", Color(0.004, 0.004, 0.004), 0.0, 1.0)
		"wood": return umat("u_wood", "wood_alb.jpg", "wood_nrm.jpg", Color(0.42, 0.3, 0.2), 0.0, 0.8)
		"ember": return emat("ember", Color(1.0, 0.36, 0.05), 3.0)
		"rune_line": return emat("rune_line", Color(1.0, 0.75, 0.35), 1.1)
		"glass": return emat("glass", Color(1.0, 0.62, 0.22), 1.6)
		"ice":
			if not mats.has("uice"):
				var m = umat("uice", "ice_alb.jpg", "ice_nrm.jpg", Color(0.6, 0.85, 1.0), 0.2, 0.08)
				m.emission_enabled = true
				m.emission = Color(0.12, 0.35, 0.7)
				m.emission_energy_multiplier = 0.9
			return mats["uice"]
		"stone", "roof": return world(n)
		"stone_dark": return wmat("stone_dark_figur", "brick_alb.jpg", "brick_nrm.jpg", 0.35, Color(0.42, 0.42, 0.45), 0.9)
		# Stein für bewegte Figuren (Steingargoyle): Textur in UV-Raum, damit sie am Koerper haelt
		"stone_figur": return umat("stone_figur", "brick_alb.jpg", "brick_nrm.jpg", Color(0.42, 0.42, 0.45), 0.0, 0.9, 2.0)
		"snow": return world("snow")
		# Waffen (assets/models/weapons.glb)
		"silver": return umat("silver", "metal_alb.jpg", "", Color(0.86, 0.89, 0.95), 0.95, 0.24)
		"edge": return umat("edge", "", "", Color(0.82, 0.84, 0.88), 0.95, 0.2)
		"copper": return umat("copper", "metal_alb.jpg", "metal_nrm.jpg", Color(0.9, 0.46, 0.26), 0.9, 0.38)
		"bronze_edge": return umat("bronze_edge", "metal_alb.jpg", "", Color(0.95, 0.7, 0.42), 0.9, 0.3)
		"verdigris": return umat("verdigris", "metal_alb.jpg", "metal_nrm.jpg", Color(0.19, 0.27, 0.22), 0.6, 0.65)
		"sunsteel": return umat("sunsteel", "metal_alb.jpg", "", Color(1.0, 0.86, 0.55), 0.9, 0.26)
		"scorch": return umat("scorch", "metal_alb.jpg", "metal_nrm.jpg", Color(0.3, 0.2, 0.16), 0.7, 0.55)
		"char": return umat("char", "rock_alb.jpg", "rock_nrm.jpg", Color(0.1, 0.085, 0.08), 0.45, 0.6, 2.0)
		"ash_edge": return umat("ash_edge", "metal_alb.jpg", "metal_nrm.jpg", Color(0.34, 0.3, 0.28), 0.8, 0.4)
		"voidsteel": return umat("voidsteel", "", "", Color(0.055, 0.065, 0.12), 0.75, 0.1)
		"rift_edge": return umat("rift_edge", "", "", Color(0.3, 0.42, 0.66), 0.85, 0.08)
		"ebony": return umat("ebony", "wood_alb.jpg", "wood_nrm.jpg", Color(0.2, 0.14, 0.11), 0.05, 0.5)
		"ivory": return umat("ivory", "wood_alb.jpg", "wood_nrm.jpg", Color(0.92, 0.86, 0.72), 0.0, 0.45)
		"bark": return umat("bark", "wood_alb.jpg", "wood_nrm.jpg", Color(0.3, 0.22, 0.15), 0.0, 0.9, 2.0)
		"leaf": return umat("leaf", "cloth_alb.jpg", "", Color(0.22, 0.32, 0.1), 0.0, 0.8)
		"straw": return umat("straw", "cloth_alb.jpg", "", Color(0.75, 0.57, 0.26), 0.0, 0.85)
		"antler": return umat("antler", "leather_alb.jpg", "leather_nrm.jpg", Color(0.72, 0.62, 0.47), 0.0, 0.6, 2.0)
		"frost": return _glowmat("frost", Color(0.62, 0.86, 1.0), Color(0.12, 0.36, 0.75), 0.8, 0.2, 0.07)
		"frost_glow": return emat("frost_glow", Color(0.55, 0.85, 1.0), 1.8)
		"blood": return _glowmat("blood", Color(0.35, 0.01, 0.02), Color(0.5, 0.0, 0.02), 0.5, 0.2, 0.12)
		"ember_dim": return _glowmat("ember_dim", Color(0.5, 0.13, 0.03), Color(1.0, 0.3, 0.03), 0.9, 0.0, 0.4)
		"soul": return emat("soul", Color(0.45, 1.0, 0.72), 1.7)
		"moonglow": return emat("moonglow", Color(0.55, 0.68, 1.0), 1.6)
		"starlight": return emat("starlight", Color(0.72, 0.66, 1.0), 1.9)
		"sunglow": return emat("sunglow", Color(1.0, 0.74, 0.28), 1.8)
		"lanternglow": return emat("lanternglow", Color(1.0, 0.6, 0.2), 2.2)
		"storm": return emat("storm", Color(0.4, 0.75, 1.0), 2.4)
		"crystal_storm": return _glowmat("crystal_storm", Color(0.35, 0.6, 0.95), Color(0.15, 0.45, 1.0), 1.3, 0.3, 0.06)
		"rift": return emat("rift", Color(0.68, 0.84, 1.0), 3.2)
		"rift_dim": return emat("rift_dim", Color(0.3, 0.45, 0.9), 0.8)
		# Corvin (assets/models/corvin.glb)
		"cv_gold": return umat("cv_gold", "metal_alb.jpg", "metal_nrm.jpg", Color(0.86, 0.6, 0.27), 0.9, 0.38)
		"cv_gold_dark": return umat("cv_gold_dark", "metal_alb.jpg", "metal_nrm.jpg", Color(0.46, 0.31, 0.14), 0.85, 0.45)
		"cv_mask": return umat("cv_mask", "", "", Color(0.92, 0.7, 0.36), 0.85, 0.3)
		"cv_char": return umat("cv_char", "rock_alb.jpg", "rock_nrm.jpg", Color(0.12, 0.105, 0.1), 0.55, 0.5, 2.0)
		"cv_skin": return umat("cv_skin", "leather_alb.jpg", "leather_nrm.jpg", Color(0.11, 0.065, 0.05), 0.0, 0.75, 2.0)
		"cv_bone": return umat("cv_bone", "leather_alb.jpg", "leather_nrm.jpg", Color(0.55, 0.45, 0.34), 0.0, 0.65, 2.0)
		"cv_cloth": return umat("cv_cloth", "cloth_alb.jpg", "cloth_nrm.jpg", Color(0.1, 0.075, 0.068), 0.0, 0.95, 2.0)
		"cv_cloth_red": return umat("cv_cloth_red", "cloth_alb.jpg", "cloth_nrm.jpg", Color(0.2, 0.04, 0.025), 0.0, 0.95, 2.0)
		"cv_glow": return emat("cv_glow", Color(1.0, 0.4, 0.06), 2.6)
	return null

static func _glowmat(key: String, col: Color, glow: Color, energy: float, metal: float, rough: float) -> StandardMaterial3D:
	var m = umat(key, "", "", col, metal, rough)
	m.emission_enabled = true
	m.emission = glow
	m.emission_energy_multiplier = energy
	return m

# Variante eines Materials, die die eingebackene Verschattung (Scheitelfarben) nutzt.
static func _vc(m: Material) -> Material:
	if not (m is StandardMaterial3D) or m.vertex_color_use_as_albedo:
		return m
	var key = "vc_%d" % m.get_instance_id()
	if not mats.has(key):
		var d: StandardMaterial3D = m.duplicate()
		d.vertex_color_use_as_albedo = true
		mats[key] = d
	return mats[key]

static func skin_materials(mi: MeshInstance3D, override: = {}):
	var me = mi.mesh
	for i in me.get_surface_count():
		var m = me.surface_get_material(i)
		if m == null:
			continue
		var n: String = m.resource_name
		var r: Material = null
		if override.has(n):
			r = override[n] if override[n] is Material else named(override[n])
		else:
			r = named(n)
		if r:
			# x_-Materialien kommen aus world.glb: Ihre Eckfarben sind Wind-/Schneewerte der
			# Flora (0, Helligkeit, 0), keine Helligkeit für albedo. Nicht als Farbe multiplizieren.
			if not n.begins_with("x_") and me is ArrayMesh and me.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
				r = _vc(r)
			mi.set_surface_override_material(i, r)


static func _load_props():
	if not props.is_empty():
		return
	# weapons zuletzt: ersetzt die alten Waffen gleichen Namens
	for f in ["props", "props2", "props3", "world", "weapons", "boss_extra"]:
		var s = load("res://assets/models/%s.glb" % f).instantiate()
		for c in s.find_children("*", "MeshInstance3D", true, false):
			props["breaking_wheel" if String(c.name) == "breaking" else String(c.name)] = c.mesh
		s.free()
	# Strassenlaterne, tools/blender/laterne.py: ersetzt die duenne Laterne aus props.glb
	var lt = load("res://assets/models/laterne.glb").instantiate()
	for c in lt.find_children("*", "MeshInstance3D", true, false):
		props[String(c.name)] = c.mesh
	lt.free()
	# Aschenhund, tools/blender/hund.py: ersetzt die alten Hundeteile aus props.glb
	var hd = load("res://assets/models/hund.glb").instantiate()
	for c in hd.find_children("*", "MeshInstance3D", true, false):
		props[String(c.name)] = c.mesh
	hd.free()
	# Fackelhalter (Feuerschale) und Wandfackel, tools/blender/fackelhalter.py
	var fh = load("res://assets/models/fackelhalter.glb").instantiate()
	for c in fh.find_children("*", "MeshInstance3D", true, false):
		props[String(c.name)] = c.mesh
	fh.free()
	# Steintafeln mit Glutschrift, tools/blender/tafeln.py
	var tf = load("res://assets/models/tafeln.glb").instantiate()
	for c in tf.find_children("*", "MeshInstance3D", true, false):
		props[String(c.name)] = c.mesh
	tf.free()
	# Schalter (Hebel und Winde), tools/blender/schalter.py
	var sw = load("res://assets/models/schalter.glb").instantiate()
	for c in sw.find_children("*", "MeshInstance3D", true, false):
		props[String(c.name)] = c.mesh
	sw.free()
	# Grabsteine und Totenkopf, tools/blender/grabsteine.py
	var gs = load("res://assets/models/grabsteine.glb").instantiate()
	for c in gs.find_children("*", "MeshInstance3D", true, false):
		props[String(c.name)] = c.mesh
	gs.free()
	# Marktstaende aus Einzelteilen, tools/blender/staende.py
	var st = load("res://assets/models/staende.glb").instantiate()
	for c in st.find_children("*", "MeshInstance3D", true, false):
		props[String(c.name)] = c.mesh
	st.free()
	# Eigenes Glutmal mit gebackenen Texturen statt des alten aus props.glb
	var g = load("res://assets/models/glutmal/glutmal.gltf").instantiate()
	props["bonfire"] = g.find_children("*", "MeshInstance3D", true, false)[0].mesh
	g.free()

static func prop(n: String, override: = {}) -> MeshInstance3D:
	_load_props()
	var mi = MeshInstance3D.new()
	mi.mesh = props.get(n)
	if mi.mesh == null:
		push_warning("Requisite fehlt: " + n)
		mi.mesh = BoxMesh.new()
		return mi
	skin_materials(mi, override)
	mi.name = n
	return mi

static func model(path: String) -> Node3D:
	if not scenes.has(path):
		scenes[path] = load(path)
	return scenes[path].instantiate()

# Alle Fässer nutzen assets/fass/Fass_100.glb (stehend, 0,98 m hoch, Radius 0,32 m).
# Name -> Größe gegenüber dem Modell; Stapel und "keg" bestehen aus liegenden Fässern.
const FASS: = {"barrel_large": 1.65, "barrel_small": 1.0, "barrel_small_stack": 1.25, "keg": 1.65}
# Kistenstapel mit einem Fass darin: [Position, Größe]. Das alte Fass ist aus den GLBs entfernt.
const FASS_IN: = {"crates_stacked": [Vector3(-0.4, 1.27, -0.465), 0.88], "box_stacked": [Vector3(0.8, 0, 0.15), 1.75]}
static var fass_mesh: Mesh = null

static func _load_fass():
	if fass_mesh != null:
		return
	var src = model("res://assets/fass/Fass_100.glb")
	fass_mesh = (src if src is MeshInstance3D else src.find_children("*", "MeshInstance3D", true, false)[0]).mesh
	src.free()

static func _fass(n: String) -> Node3D:
	_load_fass()
	var root = Node3D.new()
	root.name = n
	var f: float = FASS[n]
	var bb = fass_mesh.get_aabb()
	var r = bb.size.x * 0.5 * f
	var spots = [Vector3.ZERO]
	var lying = n in ["keg", "barrel_small_stack"]
	if n == "keg":
		spots = [Vector3(0, r, 0)]
	elif n == "barrel_small_stack":
		spots = [Vector3(-r, r, 0), Vector3(r, r, 0), Vector3(0, r * (1.0 + sqrt(3.0)), 0)]
	for i in spots.size():
		var mi = MeshInstance3D.new()
		mi.mesh = fass_mesh
		var b = Basis.from_scale(Vector3.ONE * f)
		if lying:
			# Achse nach +z kippen, jedes Fass etwas anders gedreht
			b = Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, i * 2.1) * b
			spots[i].z -= bb.size.y * 0.5 * f
		mi.transform = Transform3D(b, spots[i])
		root.add_child(mi)
	return root

static func dungeon(n: String) -> Node3D:
	if FASS.has(n):
		return _fass(n)
	var m = model("res://assets/dungeon/%s.glb" % n)
	if FASS_IN.has(n):
		_load_fass()
		var mi = MeshInstance3D.new()
		mi.mesh = fass_mesh
		mi.position = FASS_IN[n][0]
		mi.scale = Vector3.ONE * FASS_IN[n][1]
		m.add_child(mi)
	return m

static func nature(n: String) -> Node3D:
	var s = model("res://assets/nature/%s.gltf" % n)
	return s


static func _load_armor():
	if not armor.is_empty():
		return
	for f in ["armory", "armory2", "corvin"]:
		var s = load("res://assets/models/%s.glb" % f).instantiate()
		for c in s.find_children("*", "MeshInstance3D", true, false):
			armor[String(c.name)] = {"mesh": c.mesh, "skin": c.skin}
		s.free()

# Spielerklassen (assets/models/<name>, tools/blender/<name>.py): Körper und Rüstung in einem Netz,
# dazu Umhang und Schöße als Stoff für ClothSim. Geladen wird eine Klasse erst, wenn sie gebraucht wird.
const MODELLE: = ["assassine", "ritter", "koloss", "hexer", "hollow"]
static var stoffnetze: = {}
static var stoffmat: = {}

# Eigenes Vollmodell vorhanden? Jedes Modell liegt unter assets/models/<name>/<name>.gltf
# und wird beim ersten Gebrauch geladen. Fehlt es noch, gilt die alte Rüstung.
static func ist_modell(n: String) -> bool:
	if n == "":
		return false
	return n in MODELLE or ResourceLoader.exists("res://assets/models/%s/%s.gltf" % [n, n])
static func _load_modell(n: String):
	if armor.has(n):
		return
	var s = load("res://assets/models/%s/%s.gltf" % [n, n]).instantiate()
	stoffnetze[n] = {}
	for c in s.find_children("*", "MeshInstance3D", true, false):
		if c.skin:
			armor[n] = {"mesh": c.mesh, "skin": c.skin}
		else:
			stoffnetze[n][String(c.name)] = c.mesh
	s.free()

static func stoffe(n: String) -> Dictionary:
	_load_modell(n)
	return stoffnetze[n]

static func stoffmaterial(n: String) -> ShaderMaterial:
	if not stoffmat.has(n):
		var m: = ShaderMaterial.new()
		m.shader = load("res://assets/shaders/stoff.gdshader")
		var ort: = "res://assets/models/%s/%s_" % [n, n]
		m.set_shader_parameter("farbe", load(ort + "farbe.png"))
		m.set_shader_parameter("orm", load(ort + "orm.jpg"))
		m.set_shader_parameter("normalen", load(ort + "normal.png"))
		stoffmat[n] = m
	return stoffmat[n]

static func armor_piece(n: String, sk: Skeleton3D, override: = {}) -> MeshInstance3D:
	if ist_modell(n):
		_load_modell(n)
	else:
		_load_armor()
	if not armor.has(n):
		push_warning("Ruestungsteil fehlt: " + n)
		return null
	var d = armor[n]
	var mi = MeshInstance3D.new()
	mi.name = n
	mi.set_meta("piece", n)  # der Knotenname ändert sich beim Umziehen
	mi.mesh = d.mesh
	var src: Skin = d.skin
	var sn = Skin.new()
	for i in src.get_bind_count():
		var bn = String(src.get_bind_name(i))
		var bi = sk.find_bone(bn) if bn != "" else src.get_bind_bone(i)
		if bn == "":
			bn = sk.get_bone_name(bi)
		sn.add_named_bind(bn, sk.get_bone_global_rest(sk.find_bone(bn)).affine_inverse())
	mi.skin = sn
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	if not ist_modell(n):
		skin_materials(mi, override)
	return mi

# Clips aus held.glb (tools/blender/animationen.py), die nicht als Schleife laufen
const HELD_EINMAL: = ["Held_Parade", "Held_Abwehr_A", "Held_Abwehr_B", "Held_Blocktreffer", "Held_Sprung", "Held_Landung"]

static func animations() -> AnimationLibrary:
	if anim_lib:
		return anim_lib
	anim_lib = AnimationLibrary.new()
	for p in ["res://assets/anim/UAL1.glb", "res://assets/anim/UAL2.glb", "res://assets/anim/held.glb"]:
		var s = load(p).instantiate()
		var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
		for n in ap.get_animation_list():
			if anim_lib.has_animation(n):
				continue
			var a: Animation = ap.get_animation(n)
			if n == "Sword_Idle" or (n.begins_with("Held_") and not HELD_EINMAL.any(func(e): return n.begins_with(e))):
				a.loop_mode = Animation.LOOP_LINEAR
			anim_lib.add_animation(n, a)
		s.free()
	return anim_lib
