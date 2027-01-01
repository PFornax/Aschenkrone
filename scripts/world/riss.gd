class_name Riss
# Das Land hinter dem Gewitter: eine Kette schwebender Felsinseln hoch über dem Wolkenmeer.
# Zwischen den Inseln liegt der Abgrund; nur Felsbrücken und der Steigsattel verbinden sie.
# Der Weg führt vom Einstieg über die Felsbrücke in die Sturmsenke, über die Steige hinauf zum
# Hochplateau, hinauf auf Westterrasse, Westklippe und Nordwestgrat und wieder hinab zum Auge.
# Zwei große Schleifen über neue Inseln öffnen das Land: nach Osten zur Himmelszinne (15 m) und
# über den Ostkamm zurück zur Ostterrasse, nach Westen über Westufer, Westschwelle und Nordsteg
# zurück zur Westklippe.
# Das Gelände entsteht aus dem Felsmodell assets/models/felsen wie in vorstadt.gd und friedhof.gd:
# WEGE, PLAETZE und HOEHEN beschreiben ein Höhenfeld, GRABEN schneiden Risse hinein.
# INSELN begrenzt die schwebenden Flächen; außerhalb stürzt der Fels in die Tiefe.
#
# Aufbau wie in friedhof.gd: ein Raster von einem Meter merkt sich, was wo liegt (Weg, Platz, frei).

const FELS: = "res://assets/models/felsen/felsen.gltf"

const X0: = -112.0
const Z0: = -20.0
const NX: = 222
const NZ: = 190

enum {FREI, WEG, PLATZ, ZONE, TIEF}

const BELAG: = "x_risspflaster" # bläulich-violettes Pflaster aus flora.gd (Farbe des Gewitterlands)

# [Breite, Belag, [[x, z, Höhe], ...]]
const WEGE: = {
	"fuss": [6.0, BELAG, [[0, -8, 0.0], [0, 1, 0.05], [2, 9, 0.5], [3, 17, 1.1], [1, 23, 1.8]]],
	"bruecke": [5.2, BELAG, [[1, 23, 1.8], [0, 28, 1.9], [0, 38, 1.9], [0, 44, 1.7]]],
	"mitte": [6.0, BELAG, [[0, 44, 1.7], [-3, 50, 0.4], [0, 56, -1.0], [4, 64, -0.3], [6, 72, 1.2]]],
	"ostweg": [4.2, BELAG, [[5, 58, -0.8], [12, 56, 0.6], [22, 56, 2.0], [32, 57, 3.2], [37, 57, 3.6]]],
	"stieg": [5.0, BELAG, [[6, 72, 1.2], [9, 80, 2.8], [5, 88, 4.4], [0, 94, 5.2]]],
	"hoch": [5.6, BELAG, [[0, 94, 5.2], [-4, 100, 5.5], [0, 106, 6.0], [0, 114, 6.4]]],
	"westweg": [4.0, BELAG, [[-6, 100, 5.5], [-18, 101, 5.9], [-30, 101, 7.2], [-36, 100, 8.0]]],
	"abstieg": [5.6, BELAG, [[0, 114, 6.4], [2, 122, 5.9], [0, 130, 5.3]]],
	"vorplatz": [6.2, BELAG, [[0, 130, 5.3], [0, 138, 5.05], [0, 148, 5.0], [0, 158, 5.0], [0, 168, 5.0]]],
	# Brücken zu den hohen Nebeninseln
	"klippe": [4.2, BELAG, [[-7, 56, -0.8], [-16, 57, 1.4], [-25, 58, 3.8], [-34, 58, 7.4], [-43, 58, 9.6]]],
	"grat": [4.2, BELAG, [[-47, 96, 8.2], [-53, 93, 8.8], [-58, 90, 10.2], [-64, 87, 12.2], [-69, 86, 13.0]]],
	"ostgrat": [4.0, BELAG, [[17, 100, 5.6], [25, 101, 5.3], [32, 102, 5.0], [40, 102, 4.6]]],
	# Oestliche Schleife: Start -> Ostbucht -> Himmelszinne -> Ostkamm -> Ostterrasse
	"ostbucht": [5.0, BELAG, [[6, 4, 1.0], [18, 7, 2.4], [30, 8, 3.4], [42, 10, 4.0], [50, 12, 4.2]]],
	"oststieg": [5.0, BELAG, [[56, 13, 4.6], [66, 15, 6.5], [76, 16, 9.5], [84, 17, 12.5], [88, 17, 15.0]]],
	"zinnstieg": [5.0, BELAG, [[88, 20, 15.0], [86, 30, 13.2], [80, 42, 10.8], [70, 52, 8.0], [60, 56, 5.6], [52, 57, 3.8]]],
	# Westliche Schleife: Start -> Westufer -> Westschwelle -> Nordsteg -> Westklippe
	"weststeg": [4.6, BELAG, [[-8, 5, 1.2], [-20, 7, 2.2], [-34, 8, 3.8], [-48, 9, 5.2], [-52, 9, 5.2]]],
	"westschwelle": [4.6, BELAG, [[-64, 10, 5.6], [-74, 11, 6.8], [-84, 12, 8.3], [-87, 12, 8.5]]],
	"nordsteg": [4.4, BELAG, [[-87, 18, 8.6], [-85, 30, 9.2], [-80, 42, 9.6], [-72, 52, 9.8], [-62, 56, 9.8], [-56, 58, 9.8]]],
}

# [x, z, Höhe, Radius, Belag]
const PLAETZE: = {
	"start": [0, 1, 0.0, 10.0, BELAG],
	"senke": [0, 56, -1.0, 10.0, BELAG],
	"ost": [40, 57, 3.5, 9.0, BELAG],
	"hoch": [0, 104, 5.5, 11.0, BELAG],
	"west": [-42, 100, 8.0, 8.5, BELAG],
	"auge": [0, 150, 5.0, 13.0, BELAG],
	"tor": [0, 163, 5.0, 7.5, BELAG],
	"klippe": [-46, 58, 9.8, 6.0, BELAG],
	"grat": [-69, 86, 13.0, 5.5, BELAG],
	"ostgrat": [40, 102, 4.6, 6.0, BELAG],
	"bucht": [52, 12, 4.2, 8.0, BELAG],
	"zinne": [88, 17, 15.0, 8.0, BELAG],
	"westufer": [-56, 9, 5.2, 7.5, BELAG],
	"westschwelle": [-88, 12, 8.5, 7.0, BELAG],
}

