class_name Stage
extends Node3D
# Kulisse für Rückblenden und Zwischensequenzen, weit unterhalb der Spielwelt.
# Hat eine eigene Umgebung, die nur die Filmkamera sieht.

var env: Environment
var sun: MeshInstance3D

const KING: = ["helm_crown", "chest_king", "belt_king", "skirt_king", "pauldron_king", "arm_upper_dark", "vambrace_king", "couter_dark", "gauntlet_dark", "cuisse_dark", "knee_dark", "greave_dark", "boot_dark", "cape_red"]
const QUEEN: = ["hair_long", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe", "cape_white"]
const CHILD: = ["hair_long", "chest_robe", "skirt_long", "arm_upper_cloth"]
const NUN: = ["helm_veil", "chest_robe", "skirt_tatter", "arm_upper_cloth", "sleeve_robe", "glove_leather"]
const NURSE: = ["helm_hood", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe", "cape_dark"]
const PRINCE: = ["helm_knight", "chest_plate", "belt_king", "skirt_red", "pauldron_plate", "arm_upper_plate", "vambrace_plate", "couter_plate", "gauntlet_plate", "cuisse_plate", "knee_plate", "greave_plate", "boot_plate", "cape_red"]
const BELLMAN: = ["helm_horned", "chest_boss", "belt_dark", "skirt_king", "pauldron_boss", "arm_upper_dark", "vambrace_dark", "gauntlet_dark", "greave_dark", "boot_dark", "mantle_big"]
const FROST: = ["helm_frost", "hair_frost", "chest_plate", "belt_king", "skirt_white", "pauldron_frost", "arm_upper_plate", "vambrace_plate", "gauntlet_plate", "cuisse_plate", "greave_plate", "boot_plate", "mantle_white", "cape_white"]
const FOLK: = ["helm_hood", "chest_leather", "belt_leather", "skirt_cloth", "vambrace_leather", "boot_leather"]

const LOOKS: = {
	"gold": {"bg": Color(0.6, 0.34, 0.15), "amb": Color(0.62, 0.45, 0.32), "e": 0.55, "fog": 0.012, "vol": 0.012, "sat": 0.75},
	"room": {"bg": Color(0.012, 0.01, 0.014), "amb": Color(0.42, 0.36, 0.38), "e": 0.62, "fog": 0.014, "vol": 0.02, "sat": 0.68},
	"fire": {"bg": Color(0.34, 0.1, 0.03), "amb": Color(0.6, 0.32, 0.2), "e": 0.5, "fog": 0.018, "vol": 0.03, "sat": 0.75},
	"ash": {"bg": Color(0.065, 0.06, 0.058), "amb": Color(0.46, 0.43, 0.43), "e": 0.8, "fog": 0.022, "vol": 0.026, "sat": 0.4},
	"night": {"bg": Color(0.018, 0.03, 0.065), "amb": Color(0.34, 0.43, 0.62), "e": 0.72, "fog": 0.02, "vol": 0.03, "sat": 0.55},
	"void": {"bg": Color(0.0, 0.0, 0.0), "amb": Color(0.3, 0.3, 0.33), "e": 0.3, "fog": 0.03, "vol": 0.03, "sat": 0.4},
	"forest": {"bg": Color(0.13, 0.2, 0.2), "amb": Color(0.45, 0.6, 0.55), "e": 1.0, "fog": 0.018, "vol": 0.018, "sat": 0.6},
	"star": {"bg": Color(0.012, 0.008, 0.032), "amb": Color(0.4, 0.34, 0.58), "e": 0.55, "fog": 0.006, "vol": 0.008, "sat": 0.85},
	"dawn": {"bg": Color(0.6, 0.4, 0.27), "amb": Color(0.6, 0.5, 0.45), "e": 0.6, "fog": 0.012, "vol": 0.015, "sat": 0.85},
	"schatten": {"bg": Color(0.4, 0.44, 0.52), "amb": Color(0.6, 0.66, 0.8), "e": 1.0, "fog": 0.0075, "vol": 0.014, "sat": 0.5},
}

func _init(look: String, pos: Vector3):
	position = pos
	var l = LOOKS[look]
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = l.bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = l.amb
	env.ambient_light_energy = l.e
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.45
	env.fog_enabled = true
	env.fog_light_color = l.bg
	env.fog_density = l.fog
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_brightness = float(G.cfg.brightness)
	env.adjustment_saturation = l.sat
	env.volumetric_fog_density = l.vol
	env.volumetric_fog_albedo = Color(0.85, 0.83, 0.8)
	env.volumetric_fog_emission = l.bg
	env.volumetric_fog_emission_energy = 0.12
	env.volumetric_fog_length = 48.0
	Gfx.apply_env(env)
	env.sdfgi_enabled = false # Kulissen liegen weit unter der Welt

func p(x: float, y: float, z: float) -> Vector3:
	return position + Vector3(x, y, z)

# Einstellung in Bühnenkoordinaten
func sh(a: Vector3, b: Vector3, la: Vector3, lb: Vector3, time: float, o: = {}) -> Dictionary:
	var s = {"a": position + a, "b": position + b, "la": position + la, "lb": position + lb, "t": time, "stage": self}
	s.merge(o, true)
	if s.has("focus"):
		s.focus = position + s.focus
	return s

func ground(mat: String, sx: float = 60.0, sz: float = 60.0):
	block(Vector3(0, -0.5, 0), Vector3(sx, 1, sz), mat)

func block(c: Vector3, size: Vector3, mat: String) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Lib.world(mat)
	add_child(mi)
	mi.position = c
	return mi

func room(w: float, d: float, h: float, mat: = "brick_dark"):
	ground("wood", w, d)
	block(Vector3(-w / 2.0, h / 2.0, 0), Vector3(0.5, h, d), mat)
	block(Vector3(w / 2.0, h / 2.0, 0), Vector3(0.5, h, d), mat)
	block(Vector3(0, h / 2.0, -d / 2.0), Vector3(w, h, 0.5), mat)
	block(Vector3(0, h / 2.0, d / 2.0), Vector3(w, h, 0.5), mat)
	block(Vector3(0, h, 0), Vector3(w, 0.4, d), "wood")

# ---------------------------------------------------------------- Ausstattung

# Deterministischer Zufall 0..1, damit jede Kulisse immer gleich aussieht.
static func hsh(i: float, k: = 0.0) -> float:
	return fposmod(sin(i * 127.1 + k * 311.7) * 43758.5453, 1.0)

# Punkt an einer Innenwand: 0 hinten (-z), 1 vorn (+z), 2 links, 3 rechts. u = Lage entlang der Wand.
static func on_wall(w: float, d: float, side: int, u: float, off: float, y: = 0.0) -> Array:
	match side:
		0: return [Vector3(u, y, -d / 2.0 + 0.25 + off), 0.0]
		1: return [Vector3(u, y, d / 2.0 - 0.25 - off), PI]
		2: return [Vector3(-w / 2.0 + 0.25 + off, y, u), PI / 2.0]
	return [Vector3(w / 2.0 - 0.25 - off, y, u), -PI / 2.0]

func hang(w: float, d: float, side: int, u: float, off: float, n: String, y: = 0.0, s: = 1.0, over: = {}) -> MeshInstance3D:
	var a = on_wall(w, d, side, u, off, y)
	return prop(n, a[0], a[1], s, over)

# Zimmer mit Säulen, Gebälk, Fenstern, Wandschmuck, Möbeln und Lichtern.
# theme: "chamber" (bewohnt, warm), "hall" (Burg), "frost" (kalt, blau)
func interior(w: float, d: float, h: float, theme: = "chamber", mat: = "brick_dark"):
	room(w, d, h, mat)
	var frost: bool = theme == "frost"
	var glass = {"glass": Lib.emat("win_blue", Color(0.28, 0.42, 0.8), 0.9)} if frost else {"glass": Lib.emat("win_dusk", Color(0.9, 0.42, 0.16), 0.9)}
	var cloth = "tapestry_blue" if frost else "tapestry_red"
	var cs = h / 5.24
	var top = min(h - 0.45, 4.3)
	for side in 4:
		var length: float = w if side < 2 else d
		var n = int(max(2.0, round(length / 3.0)))
		var step = (length - 0.9) / n
		for i in n + 1:
			var u = -(length - 0.9) / 2.0 + i * step
			if side < 2 or (i > 0 and i < n):
				hang(w, d, side, u, 0.05, "column", 0.0, cs * 0.8)
		for i in n:
			var u = -(length - 0.9) / 2.0 + (i + 0.5) * step
			var k = (i + side * 2) % 5
			var front: bool = side == 1 and abs(u) < 2.6
			if side == 0 and abs(u) < 1.6:
				k = -1
			match k:
				0:
					hang(w, d, side, u, 0.1, "window_tall", 0.7, min(1.0, h / 5.6), glass)
					var a = on_wall(w, d, side, u, 0.8, 2.2)
					if side >= 2:
						lamp(a[0], Color(0.5, 0.65, 1.0) if frost else Color(1.0, 0.6, 0.32), 0.9, 4.5)
				1:
					hang(w, d, side, u, 0.14, cloth, top, min(1.0, h / 5.4))
					if not front:
						hang(w, d, side, u, 0.55, "clutter", 0.0, 0.8)
				2:
					if theme == "chamber" and not front:
						hang(w, d, side, u, 0.3, "bookshelf")
						hang(w, d, side, u + 1.1, 0.4, "candelabrum", 0.0, 0.8)
					else:
						hang(w, d, side, u, 0.14, cloth, top, min(1.0, h / 5.4))
				3:
					if front:
						hang(w, d, side, u, 0.14, cloth, top)
					elif theme == "chamber" and side == 2:
						hang(w, d, side, u, 0.42, "fireplace", 0.0, min(1.0, h / 5.0))
						var a = on_wall(w, d, side, u, 0.95, 0.7)
						lamp(a[0], Color(1.0, 0.45, 0.16), 1.8, 5.0, true)
						fire(on_wall(w, d, side, u, 0.55, 0.2)[0], 0.55)
					elif theme == "chamber":
						hang(w, d, side, u, 0.35, "cabinet")
					else:
						hang(w, d, side, u, 0.7, "statue_knight", 0.0, 0.62)
				4:
					hang(w, d, side, u, 0.14, "curtain", top, min(1.0, h / 5.6))
					if not front:
						hang(w, d, side, u, 0.55, "table_set", 0.0, 0.85)
				-1:
					if frost:
						hang(w, d, side, u, 0.14, cloth, top)
	# Deckenbalken, Sockel, Gesims
	var z = -d / 2.0 + 1.4
	while z < d / 2.0 - 1.0:
		block(Vector3(0, h - 0.34, z), Vector3(w, 0.3, 0.28), "wood")
		z += 2.4
	for x in [-1.0, 1.0]:
		block(Vector3(x * (w / 2.0 - 0.3), 0.2, 0), Vector3(0.12, 0.4, d - 0.6), "stone_dark")
		block(Vector3(0, 0.2, x * (d / 2.0 - 0.3)), Vector3(w - 0.6, 0.4, 0.12), "stone_dark")
		block(Vector3(x * (w / 2.0 - 0.32), h - 0.75, 0), Vector3(0.18, 0.16, d - 0.6), "stone")
		block(Vector3(0, h - 0.75, x * (d / 2.0 - 0.32)), Vector3(w - 0.6, 0.16, 0.18), "stone")
	for x in [-1.0, 1.0]:
		for q in [-1.0, 1.0]:
			var c = Vector3(x * (w / 2.0 - 1.0), 0, q * (d / 2.0 - 1.0))
			prop("candelabrum", c, hsh(x, q) * TAU, 0.9)
			lamp(c + Vector3(-x * 0.3, 1.9, -q * 0.3), Color(0.6, 0.72, 1.0) if frost else Color(1.0, 0.62, 0.3), 0.8, 4.5, true)
	if h >= 5.0:
		prop("chandelier" if theme != "chamber" else "candelabrum", Vector3(0, h - 1.7, -0.5) if theme != "chamber" else Vector3(-w / 2.0 + 1.2, 0, 0.5), 0.0, 0.7)
		if theme != "chamber":
			lamp(Vector3(0, h - 1.6, -0.5), Color(1.0, 0.7, 0.42), 1.0, 7.0)
	prop("rug", Vector3(0, 0.0, 0.2), PI / 2.0, min(w, d) / 6.5)
	motes(Color(0.8, 0.75, 0.65, 0.4), 60, Vector3(0, -0.02, 0), 0.006, Vector3(w * 0.4, h * 0.35, d * 0.4))

# Kleinkram auf dem Boden in einem Ring um die Mitte.
func scatter(names: Array, n: int, rmin: float, rmax: float, seed: = 1.0, s: = 1.0):
	for i in n:
		var a = (i + hsh(i, seed) * 0.8) * TAU / n
		var r = lerp(rmin, rmax, hsh(i, seed + 3.0))
		var nm: String = names[i % names.size()]
		var pos = Vector3(sin(a) * r, 0, cos(a) * r)
		var sc = s * (0.75 + hsh(i, seed + 7.0) * 0.5)
		Lib._load_props()
		if not Lib.props.has(nm):
			tree(nm, pos, hsh(i, 5.0) * TAU, sc)
		else:
			prop(nm, pos, hsh(i, seed + 9.0) * TAU, sc)

func tree(n: String, pos: Vector3, yaw: = 0.0, s: = 1.0) -> Node3D:
	var m = Lib.nature(n)
	add_child(m)
	m.position = pos
	m.rotation.y = yaw
	m.scale = Vector3.ONE * s
	return m

# Ferne Silhouetten rundum: Türme, Mauern, Felsen.
func skyline(names: Array, n: int, r: float, y: = 0.0, seed: = 2.0, s: = 1.0):
	for i in n:
		var a = (i + hsh(i, seed) * 0.6) * TAU / n
		var rr = r * (0.9 + hsh(i, seed + 1.0) * 0.45)
		var nm: String = names[i % names.size()]
		prop(nm, Vector3(sin(a) * rr, y - hsh(i, seed + 2.0) * 3.0, cos(a) * rr), a + PI + hsh(i, 4.0) - 0.5, s * (0.8 + hsh(i, seed + 5.0) * 0.6))

# Verfallener Ring aus Säulen, Mauerresten und Schutt.
func ruins(r: float, n: int, seed: = 3.0):
	for i in n:
		var a = (i + 0.5) * TAU / n
		var pos = Vector3(sin(a) * r, 0, cos(a) * r)
		match i % 4:
			0: prop("pillar_broken", pos, a + hsh(i, seed), 0.9 + hsh(i, seed) * 0.5)
			1:
				prop("arch", pos, a + PI, 0.8 + hsh(i, seed) * 0.3)
				prop("rubble_pile", pos * 0.9, a, 1.0)
			2:
				prop("pillar", pos, a, 0.8 + hsh(i, seed) * 0.4)
				prop("rubble", pos * 1.06, a, 1.0)
			3:
				var wall = block(pos + Vector3(0, 1.1, 0), Vector3(r * 0.34, 2.2 + hsh(i, seed) * 1.6, 0.7), "brick_dark")
				wall.rotation.y = a
				prop("buttress", pos * 1.04, a + PI, 0.45)

# Dächer und Türme tief unter einem Balkon.
func rooftops(y: float, n: = 70, seed: = 4.0):
	for i in n:
		var a = hsh(i, seed) * TAU
		var r = 16.0 + hsh(i, seed + 1.0) * 55.0
		var sz = Vector3(3.0 + hsh(i, 2.0) * 4.0, 4.0 + hsh(i, 3.0) * 7.0, 3.0 + hsh(i, 6.0) * 4.0)
		var typ: String = ["haus", "huette", "gut", "turm"][(i * 7 + i / 4) % 4]
		var t: Dictionary = World.BAUTEN[typ]
		var house = MeshInstance3D.new()
		house.mesh = World.bau(typ)
		add_child(house)
		var f = sz.x / (t.x.y - t.x.x) * {"haus": 1.0, "huette": 0.8, "gut": 1.15, "turm": 0.8}[typ]
		house.scale = Vector3.ONE * f
		house.position = Vector3(sin(a) * r, y, cos(a) * r)
		house.rotation.y = hsh(i, 8.0) * TAU
		if i % 3 == 0:
			var w = block(Vector3.ZERO, Vector3(0.5, 0.7, 0.1), "wood")
			w.material_override = Lib.emat("win_town", Color(1.0, 0.55, 0.2), 1.6)
			remove_child(w)
			house.add_child(w)
			w.position = {"haus": Vector3(-0.85, 3.9, 3.65), "huette": Vector3(1.0, 1.0, 2.25), "gut": Vector3(-2.3, 1.5, 4.85), "turm": Vector3(0.7, 4.0, 1.95)}[typ]

# Sternenhimmel als feste Punkte auf einer Kuppel.
func stars(n: = 500, r: = 120.0, col: = Color(0.9, 0.93, 1.0), size: = 0.28, lower: = 0.02):
	var q = QuadMesh.new()
	q.size = Vector2(size, size)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col * 2.0
	m.albedo_texture = _dot()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_fog = true
	q.material = m
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		var a = hsh(i, 11.0) * TAU
		var y = lerp(lower, 1.0, hsh(i, 12.0))
		var f = sqrt(max(0.0, 1.0 - y * y))
		var s = 0.4 + pow(hsh(i, 13.0), 3.0) * 1.8
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(sin(a) * f, y, cos(a) * f) * r))
	var mi = MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

