class_name Cutscenes
# Alle Zwischensequenzen als Listen von Einstellungen für Cinematic.play().

const BM = preload("res://scripts/bosses/bmodels.gd")

static var stages: Array = []
static var cut_snd: Array = []

static func _st(look: String) -> Stage:
	var s = Stage.new(look, Vector3(stages.size() * 260.0, -600.0, 0.0))
	G.main.add_child(s)
	stages.append(s)
	return s

static var keys: Array = []
static var undo: Array = [] # stellt nach einer Sequenz den Spielzustand wieder her

static func _key(b, e: float):
	var l = OmniLight3D.new()
	l.light_color = Color(0.95, 0.85, 0.72)
	l.light_energy = e
	l.omni_range = b.height * 3.2
	G.main.world.add_child(l)
	l.global_position = G.main._cam_point(b, 0.7, b.height * 1.1, b.height * 1.25)
	keys.append(l)

static func clear():
	for f in undo:
		f.call()
	undo = []
	for l in keys:
		if is_instance_valid(l):
			l.queue_free()
	keys = []
	for s in stages:
		if is_instance_valid(s):
			s.queue_free()
	stages = []
	for q in cut_snd:
		if is_instance_valid(q):
			q.stop()
			q.queue_free()
	cut_snd = []

# ---------------------------------------------------------------- Hilfen

static func _c(b, ang: float, d: float, h: float) -> Vector3:
	return G.main._cam_point(b, ang, b.height * d, b.height * h)

static func _e(b, h: float) -> Vector3:
	return b.global_position + Vector3(0, b.height * h, 0)

static func _bs(b, p0: Array, p1: Array, l0: float, l1: float, t: float, o: = {}) -> Dictionary:
	var s = {"a": _c(b, p0[0], p0[1], p0[2]), "b": _c(b, p1[0], p1[1], p1[2]), "la": _e(b, l0), "lb": _e(b, l1), "t": t}
	s.merge(o, true)
	return s

static func _anim(b, n: String, blend: = 0.25, sp: = 1.0) -> Callable:
	return func():
		if is_instance_valid(b):
			b.rig.restart(n, blend, sp)

static func _snd(n: String, vol: = 0.0, pitch: = 1.0) -> Callable:
	return func(): A.play(n, vol, pitch)

static func _shake(v: float) -> Callable:
	return func():
		if G.main.cine.running:
			G.main.cine.shots[G.main.cine.i]["hand"] = v
			if v > 0.025 and not A.mute_sfx:
				C.rumble(minf(v * 2.5, 0.5), minf(v * 4.0, 0.8), 0.25 + v * 3.0, true)

static func _over(b, t: float, o: = {}) -> Dictionary:
	var pp: Vector3 = G.main.player.global_position
	var d = b.global_position - pp
	d.y = 0
	d = d.normalized()
	var r = d.cross(Vector3.UP)
	var s = {"a": pp - d * 2.3 + r * 1.0 + Vector3(0, 1.75, 0), "b": pp - d * 1.7 + r * 0.8 + Vector3(0, 1.8, 0), "la": _e(b, 0.55), "t": t, "fov": 48}
	s.merge(o, true)
	return s

static func _player(t: float, o: = {}) -> Dictionary:
	var p = G.main.player
	var pp: Vector3 = p.global_position
	var f = p.forward()
	var r = f.cross(Vector3.UP)
	var s = {"a": pp + f * 0.9 + r * 1.7 + Vector3(0, 1.55, 0), "b": pp + f * 0.8 + r * 1.35 + Vector3(0, 1.6, 0), "la": pp + Vector3(0, 1.55, 0), "t": t, "fov": 42}
	s.merge(o, true)
	return s

static func _info(b) -> Dictionary:
	var i = Boss.info(b.id)
	var nm: String = i.get("name", String(b.id).capitalize())
	return {"name": nm, "title": i.get("title", ""), "p2name": i.get("p2name", nm), "p3name": i.get("p3name", "Die gefangene Sonne"),
		"music": i.get("music", "mini"), "music2": i.get("music2", "mini"), "music3": i.get("music3", "boss3c"), "side": i.get("side", false)}

static func _title(b, num: = 1) -> Dictionary:
	var i = _info(b)
	if num == 1:
		return {"text": i.name, "sub": i.title}
	return {"text": i.p3name if num >= 3 else i.p2name, "sub": "Phase III" if num >= 3 else "Phase II"}

# Kameraposition, die erst beim Abspielen berechnet wird (nach einer Verwandlung ist der Boss anders gross).
static func _live(b, ang: float, d: float, h: float) -> Callable:
	return func(): return _c(b, ang, d, h)

static func _live_e(b, h: float) -> Callable:
	return func(): return _e(b, h)

static func _reveal(b, line: Array, o: = {}) -> Dictionary:
	var s = {"a": _live(b, -0.55, 3.0, 0.35), "b": _live(b, 0.35, 3.6, 1.15), "la": _live_e(b, 0.6), "lb": _live_e(b, 0.75), "t": 4.5, "fov": 58, "dof": 0.25, "say": line}
	s.merge(o, true)
	return s

static func _hit(b, snd: String, pitch: float, line: Array) -> Dictionary:
	return _bs(b, [0.5, 1.5, 0.3], [0.3, 1.2, 0.4], 0.5, 0.45, 3.6, {"call": func():
			b.rig.restart("Hit_Knockback", 0.15, 0.3)
			A.play(snd, 3, pitch)
			Fx.blood(G.main.fx_root, _e(b, 0.6), Vector3(0, 0.3, 1)),
		"say": line})

# ---------------------------------------------------------------- Kulissen

static func _bedroom() -> Dictionary:
	var s = _st("room")
	s.interior(11, 13, 5.5, "chamber")
	s.prop("drape_sheets", Vector3(-2.7, 0, -3.9), 0.35)
	s.prop("herbs", Vector3(2.6, 3.4, -3.6), -0.3)
	s.prop("table_set", Vector3(2.5, 0, -3.3), -0.5, 0.8)
	s.prop("globe_stand", Vector3(3.6, 0, 2.6), 0.4, 0.8)
	s.prop("clutter", Vector3(-3.2, 0, 1.9), 1.2, 0.7)
	s.kit("chair", Vector3(1.9, 0, -0.9), -1.9)
	s.kit("stool", Vector3(-1.9, 0, -0.5))
	s.prop("toy_horse", Vector3(2.6, 0.0, 1.5), 2.2, 1.3)
	for i in 6:
		s.block(Vector3(2.3 + Stage.hsh(i, 1.0) * 0.8, 0.07, 2.0 + Stage.hsh(i, 2.0) * 0.6), Vector3(0.13, 0.13, 0.13), "wood").rotation.y = i
	var d = {"s": s}
	d.merge(s.sleeper(Vector3.ZERO, false))
	s.prop("window", Vector3(0, 0.6, -6.1), 0.0, 0.8)
	s.spot(Vector3(4.5, 5.0, -4.5), Vector3(0, 0.5, 0), Color(1.0, 0.78, 0.5), 5.0, 26, 14)
	s.lamp(Vector3(-1.0, 1.3, -0.9), Color(1.0, 0.62, 0.3), 1.4, 5.0, true)
	s.prop("candle_cluster", Vector3(-1.2, 0, -1.1), 0.0, 0.8)
	s.motes(Color(1.0, 0.8, 0.5, 0.5), 50, Vector3(0, -0.03, 0), 0.008, Vector3(3, 2, 3))
	d.king = s.king(Vector3(1.0, 0, 0.35), -PI / 2.0 - 0.35, "Fixing_Kneeling", {"speed": 0.25})
	d.queen = s.queen(Vector3(-1.15, 0, 0.3), PI / 2.0 + 0.2, "Idle", {"speed": 0.6})
	d.nun = s.nun(Vector3(0.75, 0, -1.55), 0.3, "Idle_FoldArms", {"speed": 0.6})
	d.nurse = s.nurse(Vector3(-2.8, 0, -1.9), 1.0, "Idle", {"speed": 0.6})
	d.prince = s.prince(Vector3(0.4, 0, 5.2), PI, "Idle", {"speed": 0.6})
	return d

static func _gate() -> Dictionary:
	var s = _st("fire")
	s.ground("cobble", 50, 60)
	var d = {"s": s}
	s.prop("city_gate", Vector3.ZERO)
	for x in [-1.0, 1.0]:
		s.block(Vector3(x * 9.5, 4.5, 0), Vector3(12, 9, 2.0), "brick_dark")
		for i in 7:
			s.block(Vector3(x * (4.2 + i * 1.8), 9.4, 0), Vector3(0.9, 0.9, 2.0), "brick_dark")
		for i in 3:
			s.prop("buttress", Vector3(x * (4.6 + i * 4.2), 0, 1.3), 0.0, 0.85)
			s.prop("buttress", Vector3(x * (4.6 + i * 4.2), 0, -1.3), PI, 0.85)
			s.banner(Vector3(x * (6.7 + i * 4.2), 3.4, 1.15), 0.0, 1.3)
			s.banner(Vector3(x * (6.7 + i * 4.2), 3.4, -1.15), PI, 1.3)
		s.prop("spire_small", Vector3(x * 17.0, 0, 0), 0.0, 1.1)
		s.prop("lantern", Vector3(x * 4.3, 0, 2.6))
		s.prop("lantern", Vector3(x * 4.3, 0, -2.6))
		# Häuser der Stadt und Karren der Flüchtlinge
		s.prop("burnt_house", Vector3(x * 9.0, 0, 8.0), x * 1.4)
		s.prop("burnt_house", Vector3(x * 12.0, 0, 16.0), x * 1.7, 1.2)
		s.prop("cart_burnt", Vector3(x * 5.2, 0, -5.0), x * 0.9)
		s.kit("crates_stacked", Vector3(x * 7.2, 0, 1.9), x * 0.4, 0.8)
		s.kit("barrel_small_stack", Vector3(x * 7.0, 0, 2.4))
		s.kit("box_stacked", Vector3(x * 6.2, 0, -2.4), x)
	s.scatter(["clutter", "rubble_pile", "bone_pile", "clutter"], 14, 5.5, 11.0, 6.0, 0.7)
	s.scatter(["DeadTree_1", "DeadTree_3"], 7, 15.0, 26.0, 8.0)
	s.skyline(["spire_big", "spire_small", "cathedral", "spire_small"], 12, 70.0, -4.0, 9.0)
	for i in 8:
		var sx = -5.5 + (i % 4) * 0.9 + (7.6 if i > 3 else 0.0)
		s.fig(Vector3(sx, 0, -6.5 - (i % 3) * 0.9), 0.0 + (Stage.hsh(i) - 0.5), Stage.FOLK, "Zombie_Idle" if i % 2 else "Idle", {"speed": 0.5 + Stage.hsh(i) * 0.4, "from": i * 0.3, "over": {"leather": "cloth"}})
	for x in [-5.6, 5.6]:
		s.fig(Vector3(x, 0, 6.2), PI, Rig.ARMOR_SETS.wache, "Idle", {"body": "chain", "speed": 0.4, "weapon": "w_spear"})
	s.sun_disc(Vector3(6, 26, -90), 9.0, Color(1.0, 0.55, 0.2), 4.0)
	s.spot(Vector3(3, 14, -18), Vector3(0, 1, 0), Color(1.0, 0.55, 0.25), 14.0, 35, 40)
	s.lamp(Vector3(0, 3.5, 5), Color(0.62, 0.68, 0.9), 3.0, 12.0)
	s.lamp(Vector3(-3.5, 3.0, 1.8), Color(1.0, 0.6, 0.3), 2.6, 8.0, true)
	s.lamp(Vector3(2.6, 3.2, -4.5), Color(1.0, 0.55, 0.25), 3.5, 11.0, true)
	s.spot(Vector3(5, 7, 6), Vector3(0, 1, 1), Color(0.75, 0.78, 0.95), 7.0, 40, 18)
	s.motes(Color(1.0, 0.5, 0.15, 0.8), 120, Vector3(0.4, 0.3, 0.3), 0.018, Vector3(9, 4, 9))
	for i in 9:
		var x = -2.6 + (i % 5) * 1.25 + (0.4 if i > 4 else 0.0)
		var z = -1.5 - (i / 5) * 1.2
		s.fig(Vector3(x, 0, z), 0.0, Stage.FOLK, "Zombie_Scratch" if i % 3 != 1 else "Zombie_Idle", {"speed": 0.8 + (i % 4) * 0.12, "from": i * 0.17, "over": {"leather": "cloth"}})
	d.boy = s.fig(Vector3(0.35, 0, -0.95), 0.0, ["helm_hood", "chest_leather", "belt_leather", "boot_leather"], "Zombie_Scratch", {"scale": 0.66, "speed": 0.9})
	d.warden = s.warden(Vector3(0.0, 0, 1.75), PI, "Idle", {"speed": 0.5})
	d.bell = s.bellman(Vector3(-3.4, 0, 4.2), 2.4, "Idle", {"speed": 0.5})
	s.prop("bell", Vector3(-3.6, 5.2, 5.6), 0.0, 0.7)
	s.block(Vector3(-3.6, 3.2, 5.6), Vector3(0.05, 4.2, 0.05), "wood")
	return d

static func _tower() -> Dictionary:
	var s = _st("fire")
	var d = {"s": s}
	s.prop("spire_big", Vector3(-26, -26, 45), 0.0, 1.4)
	s.prop("spire_big", Vector3(30, -30, 60), 0.5, 1.6)
	s.prop("cathedral", Vector3(-4, -44, 95), 0.1, 1.0)
	s.block(Vector3(0, -0.5, 0), Vector3(9, 1, 9), "cobble")
	s.rooftops(-44.0, 90)
	s.skyline(["spire_big", "spire_small", "spire_small"], 14, 75.0, -40.0, 12.0, 1.2)
	s.cloud_sea(-36.0, Color(0.24, 0.09, 0.05), 90, 110.0)
	s.block(Vector3(0, -12.5, 0), Vector3(8, 23, 8), "brick_dark")
	for x in [-1.0, 1.0]:
		s.prop("balustrade", Vector3(x * 4.2, 0, 0), PI / 2.0)
		s.prop("balustrade", Vector3(x * 4.2, 0, 3.0), PI / 2.0)
		s.prop("balustrade", Vector3(x * 1.7, 0, -4.3))
		s.prop("candelabrum", Vector3(x * 1.9, 0, 2.6), x, 1.1)
		s.banner(Vector3(x * 3.7, 2.2, 3.1), PI, 0.9)
		s.fire(Vector3(x * 3.6, 0.9, -2.6), 0.8)
		s.prop("candle_cluster", Vector3(x * 2.6, 0, 0.6), x)
		s.prop("balustrade", Vector3(x * 1.7, 0, 4.2))
		s.prop("pillar_broken", Vector3(x * 3.7, 0, 3.6), x, 0.8)
	s.sun_disc(Vector3(0, 24, 130), 17.0, Color(1.0, 0.6, 0.25), 5.0)
	s.lamp(Vector3(0, 6, 9), Color(1.0, 0.55, 0.22), 6.0, 18.0)
	d.king = s.king(Vector3(0, 0, 1.0), 0.0, "Idle", {"speed": 0.6})
	d.crown = s.prop("sun_crown", Vector3(0, 2.75, 1.25), 0.0, 1.5)
	d.light = s.lamp(Vector3(0, 2.9, 1.25), Color(1.0, 0.7, 0.35), 3.0, 8.0)
	s.motes(Color(1.0, 0.5, 0.12), 140, Vector3(0.3, 0.8, -0.2), 0.022, Vector3(7, 5, 7))
	return d

static func _burning_field() -> Dictionary:
	var s = _st("fire")
	var d = {"s": s, "folk": []}
	s.ground("ground", 90, 90)
	s.sun_disc(Vector3(-14, 30, 120), 15.0, Color(1.0, 0.5, 0.18), 5.0)
	s.prop("burnt_house", Vector3(-7, 0, 9), 0.5)
	s.prop("burnt_house", Vector3(8, 0, 15), -0.8)
	s.prop("pyre", Vector3(4.5, 0, 6))
	s.prop("cart_burnt", Vector3(-3.0, 0, 3.5), 0.7)
	s.prop("gallows", Vector3(-9.0, 0, 20.0), 0.4)
	s.prop("scarecrow", Vector3(6.4, 0, 2.5), -0.7)
	s.prop("breaking_wheel", Vector3(11.0, 0, 9.0), -0.5)
	s.prop("wreck_siege", Vector3(-11.0, 0, 3.0), 1.0)
	for i in 6:
		s.prop("burnt_house", Vector3(-24 + i * 9.5, 0, 28 + Stage.hsh(i) * 14.0), i * 1.3, 1.1)
		s.fire(Vector3(-24 + i * 9.5, 1.5, 28 + Stage.hsh(i) * 14.0), 3.0)
	for i in 22:
		s.prop("burnt_beam", Vector3(-12 + Stage.hsh(i, 2.0) * 24.0, 0, 3 + Stage.hsh(i, 3.0) * 18.0), i * 2.1, 0.5)
	s.scatter(["DeadTree_1", "DeadTree_2", "DeadTree_4"], 16, 13.0, 30.0, 14.0)
	s.scatter(["rubble_pile", "clutter", "skull_pile"], 12, 6.0, 13.0, 15.0, 0.7)
	s.skyline(["spire_small", "spire_big"], 9, 85.0, -6.0, 16.0)
	for i in 46:
		s.prop("dead_wheat", Vector3(-11 + (i * 37 % 220) * 0.1, 0, -4 + (i * 53 % 190) * 0.1), i, 0.9 + (i % 4) * 0.12)
	for q in [Vector3(-7, 1.5, 9), Vector3(-5, 0.2, 7), Vector3(8, 2.0, 14), Vector3(4.5, 0.9, 6), Vector3(-3, 0.8, 3.5), Vector3(1, 0, 11)]:
		s.fire(q, 2.4)
	for i in 5:
		d.folk.append(s.fig(Vector3(-3.0 + i * 1.5, 0, 8.0 + (i % 3) * 1.6), PI, Stage.FOLK, "Jog_Fwd", {"speed": 0.9 + i * 0.05, "from": i * 0.15}))
	s.fig(Vector3(1.4, 0, 0.6), 2.0, Stage.FOLK, "Death01", {"from": 2.3, "speed": 0.0})
	s.fig(Vector3(-1.9, 0, 1.3), 0.4, Stage.FOLK, "Death02", {"from": 2.4, "speed": 0.0})
	s.motes(Color(1.0, 0.45, 0.1), 200, Vector3(0.9, 0.7, -0.4), 0.025, Vector3(12, 4, 12))
	return d

# Säulenhalle mit Bannern, Fenstern und Schutt; half = Abstand der Säulenreihen.
static func _hall(s: Stage, half: float, back: float):
	for x in [-1.0, 1.0]:
		for i in 5:
			var z = -8.0 + i * 4.0
			s.prop("column", Vector3(x * half, 0, z), 0.0, 1.6)
			s.banner(Vector3(x * (half - 0.55), 3.3, z), -x * PI / 2.0, 1.3)
			s.prop("candelabrum", Vector3(x * (half - 1.1), 0, z + 2.0), i, 1.1)
			s.block(Vector3(x * (half + 2.2), 4.5, z), Vector3(0.8, 9.0, 4.0), "brick_dark")
			s.prop("window_tall", Vector3(x * (half + 1.75), 2.0, z + 2.0), -x * PI / 2.0, 1.2)
		s.lamp(Vector3(x * (half - 1.4), 2.6, back * 0.6), Color(1.0, 0.62, 0.32), 1.6, 7.0, true)
		s.lamp(Vector3(x * (half - 1.4), 2.6, -back * 0.4), Color(1.0, 0.62, 0.32), 1.2, 7.0, true)
		s.prop("tapestry_red", Vector3(x * 3.2, 5.4, back + signf(back) * 1.2), PI if back > 0.0 else 0.0, 1.4)
		s.prop("statue_knight", Vector3(x * 5.4, 0, back), PI if back > 0.0 else 0.0, 1.0)
		s.prop("rubble_pile", Vector3(x * 5.2, 0, -2.5 * signf(back)), x * 2.0, 1.2)
		s.prop("clutter", Vector3(x * 4.6, 0, 1.6), x, 0.8)
		s.prop("candle_cluster", Vector3(x * 2.4, 0, back * 0.6), x)
	s.lamp(Vector3(0, 4.5, -back * 0.3), Color(0.9, 0.82, 0.75), 1.8, 13.0)
	s.block(Vector3(0, 4.5, back + signf(back) * 1.8), Vector3(half * 2.0 + 5.0, 9.0, 0.8), "brick_dark")
	s.prop("window_tall", Vector3(0, 2.6, back + signf(back) * 1.35), PI if back > 0.0 else 0.0, 1.5)

# Winterlandschaft um das Grab.
static func _snowfield(s: Stage):
	for i in 34:
		var a = i * TAU / 34.0
		var r = 9.0 + Stage.hsh(i, 41.0) * 6.0
		s.prop("icespike", Vector3(sin(a) * r, 0, cos(a) * r), a, 0.6 + Stage.hsh(i, 42.0) * 1.2)
	s.scatter(["grave0", "grave1", "grave2"], 16, 5.6, 8.0, 43.0)
	s.scatter(["DeadTree_2", "DeadTree_3"], 8, 12.0, 20.0, 44.0)
	s.skyline(["rock0", "rock1", "rock2", "rock3"], 18, 40.0, 0.0, 45.0, 7.0)
	s.skyline(["spire_small", "arch", "pillar_broken"], 10, 20.0, 0.0, 46.0)
	s.prop("lantern", Vector3(-2.4, 0, 1.2))
	s.lamp(Vector3(-2.4, 3.0, 1.2), Color(1.0, 0.68, 0.4), 1.6, 6.0, true)
	for x in [-1.4, 1.4]:
		s.prop("candle_cluster", Vector3(x, 0, 0.7), x)
	s.stars(350, 140.0, Color(0.8, 0.86, 1.0), 0.3)

# Der Aschenhort bei Nacht: Ruinendorf, Gräber, Leute.
static func _hort(h: Stage):
	h.ruins(13.0, 16)
	h.skyline(["cathedral", "spire_small", "spire_big", "arch"], 10, 45.0, -3.0, 51.0)
	h.scatter(["grave0", "grave1", "grave2"], 16, 7.5, 11.0, 52.0)
	h.scatter(["DeadTree_1", "DeadTree_4"], 6, 14.0, 20.0, 53.0)
	h.scatter(["clutter", "rubble_pile", "candle_cluster"], 10, 5.0, 8.0, 54.0, 0.7)
	for x in [-1.0, 1.0]:
		h.prop("lantern", Vector3(x * 4.6, 0, 3.0))
		h.lamp(Vector3(x * 4.6, 3.0, 3.0), Color(1.0, 0.66, 0.36), 1.4, 7.0, true)
		h.kit("barrel_large", Vector3(x * 5.6, 0, 0.6), 0.0, 0.7)
		h.kit("crates_stacked", Vector3(x * 6.0, 0, 4.8), x, 0.8)
	h.prop("anvil", Vector3(5.0, 0, -1.4), 0.6)
	h.prop("table_set", Vector3(-5.2, 0, -1.0), 1.0)
	h.fig(Vector3(4.6, 0, -0.6), -2.2, Stage.FOLK, "Idle_FoldArms", {"speed": 0.5})
	h.fig(Vector3(-4.6, 0, -0.2), 1.8, Stage.NURSE, "Idle", {"female": true, "speed": 0.5})
	h.fig(Vector3(3.4, 0, 3.8), -2.5, Stage.FOLK, "Sitting_Idle", {"speed": 0.4})

# ---------------------------------------------------------------- Prolog

