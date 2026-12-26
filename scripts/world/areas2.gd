class_name Areas2


# ---------------------------------------------------------------- Helfer

# Wand entlang einer Achse mit Öffnungen. gaps: [[von, bis], ...] aufsteigend
static func _side(w: World, along_x: bool, fixed: float, from: float, to: float, gaps: Array, h: float, mat: String, thick: = 0.8, lintel: = true):
	var cur = from
	for g in gaps + [[to, to]]:
		if g[0] - cur > 0.05:
			if along_x:
				w.wall(Vector2(cur, fixed), Vector2(g[0], fixed), 0, h, mat, thick)
			else:
				w.wall(Vector2(fixed, cur), Vector2(fixed, g[0]), 0, h, mat, thick)
		if lintel and g[1] - g[0] > 0.05:
			var m = (g[0] + g[1]) / 2.0
			var l = g[1] - g[0]
			var c = Vector3(m, (4.6 + h) / 2.0, fixed) if along_x else Vector3(fixed, (4.6 + h) / 2.0, m)
			_solid(w, c, Vector3(l, h - 4.6, thick) if along_x else Vector3(thick, h - 4.6, l), mat)
		cur = g[1]


# Kollision für Kamera/Spieler, aber nicht Teil des Navigationsnetzes (Decken, Dächer, Stürze)
static func _solid(w: World, c: Vector3, size: Vector3, mat: String, visible_mesh: = true):
	var b = w.box(c, size, mat, Vector3.ZERO, true, visible_mesh)
	w.nav.remove_child(b)
	w.add_child(b)


static func _room(w: World, x0: float, z0: float, x1: float, z1: float, gaps: Dictionary, h: = 7.0, mat: = "brick_dark", floor_mat: = "cobble"):
	w.floor_(x0, z0, x1, z1, 0.0, floor_mat, 1.0)
	_solid(w, Vector3((x0 + x1) / 2.0, h + 0.5, (z0 + z1) / 2.0), Vector3(x1 - x0 + 0.8, 1.0, z1 - z0 + 0.8), "stone_dark")
	if not (gaps.get("s") is bool):
		_side(w, true, z0, x0, x1, gaps.get("s", []), h, mat)
	if not (gaps.get("n") is bool):
		_side(w, true, z1, x0, x1, gaps.get("n", []), h, mat)
	if not (gaps.get("w") is bool):
		_side(w, false, x0, z0, z1, gaps.get("w", []), h, mat)
	if not (gaps.get("e") is bool):
		_side(w, false, x1, z0, z1, gaps.get("e", []), h, mat)


static func _light(w: World, pos: Vector3, col: Color, energy: float, reach: float):
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	w.deco.add_child(l)
	l.position = pos


# Warme Kerzeninsel
static func _candles(w: World, pos: Vector3, energy: = 1.6):
	for o in [Vector3.ZERO, Vector3(0.6, 0, 0.3), Vector3(-0.3, 0, 0.6)]:
		w.prop("candle_cluster", pos + o, o.x * 4.0)
	_light(w, pos + Vector3(0, 1.1, 0), Color(1.0, 0.62, 0.28), energy, 9.0)


static func _wheel(w: World, pos: Vector3, yaw: float):
	Lib._load_props()
	# Godot verkürzt "breaking_wheel" beim Import zu "breaking" (Suffix "_wheel")
	w.prop("breaking_wheel" if Lib.props.has("breaking_wheel") else "breaking", pos, yaw)
	w.cylinder_col(pos, 0.25, 3.0)


static func _house(w: World, pos: Vector3, yaw: float):
	w.prop("burnt_house", pos, yaw)
	w.box(pos + Vector3(0, 2.0, 0), Vector3(6.2, 4.0, 5.2), "stone", Vector3(0, yaw, 0), true, false)


static func _gallows(w: World, pos: Vector3, yaw: float):
	w.prop("gallows", pos, yaw)
	var b = Basis(Vector3.UP, yaw)
	for x in [-1.5, 1.5]:
		w.cylinder_col(pos + b * Vector3(x, 0, 0), 0.25, 3.0)


# Verdorrte Ähren als MultiMesh, spart Zeichenaufrufe
static func _wheat(w: World, x0: float, z0: float, x1: float, z1: float, y: float, count: int):
	var mi = Lib.prop("dead_wheat")
	var mesh: Mesh = mi.mesh.duplicate()
	for i in mesh.get_surface_count():
		var m = mi.get_surface_override_material(i)
		if m:
			mesh.surface_set_material(i, m)
	mi.free()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var b = Basis(Vector3.UP, w.rf(0, TAU)).scaled(Vector3.ONE * w.rf(0.7, 1.15))
		mm.set_instance_transform(i, Transform3D(b, Vector3(w.rf(x0, x1), y, w.rf(z0, z1))))
	var n = MultiMeshInstance3D.new()
	n.multimesh = mm
	w.deco.add_child(n)


# ---------------------------------------------------------------- Die Weinende Gruft

