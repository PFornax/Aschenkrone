class_name Testland
# Testgegend „Grünland“ (nur zum Ausprobieren, nicht Teil der Geschichte).
# Offene, grüne Wiese im Tageslicht, aber nicht flach: Startkuppe im Süden, weite Wiese in der Mitte,
# Senke im Westen, Kirchterrasse im Osten, Hochwiese im Nordwesten und der Gipfel mit dem großen Baum
# im Norden. Das Gelände entsteht wie in friedhof.gd und vorstadt.gd aus dem Felsmodell
# assets/models/felsen: groß gezogen und über ein Höhenfeld gebogen. Keine flache Platte darunter.
#
# Aufbau: WEGE, PLAETZE und HOEHEN beschreiben das Höhenfeld. Auf einem 1-m-Raster steht, was wo liegt:
# WEG/PLATZ (begehbar), FREI (Fels) oder ZONE (Fels hält Abstand, für die Kirche).
# Erreichbar über das Entwicklermenü oder den Level-Editor.

const FELS: = "res://assets/models/felsen/felsen.gltf"
const KIRCHE: = "res://assets/kirche/Duesterkirche_26663.glb"
const TIEFE: = -26.0

const X0: = -70.0
const Z0: = -45.0
const NX: = 140
const NZ: = 210

enum {FREI, WEG, PLATZ, ZONE}

# [Breite, Belag, [[x, z, Höhe], ...]] — Trampelpfade aus Erde
const WEGE: = {
	"start": [4.2, "ground", [[0, -6, 3.0], [0, 1, 2.8], [0, 12, 3.2], [0, 24, 3.9], [0, 38, 4.6], [0, 46, 4.8]]],
	"ost": [4.2, "ground", [[0, 46, 4.8], [10, 56, 5.0], [19, 64, 5.8], [25, 72, 7.8], [29.5, 80, 9.0], [38, 86, 9.0]]],
	"west": [4.0, "ground", [[0, 46, 4.8], [-12, 52, 4.4], [-26, 46, 3.0], [-38, 40, 1.8], [-44, 36, 1.2]]],
	"hoch": [4.2, "ground", [[-12, 52, 4.4], [-22, 64, 6.2], [-30, 74, 8.2], [-37, 84, 10.8], [-40, 92, 12.6], [-40, 100, 14.4], [-40, 105, 14.5]]],
	"quer": [4.0, "ground", [[-37, 84, 10.8], [-20, 86, 11.0], [-2, 88, 10.6], [12, 86, 10.0], [24, 82, 9.5], [29.5, 80, 9.0]]],
	"gipfel": [4.2, "ground", [[-2, 88, 10.6], [-4, 100, 12.8], [-2, 110, 14.6], [0, 120, 16.6], [3, 128, 18.4], [5, 139, 19.0]]],
	"senke_hoch": [3.6, "ground", [[-44, 36, 1.2], [-47.5, 40, 1.2], [-50, 44, 2.0], [-52, 52, 3.4], [-53, 62, 5.2], [-48, 74, 7.6], [-42, 81, 9.6], [-37, 84, 10.8]]],
}

# [x, z, Höhe, Radius, Belag ("" = nur ebnen)]
const PLAETZE: = {
	"start": [0, 0, 3.0, 6.0, "ground"],
	"wiese": [0, 55, 4.8, 9.0, "ground"],
	"senke": [-45, 36, 1.2, 6.0, "ground"],
	"kirchplatz": [38, 100, 9.0, 24.0, ""],
	"hoch": [-40, 108, 14.5, 7.0, ""],
	"gipfel": [5, 140, 19.0, 8.0, ""],
}

# Kuppen und Rücken abseits der Wege
const HOEHEN: = [[-18, 8, 5.0], [20, 10, 5.5], [-30, 20, 4.5], [30, 24, 6.0], [-6, 28, 4.0], [16, 36, 4.5], [-16, 62, 7.0],
	[16, 64, 7.5], [-54, 18, 2.5], [-58, 56, 4.5], [-50, 76, 7.0], [-30, 118, 15.0], [-14, 128, 15.5], [20, 112, 15.0],
	[52, 78, 10.5], [58, 116, 16.0], [36, 130, 16.5], [-58, 100, 13.5], [-2, 72, 6.0], [22, 46, 5.0], [58, 62, 9.0]]

