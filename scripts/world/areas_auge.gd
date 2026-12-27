class_name AreasAuge
# Das Auge des Sturms: Rens Arena. Eine schwebende Scheibe hinter der letzten Insel des Risses,
# mitten in einer Sturmwand, über ihr das Auge. sturm() passt den Himmel der Kampfphase an.

const C: = Vector3(0, 5, 212)
const R: = 25.0 # Kampffläche; die unsichtbare Wand steht einen Meter weiter außen

# Phase 0 = Stille nach dem Kampf, 1-3 = Kampfphasen
const STIMMUNG: = [
	{"wand": Color(0.28, 0.34, 0.55), "licht": Color(0.7, 0.8, 1.0), "tempo": 0.25, "takt": 3.5, "nebel": Color(0.14, 0.17, 0.3), "amb": Color(0.6, 0.65, 0.88), "sonne": Color(0.8, 0.85, 1.0)},
	{"wand": Color(0.16, 0.22, 0.45), "licht": Color(0.55, 0.72, 1.0), "tempo": 1.0, "takt": 1.3, "nebel": Color(0.09, 0.11, 0.23), "amb": Color(0.55, 0.6, 0.85), "sonne": Color(0.75, 0.82, 1.0)},
	{"wand": Color(0.3, 0.16, 0.5), "licht": Color(0.8, 0.65, 1.0), "tempo": 1.9, "takt": 0.75, "nebel": Color(0.13, 0.07, 0.24), "amb": Color(0.62, 0.52, 0.86), "sonne": Color(0.85, 0.7, 1.0)},
	{"wand": Color(0.45, 0.07, 0.13), "licht": Color(1.0, 0.85, 0.9), "tempo": 3.2, "takt": 0.4, "nebel": Color(0.2, 0.04, 0.08), "amb": Color(0.82, 0.55, 0.66), "sonne": Color(1.0, 0.72, 0.75)},
]

const WAND: = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 farbe : source_color = vec3(0.16, 0.22, 0.45);
uniform vec3 licht : source_color = vec3(0.55, 0.72, 1.0);
uniform float dreh = 0.0;
uniform float dichte = 0.9;
void fragment() {
	float a = texture(noise, vec2(UV.x * 5.0 + dreh, UV.y * 2.2 - dreh * 0.3)).r;
	float b = texture(noise, vec2(UV.x * 11.0 - dreh * 1.7, UV.y * 4.0 + 0.4)).r;
	float n = smoothstep(0.25, 0.85, a * 0.65 + b * 0.45);
	float adern = smoothstep(0.035, 0.0, abs(a - b)) * smoothstep(0.55, 0.8, b);
	float rand = smoothstep(0.0, 0.28, UV.y) * smoothstep(1.0, 0.45, UV.y);
	float zucken = step(0.93, fract(sin(floor(TIME * 9.0) * 12.9898) * 43758.5453));
	ALBEDO = farbe * (0.25 + n * 1.3) + licht * adern * (0.5 + 2.5 * zucken);
	ALPHA = clamp((0.25 + n * 0.75) * rand * dichte, 0.0, 0.95);
}
"""

const AUGE: = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 farbe : source_color = vec3(0.16, 0.22, 0.45);
uniform vec3 licht : source_color = vec3(0.55, 0.72, 1.0);
uniform float dreh = 0.0;
uniform float auf = 0.0; // 0 = Auge des Sturms, 1 = aufgerissen, dahinter erstes Licht
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float w = atan(p.y, p.x) / 6.28318530718;
	float wirbel = texture(noise, vec2(w * 3.0 + r * 1.6 - dreh * 0.6, r * 1.4 - dreh * 0.25)).r;
	float fein = texture(noise, vec2(w * 7.0 + r * 3.0 - dreh, r * 3.0)).r;
	float wolke = smoothstep(0.3, 0.8, wirbel * 0.7 + fein * 0.4);
	float zerr = (fein - 0.5) * 0.28 * auf; // ausgefranste Ränder
	float loch = smoothstep(0.13 + auf * 0.2, 0.3 + auf * 0.34, r + zerr);
	float kranz = exp(-pow((r + zerr - 0.2 - auf * 0.3) / (0.07 + auf * 0.03), 2.0));
	float kern = exp(-pow(r / 0.11, 2.0)) * (1.0 - auf);
	vec3 rand = mix(licht, vec3(1.0, 0.62, 0.36), auf);
	vec3 wolken = farbe * (0.15 + wolke * 1.1) + rand * (kranz * (0.2 + fein * 0.5) + kern * 0.7);
	float a = clamp(wolke * loch * smoothstep(1.0, 0.55, r) + kranz * 0.5 + kern * 0.8, 0.0, 1.0);
	float offen = (1.0 - loch) * auf;
	vec3 morgen = mix(vec3(0.95, 0.7, 0.44), vec3(0.2, 0.27, 0.46), smoothstep(0.02, 0.5, r)) * (0.85 + wirbel * 0.3);
	ALBEDO = mix(wolken, morgen, offen * (1.0 - kranz * 0.6));
	ALPHA = max(a, offen * 0.97);
}
"""

