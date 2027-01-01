class_name Felder
# Die Hundert-Tage-Felder: das verbrannte Weizenland des Prinzen Corvin, über dem die
# Sonne seit hundert Tagen nicht untergegangen ist.
#
# Der Ablauf ist der alte: Feldrand, erstes Feld, Palisade, Dorf auf der Anhöhe, Hohlweg als Abkürzung,
# Scheiterhaufenfeld, Feuerwand, Arena. Westen: Obstgarten, Gehöft, Windmühle. Osten: Flussbett,
# Flüchtlingslager, Schleuse.
# Das Gelände besteht aus dem Felsmodell assets/models/felsen: groß gezogen und so gebogen, dass es
# dem Höhenfeld folgt. Aufbau wie in vorstadt.gd: WEGE, PLAETZE, FLACH und HOEHEN beschreiben das
# Höhenfeld, ein Raster von einem Meter merkt sich, was wo liegt.

const FELS: = "res://assets/models/felsen/felsen.gltf"

const X0: = -192.0
const Z0: = -32.0
const NX: = 384
const NZ: = 256

# Was auf einer Rasterzelle liegt
enum {FREI, WEG, PLATZ, ZONE}

const BETT: = -0.36               # Sohle des Flussbetts (Richtwert; das Höhenfeld gibt die genaue Tiefe)
const WASSER: = -0.10
const H_DORF: = 4.5               # Höhe des Dorfplateaus
const H_FEUER: = 0.7              # Höhe des Scheiterhaufenfelds
const MUEHLE: = Vector3(-84, 2.1, 52)
const ARENA: = Vector3(0, 0, 162)

const SUN_YAW: = -0.97            # Sonne tief im Westnordwesten, sie rührt sich nicht
const SUN_PITCH: = -0.34
const AREA_RED: = Color(1.0, 0.45, 0.15)

# [Breite, Belag, [[x, z, Höhe], ...]]
const WEGE: = {
	"haupt": [5.0, "gravel", [[0, -12, -0.1], [0, -4, 0.0], [0, 6, 0.15], [0, 16, 0.45], [0, 26, 0.15], [0, 34, 0.7], [0, 40, 1.1]]],
	"dorf": [5.2, "gravel", [[0, 40, 1.1], [0, 44, 1.7], [0, 48, 2.6], [0, 52, 3.7], [0, 55, 4.3], [0, 58, 4.5], [0.5, 62, 4.5], [-0.5, 76, 4.5], [0, 84, 4.5], [0, 87, 4.25], [0, 91, 3.6], [0, 95, 2.6], [0, 98, 1.5], [0, 101, 0.72]]],
	"scheiter": [5.0, "gravel", [[0, 101, 0.7], [0, 112, 0.7], [0, 124, 0.7]]],
	"arenaweg": [5.0, "gravel", [[0, 124, 0.7], [0, 128, 0.08], [0, 134, 0.0]]],
	"obst": [3.4, "gravel", [[-2, 12, 0.1], [-20, 11, 0.4], [-40, 11, 0.9], [-58, 13, 0.55], [-70, 24, 1.6], [-76, 40, 2.4], [-80, 52, 2.1]]],
	"obst_sued": [3.0, "gravel", [[-2, 12, 0.1], [-14, 5, 0.1], [-30, 0, 0.0], [-52, -2, 0.0], [-72, -3, 0.0], [-90, -3, 0.02], [-96, -1, 0.0]]],
	"muehle_west": [3.4, "gravel", [[-80, 52, 2.1], [-81, 62, 1.8], [-76, 70, 1.2], [-68, 74, 0.8], [-58, 74, 2.0], [-54, 74, 2.8], [-48, 74, 3.7], [-43, 75, 4.3], [-39.5, 75, 4.5]]],
	"koloss": [3.0, "gravel", [[-68, 74, 0.8], [-70, 90, 1.2], [-70, 102, 0.75], [-70, 114, 1.0]]],
	"eck": [2.6, "gravel", [[-70, 114, 1.0], [-80, 118, 1.6], [-90, 122, 2.0], [-95, 124, 2.2]]],
	"dorf_ost": [3.6, "gravel", [[20, 62, 4.5], [28, 63, 4.1], [36, 61, 3.3], [44, 58, 2.3], [52, 55, 1.3], [60, 54, 0.55], [64.5, 54, 0.0]]],
	"westufer_s": [3.2, "gravel", [[64.5, 54, 0.0], [64, 40, 0.15], [63.5, 26, 0.1], [64.2, 20, 0.0]]],
	"westufer_n": [3.2, "gravel", [[64.5, 54, 0.0], [63.5, 70, 0.15], [64, 86, 0.1], [64.2, 100, 0.0]]],
	"schleuse": [3.0, "gravel", [[64.2, 20, 0.0], [66, 8, 0.0], [69, -4.5, 0.0], [70, -6.5, 0.0]]],
	"fluss": [8.6, "felder_bett", [[70, -11, 0.0], [70, -3.5, 0.0], [70, -5.5, BETT], [70, 30, BETT], [70, 70, BETT], [70, 110, BETT], [70, 134, BETT]]],
	"ostufer": [3.2, "gravel", [[76, 20, 0.0], [80, 22, 0.5], [84, 28, 0.9], [86, 36, 1.1]]],
	"camp_nord": [3.2, "gravel", [[86, 36, 1.1], [90, 52, 1.6], [92, 72, 1.3], [90, 90, 1.0], [84, 102, 0.6], [76, 100, 0.0]]],
	"camp_mitte": [3.0, "gravel", [[86, 36, 1.1], [82, 54, 1.3], [78, 72, 1.1], [80, 88, 0.9], [84, 102, 0.6]]],
	"hohl": [3.4, "gravel", [[33, 101, 0.72], [35, 94, 0.3], [36, 78, 0.9], [36, 64, 0.5], [35, 50, 0.15], [34, 34, 0.7], [33, 20, 0.3], [32, 12, 0.05], [32, 7, 0.0]]],
	"hohl_sued": [3.0, "gravel", [[32, 7, 0.0], [22, 8, 0.03], [12, 8, 0.05], [2, 8, 0.05]]],
	# Westhänge: Schleife vom Obstgarten über die Warte zurück zu den Westfeldern
	"west_a": [3.6, "gravel", [[-96, -1, 0.0], [-106, 2, 1.2], [-116, 10, 3.6], [-126, 20, 6.5], [-130, 34, 9.0], [-128, 48, 11.0]]],
	"west_b": [3.6, "gravel", [[-128, 48, 11.0], [-122, 62, 10.0], [-114, 76, 8.5], [-108, 90, 7.0], [-104, 104, 5.5], [-99, 116, 3.8], [-95, 124, 2.2]]],
	"west_warte": [2.8, "gravel", [[-128, 48, 11.0], [-133, 56, 12.4], [-135, 64, 14.0], [-134, 69, 15.4], [-131, 71, 16.0]]],
	# Osthöhen: Schleife vom Flüchtlingslager auf den Ostkamm und zurück
	"ost_a": [3.6, "gravel", [[90, 52, 1.6], [102, 56, 3.4], [114, 64, 5.6], [124, 72, 7.8], [131, 82, 10.2], [134, 90, 11.5], [134, 98, 13.0]]],
	"ost_b": [3.6, "gravel", [[134, 98, 13.0], [128, 110, 11.5], [119, 116, 9.2], [109, 110, 6.6], [101, 100, 4.2], [90, 90, 1.0]]],
	"ost_sued": [3.2, "gravel", [[86, 36, 1.1], [98, 32, 2.0], [110, 38, 3.2], [118, 48, 4.2], [121, 58, 5.0], [114, 64, 5.6]]],
	# Südschleife: vom Feldrand über die Südkuppe zurück zum Obstgarten
	"sued_a": [3.4, "gravel", [[-2, 2, 0.05], [-8, -8, 0.4], [-22, -16, 1.6], [-38, -21, 3.0], [-54, -21, 4.0], [-68, -16, 4.4], [-82, -10, 3.2], [-94, -4, 2.4], [-96, -1, 0.0]]],
	# Nordschleife: von den Westfeldern über den Nordkamm zur Nordwarte
	"nord_a": [3.6, "gravel", [[-95, 124, 2.2], [-90, 140, 4.0], [-80, 156, 6.5], [-66, 172, 8.5], [-50, 186, 9.4], [-36, 200, 8.5]]],
	"nord_b": [3.2, "gravel", [[-36, 200, 8.5], [-22, 208, 6.0], [-4, 212, 5.0], [14, 210, 5.5], [34, 206, 7.5], [52, 199, 8.8], [64, 188, 8.0], [70, 176, 6.5]]],
}

# [x, z, Höhe, Radius, Belag ("" = nur ebnen und freihalten)]
const PLAETZE: = {
	"mulde": [0, -2, 0.0, 9.0, ""],
	"dorfplatz": [-2, 66, H_DORF, 13.0, "ground"],
	"scheiterplatz": [0, 112, H_FEUER, 11.0, "ground"],
	"arena": [0, 162, 0.0, 30.0, ""],
	"warte": [-131, 70, 16.0, 6.0, "ground"],
	"ostwarte": [134, 98, 13.0, 5.5, "ground"],
	"suedkuppe": [-58, -22, 4.0, 6.0, "ground"],
	"nordrast": [-36, 200, 8.5, 5.5, ""],
	"nordwarte": [70, 174, 6.5, 7.0, "ground"],
}

# Flächen, die der Fels freihält: [x0, z0, x1, z1, Art]
const ZONEN: = [
	[-40, 47, 28, 82, ZONE],          # Dorfplateau
	[-40, 100, 40, 124, ZONE],        # Scheiterhaufenfeld
	[-40, 17, -31, 27, ZONE],         # geheime Scheune
	[-4.5, 127, 4.5, 141, ZONE],      # Gang zur Arena
	[-4, 185, 4, 196, ZONE],          # Gang aus der Arena
	[-104, -12, -44, 40, ZONE],       # Obstgarten und Feldsonne
	[-104, 40, -75, 66, ZONE],        # Mühlenhügel
	[-72, 64, -42, 132, ZONE],        # Westfelder, Aschekoloss, Vogelscheuchen
	[77, 10, 101, 126, ZONE],         # Flüchtlingslager und Ostufer
	[28, 4, 40, 103, ZONE],           # Hohlweg
	[40, 108, 64, 131, ZONE],         # Ostfeld mit der Erntelaterne
	[-140, -4, -104, 128, ZONE],      # Westhänge mit der Warte
	[104, 44, 142, 124, ZONE],        # Osthöhen mit der Ostwarte
	[-100, -28, -30, 0, ZONE],        # Südschleife mit der Südkuppe
	[-100, 126, -32, 214, ZONE],      # Nordkamm bis zur Nordwarte
	[-34, 200, 78, 220, ZONE],        # Nordarm und Nordwarte
]