# Flächen, die der Fels freihält: [x0, z0, x1, z1, Art]
const ZONEN: = [[22, 84, 54, 118, ZONE]]

static var _d: = PackedFloat32Array()
static var _art: = PackedByteArray()
static var _weit: = PackedFloat32Array()
static var _h: = PackedFloat32Array()
static var _wer: = PackedInt32Array()
static var _ecken: = PackedVector3Array()
static var _uv: = PackedVector2Array()
static var _idx: = PackedInt32Array()


static func build(w: World):
	w.environment({"top": Color(0.2, 0.32, 0.52), "hor": Color(0.82, 0.76, 0.6), "bottom": Color(0.56, 0.62, 0.46), "amb": Color(0.62, 0.66, 0.68), "amb_e": 0.85, "sat": 1.0,
		"sun": Color(1.0, 0.88, 0.66), "sun_e": 1.6, "sun_rot": Vector3(-0.52, -2.25, 0), "fog": Color(0.58, 0.6, 0.52), "fog_d": 0.0026, "fog_sky": 0.15, "vol_d": 0.004})
	w.kill_y = TIEFE
	w.step_sound = "footstep_grass"
	w.shadow_reach = 2.2
	w.auto_occluders = false
	w.nav_slope = 36.0
	w.nav_climb = 0.25
	w.env.fog_height = -6.0
	w.env.fog_height_density = 0.09
	_hoehenfeld()
	_belegen()
	_abstand()
	_gelaende(w)
	_scheiben(w)
	_kirche(w)
	_orte(w)
	_brocken(w)
	_bewuchs(w)
	_gras(w)
	_ferne(w)


# ---------------------------------------------------------------- Raster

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

# Begehbare Oberfläche: Belag oder Fels
static func boden(x: float, z: float) -> float:
	var c: = _zelle(x, z)
	if _art[c] == WEG or _art[c] == PLATZ or _h[c] < -90.0:
		return feld(x, z) + 0.05
	return _h[c]

static func ort(x: float, z: float, hoch: = 0.0) -> Vector3:
	return Vector3(x, boden(x, z) + hoch, z)

# Höchste Felsoberfläche
static func hoehe(x: float, z: float) -> float:
	return _h[_zelle(x, z)]


static func strecke(pts: Array, schritt: = 1.0) -> Array:
	var c: = Curve3D.new()
	# Höhen mit in die Tangenten nehmen, sonst wird jede Steigung ein S-Knick
	var punkt: = func(i: int) -> Vector3:
		var k: int = clampi(i, 0, pts.size() - 1)
		return Vector3(pts[k][0], pts[k][2] if pts[k].size() > 2 else 0.0, pts[k][1])
	for i in pts.size():
		var p: Vector3 = punkt.call(i)
		var t: Vector3 = (punkt.call(i + 1) - punkt.call(i - 1)) / 6.0
		c.add_point(p, -t, t)
	var l: = c.get_baked_length()
	var n: = maxi(2, roundi(l / schritt))
	var out: = []
	for i in n + 1:
		var p: = c.sample_baked(l * i / n)
		var q: = c.sample_baked(minf(l * i / n + 0.4, l)) - c.sample_baked(maxf(l * i / n - 0.4, 0.0))
		q.y = 0
		out.append([p, q.normalized()])
	return out