const ADERN: = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 licht : source_color = vec3(0.55, 0.72, 1.0);
uniform float dreh = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = texture(noise, p * 0.9 + vec2(0.13, 0.71)).r;
	float b = texture(noise, p * 1.7 - vec2(dreh * 0.02, 0.0)).r;
	float ader = smoothstep(0.02, 0.0, abs(a - 0.5)) * smoothstep(0.35, 0.75, b);
	float puls = 0.55 + 0.45 * sin(r * 14.0 - TIME * 2.4);
	ALBEDO = licht;
	ALPHA = ader * puls * 0.55 * smoothstep(1.0, 0.85, r) * smoothstep(0.1, 0.3, r);
}
"""

static func _smat(code: String) -> ShaderMaterial:
	var s: = Shader.new()
	s.code = code
	var m: = ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("noise", Lib.tex("noise.jpg"))
	return m

static func _mi(parent: Node, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = pos
	return mi

static func _cyl(top: float, bottom: float, h: float, seg: = 48, caps: = true) -> CylinderMesh:
	var m: = CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.cap_top = caps
	m.cap_bottom = caps
	return m

static func build(w: World):
	var root: = Sturm.new()
	root.name = "auge"
	w.add_child(root)
	w.set_meta("auge", root)

	# Brücke von der letzten Insel
	w.floor_(-3.0, 168.0, 3.0, 187.6, C.y - 0.005, "stone_dark", 0.6)
	for x in [-3.0, 3.0]:
		w.balustrade(Vector3(x, C.y, 168.0), Vector3(x, C.y, 186.6))
	for z in [171.0, 179.0]:
		for x in [-3.6, 3.6]:
			w.glow(Vector3(x, C.y + 1.6, z), Color(0.55, 0.7, 1.0), 1.0, 6.0)
			_mi(root, _cyl(0.07, 0.11, 2.4, 8), Lib.named("iron"), Vector3(x, C.y + 0.6, z))
			_mi(root, _cyl(0.16, 0.16, 0.16, 8), Lib.emat("auge_funke", Color(0.6, 0.8, 1.0), 3.0), Vector3(x, C.y + 1.85, z))
	Areas3._torii(w, Vector3(0, C.y, 169.0), 0.0, 1.25)
	Areas3._torii(w, Vector3(0, C.y, 178.0), 0.0, 1.1)

	# Die Scheibe und der Fels, der sie trägt
	w.disc_floor(C, R + 2.0, "rock_dark", 1.6)
	# dunkler, nasser Stein: darauf bleiben Blitze und Ankündigungen lesbar
	var boden: MeshInstance3D = w.nav.get_child(w.nav.get_child_count() - 1).get_child(1)
	boden.material_override = Lib.wmat("auge_boden", "rock_alb.jpg", "rock_nrm.jpg", 0.14, Color(0.17, 0.19, 0.25), 0.7, 0.1, 1.3)
	_mi(root, _cyl(R + 1.6, 4.0, 22.0, 24), Lib.world("rock_dark"), C + Vector3(0, -12.4, 0))
	_mi(root, _cyl(4.0, 0.2, 12.0, 12), Lib.world("rock_dark"), C + Vector3(0, -29.0, 0))
	var bronze: = Lib.named("bronze")
	for r in [3.2, 9.0, 17.0, 24.0]:
		var t: = TorusMesh.new()
		t.inner_radius = r
		t.outer_radius = r + 0.22
		t.rings = 72
		t.ring_segments = 6
		_mi(root, t, bronze, C + Vector3(0, 0.0, 0)).scale.y = 0.12
	Fx.rune_ring(root, C + Vector3(0, 0.05, 0), 6.0, Color(0.35, 0.5, 0.8, 0.22), 0.09)
	Fx.rune_ring(root, C + Vector3(0, 0.05, 0), 22.0, Color(0.35, 0.5, 0.8, 0.16), 0.1)
	var adern: = _smat(ADERN)
	var pm: = PlaneMesh.new()
	pm.size = Vector2.ONE * (R + 1.0) * 2.0
	_mi(root, pm, adern, C + Vector3(0, 0.04, 0))
	root.mats.append(adern)

	# Unsichtbare Wand, offen nur zur Brücke
	var gap: = asin(3.0 / (R + 1.0))
	var n: = 36
	var span: = TAU - 2.0 * gap
	for i in n:
		var a: = PI + gap + span * (i + 0.5) / n
		var len_: = 2.0 * (R + 1.25) * sin(span / n / 2.0) + 0.05
		w.box(C + Vector3(sin(a), 0, cos(a)) * (R + 1.25) + Vector3(0, 6.0, 0), Vector3(len_, 12.0, 0.5), "stone", Vector3(0, a, 0), true, false)

	# Sockel, Säulenstümpfe und Blitzfänger am Rand
	var iron: = Lib.named("iron")
	for i in 10:
		var a: = (i + 0.5) * TAU / 10.0
		if absf(angle_difference(a, PI)) < 0.35:
			continue
		var p: = C + Vector3(sin(a), 0, cos(a)) * (R + 1.55)
		w.deco_box(p + Vector3(0, 0.35, 0), Vector3(1.3, 0.9, 1.3), "stone_dark", Vector3(0, a, 0))
		_mi(root, _cyl(0.09, 0.2, 8.0, 8), iron, p + Vector3(0, 4.4, 0))
		for k in 3:
			var t: = TorusMesh.new()
			t.inner_radius = 0.28 + k * 0.07
			t.outer_radius = 0.36 + k * 0.07
			t.rings = 16
			t.ring_segments = 6
			_mi(root, t, bronze, p + Vector3(0, 7.6 - k * 0.55, 0))
		var s: = SphereMesh.new()
		s.radius = 0.3
		s.height = 0.6
		_mi(root, s, Lib.emat("auge_funke", Color(0.6, 0.8, 1.0), 3.0), p + Vector3(0, 8.6, 0))
		root.rods.append(p + Vector3(0, 8.7, 0))
		if i % 3 == 0:
			root.lights.append(w_light(root, p + Vector3(0, 7.0, 0), 2.6, 15.0))
	# Drei Torii am Rand, hinter Ren das größte
	for t in [[0.0, 1.7], [PI / 2.0, 1.15], [-PI / 2.0, 1.15]]:
		var a: float = t[0]
		Areas3._torii(w, C + Vector3(sin(a), 0, cos(a)) * (R + 1.7), a, t[1])

	# Sturmwand in zwei Schichten und das Auge darüber
	for k in [[38.0, 46.0, 0.85, 1.0], [54.0, 70.0, 0.95, -0.55]]:
		var m: = _smat(WAND)
		m.set_shader_parameter("dichte", k[2])
		m.set_meta("tempo", k[3])
		_mi(root, _cyl(k[0] * 1.15, k[0], k[1], 64, false), m, C + Vector3(0, -6.0, 0))
		root.mats.append(m)
	var auge: = _smat(AUGE)
	var q: = PlaneMesh.new()
	q.size = Vector2(190, 190)
	_mi(root, q, auge, C + Vector3(0, 34.0, 8.0))
	root.mats.append(auge)
	root.lights.append(w_light(root, C + Vector3(0, 16.0, 0), 2.2, 34.0))

	# Treibende Trümmer, die um die Scheibe kreisen
	var rock: = Lib.world("rock_dark")
	for k in 2:
		var ring: = Node3D.new()
		root.add_child(ring)
		ring.position = C
		root.rings.append(ring)
		for i in 12:
			var a: = i * TAU / 12.0 + w.rf(-0.2, 0.2)
			var mi: = Lib.prop("rock%d" % (i % 4), {"stone": rock})
			ring.add_child(mi)
			mi.position = Vector3(sin(a), 0, cos(a)) * (w.rf(30.0, 35.0) + k * 9.0) + Vector3(0, w.rf(-9.0, 11.0), 0)
			mi.rotation = Vector3(w.rf(0, TAU), w.rf(0, TAU), w.rf(0, TAU))
			mi.scale = Vector3.ONE * w.rf(0.6, 2.4)

	root.setze(0 if G.flag("boss_geist") else 1, true)
	w.fog(Vector3(0, C.y, 185.0), 6.4, "geist", C + Vector3(0, 0.1, 6.0), C, R)

static func w_light(parent: Node, pos: Vector3, e: float, r: float) -> OmniLight3D:
	var l: = OmniLight3D.new()
	l.light_energy = e
	l.omni_range = r
	parent.add_child(l)
	l.position = pos
	return l

# Von Boss und Zwischensequenzen aufgerufen
static func sturm(w: World, phase: int):
	if w != null and w.has_meta("auge"):
		w.get_meta("auge").setze(phase)


class Sturm extends Node3D:
	var mats: Array = []
	var rods: Array = []
	var lights: Array = []
	var rings: Array = []
	var tempo: = 1.0
	var takt: = 1.3
	var licht: = Color(0.55, 0.72, 1.0)
	var dreh: = 0.0
	var t: = 2.0
	var hell: Array = [] # Belichtung, Glühen, Umgebungs- und Sonnenlicht des Gebiets
	var drin: = 0.0

	func setze(phase: int, sofort: = false):
		var s: Dictionary = AreasAuge.STIMMUNG[clampi(phase, 0, 3)]
		var w: World = get_parent()
		tempo = s.tempo
		takt = s.takt
		licht = s.licht
		for l in lights:
			l.light_color = licht
		for m in mats:
			m.set_shader_parameter("farbe", s.wand)
			m.set_shader_parameter("licht", licht)
		# nach dem Kampf bleibt der Riss im Himmel offen
		var offen: = 1.0 if phase == 0 else 0.0
		for m in mats:
			if sofort or phase != 0:
				m.set_shader_parameter("auf", offen)
			else:
				var at: = create_tween()
				at.tween_method(func(v): m.set_shader_parameter("auf", v), 0.0, offen, 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if w.env == null:
			return
		var ziel: = {"fog_light_color": s.nebel, "volumetric_fog_albedo": s.nebel.lerp(Color(0.8, 0.8, 0.82), 0.5), "volumetric_fog_emission": s.nebel, "ambient_light_color": s.amb}
		if sofort:
			# beim Aufbau nur die Stimmung des Kampfes vormerken, das Gebiet bleibt wie es ist
			return
		var tw: = create_tween().set_parallel()
		for k in ziel:
			tw.tween_property(w.env, k, ziel[k], 1.5)
		if w.sun:
			tw.tween_property(w.sun, "light_color", s.sonne, 1.5)

	# Auf der Scheibe weniger Grundhelligkeit, sonst überstrahlen die vielen Blitze alles
	func _daempfen(delta: float):
		var w: World = get_parent()
		if w.env == null or w.sun == null or G.main.player == null:
			return
		if hell.is_empty():
			hell = [w.env.tonemap_exposure, w.env.glow_intensity, w.env.glow_bloom, w.env.ambient_light_energy, w.sun.light_energy]
		var soll: = 1.0 if G.main.player.global_position.z > 183.0 else 0.0
		if drin == soll:
			return
		drin = move_toward(drin, soll, delta * 0.7)
		w.env.tonemap_exposure = hell[0] * lerpf(1.0, 0.8, drin)
		w.env.glow_intensity = hell[1] * lerpf(1.0, 0.55, drin)
		w.env.glow_bloom = hell[2] * lerpf(1.0, 0.2, drin)
		w.env.ambient_light_energy = hell[3] * lerpf(1.0, 0.65, drin)
		w.sun.light_energy = hell[4] * lerpf(1.0, 0.8, drin)

	func _process(delta: float):
		dreh += delta * 0.05 * tempo
		_daempfen(delta)
		for m in mats:
			m.set_shader_parameter("dreh", dreh * float(m.get_meta("tempo", 1.0)))
		for i in rings.size():
			rings[i].rotate_y(delta * 0.03 * tempo * (1.0 if i == 0 else -0.6))
		t -= delta
		if t > 0.0 or G.main.player == null:
			return
		t = takt * randf_range(0.6, 1.5)
		if G.main.player.global_position.distance_to(AreasAuge.C) > 75.0 or rods.is_empty():
			return
		# Wetterleuchten: in einen Blitzfänger oder weit draußen vor die Wand
		var ziel: Vector3
		if randf() < 0.45:
			ziel = rods.pick_random()
		else:
			var a: = randf() * TAU
			ziel = AreasAuge.C + Vector3(sin(a), 0, cos(a)) * randf_range(31.0, 37.0) + Vector3(0, randf_range(-6.0, 4.0), 0)
		Fx.bolt(G.main.fx_root, ziel + Vector3(randf_range(-6, 6), 30.0, randf_range(-6, 6)), ziel, licht)
		if randf() < 0.5:
			A.at("thunder-1", ziel, -9, randf_range(0.7, 1.2))