static func intro() -> Array:
	clear()
	var bal = _st("gold")
	bal.ground("cobble", 14, 12)
	bal.sun_disc(Vector3(0, 13, 150), 15.0, Color(1.0, 0.72, 0.38), 4.0)
	bal.prop("cathedral", Vector3(-46, -38, 110), 0.3, 1.1)
	bal.prop("spire_big", Vector3(34, -26, 80), 0.0, 1.5)
	bal.prop("spire_big", Vector3(-20, -30, 74), 0.4, 1.2)
	bal.prop("spire_small", Vector3(15, -13, 44), 0.0, 1.5)
	for i in 4:
		bal.prop("balustrade", Vector3(-4.8 + i * 3.2, 0, 5.4))
	for x in [-6.0, 6.0]:
		bal.prop("pillar", Vector3(x, 0, 3.0))
		bal.prop("pillar", Vector3(x, 0, -3.0))
		bal.prop("balustrade", Vector3(x * 1.08, 0, 0), PI / 2.0)
		bal.prop("candelabrum", Vector3(x * 0.55, 0, 4.6), x, 1.0)
		bal.banner(Vector3(x * 0.9, 3.4, 3.0), PI, 1.2, "banner_blue")
		bal.prop("statue_knight", Vector3(x * 0.95, 0, -4.6), 0.0, 0.8)
		bal.kit("barrel_small", Vector3(x * 0.85, 0, -1.2))
	bal.prop("table_set", Vector3(-4.3, 0, 1.4), 1.2, 0.9)
	bal.kit("chair", Vector3(-4.7, 0, 0.3), 0.4)
	bal.prop("arch", Vector3(0, 0, -5.8), 0.0, 1.3)
	for x in [-1.0, 1.0]:
		bal.block(Vector3(x * 6.2, 4.0, -6.2), Vector3(5.2, 8.0, 0.8), "brick")
		bal.prop("window_tall", Vector3(x * 5.0, 1.0, -5.7), 0.0, 1.1)
		bal.prop("tapestry_blue", Vector3(x * 7.0, 4.8, -5.7))
		bal.fig(Vector3(x * 3.4, 0, -4.2), x * -0.3, Rig.ARMOR_SETS.wache, "Idle", {"body": "steel", "speed": 0.4, "weapon": "w_spear"})
	bal.block(Vector3(0, -9.0, 0), Vector3(12, 17, 10), "brick")
	bal.rooftops(-34.0, 110, 17.0)
	bal.cloud_sea(-30.0, Color(0.55, 0.3, 0.16), 70, 130.0)
	bal.spot(Vector3(0, 9, 26), Vector3(0, 0, 0), Color(1.0, 0.68, 0.38), 16.0, 30, 50)
	bal.king(Vector3(-0.95, 0, 3.6), 0.12, "Idle", {"speed": 0.6})
	bal.queen(Vector3(0.95, 0, 3.6), -0.12, "Idle", {"speed": 0.5})
	bal.child(Vector3(0.0, 0, 3.75), 0.0, "Idle", {"speed": 0.8})
	bal.prince(Vector3(4.1, 0, 1.6), -0.7, "Idle", {"speed": 0.6})
	bal.motes(Color(1.0, 0.8, 0.5, 0.6), 60, Vector3(0, -0.05, 0), 0.012)

	var bed = _bedroom()
	var tow = _tower()
	var fld = _burning_field()
	var gat = _gate()

	var last = _st("ash")
	last.ground("cobble", 30, 30)
	last.sleeper(Vector3.ZERO)
	last.prop("throne", Vector3(0, 0, -4.6))
	_hall(last, 7.5, -7.0)
	last.spot(Vector3(2, 11, 3), Vector3(0, 0.4, 0), Color(0.75, 0.78, 0.9), 7.0, 18, 18)
	last.motes(Color(0.75, 0.73, 0.7, 0.8), 150, Vector3(0.05, -0.3, 0.03), 0.016, Vector3(5, 4, 5), false)

	var up = _st("ash")
	up.ground("cobble_wet", 40, 40)
	up.prop("grave1", Vector3(-0.2, 0, 1.2), PI, 1.1)
	up.lamp(Vector3(-1.4, 2.0, -1.6), Color(1.0, 0.7, 0.45), 2.2, 6.0)
	up.prop("candle_cluster", Vector3(0.9, 0, -0.2))
	up.lamp(Vector3(1.2, 1.3, -0.8), Color(1.0, 0.6, 0.3), 1.8, 5.0, true)
	up.sun_disc(Vector3(-20, 9, 80), 8.0, Color(1.0, 0.5, 0.18), 3.0)
	up.prop("pillar_broken", Vector3(-4, 0, 5), 0.4)
	up.prop("statue_angel", Vector3(3.8, 0, 7), PI)
	up.ruins(14.0, 14)
	up.scatter(["grave0", "grave1", "grave2", "candle_cluster"], 22, 4.5, 10.0, 18.0)
	up.scatter(["rubble_pile", "bone_pile", "clutter"], 9, 3.5, 9.0, 19.0, 0.6)
	up.scatter(["DeadTree_1", "DeadTree_2", "DeadTree_3"], 9, 16.0, 24.0, 20.0)
	up.skyline(["cathedral", "spire_big", "spire_small"], 9, 62.0, -6.0, 21.0)
	for i in 3:
		up.fig(Vector3(-5.0 + i * 4.6, 0, 3.0 + i % 2 * 2.5), 2.5 + i, ["helm_hollow", "chest_leather", "belt_leather", "boot_leather"], "Sitting_Idle", {"body": "skin", "speed": 0.2, "from": i * 0.6})
	up.motes(Color(0.75, 0.73, 0.7, 0.8), 130, Vector3(0.05, -0.3, 0.03), 0.016, Vector3(6, 4, 6), false)
	var me = up.warden(Vector3(0, 0, -0.4), 0.0, "Death01", {"speed": 0.0, "from": 2.3})

	var E = "Elsbeth"
	return [
		bal.sh(Vector3(0.2, 1.1, -5.5), Vector3(0, 2.1, -2.2), Vector3(0, 1.6, 5), Vector3(0, 2.2, 10), 9.0, {"in": 2.5, "fov": 46, "dof": 0.6,
			"call": func():
				A.music("cs_trauer", 1.5)
				A.play("bell-1", -8, 0.7),
			"say": [[E, "Es gab einmal Abende in Valdmar."], [E, "Die Glocke rief, die Lichter gingen an, und die Kinder wurden zugedeckt."]]}),
		bal.sh(Vector3(6.2, 1.5, -0.6), Vector3(5.7, 1.6, -0.9), Vector3(4.1, 1.5, 1.6), Vector3(1.0, 1.4, 3.6), 5.0, {"out": 0.8, "fov": 40, "focus": Vector3(4.1, 1.5, 1.6),
			"say": [[E, "Niemand dachte daran, dass man auch das verlieren kann."]]}),
		bed.s.sh(Vector3(3.1, 2.3, 3.6), Vector3(2.2, 1.7, 2.6), Vector3(0, 0.8, 0), Vector3(0, 0.75, -0.2), 7.0, {"in": 1.0, "fov": 45,
			"say": [[E, "Dann wurde Prinzessin Liora krank. Sieben Jahre alt."], ["Seraphine", "Majestät. Ich fürchte, sie wird den nächsten Abend nicht überleben."]]}),
		bed.s.sh(Vector3(-2.0, 1.7, 2.1), Vector3(-1.6, 1.6, 1.8), Vector3(0.9, 1.1, 0.35), Vector3(0.9, 1.15, 0.35), 4.5, {"fov": 38,
			"say": [["Aldric", "Dann wird es keinen Abend geben."]]}),
		tow.s.sh(Vector3(1.4, 0.7, -3.6), Vector3(0.3, 1.0, -4.6), Vector3(0, 2.0, 1.0), Vector3(0, 3.4, 6), 7.5, {"in": 0.8, "fov": 52, "dof": 0.5,
			"call": func(): tow.king.restart("Spell_Double_Enter", 0.3, 0.16),
			"cues": [[1.8, _snd("magic-4", 2, 0.45)], [2.0, func():
				tow.s.create_tween().tween_property(tow.light, "light_energy", 14.0, 3.0)
				tow.s.create_tween().tween_property(tow.crown, "position:y", 3.5, 3.0)]],
			"say": [[E, "Er setzte die Sonnenkrone auf und hielt die Sonne fest."], [E, "Hundert Tage lang stand sie still."]]}),
		fld.s.sh(Vector3(-1.5, 0.5, -3.6), Vector3(0.6, 1.3, -4.4), Vector3(0, 1.2, 6), Vector3(0.5, 1.4, 7), 7.5, {"in": 0.5, "fov": 52,
			"call": func():
				for i in fld.folk.size():
					fld.s.walk(fld.folk[i], fld.folk[i].position + Vector3(0, 0, -13.0), 5.2 + i * 0.25),
			"cues": [[0.6, _snd("roar-2", -8, 0.5)], [2.5, _snd("hurt-2", -6, 0.8)]],
			"say": [[E, "Erst brannten die Felder."], [E, "Dann die Dörfer. Dann die Menschen."]]}),
		gat.s.sh(Vector3(-3.6, 2.3, -7.0), Vector3(-1.6, 1.5, -4.6), Vector3(0, 2.4, 0), Vector3(0.35, 0.9, -0.9), 6.5, {"fov": 48,
			"cues": [[0.4, _snd("impactWood_medium_000", 4, 0.6)], [1.1, _snd("impactWood_medium_000", 4, 0.5)], [2.0, _snd("impactWood_medium_000", 4, 0.62)], [3.2, _snd("impactWood_medium_000", 2, 0.55)]],
			"say": [[E, "Wer noch laufen konnte, floh zur Stadt. Aber der Befehl des Königs lautete:"], [E, "Das Tor bleibt zu. Die Glocke bleibt stumm."]]}),
		gat.s.sh(Vector3(1.9, 1.5, 4.6), Vector3(1.0, 1.55, 3.5), Vector3(0, 1.5, 1.7), Vector3(0, 1.45, 1.0), 5.5, {"out": 0.7, "fov": 42,
			"cues": [[0.8, _snd("impactWood_medium_000", 0, 0.45)], [2.2, _snd("impactMetal_heavy_002", 0, 0.5)]],
			"say": [[E, "Und jemand legte den Riegel vor."]]}),
		tow.s.sh(Vector3(-1.6, 1.8, 5.8), Vector3(-1.0, 1.9, 4.4), Vector3(0, 1.9, 1.0), Vector3(0, 2.1, 1.0), 6.5, {"in": 0.4, "fov": 46,
			"call": func():
				tow.king.restart("Spell_Double_Enter", 0.2, 0.2)
				tow.light.light_energy = 12.0,
			"cues": [[2.4, func():
				A.play("impactGlass_heavy_000", 5, 0.45)
				A.play("thunder-1", 4, 0.5)
				tow.crown.visible = false
				tow.king.restart("Idle_Shield_Break", 0.1, 0.4)
				Fx.burst(tow.s, tow.s.p(0, 3.2, 1.2), Color(1.0, 0.6, 0.2), 160, 7.0, 0.1, 2.0, true, -2.0)
				for i in 5:
					var q = tow.s.prop("crown_shard", Vector3(0, 3.2, 1.2), i * 1.2, 1.6)
					var tw = tow.s.create_tween()
					tw.tween_property(q, "position", Vector3(cos(i * 1.25) * 6.0, 1.0 + i, 1.0 + sin(i * 1.25) * 6.0), 2.6)], [2.5, _shake(0.09)], [3.4, _shake(0.02)]],
			"say": [[E, "Als die Sonne zu sterben begann, brach er die Krone in fünf Zacken und verschlang ihr Feuer."]]}),
		last.sh(Vector3(1.7, 1.9, 2.8), Vector3(0.75, 1.35, 1.2), Vector3(0, 0.8, 0), Vector3(0, 0.85, -0.4), 9.0, {"in": 1.6, "out": 1.0, "fov": 44,
			"cues": [[0.5, _snd("wind-1", -6, 0.7)]],
			"say": [[E, "Liora starb nicht. Aber sie wachte auch nie wieder auf."], [E, "Und seit jener Nacht stirbt in Valdmar niemand mehr richtig."]]}),
		up.sh(Vector3(1.8, 0.35, -1.7), Vector3(1.5, 0.7, -2.0), Vector3(0, 0.25, 0), Vector3(0, 0.6, 0.3), 6.5, {"in": 1.4, "fov": 44,
			"cues": [[2.4, func():
				me.ap.play("Death01", 0.0, -0.75, true)
				A.play("cloth1", -4, 0.7)]],
			"say": [[E, "Du trägst keinen Eid mehr. Du weißt nicht, welchen du gebrochen hast."]]}),
		up.sh(Vector3(-1.1, 1.0, -3.2), Vector3(-0.7, 1.7, -2.6), Vector3(0, 1.1, 0.4), Vector3(0, 1.3, 1.6), 6.0, {"fov": 46,
			"call": func(): me.play("Sword_Idle", 0.5),
			"say": [[E, "Fünf tragen die Krone. Fünf haben dieses Kind gekannt."], [E, "Steh auf."]]}),
		up.sh(Vector3(0, 2.2, -5.4), Vector3(0, 3.4, -8.0), Vector3(0, 1.4, 1.6), Vector3(0, 1.8, 1.6), 4.8, {"out": 1.6, "fov": 50, "text": "A S C H E N K R O N E", "sub": "Nur noch einen Tag",
			"call": _snd("bell-2", 0, 0.45)}),
	]

# ---------------------------------------------------------------- Der Schattendrache

const DragonRigScript = preload("res://scripts/dragon_rig.gd")

# Blitz an eine Weltposition (x/z) mit Donner, Bildschirmblitz und leichtem Wackeln.
static func _zapfx(pos: Vector3, h: = 28.0, shake: = 0.03) -> Callable:
	return func():
		var spot = Vector3(pos.x, 0.0, pos.z)
		Fx.bolt(G.main.fx_root, spot + Vector3(randf_range(-3, 3), h, randf_range(-3, 3)), spot, Color(0.7, 0.82, 1.0))
		if G.main.cine.running:
			G.main.cine.flash(Color(0.75, 0.85, 1.0), 0.05, 0.09, 0.4, 0.36)
			G.main.cine.shots[G.main.cine.i]["hand"] = shake
		_snd("thunder-1", 2, 0.6).call()

static func _donner(shake: = 0.0) -> Callable:
	return func():
		if G.main.cine.running:
			G.main.cine.flash(Color(0.75, 0.85, 1.0), 0.05, 0.09, 0.4, 0.32)
			if shake > 0.0:
				G.main.cine.shots[G.main.cine.i]["hand"] = shake
		_snd("thunder-1", 2, 0.6).call()

static func _clight(pos: Vector3, col: Color, e: float, rng: float) -> void:
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = e
	l.omni_range = rng
	G.main.world.add_child(l)
	l.global_position = pos
	keys.append(l)

static func _atem(rig) -> Callable:
	return func():
		if not is_instance_valid(rig):
			return
		var p: Vector3 = rig.body_point("head") + Vector3(0, -0.4, -1.2)
		Fx.burst(G.main.fx_root, p, Color(0.42, 0.32, 0.95, 0.9), 70, 11.0, 0.2, 0.95, true, -1.0)
		Fx.burst(G.main.fx_root, p, Color(0.09, 0.07, 0.17, 0.85), 40, 6.0, 0.5, 1.6, false, 0.3)
		_snd("magic-5", 0, 0.8).call()

# Die Flugsequenz des Drachen folgt bildgenau der Blender-Referenz (Schattendrache.blend):
# Kamera, Blickziel und Brennweite stammen aus assets/kluft/drache_kamera.json (aus den
# Formeln von scene.py/anim.py erzeugt), die Ereignisse aus assets/kluft/drache_timing.json.
# Der Drache spielt denselben Filmframe aus dem Clip Schattendrache_Phase2.

# Blender-Koordinaten (x, y, z) -> Arena: 180° gedreht, Ursprung A bei (0, 0, 172.1)
# (Blender-Spieler bei (0,-4,0) steht dann genau auf dem Arena-Eingang (0, 0, 168.1)).
static func _bw(p: Vector3, A: Vector3) -> Vector3:
	return A + Vector3(-p.x, p.z, p.y)


# Blender-Kamera (36 mm Sensor, 16:9) -> vertikales Blickfeld in Grad (Godot fov).
static func _lens_fov(lens: float) -> float:
	var hf = 2.0 * atan(18.0 / maxf(lens, 1.0))
	return rad_to_deg(2.0 * atan(tan(hf * 0.5) * 9.0 / 16.0))


static func _riss_set(g: float, r: float) -> void:
	if G.main == null or G.main.world == null:
		return
	for n in G.main.world.get_tree().get_nodes_in_group("kluft_riss"):
		var m = n.material_override
		if m is ShaderMaterial:
			m.set_shader_parameter("glow_intensity", g)
			m.set_shader_parameter("glow_radius", r)


# Kurzer Lichtblitz (Blitzschlag, Explosion) mit Ausklingen.
static func _flash_at(pos: Vector3, col: Color, energy: float, rng_: float, life: float) -> void:
	if G.main == null:
		return
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_
	l.omni_attenuation = 1.3
	G.main.world.add_child(l)
	l.global_position = pos
	var tw = l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(l.queue_free)


static func _intro_drache(b) -> Array:
	var rig = b.rig
	var world = G.main.world
	var F = G.main.fx_root
	# Blender-Ursprung: Der Drache steht mit yaw = PI und model_offset (0, 0, 2.9) vor dem Bossplatz.
	var ORG = Vector3(b.global_position.x, 0.0, b.global_position.z - float(b.d.get("model_offset", Vector3(0, 0, 2.9)).z))
	var camdata: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/kluft/drache_kamera.json"))
	var timing: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/kluft/drache_timing.json"))
	var frames: Array = camdata["cam"]
	var glow_arr: Array = camdata["glow"]
	var rad_arr: Array = camdata["rad"]
	var n: int = frames.size()
	var dur: float = float(timing["ende"])
	var rng = RandomNumberGenerator.new()
	rng.seed = 7731

	# Lichter auf den Drachen (Schlüssellicht kalt, Maullicht für Atem und Brüllen)
	var l_key = OmniLight3D.new()
	l_key.light_color = Color(0.84, 0.9, 1.0)
	l_key.light_energy = 2.6
	l_key.omni_range = 75.0
	l_key.omni_attenuation = 1.1
	world.add_child(l_key)
	keys.append(l_key)
	var l_mouth = OmniLight3D.new()
	l_mouth.light_color = Color(0.66, 0.8, 1.0)
	l_mouth.light_energy = 0.0
	l_mouth.omni_range = 30.0
	world.add_child(l_mouth)
	keys.append(l_mouth)

	# Original-Tonspur der Referenz (34 s), synchron zum Film
	var snd = AudioStreamPlayer.new()
	G.main.add_child(snd)
	snd.stream = load("res://assets/drache/Schattendrache_Ton.wav")
	snd.volume_db = linear_to_db(clampf(G.cfg.get("sfx", 0.85), 0.001, 1.0)) - 1.0
	cut_snd.append(snd)

	# Kamera exakt nach Blender-Frame; Drache wird auf denselben Frame gesetzt.
	var camfn = func(t: float, cam: Camera3D):
		var ft: float = clampf(t * 30.0, 0.0, float(n - 1))
		var i0: int = int(floor(ft))
		var i1: int = mini(i0 + 1, n - 1)
		var fr: float = ft - float(i0)
		var f0 = frames[i0]
		var f1 = frames[i1]
		var cp = Vector3(f0[0], f0[1], f0[2]).lerp(Vector3(f1[0], f1[1], f1[2]), fr)
		var ap = Vector3(f0[3], f0[4], f0[5]).lerp(Vector3(f1[3], f1[4], f1[5]), fr)
		var lens: float = lerpf(float(f0[6]), float(f1[6]), fr)
		cam.global_position = _bw(cp, ORG)
		var wa = _bw(ap, ORG)
		if cam.global_position.distance_to(wa) > 0.05:
			cam.look_at(wa, Vector3.UP)
		cam.fov = _lens_fov(lens)
		cam.far = 600.0
		if is_instance_valid(rig) and rig.ap:
			rig.ap.seek(t, true)
		_riss_set(lerpf(float(glow_arr[i0]), float(glow_arr[i1]), fr), lerpf(float(rad_arr[i0]), float(rad_arr[i1]), fr))
		if is_instance_valid(rig) and rig.skel:
			var chest: Vector3 = rig.body_point("chest")
			l_key.global_position = chest + Vector3(-7.0, 7.0, 5.0)
			l_mouth.global_position = rig.body_point("head") + Vector3(0, 0.3, -1.0)

	var cues: Array = []
	var cue = func(t: float, f: Callable):
		cues.append([t, f])

	# --- Explosionen an den Ereigniszeitpunkten (EV in Blender-Koordinaten)
	var ev_pos := [Vector3(0, 5.6, 0), Vector3(0, 8.5, 0), Vector3(3.0, 8.0, 0), Vector3(-2.6, 3.2, 0), Vector3(0, 8.0, 0)]
	var ev_s := [0.55, 1.15, 1.2, 1.0, 1.5]
	var ev_times: Array = timing["ev"]
	var expl = func(t: float, p_b: Vector3, s: float, big: bool):
		var p = _bw(p_b, ORG)
		cue.call(t, func():
			Fx.burst(F, p + Vector3(0, 1.0, 0), Color(0.75, 0.82, 0.96, 0.95), int(120 * s), 14.0 * s, 0.35, 0.9, true, -1.2)
			Fx.burst(F, p + Vector3(0, 1.2, 0), Color(0.06, 0.06, 0.08, 0.85), int(50 * s), 7.0 * s, 0.9, 1.8, false, 0.4)
			Fx.burst(F, p + Vector3(0, 0.6, 0), Color(0.86, 0.9, 1.0, 0.9), int(40 * s), 16.0 * s, 0.18, 0.7, true, -3.0)
			Fx.pulse(F, p + Vector3(0, 0.15, 0), 5.0 + 12.0 * s, Color(0.52, 0.6, 0.74), 0.75, 5.5)
			_flash_at(p + Vector3(0, 2.2, 0), Color(0.76, 0.85, 1.0), 15.0 * s, 38.0 + 10.0 * s, 0.5)
			var waves := 3 if absf(s - 1.0) > 0.01 else 2
			for w in waves:
				for j in int(6 * s):
					var ang: float = TAU * (float(j) + rng.randf()) / (6.0 * s)
					var L: float = rng.randf_range(5.0, 13.0) * s
					var q: Vector3 = p + Vector3(cos(ang) * L, 0.2, sin(ang) * L)
					Fx.bolt(F, p + Vector3(0, 0.5, 0), q, Color(0.7, 0.8, 1.0))
			if G.main.cine.running:
				G.main.cine.flash(Color(0.8, 0.88, 1.0), 0.04, 0.08, 0.45, 0.4 if big else 0.22)
				G.main.cine.shots[G.main.cine.i]["hand"] = 0.08 if big else 0.04
			A.at("impactSoft_heavy_001", p, 2, 0.6)
			if big:
				A.play("thunder-1", -2, 0.8))
	for k in mini(ev_times.size(), ev_pos.size()):
		expl.call(float(ev_times[k]), ev_pos[k], ev_s[k], k >= 1)

	# --- Energie wird eingesaugt (1.6 - 5.85 s) und vor dem Atem (24.1 - 25.05 s, Filmzeit)
	var t1: float = 1.7
	while t1 < 5.8:
		var tt: float = t1
		cue.call(tt, func():
			var base: Vector3 = ORG + Vector3(0, 0, 10.4)
			var a: float = rng.randf_range(0.0, TAU)
			var rr: float = rng.randf_range(2.0, 5.5)
			var p: Vector3 = base + Vector3(cos(a) * rr, 0.25, sin(a) * rr)
			Fx.burst(F, p, Color(0.55, 0.68, 1.0, 0.9), 8, 4.5, 0.09, 0.65, true, 1.6)
			if rng.randf() < 0.18 and is_instance_valid(rig):
				Fx.bolt(F, p, rig.body_point("head"), Color(0.62, 0.74, 1.0)))
		t1 += 0.18

	# --- Schritte (Bodenkontakt) und Flügelschlag-Druckwellen
	var steps: Array = timing["steps"]
	for st in steps:
		var stt: float = float(st[0])
		if stt < 6.0 or stt > 22.0:
			cue.call(stt, func():
				if not is_instance_valid(rig):
					return
				var bp: Vector3 = rig.body_point("body")
				bp.y = 0.18
				bp += Vector3(rng.randf_range(-2.0, 2.0), 0.0, rng.randf_range(-2.5, 0.5))
				Fx.burst(F, bp, Color(0.55, 0.57, 0.63, 0.5), 12, 2.8, 0.7, 0.9, false, 0.15)
				A.at("impactSoft_heavy_001", bp, -7, 0.85, 0.12))
	for wb in [9.36, 10.45]:
		var wt: float = wb
		var wk: float = 1.0 if wb < 10.0 else 0.6
		cue.call(wt, func():
			if not is_instance_valid(rig):
				return
			var bp: Vector3 = rig.body_point("body")
			bp.y = 0.2
			for j in 10:
				var a: float = TAU * j / 10.0 + rng.randf_range(-0.2, 0.2)
				var rr: float = rng.randf_range(2.5, 6.0)
				var p: Vector3 = bp + Vector3(cos(a) * rr, 0.0, sin(a) * rr)
				Fx.burst(F, p, Color(0.55, 0.57, 0.63, 0.55), int(10 * wk), 6.0, 0.85, 0.9, false, 0.3)
			Fx.pulse(F, bp, 15.0, Color(0.5, 0.58, 0.72), 0.55, 2.6)
			if G.main.cine.running:
				G.main.cine.shots[G.main.cine.i]["hand"] = 0.04)

	# --- Schattenblitze während des Fluges (Säulen am Boden und Speere am Himmel)
	var bolts: Array = timing["bolts"]
	for i in bolts.size():
		var bt: float = float(bolts[i])
		cue.call(bt, func():
			var ang: float = rng.randf_range(0.0, TAU)
			var rad: float = rng.randf_range(10.0, 44.0)
			var spot := Vector3(sin(ang) * rad, 0.0, 190.0 + cos(ang) * rad * 0.8)
			if spot.distance_to(G.main.player.global_position) < 6.0:
				spot.z += 10.0
			var top: Vector3 = spot + Vector3(rng.randf_range(-3.0, 3.0), rng.randf_range(24.0, 34.0), rng.randf_range(-3.0, 3.0))
			Fx.bolt(F, top, spot, Color(0.68, 0.8, 1.0))
			_flash_at(spot + Vector3(0, 8.0, 0), Color(0.7, 0.82, 1.0), 5.0, 24.0, 0.22)
			Fx.burst(F, spot + Vector3(0, 0.15, 0), Color(0.8, 0.86, 1.0), 10, 5.0, 0.09, 0.45, true, -3.0)
			if i % 5 == 0:
				A.at("thunder-1", spot, -8, rng.randf_range(0.75, 1.1))
			if i % 11 == 0:
				if G.main.cine.running:
					G.main.cine.flash(Color(0.75, 0.85, 1.0), 0.04, 0.06, 0.3, 0.16)
					G.main.cine.shots[G.main.cine.i]["hand"] = 0.03)
	for i in 24:
		var st2: float = rng.randf_range(12.6, 19.7)
		cue.call(st2, func():
			var a: float = rng.randf_range(0.0, TAU)
			var d: float = rng.randf_range(26.0, 56.0)
			var p := Vector3(sin(a) * d, rng.randf_range(14.0, 26.0), 190.0 + cos(a) * d)
			var dir := Vector3(cos(a), rng.randf_range(0.2, 0.6), -sin(a)).normalized()
			Fx.bolt(F, p - dir * 6.0, p + dir * 14.0, Color(0.6, 0.72, 1.0)))

	# --- Knisternde Schattenblitze am Brustkorb beim Vorbeiflug (12.2 - 13.8 s)
	var ct: float = 12.2
	while ct < 13.8:
		var ctt: float = ct
		cue.call(ctt, func():
			if not is_instance_valid(rig) or not rig.skel:
				return
			var q: Vector3 = rig.body_point("chest")
			Fx.bolt(F, q, q + Vector3(rng.randf_range(-4.5, 4.5), rng.randf_range(-3.0, 4.5), rng.randf_range(-4.5, 4.5)), Color(0.66, 0.78, 1.0)))
		ct += 0.14

	# --- Brüllen: Druckwellen, Atemhauch und Standschübe
	var roars: Array = timing["roar"]
	for rw in roars:
		var ra: float = float(rw[0])
		var rb: float = float(rw[1])
		cue.call(ra, func():
			A.play("roar-5", 3, 0.78)
			_atem_light(l_mouth, 5.0, rb - ra)
			if is_instance_valid(rig) and rig.skel:
				Fx.pulse(F, rig.body_point("body") + Vector3(0, -rig.body_point("body").y + 0.15, 0), 20.0, Color(0.5, 0.58, 0.72), 0.8, 3.2)
			if G.main.cine.running:
				G.main.cine.flash(Color(0.78, 0.86, 1.0), 0.05, 0.1, 0.5, 0.2)
				G.main.cine.shots[G.main.cine.i]["hand"] = 0.06)
		var rt: float = ra + 0.1
		while rt < rb:
			var rtt: float = rt
			cue.call(rtt, func():
				if not is_instance_valid(rig) or not rig.skel:
					return
				var hp: Vector3 = rig.body_point("head")
				var dir: Vector3 = (G.main.player.global_position + Vector3(0, 1.4, 0) - hp).normalized()
				Fx.burst(F, hp + dir * rng.randf_range(1.5, 3.0), Color(0.55, 0.6, 0.7, 0.32), 10, 5.0, 0.6, 0.8, false, 0.5)
				var gp: Vector3 = rig.body_point("body")
				gp.y = 0.2
				Fx.burst(F, gp + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-4, 2)), Color(0.55, 0.57, 0.63, 0.4), 8, 4.0, 0.6, 0.8, false, 0.2))
			rt += 0.17

	# --- Schattenatem (24.783 - 26.033 s)
	var br: Array = timing["breath"]
	var b0: float = float(br[0])
	var b1: float = float(br[1])
	cue.call(b0, func():
		A.play("magic-5", 2, 0.62)
		_atem_light(l_mouth, 6.5, b1 - b0)
		Fx.pulse(F, G.main.player.global_position - Vector3(0, 0, 2.0) + Vector3(0, 0.15, 0), 9.0, Color(0.42, 0.36, 0.85), 0.9, 3.0))
	var bt2: float = b0
	while bt2 < b1:
		var btt: float = bt2
		cue.call(btt, func():
			if not is_instance_valid(rig) or not rig.skel:
				return
			var hp: Vector3 = rig.body_point("head")
			var dir: Vector3 = (G.main.player.global_position + Vector3(0, 1.2, 0) - hp).normalized()
			var q: Vector3 = hp + dir * rng.randf_range(1.2, 5.5) + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.4, 0.7), rng.randf_range(-0.7, 0.7))
			Fx.burst(F, q, Color(0.4, 0.36, 0.82, 0.88), 16, 9.0, 0.24, 0.55, true, -0.5)
			Fx.burst(F, q, Color(0.03, 0.03, 0.055, 0.82), 9, 4.5, 0.75, 0.95, false, 0.5)
			if rng.randf() < 0.5:
				Fx.bolt(F, q, q + Vector3(rng.randf_range(-2, 2), rng.randf_range(-2, 2), rng.randf_range(-2, 2)), Color(0.5, 0.45, 0.95)))
		bt2 += 0.085

	# --- Schattenklaue: Aufladen an der rechten Hand bis zum Hieb (27.1 - 29.053 s)
	var cl: Array = timing["claw"]
	var c0: float = float(cl[0])
	var c1: float = float(cl[1])
	var ht: float = c0 + 0.06
	while ht < c1 - 0.05:
		var htt: float = ht
		cue.call(htt, func():
			if not is_instance_valid(rig) or not rig.skel:
				return
			var hp: Vector3 = rig.body_point("hand.R")
			Fx.burst(F, hp + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)), Color(0.55, 0.62, 0.95, 0.9), 9, 2.2, 0.1, 0.45, true, 1.5)
			if rng.randf() < 0.55:
				Fx.bolt(F, hp + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)), hp + Vector3(rng.randf_range(-2.4, 2.4), rng.randf_range(-1.0, 2.4), rng.randf_range(-2.4, 2.4)), Color(0.6, 0.7, 1.0))
			if rng.randf() < 0.35:
				_flash_at(hp, Color(0.62, 0.72, 1.0), 4.0, 12.0, 0.16))
		ht += 0.085

	# --- Der Hieb selbst (Einschlag 29.053 s, bereits als Explosion EV 4 enthalten)
	cue.call(c1, func():
		A.play("roar-3", 2, 1.05)
		if G.main.cine.running:
			G.main.cine.flash(Color(0.8, 0.88, 1.0), 0.04, 0.09, 0.5, 0.5)
			G.main.cine.shots[G.main.cine.i]["hand"] = 0.09)

	cues.sort_custom(func(a, b): return a[0] < b[0])

	return [{
		"camfn": camfn, "t": dur, "in": 1.1, "out": 0.55, "dof": 0.0,
		"titles": [[31.15, 33.7, "Der Schattendrache", "Wächter der Schattenkluft"]],
		"call": func():
			# Der Spieler steht wie der Platzhalter der Referenz bei Blender (0, -4, 0).
			var pl = G.main.player
			if is_instance_valid(pl):
				pl.global_position = _bw(Vector3(0.0, -4.0, 0.0), ORG) + Vector3(0, 0.1, 0)
				pl.face_now(Vector3(b.global_position.x, 0.0, b.global_position.z) - pl.global_position)
				pl.velocity = Vector3.ZERO
				pl.set_state("idle")
			# Das Nebeltor liegt mitten im Blickfeld der Anfangseinstellung, wenn die Kamera
			# wie in Blender hinter dem Spieler steht: für die Sequenz ausblenden.
			var gate = world.fog_gate
			if is_instance_valid(gate) and gate.visible:
				gate.visible = false
				undo.append(func():
					if is_instance_valid(gate):
						gate.visible = true)
			if is_instance_valid(rig) and rig.ap:
				rig.cur = "Schattendrache_Phase2"
				rig.ap.stop(true)
				rig.ap.speed_scale = 1.0
				rig.ap.play("Schattendrache_Phase2", 0.0)
				rig.ap.pause()
				rig.ap.seek(0.0, true)
			if not A.mute_sfx:
				snd.play()
			_riss_set(3.0, 26.0),
		"cues": cues,
	}]


