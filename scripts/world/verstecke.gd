class_name Verstecke
# Die Verstecke der Waffentruhen: Geheimkammern, Simse, Stege und die Spuren davor.
# Die Truhen selbst stehen in Areas.WEAPON_CHESTS. Bewusst ohne w.rf, damit sich die
# gewürfelte Ausstattung der Gebiete nicht verschiebt.


static func add(w: World):
	match w.area:
		"vorstadt": _vorstadt(w)
		"mond": _mond(w)
		"gruft": _gruft(w)
		"felder": _felder(w)
		"sturm": _sturm(w)
		"wald": _wald(w)
		"gipfel": _gipfel(w)


# ---------------------------------------------------------------- Helfer

# Schneidet eine Öffnung in bereits gebaute Wände (samt Zierleisten und unsichtbaren Sperren)
static func _oeffnung(w: World, cut: AABB):
	for parent in [w.nav, w.deco, w]:
		for n in parent.get_children():
			if not (n is Node3D):
				continue
			var size: = Vector3.ZERO
			var mi: MeshInstance3D = null
			var cs: CollisionShape3D = null
			for c in n.get_children():
				if c is MeshInstance3D and c.mesh == World.unit_box():
					mi = c
				elif c is CollisionShape3D and c.shape is BoxShape3D:
					cs = c
			if mi:
				size = mi.scale
			elif cs and n is StaticBody3D and n.get_child_count() == 1 and parent == w:
				size = cs.shape.size
			else:
				continue
			if absf(n.rotation.x) > 0.01 or absf(n.rotation.z) > 0.01:
				continue
			if absf(sin(n.rotation.y)) > 0.7:
				size = Vector3(size.z, size.y, size.x)
			var box_: = AABB(n.position - size / 2.0, size)
			if not box_.intersects(cut):
				continue
			var i: = box_.intersection(cut)
			var lo: = box_.position
			var hi: = box_.end
			for p in [[lo, Vector3(i.position.x, hi.y, hi.z)], [Vector3(i.end.x, lo.y, lo.z), hi],
					[Vector3(i.position.x, lo.y, lo.z), Vector3(i.end.x, hi.y, i.position.z)], [Vector3(i.position.x, lo.y, i.end.z), Vector3(i.end.x, hi.y, hi.z)],
					[Vector3(i.position.x, lo.y, i.position.z), Vector3(i.end.x, i.position.y, i.end.z)], [Vector3(i.position.x, i.end.y, i.position.z), Vector3(i.end.x, hi.y, i.end.z)]]:
				var d: Vector3 = p[1] - p[0]
				if d.x < 0.05 or d.y < 0.05 or d.z < 0.05:
					continue
				var m: Vector3 = (p[0] + p[1]) / 2.0
				if mi == null:
					w.blocker(m, d)
					continue
				var teil: = w.box(m, d, "stone", Vector3.ZERO, cs != null)
				for c in teil.get_children():
					if c is MeshInstance3D:
						c.material_override = mi.material_override
			parent.remove_child(n)
			n.queue_free()


# Niedergetretene Stelle im Weizen: die Halme im Umkreis verschwinden
static func _lichtung(w: World, at: Vector3, r: float):
	for n in w.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = n.multimesh
		for i in mm.instance_count:
			var t: = mm.get_instance_transform(i)
			var p: Vector3 = n.position + t.origin
			if Vector2(p.x - at.x, p.z - at.z).length() < r and absf(p.y - at.y) < 1.0:
				mm.set_instance_transform(i, Transform3D(t.basis * 0.3, t.origin))


# Überreste eines Menschen: Knochen, Schädel, ein Fetzen Tuch
static func _tote(w: World, p: Vector3, yaw: = 0.0):
	var b: = Basis(Vector3.UP, yaw)
	w.deco_box(p + Vector3(0, 0.03, 0), Vector3(0.75, 0.04, 1.3), "wood", Vector3(0, yaw, 0)).get_child(0).material_override = Lib.named("cloth_red")
	w.hw("skull", p + b * Vector3(0, 0.08, 0.8), yaw + 0.5, 0.45, 0.0, Color(0.6, 0.55, 0.45))
	for k in [[-0.25, 0.2, 0.3], [0.3, -0.1, 1.9], [0.0, -0.45, 1.2], [-0.15, -0.8, 0.1], [0.2, -0.85, -0.2]]:
		w.hw("bone_A", p + b * Vector3(k[0], 0.09, k[1]), yaw + k[2], 0.8, 0.0, Color(0.55, 0.5, 0.42))


