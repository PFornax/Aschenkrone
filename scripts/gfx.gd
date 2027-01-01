class_name Gfx
extends Node
# Grafikeinstellungen (Voreinstellungen und Einzelwerte) und die lebendige Stimmung eines Gebiets:
# Wolkenhimmel, Licht aus Bodenreflexion, Fackelschatten, Bodennebel, Schwebeteilchen.

const NAMES: = {"niedrig": "Niedrig", "mittel": "Mittel", "hoch": "Hoch", "cinema": "Cinematisch", "eigen": "Benutzerdefiniert"}
const ORDER: = ["niedrig", "mittel", "hoch", "cinema"]

# Schlüssel in G.cfg -> [Name im Menü, Stufen]
const OPTIONS: = [
	["Bild", [
		["g_vsync", "VSync", ["Aus", "An"]],
		["g_scale", "Renderskalierung", ["67 %", "77 %", "100 %", "125 % (Supersampling)"]],
		["g_aa", "Kantenglättung", ["Aus", "FXAA", "MSAA 2× + FXAA", "4× (ohne SDFGI)"]],
		["g_dof", "Tiefenunschärfe", ["Aus", "Nur Szenen und Rast", "Auch im Spiel (Ferne)"]],
		["g_bloom", "Leuchten (Glow)", ["Aus", "An"]],
		["g_grade", "Farbstimmung je Gebiet", ["Aus", "An"]],
		["g_film", "Vignette und Filmkorn", ["Aus", "An"]],
	]],
	["Licht und Schatten", [
		["g_shadows", "Sonnenschatten", ["Aus", "Niedrig", "Hoch", "Sehr hoch, weich"]],
		["g_lshadows", "Schatten von Feuern", ["Aus", "Wenige (4)", "Viele (10)"]],
		["g_ao", "Ambient Occlusion", ["Aus", "Niedrig", "Hoch", "Sehr hoch"]],
		["g_bounce", "Indirektes Licht", ["Aus", "Bodenreflexion", "+ Nahbereich (SSIL)", "+ Global (SDFGI)"]],
		["g_reflect", "Spiegelungen (SSR)", ["Aus", "An"]],
	]],
	["Atmosphäre und Welt", [
		["g_fog", "Volumetrischer Nebel", ["Aus", "Niedrig", "Hoch", "Sehr hoch"]],
		["g_sky", "Himmel", ["Farbverlauf", "Wolken", "Feine Wolken"]],
		["g_plants", "Pflanzendichte  *", ["Niedrig", "Normal", "Dicht"]],
		["g_plantfx", "Lebendige Pflanzen", ["Aus", "An"]],
		["g_relief", "Heightmaps (Boden und Wände)", ["Aus", "Niedrig", "Hoch", "Sehr hoch"]],
		["g_wet", "Nasser Boden und Pfützen", ["Aus", "An"]],
		["g_motes", "Schwebeteilchen und Bodennebel", ["Aus", "An"]],
	]],
]

const SCALES: = [0.67, 0.77, 1.0, 1.25]
# Werte, die nicht zur Voreinstellung gehören (VSync bleibt beim Wechsel der Stufe, wie gewählt)
const EXTRA: = {"g_vsync": 1}

