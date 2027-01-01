class_name Kluft
# Die Schattenkluft: ein verwinkelter Canyon aus kaltem Aschestein. Der Ablauf ist der alte:
# Tor-Hof, Aschenhain, Ostklamm, Scherbenhof, Galerie mit Gitter, Nordkanzel, Kettenkammer,
# Schattenfeste mit Zinne, Gruft, Hortvorplatz und der Drachenkessel.
# Das Gelände besteht aus dem Felsmodell assets/models/felsen: groß gezogen und so gebogen, dass es
# dem Höhenfeld der Wege und Plätze folgt. Gebaute Kammern und Feste stehen auf flachen Felsplateaus.
#
# Aufbau wie in friedhof.gd: WEGE, PLAETZE, FLACH, HOEHEN und ZONEN beschreiben ein Höhenfeld.

const FELS: = "res://assets/models/felsen/felsen.gltf"
const COLD: = Color(0.55, 0.7, 1.0)
const PALE: = "ash_rock"
const DARK: = "obsidian"
const BODEN: = "ash_floor"

const X0: = -112.0
const Z0: = -42.0
const NX: = 232
const NZ: = 244

enum {FREI, WEG, PLATZ, ZONE, TIEF}

# [Breite, Belag, [[x, z, Höhe], ...]] – offene Wege, Täler und Treppenläufe
const WEGE: = {
	"tor": [6.2, BODEN, [[0, -10, 0.0], [0, -3, 0.05], [0, 2, 0.28], [3, 5, 0.42]]],
	"tor_west": [5.8, BODEN, [[3, 5, 0.42], [-6, 3, 0.36], [-14, 2, 0.5], [-22, 3, 0.0], [-29, 4, -0.35]]],
	"hain_schrein": [5.0, BODEN, [[-29, 4, -0.35], [-33, 4, -0.12], [-36.2, 4, 0.0]]],
	"ost": [6.0, BODEN, [[3, 5, 0.42], [9, 7, 0.7], [16, 8.5, 0.95], [23, 9, 1.25], [29, 10, 1.5]]],
	"scherben": [5.4, BODEN, [[29, 10, 1.5], [36, 10, 1.8], [42, 8, 2.1], [47, 6, 2.35], [53, 6, 2.55]]],
	"scherben_schrein": [5.0, BODEN, [[53, 6, 2.55], [57, 6, 2.65], [60.2, 6, 2.75]]],
	"aufstieg": [6.0, BODEN, [[29, 10, 1.5], [30, 16, 1.9], [29, 22, 2.5], [29, 28, 3.15], [29, 33.5, 3.9]]],
	"feste_treppe": [6.0, BODEN, [[-24, 43, 4.0], [-24, 46, 4.1], [-24, 52, 7.9], [-22, 57, 8.0]]],
	"abstieg": [6.4, BODEN, [[-6, 87, 8.0], [-6, 93, 6.0], [-6, 98.5, 4.0]]],
	"gruftgang": [6.0, BODEN, [[-3, 124, 4.0], [-3, 128, 6.0], [-3, 132.2, 8.0]]],
	"hort_treppe": [8.4, BODEN, [[0, 146, 8.0], [0, 148, 8.0], [0, 156, 4.0], [0, 166, 0.0], [0, 168, 0.0]]],
	# Neuer Höhenrücken im Nordwesten: Aschegrat, auf 12,6 m, als Schleife um den Hain
	"grat": [4.8, BODEN, [[-27.8, -9.6, 0.1], [-31, -14.5, 0.9], [-36, -18.5, 2.1], [-42, -21.5, 3.4], [-48, -25, 4.8], [-54, -29, 6.4], [-60, -33, 8.2], [-66, -35, 10.0], [-72, -34, 11.6], [-78, -30, 12.4], [-80, -24, 12.8], [-77, -18, 11.8], [-72, -13, 10.2], [-64, -10, 8.4], [-57, -7, 6.2], [-54, -3, 3.4], [-55, 3, 1.6], [-55, 9, 0.8], [-52, 14, 0.5], [-46, 20.5, 0.3], [-39, 22.0, 0.25], [-33.0, 20.6, 0.2], [-30.2, 17.4, 0.12], [-29.4, 13.0, 0.0], [-29.0, 10.4, -0.2]]],
	# Neuer Höhenweg im Osten: Ostgrat, auf 15,5 m, von der Ostklamm zum Scherbenhof
	"ostgrat": [4.4, BODEN, [[30, 22, 2.5], [35, 23, 4.0], [41, 22, 5.0], [48, 22, 6.2], [50, 28, 7.6], [50, 34, 8.6], [53, 41, 9.4], [59, 42, 10.2], [65, 36, 11.0], [70, 28, 12.2], [75, 19, 13.4], [80, 11, 14.4], [87, 5, 15.1], [92, -3, 15.5], [92, -12, 15.4], [88, -21, 14.8], [82, -28, 13.6], [74, -32, 12.0], [66, -32, 10.2], [59, -30, 8.4], [55, -26, 6.0], [52.5, -20, 3.6], [52.0, -15, 2.7], [53.0, -12, 2.6], [53.5, -6.5, 2.55]]],
}

# [x, z, Höhe, Radius, Belag]
const PLAETZE: = {
	"torhof": [2, 2, 0.42, 11.5, BODEN],
	"hain": [-29, 4, -0.35, 10.0, BODEN],
	"ostklamm": [29, 10.5, 1.45, 10.0, BODEN],
	"scherbenhof": [53, 6, 2.55, 8.5, BODEN],
	"grat": [-79, -25, 12.6, 7.5, BODEN],
	"ostgrat": [89, -8, 15.4, 8.0, BODEN],
}

# Flache Felsplateaus unter gebauten Anlagen: [x0, z0, x1, z1, Höhe]
const FLACH: = [
	[-43.0, -2.0, -36.0, 10.0, 0.0],
	[60.0, -6.0, 66.0, 18.0, 2.75],
	[3.0, 20.0, 15.0, 34.0, 4.0],
	[-32.0, 34.0, 36.0, 46.0, 4.0],
	[8.0, 46.0, 34.0, 60.0, 4.0],
	[-46.0, 52.0, 4.0, 64.0, 8.0],
	[-12.0, 64.0, 4.0, 88.0, 8.0],
	[-68.0, 52.0, -46.0, 76.0, 8.0],
	[4.0, 68.0, 24.0, 86.0, 8.0],
	[-40.0, 64.0, -12.0, 86.0, 8.0],
	[-38.0, 86.0, -16.0, 97.0, 13.0],
	[-14.0, 132.0, 14.0, 148.0, 8.0],
]

# Kuppen und Ränder der Klamm: [x, z, Höhe]
const HOEHEN: = [
	[-62, -14, 14], [-44, -18, 12], [-20, -22, 12], [4, -22, 13], [30, -18, 16], [54, -14, 18], [74, -6, 18],
	[-60, 14, 12], [-48, 38, 9], [-56, 44, 9], [-46, 32, 7], [-76, 22, 16], [-84, 42, 20], [-82, 64, 22], [-78, 82, 20],
	[-6, 20, 5], [12, 20, 6], [-18, 22, 5], [44, 26, 8], [64, 22, 12], [76, 34, 18], [70, 14, 14], [58, -6, 12],
	[38, 52, 13], [42, 68, 18], [36, 84, 20], [48, 86, 18], [30, 100, 12], [24, 116, 12], [28, 132, 13], [30, 146, 12],
	[-50, 94, 12], [-50, 110, 12], [-30, 130, 11], [-20, 134, 10], [-24, 146, 10], [16, 126, 10], [16, 144, 10],
	[0, 100, 6], [0, 112, 6], [-20, 112, 6], [-6, 118, 6],
	[4, 164, 6], [16, 162, 8], [-16, 162, 8],
	# Neue Ränder der vergrößerten Klamm
	[-100, -32, 20], [-86, -26, 16], [-70, -38, 18], [-52, -34, 16], [-34, -34, 14], [-16, -32, 13], [2, -34, 15], [20, -32, 13],
	[38, -36, 15], [56, -34, 14], [74, -36, 16], [92, -30, 16], [106, -18, 18], [112, 0, 20], [110, 20, 22], [106, 42, 20],
	[110, 66, 22], [104, 90, 20], [108, 114, 22], [102, 140, 20], [104, 166, 20], [92, 190, 18], [70, 198, 18], [46, 198, 20],
	[22, 196, 16], [0, 198, 16], [-24, 196, 18], [-48, 198, 18], [-74, 196, 18], [-98, 188, 20], [-108, 168, 20], [-104, 142, 22],
	[-108, 116, 20], [-104, 90, 22], [-108, 62, 20], [-104, 36, 22], [-108, 10, 20], [-106, -16, 18],
	# Gratrücken und Ostgrat
	[-36, -19, 3.0], [-44, -23, 4.5], [-52, -27, 6.5], [-60, -33, 9.0], [-68, -35, 11.0], [-76, -32, 13.0], [-83, -24, 13.6],
	[-76, -15, 11.0], [-66, -11, 9.0], [-57, -7, 6.5], [-56, 9, 1.5], [-48, 17, 1.0], [-38, 20, 0.6], [-30, 19, 0.2],
	[34, 22, 4.5], [41, 24, 6.0], [48, 30, 8.0], [52, 40, 9.5], [60, 42, 10.5], [68, 31, 12.5], [75, 19, 13.8],
	[84, 7, 15.0], [92, -4, 16.0], [94, -14, 16.0], [84, -28, 14.0], [70, -33, 12.0], [58, -29, 8.5], [53, -18, 4.5],
]

# Flächen, die der Fels freihält: [x0, z0, x1, z1, Art]
# TIEF senkt den Fels ab (Kessel, Gruft). ZONE hält ihn neben steilen Treppen tief, ohne Pflaster.
const ZONEN: = [[-40.0, 97.5, 3.0, 126.5, TIEF], [-46.0, 148.0, 46.0, 231.0, TIEF],
	[-30.0, 42.0, -18.0, 52.5, TIEF], [-10.0, 87.0, -2.0, 99.0, TIEF], [-7.0, 123.0, 1.0, 133.0, TIEF]]

static var _d: = PackedFloat32Array()
static var _art: = PackedByteArray()
static var _weit: = PackedFloat32Array()
static var _h: = PackedFloat32Array()
static var _dach: = PackedFloat32Array()    # Decke über dem Fels: nahe Plateauhöhen
static var _wer: = PackedInt32Array()
static var _ecken: = PackedVector3Array()
static var _uv: = PackedVector2Array()
static var _idx: = PackedInt32Array()


static func build(w: World):
	# Kalte, blaue Dämmerung in der Schlucht: das Licht kommt von oben, unten liegt tiefer Nebel
	w.environment({"top": Color(0.05, 0.06, 0.13), "hor": Color(0.34, 0.37, 0.5), "bottom": Color(0.06, 0.07, 0.1), "amb": Color(0.46, 0.5, 0.68), "amb_e": 1.55,
		"sun": Color(0.72, 0.8, 1.0), "sun_e": 1.15, "sun_rot": Vector3(-0.58, 2.3, 0), "fog": Color(0.2, 0.23, 0.33), "fog_d": 0.0065, "fog_sky": 0.35, "vol_d": 0.012, "sat": 0.7, "exposure": 1.1})
	w.kill_y = -26
	w.shadow_reach = 1.4
	w.auto_occluders = false
	w.nav_slope = 34.0
	w.nav_climb = 0.28
	w.step_sound = "footstep_snow"
	w.sparsam = true
	w.env.fog_height = -5.0
	w.env.fog_height_density = 0.08
	_hoehenfeld()
	_belegen()
	_abstand()
	_gelaende(w)
	_pflaster(w)
	_torhof(w)
	_aschenhain(w)
	_ostklamm(w)
	_scherbenhof(w)
	_galerie(w)
	_nordkanzel(w)
	_kettenkammer(w)
	_feste(w)
	_turmdecke(w)
	_gruft(w)
	_hortvorplatz(w)
	_arena(w)
	_grat(w)
	_ostgrat(w)
	_gras(w)
	_ferne(w)
	w.make_weather("asche")


# ---------------------------------------------------------------- Raster

static func _zelle(x: float, z: float) -> int:
	return clampi(roundi(z - Z0), 0, NZ - 1) * NX + clampi(roundi(x - X0), 0, NX - 1)

static func art(x: float, z: float) -> int:
	return _art[_zelle(x, z)]

static func abstand(x: float, z: float) -> float:
	return _weit[_zelle(x, z)]

