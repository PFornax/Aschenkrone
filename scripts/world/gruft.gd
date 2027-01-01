class_name Gruft
# Die Weinende Gruft. Unterirdischer Bau aus behauenem Mauerwerk und rohem Höhlenfels:
# Kammern und Gänge des alten Ablaufs (Eingang, Beinhaus, Sarkophaghalle, Atemarchiv,
# Versunkenes Ossuarium, Schiff der Betten, Ostgalerie, Schädelhalle, Beinkammern,
# Pilgerhalle mit Lenes Kammer, Herz der Gruft, Arena der Mutter) sind erhalten und
# höher, weiter und mit höheren Terrassen versehen. Die kurzen Gänge sind rohe
# Felsgänge. Vier große Felsflügel erweitern die Gruft: Pfortenkluft und Schleierkluft
# (vor den Toren), Knochenschlund und Schattenkluft (hinter der Atemtür). Jeder Flügel
# hat runde Felsterrassen in drei Höhen, Stufen, Pfützen, Tropfstein und bleiches Grün.
# Alle Ids und Festpunkte bleiben.

const STONE := "brick_dark"
const ROCK := "rock_dark"
const FLOOR := "cobble"
const GREEN := Color(0.55, 0.9, 0.7)
const TEAL := Color(0.36, 0.74, 0.6)
const WARM := Color(1.0, 0.62, 0.28)

# Höhen der Podeste in den alten Hallen
const T_BEIN := 0.95
const T_SARK := 1.15
const T_ATEM := 0.8
const T_OSS := 1.15
const T_SCHIFF := 0.9
const T_PILG := 0.9
const T_BEINK := 0.95
const T_SCHAEDEL := 1.0
const T_HERZ := 0.8

static var _r: RandomNumberGenerator
static var _raeume: Array = []     # [x0, z0, x1, z1, h]
static var _terr: Array = []       # [x0, z0, x1, z1, h] Terrassen und Stufen
static var _tueren: Array = []     # Rect2 Zonen vor Öffnungen
static var _tabu: Array = []       # Vector3(x, z, Radius): hier kein Fels


static func build(w: World):
	w.environment({"top": Color(0.008, 0.014, 0.013), "hor": Color(0.05, 0.09, 0.076), "bottom": Color(0.012, 0.02, 0.018), "amb": Color(0.33, 0.47, 0.42), "amb_e": 2.05,
		"sun": Color(0.55, 0.75, 0.68), "sun_e": 0.15, "fog": Color(0.06, 0.115, 0.1), "fog_d": 0.011, "vol_d": 0.014, "exposure": 1.38, "sat": 0.95})
	w.kill_y = -12
	w.shadow_reach = 1.0
	w.auto_occluders = false
	_r = RandomNumberGenerator.new()
	_r.seed = 6021
	_raeume.clear()
	_terr.clear()
	_tueren.clear()
	_tabu.clear()
	_festpunkte()
	_raeume_bauen(w)
	_terrassen(w)
	_inhalt(w)
	_natur(w)
	_gewässer(w)
	_arena(w)


# ---------------------------------------------------------------- Festpunkte außerhalb dieser Datei

# Punkte, an denen andere Dateien bauen oder stehen (Geheimkammern, Waffentruhen, Wurzeln, Pilze)
static func _festpunkte():
	for k in [[0, -7.6, 4.0], [0, -2.5, 3.0], [0, 201.6, 3.0], [-14, 34, 3.6], [45, 13, 4.0], [45, 18, 6.0], [58, 88, 3.6], [63, 88, 6.0],
			[-52, 116, 4.6], [-59.8, 116, 5.0], [41, 38.2, 3.4], [43.2, 38.2, 2.0],
			[-12.6, 37, 1.8], [14.8, 66, 1.8], [-9.8, 120, 1.8], [13, 18.5, 1.8], [52.5, 57, 1.8], [30, 93, 1.8], [-50, 112, 1.8], [-20.5, 82, 1.8], [-6.8, 146.5, 1.8],
			# Wurzeln aus biome.gd an den Wänden
			[-5.55, 0, 1.9], [5.55, -3, 1.9], [-13.55, 40, 1.9], [13.55, 29, 1.9], [-9, 45.55, 1.9], [-15.55, 62, 1.9], [15.55, 80, 1.9],
			[-10.55, 110, 1.9], [10.55, 122, 1.9], [-7.55, 144, 1.9], [7.55, 137, 1.9], [21.55, 62, 1.9], [18.45, 100, 1.9], [20, 117.55, 1.9],
			[20, -7.55, 1.9], [33.55, 8, 1.9], [53.55, 44, 1.9], [32, 67.55, 1.9], [57.55, 92, 1.9], [40, 109.55, 1.9], [-45.55, 62, 1.9],
			[-51.55, 118, 1.9], [-18.45, 120, 1.9], [-30, 96.45, 1.9], [-21.55, 35.5, 1.9]]:
		_tabu.append(Vector3(k[0], k[1], k[2]))


static func _tabu_um(x: float, z: float, r: float):
	_tabu.append(Vector3(x, z, r))


# ---------------------------------------------------------------- Hüllen: Böden, Decken, Wände

static func _solid(w: World, c: Vector3, size: Vector3, mat: String):
	var b = w.box(c, size, mat, Vector3.ZERO, true, true)
	if b.get_parent() == w.nav:
		w.nav.remove_child(b)
		w.add_child(b)


# Wand mit Öffnungen. gaps: [[von, bis], ...] aufsteigend; Sturz ab 4,6 m
static func _seite(w: World, along_x: bool, fixed: float, from: float, to: float, gaps: Array, h: float, mat: String, thick: = 0.8):
	var cur = from
	for g in gaps + [[to, to]]:
		if g[0] - cur > 0.05:
			if along_x:
				w.wall(Vector2(cur, fixed), Vector2(g[0], fixed), 0.0, h, mat, thick)
			else:
				w.wall(Vector2(fixed, cur), Vector2(fixed, g[0]), 0.0, h, mat, thick)
		if g[1] - g[0] > 0.05 and h > 4.7:
			var m: float = (g[0] + g[1]) / 2.0
			var l: float = g[1] - g[0]
			var c: Vector3 = Vector3(m, (4.6 + h) / 2.0, fixed) if along_x else Vector3(fixed, (4.6 + h) / 2.0, m)
			_solid(w, c, Vector3(l, h - 4.6, thick) if along_x else Vector3(thick, h - 4.6, l), mat)
		cur = g[1]


static func _tuer_zone(along_x: bool, fixed: float, a: float, b: float, offen: bool):
	if offen:
		if along_x:
			_tueren.append(Rect2(a - 1.0, fixed - 2.8, b - a + 2.0, 2.9))
		else:
			_tueren.append(Rect2(fixed - 2.8, a - 1.0, 2.9, b - a + 2.0))
	else:
		if along_x:
			_tueren.append(Rect2(a - 1.4, fixed - 1.6, b - a + 2.8, 3.2))
		else:
			_tueren.append(Rect2(fixed - 1.6, a - 1.4, 3.2, b - a + 2.8))


static func _raum(w: World, x0: float, z0: float, x1: float, z1: float, gaps: Dictionary, h: = 7.0, mat: = STONE, floor: = FLOOR):
	w.floor_(x0, z0, x1, z1, 0.0, floor, 1.0)
	_solid(w, Vector3((x0 + x1) / 2.0, h + 0.5, (z0 + z1) / 2.0), Vector3(x1 - x0 + 0.8, 1.0, z1 - z0 + 0.8), ROCK)
	# Süden (z0), Norden (z1), Westen (x0), Osten (x1)
	for seite in ["s", "n", "w", "e"]:
		var offen: bool = gaps.has(seite) and gaps[seite] is bool and gaps[seite] == false
		if gaps.has(seite) and not (gaps[seite] is bool):
			var along_x: bool = seite == "s" or seite == "n"
			var fixed: float = {"s": z0, "n": z1, "w": x0, "e": x1}[seite]
			var von: float = x0 if along_x else z0
			var bis: float = x1 if along_x else z1
			_seite(w, along_x, fixed, von, bis, gaps[seite], h, mat)
			if gaps[seite] is Array:
				for g in gaps[seite]:
					_tuer_zone(along_x, fixed, g[0], g[1], false)
		elif not offen:
			match seite:
				"s": _seite(w, true, z0, x0, x1, [], h, mat)
				"n": _seite(w, true, z1, x0, x1, [], h, mat)
				"w": _seite(w, false, x0, z0, z1, [], h, mat)
				"e": _seite(w, false, x1, z0, z1, [], h, mat)
		else:
			var along_x2: bool = seite == "s" or seite == "n"
			var fixed2: float = {"s": z0, "n": z1, "w": x0, "e": x1}[seite]
			_tuer_zone(along_x2, fixed2, x0 if along_x2 else z0, x1 if along_x2 else z1, true)
	_raeume.append([x0, z0, x1, z1, h])


# ---------------------------------------------------------------- Terrassen und Stufen

