class_name Testland
# Testgegend „Grünland“ (nur zum Ausprobieren, nicht Teil der Geschichte): Wiesen, Hochebenen und
# Klippen nach dem Vorbild offener Souls-Landschaften, als Felsen ausschließlich assets/models/felsen.
# Erreichbar über das Entwicklermenü oder den Level-Editor.

const FELS: = "res://assets/models/felsen/felsen.gltf"
const KIRCHE: = "res://assets/kirche/Duesterkirche_26663.glb"
const X0: = -130.0
const X1: = 130.0
const Z0: = -55.0
const Z1: = 235.0
const SCHRITT: = 1.5
const KIRCHE_MITTE: = Vector2(0, 112)
const KIRCHE_HOEHE: = 4.0

# Hochebenen: [Höhe, Umriss]
const EBENEN: = [
	[9.0, [Vector2(-140, 52), Vector2(-70, 56), Vector2(-46, 70), Vector2(-42, 98), Vector2(-52, 128), Vector2(-44, 156), Vector2(-60, 178), Vector2(-140, 184)]],
	[15.0, [Vector2(140, 122), Vector2(68, 126), Vector2(42, 142), Vector2(36, 172), Vector2(14, 190), Vector2(10, 245), Vector2(140, 245)]],
]
# Aufgänge: [Fuß (x, Höhe, z), Kopf (x, Höhe, z), Breite]
const RAMPEN: = [
	[Vector3(-68, 0, 24), Vector3(-72, 9, 64), 13.0],
	[Vector3(18, 2.2, 142), Vector3(58, 15, 150), 13.0],
]
# Einzelne Felsgruppen: [x, z, Größe, Anzahl]. Dazwischen bleiben die Wiesen frei.
const GRUPPEN: = [[46, 38, 1.3, 4], [-30, -6, 1.0, 3], [72, 92, 1.8, 5], [-18, 168, 1.5, 4], [-86, 118, 1.2, 3], [88, 176, 1.6, 4], [-80, 8, 1.6, 4]]

static var _rauschen: FastNoiseLite = null


static func build(w: World):
	w.environment({"top": Color(0.2, 0.3, 0.5), "hor": Color(0.82, 0.74, 0.55), "amb": Color(0.66, 0.68, 0.66), "amb_e": 0.9, "sat": 1.12,
		"sun": Color(1.0, 0.88, 0.66), "sun_e": 1.45, "sun_rot": Vector3(-0.66, 2.35, 0), "fog": Color(0.56, 0.56, 0.48), "fog_d": 0.0022, "fog_sky": 0.15, "vol_d": 0.004})
	w.kill_y = -30
	w.step_sound = "footstep_grass"
	_gelaende(w)
	var felsen: = _felsen(w)
	_kirche(w)
	_gras(w, felsen)
	_rand(w)

	w.spawn("x_beginn", Vector3(0, hoehe(0, 0) + 0.2, 0), 0.0)
	w.bonfire("x_start", Vector3(5, hoehe(5, 4), 4), "Testwiese")
	w.bonfire("x_kirche", Vector3(12, hoehe(12, 80), 80), "Vor der Wiesenkirche")
	for e in [["dog", -22, 40], ["dog", -17, 45], ["hollow", 18, 34], ["hollow", 23, 39], ["knight", 0, 82], ["spear", -9, 76], ["archer", 14, 90],
			["hollow", 52, 70], ["hollow", 58, 76], ["brute", 40, 112], ["penitent", -78, 96], ["penitent", -70, 104], ["archer", -58, 140],
			["gargoyle", 66, 164], ["knight", 56, 196], ["dog", -30, 140], ["dog", -24, 146]]:
		w.enemy(e[0], Vector3(e[1], hoehe(e[1], e[2]) + 0.3, e[2]), PI)


# ---------------------------------------------------------------- Gelände

static func _abstand(p: Vector2, umriss: Array) -> float:   # innen positiv
	var d: = 1e9
	for i in umriss.size():
		var q: = Geometry2D.get_closest_point_to_segment(p, umriss[i], umriss[(i + 1) % umriss.size()])
		d = minf(d, p.distance_to(q))
	return d if Geometry2D.is_point_in_polygon(p, PackedVector2Array(umriss)) else -d


static func _rampe(p: Vector2, r: Array) -> Array:   # [seitlicher Abstand, Anteil 0..1]
	var a: = Vector2(r[0].x, r[0].z)
	var b: = Vector2(r[1].x, r[1].z)
	var t: = (p - a).dot(b - a) / (b - a).length_squared()
	return [p.distance_to(a + (b - a) * clampf(t, 0.0, 1.0)), t]