static func feld(x: float, z: float) -> float:
	var fx: = clampf(x - X0, 0.0, NX - 1.01)
	var fz: = clampf(z - Z0, 0.0, NZ - 1.01)
	var i: = int(fx)
	var j: = int(fz)
	fx -= i
	fz -= j
	var c: = j * NX + i
	return lerpf(lerpf(_d[c], _d[c + 1], fx), lerpf(_d[c + NX], _d[c + NX + 1], fx), fz)

static func boden(x: float, z: float) -> float:
	var c: = _zelle(x, z)
	if _art[c] == WEG or _art[c] == PLATZ or _art[c] == ZONE:
		return feld(x, z) + 0.05
	return _h[c]

static func ort(x: float, z: float, hoch: = 0.0) -> Vector3:
	return Vector3(x, boden(x, z) + hoch, z)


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
	for f in FLACH:
		var h: float = f[4]
		stuetz.append(Vector3((float(f[0]) + float(f[2])) * 0.5, h, (float(f[1]) + float(f[3])) * 0.5))
	# Dazwischen weich zwischen allen Stützpunkten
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
	# Gebaute Plateaus exakt flach halten, damit die Felsen unter den Anlagen nicht durchstoßen
	for f in FLACH:
		for j in range(int(f[1] - Z0), int(f[3] - Z0)):
			for i in range(int(f[0] - X0), int(f[2] - X0)):
				if i >= 0 and i < NX and j >= 0 and j < NZ:
					_d[j * NX + i] = f[4]
	# Decke: in und dicht neben gebauten Plateaus darf der Fels nicht über die Böden steigen
	_dach.resize(NX * NZ)
	_dach.fill(1e9)
	for f in FLACH:
		for j in range(maxi(0, int(f[1] - 10.0 - Z0)), mini(NZ - 1, int(f[3] + 10.0 - Z0))):
			for i in range(maxi(0, int(f[0] - 10.0 - X0)), mini(NX - 1, int(f[2] + 10.0 - X0))):
				_dach[j * NX + i] = minf(_dach[j * NX + i], f[4] - 0.15)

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
		for j in range(maxi(0, int(z[1] - Z0)), mini(NZ - 1, int(z[3] - Z0))):
			for i in range(maxi(0, int(z[0] - X0)), mini(NX - 1, int(z[2] - X0))):
				_art[j * NX + i] = z[4]
	for f in FLACH:
		for j in range(int(f[1] - Z0), int(f[3] - Z0)):
			for i in range(int(f[0] - X0), int(f[2] - X0)):
				if i >= 0 and i < NX and j >= 0 and j < NZ:
					_art[j * NX + i] = ZONE
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		_kreis(Vector3(k[0], 0, k[1]), k[3], PLATZ)
	for n in WEGE:
		for e in strecke(WEGE[n][2], 0.7):
			_kreis(e[0], WEGE[n][0] / 2.0, WEG)
	for z in ZONEN:
		if z[4] == TIEF:
			for j in range(maxi(0, int(z[1] - Z0)), mini(NZ - 1, int(z[3] - Z0))):
				for i in range(maxi(0, int(z[0] - X0)), mini(NX - 1, int(z[2] - X0))):
					_art[j * NX + i] = TIEF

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
	m.set_shader_parameter("gras_ton", Vector3(0.36, 0.42, 0.46))
	m.set_shader_parameter("stein_ton", Vector3(0.5, 0.54, 0.64))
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
			if art(m.x, m.y) == TIEF:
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
			rel *= lerpf(0.5, 1.45, smoothstep(4.0, 19.0, d))
		elif l.y > 0.6:
			rel *= 0.35
		if l.y > 0.6:
			rel += (sin(p.x * 0.31) * cos(p.z * 0.27) * 0.35 + sin(p.x * 0.9 + p.z * 0.6) * 0.1) * smoothstep(1.5, 5.0, d)
		if _art[c] == TIEF:
			rel = minf(rel, -5.0)
		else:
			rel = minf(rel, -0.14 + maxf(0.0, d - 1.7) * 1.05)
		p.y = feld(p.x, p.z) + rel
		if _dach[c] < 1e8:
			p.y = minf(p.y, _dach[c])
		v[i] = p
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
		# Dreiecke über abgesenkten Zonen (Gruft, Kessel, Treppenschächte) weglassen:
		# so ragt kein Fels in die Kammern und über die Treppen
		if _art[_zelle(pa.x, pa.z)] == TIEF or _art[_zelle(pb.x, pb.z)] == TIEF or _art[_zelle(pc.x, pc.z)] == TIEF:
			continue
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
	mi.material_override = Lib.world(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)
	var cs: = CollisionShape3D.new()
	cs.shape = me.create_trimesh_shape()
	sb.add_child(cs)

# Ruinierte Mauer, die dem Boden folgt und stellenweise eingestürzt ist
static func mauer(w: World, pts: Array, h: float, mat: = "ash_rock", verfall: = 0.35, dick: = 0.9):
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
			hoch = lerpf(hoch, h * (r.randf_range(0.25, 0.7) if r.randf() < verfall else r.randf_range(0.9, 1.04)), 0.8)
			var y: = minf(boden(p.x, p.y), feld(p.x, p.y))
			var yaw: = -atan2(b.y - a.y, b.x - a.x)
			w.box(Vector3(p.x, y - 1.0 + (hoch + 1.0) / 2.0, p.y), Vector3(l + 0.12, hoch + 1.0, dick), mat, Vector3(0, yaw, 0))
			if hoch > h * 0.85:
				w.deco_box(Vector3(p.x, y + hoch + 0.1, p.y), Vector3(l + 0.2, 0.24, dick + 0.24), "stone_dark", Vector3(0, yaw, r.randf_range(-0.02, 0.02)))
			else:
				for q in 2:
					var o: = p + Vector2(r.randf_range(-1.2, 1.2), r.randf_range(-1.2, 1.2))
					w.prop("rubble", ort(o.x, o.y), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.2, 0.5))


# ---------------------------------------------------------------- Bauhelfer

static func _spire(w: World, x: float, z: float, h: float, wid: float, mat: String = PALE, base: float = 0.0):
	return w.box(Vector3(x, base + h * 0.5 - 1.5, z), Vector3(wid, h + 3.0, wid * w.rf(0.7, 1.15)), mat, Vector3(w.rf(-0.1, 0.1), w.rf(0, TAU), w.rf(-0.1, 0.1)), false)

static func _rock(w: World, x: float, z: float, s: float = 1.0, mat: String = PALE, collide: = true):
	w.prop("rock%d" % (w.seed_rng.randi() % 4), ort(x, z, -0.05), w.rf(0, TAU), Vector3(s, s * w.rf(1.0, 1.7), s), collide, {"stone": mat})

static func _crystal(w: World, pos: Vector3, s: float = 1.0):
	var m = Lib.emat("kluft_crystal", Color(0.45, 0.62, 1.0), 1.6)
	var mi = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.28 * s
	cm.height = 1.6 * s
	cm.radial_segments = 5
	mi.mesh = cm
	mi.material_override = m
	w.deco.add_child(mi)
	mi.position = pos + Vector3(0, 0.8 * s, 0)
	mi.rotation = Vector3(w.rf(-0.2, 0.2), w.rf(0, TAU), w.rf(-0.2, 0.2))
	var l = OmniLight3D.new()
	l.light_color = Color(0.45, 0.62, 1.0)
	l.light_energy = 1.2
	l.omni_range = 6.0
	w.deco.add_child(l)
	l.position = pos + Vector3(0, 1.2 * s, 0)

# Wand mit Lücken; door_h > 0: über kurzen Lücken (Türen) sitzt ein Sturz
static func _wall(w: World, along_x: bool, fixed: float, from: float, to: float, gaps: Array, y: float, h: float, mat: String, thick: float = 1.2, door_h: float = 0.0, crenel: bool = false):
	var cur = from
	for g in gaps + [[to, to]]:
		var a: float = g[0]
		var b: float = g[1]
		if a - cur > 0.05:
			if along_x:
				w.wall(Vector2(cur, fixed), Vector2(a, fixed), y, h, mat, thick, crenel)
			else:
				w.wall(Vector2(fixed, cur), Vector2(fixed, a), y, h, mat, thick, crenel)
		if door_h > 0.0 and b > a + 0.05 and b - a < 6.5 and h - door_h > 0.05:
			var lh = h - door_h
			var my = y + door_h + lh / 2.0
			if along_x:
				w.box(Vector3((a + b) / 2.0, my, fixed), Vector3(b - a + thick, lh, thick), mat)
			else:
				w.box(Vector3(fixed, my, (a + b) / 2.0), Vector3(thick, lh, b - a + thick), mat)
		cur = b

static func _slab(w: World, x0: float, z0: float, x1: float, z1: float, y: float, mat: String = PALE, depth: float = 18.0, floor_mat: String = "ash_floor", thick: float = 2.0):
	w.floor_(x0, z0, x1, z1, y, floor_mat, thick)
	w.cliff(x0, z0, x1, z1, y, depth, mat)

static func _flight_z(w: World, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, mat: String = PALE):
	var xm = (x0 + x1) / 2.0
	w.stairs(Vector3(xm, y0, z0), Vector3(xm, y1, z1), x1 - x0, "stone_dark")
	for x in [x0 - 0.25, x1 + 0.25]:
		w.rail(Vector3(x, y0, z0), Vector3(x, y1, z1))
		w.box(Vector3(x, (y0 + y1) / 2.0 - 11.0, (z0 + z1) / 2.0), Vector3(1.2, 22, z1 - z0), mat, Vector3.ZERO, false)
	w.box(Vector3(xm, min(y0, y1) - 11.0, (z0 + z1) / 2.0), Vector3(x1 - x0, 20, z1 - z0), mat, Vector3.ZERO, false)

static func hw_light(w: World, pos: Vector3):
	w.hw("lantern_standing", pos, 0.0, 1.2, 0.3)
	w.glow(pos + Vector3(0, 1.5, 0), COLD, 1.2, 8.0)


# ---------------------------------------------------------------- A: Tor-Hof und die offenen Höfe

static func _torhof(w: World):
	w.spawn("k_start", ort(0, -2.5, 0.1), 0.0)
	w.bonfire("k_tor", ort(7.2, 1.2), "Tor der Schattenkluft")
	# Ruinierte Ringmauer, dazwischen bricht der Fels herein
	mauer(w, [[-15.6, -9.5], [-16.2, -4.6]], 2.8, PALE, 0.35, 0.9)
	mauer(w, [[-16.2, 4.6], [-15.8, 10.5], [-14.2, 13.4]], 2.4, PALE, 0.45, 0.9)
	mauer(w, [[-15.2, -11.4], [-7, -12.2], [3, -11.6]], 3.0, PALE, 0.4, 0.9)
	mauer(w, [[8, -12.0], [15.6, -10.4]], 2.2, PALE, 0.5, 0.9)
	mauer(w, [[16.4, -9.5], [16.2, 4.4]], 2.6, PALE, 0.4, 0.9)
	mauer(w, [[16.4, 12.6], [15.8, 15.4]], 2.0, PALE, 0.5, 0.9)
	mauer(w, [[-14.6, 15.2], [-4, 16.0], [7, 15.4], [15.4, 15.2]], 2.2, PALE, 0.5, 0.9)
	for s in [-1.0, 1.0]:
		w.hw("lantern_standing", ort(s * 4.6, -8.4), 0.0, 1.3, 0.3)
		w.glow(ort(s * 4.6, -8.4, 1.7), COLD, 1.4, 8.0)
		w.brazier(ort(s * 12.0, -10.0), COLD)
		w.brazier(ort(s * 13.6, 13.6), COLD)
	w.tablet(ort(3.4, 6.2), PI, "Wegweiser am Tor", ["Vor dir gabelt sich die Klamm: Im Osten beginnt der Aufstieg zur Schattenfeste, im Westen lockt der stille Aschenhain.", "Zwei Gitter versperren den Weg zum Drachenhort. Ihre Winden stehen in der Kettenkammer und hoch auf der Zinne der Feste."])
	_crystal(w, ort(7.6, 11.6), 1.2)
	_crystal(w, ort(-13.4, 1.6), 0.9)
	_crystal(w, ort(14.2, 8.6), 1.0)
	_rock(w, -8.2, 10.4, 1.0)
	_rock(w, -6.6, 13.2, 1.4)
	_rock(w, 8.6, 13.6, 1.2, DARK)
	_rock(w, 12.4, -7.4, 0.9)
	_rock(w, -13.4, 8.8, 1.2, DARK)
	_spire(w, -17.2, 11.8, 6.8, 3.2, PALE, ort(-17.2, 11.8).y)
	_spire(w, 17.4, -7.2, 6.0, 2.8, DARK, ort(17.4, -7.2).y)
	w.nature("DeadTree_2", ort(-11.4, -3.2, -0.1), 0.9, -100.0, 0.4)
	w.litter(-14, -10, 14, 14, 0.0, 34, "stone")
	w.litter(-14, -10, 14, 14, 0.0, 12, "bone")
	w.mist(Vector3(0, 0.5, 2), Vector3(28, 2.2, 22), 0.05, Color(0.62, 0.66, 0.74))


