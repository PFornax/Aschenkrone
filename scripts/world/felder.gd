class_name Felder
# Die Hundert-Tage-Felder: das verbrannte Weizenland des Prinzen Corvin, über dem die
# Sonne seit hundert Tagen nicht untergegangen ist.
#
# Aufbau: Hauptweg (Süd -> Nord) Feldrand, erstes Feld, Palisade, Dorf, Scheiterhaufen, Arena.
# Westen: Obstgarten und Windmühle. Osten: Flussbett, Flüchtlingslager, Schleuse.

const SUN_YAW: = -0.97            # Sonne tief im Westnordwesten, sie rührt sich nicht
const SUN_PITCH: = -0.34
const BETT: = -0.36               # Sohle von Fluss und Graben
const WASSER: = -0.12
const MUEHLE: = Vector3(-84, 0, 52)

const AREA_RED: = Color(1.0, 0.45, 0.15)


static func build(w: World):
	w.environment({"top": Color(0.12, 0.075, 0.11), "hor": Color(0.92, 0.36, 0.1), "amb": Color(0.6, 0.45, 0.46), "amb_e": 1.3,
		"sun": Color(1.0, 0.57, 0.27), "sun_e": 2.25, "sun_rot": Vector3(SUN_PITCH, SUN_YAW, 0), "fog": Color(0.42, 0.2, 0.11), "fog_d": 0.0075,
		"vol_d": 0.01, "fog_sky": 0.12, "exposure": 1.15, "sat": 1.0})
	w.kill_y = -20
	_boden(w)
	_rand(w)
	_sonne(w)
	_start(w)
	_erstes_feld(w)
	_dorf(w)
	_hohlweg(w)
	_scheiterhaufen(w)
	_arena(w)
	_westen(w)
	_osten(w)
	_weg_und_raetsel(w)
	_muehle(w)
	_abseits(w)
	_kulisse(w)
	_bewuchs(w)
	for p in [Vector3(-18, 0.5, 24), Vector3(14, 0.5, 30), Vector3(-10, 3.0, 70), Vector3(0, 0.5, 109), Vector3(70, 0.0, 40), Vector3(70, 0.0, 90), Vector3(-74, 0.5, 14)]:
		w.mist(p, Vector3(24, 2.5, 20), 0.06, Color(0.7, 0.45, 0.3))
	w.make_weather("ember")
	w.make_weather("glutasche")


# ---------------------------------------------------------------- Gelände

static func _boden(w: World):
	# Mitte, mit dem Bewässerungsgraben bei z = 99..102
	w.floor_(-40, -9, 40, 99, 0.0, "ground", 2.0)
	w.floor_(-40, 102, 40, 129, 0.0, "ground", 2.0)
	w.floor_(-40, 99, 40, 102, BETT, "felder_bett", 1.6)
	for k in [[99.0, 1.0], [102.0, -1.0]]:
		w.ramp(Vector3(0, BETT, k[0] + k[1] * 0.9), Vector3(0, 0, k[0]), 80.0, "felder_bett")
	# Westen
	w.floor_(-100, -9, -40, 129, 0.0, "ground", 2.0)
	# Osten mit dem Flussbett bei x = 65.5..74.5
	w.floor_(40, -9, 65.5, 129, 0.0, "ground", 2.0)
	w.floor_(74.5, -9, 100, 129, 0.0, "ground", 2.0)
	w.floor_(65.5, -9, 74.5, -2.0, 0.0, "stone", 2.0)            # Wehr unter der Schleuse
	w.floor_(65.5, -2, 74.5, 129, BETT, "felder_bett", 1.6)
	w.ramp(Vector3(66.7, BETT, 63.5), Vector3(65.5, 0, 63.5), 131.0, "felder_bett")
	w.ramp(Vector3(73.3, BETT, 63.5), Vector3(74.5, 0, 63.5), 131.0, "felder_bett")
	w.ramp(Vector3(70, BETT, -0.8), Vector3(70, 0, -2.0), 9.0, "stone")


# Weg aus festgetretener Erde mit Radspuren und Randsteinen
static func _weg(w: World, pts: Array, width: = 4.0, y: = 0.0):
	for k in pts.size() - 1:
		var a: Vector3 = Vector3(pts[k].x, y, pts[k].y)
		var b: Vector3 = Vector3(pts[k + 1].x, y, pts[k + 1].y)
		var d = b - a
		var yw = atan2(d.x, d.z)
		var mid = (a + b) / 2.0
		w.deco_box(mid + Vector3(0, -0.232 + 0.002 * (k % 3), 0), Vector3(width, 0.5, d.length() + width * 0.35), "gravel", Vector3(0, yw, 0))
		var side = Vector3(cos(yw), 0, -sin(yw))
		var n = int(d.length() / 1.7)
		for i in n:
			var p = a.lerp(b, (i + 0.5) / n) + side * (width * 0.56 * (1.0 if i % 2 == 0 else -1.0) + w.rf(-0.25, 0.25))
			w.plant("v_stein2", p, w.rf(0.4, 1.0))


static func _wegweiser(w: World, pos: Vector3, yaw: float, title: String, lines: Array):
	w.deco_box(pos + Vector3(0, 0.9, 0), Vector3(0.16, 1.8, 0.16), "wood")
	for i in 2:
		w.deco_box(pos + Vector3(0, 1.62 - i * 0.34, 0), Vector3(1.25, 0.26, 0.06), "wood", Vector3(0, yaw + i * 1.4, i * 0.05 - 0.03))
	var n = Interactable.new(G.t("Lesen: ") + G.t(title), func(): G.main.menus.dialog(title, lines, Callable()), 0.4)
	w.add_child(n)
	n.position = pos


# Laternenpfahl mit rotem Wimpel: so liest man den Hauptweg auch von weitem
static func _wegmarke(w: World, p: Vector3, lit: = true):
	w.hw("post_lantern", p, PI / 2 if p.x > 0 else -PI / 2, 1.15, 0.22)
	var f = w.deco_box(p + Vector3(0, 2.9, 0), Vector3(0.05, 0.75, 0.42), "wood", Vector3(0, w.rf(-0.4, 0.4), 0))
	f.get_child(0).material_override = Lib.named("cloth_red")
	w.deco_box(p + Vector3(0, 1.6, 0), Vector3(0.1, 3.3, 0.1), "wood")
	if lit:
		w.glow(p + Vector3(0, 2.3, 0), Color(1.0, 0.72, 0.36), 1.3, 7.0)


