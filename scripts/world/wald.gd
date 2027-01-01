class_name Wald
# Der Flüsterwald. Der Ablauf ist der alte: Waldrand, Fluss mit der toten Brücke (Holzaxt aus der
# Jagdhütte) und der alten Zugbrücke, Selenes Schrein im Westen, Hirschlichtung im Osten, Siegeltor
# (zwei Lichter), Arena der stillen Klinge. Dazu die stillen Plätze der alten Karte: Hexenring,
# Grotte hinter dem Waldrand, verlassenes Jägerlager (Geheim._wald) und die Riesenwurzeln.
#
# Die Karte reicht jetzt von x -108 bis 111 und z -34 bis 206. Neu sind der Alte Hain im Südosten,
# der Moosgrund im Südwesten, das Windbruch-Hochland (11 m) im Westen, die Totenwacht im Nordwesten,
# der Hirschstein im Osten und der Osthang über der Hirschlichtung (8,5 m). So entstehen mehrere
# Schleifen: Start -> Hain -> Jagdhütte, Grotte -> Moosgrund -> Wurzelgrund, Wurzelgrund -> Windbruch
# -> toter Baum, Schrein -> Totenwacht, Hirschlichtung -> Osthang, Hirschlichtung -> Hirschstein.
#
# Das Gelände besteht aus dem Felsmodell assets/models/felsen: groß gezogen und so gebogen, dass es
# dem Höhenfeld der Wege und Plätze folgt. Der Fluss liegt in einer Senke (Tiefe -1,5 m) und sperrt
# die ganze Breite; hinüber führen nur der tote Baum (Holzaxt) und die alte Zugbrücke (nur vom
# Nordufer). Der Weg steigt vom Fluss zum Schrein (3,6 m), zur Hirschlichtung (4,2 m) und zum
# Windbruch (11 m) an, der Rand ist überall Felswand.
#
# Das Siegeltor steht in einer durchgehenden Felswand von Rand zu Rand (z 124, Lücke nur am Tor).
# Dahinter liegt das Arena-Becken; niemand kann die Wand umgehen. Die alten rechteckigen Dickichte
# mit ihren Sperrkästen sind durch runde, natürliche Baum- und Felsgruppen ersetzt.
#
# WICHTIG für die übrigen Dateien: Die stillen Plätze aus Geheim._wald, Verstecke._wald und
# Areas.WEAPON_CHESTS liegen auf y = 0 und sind hier flache Plätze: Hexenring (62, 48), Grotte
# x -62..-50, z -24..-10, Jägerlager (-38, 70), Alter Hain (65, -2), Wurzelgrund (-60,5, 33,8),
# Totenwacht (-69, 119) und Hirschstein (68, 120). Alles andere liegt höher.

const FELS: = "res://assets/models/felsen/felsen.gltf"

const X0: = -132.0
const Z0: = -40.0
const NX: = 264
const NZ: = 262

# Was auf einer Rasterzelle liegt
enum {FREI, WEG, PLATZ, ZONE, TIEF}

const FLUSS: = [58.0, 66.0]      # z-Bereich des Flusses (Fels sinkt hier ab)
const WASSER: = -0.55
const BETT: = -1.65

# [Breite, Belag, [[x, z, Höhe], ...]]
const WEGE: = {
	"start": [4.6, "gravel", [[0, -7, 0.0], [0, -2, 0.0], [0, 4, 0.0], [0, 10, 0.15], [-2, 16, 0.55]]],
	"sued": [4.4, "gravel", [[-2, 16, 0.55], [2, 26, 0.95], [6, 34, 1.15], [2, 45, 0.75], [0, 54, 0.2], [0, 57.0, 0.0]]],
	"nord": [4.4, "gravel", [[0, 67.0, 0.0], [0, 70, 0.0], [-4, 76, 0.65], [-10, 82, 1.2]]],
	"waldweg": [4.6, "gravel", [[-10, 82, 1.2], [-8, 90, 1.35], [-6, 100, 1.6], [2, 112, 1.8], [0, 120, 0.9], [0, 124, 0.0], [0, 133, 0.08], [0, 139, 0.02]]],
	"hut": [3.6, "gravel", [[6, 34, 1.15], [20, 35.5, 1.0], [34, 37, 0.85], [44, 38, 0.7]]],
	"hexen": [2.8, "gravel", [[44, 38, 0.7], [52, 42, 0.4], [58, 46, 0.1], [62, 48, 0.0]]],
	"wurzel": [3.4, "gravel", [[-2, 16, 0.55], [-12, 22, 0.8], [-26, 27, 1.0], [-38, 31, 0.9], [-49, 34, 0.6], [-52, 44, 0.4], [-50, 57.0, 0.0]]],
	"schrein": [3.8, "gravel", [[-10, 82, 1.2], [-24, 87, 2.0], [-36, 93, 2.9], [-46, 98, 3.6]]],
	"hirsch": [3.6, "gravel", [[2, 112, 1.8], [22, 108, 2.5], [38, 106, 3.3], [48, 108, 4.1]]],
	"grotte": [3.0, "gravel", [[-2, -4, 0.0], [-12, -6, 0.12], [-26, -8, 0.25], [-40, -10, 0.2], [-52, -10, 0.08], [-56, -9.6, 0.02]]],
	"lager": [2.6, "gravel", [[-10, 82, 1.2], [-22, 76, 0.7], [-32, 71, 0.2], [-38, 70, 0.0]]],
	"hain": [4.2, "gravel", [[2, 4, 0.04], [10, 0, 0.3], [24, -4, 1.1], [40, -4, 1.6], [52, -3, 0.9], [60, -2, 0.2], [64, -2, 0.0]]],
	"hain_hut": [3.6, "gravel", [[64, -2, 0.0], [70, 8, 0.8], [73, 20, 1.6], [68, 30, 1.4], [56, 34, 0.9], [46, 37, 0.7]]],
	"windbruch": [3.2, "gravel", [[-52, 52, 0.15], [-58, 50, 2.2], [-66, 50, 5.4], [-74, 48, 9.2], [-82, 47, 13.2], [-87, 46, 15.0], [-91, 51, 14.2], [-87, 53.5, 11.0], [-80, 52, 7.4], [-72, 40, 3.4], [-64, 35, 1.0], [-60, 34, 0.0]]],
	"moosgrund": [3.4, "gravel", [[-56, -9.6, 0.02], [-64, -10, 0.6], [-74, -8, 1.6], [-82, -2, 2.6], [-85, 7, 3.4], [-84, 18, 3.2], [-76, 24, 2.2], [-68, 29, 1.0], [-62, 33, 0.2]]],
	"grat": [3.0, "gravel", [[-87, 46, 15.0], [-98, 44, 15.6], [-110, 44, 16.4], [-119, 52, 17.0], [-114, 64, 15.4], [-104, 74, 12.0], [-90, 84, 8.6], [-76, 96, 5.4], [-64, 104, 3.2], [-58, 110, 1.8]]],
	"ostgrat": [3.2, "gravel", [[62, 48, 0.0], [74, 45, 2.2], [88, 38, 5.0], [98, 28, 6.8], [105, 14, 8.4], [102, -1, 8.2], [92, -12, 6.6], [80, -13, 4.4], [70, -8, 1.6], [64, -2, 0.0]]],
	"suedtal": [3.2, "gravel", [[-26, -8.6, 0.25], [-30, -15, 0.5], [-36, -21, 0.85], [-46, -26, 1.3], [-58, -26, 1.2], [-68, -20, 0.8], [-72, -12, 0.5], [-69, -6, 0.3], [-60, -6, 0.1], [-56, -9.6, 0.02]]],
	"totenwacht": [3.4, "gravel", [[-46, 98, 3.6], [-52, 104, 2.8], [-58, 110, 1.8], [-64, 115, 0.8], [-69, 119, 0.0]]],
	"hirschstein": [3.2, "gravel", [[48, 108, 4.1], [56, 112, 3.0], [62, 116, 1.4], [67, 119, 0.4], [68, 120, 0.0]]],
	"osthang": [3.2, "gravel", [[48, 108, 4.1], [58, 102, 5.4], [68, 96, 7.0], [77, 88, 8.5], [80, 82, 8.0], [72, 80, 7.6], [64, 86, 6.6], [57, 95, 5.2], [51, 103, 4.3]]],
}

