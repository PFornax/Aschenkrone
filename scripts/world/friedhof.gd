class_name Friedhof
# Das Gräberfeld der Wache (Einstieg und Tutorial). Der Ablauf ist der alte: Grabmulde, Riss im Boden,
# Gräberweg, Aufgebrochenes Grab mit Glutmal, Hof der Wache, Vorplatz, Arena hinter dem Nebel, Riegeltor.
# Das Gelände besteht aus dem Felsmodell assets/models/felsen: groß gezogen und so gebogen, dass es dem
# Höhenfeld der Wege und Plätze folgt. Der Weg steigt in Windungen vom Start bis zum Riegeltor an.
#
# Seit dem zweiten Umbau ist das Gräberfeld deutlich weiter: Zwei Schleifen führen über die Hänge.
# Der Wächterkamm steigt im Nordwesten auf 15 m Höhe mit dem alten Wachturm und fällt in einem
# langen Bogen über die Westflanke zurück zum Gräberweg. Der Ostaufstieg und der Oststeig umrunden
# den Osthang mit der Ostkuppe und der Hochwacht und münden am Torplatz. So trifft der Weg drei
# Höhenlagen (0 m Mulde, 6 bis 10 m Gräberweg und Hof, 12 bis 15 m Kamm und Torplatz).
#
# Aufbau wie in vorstadt.gd: WEGE, PLAETZE und HOEHEN beschreiben ein Höhenfeld. Darauf liegen Pflaster
# und Bauten, dazwischen wächst der Fels heraus. Ein Raster von einem Meter merkt sich, was wo liegt.

const FELS: = "res://assets/models/felsen/felsen.gltf"

const X0: = -92.0
const Z0: = -36.0
const NX: = 184
const NZ: = 218

# Was auf einer Rasterzelle liegt
enum {FREI, WEG, PLATZ, ZONE, TIEF}

# [Breite, Belag, [[x, z, Höhe], ...]]
const WEGE: = {
	"start": [5.0, "gravel", [[0, -5, 0], [0, 2, 0], [2, 10, 0.5], [5, 18, 1.2], [5, 25.2, 1.9]]],
	"riss_n": [5.0, "gravel", [[5, 27.8, 2.2], [3, 32, 2.5]]],
	"graben": [5.2, "gravel", [[3, 32, 2.5], [-2, 35, 2.9], [-12, 35, 3.4], [-20, 31, 4.0], [-27, 33, 4.6], [-30, 40, 5.2]]],
	"grab": [5.0, "cobble", [[-30, 40, 5.2], [-31, 47, 5.6], [-27, 54, 6.2]]],
	"hof": [5.4, "cobble", [[-27, 54, 6.2], [-20, 59, 6.6], [-10, 62, 7.0], [0, 62, 7.2], [10, 64, 7.6]]],
	"wache": [5.4, "cobble", [[10, 64, 7.6], [19, 64, 8.2], [25, 68, 8.8], [25, 78, 9.6], [21, 86, 10.0], [15, 93, 10.4], [10, 99, 10.8]]],
	"torweg": [5.6, "cobble", [[10, 99, 10.8], [4, 106, 11.4], [0, 112, 12.0]]],
	# ---- Seitenwege: zwei große Schleifen
	# Ostaufstieg: vom Startpfad über den Osthang zum Hof der Wache
	"ostaufstieg": [4.6, "gravel", [[2, 10, 0.5], [11, 10.5, 1.0], [20, 12, 2.0], [30, 15, 3.4], [39, 22, 5.0], [44, 29, 6.3], [47, 36, 6.9], [48, 46, 7.0], [46, 54, 7.4], [42, 60, 7.9], [35, 64, 8.4], [25, 68, 8.8]]],
	# Oststeig: von der Ostkuppe in weitem Bogen um den Osthang herum zum Torplatz
	"oststeig": [4.4, "gravel", [[48, 46, 7.0], [56, 48, 7.1], [63, 52, 7.5], [67, 58, 8.2], [68, 66, 9.0], [65, 74, 9.6], [58, 82, 10.2], [50, 88, 10.7], [42, 92, 11.1], [32, 98, 11.5], [24, 102, 11.4], [16, 104, 11.0], [10, 101, 10.9]]],
	# Wächterkamm: vom Aufgebrochenen Grab auf den hohen Nordwestgrat und über die Westflanke zurück zum Gräberweg
	"kamm": [4.6, "gravel", [[-29, 46, 5.6], [-35, 46, 5.6], [-40, 45, 5.8], [-44, 44, 6.4], [-48, 42, 6.6], [-51, 40, 7.0], [-55, 37, 7.8], [-61, 33, 8.9], [-67, 28, 10.1], [-71, 22, 11.3], [-74, 15, 12.5], [-72, 8, 13.6], [-68, 3, 14.4], [-62, 0, 14.8], [-57, 0.5, 14.9],
		[-52, -2, 14.8], [-47, -5, 14.5], [-43, -9, 13.8], [-38, -12, 13.0], [-33, -13, 12.2], [-28, -11, 11.4], [-25, -6, 10.7], [-23, 0, 9.9], [-22, 6, 9.1], [-22, 12, 8.3], [-23.5, 15, 7.8], [-23, 18, 7.5], [-23.8, 21, 7.0], [-24, 24, 6.5], [-23, 27, 5.9], [-20.5, 28.8, 5.4], [-16, 30, 4.8], [-13, 32, 4.1], [-12, 35, 3.4]]],
}