# Hügel und Kuppen auf den Inseln, abseits der Wege
const HOEHEN: = [[-12, -6, 4.0], [10, -4, 4.5], [-14, 8, 5.0], [13, 11, 5.5], [-9, 21, 3.5], [10, 20, 4.0], [16, 2, 6.0], [-16, 0, 6.0],
	[-11, 51, 3.5], [13, 50, 4.0], [-12, 66, 4.5], [16, 67, 5.0], [-7, 69, 3.0], [11, 49, 3.0],
	[-14, 96, 7.5], [14, 96, 8.0], [-15, 112, 8.0], [14, 111, 8.5], [-9, 108, 7.0], [9, 99, 7.0],
	[36, 49, 6.0], [48, 51, 6.5], [37, 65, 7.0], [49, 64, 7.5],
	[-49, 93, 10.5], [-35, 93, 10.0], [-50, 107, 11.0], [-35, 107, 11.5], [-42, 111, 10.0],
	[-46, 52, 11.5], [-52, 64, 11.0], [-39, 65, 10.6], [-39, 50, 10.4], [-55, 57, 11.2],
	[-70, 88, 14.6], [-64, 77, 13.8], [-72, 79, 14.2], [-60, 85, 13.6],
	[44, 98, 6.5], [47, 107, 6.0], [36, 109, 5.6],
	[-15, 140, 7.5], [15, 140, 7.8], [-18, 155, 8.2], [18, 156, 8.6], [-11, 163, 7.0], [11, 162, 7.2],
	# Ostbucht
	[42, 4, 6.0], [62, 5, 6.5], [64, 20, 6.5], [43, 21, 6.0], [52, -1, 5.5],
	# Himmelszinne
	[79, 8, 16.5], [98, 10, 17.0], [99, 24, 17.0], [80, 27, 16.0], [88, 4, 16.0],
	# Ostkamm
	[66, 30, 11.0], [88, 34, 12.5], [70, 46, 12.0], [82, 52, 11.0], [60, 50, 9.5], [92, 48, 12.0],
	# Westufer
	[-46, -1, 6.5], [-66, 0, 7.0], [-68, 18, 7.0], [-47, 20, 6.5], [-56, 24, 6.0],
	# Westschwelle
	[-78, 4, 10.5], [-98, 4, 10.5], [-100, 20, 10.0], [-78, 22, 10.0], [-89, -2, 10.0],
	# Weststeg-Insel und Nordsteg-Insel
	[-96, 30, 11.0], [-75, 29, 11.0], [-96, 44, 11.0], [-76, 46, 11.5],
	[-82, 50, 11.2], [-59, 48, 11.0], [-82, 64, 11.2], [-60, 64, 11.0], [-70, 68, 11.0]]

# Bodenrisse: [x, z, Tiefe, Radius]. Sie werden erst nach den Wegen abgezogen,
# damit Wege und Plätze ihr Höhenprofil behalten.
const GRABEN: = [
	# Riss im Boden am Rand des Startplateaus
	[8, 10, 1.8, 2.2], [10, 12, 2.0, 2.4], [12, 14, 1.8, 2.2], [14, 16, 1.5, 2.0],
	# Bodenrisse neben dem Hochplateau und am Vorplatz des Auges
	[15, 99, 1.8, 2.2], [17, 103, 2.0, 2.4], [16, 108, 1.8, 2.2],
	[-16, 146, 2.0, 2.4], [-14, 151, 2.2, 2.6], [-16, 156, 2.0, 2.4],
]

# Schwebende Inseln: [x, z, Radius x, Radius z]. Dazwischen und darunter liegt der Abgrund.
const INSELN: = [
	[0.0, 5.0, 21.0, 26.0],      # Schwelle (Start)
	[0.0, -10.0, 13.0, 13.0],    # Südrand mit dem Gangmund
	[2.0, 59.0, 24.0, 16.0],     # Sturmsenke
	[6.0, 82.0, 9.5, 14.0],      # Steigsattel
	[0.0, 104.0, 24.0, 16.0],    # Hochplateau
	[42.0, 57.0, 13.0, 14.0],    # Ostterrasse
	[-42.0, 100.0, 13.0, 15.0],  # Westterrasse
	[-46.0, 58.0, 15.0, 14.0],   # Westklippe
	[-67.0, 83.0, 12.0, 13.0],   # Nordwestgrat
	[40.0, 102.0, 12.0, 12.0],   # Ostgrat
	[0.0, 150.0, 25.0, 20.5],    # Vorplatz des Auges
	[52.0, 12.0, 18.0, 14.0],    # Ostbucht
	[88.0, 17.0, 15.0, 14.0],    # Himmelszinne
	[76.0, 38.0, 19.0, 24.0],    # Ostkamm
	[-56.0, 9.0, 18.0, 16.0],    # Westufer
	[-88.0, 12.0, 16.0, 15.0],   # Westschwelle
	[-85.0, 36.0, 13.0, 13.0],   # Weststeg-Insel
	[-70.0, 56.0, 14.0, 14.0],   # Nordsteg-Insel
]

# Flächen, die der Fels freihält: [x0, z0, x1, z1, Art]
# Der Tunnel des Übergangs nach Süden (Mündung bei z -7) bleibt frei.
const ZONEN: = [[-6.0, -20.0, 6.0, -8.0, TIEF]]

# Abstand der Tunnelwände von der Mündung (siehe links.gd)
const START: = Vector3(0, 0, -2.5)

static var _d: = PackedFloat32Array()
static var _art: = PackedByteArray()
static var _weit: = PackedFloat32Array()
static var _h: = PackedFloat32Array()
static var _wer: = PackedInt32Array()
static var _ecken: = PackedVector3Array()
static var _uv: = PackedVector2Array()
static var _idx: = PackedInt32Array()


