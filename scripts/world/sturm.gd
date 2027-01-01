class_name Sturmfeste
# Die Sturmfeste: die Burg des Königs im ewigen Gewitter, hoch über den Wolken.
# Die Türme und Höfe stehen auf schwebenden Felsinseln. Jede Insel ist eine Felsenterrasse
# mit schmalem Sims und steiler Klippe; unter ihr fällt der Fels in die Wolken, dazwischen
# liegen Abgründe. Die Ebenen der Burg (Fuß 0 m, Schmiede 2,5 m, Halle und Kaserne 6 m,
# Wehrgang und Ostwehr 12 m, Thronvorhof 12 m, Thronsaal 18 m, Hochterrasse und Arena 24 m,
# Kanzel 30 m) sind durch Treppen, Brücken und Stege verbunden. Eine Zugbrücke spannt sich über
# den Abgrund, die Wehrstiege ist eine schwebende Steintreppe. Umlaufende Geländer und
# Brüstungen halten die Wege; wer daneben tritt, stürzt in die Tiefe.
#
# Farbe: Sturmblau und Schiefergrau, nasser Fels, hartes Berggras, warme Fackeln als Wegweiser.

const FELS: = "res://assets/models/felsen/felsen.gltf"

const X0: = -104.0
const Z0: = -36.0
const NX: = 216
const NZ: = 262

# Was auf einer Rasterzelle liegt
enum {FREI, PLATTE, TERRASSE, SCHRAEGE, TIEF}

# Böden der Burg: [x0, z0, x1, z1, Höhe]. Unter ihnen bleibt der Fels, damit nichts flimmert.
const PLATTEN: = [
	[-7, -8, 7, 8, 0.0],          # Start am Fuß
	[-3, 8, 3, 24, 0.0],          # Fußweg
	[-3, 19, 10, 27, 0.0],        # Fußweg, Biegung
	[-48, -8, -12, 40, 0.0],      # Südhof
	[8, 30, 19, 46, 2.5],         # Schmiede von Orin
	[19, 20, 24, 50, 6.0],        # Weg zur Burg
	[-70, 44, -24, 110, 6.0],     # Kaserne (Westen)
	[-18, 50, 24, 80, 6.0],       # Große Halle
	[36, 58, 44, 110, 12.0],      # Wehrgang
	[52, 52, 92, 116, 12.0],      # Ostwehr
	[44, 82, 52, 88, 12.0],       # Übergang zur Ostwehr
	[-4, 97, 8, 103, 12.0],       # Brückenlager West
	[24, 97, 36, 103, 12.0],      # Brückenlager Ost
	[-20, 90, -4, 112, 12.0],     # Vorhof des Throns
	[-13, 126, -7, 133, 18.0],    # Landung vor dem Thronsaal
	[44, 49, 50, 71, 12.0],       # Wehrsims
	[-14, 143, -6, 146.4, 24.0],  # Hochterrasse vor dem Thronsaal
	[-82, 65, -68, 80, 6.0],      # Versteck des Deserteurs
	[-60, 24, -48, 40, 0.0],      # Überfluteter Wachkeller
	[-18, 80, -4, 91, 6.0],       # Wetterkammer
]
# Runde Böden: [x, z, Radius, Höhe]. Nach der Arena folgen die schwebenden Nebeninseln.
const KREISE: = [[-10.0, 178.0, 33.5, 24.0], [-42.0, 143.5, 6.0, 30.0],
	[58.0, 135.0, 10.0, 10.0], [36.0, 164.0, 6.0, 32.0], [-64.0, 134.0, 10.0, 12.0],
	[68.0, 28.0, 9.0, 18.0], [-88.0, 168.0, 9.0, 14.0]]
# Freie Felsenterrasse, begehbar: [x0, z0, x1, z1, Höhe]
const TERRASSEN: = [
	[-12, -13, 12, 10, 0.0],
	[-12, 8, -3, 40, 0.0],
	[3, 9, 10, 19, 0.0],
	[-24, 46, -18, 110, 6.0],
]
# Treppenrampen, unter denen der Fels mitsteigt: [x0, z0, x1, z1, y0, y1, Achse]
const SCHRAEGEN: = [
	[10, 20.5, 19, 25.5, 0.0, 6.0, "x"],
	[9.5, 39, 12.5, 50.2, 2.5, 6.0, "z"],
	[-13, 112, -7, 126, 12.0, 18.0, "z"],
	[-13, 133, -7, 143, 18.0, 24.0, "z"],
	[-36, 142, -14, 145, 30.0, 24.0, "x"],
]
# Unter der Zugbrücke liegt der Abgrund; keine Schlucht mehr nötig
const TIEFE: = []
# Der Fels fällt am Inselrand erst als schmaler Sims, dann als steile Klippe in den Abgrund
const ABGRUND: = -44.0

static var _d: = PackedFloat32Array()
static var _art: = PackedByteArray()
static var _weit: = PackedFloat32Array()
static var _h: = PackedFloat32Array()
static var _wer: = PackedInt32Array()
static var _ecken: = PackedVector3Array()
static var _uv: = PackedVector2Array()
static var _idx: = PackedInt32Array()


