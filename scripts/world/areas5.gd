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
	_ostklamm(w)
	_galerie(w)
	_kettenkammer(w)
	_feste(w)
	_turmdecke(w)
	_gruft(w)
	_hortvorplatz(w)
	_arena(w)
	w.make_weather("asche")


# Ferne Kulisse: dunkler Boden tief unten und ein Ring schwarzer Felsen.
# Nichts davon darf in die Arena (Mitte 0,190) oder in die Karte ragen.
static func _vista(w: World):
	var mi = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(1100, 1100)
	mi.mesh = pm
	mi.material_override = Lib.world("ash_dark")
	w.deco.add_child(mi)
	mi.position = Vector3(0, -12.0, 62.0)
	for i in 30:
		var a = i * TAU / 30.0 + 0.11
		for rr in [w.rf(112, 132), w.rf(150, 175)]:
			var p = Vector3(sin(a) * rr, 0, 62.0 + cos(a) * rr)
			if Vector2(p.x, p.z - 190.0).length() < 95.0 or (p.z > 118.0 and abs(p.x) < 80.0):
				continue
			w.prop("rock%d" % (i % 4), Vector3(p.x, -10.0, p.z), w.rf(0, TAU), Vector3(w.rf(10, 18), w.rf(26, 56), w.rf(10, 18)), false, {"stone": DARK})
	for i in 20:
		var a = i * TAU / 20.0 + 0.15
		var r = w.rf(66, 86)
		var p = Vector3(sin(a) * r, 0, 62.0 + cos(a) * r)
		if p.z > 120.0 or abs(p.x) < 55.0 or Vector2(p.x, p.z - 190.0).length() < 95.0:
			continue
		_spire(w, p.x, p.z, w.rf(20, 36), w.rf(6, 11), DARK if i % 3 else PALE, -12.0)