static func hoehe(x: float, z: float) -> float:
	if _rauschen == null:
		_rauschen = FastNoiseLite.new()
		_rauschen.seed = 7
		_rauschen.frequency = 0.018
	var p: = Vector2(x, z)
	var h: = _rauschen.get_noise_2d(x, z) * 3.2 + sin(x * 0.055 + 1.0) * sin(z * 0.047) * 0.9
	# sanfter Kirchhügel
	h = lerpf(h, KIRCHE_HOEHE, 1.0 - smoothstep(24.0, 58.0, p.distance_to(KIRCHE_MITTE)))
	# unter der Kirche eben
	var k: = (p - KIRCHE_MITTE).abs() - Vector2(19, 20)
	h = lerpf(h, KIRCHE_HOEHE, 1.0 - smoothstep(0.0, 8.0, Vector2(maxf(k.x, 0.0), maxf(k.y, 0.0)).length()))
	for e in EBENEN:
		var d: = _abstand(p, e[1])
		h = lerpf(h, e[0] + _rauschen.get_noise_2d(z, x) * 1.2, smoothstep(-1.5, 1.5, d))
	for r in RAMPEN:
		var s: = _rampe(p, r)
		if s[1] > -0.05 and s[1] < 1.08:
			var oben: float = lerpf(r[0].y, r[1].y, clampf(s[1], 0.0, 1.0))
			h = lerpf(h, oben, 1.0 - smoothstep(r[2] * 0.5, r[2] * 0.5 + 3.0, s[0]))
	return h


static func _gelaende(w: World):
	var nx: = int((X1 - X0) / SCHRITT) + 1
	var nz: = int((Z1 - Z0) / SCHRITT) + 1
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz:
		for i in nx:
			var x: = X0 + i * SCHRITT
			var z: = Z0 + j * SCHRITT
			st.add_vertex(Vector3(x, hoehe(x, z), z))
	for j in nz - 1:
		for i in nx - 1:
			var a: = j * nx + i
			for v in [a, a + 1, a + nx, a + 1, a + nx + 1, a + nx]:
				st.add_index(v)
	st.generate_normals()
	var mesh: = st.commit()
	var m: = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/wiese.gdshader")
	m.set_shader_parameter("gras_farbe", load("res://assets/models/felsen/felsen_gras_farbe.jpg"))
	m.set_shader_parameter("gras_normale", load("res://assets/models/felsen/felsen_gras_normal.png"))
	m.set_shader_parameter("erde_farbe", Lib.tex("ground_alb.jpg"))
	m.set_shader_parameter("erde_normale", Lib.tex("ground_nrm.jpg"))
	var mi: = MeshInstance3D.new()
	mi.name = "gelaende"
	mi.mesh = mesh
	mi.material_override = m
	var sb: = StaticBody3D.new()
	var cs: = CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	sb.add_child(cs)
	sb.add_child(mi)
	w.nav.add_child(sb)


# ---------------------------------------------------------------- Felsen