const PRESETS: = {
	"niedrig": {"g_scale": 1, "g_aa": 1, "g_dof": 0, "g_bloom": 1, "g_grade": 1, "g_film": 0, "g_shadows": 1, "g_lshadows": 0, "g_ao": 0, "g_bounce": 0, "g_reflect": 0, "g_fog": 0, "g_sky": 1, "g_plants": 0, "g_plantfx": 0, "g_relief": 0, "g_wet": 0, "g_motes": 0},
	"mittel": {"g_scale": 2, "g_aa": 2, "g_dof": 1, "g_bloom": 1, "g_grade": 1, "g_film": 1, "g_shadows": 2, "g_lshadows": 0, "g_ao": 1, "g_bounce": 1, "g_reflect": 0, "g_fog": 1, "g_sky": 1, "g_plants": 1, "g_plantfx": 1, "g_relief": 1, "g_wet": 1, "g_motes": 1},
	"hoch": {"g_scale": 2, "g_aa": 2, "g_dof": 1, "g_bloom": 1, "g_grade": 1, "g_film": 1, "g_shadows": 2, "g_lshadows": 1, "g_ao": 2, "g_bounce": 2, "g_reflect": 0, "g_fog": 2, "g_sky": 2, "g_plants": 1, "g_plantfx": 1, "g_relief": 2, "g_wet": 1, "g_motes": 1},
	"cinema": {"g_scale": 2, "g_aa": 2, "g_dof": 2, "g_bloom": 1, "g_grade": 1, "g_film": 1, "g_shadows": 3, "g_lshadows": 2, "g_ao": 3, "g_bounce": 3, "g_reflect": 1, "g_fog": 3, "g_sky": 2, "g_plants": 2, "g_plantfx": 1, "g_relief": 3, "g_wet": 1, "g_motes": 1},
}

static func v(key: String) -> int:
	return int(G.cfg.get(key, PRESETS.hoch.get(key, EXTRA.get(key, 0))))

static func set_preset(id: String):
	if not PRESETS.has(id):
		return
	G.cfg.preset = id
	for k in PRESETS[id]:
		G.cfg[k] = PRESETS[id][k]

static func step_option(key: String, n: int, d: int):
	G.cfg[key] = posmod(v(key) + d, n)
	G.cfg.preset = "eigen"
	for id in ORDER:
		if PRESETS[id].keys().all(func(k): return v(k) == PRESETS[id][k]):
			G.cfg.preset = id

# Heightmaps aus, oder an in der zuletzt gewählten Stufe
static func toggle_relief():
	var stufe: = v("g_relief")
	if stufe > 0:
		G.cfg["relief_stufe"] = stufe
	step_option("g_relief", 4, -stufe if stufe > 0 else clampi(int(G.cfg.get("relief_stufe", 2)), 1, 3))

# Alte Spielstände kennen nur "quality" 0..2
static func migrate(had_preset: bool):
	if not had_preset:
		set_preset(["niedrig", "mittel", "hoch"][clampi(int(G.cfg.get("quality", 2)), 0, 2)])
	for k in PRESETS.hoch:
		if not G.cfg.has(k):
			G.cfg[k] = PRESETS.get(G.cfg.preset, PRESETS.hoch)[k]
	# Blutmenge: Standard ist Mittel (1), auch fuer alte Spielstaende
	if not G.cfg.has("blood"):
		G.cfg["blood"] = 1

# ---------------------------------------------------------------- Renderer

static func apply_renderer(vp: Viewport):
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v("g_vsync") > 0 else DisplayServer.VSYNC_DISABLED)
	var aa: = v("g_aa")
	# MSAA 4× zusammen mit SDFGI ergab im Test schwarze Flächen, dann bleibt es bei 2×
	if aa == 3 and v("g_bounce") >= 3:
		aa = 2
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][aa]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if aa == 0 else Viewport.SCREEN_SPACE_AA_FXAA
	var sh: = v("g_shadows")
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048, 4096, 8192][sh], true)
	var soft: int = [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][sh]
	RenderingServer.directional_soft_shadow_filter_set_quality(soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	vp.positional_shadow_atlas_size = [1024, 2048, 4096][v("g_lshadows")]
	var ao: = v("g_ao")
	var q: int = [RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][ao]
	RenderingServer.environment_set_ssao_quality(q, ao < 3, 0.5, 2, 50.0, 300.0)
	var il: int = RenderingServer.ENV_SSIL_QUALITY_HIGH if v("g_bounce") >= 3 else RenderingServer.ENV_SSIL_QUALITY_MEDIUM
	RenderingServer.environment_set_ssil_quality(il, v("g_bounce") < 3, 0.5, 4, 50.0, 300.0)
	var fog: = v("g_fog")
	RenderingServer.environment_set_volumetric_fog_volume_size([64, 48, 64, 128][fog], [64, 48, 64, 96][fog])
	RenderingServer.environment_set_volumetric_fog_filter_active(fog >= 2)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_MEDIUM if v("g_scale") < 3 and v("g_ao") < 3 else RenderingServer.DOF_BLUR_QUALITY_HIGH, true)
	RenderingServer.global_shader_parameter_set("gfx_plantfx", float(v("g_plantfx")))
	RenderingServer.global_shader_parameter_set("gfx_wet", float(v("g_wet")))
	RenderingServer.global_shader_parameter_set("gfx_relief", [0.0, 10.0, 20.0, 36.0][v("g_relief")])