# Maullicht für Atem/Brüllen weich an- und ausblenden.
static func _atem_light(l: OmniLight3D, energy: float, dur: float) -> void:
	if not is_instance_valid(l):
		return
	var tw = l.create_tween()
	tw.tween_property(l, "light_energy", energy, 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.05, dur - 0.45))
	tw.tween_property(l, "light_energy", 0.0, 0.4)


# ---------------------------------------------------------------- Bosse: Auftritt

static func boss_short(b) -> Array:
	clear()
	var t = _bs(b, [0.3, 2.4, 0.6], [0.15, 1.9, 0.55], 0.75, 0.7, 2.0)
	t.merge({"text": _info(b).name}, true)
	return [t]

static func boss_intro(b) -> Array:
	clear()
	_key(b, 1.6)
	match b.id:
		"glocke": return _intro_glocke(b)
		"mutter": return _intro_mutter(b)
		"frost": return _intro_frost(b)
		"prinz": return _intro_prinz(b)
		"koenig": return _intro_koenig(b)
		"klinge": return _intro_klinge(b)
		"geist": return _intro_geist(b)
		"zwillinge": return _intro_zwillinge(b)
		"wendel": return _intro_wendel(b)
		"drache": return _intro_drache(b)
	return boss_short(b)

static func _walk_in(b, line: Array) -> Dictionary:
	var pp: Vector3 = G.main.world.arena_entry
	return {"a": pp + Vector3(-1.9, 0.7, -1.2), "b": pp + Vector3(-0.9, 1.9, -2.4), "la": pp + Vector3(0, 1.4, 1), "lb": _e(b, 0.6), "t": 4.0, "in": 0.8, "fov": 50, "say": line,
		"call": func():
			A.music("cs_trauer", 1.0)
			b.rig.play(b.d.idle, 0.3)}

static func _name_shot(b, snd: String, pitch: = 0.6, anim: = "Sword_Heavy_D") -> Dictionary:
	var s = _bs(b, [-0.35, 1.7, 0.35], [-0.12, 2.3, 0.6], 0.8, 0.62, 4.2)
	s.merge(_title(b), true)
	s["call"] = func():
		A.play(snd, 4, pitch)
		A.music(_info(b).music, 0.6)
		b.rig.restart(anim, 0.15, 0.55)
	s["cues"] = [[0.8, _shake(0.05)], [1.6, _shake(0.012)]]
	return s

static func _intro_glocke(b) -> Array:
	var g = _gate()
	var V = "Vharok"
	return [
		_walk_in(b, [[V, "Jorin?"]]),
		_bs(b, [2.6, 1.4, 0.9], [2.2, 1.2, 0.85], 0.8, 0.85, 4.5, {"fov": 46, "call": _snd("bell-2", 4, 0.5),
			"say": [[V, "Nein. Zu schwer, dein Schritt. Er war erst neun."]]}),
		g.s.sh(Vector3(2.4, 1.9, -3.8), Vector3(1.7, 1.6, -2.8), Vector3(0.35, 0.95, -0.95), Vector3(0.35, 1.0, -0.9), 5.0, {"in": 0.5, "fov": 42,
			"cues": [[0.4, _snd("impactWood_medium_000", 2, 0.7)], [1.3, _snd("impactWood_medium_000", 2, 0.75)], [2.3, _snd("impactWood_medium_000", 0, 0.7)]],
			"say": [[V, "Mein Sohn stand vor dem Tor. Ich habe ihn rufen hören."]]}),
		g.s.sh(Vector3(-0.2, 1.7, 7.4), Vector3(-1.0, 1.7, 6.6), Vector3(-3.4, 1.4, 4.2), Vector3(-3.5, 1.8, 4.4), 6.0, {"out": 0.5, "fov": 42,
			"call": func(): g.bell.play("Zombie_Idle", 0.4, 0.4),
			"say": [[V, "Ein Schlag, und sie hätten geöffnet. Das Seil lag in meiner Hand."], [V, "Der König hatte Stille befohlen. Also war ich still."]]}),
		_bs(b, [0.45, 0.95, 0.72], [0.25, 0.85, 0.78], 0.82, 0.85, 5.0, {"in": 0.4, "fov": 42, "call": _anim(b, "Idle_Shield_Break", 0.3, 0.35),
			"say": [[V, "Jetzt läute ich. Jeden Tag. Bis er den Weg nach Hause findet."]]}),
		_over(b, 3.6, {"say": [[V, "Und du wirst mich NICHT zum Schweigen bringen!"]], "call": _anim(b, "Sword_Heavy_A", 0.2, 0.3)}),
		_name_shot(b, "bell-2", 0.5),
	]

static func _intro_mutter(b) -> Array:
	var r = _bedroom()
	var S = "Seraphine"
	r.queen.visible = false
	return [
		_walk_in(b, [[S, "Leise. Sie schlafen endlich."]]),
		_bs(b, [2.4, 1.5, 0.55], [1.7, 1.2, 0.7], 0.7, 0.8, 6.5, {"fov": 44, "call": func():
				b.rig.restart("Fixing_Kneeling", 0.3, 0.3)
				A.play("wind-2", -6, 0.6),
			"say": [[S, "Vharok hat sie gerufen, mit seiner Glocke. Alle kamen. Keiner hat sie zugedeckt."], [S, "Das mache jetzt ich."]]}),
		r.s.sh(Vector3(-1.3, 1.7, 1.6), Vector3(-0.8, 1.6, 0.9), Vector3(0.75, 1.55, -1.55), Vector3(0.75, 1.6, -1.55), 7.0, {"in": 0.5, "fov": 40,
			"say": [[S, "Ich war Lioras Ärztin. Ich sagte dem König, der nächste Abend wäre ihr letzter."], [S, "Es war eine Vermutung. Verstehst du? Eine Vermutung."]]}),
		r.s.sh(Vector3(0.9, 1.3, 1.5), Vector3(0.6, 1.2, 1.0), Vector3(0, 0.75, -0.1), Vector3(0, 0.7, -0.4), 6.0, {"out": 0.6, "fov": 40,
			"say": [[S, "Ein ganzes Land ist verbrannt, weil ich mir nicht sicher war."]]}),
		_bs(b, [0.5, 0.95, 0.75], [0.3, 0.8, 0.8], 0.85, 0.87, 7.5, {"in": 0.5, "fov": 40, "call": _anim(b, "Idle", 0.5, 0.4),
			"say": [[S, "Also gebe ich ihr die Atemzüge der Toten. Einen nach dem anderen. Solange sie atmet, hatte ich nicht recht."]]}),
		_over(b, 4.5, {"say": [[S, "Leg dich hin, Kind. Deiner reicht ihr für einen ganzen Tag."]], "call": _anim(b, "Spell_Simple_Enter", 0.3, 0.3)}),
		_name_shot(b, "magic-3", 0.45, "Spell_Double_Enter"),
	]

static func _intro_frost(b) -> Array:
	var s = _st("night")
	s.interior(9, 16, 6, "frost", "brick_blue")
	for i in 20:
		var ix = (-1.0 if i % 2 else 1.0) * (3.4 + Stage.hsh(i) * 0.5)
		s.prop("icespike", Vector3(ix, 0, -7.4 + i * 0.75), i, 0.2 + Stage.hsh(i, 2.0) * 0.22)
	s.prop("sarcophagus", Vector3(-2.9, 0, -6.6), 0.5, 0.9)
	s.motes(Color(0.8, 0.88, 1.0, 0.8), 90, Vector3(0.05, -0.2, 0), 0.012, Vector3(3.5, 2.5, 7))
	s.spot(Vector3(0, 5.5, 5.5), Vector3(0, 1, -2), Color(0.6, 0.75, 1.0), 8.0, 30, 18)
	s.lamp(Vector3(3, 2.4, -5), Color(1.0, 0.6, 0.3), 1.8, 6.0, true)
	s.prop("arch", Vector3(0, 0, -5.6), 0.0, 0.9)
	s.lamp(Vector3(-2.8, 3.0, -1.0), Color(1.0, 0.65, 0.35), 2.2, 8.0, true)
	s.lamp(Vector3(2.5, 3.0, 2.8), Color(0.65, 0.75, 1.0), 2.4, 8.0)
	var q = s.queen(Vector3(0, 0, 5.0), PI, "Walk_Formal", {"speed": 0.8})
	var w = s.frost(Vector3(0, 0, -3.6), 0.0, "Sword_Idle", {"speed": 0.5})
	var k = s.king(Vector3(0, 0, -7.3), 0.0, "Idle", {"speed": 0.5})
	var I = "Isolde"
	return [
		_walk_in(b, [[I, "Weiter gehst du nicht."]]),
		_bs(b, [2.7, 1.8, 0.35], [2.3, 1.3, 0.5], 0.5, 0.7, 5.5, {"fov": 44, "call": _snd("wind-1", -4, 0.8),
			"say": [[I, "Unter diesem Eis liegt Königin Selene. Leise. Sie hat es nie gemocht, wenn man über sie redet."]]}),
		s.sh(Vector3(2.6, 1.6, -2.4), Vector3(2.0, 1.6, -2.8), Vector3(0, 1.3, 2.8), Vector3(0, 1.3, 0.0), 7.5, {"in": 0.6, "fov": 44,
			"call": func(): s.walk(q, Vector3(0, 0, -1.6), 6.8),
			"say": [[I, "Sie wollte ihre Tochter gehen lassen. In Frieden. Bei Nacht."], [I, "Sie wollte dem König die Krone nehmen, und ich stand vor seiner Tür."]]}),
		s.sh(Vector3(-1.7, 1.6, -1.4), Vector3(-1.4, 1.6, -1.9), Vector3(0, 1.5, -3.6), Vector3(0.5, 1.5, -3.6), 6.5, {"fov": 40,
			"cues": [[2.6, func():
				w.play("Walk_R", 0.3, 0.8)
				s.walk(w, Vector3(1.7, 0, -3.6), 2.0)], [4.7, func(): w.play("Sword_Idle", 0.4, 0.5)]],
			"say": [["Aldric", "Tritt beiseite, Isolde."], [I, "Und ich trat beiseite."]]}),
		s.sh(Vector3(3.6, 1.6, 0.4), Vector3(3.2, 1.4, 0.1), Vector3(0, 0.9, -2.3), Vector3(0, 0.5, -2.0), 5.5, {"out": 0.9, "fov": 42,
			"call": func():
				q.position = Vector3(0, 0, -1.7)
				k.position = Vector3(0, 0, -3.1)
				k.restart("Melee_Uppercut", 0.1, 0.5),
			"cues": [[0.7, func():
				A.play("impactPunch_heavy_000", 0, 0.6)
				q.restart("Death01", 0.1, 0.7)]],
			"say": [[I, "Er wollte sie nur aufhalten, sagt er. Nur einen Schritt."]]}),
		_bs(b, [0.4, 1.0, 0.78], [0.2, 0.85, 0.82], 0.84, 0.86, 5.5, {"in": 0.5, "fov": 40,
			"say": [[I, "Ich bin seitdem keinen Schritt mehr gegangen. Für niemanden."]]}),
		_over(b, 4.0, {"say": [[I, "Ich trete nie wieder beiseite."]], "call": _anim(b, "Sword_Regular_A", 0.2, 0.25)}),
		_name_shot(b, "ice-1", 0.6),
	]

static func _intro_prinz(b) -> Array:
	var r = _bedroom()
	r.nurse.visible = false
	r.nun.visible = false
	r.s.prop("toy_horse", Vector3(0.95, 0.0, 4.55), 0.6, 1.4)
	r.s.lamp(Vector3(-0.8, 2.6, 3.9), Color(1.0, 0.7, 0.4), 2.2, 6.0, true)
	var C = "Corvin"
	return [
		_walk_in(b, [[C, "Noch eine Karre? Stell sie zu den anderen."]]),
		_bs(b, [2.8, 1.7, 0.4], [2.3, 1.3, 0.55], 0.6, 0.8, 7.0, {"fov": 46, "call": func():
				b.rig.restart("Mining", 0.3, 0.45)
				A.play("campfire-1", 2, 0.7),
			"say": [[C, "Das Feuer hat Hunger. Vater hat Hunger. Und ich bin ein guter Sohn."], [C, "Weißt du, wie oft er nach mir gefragt hat? In hundert Jahren?"]]}),
		r.s.sh(Vector3(-1.3, 1.6, 3.4), Vector3(-0.9, 1.6, 3.9), Vector3(0.4, 1.5, 5.2), Vector3(0.45, 1.4, 5.15), 5.5, {"in": 0.5, "fov": 42,
			"say": [[C, "Ich stand in der Tür. Jede Nacht. Ich dachte, irgendwann dreht er sich um."]]}),
		r.s.sh(Vector3(1.3, 1.75, 6.0), Vector3(1.1, 1.72, 5.8), Vector3(0.8, 1.2, 0.35), Vector3(0.8, 1.2, 0.35), 6.5, {"out": 0.6, "fov": 38,
			"say": [[C, "Für sie hat er die Sonne angehalten. Für mich hat er nicht einmal den Kopf gehoben."]]}),
		_bs(b, [0.45, 0.95, 0.75], [0.25, 0.82, 0.8], 0.86, 0.88, 7.0, {"in": 0.5, "fov": 40, "call": _anim(b, "Idle", 0.4, 0.5),
			"say": [[C, "Also bringe ich ihm Holz. Dörfer. Menschen. Je heller es brennt, desto eher muss er herschauen."]]}),
		_over(b, 3.8, {"say": [[C, "Du brennst bestimmt schön hell."]], "call": _anim(b, "Sword_Heavy_B", 0.2, 0.28)}),
		_name_shot(b, "roar-2", 0.7),
	]

static func _intro_koenig(b) -> Array:
	var g = _gate()
	var K = "Aldric"
	var r = _bedroom()
	for f in [r.king, r.queen, r.nun, r.nurse, r.prince]:
		f.visible = false
	var list = [
		_walk_in(b, [[K, "Leise. Sie schläft."]]),
		r.s.sh(Vector3(-2.4, 1.8, 2.4), Vector3(-1.3, 1.5, 1.4), Vector3(0, 0.8, 0), Vector3(0, 0.9, 0), 6.0, {"fov": 42,
			"say": [[K, "Sieben Jahre alt. Seit hundert Jahren sieben Jahre alt."], [K, "Sie hat heute besser geatmet. Fast wie früher."]]}),
		_bs(b, [0.6, 1.1, 0.7], [0.4, 0.95, 0.76], 0.84, 0.86, 6.5, {"fov": 40,
			"say": [[K, "Vharok. Seraphine. Isolde. Du hast sie alle zu mir getragen, wie man Briefe trägt."]]}),
	]
	if G.flag("horse"):
		list.append(_player(4.5, {"say": [[K, "Und das? Das ist ... Corvins Pferd."]], "call": _snd("cloth1", -6, 0.7)}))
		list.append(_bs(b, [-0.5, 0.9, 0.75], [-0.35, 0.8, 0.8], 0.84, 0.8, 6.0, {"fov": 38, "call": _anim(b, "Zombie_Idle", 0.6, 0.4),
			"say": [[K, "Wann habe ich meinen Sohn zuletzt angesehen? Ich weiß es nicht. Gott, ich weiß es nicht."]]}))
	list.append_array([
		g.s.sh(Vector3(1.9, 1.6, 4.2), Vector3(1.4, 1.6, 3.6), Vector3(0, 1.5, 1.75), Vector3(0, 1.5, 1.75), 7.5, {"in": 0.5, "fov": 40,
			"cues": [[0.5, _snd("impactWood_medium_000", 0, 0.5)], [4.2, func():
				g.warden.play("Jog_Fwd", 0.3, -0.4)
				g.s.walk(g.warden, Vector3(0.6, 0, 4.4), 2.6)]],
			"say": [[K, "Ich kenne dich. Du hast am Tor gestanden. Du hast den Riegel vorgelegt, wie ich es befahl."], [K, "Und dann hast du ihn wieder hochgehoben. Du allein. Du kamst nur zu spät."]]}),
		_over(b, 6.5, {"in": 0.5, "say": [[K, "Deshalb bist du eidlos. Du hast als Einziger Nein gesagt."], [K, "Sag es kein zweites Mal. Geh nach Hause."]]}),
		_player(2.6, {"call": func(): G.main.player.rig.restart("Sword_Block", 0.3, 0.35)}),
		_bs(b, [0.3, 1.0, 0.5], [0.15, 0.9, 0.6], 0.8, 0.88, 5.0, {"fov": 42, "call": _snd("thunder-1", 0, 0.6),
			"say": [[K, "Gut. Dann musst du an ihrem Vater vorbei."]]}),
	])
	var n = _name_shot(b, "roar-5", 0.6)
	n["cues"] = [[0.3, func(): Fx.bolt(G.main.fx_root, b.global_position + Vector3(0, 30, 0), b.global_position, Color(1.0, 0.75, 0.35))], [0.8, _shake(0.05)], [1.6, _shake(0.012)]]
	list.append(n)
	return list

static func _intro_wendel(b) -> Array:
	var W = "Wendel"
	return [
		_walk_in(b, [[W, "Halt. Hier geht keiner durch."]]),
		_bs(b, [-0.5, 1.6, 0.6], [-0.3, 1.3, 0.7], 0.65, 0.75, 6.0, {"fov": 44, "call": _anim(b, "Idle", 0.5, 0.4),
			"say": [[W, "Ich kenne diesen Gang. Du hast ihn geübt, neben mir, jeden Morgen."], [W, "Wir haben ausgelost, wer den Riegel vorlegt. Du weißt noch, wer das kurze Holz zog?"]]}),
		_over(b, 4.5, {"say": [[W, "Seitdem bewache ich dein Werk. Wenn du jetzt öffnest, war alles umsonst."]]}),
		_name_shot(b, "impactMetal_heavy_002", 0.6, "Sword_Regular_A"),
	]

# ---------------------------------------------------------------- Bosse: Phasenwechsel

static func boss_phase(b, transform: Callable) -> Array:
	clear()
	_key(b, 1.1)
	match b.id:
		"glocke": return _phase_glocke(b, transform)
		"mutter": return _phase_mutter(b, transform)
		"frost": return _phase_frost(b, transform)
		"prinz": return _phase_prinz(b, transform)
		"koenig": return _phase_sonne(b, transform) if b.phase >= 2 else _phase_koenig(b, transform)
		"drache": return _phase_drache(b, transform)
		"klinge": return _phase_klinge(b, transform)
		"geist": return _phase_geist_drei(b, transform) if b.phase >= 2 else _phase_geist(b, transform)
		"zwillinge": return _phase_zwillinge(b, transform)
	return [_hit(b, "roar-2", 0.7, []), _morph(b, transform, "ash", 2.2, 4.2), _new_form(b, [])]

static func _burst3(b, col: Color) -> Callable:
	return func():
		for i in 3:
			Fx.burst(G.main.fx_root, b.global_position + Vector3(0, b.height * (0.2 + i * 0.3), 0), col, 90, 4.0 + i, 0.12, 1.6, true, 1.0)

# Kamerarichtung, aus der man "need" Meter Abstand ohne Wand im Weg hat.
static func _view(p: Vector3, yaw: float, need: float, y: float) -> Array:
	var w = G.main.world
	var space = G.main.get_viewport().world_3d.direct_space_state
	var best: = [Vector3(sin(yaw), 0, cos(yaw)), 0.0]
	for ang in [0.2, -0.35, 0.75, -0.9, 1.5, -1.5, 2.3, -2.3, PI]:
		var dir = Vector3(sin(yaw + ang), 0, cos(yaw + ang))
		var d = need
		if w.arena_radius > 0.0:
			var o: Vector3 = p - w.arena_center
			o.y = 0
			var along = o.dot(dir)
			var lim: float = w.arena_radius - 0.6
			d = min(need, -along + sqrt(max(0.0, along * along - o.length_squared() + lim * lim)))
		var q = PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p + dir * d + Vector3(0, y, 0), 1)
		var hit = space.intersect_ray(q)
		if hit:
			d = min(d, p.distance_to(Vector3(hit.position.x, p.y, hit.position.z)) - 0.4)
		if d >= need - 0.1:
			return [dir, need]
		if d > best[1]:
			best = [dir, d]
	return best

