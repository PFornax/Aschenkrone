class_name Aschenhort
# Der Aschenhort. Der Ablauf ist der alte: Stadttor im Süden, Platz um das große Feuer,
# Düsterkirche im Norden, Schmiedeviertel im Westen, Markt im Osten, Friedhof und Gruftstiege
# im Südosten, See mit Mondpforte im Südwesten. Dazu die alten Tore hinüber zu den anderen Gebieten.
# Neu im Osten: die Ostgasse führt vom Markt hinauf zum Ostgarten, und die Grabbucht legt einen
# tieferen Friedhofsteil an. Das Gelände besteht aus dem Felsmodell assets/models/felsen: groß
# gezogen und so gebogen, dass es dem Höhenfeld folgt. In der Stadt und am See bleibt der Fels
# flach (nur sanfte Wellen), damit nichts den Platz oder die Wege verstellt; erst draußen ringsum
# steigt er zu Felswänden auf.
#
# Aufbau wie in vorstadt.gd und friedhof.gd: WEGE, PLAETZE und HOEHEN beschreiben ein Höhenfeld.
# Darauf liegen Pflaster und Bauten, dazwischen wächst der Fels heraus.

const FELS: = "res://assets/models/felsen/felsen.gltf"
const KIRCHE: = "res://assets/kirche/Duesterkirche_26663.glb"

const X0: = -76.0
const Z0: = -64.0
const NX: = 152
const NZ: = 132

# Was auf einer Rasterzelle liegt
enum {FREI, WEG, PLATZ, ZONE, TIEF}

const KIRCHHOEHE: = 2.6

# [Breite, Belag, [[x, z, Höhe], ...]]
const WEGE: = {
	"tor": [7.0, "cobble", [[0, -36, 0], [0, -26, 0], [0, -14, 0], [0, -4, 0]]],
	"kirchstr": [7.0, "cobble", [[0, 6, 0], [0, 12, 0.2], [0, 18, 1.2], [0, 24, 2.2], [0, 30, KIRCHHOEHE], [0, 40, KIRCHHOEHE]]],
	"westweg": [6.2, "cobble", [[-8, -2, 0], [-16, -4, 0], [-26, -8, 0], [-36, -12, -0.5], [-42, -17, 0], [-44.5, -22, 0]]],
	"suedweg": [4.2, "gravel", [[0, -10, 0], [6, -18, 0], [12, -26, 0], [20, -31, 0], [30, -29, 0], [36, -26, 0]]],
	"ostweg": [6.0, "cobble", [[10, 0, 0], [20, -2, 0], [30, -2, 0], [40, 4, 0], [45.5, 9, 0]]],
	"schmied": [4.6, "gravel", [[-12, 4, -0.2], [-22, 8, -0.5], [-32, 8, -0.75], [-39, 5, -0.8]]],
	"nordweg": [4.4, "cobble", [[-10, 21, 1.4], [-22, 25, 1.2], [-34, 28, 0.9], [-42, 31, 0.6]]],
	"kluft": [8.0, "", [[36, -26, 0], [36, -33, -4.0]]],
	"uferweg": [4.4, "cobble", [[-12, -6, 0], [-18, -12, 0], [-23, -19, 0], [-25, -22, 0]]],
	"ostfeld": [5.0, "gravel", [[40, 6, 0], [43, 12, 0]]],
	"schenkeweg": [4.6, "cobble", [[30, 8, 0.3], [32, 16, 0.9], [34, 22, 1.4], [40, 28, 1.8]]],
	"ostgasse": [4.6, "cobble", [[34, 22, 1.4], [41, 19, 1.3], [49, 22, 1.5], [53, 29, 1.8], [53, 37, 1.9], [49, 43, 1.5], [50, 49, 1.7]]],
	"grabbucht": [4.6, "gravel", [[34, -13, 0.0], [42, -17, -0.4], [50, -21, -0.6], [53, -28, -0.8], [52, -34, -0.8]]],
}

# [x, z, Höhe, Radius, Belag ("" = nur ebnen)]
const PLAETZE: = {
	"tor": [0, -22, 0.0, 9.0, "cobble"],
	"platz": [0, 0, 0.0, 14.5, "cobble"],
	"brunnen": [-20, 1, 0.0, 8.5, "cobble"],
	"kirche": [0, 35, KIRCHHOEHE, 19.0, "cobble"],
	"schmied": [-39, 4, -0.8, 8.0, "cobble"],
	"nordwest": [-43, 34, 0.5, 11.5, "cobble"],
	"markt": [30, -1, 0.0, 10.5, "cobble"],
	"feldrand": [41, 13, 0.0, 5.0, "gravel"],
	"pforte": [-45.5, -22, 0.0, 4.5, "cobble"],
	"krypta": [24, -31, 0.0, 5.0, "gravel"],
	"kluftrand": [36, -25.2, 0.0, 3.8, "gravel"],
	"aufzug": [-31, 14, 0.0, 5.0, "cobble"],
	"brunnen2": [23, 10, 0.0, 5.0, "cobble"],
	"schenke": [32, 23, 1.5, 6.5, "cobble"],
	"ostgarten": [52, 47, 1.7, 6.0, "cobble"],
	"kryptahof": [52, -31, -0.8, 7.5, "gravel"],
}

# Zusätzliche Höhen: Felswände ringsum und die Senken der Verbindungsgänge
const HOEHEN: = [[-62, 20, 4.5], [-64, 42, 6.0], [-52, 52, 5.0], [-16, 58, 6.5], [10, 58, 7.0], [30, 58, 6.5], [65, 47, 5.5], [67, 28, 5.0],
	[68, -30, 4.5], [28, 50, 4.0], [-46, 14, 1.2],
	[0, -52, -0.2], [10, -56, -0.3], [-60, -22, -0.2], [-68, -22, -0.3], [60, 2, -0.3], [68, 11, -0.3],
	[26, -45, -4.6], [20, -46, -4.8], [24, -48, -4.8], [19, -48, -4.8], [20, -52, -4.8], [30, -49, -4.8], [36, -58, -4.6]]

# Flächen, die der Fels freihält: Verbindungsgänge und Bauplätze
const ZONEN: = [[-16, -63, 15, -34, ZONE], [-75, -27, -45, -17, ZONE], [44, -12, 74, 15, ZONE], [17, -63, 45, -31, ZONE],
	[-49, 22, -36, 35, ZONE], [-49, 35, -38, 47, ZONE], [-34, 22, -14, 30, ZONE], [15, 26, 25, 34, ZONE], [31, -44, 41, -31, ZONE]]

# Bereiche, in denen der Fels flach bleibt (Stadt, See, Ostviertel). Nur draußen ringsum
# steigt er zu Wänden an, damit keine Felskuppen zwischen Platz, Häusern und Wegen stehen.
const FLACH: = [[-48.0, -6.0, 58.0, 54.0], [-24.0, -38.0, 58.0, -6.0], [-64.0, -45.0, -14.0, -6.0]]

