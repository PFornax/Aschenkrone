class_name Geheim
# Zusätzliche Verstecke, Hinterhalte und kleine Geschichten je Gebiet.
# Alle ids sind neu; die Wandlücken dazu stehen in den Gebietsdateien.


static func add(w: World):
	match w.area:
		"vorstadt": _vorstadt(w)
		"gruft": _gruft(w)
		"mond": _mond(w)
		"sturm": _sturm(w)
		"wald": _wald(w)
		"gipfel": _gipfel(w)


# Kleine Kammer hinter einer Scheinwand. auf = Seite der Öffnung ("w","e","s","n"),
# luecke = [von, bis] entlang dieser Seite.
static func _kammer(w: World, id: String, x0: float, z0: float, x1: float, z1: float, y: float, auf: String, luecke: Array, mat: String, boden: String, h: = 4.6, tarn: = 4.6):
	w.floor_(x0, z0, x1, z1, y, boden, 1.5)
	w.box(Vector3((x0 + x1) / 2.0, y - 14.0, (z0 + z1) / 2.0), Vector3(x1 - x0 - 0.3, 25, z1 - z0 - 0.3), "rock_dark", Vector3.ZERO, false)
	if auf != "s":
		w.wall(Vector2(x0, z0), Vector2(x1, z0), y, h, mat)
	if auf != "n":
		w.wall(Vector2(x0, z1), Vector2(x1, z1), y, h, mat)
	if auf != "w":
		w.wall(Vector2(x0, z0), Vector2(x0, z1), y, h, mat)
	if auf != "e":
		w.wall(Vector2(x1, z0), Vector2(x1, z1), y, h, mat)
	w._high(Vector3((x0 + x1) / 2.0, y + h + 0.4, (z0 + z1) / 2.0), Vector3(x1 - x0 + 0.8, 0.8, z1 - z0 + 0.8), "stone_dark")
	var m: float = (luecke[0] + luecke[1]) / 2.0
	var l: float = luecke[1] - luecke[0]
	var along_z = auf == "w" or auf == "e"
	var fest: float = {"w": x0, "e": x1, "s": z0, "n": z1}[auf]
	var c = Vector3(fest, y + tarn / 2.0, m) if along_z else Vector3(m, y + tarn / 2.0, fest)
	w.illusory_wall(id, c, Vector3(0.84, tarn, l) if along_z else Vector3(l, tarn, 0.84), mat)


static func _kerzen(w: World, p: Vector3, energy: = 1.4):
	Areas2._candles(w, p, energy)


static func _knochen(w: World, p: Vector3, r: float, n: int):
	w.litter(p.x - r, p.z - r, p.x + r, p.z + r, p.y, n, "bone")


# Kaltes Lagerfeuer mit verstreutem Gepäck
static func _lager(w: World, p: Vector3, zelt: = true):
	for i in 9:
		var a = i * TAU / 9
		w.plant("v_stein2", p + Vector3(sin(a), 0, cos(a)) * 0.75, 0.9)
	for i in 3:
		w.deco_box(p + Vector3(0, 0.1, 0), Vector3(1.1, 0.13, 0.13), "wood", Vector3(0, i * 1.1, 0.1))
	if zelt:
		Felder._zelt(w, p + Vector3(-3.2, 0, 0.6), 0.35, "leather")
	w.dungeon("box_small", p + Vector3(1.8, 0, 0.9), 0.6, 0.7)
	w.dungeon("keg", p + Vector3(1.4, 0, -1.6), 0.2, 0.55, 0.45)
	w.dungeon("stool", p + Vector3(-0.4, 0, 1.7), 0.0, 0.7)


# ---------------------------------------------------------------- Die Gefallene Vorstadt

