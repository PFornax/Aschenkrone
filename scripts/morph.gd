class_name Morph
extends Node3D
# Verwandlungshülle für Phasenwechsel: schliesst sich um den Boss, verdeckt den
# Gestaltwechsel vollständig und bricht danach auf.

const BM = preload("res://scripts/bosses/bmodels.gd")
const COLS: = 12
const ROWS: = 6

# Art: [Aufbau, Aufbruch]
const STYLE: = {
	"bell": ["drop", "shatter"], "egg": ["rise", "bloom"], "ice": ["rise", "shatter"], "ash": ["fly", "shatter"],
	"sun": ["swell", "fade"], "nova": ["swell", "fade"], "leaves": ["fly", "shatter"], "stars": ["fly", "shatter"],
}

var kind: = "egg"
var r: = 2.0
var h: = 4.0
var shell: Node3D
var pieces: Array = []
var mat: StandardMaterial3D
var light: OmniLight3D
var swirl: Node3D = null
var swirl_speed: = 0.0

func _init(k: String = "egg", radius: float = 2.0, height: float = 4.0):
	kind = k
	r = radius
	h = height

func _ready():
	mat = _material()
	shell = Node3D.new()
	add_child(shell)
	var centered = STYLE[kind][0] == "swell"
	if centered:
		shell.position.y = h * 0.5
	for row in ROWS:
		for col in COLS:
			var mi = MeshInstance3D.new()
			var home = _point((col + 0.5) / COLS, (row + 0.5) / ROWS)
			mi.mesh = _patch(col, row, home)
			mi.material_override = mat
			if centered:
				home.y -= h * 0.5
			mi.position = home
			shell.add_child(mi)
			var out = Vector3(home.x, 0, home.z).normalized()
			pieces.append({"n": mi, "home": home, "out": out, "row": row, "col": col})
	light = OmniLight3D.new()
	light.light_color = _glow_col()
	light.light_energy = 0.0
	light.omni_range = r * 4.0
	light.position = Vector3(0, h * 0.5, r + 0.6)
	add_child(light)
	match kind:
		"egg":
			_ribs()
			_swarm(90, Color(0.55, 1.0, 0.75), 0.07, 3.0, "flare.png")
		"bell":
			_bands()
		"ice":
			_spikes()
		"leaves":
			_swarm(520, Color(0.75, 0.2, 0.08), 0.17, 0.0, "leaf.png")
		"ash":
			_swarm(260, Color(0.07, 0.05, 0.045), 0.14, 0.0, "splat.png")
		"stars":
			_swarm(220, Color(0.75, 0.82, 1.0), 0.06, 4.0, "flare.png")
	_prepare()

# ---------------------------------------------------------------- Form

func _profile(v: float) -> float:
	match kind:
		"bell":
			if v < 0.08:
				return 1.12 - v * 1.6
			if v < 0.74:
				return 0.99 - (v - 0.08) * 0.47
			return 0.68 * sqrt(max(0.0, 1.0 - pow((v - 0.74) / 0.26, 2.0)))
		"sun", "nova":
			return sqrt(max(0.0, 1.0 - pow(v * 2.0 - 1.0, 2.0)))
		"leaves":
			return 1.0 if v < 0.72 else sqrt(max(0.0, 1.0 - pow((v - 0.72) / 0.28, 2.0)))
	return sqrt(max(0.0, 1.0 - pow((v - 0.4) / 0.6, 2.0)))

func _point(u: float, v: float) -> Vector3:
	var a = u * TAU
	var q = _profile(v) * r
	if kind == "ice":
		# Facetten: gleiche Stelle, gleiche Kerbe, damit keine Lücken entstehen
		q *= 1.0 + 0.22 * Stage.hsh(posmod(roundi(u * COLS * 2), COLS * 2), roundi(v * ROWS * 2))
	return Vector3(sin(a) * q, v * h, cos(a) * q)