# ---- Aschenhain (optional, westlich): drei Feuerschalen und der versiegelte Schrein.
#      Reihenfolge: Wind, Asche, Stein.
static func _aschenhain(w: World):
	var y0: = 0.0
	# Schreinmauer quer durch den Hain, dahinter die kleine Grabkammer
	_wall(w, false, -36, -10, 18, [[1.0, 7.0]], -1.6, 6.8, PALE, 1.2, 6.4)
	_wall(w, true, -1.6, -42.6, -36, [], -1.2, 6.0, PALE, 1.0)
	_wall(w, true, 9.6, -42.6, -36, [], -1.2, 6.0, PALE, 1.0)
	_wall(w, false, -42.6, -1.6, 9.6, [], -1.2, 6.0, PALE, 1.0)
	w._high(Vector3(-39.3, 5.0, 4.0), Vector3(7.4, 0.8, 12.4), "ash_dark")
	w.floor_(-42.4, -1.4, -36.0, 9.4, y0, "ash_dark", 0.6)
	w.barrier("kl_hain", Vector3(-36.0, y0, 4.0), PI / 2.0, 5.8, 4.6, "stein", [])
	w.locked_hint("kl_hain", Vector3(-34.4, y0, 4.0), "Schalenstein untersuchen", "Drei leere Feuerschalen umstehen den Hain. Ihre Ordnung nennt die verwitterte Tafel am Eingang.")
	w.flame_puzzle("kl_hain", [ort(-22.0, 12.5), ort(-30.0, -5.5), ort(-20.0, -6.5)], [1, 0, 2],
		["Schale der Asche", "Schale der Winde", "Schale des Steins"],
		"Die drei Flammen stehen still. Der Schrein im Westen öffnet sich.", [])
	w.tablet(ort(-18.8, 8.0), PI / 2.0, "Tafel im Aschenhain", ["Hier ruht, was der Sturm übrig ließ.", "Der Wind hebt die Asche, die Asche deckt den Stein. Entzünde die Schalen in dieser Ordnung, so gibt der Schrein seinen Frieden her."])
	w.chest("k_hain", Vector3(-40.2, y0, 4.0), PI / 2.0, "glut", 3, "Glutsteine x3")
	w.item("k_hainrunes", Vector3(-38.0, y0, 5.8), "runes", 2500, "Verlorene Seele (2500 Runen)")
	w.brazier(Vector3(-41.2, y0, 2.0), COLD)
	w.brazier(Vector3(-41.2, y0, 6.0), COLD)
	w.glow(Vector3(-39.0, 2.6, 4.0), COLD, 1.4, 9.0)
	_crystal(w, Vector3(-40.8, y0, 8.2), 0.9)
	# Der Hain: Felsboden, Ruinenmauern, tote Bäume
	mauer(w, [[-42.4, -9.6], [-42.8, 0.5]], 2.6, PALE, 0.4, 0.9)
	mauer(w, [[-42.8, 8.0], [-42.4, 17.4]], 2.4, PALE, 0.5, 0.9)
	mauer(w, [[-42.0, -9.8], [-31, -10.4]], 2.2, PALE, 0.5, 0.9)
	mauer(w, [[-24.6, -9.0], [-17.4, -8.2]], 2.6, PALE, 0.45, 0.9)
	mauer(w, [[-42.0, 18.0], [-33.6, 17.0]], 2.4, PALE, 0.5, 0.9)
	mauer(w, [[-26.4, 17.4], [-17.2, 17.8]], 2.0, PALE, 0.55, 0.9)
	w.brazier(ort(-18.0, 16.2), COLD)
	w.brazier(ort(-40.2, -8.4), COLD)
	for p in [[-25.0, 7.0], [-33.4, 12.4], [-27.0, -8.2], [-18.6, -8.0]]:
		w.nature("DeadTree_%d" % [1 + (absi(int(p[0])) % 3)], ort(p[0], p[1], -0.1), w.rf(0.9, 1.25), -100.0, 0.4)
	_crystal(w, ort(-24.0, 15.8), 1.0)
	_crystal(w, ort(-38.8, 15.8), 1.1)
	_crystal(w, ort(-34.0, 2.2), 0.9)
	_rock(w, -24.0, -1.0, 1.0)
	_rock(w, -31.0, 15.4, 1.3, DARK)
	_rock(w, -39.4, 11.4, 1.1)
	_rock(w, -19.4, 14.4, 0.9)
	w.hw("ribcage", ort(-30.8, 3.6, -0.15), 0.6, 5.2, 1.7)
	w.prop("skull_pile", ort(-33.6, -8.2, -0.05), 0.5, Vector3.ONE * 0.8)
	w.litter(-41, -9, -17, 17, 0.0, 26, "stone")
	w.litter(-41, -9, -17, 17, 0.0, 14, "bone")
	w.enemy("hollow", ort(-26.0, 2.4, 0.1), PI)
	w.enemy("hollow", ort(-33.0, 10.0, 0.1), PI)
	w.mist(Vector3(-29, 0.5, 4), Vector3(24, 2.2, 24), 0.055, Color(0.62, 0.66, 0.74))


# ---- B: Ost-Klamm: Felshof mit Gabelung zur Galerie und zum Scherbenhof
static func _ostklamm(w: World):
	mauer(w, [[16.8, 0.9], [22.4, 0.3], [27.2, 1.0]], 2.6, PALE, 0.45, 0.9)
	mauer(w, [[31.0, 1.3], [36.6, -0.2], [41.4, -0.6]], 2.2, PALE, 0.5, 0.9)
	mauer(w, [[42.2, -2.8], [41.8, 1.0], [42.6, 4.8]], 2.4, PALE, 0.45, 0.9)
	mauer(w, [[42.4, 13.2], [41.6, 18.4], [42.2, 23.8]], 2.6, PALE, 0.4, 0.9)
	mauer(w, [[25.6, 24.4], [21.0, 23.0], [16.4, 23.6]], 2.2, PALE, 0.5, 0.9)
	mauer(w, [[33.4, 24.0], [40.6, 24.6]], 2.4, PALE, 0.45, 0.9)
	mauer(w, [[16.4, 12.4], [16.0, 22.6]], 2.4, PALE, 0.5, 0.9)
	mauer(w, [[16.2, 0.6], [16.2, 4.0]], 2.4, PALE, 0.5, 0.9)
	w.prop("pillar_tall", ort(31.0, 11.0, -0.15), 0.4, Vector3.ONE * 0.85, true)
	w.prop("rubble_pile", ort(33.4, 13.4, -0.1), 0.8, Vector3.ONE * 0.9)
	w.tablet(ort(19.6, 14.2), -PI / 2.0, "Tafel in der Ostklamm", ["Geradeaus führen Stufen hinauf zur Galerie und weiter zur Schattenfeste.", "Rechts, hinter dem Felsentor, liegt der Scherbenhof. Wer die stummen Wächter dort richtig ausrichtet, findet mehr als Scherben."])
	for p in [[18.4, 1.4], [40.4, 1.4], [18.4, 22.4], [40.4, 22.4]]:
		w.brazier(ort(p[0], p[1]), COLD)
	_crystal(w, ort(21.0, 17.6), 1.0)
	_crystal(w, ort(37.0, 10.0), 1.1)
	_crystal(w, ort(31.6, 21.4), 0.9)
	_crystal(w, ort(24.0, 4.6), 1.0)
	_rock(w, 22.0, 7.6, 1.2)
	_rock(w, 37.8, 5.2, 1.5, DARK)
	_rock(w, 24.4, 20.0, 1.0)
	_rock(w, 38.6, 19.2, 1.1)
	_rock(w, 34.6, 2.2, 0.9)
	_spire(w, 43.6, 6.0, 7.0, 3.4, PALE, ort(43.6, 6.0).y)
	_spire(w, 15.4, 12.6, 6.0, 3.0, DARK, ort(15.4, 12.6).y)
	_spire(w, 22.0, 25.6, 5.6, 2.8, PALE, ort(22.0, 25.6).y)
	w.nature("DeadTree_1", ort(39.6, 21.4, -0.1), 1.0, -100.0, 0.4)
	w.prop("skull_pile", ort(39.2, 6.6, -0.05), 0.7, Vector3.ONE * 0.8)
	w.litter(17, 1, 41, 23, 0.0, 30, "stone")
	w.litter(17, 1, 41, 23, 0.0, 12, "bone")
	w.enemy("hollow", ort(22.6, 15.8, 0.1), PI)
	w.enemy("hollow", ort(37.2, 14.6, 0.1), PI)
	w.enemy("dog", ort(26.6, 4.4, 0.1), PI)
	w.mist(Vector3(29, 0.5, 10), Vector3(24, 2.2, 18), 0.05, Color(0.62, 0.66, 0.74))


# ---- Scherbenhof (optional, östlich): zwei drehbare Wächterstatuen öffnen den Schrein
static func _scherbenhof(w: World):
	var y0: = 2.75
	_wall(w, false, 60, -6, 18, [[2.0, 10.0]], y0 - 1.6, 7.0, PALE, 1.2, 6.8)
	_wall(w, true, -6, 60, 66, [], y0 - 1.2, 6.0, PALE, 1.0)
	_wall(w, true, 18, 60, 66, [], y0 - 1.2, 6.0, PALE, 1.0)
	_wall(w, false, 66, -6, 18, [], y0 - 1.2, 6.0, PALE, 1.0)
	w._high(Vector3(63.0, y0 + 5.0, 6.0), Vector3(7.4, 0.8, 25.4), "ash_dark")
	w.floor_(60.0, -5.8, 66.0, 17.8, y0, "ash_dark", 0.6)
	w.barrier("kl_scherben", Vector3(60.0, y0, 6.0), PI / 2.0, 7.8, 5.4, "stein", [])
	w.locked_hint("kl_scherben", Vector3(58.4, y0, 6.0), "Wächtertor untersuchen", "Zwei steinerne Wächter stehen im Hof. Ihre Häupter müssen nach Norden und Süden weisen.")
	w.tablet(ort(45.0, 6.0), PI / 2.0, "Tafel im Scherbenhof", ["Die Wächter der Feste halten alle vier Winde in ihren Händen.", "Doch nur zwei Richtungen sind ihnen erlaubt: der erste blickt nach Norden, der zweite nach Süden. Stelle sie so, und das Tor gibt den Schrein frei."])
	w.turn_puzzle("kl_scherben", [ort(50.0, 2.5), ort(50.0, 11.5)], [1, 3], [0, 2],
		"Die steinernen Wächter drehen sich quietschend. Das Tor zum Schrein versinkt.", [], ["Erster Wächter", "Zweiter Wächter"])
	w.chest("k_scherben", Vector3(63.6, y0, 6.0), -PI / 2.0, "ring", "blutring", "Ring der Gier (Talisman)")
	w.item("k_scherbglut", Vector3(62.0, y0, 8.4), "glut", 2, "Glutsteine x2")
	w.brazier(Vector3(61.4, y0, 2.8), COLD)
	w.brazier(Vector3(61.4, y0, 9.2), COLD)
	w.glow(Vector3(63.0, y0 + 2.6, 6.0), COLD, 1.5, 9.0)
	# Ruinenmauern um den Hof
	mauer(w, [[42.4, -5.0], [46.6, -6.2], [50.4, -6.6]], 2.6, PALE, 0.4, 0.9)
	mauer(w, [[56.4, -6.0], [59.0, -5.4]], 2.2, PALE, 0.5, 0.9)
	mauer(w, [[66.4, -5.4], [66.8, 1.0]], 2.4, PALE, 0.45, 0.9)
	mauer(w, [[66.6, 11.0], [66.2, 17.8]], 2.4, PALE, 0.5, 0.9)
	mauer(w, [[66.0, 18.4], [56.0, 18.0]], 2.2, PALE, 0.5, 0.9)
	mauer(w, [[50.0, 17.6], [43.0, 18.2]], 2.6, PALE, 0.4, 0.9)
	w.brazier(ort(44.0, 16.4), COLD)
	w.brazier(ort(64.4, -4.4), COLD)
	w.brazier(ort(44.0, -4.4), COLD)
	_crystal(w, ort(47.0, 15.6), 1.0)
	_crystal(w, ort(56.0, -3.6), 1.0)
	_crystal(w, ort(54.0, 9.2), 1.1)
	_rock(w, 45.6, 10.4, 1.2)
	_rock(w, 55.0, 16.0, 1.3, DARK)
	_rock(w, 64.0, 15.6, 1.1)
	_rock(w, 47.4, -2.4, 0.9)
	_spire(w, 44.0, 10.4, 6.4, 3.0, DARK, ort(44.0, 10.4).y)
	_spire(w, 57.8, 19.4, 6.8, 3.2, PALE, ort(57.8, 19.4).y)
	w.nature("DeadTree_3", ort(57.4, -4.6, -0.1), 1.1, -100.0, 0.4)
	w.nature("DeadTree_2", ort(44.6, 12.6, -0.1), 0.9, -100.0, 0.4)
	w.prop("pillar_tall", ort(54.4, 13.2, -0.15), 0.7, Vector3.ONE * 0.7, true)
	w.hw("ribcage", ort(54.8, -3.6, -0.15), 0.5, 5.0, 1.6)
	w.hw("skull", ort(52.8, 15.6, -0.05), 0.6, 0.9)
	w.litter(43, -5, 65, 17, 0.0, 26, "stone")
	w.litter(43, -5, 65, 17, 0.0, 12, "bone")
	w.enemy("ghoul", ort(46.4, 1.6, 0.1), PI)
	w.enemy("wraith", ort(56.0, 14.6, 0.1), PI)
	w.item("k_scherbknives", ort(44.4, 16.6, 0.02), "knives", 6, "Wurfmesser x6")
	w.mist(Vector3(54, 0.5, 6), Vector3(22, 2.2, 22), 0.055, Color(0.62, 0.66, 0.74))