static func _vorstadt(w: World):
	# Schmugglerkeller hinter der östlichen Kanalmauer
	_kammer(w, "v_geheim_schmuggler", 84, 55, 93, 66, 0.0, "w", [58.0, 62.0], "brick_dark", "cobble")
	for k in [["crates_stacked", 90.8, 56.8], ["barrel_small_stack", 91.0, 64.2], ["box_stacked", 86.0, 64.6], ["keg", 86.0, 56.4]]:
		w.dungeon(k[0], Vector3(k[1], 0, k[2]), w.rf(0, TAU), 0.7, 0.55)
	w.chest("v_schmuggel", Vector3(91, 0, 60), -PI / 2, "glut", 3, "Glutsteine x3")
	_kerzen(w, Vector3(89, 0, 62.5))
	w.tablet(Vector3(87.5, 0, 56.2), 0.0, "Frachtliste", ["Zwölf Fässer Lampenöl, drei Kisten Glutstein, ein Kind (bezahlt).", "Darunter, durchgestrichen: »Das Kind will zurück. Es sagt, die Glocke ruft.«"])

	# Die offenen Gräber: drei Ghule und, was sie ausgraben wollten
	var g = Vector3(-29, 0, 57)
	for i in 3:
		var p = g + Vector3(-3.2 + i * 3.2, 0, 1.2)
		w.deco_box(p + Vector3(0, 0.015, 0), Vector3(1.2, 0.03, 2.3), "stone_dark")
		w.deco_box(p + Vector3(1.05, 0.18, 0), Vector3(0.75, 0.36, 2.0), "ground", Vector3(0, 0, 0.35))
		w.hw("gravestone", p + Vector3(0, 0, 1.6), PI, 0.9, 0.3)
		w.enemy("ghoul", p + Vector3(0, 0.1, 0), PI)
	w.hw("coffin", g + Vector3(0.4, 0, -2.2), 1.3, 1.0, 0.8)
	w.item("v_grabfund", g + Vector3(-1.4, 0, -2.0), "runes", 1200, "Verlorene Seele (1200 Runen)")
	w.tablet(g + Vector3(3.8, 0, -2.6), PI, "Schaufel des Totengräbers", ["»Ich habe sie dreimal zugeschüttet. Sie graben von unten.«"])
	_knochen(w, g, 4.0, 14)

	# Versteck auf den Dächern: ein Steg führt vom Wehrgang zur Mansarde
	w.floor_(19, 37, 26.2, 45, 6.0, "wood", 0.4)
	w.box(Vector3(22.4, 2.8, 41), Vector3(6.4, 5.6, 7.4), "brick_dark", Vector3.ZERO, false)
	for k in [[Vector3(19, 6, 37), Vector3(19, 6, 45)], [Vector3(19, 6, 37), Vector3(26, 6, 37)], [Vector3(19, 6, 45), Vector3(26, 6, 45)]]:
		w.balustrade(k[0], k[1])
	w.enemy("assassin", Vector3(21, 6.1, 43), PI / 2)
	w.item("v_dachfund", Vector3(20, 6, 38.3), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.dungeon("bed_floor", Vector3(20.6, 6, 43.2), 1.4, 0.5)
	_kerzen(w, Vector3(20, 6, 40.5), 1.2)


# ---------------------------------------------------------------- Die Weinende Gruft

static func _gruft(w: World):
	# Kammer der Stillen, hinter Lenes Nordwand
	Areas2._room(w, 39, 13, 51, 23, {"s": false}, 4.6)
	w.illusory_wall("g_geheim_still", Vector3(45, 2.3, 13), Vector3(4.0, 4.6, 0.84), "brick_dark")
	for x in [40.8, 43.6, 46.4, 49.2]:
		w.prop("child_bed", Vector3(x, 0, 20.6), 0.0, Vector3.ONE, true)
	_kerzen(w, Vector3(40, 0, 15))
	_kerzen(w, Vector3(49.6, 0, 15))
	w.chest("g_stille", Vector3(45, 0, 18), PI, "glut", 4, "Glutsteine x4")
	w.tablet(Vector3(48.5, 0, 17.5), -PI / 2, "Ritzen über den Betten", ["»Wer zuletzt atmet, weckt die Mutter.«", "Vier Striche. Unter dem vierten hat jemand aufgehört."])

	# Beinnische hinter der Schädelhalle: ein Schatten hütet die Opfergaben
	_kammer(w, "g_geheim_schaedel", 58, 83, 68, 93, 0.0, "w", [86.0, 90.0], "brick_dark", "cobble")
	for z in [84.3, 91.7]:
		for x in [61.0, 65.0]:
			w.prop("skull_pile", Vector3(x, 0, z), x + z)
	w.prop("altar_blood", Vector3(66, 0, 88), -PI / 2, Vector3.ONE * 0.9, true)
	w.enemy("wraith", Vector3(63, 0.1, 88), -PI / 2)
	w.item("g_opfer", Vector3(64.6, 0, 86), "runes", 4200, "Verlorene Seele (4200 Runen)")
	_kerzen(w, Vector3(60, 0, 91), 1.2)
	_knochen(w, Vector3(63, 0, 88), 3.6, 20)

	# Aufgebrochene Särge in der Pilgerhalle
	for k in [[20.0, 6.0, 0.4], [26.0, 2.0, -0.6]]:
		w.hw("coffin", Vector3(k[0], 0, k[1]), k[2], 1.1, 0.8)
		w.deco_box(Vector3(k[0] + 1.3, 0.1, k[1] + 0.4), Vector3(0.9, 0.14, 2.1), "wood", Vector3(0.1, k[2] + 0.5, 0.2))
		w.enemy("ghoul", Vector3(k[0] - 1.4, 0.1, k[1]), -PI / 2)
	w.item("g_pilger", Vector3(23, 0, 4), "knives", 8, "Wurfmesser x8")


# ---------------------------------------------------------------- Der Mondscheingarten

static func _mond(w: World):
	var blau = Color(0.55, 0.75, 1.0)
	# Das Spielzimmer hinter dem Wintergarten
	_kammer(w, "m_geheim_wiege", 34, 20, 44, 30, 0.0, "w", [23.0, 27.0], "brick_blue", "cobble_snow")
	w.prop("child_bed", Vector3(41.5, 0, 22), 0.0, Vector3.ONE, true)
	w.dungeon("shelf_large", Vector3(43.3, 1.0, 26), -PI / 2, 0.6)
	w.dungeon("table_medium_broken", Vector3(37.5, 0, 28.2), 0.3, 0.55, 0.5)
	w.chest("m_wiege", Vector3(41.8, 0, 27.4), -PI / 2, "glut", 4, "Glutsteine x4")
	w.lantern(Vector3(36, 0, 21.4), blau, 1.2)
	w.tablet(Vector3(39, 0, 21.2), 0.0, "Ein Kinderbild", ["Drei Figuren im Schnee. Die kleinste hält die Sonne an einer Schnur.", "Darunter in der Schrift der Königin: »Er lässt sie nicht mehr los.«"])

	# Die eingefrorene Wache westlich des Labyrinths
	_kammer(w, "m_geheim_wache", -70, 90, -60, 101, 0.0, "e", [93.0, 97.0], "brick_blue", "snow")
	for p in [Vector3(-68, 0, 92), Vector3(-68, 0, 99)]:
		w.prop("statue_knight", p, PI / 2, Vector3.ONE * 0.9, true)
	for i in 8:
		w.prop("icespike", Vector3(-69 + i * 1.1, 0, 90.8 if i % 2 == 0 else 100.2), i, Vector3.ONE * w.rf(0.4, 0.9))
	w.enemy("wraith", Vector3(-66, 0.1, 95.5), PI / 2)
	w.item("m_wachsold", Vector3(-68, 0, 95.5), "runes", 4800, "Verlorene Seele (4800 Runen)")
	w.glow(Vector3(-65, 3, 95), blau, 1.3, 9.0)

	# Verschneiter Reisewagen am Teichgarten
	var k = Vector3(-49, 0, 38.5)
	w.plant("v_karren_kaputt", k, 1.2, 1.9)
	w.cylinder_col(k, 1.1, 1.4)
	for d in [Vector3(2.2, 0, 0.4), Vector3(1.6, 0, -1.8), Vector3(-2.0, 0, 1.6)]:
		w.dungeon("box_small", k + d, w.rf(0, TAU), 0.7)
		w.plant("v_schnee1", k + d + Vector3(0.3, 0, 0.3), 1.2)
	w.plant("v_schnee3", k + Vector3(-0.8, 0, -0.9), 1.3)
	w.item("m_reise", k + Vector3(2.4, 0, -0.8), "knives", 8, "Wurfmesser x8")
	w.tablet(k + Vector3(3.4, 0, 1.6), PI, "Reisetagebuch", ["»Die Königin lässt niemanden mehr durch die Pforte. Wir warten auf den Morgen.«", "Der Eintrag wiederholt sich auf jeder weiteren Seite."])
	w.enemy("ghoul", k + Vector3(3.0, 0.1, -3.5), -0.6)


# ---------------------------------------------------------------- Die Sturmfeste

static func _sturm(w: World):
	# Versteck des Deserteurs hinter der Kasernenwand
	_kammer(w, "s_geheim_deserteur", -80, 67, -70, 78, 6.0, "e", [70.5, 74.5], "brick_dark", "cobble_wet")
	w.dungeon("bed_floor", Vector3(-77.5, 6, 69), 0.0, 0.55)
	w.dungeon("shelf_large", Vector3(-79.2, 7.0, 74), PI / 2, 0.6)
	w.dungeon("table_medium_broken", Vector3(-74, 6, 76.4), 0.5, 0.55, 0.5)
	_kerzen(w, Vector3(-78.6, 6, 76), 1.3)
	w.chest("s_deserteur", Vector3(-78, 6, 72.5), PI / 2, "glut", 4, "Glutsteine x4")
	w.tablet(Vector3(-74, 6, 68.2), 0.0, "Ein nie abgeschickter Brief", ["»Er befahl uns, auf die Sonne zu schießen, damit sie sinkt. Ich habe den Bogen weggelegt.«", "»Sag Vater, ich bin kein Feigling. Ich bin nur noch wach.«"])

	# Überfluteter Wachkeller am Südhof
	_kammer(w, "s_geheim_keller", -58, 26, -48, 38, 0.0, "e", [30.0, 34.0], "brick_dark", "cobble_wet")
	w.water(-57.6, 26.4, -48.6, 37.6, 0.09, Color(0.05, 0.07, 0.1), Vector2(0.04, 0.05))
	w.enemy("hollow", Vector3(-54, 0.1, 29), PI / 2)
	w.enemy("hollow", Vector3(-55, 0.1, 35), PI / 2)
	for p in [Vector3(-56.5, 0, 27.5), Vector3(-56.5, 0, 36.5)]:
		w.dungeon("barrel_large", p, w.rf(0, TAU), 0.65, 0.55)
	w.item("s_keller", Vector3(-56, 0.1, 32), "runes", 5600, "Verlorene Seele (5600 Runen)")
	w.torch(Vector3(-57.3, 2.2, 32), Color(0.6, 0.75, 1.0))

	# Vom Blitz gezeichneter Baum auf der Ostwehr
	var b = Vector3(61, 12, 103)
	w.plant("v_riss_baum1", b, 1.25)
	w.cylinder_col(b, 0.5, 3.0)
	for i in 7:
		var a = i * TAU / 7
		var p = b + Vector3(sin(a), 0, cos(a)) * w.rf(1.3, 2.4)
		w.plant("v_riss_kristall%d" % (1 + i % 3), p, w.rf(0.28, 0.55))
		w.deco_box(b.lerp(p, 0.5) + Vector3(0, 0.015, 0), Vector3(0.14, 0.02, b.distance_to(p)), "stone_dark", Vector3(0, a, 0))
	w.glow(b + Vector3(0, 1.6, 0), Color(0.6, 0.78, 1.0), 2.2, 9.0)
	w.item("s_blitzglut", b + Vector3(1.0, 0, -1.2), "glut", 3, "Glutsteine x3")
	w.enemy("wraith", b + Vector3(4.5, 0.1, 1.5), -PI / 2)
	w.tablet(b + Vector3(3.0, 0, -3.0), PI, "Rußige Wachtafel", ["»Der Blitz schlägt immer in denselben Baum. Danach hängt über den Wolken etwas, das vorher nicht da war.«"])


# ---------------------------------------------------------------- Der Flüsterwald

static func _wald(w: World):
	# Hexenring: eine Truhe zwischen großen Pilzen, die Moosgeborenen warten
	var c = Vector3(62, 0, 48)
	for i in 11:
		var a = i * TAU / 11
		w.plant("v_wald_pilz%d" % (1 + i % 3), c + Vector3(sin(a), 0, cos(a)) * 4.2, w.rf(0.9, 1.5))
	w.glow(c + Vector3(0, 1.5, 0), Color(0.35, 0.95, 0.75), 1.8, 9.0)
	w.chest("w_hexenring", c, -PI / 2, "glut", 3, "Glutsteine x3")
	for i in 3:
		var a = i * TAU / 3 + 0.5
		var p = c + Vector3(sin(a), 0, cos(a)) * 6.0
		w.enemy("moosling", p + Vector3(0, 0.1, 0), atan2(-sin(a), -cos(a)))

	# Grotte hinter dem südlichen Waldrand
	_kammer(w, "w_geheim_grotte", -62, -22, -50, -10, 0.0, "n", [-58.0, -54.0], "rock_dark", "ground", 5.0)
	for k in [[-60.5, -20.0, 1.6], [-51.8, -19.2, 1.2], [-60.8, -13.0, 0.9], [-52.0, -12.5, 0.7], [-56.0, -20.8, 0.8]]:
		w.plant("v_wald_pilz%d" % (1 + int(-k[0]) % 3), Vector3(k[0], 0, k[1]), k[2])
	for r in [[-59.6, -21.6, 0.0, 1, 1.4], [-55.8, -21.6, 0.0, 2, 1.7], [-52.2, -21.6, 0.0, 3, 1.3], [-61.6, -16.0, PI / 2, 3, 1.2], [-50.4, -18.0, -PI / 2, 1, 1.0]]:
		w.plant("v_gruft_wurzel%d" % r[3], Vector3(r[0], 0, r[1]), r[4], r[2])
	for k in [[-59.8, -14.6], [-55.6, -18.3], [-57.6, -13.6]]:
		w.plant("v_schilf%d" % (1 + int(-k[1]) % 3), Vector3(k[0], 0, k[1]), 0.8)
	w.glow(Vector3(-53.0, 2.0, -13.0), Color(0.95, 0.7, 0.4), 1.2, 7.0)
	w.water(-60.5, -18.5, -55.0, -14.0, 0.07, Color(0.03, 0.14, 0.13), Vector2.ZERO)
	w.glow(Vector3(-56, 2.5, -17), Color(0.4, 0.9, 0.8), 1.8, 10.0)
	w.chest("w_grotte", Vector3(-52.5, 0, -16), -PI / 2, "runes", 4800, "Verlorene Seele (4800 Runen)")

	# Verlassenes Jägerlager am Fluss
	var l = Vector3(-38, 0, 70)
	_lager(w, l)
	_knochen(w, l, 3.0, 12)
	w.item("w_lagerfund", l + Vector3(2.4, 0, 1.6), "knives", 8, "Wurfmesser x8")
	w.tablet(l + Vector3(1.0, 0, -2.8), 0.0, "Ins Holz geschnitten", ["»Drei von uns gingen schlafen. Am Morgen war das Moos über Jost gewachsen. Er atmete noch.«", "»Kein Feuer mehr. Falk sagt, es zieht sie an.«"])


# ---------------------------------------------------------------- Der Sonnensteig

static func _gipfel(w: World):
	# Eremitenhöhle östlich des Klosters
	_kammer(w, "p_geheim_eremit", 46, 104, 56, 116, 12.0, "w", [108.0, 112.0], "rock_snow", "cobble_snow", 4.4, 3.6)
	w.dungeon("bed_floor", Vector3(53.5, 12, 106), 0.0, 0.5)
	w.hw("shrine_candles", Vector3(54.6, 12, 111), -PI / 2, 1.1, 0.8)
	w.dungeon("shelf_large", Vector3(50, 13.0, 115.2), PI, 0.55)
	_kerzen(w, Vector3(48, 12, 114), 1.4)
	w.chest("p_eremit", Vector3(52.8, 12, 113.6), PI, "runes", 6500, "Verlorene Seele (6500 Runen)")
	w.tablet(Vector3(49, 12, 105.2), 0.0, "Kerbholz des Eremiten", ["»Von hier sehe ich beide Sterne. Der eine wartet auf den anderen, seit ich ein Novize war.«"])

	# Die erfrorene Expedition vor der Sternwarte
	var e = Vector3(29, 18, 164)
	_lager(w, e)
	Felder._zelt(w, e + Vector3(3.6, 0, 2.2), -0.6, "cloth")
	for d in [Vector3(1.0, 0, 2.8), Vector3(-1.6, 0, -2.4), Vector3(3.0, 0, -1.4)]:
		w.plant("v_schnee%d" % (1 + absi(int(d.x)) % 3), e + d, 1.3)
	w.enemy("hollow", e + Vector3(-2.0, 0.1, 3.0), PI)
	w.enemy("hollow", e + Vector3(4.0, 0.1, -3.0), -0.5)
	w.item("p_expedition", e + Vector3(2.0, 0, 0.2), "glut", 4, "Glutsteine x4")
	w.tablet(e + Vector3(-1.0, 0, -4.0), PI, "Logbuch der Sterndeuter", ["»Tag 100. Die Sonne steht im Tal still, hier oben wandern die Sterne weiter. Wir messen beides und glauben keinem mehr.«"])

	# Gebetsschrein hinter den Felsen des Pilgerpfads
	var s = Vector3(-30, 6, 68.6)
	w.hw("shrine", s, PI, 1.1, 0.7)
	for x in [-2.4, 2.4]:
		w.hw("lantern_standing", s + Vector3(x, 0, -0.6), 0.0, 1.1, 0.25)
	Areas3._flags(w, s + Vector3(-5, 3.6, -0.4), s + Vector3(5, 3.6, -0.4))
	w.glow(s + Vector3(0, 1.8, -1.2), Color(1.0, 0.75, 0.4), 1.6, 8.0)
	w.item("p_gabe", s + Vector3(1.2, 0, -1.4), "glut", 2, "Glutsteine x2")