func _patch(col: int, row: int, home: Vector3) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N: = 2 if kind == "ice" else 3
	if kind == "ice":
		st.set_smooth_group(-1)
	for j in N:
		for i in N:
			var q = []
			for c in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var u = (col + float(i + c[0]) / N) / COLS
				var v = (row + float(j + c[1]) / N) / ROWS
				q.append(_point(u, v))
			for k in [0, 2, 1, 0, 3, 2]:
				var p: Vector3 = q[k]
				if kind != "ice":
					st.set_normal(Vector3(p.x, (p.y - h * 0.45) * r / h, p.z).normalized())
				st.add_vertex(p - home)
	if kind == "ice":
		st.generate_normals()
	return st.commit()

func _glow_col() -> Color:
	return {"bell": Color(1.0, 0.5, 0.1), "egg": Color(0.5, 1.0, 0.7), "ice": Color(0.55, 0.85, 1.0), "ash": Color(1.0, 0.35, 0.03),
		"sun": Color(1.0, 0.62, 0.15), "nova": Color(1.0, 0.85, 0.5), "leaves": Color(1.0, 0.45, 0.3), "stars": Color(0.6, 0.7, 1.0)}[kind]

func _cracks() -> NoiseTexture2D:
	var n = FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.frequency = 0.035
	var g = Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color.BLACK)
	g.set_offset(1, 0.14)
	var t = NoiseTexture2D.new()
	t.noise = n
	t.color_ramp = g
	t.seamless = true
	return t

func _material() -> StandardMaterial3D:
	if kind == "stars":
		var s: StandardMaterial3D = BM.starry().duplicate()
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
		return s
	var m = StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	match kind:
		"bell":
			m.albedo_color = Color(0.5, 0.34, 0.14)
			m.metallic = 0.75
			m.roughness = 0.38
		"egg":
			m.albedo_color = Color(0.34, 0.3, 0.24)
			m.roughness = 0.75
		"ice":
			m.albedo_color = Color(0.5, 0.72, 0.95)
			m.metallic = 0.35
			m.roughness = 0.08
			m.rim_enabled = true
		"ash":
			m.albedo_color = Color(0.045, 0.03, 0.028)
			m.roughness = 0.95
		"leaves":
			m.albedo_color = Color(0.2, 0.035, 0.02)
			m.roughness = 0.9
		"sun", "nova":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1.35, 0.6, 0.1) if kind == "sun" else Color(1.7, 1.25, 0.6)
			m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			var tex = _cracks()
			tex.color_ramp.set_color(0, Color.WHITE)
			tex.color_ramp.set_color(1, Color(0.75, 0.6, 0.4))
			tex.color_ramp.set_offset(1, 0.5)
			m.albedo_texture = tex
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.35
			return m
	m.emission_enabled = true
	m.emission = _glow_col()
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_texture = _cracks()
	m.emission_energy_multiplier = 0.0
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.45
	return m

func _spikes():
	for i in 46:
		var c = CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.18 + Stage.hsh(i, 3.0) * 0.3
		c.height = h * (0.3 + Stage.hsh(i, 4.0) * 0.65)
		c.radial_segments = 6
		c.rings = 1
		var mi = MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = mat
		var a = i * 2.4
		var q = r * (0.9 + Stage.hsh(i, 5.0) * 0.45)
		var home = Vector3(sin(a) * q, c.height * 0.38, cos(a) * q)
		mi.position = home
		var lean = (Stage.hsh(i, 6.0) - 0.35) * 0.8
		mi.rotation = Vector3( - cos(a) * lean, 0, sin(a) * lean)
		shell.add_child(mi)
		pieces.append({"n": mi, "home": home, "out": Vector3(sin(a), 0, cos(a)), "row": i % 3, "col": i})