# ---- A: Tor-Hof (y = 0). Start, Pforte zum Aschenhort, Glutmal
static func _torhof(w: World):
	_slab(w, -11, -10, 13, 14, 0.0, PALE, 30.0)
	_wall(w, true, -10, -11, 13, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, false, -11, -10, 14, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, true, 14, -11, 13, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, false, 13, -10, 14, [[5.0, 12.0]], 0.0, 12.0, PALE, 1.8, 7.5)
	w.portal(Vector3(0, 0, -7.5), 0.0, "Aschenhort", "hub", "start", [], "crypt_arch")
	w.spawn("k_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("k_tor", Vector3(7.2, 0, 1.2), "Tor der Schattenkluft")
	for s in [-1.0, 1.0]:
		w.hw("lantern_standing", Vector3(s * 4.6, 0, -6.2), 0.0, 1.3, 0.3)
		w.glow(Vector3(s * 4.6, 1.7, -6.2), COLD, 1.4, 8.0)
	w.brazier(Vector3(-8.4, 0, -4.4), COLD)
	_crystal(w, Vector3(7.6, 0, 9.6), 1.2)
	_crystal(w, Vector3(-8.0, 0, 10.0), 1.0)
	_rock(w, -7.4, 6.2, 0.0, 1.0)
	_rock(w, -6.6, 9.6, 0.0, 1.4)
	_rock(w, 8.6, 11.6, 0.0, 1.2, DARK)
	_rock(w, 10.4, -6.4, 0.0, 0.9)
	w.nature("DeadTree_2", Vector3(-8.4, 0, 1.4), 0.9, -100.0, 0.4)
	w.litter(-9, -8, 11, 12, 0.0, 26, "stone")
	w.litter(-9, -8, 11, 12, 0.0, 10, "bone")
	w.mist(Vector3(0, 0.5, 3), Vector3(22, 2.2, 18), 0.05, Color(0.62, 0.66, 0.74))


# ---- B: Ost-Klamm (y = 0): enge Schlucht nach Osten, dann Hof nach Norden zur Treppe
static func _ostklamm(w: World):
	_slab(w, 13, 4, 33, 13, 0.0, PALE, 30.0)
	_slab(w, 23, 13, 33, 24, 0.0, PALE, 30.0)
	_wall(w, true, 4, 13, 33, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, true, 13, 13, 23, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, false, 33, 4, 24, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, false, 23, 13, 24, [], 0.0, 12.0, PALE, 1.8)
	_wall(w, true, 24, 23, 33, [[24.0, 30.0]], 0.0, 12.0, PALE, 1.8)
	w.brazier(Vector3(14.6, 0, 11.6), COLD)
	w.brazier(Vector3(31.4, 0, 5.6), COLD)
	_crystal(w, Vector3(17.0, 0, 10.6), 1.0)
	_crystal(w, Vector3(20.4, 0, 6.2), 0.9)
	_crystal(w, Vector3(31.0, 0, 15.4), 1.1)
	_rock(w, 14.8, 5.4, 0.0, 1.0)
	_rock(w, 31.8, 11.8, 0.0, 1.6, DARK)
	_rock(w, 31.8, 22.4, 0.0, 1.1)
	_rock(w, 24.2, 15.2, 0.0, 0.9)
	_rock(w, 25.2, 22.4, 0.0, 1.2)
	w.nature("DeadTree_1", Vector3(31.0, 0, 20.4), 1.0, -100.0, 0.4)
	w.litter(14, 5, 32, 23, 0.0, 22, "stone")
	w.litter(14, 5, 32, 23, 0.0, 8, "bone")
	w.enemy("hollow", Vector3(18, 0.1, 8.6), PI)
	w.enemy("dog", Vector3(27, 0.1, 18.5), PI)
	w.mist(Vector3(23, 0.5, 8.5), Vector3(18, 2.2, 8), 0.05, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(28, 0.5, 19), Vector3(10, 2.2, 10), 0.05, Color(0.62, 0.66, 0.74))
	# Treppe B -> C
	_flight_z(w, 24, 30, 24, 34, 0.0, 4.0)


# ---- C: Galerie (y = 4): lange hohe Terrasse über der Klamm, Gitter kl_tor, hinten Aufstieg zur Feste
static func _galerie(w: World):
	_slab(w, -30, 34, 33, 44, 4.0, PALE, 40.0)
	_wall(w, true, 34, -30, 33, [[11.5, 16.5], [24.0, 30.0]], 4.0, 3.2, PALE, 1.2)
	_wall(w, true, 44, -30, 33, [[-25.0, -19.0]], 4.0, 3.2, PALE, 1.2)
	_wall(w, false, -30, 34, 44, [], 4.0, 3.2, PALE, 1.2)
	_wall(w, false, 33, 34, 44, [], 4.0, 3.2, PALE, 1.2)
	# Gitter über die ganze Galerie
	var b1 = ["k_halle", "k_drache"]
	w.barrier("kl_tor", Vector3(2.0, 4.0, 39.0), PI / 2.0, 9.6, 5.5, "gitter", b1)
	w.locked_hint("kl_tor", Vector3(3.8, 4.0, 39.0), "Gitter untersuchen", "Ein schweres Eisengitter sperrt die Galerie. Die Kette führt hinab in die Kettenkammer.", b1)
	w.tablet(Vector3(9.0, 4.0, 43.0), PI, "Verwitterte Tafel", ["Das Gitter der Galerie gehorcht der Winde in der Kettenkammer südlich des Weges.", "Dahinter steigt der Pfad zur Schattenfeste empor."])
	w.hint(Vector3(18, 4, 39), 6.0, "Ein Gitter sperrt die Galerie. Die Winde steht in der Kammer im Süden.")
	# Ostteil (vor dem Gitter)
	w.brazier(Vector3(28.4, 4, 35.4), COLD)
	w.brazier(Vector3(31.6, 4, 42.4), COLD)
	_crystal(w, Vector3(20.0, 4, 42.5), 1.0)
	_crystal(w, Vector3(31.0, 4, 39.0), 1.1)
	hw_light(w, Vector3(5.6, 4, 35.2))
	_rock(w, 6.6, 42.6, 4.0, 0.9)
	_rock(w, 31.6, 35.6, 4.0, 1.0, DARK)
	w.litter(4, 35, 32, 43, 4.0, 16, "stone")
	w.litter(4, 35, 32, 43, 4.0, 6, "bone")
	# Westteil (hinter dem Gitter)
	w.brazier(Vector3(-28.4, 4, 35.4), COLD)
	w.brazier(Vector3(-29.0, 4, 42.4), COLD)
	_crystal(w, Vector3(-14.0, 4, 35.6), 1.0)
	_crystal(w, Vector3(-9.0, 4, 42.5), 1.1)
	_crystal(w, Vector3(-27.6, 4, 39.2), 0.9)
	hw_light(w, Vector3(-22.6, 4, 42.7))
	hw_light(w, Vector3(-6.4, 4, 42.7))
	_rock(w, -29.0, 37.4, 4.0, 1.0)
	_rock(w, -4.4, 35.4, 4.0, 0.8)
	w.litter(-29, 35, 1, 43, 4.0, 18, "stone")
	w.litter(-29, 35, 1, 43, 4.0, 8, "bone")
	w.enemy("wraith", Vector3(-8, 4.1, 39.5), PI)
	w.enemy("ghoul", Vector3(-26, 4.1, 40.0), PI)
	w.enemy("hollow", Vector3(-17, 4.1, 38.4), PI)
	w.mist(Vector3(16, 4.5, 39), Vector3(30, 2.6, 10), 0.05, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(-14, 4.5, 39), Vector3(32, 2.6, 10), 0.05, Color(0.62, 0.66, 0.74))
	# Treppe C -> Feste
	_flight_z(w, -25, -19, 44, 54, 4.0, 8.0)


static func hw_light(w: World, pos: Vector3):
	w.hw("lantern_standing", pos, 0.0, 1.2, 0.3)
	w.glow(pos + Vector3(0, 1.5, 0), COLD, 1.2, 8.0)


# ---- Kettenkammer (y = 4): Seitenraum der Galerie mit der Winde für das Gitter
static func _kettenkammer(w: World):
	var b1 = ["k_halle", "k_drache"]
	_slab(w, 8, 20, 20, 34, 4.0, PALE, 36.0, "ash_dark")
	_wall(w, true, 20, 8, 20, [], 4.0, 10.0, PALE, 1.4)
	_wall(w, false, 8, 20, 34, [], 4.0, 10.0, PALE, 1.4)
	_wall(w, false, 20, 20, 34, [], 4.0, 10.0, PALE, 1.4)
	# Sturz über der Tür zur Galerie
	w.box(Vector3(14.0, 10.6, 34.0), Vector3(6.2, 6.8, 1.2), PALE)
	w.lever("kl_tor", Vector3(10.6, 4.0, 22.4), "Die Winde ächzt. Das Gitter der Schattenkluft hebt sich.", "Kluftwinde drehen", "winde", b1)
	w.chest("k_scherbe", Vector3(18.2, 4.0, 21.8), -PI / 2.0, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.brazier(Vector3(18.4, 4, 32.4), COLD)
	w.brazier(Vector3(9.6, 4, 30.4), COLD)
	w.torch(Vector3(9.0, 7.4, 26.0), COLD, 0.8)
	w.torch(Vector3(19.0, 7.4, 29.0), COLD, 0.8)
	w.dungeon("table_medium_broken", Vector3(14.0, 4, 25.0), 0.3, 0.7, 0.7)
	w.dungeon("shelf_large", Vector3(19.0, 4, 29.4), -PI / 2.0, 0.7)
	w.prop("skull_pile", Vector3(17.2, 4, 24.6), 0.6, Vector3.ONE * 0.8)
	_crystal(w, Vector3(13.5, 4, 29.6), 1.1)
	w.litter(9, 21, 19, 33, 4.0, 14, "bone")
	w.litter(9, 21, 19, 33, 4.0, 6, "wood")
	w.glow(Vector3(14, 7.2, 27), COLD, 1.5, 14.0)
	w.enemy("brute", Vector3(14, 4.1, 29.2), PI)
	w.enemy("cultist", Vector3(10.4, 4.1, 31.0), PI)
	w.enemy("cultist", Vector3(17.4, 4.1, 27.6), PI)
	w.mist(Vector3(14, 4.8, 27), Vector3(11, 2.4, 12), 0.07, Color(0.62, 0.66, 0.74))


# ---- D: Vorhof der Schattenfeste (y = 8) mit Ostgang zur Gruft
static func _feste(w: World):
	_slab(w, -44, 54, 4, 64, 8.0, PALE, 46.0)
	_slab(w, -12, 64, 4, 88, 8.0, PALE, 46.0)
	# Brüstungen des Vorhofs und des Ostgangs
	_wall(w, true, 54, -44, 4, [[-25.0, -19.0]], 8.0, 4.0, PALE, 1.4)
	_wall(w, false, -44, 54, 64, [], 8.0, 4.0, PALE, 1.4)
	_wall(w, true, 64, -44, -40, [], 8.0, 4.0, PALE, 1.4)
	_wall(w, false, 4, 54, 88, [], 8.0, 4.0, PALE, 1.4)
	_wall(w, true, 88, -12, 4, [[-9.0, -3.0]], 8.0, 4.0, PALE, 1.4)
	_wall(w, false, -12, 86, 88, [], 8.0, 4.0, PALE, 1.4)
	# Vorhof
	w.bonfire("k_halle", Vector3(-16.0, 8.0, 59.0), "Die Schattenfeste")
	w.brazier(Vector3(-31.6, 8, 62.2), COLD)
	w.brazier(Vector3(-22.4, 8, 62.2), COLD)
	w.brazier(Vector3(-42.0, 8, 55.6), COLD)
	w.brazier(Vector3(2.0, 8, 55.6), COLD)
	hw_light(w, Vector3(-30.6, 8, 63.0))
	hw_light(w, Vector3(-23.4, 8, 63.0))
	_crystal(w, Vector3(-34.0, 8, 55.6), 1.0)
	_crystal(w, Vector3(0.0, 8, 62.0), 1.0)
	_rock(w, -42.4, 62.4, 8.0, 1.4)
	_rock(w, -40.8, 56.2, 8.0, 1.0)
	_rock(w, 1.4, 63.0, 8.0, 1.1, DARK)
	_rock(w, -7.0, 62.6, 8.0, 0.9)
	w.nature("DeadTree_3", Vector3(-41.0, 8, 59.0), 1.2, -100.0, 0.4)
	w.litter(-43, 55, 3, 63, 8.0, 26, "stone")
	w.litter(-43, 55, 3, 63, 8.0, 10, "bone")
	w.mist(Vector3(-20, 8.5, 59), Vector3(44, 2.6, 10), 0.05, Color(0.62, 0.66, 0.74))
	# Ostgang
	_crystal(w, Vector3(2.6, 8, 70.0), 0.9)
	w.litter(-11, 65, 3, 87, 8.0, 14, "stone")
	w.litter(-11, 65, 3, 87, 8.0, 6, "bone")
	_rock(w, 2.8, 86.6, 8.0, 1.1)
	# Gegner
	w.enemy("knight", Vector3(-36, 8.1, 57.5), PI)
	w.enemy("ghoul", Vector3(-2, 8.1, 70), PI)
	w.enemy("cultist", Vector3(1.8, 8.1, 80), PI)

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
	w.lever("kl_hort", Vector3(-34.5, 13.0, 90.0), "Tief unter der Feste rumpelt ein Riegel. Das Gitter vor dem Drachenhort hebt sich.", "Hortwinde drehen", "winde", ["k_drache"])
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


# ---- E: Die Gruft (y = 4): kleiner Dungeon unter dem Fels, drei Kammern, Decke darüber
static func _gruft(w: World):
	var S = "stone_dark"
	_slab(w, -27, 98, 1, 124, 4.0, PALE, 34.0, "ash_dark")
	_wall(w, true, 98, -27, 1, [[-9.0, -3.0]], 4.0, 9.5, S, 1.4)
	_wall(w, false, -27, 98, 124, [], 4.0, 9.5, S, 1.4)
	_wall(w, true, 124, -27, 1, [[-6.0, 0.0]], 4.0, 9.5, S, 1.4)
	_wall(w, false, 1, 98, 124, [], 4.0, 9.5, S, 1.4)
	_wall(w, false, -13, 98, 124, [[105.5, 108.5], [117.5, 120.5]], 4.0, 9.5, S, 1.0, 4.2)
	_wall(w, true, 113, -27, -13, [], 4.0, 9.5, S, 1.0)
	_wall(w, true, 112, -13, 1, [[-8.0, -4.0]], 4.0, 9.5, S, 1.0, 4.2)
	w._high(Vector3(-13.0, 13.9, 111.0), Vector3(29.6, 0.8, 27.6), "ash_dark")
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
	w.mist(Vector3(-6, 4.8, 104), Vector3(14, 2.2, 12), 0.07, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(-20, 4.8, 105), Vector3(13, 2.2, 13), 0.07, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(-6, 4.8, 118), Vector3(13, 2.2, 11), 0.07, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(-20, 4.8, 118), Vector3(13, 2.2, 10), 0.07, Color(0.62, 0.66, 0.74))
	# Aufstieg aus der Gruft zum Hortvorplatz
	_flight_z(w, -6, 0, 124, 134, 4.0, 8.0)


# ---- F: Hortvorplatz (y = 8) mit dem Gitter zum Drachenhort, dann Abstieg in die Arena
static func _hortvorplatz(w: World):
	_slab(w, -10, 134, 10, 146, 8.0, PALE, 46.0)
	_wall(w, true, 134, -10, 10, [[-6.0, 0.0]], 8.0, 3.4, PALE, 1.4)
	_wall(w, false, -10, 134, 146, [], 8.0, 3.4, PALE, 1.4)
	_wall(w, false, 10, 134, 146, [], 8.0, 3.4, PALE, 1.4)
	_wall(w, true, 146, -10, 10, [[-4.0, 4.0]], 8.0, 3.4, PALE, 1.4)
	var b2 = ["k_drache"]
	w.barrier("kl_hort", Vector3(0, 8.0, 140.5), 0.0, 9.8, 5.5, "gitter", b2)
	w.locked_hint("kl_hort", Vector3(0, 8.0, 139.0), "Gitter untersuchen", "Das Gitter zum Drachenhort ist verriegelt. Eine Winde auf der Zinne der Schattenfeste hebt es.", b2)
	w.tablet(Vector3(6.6, 8.0, 144.2), PI, "Tafel am Hortgitter", ["Hinter dem Gitter liegt der Hort des Schattendrachen.", "Die Winde, die es hebt, steht oben auf der Zinne der Schattenfeste."])
	w.hint(Vector3(0, 8, 136.6), 5.0, "Das Gitter zum Drachenhort ist zu. Die Winde steht oben auf der Schattenfeste.")
	w.brazier(Vector3(-8.4, 8, 144.4), COLD)
	w.brazier(Vector3(8.4, 8, 144.4), COLD)
	w.brazier(Vector3(-8.6, 8, 135.4), COLD)
	hw_light(w, Vector3(-5.8, 8, 139.6))
	hw_light(w, Vector3(5.8, 8, 139.6))
	_crystal(w, Vector3(-5.6, 8, 144.6), 1.0)
	_crystal(w, Vector3(7.6, 8, 137.6), 0.9)
	_rock(w, -9.0, 136.2, 8.0, 1.0)
	_rock(w, 9.0, 143.4, 8.0, 1.2, DARK)
	_rock(w, -9.2, 143.0, 8.0, 0.9)
	w.litter(-9, 135, 9, 145, 8.0, 14, "stone")
	w.litter(-9, 135, 9, 145, 8.0, 5, "bone")
	w.enemy("dog", Vector3(-7.6, 8.1, 143.0), PI)
	w.enemy("hollow", Vector3(7.6, 8.1, 137.6), PI)
	w.mist(Vector3(0, 8.5, 140), Vector3(20, 2.6, 9), 0.05, Color(0.62, 0.66, 0.74))
	# Abstieg zur Arena (zwei Absätze)
	_flight_z(w, -4, 4, 146, 156, 8.0, 4.0)
	_flight_z(w, -4, 4, 156, 166, 4.0, 0.0)


# ---- Arena des Schattendrachen: geschlossener Felsring, durchgehender Boden, Blender-Kulisse dahinter
static func _arena(w: World):
	var c = Vector3(0, 0, 190)
	_landschaft(w)
	# weiter, durchgehender Boden; nur das Tor im Süden unterbricht den Ring
	w.disc_floor(c, 36.5, "ash_floor", 2.0)
	_disc(w, c, 25.6, 0.02, "ash_dark")
	_disc(w, c, 24.0, 0.035, "ash_floor")
	for i in 6:
		w.deco_box(Vector3(0, 0.03, 167.0 + i * 3.2), Vector3(3.6, 0.03, 2.2), "ash_dark")
	_ring(w, c, 34.0, 13.0, 14.0, 48)
	w.ring_wall(c, 33.0, 0.25, 12.0)
	for s in [-1.0, 1.0]:
		w.box(Vector3(s * 8.8, 8.6, 157.0), Vector3(2.6, 17.4, 3.4), PALE, Vector3(0, s * 0.12, 0))
		w.box(Vector3(s * 8.8, 17.6, 157.0), Vector3(3.2, 0.8, 4.0), "stone_dark", Vector3(0, s * 0.12, 0))
		_spire(w, s * 9.8, 154.6, 23.0, 4.6, PALE)
		w.brazier(Vector3(s * 5.6, 0, 163.2), COLD)
		w.brazier(Vector3(s * 21.0, 0, 172.0), COLD)
		w.brazier(Vector3(s * 21.0, 0, 208.0), COLD)
		_crystal(w, Vector3(s * 31.5, 0, 190.0), 1.3)
		_crystal(w, Vector3(s * 21.0, 0, 168.0), 1.1)
		_crystal(w, Vector3(s * 21.0, 0, 212.0), 1.1)
	w.fog(Vector3(0, 0, 168.0), 12.0, "drache", Vector3(0, 0, 187), c, 21.0)
	if G.flag("boss_drache"):
		w.bonfire("k_drache", Vector3(0, 0, 187), "Drachenhort")
	w.mist(Vector3(0, 1.2, 163), Vector3(36, 3, 12), 0.04, Color(0.62, 0.66, 0.74))
	w.mist(Vector3(0, 1.2, 214), Vector3(44, 3, 12), 0.05, Color(0.62, 0.66, 0.74))


# Die Landschaft der Blender-Szene (Felswaende, Tuerme, Nadeln, Schutt, Knochen) als Kulisse
# rund um die Arena; liegt mit ihrem Mittelpunkt auf (0, 0, 200), der Drache steht auf (0, 0, 187).
static func _landschaft(w: World):
	var mats = {"Boden": "ash_floor", "Fels": "ash_rock", "Grat": "ash_rock", "Rand": "ash_rock", "Rand2": "ash_rock", "Ferne1": "obsidian", "Ferne2": "obsidian",
		"Tuerme": "ash_rock", "Nadeln": "obsidian", "Schutt": "ash_dark", "Brocken": "obsidian", "Knochen": "bone"}
	var n = Lib.model("res://assets/kluft/landschaft.glb")
	w.deco.add_child(n)
	n.position = Vector3(0, 0, 200)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var key = String(mi.name).split("_")[0]
		if mats.has(key):
			mi.material_override = Lib.world(mats[key])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
