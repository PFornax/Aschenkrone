class_name MatLib
# Materialien für Level-Editor und Spiel. Eine "spec" ist ein kleines Dictionary:
#   base: "" (vorhandenes Material behalten), ein Spielmaterial ("brick", "steel" ...)
#         oder "custom:<name>" (importiert, steht in maps/game.json)
#   tint, rough, metal, uv_scale [x,y], uv_rot (Grad), uv_off [x,y], triplanar,
#   normal_strength, height_scale, emission, emission_energy

const SHADER = "res://assets/shaders/editor_mat.gdshader"

const WORLD_MATS = ["cobble", "cobble_wet", "cobble_snow", "brick", "brick_dark", "brick_blue", "rock", "rock_dark", "rock_snow", "ground", "gravel", "wood", "snow", "ice", "stone", "stone_dark", "roof", "iron", "ash_floor", "ash_rock", "obsidian", "ash_dark"]
const NAMED_MATS = ["steel", "darksteel", "gold", "bronze", "rust", "leather", "leather_dark", "cloth", "cloth_red", "cloth_blue", "cloth_white", "black", "chain", "skin"]

static var _cache := {}


static func ids() -> Array:
	var out: Array = WORLD_MATS.duplicate()
	out.append_array(NAMED_MATS)
	for n in LevelContent.game_data().get("materials", {}):
		out.append("custom:" + String(n))
	return out


static func base_material(id: String) -> Material:
	if id in WORLD_MATS:
		return Lib.world(id)
	if id in NAMED_MATS:
		return Lib.named(id)
	return null


# Textur-Satz eines vorhandenen oder importierten Materials
static func sources(id: String, fallback: Material) -> Dictionary:
	if id.begins_with("custom:"):
		var d: Dictionary = LevelContent.game_data().get("materials", {}).get(id.substr(7), {})
		# Aufbauend auf einem Spielmaterial oder ganz aus eigenen Texturen
		var base_id := String(d.get("base", ""))
		var o := {"triplanar": true, "scale": Vector2.ONE} if base_id == "" or base_id.begins_with("custom:") else _from_material(base_material(base_id))
		if d.has("scale") or base_id == "":
			o["scale"] = Vector2(float(d.get("scale", 0.5)), float(d.get("scale", 0.5)))
		for k in ["albedo", "normal", "rough", "metal", "ao", "height"]:
			var t = LevelContent.load_texture(String(d.get(k, "")))
			if t != null:
				o[k] = t
		if o.has("metal"):
			o["metallic"] = 1.0
		if d.has("height"):
			o["height_scale"] = 0.04
		for k in ["roughness", "metallic", "normal_strength", "emission_energy"]:
			if d.has(k):
				o[k] = float(d[k])
		for k in ["tint", "emission"]:
			if d.has(k):
				o[k] = Color.from_string(String(d[k]), Color.WHITE)
		return o
	var m: Material = base_material(id) if id != "" else fallback
	return _from_material(m)


static func _from_material(m: Material) -> Dictionary:
	var o := {"triplanar": false, "scale": Vector2.ONE}
	if m is StandardMaterial3D:
		var s := m as StandardMaterial3D
		if s.albedo_texture:
			o.albedo = s.albedo_texture
		if s.normal_enabled and s.normal_texture:
			o.normal = s.normal_texture
			o.normal_strength = s.normal_scale
		if s.roughness_texture:
			o.rough = s.roughness_texture
			o.rough_channel = s.roughness_texture_channel
		if s.metallic_texture:
			o.metal = s.metallic_texture
		o.tint = s.albedo_color
		o.roughness = s.roughness
		o.metallic = s.metallic
		if s.emission_enabled:
			o.emission = s.emission
			o.emission_energy = s.emission_energy_multiplier
		o.scale = Vector2(s.uv1_scale.x, s.uv1_scale.y)
		o.triplanar = s.uv1_triplanar
	elif m is ShaderMaterial:
		var sm := m as ShaderMaterial
		var a = sm.get_shader_parameter("a_tex")
		if a is Texture2D:
			o.albedo = a
		var n = sm.get_shader_parameter("a_nrm")
		if n is Texture2D:
			o.normal = n
		var orh = sm.get_shader_parameter("a_orh")
		if orh is Texture2D:
			o.ao = orh
			o.ao_channel = 0
			o.rough = orh
			o.rough_channel = 1
			o.height = orh
			o.height_channel = 2
			o.height_scale = 0.03
			o.roughness = 1.0
		var tint = sm.get_shader_parameter("a_tint")
		if tint is Color:
			o.tint = tint
		var sc = sm.get_shader_parameter("a_scale")
		if sc != null:
			o.scale = Vector2(float(sc), float(sc))
		o.triplanar = true
	return o


