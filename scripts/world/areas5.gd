class_name Areas5
# Die Schattenkluft: ein verwinkelter Canyon aus grauem Aschestein mit kalten Felszacken,
# schwarzen Obsidianadern, einer Kettenkammer, der Schattenfeste mit Zinne, einer kleinen
# Gruft unter dem Fels und dem Hort des Schattendrachen.

const COLD = Color(0.55, 0.7, 1.0)
const PALE = "ash_rock"
const DARK = "obsidian"


static func _spire(w: World, x: float, z: float, h: float, wid: float, mat: String = "ash_rock", base: float = 0.0):
	# Gezackte Felsspitze, leicht geneigt
	return w.box(Vector3(x, base + h * 0.5 - 1.5, z), Vector3(wid, h + 3.0, wid * w.rf(0.7, 1.15)), mat, Vector3(w.rf(-0.1, 0.1), w.rf(0, TAU), w.rf(-0.1, 0.1)), false)


static func _rock(w: World, x: float, z: float, y: float, s: float, mat: String = "ash_rock", collide: = true):
	w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(x, y, z), w.rf(0, TAU), Vector3(s, s * w.rf(1.0, 1.9), s), collide, {"stone": mat})


static func _crystal(w: World, pos: Vector3, s: float = 1.0):
	# Kalter, blauschimmernder Splitter als Wegweiser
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


static func _wall(w: World, along_x: bool, fixed: float, from: float, to: float, gaps: Array, y: float, h: float, mat: String, thick: float = 1.2, door_h: float = 0.0, crenel: bool = false):
	# Wand mit Lücken; door_h > 0: über kurzen Lücken (Türen) sitzt ein Sturz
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


static func _slab(w: World, x0: float, z0: float, x1: float, z1: float, y: float, mat: String = "ash_rock", depth: float = 40.0, floor_mat: String = "ash_floor", thick: float = 2.0):
	# Begehbare Plattform: Bodenplatte + massiver Felsblock darunter
	w.floor_(x0, z0, x1, z1, y, floor_mat, thick)
	w.cliff(x0, z0, x1, z1, y, depth, mat)


static func _flight_z(w: World, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, mat: String = "ash_rock"):
	# Treppe entlang z zwischen zwei Ebenen
	var xm = (x0 + x1) / 2.0
	w.stairs(Vector3(xm, y0, z0), Vector3(xm, y1, z1), x1 - x0, "stone_dark")
	for x in [x0 - 0.25, x1 + 0.25]:
		w.rail(Vector3(x, y0, z0), Vector3(x, y1, z1))
		w.box(Vector3(x, (y0 + y1) / 2.0 - 21.0, (z0 + z1) / 2.0), Vector3(1.2, 42, z1 - z0), mat, Vector3.ZERO, false)
	w.box(Vector3(xm, min(y0, y1) - 21.0, (z0 + z1) / 2.0), Vector3(x1 - x0, 40, z1 - z0), mat, Vector3.ZERO, false)


static func _disc(w: World, c: Vector3, r: float, y: float, mat: String):
	# Flache Zierscheibe (nur Optik)
	var mi = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.04
	cm.radial_segments = 56
	mi.mesh = cm
	mi.material_override = Lib.world(mat)
	w.deco.add_child(mi)
	mi.position = c + Vector3(0, y, 0)


static func _ring(w: World, c: Vector3, r: float, door: float, h: float, n: int = 48):
	# Geschlossener, heller Felsring um die Arena, nur im Süden (Tor) offen
	var half = asin((door / 2.0) / r) + 0.015
	for i in n:
		var a0 = PI + half + (TAU - 2.0 * half) * i / n
		var a1 = PI + half + (TAU - 2.0 * half) * (i + 1) / n
		var am = (a0 + a1) / 2.0
		var chord = 2.0 * r * sin((a1 - a0) / 2.0)
		var d = Vector3(sin(am), 0, cos(am))
		var hh = h + w.rf(-1.0, 2.4)
		var thick = 3.4
		w.box(c + d * (r + thick * 0.5 - 0.6) + Vector3(0, hh / 2.0 - 0.5, 0), Vector3(chord + 0.7, hh, thick), PALE, Vector3(0, am, w.rf(-0.02, 0.02)))
		# Sockelband am Fuß
		w.deco_box(c + d * (r - 0.1) + Vector3(0, 0.65, 0), Vector3(chord + 0.6, 1.3, 0.9), "ash_dark", Vector3(0, am, 0))
		# Strebepfeiler
		if i % 4 == 0:
			var j = c + Vector3(sin(a0), 0, cos(a0)) * (r + 0.2)
			w.box(j + Vector3(0, (hh + 2.6) / 2.0, 0), Vector3(2.4, hh + 2.6, thick + 0.8), PALE, Vector3(0, a0, 0))
		# Felszacken als Silhouette, weit außen hinter dem Ring
		if i % 6 == 2:
			_spire(w, c.x + d.x * (r + 7.0), c.z + d.z * (r + 7.0), h + w.rf(8, 16), w.rf(4.0, 6.0), PALE)


# ---------------------------------------------------------------- Die Schattenkluft

static func kluft(w: World):
	w.environment({"top": Color(0.12, 0.15, 0.23), "hor": Color(0.56, 0.6, 0.68), "amb": Color(0.52, 0.57, 0.7), "amb_e": 1.1,
		"sun": Color(0.72, 0.8, 0.96), "sun_e": 1.2, "sun_rot": Vector3(-0.62, 2.3, 0), "fog": Color(0.4, 0.44, 0.52), "fog_d": 0.0075, "vol_d": 0.012, "sat": 0.62, "exposure": 1.05})
	w.kill_y = -20
	w.step_sound = "footstep_snow"
	_vista(w)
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
	w.make_weather("asche")


# Liegt ein Punkt in oder dicht an einem der bebauten Bereiche? Hält die Ferne-Kulisse fern.
static func _near_built(x: float, z: float) -> bool:
	for r in [Rect2(-44, -14, 60, 34), Rect2(14, -8, 58, 34), Rect2(1, 18, 16, 18), Rect2(-34, 32, 72, 30),
			Rect2(-70, 48, 96, 52), Rect2(-40, 96, 56, 56)]:
		if r.grow(5.0).has_point(Vector2(x, z)):
			return true
	return Vector2(x, z - 190.0).length() < 52.0