# Rippen und Wirbel aus Gebein über der Schale.
func _ribs():
	var bone: = StandardMaterial3D.new()
	bone.albedo_color = Color(0.85, 0.8, 0.66)
	bone.roughness = 0.6
	for c in 10:
		for i in 9:
			var u = float(c) / 10.0
			var v = (i + 0.5) / 9.5
			var a = _point(u, v - 0.05) * 1.04
			var b = _point(u, v + 0.05) * 1.04
			var cap = CapsuleMesh.new()
			cap.radius = 0.11 * (1.0 - v * 0.5)
			cap.height = a.distance_to(b) * 1.15
			cap.radial_segments = 6
			cap.rings = 2
			var mi = MeshInstance3D.new()
			mi.mesh = cap
			mi.material_override = bone
			var home = (a + b) * 0.5
			mi.position = home
			mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
			shell.add_child(mi)
			pieces.append({"n": mi, "home": home, "out": Vector3(home.x, 0, home.z).normalized(), "row": int(v * ROWS), "col": c})

# Reifen und Klöppel der grossen Glocke.
func _bands():
	var m: = StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.55, 0.24)
	m.metallic = 0.85
	m.roughness = 0.3
	for v in [0.03, 0.14, 0.68, 0.76]:
		var t = TorusMesh.new()
		var q = _profile(v) * r
		t.inner_radius = q - 0.04
		t.outer_radius = q + 0.12
		t.rings = 48
		var mi = MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = m
		mi.position.y = v * h
		shell.add_child(mi)
		pieces.append({"n": mi, "home": Vector3(0, v * h, 0), "out": Vector3.FORWARD, "row": 0, "col": int(v * 40)})
	var k = TorusMesh.new()
	k.inner_radius = r * 0.1
	k.outer_radius = r * 0.2
	var yoke = MeshInstance3D.new()
	yoke.mesh = k
	yoke.material_override = m
	yoke.position.y = h + r * 0.12
	yoke.rotation.x = PI / 2.0
	shell.add_child(yoke)
	pieces.append({"n": yoke, "home": Vector3(0, h, 0), "out": Vector3.RIGHT, "row": ROWS - 1, "col": 3})

# Wirbel aus Blättern, Ascheflocken oder Sternen um die Hülle.
func _swarm(n: int, col: Color, size: float, glow: = 0.0, tex: = "soft.png"):
	var q = QuadMesh.new()
	q.size = Vector2(size, size * 1.5)
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = Lib.tex(tex)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = false
	if glow > 0.0:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(col.r * glow, col.g * glow, col.b * glow, col.a)
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	q.material = m
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		var a = Stage.hsh(i, 11.0) * TAU
		var v = Stage.hsh(i, 12.0)
		var d = r * (1.04 + Stage.hsh(i, 13.0) * 0.55)
		var b = Basis.from_euler(Vector3(Stage.hsh(i, 14.0) * TAU, a, Stage.hsh(i, 15.0) * TAU))
		mm.set_instance_transform(i, Transform3D(b, Vector3(sin(a) * d * (1.0 - v * v * 0.6), v * h * 1.08, cos(a) * d * (1.0 - v * v * 0.6))))
	var mi = MultiMeshInstance3D.new()
	mi.multimesh = mm
	swirl = mi
	add_child(mi)

func _prepare():
	var style: String = STYLE[kind][0]
	for p in pieces:
		var n: Node3D = p.n
		match style:
			"rise":
				n.position = p.home - Vector3(0, p.home.y + h * 0.25, 0)
				n.visible = false
			"fly":
				n.position = p.home + p.out * (r * 2.2 + Stage.hsh(p.col, p.row) * r) + Vector3(0, Stage.hsh(p.row, p.col) * h * 0.5, 0)
				n.scale = Vector3.ONE * 0.05
				n.visible = false
	if style == "drop":
		shell.position.y = h * 2.6
		shell.visible = false
	elif style == "swell":
		shell.scale = Vector3.ONE * 0.02
		shell.visible = false
	if swirl:
		swirl.scale = Vector3(1.8, 0.05, 1.8)
		swirl.visible = false