static var dot_tex: GradientTexture2D

static func _dot() -> Texture2D:
	if dot_tex == null:
		var g = Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.8))
		dot_tex = GradientTexture2D.new()
		dot_tex.gradient = g
		dot_tex.fill = GradientTexture2D.FILL_RADIAL
		dot_tex.fill_from = Vector2(0.5, 0.5)
		dot_tex.fill_to = Vector2(1.0, 0.5)
	return dot_tex

# Wolkendecke unter den Füßen.
func cloud_sea(y: float, col: Color, n: = 260, r: = 90.0):
	var s = SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 16
	s.rings = 8
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.18
	s.material = m
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = s
	mm.instance_count = n
	for i in n:
		var a = hsh(i, 21.0) * TAU
		var d = 4.0 + sqrt(hsh(i, 22.0)) * r
		var sc = 3.0 + hsh(i, 23.0) * 7.0
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sc, sc * 0.32, sc)), Vector3(sin(a) * d, y - hsh(i, 24.0) * 2.0, cos(a) * d)))
	var mi = MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func banner(pos: Vector3, yaw: = 0.0, s: = 1.0, kind: = "banner_patternA_red"):
	var b = Lib.dungeon(kind)
	add_child(b)
	b.position = pos
	b.rotation.y = yaw
	b.scale = Vector3.ONE * s

