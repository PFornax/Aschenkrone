class_name Gipfel
# Der Sonnensteig. Der Ablauf ist der alte: Fuß des Steigs, Pilgerpfad, Kloster, Sternwarte, Gipfelarena
# der Sternwächter. Das Gelände besteht aus dem Felsmodell assets/models/felsen: groß gezogen und so
# gebogen, dass es dem Höhenfeld folgt. Vier Felsterrassen (0, 6, 12, 18 m) und die Arena (24 m) liegen
# wie Absätze am Berg; dazwischen steigt der Fels zu Graten und Zacken an, in den Falten hängt der Wolkennebel.
#
# Aufbau wie in vorstadt.gd und friedhof.gd: TERRASSEN, PLAETZE, STAEGE und HOEHEN beschreiben ein
# Höhenfeld. Darauf liegen Pflaster und Bauten, dazwischen wächst der Fels heraus.

const FELS: = "res://assets/models/felsen/felsen.gltf"

const X0: = -104.0
const Z0: = -40.0
const NX: = 208
const NZ: = 364

# Was auf einer Rasterzelle liegt
enum {FREI, WEG, PLATZ, ZONE, TIEF}

# Bergabsätze: [x0, z0, x1, z1, Höhe, Rundung, Belag ("": nur ebnen)]
const TERRASSEN: = [
	[-24, -12, 24, 31, 0.0, 6.0, "cobble_snow"],       # Fuß des Steigs
	[-51, 39, 44, 75, 6.0, 5.0, "cobble_snow"],        # Pilgerpfad, mit Sims zum Strahlenkranz
	[-46, 83, 46, 143, 12.0, 5.5, "cobble_snow"],      # Kloster über den Wolken
	[-40, 152, 40, 196, 18.0, 5.0, "cobble_snow"],     # Sternwarte
	[-58, 86, -46, 100, 12.0, 3.0, ""],                # Reliquienkammer westlich des Klosters
	[46, 102, 58, 118, 12.0, 3.0, ""],                 # Eremitenhöhle östlich des Klosters
	[43, 44, 54, 58, 6.0, 3.0, ""],                    # Sims des Strahlenkranzes
	[-56, -4, -34, 26, 3.0, 5.0, "cobble_snow"],       # Aussichtskuppe südwestlich des Fußes
	[-74, 42, -55, 74, 9.0, 4.0, "cobble_snow"],       # Klausensteig westlich des Pilgerpfads
	[56, 70, 84, 98, 15.0, 5.0, "cobble_snow"],        # Wolkenhang östlich des Klosters
	[52, 158, 76, 188, 21.0, 5.0, "cobble_snow"],      # Sonnenkanzel östlich der Sternwarte
	[56, 194, 74, 214, 27.0, 4.0, "cobble_snow"],      # Sonnenwarte, höchster Punkt des Steigs
]

# Runde Plätze: [x, z, Höhe, Radius, Belag ("" = nur ebnen)]
const PLAETZE: = {
	"gipfel": [0, 232, 24.0, 27.0, ""],
}

# Treppenabsätze zwischen den Terrassen: [Breite, x, z0, z1, y0, y1]
const STAEGE: = [
	[8.5, -10.5, 31, 39, 0.0, 6.0],
	[8.0, 22.5, 75, 83, 6.0, 12.0],
	[9.0, 0.0, 143, 153, 12.0, 18.0],
	[10.0, 0.0, 196, 206.5, 18.0, 24.0],
	[6.0, 64.0, 188, 194, 21.0, 27.0],
]

# Treppen in x-Richtung: [Breite, z, x0, x1, y0, y1]
const STAEGE_X: = [
	[6.0, 10.0, -34.0, -24.0, 3.0, 0.0],
	[6.0, 58.0, -55.0, -49.0, 9.0, 6.0],
	[6.0, 86.0, 46.0, 56.0, 12.0, 15.0],
	[6.0, 172.0, 40.0, 52.0, 18.0, 21.0],
]

# Höhen abseits der Terrassen: Grate, Zacken und Sättel
const HOEHEN: = [
	[-42, -20, 13], [42, -20, 13], [0, -25, 10], [-36, 8, 10], [36, 8, 11], [-34, 27, 11], [36, 28, 12],
	[-72, -8, 18], [72, -8, 18], [-70, 30, 19], [70, 30, 18], [-34, 36, 11], [8, 36, 8], [34, 35, 10], [-55, 34, 14], [56, 38, 13],
	[-64, 50, 16], [-66, 68, 14], [-58, 82, 16], [48, 30, 11], [64, 54, 15], [46, 76, 13], [62, 76, 15],
	[-30, 79, 15], [-10, 79, 13], [8, 79, 13], [42, 79, 16], [56, 80, 17], [22.5, 79, 9.0],
	[-66, 92, 15], [-68, 112, 17], [64, 100, 16], [64, 124, 17], [-70, 148, 21], [70, 150, 20],
	[-36, 147, 21], [-16, 147, 20], [16, 147, 21], [36, 147, 21], [54, 146, 20], [-55, 146, 21], [0, 147, 14.5],
	[-58, 158, 23], [58, 158, 23], [-58, 178, 24], [58, 178, 24], [-52, 196, 22], [52, 196, 22], [-70, 200, 26], [70, 200, 26],
	[-22, 201, 24], [22, 201, 24], [-46, 204, 21], [46, 204, 21], [0, 201, 20.5],
	[-40, 228, 30], [40, 228, 30], [-38, 250, 34], [38, 250, 36], [0, 270, 42], [-56, 266, 40], [56, 268, 40], [-62, 232, 30], [62, 232, 30],
	[-66, 270, 34], [66, 270, 34], [-36, -24, 14], [36, -24, 14],
	# Ränder der erweiterten Karte: hohe Grate und Kuppen, damit der Steig gefasst bleibt
	[-92, -28, 12], [92, -28, 12], [-92, 6, 11], [-92, 30, 15], [-88, 48, 12], [-88, 78, 14], [-68, 88, 11],
	[92, 34, 13], [92, 62, 19], [92, 92, 18], [72, 62, 16], [72, 104, 15], [46, 64, 10],
	[-92, 108, 17], [-86, 136, 19], [-94, 168, 22], [-88, 206, 25], [-90, 246, 28], [-92, 286, 34],
	[88, 120, 18], [88, 148, 24], [88, 180, 26], [88, 212, 30], [84, 248, 28], [88, 286, 34],
	[-70, 222, 26], [-66, 300, 36], [-30, 300, 34], [30, 300, 34], [66, 300, 36], [0, 308, 30],
	[-12, -30, 9], [12, -30, 9], [-68, -16, 8], [-40, -18, 7], [-68, 18, 9], [-76, 58, 10],
	[62, 84, 13], [66, 140, 15], [40, 152, 14], [40, 188, 15],
]

# Felsgrate zwischen den Absätzen: [z0, z1, Höhe, Randaufschlag]. Sie schließen die Kanten außerhalb der Treppen,
# damit man nicht neben dem Klostertor, der Sternpforte oder dem Gipfelgitter den Hang hochläuft.
# Der Randaufschlag hebt die Grate außerhalb der Terrassen an: Dort reicht das Gelände sonst fast
# an die Gratöhe heran, sodass man über die Flanken um die Tore herumsteigen könnte.
const KANTEN: = [
	[32.5, 37.5, 12.0, 20.0],
	[63.0, 69.0, 18.0, 20.0],
	[76.0, 82.0, 16.5, 14.0],
	[144.0, 151.0, 23.5, 18.0],
	[197.0, 205.0, 30.5, 0.0],
	[189.0, 193.0, 31.0, 0.0],
]

const ARENA: = Vector3(0, 24, 232)

