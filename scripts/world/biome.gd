class_name Biome
# Bewuchs und Stimmung je Gebiet. Wird nach dem Aufbau eines Gebiets aufgerufen.


static func decorate(w: World):
	match w.area:
		"hub": _hub(w)
		"vorstadt": _vorstadt(w)
		"gruft": _gruft(w)
		"mond": _mond(w)
		"sturm": _sturm(w)
		"wald": _wald(w)
		"gipfel": _gipfel(w)


# Streifen entlang der Ränder eines Rechtecks (Unkraut an Mauern)
static func edge(w: World, set_name: String, x0: float, z0: float, x1: float, z1: float, y: float, count: int, width: = 1.3, avoid: = [], smin: = 0.75, smax: = 1.25):
	var lx = x1 - x0
	var lz = z1 - z0
	var per = (lx + lz) * 2.0
	var ix0 = x0 + 0.45
	var ix1 = x1 - 0.45
	var iz0 = z0 + 0.45
	var iz1 = z1 - 0.45
	w.vegetation(set_name, ix0, iz0, ix1, iz0 + width, y, int(count * lx / per), avoid, smin, smax)
	w.vegetation(set_name, ix0, iz1 - width, ix1, iz1, y, int(count * lx / per), avoid, smin, smax)
	w.vegetation(set_name, ix0, iz0 + width, ix0 + width, iz1 - width, y, int(count * lz / per), avoid, smin, smax)
	w.vegetation(set_name, ix1 - width, iz0 + width, ix1, iz1 - width, y, int(count * lz / per), avoid, smin, smax)


static func _plants(w: World, list: Array, collide: = 0.0, y: = 0.0):
	# [Modell, x, z, Größe]
	for e in list:
		w.plant(e[0], Vector3(e[1], y, e[2]), e[3], -100.0, collide * e[3])


# ---------------------------------------------------------------- Aschenhort: still, warm, ein wenig Hoffnung

static func _hub(w: World):
	for r in [[16, -30, 30, -10, 130], [42, -34, 47, -10, 50], [-22, -36, -10, -10, 90], [10, 40, 26, 52, 80], [-22, 38, -16, 52, 40], [29, 38, 46, 53, 130]]:
		w.vegetation("hub", r[0], r[1], r[2], r[3], 0.0, r[4], [Rect2(34.5, 36, 5, 20)], 0.7, 1.2, 5)
	edge(w, "hub", -24, -38, 48, 54, 0.0, 420, 1.2, [Rect2(-6, -40, 12, 6), Rect2(-25, -40, 3, 36)])
	edge(w, "hub", -48, -6, -24, 54, 0.0, 130, 1.0)
	# junge Bäume, die trotz allem austreiben
	_plants(w, [["v_hub_baum1", -17.0, -28.0, 1.0], ["v_hub_baum1", 17.0, 46.0, 0.95], ["v_hub_baum2", -18.0, 45.0, 1.1], ["v_hub_baum2", 33.0, -14.0, 0.9]], 0.32)
	for p in [Vector3(-17, 0, -28), Vector3(17, 0, 46)]:
		for i in 10:
			var a = i * TAU / 10
			w.deco_box(p + Vector3(sin(a) * 1.5, 0.14, cos(a) * 1.5), Vector3(1.0, 0.28, 0.3), "stone", Vector3(0, a, 0))
		w.vegetation("hub", p.x - 1.2, p.z - 1.2, p.x + 1.2, p.z + 1.2, 0.0, 30, [], 0.6, 1.0)
	# Blumen am Rand des großen Feuers
	for i in 14:
		var a = i * TAU / 14 + 0.2
		var p = Vector3(sin(a), 0, cos(a)) * 10.4
		if i % 3 != 1:
			w.vegetation("hub", p.x - 0.7, p.z - 0.7, p.x + 0.7, p.z + 0.7, 0.0, 7, [], 0.55, 0.9)
	w.make_weather("hof")


# ---------------------------------------------------------------- Vorstadt: Asche, tote Stadtbäume, Dornen