# [x, z, Höhe, Radius, Belag ("" = nur ebnen)]
const PLAETZE: = {
	"mulde": [0, 1, 0.0, 6.5, "gravel"],
	"grabplatz": [-29, 46, 5.6, 8.5, "cobble"],
	"wache": [8, 65, 7.5, 9.0, "cobble"],
	"torplatz": [10, 101, 10.9, 7.5, "cobble"],
	"torfeld": [0, 114, 12.0, 8.0, "cobble"],
	"arena": [0, 134, 12.0, 20.0, ""],
	# ---- Neue Plätze an den Schleifen
	"ostkuppe": [48, 46, 7.0, 6.0, "gravel"],
	"kamm": [-57, 0.5, 14.9, 6.0, "cobble"],
}

# Zusätzliche Höhen abseits der Wege: Hügel und Kuppen, auf denen die Gräber liegen
const HOEHEN: = [[-14, 24, 5.0], [16, 26, 5.0], [20, 44, 8.0], [-44, 58, 9.5], [34, 54, 9.6],
	[-12, 84, 9.0], [36, 92, 12.0], [-24, 110, 13.0], [24, 122, 13.5], [-32, 130, 14.0], [30, 142, 14.5], [42, 74, 11.0], [-48, 88, 12.0], [30, 108, 12.5],
	[-46, 120, 14.5], [-18, 140, 15.0], [20, 152, 15.0], [40, 132, 15.0], [-40, 150, 15.0], [-16, 44, 2.5], [14, 80, 3.5], [-36, 24, 5.5], [42, 30, 7.0],
	# ---- Osthang, Südrand und der äußere Kranz um das vergrößerte Feld
	[56, 24, 12.0], [68, 34, 14.2], [74, 50, 15.0], [70, 68, 13.6], [76, 88, 15.2], [64, 100, 15.0], [52, 112, 15.4], [38, 116, 15.8],
	[70, 112, 15.6], [60, 128, 15.0], [48, 140, 15.2], [58, 152, 13.6], [76, 130, 15.6], [80, 110, 15.2], [80, 70, 15.4], [80, 40, 15.2],
	[76, 16, 14.6], [66, 2, 13.8], [54, -8, 13.0], [40, -16, 12.0], [26, -22, 9.6], [12, -24, 7.6], [-8, -25, 7.4], [-24, -22, 9.6],
	[-40, -18, 11.6], [-56, -10, 13.8], [-68, -6, 14.8], [-80, 2, 15.6], [-80, 20, 16.0], [-78, 42, 15.0], [-74, 64, 15.2], [-80, 86, 15.4],
	[-78, 106, 15.8], [-82, 128, 16.2], [-72, 148, 16.0]]

# Flächen, die der Fels freihält: [x0, z0, x1, z1, Art]
const ZONEN: = [[1.8, 25.0, 8.2, 28.0, TIEF], [-13, 152, 13, 168, ZONE]]

const ARENA: = Vector3(0, 12, 134)

static var _d: = PackedFloat32Array()        # Höhenfeld
static var _art: = PackedByteArray()         # Belegung
static var _weit: = PackedFloat32Array()     # Abstand zur nächsten Belegung
static var _h: = PackedFloat32Array()        # höchste Felsoberfläche
static var _wer: = PackedInt32Array()        # Dreieck darin
static var _ecken: = PackedVector3Array()
static var _uv: = PackedVector2Array()
static var _idx: = PackedInt32Array()