static func build(w: World):
	# Violett-blaues Gewitterlicht über blassen Steinen, warm nur die Glutmale und Blitze
	w.environment({"top": Color(0.02, 0.02, 0.07), "hor": Color(0.21, 0.24, 0.44), "bottom": Color(0.05, 0.06, 0.12), "amb": Color(0.56, 0.6, 0.86), "amb_e": 1.15, "sat": 0.95,
		"sun": Color(0.75, 0.82, 1.0), "sun_e": 0.9, "sun_rot": Vector3(-0.7, 0.6, 0), "fog": Color(0.1, 0.12, 0.24), "fog_d": 0.008, "fog_sky": 0.25, "vol_d": 0.012, "exposure": 1.2})
	w.kill_y = -14
	w.step_sound = "footstep_concrete"
	w.shadow_reach = 1.4
	w.auto_occluders = false
	w.nav_slope = 38.0
	w.nav_climb = 0.25
	var t0: = Time.get_ticks_msec()
	_hoehenfeld()
	_belegen()
	_abstand()
	_graeben()
	var t1: = Time.get_ticks_msec()
	_gelaende(w)
	var t2: = Time.get_ticks_msec()
	_pflaster(w)
	_orte(w)
	AreasAuge.build(w)
	_saum(w)
	_gras(w)
	_ferne(w)
	if OS.has_feature("editor"):
		print("Riss: Plan %d ms, Fels %d ms, Rest %d ms" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
	w.make_weather("rain")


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

# Abstand zur nächsten Insel in Metern, positiv innerhalb der Insel
static func _land_roh(x: float, z: float) -> float:
	var best: = -999.0
	for i in INSELN:
		var dx: float = (x - float(i[0])) / float(i[2])
		var dz: float = (z - float(i[1])) / float(i[3])
		var q: = sqrt(dx * dx + dz * dz)
		var d: = (1.0 - q) * minf(i[2], i[3])
		if d > best:
			best = d
	return best

# Inselkante mit leicht ausgefranstem Rand
static func _land_sd(x: float, z: float) -> float:
	return _land_roh(x, z) - (sin(x * 0.27 + z * 0.19) * 1.3 + sin(x * 0.61 - z * 0.47) * 0.8)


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
		for e in strecke(WEGE[n][2], 2.0):
			# Der Wegsockel soll dem Höhenprofil des Wegs folgen, nicht den Hügeln daneben
			_stempel(gew, e[0], 0.0, 3.0, 10.0)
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
		_kreis(Vector3(k[0], 0, k[1]), k[3], PLATZ)
	for n in WEGE:
		for e in strecke(WEGE[n][2], 0.7):
			if art(e[0].x, e[0].z) == FREI:
				_kreis(e[0], WEGE[n][0] / 2.0, WEG)
	for n in WEGE:
		for e in strecke(WEGE[n][2], 0.7):
			for z in ZONEN:
				if z[4] == TIEF and e[0].x >= z[0] and e[0].x <= z[2] and e[0].z >= z[1] and e[0].z <= z[3]:
					_kreis(e[0], WEGE[n][0] / 2.0, WEG)
	# Die Tunnelmündung bleibt frei, auch wenn Wegstempel darüber reichen
	for z in ZONEN:
		if z[4] == TIEF:
			for j in range(int(z[1] - Z0), int(z[3] - Z0) + 1):
				for i in range(int(z[0] - X0), int(z[2] - X0) + 1):
					if i >= 0 and i < NX and j >= 0 and j < NZ and _art[j * NX + i] != PLATZ:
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

# Schluchten und Risse: tief unter dem Fels, erst ab etwas Abstand zum Weg
static func _graeben():
	if GRABEN.is_empty():
		return
	var tief: = PackedFloat32Array()
	tief.resize(NX * NZ)
	for g in GRABEN:
		var cx: float = g[0]
		var cz: float = g[1]
		var r: float = g[3]
		for j in range(maxi(0, ceili(cz - r - Z0)), mini(NZ - 1, floori(cz + r - Z0)) + 1):
			for i in range(maxi(0, ceili(cx - r - X0)), mini(NX - 1, floori(cx + r - X0)) + 1):
				var d: = Vector2(X0 + i - cx, Z0 + j - cz).length()
				if d >= r:
					continue
				var t: float = g[2] * smoothstep(0.0, 1.0, 1.0 - d / r)
				var c: = j * NX + i
				if t > tief[c]:
					tief[c] = t
	for c in NX * NZ:
		if tief[c] > 0.0:
			_d[c] -= tief[c] * smoothstep(0.0, 5.0, _weit[c])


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
	m.set_shader_parameter("gras_ton", Vector3(0.28, 0.32, 0.3))
	m.set_shader_parameter("stein_ton", Vector3(0.38, 0.4, 0.54))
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
	const RASTER: = 30.0
	for gj in int(NZ / RASTER) + 1:
		for gi in int(NX / RASTER) + 1:
			var m: = Vector2(X0 + (gi + (0.5 if gj % 2 else 0.0)) * RASTER, Z0 + gj * RASTER) + Vector2(r.randf_range(-4, 4), r.randf_range(-4, 4))
			if m.x < X0 + 8 or m.x > X0 + NX - 8 or m.y < Z0 + 8 or m.y > Z0 + NZ - 8:
				continue
			# Felsen nur dort, wo eine Insel in Reichweite liegt
			if _land_sd(m.x, m.y) < -55.0:
				continue
			var yaw: = r.randf_range(0, TAU)
			var s: = Vector3(r.randf_range(7.0, 9.0), r.randf_range(5.0, 6.5), r.randf_range(8.0, 10.0))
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
		# Außerhalb der Inseln stürzt der Fels steil in die Tiefe unter das Wolkenmeer
		var sd: = _land_sd(p.x, p.z)
		if sd < 0.0:
			p.y -= smoothstep(0.0, 3.0, -sd) * (48.0 + maxf(0.0, p.y))
		v[i] = p
		# Trampelerde neben Wegen und Plätzen
		farbe[i] = Color(1.0 - smoothstep(0.6, 4.2, d + sin(p.x * 1.3) * cos(p.z * 1.1) * 0.9), 0, 0) if sd >= 0.0 else Color(0, 0, 0)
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


# ---------------------------------------------------------------- Belag

static func _pflaster(w: World):
	for n in WEGE:
		_band(w, strecke(WEGE[n][2], 1.0), WEGE[n][0], WEGE[n][1])
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		_scheibe(w, Vector3(k[0], 0, k[1]), k[3], k[4])

static func _band(w: World, pkt: Array, breite: float, mat: String):
	const Q: = 6
	const R: = Q + 5
	var v: = PackedVector3Array()
	var idx: = PackedInt32Array()
	var quers: Array[Vector3] = []
	for i in pkt.size():
		var p: Vector3 = pkt[i][0]
		var quer: Vector3 = Vector3(pkt[i][1].z, 0, -pkt[i][1].x)
		quers.append(quer)
		var links: float = breite / 2.0 + sin(i * 1.9) * 0.22 + sin(i * 0.73) * 0.25
		var rechts: float = breite / 2.0 + cos(i * 1.7) * 0.22 + sin(i * 0.61 + 2.0) * 0.25
		var basis: = v.size()
		for k in Q + 3:
			var u: = lerpf(-rechts, links, clampf((k - 1.0) / Q, 0.0, 1.0))
			var q: = p + quer * u
			# leichte Wölbung, nur die Kanten sind flach abgeschrägt
			q.y = feld(q.x, q.z) + 0.05 + 0.05 * (1.0 - pow(2.0 * u / breite, 2.0)) - (0.14 if k == 0 or k == Q + 2 else 0.0)
			v.append(q)
		# Dicke der Steinplatte, unten etwas unregelmäßig
		var tief: = 0.62 + 0.12 * sin(i * 0.47) + 0.08 * sin(i * 0.19 + 1.3)
		var oben_l: Vector3 = v[basis]
		var oben_r: Vector3 = v[basis + Q + 2]
		v.append(Vector3(oben_r.x, oben_r.y - tief, oben_r.z))
		v.append(Vector3(oben_l.x, oben_l.y - tief, oben_l.z))
		# Schwebende Abschnitte bekommen Steinrippen unter der Platte
		var trag: = _h[_zelle(p.x, p.z)]
		if i % 4 == 2 and trag < p.y - 1.6:
			_band_stuetze(w, p, pkt[i][1], breite, oben_l.y, tief, i)
	for i in pkt.size() - 1:
		var r0: = i * R
		var r1: = (i + 1) * R
		var quer: Vector3 = quers[i].normalized()
		for s in R:
			var a: = r0 + s
			var b: = r0 + (s + 1) % R
			var c: = r1 + s
			var d: = r1 + (s + 1) % R
			var aus: Vector3
			if s <= Q + 1:
				aus = Vector3.UP
			elif s == Q + 2:
				aus = quer
			elif s == Q + 3:
				aus = Vector3.DOWN
			else:
				aus = -quer
			_dreieck_aussen(idx, v, a, c, b, aus)
			_dreieck_aussen(idx, v, b, c, d, aus)
	_platte(w, v, idx, mat, false)

static func _band_stuetze(w: World, p: Vector3, dir: Vector3, breite: float, oben_y: float, tief: float, i: int):
	var yaw: = atan2(dir.x, dir.z)
	var unten: = oben_y - tief
	var bh: = 1.7 + 0.5 * sin(i * 0.73)
	w.deco_box(Vector3(p.x, unten - bh * 0.5 + 0.12, p.z), Vector3(breite * 0.64, bh, 1.25), "rock_dark", Vector3(0, yaw, 0))
	var bh2: = 1.3 + 0.35 * sin(i * 0.41 + 0.7)
	w.deco_box(Vector3(p.x, unten - bh - bh2 * 0.5 + 0.1, p.z), Vector3(breite * 0.34, bh2, 0.8), "rock_dark", Vector3(0, yaw, 0))

static func _dreieck_aussen(idx: PackedInt32Array, v: PackedVector3Array, a: int, b: int, c: int, aus: Vector3):
	var f: = (v[c] - v[a]).cross(v[b] - v[a])
	if f.dot(aus) >= 0.0:
		idx.append_array([a, b, c])
	else:
		idx.append_array([a, c, b])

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

static func _platte(w: World, v: PackedVector3Array, idx: PackedInt32Array, mat: String, flach: = true):
	var n: = PackedVector3Array()
	n.resize(v.size())
	for t in range(0, idx.size(), 3):
		var f: = (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]])
		if flach and f.y < 0.0:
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