static func _hoehenfeld():
	var gew: = PackedFloat32Array()
	gew.resize(NX * NZ)
	_d.resize(NX * NZ)
	_d.fill(0.0)
	var stuetz: Array[Vector3] = []
	for k in HOEHEN:
		stuetz.append(Vector3(k[0], k[2], k[1]))
	for n in WEGE:
		for e in strecke(WEGE[n][2], 2.5):
			_stempel(gew, e[0], 0.0, 5.0, 1.0)
		for k in WEGE[n][2]:
			stuetz.append(Vector3(k[0], k[2], k[1]))
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		var m: = Vector3(k[0], k[2], k[1])
		_stempel(gew, m, k[3], 1.8, 30.0)
		stuetz.append(m)
	const G: = 5
	var bx: = NX / G + 2
	var grob: = PackedFloat32Array()
	for j in NZ / G + 2:
		for i in bx:
			var p: = Vector2(X0 + i * G, Z0 + j * G)
			var s: = 0.0
			var g: = 0.0
			for k in stuetz:
				var q: = 1.0 / (pow(p.distance_squared_to(Vector2(k.x, k.z)) + 20.0, 1.5))
				s += k.y * q
				g += q
			grob.append(s / g)
	for j in NZ:
		var fz: = float(j % G) / G
		for i in NX:
			var fx: = float(i % G) / G
			var c: = (j / G) * bx + i / G
			var y: = lerpf(lerpf(grob[c], grob[c + 1], fx), lerpf(grob[c + bx], grob[c + bx + 1], fx), fz)
			var z: = j * NX + i
			_d[z] = (_d[z] + y * 0.04) / (gew[z] + 0.04)

static func _stempel(gew: PackedFloat32Array, p: Vector3, r: float, s: float, stark: float):
	var weit: = r + s * 3.0
	for j in range(maxi(0, ceili(p.z - weit - Z0)), mini(NZ - 1, floori(p.z + weit - Z0)) + 1):
		for i in range(maxi(0, ceili(p.x - weit - X0)), mini(NX - 1, floori(p.x + weit - X0)) + 1):
			var d: = maxf(0.0, Vector2(X0 + i - p.x, Z0 + j - p.z).length() - r)
			if d < weit - r:
				# Der Rand blendet weich aus, damit der Platz nicht weit in die Wege hineinzieht
				var g: = stark * exp(-d * d / (2.0 * s * s)) * (1.0 - smoothstep(0.15 * (weit - r), 0.75 * (weit - r), d))
				gew[j * NX + i] += g
				_d[j * NX + i] += g * p.y

static func _kreis(p: Vector3, r: float, wert: int):
	for j in range(maxi(0, ceili(p.z - r - Z0)), mini(NZ - 1, floori(p.z + r - Z0)) + 1):
		for i in range(maxi(0, ceili(p.x - r - X0)), mini(NX - 1, floori(p.x + r - X0)) + 1):
			if Vector2(X0 + i - p.x, Z0 + j - p.z).length() <= r:
				_art[j * NX + i] = wert

static func _belegen():
	_art.resize(NX * NZ)
	_art.fill(FREI)
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		_kreis(Vector3(k[0], 0, k[1]), k[3], PLATZ if k[4] != "" else ZONE)
	for n in WEGE:
		for e in strecke(WEGE[n][2], 0.7):
			_kreis(e[0], WEGE[n][0] / 2.0, WEG)
	for z in ZONEN:
		for j in range(int(z[1] - Z0), int(z[3] - Z0) + 1):
			for i in range(int(z[0] - X0), int(z[2] - X0) + 1):
				if i >= 0 and i < NX and j >= 0 and j < NZ:
					_art[j * NX + i] = z[4]
	# Die freien Flächen (Kirchplatz, Hochwiese, Gipfel) bleiben ZONE, auch wenn ein Weg hineinreicht
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		if k[4] == "":
			_kreis(Vector3(k[0], 0, k[1]), k[3], ZONE)