func kit(n: String, pos: Vector3, yaw: = 0.0, s: = 1.0):
	banner(pos, yaw, s, n)

func prop(n: String, pos: Vector3, yaw: = 0.0, s: = 1.0, over: = {}) -> MeshInstance3D:
	var m = Lib.prop(n, over)
	add_child(m)
	m.position = pos
	m.rotation.y = yaw
	m.scale = Vector3.ONE * s
	return m

func lamp(pos: Vector3, col: Color, e: float, r: float, flick: = false) -> OmniLight3D:
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = e
	l.omni_range = r
	l.position = pos
	if flick:
		l.set_script(load("res://scripts/flicker.gd"))
	add_child(l)
	return l

func spot(pos: Vector3, target: Vector3, col: Color, e: float, ang: = 30.0, r: = 30.0) -> SpotLight3D:
	var l = SpotLight3D.new()
	l.light_color = col
	l.light_energy = e
	l.spot_angle = ang
	l.spot_range = r
	l.shadow_enabled = Gfx.v("g_shadows") > 0
	l.light_volumetric_fog_energy = 2.0
	add_child(l)
	l.transform = Transform3D(Basis.looking_at(target - pos, Vector3.UP if abs((target - pos).normalized().y) < 0.98 else Vector3.RIGHT), pos)
	return l

