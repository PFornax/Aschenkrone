class_name Flora
# Materialien und Pflanzensätze je Biom. Die Netze stammen aus tools/blender/welt.py.

static var mats: = {}
static var noise: Texture2D = null

static func _noise() -> Texture2D:
	if noise == null:
		noise = Lib.tex("noise.jpg")
	return noise


# ---------------------------------------------------------------- Materialien

# Blattkarten: [Farbe unten, Farbe Spitze, Schnee, Wind, Durchleuchten]
const LEAVES: = {
	"x_bl_nadel_schnee": [Color(0.42, 0.55, 0.62), Color(0.58, 0.72, 0.8), 1.0, 0.05, 0.2],
	"x_bl_nadel_sturm": [Color(0.42, 0.54, 0.46), Color(0.62, 0.72, 0.6), 0.0, 0.2, 0.15],
	"x_bl_nadel_gold": [Color(0.75, 0.62, 0.3), Color(1.35, 1.05, 0.45), 0.8, 0.07, 0.35],
	"x_bl_laub": [Color(0.7, 0.75, 0.5), Color(1.0, 1.0, 0.65), 0.0, 0.08, 0.3],
	"x_bl_laub_frost": [Color(0.5, 0.64, 0.78), Color(0.82, 0.95, 1.15), 1.0, 0.05, 0.2],
	"x_bl_laub_wald": [Color(0.3, 0.55, 0.34), Color(0.66, 1.0, 0.5), 0.0, 0.08, 0.4],
	"x_bl_laub_hub": [Color(1.05, 0.66, 0.24), Color(1.5, 1.05, 0.4), 0.0, 0.1, 0.4],
	"x_bl_laub_hub2": [Color(0.55, 0.72, 0.42), Color(0.95, 1.05, 0.55), 0.0, 0.07, 0.3],
	"x_bl_farn": [Color(0.35, 0.62, 0.3), Color(0.8, 1.15, 0.5), 0.0, 0.07, 0.4],
	"x_bl_farn_bleich": [Color(0.62, 0.8, 0.72), Color(1.1, 1.3, 1.15), 0.0, 0.03, 0.3],
	"x_bl_moos": [Color(0.55, 0.8, 0.45), Color(0.8, 1.0, 0.6), 0.0, 0.12, 0.45],
	"x_bl_gras_asche": [Color(0.42, 0.37, 0.33), Color(0.68, 0.6, 0.52), 0.0, 0.08, 0.2],
	"x_bl_gras_frost": [Color(0.55, 0.68, 0.82), Color(1.0, 1.12, 1.3), 1.0, 0.05, 0.25],
	"x_bl_gras_gold": [Color(0.8, 0.6, 0.28), Color(1.5, 1.15, 0.5), 0.25, 0.12, 0.35],
	"x_bl_gras_sturm": [Color(0.45, 0.54, 0.36), Color(0.82, 0.84, 0.56), 0.0, 0.26, 0.25],
	"x_bl_gras_wald": [Color(0.3, 0.55, 0.28), Color(0.7, 1.05, 0.46), 0.0, 0.07, 0.4],
	"x_bl_gras_hub": [Color(0.55, 0.62, 0.32), Color(0.95, 0.95, 0.5), 0.0, 0.08, 0.3],
	"x_bl_gras_duerr": [Color(0.5, 0.33, 0.18), Color(0.95, 0.68, 0.34), 0.0, 0.1, 0.3],
	"x_bl_stroh": [Color(0.8, 0.54, 0.24), Color(1.2, 0.86, 0.4), 0.0, 0.05, 0.25],
	"x_bl_weizen": [Color(0.46, 0.28, 0.12), Color(0.9, 0.62, 0.27), 0.0, 0.17, 0.2],
	"x_bl_weizen_brand": [Color(0.14, 0.09, 0.07), Color(0.62, 0.34, 0.16), 0.0, 0.13, 0.2],
	"x_bl_dorn_asche": [Color(0.42, 0.36, 0.34), Color(0.7, 0.62, 0.56), 0.0, 0.04, 0.0],
	"x_bl_dorn_duerr": [Color(0.3, 0.19, 0.13), Color(0.85, 0.5, 0.26), 0.0, 0.05, 0.0],
	"x_bl_dorn_bleich": [Color(0.55, 0.68, 0.6), Color(1.0, 1.2, 1.05), 0.0, 0.02, 0.0],
	"x_bl_kraut_asche": [Color(0.4, 0.36, 0.34), Color(0.66, 0.58, 0.55), 0.0, 0.07, 0.1],
	"x_bl_kraut_gold": [Color(0.8, 0.66, 0.3), Color(1.6, 1.15, 0.4), 0.0, 0.08, 0.3],
	"x_bl_kraut_bleich": [Color(0.6, 0.78, 0.72), Color(1.2, 1.3, 1.2), 0.0, 0.02, 0.2],
	"x_bl_kraut_weiss": [Color(0.55, 0.72, 0.42), Color(1.3, 1.25, 1.1), 0.0, 0.07, 0.3],
	"x_bl_kraut_rot": [Color(0.55, 0.68, 0.4), Color(1.5, 0.55, 0.36), 0.0, 0.07, 0.3],
	"x_bl_schilf": [Color(0.42, 0.5, 0.28), Color(0.9, 0.86, 0.45), 0.0, 0.11, 0.35],
	"x_bl_schilf_tot": [Color(0.38, 0.27, 0.17), Color(0.78, 0.58, 0.34), 0.0, 0.09, 0.3],
}