# See: Mitte, Halbachsen. Der Fels bricht hier steil ab, das Wasser steht darin
const SEE: = [-33.0, -22.0, 9.0, 8.0]
const WASSER: = -3.2

const ARENA: = Vector3(0, 0, 0)

static var _d: = PackedFloat32Array()
static var _art: = PackedByteArray()
static var _weit: = PackedFloat32Array()
static var _h: = PackedFloat32Array()
static var _wer: = PackedInt32Array()
static var _ecken: = PackedVector3Array()
static var _uv: = PackedVector2Array()
static var _idx: = PackedInt32Array()


static func build(w: World):
	# Aschengrau und warmes Abendrot, dazwischen das Feuer auf dem Platz
	w.environment({"top": Color(0.08, 0.085, 0.13), "hor": Color(0.74, 0.42, 0.23), "bottom": Color(0.2, 0.17, 0.16), "amb": Color(0.55, 0.5, 0.5), "amb_e": 2.5, "sat": 1.0,
		"sun": Color(1.0, 0.7, 0.44), "sun_e": 1.55, "sun_rot": Vector3(-0.4, 0.9, 0), "fog": Color(0.3, 0.22, 0.2), "fog_d": 0.0085, "fog_sky": 0.3, "vol_d": 0.011})
	w.kill_y = -22
	w.shadow_reach = 1.1
	w.sparsam = true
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
	_platz(w)
	_kirche(w)
	_schmied(w)
	_markt(w)
	_grabstaette(w)
	_ostviertel(w)
	_see(w)
	_ausgaenge(w)
	_bewohner(w)
	_saum(w)
	_gras(w)
	_ferne(w)
	if OS.has_feature("editor"):
		print("Hub: Plan %d ms, Fels %d ms, Rest %d ms" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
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

# 1 = im flachen Bereich, 0 = draußen im Felsring (weicher Übergang über 7 m)
static func _flach(x: float, z: float) -> float:
	var d: = 999.0
	for r in FLACH:
		var dx: = maxf(maxf(r[0] - x, x - r[2]), 0.0)
		var dz: = maxf(maxf(r[1] - z, z - r[3]), 0.0)
		d = minf(d, Vector2(dx, dz).length())
	return 1.0 - smoothstep(4.0, 14.0, d)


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
	var sanft: Array[Vector3] = []
	for k in HOEHEN:
		stuetz.append(Vector3(k[0], k[2], k[1]))
	for n in WEGE:
		for e in strecke(WEGE[n][2], 2.5):
			_stempel(gew, e[0], 0.0, 5.0, 1.0)
		for k in WEGE[n][2]:
			stuetz.append(Vector3(k[0], k[2], k[1]))
			sanft.append(Vector3(k[0], k[2], k[1]))
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		var m: = Vector3(k[0], k[2], k[1])
		_stempel(gew, m, k[3], 4.0, 30.0)
		stuetz.append(m)
		sanft.append(m)
	const G: = 5
	var bx: = NX / G + 2
	var grob: = PackedFloat32Array()
	var grob_sanft: = PackedFloat32Array()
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
			s = 0.0
			g = 0.0
			for k in sanft:
				var q2: = 1.0 / (pow(p.distance_squared_to(Vector2(k.x, k.z)) + 20.0, 1.5))
				s += k.y * q2
				g += q2
			grob_sanft.append(s / g)
	for j in NZ:
		var fz: = float(j % G) / G
		for i in NX:
			var fx: = float(i % G) / G
			var c: = (j / G) * bx + i / G
			var y: = lerpf(lerpf(grob[c], grob[c + 1], fx), lerpf(grob[c + bx], grob[c + bx + 1], fx), fz)
			var y2: = lerpf(lerpf(grob_sanft[c], grob_sanft[c + 1], fx), lerpf(grob_sanft[c + bx], grob_sanft[c + bx + 1], fx), fz)
			y = lerpf(y, y2, _flach(X0 + i, Z0 + j))
			var z: = j * NX + i
			_d[z] = (_d[z] + y * 0.04) / (gew[z] + 0.04)
	# Stiegengraben zur Schattenkluft: der Boden fällt mit der Treppe und bleibt unten tief
	for j in NZ:
		for i in NX:
			var px: = X0 + i
			var pz: = Z0 + j
			if absf(px - 36.0) <= 4.6 and pz <= -26.0 and pz >= -62.0:
				var rand: = maxf(0.0, absf(px - 36.0) - 3.4) * 1.6
				var t: = clampf((-26.0 - pz) / 7.0, 0.0, 1.0)
				var soll: = lerpf(-0.15, -4.4, t) + rand
				_d[j * NX + i] = minf(_d[j * NX + i], soll)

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
	# Der See ist eine Ellipse im Fels, keine Rechteckgrube
	for j in NZ:
		for i in NX:
			var qx: = (X0 + i - SEE[0]) / SEE[2]
			var qz: = (Z0 + j - SEE[1]) / SEE[3]
			if qx * qx + qz * qz <= 1.0:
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
	m.set_shader_parameter("gras_ton", Vector3(0.6, 0.5, 0.3))
	m.set_shader_parameter("stein_ton", Vector3(0.68, 0.62, 0.55))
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
	# In den Freiflächen (Gänge, Bauplätze) bleibt der Fels unter dem Boden
	for j in NZ:
		for i in NX:
			var c: = j * NX + i
			var fy: = feld(X0 + i, Z0 + j)
			if _art[c] == ZONE:
				_h[c] = minf(_h[c], fy - 0.05)
			elif _art[c] == WEG and fy < -3.2:
				_h[c] = minf(_h[c], fy - 0.6)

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
		# Draußen im Ring steigt der Fels zu Wänden an; in der Stadt und am See bleibt er flach,
		# damit keine Felskuppen zwischen Platz, Häusern und Wegen stehen.
		var aussen: float
		if _art[c] == TIEF:
			aussen = minf(rel, -4.0)
		else:
			aussen = minf(rel, -0.14 + maxf(0.0, d - 1.7) * 0.9)
		var innen: float = clampf(rel, -0.32, 0.3) + 0.12 * sin(p.x * 0.33) * cos(p.z * 0.29)
		if _art[c] != FREI:
			innen = minf(innen, -0.12)
		rel = lerpf(aussen, innen, _flach(p.x, p.z))
		if _art[c] == TIEF:
			rel = minf(rel, -4.0)
		p.y = feld(p.x, p.z) + rel
		v[i] = p
		# Trampelerde neben Wegen und Pflaster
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
		if WEGE[n][1] != "":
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


# ---------------------------------------------------------------- Platz um das große Feuer

static func _platz(w: World):
	w.spawn("start", ort(0, 4, 0.1), PI)
	w.bonfire("hub_fire", ort(0, 0), "Aschenhort")
	for i in 28:
		var a = i * TAU / 28
		if i % 7 == 0:
			continue
		var p = Vector3(sin(a) * 4.6, 0, cos(a) * 4.6)
		w.deco_box(ort(p.x, p.z, 0.12), Vector3(0.85, 0.24, 0.45), "stone", Vector3(0, a, 0))
	for i in 56:
		var a = i * TAU / 56
		w.deco_box(ort(sin(a) * 9.5, cos(a) * 9.5, 0.015), Vector3(1.0, 0.04, 0.55), "stone_dark", Vector3(0, a, 0))
	for i in 8:
		var a = i * TAU / 8 + TAU / 16
		var p = Vector3(sin(a) * 11.5, 0, cos(a) * 11.5)
		w.prop("pillar" if i % 3 != 1 else "pillar_broken", ort(p.x, p.z, -0.05), 0.0, Vector3.ONE * 0.9, true)
		if i % 2 == 0:
			w.brazier(ort(sin(a) * 8.2, cos(a) * 8.2))
		else:
			w.bench(ort(sin(a) * 8.0, cos(a) * 8.0), a + PI, 0.9)
	for i in 14:
		w.dungeon("candle_triple", ort(sin(i * 2.4) * (2.2 + i % 3 * 0.35), cos(i * 2.4) * (2.2 + i % 3 * 0.35), 0.03), i, 0.4)
	# Brunnen mit Ritterstatue am Westrand des Platzes
	w.prop("fountain", ort(-20, 2), 0.0, Vector3.ONE * 0.9, true)
	w.prop("statue_knight", ort(-20, 2, 1.0), PI / 2, Vector3.ONE * 0.8)
	for z in [-20.0, -8.0]:
		for x in [-4.6, 4.6]:
			w.lantern(ort(x, z), Color(1.0, 0.64, 0.3), 1.6)
	# Blumen und Gras zwischen dem Pflaster (Ränder des Feuers)
	for i in 14:
		var a = i * TAU / 14 + 0.2
		var p = Vector3(sin(a), 0, cos(a)) * 10.4
		if i % 3 != 1:
			w.vegetation("hub", p.x - 0.7, p.z - 0.7, p.x + 0.7, p.z + 0.7, 0.08, 7, [], 0.55, 0.9)


# ---------------------------------------------------------------- Düsterkirche (Norden)

static func _kirche(w: World):
	var b: = KIRCHHOEHE
	# 8 cm über dem Pflaster, damit Kirchenboden und Pflaster nicht flimmern
	w.kulisse(KIRCHE, Transform3D(Basis(Vector3.UP, PI), Vector3(0, b + 0.08, 36)))
	w.glow(Vector3(0, b + 3.6, 45.0), Color(1.0, 0.66, 0.34), 2.4, 14.0)
	for z in [28.5, 39.0]:
		w.glow(Vector3(0, b + 10.4, z), Color(1.0, 0.62, 0.32), 4.5, 22.0)
	for x in [-11.6, 11.6]:
		w.glow(Vector3(x, b + 4.0, 30.0), Color(1.0, 0.58, 0.3), 1.0, 10.0)
		w.glow(Vector3(x, b + 4.0, 43.0), Color(1.0, 0.58, 0.3), 1.0, 10.0)
	for sx in [-1.0, 1.0]:
		w.torch(Vector3(sx * 6.4, b + 3.0, 19.6))
	# Stufen zum Kirchenvorplatz
	w.stairs(Vector3(0, 0.8, 20.5), Vector3(0, b + 0.02, 24.0), 6.0, "stone")
	w.balustrade(Vector3(-3.1, 0.8, 20.5), Vector3(-3.1, b, 24.0))
	w.balustrade(Vector3(3.1, 0.8, 20.5), Vector3(3.1, b, 24.0))
	w.litter(-12, 22, 12, 46, b + 0.07, 30, "stone", [Rect2(-3, 18, 6, 30)])
	w.litter(-16, 44, -12, 52, b + 0.07, 8, "wood")
	# Ruinierter Kirchhof an der Westseite
	w.ruin(Vector3(-15, b - 0.1, 30), 8, 9, [["haus", 0, 0, 1.35]])
	mauer(w, [[-9, 47], [-11, 51], [-8, 53]], 1.8, "brick_dark", 0.45, 0.6)


# ---------------------------------------------------------------- Schmiedeviertel (Westen)

static func _workbench(w: World, pos: Vector3, yaw: float):
	var b = Basis(Vector3.UP, yaw)
	var add = func(off: Vector3, size: Vector3, mat: String, ry: float = 0.0):
		var n = w.deco_box(pos + b * off, size, "wood", Vector3(0, yaw + ry, 0))
		if mat != "wood":
			n.get_child(0).material_override = Lib.named(mat)
	w.box(pos + Vector3(0, 0.92, 0), Vector3(2.6, 0.14, 1.0), "wood", Vector3(0, yaw, 0))
	for x in [-1.15, 1.15]:
		for z in [-0.38, 0.38]:
			add.call(Vector3(x, 0.43, z), Vector3(0.14, 0.86, 0.14), "wood")
	add.call(Vector3(0, 0.3, 0), Vector3(2.3, 0.07, 0.8), "wood")
	add.call(Vector3(-0.8, 1.03, 0.05), Vector3(0.5, 0.06, 0.07), "wood", 0.4)
	add.call(Vector3(-0.58, 1.07, -0.05), Vector3(0.14, 0.14, 0.26), "darksteel", 0.4)
	for s in [-0.05, 0.05]:
		add.call(Vector3(-0.15, 1.01, s), Vector3(0.62, 0.03, 0.035), "darksteel", s * 2.4)
	for i in 3:
		add.call(Vector3(0.28 + i * 0.1, 1.01, 0.15), Vector3(0.05, 0.03, 0.4), "darksteel", 0.1 * i)
		add.call(Vector3(0.45, 1.01 + i * 0.001, -0.3 + i * 0.13), Vector3(0.85, 0.025, 0.08), "steel", 0.06 * i)
	for i in 3:
		add.call(Vector3(0.95, 1.04 + (0.09 if i == 2 else 0.0), -0.02 + (i % 2) * 0.16), Vector3(0.28, 0.09, 0.12), "bronze")
	add.call(Vector3(-1.15, 1.1, 0.35), Vector3(0.22, 0.22, 0.18), "darksteel")
	add.call(Vector3(-0.5, 0.45, 0), Vector3(0.5, 0.22, 0.4), "leather")
	add.call(Vector3(0.6, 0.42, 0), Vector3(0.6, 0.16, 0.5), "darksteel")
	add.call(Vector3(0, 1.75, -0.62), Vector3(2.4, 0.9, 0.06), "wood")
	for x in [-1.2, 1.2]:
		add.call(Vector3(x, 1.1, -0.62), Vector3(0.1, 2.2, 0.1), "wood")
	for i in 7:
		var x = -0.95 + i * 0.32
		add.call(Vector3(x, 1.75, -0.56), Vector3(0.05, 0.55, 0.04), "darksteel")
		add.call(Vector3(x, 2.02, -0.56), Vector3(0.2 if i % 2 == 0 else 0.1, 0.1, 0.07), "darksteel")

static func _schmied(w: World):
	var b: = -0.8
	# Offene Schmiede mit Esse und Dach
	for x in [-42.0, -33.0]:
		for z in [-1.0, 9.0]:
			w.deco_box(ort(x, z, 1.8 - b), Vector3(0.35, 3.6, 0.35), "wood")
			w.cylinder_col(ort(x, z), 0.3, 3.0)
	for i in 10:
		w.deco_box(ort(-41.5 + i * 0.95, 4.0, 3.85 - b - abs(i - 4.5) * 0.02), Vector3(0.9, 0.14, 11.4), "wood", Vector3(0, 0, -0.09))
	w.box(ort(-41, -1, 0.8 - b), Vector3(2.4, 1.6, 2.0), "brick_dark")
	Fx.fire(w.deco, ort(-41, -1, 1.75 - b), 1.4, Color(1.0, 0.45, 0.1), true)
	w.deco_box(ort(-41.6, -1.5, 3.4 - b), Vector3(1.0, 3.6, 1.0), "brick_dark")
	w.prop("anvil", ort(-36.8, 2.6, -b), PI / 2, Vector3.ONE, true)
	w.prop("anvil", ort(-39.5, 9.0, -b), 0.3, Vector3.ONE * 0.8, true)
	w.dungeon("keg", ort(-40.5, 2.0, -b), 0, 0.7, 0.5)
	w.dungeon("sword_shield_broken", ort(-41, 9.5, -b), 1.0, 0.9)
	w.dungeon("barrel_large", ort(-43.5, 6.0, -b), 0, 0.7, 0.55)
	for i in 6:
		w.prop(["w_longsword", "w_spear", "w_axe", "w_greatsword", "w_maul", "w_claymore"][i], ort(-43.6, -0.5 + i * 0.9, 1.0 - b), PI / 2)
	w.deco_box(ort(-43.7, 1.8, 1.0 - b), Vector3(0.2, 0.2, 6.0), "wood")
	w.lantern(ort(-32, 11))
	_workbench(w, ort(-37.4, 6.0, -b), PI / 2)
	# Hausrat an der Schmiedewand
	for p in [[-44.5, -3.5, "barrel_large"], [-44.2, -2.2, "crates_stacked"], [-44.8, 8.2, "box_large"], [-43.0, 10.8, "keg"], [-31.0, 10.2, "barrel_small_stack"]]:
		w.dungeon(p[2], ort(p[0], p[1], -b), w.rf(0, TAU), 0.7, 0.5)
	for i in 24:
		var p = Vector2(w.rf(-46, -30), w.rf(-4, 11))
		if art(p.x, p.y) == PLATZ:
			continue
		w.deco_box(ort(p.x, p.y, -b + 0.04), Vector3(w.rf(0.1, 0.4), w.rf(0.06, 0.16), w.rf(0.1, 0.35)), "stone_dark", Vector3(w.rf(-0.2, 0.2), w.rf(0, TAU), 0))
	# Wohnhäuser auf der Nordwest-Terrasse
	var y: = 0.5
	w.haus(-47, 24, -38, 34, 6.0, "e", [["gut"]], y)
	w.haus(-47, 36, -40, 46, 7.5, "e", [["haus"]], y)
	for k in [[-47, 24, -38, 34], [-47, 36, -40, 46]]:
		w.box(Vector3((k[0] + k[2]) / 2.0, y - 2.2, (k[1] + k[3]) / 2.0), Vector3(k[2] - k[0] + 0.6, 4.4, k[3] - k[1] + 0.6), "stone_dark")
	for p in [[-36.5, 26.0, "barrel_large"], [-36.2, 28.2, "crates_stacked"], [-38.5, 44.5, "box_large"], [-36.4, 37.0, "trunk_medium_A"]]:
		w.dungeon(p[2], ort(p[0], p[1], 0.0), w.rf(0, TAU), 0.72, 0.5)
	w.lantern(ort(-36.2, 32.5))
	w.lantern(ort(-38.2, 42.0))


# ---------------------------------------------------------------- Markt und Schenke (Osten)

static func _markt(w: World):
	w.stall(ort(34.5, -2.5), 0.0, "cloth_red")
	w.stall(ort(41, -2), 0.0, "cloth_blue")
	w.stall(ort(26, 0), -0.4, "leather")
	var y1: = feld(42.5, 30.0)
	w.haus(38, 24, 47, 36, 7.0, "w", [["gut"]], y1)
	w.haus(30, 28, 36, 36, 5.0, "w", [["huette"]], y1)
	w.box(Vector3(42.5, y1 - 1.6, 30.0), Vector3(11.0, 3.2, 14.0), "stone_dark")
	for p in [Vector2(29, 20), Vector2(36, 21)]:
		var o: = ort(p.x, p.y)
		w.dungeon("table_long_decorated_A", o, 0.0, 0.6, 0.9)
		for x in [-1.3, 1.3]:
			w.dungeon("stool", o + Vector3(x, 0, 1.0), 0, 0.7)
			w.dungeon("chair", o + Vector3(x, 0, -1.1), 0, 0.6)
		w.glow(o + Vector3(0, 2.2, 0), Color(1.0, 0.62, 0.3), 1.0, 6.0)
	for i in 4:
		w.dungeon("keg", ort(33 + i * 1.3, 26.8), 0, 0.7, 0.5)
	w.prop("fountain", ort(22, 12), 0.0, Vector3.ONE * 0.8, true)
	w.prop("cart_burnt", ort(21, -7), 0.7, Vector3.ONE * 0.8, true)
	w.lantern(ort(25, 17))
	w.lantern(ort(43, 4))
	for p in [[40.5, 5.5, "barrel_large"], [42.0, 7.0, "crates_stacked"], [39.5, 9.0, "box_large"], [38.0, 39.0, "barrel_small_stack"], [36.0, 28.5, "trunk_medium_A"], [44.5, 22.0, "keg"], [23.5, -8.5, "crates_stacked"]]:
		w.dungeon(p[2], ort(p[0], p[1]), w.rf(0, TAU), 0.7, 0.5)
	# Wäscheleinen und Wimpel
	for k in [[Vector3(17, 4.2, 16), Vector3(31, 5.0, 26)], [Vector3(-17, 4.2, 12), Vector3(-33, 4.0, 20)], [Vector3(17, 4.5, 4), Vector3(38, 4.0, 24)]]:
		var a0: Vector3 = k[0]
		var b0: Vector3 = k[1]
		a0.y += boden(a0.x, a0.z)
		b0.y += boden(b0.x, b0.z)
		for s in [a0, b0]:
			w.deco_box(Vector3(s.x, s.y - 2.1, s.z), Vector3(0.12, 4.4, 0.12), "wood")
		var d: Vector3 = b0 - a0
		for i in 11:
			var p: Vector3 = a0 + d * ((i + 0.5) / 11.0) + Vector3(0, -sin((i + 0.5) / 11.0 * PI) * 0.6, 0)
			var f = w.deco_box(p, Vector3(0.34, 0.45, 0.02), "wood", Vector3(0, atan2(d.x, d.z) + PI / 2, w.rf(-0.2, 0.2)))
			f.get_child(0).material_override = Lib.named(["cloth_red", "cloth", "cloth_blue"][i % 3])


# ---------------------------------------------------------------- Friedhof und Gruftstiege (Südosten)

static func _grabstaette(w: World):
	# Alte Gräber auf der Fläche zwischen Straße und Fels
	for x in range(19, 47, 3):
		for z in [-22.0, -18.0, -12.0]:
			if (x > 30 and x < 42 and z < -21) or w.rf(0, 1) < 0.25:
				continue
			var gx: float = x + w.rf(-0.5, 0.5)
			var gz: float = z + w.rf(-0.5, 0.5)
			if art(gx, gz) != FREI:
				continue
			var p = ort(gx, gz, -0.04)
			w.hw(["grave_A", "grave_B", "gravestone", "grave_A_destroyed", "gravemarker_A", "gravemarker_B"][w.seed_rng.randi() % 6], p, w.rf(-0.2, 0.2), w.rf(0.85, 1.1), 0.4)
	for x in range(17, 30, 4):
		var p = ort(x, -8.5, -0.05)
		w.hw("fence" if x != 21 else "fence_broken", p, 0.0, 1.0)
		w.blocker(ort(x, -8.5, 0.6), Vector3(3.6, 1.2, 0.25))
	w.hw("crypt", ort(23, -31, -0.1), 0.0, 1.1, 2.6)
	w.hw("shrine_candles", ort(44, -14, -0.1), -PI / 2, 1.0, 0.8)
	w.hw("tree_dead_large", ort(17, -29, -0.2), 1.0, 1.2, 0.5)
	w.hw("tree_dead_medium", ort(45, -20, -0.2), 2.0, 1.3, 0.4)
	w.hw("lantern_standing", ort(29, -15, -0.05), 0.0, 1.2, 0.3)
	w.glow(ort(29, -15, 1.55), Color(1.0, 0.65, 0.3), 1.2, 7.0)
	var o: = ort(20, 30, -0.08)
	w.ruin(o, 8, 7, [["turm", 0, 0, 1.3]])
	# Die Stiege hinunter zur Schattenkluft
	var gf: = -4.0
	w.stairs(Vector3(36, gf, -33), Vector3(36, 0, -26), 8.0)
	w.floor_(32, -36, 40, -33, gf, "cobble", 1.0)
	for x in [31.6, 40.4]:
		w.box(Vector3(x, gf / 2.0, -30.0), Vector3(0.8, 4.8, 12.0), "brick_dark")
		w.balustrade(Vector3(x, 0, -36), Vector3(x, 0, -26))
	w.box(Vector3(36, gf / 2.0, -36.4), Vector3(9.6, 4.8, 0.8), "brick_dark")
	w.balustrade(Vector3(31.6, 0, -36.6), Vector3(40.4, 0, -36.6))
	for x in [33.0, 39.0]:
		w.hw("skull_candle", Vector3(x, gf, -34), 0.0, 1.2)
		w.hw("post_lantern", Vector3(x + signf(x - 36.0) * 0.9, 0, -25), PI / 2, 1.0, 0.25)
	w.glow(Vector3(36, gf + 2.0, -33), Color(0.45, 0.8, 0.65), 1.6, 8.0)


# ---------------------------------------------------------------- Ostviertel und Grabbucht (Osten)

static func _ostviertel(w: World):
	# ---- Grabbucht: tiefer gelegener Friedhofsteil, vom neuen Weg erschlossen
	w.box(Vector3(50.0, -0.9, -14.4), Vector3(16.0, 2.0, 0.9), "brick_dark", Vector3(0, 0.05, 0))
	for x in range(44, 57, 4):
		w.hw("gravemarker_B" if x % 8 == 0 else "gravestone", ort(x + 0.4, -15.1, -0.06), PI + w.rf(-0.15, 0.15), w.rf(0.85, 1.05), 0.0)
	for k in [[42.0, -22.8, 0.3], [46.5, -24.6, -0.5], [54.6, -19.8, 0.8], [56.0, -27.0, 0.1], [45.2, -29.8, -0.2], [56.2, -35.5, 0.5]]:
		var o: = ort(k[0], k[1], -0.06)
		w.hw(["grave_A", "grave_B", "gravestone", "grave_A_destroyed", "gravemarker_A"][absi(int(k[0] + k[1])) % 5], o, k[2], w.rf(0.9, 1.1), 0.4)
	w.hw("crypt", ort(44.0, -34.0, -0.1), 0.0, 1.1, 2.6)
	w.hw("shrine_candles", ort(57.0, -23.0, -0.1), -PI / 2, 1.0, 0.8)
	w.hw("tree_dead_large", ort(38.5, -20.5, -0.2), 0.6, 1.2, 0.5)
	w.hw("tree_dead_medium", ort(56.4, -31.5, -0.2), 1.4, 1.3, 0.4)
	w.hw("lantern_standing", ort(49.0, -27.5, -0.05), 0.0, 1.2, 0.3)
	w.glow(ort(49.0, -27.5, 1.55), Color(1.0, 0.65, 0.3), 1.2, 7.0)
	for k in [[52.5, -18.0, "fence"], [53.5, -18.0, "fence"], [54.5, -18.0, "fence_broken"]]:
		w.hw(k[2], ort(k[0], k[1], -0.05), 0.0, 1.0)
	for k in [[48.0, -33.0, 0.7], [41.5, -26.5, 2.1], [55.0, -24.0, 0.4]]:
		w.hw("bone_A", ort(k[0], k[1], 0.02), k[2], 0.8, 0.0)

	# ---- Ostgarten am Nordostrand, über die neue Gasse erreichbar
	for k in [[55.0, 51.5, "v_hub_baum1", 1.05], [47.2, 51.2, "v_hub_baum2", 0.95], [53.0, 41.8, "v_hub_baum1", 0.9]]:
		w.plant(k[2], ort(k[0], k[1], -0.06), k[3], -100.0, 0.3)
	w.hw("shrine", ort(54.2, 48.6, 0.7), PI, 1.0, 0.6)
	w.bench(ort(48.6, 46.6), -0.7, 0.9)
	w.bench(ort(55.8, 45.0), 2.2, 0.9)
	mauer(w, [[55.8, 51.0], [56.8, 48.2], [56.2, 44.8]], 1.6, "brick_dark", 0.35, 0.55)
	for k in [[46.0, 18.2], [56.0, 30.0], [56.0, 38.0], [46.0, 45.0], [48.2, 49.4]]:
		w.lantern(ort(k[0], k[1]))
	for k in [[48.4, 37.4, "barrel_large"], [48.5, 35.8, "crates_stacked"], [49.0, 40.2, "keg"], [56.2, 25.5, "barrel_small_stack"], [56.4, 16.2, "rubble_half"]]:
		w.dungeon(k[2], ort(k[0], k[1]), w.rf(0, TAU), 0.7, 0.5)


static func _see(w: World):
	var wy: = -3.2
	w.water(-62, -44, -16, -6, wy)
	# Steinplattform mit der Gartentür zum Mondscheingarten (früher die Insel)
	w.floor_(-51, -28, -43.2, -16, 0.0, "cobble", 0.8)
	w.cliff(-51, -28, -43.2, -16, -0.3, 30.0, "rock_dark")
	w.balustrade(Vector3(-51, 0, -28), Vector3(-43.2, 0, -28))
	w.balustrade(Vector3(-51, 0, -16), Vector3(-43.2, 0, -16))
	w.balustrade(Vector3(-51, 0, -28), Vector3(-51, 0, -16))
	w.balustrade(Vector3(-43.2, 0, -28), Vector3(-43.2, 0, -24.2))
	w.balustrade(Vector3(-43.2, 0, -19.8), Vector3(-43.2, 0, -16))
	# Brücke vom Ufer zur Plattform
	w.floor_(-43.2, -24, -23.0, -20, 0.0, "cobble", 0.6)
	for x in [-40.0, -34.0, -28.0]:
		w.box(Vector3(x, -2.3, -22), Vector3(1.4, 3.6, 3.4), "brick_blue", Vector3.ZERO, false)
	w.balustrade(Vector3(-43.2, 0, -24.1), Vector3(-23.0, 0, -24.1))
	w.balustrade(Vector3(-43.2, 0, -19.9), Vector3(-23.0, 0, -19.9))
	for z in [-26.0, -18.0]:
		w.lantern(Vector3(-47.5, 0, z), Color(0.6, 0.75, 1.0), 2.0)
		w.nature("TwistedTree_1", Vector3(-49.0, 0, z + signf(z + 22.0) * 2.0), 0.6, -100.0, 0.4)
	for x in [-35.0, -27.0]:
		w.lantern(Vector3(x, 0, -23.4), Color(0.6, 0.75, 1.0), 1.2)
	w.bench(ort(-21, -5), PI, 1.0)
	w.litter(-22, -34, -14, -8, 0.05, 30, "grass")
	# Fels unter dem Brückenkopf
	w.box(Vector3(-23.4, -2.2, -22), Vector3(2.4, 4.4, 9.0), "rock_dark", Vector3.ZERO, false)
	w.moon(Vector3(-190, 70, -130), 16.0, Color(0.8, 0.88, 1.05))
	# Die Gartentür zum Mondscheingarten
	w.prop("statue_angel", Vector3(-45.3, 4.8, -22), PI / 2, Vector3.ONE * 0.6)
	w.glow(Vector3(-42, 3, -22), Color(0.6, 0.75, 1.0), 1.8, 10.0)


# ---------------------------------------------------------------- Alte Tore und Wege hinaus

static func _ausgaenge(w: World):
	# Vorstadt: großes Stadttor im Süden
	for s in [-1.0, 1.0]:
		w.box(Vector3(s * 5.6, 5.0, -35.5), Vector3(4.0, 10.0, 5.0), "brick")
		for k in 3:
			w.deco_box(Vector3(s * 5.6 - 1.4 + k * 1.4, 10.4, -33.4), Vector3(0.8, 0.9, 0.8), "brick")
		w.banner(Vector3(s * 5.6, 6.5, -32.8), 0.0, "banner_patternA_red", 1.6)
		w.brazier(ort(s * 4.6, -30))
		var oi: = OccluderInstance3D.new()
		var kasten: = BoxOccluder3D.new()
		kasten.size = Vector3(3.4, 8.0, 4.2)
		oi.occluder = kasten
		oi.position = Vector3(s * 5.6, 5.0, -35.5)
		w.deco.add_child(oi)
	w.box(Vector3(0, 8.6, -35), Vector3(7.4, 3.0, 2.0), "brick", Vector3.ZERO, false)
	w.statue_pair("statue_knight", ort(0, -27), 6.5)
	# Mondgarten: Tür auf der Plattform (siehe _see), hier nur der Rauch
	# Felder: verbrannte Straße nach Osten
	for z in [5.6, 12.4]:
		w.box(ort(46.6, z, 2.5), Vector3(1.2, 5.0, 1.2), "wood")
		for x in [37.0, 41.0]:
			w.prop("burnt_beam", ort(x, z + signf(z - 9.0) * 1.2), x, Vector3.ONE * 0.8, true)
	w.deco_box(ort(46.6, 9.0, 5.2), Vector3(0.8, 0.6, 8.6), "wood")
	w.prop("scarecrow", ort(43, 15.5), -PI / 2)
	for i in 30:
		w.prop("dead_wheat", ort(w.rf(37, 46), w.rf(13, 18) if i % 2 == 0 else w.rf(1.5, 4.5)), w.rf(0, TAU))
	w.deco_box(ort(41, 11, 0.02), Vector3(12, 0.03, 5.0), "gravel")
	w.brazier(ort(44, 13.5), Color(1.0, 0.3, 0.05))
	# Sturmfeste: alter Aufzug an der Westseite
	w.stairs(Vector3(-30, 0, 14), Vector3(-42, 6, 14), 5.0)
	w.box(Vector3(-36.0, -0.5, 14.0), Vector3(12.0, 4.0, 5.0), "stone_dark", Vector3.ZERO, false)
	w.floor_(-47.5, 10, -42, 18, 6.0, "wood", 0.5)
	w.box(Vector3(-44.8, 2.2, 14), Vector3(5.0, 6.6, 7.0), "brick_dark")
	w.balustrade(Vector3(-42, 6, 10), Vector3(-47.5, 6, 10))
	w.balustrade(Vector3(-42, 6, 18), Vector3(-47.5, 6, 18))
	for z in [11.7, 16.3]:
		w.rail(Vector3(-30, 0, z + signf(z - 14.0) * 0.2), Vector3(-42, 6, z + signf(z - 14.0) * 0.2))
		w.box(Vector3(-47, 9.5, z), Vector3(0.4, 7.0, 0.4), "wood")
		w.deco_box(Vector3(-46.2, 16.0, z), Vector3(0.08, 7.0, 0.08), "iron")
	w.deco_box(Vector3(-46.4, 13.0, 14), Vector3(1.6, 0.5, 5.4), "wood")
	w.lantern(Vector3(-43, 6, 17), Color(0.7, 0.8, 1.0), 1.6)
	# Schattenkluft: am Fuß der alten Grufttreppe (südwestlicher Felsfuß)
	var k: = ort(-16.5, -36.2)
	for s in [-1.0, 1.0]:
		w.prop("pillar_tall", ort(-16.5 + s * 3.4, -36.2, -0.2), 0.0, Vector3(0.85, 0.8, 0.85), true)
		w.brazier(ort(-16.5 + s * 2.7, -34.4), Color(0.6, 0.75, 1.0))
		w.hw("skull_candle", ort(-16.5 + s * 3.4, -34.2), s * 0.3, 1.2)
	w.prop("skull_pile", ort(-20.2, -36.2, -0.05), 0.4, Vector3.ONE * 0.9)
	w.prop("rubble_pile", ort(-13.0, -36.4, -0.05), 1.2, Vector3.ONE * 0.8)
	w.glow(k + Vector3(0, 3.0, 0.8), Color(0.5, 0.68, 1.0), 1.8, 11.0)
	# Flüsterwald: Pfad unter toten Bäumen am Nordosthang
	for s in [-1.0, 1.0]:
		var p = ort(37 + s * 2.8, 51.5, -0.15)
		w.trunk(p + Vector3(0, 0.15, 0), 0.75, 6.5, true)
		w.root_(p + Vector3(0, 5.7, 0), ort(37 - s * 0.6, 51.3, 6.6), 0.3)
		for j in 4:
			w.nature("Pine_%d" % [1, 3, 5][j % 3], ort(37 + s * (4.5 + (j % 2) * 2.2), 51.0 - j * 3.0, -0.15), w.rf(0.8, 1.2), -100.0, 0.45)
	w.glow(ort(37, 49, 3.0), Color(0.55, 0.9, 0.55), 1.3, 9.0)
	# Sonnensteig: Pilgertreppe am Nordwesthang
	var p0: = 0.5
	w.stairs(Vector3(-34, p0, 34), Vector3(-34, p0 + 5.0, 45), 6.0)
	w.floor_(-40, 45, -28, 53.5, p0 + 5.0, "rock", 0.6)
	w.box(Vector3(-34, 2.6, 49.4), Vector3(11.6, 5.2, 8.4), "rock_dark")
	w.balustrade(Vector3(-40, p0 + 5.0, 45), Vector3(-37, p0 + 5.0, 45))
	w.balustrade(Vector3(-31, p0 + 5.0, 45), Vector3(-28, p0 + 5.0, 45))
	w.balustrade(Vector3(-40, p0 + 5.0, 45), Vector3(-40, p0 + 5.0, 53.5))
	w.balustrade(Vector3(-28, p0 + 5.0, 45), Vector3(-28, p0 + 5.0, 53.5))
	w.rail(Vector3(-37.2, p0, 34), Vector3(-37.2, p0 + 5.0, 45))
	w.rail(Vector3(-30.8, p0, 34), Vector3(-30.8, p0 + 5.0, 45))
	for s in [-1.0, 1.0]:
		w.box(Vector3(-34 + s * 2.4, p0 + 7.6, 52), Vector3(0.5, 5.2, 0.5), "wood")
		for j in 5:
			var f = w.deco_box(Vector3(-34 + s * (2.6 - j * 0.45), p0 + 9.4 - sin(j / 5.0 * PI) * 0.4, 50), Vector3(0.35, 0.5, 0.02), "wood")
			f.get_child(0).material_override = Lib.named(["cloth_red", "cloth_white", "cloth_blue"][j % 3])
	w.deco_box(Vector3(-34, p0 + 10.2, 52), Vector3(6.6, 0.45, 0.8), "wood")
	w.glow(Vector3(-34, p0 + 8.5, 50), Color(1.0, 0.82, 0.5), 2.0, 10.0)
	# Die alten Tore führen nirgends mehr hin: Wegsteine nennen den Weg zu Fuß
	w.tablet(ort(32.6, -23.5), 0.0, "Alte Grufttreppe", ["Der Weg in die Gruft ist eingestürzt. Er führt jetzt durch die Vorstadt, hinter dem Glockenhof.", "Unten hat sich eine kalte Spalte aufgetan: die Schattenkluft."])
	w.tablet(ort(-28.5, 17.5), -PI / 2, "Stillgelegter Aufzug", ["Die Winde ist gerissen.", "Zur Sturmfeste gelangt man über die Hundert-Tage-Felder, hinter dem Thron aus Asche."])
	w.tablet(ort(34.0, 39.0), PI, "Zugewachsener Pfad", ["Der Wald hat den Pfad verschlungen.", "Ein anderer führt vom Marktviertel der Vorstadt nach Westen in den Flüsterwald."])
	w.tablet(ort(-30.5, 31.0), PI, "Verwehter Pilgerpfad", ["Oben ist der Steig abgebrochen.", "Die Pilger gehen heute durch den Sternengarten des Mondscheingartens."])


# ---------------------------------------------------------------- Bewohner

static func _bewohner(w: World):
	w.npc("hueterin", ort(3.6, 2.0), -2.2)
	w.npc("schmied", ort(-36.0, 4.4), PI / 2)
	w.npc("kraemer", ort(34.5, -3.6), 0.0)
	w.npc("lenz", ort(30.5, 17.8), PI)
	if G.flag("npc_mira"):
		w.npc("mira", ort(40, -5.5), -0.6)
	if G.flag("npc_gawen"):
		w.npc("gawen", ort(-27, -3.6), 2.6)
	if G.flag("npc_morwen"):
		w.npc("morwen", ort(27, -26), 0.4)
	if G.flag("npc_orin"):
		w.npc("orin", ort(-35, -2.5), PI / 2)


# ---------------------------------------------------------------- Mauern, Bäume, Kleinkram

static func _saum(w: World):
	# Äußere Mauern der Stadt, an den Fels gelehnt (im Osten um das Ostviertel erweitert)
	w.side(true, -38, -24, 58, [], 6.0, "brick", 0.0, 1.0)
	w.side(false, 58, -38, 54, [], 6.0, "brick", 0.0, 1.0)
	w.side(true, 54, -48, 58, [], 6.0, "brick", 0.0, 1.0)
	w.side(false, -48, -6, 54, [], 6.0, "brick", 0.0, 1.0)
	for x in range(-44, 58, 11):
		w.prop("buttress", Vector3(x, boden(x, 54), 53.2), PI, Vector3(1.0, 0.8, 1.0))
		if x > -20 and absf(x) > 6.0 and (x < 30 or x > 42):
			w.prop("buttress", Vector3(x, boden(x, -38), -37.2), 0.0, Vector3(1.0, 0.8, 1.0))
	for z in range(-28, 50, 13):
		if art(57.2, z) == FREI:
			w.prop("buttress", Vector3(57.2, boden(57.2, z), z), -PI / 2, Vector3(1.0, 0.8, 1.0))
	# Zerfallene Feldmauern an den Rändern
	mauer(w, [[-30, 44], [-34, 49], [-38, 47]], 1.8, "brick_dark", 0.5, 0.6)
	mauer(w, [[16, 40], [20, 44], [21, 49]], 1.6, "brick_dark", 0.55, 0.55)
	mauer(w, [[-10, -32], [-14, -29], [-19, -30]], 1.4, "brick_dark", 0.6, 0.55)
	# Junge Bäume, die trotz allem austreiben
	for p in [[-17.0, -28.0, "v_hub_baum1", 1.0], [17.0, 46.0, "v_hub_baum1", 0.95], [-18.0, 45.0, "v_hub_baum2", 1.1], [30.0, -14.0, "v_hub_baum2", 0.9]]:
		var o: = ort(p[0], p[1], -0.06)
		w.plant(p[2], o, p[3], -100.0, 0.32)
		if p[0] < 0 or p[0] > 25:
			for i in 10:
				var a = i * TAU / 10
				w.deco_box(ort(p[0] + sin(a) * 1.5, p[1] + cos(a) * 1.5, 0.12), Vector3(1.0, 0.28, 0.3), "stone", Vector3(0, a, 0))
	# Kleinkram entlang der Wege
	var r: = RandomNumberGenerator.new()
	r.seed = 5150
	for n in WEGE:
		if n == "kluft":
			continue  # Stiege und Durchgang bleiben frei von Dornen, Fässern und Schutt
		var pkt: = strecke(WEGE[n][2], 1.0)
		for s in [-1.0, 1.0]:
			var i: = r.randi_range(2, 6)
			while i < pkt.size() - 2:
				var e: Array = pkt[i]
				var quer: Vector3 = Vector3(e[1].z, 0, -e[1].x) * s
				var p: Vector3 = e[0] + quer * (float(WEGE[n][0]) / 2.0 + 1.0)
				if art(p.x, p.z) != FREI or _nabe(p.x, p.z):
					i += 2
					continue
				var z: = r.randf()
				if z < 0.3:
					w.prop("rubble", ort(p.x, p.z, -0.05), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.5, 1.0))
					i += 4
				elif z < 0.5:
					w.plant("v_stadt_dorn2", ort(p.x + quer.x * 1.6, p.z + quer.z * 1.6, -0.05), r.randf_range(1.6, 2.6))
					w.plant("v_stadt_dorn1", ort(p.x, p.z, -0.05), r.randf_range(1.2, 2.0))
					i += 4
				elif z < 0.65:
					w.hw("bone_A", ort(p.x, p.z, 0.02), r.randf_range(0, TAU), r.randf_range(0.5, 0.9), 0.0)
					i += 3
				else:
					w.dungeon(["barrel_large", "crates_stacked", "box_large", "keg", "rubble_half"][r.randi() % 5], ort(p.x, p.z), r.randf_range(0, TAU), 0.7, 0.5)
					i += 5