# Feldrand: Felswände mit gebrochener Krone und Geröll am Fuß
static func _rand(w: World):
	Areas2._side(w, true, -9, -40, 40, [], 9.0, "rock_dark", 2.0)
	Areas2._side(w, false, -40, -9, 129, [[6, 14], [70, 80]], 9.0, "rock_dark", 2.0, false)
	Areas2._side(w, false, 40, -9, 129, [[50, 58], [90, 97]], 9.0, "rock_dark", 2.0, false)
	Areas2._side(w, true, 128, -40, 40, [[-3.5, 3.5]], 9.0, "rock_dark", 2.0, false)
	Areas2._side(w, true, -9, -100, -40, [], 9.0, "rock_dark", 2.0)
	Areas2._side(w, true, 129, -100, -40, [], 9.0, "rock_dark", 2.0)
	Areas2._side(w, false, -100, -9, 129, [], 9.0, "rock_dark", 2.0)
	Areas2._side(w, true, -9, 40, 100, [], 9.0, "rock_dark", 2.0)
	Areas2._side(w, true, 129, 40, 100, [], 9.0, "rock_dark", 2.0)
	Areas2._side(w, false, 100, -9, 129, [], 9.0, "rock_dark", 2.0)
	# [Achse entlang x?, feste Koordinate, von, bis, Blickrichtung nach innen]
	for k in [[true, -9.0, -100.0, 100.0, 1.0], [true, 129.0, -100.0, -40.0, -1.0], [true, 129.0, 40.0, 100.0, -1.0], [false, -100.0, -9.0, 129.0, 1.0], [false, 100.0, -9.0, 129.0, -1.0]]:
		var t: float = k[2] + 2.0
		while t < k[3]:
			var p = Vector3(t, 0, k[1]) if k[0] else Vector3(k[1], 0, t)
			var inward = Vector3(0, 0, k[4]) if k[0] else Vector3(k[4], 0, 0)
			w.prop("rock%d" % (int(t) & 3), p + Vector3(0, 8.6, 0) - inward * 0.4, w.rf(0, TAU), Vector3(w.rf(1.4, 2.6), w.rf(1.6, 3.6), w.rf(1.4, 2.4)), false, {"stone": "rock_dark"})
			w.prop("rock%d" % ((int(t) + 1) & 3), p + inward * 0.7 + Vector3(0, -0.4, 0), w.rf(0, TAU), Vector3(w.rf(0.8, 1.5), w.rf(1.0, 2.6), w.rf(0.7, 1.1)), false, {"stone": "rock_dark"})
			t += w.rf(3.4, 5.0)
	# Krone der inneren Feldmauern
	for x in [-40.0, 40.0]:
		var z: = -6.0
		while z < 126.0:
			w.prop("rock%d" % (int(z) & 3), Vector3(x, 8.8, z), w.rf(0, TAU), Vector3(1.0, w.rf(0.9, 2.2), 1.3), false, {"stone": "rock_dark"})
			z += w.rf(3.6, 5.5)


static func _sonne(w: World):
	# Die Sonne selbst: eine große, ruhende Scheibe knapp über dem Horizont
	var dir = Basis.from_euler(Vector3(-0.17, SUN_YAW, 0)) * Vector3(0, 0, 1)
	for k in [[190.0, Color(1.0, 0.42, 0.12, 0.34), "soft.png"], [74.0, Color(1.0, 0.62, 0.22, 0.6), "soft.png"], [34.0, Color(1.7, 1.05, 0.55, 1.0), "soft.png"], [20.0, Color(1.9, 1.5, 0.95, 1.0), "flare.png"]]:
		var q = QuadMesh.new()
		q.size = Vector2(k[0], k[0])
		var m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.albedo_texture = Lib.tex(k[2])
		m.albedo_color = k[1]
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.disable_fog = true
		var mi = MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 400.0
		w.deco.add_child(mi)
		mi.position = Vector3(0, 0, 55) + dir * 430.0


# ---------------------------------------------------------------- Hauptweg