# Abstand jeder Zelle zur nächsten belegten Fläche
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
	m.set_shader_parameter("gras_ton", Vector3(0.52, 0.78, 0.34))
	m.set_shader_parameter("stein_ton", Vector3(0.6, 0.57, 0.5))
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
	r.seed = 177
	const RASTER: = 21.0
	for gj in int(NZ / RASTER) + 1:
		for gi in int(NX / RASTER) + 1:
			var m: = Vector2(X0 + (gi + (0.5 if gj % 2 else 0.0)) * RASTER, Z0 + gj * RASTER) + Vector2(r.randf_range(-4, 4), r.randf_range(-4, 4))
			var yaw: = r.randf_range(0, TAU)
			var s: = Vector3(r.randf_range(7.0, 9.0), r.randf_range(5.0, 6.5), r.randf_range(8.0, 10.0))
			if m.x < X0 + 8 or m.x > X0 + NX - 8 or m.y < Z0 + 8 or m.y > Z0 + NZ - 8:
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
		if rel > 0.0:
			rel *= lerpf(0.4, 1.15, smoothstep(5.0, 17.0, d))
		elif l.y > 0.6:
			rel *= 0.35
		if l.y > 0.6:
			rel += (sin(p.x * 0.31) * cos(p.z * 0.27) * 0.35 + sin(p.x * 0.9 + p.z * 0.6) * 0.1) * smoothstep(1.5, 5.0, d)
		rel = minf(rel, -0.2 + maxf(0.0, d - 1.7) * 0.85)
		p.y = feld(p.x, p.z) + rel
		v[i] = p
		# Trampelerde neben den Pfaden
		farbe[i] = Color(1.0 - smoothstep(0.6, 4.2, d + sin(p.x * 1.3) * cos(p.z * 1.1) * 0.9), 0, 0)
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


# ---------------------------------------------------------------- Wegböden (nur die Erdflächen)

static func _scheiben(w: World):
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		if k[4] != "":
			_scheibe(w, Vector3(k[0], 0, k[1]), k[3], k[4])

static func _scheibe(w: World, m: Vector3, r: float, mat: String):
	const S: = 48
	var ringe: = int(ceil(r / 2.0))
	var v: = PackedVector3Array([Vector3(m.x, feld(m.x, m.z) + 0.07, m.z)])
	var idx: = PackedInt32Array()
	for k in ringe + 1:
		for i in S:
			var a: = i * TAU / S
			var d: = r * minf(1.0, float(k + 1) / ringe)
			if k >= ringe - 1:
				d += sin(i * 2.3) * 0.3 + sin(i * 0.8 + r) * 0.4
			var q: = m + Vector3(sin(a), 0, cos(a)) * d
			q.y = feld(q.x, q.z) + (0.07 if k < ringe else -0.7)
			v.append(q)
			var j: = (i + 1) % S
			if k == 0:
				idx.append_array([0, 1 + j, 1 + i])
			else:
				var o: = 1 + (k - 1) * S
				idx.append_array([o + i, o + j, o + S + i, o + j, o + S + j, o + S + i])
	var nn: = PackedVector3Array()
	nn.resize(v.size())
	for t in range(0, idx.size(), 3):
		var f: = (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]])
		if f.y < 0.0:
			var x: = idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = x
			f = -f
		for k in 3:
			nn[idx[t + k]] += f
	for i in nn.size():
		nn[i] = nn[i].normalized()
	var arr: = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = idx
	var me: = ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sb: = StaticBody3D.new()
	w.nav.add_child(sb)
	var mi: = MeshInstance3D.new()
	mi.mesh = me
	mi.material_override = Lib.world(w.ground_name(mat))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)
	var cs: = CollisionShape3D.new()
	cs.shape = me.create_trimesh_shape()
	sb.add_child(cs)


# ---------------------------------------------------------------- Kirche

const KIRCHE_POS: = Vector2(38.0, 101.0)
const KIRCHE_HOEHE: = 9.0

static func _kirche(w: World):
	var t: = Transform3D(Basis(Vector3.UP, PI), Vector3(KIRCHE_POS.x, KIRCHE_HOEHE + 0.06, KIRCHE_POS.y))
	w.kulisse(KIRCHE, t)
	# Portal liegt bei z ≈ 84, davor der Vorplatz
	w.glow(Vector3(KIRCHE_POS.x, KIRCHE_HOEHE + 3.6, 93.0), Color(1.0, 0.68, 0.36), 2.2, 14.0)
	for z in [92.0, 103.0]:
		w.glow(Vector3(KIRCHE_POS.x, KIRCHE_HOEHE + 10.4, z), Color(1.0, 0.64, 0.34), 4.0, 22.0)
	for sx in [-1.0, 1.0]:
		w.torch(Vector3(KIRCHE_POS.x + sx * 6.4, KIRCHE_HOEHE + 3.0, 86.2))