# Nahe an festen Szenen (Plätze, Kirche, Markt) bleibt der Wegrand frei
static func _nabe(x: float, z: float) -> bool:
	for k in [[0.0, 0.0, 17.0], [0.0, 35.0, 21.0], [30.0, 0.0, 14.0], [-39.0, 5.0, 10.0], [-43.0, 34.0, 13.0], [31.0, -16.0, 12.0], [-33.0, -22.0, 13.0], [36.0, -34.0, 8.0]]:
		if Vector2(x, z).distance_to(Vector2(k[0], k[1])) < float(k[2]):
			return true
	return false


# ---------------------------------------------------------------- Bewuchs auf dem Fels

# Stiege, Vorplatz und Mündung zur Schattenkluft bleiben ganz ohne Bewuchs
static func _kluft_frei(x: float, z: float) -> bool:
	return z >= -40.0 and z <= -19.0 and absf(x - 36.0) <= 6.5

static func _gras(w: World):
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var mb: = maske.get_width() - 1
	var r: = RandomNumberGenerator.new()
	r.seed = 4711
	const SORTEN: = ["v_hub_gras1", "v_hub_gras1", "v_hub_blume1", "v_hub_blume3", "v_hub_busch2", "v_hub_blume2", "v_hub_busch1"]
	var dicht: int = [2, 5, 8][Gfx.v("g_plants")]
	var fern: = {}
	var nah: = {}
	for j in range(1, NZ - 1):
		for i in range(1, NX - 1):
			var c: = j * NX + i
			if _wer[c] < 0 or _art[c] != FREI or _kluft_frei(X0 + i, Z0 + j):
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
			var menge: = 3 + dicht if gruen else (1 if r.randf() < 0.22 else 0)
			for g in menge:
				var dx: = r.randf_range(-0.5, 0.5)
				var dz: = r.randf_range(-0.5, 0.5)
				var z: = r.randi() % 100
				var sorte: = z % 2 if z < 40 else (2 + z % 4 if z < 85 else 6)
				var ziel: = fern if g < 3 else nah
				var key: = Vector3i(sorte, floori(p.x / 20.0), floori(p.z / 20.0))
				if not ziel.has(key):
					ziel[key] = []
				var s: = r.randf_range(0.85, 1.4) * (1.0 if sorte < 2 else 0.85)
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
	r.seed = 29
	for i in 22:
		var a: = i * TAU / 22.0 + r.randf_range(-0.08, 0.08)
		var d: = r.randf_range(190.0, 340.0)
		var s: = r.randf_range(12.0, 24.0)
		var oben: = r.randf_range(4.0, 62.0)
		var hoch: = (oben + 170.0) / 5.42
		var mi: = MeshInstance3D.new()
		mi.mesh = netz
		mi.material_override = st
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, hoch, s)), Vector3(sin(a) * d, oben - 2.29 * hoch, 20 + cos(a) * d))
		halter.add_child(mi)
		if i % 2 == 0:
			w.prop("spire_big" if i % 4 == 0 else "spire_small", Vector3(sin(a + 0.1) * (d - 40), oben * 0.4 - 26.0, 20 + cos(a + 0.1) * (d - 40)), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(1.6, 2.8))
	w.prop("cathedral", Vector3(-10, -12, 105), 3.0, Vector3.ONE * 1.3)
	w.prop("spire_big", Vector3(72, -14, 40), 0.0, Vector3.ONE * 1.8)
	w.prop("spire_big", Vector3(-78, -16, 20), 0.6, Vector3.ONE * 2.2)
	w.prop("spire_small", Vector3(58, -6, -55), 0.0, Vector3.ONE * 2.2)
	w.vista(Vector3(0, 0, 8), 115.0, 150.0, -22.0, "rock_dark", "rock_dark", 40, 28.0)
	w.cloud_sea(Vector3(0, 0, 8), -15.0, Color(0.34, 0.22, 0.18, 0.7), Color(0.17, 0.11, 0.1), 60.0, 380)