static func _holz(w: World, x0: float, z0: float, x1: float, z1: float, y: float):
	w.floor_(x0, z0, x1, z1, y, "wood", 0.4)


static func _fels(w: World, p: Vector3, s: Vector3, yaw: = 0.0, mat: = "rock_dark"):
	w.prop("rock%d" % (absi(int(p.x + p.z)) % 4), p, yaw, s, false, {"stone": mat})


# ---------------------------------------------------------------- Vorstadt

static func _vorstadt(w: World):
	# Henkersbeil: die Kammer des Henkers, westlich hinter der Ruine im Marktviertel
	_oeffnung(w, AABB(Vector3(-60.8, 0.02, 79), Vector3(1.6, 4.6, 4)))
	Geheim._kammer(w, "v_waffe_henker", -70, 76, -60, 85, 0.0, "e", [79.0, 83.0], "brick_dark", "cobble")
	w.deco_box(Vector3(-65, 0.35, 78.2), Vector3(0.9, 0.7, 0.9), "wood", Vector3(0, 0.4, 0))
	w.deco_box(Vector3(-65, 0.015, 78.6), Vector3(1.6, 0.02, 1.4), "cobble").get_child(0).material_override = Lib.named("cloth_red")
	w.prop("w_axe", Vector3(-65, 0.75, 78.2), 0.3)
	_tote(w, Vector3(-64, 0, 83.4), 1.4)
	Areas2._candles(w, Vector3(-69, 0, 77.2), 1.1)
	# Spur davor: Kerzen und Knochen an der Wand
	w.dungeon("candle_triple", Vector3(-59.1, 0, 78.4), 0.3, 0.6)
	w.hw("skull", Vector3(-59.0, 0.05, 83.3), 1.2, 0.45, 0.0, Color(0.6, 0.55, 0.45))
	w.glow(Vector3(-59.2, 1.0, 80.5), Color(1.0, 0.45, 0.2), 0.7, 4.0)

	# Klagenadel: ein Steg führt vom Dachweg hinter das hohe Haus
	_holz(w, 31.8, 72.0, 37.2, 75.0, 6.0)
	_holz(w, 37.0, 71.0, 43.0, 80.0, 6.0)
	w.box(Vector3(40, 2.8, 75.5), Vector3(5.6, 5.6, 8.6), "brick_dark", Vector3.ZERO, false)
	for k in [[Vector3(32, 6, 72), Vector3(37, 6, 72)], [Vector3(32, 6, 75), Vector3(37, 6, 75)], [Vector3(37, 6, 75), Vector3(37, 6, 80)],
			[Vector3(37, 6, 80), Vector3(43, 6, 80)], [Vector3(43, 6, 71), Vector3(43, 6, 80)], [Vector3(37, 6, 71), Vector3(43, 6, 71)]]:
		w.balustrade(k[0], k[1])
	_tote(w, Vector3(39, 6, 78.4), 2.0)
	w.dungeon("candle_triple", Vector3(42.2, 6, 78.9), 0.0, 0.7)
	w.dungeon("candle_triple", Vector3(32.6, 6, 74.4), 1.0, 0.45)
	w.glow(Vector3(41, 7.4, 77.5), Color(1.0, 0.6, 0.3), 1.2, 6.0)


# ---------------------------------------------------------------- Mondscheingarten