static func _start(w: World):
	w.spawn("f_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("f_rand", Vector3(4.5, 0, 1), "Feldrand")
	w.note("f1", Vector3(-4, 0, 4))
	w.plant("v_karren_kaputt", Vector3(-9, 0, 2), 1.1, 0.7)
	w.cylinder_col(Vector3(-9, 0, 2), 1.0, 1.4)
	w.plant("v_heuhaufen1", Vector3(10, 0, -4), 1.0, -100.0, 1.1)
	w.plant("v_ballen", Vector3(8.2, 0, -5.6), 1.0, 0.5, 0.7)

	_weg(w, [Vector2(0, -7), Vector2(0, 14), Vector2(-1.5, 24), Vector2(0, 34), Vector2(0, 40)], 5.0)
	for p in [Vector3(-3.6, 0, 8), Vector3(2.6, 0, 20), Vector3(-4.2, 0, 34.5)]:
		_wegmarke(w, p)
	_wegweiser(w, Vector3(-3.8, 0, 11.5), 0.3, "Wegweiser am Feldrand", ["Geradeaus: das Dorf.", "Westen: Obstgarten und Mühle.", "Darunter, mit Kohle: »Geh nicht in den Weizen. Er bewegt sich ohne Wind.«"])


static func _erstes_feld(w: World):
	w.plant("v_scheuche", Vector3(-12, 0, 18), 1.15, 2.8)
	w.plant("v_scheuche", Vector3(14, 0, 28), 1.1, -2.6)
	w.prop("wreck_siege", Vector3(17, 0, 17), 0.5, Vector3.ONE, true)
	w.plant("v_karren", Vector3(-6, 0, 31), 1.1, 2.0)
	w.cylinder_col(Vector3(-6, 0, 31), 1.0, 1.4)
	Areas2._gallows(w, Vector3(8, 0, 36), 0.3)
	for p in [Vector3(-9, 0, 16), Vector3(-7, 0, 20), Vector3(-11, 0, 22)]:
		w.enemy("burned", p + Vector3(0, 0.1, 0))
	w.enemy("firedog", Vector3(10, 0.1, 22))
	w.enemy("firedog", Vector3(13, 0.1, 24))
	w.enemy("reaper", Vector3(-18, 0.1, 30))
	w.enemy("penitent", Vector3(1, 0.1, 34))
	w.item("f_glut1", Vector3(21, 0, 15), "glut", 2, "Glutsteine x2")
	w.item("f_runes1", Vector3(-27, 0, 36), "runes", 3200, "Verlorene Seele (3200 Runen)")

	# Feldzäune
	for x in [-30.0, -27.0, -24.0, -18.0, -15.0, -12.0, -9.0]:
		_zaun(w, Vector3(x, 0, 8.4), 0.0, int(x) % 4 == 0)
	for x in [6.5, 9.5, 15.5, 18.5, 21.5, 24.5]:
		_zaun(w, Vector3(x, 0, 8.4), 0.0, int(x) % 3 == 0)
	for z in [10.0, 13.0, 19.0, 28.0, 31.0]:
		_zaun(w, Vector3(-4.6, 0, z), PI / 2, int(z) % 5 == 0)
		_zaun(w, Vector3(4.6, 0, z + 1.0), PI / 2, int(z) % 4 == 0)
	for p in [Vector3(-24, 0, 14), Vector3(-27, 0, 16.2), Vector3(22, 0, 33)]:
		w.plant("v_heuhaufen2", p, w.rf(0.9, 1.3), -100.0, 1.0)
	w.plant("v_ballen", Vector3(24.5, 0, 31), 1.0, 1.2, 0.7)

	# Geheime Scheune
	w.wall(Vector2(-39, 18), Vector2(-32, 18), 0, 4.0, "brick_dark")
	w.wall(Vector2(-39, 26), Vector2(-32, 26), 0, 4.0, "brick_dark")
	w.wall(Vector2(-32, 18), Vector2(-32, 20), 0, 4.0, "brick_dark")
	w.wall(Vector2(-32, 24), Vector2(-32, 26), 0, 4.0, "brick_dark")
	Areas2._solid(w, Vector3(-35.6, 4.4, 22), Vector3(8.0, 0.4, 9.0), "wood")
	w.illusory_wall("f_secret", Vector3(-32, 2.1, 22), Vector3(0.82, 4.2, 4.0), "brick_dark")
	w.chest("f_scherbe", Vector3(-37.5, 0, 22), PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	Areas2._candles(w, Vector3(-38, 0, 24.5), 1.2)
	for p in [Vector3(-37, 0, 19.3), Vector3(-34, 0, 24.8)]:
		w.plant("v_ballen", p, 0.9, w.rf(-0.3, 0.3))


static func _zaun(w: World, p: Vector3, yaw: float, broken: = false):
	w.plant("v_zaun_kaputt" if broken else "v_zaun", p, 1.0, yaw)
	if not broken:
		w.box(p + Vector3(0, 0.6, 0), Vector3(3.0, 1.2, 0.18), "wood", Vector3(0, yaw, 0), true, false)


# Verfallene Bauten. Benachbarte Plätze haben verschiedene Typen.
static func _haus(w: World, pos: Vector3, yaw: float, typ: String):
	w.ruine(typ, pos, yaw, {"gut": 1.05, "haus": 1.15, "turm": 1.2, "huette": 1.3}[typ])


static func _dorf(w: World):
	# Verbranntes Dorf auf der Anhöhe (y = 2.5)
	w.floor_(-39, 46, 27.5, 90, 2.5, "ground", 2.6)
	w.side(false, -39, 46, 70, [], 1.1, "rock_dark", 2.5)
	w.side(false, -39, 80, 90, [], 1.1, "rock_dark", 2.5)
	for x in [0.0, -24.0]:
		w.stairs(Vector3(x, 0, 39.5), Vector3(x, 2.5, 46), 9.0, "gravel")
		w.stairs(Vector3(x, 0, 96.5), Vector3(x, 2.5, 90), 9.0, "gravel")
	_weg(w, [Vector2(0, 46.5), Vector2(0.5, 62), Vector2(-0.5, 78), Vector2(0, 89.5)], 5.2, 2.5)
	for p in [Vector3(-3.8, 2.5, 49), Vector3(4.0, 2.5, 62), Vector3(-4.0, 2.5, 77), Vector3(3.8, 2.5, 88)]:
		_wegmarke(w, p)
	for h in [[-13.0, 54.0, 1.6, "haus"], [12.0, 57.0, -1.5, "huette"], [-28.0, 66.0, 1.3, "gut"], [15.0, 72.0, -1.8, "haus"], [-13.0, 78.0, 1.5, "turm"], [17.0, 85.0, -1.4, "gut"], [-32.0, 84.0, 0.3, "huette"]]:
		_haus(w, Vector3(h[0], 2.5, h[1]), h[2], h[3])
	for p in [Vector3(-8, 2.5, 60), Vector3(7, 2.5, 66), Vector3(-18, 2.5, 72), Vector3(20, 2.5, 63)]:
		w.prop("burnt_beam", p, w.rf(0, TAU), Vector3.ONE, true)
	Areas2._gallows(w, Vector3(-9, 2.5, 68), PI / 2)
	Areas2._gallows(w, Vector3(8, 2.5, 78), PI / 2)
	w.plant("v_karren_kaputt", Vector3(6, 2.5, 50), 1.1, 0.4)
	w.cylinder_col(Vector3(6, 2.5, 50), 1.0, 1.4)
	# Dorfbrunnen, ausgetrocknet
	var br = Vector3(-8, 2.5, 74)
	for i in 14:
		var a = i * TAU / 14
		w.deco_box(br + Vector3(sin(a) * 1.3, 0.4, cos(a) * 1.3), Vector3(0.62, 0.8, 0.3), "stone", Vector3(0, a, 0))
	for x in [-1.3, 1.3]:
		w.deco_box(br + Vector3(x, 1.3, 0), Vector3(0.16, 2.6, 0.16), "wood")
	w.deco_box(br + Vector3(0, 2.6, 0), Vector3(3.2, 0.14, 0.7), "wood", Vector3(0.2, 0, 0.04))
	w.deco_box(br + Vector3(0, 0.1, 0), Vector3(2.0, 0.08, 2.0), "felder_bett")
	w.cylinder_col(br, 1.45, 1.0)
	for x in [-34.0, -31.0, -28.0, -22.0, -19.0]:
		_zaun(w, Vector3(x, 2.5, 62.5), 0.0, int(x) % 3 == 0)
	for p in [Vector3(-34, 2.5, 50), Vector3(21, 2.5, 50)]:
		w.plant("v_heuhaufen1", p, 1.0, -100.0, 1.1)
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


static func _hohlweg(w: World):
	# Hohlweg im Osten, Gitter nach Süden = Abkürzung
	Areas2._side(w, false, 28, 10, 102, [[91, 98]], 9.0, "rock_dark", 1.2, false)
	Areas2._side(w, true, 10, 28, 40, [[29.9, 34.1]], 6.0, "rock_dark", 1.2, false)
	w.gate_and_lever("f_short", Vector3(32, 0, 10), 0.0, Vector3(36, 0, 13))
	w.enemy("firedog", Vector3(34, 0.1, 55))
	w.enemy("cultist", Vector3(34, 0.1, 30), 0.0)
	w.item("f_glut2", Vector3(38, 0, 70), "glut", 2, "Glutsteine x2")
	for z in [24.0, 46.0, 68.0, 90.0]:
		w.prop("burnt_beam", Vector3(38, 0, z), w.rf(0, TAU))
	var z: = 14.0
	while z < 90.0:
		for x in [29.0, 39.0]:
			w.prop("rock%d" % (int(z) & 3), Vector3(x + w.rf(-0.3, 0.3), -0.4, z + w.rf(-1, 1)), w.rf(0, TAU), Vector3(w.rf(0.6, 1.2), w.rf(1.2, 3.2), w.rf(0.8, 1.5)), false, {"stone": "rock_dark"})
		z += 4.2


static func _scheiterhaufen(w: World):
	var n = 0
	for z in [103.0, 115.0]:
		for x in [-24.0, -16.0, -8.0, 8.0, 16.0, 24.0]:
			w.prop("pyre", Vector3(x, 0, z), w.rf(0, TAU), Vector3.ONE, true)
			if n % 4 == 1:
				Fx.fire(w.deco, Vector3(x, 1.6, z), 1.8, Color(1.0, 0.4, 0.08), true)
				_rauch(w, Vector3(x, 3.5, z), 0.8)
			n += 1
	_weg(w, [Vector2(0, 103), Vector2(0, 128)], 5.0)
	for p in [Vector3(-3.8, 0, 106), Vector3(3.8, 0, 118)]:
		_wegmarke(w, p)
	for x in [-33.0, -29.0, 32.0]:
		Areas2._wheel(w, Vector3(x, 0, 110), 0.2 * x)
	Areas2._gallows(w, Vector3(-33, 0, 122), 0.0)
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


# Rauchsäule über Brandherden, auch aus der Ferne ein Wegzeichen
static func _rauch(w: World, p: Vector3, s: = 1.0):
	var r = Fx.particles(Color(0.12, 0.08, 0.07, 0.4), 26, 1.5 * s, 9.0, false, "smoke.png")
	r.direction = Vector3.UP
	r.spread = 8.0
	r.initial_velocity_min = 0.8 * s
	r.initial_velocity_max = 1.4 * s
	r.gravity = Vector3(0.22, 0.12, 0.1)
	r.preprocess = 9.0
	r.visibility_aabb = AABB(Vector3(-12, -2, -12), Vector3(30, 30, 30))
	w.deco.add_child(r)
	r.position = p


static func _arena(w: World):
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


# ---------------------------------------------------------------- Westen: Obstgarten und Gehöft

static func _westen(w: World):
	var red = AREA_RED
	var i = 0
	for x in range(-90, -48, 8):
		for z in range(-2, 34, 8):
			i += 1
			w.nature("DeadTree_%d" % (1 + i % 4), Vector3(x + w.rf(-1, 1), 0, z + w.rf(-1, 1)), w.rf(0.7, 1.1), -100.0, 0.45)
	_weg(w, [Vector2(-2, 11), Vector2(-20, 10), Vector2(-40, 10), Vector2(-58, 12), Vector2(-70, 24), Vector2(-74, 40), Vector2(-78, 52)], 3.6)
	_weg(w, [Vector2(-78, 52), Vector2(-80, 68), Vector2(-60, 76), Vector2(-42, 75)], 3.6)
	for p in [Vector3(-43.5, 0, 13), Vector3(-67.5, 0, 26), Vector3(-73, 0, 47)]:
		_wegmarke(w, p)
	for h in [[-60.0, 46.0, 0.4, "gut"], [-52.0, 62.0, -1.2, "haus"], [-90.0, 88.0, 1.6, "turm"], [-72.0, 100.0, 3.0, "huette"]]:
		_haus(w, Vector3(h[0], 0, h[1]), h[2], h[3])
	for p in [Vector3(-56, 0, 52), Vector3(-66, 0, 94), Vector3(-82, 0, 96), Vector3(-48, 0, 84)]:
		var yaw = w.rf(0, TAU)
		w.plant("v_karren_kaputt" if int(p.x) % 4 == 0 else "v_karren", p, 1.1, yaw)
		w.cylinder_col(p, 1.0, 1.4)
	for x in range(-96, -44, 3):
		if x > -72 and x < -66:
			continue           # Durchfahrt
		_zaun(w, Vector3(x, 0, 34.5), 0.0, x % 4 == 0)
	for p in [Vector3(-62, 0, 14), Vector3(-78, 0, 76), Vector3(-50, 0, 104)]:
		w.plant("v_scheuche", p, 1.15, w.rf(0, TAU))
	Areas2._gallows(w, Vector3(-70, 0, 74), 0.4)
	for k in 6:
		w.prop("pyre", Vector3(-96.5, 0, 90.0 + k * 6.0), k, Vector3.ONE, true)
	for p in [Vector3(-46, 0, 10), Vector3(-46, 0, 75), Vector3(-76, 0, 58), Vector3(-92, 0, 112)]:
		w.brazier(p, red)
	for p in [Vector3(-55, 0, 44), Vector3(-58, 0, 66), Vector3(-93, 0, 68), Vector3(-48, 0, 118)]:
		w.plant("v_heuhaufen1", p, w.rf(0.9, 1.25), -100.0, 1.1)
	for p in [Vector3(-63, 0, 50), Vector3(-87, 0, 84), Vector3(-69, 0, 104)]:
		w.plant("v_ballen", p, 1.0, w.rf(0, TAU), 0.7)
	_rauch(w, Vector3(-90, 3.5, 88))
	w.litter(-99, -8, -42, 128, 0, 80, "stone")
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


# ---------------------------------------------------------------- Die Windmühle

static func _muehle(w: World):
	var m = MUEHLE
	for n in ["muehle_turm", "muehle_galerie", "muehle_kappe", "muehle_innen"]:
		w.plant(n, m, 1.0, 0.0)
	# Mauerring als Kollision, die Tür bei +x bleibt offen
	for i in 18:
		var a = i * TAU / 18
		if abs(angle_difference(a, PI / 2)) < 0.3:
			continue
		var d = Vector3(sin(a), 0, cos(a))
		w.box(m + d * 3.5 + Vector3(0, 4.8, 0), Vector3(1.32, 9.6, 0.5), "stone", Vector3(0, a, 0), true, false)
	Areas2._solid(w, m + Vector3(0, 4.8, 0), Vector3(6.4, 0.3, 6.4), "wood", false)
	w.cylinder_col(m, 1.05, 1.2)
	w.deco_box(m + Vector3(0, 0.02, 0), Vector3(5.6, 0.04, 5.6), "wood")
	w.deco_box(m + Vector3(0, 0.02, 0), Vector3(5.6, 0.04, 5.6), "wood", Vector3(0, PI / 4, 0))

	# Flügel drehen sich langsam, nach dem Lösen der Winde schneller
	var hub = Node3D.new()
	hub.set_script(load("res://scripts/world/drehen.gd"))
	hub.set_meta("dynamic", true)
	w.deco.add_child(hub)
	hub.position = m + Vector3(5.3, 10.75, 0)
	hub.add_child(Lib.prop("muehle_fluegel"))
	Lib.follow(hub)
	w.deco_box(m + Vector3(4.2, 10.75, 0), Vector3(2.4, 0.42, 0.42), "wood")
	w.when_open("fe_west", ["f_dorf", "f_prinz"], func(_a: bool): hub.speed = 0.42)

	# Licht im Inneren und über der Tür
	w.glow(m + Vector3(0.5, 3.0, -1.8), Color(1.0, 0.6, 0.3), 1.5, 7.0)
	w.lantern(m + Vector3(6.0, 0, 3.6), Color(1.0, 0.68, 0.34), 2.0)
	w.plant("saecke", m + Vector3(5.2, 0, -3.4), 1.0, 0.6, 0.6)
	w.plant("saecke", m + Vector3(-1.2, 0, -2.5), 0.85, 2.0)
	for k in [[Vector3(6.8, 0, -1.9), 0.0], [Vector3(2.4, 0, 6.6), 1.0]]:
		w.plant("v_ballen", m + k[0], 1.0, k[1], 0.7)
	# herabgestürzter Flügelbalken und ein geborstener Mühlstein
	w.deco_box(m + Vector3(7.5, 0.12, 4.5), Vector3(0.22, 0.22, 4.6), "wood", Vector3(0.0, 0.7, 0))
	for i in 3:
		w.deco_box(m + Vector3(7.0 + i * 0.5, 0.06, 4.0 + i * 0.55), Vector3(1.5, 0.05, 0.1), "wood", Vector3(0, 2.3, 0))
	var stein = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 0.95
	cm.bottom_radius = 0.95
	cm.height = 0.36
	cm.radial_segments = 20
	stein.mesh = cm
	stein.material_override = Lib.world("stone")
	w.deco.add_child(stein)
	stein.position = m + Vector3(3.4, 0.7, -4.1)
	stein.rotation = Vector3(PI / 2 - 0.35, 0.9, 0)


# ---------------------------------------------------------------- Osten: Flussbett und Flüchtlingslager

static func _osten(w: World):
	var red = AREA_RED
	for k in 100:
		var s = -1.0 if k % 2 == 0 else 1.0
		var z = -1.0 + k * 1.3
		if abs(z - 54) < 5 or abs(z - 93) < 4 or abs(z - 20) < 3 or abs(z - 100) < 3:
			continue
		if k % 3 == 0:
			w.prop("rock%d" % (k % 4), Vector3(70 + s * w.rf(4.4, 5.6), -0.45, z), w.rf(0, TAU), Vector3.ONE * w.rf(0.35, 0.75), false, {"stone": "rock_dark"})
		else:
			w.plant("v_stein%d" % (1 + k % 2), Vector3(70 + s * w.rf(1.0, 4.4), BETT + 0.02, z + w.rf(-0.6, 0.6)), w.rf(0.6, 1.5))
	# Holzstege über den Fluss, mit kleinen Rampen auch von der Sohle aus
	for z in [20.0, 100.0]:
		w.plant("v_steg", Vector3(70, 0.08, z), 1.0, 0.0)
		w.box(Vector3(70, 0.0, z), Vector3(11.4, 0.14, 3.5), "wood", Vector3.ZERO, true, false)
		for s in [-1.0, 1.0]:
			w.ramp(Vector3(70, BETT, z + s * 2.9), Vector3(70, 0.07, z + s * 1.7), 7.6, "wood", false)
	_weg(w, [Vector2(40, 54), Vector2(52, 53), Vector2(62, 40), Vector2(63, 24), Vector2(64.2, 20)], 3.4)
	_weg(w, [Vector2(52, 53), Vector2(63.5, 62), Vector2(63.5, 86), Vector2(64.2, 99)], 3.4)
	_weg(w, [Vector2(75.8, 20), Vector2(84, 24), Vector2(86, 32)], 3.2)
	_weg(w, [Vector2(62, 24), Vector2(66, 6), Vector2(69, -4.5)], 3.0)
	for p in [Vector3(43.5, 0, 56.5), Vector3(61, 0, 37), Vector3(65, 0, 2), Vector3(64, 0, 76)]:
		_wegmarke(w, p)

	for k in [[82.0, 16.0, 0.3], [90.0, 22.0, -0.5], [84.0, 30.0, 1.8], [92.0, 40.0, 0.0], [80.0, 42.0, 2.5]]:
		_zelt(w, Vector3(k[0], 0, k[1]), k[2], "cloth" if int(k[0]) % 4 == 0 else "leather")
	for p in [Vector3(86, 0, 26), Vector3(86, 0, 37)]:
		w.brazier(p, red)
		for k in 4:
			w.dungeon(["stool", "barrel_small", "box_small", "keg"][k], p + Vector3(cos(k * 1.6) * 2.2, 0, sin(k * 1.6) * 2.2), k, 0.7)
	for h in [[84.0, 72.0, -1.4, "haus"], [54.0, 84.0, 1.3, "gut"], [90.0, 112.0, -1.6, "huette"], [52.0, 16.0, 1.4, "turm"]]:
		_haus(w, Vector3(h[0], 0, h[1]), h[2], h[3])
	Areas2._gallows(w, Vector3(56.5, 0, 40), PI / 2)
	Areas2._gallows(w, Vector3(56.5, 0, 46), PI / 2)
	w.prop("wreck_siege", Vector3(86, 0, 58), 0.8, Vector3.ONE, true)
	w.prop("wreck_siege", Vector3(52, 0, 68), 2.2, Vector3.ONE, true)
	for k in 14:
		w.nature("DeadTree_%d" % (1 + k % 4), Vector3(96.0 if k % 2 == 0 else 43.5, 0, -3.0 + k * 9.6), w.rf(0.8, 1.2), -100.0, 0.45)
	for x in [56.0, 62.0, 80.0, 86.0]:
		Areas2._wheel(w, Vector3(x, 0, 122), x)
	for p in [Vector3(45, 0, 54), Vector3(45, 0, 100), Vector3(76, 0, 90), Vector3(63.5, 0, 5.5)]:
		w.brazier(p, red)
	for p in [Vector3(78, 0, 3), Vector3(94, 0, 76), Vector3(48, 0, 112)]:
		w.plant("v_heuhaufen1", p, 1.0, -100.0, 1.1)
	for x in [78.0, 81.0, 84.0, 90.0, 93.0]:
		_zaun(w, Vector3(x, 0, 80), 0.0, int(x) % 3 == 0)
	w.plant("v_scheuche", Vector3(88, 0, 100), 1.15, -2.2)
	_rauch(w, Vector3(54, 3.5, 84))
	w.litter(41, -8, 64, 128, 0, 60, "stone")
	w.litter(76, -8, 99, 128, 0, 40, "stone")
	w.litter(66, -1, 74, 128, BETT, 12, "bone")
	w.enemy("burned", Vector3(70, -0.2, 34), PI)
	w.enemy("cultist", Vector3(78, 0.1, 62), -PI / 2)
	w.enemy("knight", Vector3(70, -0.2, 80), PI)
	w.enemy("firedog", Vector3(88, 0.1, 92), PI)
	w.enemy("archer", Vector3(92, 0.1, 66), -PI / 2)
	w.enemy("reaper", Vector3(56, 0.1, 110), PI)
	w.enemy("brute", Vector3(84, 0.1, 118), PI)
	w.item("f_glut3", Vector3(96, 0, 14), "glut", 3, "Glutsteine x3")
	w.item("f_knives2", Vector3(96, 0, 124), "knives", 8, "Wurfmesser x8")
	w.chest("f_lager", Vector3(95, 0, 34), -PI / 2, "glut", 3, "Glutsteine x3")
	w.npc("hedda", Vector3(-11, 0, -3), 0.8)


static func _zelt(w: World, pos: Vector3, yaw: float, cloth: = "cloth"):
	var b = Basis(Vector3.UP, yaw)
	for s in [-1.0, 1.0]:
		var m = w.deco_box(pos + b * Vector3(s * 0.85, 1.05, 0), Vector3(0.08, 2.7, 3.2), "wood", Vector3(0, yaw, s * 0.68))
		m.get_child(0).material_override = Lib.named(cloth)
	w.deco_box(pos + Vector3(0, 2.15, 0), Vector3(0.14, 0.14, 3.5), "wood", Vector3(0, yaw, 0))
	w.box(pos + b * Vector3(0, 0.9, -0.3), Vector3(1.9, 1.8, 2.4), "wood", Vector3(0, yaw, 0), true, false)


# Hauptweg: Palisade vor dem Dorf (Umweg durch den Obstgarten, Riegel an der Mühle),
# Feuerwand vor dem Scheiterhaufenfeld (Schleuse am trockenen Fluss)
static func _weg_und_raetsel(w: World):
	w.wall(Vector2(-39.2, 38.6), Vector2(27.6, 38.6), 0.0, 4.6, "wood", 0.7)
	for i in 44:
		var x = -38.5 + i * 1.5
		w.deco_box(Vector3(x, 5.0 + 0.2 * (i % 3), 38.6), Vector3(0.35, 1.1, 0.35), "wood", Vector3(0, PI / 4, 0))
	w.tablet(Vector3(3.5, 0, 36.2), PI, "Brett an der Palisade", ["Das Dorf lässt keinen mehr ein. Zu viele kamen brennend.", "Wer doch muss: durch den Obstgarten im Westen. Den Riegel am Westtor hebt die Winde bei der Mühle."])
	w.hint(Vector3(0, 0, 33), 6.0, "Eine Palisade versperrt das Dorf. Im Westen liegt der Obstgarten.")
	var b1 = ["f_dorf", "f_prinz"]
	w.stairs(Vector3(-46.5, 0, 75), Vector3(-39, 2.5, 75), 10.4, "gravel")
	w.barrier("fe_west", Vector3(-39.4, 2.5, 75), PI / 2, 10.6, 5.0, "holz", b1)
	w.lever("fe_west", Vector3(-84, 0, 58.5), "Die alte Mühle ächzt. Im Osten fährt der Riegel des Westtors in den Boden.", "Mühlenwinde drehen", "winde", b1)
	w.locked_hint("fe_west", Vector3(-41, 2.0, 75), "Westtor untersuchen", "Verriegelt. Ein Seil führt nach Westen, zur alten Mühle.", b1)
	var b2 = ["f_prinz"]
	w.barrier("fe_feuer", Vector3(0, 0, 100.5), 0.0, 80.0, 4.0, "feuer", b2)
	w.tablet(Vector3(4.5, 0, 97.8), PI, "Angekohlter Pfahl", ["Das Feuer brennt, seit die Sonne steht. Niemand kommt hindurch.", "Nur die Schleuse am trockenen Fluss im Osten könnte es ertränken. Der Weg führt durch den Hohlweg."])
	w.hint(Vector3(0, 0, 96), 6.0, "Eine Feuerwand. Suche im Osten die Schleuse am trockenen Fluss.")
	w.lever("fe_feuer", Vector3(70, 0, -3.5), "Die Schleuse bricht auf. Wasser stürzt durchs Flussbett, und die Feuerwand erstickt.", "Schleusenrad drehen", "winde", b2)
	_schleuse(w, b2)


static func _schleuse(w: World, beyond: Array):
	for x in [66.0, 74.0]:
		w.box(Vector3(x, 1.8, -7.0), Vector3(1.4, 3.6, 1.6), "brick_dark")
		w.deco_box(Vector3(x, 3.75, -7.0), Vector3(1.6, 0.3, 1.8), "stone")
	w.deco_box(Vector3(70, 3.9, -7.0), Vector3(10.0, 0.4, 0.9), "wood")
	for x in [68.0, 72.0]:
		w.deco_box(Vector3(x, 4.6, -7.0), Vector3(0.16, 1.4, 0.16), "iron")
		var rad = MeshInstance3D.new()
		var t = TorusMesh.new()
		t.inner_radius = 0.42
		t.outer_radius = 0.52
		rad.mesh = t
		rad.material_override = Lib.named("darksteel")
		w.deco.add_child(rad)
		rad.position = Vector3(x, 5.2, -6.6)
		rad.rotation.x = PI / 2
		for k in 3:
			w.deco_box(Vector3(x, 5.2, -6.6), Vector3(0.9, 0.06, 0.06), "iron", Vector3(0, 0, k * PI / 3))
	var tor = w.deco_box(Vector3(70, 1.2, -7.2), Vector3(6.6, 2.4, 0.3), "wood")
	tor.set_meta("dynamic", true)
	Lib.follow(tor)
	for y in [-0.3, 0.3]:
		var band = MeshInstance3D.new()
		band.mesh = World.unit_box()
		band.scale = Vector3(1.01, 0.06, 1.3)
		band.material_override = Lib.world("iron")
		band.position.y = y
		tor.get_child(0).add_child(band)
	# Gestautes Wasser hinter dem Tor
	w.water(63.0, -9.0, 77.0, -7.4, 1.5, Color(0.07, 0.1, 0.1), Vector2.ZERO)
	w.box(Vector3(70, 0.7, -8.2), Vector3(14.0, 1.4, 1.6), "brick_dark")

	# Trockenes Schilf, bis die Schleuse bricht; danach lebt das Ufer auf
	var tot: Array = [[], [], []]
	var nass: Array = [[], [], []]
	var r = RandomNumberGenerator.new()
	r.seed = 77
	for i in 150:
		var s = -1.0 if i % 2 == 0 else 1.0
		var p = Vector3(70 + s * r.randf_range(3.3, 4.7), BETT, r.randf_range(-1.0, 127.0))
		if abs(p.z - 20) < 3.5 or abs(p.z - 100) < 3.5 or abs(p.z - 54) < 3.0 or abs(p.z - 93) < 2.5:
			continue
		if i % 9 == 8:
			p = Vector3(r.randf_range(-36, 26), BETT, 99.8 + r.randf_range(0.0, 1.4) * 1.0)
		var t = Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3.ONE * r.randf_range(0.7, 1.15)), p)
		tot[i % 3].append(t)
		nass[i % 3].append(t)
	var trocken: Array = []
	var gruen: Array = []
	for k in 3:
		if not tot[k].is_empty():
			trocken.append(Flora.multi(w, Flora.mesh("v_schilf_tot%d" % (k + 1)), tot[k], 70.0))
			var g = Flora.multi(w, Flora.mesh("v_schilf%d" % (k + 1)), nass[k], 70.0)
			g.visible = false
			gruen.append(g)

	w.when_open("fe_feuer", beyond, func(_a: bool):
		tor.position.y = 3.4
		for n in trocken:
			n.visible = false
		for n in gruen:
			n.visible = true
		var wasser = Color(0.05, 0.11, 0.13)
		w.water(65.4, -2.0, 74.6, 128.6, WASSER, wasser, Vector2(0.02, 0.4))
		w.water(65.4, -7.0, 74.6, -2.0, 0.035, wasser, Vector2(0.0, 0.9))
		w.water(-39.0, 98.9, 39.0, 102.1, WASSER, wasser, Vector2(0.25, 0.0))
		# Gischt unter der Schleuse
		var gischt = Fx.particles(Color(0.85, 0.82, 0.78, 0.35), 40, 0.35, 1.2, false, "smoke.png")
		gischt.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		gischt.emission_box_extents = Vector3(3.2, 0.1, 0.3)
		gischt.direction = Vector3(0, 1, 1)
		gischt.initial_velocity_min = 0.6
		gischt.initial_velocity_max = 1.6
		gischt.gravity = Vector3(0, -1.4, 0)
		w.deco.add_child(gischt)
		gischt.position = Vector3(70, 0.15, -6.6))


