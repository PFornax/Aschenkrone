class_name VorstadtOrte
# Von Hand gesetzte Orte der Gefallenen Vorstadt: Leuchtfeuer, Tore, Rätsel, Gegner, Szenen.
# Das Gelände darunter baut vorstadt.gd; o() liefert die Höhe dazu.

const WARM: = Color(1.0, 0.6, 0.28)

static func o(x: float, z: float, hoch: = 0.0) -> Vector3:
	return Vorstadt.ort(x, z, hoch)

static func setzen(w: World):
	_tor(w)
	_brunnen(w)
	_handwerker(w)
	_friedhof(w)
	_oberstadt(w)
	_schlucht(w)
	_glockenplatz(w)
	_markt(w)
	_kanal(w)
	_glockenhof(w)
	_gegner(w)


# ---------------------------------------------------------------- Kleine Szenen

static func _feuer(w: World, x: float, z: float, s: = 1.0, licht: = true):
	Fx.fire(w.deco, o(x, z, 0.1), s, Color(1.0, 0.45, 0.1), licht)

static func _rauch(w: World, p: Vector3, s: = 1.0):
	var q: = Fx.particles(Color(0.1, 0.095, 0.09, 0.32), 26, 4.2 * s, 9.0, false, "smoke.png")
	q.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	q.emission_sphere_radius = 0.7 * s
	q.gravity = Vector3(0.22, 0.5, 0.12)
	q.initial_velocity_min = 0.7
	q.initial_velocity_max = 1.4
	q.direction = Vector3.UP
	q.spread = 14
	q.preprocess = 9.0
	q.position = p
	w.add_child(q)

# Wagen, Kisten und Pfähle quer über der Gasse
static func _barrikade(w: World, x: float, z: float, yaw: float, weit: = 3.0):
	var b: = Basis(Vector3.UP, yaw)
	for k in [[-0.8, 0.0, "wagen"], [0.5, 0.3, "kiste"], [1.0, -0.4, "fass"]]:
		var p: Vector3 = b * Vector3(k[0] * weit, 0, k[1]) + Vector3(x, 0, z)
		match k[2]:
			"wagen": w.prop("cart_burnt", o(p.x, p.z), yaw + 1.2, Vector3.ONE, true)
			"kiste": w.dungeon("crates_stacked", o(p.x, p.z), yaw + 0.4, 0.8, 0.7)
			"fass": w.dungeon("barrel_small_stack", o(p.x, p.z), yaw, 0.8, 0.7)
	for i in 5:
		var p: = b * Vector3((i - 2) * weit * 0.42, 0, 0.9) + Vector3(x, 0, z)
		w.deco_box(o(p.x, p.z, 0.7), Vector3(0.13, 2.3, 0.13), "wood", Vector3(0.75, yaw, 0.12 * (i - 2)))

static func _elend(w: World, x: float, z: float, yaw: float, anim: = "Sitting_Idle", tracht: Array = Stage.FOLK, frau: = false):
	w.figure(o(x, z), yaw, tracht, anim, {}, "cloth", frau)

static func _graeber(w: World, x0: float, z0: float, x1: float, z1: float, n: int, yaw: float):
	var r: = RandomNumberGenerator.new()
	r.seed = hash([x0, z0, n])
	var orte: = []
	for i in n * 6:
		if orte.size() >= n:
			break
		var p: = Vector2(r.randf_range(x0, x1), r.randf_range(z0, z1))
		if Vorstadt.art(p.x, p.y) != Vorstadt.FREI or Vorstadt.abstand(p.x, p.y) < 1.2 or Vorstadt.in_schlucht(p.x, p.y, 2.0) or orte.any(func(q): return q.distance_to(p) < 2.1):
			continue
		orte.append(p)
		var q: = o(p.x, p.y, -0.12)
		var dreh: = yaw + r.randf_range(-0.25, 0.25)
		match i % 7:
			0, 1: w.hw(["grave_A", "grave_B"][i % 2], q, dreh, r.randf_range(0.8, 1.0), 0.4)
			2: w.hw("grave_A_destroyed", q, dreh, 0.9, 0.4)
			3: w.hw("gravestone", q, dreh, r.randf_range(0.8, 1.1), 0.35)
			_: w.prop("grave%d" % (i % 3), q, dreh, Vector3.ONE * r.randf_range(0.9, 1.25), true).rotation.z = r.randf_range(-0.16, 0.16)
		if i % 9 == 4:
			w.prop("candle_cluster", o(p.x + 0.5, p.y + 0.6), 0.0, Vector3.ONE * 0.6)

static func _zaun(w: World, pts: Array, kaputt: = 0.25):
	var r: = RandomNumberGenerator.new()
	r.seed = hash(pts)
	for k in pts.size() - 1:
		var a: = Vector2(pts[k][0], pts[k][1])
		var b: = Vector2(pts[k + 1][0], pts[k + 1][1])
		var n: = maxi(1, roundi(a.distance_to(b) / 3.6))
		var yaw: = -atan2(b.y - a.y, b.x - a.x)
		for i in n:
			var p: = a.lerp(b, (i + 0.5) / n)
			var weg: = r.randf() < kaputt
			w.hw("fence_broken" if weg else "fence", o(p.x, p.y, -0.1), yaw, 0.9)
			if not weg:
				w.box(o(p.x, p.y, 0.7), Vector3(3.4, 1.6, 0.25), "wood", Vector3(0, yaw, 0), true, false)
			w.hw("fence_pillar", o(a.lerp(b, float(i) / n).x, a.lerp(b, float(i) / n).y, -0.1), yaw, 0.9, 0.3)