# ---------------------------------------------------------------- C: Galerie (y = 4)

static func _galerie(w: World):
	_slab(w, -32, 34, 36, 46, 4.0, PALE, 20.0)
	_wall(w, true, 34, -32, 36, [[5.4, 11.6], [27.0, 33.0]], 4.0, 3.2, PALE, 1.2)
	_wall(w, true, 46, -32, 36, [[-27.0, -21.0], [12.0, 22.0]], 4.0, 3.2, PALE, 1.2)
	_wall(w, false, -32, 34, 46, [], 4.0, 3.2, PALE, 1.2)
	_wall(w, false, 36, 34, 46, [], 4.0, 3.2, PALE, 1.2)
	var b1 = ["k_halle", "k_drache"]
	w.barrier("kl_tor", Vector3(2.0, 4.0, 40.0), PI / 2.0, 11.4, 5.5, "gitter", b1)
	w.locked_hint("kl_tor", Vector3(3.8, 4.0, 38.6), "Gitter untersuchen", "Ein schweres Eisengitter sperrt die Galerie. Die Kette führt hinab in die Kettenkammer.", b1)
	w.tablet(Vector3(16.0, 4.0, 44.3), PI, "Verwitterte Tafel", ["Das Gitter der Galerie gehorcht der Winde in der Kettenkammer südlich des Weges.", "Dahinter steigt der Pfad zur Schattenfeste empor."])
	w.hint(Vector3(18, 4, 40), 6.0, "Ein Gitter sperrt die Galerie. Die Winde steht in der Kammer im Süden.")
	w.brazier(Vector3(34.2, 4, 35.4), COLD)
	w.brazier(Vector3(34.2, 4, 44.4), COLD)
	_crystal(w, Vector3(20.0, 4, 43.6), 1.0)
	_crystal(w, Vector3(33.8, 4, 39.6), 1.1)
	hw_light(w, Vector3(5.6, 4, 35.2))
	_rock(w, 6.6, 44.8, 0.9)
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(31.6, 4.0, 35.6), w.rf(0, TAU), Vector3(1.0, 1.4, 1.0), true, {"stone": DARK})
	w.litter(4, 35, 35, 45, 4.0, 20, "stone")
	w.litter(4, 35, 35, 45, 4.0, 8, "bone")
	w.enemy("hollow", Vector3(22.0, 4.1, 42.0), PI)
	w.mist(Vector3(19, 4.5, 40), Vector3(30, 2.6, 11), 0.05, Color(0.62, 0.66, 0.74))
	w.brazier(Vector3(-30.4, 4, 35.4), COLD)
	w.brazier(Vector3(-30.4, 4, 44.4), COLD)
	_crystal(w, Vector3(-14.0, 4, 35.6), 1.0)
	_crystal(w, Vector3(-9.0, 4, 43.6), 1.1)
	_crystal(w, Vector3(-29.6, 4, 39.4), 0.9)
	hw_light(w, Vector3(-22.6, 4, 43.6))
	hw_light(w, Vector3(-6.4, 4, 43.6))
	_rock(w, -31.0, 37.4, 1.0)
	_rock(w, -4.4, 35.4, 0.8)
	w.litter(-31, 35, 1, 45, 4.0, 20, "stone")
	w.litter(-31, 35, 1, 45, 4.0, 8, "bone")
	w.enemy("wraith", Vector3(-8, 4.1, 40.4), PI)
	w.enemy("ghoul", Vector3(-26, 4.1, 40.4), PI)
	w.item("k_galrunes", Vector3(-30.2, 4.0, 41.4), "runes", 1500, "Verlorene Seele (1500 Runen)")
	w.mist(Vector3(-15, 4.5, 40), Vector3(34, 2.6, 11), 0.05, Color(0.62, 0.66, 0.74))


# ---- Nordkanzel (y = 4, optional): Aussichtsterrasse mit Blick auf den Drachenkessel
static func _nordkanzel(w: World):
	_slab(w, 8, 46, 34, 60, 4.0, PALE, 20.0)
	_wall(w, false, 8, 46, 60, [], 4.0, 1.4, PALE, 0.9, 0.0, true)
	_wall(w, false, 34, 46, 60, [], 4.0, 1.4, PALE, 0.9, 0.0, true)
	_wall(w, true, 60, 8, 34, [], 4.0, 1.4, PALE, 0.9, 0.0, true)
	w.tablet(Vector3(14.0, 4.0, 58.4), PI, "Kanzelblick", ["Von der Kanzel siehst du hinüber zum Kessel der Schattenkluft, wo der Drache schläft.", "Wer seinen Hort betreten will, muss die Winde hoch oben auf der Zinne der Schattenfeste drehen."])
	w.brazier(Vector3(10.6, 4, 48.4), COLD)
	w.brazier(Vector3(31.4, 4, 48.4), COLD)
	_crystal(w, Vector3(28.0, 4, 57.4), 1.1)
	_crystal(w, Vector3(11.0, 4, 57.2), 1.0)
	_rock(w, 31.6, 54.6, 1.1, DARK)
	_rock(w, 10.4, 52.0, 0.9)
	w.nature("DeadTree_1", Vector3(30.4, 4.0, 58.4), 1.0, -100.0, 0.4)
	w.statue_pair("statue_knight", Vector3(20.0, 4, 56.4), 4.0)
	w.chest("k_kanzel", Vector3(16.0, 4.0, 49.4), PI, "runes", 2200, "Verlorene Seele (2200 Runen)")
	w.item("k_kanzelglut", Vector3(23.6, 4.0, 57.8), "glut", 2, "Glutsteine x2")
	w.enemy("wraith", Vector3(25.0, 4.1, 52.0), PI)
	w.litter(9, 47, 33, 59, 4.0, 14, "stone")
	w.mist(Vector3(21, 4.5, 53), Vector3(24, 2.4, 12), 0.05, Color(0.62, 0.66, 0.74))