static func _terrasse(w: World, x0: float, z0: float, x1: float, z1: float, h: float, mat: = FLOOR):
	w.box(Vector3((x0 + x1) / 2.0, h / 2.0, (z0 + z1) / 2.0), Vector3(x1 - x0, h, z1 - z0), mat)
	# Randsteine als Abschluss, damit die Kante nicht wie ein Kasten wirkt
	for k in [[x0, z0, x1, z0 + 0.24], [x0, z1 - 0.24, x1, z1], [x0, z0, x0 + 0.24, z1], [x1 - 0.24, z0, x1, z1]]:
		w.deco_box(Vector3((k[0] + k[2]) / 2.0, h + 0.025, (k[1] + k[3]) / 2.0), Vector3(k[2] - k[0], 0.09, k[3] - k[1]), "stone_dark")
	_terr.append([x0, z0, x1, z1, h])


# Stufen vor eine Terrassenkante. (cx, cz) liegt auf der Kante, (dx, dz) zeigt in die Terrasse
static func _stufen(w: World, cx: float, cz: float, h: float, dx: float, dz: float, width: float):
	var start: Vector3 = Vector3(cx - dx * 1.20, 0.0, cz - dz * 1.20)
	var ende: Vector3 = Vector3(cx + dx * 0.05, h, cz + dz * 0.05)
	w.stairs(start, ende, width, "stone")
	_terr.append([minf(start.x, ende.x) - width / 2.0, minf(start.z, ende.z) - width / 2.0, maxf(start.x, ende.x) + width / 2.0, maxf(start.z, ende.z) + width / 2.0, 0.0])


# Natürliche Felshalle: Boden unter den Wänden, Wände aus grobem Fels mit unregelmäßigem
# Versatz nach innen, dicke Decke. gaps wie bei _raum: {"s": [[von, bis], ...]}.
static func _felshalle(w: World, x0: float, z0: float, x1: float, z1: float, h: float, gaps: Dictionary = {}, floor: = FLOOR, y: = 0.0, rough: = 1.0, mat: = ROCK):
	var cx: float = (x0 + x1) / 2.0
	var cz: float = (z0 + z1) / 2.0
	w.floor_(x0 - 2.4, z0 - 2.4, x1 + 2.4, z1 + 2.4, y, floor, 1.0)
	_solid(w, Vector3(cx, y + h + 0.5, cz), Vector3(x1 - x0 + 9.0, 1.2, z1 - z0 + 9.0), mat)
	for seite in ["s", "n", "w", "e"]:
		var along_x: bool = seite == "s" or seite == "n"
		var fixed: float = {"s": z0, "n": z1, "w": x0, "e": x1}[seite]
		var von: float = (x0 - 0.8) if along_x else (z0 - 0.8)
		var bis: float = (x1 + 0.8) if along_x else (z1 + 0.8)
		var out: float = -1.0 if seite == "s" or seite == "w" else 1.0
		var loecher: Array = gaps.get(seite, [])
		var cur: float = von
		var ends: Array = []
		for g in loecher:
			ends.append([cur, g[0]])
			cur = g[1]
			_tuer_zone(along_x, fixed, g[0], g[1], false)
		ends.append([cur, bis])
		for e in ends:
			var a: float = e[0]
			var b: float = e[1]
			if b - a < 0.2:
				continue
			var n: int = maxi(1, int(round((b - a) / 2.6)))
			for i in n:
				var t0: float = a + (b - a) * i / n
				var t1: float = a + (b - a) * (i + 1) / n
				var versatz: float = _r.randf_range(0.0, rough)
				var thick: float = 2.4 + versatz
				if along_x:
					var c = Vector3((t0 + t1) / 2.0, y + h / 2.0 - 0.5, fixed + out * (thick / 2.0 - versatz))
					w.box(c, Vector3(t1 - t0 + 0.5, h + 2.0, thick), mat)
				else:
					var c = Vector3(fixed + out * (thick / 2.0 - versatz), y + h / 2.0 - 0.5, (t0 + t1) / 2.0)
					w.box(c, Vector3(thick, h + 2.0, t1 - t0 + 0.5), mat)
		# Sturz über den Öffnungen, damit die Halle oben geschlossen bleibt
		for g in loecher:
			if h > 5.2:
				var m: float = (g[0] + g[1]) / 2.0
				var l: float = g[1] - g[0]
				var c2 = Vector3(m, y + (5.0 + h) / 2.0, fixed) if along_x else Vector3(fixed, y + (5.0 + h) / 2.0, m)
				var s2 = Vector3(l + 0.6, h - 4.0, 2.6) if along_x else Vector3(2.6, h - 4.0, l + 0.6)
				_solid(w, c2, s2, mat)
	_raeume.append([x0, z0, x1, z1, h])


# Treppe zu einer runden Felsterrasse. ang zeigt vom Mittelpunkt radial nach außen.
static func _treppe(w: World, cx: float, cz: float, r: float, h: float, ang: float, width: = 3.2):
	var dx: float = sin(ang)
	var dz: float = cos(ang)
	var run: float = maxf(1.8, h * 1.7)
	var oben: Vector3 = Vector3(cx + dx * (r - 0.35), h, cz + dz * (r - 0.35))
	var unten: Vector3 = Vector3(cx + dx * (r + run), 0.0, cz + dz * (r + run))
	w.stairs(unten, oben, width, "stone")
	_terr.append([minf(unten.x, oben.x) - width / 2.0, minf(unten.z, oben.z) - width / 2.0, maxf(unten.x, oben.x) + width / 2.0, maxf(unten.z, oben.z) + width / 2.0, 0.0])
	for k in 4:
		var p: Vector3 = unten.lerp(oben, 0.15 + 0.23 * k)
		_tabu_um(p.x, p.z, width * 0.75)


static func _scheibe(w: World, cx: float, cz: float, r: float, h: float, ang: float, mat: = FLOOR, width: = 3.2):
	w.disc_floor(Vector3(cx, h, cz), r, mat, maxf(h + 0.2, 0.8))
	_terr.append([cx - r, cz - r, cx + r, cz + r, h])
	_treppe(w, cx, cz, r, h, ang, width)


# Schwellenstück zwischen Felshalle und alter Kammer (kein Loch in der Tür)
static func _schwelle(w: World, x0: float, z0: float, x1: float, z1: float):
	w.floor_(x0, z0, x1, z1, 0.0, FLOOR, 1.0)


static func _stand(x: float, z: float) -> float:
	var y: = 0.0
	for t in _terr:
		if t[4] > 0.0 and Rect2(t[0], t[1], t[2] - t[0], t[3] - t[1]).has_point(Vector2(x, z)):
			y = maxf(y, t[4])
	return y


static func _in_tuer(x: float, z: float, r: float) -> bool:
	for d in _tueren:
		if d.grow(r).has_point(Vector2(x, z)):
			return true
	return false


static func _tabu_frei(x: float, z: float, r: float) -> bool:
	for t in _tabu:
		if Vector2(x - t.x, z - t.y).length() < r + t.z:
			return false
	return true


static func _platz_frei(x: float, z: float, r: float) -> bool:
	if _in_tuer(x, z, r + 0.4) or not _tabu_frei(x, z, r):
		return false
	for t in _terr:
		if t[4] > 0.0 and Rect2(t[0] - r - 0.3, t[1] - r - 0.3, t[2] - t[0] + 2.0 * r + 0.6, t[3] - t[1] + 2.0 * r + 0.6).has_point(Vector2(x, z)):
			return false
	return true


# ---------------------------------------------------------------- Fels aus dem Bausatz

# Fels am Boden. basis_y ist der Boden unter dem Fels, col der Kollisionsradius (0 = nur Bild)
static func _fels(w: World, x: float, z: float, sx: float, sy: float, sz: float, yaw: float, basis_y: = 0.0, col: = 0.0):
	var n: int = _r.randi() % 4
	w.prop("rock%d" % n, Vector3(x, basis_y + 0.45 * sy - 0.2, z), yaw, Vector3(sx, sy, sz), false, {"stone": ROCK})
	if col > 0.0:
		w.cylinder_col(Vector3(x, basis_y, z), col, sy * 1.3)


static func _bodenfels(w: World, x: float, z: float, sx: float, sy: float, sz: float):
	_fels(w, x, z, sx, sy, sz, _r.randf_range(0, TAU), 0.0, 0.55 * (sx + sz) * 0.5)


# Fels an der Decke: hängt aus dem Gewölbe, sy drückt die Dicke aus
static func _deckenfels(w: World, x: float, z: float, h: float, sx: float, sy: float, sz: float):
	var n: int = _r.randi() % 4
	w.prop("rock%d" % n, Vector3(x, h + 0.25 - 0.40 * sy, z), _r.randf_range(0, TAU), Vector3(sx, sy, sz), false, {"stone": ROCK})


# Tropfstein: hängt von der Decke, unten spitz zulaufend
static func _zapfen(w: World, x: float, z: float, h: float, sx: float, sy: float):
	var n: int = _r.randi() % 4
	w.prop("rock%d" % n, Vector3(x, h + 0.15 - 0.846 * sy, z), _r.randf_range(0, TAU), Vector3(sx, sy, sz_rauschen(sx)), false, {"stone": ROCK})


static func sz_rauschen(sx: float) -> float:
	return sx * _r.randf_range(0.85, 1.2)