# ---------------------------------------------------------------- Lohnende Abstecher

static func _abseits(w: World):
	# 1) In der Mühle: die Truhe des Müllers, und jemand, der nie gegangen ist
	w.chest("f_muehlstein", MUEHLE + Vector3(-2.3, 0, 0), PI / 2, "glut", 3, "Glutsteine x3")
	w.enemy("burned", MUEHLE + Vector3(-0.5, 0.1, -2.3), PI / 2)
	w.tablet(MUEHLE + Vector3(1.4, 0, 2.6), PI, "Kreidestriche des Müllers", ["Ein Strich für jeden Tag, an dem die Sonne nicht sank. Bei vierzig hört das Ordentliche auf.", "Bei hundert steht nur noch: »Ich mahle weiter. Wenn das Rad steht, merke ich, dass sonst auch alles steht.«"])

	# 2) Kreis der Vogelscheuchen: Lauernde im Weizen um eine vergrabene Truhe
	var c = Vector3(-53, 0, 112)
	for i in 8:
		var a = i * TAU / 8
		if i == 2:
			continue          # Lücke zum Hineingehen
		var p = c + Vector3(sin(a), 0, cos(a)) * 4.6
		w.plant("v_scheuche", p, 1.2 if i % 2 == 0 else 1.0, a + PI, 0.18)
	w.chest("f_scheuchen", c, PI / 2, "runes", 4500, "Verlorene Seele (4500 Runen)")
	for i in 10:
		var a = i * TAU / 10
		w.plant("v_stein2", c + Vector3(sin(a), 0, cos(a)) * 1.5, 1.2)
	w.glow(c + Vector3(0, 1.6, 0), Color(1.0, 0.7, 0.35), 1.4, 7.0)
	for p in [Vector3(-7.0, 0, 1.5), Vector3(2.0, 0, -7.0), Vector3(1.0, 0, 7.0)]:
		w.enemy("burned", c + p + Vector3(0, 0.1, 0), atan2(-p.x, -p.z))
	_wegweiser(w, c + Vector3(7.4, 0, 0), PI / 2, "Zettel an einer Vogelscheuche", ["Wir haben die Ernte-Kasse in die Mitte gelegt und die Männer darum aufgestellt, damit niemand sie anrührt.", "Die Männer aus Stroh. Die anderen haben sich von selbst dazugestellt."])

	# 3) Der Karren im Fluss: eine Flucht, die hier endete
	var k = Vector3(70.6, BETT, 113)
	w.plant("v_karren_kaputt", k, 1.25, 0.5)
	w.cylinder_col(k, 1.1, 1.4)
	for p in [Vector3(-2.0, 0.05, 1.2), Vector3(1.8, 0.05, -1.6), Vector3(-1.0, 0.05, -2.4)]:
		w.dungeon("box_small", k + p, w.rf(0, TAU), 0.7)
	w.dungeon("bed_floor", k + Vector3(2.0, 0.05, 2.2), 0.8, 0.45)
	w.plant("saecke", k + Vector3(-1.9, 0, -0.6), 0.9, 1.0)
	w.item("f_flussfund", k + Vector3(1.6, 0.02, 0.4), "glut", 3, "Glutsteine x3")
	w.tablet(k + Vector3(-2.6, 0, 2.4), PI / 2, "Verblichener Brief", ["»Das Flussbett ist der kürzeste Weg nach Norden, jetzt, wo kein Wasser mehr kommt.«", "»Wenn jemand die Schleuse öffnet, sind wir längst fort. Lina will das Bett nicht zurücklassen.«"])
	w.enemy("firedog", Vector3(69, -0.2, 119), PI)
	w.enemy("firedog", Vector3(72, -0.2, 121), PI)