# Geheimkammer mit geschlossener Vorderwand links und rechts der Scheinwand
static func _kammer(w: World, id: String, x0: float, z0: float, x1: float, z1: float, y: float, auf: String, luecke: Array, mat: String, boden: String):
	Geheim._kammer(w, id, x0, z0, x1, z1, y, auf, luecke, mat, boden)
	if auf == "w":
		w.wall(Vector2(x0, z0), Vector2(x0, luecke[0]), y, 4.6, mat)
		w.wall(Vector2(x0, luecke[1]), Vector2(x0, z1), y, 4.6, mat)
	else:
		w.wall(Vector2(x0, z0), Vector2(luecke[0], z0), y, 4.6, mat)
		w.wall(Vector2(luecke[1], z0), Vector2(x1, z0), y, 4.6, mat)


# ---------------------------------------------------------------- Zerfallenes Tor

static func _tor(w: World):
	w.spawn("v_start", o(0, -2.5, 0.1), 0.0)
	w.bonfire("v_tor", o(-4.4, 1.5), "Zerfallenes Tor")
	w.brazier(o(5.0, 4.6))
	# Stadtmauer mit dem alten Tor quer über der Straße
	Vorstadt.mauer(w, [[-8.0, -6.5], [-9.0, 2.0], [-13.0, 11.0]], 6.0, "brick_dark", 0.2, 1.1)
	Vorstadt.mauer(w, [[8.0, -6.5], [9.5, 2.0], [14.0, 11.0]], 6.0, "brick_dark", 0.2, 1.1)
	# Torbogen; das Fallgitter hängt halb oben fest
	var ty: = Vorstadt.feld(1.0, 11.5)
	for i in 7:
		var a: = (i - 3) * 0.42
		w.deco_box(Vector3(1.0 + sin(a) * 3.3, ty + 3.4 + cos(a) * 1.9, 11.5), Vector3(1.75, 0.95, 1.5), "stone_dark", Vector3(0, 0, -a * 0.72))
	w.box(Vector3(1.0, ty + 6.9, 11.5), Vector3(8.9, 2.4, 1.3), "brick_dark")
	for i in 5:
		w.deco_box(Vector3(-2.6 + i * 1.8, ty + 8.5, 11.5), Vector3(0.95, 0.9, 1.5), "brick_dark", Vector3(0, 0, 0.03 * (i - 2)))
	w.prop("portcullis", Vector3(1.0, ty + 3.3, 11.6), 0.0, Vector3(1.4, 0.75, 1.0)).rotation.z = 0.05
	for s in [-1.0, 1.0]:
		w.box(o(1.0 + s * 3.75, 11.5, 3.5), Vector3(1.4, 9.0, 1.7), "brick_dark", Vector3.ZERO, true, false)
		w.torch(o(1.0 + s * 3.4, 10.2, 3.0))
	Vorstadt.mauer(w, [[-3.6, 11.5], [-14, 11.5], [-30, 13]], 7.0, "brick_dark", 0.25, 1.4)
	Vorstadt.mauer(w, [[5.6, 11.5], [16, 11.5], [32, 13]], 7.0, "brick_dark", 0.25, 1.4)
	w.banner(o(-6.5, 10.6, 4.6), PI, "banner_patternA_red", 1.0)
	w.banner(o(8.5, 10.6, 4.6), PI, "banner_patternA_red", 1.0)
	# Hier endete die Flucht: Karren, Koffer, Bündel
	w.plant("v_karren_kaputt", o(4.2, 7.0), 1.0, 2.2, 0.8)
	w.plant("saecke", o(5.6, 7.6), 0.8, 0.4)
	for k in [["trunk_medium_A", 2.9, 5.6, 0.7], ["trunk_medium_A", -2.6, 8.4, 2.1], ["box_small", 3.4, 8.8, 0.2], ["chair", -3.2, 7.2, 1.9], ["stool", 1.6, 3.8, 0.0]]:
		w.dungeon(k[0], o(k[1], k[2]), k[3], 0.75)
	w.prop("toy_horse", o(-1.9, 7.6, 0.02), 0.8, Vector3.ONE * 1.4)
	w.prop("bone_pile", o(-6.6, 7.2), 0.5, Vector3.ONE * 0.8)
	_barrikade(w, 9.6, 41.0, 0.15, 1.6)
	# Gehenkte Mahnung über der ersten Kreuzung
	w.prop("hanging_cage", o(-1.6, 33.2), 0.6, Vector3.ONE, false)
	w.item("v_knives", o(-11.0, 39.2), "knives", 8, "Wurfmesser x8")
	w.item("v_glut1", o(11.0, 45.0), "glut", 1, "Glutstein")
	_elend(w, 4.9, 27.2, -PI / 2 - 0.2)


# ---------------------------------------------------------------- Brunnenplatz