static func build(w: World):
	# Dämmriges Abendrot über kühlem, moosigem Grund: der Himmel glüht warm, der Boden liegt in Violettblau
	w.environment({"top": Color(0.12, 0.13, 0.28), "hor": Color(0.9, 0.48, 0.26), "bottom": Color(0.16, 0.16, 0.2), "amb": Color(0.54, 0.56, 0.72), "amb_e": 2.4, "sat": 0.95,
		"sun": Color(1.0, 0.66, 0.38), "sun_e": 1.75, "sun_rot": Vector3(-0.34, 0.75, 0), "exposure": 1.15, "fog": Color(0.36, 0.3, 0.36), "fog_d": 0.0085, "fog_sky": 0.3, "vol_d": 0.01})
	w.kill_y = -18
	w.shadow_reach = 1.4
	w.auto_occluders = false
	w.nav_slope = 36.0
	w.nav_climb = 0.25
	w.env.fog_height = -5.0
	w.env.fog_height_density = 0.09
	var t0: = Time.get_ticks_msec()
	_hoehenfeld()
	_belegen()
	_abstand()
	var t1: = Time.get_ticks_msec()
	_gelaende(w)
	var t2: = Time.get_ticks_msec()
	_pflaster(w)
	_orte(w)
	_graeber(w)
	_saum(w)
	_gras(w)
	_ferne(w)
	if OS.has_feature("editor"):
		print("Friedhof: Plan %d ms, Fels %d ms, Rest %d ms" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
	w.make_weather("ember")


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

# Begehbare Oberfläche: Pflaster oder Fels
static func boden(x: float, z: float) -> float:
	var c: = _zelle(x, z)
	if _art[c] == WEG or _art[c] == PLATZ or _h[c] < -90.0:
		return feld(x, z) + 0.05
	return _h[c]

static func ort(x: float, z: float, hoch: = 0.0) -> Vector3:
	return Vector3(x, boden(x, z) + hoch, z)


# Punkte eines Wegs in gleichen Schritten: [Vector3, Richtung]
static func strecke(pts: Array, schritt: = 1.0) -> Array:
	var c: = Curve3D.new()
	for i in pts.size():
		var p: = Vector3(pts[i][0], pts[i][2] if pts[i].size() > 2 else 0.0, pts[i][1])
		var a: = Vector3(pts[maxi(i - 1, 0)][0], 0, pts[maxi(i - 1, 0)][1])
		var b: = Vector3(pts[mini(i + 1, pts.size() - 1)][0], 0, pts[mini(i + 1, pts.size() - 1)][1])
		var t: = (b - a) / 6.0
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
		_stempel(gew, m, k[3], 4.0, 30.0)
		stuetz.append(m)
	# Dazwischen weich zwischen allen Stützpunkten, grob gerechnet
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
				var g: = stark * exp(-d * d / (2.0 * s * s))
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
	for z in ZONEN:
		for j in range(int(z[1] - Z0), int(z[3] - Z0) + 1):
			for i in range(int(z[0] - X0), int(z[2] - X0) + 1):
				if i >= 0 and i < NX and j >= 0 and j < NZ:
					_art[j * NX + i] = z[4]
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		_kreis(Vector3(k[0], 0, k[1]), k[3], PLATZ if k[4] != "" else ZONE)
	for n in WEGE:
		for e in strecke(WEGE[n][2], 0.7):
			_kreis(e[0], WEGE[n][0] / 2.0, WEG)
	# Der Riss im Boden bleibt frei, auch wenn die Wegstempel darüber reichen
	for z in ZONEN:
		if z[4] == TIEF:
			for j in range(int(z[1] - Z0), int(z[3] - Z0) + 1):
				for i in range(int(z[0] - X0), int(z[2] - X0) + 1):
					if i >= 0 and i < NX and j >= 0 and j < NZ:
						_art[j * NX + i] = TIEF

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
	m.set_shader_parameter("gras_ton", Vector3(0.5, 0.56, 0.3))
	m.set_shader_parameter("stein_ton", Vector3(0.5, 0.55, 0.6))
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
			if m.x < X0 + 8 or m.x > X0 + NX - 8 or m.y < Z0 + 8 or m.y > Z0 + NZ - 8 or abstand(m.x, m.y) > 21.0:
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
		if _art[c] == TIEF:
			rel = minf(rel, -4.0)
		else:
			rel = minf(rel, -0.14 + maxf(0.0, d - 1.7) * 0.9)
		p.y = feld(p.x, p.z) + rel
		v[i] = p
		# Trampelerde neben Wegen und Mauern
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


# ---------------------------------------------------------------- Pflaster

static func _pflaster(w: World):
	for n in WEGE:
		_band(w, strecke(WEGE[n][2], 1.0), WEGE[n][0], WEGE[n][1])
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		if k[4] != "":
			_scheibe(w, Vector3(k[0], 0, k[1]), k[3], k[4])

static func _band(w: World, pkt: Array, breite: float, mat: String):
	const Q: = 6
	var v: = PackedVector3Array()
	var idx: = PackedInt32Array()
	for i in pkt.size():
		var p: Vector3 = pkt[i][0]
		var quer: Vector3 = Vector3(pkt[i][1].z, 0, -pkt[i][1].x)
		var links: float = breite / 2.0 + sin(i * 1.9) * 0.22 + sin(i * 0.73) * 0.25
		var rechts: float = breite / 2.0 + cos(i * 1.7) * 0.22 + sin(i * 0.61 + 2.0) * 0.25
		for k in Q + 3:
			var u: = lerpf(-rechts, links, clampf((k - 1.0) / Q, 0.0, 1.0))
			var q: = p + quer * u
			# leichte Wölbung, Kanten nach unten gezogen
			q.y = feld(q.x, q.z) + 0.05 + 0.05 * (1.0 - pow(2.0 * u / breite, 2.0)) - (0.7 if k == 0 or k == Q + 2 else 0.0)
			v.append(q)
	for i in pkt.size() - 1:
		for k in Q + 2:
			var a: = i * (Q + 3) + k
			idx.append_array([a, a + Q + 3, a + 1, a + 1, a + Q + 3, a + Q + 4])
	_platte(w, v, idx, mat)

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
	_platte(w, v, idx, mat)

static func _platte(w: World, v: PackedVector3Array, idx: PackedInt32Array, mat: String):
	# Oberseite nach oben drehen
	var n: = PackedVector3Array()
	n.resize(v.size())
	for t in range(0, idx.size(), 3):
		var f: = (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]])
		if f.y < 0.0:
			var x: = idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = x
			f = -f
		for k in 3:
			n[idx[t + k]] += f
	for i in n.size():
		n[i] = n[i].normalized()
	var arr: = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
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

# Mauer, die dem Boden folgt und stellenweise eingestürzt ist (wie in der Vorstadt)
static func mauer(w: World, pts: Array, h: float, mat: = "brick_dark", verfall: = 0.3, dick: = 0.7):
	var r: = RandomNumberGenerator.new()
	r.seed = hash([pts, h])
	var hoch: = h
	for k in pts.size() - 1:
		var a: = Vector2(pts[k][0], pts[k][1])
		var b: = Vector2(pts[k + 1][0], pts[k + 1][1])
		var n: = maxi(1, roundi(a.distance_to(b) / 2.6))
		for i in n:
			var p: = a.lerp(b, (i + 0.5) / n)
			var l: = a.distance_to(b) / n
			hoch = lerpf(hoch, h * (r.randf_range(0.25, 0.7) if r.randf() < verfall else r.randf_range(0.92, 1.04)), 0.8)
			var y: = minf(boden(p.x, p.y), feld(p.x, p.y))
			var yaw: = -atan2(b.y - a.y, b.x - a.x)
			w.box(Vector3(p.x, y - 1.0 + (hoch + 1.0) / 2.0, p.y), Vector3(l + 0.12, hoch + 1.0, dick), mat, Vector3(0, yaw, 0))
			if hoch > h * 0.85:
				w.deco_box(Vector3(p.x, y + hoch + 0.1, p.y), Vector3(l + 0.2, 0.24, dick + 0.24), "stone_dark", Vector3(0, yaw, r.randf_range(-0.02, 0.02)))
			else:
				for q in 3:
					var o: = p + Vector2(r.randf_range(-1.2, 1.2), r.randf_range(-1.2, 1.2))
					w.prop("rubble", ort(o.x, o.y), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.2, 0.5))