# ---------------------------------------------------------------- Fernsicht

static func _kulisse(w: World):
	w.vista(Vector3(0, 0, 60), 190.0, 225.0, -3.0, "rock_dark", "felder_erde", 30, 14.0)
	# verkohlte Baumreihen hinter den Mauern
	var r = RandomNumberGenerator.new()
	r.seed = 9
	var lists: Array = [[], [], [], []]
	for i in 190:
		var p: Vector3
		match i % 4:
			0: p = Vector3(r.randf_range(-135, -108), -3, r.randf_range(-40, 190))
			1: p = Vector3(r.randf_range(108, 135), -3, r.randf_range(-40, 190))
			2: p = Vector3(r.randf_range(-110, 110), -3, r.randf_range(-48, -20))
			_: p = Vector3(r.randf_range(34, 110) * (1.0 if i % 8 < 4 else -1.0), -3, r.randf_range(142, 185))
		var s = r.randf_range(1.9, 3.2)
		lists[r.randi() % 4].append(Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3.ONE * s), p))
	for k in 4:
		Flora.multi(w, Flora.mesh("v_feld_baum%d" % (k + 1)), lists[k], 0.0)
	# ferne Mühlen: schwarze Umrisse vor dem Glutshimmel
	var dunkel = Fx.flat(Color(0.11, 0.035, 0.028), false)
	for d in [[Vector3(-150, -3, 118), 2.0, 2.3, 0.16], [Vector3(-168, -3, 20), 1.7, 1.2, -0.11], [Vector3(146, -3, 142), 2.2, -2.2, 0.09]]:
		var root = Node3D.new()
		root.set_meta("dynamic", true)
		w.deco.add_child(root)
		root.position = d[0]
		root.scale = Vector3.ONE * d[1]
		root.rotation.y = d[2]
		for n in ["muehle_turm", "muehle_kappe"]:
			var mi = Lib.prop(n)
			mi.material_override = dunkel
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
		var hub = Node3D.new()
		hub.set_script(load("res://scripts/world/drehen.gd"))
		hub.speed = d[3]
		root.add_child(hub)
		hub.position = Vector3(5.3, 10.75, 0)
		var f = Lib.prop("muehle_fluegel")
		f.material_override = dunkel
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hub.add_child(f)
		Lib.follow(root)
	# niedergebranntes Kirchdorf am Horizont
	for p in [[Vector3(-40, -14, 250), 2.2], [Vector3(60, -20, 262), 2.8], [Vector3(-230, -12, 90), 2.4]]:
		w.prop("spire_big", p[0], 0.0, Vector3.ONE * p[1])
	for p in [Vector3(-120, -2, 70), Vector3(125, -2, 40), Vector3(30, -2, 215)]:
		_rauch(w, p, 3.0)


