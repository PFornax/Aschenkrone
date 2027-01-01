class_name Vorstadt
# Die Gefallene Vorstadt. Der Ablauf ist der alte (Tor, Brunnenplatz, Friedhof, Dächer der Oberstadt,
# Zugbrücke, Glockenplatz, Markt, Kanal, Glockenhof), das Gelände besteht aber aus dem Felsmodell
# assets/models/felsen: riesig gezogen und so gebogen, dass es dem Höhenfeld der Gassen folgt.
#
# Aufbau: WEGE, PLAETZE und HOEHEN beschreiben ein Höhenfeld. Darauf liegen Pflaster und Häuser,
# dazwischen wächst der Fels heraus. Ein Raster von einem Meter merkt sich, was wo liegt.

const FELS: = "res://assets/models/felsen/felsen.gltf"
const KIRCHE: = "res://assets/kirche/Duesterkirche_26663.glb"

const X0: = -160.0
const Z0: = -50.0
const NX: = 320
const NZ: = 330

# Was auf einer Rasterzelle liegt
enum {FREI, WEG, PLATZ, HAUS, ZONE, TIEF, BETT}

# [Breite, Belag, [[x, z, Höhe], ...]]
const WEGE: = {
	"tor": [7.0, "cobble", [[0, -8, 0], [0, 4, 0], [2, 18, 0.3], [8, 34, 1.4], [8, 50, 2.8], [2, 66, 4.2], [-6, 82, 5.2]]],
	"bruecke_s": [8.0, "cobble", [[-7, 106, 5.3], [-3, 117, 5.0], [0, 128.5, 5.0]]],
	"bruecke_n": [8.0, "cobble", [[0, 145.5, 5.0], [0, 156, 5.5]]],
	"glockentor": [8.0, "cobble", [[0, 180, 6.0], [0, 192, 6.0]]],
	"friedhofsweg": [4.6, "gravel", [[-20, 97, 5.4], [-34, 102, 7.2], [-48, 109, 9.6], [-62, 108, 11.6], [-73, 104, 13.0]]],
	"handwerker": [5.4, "cobble", [[6, 40, 1.9], [-8, 38, 0.6], [-24, 36, -1.4], [-40, 40, -2.8], [-52, 48, -3.0]]],
	"hohlweg": [4.2, "gravel", [[-58, 56, -2.6], [-70, 64, 0.2], [-76, 76, 5.0], [-68, 90, 9.6], [-62, 106, 11.5]]],
	"oberstadt": [5.4, "cobble", [[23.5, 95, 9.6], [36, 92, 10.6], [49, 98, 12.0], [56, 112, 12.6], [57, 128.5, 12.6]]],
	"abstieg": [5.4, "cobble", [[57, 145.5, 12.6], [55, 158, 11.0], [45, 169, 8.4], [33, 174, 6.8], [15, 173, 6.1]]],
	"kanalweg": [5.0, "cobble", [[55, 158, 11.0], [68, 167, 8.2], [82, 176, 4.6], [96, 184, 1.6]]],
	"kai_west": [6.4, "cobble", [[102.6, 160, 1.6], [105.4, 184, 1.4], [108.6, 206, 1.4], [103.8, 232, 1.6]]],
	"kai_ost": [6.0, "cobble", [[119.6, 164, 1.6], [122, 184, 1.4], [125, 206, 1.4], [120.4, 232, 1.8], [126, 238, 3.6]]],
	"markt_ost": [6.0, "cobble", [[-15, 171, 6.1], [-30, 171, 6.5], [-48, 176, 7.2]]],
	"markt_west": [6.4, "cobble", [[-82, 183, 7.6], [-96, 186, 8.0], [-100, 186, 8.0]]],
	"gitterweg": [4.6, "gravel", [[-66, 164, 7.4], [-63, 154, 7.8], [-62, 145.5, 8.2]]],
	"friedhof_nord": [4.2, "gravel", [[-62, 128.5, 9.0], [-61, 118, 10.4], [-62, 108, 11.6]]],
	"nadelpfad": [3.0, "gravel", [[56, 112, 12.6], [67, 116, 13.6], [79, 121, 15.0]]],
	"klageweg": [3.4, "gravel", [[8, 52, 3.0], [26, 56, 4.4], [40, 66, 7.0], [46, 82, 10.2], [47, 94, 11.8]]],
}
const KANAL: = [[112, 142], [111, 166], [114, 186], [117, 206], [112, 232], [110, 250]]
const KANAL_BREITE: = 9.0
const WASSER: = -0.35
const BETT_HOEHE: = -0.85