# [x, z, Höhe, Radius, Belag ("" = nur ebnen, der Bau bringt seinen Boden mit)]
const PLAETZE: = {
	"start": [0, 0, 0.0, 7.5, "gravel"],
	"baum": [-50, 53.5, 0.0, 4.5, "gravel"],
	"bruecke": [2, 71, 0.0, 5.2, "gravel"],
	"hut": [44, 38, 0.7, 8.0, "gravel"],
	"hexenring": [62, 48, 0.0, 8.5, "gravel"],
	"lager": [-38, 70, 0.0, 6.5, "gravel"],
	"schrein": [-46, 101, 3.6, 8.5, "gravel"],
	"hirsch": [52, 108, 4.2, 6.0, "gravel"],
	"siegel": [0, 124, 0.0, 4.6, "gravel"],
	"hain": [65, -2, 0.0, 10.0, "gravel"],
	"wurzelgrund": [-60.5, 33.8, 0.0, 7.0, "gravel"],
	"totenwacht": [-69, 119, 0.0, 8.0, "gravel"],
	"hirschstein": [68, 120, 0.0, 8.5, "gravel"],
	"windbruch": [-87, 46, 15.0, 7.5, "gravel"],
	"moosgrund": [-85, 7, 3.4, 6.0, "gravel"],
	"osthang": [78, 87, 8.5, 5.5, "gravel"],
	"grat": [-117, 54, 17.0, 5.5, "gravel"],
	"ostgrat": [105, 14, 8.4, 5.5, "gravel"],
	"suedtal": [-36, -21, 0.9, 4.5, "gravel"],
	"arena": [0, 160, 0.0, 20.0, ""],
}

# Kuppen und Hügel abseits der Wege
const HOEHEN: = [
	# Süden: zwischen Start, Alten Hain und Fluss
	[-22, -6, 4.5], [22, -4, 5.0], [-32, 2, 3.0], [30, 6, 3.5],
	[-38, 12, 5.5], [42, 14, 5.0], [-14, 30, 2.5], [-28, 40, 2.0],
	[22, 22, 2.5], [34, 26, 3.0], [50, 28, 3.5], [68, 24, 6.0],
	[16, 48, 1.6], [28, 50, 2.4], [54, 32, 2.5], [74, 34, 6.0],
	[72, 56, 5.0], [-68, 46, 6.0], [-30, 50, 1.4], [-18, 48, 1.2],
	[46, -12, 2.4], [78, 6, 3.0], [80, -8, 3.5], [50, 4, 2.2], [42, -10, 2.0],
	[84, 30, 6.0], [86, 44, 6.5], [82, 16, 4.0], [92, 8, 5.0], [92, 52, 7.0],
	# Südwesten: Hänge um den Moosgrund
	[-70, -14, 2.0], [-88, 2, 4.2], [-90, 20, 4.5], [-78, 12, 3.2], [-94, 26, 5.0],
	[-66, -18, 2.4], [-92, -8, 3.0], [-80, -16, 3.0], [-72, 24, 4.0],
	# West-Hochland: der Windbruch
	[-98, 40, 16.5], [-92, 52, 14.8], [-84, 54, 12.6], [-78, 36, 7.0], [-70, 40, 4.5],
	[-72, 52, 6.0], [-64, 50, 2.5], [-98, 28, 8.0], [-99, 52, 14.4],
	# Westgrat und Südhänge (neue Flügel)
	[-112, 36, 16.0], [-124, 52, 18.0], [-120, 66, 16.5], [-108, 78, 13.0], [-94, 88, 10.0], [-84, 86, 7.5], [-76, 100, 4.5],
	[-120, 86, 13.0], [-128, 100, 10.5], [-112, 104, 8.0], [-104, 118, 6.0], [-118, 124, 8.0], [-88, 104, 6.0],
	[-40, -32, 3.0], [-50, -33, 3.5], [-62, -33, 3.0], [-76, -26, 2.5], [-86, -16, 3.0], [-90, -6, 2.5], [-102, -24, 4.0], [-118, -18, 5.0], [-126, 2, 6.0], [-122, 20, 7.5], [-106, 12, 5.0],
	# Norden: zwischen Fluss, Schrein, Hirschlichtung und Siegeltor
	[-24, 98, 4.5], [-30, 106, 5.0], [-52, 114, 4.5], [-66, 102, 7.0], [-70, 84, 6.0], [-56, 74, 4.0],
	[-16, 70, 2.0], [14, 78, 3.5], [26, 86, 3.5], [38, 92, 4.0], [44, 100, 3.0], [22, 94, 3.5], [14, 100, 2.6], [8, 90, 2.4],
	[16, 68, 1.2], [30, 72, 2.2], [46, 74, 3.5], [60, 78, 4.5], [62, 92, 4.5], [70, 104, 5.5], [84, 116, 5.0],
	[36, 122, 2.0], [22, 128, 2.5], [-18, 128, 3.5], [-32, 118, 4.0], [-12, 118, 2.2], [-28, 140, 4.0],
	# Osten: der Osthang über der Hirschlichtung
	[76, 92, 9.0], [86, 84, 9.5], [88, 100, 8.0], [80, 108, 6.0], [90, 116, 6.0], [72, 74, 4.0], [88, 70, 5.0],
	# Osten: der Ostgrat im Südosten
	[96, 22, 8.5], [108, 6, 9.5], [106, -8, 8.8], [96, -16, 7.2], [84, -18, 5.6], [74, -16, 4.0],
	[76, -28, 3.5], [88, -30, 4.0], [104, -26, 5.0], [116, -16, 6.5], [120, 0, 6.0], [118, 20, 6.5], [112, 36, 7.5], [118, 48, 8.0],
	# Becken hinter dem Siegeltor: Felshänge rund um die Arena
	[44, 140, 7.5], [-44, 140, 7.5], [48, 162, 9.5], [-48, 162, 9.5], [44, 182, 8.5], [-44, 182, 8.5],
	[36, 198, 9.0], [-36, 198, 9.0], [62, 198, 9.5], [-62, 198, 9.5], [86, 188, 9.0], [-86, 188, 9.0],
	[72, 140, 8.0], [-72, 140, 8.0], [94, 160, 9.5], [-94, 160, 9.5], [98, 132, 8.0], [-98, 134, 8.0],
]