func sun_disc(pos: Vector3, r: float, col: Color, e: = 3.0) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var s = SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	mi.mesh = s
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r * e, col.g * e, col.b * e)
	m.disable_fog = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = pos
	return mi

func motes(col: Color, n: = 90, grav: = Vector3(0.1, -0.25, 0.05), size: = 0.02, ext: = Vector3(8, 4, 8), add: = true) -> CPUParticles3D:
	var q = Fx.particles(col, n, size, 7.0, add)
	q.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	q.emission_box_extents = ext
	q.gravity = grav
	q.spread = 180
	q.initial_velocity_max = 0.4
	q.preprocess = 6.0
	q.position.y = ext.y
	add_child(q)
	return q

func fig(pos: Vector3, yaw: float, outfit: Array, anim: String, o: = {}) -> Rig:
	var r = Rig.new(o.get("female", false))
	add_child(r)
	r.position = pos
	r.rotation.y = yaw
	r.scale = Vector3.ONE * o.get("scale", 1.0)
	r.outfit(outfit, o.get("over", {}), Lib.named(o.get("body", "cloth")))
	if o.has("weapon"):
		r.set_weapon(o.weapon, {}, o.get("wscale", 1.0))
	r.play(anim, 0.0, o.get("speed", 1.0))
	if o.has("from"):
		r.ap.seek(o["from"], true)
	return r