# ---------------------------------------------------------------- Orte und Szenen

static func _orte(w: World):
	# ---- Einstieg an der Schwelle im Gewitter
	w.spawn("r_start", ort(START.x, START.z, 0.1), 0.0)
	w.bonfire("r_fuss", ort(5, 2), "Schwelle im Gewitter")
	w.tablet(ort(-5.3, 4.2), PI, "Am Rand des Risses", ["Hier oben regnet es seit dem Tag, an dem die Sonne verschlungen wurde.", "Wer gestorben ist, ohne loszulassen, den hat der Sturm aufgehoben."])
	for s in [-1.0, 1.0]:
		w.prop("v_riss_saeule%d" % (1 if s < 0 else 2), ort(s * 7.8, -4.0, -0.2), s * 0.4, Vector3.ONE * 1.1)
		w.glow(ort(s * 7.8, -4.0, 1.6), Color(0.5, 0.65, 1.0), 1.2, 8.0)
	# Die Spalte im Boden östlich des Startplateaus
	_rissrand(w, 8, 10, 14, 16)

	# ---- Felsbrücke über die erste Schlucht
	var tl: = ort(-2.5, 24.0)
	var tr: = ort(2.5, 24.0)
	w.balustrade(Vector3(tl.x, 1.9, 25.0), Vector3(tl.x, 1.9, 43.0))
	w.balustrade(Vector3(tr.x, 1.9, 25.0), Vector3(tr.x, 1.9, 43.0))
	Areas3._torii(w, ort(0, 24.6), 0.0, 1.15)
	Areas3._torii(w, ort(0, 42.4), 0.0, 1.15)

	# ---- Die Sturmsenke: der Boden ist eingebrochen
	for p in [[-6.5, 51.5], [6.8, 52.0], [-2.5, 61.5], [9.0, 63.0]]:
		w.prop("rubble", ort(p[0], p[1], -0.06), w.rf(0, TAU), Vector3.ONE * w.rf(0.5, 0.9))
	w.plant("v_riss_baum1", ort(-3.0, 53.5, -0.1), 1.15, 0.8)
	w.glow(ort(-3.0, 53.5, 1.8), Color(0.5, 0.65, 1.0), 1.4, 9.0)
	for i in 6:
		var a: = i * TAU / 6.0 + 0.4
		var p: = Vector3(sin(a) * 6.5, 0, 56 + cos(a) * 6.5)
		if i % 2 == 0:
			w.plant("v_riss_kristall%d" % (1 + i % 3), ort(p.x, p.z, -0.05), w.rf(0.5, 0.85), w.rf(0, TAU), 0.3)
		else:
			w.prop("rock%d" % (i % 4), ort(p.x, p.z, -0.15), w.rf(0, TAU), Vector3.ONE * w.rf(0.35, 0.6), true, {"stone": "rock_dark"})
	# Zerbrochene Säulen und Gedenksteine am Rand
	for p in [[-9.0, 64.5], [9.5, 66.5], [-8.0, 48.0]]:
		w.plant("v_riss_saeule%d" % (1 + int(absf(p[0])) % 2), ort(p[0], p[1], -0.15), w.rf(0.85, 1.15), w.rf(0, TAU), 0.5)

	# ---- Ostterrasse: erhöhter Felsvorsprung mit Blick über die Senke
	for i in 5:
		var a: = i * TAU / 5.0 + 0.6
		var p: = Vector3(40 + sin(a) * 6.8, 0, 57 + cos(a) * 6.8)
		w.prop("rubble" if i % 2 == 0 else "rock%d" % (i % 4), ort(p.x, p.z, -0.1), w.rf(0, TAU), Vector3.ONE * w.rf(0.35, 0.7), false, {"stone": "rock_dark"} if i % 2 == 1 else {})
	w.plant("v_riss_baum2", ort(45.0, 51.5, -0.1), 1.0, 2.2)
	w.glow(ort(45.0, 51.5, 1.6), Color(0.5, 0.65, 1.0), 1.2, 9.0)

	# ---- Die Steige hinauf und das Hochplateau
	for s in [-1.0, 1.0]:
		w.plant("v_riss_saeule%d" % (1 if s < 0 else 2), ort(6.0 + s * 4.2, 74.0, -0.2), w.rf(0.95, 1.2), s * 0.3, 0.5)
		w.brazier(ort(7.2 + s * 4.6, 88.0), Color(0.55, 0.7, 1.0))
	for p in [[-7.0, 99.5], [7.2, 100.5], [-4.5, 109.5], [5.5, 110.0]]:
		w.plant("v_riss_saeule%d" % (1 + int(absf(p[0])) % 2), ort(p[0], p[1], -0.2), w.rf(1.0, 1.3), w.rf(0, TAU), 0.6)
		w.prop("rock%d" % (int(absf(p[0] + p[1])) % 4), ort(p[0] + 1.8, p[1] + 1.4, -0.15), w.rf(0, TAU), Vector3.ONE * w.rf(0.3, 0.55), false, {"stone": "rock_dark"})
	_rissrand(w, 15, 99, 17, 108)

	# ---- Westterrasse, höher als das Plateau
	w.plant("v_riss_kristall2", ort(-41.0, 104.5, -0.05), 1.35, 0.4, 0.5)
	w.glow(ort(-41.0, 104.5, 2.2), Color(0.55, 0.7, 1.0), 2.0, 12.0)
	for p in [[-46.0, 93.5], [-37.5, 94.0], [-48.5, 102.0]]:
		w.prop("rock%d" % (int(absf(p[0])) % 4), ort(p[0], p[1], -0.2), w.rf(0, TAU), Vector3.ONE * w.rf(0.4, 0.75), true, {"stone": "rock_dark"})
	Areas3._torii(w, ort(-36.6, 100.0), PI / 2, 1.0)

	# ---- Westklippe: hoher Felsvorsprung über der Senke
	w.plant("v_riss_kristall3", ort(-47.0, 57.5, -0.05), 1.2, 1.1, 0.5)
	w.glow(ort(-47.0, 57.5, 2.0), Color(0.55, 0.7, 1.0), 2.0, 11.0)
	for p in [[-43.0, 53.0], [-51.0, 62.0], [-40.0, 61.5]]:
		w.plant("v_riss_saeule%d" % (1 + int(absf(p[0])) % 2), ort(p[0], p[1], -0.2), w.rf(0.9, 1.2), w.rf(0, TAU), 0.5)
		w.prop("rock%d" % (int(absf(p[0] + p[1])) % 4), ort(p[0], p[1] + 1.4, -0.15), w.rf(0, TAU), Vector3.ONE * w.rf(0.35, 0.6), false, {"stone": "rock_dark"})
	w.brazier(ort(-40.5, 58.0), Color(0.55, 0.7, 1.0))
	w.chest("r_runen1", ort(-52.0, 58.0), PI / 2, "runes", 3200, "Verlorene Seele (3200 Runen)")

	# ---- Nordwestgrat: die höchste Insel, über den Wolken
	w.plant("v_riss_kristall1", ort(-68.5, 88.0, -0.1), 1.5, 0.8, 0.5)
	w.glow(ort(-68.5, 88.0, 2.4), Color(0.6, 0.75, 1.0), 2.4, 13.0)
	for p in [[-66.0, 76.5], [-72.0, 79.0], [-62.0, 81.0]]:
		w.prop("rock%d" % (int(absf(p[0])) % 4), ort(p[0], p[1], -0.2), w.rf(0, TAU), Vector3.ONE * w.rf(0.45, 0.8), true, {"stone": "rock_dark"})
	Areas3._torii(w, ort(-63.0, 87.2), PI / 2 + 0.3, 1.0)
	w.brazier(ort(-70.5, 83.5), Color(0.55, 0.7, 1.0))
	w.chest("r_runen2", ort(-71.0, 89.0), PI / 2, "runes", 4200, "Verlorene Seele (4200 Runen)")
	w.thunder_spot(ort(-67.0, 84.0), 9.0)

	# ---- Ostgrat: windiger Ausguck östlich des Hochplateaus
	for p in [[36.0, 96.5], [45.0, 106.0], [42.0, 94.0]]:
		w.plant("v_riss_saeule%d" % (1 + int(absf(p[1])) % 2), ort(p[0], p[1], -0.2), w.rf(0.85, 1.1), w.rf(0, TAU), 0.5)
	w.plant("v_riss_baum1", ort(36.5, 108.0, -0.15), 1.05, 1.3, 0.35)
	w.brazier(ort(35.5, 101.0), Color(0.55, 0.7, 1.0))
	w.glow(ort(44.0, 102.0, 1.6), Color(0.55, 0.7, 1.0), 1.3, 8.0)
	w.plant("v_riss_kristall2", ort(44.5, 103.5, -0.08), 0.85, 2.2)
	w.chest("r_glut2", ort(44.0, 104.5), -PI / 2, "glut", 6, "Glutsteine x6")

	# ---- Vorplatz des Auges und das Auge des Sturms
	w.bonfire("r_ende", ort(0, 140), "Auge des Sturms")
	w.tablet(ort(-6.5, 163), PI, "Letzte Tafel", ["Ren stand hier und hielt den Himmel zu, damit nichts hinabfällt.", "Nun hältst du ihn offen."] if G.flag("boss_geist") else ["Jenseits der Brücke hält Ren den Himmel zu, damit nichts hinabfällt.", "Er lässt niemanden vorbei, den der Sturm nicht kennt."])
	w.thunder_spot(ort(0, 150), 13.0)
	w.thunder_spot(Vector3(-34, -8, 40), 10.0)
	# Der schwebende Kristall über der Arena: von fast überall zu sehen
	w.plant("v_riss_kristall1", Vector3(0, 26, 150), 7.5, 0.3)
	w.glow(Vector3(0, 27, 150), Color(0.5, 0.65, 1.0), 4.0, 40.0)
	for i in 10:
		var a: = i * TAU / 10.0
		var p: = Vector3(sin(a) * 14.0, 0, 150 + cos(a) * 14.0)
		if i != 0: # i 0 steht vor der Brücke
			w.plant("v_riss_saeule%d" % (1 + i % 2), ort(p.x, p.z, -0.2), 1.2, w.rf(0, TAU), 0.7)
	for a in [-0.75, 0.75, 2.4, -2.4]:
		w.brazier(ort(sin(a) * 11.6, 150 + cos(a) * 11.6), Color(0.55, 0.7, 1.0))
	# Verstreute Brocken und Kristalle auf dem Vorplatz
	for p in [[11.5, 139.0], [-11.0, 145.0], [10.8, 154.0], [-11.2, 158.0], [11.0, 162.0]]:
		w.plant("v_riss_kristall%d" % (1 + int(absf(p[0] + p[1])) % 3), ort(p[0], p[1], -0.05), w.rf(0.6, 1.0), w.rf(0, TAU), 0.4)
		w.glow(ort(p[0], p[1], 1.6), Color(0.5, 0.65, 1.0), 1.2, 8.0)
	for p in [[8.0, 141.0], [-8.5, 149.5], [7.5, 148.5]]:
		w.prop("rock%d" % (int(absf(p[0])) % 4), ort(p[0], p[1], -0.18), w.rf(0, TAU), Vector3.ONE * w.rf(0.4, 0.7), true, {"stone": "rock_dark"})

	# ---- Schwebende Brocken rings um die Inseln, über den Abgründen und unter den Rändern
	for i in 36:
		var p: = Vector3(w.rf(X0 + 8.0, X0 + NX - 10.0), 0, w.rf(-16, 168))
		if _nahe_weg(p.x, p.z, 5.0):
			continue
		if Vector2(p.x, p.z - 170.0).length() < 34.0:
			continue
		var sd: = _land_sd(p.x, p.z)
		var y: float
		if sd < -2.0:
			y = feld(p.x, p.z) * 0.5 + w.rf(-10.0, 16.0)
		else:
			y = feld(p.x, p.z) + w.rf(17.0, 27.0)
		w.plant("v_riss_brocken%d" % (1 + i % 4), Vector3(p.x, y, p.z), w.rf(0.7, 2.3), w.rf(0, TAU))
	for i in 12:
		var a: = i * TAU / 12.0 + 0.3
		var r: = w.rf(34, 70)
		var p: = Vector3(sin(a) * r, 0, 30 + cos(a) * r * 1.6)
		if Vector2(p.x, p.z - 170.0).length() < 34.0 or _land_sd(p.x, p.z) > 0.0:
			continue
		w.prop("rock%d" % (i % 4), Vector3(p.x, w.rf(-4.0, 14.0), p.z), w.rf(0, TAU), Vector3(w.rf(1.4, 3.0), w.rf(0.9, 1.8), w.rf(1.4, 2.8)), false, {"stone": "rock_dark"}).rotation = Vector3(w.rf(-0.6, 0.6), w.rf(0, TAU), w.rf(-0.6, 0.6))

	# ---- Ostbucht, Himmelszinne und Ostkamm (Ostschleife)
	w.plant("v_riss_saeule1", ort(48.5, 7.0, -0.2), 1.0, 0.5, 0.5)
	w.plant("v_riss_kristall3", ort(57.5, 17.5, -0.08), 0.9, 1.2)
	w.brazier(ort(56.5, 14.5), Color(0.55, 0.7, 1.0))
	w.tablet(ort(44.0, 12.2), -PI / 2, "Tafel an der Ostbucht", ["Oestlich treibt eine Insel hoeher als alle anderen aus dem Gewitter.", "Die Wolkenritter nennen sie die Himmelszinne und steigen nur bei Windstille hinauf."])
	w.chest("r_runen3", ort(61.5, 8.0), PI / 2, "runes", 2800, "Verlorene Seele (2800 Runen)")
	w.plant("v_riss_baum2", ort(63.0, 21.0, -0.15), 1.1, 1.7, 0.35)
	w.glow(ort(63.0, 21.0, 1.6), Color(0.5, 0.65, 1.0), 1.2, 8.0)
	# Himmelszinne: hoechste Insel des Gewitterlands
	for i in 6:
		var a: = i * TAU / 6.0 + 0.3
		var p: = Vector3(88.0 + sin(a) * 6.4, 0, 17.0 + cos(a) * 6.4)
		w.plant("v_riss_saeule%d" % (1 + i % 2), ort(p.x, p.z, -0.2), w.rf(0.95, 1.25), w.rf(0, TAU), 0.6)
	w.plant("v_riss_kristall1", ort(94.0, 22.0, -0.1), 1.6, 0.6, 0.55)
	w.glow(ort(94.0, 22.0, 2.6), Color(0.6, 0.75, 1.0), 2.6, 14.0)
	w.thunder_spot(ort(90.0, 15.0), 10.0)
	w.brazier(ort(82.0, 15.0), Color(0.55, 0.7, 1.0))
	w.brazier(ort(93.0, 11.0), Color(0.55, 0.7, 1.0))
	w.plant("v_riss_baum1", ort(84.5, 12.5, -0.15), 1.2, 2.4, 0.35)
	w.tablet(ort(85.0, 22.5), -PI / 2, "Tafel der Zinne", ["Von hier sieht man das Auge des Sturms und alle Inseln zugleich.", "Wer hinunterblickt, hoert den Regen nicht mehr. Nur das Wolkenmeer rauscht."])
	w.chest("r_glut3", ort(95.0, 17.0), -PI / 2, "glut", 6, "Glutsteine x6")
	for p in [[80.5, 20.0], [96.0, 13.5], [92.0, 26.0]]:
		w.prop("rock%d" % (int(absf(p[0] + p[1])) % 4), ort(p[0], p[1], -0.18), w.rf(0, TAU), Vector3.ONE * w.rf(0.4, 0.75), true, {"stone": "rock_dark"})
	# Ostkamm: Abstieg zur Ostterrasse
	for p in [[70.0, 33.0], [84.0, 40.0], [72.0, 48.0], [88.0, 52.0]]:
		w.plant("v_riss_saeule%d" % (1 + int(absf(p[0] + p[1])) % 2), ort(p[0], p[1], -0.2), w.rf(0.85, 1.15), w.rf(0, TAU), 0.5)
	w.plant("v_riss_baum1", ort(64.0, 42.0, -0.15), 1.1, 0.9, 0.35)
	w.plant("v_riss_kristall2", ort(78.0, 57.0, -0.08), 1.0, 0.2)
	w.glow(ort(78.0, 57.0, 1.8), Color(0.55, 0.7, 1.0), 1.5, 9.0)
	w.brazier(ort(74.0, 50.0), Color(0.55, 0.7, 1.0))
	# ---- Westufer, Westschwelle, Weststeg und Nordsteg (Westschleife)
	w.plant("v_riss_saeule2", ort(-53.0, 4.0, -0.2), 1.05, 1.0, 0.5)
	w.plant("v_riss_kristall3", ort(-64.0, 15.0, -0.08), 0.95, 0.7)
	w.glow(ort(-64.0, 15.0, 1.8), Color(0.55, 0.7, 1.0), 1.4, 8.0)
	w.plant("v_riss_baum2", ort(-49.0, 16.0, -0.15), 1.0, 2.0, 0.35)
	w.brazier(ort(-60.0, 10.5), Color(0.55, 0.7, 1.0))
	w.tablet(ort(-58.0, 6.5), PI / 2, "Tafel am Westufer", ["Die Inseln wandern. Wer hier steht, merkt es erst, wenn der Sprung zu weit wird.", "Ueber die Schwelle im Westen tragen Felsstege zur Klippe ueber der Sturmsenke."])
	w.chest("r_glut4", ort(-66.0, 5.5), PI / 2, "glut", 6, "Glutsteine x6")
	for p in [[-80.0, 8.0], [-96.0, 9.0], [-92.0, 18.0]]:
		w.plant("v_riss_saeule%d" % (1 + int(absf(p[0] + p[1])) % 2), ort(p[0], p[1], -0.2), w.rf(0.9, 1.2), w.rf(0, TAU), 0.55)
	w.brazier(ort(-91.0, 13.5), Color(0.55, 0.7, 1.0))
	w.plant("v_riss_kristall1", ort(-81.0, 20.0, -0.1), 1.3, 1.9, 0.45)
	w.glow(ort(-81.0, 20.0, 2.2), Color(0.6, 0.75, 1.0), 2.0, 11.0)
	w.plant("v_riss_baum1", ort(-86.5, 34.0, -0.15), 1.05, 0.6, 0.35)
	w.plant("v_riss_kristall2", ort(-89.0, 40.0, -0.08), 0.9, 2.8)
	w.glow(ort(-89.0, 40.0, 1.8), Color(0.55, 0.7, 1.0), 1.4, 8.0)
	w.prop("rubble", ort(-82.0, 44.0, -0.06), 0.8, Vector3.ONE * 0.8)
	w.tablet(ort(-70.0, 53.5), 0.0, "Tafel am Nordsteg", ["Die Stege sind aelter als die Feste. Der Sturm hat sie nicht genommen, weil sie ihm zu leicht sind."])
	w.plant("v_riss_saeule1", ort(-63.0, 61.0, -0.2), 1.0, 0.9, 0.5)
	w.plant("v_riss_kristall3", ort(-69.0, 65.0, -0.08), 0.85, 1.5)
	w.glow(ort(-69.0, 65.0, 1.7), Color(0.55, 0.7, 1.0), 1.3, 8.0)
	for e in [["sturmling", 48.0, 14.0], ["wolkenritter", 84.5, 20.5], ["wolkenritter", 92.0, 14.5], ["sturmling", 72.0, 44.0],
			["sturmling", -52.0, 14.0], ["wolkenritter", -62.0, 8.0], ["wolkenritter", -85.0, 34.0], ["sturmling", -68.0, 52.0]]:
		w.enemy(e[0], ort(e[1], e[2], 0.1), PI)

	# ---- Gegner: sie bewachen Senke, Steige, Terrassen und den Vorplatz
	for e in [["sturmling", -6.5, 54.0], ["sturmling", 7.5, 59.0], ["wolkenritter", 4.0, 67.5], ["sturmling", 42.0, 59.0],
			["wolkenritter", -6.0, 100.0], ["sturmling", 6.0, 100.0], ["sturmling", 7.0, 108.0], ["wolkenritter", -42.0, 102.0],
			["sturmling", -46.0, 55.0], ["sturmling", -50.0, 61.0], ["wolkenritter", -66.0, 85.5], ["sturmling", -61.0, 84.5], ["wolkenritter", 40.0, 103.5],
			["wolkenritter", 8.0, 156.0], ["wolkenritter", -8.0, 156.0]]:
		w.enemy(e[0], ort(e[1], e[2], 0.1), PI)

	# ---- Truhen
	w.chest("r_klinge", ort(-9.0, 105.0), PI / 2, "weapon", "riftblade", G.WEAPONS.riftblade.name)
	w.chest("r_katana", ort(44.0, 58.0), -PI / 2, "weapon", "riftkatana", G.WEAPONS.riftkatana.name)
	w.chest("r_stab", ort(-45.0, 99.0), PI / 2, "weapon", "riftstaff", G.WEAPONS.riftstaff.name)
	w.chest("r_axt", ort(-4.0, 158.0), PI, "weapon", "riftaxe", G.WEAPONS.riftaxe.name)
	w.chest("r_scherbe", ort(9.0, 53.5), -PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.chest("r_glut", ort(-8.5, 141.0), PI / 2, "glut", 8, "Glutsteine x8")


static func _nahe_weg(x: float, z: float, r: float) -> bool:
	for n in WEGE:
		for e in strecke(WEGE[n][2], 2.0):
			if Vector2(e[0].x - x, e[0].z - z).length() < r:
				return true
	return false

# Kleine Felsstücke und Kristalle entlang eines Bodenrisses
static func _rissrand(w: World, x0: float, z0: float, x1: float, z1: float):
	var r: = RandomNumberGenerator.new()
	r.seed = int(absf(x0 * 71.0 + z0 * 37.0))
	for i in 7:
		var t: = (i + 0.5) / 7.0
		var p: = Vector2(lerp(x0, x1, t), lerp(z0, z1, t)) + Vector2(r.randf_range(-1.6, 1.6), r.randf_range(-1.6, 1.6))
		if art(p.x, p.y) != FREI or _land_sd(p.x, p.y) < 1.0:
			continue
		if i % 2 == 0:
			w.plant("v_riss_kristall%d" % (1 + i % 3), ort(p.x, p.y, -0.1), r.randf_range(0.35, 0.65), r.randf_range(0, TAU))
		else:
			w.prop("rubble", ort(p.x, p.y, -0.06), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.5, 0.9))