static func _vorstadt(w: World):
	for r in [[-14, 8, -6, 40], [6, 8, 14, 40]]:
		edge(w, "stadt", r[0], r[1], r[2], r[3], 0.0, 60, 1.2)
	w.vegetation("stadt", -45, 39, -15, 67, 0.0, 260, [Rect2(-46, 51, 33, 4)])
	edge(w, "stadt_dickicht", -46, 38, -14, 68, 0.0, 60, 1.0, [Rect2(-48, 54, 4, 8), Rect2(-36, 36, 16, 34)])
	for r in [[-56, -4, -14, 38, 150], [-60, 68, -14, 108, 160], [44, 20, 61, 106, 100], [67, 20, 84, 106, 100], [-14, 90, 14, 108, 50], [14, 90, 34, 106, 40], [-14, 40, 14, 60, 40]]:
		edge(w, "stadt", r[0], r[1], r[2], r[3], 0.0, r[4], 1.3)
	edge(w, "stadt_dickicht", -56, -4, -14, 38, 0.0, 30, 0.7)
	edge(w, "stadt_dickicht", -60, 68, -14, 108, 0.0, 30, 0.7, [Rect2(-48, 66, 36, 6)])
	# verkohlte Stadtbäume in Kübeln und Höfen
	for p in [Vector3(-10.5, 0, 45), Vector3(11, 0, 56), Vector3(-18, 0, 14), Vector3(-30, 0, 100), Vector3(-56, 0, 80), Vector3(-19, 0, 70), Vector3(47, 0, 46), Vector3(81, 0, 60), Vector3(47, 0, 100), Vector3(70, 0, 104), Vector3(31, 0, 93)]:
		w.plant("v_stadt_baum%d" % (1 + absi(int(p.x + p.z)) % 3), p, w.rf(0.85, 1.1), -100.0, 0.3)
		for i in 8:
			var a = i * TAU / 8
			w.deco_box(p + Vector3(sin(a) * 0.85, 0.1, cos(a) * 0.85), Vector3(0.66, 0.2, 0.2), "stone_dark", Vector3(0, a, 0))
		w.vegetation("stadt", p.x - 0.8, p.z - 0.8, p.x + 0.8, p.z + 0.8, 0.0, 7, [], 0.6, 1.0)


# ---------------------------------------------------------------- Gruft: Wurzeln, Pilze, bleiches Grün

static func _gruft(w: World):
	for r in [[-6, -8, 6, 10, 30], [-14, 22, 14, 46, 70], [-16, 56, 16, 84, 80], [-11, 94, 11, 128, 50], [18, 32, 22, 118, 60], [-8, 134, 8, 148, 20], [12, -8, 34, 20, 60], [38, -5, 52, 13, 25], [28, 36, 54, 68, 70], [28, 74, 58, 110, 80], [-46, 56, -22, 88, 40], [-52, 96, -18, 132, 110], [-22, 30, -14, 38, 16]]:
		edge(w, "gruft", r[0], r[1], r[2], r[3], 0.0, r[4], 0.8, [Rect2(-3, -10, 6, 160)] if r[0] < -3 and r[2] > 3 else [], 0.7, 1.3)
	# Wurzeln, die durch die Wände brechen: [x, z, Blickrichtung, Variante, Größe]
	var e = PI / 2
	for k in [[-5.55, 0.0, e, 1, 1.0], [5.55, -3.0, -e, 3, 1.1], [-13.55, 40.0, e, 2, 1.2], [13.55, 29.0, -e, 1, 1.1], [-9.0, 45.55, PI, 3, 1.0],
			[-15.55, 62.0, e, 2, 1.4], [15.55, 80.0, -e, 2, 1.3], [-10.55, 110.0, e, 1, 1.2], [10.55, 122.0, -e, 3, 1.3], [-7.55, 144.0, e, 2, 1.2], [7.55, 137.0, -e, 1, 1.0],
			[21.55, 62.0, -e, 3, 1.0], [18.45, 100.0, e, 1, 0.9], [20.0, 117.55, PI, 3, 1.0], [20.0, -7.55, 0.0, 2, 1.3], [33.55, 8.0, -e, 1, 1.1],
			[53.55, 44.0, -e, 2, 1.3], [32.0, 67.55, PI, 1, 1.1], [57.55, 92.0, -e, 2, 1.5], [40.0, 109.55, PI, 3, 1.3], [-45.55, 62.0, e, 3, 1.0],
			[-51.55, 118.0, e, 2, 1.7], [-18.45, 120.0, -e, 1, 1.4], [-30.0, 96.45, 0.0, 2, 1.3], [-21.55, 35.5, e, 1, 1.0]]:
		w.plant("v_gruft_wurzel%d" % k[3], Vector3(k[0], 0, k[1]), k[4], k[2])
	# große Pilznester mit Schimmer
	var i = 0
	for p in [Vector3(-12.6, 0, 37), Vector3(14.8, 0, 66), Vector3(-9.8, 0, 120), Vector3(13, 0, 18.5), Vector3(52.5, 0, 57), Vector3(30, 0, 93), Vector3(-50, 0, 112), Vector3(-20.5, 0, 82), Vector3(-6.8, 0, 146.5)]:
		w.plant("v_gruft_pilz%d" % (1 + i % 3), p, w.rf(1.2, 1.7))
		w.plant("v_gruft_pilz2", p + Vector3(0.6, 0, -0.5), w.rf(0.8, 1.2))
		w.glow(p + Vector3(0, 0.7, 0), Color(0.45, 0.95, 0.6), 0.7, 4.5)
		i += 1
	w.make_weather("sporen")