# Feste Körper mit Belag: [Albedo, Normalen, Farbe, Rauheit, Belagfarbe, Belagmenge, Schwelle]
const BARKS: = {
	"x_rinde": ["wood", Color(0.36, 0.28, 0.22), 0.95, Color.WHITE, 0.0, 0.5],
	"x_rinde_moos": ["wood", Color(0.34, 0.27, 0.21), 0.95, Color(0.16, 0.26, 0.08), 0.95, 0.3],
	"x_rinde_schnee": ["wood", Color(0.27, 0.25, 0.27), 0.9, Color(0.78, 0.84, 0.95), 1.0, 0.45],
	"x_asche": ["wood", Color(0.42, 0.38, 0.36), 0.95, Color(0.55, 0.52, 0.49), 0.8, 0.52],
	"x_kohle": ["wood", Color(0.13, 0.1, 0.09), 0.72, Color(0.3, 0.25, 0.23), 0.5, 0.58],
	"x_wurzel": ["wood", Color(0.3, 0.24, 0.19), 0.85, Color(0.2, 0.3, 0.16), 0.55, 0.5],
	"x_holz": ["wood", Color(0.56, 0.44, 0.34), 0.85, Color(0.2, 0.16, 0.14), 0.35, 0.6],
	"x_holz_dunkel": ["wood", Color(0.3, 0.22, 0.17), 0.85, Color(0.16, 0.13, 0.12), 0.35, 0.6],
	"x_pilzholz": ["wood", Color(0.75, 0.52, 0.3), 0.7, Color(0.9, 0.75, 0.5), 0.4, 0.6],
	"x_stroh": ["ground", Color(1.0, 0.64, 0.28), 0.95, Color(0.3, 0.2, 0.1), 0.4, 0.62],
	"x_fels": ["rock", Color(0.46, 0.43, 0.4), 0.95, Color(0.3, 0.27, 0.23), 0.5, 0.55],
	"x_fels_moos": ["rock", Color(0.42, 0.44, 0.4), 0.95, Color(0.17, 0.28, 0.09), 1.0, 0.28],
	"x_stein": ["rock", Color(0.6, 0.55, 0.5), 0.9, Color(0.24, 0.2, 0.18), 0.4, 0.55],
	"x_mauer": ["brick", Color(0.62, 0.52, 0.45), 0.92, Color(0.2, 0.17, 0.15), 0.45, 0.55],
	"x_putz": ["brick", Color(0.92, 0.8, 0.64), 0.96, Color(0.25, 0.2, 0.17), 0.4, 0.55],
	"x_mauer_innen": ["brick", Color(0.42, 0.34, 0.29), 0.95, Color.WHITE, 0.0, 0.5],
	"x_dach": ["brick", Color(0.5, 0.2, 0.12), 0.8, Color(0.12, 0.09, 0.08), 0.6, 0.55],
	"x_schindel": ["wood", Color(0.5, 0.26, 0.17), 0.85, Color(0.1, 0.08, 0.07), 0.65, 0.55],
	"x_risstein": ["rock", Color(0.36, 0.38, 0.48), 0.8, Color(0.16, 0.17, 0.24), 0.6, 0.5],
	"x_risspflaster": ["cobble", Color(0.5, 0.52, 0.62), 0.7, Color(0.2, 0.22, 0.3), 0.5, 0.55],
}