# ---------------------------------------------------------------- Orte und Szenen

static func _enemy(w: World, pos: Vector3, yaw: float):
	w.enemy("hollow" if EnemyData.get_type("aschling").is_empty() else "aschling", pos, yaw)


static func _orte(w: World):
	# ---- 1: Grabmulde (Erwachen)
	w.spawn("t_start", ort(0, 0.2, 0.1), 0.0)
	for x in [-0.9, 0.9]:
		w.deco_box(ort(x, 0.6, 0.15), Vector3(0.3, 0.3, 2.6), "stone")
	w.deco_box(ort(0, 0.6, -1.2), Vector3(2.1, 0.3, 0.3), "stone")
	w.hw("coffin", ort(3.0, -3.0, -0.08), 0.7, 1.0, 0.7)
	w.hw("tree_dead_large", ort(-6.5, -1.0, -0.2), 0.8, 1.15, 0.5)
	w.hint(ort(0, -4), 4.0, "Bewegen: {move}. Umsehen: {look}.")
	w.hint(ort(2, 10), 5.0, "Halte {sprint}, um zu sprinten.")

	# ---- 2: Riss im Boden (Sprintsprung), mit Ausstiegsrampen
	# Der Fels ist hier abgesenkt; der Riss selbst ist mit Stein ausgekleidet.
	var y: float = feld(5.0, 26.5)
	w.box(Vector3(5, y - 2.1, 26.5), Vector3(6.0, 1.0, 3.0), "brick_dark")
	w.box(Vector3(5, y - 1.0, 24.45), Vector3(6.8, 2.0, 1.5), "brick_dark")
	w.box(Vector3(5, y - 1.0, 28.55), Vector3(6.8, 2.0, 1.5), "brick_dark")
	for x in [1.7, 8.3]:
		w.box(Vector3(x, y - 1.0, 26.5), Vector3(1.4, 2.0, 5.8), "brick_dark")
	w.ramp(Vector3(5, y - 1.6, 25.5), Vector3(5, y + 0.03, 28.0), 5.0, "brick_dark")
	w.ramp(Vector3(5, y - 1.6, 27.5), Vector3(5, y + 0.03, 25.0), 5.0, "brick_dark")
	w.hint(ort(5, 21.5), 3.5, "Drücke beim Sprinten {jumpkey}, um nach vorn zu springen.")

	# ---- 3: Der lange Gräberweg (Ausweichen, erster Kampf)
	for p in [[-6.0, 40.8], [-15.0, 38.5], [-24.0, 28.4]]:
		w.prop("rubble", ort(p[0], p[1], -0.05), w.rf(0, TAU), Vector3.ONE * 0.9)
		w.hw("fence_broken", ort(p[0], p[1], -0.05), 1.57, 1.0)
	w.hint(ort(1, 32.5), 4.0, "{evade}: Ausweichrolle. Während der Rolle kann dich nichts treffen.")
	w.hint(ort(-10, 37.0), 6.0, "{light}: Schlag. {heavy}: schwerer Schlag. {lock}: Gegner anvisieren.")
	_enemy(w, ort(-8, 34.5, 0.1), PI / 2)
	w.lantern(ort(-24.5, 33.5), Color(1.0, 0.66, 0.3), 1.6)

	# ---- 4: Aschengrab mit Glutmal (Flasche, Rasten)
	w.bonfire("t_grab", ort(-24, 47), "Aufgebrochenes Grab")
	w.hw("crypt", ort(-35, 52, -0.1), 2.0, 0.9, 2.4)
	w.hint(ort(-21.5, 43.5), 4.0, "Glutmal: E zum Rasten. Es füllt deine Flaschen und ist dein Rückkehrort. Auch die Toten kehren dann zurück.")
	w.hint(ort(-25, 50), 4.0, "R: Flasche trinken, um Leben zu erneuern. G wechselt die Flasche.")
	w.item("t_glut", ort(-40, 48), "knives", 4, "Wurfmesser x4")
	w.tablet(ort(-24.0, 51.5), -PI / 2, "Grabplatte der Torwache", ["Hier liegen, die am Tor standen.", "Einer legte den Riegel vor. Sein Grab ist leer, und doch wurde er darin begraben."])

	# ---- 5: Hof der Wache (Parieren), Aufstieg
	w.hint(ort(2, 66), 3.5, "{block} im Moment des Aufpralls: Parieren. Ein weißes Aufblitzen verrät den Schlag. Danach folgt der Gegenstoß.")
	_enemy(w, ort(-4, 60.5, 0.1), -PI / 2)
	_enemy(w, ort(17, 66, 0.1), PI)
	w.lantern(ort(17.0, 61.0), Color(1.0, 0.66, 0.3), 1.6)
	w.hint(ort(17, 70), 4.0, "Rotes Leuchten: Diesen Schlag kann man nicht parieren. Weiche aus.")
	# Ruine des Wachhauses über dem Hof
	w.ruine("huette", ort(16, 72, -0.15), 0.0, 1.4)
	w.ruine("turm", ort(-10, 72, -0.2), 0.4, 1.25)

	# ---- 6: Vor dem Riegeltor
	w.bonfire("t_tor", ort(12, 101), "Vor dem Riegeltor")
	_enemy(w, ort(3, 104, 0.1), PI / 2)
	w.hint(ort(3, 108.5), 4.0, "Hinter dem Nebel wartet ein Wächter. Raste am Glutmal, bevor du hindurchgehst.")
	for s in [-1.0, 1.0]:
		w.prop("pillar_tall", ort(1.2 + s * 4.6, 110.5, -0.2), 0.0, Vector3(0.85, 0.8, 0.85), true)
		w.brazier(ort(1.2 + s * 5.6, 109.5), Color(1.0, 0.5, 0.15))

	# ---- Seitenwege: Ostkuppe, Wächterkamm und Hochwacht
	# Ostkuppe über dem Gräberweg
	w.prop("candle_cluster", ort(51.0, 43.6, -0.02), 0.0, Vector3.ONE * 0.7)
	w.glow(ort(51.0, 43.6, 0.6), Color(1.0, 0.6, 0.28), 0.8, 5.0)
	w.ruine("huette", ort(52.5, 48.5, -0.15), 2.4, 1.25)
	w.lantern(ort(43.6, 39.5), Color(1.0, 0.66, 0.3), 1.8)
	w.tablet(ort(46.0, 50.5), -PI / 2, "Wachttafel am Osthang", ["Hier hielten zwei Wächter Ausschau, während unten die Gräber wuchsen.", "Der eine schrieb: »Der Wind trägt heute keine Namen zu uns herüber.«"])
	w.item("t_ostkuppe", ort(54.0, 44.5), "knives", 6, "Wurfmesser x6")
	_enemy(w, ort(43.0, 36.5, 0.1), -PI / 2)

	# Kamm der Wächter: der hohe Nordwestgrat mit dem alten Wachturm
	w.ruine("turm", ort(-61.0, 4.0, -0.2), 0.4, 1.15)
	w.hw("shrine_candles", ort(-54.5, 3.0, -0.1), -0.6, 1.0, 0.8)
	w.glow(ort(-54.5, 3.0, 0.7), Color(1.0, 0.6, 0.28), 0.9, 5.5)
	w.lantern(ort(-49.1, -7.2), Color(1.0, 0.66, 0.3), 1.8)
	w.prop("rubble", ort(-63.5, -3.0, -0.05), 0.5, Vector3.ONE * 0.9)
	w.hw("coffin", ort(-65.0, 1.0, -0.1), 0.5, 1.0, 0.7)
	w.tablet(ort(-55.5, -3.0), PI, "Stein am Wächterkamm", ["Vom Kamm siehst du das ganze Gräberfeld und das Riegeltor in der Ferne.", "»Wer hier oben wacht, sieht zuerst, wenn die Sonne stehen bleibt.«"])
	w.item("t_kamm", ort(-62.0, -1.5), "glut", 2, "Glutsteine x2")
	_enemy(w, ort(-49.0, 1.0, 0.1), PI / 2)
	_enemy(w, ort(-63.0, 6.5, 0.1), PI / 2 + 0.4)

	# Hochwacht am Oststeig: der höchste Punkt der Ostschleife
	w.lantern(ort(70.6, 62.0), Color(1.0, 0.66, 0.3), 1.8)
	w.prop("rubble", ort(62.0, 66.0, -0.05), 0.3, Vector3.ONE * 1.0)
	w.hw("fence_broken", ort(62.0, 70.5, -0.05), 1.1, 1.0)
	w.tablet(ort(61.5, 68.5), -PI / 2, "Windtafel an der Hochwacht", ["Von hier führt der Steig hinunter zum Torplatz. Der Nebel liegt tiefer als der Weg.", "»Zähl die Stufen nicht. Zähl die Lichter.«"])
	_enemy(w, ort(63.5, 60.5, 0.1), -PI / 2 + 0.3)

	# ---- Arena: Wendel, der Letzte der Torwache
	var c: = ARENA
	w.arena(c, 16.0, 112.0, {"mat": "brick_dark", "floor": "cobble", "h": 9.0, "deco": "pillar"})
	for a in [0.9, 2.2, -0.9, -2.2]:
		w.brazier(c + Vector3(sin(a), 0, cos(a)) * 14.2)
	w.fog(Vector3(0, 12.0, 112.0), 7.6, "wendel", c + Vector3(0, 0.1, 6), c, 15.6)

	# ---- Das Riegeltor, dahinter die Sonne
	var g: = Vector3(0, 12, 155)
	for s in [-1.0, 1.0]:
		w.box(g + Vector3(s * 10.0, 11, 0), Vector3(8.0, 26, 6.0), "brick_dark", Vector3.ZERO, false)
		w.prop("statue_knight", g + Vector3(s * 8.0, 0, -5), PI, Vector3.ONE * 3.0)
		w.box(g + Vector3(s * 3.0, 8.5, 0), Vector3(5.9, 17, 1.0), "wood", Vector3.ZERO, false)
	w.box(g + Vector3(0, 20.5, 0), Vector3(14.0, 7.0, 6.0), "brick_dark", Vector3.ZERO, false)
	for yb in [3.0, 8.0, 13.0]:
		w.deco_box(g + Vector3(0, yb, -0.7), Vector3(12.0, 0.6, 0.4), "iron")
	w.deco_box(g + Vector3(0, 6.0, -1.1), Vector3(13.0, 1.1, 0.7), "wood")
	w.box(g + Vector3(0, -8, 0), Vector3(30, 16, 10), "rock_dark", Vector3.ZERO, false)
	# Felswände zu beiden Seiten: das Riegeltor ist von den Hängen nicht zu umgehen
	for s in [-1.0, 1.0]:
		for k in [[18.5, 4.2, 5.6, 0.0], [26.0, 5.0, 6.4, 0.5], [34.5, 4.6, 5.8, -0.4], [43.0, 5.4, 6.6, 0.2], [52.0, 5.0, 6.2, -0.2], [62.0, 4.0, 5.6, 0.4]]:
			var rp: Vector3 = ort(s * k[0], 156.0 + k[3], -0.4)
			w.prop("rock%d" % (int(abs(k[0])) % 4), rp, s * (0.4 + k[3]), Vector3(k[1], k[2], k[1]), true, {"stone": "rock_dark"})
	# Verdecker nur für die beiden Torwarten: dahinter ist der Weg zu
	for s in [-1.0, 1.0]:
		var oi: = OccluderInstance3D.new()
		var kasten: = BoxOccluder3D.new()
		kasten.size = Vector3(6.4, 22.0, 4.8)
		oi.occluder = kasten
		oi.position = g + Vector3(s * 10.0, 11.0, 0.8)
		w.deco.add_child(oi)

	# die Abendsonne, die nicht untergeht
	w.moon(Vector3(-55, 62, 430), 24.0, Color(1.6, 0.85, 0.3))
	w.cloud_sea(Vector3(0, 8, 80), -16.0, Color(0.75, 0.42, 0.24, 0.65), Color(0.36, 0.2, 0.14), 0.0, 420)
	w.vista(Vector3(0, 0, 75), 150.0, 185.0, -20.0, "rock_dark", "rock_dark", 34, 26.0)