# Gang zum Mondscheingarten (Links, Mündung 0,-7 nach -z, dann zweimal abgeknickt):
# [x0, z0, x1, z1], etwas über die lichte Weite hinaus, damit der Fels im Gang bleibt.
const GANG: = [[-3.6, -23.6, 3.6, -6.4], [-17.6, -23.6, -2.4, -16.4], [-17.6, -33.6, -10.4, -22.4]]

static var _d: = PackedFloat32Array()        # Höhenfeld
static var _art: = PackedByteArray()         # Belegung
static var _weit: = PackedFloat32Array()     # Abstand zur nächsten Belegung
static var _h: = PackedFloat32Array()        # höchste Felsoberfläche
static var _wer: = PackedInt32Array()        # Dreieck darin
static var _ecken: = PackedVector3Array()
static var _uv: = PackedVector2Array()
static var _idx: = PackedInt32Array()


static func build(w: World):
	# Goldene Höhe über kühlem Blau: der Himmel ist noch Nacht, der Grat liegt in warmem Morgenlicht
	w.environment({"top": Color(0.1, 0.16, 0.34), "hor": Color(0.95, 0.6, 0.3), "bottom": Color(0.22, 0.2, 0.26), "amb": Color(0.68, 0.64, 0.72), "amb_e": 1.25, "sat": 1.05,
		"sun": Color(1.0, 0.7, 0.4), "sun_e": 1.6, "sun_rot": Vector3(-0.3, 2.5, 0), "fog": Color(0.62, 0.45, 0.34), "fog_d": 0.0035, "fog_sky": 0.3, "vol_d": 0.006, "exposure": 1.1})
	w.kill_y = -22
	w.step_sound = "footstep_snow"
	w.auto_occluders = false
	w.nav_slope = 36.0
	w.nav_climb = 0.25
	w.env.fog_height = -8.0
	w.env.fog_height_density = 0.06
	var t0: = Time.get_ticks_msec()
	_hoehenfeld()
	_belegen()
	_kanten()
	_abstand()
	var t1: = Time.get_ticks_msec()
	_gelaende(w)
	var t2: = Time.get_ticks_msec()
	_pflaster(w)
	_steige(w)
	_saum(w)
	_orte(w)
	_seitenorte(w)
	_bewuchs(w)
	_ferne(w)
	_wolken(w, Vector3(0, 0, 140))
	if OS.has_feature("editor"):
		print("Gipfel: Plan %d ms, Fels %d ms, Rest %d ms" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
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
	if _art[c] == WEG or _art[c] == PLATZ or _h[c] < -90.0:
		return feld(x, z) + 0.05
	return _h[c]

static func ort(x: float, z: float, hoch: = 0.0) -> Vector3:
	return Vector3(x, boden(x, z) + hoch, z)

# Liegt der Punkt in einem gerundeten Rechteck?
static func _drinnen(x: float, z: float, t: Array) -> bool:
	var r: float = t[5]
	var qx: float = maxf(0.0, maxf(float(t[0]) + r - x, x - (float(t[2]) - r)))
	var qz: float = maxf(0.0, maxf(float(t[1]) + r - z, z - (float(t[3]) - r)))
	return qx * qx + qz * qz <= r * r

static func _kreis(p: Vector3, r: float, wert: int):
	for j in range(maxi(0, ceili(p.z - r - Z0)), mini(NZ - 1, floori(p.z + r - Z0)) + 1):
		for i in range(maxi(0, ceili(p.x - r - X0)), mini(NX - 1, floori(p.x + r - X0)) + 1):
			if Vector2(X0 + i - p.x, Z0 + j - p.z).length() <= r:
				_art[j * NX + i] = wert


static func _hoehenfeld():
	var gew: = PackedFloat32Array()
	gew.resize(NX * NZ)
	_d.resize(NX * NZ)
	_d.fill(0.0)
	var stuetz: Array[Vector3] = []
	for k in HOEHEN:
		stuetz.append(Vector3(k[0], k[2], k[1]))
	# Terrassen: gleichmäßig mit Stempeln belegt, damit sie eben bleiben und der Rand weich ausläuft
	for t in TERRASSEN:
		var y: float = t[4]
		var ax: float = float(t[0]) + 4.0
		var bx: float = float(t[2]) - 4.0
		var az: float = float(t[1]) + 4.0
		var bz: float = float(t[3]) - 4.0
		var nx: = maxi(1, ceili((bx - ax) / 5.0))
		var nz: = maxi(1, ceili((bz - az) / 5.0))
		for ix in nx + 1:
			for iz in nz + 1:
				_stempel(gew, Vector3(lerpf(ax, bx, float(ix) / nx), y, lerpf(az, bz, float(iz) / nz)), 4.2, 3.0, 16.0)
		for c in [[t[0], t[1]], [t[2], t[1]], [t[0], t[3]], [t[2], t[3]]]:
			stuetz.append(Vector3(c[0], y, c[1]))
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		var m: = Vector3(k[0], k[2], k[1])
		_stempel(gew, m, k[3], 4.0, 30.0)
		stuetz.append(m)
	for s in STAEGE:
		var z0: float = s[2]
		var z1: float = s[3]
		var y0: float = s[4]
		var y1: float = s[5]
		var n: = maxi(1, roundi(absf(z1 - z0)))
		for i in n + 1:
			var f: = float(i) / n
			_stempel(gew, Vector3(s[1], lerpf(y0, y1, f), lerpf(z0, z1, f)), 0.0, 2.2, 70.0)
		stuetz.append(Vector3(s[1], y0, z0))
		stuetz.append(Vector3(s[1], y1, z1))
	for s in STAEGE_X:
		var xa: float = s[2]
		var xb: float = s[3]
		var ya: float = s[4]
		var yb: float = s[5]
		var n2: = maxi(1, roundi(absf(xb - xa)))
		for i in n2 + 1:
			var f2: = float(i) / n2
			_stempel(gew, Vector3(lerpf(xa, xb, f2), lerpf(ya, yb, f2), s[1]), 0.0, 2.2, 70.0)
		stuetz.append(Vector3(xa, ya, s[1]))
		stuetz.append(Vector3(xb, yb, s[1]))
	# Dazwischen weich zwischen allen Stützpunkten, grob gerechnet
	const G: = 5
	var bx: = NX / G + 2
	var grob: = PackedFloat32Array()
	for j in NZ / G + 2:
		for i in bx:
			var p: = Vector2(X0 + i * G, Z0 + j * G)
			var sm: = 0.0
			var g: = 0.0
			for k in stuetz:
				var q: = 1.0 / (pow(p.distance_squared_to(Vector2(k.x, k.z)) + 20.0, 1.5))
				sm += k.y * q
				g += q
			grob.append(sm / g)
	for j in NZ:
		var fz: = float(j % G) / G
		for i in NX:
			var fx: = float(i % G) / G
			var c: = (j / G) * bx + i / G
			var y: = lerpf(lerpf(grob[c], grob[c + 1], fx), lerpf(grob[c + bx], grob[c + bx + 1], fx), fz)
			var z: = j * NX + i
			_d[z] = (_d[z] + y * 0.04) / (gew[z] + 0.04)
	_steig_eben()
	_steig_eben_x()
	_gang_eben()

# Unter dem Gang zum Mondscheingarten bleibt der Fels flach, damit das Bergmodell den Gang nicht
# verschließt (die Mündung liegt bei (0, 0, -7), der Gang führt nach -z in den Berg).
static func _gang_eben():
	for r in GANG:
		for j in range(maxi(0, floori(float(r[1]) - Z0)), mini(NZ - 1, ceili(float(r[3]) - Z0)) + 1):
			for i in range(maxi(0, floori(float(r[0]) - X0)), mini(NX - 1, ceili(float(r[2]) - X0)) + 1):
				var c: = j * NX + i
				_d[c] = minf(_d[c], 0.0)

static func _im_gang(x: float, z: float, rand: = 0.0) -> bool:
	for r in GANG:
		if x >= float(r[0]) - rand and x <= float(r[2]) + rand and z >= float(r[1]) - rand and z <= float(r[3]) + rand:
			return true
	return false

# Unter den Treppen (x-Richtung) liegt das Höhenfeld genau auf der Treppenlinie
static func _steig_eben_x():
	for s in STAEGE_X:
		var sz: float = s[1]
		var xa: float = s[2]
		var xb: float = s[3]
		var ya: float = s[4]
		var yb: float = s[5]
		var halb: float = float(s[0]) / 2.0
		for j in range(maxi(0, floori(sz - halb - 5.0 - Z0)), mini(NZ - 1, ceili(sz + halb + 5.0 - Z0)) + 1):
			var z: float = Z0 + j
			var fz: float = 1.0 - smoothstep(halb, halb + 5.0, absf(z - sz))
			for i in range(maxi(0, floori(xa - 5.0 - X0)), mini(NX - 1, ceili(xb + 5.0 - X0)) + 1):
				var x: float = X0 + i
				var fx: float = smoothstep(xa - 5.0, xa + 0.5, x) * (1.0 - smoothstep(xb - 0.5, xb + 5.0, x))
				var lin: float = lerpf(ya, yb, clampf((x - xa) / (xb - xa), 0.0, 1.0))
				var k: float = fx * fz
				if k > 0.0:
					var c: = j * NX + i
					_d[c] = lerpf(_d[c], lin, k)

# Unter den Treppen liegt das Höhenfeld genau auf der Treppenlinie, damit der Fels nicht durch die Stufen stößt
static func _steig_eben():
	for s in STAEGE:
		var sx: float = s[1]
		var z0: float = s[2]
		var z1: float = s[3]
		var y0: float = s[4]
		var y1: float = s[5]
		var halb: float = float(s[0]) / 2.0
		for j in range(maxi(0, floori(z0 - 5.0 - Z0)), mini(NZ - 1, ceili(z1 + 5.0 - Z0)) + 1):
			var z: float = Z0 + j
			var fz: float = smoothstep(z0 - 5.0, z0 + 0.5, z) * (1.0 - smoothstep(z1 - 0.5, z1 + 5.0, z))
			var lin: float = lerpf(y0, y1, clampf((z - z0) / (z1 - z0), 0.0, 1.0))
			for i in range(maxi(0, floori(sx - halb - 5.0 - X0)), mini(NX - 1, ceili(sx + halb + 5.0 - X0)) + 1):
				var fx: float = 1.0 - smoothstep(halb, halb + 5.0, absf(X0 + i - sx))
				var k: float = fx * fz
				if k > 0.0:
					var c: = j * NX + i
					_d[c] = lerpf(_d[c], lin, k)

static func _stempel(gew: PackedFloat32Array, p: Vector3, r: float, sigma: float, stark: float):
	var weit: = r + sigma * 3.0
	for j in range(maxi(0, ceili(p.z - weit - Z0)), mini(NZ - 1, floori(p.z + weit - Z0)) + 1):
		for i in range(maxi(0, ceili(p.x - weit - X0)), mini(NX - 1, floori(p.x + weit - X0)) + 1):
			var d: = maxf(0.0, Vector2(X0 + i - p.x, Z0 + j - p.z).length() - r)
			if d < weit - r:
				var g: = stark * exp(-d * d / (2.0 * sigma * sigma))
				gew[j * NX + i] += g
				_d[j * NX + i] += g * p.y

static func _belegen():
	_art.resize(NX * NZ)
	_art.fill(FREI)
	for t in TERRASSEN:
		var wert: = PLATZ if String(t[6]) != "" else ZONE
		for j in range(maxi(0, ceili(float(t[1]) - Z0)), mini(NZ - 1, floori(float(t[3]) - Z0)) + 1):
			for i in range(maxi(0, ceili(float(t[0]) - X0)), mini(NX - 1, floori(float(t[2]) - X0)) + 1):
				if _drinnen(X0 + i, Z0 + j, t):
					_art[j * NX + i] = wert
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		_kreis(Vector3(k[0], 0, k[1]), k[3], PLATZ if String(k[4]) != "" else ZONE)
	for s in STAEGE:
		for z in range(int(s[2]), int(s[3]) + 1):
			_kreis(Vector3(s[1], 0, z), float(s[0]) / 2.0, WEG)
	for s in STAEGE_X:
		for x in range(int(s[2]), int(s[3]) + 1):
			_kreis(Vector3(x, 0, s[1]), float(s[0]) / 2.0, WEG)
	for t in TERRASSEN:
		if String(t[6]) == "":
			for j in range(maxi(0, ceili(float(t[1]) - Z0)), mini(NZ - 1, floori(float(t[3]) - Z0)) + 1):
				for i in range(maxi(0, ceili(float(t[0]) - X0)), mini(NX - 1, floori(float(t[2]) - X0)) + 1):
					if _drinnen(X0 + i, Z0 + j, t):
						_art[j * NX + i] = ZONE
	for s in STAEGE:
		for z in range(int(s[2]), int(s[3]) + 1):
			_kreis(Vector3(s[1], 0, z), float(s[0]) / 2.0, WEG)
	for s in STAEGE_X:
		for x in range(int(s[2]), int(s[3]) + 1):
			_kreis(Vector3(x, 0, s[1]), float(s[0]) / 2.0, WEG)
	# Gang zum Mondscheingarten: Fels freihalten (die Terrasse am Fuß bleibt PLATZ)
	for r in GANG:
		for j in range(maxi(0, floori(float(r[1]) - Z0)), mini(NZ - 1, ceili(float(r[3]) - Z0)) + 1):
			for i in range(maxi(0, floori(float(r[0]) - X0)), mini(NX - 1, ceili(float(r[2]) - X0)) + 1):
				var c: = j * NX + i
				if _art[c] == FREI:
					_art[c] = ZONE

# Felsgrate zwischen den Absätzen, außerhalb von Treppen und Plätzen
static func _kanten():
	for k in KANTEN:
		var z0: float = k[0]
		var z1: float = k[1]
		var hoch: float = k[2]
		var rand: float = k[3] if k.size() > 3 else 0.0
		for j in range(maxi(0, floori(z0 - 2.0 - Z0)), mini(NZ - 1, ceili(z1 + 2.0 - Z0)) + 1):
			var z: float = Z0 + j
			var f: float = smoothstep(z0 - 0.5, z0 + 1.5, z) * (1.0 - smoothstep(z1 - 1.5, z1 + 0.5, z))
			if f <= 0.0:
				continue
			for i in NX:
				var c: = j * NX + i
				if _art[c] != FREI:
					continue
				var x: float = X0 + i
				# Treppen bekommen einen Felsenkorridor, damit der Grat nicht in die Stufen ragt.
				var treppe: = false
				for s in STAEGE:
					if z >= float(s[2]) - 0.5 and z <= float(s[3]) + 0.5 and absf(x - float(s[1])) <= float(s[0]) / 2.0 + 2.0:
						treppe = true
						break
				if not treppe:
					for s in STAEGE_X:
						if x >= float(s[2]) - 0.5 and x <= float(s[3]) + 0.5 and absf(z - float(s[1])) <= float(s[0]) / 2.0 + 2.0:
							treppe = true
							break
				if treppe:
					continue
				var h: float = hoch + sin(x * 0.23) * 1.0 + sin(x * 0.61 + z0) * 0.4
				if rand > 0.0:
					h += smoothstep(38.0, 58.0, absf(x)) * rand
				_d[c] = lerpf(_d[c], maxf(_d[c], h), f)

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
	m.set_shader_parameter("gras_ton", Vector3(0.66, 0.55, 0.3))
	m.set_shader_parameter("stein_ton", Vector3(0.74, 0.66, 0.56))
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
	r.seed = 6023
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
		rel = minf(rel, -0.14 + maxf(0.0, d - 1.7) * 0.9)
		p.y = feld(p.x, p.z) + rel
		v[i] = p
		# Trampelerde neben Wegen und auf den Terrassenrändern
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

static func _rand(t: Array) -> PackedVector2Array:
	# Umriss eines gerundeten Rechtecks, im Uhrzeigersinn
	var x0: float = t[0]
	var z0: float = t[1]
	var x1: float = t[2]
	var z1: float = t[3]
	var r: float = t[5]
	var out: = PackedVector2Array()
	var ecken: = [[Vector2(x1 - r, z0 + r), -PI / 2.0], [Vector2(x1 - r, z1 - r), 0.0], [Vector2(x0 + r, z1 - r), PI / 2.0], [Vector2(x0 + r, z0 + r), PI]]
	for e in ecken:
		var c: Vector2 = e[0]
		var a0: float = e[1]
		for i in 6:
			var a: = a0 + (PI / 2.0) * i / 5.0
			out.append(c + Vector2(cos(a), sin(a)) * r)
	return out

static func _pflaster(w: World):
	for t in TERRASSEN:
		if String(t[6]) != "":
			_flaeche(w, t)
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		if String(k[4]) != "":
			_scheibe(w, Vector3(k[0], 0, k[1]), k[3], k[4])

static func _flaeche(w: World, t: Array):
	var rand: = _rand(t)
	var m: = Vector2((float(t[0]) + float(t[2])) / 2.0, (float(t[1]) + float(t[3])) / 2.0)
	var r: = maxf(float(t[2]) - float(t[0]), float(t[3]) - float(t[1])) / 2.0
	var ringe: = maxi(1, ceili(r / 2.4))
	var v: = PackedVector3Array([Vector3(m.x, feld(m.x, m.y) + 0.07, m.y)])
	var idx: = PackedInt32Array()
	var S: = rand.size()
	for k in ringe + 1:
		var f: = minf(1.0, float(k + 1) / ringe)
		for i in S:
			var q2: = m + (rand[i] - m) * f
			q2.x += sin(q2.x * 0.21 + q2.y * 0.17) * 0.35 * f
			q2.y += cos(q2.y * 0.19 + q2.x * 0.13) * 0.35 * f
			var q: = Vector3(q2.x, feld(q2.x, q2.y) + (0.07 if k < ringe else -0.7), q2.y)
			v.append(q)
			var j: = (i + 1) % S
			if k == 0:
				idx.append_array([0, 1 + j, 1 + i])
			else:
				var o: = 1 + (k - 1) * S
				idx.append_array([o + i, o + j, o + S + i, o + j, o + S + j, o + S + i])
	_platte(w, v, idx, String(t[6]))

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


# ---------------------------------------------------------------- Treppen

# Seitliche Torflanken: schließen die Lücke zwischen Tor und Felsgrat am Treppenkorridor.
static func _torflanken(w: World, pos: Vector3, halb: float, aussen: float, h: float, mat: String):
	var laenge: = aussen - halb + 0.4
	for s in [-1.0, 1.0]:
		var mitte: = pos + Vector3(s * (halb + laenge / 2.0 - 0.2), h / 2.0, 0.7)
		w.box(mitte, Vector3(laenge, h, 2.4), mat)

static func _steige(w: World):
	for s in STAEGE:
		var x: float = s[1]
		var z0: float = s[2]
		var z1: float = s[3]
		var y0: float = s[4]
		var y1: float = s[5]
		var br: float = s[0]
		var a: = Vector3(x, y0 + 0.03, z0 + 0.2)
		var b: = Vector3(x, y1 + 0.05, z1 - 0.2)
		w.stairs(a, b, br - 0.8, "stone")
		for sd in [-1.0, 1.0]:
			w.rail(Vector3(x + sd * (br / 2.0 - 0.4), y0, a.z), Vector3(x + sd * (br / 2.0 - 0.4), y1 + 0.05, b.z))
		# Stufenlaternen am Fuß und am Kopf
		for e in [[x - br / 2.0 + 0.6, y0, a.z + 1.2], [x + br / 2.0 - 0.6, y0, a.z + 1.2], [x - br / 2.0 + 0.6, y1, b.z + 0.6], [x + br / 2.0 - 0.6, y1, b.z + 0.6]]:
			if e[1] >= 0.0:
				w.hw("post_lantern", Vector3(e[0], e[1], e[2]), 0.0, 1.0, 0.15)
	for s in STAEGE_X:
		var sz: float = s[1]
		var xa: float = s[2]
		var xb: float = s[3]
		var ya: float = s[4]
		var yb: float = s[5]
		var brx: float = s[0]
		var a: = Vector3(xa + 0.2, ya + 0.03, sz)
		var b: = Vector3(xb - 0.2, yb + 0.05, sz)
		w.stairs(a, b, brx - 0.8, "stone")
		for sd in [-1.0, 1.0]:
			w.rail(Vector3(a.x, ya, sz + sd * (brx / 2.0 - 0.4)), Vector3(b.x, yb + 0.05, sz + sd * (brx / 2.0 - 0.4)))
		for e in [[a.x + 1.2, ya, sz - brx / 2.0 + 0.6], [a.x + 1.2, ya, sz + brx / 2.0 - 0.6], [b.x - 0.6, yb, sz - brx / 2.0 + 0.6], [b.x - 0.6, yb, sz + brx / 2.0 - 0.6]]:
			if e[1] >= 0.0:
				w.hw("post_lantern", Vector3(e[0], e[1], e[2]), 0.0, 1.0, 0.15)


# ---------------------------------------------------------------- Szenenhilfen

static func _torii(w: World, pos: Vector3, yaw: float, s: = 1.0):
	var b = Basis(Vector3.UP, yaw)
	for x in [-2.4, 2.4]:
		w.box(pos + b * Vector3(x * s, 2.4 * s, 0), Vector3(0.45, 4.8, 0.45) * s, "wood", Vector3(0, yaw, 0))
	w.deco_box(pos + Vector3(0, 4.9 * s, 0), Vector3(6.6, 0.4, 0.7) * s, "wood", Vector3(0, yaw, 0))
	w.deco_box(pos + Vector3(0, 4.1 * s, 0), Vector3(5.4, 0.26, 0.4) * s, "wood", Vector3(0, yaw, 0))
	for k in 5:
		var f = w.deco_box(pos + b * Vector3((-1.6 + k * 0.8) * s, 3.6 * s, 0), Vector3(0.14, 0.7, 0.02) * s, "wood", Vector3(0, yaw, w.rf(-0.15, 0.15)))
		f.get_child(0).material_override = Lib.named("cloth_white" if k % 2 == 0 else "cloth_red")

# Gebetsfahnen zwischen zwei Punkten, Höhe über dem Boden
static func fahnen(w: World, x0: float, z0: float, x1: float, z1: float, hoch: float):
	var a = ort(x0, z0, hoch)
	var b = ort(x1, z1, hoch)
	var d = b - a
	var n = int(d.length() / 0.8)
	for p in [Vector3(x0, 0, z0), Vector3(x1, 0, z1)]:
		var g = ort(p.x, p.z)
		w.deco_box(Vector3(g.x, g.y + (hoch - 0.2) / 2.0, g.z), Vector3(0.14, hoch + 0.4, 0.14), "wood")
	for i in n:
		var t = (i + 0.5) / n
		var p = a + d * t + Vector3(0, -sin(t * PI) * 0.7, 0)
		var f = w.deco_box(p, Vector3(0.3, 0.42, 0.02), "wood", Vector3(0, atan2(d.x, d.z) + PI / 2, w.rf(-0.25, 0.25)))
		f.get_child(0).material_override = Lib.named(["cloth_red", "cloth_white", "cloth_blue", "leather", "cloth"][i % 5])

static func _wolken(w: World, c: Vector3):
	var q = QuadMesh.new()
	q.size = Vector2(1, 1)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Lib.tex("smoke.png")
	m.albedo_color = Color(1.0, 0.82, 0.7, 0.55)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.disable_fog = true
	q.material = m
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = 520
	for i in 520:
		var a = w.rf(0, TAU)
		var d = sqrt(w.rf(0, 1)) * 300.0
		var s = w.rf(18, 42)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s * 0.45, s)), c + Vector3(sin(a) * d, w.rf(-18, -11), cos(a) * d)))
	var n = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.deco.add_child(n)
	var sea = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(1100, 1100)
	sea.mesh = pm
	var sm = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.62, 0.5, 0.5)
	sm.albedo_texture = Lib.tex("noise.jpg")
	sm.uv1_scale = Vector3.ONE * 8.0
	sea.material_override = sm
	w.deco.add_child(sea)
	sea.position = c + Vector3(0, -21, 0)