# Leuchtendes
const GLOWS: = {
	"x_glut_eis": [Color(0.55, 0.82, 1.0), 1.5],
	"x_glut_pilz": [Color(0.12, 0.75, 0.58), 0.75],
	"x_glut_pilz2": [Color(0.3, 0.5, 0.95), 0.75],
	"x_glut_gruft": [Color(0.28, 0.66, 0.36), 0.7],
	"x_glut_blitz": [Color(0.62, 0.8, 1.0), 2.4],
}


static func mat(n: String) -> Material:
	if mats.has(n):
		return mats[n]
	var m: Material
	if LEAVES.has(n):
		var d = LEAVES[n]
		var s = ShaderMaterial.new()
		s.shader = load("res://assets/shaders/flora.gdshader")
		s.set_shader_parameter("atlas", Lib.tex("flora.png"))
		s.set_shader_parameter("tint", d[0])
		s.set_shader_parameter("tip", d[1])
		s.set_shader_parameter("snow_amt", d[2])
		s.set_shader_parameter("wind", d[3])
		s.set_shader_parameter("through", d[4])
		m = s
	elif BARKS.has(n):
		var d = BARKS[n]
		var s = ShaderMaterial.new()
		s.shader = load("res://assets/shaders/rinde.gdshader")
		s.set_shader_parameter("albedo_tex", Lib.tex(d[0] + "_alb.jpg"))
		s.set_shader_parameter("normal_tex", Lib.tex(d[0] + "_nrm.jpg"))
		s.set_shader_parameter("noise_tex", _noise())
		s.set_shader_parameter("tint", d[1])
		s.set_shader_parameter("roughness", d[2])
		s.set_shader_parameter("top_col", d[3])
		s.set_shader_parameter("top_amt", d[4])
		s.set_shader_parameter("top_level", d[5])
		m = s
	elif GLOWS.has(n):
		var d = GLOWS[n]
		m = Lib.emat("f_" + n, d[0], d[1])
	else:
		var s = StandardMaterial3D.new()
		s.roughness = 0.9
		match n:
			"x_segel", "x_stoff_dunkel", "x_sack":
				s.albedo_texture = Lib.tex("cloth_alb.jpg")
				s.normal_enabled = true
				s.normal_texture = Lib.tex("cloth_nrm.jpg")
				s.albedo_color = {"x_segel": Color(0.92, 0.76, 0.58), "x_stoff_dunkel": Color(0.26, 0.19, 0.16), "x_sack": Color(0.66, 0.5, 0.33)}[n]
				s.uv1_scale = Vector3.ONE * 1.6
				s.cull_mode = BaseMaterial3D.CULL_DISABLED
				if n == "x_segel":
					s.backlight_enabled = true
					s.backlight = Color(0.5, 0.22, 0.1)
			"x_schnee":
				return Lib.world("snow")
			"x_eisen":
				return Lib.named("darksteel")
			"x_dunkel":
				s.albedo_color = Color(0.015, 0.012, 0.012)
				s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			"x_kolben":
				s.albedo_color = Color(0.2, 0.11, 0.07)
			"x_pilzstiel":
				s.albedo_color = Color(0.66, 0.72, 0.62)
				s.emission_enabled = true
				s.emission = Color(0.1, 0.22, 0.18)
			"x_pilzbleich":
				s.albedo_color = Color(0.72, 0.66, 0.6)
			"x_frost":
				s.albedo_color = Color(0.5, 0.66, 0.82)
				s.roughness = 0.3
			_:
				push_warning("Unbekanntes Flora-Material: " + n)
		m = s
	mats[n] = m
	return m


# ---------------------------------------------------------------- Boden je Biom