# [x, z, Höhe, Radius, Belag ("" = nur ebnen)]
const PLAETZE: = {
	"tor": [0, 0, 0, 7.5, "cobble"],
	"brunnen": [-8, 95, 5.3, 16.0, "cobble"],
	"glocken": [0, 170, 6.0, 16.0, "cobble"],
	"hof": [-52, 48, -3.0, 13.0, "cobble"],
	"markt": [-65, 181, 7.5, 20.0, "cobble"],
	"kirche": [-93, 104, 13.4, 23.0, ""],
	"kirchhof": [-70, 104, 12.8, 7.0, "cobble"],
	"oberplatz": [50, 100, 12.2, 8.5, "cobble"],
	"kanalplatz": [95, 186, 1.5, 10.0, "cobble"],
	"warte": [131, 243, 4.6, 7.0, "cobble"],
	"arena": [0, 224, 6.0, 30.0, ""],
}
# Zusätzliche Höhen abseits der Wege: Hügel hinter den Häusern, Senken
const HOEHEN: = [[-34, 8, 3.5], [34, 10, 5.0], [-30, -22, 5.0], [30, -22, 6.0], [40, 40, 9.0], [66, 74, 13.0], [28, 74, 8.5], [-26, 62, 5.5], [-44, 78, 8.0], [-84, 40, 3.0], [-60, 20, 2.0], [-20, 14, 1.5],
	[78, 104, 16.0], [80, 150, 11.0], [-30, 124, 8.0], [-100, 74, 11.0], [-116, 120, 15.0], [-100, 148, 11.0], [-34, 196, 11.0], [34, 196, 11.0], [60, 190, 9.0], [76, 206, 6.0], [-66, 212, 12.0], [-100, 206, 11.0], [146, 200, 7.0], [140, 150, 5.0], [80, 236, 7.0], [-44, 236, 10.0], [44, 236, 10.0]]

# Flächen, die der Fels freihält: [x0, z0, x1, z1, Art]
const ZONEN: = [[-20, -38, 6, -5, TIEF], [-128, 168, -100, 196, TIEF], [-7, 247, 21, 280, TIEF], [9, 91.5, 24, 98.5, TIEF], [-4.6, 188, 4.6, 200, ZONE],
	[-49, 113, -37, 124, HAUS], [74, 116, 86, 126, ZONE], [128, 181, 136, 187, ZONE], [-83, 194, -77, 199, ZONE], [-56, 116, -49, 121, ZONE], [-28, 9, -4, 14, ZONE], [6, 9, 30, 14, ZONE], [-26, 187, 26, 193, ZONE], [-86, 199, -74, 209, HAUS], [136, 178, 148, 190, HAUS]]

const ARENA: = Vector3(0, 6, 224)

static var _d: = PackedFloat32Array()        # Höhenfeld
static var _art: = PackedByteArray()         # Belegung
static var _nass: = PackedByteArray()        # hier bleibt der Fels unter dem Kanalbett
static var _weit: = PackedFloat32Array()     # Abstand zur nächsten Belegung
static var _h: = PackedFloat32Array()        # höchste Felsoberfläche
static var _wer: = PackedInt32Array()        # Dreieck darin
static var _ecken: = PackedVector3Array()
static var _uv: = PackedVector2Array()
static var _idx: = PackedInt32Array()
static var _bauten: = []                     # [Mitte, Drehung, Breite, Tiefe, Bodenhöhe]