# Gilt für Gebiete und für die Kulissen der Zwischensequenzen
static func apply_env(env: Environment, themed: = false):
	var ao: = v("g_ao")
	env.ssao_enabled = ao > 0
	env.ssao_radius = [1.4, 1.2, 1.4, 1.8][ao]
	env.ssao_intensity = [2.0, 1.8, 2.2, 2.6][ao]
	env.ssao_light_affect = 0.15 if ao >= 2 else 0.0
	var bounce: = v("g_bounce")
	env.ssil_enabled = bounce >= 2
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.8
	env.sdfgi_enabled = bounce >= 3
	if env.sdfgi_enabled:
		env.sdfgi_cascades = 4
		env.sdfgi_min_cell_size = 0.2
		env.sdfgi_use_occlusion = true
		env.sdfgi_energy = 0.7
		env.sdfgi_bounce_feedback = 0.4
		env.sdfgi_read_sky_light = false
	env.ssr_enabled = v("g_reflect") > 0
	env.ssr_max_steps = 48
	env.ssr_fade_out = 2.0
	env.glow_enabled = v("g_bloom") > 0
	var fog: = v("g_fog") > 0
	# Mit zeitlicher Glättung bleibt eine defekte Nebelzelle (NaN) stehen und frisst sich als
	# schwarze Blöcke über das ganze Bild (Godot-Fehler 87136). Ohne sie heilt es im nächsten Bild.
	env.volumetric_fog_temporal_reprojection_enabled = false
	if not fog or not themed:
		env.volumetric_fog_enabled = fog

# ---------------------------------------------------------------- Stimmung je Gebiet