# [Grundtextur, Grundfarbe, Zweitfarbton, Schicht-Textur, Schichtfarbe, Deckung, Rauheit]
const GROUNDS: = {
	"felder_erde": ["ground", Color(0.66, 0.46, 0.3), Color(0.5, 0.33, 0.21), "gravel", Color(0.19, 0.15, 0.14), 0.42, 0.95],
	"felder_weg": ["gravel", Color(0.66, 0.5, 0.38), Color(0.54, 0.4, 0.3), "ground", Color(0.4, 0.28, 0.19), 0.3, 0.95],
	"felder_bett": ["gravel", Color(0.3, 0.22, 0.17), Color(0.42, 0.32, 0.24), "ground", Color(0.16, 0.12, 0.1), 0.45, 0.8],
	"vorstadt_erde": ["ground", Color(0.45, 0.38, 0.33), Color(0.36, 0.31, 0.28), "gravel", Color(0.5, 0.46, 0.43), 0.35, 0.95],
	"vorstadt_pflaster": ["cobble", Color(0.78, 0.72, 0.66), Color(0.64, 0.6, 0.57), "gravel", Color(0.52, 0.47, 0.43), 0.3, 0.9],
	"friedhof_erde": ["ground", Color(0.32, 0.36, 0.24), Color(0.24, 0.28, 0.19), "gravel", Color(0.4, 0.42, 0.36), 0.4, 0.95],
	"friedhof_weg": ["gravel", Color(0.64, 0.61, 0.54), Color(0.49, 0.47, 0.42), "ground", Color(0.28, 0.3, 0.23), 0.36, 0.92],
	"friedhof_pflaster": ["cobble", Color(0.54, 0.59, 0.62), Color(0.4, 0.45, 0.48), "ground", Color(0.18, 0.26, 0.14), 0.42, 0.9],
	"mond_schnee": ["snow", Color(0.74, 0.8, 0.95), Color(0.6, 0.69, 0.9), "snow", Color(0.88, 0.93, 1.05), 0.45, 0.55],
	"mond_pflaster": ["cobble", Color(0.62, 0.7, 0.92), Color(0.5, 0.58, 0.8), "snow", Color(0.78, 0.85, 1.0), 0.4, 0.6],
	"sturm_pflaster": ["cobble", Color(0.44, 0.47, 0.54), Color(0.34, 0.38, 0.44), "ground", Color(0.14, 0.19, 0.12), 0.24, 0.3],
	"sturm_fels": ["rock", Color(0.46, 0.48, 0.52), Color(0.36, 0.4, 0.42), "ground", Color(0.2, 0.27, 0.14), 0.42, 0.5],
	"wald_erde": ["ground", Color(0.38, 0.33, 0.22), Color(0.3, 0.3, 0.17), "ground", Color(0.17, 0.3, 0.11), 0.55, 0.92],
	"wald_weg": ["gravel", Color(0.42, 0.37, 0.28), Color(0.34, 0.32, 0.24), "ground", Color(0.17, 0.28, 0.1), 0.4, 0.92],
	"gipfel_pflaster": ["cobble", Color(0.9, 0.76, 0.6), Color(0.72, 0.62, 0.52), "snow", Color(0.93, 0.85, 0.84), 0.36, 0.75],
	"gruft_pflaster": ["cobble", Color(0.66, 0.68, 0.64), Color(0.52, 0.56, 0.52), "ground", Color(0.14, 0.24, 0.13), 0.32, 0.55],
	"hub_pflaster": ["cobble", Color(0.84, 0.77, 0.68), Color(0.7, 0.66, 0.6), "ground", Color(0.3, 0.34, 0.17), 0.24, 0.9],
	"hub_gravel": ["gravel", Color(0.62, 0.5, 0.4), Color(0.5, 0.4, 0.33), "ground", Color(0.36, 0.28, 0.22), 0.35, 0.95],
	"testland_erde": ["ground", Color(0.46, 0.4, 0.28), Color(0.34, 0.34, 0.22), "gravel", Color(0.42, 0.44, 0.34), 0.4, 0.95],
}

# Welche Standardböden ein Gebiet durch seine eigenen ersetzt
const AREA_GROUND: = {
	"felder": {"ground": "felder_erde", "gravel": "felder_weg"},
	"vorstadt": {"ground": "vorstadt_erde", "cobble": "vorstadt_pflaster"},
	"friedhof": {"ground": "friedhof_erde", "gravel": "friedhof_weg", "cobble": "friedhof_pflaster"},
	"mond": {"snow": "mond_schnee", "cobble_snow": "mond_pflaster"},
	"sturm": {"cobble_wet": "sturm_pflaster", "rock": "sturm_fels"},
	"wald": {"ground": "wald_erde", "gravel": "wald_weg"},
	"gipfel": {"cobble_snow": "gipfel_pflaster"},
	"gruft": {"cobble": "gruft_pflaster"},
	"hub": {"cobble": "hub_pflaster", "gravel": "hub_gravel"},
	"testland": {"ground": "testland_erde"},
}