# Ferne Kulisse: dunkler Boden tief unten, Ringe schwarzer Felsen um die Karte und ein
# gestaffelter Kraterrand aus grobem Fels rund um den Drachenkessel. Die Bergringe
# schliessen den Kessel nach Norden, Osten und Westen ab und lassen den Horizont im
# Dunst aufgehen; nach Sueden bleibt die Torstrasse offen. Nichts ragt in bebaute Bereiche.
static func _vista(w: World):
	var mi = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(5200, 5200)
	mi.mesh = pm
	mi.material_override = Lib.world("ash_dark")
	w.deco.add_child(mi)
	mi.position = Vector3(0, -12.0, 62.0)
	for i in 30:
		var a = i * TAU / 30.0 + 0.11
		for rr in [w.rf(112, 132), w.rf(150, 175)]:
			var p = Vector3(sin(a) * rr, 0, 62.0 + cos(a) * rr)
			if _near_built(p.x, p.z):
				continue
			w.prop("rock%d" % (i % 4), Vector3(p.x, -10.0, p.z), w.rf(0, TAU), Vector3(w.rf(10, 18), w.rf(26, 56), w.rf(10, 18)), false, {"stone": DARK})
	for i in 20:
		var a = i * TAU / 20.0 + 0.15
		var r = w.rf(66, 86)
		var p = Vector3(sin(a) * r, 0, 62.0 + cos(a) * r)
		if _near_built(p.x, p.z):
			continue
		_spire(w, p.x, p.z, w.rf(20, 36), w.rf(6, 11), DARK if i % 3 else PALE, -12.0)
	# Kraterrand um die Arena (Mitte 0,190): drei gestaffelte Ringe aus Felsschollen,
	# dazu schmale, geneigte Zacken fuer eine gebrochene Silhouette.
	# [Anzahl, r_min, r_max, h_min, h_max, w_min, w_max]
	var rings = [[24, 50.0, 64.0, 46.0, 74.0, 15.0, 23.0], [28, 82.0, 106.0, 64.0, 98.0, 20.0, 30.0], [24, 130.0, 168.0, 92.0, 132.0, 26.0, 40.0]]
	for ri in rings.size():
		var q = rings[ri]
		for i in int(q[0]):
			var a = i * TAU / float(q[0]) + 0.09 + ri * 0.23
			var rr = w.rf(q[1], q[2])
			var p = Vector3(sin(a) * rr, 0, 190.0 + cos(a) * rr)
			if _near_built(p.x, p.z) or (p.z < 176.0 and absf(p.x) < 26.0):
				continue
			var mat = DARK if (i + ri) % 3 == 0 else PALE
			w.prop("rock%d" % (w.seed_rng.randi() % 4), Vector3(p.x, w.rf(-12.0, -8.0), p.z), w.rf(0, TAU),
				Vector3(w.rf(q[5], q[6]), w.rf(q[3], q[4]), w.rf(q[5], q[6])), false, {"stone": mat})
		for i in int(q[0] / 4):
			var a = i * TAU / (float(q[0]) / 4.0) + 0.37 + ri * 0.41
			var rr = w.rf(q[1] + 1.0, q[2] + 6.0)
			var p = Vector3(sin(a) * rr, 0, 190.0 + cos(a) * rr)
			if _near_built(p.x, p.z) or (p.z < 176.0 and absf(p.x) < 26.0):
				continue
			_spire(w, p.x, p.z, w.rf(q[3] * 0.8, q[4] * 0.9), w.rf(q[5] * 0.4, q[5] * 0.6), DARK if (i + ri) % 2 == 0 else PALE, -16.0)