# Die Verwandlung: Hülle schliesst sich, hinter ihr (und einem Blitz) wechselt die Gestalt,
# dann bricht sie auf. "node" ist die sichtbare Figur, um die sich die Hülle legt.
static func _morph(b, transform: Callable, kind: String, radius: float, height: float, node = null, o: = {}) -> Dictionary:
	var num: int = b.phase + 1
	var col: Color = {"bell": Color(1.0, 0.72, 0.4), "egg": Color(0.85, 1.0, 0.9), "ice": Color(0.85, 0.95, 1.0), "ash": Color(1.0, 0.5, 0.15),
		"sun": Color(1.0, 0.82, 0.45), "nova": Color(1.0, 0.97, 0.88), "leaves": Color(1.0, 0.8, 0.7), "stars": Color(0.8, 0.85, 1.0)}[kind]
	var snd: String = {"bell": "bell-3", "egg": "magic-5", "ice": "ice-3", "ash": "campfire-1", "sun": "magic-4", "nova": "magic-4", "leaves": "wind-1", "stars": "magic-3"}[kind]
	var roar: String = {"bell": "roar-5", "egg": "roar-3", "ice": "ice-1", "ash": "roar-5", "sun": "roar-5", "nova": "thunder-1", "leaves": "impactMetal_heavy_002", "stars": "thunder-1"}[kind]
	var T: float = 4.2 if kind == "nova" else 3.3
	var need: = radius * 2.0 + height * 0.55 + 2.0
	var st: = {"m": null, "p": Vector3.ZERO, "dir": Vector3.FORWARD, "d": need}
	var cam = func(f: float, side: float, up: float) -> Vector3:
		return st.p + st.dir.rotated(Vector3.UP, side) * max(radius + 1.6, st.d * f) + Vector3(0, up, 0)
	var shot: = {"t": T + 2.4, "fov": 54, "dof": 0.0,
		"a": func(): return cam.call(1.12, -0.12, max(1.7, height * 0.3)),
		"b": func(): return cam.call(0.92, 0.22, max(2.1, height * 0.55)),
		"la": func(): return st.p + Vector3(0, height * 0.4, 0),
		"lb": func(): return st.p + Vector3(0, height * 0.48, 0)}
	shot["call"] = func():
		var who = node if node != null and is_instance_valid(node) else b
		st.p = who.global_position
		var v = _view(st.p, who.yaw, need * 1.12, height * 0.5)
		st.dir = v[0]
		st.d = v[1] / 1.12
		var m = Morph.new(kind, radius, height)
		G.main.fx_root.add_child(m)
		m.global_position = st.p
		keys.append(m)
		st.m = m
		who.rig.restart("Spell_Double_Enter", 0.3, 0.18)
		A.play(snd, 4, 0.55)
	var cues: = [
		[0.35, func(): st.m.grow(T - 1.1)],
		[T - 0.9, func():
			st.m.strain(0.9)
			G.main.cine.shots[G.main.cine.i]["hand"] = 0.05],
		[T - 0.22, func(): G.main.cine.flash(col, 0.2, 0.22, 0.8, 0.96)],
		[T, func():
			transform.call()
			b.rig.position = Vector3.ZERO
			b.rig.restart("Sword_Heavy_D", 0.0, 0.3)
			A.music(_info(b).music3 if num >= 3 else _info(b).music2, 0.5)],
		[T + 0.3, func():
			st.m.burst()
			b.rig.restart("Sword_Heavy_D", 0.0, 0.5)
			A.play(roar, 6, 0.7)
			Fx.shockwave(G.main.fx_root, b.global_position, 14.0, 0.0, null, col, 10.0)
			G.main.cine.shots[G.main.cine.i]["hand"] = 0.09],
		[T + 1.3, func(): G.main.cine.shots[G.main.cine.i]["hand"] = 0.012],
	]
	if kind == "nova":
		# der alte Körper löst sich nach oben ins Licht auf
		cues.push_front([0.1, func():
			b.rig.create_tween().tween_property(b.rig, "position:y", height * 0.33, T - 1.4)
			Fx.burst(G.main.fx_root, st.p + Vector3(0, 1.5, 0), col, 220, 3.0, 0.09, 2.8, true, 3.0)])
	shot["cues"] = cues
	shot.merge(o, true)
	return shot

static func _new_form(b, line: Array, o: = {}) -> Dictionary:
	var s = _reveal(b, line)
	s.merge(_title(b, b.phase + 1), true)
	s.merge(o, true)
	return s

static func _phase_glocke(b, tr: Callable) -> Array:
	var g = _gate()
	var V = "Vharok"
	return [
		_hit(b, "bell-3", 0.5, [[V, "Warte."]]),
		_bs(b, [-0.4, 1.0, 0.55], [-0.25, 0.85, 0.6], 0.55, 0.6, 4.5, {"fov": 40, "call": _anim(b, "Fixing_Kneeling", 0.4, 0.3),
			"say": [[V, "Diese Haltung. Diese Hände. Ich kenne dich."]]}),
		g.s.sh(Vector3(-5.4, 2.0, 6.8), Vector3(-4.4, 1.9, 5.8), Vector3(-1.4, 1.6, 2.2), Vector3(-0.6, 1.5, 1.8), 7.5, {"in": 0.4, "fov": 46, "dof": 0.6,
			"cues": [[0.6, _snd("impactWood_medium_000", 2, 0.55)], [1.7, _snd("impactWood_medium_000", 2, 0.5)]],
			"say": [[V, "Wir standen nebeneinander. Du am Tor. Ich am Seil."], [V, "Keiner von uns hat den anderen angesehen."]]}),
		g.s.sh(Vector3(1.1, 1.4, -2.9), Vector3(0.8, 1.1, -2.2), Vector3(0.35, 0.9, -0.95), Vector3(0.35, 0.5, -0.95), 4.5, {"out": 0.5, "fov": 40,
			"cues": [[1.4, func():
				g.boy.restart("Death01", 0.2, 0.5)
				A.play("impactSoft_medium_000", -2, 0.6)]],
			"say": [[V, "Und irgendwann hat das Klopfen aufgehört."]]}),
		_bs(b, [0.2, 0.95, 0.4], [0.1, 1.1, 0.55], 0.6, 0.85, 5.0, {"in": 0.3, "fov": 44, "call": func():
				b.rig.restart("Spell_Double_Enter", 0.3, 0.16)
				A.play("roar-4", 2, 0.6)
				_burst3(b, Color(1.0, 0.45, 0.08)).call(),
			"cues": [[1.0, _snd("impactBell_heavy_001", 5, 0.4)], [1.1, _shake(0.08)]],
			"say": [[V, "Dann läuten wir jetzt zusammen. FÜR ALLE, DIE DRAUSSEN BLIEBEN!"]]}),
		_morph(b, tr, "bell", 2.6, 5.4),
		_new_form(b, [[V, "Hört ihr sie? Sie läutet von selbst."]]),
	]

static func _phase_mutter(b, tr: Callable) -> Array:
	var r = _bedroom()
	r.king.visible = false
	r.queen.visible = false
	r.prince.visible = false
	r.nurse.position = Vector3(-0.95, 0, 0.1)
	r.nurse.rotation.y = PI / 2.0
	r.nurse.play("Sitting_Idle", 0.0, 0.5)
	r.s.prop("throne", Vector3(-1.05, -0.35, 0.1), PI / 2.0, 0.45)
	var S = "Seraphine"
	return [
		_hit(b, "hurt-3", 1.2, [[S, "Diese Glut an dir. Du rastest an ihrem Feuer. Elsbeth schickt dich."]]),
		r.s.sh(Vector3(-2.7, 1.5, 1.9), Vector3(-2.2, 1.45, 1.5), Vector3(-0.4, 0.95, 0), Vector3(-0.2, 0.85, -0.2), 7.0, {"in": 0.5, "fov": 42,
			"say": [[S, "Meine kleine Schwester. Sie durfte immer singen."], [S, "Ich durfte die Spritzen setzen. Ich durfte die Wahrheit sagen."]]}),
		r.s.sh(Vector3(0.1, 1.5, -0.4), Vector3(0.25, 1.55, -0.65), Vector3(0.75, 1.6, -1.55), Vector3(0.75, 1.62, -1.55), 4.5, {"out": 0.5, "fov": 38,
			"say": [[S, "Rate, wen von uns beiden das Kind lieber hatte."]]}),
		_bs(b, [-0.5, 1.0, 0.45], [-0.3, 1.15, 0.6], 0.55, 0.75, 6.0, {"in": 0.3, "fov": 44, "call": func():
				b.rig.restart("Fixing_Kneeling", 0.3, 0.3)
				A.play("magic-3", 2, 0.4),
			"cues": [[1.2, func():
				for i in 7:
					var a = i * TAU / 7.0
					Fx.strike(G.main.fx_root, b.global_position + Vector3(cos(a), 0, sin(a)) * 3.0, 1.2, 0.3 + i * 0.12, 0.0, null, "hands")], [2.2, _shake(0.05)]],
			"say": [[S, "Hört ihr mich, meine Lieben? Ich brauche noch einmal eure Hände."]]}),
		_morph(b, tr, "egg", 2.8, 6.0, null, {"say": [[S, "Alle eure Hände."]]}),
		_new_form(b, [[S, "Siehst du? Hier schläft man gut. Hier weckt einen niemand."]]),
	]

static func _phase_frost(b, tr: Callable) -> Array:
	var s = _st("night")
	s.ground("snow", 40, 40)
	s.spot(Vector3(0, 12, -6), Vector3(0, 0, 0), Color(0.65, 0.78, 1.0), 10.0, 26, 24)
	s.motes(Color(0.85, 0.9, 1.0, 0.9), 160, Vector3(0.1, -0.35, 0.05), 0.016, Vector3(6, 4, 6))
	s.prop("sarcophagus", Vector3.ZERO, PI / 2.0)
	s.prop("statue_angel", Vector3(0, 0, 4.4), PI, 1.1)
	_snowfield(s)
	s.frost(Vector3(0, 0, -1.9), 0.0, "Fixing_Kneeling", {"speed": 0.2})
	var g = s.fig(Vector3(4.2, 0, -5.2), -0.6, Rig.ARMOR_SETS.gawen, "Idle", {"body": "chain", "speed": 0.5})
	var I = "Isolde"
	var met = G.flag("npc_gawen")
	return [
		_hit(b, "ice-2", 0.6, [[I, "Du kämpfst wie jemand, der etwas gutmachen will."]]),
		s.sh(Vector3(2.7, 1.5, -5.4), Vector3(1.9, 1.3, -4.4), Vector3(0, 1.0, -1.6), Vector3(0, 0.9, -1.0), 7.0, {"in": 0.6, "fov": 44,
			"say": [[I, "Ich habe sie selbst begraben. Der Boden war verbrannt. Ich habe so lange geweint, bis er gefror."]]}),
		s.sh(Vector3(-1.4, 1.4, -0.2), Vector3(-1.2, 1.4, -0.5), Vector3(0, 1.2, -1.9), Vector3(4.2, 1.5, -5.2), 6.5, {"out": 0.6, "fov": 44,
			"cues": [[4.0, func():
				g.rotation.y = 2.4
				g.play("Walk_Fwd", 0.4, 0.7)
				s.walk(g, Vector3(7.5, 0, -8.5), 4.0)]],
			"say": [[I, "Jemand kam und stand hinter mir im Schnee. Er hat nichts gesagt. Dann ging er."],
				[I, "Er lebt? Gawen lebt?" if met else "Gawen. Du Narr. Ich hätte mich umgedreht."]]}),
		_bs(b, [-0.35, 0.95, 0.6], [-0.2, 0.85, 0.7], 0.75, 0.85, 5.0, {"in": 0.4, "fov": 40, "call": _anim(b, "Idle", 0.5, 0.4),
			"say": [[I, "Majestät. Ich höre Euch. Diesmal bleibe ich stehen."]]}),
		_bs(b, [0.3, 1.3, 0.2], [0.1, 1.7, 0.35], 0.4, 0.6, 3.6, {"fov": 48, "call": func():
				b.rig.restart("Sword_GroundPound", 0.2, 0.35)
				A.play("impactGlass_heavy_000", 4, 0.5)
				_burst3(b, Color(0.5, 0.82, 1.0)).call(),
			"cues": [[0.9, func():
				A.play("ice-3", 5, 0.5)
				for i in 10:
					var a = i * TAU / 10.0
					Fx.strike(G.main.fx_root, b.global_position + Vector3(cos(a), 0, sin(a)) * 4.5, 1.2, 0.05 + i * 0.06, 0.0, null, "ice")], [1.0, _shake(0.09)]]}),
		_morph(b, tr, "ice", 2.0, 4.2),
		_new_form(b, [[I, "Der Winter gehört mir. Er ist alles, was mir geblieben ist."]]),
	]

static func _phase_prinz(b, tr: Callable) -> Array:
	var s = _st("gold")
	s.interior(9, 9, 5, "chamber", "brick")
	s.prop("child_bed", Vector3(-2.7, 0, -2.2), 0.7)
	s.prop("globe_stand", Vector3(2.5, 0, -2.3), 0.0, 0.8)
	s.prop("clutter", Vector3(2.2, 0, 1.4), 2.0, 0.6)
	for i in 14:
		s.block(Vector3(-1.9 + Stage.hsh(i, 3.0) * 1.6, 0.07, -1.6 + Stage.hsh(i, 4.0) * 1.0), Vector3(0.14, 0.14, 0.14), "wood").rotation.y = i * 0.7
	s.kit("sword_shield_broken", Vector3(1.6, 0, -3.4), 0.3, 0.6)
	s.spot(Vector3(3.6, 4.4, -3), Vector3(0, 0.4, 0), Color(1.0, 0.75, 0.45), 8.0, 32, 14)
	s.motes(Color(1.0, 0.85, 0.6, 0.6), 50, Vector3(0, -0.03, 0), 0.008, Vector3(3, 2, 3))
	var l = s.child(Vector3(0.75, 0, 0), -PI / 2.0, "Idle", {"speed": 0.8})
	s.prince(Vector3(-0.75, 0, 0), PI / 2.0, "Fixing_Kneeling", {"speed": 0.2})
	# Mond steht auf einer Spielzeugtruhe zwischen den beiden
	s.block(Vector3(0.0, 0.24, 0.12), Vector3(0.42, 0.48, 0.34), "wood")
	var horse = s.prop("toy_horse", Vector3(0.0, 0.475, 0.12), PI / 2.0 - 0.3, 1.5)
	var C = "Corvin"
	return [
		_hit(b, "hurt-1", 0.8, [[C, "Nein. Nein, wo ist es ... wo ist Mond ..."]]),
		s.sh(Vector3(0.4, 1.35, 2.7), Vector3(0.1, 1.1, 1.9), Vector3(0, 0.95, 0), Vector3(0.05, 0.85, 0), 8.0, {"in": 0.6, "fov": 42,
			"say": [["Liora", "Es heißt Mond. Papa hat keine Zeit, aber Mond hat immer Zeit."], [C, "Sie war die Einzige, die mich gesehen hat."]]}),
		s.sh(Vector3(0.7, 1.25, 0.9), Vector3(0.55, 1.25, 0.7), Vector3(-0.75, 1.15, 0), Vector3(-0.75, 1.15, 0), 5.5, {"out": 0.6, "fov": 38,
			"call": func():
				l.visible = false
				horse.visible = false,
			"say": [[C, "Und ich habe mir gewünscht, dass sie stirbt. Jede Nacht. Damit er endlich frei ist."]]}),
		_bs(b, [-0.35, 0.95, 0.5], [-0.2, 0.85, 0.6], 0.7, 0.85, 4.5, {"in": 0.3, "fov": 40, "call": _anim(b, "Fixing_Kneeling", 0.3, 0.3),
			"say": [[C, "Was für ein Bruder wünscht sich so etwas?"]]}),
		_bs(b, [0.25, 1.1, 0.35], [0.1, 1.5, 0.5], 0.6, 0.8, 4.5, {"fov": 46, "call": func():
				b.rig.restart("Spell_Double_Enter", 0.3, 0.16)
				A.play("campfire-1", 4, 0.5)
				_burst3(b, Color(1.0, 0.35, 0.05)).call(),
			"cues": [[0.7, func(): Fx.fire(G.main.fx_root, b.global_position + Vector3(0, 0.3, 0), 1.4)], [1.0, _shake(0.06)], [1.5, _snd("roar-1", 3, 0.7)]],
			"say": [[C, "Sieh her, Vater. Ich brenne auch. SIEH HER!"]]}),
		_morph(b, tr, "ash", 2.3, 4.2),
		_new_form(b, [[C, "Alles brennt. Jetzt MUSS er mich sehen."]]),
	]

# Der Schattendrache: die Schwingen erwachen, Blitze schlagen um ihn ein, dann bricht der
# Sturm los. Ab hier kämpft er entfesselt (Phase 2).
static func _phase_drache(b, tr: Callable) -> Array:
	var D = "Der Schattendrache"
	var kopf = func(): return b.global_position + b.forward() * 8.0 + Vector3(0, 4.0, 0)
	var T = 6.0
	var s1 = {"t": T + 0.4, "fov": 56, "dof": 0.12, "in": 0.9,
		"a": func(): return G.main._cam_point(b, 2.5, 21.0, 1.6),
		"b": func(): return G.main._cam_point(b, 1.85, 15.0, 4.2),
		"la": func(): return b.global_position + b.forward() * 6.0 + Vector3(0, 2.6, 0),
		"lb": func(): return kopf.call() + Vector3(0, 0.5, 0),
		"call": func():
			A.music("", 0.6)
			b.rig.restart("Drache_Fluegel_Erwachen", 0.25, 0.72)
			A.play("roar-5", 5, 0.55),
		"cues": [
			[0.5, func():
				for i in 4:
					Fx.burst(G.main.fx_root, kopf.call() + Vector3(randf_range(-3, 3), randf_range(-1, 3), randf_range(-3, 3)), Color(0.42, 0.32, 0.95, 0.85), 34, 7.0, 0.2, 1.0, true, 1.5)],
			[1.4, _snd("thunder-1", 5, 0.5)],
			[1.5, _shake(0.07)],
			[2.3, func():
				_zapfx(kopf.call() + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)), 30.0, 0.05).call()
				Fx.bolt(G.main.fx_root, kopf.call() + Vector3(6, 30, -4), kopf.call(), Color(0.65, 0.75, 1.0))],
			[3.0, func():
				b.rig.restart("Drache_Finale", 0.2, 0.72)
				A.play("roar-5", 6, 0.8)],
			[3.5, _shake(0.11)],
			[3.9, func():
				Fx.shockwave(G.main.fx_root, b.global_position, 22.0, 0.0, null, Color(0.55, 0.7, 1.0), 12.0)
				Fx.burst(G.main.fx_root, kopf.call(), Color(0.55, 0.7, 1.0), 160, 20.0, 0.24, 1.0, true, 0.5)],
			[4.4, func():
				for i in 12:
					var a = i * TAU / 12.0
					var q = b.center() + Vector3(cos(a), 0, sin(a)) * (9.0 + (i % 3) * 5.0)
					Fx.strike(G.main.fx_root, q, 2.0, 0.5 + (i % 4) * 0.05, 0.0, null, "lightning")
					Fx.bolt(G.main.fx_root, q + Vector3(randf_range(-2, 2), 30, randf_range(-2, 2)), q, Color(0.6, 0.75, 1.0))],
		],
		"say": [[D, "Du hast die Schattenkluft geweckt. Jetzt wecke auch mich."]]}
	var s2 = {"t": T + 2.2, "fov": 50, "dof": 0.2,
		"a": func(): return G.main._cam_point(b, 2.2, 18.0, 2.0),
		"b": func(): return G.main._cam_point(b, 2.75, 22.0, 5.5),
		"la": func(): return b.global_position + b.forward() * 4.0 + Vector3(0, 3.0, 0),
		"lb": func(): return b.global_position + b.forward() * 7.0 + Vector3(0, 4.4, 0),
		"cues": [
			[T, func():
				tr.call()
				b.rig.restart("Drache_Finale", 0.0, 0.55)
				A.music(_info(b).music2, 0.5)
				G.main.cine.flash(Color(0.75, 0.85, 1.0), 0.22, 0.24, 0.85, 0.96)],
			[T + 0.25, func():
				Fx.shockwave(G.main.fx_root, b.global_position, 30.0, 0.0, null, Color(0.55, 0.7, 1.0), 12.0)
				Fx.burst(G.main.fx_root, kopf.call(), Color(0.55, 0.7, 1.0), 200, 24.0, 0.26, 1.2, true, 0.5)
				A.play("roar-5", 7, 0.7)
				_shake(0.12).call()],
			[T + 0.9, func():
				_zapfx(kopf.call(), 32.0, 0.05).call()
				Fx.bolt(G.main.fx_root, b.global_position + Vector3(10, 34, -8), b.global_position, Color(0.65, 0.75, 1.0))],
			[T + 1.3, _shake(0.012)],
		]}
	var titel = _reveal(b, [[D, "Dann zeige ich dir, was im Sturm schläft."]], {"t": 5.5})
	titel.merge(_title(b, 2), true)
	return [s1, s2, titel]

static func _phase_koenig(b, tr: Callable) -> Array:
	var K = "Aldric"
	var r = _bedroom()
	r.queen.visible = false
	r.nun.visible = false
	r.nurse.visible = false
	r.prince.visible = false
	return [
		_hit(b, "roar-2", 0.6, []),
		r.s.sh(Vector3(-1.5, 1.6, 1.6), Vector3(-1.0, 1.4, 1.1), Vector3(0, 1.1, 0), Vector3(0, 1.1, 0), 4.5, {"fov": 38,
			"call": _snd("wind-2", -2, 0.6),
			"say": [[K, "Nicht. Nicht ausgehen. Bitte."]]}),
		r.s.sh(Vector3(-0.9, 1.0, 1.0), Vector3(-0.7, 1.0, 0.8), Vector3(0.5, 0.95, 0.2), Vector3(0.3, 0.9, 0.0), 8.0, {"in": 0.5, "out": 0.6, "fov": 40,
			"say": [["Liora", "Papa? Muss ich Angst haben, wenn es dunkel wird?"], [K, "Nein, mein Herz. Es wird nicht dunkel. Das verspreche ich dir."]]}),
		_bs(b, [-0.4, 0.95, 0.4], [-0.25, 0.85, 0.5], 0.5, 0.65, 6.0, {"in": 0.3, "fov": 40, "call": _anim(b, "Fixing_Kneeling", 0.3, 0.3),
			"say": [[K, "Noch einen Tag. Das ist alles. Ich wollte immer nur noch einen Tag."]]}),
		_bs(b, [0.25, 1.1, 0.3], [0.1, 1.6, 0.5], 0.6, 0.85, 5.0, {"fov": 46, "call": func():
				b.rig.restart("Spell_Double_Enter", 0.3, 0.14)
				A.play("magic-4", 4, 0.4)
				_burst3(b, Color(1.0, 0.5, 0.08)).call(),
			"cues": [[1.4, _shake(0.08)], [1.5, _snd("thunder-1", 5, 0.5)], [2.4, _burst3(b, Color(1.0, 0.7, 0.2))]],
			"say": [[K, "Und wenn die ganze Welt dafür brennt: ICH LASSE SIE NICHT GEHEN!"]]}),
		_morph(b, tr, "sun", 2.3, 4.6),
		_new_form(b, []),
	]

static func _phase_sonne(b, tr: Callable) -> Array:
	var K = "Aldric"
	var S = "Die gefangene Sonne"
	var r = _bedroom()
	for f in [r.queen, r.nun, r.nurse, r.prince]:
		f.visible = false
	r.king.position = Vector3(1.0, 0, 0.35)
	var c = _cosmos()
	var k = c.king(Vector3(0, 0, 0), 0.0, "Fixing_Kneeling", {"speed": 0.25})
	var l = c.child(Vector3(-1.6, 1.3, 0.6), 0.4, "Idle", {"speed": 0.3})
	var rise = func():
		c.walk(c.sun, c.sun.position + Vector3(0, 5.0, -6.0), 7.0)
		c.walk(l, l.position + Vector3(0, 1.2, 0), 7.0)
		A.play("thunder-1", 3, 0.45)
	return [
		_hit(b, "roar-2", 0.5, [[K, "Halt still. Halt STILL ... ich kann sie nicht mehr halten."]]),
		r.s.sh(Vector3(-1.9, 1.7, 2.0), Vector3(-1.2, 1.4, 1.3), Vector3(0, 0.9, 0), Vector3(0, 1.0, -0.2), 8.0, {"in": 0.6, "fov": 40,
			"cues": [[0.3, _snd("wind-2", -4, 0.5)]],
			"say": [["Liora", "Papa. In meinem Traum ist etwas Helles. Es will nicht weg."], ["Liora", "Es hat Angst vor dem Dunkeln. Wie ich."]]}),
		c.sh(Vector3(2.6, 0.8, 5.5), Vector3(1.0, 1.2, 7.5), Vector3(0, 1.6, 0), Vector3(0, 4.0, -6), 8.0, {"in": 0.6, "out": 0.5, "fov": 56, "dof": 0.2, "call": rise,
			"say": [["Elsbeth", "Die Sonne, die er verschlang, hat hundert Jahre in ihm gelegen. Und hundert Jahre lang hat sie dieselben Träume gehabt wie das Kind."]]}),
		_bs(b, [0.2, 1.3, 0.3], [0.05, 1.9, 0.55], 0.6, 0.9, 5.0, {"in": 0.4, "fov": 48, "call": func():
				b.rig.restart("Spell_Double_Enter", 0.3, 0.12)
				A.play("magic-4", 5, 0.3)
				_burst3(b, Color(1.0, 0.8, 0.35)).call(),
			"cues": [[1.0, _shake(0.1)], [1.8, _burst3(b, Color(1.0, 0.95, 0.7))], [2.6, _snd("impactBell_heavy_001", 5, 0.3)]],
			"say": [[S, "Lass es nicht dunkel werden. LASS ES NICHT DUNKEL WERDEN."]]}),
		_morph(b, tr, "nova", 5.0, 10.0),
		_new_form(b, [["Elsbeth", "Das ist nicht mehr der König. Das ist alles, was er nicht untergehen ließ."]], {"t": 6.0}),
	]

static func _cosmos() -> Stage:
	var s = _st("star")
	s.ground("cobble_wet", 70, 70)
	s.stars(900, 150.0, Color(0.9, 0.9, 1.0), 0.4)
	s.sun = s.sun_disc(Vector3(0, 6, -34), 9.0, Color(1.0, 0.56, 0.2), 1.7)
	for i in 3:
		var tm = TorusMesh.new()
		tm.inner_radius = 11.0 + i * 3.2
		tm.outer_radius = tm.inner_radius + 0.18
		var ring = MeshInstance3D.new()
		ring.mesh = tm
		ring.material_override = Lib.emat("cosmos_ring", Color(1.0, 0.55, 0.2), 2.0)
		s.sun.add_child(ring)
		ring.rotation = Vector3(PI / 2.0 + i * 0.35, 0, i * 0.5)
	for i in 26:
		var a = i * TAU / 26.0
		var r = 9.0 + Stage.hsh(i, 61.0) * 16.0
		var q = s.prop(["rock0", "rock1", "pillar_broken", "rubble_pile"][i % 4], Vector3(sin(a) * r, 1.0 + Stage.hsh(i, 62.0) * 9.0, cos(a) * r - 6.0), a, 0.5 + Stage.hsh(i, 63.0))
		q.rotation = Vector3(Stage.hsh(i, 1.0) * TAU, a, Stage.hsh(i, 2.0))
	s.spot(Vector3(0, 8, -14), Vector3(0, 0.5, 0), Color(1.0, 0.65, 0.3), 12.0, 30, 30)
	s.lamp(Vector3(3, 3, 5), Color(0.55, 0.5, 1.0), 3.0, 12.0)
	s.motes(Color(1.0, 0.75, 0.4), 200, Vector3(0, 0.25, 0.1), 0.02, Vector3(9, 6, 9))
	return s

# ---------------------------------------------------------------- Seitenbosse

const REN: = ["helm_hood", "chest_leather", "belt_dark", "skirt_tatter", "vambrace_leather", "boot_leather", "glove_leather"]

