class_name Mond
# Der Mondscheingarten. Eiskaltes Nachtblau, Schnee und Eis, silbernes Licht; Wahrzeichen ist der Mondsdom.
# Der Ablauf ist der alte: Mondpforte, Zugbrücke, Göttlicher Garten mit den drei Wächtern, Teichgarten,
# Wintergarten der Königin, Frostlabyrinth mit der Gruft darunter, Vorplatz des Mondsdoms, die Domstiege
# hinauf zum Sternengarten und die Arena hinter dem Eistor.
#
# Das Gelände besteht aus dem Felsmodell assets/models/felsen: groß gezogen, schneebedeckt getönt und so
# gebogen, dass es dem Höhenfeld der Wege und Plätze folgt. Der Weg steigt in drei Stufen: die Gruft liegt
# bei -5, der Garten bei 0, Terrasse und Sternengarten liegen bei 5. Darüber und darunter fallen die Felsen
# zu Nebelmeer und Gipfeln ab.
#
# Aufbau wie in vorstadt.gd und friedhof.gd: FLACH, RAMPS und KREISE beschreiben das Höhenfeld. Darauf
# liegen Pflaster und Bauten, dazwischen wächst der Fels heraus. Ein Raster von einem Meter merkt sich,
# was wo liegt.

const FELS: = "res://assets/models/felsen/felsen.gltf"

const X0: = -112.0
const Z0: = -34.0
const NX: = 232
const NZ: = 268

# Was auf einer Rasterzelle liegt
enum {FREI, WEG, PLATZ, ZONE, TIEF}

const ARENA: = Vector3(0, 0, 150)

# Feste Höhenlagen: [x0, z0, x1, z1, Höhe, Art]
const FLACH: = [
	[-7.0, -8.0, 7.0, 8.0, 0.0, PLATZ],            # Mondpforte
	[-4.5, 8.0, 4.5, 45.5, 0.0, WEG],              # Zugbrückengang
	[-57.0, 8.0, -4.5, 43.5, 0.0, PLATZ],          # Teichgarten
	[4.5, 4.0, 34.5, 43.5, 0.0, PLATZ],            # Wintergarten
	[-24.5, 45.5, 24.5, 82.5, 0.0, PLATZ],         # Göttlicher Garten
	[-4.5, 82.5, 4.5, 98.0, 0.0, WEG],             # Gang zum Vorplatz
	[-60.5, 82.0, -24.5, 122.0, 0.0, PLATZ],       # Frostlabyrinth
	[-24.5, 97.5, 24.5, 118.5, 0.0, PLATZ],        # Vorplatz des Mondsdoms
	[-4.5, 118.5, 4.5, 131.0, 0.0, WEG],           # Weg durch das Eistor
	[35.5, 39.5, 58.5, 100.5, 5.0, PLATZ],         # Obere Terrasse
	[35.5, 100.5, 44.5, 112.5, 5.0, PLATZ],        # Landung der Domstiege
	[33.5, 111.5, 72.5, 150.5, 5.0, PLATZ],        # Sternengarten
	[8.0, -22.5, 34.0, 3.5, 2.5, PLATZ],           # Nordgarten
	[-86.0, 12.5, -58.0, 39.5, 3.0, PLATZ],        # Eishang
	[-74.0, 122.5, -24.5, 144.0, 4.0, PLATZ],      # Eiskamm
	[72.5, 129.0, 96.0, 150.5, 5.0, PLATZ],        # Ostterrasse
	[82.0, 132.0, 96.0, 146.0, 10.0, PLATZ],       # Sternwarte
]

# Rampen unter den Treppen: [x0, z0, x1, z1, Höhe bei x0, Höhe bei x1]
const RAMPS: = [
	[24.5, 58.0, 35.5, 70.0, 0.0, 5.0],
	[24.5, 103.5, 35.5, 112.0, 0.0, 5.0],
	[-35.5, 56.0, -24.5, 72.0, -5.0, 0.0],
	[-64.0, 23.5, -55.5, 28.5, 3.0, 0.0],         # Eishang hinab zum Teichgarten
	[77.0, 134.5, 82.0, 139.5, 5.0, 10.0],         # Treppe zur Sternwarte
]

# Rampen mit Gefälle in z-Richtung: [x0, z0, x1, z1, Höhe bei z0, Höhe bei z1]
const RAMPS_Z: = [
	[-45.5, 115.5, -40.5, 122.0, 0.0, 4.0],        # Eiskamm-Treppe
	[13.0, 4.0, 19.0, 10.0, 2.5, 0.0],              # Nordgarten-Treppe
]

# Runde Plätze: [x, z, Radius, Höhe]
const KREISE: = [[0.0, 150.0, 26.5, 0.0]]

# Flächen, die der Fels freihält: [x0, z0, x1, z1]
# [x0, z0, x1, z1, wie tief der Fels hier sinkt]
const TIEFE: = [
	[-73.6, 48.6, -35.9, 79.6, 7.5],      # Gruft unter dem Garten
	[34.6, 18.6, 45.6, 30.6, 2.8],        # Geheimkammer Wiege
	[-71.6, 88.6, -60.9, 102.6, 2.8],     # Geheimkammer der eingefrorenen Wache
	[72.6, 116.6, 82.6, 128.6, 2.8],      # Sternkammer
	[-19.6, -36.5, 19.6, -8.6, 7.0],      # Gang nach Norden (Mondpforte)
	[-19.6, 176.6, 19.6, 204.6, 7.0],     # Gang aus der Arena
	[34.6, 150.6, 73.6, 176.6, 7.0],      # Gang aus dem Sternengarten
]

# Höhen und Tiefen abseits der Wege: Täler ringsum, Felsrücken und Kuppen
const HOEHEN: = [
	[-72, -12, -8], [-46, -13, -9], [-74, 16, -7], [40, -12, -8], [72, -10, -9], [-80, 62, -8], [84, 62, -7], [82, 100, -6], [-80, 128, -7], [80, 160, -8],
	[-60, 162, -7], [-22, 140, -6], [-20, 190, -9], [24, 194, -9], [70, 194, -8], [-50, 186, -10], [-82, 165, -9], [84, 185, -9],
	[-13, 1, 3.0], [13, 1, 3.5], [-30, -6, 2.5], [22, -7, 3.0], [52, -4, 2.0],
	[-98, -18, 4.0], [-62, -24, 4.5], [48, -24, 4.0], [96, -12, -8.0], [104, 20, 5.0], [108, 66, 4.0],
	[-98, 62, 4.5], [-96, 100, 4.0], [-98, 150, 4.5], [-76, 168, 5.5], [36, 170, -6.0], [64, 196, -8.0],
	[90, 128, 5.0], [104, 176, -8.0], [-58, 160, 5.0], [-60, 196, -9.0], [18, -26, 4.0], [-40, 170, 5.0],
	[-70, 20, 4.0], [-68, 88, 3.0], [-74, 112, 3.5], [-48, 130, 5.0], [-34, 142, 3.5], [-56, 146, 6.0],
	[-12, 90, 3.0], [12, 90, 3.5], [22, 74, 3.0], [30, 52, 2.5], [30, 84, 3.0],
	[52, 108, 2.5], [64, 104, 5.0], [70, 104, 6.0], [66, 58, 6.5], [68, 78, 7.0], [64, 46, 6.0], [62, 90, 7.5],
	[28, 132, 4.0], [30, 148, 3.0], [42, 160, 3.5], [64, 166, 4.5], [42, 184, 5.0], [64, 186, 6.0],
	[-34, 78, 4.0], [-66, 132, 5.0], [46, 30, 3.5], [56, 32, 5.5], [74, 32, 6.5],
	# Höhere Rücken und Kuppen rings um die Gärten, damit der Fels nicht flach ausläuft
	[-94, 4, 9.0], [-92, 34, 8.0], [-94, 52, 10.0], [-92, 82, 9.0], [-94, 108, 10.0], [-92, 128, 9.0], [-90, 154, 11.0],
	[-80, 174, 10.0], [-64, 178, 11.0], [-44, 190, 13.0], [-10, 214, 11.0], [32, 212, 13.0], [58, 190, 10.0],
	[88, 172, 9.0], [102, 150, 9.0], [104, 120, 8.0], [106, 92, 10.0], [104, 58, 9.0], [102, 24, 10.0], [98, -6, 9.0],
	[78, -24, 9.0], [48, -30, 8.0], [0, -48, 9.0], [-36, -30, 9.0], [-64, -26, 8.0], [-92, -18, 8.0],
	[-76, 44, 6.0], [-78, 96, 6.5], [-84, 140, 7.0], [-58, 168, 7.5], [-28, 204, 8.0], [10, 198, 7.0], [40, 194, 8.0],
	[86, 156, 7.0], [88, 108, 7.0], [88, 68, 7.5], [88, 34, 7.0], [66, -20, 6.5], [14, -26, 6.0], [-30, -22, 6.5], [-72, -8, 6.0],
]

static var _d: = PackedFloat32Array()        # Höhenfeld
static var _art: = PackedByteArray()         # Belegung
static var _weit: = PackedFloat32Array()     # Abstand zur nächsten Belegung
static var _h: = PackedFloat32Array()        # höchste Felsoberfläche
static var _wer: = PackedInt32Array()        # Dreieck darin
static var _ecken: = PackedVector3Array()
static var _uv: = PackedVector2Array()
static var _idx: = PackedInt32Array()
static var _tief: = PackedFloat32Array()     # wie tief der Fels in TIEF-Zonen sinkt
static var _kante: = PackedFloat32Array()    # tiefster Belag in der Nähe