# ---- A: Tor-Hof (y = 0). Start, Pforte zum Aschenhort, Glutmal. Drei Ausgänge:
#      Osten (Ostklamm), Süden (Start), Westen (Aschenhain, optionaler Seitenweg).
static func _torhof(w: World):
	_slab(w, -16, -12, 16, 16, 0.0, PALE, 30.0)
	_wall(w, true, -12, -16, 16, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, false, -16, -12, 16, [[-4.0, 4.0]], 0.0, 12.0, PALE, 1.8)
	_wall(w, true, 16, -16, 16, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, false, 16, -12, 16, [[5.0, 12.0]], 0.0, 12.0, PALE, 1.8, 7.5)
	w.spawn("k_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("k_tor", Vector3(7.2, 0, 1.2), "Tor der Schattenkluft")
	for s in [-1.0, 1.0]:
		w.hw("lantern_standing", Vector3(s * 4.6, 0, -8.4), 0.0, 1.3, 0.3)
		w.glow(Vector3(s * 4.6, 1.7, -8.4), COLD, 1.4, 8.0)
		w.brazier(Vector3(s * 12.0, 0, -10.0), COLD)
		w.brazier(Vector3(s * 13.6, 0, 13.6), COLD)
	w.tablet(Vector3(3.4, 0, 6.2), PI, "Wegweiser am Tor", ["Vor dir gabelt sich die Klamm: Im Osten beginnt der Aufstieg zur Schattenfeste, im Westen lockt der stille Aschenhain.", "Zwei Gitter versperren den Weg zum Drachenhort. Ihre Winden stehen in der Kettenkammer und hoch auf der Zinne der Feste."])
	_crystal(w, Vector3(7.6, 0, 11.6), 1.2)
	_crystal(w, Vector3(-13.4, 0, 1.6), 0.9)
	_crystal(w, Vector3(14.2, 0, 8.6), 1.0)
	_rock(w, -8.2, 10.4, 0.0, 1.0)
	_rock(w, -6.6, 13.2, 0.0, 1.4)
	_rock(w, 8.6, 13.6, 0.0, 1.2, DARK)
	_rock(w, 12.4, -7.4, 0.0, 0.9)
	_rock(w, -13.4, 8.8, 0.0, 1.2, DARK)
	w.nature("DeadTree_2", Vector3(-11.4, 0, -3.2), 0.9, -100.0, 0.4)
	w.litter(-14, -10, 14, 14, 0.0, 34, "stone")
	w.litter(-14, -10, 14, 14, 0.0, 12, "bone")
	w.mist(Vector3(0, 0.5, 2), Vector3(28, 2.2, 22), 0.05, Color(0.62, 0.66, 0.74))


# ---- Aschenhain (y = 0, optional): stiller Seitenhof westlich des Tors mit drei
#      Feuerschalen und einem versiegelten Schrein. Reihenfolge: Wind, Asche, Stein.
static func _aschenhain(w: World):
	_slab(w, -42, -10, -16, 18, 0.0, PALE, 30.0)
	_wall(w, true, -10, -42, -16, [], 0.0, 10.0, PALE, 1.8)
	_wall(w, false, -42, -10, 18, [], 0.0, 10.0, PALE, 1.8)
	_wall(w, true, 18, -42, -16, [], 0.0, 10.0, PALE, 1.8)
	# Schreinmauer quer durch den Hain
	_wall(w, false, -36, -10, 18, [[1.0, 7.0]], 0.0, 5.2, PALE, 1.2, 4.8)
	w.barrier("kl_hain", Vector3(-36.0, 0.0, 4.0), PI / 2.0, 5.8, 4.6, "stein", [])
	w.locked_hint("kl_hain", Vector3(-34.6, 0.0, 4.0), "Schalenstein untersuchen", "Drei leere Feuerschalen umstehen den Hain. Ihre Ordnung nennt die verwitterte Tafel am Eingang.")
	w.flame_puzzle("kl_hain", [Vector3(-22.0, 0.0, 12.5), Vector3(-30.0, 0.0, -5.5), Vector3(-20.0, 0.0, -6.5)], [1, 0, 2],
		["Schale der Asche", "Schale der Winde", "Schale des Steins"],
		"Die drei Flammen stehen still. Der Schrein im Westen öffnet sich.", [])
	w.tablet(Vector3(-18.8, 0.0, 8.0), PI / 2.0, "Tafel im Aschenhain", ["Hier ruht, was der Sturm übrig ließ.", "Der Wind hebt die Asche, die Asche deckt den Stein. Entzünde die Schalen in dieser Ordnung, so gibt der Schrein seinen Frieden her."])
	# Schrein hinter der Mauer
	w.chest("k_hain", Vector3(-40.2, 0.0, 4.0), PI / 2.0, "glut", 3, "Glutsteine x3")
	w.item("k_hainrunes", Vector3(-38.0, 0.0, 5.8), "runes", 2500, "Verlorene Seele (2500 Runen)")
	w.brazier(Vector3(-41.2, 0, 2.0), COLD)
	w.brazier(Vector3(-41.2, 0, 6.0), COLD)
	w.glow(Vector3(-39.0, 2.4, 4.0), COLD, 1.4, 9.0)
	_crystal(w, Vector3(-37.4, 0, 1.8), 0.9)
	# Hain
	w.brazier(Vector3(-18.0, 0, 16.2), COLD)
	w.brazier(Vector3(-40.2, 0, -8.4), COLD)
	for p in [Vector3(-25.0, 0, 7.0), Vector3(-33.4, 0, 12.4), Vector3(-27.0, 0, -8.2), Vector3(-18.6, 0, -8.0)]:
		w.nature("DeadTree_%d" % [1 + (absi(int(p.x)) % 3)], p, w.rf(0.9, 1.25), -100.0, 0.4)
	_crystal(w, Vector3(-24.0, 0, 15.8), 1.0)
	_crystal(w, Vector3(-38.8, 0, 15.8), 1.1)
	_crystal(w, Vector3(-34.0, 0, 2.2), 0.9)
	_rock(w, -24.0, -1.0, 0.0, 1.0)
	_rock(w, -31.0, 15.4, 0.0, 1.3, DARK)
	_rock(w, -39.4, 11.4, 0.0, 1.1)
	_rock(w, -19.4, 14.4, 0.0, 0.9)
	w.hw("ribcage", Vector3(-30.8, 0, 3.6), 0.6, 5.2, 1.7)
	w.prop("skull_pile", Vector3(-33.6, 0, -8.2), 0.5, Vector3.ONE * 0.8)
	w.litter(-41, -9, -17, 17, 0.0, 26, "stone")
	w.litter(-41, -9, -17, 17, 0.0, 14, "bone")
	w.enemy("hollow", Vector3(-26.0, 0.1, 2.4), PI)
	w.enemy("hollow", Vector3(-33.0, 0.1, 10.0), PI)
	w.enemy("dog", Vector3(-21.0, 0.1, -2.6), PI)
	w.mist(Vector3(-29, 0.5, 4), Vector3(24, 2.2, 24), 0.055, Color(0.62, 0.66, 0.74))


# ---- B: Ost-Klamm (y = 0): weiter Felshof mit Gabelung – geradeaus die Treppe zur
#      Galerie, nach Osten der Scherbenhof (optional).
static func _ostklamm(w: World):
	_slab(w, 16, 0, 42, 24, 0.0, PALE, 30.0)
	_wall(w, true, 0, 16, 42, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, true, 24, 16, 42, [[27.0, 33.0]], 0.0, 12.0, PALE, 1.8)
	_wall(w, false, 16, 16, 24, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, false, 42, 0, 24, [[5.0, 13.0]], 0.0, 12.0, PALE, 1.8)
	w.prop("pillar_tall", Vector3(31.0, 0, 11.0), 0.4, Vector3.ONE * 0.85, true)
	w.prop("rubble_pile", Vector3(33.4, 0, 13.4), 0.8, Vector3.ONE * 0.9)
	w.tablet(Vector3(19.6, 0, 14.2), -PI / 2.0, "Tafel in der Ostklamm", ["Geradeaus führen Stufen hinauf zur Galerie und weiter zur Schattenfeste.", "Rechts, hinter dem Felsentor, liegt der Scherbenhof. Wer die stummen Wächter dort richtig ausrichtet, findet mehr als Scherben."])
	for p in [Vector3(18.4, 0, 1.4), Vector3(40.4, 0, 1.4), Vector3(18.4, 0, 22.4), Vector3(40.4, 0, 22.4)]:
		w.brazier(p, COLD)
	_crystal(w, Vector3(21.0, 0, 17.6), 1.0)
	_crystal(w, Vector3(37.0, 0, 10.0), 1.1)
	_crystal(w, Vector3(31.6, 0, 21.4), 0.9)
	_crystal(w, Vector3(24.0, 0, 4.6), 1.0)
	_rock(w, 22.0, 7.6, 0.0, 1.2)
	_rock(w, 37.8, 5.2, 0.0, 1.5, DARK)
	_rock(w, 24.4, 20.0, 0.0, 1.0)
	_rock(w, 38.6, 19.2, 0.0, 1.1)
	_rock(w, 34.6, 2.2, 0.0, 0.9)
	w.nature("DeadTree_1", Vector3(39.6, 0, 21.4), 1.0, -100.0, 0.4)
	w.prop("skull_pile", Vector3(39.2, 0, 6.6), 0.7, Vector3.ONE * 0.8)
	w.litter(17, 1, 41, 23, 0.0, 30, "stone")
	w.litter(17, 1, 41, 23, 0.0, 12, "bone")
	w.enemy("hollow", Vector3(22.6, 0.1, 15.8), PI)
	w.enemy("hollow", Vector3(37.2, 0.1, 14.6), PI)
	w.enemy("dog", Vector3(26.6, 0.1, 4.4), PI)
	w.enemy("dog", Vector3(35.4, 0.1, 21.0), PI)
	w.mist(Vector3(29, 0.5, 10), Vector3(24, 2.2, 18), 0.05, Color(0.62, 0.66, 0.74))
	# Treppe B -> C
	_flight_z(w, 27, 33, 24, 34, 0.0, 4.0)


# ---- Scherbenhof (y = 0, optional): Seitenhof östlich der Ostklamm. Zwei drehbare
#      Wächterstatuen öffnen den Schrein (Nord/Süd), Beute dahinter.
static func _scherbenhof(w: World):
	_slab(w, 42, -6, 66, 18, 0.0, PALE, 30.0)
	_wall(w, true, -6, 42, 66, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, true, 18, 42, 66, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, false, 66, -6, 18, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, false, 60, -6, 18, [[2.0, 10.0]], 0.0, 6.2, PALE, 1.2, 5.6)
	w.barrier("kl_scherben", Vector3(60.0, 0.0, 6.0), PI / 2.0, 7.8, 5.4, "stein", [])
	w.locked_hint("kl_scherben", Vector3(58.6, 0.0, 6.0), "Wächtertor untersuchen", "Zwei steinerne Wächter stehen im Hof. Ihre Häupter müssen nach Norden und Süden weisen.")
	w.tablet(Vector3(45.0, 0.0, 6.0), PI / 2.0, "Tafel im Scherbenhof", ["Die Wächter der Feste halten alle vier Winde in ihren Händen.", "Doch nur zwei Richtungen sind ihnen erlaubt: der erste blickt nach Norden, der zweite nach Süden. Stelle sie so, und das Tor gibt den Schrein frei."])
	w.turn_puzzle("kl_scherben", [Vector3(50.0, 0.0, 2.5), Vector3(50.0, 0.0, 11.5)], [1, 3], [0, 2],
		"Die steinernen Wächter drehen sich quietschend. Das Tor zum Schrein versinkt.", [], ["Erster Wächter", "Zweiter Wächter"])
	# Schrein
	w.chest("k_scherben", Vector3(63.6, 0.0, 6.0), -PI / 2.0, "ring", "blutring", "Ring der Gier (Talisman)")
	w.item("k_scherbglut", Vector3(62.0, 0.0, 8.4), "glut", 2, "Glutsteine x2")
	w.brazier(Vector3(61.4, 0, 2.8), COLD)
	w.brazier(Vector3(61.4, 0, 9.2), COLD)
	w.glow(Vector3(63.0, 2.6, 6.0), COLD, 1.5, 9.0)
	# Hof
	w.brazier(Vector3(44.0, 0, 16.4), COLD)
	w.brazier(Vector3(64.4, 0, -4.4), COLD)
	w.brazier(Vector3(44.0, 0, -4.4), COLD)
	_crystal(w, Vector3(47.0, 0, 15.6), 1.0)
	_crystal(w, Vector3(56.0, 0, -3.6), 1.0)
	_crystal(w, Vector3(54.0, 0, 9.2), 1.1)
	_rock(w, 45.6, 10.4, 0.0, 1.2)
	_rock(w, 55.0, 16.0, 0.0, 1.3, DARK)
	_rock(w, 64.0, 15.6, 0.0, 1.1)
	_rock(w, 47.4, -2.4, 0.0, 0.9)
	w.nature("DeadTree_3", Vector3(64.2, 0, -2.6), 1.1, -100.0, 0.4)
	w.nature("DeadTree_2", Vector3(44.6, 0, 12.6), 0.9, -100.0, 0.4)
	w.prop("pillar_tall", Vector3(54.4, 0, 13.2), 0.7, Vector3.ONE * 0.7, true)
	w.hw("ribcage", Vector3(54.8, 0, -3.6), 0.5, 5.0, 1.6)
	w.hw("skull", Vector3(52.8, 0, 15.6), 0.6, 0.9)
	w.litter(43, -5, 65, 17, 0.0, 26, "stone")
	w.litter(43, -5, 65, 17, 0.0, 12, "bone")
	w.enemy("ghoul", Vector3(46.4, 0.1, 1.6), PI)
	w.enemy("wraith", Vector3(56.0, 0.1, 14.6), PI)
	w.enemy("hollow", Vector3(55.6, 0.1, -2.6), PI)
	w.item("k_scherbknives", Vector3(44.4, 0.0, 16.6), "knives", 6, "Wurfmesser x6")
	w.mist(Vector3(54, 0.5, 6), Vector3(22, 2.2, 22), 0.055, Color(0.62, 0.66, 0.74))


# ---- C: Galerie (y = 4): breite hohe Terrasse über der Klamm, Gitter kl_tor,
#      Abzweig zur Nordkanzel, hinten Aufstieg zur Feste.
static func _galerie(w: World):
	_slab(w, -32, 34, 36, 46, 4.0, PALE, 40.0)
	_wall(w, true, 34, -32, 36, [[5.4, 11.6], [27.0, 33.0]], 4.0, 3.2, PALE, 1.2)
	_wall(w, true, 46, -32, 36, [[-27.0, -21.0], [12.0, 22.0]], 4.0, 3.2, PALE, 1.2)
	_wall(w, false, -32, 34, 46, [], 4.0, 3.2, PALE, 1.2)
	_wall(w, false, 36, 34, 46, [], 4.0, 3.2, PALE, 1.2)
	# Gitter über die ganze Galerie
	var b1 = ["k_halle", "k_drache"]
	w.barrier("kl_tor", Vector3(2.0, 4.0, 40.0), PI / 2.0, 11.4, 5.5, "gitter", b1)
	w.locked_hint("kl_tor", Vector3(3.8, 4.0, 38.6), "Gitter untersuchen", "Ein schweres Eisengitter sperrt die Galerie. Die Kette führt hinab in die Kettenkammer.", b1)
	w.tablet(Vector3(16.0, 4.0, 45.3), PI, "Verwitterte Tafel", ["Das Gitter der Galerie gehorcht der Winde in der Kettenkammer südlich des Weges.", "Dahinter steigt der Pfad zur Schattenfeste empor."])
	w.hint(Vector3(18, 4, 40), 6.0, "Ein Gitter sperrt die Galerie. Die Winde steht in der Kammer im Süden.")
	# Ostteil (vor dem Gitter)
	w.brazier(Vector3(34.2, 4, 35.4), COLD)
	w.brazier(Vector3(34.2, 4, 44.4), COLD)
	_crystal(w, Vector3(20.0, 4, 44.6), 1.0)
	_crystal(w, Vector3(33.8, 4, 39.6), 1.1)
	hw_light(w, Vector3(5.6, 4, 35.2))
	_rock(w, 6.6, 44.8, 4.0, 0.9)
	_rock(w, 31.6, 35.6, 4.0, 1.0, DARK)
	w.litter(4, 35, 35, 45, 4.0, 20, "stone")
	w.litter(4, 35, 35, 45, 4.0, 8, "bone")
	w.enemy("hollow", Vector3(22.0, 4.1, 42.0), PI)
	w.enemy("wraith", Vector3(12.0, 4.1, 37.2), PI)
	w.mist(Vector3(19, 4.5, 40), Vector3(30, 2.6, 11), 0.05, Color(0.62, 0.66, 0.74))
	# Westteil (hinter dem Gitter)
	w.brazier(Vector3(-30.4, 4, 35.4), COLD)
	w.brazier(Vector3(-30.4, 4, 44.4), COLD)
	_crystal(w, Vector3(-14.0, 4, 35.6), 1.0)
	_crystal(w, Vector3(-9.0, 4, 44.6), 1.1)
	_crystal(w, Vector3(-29.6, 4, 39.4), 0.9)
	hw_light(w, Vector3(-22.6, 4, 44.6))
	hw_light(w, Vector3(-6.4, 4, 44.6))
	_rock(w, -31.0, 37.4, 4.0, 1.0)
	_rock(w, -4.4, 35.4, 4.0, 0.8)
	w.litter(-31, 35, 1, 45, 4.0, 20, "stone")
	w.litter(-31, 35, 1, 45, 4.0, 8, "bone")
	w.enemy("wraith", Vector3(-8, 4.1, 40.4), PI)
	w.enemy("ghoul", Vector3(-26, 4.1, 40.4), PI)
	w.enemy("hollow", Vector3(-17, 4.1, 38.4), PI)
	w.item("k_galrunes", Vector3(-30.2, 4.0, 41.4), "runes", 1500, "Verlorene Seele (1500 Runen)")
	w.mist(Vector3(-15, 4.5, 40), Vector3(34, 2.6, 11), 0.05, Color(0.62, 0.66, 0.74))
	# Treppe C -> Feste
	_flight_z(w, -27, -21, 46, 52, 4.0, 8.0)


# ---- Nordkanzel (y = 4, optional): Aussichtsterrasse nördlich der Galerie mit
#      Blick auf den Drachenkessel, Truhe und Hinweis auf die Zinne.
static func _nordkanzel(w: World):
	_slab(w, 8, 46, 34, 60, 4.0, PALE, 40.0)
	_wall(w, false, 8, 46, 60, [], 4.0, 1.4, PALE, 0.9, 0.0, true)
	_wall(w, false, 34, 46, 60, [], 4.0, 1.4, PALE, 0.9, 0.0, true)
	_wall(w, true, 60, 8, 34, [], 4.0, 1.4, PALE, 0.9, 0.0, true)
	w.tablet(Vector3(14.0, 4.0, 58.4), PI, "Kanzelblick", ["Von der Kanzel siehst du hinüber zum Kessel der Schattenkluft, wo der Drache schläft.", "Wer seinen Hort betreten will, muss die Winde hoch oben auf der Zinne der Schattenfeste drehen."])
	w.brazier(Vector3(10.6, 4, 48.4), COLD)
	w.brazier(Vector3(31.4, 4, 48.4), COLD)
	_crystal(w, Vector3(28.0, 4, 57.4), 1.1)
	_crystal(w, Vector3(11.0, 4, 57.2), 1.0)
	_rock(w, 31.6, 54.6, 4.0, 1.1, DARK)
	_rock(w, 10.4, 52.0, 4.0, 0.9)
	w.nature("DeadTree_1", Vector3(30.4, 4, 58.4), 1.0, -100.0, 0.4)
	w.statue_pair("statue_knight", Vector3(20.0, 4, 56.4), 4.0)
	w.chest("k_kanzel", Vector3(16.0, 4.0, 49.4), PI, "runes", 2200, "Verlorene Seele (2200 Runen)")
	w.item("k_kanzelglut", Vector3(23.6, 4.0, 58.2), "glut", 2, "Glutsteine x2")
	w.enemy("wraith", Vector3(25.0, 4.1, 52.0), PI)
	w.enemy("hollow", Vector3(13.0, 4.1, 53.0), PI)
	w.litter(9, 47, 33, 59, 4.0, 14, "stone")
	w.mist(Vector3(21, 4.5, 53), Vector3(24, 2.4, 12), 0.05, Color(0.62, 0.66, 0.74))


static func hw_light(w: World, pos: Vector3):
	w.hw("lantern_standing", pos, 0.0, 1.2, 0.3)
	w.glow(pos + Vector3(0, 1.5, 0), COLD, 1.2, 8.0)


# ---- Kettenkammer (y = 4): Seitenraum der Galerie mit der Winde für das Gitter
static func _kettenkammer(w: World):
	var b1 = ["k_halle", "k_drache"]
	_slab(w, 3, 20, 15, 34, 4.0, PALE, 36.0, "ash_dark")
	_wall(w, true, 20, 3, 15, [], 4.0, 10.0, PALE, 1.4)
	_wall(w, false, 3, 20, 34, [], 4.0, 10.0, PALE, 1.4)
	_wall(w, false, 15, 20, 34, [], 4.0, 10.0, PALE, 1.4)
	# Sturz über der Tür zur Galerie
	w.box(Vector3(8.5, 10.6, 34.0), Vector3(6.2, 6.8, 1.2), PALE)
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
	w.enemy("cultist", Vector3(11.8, 4.1, 27.4), PI)
	w.mist(Vector3(9, 4.8, 27), Vector3(10, 2.4, 12), 0.07, Color(0.62, 0.66, 0.74))


# ---- D: Schattenfeste (y = 8): großer Vorhof, Ostgang zur Gruft, Seitenhöfe
#      Wächterhof (Westen) und Wachstube (Osten), Zinne darüber.
static func _feste(w: World):
	_slab(w, -46, 52, 4, 64, 8.0, PALE, 46.0)
	_slab(w, -12, 64, 4, 88, 8.0, PALE, 46.0)
	_slab(w, -68, 52, -46, 76, 8.0, PALE, 46.0)
	_slab(w, 4, 68, 24, 86, 8.0, PALE, 46.0)
	# Brüstungen des Vorhofs und der Seitenhöfe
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
	_rock(w, -45.0, 62.6, 8.0, 1.2)
	_rock(w, -44.6, 56.4, 8.0, 1.0)
	_rock(w, 2.2, 58.2, 8.0, 1.0, DARK)
	_rock(w, -8.2, 55.6, 8.0, 0.9)
	_rock(w, -34.0, 54.0, 8.0, 1.1, DARK)
	w.nature("DeadTree_3", Vector3(-38.6, 8, 53.8), 1.2, -100.0, 0.4)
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
	_rock(w, 2.6, 86.4, 8.0, 1.1)
	_rock(w, -10.6, 71.4, 8.0, 0.9)
	w.mist(Vector3(-4, 8.5, 76), Vector3(16, 2.4, 22), 0.05, Color(0.62, 0.66, 0.74))

	# ---- Wächterhof (optional, x -68..-46, z 52..76): alte Wächter, Beute, Lösung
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
	_rock(w, -66.6, 67.0, 8.0, 1.3, DARK)
	_rock(w, -49.0, 53.8, 8.0, 1.0)
	_rock(w, -51.4, 74.6, 8.0, 1.2)
	w.nature("DeadTree_2", Vector3(-66.0, 8, 58.4), 1.1, -100.0, 0.4)
	w.litter(-67, 53, -47, 75, 8.0, 24, "stone")
	w.litter(-67, 53, -47, 75, 8.0, 12, "bone")
	w.enemy("knight", Vector3(-61.0, 8.1, 58.6), PI)
	w.enemy("gargoyle", Vector3(-55.0, 8.1, 68.8), PI)
	w.enemy("ghoul", Vector3(-49.6, 8.1, 69.6), PI)
	w.mist(Vector3(-57, 8.5, 64), Vector3(20, 2.4, 22), 0.055, Color(0.62, 0.66, 0.74))

	# ---- Wachstube (optional, x 4..24, z 68..86): Vorräte, Beute, Wache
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
	w.enemy("cultist", Vector3(19.0, 8.1, 83.2), PI)
	w.mist(Vector3(14, 8.6, 77), Vector3(17, 2.4, 15), 0.055, Color(0.62, 0.66, 0.74))

	# Gegner Vorhof / Ostgang
	w.enemy("knight", Vector3(-36, 8.1, 56.5), PI)
	w.enemy("hollow", Vector3(-43.0, 8.1, 61.6), PI)
	w.enemy("ghoul", Vector3(-2, 8.1, 70), PI)
	w.enemy("cultist", Vector3(1.8, 8.1, 80), PI)
	w.enemy("hollow", Vector3(-8.0, 8.1, 76.0), PI)

	# ---- Die Schattenfeste selbst (y = 8, Innenraum)
	_slab(w, -40, 64, -12, 86, 8.0, PALE, 46.0, "ash_dark")
	var S = "stone_dark"
	_wall(w, true, 64, -40, -12, [[-29.0, -25.0]], 8.0, 11.0, S, 1.4, 5.2)
	_wall(w, false, -40, 64, 86, [], 8.0, 11.0, S, 1.4)
	_wall(w, true, 86, -40, -12, [[-29.0, -23.0]], 8.0, 11.0, S, 1.4)
	_wall(w, false, -12, 64, 86, [], 8.0, 11.0, S, 1.4)
	# Innenwände mit Türen
	_wall(w, false, -32, 64, 86, [[67.4, 70.8], [79.5, 82.5]], 8.0, 10.0, S, 1.0, 4.6)
	_wall(w, true, 74, -32, -20, [[-28.0, -24.4]], 8.0, 10.0, S, 1.0, 4.6)
	_wall(w, false, -20, 64, 86, [[67.4, 70.8]], 8.0, 10.0, S, 1.0, 4.6)
	# Dach
	w._high(Vector3(-26.0, 18.4, 75.0), Vector3(29.6, 0.8, 23.6), "ash_dark")
	# Eingangshalle (x -32..-20, z 64..74)
	w.prop("pillar", Vector3(-30.0, 8, 68.6), 0.0, Vector3(0.8, 0.55, 0.8), true)
	w.prop("pillar", Vector3(-22.0, 8, 68.6), 0.0, Vector3(0.8, 0.55, 0.8), true)
	w.brazier(Vector3(-30.8, 8, 72.6), COLD)
	w.brazier(Vector3(-21.2, 8, 72.6), COLD)
	w.dungeon("table_medium_broken", Vector3(-26.0, 8, 71.0), 0.2, 0.7, 0.8)
	w.banner(Vector3(-31.35, 11.2, 70.6), PI / 2.0, "banner_patternA_red", 1.2)
	w.banner(Vector3(-20.65, 11.2, 70.6), -PI / 2.0, "banner_red", 1.2)
	w.litter(-31, 65, -21, 73, 8.0, 12, "stone")
	w.enemy("cultist", Vector3(-30.6, 8.1, 67.2), PI)
	w.enemy("wraith", Vector3(-22.0, 8.1, 71.4), PI)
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
	w.enemy("hollow", Vector3(-15.4, 8.1, 82.0), PI)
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
	_slab(w, -38, 86, -16, 97, 13.0, PALE, 46.0, "ash_dark")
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
	_rock(w, -36.8, 93.6, 13.0, 0.8)
	_rock(w, -17.2, 92.6, 13.0, 0.9, DARK)
	w.litter(-37, 87, -17, 96, 13.0, 12, "stone")
	w.enemy("knight", Vector3(-23.0, 13.1, 91.6), PI)
	w.enemy("gargoyle", Vector3(-31.0, 13.1, 93.4), PI)
	w.glow(Vector3(-27, 16.5, 92), COLD, 1.7, 18.0)
	# Abstieg zur Gruft
	_flight_z(w, -9, -3, 88, 98, 8.0, 4.0)


# ---- E: Die Gruft (y = 4): Dungeon unter dem Fels, vier Kammern und die Stille Kammer
#      im Westen (optionaler Seitenraum), Decke darüber.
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
	# Stille Kammer (x -38..-27, z 102..120)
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
	w.enemy("hollow", Vector3(-2.5, 4.1, 108.4), PI)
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
	w.enemy("wraith", Vector3(-24.0, 4.1, 103.2), PI)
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
	w.enemy("ghoul", Vector3(-10.6, 4.1, 121.4), PI)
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
	w.enemy("assassin", Vector3(-15.2, 4.1, 115.4), PI)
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


# ---- F: Hortvorplatz (y = 8): geräumiger Vorplatz mit richtiger Torwand und Gitter
#      kl_hort, dahinter der Blick in den Drachenkessel und der Abstieg in die Arena.
static func _hortvorplatz(w: World):
	_slab(w, -14, 132, 14, 148, 8.0, PALE, 46.0)
	_wall(w, true, 132, -14, 14, [[-6.0, 0.0]], 8.0, 3.4, PALE, 1.4, 3.0)
	_wall(w, false, -14, 132, 148, [], 8.0, 3.4, PALE, 1.4)
	_wall(w, false, 14, 132, 148, [], 8.0, 3.4, PALE, 1.4)
	_wall(w, true, 148, -14, 14, [[-5.0, 5.0]], 8.0, 3.4, PALE, 1.4)
	# Torwand quer über den Platz: nur die 10 m breite Pforte führt weiter
	_wall(w, true, 142, -14, -5, [], 8.0, 7.0, PALE, 1.4)
	_wall(w, true, 142, 5, 14, [], 8.0, 7.0, PALE, 1.4)
	w.box(Vector3(0, 13.9, 142.0), Vector3(10.4, 1.0, 1.4), PALE)
	var b2 = ["k_drache"]
	w.barrier("kl_hort", Vector3(0, 8.0, 142.0), 0.0, 9.8, 5.8, "gitter", b2)
	w.locked_hint("kl_hort", Vector3(0, 8.0, 140.4), "Gitter untersuchen", "Das Gitter zum Drachenhort ist verriegelt. Eine Winde auf der Zinne der Schattenfeste hebt es.", b2)
	w.tablet(Vector3(9.4, 8.0, 140.6), PI, "Tafel am Hortgitter", ["Hinter dem Gitter liegt der Hort des Schattendrachen.", "Die Winde, die es senkt, steht oben auf der Zinne der Schattenfeste."])
	w.hint(Vector3(0, 8, 136.8), 5.0, "Das Gitter zum Drachenhort ist zu. Die Winde steht oben auf der Schattenfeste.")
	# Vor dem Gitter
	w.brazier(Vector3(-12.4, 8, 133.8), COLD)
	w.brazier(Vector3(12.4, 8, 133.8), COLD)
	w.brazier(Vector3(-12.4, 8, 140.4), COLD)
	w.brazier(Vector3(12.4, 8, 140.4), COLD)
	hw_light(w, Vector3(-6.4, 8, 139.6))
	hw_light(w, Vector3(6.4, 8, 139.6))
	_crystal(w, Vector3(-10.6, 8, 137.6), 1.0)
	_crystal(w, Vector3(11.0, 8, 136.4), 0.9)
	_rock(w, -12.8, 135.4, 8.0, 1.0)
	_rock(w, 12.4, 138.6, 8.0, 1.1, DARK)
	_rock(w, 4.2, 134.2, 8.0, 0.8)
	w.litter(-13, 133, 13, 140, 8.0, 18, "stone")
	w.litter(-13, 133, 13, 140, 8.0, 7, "bone")
	w.enemy("dog", Vector3(-8.6, 8.1, 137.4), PI)
	w.enemy("hollow", Vector3(8.6, 8.1, 135.2), PI)
	w.mist(Vector3(0, 8.5, 137), Vector3(27, 2.6, 10), 0.05, Color(0.62, 0.66, 0.74))
	# Hinter dem Gitter: letzte Schwelle mit Blick auf den Hort
	w.brazier(Vector3(-11.6, 8, 146.6), COLD)
	w.brazier(Vector3(11.6, 8, 146.6), COLD)
	_crystal(w, Vector3(-9.4, 8, 144.6), 1.1)
	_crystal(w, Vector3(9.4, 8, 144.6), 1.1)
	hw_light(w, Vector3(-6.6, 8, 146.6))
	hw_light(w, Vector3(6.6, 8, 146.6))
	w.tablet(Vector3(-7.0, 8.0, 144.0), 0.0, "Letzte Schwelle", ["Vor dir liegt der Hort des Schattendrachen. Seit dem Fall der Schattenwache schläft er nicht mehr.", "Wer den Nebel durchschreitet, weckt ihn. Kehr zurück, wenn deine Flasche gefüllt und dein Mut fest ist."])
	_rock(w, -12.8, 143.8, 8.0, 1.0)
	_rock(w, 12.8, 143.8, 8.0, 1.0, DARK)
	w.litter(-13, 143, 13, 147, 8.0, 10, "stone")
	w.mist(Vector3(0, 8.5, 145), Vector3(27, 2.4, 7), 0.05, Color(0.62, 0.66, 0.74))
	# Abstieg zur Arena (zwei Absätze)
	_flight_z(w, -5, 5, 148, 156, 8.0, 4.0)
	_flight_z(w, -5, 5, 156, 166, 4.0, 0.0)


# ---- Bodenmaterial der Arena (Blender-Boden: Schollen, Asche, Schattenadern)
static func _boden_mat() -> ShaderMaterial:
	var m = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/kluft_boden.gdshader")
	m.set_shader_parameter("glow_intensity", 2.2)
	m.set_shader_parameter("glow_radius", 24.0)
	m.set_shader_parameter("glow_center", Vector3(-0.5, 0.0, 178.6))
	m.set_shader_parameter("glow_gain", 1.0)
	return m


# ---- Unsichtbare Kesselwand: Halbkreis um den flachen Felsgrund (Mitte 0,167.1, r 34)
#      geschnitten mit der Bodenplatte (Mitte 0,190, r 36.5), im Süden die Torstrasse.
static func _arena_rand(w: World):
	var C0 = Vector2(0.0, 167.1)
	var O = Vector2(0.0, 190.0)
	var pts: Array = []
	# linke Bodenplatten-Schulter (Kreis um O) bis zum Schnittpunkt
	var a0 = PI + atan2(22.0, 29.1)
	var a1 = PI + atan2(15.3, 33.12)
	for i in 6:
		var a = lerp(a0, a1, float(i) / 5.0)
		pts.append(O + Vector2(cos(a), sin(a)) * 36.5)
	# weiter auf dem Kreis um C0 ueber Norden zur anderen Seite
	var b0 = PI - atan2(7.6, 33.12)
	var b1 = atan2(7.6, 33.12)
	for i in 18:
		var a = lerp(b0, b1, float(i + 1) / 18.0)
		pts.append(C0 + Vector2(cos(a), sin(a)) * 34.0)
	# rechte Schulter zurueck zur Suedkante
	var c0 = TAU - (a1 - PI)
	var c1 = TAU - (a0 - PI)
	for i in 6:
		var a = lerp(c0, c1, float(i + 1) / 6.0)
		pts.append(O + Vector2(cos(a), sin(a)) * 36.5)
	pts.append(Vector2(8.95, 168.0))
	for i in pts.size() - 1:
		_blocker_wall(w, pts[i], pts[i + 1])
	_blocker_wall(w, Vector2(-29.1, 168.0), Vector2(-8.95, 168.0))
	# Torstrasse: schmale Wange entlang der Treppe, dann auf die Breite des Nebeltors
	for s in [-1.0, 1.0]:
		_blocker_wall(w, Vector2(s * 5.2, 148.0), Vector2(s * 5.2, 166.1))
		_blocker_wall(w, Vector2(s * 5.2, 166.1), Vector2(s * 8.95, 166.1))
		_blocker_wall(w, Vector2(s * 8.95, 166.1), Vector2(s * 8.95, 168.0))


# Ersetzt die sichtbare Querplatte des Nebeltors durch einen weichen, durchscheinenden
# Nebelvorhang (der unsichtbare Sperrkoerper und die Partikel bleiben unveraendert).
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


# ---- Arena des Schattendrachen: flacher Felskessel mitten in der Blender-Landschaft.
#      Kein Mauerkranz mehr: Felswaende, Tuerme und Nadeln rahmen den Kampfplatz,
#      der Boden traegt Schollen, Asche und die leuchtenden Schattenadern.
static func _arena(w: World):
	var c = Vector3(0, 0, 190)
	var boden = _boden_mat()
	_landschaft(w, boden)
	var fmi = w.disc_floor(c, 36.5, "ash_floor", 2.0, boden)
	if fmi != null:
		fmi.add_to_group("kluft_riss")
	_arena_rand(w)
	# Torflanken aus Obsidian und Aschestein
	for s in [-1.0, 1.0]:
		_spire(w, s * 9.6, 157.6, 21.0, 5.4, DARK)
		_spire(w, s * 12.0, 153.4, 14.0, 4.2, PALE)
		_spire(w, s * 8.4, 160.6, 10.5, 3.0, PALE)
		_rock(w, s * 8.8, 149.6, 0.0, 1.5, DARK, false)
		_rock(w, s * 12.8, 158.6, 0.0, 1.8, PALE, false)
		_rock(w, s * 13.4, 162.6, 0.0, 1.0, DARK, false)
		w.brazier(Vector3(s * 7.2, 0, 164.2), COLD)
		w.brazier(Vector3(s * 23.6, 0, 172.6), COLD)
		w.brazier(Vector3(s * 20.2, 0, 195.8), COLD)
		_crystal(w, Vector3(s * 25.8, 0, 183.0), 1.2)
		_crystal(w, Vector3(s * 13.6, 0, 199.6), 0.95)
		_crystal(w, Vector3(s * 10.4, 0, 167.4), 0.9)
	# Geborstene Platten und Knochensplitter: Zeugen frueherer Opfer am Rand des Kessels
	# (die grossen Drachenrippen stecken in der Blender-Landschaft selbst)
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


# Die Landschaft der Blender-Szene (Felswaende, Tuerme, Nadeln, Schutt, Knochen) als Kulisse
# rund um die Arena. Blender-Ursprung = (0, 0, 172.1), um 180 Grad gedreht; der Drache steht
# mit seinem Modellursprung genau dort. Der Boden liegt 0,43 m tiefer, die Bodenplatte
# der Arena schliesst die flache Mitte buendig ab.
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