static func ground(n: String) -> Material:
	if not GROUNDS.has(n):
		return null
	if not mats.has(n):
		var d = GROUNDS[n]
		var s = ShaderMaterial.new()
		# Stein und Erde haben Höhenkarten (Relief), Schnee und Fels nicht
		var mit_hoehe: bool = d[0] in ["cobble", "ground", "gravel"]
		s.shader = load("res://assets/shaders/%s.gdshader" % ("pflaster" if mit_hoehe else "boden"))
		var sc: float = {"ground": 0.2, "gravel": 0.25, "cobble": 0.2, "snow": 0.14, "rock": 0.16}[d[0]]
		s.set_shader_parameter("a_tex", Lib.tex(d[0] + "_alb.jpg"))
		s.set_shader_parameter("a_nrm", Lib.tex(d[0] + "_nrm.jpg"))
		if mit_hoehe:
			s.set_shader_parameter("a_orh", Lib.tex(d[0] + "_orh.png"))
			s.set_shader_parameter("depth", {"cobble": 0.07, "ground": 0.035, "gravel": 0.045}[d[0]])
		s.set_shader_parameter("a_scale", sc)
		s.set_shader_parameter("a_tint", d[1])
		s.set_shader_parameter("c_tint", d[2])
		s.set_shader_parameter("b_tex", Lib.tex(d[3] + "_alb.jpg"))
		s.set_shader_parameter("b_tint", d[4])
		s.set_shader_parameter("cover", d[5])
		s.set_shader_parameter("roughness", d[6])
		s.set_shader_parameter("noise_tex", _noise())
		s.set_shader_parameter("wet", {"sturm_pflaster": 1.0, "sturm_fels": 0.7, "gruft_pflaster": 0.75, "wald_weg": 0.35, "vorstadt_pflaster": 0.3}.get(n, 0.0))
		s.set_shader_parameter("nstr", {"rock": 1.2, "cobble": 1.0}.get(d[0], 0.8))
		mats[n] = s
	return mats[n]


# ---------------------------------------------------------------- Ersatz für die alten Naturmodelle

# Gebiet -> Vorsilbe des alten Namens -> [Varianten, Größenfaktor]
const REPLACE: = {
	"vorstadt": {"DeadTree": [["v_stadt_baum1", "v_stadt_baum2", "v_stadt_baum3"], 1.25], "Grass": [["v_stadt_gras1", "v_stadt_gras2", "v_stadt_kraut1", "v_stadt_dorn3"], 1.2], "Fern": [["v_stadt_dorn1"], 0.9], "Plant": [["v_stadt_kraut2"], 1.2]},
	"mond": {"Pine": [["v_mond_tanne1", "v_mond_tanne2", "v_mond_tanne3", "v_mond_tanne4"], 1.1], "Bush_Common": [["v_mond_busch1", "v_mond_busch3"], 1.0], "Bush_Long": [["v_mond_busch2"], 1.0], "DeadTree": [["v_mond_kahl1"], 1.3], "TwistedTree": [["v_mond_weide1"], 1.5], "Fern": [["v_mond_eisblume1", "v_mond_eisblume2", "v_mond_eisblume3"], 1.2], "Grass": [["v_mond_gras1", "v_mond_gras2"], 1.1], "Plant": [["v_mond_eisblume3"], 1.0]},
	"felder": {"DeadTree": [["v_feld_baum1", "v_feld_baum2", "v_feld_baum3", "v_feld_baum4"], 1.3], "Grass": [["v_feld_gras1", "v_feld_gras2", "v_feld_stoppel1", "v_feld_stoppel2"], 1.2], "Fern": [["v_feld_busch1", "v_feld_busch3"], 0.8], "Plant": [["v_feld_stoppel1"], 1.1]},
	"sturm": {"Pine": [["v_sturm_kiefer1", "v_sturm_kiefer2", "v_sturm_kiefer3"], 1.15], "Grass": [["v_sturm_gras1", "v_sturm_gras2", "v_sturm_gras3"], 1.2]},
	"wald": {"Pine": [["v_wald_baum1", "v_wald_baum2"], 1.1], "TwistedTree": [["v_wald_baum1"], 1.6], "DeadTree": [["v_wald_baum2"], 1.3], "Fern": [["v_wald_farn1", "v_wald_farn2", "v_wald_farn3"], 1.0], "Bush": [["v_wald_busch1", "v_wald_busch2"], 1.0], "Grass": [["v_wald_gras1", "v_wald_gras2"], 1.3], "Plant": [["v_wald_farn2", "v_wald_gras1", "v_wald_pilz2"], 1.0]},
	"gipfel": {"Pine": [["v_gipfel_zirbe1", "v_gipfel_zirbe2"], 1.1], "Grass": [["v_gipfel_gras1", "v_gipfel_gras2", "v_gipfel_gras3"], 1.1]},
	"hub": {"DeadTree": [["v_hub_baum2"], 1.6], "TwistedTree": [["v_hub_baum1"], 1.5], "Pine": [["v_hub_baum1", "v_hub_baum2"], 1.2], "Grass": [["v_hub_gras1", "v_hub_gras1", "v_hub_blume1", "v_hub_blume3"], 1.2], "Fern": [["v_hub_busch2"], 1.1], "Plant": [["v_hub_blume2"], 1.1], "Bush": [["v_hub_busch1"], 1.1]},
}