static func build(w: World):
	# Eismondnacht: tiefblaue Kuppel, silbernes Mondlicht, warmer Feuerschein an den Wegen
	w.environment({"top": Color(0.012, 0.026, 0.085), "hor": Color(0.14, 0.24, 0.47), "bottom": Color(0.05, 0.07, 0.12), "amb": Color(0.34, 0.44, 0.72), "amb_e": 1.05,
		"sun": Color(0.66, 0.78, 1.0), "sun_e": 1.15, "sun_rot": Vector3(-0.55, 3.0, 0), "fog": Color(0.11, 0.16, 0.29), "fog_d": 0.0095, "fog_sky": 0.3, "vol_d": 0.012,
		"exposure": 1.1, "sat": 0.78})
	w.kill_y = -22
	w.step_sound = "footstep_snow"
	w.shadow_reach = 1.4
	w.auto_occluders = false
	w.nav_slope = 36.0
	w.nav_climb = 0.25
	w.env.fog_height = -5.0
	w.env.fog_height_density = 0.08
	w.moon(Vector3(-60, 130, 420), 34.0, Color(0.85, 0.92, 1.1))
	var t0: = Time.get_ticks_msec()
	_belegen()
	_abstand()
	_hoehenfeld()
	var t1: = Time.get_ticks_msec()
	_gelaende(w)
	var t2: = Time.get_ticks_msec()
	_pflaster(w)
	_relief(w)
	_waende(w)
	_orte(w)
	_saum(w)
	_gras(w)
	_ferne(w)
	if OS.has_feature("editor"):
		print("Mond: Plan %d ms, Fels %d ms, Rest %d ms" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
	w.make_weather("snow")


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
	if _art[c] == WEG or _art[c] == PLATZ or _art[c] == ZONE or _h[c] < -90.0:
		return feld(x, z) + 0.05
	return _h[c]

static func ort(x: float, z: float, hoch: = 0.0) -> Vector3:
	return Vector3(x, boden(x, z) + hoch, z)


static func _hoehenfeld():
	_d.resize(NX * NZ)
	_d.fill(0.0)
	var fest: = PackedByteArray()
	fest.resize(NX * NZ)
	fest.fill(0)
	# Feste Flächen: exakt ihre Höhe, damit benachbarte Ebenen sich nicht mischen
	for f in FLACH:
		for j in range(maxi(0, ceili(f[1] - Z0)), mini(NZ - 1, floori(f[3] - Z0)) + 1):
			for i in range(maxi(0, ceili(f[0] - X0)), mini(NX - 1, floori(f[2] - X0)) + 1):
				_d[j * NX + i] = f[4]
				fest[j * NX + i] = 1
	for r in RAMPS:
		for j in range(maxi(0, ceili(r[1] - Z0)), mini(NZ - 1, floori(r[3] - Z0)) + 1):
			for i in range(maxi(0, ceili(r[0] - X0)), mini(NX - 1, floori(r[2] - X0)) + 1):
				var x: = X0 + i
				_d[j * NX + i] = lerpf(r[4], r[5], (x - float(r[0])) / (float(r[2]) - float(r[0]))) - 0.35
				fest[j * NX + i] = 1
	for r in RAMPS_Z:
		for j in range(maxi(0, ceili(r[1] - Z0)), mini(NZ - 1, floori(r[3] - Z0)) + 1):
			for i in range(maxi(0, ceili(r[0] - X0)), mini(NX - 1, floori(r[2] - X0)) + 1):
				var z: = Z0 + j
				_d[j * NX + i] = lerpf(r[4], r[5], (z - float(r[1])) / (float(r[3]) - float(r[1]))) - 0.35
				fest[j * NX + i] = 1
	for k in KREISE:
		for j in range(maxi(0, ceili(k[1] - k[2] - Z0)), mini(NZ - 1, floori(k[1] + k[2] - Z0)) + 1):
			for i in range(maxi(0, ceili(k[0] - k[2] - X0)), mini(NX - 1, floori(k[0] + k[2] - X0)) + 1):
				if Vector2(X0 + i - k[0], Z0 + j - k[1]).length() <= float(k[2]) + 0.45:
					_d[j * NX + i] = k[3]
					fest[j * NX + i] = 1
	# Dazwischen weich zwischen allen Stützpunkten, grob gerechnet
	var stuetz: Array[Vector3] = []
	for k in HOEHEN:
		stuetz.append(Vector3(k[0], k[2], k[1]))
	for f in FLACH:
		for c in [[f[0], f[1]], [f[0], f[3]], [f[2], f[1]], [f[2], f[3]], [(float(f[0]) + float(f[2])) / 2.0, (float(f[1]) + float(f[3])) / 2.0]]:
			stuetz.append(Vector3(c[0], f[4], c[1]))
		var breit: float = float(f[2]) - float(f[0])
		var tief: float = float(f[3]) - float(f[1])
		for t in range(10, int(breit), 10):
			stuetz.append(Vector3(float(f[0]) + t, f[4], f[1]))
			stuetz.append(Vector3(float(f[0]) + t, f[4], f[3]))
		for t in range(10, int(tief), 10):
			stuetz.append(Vector3(f[0], f[4], float(f[1]) + t))
			stuetz.append(Vector3(f[2], f[4], float(f[1]) + t))
	for r in RAMPS:
		stuetz.append(Vector3(r[0], float(r[4]) - 0.35, r[1]))
		stuetz.append(Vector3(r[2], float(r[5]) - 0.35, r[3]))
	for r in RAMPS_Z:
		stuetz.append(Vector3(r[0], float(r[4]) - 0.35, r[1]))
		stuetz.append(Vector3(r[2], float(r[5]) - 0.35, r[3]))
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
			var c: = j * NX + i
			if fest[c] == 1:
				continue
			var fx: = float(i % G) / G
			var q: = (j / G) * bx + i / G
			_d[c] = lerpf(lerpf(grob[q], grob[q + 1], fx), lerpf(grob[q + bx], grob[q + bx + 1], fx), fz)
	# In der Nähe der Beläge sanft an deren Höhe anschmiegen, damit der Fels dort nicht hochsteigt
	var nahc: = PackedInt32Array()
	for c in NX * NZ:
		if fest[c] == 0 and _weit[c] <= 16.0:
			nahc.append(c)
	var b: = _d.duplicate()
	for runde in 40:
		for c in nahc:
			var ci: = c % NX
			if ci == 0 or ci == NX - 1:
				continue
			b[c] = (_d[c - 1] + _d[c + 1] + _d[c - NX] + _d[c + NX]) * 0.25
		var t: = _d
		_d = b
		b = t
	# Neben Belägen nie höher als der tiefste angrenzende Belag: so kann der Fels nicht in höhere Ebenen ragen
	var festh: = _d.duplicate()
	for j in range(2, NZ - 2):
		for i in range(2, NX - 2):
			var c: = j * NX + i
			if fest[c] == 1:
				continue
			var tiefst: = 1e9
			for dj in range(-2, 3):
				for di in range(-2, 3):
					var n: = c + dj * NX + di
					if fest[n] == 1 and festh[n] < tiefst:
						tiefst = festh[n]
			if tiefst < 1e8 and _d[c] > tiefst:
				_d[c] = tiefst
	# Tiefster Belag im Umkreis von drei Zellen: hält den Fels an Kanten unter beiden Ebenen
	_kante.resize(NX * NZ)
	for c in NX * NZ:
		_kante[c] = 1e9
	for j in range(3, NZ - 3):
		for i in range(3, NX - 3):
			var c: = j * NX + i
			if fest[c] == 1 and festh[c] < _kante[c]:
				_kante[c] = festh[c]
	for runde in 3:
		var k2: = _kante.duplicate()
		for j in range(3, NZ - 3):
			for i in range(3, NX - 3):
				var c: = j * NX + i
				var t: = _kante[c]
				for n in [c - 1, c + 1, c - NX, c + NX, c - NX - 1, c - NX + 1, c + NX - 1, c + NX + 1]:
					if _kante[n] < t:
						t = _kante[n]
				k2[c] = t
		_kante = k2

static func _kreis(p: Vector3, r: float, wert: int):
	for j in range(maxi(0, ceili(p.z - r - Z0)), mini(NZ - 1, floori(p.z + r - Z0)) + 1):
		for i in range(maxi(0, ceili(p.x - r - X0)), mini(NX - 1, floori(p.x + r - X0)) + 1):
			if Vector2(X0 + i - p.x, Z0 + j - p.z).length() <= r:
				_art[j * NX + i] = wert

static func _rechteck(x0: float, z0: float, x1: float, z1: float, wert: int):
	for j in range(maxi(0, ceili(z0 - Z0)), mini(NZ - 1, floori(z1 - Z0)) + 1):
		for i in range(maxi(0, ceili(x0 - X0)), mini(NX - 1, floori(x1 - X0)) + 1):
			_art[j * NX + i] = wert

static func _belegen():
	_art.resize(NX * NZ)
	_art.fill(FREI)
	for f in FLACH:
		_rechteck(f[0], f[1], f[2], f[3], f[5])
	for r in RAMPS:
		_rechteck(r[0], r[1], r[2], r[3], ZONE)
	for r in RAMPS_Z:
		_rechteck(r[0], r[1], r[2], r[3], ZONE)
	for k in KREISE:
		_kreis(Vector3(k[0], 0, k[1]), k[2], PLATZ)
	_tief.resize(NX * NZ)
	_tief.fill(0.0)
	for z in TIEFE:
		_rechteck(z[0], z[1], z[2], z[3], TIEF)
		for j in range(maxi(0, ceili(z[1] - Z0)), mini(NZ - 1, floori(z[3] - Z0)) + 1):
			for i in range(maxi(0, ceili(z[0] - X0)), mini(NX - 1, floori(z[2] - X0)) + 1):
				_tief[j * NX + i] = z[4]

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

# Schneeweiße Graskuppen, kaltes Blaugrau im Stein
static func stoff(basis: Material) -> ShaderMaterial:
	var m: ShaderMaterial = basis.duplicate()
	m.set_shader_parameter("gelaende", 1.0)
	m.set_shader_parameter("gras_ton", Vector3(0.8, 0.86, 0.99))
	m.set_shader_parameter("stein_ton", Vector3(0.42, 0.48, 0.63))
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
	var gj: = 0
	var mz: = Z0 + 8.0
	while mz < Z0 + NZ - 8.0:
		var mx: = X0 + 8.0 + (RASTER * 0.5 if gj % 2 == 1 else 0.0)
		while mx < X0 + NX - 8.0:
			var m: = Vector2(mx, mz) + Vector2(r.randf_range(-4, 4), r.randf_range(-4, 4))
			var yaw: = r.randf_range(0, TAU)
			var s: = Vector3(r.randf_range(7.0, 9.0), r.randf_range(5.4, 7.8), r.randf_range(8.0, 10.0))
			_fels(halter, sb, st, v0, uv0, idx0, zu, m, yaw, s)
			mx += RASTER
		mz += RASTER
		gj += 1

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
			rel *= lerpf(0.35, 1.15, smoothstep(5.0, 17.0, d))
		elif l.y > 0.6:
			rel *= 0.35
		if l.y > 0.6:
			rel += (sin(p.x * 0.31) * cos(p.z * 0.27) * 0.7 + sin(p.x * 0.9 + p.z * 0.6) * 0.28 + sin(p.x * 0.57 - p.z * 0.43) * 0.35) * smoothstep(1.5, 5.0, d)
		if _art[c] == TIEF:
			rel = minf(rel, -maxf(2.0, _tief[c]))
		elif d < 4.0:
			# Rund um Belag, Treppen und Mauern bleibt der Fels flach unter dem Boden
			rel = minf(rel, -0.14)
		else:
			rel = minf(rel, -0.14 + (d - 4.0) * 0.8)
		p.y = feld(p.x, p.z) + rel
		if _art[c] != TIEF and p.y > _kante[c] - 0.2:
			p.y = _kante[c] - 0.2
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

# Belagflächen: [x0, z0, x1, z1, Belag]
const PLATTEN: = [
	[-7.0, -8.0, 7.0, 8.0, "cobble_snow"],         # Mondpforte
	[-4.5, 8.0, 4.5, 45.5, "cobble_snow"],         # Zugbrückenweg
	[-57.0, 8.0, -4.5, 43.5, "snow"],              # Teichgarten
	[4.5, 4.0, 34.5, 43.5, "cobble_snow"],         # Wintergarten
	[-18.0, 43.5, -13.0, 45.5, "cobble_snow"],     # Tor vom Teichgarten zum Garten
	[13.0, 43.5, 18.0, 45.5, "cobble_snow"],       # Tor vom Wintergarten zum Garten
	[-24.5, 45.5, 24.5, 82.5, "snow"],             # Göttlicher Garten
	[-4.5, 82.5, 4.5, 98.0, "cobble_snow"],        # Gang zum Vorplatz
	[-60.5, 82.0, -24.5, 115.5, "snow"],           # Frostlabyrinth
	[-60.5, 115.5, -45.5, 122.0, "snow"],          # Frostlabyrinth neben der Eiskamm-Treppe
	[-40.5, 115.5, -24.5, 122.0, "snow"],          # Frostlabyrinth neben der Eiskamm-Treppe
	[-24.5, 97.5, 24.5, 118.5, "cobble_snow"],     # Vorplatz des Mondsdoms
	[-4.5, 118.5, 4.5, 123.5, "cobble_snow"],      # Weg durch das Eistor
	[35.5, 39.5, 58.5, 100.5, "cobble_snow"],      # Obere Terrasse
	[35.5, 100.5, 44.5, 111.5, "cobble_snow"],     # Landung der Domstiege
	[33.5, 111.5, 72.5, 150.5, "cobble_snow"],     # Sternengarten
	[8.0, -22.5, 34.0, 3.0, "snow"],               # Nordgarten
	[-86.0, 12.5, -58.0, 39.5, "snow"],            # Eishang
	[-74.0, 122.5, -24.5, 143.5, "snow"],          # Eiskamm
	[72.5, 129.0, 96.0, 134.5, "snow"],            # Ostterrasse Süd
	[72.5, 139.5, 96.0, 150.5, "snow"],            # Ostterrasse Nord
	[72.5, 134.5, 77.0, 139.5, "snow"],            # Ostterrasse West
	[82.0, 134.5, 96.0, 139.5, "snow"],            # Ostterrasse Ost
	[82.0, 132.0, 96.0, 146.0, "cobble_snow"],     # Sternwarte
]

# Wege über dem Schnee: [x0, z0, x1, z1, Belag, Höhe über dem Feld]
const WEGE_AUF: = [
	[-3.2, 46.0, 3.2, 82.0, "cobble_snow", 0.085],       # Mittelweg im Garten
	[-24.0, 61.5, -3.2, 66.5, "cobble_snow", 0.085],     # Querweg zur Grufttreppe
	[3.2, 61.5, 24.0, 66.5, "cobble_snow", 0.085],       # Querweg zur Domstiege
	[-28.0, 104.0, -24.5, 110.0, "cobble_snow", 0.085],  # Schwelle ins Labyrinth
]

static func _pflaster(w: World):
	# Ebene Platte der Domstiegen-Landung: schließt die Senke vor dem Gitter und stuft Stufe und Gitter gleich hoch.
	w.floor_(35.5, 100.5, 44.5, 112.5, 5.0, "cobble_snow", 2.2)
	for p in PLATTEN:
		_flaeche(w, p[0], p[1], p[2], p[3], p[4], 0.04)
	for p in WEGE_AUF:
		_flaeche(w, p[0], p[1], p[2], p[3], p[4], p[5])

# Belag über dem Höhenfeld, Raster auf ganze Meter, Rand leicht nach unten gezogen
static func _flaeche(w: World, x0: float, z0: float, x1: float, z1: float, mat: String, hoeher: float):
	var xs: = PackedFloat32Array([x0])
	var xi: = ceilf(x0 + 0.05)
	while xi < x1 - 0.05:
		xs.append(xi)
		xi += 1.0
	xs.append(x1)
	var zs: = PackedFloat32Array([z0])
	var zi: = ceilf(z0 + 0.05)
	while zi < z1 - 0.05:
		zs.append(zi)
		zi += 1.0
	zs.append(z1)
	var nx: = xs.size()
	var nz: = zs.size()
	var v: = PackedVector3Array()
	var nrm: = PackedVector3Array()
	var idx: = PackedInt32Array()
	for j in nz:
		var z: = zs[j]
		for i in nx:
			var x: = xs[i]
			var y: = feld(x, z) + hoeher
			var rand: = ((i == 0 and art(x - 0.8, z) == FREI) or (i == nx - 1 and art(x + 0.8, z) == FREI)
				or (j == 0 and art(x, z - 0.8) == FREI) or (j == nz - 1 and art(x, z + 0.8) == FREI))
			if rand:
				y -= 0.6
			v.append(Vector3(x, y, z))
			var gx: = feld(x + 0.5, z) - feld(x - 0.5, z)
			var gz: = feld(x, z + 0.5) - feld(x, z - 0.5)
			nrm.append(Vector3(-gx, 1.0, -gz).normalized())
	for j in nz - 1:
		for i in nx - 1:
			var a: = j * nx + i
			var b: = a + 1
			var c: = a + nx
			var d: = c + 1
			idx.append_array([a, c, b, b, c, d])
	_platte(w, v, nrm, idx, mat)

static func _platte(w: World, v: PackedVector3Array, nrm: PackedVector3Array, idx: PackedInt32Array, mat: String):
	var arr: = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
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


# ---------------------------------------------------------------- Gewachsene Kuppen und Terrassen

# Kleiner Felshügel mit gestuften Schultern, Schneekuppe und Randbrocken.
# Gibt den Gärten Höhenprofil, ohne Wege, Tore oder Spielorte zu versperren.
static func _huegel(w: World, rng: RandomNumberGenerator, x: float, z: float, r: float, h: float, y0: float = 0.0):
	var yaw: float = rng.randf_range(0.0, TAU)
	# Hauptkuppe und zwei versetzte Schultern: mehrere Höhenlagen statt einer Platte
	for i in 3:
		var k: float = 1.0 if i == 0 else rng.randf_range(0.42, 0.7)
		var a: float = yaw + i * TAU / 3.0 + rng.randf_range(-0.35, 0.35)
		var off: float = 0.0 if i == 0 else r * rng.randf_range(0.22, 0.45)
		var bx: float = r * 1.12 * k
		var bz: float = r * 1.02 * k
		w.box(Vector3(x + sin(a) * off, y0 + h * k * 0.5, z + cos(a) * off), Vector3(bx, h * k, bz), "rock_snow", Vector3(0, a, rng.randf_range(-0.025, 0.025)), true, true)
	# Schneekuppe auf der höchsten Stelle
	w.disc_floor(Vector3(x, y0 + h + 0.05, z), r * 0.42, "snow", 0.24)
	# Randbrocken aus dem Fels, die die Kanten verdecken
	for i in 9:
		var a: float = i * TAU / 9.0 + rng.randf_range(-0.3, 0.3)
		var q: float = r * rng.randf_range(0.76, 0.98)
		var s: float = r * rng.randf_range(0.24, 0.44)
		w.prop("rock%d" % (i % 4), Vector3(x + sin(a) * q, y0 + rng.randf_range(-0.1, 0.2) * s, z + cos(a) * q), rng.randf_range(0, TAU), Vector3(s * 1.2, s * rng.randf_range(0.75, 1.2), s), false, {"stone": "rock_snow"})
	# Leben auf der Kuppe: Eiszapfen, Gras und eine kleine Tanne
	for i in 3:
		var pa: float = rng.randf_range(0, TAU)
		var pd: float = r * rng.randf_range(0.05, 0.3)
		var pp: Vector3 = Vector3(x + sin(pa) * pd, y0 + h + 0.08, z + cos(pa) * pd)
		if i == 0 and r >= 2.0:
			w.nature("Pine_%d" % [1, 3, 5][rng.randi() % 3], pp, rng.randf_range(0.62, 0.86), -100.0, 0.0)
		elif i == 1:
			w.prop("icespike", pp, rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(0.4, 0.75))
		else:
			w.plant("v_mond_gras%d" % (1 + rng.randi() % 2), pp, rng.randf_range(0.8, 1.25), rng.randf_range(0, TAU))


static func _relief(w: World):
	var rng: = RandomNumberGenerator.new()
	rng.seed = 31415
	# [x, z, Radius, Höhe, Grundhöhe] – alle Stellen bleiben zu Wegen, Toren und Spielorten frei
	var kuppen: = [
		# Teichgarten und Wintergarten (Höhe 0)
		[-46.5, 38.5, 2.6, 1.6, 0.0], [-13.0, 17.5, 2.4, 1.4, 0.0],
		[8.6, 25.0, 1.8, 1.2, 0.0], [7.6, 41.0, 1.6, 1.0, 0.0],
		# Göttlicher Garten (Höhe 0)
		[-23.4, 46.6, 1.2, 1.2, 0.0], [23.4, 46.6, 1.2, 1.1, 0.0], [-23.4, 81.4, 1.2, 1.1, 0.0],
		[21.5, 70.5, 2.0, 1.5, 0.0], [-21.5, 57.5, 1.8, 1.3, 0.0],
		# Frostlabyrinth (Höhe 0)
		[-57.5, 105.5, 1.9, 1.3, 0.0], [-29.5, 92.8, 1.6, 1.2, 0.0], [-57.8, 119.6, 1.4, 1.0, 0.0],
		# Nordgarten (Höhe 2,5)
		[12.2, -12.5, 1.8, 1.2, 2.5],
		# Eishang (Höhe 3)
		[-80.0, 18.0, 1.8, 1.3, 3.0], [-69.5, 33.0, 1.5, 1.1, 3.0],
		# Eiskamm (Höhe 4)
		[-63.5, 139.0, 2.6, 1.7, 4.0], [-48.5, 127.5, 2.4, 1.5, 4.0], [-40.5, 137.5, 2.5, 1.4, 4.0],
		# Ostterrasse (Höhe 5)
		[74.8, 146.0, 1.4, 1.1, 5.0],
		# Sternengarten (Höhe 5)
		[37.8, 137.0, 2.8, 1.9, 5.0], [64.5, 121.0, 2.6, 1.7, 5.0], [45.0, 146.0, 2.4, 1.5, 5.0], [68.0, 137.5, 2.2, 1.4, 5.0],
	]
	for k in kuppen:
		_huegel(w, rng, k[0], k[1], k[2], k[3], k[4])


# ---------------------------------------------------------------- Mauern und Türen

# Alle festen Mauern: gleiche Tore und Lücken wie im alten Garten, damit Kammern und Rätsel passen
static func _waende(w: World):
	# ---- Mondpforte
	# Die Nordmauer wird vom Gang der Verbindung durchbrochen; darum zwei Stücke neben dem Bogen
	w.side(true, -8.0, -7.0, 7.0, [[-4.4, 4.4]], 6.5, "brick_blue", -0.3, 0.9)
	w.wall(Vector2(-7, -8), Vector2(-7, 8), -0.3, 3.2, "brick_blue")
	w.wall(Vector2(7, -8), Vector2(7, 8), -0.3, 3.2, "brick_blue")
	w.side(true, 8.1, -7.3, 7.3, [[-4.4, 4.4]], 1.6, "brick_blue", 0, 0.5)
	# ---- Zugbrückenweg
	w.balustrade(Vector3(-4.5, 0, 8.2), Vector3(-4.5, 0, 45.8))
	w.balustrade(Vector3(4.5, 0, 8.2), Vector3(4.5, 0, 45.8))
	# ---- Teichgarten
	w.side(true, 8.0, -57.0, -8.0, [], 4.4, "brick_blue", -0.4)
	w.side(true, 43.0, -57.0, -8.0, [[-18.0, -13.0]], 4.4, "brick_blue", -0.4)
	w.side(false, -57.0, 8.0, 43.0, [[23.6, 28.4]], 5.4, "brick_blue", -0.4)
	w.side(false, -8.0, 8.0, 43.0, [], 4.4, "brick_blue", -0.4)
	# ---- Eishang ueber dem Teichgarten
	w.side(false, -86.0, 12.5, 39.5, [], 3.6, "brick_blue", 2.6)
	w.side(true, 12.5, -86.0, -58.0, [], 3.6, "brick_blue", 2.6)
	w.side(true, 39.5, -86.0, -58.0, [], 3.6, "brick_blue", 2.6)
	# ---- Wintergarten der Königin
	w.side(true, 4.0, 8.0, 34.0, [[13.2, 18.8]], 4.9, "brick_blue", -0.4)
	w.side(true, 43.0, 8.0, 34.0, [[13.0, 18.0]], 4.9, "brick_blue", -0.4)
	w.side(false, 8.0, 4.0, 43.0, [], 4.9, "brick_blue", -0.4)
	w.side(false, 34.0, 4.0, 43.0, [[23.0, 27.0]], 4.9, "brick_blue", -0.4)
	# ---- Nordgarten
	w.side(false, 8.0, -22.5, 4.0, [], 3.4, "brick_blue", 2.3)
	w.side(true, -22.5, 8.0, 34.0, [], 3.4, "brick_blue", 2.3)
	w.side(false, 34.0, -22.5, 4.0, [], 3.4, "brick_blue", 2.3)
	# ---- Göttlicher Garten: Südmauer mit den Toren zu Teich- und Wintergarten
	w.side(true, 46.0, -24.5, -4.5, [[-18.0, -13.0]], 3.6, "brick_blue", -0.4)
	w.side(true, 46.0, 4.5, 24.5, [[13.0, 18.0]], 3.6, "brick_blue", -0.4)
	# Westwand mit der Treppe hinab in die Gruft, Ostwand mit der Treppe hinauf zur Terrasse
	w.side(false, -24.5, 46.0, 82.0, [[61.5, 66.5]], 4.4, "brick_blue", -0.4)
	w.side(false, 24.5, 46.0, 82.0, [[61.5, 66.5]], 4.4, "brick_blue", -0.4)
	# Nordwand mit dem Gittertor zum Vorplatz
	w.side(true, 82.0, -24.5, -2.2, [], 5.4, "brick_blue", -0.4)
	w.side(true, 82.0, 2.2, 24.5, [], 5.4, "brick_blue", -0.4)
	# ---- Gang zum Vorplatz
	w.side(false, -4.5, 82.0, 98.0, [], 3.9, "brick_blue", -0.4)
	w.side(false, 4.5, 82.0, 98.0, [], 3.9, "brick_blue", -0.4)
	# ---- Frostlabyrinth
	w.side(true, 82.0, -60.5, -24.5, [], 4.9, "brick_blue", -0.4)
	w.side(true, 122.0, -60.5, -24.5, [[-45.5, -40.5]], 5.9, "brick_blue", -0.4)
	w.side(true, 122.0, -74.0, -60.5, [], 6.6, "brick_blue", -0.4)
	w.side(false, -60.5, 82.0, 122.0, [[93.0, 97.0]], 4.9, "brick_blue", -0.4)
	w.side(false, -24.5, 82.0, 98.0, [], 4.9, "brick_blue", -0.4)
	w.side(false, -24.5, 98.0, 104.0, [], 4.9, "brick_blue", -0.4)
	w.side(false, -24.5, 110.0, 118.0, [], 4.9, "brick_blue", -0.4)
	w.side(false, -24.5, 118.0, 122.0, [], 4.9, "brick_blue", -0.4)
	# ---- Eiskamm ueber dem Labyrinth
	w.side(false, -74.0, 122.0, 143.5, [], 2.6, "brick_blue", 3.6)
	w.side(true, 143.5, -74.0, -24.5, [], 2.6, "brick_blue", 3.6)
	w.side(false, -24.5, 122.0, 143.5, [], 2.6, "brick_blue", 3.6)
	# ---- Vorplatz des Mondsdoms
	w.side(true, 98.0, -24.5, -4.5, [], 4.4, "brick_blue", -0.4)
	w.side(true, 98.0, 4.5, 24.5, [], 4.4, "brick_blue", -0.4)
	w.side(false, 24.5, 98.0, 105.5, [], 4.4, "brick_blue", -0.4)
	w.side(false, 24.5, 110.5, 118.0, [], 4.4, "brick_blue", -0.4)
	w.side(true, 118.0, -24.5, -3.5, [], 8.4, "brick_blue", -0.4)
	w.side(true, 118.0, 3.5, 24.5, [], 8.4, "brick_blue", -0.4)
	# ---- Obere Terrasse (Höhe 5)
	w.balustrade(Vector3(36, 5, 40), Vector3(36, 5, 61.5))
	w.balustrade(Vector3(36, 5, 66.5), Vector3(36, 5, 100))
	w.balustrade(Vector3(58, 5, 40), Vector3(58, 5, 100))
	w.balustrade(Vector3(36, 5, 40), Vector3(58, 5, 40))
	w.balustrade(Vector3(44.5, 5, 100.5), Vector3(58, 5, 100.5))
	w.wall(Vector2(36, 76), Vector2(50, 76), 5, 3.0, "brick_blue")
	w.wall(Vector2(44, 88), Vector2(58, 88), 5, 3.0, "brick_blue")
	# ---- Landung der Domstiege: geschlossen bis auf das Gittertor mo_stiege
	w.wall(Vector2(35.5, 100.5), Vector2(44.5, 100.5), 5.0, 3.2, "brick_blue")
	w.wall(Vector2(35.5, 100.5), Vector2(35.5, 105.5), 5.0, 3.2, "brick_blue")
	w.wall(Vector2(35.5, 110.5), Vector2(35.5, 112.5), 5.0, 3.2, "brick_blue")
	w.wall(Vector2(44, 100), Vector2(44, 112), 5, 2.5, "brick_blue")
	w.side(true, 112.0, 36.0, 44.0, [[38.0, 42.0]], 2.5, "brick_blue", 5.0)
	# ---- Sternengarten (Höhe 5); Ostmauer und Nordmauer sind für Kammer und Gang geteilt
	w.side(true, 112.0, 33.5, 38.0, [], 4.0, "brick_blue", 5.0)
	w.side(true, 112.0, 42.0, 72.0, [], 4.0, "brick_blue", 5.0)
	w.side(false, 34.0, 112.0, 150.5, [], 4.0, "brick_blue", 5.0)
	w.side(false, 72.0, 112.0, 150.5, [[134.0, 140.0]], 4.0, "brick_blue", 5.0)
	w.side(true, 150.5, 33.5, 48.7, [], 4.0, "brick_blue", 5.0)
	w.side(true, 150.5, 57.6, 72.0, [], 4.0, "brick_blue", 5.0)
	w.side(true, 150.5, 72.0, 96.0, [], 4.0, "brick_blue", 5.0)
	# ---- Ostterrasse (Höhe 5)
	w.side(true, 129.0, 72.0, 96.0, [], 4.0, "brick_blue", 5.0)
	w.side(false, 96.0, 129.0, 150.5, [], 4.0, "brick_blue", 5.0)
	# ---- Sternwarte (Höhe 10): Stuetzmauer mit Treppendurchgang, oben Brüstung
	w.side(true, 132.0, 82.0, 96.0, [], 5.4, "brick_blue", 4.8, 1.2)
	w.side(true, 146.0, 82.0, 96.0, [], 5.4, "brick_blue", 4.8, 1.2)
	w.side(false, 96.0, 132.0, 146.0, [], 5.4, "brick_blue", 4.8, 1.2)
	w.side(false, 82.0, 132.0, 146.0, [[134.7, 139.3]], 5.4, "brick_blue", 4.8, 1.2)
	w.balustrade(Vector3(82.6, 10, 132.6), Vector3(95.4, 10, 132.6))
	w.balustrade(Vector3(82.6, 10, 145.4), Vector3(95.4, 10, 145.4))
	w.balustrade(Vector3(95.4, 10, 132.6), Vector3(95.4, 10, 145.4))
	w.balustrade(Vector3(82.6, 10, 132.6), Vector3(82.6, 10, 134.7))
	w.balustrade(Vector3(82.6, 10, 139.3), Vector3(82.6, 10, 145.4))


# ---------------------------------------------------------------- Orte und Szenen

static func _enemy(w: World, typ: String, pos: Vector3, yaw: = PI):
	w.enemy(typ, pos, yaw)


static func _orte(w: World):
	var blau: = Color(0.55, 0.75, 1.0)
	var warm: = Color(1.0, 0.62, 0.25)
	# ---- 1: Mondpforte
	w.spawn("m_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("m_pforte", Vector3(4, 0, 0), "Mondpforte")
	w.torch(Vector3(-6.4, 2.4, -7.2), warm, 0.8)
	w.torch(Vector3(6.4, 2.4, -7.2), warm, 0.8)
	w.hw("shrine_candles", Vector3(-5.6, 0, 6.6), 0.4, 1.0, 0.8)
	w.glow(Vector3(-5.6, 0.9, 6.6), warm, 0.8, 5.0)
	for i in 6:
		w.plant("v_schnee%d" % (1 + i % 3), Vector3(-6.2 + i * 2.5, 0.0, 7.2), w.rf(0.8, 1.3), w.rf(0, TAU))
	w.litter(-6.5, -7.5, 6.5, 7.5, 0.0, 18, "snow")

	# ---- 2: Zugbrückenweg mit eisigem Geländer
	for z in [14.0, 27.0, 40.0]:
		for x in [-4.9, 4.9]:
			w.lantern(Vector3(x, 0, z), warm, 2.4)
	for i in 9:
		var z: = 10.0 + i * 4.2
		var s: = -1.0 if i % 2 == 0 else 1.0
		w.hw("grave_A_destroyed" if i % 3 == 0 else "gravemarker_A", Vector3(s * w.rf(5.6, 6.6), 0, z), w.rf(-0.2, 0.2), w.rf(0.7, 0.95), 0.3)
		w.plant("v_schnee%d" % (1 + i % 3), Vector3(s * w.rf(5.8, 6.9), 0.0, z + 1.6), w.rf(0.7, 1.1), w.rf(0, TAU))
	w.prop("icespike", Vector3(-5.8, 0, 30.5), 0.4, Vector3.ONE * 1.3, true)
	w.prop("icespike", Vector3(5.7, 0, 22.0), 1.2, Vector3.ONE * 1.0, true)
	w.enemy("spear", Vector3(0, 0.1, 25))
	w.enemy("assassin", Vector3(2.5, 0.1, 38))
	w.enemy("archer", Vector3(-3, 0.1, 45))

	# ---- 3: Göttlicher Garten mit den drei Wächtern
	w.prop("fountain", Vector3(0, 0, 64), 0.0, Vector3.ONE * 1.2, true)
	w.prop("statue_angel", Vector3(0, 1.4, 64), PI, Vector3.ONE)
	for p in [Vector3(-20, 0, 50), Vector3(-19, 0, 77), Vector3(20, 0, 51), Vector3(19, 0, 78), Vector3(-11, 0, 56), Vector3(12, 0, 73), Vector3(-13, 0, 74), Vector3(14, 0, 54)]:
		w.nature("Pine_%d" % [1, 3, 5][int(abs(p.x + p.z)) % 3], p, w.rf(0.75, 1.0), -100.0, 0.5)
	for x in [-8.0, 8.0]:
		for z in [53.0, 58.0, 70.0, 75.0]:
			for i in 5:
				w.nature("Bush_Common", Vector3(x - 2.0 + i, 0, z), 0.9)
	w.scatter(["DeadTree_1", "Bush_Long_1", "Grass_Wispy_Tall"], -23, 48, -15, 60, 0, 12, 0.4, 0.8)
	# Bänke und Kerzen an den Rändern, damit die Wege lesbar bleiben
	for p in [[-21.0, 68.5, PI / 2], [21.0, 58.5, -PI / 2], [-16.5, 80.0, PI], [16.5, 47.5, 0.0]]:
		w.bench(Vector3(p[0], 0, p[1]), p[2], 1.0)
	for p in [Vector3(-19.5, 0, 52.5), Vector3(20.0, 0, 76.5), Vector3(-9.5, 0, 79.5)]:
		w.hw("shrine_candles", p, w.rf(-0.5, 0.5), 1.0, 0.8)
		w.glow(p + Vector3(0, 0.9, 0), warm, 0.8, 4.5)
	w.enemy("dog", Vector3(-15, 0.1, 69), PI)
	w.enemy("dog", Vector3(-12, 0.1, 72), PI)
	w.enemy("hollow", Vector3(5, 0.1, 57))
	w.enemy("assassin", Vector3(13, 0.1, 60))
	w.enemy("knight", Vector3(-3, 0.1, 74))
	w.item("m_glut1", Vector3(-20, 0, 79), "glut", 2, "Glutsteine x2")
	w.item("m_tropfen", Vector3(21, 0, 80), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")

	# ---- 4: Gruft unter dem Garten (Tiefe -5)
	w.stairs(Vector3(-24, 0, 64), Vector3(-36, -5, 64), 4.6)
	w.wall(Vector2(-36, 61.3), Vector2(-24, 61.3), -5, 9, "brick_blue")
	w.wall(Vector2(-36, 66.7), Vector2(-24, 66.7), -5, 9, "brick_blue")
	w.floor_(-58, 50, -36, 78, -5, "cobble", 1.5)
	w.wall(Vector2(-36, 50), Vector2(-36, 61.5), -5, 6, "brick_blue")
	w.wall(Vector2(-36, 66.5), Vector2(-36, 78), -5, 6, "brick_blue")
	w.wall(Vector2(-58, 50), Vector2(-36, 50), -5, 6, "brick_dark")
	w.wall(Vector2(-58, 78), Vector2(-36, 78), -5, 6, "brick_dark")
	w.wall(Vector2(-58, 50), Vector2(-58, 62), -5, 6, "brick_dark")
	w.wall(Vector2(-58, 66), Vector2(-58, 78), -5, 6, "brick_dark")
	w.box(Vector3(-47, 1.4, 64), Vector3(23, 0.6, 29), "brick_dark", Vector3.ZERO, false)
	for x in [-43.0, -51.0]:
		for z in [56.0, 72.0]:
			w.prop("pillar", Vector3(x, -5, z), 0.0, Vector3(1, 0.9, 1), true)
			w.torch(Vector3(x + 0.7, -2.8, z), Color(0.45, 0.65, 1.0), 0.6)
	w.prop("throne", Vector3(-47, -5, 76), PI, Vector3.ONE, true)
	for i in 8:
		w.prop("grave%d" % (i % 3), Vector3(-54 + (i % 2) * 14, -5, 53 + (i / 2) * 7.5), PI / 2, Vector3.ONE, true)
	w.enemy("cultist", Vector3(-48, -4.9, 70), PI)
	w.enemy("cultist", Vector3(-54, -4.9, 58), PI / 2)
	w.enemy("hollow", Vector3(-42, -4.9, 57), PI / 2)
	w.enemy("hollow", Vector3(-42, -4.9, 72), PI / 2)
	w.chest("m_spell", Vector3(-47, -5, 52), 0.0, "spell", "aschenlanze", "Zauberrolle: Aschenlanze")
	w.item("m_glut2", Vector3(-56, -5, 76), "glut", 2, "Glutsteine x2")
	# Geheime Kammer hinter der Scheinwand
	w.floor_(-72, 58, -58, 70, -5, "cobble", 1.5)
	w.wall(Vector2(-72, 58), Vector2(-58, 58), -5, 6, "brick_dark")
	w.wall(Vector2(-72, 70), Vector2(-58, 70), -5, 6, "brick_dark")
	w.wall(Vector2(-72, 58), Vector2(-72, 70), -5, 6, "brick_dark")
	w.illusory_wall("m_secret", Vector3(-58, -2, 64), Vector3(0.8, 6, 4.0), "brick_dark")
	_lost(w, "morwen", Vector3(-68, -5, 64), PI / 2, ["helm_horned", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe", "cape_dark"], "Spell_Simple_Idle", true, "black", {"cloth": "black"})
	w.dungeon("shelves", Vector3(-70, -5, 60), PI / 2, 0.6)
	w.dungeon("candle_triple", Vector3(-69, -5, 68), 0, 0.7)
	w.chest("m_secretring", Vector3(-70, -5, 67), PI / 2, "ring", "lebensring", "Herzstein (Talisman)")
	w.torch(Vector3(-65, -2.6, 58.7), Color(0.7, 0.4, 1.0))

	# ---- 5: Teichgarten (Südwesten, Höhe 0)
	w.disc_floor(Vector3(-34, 0.10, 25), 9.0, "ice", 0.3)
	for i in 30:
		var a = i * TAU / 30
		if i % 6 != 0:
			w.prop("rock%d" % (i % 4), Vector3(-34 + sin(a) * 9.6, -0.1, 25 + cos(a) * 9.6), w.rf(0, TAU), Vector3.ONE * w.rf(0.35, 0.7), false, {"stone": "rock_snow"})
	w.prop("statue_angel", Vector3(-34, 0, 25), PI, Vector3.ONE * 1.1, true)
	for i in 8:
		var a = i * TAU / 8 + 0.3
		w.lantern(Vector3(-34 + sin(a) * 12.0, 0, 25 + cos(a) * 12.0), blau, 1.4)
	for p in [Vector3(-52, 0, 12), Vector3(-52, 0, 38), Vector3(-44, 0, 36), Vector3(-12, 0, 12), Vector3(-20, 0, 37), Vector3(-44, 0, 12), Vector3(-22, 0, 11)]:
		w.nature("Pine_%d" % [1, 3, 5][int(abs(p.x + p.z)) % 3], p, w.rf(0.8, 1.15), -100.0, 0.5)
	for x in [-50.0, -18.0]:
		for z in [20.0, 30.0]:
			w.bench(Vector3(x, 0, z), PI / 2, 1.0)
	for i in 12:
		var a = i * TAU / 12 + 0.6
		w.plant("v_mond_eisblume%d" % (1 + i % 3), Vector3(-34 + sin(a) * w.rf(9.9, 11.0), 0.0, 25 + cos(a) * w.rf(9.9, 11.0)), w.rf(0.9, 1.4), w.rf(0, TAU))
	w.litter(-55, 9, -9, 42, 0, 130, "snow", [Rect2(-44, 15, 20, 20)])
	w.litter(-55, 9, -9, 42, 0, 60, "grass", [Rect2(-44, 15, 20, 20)])
	w.enemy("assassin", Vector3(-46, 0.1, 24), PI / 2)
	w.enemy("gargoyle", Vector3(-28, 0.1, 13), 0.0)
	w.enemy("dog", Vector3(-22, 0.1, 30), 0.0)
	w.item("m_glut3", Vector3(-53, 0, 26), "glut", 2, "Glutsteine x2")

	# ---- 6: Wintergarten der Königin (Südosten, Höhe 0)
	for z in [10.0, 18.0, 26.0, 34.0]:
		for x in [13.0, 29.0]:
			w.prop("pillar_broken" if int(z + x) % 5 == 0 else "pillar", Vector3(x, 0, z), 0.0, Vector3.ONE * 0.8, true)
		w.deco_box(Vector3(21, 5.8, z), Vector3(17, 0.2, 0.25), "iron", Vector3(0, 0, w.rf(-0.04, 0.04)))
		w.lantern(Vector3(9.6, 0, z + 3), blau, 1.3)
	for z in [14.0, 22.0, 30.0]:
		for x in [17.0, 25.0]:
			w.box(Vector3(x, 0.35, z), Vector3(3.4, 0.7, 1.4), "stone", Vector3.ZERO, true, true)
			for i in 4:
				w.nature("Bush_Common" if i % 2 == 0 else "Fern_1", Vector3(x - 1.2 + i * 0.8, 0.6, z), 0.7)
	w.prop("fountain", Vector3(21, 0, 8), 0.0, Vector3.ONE * 0.6, true)
	w.dungeon("table_long_decorated_A", Vector3(31, 0, 39), 0.0, 0.6, 0.9)
	w.dungeon("shelves", Vector3(33, 1.0, 14), -PI / 2, 0.6)
	w.litter(9, 5, 33, 42, 0, 90, "grass", [Rect2(19, 4, 4, 40)])
	w.enemy("cultist", Vector3(24, 0.1, 10), 0.0)
	w.enemy("knight", Vector3(20, 0.1, 22), 0.0)
	w.item("m_runes2", Vector3(31, 0, 6), "runes", 2600, "Verlorene Seele (2600 Runen)")
	w.npc("tobias", Vector3(30, 0, 38), PI + 0.5)

	# ---- 7: Frostlabyrinth (Nordwesten, Höhe 0)
	for p in [Vector3(-56, 0, 86), Vector3(-28, 0, 86), Vector3(-56, 0, 118), Vector3(-30, 0, 118), Vector3(-40, 0, 114), Vector3(-48, 0, 102)]:
		w.lantern(p, blau, 1.5)
	for i in 14:
		var p = Vector3(w.rf(-58, -28), 0, 83.3 if i % 2 == 0 else 120.7)
		w.prop("icespike", p, w.rf(0, TAU), Vector3.ONE * w.rf(0.5, 1.2), true)
	w.prop("statue_knight", Vector3(-28, 0, 100), PI, Vector3.ONE, true)
	w.litter(-59, 83, -25, 121, 0, 130, "snow")
	w.enemy("wraith", Vector3(-56, 0.1, 94), PI / 2)
	w.enemy("ghoul", Vector3(-35.5, 0.1, 97.0), PI / 2)
	w.enemy("assassin", Vector3(-48, 0.1, 118), PI)
	w.enemy("knight", Vector3(-38, 0.1, 86), PI / 2)
	w.chest("m_frostkiste", Vector3(-48, 0, 110), PI, "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.item("m_knives", Vector3(-58, 0, 120), "knives", 8, "Wurfmesser x8")
	for p in [Vector3(-55.5, 0, 99.5), Vector3(-30.5, 0, 91.5), Vector3(-53.5, 0, 116.5), Vector3(-38.0, 0, 100.5)]:
		w.hw("shrine_candles", p, w.rf(-0.5, 0.5), 1.0, 0.8)
		w.glow(p + Vector3(0, 0.9, 0), blau, 0.8, 4.5)

	# ---- 8: Vorplatz des Mondsdoms (Höhe 0)
	w.bonfire("m_dom", Vector3(-10, 0, 108), "Vorplatz des Mondsdoms")
	w.enemy("knight", Vector3(5, 0.1, 110), -PI / 2 + 3.14)
	w.enemy("cultist", Vector3(-19, 0.1, 114), PI / 2)
	w.prop("statue_knight", Vector3(-6, 0, 115.5), PI, Vector3.ONE * 1.3, true)
	w.prop("statue_knight", Vector3(6, 0, 115.5), PI, Vector3.ONE * 1.3, true)
	w.lantern(Vector3(-4, 0, 116))
	w.lantern(Vector3(4, 0, 116))
	for p in [Vector3(-20.5, 0, 101.0), Vector3(20.5, 0, 101.0), Vector3(-20.5, 0, 114.5), Vector3(20.5, 0, 114.5)]:
		w.hw("shrine_candles", p, w.rf(-0.5, 0.5), 1.1, 0.8)
		w.glow(p + Vector3(0, 0.9, 0), warm, 0.9, 5.0)
	for z in [102.0, 107.0, 112.0]:
		w.deco_box(Vector3(0, 0.05, z), Vector3(7.2, 0.1, 0.3), "stone_dark", Vector3(0, w.rf(-0.02, 0.02), 0))
	w.litter(-22, 100, 22, 116, 0, 55, "snow", [Rect2(-5, 100, 10, 20)])

	# ---- 9: Arena im Eis: Frostwächter
	var c: = ARENA
	w.arena(c, 24.0, 118.0, {"mat": "brick_blue", "floor": "ice", "h": 12.0, "deco": "ice", "torch": Color(0.5, 0.75, 1.0)})
	for i in 18:
		var a = w.rf(0, TAU)
		w.prop("icespike", c + Vector3(sin(a), 0, cos(a)) * 22.6, w.rf(0, TAU), Vector3.ONE * w.rf(0.6, 1.4))
	for a in [0.8, -0.8, 2.1, -2.1]:
		w.lantern(c + Vector3(sin(a), 0, cos(a)) * 22.0, Color(0.55, 0.8, 1.0), 2.0)
	w.prop("cathedral", Vector3(0, -20, 215), 0.0, Vector3.ONE * 1.7)
	w.fog(Vector3(0, 0, 123), 8.0, "frost", c + Vector3(0, 0.1, 9), c, 23.6)
	if G.flag("boss_frost"):
		w.bonfire("m_teich", c + Vector3(0, 0, 9), "Stiller Teich")

	# ---- 10: Obere Terrasse und Landung (Höhe 5)
	w.stairs(Vector3(24, 0, 64), Vector3(36, 5, 64), 4.6)
	for z in [48.0, 70.0, 82.0, 96.0]:
		w.prop("pillar_broken" if int(z) % 4 == 0 else "pillar", Vector3(55, 5, z), 0.0, Vector3.ONE, true)
		w.lantern(Vector3(38, 5, z), Color(0.55, 0.75, 1.0), 1.8)
	for p in [Vector3(42.0, 5, 56.0), Vector3(42.0, 5, 74.0), Vector3(51.0, 5, 64.0)]:
		w.hw("shrine_candles", p, w.rf(-0.5, 0.5), 0.9, 0.8)
		w.glow(p + Vector3(0, 0.8, 0), warm, 0.7, 4.0)
	w.enemy("gargoyle", Vector3(47, 5.1, 70), -PI / 2)
	w.enemy("gargoyle", Vector3(50, 5.1, 93), PI)
	w.enemy("spear", Vector3(54, 5.1, 80), PI)
	w.enemy("cultist", Vector3(40, 5.1, 95))
	w.enemy("assassin", Vector3(52, 5.1, 52), -PI / 2)
	_lost(w, "gawen", Vector3(47, 5, 43), 0.0, Rig.ARMOR_SETS.gawen, "Sitting_Idle", false, "chain")
	w.chest("m_scherbe", Vector3(55, 5, 42), -0.5, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.item("m_runes1", Vector3(56, 5, 98), "runes", 2200, "Verlorene Seele (2200 Runen)")

	# ---- 11: Domstiege und Sternengarten (Höhe 5)
	w.stairs(Vector3(36, 5, 108), Vector3(24, 0, 108), 4.6)
	w.prop("fountain", Vector3(53, 5, 131), 0.0, Vector3.ONE * 0.9, true)
	for i in 10:
		var a = i * TAU / 10
		w.prop("pillar_broken" if i % 3 == 0 else "pillar", Vector3(53 + sin(a) * 11, 5, 131 + cos(a) * 11), 0.0, Vector3.ONE * 0.75, true)
	for p in [Vector3(38, 5, 146), Vector3(68, 5, 116), Vector3(68, 5, 146), Vector3(46, 5, 116)]:
		w.nature("TwistedTree_1", p, w.rf(0.6, 0.9), -100.0, 0.5)
		w.lantern(p + Vector3(1.8, 0, 0), blau, 1.3)
	for p in [Vector3(40.0, 5, 120.0), Vector3(64.0, 5, 126.0), Vector3(48.0, 5, 140.0)]:
		w.hw("shrine_candles", p, w.rf(-0.5, 0.5), 0.95, 0.8)
		w.glow(p + Vector3(0, 0.85, 0), warm, 0.75, 4.5)
	w.litter(35, 113, 71, 149, 5.0, 100, "snow")
	w.litter(35, 113, 71, 149, 5.0, 40, "grass")
	w.enemy("gargoyle", Vector3(64, 5.1, 140), PI)
	w.enemy("cultist", Vector3(42, 5.1, 142), PI)
	w.chest("m_sternkiste", Vector3(69, 5, 131), -PI / 2, "glut", 3, "Glutsteine x3")

	# ---- 12: Das Rätsel der Mondwächter und das Eistor
	_erweiterung(w)
	_mond_way(w)


# Hauptweg: Mondwächter-Rätsel öffnet die Domstiege, Winde im Frostlabyrinth öffnet das Domtor
# ---------------------------------------------------------------- Erweiterung: hoehere Gaerten, Eishang, Eiskamm, Ostterrasse, Sternwarte

# Gewachsener Eisruecken aus Fels statt gerader Mauer: [x, z, breit, tief, hoch, Drehung]
static func _eisruecken(w: World, rng: RandomNumberGenerator, t: Array):
	var x: float = t[0]
	var z: float = t[1]
	var breit: float = t[2]
	var tief: float = t[3]
	var h: float = t[4]
	var yaw: float = t[5]
	w.box(Vector3(x, (h - 0.8) / 2.0, z), Vector3(breit, h + 0.8, tief), "rock_snow", Vector3(0, yaw, 0))
	var n: int = maxi(2, int(breit / 2.0))
	for i in n:
		var f: float = (i + 0.5) / n - 0.5
		var off: Vector3 = Vector3(f * breit, 0, rng.randf_range(-0.3, 0.3) * tief).rotated(Vector3.UP, yaw)
		var s: float = rng.randf_range(0.9, 1.6)
		w.prop("rock%d" % (1 + i % 4), Vector3(x, h - 0.35, z) + off, rng.randf_range(0, TAU), Vector3(s * 1.35, s * rng.randf_range(0.7, 1.15), s), false, {"stone": "rock_snow"})
	for i in 2:
		var off: Vector3 = Vector3(rng.randf_range(-breit * 0.3, breit * 0.3), 0, rng.randf_range(-tief * 0.18, tief * 0.18)).rotated(Vector3.UP, yaw)
		w.prop("icespike", Vector3(x, h - 0.1, z) + off, rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(0.5, 1.25), false)


static func _erweiterung(w: World):
	var blau: = Color(0.55, 0.75, 1.0)
	var warm: = Color(1.0, 0.62, 0.25)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 60217

	# ---- Frostlabyrinth: offener Eisgarten mit gewachsenen Ruecken statt Kastenmauern
	for t in [[-43.2, 104.0, 7.5, 3.0, 3.2, 0.5], [-37.6, 104.2, 7.0, 3.0, 3.6, -0.4], [-40.8, 107.6, 8.0, 2.6, 2.9, 0.1],
			[-39.5, 118.0, 9.0, 2.4, 3.4, 0.05], [-32.0, 114.0, 2.6, 6.4, 3.2, 0.12],
			[-34.0, 87.2, 10.5, 2.8, 3.2, 0.22], [-52.0, 89.5, 6.5, 2.8, 2.8, -0.35]]:
		_eisruecken(w, rng, t)
	for p in [[-52.0, 101.0, 3.0], [-43.0, 93.0, 2.6], [-28.5, 113.0, 2.4], [-54.0, 116.0, 2.2]]:
		w.disc_floor(Vector3(p[0], 0.09, p[1]), p[2], "ice", 0.1)
	w.litter(-59, 83, -25, 121, 0.0, 60, "snow")
	for p in [Vector3(-57.5, 0, 101.5), Vector3(-46.5, 0, 96.0), Vector3(-26.5, 0, 119.5), Vector3(-53.0, 0, 84.5)]:
		w.prop("icespike", p, rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(0.7, 1.3), true)

	# ---- Nordgarten (2,5 m): stiller Garten hinter der Nordmauer des Wintergartens
	w.stairs(Vector3(16.0, 0.0, 10.0), Vector3(16.0, 2.5, 4.0), 5.0)
	w.box(Vector3(10.4, 1.2, 3.3), Vector3(4.8, 3.0, 1.0), "rock_snow", Vector3.ZERO, true, true)
	w.box(Vector3(26.5, 1.2, 3.3), Vector3(15.0, 3.0, 1.0), "rock_snow", Vector3.ZERO, true, true)
	w.disc_floor(Vector3(25.0, 2.59, -12.0), 4.6, "ice", 0.1)
	for i in 16:
		var a = i * TAU / 16
		if i % 4 != 0:
			w.prop("rock%d" % (i % 4), Vector3(25.0 + sin(a) * 4.9, 2.35, -12.0 + cos(a) * 4.9), rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(0.35, 0.65), false, {"stone": "rock_snow"})
	w.prop("statue_angel", Vector3(25.0, 2.5, -12.0), PI, Vector3.ONE * 1.05, true)
	for p in [Vector3(12.0, 2.5, -17.5), Vector3(30.5, 2.5, -4.0), Vector3(11.0, 2.5, -5.0), Vector3(20.0, 2.5, -1.0)]:
		w.nature("Pine_%d" % [1, 3, 5][int(abs(p.x + p.z)) % 3], p, rng.randf_range(0.8, 1.15), -100.0, 0.5)
	for p in [Vector3(11.0, 2.5, -19.5), Vector3(31.5, 2.5, -19.5), Vector3(31.5, 2.5, -9.0)]:
		w.lantern(p, blau, 1.4)
	for p in [Vector3(14.0, 2.5, -14.5), Vector3(29.0, 2.5, -16.5)]:
		w.hw("shrine_candles", p, rng.randf_range(-0.5, 0.5), 1.0, 0.8)
		w.glow(p + Vector3(0, 0.9, 0), warm, 0.8, 4.5)
	w.bench(Vector3(17.0, 2.5, -11.5), PI / 2, 1.0)
	w.enemy("dog", Vector3(14.0, 2.6, -8.0))
	w.enemy("hollow", Vector3(29.0, 2.6, -17.0), -0.6)
	w.item("m_nordglut", Vector3(11.5, 2.5, -21.0), "glut", 2, "Glutsteine x2")
	w.chest("m_nordkiste", Vector3(31.5, 2.5, -11.5), -PI / 2, "runes", 1800, "Verlorene Seele (1800 Runen)")
	w.litter(9.0, -21.5, 33.0, 2.5, 2.5, 46, "snow", [Rect2(12.0, 3.0, 8.0, 7.0)])
	w.litter(9.0, -21.5, 33.0, 2.5, 2.5, 26, "grass", [Rect2(12.0, 3.0, 8.0, 7.0)])

	# ---- Eishang (3 m): eisige Quelle ueber dem Teichgarten
	w.stairs(Vector3(-64.0, 3.0, 26.0), Vector3(-55.5, 0.0, 26.0), 4.6)
	w.box(Vector3(-57.7, 1.3, 18.0), Vector3(0.9, 3.8, 11.0), "rock_snow", Vector3.ZERO, true, true)
	w.box(Vector3(-57.7, 1.3, 34.0), Vector3(0.9, 3.8, 11.0), "rock_snow", Vector3.ZERO, true, true)
	w.disc_floor(Vector3(-74.0, 3.09, 26.0), 5.2, "ice", 0.1)
	for i in 18:
		var a = i * TAU / 18
		if i % 5 != 0:
			w.prop("rock%d" % (i % 4), Vector3(-74.0 + sin(a) * 5.6, 2.85, 26.0 + cos(a) * 5.6), rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(0.4, 0.75), false, {"stone": "rock_snow"})
	w.prop("statue_knight", Vector3(-74.0, 3.0, 26.0), PI / 2, Vector3.ONE * 1.0, true)
	for p in [Vector3(-83.0, 3.0, 16.0), Vector3(-83.0, 3.0, 35.5), Vector3(-62.0, 3.0, 16.0), Vector3(-62.0, 3.0, 35.0), Vector3(-82.5, 3.0, 26.0)]:
		w.plant("v_mond_tanne%d" % (1 + int(abs(p.x + p.z)) % 4), p, rng.randf_range(0.85, 1.2))
	for p in [Vector3(-82.5, 3.0, 20.0), Vector3(-82.5, 3.0, 32.0), Vector3(-60.0, 3.0, 30.5)]:
		w.lantern(p, blau, 1.5)
	for p in [Vector3(-79.0, 3.0, 37.5), Vector3(-67.0, 3.0, 14.5)]:
		w.hw("shrine_candles", p, PI / 2, 1.0, 0.8)
		w.glow(p + Vector3(0, 0.9, 0), warm, 0.8, 4.5)
	w.bench(Vector3(-62.0, 3.0, 26.0), -PI / 2, 1.0)
	w.enemy("gargoyle", Vector3(-66.0, 3.1, 20.0), PI / 2)
	w.enemy("dog", Vector3(-80.0, 3.1, 32.0))
	w.item("m_eisquell", Vector3(-84.0, 3.0, 26.0), "glut", 2, "Glutsteine x2")
	w.chest("m_eishangkiste", Vector3(-67.0, 3.0, 36.5), -PI / 2, "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.litter(-85.0, 13.0, -58.5, 39.0, 3.0, 44, "snow", [Rect2(-66.0, 24.0, 10.0, 4.0)])
	w.litter(-85.0, 13.0, -58.5, 39.0, 3.0, 26, "grass", [Rect2(-66.0, 24.0, 10.0, 4.0)])
	for p in [Vector3(-71.0, 3.0, 20.0), Vector3(-77.5, 3.0, 15.5), Vector3(-70.0, 3.0, 32.5)]:
		w.prop("icespike", p, rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(0.6, 1.2), true)

	# ---- Eiskamm (4 m): hohe Terrasse ueber dem Frostlabyrinth
	w.stairs(Vector3(-43.0, 0.0, 115.0), Vector3(-43.0, 4.0, 122.5), 4.6)
	w.disc_floor(Vector3(-58.0, 4.09, 133.0), 6.0, "ice", 0.1)
	for i in 22:
		var a = i * TAU / 22
		if i % 6 != 0:
			w.prop("rock%d" % (i % 4), Vector3(-58.0 + sin(a) * 6.4, 3.85, 133.0 + cos(a) * 6.4), rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(0.4, 0.8), false, {"stone": "rock_snow"})
	w.prop("statue_angel", Vector3(-58.0, 4.0, 133.0), PI, Vector3.ONE * 1.15, true)
	for p in [Vector3(-70.0, 4.0, 126.0), Vector3(-70.0, 4.0, 140.0), Vector3(-31.0, 4.0, 126.5), Vector3(-29.0, 4.0, 137.0), Vector3(-48.0, 4.0, 140.5), Vector3(-36.0, 4.0, 132.0)]:
		w.plant("v_mond_tanne%d" % (1 + int(abs(p.x + p.z)) % 4), p, rng.randf_range(0.85, 1.2))
	for p in [Vector3(-70.5, 4.0, 133.0), Vector3(-46.0, 4.0, 141.0), Vector3(-31.0, 4.0, 132.0)]:
		w.lantern(p, blau, 1.6)
	for p in [Vector3(-49.0, 4.0, 138.0), Vector3(-64.0, 4.0, 125.0)]:
		w.hw("shrine_candles", p, rng.randf_range(-0.5, 0.5), 1.0, 0.8)
		w.glow(p + Vector3(0, 0.9, 0), warm, 0.8, 4.5)
	w.bench(Vector3(-49.0, 4.0, 133.5), PI / 2, 1.0)
	w.enemy("wraith", Vector3(-67.0, 4.1, 132.0), PI / 2)
	w.enemy("gargoyle", Vector3(-36.0, 4.1, 138.0), PI)
	w.enemy("ghoul", Vector3(-33.0, 4.1, 126.0), 0.4)
	w.item("m_eiskammglut", Vector3(-72.5, 4.0, 143.0), "glut", 3, "Glutsteine x3")
	w.chest("m_eiskammkiste", Vector3(-26.5, 4.0, 141.0), -PI / 2, "runes", 3200, "Verlorene Seele (3200 Runen)")
	w.litter(-73.0, 123.0, -25.5, 143.0, 4.0, 54, "snow", [Rect2(-46.0, 114.0, 6.0, 9.0), Rect2(-64.5, 126.5, 13.0, 13.0)])
	w.litter(-73.0, 123.0, -25.5, 143.0, 4.0, 30, "grass", [Rect2(-46.0, 114.0, 6.0, 9.0), Rect2(-64.5, 126.5, 13.0, 13.0)])
	for p in [Vector3(-68.0, 4.0, 137.0), Vector3(-51.0, 4.0, 126.0), Vector3(-40.0, 4.0, 125.5), Vector3(-27.5, 4.0, 130.0)]:
		w.prop("icespike", p, rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(0.6, 1.3), true)

	# ---- Ostterrasse (5 m): Garten ueber dem Abgrund, Stiege zur Sternwarte
	w.stairs(Vector3(77.5, 5.0, 137.0), Vector3(82.5, 10.0, 137.0), 4.6)
	for z in [132.0, 141.0, 147.5]:
		w.prop("pillar_broken" if int(z) % 3 == 0 else "pillar", Vector3(92.5, 5.0, z), 0.0, Vector3.ONE * 0.85, true)
	for p in [Vector3(88.0, 5.0, 131.5), Vector3(93.0, 5.0, 136.5), Vector3(87.0, 5.0, 147.5), Vector3(78.5, 5.0, 144.0), Vector3(75.5, 5.0, 132.0)]:
		w.nature("TwistedTree_1", p, rng.randf_range(0.6, 0.9), -100.0, 0.5)
		w.lantern(p + Vector3(1.7, 0, 0.6), blau, 1.4)
	for p in [Vector3(84.0, 5.0, 146.5), Vector3(91.0, 5.0, 133.0)]:
		w.hw("shrine_candles", p, rng.randf_range(-0.5, 0.5), 1.0, 0.8)
		w.glow(p + Vector3(0, 0.9, 0), warm, 0.8, 4.5)
	w.bench(Vector3(90.5, 5.0, 144.5), PI, 1.0)
	w.enemy("cultist", Vector3(86.0, 5.1, 143.0), PI)
	w.enemy("gargoyle", Vector3(92.0, 5.1, 139.0), -PI / 2)
	w.item("m_ostglut", Vector3(94.5, 5.0, 148.5), "glut", 3, "Glutsteine x3")
	w.litter(73.5, 130.0, 95.0, 149.5, 5.0, 46, "snow", [Rect2(75.5, 132.0, 8.0, 9.0)])
	w.litter(73.5, 130.0, 95.0, 149.5, 5.0, 24, "grass", [Rect2(75.5, 132.0, 8.0, 9.0)])

	# ---- Sternwarte (10 m): Aussichtsplattform ueber dem Sternengarten
	w.disc_floor(Vector3(89.0, 10.09, 139.0), 5.0, "ice", 0.1)
	for i in 10:
		var a = i * TAU / 10 + 0.3
		w.prop("pillar_broken" if i % 3 == 0 else "pillar", Vector3(89.0 + sin(a) * 5.4, 10.0, 139.0 + cos(a) * 5.4), a, Vector3.ONE * 0.7, true)
	w.prop("statue_knight", Vector3(89.0, 10.0, 140.0), PI, Vector3.ONE * 1.1, true)
	for p in [Vector3(84.5, 10.0, 144.5), Vector3(93.5, 10.0, 134.0)]:
		w.hw("shrine_candles", p, rng.randf_range(-0.5, 0.5), 0.95, 0.8)
		w.glow(p + Vector3(0, 0.85, 0), warm, 0.85, 5.0)
	w.brazier(Vector3(84.0, 10.0, 133.5), blau)
	w.brazier(Vector3(93.5, 10.0, 144.0), blau)
	w.enemy("cultist", Vector3(92.0, 10.1, 141.0), PI)
	w.enemy("assassin", Vector3(85.0, 10.1, 137.0), PI / 2)
	w.chest("m_kanzel", Vector3(93.5, 10.0, 139.0), -PI / 2, "runes", 3600, "Verlorene Seele (3600 Runen)")
	w.litter(83.0, 133.0, 95.0, 145.0, 10.0, 20, "snow", [Rect2(86.0, 135.0, 6.0, 7.0)])
	w.glow(Vector3(89.0, 11.5, 139.0), blau, 1.4, 10.0)
	# Blick von der Kanzel: der Dom in der Ferne
	w.prop("spire_big", Vector3(104.0, -18.0, 160.0), 0.4, Vector3.ONE * 2.0)


static func _mond_way(w: World):
	var b1 = ["m_dom", "m_teich"]
	w.barrier("mo_stiege", Vector3(36.3, 5, 108), PI / 2, 5.0, 4.5, "gitter", b1)
	w.turn_puzzle("mo_stiege", [Vector3(-14, 0, 50), Vector3(0, 0, 74), Vector3(14.5, 0, 49.5)], [2, 0, 3], [0, 2, 1],
		"Die Mondwächter sehen wieder, was sie sehen sollen. Oben im Osten fährt das Gitter der Domstiege in den Boden.", b1, ["Westwächter", "Mittleren Wächter", "Ostwächter"])
	w.locked_hint("mo_stiege", Vector3(37.4, 5, 108), "Gitter untersuchen", "Drei Zeichen im Gitter, drei Wächter im Garten. Erst wenn jeder richtig blickt, öffnet sich die Stiege.", b1)
	w.tablet(Vector3(3.0, 0, 48.5), PI, "Inschrift im Garten", ["Drei Wächter hüten die Domstiege. Dreht sie, bis jeder blickt, wohin ihn die Königin wies.", "Ihre Worte bewahrt der Wintergarten, südöstlich, jenseits der Hecken."])
	w.tablet(Vector3(21, 0, 37.5), PI, "Verse der Königin Selene", ["Der Westwächter blickt zum Dom, wo ich um Gnade bat.", "Der mittlere blickt zur Pforte, durch die mein Kind nie wieder ging.", "Der Ostwächter blickt zu den Stufen hinauf, dem Morgen entgegen, der nicht mehr kommt."])
	w.hint(Vector3(0, 0, 60), 9.0, "Drei Wächterstatuen. Ihr Lichtstrahl zeigt, wohin sie blicken.")
	var b2 = ["m_teich"]
	w.barrier("mo_dom", Vector3(0, 0, 118), 0.0, 7.6, 7.5, "eis", b2)
	w.lever("mo_dom", Vector3(-56, 0, 112), "Ketten klirren unter dem Eis. Das Domtor zerbirst.", "Eiswinde drehen", "winde", b2)
	w.locked_hint("mo_dom", Vector3(0, 0, 116.8), "Eistor untersuchen", "Das Domtor ist zugefroren. Die Ketten laufen westwärts ins Frostlabyrinth.", b2)


static func _lost(w: World, id: String, pos: Vector3, yaw: float, outfit: Array, anim: String, female: = false, body: = "cloth", override: = {}):
	if G.flag("npc_" + id):
		return
	var r = w.figure(pos, yaw, outfit, anim, override, body, female)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.45)
	l.light_energy = 1.0
	l.omni_range = 4.0
	l.position = pos + Vector3(0, 2.0, 0)
	w.add_child(l)
	var n = Interactable.new("Sprechen", Callable(), 0.6)
	w.add_child(n)
	n.position = pos
	n.action = func():
		G.main.talk(id + "_find", func():
			G.set_flag("npc_" + id)
			G.save_game()
			n.remove_from_group("interact")
			Fx.burst(G.main.fx_root, pos + Vector3(0, 1, 0), Color(1.0, 0.75, 0.35), 60, 2.5, 0.08, 1.4, true, 1.0)
			A.play("bell-2", -6)
			G.main.hud.subtitle("Eine Gestalt kehrt in den Aschenhort zurück.", 3.0)
			r.visible = false)


# ---------------------------------------------------------------- Saum: Felsen, Tannen und Wehen auf den Hängen

static func _saum(w: World):
	var r: = RandomNumberGenerator.new()
	r.seed = 8021
	for j in range(2, NZ - 2, 2):
		for i in range(2, NX - 2, 2):
			var c: = j * NX + i
			if _art[c] != FREI or _wer[c] < 0:
				continue
			var x: = X0 + i + r.randf_range(-0.8, 0.8)
			var z: = Z0 + j + r.randf_range(-0.8, 0.8)
			var cc: = _zelle(x, z)
			if _art[cc] != FREI or _wer[cc] < 0:
				continue
			var y: = _h[cc]
			if y < -7.0 or y > 26.0:
				continue
			var gx: = (_h[c + 1] - _h[c - 1]) / 2.0
			var gz: = (_h[c + NX] - _h[c - NX]) / 2.0
			if gx * gx + gz * gz > 0.55:
				continue
			var roll: = r.randf()
			if roll < 0.05:
				w.nature("Pine_%d" % [1, 3, 5][r.randi() % 3], Vector3(x, y - 0.1, z), r.randf_range(0.9, 1.6), r.randf_range(0, TAU), 0.0)
			elif roll < 0.068:
				w.prop("rock%d" % (1 + r.randi() % 4), Vector3(x, y - 0.25, z), r.randf_range(0, TAU), Vector3(r.randf_range(0.8, 2.3), r.randf_range(0.6, 1.8), r.randf_range(0.8, 2.3)), false, {"stone": "rock_snow"})
			elif roll < 0.09:
				w.plant("v_schnee%d" % (1 + r.randi() % 3), Vector3(x, y - 0.02, z), r.randf_range(1.0, 2.2), r.randf_range(0, TAU))
			elif roll < 0.102:
				w.prop("icespike", Vector3(x, y - 0.1, z), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.6, 1.7))


# ---------------------------------------------------------------- Bewuchs auf dem Fels

static func _gras(w: World):
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var mb: = maske.get_width() - 1
	var r: = RandomNumberGenerator.new()
	r.seed = 4711
	const SORTEN: = ["v_mond_gras1", "v_mond_gras2", "v_mond_eisblume1", "v_mond_eisblume2", "v_mond_eisblume3", "v_mond_busch3"]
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
			if gx * gx + gz * gz > 0.7:
				continue
			var p: = Vector3(X0 + i, _h[c], Z0 + j)
			if p.y < -2.5:
				continue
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
				var sorte: = r.randi() % SORTEN.size()
				var ziel: = fern if g < 3 else nah
				var key: = Vector3i(sorte, floori(p.x / 20.0), floori(p.z / 20.0))
				if not ziel.has(key):
					ziel[key] = []
				var s: = r.randf_range(0.85, 1.35) * (1.0 if sorte < 2 else 0.85)
				var b: = Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s * 1.25, s * r.randf_range(0.8, 1.35), s * 1.25))
				ziel[key].append(Transform3D(b, p + Vector3(dx, gx * dx + gz * dz - 0.05, dz)))
	for key in fern:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), fern[key], 42.0)
	for key in nah:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), nah[key], 18.0)


