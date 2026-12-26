class_name Areas0
# Einstieg: Das Gräberfeld der Wache. Ein gewundener Aufstieg unter der stehenden Abendsonne
# bis zum großen Riegeltor, das der Spieler selbst einst verschlossen hat.

const STONES := ["grave_A", "grave_B", "gravestone", "grave_A_destroyed", "gravemarker_A", "gravemarker_B"]


static func _graves(w: World, x0: float, z0: float, x1: float, z1: float, y: float, n: int):
	for i in n:
		# Gräber nur an den Rändern, die Wegmitte bleibt frei
		var p = Vector3(w.rf(x0 + 1.0, x1 - 1.0), y, z0 + 1.2 if i % 2 == 0 else z1 - 1.2)
		if i % 4 >= 2:
			p = Vector3(x0 + 1.2 if i % 2 == 0 else x1 - 1.2, y, w.rf(z0 + 1.0, z1 - 1.0))
		w.hw(STONES[i % STONES.size()], p, w.rf(-0.3, 0.3), w.rf(0.85, 1.1), 0.35)


static func _enemy(w: World, pos: Vector3, yaw: float):
	w.enemy("hollow" if EnemyData.get_type("aschling").is_empty() else "aschling", pos, yaw)


static func friedhof(w: World):
	w.environment({"top": Color(0.16, 0.12, 0.2), "hor": Color(0.95, 0.46, 0.16), "amb": Color(0.72, 0.55, 0.52), "amb_e": 1.7,
		"sun": Color(1.0, 0.62, 0.3), "sun_e": 1.9, "sun_rot": Vector3(-0.34, 0.75, 0), "exposure": 1.2, "fog": Color(0.5, 0.27, 0.16), "fog_d": 0.008, "sat": 0.95})
	w.kill_y = -12

	# ---- 1: Grabmulde (Erwachen)
	w.district(-9, -8, 9, 18, {"n": [[3.0, 8.0]]}, 4.5, "brick_dark", "ground", 0.0, "rock_dark")
	w.spawn("t_start", Vector3(0, 0.1, 0.2), 0.0)
	for x in [-0.9, 0.9]:
		w.deco_box(Vector3(x, 0.15, -0.4), Vector3(0.3, 0.3, 2.6), "stone")
	w.deco_box(Vector3(0, 0.15, -1.8), Vector3(2.1, 0.3, 0.3), "stone")
	w.hw("coffin", Vector3(2.8, 0, -5.0), 0.7, 1.0, 0.7)
	w.hw("tree_dead_large", Vector3(-6.5, 0, -4), 0.8, 1.1, 0.5)
	_graves(w, -9, -8, 9, 18, 0.0, 26)
	w.hint(Vector3(0, 0, -3), 4.0, "Bewegen: W A S D. Umsehen: Maus.")
	w.hint(Vector3(2, 0, 8), 5.0, "Halte die Umschalttaste, um zu sprinten.")

	# ---- 2: Riss im Boden (Sprintsprung), mit Ausstiegsrampe
	w.floor_(3.0, 18, 8.0, 23, 0.0, "ground", 1.0)
	w.floor_(3.0, 23, 8.0, 25.6, -0.9, "gravel", 1.0)
	w.floor_(3.0, 25.6, 8.0, 30, 0.0, "ground", 1.0)
	w.ramp(Vector3(5.5, -0.9, 23.7), Vector3(5.5, 0.0, 25.6), 5.0, "gravel")
	w.ramp(Vector3(5.5, -0.9, 24.9), Vector3(5.5, 0.0, 23.0), 5.0, "gravel")
	for x in [2.6, 8.4]:
		w.wall(Vector2(x, 18), Vector2(x, 30), -0.9, 5.4, "brick_dark")
	w.hint(Vector3(5.5, 0, 19.5), 3.0, "Drücke beim Sprinten die Leertaste, um nach vorn zu springen.")

	# ---- 3: Der lange Gräberweg nach Westen (Ausweichen, erster Kampf)
	w.district(-30, 30, 10, 46, {"s": [[3.0, 8.0]], "n": [[-27.0, -21.0]]}, 4.5, "brick_dark", "ground", 0.0, "rock_dark")
	_graves(w, -30, 30, 10, 46, 0.0, 40)
	for p in [[-4.0, 33.5], [-4.0, 42.5], [-16.0, 38.0]]:
		w.prop("rubble", Vector3(p[0], 0, p[1]), w.rf(0, TAU), Vector3.ONE * 0.9)
		w.hw("fence_broken", Vector3(p[0], 0, p[1]), 1.57, 1.0)
	w.hint(Vector3(5, 0, 33), 4.0, "Leertaste: Ausweichrolle. Während der Rolle kann dich nichts treffen.")
	w.hint(Vector3(-2, 0, 38), 6.0, "Linke Maustaste: Schlag. Q: schwerer Schlag. Tab: Gegner anvisieren.")
	_enemy(w, Vector3(-10, 0.1, 38), PI / 2)
	w.lantern(Vector3(-20, 0, 33), Color(1.0, 0.66, 0.3), 1.6)

	# ---- 4: Aschengrab mit Glutmal (Flasche, Rasten)
	w.floor_(-27, 46, -21, 54, 0.0, "cobble", 1.0)
	for x in [-27.4, -20.6]:
		w.wall(Vector2(x, 46), Vector2(x, 54), 0.0, 4.5, "brick_dark")
	w.district(-34, 54, -8, 74, {"s": [[-27.0, -21.0]], "e": [[64.0, 70.0]]}, 4.5, "brick_dark", "cobble", 0.0, "rock_dark")
	w.bonfire("t_grab", Vector3(-20, 0, 62), "Aufgebrochenes Grab")
	w.hw("crypt", Vector3(-28, 0, 69), PI, 0.9, 2.2)
	_graves(w, -34, 54, -8, 74, 0.0, 22)
	w.hint(Vector3(-22, 0, 59), 4.0, "Glutmal: E zum Rasten. Es füllt deine Flaschen und ist dein Rückkehrort. Auch die Toten kehren dann zurück.")
	w.hint(Vector3(-12, 0, 67), 4.0, "R: Flasche trinken, um Leben zu erneuern. G wechselt die Flasche.")
	w.item("t_glut", Vector3(-31, 0, 58), "knives", 4, "Wurfmesser x4")
	w.tablet(Vector3(-13, 0, 57), 0.0, "Grabplatte der Torwache", ["Hier liegen, die am Tor standen.", "Einer legte den Riegel vor. Sein Grab ist leer, und doch wurde er darin begraben."])

	# ---- 5: Hof der Wache (Parieren), Aufstieg
	w.floor_(-8, 64, 0, 70, 0.0, "cobble", 1.0)
	for z in [63.6, 70.4]:
		w.wall(Vector2(-8, z), Vector2(0, z), 0.0, 4.5, "brick_dark")
	w.district(0, 54, 30, 80, {"w": [[64.0, 70.0]], "n": [[20.0, 26.0]]}, 4.5, "brick_dark", "cobble", 0.0, "rock_dark")
	w.wall(Vector2(14, 60), Vector2(14, 80), 0.0, 4.0, "brick_dark")
	_graves(w, 0, 54, 30, 80, 0.0, 24)
	w.hint(Vector3(2, 0, 67), 3.5, "Rechte Maustaste im Moment des Aufpralls: Parieren. Ein weißes Aufblitzen verrät den Schlag. Danach folgt der Gegenstoß.")
	_enemy(w, Vector3(9, 0.1, 58), -PI / 2)
	_enemy(w, Vector3(23, 0.1, 68), PI)
	w.lantern(Vector3(16.5, 0, 57), Color(1.0, 0.66, 0.3), 1.6)
	w.hint(Vector3(19, 0, 58), 4.0, "Rotes Leuchten: Diesen Schlag kann man nicht parieren. Weiche aus.")

	# ---- 6: Stufen zum Riegeltor
	w.stairs(Vector3(23, 0, 80), Vector3(23, 4, 92), 6.0, "stone")
	for x in [19.6, 26.4]:
		w.rail(Vector3(x, 0, 80), Vector3(x, 4, 92))
		w.blocker(Vector3(x, 3.0, 86), Vector3(0.4, 8.0, 12.0))
	w.box(Vector3(23, -4.0, 86), Vector3(6.4, 7.6, 11.0), "rock_dark", Vector3.ZERO, false)
	w.district(-12, 92, 30, 106, {"s": [[20.0, 26.0]], "n": [[-3.8, 3.8]]}, 4.5, "brick_dark", "cobble", 4.0, "rock_dark")
	w.bonfire("t_tor", Vector3(8, 4, 97), "Vor dem Riegeltor")
	_enemy(w, Vector3(-6, 4.1, 99), PI / 2)
	_graves(w, -12, 92, 30, 106, 4.0, 14)
	w.hint(Vector3(0, 4, 102), 4.0, "Hinter dem Nebel wartet ein Wächter. Raste am Glutmal, bevor du hindurchgehst.")

	# ---- Arena: Wendel, der Letzte der Torwache
	var c = Vector3(0, 4, 132)
	w.cliff(-18, 114, 18, 150, 2.0)
	w.arena(c, 17.0, 106.0, {"mat": "brick_dark", "floor": "cobble", "h": 8.0, "deco": "pillar"})
	for a in [0.9, 2.2, -0.9, -2.2]:
		w.brazier(c + Vector3(sin(a), 0, cos(a)) * 15.0)
	w.fog(Vector3(0, 4, 110), 7.6, "wendel", c + Vector3(0, 0.1, 6), c, 16.6)

	# ---- Das Riegeltor, dahinter die Sonne
	var g = Vector3(0, 4, 154)
	for s in [-1.0, 1.0]:
		w.box(g + Vector3(s * 10.0, 11, 0), Vector3(8.0, 26, 6.0), "brick_dark", Vector3.ZERO, false)
		w.prop("statue_knight", g + Vector3(s * 8.0, 0, -5), PI, Vector3.ONE * 3.0)
		w.box(g + Vector3(s * 3.0, 8.5, 0), Vector3(5.9, 17, 1.0), "wood", Vector3.ZERO, false)
	w.box(g + Vector3(0, 20.5, 0), Vector3(14.0, 7.0, 6.0), "brick_dark", Vector3.ZERO, false)
	for y in [3.0, 8.0, 13.0]:
		w.deco_box(g + Vector3(0, y, -0.7), Vector3(12.0, 0.6, 0.4), "iron")
	w.deco_box(g + Vector3(0, 6.0, -1.1), Vector3(13.0, 1.1, 0.7), "wood")
	w.box(g + Vector3(0, -8, 0), Vector3(30, 16, 10), "rock_dark", Vector3.ZERO, false)

	# die Abendsonne, die nicht untergeht
	w.moon(Vector3(-55, 62, 430), 24.0, Color(1.6, 0.85, 0.3))
	w.cloud_sea(Vector3(0, 0, 70), -16.0, Color(0.75, 0.42, 0.24, 0.65), Color(0.36, 0.2, 0.14), 0.0, 420)
	w.vista(Vector3(0, 0, 70), 140.0, 175.0, -20.0, "rock_dark", "rock_dark", 30, 24.0)
	w.make_weather("ember")