# Hülle schliesst sich innerhalb von T Sekunden.
func grow(T: float):
	var style: String = STYLE[kind][0]
	var tw = create_tween().set_parallel()
	tw.tween_property(light, "light_energy", 3.5, T)
	if swirl:
		swirl.visible = true
		swirl_speed = 4.5
		tw.tween_property(swirl, "scale", Vector3.ONE, T * 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	match style:
		"drop":
			shell.visible = true
			tw.tween_property(shell, "position:y", 0.0, T * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback( func():
				A.play("bell-2", 6, 0.45)
				A.play("impactBell_heavy_001", 6, 0.5)
				G.main.cam_rig.shake(0.5)
				Fx.burst(self, global_position + Vector3(0, 0.2, 0), Color(0.55, 0.45, 0.32, 0.9), 90, 7.0, 0.1, 0.9, false, -4.0)).set_delay(T * 0.6)
			for i in 6:
				tw.tween_property(shell, "rotation:z", 0.05 * (1 if i % 2 else -1) * (1.0 - i / 6.0), T * 0.06).set_delay(T * 0.62 + i * T * 0.06)
		"swell":
			shell.visible = true
			tw.tween_property(shell, "scale", Vector3.ONE, T).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(shell, "rotation:y", 2.0, T)
		_:
			for p in pieces:
				var n: Node3D = p.n
				var d = (float(p.row) / ROWS) * T * 0.55 if style == "rise" else Stage.hsh(p.col, p.row) * T * 0.4
				var dur = T * 0.42
				tw.tween_callback( func(): n.visible = true).set_delay(d)
				tw.tween_property(n, "position", p.home, dur).set_delay(d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(n, "scale", Vector3.ONE, dur).set_delay(d)

# Risse glühen auf, kurz bevor die Hülle bricht.
func strain(T: float):
	var tw = create_tween().set_parallel()
	if mat.emission_enabled and kind != "stars":
		tw.tween_property(mat, "emission_energy_multiplier", 4.0, T)
	elif kind == "stars":
		tw.tween_property(mat, "emission_energy_multiplier", 6.0, T)
	tw.tween_property(light, "light_energy", 8.0, T)

func burst():
	var style: String = STYLE[kind][1]
	var tw = create_tween().set_parallel()
	tw.tween_property(light, "light_energy", 0.0, 1.4)
	if mat.emission_enabled:
		tw.tween_property(mat, "emission_energy_multiplier", 0.5, 0.6)
	if swirl:
		swirl_speed = 2.0
		tw.tween_property(swirl, "scale", Vector3(3.2, 0.6, 3.2), 1.4)
		tw.tween_callback(swirl.hide).set_delay(1.4)
	if style == "fade":
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tw.tween_property(shell, "scale", Vector3.ONE * 2.4, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.8)
		tw.tween_callback(shell.hide).set_delay(0.85)
	else:
		for p in pieces:
			var n: Node3D = p.n
			var k = Stage.hsh(p.col, p.row + 7.0)
			var far: Vector3 = p.home + p.out * (r * (1.3 if style == "bloom" else 2.0) + k * r)
			far.y = 0.05 if kind != "leaves" else p.home.y * (0.2 + k)
			var dur = 0.9 + k * 0.6
			tw.tween_property(n, "position", far, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "rotation", n.rotation + Vector3(k * 5.0 - 2.5, k * 3.0, 2.0 - k * 4.0) * (0.45 if style == "bloom" else 1.0), dur)
			tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.5).set_delay(dur - 0.1)
		tw.tween_callback(shell.hide).set_delay(2.0)
	Fx.burst(self, global_position + Vector3(0, h * 0.45, 0), _glow_col(), 160, 9.0, 0.12, 1.3, true, -3.0)

func _process(delta):
	if swirl and swirl.visible:
		swirl.rotate_y(delta * swirl_speed)