# ---------------------------------------------------------------- Ferne

static func _ferne(w: World):
	# Wolkenmeer unter dem Garten
	w.cloud_sea(Vector3(0, 0, 90), -18.0, Color(0.2, 0.28, 0.46, 0.75), Color(0.09, 0.13, 0.24), 0.0, 620)
	# Felsgipfel im Kranz, schneebedeckt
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
		var d: = r.randf_range(225.0, 400.0)
		var s: = r.randf_range(12.0, 25.0)
		var oben: = r.randf_range(6.0, 74.0)
		var hoch: = (oben + 190.0) / 5.42
		var mi: = MeshInstance3D.new()
		mi.mesh = netz
		mi.material_override = st
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, hoch, s)), Vector3(sin(a) * d, oben - 2.29 * hoch, 95 + cos(a) * d))
		halter.add_child(mi)
		if i % 2 == 0:
			w.prop("spire_big" if i % 4 == 0 else "spire_small", Vector3(sin(a + 0.1) * (d - 40), oben * 0.4 - 26.0, 95 + cos(a + 0.1) * (d - 40)), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(1.6, 2.8))
	# Türme der versunkenen Stadt und der Dom in der Ferne
	for i in 16:
		var s = -1.0 if i % 2 == 0 else 1.0
		w.prop("spire_big" if i % 3 == 0 else "spire_small", Vector3(s * w.rf(80, 140), w.rf(-38, -26), w.rf(0, 200)), w.rf(0, TAU), Vector3.ONE * w.rf(1.6, 3.0))
	w.prop("cathedral", Vector3(-96, -14, 300), 0.3, Vector3.ONE * 1.8)