static func build(w: World):
	w.environment({"top": Color(0.075, 0.085, 0.105), "hor": Color(0.4, 0.37, 0.34), "bottom": Color(0.2, 0.2, 0.2), "amb": Color(0.5, 0.525, 0.56), "amb_e": 2.6, "sat": 0.88,
		"sun": Color(1.0, 0.82, 0.64), "sun_e": 1.5, "sun_rot": Vector3(-0.38, 0.95, 0), "fog": Color(0.215, 0.215, 0.22), "fog_d": 0.0085, "fog_sky": 0.3, "vol_d": 0.012})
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
	var bau: = _haeuser_planen(w)
	_abstand()
	var t1: = Time.get_ticks_msec()
	_gelaende(w)
	var t2: = Time.get_ticks_msec()
	_pflaster(w)
	for b in bau:
		_haus(w, b[0], b[1], b[2], b[3], b[4])
	VorstadtOrte.setzen(w)
	_sperren(w)
	_saeume(w)
	_gras(w)
	_ferne(w)
	if OS.has_feature("editor"):
		print("Vorstadt: Plan %d ms, Fels %d ms, Rest %d ms" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
	w.make_weather("asche")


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

# Höhe 0 heißt "auf den Boden stellen" (Tabellen in areas.gd kennen das Gelände nicht)
static func auf_boden(p: Vector3) -> Vector3:
	return Vector3(p.x, feld(p.x, 197.5) if p.z > 199.0 and p.x < -74.0 else boden(p.x, p.z), p.z)

# Schlucht zwischen beiden Stadthälften
static func schlucht(x: float) -> float:
	return 137.0 + sin(x * 0.05) * 1.2 * smoothstep(12.0, 40.0, absf(x))

static func in_schlucht(x: float, z: float, rand: = 0.0) -> bool:
	return absf(z - schlucht(x)) < 8.8 + rand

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
	_nass.resize(NX * NZ)
	_nass.fill(0)
	for e in strecke(KANAL, 1.0):
		_kreis(e[0], KANAL_BREITE / 2.0 + 3.0, BETT)
	for c in NX * NZ:
		if _art[c] == BETT:
			_nass[c] = 1
			_art[c] = FREI
	for e in strecke(KANAL, 1.0):
		_kreis(e[0], KANAL_BREITE / 2.0 + 0.4, BETT)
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


# ---------------------------------------------------------------- Häuser

# Häuserzeilen: [Weg, Seite (-1 rechts, 1 links in Laufrichtung), von m, bis m, Dichte, Anteil Ruinen]
const ZEILEN: = [["tor", 1, 12, 90, 1.0, 0.25], ["tor", -1, 12, 90, 1.0, 0.25], ["handwerker", 1, 8, 50, 1.0, 0.3], ["handwerker", -1, 8, 46, 0.9, 0.3],
	["oberstadt", 1, 0, 60, 0.9, 0.2], ["oberstadt", -1, 0, 60, 1.0, 0.2], ["abstieg", 1, 0, 40, 1.0, 0.3], ["abstieg", -1, 0, 44, 0.9, 0.3], ["kanalweg", 1, 8, 44, 0.9, 0.35], ["kanalweg", -1, 8, 44, 1.0, 0.35],
	["kai_west", 1, 0, 74, 1.0, 0.3], ["kai_west", -1, 0, 74, 1.0, 0.3], ["kai_ost", -1, 0, 72, 1.0, 0.45], ["kai_ost", 1, 0, 72, 1.0, 0.45], ["markt_ost", 1, 4, 30, 1.0, 0.2], ["markt_ost", -1, 4, 30, 1.0, 0.2], ["markt_west", 1, 0, 12, 1.0, 0.2], ["markt_west", -1, 0, 12, 1.0, 0.2],
	["bruecke_s", 1, 0, 14, 1.0, 0.4], ["bruecke_s", -1, 0, 14, 1.0, 0.4], ["klageweg", -1, 6, 40, 0.8, 0.5], ["klageweg", 1, 6, 44, 0.7, 0.5], ["hohlweg", 1, 2, 24, 0.6, 0.6], ["hohlweg", -1, 2, 24, 0.6, 0.6]]
# Rund um die Plätze: [Platz, von Grad, bis Grad, Anteil Ruinen], 0 = +z, im Sinn der Drehung
const RUNDE: = [["brunnen", 20, 160, 0.15], ["brunnen", 200, 340, 0.15], ["glocken", 20, 160, 0.1], ["glocken", 200, 340, 0.1], ["hof", 0, 360, 0.25], ["markt", 0, 360, 0.15], ["oberplatz", 0, 360, 0.2], ["kanalplatz", 0, 360, 0.2]]

# Grundfläche eines Hauses (mit etwas Dachüberstand): [Breite, vorn, hinten, Mitte x]
static func _mass(typ: String, s: float) -> Array:
	var t: Dictionary = World.BAUTEN[typ]
	return [(t.x.y - t.x.x) * s, t.z.y * s, -t.z.x * s, (t.x.x + t.x.y) / 2.0 * s]

# Passt das Haus hierher? Prüft die Grundfläche gegen das Raster.
static func _passt(p: Vector3, yaw: float, typ: String, s: float, luft: = 0.4) -> bool:
	var m: = _mass(typ, s)
	var b: = Basis(Vector3.UP, yaw)
	var u: float = m[3] - m[0] / 2.0 - luft
	while u <= m[3] + m[0] / 2.0 + luft:
		var v: float = -m[2] - luft
		while v <= m[1]:
			var q: = p + b * Vector3(u, 0, v)
			if q.x < X0 + 12 or q.x > X0 + NX - 12 or q.z < Z0 + 12 or q.z > Z0 + NZ - 12 or art(q.x, q.z) != FREI or in_schlucht(q.x, q.z, 1.5):
				return false
			v += 0.8
		u += 0.8
	return true

static func _belege_haus(p: Vector3, yaw: float, typ: String, s: float):
	var m: = _mass(typ, s)
	var b: = Basis(Vector3.UP, yaw)
	var u: float = m[3] - m[0] / 2.0
	while u <= m[3] + m[0] / 2.0:
		var v: float = -m[2]
		while v <= m[1] + 0.6:
			var q: = p + b * Vector3(u, 0, v)
			if art(q.x, q.z) == FREI:
				_art[_zelle(q.x, q.z)] = HAUS
			v += 0.6
		u += 0.6
	_bauten.append([p + b * Vector3(m[3], 0, (m[1] - m[2]) / 2.0), yaw, m[0], m[1] + m[2], p.y])

static func _haeuser_planen(w: World) -> Array:
	_bauten = []
	var out: = []
	var r: = RandomNumberGenerator.new()
	r.seed = 1349
	var ziehe: = func(ruinen: float) -> Array:
		var z: = r.randf()
		var typ: String = "haus" if z < 0.36 else ("gut" if z < 0.62 else ("huette" if z < 0.86 else "turm"))
		var s: float = {"haus": r.randf_range(1.05, 1.3), "gut": r.randf_range(1.0, 1.2), "huette": r.randf_range(1.3, 1.6), "turm": r.randf_range(1.0, 1.2)}[typ]
		return [typ, "ruine" if r.randf() < ruinen else "ganz", s]
	var stelle: = func(vorn: Vector3, zur: Vector3, ruinen: float) -> bool:
		# vorn = Punkt auf der Häuserflucht, zur = Richtung zur Straße
		for versuch in 5:
			var h: Array = ziehe.call(ruinen)
			var yaw: = atan2(zur.x, zur.z) + r.randf_range(-0.09, 0.09)
			var p: = vorn - zur * (float(_mass(h[0], h[2])[1]) + r.randf_range(0.2, 1.3))
			if _passt(p, yaw, h[0], h[2]):
				# Schwelle auf Höhe der Gasse
				p.y = maxf(feld(vorn.x, vorn.z), feld(p.x, p.z) - 0.8) + 0.06
				if h[1] == "ruine":
					p.y = feld(vorn.x, vorn.z) + 0.1
				_belege_haus(p, yaw, h[0], h[2])
				out.append([h[0], h[1], p, yaw, h[2]])
				return true
		return false
	for k in RUNDE:
		var pl: Array = PLAETZE[k[0]]
		var a: float = k[1]
		while a < k[2]:
			var d: = Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a)))
			var ok: bool = stelle.call(Vector3(pl[0], 0, pl[1]) + d * (float(pl[3]) + 0.8), -d, k[3])
			a += rad_to_deg((7.0 if ok else 2.0) / (float(pl[3]) + 4.0))
	for k in ZEILEN:
		var pkt: = strecke(WEGE[k[0]][2], 1.0)
		var i: int = k[2]
		while i < mini(k[3], pkt.size() - 1):
			var e: Array = pkt[i]
			var quer: Vector3 = Vector3(e[1].z, 0, -e[1].x) * float(k[1])
			var ok: bool = r.randf() < k[4] and stelle.call(e[0] + quer * (float(WEGE[k[0]][0]) / 2.0 + 0.7), -quer, k[5])
			i += 6 if ok else 2
	# Zweite Reihe am Hang: nur noch Silhouette
	_abstand()
	for versuch in 900:
		var p: = Vector3(r.randf_range(X0 + 20, X0 + NX - 20), 0, r.randf_range(Z0 + 20, Z0 + NZ - 20))
		var d: = abstand(p.x, p.z)
		if d < 6.0 or d > 17.0 or p.distance_to(Vector3(-93, 0, 104)) < 44.0:
			continue
		var h: Array = ziehe.call(0.3)
		var yaw: = roundf(r.randf_range(0, 4)) * PI / 2 + r.randf_range(-0.3, 0.3)
		if _passt(p, yaw, h[0], h[2], 1.5):
			p.y = feld(p.x, p.z) + 0.6
			_belege_haus(p, yaw, h[0], h[2])
			out.append([h[0], "hinten" if h[1] == "ganz" else "ruine_hinten", p, yaw, h[2]])
	return out