# Flache Kuppen und Senken, nur für die Höhe: [x, z, Höhe, Radius]
const FLACH: = [
	[0, -2, 0.0, 10.0], [4.5, 1, 0.0, 6.0],
	[-35.5, 22, 0.0, 6.0],
	[-95, -5, 0.0, 10.0], [-97, 4, 0.0, 8.0],
	[-84, 52, 2.1, 10.0], [-85, 59, 2.1, 5.0], [-90, 52, 2.1, 5.0],
	[-70, 114, 1.0, 9.0], [-53, 112, H_FEUER, 9.0], [-95, 124, 2.2, 6.0],
	[0, 162, 0.0, 29.0], [0, 131, 0.0, 9.0], [0, 190, 0.0, 11.0],
	[86, 36, 1.1, 8.0], [95, 34, 1.2, 6.0], [92, 6, 1.6, 7.0],
	[36, 13, 0.1, 4.0], [46, 121, 0.0, 8.0],
	[-128, 48, 11.0, 7.0], [-131, 70, 16.0, 8.0], [134, 98, 13.0, 8.0], [114, 64, 5.6, 6.0],
	[-114, 96, 7.5, 8.0], [117, 108, 8.4, 7.0],
	[-58, -22, 4.0, 7.0], [-36, 200, 8.5, 6.0], [70, 174, 6.5, 8.0], [-90, 140, 4.0, 6.0],
]
# Dorfplateau (zwei Reihen Kuppen) und Scheiterhaufenfeld (eine Reihe), damit die Fläche eben bleibt
const FLACH_REST: = [
	[-34, 56, H_DORF, 12.0], [-22, 56, H_DORF, 12.0], [-10, 56, H_DORF, 12.0], [2, 56, H_DORF, 12.0], [14, 56, H_DORF, 12.0],
	[-34, 70, H_DORF, 12.0], [-22, 70, H_DORF, 12.0], [-10, 70, H_DORF, 12.0], [2, 70, H_DORF, 12.0], [14, 70, H_DORF, 12.0],
	[-33, 112, H_FEUER, 12.0], [-22, 112, H_FEUER, 12.0], [-11, 112, H_FEUER, 12.0], [0, 112, H_FEUER, 12.0], [11, 112, H_FEUER, 12.0], [22, 112, H_FEUER, 12.0], [33, 112, H_FEUER, 12.0],
]

# Zusätzliche Höhen abseits der Wege: Hügel, Kuppen und Senken
const HOEHEN: = [
	[-20, -8, 3.0], [18, -10, 3.6], [-46, 24, 4.0], [30, 24, 4.6], [46, 40, 5.5], [60, 76, 6.4], [-60, 42, 6.2], [-70, 4, 2.4],
	[90, 4, 3.6], [96, 66, 6.2], [96, 118, 6.0], [56, 120, 4.2], [60, 16, 4.0], [-86, 92, 7.0], [-92, 20, 3.6], [-96, 40, 5.0],
	[24, 72, 3.3], [34, 48, 5.2], [-58, 6, 2.0], [-44, 58, 3.8], [-16, 94, 2.2], [-80, 140, 8.0], [92, 138, 8.0], [-62, 108, 2.6],
	[52, 132, 4.0], [30, 140, 7.0], [-30, 140, 7.0], [2, 144, 2.4], [-56, -6, 2.6], [64, -8, 2.4], [-24, 34, 2.0], [22, 34, 2.0],
	# Westhänge
	[-98, 52, 3.0], [-104, 60, 5.0], [-106, 74, 6.8], [-110, 58, 7.0], [-116, 42, 9.0], [-104, 90, 5.6], [-100, 104, 3.6], [-112, 30, 5.6],
	[-122, 38, 8.2], [-140, 60, 16.0], [-142, 82, 12.5], [-138, 104, 9.5], [-136, 30, 8.0], [-146, 46, 11.0], [-146, 18, 6.0], [-124, 118, 6.0],
	[-112, 122, 5.2], [-136, 118, 8.0],
	# Osthöhen
	[100, 50, 2.6], [106, 62, 4.2], [100, 72, 2.8], [104, 88, 3.8], [110, 96, 5.6], [124, 86, 10.0], [138, 80, 11.8], [140, 100, 13.2],
	[140, 120, 9.0], [118, 128, 7.8], [114, 46, 4.8], [104, 46, 3.4], [126, 64, 7.0], [146, 62, 10.0], [144, 92, 14.0], [132, 120, 10.0],
	[110, 122, 7.6],
	# Neues Umland: Südhügel und Nordkamm
	[-20, -14, 3.2], [18, -20, 3.8], [44, -12, 4.2], [-8, -26, 3.4], [-72, -26, 5.0], [-86, -18, 4.2], [70, -12, 3.6], [96, -18, 4.8],
	[-112, -18, 5.6], [-132, -22, 7.0], [-152, -12, 6.0], [112, -16, 5.4], [132, -20, 6.6], [152, -10, 6.0],
	[-112, 140, 6.5], [-124, 160, 9.0], [-106, 178, 9.5], [-118, 196, 10.5], [-96, 204, 10.0], [-86, 178, 11.0], [-72, 204, 9.5],
	[-60, 144, 7.5], [-48, 164, 8.5], [-56, 214, 8.0], [-24, 220, 9.0], [8, 222, 8.0], [30, 220, 9.5], [80, 206, 9.0], [88, 186, 8.5],
	[94, 166, 8.0], [56, 216, 10.0], [78, 152, 7.0], [-160, 80, 10.0], [-168, 110, 11.0], [-158, 150, 10.5], [-150, 180, 9.5],
	[160, 80, 10.0], [170, 110, 11.0], [166, 150, 10.5], [156, 182, 9.5], [176, 40, 9.0], [-176, 40, 9.0], [176, 0, 7.0], [-176, 0, 7.0],
	[140, 210, 9.0], [100, 214, 8.5],
]

static var _d: = PackedFloat32Array()
static var _art: = PackedByteArray()
static var _weit: = PackedFloat32Array()
static var _wand: = PackedFloat32Array()     # Abstand zur nächsten ZONE-Fläche (Felsrand)
static var _h: = PackedFloat32Array()
static var _wer: = PackedInt32Array()
static var _ecken: = PackedVector3Array()
static var _uv: = PackedVector2Array()
static var _idx: = PackedInt32Array()