# ---------------------------------------------------------------- Gräber

static func _graeber(w: World):
	var r: = RandomNumberGenerator.new()
	r.seed = 2971
	# [Bereich x0, z0, x1, z1, Anzahl, Blickrichtung der Steine]
	for k in [[-10, -8, 10, 16, 26, 0.1], [-28, 28, 4, 44, 34, 1.4], [-40, 54, -14, 64, 22, 0.7], [-14, 60, 24, 82, 24, 0.0], [-16, 92, 26, 108, 16, 0.2], [-30, -6, 30, 24, 14, 2.2],
			[10, 20, 44, 40, 26, 0.5], [-76, 8, -54, 32, 24, 0.5], [30, 76, 56, 100, 20, 0.5], [-70, -16, -20, -2, 26, 0.4], [22, 112, 46, 142, 14, 0.2], [-74, 60, -50, 100, 20, 0.6], [52, 58, 72, 100, 14, 0.6]]:
		var orte: = []
		for i in int(k[4]) * 8:
			if orte.size() >= k[4]:
				break
			var p: = Vector2(r.randf_range(k[0], k[2]), r.randf_range(k[1], k[3]))
			if art(p.x, p.y) != FREI or abstand(p.x, p.y) < 1.4 or orte.any(func(q): return q.distance_to(p) < 2.2):
				continue
			orte.append(p)
			var q: = ort(p.x, p.y, -0.12)
			var dreh: float = k[5] + r.randf_range(-0.3, 0.3)
			match i % 7:
				0, 1: w.hw(["grave_A", "grave_B"][i % 2], q, dreh, r.randf_range(0.8, 1.05), 0.4)
				2: w.hw("grave_A_destroyed", q, dreh, 0.9, 0.4)
				3: w.hw("gravestone", q, dreh, r.randf_range(0.8, 1.1), 0.35)
				_: w.prop("grave%d" % (i % 3), q, dreh, Vector3.ONE * r.randf_range(0.9, 1.25), true).rotation.z = r.randf_range(-0.16, 0.16)
			if i % 9 == 4:
				w.prop("candle_cluster", ort(p.x + 0.5, p.y + 0.6, 0.0), 0.0, Vector3.ONE * 0.6)
				if i % 18 == 4:
					w.glow(ort(p.x + 0.5, p.y + 0.6, 0.7), Color(1.0, 0.6, 0.28), 0.7, 4.0)