# ---- Kettenkammer (y = 4): Kammer über der Ostklamm mit der Winde für das Gitter
static func _kettenkammer(w: World):
	var b1 = ["k_halle", "k_drache"]
	_slab(w, 3, 20, 15, 34, 4.0, PALE, 22.0, "ash_dark")
	_wall(w, true, 20, 3, 15, [], 4.0, 10.0, PALE, 1.4)
	_wall(w, false, 3, 20, 34, [], 4.0, 10.0, PALE, 1.4)
	_wall(w, false, 15, 20, 34, [], 4.0, 10.0, PALE, 1.4)
	w.box(Vector3(8.5, 10.6, 34.0), Vector3(6.2, 6.8, 1.2), PALE)
	w._high(Vector3(9.0, 14.4, 27.0), Vector3(13.6, 0.8, 15.6), "ash_dark")
	w.lever("kl_tor", Vector3(5.6, 4.0, 22.6), "Die Winde ächzt. Das Gitter der Schattenkluft fährt in den Boden.", "Kluftwinde drehen", "winde", b1)
	w.chest("k_scherbe", Vector3(13.2, 4.0, 21.6), -PI / 2.0, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.brazier(Vector3(13.6, 4, 32.4), COLD)
	w.brazier(Vector3(4.6, 4, 30.4), COLD)
	w.torch(Vector3(3.5, 7.4, 26.0), COLD, 0.8)
	w.torch(Vector3(14.5, 7.4, 29.0), COLD, 0.8)
	w.dungeon("table_medium_broken", Vector3(8.5, 4, 25.2), 0.3, 0.7, 0.65)
	w.dungeon("shelf_large", Vector3(14.0, 4, 29.4), -PI / 2.0, 0.65)
	w.prop("skull_pile", Vector3(12.2, 4, 24.6), 0.6, Vector3.ONE * 0.8)
	_crystal(w, Vector3(8.2, 4, 31.2), 1.1)
	w.litter(4, 21, 14, 33, 4.0, 14, "bone")
	w.litter(4, 21, 14, 33, 4.0, 6, "wood")
	w.glow(Vector3(8.5, 7.2, 27), COLD, 1.5, 14.0)
	w.enemy("brute", Vector3(8.4, 4.1, 29.2), PI)
	w.enemy("cultist", Vector3(5.6, 4.1, 31.4), PI)
	w.mist(Vector3(9, 4.8, 27), Vector3(10, 2.4, 12), 0.07, Color(0.62, 0.66, 0.74))


# ---- D: Schattenfeste (y = 8): Vorhof, Ostgang, Wächterhof, Wachstube, Innenraum
static func _feste(w: World):
	# Aufstieg von der Galerie zur Feste
	_flight_z(w, -27, -21, 44.0, 52, 4.2, 8.0)
	_slab(w, -46, 52, 4, 64, 8.0, PALE, 26.0)
	_slab(w, -12, 64, 4, 88, 8.0, PALE, 26.0)
	_slab(w, -68, 52, -46, 76, 8.0, PALE, 26.0)
	_slab(w, 4, 68, 24, 86, 8.0, PALE, 26.0)
	_wall(w, true, 52, -68, 4, [[-27.0, -21.0]], 8.0, 4.0, PALE, 1.4, 3.2)
	_wall(w, false, -68, 52, 76, [], 8.0, 4.0, PALE, 1.4)
	_wall(w, true, 76, -68, -46, [], 8.0, 4.0, PALE, 1.4)
	_wall(w, false, -46, 52, 64, [[56.0, 62.0]], 8.0, 4.0, PALE, 1.4, 3.2)
	_wall(w, false, -46, 64, 76, [], 8.0, 4.0, PALE, 1.4)
	_wall(w, true, 64, -46, -40, [], 8.0, 4.0, PALE, 1.4)
	_wall(w, false, 4, 52, 88, [[73.0, 79.0]], 8.0, 4.0, PALE, 1.4, 3.2)
	_wall(w, true, 88, -12, 4, [[-9.0, -3.0]], 8.0, 4.0, PALE, 1.4)
	_wall(w, false, -12, 86, 88, [], 8.0, 4.0, PALE, 1.4)
	_wall(w, false, 24, 68, 86, [], 8.0, 4.0, PALE, 1.4)
	_wall(w, true, 68, 4, 24, [], 8.0, 4.0, PALE, 1.4)
	_wall(w, true, 86, 4, 24, [], 8.0, 4.0, PALE, 1.4)
	# Vorhof
	w.bonfire("k_halle", Vector3(-16.0, 8.0, 59.0), "Die Schattenfeste")
	w.tablet(Vector3(-20.6, 8.0, 62.4), PI, "Vor der Schattenfeste", ["Die Feste der Schattenwache steht noch, obwohl ihre Wächter längst Asche sind.", "Der Ostgang führt hinab in die Gruft, der Westhof zu den alten Wächtern. Auf der Zinne im Inneren dreht sich die Winde des Hortgitters."])
	w.brazier(Vector3(-31.6, 8, 62.2), COLD)
	w.brazier(Vector3(-22.4, 8, 62.2), COLD)
	w.brazier(Vector3(-44.4, 8, 53.8), COLD)
	w.brazier(Vector3(2.4, 8, 53.8), COLD)
	w.brazier(Vector3(2.4, 8, 62.4), COLD)
	hw_light(w, Vector3(-30.6, 8, 63.0))
	hw_light(w, Vector3(-23.4, 8, 63.0))
	_crystal(w, Vector3(-38.6, 8, 62.8), 1.0)
	_crystal(w, Vector3(-6.0, 8, 54.4), 1.0)
	_crystal(w, Vector3(-42.0, 8, 58.0), 0.9)
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(-45.0, 8.0, 62.6), w.rf(0, TAU), Vector3(1.2, 1.8, 1.2), true, {"stone": PALE})
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(-44.6, 8.0, 56.4), w.rf(0, TAU), Vector3(1.0, 1.5, 1.0), true, {"stone": PALE})
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(2.2, 8.0, 58.2), w.rf(0, TAU), Vector3(1.0, 1.6, 1.0), true, {"stone": DARK})
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(-8.2, 8.0, 55.6), w.rf(0, TAU), Vector3(0.9, 1.4, 0.9), true, {"stone": PALE})
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(-34.0, 8.0, 54.0), w.rf(0, TAU), Vector3(1.1, 1.7, 1.1), true, {"stone": DARK})
	w.nature("DeadTree_3", Vector3(-38.6, 8.0, 53.8), 1.2, -100.0, 0.4)
	w.litter(-45, 53, 3, 63, 8.0, 34, "stone")
	w.litter(-45, 53, 3, 63, 8.0, 14, "bone")
	w.mist(Vector3(-20, 8.5, 58), Vector3(48, 2.6, 11), 0.05, Color(0.62, 0.66, 0.74))
	# Ostgang
	_crystal(w, Vector3(2.6, 8, 70.0), 0.9)
	_crystal(w, Vector3(-10.6, 8, 84.6), 1.0)
	w.brazier(Vector3(-10.4, 8, 66.2), COLD)
	w.brazier(Vector3(2.4, 8, 66.2), COLD)
	hw_light(w, Vector3(-10.6, 8, 76.0))
	w.litter(-11, 65, 3, 87, 8.0, 18, "stone")
	w.litter(-11, 65, 3, 87, 8.0, 8, "bone")
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(2.6, 8.0, 86.4), w.rf(0, TAU), Vector3(1.1, 1.7, 1.1), true, {"stone": PALE})
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(-10.6, 8.0, 71.4), w.rf(0, TAU), Vector3(0.9, 1.4, 0.9), true, {"stone": PALE})
	w.mist(Vector3(-4, 8.5, 76), Vector3(16, 2.4, 22), 0.05, Color(0.62, 0.66, 0.74))
	# ---- Wächterhof (optional, x -68..-46, z 52..76)
	w.brazier(Vector3(-66.6, 8, 54.0), COLD)
	w.brazier(Vector3(-66.6, 8, 74.0), COLD)
	w.brazier(Vector3(-47.4, 8, 74.0), COLD)
	w.tablet(Vector3(-50.4, 8, 57.6), PI / 2.0, "Tafel im Wächterhof", ["Die Schattenwache schwor, den Hort zu hüten, solange ein Funke Glut in ihr bliebe.", "Nun hält nur noch der Drache selbst die Winde gefangen. Oben auf der Zinne liegt ihr Griff."])
	w.chest("k_wtropfen", Vector3(-65.4, 8.0, 73.4), -PI / 2.0, "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.item("k_wrunes", Vector3(-65.8, 8.0, 54.6), "runes", 3500, "Verlorene Seele (3500 Runen)")
	w.statue_pair("statue_knight", Vector3(-58.0, 8, 73.0), 4.0)
	w.prop("pillar_tall", Vector3(-58.0, 8, 55.0), 0.0, Vector3.ONE * 0.8, true)
	w.hw("ribcage", Vector3(-53.0, 8, 66.0), 0.8, 5.6, 1.9)
	w.prop("skull_pile", Vector3(-64.6, 8, 64.0), 0.5, Vector3.ONE * 0.9)
	_crystal(w, Vector3(-47.6, 8, 70.4), 1.0)
	_crystal(w, Vector3(-66.0, 8, 61.0), 1.1)
	_rock(w, -66.6, 67.0, 1.3, DARK)
	_rock(w, -49.0, 53.8, 1.0)
	_rock(w, -51.4, 74.6, 1.2)
	w.nature("DeadTree_2", Vector3(-66.0, 8.0, 58.4), 1.1, -100.0, 0.4)
	w.litter(-67, 53, -47, 75, 8.0, 24, "stone")
	w.litter(-67, 53, -47, 75, 8.0, 12, "bone")
	w.enemy("knight", Vector3(-61.0, 8.1, 58.6), PI)
	w.enemy("gargoyle", Vector3(-55.0, 8.1, 68.8), PI)
	w.mist(Vector3(-57, 8.5, 64), Vector3(20, 2.4, 22), 0.055, Color(0.62, 0.66, 0.74))
	# ---- Wachstube (optional, x 4..24, z 68..86)
	w.brazier(Vector3(5.6, 8, 70.0), COLD)
	w.brazier(Vector3(22.4, 8, 70.0), COLD)
	w.torch(Vector3(10.6, 11.4, 68.6), COLD, 0.8)
	w.torch(Vector3(20.0, 11.4, 85.4), COLD, 0.8)
	w.tablet(Vector3(6.2, 8, 78.8), PI / 2.0, "Tafel in der Wachstube", ["Die Wachen hier haben das Gitter zum Drachenhort nie gesehen.", "Nur die Winde auf der Zinne hob es, und die Zinne erreicht man durch die Feste."])
	w.chest("k_wach", Vector3(21.8, 8.0, 83.4), -PI / 2.0, "glut", 2, "Glutsteine x2")
	w.item("k_knives2", Vector3(6.6, 8.0, 83.0), "knives", 6, "Wurfmesser x6")
	w.dungeon("table_medium_broken", Vector3(13.0, 8, 76.6), 0.4, 0.7, 0.7)
	w.dungeon("shelf_large", Vector3(23.0, 8, 73.4), -PI / 2.0, 0.7)
	w.dungeon("crates_stacked", Vector3(22.6, 8, 78.4), 0.2, 0.6, 0.6)
	w.dungeon("barrel_small_stack", Vector3(5.6, 8, 73.6), 0.3, 0.6, 0.5)
	w.prop("skull_pile", Vector3(18.4, 8, 84.0), 0.6, Vector3.ONE * 0.8)
	_crystal(w, Vector3(10.0, 8, 84.4), 1.0)
	w.litter(5, 69, 23, 85, 8.0, 20, "stone")
	w.litter(5, 69, 23, 85, 8.0, 8, "wood")
	w.glow(Vector3(14, 11.0, 77), COLD, 1.5, 14.0)
	w.enemy("knight", Vector3(14.0, 8.1, 79.6), PI)
	w.enemy("hollow", Vector3(10.0, 8.1, 72.2), PI)
	w.mist(Vector3(14, 8.6, 77), Vector3(17, 2.4, 15), 0.055, Color(0.62, 0.66, 0.74))
	# Gegner Vorhof / Ostgang
	w.enemy("knight", Vector3(-36, 8.1, 56.5), PI)
	w.enemy("hollow", Vector3(-43.0, 8.1, 61.6), PI)
	w.enemy("ghoul", Vector3(-2, 8.1, 70), PI)
	# ---- Die Schattenfeste selbst (y = 8, Innenraum)
	_slab(w, -40, 64, -12, 86, 8.0, PALE, 26.0, "ash_dark")
	var S = "stone_dark"
	_wall(w, true, 64, -40, -12, [[-29.0, -25.0]], 8.0, 11.0, S, 1.4, 5.2)
	_wall(w, false, -40, 64, 86, [], 8.0, 11.0, S, 1.4)
	_wall(w, true, 86, -40, -12, [[-29.0, -23.0]], 8.0, 11.0, S, 1.4)
	_wall(w, false, -12, 64, 86, [], 8.0, 11.0, S, 1.4)
	_wall(w, false, -32, 64, 86, [[67.4, 70.8], [79.5, 82.5]], 8.0, 10.0, S, 1.0, 4.6)
	_wall(w, true, 74, -32, -20, [[-28.0, -24.4]], 8.0, 10.0, S, 1.0, 4.6)
	_wall(w, false, -20, 64, 86, [[67.4, 70.8]], 8.0, 10.0, S, 1.0, 4.6)
	w._high(Vector3(-26.0, 18.4, 75.0), Vector3(29.6, 0.8, 23.6), "ash_dark")
	w.prop("pillar", Vector3(-30.0, 8, 68.6), 0.0, Vector3(0.8, 0.55, 0.8), true)
	w.prop("pillar", Vector3(-22.0, 8, 68.6), 0.0, Vector3(0.8, 0.55, 0.8), true)
	w.brazier(Vector3(-30.8, 8, 72.6), COLD)
	w.brazier(Vector3(-21.2, 8, 72.6), COLD)
	w.dungeon("table_medium_broken", Vector3(-26.0, 8, 71.0), 0.2, 0.7, 0.8)
	w.banner(Vector3(-31.35, 11.2, 70.6), PI / 2.0, "banner_patternA_red", 1.2)
	w.banner(Vector3(-20.65, 11.2, 70.6), -PI / 2.0, "banner_red", 1.2)
	w.litter(-31, 65, -21, 73, 8.0, 12, "stone")
	w.enemy("cultist", Vector3(-30.6, 8.1, 67.2), PI)
	w.glow(Vector3(-26, 11.5, 69), COLD, 1.6, 14.0)
	w.glow(Vector3(-26, 11.0, 77), COLD, 1.3, 12.0)
	# Westkammer (x -40..-32, z 64..74)
	w.brazier(Vector3(-38.8, 8, 66.0), COLD)
	w.dungeon("shelf_large", Vector3(-39.2, 8, 72.4), PI / 2.0, 0.7)
	w.dungeon("crates_stacked", Vector3(-34.4, 8, 65.4), 0.2, 0.6, 0.6)
	w.hw("ribcage", Vector3(-36.6, 8, 72.0), 0.5, 5.4, 1.8)
	w.litter(-39, 65, -33, 73, 8.0, 8, "bone")
	w.enemy("ghoul", Vector3(-36.0, 8.1, 69.6), PI)
	w.glow(Vector3(-36, 11, 69), COLD, 1.3, 10.0)
	# Waffenkammer (x -20..-12, z 64..86)
	w.dungeon("shelf_large", Vector3(-13.0, 8, 69.0), -PI / 2.0, 0.7)
	w.dungeon("shelf_large", Vector3(-13.0, 8, 75.4), -PI / 2.0, 0.7)
	w.dungeon("table_medium_broken", Vector3(-16.0, 8, 84.0), 1.2, 0.7, 0.7)
	w.brazier(Vector3(-13.0, 8, 80.0), COLD)
	w.litter(-19, 65, -13, 85, 8.0, 12, "stone")
	w.litter(-19, 65, -13, 85, 8.0, 6, "bone")
	w.enemy("knight", Vector3(-16.0, 8.1, 76.0), PI)
	w.glow(Vector3(-16, 11.5, 75), COLD, 1.6, 14.0)
	# Treppenhaus (x -32..-20, z 74..86) mit Aufgang zur Zinne
	_treppe(w, -29, -23, 77, 86, 8.0, 13.0)
	w.dungeon("barrel_large", Vector3(-21.0, 8, 78.6), 0.4, 0.55, 0.5)
	w.litter(-31, 75, -21, 76.5, 8.0, 5, "stone")
	w.enemy("assassin", Vector3(-31.0, 8.1, 76.4), PI)
	w.enemy("gargoyle", Vector3(-21.4, 8.1, 82.6), PI)
	w.glow(Vector3(-31, 10.5, 80), COLD, 1.1, 10.0)
	# Nordweststube (x -40..-32, z 74..86): Beute
	w.item("k_glut2", Vector3(-38.0, 8.0, 75.6), "glut", 2, "Glutsteine x2")
	w.item("k_knives", Vector3(-38.2, 8.0, 84.2), "knives", 6, "Wurfmesser x6")
	w.dungeon("shelf_large", Vector3(-39.2, 8, 79.6), PI / 2.0, 0.6)
	w.dungeon("barrel_small_stack", Vector3(-33.4, 8, 84.6), 0.3, 0.6, 0.5)
	w.enemy("gargoyle", Vector3(-35.0, 8.1, 79.6), PI)
	w.glow(Vector3(-36, 11, 80), COLD, 1.3, 10.0)
	w.mist(Vector3(-26, 8.6, 69), Vector3(18, 2.2, 12), 0.05, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(-16, 8.6, 76), Vector3(10, 2.2, 20), 0.05, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(-26, 8.6, 81), Vector3(18, 2.2, 10), 0.05, Color(0.62, 0.66, 0.74))

# Treppe, die durch eine Wand/Decke führt (nur außerhalb des Nav-Netzes)
static func _treppe(w: World, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float):
	var xm = (x0 + x1) / 2.0
	w.stairs(Vector3(xm, y0, z0), Vector3(xm, y1, z1), x1 - x0, "stone_dark")
	for x in [x0 - 0.25, x1 + 0.25]:
		w.rail(Vector3(x, y0, z0), Vector3(x, y1, z1))


# ---- Zinne der Schattenfeste (y = 13): Hortwinde, Truhe, Ausblick
static func _turmdecke(w: World):
	var S = "stone_dark"
	_slab(w, -38, 86, -16, 97, 13.0, PALE, 26.0, "ash_dark")
	# Der Fels unter der Zinne ist abgesenkt (Decke der Feste darunter); der Sockel muss
	# zu sein, sonst läuft man von den Nordhängen unter der Plattform durch die Türlücke
	# der Feste-Mauer hinein. Die Felsmaskierung von _slab steht hier schon, sie braucht nur Kollision.
	w.box(Vector3(-27.0, 5.0, 91.5), Vector3(21.12, 12.0, 10.56), PALE, Vector3.ZERO, true, false)
	_wall(w, true, 86, -38, -16, [[-29.0, -23.0]], 13.0, 3.2, S, 1.0, 0.0, true)
	_wall(w, false, -38, 86, 97, [], 13.0, 3.2, S, 1.0, 0.0, true)
	_wall(w, true, 97, -38, -16, [], 13.0, 3.2, S, 1.0, 0.0, true)
	_wall(w, false, -16, 86, 97, [], 13.0, 3.2, S, 1.0, 0.0, true)
	w.lever("kl_hort", Vector3(-34.5, 13.0, 90.0), "Tief unter der Feste rumpelt ein Riegel. Das Gitter vor dem Drachenhort fährt in den Boden.", "Hortwinde drehen", "winde", ["k_drache"])
	w.chest("k_truhe", Vector3(-20.0, 13.0, 95.4), -PI / 2.0, "runes", 6000, "Verlorene Seele (6000 Runen)")
	w.item("k_glut1", Vector3(-35.6, 13.0, 95.2), "glut", 2, "Glutsteine x2")
	w.brazier(Vector3(-36.4, 13, 87.8), COLD)
	w.brazier(Vector3(-17.6, 13, 87.8), COLD)
	w.brazier(Vector3(-17.6, 13, 95.4), COLD)
	_crystal(w, Vector3(-30.4, 13, 95.4), 1.0)
	_crystal(w, Vector3(-19.0, 13, 91.0), 0.9)
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(-36.8, 13.0, 93.6), w.rf(0, TAU), Vector3(0.8, 1.3, 0.8), true, {"stone": PALE})
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(-17.2, 13.0, 92.6), w.rf(0, TAU), Vector3(0.9, 1.4, 0.9), true, {"stone": DARK})
	w.litter(-37, 87, -17, 96, 13.0, 12, "stone")
	w.enemy("knight", Vector3(-23.0, 13.1, 91.6), PI)
	w.glow(Vector3(-27, 16.5, 92), COLD, 1.7, 18.0)
	# Abstieg zur Gruft
	_flight_z(w, -9, -3, 88, 98, 8.0, 4.0)