static func gruft(w: World):
	w.environment({"top": Color(0.01, 0.015, 0.014), "hor": Color(0.05, 0.085, 0.072), "amb": Color(0.34, 0.47, 0.42), "amb_e": 2.0,
		"sun": Color(0.55, 0.75, 0.68), "sun_e": 0.15, "fog": Color(0.07, 0.12, 0.1), "fog_d": 0.012, "vol_d": 0.012, "exposure": 1.4})
	w.kill_y = -12

	# Eingang
	_room(w, -6, -8, 6, 10, {"n": [[-2.5, 2.5]], "e": [[2, 6]]})
	w.portal(Vector3(0, 0, -7.5), 0.0, "Aschenhort", "hub", "start")
	w.spawn("g_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("g_tor", Vector3(3.5, 0, 1), "Gruftpforte")
	w.note("g1", Vector3(-4, 0, 4))
	_candles(w, Vector3(-4.6, 0, 7.5))
	w.prop("coffin", Vector3(-5, 0, -2), 0.1, Vector3.ONE, true)
	w.prop("skull_pile", Vector3(5, 0, 8), 1.0)

	# Gang und Beinhaus
	_room(w, -2.5, 10, 2.5, 22, {"s": false, "n": false})
	w.prop("crypt_arch", Vector3(0, 0, 10), 0.0)
	_room(w, -14, 22, 14, 46, {"s": [[-2.5, 2.5]], "n": [[-2.5, 2.5]], "w": [[32, 36]], "e": [[34, 38]]})
	w.prop("crypt_arch", Vector3(0, 0, 22), 0.0)
	for x in [-10.0, -7.0, 7.0, 10.0]:
		w.prop("ossuary_wall", Vector3(x, 0, 22.7), 0.0, Vector3.ONE, true)
		w.prop("ossuary_wall", Vector3(x, 0, 45.3), PI, Vector3.ONE, true)
	for z in [26.0, 29.0, 40.5, 43.5]:
		w.prop("ossuary_wall", Vector3(-13.3, 0, z), PI / 2, Vector3.ONE, true)
	for z in [25.5, 28.5, 42.0]:
		w.prop("ossuary_wall", Vector3(13.3, 0, z), -PI / 2, Vector3.ONE, true)
	for x in [-6.0, 6.0]:
		for z in [29.0, 39.0]:
			w.prop("pillar", Vector3(x, 0, z), 0.0, Vector3(1, 0.85, 1), true)
	for p in [Vector3(-11, 0, 24), Vector3(11.5, 0, 44), Vector3(-5, 0, 40), Vector3(5, 0, 28)]:
		w.prop("skull_pile", p, w.rf(0, TAU))
		w.prop("bone_pile", p + Vector3(1.1, 0, 0.6), w.rf(0, TAU))
	_candles(w, Vector3(-11, 0, 43))
	_candles(w, Vector3(10.5, 0, 24.5))
	w.enemy("hollow", Vector3(0, 0.1, 34))
	w.enemy("ghoul", Vector3(-9, 0.1, 30), PI / 2)
	w.enemy("ghoul", Vector3(8, 0.1, 40))
	w.enemy("penitent", Vector3(3, 0.1, 43))
	w.item("g_glut1", Vector3(12, 0, 24.5), "glut", 1, "Glutstein")

	# Geheimkammer
	_room(w, -22, 30, -14, 38, {"e": false})
	w.illusory_wall("g_secret", Vector3(-14, 2.3, 34), Vector3(0.82, 4.6, 4.0), "brick_dark")
	w.chest("g_ring", Vector3(-20, 0, 34), PI / 2, "ring", "aschering", "Ring der letzten Glut (Talisman)")
	_candles(w, Vector3(-20.5, 0, 36.5), 1.2)
	w.prop("coffin", Vector3(-18, 0, 31.3), PI / 2, Vector3.ONE, true)

	# Sarkophaghalle
	_room(w, -2.5, 46, 2.5, 56, {"s": false, "n": false})
	w.prop("crypt_arch", Vector3(0, 0, 46), 0.0)
	_room(w, -16, 56, 16, 84, {"s": [[-2.5, 2.5]], "n": [[-2.5, 2.5]], "w": [[68, 72]]})
	w.prop("crypt_arch", Vector3(0, 0, 56), 0.0)
	for x in [-11.0, -5.5, 5.5, 11.0]:
		for z in [63.0, 70.0, 77.0]:
			w.prop("sarcophagus", Vector3(x, 0, z), 0.0, Vector3.ONE, true)
	for x in [-14.0, 14.0]:
		for z in [60.0, 70.0, 80.0]:
			w.prop("pillar", Vector3(x, 0, z), 0.0, Vector3(1, 0.85, 1), true)
	w.prop("hanging_cage", Vector3(-8, 1.0, 67), 0.0)
	w.prop("hanging_cage", Vector3(8, 0.8, 74), 1.0)
	w.prop("altar_blood", Vector3(0, 0, 70), 0.0, Vector3.ONE, true)
	_candles(w, Vector3(0, 1.4, 70), 2.0)
	_candles(w, Vector3(-14, 0, 82))
	_candles(w, Vector3(14, 0, 58))
	w.enemy("brute", Vector3(0, 0.1, 78))
	w.enemy("ghoul", Vector3(-8, 0.1, 63), PI / 2)
	w.enemy("ghoul", Vector3(8, 0.1, 66), -PI / 2)
	w.enemy("wraith", Vector3(-11, 0.1, 80))
	w.enemy("priest", Vector3(13, 0.1, 81))
	w.enemy("hollow", Vector3(10, 0.1, 80))
	w.note("g2", Vector3(-13.5, 0, 66))
	w.item("g_runes1", Vector3(14, 0, 76), "runes", 3000, "Verlorene Seele (3000 Runen)")

	# Schiff der Betten
	_room(w, -2.5, 84, 2.5, 94, {"s": false, "n": false})
	w.prop("crypt_arch", Vector3(0, 0, 84), 0.0)
	_room(w, -11, 94, 11, 128, {"s": [[-2.5, 2.5]], "n": [[-2.5, 2.5]], "e": [[112, 116]], "w": [[100, 104]]})
	w.prop("crypt_arch", Vector3(0, 0, 94), 0.0)
	for z in [98.0, 103.0, 108.0, 119.0, 124.0]:
		for x in [-9.2, -5.0, 5.0, 9.2]:
			w.prop("child_bed", Vector3(x, 0, z), PI / 2 if abs(x) > 7 else 0.0, Vector3.ONE, true)
	_candles(w, Vector3(-9.5, 0, 113))
	_candles(w, Vector3(-2.8, 0, 126.5), 1.3)
	_candles(w, Vector3(9, 0, 95.5), 1.3)
	w.enemy("penitent", Vector3(-2, 0.1, 106))
	w.enemy("penitent", Vector3(3, 0.1, 118))
	w.enemy("ghoul", Vector3(-7, 0.1, 100.5), PI / 2)
	w.enemy("ghoul", Vector3(7, 0.1, 105.5), -PI / 2)
	w.enemy("ghoul", Vector3(-7, 0.1, 121.5), PI / 2)
	w.enemy("wraith", Vector3(0, 0.1, 123))
	w.enemy("priest", Vector3(-7.5, 0.1, 116))
	w.item("g_knives", Vector3(-9.5, 0, 126), "knives", 5, "Wurfmesser x5")

	# Ostgalerie = Abkürzung zurück ins Beinhaus
	_room(w, 18, 32, 22, 118, {"w": [[34, 38], [112, 116]], "e": [[50, 54], [88, 92]]})
	_room(w, 14, 34, 18, 38, {"w": false, "e": false}, 4.6)
	_room(w, 11, 112, 18, 116, {"w": false, "e": false})
	w.gate_and_lever("g_short", Vector3(16, 0, 36), PI / 2, Vector3(20.8, 0, 41))
	_candles(w, Vector3(21, 0, 58), 1.2)
	_candles(w, Vector3(21, 0, 98), 1.2)
	for z in [50.0, 66.0, 82.0, 106.0]:
		w.prop("coffin", Vector3(21.2, 0, z), 0.0, Vector3.ONE, true)
		w.prop("bone_pile", Vector3(19, 0, z + 5), w.rf(0, TAU))
	w.enemy("wraith", Vector3(20, 0.1, 74), 0.0)
	w.enemy("hollow", Vector3(20, 0.1, 92), 0.0)
	w.item("g_glut2", Vector3(20, 0, 34), "glut", 2, "Glutsteine x2")
	w.chest("g_scherbe", Vector3(20, 0, 117), PI, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")

	# Vorkammer
	_room(w, -2.5, 128, 2.5, 134, {"s": false, "n": false})
	_room(w, -8, 134, 8, 148, {"s": [[-2.5, 2.5]], "n": [[-3.5, 3.5]]})
	w.prop("crypt_arch", Vector3(0, 0, 134), 0.0)
	w.bonfire("g_herz", Vector3(-4.5, 0, 141), "Herz der Gruft")
	w.note("g3", Vector3(5, 0, 143))
	_candles(w, Vector3(6, 0, 137))
	for x in [-6.5, 6.5]:
		w.prop("sarcophagus", Vector3(x, 0, 146), 0.0, Vector3.ONE, true)

	# Arena
	var c = Vector3(0, 0, 179)
	w.arena(c, 22.0, 148.0, {"mat": "brick_dark", "floor": "cobble", "h": 10.0, "deco": "ossuary", "ceil": 10.5, "torch": Color(0.6, 0.9, 0.7)})
	for i in 26:
		var a = i * TAU / 26
		if abs(angle_difference(a, PI)) < 0.45:
			continue
		var d = Vector3(sin(a), 0, cos(a))
		if i % 6 == 3:
			_candles(w, c + d * 19.8, 2.0)
		else:
			w.prop("child_bed", c + d * 20.2, a, Vector3.ONE, true)
	for i in 10:
		var a = i * TAU / 10
		w.prop("hanging_cage", c + Vector3(sin(a) * 19.0, 3.5, cos(a) * 19.0), a)
	w.fog(Vector3(0, 0, 151), 7.6, "mutter", c + Vector3(0, 0.1, 9), c, 21.6)
	if G.flag("boss_mutter"):
		w.bonfire("g_mutter", c + Vector3(0, 0, 9), "Wiege der Mutter")
	_gruft_wings(w)
	_gruft_way(w)

	for p in [Vector3(0, 0.3, 34), Vector3(-8, 0.3, 70), Vector3(9, 0.3, 75), Vector3(0, 0.3, 111)]:
		w.mist(p, Vector3(18, 2.2, 16), 0.16, Color(0.45, 0.66, 0.55))
	w.mist(Vector3(0, 0.3, 179), Vector3(40, 2.0, 40), 0.08, Color(0.45, 0.66, 0.55))


# Hauptweg: Flammenrätsel (Hinweis im Atemarchiv) öffnet die Atemtür, Hebel in der Schädelhalle das Herzgitter
static func _gruft_way(w: World):
	var b1 = ["g_herz", "g_mutter"]
	w.barrier("gr_atem", Vector3(0, 0, 84), 0.0, 5.2, 4.7, "stein", b1)
	w.flame_puzzle("gr_atem", [Vector3(-7.5, 0, 81), Vector3(-3.6, 0, 74), Vector3(7.5, 0, 81)], [2, 0, 1],
		["Schale der Mutter", "Schale des Königs", "Schale des Kindes"], "Drei Atemzüge, richtig gezählt. Die Atemtür sinkt in den Boden.", b1)
	w.prop("statue_angel", Vector3(-10.0, 0, 82.3), 2.6, Vector3.ONE * 0.8, true)
	w.prop("child_bed", Vector3(10.6, 0, 81.5), PI / 2, Vector3.ONE, true)
	w.prop("throne", Vector3(-1.6, 0, 74), PI, Vector3.ONE * 0.6, true)
	w.tablet(Vector3(3.8, 0, 82.6), PI, "Über der Atemtür", ["Drei Schalen: Mutter, König, Kind. Entzünde sie in der Reihenfolge, in der der Atem stockte.", "Die Atemzähler haben es aufgeschrieben, im Archiv hinter der Westwand."])
	w.tablet(Vector3(-34, 0, 70), PI / 2, "Buch der Atemzähler", ["Zuerst stockte dem Kind der Atem.", "Dann hielt die Mutter den ihren an, um seinen zu hören.", "Zuletzt befahl der König der Sonne stillzustehen."])
	w.hint(Vector3(0, 0, 78), 6.0, "Die Atemtür ist versiegelt. Drei Flammenschalen warten.")
	var b2 = ["g_herz", "g_mutter"]
	w.barrier("gr_herz", Vector3(0, 0, 128.2), 0.0, 5.2, 4.7, "gitter", b2)
	w.lever("gr_herz", Vector3(55.5, 0, 93), "Tief in der Gruft rasselt ein Gitter. Der Weg zum Herzen ist frei.", "Hebel ziehen", "hebel", b2)
	w.locked_hint("gr_herz", Vector3(0, 0, 126.8), "Herzgitter untersuchen", "Die Kette des Gitters läuft durch die Ostgalerie, bis in die Schädelhalle.", b2)
	# Knochenritterhalle: nur nach der Atemtür direkt, Gitter öffnet vom Schiff aus
	w.barrier("gr_ritter", Vector3(-14.5, 0, 102), PI / 2, 4.2, 4.7, "gitter", b1)
	w.lever("gr_ritter", Vector3(-7.2, 0, 96.5), "Das Gitter zum versunkenen Ossuarium hebt sich.", "Hebel ziehen", "hebel", b1)


static func _corridor_x(w: World, x0: float, x1: float, z0: float):
	_room(w, x0, z0, x1, z0 + 4.0, {"w": false, "e": false}, 4.6)


static func _corridor_z(w: World, z0: float, z1: float, x0: float):
	_room(w, x0, z0, x0 + 4.0, z1, {"s": false, "n": false}, 4.6)


static func _bones(w: World, x0: float, z0: float, x1: float, z1: float, n: int):
	w.litter(x0 + 0.8, z0 + 0.8, x1 - 0.8, z1 - 0.8, 0.0, n, "bone")
	w.litter(x0 + 0.8, z0 + 0.8, x1 - 0.8, z1 - 0.8, 0.0, n, "stone")
	# Schädelhaufen in den Ecken
	for p in [Vector3(x0 + 1.4, 0, z0 + 1.4), Vector3(x1 - 1.4, 0, z0 + 1.4), Vector3(x0 + 1.4, 0, z1 - 1.4), Vector3(x1 - 1.4, 0, z1 - 1.4)]:
		w.prop("skull_pile", p, w.rf(0, TAU))
		w.prop("bone_pile", p + Vector3(0.6, 0, 0.3), w.rf(0, TAU))


static func _gruft_wings(w: World):
	var green = Color(0.55, 0.9, 0.7)
	# ---- Pilgergang und Lenes Kammer (Süd-Ost)
	_corridor_x(w, 6, 12, 2)
	_room(w, 12, -8, 34, 20, {"w": [[2, 6]], "e": [[2, 6]]})
	for x in [17.0, 23.0, 29.0]:
		for z in [-3.0, 13.0]:
			w.prop("sarcophagus", Vector3(x, 0, z), 0.0, Vector3.ONE, true)
	for x in [15.0, 31.0]:
		for z in [-5.0, 17.0]:
			w.prop("pillar", Vector3(x, 0, z), 0.0, Vector3(1, 0.95, 1), true)
	_candles(w, Vector3(23, 0, 18))
	_candles(w, Vector3(20, 0, -6.5))
	_bones(w, 12, -8, 34, 20, 26)
	_corridor_x(w, 34, 38, 2)
	_room(w, 38, -5, 52, 13, {"w": [[2, 6]]})
	for i in 4:
		w.prop("child_bed", Vector3(40.5 + i * 3.0, 0, 11), 0.0, Vector3.ONE, true)
	w.dungeon("shelf_large", Vector3(51.2, 1.2, 0), -PI / 2, 0.65)
	w.dungeon("shelves", Vector3(51.2, 1.2, 7), -PI / 2, 0.65)
	w.dungeon("table_long_decorated_A", Vector3(46, 0, -2.5), 0.0, 0.6, 0.9)
	_candles(w, Vector3(49, 0, -3.5))
	_candles(w, Vector3(39.5, 0, 9))
	w.npc("lene", Vector3(46, 0, 1.5), -PI / 2)
	w.item("g_glut3", Vector3(50, 0, 11), "glut", 2, "Glutsteine x2")

	# ---- Beinkammern (Ost)
	_corridor_x(w, 22, 28, 50)
	_room(w, 28, 36, 54, 68, {"w": [[50, 54]], "n": [[38, 42]]})
	for z in [43.0, 61.0]:
		for x in [34.0, 41.0, 48.0]:
			w.prop("ossuary_wall", Vector3(x, 0, z), 0.0, Vector3.ONE, true)
	for x in [34.0, 48.0]:
		w.prop("pillar", Vector3(x, 0, 52), 0.0, Vector3(1, 0.95, 1), true)
	w.prop("hanging_cage", Vector3(41, 1.0, 52), 0.0)
	_candles(w, Vector3(52, 0, 38.5))
	_candles(w, Vector3(30, 0, 66))
	_candles(w, Vector3(51, 0, 64))
	_bones(w, 28, 36, 54, 68, 45)
	w.enemy("ghoul", Vector3(44, 0.1, 47), -PI / 2)
	w.enemy("hollow", Vector3(33, 0.1, 57), PI)
	w.enemy("penitent", Vector3(47, 0.1, 65), PI)
	w.item("g_runes2", Vector3(52, 0, 66), "runes", 3600, "Verlorene Seele (3600 Runen)")

	# ---- Schädelhalle (Nordost)
	_corridor_z(w, 68, 74, 38)
	_corridor_x(w, 22, 28, 88)
	_room(w, 28, 74, 58, 110, {"w": [[88, 92]], "s": [[38, 42]]})
	w.prop("altar_blood", Vector3(46, 0, 92), PI / 2, Vector3.ONE * 1.3, true)
	_candles(w, Vector3(46, 1.8, 92), 2.0)
	for i in 10:
		var a = i * TAU / 10
		w.prop("pillar", Vector3(44 + sin(a) * 10, 0, 92 + cos(a) * 12), 0.0, Vector3(1, 0.95, 1), true)
	for z in [78.0, 84.0, 96.0, 102.0]:
		w.prop("coffin", Vector3(56.4, 0, z), 0.0, Vector3.ONE, true)
		w.prop("ossuary_wall", Vector3(57.3, 0, z + 3), -PI / 2, Vector3.ONE)
	_candles(w, Vector3(30, 0, 108))
	_candles(w, Vector3(55, 0, 76))
	_bones(w, 28, 74, 58, 110, 60)
	w.enemy("brute", Vector3(50, 0.1, 100), PI)
	w.enemy("wraith", Vector3(34, 0.1, 104), PI)
	w.enemy("priest", Vector3(52, 0.1, 80), -PI / 2)
	w.enemy("ghoul", Vector3(36, 0.1, 84), 0.0)
	w.chest("g_kiste2", Vector3(55, 0, 108), PI, "glut", 3, "Glutsteine x3")

	# ---- Atemarchiv (West)
	_corridor_x(w, -22, -16, 68)
	_room(w, -46, 56, -22, 88, {"e": [[68, 72]], "n": [[-36, -32]]}, 7.0, "brick_dark", "wood")
	for z in [59.0, 65.0, 77.0, 83.0]:
		for x in [-44.8, -23.2]:
			w.dungeon("shelf_large", Vector3(x, 0.2, z), PI / 2 if x < -30 else -PI / 2, 0.7, 0.6)
			w.dungeon("shelves", Vector3(x, 2.6, z), PI / 2 if x < -30 else -PI / 2, 0.7)
	for x in [-38.0, -30.0]:
		for z in [64.0, 76.0]:
			w.dungeon("table_long_decorated_A", Vector3(x, 0, z), PI / 2, 0.6, 0.9)
			w.dungeon("chair", Vector3(x + 1.6, 0, z), -PI / 2, 0.65)
			_candles(w, Vector3(x, 1.0, z - 1.0), 1.2)
	w.litter(-44, 58, -24, 86, 0, 40, "wood")
	w.enemy("priest", Vector3(-42, 0.1, 71), PI / 2)
	w.enemy("cultist", Vector3(-34, 0.1, 82), PI)
	w.chest("g_archiv", Vector3(-43, 0, 86), PI / 2, "tropfen", 1, "Goldene Träne (stärkere Flaschen)")

	# ---- Versunkenes Ossuarium (Nordwest): Halle des Knochenritters
	_corridor_z(w, 88, 96, -36)
	_corridor_x(w, -18, -11, 100)
	_room(w, -52, 96, -18, 132, {"e": [[100, 104]], "s": [[-36, -32]]}, 8.0)
	for x in [-46.0, -24.0]:
		for z in [104.0, 114.0, 124.0]:
			w.prop("pillar", Vector3(x, 0, z), 0.0, Vector3(1.2, 1.1, 1.2), true)
	for i in 8:
		var x = -48.0 + i * 3.8
		w.prop("ossuary_wall", Vector3(x, 0, 131.2), PI, Vector3.ONE, true)
		w.prop("ossuary_wall", Vector3(x, 3.0, 131.4), PI, Vector3.ONE)
	for z in [106.0, 112.0, 120.0]:
		w.prop("sarcophagus", Vector3(-50.5, 0, z), PI / 2, Vector3.ONE, true)
	_candles(w, Vector3(-50, 0, 98), 1.8)
	_candles(w, Vector3(-21, 0, 129), 1.8)
	_candles(w, Vector3(-50, 0, 129), 1.8)
	_light(w, Vector3(-35, 5, 116), green, 1.6, 16.0)
	_bones(w, -52, 96, -18, 132, 80)
	w.enemy("knochenritter", Vector3(-36, 0.1, 118), PI)
	w.chest("g_ritter", Vector3(-35, 0, 129), PI, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	for p in [Vector3(42, 0.3, 52), Vector3(44, 0.3, 92), Vector3(-35, 0.3, 114)]:
		w.mist(p, Vector3(20, 2.0, 20), 0.14, Color(0.45, 0.66, 0.55))
	# Grabschmuck in den alten Hallen
	w.litter(-13, 23, 13, 45, 0, 40, "bone")
	w.litter(-15, 57, 15, 83, 0, 40, "bone")
	w.litter(18.5, 40, 21.5, 116, 0, 30, "bone")
	w.litter(-10, 95, 10, 127, 0, 30, "stone")


# ---------------------------------------------------------------- Die Hundert-Tage-Felder

static func felder(w: World):
	w.environment({"top": Color(0.09, 0.065, 0.07), "hor": Color(0.62, 0.17, 0.07), "amb": Color(0.62, 0.5, 0.46), "amb_e": 1.5,
		"sun": Color(1.0, 0.46, 0.25), "sun_e": 2.0, "sun_rot": Vector3(-0.45, 3.9, 0), "fog": Color(0.27, 0.16, 0.13), "fog_d": 0.011, "vol_d": 0.012, "fog_sky": 0.2, "exposure": 1.3})
	w.kill_y = -20

	w.floor_(-40, -9, 40, 129, 0.0, "ground", 2.0)
	w.box(Vector3(0, -0.23, 16), Vector3(6, 0.5, 48), "gravel", Vector3.ZERO, false)
	# Feldrand: Felswände
	_side(w, true, -9, -40, 40, [], 9.0, "rock_dark", 2.0)
	_side(w, false, -40, -9, 129, [[6, 14], [70, 80]], 9.0, "rock_dark", 2.0, false)
	_side(w, false, 40, -9, 129, [[50, 58], [90, 97]], 9.0, "rock_dark", 2.0, false)
	_side(w, true, 128, -40, 40, [[-3.5, 3.5]], 9.0, "rock_dark", 2.0, false)
	for i in 44:
		var s = -1.0 if i % 2 == 0 else 1.0
		var z = -8.0 + (i / 2) * 6.4
		w.box(Vector3(s * w.rf(105, 110), 4, z), Vector3(w.rf(5, 8), w.rf(10, 18), w.rf(5, 8)), "rock_dark", Vector3(w.rf(-0.15, 0.15), w.rf(0, 3), w.rf(-0.15, 0.15)), false)

	# Feldrand-Lager
	w.portal(Vector3(0, 0, -7.5), 0.0, "Aschenhort", "hub", "start")
	w.spawn("f_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("f_rand", Vector3(4.5, 0, 1), "Feldrand")
	w.note("f1", Vector3(-4, 0, 4))
	w.prop("cart_burnt", Vector3(-9, 0, 2), 0.7, Vector3.ONE, true)

	# Erstes Feld
	_wheat(w, -31, 9, -5, 38, 0, 240)
	_wheat(w, 5, 9, 26, 38, 0, 200)
	_wheat(w, -39, -6, -12, 8, 0, 60)
	w.prop("scarecrow", Vector3(-12, 0, 18), 2.8)
	w.prop("scarecrow", Vector3(14, 0, 28), -2.6)
	w.prop("wreck_siege", Vector3(17, 0, 17), 0.5, Vector3.ONE, true)
	w.prop("cart_burnt", Vector3(-6, 0, 31), 2.0, Vector3.ONE, true)
	_gallows(w, Vector3(8, 0, 36), 0.3)
	for p in [Vector3(-9, 0, 16), Vector3(-7, 0, 20), Vector3(-11, 0, 22)]:
		w.enemy("burned", p + Vector3(0, 0.1, 0))
	w.enemy("firedog", Vector3(10, 0.1, 22))
	w.enemy("firedog", Vector3(13, 0.1, 24))
	w.enemy("reaper", Vector3(-18, 0.1, 30))
	w.enemy("penitent", Vector3(1, 0.1, 34))
	w.item("f_glut1", Vector3(21, 0, 15), "glut", 2, "Glutsteine x2")
	w.item("f_runes1", Vector3(-27, 0, 36), "runes", 3200, "Verlorene Seele (3200 Runen)")

	# Geheime Scheune
	w.wall(Vector2(-39, 18), Vector2(-32, 18), 0, 4.0, "brick_dark")
	w.wall(Vector2(-39, 26), Vector2(-32, 26), 0, 4.0, "brick_dark")
	w.wall(Vector2(-32, 18), Vector2(-32, 20), 0, 4.0, "brick_dark")
	w.wall(Vector2(-32, 24), Vector2(-32, 26), 0, 4.0, "brick_dark")
	_solid(w, Vector3(-35.6, 4.4, 22), Vector3(8.0, 0.4, 9.0), "wood")
	w.illusory_wall("f_secret", Vector3(-32, 2.1, 22), Vector3(0.82, 4.2, 4.0), "brick_dark")
	w.chest("f_scherbe", Vector3(-37.5, 0, 22), PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	_candles(w, Vector3(-38, 0, 24.5), 1.2)

	# Verbranntes Dorf auf der Anhöhe (y = 2.5)
	w.floor_(-39, 46, 27.5, 90, 2.5, "ground", 2.6)
	w.side(false, -39, 46, 70, [], 1.1, "rock_dark", 2.5)
	w.side(false, -39, 80, 90, [], 1.1, "rock_dark", 2.5)
	for x in [0.0, -24.0]:
		w.stairs(Vector3(x, 0, 39.5), Vector3(x, 2.5, 46), 9.0, "gravel")
		w.stairs(Vector3(x, 0, 96.5), Vector3(x, 2.5, 90), 9.0, "gravel")
	w.box(Vector3(0, 2.32, 68), Vector3(6, 0.4, 44), "gravel", Vector3.ZERO, false)
	for h in [[-13.0, 54.0, 1.6], [12.0, 57.0, -1.5], [-28.0, 66.0, 1.3], [15.0, 72.0, -1.8], [-13.0, 78.0, 1.5], [17.0, 85.0, -1.4], [-32.0, 84.0, 0.3]]:
		_house(w, Vector3(h[0], 2.5, h[1]), h[2])
	for p in [Vector3(-8, 2.5, 60), Vector3(7, 2.5, 66), Vector3(-18, 2.5, 72), Vector3(20, 2.5, 63)]:
		w.prop("burnt_beam", p, w.rf(0, TAU), Vector3.ONE, true)
	_gallows(w, Vector3(-9, 2.5, 68), PI / 2)
	_gallows(w, Vector3(8, 2.5, 78), PI / 2)
	w.prop("cart_burnt", Vector3(6, 2.5, 50), 0.4, Vector3.ONE, true)
	_wheat(w, -38, 47, -18, 62, 2.5, 90)
	w.enemy("cultist", Vector3(-6, 2.6, 57))
	w.enemy("archer", Vector3(10, 2.6, 64))
	w.enemy("archer", Vector3(-22, 2.6, 60))
	w.enemy("brute", Vector3(0, 2.6, 72))
	w.enemy("penitent", Vector3(-16, 2.6, 66), PI / 2)
	w.enemy("knight", Vector3(19, 2.6, 79))
	w.enemy("priest", Vector3(22, 2.6, 79))
	w.enemy("burned", Vector3(-25, 2.6, 75))
	w.enemy("burned", Vector3(-22, 2.6, 77))
	w.item("f_tropfen", Vector3(22, 2.5, 88), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.item("f_knives", Vector3(-36, 2.5, 70), "knives", 5, "Wurfmesser x5")
	w.note("f2", Vector3(-9, 2.5, 57))
	w.bonfire("f_dorf", Vector3(-6, 2.5, 86), "Das verbrannte Dorf")

	# Hohlweg im Osten, Gitter nach Süden = Abkürzung
	_side(w, false, 28, 10, 102, [[91, 98]], 9.0, "rock_dark", 1.2, false)
	_side(w, true, 10, 28, 40, [[29.9, 34.1]], 6.0, "rock_dark", 1.2, false)
	w.gate_and_lever("f_short", Vector3(32, 0, 10), 0.0, Vector3(36, 0, 13))
	w.enemy("firedog", Vector3(34, 0.1, 55))
	w.enemy("cultist", Vector3(34, 0.1, 30), 0.0)
	w.item("f_glut2", Vector3(38, 0, 70), "glut", 2, "Glutsteine x2")
	for z in [24.0, 46.0, 68.0, 90.0]:
		w.prop("burnt_beam", Vector3(38, 0, z), w.rf(0, TAU))

	# Scheiterhaufen-Feld
	var n = 0
	for z in [103.0, 115.0]:
		for x in [-24.0, -16.0, -8.0, 8.0, 16.0, 24.0]:
			w.prop("pyre", Vector3(x, 0, z), w.rf(0, TAU), Vector3.ONE, true)
			if n % 4 == 1:
				Fx.fire(w.deco, Vector3(x, 1.6, z), 1.8, Color(1.0, 0.4, 0.08), true)
			n += 1
	for x in [-33.0, -29.0, 32.0]:
		_wheel(w, Vector3(x, 0, 110), 0.2 * x)
	_gallows(w, Vector3(-33, 0, 122), 0.0)
	_wheat(w, -38, 98, -28, 125, 0, 60)
	_wheat(w, 27, 112, 38, 126, 0, 50)
	w.enemy("reaper", Vector3(-4, 0.1, 110))
	w.enemy("reaper", Vector3(20, 0.1, 110))
	w.enemy("burned", Vector3(-19, 0.1, 108))
	w.enemy("burned", Vector3(-22, 0.1, 110))
	w.enemy("burned", Vector3(-19, 0.1, 112))
	w.enemy("knight", Vector3(3, 0.1, 122))
	w.enemy("firedog", Vector3(-30, 0.1, 118))
	w.note("f3", Vector3(6, 0, 124))
	for x in [-5.0, 5.0]:
		w.brazier(Vector3(x, 0, 125.5))

	# Arena
	var c = Vector3(0, 0, 162)
	w.floor_(-30, 128, 30, 134, -0.05, "ground", 1.0)
	w.arena(c, 24.0, 128.0, {"mat": "rock_dark", "floor": "ground", "h": 11.0, "deco": "pyre"})
	for i in 36:
		var a = i * TAU / 36
		if abs(angle_difference(a, PI)) < 0.45:
			continue
		var d = Vector3(sin(a), 0, cos(a))
		w.box(c + d * 28.0 + Vector3(0, 3.5, 0), Vector3(5.5, w.rf(12, 19), 3.5), "rock_dark", Vector3(0, a, 0), false)
	for i in 60:
		var a = w.rf(0, TAU)
		w.deco_box(c + Vector3(sin(a), 0, cos(a)) * w.rf(14, 22) + Vector3(0, 0.05, 0), Vector3(w.rf(0.5, 2.2), 0.09, 0.14), "wood", Vector3(0, w.rf(0, TAU), 0))
	w.fog(Vector3(0, 0, 131), 7.6, "prinz", c + Vector3(0, 0.1, 9), c, 23.6)
	if G.flag("boss_prinz"):
		w.bonfire("f_prinz", c + Vector3(0, 0, 9), "Thron aus Asche")
	_felder_wings(w)
	_felder_way(w)

	for p in [Vector3(-18, 0.5, 24), Vector3(14, 0.5, 30), Vector3(-10, 3.0, 70), Vector3(0, 0.5, 109)]:
		w.mist(p, Vector3(24, 2.5, 20), 0.07, Color(0.55, 0.42, 0.36))
	w.make_weather("ember")


# Hauptweg: Palisade vor dem Dorf (Umweg durch den Obstgarten, Riegel an der Mühle),
# Feuerwand vor dem Scheiterhaufenfeld (Schleuse am trockenen Fluss)
static func _felder_way(w: World):
	w.wall(Vector2(-39.2, 38.6), Vector2(27.6, 38.6), 0.0, 4.6, "wood", 0.7)
	for i in 44:
		var x = -38.5 + i * 1.5
		w.deco_box(Vector3(x, 5.0 + 0.2 * (i % 3), 38.6), Vector3(0.35, 1.1, 0.35), "wood", Vector3(0, PI / 4, 0))
	w.tablet(Vector3(3.5, 0, 36.2), PI, "Brett an der Palisade", ["Das Dorf lässt keinen mehr ein. Zu viele kamen brennend.", "Wer doch muss: durch den Obstgarten im Westen. Den Riegel am Westtor hebt die Winde bei der Mühle."])
	w.hint(Vector3(0, 0, 33), 6.0, "Eine Palisade versperrt das Dorf. Im Westen liegt der Obstgarten.")
	var b1 = ["f_dorf", "f_prinz"]
	w.stairs(Vector3(-46.5, 0, 75), Vector3(-39, 2.5, 75), 10.4, "gravel")
	w.barrier("fe_west", Vector3(-39.4, 2.5, 75), PI / 2, 10.6, 5.0, "holz", b1)
	w.lever("fe_west", Vector3(-84, 0, 58.5), "Die alte Mühle ächzt. Im Osten hebt sich der Riegel des Westtors.", "Mühlenwinde drehen", "winde", b1)
	w.locked_hint("fe_west", Vector3(-41, 2.0, 75), "Westtor untersuchen", "Verriegelt. Ein Seil führt nach Westen, zur alten Mühle.", b1)
	var b2 = ["f_prinz"]
	w.barrier("fe_feuer", Vector3(0, 0, 100.5), 0.0, 80.0, 4.0, "feuer", b2)
	w.tablet(Vector3(4.5, 0, 97.8), PI, "Angekohlter Pfahl", ["Das Feuer brennt, seit die Sonne steht. Niemand kommt hindurch.", "Nur die Schleuse am trockenen Fluss im Osten könnte es ertränken. Der Weg führt durch den Hohlweg."])
	w.hint(Vector3(0, 0, 96), 6.0, "Eine Feuerwand. Suche im Osten die Schleuse am trockenen Fluss.")
	w.lever("fe_feuer", Vector3(70, 0, -3.5), "Die Schleuse bricht auf. Wasser stürzt durchs Flussbett, und die Feuerwand erstickt.", "Schleusenrad drehen", "winde", b2)
	for x in [66.0, 74.0]:
		w.box(Vector3(x, 1.8, -7.0), Vector3(1.4, 3.6, 1.6), "brick_dark")
	w.deco_box(Vector3(70, 3.8, -7.0), Vector3(10.0, 0.5, 1.0), "wood")
	var gate = w.deco_box(Vector3(70, 1.2, -7.2), Vector3(6.6, 2.4, 0.3), "wood")
	gate.set_meta("dynamic", true)
	w.when_open("fe_feuer", b2, func(_a: bool):
		gate.position.y = 3.4
		w.water(65.5, -6.5, 74.5, 128.0, 0.07, Color(0.09, 0.16, 0.2))
		w.water(-39.0, 99.0, 39.0, 102.0, 0.07, Color(0.09, 0.16, 0.2)))


static func _tent(w: World, pos: Vector3, yaw: float, cloth: = "cloth"):
	var b = Basis(Vector3.UP, yaw)
	for s in [-1.0, 1.0]:
		var m = w.deco_box(pos + b * Vector3(s * 0.85, 1.05, 0), Vector3(0.08, 2.7, 3.2), "wood", Vector3(0, yaw, s * 0.68))
		m.get_child(0).material_override = Lib.named(cloth)
	w.deco_box(pos + Vector3(0, 2.15, 0), Vector3(0.14, 0.14, 3.5), "wood", Vector3(0, yaw, 0))
	w.box(pos + b * Vector3(0, 0.9, -0.3), Vector3(1.9, 1.8, 2.4), "wood", Vector3(0, yaw, 0), true, false)


static func _felder_wings(w: World):
	var red = Color(1.0, 0.45, 0.15)
	# ---- Westen: verbrannter Obstgarten und Windmühle
	w.floor_(-100, -9, -40, 129, 0.0, "ground", 2.0)
	_side(w, true, -9, -100, -40, [], 9.0, "rock_dark", 2.0)
	_side(w, true, 129, -100, -40, [], 9.0, "rock_dark", 2.0)
	_side(w, false, -100, -9, 129, [], 9.0, "rock_dark", 2.0)
	var i = 0
	for x in range(-90, -48, 8):
		for z in range(-2, 34, 8):
			i += 1
			w.nature("DeadTree_%d" % (1 + i % 4), Vector3(x + w.rf(-1, 1), 0, z + w.rf(-1, 1)), w.rf(0.7, 1.1), -100.0, 0.45)
	_wheat(w, -98, 36, -72, 66, 0, 260)
	_wheat(w, -66, 92, -44, 126, 0, 180)
	_wheat(w, -98, -7, -42, 34, 0, 100)
	# Mühle
	var m = Vector3(-84, 0, 52)
	w.box(m + Vector3(0, 5, 0), Vector3(7, 10, 7), "brick_dark")
	w.box(m + Vector3(0, 10.8, 0), Vector3(5.6, 1.8, 5.6), "wood", Vector3.ZERO, false)
	for k in 4:
		var a = k * PI / 2 + 0.5
		w.deco_box(m + Vector3(3.8, 9.5, 0) + Vector3(0, cos(a), sin(a)) * 3.6, Vector3(0.2, 7.2, 0.35), "wood", Vector3(a, 0, 0))
		w.deco_box(m + Vector3(3.8, 9.5, 0) + Vector3(0, cos(a), sin(a)) * 4.6, Vector3(0.08, 4.0, 1.4), "wood", Vector3(a, 0, 0))
	# Gehöft
	for h in [[-60.0, 46.0, 0.4], [-52.0, 62.0, -1.2], [-90.0, 88.0, 1.6], [-72.0, 100.0, 3.0]]:
		_house(w, Vector3(h[0], 0, h[1]), h[2])
	for p in [Vector3(-56, 0, 52), Vector3(-66, 0, 94), Vector3(-82, 0, 96), Vector3(-48, 0, 84)]:
		w.prop("cart_burnt", p, w.rf(0, TAU), Vector3.ONE, true)
	for x in range(-96, -44, 3):
		w.hw("fence" if x % 4 != 0 else "fence_broken", Vector3(x, 0, 34.5), 0.0, 0.75)
	for p in [Vector3(-62, 0, 14), Vector3(-78, 0, 76), Vector3(-50, 0, 104)]:
		w.prop("scarecrow", p, w.rf(0, TAU))
	_gallows(w, Vector3(-70, 0, 74), 0.4)
	for k in 6:
		w.prop("pyre", Vector3(-96.5, 0, 90.0 + k * 6.0), k, Vector3.ONE, true)
	for p in [Vector3(-46, 0, 10), Vector3(-46, 0, 75), Vector3(-76, 0, 58), Vector3(-92, 0, 112)]:
		w.brazier(p, red)
	w.litter(-99, -8, -42, 128, 0, 200, "stone")
	w.litter(-99, -8, -42, 128, 0, 150, "grass")
	w.litter(-95, 70, -46, 110, 0, 40, "wood")
	w.enemy("aschekoloss", Vector3(-70, 0.1, 114), PI / 2)
	w.enemy("burned", Vector3(-62, 0.1, 24), PI / 2)
	w.enemy("burned", Vector3(-66, 0.1, 28), PI / 2)
	w.enemy("firedog", Vector3(-84, 0.1, 18), PI / 2)
	w.enemy("reaper", Vector3(-88, 0.1, 64), PI / 2)
	w.enemy("spear", Vector3(-60, 0.1, 78), PI / 2)
	w.enemy("burned", Vector3(-78, 0.1, 104), 0.0)
	w.item("f_muehle", Vector3(-90, 0, 52), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.item("f_runes2", Vector3(-97, 0, 4), "runes", 3800, "Verlorene Seele (3800 Runen)")
	w.chest("f_koloss", Vector3(-95, 0, 124), PI, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")

	# ---- Osten: ausgetrockneter Fluss und Flüchtlingslager
	w.floor_(40, -9, 100, 129, 0.0, "ground", 2.0)
	_side(w, true, -9, 40, 100, [], 9.0, "rock_dark", 2.0)
	_side(w, true, 129, 40, 100, [], 9.0, "rock_dark", 2.0)
	_side(w, false, 100, -9, 129, [], 9.0, "rock_dark", 2.0)
	w.deco_box(Vector3(70, 0.012, 60), Vector3(9, 0.03, 137), "gravel")
	for k in 90:
		var s = -1.0 if k % 2 == 0 else 1.0
		var z = -7.0 + k * 1.5
		if abs(z - 54) < 5 or abs(z - 100) < 5 or abs(z - 20) < 5:
			continue
		w.prop("rock%d" % (k % 4), Vector3(70 + s * w.rf(4.6, 6.0), -0.2, z), w.rf(0, TAU), Vector3.ONE * w.rf(0.4, 0.9), false, {"stone": "rock_dark"})
	for z in [20.0, 100.0]:
		for x in [66.0, 74.0]:
			w.box(Vector3(x, 0.8, z - 2.2), Vector3(0.3, 1.6, 0.3), "wood")
			w.box(Vector3(x, 0.8, z + 2.2), Vector3(0.3, 1.6, 0.3), "wood")
		w.deco_box(Vector3(70, 0.04, z), Vector3(9, 0.08, 4.4), "wood")
	for k in [[82.0, 16.0, 0.3], [90.0, 22.0, -0.5], [84.0, 30.0, 1.8], [92.0, 40.0, 0.0], [80.0, 42.0, 2.5]]:
		_tent(w, Vector3(k[0], 0, k[1]), k[2], "cloth" if int(k[0]) % 4 == 0 else "leather")
	for p in [Vector3(86, 0, 26), Vector3(86, 0, 37)]:
		w.brazier(p, red)
		for k in 4:
			w.dungeon(["stool", "barrel_small", "box_small", "keg"][k], p + Vector3(cos(k * 1.6) * 2.2, 0, sin(k * 1.6) * 2.2), k, 0.7)
	for h in [[84.0, 72.0, -1.4], [54.0, 84.0, 1.3], [90.0, 112.0, -1.6], [52.0, 16.0, 1.4]]:
		_house(w, Vector3(h[0], 0, h[1]), h[2])
	_wheat(w, 76, 82, 98, 108, 0, 200)
	_wheat(w, 42, 100, 64, 126, 0, 160)
	_wheat(w, 76, -7, 98, 6, 0, 60)
	_gallows(w, Vector3(58, 0, 40), PI / 2)
	_gallows(w, Vector3(58, 0, 46), PI / 2)
	w.prop("wreck_siege", Vector3(86, 0, 58), 0.8, Vector3.ONE, true)
	w.prop("wreck_siege", Vector3(52, 0, 68), 2.2, Vector3.ONE, true)
	for k in 14:
		w.nature("DeadTree_%d" % (1 + k % 4), Vector3(96.0 if k % 2 == 0 else 43.5, 0, -3.0 + k * 9.6), w.rf(0.8, 1.2), -100.0, 0.45)
	for x in [56.0, 62.0, 80.0, 86.0]:
		_wheel(w, Vector3(x, 0, 122), x)
	for p in [Vector3(45, 0, 54), Vector3(45, 0, 100), Vector3(76, 0, 90), Vector3(66, 0, 4)]:
		w.brazier(p, red)
	w.litter(41, -8, 99, 128, 0, 220, "stone")
	w.litter(41, -8, 99, 128, 0, 130, "grass")
	w.litter(66, -8, 74, 128, 0, 40, "bone")
	w.enemy("burned", Vector3(70, 0.1, 34), PI)
	w.enemy("cultist", Vector3(78, 0.1, 62), -PI / 2)
	w.enemy("knight", Vector3(70, 0.1, 80), PI)
	w.enemy("firedog", Vector3(88, 0.1, 92), PI)
	w.enemy("archer", Vector3(92, 0.1, 66), -PI / 2)
	w.enemy("reaper", Vector3(56, 0.1, 110), PI)
	w.enemy("brute", Vector3(84, 0.1, 118), PI)
	w.item("f_glut3", Vector3(96, 0, 14), "glut", 3, "Glutsteine x3")
	w.item("f_knives2", Vector3(96, 0, 124), "knives", 8, "Wurfmesser x8")
	w.chest("f_lager", Vector3(95, 0, 34), -PI / 2, "glut", 3, "Glutsteine x3")
	w.litter(-31, -8, 27, 8, 0, 40, "grass")
	w.litter(-37, 47, 26, 89, 2.5, 90, "stone")
	w.npc("hedda", Vector3(-11, 0, -3), 0.8)