static func _mond(w: World):
	var blau: = Color(0.55, 0.75, 1.0)
	# Mondsichel: hinter der Hecke in der Südostecke des Wintergartens
	w.wall(Vector2(25.5, 4.0), Vector2(25.5, 9.9), 0.0, 2.2, "brick_blue")
	w.wall(Vector2(25.5, 9.6), Vector2(31.3, 9.6), 0.0, 2.2, "brick_blue")
	for p in [Vector3(27.0, 0, 10.4), Vector3(29.6, 0, 10.4), Vector3(24.7, 0, 6.0)]:
		w.nature("Bush_Common", p, 0.6, p.x)
	w.dungeon("stool", Vector3(29.6, 0, 5.2), 0.4, 0.7)
	w.prop("w_axe", Vector3(29.6, 0.6, 5.2), 1.2)
	w.lantern(Vector3(26.6, 0, 8.4), blau, 1.0)

	# Sternenstab: die Sternkammer hinter der Ostmauer des oberen Sternengartens
	_oeffnung(w, AABB(Vector3(71.3, 5.02, 120.5), Vector3(1.4, 4.6, 4)))
	Geheim._kammer(w, "m_waffe_stern", 72, 118, 81, 127, 5.0, "w", [120.5, 124.5], "brick_blue", "cobble_snow", 4.4, 4.0)
	w.deco_box(Vector3(78.5, 5.9, 125.4), Vector3(0.18, 0.18, 2.2), "iron", Vector3(-0.6, 0.5, 0))
	w.deco_box(Vector3(78.5, 5.4, 125.4), Vector3(0.12, 0.9, 0.12), "wood")
	w.dungeon("table_medium_broken", Vector3(74.5, 5, 119.6), 0.4, 0.55, 0.5)
	for p in [Vector3(74, 7.6, 126), Vector3(77, 8.3, 122), Vector3(79.5, 7.2, 119), Vector3(75.5, 8.6, 120)]:
		w.deco_box(p, Vector3(0.07, 0.07, 0.07), "iron").get_child(0).material_override = Lib.named("cloth_white")
	w.glow(Vector3(77, 7.8, 122.5), blau, 1.6, 8.0)
	_tote(w, Vector3(79.2, 5, 119.6), 0.6)
	# Spur davor: ein blauer Schimmer und eine Laterne an der Mauer
	w.lantern(Vector3(70.6, 5, 119.2), blau, 1.0)
	w.glow(Vector3(71.2, 6.0, 122.5), blau, 0.8, 4.0)

	# Seelensense: ein erfrorener Schnitter in der westlichsten Sackgasse des Frostlabyrinths
	_tote(w, Vector3(-58.4, 0, 110.3), 0.2)
	for k in [[-59.2, 106.8, 0.7], [-56.9, 106.9, 0.5], [-59.3, 111.8, 0.9]]:
		w.prop("icespike", Vector3(k[0], 0, k[1]), k[0], Vector3.ONE * k[2])
	w.hw("gravemarker_A", Vector3(-59.2, 0, 108.0), PI / 2, 1.0, 0.0)
	w.glow(Vector3(-58.0, 1.6, 108.5), blau, 1.1, 5.0)


# ---------------------------------------------------------------- Gruft

static func _gruft(w: World):
	var green: = Color(0.55, 0.9, 0.7)
	# Grabklinge: das Rittergrab hinter der Westwand der Knochenritterhalle
	_oeffnung(w, AABB(Vector3(-52.8, 0.02, 114.5), Vector3(1.6, 4.6, 3)))
	Geheim._kammer(w, "g_waffe_rittergrab", -62, 111, -52, 121, 0.0, "e", [114.5, 117.5], "brick_dark", "cobble")
	w.prop("sarcophagus", Vector3(-58.5, 0, 119), PI / 2, Vector3.ONE, true)
	w.prop("statue_knight", Vector3(-60.8, 0, 113), PI / 2, Vector3.ONE * 0.9, true)
	Areas2._candles(w, Vector3(-60.8, 0, 119.6), 1.2)
	w.glow(Vector3(-58, 2.6, 116), green, 1.0, 7.0)
	w.dungeon("candle_triple", Vector3(-51.1, 0, 113.9), 0.0, 0.6)
	w.glow(Vector3(-51.2, 1.0, 116), Color(1.0, 0.6, 0.3), 0.7, 3.5)

	# Beinschmetterer: in der Südnische der Beinkammern, hinter der Beinwand
	_tote(w, Vector3(43.2, 0, 38.2), 1.5)
	w.prop("skull_pile", Vector3(38.6, 0, 37.6), 0.7)
	w.prop("bone_pile", Vector3(39.0, 0, 39.3), 2.1)
	w.dungeon("candle_triple", Vector3(42.6, 0, 37.0), 0.0, 0.7)
	w.glow(Vector3(41, 1.5, 38.5), Color(1.0, 0.62, 0.3), 1.0, 5.0)