# ---------------------------------------------------------------- Bewuchs

# Feld in Furchen: dichter Weizen mit Brandlöchern
static func _feld(w: World, x0: float, z0: float, x1: float, z1: float, y: = 0.0, avoid: = [], reihe: = 0.95):
	var r = RandomNumberGenerator.new()
	r.seed = hash([x0, z0, x1, z1])
	var noise = FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.085
	var lists: = {}
	var z = z0 + 0.3
	var step = [0.9, 0.55, 0.47][Gfx.v("g_plants")]
	while z < z1:
		var x = x0 + r.randf() * step
		while x < x1:
			var p = Vector2(x + r.randf_range(-0.2, 0.2), z + r.randf_range(-0.14, 0.14))
			x += step
			var frei = true
			for a in avoid:
				if a.has_point(p):
					frei = false
					break
			if not frei:
				continue
			var n = noise.get_noise_2d(p.x, p.y)
			var name = "v_feld_weizen%d" % (1 + r.randi() % 3)
			var s = r.randf_range(0.82, 1.12)
			if n > 0.3:
				name = "v_feld_stoppel%d" % (1 + r.randi() % 2)
			elif n > 0.14:
				name = "v_feld_weizen_brand%d" % (1 + r.randi() % 3)
			elif n < -0.3:
				s *= 1.18
			var key = [name, int(floor(p.x / 18.0)), int(floor(p.y / 18.0))]
			if not lists.has(key):
				lists[key] = []
			lists[key].append(Transform3D(Basis(Vector3.UP, r.randf_range(-0.7, 0.7) + (PI if r.randf() < 0.5 else 0.0)).scaled(Vector3(s, s * r.randf_range(0.85, 1.1), s)), Vector3(p.x, y, p.y)))
		z += reihe
	for key in lists:
		Flora.multi(w, Flora.mesh(key[0]), lists[key], 72.0)