# Setzt die Felsen und gibt [Netz, Lagen] zurück
static func _felsen(w: World) -> Array:
	var quelle: = Lib.model(FELS)
	var netz: Mesh = quelle.find_children("*", "MeshInstance3D", true, false)[0].mesh
	quelle.free()
	var lagen: Array[Transform3D] = []
	var r: = RandomNumberGenerator.new()
	r.seed = 26663
	var lege: = func(x: float, y: float, z: float, yaw: float, s: float, kipp: = 0.12):
		var b: = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, r.randf_range(-kipp, kipp)) * Basis(Vector3.BACK, r.randf_range(-kipp, kipp))
		lagen.append(Transform3D(b.scaled(Vector3(s, s * r.randf_range(0.9, 1.15), s)), Vector3(x, y, z)))

	# Klippen entlang der Kanten der Hochebenen
	for e in EBENEN:
		var u: Array = e[1]
		for i in u.size():
			var a: Vector2 = u[i]
			var b: Vector2 = u[(i + 1) % u.size()]
			var lang: = a.distance_to(b)
			var t: = (b - a) / lang
			var aussen: = Vector2(t.y, -t.x)
			if Geometry2D.is_point_in_polygon((a + b) / 2.0 + aussen, PackedVector2Array(u)):
				aussen = -aussen
			var weg: = 0.0
			while weg < lang:
				var p: Vector2 = a + t * weg + aussen * r.randf_range(0.2, 1.4)
				weg += r.randf_range(5.0, 6.5)
				if p.x < X0 + 20 or p.x > X1 - 20 or p.y > Z1 - 20:
					continue
				if RAMPEN.any(func(ra): var s = _rampe(p, ra); return s[1] > 0.0 and s[1] < 1.05 and s[0] < ra[2] * 0.5 + 4.5):
					continue
				var unten: = hoehe(p.x + aussen.x * 6.0, p.y + aussen.y * 6.0)
				var oben: float = e[0]
				var wand: = oben - unten
				if wand < 1.5:
					continue
				var s: = clampf((wand + 1.5) / 5.4, 1.0, 2.1) * r.randf_range(0.9, 1.15)
				var yaw: = -atan2(t.y, t.x) + r.randf_range(-0.35, 0.35) + (PI if r.randf() < 0.5 else 0.0)
				lege.call(p.x, oben + 0.35 - 2.1 * s + r.randf_range(-0.3, 0.5), p.y, yaw, s)
				if wand > 9.0:
					var q: = p + aussen * r.randf_range(1.0, 3.0)
					lege.call(q.x, unten + r.randf_range(0.5, 2.5), q.y, yaw + r.randf_range(-0.8, 0.8), r.randf_range(1.3, 1.8), 0.25)

	# Flanken der Aufgänge
	for ra in RAMPEN:
		var a: Vector3 = ra[0]
		var b: Vector3 = ra[1]
		var t: = Vector2(b.x - a.x, b.z - a.z).normalized()
		for seite in [-1.0, 1.0]:
			for k in [0.45, 0.66, 0.86]:
				var m: Vector3 = a.lerp(b, k)
				var p: Vector2 = Vector2(m.x, m.z) + Vector2(-t.y, t.x) * seite * (ra[2] * 0.5 + 3.2)
				lege.call(p.x, m.y - 2.2, p.y, -atan2(t.y, t.x) + r.randf_range(-0.3, 0.3), r.randf_range(1.05, 1.35))

	# einzelne Gruppen: ein großer Brocken, kleinere darum, teils eingesunken
	for g in GRUPPEN:
		for i in int(g[3]):
			var s: float = g[2] * (1.0 if i == 0 else r.randf_range(0.45, 0.75))
			var w_: float = r.randf_range(0, TAU)
			var p: Vector2 = Vector2(g[0], g[1]) + Vector2(cos(w_), sin(w_)) * (0.0 if i == 0 else r.randf_range(3.5, 6.0) * g[2])
			lege.call(p.x, hoehe(p.x, p.y) + r.randf_range(0.0, 0.9) * s, p.y, r.randf_range(0, TAU), s, 0.3)

	# Gebirgsrand rundherum
	var ecken: = [Vector2(X0 + 16, Z0 + 26), Vector2(X1 - 16, Z0 + 26), Vector2(X1 - 16, Z1 - 16), Vector2(X0 + 16, Z1 - 16)]
	for i in 4:
		var a: Vector2 = ecken[i]
		var b: Vector2 = ecken[(i + 1) % 4]
		var weg: = 0.0
		while weg < a.distance_to(b):
			var p: Vector2 = a.move_toward(b, weg)
			var s: = r.randf_range(2.8, 4.4)
			weg += s * 4.6
			var yaw: = -atan2(b.y - a.y, b.x - a.x) + r.randf_range(-0.4, 0.4)
			lege.call(p.x, hoehe(p.x, p.y) + r.randf_range(0.4, 1.2) * s, p.y, yaw, s, 0.2)
			var aussen: = (b - a).normalized().orthogonal() * -1.0
			if aussen.dot(p - Vector2(0, 90)) < 0.0:
				aussen = -aussen
			var q: = p + aussen * r.randf_range(7.0, 12.0)
			lege.call(q.x, hoehe(q.x, q.y) + r.randf_range(2.2, 3.4) * s, q.y, yaw + r.randf_range(-1, 1), s * r.randf_range(0.9, 1.3), 0.3)

	var ecken_netz: = netz.get_faces()
	var sb: = StaticBody3D.new()
	w.nav.add_child(sb)
	for tf in lagen:
		var mi: = MeshInstance3D.new()
		mi.mesh = netz
		mi.transform = tf
		w.deco.add_child(mi)
		# Kollision fertig verrechnet: ungleich skalierte Formen mag die Physik nicht
		var cs: = CollisionShape3D.new()
		var sh: = ConcavePolygonShape3D.new()
		sh.set_faces(tf * ecken_netz)
		cs.shape = sh
		sb.add_child(cs)
	return [netz, lagen]


static func _rand(w: World):
	var mx: = (X0 + X1) / 2.0
	var mz: = (Z0 + 26.0 + Z1 - 16.0) / 2.0
	for x in [X0 + 17.0, X1 - 17.0]:
		w.blocker(Vector3(x, 25, mz), Vector3(1, 60, Z1 - Z0))
	for z in [Z0 + 27.0, Z1 - 17.0]:
		w.blocker(Vector3(mx, 25, z), Vector3(X1 - X0, 60, 1))