# ---------------------------------------------------------------- Mondgarten: Schnee, Tannen, Eisblumen

static func _mond(w: World):
	var paths = [Rect2(-4.2, 40, 8.4, 46), Rect2(-24, 60.4, 48, 7.2), Rect2(-4.5, 59, 9, 10), Rect2(-13, 51, 26, 26)]
	w.vegetation("mond", -23, 47, 23, 81, 0.0, 260, paths)
	w.vegetation("mond_blumen", -23, 47, 23, 81, 0.0, 70, paths)
	edge(w, "mond_busch", -24, 46, 24, 82, 0.0, 90, 1.4, paths)
	# Teichgarten
	var pond = [Rect2(-45, 14, 22, 22), Rect2(-19, 40, 8, 8)]
	w.vegetation("mond", -55, 9, -9, 42, 0.0, 300, pond)
	w.vegetation("mond_blumen", -55, 9, -9, 42, 0.0, 120, pond, 0.8, 1.3)
	edge(w, "mond_busch", -56, 8, -8, 43, 0.0, 100, 1.6, pond)
	for i in 26:
		var a = i * TAU / 26
		var p = Vector3(-34, 0, 25) + Vector3(sin(a), 0, cos(a)) * 10.6
		if i % 2 == 0:
			w.vegetation("mond_blumen", p.x - 0.8, p.z - 0.8, p.x + 0.8, p.z + 0.8, 0.0, 6, [], 0.7, 1.1)
	# Wintergarten, Labyrinth, Vorplatz, Terrassen
	edge(w, "mond_blumen", 8, 4, 34, 43, 0.0, 90, 1.0, [Rect2(12, 40, 7, 5)])
	edge(w, "mond", -60, 82, -24, 122, 0.0, 170, 1.4, [Rect2(-30, 98, 8, 20)])
	w.vegetation("mond_blumen", -58, 84, -26, 120, 0.0, 90, [Rect2(-30, 98, 8, 20)])
	edge(w, "mond", -24, 98, 24, 118, 0.0, 130, 1.3, [Rect2(-5, 94, 10, 28)])
	edge(w, "mond_busch", -24, 98, 24, 118, 0.0, 30, 1.0, [Rect2(-10, 94, 20, 28)])
	edge(w, "mond", 36, 40, 58, 100, 5.0, 120, 1.0, [Rect2(34, 60, 6, 8)])
	edge(w, "mond", 34, 112, 72, 150, 5.0, 150, 1.6, [Rect2(33, 108, 13, 10)])
	edge(w, "mond_blumen", 34, 112, 72, 150, 5.0, 60, 2.4, [Rect2(33, 108, 13, 10)])
	_plants(w, [["v_mond_tanne2", -53, 41, 1.0], ["v_mond_tanne3", -10, 40, 0.9], ["v_mond_tanne1", -54, 20, 1.0], ["v_mond_tanne4", 32, 6, 1.0], ["v_mond_tanne1", -58, 85, 0.9], ["v_mond_tanne3", -26, 120, 1.0], ["v_mond_tanne2", -22, 115, 0.9], ["v_mond_tanne1", 22, 101, 0.95]], 0.35)
	_plants(w, [["v_mond_tanne2", 70, 114, 1.0], ["v_mond_tanne3", 36, 148, 1.0], ["v_mond_tanne1", 70, 148, 0.9]], 0.35, 5.0)