static func _bewuchs(w: World):
	# Aussparungen rund um Fundstücke, Gegenstände und Wege
	var frei = [Rect2(20, 14, 2.4, 2.4), Rect2(-28.4, 34.8, 2.8, 2.8), Rect2(15, 15, 4.4, 4.4), Rect2(-14, 19, 3, 3),
		Rect2(-44, 6, 22, 7.5), Rect2(-8, 29, 5, 4)]
	_feld(w, -31, 9.6, -5.6, 37, 0.0, frei)
	_feld(w, 5.6, 9.6, 26.5, 37, 0.0, frei)
	_feld(w, -38, -6, -13, 7.0, 0.0, frei)
	_feld(w, -38, 47, -18, 61.5, 2.5, frei)
	var muehle = [Rect2(MUEHLE.x - 9, MUEHLE.z - 9, 18, 18), Rect2(-77, 20, 7, 30), Rect2(-92, 62, 5, 5), Rect2(-92, 3, 4, 4)]
	_feld(w, -98, 36.5, -72, 66, 0.0, muehle)
	_feld(w, -66, 92, -44, 126, 0.0, [Rect2(-59, 106, 14, 13)])
	_feld(w, -98, -7, -92, 33, 0.0, muehle)
	_feld(w, -98, -7, -44, -4.5, 0.0, muehle)
	_feld(w, 76.5, 82, 98, 108, 0.0, [Rect2(86.5, 98.5, 3, 3), Rect2(86, 90, 4, 4)])
	_feld(w, 42, 101, 64, 126, 0.0, [Rect2(54, 108, 5, 5)])
	_feld(w, 76.5, -7, 98, 6, 0.0, [Rect2(76, 1, 4, 4)])
	_feld(w, -38, 103.5, -28, 125, 0.0, [Rect2(-35, 108, 8, 5), Rect2(-36, 120, 6, 4), Rect2(-32, 116, 4, 4)])
	_feld(w, 27, 112, 38, 126, 0.0)
	# Stoppeln, dürres Gras, Büsche und Steine überall sonst
	var wege = [Rect2(-3, -9, 6, 50), Rect2(-3, 101, 6, 28), Rect2(-86, 45, 17, 15), Rect2(65, -9, 10, 138)]
	w.vegetation("stoppel", -39, -8, 27, 37, 0.0, 420, wege, 0.7, 1.2, 5)
	w.vegetation("feld_rain", -39, -8, 27, 37, 0.0, 160, wege)
	w.vegetation("weizen_brand", -38, 103, 38, 126, 0.0, 170, wege, 0.6, 1.0, 4)
	w.vegetation("stoppel", -38, 103, 38, 126, 0.0, 300, wege, 0.7, 1.2, 5)
	w.vegetation("feld_rain", -38, 47, 26, 89, 2.5, 420, [Rect2(-3, 46, 6, 44)])
	w.vegetation("stoppel", -38, 62, 26, 89, 2.5, 180, [Rect2(-3, 46, 6, 44)])
	w.vegetation("stoppel", -98, -7, -42, 126, 0.0, 700, wege, 0.7, 1.2, 5)
	w.vegetation("feld_rain", -98, -7, -42, 126, 0.0, 420, wege)
	w.vegetation("feld_rain", 41, -8, 64, 127, 0.0, 280, wege)
	w.vegetation("feld_rain", 75.5, -8, 99, 127, 0.0, 280, wege)
	w.vegetation("stoppel", 41, -8, 99, 127, 0.0, 380, wege, 0.7, 1.2, 5)
	Biome.edge(w, "feld_rain", 28.6, 11, 39, 90, 0.0, 120, 1.8)
	Biome.edge(w, "feld_rain", -40, -9, 40, 129, 0.0, 200, 1.6, wege)
	# dürre Büsche als Wegbegleiter und verkohlte Einzelbäume als Landmarken
	for p in [Vector3(-8, 0, -6), Vector3(12, 0, 3), Vector3(-22, 0, 4), Vector3(25, 0, 12), Vector3(-30, 0, 40), Vector3(6, 0, 8)]:
		w.plant("v_feld_busch%d" % (1 + absi(int(p.x)) % 3), p, w.rf(0.9, 1.4))
	for k in [[-19.0, 0.0, 12.0, 1.5], [23.0, 0.0, 26.0, 1.25], [-31.0, 2.5, 72.0, 1.35], [23.0, 2.5, 54.0, 1.2], [-78.0, 0.0, 64.0, 1.7], [59.0, 0.0, 26.0, 1.35]]:
		w.plant("v_feld_baum%d" % (1 + absi(int(k[0])) % 4), Vector3(k[0], k[1], k[2]), k[3], -100.0, 0.4 * k[3])