# Flächen, die der Fels freihält: [x0, z0, x1, z1, Art, Bodenhöhe]
const ZONEN: = [
	[-62, -24, -50, -10, ZONE, 0.0],     # Grotte (Geheim._kammer)
	[-4.6, -34, 4.6, -6.6, ZONE, 0.0],   # Gang zur Vorstadt
	[-18.6, -23.5, -3, -16, ZONE, 0.0],  # Gang zur Vorstadt, Querteil
	[-18, -34, -10, -22, ZONE, 0.0],     # Gang zur Vorstadt, Stück im Rand
	[-4.4, 131, 4.4, 143, ZONE, 0.0],    # Vorplatz der Arena
	[-15, 145, 15, 175, ZONE, 0.0],      # Arena (liegt ganz auf der Scheibe)
	[-4.6, 175, 4.6, 194, ZONE, 0.0],    # Gang zum Riss
	[3, 186, 19, 194, ZONE, 0.0],
	[10, 190, 18, 206, ZONE, 0.0],
]

# Aussparungen der Randwand (die beiden Gänge)
const AUSN: = [Rect2(-5.8, -34.0, 11.6, 29.0), Rect2(-18.6, -34.0, 15.6, 18.4), Rect2(-5.8, 170.0, 26.0, 36.05), Rect2(10.0, 190.0, 8.0, 16.0)]

const ARENA: = Vector3(0, 0, 160)

static var _d: = PackedFloat32Array()
static var _art: = PackedByteArray()
static var _weit: = PackedFloat32Array()
static var _h: = PackedFloat32Array()
static var _wer: = PackedInt32Array()
static var _ecken: = PackedVector3Array()
static var _uv: = PackedVector2Array()
static var _idx: = PackedInt32Array()


static func build(w: World):
	w.environment({"top": Color(0.03, 0.07, 0.08), "hor": Color(0.2, 0.32, 0.26), "bottom": Color(0.07, 0.1, 0.08), "amb": Color(0.42, 0.56, 0.48), "amb_e": 1.3, "sat": 1.0,
		"sun": Color(0.85, 0.95, 0.68), "sun_e": 1.25, "sun_rot": Vector3(-0.75, 0.7, 0), "fog": Color(0.12, 0.19, 0.16), "fog_d": 0.014, "fog_sky": 0.3, "vol_d": 0.02, "exposure": 1.2})
	w.kill_y = -18
	w.step_sound = "footstep_grass"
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
	_fluss(w)
	_orte(w)
	_wege(w)
	_saum(w)
	_gras(w)
	_ferne(w)
	if OS.has_feature("editor"):
		print("Wald: Plan %d ms, Fels %d ms, Rest %d ms" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
	w.make_weather("sporen")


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
	if _art[c] != FREI or _h[c] < -90.0:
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
	# Rand: ringsherum steigt der Fels zu einer Wand an, nur an den zwei Gängen nicht
	for j in NZ:
		var z: = Z0 + j
		for i in NX:
			var x: = X0 + i
			var dr: = minf(minf(x - X0, X0 + NX - 1.0 - x), minf(z - Z0, Z0 + NZ - 1.0 - z))
			if dr >= 9.0:
				continue
			var aus: = false
			for r in AUSN:
				if r.has_point(Vector2(x, z)):
					aus = true
			if aus:
				continue
			var hoch: = 9.5 + sin(x * 0.29) * cos(z * 0.23) * 1.6 + sin((x + z) * 0.5) * 0.6
			var c2: = j * NX + i
			_d[c2] = maxf(_d[c2], lerpf(_d[c2], hoch, 1.0 - smoothstep(3.0, 9.0, dr)))
	# Flussbett und freigehaltene Flächen auf feste Höhe legen
	for j in range(int(FLUSS[0] - Z0), int(FLUSS[1] - Z0) + 1):
		for i in NX:
			_d[j * NX + i] = BETT
	for z in ZONEN:
		for j in range(maxi(0, int(z[1] - Z0)), mini(NZ - 1, int(z[3] - Z0)) + 1):
			for i in range(maxi(0, int(z[0] - X0)), mini(NX - 1, int(z[2] - X0)) + 1):
				_d[j * NX + i] = float(z[5])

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
		for j in range(maxi(0, int(z[1] - Z0)), mini(NZ - 1, int(z[3] - Z0)) + 1):
			for i in range(maxi(0, int(z[0] - X0)), mini(NX - 1, int(z[2] - X0)) + 1):
				_art[j * NX + i] = int(z[4])
	for j in range(int(FLUSS[0] - Z0), int(FLUSS[1] - Z0) + 1):
		for i in NX:
			_art[j * NX + i] = TIEF
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		_kreis(Vector3(k[0], 0, k[1]), k[3], PLATZ if k[4] != "" else ZONE)
	for n in WEGE:
		for e in strecke(WEGE[n][2], 0.7):
			_kreis(e[0], WEGE[n][0] / 2.0, WEG)
	# Fluss und freigehaltene Flächen bleiben, was sie sind, auch unter Wegbändern
	for j in range(int(FLUSS[0] - Z0), int(FLUSS[1] - Z0) + 1):
		for i in NX:
			_art[j * NX + i] = TIEF
	for z in ZONEN:
		for j in range(maxi(0, int(z[1] - Z0)), mini(NZ - 1, int(z[3] - Z0)) + 1):
			for i in range(maxi(0, int(z[0] - X0)), mini(NX - 1, int(z[2] - X0)) + 1):
				_art[j * NX + i] = int(z[4])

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
	m.set_shader_parameter("gras_ton", Vector3(0.32, 0.52, 0.25))
	m.set_shader_parameter("stein_ton", Vector3(0.4, 0.46, 0.41))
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
			if m.x < X0 + 2 or m.x > X0 + NX - 2 or m.y < Z0 + 2 or m.y > Z0 + NZ - 2 or abstand(m.x, m.y) > 21.0:
				continue
			var ac: = _art[_zelle(m.x, m.y)]
			if ac == TIEF or ac == ZONE:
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
		if _art[c] == TIEF or _art[c] == ZONE:
			rel = minf(rel, -4.0)
		else:
			rel = minf(rel, -0.14 + maxf(0.0, d - 1.7) * 0.9)
		p.y = feld(p.x, p.z) + rel
		v[i] = p
		# Trampelerde neben Wegen und Ufern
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
			var c2: = j * NX + i
			if y > _h[c2]:
				_h[c2] = y
				_wer[c2] = nr


# ---------------------------------------------------------------- Wegbänder und Plätze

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
	mi.material_override = Lib.world(w.ground_name(mat))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)
	var cs: = CollisionShape3D.new()
	cs.shape = me.create_trimesh_shape()
	sb.add_child(cs)