static func build(w: World):
	w.environment({"top": Color(0.12, 0.075, 0.11), "hor": Color(0.92, 0.36, 0.1), "bottom": Color(0.2, 0.12, 0.09), "amb": Color(0.6, 0.45, 0.46), "amb_e": 1.35,
		"sun": Color(1.0, 0.57, 0.27), "sun_e": 2.25, "sun_rot": Vector3(SUN_PITCH, SUN_YAW, 0), "fog": Color(0.42, 0.2, 0.11), "fog_d": 0.0075,
		"vol_d": 0.01, "fog_sky": 0.12, "exposure": 1.15, "sat": 1.0})
	w.kill_y = -20
	w.shadow_reach = 1.4
	w.auto_occluders = false
	w.nav_slope = 36.0
	w.nav_climb = 0.25
	w.env.fog_height = -5.0
	w.env.fog_height_density = 0.08
	var t0: = Time.get_ticks_msec()
	_hoehenfeld()
	_belegen()
	_abstand()
	var t1: = Time.get_ticks_msec()
	_gelaende(w)
	var t2: = Time.get_ticks_msec()
	_pflaster(w)
	_sonne(w)
	_start(w)
	_erstes_feld(w)
	_dorf(w)
	_hohlweg(w)
	_scheiterhaufen(w)
	_arena(w)
	_westen(w)
	_muehle(w)
	_osten(w)
	_weg_und_raetsel(w)
	_abseits(w)
	_kulisse(w)
	_bewuchs(w)
	_gras(w)
	_westhuegel(w)
	_osthoehen(w)
	_umland(w)
	for p in [Vector3(-18, 0, 24), Vector3(14, 0, 30), Vector3(-10, 3.0, 70), Vector3(0, 0.7, 109), Vector3(70, 0.0, 40), Vector3(70, 0.0, 90), Vector3(-74, 0.5, 14), Vector3(-131, 1.5, 70), Vector3(-114, 1.0, 96), Vector3(134, 1.5, 98), Vector3(117, 1.0, 108), Vector3(-58, 4.0, -22), Vector3(-80, 6.5, 156), Vector3(14, 5.5, 210), Vector3(70, 6.5, 174)]:
		w.mist(ort(p.x, p.z, p.y + 0.8), Vector3(24, 2.5, 20), 0.06, Color(0.7, 0.45, 0.3))
	if OS.has_feature("editor"):
		print("Felder: Plan %d ms, Fels %d ms, Rest %d ms" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
	w.make_weather("ember")
	w.make_weather("glutasche")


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
	for k in FLACH:
		_stempel(gew, Vector3(k[0], k[2], k[1]), k[3], 3.0, 30.0)
	for k in FLACH_REST:
		_stempel(gew, Vector3(k[0], k[2], k[1]), k[3], 3.0, 30.0)
	for n in WEGE:
		for e in strecke(WEGE[n][2], 2.5):
			_stempel(gew, e[0], 0.0, 4.0, 2.5)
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
	m.set_shader_parameter("gras_ton", Vector3(0.68, 0.58, 0.3))
	m.set_shader_parameter("stein_ton", Vector3(0.63, 0.53, 0.44))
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
	_wand.resize(NX * NZ)
	for c in NX * NZ:
		_wand[c] = 999.0 if _art[c] == ZONE else 0.0
	for j in range(1, NZ - 1):
		for i in range(1, NX - 1):
			var c: = j * NX + i
			_wand[c] = minf(_wand[c], minf(minf(_wand[c - 1], _wand[c - NX]) + 1.0, minf(_wand[c - NX - 1], _wand[c - NX + 1]) + 1.414))
	for j in range(NZ - 2, 0, -1):
		for i in range(NX - 2, 0, -1):
			var c: = j * NX + i
			_wand[c] = minf(_wand[c], minf(minf(_wand[c + 1], _wand[c + NX]) + 1.0, minf(_wand[c + NX + 1], _wand[c + NX - 1]) + 1.414))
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
		# Nahe Wegen und Plätzen bleibt der Fels tief; im offenen Feld nur flache Kuppen,
		# an den Rändern der ZONE-Flächen ein steiler Felsrand als natürliche Grenze
		rel = minf(rel, -0.14 + maxf(0.0, d - 1.7) * 0.9)
		rel = minf(rel, 1.2 + 1.1 * maxf(0.0, 9.0 - _wand[c]))
		p.y = feld(p.x, p.z) + rel
		v[i] = p
		# Trampelerde neben Wegen, Plätzen und Mauern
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


# ---------------------------------------------------------------- Beläge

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


# ---------------------------------------------------------------- Kleine Helfer

# Laternenpfahl mit rotem Wimpel: so liest man den Hauptweg auch von weitem
static func _wegmarke(w: World, x: float, z: float, lit: = true):
	var p: = ort(x, z)
	w.hw("post_lantern", p, PI / 2 if x > 0 else -PI / 2, 1.15, 0.22)
	var f = w.deco_box(p + Vector3(0, 2.9, 0), Vector3(0.05, 0.75, 0.42), "wood", Vector3(0, w.rf(-0.4, 0.4), 0))
	f.get_child(0).material_override = Lib.named("cloth_red")
	w.deco_box(p + Vector3(0, 1.6, 0), Vector3(0.1, 3.3, 0.1), "wood")
	if lit:
		w.glow(p + Vector3(0, 2.3, 0), Color(1.0, 0.72, 0.36), 1.3, 7.0)

static func _wegweiser(w: World, pos: Vector3, yaw: float, title: String, lines: Array):
	w.deco_box(pos + Vector3(0, 0.9, 0), Vector3(0.16, 1.8, 0.16), "wood")
	for i in 2:
		w.deco_box(pos + Vector3(0, 1.62 - i * 0.34, 0), Vector3(1.25, 0.26, 0.06), "wood", Vector3(0, yaw + i * 1.4, i * 0.05 - 0.03))
	var n = Interactable.new(G.t("Lesen: ") + G.t(title), func(): G.main.menus.dialog(title, lines, Callable()), 0.4)
	w.add_child(n)
	n.position = pos

static func _zaun(w: World, x: float, z: float, yaw: float, broken: = false):
	var p: = ort(x, z)
	w.plant("v_zaun_kaputt" if broken else "v_zaun", p, 1.0, yaw)
	if not broken:
		w.box(p + Vector3(0, 0.6, 0), Vector3(3.0, 1.2, 0.18), "wood", Vector3(0, yaw, 0), true, false)

static func _haus(w: World, x: float, z: float, yaw: float, typ: String):
	w.ruine(typ, ort(x, z), yaw, {"gut": 1.05, "haus": 1.15, "turm": 1.2, "huette": 1.3}[typ])

# Rauchsäule über Brandherden, auch aus der Ferne ein Wegzeichen
static func _rauch(w: World, p: Vector3, s: = 1.0):
	var r = Fx.particles(Color(0.12, 0.08, 0.07, 0.4), 26, 1.5 * s, 9.0, false, "smoke.png")
	r.direction = Vector3.UP
	r.spread = 8.0
	r.initial_velocity_min = 0.8 * s
	r.initial_velocity_max = 1.4 * s
	r.gravity = Vector3(0.22, 0.12, 0.1)
	r.preprocess = 9.0
	r.visibility_aabb = AABB(Vector3(-12, -2, -12), Vector3(30, 30, 30))
	w.deco.add_child(r)
	r.position = p

static func _zelt(w: World, pos: Vector3, yaw: float, cloth: = "cloth"):
	var b = Basis(Vector3.UP, yaw)
	for s in [-1.0, 1.0]:
		var m = w.deco_box(pos + b * Vector3(s * 0.85, 1.05, 0), Vector3(0.08, 2.7, 3.2), "wood", Vector3(0, yaw, s * 0.68))
		m.get_child(0).material_override = Lib.named(cloth)
	w.deco_box(pos + Vector3(0, 2.15, 0), Vector3(0.14, 0.14, 3.5), "wood", Vector3(0, yaw, 0))
	w.box(pos + b * Vector3(0, 0.9, -0.3), Vector3(1.9, 1.8, 2.4), "wood", Vector3(0, yaw, 0), true, false)

static func _enemy(w: World, typ: String, x: float, z: float, yaw: = 0.0, hoch: = 0.1):
	w.enemy(typ, ort(x, z, hoch), yaw)


# ---------------------------------------------------------------- Die Sonne

static func _sonne(w: World):
	# Die Sonne selbst: eine große, ruhende Scheibe knapp über dem Horizont
	var dir = Basis.from_euler(Vector3(-0.17, SUN_YAW, 0)) * Vector3(0, 0, 1)
	for k in [[190.0, Color(1.0, 0.42, 0.12, 0.34), "soft.png"], [74.0, Color(1.0, 0.62, 0.22, 0.6), "soft.png"], [34.0, Color(1.7, 1.05, 0.55, 1.0), "soft.png"], [20.0, Color(1.9, 1.5, 0.95, 1.0), "flare.png"]]:
		var q = QuadMesh.new()
		q.size = Vector2(k[0], k[0])
		var m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.albedo_texture = Lib.tex(k[2])
		m.albedo_color = k[1]
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.disable_fog = true
		var mi = MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 400.0
		w.deco.add_child(mi)
		mi.position = Vector3(0, 0, 55) + Vector3(0, feld(0, 20), 0) + dir * 430.0


# ---------------------------------------------------------------- Hauptweg

static func _start(w: World):
	w.spawn("f_start", ort(0, -2.5, 0.1), 0.0)
	w.bonfire("f_rand", ort(4.5, 1), "Feldrand")
	w.note("f1", ort(-4, 4, 0.6))
	w.plant("v_karren_kaputt", ort(-9, 2), 1.1, 0.7)
	w.cylinder_col(ort(-9, 2), 1.0, 1.4)
	w.plant("v_heuhaufen1", ort(10, -4), 1.0, -100.0, 1.1)
	w.plant("v_ballen", ort(8.2, -5.6), 1.0, 0.5, 0.7)
	for p in [[-3.6, 8], [2.6, 20], [-4.2, 34.5]]:
		_wegmarke(w, p[0], p[1])
	_wegweiser(w, ort(-3.8, 11.5), 0.3, "Wegweiser am Feldrand", ["Geradeaus: das Dorf.", "Westen: Obstgarten und Mühle.", "Darunter, mit Kohle: »Geh nicht in den Weizen. Er bewegt sich ohne Wind.«"])
	# Weit im Osten: ein Hügel mit einer einzelnen toten Eiche als Wegzeichen
	w.hw("tree_dead_large", ort(14, -8, -0.2), 0.6, 1.25, 0.5)


static func _erstes_feld(w: World):
	w.plant("v_scheuche", ort(-12, 18), 1.15, 2.8)
	w.plant("v_scheuche", ort(14, 28), 1.1, -2.6)
	w.prop("wreck_siege", ort(17, 17), 0.5, Vector3.ONE, true)
	w.plant("v_karren", ort(-6, 31), 1.1, 2.0)
	w.cylinder_col(ort(-6, 31), 1.0, 1.4)
	Areas2._gallows(w, ort(8, 36), 0.3)
	_enemy(w, "burned", -9, 16)
	_enemy(w, "burned", -11, 22)
	_enemy(w, "firedog", 10, 22)
	_enemy(w, "reaper", -18, 30)
	_enemy(w, "penitent", 1, 34)
	w.item("f_glut1", ort(21, 15), "glut", 2, "Glutsteine x2")
	w.item("f_runes1", ort(-27, 36), "runes", 3200, "Verlorene Seele (3200 Runen)")

	# Feldzäune am Wegrand
	for x in [-30.0, -27.0, -24.0, -18.0, -15.0, -12.0, -9.0]:
		_zaun(w, x, 8.4, 0.0, int(x) % 4 == 0)
	for x in [6.5, 9.5, 15.5, 18.5, 21.5, 24.5]:
		_zaun(w, x, 8.4, 0.0, int(x) % 3 == 0)
	for z in [10.0, 13.0, 19.0, 28.0, 31.0]:
		_zaun(w, -4.6, z, PI / 2, int(z) % 5 == 0)
		_zaun(w, 4.6, z + 1.0, PI / 2, int(z) % 4 == 0)
	for p in [Vector2(-24, 14), Vector2(-27, 16.2), Vector2(22, 33)]:
		w.plant("v_heuhaufen2", ort(p.x, p.y), w.rf(0.9, 1.3), -100.0, 1.0)
	w.plant("v_ballen", ort(24.5, 31), 1.0, 1.2, 0.7)

	# Geheime Scheune im Westen: von außen nur eine Mauer im Hang
	var h: float = feld(-35.5, 22) - 0.14
	w.wall(Vector2(-39, 18), Vector2(-32, 18), h, 4.6, "brick_dark")
	w.wall(Vector2(-39, 26), Vector2(-32, 26), h, 4.6, "brick_dark")
	w.wall(Vector2(-32, 18), Vector2(-32, 20), h, 4.6, "brick_dark")
	w.wall(Vector2(-32, 24), Vector2(-32, 26), h, 4.6, "brick_dark")
	w.wall(Vector2(-39, 18), Vector2(-39, 20), h, 4.6, "brick_dark")
	w.wall(Vector2(-39, 24), Vector2(-39, 26), h, 4.6, "brick_dark")
	w.box(Vector3(-35.6, h + 4.6, 22), Vector3(8.4, 0.4, 9.2), "wood", Vector3.ZERO, true, true)
	for x in [-39.0, -32.0]:
		w.wall(Vector2(x, 20), Vector2(x, 24), h, 4.6, "brick_dark")
	w.illusory_wall("f_secret", Vector3(-32, h + 2.3, 22), Vector3(0.82, 4.6, 4.0), "brick_dark")
	w.chest("f_scherbe", ort(-37.5, 22) + Vector3(0, -0.1, 0), PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	Areas2._candles(w, ort(-38, 24.5), 1.2)
	for p in [Vector2(-37, 19.3), Vector2(-34, 24.8)]:
		w.plant("v_ballen", ort(p.x, p.y), 0.9, w.rf(-0.3, 0.3))


# ---------------------------------------------------------------- Das verbrannte Dorf

static func _dorf(w: World):
	w.bonfire("f_dorf", ort(-6, 86), "Das verbrannte Dorf")
	for p in [[-3.8, 49], [4.0, 62], [-4.0, 77], [3.8, 88]]:
		_wegmarke(w, p[0], p[1])
	for h in [[-13.0, 54.0, 1.6, "haus"], [12.0, 57.0, -1.5, "huette"], [-28.0, 66.0, 1.3, "gut"], [15.0, 72.0, -1.8, "haus"], [-13.0, 78.0, 1.5, "turm"], [17.0, 85.0, -1.4, "gut"], [-32.0, 84.0, 0.3, "huette"]]:
		_haus(w, h[0], h[1], h[2], h[3])
	for p in [[-8, 60], [7, 66], [-18, 72], [20, 63]]:
		w.prop("burnt_beam", ort(p[0], p[1], -0.05), w.rf(0, TAU), Vector3.ONE, true)
	Areas2._gallows(w, ort(-9, 68), PI / 2)
	Areas2._gallows(w, ort(8, 78), PI / 2)
	w.plant("v_karren_kaputt", ort(6, 50), 1.1, 0.4)
	w.cylinder_col(ort(6, 50), 1.0, 1.4)
	# Dorfbrunnen, ausgetrocknet
	var br: = ort(-8, 74)
	for i in 14:
		var a = i * TAU / 14
		w.deco_box(br + Vector3(sin(a) * 1.3, 0.4, cos(a) * 1.3), Vector3(0.62, 0.8, 0.3), "stone", Vector3(0, a, 0))
	for x in [-1.3, 1.3]:
		w.deco_box(br + Vector3(x, 1.3, 0), Vector3(0.16, 2.6, 0.16), "wood")
	w.deco_box(br + Vector3(0, 2.6, 0), Vector3(3.2, 0.14, 0.7), "wood", Vector3(0.2, 0, 0.04))
	w.deco_box(br + Vector3(0, 0.1, 0), Vector3(2.0, 0.08, 2.0), "felder_bett")
	w.cylinder_col(br, 1.45, 1.0)
	for x in [-34.0, -31.0, -28.0, -22.0, -19.0]:
		_zaun(w, x, 62.5, 0.0, int(x) % 3 == 0)
	for p in [[-34, 50], [21, 50]]:
		w.plant("v_heuhaufen1", ort(p[0], p[1]), 1.0, -100.0, 1.1)
	_enemy(w, "cultist", -6, 57)
	_enemy(w, "archer", 10, 64)
	_enemy(w, "archer", -22, 60)
	_enemy(w, "brute", 0, 72)
	_enemy(w, "penitent", -16, 66, PI / 2)
	_enemy(w, "knight", 19, 79)
	_enemy(w, "priest", 22, 79)
	_enemy(w, "burned", -25, 75)
	w.item("f_tropfen", ort(22, 88), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.item("f_knives", ort(-36, 70), "knives", 5, "Wurfmesser x5")
	w.note("f2", ort(-9, 57, 0.6))


# ---------------------------------------------------------------- Hohlweg, Feuerschneise, Arena

static func _hohlweg(w: World):
	# Hohlweg im Osten: Gitter am Südende = Abkürzung zurück zum Feldrand
	w.gate_and_lever("f_short", ort(32, 10), 0.0, ort(36, 13))
	# Osttor des Dorfes: verriegelt, bis man im Dorf den Riegel hebt
	var bo = ["f_dorf", "f_prinz"]
	w.barrier("fe_ost", ort(40.7, 59.8), -1.212, 18.0, 4.8, "holz", bo)
	w.lever("fe_ost", ort(32.2, 63.8), "Der Riegel springt. Das Osttor des Dorfes schwingt auf.", "Riegel heben", "hebel", bo)
	w.locked_hint("fe_ost", ort(44.6, 58.2), "Osttor untersuchen", "Von außen verriegelt. Ein Seil führt ins Dorf.", bo)
	# Der Hohlweg ist breiter als das Gitter: eingestürzte Feldmauern schließen die Lücken
	for s in [[27.2, 29.95], [34.1, 40.8]]:
		w.wall(Vector2(s[0], 10.0), Vector2(s[1], 10.0), -0.6, 4.2, "stone", 0.8)
		w.prop("rock%d" % (int(absf(s[0])) % 4), Vector3((s[0] + s[1]) * 0.5, 0.1, 10.9), 0.4 * s[0], Vector3(0.85, 0.95, 0.7), false, {"stone": "rock_dark"})
	_enemy(w, "firedog", 34, 55)
	_enemy(w, "cultist", 34, 30)
	w.item("f_glut2", ort(38, 70), "glut", 2, "Glutsteine x2")
	for z in [24.0, 46.0, 68.0, 90.0]:
		w.prop("burnt_beam", ort(38, z, -0.05), w.rf(0, TAU))


static func _scheiterhaufen(w: World):
	var n = 0
	for z in [103.0, 115.0]:
		for x in [-24.0, -16.0, -8.0, 8.0, 16.0, 24.0]:
			w.prop("pyre", ort(x, z), w.rf(0, TAU), Vector3.ONE, true)
			if n % 4 == 1:
				Fx.fire(w.deco, ort(x, z, 1.6), 1.8, Color(1.0, 0.4, 0.08), true)
				_rauch(w, ort(x, z, 3.5), 0.8)
			n += 1
	for p in [[-3.8, 106], [3.8, 118]]:
		_wegmarke(w, p[0], p[1])
	for x in [-33.0, -29.0, 32.0]:
		Areas2._wheel(w, ort(x, 110), 0.2 * x)
	Areas2._gallows(w, ort(-33, 122), 0.0)
	_enemy(w, "reaper", -4, 110)
	_enemy(w, "reaper", 20, 110)
	_enemy(w, "burned", -19, 108)
	_enemy(w, "burned", -22, 110)
	_enemy(w, "knight", 3, 122)
	_enemy(w, "firedog", -30, 118)
	w.note("f3", ort(6, 124, 0.6))
	for x in [-5.0, 5.0]:
		w.brazier(ort(x, 125.5))


static func _arena(w: World):
	var c: = ARENA
	w.arena(c, 24.0, 128.0, {"mat": "rock_dark", "floor": "ground", "h": 11.0, "deco": "pyre"})
	for i in 36:
		var a = i * TAU / 36
		if abs(angle_difference(a, PI)) < 0.45:
			continue
		var d = Vector3(sin(a), 0, cos(a))
		w.box(c + d * 28.0 + Vector3(0, 2.5, 0), Vector3(5.5, w.rf(10, 16), 3.5), "rock_dark", Vector3(0, a, 0), false)
	for i in 60:
		var a = w.rf(0, TAU)
		w.deco_box(c + Vector3(sin(a), 0, cos(a)) * w.rf(14, 22) + Vector3(0, 0.05, 0), Vector3(w.rf(0.5, 2.2), 0.09, 0.14), "wood", Vector3(0, w.rf(0, TAU), 0))
	w.fog(Vector3(0, 0, 131), 9.4, "prinz", c + Vector3(0, 0.1, 9), c, 23.6)
	if G.flag("boss_prinz"):
		w.bonfire("f_prinz", c + Vector3(0, 0, 9), "Thron aus Asche")
	# Die Sonne, die nicht untergeht, hinter dem Thron aus Asche
	w.moon(Vector3(-55, 62, 430), 24.0, Color(1.6, 0.85, 0.3))


# ---------------------------------------------------------------- Westen: Obstgarten und Gehöft

static func _westen(w: World):
	var red = AREA_RED
	var i = 0
	for x in range(-92, -46, 8):
		for z in range(-2, 34, 8):
			i += 1
			if art(x + 3, z + 3) != FREI:
				continue
			w.nature("DeadTree_%d" % (1 + i % 4), ort(x + w.rf(-1, 1), z + w.rf(-1, 1), -0.15), w.rf(0.7, 1.1), -100.0, 0.45)
	for p in [[-43.5, 13], [-67.5, 26], [-73, 47], [-86, 56]]:
		_wegmarke(w, p[0], p[1])
	for h in [[-60.0, 46.0, 0.4, "gut"], [-52.0, 62.0, -1.2, "haus"], [-90.0, 88.0, 1.6, "turm"], [-72.0, 100.0, 3.0, "huette"]]:
		_haus(w, h[0], h[1], h[2], h[3])
	for p in [Vector2(-56, 52), Vector2(-66, 94), Vector2(-82, 96), Vector2(-48, 84), Vector2(-32, 4)]:
		var yaw = w.rf(0, TAU)
		var q: = ort(p.x, p.y)
		w.plant("v_karren_kaputt" if int(p.x) % 4 == 0 else "v_karren", q, 1.1, yaw)
		w.cylinder_col(q, 1.0, 1.4)
	for x in range(-96, -44, 3):
		if x > -72 and x < -66:
			continue           # Durchfahrt
		_zaun(w, x, 34.5, 0.0, x % 4 == 0)
	for p in [[-62, 14], [-78, 76], [-50, 104]]:
		w.plant("v_scheuche", ort(p[0], p[1]), 1.15, w.rf(0, TAU))
	Areas2._gallows(w, ort(-70, 74), 0.4)
	for k in 6:
		w.prop("pyre", ort(-96.5, 90.0 + k * 6.0), k, Vector3.ONE, true)
	for p in [[-46, 10], [-46, 75], [-76, 58], [-92, 112]]:
		w.brazier(ort(p[0], p[1]), red)
	for p in [[-55, 44], [-58, 66], [-93, 68], [-48, 118]]:
		w.plant("v_heuhaufen1", ort(p[0], p[1]), w.rf(0.9, 1.25), -100.0, 1.1)
	for p in [[-63, 50], [-87, 84], [-69, 104]]:
		w.plant("v_ballen", ort(p[0], p[1]), 1.0, w.rf(0, TAU), 0.7)
	_rauch(w, ort(-90, 88, 3.5))
	w.litter(-99, -8, -42, 128, 0, 70, "stone")
	w.litter(-95, 70, -46, 110, 0, 40, "wood")
	_enemy(w, "aschekoloss", -70, 114, PI / 2)
	_enemy(w, "burned", -62, 24, PI / 2)
	_enemy(w, "firedog", -84, 18, PI / 2)
	_enemy(w, "reaper", -88, 64, PI / 2)
	_enemy(w, "spear", -60, 78, PI / 2)
	_enemy(w, "burned", -78, 104, 0.0)
	w.item("f_muehle", ort(-90, 52), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.item("f_runes2", ort(-97, 4), "runes", 3800, "Verlorene Seele (3800 Runen)")
	w.chest("f_koloss", ort(-95, 124), PI, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")


# ---------------------------------------------------------------- Die Windmühle

static func _muehle(w: World):
	var m: = ort(MUEHLE.x, MUEHLE.z)
	for n in ["muehle_turm", "muehle_galerie", "muehle_kappe", "muehle_innen"]:
		w.plant(n, m, 1.0, 0.0)
	# Mauerring als Kollision, die Tür bei +x bleibt offen
	for i in 18:
		var a = i * TAU / 18
		if abs(angle_difference(a, PI / 2)) < 0.3:
			continue
		var d = Vector3(sin(a), 0, cos(a))
		w.box(m + d * 3.5 + Vector3(0, 4.8, 0), Vector3(1.32, 9.6, 0.5), "stone", Vector3(0, a, 0), true, false)
	Areas2._solid(w, m + Vector3(0, 4.8, 0), Vector3(6.4, 0.3, 6.4), "wood", false)
	w.cylinder_col(m, 1.05, 1.2)
	w.deco_box(m + Vector3(0, 0.02, 0), Vector3(5.6, 0.04, 5.6), "wood")
	w.deco_box(m + Vector3(0, 0.02, 0), Vector3(5.6, 0.04, 5.6), "wood", Vector3(0, PI / 4, 0))
	w.deco_box(m + Vector3(0, -0.4, 0), Vector3(6.4, 0.8, 6.4), "stone")

	# Flügel drehen sich langsam, nach dem Lösen der Winde schneller
	var hub = Node3D.new()
	hub.set_script(load("res://scripts/world/drehen.gd"))
	hub.set_meta("dynamic", true)
	w.deco.add_child(hub)
	hub.position = m + Vector3(5.3, 10.75, 0)
	hub.add_child(Lib.prop("muehle_fluegel"))
	Lib.follow(hub)
	w.deco_box(m + Vector3(4.2, 10.75, 0), Vector3(2.4, 0.42, 0.42), "wood")
	w.when_open("fe_west", ["f_dorf", "f_prinz"], func(_a: bool): hub.speed = 0.42)

	w.glow(m + Vector3(0.5, 3.0, -1.8), Color(1.0, 0.6, 0.3), 1.5, 7.0)
	w.lantern(m + Vector3(6.0, 0, 3.6), Color(1.0, 0.68, 0.34), 2.0)
	w.plant("saecke", m + Vector3(5.2, 0, -3.4), 1.0, 0.6, 0.6)
	w.plant("saecke", m + Vector3(-1.2, 0, -2.5), 0.85, 2.0)
	for k in [[Vector3(6.8, 0, -1.9), 0.0], [Vector3(2.4, 0, 6.6), 1.0]]:
		w.plant("v_ballen", m + k[0], 1.0, k[1], 0.7)
	w.deco_box(m + Vector3(7.5, 0.12, 4.5), Vector3(0.22, 0.22, 4.6), "wood", Vector3(0.0, 0.7, 0))
	for i in 3:
		w.deco_box(m + Vector3(7.0 + i * 0.5, 0.06, 4.0 + i * 0.55), Vector3(1.5, 0.05, 0.1), "wood", Vector3(0, 2.3, 0))
	var stein = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 0.95
	cm.bottom_radius = 0.95
	cm.height = 0.36
	cm.radial_segments = 20
	stein.mesh = cm
	stein.material_override = Lib.world("stone")
	w.deco.add_child(stein)
	stein.position = m + Vector3(3.4, 0.7, -4.1)
	stein.rotation = Vector3(PI / 2 - 0.35, 0.9, 0)
	# Weg vom Hof zur Mühle: ein Baum, der den Blick auf die Mühle freigibt
	w.hw("tree_dead_large", ort(-78, 38, -0.2), 0.4, 1.2, 0.5)


# ---------------------------------------------------------------- Osten: Flussbett und Flüchtlingslager

static func _osten(w: World):
	var red = AREA_RED
	for k in 100:
		var s = -1.0 if k % 2 == 0 else 1.0
		var z = -1.0 + k * 1.3
		if abs(z - 54) < 5 or abs(z - 93) < 4 or abs(z - 20) < 3 or abs(z - 100) < 3:
			continue
		if k % 3 == 0:
			w.prop("rock%d" % (k % 4), ort(70 + s * w.rf(4.4, 5.6), z, -0.1), w.rf(0, TAU), Vector3.ONE * w.rf(0.35, 0.75), false, {"stone": "rock_dark"})
		else:
			w.plant("v_stein%d" % (1 + k % 2), Vector3(70 + s * w.rf(1.0, 4.4), BETT + 0.05, z + w.rf(-0.6, 0.6)), w.rf(0.6, 1.5))
	# Holzstege über den Fluss, mit kleinen Rampen auch von der Sohle aus
	for z in [20.0, 100.0]:
		w.plant("v_steg", Vector3(70, 0.08, z), 1.0, 0.0)
		w.box(Vector3(70, 0.0, z), Vector3(11.4, 0.14, 3.5), "wood", Vector3.ZERO, true, false)
		for s in [-1.0, 1.0]:
			w.ramp(Vector3(70, BETT, z + s * 2.9), Vector3(70, 0.07, z + s * 1.7), 7.6, "wood", false)
	for p in [[43.5, 56.5], [61, 37], [65, 2], [64, 76], [45, 102]]:
		_wegmarke(w, p[0], p[1])

	for k in [[82.0, 16.0, 0.3], [90.0, 22.0, -0.5], [84.0, 30.0, 1.8], [92.0, 40.0, 0.0], [80.0, 42.0, 2.5]]:
		_zelt(w, ort(k[0], k[1]), k[2], "cloth" if int(k[0]) % 4 == 0 else "leather")
	for p in [[86, 26], [86, 37]]:
		var q: = ort(p[0], p[1])
		w.brazier(q, red)
		for k in 4:
			w.dungeon(["stool", "barrel_small", "box_small", "keg"][k], q + Vector3(cos(k * 1.6) * 2.2, 0, sin(k * 1.6) * 2.2), k, 0.7)
	for h in [[84.0, 72.0, -1.4, "haus"], [54.0, 84.0, 1.3, "gut"], [90.0, 112.0, -1.6, "huette"], [52.0, 16.0, 1.4, "turm"]]:
		_haus(w, h[0], h[1], h[2], h[3])
	Areas2._gallows(w, ort(56.5, 40), PI / 2)
	Areas2._gallows(w, ort(56.5, 46), PI / 2)
	w.prop("wreck_siege", ort(86, 58), 0.8, Vector3.ONE, true)
	w.prop("wreck_siege", ort(52, 68), 2.2, Vector3.ONE, true)
	for k in 14:
		w.nature("DeadTree_%d" % (1 + k % 4), ort(98.0 if k % 2 == 0 else 43.5, -3.0 + k * 9.6, -0.15), w.rf(0.8, 1.2), -100.0, 0.45)
	for x in [56.0, 62.0, 80.0, 86.0]:
		Areas2._wheel(w, ort(x, 122), x)
	for p in [[45, 54], [45, 100], [76, 90], [63.5, 5.5]]:
		w.brazier(ort(p[0], p[1]), red)
	for p in [[78, 3], [94, 76], [48, 112]]:
		w.plant("v_heuhaufen1", ort(p[0], p[1]), 1.0, -100.0, 1.1)
	for x in [78.0, 81.0, 84.0, 90.0, 93.0]:
		_zaun(w, x, 80, 0.0, int(x) % 3 == 0)
	w.plant("v_scheuche", ort(88, 100), 1.15, -2.2)
	_rauch(w, ort(54, 84, 3.5))
	w.litter(41, -8, 64, 128, 0, 60, "stone")
	w.litter(76, -8, 99, 128, 0, 40, "stone")
	w.litter(66, -1, 74, 128, BETT, 12, "bone")
	_enemy(w, "burned", 70, 34, PI, -0.15)
	_enemy(w, "cultist", 78, 62, -PI / 2)
	_enemy(w, "knight", 70, 80, PI, -0.15)
	_enemy(w, "firedog", 88, 92, PI)
	_enemy(w, "archer", 92, 66, -PI / 2)
	_enemy(w, "brute", 84, 118, PI)
	w.item("f_glut3", ort(96, 14), "glut", 3, "Glutsteine x3")
	w.item("f_knives2", ort(96, 124), "knives", 8, "Wurfmesser x8")
	w.chest("f_lager", ort(95, 34), -PI / 2, "glut", 3, "Glutsteine x3")
	w.npc("hedda", ort(-11, -3), 0.8)


# ---------------------------------------------------------------- Hauptweg: Palisade, Feuerwand

# Natürlicher Felsrand statt glatter Kistenwände: eine Kette großer, versetzt
# überlappender Felsblöcke mit unruhiger Krone. Die Sperre darunter bleibt unsichtbar.
static func _felsrand(w: World, a: Vector2, b: Vector2, hoehe: float, seed: int, sperre: Vector3, groesse: Vector3, dreh: = Vector3.ZERO, dick: = 5.2):
	w.box(sperre, groesse, "rock_dark", dreh, true, false)
	var r = RandomNumberGenerator.new()
	r.seed = seed
	var d = b - a
	var l = d.length()
	if l < 2.0:
		return
	var dir = d / l
	var quer = Vector2(-dir.y, dir.x)
	var yaw = atan2(-dir.y, dir.x)
	var n = maxi(1, ceili((l - 3.0) / 4.3))
	for i in n + 1:
		var t = clampf((1.5 + i * (l - 3.0) / n) / l, 0.0, 1.0)
		var rand = smoothstep(0.0, 0.12, t) * smoothstep(0.0, 0.12, 1.0 - t)
		var hoch = hoehe * lerpf(0.42, 1.0, rand) * r.randf_range(0.72, 1.3)
		var p = a + d * t + quer * r.randf_range(-0.6, 0.6)
		var sy = hoch / 1.3
		var sx = lerpf(2.2, r.randf_range(4.0, 5.6), rand)
		var sz = dick / 2.35 * r.randf_range(0.9, 1.1)
		w.prop("rock%d" % (i % 4), Vector3(p.x, feld(p.x, p.y) - 1.0 + 0.45 * sy, p.y), yaw + r.randf_range(-0.28, 0.28), Vector3(sx, sy, sz), false, {"stone": "rock_dark"})
	# Brocken am Fuß, die den Übergang in den Boden weich machen
	var m = maxi(2, ceili(l / 5.5))
	for i in m:
		var t = (i + 0.5) / m
		var seite = 1.0 if i % 2 == 0 else -1.0
		var p = a + d * t + quer * seite * r.randf_range(dick * 0.5 - 0.4, dick * 0.5 + 1.2)
		var sy = r.randf_range(0.8, 1.7)
		w.prop("rock%d" % ((i + 1) % 4), Vector3(p.x, feld(p.x, p.y) - 0.25 + 0.45 * sy, p.y), r.randf_range(0, TAU), Vector3(r.randf_range(0.9, 1.9), sy, r.randf_range(0.9, 1.6)), false, {"stone": "rock_dark"})

# Unregelmäßige Palisade aus einzelnen, verschieden hohen und schief gesetzten Pfählen.
# Die Kollision bleibt ein gerader Quader wie bei der alten Mauer, damit die Sperre gleich bleibt.
static func _palisade(w: World, a: Vector2, b: Vector2, y: float, h: float, seed: int):
	var d = b - a
	var l = d.length()
	if l < 1.0:
		return
	var dir = d / l
	var quer = Vector2(-dir.y, dir.x)
	var ang = -atan2(d.y, d.x)
	var c = (a + b) * 0.5
	# unsichtbare Sperre, gleiche Maße wie die alte Wand
	w.box(Vector3(c.x, y + h * 0.5, c.y), Vector3(l, h, 0.8), "wood", Vector3(0, ang, 0), true, false)
	var r = RandomNumberGenerator.new()
	r.seed = seed
	var mats = [
		Lib.wmat("palisade_alt", "wood_alb.jpg", "wood_nrm.jpg", 0.55, Color(0.34, 0.27, 0.22), 0.92),
		Lib.wmat("palisade_grau", "wood_alb.jpg", "wood_nrm.jpg", 0.55, Color(0.25, 0.21, 0.18), 0.94),
		Lib.wmat("palisade_verkohlt", "wood_alb.jpg", "wood_nrm.jpg", 0.55, Color(0.13, 0.105, 0.095), 0.95),
	]
	# Pfähle: leicht versetzt, mal fehlend, mal abgebrochen, oben zugespitzt
	var step = 0.64
	var n = int(l / step)
	for i in n + 1:
		var t = (i + 0.5) / (n + 1)
		if i > 0 and i < n and r.randf() < 0.05:
			continue
		var p = a + d * t + quer * r.randf_range(-0.14, 0.14)
		var gy = feld(p.x, p.y)
		var base = minf(y, gy) - 1.2
		var kaputt = i > 0 and i < n and r.randf() < 0.09
		var bh = h * (r.randf_range(0.52, 0.72) if kaputt else r.randf_range(0.74, 1.04))
		var bx = r.randf_range(0.46, 0.64)
		var bz = r.randf_range(0.34, 0.48)
		var oben = y + bh
		var neigung = Vector3(r.randf_range(-0.04, 0.04), ang + r.randf_range(-0.13, 0.13), r.randf_range(-0.035, 0.035) + (r.randf_range(-0.18, 0.18) if kaputt else 0.0))
		var mi_mat = mats[r.randi() % (3 if r.randf() < 0.75 else 2)]
		var pfahl = w.deco_box(Vector3(p.x, (base + oben) * 0.5, p.y), Vector3(bx, oben - base, bz), "wood", neigung)
		pfahl.get_child(0).material_override = mi_mat
		if not kaputt and r.randf() < 0.55:
			var seite = bx * 0.76
			var spitze = w.deco_box(Vector3(p.x, oben + seite * 0.5, p.y), Vector3(seite, seite, bz * 0.86), "wood", Vector3(0, ang, PI / 4))
			spitze.get_child(0).material_override = mi_mat
	# zwei Querriegel auf der Rückseite, wie bei einer gebundenen Palisade
	for ry in [y + h * 0.26, y + h * 0.64]:
		var rail = w.deco_box(Vector3(c.x, ry, c.y) - Vector3(quer.x, 0, quer.y) * 0.3, Vector3(l, 0.32, 0.2), "wood", Vector3(0, ang, 0))
		rail.get_child(0).material_override = mats[1]
	# ein paar lose Balken und Brocken am Fuß
	for i in maxi(2, int(l / 9.0)):
		var t = r.randf_range(0.05, 0.95)
		var p = a + d * t + quer * r.randf_range(-1.4, 1.4)
		var yaw = r.randf_range(0, TAU)
		var len = r.randf_range(1.0, 2.6)
		var balken = w.deco_box(Vector3(p.x, feld(p.x, p.y) + 0.15, p.y), Vector3(len, 0.18, 0.22), "wood", Vector3(r.randf_range(-0.1, 0.1), yaw, r.randf_range(-0.4, 0.4)))
		balken.get_child(0).material_override = mats[r.randi() % 2]


static func _weg_und_raetsel(w: World):
	# Palisade vor dem Dorf: der Weg führt außen herum durch den Obstgarten zur Mühle
	var py: = feld(0, 38.6) - 1.8
	_palisade(w, Vector2(-40.0, 38.6), Vector2(27.6, 38.6), py, 8.0, 511)
	_palisade(w, Vector2(27.6, 38.6), Vector2(44.0, 38.6), py, 8.0, 512)
	_palisade(w, Vector2(-40.0, 38.6), Vector2(-40.0, 67.0), py, 8.0, 513)
	_palisade(w, Vector2(-40.0, 83.0), Vector2(-40.0, 101.0), py, 8.0, 514)
	# Felswand vom Palisadenende zum Südende des Osttors: kein Schlupfloch über den Hang.
	_felsrand(w, Vector2(37.5, 38.6), Vector2(44.0, 51.5), 9.5, 401, Vector3(40.75, 8.0, 45.0), Vector3(2.4, 18.0, 14.6), Vector3(0, -0.47, 0), 4.0)
	# Felswand vom Nordende des Osttors bis zur Feuerwand.
	_felsrand(w, Vector2(44.6, 67.0), Vector2(44.6, 102.0), 9.5, 402, Vector3(44.6, 8.0, 84.5), Vector3(2.4, 18.0, 35.0), Vector3.ZERO, 4.0)
	for i in 45:
		var x = -39.5 + i * 1.5
		w.deco_box(Vector3(x, py + 7.55, 38.6), Vector3(0.35, 1.2, 0.35), "wood", Vector3(0, PI / 4, 0))
	for i in 10:
		var x = 28.0 + i * 1.5
		w.deco_box(Vector3(x, py + 7.55, 38.6), Vector3(0.35, 1.2, 0.35), "wood", Vector3(0, PI / 4, 0))
	w.tablet(ort(3.5, 36.2), PI, "Brett an der Palisade", ["Das Dorf lässt keinen mehr ein. Zu viele kamen brennend.", "Wer doch muss: durch den Obstgarten im Westen. Den Riegel am Westtor hebt die Winde bei der Mühle."])
	w.hint(ort(0, 33), 6.0, "Eine Palisade versperrt das Dorf. Im Westen liegt der Obstgarten.")
	var b1 = ["f_dorf", "f_prinz"]
	w.barrier("fe_west", Vector3(-39.4, H_DORF - 0.6, 75), PI / 2, 16.0, 5.8, "holz", b1)
	w.lever("fe_west", ort(-84, 58.5), "Die alte Mühle ächzt. Im Osten fährt der Riegel des Westtors in den Boden.", "Mühlenwinde drehen", "winde", b1)
	w.locked_hint("fe_west", Vector3(-41, H_DORF - 0.3, 75), "Westtor untersuchen", "Verriegelt. Ein Seil führt nach Westen, zur alten Mühle.", b1)
	var b2 = ["f_prinz"]
	w.barrier("fe_feuer", Vector3(0, H_FEUER - 0.12, 100.5), 0.0, 380.0, 4.0, "feuer", b2)
	# Felswände an den Flanken: Die Feuerwand sperrt die ganze Breite, auch über die hohen Felder.
	# Bis über den Rand des Höhenfelds hinaus (x ±215), sonst läuft man über die Randfelsen außen herum.
	_felsrand(w, Vector2(-215.0, 100.5), Vector2(-82.0, 100.5), 12.5, 403, Vector3(-148.5, 10.0, 100.5), Vector3(141.0, 34.0, 6.0))
	_felsrand(w, Vector2(98.0, 100.5), Vector2(215.0, 100.5), 12.5, 404, Vector3(156.5, 10.0, 100.5), Vector3(125.0, 34.0, 6.0))
	w.tablet(ort(4.5, 97.8), PI, "Angekohlter Pfahl", ["Das Feuer brennt, seit die Sonne steht. Niemand kommt hindurch.", "Nur die Schleuse am trockenen Fluss im Osten könnte es ertränken. Der Weg führt durch den Hohlweg."])
	w.hint(ort(0, 96), 6.0, "Eine Feuerwand. Suche im Osten die Schleuse am trockenen Fluss.")
	w.lever("fe_feuer", Vector3(70, 0.1, -3.5), "Die Schleuse bricht auf. Wasser stürzt durchs Flussbett, und die Feuerwand erstickt.", "Schleusenrad drehen", "winde", b2)
	_schleuse(w, b2)


static func _schleuse(w: World, beyond: Array):
	for x in [66.0, 74.0]:
		w.box(Vector3(x, 1.8, -7.0), Vector3(1.4, 3.6, 1.6), "brick_dark")
		w.deco_box(Vector3(x, 3.75, -7.0), Vector3(1.6, 0.3, 1.8), "stone")
	w.deco_box(Vector3(70, 3.9, -7.0), Vector3(10.0, 0.4, 0.9), "wood")
	for x in [68.0, 72.0]:
		w.deco_box(Vector3(x, 4.6, -7.0), Vector3(0.16, 1.4, 0.16), "iron")
		var rad = MeshInstance3D.new()
		var t = TorusMesh.new()
		t.inner_radius = 0.42
		t.outer_radius = 0.52
		rad.mesh = t
		rad.material_override = Lib.named("darksteel")
		w.deco.add_child(rad)
		rad.position = Vector3(x, 5.2, -6.6)
		rad.rotation.x = PI / 2
		for k in 3:
			w.deco_box(Vector3(x, 5.2, -6.6), Vector3(0.9, 0.06, 0.06), "iron", Vector3(0, 0, k * PI / 3))
	var tor = w.deco_box(Vector3(70, 1.2, -7.2), Vector3(6.6, 2.4, 0.3), "wood")
	tor.set_meta("dynamic", true)
	for y in [-0.3, 0.3]:
		var band = MeshInstance3D.new()
		band.mesh = World.unit_box()
		band.scale = Vector3(1.01, 0.06, 1.3)
		band.material_override = Lib.world("iron")
		band.position.y = y
		tor.get_child(0).add_child(band)
	Lib.follow(tor)
	# Gestautes Wasser hinter dem Tor
	w.water(63.0, -9.0, 77.0, -7.4, 1.5, Color(0.07, 0.1, 0.1), Vector2.ZERO)
	w.box(Vector3(70, 0.7, -8.2), Vector3(14.0, 1.4, 1.6), "brick_dark")

	# Trockenes Schilf, bis die Schleuse bricht; danach lebt das Ufer auf
	var tot: Array = [[], [], []]
	var nass: Array = [[], [], []]
	var r = RandomNumberGenerator.new()
	r.seed = 77
	for i in 150:
		var s = -1.0 if i % 2 == 0 else 1.0
		var p = Vector3(70 + s * r.randf_range(3.3, 4.7), BETT, r.randf_range(-1.0, 127.0))
		if abs(p.z - 20) < 3.5 or abs(p.z - 100) < 3.5 or abs(p.z - 54) < 3.0 or abs(p.z - 93) < 2.5:
			continue
		var t = Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3.ONE * r.randf_range(0.7, 1.15)), p)
		tot[i % 3].append(t)
		nass[i % 3].append(t)
	var trocken: Array = []
	var gruen: Array = []
	for k in 3:
		for e in nass[k]:
			e.origin.y = feld(e.origin.x, e.origin.z) + 0.03
		if not tot[k].is_empty():
			trocken.append(Flora.multi(w, Flora.mesh("v_schilf_tot%d" % (k + 1)), tot[k], 70.0))
			var g = Flora.multi(w, Flora.mesh("v_schilf%d" % (k + 1)), nass[k], 70.0)
			g.visible = false
			gruen.append(g)

	w.when_open("fe_feuer", beyond, func(_a: bool):
		tor.position.y = 3.4
		for n in trocken:
			n.visible = false
		for n in gruen:
			n.visible = true
		var wasser = Color(0.05, 0.11, 0.13)
		w.water(65.4, -2.0, 74.6, 132.0, WASSER, wasser, Vector2(0.02, 0.4))
		w.water(65.4, -7.0, 74.6, -2.0, 0.035, wasser, Vector2(0.0, 0.9))
		# Gischt unter der Schleuse
		var gischt = Fx.particles(Color(0.85, 0.82, 0.78, 0.35), 40, 0.35, 1.2, false, "smoke.png")
		gischt.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		gischt.emission_box_extents = Vector3(3.2, 0.1, 0.3)
		gischt.direction = Vector3(0, 1, 1)
		gischt.initial_velocity_min = 0.6
		gischt.initial_velocity_max = 1.6
		gischt.gravity = Vector3(0, -1.4, 0)
		w.deco.add_child(gischt)
		gischt.position = Vector3(70, 0.15, -6.6))


# ---------------------------------------------------------------- Lohnende Abstecher

static func _abseits(w: World):
	# 1) In der Mühle: die Truhe des Müllers, und jemand, der nie gegangen ist
	w.chest("f_muehlstein", ort(MUEHLE.x - 2.3, MUEHLE.z), PI / 2, "glut", 3, "Glutsteine x3")
	_enemy(w, "burned", MUEHLE.x - 0.5, MUEHLE.z - 2.3, PI / 2)
	w.tablet(ort(MUEHLE.x + 1.4, MUEHLE.z + 2.6), PI, "Kreidestriche des Müllers", ["Ein Strich für jeden Tag, an dem die Sonne nicht sank. Bei vierzig hört das Ordentliche auf.", "Bei hundert steht nur noch: »Ich mahle weiter. Wenn das Rad steht, merke ich, dass sonst auch alles steht.«"])

	# 2) Kreis der Vogelscheuchen: Lauernde im Weizen um eine vergrabene Truhe
	var c: = ort(-53, 112)
	for i in 8:
		var a = i * TAU / 8
		if i == 2:
			continue          # Lücke zum Hineingehen
		var p = c + Vector3(sin(a), 0, cos(a)) * 4.6
		w.plant("v_scheuche", Vector3(p.x, boden(p.x, p.z), p.z), 1.2 if i % 2 == 0 else 1.0, a + PI, 0.18)
	w.chest("f_scheuchen", c, PI / 2, "runes", 4500, "Verlorene Seele (4500 Runen)")
	for i in 10:
		var a = i * TAU / 10
		w.plant("v_stein2", c + Vector3(sin(a), 0, cos(a)) * 1.5, 1.2)
	w.glow(c + Vector3(0, 1.6, 0), Color(1.0, 0.7, 0.35), 1.4, 7.0)
	for p in [Vector3(-7.0, 0, 1.5), Vector3(2.0, 0, -7.0)]:
		w.enemy("burned", ort(c.x + p.x, c.z + p.z, 0.1), atan2(-p.x, -p.z))
	var ws: = ort(c.x + 7.4, c.z)
	_wegweiser(w, ws, PI / 2, "Zettel an einer Vogelscheuche", ["Wir haben die Ernte-Kasse in die Mitte gelegt und die Männer darum aufgestellt, damit niemand sie anrührt.", "Die Männer aus Stroh. Die anderen haben sich von selbst dazugestellt."])

	# 3) Der Karren im Fluss: eine Flucht, die hier endete
	var k = Vector3(70.6, feld(70.6, 113) + 0.04, 113)
	w.plant("v_karren_kaputt", k, 1.25, 0.5)
	w.cylinder_col(k, 1.1, 1.4)
	for p in [Vector3(-2.0, 0.05, 1.2), Vector3(1.8, 0.05, -1.6), Vector3(-1.0, 0.05, -2.4)]:
		w.dungeon("box_small", k + p, w.rf(0, TAU), 0.7)
	w.dungeon("bed_floor", k + Vector3(2.0, 0.05, 2.2), 0.8, 0.45)
	w.plant("saecke", k + Vector3(-1.9, 0, -0.6), 0.9, 1.0)
	w.item("f_flussfund", k + Vector3(1.6, 0.02, 0.4), "glut", 3, "Glutsteine x3")
	w.tablet(k + Vector3(-2.6, 0, 2.4), PI / 2, "Verblichener Brief", ["»Das Flussbett ist der kürzeste Weg nach Norden, jetzt, wo kein Wasser mehr kommt.«", "»Wenn jemand die Schleuse öffnet, sind wir längst fort. Lina will das Bett nicht zurücklassen.«"])
	_enemy(w, "firedog", 69, 119, PI, -0.15)
	_enemy(w, "firedog", 72, 121, PI, -0.15)


# ---------------------------------------------------------------- Fernsicht

static func _kulisse(w: World):
	w.vista(Vector3(0, 0, 89), 310.0, 330.0, -3.0, "rock_dark", "felder_erde", 34, 15.0)
	# verkohlte Baumreihen hinter den Felsrändern
	var r = RandomNumberGenerator.new()
	r.seed = 9
	var lists: Array = [[], [], [], []]
	for i in 190:
		var p: Vector3
		match i % 4:
			0: p = Vector3(r.randf_range(-242, -204), -3, r.randf_range(-64, 256))
			1: p = Vector3(r.randf_range(204, 242), -3, r.randf_range(-64, 256))
			2: p = Vector3(r.randf_range(-204, 204), -3, r.randf_range(-92, -60))
			_: p = Vector3(r.randf_range(-204, 204), -3, r.randf_range(238, 282))
		var s = r.randf_range(1.9, 3.2)
		lists[r.randi() % 4].append(Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3.ONE * s), p))
	for k in 4:
		Flora.multi(w, Flora.mesh("v_feld_baum%d" % (k + 1)), lists[k], 0.0)
	# ferne Mühlen: schwarze Umrisse vor dem Glutshimmel
	var dunkel = Fx.flat(Color(0.11, 0.035, 0.028), false)
	for d in [[Vector3(-190, -3, 138), 2.0, 2.3, 0.16], [Vector3(-208, -3, 20), 1.7, 1.2, -0.11], [Vector3(186, -3, 162), 2.2, -2.2, 0.09]]:
		var root = Node3D.new()
		root.set_meta("dynamic", true)
		w.deco.add_child(root)
		root.position = d[0]
		root.scale = Vector3.ONE * d[1]
		root.rotation.y = d[2]
		for n in ["muehle_turm", "muehle_kappe"]:
			var mi = Lib.prop(n)
			mi.material_override = dunkel
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
		var hub = Node3D.new()
		hub.set_script(load("res://scripts/world/drehen.gd"))
		hub.speed = d[3]
		root.add_child(hub)
		hub.position = Vector3(5.3, 10.75, 0)
		var f = Lib.prop("muehle_fluegel")
		f.material_override = dunkel
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hub.add_child(f)
		Lib.follow(root)
	# niedergebranntes Kirchdorf am Horizont
	for p in [[Vector3(-40, -14, 285), 2.2], [Vector3(60, -20, 298), 2.8], [Vector3(-275, -12, 90), 2.4]]:
		w.prop("spire_big", p[0], 0.0, Vector3.ONE * p[1])
	for p in [Vector3(-165, -2, 90), Vector3(168, -2, 60), Vector3(30, -2, 250)]:
		_rauch(w, p, 3.0)


# ---------------------------------------------------------------- Bewuchs

# Feld in Furchen: dichter Weizen mit Brandlöchern, folgt dem Gelände
static func _feld(w: World, x0: float, z0: float, x1: float, z1: float, avoid: = [], reihe: = 0.95):
	var r = RandomNumberGenerator.new()
	r.seed = hash([x0, z0, x1, z1])
	var noise = FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.085
	var lists: = {}
	var z = z0 + 0.3
	var step = [0.9, 0.55, 0.47][Gfx.v("g_plants")]
	while z < z1:
		var x = x0 + r.randf() * step
		while x < x1:
			var p = Vector2(x + r.randf_range(-0.2, 0.2), z + r.randf_range(-0.14, 0.14))
			x += step
			var frei = true
			for a in avoid:
				if a.has_point(p):
					frei = false
					break
			if not frei:
				continue
			if art(p.x, p.y) != FREI or abstand(p.x, p.y) < 1.2:
				continue
			var cz: = _zelle(p.x, p.y)
			if _wer[cz] < 0:
				continue
			var y: = _h[cz] - 0.06
			var n = noise.get_noise_2d(p.x, p.y)
			var name = "v_feld_weizen%d" % (1 + r.randi() % 3)
			var s = r.randf_range(0.82, 1.12)
			if n > 0.3:
				name = "v_feld_stoppel%d" % (1 + r.randi() % 2)
			elif n > 0.14:
				name = "v_feld_weizen_brand%d" % (1 + r.randi() % 3)
			elif n < -0.3:
				s *= 1.18
			var key = [name, int(floor(p.x / 18.0)), int(floor(p.y / 18.0))]
			if not lists.has(key):
				lists[key] = []
			lists[key].append(Transform3D(Basis(Vector3.UP, r.randf_range(-0.7, 0.7) + (PI if r.randf() < 0.5 else 0.0)).scaled(Vector3(s, s * r.randf_range(0.85, 1.1), s)), Vector3(p.x, y, p.y)))
		z += reihe
	for key in lists:
		Flora.multi(w, Flora.mesh(key[0]), lists[key], 72.0)


static func _bewuchs(w: World):
	var frei = [Rect2(20, 14, 2.4, 2.4), Rect2(-28.4, 34.8, 2.8, 2.8), Rect2(15, 15, 4.4, 4.4), Rect2(-14, 19, 3, 3),
		Rect2(-44, 6, 22, 7.5), Rect2(-8, 29, 5, 4)]
	_feld(w, -31, 9.6, -5.6, 37, frei)
	_feld(w, 5.6, 9.6, 26.5, 37, frei)
	_feld(w, -40, -8, -13, 7.0, frei)
	_feld(w, -72, 18, -46, 38, [])
	_feld(w, -100, 70, -78, 104, [])
	_feld(w, 42, 46, 64, 98, [Rect2(36, 46, 30, 20)])
	_feld(w, 44, 100, 66, 108, [])
	_feld(w, 76, -8, 98, 6, [Rect2(76, 1, 4, 4)], 1.1)

	# dürre Büsche als Wegbegleiter und verkohlte Einzelbäume als Landmarken
	for p in [[-8, -6], [12, 3], [-22, 4], [25, 12], [-30, 40], [6, 8], [34, 62], [-44, 92], [70, 58], [92, 52], [-58, 88]]:
		var q: = ort(p[0], p[1], -0.08)
		if art(p[0], p[1]) == FREI:
			w.plant("v_feld_busch%d" % (1 + absi(int(p[0])) % 3), q, w.rf(0.9, 1.4))
	for k in [[-19.0, 12.0, 1.5], [23.0, 26.0, 1.25], [-31.0, 52.0, 1.35], [23.0, 54.0, 1.2], [-78.0, 64.0, 1.7], [59.0, 26.0, 1.35], [-52.0, 96.0, 1.3], [88.0, 76.0, 1.4], [48.0, 118.0, 1.3], [-86.0, 34.0, 1.4]]:
		if art(k[0], k[1]) != FREI:
			continue
		w.plant("v_feld_baum%d" % (1 + absi(int(k[0])) % 4), ort(k[0], k[1], -0.15), k[2], -100.0, 0.4 * k[2])


# ---------------------------------------------------------------- Gras auf dem Fels

static func _gras(w: World):
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var mb: = maske.get_width() - 1
	var r: = RandomNumberGenerator.new()
	r.seed = 4711
	const SORTEN: = ["v_feld_gras1", "v_feld_gras2", "v_feld_stoppel1", "v_feld_stoppel2", "v_feld_busch1", "v_feld_busch3"]
	var dicht: int = [1, 3, 6][Gfx.v("g_plants")]
	var fern: = {}
	var nah: = {}
	for j in range(1, NZ - 1):
		for i in range(1, NX - 1):
			var c: = j * NX + i
			if _wer[c] < 0 or (_art[c] != FREI and _art[c] != ZONE):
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
			var menge: = dicht + 2 if gruen else (1 if r.randf() < 0.2 else 0)
			for g in menge:
				var dx: = r.randf_range(-0.5, 0.5)
				var dz: = r.randf_range(-0.5, 0.5)
				var z: = r.randi() % 100
				var sorte: = z % 2 if z < 20 else (2 + z % 2 if z < 70 else 4 + z % 2)
				var ziel: = fern if g < 2 else nah
				var key: = Vector3i(sorte, floori(p.x / 20.0), floori(p.z / 20.0))
				if not ziel.has(key):
					ziel[key] = []
				var s: = r.randf_range(0.85, 1.4) * (1.0 if sorte < 4 else 0.8)
				var b: = Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s * 1.25, s * r.randf_range(0.8, 1.35), s * 1.25))
				ziel[key].append(Transform3D(b, p + Vector3(dx, gx * dx + gz * dz - 0.05, dz)))
	for key in fern:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), fern[key], 42.0)
	for key in nah:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), nah[key], 18.0)