static func build(w: World):
	# Sturmblau über Schiefer: kaltes Licht, dunkle Wolken, warme Feuer
	w.environment({"top": Color(0.03, 0.042, 0.08), "hor": Color(0.24, 0.29, 0.38), "bottom": Color(0.13, 0.16, 0.21), "amb": Color(0.43, 0.49, 0.6), "amb_e": 1.35, "sat": 0.92,
		"sun": Color(0.76, 0.83, 0.98), "sun_e": 0.95, "sun_rot": Vector3(-0.85, 0.55, 0), "exposure": 1.12, "fog": Color(0.17, 0.2, 0.29), "fog_d": 0.0105, "fog_sky": 0.35, "vol_d": 0.012})
	w.kill_y = -1.2
	w.shadow_reach = 1.4
	w.auto_occluders = false
	w.nav_slope = 36.0
	w.nav_climb = 0.25
	w.env.fog_height = -13.0
	w.env.fog_height_density = 0.09
	var t0: = Time.get_ticks_msec()
	_plan()
	_abstand()
	var t1: = Time.get_ticks_msec()
	_gelaende(w)
	var t2: = Time.get_ticks_msec()
	_gras(w)
	_feste(w)
	_kanzel(w)
	_inseln(w)
	_klippen(w)
	_fluegel(w)
	_weg(w)
	_ferne(w)
	if OS.has_feature("editor"):
		print("Sturm: Plan %d ms, Fels %d ms, Rest %d ms" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
	w.make_weather("rain")
	_gewitter(w)
	# zuletzt, damit die Zufallsfolge der übrigen Requisiten gleich bleibt
	_fundament(w)


# ---------------------------------------------------------------- Raster und Höhenfeld

static func _zelle(x: float, z: float) -> int:
	return clampi(roundi(z - Z0), 0, NZ - 1) * NX + clampi(roundi(x - X0), 0, NX - 1)

static func art(x: float, z: float) -> int:
	return _art[_zelle(x, z)]

static func abstand(x: float, z: float) -> float:
	return _weit[_zelle(x, z)]

# Höhenfeld, stufenlos
static func feld(x: float, z: float) -> float:
	var fx: = clampf(x - X0, 0.0, NX - 1.01)
	var fz: = clampf(z - Z0, 0.0, NZ - 1.01)
	var i: = int(fx)
	var j: = int(fz)
	fx -= i
	fz -= j
	var c: = j * NX + i
	return lerpf(lerpf(_d[c], _d[c + 1], fx), lerpf(_d[c + NX], _d[c + NX + 1], fx), fz)

# Oberfläche des Felsens für Requisiten
static func ort(x: float, z: float, hoch: = 0.0) -> Vector3:
	return Vector3(x, feld(x, z) + hoch, z)


static func _in_rect(x: float, z: float, r: Array) -> bool:
	return x >= r[0] and x <= r[2] and z >= r[1] and z <= r[3]

static func _rect_abstand(x: float, z: float, r: Array) -> float:
	var dx: = maxf(maxf(float(r[0]) - x, 0.0), x - float(r[2]))
	var dz: = maxf(maxf(float(r[1]) - z, 0.0), z - float(r[3]))
	return sqrt(dx * dx + dz * dz)

static func _schraege_y(s: Array, x: float, z: float) -> float:
	if String(s[6]) == "x":
		return lerpf(s[4], s[5], clampf((x - float(s[0])) / (float(s[2]) - float(s[0])), 0.0, 1.0))
	return lerpf(s[4], s[5], clampf((z - float(s[1])) / (float(s[3]) - float(s[1])), 0.0, 1.0))

# Abfall des Felsens neben einer Terrasse: erst ein Sims, dann eine steile Flanke.
# Die Breite schwankt mit dem Ort, damit die Klippen nicht wie geschnitten wirken.
static func _fall(d: float, x: float, z: float) -> float:
	if d <= 0.0:
		return 0.0
	d *= 0.8 + 0.4 * (0.5 + 0.5 * sin(x * 0.19 + sin(z * 0.13) * 2.1) * cos(z * 0.16 + sin(x * 0.09) * 1.7))
	if d <= 0.9:
		return d * 0.4
	return 0.36 + (d - 0.9) * 9.0

static func _fels_hoechste(x: float, z: float) -> float:
	var h: = -60.0
	for r in PLATTEN:
		h = maxf(h, float(r[4]) - _fall(_rect_abstand(x, z, r), x, z))
	for r in TERRASSEN:
		h = maxf(h, float(r[4]) - _fall(_rect_abstand(x, z, r), x, z))
	for k in KREISE:
		h = maxf(h, float(k[3]) - _fall(maxf(0.0, Vector2(x - float(k[0]), z - float(k[1])).length() - float(k[2])), x, z))
	for s in SCHRAEGEN:
		var cx: = clampf(x, s[0], s[2])
		var cz: = clampf(z, s[1], s[3])
		h = maxf(h, _schraege_y(s, cx, cz) - _fall(_rect_abstand(x, z, s), x, z))
	return maxf(h, ABGRUND)

static func _plan():
	_d.resize(NX * NZ)
	_art.resize(NX * NZ)
	for j in NZ:
		for i in NX:
			var x: = X0 + i
			var z: = Z0 + j
			var c: = j * NX + i
			var a: = FREI
			var h: = 0.0
			var hats: = false
			for t in TIEFE:
				if _in_rect(x, z, t):
					a = TIEF
					h = ABGRUND
					hats = true
					break
			if not hats:
				for r in PLATTEN:
					if _in_rect(x, z, r):
						a = PLATTE
						h = float(r[4])
						hats = true
						break
			if not hats:
				for k in KREISE:
					if Vector2(x - float(k[0]), z - float(k[1])).length() <= float(k[2]):
						a = PLATTE
						h = float(k[3])
						hats = true
						break
			if not hats:
				for s in SCHRAEGEN:
					if _in_rect(x, z, s):
						a = SCHRAEGE
						h = _schraege_y(s, x, z)
						hats = true
						break
			if not hats:
				for r in TERRASSEN:
					if _in_rect(x, z, r):
						a = TERRASSE
						h = float(r[4])
						hats = true
						break
			if not hats:
				h = _fels_hoechste(x, z)
			_art[c] = a
			_d[c] = h

# Abstand jeder Zelle zur nächsten belegten (Chamfer, zwei Durchgänge)
static func _abstand():
	_weit.resize(NX * NZ)
	for c in NX * NZ:
		_weit[c] = 999.0 if _art[c] == FREI else 0.0
	for j in range(1, NZ - 1):
		for i in range(1, NX - 1):
			var c: = j * NX + i
			_weit[c] = minf(_weit[c], minf(minf(_weit[c - 1], _weit[c - NX]) + 1.0, minf(_weit[c - NX - 1], _weit[c - NX + 1]) + 1.414))
	for j in range(NZ - 2, 0, -1):
		for i in range(NX - 2, 0, -1):
			var c: = j * NX + i
			_weit[c] = minf(_weit[c], minf(minf(_weit[c + 1], _weit[c + NX]) + 1.0, minf(_weit[c + NX + 1], _weit[c + NX - 1]) + 1.414))


# ---------------------------------------------------------------- Gelände aus dem Fels

# Felsnetz einmal feiner unterteilt; gleiche Orte teilen sich über "zu" eine Normale
static func _vorlage() -> Dictionary:
	var quelle: = Lib.model(FELS)
	var netz: Mesh = quelle.find_children("*", "MeshInstance3D", true, false)[0].mesh
	quelle.free()
	var a: = netz.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var neu: = PackedInt32Array()
	var mitten: = {}
	for t in range(0, idx.size(), 3):
		var m: = [0, 0, 0]
		for k in 3:
			var p: = idx[t + k]
			var q: = idx[t + (k + 1) % 3]
			var key: = Vector2i(mini(p, q), maxi(p, q))
			if not mitten.has(key):
				mitten[key] = v.size()
				v.append((v[p] + v[q]) / 2.0)
				uv.append((uv[p] + uv[q]) / 2.0)
			m[k] = mitten[key]
		neu.append_array([idx[t], m[0], m[2], m[0], idx[t + 1], m[1], m[2], m[1], idx[t + 2], m[0], m[1], m[2]])
	var orte: = {}
	var zu: = PackedInt32Array()
	for i in v.size():
		var key: = Vector3i((v[i] * 500.0).round())
		if not orte.has(key):
			orte[key] = i
		zu.append(orte[key])
	return {"v": v, "uv": uv, "idx": neu, "zu": zu, "stoff": netz.surface_get_material(0)}

static func stoff(basis: Material) -> ShaderMaterial:
	var m: ShaderMaterial = basis.duplicate()
	m.set_shader_parameter("gelaende", 1.0)
	m.set_shader_parameter("gras_ton", Vector3(0.42, 0.48, 0.34))
	m.set_shader_parameter("stein_ton", Vector3(0.4, 0.45, 0.54))
	m.set_shader_parameter("erde_farbe", Lib.tex("ground_alb.jpg"))
	return m

static func _gelaende(w: World):
	var vl: = _vorlage()
	var st: = stoff(vl.stoff)
	var v0: PackedVector3Array = vl.v
	var uv0: PackedVector2Array = vl.uv
	var idx0: PackedInt32Array = vl.idx
	var zu: PackedInt32Array = vl.zu
	_ecken.clear()
	_uv.clear()
	_idx.clear()
	_h.resize(NX * NZ)
	_h.fill(-100.0)
	_wer.resize(NX * NZ)
	_wer.fill(-1)
	var halter: = Node3D.new()
	halter.name = "felsen"
	halter.set_meta("dynamic", true)
	w.deco.add_child(halter)
	var sb: = StaticBody3D.new()
	sb.name = "felsen_kol"
	w.nav.add_child(sb)
	var r: = RandomNumberGenerator.new()
	r.seed = 731
	const RASTER: = 22.0
	for gj in int(NZ / RASTER) + 1:
		for gi in int(NX / RASTER) + 1:
			var m: = Vector2(X0 + (gi + (0.5 if gj % 2 else 0.0)) * RASTER, Z0 + gj * RASTER) + Vector2(r.randf_range(-4, 4), r.randf_range(-4, 4))
			var yaw: = r.randf_range(0, TAU)
			var s: = Vector3(r.randf_range(8.0, 10.5), r.randf_range(6.0, 7.5), r.randf_range(9.0, 11.0))
			if m.x < X0 + 8 or m.x > X0 + NX - 8 or m.y < Z0 + 8 or m.y > Z0 + NZ - 8 or abstand(m.x, m.y) > 20.0:
				continue
			_fels(halter, sb, st, v0, uv0, idx0, zu, m, yaw, s)

static func _fels(halter: Node3D, sb: StaticBody3D, st: Material, v0: PackedVector3Array, uv0: PackedVector2Array, idx0: PackedInt32Array, zu: PackedInt32Array, m: Vector2, yaw: float, s: Vector3):
	var b: = Basis(Vector3.UP, yaw) * Basis.from_scale(s)
	var n: = v0.size()
	var v: = PackedVector3Array()
	v.resize(n)
	var farbe: = PackedColorArray()
	farbe.resize(n)
	for i in n:
		if zu[i] != i:
			v[i] = v[zu[i]]
			farbe[i] = farbe[zu[i]]
			continue
		var l: = v0[i]
		var p: = b * Vector3(l.x - 0.5, 0, l.z - 1.1)
		p.x += m.x
		p.z += m.y
		var c: = _zelle(p.x, p.z)
		var d: = _weit[c]
		var rel: = (l.y - 1.3) * s.y
		match _art[c]:
			PLATTE:
				rel = clampf(rel, -1.25, -0.18)
			TERRASSE:
				rel = clampf(rel, -0.12, 0.0)
			SCHRAEGE:
				rel = clampf(rel, -1.15, -0.38)
			TIEF:
				rel = clampf(rel, -5.0, 0.0)
			_:
				rel = minf(rel, -0.16 + maxf(0.0, minf(d, 3.2) - 1.8) * 0.9)
		p.y = feld(p.x, p.z) + rel
		# Treppen freiräumen: der Fels folgt sonst der Schräge und begräbt die Stufen samt Kollision
		for sc in SCHRAEGEN:
			var mx: = 9.0
			if p.x >= float(sc[0]) - mx and p.x <= float(sc[2]) + mx and p.z >= float(sc[1]) - mx and p.z <= float(sc[3]) + mx:
				var yc: = _schraege_y(sc, clampf(p.x, float(sc[0]), float(sc[2])), clampf(p.z, float(sc[1]), float(sc[3]))) - 2.2
				if p.y > yc:
					p.y = yc
		v[i] = p
		# Trampelerde an den Burgmauern und auf den Terrassen
		farbe[i] = Color(1.0 - smoothstep(0.6, 4.6, d + sin(p.x * 1.3) * cos(p.z * 1.1) * 0.9), 0, 0)
	var nrm: = PackedVector3Array()
	nrm.resize(n)
	var start: = _ecken.size()
	var flach: = PackedVector3Array()
	flach.resize(idx0.size())
	var netz: = PackedInt32Array()
	for t in range(0, idx0.size(), 3):
		var ia: = idx0[t]
		var ib: = idx0[t + 1]
		var ic: = idx0[t + 2]
		var pa: = v[ia]
		var pb: = v[ib]
		var pc: = v[ic]
		flach[t] = pa
		flach[t + 1] = pb
		flach[t + 2] = pc
		netz.append_array([ia, ib, ic])
		var f: = (pc - pa).cross(pb - pa)
		nrm[zu[ia]] += f
		nrm[zu[ib]] += f
		nrm[zu[ic]] += f
		if f.y > 0.02 * f.length():
			_raster_dreieck(pa, pb, pc, f, _idx.size() / 3)
			_idx.append_array([start + ia, start + ib, start + ic])
	for i in n:
		nrm[i] = nrm[zu[i]].normalized()
	_ecken.append_array(v)
	_uv.append_array(uv0)
	var arr: = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uv0
	arr[Mesh.ARRAY_COLOR] = farbe
	arr[Mesh.ARRAY_INDEX] = netz
	var me: = ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi: = MeshInstance3D.new()
	mi.mesh = me
	mi.material_override = st
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halter.add_child(mi)
	var cs: = CollisionShape3D.new()
	var sh: = ConcavePolygonShape3D.new()
	sh.set_faces(flach)
	cs.shape = sh
	sb.add_child(cs)

static func _raster_dreieck(p: Vector3, q: Vector3, s: Vector3, n: Vector3, nr: int):
	var gx: = -n.x / n.y
	var gz: = -n.z / n.y
	var j0: = maxi(ceili(minf(p.z, minf(q.z, s.z)) - Z0), 0)
	var j1: = mini(floori(maxf(p.z, maxf(q.z, s.z)) - Z0), NZ - 1)
	for j in range(j0, j1 + 1):
		var z: = Z0 + j
		var l: = 1e9
		var m: = -1e9
		for k in 3:
			var c: = p if k == 0 else (q if k == 1 else s)
			var d: = q if k == 0 else (s if k == 1 else p)
			if (c.z <= z) != (d.z <= z):
				var x: = c.x + (z - c.z) / (d.z - c.z) * (d.x - c.x)
				l = minf(l, x)
				m = maxf(m, x)
		for i in range(maxi(ceili(l - X0), 0), mini(floori(m - X0), NX - 1) + 1):
			var y: = p.y + gx * (X0 + i - p.x) + gz * (z - p.z)
			var c: = j * NX + i
			if y > _h[c]:
				_h[c] = y
				_wer[c] = nr


# ---------------------------------------------------------------- Bewuchs auf dem Fels

static func _gras(w: World):
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var mb: = maske.get_width() - 1
	var r: = RandomNumberGenerator.new()
	r.seed = 811
	const SORTEN: = ["v_sturm_gras1", "v_sturm_gras2", "v_sturm_gras3", "v_sturm_gras1", "v_sturm_gras3", "v_sturm_gras2"]
	var dicht: int = [1, 3, 5][Gfx.v("g_plants")]
	var fern: = {}
	var nah: = {}
	for j in range(1, NZ - 1, 2):
		for i in range(1, NX - 1, 2):
			var c: = j * NX + i
			if _wer[c] < 0 or _art[c] != FREI:
				continue
			var gx: = (_h[c + 1] - _h[c - 1]) / 2.0
			var gz: = (_h[c + NX] - _h[c - NX]) / 2.0
			if gx * gx + gz * gz > 0.8:
				continue
			var p: = Vector3(X0 + i, _h[c], Z0 + j)
			var t: = _wer[c] * 3
			var va: = _ecken[_idx[t]]
			var vb: = _ecken[_idx[t + 1]]
			var vc: = _ecken[_idx[t + 2]]
			var q: = Geometry3D.get_triangle_barycentric_coords(p, va, vb, vc)
			var u: = _uv[_idx[t]] * q.x + _uv[_idx[t + 1]] * q.y + _uv[_idx[t + 2]] * q.z
			var gruen: = maske.get_pixel(int(fposmod(u.x, 1.0) * mb), int(fposmod(u.y, 1.0) * mb)).r > 0.42
			var menge: = dicht if gruen else (1 if r.randf() < 0.16 else 0)
			for g in menge:
				var dx: = r.randf_range(-0.7, 0.7)
				var dz: = r.randf_range(-0.7, 0.7)
				var sorte: = r.randi() % SORTEN.size()
				var ziel: = fern if g < 2 else nah
				var key: = Vector3i(sorte, floori(p.x / 24.0), floori(p.z / 24.0))
				if not ziel.has(key):
					ziel[key] = []
				var sc: = r.randf_range(0.85, 1.45)
				var b: = Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(sc * 1.2, sc * r.randf_range(0.75, 1.3), sc * 1.2))
				ziel[key].append(Transform3D(b, p + Vector3(dx, gx * dx + gz * dz - 0.08, dz)))
	for key in fern:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), fern[key], 46.0)
	for key in nah:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), nah[key], 20.0)