# ---- E: Die Gruft (y = 4): unter dem Fels, vier Kammern und die Stille Kammer
static func _gruft(w: World):
	var S = "stone_dark"
	_slab(w, -27, 98, 1, 124, 4.0, PALE, 34.0, "ash_dark")
	_slab(w, -38, 102, -27, 120, 4.0, PALE, 34.0, "ash_dark")
	_wall(w, true, 98, -27, 1, [[-9.0, -3.0]], 4.0, 9.5, S, 1.4)
	_wall(w, false, -27, 98, 124, [[105.0, 110.0]], 4.0, 9.5, S, 1.4, 4.2)
	_wall(w, true, 124, -27, 1, [[-6.0, 0.0]], 4.0, 9.5, S, 1.4)
	_wall(w, false, 1, 98, 124, [], 4.0, 9.5, S, 1.4)
	_wall(w, false, -13, 98, 124, [[105.5, 108.5], [117.5, 120.5]], 4.0, 9.5, S, 1.0, 4.2)
	_wall(w, true, 113, -27, -13, [], 4.0, 9.5, S, 1.0)
	_wall(w, true, 112, -13, 1, [[-8.0, -4.0]], 4.0, 9.5, S, 1.0, 4.2)
	_wall(w, false, -38, 102, 120, [], 4.0, 9.5, S, 1.4)
	_wall(w, true, 102, -38, -27, [], 4.0, 9.5, S, 1.4)
	_wall(w, true, 120, -38, -27, [], 4.0, 9.5, S, 1.4)
	w._high(Vector3(-13.0, 13.9, 111.0), Vector3(29.6, 0.8, 27.6), "ash_dark")
	w._high(Vector3(-32.5, 13.9, 111.0), Vector3(11.6, 0.8, 18.6), "ash_dark")
	# Vorraum (x -13..1, z 98..112)
	w.brazier(Vector3(-11.6, 4, 110.2), COLD)
	w.brazier(Vector3(-0.4, 4, 110.2), COLD)
	w.torch(Vector3(0.35, 7.6, 105.0), COLD, 0.8)
	w.torch(Vector3(-12.35, 7.6, 105.0), COLD, 0.8)
	w.prop("skull_pile", Vector3(-11.6, 4, 99.6), 0.4, Vector3.ONE * 0.8)
	w.litter(-12, 99, 0, 111, 4.0, 14, "bone")
	w.litter(-12, 99, 0, 111, 4.0, 8, "stone")
	w.enemy("hollow", Vector3(-10.0, 4.1, 104.0), PI)
	w.glow(Vector3(-6, 7.8, 104), COLD, 1.5, 14.0)
	# Kammer der Ketten (x -27..-13, z 98..113)
	w.brazier(Vector3(-25.6, 4, 100.2), COLD)
	w.brazier(Vector3(-14.6, 4, 100.2), COLD)
	w.torch(Vector3(-26.35, 7.6, 107.0), COLD, 0.8)
	w.chest("k_gluttruhe", Vector3(-25.2, 4.0, 110.6), PI / 2.0, "glut", 3, "Glutsteine x3")
	w.dungeon("shelf_large", Vector3(-14.0, 4, 111.0), -PI / 2.0, 0.7)
	w.hw("ribcage", Vector3(-17.6, 4, 106.6), 0.7, 5.6, 1.9)
	w.hw("skull", Vector3(-23.4, 4, 102.0), 0.8, 0.9)
	w.litter(-26, 99, -14, 112, 4.0, 12, "bone")
	w.enemy("ghoul", Vector3(-20.0, 4.1, 106.0), PI)
	w.glow(Vector3(-20, 7.8, 105), COLD, 1.5, 13.0)
	# Grabkammer (x -13..1, z 112..124)
	w.box(Vector3(-11.0, 4.5, 118.0), Vector3(2.2, 1.0, 4.6), S)
	w.box(Vector3(-11.0, 5.15, 118.0), Vector3(2.4, 0.3, 4.8), "stone")
	w.brazier(Vector3(-6.0, 4, 121.6), COLD)
	w.torch(Vector3(0.35, 7.6, 122.6), COLD, 0.8)
	w.torch(Vector3(-12.35, 7.6, 113.6), COLD, 0.8)
	w.dungeon("table_medium_broken", Vector3(-1.8, 4, 114.4), 0.9, 0.7, 0.7)
	w.litter(-12, 113, 0, 123, 4.0, 12, "bone")
	w.enemy("brute", Vector3(-5.0, 4.1, 116.6), PI)
	w.enemy("cultist", Vector3(-2.0, 4.1, 120.0), PI)
	w.glow(Vector3(-6, 7.8, 118), COLD, 1.5, 13.0)
	# Schatzkammer (x -27..-13, z 113..124)
	w.item("k_runes1", Vector3(-24.8, 4.0, 121.2), "runes", 4200, "Verlorene Seele (4200 Runen)")
	w.brazier(Vector3(-25.6, 4, 114.6), COLD)
	w.brazier(Vector3(-14.6, 4, 122.4), COLD)
	w.torch(Vector3(-26.35, 7.6, 119.0), COLD, 0.8)
	w.dungeon("shelves", Vector3(-24.0, 4, 118.6), PI / 2.0, 0.8)
	w.dungeon("shelf_large", Vector3(-14.0, 4, 115.2), -PI / 2.0, 0.7)
	w.dungeon("coin_stack_medium", Vector3(-22.2, 4.5, 117.0), 0.4, 0.6)
	w.dungeon("trunk_medium_A", Vector3(-21.0, 4, 113.8), 0.2, 0.7, 0.5)
	w.hw("ribcage", Vector3(-21.8, 4, 122.0), 0.3, 5.0, 1.6)
	w.litter(-26, 114, -14, 123, 4.0, 10, "bone")
	w.enemy("knight", Vector3(-19.0, 4.1, 119.0), PI)
	w.glow(Vector3(-20, 7.8, 118.4), COLD, 1.5, 13.0)
	# Stille Kammer: Sarkophag, Beigaben, ein letzter Wächter
	w.box(Vector3(-35.0, 4.5, 111.0), Vector3(2.2, 1.0, 5.0), S)
	w.box(Vector3(-35.0, 5.15, 111.0), Vector3(2.4, 0.3, 5.2), "stone")
	w.brazier(Vector3(-36.8, 4, 104.6), COLD)
	w.brazier(Vector3(-36.8, 4, 118.4), COLD)
	w.torch(Vector3(-37.35, 7.6, 111.0), COLD, 0.8)
	w.torch(Vector3(-28.0, 7.6, 106.0), COLD, 0.8)
	w.chest("k_still", Vector3(-37.0, 4.0, 108.2), PI / 2.0, "runes", 3200, "Verlorene Seele (3200 Runen)")
	w.item("k_stillglut", Vector3(-37.2, 4.0, 114.4), "glut", 2, "Glutsteine x2")
	w.tablet(Vector3(-29.4, 4.0, 117.4), -PI / 2.0, "Tafel der Stillen Kammer", ["Hier schlief die letzte Wächterin der Feste, bis der Drache ihre Kammer zu seiner eigenen machte.", "Ihr Herzstein ist längst Asche. Was blieb, hütet die Dunkelheit."])
	w.prop("skull_pile", Vector3(-30.2, 4, 104.4), 0.5, Vector3.ONE * 0.9)
	w.prop("skull_pile", Vector3(-31.0, 4, 118.4), 0.7, Vector3.ONE * 0.8)
	w.hw("ribcage", Vector3(-30.4, 4, 114.6), 0.7, 4.8, 1.7)
	_crystal(w, Vector3(-34.4, 4, 103.4), 0.9)
	w.litter(-37, 103, -28, 119, 4.0, 16, "bone")
	w.litter(-37, 103, -28, 119, 4.0, 6, "stone")
	w.enemy("wraith", Vector3(-33.0, 4.1, 106.4), PI)
	w.enemy("ghoul", Vector3(-30.6, 4.1, 116.0), PI)
	w.glow(Vector3(-33, 7.8, 111), COLD, 1.5, 13.0)
	w.mist(Vector3(-33, 4.8, 111), Vector3(10, 2.2, 16), 0.07, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(-6, 4.8, 104), Vector3(14, 2.2, 12), 0.07, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(-20, 4.8, 105), Vector3(13, 2.2, 13), 0.07, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(-6, 4.8, 118), Vector3(13, 2.2, 11), 0.07, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(-20, 4.8, 118), Vector3(13, 2.2, 10), 0.07, Color(0.62, 0.66, 0.74))
	# Aufstieg aus der Gruft zum Hortvorplatz
	_flight_z(w, -6, 0, 124, 132, 4.0, 8.0)