# ---------------------------------------------------------------- Westliche Höhen

static func _westhuegel(w: World):
	for p in [[-106, 2], [-116, 22], [-128, 48], [-122, 62], [-108, 90], [-95, 124]]:
		_wegmarke(w, p[0], p[1])
	var warte: = ort(-131, 70)
	_haus(w, -132.0, 70.6, 0.4, "turm")
	for s in [-1.0, 1.0]:
		w.brazier(warte + Vector3(s * 3.0, 0, 3.4), AREA_RED)
		_zaun(w, -131.0 + s * 4.2, 74.6, 0.4, s < 0.0)
	w.bench(warte + Vector3(3.6, 0, 0.8), -0.6, 1.0)
	w.chest("f_warte", warte + Vector3(-1.8, 0, 3.6), PI, "glut", 3, "Glutsteine x3")
	w.item("f_warteglut", warte + Vector3(3.2, 0, 3.0), "glut", 2, "Glutsteine x2")
	w.tablet(warte + Vector3(4.2, 0, -1.2), -PI / 2, "Stein auf der Warte", ["Von hier sieht man das ganze Land brennen: das Dorf, die Felder, den Fluss.", "Im Westen steht die Sonne und geht nicht unter. Der Wächter zählt seit hundert Tagen."])
	Areas2._candles(w, warte + Vector3(-4.4, 0, -2.0), 1.2)
	for p in [[-104, 58], [-106, 74], [-110, 56], [-112, 30], [-140, 60], [-142, 82], [-138, 104], [-136, 30], [-146, 46]]:
		if art(p[0], p[1]) == FREI:
			w.plant("v_feld_baum%d" % (1 + absi(int(p[0] + p[1])) % 4), ort(p[0], p[1], -0.15), w.rf(0.9, 1.35), -100.0, 0.45)
	for p in [[-118, 62], [-124, 74], [-102, 96], [-112, 118], [-100, 30]]:
		if art(p[0], p[1]) == FREI:
			w.plant("v_feld_busch%d" % (1 + absi(int(p[0])) % 3), ort(p[0], p[1], -0.08), w.rf(0.9, 1.4))
	for p in [[-124, 78], [-116, 70], [-108, 42]]:
		w.plant("v_scheuche", ort(p[0], p[1]), 1.1, w.rf(0, TAU))
	w.prop("pyre", ort(-126, 64, 0.1), 0.3, Vector3.ONE, true)
	_rauch(w, ort(-126, 64, 3.4), 0.9)
	w.litter(-140, 44, -104, 126, 0, 40, "stone")
	w.litter(-134, 52, -104, 92, 0, 24, "wood")