static func _haus(w: World, typ: String, zustand: String, p: Vector3, yaw: float, s: float):
	var m: = _mass(typ, s)
	var b: = Basis(Vector3.UP, yaw)
	var mitte: = p + b * Vector3(m[3], 0, (m[1] - m[2]) / 2.0)
	# Sockel gleicht den Hang aus
	w.box(mitte - Vector3(0, 3.06, 0), Vector3(m[0] + 0.5, 6.0, m[1] + m[2] + 0.5), "stone_dark", Vector3(0, yaw, 0))
	if zustand == "ruine":
		w.ruine(typ, p, yaw, s)
		return
	var mi: = MeshInstance3D.new()
	mi.mesh = World.bau(typ, "ruine" if zustand == "ruine_hinten" else "ganz")
	w.deco.add_child(mi)
	# alte Häuser stehen nicht mehr ganz gerade
	mi.transform = Transform3D(b * Basis.from_euler(Vector3(sin(p.x * 3.1) * 0.014, 0, cos(p.z * 2.3) * 0.016)) * Basis.from_scale(Vector3(s, s, s)), p)
	if typ != "gut":
		var vd: = OccluderInstance3D.new()
		var kasten: = BoxOccluder3D.new()
		kasten.size = Vector3(m[0] * 0.8, 4.2 * s, (m[1] + m[2]) * 0.72)
		vd.occluder = kasten
		vd.position = mitte + Vector3(0, 2.1 * s, 0)
		vd.rotation.y = yaw
		w.deco.add_child(vd)
	var h: float = {"haus": 7.5, "gut": 7.0, "turm": 12.0, "huette": 4.4}[typ] * s
	if typ == "gut":
		# Haupthaus und linker Flügel, dazwischen bleibt der Vorhof frei
		var haupt: = 5.1 * s
		var fl: = 4.1 * s
		var tief: float = m[1] + m[2]
		w.box(mitte + b * Vector3(0, h / 2.0, -tief / 2.0 + haupt / 2.0), Vector3(m[0], h, haupt), "stone", Vector3(0, yaw, 0), true, false)
		w.box(mitte + b * Vector3(-m[0] / 2.0 + fl / 2.0, h / 2.0, haupt / 2.0), Vector3(fl, h, tief - haupt), "stone", Vector3(0, yaw, 0), true, false)
	else:
		w.box(mitte + Vector3(0, h / 2.0, 0), Vector3(m[0], h, m[1] + m[2]), "stone", Vector3(0, yaw, 0), true, false)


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
	m.set_shader_parameter("gras_ton", Vector3(0.62, 0.52, 0.30))
	m.set_shader_parameter("stein_ton", Vector3(0.7, 0.665, 0.61))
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
	r.seed = 77
	const RASTER: = 21.0
	for gj in int(NZ / RASTER) + 1:
		for gi in int(NX / RASTER) + 1:
			var m: = Vector2(X0 + (gi + (0.5 if gj % 2 else 0.0)) * RASTER, Z0 + gj * RASTER) + Vector2(r.randf_range(-4, 4), r.randf_range(-4, 4))
			var yaw: = r.randf_range(0, TAU)
			var s: = Vector3(r.randf_range(7.0, 9.0), r.randf_range(5.0, 6.5), r.randf_range(8.0, 10.0))
			if m.x < X0 + 8 or m.x > X0 + NX - 8 or m.y < Z0 + 8 or m.y > Z0 + NZ - 8 or abstand(m.x, m.y) > 21.0:
				continue
			var seite: = signf(m.y - schlucht(m.x))
			if absf(m.y - schlucht(m.x)) < 20.0:
				m.y = schlucht(m.x) + seite * 20.0
			_fels(halter, sb, st, v0, uv0, idx0, zu, m, yaw, s, seite)
	