# Wolken: [Deckung, Licht, Schatten, Zug, Streckung, Sterne]; Nebel am Boden; Lichtschächte;
# Farbstimmung: [Tiefen, Lichter]
const AREAS: = {
	"friedhof": {"cloud": [0.52, Color(1.0, 0.58, 0.28), Color(0.16, 0.12, 0.24), 1.0, 2.2, 0.0], "mist": 0.022, "mist_col": Color(0.8, 0.62, 0.64), "shaft": 1.15, "grade": [Color(0.012, 0.006, 0.028), Color(0.985, 0.97, 0.93)], "motes": Color(1.0, 0.74, 0.46, 0.45)},
	"testland": {"cloud": [0.4, Color(1.0, 0.86, 0.6), Color(0.34, 0.36, 0.46), 0.7, 1.8, 0.0], "mist": 0.008, "mist_col": Color(0.78, 0.84, 0.66), "shaft": 1.2, "grade": [Color(0.006, 0.006, 0.016), Color(1.0, 0.99, 0.95)], "motes": Color(1.0, 0.9, 0.55, 0.35)},
	"hub": {"cloud": [0.46, Color(0.95, 0.55, 0.3), Color(0.14, 0.09, 0.14), 0.6, 1.8, 0.35], "mist": 0.025, "mist_col": Color(0.8, 0.62, 0.5), "shaft": 1.5, "grade": [Color(0.008, 0.004, 0.02), Color(1.0, 0.98, 0.945)], "motes": Color(1.0, 0.72, 0.34, 0.4)},
	"vorstadt": {"cloud": [0.8, Color(0.62, 0.6, 0.57), Color(0.12, 0.13, 0.155), 1.1, 1.6, 0.0], "mist": 0.055, "mist_col": Color(0.55, 0.58, 0.61), "shaft": 1.5, "grade": [Color(0.006, 0.01, 0.016), Color(0.985, 0.98, 0.96)], "motes": Color(0.66, 0.65, 0.62, 0.45)},
	"gruft": {"cloud": [0.0, Color.BLACK, Color.BLACK, 0.0, 1.0, 0.0], "mist": 0.09, "mist_col": Color(0.45, 0.7, 0.55), "shaft": 1.0, "grade": [Color(0.0, 0.012, 0.01), Color(0.94, 1.0, 0.965)], "motes": Color(0.6, 1.0, 0.72, 0.35)},
	"mond": {"cloud": [0.4, Color(0.55, 0.68, 0.95), Color(0.05, 0.08, 0.2), 0.5, 2.6, 1.0], "mist": 0.045, "mist_col": Color(0.62, 0.74, 1.0), "shaft": 1.4, "grade": [Color(0.004, 0.008, 0.028), Color(0.945, 0.975, 1.0)], "motes": Color(0.75, 0.85, 1.0, 0.35)},
	"sturm": {"cloud": [0.86, Color(0.27, 0.31, 0.43), Color(0.035, 0.045, 0.08), 3.2, 1.5, 0.0], "mist": 0.05, "mist_col": Color(0.58, 0.66, 0.84), "shaft": 1.2, "grade": [Color(0.004, 0.008, 0.022), Color(0.95, 0.975, 1.0)], "motes": Color(0.6, 0.68, 0.85, 0.3), "flash": 1.0},
	"felder": {"cloud": [0.56, Color(1.0, 0.42, 0.12), Color(0.2, 0.07, 0.08), 0.8, 3.2, 0.0], "mist": 0.03, "mist_col": Color(0.95, 0.55, 0.3), "shaft": 1.6, "grade": [Color(0.016, 0.004, 0.012), Color(1.0, 0.965, 0.92)], "motes": Color(1.0, 0.6, 0.25, 0.45)},
	"wald": {"cloud": [0.66, Color(0.24, 0.38, 0.29), Color(0.025, 0.055, 0.06), 0.5, 1.4, 0.2], "mist": 0.028, "mist_col": Color(0.42, 0.62, 0.5), "shaft": 1.45, "grade": [Color(0.0, 0.012, 0.012), Color(0.95, 1.0, 0.95)], "motes": Color(0.62, 1.0, 0.75, 0.4)},
	"gipfel": {"cloud": [0.44, Color(1.0, 0.74, 0.44), Color(0.32, 0.22, 0.38), 1.4, 2.4, 0.15], "mist": 0.02, "mist_col": Color(1.0, 0.8, 0.6), "shaft": 1.8, "grade": [Color(0.01, 0.006, 0.026), Color(1.0, 0.98, 0.94)], "motes": Color(1.0, 0.82, 0.45, 0.4)},
	"kluft": {"cloud": [0.8, Color(0.74, 0.79, 0.9), Color(0.24, 0.27, 0.38), 1.6, 1.8, 0.0], "mist": 0.06, "mist_col": Color(0.72, 0.78, 0.92), "shaft": 1.3, "grade": [Color(0.006, 0.01, 0.022), Color(0.96, 0.98, 1.0)], "motes": Color(0.8, 0.85, 0.95, 0.35)},
	"riss": {"cloud": [0.74, Color(0.21, 0.22, 0.46), Color(0.015, 0.012, 0.055), 2.2, 1.7, 0.8], "mist": 0.018, "mist_col": Color(0.4, 0.4, 0.72), "shaft": 1.2, "grade": [Color(0.01, 0.004, 0.03), Color(0.955, 0.96, 1.0)], "motes": Color(0.65, 0.7, 1.0, 0.45), "flash": 1.0},
}

