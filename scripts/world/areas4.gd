class_name Areas4
# Das Land hinter dem Gewitter: schwebende Inseln, erreichbar erst nach dem Blitzgeist.

static func riss(w: World):
	w.environment({"top": Color(0.02, 0.02, 0.07), "hor": Color(0.2, 0.24, 0.42), "amb": Color(0.55, 0.6, 0.85), "amb_e": 1.0,
		"sun": Color(0.75, 0.82, 1.0), "sun_e": 0.9, "sun_rot": Vector3(-0.7, 0.6, 0), "fog": Color(0.1, 0.12, 0.24), "fog_d": 0.008, "vol_d": 0.012, "exposure": 1.2})
	w.kill_y = -18
	w.step_sound = "footstep_concrete"
	w.make_weather("rain")

	# Inseln: x0, z0, x1, z1, Höhe, Durchlässe [Süd, Nord, West, Ost]
	_isle(w, -14, -10, 14, 24, 0.0, [[], [[-3.0, 3.0]], [], []])
	_bridge(w, -3, 24, 3, 42, 0.0, true)
	_isle(w, -22, 42, 22, 72, 0.0, [[[-3.0, 3.0]], [[-3.0, 3.0]], [], [[54.0, 60.0]]])
	_bridge(w, 22, 54, 34, 60, 0.0, false)
	_isle(w, 34, 48, 50, 66, 0.0, [[], [], [[54.0, 60.0]], []])
	w.stairs(Vector3(0, 0, 72), Vector3(0, 5, 84), 6.0)
	_isle(w, -20, 84, 20, 116, 5.0, [[[-3.0, 3.0]], [[-3.0, 3.0]], [[96.0, 102.0]], []])
	_bridge(w, -32, 96, -20, 102, 5.0, false)
	_isle(w, -48, 90, -32, 108, 5.0, [[], [], [], [[96.0, 102.0]]])
	_bridge(w, -3, 116, 3, 132, 5.0, true)
	_isle(w, -19, 132, 19, 168, 5.0, [[[-3.0, 3.0]], [[-3.0, 3.0]], [], []])

	w.spawn("r_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("r_fuss", Vector3(5, 0, 2), "Schwelle im Gewitter")
	w.bonfire("r_ende", Vector3(0, 5, 140), "Auge des Sturms")
	w.tablet(Vector3(-5, 0, 4), PI, "Am Rand des Risses", ["Hier oben regnet es seit dem Tag, an dem die Sonne verschlungen wurde.", "Wer gestorben ist, ohne loszulassen, den hat der Sturm aufgehoben."])
	w.tablet(Vector3(-6.5, 5, 163), PI, "Letzte Tafel", ["Ren stand hier und hielt den Himmel zu, damit nichts hinabfällt.", "Nun hältst du ihn offen."] if G.flag("boss_geist") else ["Jenseits der Brücke hält Ren den Himmel zu, damit nichts hinabfällt.", "Er lässt niemanden vorbei, den der Sturm nicht kennt."])

	# Zerbrochene Säulen, Kristalle, verkohlte Bäume und treibende Brocken
	for p in [Vector3(-11, 0, 12), Vector3(11, 0, 20), Vector3(-18, 0, 47), Vector3(18, 0, 68), Vector3(-17, 5, 89), Vector3(17, 5, 111)]:
		w.plant("v_riss_saeule%d" % (1 + int(absf(p.x)) % 2), p, 1.0, -100.0, 0.6)
	for p in [Vector3(-10, 0, 20), Vector3(19, 0, 46), Vector3(47, 0, 63), Vector3(47, 0, 51), Vector3(-45, 5, 93), Vector3(-45, 5, 105), Vector3(-16, 5, 165), Vector3(16, 5, 165), Vector3(-17, 0, 68)]:
		w.plant("v_riss_kristall%d" % (1 + int(absf(p.z)) % 3), p, w.rf(0.7, 1.2), -100.0, 0.6)
		w.glow(p + Vector3(0, 1.8, 0), Color(0.5, 0.65, 1.0), 1.6, 9.0)
	for p in [Vector3(-12, 0, -4), Vector3(-19, 0, 58), Vector3(14, 5, 88)]:
		w.plant("v_riss_baum%d" % (1 + int(absf(p.z)) % 2), p, 1.1, -100.0, 0.4)
	for i in 26:
		var a: float = w.rf(0, TAU)
		var at: = Vector3(cos(a) * w.rf(55, 95), w.rf(-14, 20), 80 + sin(a) * w.rf(70, 120))
		var groesse: = w.rf(1.5, 4.0)
		if at.z < 140.0 or absf(at.x) > 66.0: # nicht durch das Auge des Sturms
			w.plant("v_riss_brocken%d" % (1 + i % 4), at, groesse)
	for i in 10:
		var a: float = i * TAU / 10.0
		var at: = Vector3(sin(a) * 14.0, 5, 150 + cos(a) * 14.0)
		if at.z > 138.0 and i != 0: # i 0 steht vor der Brücke
			w.plant("v_riss_saeule%d" % (1 + i % 2), at, 1.2, -100.0, 0.7)
	w.thunder_spot(Vector3(0, 5, 150), 13.0)
	w.thunder_spot(Vector3(-34, -8, 40), 10.0)
	AreasAuge.build(w)

	for e in [["sturmling", Vector3(-12, 0.1, 56)], ["sturmling", Vector3(12, 0.1, 62)], ["wolkenritter", Vector3(0, 0.1, 68)],
			["sturmling", Vector3(42, 0.1, 57)], ["wolkenritter", Vector3(-10, 5.1, 100)], ["sturmling", Vector3(10, 5.1, 96)],
			["sturmling", Vector3(8, 5.1, 108)], ["wolkenritter", Vector3(-40, 5.1, 99)], ["wolkenritter", Vector3(8, 5.1, 156)], ["wolkenritter", Vector3(-8, 5.1, 156)]]:
		w.enemy(e[0], e[1], PI)

	w.chest("r_klinge", Vector3(-13, 5, 113), PI / 2, "weapon", "riftblade", G.WEAPONS.riftblade.name)
	w.chest("r_katana", Vector3(47, 0, 57), -PI / 2, "weapon", "riftkatana", G.WEAPONS.riftkatana.name)
	w.chest("r_stab", Vector3(-45, 5, 99), PI / 2, "weapon", "riftstaff", G.WEAPONS.riftstaff.name)
	w.chest("r_axt", Vector3(0, 5, 158), PI, "weapon", "riftaxe", G.WEAPONS.riftaxe.name)
	w.chest("r_scherbe", Vector3(17, 0, 45), -PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.chest("r_glut", Vector3(-15, 5, 135), PI / 2, "glut", 8, "Glutsteine x8")

static func _isle(w: World, x0: float, z0: float, x1: float, z1: float, y: float, gaps: Array):
	w.floor_(x0, z0, x1, z1, y, "rock_dark", 1.2)
	w.litter(x0 + 1.0, z0 + 1.0, x1 - 1.0, z1 - 1.0, y, int((x1 - x0) * (z1 - z0) / 14.0), "stone")
	w.cliff(x0 + 0.6, z0 + 0.6, x1 - 0.6, z1 - 0.6, y - 1.2, 10.0, "rock_dark")
	w.side(true, z0, x0, x1, gaps[0], 1.1, "stone_dark", y, 0.6)
	w.side(true, z1, x0, x1, gaps[1], 1.1, "stone_dark", y, 0.6)
	w.side(false, x0, z0, z1, gaps[2], 1.1, "stone_dark", y, 0.6)
	w.side(false, x1, z0, z1, gaps[3], 1.1, "stone_dark", y, 0.6)

static func _bridge(w: World, x0: float, z0: float, x1: float, z1: float, y: float, along_z: bool):
	w.floor_(x0, z0, x1, z1, y, "stone_dark", 0.6)
	if along_z:
		w.balustrade(Vector3(x0, y, z0), Vector3(x0, y, z1))
		w.balustrade(Vector3(x1, y, z0), Vector3(x1, y, z1))
	else:
		w.balustrade(Vector3(x0, y, z0), Vector3(x1, y, z0))
		w.balustrade(Vector3(x0, y, z1), Vector3(x1, y, z1))