static func build(spec: Dictionary, fallback: Material) -> Material:
	var key := JSON.stringify(spec) + str(fallback.get_instance_id() if fallback and String(spec.get("base", "")) == "" else 0)
	if _cache.has(key):
		return _cache[key]
	var src := sources(String(spec.get("base", "")), fallback)
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	var maps := {"albedo": "albedo_tex", "normal": "normal_tex", "rough": "rough_tex", "metal": "metal_tex", "ao": "ao_tex", "height": "height_tex"}
	for k in maps:
		if src.has(k):
			m.set_shader_parameter(maps[k], src[k])
	for k in ["rough_channel", "ao_channel", "height_channel"]:
		m.set_shader_parameter(k, int(src.get(k, 0)))
	var tint: Color = Color.from_string(String(spec.get("tint", "")), src.get("tint", Color.WHITE))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("roughness", float(spec.get("rough", src.get("roughness", 0.9))))
	m.set_shader_parameter("metallic", float(spec.get("metal", src.get("metallic", 0.0))))
	m.set_shader_parameter("normal_strength", float(spec.get("normal_strength", src.get("normal_strength", 1.0))))
	m.set_shader_parameter("height_scale", float(spec.get("height_scale", src.get("height_scale", 0.0))) if src.has("height") else 0.0)
	m.set_shader_parameter("emission", Color.from_string(String(spec.get("emission", "")), src.get("emission", Color.BLACK)))
	m.set_shader_parameter("emission_energy", float(spec.get("emission_energy", src.get("emission_energy", 0.0))))
	var sc: Vector2 = src.scale
	var mul: Array = spec.get("uv_scale", [1.0, 1.0])
	m.set_shader_parameter("uv_scale", sc * Vector2(float(mul[0]), float(mul[1])))
	var off: Array = spec.get("uv_off", [0.0, 0.0])
	m.set_shader_parameter("uv_offset", Vector2(float(off[0]), float(off[1])))
	m.set_shader_parameter("uv_rotation", deg_to_rad(float(spec.get("uv_rot", 0.0))))
	m.set_shader_parameter("triplanar", bool(spec.get("triplanar", src.get("triplanar", true))))
	_cache[key] = m
	return m


static func clear_cache() -> void:
	_cache.clear()


static func meshes_of(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	out.append_array(n.find_children("*", "MeshInstance3D", true, false))
	return out


# Auf alle Meshes eines Objekts legen; das ursprüngliche Material wird gemerkt
static func apply(n: Node, spec: Dictionary) -> void:
	for mi: MeshInstance3D in meshes_of(n):
		if not mi.has_meta("orig_mat"):
			mi.set_meta("orig_mat", mi.material_override)
		var orig = mi.get_meta("orig_mat")
		if spec.is_empty():
			mi.material_override = orig
			continue
		var src: Material = orig
		if src == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			src = mi.get_surface_override_material(0)
			if src == null:
				src = mi.mesh.surface_get_material(0)
		mi.material_override = build(spec, src)