# ---------------------------------------------------------------- Saum: Randkram, tote Bäume, Laternen

static func _saum(w: World):
	var r: = RandomNumberGenerator.new()
	r.seed = 8123
	# Kleinkram und Kristalle an den Wegrändern
	for n in WEGE:
		var pkt: = strecke(WEGE[n][2], 1.0)
		for s in [-1.0, 1.0]:
			var i: = r.randi_range(2, 6)
			while i < pkt.size() - 2:
				var e: Array = pkt[i]
				var quer: Vector3 = Vector3(e[1].z, 0, -e[1].x) * s
				var p: Vector3 = e[0] + quer * (float(WEGE[n][0]) / 2.0 + 1.1)
				var c: = _zelle(p.x, p.z)
				if _art[c] != FREI or _weit[c] < 1.2 or _land_sd(p.x, p.z) < 1.0:
					i += 1
					continue
				var z: = r.randf()
				if z < 0.3:
					w.prop("rubble", ort(p.x, p.z, -0.06), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.45, 0.9))
					i += 3
				elif z < 0.5:
					w.plant("v_riss_kristall%d" % (1 + r.randi() % 3), ort(p.x, p.z, -0.08), r.randf_range(0.35, 0.8), r.randf_range(0, TAU))
					if r.randf() < 0.3:
						w.glow(ort(p.x, p.z, 1.0), Color(0.5, 0.65, 1.0), 0.7, 5.0)
					i += 3
				elif z < 0.62:
					w.plant("v_riss_baum%d" % (1 + r.randi() % 2), ort(p.x, p.z, -0.15), r.randf_range(0.8, 1.2), r.randf_range(0, TAU), 0.3)
					i += 5
				elif z < 0.75:
					w.plant("v_riss_saeule%d" % (1 + r.randi() % 2), ort(p.x, p.z, -0.2), r.randf_range(0.6, 1.0), r.randf_range(0, TAU), 0.4)
					i += 5
				else:
					w.prop("rock%d" % (r.randi() % 4), ort(p.x, p.z, -0.2), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.22, 0.5), false, {"stone": "rock_dark"})
					i += 4
	# Laternen am Wegrand: nur etwa 60 % brennen, kaltes Blau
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
				w.lantern(ort(p.x, p.z), Color(0.55, 0.7, 1.0), 1.9)
			else:
				w.hw("post_lantern", ort(p.x, p.z), r.randf_range(0, TAU), 1.0, 0.15)
	# Kleinkram und Kristalle auf den Plätzen, Rand bleibt frei
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		for i in int(float(k[3]) * 3.0):
			var a: = r.randf_range(0, TAU)
			var d: = float(k[3]) * r.randf_range(0.35, 0.85)
			var p: = Vector3(k[0], 0, k[1]) + Vector3(sin(a), 0, cos(a)) * d
			if _land_sd(p.x, p.z) < 0.6:
				continue
			var o: = ort(p.x, p.z)
			var z: = r.randf()
			if z < 0.6:
				w.prop("rubble", o + Vector3(0, -0.06, 0), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.3, 0.6))
			elif z < 0.78:
				w.plant("v_riss_kristall%d" % (1 + r.randi() % 3), o + Vector3(0, -0.06, 0), r.randf_range(0.3, 0.6), r.randf_range(0, TAU))
			else:
				w.deco_box(o + Vector3(0, 0.03, 0), Vector3(r.randf_range(0.1, 0.4), r.randf_range(0.06, 0.18), r.randf_range(0.1, 0.35)), "stone_dark", Vector3(r.randf_range(-0.2, 0.2), r.randf_range(0, TAU), 0))
	# Tote Bäume und große Kristalle abseits der Wege
	for p in [[-14.0, 12.0, 1.2], [16.0, 14.0, 1.3], [-17.0, 18.0, 1.15], [15.0, 24.0, 1.1], [16.0, 52.0, 1.3], [18.0, 68.0, 1.25],
			[-14.0, 49.0, 1.25], [-15.0, 65.0, 1.2], [36.0, 49.0, 1.3], [50.0, 63.0, 1.2], [-16.0, 95.0, 1.25], [17.0, 95.0, 1.2],
			[-13.0, 113.0, 1.2], [15.0, 115.0, 1.2], [-50.0, 94.0, 1.3], [-35.0, 109.0, 1.25], [-55.0, 54.0, 1.3], [-39.0, 67.0, 1.2],
			[-52.0, 67.0, 1.25], [-73.0, 87.0, 1.3], [-63.0, 76.0, 1.2], [-33.0, 99.0, 1.2], [35.0, 98.0, 1.25], [48.0, 107.0, 1.2],
			[-16.0, 141.0, 1.25], [17.0, 142.0, 1.2], [-19.0, 159.0, 1.3], [19.0, 161.0, 1.25]]:
		if art(p[0], p[1]) != FREI or abstand(p[0], p[1]) < 3.0 or _land_sd(p[0], p[1]) < 1.5:
			continue
		w.plant("v_riss_baum%d" % (1 + int(absf(p[0] + p[1])) % 2), ort(p[0], p[1], -0.2), p[2], r.randf_range(0, TAU), 0.45)
	for p in [[-11.0, -7.0], [15.0, -5.0], [-16.0, 12.0], [17.0, 13.0], [10.0, 49.0], [19.0, 63.0], [-12.0, 52.0], [-17.0, 64.0], [37.0, 64.0], [50.0, 48.0],
			[-14.0, 97.0], [14.0, 100.0], [-17.0, 111.0], [13.0, 112.0], [-50.0, 88.0], [-34.0, 93.0], [-51.0, 109.0], [-34.0, 107.0], [-54.0, 63.0], [-39.0, 51.0],
			[-54.0, 55.0], [-38.0, 65.0], [-73.0, 79.0], [-62.0, 90.0], [-70.0, 91.0], [-46.0, 97.0], [36.0, 108.0], [46.0, 95.0], [-16.0, 137.0], [18.0, 139.0],
			[-20.0, 154.0], [20.0, 159.0]]:
		if art(p[0], p[1]) != FREI or abstand(p[0], p[1]) < 2.0 or _land_sd(p[0], p[1]) < 1.5:
			continue
		w.plant("v_riss_kristall%d" % (1 + int(absf(p[0] * 2.0 + p[1])) % 3), ort(p[0], p[1], -0.15), r.randf_range(0.7, 1.3), r.randf_range(0, TAU), 0.4)