static func _shrine() -> Stage:
	var s = _st("forest")
	s.ground("ground", 80, 80)
	s.prop("shrine_gate", Vector3(0, 0, -4.5))
	s.prop("statue_angel", Vector3(0, 0, -8.0), 0.0, 0.8)
	var water = s.block(Vector3(8.5, 0.02, 0), Vector3(5.0, 0.04, 70), "ice")
	water.material_override = Lib.world("ice")
	for i in 4:
		for x in [-1.0, 1.0]:
			s.prop("stone_lantern", Vector3(x * 2.7, 0, -3.0 + i * 2.6), 0.0, 0.85)
		s.lamp(Vector3((-2.7 if i % 2 else 2.7), 1.3, -3.0 + i * 2.6), Color(1.0, 0.6, 0.25), 1.2, 4.5, true)
	for i in 16:
		s.block(Vector3(Stage.hsh(i, 71.0) * 0.5 - 0.25, 0.015, -4.0 + i * 0.8), Vector3(1.4, 0.03, 0.62), "stone").rotation.y = Stage.hsh(i, 72.0) * 0.3 - 0.15
	s.scatter(["Pine_1", "Pine_3", "Pine_5", "TwistedTree_1"], 30, 12.0, 26.0, 73.0, 1.3)
	s.scatter(["DeadTree_1", "Pine_3", "Pine_5"], 14, 27.0, 36.0, 74.0, 2.0)
	s.scatter(["Grass_Common_Short", "Fern_1", "Grass_Common_Tall", "Bush_Common"], 110, 5.0, 16.0, 75.0, 0.75)
	s.scatter(["rock0", "rock1", "rock2"], 12, 8.0, 15.0, 76.0, 0.6)
	s.skyline(["rock0", "rock3"], 14, 48.0, 0.0, 77.0, 7.0)
	s.prop("burnt_house", Vector3(-10, 0, -9), 0.8, 0.9)
	s.spot(Vector3(-4, 13, -9), Vector3(0, 0, 0), Color(0.75, 0.9, 1.0), 10.0, 30, 30)
	s.lamp(Vector3(0, 4, 4), Color(0.7, 0.85, 0.8), 1.6, 10.0)
	s.motes(Color(0.75, 0.95, 0.6, 0.9), 90, Vector3(0, 0.03, 0), 0.015, Vector3(8, 2, 8))
	return s

static func _observatory() -> Stage:
	var s = _st("night")
	s.ground("cobble_snow", 22, 22)
	s.block(Vector3(0, -15.0, 0), Vector3(20, 28, 20), "rock_snow")
	for i in 7:
		var u = -9.6 + i * 3.2
		s.prop("balustrade", Vector3(u, 0, -10.6))
		s.prop("balustrade", Vector3(-10.6, 0, u), PI / 2.0)
		s.prop("balustrade", Vector3(10.6, 0, u), PI / 2.0)
	for i in 7:
		var a = PI * 0.62 + i * PI * 0.125
		var pos = Vector3(sin(a) * 8.6, 0, cos(a) * 8.6)
		s.prop("column", pos, 0.0, 1.1)
		if i < 6 and i != 2 and i != 3:
			var m = a + PI * 0.0625
			var beam = s.block(Vector3(sin(m) * 8.6, 5.85, cos(m) * 8.6), Vector3(3.5, 0.4, 0.8), "stone")
			beam.rotation.y = m
			s.prop("tapestry_blue", Vector3(sin(m) * 8.7, 5.6, cos(m) * 8.7), m + PI, 1.0)
	s.prop("armillary", Vector3(-3.6, 0, -4.2), 0.3, 1.4)
	s.prop("telescope", Vector3(4.2, 0, -3.6), 2.5, 1.3)
	s.prop("globe_stand", Vector3(-5.2, 0, 0.6), 0.0, 1.2)
	s.prop("table_set", Vector3(5.4, 0, 0.4), -1.3)
	s.prop("bookshelf", Vector3(-7.2, 0, -2.0), PI / 2.0)
	s.prop("bookshelf", Vector3(7.2, 0, -2.6), -PI / 2.0)
	s.scatter(["clutter", "candle_cluster", "clutter", "rubble_pile"], 12, 4.2, 7.5, 81.0, 0.65)
	for i in 4:
		var x = -4.8 + i * 3.2
		s.prop("stone_lantern", Vector3(x, 0, -6.4), 0.0, 0.9)
		s.lamp(Vector3(x, 1.4, -6.0), Color(1.0, 0.6, 0.28), 1.0, 4.5, true)
	s.cloud_sea(-14.0, Color(0.3, 0.36, 0.55), 280, 130.0)
	s.skyline(["rock0", "rock1", "rock2"], 11, 75.0, -20.0, 82.0, 10.0)
	s.stars(700, 150.0, Color(0.85, 0.9, 1.0), 0.35)
	s.sun_disc(Vector3(-24, 30, -90), 4.0, Color(0.75, 0.82, 1.0), 1.8)
	s.spot(Vector3(-6, 13, -4), Vector3(0, 0, 0), Color(0.65, 0.76, 1.0), 9.0, 34, 30)
	s.lamp(Vector3(0, 3.5, 4.5), Color(1.0, 0.75, 0.5), 1.8, 10.0)
	s.motes(Color(0.9, 0.93, 1.0, 0.8), 100, Vector3(0.2, -0.25, 0), 0.014, Vector3(9, 4, 9))
	return s

static func _intro_klinge(b) -> Array:
	var s = _shrine()
	var R = "Ren"
	var ren = s.fig(Vector3(0, 0, -2.6), PI, REN, "Fixing_Kneeling", {"speed": 0.15, "weapon": "w_katana", "scale": 0.95})
	var t = _shrine()
	t.fig(Vector3(-0.9, 0, 0), PI / 2.0, REN, "Sword_Idle", {"speed": 0.5, "weapon": "w_katana"})
	var boy = t.prince(Vector3(0.9, 0, 0.1), -PI / 2.0, "Sword_Regular_A", {"speed": 0.35, "weapon": "w_longsword", "scale": 0.7})
	t.fig(Vector3(2.2, 0, -2.6), -0.7, Stage.NURSE, "Sitting_Idle", {"female": true, "speed": 0.4})
	return [
		_walk_in(b, [[R, "Du gehst leise. Nicht leise genug."]]),
		s.sh(Vector3(-2.2, 1.5, 3.4), Vector3(-1.4, 1.3, 1.6), Vector3(0, 1.1, -2.6), Vector3(0, 1.0, -3.2), 7.0, {"in": 0.6, "fov": 44,
			"say": [[R, "Hier hat die Königin gebetet. Jeden Abend, als es noch Abende gab."], [R, "Jemand muss den Ort behalten."]]}),
		t.sh(Vector3(0.6, 1.5, 3.6), Vector3(-0.4, 1.4, 3.2), Vector3(0, 1.0, 0), Vector3(0.2, 1.0, 0), 8.0, {"in": 0.6, "out": 0.6, "fov": 42,
			"call": func(): boy.restart("Sword_Regular_A", 0.1, 0.35),
			"say": [[R, "Ich habe einem Jungen das Schwert beigebracht. Ich habe ihm nicht beigebracht, wann man es weglegt."], [R, "Als er das erste Dorf anzündete, bin ich gegangen. Ich hätte bleiben sollen."]]}),
		s.sh(Vector3(1.2, 1.4, -0.3), Vector3(0.8, 1.4, -0.9), Vector3(0, 1.3, -2.6), Vector3(0, 1.4, -2.6), 4.0, {"fov": 40,
			"call": func():
				ren.rotation.y = 0.0
				s.lamp(Vector3(1.2, 2.2, -0.8), Color(0.85, 0.95, 1.0), 2.2, 6.0),
			"cues": [[0.8, func(): ren.play("Sword_Idle", 0.7, 0.4)]],
			"say": [[R, "Seitdem geht niemand mehr an mir vorbei."]]}),
		_over(b, 3.6, {"say": [[R, "Zieh. Ich will sehen, ob du bleiben kannst."]], "call": _anim(b, "Sword_Regular_A", 0.2, 0.2)}),
		_name_shot(b, "impactMetal_heavy_002", 1.3, "Sword_Regular_A"),
	]

static func _phase_klinge(b, tr: Callable) -> Array:
	var R = "Ren"
	return [
		_hit(b, "hurt-1", 1.1, [[R, "Gut. Du siehst die Klinge."]]),
		_bs(b, [-0.4, 1.5, 0.45], [-0.2, 1.2, 0.55], 0.6, 0.7, 6.0, {"fov": 40, "call": _anim(b, "Fixing_Kneeling", 0.4, 0.25),
			"say": [[R, "Der Junge hat nur die Klinge gesehen. Nie, was über ihr liegt."], [R, "Sieh hin."]]}),
		_morph(b, tr, "leaves", 1.4, 3.0),
		_new_form(b, [[R, "Wo nichts mehr unter dir ist, kannst du nicht zurückweichen."]]),
	]

static func _intro_zwillinge(b) -> Array:
	var s = _observatory()
	var K = "Kaspar"
	var M = "Melchior"
	var ka = s.bellman(Vector3(-1.7, 0, -1.8), 0.35, "Sitting_Idle", {"speed": 0.35, "weapon": "w_maul", "scale": 1.35})
	var me = s.fig(Vector3(1.7, 0, -1.6), -0.35, Rig.ARMOR_SETS.wache, "Idle", {"body": "steel", "speed": 0.4, "weapon": "w_sabre", "scale": 0.98})
	s.prop("s_tower", Vector3(-3.0, 0.8, -1.3), 0.3, 1.5)
	return [
		_walk_in(b, [[M, "Kaspar. Da ist jemand. Ich höre Schritte."], [K, "Die Sonne hat keine Schritte. Dann ist es nicht wichtig."]]),
		s.sh(Vector3(-0.5, 2.2, 5.8), Vector3(0.3, 1.7, 3.6), Vector3(0, 1.5, -1.8), Vector3(0, 1.4, -2.0), 8.0, {"in": 0.6, "fov": 46,
			"say": [[M, "Die Astronomen befahlen: Seht hin, bis sie weitergeht."], [K, "Also sahen wir hin. Bis die Augen verbrannten."]]}),
		s.sh(Vector3(3.6, 1.8, 1.2), Vector3(2.8, 1.7, 0.6), Vector3(0, 1.3, -1.8), Vector3(0, 1.5, -2.2), 7.0, {"out": 0.6, "fov": 42,
			"cues": [[4.5, func():
				ka.play("Idle", 0.6, 0.4)
				me.play("Sword_Idle", 0.5, 0.6)]],
			"say": [[M, "Niemand hat uns abgelöst."], [K, "Und niemand geht an das Wissen. Nicht, solange wir zu zweit sind."]]}),
		_over(b, 3.8, {"say": [[M, "Bruder, führ mich!"], [K, "Links von dir. Ich bin da."]], "call": _anim(b, "Sword_Heavy_A", 0.2, 0.25)}),
		_name_shot(b, "bell-3", 0.8),
	]

static func _phase_zwillinge(b, tr: Callable) -> Array:
	var N = "Sternwächter"
	var who = b
	if b.get("partner") != null and is_instance_valid(b.partner):
		# Der zweite Wächter steht still, solange die Verwandlung läuft
		b.partner.set_physics_process(false)
		b.partner.velocity = Vector3.ZERO
		if float(b.get("life")) <= 0.0:
			who = b.partner
	return [
		_hit(who, "hurt-2", 0.7, [[N, "Bruder? ... Bruder, sag etwas."]]),
		_bs(who, [-0.3, 1.2, 0.35], [-0.15, 0.95, 0.5], 0.4, 0.6, 5.0, {"in": 0.3, "fov": 40, "call": _anim(who, "Fixing_Kneeling", 0.4, 0.3),
			"say": [[N, "Gib mir deine Hände. Ich sehe für uns beide weiter."]]}),
		_morph(b, tr, "stars", 2.7, 5.2, who),
		_new_form(b, [[N, "Zwei Wachen. Ein Posten. Er wird nicht verlassen."]]),
	]

# ---------------------------------------------------------------- Bosse: Tod

static func boss_death(b) -> Array:
	clear()
	_key(b, 0.9)
	var p0: Vector3 = b.global_position
	var lines = []
	var last = []
	match b.id:
		"glocke":
			lines = [["Vharok", "Hörst du das? Nichts. Es ist ganz still."], ["Vharok", "Jorin? Da bist du ja. Ich habe dich gar nicht kommen hören."]]
			last = [["Elsbeth", "Nach hundert Jahren schweigt die Glocke. Der erste Zacken ist dein."]]
		"mutter":
			lines = [["Seraphine", "Sag Elsbeth, sie darf aufhören zu singen."], ["Seraphine", "Ich hätte mich so gern geirrt. Nur dieses eine Mal."]]
			last = [["Elsbeth", "Hunderte Atemzüge steigen auf und verwehen. Der zweite Zacken ist dein."]]
		"frost":
			var g = "Sag Gawen, ich hätte mich umgedreht." if G.flag("npc_gawen") else "Falls du Gawen findest: Ich hätte mich umgedreht."
			lines = [["Isolde", "Ich bin stehen geblieben, Majestät. Habt Ihr es gesehen?"], ["Isolde", g]]
			last = [["Elsbeth", "Das Eis schließt sich über zwei Frauen, die einander treu waren. Der dritte Zacken ist dein."]]
		"prinz":
			lines = [["Corvin", "War es hell genug? Hat er hergesehen?"], ["Corvin", "Nimm Mond mit. Er hat immer Zeit."]]
			last = [["Elsbeth", "Im Gebälk liegt ein kleines Holzpferd, kaum angesengt. Du steckst es ein. Der vierte Zacken ist dein."]]
		"koenig":
			lines = [["Aldric", "Es ist ... still in mir. Sie ist raus."], ["Aldric", "Sie hatte nie Angst vor dem Dunkeln."], ["Aldric", "Das war ich."]]
		"wendel":
			lines = [["Wendel", "Gut geschlagen. Du hast nichts verlernt."], ["Wendel", "Der Riegel ... wenn du ihn hebst, leg ihn nicht wieder vor."]]
			last = [["Elsbeth", "Der letzte der Torwache legt sich nieder. Hinter ihm wartet das Tor."]]
		"klinge":
			var c = "Sag dem Jungen ... nein. Er hört auf keinen Lehrer mehr."
			if G.flag("boss_prinz"):
				c = "Du hast den Jungen gesehen. Am Ende. Hat er das Schwert weggelegt?"
			lines = [["Ren", c], ["Ren", "Sag Sayo, sie muss nicht mehr auf mich warten."]]
			last = [["Elsbeth", "Zwischen den Lampen wird es still. Jemand wird den Schrein wieder fegen müssen."]]
		"zwillinge":
			lines = [["Sternwächter", "Ist sie ... untergegangen?"], ["Sternwächter", "Schreib auf, Bruder: Abend."]]
			last = [["Elsbeth", "Zwei Männer, die nicht wegsehen durften, schließen endlich die Augen."]]
	if b.id == "klinge":
		return _death_klinge(b, lines, last)
	if b.id == "geist":
		return _death_geist(b)
	if b.id == "mutter":
		return _death_mutter(b, lines, last)
	var out = [
		_bs(b, [0.7, 1.5, 0.75], [0.45, 1.25, 0.45], 0.35, 0.15, 3.6, {"fov": 48, "cues": [[0.6, _snd("impactSoft_heavy_001", 2, 0.5)]], "call": _snd("impactBell_heavy_001", 2, 0.4)}),
		_bs(b, [0.35, 0.85, 0.42], [0.2, 0.75, 0.36], 0.12, 0.1, 5.0, {"fov": 40, "say": lines}),
	]
	if b.id == "koenig":
		var r = _bedroom()
		for f in [r.king, r.queen, r.nun, r.prince]:
			f.visible = false
		out.append(r.s.sh(Vector3(-2.2, 1.6, 2.2), Vector3(-1.5, 1.4, 1.5), Vector3(0, 0.9, 0), Vector3(0, 0.9, 0), 4.5, {"in": 0.8, "fov": 40, "out": 1.0,
			"say": [["Elsbeth", "Fünf Zacken. Und ein Kind, das noch immer Luft holt."]]}))
		return out
	if b.id == "drache":
		# Der Drache bäumt sich auf, dann löst er sich entlang seines Körpers in Asche und Blitzen auf.
		var d1 = {"t": 4.6, "fov": 46, "in": 0.6, "out": 0.7,
			"a": func(): return G.main._cam_point(b, 2.25, 20.0, 1.8),
			"b": func(): return G.main._cam_point(b, 2.6, 16.0, 4.0),
			"la": func(): return b.global_position + b.forward() * 14.0 + Vector3(0, 3.0, 0),
			"lb": func(): return b.global_position + b.forward() * 18.0 + Vector3(0, 3.6, 0),
			"cues": [[0.5, _snd("roar-5", 3, 0.45)], [1.4, _shake(0.04)], [2.6, _shake(0.02)]]}
		var d2 = {"t": 4.8, "fov": 42, "in": 0.5, "out": 0.8,
			"a": func(): return G.main._cam_point(b, 2.9, 23.0, 2.6),
			"b": func(): return G.main._cam_point(b, 2.15, 27.0, 8.0),
			"la": func(): return b.global_position + b.forward() * 14.0 + Vector3(0, 2.6, 0),
			"lb": func(): return b.global_position + b.forward() * 14.0 + Vector3(0, 8.5, 0),
			"call": func():
				A.play("thunder-1", 2, 0.5)
				for i in 14:
					var q = b.global_position + b.forward() * (2.0 + i * 1.6)
					Fx.burst(G.main.fx_root, q + Vector3(randf_range(-2.0, 2.0), 0.8 + (i % 5) * 0.9, randf_range(-2.0, 2.0)), Color(0.55, 0.7, 1.0), 80, 4.0, 0.16, 2.2, true, 0.4)
					Fx.burst(G.main.fx_root, q + Vector3(randf_range(-2.0, 2.0), 0.6 + (i % 4) * 0.8, randf_range(-2.0, 2.0)), Color(0.62, 0.64, 0.72, 0.9), 70, 2.5, 0.5, 2.6, false, -0.6),
			"cues": [[0.3, _shake(0.05)]]}
		return [d1, d2]
	var side: bool = _info(b).side or b.id in ["klinge", "zwillinge"]
	out.append(_bs(b, [-0.2, 1.4, 0.6], [0.0, 2.4, 1.2], 0.2, 0.8, 5.0, {"say": last, "call": func():
		A.play("bell-2", 0, 0.5)
		b.rig.visible = false
		for i in 4:
			Fx.burst(G.main.fx_root, p0 + Vector3(0, 0.4 + i * 0.4, 0), Color(1.0, 0.8, 0.45), 120, 2.5, 0.08, 3.0, true, 1.6)
		if side or b.id == "wendel":
			return
		var sh = Lib.prop("crown_shard")
		G.main.fx_root.add_child(sh)
		sh.global_position = p0 + Vector3(0, 0.6, 0)
		sh.scale = Vector3.ONE * 2.2
		var l = OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.3)
		l.light_energy = 2.5
		l.omni_range = 5.0
		sh.add_child(l)
		var tw = sh.create_tween().set_parallel()
		tw.tween_property(sh, "global_position", p0 + Vector3(0, b.height * 0.75, 0), 4.0)
		tw.tween_property(sh, "rotation:y", 7.0, 6.0)}))
	return out

# Seraphine wird von den Haenden, die sie trugen, in die Gruft zurueckgeholt
static func _death_mutter(b, lines: Array, last: Array) -> Array:
	var p0: Vector3 = b.global_position
	var toward: Vector3 = G.main.player.global_position - p0
	toward.y = 0
	toward = (toward.normalized() if toward.length() > 0.5 else Vector3(0, 0, -1))
	var side: = toward.rotated(Vector3.UP, 0.6)
	return [
		{"a": p0 + side * 7.0 + Vector3(0, 2.6, 0), "b": p0 + side * 6.0 + Vector3(0, 2.2, 0), "la": p0 + Vector3(0, 0.8, 0), "lb": p0 + Vector3(0, 0.8, 0), "t": 5.0, "fov": 52, "say": lines},
		{"a": p0 + side * 6.5 + Vector3(0, 3.6, 0), "b": p0 + side * 7.0 + Vector3(0, 4.2, 0), "la": p0 + Vector3(0, 1.0, 0), "lb": p0 + Vector3(0, 0.4, 0), "t": 6.0, "fov": 55, "call": func(): _drag_down(b, p0, toward)},
		{"a": p0 + side * 4.5 + Vector3(0, 4.5, 0), "b": p0 + side * 3.5 + Vector3(0, 6.0, 0), "la": p0, "lb": p0, "t": 5.0, "fov": 50, "out": 1.0, "say": last},
	]