static func _brunnen(w: World):
	w.prop("fountain", o(-8, 95), 0.0, Vector3.ONE * 1.15, true)
	w.prop("statue_knight", o(-8, 95, 1.35), PI, Vector3.ONE)
	for k in [[-15.0, 88.0, 0.8], [1.0, 103.0, -2.3]]:
		w.stall(o(k[0], k[1]), k[2], "cloth_red" if k[2] > 0 else "leather")
	w.prop("pyre", o(-17.5, 102.0), 0.3, Vector3.ONE, true)
	w.prop("bone_pile", o(-15.9, 103.4), 0.3)
	w.bench(o(-3.5, 90.0), 0.9)
	w.bench(o(-12.6, 99.0), 2.4)
	w.brazier(o(-1.0, 87.0))
	w.brazier(o(-12.0, 107.6))
	for a in 7:
		var p: = Vector3(-8, 0, 95) + Vector3(sin(a * 0.9), 0, cos(a * 0.9)) * 4.1
		w.prop("candle_cluster", o(p.x, p.z), a, Vector3.ONE * 0.7)
	w.glow(o(-8, 90.8, 1.0), WARM, 1.2, 7.0)
	w.prop("cart_burnt", o(-1.8, 97.5), 2.4, Vector3.ONE, true)
	w.plant("v_stadt_baum2", o(-19.5, 91.0, -0.1), 0.9, 1.0, 0.35)
	_elend(w, -10.6, 91.3, 0.6)
	_elend(w, -5.2, 98.9, 3.6, "Fixing_Kneeling", Stage.NUN, true)
	w.tablet(o(-4.8, 109.5), PI, "Befehl der Torwache", ["Die Zugbrücke bleibt oben, solange die Sonne steht.", "Die Winde ist am Nordufer. Wer hinüber muss, nimmt den Weg durch die Oberstadt im Osten und dort den Holzsteg."])


# ---------------------------------------------------------------- Handwerkergasse und Hohlweg

static func _handwerker(w: World):
	w.prop("fountain", o(-50, 50), 0.0, Vector3.ONE * 0.6, true)
	w.prop("anvil", o(-44.5, 41.5), 0.6, Vector3.ONE, true)
	w.prop("burnt_beam", o(-46.4, 57.5), 0.6)
	w.stall(o(-58.5, 42.5), 0.9, "leather")
	w.stall(o(-43.0, 55.0), -2.2, "cloth_red")
	w.plant("v_karren", o(-55.5, 56.0), 1.0, 0.6, 0.9)
	w.plant("v_ballen", o(-57.3, 54.2), 0.8, 0.2, 0.6)
	w.plant("saecke", o(-53.8, 57.2), 0.9, 1.4)
	_feuer(w, -47.6, 46.4, 0.8)
	for i in 8:
		var a: = i * TAU / 8
		w.plant("v_stein2", o(-47.6 + sin(a) * 0.8, 46.4 + cos(a) * 0.8), 0.8)
	w.dungeon("stool", o(-46.0, 45.6), 0.3, 0.75)
	_elend(w, -48.9, 47.7, 2.2)
	# Konrads Grabstelle am Rand des Hofs
	for i in 6:
		w.hw(["grave_A", "grave_B", "gravestone"][i % 3], o(-62.5 + (i % 2) * 2.3, 44.5 + (i / 2) * 2.6, -0.05), PI / 2 + 0.15 * (i % 3 - 1), 0.85, 0.35)
	w.hw("coffin", o(-57.6, 49.4), 0.4, 1.0, 0.8)
	w.hw("lantern_standing", o(-60.0, 52.4), 0.0, 1.2, 0.3)
	w.glow(o(-60.0, 52.4, 1.8), WARM, 1.5, 8.0)
	w.npc("konrad", o(-58.4, 46.8), PI / 2)
	w.plant("v_stadt_baum1", o(-63.6, 53.4, -0.1), 0.9, 0.6, 0.35)
	w.item("v_runes3", o(-40.8, 48.6), "runes", 800, "Verlorene Seele (800 Runen)")
	w.item("v_glut4", o(-60.6, 41.0), "glut", 1, "Glutstein")
	# Galgenbaum am Hohlweg
	Areas2._wheel(w, o(-79.0, 71.5), 0.5)
	w.prop("skull_pile", o(-77.6, 73.2), 0.3, Vector3.ONE * 0.8)
	_rauch(w, o(-30, 30, 4.0), 1.0)


# ---------------------------------------------------------------- Friedhofshügel mit Kirche

static func kirche() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-93, Vorstadt.feld(-93, 104) + 0.12, 104))