static func _fels(halter: Node3D, sb: StaticBody3D, st: Material, v0: PackedVector3Array, uv0: PackedVector2Array, idx0: PackedInt32Array, zu: PackedInt32Array, m: Vector2, yaw: float, s: Vector3, seite: float):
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
		# Schluchtwand
		var zs: = schlucht(p.x) + seite * (9.0 + sin(p.x * 0.7 + l.y * 2.0) * 0.5 - minf(l.y - 1.0, 0.0) * 0.4)
		if (p.z - zs) * seite < 0.0:
			p.z = zs
		var c: = _zelle(p.x, p.z)
		var d: = _weit[c]
		var rel: = (l.y - 1.3) * s.y
		if rel > 0.0:
			rel *= lerpf(0.4, 1.15, smoothstep(5.0, 17.0, d))
		elif l.y > 0.6:
			rel *= 0.35
		if l.y > 0.6:
			rel += (sin(p.x * 0.31) * cos(p.z * 0.27) * 0.35 + sin(p.x * 0.9 + p.z * 0.6) * 0.1) * smoothstep(1.5, 5.0, d)
		if _nass[c]:
			rel = minf(rel, BETT_HOEHE - feld(p.x, p.z))
		elif _art[c] == TIEF:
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
		# Keile, die sich über den Kanal spannen, fallen weg
		if _ueber_kanal(pa, pb, pc):
			flach[t + 1] = pa
			flach[t + 2] = pa
			continue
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

static func _ueber_kanal(a: Vector3, b: Vector3, c: Vector3) -> bool:
	if maxf(a.y, maxf(b.y, c.y)) < WASSER - 0.1 or maxf(a.x, maxf(b.x, c.x)) < 98.0 or minf(a.x, minf(b.x, c.x)) > 130.0:
		return false
	for g in [[0.34, 0.33], [0.5, 0.5], [0.5, 0.0], [0.0, 0.5], [0.25, 0.75], [0.75, 0.25], [0.25, 0.0], [0.75, 0.0], [0.0, 0.25], [0.0, 0.75]]:
		var p: Vector3 = a * g[0] + b * g[1] + c * (1.0 - g[0] - g[1])
		if p.y > WASSER - 0.1 and p.z > 146.0 and abs(p.x - VorstadtOrte.kanal_x(p.z)) < KANAL_BREITE / 2.0 + 0.2:
			return true
	return false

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