# ---------------------------------------------------------------- Saum: Randsteine, Zirben, Schneewehen

static func _nahe_steg(x: float, z: float, rand: = 5.0) -> bool:
	for s in STAEGE:
		if absf(x - float(s[1])) < float(s[0]) / 2.0 + rand and z > float(s[2]) - rand and z < float(s[3]) + rand:
			return true
	for s in STAEGE_X:
		if absf(z - float(s[1])) < float(s[0]) / 2.0 + rand and x > float(s[2]) - rand and x < float(s[3]) + rand:
			return true
	return false

static func _saum(w: World):
	var r: = RandomNumberGenerator.new()
	r.seed = 7719
	# Felsbrocken und Latschen am Rand jeder Terrasse, damit keine Kante gerade wirkt
	for t in TERRASSEN:
		if String(t[6]) == "":
			continue
		var rand: = _rand(t)
		var m: = Vector2((float(t[0]) + float(t[2])) / 2.0, (float(t[1]) + float(t[3])) / 2.0)
		for p in rand:
			var q: = m + (p - m) * (r.randf_range(0.9, 0.97))
			if _nahe_steg(q.x, q.y, 6.0) or _im_gang(q.x, q.y, 2.0) or art(q.x, q.y) != PLATZ:
				continue
			var z: = r.randf()
			if z < 0.4:
				w.prop("rock%d" % (r.randi() % 4), ort(q.x, q.y, -0.15), r.randf_range(0, TAU), Vector3(r.randf_range(0.5, 1.2), r.randf_range(0.5, 1.5), r.randf_range(0.5, 1.1)), false, {"stone": "rock_snow"})
			elif z < 0.62:
				w.plant("v_gipfel_latsche%d" % (1 + r.randi() % 3), ort(q.x, q.y, -0.04), r.randf_range(0.7, 1.3), r.randf_range(0, TAU))
			elif z < 0.72:
				w.hw("gravemarker_A" if r.randf() < 0.5 else "shrine", ort(q.x, q.y, -0.06), r.randf_range(0, TAU), r.randf_range(0.8, 1.0), 0.4)
	# Zirben auf den Graten und in den Falten
	var gesetzt: = 0
	for i in 520:
		var x: = r.randf_range(-98, 98)
		var z: = r.randf_range(-34, 316)
		if art(x, z) != FREI or _nahe_steg(x, z, 9.0):
			continue
		if _h[_zelle(x, z)] < -80.0:
			continue
		var y: float = _h[_zelle(x, z)]
		if y > 46.0 or y < -8.0:
			continue
		if gesetzt >= 120:
			break
		gesetzt += 1
		w.plant("v_gipfel_zirbe%d" % (1 + r.randi() % 2), Vector3(x, y - 0.2, z), r.randf_range(0.8, 1.4), r.randf_range(0, TAU), 0.32)
	# Wacholder und Grasbüschel am Fuß der Terrassenränder
	for i in 760:
		var x: = r.randf_range(-100, 100)
		var z: = r.randf_range(-36, 318)
		if art(x, z) != FREI:
			continue
		var c: = _zelle(x, z)
		if _h[c] < -80.0 or _wer[c] < 0:
			continue
		var d: float = _weit[c]
		if d < 2.0 or d > 9.0:
			continue
		w.nature(["Bush_Common", "Grass_Wispy_Tall", "Pebble_Round_1"][i % 3], Vector3(x, _h[c] - 0.06, z), r.randf_range(0.7, 1.3))