# ---------------------------------------------------------------- Der Fluss

static func _fluss(w: World):
	# Flussbett, Wasser, Uferbänke, Südrampe und Nordwand über die ganze Breite
	var cx: = X0 + (NX - 1) / 2.0
	var wt: = NX + 8.0
	var xa: = X0 - 4.0
	var xb: = xa + wt
	w.floor_(xa, FLUSS[0], xb, FLUSS[1], -1.5, "gravel", 1.6)
	w.water(xa, FLUSS[0] + 0.7, xb, FLUSS[1] + 0.05, WASSER, Color(0.04, 0.12, 0.11))
	# Uferbänke: schmale Steinbänder auf Höhe 0, auf denen die Brücken aufliegen
	w.box(Vector3(cx, -0.5, FLUSS[0] - 0.6), Vector3(wt, 1.0, 1.2), "gravel", Vector3.ZERO, true)
	w.box(Vector3(cx, -0.5, FLUSS[1] + 0.6), Vector3(wt, 1.0, 1.2), "gravel", Vector3.ZERO, true)
	# Böschung nur auf der Südseite: wer hineinfällt, kommt wieder heraus, aber nicht hinüber
	w.ramp(Vector3(cx, -1.5, 61.2), Vector3(cx, 0.0, FLUSS[0]), wt, "gravel")
	# Nordwand: hier kommt niemand hinauf
	w.box(Vector3(cx, -1.0, FLUSS[1] + 0.2), Vector3(wt, 1.9, 0.4), "rock_dark", Vector3.ZERO, true)
	var r: = RandomNumberGenerator.new()
	r.seed = 881
	for i in int(wt / 1.56) + 1:
		var x: = xa + 3.0 + i * 1.56
		if absf(x) < 4.0 or absf(x + 50.0) < 3.0:
			continue
		for z in [FLUSS[0] - 0.35, FLUSS[1] + 0.4]:
			if i % 2 == 0:
				w.prop("rock%d" % (i % 4), Vector3(x, -0.1, z + r.randf_range(-0.3, 0.3)), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.25, 0.65), false, {"stone": "rock_dark"})
			else:
				w.plant("v_wald_pilz%d" % (1 + i % 3), ort(x, z + r.randf_range(-0.5, 0.5), -0.05), r.randf_range(0.8, 1.3))


# ---------------------------------------------------------------- Orte und Szenen

static func _torii(w: World, pos: Vector3, yaw: float, s: = 1.0):
	var b = Basis(Vector3.UP, yaw)
	for x in [-2.4, 2.4]:
		w.box(pos + b * Vector3(x * s, 2.4 * s, 0), Vector3(0.45, 4.8, 0.45) * s, "wood", Vector3(0, yaw, 0))
	w.deco_box(pos + Vector3(0, 4.9 * s, 0), Vector3(6.6, 0.4, 0.7) * s, "wood", Vector3(0, yaw, 0))
	w.deco_box(pos + Vector3(0, 4.1 * s, 0), Vector3(5.4, 0.26, 0.4) * s, "wood", Vector3(0, yaw, 0))
	for k in 5:
		var f = w.deco_box(pos + b * Vector3((-1.6 + k * 0.8) * s, 3.6 * s, 0), Vector3(0.14, 0.7, 0.02) * s, "wood", Vector3(0, yaw, w.rf(-0.15, 0.15)))
		f.get_child(0).material_override = Lib.named("cloth_white" if k % 2 == 0 else "cloth_red")

static func _fireflies(w: World, p: Vector3, n: = 24):
	var f = Fx.particles(Color(0.7, 1.0, 0.55, 0.9), n, 0.04, 5.0, true, "flare.png")
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(7, 1.2, 7)
	f.gravity = Vector3(0, 0.04, 0)
	f.spread = 180
	f.initial_velocity_min = 0.1
	f.initial_velocity_max = 0.4
	f.preprocess = 4.0
	w.deco.add_child(f)
	f.position = p + Vector3(0, 1.5, 0)

static func _tree(w: World, p: Vector3, i: int, s: float, col: = 0.5):
	var n = ["Pine_1", "Pine_3", "Pine_5", "TwistedTree_1", "DeadTree_2", "Pine_3", "Pine_5"][i % 7]
	w.nature(n, p, s * (0.7 if n == "TwistedTree_1" else 1.0), -100.0, col)

# Undurchdringliches Dickicht: runde Gruppe aus Stämmen, Felsen und Farn (mit unsichtbarer Sperre)
static func _thicket(w: World, x0: float, z0: float, x1: float, z1: float):
	var cx: = (x0 + x1) / 2.0
	var cz: = (z0 + z1) / 2.0
	var rx: = (x1 - x0) / 2.0
	var rz: = (z1 - z0) / 2.0
	var unten: = 99.0
	var oben: = -99.0
	for p in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z1), Vector2(cx, cz)]:
		var y: = feld(p.x, p.y)
		unten = minf(unten, y)
		oben = maxf(oben, y)
	var c = Vector3(cx, (unten + oben) / 2.0 + 2.5, cz)
	var h: = oben - unten + 9.0
	# Sperre: abgerundeter Kern statt Rechteck (drei überlappende, gedrehte Kästen)
	w.box(c, Vector3(rx * 1.35, h, rz * 1.35), "rock_dark", Vector3.ZERO, true, false)
	w.box(c, Vector3(rx * 1.7, h, rz * 0.62), "rock_dark", Vector3(0, 0.62, 0), true, false)
	w.box(c, Vector3(rx * 0.62, h, rz * 1.7), "rock_dark", Vector3(0, 0.62, 0), true, false)
	var n: = int(rx * rz * 0.85) + 6
	for i in n:
		var a = w.rf(0, TAU)
		var d = sqrt(w.rf(0.0, 1.0)) * 0.92
		var p = Vector3(cx + cos(a) * rx * d, 0, cz + sin(a) * rz * d)
		p.y = feld(p.x, p.z)
		match i % 7:
			0, 4: w.trunk(p, w.rf(0.55, 1.0), w.rf(9.0, 15.0))
			1, 5: w.prop("rock%d" % (i % 4), p, w.rf(0, TAU), Vector3(w.rf(1.0, 1.6), w.rf(1.4, 2.6), w.rf(1.0, 1.6)), false, {"stone": "rock_dark"})
			2: _tree(w, p, i, w.rf(1.0, 1.5), 0.0)
			3: w.nature(["Bush_Common", "Fern_1", "Bush_Long_1"][i % 3], p, w.rf(1.2, 2.2))
			_: w.nature(["Bush_Common", "Fern_1", "Plant_1"][i % 3], p, w.rf(1.0, 1.8))
	# Kranz aus Farn und Büschen am Rand, damit die Kante weich wirkt
	var per = int((rx + rz) * 1.7)
	for i in per:
		var t = float(i) / per
		var a = t * TAU * 3.0
		var p = Vector3(cx + cos(a) * rx * w.rf(0.82, 1.04), 0, cz + sin(a) * rz * w.rf(0.82, 1.04))
		p.y = feld(p.x, p.z)
		w.nature(["Bush_Common", "Fern_1", "Plant_1"][i % 3], p, w.rf(0.9, 1.6))