static func _drag_down(b, p0: Vector3, toward: Vector3):
	var old: = StandardMaterial3D.new()
	old.albedo_color = Color(0.42, 0.36, 0.28)
	old.roughness = 0.8
	old.emission_enabled = true
	old.emission = Color(0.05, 0.14, 0.09)
	var base_yaw: float = atan2(toward.x, toward.z)
	for i in 4:
		var ang: float = base_yaw + PI / 4.0 + i * PI / 2.0
		var out: = Vector3(sin(ang), 0, cos(ang))
		var hand: = Lib.prop("knochenhand", {"bone": old})
		G.main.fx_root.add_child(hand)
		hand.global_position = p0 + out * 2.1 + Vector3(0, -5.0, 0)
		hand.scale = Vector3.ONE * 0.7
		hand.rotation = Vector3(0, ang + PI, 0)
		keys.append(hand)
		var tw: = hand.create_tween()
		tw.tween_interval(i * 0.25)
		tw.tween_property(hand, "global_position", p0 + out * 1.9, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(hand, "global_position", p0 + out * 0.5 + Vector3(0, 0.3, 0), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_interval(1.2 - i * 0.25)
		tw.tween_property(hand, "global_position", p0 + out * 0.3 + Vector3(0, -6.0, 0), 2.2).set_ease(Tween.EASE_IN)
		Fx.burst(G.main.fx_root, p0 + out * 2.1 + Vector3(0, 0.2, 0), Color(0.55, 0.5, 0.45, 0.9), 40, 5.0, 0.14, 1.0, false, -9.0)
	A.play("impactMining_000", 4, 0.5)
	var sink: Tween = b.create_tween()
	sink.tween_interval(3.2)
	sink.tween_property(b, "global_position", p0 + Vector3(0, -6.0, 0), 2.2).set_ease(Tween.EASE_IN)
	sink.tween_callback(func(): b.rig.visible = false)
	# die gezaehlten Atemzuege steigen auf
	var p: = Fx.particles(Color(0.55, 0.95, 0.7, 0.9), 220, 0.07, 6.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.8
	p.direction = Vector3.UP
	p.spread = 20.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.9
	p.gravity = Vector3(0, 0.7, 0)
	G.main.fx_root.add_child(p)
	p.global_position = p0 + Vector3(0, 0.5, 0)
	keys.append(p)
	p.create_tween().tween_property(p, "emitting", false, 0.01).set_delay(5.5)

# Ren verweht: sein Koerper loest sich in weisse Funken auf, die in den Himmel steigen
static func _death_klinge(b, lines: Array, last: Array) -> Array:
	var p0: Vector3 = b.global_position
	var sky: = func(eye_y: float, dist: float, look_y: float) -> Dictionary:
		var a: Vector3 = G.main.player.global_position - p0
		a.y = 0
		a = (a.normalized() if a.length() > 0.5 else Vector3(0, 0, -1)).rotated(Vector3.UP, 0.7)
		return {"a": p0 + a * dist + Vector3(0, eye_y, 0), "la": p0 + Vector3(0, look_y, 0)}
	var low: Dictionary = sky.call(1.2, 3.4, 0.5)
	var mid: Dictionary = sky.call(1.0, 5.5, 2.4)
	var high: Dictionary = sky.call(0.6, 7.0, 9.0)
	return [
		{"a": low.a, "b": low.a.lerp(mid.a, 0.15), "la": low.la, "lb": low.la, "t": 5.0, "fov": 44, "say": lines},
		{"a": low.a.lerp(mid.a, 0.15), "b": mid.a, "la": low.la, "lb": mid.la, "t": 5.0, "fov": 50, "call": func(): _dissolve(b, p0)},
		{"a": mid.a, "b": high.a, "la": mid.la, "lb": high.la, "t": 5.5, "fov": 56, "out": 1.0, "say": last},
	]

static func _dissolve(b, p0: Vector3, breit: = true):
	var m: = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/aufloesen.gdshader")
	m.set_shader_parameter("base_y", p0.y - 0.1)
	m.set_shader_parameter("top", 0.9)
	for mi in b.rig.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m
	b.rig.set_trail(false)
	for c in b.aura.get_children():
		c.queue_free()
	var tw: Tween = b.create_tween()
	tw.tween_method(func(v): m.set_shader_parameter("progress", v), 0.0, 1.0, 5.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): b.rig.visible = false)
	A.play("wind-1", 2, 1.3)
	A.play("magic-1", -2, 0.5)
	# Drei Funkenstroeme: kleine dichte, groessere Flocken und ein hoher Zug
	var zuege: = [[520, 0.05, 6.0, 0.6, 1.3], [160, 0.12, 7.0, 0.3, 0.8], [90, 0.3, 8.0, 1.2, 1.9]]
	if not breit: # nah an der Kamera wären die großen Flocken nur helle Scheiben
		zuege = [[420, 0.03, 5.0, 0.6, 1.1], [90, 0.055, 6.0, 0.3, 0.8]]
	for spec in zuege:
		var p: = Fx.particles(Color(0.93, 0.96, 1.0, 0.95), spec[0], spec[1], spec[2])
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.8, 0.25, 0.8)
		p.direction = Vector3.UP
		p.spread = 26.0
		p.initial_velocity_min = 0.15
		p.initial_velocity_max = spec[3]
		p.gravity = Vector3(0.12, spec[4], 0.0)
		G.main.fx_root.add_child(p)
		p.global_position = p0 + Vector3(0, 0.3, 0)
		keys.append(p)
		p.create_tween().tween_property(p, "emitting", false, 0.01).set_delay(5.5)
	var l: = OmniLight3D.new()
	l.light_color = Color(0.9, 0.95, 1.0)
	l.omni_range = 9.0
	l.light_energy = 0.0
	G.main.fx_root.add_child(l)
	l.global_position = p0 + Vector3(0, 1.2, 0)
	keys.append(l)
	var lt: = l.create_tween()
	lt.tween_property(l, "light_energy", 4.0, 2.5)
	lt.tween_property(l, "light_energy", 0.0, 4.0)

# ---------------------------------------------------------------- Rens Blitzgeist

# Kamera relativ zur Arena (dem Eingang zugewandt ist -z)
static func _ar(x: float, y: float, z: float) -> Vector3:
	return G.main.world.arena_center + Vector3(x, y, z)

static func _blitze(at: Callable, n: int, radius: float, col: Color) -> Callable:
	return func():
		var p: Vector3 = at.call()
		for i in n:
			var q: = p + Vector3(sin(i * TAU / n), 0, cos(i * TAU / n)) * radius
			Fx.bolt(G.main.fx_root, q + Vector3(randf_range(-4, 4), 32.0, randf_range(-4, 4)), q, col)
		A.play("thunder-1", 4, randf_range(0.7, 1.0))

static func _intro_geist(b) -> Array:
	var R: = "Ren"
	var p: Vector3 = b.global_position
	var col: = Color(0.6, 0.8, 1.0)
	b.rig.visible = false
	b.aura.visible = false
	var da: = func():
		b.rig.visible = true
		b.aura.visible = true
		b.rig.restart("Fixing_Kneeling", 0.0, 0.2)
		G.main.cine.flash(Color(0.8, 0.9, 1.0), 0.05, 0.08, 0.7, 0.9)
		_blitze(func(): return p, 1, 0.0, col).call()
		Fx.burst(G.main.fx_root, p + Vector3(0, 1.0, 0), col, 160, 10.0, 0.11, 1.4)
		Fx.shockwave(G.main.fx_root, p, 18.0, 0.0, null, col, 14.0)
	return [
		# der Himmel über der Scheibe
		{"a": _ar(-14, 3, -22), "b": _ar(-6, 5, -18), "la": _ar(0, 30, 10), "lb": _ar(0, 20, 12), "t": 4.5, "in": 1.2, "fov": 64, "dof": 0.0,
			"call": func(): A.music("cs_trauer", 1.0),
			"cues": [[1.2, _blitze(func(): return _ar(0, 0, 0), 3, 24.0, col)], [3.0, _blitze(func(): return _ar(0, 0, 0), 5, 30.0, col)]],
			"say": [[R, "Du bist mir bis hierher gefolgt."]]},
		{"a": _ar(17, 2.2, -9), "b": _ar(14, 3.0, 7), "la": _ar(0, 2, 2), "lb": p + Vector3(0, 1.2, 0), "t": 5.5, "fov": 52, "dof": 0.15,
			"cues": [[0.8, _blitze(func(): return p, 6, 9.0, col)], [2.2, _blitze(func(): return p, 4, 5.0, col)], [3.4, da]],
			"say": [[R, "Alles, was ich nie in den Kampf getragen habe, hat der Sturm behalten."]]},
		_bs(b, [-0.5, 1.5, 0.3], [0.2, 1.25, 0.5], 0.5, 0.75, 6.0, {"fov": 40,
			"cues": [[2.6, _anim(b, "Sword_Idle", 0.9, 0.5)], [2.8, _snd("drawKnife1", 4, 0.8)]],
			"say": [[R, "Die Stille. Die Schatten. Den Zorn."], [R, "Du hast die stille Klinge gesehen. Jetzt sieh den Rest."]]}),
		_over(b, 2.6, {"call": _anim(b, "Sword_Regular_A", 0.15, 0.25), "say": []}),
		_bs(b, [-0.3, 1.8, 0.3], [-0.05, 3.2, 0.9], 0.8, 0.7, 4.6, {"text": _info(b).name, "sub": _info(b).title, "fov": 52, "out": 0.4,
			"call": func():
				b.rig.visible = true
				b.aura.visible = true
				A.music(_info(b).music, 0.5)
				A.play("thunder-1", 6, 0.6)
				b.rig.restart("Sword_Heavy_D", 0.15, 0.5),
			"cues": [[0.7, _blitze(func(): return p, 8, 6.0, col)], [0.75, _shake(0.07)], [1.7, _shake(0.012)]]}),
	]

static func _phase_geist(b, tr: Callable) -> Array:
	var R: = "Ren"
	var col: = Color(0.75, 0.55, 1.0)
	return [
		_hit(b, "hurt-1", 0.9, [[R, "Ein Schwert. Du glaubst, ich hätte nur eines."]]),
		_bs(b, [-0.5, 1.6, 0.4], [-0.15, 1.3, 0.6], 0.55, 0.7, 4.0, {"fov": 42,
			"call": _anim(b, "Fixing_Kneeling", 0.4, 0.3),
			"cues": [[1.0, _blitze(func(): return b.global_position, 5, 4.0, col)], [2.4, _blitze(func(): return b.global_position, 7, 7.0, col)]],
			"say": [[R, "Hundert Schüler. Tausend Nächte. Jeder Schritt steht noch hier."]]}),
		_morph(b, tr, "leaves", 1.6, 3.2),
		_new_form(b, [[R, "Zähl sie, wenn du kannst."]], {"cues": [[0.5, _blitze(func(): return b.global_position, 8, 8.0, col)]]}),
	]

static func _phase_geist_drei(b, tr: Callable) -> Array:
	var R: = "Ren"
	var col: = Color(1.0, 0.45, 0.5)
	return [
		_bs(b, [0.45, 1.5, 0.3], [0.25, 1.2, 0.4], 0.5, 0.45, 4.2, {"call": func():
				b.rig.restart("Hit_Knockback", 0.15, 0.3)
				A.play("hurt-2", 3, 0.7),
			"say": [[R, "Nein. Noch ... hält der Himmel."]]}),
		# hinauf ins Auge
		{"a": _live(b, 0.2, 2.6, 0.4), "la": _live_e(b, 0.8), "lb": _ar(0, 34, 8), "t": 4.6, "fov": 62, "dof": 0.0,
			"cues": [[0.6, _blitze(func(): return _ar(0, 0, 0), 8, 22.0, col)], [1.8, func():
				AreasAuge.sturm(G.main.world, 3)
				A.play("bell-3", 4, 0.4)], [2.6, _blitze(func(): return b.global_position, 3, 0.4, col)], [3.4, _blitze(func(): return b.global_position, 9, 6.0, col)]],
			"say": [[R, "Wenn ich falle, fällt er mit mir. Also falle ich nicht."]]},
		_morph(b, tr, "nova", 1.8, 3.6),
		_new_form(b, [[R, "Ein Schlag noch. Überlebe ihn."]], {"cues": [[0.4, _blitze(func(): return b.global_position, 10, 10.0, col)], [0.45, _shake(0.08)], [1.6, _shake(0.012)]]}),
	]

# ---------- Rens Blitzgeist: der letzte Schlag ----------
# Standbild in Schwarzweiß, der Schnitt durchs Bild, der Durchzug, Blitze hinauf ins Auge,
# der Himmel reißt auf, Ren pflanzt die Klinge, seine Schatten legen sich zur Ruhe.

# Das eingefrorene Bild (bild) wird zu Tusche auf Papier und von einem Hieb zerteilt:
# schnitt 0..1 zieht den Strich, spalt schiebt die Hälften auseinander, da blendet alles aus.
const TUSCHE: = """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D bild : repeat_disable, filter_linear;
uniform float dunkel = 0.2;
uniform float hell = 0.45;
uniform float schnitt = 0.0;
uniform float spalt = 0.0;
uniform float da = 1.0;
void fragment() {
	vec2 asp = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 p = (UV - 0.5) * asp;
	vec2 d = normalize(vec2(1.0, -0.36));
	float s = dot(p, vec2(-d.y, d.x));
	float l = dot(p, d);
	float vorn = mix(-1.1, 1.1, schnitt);
	float an = step(l, vorn) * step(0.001, schnitt);
	vec2 versatz = d / asp * sign(s) * spalt * 0.03 + vec2(-d.y, d.x) / asp * sign(s) * spalt * 0.012;
	vec2 uv = UV - versatz;
	vec3 c = texture(bild, uv).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 druck = mix(vec3(0.012, 0.012, 0.018), vec3(0.78, 0.79, 0.82), smoothstep(dunkel, hell, g));
	float breit = 0.0045 * smoothstep(0.0, 0.5, vorn - l) * smoothstep(1.05, 0.2, abs(l)) + 0.0008;
	float fuge = smoothstep(breit * 3.5, breit * 1.5, abs(s)) * an;
	druck = mix(druck, vec3(0.0), fuge * 0.85);
	druck = mix(druck, vec3(0.93, 0.95, 1.0), smoothstep(breit, breit * 0.3, abs(s)) * an * (1.0 - spalt * 0.6));
	COLOR = vec4(druck, da);
}
"""

# Hält das zuletzt gezeichnete Bild fest; die Grauschwellen richten sich nach seiner Helligkeit.
static func _standbild(lage: CanvasLayer, tm: ShaderMaterial):
	if DisplayServer.get_name() == "headless":
		return
	var img: Image = G.main.get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	var klein: Image = img.duplicate()
	klein.resize(64, 36)
	var werte: Array = []
	for y in range(5, 31):
		for x in 64:
			werte.append(klein.get_pixel(x, y).get_luminance())
	werte.sort()
	var lo: float = werte[int(werte.size() * 0.55)]
	tm.set_shader_parameter("dunkel", lo)
	tm.set_shader_parameter("hell", maxf(lo + 0.08, werte[int(werte.size() * 0.86)]))
	tm.set_shader_parameter("bild", ImageTexture.create_from_image(img))
	lage.visible = true

const STRAHL: = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 farbe : source_color = vec3(1.0, 0.76, 0.5);
uniform float staerke = 0.0;
void fragment() {
	float rand = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.5);
	float hoehe = smoothstep(1.0, 0.55, UV.y * 2.0) * smoothstep(0.0, 0.12, UV.y * 2.0);
	ALBEDO = farbe;
	ALPHA = rand * hoehe * staerke;
}
"""

static func _sturm_an(an: bool):
	var w = G.main.world
	if w == null:
		return
	if w.has_meta("auge") and is_instance_valid(w.get_meta("auge")):
		w.get_meta("auge").process_mode = Node.PROCESS_MODE_INHERIT if an else Node.PROCESS_MODE_DISABLED
	_wetter(1.0 if an else 0.0)

static func _wetter(tempo: float):
	var w = G.main.world
	if w != null and w.weather != null:
		for c in w.weather.get_children():
			if c is CPUParticles3D or c is GPUParticles3D:
				c.speed_scale = tempo

static func _setze(mat: ShaderMaterial, name: String, bis: float, t: float, host: Node):
	var tw: = host.create_tween()
	tw.tween_method(func(v): mat.set_shader_parameter(name, v), float(mat.get_shader_parameter(name)), bis, maxf(t, 0.01))

# Kamerafahrt auf einem Kreisbogen um c (Winkel, Abstand, Höhe jeweils von/bis)
static func _kreis(c: Vector3, w0: float, w1: float, r0: float, r1: float, h0: float, h1: float) -> Callable:
	return func():
		var cine = G.main.cine
		var f: float = clampf(cine.t / cine.dur, 0.0, 1.0)
		f = f * f * (3.0 - 2.0 * f)
		var w: float = lerpf(w0, w1, f)
		return c + Vector3(sin(w), 0, cos(w)) * lerpf(r0, r1, f) + Vector3(0, lerpf(h0, h1, f), 0)

# Ein Schattenbild Rens, das niederkniet und vergeht
static func _schatten(b, pos: Vector3, blick: Vector3, anim: String, tempo: float, ab: float):
	var root: = Node3D.new()
	G.main.fx_root.add_child(root)
	keys.append(root)
	root.global_position = pos
	root.rotation.y = atan2(blick.x - pos.x, blick.z - pos.z)
	var r: = Rig.new(false)
	root.add_child(r)
	r.scale = Vector3.ONE * b.scl
	r.outfit(b.d.outfit, b.d.get("override", {}), Lib.named("leather_dark"))
	var mat: = Fx.flat(Color(0.22, 0.34, 0.62, 0.0))
	var meshes: = r.find_children("*", "MeshInstance3D", true, false)
	for mi in meshes:
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.play(anim, 0.0, tempo)
	mat.albedo_color.a = 0.0
	var tw: = root.create_tween()
	tw.tween_interval(ab)
	tw.tween_property(mat, "albedo_color:a", 0.1, 0.9)
	tw.tween_interval(2.6)
	tw.tween_callback(func():
		var p: = Fx.particles(Color(0.75, 0.85, 1.0, 0.8), 50, 0.035, 2.4)
		p.one_shot = true
		p.explosiveness = 0.5
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.3, 0.8, 0.3)
		p.gravity = Vector3(0.1, 0.9, 0)
		p.initial_velocity_min = 0.05
		p.initial_velocity_max = 0.4
		p.spread = 180
		root.add_child(p)
		p.position.y = 0.9)
	tw.tween_property(mat, "albedo_color:a", 0.0, 1.6)

# Herbstblätter und Lichtstaub, die nach oben treiben
static func _blaetter(at: Vector3, dauer: float):
	for spec in [[Color(0.85, 0.2, 0.12, 0.95), 150, 0.085, false, "leaf.png"], [Color(1.0, 0.66, 0.55, 0.95), 90, 0.06, false, "leaf.png"], [Color(1.0, 0.8, 0.55, 0.7), 60, 0.018, true, "soft.png"]]:
		var p: = Fx.particles(spec[0], spec[1], spec[2], 5.0, spec[3], spec[4])
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.7
		p.direction = Vector3.UP
		p.spread = 70.0
		p.initial_velocity_min = 0.3
		p.initial_velocity_max = 1.4
		p.gravity = Vector3(0.35, 0.45, 0.15)
		p.angular_velocity_min = -120.0
		p.angular_velocity_max = 120.0
		G.main.fx_root.add_child(p)
		p.global_position = at
		keys.append(p)
		p.create_tween().tween_property(p, "emitting", false, 0.01).set_delay(dauer)

# Erstes Licht: Strahlen aus dem Riss und ein warmer Schein von oben
static func _erstes_licht(c: Vector3):
	var sh: = Shader.new()
	sh.code = STRAHL
	var mat: = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("staerke", 0.0)
	var root: = Node3D.new()
	G.main.fx_root.add_child(root)
	keys.append(root)
	root.global_position = c
	for s in [[-9.0, 6.0, 1.9, 0.0], [3.0, 13.0, 3.0, 0.2], [11.0, -4.0, 1.3, -0.15], [-3.0, -12.0, 1.0, 0.1], [-15.0, -2.0, 2.4, 0.25], [7.0, 4.0, 0.7, -0.1]]:
		var m: = CylinderMesh.new()
		m.top_radius = s[2] * 0.45
		m.bottom_radius = s[2]
		m.height = 42.0
		m.radial_segments = 20
		m.cap_top = false
		m.cap_bottom = false
		var mi: = MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		mi.position = Vector3(s[0], 19.0, s[1])
		mi.rotation = Vector3(-0.22, 0.0, s[3])
	_setze(mat, "staerke", 0.16, 4.5, root)
	var sun: = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.48)
	sun.light_energy = 0.0
	root.add_child(sun)
	sun.rotation = Vector3(-0.75, 0.5, 0.0)
	sun.create_tween().tween_property(sun, "light_energy", 0.75, 5.0)

static func _kranz_bricht(b):
	for n in b.attach_nodes:
		if not is_instance_valid(n):
			continue
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			if mi.visible and mi.material_override in [Lib.mats.get("ren_trommel"), Lib.mats.get("ren_trommel_matt")]:
				Fx.burst(G.main.fx_root, mi.global_position, Color(1.0, 0.62, 0.3), 10, 3.0, 0.03, 1.2, true, -4.0)
				mi.visible = false

# Die Glut in ihm lässt nach (eigene Kopie, das Material ist geteilt)
static func _erlischt(b, glut: float, ton: Color, t: float):
	var haut = b.rig.body.material_override
	var ziel = b.rig.body
	var als_schleier: = false
	if not haut is StandardMaterial3D and not b.rig.pieces.is_empty():
		# Vollmodell: der Geistschein liegt als Schleier auf dem Modell
		ziel = b.rig.pieces[0]
		haut = ziel.material_overlay
		als_schleier = true
	if not haut is StandardMaterial3D:
		return
	if not haut.has_meta("eigen"):
		haut = haut.duplicate()
		haut.set_meta("eigen", true)
		if als_schleier:
			ziel.material_overlay = haut
		else:
			ziel.material_override = haut
	var tw: Tween = b.create_tween().set_parallel()
	tw.tween_property(haut, "emission_energy_multiplier", glut, t)
	tw.tween_property(haut, "albedo_color", ton, t)

static func _death_geist(b) -> Array:
	var main = G.main
	var pl = main.player
	var w = main.world
	var R: = "Ren"
	var col: = Color(0.75, 0.86, 1.0)
	var C: Vector3 = w.arena_center
	# Bühne: weit genug vom Rand, die Spielfigur landet sicher auf der Scheibe
	var off: Vector3 = b.global_position - C
	off.y = 0
	var P: Vector3 = C + off.limit_length(w.arena_radius - 11.0)
	var F: Vector3 = pl.global_position - b.global_position
	F.y = 0
	F = F.normalized() if F.length() > 0.3 else Vector3(0, 0, -1)
	var Q: = F.cross(Vector3.UP)
	var up: = func(y: float) -> Vector3: return Vector3(0, y, 0)
	var auge: Vector3 = C + Vector3(0, 34.0, 8.0)
	var s0: Vector3 = P + F * 2.3 # Ansatz des letzten Hiebs
	var s1: Vector3 = P - F * 4.2 # wo er ausläuft
	var wf: float = atan2(F.x, F.z)

	var lage: = CanvasLayer.new()
	lage.layer = 19
	var rect: = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: = Shader.new()
	sh.code = TUSCHE
	var tm: = ShaderMaterial.new()
	tm.shader = sh
	for k in ["schnitt", "spalt"]:
		tm.set_shader_parameter(k, 0.0)
	tm.set_shader_parameter("da", 1.0)
	rect.material = tm
	lage.add_child(rect)
	lage.visible = false
	main.add_child(lage)
	keys.append(lage)

	var waffe_weg: = func():
		if is_instance_valid(b) and b.rig.weapon:
			b.rig.weapon.visible = false

	var stand: = func():
		b.set_physics_process(false)
		pl.set_physics_process(false)
		pl.velocity = Vector3.ZERO
		pl.set_state("idle")
		pl.rig.set_trail(false)
		pl.rig.position = Vector3.ZERO
		pl.rig.show_flask(false)
		# die Trommeln glimmen nur noch, sonst sind sie im Standbild ein weißer Fleck
		for n in b.attach_nodes:
			if is_instance_valid(n):
				for mi in n.find_children("*", "MeshInstance3D", true, false):
					if mi.material_override == Lib.mats.get("ren_trommel"):
						mi.material_override = Lib.emat("ren_trommel_matt", Color(0.5, 0.36, 0.2), 0.35)
		b.global_position = P
		b.rig.position = Vector3.ZERO
		b.rig.visible = true
		b.face_now(F)
		b.rig.restart("Sword_Regular_A", 0.0, 1.0)
		b.rig.ap.seek(b.rig.length("Sword_Regular_A") * 0.34, true)
		b.rig.ap.speed_scale = 0.0
		pl.global_position = s0
		pl.face_now(-F)
		pl.rig.restart("Sword_Dash", 0.0, 1.0)
		pl.rig.ap.seek(0.17, true)
		pl.rig.ap.speed_scale = 0.0
		# ein noch laufendes Anheben (Verwandlung) darf ihn nicht in der Luft halten
		lage.create_tween().tween_method(func(_v):
			if is_instance_valid(b):
				b.rig.position = Vector3.ZERO, 0.0, 1.0, 120.0)
		A.music("", 0.2)
		_sturm_an(false)
		A.play("impactBell_heavy_000", 4, 0.45)

	undo.append(func():
		_sturm_an(true)
		Engine.time_scale = 1.0
		if is_instance_valid(pl):
			pl.global_position = Vector3(s1.x, C.y, s1.z)
			pl.velocity = Vector3.ZERO
			pl.fall_start = C.y
			pl.rig.position = Vector3.ZERO
			pl.rig.set_trail(false)
			pl.face_now(P - s1)
			pl.set_state("idle")
			pl.rig.restart("Sword_Idle", 0.2)
			pl.set_physics_process(true)
		if G.main.cam_rig:
			G.main.cam_rig.yaw = atan2(P.x - s1.x, P.z - s1.z) + PI)

	return [
		# 1) Die Zeit steht. Tusche auf Papier, dann geht der Hieb durchs ganze Bild.
		{"a": P + F * 0.6 + Q * 5.4 + up.call(0.85), "b": P + F * 0.6 + Q * 4.6 + up.call(0.95), "la": P + F * 0.8 + up.call(1.15),
			"t": 3.0, "fov": 42, "dof": 0.0, "hand": 0.0, "call": stand,
			"cues": [
				[0.25, func(): _standbild(lage, tm)],
				[1.35, func():
					_setze(tm, "schnitt", 1.0, 0.16, lage)
					A.play("knifeSlice2", 10, 0.55)
					A.play("drawKnife1", 6, 0.5)],
				[1.75, func():
					_setze(tm, "spalt", 1.0, 0.9, lage)
					A.play("impactMetal_heavy_000", 4, 0.5)
					A.play("impactPunch_heavy_000", 6, 0.45)],
			]},
		# 2) Der Durchzug: hindurch, und dann Stille.
		{"a": P - F * 1.0 + Q * 8.2 + up.call(1.0), "b": P - F * 1.3 + Q * 7.4 + up.call(1.15), "la": P - F * 0.9 + up.call(1.05),
			"t": 4.2, "fov": 46, "dof": 0.2, "hand": 0.003,
			"call": func():
				# die Hälften gleiten weiter auseinander und geben das lebende Bild frei
				_setze(tm, "spalt", 3.0, 0.7, lage)
				_setze(tm, "da", 0.0, 0.55, lage),
			"cues": [
				[0.55, func():
					b.rig.ap.speed_scale = 1.6
					pl.rig.ap.speed_scale = 1.4
					pl.rig.set_trail(true, col)
					var tw: Tween = pl.create_tween()
					for i in 7:
						var q: Vector3 = s0.lerp(s1, (i + 1) / 7.0)
						tw.tween_property(pl, "global_position", q, 0.026)
						if i % 2 == 1:
							tw.tween_callback(func(): Fx.afterimage(main.fx_root, pl.rig, Color(0.14, 0.2, 0.36)))
					A.play("knifeSlice", 8, 0.7)
					A.play("wind-2", 2, 1.4)],
				[0.68, func():
					_slash(P + up.call(1.15), F, 9.0, col, 0.24)
					Fx.burst(main.fx_root, P + up.call(1.2), col, 70, 8.0, 0.045, 0.7)
					A.play("impactMetal_heavy_001", 6, 1.5)],
				[1.3, func():
					pl.rig.set_trail(false)
					pl.rig.restart("Fixing_Kneeling", 0.35, 0.1)
					b.rig.restart("Sword_Idle", 0.5, 0.08)],
				[2.6, func():
					_wetter(0.35)
					_slash(P + up.call(1.15), Q, 1.3, Color(1.0, 0.3, 0.3), -0.5)
					Fx.burst(main.fx_root, P + up.call(1.2), Color(0.6, 0.8, 1.0), 90, 4.0, 0.035, 1.4, true, 2.0)
					A.play("impactGlass_heavy_000", 0, 0.5)
					b.rig.restart("Hit_Chest", 0.05, 0.3)
					_kranz_bricht(b)],
			]},
		# 3) Ren. Der Sturm beginnt, ihn zu verlassen.
		{"a": P + F * 3.0 + Q * 1.3 + up.call(1.5), "b": P + F * 2.2 + Q * 0.9 + up.call(1.55), "la": P + up.call(1.4), "lb": P + up.call(1.45),
			"t": 6.0, "fov": 38, "dof": 0.7,
			"call": func():
				_sturm_an(true)
				_wetter(0.5)
				lage.visible = false
				_kranz_bricht(b)
				_erlischt(b, 0.12, Color(0.2, 0.14, 0.18), 1.6)
				for c in b.aura.get_children():
					c.queue_free()
				b.rig.restart("Sword_Idle", 0.4, 0.2)
				pl.rig.restart("Sword_Idle", 0.6, 0.25)
				A.play("wind-1", -2, 0.55),
			"cues": [[1.6, func():
				# die Geisterklingen zerspringen, in der Rechten bleibt nur sein Stahl
				for n in b.rig.hand_l.find_children("*", "MeshInstance3D", true, false):
					Fx.burst(main.fx_root, n.global_position, Color(0.6, 0.8, 1.0), 30, 2.0, 0.03, 1.2)
					n.visible = false
				if b.rig.weapon:
					Fx.burst(main.fx_root, b.rig.weapon.global_position, Color(0.6, 0.8, 1.0), 40, 2.0, 0.03, 1.2)
				BM.weapon(b.rig, "ren_katana", 1.05)
				A.play("impactGlass_heavy_000", -2, 0.8)
				A.play("magic-1", -4, 0.6)]],
			"say": [[R, "Ah. Da ist sie wieder. Die Stille."], [R, "Du hast nicht einmal gezögert. Gut."]]},
		# 4) Alles, was der Sturm behalten hat, fährt zurück in den Himmel.
		{"a": P + F * 5.4 + Q * 2.6 + up.call(0.4), "b": P + F * 7.6 + Q * 3.6 + up.call(0.3), "la": P + up.call(1.5), "lb": P.lerp(auge, 0.22),
			"t": 5.2, "fov": 66, "dof": 0.0,
			"call": func():
				b.rig.restart("Hit_Knockback", 0.2, 0.12)
				_wetter(1.0),
			"cues": [
				[0.5, func():
					Fx.bolt(main.fx_root, auge, P + up.call(1.2), col)
					A.play("thunder-1", 2, 1.1)
					_shake(0.03).call()],
				[1.4, func():
					Fx.bolt(main.fx_root, auge + Vector3(6, 0, -4), P + up.call(1.4), col)
					Fx.bolt(main.fx_root, auge + Vector3(-7, 0, 3), P + up.call(1.0), col)
					A.play("thunder-1", 4, 0.85)],
				[2.1, func():
					Fx.bolt(main.fx_root, auge, P + up.call(1.3), col)
					A.play("thunder-1", 2, 1.3)],
				[2.7, func():
					for i in 5:
						var a: = i * TAU / 5.0
						Fx.bolt(main.fx_root, auge + Vector3(cos(a), 0, sin(a)) * 9.0, P + Vector3(cos(a) * 0.4, 1.2, sin(a) * 0.4), col)
					Fx.burst(main.fx_root, P + up.call(1.3), col, 140, 9.0, 0.05, 1.6, true, 6.0)
					main.cine.flash(Color(0.7, 0.8, 1.0), 0.06, 0.05, 0.6, 0.35)
					A.play("thunder-1", 8, 0.55)
					_shake(0.08).call()],
				[3.6, _shake(0.012)],
			]},
		# 5) Der Sturm reißt auf. Erstes Licht.
		{"a": C + Vector3(-F.x * 4.0, 0.7, -16.0), "b": C + Vector3(-F.x * 3.0, 1.1, -20.0), "la": C + Vector3(0, 22.0, 6.0), "lb": C + Vector3(0, 11.0, 4.0),
			"t": 6.5, "fov": 66, "dof": 0.0, "hand": 0.004,
			"call": func():
				AreasAuge.sturm(w, 0)
				_erstes_licht(C)
				_wetter(0.45)
				A.play("bell-2", 2, 0.45)
				A.play("wind-2", 0, 0.6),
			"cues": [[1.6, func(): A.music("cs_trauer", 3.0)], [2.2, _snd("magic-5", -6, 0.5)]]},
		# 6) Er pflanzt die Klinge und kniet. Die tausend Schatten legen sich zur Ruhe.
		{"a": _kreis(P, wf - 1.15, wf + 0.35, 5.2, 3.6, 2.0, 1.15), "la": P + F * 0.35 + up.call(0.95), "lb": P + F * 0.3 + up.call(0.85),
			"t": 8.5, "fov": 44, "dof": 0.5,
			"call": func():
				_wetter(0.3)
				waffe_weg.call()
				var klinge = BM.mesh("ren_katana")
				var lang: float = klinge.get_aabb().end.y * 1.2
				klinge.scale = Vector3.ONE * 1.2
				klinge.rotation = Vector3(PI + 0.06, wf + PI / 2.0, 0.03)
				main.fx_root.add_child(klinge)
				klinge.global_position = P + F * 0.75 + up.call(lang + 0.35)
				keys.append(klinge)
				var tw: Tween = klinge.create_tween()
				tw.tween_property(klinge, "global_position:y", P.y + lang - 0.16, 0.22).set_ease(Tween.EASE_IN)
				tw.tween_callback(func():
					A.play("impactMining_000", -2, 0.8)
					A.play("impactMetal_light_001", 2, 0.7)
					Fx.burst(main.fx_root, P + F * 0.75 + up.call(0.1), Color(1.0, 0.8, 0.55), 24, 2.5, 0.03, 0.7))
				b.face_now(F)
				b.rig.restart("Fixing_Kneeling", 0.9, 0.12)
				# die Glut in ihm erlischt: er ist wieder er selbst
				_erlischt(b, 0.04, Color(0.17, 0.17, 0.21), 3.0)
				for i in 7:
					var a: float = wf + 0.55 + i * (TAU - 1.1) / 6.0
					var q: Vector3 = P + Vector3(sin(a), 0, cos(a)) * (6.0 + (i % 2) * 1.6)
					_schatten(b, q, P, "Fixing_Kneeling", 0.1, 0.5 + i * 0.3),
			"say": [[R, "Der Himmel ... hält jetzt auch ohne mich."], [R, "Sag Sayo, ich habe die Lampe gesehen."]]},
		# 7) Er verweht in Blättern und Licht.
		{"a": P - F * 6.6 + Q * 1.5 + up.call(1.9), "b": P - F * 5.8 + Q * 1.2 + up.call(1.75), "la": P + up.call(1.1), "lb": P + up.call(2.6),
			"focus": P, "t": 6.0, "fov": 46, "dof": 0.45,
			"call": func():
				pl.global_position = s1
				pl.face_now(F)
				pl.rig.restart("Sword_Idle", 0.0, 0.3),
			"cues": [[0.9, func():
				_dissolve(b, b.global_position, false)
				_blaetter(P + up.call(0.8), 3.8)]]},
		# 8) Stille. Nur die Klinge bleibt.
		{"a": P + F * 3.6 - Q * 1.6 + up.call(0.8), "b": P + F * 8.5 - Q * 3.0 + up.call(4.6), "la": P + F * 0.7 + up.call(0.9), "lb": P - F * 1.0 + up.call(2.2),
			"t": 7.0, "fov": 48, "dof": 0.3, "out": 1.8, "hand": 0.004,
			"call": func():
				b.rig.visible = false
				_wetter(0.25),
			"cues": [[0.6, _snd("bell-2", -6, 0.4)]],
			"say": [["Elsbeth", "Zum ersten Mal seit dem Tag ohne Sonne hört der Regen nicht auf zu fallen. Aber er ist nur noch Regen."]]},
	]

# ---------------------------------------------------------------- Todesstoss

# Feste Bezugsgrössen: P = Boss, F = Richtung zur Spielfigur, R = seitlich.
static func _duel(b) -> Dictionary:
	var p = G.main.player
	var P: Vector3 = b.global_position
	var F: Vector3 = p.global_position - P
	F.y = 0
	F = F.normalized() if F.length() > 0.2 else Vector3(sin(b.yaw), 0, cos(b.yaw))
	return {"P": P, "F": F, "R": F.cross(Vector3.UP), "p": p, "h": b.height, "r": b.radius}

# Punkt relativ zum Duell, innerhalb der Arena.
static func _at(d: Dictionary, f: float, r: float, y: float) -> Vector3:
	var q: Vector3 = d.P + d.F * f + d.R * r
	var w = G.main.world
	if w.arena_radius > 0.0:
		var o: Vector3 = q - w.arena_center
		o.y = 0
		q = w.arena_center + o.limit_length(w.arena_radius - 0.7) + Vector3(0, q.y - w.arena_center.y, 0)
	q.y = d.P.y + y
	return q

static func _ds(d: Dictionary, a: Array, b2: Array, la: Array, lb: Array, t: float, o: = {}) -> Dictionary:
	var s = {"a": _at(d, a[0], a[1], a[2]), "b": _at(d, b2[0], b2[1], b2[2]), "la": d.P + d.F * la[0] + Vector3(0, la[1], 0),
		"lb": d.P + d.F * lb[0] + Vector3(0, lb[1], 0), "t": t, "dof": 0.4}
	s.merge(o, true)
	return s

# Spielfigur gleitet an eine Stelle (Entfernung vor/hinter dem Boss).
static func _dash(d: Dictionary, f: float, time: float, anim: String, speed: float) -> void:
	var p = d.p
	if not is_instance_valid(p):
		return
	p.rig.restart(anim, 0.04, speed)
	var to = _at(d, f, 0.0, 0.0)
	to.y = p.global_position.y
	G.main.create_tween().tween_property(p, "global_position", to, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func _face(d: Dictionary, f: float):
	var p = d.p
	p.global_position = _at(d, f, 0.0, 0.0)
	p.face_now(d.P - p.global_position)

# Heller Schnittstrich quer durch das Bild.
static func _slash(at: Vector3, dir: Vector3, length: float, col: Color, tilt: float):
	var mi = MeshInstance3D.new()
	var m = BoxMesh.new()
	m.size = Vector3(length, 0.035, 0.035)
	mi.mesh = m
	mi.material_override = Lib.emat("slash_" + col.to_html(false), col, 6.0)
	G.main.fx_root.add_child(mi)
	mi.global_position = at
	mi.look_at(at + dir.cross(Vector3.UP), Vector3.UP)
	mi.rotate_object_local(Vector3.FORWARD, tilt)
	mi.scale.x = 0.05
	keys.append(mi)
	var tw = mi.create_tween()
	tw.tween_property(mi, "scale:x", 1.0, 0.07)
	tw.tween_interval(0.35)
	tw.tween_property(mi, "scale", Vector3(1.3, 0.02, 0.02), 0.5)
	tw.tween_callback(mi.hide)

static func boss_finisher(b) -> Array:
	clear()
	_key(b, 1.2)
	var d = _duel(b)
	match b.id:
		"klinge": return _finish_klinge(b, d)
		"frost": return _finish_frost(b, d)
		"koenig": return _finish_koenig(b, d)
	return [_hit(b, "impactPunch_heavy_000", 0.6, [])]

static func _finish_koenig(b, d: Dictionary) -> Array:
	var h: float = d.h
	var stand: float = d.r + 1.3
	var chest: Vector3 = d.P + Vector3(0, h * 0.5, 0)
	var gold = Color(1.0, 0.8, 0.35)
	return [
		_ds(d, [stand + 2.5, h * 1.35 + 1.0, 1.6], [stand + 1.5, h * 1.2 + 0.8, 1.9], [stand * 0.5, h * 0.45], [stand * 0.4, h * 0.48], 4.0, {"fov": 52, "in": 0.4,
			"call": func():
				A.music("", 0.6)
				_face(d, stand + 1.2)
				d.p.rig.restart("Sword_Idle", 0.2)
				b.rig.restart("Fixing_Kneeling", 0.3, 0.2)
				# auch der schwebende Koloss sinkt zu Boden
				b.rig.create_tween().tween_property(b.rig, "position:y", -float(b.d.get("float", 0.0)), 1.4)
				A.play("wind-2", -2, 0.5),
			"say": [["Aldric", "Tu es. Bevor sie wieder aufsteht."]]}),
		_ds(d, [stand + h * 1.2, -h * 0.75, h * 0.2 + 0.4], [stand + h * 0.95, -h * 0.6, h * 0.25 + 0.4], [0.4, h * 0.5], [0.3, h * 0.52], 2.6, {"fov": 46,
			"call": func():
				d.p.rig.restart("Sword_Heavy_D", 0.3, 0.14)
				A.play("magic-4", 0, 0.35),
			"cues": [[0.4, _snd("impactMetal_heavy_002", 0, 0.4)], [1.6, _snd("impactMetal_heavy_002", 3, 0.55)]]}),
		_ds(d, [1.2, h * 1.5 + 2.0, h * 0.5], [1.0, h * 1.35 + 1.6, h * 0.45], [0.8, h * 0.48], [0.4, h * 0.48], 2.6, {"fov": 50, "hand": 0.02,
			"cues": [
				[0.25, func():
					_dash(d, d.r + 0.35, 0.14, "Sword_Dash", 1.6)
					if h > 5.0:
						# Sprung an die Brust des Kolosses
						var up = d.p.create_tween()
						up.tween_property(d.p.rig, "position:y", h * 0.36, 0.16)
						up.tween_interval(0.9)
						up.tween_property(d.p.rig, "position:y", 0.0, 0.35)
					A.play("knifeSlice", 6, 0.6)],
				[0.42, func():
					G.main.cine.flash(Color.WHITE, 0.03, 0.08, 0.5)
					A.play("impactPunch_heavy_000", 8, 0.55)
					A.play("impactMetal_heavy_001", 6, 0.5)
					_slash(chest + d.F * d.r, d.F, h * 2.2, gold, 0.6)
					Fx.blood(G.main.fx_root, chest, d.F)
					Fx.burst(G.main.fx_root, chest, gold, 140, 11.0, 0.09, 1.4)
					b.rig.restart("Hit_Chest", 0.02, 0.2)
					G.main.cine.shots[G.main.cine.i]["hand"] = 0.11],
				[1.1, func(): G.main.cine.shots[G.main.cine.i]["hand"] = 0.012],
			]}),
		# Die verschluckte Sonne bricht aus ihm heraus
		_ds(d, [h * 1.6 + 2.0, 2.0, 0.6], [h * 1.9 + 3.0, 3.0, 1.0], [0.0, h * 0.65], [0.0, h + 4.0], 7.0, {"fov": 60, "dof": 0.1, "out": 1.4,
			"call": func():
				b.rig.restart("Idle_Shield_Break", 0.2, 0.3)
				A.play("thunder-1", 6, 0.45)
				var sun = MeshInstance3D.new()
				var sm = SphereMesh.new()
				sm.radius = 0.5
				sm.height = 1.0
				sun.mesh = sm
				sun.material_override = Lib.emat("finisher_sun", Color(1.0, 0.68, 0.22), 3.0)
				G.main.fx_root.add_child(sun)
				sun.global_position = chest
				keys.append(sun)
				var tw = sun.create_tween().set_parallel()
				tw.tween_property(sun, "global_position", chest + Vector3(0, h + 9.0, 0) - d.F * 4.0, 5.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
				tw.tween_property(sun, "scale", Vector3.ONE * 5.0, 5.5)
				for i in 9:
					var a = i * TAU / 9.0
					var out = d.P + Vector3(cos(a), 0, sin(a)) * (5.0 + i % 3 * 2.0) + Vector3(0, 14.0, 0)
					tw.tween_callback( func():
						Fx.bolt(G.main.fx_root, out, chest, gold)
						Fx.burst(G.main.fx_root, chest, gold, 60, 8.0, 0.08, 1.6, true, 4.0)
						A.play("magic-1", -4, 0.5 + i * 0.07)).set_delay(0.3 + i * 0.35),
			"cues": [[0.2, _shake(0.07)], [3.6, func():
				b.rig.restart("Death01", 0.4, 0.3)
				G.main.cine.flash(Color(1.0, 0.92, 0.7), 1.2, 0.4, 1.6, 0.85)], [4.5, _shake(0.012)]],
			"say": [["Aldric", "Da ... geht sie."], ["Elsbeth", "Zum ersten Mal seit hundert Jahren wird ein Schatten länger."]]}),
	]

static func _finish_klinge(b, d: Dictionary) -> Array:
	var h: float = d.h
	var red = Color(1.0, 0.25, 0.18)
	return [
		# Zwei stehen sich gegenüber
		_ds(d, [1.6, 5.2, 1.2], [1.6, 4.4, 1.25], [1.6, 0.95], [1.6, 1.0], 4.2, {"fov": 44, "in": 0.5,
			"call": func():
				A.music("", 0.5)
				_face(d, 3.4)
				d.p.rig.restart("Sword_Idle", 0.2, 0.3)
				b.face_now(d.F)
				b.rig.restart("Sword_Idle", 0.4, 0.3)
				A.play("wind-1", -4, 0.7),
			"say": [["Ren", "Einmal noch. Diesmal richtig."]]}),
		_ds(d, [0.9, -0.9, h * 0.75], [0.8, -0.8, h * 0.77], [0.0, h * 0.8], [0.0, h * 0.8], 1.6, {"fov": 34, "call": _snd("drawKnife1", -2, 0.6)}),
		# Iaido: ein Schritt, ein Schnitt, Stille
		_ds(d, [0.4, 5.6, 0.9], [0.0, 5.2, 1.0], [0.3, 0.95], [-0.6, 0.9], 4.4, {"fov": 48, "hand": 0.004,
			"cues": [
				[0.7, func():
					_dash(d, -3.0, 0.13, "Sword_Dash", 1.5)
					b.rig.restart("Sword_Regular_A", 0.02, 1.8)
					A.play("knifeSlice2", 8, 1.3)],
				[0.78, func():
					G.main.cine.flash(Color.WHITE, 0.02, 0.06, 0.35)
					A.play("impactMetal_heavy_000", 8, 1.7)
					_slash(d.P + Vector3(0, h * 0.6, 0), d.F, 7.0, Color(0.85, 0.92, 1.0), 0.18)
					Fx.burst(G.main.fx_root, d.P + Vector3(0, h * 0.65, 0), Color(1.0, 0.8, 0.45), 70, 9.0, 0.05, 0.5)],
				[1.2, func():
					d.p.rig.restart("Fixing_Kneeling", 0.25, 0.15)
					b.rig.restart("Sword_Idle", 0.2, 0.05)],
				[3.2, func():
					A.play("cloth1", 2, 0.6)
					A.play("impactMetal_light_001", 2, 1.4)],
				[3.6, func():
					_slash(d.P + Vector3(0, h * 0.6, 0), d.F, 1.6, red, -0.7)
					Fx.blood(G.main.fx_root, d.P + Vector3(0, h * 0.65, 0), d.R)
					Fx.blood(G.main.fx_root, d.P + Vector3(0, h * 0.65, 0), - d.R)
					A.play("impactPunch_heavy_000", 5, 0.7)
					b.rig.restart("Hit_Chest", 0.05, 0.5)],
			]}),
		_ds(d, [1.6, 2.2, 0.9], [1.3, 1.8, 0.7], [0.0, 0.8], [0.0, 0.4], 5.5, {"fov": 40, "out": 0.8,
			"call": func():
				b.rig.restart("Death01", 0.3, 0.3)
				d.p.rig.restart("Sword_Idle", 0.6, 0.3)
				var leaves = Fx.particles(Color(0.9, 0.3, 0.1, 0.95), 90, 0.1, 4.0, false, "leaf.png")
				leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
				leaves.emission_box_extents = Vector3(3, 0.3, 3)
				leaves.gravity = Vector3(0.3, -0.7, 0)
				G.main.fx_root.add_child(leaves)
				leaves.global_position = d.P + Vector3(0, 3.0, 0)
				keys.append(leaves),
			"say": [["Ren", "... Jetzt hast du gesehen, wann man zieht."]]}),
	]

static func _finish_frost(b, d: Dictionary) -> Array:
	var h: float = d.h
	var ice = Color(0.6, 0.86, 1.0)
	var stand: float = d.r + 1.2
	return [
		_ds(d, [stand + 1.0, 4.0, 1.3], [stand + 0.6, 3.4, 1.2], [stand * 0.5, h * 0.45], [stand * 0.4, h * 0.45], 4.0, {"fov": 44, "in": 0.4,
			"call": func():
				A.music("", 0.5)
				_face(d, stand + 0.8)
				d.p.rig.restart("Sword_Idle", 0.2, 0.4)
				b.rig.restart("Fixing_Kneeling", 0.3, 0.2)
				A.play("wind-1", -4, 0.6),
			"say": [["Isolde", "Komm näher. Ich kann nicht mehr beiseitetreten."]]}),
		_ds(d, [0.9, -3.0, 1.1], [0.8, -2.5, 1.2], [0.5, h * 0.45], [0.3, h * 0.45], 3.2, {"fov": 40,
			"cues": [
				[0.9, func(): _dash(d, d.r + 0.3, 0.16, "Sword_Dash", 1.2)],
				[1.1, func():
					G.main.cine.flash(ice, 0.03, 0.08, 0.6)
					A.play("impactGlass_heavy_000", 6, 0.6)
					A.play("impactPunch_heavy_000", 4, 0.7)
					b.rig.restart("Hit_Chest", 0.03, 0.25)
					_slash(d.P + Vector3(0, h * 0.55, 0), d.F, 4.0, ice, -0.5)
					Fx.burst(G.main.fx_root, d.P + Vector3(0, h * 0.55, 0), ice, 120, 7.0, 0.09, 1.4)
					G.main.cine.shots[G.main.cine.i]["hand"] = 0.07],
				[1.8, func(): G.main.cine.shots[G.main.cine.i]["hand"] = 0.008],
			]}),
		_ds(d, [0.2, 3.6, 1.0], [-0.3, 2.8, 1.4], [0.0, h * 0.55], [0.0, h * 0.6], 6.0, {"fov": 38,
			"call": func():
				b.rig.restart("Fixing_Kneeling", 0.5, 0.15)
				d.p.rig.restart("Sword_Idle", 0.5, 0.3)
				var m = Morph.new("ice", d.r + 0.8, h * 0.5)
				G.main.fx_root.add_child(m)
				m.global_position = d.P
				keys.append(m)
				m.grow(4.5)
				A.play("ice-3", 4, 0.45),
			"say": [["Isolde", "Diesmal ... bin ich nicht beiseitegetreten, Majestät."]]}),
		_ds(d, [1.0, 4.6, 1.5], [1.4, 6.0, 2.4], [0.0, h * 0.5], [0.0, h * 0.7], 3.6, {"fov": 46, "out": 0.9,
			"call": func():
				G.main.cine.flash(Color.WHITE, 0.05, 0.15, 1.0)
				for n in keys:
					if is_instance_valid(n) and n is Morph:
						n.burst()
				b.rig.restart("Death01", 0.1, 0.35)
				A.play("impactGlass_heavy_000", 8, 0.45)
				A.play("ice-1", 4, 0.7)}),
	]

# ---------------------------------------------------------------- Ankunft am Aschenhort

# Nach Wendel: das Tor öffnet sich, die Abendsonne verbrennt die Spielfigur,
# Lioras Atem setzt sie am grossen Glutmal wieder zusammen.
static func arrival() -> Array:
	clear()
	var g = _st("fire")
	g.ground("cobble", 40, 50)
	g.prop("city_gate", Vector3.ZERO)
	for x in [-1.0, 1.0]:
		g.block(Vector3(x * 9.5, 4.5, 0), Vector3(12, 9, 2.0), "brick_dark")
		g.prop("lantern", Vector3(x * 4.3, 0, -2.6))
		g.prop("buttress", Vector3(x * 4.6, 0, -1.3), PI, 0.85)
		g.banner(Vector3(x * 6.7, 3.4, -1.15), PI, 1.3)
	g.scatter(["grave0", "grave1", "grave2", "rubble_pile"], 18, 6.0, 11.0, 91.0)
	g.scatter(["DeadTree_1", "DeadTree_3"], 8, 14.0, 22.0, 92.0)
	var bar = g.block(Vector3(0, 1.35, -1.15), Vector3(4.4, 0.24, 0.24), "wood")
	Lib.follow(bar)
	g.sun_disc(Vector3(0, 12, 70), 9.0, Color(1.0, 0.55, 0.2), 4.0)
	g.spot(Vector3(-3, 7, -8), Vector3(0, 1, -1), Color(1.0, 0.72, 0.5), 9.0, 34, 24)
	g.lamp(Vector3(2.5, 2.6, -3.5), Color(1.0, 0.6, 0.3), 2.0, 8.0, true)
	g.motes(Color(1.0, 0.5, 0.15, 0.8), 80, Vector3(0.2, 0.3, -0.4), 0.018, Vector3(6, 3, 6))
	var me = g.warden(Vector3(0, 0, -3.4), 0.0, "Idle", {"speed": 0.5})

	var m = _st("fire")
	m.ground("cobble", 50, 50)
	m.sun_disc(Vector3(0, 9, 90), 13.0, Color(1.0, 0.5, 0.18), 5.0)
	m.spot(Vector3(0, 6, 14), Vector3(0, 1, 0), Color(1.0, 0.55, 0.2), 16.0, 30, 30)
	m.scatter(["DeadTree_2", "DeadTree_4"], 10, 9.0, 24.0, 93.0)
	m.skyline(["spire_small", "spire_big", "cathedral"], 9, 60.0, -4.0, 94.0)
	var walker = m.warden(Vector3(0, 0, -2.0), 0.0, "Walk_Fwd", {"speed": 0.6})

	var h = _st("night")
	h.ground("cobble_wet", 40, 40)
	h.prop("bonfire", Vector3(0, 0, 0))
	var flame = h.fire(Vector3(0, 0.25, 0), 0.9)
	_hort(h)
	h.spot(Vector3(2, 9, 4), Vector3(0, 0, -1), Color(0.8, 0.82, 1.0), 7.0, 26, 18)
	var back = h.warden(Vector3(0, 0, -1.5), 0.0, "Death01", {"speed": 0.0, "from": 2.3})
	back.visible = false
	var els = h.nurse(Vector3(1.3, 0, -1.3), -PI / 2.0, "Fixing_Kneeling", {"speed": 0.2})
	var breath = h.breath(Vector3(0, 1.0, 0))
	h.lamp(Vector3(-1.6, 2.4, 0.6), Color(1.0, 0.72, 0.45), 2.6, 8.0, true)
	var E = "Elsbeth"
	return [
		g.sh(Vector3(2.8, 1.8, -6.5), Vector3(1.9, 1.6, -5.2), Vector3(0, 1.4, -1.0), Vector3(0, 1.3, -1.2), 6.5, {"in": 1.0, "fov": 46,
			"call": func():
				A.music("cs_trauer", 1.0)
				g.walk(me, Vector3(0, 0, -1.9), 1.8)
				me.play("Walk_Fwd", 0.3, 0.7),
			"cues": [[1.9, func(): me.play("Spell_Simple_Enter", 0.4, 0.4)],
				[2.8, func():
					A.play("impactWood_medium_000", 4, 0.45)
					var tw = g.create_tween()
					tw.tween_property(bar, "position:y", 2.6, 1.0)
					tw.tween_property(bar, "position", Vector3(2.6, 0.15, -2.2), 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)],
				[4.4, _snd("impactWood_medium_000", 6, 0.35)]],
			"say": [[E, "Du hast den Riegel einmal vorgelegt."], [E, "Heb ihn auf."]]}),
		m.sh(Vector3(1.6, 1.3, -5.6), Vector3(1.2, 1.4, -3.0), Vector3(0, 1.2, 0), Vector3(0, 1.2, 1.5), 7.0, {"fov": 48, "out": 0.3,
			"call": func():
				m.walk(walker, Vector3(0, 0, 0.8), 4.0)
				A.play("campfire-1", 4, 0.6),
			"cues": [
				[1.5, func():
					Fx.fire(m, Vector3(0, 0.3, 0.0), 0.8)
					A.play("hurt-2", 0, 0.7)],
				[3.6, func():
					walker.visible = false
					G.main.cine.flash(Color(1.0, 0.7, 0.35), 0.1, 0.1, 1.0)
					A.play("thunder-1", 2, 0.6)
					for i in 5:
						Fx.burst(m, m.p(0, 0.2 + i * 0.36, 0.8), Color(0.35, 0.3, 0.27), 90, 1.8, 0.07, 3.5, false, 0.8)
						Fx.burst(m, m.p(0, 0.2 + i * 0.36, 0.8), Color(1.0, 0.5, 0.15), 30, 2.4, 0.05, 2.5, true, 1.0)],
			],
			"say": [[E, "Die Sonne, die nie sinkt, verzeiht niemandem, der so lange unter der Erde lag."]]}),
		h.sh(Vector3(-2.4, 1.6, 2.8), Vector3(-1.6, 1.3, 1.9), Vector3(0, 0.8, -0.3), Vector3(0, 0.6, -0.9), 8.0, {"in": 1.4, "fov": 44,
			"call": func(): A.play("campfire-1", 0),
			"cues": [
				[1.0, func():
					A.play("magic-3", 0, 0.5)
					for i in 6:
						var ash = Fx.particles(Color(0.55, 0.45, 0.36, 0.8), 24, 0.025, 1.4, false)
						ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
						ash.emission_sphere_radius = 0.5
						ash.gravity = Vector3(0, -0.9, 0)
						ash.position = Vector3(0, 1.5, -1.5 + i * 0.12)
						h.add_child(ash)
						ash.create_tween().tween_callback( func(): ash.emitting = false).set_delay(3.2)
					breath.create_tween().tween_property(breath, "position", Vector3(0, 0.5, -1.5), 2.6)],
				[3.8, func():
					G.main.cine.flash(Color(1.0, 0.75, 0.45), 0.25, 0.15, 1.2, 0.9)
					A.play("bell-3", -2, 0.7)],
				[4.1, func():
					back.visible = true
					breath.visible = false],
				[5.6, func(): back.ap.play("Death01", 0.0, -0.7, true)],
			],
			"say": [[E, "Aber Lioras Atem lässt niemanden gehen. Auch dich nicht."]]}),
		h.sh(Vector3(-1.2, 1.5, 2.2), Vector3(-0.8, 1.6, 1.7), Vector3(0.6, 1.1, -1.3), Vector3(0.6, 1.2, -1.3), 7.0, {"fov": 42, "out": 1.2,
			"call": func():
				back.play("Idle", 0.6, 0.5)
				els.play("Idle", 0.8, 0.5),
			"say": [[E, "Da bist du ja. Am Feuer setzt sich alles wieder zusammen."], [E, "Ich bin Elsbeth. Wärm dich. Dann reden wir über die Krone."]]}),
	]

# ---------------------------------------------------------------- Enden

static func _throne_stage(look: String) -> Stage:
	var s = _st(look)
	s.ground("cobble_wet", 40, 40)
	s.prop("throne", Vector3(0, 0, 4.2), PI, 1.5)
	for x in [-1.0, 1.0]:
		s.prop("pillar_tall", Vector3(x * 6.0, 0, 5.5))
		s.prop("pillar_broken", Vector3(x * 6.5, 0, -1.5), x, 1.1)
	_hall(s, 8.6, 8.0)
	return s

static func ending_evening() -> Array:
	clear()
	var E = "Elsbeth"
	var L = "Liora"
	var a = _throne_stage("ash")
	a.sleeper(Vector3.ZERO)
	a.spot(Vector3(2, 11, -4), Vector3(0, 0.4, 0), Color(0.8, 0.82, 0.95), 7.0, 20, 18)
	a.warden(Vector3(-1.2, 0, 0.2), PI / 2.0, "Fixing_Kneeling", {"speed": 0.25})
	var crown = a.prop("sun_crown", Vector3(-0.45, 1.05, 0.1))
	a.motes(Color(0.75, 0.73, 0.7, 0.8), 120, Vector3(0.05, -0.3, 0.03), 0.016, Vector3(6, 4, 6), false)

	var d = _throne_stage("dawn")
	d.rooftops(-30.0, 60, 31.0)
	var dsun = d.sun_disc(Vector3(0, 4, -130), 13.0, Color(1.0, 0.68, 0.36), 4.0)
	var dl = d.spot(Vector3(0, 7, -24), Vector3(0, 0.5, 0), Color(1.0, 0.7, 0.42), 15.0, 26, 50)
	d.prop("child_bed", Vector3.ZERO)
	d.child(Vector3(0, 0.12, -0.95), PI, "Sitting_Idle", {"speed": 0.6})
	d.nurse(Vector3(0.62, 0, -0.75), PI, "Sitting_Idle", {"speed": 0.5})
	d.prop("toy_horse", Vector3(-0.02, 0.62, -1.28), PI, 0.9)
	d.warden(Vector3(-2.2, 0, 0.6), PI - 0.2, "Idle", {"speed": 0.5})
	d.motes(Color(1.0, 0.8, 0.5, 0.6), 70, Vector3(0, -0.04, 0), 0.012, Vector3(6, 3, 6))

	var h = _st("night")
	h.ground("cobble", 40, 40)
	h.prop("bonfire", Vector3.ZERO)
	var hf = h.fire(Vector3(0, 0.25, 0), 0.8)
	h.prop("statue_angel", Vector3(0, 0, 8), PI, 1.1)
	_hort(h)
	h.fig(Vector3(-2.0, 0, 1.2), 2.0, ["helm_hollow", "chest_leather", "belt_leather", "boot_leather", "glove_leather"], "Sitting_Idle", {"body": "skin", "speed": 0.5})
	h.fig(Vector3(2.0, 0, 1.0), -2.0, ["helm_hood", "chest_leather", "belt_leather", "skirt_blue", "boot_leather", "cape_short"], "Sitting_Idle", {"female": true, "speed": 0.5})
	h.fig(Vector3(1.1, 0, 2.2), -2.6, Rig.ARMOR_SETS.gawen, "Idle", {"body": "chain", "speed": 0.5})
	h.warden(Vector3(0, 0, -1.9), 0.0, "Sitting_Idle", {"speed": 0.5})
	var stars = h.motes(Color(0.9, 0.93, 1.0), 220, Vector3.ZERO, 0.09, Vector3(45, 14, 10))
	stars.position = Vector3(0, 30, 48)
	stars.initial_velocity_max = 0.0
	h.spot(Vector3(6, 14, -8), Vector3(0, 0, 0), Color(0.55, 0.65, 0.95), 7.0, 30, 30)
	h.sun_disc(Vector3(-16, 24, 60), 2.6, Color(0.75, 0.82, 1.0), 2.0)

	return [
		a.sh(Vector3(-3.4, 1.7, -2.4), Vector3(-2.4, 1.5, -1.8), Vector3(-0.6, 1.0, 0), Vector3(-0.3, 0.95, 0), 7.0, {"in": 1.6, "fov": 44,
			"call": func(): A.music("ending", 2.0),
			"say": [[E, "Du setzt die fünf Zacken wieder zusammen. Sie passen. Sie haben immer gepasst."]]}),
		a.sh(Vector3(1.3, 1.7, 1.7), Vector3(1.0, 1.5, 1.35), Vector3(-0.1, 0.9, 0), Vector3(-0.1, 0.95, 0), 6.5, {"out": 1.2, "fov": 38,
			"cues": [[1.4, func():
				a.create_tween().tween_property(crown, "position", Vector3(0, 0.95, 0), 2.0)
				A.play("magic-4", 0, 0.5)], [3.6, func():
				Fx.burst(a, a.p(0, 1.1, 0), Color(1.0, 0.8, 0.45), 160, 3.0, 0.06, 2.6, true, 0.8)
				A.play("bell-1", 0, 0.6)]],
			"say": [[E, "Und dann lässt du los."]]}),
		d.sh(Vector3(0.4, 1.0, -5.6), Vector3(0.1, 1.2, -4.4), Vector3(0.2, 0.9, 0), Vector3(0.2, 0.85, 0), 9.0, {"in": 1.8, "fov": 42,
			"say": [[L, "Ist schon Abend?"], [E, "Bald, mein Herz. Schau. Die Sonne geht gerade unter."]]}),
		d.sh(Vector3(-0.75, 0.95, -2.3), Vector3(-0.6, 0.9, -2.1), Vector3(0, 0.75, -1.1), Vector3(0, 0.75, -1.1), 8.0, {"fov": 38,
			"say": [[L, "Mond hat ein bisschen gebrannt."], [E, "Corvin hat gut auf ihn aufgepasst."], [L, "Ich bin gar nicht müde."]]}),
		d.sh(Vector3(0.3, 1.5, 2.8), Vector3(0.2, 1.7, 3.6), Vector3(0.2, 1.2, -4), Vector3(0.2, 1.8, -20), 11.0, {"out": 1.8, "fov": 46, "dof": 0.4,
			"call": func():
				d.create_tween().tween_property(dsun, "position:y", -13.0, 11.0)
				d.create_tween().tween_property(dl, "light_energy", 2.0, 11.0)
				d.create_tween().tween_property(d.env, "background_color", Color(0.16, 0.12, 0.17), 11.0)
				d.create_tween().tween_property(d.env, "fog_light_color", Color(0.16, 0.12, 0.17), 11.0),
			"say": [[E, "Das macht nichts. Ich singe, bis du es bist."], [L, "Elsbeth? Da sind ja wirklich Sterne."]]}),
		h.sh(Vector3(-3.6, 1.6, -5.2), Vector3(-2.6, 1.5, -4.2), Vector3(0, 0.9, 0.4), Vector3(0, 1.0, 0.6), 9.0, {"in": 1.8, "fov": 46,
			"say": [[E, "In dieser Nacht legten sich in Valdmar die Toten hin."], [E, "Mira hörte auf zu zählen. Gawen ging in den Garten und blieb nicht sitzen."]]}),
		h.sh(Vector3(1.0, 1.0, -3.6), Vector3(0.6, 1.1, -3.9), Vector3(0, 0.8, -1.0), Vector3(0, 0.7, 0), 8.5, {"fov": 42,
			"cues": [[4.2, func():
				hf.queue_free()
				A.play("wind-2", -6, 0.6)
				Fx.burst(h, h.p(0, 0.4, 0), Color(0.5, 0.5, 0.52, 0.6), 30, 0.8, 0.12, 2.5, false, 0.3)]],
			"say": [[E, "Und die Glut ging aus, als hätte jemand nach einem langen Tag endlich ausgeatmet."]]}),
		h.sh(Vector3(0, 1.6, -5.0), Vector3(0, 3.0, -7.0), Vector3(0, 1.2, 0), Vector3(0, 14, 30), 9.0, {"out": 2.4, "fov": 52, "dof": 0.3,
			"text": "DER ERSTE ABEND", "sub": "Am nächsten Morgen wurde es wieder hell.", "call": _snd("bell-1", -4, 0.55)}),
	]

static func ending_breath() -> Array:
	clear()
	var E = "Elsbeth"
	var a = _throne_stage("ash")
	a.sleeper(Vector3(0, 0, -0.6))
	a.spot(Vector3(2, 11, -4), Vector3(0, 0.4, 0), Color(0.8, 0.82, 0.95), 7.0, 22, 18)
	var me = a.warden(Vector3(-1.5, 0, -2.4), 0.6, "Idle", {"speed": 0.5})
	a.nurse(Vector3(2.6, 0, -3.4), -0.5, "Idle", {"speed": 0.5})
	a.lamp(Vector3(1.2, 2.6, -4.2), Color(1.0, 0.65, 0.38), 2.2, 7.0, true)
	a.motes(Color(0.75, 0.73, 0.7, 0.8), 140, Vector3(0.05, -0.3, 0.03), 0.016, Vector3(6, 4, 6), false)

	var t = _throne_stage("void")
	t.sleeper(Vector3(1.7, 0, 2.6))
	t.spot(Vector3(0, 10, -3), Vector3(0, 1.2, 3.6), Color(1.0, 0.6, 0.35), 9.0, 16, 18)
	t.warden(Vector3(0, 0.55, 3.75), PI, "Sitting_Idle", {"speed": 0.4})
	t.prop("sun_crown", Vector3(0, 2.02, 3.65), 0.0, 0.95)
	var fire = t.fire(Vector3(0, 1.2, 3.7), 0.7)
	fire.visible = false
	t.motes(Color(1.0, 0.45, 0.12), 110, Vector3(0, 0.35, 0), 0.015, Vector3(6, 4, 6))

	return [
		a.sh(Vector3(-3.6, 1.7, -4.6), Vector3(-2.8, 1.6, -4.0), Vector3(-0.8, 1.2, -1.4), Vector3(-0.4, 1.0, -0.8), 7.5, {"in": 1.6, "fov": 44,
			"call": func(): A.music("cs_trauer", 2.0),
			"say": [[E, "Du hast die Krone in der Hand. Und das Kind atmet."], [E, "Leg sie hin. Bitte."]]}),
		a.sh(Vector3(1.2, 1.7, 1.3), Vector3(0.95, 1.5, 0.9), Vector3(0, 0.8, -0.6), Vector3(0, 0.8, -0.75), 6.0, {"fov": 38,
			"cues": [[2.0, _snd("wind-1", -6, 0.6)]],
			"say": [[E, "Sie ist so klein, nicht wahr? Man vergisst, wie klein sie ist."]]}),
		a.sh(Vector3(3.9, 1.6, -5.2), Vector3(3.6, 1.6, -4.9), Vector3(2.6, 1.5, -3.4), Vector3(-1.2, 1.4, -1.0), 7.5, {"out": 1.2, "fov": 42,
			"cues": [[3.5, func():
				me.play("Walk_Fwd", 0.4, 0.7)
				a.walk(me, Vector3(-0.9, 0, 2.6), 4.2)]],
			"say": [["Du", "Nur noch einen Tag."], [E, "Das hat er auch gesagt."]]}),
		t.sh(Vector3(0.5, 1.2, -1.6), Vector3(0.2, 1.7, 0.8), Vector3(0, 1.5, 3.7), Vector3(0, 1.75, 3.7), 9.0, {"in": 1.8, "fov": 42,
			"cues": [[4.0, func():
				fire.visible = true
				A.play("magic-4", 2, 0.4)
				Fx.burst(t, t.p(0, 1.9, 3.6), Color(1.0, 0.5, 0.12), 120, 2.6, 0.07, 2.2, true, 1.2)]],
			"say": [[E, "Die Zacken schmelzen dir in die Stirn. Du spürst es kaum. Du hörst nur ihren Atem."]]}),
		t.sh(Vector3(-1.6, 1.4, 1.0), Vector3(-1.4, 1.4, 1.3), Vector3(1.0, 1.0, 2.8), Vector3(1.6, 0.9, 2.6), 8.5, {"fov": 42,
			"say": [[E, "Jahre später kommt jemand durch den Nebel, ohne Eid, mit gezogener Klinge."], ["Du", "Leise. Sie schläft."]]}),
		t.sh(Vector3(0, 1.9, -1.4), Vector3(0, 3.2, -9.0), Vector3(0, 1.6, 3.7), Vector3(0, 1.8, 3.7), 8.0, {"out": 2.6, "fov": 48, "dof": 0.4,
			"text": "NUR NOCH EINEN TAG", "sub": "Die Asche fällt weiter.", "call": _snd("bell-2", 0, 0.4)}),
	]

# ---- Die Sterne (Quest "Der Stern")
static func ending_stern() -> Array:
	clear()
	var E = "Elsbeth"
	var L = "Liora"
	var a = _throne_stage("ash")
	a.sleeper(Vector3.ZERO)
	a.nurse(Vector3(1.5, 0, 0.3), -PI / 2.0, "Fixing_Kneeling", {"speed": 0.2})
	a.fig(Vector3(-1.7, 0, -0.4), 1.4, Stage.NUN, "Idle", {"body": "cloth_blue", "female": true, "speed": 0.4})
	a.warden(Vector3(-2.2, 0, -2.6), 0.6, "Idle", {"speed": 0.4})
	a.motes(Color(0.75, 0.73, 0.7, 0.8), 100, Vector3(0.05, -0.3, 0.03), 0.016, Vector3(6, 4, 6), false)

	var o = _observatory()
	var girl = o.child(Vector3(0, 0.9, -1.0), 0.0, "Idle", {"speed": 0.3})
	var glow = o.breath(Vector3(0, 1.6, -0.7))
	o.fig(Vector3(-2.4, 0, 0.4), 2.2, Stage.NUN, "Idle", {"body": "cloth_blue", "female": true, "speed": 0.4})
	o.fig(Vector3(2.4, 0, 0.6), -2.2, Stage.FOLK, "Idle_FoldArms", {"speed": 0.4})
	o.warden(Vector3(-1.5, 0, 1.6), PI, "Fixing_Kneeling", {"speed": 0.2})

	var h = _observatory()
	var sun = h.sun_disc(Vector3(0, -3, -60), 6.0, Color(1.0, 0.75, 0.45), 3.0)
	h.nurse(Vector3(0.7, 0, -6.0), PI, "Idle", {"speed": 0.4})
	h.warden(Vector3(-0.7, 0, -6.0), PI, "Idle", {"speed": 0.4})

	return [
		a.sh(Vector3(-3.6, 1.8, -3.0), Vector3(-2.6, 1.6, -2.2), Vector3(0, 0.9, 0), Vector3(0, 0.95, 0), 8.0, {"in": 1.6, "fov": 44,
			"call": func(): A.music("ending", 2.0),
			"say": [[E, "Du legst die Krone nicht auf. Du legst sie auch nicht hin."], ["Astrid", "Es gibt ein Licht, das nicht brennt. Die Wächter haben es hundert Jahre lang aufgeschrieben. Bring das Kind hinauf."]]}),
		o.sh(Vector3(2.8, 1.3, 4.8), Vector3(1.4, 1.9, 4.2), Vector3(0, 1.3, -1.0), Vector3(0, 3.6, -1.5), 11.0, {"in": 1.4, "out": 0.8, "fov": 48,
			"call": func():
				o.create_tween().tween_property(girl, "position", Vector3(0, 6.0, -3.0), 13.0)
				o.create_tween().tween_property(glow, "position", Vector3(0, 7.0, -3.0), 13.0)
				A.play("magic-4", -2, 0.5),
			"say": [[L, "Elsbeth? Es ist gar nicht kalt. Die machen alle Platz."], [E, "Geh ruhig, mein Herz. Ich kann dich von hier sehen."]]}),
		h.sh(Vector3(0, 2.0, 0.5), Vector3(0, 2.8, 3.0), Vector3(0, 2.0, -12), Vector3(0, 6.0, -30), 11.0, {"in": 1.0, "fov": 54, "dof": 0.2,
			"call": func(): h.create_tween().tween_property(sun, "position", Vector3(0, 30, -70), 14.0),
			"say": [[E, "Und die Sonne, die niemand mehr halten musste, stieg ihr nach."], [E, "Seitdem geht sie jeden Abend unter. Und jeden Abend geht dafür ein kleiner Stern auf. Niemand muss mehr im Dunkeln sterben."]]}),
		h.sh(Vector3(0, 1.8, 1.0), Vector3(0, 3.0, 2.0), Vector3(0, 8, -30), Vector3(0, 30, -40), 8.0, {"out": 2.6, "fov": 56, "dof": 0.0,
			"text": "DAS LICHT, DAS NICHT BRENNT", "sub": "Sie ist nicht fort. Sie ist oben.", "call": _snd("bell-1", -4, 0.7)}),
	]

# ---- Mond (Quest um das Holzpferd)
static func ending_mond() -> Array:
	clear()
	var E = "Elsbeth"
	var L = "Liora"
	var s = _st("dawn")
	s.ground("ground", 90, 90)
	var sun = s.sun_disc(Vector3(0, 9, -130), 13.0, Color(1.0, 0.66, 0.34), 4.0)
	var dl = s.spot(Vector3(0, 8, -24), Vector3(0, 0.6, 0), Color(1.0, 0.68, 0.4), 15.0, 26, 50)
	s.block(Vector3(0, 0.12, -0.9), Vector3(3.4, 0.24, 0.9), "stone")
	var k = s.king(Vector3(-0.75, -0.12, -0.9), PI, "Sitting_Idle", {"speed": 0.4})
	s.child(Vector3(0.05, 0.1, -0.95), PI, "Sitting_Idle", {"speed": 0.6})
	var c = s.prince(Vector3(0.85, -0.1, -0.9), PI, "Sitting_Idle", {"speed": 0.45})
	s.prop("toy_horse", Vector3(0.38, 0.26, -1.4), PI + 0.3, 1.2)
	s.nurse(Vector3(-3.0, 0, 1.0), PI - 0.6, "Idle", {"speed": 0.4})
	s.fig(Vector3(3.4, 0, 0.6), PI + 0.6, REN, "Idle_FoldArms", {"speed": 0.4, "weapon": "w_katana"})
	s.fig(Vector3(4.3, 0, 1.3), PI + 0.8, Stage.FOLK, "Idle", {"female": true, "speed": 0.4})
	s.warden(Vector3(2.0, 0, 3.2), PI, "Idle", {"speed": 0.4})
	s.tree("TwistedTree_1", Vector3(-5.5, 0, -3.0), 1.0, 1.4)
	s.scatter(["Grass_Wispy_Tall", "Grass_Common_Short", "Fern_1"], 110, 3.5, 17.0, 91.0, 0.8)
	s.scatter(["rock0", "rock2"], 9, 7.0, 16.0, 92.0, 0.5)
	s.scatter(["DeadTree_2", "Pine_1", "Pine_3"], 14, 18.0, 34.0, 93.0, 1.2)
	s.scatter(["grave0", "grave1"], 8, 8.0, 12.0, 94.0)
	s.skyline(["cathedral", "spire_small", "spire_big"], 9, 85.0, -8.0, 95.0)
	s.lamp(Vector3(0, 2.6, -3.0), Color(1.0, 0.7, 0.45), 1.6, 7.0)
	s.motes(Color(1.0, 0.8, 0.5, 0.6), 80, Vector3(0, -0.04, 0), 0.012, Vector3(8, 3, 8))
	var dusk = func():
		s.create_tween().tween_property(sun, "position:y", -13.0, 24.0)
		s.create_tween().tween_property(dl, "light_energy", 3.0, 24.0)
		s.create_tween().tween_property(s.env, "background_color", Color(0.15, 0.1, 0.18), 24.0)
		s.create_tween().tween_property(s.env, "fog_light_color", Color(0.15, 0.1, 0.18), 24.0)
	return [
		s.sh(Vector3(-2.6, 1.4, -5.6), Vector3(-1.4, 1.2, -4.4), Vector3(0, 0.9, -0.9), Vector3(0.1, 0.9, -0.9), 9.0, {"in": 1.8, "fov": 42,
			"call": func():
				A.music("ending", 2.0)
				dusk.call(),
			"say": [["Corvin", "Vater. Du ... du siehst mich an."], ["Aldric", "Ja. Ich sehe dich. Setz dich zu uns. Bitte."]]}),
		s.sh(Vector3(1.6, 1.1, -3.6), Vector3(1.0, 1.05, -3.0), Vector3(0.3, 0.8, -1.0), Vector3(0.3, 0.8, -1.0), 8.0, {"fov": 38,
			"say": [[L, "Ich hab dir Mond aufgehoben. Er hat immer Zeit."], ["Corvin", "Diesmal habe ich auch welche."]]}),
		s.sh(Vector3(0.4, 1.7, 4.4), Vector3(0.2, 2.0, 5.6), Vector3(0, 1.2, -4), Vector3(0, 2.0, -20), 11.0, {"out": 1.2, "fov": 46, "dof": 0.35,
			"say": [["Aldric", "Es wird dunkel, mein Herz."], [L, "Ich weiß. Ihr seid ja da."]]}),
		s.sh(Vector3(0, 1.8, 5.5), Vector3(0, 3.0, 7.5), Vector3(0, 1.0, -1), Vector3(0, 6.0, -30), 8.5, {"out": 2.6, "fov": 52, "dof": 0.25,
			"text": "DER ERSTE UND LETZTE ABEND", "sub": "Niemand stand in der Tür. Alle saßen beisammen.", "call": _snd("bell-1", -4, 0.55)}),
	]

# ---- Der Thronräuber
static func ending_usurp() -> Array:
	clear()
	var E = "Elsbeth"
	var a = _throne_stage("ash")
	a.sleeper(Vector3(0, 0, -0.6))
	var me = a.warden(Vector3(-1.4, 0, -2.2), 0.7, "Idle", {"speed": 0.5})
	a.nurse(Vector3(1.6, 0, -0.8), -1.2, "Fixing_Kneeling", {"speed": 0.2})
	a.spot(Vector3(2, 11, -4), Vector3(0, 0.4, 0), Color(0.8, 0.82, 0.95), 7.0, 22, 18)
	a.motes(Color(0.75, 0.73, 0.7, 0.8), 120, Vector3(0.05, -0.3, 0.03), 0.016, Vector3(6, 4, 6), false)

	var t = _throne_stage("fire")
	t.warden(Vector3(0, 0.55, 3.75), PI, "Sitting_Idle", {"speed": 0.35, "weapon": "w_greatsword"})
	t.prop("sun_crown", Vector3(0, 2.02, 3.65), 0.0, 1.0)
	t.lamp(Vector3(0, 2.6, 2.2), Color(1.0, 0.35, 0.1), 3.0, 7.0, true)
	for i in 8:
		var x = (-1.0 if i % 2 else 1.0) * (1.8 + (i / 2) * 0.35)
		t.fig(Vector3(x, 0, 2.6 - (i / 2) * 1.6), -x * 0.15, Stage.FOLK, "Fixing_Kneeling", {"speed": 0.12, "from": i * 0.4, "over": {"leather": "cloth"}})
	t.fig(Vector3(-1.0, 0, -3.6), 1.2, Stage.NURSE, "Death01", {"female": true, "speed": 0.0, "from": 2.3})
	for x in [-1.0, 1.0]:
		t.fire(Vector3(x * 2.4, 0.2, 4.4), 1.4, Color(1.0, 0.2, 0.05))
		t.prop("skull_pile", Vector3(x * 3.2, 0, 2.6), x)
		t.prop("hanging_cage", Vector3(x * 4.2, 0, 0.8))
	t.motes(Color(1.0, 0.3, 0.08), 160, Vector3(0, 0.3, 0), 0.017, Vector3(7, 4, 7))

	var f = _burning_field()

	return [
		a.sh(Vector3(-3.6, 1.7, -4.6), Vector3(-2.8, 1.6, -3.9), Vector3(-0.6, 1.1, -1.2), Vector3(-0.3, 1.0, -0.8), 8.0, {"in": 1.6, "fov": 44,
			"call": func(): A.music("cs_trauer", 2.0),
			"say": [[E, "Du hast jeden verraten, der dir den Weg gezeigt hat."], ["Du", "Ein König braucht keine Freunde. Er braucht Zeit."]]}),
		a.sh(Vector3(1.2, 1.7, 1.3), Vector3(0.95, 1.5, 0.9), Vector3(0, 0.8, -0.6), Vector3(0, 0.8, -0.75), 6.0, {"out": 0.8, "fov": 38,
			"cues": [[1.5, _snd("impactMetal_heavy_002", 0, 0.5)], [2.0, func(): me.play("Sword_Idle", 0.5)]],
			"say": [[E, "Sieh sie an. Bitte. Sieh wenigstens SIE an."]]}),
		t.sh(Vector3(0.4, 0.9, -3.4), Vector3(0.1, 1.6, -0.6), Vector3(0, 1.6, 3.7), Vector3(0, 1.75, 3.7), 9.0, {"in": 1.2, "fov": 46,
			"cues": [[1.0, _snd("thunder-1", 2, 0.45)]],
			"say": [[E, "Du hast nicht hingesehen. Du hast die Krone genommen und dich gesetzt."], ["Du", "Die Sonne bleibt. Sie bleibt, weil ich es will."]]}),
		f.s.sh(Vector3(-2.0, 3.0, -5.0), Vector3(1.0, 4.5, -7.0), Vector3(0, 1.0, 8), Vector3(0, 3.0, 20), 8.0, {"in": 0.8, "out": 0.6, "fov": 54,
			"say": [[E, "Diesmal gibt es kein Tor, vor dem man steht. Es gibt kein Draußen mehr."]]}),
		t.sh(Vector3(0, 2.0, -1.6), Vector3(0, 3.6, -7.0), Vector3(0, 1.7, 3.7), Vector3(0, 2.0, 3.7), 8.0, {"out": 2.6, "fov": 48, "dof": 0.4,
			"text": "DER ASCHENTHRON", "sub": "Lang lebe der König.", "call": _snd("bell-2", 0, 0.35)}),
	]