# ---------------------------------------------------------------- Östliche Höhen

static func _osthoehen(w: World):
	for p in [[102, 56], [114, 64], [131, 82], [128, 110], [119, 116], [109, 110], [110, 38], [98, 32]]:
		_wegmarke(w, p[0], p[1])
	var warte: = ort(134, 98)
	_haus(w, 135.0, 98.2, -0.5, "turm")
	for s in [-1.0, 1.0]:
		w.brazier(warte + Vector3(s * 2.8, 0, 3.2), AREA_RED)
	w.chest("f_ostwarte", warte + Vector3(2.2, 0, 3.4), 0.4, "runes", 4200, "Verlorene Seele (4200 Runen)")
	w.item("f_ostglut", warte + Vector3(-3.0, 0, 2.6), "glut", 3, "Glutsteine x3")
	w.tablet(warte + Vector3(-1.0, 0, -3.4), PI, "Wachttafel der Ostwarte", ["»Am hundertsten Tag zählten wir die Feuer im Tal. Es waren mehr als Menschen.«", "»Wer nach Norden will, geht durchs Feuer oder durch das Wasser.«"])
	Areas2._candles(w, warte + Vector3(4.0, 0, -1.6), 1.2)
	w.prop("wreck_siege", ort(124, 86), 1.2, Vector3.ONE, true)
	for p in [[110, 56], [124, 66], [138, 80], [140, 100], [140, 120], [118, 128], [104, 88], [148, 64]]:
		if art(p[0], p[1]) == FREI:
			w.plant("v_feld_baum%d" % (1 + absi(int(p[0] - p[1])) % 4), ort(p[0], p[1], -0.15), w.rf(0.9, 1.35), -100.0, 0.45)
	for p in [[104, 82], [122, 96], [132, 74], [112, 102], [96, 58]]:
		if art(p[0], p[1]) == FREI:
			w.plant("v_feld_busch%d" % (1 + absi(int(p[1])) % 3), ort(p[0], p[1], -0.08), w.rf(0.9, 1.4))
	for p in [[128, 92], [120, 104], [106, 62]]:
		w.plant("v_scheuche", ort(p[0], p[1]), 1.1, w.rf(0, TAU))
	_rauch(w, ort(135, 98, 3.8), 0.9)
	w.litter(104, 46, 142, 124, 0, 40, "stone")
	w.litter(112, 60, 140, 110, 0, 24, "wood")


