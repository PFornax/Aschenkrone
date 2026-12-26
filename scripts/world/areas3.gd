class_name Areas3
# Zwei neue Orte: Der Flüsterwald und Der Sonnensteig


static func _tree(w: World, p: Vector3, i: int, s: float, col: = 0.5):
	var n = ["Pine_1", "Pine_3", "Pine_5", "TwistedTree_1", "DeadTree_2", "Pine_3", "Pine_5"][i % 7]
	w.nature(n, p, s * (0.7 if n == "TwistedTree_1" else 1.0), -100.0, col)


# Undurchdringliches Dickicht: Stämme, Felsen, Farn (mit unsichtbarer Sperre)
static func _thicket(w: World, x0: float, z0: float, x1: float, z1: float):
	var c = Vector3((x0 + x1) / 2.0, 1.5, (z0 + z1) / 2.0)
	w.box(c, Vector3(x1 - x0, 3.0, z1 - z0), "rock_dark", Vector3.ZERO, true, false)
	var area = (x1 - x0) * (z1 - z0)
	for i in int(area / 9.0):
		var p = Vector3(w.rf(x0, x1), 0, w.rf(z0, z1))
		match i % 6:
			0: w.trunk(p, w.rf(0.4, 0.9), w.rf(7.0, 13.0))
			1: w.prop("rock%d" % (i % 4), p, w.rf(0, TAU), Vector3.ONE * w.rf(0.8, 1.7), false, {"stone": "rock_dark"})
			2: _tree(w, p, i, w.rf(0.9, 1.3), 0.0)
			_: w.nature(["Bush_Common", "Fern_1", "Bush_Long_1"][i % 3], p, w.rf(1.1, 2.0))
	var per = int((x1 - x0 + z1 - z0) / 1.6)
	for i in per:
		var t = float(i) / per
		var p = Vector3(lerp(x0, x1, t), 0, z0 if i % 2 == 0 else z1)
		if i % 4 < 2:
			p = Vector3(x0 if i % 2 == 0 else x1, 0, lerp(z0, z1, t))
		w.nature(["Bush_Common", "Fern_1", "Plant_1"][i % 3], p, w.rf(0.9, 1.5))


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


static func _torii(w: World, pos: Vector3, yaw: float, s: = 1.0):
	var b = Basis(Vector3.UP, yaw)
	for x in [-2.4, 2.4]:
		w.box(pos + b * Vector3(x * s, 2.4 * s, 0), Vector3(0.45, 4.8, 0.45) * s, "wood", Vector3(0, yaw, 0))
	w.deco_box(pos + Vector3(0, 4.9 * s, 0), Vector3(6.6, 0.4, 0.7) * s, "wood", Vector3(0, yaw, 0))
	w.deco_box(pos + Vector3(0, 4.1 * s, 0), Vector3(5.4, 0.26, 0.4) * s, "wood", Vector3(0, yaw, 0))
	for k in 5:
		var f = w.deco_box(pos + b * Vector3((-1.6 + k * 0.8) * s, 3.6 * s, 0), Vector3(0.14, 0.7, 0.02) * s, "wood", Vector3(0, yaw, w.rf(-0.15, 0.15)))
		f.get_child(0).material_override = Lib.named("cloth_white" if k % 2 == 0 else "cloth_red")


# ---------------------------------------------------------------- Der Flüsterwald