# ---- F: Hortvorplatz (y = 8): Torwand mit Gitter kl_hort, dahinter der Kessel
static func _hortvorplatz(w: World):
	_slab(w, -14, 132, 14, 148, 8.0, PALE, 26.0)
	_wall(w, true, 132, -14, 14, [[-6.0, 0.0]], 8.0, 3.4, PALE, 1.4, 3.0)
	_wall(w, false, -14, 132, 148, [], 8.0, 3.4, PALE, 1.4)
	_wall(w, false, 14, 132, 148, [], 8.0, 3.4, PALE, 1.4)
	_wall(w, true, 148, -14, 14, [[-5.0, 5.0]], 8.0, 3.4, PALE, 1.4)
	_wall(w, true, 142, -14, -5, [], 8.0, 7.0, PALE, 1.4)
	_wall(w, true, 142, 5, 14, [], 8.0, 7.0, PALE, 1.4)
	w.box(Vector3(0, 13.9, 142.0), Vector3(10.4, 1.0, 1.4), PALE)
	var b2 = ["k_drache"]
	w.barrier("kl_hort", Vector3(0, 8.0, 142.0), 0.0, 9.8, 5.8, "gitter", b2)
	w.locked_hint("kl_hort", Vector3(0, 8.0, 140.4), "Gitter untersuchen", "Das Gitter zum Drachenhort ist verriegelt. Eine Winde auf der Zinne der Schattenfeste hebt es.", b2)
	w.tablet(Vector3(9.4, 8.0, 140.6), PI, "Tafel am Hortgitter", ["Hinter dem Gitter liegt der Hort des Schattendrachen.", "Die Winde, die es senkt, steht oben auf der Zinne der Schattenfeste."])
	w.hint(Vector3(0, 8, 136.8), 5.0, "Das Gitter zum Drachenhort ist zu. Die Winde steht oben auf der Schattenfeste.")
	w.brazier(Vector3(-12.4, 8, 133.8), COLD)
	w.brazier(Vector3(12.4, 8, 133.8), COLD)
	w.brazier(Vector3(-12.4, 8, 140.4), COLD)
	w.brazier(Vector3(12.4, 8, 140.4), COLD)
	hw_light(w, Vector3(-6.4, 8, 139.6))
	hw_light(w, Vector3(6.4, 8, 139.6))
	_crystal(w, Vector3(-10.6, 8, 137.6), 1.0)
	_crystal(w, Vector3(11.0, 8, 136.4), 0.9)
	_rock(w, -12.8, 135.4, 1.0)
	_rock(w, 12.4, 138.6, 1.1, DARK)
	_rock(w, 4.2, 134.2, 0.8)
	w.litter(-13, 133, 13, 140, 8.0, 18, "stone")
	w.litter(-13, 133, 13, 140, 8.0, 7, "bone")
	w.enemy("dog", Vector3(-8.6, 8.1, 137.4), PI)
	w.mist(Vector3(0, 8.5, 137), Vector3(27, 2.6, 10), 0.05, Color(0.62, 0.66, 0.74))
	w.brazier(Vector3(-11.6, 8, 146.6), COLD)
	w.brazier(Vector3(11.6, 8, 146.6), COLD)
	_crystal(w, Vector3(-9.4, 8, 144.6), 1.1)
	_crystal(w, Vector3(9.4, 8, 144.6), 1.1)
	hw_light(w, Vector3(-6.6, 8, 146.6))
	hw_light(w, Vector3(6.6, 8, 146.6))
	w.tablet(Vector3(-7.0, 8.0, 144.0), 0.0, "Letzte Schwelle", ["Vor dir liegt der Hort des Schattendrachen. Seit dem Fall der Schattenwache schläft er nicht mehr.", "Wer den Nebel durchschreitet, weckt ihn. Kehr zurück, wenn deine Flasche gefüllt und dein Mut fest ist."])
	_rock(w, -12.8, 143.8, 1.0)
	_rock(w, 12.8, 143.8, 1.0, DARK)
	w.litter(-13, 143, 13, 147, 8.0, 10, "stone")
	w.mist(Vector3(0, 8.5, 145), Vector3(27, 2.4, 7), 0.05, Color(0.62, 0.66, 0.74))
	_flight_z(w, -5, 5, 148, 156, 8.0, 4.0)
	_flight_z(w, -5, 5, 156, 166, 4.0, 0.0)


# ---------------------------------------------------------------- G: Aschegrat und Ostgrat (neue Höhenwege, Startbereich)

static func _grat(w: World):
	var t = ort(-79.0, -25.0)
	# Ruinierte Windwarte auf dem Grat
	w.prop("pillar_tall", t + Vector3(-4.6, -0.1, -4.4), 0.3, Vector3.ONE * 0.85, true)
	w.prop("pillar_tall", t + Vector3(4.4, -0.1, -4.0), 1.2, Vector3.ONE * 0.75, true)
	w.prop("pillar_broken", t + Vector3(4.8, 0, 3.6), 2.0, Vector3.ONE * 0.9, true)
	mauer(w, [[-86.0, -28.6], [-82.4, -31.2]], 2.8, PALE, 0.4, 0.9)
	mauer(w, [[-85.4, -20.6], [-82.2, -17.8]], 2.4, PALE, 0.5, 0.9)
	mauer(w, [[-75.6, -17.4], [-72.2, -19.8]], 2.2, PALE, 0.5, 0.9)
	_spire(w, -84.4, -25.8, 9.0, 3.6, DARK, ort(-84.4, -25.8).y)
	_spire(w, -78.2, -31.4, 7.4, 3.0, PALE, ort(-78.2, -31.4).y)
	w.tablet(ort(-77.2, -21.0, 0.02), PI, "Tafel am Aschegrat", ["Wer dem Wind folgt, steigt über die Asche. Von hier oben sieht man die Feste, den Kessel und den ganzen Weg zurück.", "Die Schattenwache hielt diesen Grat, solange ihr Feuer brannte."])
	w.chest("k_grat", ort(t.x - 2.4, t.z + 1.6), -0.6, "runes", 3000, "Verlorene Seele (3000 Runen)")
	w.item("k_gratglut", ort(t.x + 2.6, t.z - 1.8), "glut", 3, "Glutsteine x3")
	w.brazier(t + Vector3(-4.2, 0, 1.2), COLD)
	w.brazier(t + Vector3(4.0, 0, 1.8), COLD)
	w.glow(t + Vector3(0, 1.8, -0.6), COLD, 1.4, 9.0)
	_crystal(w, t + Vector3(-0.6, 0, 5.2), 0.9)
	_crystal(w, t + Vector3(3.2, 0, -4.8), 1.0)
	w.hw("lantern_standing", t + Vector3(-5.0, 0, 3.4), 0.0, 1.2, 0.3)
	w.glow(t + Vector3(-5.0, 1.5, 3.4), COLD, 1.0, 7.0)
	w.nature("DeadTree_1", ort(-72.6, -12.4, -0.1), 1.0, -100.0, 0.4)
	_rock(w, -74.4, -27.6, 1.3, DARK)
	_rock(w, -82.6, -20.2, 1.1)
	w.litter(-84, -29, -74, -20, 12.6, 18, "stone")
	w.litter(-84, -29, -74, -20, 12.6, 7, "bone")
	w.enemy("wraith", ort(t.x - 1.8, t.z - 2.8, 0.1), PI)
	w.enemy("hollow", ort(t.x + 2.2, t.z + 2.6, 0.1), PI)
	w.mist(Vector3(-79, 13.0, -25), Vector3(18, 2.2, 18), 0.05, Color(0.62, 0.66, 0.74))


static func _ostgrat(w: World):
	var t = ort(89.0, -8.0)
	# Windkanzel über der Klamm
	mauer(w, [[94.6, -14.0], [96.2, -9.0], [95.8, -4.0]], 2.8, PALE, 0.4, 0.9)
	mauer(w, [[94.4, 1.2], [92.0, 4.2]], 2.2, PALE, 0.5, 0.9)
	mauer(w, [[84.0, -15.6], [81.0, -13.0]], 2.4, PALE, 0.5, 0.9)
	_spire(w, 95.6, -0.8, 8.6, 3.4, DARK, ort(95.6, -0.8).y)
	_spire(w, 85.8, -17.0, 7.0, 3.0, PALE, ort(85.8, -17.0).y)
	w.statue_pair("statue_knight", t + Vector3(0.0, 0.0, 4.0), 4.6)
	w.tablet(ort(t.x - 3.6, t.z + 1.2, 0.02), -PI / 2, "Tafel auf dem Ostgrat", ["Hier oben verstummt die Klamm. Unter dir liegen die Feste und der Kessel, über dir nur Wind und Asche.", "Die Wächter von einst zählten von hier die Tage, bis der Drache kam."])
	w.chest("k_ostgrat", ort(t.x + 2.8, t.z + 2.2), PI, "runes", 3200, "Verlorene Seele (3200 Runen)")
	w.item("k_ostglut", ort(t.x - 4.2, t.z + 3.0), "glut", 3, "Glutsteine x3")
	w.brazier(t + Vector3(-4.6, 0, -1.8), COLD)
	w.brazier(t + Vector3(4.4, 0, -2.0), COLD)
	w.glow(t + Vector3(0, 1.8, -0.4), COLD, 1.4, 9.0)
	_crystal(w, t + Vector3(0.4, 0, -5.2), 1.0)
	_crystal(w, t + Vector3(-2.6, 0, 5.6), 0.9)
	w.hw("lantern_standing", t + Vector3(4.6, 0, 4.4), 0.0, 1.2, 0.3)
	w.glow(t + Vector3(4.6, 1.5, 4.4), COLD, 1.0, 7.0)
	w.nature("DeadTree_2", ort(78.0, 13.4, -0.1), 1.0, -100.0, 0.4)
	w.banner(t + Vector3(-4.8, 2.6, 0.4), -PI / 2, "banner_red", 1.1)
	_rock(w, 93.8, 2.6, 1.2, DARK)
	_rock(w, 84.2, -11.8, 1.0)
	w.litter(82, -16, 95, 1, 15.4, 18, "stone")
	w.litter(82, -16, 95, 1, 15.4, 7, "bone")
	w.enemy("wraith", ort(t.x + 2.0, t.z - 2.6, 0.1), PI)
	w.enemy("ghoul", ort(t.x - 2.4, t.z + 1.8, 0.1), PI)
	w.mist(Vector3(89, 15.8, -8), Vector3(20, 2.2, 20), 0.05, Color(0.62, 0.66, 0.74))


# ---------------------------------------------------------------- Drachenkessel (unverändert)

static func _boden_mat() -> ShaderMaterial:
	var m = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/kluft_boden.gdshader")
	m.set_shader_parameter("glow_intensity", 2.2)
	m.set_shader_parameter("glow_radius", 24.0)
	m.set_shader_parameter("glow_center", Vector3(-0.5, 0.0, 178.6))
	m.set_shader_parameter("glow_gain", 1.0)
	return m

static func _arena_rand(w: World):
	var C0 = Vector2(0.0, 167.1)
	var O = Vector2(0.0, 190.0)
	var pts: Array = []
	var a0 = PI + atan2(22.0, 29.1)
	var a1 = PI + atan2(15.3, 33.12)
	for i in 6:
		var a = lerp(a0, a1, float(i) / 5.0)
		pts.append(O + Vector2(cos(a), sin(a)) * 36.5)
	var b0 = PI - atan2(7.6, 33.12)
	var b1 = atan2(7.6, 33.12)
	for i in 18:
		var a = lerp(b0, b1, float(i + 1) / 18.0)
		pts.append(C0 + Vector2(cos(a), sin(a)) * 34.0)
	var c0 = TAU - (a1 - PI)
	var c1 = TAU - (a0 - PI)
	for i in 6:
		var a = lerp(c0, c1, float(i + 1) / 6.0)
		pts.append(O + Vector2(cos(a), sin(a)) * 36.5)
	pts.append(Vector2(8.95, 168.0))
	for i in pts.size() - 1:
		_blocker_wall(w, pts[i], pts[i + 1])
	_blocker_wall(w, Vector2(-29.1, 168.0), Vector2(-8.95, 168.0))
	for s in [-1.0, 1.0]:
		_blocker_wall(w, Vector2(s * 5.2, 148.0), Vector2(s * 5.2, 166.1))
		_blocker_wall(w, Vector2(s * 5.2, 166.1), Vector2(s * 8.95, 166.1))
		_blocker_wall(w, Vector2(s * 8.95, 166.1), Vector2(s * 8.95, 168.0))

static func _nebel_vorhang(w: World):
	if w.fog_gate == null or not is_instance_valid(w.fog_gate):
		return
	var mat = ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/kluft_nebel.gdshader")
	for m in w.fog_gate.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mat