# ---------------------------------------------------------------- Bausteine

# Zusätzliche Mauern gegen Schlupflöcher. Die Tore und ihre Flügel stehen in vorstadt_orte.gd;
# hier werden die offenen Enden geschlossen, damit kein Tor umgangen werden kann.
static func _sperren(w: World):
	# Glockentor: Schrägwände vom Ende der Torflügel bis an den Arenaring.
	# Der Ring ist an der Nordseite durch den Gang zum Glockenhof dicht; so bleibt der
	# ganze Vorhof zwischen Tor und Arena nur durch das Glockentor selbst erreichbar.
	Vorstadt.mauer(w, [[32.0, 191.0], [17.05, 206.41]], 8.0, "brick_dark", 0.0, 1.6)
	Vorstadt.mauer(w, [[-32.0, 191.0], [-17.05, 206.41]], 8.0, "brick_dark", 0.0, 1.6)
	# Seitengassen: die Mauern der Abkürzungstore bis über die Schluchtkante ziehen,
	# damit man nicht am Mauerende vorbei auf die andere Seite schlüpfen kann.
	Vorstadt.mauer(w, [[24.0, 163.0], [27.0, 148.0], [27.6, 145.0]], 5.4, "brick", 0.0, 0.9)
	Vorstadt.mauer(w, [[-22.0, 160.0], [-25.0, 148.0], [-25.6, 143.8]], 5.4, "brick", 0.0, 0.9)
	# Der Gang zum Aschenhort steht auf einem gemauerten Sockel. Der Fels ist unter ihm
	# abgesenkt; ohne Sockel kriecht man unter dem Gangboden hindurch auf die andere Seite.
	# Oben endet der Sockel bei 4,9 m, der Gangboden beginnt bei 4,98 m.
	w.box(Vector3(0.0, 2.7, 256.6), Vector3(8.4, 4.4, 17.4), "stone_dark")
	w.box(Vector3(10.6, 2.7, 261.6), Vector3(15.4, 4.4, 7.4), "stone_dark")
	w.box(Vector3(14.6, 2.7, 270.2), Vector3(8.4, 4.4, 11.0), "stone_dark")
	# Quermauer vom Südende dieses Gangs bis an den Kartenrand. Sie schließt den Weg außen
	# um Arena und Gang herum, über den man sonst vom Osten in den Markt und hinter das
	# Friedhofsgitter läuft.
	Vorstadt.mauer(w, [[14.0, 273.0], [14.0, 291.0], [13.2, 304.0], [14.0, 316.0]], 9.0, "brick_dark", 0.0, 1.2)


# Mauer, die dem Boden folgt und stellenweise eingestürzt ist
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

# Holzsteg über die Schlucht: Bohlen mit Lücken, Pfosten und Seile
static func steg(w: World, a: Vector3, b: Vector3, breite: float):
	# Beide Enden liegen über dem höchsten Boden und laufen als Bohlenrampe aus
	var hin: = Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var ende: = [a, b]
	for k in 2:
		var aus: Vector3 = hin * (-1.0 if k == 0 else 1.0)
		var hoch: = -99.0
		for i in 7:
			for q in [-0.5, 0.0, 0.5]:
				var p: Vector3 = ende[k] - aus * i * 0.7 + Vector3(hin.z, 0, -hin.x) * q * breite
				if art(p.x, p.z) != BETT and not in_schlucht(p.x, p.z, -0.5):
					hoch = maxf(hoch, feld(p.x, p.z))
		ende[k].y = maxf(ende[k].y, hoch + 0.12)
		var fuss: Vector3 = ende[k] + aus * 3.0
		fuss.y = feld(fuss.x, fuss.z) - 0.06
		var weg: Vector3 = fuss - ende[k]
		var rb: = Basis(Vector3.UP, atan2(weg.x, weg.z)) * Basis(Vector3.RIGHT, -atan2(weg.y, 3.0))
		w.box((ende[k] + fuss) / 2.0 - rb.y * 0.11, Vector3(breite, 0.22, weg.length() + 0.2), "wood", rb.get_euler())
	a = ende[0]
	b = ende[1]
	var d: = b - a
	var l: = d.length()
	var yaw: = atan2(d.x, d.z)
	var bs: = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan2(d.y, Vector2(d.x, d.z).length()))
	var fest: = w.box((a + b) / 2.0 - bs.y * 0.15, Vector3(breite, 0.3, l + 1.2), "wood", Vector3.ZERO, true, false)
	fest.basis = bs
	var n: = int(l / 0.42)
	for i in n + 1:
		if i % 11 == 6:
			continue
		var p: = a + d * (float(i) / n) - Vector3(0, 0.07, 0)
		w.deco_box(p, Vector3(breite + sin(i * 2.1) * 0.22, 0.1, 0.36), "wood", bs.get_euler() + Vector3(0, sin(i * 1.7) * 0.05, sin(i * 3.3) * 0.02))
	for s in [-1.0, 1.0]:
		var quer: Vector3 = bs.x * s * (breite / 2.0)
		w.deco_box((a + b) / 2.0 + quer * 0.86 - Vector3(0, 0.3, 0), Vector3(0.26, 0.34, l), "wood", bs.get_euler())
		var pf: = maxi(2, int(l / 3.2))
		for i in pf + 1:
			w.deco_box(a + d * (float(i) / pf) + quer + Vector3(0, 0.45, 0), Vector3(0.15, 1.15, 0.15), "wood", Vector3(sin(i * 2.0) * 0.05, yaw, cos(i * 1.4) * 0.05))
		w.deco_box((a + b) / 2.0 + quer + Vector3(0, 0.95, 0), Vector3(0.09, 0.09, l), "wood", bs.get_euler())
		w.box((a + b) / 2.0 + quer * 1.03 + Vector3(0, 0.6, 0), Vector3(0.12, 1.6, l), "wood", Vector3(0, yaw, 0), true, false)
	# Streben hinab in die Wand
	for k in [0.0, 1.0]:
		var p: Vector3 = a.lerp(b, k)
		for s in [-0.8, 0.8]:
			w.deco_box(p + bs.x * s * breite / 2.0 + d.normalized() * (1.6 if k == 0.0 else -1.6) - Vector3(0, 1.8, 0), Vector3(0.24, 4.4, 0.24), "wood", Vector3(0.75 if k == 1.0 else -0.75, yaw, 0))