static func _friedhof(w: World):
	var k: = kirche()
	w.kulisse(Vorstadt.KIRCHE, k)
	w.glow(k * Vector3(0, 3.6, -9), Color(1.0, 0.62, 0.32), 2.4, 14.0)
	for z in [7.5, -3.0]:
		w.glow(k * Vector3(0, 10.4, z), Color(1.0, 0.58, 0.3), 3.2, 20.0)
	w.brazier(o(-73.5, 98.6))
	w.brazier(o(-73.5, 109.4))
	_graeber(w, -72, 78, -24, 102, 34, PI / 2)
	_graeber(w, -72, 110, -30, 126, 30, PI / 2)
	_zaun(w, [[-30, 106], [-32, 118], [-44, 127]])
	_zaun(w, [[-28, 92], [-38, 86], [-54, 80]], 0.35)
	w.hw("arch_gate", o(-31.5, 101.2), atan2(-14.0, 5.0), 1.15)
	w.hw("crypt", o(-48.0, 92.0, -0.1), 0.1, 0.62, 0.0)
	w.box(o(-48.0, 92.0, 1.5), Vector3(3.8, 3.4, 3.8), "stone", Vector3(0, 0.1, 0), true, false)
	w.hw("shrine_candles", o(-66.5, 111.5), PI / 2 + 0.4, 1.1, 0.5)
	w.glow(o(-65.6, 111.0, 1.2), WARM, 1.3, 6.0)
	for p in [[-40.0, 97.0], [-57.0, 101.0], [-52.0, 116.0], [-70.0, 118.0], [-36.0, 112.0]]:
		w.plant("v_stadt_baum%d" % (1 + absi(int(p[0])) % 3), o(p[0], p[1], -0.15), 1.05, p[0], 0.35)
	# Offene Gräber: die Ghule graben von unten
	for i in 3:
		var p: = Vector2(-56.5 + i * 3.4, 122.0 - i * 0.8)
		var y: = o(p.x, p.y)
		w.deco_box(y - Vector3(0, 0.12, 0), Vector3(1.2, 0.5, 2.3), "ground")
		w.plant("v_stein3", y + Vector3(1.2, -0.2, 0.2), 0.7, i)
		w.hw("gravestone", y + Vector3(0, 0, 1.7), PI, 0.9, 0.3)
		w.enemy("ghoul", y + Vector3(0, 0.15, 0), PI)
	w.hw("coffin", o(-54.0, 118.6), 1.3, 1.0, 0.8)
	w.item("v_grabfund", o(-55.4, 118.8), "runes", 1200, "Verlorene Seele (1200 Runen)")
	w.tablet(o(-58.6, 117.0), PI / 2, "Schaufel des Totengräbers", ["»Ich habe sie dreimal zugeschüttet. Sie graben von unten.«"])
	w.item("v_runes1", o(-34.0, 122.0), "runes", 600, "Verlorene Seele (600 Runen)")
	w.item("v_glut2", o(-50.5, 83.5), "glut", 1, "Glutstein")
	w.chest("v_scherbe", k * Vector3(5.2, 0.05, -7.0), PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	_elend(w, k.origin.x + 5.0, 101.6, -PI / 2, "Fixing_Kneeling", Stage.NUN, true)
	# Miras Gruft hinter der Scheinwand
	var y: = Vorstadt.feld(-50.0, 118.5)
	_kammer(w, "v_secret", -49, 113, -37, 124, y, "w", [116.5, 120.5], "brick_dark", "cobble")
	Areas._lost(w, "mira", Vector3(-41, y, 118.5), -PI / 2, ["helm_hood", "chest_leather", "belt_leather", "skirt_blue", "arm_upper_cloth", "vambrace_leather", "boot_leather", "cape_short"], "Sitting_Idle", true)
	w.dungeon("candle_triple", Vector3(-39, y, 115), 0, 0.7)
	w.dungeon("shelf_large", Vector3(-38, y + 1.2, 121), -PI / 2, 0.6)
	w.prop("sarcophagus", Vector3(-45.5, y, 114.8), PI / 2, Vector3.ONE, true)
	w.chest("v_ring", Vector3(-41, y, 114.4), 0.0, "ring", "windring", "Windfeder (Talisman)")
	w.torch(Vector3(-43, y + 2.2, 123.2), Color(0.4, 0.7, 1.0))


# ---------------------------------------------------------------- Oberstadt am Hang

static func _oberstadt(w: World):
	# Große Treppe vom Brunnenplatz
	w.stairs(Vector3(7.2, Vorstadt.feld(6.5, 95) + 0.05, 95), Vector3(23.8, Vorstadt.feld(24.5, 95) + 0.06, 95), 6.0)
	Vorstadt.mauer(w, [[8.5, 91.3], [24.0, 91.3]], 1.6, "brick", 0.35, 0.6)
	Vorstadt.mauer(w, [[8.5, 98.7], [24.0, 98.7]], 1.6, "brick", 0.35, 0.6)
	w.hint(o(2, 112), 8.0, "Die Zugbrücke ist hochgezogen. Suche einen anderen Weg: Die Treppe im Osten führt in die Oberstadt.")
	w.prop("statue_angel", o(50, 101.5), PI, Vector3.ONE * 1.1, true)
	w.brazier(o(45.0, 104.5))
	w.stall(o(55.6, 95.8), -1.2, "cloth_blue")
	w.plant("v_karren", o(44.4, 96.0), 1.0, 1.9, 0.9)
	_barrikade(w, 52.4, 119.0, 0.5, 1.4)
	w.chest("v_shield", o(41.8, 67.4), -PI / 2, "shield", "wood", "Eichenschild")
	w.item("v_glut3", o(47.0, 84.0), "glut", 1, "Glutstein")
	w.item("v_dachfund", o(54.6, 106.6), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	# Nadelpfad: Aussichtsfelsen der Klagenden
	Verstecke._tote(w, o(82.5, 123.0), 2.0)
	w.dungeon("candle_triple", o(77.0, 124.0), 0.0, 0.7)
	w.prop("breaking_wheel" if Lib.props.has("breaking_wheel") else "breaking", o(83.5, 118.5), 0.8)
	w.glow(o(80.5, 122.0, 1.6), WARM, 1.3, 7.0)
	_rauch(w, o(36, 84, 6.0), 1.2)


# ---------------------------------------------------------------- Schlucht, Brücken

static func _schlucht(w: World):
	var yb: = Vorstadt.feld(0, 146) + 0.08
	w.drawbridge("v_zug", Vector3(0, yb, 146.4), Vector3(0, yb, 127.6), 7.4, ["v_brucke", "v_glocke"])
	# Auffahrten, damit niemand an der Bohlenkante hängen bleibt
	for k in [[127.3, yb, 121.6], [146.6, yb, 150.6]]:
		var oben: = Vector3(0, k[1] + 0.01, k[0])
		var unten: = Vector3(0, Vorstadt.feld(0, k[2]) - 0.02, k[2])
		var d: = unten - oben
		var neig: = Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, -atan2(d.y, absf(d.z)))
		w.box((oben + unten) / 2.0 - neig.y * 0.3, Vector3(6.9, 0.6, d.length() + 0.1), "cobble", neig.get_euler())
	w.lever("v_zug", o(3.1, 151.0), "Die Zugbrücke kracht herab. Der Weg zum Glutmal ist offen.", "Zugbrücke herablassen", "winde", ["v_brucke", "v_glocke"])
	for s in [-1.0, 1.0]:
		for z in [126.8, 147.2]:
			var y: = Vorstadt.feld(s * 5.0, z)
			w.box(Vector3(s * 5.0, y + 1.5, z), Vector3(1.7, 11.0, 1.7), "brick_dark")
			w.deco_box(Vector3(s * 5.0, y + 7.15, z), Vector3(2.2, 0.4, 2.2), "stone_dark")
			w.torch(Vector3(s * 5.0, y + 3.2, z + (-1.1 if z < 137 else 1.1)))
	Vorstadt.mauer(w, [[-6.2, 127.0], [-16, 126.4], [-28, 125.0]], 1.5, "brick_dark", 0.4, 0.7)
	Vorstadt.mauer(w, [[6.2, 127.0], [16, 126.4], [28, 125.0]], 1.5, "brick_dark", 0.4, 0.7)
	# Holzsteg der Oberstadt und Friedhofssteg
	Vorstadt.steg(w, Vector3(57, Vorstadt.feld(57, 127.4) + 0.12, 127.4), Vector3(57, Vorstadt.feld(57, 146.8) + 0.12, 146.8), 3.2)
	Vorstadt.steg(w, Vector3(-62, Vorstadt.feld(-62, 127.2) + 0.12, 127.2), Vector3(-62, Vorstadt.feld(-62, 147.0) + 0.12, 147.0), 2.8)
	# Friedhofsgitter: nur von der Marktseite zu öffnen
	w.barrier("v_gitter", Vector3(-63.0, Vorstadt.feld(-63, 154), 154), 0.0, 5.4, 4.2, "gitter", ["v_brucke", "v_glocke"])
	Vorstadt.mauer(w, [[-65.7, 154], [-67.6, 149.5], [-68.0, 143.6]], 5.0, "brick_dark", 0.0, 0.9)
	Vorstadt.mauer(w, [[-60.3, 154], [-57.0, 149.5], [-56.4, 143.6]], 5.0, "brick_dark", 0.0, 0.9)
	w.lever("v_gitter", o(-67.6, 157.4), "Das Friedhofsgitter fährt in den Boden. Ein kurzer Weg zurück.", "Hebel ziehen", "hebel", ["v_brucke", "v_glocke"])


# ---------------------------------------------------------------- Glockenplatz

static func _glockenplatz(w: World):
	w.bonfire("v_brucke", o(-7.5, 163.5), "Glockenplatz")
	w.npc("agathe", o(-11.2, 168.5), PI / 2)
	w.prop("bell", o(6.0, 172.0, -0.15), 0.4, Vector3.ONE * 1.2, true)
	w.prop("rubble", o(8.2, 174.4), 1.0, Vector3.ONE * 1.1)
	w.prop("burnt_beam", o(4.0, 175.4), 2.0)
	w.brazier(o(-4.6, 184.0))
	w.brazier(o(4.6, 184.0))
	w.bench(o(-12.0, 173.5), PI / 2)
	w.prop("gallows", o(10.5, 163.0), -0.7, Vector3.ONE, true)
	w.plant("v_stadt_baum1", o(-12.4, 178.6, -0.1), 1.0, 2.0, 0.35)
	_elend(w, -9.6, 161.8, 0.8)
	# Eingestürzter Glockenstuhl, Särge und Kerzen der letzten Andacht
	for k in [[8.6, 170.0, 0.5, 0.9], [9.4, 172.8, -0.6, 0.7], [6.6, 174.6, 1.4, 1.1]]:
		w.deco_box(o(k[0], k[1], 0.7), Vector3(0.34, 0.34, 5.2), "wood", Vector3(0.22 * k[3], k[2], 0.1))
	for i in 5:
		w.prop("rubble", o(7.0 + sin(i * 2.0) * 3.0, 172.4 + cos(i * 2.4) * 2.6, -0.1), i, Vector3.ONE * (0.6 + 0.15 * i))
	for i in 4:
		w.hw("coffin", o(-13.6 + (i % 2) * 2.0, 174.6 + (i / 2) * 3.0), 0.12 * (i - 1), 0.95, 0.7)
		w.prop("candle_cluster", o(-12.6 + (i % 2) * 2.0, 176.0 + (i / 2) * 3.0), i, Vector3.ONE * 0.7)
	w.glow(o(-12.4, 176.0, 0.9), WARM, 1.4, 7.0)
	_elend(w, -10.4, 178.4, -2.4, "Fixing_Kneeling", Stage.NUN, true)
	w.stall(o(12.4, 180.0), -2.2, "leather")
	w.prop("cart_burnt", o(-3.8, 177.2), 0.7, Vector3.ONE, true)
	w.prop("pyre", o(11.8, 170.0), 0.9, Vector3.ONE * 0.9, true)
	_rauch(w, o(11.8, 170.0, 2.0), 0.9)
	# Kurzer Weg zurück: Gitter zum Abstieg aus der Oberstadt
	var y: = Vorstadt.feld(24, 173.6)
	w.gate_and_lever("v_short", Vector3(24, y, 173.6), PI / 2, o(28.4, 175.9))
	Vorstadt.mauer(w, [[24, 175.8], [24, 183], [27, 192]], 5.4, "brick", 0.0, 0.9)
	Vorstadt.mauer(w, [[24, 171.4], [24, 163], [27, 148]], 5.4, "brick", 0.0, 0.9)
	# Gitter zum Markt
	y = Vorstadt.feld(-22, 171)
	w.gate_and_lever("v_short2", Vector3(-22, y, 171), PI / 2, o(-17.6, 173.0))
	Vorstadt.mauer(w, [[-22, 173.2], [-22, 182], [-25, 192]], 5.4, "brick", 0.0, 0.9)
	Vorstadt.mauer(w, [[-22, 168.8], [-22, 160], [-25, 148]], 5.4, "brick", 0.0, 0.9)
	# Glockentor
	w.barrier("v_glocke_tor", Vector3(0, Vorstadt.feld(0, 190), 190), 0.0, 8.0, 7.0, "gitter", ["v_glocke"])
	Vorstadt.mauer(w, [[-4.1, 190], [-14, 190], [-32, 191]], 8.0, "brick_dark", 0.0, 1.6)
	Vorstadt.mauer(w, [[4.1, 190], [14, 190], [32, 191]], 8.0, "brick_dark", 0.0, 1.6)
	for s in [-1.0, 1.0]:
		w.banner(o(s * 6.5, 189.0, 5.0), PI, "banner_patternA_red", 1.3)
	w.locked_hint("v_glocke_tor", o(0, 188.8), "Glockentor untersuchen", "Das Glockentor ist herabgelassen. Seine Winde steht im Marktviertel, westlich vom Glockenplatz.", ["v_glocke"])
	w.hint(o(0, 183), 6.0, "Das Glockentor ist zu. Irgendwo im Marktviertel muss seine Winde sein.")
	w.item("v_runes2", o(-3.2, 153.0), "runes", 900, "Verlorene Seele (900 Runen)")


# ---------------------------------------------------------------- Markt

static func _markt(w: World):
	w.prop("fountain", o(-65, 181), 0.0, Vector3.ONE, true)
	w.prop("statue_angel", o(-65, 181, 1.2), PI, Vector3.ONE * 0.8)
	for k in [[-56.0, 172.0, 0.6], [-74.0, 172.5, -0.6], [-54.5, 190.0, 2.4], [-75.0, 188.0, -2.4], [-66.0, 167.0, 0.0]]:
		w.stall(o(k[0], k[1]), k[2], ["cloth_red", "cloth_blue", "leather"][absi(int(k[0])) % 3])
	w.prop("gallows", o(-59.0, 184.5), -0.8, Vector3.ONE, true)
	w.prop("pyre", o(-71.5, 192.5), 0.4, Vector3.ONE, true)
	_feuer(w, -71.5, 192.5, 1.6)
	w.prop("pyre", o(-68.5, 195.5), 1.7, Vector3.ONE * 0.8, true)
	_rauch(w, o(-71.5, 192.5, 3.0), 1.3)
	w.prop("bone_pile", o(-69.4, 191.4), 0.5)
	for p in [[-72.0, 176.0, 0.6], [-60.5, 176.4, 2.2]]:
		w.prop("cart_burnt", o(p[0], p[1]), p[2], Vector3.ONE * 0.95, true)
	w.prop("hanging_cage", o(-50.8, 183.0), 0.0)
	w.brazier(o(-55.0, 179.5))
	w.brazier(o(-78.0, 180.5))
	w.lever("v_glocke_tor", o(-79.6, 190.6), "Fern am Glockenhof fährt rasselnd das Glockentor in den Boden.", "Winde des Glockentors drehen", "winde", ["v_glocke"])
	w.item("v_tropfen", o(-50.4, 191.8), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.item("v_knives2", o(-60.0, 196.0), "knives", 6, "Wurfmesser x6")
	_elend(w, -62.0, 185.2, 2.6)
	_elend(w, -76.6, 176.0, 1.4, "Fixing_Kneeling")
	# Kammer des Henkers hinter der Scheinwand
	var y: = Vorstadt.feld(-80, 197.5)
	_kammer(w, "v_waffe_henker", -86, 199, -74, 209, y, "s", [-82.0, -78.0], "brick_dark", "cobble")
	w.deco_box(Vector3(-80, y + 0.35, 206.8), Vector3(0.9, 0.7, 0.9), "wood", Vector3(0, 0.4, 0))
	w.prop("w_axe", Vector3(-80, y + 0.75, 206.8), 0.3)
	Verstecke._tote(w, Vector3(-84, y, 203), 1.4)
	Areas2._candles(w, Vector3(-75.4, y, 207.4), 1.1)
	w.dungeon("candle_triple", Vector3(-76.8, y, 198.2), 0.3, 0.6)
	w.hw("skull", Vector3(-83.0, y + 0.05, 198.0), 1.2, 0.45, 0.0, Color(0.6, 0.55, 0.45))
	w.glow(Vector3(-80, y + 1.0, 197.6), Color(1.0, 0.45, 0.2), 0.7, 4.0)


# ---------------------------------------------------------------- Kanalviertel

static func _kanal(w: World):
	# Wasser mit Kaimauern; stürzt im Süden in die Schlucht
	w.water(100, 146.5, 126, 250, Vorstadt.WASSER, Color(0.035, 0.05, 0.05), Vector2(0.02, -0.16))
	var pkt: = Vorstadt.strecke(Vorstadt.KANAL, 2.0)
	for i in pkt.size() - 1:
		var a: Vector3 = pkt[i][0]
		var b: Vector3 = pkt[i + 1][0]
		if a.z < 146.0:
			continue
		var r: Vector3 = pkt[i][1]
		w.box((a + b) / 2.0 * Vector3(1, 0, 1) + Vector3(0, Vorstadt.BETT_HOEHE - 0.5, 0), Vector3(Vorstadt.KANAL_BREITE + 1.2, 1.0, a.distance_to(b) + 0.5), "ground", Vector3(0, atan2(r.x, r.z), 0))
		for s in [-1.0, 1.0]:
			var p: Vector3 = (a + b) / 2.0 + Vector3(r.z, 0, -r.x) * s * (Vorstadt.KANAL_BREITE / 2.0 + 0.4)
			var y: = Vorstadt.feld(p.x, p.z) + 0.1
			var yaw: = atan2(r.x, r.z)
			w.box(Vector3(p.x, y - 2.0, p.z), Vector3(0.8, 4.0, a.distance_to(b) + 0.15), "stone_dark", Vector3(0, yaw, 0))
			w.deco_box(Vector3(p.x, y + 0.08, p.z), Vector3(1.0, 0.26, a.distance_to(b) - 0.06), "stone_dark", Vector3(0, yaw + sin(i * 2.0) * 0.02, 0))
		if i % 3 == 0:
			w.plant("v_schilf_tot%d" % (1 + i % 3), Vector3(a.x, -0.75, a.z) + Vector3(r.z, 0, -r.x) * (3.6 if i % 2 else -3.6), 0.9)
	# Stiegen ins Wasser
	for z in [192.0, 226.0]:
		for s in [-1.0, 1.0]:
			var m: = kanal_x(z)
			w.stairs(Vector3(m + s * 3.95, -0.85, z), Vector3(m + s * 3.95, Vorstadt.feld(m + s * 5.0, z + 5.5) + 0.1, z + 5.5), 1.5, "stone_dark")
	for z in [176.0, 216.0]:
		var m: = kanal_x(z)
		Vorstadt.steg(w, Vector3(m - 5.4, Vorstadt.feld(m - 5.4, z) + 0.25, z), Vector3(m + 5.4, Vorstadt.feld(m + 5.4, z) + 0.25, z), 3.0)
	w.prop("statue_knight", o(92.0, 189.5), 0.9, Vector3.ONE * 1.1, true)
	w.stall(o(91.0, 181.0), 0.8, "leather")
	w.prop("cart_burnt", o(98.5, 191.0), 2.0, Vector3.ONE, true)
	w.brazier(o(98.0, 180.4))
	w.plant("v_karren_kaputt", o(107.6, 212.0), 1.0, 0.4, 0.8)
	_barrikade(w, 121.8, 196.0, 0.1, 1.5)
	# Alte Kanalwarte am Ende des Ostkais
	Vorstadt.mauer(w, [[125.0, 249.0], [132.0, 250.6], [138.0, 246.0], [138.6, 239.0]], 2.4, "brick", 0.4, 0.8)
	w.chest("v_scherbe2", o(133.6, 246.0), PI + 0.5, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.torch(o(132.0, 249.6, 2.2))
	w.prop("wreck_siege", o(129.0, 240.0), 0.7, Vector3.ONE * 0.8, true)
	# Schmugglerkeller
	var y: = Vorstadt.feld(134.5, 184)
	_kammer(w, "v_geheim_schmuggler", 136, 178, 148, 190, y, "w", [182.0, 186.0], "brick_dark", "cobble")
	for k in [["crates_stacked", 146.0, 179.8], ["barrel_small_stack", 146.2, 188.2], ["box_stacked", 138.4, 188.6], ["keg", 138.4, 179.6]]:
		w.dungeon(k[0], Vector3(k[1], y, k[2]), k[1], 0.7, 0.55)
	w.chest("v_schmuggel", Vector3(146, y, 184), -PI / 2, "glut", 3, "Glutsteine x3")
	Geheim._kerzen(w, Vector3(143, y, 187.0))
	w.tablet(Vector3(141.5, y, 179.6), 0.0, "Frachtliste", ["Zwölf Fässer Lampenöl, drei Kisten Glutstein, ein Kind (bezahlt).", "Darunter, durchgestrichen: »Das Kind will zurück. Es sagt, die Glocke ruft.«"])
	w.item("v_runes4", o(120.0, 228.0), "runes", 1400, "Verlorene Seele (1400 Runen)")
	w.item("v_glut5", o(103.0, 161.5), "glut", 2, "Glutsteine x2")
	_rauch(w, o(88, 200, 6.0), 1.2)
	_elend(w, 89.0, 185.0, 1.2)

static var _kx: = PackedFloat32Array()

static func kanal_x(z: float) -> float:
	var i: = clampi(roundi(z), 100, 299) - 100
	if _kx.is_empty():
		for k in 200:
			_kx.append(_kanal_mitte(100.0 + k))
	return _kx[i]

static func _kanal_mitte(z: float) -> float:
	var best: = 0.0
	var d: = 99.0
	for e in Vorstadt.strecke(Vorstadt.KANAL, 1.0):
		if absf(e[0].z - z) < d:
			d = absf(e[0].z - z)
			best = e[0].x
	return best


# ---------------------------------------------------------------- Glockenhof

static func _glockenhof(w: World):
	var c: = Vorstadt.ARENA
	w.arena(c, 24.0, 192.0, {"mat": "brick_dark", "floor": "cobble", "h": 13.0, "deco": "pillar"})
	for a in [0.9, 2.2, -0.9, -2.2]:
		w.brazier(c + Vector3(sin(a), 0, cos(a)) * 21.5)
	w.prop("spire_big", c + Vector3(0, -2, 38), 0.0, Vector3.ONE * 1.5)
	w.prop("bell", c + Vector3(0, 13, 32), 0.0, Vector3.ONE * 2.6)
	w.prop("bell", c + Vector3(-8, 0, 16), 0.4, Vector3.ONE * 1.1, true)
	w.prop("bell", c + Vector3(17, -0.6, 6), 1.4, Vector3.ONE * 0.7, true)
	for i in 30:
		var a: = w.rf(0, TAU)
		w.prop("rubble", c + Vector3(sin(a), 0, cos(a)) * w.rf(14, 22), w.rf(0, TAU), Vector3.ONE * w.rf(0.3, 0.8))
	w.fog(c + Vector3(0, 0, -26.4), 7.6, "glocke", c + Vector3(0, 0.1, 9), c, 23.6)
	if G.flag("boss_glocke"):
		w.bonfire("v_glocke", c + Vector3(0, 0, 9), "Verstummter Glockenhof")


# ---------------------------------------------------------------- Gegner: [Art, x, z, Blickrichtung in Grad]

const GEGNER: = [
	["hollow", 2.6, 21, 180], ["hollow", 6.6, 31, 200], ["dog", -4.0, 38, 90], ["hollow", 9.6, 47, 180], ["spear", 5.0, 60, 180], ["hollow", -3.0, 78, 170],
	["hollow", -14, 95, 90], ["hollow", -2, 100, 200], ["archer", 0.5, 121, 180], ["knight", -10, 103, 160],
	["hollow", -18, 37, 90], ["archer", -34, 38, 90], ["hollow", -46, 52, 90], ["dog", -54, 44, 90], ["assassin", -66, 61, 60], ["burned", -76, 77, 90],
	["hollow", -36, 103, 90], ["dog", -48, 104, 90], ["dog", -55, 112, 90], ["penitent", -69, 100, 90], ["cultist", -79, 104, 90], ["penitent", -84, 104, 90], ["archer", -62, 116, 160],
	["spear", 32, 93, 270], ["assassin", 51, 95, 240], ["archer", 57, 118, 180], ["penitent", 69, 117, 270], ["wraith", 40, 67, 200], ["hollow", 48, 90, 180],
	["spear", 55, 157, 0], ["hollow", 46, 167, 45], ["assassin", 36, 175, 90],
	["knight", 0, 151, 180], ["hollow", 6, 167, 200], ["spear", 9, 178, 220],
	["hollow", -31, 172, 90], ["dog", -45, 176, 90], ["henker", -66, 188, 160], ["hollow", -58, 175, 90], ["spear", -76, 183, 90], ["cultist", -71, 196, 180], ["archer", -64, 160, 0],
	["hollow", 70, 169, 270], ["dog", 84, 178, 270], ["hollow", 96, 189, 230], ["knight", 106, 202, 180], ["assassin", 103, 226, 180], ["hollow", 104, 168, 0], ["archer", 120, 178, 270], ["spear", 124, 204, 270], ["ghoul", 122, 216, 200], ["brute", 129, 243, 200]]

static func _gegner(w: World):
	for g in GEGNER:
		w.enemy(g[0], o(g[1], g[2], 0.15), deg_to_rad(g[3]))