# Während eines Bosskampfs zieht der Himmel mit: [Deckung, Licht, Schatten, Zug, Wetterleuchten]
const BOSS_SKY: = {
	"glocke": [0.82, Color(1.0, 0.45, 0.12), Color(0.14, 0.05, 0.03), 2.4, 0.0],
	"mutter": [0.75, Color(0.55, 0.9, 0.68), Color(0.04, 0.1, 0.09), 1.2, 0.0],
	"frost": [0.9, Color(0.62, 0.8, 1.0), Color(0.08, 0.12, 0.26), 3.5, 0.0],
	"prinz": [0.86, Color(1.0, 0.4, 0.08), Color(0.12, 0.03, 0.02), 3.0, 0.0],
	"koenig": [0.8, Color(1.0, 0.7, 0.28), Color(0.1, 0.05, 0.08), 1.8, 0.0],
	"klinge": [0.82, Color(0.95, 0.38, 0.28), Color(0.08, 0.05, 0.08), 2.6, 0.5],
	"geist": [0.86, Color(0.28, 0.36, 0.64), Color(0.012, 0.014, 0.05), 4.5, 1.6],
	"zwillinge": [0.6, Color(0.55, 0.6, 1.0), Color(0.04, 0.04, 0.14), 1.0, 0.0],
	"wendel": [0.7, Color(0.85, 0.6, 0.4), Color(0.1, 0.07, 0.08), 1.5, 0.0],
	"drache": [0.92, Color(0.55, 0.66, 0.95), Color(0.05, 0.05, 0.12), 3.6, 1.0],
}

# Verwandlungen der Arenen
const THEME_SKY: = {
	"cosmos": [0.0, Color.BLACK, Color.BLACK, 0.0, 0.0],
	"clouds": [0.62, Color(1.0, 0.83, 0.72), Color(0.42, 0.34, 0.46), 2.0, 0.0],
	"dream": [0.55, Color(0.75, 0.55, 1.0), Color(0.1, 0.04, 0.22), 0.6, 0.0],
	"blizzard": [0.95, Color(0.75, 0.84, 1.0), Color(0.18, 0.24, 0.4), 6.0, 0.0],
	"inferno": [0.86, Color(1.0, 0.38, 0.06), Color(0.1, 0.02, 0.01), 3.0, 0.0],
	"kluft": [0.86, Color(0.78, 0.8, 0.82), Color(0.16, 0.175, 0.195), 1.5, 1.0],
}

static func make_sky(o: Dictionary) -> Sky:
	var m: = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/himmel.gdshader")
	m.set_shader_parameter("sky_top_color", o.top)
	m.set_shader_parameter("sky_horizon_color", o.hor)
	m.set_shader_parameter("ground_horizon_color", o.hor)
	m.set_shader_parameter("ground_bottom_color", o.get("bottom", o.hor.darkened(0.5)))
	m.set_shader_parameter("noise_tex", Lib.tex("noise.jpg"))
	var sky: = Sky.new()
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	return sky

static func gradient(c: Array) -> GradientTexture1D:
	var g: = Gradient.new()
	var lo: Color = c[0]
	var hi: Color = c[1]
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([lo, Color(0.5, 0.5, 0.5).lerp(Color(hi.r, hi.g, hi.b) * 0.5, 0.45) + lo * 0.5, hi])
	var t: = GradientTexture1D.new()
	t.gradient = g
	t.width = 256
	return t

# ---------------------------------------------------------------- Der Knoten je Gebiet

var w: World
var a: Dictionary
var fill: DirectionalLight3D
var mist: FogVolume
var motes: CPUParticles3D
var lamps: Array = []
var pick_t: = 0.0
var sky_now: Array = [] # [Deckung, Licht, Schatten, Zug, Wetterleuchten]
var drift: = 0.0
var sky_t: = 0.0
var flash: = 0.0
var flash_t: = 4.0
var grade: GradientTexture1D
var floor_y: = 0.0