# ---------------------------------------------------------------- Orte und Szenen

static func _orte(w: World):
	# ---- Startkuppe
	w.spawn("x_beginn", ort(0, -5.0, 0.2), 0.0)
	w.bonfire("x_start", ort(3.0, -1.5), "Testwiese")
	for p in [[-3.5, -2.0], [4.5, 3.0], [-4.0, 6.0], [5.0, -5.0]]:
		w.nature(["Bush_Common", "TwistedTree_1"][int(abs(p[0]) + abs(p[1])) % 2], ort(p[0], p[1]), w.rf(0.7, 1.1))

	# ---- Wiese: Schieß- und Übungsfeld, nur Brocken als Deckung
	w.bonfire("x_kirche", ort(34.5, 88.0), "Vor der Wiesenkirche")
	w.bonfire("x_hoch", ort(-43.0, 102.0), "Über der Klippe")

	# ---- Gegner: gleiche Arten wie bisher, auf die Höhenlagen verteilt
	var gegner: = [
		["hollow", 0.0, 18.0], ["hollow", -1.0, 30.0],
		["dog", -5.0, 51.0], ["dog", 4.5, 59.0], ["hollow", -9.0, 61.0], ["hollow", 9.0, 48.0], ["spear", -2.0, 65.0], ["knight", 6.0, 44.0],
		["archer", 15.0, 61.0], ["spear", 25.0, 71.0],
		["dog", -42.0, 32.0], ["dog", -49.0, 34.0], ["dog", -44.0, 40.0], ["brute", -50.0, 42.0], ["penitent", -39.0, 42.0], ["penitent", -37.0, 38.0],
		["archer", 32.0, 78.0], ["assassin", 37.0, 80.0],
		["hollow", 22.0, 86.0], ["assassin", 51.0, 90.0], ["spear", 46.0, 108.0],
		["cultist", -46.0, 114.0], ["cultist", -36.0, 112.0], ["knight", -30.0, 104.0],
		["spear", 0.0, 120.0], ["gargoyle", 5.0, 146.0], ["brute", -1.0, 143.0],
	]
	for g in gegner:
		w.enemy(g[0], ort(g[1], g[2], 0.3), PI)

	# ---- Gipfel: der große Baum als Wahrzeichen
	w.trunk(ort(5.0, 147.0, -0.2), 2.3, 15.0, true)
	for i in 6:
		var a: = i * TAU / 6.0 + 0.4
		var p: = ort(5.0 + sin(a) * 3.0, 147.0 + cos(a) * 3.0)
		w.root_(p + Vector3(0, 0.4, 0), p + Vector3(sin(a) * 5.5, 0.1, cos(a) * 5.5), 0.35)
	w.glow(ort(5.0, 143.5, 2.0), Color(1.0, 0.86, 0.55), 1.2, 10.0)

	# ---- Kirche: Bänke und Kerzen am Vorplatz
	for sx in [-3.2, 3.2]:
		w.bench(ort(KIRCHE_POS.x + sx, 87.5), 0.0, 1.0)
		w.hw("shrine_candles", ort(KIRCHE_POS.x + sx * 1.6, 86.5), PI, 1.0, 0.7)
	w.tablet(ort(36.5, 82.5), PI, "Wiesenkirche", ["Nur zum Ausprobieren.", "Jede Höhe ist über die Pfade erreichbar."])

	# ---- Hinweise zum Testen
	w.hint(ort(0, 8.0), 5.0, "Testgelände: Wiese, Senke, Wiese und Gipfel sind über die Pfade verbunden.")
	w.hint(ort(0, 47.0), 6.0, "Waffen und Gegner lassen sich an allem hier ausprobieren.")


# ---------------------------------------------------------------- Brocken und Bewuchs