func king(pos: Vector3, yaw: float, anim: String, o: = {}) -> Rig:
	return fig(pos, yaw, KING, anim, {"body": "bronze", "scale": 1.12, "over": {"ember": "black"}}.merged(o, true))

func queen(pos: Vector3, yaw: float, anim: String, o: = {}) -> Rig:
	return fig(pos, yaw, QUEEN, anim, {"body": "skin", "female": true, "over": {"cloth": "cloth_white", "cloth_red": "cloth_blue", "fur_white": "fur"}}.merged(o, true))

func child(pos: Vector3, yaw: float, anim: String, o: = {}) -> Rig:
	return fig(pos, yaw, CHILD, anim, {"body": "skin", "female": true, "scale": 0.62, "over": {"cloth": "cloth_white", "cloth_red": "cloth_white", "fur_white": "fur"}}.merged(o, true))

func nun(pos: Vector3, yaw: float, anim: String, o: = {}) -> Rig:
	return fig(pos, yaw, NUN, anim, {"body": "bone", "female": true, "over": {"cloth_red": "black"}}.merged(o, true))

func nurse(pos: Vector3, yaw: float, anim: String, o: = {}) -> Rig:
	return fig(pos, yaw, NURSE, anim, {"body": "cloth", "female": true}.merged(o, true))