# ---------------------------------------------------------------- Sturmfeste: Windflüchter und hartes Berggras

static func _sturm(w: World):
	for r in [[-48, -8, -12, 40, 0, 200], [-70, 44, -24, 110, 6, 260], [-18, 50, 24, 80, 6, 130], [52, 52, 92, 116, 12, 220], [-20, 90, -4, 112, 12, 40], [-7, -8, 7, 8, 0, 40]]:
		edge(w, "sturm", r[0], r[1], r[2], r[3], float(r[4]), r[5], 1.6, [Rect2(-4, -9, 8, 4)])
	w.vegetation("sturm", -47, -7, -13, 39, 0.0, 90, [], 0.6, 1.0)
	w.vegetation("sturm", -69, 45, -25, 109, 6.0, 110, [], 0.6, 1.0)
	w.vegetation("sturm", -3, 8, 10, 27, 0.0, 30, [Rect2(-1.5, 6, 3, 18)])
	_plants(w, [["v_sturm_kiefer1", -45, -5, 1.0], ["v_sturm_kiefer3", -45, 9, 0.9], ["v_sturm_kiefer2", -15, 38, 1.0], ["v_sturm_kiefer1", -34, 37, 0.8], ["v_sturm_latsche1", -14, 8, 1.0], ["v_sturm_latsche1", -42, 6, 1.3]], 0.3)
	_plants(w, [["v_sturm_kiefer3", -67, 68, 1.0], ["v_sturm_kiefer2", -28, 106, 1.1], ["v_sturm_kiefer1", -66, 93, 0.9], ["v_sturm_latsche1", -28, 46, 1.2], ["v_sturm_kiefer2", 21, 53, 1.0], ["v_sturm_latsche1", -15, 77, 1.1]], 0.3, 6.0)
	_plants(w, [["v_sturm_kiefer1", 55, 99, 1.0], ["v_sturm_kiefer2", 89, 66, 1.1], ["v_sturm_kiefer3", 89, 104, 0.9], ["v_sturm_latsche1", 55, 66, 1.4], ["v_sturm_latsche1", 80, 54.5, 1.0]], 0.3, 12.0)
	# Krüppelkiefern auf den Felsvorsprüngen draußen
	for p in [Vector3(-52, -0.5, 2), Vector3(-51, -0.5, 30), Vector3(-73, 5.5, 56), Vector3(-73, 5.5, 88), Vector3(96, 11.5, 70), Vector3(96, 11.5, 104), Vector3(28, 5.5, 53), Vector3(33.5, 11.5, 76), Vector3(33.5, 11.5, 90)]:
		w.prop("rock%d" % (int(p.z) % 4), p + Vector3(0, -1.2, 0), p.z, Vector3(1.9, 1.6, 1.9), false, {"stone": "rock_dark"})
		w.plant("v_sturm_kiefer%d" % (1 + int(p.z) % 3), p + Vector3(0, -0.2, 0), 0.85, 0.3)
	w.make_weather("blaetter")


# ---------------------------------------------------------------- Flüsterwald: Moos, Farn, leuchtende Pilze