static func _brocken(w: World):
	var r: = RandomNumberGenerator.new()
	r.seed = 26663
	# Deckung auf der Wiese und an den Pfaden: [x, z, Größe]
	var list: = [[-9.0, 52.0, 1.5], [10.0, 55.0, 1.2], [3.0, 50.0, 0.9], [-4.0, 61.0, 1.1], [14.0, 64.0, 1.4], [-16.0, 58.0, 1.0],
		[8.0, 70.0, 1.3], [-10.0, 40.0, 1.1], [16.0, 44.0, 1.6], [-24.0, 54.0, 1.2], [22.0, 58.0, 0.8], [-32.0, 42.0, 1.0],
		[10.0, 100.0, 1.2], [26.0, 90.0, 0.9], [-6.0, 110.0, 1.4], [14.0, 126.0, 1.1], [-28.0, 108.0, 1.3], [-50.0, 92.0, 1.0]]
	for e in list:
		var s: float = e[2]
		var o: = ort(e[0], e[1])
		if art(e[0], e[1]) != FREI and abstand(e[0], e[1]) < 1.5:
			continue
		o.y = feld(e[0], e[1]) - 0.15
		w.prop("rock%d" % (r.randi() % 4), o, r.randf_range(0, TAU), Vector3(s, s * r.randf_range(0.7, 1.2), s))
	# Kleine Steine und Blumen am Wegrand
	for i in 70:
		var x: = r.randf_range(-62.0, 62.0)
		var z: = r.randf_range(-38.0, 150.0)
		if art(x, z) != FREI or abstand(x, z) < 1.0 or abstand(x, z) > 5.0:
			continue
		var o: = ort(x, z)
		if r.randf() < 0.55:
			w.deco_box(o + Vector3(0, 0.03, 0), Vector3(r.randf_range(0.12, 0.38), r.randf_range(0.06, 0.16), r.randf_range(0.1, 0.32)), "stone", Vector3(r.randf_range(-0.2, 0.2), r.randf_range(0, TAU), 0))
		else:
			w.plant(["v_hub_blume1", "v_hub_blume2", "v_hub_blume3", "v_hub_gras1"][r.randi() % 4], o - Vector3(0, 0.03, 0), r.randf_range(0.7, 1.2), r.randf_range(0, TAU))

static func _bewuchs(w: World):
	var r: = RandomNumberGenerator.new()
	r.seed = 812
	# Einzelne Bäume und Büsche, nur auf freiem Fels abseits der Pfade
	var baeume: = ["TwistedTree_1", "Pine_1", "Pine_3", "Pine_5"]
	var gesetzt: = 0
	var versuche: = 0
	while gesetzt < 26 and versuche < 400:
		versuche += 1
		var x: = r.randf_range(-64.0, 64.0)
		var z: = r.randf_range(-38.0, 158.0)
		if art(x, z) != FREI or abstand(x, z) < 3.5:
			continue
		if Vector2(x - 5.0, z - 147.0).length() < 8.0 or Vector2(x - KIRCHE_POS.x, z - KIRCHE_POS.y).length() < 27.0:
			continue
		if Vector2(x, z - 55.0).length() < 12.0:
			continue
		w.nature(baeume[r.randi() % baeume.size()], ort(x, z) - Vector3(0, 0.1, 0), r.randf_range(0.85, 1.4), -100.0, 0.45)
		gesetzt += 1
	for i in 90:
		var x: = r.randf_range(-64.0, 64.0)
		var z: = r.randf_range(-38.0, 158.0)
		if art(x, z) != FREI or abstand(x, z) < 1.8:
			continue
		if Vector2(x - KIRCHE_POS.x, z - KIRCHE_POS.y).length() < 26.0:
			continue
		w.nature(["Bush_Common", "Bush_Long_1", "Fern_1", "Bush_Common"][i % 4], ort(x, z) - Vector3(0, 0.1, 0), r.randf_range(0.7, 1.3), -100.0, 0.5)


# ---------------------------------------------------------------- Gras