# Gibt [Modellname, Größenfaktor] zurück oder [] (dann bleibt das alte Modell)
static func replacement(area: String, n: String, pos: Vector3) -> Array:
	var table: Dictionary = REPLACE.get(area, {})
	for k in table:
		if n.begins_with(k):
			var list: Array = table[k][0]
			return [list[absi(hash(Vector3i((pos * 7.0).round()))) % list.size()], table[k][1]]
	return []


# ---------------------------------------------------------------- Bodenbewuchs

# Satz -> [[Modell, Gewicht], ...]
const SETS: = {
	"stadt": [["v_stadt_gras1", 4], ["v_stadt_gras2", 4], ["v_stadt_kraut1", 2], ["v_stadt_kraut2", 2], ["v_stadt_dorn3", 1], ["v_stadt_dorn1", 1], ["v_stein2", 1]],
	"stadt_dickicht": [["v_stadt_dorn1", 3], ["v_stadt_dorn2", 2], ["v_stadt_dorn3", 3], ["v_stadt_kraut1", 2]],
	"mond": [["v_mond_gras1", 3], ["v_mond_gras2", 5], ["v_mond_busch3", 1], ["v_stein2", 1]],
	"mond_blumen": [["v_mond_eisblume1", 2], ["v_mond_eisblume2", 2], ["v_mond_eisblume3", 1], ["v_mond_gras2", 2]],
	"mond_busch": [["v_mond_busch1", 2], ["v_mond_busch2", 1], ["v_mond_busch3", 2], ["v_mond_eisblume2", 1]],
	"weizen": [["v_feld_weizen1", 4], ["v_feld_weizen2", 4], ["v_feld_weizen3", 3], ["v_feld_weizen_brand1", 1]],
	"weizen_brand": [["v_feld_weizen_brand1", 3], ["v_feld_weizen_brand2", 3], ["v_feld_weizen_brand3", 2], ["v_feld_stoppel1", 2]],
	"stoppel": [["v_feld_stoppel1", 4], ["v_feld_stoppel2", 4], ["v_feld_gras2", 2], ["v_stein2", 1]],
	"feld_rain": [["v_feld_gras1", 4], ["v_feld_gras2", 4], ["v_feld_busch3", 1], ["v_feld_busch1", 1], ["v_stein1", 1], ["v_stein2", 2]],
	"sturm": [["v_sturm_gras1", 4], ["v_sturm_gras2", 5], ["v_sturm_gras3", 2], ["v_stein2", 2], ["v_stein1", 1]],
	"wald": [["v_wald_gras1", 4], ["v_wald_gras2", 5], ["v_wald_farn2", 3], ["v_wald_farn1", 1]],
	"wald_farn": [["v_wald_farn1", 3], ["v_wald_farn2", 2], ["v_wald_farn3", 2], ["v_wald_busch2", 1]],
	"wald_pilz": [["v_wald_pilz1", 2], ["v_wald_pilz2", 3], ["v_wald_farn2", 1]],
	"gipfel": [["v_gipfel_gras1", 4], ["v_gipfel_gras2", 5], ["v_gipfel_gras3", 2], ["v_gipfel_blume1", 2], ["v_gipfel_blume2", 2], ["v_stein2", 1]],
	"gipfel_latsche": [["v_gipfel_latsche1", 2], ["v_gipfel_latsche2", 3], ["v_gipfel_latsche3", 1], ["v_stein1", 1]],
	"gruft": [["v_gruft_pilz1", 2], ["v_gruft_pilz2", 2], ["v_gruft_bleich1", 2], ["v_gruft_bleich2", 2], ["v_gruft_bleich3", 1]],
	"hub": [["v_hub_gras1", 6], ["v_hub_blume1", 2], ["v_hub_blume2", 1], ["v_hub_blume3", 1], ["v_hub_busch2", 1]],
}