# ---------------------------------------------------------------- Kirche

static func _kirche(w: World):
	var o: = Vector3(KIRCHE_MITTE.x, KIRCHE_HOEHE, KIRCHE_MITTE.y)
	w.kulisse(KIRCHE, Transform3D(Basis(Vector3.UP, PI), o + Vector3(0, 0.04, 0)))
	w.glow(o + Vector3(0, 3.6, 9), Color(1.0, 0.66, 0.34), 2.4, 14.0)
	for z in [-7.5, 3.0]:
		w.glow(o + Vector3(0, 10.4, z), Color(1.0, 0.62, 0.32), 4.0, 22.0)
	for sx in [-1.0, 1.0]:
		w.torch(o + Vector3(sx * 6.4, 3.0, -16.4))


# ---------------------------------------------------------------- Gras

static func _frei(p: Vector2) -> bool:   # nicht in der Kirche
	var k: = (p - KIRCHE_MITTE).abs()
	return k.x > 17.0 or k.y > 17.5


static func _gras(w: World, felsen: Array):
	var sorten: = ["v_wald_gras1", "v_wald_gras2", "v_hub_gras1", "v_hub_blume1", "v_hub_blume2"]
	var anteil: = [42, 52, 3, 2, 1]
	var gruppen: = {}
	var r: = RandomNumberGenerator.new()
	r.seed = 4711
	var setze: = func(p: Vector3, s: float):
		var zahl: = r.randi() % 100
		var n: = 0
		while zahl >= anteil[n]:
			zahl -= anteil[n]
			n += 1
		var key: = [n, int(floor(p.x / 24.0)), int(floor(p.z / 24.0))]
		if not gruppen.has(key):
			gruppen[key] = []
		var b: = Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, s * r.randf_range(0.8, 1.25), s))
		gruppen[key].append(Transform3D(b, p))

	var dichte: float = [0.55, 1.0, 1.25][Gfx.v("g_plants")]
	var zelle: = 0.92 / sqrt(dichte)
	var z: = Z0 + 26.0
	while z < Z1 - 16.0:
		var x: = X0 + 16.0
		while x < X1 - 16.0:
			var p: = Vector2(x + r.randf_range(0, zelle), z + r.randf_range(0, zelle))
			x += zelle
			var y: = hoehe(p.x, p.y)
			if absf(hoehe(p.x + 0.8, p.y) - y) > 0.6 or absf(hoehe(p.x, p.y + 0.8) - y) > 0.6 or not _frei(p):
				continue
			setze.call(Vector3(p.x, y - 0.04, p.y), r.randf_range(0.75, 1.3))
		z += zelle

	# Gras auf den ebenen Felsdecken, dort wo die Textur Gras zeigt
	var punkte: = _decke(felsen[0])
	for tf in felsen[1]:
		var s: float = tf.basis.x.length()
		for i in mini(int(14.0 * s * s * dichte), 90):
			var e: Array = punkte[r.randi() % punkte.size()]
			var n: Vector3 = (tf.basis * e[1]).normalized()
			var p: Vector3 = tf * e[0]
			if n.y > 0.85 and p.y > hoehe(p.x, p.z) and _frei(Vector2(p.x, p.z)):
				setze.call(p - Vector3(0, 0.05, 0), r.randf_range(0.6, 0.95))

	for key in gruppen:
		Flora.multi(w, Flora.mesh(sorten[key[0]]), gruppen[key], 55.0)


# Punkte auf der Grasfläche des Felsnetzes: [Ort, Normale], nach Fläche gezogen
static func _decke(netz: Mesh) -> Array:
	var a: = netz.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var r: = RandomNumberGenerator.new()
	r.seed = 99
	var out: = []
	for t in range(0, idx.size(), 3):
		var i: = idx[t]
		var j: = idx[t + 1]
		var k: = idx[t + 2]
		var flaeche: = (v[j] - v[i]).cross(v[k] - v[i]).length() * 0.5
		for q in int(flaeche * 6.0 + r.randf()):
			var u: = r.randf()
			var s: = r.randf()
			if u + s > 1.0:
				u = 1.0 - u
				s = 1.0 - s
			var c: Vector2 = uv[i] * (1.0 - u - s) + uv[j] * u + uv[k] * s
			var px: = Vector2i(int(fposmod(c.x, 1.0) * (maske.get_width() - 1)), int(fposmod(c.y, 1.0) * (maske.get_height() - 1)))
			if maske.get_pixelv(px).r > 0.6:
				out.append([v[i] * (1.0 - u - s) + v[j] * u + v[k] * s, (n[i] + n[j] + n[k]).normalized()])
	return out