static func _orte(w: World):
	# ---- 1: Waldrand am Gang zur Vorstadt
	w.spawn("w_start", ort(0, -2.5, 0.1), 0.0)
	w.bonfire("w_rand", ort(5, 2), "Waldrand")
	w.lantern(ort(-4, 3), Color(0.8, 1.0, 0.6), 1.6)
	# Der Gang liegt im Fels: Felsen und Wurzeln an der Mündung
	for s in [-1.0, 1.0]:
		w.prop("rock%d" % (1 + int(abs(s) * 2) % 4), ort(s * 6.4, -5.2, -0.2), w.rf(0, TAU), Vector3.ONE * 1.6, false, {"stone": "rock_dark"})
		w.trunk(ort(s * 5.6, -2.0), 0.7, 11.0, true)
		w.hw("post_lantern", ort(s * 3.9, -4.6), 0.0, 1.15, 0.2)
	w.glow(ort(0, -4.4, 2.4), Color(1.0, 0.7, 0.35), 1.5, 9.0)
	w.hw("tree_dead_large", ort(-8.0, 4.5, -0.2), 0.8, 1.2, 0.5)
	w.hw("coffin", ort(9.5, -1.5, -0.06), 0.7, 1.0, 0.7)

	# ---- 2: Jagdhütte (Ost)
	var hut: = ort(46, 36, -0.15)
	w.ruine("huette", hut, 0.0, 1.7)
	w.stall(ort(51.5, 42.5), -PI / 2, "leather")
	w.brazier(ort(40, 32.5))
	var gy: = boden(40.0, 44.5)
	for i in 5:
		w.deco_box(Vector3(37.0 + i * 0.8, gy + 1.2, 44.5), Vector3(0.12, 2.4, 0.12), "wood", Vector3(0.1, 0, 0))
		w.prop("w_bow", Vector3(37.2 + i * 0.8, gy + 1.4, 44.3), 0.0)
	w.deco_box(Vector3(38.6, gy + 2.2, 44.5), Vector3(4.2, 0.16, 0.16), "wood")
	var hyg: = boden(51.0, 40.0)
	for i in 16:
		w.deco_box(Vector3(50.0 + (i % 4) * 0.45, hyg + 0.2 + (i / 4) * 0.36, 40.0), Vector3(0.38, 0.34, 2.2), "wood", Vector3(0, w.rf(-0.06, 0.06), 0))
	w.dungeon("table_medium_broken", ort(37, 31, 0.0), 0.4, 0.65, 0.7)
	w.dungeon("crates_stacked", ort(40.5, 39.0, 0.0), 0.9, 0.8, 0.6)
	w.npc("falk", ort(42, 35.5), 0.8)
	w.item("w_knives", ort(53, 47), "knives", 8, "Wurfmesser x8")

	# ---- 3: Selenes Schrein (West)
	var s: = ort(-46, 101, 0.06)
	w.floor_(-54.5, 92.5, -37.5, 109.5, 3.66, "stone", 0.3)
	_torii(w, ort(-33, 90), -1.0)
	_torii(w, ort(-37, 93), -0.9, 0.9)
	w.prop("statue_angel", s + Vector3(-5, 0, 4), 2.2, Vector3.ONE * 1.2, true)
	w.hw("shrine_candles", s + Vector3(-5.5, 0.08, -2), PI / 2, 1.2, 0.9)
	w.hw("shrine", s + Vector3(0, 0.08, 8), PI, 1.2, 0.9)
	for i in 8:
		var a = i * TAU / 8 + 0.4
		w.hw("lantern_standing", Vector3(s.x + sin(a) * 7.5, s.y, s.z + cos(a) * 7.5), a, 1.3, 0.3)
	w.glow(s + Vector3(0, 3, 0), Color(1.0, 0.75, 0.45), 1.6, 14.0)
	w.bonfire("w_schrein", s + Vector3(0, 0.04, 0), "Selenes Schrein")
	w.npc("sayo", ort(-42, 105, 0.06), PI - 0.6)

	# ---- 4: Lichtung des Hirsches (Nordost)
	var hc: = Vector3(50, 0, 108)
	for i in 18:
		var a = i * TAU / 18
		var p = hc + Vector3(sin(a), 0, cos(a)) * 15.0
		if p.x > 38:
			w.prop("rock%d" % (i % 4), ort(p.x, p.z, -0.2), w.rf(0, TAU), Vector3(1.0, w.rf(1.2, 3.0), 1.0), true, {"stone": "rock_dark"})
	w.enemy("hirsch", ort(52, 108, 0.1), -PI / 2)
	w.litter(44, 102, 60, 114, 4.2, 30, "bone")
	w.chest("w_hirsch", ort(66, 108), -PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")

	# ---- Gegner
	for e in [["moosling", -8, 24], ["moosling", -4, 28], ["jaeger", 24, 24], ["moosling", -46, 24], ["jaeger", -60, 29], ["hollow", 10, 46], ["moosling", 49, 53], ["jaeger", 55, 50], ["moosling", 0, 78], ["moosling", 4, 82], ["assassin", -38, 74], ["jaeger", -56, 92], ["ghoul", -38, 116], ["moosling", 18, 102], ["jaeger", 36, 94], ["wraith", 0, 118], ["moosling", -12, 116], ["moosling", 60, 100]]:
		w.enemy(e[0], ort(e[1], e[2], 0.1), w.rf(0, TAU))

	# ---- 5: Versunkene Bäume / Riesenwurzeln (Südwest)
	var wr: = ort(-56, 34)
	w.trunk(wr, 3.2, 24.0, true)
	for i in 7:
		var a = i * TAU / 7
		w.root_(wr + Vector3(0, 3.6, 0), ort(wr.x + sin(a) * 11, wr.z + cos(a) * 11, -0.3), 0.7)
	w.root_(ort(-48, 22, -0.3), ort(-34, 27, 3.6), 0.6)
	w.root_(ort(-34, 27, 3.6), ort(-24, 29, -0.3), 0.5)
	w.root_(ort(-22, 96, -0.3), ort(-8, 92, 4.6), 0.7)
	w.root_(ort(-8, 92, 4.6), ort(10, 97, -0.3), 0.55)
	w.item("w_tropfen", ort(-62, 38), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.item("w_glut1", ort(-69, 112), "glut", 3, "Glutsteine x3")
	w.item("w_runes1", ort(68, 52), "runes", 2400, "Verlorene Seele (2400 Runen)")
	w.item("w_glut2", ort(68, 4), "glut", 2, "Glutsteine x2")
	w.chest("w_truhe", ort(-68, 92), PI / 2, "runes", 4000, "Verlorene Seele (4000 Runen)")

	# ---- 7: Neue Flügel: Grat im Westen, Ostgrat, Südhang
	_neue_orte(w)

	# ---- 6: Arena der stillen Klinge
	var c: = ARENA
	_torii(w, ort(0, 128), 0.0, 1.2)
	w.arena(c, 20.0, 134.0, {"mat": "rock_dark", "floor": "ground", "h": 11.0, "deco": "trees", "torch": Color(0.8, 1.0, 0.6)})
	for i in 260:
		var a = w.rf(0, TAU)
		var d = sqrt(w.rf(0, 1)) * 19.0
		w.nature(["Grass_Common_Short", "Pebble_Round_1", "Grass_Wispy_Tall"][i % 3], c + Vector3(sin(a) * d, 0, cos(a) * d), w.rf(0.35, 0.7))
	_fireflies(w, c, 40)
	w.fog(Vector3(0, 0, 137), 7.6, "klinge", c + Vector3(0, 0.1, 8), c, 19.6)
	if G.flag("boss_klinge"):
		w.bonfire("w_klinge", c + Vector3(0, 0, 9), "Lichtung der stillen Klinge")


# ---- 7: Neue Flügel im Westen und Osten
static func _neue_orte(w: World):
	# Westgrat: hoher Rundblick über dem Windbruch (17 m)
	var g: = ort(-117, 54, 0.06)
	w.floor_(-121.5, 51.0, -112.5, 57.0, g.y - 0.06, "stone", 0.3)
	_torii(w, ort(-119.5, 53.5, 0.0), -0.6, 1.1)
	w.prop("statue_angel", g + Vector3(2.2, 0, 1.6), 2.4, Vector3.ONE * 1.0, true)
	w.brazier(g + Vector3(-1.8, 0, -1.8))
	for s in [-1.0, 1.0]:
		w.hw("lantern_standing", g + Vector3(s * 3.0, 0, 2.6), 0.0, 1.2, 0.25)
	w.glow(g + Vector3(0, 3, 0), Color(1.0, 0.75, 0.45), 1.5, 12.0)
	w.chest("w_grat", g + Vector3(0.8, 0, -2.8), PI, "runes", 3800, "Verlorene Seele (3800 Runen)")
	w.tablet(g + Vector3(-2.6, 0, 2.4), 0.4, "Stein auf dem Grat", ["Von hier sieht man den Fluss im Süden glitzern und den Schrein im Osten brennen.", "Der Wind trägt Stimmen herauf, die niemandem mehr gehören."])
	w.enemy("wraith", ort(-110, 57, 0.1), 0.6)
	w.enemy("assassin", ort(-112, 48, 0.1), -0.4)
	_fireflies(w, g, 22)

	# Ostgrat: hoher Kamm zwischen Hexenring und Altem Hain (8,4 m)
	var o: = ort(105, 14, 0.06)
	w.floor_(100.5, 10.0, 109.5, 18.0, o.y - 0.06, "stone", 0.3)
	w.hw("shrine", o + Vector3(-2.4, 0.08, 2.8), -0.8, 1.1, 0.8)
	w.hw("shrine_candles", o + Vector3(2.4, 0.08, -2.6), 0.8, 1.1, 0.8)
	for i in 6:
		var a = i * TAU / 6 + 0.3
		w.hw("lantern_standing", o + Vector3(sin(a) * 4.6, 0, cos(a) * 4.6), a, 1.2, 0.25)
	w.glow(o + Vector3(0, 2.6, 0), Color(1.0, 0.7, 0.35), 1.4, 11.0)
	w.item("w_ostgrat", o + Vector3(0.4, 0.1, 0.8), "glut", 3, "Glutsteine x3")
	w.tablet(o + Vector3(-3.0, 0, -0.4), PI / 2, "Wachttafel am Ostgrat", ["Wer hier steht, hört den Fluss und sieht das Siegeltor liegen.", "Die Klinge schläft, bis beide Lichter brennen."])
	w.enemy("jaeger", ort(97, 28, 0.1), 1.2)
	w.enemy("moosling", ort(102, -1, 0.1), -0.6)
	_fireflies(w, o, 20)

	# Südhang: stiller Grund zwischen Grotte und Moosgrund (0,9 m)
	var s: = ort(-36, -21, 0.04)
	w.floor_(-39.5, -24.5, -32.5, -17.5, s.y - 0.04, "gravel", 0.2)
	w.hw("post_lantern", s + Vector3(-2.6, 0, 2.2), 0.4, 1.1, 0.2)
	w.hw("post_lantern", s + Vector3(2.6, 0, 2.2), -0.4, 1.1, 0.2)
	w.glow(s + Vector3(0, 2.2, 0), Color(1.0, 0.68, 0.34), 1.2, 8.0)
	w.prop("rock%d" % 2, s + Vector3(-1.4, 0, -1.2), 0.7, Vector3(1.2, 1.9, 1.1), true, {"stone": "rock_dark"})
	w.prop("skull_pile", s + Vector3(2.0, 0, -1.6), 0.5, Vector3.ONE * 0.9)
	w.dungeon("box_small", s + Vector3(1.4, 0, 2.6), 0.4, 0.7)
	w.item("w_suedglut", s + Vector3(-1.0, 0.1, 2.8), "glut", 2, "Glutsteine x2")
	w.tablet(s + Vector3(0, 0, -0.8), PI, "Im nassen Moos", ["»Der Weg in den Süden endet im Moor. Wer hier schläft, wacht mit Moos auf der Zunge.«"])
	w.enemy("moosling", ort(-46, -26, 0.1), -0.6)
	w.enemy("jaeger", ort(-68, -20, 0.1), -1.2)
	_fireflies(w, s, 16)


# Hauptweg: Falks Axt (Jagdhütte) fällt den toten Baum über den Fluss; zwei Lichter öffnen das Siegeltor
static func _wege(w: World):
	var b1 = ["w_schrein", "w_klinge"]
	w.key_item("axt", ort(46.8, 39.4, 0.1), "Holzaxt", "Falks Holzaxt. Damit ließe sich das Seil am toten Baum im Westen kappen.", "w_axe")
	w.drawbridge("wa_baum", Vector3(-50, 0, 57.4), Vector3(-50, 0, 66.9), 3.2, b1, true)
	w.keyhole("wa_baum", "axt", ort(-50, 55.6), "Ein morscher Riese, nur von einem dicken Seil gehalten. Mit einer Axt ließe er sich fällen. Jäger haben Äxte.", "Das Seil reißt. Der tote Baum stürzt krachend über den Fluss.", b1, "Das Seil kappen")
	for s in [-1.0, 1.0]:
		w.hw("post_lantern", ort(-50 + s * 2.6, 55.3), 0.0, 1.1, 0.25)
	w.glow(ort(-50, 55, 3), Color(1.0, 0.75, 0.4), 1.8, 10.0)
	w.tablet(ort(3.6, 55.4), PI, "Wegweiser am Fluss", ["Die Brücke ist vom anderen Ufer aus hochgezogen.", "Im Westen steht ein toter Baum am Wasser. Falk, der Jäger, meint, er fiele genau richtig. Seine Axt liegt in der Jagdhütte im Osten."])
	w.hint(ort(0, 52), 6.0, "Zu tief zum Waten, zu breit zum Springen. Die Jagdhütte im Osten könnte weiterhelfen.")
	# Alte Zugbrücke in der Mitte: Abkürzung, nur vom Nordufer
	w.drawbridge("wa_bruecke", Vector3(0, 0, 66.3), Vector3(0, 0, 57.7), 5.0, ["w_klinge"])
	w.lever("wa_bruecke", ort(4.0, 68.6), "Die alte Brücke senkt sich. Ein kurzer Weg zum Waldrand.", "Brücke herablassen", "winde", ["w_klinge"])
	# Siegeltor vor der Lichtung der Klinge: Dickicht und Stämme versperren den Weg daneben, von Rand zu Rand
	var b2 = ["w_klinge"]
	var xa: = X0 + 5.0
	var xb: = xa + (NX - 10.0)
	var x: = xa
	while x < -7.0:
		var wd: = minf(15.0 + fmod(absf(x) * 7.3, 5.0), -4.0 - x)
		var zc: = 123.8 + sin(x * 0.21) * 1.1
		_thicket(w, x, zc - 3.4, x + wd, zc + 3.4)
		x += wd - 1.5
	x = 4.0
	while x < xb - 8.0:
		var wd2: = minf(15.0 + fmod(absf(x) * 5.9 + 3.0, 5.0), xb - x)
		var zc2: = 123.8 + sin(x * 0.19 + 1.0) * 1.1
		_thicket(w, x, zc2 - 3.4, x + wd2, zc2 + 3.4)
		x += wd2 - 1.5
	for i in int((NX - 20.0) / 2.6):
		var tx: = xa + 2.0 + i * 2.6
		if absf(tx) > 5.0:
			w.trunk(ort(tx, 124.0 + w.rf(-0.3, 0.3)), w.rf(0.6, 1.1), w.rf(9, 15))
	_torii(w, ort(0, 122.6), 0.0, 1.0)
	w.barrier("wa_siegel", ort(0, 124), 0.0, 6.6, 6.0, "stein", b2)
	# Durchgehende Dickicht-Sperre beiderseits des Tores: schließt die Lücken zwischen den Gehölzgruppen.
	for s in [[-134.0, -3.3], [3.3, 134.0]]:
		w.box(Vector3((s[0] + s[1]) / 2.0, 10.0, 123.8), Vector3(s[1] - s[0], 34.0, 2.4), "rock_dark", Vector3.ZERO, true, false)
	w.flame_puzzle("wa_siegel", [ort(-48.5, 95.5, 0.02), ort(60, 116, 0.02)], [], ["Laterne des Schreins", "Laterne der Lichtung"],
		"Zwei Lichter brennen. Das Siegeltor der stillen Klinge sinkt.", b2, Color(1.0, 0.7, 0.3))
	w.tablet(ort(4.2, 121.0), PI, "Siegeltor", ["Nur wer beide Lichter Selenes entzündet, darf zur stillen Klinge.", "Eines wacht am Schrein im Westen, eines auf der Lichtung des Hirsches im Osten."])
	w.hint(ort(0, 119), 6.0, "Das Siegeltor braucht zwei Lichter: am Schrein und auf der Hirschlichtung.")


# ---------------------------------------------------------------- Saum: Dickichte, Bäume, Kleinkram

static func _saum(w: World):
	var r: = RandomNumberGenerator.new()
	r.seed = 6203
	# Runde Dickichte gliedern den Wald (auch in den neuen Flügeln)
	for k in [[26, -8, 44, 6], [-70, 8, -54, 26], [12, 8, 28, 22], [34, 46, 46, 56], [-70, 72, -56, 88], [10, 116, 26, 128], [56, 84, 68, 96], [-68, 126, -50, 144], [40, 68, 56, 82], [30, 144, 44, 160],
			[72, 56, 88, 68], [98, 54, 112, 66], [-106, 12, -90, 24], [-124, -6, -108, 8], [46, -26, 62, -14], [80, -30, 94, -20], [-100, 116, -86, 130], [-118, 124, -104, 136], [44, -32, 60, -22], [-84, -28, -70, -16]]:
		_thicket(w, k[0], k[1], k[2], k[3])
	# Marken am Weg: Grottenpfad und Waldrand
	for x in [-52.5, -59.4]:
		w.hw("post_lantern", ort(x, -9.2), 0.0, 1.05, 0.2)
	w.glow(ort(-56, -9.0, 2.0), Color(0.45, 0.9, 0.8), 1.3, 8.0)
	w.prop("skull_pile", ort(-53.6, -8.4, -0.05), 0.4, Vector3.ONE * 0.8)
	# Quelle für den Hexenring: große Leuchtpilze als Wegmarken (auch ohne Biome)
	for p in [Vector3(-5, 0, 12), Vector3(10, 0, 37), Vector3(-4, 0, 75), Vector3(-13, 0, 85), Vector3(-9, 0, 103), Vector3(23, 0, 37), Vector3(-30, 0, 92), Vector3(22, 0, 104.5), Vector3(-49, 0, 38), Vector3(-30, 0, 24), Vector3(58, 0, 60), Vector3(-65, 0, 112), Vector3(66, 0, 70)]:
		var q: = ort(p.x, p.z, -0.05)
		w.plant("v_wald_pilz%d" % (1 + absi(int(p.x)) % 3), q, w.rf(1.1, 1.8))
		w.glow(q + Vector3(0, 1.0, 0), Color(0.35, 0.95, 0.75), 0.9, 6.0)
	# Kleinkram am Wegrand (Steine, Wurzeln, Farne, kahles Kraut)
	var avoid: = []
	for n in PLAETZE:
		var k: Array = PLAETZE[n]
		avoid.append(Rect2(float(k[0]) - float(k[3]) - 0.5, float(k[1]) - float(k[3]) - 0.5, float(k[3]) * 2.0 + 1.0, float(k[3]) * 2.0 + 1.0))
	for z in ZONEN:
		avoid.append(Rect2(z[0], z[1], z[2] - z[0], z[3] - z[1]))
	for n in WEGE:
		var pkt: = strecke(WEGE[n][2], 1.0)
		for k in pkt.size():
			var e: Array = pkt[k]
			avoid.append(Rect2(e[0].x - 2.2, e[0].z - 2.2, 4.4, 4.4))
		for s in [-1.0, 1.0]:
			var i: = r.randi_range(2, 6)
			while i < pkt.size() - 2:
				var e2: Array = pkt[i]
				var quer: Vector3 = Vector3(e2[1].z, 0, -e2[1].x) * s
				var p: Vector3 = e2[0] + quer * (float(WEGE[n][0]) / 2.0 + 1.0)
				var q2: Vector3 = p + quer * 1.6
				if art(p.x, p.z) != FREI or art(q2.x, q2.z) != FREI or p.z > FLUSS[0] - 1.5 and p.z < FLUSS[1] + 1.5:
					i += 1
					continue
				var zz: = r.randf()
				if zz < 0.28:
					w.prop("rubble", ort(p.x, p.z, -0.05), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.5, 1.0))
					i += 3
				elif zz < 0.5:
					w.plant(["v_wald_farn1", "v_wald_farn2", "v_wald_farn3"][r.randi() % 3], ort(q2.x, q2.z, -0.05), r.randf_range(1.0, 1.8))
					w.plant(["v_wald_gras1", "v_wald_gras2"][r.randi() % 2], ort(p.x, p.z, -0.05), r.randf_range(0.9, 1.5))
					i += 3
				elif zz < 0.62:
					w.prop("rock%d" % (r.randi() % 4), ort(q2.x, q2.z, -0.25), r.randf_range(0, TAU), Vector3.ONE * r.randf_range(0.5, 1.1), true, {"stone": "rock_dark"})
					i += 4
				elif zz < 0.72:
					w.plant("v_wald_busch%d" % (1 + r.randi() % 2), ort(q2.x, q2.z, -0.1), r.randf_range(0.9, 1.5))
					i += 5
				elif zz < 0.82:
					w.plant("v_wald_pilz%d" % (1 + r.randi() % 3), ort(p.x, p.z, -0.04), r.randf_range(0.7, 1.3))
					i += 3
				else:
					w.trunk(ort(q2.x, q2.z, -0.2), r.randf_range(0.35, 0.6), r.randf_range(4.0, 8.0))
					i += 6
	# Laternen am Wegrand: nur etwa 60 % brennen
	for n in WEGE:
		var pkt: = strecke(WEGE[n][2], 1.0)
		var s: = 1.0
		for i in range(6, pkt.size() - 3, 15):
			s = -s
			var e: Array = pkt[i]
			var p: Vector3 = e[0] + Vector3(e[1].z, 0, -e[1].x) * s * (float(WEGE[n][0]) / 2.0 - 0.15)
			if art(p.x, p.z) != FREI or (p.z > FLUSS[0] - 1.0 and p.z < FLUSS[1] + 1.0):
				continue
			if r.randf() < 0.6:
				w.lantern(ort(p.x, p.z), Color(1.0, 0.66, 0.32), 1.9)
			else:
				w.hw("post_lantern", ort(p.x, p.z), r.randf_range(0, TAU), 1.0, 0.15)
	# Totholz, Wurzeln und Steine auf freien Flächen (nicht auf Wegen und Plätzen)
	for i in 130:
		var p: = w._free_spot(-124, -34, 124, 204, avoid)
		if p == Vector3.INF:
			continue
		var q: = ort(p.x, p.z, -0.05)
		match i % 6:
			0:
				w.trunk(q, r.randf_range(0.45, 0.8), r.randf_range(6.5, 12.0))
				avoid.append(Rect2(p.x - 1.0, p.z - 1.0, 2.0, 2.0))
			1:
				w.hw(["tree_dead_large", "tree_dead_medium"][i % 2], q, r.randf_range(0, TAU), r.randf_range(1.0, 1.3), 0.5)
				avoid.append(Rect2(p.x - 2.0, p.z - 2.0, 4.0, 4.0))
			2:
				w.prop("rock%d" % (i % 4), q, r.randf_range(0, TAU), Vector3(r.randf_range(0.8, 1.5), r.randf_range(0.8, 1.8), r.randf_range(0.8, 1.5)), true, {"stone": "rock_dark"})
				avoid.append(Rect2(p.x - 1.5, p.z - 1.5, 3.0, 3.0))
			3:
				w.deco_box(q + Vector3(0, 0.25, 0), Vector3(0.32, 0.32, r.randf_range(2.4, 4.0)), "wood", Vector3(r.randf_range(-0.08, 0.08), r.randf_range(0, TAU), r.randf_range(-0.08, 0.08)))
				avoid.append(Rect2(p.x - 2.0, p.z - 2.0, 4.0, 4.0))
			4:
				w.plant("v_wald_moosfels1", q, r.randf_range(0.7, 1.4), -100.0, 0.8 if i % 3 == 0 else 0.0)
			5:
				w.plant("v_wald_busch%d" % (1 + i % 2), q, r.randf_range(1.0, 1.8))
	for i in 90:
		var p: = w._free_spot(-124, -34, 124, 196, avoid)
		if p == Vector3.INF:
			continue
		_tree(w, ort(p.x, p.z, -0.15), i, r.randf_range(0.9, 1.6), 0.35)
		avoid.append(Rect2(p.x - 1.6, p.z - 1.6, 3.2, 3.2))
	# Nebel und Glühwürmchen in den Senken
	for p in [Vector3(0, 0, 25), Vector3(-44, 0, 60), Vector3(36, 0, 66), Vector3(-10, 0, 100), Vector3(50, 0, 108), Vector3(-56, 0, 36), Vector3(0, 0, 145), Vector3(-38, 0, 70), Vector3(-36, 0, -21), Vector3(105, 0, 14), Vector3(-117, 0, 54), Vector3(-108, 0, 54)]:
		var hoch: = feld(p.x, p.z)
		w.mist(Vector3(p.x, hoch + 0.3, p.z), Vector3(30, 2.6, 26), 0.14, Color(0.55, 0.72, 0.64))
		_fireflies(w, Vector3(p.x, hoch, p.z))


# ---------------------------------------------------------------- Bewuchs

static func _gras(w: World):
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var mb: = maske.get_width() - 1
	var r: = RandomNumberGenerator.new()
	r.seed = 4711
	const SORTEN: = ["v_wald_gras1", "v_wald_gras2", "v_wald_farn1", "v_wald_farn2", "v_wald_farn3", "v_wald_busch1", "v_wald_busch2", "v_wald_pilz1"]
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
			var menge: = 4 + dicht if gruen else (1 if r.randf() < 0.3 else 0)
			for g in menge:
				var dx: = r.randf_range(-0.5, 0.5)
				var dz: = r.randf_range(-0.5, 0.5)
				var z: = r.randi() % 100
				var sorte: = z % 2 if z < 30 else (2 + z % 3 if z < 64 else (5 + z % 2 if z < 90 else 7))
				var ziel: = fern if g < 3 else nah
				var key: = Vector3i(sorte, floori(p.x / 20.0), floori(p.z / 20.0))
				if not ziel.has(key):
					ziel[key] = []
				var s: = r.randf_range(0.9, 1.5) * (1.0 if sorte < 5 else 0.85)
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
	for i in 30:
		var a: = i * TAU / 30.0 + r.randf_range(-0.08, 0.08)
		var d: = r.randf_range(255.0, 430.0)
		var s: = r.randf_range(12.0, 24.0)
		var oben: = r.randf_range(6.0, 64.0)
		var hoch: = (oben + 170.0) / 5.42
		var mi: = MeshInstance3D.new()
		mi.mesh = netz
		mi.material_override = st
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, hoch, s)), Vector3(sin(a) * d, oben - 2.29 * hoch, 90 + cos(a) * d))
		halter.add_child(mi)
	w.vista(Vector3(0, 0, 90), 170.0, 200.0, -16.0, "rock_dark", "rock_dark", 40, 28.0)