# ---------------------------------------------------------------- Orte

static func _orte(w: World):
	# ---- Fuß des Sonnensteigs (0 m)
	w.spawn("p_start", ort(0, -2.5, 0.1), 0.0)
	w.bonfire("p_fuss", ort(5, 2), "Fuß des Sonnensteigs")
	_torii(w, ort(-10.5, 25.5), 0.0)
	fahnen(w, -18, 10, 6, 20, 4.4)
	fahnen(w, 8, -4, 19, 14, 4.2)
	w.ruin(ort(13, 20), 9, 8, [["haus", 0, 0, 1.3]])
	w.stall(ort(-16, 6), PI / 2, "leather")
	w.brazier(ort(-15, 24))
	for p in [Vector2(-18, -5), Vector2(18, -4), Vector2(-19, 17)]:
		w.nature("Pine_%d" % [1, 3, 5][int(abs(p.x)) % 3], ort(p.x, p.y, -0.1), w.rf(0.8, 1.1), -100.0, 0.5)
	w.enemy("hollow", ort(-10, 23, 0.1), PI)
	w.lantern(ort(-6, 12), Color(1.0, 0.7, 0.38), 1.8)
	w.lantern(ort(9, 15), Color(1.0, 0.7, 0.38), 1.8)
	w.litter(-22, -10, 22, 29, 0.0, 150, "snow", [Rect2(-14, -10, 28, 20)])
	w.hint(ort(0, 7), 5.0, "Der Steig führt vier Absätze hinauf: Pilgerpfad, Kloster, Sternwarte, Gipfel.")

	# ---- Pilgerpfad (6 m)
	w.bonfire("p_rast", ort(-8, 47), "Rast am Pilgerpfad")
	for i in 9:
		var x: = -40.0 + i * 8.0
		var z: = 68.8 if i % 2 == 0 else 44.6
		w.hw("shrine" if i % 3 == 0 else "gravemarker_A", ort(x, z, -0.06), PI if i % 2 == 0 else 0.0, 1.0, 0.6)
		var lz: = 56.5 + sin(i) * 5.5
		w.hw("lantern_standing", ort(x + 3, lz, -0.06), 0.0, 1.2, 0.3)
		if i % 2 == 0:
			w.glow(ort(x + 3, lz, 1.75), Color(1.0, 0.7, 0.35), 1.2, 7.0)
	for q in [Vector2(-30, 58), Vector2(-4, 61), Vector2(12, 50), Vector2(-42, 68), Vector2(28, 46)]:
		for k in 3:
			w.prop("rock%d" % k, ort(q.x + k * 2.0, q.y + (k % 2) * 1.6, -0.15), w.rf(0, TAU), Vector3(1.4, w.rf(1.6, 2.8), 1.4), true, {"stone": "rock_snow"})
	fahnen(w, -34, 46, -20, 67, 4.5)
	fahnen(w, -2, 44, 16, 66, 4.5)
	w.ruin(ort(-40, 53), 10, 9, [["gut", 0, 0, 1.15]])
	w.prop("pillar_broken", ort(-46, 63, -0.2), 0.4, Vector3.ONE * 1.2, true)
	w.hw("shrine_candles", ort(-45.5, 68.5, -0.06), -PI / 2, 1.1, 0.7)
	w.enemy("moench", ort(-24, 62, 0.1), PI / 2)
	w.enemy("moench", ort(2, 52, 0.1), -PI / 2)
	w.enemy("jaeger", ort(28, 64, 0.1), -PI / 2)
	w.enemy("hollow", ort(14, 62, 0.1), PI)
	w.enemy("dog", ort(-32, 66, 0.1), PI / 2)
	w.item("p_glut1", ort(-45, 68.5), "glut", 2, "Glutsteine x2")
	w.item("p_knives", ort(31, 45.5), "knives", 6, "Wurfmesser x6")
	w.lantern(ort(-18, 44), Color(1.0, 0.7, 0.38), 1.8)
	w.lantern(ort(8, 66), Color(1.0, 0.7, 0.38), 1.8)
	w.lantern(ort(30, 58), Color(1.0, 0.7, 0.38), 1.8)
	w.litter(-50, 40, 43, 74, 6.0, 320, "snow", [Rect2(-16, 38, 12, 8), Rect2(17, 69, 12, 8)])
	# Der Pilgerstein und die Winde am westlichen Ende
	w.tablet(ort(-4, 45.5), PI, "Pilgerstein", ["Das Klostertor öffnet sich nur dem, der zuerst den weiten Weg geht.", "Die Winde steht am westlichen Ende, bei der verfallenen Klause."])
	w.lever("gi_kloster", ort(-44, 48.5), "Eine Glocke antwortet von oben. Das Klostertor schwingt auf.", "Pilgerwinde drehen", "winde", ["p_kloster", "p_zwillinge"])
	w.hint(ort(10, 58), 6.0, "Oben im Norden liegt das Kloster. Sein Tor ist von innen verriegelt.")
	w.hw("post_lantern", ort(-47, 51, -0.06), 0.0, 1.1, 0.25)
	w.glow(ort(-47, 51, 2.1), Color(1.0, 0.72, 0.4), 1.5, 9.0)

	# ---- Kloster über den Wolken (12 m)
	w.bonfire("p_kloster", ort(16, 92), "Kloster über den Wolken")
	for h in [[-44, 100, -34, 116, 7.0, [[ "haus", "gut" ]]], [-44, 122, -30, 134, 9.0, [[ "gut" ], [ "huette", "turm" ]]], [32, 100, 44, 114, 6.5, [[ "huette", "gut" ], [ "haus", "turm" ]]], [30, 122, 44, 136, 8.5, [[ "haus", "huette" ], [ "gut", "turm" ]]]]:
		w.haus(h[0], h[1], h[2], h[3], h[4], "e" if h[0] < 0 else "w", h[5], 12.0)
	# Kreuzgang
	for i in 7:
		for x in [-18.0, 18.0]:
			w.prop("pillar", ort(x, 100 + i * 5.0, -0.15), 0.0, Vector3(0.7, 0.6, 0.7), true)
			w.deco_box(ort(x, 102.5 + i * 5.0, 4.3), Vector3(1.0, 0.5, 5.0), "stone")
	w.prop("fountain", ort(0, 115, -0.05), 0.0, Vector3.ONE * 0.9, true)
	w.prop("statue_angel", ort(0, 115, 1.25), PI, Vector3.ONE * 0.8)
	w.prop("bell", ort(-26, 108, 2.5), 0.0, Vector3.ONE * 0.9)
	for x in [-28.5, -23.5]:
		w.box(ort(x, 108, 2.7), Vector3(0.5, 5.6, 0.5), "wood")
	w.deco_box(ort(-26, 108, 5.6), Vector3(6, 0.5, 0.6), "wood")
	for i in 5:
		for x in [-8.0, 8.0]:
			w.bench(ort(x, 124 + i * 2.4), 0.0, 1.0)
	w.hw("shrine_candles", ort(12, 137, -0.05), PI, 1.3, 1.0)
	w.dungeon("table_long_decorated_A", ort(-26, 126), PI / 2, 0.7, 1.0)
	w.edge_dress(-46, 86, 46, 140, 12, 4.5, ["barrel_large", "crates_stacked", "box_stacked", "trunk_medium_A"], [Rect2(16, 82, 14, 10), Rect2(-8, 131, 16, 10), Rect2(42, 105, 6, 10), Rect2(-46, 84, 10, 16)])
	fahnen(w, -18, 100, 18, 100, 4.6)
	fahnen(w, -18, 130, 18, 130, 4.6)
	for p in [Vector2(-4, 90), Vector2(-40, 92), Vector2(40, 92), Vector2(-7, 136), Vector2(7, 136)]:
		w.brazier(ort(p.x, p.y))
	w.enemy("moench", ort(-10, 120, 0.1), PI)
	w.enemy("moench", ort(26, 118, 0.1), -PI / 2)
	w.enemy("priest", ort(-30, 118, 0.1), PI / 2)
	w.enemy("spear", ort(-24, 94, 0.1), PI / 2)
	w.enemy("jaeger", ort(40, 119, 0.1), -PI / 2)
	w.npc("anselm", ort(34, 90), -0.8)
	w.item("p_tropfen", ort(-42, 119), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.chest("p_kammer", ort(-38, 137), PI, "glut", 4, "Glutsteine x4")
	w.lantern(ort(10, 96), Color(1.0, 0.72, 0.4), 1.9)
	w.lantern(ort(-12, 112), Color(1.0, 0.72, 0.4), 1.9)
	w.lantern(ort(8, 132), Color(1.0, 0.72, 0.4), 1.9)
	w.litter(-45, 84, 45, 142, 12.0, 300, "snow", [Rect2(17, 82, 10, 8), Rect2(-5, 139, 10, 6)])

	# ---- Sternwarte (18 m)
	var o = Vector3(-22, 18, 174)
	for i in 16:
		var a = i * TAU / 16
		if abs(angle_difference(a, PI / 2)) < 0.5:
			continue
		var d = Vector3(sin(a), 0, cos(a))
		w.box(o + d * 9.0 + Vector3(0, 2.6, 0), Vector3(3.7, 5.2, 0.8), "brick", Vector3(0, a, 0))
		for k in 5:
			var t = k / 5.0 * 1.25
			if i % 4 != 1:
				w.deco_box(o + d * (9.0 * cos(t)) + Vector3(0, 5.4 + 9.0 * sin(t) * 0.7, 0), Vector3(3.6 * cos(t) + 0.2, 0.25, 2.2), "stone_dark", Vector3(t * 0.75, a, 0))
	w.box(o + Vector3(0, 0.7, 0), Vector3(2.2, 1.4, 2.2), "stone")
	for k in 3:
		var t = TorusMesh.new()
		t.inner_radius = 2.2 + k * 0.5
		t.outer_radius = 2.35 + k * 0.5
		var mi = MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = Lib.named("bronze")
		w.deco.add_child(mi)
		mi.position = o + Vector3(0, 4.0, 0)
		mi.rotation = Vector3(0.5 + k * 0.9, k * 1.1, k * 0.4)
	w.deco_box(o + Vector3(1.5, 4.6, -1.0), Vector3(0.7, 0.7, 6.5), "iron", Vector3(-0.55, 0.7, 0))
	w.glow(o + Vector3(0, 4.0, 0), Color(0.7, 0.8, 1.0), 2.0, 12.0)
	w.dungeon("shelves", o + Vector3(-7.6, 1.5, 0), PI / 2, 0.8)
	w.dungeon("shelf_large", o + Vector3(-4, 1.2, 7.0), PI, 0.7)
	w.dungeon("table_long_decorated_A", o + Vector3(-3, -0.05, -5), 0.6, 0.6, 0.9)
	w.npc("astrid", ort(-17, 172), PI / 2)
	for i in 12:
		var a = i * TAU / 12
		var px: float = 18.0 + sin(a) * 11.0
		var pz: float = 174.0 + cos(a) * 11.0
		w.prop("pillar_broken" if i % 3 == 0 else "pillar", ort(px, pz, -0.15), 0.0, Vector3.ONE * 0.8, true)
	w.enemy("frostwaechter", ort(18, 176, 0.1), PI)
	w.chest("p_scherbe", ort(34, 190), -PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.item("p_runes1", ort(-34, 190), "runes", 5200, "Verlorene Seele (5200 Runen)")
	for p in [Vector2(-7, 158), Vector2(7, 158), Vector2(-7, 190), Vector2(7, 190)]:
		w.brazier(ort(p.x, p.y), Color(0.7, 0.8, 1.0))
	fahnen(w, -6, 160, 30, 187, 4.6)
	for p in [Vector2(-30, 160), Vector2(28, 160), Vector2(-32, 186), Vector2(30, 182)]:
		w.hw("post_lantern", ort(p.x, p.y, -0.06), 0.0, 1.1, 0.2)
		w.glow(ort(p.x, p.y, 2.1), Color(1.0, 0.74, 0.42), 1.4, 8.0)
	w.litter(-39, 153, 39, 195, 18.0, 260, "snow", [Rect2(-6, 139, 12, 16), Rect2(-6, 193, 12, 5), Rect2(-40, 152, 10, 10), Rect2(30, 186, 10, 10)])
	# Der Sonnenaltar auf der Ostseite: ein bronzener Sonnenring über dem Plateau, von überall zu sehen
	var alt = ort(26, 170)
	for k in 5:
		w.prop("pillar", alt + Vector3(sin(k * TAU / 5), 0, cos(k * TAU / 5)) * 4.2, k * TAU / 5, Vector3.ONE * 0.9, true)
		w.brazier(alt + Vector3(sin(k * TAU / 5 + 0.6), 0, cos(k * TAU / 5 + 0.6)) * 5.6)
	var sonne = TorusMesh.new()
	sonne.inner_radius = 2.0
	sonne.outer_radius = 2.5
	var smi = MeshInstance3D.new()
	smi.mesh = sonne
	smi.material_override = Lib.named("bronze")
	w.deco.add_child(smi)
	smi.position = alt + Vector3(0, 6.4, 0)
	smi.rotation = Vector3(PI / 2.0, 0, 0.2)
	w.glow(alt + Vector3(0, 6.4, 0), Color(1.0, 0.78, 0.42), 2.4, 15.0)

	# ---- Wege: Klostertor, Sternpforte, Himmelsuhr
	var b1 = ["p_kloster", "p_zwillinge"]
	w.barrier("gi_kloster", Vector3(22.5, 6.0, 73.8), 0.0, 8.4, 5.0, "holz", b1)
	_torflanken(w, Vector3(22.5, 6.0, 73.8), 4.2, 10.5, 5.0, "wood")
	w.locked_hint("gi_kloster", Vector3(22.5, 6.0, 72.2), "Klostertor untersuchen", "Von innen verriegelt. Pilger läuteten die Winde am westlichen Ende des Pfades.", b1)
	var b2 = ["p_zwillinge"]
	w.barrier("gi_stern", Vector3(0, 12.0, 141.6), 0.0, 8.8, 5.0, "stein", b2)
	_torflanken(w, Vector3(0, 12.0, 141.6), 4.4, 8.0, 5.0, "stone_dark")
	w.keyhole("gi_stern", "stern", Vector3(0, 12.0, 140.2), "Ein Schloss in Form eines Sterns. Die Mönche verwahrten den Schlüssel im Nordwesten des Klosters, hinter dem großen Haus.", "Der Sternschlüssel dreht sich. Die Pforte zur Sternwarte versinkt.", b2)
	w.key_item("stern", ort(-43.5, 138), "Sternschlüssel", "Ein kalter Schlüssel in Form eines Sterns. Er passt zur Pforte der Sternwarte.")
	w.barrier("gi_uhr", Vector3(0, 18.0, 195.8), 0.0, 10.0, 6.0, "gitter", b2)
	_torflanken(w, Vector3(0, 18.0, 195.8), 5.0, 9.0, 6.0, "stone_dark")
	w.lever("gi_uhr", ort(-27.5, 171), "Die Himmelsuhr rückt eine Stunde vor. Das Gitter zum Gipfel fährt in den Boden.", "Himmelsuhr drehen", "winde", b2)
	w.locked_hint("gi_uhr", Vector3(0, 18.0, 194.2), "Gipfelgitter untersuchen", "Zahnräder führen unter dem Schnee zur Kuppel der Sternwarte im Westen.", b2)

	# ---- Gipfelarena der Sternwächter (24 m)
	var c: = ARENA
	w.arena(c, 24.0, 204.0, {"mat": "brick", "floor": "cobble_snow", "h": 8.0, "door": 8.0, "deco": "pillar", "torch": Color(0.75, 0.85, 1.0)})
	for i in 4:
		var t = TorusMesh.new()
		t.inner_radius = 5.0 + i * 5.0
		t.outer_radius = 5.25 + i * 5.0
		var mi = MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = Lib.named("bronze")
		w.deco.add_child(mi)
		mi.position = c + Vector3(0, 0.02, 0)
		mi.scale.y = 0.1
	for i in 16:
		var a = i * TAU / 16 + TAU / 32
		if abs(angle_difference(a, PI)) > 0.45:
			var pp: Vector3 = c + Vector3(sin(a), 0, cos(a)) * 28.5
			w.prop("spire_small", Vector3(pp.x, feld(pp.x, pp.z) - 0.5, pp.z), a, Vector3.ONE * 1.3, false, {"stone": "rock_snow"})
	w.fog(Vector3(0, 24, 207), 8.6, "zwillinge", c + Vector3(0, 0.1, 9), c, 23.6)
	if G.flag("boss_zwillinge"):
		w.bonfire("p_zwillinge", ort(0, 241), "Gipfel der Sternwächter")
	w.vista(Vector3(0, 0, 140), 270.0, 320.0, -40.0, "rock_snow", "rock_snow", 38, 50.0)


# ---------------------------------------------------------------- Seitenorte der erweiterten Karte

static func _seitenorte(w: World):
	# ---- Aussichtskuppe (3 m), südwestlich des Fußes
	w.ruin(ort(-48, 17), 8, 7, [["turm", 0, 0, 1.15]])
	w.prop("statue_angel", ort(-45, 13), PI, Vector3.ONE * 0.9, true)
	w.chest("p_kuppe", ort(-50, 8), PI / 2, "glut", 3, "Glutsteine x3")
	w.tablet(ort(-41, 6), PI, "Tafel der Wächter", ["Die Kuppe bewachten einst zwei Brüder. Wer den Steig hinaufgeht, grüßt sie noch heute.", "Von hier sieht man den Sonnenturm über dem Kloster."])
	w.brazier(ort(-40, 16))
	w.lantern(ort(-41, 12), Color(1.0, 0.7, 0.38), 1.8)
	w.lantern(ort(-49, 4), Color(1.0, 0.7, 0.38), 1.8)
	w.enemy("hollow", ort(-46, 18, 0.1), PI)
	w.enemy("dog", ort(-38, 10, 0.1), -PI / 2)
	w.item("p_kuppenglut", ort(-52, 19), "glut", 2, "Glutsteine x2")
	fahnen(w, -54, 2, -36, 20, 4.2)
	w.litter(-55, -3, -35, 25, 3.0, 90, "snow", [Rect2(-32, 5, 12, 10)])

	# ---- Klausensteig (9 m), westlich des Pilgerpfads
	w.ruin(ort(-67, 66), 8, 7, [["huette", 0, 0, 1.0]])
	w.hw("shrine", ort(-62, 50, -0.06), PI, 1.1, 0.7)
	w.chest("p_klausen", ort(-70, 50), 0.0, "glut", 4, "Glutsteine x4")
	w.tablet(ort(-58, 68), PI, "Klausentafel", ["Hier las ein Einsiedler den Pilgern die Zeichen der Sonne.", "Seit die Winde versiegt ist, läutet niemand mehr die Glocke."])
	w.brazier(ort(-60, 53))
	w.lantern(ort(-57, 62), Color(1.0, 0.7, 0.38), 1.8)
	w.enemy("moench", ort(-66, 54, 0.1), PI / 2)
	w.enemy("jaeger", ort(-68, 66, 0.1), -PI / 2)
	w.item("p_klausenglut", ort(-71, 68), "glut", 2, "Glutsteine x2")
	w.litter(-73, 43, -56, 73, 9.0, 110, "snow", [Rect2(-50, 54, 8, 8)])

	# ---- Wolkenhang (15 m), östlich des Klosters
	_torii(w, ort(60, 86), 0.0)
	w.hw("shrine_candles", ort(72, 82, -0.06), -PI / 2, 1.1, 0.8)
	w.chest("p_wolkenhang", ort(80, 84), PI / 2, "runes", 5500, "Verlorene Seele (5500 Runen)")
	w.tablet(ort(74, 92), PI, "Wolkenhang", ["Über dem Kloster liegt eine Wiese, die nur der Wind betritt.", "Die Mönche sammelten hier Sonnentau für ihre Laternen."])
	for q in [Vector2(62, 78), Vector2(66, 92), Vector2(78, 92), Vector2(80, 76)]:
		w.prop("rock%d" % (int(abs(q.x + q.y)) % 4), ort(q.x, q.y, -0.15), w.rf(0, TAU), Vector3(1.2, w.rf(1.2, 2.2), 1.1), true, {"stone": "rock_snow"})
	w.brazier(ort(70, 88))
	w.lantern(ort(64, 84), Color(1.0, 0.7, 0.38), 1.8)
	w.enemy("jaeger", ort(76, 76, 0.1), -PI / 2)
	w.enemy("hollow", ort(64, 90, 0.1), PI)
	w.enemy("dog", ort(78, 90, 0.1), PI)
	w.item("p_wolkenhangglut", ort(82, 76), "glut", 2, "Glutsteine x2")
	w.litter(57, 71, 83, 97, 15.0, 120, "snow", [Rect2(50, 82, 8, 8)])
	fahnen(w, 58, 74, 58, 94, 4.2)

	# ---- Sonnenkanzel (21 m), östlich der Sternwarte
	w.prop("statue_angel", ort(64, 172), PI / 2, Vector3.ONE * 1.1, true)
	w.brazier(ort(64, 176))
	w.brazier(ort(64, 168))
	w.chest("p_kanzel", ort(73, 172), PI / 2, "glut", 4, "Glutsteine x4")
	w.tablet(ort(60, 164), PI, "Kanzeltafel", ["Von dieser Kanzel rufen die Sternwächter die Sonne zurück.", "Drei Treppen weiter oben wartet der höchste Stein des Steigs."])
	w.hw("post_lantern", ort(70, 164, -0.06), 0.0, 1.1, 0.2)
	w.hw("post_lantern", ort(70, 180, -0.06), 0.0, 1.1, 0.2)
	w.glow(ort(70, 164, 2.1), Color(1.0, 0.74, 0.42), 1.4, 8.0)
	w.glow(ort(70, 180, 2.1), Color(1.0, 0.74, 0.42), 1.4, 8.0)
	w.enemy("frostwaechter", ort(68, 170, 0.1), -PI / 2)
	w.enemy("priest", ort(66, 178, 0.1), PI / 2)
	w.item("p_kanzelglut", ort(55, 180), "glut", 2, "Glutsteine x2")
	w.litter(53, 159, 75, 187, 21.0, 110, "snow", [Rect2(52, 168, 8, 8)])

	# ---- Sonnenwarte (27 m), höchster Punkt des Steigs
	w.hw("shrine_candles", ort(65, 208, -0.06), PI, 1.2, 0.9)
	w.hw("lantern_standing", ort(60, 204, -0.06), 0.0, 1.1, 0.25)
	w.hw("lantern_standing", ort(70, 204, -0.06), 0.0, 1.1, 0.25)
	w.glow(ort(65, 206, 2.4), Color(1.0, 0.78, 0.42), 2.0, 12.0)
	w.item("p_sonnenglut", ort(65, 204), "glut", 4, "Glutsteine x4")
	w.tablet(ort(65, 200), 0.0, "Höchster Stein", ["Über den Wolken steht die Zeit still. Die Zwillinge wachen erst oben über der Arena.", "Wer hier steht, sieht das ganze Tal unter sich."])
	w.prop("statue_angel", ort(65, 210), PI, Vector3.ONE * 1.2, true)
	w.brazier(ort(59, 198), Color(1.0, 0.76, 0.42))
	w.brazier(ort(71, 198), Color(1.0, 0.76, 0.42))
	w.enemy("frostwaechter", ort(60, 208, 0.1), PI / 2)
	w.enemy("moench", ort(70, 208, 0.1), -PI / 2)
	w.litter(57, 195, 73, 213, 27.0, 80, "snow", [Rect2(60, 190, 8, 8)])


# ---------------------------------------------------------------- Bewuchs auf dem Fels

static func _bewuchs(w: World):
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var mb: = maske.get_width() - 1
	var r: = RandomNumberGenerator.new()
	r.seed = 3141
	const SORTEN: = ["v_gipfel_gras1", "v_gipfel_gras2", "v_gipfel_gras3", "v_gipfel_blume1", "v_gipfel_blume2", "v_gipfel_latsche1", "v_gipfel_gras2", "v_gipfel_latsche3"]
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
			if p.y > 44.0:
				continue
			var t: = _wer[c] * 3
			var va: = _ecken[_idx[t]]
			var vb: = _ecken[_idx[t + 1]]
			var vc: = _ecken[_idx[t + 2]]
			var q: = Geometry3D.get_triangle_barycentric_coords(p, va, vb, vc)
			var u: = _uv[_idx[t]] * q.x + _uv[_idx[t + 1]] * q.y + _uv[_idx[t + 2]] * q.z
			var gruen: = maske.get_pixel(int(fposmod(u.x, 1.0) * mb), int(fposmod(u.y, 1.0) * mb)).r > 0.45
			var menge: = 3 + dicht if gruen else (1 if r.randf() < 0.18 else 0)
			for g in menge:
				var dx: = r.randf_range(-0.5, 0.5)
				var dz: = r.randf_range(-0.5, 0.5)
				var z: = r.randi() % 100
				var sorte: = z % 3 if z < 58 else (3 + z % 2 if z < 76 else 5 + z % 3)
				var ziel: = fern if g < 3 else nah
				var key: = Vector3i(sorte, floori(p.x / 20.0), floori(p.z / 20.0))
				if not ziel.has(key):
					ziel[key] = []
				var s: = r.randf_range(0.85, 1.4) * (1.0 if sorte < 5 else 0.8)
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
	r.seed = 23
	for i in 32:
		var a: = i * TAU / 32.0 + r.randf_range(-0.08, 0.08)
		var d: = r.randf_range(260.0, 450.0)
		var s: = r.randf_range(12.0, 26.0)
		var oben: = r.randf_range(6.0, 70.0)
		var hoch: = (oben + 190.0) / 5.42
		var mi: = MeshInstance3D.new()
		mi.mesh = netz
		mi.material_override = st
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, hoch, s)), Vector3(sin(a) * d, oben - 2.29 * hoch, 140 + cos(a) * d))
		halter.add_child(mi)
	# Der Sonnenturm als Wahrzeichen: ein goldener Turm auf der höchsten Zacke hinter der Arena
	var g = ort(0, 268)
	w.prop("spire_big", Vector3(g.x, feld(0, 268) - 2.0, g.z), 0.3, Vector3.ONE * 3.0, false, {"stone": "rock_snow"})
	w.prop("spire_big", Vector3(-34, feld(-34, 148) - 3.0, 148), 0.0, Vector3.ONE * 1.8, false, {"stone": "rock_snow"})
	w.prop("spire_big", Vector3(36, feld(36, 248) - 3.0, 248), 0.0, Vector3.ONE * 2.4, false, {"stone": "rock_snow"})
	w.prop("cathedral", Vector3(-120, -14, 330), -0.2, Vector3.ONE * 1.7)