static func _zaun(w: World, pts: Array, kaputt: = 0.25):
	var r: = RandomNumberGenerator.new()
	r.seed = hash(pts)
	for k in pts.size() - 1:
		var a: = Vector2(pts[k][0], pts[k][1])
		var b: = Vector2(pts[k + 1][0], pts[k + 1][1])
		var n: = maxi(1, roundi(a.distance_to(b) / 3.6))
		var yaw: = -atan2(b.y - a.y, b.x - a.x)
		for i in n:
			var p: = a.lerp(b, (i + 0.5) / n)
			var weg: = r.randf() < kaputt
			w.hw("fence_broken" if weg else "fence", ort(p.x, p.y, -0.1), yaw, 0.9)
			if not weg:
				w.box(ort(p.x, p.y, 0.7), Vector3(3.4, 1.6, 0.25), "wood", Vector3(0, yaw, 0), true, false)
			w.hw("fence_pillar", ort(a.lerp(b, float(i) / n).x, a.lerp(b, float(i) / n).y, -0.1), yaw, 0.9, 0.3)


# ---------------------------------------------------------------- Saum: Mauern, Tote Bäume, Kleinkram

static func _saum(w: World):
	var r: = RandomNumberGenerator.new()
	r.seed = 6203
	# Alte Friedhofsmauern an den Rändern des Gräberwegs und am Hof
	mauer(w, [[-8.5, 30.0], [-9.6, 27.0], [-8.6, 24.0]], 1.8, "brick_dark", 0.45, 0.6)
	mauer(w, [[-34, 36], [-36, 42], [-35, 46]], 2.2, "brick_dark", 0.4, 0.6)
	mauer(w, [[-28, 58], [-29, 62], [-27, 66]], 1.6, "brick_dark", 0.5, 0.55)
	mauer(w, [[0, 70], [3, 73], [8, 74]], 1.8, "brick_dark", 0.5, 0.55)
	_zaun(w, [[-24.5, 39.5], [-22, 42], [-22, 47]], 0.35)
	_zaun(w, [[-5, 28.5], [-2, 27], [1.5, 27.5]], 0.4)
	_zaun(w, [[9, 57.5], [13, 58.5], [17, 58]], 0.3)
	# Geschichten am Weg: Kerzen, Särge, Gepäck, Gebeine
	w.hw("coffin", ort(-18.5, 24.0, -0.1), 0.35, 1.0, 0.7)
	w.hw("coffin", ort(-17.6, 25.2, -0.1), 1.2, 0.95, 0.7)
	w.prop("candle_cluster", ort(-17.2, 23.6, -0.02), 0.0, Vector3.ONE * 0.7)
	w.glow(ort(-17.2, 23.6, 0.6), Color(1.0, 0.6, 0.28), 0.8, 5.0)
	w.dungeon("trunk_medium_A", ort(12.4, 61.6, -0.05), 0.4, 0.8, 0.5)
	w.dungeon("crates_stacked", ort(14.2, 61.0, -0.05), 0.9, 0.75, 0.6)
	w.hw("shrine_candles", ort(-36.5, 47.5, -0.1), -0.6, 1.0, 0.8)
	w.prop("skull_pile", ort(-34.0, 42.0, -0.05), 0.4, Vector3.ONE * 0.85)
	w.prop("bone_pile", ort(0.5, 20.5, -0.05), 1.1, Vector3.ONE * 0.8)
	w.prop("rubble", ort(-6.5, 71.5, -0.05), 0.2, Vector3.ONE * 0.9)
	w.hw("lantern_standing", ort(-16.0, 65.0, -0.05), 0.0, 1.15, 0.3)
	w.glow(ort(-16.0, 65.0, 1.5), Color(1.0, 0.65, 0.3), 1.1, 6.0)
	# Tote Bäume auf den Kuppen
	for p in [[-13, -12, 1.2], [13, -11, 1.3], [14, 27, 1.1], [24, 15, 1.2], [-43, 59, 1.3], [37, 49, 1.15], [-12, 83, 1.2], [35, 92, 1.3],
			[-24, 109, 1.15], [26, 121, 1.25], [-33, 129, 1.3], [29, 141, 1.2], [-46, 119, 1.25], [-18, 139, 1.3], [19, 151, 1.2], [41, 75, 1.15], [-47, 87, 1.2], [39, 29, 1.25], [-37, 25, 1.15],
			[62, 30, 1.2], [72, 46, 1.25], [68, 62, 1.2], [74, 82, 1.3], [62, 96, 1.2], [52, 106, 1.25], [36, 110, 1.2], [70, 122, 1.25], [58, 134, 1.2],
			[-76, 12, 1.25], [-78, 34, 1.2], [-74, 52, 1.25], [-76, 74, 1.2], [-74, 98, 1.3], [-78, 120, 1.2], [-68, 142, 1.25], [-68, -4, 1.25],
			[-14, -20, 1.2], [24, -20, 1.2], [38, -14, 1.2], [54, -10, 1.2]]:
		w.hw("tree_dead_large" if p[2] > 1.2 else "tree_dead_medium", ort(p[0], p[1], -0.2), r.randf_range(0, TAU), p[2], 0.5)
	# Kleinkram am Wegrand (Steine, Knochen, kahles Kraut)
	const KRAM: = ["bone_A", "skull", "rubble_half", "trunk_medium_A", "rubble_half", "trunk_medium_A"]
	for n in WEGE:
		var pkt: = strecke(WEGE[n][2], 1.0)
		for s in [-1.0, 1.0]:
			var i: = r.randi_range(2, 6)
			while i < pkt.size() - 2:
				var e: Array = pkt[i]
				var quer: Vector3 = Vector3(e[1].z, 0, -e[1].x) * s
				var p: Vector3 = e[0] + quer * (float(WEGE[n][0]) / 2.0 + 1.0)
				var q: Vector3 = p + quer * 1.6
				if art(p.x, p.z) != FREI or art(q.x, q.z) != FREI:
					i += 1
					continue
				var yaw: = atan2(e[1].x, e[1].z) + PI / 2
				var z: = r.randf()
				if z < 0.3:
					w.prop("rubble", ort(p.x, p.z, -0.05), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.5, 1.0))
					i += 3
				elif z < 0.48:
					w.plant("v_stadt_dorn2", ort(q.x, q.z, -0.05), r.randf_range(1.6, 2.6))
					w.plant("v_stadt_dorn1", ort(p.x, p.z, -0.05), r.randf_range(1.2, 2.0))
					i += 3
				elif z < 0.6:
					w.hw("grave_A_destroyed", ort(p.x, p.z, -0.12), yaw + r.randf_range(-0.3, 0.3), r.randf_range(0.8, 1.0), 0.4)
					i += 3
				elif z < 0.72:
					w.plant("v_stadt_baum%d" % (1 + r.randi() % 3), ort(q.x, q.z, -0.15), r.randf_range(0.8, 1.15), r.randf_range(0, TAU), 0.3)
					i += 5
				elif z < 0.82:
					w.hw("bone_A", ort(p.x, p.z, 0.02), r.randf_range(0, TAU), r.randf_range(0.5, 0.9), 0.0)
					i += 3
				else:
					var k: String = KRAM[r.randi() % KRAM.size()]
					if k == "bone_A" or k == "skull":
						w.hw(k, ort(p.x, p.z, 0.03), r.randf_range(0, TAU), r.randf_range(0.5, 0.9), 0.0)
					else:
						w.dungeon(k, ort(p.x, p.z, 0.0), r.randf_range(0, TAU), 0.7, 0.5)
					i += 4
	# Laternen am Wegrand: nur etwa 60 % brennen
	for n in WEGE:
		var pkt: = strecke(WEGE[n][2], 1.0)
		var s: = 1.0
		for i in range(6, pkt.size() - 3, 13):
			s = -s
			var e: Array = pkt[i]
			var p: Vector3 = e[0] + Vector3(e[1].z, 0, -e[1].x) * s * (float(WEGE[n][0]) / 2.0 - 0.15)
			if art(p.x, p.z) != FREI or art(p.x + e[1].z * s, p.z - e[1].x * s) == PLATZ:
				continue
			if r.randf() < 0.6:
				w.lantern(ort(p.x, p.z), Color(1.0, 0.62, 0.3), 1.9)
			else:
				w.hw("post_lantern", ort(p.x, p.z), r.randf_range(0, TAU), 1.0, 0.15)
	# Kleinkram auf den Plätzen
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		if k[4] == "":
			continue
		for i in int(float(k[3]) * 4.0):
			var a: = r.randf_range(0, TAU)
			var p: = Vector3(k[0], 0, k[1]) + Vector3(sin(a), 0, cos(a)) * float(k[3]) * pow(r.randf(), 0.4)
			var o: = ort(p.x, p.z)
			var z: = r.randf()
			if z < 0.55:
				w.deco_box(o + Vector3(0, 0.03, 0), Vector3(r.randf_range(0.1, 0.4), r.randf_range(0.06, 0.18), r.randf_range(0.1, 0.35)), "stone_dark", Vector3(r.randf_range(-0.2, 0.2), r.randf_range(0, TAU), 0))
			elif z < 0.7:
				w.plant(["v_stadt_gras1", "v_stadt_gras2", "v_stadt_kraut1", "v_stadt_kraut2"][r.randi() % 4], o - Vector3(0, 0.03, 0), r.randf_range(0.6, 1.1), r.randf_range(0, TAU))
			elif z < 0.76:
				w.hw("bone_A", o + Vector3(0, 0.03, 0), r.randf_range(0, TAU), r.randf_range(0.5, 0.9), 0.0, Color(0.55, 0.5, 0.42))