static func wald(w: World):
	w.environment({"top": Color(0.03, 0.07, 0.08), "hor": Color(0.2, 0.32, 0.26), "amb": Color(0.45, 0.6, 0.52), "amb_e": 1.15,
		"sun": Color(0.85, 0.95, 0.7), "sun_e": 1.2, "sun_rot": Vector3(-0.75, 0.7, 0), "fog": Color(0.13, 0.2, 0.17), "fog_d": 0.016, "vol_d": 0.02, "exposure": 1.2, "sat": 1.0})
	w.kill_y = -16
	w.step_sound = "footstep_grass"
	w.floor_(-75, -10, 75, 58, 0.0, "ground", 2.0)
	w.floor_(-75, 66, 75, 136, 0.0, "ground", 2.0)
	w.floor_(-75, 58, 75, 66, -1.5, "gravel", 1.6)
	w.box(Vector3(0, -1.0, 66.2), Vector3(150, 1.9, 0.4), "rock_dark")
	# Böschung nur auf der Südseite: wer hineinfällt, kommt wieder heraus, aber nicht hinüber
	w.ramp(Vector3(0, -1.5, 61.2), Vector3(0, 0.0, 58.0), 150.0, "gravel")
	w.water(-75, 59.4, 75, 66.0, -0.55, Color(0.04, 0.12, 0.11))
	# Waldrand: Felsen und Riesenstämme
	w.side(true, -10, -75, 75, [[-58.0, -54.0]], 8.0, "rock_dark", 0.0, 2.0)
	w.side(false, -75, -10, 136, [], 9.0, "rock_dark", 0.0, 2.0)
	w.side(false, 75, -10, 136, [], 9.0, "rock_dark", 0.0, 2.0)
	w.side(true, 136, -75, -4.6, [], 9.0, "rock_dark", 0.0, 2.0)
	w.side(true, 136, 4.6, 75, [], 9.0, "rock_dark", 0.0, 2.0)
	for i in 100:
		var t = i / 100.0
		w.trunk(Vector3(-73.4 + w.rf(-0.6, 0.6), 0, -9 + 144 * t), w.rf(0.8, 1.6), w.rf(11, 19))
		w.trunk(Vector3(73.4 + w.rf(-0.6, 0.6), 0, -9 + 144 * t), w.rf(0.8, 1.6), w.rf(11, 19))
		if i % 2 == 0:
			var x = -73 + 146 * t
			if x < -61 or x > -51:
				w.trunk(Vector3(x, 0, -8.6), w.rf(0.7, 1.3), w.rf(10, 17))
			if abs(x) > 8:
				w.trunk(Vector3(x, 0, 134.6), w.rf(0.8, 1.4), w.rf(10, 18))
	for i in 130:
		var s = -1.0 if i % 2 == 0 else 1.0
		var p = Vector3(s * w.rf(78, 100), 0, w.rf(-25, 190))
		_tree(w, p + Vector3(0, w.rf(2, 6), 0), i, w.rf(2.0, 3.2), 0.0)
	for i in 50:
		var p = Vector3(w.rf(-70, 70), 3.0, w.rf(-24, -13))
		if p.x > -70 and p.x < -42:
			p.x += 34.0   # Platz für die Grotte hinter dem Waldrand
		_tree(w, p, i, w.rf(1.8, 2.8), 0.0)

	# Start und Rand
	w.portal(Vector3(0, 0, -7.0), 0.0, "Aschenhort", "hub", "start", [], "crypt_arch")
	w.spawn("w_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("w_rand", Vector3(5, 0, 2), "Waldrand")
	w.lantern(Vector3(-4, 0, 3), Color(0.8, 1.0, 0.6), 1.6)

	# Weg (Kies und Trittsteine)
	var path = [Vector3(0, 0, -4), Vector3(-2, 0, 16), Vector3(6, 0, 34), Vector3(0, 0, 55), Vector3(0, 0, 70), Vector3(-10, 0, 82), Vector3(-6, 0, 100), Vector3(2, 0, 112), Vector3(0, 0, 134)]
	var branches = [[Vector3(6, 0, 34), Vector3(24, 0, 34), Vector3(40, 0, 38)], [Vector3(-10, 0, 82), Vector3(-30, 0, 88), Vector3(-44, 0, 98)], [Vector3(2, 0, 112), Vector3(24, 0, 108), Vector3(46, 0, 108)], [Vector3(-2, 0, 16), Vector3(-28, 0, 22), Vector3(-50, 0, 34)]]
	for line in [path] + branches:
		for k in line.size() - 1:
			var a: Vector3 = line[k]
			var b: Vector3 = line[k + 1]
			var d = b - a
			var yw = atan2(d.x, d.z)
			if not (a.z < 66 and b.z > 58 and abs(a.x - b.x) < 0.1):
				w.deco_box((a + b) / 2.0 + Vector3(0, 0.012 + 0.001 * k, 0), Vector3(3.2, 0.02, d.length() + 1.0), "gravel", Vector3(0, yw, 0))
			for i in int(d.length() / 1.6):
				var p = a + d * (i * 1.6 / d.length())
				w.nature("Pebble_Round_1", p + Vector3(w.rf(-2.0, 2.0), 0, w.rf(-0.6, 0.6)), w.rf(0.6, 1.3))
	for i in 90:
		var x = -72.0 + i * 1.6
		if abs(x) < 4:
			continue
		for z in [57.6, 66.4]:
			if i % 2 == 0:
				w.prop("rock%d" % (i % 4), Vector3(x, -0.2, z + w.rf(-0.4, 0.4)), w.rf(0, TAU), Vector3.ONE * w.rf(0.25, 0.7), false, {"stone": "rock_dark"})
			else:
				w.nature("Fern_1", Vector3(x, 0, z + w.rf(-0.8, 0.8)), w.rf(0.8, 1.3))

	# Dickichte (gliedern den Wald)
	for r in [[-70, 4, -48, 18], [-30, -6, -14, 10], [14, -6, 34, 16], [-34, 36, -14, 52], [14, 44, 30, 52], [52, 4, 70, 20], [-70, 46, -52, 56], [-70, 68, -52, 82], [-30, 66, -20, 76], [10, 72, 30, 92], [44, 68, 70, 84], [-32, 108, -16, 126], [20, 122, 36, 132], [56, 124, 72, 134], [-66, 122, -48, 134]]:
		_thicket(w, r[0], r[1], r[2], r[3])

	# ---- Jagdhütte (Ost)
	w.ruin(Vector3(46, 0, 36), 12, 10, "wood", 3.6)
	w.stall(Vector3(56, 0, 30), -PI / 2, "leather")
	w.brazier(Vector3(40, 0, 30))
	for i in 5:
		w.deco_box(Vector3(34.0 + i * 0.8, 1.2, 46), Vector3(0.12, 2.4, 0.12), "wood", Vector3(0.1, 0, 0))
		w.prop("w_bow", Vector3(34.2 + i * 0.8, 1.4, 45.8), 0.0)
	w.deco_box(Vector3(35.6, 2.2, 46), Vector3(4.2, 0.16, 0.16), "wood")
	for i in 16:
		w.deco_box(Vector3(56.0 + (i % 4) * 0.45, 0.2 + (i / 4) * 0.36, 43), Vector3(0.38, 0.34, 2.2), "wood", Vector3(0, w.rf(-0.06, 0.06), 0))
	w.dungeon("table_medium_broken", Vector3(38, 0, 24), 0.4, 0.65, 0.7)
	w.npc("falk", Vector3(40.5, 0, 28), 0.8)
	w.item("w_knives", Vector3(52, 0, 46), "knives", 8, "Wurfmesser x8")

	# ---- Selenes Schrein (West)
	var s = Vector3(-46, 0, 100)
	w.floor_(-54, 92, -38, 110, 0.06, "stone", 0.3)
	_torii(w, Vector3(-33, 0, 90), -1.0)
	_torii(w, Vector3(-37, 0, 93), -0.9, 0.9)
	w.prop("statue_angel", s + Vector3(-5, 0, 4), 2.2, Vector3.ONE * 1.2, true)
	w.hw("shrine_candles", s + Vector3(-5.5, 0.14, -2), PI / 2, 1.2, 0.9)
	w.hw("shrine", s + Vector3(0, 0.14, 8), PI, 1.2, 0.9)
	for i in 8:
		var a = i * TAU / 8 + 0.4
		w.hw("lantern_standing", s + Vector3(sin(a), 0, cos(a)) * 7.5, a, 1.3, 0.3)
	w.glow(s + Vector3(0, 3, 0), Color(1.0, 0.75, 0.45), 1.6, 14.0)
	w.bonfire("w_schrein", Vector3(-46, 0.06, 101), "Selenes Schrein")
	w.npc("sayo", Vector3(-42, 0.06, 105), PI - 0.6)

	# ---- Lichtung des Hirsches (Nordost)
	for i in 18:
		var a = i * TAU / 18
		var p = Vector3(50, 0, 108) + Vector3(sin(a), 0, cos(a)) * 15.0
		if p.x > 38:
			w.prop("rock%d" % (i % 4), p, w.rf(0, TAU), Vector3(1.0, w.rf(1.2, 3.0), 1.0), true, {"stone": "rock_dark"})
	w.enemy("hirsch", Vector3(52, 0.1, 108), -PI / 2)
	w.litter(40, 98, 62, 118, 0, 30, "bone")
	w.chest("w_hirsch", Vector3(66, 0, 108), -PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")

	# ---- Versunkene Bäume / Riesenwurzeln (Südwest)
	w.trunk(Vector3(-56, 0, 34), 3.2, 24.0, true)
	for i in 7:
		var a = i * TAU / 7
		w.root_(Vector3(-56, 3.6, 34), Vector3(-56 + sin(a) * 11, -0.3, 34 + cos(a) * 11), 0.7)
	w.root_(Vector3(-48, -0.3, 22), Vector3(-30, 4.5, 28), 0.6)
	w.root_(Vector3(-30, 4.5, 28), Vector3(-20, -0.3, 30), 0.5)
	w.root_(Vector3(-22, -0.3, 96), Vector3(-6, 5.5, 92), 0.7)
	w.root_(Vector3(-6, 5.5, 92), Vector3(12, -0.3, 98), 0.55)
	w.item("w_tropfen", Vector3(-62, 0, 38), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.item("w_glut1", Vector3(-69, 0, 112), "glut", 3, "Glutsteine x3")
	w.item("w_runes1", Vector3(68, 0, 62), "runes", 2400, "Verlorene Seele (2400 Runen)")
	w.item("w_glut2", Vector3(68, 0, 2), "glut", 2, "Glutsteine x2")
	w.chest("w_truhe", Vector3(-68, 0, 92), PI / 2, "runes", 4000, "Verlorene Seele (4000 Runen)")

	# Gegner
	for e in [["moosling", -8, 24], ["moosling", -4, 28], ["jaeger", 24, 24], ["moosling", -46, 24], ["jaeger", -62, 26], ["hollow", 10, 46], ["moosling", 40, 58], ["jaeger", 56, 52], ["moosling", 0, 78], ["moosling", 4, 82], ["assassin", -38, 74], ["jaeger", -56, 92], ["ghoul", -38, 116], ["moosling", 18, 102], ["jaeger", 36, 94], ["wraith", 0, 118], ["moosling", -12, 116], ["moosling", 62, 90]]:
		w.enemy(e[0], Vector3(e[1], 0.1, e[2]), w.rf(0, TAU))

	# Bäume, Unterwuchs, Nebel
	var avoid = [Rect2(-8, -10, 16, 20), Rect2(34, 20, 30, 30), Rect2(-58, 86, 24, 28), Rect2(34, 93, 36, 30), Rect2(-8, 112, 16, 24), Rect2(-75, 56, 150, 12), Rect2(-60, 30, 8, 8), Rect2(-41, 121, 6, 6), Rect2(-55, 46, 10, 32), Rect2(-6, 119, 12, 10), Rect2(-5, 50, 12, 24), Rect2(-51, 93, 8, 6), Rect2(57, 113, 7, 7), Rect2(54, 40, 16, 16), Rect2(-44, 66, 12, 10)]
	for line in [path] + branches:
		for k in line.size() - 1:
			var a: Vector3 = line[k]
			var b: Vector3 = line[k + 1]
			for i in int(a.distance_to(b) / 4.0) + 1:
				var p = a.lerp(b, i * 4.0 / max(a.distance_to(b), 1.0))
				avoid.append(Rect2(p.x - 3.0, p.z - 3.0, 6, 6))
	for i in 260:
		var p = w._free_spot(-70, -6, 70, 132, avoid)
		if p != Vector3.INF:
			_tree(w, p, i, w.rf(0.8, 1.7), 0.35)
	w.litter(-72, -8, 72, 134, 0, 1300, "grass", [Rect2(-75, 57, 150, 10)])
	for i in 260:
		var p = w._free_spot(-72, -8, 72, 134, avoid)
		if p != Vector3.INF:
			w.nature(["Fern_1", "Bush_Common", "Grass_Wispy_Tall", "Plant_1"][i % 4], p, w.rf(0.8, 1.6))
	for p in [Vector3(0, 0, 25), Vector3(-44, 0, 60), Vector3(36, 0, 66), Vector3(-10, 0, 100), Vector3(50, 0, 108), Vector3(-56, 0, 36)]:
		w.mist(p + Vector3(0, 0.3, 0), Vector3(30, 2.6, 26), 0.14, Color(0.55, 0.72, 0.64))
		_fireflies(w, p)
	for p in [Vector3(-4, 0, 30), Vector3(5, 0, 74), Vector3(-9, 0, 108), Vector3(26, 0, 37)]:
		w.hw("post_lantern", p, w.rf(0, TAU), 1.1, 0.25)
		w.glow(p + Vector3(0, 2.2, 0), Color(1.0, 0.7, 0.35), 1.3, 8.0)

	_wald_way(w)

	# ---- Arena der stillen Klinge
	var c = Vector3(0, 0, 160)
	_torii(w, Vector3(0, 0, 128), 0.0, 1.2)
	w.arena(c, 20.0, 134.0, {"mat": "rock_dark", "floor": "ground", "h": 11.0, "deco": "trees", "torch": Color(0.8, 1.0, 0.6)})
	for i in 260:
		var a = w.rf(0, TAU)
		var d = sqrt(w.rf(0, 1)) * 19.0
		w.nature(["Grass_Common_Short", "Pebble_Round_1", "Grass_Wispy_Tall"][i % 3], c + Vector3(sin(a) * d, 0, cos(a) * d), w.rf(0.35, 0.7))
	_fireflies(w, c, 40)
	w.fog(Vector3(0, 0, 137), 7.6, "klinge", c + Vector3(0, 0.1, 8), c, 19.6)
	if G.flag("boss_klinge"):
		w.bonfire("w_klinge", c + Vector3(0, 0, 9), "Lichtung der stillen Klinge")
	# Nach dem Ende kehrt Ren als Blitzgeist auf seine Lichtung zurück
	if G.flag("boss_klinge") and G.flag("boss_koenig") and not G.flag("boss_geist"):
		w.fog(Vector3(0, 0, 137), 7.6, "geist", c + Vector3(0, 0.1, 8), c, 19.6)
		w.thunder_spot(c, 12.0)
	w.vista(Vector3(0, 0, 80), 150.0, 175.0, -14.0, "rock_dark", "rock_dark", 40, 24.0)


# Hauptweg: Falks Axt (Jagdhütte) fällt den toten Baum über den Fluss; zwei Lichter öffnen das Siegeltor
static func _wald_way(w: World):
	var b1 = ["w_schrein", "w_klinge"]
	w.key_item("axt", Vector3(46.5, 0, 34.5), "Holzaxt", "Falks Holzaxt. Damit ließe sich das Seil am toten Baum im Westen kappen.", "w_axe")
	w.drawbridge("wa_baum", Vector3(-50, 0, 57.4), Vector3(-50, 0, 66.9), 3.2, b1, true)
	w.keyhole("wa_baum", "axt", Vector3(-50, 0, 55.6), "Ein morscher Riese, nur von einem dicken Seil gehalten. Mit einer Axt ließe er sich fällen. Jäger haben Äxte.", "Das Seil reißt. Der tote Baum stürzt krachend über den Fluss.", b1, "Das Seil kappen")
	for s in [-1.0, 1.0]:
		w.hw("post_lantern", Vector3(-50 + s * 2.6, 0, 55.5), 0.0, 1.1, 0.25)
	w.glow(Vector3(-50, 3, 55), Color(1.0, 0.75, 0.4), 1.8, 10.0)
	w.tablet(Vector3(3.6, 0, 55.0), PI, "Wegweiser am Fluss", ["Die Brücke ist vom anderen Ufer aus hochgezogen.", "Im Westen steht ein toter Baum am Wasser. Falk, der Jäger, meint, er fiele genau richtig. Seine Axt liegt in der Jagdhütte im Osten."])
	w.hint(Vector3(0, 0, 52), 6.0, "Zu tief zum Waten, zu breit zum Springen. Die Jagdhütte im Osten könnte weiterhelfen.")
	# Alte Zugbrücke in der Mitte: Abkürzung, nur vom Nordufer
	w.drawbridge("wa_bruecke", Vector3(0, 0, 66.3), Vector3(0, 0, 57.7), 5.0, ["w_klinge"])
	w.lever("wa_bruecke", Vector3(4.0, 0, 68.6), "Die alte Brücke senkt sich. Ein kurzer Weg zum Waldrand.", "Brücke herablassen", "winde", ["w_klinge"])
	# Siegeltor vor der Lichtung der Klinge
	var b2 = ["w_klinge"]
	w.side(true, 124, -74, 74, [[-3.0, 3.0]], 6.0, "rock_dark", 0.0, 1.6)
	for i in 46:
		var x = -72.0 + i * 3.2
		if abs(x) > 5:
			w.trunk(Vector3(x, 0, 124.0 + w.rf(-0.3, 0.3)), w.rf(0.6, 1.1), w.rf(8, 14))
	_torii(w, Vector3(0, 0, 122.6), 0.0, 1.0)
	w.barrier("wa_siegel", Vector3(0, 0, 124), 0.0, 6.6, 6.0, "stein", b2)
	w.flame_puzzle("wa_siegel", [Vector3(-48.5, 0.06, 95.5), Vector3(60, 0, 116)], [], ["Laterne des Schreins", "Laterne der Lichtung"],
		"Zwei Lichter brennen. Das Siegeltor der stillen Klinge sinkt.", b2, Color(1.0, 0.7, 0.3))
	w.tablet(Vector3(4.2, 0, 121.0), PI, "Siegeltor", ["Nur wer beide Lichter Selenes entzündet, darf zur stillen Klinge.", "Eines wacht am Schrein im Westen, eines auf der Lichtung des Hirsches im Osten."])
	w.hint(Vector3(0, 0, 119), 6.0, "Das Siegeltor braucht zwei Lichter: am Schrein und auf der Hirschlichtung.")


# ---------------------------------------------------------------- Der Sonnensteig

static func _rocks(w: World, x0: float, z0: float, x1: float, z1: float, y: float, n: int):
	# Felsen und Schnee entlang der Kanten
	for i in n:
		var p = Vector3(w.rf(x0 + 1.2, x1 - 1.2), y - 0.2, z0 + 1.1 if i % 2 == 0 else z1 - 1.1)
		if i % 4 >= 2:
			p = Vector3(x0 + 1.1 if i % 2 == 0 else x1 - 1.1, y - 0.2, w.rf(z0 + 1.2, z1 - 1.2))
		w.prop("rock%d" % (i % 4), p, w.rf(0, TAU), Vector3.ONE * w.rf(0.35, 0.8), false, {"stone": "rock_snow"})


static func _terrace(w: World, x0: float, z0: float, x1: float, z1: float, y: float, gs: Array, gn: Array, ge: Array = []):
	w.floor_(x0, z0, x1, z1, y, "cobble_snow", 1.5)
	w.box(Vector3((x0 + x1) / 2.0, y - 21.5, (z0 + z1) / 2.0), Vector3(x1 - x0 - 0.4, 40, z1 - z0 - 0.4), "rock_snow", Vector3.ZERO, false)
	w.side(true, z0, x0, x1, gs, 2.2, "rock_snow", y, 1.0)
	w.side(true, z1, x0, x1, gn, 2.2, "rock_snow", y, 1.0)
	w.side(false, x0, z0, z1, [], 2.2, "rock_snow", y, 1.0)
	w.side(false, x1, z0, z1, ge, 2.2, "rock_snow", y, 1.0)
	# höhere Sperre (nur Kollision), damit niemand über die Brüstung fällt
	w.blocker(Vector3(x0, y + 4.0, (z0 + z1) / 2.0), Vector3(1.0, 4.0, z1 - z0))
	var cur = z0
	for g in ge + [[z1, z1]]:
		w.blocker(Vector3(x1, y + 4.0, (cur + g[0]) / 2.0), Vector3(1.0, 4.0, g[0] - cur))
		cur = g[1]
	_rocks(w, x0, z0, x1, z1, y, int((x1 - x0 + z1 - z0) / 3.0))
	w.litter(x0 + 1.5, z0 + 1.5, x1 - 1.5, z1 - 1.5, y, int((x1 - x0) * (z1 - z0) / 22.0), "snow")
	for i in int((x1 - x0) / 7.0):
		var x = x0 + 4.0 + i * 7.0
		w.prop("rock%d" % (i % 4), Vector3(x, y - 6, z0 - 0.5), w.rf(0, TAU), Vector3(3.2, w.rf(2.5, 4.5), 2.4), false, {"stone": "rock_snow"})


static func _flight(w: World, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float):
	var xm = (x0 + x1) / 2.0
	w.stairs(Vector3(xm, y0, z0), Vector3(xm, y1, z1), x1 - x0, "stone")
	for x in [x0 - 0.2, x1 + 0.2]:
		w.rail(Vector3(x, y0, z0), Vector3(x, y1, z1))
		w.box(Vector3(x, (y0 + y1) / 2.0 - 22.0, (z0 + z1) / 2.0), Vector3(1.2, 42, z1 - z0), "rock_snow", Vector3.ZERO, false)
	w.box(Vector3(xm, y0 - 21.0, (z0 + z1) / 2.0), Vector3(x1 - x0, 40, z1 - z0), "rock_snow", Vector3.ZERO, false)


static func _flags(w: World, a: Vector3, b: Vector3):
	var d = b - a
	var n = int(d.length() / 0.8)
	for p in [a, b]:
		w.deco_box(p + Vector3(0, -1.8, 0), Vector3(0.14, 3.8, 0.14), "wood")
	for i in n:
		var t = (i + 0.5) / n
		var p = a + d * t + Vector3(0, -sin(t * PI) * 0.7, 0)
		var f = w.deco_box(p, Vector3(0.3, 0.42, 0.02), "wood", Vector3(0, atan2(d.x, d.z) + PI / 2, w.rf(-0.25, 0.25)))
		f.get_child(0).material_override = Lib.named(["cloth_red", "cloth_white", "cloth_blue", "leather", "cloth"][i % 5])


static func _clouds(w: World, c: Vector3):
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
		var d = sqrt(w.rf(0, 1)) * 260.0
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


# Hauptweg: Zickzack mit Klostertor, Sternschlüssel im Kloster, Himmelsuhr in der Sternwarte
static func _gipfel_way(w: World):
	for k in [[0.0, 42.0, 63.0], [14.0, 51.0, 72.0]]:
		w.wall(Vector2(k[0], k[1]), Vector2(k[0], k[2]), 6.0, 4.0, "rock_snow", 1.4)
	var b1 = ["p_kloster", "p_zwillinge"]
	w.barrier("gi_kloster", Vector3(22.5, 6, 71.6), 0.0, 8.4, 5.0, "holz", b1)
	w.lever("gi_kloster", Vector3(-44, 6, 47), "Eine Glocke antwortet von oben. Das Klostertor schwingt auf.", "Pilgerwinde drehen", "winde", b1)
	w.locked_hint("gi_kloster", Vector3(22.5, 6, 70.2), "Klostertor untersuchen", "Von innen verriegelt. Pilger läuteten die Winde am westlichen Ende des Pfades.", b1)
	w.tablet(Vector3(-4, 6, 46), PI, "Pilgerstein", ["Das Klostertor öffnet sich nur dem, der zuerst den weiten Weg geht.", "Die Winde steht am westlichen Ende, bei der verfallenen Klause."])
	var b2 = ["p_zwillinge"]
	w.barrier("gi_stern", Vector3(0, 12, 140.2), 0.0, 8.8, 5.0, "stein", b2)
	w.keyhole("gi_stern", "stern", Vector3(0, 12, 138.8), "Ein Schloss in Form eines Sterns. Die Mönche verwahrten den Schlüssel im Nordwesten des Klosters, hinter dem großen Haus.", "Der Sternschlüssel dreht sich. Die Pforte zur Sternwarte versinkt.", b2)
	w.key_item("stern", Vector3(-43.5, 12, 138), "Sternschlüssel", "Ein kalter Schlüssel in Form eines Sterns. Er passt zur Pforte der Sternwarte.")
	w.barrier("gi_uhr", Vector3(0, 18, 194), 0.0, 10.0, 6.0, "gitter", b2)
	w.lever("gi_uhr", Vector3(-27.5, 18, 171), "Die Himmelsuhr rückt eine Stunde vor. Das Gitter zum Gipfel hebt sich.", "Himmelsuhr drehen", "winde", b2)
	w.locked_hint("gi_uhr", Vector3(0, 18, 192.6), "Gipfelgitter untersuchen", "Zahnräder führen unter dem Schnee zur Kuppel der Sternwarte im Westen.", b2)


static func gipfel(w: World):
	w.environment({"top": Color(0.1, 0.16, 0.34), "hor": Color(0.95, 0.6, 0.3), "amb": Color(0.66, 0.62, 0.72), "amb_e": 0.95,
		"sun": Color(1.0, 0.7, 0.4), "sun_e": 1.6, "sun_rot": Vector3(-0.3, 2.5, 0), "fog": Color(0.62, 0.45, 0.34), "fog_d": 0.0035, "vol_d": 0.006, "sat": 1.05})
	w.kill_y = -20
	w.step_sound = "footstep_snow"
	_clouds(w, Vector3(0, 0, 110))

	# ---- Fuß des Steigs
	_terrace(w, -22, -10, 22, 30, 0.0, [], [[-14.0, -7.0]])
	w.portal(Vector3(0, 0, -7.5), 0.0, "Aschenhort", "hub", "start")
	w.spawn("p_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("p_fuss", Vector3(5, 0, 2), "Fuß des Sonnensteigs")
	_torii(w, Vector3(-10.5, 0, 27), 0.0)
	_flags(w, Vector3(-18, 4.2, 10), Vector3(6, 4.6, 20))
	_flags(w, Vector3(8, 4.0, -4), Vector3(19, 4.4, 14))
	w.ruin(Vector3(13, 0, 20), 9, 8, "brick")
	w.stall(Vector3(-16, 0, 6), PI / 2, "leather")
	w.brazier(Vector3(-15, 0, 24))
	for p in [Vector3(-18, 0, -5), Vector3(18, 0, -4), Vector3(-19, 0, 17)]:
		w.nature("Pine_%d" % [1, 3, 5][int(abs(p.x)) % 3], p, w.rf(0.8, 1.1), -100.0, 0.5)
	w.enemy("hollow", Vector3(-10, 0.1, 23), PI)

	# ---- Pilgerpfad
	_flight(w, -14, -7, 30, 42, 0.0, 6.0)
	_terrace(w, -48, 42, 34, 72, 6.0, [[-14.0, -7.0]], [[19.0, 26.0]])
	for i in 9:
		var x = -40.0 + i * 8.0
		w.hw("shrine" if i % 3 == 0 else "gravemarker_A", Vector3(x, 6, 69.5 if i % 2 == 0 else 45.0), PI if i % 2 == 0 else 0.0, 1.0, 0.6)
		w.hw("lantern_standing", Vector3(x + 3, 6, 57 + sin(i) * 6), 0.0, 1.2, 0.3)
		if i % 2 == 0:
			w.glow(Vector3(x + 3, 7.8, 57 + sin(i) * 6), Color(1.0, 0.7, 0.35), 1.2, 7.0)
	for r in [[-30.0, 56.0], [-4.0, 60.0], [12.0, 50.0]]:
		for k in 3:
			w.prop("rock%d" % k, Vector3(r[0] + k * 2.0, 6, r[1] + (k % 2) * 1.6), w.rf(0, TAU), Vector3(1.4, w.rf(1.6, 2.8), 1.4), true, {"stone": "rock_snow"})
	_flags(w, Vector3(-34, 10.5, 46), Vector3(-20, 10.0, 68))
	_flags(w, Vector3(-2, 10.5, 44), Vector3(16, 10.5, 66))
	w.ruin(Vector3(-40, 6, 52), 10, 9)
	w.enemy("moench", Vector3(-24, 6.1, 62), PI / 2)
	w.enemy("moench", Vector3(2, 6.1, 52), -PI / 2)
	w.enemy("jaeger", Vector3(28, 6.1, 64), -PI / 2)
	w.enemy("hollow", Vector3(14, 6.1, 62), PI)
	w.enemy("dog", Vector3(-32, 6.1, 66), PI / 2)
	w.item("p_glut1", Vector3(-45, 6, 69), "glut", 2, "Glutsteine x2")
	w.item("p_knives", Vector3(31, 6, 45), "knives", 6, "Wurfmesser x6")

	# ---- Kloster
	_flight(w, 19, 26, 72, 86, 6.0, 12.0)
	_terrace(w, -46, 86, 46, 140, 12.0, [[19.0, 26.0]], [[-4.0, 4.0]], [[108.0, 112.0]])
	w.bonfire("p_kloster", Vector3(16, 12, 92), "Kloster über den Wolken")
	for h in [[-44, 100, -34, 116, 7.0], [-44, 122, -30, 134, 9.0], [32, 100, 44, 114, 6.5], [30, 122, 44, 136, 8.5]]:
		w.house(h[0], h[1], h[2], h[3], h[4], 12.0, "brick")
	# Kreuzgang
	for i in 7:
		for x in [-18.0, 18.0]:
			w.prop("pillar", Vector3(x, 12, 100 + i * 5.0), 0.0, Vector3(0.7, 0.6, 0.7), true)
			w.deco_box(Vector3(x, 16.4, 102.5 + i * 5.0), Vector3(1.0, 0.5, 5.0), "stone")
	w.prop("fountain", Vector3(0, 12, 115), 0.0, Vector3.ONE * 0.9, true)
	w.prop("statue_angel", Vector3(0, 13.2, 115), PI, Vector3.ONE * 0.8)
	w.prop("bell", Vector3(-26, 14.5, 108), 0.0, Vector3.ONE * 0.9)
	for x in [-28.5, -23.5]:
		w.box(Vector3(x, 14.8, 108), Vector3(0.5, 5.6, 0.5), "wood")
	w.deco_box(Vector3(-26, 17.7, 108), Vector3(6, 0.5, 0.6), "wood")
	for i in 5:
		for x in [-8.0, 8.0]:
			w.hw("bench", Vector3(x, 12, 124 + i * 2.4), 0.0, 1.0, 0.7)
	w.hw("shrine_candles", Vector3(12, 12, 137), PI, 1.3, 1.0)
	w.dungeon("table_long_decorated_A", Vector3(-26, 12, 126), PI / 2, 0.7, 1.0)
	w.edge_dress(-46, 86, 46, 140, 12, 4.5, ["barrel_large", "crates_stacked", "box_stacked", "trunk_medium_A"], [Rect2(16, 84, 14, 8), Rect2(-8, 132, 16, 10), Rect2(42, 105, 6, 10)])
	_flags(w, Vector3(-18, 17, 100), Vector3(18, 17, 100))
	_flags(w, Vector3(-18, 17, 130), Vector3(18, 17, 130))
	for p in [Vector3(-4, 12, 90), Vector3(-40, 12, 92), Vector3(40, 12, 92), Vector3(-7, 12, 136), Vector3(7, 12, 136)]:
		w.brazier(p)
	w.enemy("moench", Vector3(-10, 12.1, 120), PI)
	w.enemy("moench", Vector3(26, 12.1, 118), -PI / 2)
	w.enemy("priest", Vector3(-30, 12.1, 118), PI / 2)
	w.enemy("spear", Vector3(-24, 12.1, 94), PI / 2)
	w.enemy("jaeger", Vector3(40, 12.1, 119), -PI / 2)
	w.npc("anselm", Vector3(34, 12, 90), -0.8)
	w.item("p_tropfen", Vector3(-42, 12, 119), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.chest("p_kammer", Vector3(-38, 12, 137), PI, "glut", 4, "Glutsteine x4")

	# ---- Sternwarte
	_flight(w, -4, 4, 140, 154, 12.0, 18.0)
	_terrace(w, -38, 154, 38, 194, 18.0, [[-4.0, 4.0]], [[-4.6, 4.6]])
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
	w.dungeon("table_long_decorated_A", o + Vector3(-3, 0, -5), 0.6, 0.6, 0.9)
	w.npc("astrid", Vector3(-17, 18, 172), PI / 2)
	for i in 12:
		var a = i * TAU / 12
		w.prop("pillar_broken" if i % 3 == 0 else "pillar", Vector3(18 + sin(a) * 11, 18, 174 + cos(a) * 11), 0.0, Vector3.ONE * 0.8, true)
	w.enemy("frostwaechter", Vector3(18, 18.1, 176), PI)
	w.chest("p_scherbe", Vector3(34, 18, 190), -PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.item("p_runes1", Vector3(-34, 18, 190), "runes", 5200, "Verlorene Seele (5200 Runen)")
	for p in [Vector3(-7, 18, 158), Vector3(7, 18, 158), Vector3(-7, 18, 190), Vector3(7, 18, 190)]:
		w.brazier(p, Color(0.7, 0.8, 1.0))
	_flags(w, Vector3(-6, 23, 160), Vector3(30, 22.5, 188))

	# ---- Gipfelarena der Sternwächter
	_gipfel_way(w)
	var c = Vector3(0, 24, 232)
	_flight(w, -4.6, 4.6, 194, 204, 18.0, 24.0)
	w.box(Vector3(0, -0.5, 232), Vector3(44, 45, 44), "rock_snow", Vector3.ZERO, false)
	w.box(Vector3(0, -0.5, 232), Vector3(44, 45, 44), "rock_snow", Vector3(0, PI / 4, 0), false)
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
	w.fog(Vector3(0, 24, 207), 8.6, "zwillinge", c + Vector3(0, 0.1, 9), c, 23.6)
	if G.flag("boss_zwillinge"):
		w.bonfire("p_zwillinge", c + Vector3(0, 0, 9), "Gipfel der Sternwächter")
	w.vista(Vector3(0, 0, 110), 210.0, 250.0, -40.0, "rock_snow", "rock_snow", 34, 50.0)
	w.make_weather("snow")