func prince(pos: Vector3, yaw: float, anim: String, o: = {}) -> Rig:
	return fig(pos, yaw, PRINCE, anim, {"body": "chain", "scale": 1.02}.merged(o, true))

func bellman(pos: Vector3, yaw: float, anim: String, o: = {}) -> Rig:
	return fig(pos, yaw, BELLMAN, anim, {"body": "chain", "scale": 1.25, "over": {"ember": "black"}}.merged(o, true))

func frost(pos: Vector3, yaw: float, anim: String, o: = {}) -> Rig:
	return fig(pos, yaw, FROST, anim, {"body": "cloth_blue", "female": true, "over": {"gold": "steel"}, "weapon": "w_frostblade"}.merged(o, true))

# Der Wächter am Tor trägt die Ausrüstung der Spielfigur.
func warden(pos: Vector3, yaw: float, anim: String, o: = {}) -> Rig:
	var a = G.S.get("armor", "ritter")
	return fig(pos, yaw, Rig.ARMOR_SETS.get(a, Rig.ARMOR_SETS.ritter), anim, {"body": "leather_dark"}.merged(o, true))

# Bett mit der schlafenden Liora und dem glühenden Atem über ihr.
func sleeper(pos: Vector3, ember: = true, s: = 1.0) -> Dictionary:
	var out = {}
	out.bed = prop("child_bed", pos, 0.0, s)
	var r = child(pos + Vector3(0, 0.6, 0.52) * s, 0.0, "Idle", {"scale": 0.6 * s, "speed": 0.4})
	r.rotation = Vector3(-PI / 2.0, 0, 0)
	out.rig = r
	if ember:
		out.ember = breath(pos + Vector3(0, 1.15, 0) * s)
	return out

func breath(pos: Vector3) -> Node3D:
	var n = Node3D.new()
	add_child(n)
	n.position = pos
	var mi = MeshInstance3D.new()
	var s = SphereMesh.new()
	s.radius = 0.035
	s.height = 0.07
	mi.mesh = s
	mi.material_override = Lib.emat("atem", Color(1.0, 0.45, 0.12), 6.0)
	n.add_child(mi)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.22)
	l.light_energy = 1.6
	l.omni_range = 4.5
	n.add_child(l)
	var q = Fx.particles(Color(1.0, 0.5, 0.15), 14, 0.03, 1.6, true, "spark.png")
	q.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	q.emission_sphere_radius = 0.05
	q.gravity = Vector3(0, 0.25, 0)
	n.add_child(q)
	if n.is_inside_tree():
		var tw = n.create_tween().set_loops()
		tw.tween_property(l, "light_energy", 0.7, 1.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(l, "light_energy", 1.7, 1.4).set_trans(Tween.TRANS_SINE)
	return n

func fire(pos: Vector3, s: float, col: = Color(1.0, 0.42, 0.08)) -> Node3D:
	return Fx.fire(self, pos, s, col, true)

# Bewegt eine Figur von ihrer Position aus.
func walk(r: Node3D, to: Vector3, time: float):
	Lib.follow(r)
	create_tween().tween_property(r, "position", to, time)