# ---------------------------------------------------------------- Säume: alles, was sich an Gassen sammelt

const KRAM: = ["barrel_large", "crates_stacked", "box_large", "keg", "barrel_small_stack", "box_stacked", "barrel_small", "rubble_half", "trunk_medium_A"]

static func _saeume(w: World):
	var r: = RandomNumberGenerator.new()
	r.seed = 5150
	# Hausfronten: Hausrat, Kerzen, Kraut
	for b in _bauten:
		var bs: = Basis(Vector3.UP, b[1])
		if abstand_weg(b[0].x, b[0].z) > 14.0:
			continue
		for k in r.randi_range(1, 3):
			var u: = r.randf_range(-0.5, 0.5) * float(b[2])
			var p: Vector3 = b[0] + bs * Vector3(u, 0, float(b[3]) / 2.0 + 0.85)
			if absf(u) < 1.1 or in_schlucht(p.x, p.z, 1.0) or art(p.x, p.z) in [TIEF, BETT]:
				continue
			w.dungeon(KRAM[r.randi() % KRAM.size()], ort(p.x, p.z), r.randf_range(0, TAU), r.randf_range(0.6, 0.8), 0.5)
		if r.randf() < 0.3:
			var p: Vector3 = b[0] + bs * Vector3(r.randf_range(1.2, 2.0), 0, float(b[3]) / 2.0 + 0.7)
			w.prop("candle_cluster", ort(p.x, p.z), r.randf_range(0, TAU), Vector3.ONE * 0.8)
			if r.randf() < 0.6:
				w.glow(ort(p.x, p.z, 0.7), Color(1.0, 0.6, 0.28), 0.8, 4.5)
	# Wegränder: Lücken zwischen den Häusern füllen
	for n in WEGE:
		var pkt: = strecke(WEGE[n][2], 1.0)
		for s in [-1.0, 1.0]:
			var i: = r.randi_range(2, 5)
			while i < pkt.size() - 2:
				var e: Array = pkt[i]
				var quer: Vector3 = Vector3(e[1].z, 0, -e[1].x) * s
				var p: Vector3 = e[0] + quer * (float(WEGE[n][0]) / 2.0 + 0.9)
				var q: Vector3 = p + quer * 1.6
				var frei: = art(p.x, p.z) == FREI and art(q.x, q.z) == FREI and not in_schlucht(p.x, p.z, 1.5)
				if not frei:
					i += 1
					continue
				var yaw: = atan2(e[1].x, e[1].z) + PI / 2
				var z: = r.randf()
				if z < 0.42:
					w.plant("v_zaun" if r.randf() < 0.55 else "v_zaun_kaputt", ort(p.x, p.z, -0.06), 1.0, yaw + r.randf_range(-0.08, 0.08))
					w.box(ort(p.x, p.z, 0.55), Vector3(3.0, 1.1, 0.2), "wood", Vector3(0, yaw, 0), true, false)
					i += 3
				elif z < 0.55:
					w.prop("rubble", ort(p.x, p.z, -0.05), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.5, 1.0))
					i += 3
				elif z < 0.68:
					w.plant("v_stadt_dorn2", ort(q.x, q.z, -0.05), r.randf_range(1.6, 2.6))
					w.plant("v_stadt_dorn1", ort(p.x, p.z, -0.05), r.randf_range(1.2, 2.0))
					i += 3
				elif z < 0.8:
					w.plant("v_stadt_baum%d" % (1 + r.randi() % 3), ort(q.x, q.z, -0.15), r.randf_range(0.8, 1.15), r.randf_range(0, TAU), 0.3)
					i += 5
				else:
					w.dungeon(KRAM[r.randi() % KRAM.size()], ort(p.x, p.z), r.randf_range(0, TAU), 0.7, 0.5)
					i += 4
	# Laternen: wenige brennen noch
	for n in WEGE:
		var pkt: = strecke(WEGE[n][2], 1.0)
		var s: = 1.0
		for i in range(7, pkt.size() - 3, 15):
			s = -s
			var e: Array = pkt[i]
			var p: Vector3 = e[0] + Vector3(e[1].z, 0, -e[1].x) * s * (float(WEGE[n][0]) / 2.0 - 0.15)
			if art(p.x, p.z) in [TIEF, PLATZ] or art(p.x + e[1].z * s, p.z - e[1].x * s) == PLATZ or in_schlucht(p.x, p.z, 1.0):
				continue
			if r.randf() < 0.6:
				w.lantern(ort(p.x, p.z), Color(1.0, 0.62, 0.3), 1.9)
			else:
				w.hw("post_lantern", ort(p.x, p.z), r.randf_range(0, TAU), 1.0, 0.15)
	# Kleinkram auf dem Pflaster
	for n in WEGE:
		var pkt: = strecke(WEGE[n][2], 1.0)
		for i in pkt.size():
			for k in 2:
				var e: Array = pkt[i]
				var u: = r.randf_range(-0.5, 0.5)
				u = signf(u) * pow(absf(u) * 2.0, 0.5) * float(WEGE[n][0]) / 2.0
				var p: Vector3 = e[0] + Vector3(e[1].z, 0, -e[1].x) * u + e[1] * r.randf_range(-0.5, 0.5)
				_krume(w, r, p)
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		if k[4] != "":
			for i in int(float(k[3]) * 5.0):
				var a: = r.randf_range(0, TAU)
				_krume(w, r, Vector3(k[0], 0, k[1]) + Vector3(sin(a), 0, cos(a)) * float(k[3]) * pow(r.randf(), 0.4))