# ---------------------------------------------------------------- Bewuchs

static func _gras(w: World):
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var mb: = maske.get_width() - 1
	var r: = RandomNumberGenerator.new()
	r.seed = 4711
	const SORTEN: = ["v_sturm_gras1", "v_sturm_gras2", "v_feld_gras1", "v_feld_gras2"]
	var dicht: int = [2, 5, 8][Gfx.v("g_plants")]
	var fern: = {}
	var nah: = {}
	for j in range(1, NZ - 1):
		for i in range(1, NX - 1):
			var c: = j * NX + i
			if _wer[c] < 0 or _art[c] != FREI:
				continue
			if _land_sd(X0 + i, Z0 + j) < 0.6:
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
			var gruen: = maske.get_pixel(int(fposmod(u.x, 1.0) * mb), int(fposmod(u.y, 1.0) * mb)).r > 0.5
			# Im Gewitterland steht nur dürres Gras: auf nacktem Stein fast nichts
			var menge: = (1 + dicht / 2) if gruen else (1 if r.randf() < 0.08 else 0)
			for g in menge:
				var dx: = r.randf_range(-0.5, 0.5)
				var dz: = r.randf_range(-0.5, 0.5)
				var sorte: = r.randi() % SORTEN.size()
				var ziel: = fern if g == 0 else nah
				var key: = Vector3i(sorte, floori(p.x / 20.0), floori(p.z / 20.0))
				if not ziel.has(key):
					ziel[key] = []
				var s: = r.randf_range(0.75, 1.2)
				var b: = Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s * 1.25, s * r.randf_range(0.8, 1.3), s * 1.25))
				ziel[key].append(Transform3D(b, p + Vector3(dx, gx * dx + gz * dz - 0.05, dz)))
	for key in fern:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), fern[key], 40.0)
	for key in nah:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), nah[key], 16.0)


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
	r.seed = 23
	# Ferne schwebende Inseln ringsum, auf verschiedenen Höhen über dem Wolkenmeer
	for i in 28:
		var a: = i * TAU / 28.0 + r.randf_range(-0.09, 0.09)
		var d: = r.randf_range(150.0, 360.0)
		var px: = sin(a) * d
		var pz: = 80.0 + cos(a) * d
		if Vector2(px, pz - 170.0).length() < 95.0:
			continue
		var s: = r.randf_range(6.0, 15.0)
		var dick: = r.randf_range(22.0, 48.0)
		var oben: = r.randf_range(-6.0, 40.0)
		var hoch: = dick / 5.42
		var mi: = MeshInstance3D.new()
		mi.mesh = netz
		mi.material_override = st
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, hoch, s)), Vector3(px, oben - 2.29 * hoch, pz))
		halter.add_child(mi)
		# Gipfelkristall und ein kaltes Licht auf der fernen Insel
		if i % 3 == 0:
			w.plant("v_riss_kristall%d" % (1 + i % 3), Vector3(px, oben + 0.4, pz), r.randf_range(2.5, 4.5), r.randf_range(0, TAU))
			w.glow(Vector3(px, oben + 3.0, pz), Color(0.5, 0.65, 1.0), 2.2, 42.0)
	# Türme und Nadeln in der Ferne, blau verglast, zwischen den Wolken
	var blau: = Lib.emat("far_glass_riss", Color(0.42, 0.56, 1.0), 0.7)
	for i in 8:
		var a: = i * TAU / 8.0 + 0.4
		var d: = r.randf_range(160.0, 250.0)
		var px: = sin(a) * d
		var pz: = 80.0 + cos(a) * d
		if Vector2(px, pz - 170.0).length() < 95.0:
			continue
		w.prop("spire_big" if i % 2 == 0 else "spire_small", Vector3(px, r.randf_range(-30.0, -14.0), pz), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(1.8, 3.0), false, {"glass": blau})
	# Der große Turm über dem Auge des Sturms, von fast überall zu sehen
	w.prop("spire_big", Vector3(16, -4, 268), 0.3, Vector3.ONE * 3.0, false, {"glass": blau})
	w.prop("spire_small", Vector3(-46, -2, 250), -0.2, Vector3.ONE * 2.2, false, {"glass": blau})
	# Weit unten das Wolkenmeer, darunter nur die Leere
	w.cloud_sea(Vector3(0, 0, 80), -18.0, Color(0.16, 0.18, 0.34, 0.72), Color(0.07, 0.08, 0.16), 0.0, 520, 460.0)