# ---------------------------------------------------------------- Die Burg: Start, Fußweg, Halle, Arena

static func _feste(w: World):
	# ---- Start am Fuß der Feste
	w.floor_(-7, -8, 7, 8, 0, "cobble_wet", 1.5)
	w.wall(Vector2(-7, -8), Vector2(7, -8), 0, 6, "brick_dark", 0.8, true)
	for x in [-6.9, 6.9]:
		w.wall(Vector2(x, -8), Vector2(x, 8), 0, 1.2, "brick_dark", 0.6)
	w.spawn("s_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("s_fuss", Vector3(-4, 0, 1), "Fuß der Sturmfeste")
	# Brüstung am Rand des Startplateaus: der einzige Weg hinaus führt über die Treppe
	var rand: = [[-12, -13, 12, -13], [12, -13, 12, 10], [12, 10, 10, 10], [10, 10, 10, 20.5],
		[10, 25.5, 10, 27], [10, 27, -3, 27], [-3, 27, -3, 40], [-3, 40, -12, 40], [-12, -13, -12, -8]]
	for s in rand:
		w.balustrade(Vector3(s[0], 0, s[1]), Vector3(s[2], 0, s[3]))
	# Der Fels fällt vor der Feste steil ab: ein paar Felszacken auf dem Sims
	for p in [[-9.5, 5.5, 1.4], [10.0, 4.0, 1.1], [-10.0, -3.0, 1.2], [9.0, -6.0, 1.0]]:
		w.prop("rock%d" % (int(abs(p[0])) % 4), ort(p[0], p[1], -0.9), p[0], Vector3(p[2], p[2] * 0.8, p[2]), false, {"stone": "rock_dark"})

	# ---- Fußweg: der Hang unter der Burg
	w.floor_(-3, 8, 3, 24, 0, "rock", 1.5)
	w.floor_(-3, 19, 10, 27, 0, "rock", 1.5)
	w.stairs(Vector3(10, 0, 23), Vector3(19, 6, 23), 5.0, "rock")
	w.rail(Vector3(10, 0, 20.5), Vector3(19, 6, 20.5))
	w.rail(Vector3(10, 0, 25.5), Vector3(19, 6, 25.5))
	w.enemy("hollow", Vector3(1, 0.1, 16))
	w.torch(Vector3(2.6, 1.6, 9))
	for p in [[-5.5, 12.5, 1.1], [5.5, 10.0, 0.9], [-6.0, 21.0, 1.2], [9.3, 15.0, 1.0], [9.3, 26.0, 1.2]]:
		w.prop("rock%d" % (int(abs(p[0] + p[1])) % 4), ort(p[0], p[1], -0.8), p[1], Vector3(p[2], p[2] * 0.9, p[2]), false, {"stone": "rock_dark"})

	# ---- Weg zur Burg (Höhe 6)
	w.floor_(19, 20, 24, 50, 6, "cobble_wet", 1.0)
	w.wall(Vector2(24, 20), Vector2(24, 50), 6, 3, "brick_dark", 0.8, true)
	w.enemy("dog", Vector3(21, 6.1, 34))
	w.enemy("dog", Vector3(22, 6.1, 37))
	w.enemy("spear", Vector3(21.5, 6.1, 46))
	w.enemy("archer", Vector3(5, 0.1, 25), - PI / 2)
	w.torch(Vector3(23.4, 8.0, 28))
	w.torch(Vector3(23.4, 8.0, 46))
	w.balustrade(Vector3(19, 6, 30), Vector3(19, 6, 50))
	w.balustrade(Vector3(19, 6, 25.5), Vector3(19, 6, 30))
	w.balustrade(Vector3(19, 6, 20), Vector3(24, 6, 20))
	# Blick auf die Feste: Felsnadel am Rand der Insel
	w.prop("rock1", ort(25.2, 32, -1.2), 0.4, Vector3(2.4, 3.4, 2.2), false, {"stone": "rock_dark"})
	w.nature("Pine_3", ort(25.2, 38, -0.3), 1.2)

	# ---- Schmiedehof von Orin (Höhe 2.5)
	w.floor_(8, 30, 19, 46, 2.5, "rock", 1.0)
	w.stairs(Vector3(11, 2.5, 39), Vector3(11, 6, 50.2), 3.0, "rock")
	w.rail(Vector3(9.5, 2.5, 39), Vector3(9.5, 6, 50.2))
	w.rail(Vector3(12.5, 2.5, 39), Vector3(12.5, 6, 50.2))
	Areas._lost(w, "orin", Vector3(11, 2.5, 33), 0.3, ["chest_leather", "belt_king", "pauldron_dark", "arm_upper_leather", "vambrace_dark", "glove_leather", "greave_dark", "boot_dark"], "Fixing_Kneeling", false, "skin")
	w.prop("anvil", Vector3(11.8, 2.5, 34), 0.3, Vector3.ONE, true)
	w.brazier(Vector3(9.2, 2.5, 33))
	w.chest("s_meisterring", Vector3(17, 2.5, 31.5), 0.0, "ring", "lastring", "Ochsenband (Talisman)")
	w.balustrade(Vector3(8, 2.5, 30), Vector3(8, 2.5, 46))
	w.balustrade(Vector3(8, 2.5, 30), Vector3(19, 2.5, 30))
	w.balustrade(Vector3(12.5, 2.5, 46), Vector3(19, 2.5, 46))
	# Der Rand der Schmiedeinsel: Geröll am Sims
	for p in [[7.2, 34, 1.0], [7.2, 42, 1.3]]:
		w.prop("rock%d" % (int(p[1]) % 4), ort(p[0], p[1], -0.7), p[0], Vector3(p[2], p[2] * 0.85, p[2]), false, {"stone": "rock_dark"})

	# ---- Große Halle (Höhe 6)
	w.floor_(-18, 50, 24, 80, 6, "cobble_wet", 1.2)
	w.wall(Vector2(-18, 50), Vector2(9, 50), 6, 2.0, "brick_dark", 0.8, true)
	w.wall(Vector2(13, 50), Vector2(19, 50), 6, 2.0, "brick_dark", 0.8, true)
	w.side(false, -18, 50, 80, [[62.0, 68.0]], 7.0, "brick_dark", 6.0, 1.0)
	w.wall(Vector2(-18, 80), Vector2(24, 80), 6, 7, "brick_dark", 1.0, true)
	w.wall(Vector2(24, 50), Vector2(24, 61.5), 6, 6, "brick_dark")
	w.wall(Vector2(24, 66.5), Vector2(24, 80), 6, 6, "brick_dark")
	for p in [Vector3(-9, 6, 58), Vector3(-9, 6, 72), Vector3(8, 6, 58), Vector3(8, 6, 72)]:
		w.prop("pillar_broken", p, w.rf(0, TAU), Vector3.ONE * 1.1, true)
	w.prop("statue_knight", Vector3(0, 6, 78), PI, Vector3.ONE * 1.8, true)
	w.enemy("knight", Vector3(-2, 6.1, 68))
	w.enemy("gargoyle", Vector3(-13, 6.1, 75), 2.4)
	w.enemy("cultist", Vector3(16, 6.1, 68))
	w.enemy("hollow", Vector3(-12, 6.1, 55), 0.8)
	w.enemy("hollow", Vector3(12, 6.1, 56), -0.8)
	w.chest("s_scherbe", Vector3(-16, 6, 78), 0.8, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.item("s_glut1", Vector3(-16, 6, 52), "glut", 3, "Glutsteine x3")
	w.brazier(Vector3(-5, 6, 77))
	w.brazier(Vector3(5, 6, 77))
	w.brazier(Vector3(20, 6, 52))
	w.brazier(Vector3(20, 6, 78))
	w.edge_dress(-17, 51, 23, 79, 6, 5.0, ["barrel_large", "crates_stacked", "box_large", "keg", "rubble_half"], [Rect2(-3, 49, 6, 10), Rect2(20, 60, 5, 12), Rect2(8, 70, 8, 10)])
	w.litter(-17, 51, 23, 79, 6, 90, "stone", [Rect2(-3, 49, 6, 10), Rect2(20, 60, 5, 12)])
	w.litter(-17, 51, 23, 79, 6, 20, "wood")

	# ---- Wehrgang (Höhe 12): die Wehrstiege ist eine schwebende Steintreppe über dem Abgrund
	w.stairs(Vector3(24, 6, 64), Vector3(36, 12, 64), 4.6, "stone")
	w.rail(Vector3(24, 6, 61.7), Vector3(36, 12, 61.7))
	w.rail(Vector3(24, 6, 66.3), Vector3(36, 12, 66.3))
	w.floor_(36, 58, 44, 110, 12, "cobble_wet", 1.0)
	w.side(false, 44, 58, 110, [[82.0, 88.0]], 1.6, "brick_dark", 12.0, 0.6)
	w.wall(Vector2(36, 58), Vector2(36, 61.5), 12, 1.6, "brick_dark", 0.6, true)
	w.wall(Vector2(36, 66.5), Vector2(36, 96), 12, 1.6, "brick_dark", 0.6, true)
	w.wall(Vector2(36, 96), Vector2(36, 97), 12, 2.4, "brick_dark", 0.6)
	w.wall(Vector2(36, 103), Vector2(36, 110), 12, 2.4, "brick_dark", 0.6)
	w.wall(Vector2(36, 58), Vector2(44, 58), 12, 1.6, "brick_dark", 0.6, true)
	w.wall(Vector2(36, 110), Vector2(44, 110), 12, 5, "brick_dark")
	w.box(Vector3(40, 17, 114), Vector3(10, 34, 8), "brick_dark", Vector3.ZERO, false)
	w.enemy("archer", Vector3(40, 12.1, 90))
	w.enemy("spear", Vector3(40, 12.1, 76))
	w.enemy("assassin", Vector3(42, 12.1, 94))
	w.item("s_tropfen", Vector3(42, 12, 60), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.bonfire("s_wall", Vector3(40, 12, 106), "Wehrgang im Regen")
	for z in [70.0, 86.0, 100.0]:
		w.torch(Vector3(43.3, 13.8, z))
	w.litter(37, 60, 43, 108, 12, 30, "stone")

	# ---- Brücke über die Schlucht
	w.floor_(-4, 97, 8, 103, 12, "cobble_wet", 1.0)
	w.floor_(24, 97, 36, 103, 12, "cobble_wet", 1.0)
	for z in [97.0, 103.0]:
		w.balustrade(Vector3(-4, 12, z), Vector3(8, 12, z))
		w.balustrade(Vector3(24, 12, z), Vector3(36, 12, z))
	w.enemy("gargoyle", Vector3(30, 12.1, 100), PI / 2)
	w.enemy("knight", Vector3(5, 12.1, 100), PI / 2)

	# ---- Vorhof des Throns (Höhe 12)
	w.floor_(-20, 90, -4, 112, 12, "cobble_wet", 1.2)
	w.wall(Vector2(-20, 90), Vector2(-4, 90), 12, 4, "brick_dark", 0.8, true)
	w.wall(Vector2(-20, 90), Vector2(-20, 112), 12, 5, "brick_dark")
	w.wall(Vector2(-4, 90), Vector2(-4, 96.8), 12, 3, "brick_dark")
	w.wall(Vector2(-4, 103.2), Vector2(-4, 112), 12, 3, "brick_dark")
	w.wall(Vector2(-20, 112), Vector2(-13, 112), 12, 6, "brick_dark")
	w.wall(Vector2(-7, 112), Vector2(-4, 112), 12, 6, "brick_dark")
	w.bonfire("s_thron", Vector3(-15, 12, 100), "Vorhof des Throns")
	w.enemy("cultist", Vector3(-9, 12.1, 108))
	w.item("s_runes1", Vector3(-18, 12, 92), "runes", 5000, "Verlorene Seele (5000 Runen)")
	w.prop("statue_angel", Vector3(-17, 12, 110), PI, Vector3.ONE * 1.3, true)
	w.edge_dress(-19, 91, -5, 111, 12, 5.0, ["barrel_large", "crates_stacked", "rubble_half", "box_large"], [Rect2(-11, 88, 6, 10)])
	w.litter(-19, 91, -5, 111, 12, 50, "stone", [Rect2(-11, 88, 6, 10)])

	# ---- Landung vor dem Thronsaal (Höhe 18)
	w.stairs(Vector3(-10, 12, 112), Vector3(-10, 18, 126), 6.0, "stone")
	w.rail(Vector3(-13.0, 12, 112), Vector3(-13.0, 18, 126))
	w.rail(Vector3(-7.0, 12, 112), Vector3(-7.0, 18, 126))
	w.floor_(-13, 126, -7, 133, 18, "cobble_wet", 1.0)
	w.balustrade(Vector3(-13, 18, 126), Vector3(-13, 18, 133))
	w.balustrade(Vector3(-7, 18, 126), Vector3(-7, 18, 133))
	w.litter(-12, 126, -8, 133, 18, 20, "stone")

	# ---- Hochterrasse vor dem Thronsaal (Höhe 24)
	w.stairs(Vector3(-10, 18, 133), Vector3(-10, 24, 143), 6.0, "stone")
	w.rail(Vector3(-13.0, 18, 133), Vector3(-13.0, 24, 143))
	w.rail(Vector3(-7.0, 18, 133), Vector3(-7.0, 24, 143))
	w.floor_(-14, 143, -6, 146.4, 24, "cobble_wet", 1.0)
	w.balustrade(Vector3(-14, 24, 143), Vector3(-13, 24, 143))
	w.balustrade(Vector3(-7, 24, 143), Vector3(-6, 24, 143))
	w.balustrade(Vector3(-6, 24, 143), Vector3(-6, 24, 145.2))
	w.balustrade(Vector3(-14, 24, 145), Vector3(-14, 24, 145.2))
	w.litter(-13, 143.4, -7, 146, 24, 20, "stone")
	w.brazier(Vector3(-12.8, 24, 145.6))
	w.brazier(Vector3(-7.2, 24, 145.6))

	# ---- Thronsaal und Arena (Höhe 24), hoch über dem Wolkenmeer
	var c = Vector3(-10, 24, 178)
	w.arena(c, 31.0, 145.6, {"mat": "brick_dark", "floor": "cobble_wet", "h": 16.0, "door": 8.0, "deco": "throne"})
	# Felszacken rings um die Arena als Krone der Feste
	for i in 16:
		var a = i * TAU / 16 + TAU / 32
		if abs(angle_difference(a, PI)) > 0.5:
			w.prop("spire_small", ort(c.x + sin(a) * 34.6, c.z + cos(a) * 34.6, -1.4), a, Vector3.ONE * 1.4)
	for i in 10:
		var a = i * TAU / 10 + 0.3
		if abs(angle_difference(a, PI)) > 0.7:
			w.prop("rock%d" % (i % 4), ort(c.x + sin(a) * 35.2, c.z + cos(a) * 35.2, -1.2), a, Vector3(w.rf(2.0, 3.2), w.rf(1.6, 2.8), w.rf(1.2, 2.6)), false, {"stone": "rock_dark"})
	w.prop("throne", c + Vector3(0, 0, 24), PI, Vector3.ONE * 2.2, true)
	for x in [-5.0, 5.0]:
		w.prop("statue_angel", c + Vector3(x, 0, 25), PI, Vector3.ONE * 1.4, true)
	for a in [0.55, -0.55, 1.9, -1.9, 1.2, -1.2]:
		w.brazier(c + Vector3(sin(a), 0, cos(a)) * 29.0)
	for i in 36:
		var a = w.rf(0, TAU)
		w.prop("rubble", c + Vector3(sin(a), 0, cos(a)) * w.rf(22, 29), w.rf(0, TAU), Vector3.ONE * w.rf(0.25, 0.7))
	w.fog(Vector3(-10, 24, 146.6), 8.0, "koenig", c + Vector3(0, 0.1, 10), c, 30.6)
	_liora(w, c + Vector3(0, 0, 16))


# Hauptweg: Bannerrätsel öffnet die Wehrtreppe, Winde auf der Ostwehr senkt die Brücke
static func _weg(w: World):
	var b1 = ["s_wall", "s_thron"]
	w.barrier("st_wehr", Vector3(24.4, 6, 64), PI / 2, 5.2, 5.8, "gitter", b1)
	w.banner_puzzle("st_wehr", [Vector3(8, 6, 76.5), Vector3(13, 6, 76.5), Vector3(18, 6, 76.5)], [true, false, true],
		["Westbanner", "Mittelbanner", "Ostbanner"], "Die Wachen erkennen das Zeichen. Das Wehrtor zur Treppe fährt in den Boden.", b1)
	w.locked_hint("st_wehr", Vector3(22.8, 6, 64), "Wehrtor untersuchen", "Das Wehrtor gehorcht nur den Bannern an der Nordmauer. Die richtige Stellung kennt der Befehl in der Kaserne, westlich.", b1)
	w.tablet(Vector3(3.0, 6, 75.5), PI, "Signaltafel der Wache", ["Drei Banner, drei Winden. Die falsche Stellung hält das Wehrtor zu.", "Der Befehl des Hauptmanns hängt in der Kaserne im Westen."])
	w.tablet(Vector3(-60, 6, 61), PI, "Befehl des Hauptmanns", ["Wer die Wehrtreppe öffnet, hisst die Banner im Westen und im Osten.", "Das mittlere bleibt unten. Der König will seine Sonne sehen."])
	var b2 = ["s_thron"]
	w.drawbridge("st_bruecke", Vector3(8, 12, 100), Vector3(24, 12, 100), 6.0, b2)
	w.lever("st_bruecke", Vector3(88, 12, 70), "Jenseits des Wehrgangs senkt sich donnernd die Brücke zum Thron.", "Brückenwinde drehen", "winde", b2)
	w.locked_hint("st_bruecke", Vector3(26, 12, 100), "Zur Brücke spähen", "Die Brücke ist hochgezogen. Ihre Ketten führen zur Ostwehr.", b2)
	w.hint(Vector3(30, 12, 100), 6.0, "Die Brücke ist oben. Die Winde steht auf der Ostwehr, hinter dem Wehrgang.")


# ---------------------------------------------------------------- Südhof, Kaserne, Ostwehr

static func _fluegel(w: World):
	for p in [Vector3(36, 13, 96.5), Vector3(36, 13, 103.6), Vector3(-6.2, 19, 132.8), Vector3(-13.8, 19, 132.8)]:
		w.blocker(p, Vector3(0.6 if p.y < 15 else 1.8, 2.0, 1.2 if p.y < 15 else 0.4))
	# ---- Südhof (unterhalb des Tores), Höhe 0
	w.floor_(-12, -4, -7, 2, 0.0, "rock", 1.2)
	w.balustrade(Vector3(-12, 0, -4), Vector3(-7, 0, -4))
	w.balustrade(Vector3(-12, 0, 2), Vector3(-7, 0, 2))
	w.district(-48, -8, -12, 40, {"e": [[-4.0, 2.0]], "w": [[30.0, 34.0]]}, 5.0, "brick_dark", "cobble_wet", 0.0)
	w.haus(-48, 14, -39, 26, 6.0, "e", [["gut"]])
	w.ruin(Vector3(-22, 0, 28), 11, 9, [["gut", 0, 0, 1.2]])
	w.prop("wreck_siege", Vector3(-30, 0, 8), 0.8, Vector3.ONE, true)
	w.prop("wreck_siege", Vector3(-38, 0, 34), 2.4, Vector3.ONE, true)
	w.prop("cart_burnt", Vector3(-19, 0, 12), 1.0, Vector3.ONE, true)
	for p in [Vector3(-16, 0, -5), Vector3(-44, 0, -4), Vector3(-44, 0, 36), Vector3(-16, 0, 36), Vector3(-30, 0, 20)]:
		w.brazier(p)
	w.edge_dress(-48, -8, -12, 40, 0, 4.0, ["barrel_large", "crates_stacked", "box_large", "keg", "rubble_half"], [Rect2(-18, -6, 8, 10), Rect2(-49, 28.5, 6, 7)])
	w.litter(-47, -7, -13, 39, 0, 130, "stone")
	w.litter(-47, -7, -13, 39, 0, 30, "wood")
	for i in 8:
		w.banner(Vector3(-47.4, 3.5, -4.0 + i * 5.5), PI / 2, "banner_shield_red", 0.9)
	w.enemy("knight", Vector3(-34, 0.1, 18), PI / 2)
	w.enemy("hollow", Vector3(-24, 0.1, 4), PI / 2)
	w.enemy("archer", Vector3(-44, 0.1, 30), PI)
	w.enemy("dog", Vector3(-30, 0.1, 32), PI)
	w.item("s_glut2", Vector3(-45, 0, 38), "glut", 3, "Glutsteine x3")
	# Felsrand um den Hof: Geröll und Felszacken am Sims
	for p in [[-49.2, 4, 1.5], [-49.2, 26, 1.2], [-30, -9.0, 1.3], [-44, 40.8, 1.4]]:
		w.prop("rock%d" % (int(abs(p[0] + p[1])) % 4), ort(p[0], p[1], -0.9), p[0], Vector3(p[2], p[2] * 0.9, p[2]), false, {"stone": "rock_dark"})

	# ---- Kaserne (West, Höhe 6)
	w.floor_(-24, 62, -18, 68, 6.0, "cobble_wet", 1.0)
	w.balustrade(Vector3(-24, 6, 62), Vector3(-18, 6, 62))
	w.balustrade(Vector3(-24, 6, 68), Vector3(-18, 6, 68))
	w.district(-70, 44, -24, 110, {"e": [[62.0, 68.0]], "w": [[70.5, 74.5]]}, 6.0, "brick_dark", "cobble_wet", 6.0)
	# Der schmale Felssteg zwischen Kaserne und Halle bekommt an den Enden Brüstungen
	w.wall(Vector2(-24, 46), Vector2(-18, 46), 6, 1.6, "brick_dark", 0.7)
	w.wall(Vector2(-24, 110), Vector2(-18, 110), 6, 1.6, "brick_dark", 0.7)
	# Waffenkammer und Schlafsaal
	w.side(true, 66, -70, -50, [[-61.0, -57.0]], 4.5, "brick_dark", 6.0, 0.7)
	w.side(false, -50, 44, 66, [[53.0, 57.0]], 4.5, "brick_dark", 6.0, 0.7)
	for i in 5:
		for x in [-67.0, -54.0]:
			w.dungeon("bed_floor", Vector3(x, 6, 47.5 + i * 4.0), PI / 2, 0.55, 0.0)
	w.dungeon("table_long_decorated_A", Vector3(-60.5, 6, 55), PI / 2, 0.7, 1.0)
	w.glow(Vector3(-60.5, 9, 55), Color(1.0, 0.62, 0.3), 1.6, 10.0)
	w.side(true, 90, -70, -52, [[-63.0, -59.0]], 4.5, "brick_dark", 6.0, 0.7)
	for i in 7:
		var x = -68.0 + i * 2.6
		w.dungeon("shelf_large", Vector3(x, 7.2, 109.2), PI, 0.55)
		w.prop(["w_longsword", "w_spear", "w_axe", "w_greatsword", "w_maul", "w_claymore", "w_greataxe"][i], Vector3(x, 7.2, 108.3), 0.0)
	w.chest("s_arsenal", Vector3(-67, 6, 106), PI / 2, "glut", 4, "Glutsteine x4")
	for p in [Vector3(-40, 6, 56), Vector3(-40, 6, 74), Vector3(-40, 6, 92)]:
		w.prop("pillar_broken", p, w.rf(0, TAU), Vector3.ONE, true)
	w.ruin(Vector3(-33, 6, 100), 11, 9, [["turm", -2.6, 0, 1.3], ["huette", 3.2, 0, 1.3]])
	w.prop("wreck_siege", Vector3(-36, 6, 48), 0.2, Vector3.ONE, true)
	w.prop("gallows", Vector3(-58, 6, 78), PI / 2, Vector3.ONE, true)
	for p in [Vector3(-48, 6, 70), Vector3(-28, 6, 82), Vector3(-48, 6, 96), Vector3(-28, 6, 52), Vector3(-66, 6, 70)]:
		w.brazier(p)
	for i in 9:
		w.banner(Vector3(-69.4, 9.5, 48.0 + i * 7.0), PI / 2, "banner_red" if i % 2 == 0 else "banner_blue", 1.0)
	w.edge_dress(-70, 44, -24, 110, 6, 4.0, ["barrel_large", "crates_stacked", "box_stacked", "barrel_small_stack"], [Rect2(-30, 58, 8, 14)])
	w.litter(-69, 45, -25, 109, 6, 150, "stone")
	w.litter(-69, 45, -25, 109, 6, 30, "wood")
	w.enemy("knight", Vector3(-42, 6.1, 64), PI / 2)
	w.enemy("spear", Vector3(-58, 6.1, 72), PI / 2)
	w.enemy("assassin", Vector3(-60, 6.1, 60), 0.0)
	w.enemy("brute", Vector3(-44, 6.1, 84), PI / 2)
	w.enemy("gargoyle", Vector3(-62, 6.1, 100), PI)
	w.enemy("archer", Vector3(-30, 6.1, 72), PI / 2)
	w.npc("ruprecht", Vector3(-27, 6, 47), 0.6)

	# ---- Ostwehr (Höhe 12)
	w.floor_(44, 82, 52, 88, 12.0, "cobble_wet", 1.0)
	w.balustrade(Vector3(44, 12, 82), Vector3(52, 12, 82))
	w.balustrade(Vector3(44, 12, 88), Vector3(52, 12, 88))
	w.district(52, 52, 92, 116, {"w": [[82.0, 88.0]]}, 4.0, "brick_dark", "cobble_wet", 12.0)
	for p in [Vector3(58, 12, 58), Vector3(86, 12, 58), Vector3(58, 12, 110), Vector3(86, 12, 110)]:
		w.box(p + Vector3(0, 3.5, 0), Vector3(5, 7, 5), "brick_dark")
		for k in 4:
			w.deco_box(p + Vector3((k % 2) * 3.6 - 1.8, 7.4, (k / 2) * 3.6 - 1.8), Vector3(1.2, 0.9, 1.2), "brick_dark")
		w.torch(p + Vector3(0, 8.4, 0))
	w.prop("statue_angel", Vector3(72, 12, 84), -PI / 2, Vector3.ONE * 2.0, true)
	for i in 10:
		var a = i * TAU / 10
		w.prop("pillar_broken" if i % 2 == 0 else "pillar", Vector3(72 + sin(a) * 13, 12, 84 + cos(a) * 16), a, Vector3.ONE, true)
	w.prop("wreck_siege", Vector3(68, 12, 64), 1.6, Vector3.ONE, true)
	w.prop("wreck_siege", Vector3(80, 12, 102), -0.6, Vector3.ONE, true)
	w.edge_dress(52, 52, 92, 116, 12, 4.0, ["barrel_large", "crates_stacked", "box_large", "rubble_half"], [Rect2(50, 78, 10, 14)])
	w.litter(53, 53, 91, 115, 12, 130, "stone")
	w.enemy("gargoyle", Vector3(84, 12.1, 72), -PI / 2)
	w.enemy("knight", Vector3(76, 12.1, 94), -PI / 2)
	w.enemy("cultist", Vector3(84, 12.1, 90), -PI / 2)
	w.enemy("spear", Vector3(64, 12.1, 74), -PI / 2)
	w.chest("s_scherbe2", Vector3(89, 12, 84), -PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.item("s_runes2", Vector3(72, 12, 112), "runes", 6000, "Verlorene Seele (6000 Runen)")
	w.litter(-17, 51, 23, 79, 6, 70, "stone")


# Liora schläft vor dem Thron, über ihr glüht ihr angehaltener Atem.
static func _liora(w: World, pos: Vector3):
	w.prop("child_bed", pos, 0.0, Vector3.ONE, true)
	var r = w.figure(pos + Vector3(0, 0.6, 0.52), 0.0, Stage.CHILD, "Idle", {"cloth": "cloth_white", "cloth_red": "cloth_white", "fur_white": "fur"}, "skin", true, "", 0.6)
	r.rotation = Vector3(-PI / 2.0, 0, 0)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.22)
	l.light_energy = 1.6
	l.omni_range = 5.0
	l.position = pos + Vector3(0, 1.3, 0)
	l.set_script(load("res://scripts/flicker.gd"))
	w.add_child(l)


# ---------------------------------------------------------------- Schwebende Inseln

# Geschlossener Felsunterbau unter der oberen Burg (Landung, Hochterrasse, Arena).
# Ohne Kollision: er schließt nur die Lücken und angeschnittenen Kanten der Felsinsel,
# die Laufwege und die Sperrpunkte bleiben unverändert.
static func _fundament(w: World):
	# Felszylinder unter der runden Arena bis unter das Wolkenmeer. Er reicht 1,8 m über
	# den Bodenrand hinaus und deckt den unruhigen Felsrand rund um die Arena ab.
	var drum = MeshInstance3D.new()
	var zyl = CylinderMesh.new()
	zyl.top_radius = 34.8
	zyl.bottom_radius = 26.0
	zyl.height = 42.0
	zyl.radial_segments = 64
	drum.mesh = zyl
	drum.material_override = Lib.world("rock_dark")
	w.deco.add_child(drum)
	drum.position = Vector3(-10.0, 23.7 - 21.0, 178.0)
	# Felsblöcke unter der Hochterrasse (Höhe 24) und der Landung (Höhe 18)
	w.box(Vector3(-10.0, 18.1, 145.5), Vector3(9.0, 11.0, 5.0), "rock_dark", Vector3.ZERO, false)
	w.box(Vector3(-10.0, 12.8, 129.5), Vector3(7.0, 10.0, 8.0), "rock_dark", Vector3.ZERO, false)


# Schwebende Kanzel: hohe Warte über dem Thronsaal, Treppe vom Hochterrasse aus
static func _kanzel(w: World):
	var c = Vector3(-42, 30, 143.5)
	w.floor_(-47.5, 140.7, -36.0, 146.3, 30.0, "cobble_wet", 1.0)
	w.stairs(Vector3(-14, 24, 143.5), Vector3(-36, 30, 143.5), 3.0, "stone")
	w.rail(Vector3(-14, 24, 142.0), Vector3(-36, 30, 142.0))
	w.rail(Vector3(-14, 24, 145.0), Vector3(-36, 30, 145.0))
	for i in 8:
		var a0 = i * TAU / 8.0
		var a1 = (i + 1) * TAU / 8.0
		if abs(angle_difference((a0 + a1) / 2.0, PI / 2.0)) < 0.5:
			continue
		w.balustrade(Vector3(c.x + sin(a0) * 5.6, 30, c.z + cos(a0) * 5.6), Vector3(c.x + sin(a1) * 5.6, 30, c.z + cos(a1) * 5.6))
	w.chest("s_kanzel", Vector3(-44.5, 30, 144.6), 0.6, "runes", 4000, "Verlorene Seele (4000 Runen)")
	w.brazier(Vector3(-44.0, 30, 141.2))
	w.glow(Vector3(-42, 32, 143.5), Color(0.65, 0.8, 1.0), 1.8, 12.0)
	w.prop("statue_angel", Vector3(-46.0, 30, 143.5), PI / 2, Vector3.ONE * 0.9, true)
	w.nature("Pine_2", ort(-39.2, 140.9), 0.7)
	w.tablet(Vector3(-38.2, 30, 145.2), - PI / 2, "Kanzel der Wetterwarte", ["»Von hier oben sieht man die Feste schweben wie einen Stein auf dem Wasser.«", "»Wer den Sturm zählt, vergisst das Land darunter.«"])


# Schwebende Nebeninseln rund um die Feste: Ruine, Leuchtfeuer, Baumbestand, Zacken
static func _inseln(w: World):
	for e in [[58, 135, 10, 10, "ruine"], [36, 164, 6, 32, "leuchte"], [-64, 134, 10, 12, "baeume"], [68, 28, 9, 18, "baeume"], [-88, 168, 9, 14, "zacken"]]:
		var x: = float(e[0])
		var z: = float(e[1])
		var rad: = float(e[2])
		var h: = float(e[3])
		match String(e[4]):
			"ruine":
				w.ruin(Vector3(x - 1.0, h, z), 6.0, 5.0, [["turm", 0, 0, 1.1]])
				for i in 5:
					var a = i * TAU / 5 + 0.4
					w.nature("Pine_%d" % [1, 3, 5][i % 3], ort(x + sin(a) * (rad - 2.4), z + cos(a) * (rad - 2.4)), w.rf(0.8, 1.1))
			"leuchte":
				w.prop("spire_big", ort(x, z, -1.0), 0.3, Vector3.ONE * 1.8)
				w.brazier(ort(x + 1.6, z + 1.2))
				w.glow(ort(x, z, 5.0), Color(0.6, 0.78, 1.0), 2.4, 16.0)
			"baeume":
				for i in 6:
					var a = i * TAU / 6 + 0.7
					var d = rad * (0.35 + 0.35 * (i % 2))
					w.nature("Pine_%d" % [1, 3, 5][i % 3], ort(x + sin(a) * d, z + cos(a) * d), w.rf(0.85, 1.3))
				w.prop("rock%d" % (int(abs(x)) % 4), ort(x - rad * 0.25, z - rad * 0.2, -0.6), 0.4, Vector3(1.6, 1.8, 1.6), false, {"stone": "rock_dark"})
			"zacken":
				w.prop("spire_small", ort(x, z, -1.0), 0.2, Vector3.ONE * 2.2)
				w.prop("rock%d" % (int(abs(x)) % 4), ort(x + 3.0, z - 2.0, -0.5), 1.1, Vector3(1.4, 2.0, 1.4), false, {"stone": "rock_dark"})


# Große Felsbrocken an den Inselrändern, damit die Klippen wie gewachsener Fels wirken
static func _klippen(w: World):
	var nr = RandomNumberGenerator.new()
	nr.seed = 907
	var punkte: = [[-13.4, -9], [13.4, -11], [13.4, 2], [10.8, 13], [-13.4, 6], [-13.4, 24], [-5, 41.4], [10.6, 29],
		[-70.8, 60], [-70.8, 88], [-50, 43.2], [-30, 43.2], [-22, 111.4], [-40, 111.4],
		[25.8, 35], [25.8, 46], [45, 57.2], [45, 105], [35.2, 70], [35.2, 75],
		[93.4, 62], [93.4, 90], [93.4, 108], [60, 51.2], [78, 51.2], [60, 117.4], [78, 117.4],
		[-4, 113.2], [-2.5, 89], [8.4, 96], [8.4, 105], [23.6, 96], [23.6, 105],
		[-14.6, 138], [-5.4, 139], [23, 168], [-43, 186], [-44, 170], [22, 195], [-43, 161], [-10, 213],
		[-49, 139], [-35, 141]]
	for i in punkte.size():
		var p = punkte[i]
		w.prop("rock%d" % (i % 4), ort(p[0], p[1], -1.7), nr.randf_range(0, TAU), Vector3(nr.randf_range(2.2, 3.4), nr.randf_range(2.6, 4.2), nr.randf_range(2.2, 3.4)), false, {"stone": "rock_dark"})


# ---------------------------------------------------------------- Ferne, Wolkenmeer und Gewitter

static func _ferne(w: World):
	# Unter den Inseln liegt ein weites Wolkenmeer; die Klippen enden darin
	w.cloud_sea(Vector3(0, 0, 110), -14.0, Color(0.33, 0.37, 0.47, 0.76), Color(0.1, 0.12, 0.18), 0.0, 620, 460)
	# Ferne schwebende Inseln im Sturm
	var r = RandomNumberGenerator.new()
	r.seed = 177
	for i in 14:
		var a = i * TAU / 14 + r.randf_range(-0.18, 0.18)
		var d = r.randf_range(95, 190)
		var h = r.randf_range(-4.0, 26.0)
		var sz = Vector3(r.randf_range(8, 16), 0, r.randf_range(8, 16))
		w.prop("rock%d" % (i % 4), Vector3(cos(a) * d, h - 12.0, 100 + sin(a) * d), r.randf_range(0, TAU), Vector3(sz.x, r.randf_range(24, 46), sz.z), false, {"stone": "rock_dark"})
		if i % 3 == 0:
			w.prop("spire_big" if i % 2 == 0 else "spire_small", Vector3(cos(a) * d, h + 3.0, 100 + sin(a) * d), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(1.8, 3.2))
	# Schwebende Felsbrocken im Abgrund zwischen den Inseln
	for i in 26:
		for versuch in 10:
			var x = r.randf_range(X0 + 12, X0 + NX - 12)
			var z = r.randf_range(Z0 + 12, Z0 + NZ - 12)
			if abstand(x, z) < 9.0:
				continue
			w.prop("rock%d" % (i % 4), Vector3(x, r.randf_range(-9.0, 34.0), z), r.randf_range(0, TAU), Vector3(r.randf_range(1.0, 2.8), r.randf_range(1.4, 3.6), r.randf_range(1.0, 2.8)), false, {"stone": "rock_dark"})
			break
	# Der Hauptturm der Feste als Wahrzeichen hinter dem Thron
	w.prop("spire_big", Vector3(-10, 8, 216), 0.3, Vector3.ONE * 2.6)


static func _gewitter(w: World):
	var t = Timer.new()
	t.wait_time = 7.0
	t.autostart = true
	w.add_child(t)
	t.timeout.connect( func():
		if G.main == null or G.main.player == null or randf() < 0.35:
			return
		var p = G.main.player.global_position + Vector3(randf_range(-60, 60), -20, randf_range(25, 80))
		Fx.bolt(w, p + Vector3(0, 70, 0), p)
		A.play("thunder-1", -8, randf_range(0.7, 1.0)))