# ---------------------------------------------------------------- Hundert-Tage-Felder

static func _felder(w: World):
	# Feldsonne: der gefallene Ritter im Weizen, ganz im Südwesten
	_lichtung(w, Vector3(-94.6, 0, -4.6), 1.7)
	_tote(w, Vector3(-94.0, 0, -4.6), -1.2)
	w.deco_box(Vector3(-95.8, 1.4, -5.6), Vector3(0.12, 2.8, 0.12), "wood", Vector3(0.06, 0, -0.12))
	var fahne: = w.deco_box(Vector3(-95.3, 2.4, -5.6), Vector3(0.8, 0.7, 0.03), "wood", Vector3(0, 0, -0.12))
	fahne.get_child(0).material_override = Lib.named("cloth_red")
	w.prop("w_longsword", Vector3(-93.5, 0.1, -3.6), 1.0)
	w.glow(Vector3(-94.8, 1.4, -4.5), Color(1.0, 0.75, 0.3), 1.0, 5.0)

	# Erntelaterne: eine schiefe Laterne mitten im Weizen hinter dem Fluss
	_lichtung(w, Vector3(46.0, 0, 121.0), 1.5)
	w.hw("post_lantern", Vector3(47.2, 0, 121.8), -2.2, 1.15, 0.22)
	w.glow(Vector3(46.4, 2.2, 121.2), Color(1.0, 0.72, 0.3), 1.6, 7.0)
	w.plant("v_ballen", Vector3(44.2, 0, 122.4), 0.9, 0.8, 0.7)


# ---------------------------------------------------------------- Sturmfeste

static func _sturm(w: World):
	# Gewitterhammer: Orins Versteck hinter Felsen am Nordende der Schmiede
	w.box(Vector3(16.8, 3.7, 41.3), Vector3(4.6, 2.4, 1.0), "rock_dark", Vector3.ZERO, true, false)
	for i in 4:
		_fels(w, Vector3(15.0 + i * 1.25, 2.4, 41.3), Vector3(1.0, 1.9 + 0.4 * (i % 2), 0.9), i * 1.3)
	w.dungeon("keg", Vector3(18.2, 2.5, 43.0), 0.3, 0.55, 0.45)
	w.dungeon("box_small", Vector3(14.0, 2.5, 45.4), 0.8, 0.7)
	w.prop("w_maul", Vector3(18.3, 2.6, 45.4), 0.5)
	w.glow(Vector3(16.4, 3.8, 44.0), Color(0.55, 0.75, 1.0), 1.3, 5.0)

	# Sturmspieß: die letzte Wache hinter dem Nordostturm der Ostwehr
	_tote(w, Vector3(89.6, 12, 111.2), 0.1)
	w.prop("w_spear", Vector3(88.9, 12.1, 112.6), 0.4)
	w.dungeon("candle_triple", Vector3(91.0, 12, 115.0), 0.0, 0.6)
	w.glow(Vector3(90, 13.4, 114), Color(0.6, 0.78, 1.0), 1.0, 5.0)

	# Federklinge: ein schmaler Wehrsims außen an der Treppenmauer
	_oeffnung(w, AABB(Vector3(43.4, 12.02, 68), Vector3(1.2, 5.0, 3)))
	_holz(w, 44.0, 56.0, 47.0, 71.0, 12.0)
	_holz(w, 44.0, 49.0, 50.0, 56.0, 12.0)
	for z in [58.0, 66.0]:
		w.deco_box(Vector3(45.3, 10.8, z), Vector3(3.4, 0.25, 0.3), "wood", Vector3(0, 0, 0.6))
	w.box(Vector3(47, -4.0, 52.5), Vector3(3.6, 31, 3.6), "brick_dark", Vector3.ZERO, false)
	for k in [[Vector3(47, 12, 56), Vector3(47, 12, 71)], [Vector3(44, 12, 71), Vector3(47, 12, 71)], [Vector3(47, 12, 56), Vector3(50, 12, 56)],
			[Vector3(50, 12, 49), Vector3(50, 12, 56)], [Vector3(44, 12, 49), Vector3(50, 12, 49)], [Vector3(44, 12, 49), Vector3(44, 12, 58)]]:
		w.balustrade(k[0], k[1])
	_tote(w, Vector3(45.4, 12, 50.4), 1.2)
	w.dungeon("candle_triple", Vector3(49.2, 12, 49.8), 0.0, 0.6)
	w.glow(Vector3(47.5, 13.6, 52.0), Color(0.7, 0.85, 1.0), 1.3, 7.0)

	# Wetterzepter: die Wetterkammer hinter der Nordmauer der großen Halle
	_oeffnung(w, AABB(Vector3(-13, 6.02, 79.2), Vector3(4, 4.6, 1.6)))
	Geheim._kammer(w, "s_waffe_wetter", -16, 80, -6, 89, 6.0, "s", [-13.0, -9.0], "brick_dark", "cobble_wet")
	for x in [-14.5, -7.5]:
		w.deco_box(Vector3(x, 7.4, 87.6), Vector3(0.1, 2.8, 0.1), "iron")
		w.deco_box(Vector3(x, 8.9, 87.6), Vector3(0.35, 0.35, 0.35), "bronze", Vector3(0.6, 0.8, 0))
	w.glow(Vector3(-11, 8.4, 86), Color(0.6, 0.78, 1.0), 1.8, 8.0)
	w.dungeon("table_medium_broken", Vector3(-14.2, 6, 82.6), 1.2, 0.55, 0.5)
	_tote(w, Vector3(-8.0, 6, 84.0), 0.5)
	w.glow(Vector3(-11, 7.0, 79.0), Color(0.6, 0.78, 1.0), 0.8, 3.5)