# ---------------------------------------------------------------- Neues Umland: Südschleife und Nordkamm

static func _umland(w: World):
	for p in [[-22, -16], [-44, -21], [-70, -15], [-88, -8], [-80, 156], [-66, 172], [-50, 186], [-22, 208], [14, 210], [52, 199], [64, 188]]:
		_wegmarke(w, p[0], p[1])
	# Südkuppe: ein alter Wachthügel über dem Feldrand
	var k: = ort(-58, -22)
	for i in 9:
		var a = i * TAU / 9 + 0.4
		if i == 2:
			continue
		w.plant("v_stein2", k + Vector3(sin(a), 0, cos(a)) * 3.2, 1.2 + 0.2 * (i % 2))
	w.hw("tree_dead_large", k + Vector3(-3.8, 0, -2.6), 0.5, 1.2, 0.5)
	w.brazier(k + Vector3(2.6, 0, 2.0), AREA_RED)
	w.chest("f_suedkiste", k + Vector3(0, 0, 1.6), PI, "runes", 3600, "Verlorene Seele (3600 Runen)")
	w.item("f_suedglut", k + Vector3(-2.4, 0, 1.8), "glut", 2, "Glutsteine x2")
	w.tablet(k + Vector3(3.4, 0, -2.2), -0.8, "Wachthügel im Süden", ["»Von diesem Hügel sahen wir die ersten Rauchsäulen. Wir dachten, es wäre ein Lagerfeuer.«", "»Dann brannte das Dorf, und über dem Fluss stand die Sonne.«"])
	_rauch(w, k + Vector3(0, 0.5, -1.2), 0.7)
	for p in [[-24, -16], [-42, -24], [-74, -22], [-34, -20]]:
		if art(p[0], p[1]) == FREI:
			w.plant("v_heuhaufen1", ort(p[0], p[1]), w.rf(0.9, 1.2), -100.0, 1.1)
	for p in [[-12, -16], [-34, -12], [-52, -12], [-72, -8], [-86, -16]]:
		if art(p[0], p[1]) == FREI:
			w.plant("v_feld_busch%d" % (1 + absi(int(p[0])) % 3), ort(p[0], p[1], -0.08), w.rf(0.9, 1.4))
	Areas2._gallows(w, ort(-30, -18), 0.6)
	w.litter(-96, -26, -6, -6, 0, 36, "stone")

	# Nordrast: ein niedergebranntes Vorwerk am Kamm
	var r: = ort(-36, 200)
	_haus(w, -38.5, 201.4, 0.5, "huette")
	w.plant("v_karren_kaputt", r + Vector3(2.8, 0, 1.4), 1.1, 0.9)
	w.cylinder_col(r + Vector3(2.8, 0, 1.4), 1.0, 1.4)
	w.brazier(r + Vector3(1.2, 0, -2.2), AREA_RED)
	w.prop("burnt_beam", r + Vector3(-1.2, 0, 2.4), 0.7, Vector3.ONE, true)
	w.chest("f_nordkiste", r + Vector3(3.6, 0, -2.4), -PI / 2, "glut", 3, "Glutsteine x3")
	w.item("f_nordrunen", r + Vector3(-2.0, 0, -2.8), "runes", 3000, "Verlorene Seele (3000 Runen)")
	w.tablet(r + Vector3(-5.0, 0, -0.6), PI / 2, "Stein am Nordkamm", ["»Über dem Kamm liegt der Thron aus Asche. Wer ihn sieht, kehrt nicht um.«", "»Im Osten, auf der letzten Klippe, stand einmal eine Warte über dem Thron.«"])
	Areas2._candles(w, r + Vector3(-2.6, 0, 2.6), 1.1)
	_rauch(w, r + Vector3(-2.4, 0.5, 1.2), 0.8)

	# Nordwarte: Klippe mit Blick auf die Arena und das Feuerland
	var n: = ort(70, 174)
	_haus(w, 71.4, 175.6, 2.4, "turm")
	for s in [-1.0, 1.0]:
		w.brazier(n + Vector3(s * 2.4, 0, 2.8), AREA_RED)
	w.chest("f_nordwarte", n + Vector3(-2.0, 0, 3.0), PI + 0.4, "runes", 3800, "Verlorene Seele (3800 Runen)")
	w.item("f_nordglut", n + Vector3(2.6, 0, 2.2), "glut", 3, "Glutsteine x3")
	w.tablet(n + Vector3(0.6, 0, -3.2), PI, "Tafel der Nordwarte", ["»Unter uns der Thron aus Asche. Der Prinz sitzt darauf und wartet auf die Nacht, die nicht kommt.«", "»Wir haben aufgehört, sie zu zählen.«"])
	w.bench(n + Vector3(3.8, 0, -0.6), -0.4, 1.0)
	for p in [[-60, 144], [-48, 164], [-70, 188], [-24, 200], [8, 206], [30, 202], [46, 194], [78, 188], [86, 174], [78, 156]]:
		if art(p[0], p[1]) == FREI:
			w.plant("v_feld_baum%d" % (1 + absi(int(p[0] + p[1])) % 4), ort(p[0], p[1], -0.15), w.rf(0.9, 1.35), -100.0, 0.45)
	for p in [[-68, 168], [-54, 190], [-6, 208], [40, 200], [60, 194], [82, 180], [-80, 148]]:
		if art(p[0], p[1]) == FREI:
			w.plant("v_feld_busch%d" % (1 + absi(int(p[0])) % 3), ort(p[0], p[1], -0.08), w.rf(0.9, 1.4))
	w.litter(-98, 130, 76, 214, 0, 44, "stone")
	w.litter(-60, 150, 40, 210, 0, 20, "wood")