static func _gras(w: World):
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var mb: = maske.get_width() - 1
	var r: = RandomNumberGenerator.new()
	r.seed = 4711
	const SORTEN: = ["v_wald_gras1", "v_wald_gras2", "v_hub_gras1", "v_hub_blume1", "v_hub_blume2", "v_hub_busch2"]
	var dicht: int = [2, 5, 8][Gfx.v("g_plants")]
	var fern: = {}
	var nah: = {}
	for j in range(1, NZ - 1):
		for i in range(1, NX - 1):
			var c: = j * NX + i
			if _wer[c] < 0 or _art[c] != FREI:
				continue
			var gx: = (_h[c + 1] - _h[c - 1]) / 2.0
			var gz: = (_h[c + NX] - _h[c - NX]) / 2.0
			if gx * gx + gz * gz > 0.75:
				continue
			var p: = Vector3(X0 + i, _h[c], Z0 + j)
			var t: = _wer[c] * 3
			var va: = _ecken[_idx[t]]
			var vb: = _ecken[_idx[t + 1]]
			var vc: = _ecken[_idx[t + 2]]
			var q: = Geometry3D.get_triangle_barycentric_coords(p, va, vb, vc)
			var u: = _uv[_idx[t]] * q.x + _uv[_idx[t + 1]] * q.y + _uv[_idx[t + 2]] * q.z
			var gruen: = maske.get_pixel(int(fposmod(u.x, 1.0) * mb), int(fposmod(u.y, 1.0) * mb)).r > 0.45
			var menge: = 3 + dicht if gruen else (1 if r.randf() < 0.2 else 0)
			for g in menge:
				var dx: = r.randf_range(-0.5, 0.5)
				var dz: = r.randf_range(-0.5, 0.5)
				var z: = r.randi() % 100
				var sorte: = z % 2 if z < 20 else (2 + z % 2 if z < 40 else 4 + z % 2)
				var ziel: = fern if g < 3 else nah
				var key: = Vector3i(sorte, floori(p.x / 20.0), floori(p.z / 20.0))
				if not ziel.has(key):
					ziel[key] = []
				var s: = r.randf_range(0.85, 1.4)
				var b: = Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s * 1.25, s * r.randf_range(0.8, 1.35), s * 1.25))
				ziel[key].append(Transform3D(b, p + Vector3(dx, gx * dx + gz * dz - 0.05, dz)))
	for key in fern:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), fern[key], 52.0)
	for key in nah:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), nah[key], 20.0)


# ---------------------------------------------------------------- Ferne

static func _ferne(w: World):
	var quelle: = Lib.model(FELS)
	var netz: Mesh = quelle.find_children("*", "MeshInstance3D", true, false)[0].mesh
	quelle.free()
	var st: = stoff(netz.surface_get_material(0))
	st.set_shader_parameter("gelaende", 0.0)
	var halter: = Node3D.new()
	halter.name = "felsen_ferne"
	halter.set_meta("dynamic", true)
	w.deco.add_child(halter)
	var r: = RandomNumberGenerator.new()
	r.seed = 19
	for i in 24:
		var a: = i * TAU / 24.0 + r.randf_range(-0.08, 0.08)
		var d: = r.randf_range(230.0, 400.0)
		var s: = r.randf_range(12.0, 26.0)
		var oben: = r.randf_range(4.0, 66.0)
		var hoch: = (oben + 170.0) / 5.42
		var mi: = MeshInstance3D.new()
		mi.mesh = netz
		mi.material_override = st
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, hoch, s)), Vector3(sin(a) * d, oben - 2.29 * hoch, 60 + cos(a) * d))
		halter.add_child(mi)
	# Ferne Türme und Dächer hinter der Wiese
	w.prop("spire_big", Vector3(120, 6, 190), 0.4, Vector3.ONE * 2.4)
	w.prop("spire_small", Vector3(-130, 4, 160), 0.2, Vector3.ONE * 2.2)
	w.prop("cathedral", Vector3(30, -10, 290), 0.0, Vector3.ONE * 1.5)