# ---------------------------------------------------------------- Flüsterwald

static func _wald(w: World):
	# Wurzelschwert: im Schatten hinter dem Riesenbaum
	_tote(w, Vector3(-61.2, 0, 35.3), 0.4)
	for k in [[-61.8, 31.4, 1.0], [-60.0, 30.6, 0.7]]:
		w.plant("v_wald_pilz%d" % (1 + int(k[2] * 3) % 3), Vector3(k[0], 0, k[1]), k[2])
	w.glow(Vector3(-60.6, 1.4, 33.2), Color(0.45, 0.95, 0.6), 1.2, 5.0)

	# Weihrauchgeißel: die vergessene Aufbahrung in der Nordwestecke
	w.deco_box(Vector3(-69.5, 0.3, 118.0), Vector3(1.0, 0.6, 2.2), "stone")
	_tote(w, Vector3(-69.5, 0.6, 118.0), 0.0)
	Areas2._candles(w, Vector3(-71.2, 0, 121.4), 1.1)
	w.dungeon("candle_triple", Vector3(-68.0, 0, 121.6), 0.0, 0.7)
	w.hw("gravemarker_B", Vector3(-71.3, 0, 117.0), PI / 2, 1.1, 0.3)

	# Hainkeule: ein stiller Hain hinter dem südöstlichen Dickicht
	for k in [[69.0, -5.6, 0.7], [70.6, -0.5, 0.6], [61.0, -5.8, 0.55], [61.5, 1.2, 0.5]]:
		w.trunk(Vector3(k[0], 0, k[1]), k[2], 7.0 + k[2] * 4.0)
	_tote(w, Vector3(65.6, 0, -5.0), 1.6)
	w.glow(Vector3(65.5, 1.8, -2.8), Color(0.95, 0.8, 0.45), 1.3, 6.0)

	# Geweihstab: hinter den Felsen der Hirschlichtung
	for k in [[66.6, 121.6, 0.9], [69.6, 121.4, -0.4], [70.4, 118.8, 2.0]]:
		w.hw("skull", Vector3(k[0], 0.06, k[1]), k[2], 0.5, 0.0, Color(0.6, 0.55, 0.45))
	for x in [-0.45, 0.45]:
		w.deco_box(Vector3(68.0 + x, 1.5, 122.2), Vector3(0.09, 1.1, 0.09), "wood", Vector3(0, 0, -x))
		w.deco_box(Vector3(68.0 + x * 1.7, 1.8, 122.2), Vector3(0.07, 0.55, 0.07), "wood", Vector3(0, 0, x * 1.5))
	w.deco_box(Vector3(68.0, 0.55, 122.2), Vector3(0.16, 1.1, 0.16), "wood")
	w.glow(Vector3(68, 1.5, 120), Color(0.4, 0.9, 0.8), 1.2, 5.0)