func _init(world: World):
	w = world
	a = AREAS.get(w.area, AREAS.hub).duplicate(true)
	var eo: Dictionary = w.edits.get("env", {})
	if eo.has("cloud_cover"):
		a.cloud[0] = float(eo.cloud_cover)
	if eo.has("cloud_light"):
		a.cloud[1] = Color.from_string(String(eo.cloud_light), a.cloud[1])
	if eo.has("cloud_shadow"):
		a.cloud[2] = Color.from_string(String(eo.cloud_shadow), a.cloud[2])
	if eo.has("cloud_speed"):
		a.cloud[3] = float(eo.cloud_speed)
	if eo.has("stars"):
		a.cloud[5] = float(eo.stars)
	if eo.has("mist"):
		a.mist = float(eo.mist)
	if eo.has("mist_col"):
		a.mist_col = Color.from_string(String(eo.mist_col), a.mist_col)
	if eo.has("flash"):
		a.flash = float(eo.flash)
	name = "gfx"

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	var c: Array = a.cloud
	sky_now = [c[0], c[1], c[2], c[3], a.get("flash", 0.0)]
	grade = gradient(a.grade)
	fill = DirectionalLight3D.new()
	fill.shadow_enabled = false
	fill.light_specular = 0.0
	fill.light_volumetric_fog_energy = 0.0
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	var s: = w.sun.rotation if w.sun else Vector3(-0.7, 2.6, 0)
	fill.rotation = Vector3(0.55, s.y + PI, 0)
	var mc: Color = a.mist_col
	fill.light_color = mc.lerp(Color.WHITE, 0.25)
	add_child(fill)
	mist = FogVolume.new()
	mist.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	mist.size = Vector3(70, 3.4, 70)
	var fm: = FogMaterial.new()
	fm.density = a.mist
	fm.albedo = mc
	fm.emission = mc * 0.012
	fm.height_falloff = 1.1
	fm.edge_fade = 0.6
	mist.material = fm
	add_child(mist)
	motes = Fx.particles(a.motes, 140, 0.016, 7.0, true, "soft.png")
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(14, 4, 14)
	motes.gravity = Vector3(0.12, 0.03, 0.08)
	motes.initial_velocity_min = 0.03
	motes.initial_velocity_max = 0.18
	motes.spread = 180
	motes.local_coords = false
	motes.preprocess = 7.0
	add_child(motes)
	for l in w.find_children("*", "OmniLight3D", true, false):
		if not _moving(l):
			lamps.append(l)
	refresh()

# Lichter an Figuren und Gegnern werfen keine Schatten
func _moving(n: Node) -> bool:
	while n != null and n != w:
		if n is Actor or n is Interactable:
			return true
		n = n.get_parent()
	return false

# Alles neu setzen, was von den Einstellungen abhängt
func refresh():
	if w.env == null:
		return
	apply_env(w.env, w.theme_node != null)
	w.env.adjustment_brightness = float(G.cfg.brightness)
	w.env.adjustment_color_correction = grade if v("g_grade") > 0 else null
	var sh: = v("g_shadows")
	if w.sun:
		w.sun.shadow_enabled = sh > 0
		w.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if sh < 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		w.sun.directional_shadow_blend_splits = sh >= 3
		w.sun.directional_shadow_max_distance = [70.0, 55.0, 70.0, 100.0][sh] * w.shadow_reach
		w.sun.light_angular_distance = 0.6 if sh >= 3 else 0.0
		w.sun.light_volumetric_fog_energy = a.shaft if v("g_fog") >= 1 else 1.0
	var m: ShaderMaterial = w.env.sky.sky_material
	m.set_shader_parameter("quality", v("g_sky"))
	pick_t = 0.0
	if G.main.cam_rig != null and is_instance_valid(G.main.cam_rig) and G.main.cam_rig.cam != null and G.main.cam_rig.rest_k <= 0.0:
		G.main.cam_rig.cam.attributes = G.main.cam_rig._far_attr()

func _boss() -> Boss:
	for b in get_tree().get_nodes_in_group("boss"):
		if b.active and not b.dead:
			return b
	return null