static func _wald(w: World):
	var avoid = [Rect2(-75, 56.5, 150, 11), Rect2(34, 20, 30, 30), Rect2(-54, 92, 16, 18), Rect2(-6, -9, 12, 12), Rect2(59, 45, 6, 6), Rect2(-40, 68, 4, 4)]
	for line in [[[0, -4], [-2, 16], [6, 34], [0, 55]], [[0, 70], [-10, 82], [-6, 100], [2, 112], [0, 134]], [[6, 34], [24, 34], [40, 38]], [[-10, 82], [-30, 88], [-44, 98]], [[2, 112], [24, 108], [46, 108]], [[-2, 16], [-28, 22], [-50, 34]]]:
		for k in line.size() - 1:
			var a = Vector2(line[k][0], line[k][1])
			var b = Vector2(line[k + 1][0], line[k + 1][1])
			for i in int(a.distance_to(b) / 2.0) + 1:
				var p = a.lerp(b, i * 2.0 / max(a.distance_to(b), 1.0))
				avoid.append(Rect2(p.x - 1.7, p.y - 1.7, 3.4, 3.4))
	w.vegetation("wald", -72, -8, 72, 57, 0.0, 1500, avoid, 0.7, 1.3, 5)
	w.vegetation("wald", -72, 67, 72, 122, 0.0, 1200, avoid, 0.7, 1.3, 5)
	w.vegetation("wald_farn", -72, -8, 72, 57, 0.0, 260, avoid, 0.7, 1.25, 4)
	w.vegetation("wald_farn", -72, 67, 72, 122, 0.0, 240, avoid, 0.7, 1.25, 4)
	w.vegetation("wald_pilz", -70, -6, 70, 56, 0.0, 70, avoid, 0.6, 1.2, 3)
	w.vegetation("wald_pilz", -70, 68, 70, 120, 0.0, 70, avoid, 0.6, 1.2, 3)
	# große Leuchtpilze als Wegmarken
	for p in [Vector3(-5, 0, 12), Vector3(10, 0, 37), Vector3(-4, 0, 75), Vector3(-13, 0, 85), Vector3(-9, 0, 103), Vector3(23, 0, 37), Vector3(-30, 0, 92), Vector3(22, 0, 104.5), Vector3(-49, 0, 38), Vector3(-30, 0, 24), Vector3(60, 0, 62), Vector3(-65, 0, 112)]:
		w.plant("v_wald_pilz%d" % (1 + absi(int(p.x)) % 3), p, w.rf(1.1, 1.8))
		w.glow(p + Vector3(0, 1.0, 0), Color(0.35, 0.95, 0.75), 0.9, 6.0)
	for i in 34:
		var p = w._free_spot(-70, -6, 70, 120, avoid)
		if p != Vector3.INF:
			w.plant("v_wald_moosfels1", p, w.rf(0.6, 1.4), -100.0, 0.8 if i % 3 == 0 else 0.0)
	w.make_weather("sporen")


# ---------------------------------------------------------------- Sonnensteig: goldenes Höhengras, Latschen

static func _gipfel(w: World):
	for r in [[-22, -10, 22, 30, 0, 150], [-48, 42, 34, 72, 6, 300], [-46, 86, 46, 140, 12, 260], [-38, 154, 38, 194, 18, 200]]:
		var av = [Rect2(-15, 28, 9, 4), Rect2(-15, 40, 9, 4), Rect2(18, 70, 9, 4), Rect2(18, 84, 9, 4), Rect2(-5, 138, 10, 4), Rect2(-5, 152, 10, 4), Rect2(-6, 192, 12, 3), Rect2(-4, -10, 8, 4)]
		edge(w, "gipfel", r[0], r[1], r[2], r[3], float(r[4]), r[5], 2.2, av)
		edge(w, "gipfel_latsche", r[0], r[1], r[2], r[3], float(r[4]), int(r[5] / 9), 0.9, av, 0.7, 1.1)
	w.vegetation("gipfel", -20, -6, 20, 28, 0.0, 70, [Rect2(-4, -8, 8, 14)], 0.6, 1.0)
	w.vegetation("gipfel", -46, 44, 32, 70, 6.0, 190, [Rect2(17, 44, 6, 10)], 0.6, 1.05)
	w.vegetation("gipfel", -38, 156, -32, 192, 18.0, 30, [], 0.6, 1.0)
	_plants(w, [["v_gipfel_zirbe1", -19, 2, 0.9], ["v_gipfel_zirbe2", 19, 27, 0.9]], 0.3)
	_plants(w, [["v_gipfel_zirbe1", -45, 63, 1.0], ["v_gipfel_zirbe2", 31, 68, 1.0], ["v_gipfel_zirbe2", -20, 45, 0.9], ["v_gipfel_zirbe1", 6, 68, 0.85]], 0.3, 6.0)
	_plants(w, [["v_gipfel_zirbe1", -10, 101, 0.8], ["v_gipfel_zirbe2", 10, 130, 0.9], ["v_gipfel_zirbe1", 42, 138, 1.0]], 0.3, 12.0)
	w.make_weather("gold")