# ---------------------------------------------------------------- Sonnensteig

static func _gipfel(w: World):
	var gold: = Color(1.0, 0.75, 0.35)
	# Sonnenlanze: die Wache hinter der Kuppel der Sternwarte
	_tote(w, Vector3(-35.4, 18, 171.6), 0.3)
	w.hw("lantern_standing", Vector3(-35.6, 18, 176.4), 0.0, 1.1, 0.25)
	w.glow(Vector3(-35.2, 19.6, 174.5), gold, 1.1, 5.0)

	# Strahlendolch: der schmale Winkel hinter dem großen Haus im Nordosten des Klosters
	_tote(w, Vector3(39.6, 12, 138.2), PI / 2)
	w.dungeon("candle_triple", Vector3(44.6, 12, 139.0), 0.0, 0.6)
	w.glow(Vector3(43.0, 13.4, 138.0), gold, 1.0, 4.5)

	# Scheibe des Mittags: die verschlossene Reliquienkammer westlich des Klosterhofs
	_oeffnung(w, AABB(Vector3(-46.9, 12.02, 91), Vector3(1.8, 6.0, 4)))
	Geheim._kammer(w, "p_waffe_scheibe", -56, 88, -46, 98, 12.0, "e", [91.0, 95.0], "rock_snow", "cobble_snow", 4.4, 3.2)
	var t: = TorusMesh.new()
	t.inner_radius = 0.9
	t.outer_radius = 1.15
	var ring: = MeshInstance3D.new()
	ring.mesh = t
	ring.material_override = Lib.named("bronze")
	w.deco.add_child(ring)
	ring.position = Vector3(-55.4, 14.4, 93)
	ring.rotation.z = PI / 2
	for z in [90.0, 96.0]:
		w.hw("shrine_candles", Vector3(-54.6, 12, z), PI / 2, 0.9, 0.6)
	w.glow(Vector3(-52.5, 14.6, 93), gold, 1.6, 8.0)
	w.dungeon("candle_triple", Vector3(-45.0, 12, 90.3), 0.0, 0.6)
	w.glow(Vector3(-45.0, 13.0, 93), gold, 0.7, 3.5)

	# Strahlenkranz: ein Sonnenschrein auf einem Sims östlich des Pilgerpfads
	_oeffnung(w, AABB(Vector3(33.2, 6.02, 49), Vector3(1.6, 8.0, 4)))
	w.floor_(34, 49, 44, 53, 6.0, "cobble_snow", 1.2)
	w.floor_(43.8, 45, 53, 57, 6.0, "cobble_snow", 1.2)
	w.box(Vector3(48.4, -15.6, 51), Vector3(8.4, 41, 11.2), "rock_snow", Vector3.ZERO, false)
	w.box(Vector3(39, 3.0, 51), Vector3(10, 3.6, 2.6), "rock_snow", Vector3.ZERO, false)
	for k in [[Vector3(34, 6, 49), Vector3(44, 6, 49)], [Vector3(34, 6, 53), Vector3(44, 6, 53)], [Vector3(44, 6, 45), Vector3(44, 6, 49)],
			[Vector3(44, 6, 53), Vector3(44, 6, 57)], [Vector3(44, 6, 45), Vector3(53, 6, 45)], [Vector3(44, 6, 57), Vector3(53, 6, 57)], [Vector3(53, 6, 45), Vector3(53, 6, 57)]]:
		w.balustrade(k[0], k[1])
	w.hw("shrine", Vector3(51.4, 6, 51), -PI / 2, 1.1, 0.7)
	for z in [47.0, 55.0]:
		w.hw("lantern_standing", Vector3(50.5, 6, z), 0.0, 1.1, 0.25)
	Areas3._flags(w, Vector3(34, 10.0, 49.2), Vector3(46, 9.6, 56))
	w.glow(Vector3(49.5, 8.0, 51), gold, 1.6, 8.0)