# Fels in der Wand, in halber Höhe
static func _wandfels(w: World, x: float, z: float, y: float, sx: float, sy: float, sz: float):
	var n: int = _r.randi() % 4
	w.prop("rock%d" % n, Vector3(x, y - 0.19 * sy, z), _r.randf_range(0, TAU), Vector3(sx, sy, sz), false, {"stone": ROCK})


# ---------------------------------------------------------------- Kleine Helfer für Inhalt

static func _licht(w: World, pos: Vector3, col: Color, energy: float, reach: float):
	var l: OmniLight3D = OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	w.deco.add_child(l)
	l.position = pos


static func _kerzen(w: World, x: float, z: float, y: = 0.0, energy: = 1.6):
	for o in [Vector3.ZERO, Vector3(0.6, 0, 0.3), Vector3(-0.3, 0, 0.6)]:
		w.prop("candle_cluster", Vector3(x, y, z) + o, o.x * 4.0)
	_licht(w, Vector3(x, y + 1.1, z), WARM, energy, 9.0)
	_tabu_um(x, z, 1.2)


static func _sarg(w: World, x: float, z: float, y: = 0.0, yaw: = 0.0, s: = 1.0):
	w.prop("sarcophagus", Vector3(x, y, z), yaw, Vector3.ONE * s, true)
	_tabu_um(x, z, 1.7)


static func _ossuar(w: World, x: float, z: float, yaw: float, y: = 0.0):
	w.prop("ossuary_wall", Vector3(x, y, z), yaw, Vector3.ONE, true)
	_tabu_um(x, z, 1.8)


static func _bett(w: World, x: float, z: float, y: = 0.0, yaw: = 0.0, s: = 1.0):
	w.prop("child_bed", Vector3(x, y, z), yaw, Vector3.ONE * s, true)
	_tabu_um(x, z, 1.4)


static func _gegner(w: World, art: String, x: float, z: float, yaw: = PI, y: = 0.1):
	w.enemy(art, Vector3(x, _stand(x, z) + y, z), yaw)
	_tabu_um(x, z, 1.3)


# ---------------------------------------------------------------- Grundriss (wie alte Gruft)

static func _raeume_bauen(w: World):
	# Eingang und Gang zum Beinhaus
	_raum(w, -6, -8, 6, 10, {"n": [[-4, 4]], "e": [[2, 6]], "w": [[3, 7]]}, 8.5)
	_felshalle(w, -4, 10, 4, 22, 7.5, {"s": [[-4, 4]], "n": [[-4, 4]]}, FLOOR, 0.0, 0.9)
	# Beinhaus
	_raum(w, -14, 22, 14, 46, {"s": [[-4, 4]], "n": [[-4, 4]], "w": [[32, 36]], "e": [[34, 38]]}, 11.0)
	# Geheimkammer westlich des Beinhauses
	_raum(w, -22, 30, -14, 38, {"e": false}, 4.6)
	# Gang und Sarkophaghalle
	_felshalle(w, -4, 46, 4, 56, 8.5, {"s": [[-4, 4]], "n": [[-4, 4]]}, FLOOR, 0.0, 0.9)
	_raum(w, -16, 56, 16, 84, {"s": [[-4, 4]], "n": [[-2.5, 2.5]], "w": [[68, 72]]}, 12.0)
	# Atemarchiv (mit neuem Gang in die Schleierkluft an der Westwand)
	_raum(w, -46, 56, -22, 88, {"e": [[68, 72]], "n": [[-36, -32]], "w": [[76, 80]]}, 10.0, STONE, "wood")
	_raum(w, -36, 88, -32, 96, {"s": false, "n": false}, 4.6)
	# Versunkenes Ossuarium mit Gang zum Schiff und Tür zur Schleierkluft
	_raum(w, -52, 96, -18, 132, {"e": [[100, 104]], "s": [[-36, -32]], "w": [[98, 102]]}, 12.5)
	_raum(w, -18, 100, -11, 104, {"w": false, "e": false}, 4.6)
	# Schiff der Betten
	_raum(w, -11, 94, 11, 128, {"s": [[-2.5, 2.5]], "n": [[-2.5, 2.5]], "e": [[112, 116]], "w": [[100, 104]]}, 11.0)
	_felshalle(w, -2.5, 84, 2.5, 94, 5.6, {"s": [[-2.5, 2.5]], "n": [[-2.5, 2.5]]}, FLOOR, 0.0, 0.7)
	_felshalle(w, -2.5, 128, 2.5, 134, 5.6, {"s": [[-2.5, 2.5]], "n": [[-2.5, 2.5]]}, FLOOR, 0.0, 0.7)
	# Vorkammer und Herz der Gruft
	_raum(w, -8, 134, 8, 148, {"s": [[-2.5, 2.5]], "n": [[-3.5, 3.5]]}, 9.5)
	# Ostgalerie und ihre Verbinder
	_raum(w, 18, 32, 22, 118, {"w": [[34, 38], [112, 116]], "e": [[50, 54], [88, 92]]}, 7.0)
	_raum(w, 14, 34, 18, 38, {"w": false, "e": false}, 4.6)
	_raum(w, 11, 112, 18, 116, {"w": false, "e": false}, 4.8)
	# Pilgerhalle, Gang und Lenes Kammer
	_raum(w, 6, 2, 12, 6, {"w": false, "e": false}, 4.6)
	_raum(w, 12, -8, 34, 20, {"w": [[2, 6]], "e": [[2, 6]]}, 10.0)
	_raum(w, 34, 2, 38, 6, {"w": false, "e": false}, 4.6)
	_raum(w, 38, -5, 52, 13, {"w": [[2, 6]], "n": [[43, 47]]}, 8.5)
	# Beinkammern und ihre Gänge (mit Tür in den Knochenschlund)
	_raum(w, 22, 50, 28, 54, {"w": false, "e": false}, 4.6)
	_raum(w, 28, 36, 54, 68, {"w": [[50, 54]], "n": [[38, 42]], "e": [[56, 60]]}, 10.5)
	_raum(w, 38, 68, 42, 74, {"s": false, "n": false}, 4.6)
	# Schädelhalle (mit Tür in die Schattenkluft)
	_raum(w, 22, 88, 28, 92, {"w": false, "e": false}, 4.6)
	_raum(w, 28, 74, 58, 110, {"w": [[88, 92]], "s": [[38, 42]], "e": [[86, 90], [100, 104]]}, 12.0)
	# ---- Vier neue Felsflügel an den Rändern der Gruft
	# Pfortenkluft: westlich des Eingangs, vor den Toren
	_felshalle(w, -58, -34, -8.8, 6, 14.0, {"e": [[3, 7]]}, FLOOR, 0.0, 1.3)
	_schwelle(w, -6.4, 3.0, -6.0, 7.0)
	# Schleierkluft: westlich von Atemarchiv und Ossuarium, vor den Toren
	_felshalle(w, -88, 58, -54.8, 103, 15.0, {"e": [[76, 80], [98, 102]]}, FLOOR, 0.0, 1.3)
	_schwelle(w, -52.4, 98.0, -52.0, 102.0)
	# Gang vom Atemarchiv in die Schleierkluft (z 76..80)
	w.floor_(-52.4, 75.0, -46.0, 81.0, 0.0, FLOOR, 1.0)
	w.wall(Vector2(-52.4, 75.4), Vector2(-46.0, 75.4), 0.0, 6.2, ROCK, 1.0)
	w.wall(Vector2(-52.4, 80.6), Vector2(-46.0, 80.6), 0.0, 6.2, ROCK, 1.0)
	_solid(w, Vector3(-49.2, 6.7, 78.0), Vector3(7.4, 1.0, 7.0), ROCK)
	# Knochenschlund: östlich der Beinkammern, hinter der Atemtür
	_felshalle(w, 56.8, 28, 92, 72, 13.0, {"w": [[56, 60]]}, FLOOR, 0.0, 1.2)
	_schwelle(w, 54.0, 56.0, 54.4, 60.0)
	# Schattenkluft: östlich der Schädelhalle, hinter der Atemtür
	_felshalle(w, 60.8, 96, 96, 136, 14.0, {"w": [[100, 104]]}, FLOOR, 0.0, 1.2)
	_schwelle(w, 58.0, 100.0, 58.4, 104.0)


# ---------------------------------------------------------------- Terrassen: das Gebiet bekommt Höhe