static var meshes: = {}

# Netz mit fest eingetragenen Materialien (für MultiMesh)
static func mesh(n: String) -> Mesh:
	if not meshes.has(n):
		var mi = Lib.prop(n)
		var me: Mesh = mi.mesh.duplicate()
		for i in me.get_surface_count():
			var m = mi.get_surface_override_material(i)
			if m:
				me.surface_set_material(i, m)
		mi.free()
		meshes[n] = me
	return meshes[n]


# Verteilt einen Satz in Grüppchen über ein Rechteck. Ein MultiMesh je Modell und 24-m-Kachel.
static func scatter(w: World, set_name: String, x0: float, z0: float, x1: float, z1: float, y: float, count: int, avoid: = [], smin: = 0.75, smax: = 1.25, clump: = 4):
	var list: Array = SETS[set_name]
	var total: = 0
	for e in list:
		total += e[1]
	var r: = RandomNumberGenerator.new()
	r.seed = hash([w.area, set_name, x0, z0, x1, z1, count])
	count = int(count * [0.5, 1.0, 1.35][Gfx.v("g_plants")])
	var groups: = {}
	var made: = 0
	var tries: = 0
	while made < count and tries < count * 3:
		tries += 1
		var c = Vector2(r.randf_range(x0, x1), r.randf_range(z0, z1))
		var pick: = r.randi() % total
		var name: String = ""
		for e in list:
			pick -= e[1]
			if pick < 0:
				name = e[0]
				break
		for k in r.randi_range(1, clump):
			var p = c + Vector2(r.randfn(0.0, 0.65), r.randfn(0.0, 0.65)) * (0.0 if k == 0 else 1.0)
			if p.x < x0 or p.x > x1 or p.y < z0 or p.y > z1:
				continue
			var blocked: = false
			for a in avoid:
				if a.has_point(p):
					blocked = true
					break
			if blocked:
				continue
			var key = [name, int(floor(p.x / 24.0)), int(floor(p.y / 24.0))]
			if not groups.has(key):
				groups[key] = []
			var s = r.randf_range(smin, smax)
			var b = Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, s * r.randf_range(0.85, 1.15), s))
			groups[key].append(Transform3D(b, Vector3(p.x, y, p.y)))
			made += 1
	for key in groups:
		multi(w, mesh(key[0]), groups[key])


static func multi(w: World, me: Mesh, list: Array, far: = -1.0) -> MultiMeshInstance3D:
	var mid: = Vector3.ZERO
	for t in list:
		mid += t.origin
	mid /= list.size()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = me
	mm.instance_count = list.size()
	for i in list.size():
		var t: Transform3D = list[i]
		t.origin -= mid
		mm.set_instance_transform(i, t)
	var n = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = mid
	var h: = me.get_aabb().size.y
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if h > 1.6 and Gfx.v("g_plants") >= 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if far < 0.0:
		far = 46.0 if h < 0.5 else (62.0 if h < 1.6 else 0.0)
	if far > 0.0:
		n.visibility_range_end = far + [0.0, 12.0, 30.0][Gfx.v("g_plants")]
		n.visibility_range_end_margin = 4.0
	w.deco.add_child(n)
	return n