# ---------------------------------------------------------------- Bewuchs

static func _gras(w: World):
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var mb: = maske.get_width() - 1
	var r: = RandomNumberGenerator.new()
	r.seed = 4711
	const SORTEN: = ["v_stadt_gras1", "v_stadt_gras2", "v_feld_gras1", "v_feld_gras2", "v_stadt_kraut1", "v_stadt_kraut2", "v_stadt_dorn3", "v_feld_busch1"]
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
			# auf nacktem Stein nur einzelne Büschel in den Ritzen
			var menge: = 3 + dicht if gruen else (1 if r.randf() < 0.22 else 0)
			for g in menge:
				var dx: = r.randf_range(-0.5, 0.5)
				var dz: = r.randf_range(-0.5, 0.5)
				var z: = r.randi() % 100
				var sorte: = z % 2 if z < 18 else (2 + z % 2 if z < 78 else 4 + z % 4)
				var ziel: = fern if g < 3 else nah
				var key: = Vector3i(sorte, floori(p.x / 20.0), floori(p.z / 20.0))
				if not ziel.has(key):
					ziel[key] = []
				var s: = r.randf_range(0.85, 1.4) * (1.0 if sorte < 6 else 0.8)
				var b: = Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s * 1.25, s * r.randf_range(0.8, 1.35), s * 1.25))
				ziel[key].append(Transform3D(b, p + Vector3(dx, gx * dx + gz * dz - 0.05, dz)))
	for key in fern:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), fern[key], 42.0)
	for key in nah:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), nah[key], 18.0)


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
	for i in 22:
		var a: = i * TAU / 22.0 + r.randf_range(-0.08, 0.08)
		var d: = r.randf_range(235.0, 420.0)
		var s: = r.randf_range(12.0, 24.0)
		var oben: = r.randf_range(4.0, 62.0)
		var hoch: = (oben + 170.0) / 5.42
		var mi: = MeshInstance3D.new()
		mi.mesh = netz
		mi.material_override = st
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, hoch, s)), Vector3(sin(a) * d, oben - 2.29 * hoch, 75 + cos(a) * d))
		halter.add_child(mi)
		if i % 2 == 0:
			w.prop("spire_big" if i % 4 == 0 else "spire_small", Vector3(sin(a + 0.1) * (d - 40), oben * 0.4 - 26.0, 75 + cos(a + 0.1) * (d - 40)), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(1.6, 2.8))
	# Der Wachturm über dem Riegeltor, von fast überall zu sehen
	w.prop("spire_big", Vector3(20, 2, 218), 0.4, Vector3.ONE * 2.3)
	w.prop("cathedral", Vector3(-88, -14, 300), -0.2, Vector3.ONE * 1.7)