static func _terrassen(w: World):
	# Beinhaus: erhöhter Altar in der Mitte des Saals
	_terrasse(w, -3.6, 30.0, 3.6, 38.0, T_BEIN)
	_stufen(w, 0.0, 30.0, T_BEIN, 0.0, 1.0, 2.6)
	_stufen(w, 0.0, 38.0, T_BEIN, 0.0, -1.0, 2.6)
	# Sarkophaghalle: Podest mit dem blutigen Altar, der Weg steigt darüber
	_terrasse(w, -7.0, 63.0, 7.0, 71.0, T_SARK)
	_stufen(w, 0.0, 63.0, T_SARK, 0.0, 1.0, 3.0)
	_stufen(w, 0.0, 71.0, T_SARK, 0.0, -1.0, 3.0)
	# Atemarchiv: kleine Schreibstube über dem Holz
	_terrasse(w, -31.0, 58.0, -24.0, 66.0, T_ATEM, "wood")
	_stufen(w, -27.5, 66.0, T_ATEM, 0.0, -1.0, 2.6)
	# Versunkenes Ossuarium: das Rittergrab als weite Plinthe
	_terrasse(w, -44.0, 108.0, -26.0, 124.0, T_OSS)
	_stufen(w, -34.0, 108.0, T_OSS, 0.0, 1.0, 2.8)
	_stufen(w, -26.0, 116.0, T_OSS, -1.0, 0.0, 2.8)
	_stufen(w, -34.0, 124.0, T_OSS, 0.0, -1.0, 2.8)
	# Schiff der Betten: das Wiegenbett in der Mitte
	_terrasse(w, -4.0, 104.0, 4.0, 118.0, T_SCHIFF)
	_stufen(w, 0.0, 104.0, T_SCHIFF, 0.0, 1.0, 2.6)
	_stufen(w, 0.0, 118.0, T_SCHIFF, 0.0, -1.0, 2.6)
	# Pilgerhalle: erhöhter Chor mit den Särgen
	_terrasse(w, 16.0, 11.0, 30.0, 17.0, T_PILG)
	_stufen(w, 23.0, 11.0, T_PILG, 0.0, 1.0, 3.0)
	# Beinkammern: Knochentisch in der Mitte
	_terrasse(w, 38.0, 46.0, 48.0, 58.0, T_BEINK)
	_stufen(w, 43.0, 46.0, T_BEINK, 0.0, 1.0, 2.6)
	_stufen(w, 38.0, 52.0, T_BEINK, 1.0, 0.0, 2.6)
	# Schädelhalle: der Altar steht auf einem weiten Absatz
	_terrasse(w, 36.0, 82.0, 52.0, 102.0, T_SCHAEDEL)
	_stufen(w, 36.0, 90.0, T_SCHAEDEL, 1.0, 0.0, 3.0)
	_stufen(w, 40.0, 82.0, T_SCHAEDEL, 0.0, 1.0, 3.0)
	# Herz der Gruft: zwei Sockel für die Särge
	for cx in [-6.5, 6.5]:
		_terrasse(w, cx - 1.3, 144.4, cx + 1.3, 147.6, T_HERZ)
	# ---- Runde Felsterrassen in den neuen Felsflügeln (Höhen 1,9 / 3,4 / 2,7 m)
	# Pfortenkluft
	_scheibe(w, -44, -21, 8.0, 1.9, 0.81)
	_scheibe(w, -20, -25, 5.5, 3.4, -0.75)
	_scheibe(w, -49, -2, 4.0, 2.8, 2.00)
	# Schleierkluft
	_scheibe(w, -74, 72, 7.0, 1.9, 0.88)
	_scheibe(w, -80, 90, 5.5, 3.4, 2.09)
	_scheibe(w, -62, 65, 4.2, 2.8, -0.23)
	# Knochenschlund
	_scheibe(w, 76, 42, 7.0, 1.9, -0.785)
	_scheibe(w, 84, 60, 5.5, 3.5, -2.45)
	_scheibe(w, 65, 34, 4.0, 2.7, 0.15)
	# Schattenkluft
	_scheibe(w, 75, 114, 6.5, 1.9, 0.0)
	_scheibe(w, 86, 128, 4.8, 3.5, -2.28)
	_scheibe(w, 67, 130, 4.0, 2.7, 2.40)


# ---------------------------------------------------------------- Inhalt

static func _inhalt(w: World):
	_eingang(w)
	_beinhaus(w)
	_sarkophaghalle(w)
	_atemarchiv(w)
	_ossuarium(w)
	_schiff(w)
	_ostgalerie(w)
	_pilgerhalle(w)
	_lenes_kammer(w)
	_beinkammern(w)
	_schaedelhalle(w)
	_herz(w)
	_pfortenkluft(w)
	_schleierkluft(w)
	_knochenschlund(w)
	_schattenkluft(w)