static func _blocker_wall(w: World, a: Vector2, b: Vector2):
	var d = b - a
	var mid = (a + b) * 0.5
	w.blocker(Vector3(mid.x, 4.0, mid.y), Vector3(0.6, 8.0, d.length() + 0.6), atan2(d.x, d.y))

static func _kessel_rock(w: World, x: float, z: float, s: float, mat: String, collide: = false):
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(x, 0.0, z), w.rf(0, TAU), Vector3(s, s * w.rf(1.0, 1.7), s), collide, {"stone": mat})

static func _arena(w: World):
	var c = Vector3(0, 0, 190)
	var boden = _boden_mat()
	_landschaft(w, boden)
	var fmi = w.disc_floor(c, 36.5, "ash_floor", 2.0, boden)
	if fmi != null:
		fmi.add_to_group("kluft_riss")
	_arena_rand(w)
	for s in [-1.0, 1.0]:
		_spire(w, s * 9.6, 157.6, 21.0, 5.4, DARK)
		_spire(w, s * 12.0, 153.4, 14.0, 4.2, PALE)
		_spire(w, s * 8.4, 160.6, 10.5, 3.0, PALE)
		_kessel_rock(w, s * 8.8, 149.6, 1.5, DARK)
		_kessel_rock(w, s * 12.8, 158.6, 1.8, PALE)
		_kessel_rock(w, s * 13.4, 162.6, 1.0, DARK)
		w.brazier(Vector3(s * 7.2, 0, 164.2), COLD)
		w.brazier(Vector3(s * 23.6, 0, 172.6), COLD)
		w.brazier(Vector3(s * 20.2, 0, 195.8), COLD)
		_crystal(w, Vector3(s * 25.8, 0, 183.0), 1.2)
		_crystal(w, Vector3(s * 13.6, 0, 199.6), 0.95)
		_crystal(w, Vector3(s * 10.4, 0, 167.4), 0.9)
	w.litter(-19, 172, 19, 199, 0.0, 22, "bone")
	w.litter(-24, 170, 24, 199, 0.0, 30, "stone")
	for i in 7:
		var a = 0.45 + i * TAU / 7.0
		var p = Vector3(sin(a) * w.rf(15, 21), 0.015, 188.0 + cos(a) * w.rf(10, 14))
		w.deco_box(p, Vector3(w.rf(1.8, 3.4), 0.1, w.rf(1.0, 1.8)), "ash_dark", Vector3(0, w.rf(0, TAU), w.rf(-0.04, 0.04)))
	w.fog(Vector3(0, 0, 168.0), 17.0, "drache", Vector3(0, 0, 187), c, 21.0)
	_nebel_vorhang(w)
	if G.flag("boss_drache"):
		w.bonfire("k_drache", Vector3(0, 0, 199), "Drachenhort")
	w.mist(Vector3(0, 0.7, 162), Vector3(34, 2.4, 10), 0.035, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(0, 0.7, 198), Vector3(44, 2.6, 11), 0.03, Color(0.62, 0.66, 0.74))

static func _landschaft(w: World, boden: Material = null):
	var wand = Lib.wmat("kluft_wand", "rock_alb.jpg", "rock_nrm.jpg", 0.11, Color(0.40, 0.43, 0.5), 0.95, 0.0, 1.5)
	var fern = Lib.wmat("kluft_fern", "rock_alb.jpg", "rock_nrm.jpg", 0.06, Color(0.16, 0.18, 0.22), 0.95, 0.0, 1.4)
	var brocken = Lib.wmat("kluft_brocken", "rock_alb.jpg", "rock_nrm.jpg", 0.35, Color(0.34, 0.37, 0.42), 0.9, 0.0, 1.7)
	var mats = {"Boden": boden if boden != null else _boden_mat(), "Fels": wand, "Grat": wand, "Rand": wand, "Rand2": wand,
		"Ferne1": fern, "Ferne2": fern, "Tuerme": wand, "Nadeln": fern, "Schutt": brocken, "Brocken": wand, "Knochen": Lib.world("bone")}
	var n = Lib.model("res://assets/kluft/landschaft_arena.glb")
	w.deco.add_child(n)
	n.position = Vector3(0, 0.43, 172.1)
	n.rotation.y = PI
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var key = String(mi.name).split("_")[0]
		if mats.has(key):
			mi.material_override = mats[key]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key == "Boden":
			mi.add_to_group("kluft_riss")
	_vorbau(w)


# Die Blender-Landschaft der Arena ist an ihrer Vorderkante (z ≈ 172,5) und an den Seiten
# gerade abgeschnitten. Der Vorbau stellt organische Felsmassen davor, die die Schnittkanten
# verdecken und die Klippen nach Süden auslaufen lassen. Ohne Kollision, nur Kulisse.
static func _vorbau(w: World):
	var r: = RandomNumberGenerator.new()
	r.seed = 90210
	# Höhe der Schnittkante (z ≈ 172,5) je Abstand von der Arenaachse
	const KANTE: = [[34.0, 0.0], [37.0, 0.0], [41.0, 0.3], [46.0, 1.3], [50.0, 3.2], [55.0, 5.2], [60.0, 6.4], [65.0, 6.8], [70.0, 6.4], [75.0, 5.8], [80.0, 4.7], [84.0, 1.5], [87.0, -2.0], [92.0, -5.0]]
	for s in [-1.0, 1.0]:
		var x: = 35.0
		while x < 94.0:
			var kante: float = -5.0
			for k in range(KANTE.size() - 1):
				if x >= KANTE[k][0] and x <= KANTE[k + 1][0]:
					kante = lerpf(KANTE[k][1], KANTE[k + 1][1], (x - KANTE[k][0]) / (KANTE[k + 1][0] - KANTE[k][0]))
					break
			# Auf der Westseite stehen zusätzlich Rand2 und Grat (bis ~36 m) an der Schnittkante
			var oben: float = kante
			if s < 0.0:
				if x >= 54.0 and x <= 72.0:
					oben = maxf(oben, lerpf(24.0, 36.0, 1.0 - absf(x - 66.0) / 12.0))
				elif x > 72.0 and x <= 88.0:
					oben = maxf(oben, 23.0)
			var cx: float = s * (x + r.randf_range(-0.8, 0.8))
			# Untere Reihe: läuft nach Süden in die Tiefe aus und bricht die senkrechte Wand
			var h1: float = clampf(r.randf_range(6.5, 10.5) + maxf(0.0, oben - 4.0) * 0.3, 6.0, 16.0)
			w.prop("rock%d" % (r.randi() % 4), Vector3(cx + r.randf_range(-1.2, 1.2), oben - h1 * 0.85, 168.6 + r.randf_range(-0.9, 0.9)), r.randf_range(0, TAU), Vector3(r.randf_range(4.4, 6.6), h1, r.randf_range(3.8, 5.8)), false, {"stone": DARK if r.randf() < 0.6 else PALE})
			# Obere Reihe: sitzt direkt vor der Schnittkante und überragt sie
			var h2: float = oben + r.randf_range(4.0, 7.0)
			w.prop("rock%d" % (r.randi() % 4), Vector3(cx, oben + 2.5 - h2, 171.4 + r.randf_range(-0.8, 0.8)), r.randf_range(0, TAU), Vector3(r.randf_range(4.0, 6.2), h2, r.randf_range(3.6, 5.2)), false, {"stone": DARK if r.randf() < 0.55 else PALE})
			if r.randf() < 0.65:
				w.prop("rock%d" % (r.randi() % 4), Vector3(cx + r.randf_range(-2.0, 2.0), oben - 1.5 + r.randf_range(-1.0, 1.0), 173.0 + r.randf_range(-0.5, 0.5)), r.randf_range(0, TAU), Vector3(r.randf_range(3.0, 4.6), r.randf_range(4.5, 8.0), r.randf_range(2.8, 4.2)), false, {"stone": DARK if r.randf() < 0.7 else PALE})
			x += r.randf_range(4.8, 6.4)
	# Auch die Seitenkanten (x ≈ ±88) mit Felsbrocken abdecken
	for s in [-1.0, 1.0]:
		for z in [178.0, 188.0, 198.0, 208.0, 218.0]:
			w.prop("rock%d" % (r.randi() % 4), Vector3(s * (89.5 + r.randf_range(-1.0, 1.5)), r.randf_range(2.0, 6.0), z + r.randf_range(-3.0, 3.0)), r.randf_range(0, TAU), Vector3(r.randf_range(5.0, 7.5), r.randf_range(8.0, 13.0), r.randf_range(5.0, 7.5)), false, {"stone": DARK if r.randf() < 0.6 else PALE})


# ---------------------------------------------------------------- Bewuchs und Ferne

static func _gras(w: World):
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var mb: = maske.get_width() - 1
	var r: = RandomNumberGenerator.new()
	r.seed = 4711
	# Kaltes, dürres Kraut und bleiche Pilze: die Klamm ist fast kahl
	const SORTEN: = ["v_sturm_gras1", "v_sturm_gras2", "v_sturm_gras3", "v_gruft_bleich1", "v_gruft_bleich2"]
	var dicht: int = [2, 4, 6][Gfx.v("g_plants")]
	var fern: = {}
	var nah: = {}
	for j in range(1, NZ - 1):
		for i in range(1, NX - 1):
			var c: = j * NX + i
			if _wer[c] < 0 or _art[c] != FREI:
				continue
			var gx: = (_h[c + 1] - _h[c - 1]) / 2.0
			var gz: = (_h[c + NX] - _h[c - NX]) / 2.0
			if gx * gx + gz * gz > 0.6:
				continue
			var p: = Vector3(X0 + i, _h[c], Z0 + j)
			var t: = _wer[c] * 3
			var va: = _ecken[_idx[t]]
			var vb: = _ecken[_idx[t + 1]]
			var vc: = _ecken[_idx[t + 2]]
			var q: = Geometry3D.get_triangle_barycentric_coords(p, va, vb, vc)
			var u: = _uv[_idx[t]] * q.x + _uv[_idx[t + 1]] * q.y + _uv[_idx[t + 2]] * q.z
			var gruen: = maske.get_pixel(int(fposmod(u.x, 1.0) * mb), int(fposmod(u.y, 1.0) * mb)).r > 0.45
			var menge: = 2 + dicht if gruen else (1 if r.randf() < 0.1 else 0)
			for g in menge:
				var dx: = r.randf_range(-0.5, 0.5)
				var dz: = r.randf_range(-0.5, 0.5)
				var sorte: = r.randi() % SORTEN.size()
				var ziel: = fern if g < 2 else nah
				var key: = Vector3i(sorte, floori(p.x / 20.0), floori(p.z / 20.0))
				if not ziel.has(key):
					ziel[key] = []
				var s: = r.randf_range(0.8, 1.3)
				var b: = Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s * 1.2, s * r.randf_range(0.8, 1.3), s * 1.2))
				ziel[key].append(Transform3D(b, p + Vector3(dx, gx * dx + gz * dz - 0.05, dz)))
	for key in fern:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), fern[key], 42.0)
	for key in nah:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), nah[key], 18.0)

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
	for i in 26:
		var a: = i * TAU / 26.0 + r.randf_range(-0.08, 0.08)
		var d: = r.randf_range(215.0, 380.0)
		var s: = r.randf_range(13.0, 26.0)
		var oben: = r.randf_range(6.0, 78.0)
		var hoch: = (oben + 190.0) / 5.42
		var mi: = MeshInstance3D.new()
		mi.mesh = netz
		mi.material_override = st
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, hoch, s)), Vector3(sin(a) * d, oben - 2.29 * hoch, 80 + cos(a) * d))
		halter.add_child(mi)
		if i % 2 == 0 and i > 4:
			w.prop("spire_big" if i % 4 == 0 else "spire_small", Vector3(sin(a + 0.1) * (d - 40), oben * 0.4 - 26.0, 80 + cos(a + 0.1) * (d - 40)), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(1.6, 2.8))
	# Dunkler Grund tief unter der Klamm, damit der Horizont nicht ins Leere fällt
	var mi2 = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(5200, 5200)
	mi2.mesh = pm
	mi2.material_override = Lib.world("ash_dark")
	w.deco.add_child(mi2)
	mi2.position = Vector3(0, -14.0, 80.0)
	# Wahrzeichen: der große Dornenturm über dem Kessel, von fast überall zu sehen
	w.prop("spire_big", Vector3(34, 0, 236), 0.4, Vector3.ONE * 2.6)
	w.prop("spire_big", Vector3(-46, -2, 224), 0.9, Vector3.ONE * 2.1)