func _process(delta: float):
	if w.env == null or G.main == null:
		return
	var p = G.main.player
	var cam: = get_viewport().get_camera_3d()
	_sky(delta)
	fill.visible = v("g_bounce") >= 1 and w.sun != null and w.sun.visible
	if fill.visible:
		fill.light_energy = minf(w.sun.light_energy * 0.14, 0.3)
	var on: bool = v("g_motes") > 0 and w.theme_node == null and cam != null and not G.main.cine.running
	mist.visible = on and v("g_fog") > 0 and p != null
	motes.visible = on and w.weather == null
	if p != null:
		if p.is_on_floor():
			floor_y = p.global_position.y
		mist.global_position = Vector3(p.global_position.x, move_toward(mist.global_position.y, floor_y + 0.9, delta * 3.0), p.global_position.z)
		RenderingServer.global_shader_parameter_set("gfx_player", p.global_position)
	if motes.visible:
		motes.global_position = cam.global_position + Vector3(0, 0.5, 0)
	pick_t -= delta
	if pick_t <= 0.0:
		pick_t = 0.4
		_fire_shadows(cam)

# Nur die nächsten Feuer werfen Schatten
func _fire_shadows(cam: Camera3D):
	var n: int = [0, 4, 10][v("g_lshadows")]
	lamps = lamps.filter(func(l): return is_instance_valid(l))
	if cam == null:
		return
	var at: = cam.global_position
	if G.main.player != null and not G.main.cine.running:
		at = G.main.player.global_position
	var near: = lamps.filter(func(l): return l.is_visible_in_tree() and l.light_energy > 0.5 and l.global_position.distance_to(at) < 32.0)
	near.sort_custom(func(x, y): return x.global_position.distance_squared_to(at) < y.global_position.distance_squared_to(at))
	for l in lamps:
		var want: bool = near.find(l) >= 0 and near.find(l) < n
		if l.shadow_enabled != want:
			l.shadow_bias = 0.08
			l.shadow_blur = 1.5
			l.distance_fade_shadow = 30.0
			l.shadow_enabled = want

func _sky(delta: float):
	var c: Array = a.cloud
	var goal: Array = [c[0], c[1], c[2], c[3], a.get("flash", 0.0)]
	var theme: String = ""
	if w.theme_node != null:
		theme = w.theme_id
	var b: = _boss()
	if THEME_SKY.has(theme):
		goal = THEME_SKY[theme]
	elif b != null and BOSS_SKY.has(b.id):
		goal = BOSS_SKY[b.id].duplicate()
		goal[0] = minf(1.0, goal[0] + 0.05 * (b.phase - 1))
		goal[3] = goal[3] * (1.0 + 0.35 * (b.phase - 1))
	var k: = minf(1.0, delta * 0.8)
	sky_now[0] = lerpf(sky_now[0], goal[0], k)
	sky_now[1] = sky_now[1].lerp(goal[1], k)
	sky_now[2] = sky_now[2].lerp(goal[2], k)
	sky_now[3] = lerpf(sky_now[3], goal[3], k)
	sky_now[4] = goal[4]
	# Zug der Wolken selbst zählen, damit ein neues Tempo nicht springt
	drift += delta * sky_now[3] * 0.004
	flash = maxf(0.0, flash - delta * 3.5)
	flash_t -= delta
	if flash_t <= 0.0:
		flash_t = randf_range(3.0, 9.0) / maxf(sky_now[4], 0.2)
		if sky_now[4] > 0.05:
			flash = randf_range(0.5, 1.0)
	if v("g_sky") == 0:
		return
	# Nur 10-mal pro Sekunde an den Himmel geben: jede Änderung rechnet die Spiegelkarte neu
	sky_t -= delta
	if sky_t > 0.0 and flash <= 0.0:
		return
	sky_t = 0.1
	var m: ShaderMaterial = w.env.sky.sky_material
	m.set_shader_parameter("cover", sky_now[0])
	m.set_shader_parameter("cloud_light", sky_now[1])
	m.set_shader_parameter("cloud_dark", sky_now[2])
	m.set_shader_parameter("stretch", c[4])
	m.set_shader_parameter("stars", c[5] if theme == "" else 0.0)
	m.set_shader_parameter("drift", drift)
	m.set_shader_parameter("flash", flash)