static func _krume(w: World, r: RandomNumberGenerator, p: Vector3):
	var z: = r.randf()
	var o: = ort(p.x, p.z)
	if z < 0.5:
		w.deco_box(o + Vector3(0, 0.03, 0), Vector3(r.randf_range(0.1, 0.4), r.randf_range(0.06, 0.18), r.randf_range(0.1, 0.35)), "stone_dark", Vector3(r.randf_range(-0.2, 0.2), r.randf_range(0, TAU), 0))
	elif z < 0.62:
		w.deco_box(o + Vector3(0, 0.05, 0), Vector3(r.randf_range(0.7, 1.8), 0.08, 0.16), "wood", Vector3(0, r.randf_range(0, TAU), r.randf_range(-0.06, 0.06)))
	elif z < 0.72:
		w.prop("rubble", o - Vector3(0, 0.04, 0), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.15, 0.35))
	elif z < 0.93:
		w.plant(["v_stadt_gras1", "v_stadt_gras2", "v_stadt_kraut1", "v_stadt_kraut2"][r.randi() % 4], o - Vector3(0, 0.03, 0), r.randf_range(0.6, 1.1), r.randf_range(0, TAU))
	elif z < 0.97:
		w.hw("bone_A", o + Vector3(0, 0.05, 0), r.randf_range(0, TAU), r.randf_range(0.5, 0.9), 0.0, Color(0.55, 0.5, 0.42))

static func abstand_weg(x: float, z: float) -> float:
	var best: = 999.0
	for dj in range(-16, 17, 2):
		for di in range(-16, 17, 2):
			var a: = art(x + di, z + dj)
			if a == WEG or a == PLATZ:
				best = minf(best, Vector2(di, dj).length())
	return best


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
				var sorte: = z % 2 if z < 34 else (2 + z % 2 if z < 88 else 4 + z % 4)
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
	r.seed = 9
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
		mi.transform = Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, hoch, s)), Vector3(sin(a) * d, oben - 2.29 * hoch, 115 + cos(a) * d))
		halter.add_child(mi)
		# Türme der versunkenen Stadt auf und zwischen den Klippen
		if i % 2 == 0:
			w.prop("spire_big" if i % 4 == 0 else "spire_small", Vector3(sin(a + 0.1) * (d - 40), oben * 0.4 - 26.0, 115 + cos(a + 0.1) * (d - 40)), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(1.6, 2.8))
	w.prop("cathedral", Vector3(96, -14, 330), -2.6, Vector3.ONE * 1.7)