static func _eingang(w: World):
	w.spawn("g_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("g_tor", Vector3(3.5, 0, 1), "Gruftpforte")
	w.note("g1", Vector3(-4, 0, 4))
	_kerzen(w, -4.6, 7.5)
	w.prop("coffin", Vector3(-5, 0, -2), 0.1, Vector3.ONE, true)
	w.prop("skull_pile", Vector3(5, 0, 8), 1.0)
	w.prop("crypt_arch", Vector3(0, 0, 10), 0.0)
	_tabu_um(3.5, 1, 2.6)
	_tabu_um(-4, 4, 2.0)
	_tabu_um(-5, -2, 1.8)
	_tabu_um(5, 8, 1.8)
	_tabu_um(0, -2.5, 3.0)
	# Der erste Blick: kalter Luftzug aus dem Gang, nasse Stufen zur Pforte
	_licht(w, Vector3(0, 2.6, 8.6), TEAL, 0.9, 9.0)
	w.prop("rubble", Vector3(4.4, 0, 4.0), 0.8, Vector3.ONE * 0.45)
	w.prop("bone_pile", Vector3(-5.0, 0, 6.2), 2.2, Vector3.ONE * 0.8)
	w.prop("crypt_arch", Vector3(0, 0, 22), 0.0)
	_kerzen(w, -1.9, 16.0, 0.0, 1.1)


static func _beinhaus(w: World):
	# Knochenwände wie bisher, dazu der erhöhte Altar in der Mitte
	for x in [-10.0, -7.0, 7.0, 10.0]:
		_ossuar(w, x, 22.7, 0.0)
		_ossuar(w, x, 45.3, PI)
	for z in [26.0, 29.0, 40.5, 43.5]:
		_ossuar(w, -13.3, z, PI / 2)
	for z in [25.5, 28.5, 42.0]:
		_ossuar(w, 13.3, z, -PI / 2)
	for x in [-6.0, 6.0]:
		for z in [29.0, 39.0]:
			w.prop("pillar", Vector3(x, 0, z), 0.0, Vector3(1, 0.85, 1), true)
			_tabu_um(x, z, 1.2)
	w.prop("altar_blood", Vector3(0, T_BEIN, 34), 0.0, Vector3.ONE, true)
	_kerzen(w, 0.0, 34.0, T_BEIN, 1.9)
	w.prop("skull_pile", Vector3(-2.6, T_BEIN, 32.2), 0.5)
	w.prop("bone_pile", Vector3(2.4, T_BEIN, 36.0), 1.4)
	_kerzen(w, -11.0, 43.0)
	_kerzen(w, 10.5, 24.5)
	w.illusory_wall("g_secret", Vector3(-14, 2.3, 34), Vector3(0.82, 4.6, 4.0), STONE)
	_gegner(w, "hollow", -7, 31, PI / 2)
	_gegner(w, "ghoul", -10, 41, PI / 2)
	_gegner(w, "ghoul", 9, 27)
	_gegner(w, "penitent", 4, 43)
	w.item("g_glut1", Vector3(12, 0, 24.5), "glut", 1, "Glutstein")
	_tabu_um(12, 24.5, 1.8)
	# Geheimkammer hinter der Westwand
	w.chest("g_ring", Vector3(-20, 0, 34), PI / 2, "ring", "aschering", "Ring der letzten Glut (Talisman)")
	w.prop("coffin", Vector3(-18, 0, 31.3), PI / 2, Vector3.ONE, true)
	_kerzen(w, -20.5, 36.5, 0.0, 1.2)


static func _sarkophaghalle(w: World):
	w.prop("crypt_arch", Vector3(0, 0, 56), 0.0)
	# Podest: Altar und zwei Särge
	w.prop("altar_blood", Vector3(0, T_SARK, 67), 0.0, Vector3.ONE, true)
	_kerzen(w, 0.0, 65.4, T_SARK, 2.0)
	_sarg(w, -4.8, 68.6, T_SARK, PI / 2)
	_sarg(w, 4.8, 68.6, T_SARK, PI / 2)
	# Särge zu ebener Erde
	for x in [-11.0, 11.0]:
		for z in [62.0, 70.0, 78.0]:
			_sarg(w, x, z, 0.0, 0.0)
	for x in [-5.5, 5.5]:
		_sarg(w, x, 78.0, 0.0, 0.0)
	for x in [-14.0, 14.0]:
		for z in [60.0, 70.0, 80.0]:
			w.prop("pillar", Vector3(x, 0, z), 0.0, Vector3(1, 0.85, 1), true)
			_tabu_um(x, z, 1.2)
	w.prop("hanging_cage", Vector3(-8, 4.4, 67), 0.0)
	w.prop("hanging_cage", Vector3(8, 4.3, 75), 1.0)
	# Flammenrätsel vor der Atemtür
	var b1: = ["g_herz", "g_mutter"]
	w.barrier("gr_atem", Vector3(0, 0, 84), 0.0, 5.2, 4.7, "stein", b1)
	w.flame_puzzle("gr_atem", [Vector3(-7.5, 0, 81), Vector3(-3.6, 0, 74), Vector3(7.5, 0, 81)], [2, 0, 1],
		["Schale der Mutter", "Schale des Königs", "Schale des Kindes"], "Drei Atemzüge, richtig gezählt. Die Atemtür sinkt in den Boden.", b1)
	w.prop("statue_angel", Vector3(-10.0, 0, 82.3), 2.6, Vector3.ONE * 0.8, true)
	_bett(w, 10.6, 81.5, 0.0, PI / 2)
	w.prop("throne", Vector3(-1.6, 0, 74), PI, Vector3.ONE * 0.6, true)
	w.tablet(Vector3(3.8, 0, 82.6), PI, "Über der Atemtür", ["Drei Schalen: Mutter, König, Kind. Entzünde sie in der Reihenfolge, in der der Atem stockte.", "Die Atemzähler haben es aufgeschrieben, im Archiv hinter der Westwand."])
	w.hint(Vector3(0, 0, 78), 6.0, "Die Atemtür ist versiegelt. Drei Flammenschalen warten.")
	for p in [Vector3(-7.5, 0, 81), Vector3(-3.6, 0, 74), Vector3(7.5, 0, 81), Vector3(3.8, 0, 82.6), Vector3(-1.6, 0, 74), Vector3(-10.0, 0, 82.3)]:
		_tabu_um(p.x, p.z, 1.8)
	_kerzen(w, -14.0, 82.0)
	_kerzen(w, 14.0, 58.0)
	_gegner(w, "brute", 0, 78)
	_gegner(w, "ghoul", -8, 63, PI / 2)
	_gegner(w, "ghoul", 8, 66, -PI / 2)
	_gegner(w, "wraith", -11, 80)
	_gegner(w, "priest", 13, 81)
	_gegner(w, "hollow", 11, 75)
	w.note("g2", Vector3(-13.5, 0, 66))
	w.item("g_runes1", Vector3(14, 0, 76), "runes", 3000, "Verlorene Seele (3000 Runen)")
	_tabu_um(-13.5, 66, 1.6)
	_tabu_um(14, 76, 1.8)


static func _atemarchiv(w: World):
	# Regale: an der Westwand bleibt der neue Durchgang (z 76..80) frei
	for z in [59.0, 65.0, 71.0, 83.0]:
		w.dungeon("shelf_large", Vector3(-44.8, 0.2, z), PI / 2, 0.7, 0.6)
		w.dungeon("shelves", Vector3(-44.8, 2.6, z), PI / 2, 0.7)
		_tabu_um(-44.8, z, 1.5)
	for z in [59.0, 65.0, 77.0, 83.0]:
		w.dungeon("shelf_large", Vector3(-23.2, 0.2, z), -PI / 2, 0.7, 0.6)
		w.dungeon("shelves", Vector3(-23.2, 2.6, z), -PI / 2, 0.7)
		_tabu_um(-23.2, z, 1.5)
	for x in [-40.0, -34.0]:
		for z in [64.0, 76.0]:
			w.dungeon("table_long_decorated_A", Vector3(x, 0, z), PI / 2, 0.6, 0.9)
			w.dungeon("chair", Vector3(x + 1.6, 0, z), -PI / 2, 0.65)
			_kerzen(w, x, z - 1.0, 0.92, 1.2)
	# Schreibstube auf dem Holzpodest
	w.dungeon("table_long_decorated_A", Vector3(-27.5, T_ATEM, 61.6), PI / 2, 0.62, 0.9)
	w.dungeon("chair", Vector3(-25.9, T_ATEM, 61.6), -PI / 2, 0.65)
	_kerzen(w, -27.5, 60.4, T_ATEM + 0.92, 1.3)
	for k in [[-29.8, 60.0, 0.35], [-29.5, 63.4, -0.2]]:
		w.deco_box(Vector3(k[0], T_ATEM + 0.03, k[1]), Vector3(0.5, 0.06, 0.36), "wood", Vector3(0, k[2], 0))
	w.litter(-44, 58, -24, 86, 0, 26, "wood")
	w.tablet(Vector3(-34, 0, 70), PI / 2, "Buch der Atemzähler", ["Zuerst stockte dem Kind der Atem.", "Dann hielt die Mutter den ihren an, um seinen zu hören.", "Zuletzt befahl der König der Sonne stillzustehen."])
	_tabu_um(-34, 70, 1.8)
	_gegner(w, "priest", -42, 71, PI / 2)
	_gegner(w, "cultist", -34, 82, PI)
	w.chest("g_archiv", Vector3(-43, 0, 86), PI / 2, "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	_tabu_um(-43, 86, 2.0)


static func _ossuarium(w: World):
	w.prop("crypt_arch", Vector3(-34, 0, 96), 0.0)
	# Rittergrab auf der Plinthe
	w.prop("sarcophagus", Vector3(-35, T_OSS, 114), PI / 2, Vector3.ONE, true)
	w.prop("statue_knight", Vector3(-35, T_OSS, 121), PI, Vector3.ONE * 1.1, true)
	for x in [-46.0, -40.0, -28.0]:
		for z in [110.0, 122.0]:
			var auf: float = _stand(x, z)
			w.prop("pillar", Vector3(x, auf, z), 0.0, Vector3(1.2, 1.1, 1.2), true)
			if auf <= 0.0:
				_tabu_um(x, z, 1.5)
	for z in [104.0, 124.0]:
		w.prop("pillar", Vector3(-24.0, 0, z), 0.0, Vector3(1.2, 1.1, 1.2), true)
		_tabu_um(-24.0, z, 1.5)
	# Knochenwand im Norden
	for i in 8:
		var x: float = -48.0 + i * 3.8
		_ossuar(w, x, 131.2, PI)
		w.prop("ossuary_wall", Vector3(x, 3.0, 131.4), PI, Vector3.ONE, true)
	for z in [106.0, 112.0, 120.0]:
		_sarg(w, -50.5, z, 0.0, PI / 2)
	_kerzen(w, -50.0, 98.0, 0.0, 1.8)
	_kerzen(w, -21.0, 129.0, 0.0, 1.8)
	_kerzen(w, -50.0, 129.0, 0.0, 1.8)
	_licht(w, Vector3(-35, 5.4, 116), GREEN, 1.6, 16.0)
	w.litter(-52, 96, -18, 132, 0, 48, "bone")
	w.litter(-52, 96, -18, 132, 0, 24, "stone")
	# Hauptweg: Gitter öffnet der Hebel im Schiff der Betten
	var b1: = ["g_herz", "g_mutter"]
	w.barrier("gr_ritter", Vector3(-14.5, 0, 102), PI / 2, 4.2, 4.7, "gitter", b1)
	w.lever("gr_ritter", Vector3(-7.2, 0, 96.5), "Das Gitter zum versunkenen Ossuarium fährt in den Boden.", "Hebel ziehen", "hebel", b1)
	_tabu_um(-14.5, 102, 2.0)
	_tabu_um(-7.2, 96.5, 1.8)
	_gegner(w, "knochenritter", -35, 117, PI, 0.1)
	w.chest("g_ritter", Vector3(-35, 0, 129), PI, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	_tabu_um(-35, 129, 2.0)


static func _schiff(w: World):
	w.prop("crypt_arch", Vector3(0, 0, 94), 0.0)
	# Wiegenbett auf dem Podest
	for z in [108.0, 114.0]:
		for x in [-2.4, 2.4]:
			_bett(w, x, z, T_SCHIFF, 0.0)
	# Betten zu ebener Erde, links und rechts der Mittelbahn
	for z in [97.0, 102.0, 114.0, 121.0, 126.0]:
		for x in [-9.2, 9.2]:
			_bett(w, x, z, 0.0, PI / 2)
	_kerzen(w, -9.5, 113.0)
	_kerzen(w, -2.8, 126.5, 0.0, 1.3)
	_kerzen(w, 9.0, 95.5, 0.0, 1.3)
	_kerzen(w, 0.0, 111.0, T_SCHIFF, 1.2)
	_gegner(w, "penitent", -6, 101)
	_gegner(w, "penitent", 4.5, 120)
	_gegner(w, "ghoul", -8, 109, PI / 2)
	_gegner(w, "ghoul", 6.5, 115, -PI / 2)
	_gegner(w, "ghoul", -7, 123, PI / 2)
	_gegner(w, "wraith", 0, 111, 0.0, 0.1)
	_gegner(w, "priest", -7.5, 118)
	w.item("g_knives", Vector3(-9.5, 0, 126), "knives", 5, "Wurfmesser x5")
	_tabu_um(-9.5, 126, 1.8)
	# Hauptweg: das Herzgitter öffnet der Hebel in der Schädelhalle
	var b2: = ["g_herz", "g_mutter"]
	w.barrier("gr_herz", Vector3(0, 0, 128.2), 0.0, 5.2, 4.7, "gitter", b2)
	w.locked_hint("gr_herz", Vector3(0, 0, 126.8), "Herzgitter untersuchen", "Die Kette des Gitters läuft durch die Ostgalerie, bis in die Schädelhalle.", b2)


static func _ostgalerie(w: World):
	w.gate_and_lever("g_short", Vector3(16, 0, 36), PI / 2, Vector3(20.8, 0, 41))
	_tabu_um(16, 36, 3.0)
	_tabu_um(20.8, 41, 1.8)
	_kerzen(w, 21.0, 56.0, 0.0, 1.2)
	_kerzen(w, 21.0, 98.0, 0.0, 1.2)
	for z in [60.0, 72.0, 82.0, 102.0]:
		w.prop("coffin", Vector3(21.2, 0, z), 0.0, Vector3.ONE, true)
		w.prop("bone_pile", Vector3(19.0, 0, z + 5.0), 2.0, Vector3.ONE * 0.85)
		_tabu_um(21.2, z, 1.5)
	_gegner(w, "wraith", 20, 74, 0.0)
	_gegner(w, "hollow", 20, 97, 0.0)
	w.item("g_glut2", Vector3(20, 0, 34), "glut", 2, "Glutsteine x2")
	w.chest("g_scherbe", Vector3(20, 0, 117), PI, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	_tabu_um(20, 34, 1.8)
	_tabu_um(20, 117, 2.0)


static func _pilgerhalle(w: World):
	# Chor auf der Terrasse
	for x in [19.5, 23.0, 26.5]:
		_sarg(w, x, 14.0, T_PILG, 0.0)
	w.prop("shrine_candles", Vector3(16.8, T_PILG, 13.0), PI / 2, Vector3.ONE, false)
	# Särge zu ebener Erde
	_sarg(w, 17.0, -3.0, 0.0, 0.0)
	_sarg(w, 23.0, -3.0, 0.0, 0.0)
	_sarg(w, 29.0, -3.0, 0.0, 0.0)
	for x in [15.0, 31.0]:
		for z in [-5.0, 17.0]:
			w.prop("pillar", Vector3(x, 0, z), 0.0, Vector3(1, 0.95, 1), true)
			_tabu_um(x, z, 1.2)
	_kerzen(w, 23.0, 18.0)
	_kerzen(w, 20.0, -6.5)
	w.litter(12.8, -7.2, 33.2, 7.5, 0.0, 20, "bone")
	w.litter(12.8, -7.2, 33.2, 7.5, 0.0, 14, "stone")
	# Offene Särge mit Ghulen (Fund aus geheim.gd: bleiben frei)
	_tabu_um(20, 6, 2.6)
	_tabu_um(26, 2, 2.6)
	_tabu_um(23, 4, 3.0)
	_tabu_um(18.6, 6, 2.0)


static func _lenes_kammer(w: World):
	for x in [39.5, 42.0, 49.0, 51.0]:
		_bett(w, x, 10.2, 0.0, 0.0)
	w.dungeon("shelf_large", Vector3(51.2, 1.2, 0), -PI / 2, 0.65)
	w.dungeon("shelves", Vector3(51.2, 1.2, 7), -PI / 2, 0.65)
	_tabu_um(51.2, 3.5, 2.4)
	w.dungeon("table_long_decorated_A", Vector3(46, 0, -2.5), 0.0, 0.6, 0.9)
	_tabu_um(46, -2.5, 2.2)
	_kerzen(w, 49.0, -3.5)
	_kerzen(w, 39.2, 5.0)
	w.npc("lene", Vector3(46, 0, 1.5), -PI / 2)
	_tabu_um(46, 1.5, 2.2)
	w.item("g_glut3", Vector3(50.2, 0, 12.0), "glut", 2, "Glutsteine x2")
	_tabu_um(50.2, 12.0, 1.8)
	# Wand zur Kammer der Stillen bleibt Scheinwand aus geheim.gd
	_tabu_um(45, 13, 3.6)


static func _beinkammern(w: World):
	for z in [43.0, 61.0]:
		for x in [34.0, 41.0, 48.0]:
			_ossuar(w, x, z, 0.0)
	w.prop("hanging_cage", Vector3(43, 3.2, 52), 0.0)
	for x in [33.0, 51.0]:
		w.prop("pillar", Vector3(x, 0, 52), 0.0, Vector3(1, 0.95, 1), true)
		_tabu_um(x, 52, 1.2)
	_kerzen(w, 52.0, 38.5)
	_kerzen(w, 30.0, 66.0)
	_kerzen(w, 51.0, 64.0)
	_gegner(w, "ghoul", 35, 43, -PI / 2)
	_gegner(w, "hollow", 33, 57, PI)
	_gegner(w, "penitent", 47, 65, PI)
	w.item("g_runes2", Vector3(52, 0, 66), "runes", 3600, "Verlorene Seele (3600 Runen)")
	_tabu_um(52, 66, 1.8)
	# Ecken mit Knochenhaufen
	for p in [[29.6, 37.6], [52.4, 37.6], [29.6, 66.4], [52.4, 66.4]]:
		w.prop("skull_pile", Vector3(p[0], 0, p[1]), p[0] + p[1])
		w.prop("bone_pile", Vector3(p[0] + 0.5, 0, p[1] + 0.4), p[0] * 0.3)
		_tabu_um(p[0], p[1], 1.4)


static func _schaedelhalle(w: World):
	w.prop("altar_blood", Vector3(45, T_SCHAEDEL, 92), PI / 2, Vector3.ONE * 1.3, true)
	_kerzen(w, 45.0, 92.0, T_SCHAEDEL, 2.0)
	for i in 8:
		var a: float = i * TAU / 8.0 + TAU / 16.0
		w.prop("pillar", Vector3(44 + sin(a) * 6.5, T_SCHAEDEL, 92 + cos(a) * 8.5), 0.0, Vector3(1, 0.95, 1), true)
	for z in [78.0, 84.0, 96.0, 102.0]:
		w.prop("coffin", Vector3(56.4, 0, z), 0.0, Vector3.ONE, true)
		_ossuar(w, 57.3, z + 3.0, -PI / 2)
		_tabu_um(56.4, z, 1.5)
	_kerzen(w, 30.0, 108.0)
	_kerzen(w, 55.0, 76.0)
	w.litter(28.8, 74.8, 57.2, 109.2, 0.0, 40, "bone")
	w.litter(28.8, 74.8, 57.2, 109.2, 0.0, 20, "stone")
	_gegner(w, "brute", 50, 100, PI, 0.1)
	_gegner(w, "wraith", 34, 104, PI)
	_gegner(w, "priest", 52, 80, -PI / 2)
	_gegner(w, "ghoul", 31, 84, 0.0)
	w.chest("g_kiste2", Vector3(55, 0, 108), PI, "glut", 3, "Glutsteine x3")
	_tabu_um(55, 108, 2.0)
	# Hebel für das Herzgitter und Scheinwand zur Beinnische
	w.lever("gr_herz", Vector3(55.5, 0, 93), "Tief in der Gruft rasselt ein Gitter. Der Weg zum Herzen ist frei.", "Hebel ziehen", "hebel", ["g_herz", "g_mutter"])
	_tabu_um(55.5, 93, 2.0)
	_tabu_um(58, 88, 3.4)


static func _herz(w: World):
	w.prop("crypt_arch", Vector3(0, 0, 134), 0.0)
	w.bonfire("g_herz", Vector3(-4.5, 0, 141), "Herz der Gruft")
	w.note("g3", Vector3(5, 0, 143))
	_kerzen(w, 6.0, 137.0)
	for cx in [-6.5, 6.5]:
		_sarg(w, cx, 146.0, T_HERZ, 0.0)
	_tabu_um(-4.5, 141, 2.6)
	_tabu_um(5, 143, 1.8)


static func _arena(w: World):
	var c: = Vector3(0, 0, 179)
	w.arena(c, 22.0, 148.0, {"mat": STONE, "floor": FLOOR, "h": 10.0, "deco": "ossuary", "ceil": 10.5, "torch": Color(0.6, 0.9, 0.7)})
	for i in 26:
		var a: float = i * TAU / 26.0
		if abs(angle_difference(a, PI)) < 0.45:
			continue
		var d: = Vector3(sin(a), 0, cos(a))
		if i % 6 == 3:
			_kerzen(w, c.x + d.x * 19.8, c.z + d.z * 19.8, 0.0, 2.0)
		else:
			w.prop("child_bed", c + d * 20.2, a, Vector3.ONE, true)
	for i in 10:
		var a: float = i * TAU / 10.0
		w.prop("hanging_cage", c + Vector3(sin(a) * 19.0, 3.5, cos(a) * 19.0), a)
	w.fog(Vector3(0, 0, 151), 7.6, "mutter", c + Vector3(0, 0.1, 9), c, 21.6)
	if G.flag("boss_mutter"):
		w.bonfire("g_mutter", c + Vector3(0, 0, 9), "Wiege der Mutter")
	# Felsgewölbe über der Arena und Fels am Rand außerhalb des Kampfrings
	for i in 30:
		var a: float = i * TAU / 30.0 + _r.randf_range(-0.06, 0.06)
		var d: float = _r.randf_range(8.0, 21.5)
		_deckenfels(w, c.x + sin(a) * d, c.z + cos(a) * d, 10.5, _r.randf_range(2.2, 4.2), _r.randf_range(0.7, 1.5), _r.randf_range(2.2, 4.2))
	for i in 22:
		var a: float = _r.randf_range(0, TAU)
		var d: float = _r.randf_range(4.0, 21.0)
		_zapfen(w, c.x + sin(a) * d, c.z + cos(a) * d, 10.5, _r.randf_range(0.3, 0.55), _r.randf_range(1.0, 2.1))
	for i in 28:
		var a: float = i * TAU / 28.0
		if abs(angle_difference(a, PI)) < 0.5:
			continue
		var d: = Vector2(sin(a), cos(a))
		var sx: float = _r.randf_range(0.9, 1.6)
		_fels(w, c.x + d.x * 22.5, c.z + d.y * 22.5, sx, _r.randf_range(0.8, 1.7), sx, _r.randf_range(0, TAU), 0.0, 0.52 * sx)


# ---------------------------------------------------------------- Wasser, Tropfen, Fels

# ---------------------------------------------------------------- Die vier neuen Felsflügel

static func _pfortenkluft(w: World):
	_kerzen(w, -49.5, -18.5, 1.9, 1.8)
	_kerzen(w, -21.5, -24.0, 3.4, 1.6)
	_kerzen(w, -51.0, -2.5, 2.8, 1.5)
	_licht(w, Vector3(-34, 4.2, -18), TEAL, 1.3, 17.0)
	_licht(w, Vector3(-22, 6.0, -10), GREEN, 1.0, 14.0)
	w.prop("sarcophagus", Vector3(-46.8, 1.9, -22.8), 0.4, Vector3.ONE, true)
	_tabu_um(-46.8, -22.8, 2.4)
	w.chest("g_pforte", Vector3(-42.2, 1.9, -24.6), 0.6, "runes", 3800, "Verlorene Seele (3800 Runen)")
	_tabu_um(-42.2, -24.6, 2.2)
	w.item("g_pforteglut", Vector3(-21.5, 3.4, -26.5), "glut", 2, "Glutsteine x2")
	_tabu_um(-21.5, -26.5, 2.0)
	w.prop("statue_angel", Vector3(-23.0, 3.4, -23.4), -0.6, Vector3.ONE * 0.9, true)
	_tabu_um(-23.0, -23.4, 2.0)
	w.tablet(Vector3(-55.8, 0, -4.0), PI / 2, "In den Fels geritzt", ["»Die Gruft wächst weiter, als hätte sie Hunger.«", "»Wo der Gang sich weitet, hat der Fels die alten Kammern nach oben gedrückt.«"])
	_tabu_um(-55.8, -4.0, 1.8)
	_gegner(w, "ghoul", -34, -18, PI / 2)
	_gegner(w, "penitent", -42, -8)
	_gegner(w, "wraith", -22, -6, 0.0)
	w.water(-36.0, -10.0, -24.0, -2.0, 0.045, Color(0.02, 0.06, 0.052))
	for k in [[-33.0, -8.0], [-27.5, -3.6], [-30.5, -6.4]]:
		w.prop("rock%d" % (absi(int(k[0])) % 4), Vector3(k[0], 0.25, k[1]), k[0], Vector3.ONE * 0.5, false, {"stone": ROCK})
	w.prop("crypt_arch", Vector3(-9.8, 0, 5), PI / 2)
	w.litter(-58, -34, -9, 6, 0.0, 55, "bone")
	w.litter(-58, -34, -9, 6, 0.0, 30, "stone")
	w.mist(Vector3(-34, 0.3, -12), Vector3(22, 2.4, 18), 0.14, Color(0.45, 0.66, 0.55))


static func _schleierkluft(w: World):
	_kerzen(w, -77.5, 68.0, 1.9, 1.9)
	_kerzen(w, -83.5, 89.5, 3.4, 1.6)
	_kerzen(w, -64.0, 67.5, 2.8, 1.5)
	_licht(w, Vector3(-70, 4.6, 74), TEAL, 1.4, 18.0)
	_licht(w, Vector3(-68, 6.5, 92), GREEN, 1.1, 15.0)
	w.prop("sarcophagus", Vector3(-75.0, 1.9, 70.0), 1.2, Vector3.ONE, true)
	_tabu_um(-75.0, 70.0, 2.4)
	w.chest("g_schleier", Vector3(-73.0, 1.9, 76.0), -0.5, "glut", 4, "Glutsteine x4")
	_tabu_um(-73.0, 76.0, 2.2)
	w.item("g_schleierglut", Vector3(-81.0, 3.4, 91.5), "glut", 2, "Glutsteine x2")
	_tabu_um(-81.0, 91.5, 2.0)
	w.prop("statue_knight", Vector3(-78.0, 3.4, 88.2), 0.4, Vector3.ONE, true)
	_tabu_um(-78.0, 88.2, 2.0)
	w.tablet(Vector3(-56.8, 0, 61.0), 0.0, "Tafel der Schleier", ["»Der Vorhang aus Stein fällt, wo die Mutter weint.«", "»Wer die Klage hört, findet unten das Rittergrab.«"])
	_tabu_um(-56.8, 61.0, 1.8)
	_gegner(w, "ghoul", -64, 81.5, PI / 2)
	_gegner(w, "wraith", -78, 62, 0.0)
	_gegner(w, "priest", -62, 92, PI / 2)
	w.water(-74.0, 88.0, -64.0, 96.0, 0.045, Color(0.02, 0.06, 0.052))
	for k in [[-71.0, 91.0], [-66.5, 93.0], [-68.5, 89.6]]:
		w.prop("rock%d" % (absi(int(k[1])) % 4), Vector3(k[0], 0.25, k[1]), k[1], Vector3.ONE * 0.5, false, {"stone": ROCK})
	for k in [[-84.0, 60.5], [-57.0, 84.0], [-85.0, 78.0]]:
		w.prop("rock%d" % (absi(int(k[0])) % 4), Vector3(k[0], 1.8, k[1]), k[0], Vector3(2.2, 3.6, 2.2), false, {"stone": ROCK})
		w.cylinder_col(Vector3(k[0], 0, k[1]), 1.1, 4.0)
		_tabu_um(k[0], k[1], 2.4)
	w.litter(-88, 58, -55, 103, 0.0, 55, "bone")
	w.litter(-88, 58, -55, 103, 0.0, 30, "stone")
	w.mist(Vector3(-68, 0.3, 84), Vector3(22, 2.4, 18), 0.14, Color(0.45, 0.66, 0.55))


static func _knochenschlund(w: World):
	_kerzen(w, 74.0, 38.5, 1.9, 1.8)
	_kerzen(w, 83.0, 62.5, 3.5, 1.6)
	_kerzen(w, 63.5, 32.5, 2.7, 1.5)
	_licht(w, Vector3(76, 4.2, 44), TEAL, 1.3, 17.0)
	_licht(w, Vector3(70, 6.0, 60), GREEN, 1.0, 15.0)
	w.prop("sarcophagus", Vector3(74.5, 1.9, 40.5), 0.9, Vector3.ONE, true)
	_tabu_um(74.5, 40.5, 2.4)
	w.chest("g_schlund", Vector3(78.5, 1.9, 40.5), -0.4, "glut", 3, "Glutsteine x3")
	_tabu_um(78.5, 40.5, 2.2)
	w.item("g_schlundmesser", Vector3(85.2, 3.5, 61.5), "knives", 6, "Wurfmesser x6")
	_tabu_um(85.2, 61.5, 2.0)
	w.tablet(Vector3(59.4, 0, 66.0), 0.0, "Knochentafel", ["»Was die Mutter nicht mehr trägt, sammeln die Kammern.«", "»Der Schlund frisst, was übrig bleibt, und wächst weiter.«"])
	_tabu_um(59.4, 66.0, 1.8)
	_gegner(w, "ghoul", 66, 54, PI / 2)
	_gegner(w, "hollow", 84, 44)
	w.water(80.0, 30.0, 88.0, 36.0, 0.045, Color(0.02, 0.06, 0.052))
	for k in [[82.0, 32.5], [86.0, 34.5], [84.5, 31.2]]:
		w.prop("rock%d" % (absi(int(k[0])) % 4), Vector3(k[0], 0.25, k[1]), k[0], Vector3.ONE * 0.5, false, {"stone": ROCK})
	w.litter(57, 28, 92, 72, 0.0, 50, "bone")
	w.litter(57, 28, 92, 72, 0.0, 28, "stone")
	w.mist(Vector3(76, 0.3, 50), Vector3(20, 2.4, 18), 0.14, Color(0.45, 0.66, 0.55))


static func _schattenkluft(w: World):
	_kerzen(w, 77.5, 111.0, 1.9, 1.9)
	_kerzen(w, 89.0, 130.0, 3.5, 1.6)
	_kerzen(w, 65.5, 127.5, 2.7, 1.5)
	_licht(w, Vector3(78, 4.6, 116), TEAL, 1.4, 18.0)
	_licht(w, Vector3(68, 6.0, 108), GREEN, 1.1, 15.0)
	w.prop("altar_blood", Vector3(72.5, 1.9, 112.5), 0.5, Vector3.ONE * 1.2, true)
	_tabu_um(72.5, 112.5, 2.4)
	w.chest("g_schatten", Vector3(77.5, 1.9, 112.5), 0.6, "runes", 5200, "Verlorene Seele (5200 Runen)")
	_tabu_um(77.5, 112.5, 2.2)
	w.item("g_schattenglut", Vector3(87.0, 3.5, 129.5), "glut", 4, "Glutsteine x4")
	_tabu_um(87.0, 129.5, 2.0)
	w.tablet(Vector3(63.4, 0, 98.2), 0.0, "Tafel im Schatten", ["»Die Schattenkluft war das erste Bett der Mutter.«", "»Wer hier oben steht, hört sie unten im Herz schreien.«"])
	_tabu_um(63.4, 98.2, 1.8)
	_gegner(w, "wraith", 66, 106, 0.0)
	_gegner(w, "ghoul", 84, 118, PI / 2)
	w.water(84.0, 98.0, 92.0, 104.0, 0.045, Color(0.02, 0.06, 0.052))
	for k in [[86.0, 100.2], [90.0, 102.0], [88.0, 98.8]]:
		w.prop("rock%d" % (absi(int(k[0])) % 4), Vector3(k[0], 0.25, k[1]), k[0], Vector3.ONE * 0.5, false, {"stone": ROCK})
	w.litter(61, 96, 96, 136, 0.0, 50, "bone")
	w.litter(61, 96, 96, 136, 0.0, 28, "stone")
	w.mist(Vector3(76, 0.3, 118), Vector3(20, 2.4, 18), 0.14, Color(0.45, 0.66, 0.55))


static func _gewässer(w: World):
	var col: = Color(0.02, 0.06, 0.052)
	for k in [[1.2, -5.6, 3.2, -4.2], [-12.6, 27.0, -8.4, 30.2], [8.6, 41.2, 12.4, 44.4], [-13.5, 75.0, -9.5, 79.0], [9.0, 72.0, 13.0, 76.0],
			[-9.6, 95.6, -5.2, 99.6], [5.0, 123.0, 9.6, 126.8], [-24.0, 124.5, -19.5, 127.5], [-50.0, 100.0, -45.6, 105.0],
			[29.4, 95.0, 33.8, 100.0], [30.0, 38.6, 34.6, 42.6], [1.4, 137.6, 4.6, 140.6], [14.5, 3.0, 17.5, 6.2]]:
		w.water(k[0], k[1], k[2], k[3], 0.035, col)
	for k in [[2.6, -3.0, 6.0], [-9.0, 33.0, 7.0], [8.4, 40.0, 7.0], [10.6, 75.0, 7.0], [-8.0, 62.0, 7.0], [6.0, 108.0, 7.0], [-30.0, 112.0, 8.0], [33.0, 96.0, 8.0], [50.0, 62.0, 7.0], [-6.0, 142.0, 7.0], [8.0, 184.0, 10.5], [-10.0, 170.0, 10.5], [20.0, 179.0, 10.5]]:
		_tropfen(w, k[0], k[1], k[2])
	w.mist(Vector3(0, 0.3, 34), Vector3(18, 2.2, 16), 0.16, Color(0.45, 0.66, 0.55))
	w.mist(Vector3(-8, 0.3, 70), Vector3(18, 2.2, 16), 0.16, Color(0.45, 0.66, 0.55))
	w.mist(Vector3(9, 0.3, 75), Vector3(18, 2.2, 16), 0.16, Color(0.45, 0.66, 0.55))
	w.mist(Vector3(0, 0.3, 111), Vector3(18, 2.2, 16), 0.16, Color(0.45, 0.66, 0.55))
	w.mist(Vector3(0, 0.3, 179), Vector3(40, 2.0, 40), 0.08, Color(0.45, 0.66, 0.55))
	w.mist(Vector3(-35, 0.3, 114), Vector3(20, 2.0, 20), 0.14, Color(0.45, 0.66, 0.55))
	w.mist(Vector3(42, 0.3, 52), Vector3(20, 2.0, 20), 0.14, Color(0.45, 0.66, 0.55))
	w.mist(Vector3(44, 0.3, 92), Vector3(20, 2.0, 20), 0.14, Color(0.45, 0.66, 0.55))


static func _tropfen(w: World, x: float, z: float, y: float):
	var p = Fx.particles(Color(0.62, 0.88, 0.84, 0.7), 6, 0.03, 1.4, true)
	p.position = Vector3(x, y, z)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.35, 0.05, 0.35)
	p.direction = Vector3.DOWN
	p.spread = 2.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	p.gravity = Vector3(0, -9.8, 0)
	p.preprocess = 1.0
	w.deco.add_child(p)


# Fels, der aus Wänden und Decken bricht, Tropfstein, Felsspitzen am Boden
static func _natur(w: World):
	var r: RandomNumberGenerator = _r
	for raum in _raeume:
		var x0: float = raum[0]
		var z0: float = raum[1]
		var x1: float = raum[2]
		var z1: float = raum[3]
		var h: float = raum[4]
		var schmal: bool = minf(x1 - x0, z1 - z0) <= 5.4
		# Enge Kammern und Felsgänge: keine Felsblöcke auf dem Boden, sonst versperren
		# sie den Durchgang (z. B. der Gang vom Eingang zum Beinhaus).
		var gang: bool = minf(x1 - x0, z1 - z0) <= 8.1
		var flaeche: float = (x1 - x0) * (z1 - z0)
		var mitte: Vector2 = Vector2((x0 + x1) / 2.0, (z0 + z1) / 2.0)
		var seiten: Array = [[Vector2(x0, z0), Vector2(x1, z0)], [Vector2(x0, z1), Vector2(x1, z1)], [Vector2(x0, z0), Vector2(x0, z1)], [Vector2(x1, z0), Vector2(x1, z1)]]
		# 1. Gewölbe: Fels am Deckenrand
		for s in seiten:
			var a: Vector2 = s[0]
			var b: Vector2 = s[1]
			var n: int = maxi(1, roundi(a.distance_to(b) / (2.6 if schmal else 3.2)))
			for i in n:
				if r.randf() > 0.78:
					continue
				var p: Vector2 = a.lerp(b, (i + r.randf_range(0.2, 0.8)) / n)
				var nach: Vector2 = (mitte - p).normalized()
				var q: Vector2 = p + nach * r.randf_range(0.7, 1.4)
				_deckenfels(w, q.x, q.y, h, r.randf_range(1.3, 2.6), r.randf_range(0.7, 1.3), r.randf_range(1.3, 2.6))
		# 2. Deckenklumpen in der Mitte
		for i in int(flaeche / 110.0):
			var x: float = r.randf_range(x0 + 1.8, x1 - 1.8)
			var z: float = r.randf_range(z0 + 1.8, z1 - 1.8)
			_deckenfels(w, x, z, h, r.randf_range(1.8, 3.0), r.randf_range(0.5, 1.0), r.randf_range(1.8, 3.0))
		# 3. Tropfsteine
		var zahl: int = int(flaeche / 70.0) + (0 if schmal else 1)
		for i in zahl:
			var x: float = r.randf_range(x0 + 0.8, x1 - 0.8)
			var z: float = r.randf_range(z0 + 0.8, z1 - 0.8)
			if _in_tuer(x, z, 1.2):
				continue
			var sy: float = r.randf_range(0.7, 0.95) if schmal else r.randf_range(1.0, 2.3)
			if h - 1.297 * sy < 3.6:
				sy = maxf(0.5, (h - 3.6) / 1.297)
			_zapfen(w, x, z, h, r.randf_range(0.26, 0.48), sy)
		# 4. Fels in halber Wandhöhe und am Wandfuß
		for s in seiten:
			var a: Vector2 = s[0]
			var b: Vector2 = s[1]
			var n: int = maxi(1, roundi(a.distance_to(b) / (4.4 if not schmal else 5.5)))
			for i in n:
				var p: Vector2 = a.lerp(b, (i + r.randf_range(0.25, 0.75)) / n)
				var nach: Vector2 = (mitte - p).normalized()
				if r.randf() < 0.62 and not _in_tuer(p.x, p.y, 1.4) and _tabu_frei(p.x, p.y, 1.2):
					var q2: Vector2 = p + nach * r.randf_range(0.35, 0.75)
					_wandfels(w, q2.x, q2.y, r.randf_range(h * 0.58, h * 0.84), r.randf_range(1.3, 2.5), r.randf_range(0.9, 1.6), r.randf_range(0.55, 1.0))
				if not gang and r.randf() < 0.55:
					var q3: Vector2 = p + nach * r.randf_range(1.05, 1.5)
					if _platz_frei(q3.x, q3.y, 1.0):
						_bodenfels(w, q3.x, q3.y, r.randf_range(0.75, 1.25), r.randf_range(0.65, 1.1), r.randf_range(0.75, 1.25))
		# 5. Freie Felsspitzen im Saal
		if not gang:
			for i in int(flaeche / 170.0):
				for versuch in 10:
					var x: float = r.randf_range(x0 + 1.6, x1 - 1.6)
					var z: float = r.randf_range(z0 + 1.6, z1 - 1.6)
					if not _platz_frei(x, z, 1.5):
						continue
					_bodenfels(w, x, z, r.randf_range(0.45, 0.72), r.randf_range(0.9, 1.9), r.randf_range(0.45, 0.72))
					break

