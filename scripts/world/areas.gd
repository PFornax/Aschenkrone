class_name Areas


static func build(area: String) -> World:
	var w = World.new(area)
	match area:
		"friedhof": Areas0.friedhof(w)
		"hub": _hub(w)
		"vorstadt": _vorstadt(w)
		"mond": _mond(w)
		"sturm": _sturm(w)
		"gruft": Areas2.gruft(w)
		"felder": Felder.build(w)
		"kluft": Areas5.kluft(w)
		"wald": Areas3.wald(w)
		"gipfel": Areas3.gipfel(w)
		"riss": Areas4.riss(w)
	_notes(w, area)
	_weapon_chests(w, area)
	_ways(w, area)
	Geheim.add(w)
	Biome.decorate(w)
	w.rails()
	w.optimize()
	return w

const NAMES: = {"friedhof": "Das Gräberfeld der Wache", "hub": "Der Aschenhort", "vorstadt": "Die Gefallene Vorstadt", "mond": "Der Mondscheingarten", "sturm": "Die Sturmfeste", "gruft": "Die Weinende Gruft", "felder": "Die Hundert-Tage-Felder", "wald": "Der Flüsterwald", "gipfel": "Der Sonnensteig", "kluft": "Die Schattenkluft", "riss": "Das Land hinter dem Gewitter"}
const MUSIC: = {"friedhof": "area1", "hub": "hub", "vorstadt": "area1", "mond": "area2", "sturm": "area3", "gruft": "area4", "felder": "area5", "kluft": "area3", "wald": "area6", "gipfel": "area7", "riss": "area3"}

# Lesbare Fundstücke in den alten Gebieten, jeweils neben einem Glutmal
const NOTE_SPOTS: = {
	"vorstadt": [["v1", "v_brucke"], ["v2", "v_tor"]],
	"mond": [["m1", "m_pforte"], ["m2", "m_dom"]],
	"sturm": [["s1", "s_thron"], ["s2", "s_wall"]],
}

# Direkte Wege zwischen den Gebieten
static func _ways(w: World, area: String):
	match area:
		"vorstadt":
			w.arena_passage("glocke", "Die Weinende Gruft", "gruft", "g_start", "v_tief")
			w.passage("boss_glocke", Vector3(-51.4, 0, 90), PI / 2, "Der Flüsterwald", "wald", "w_start", "v_markt")
		"gruft":
			w.arena_passage("mutter", "Der Mondscheingarten", "mond", "m_start", "g_tief")
		"mond":
			w.arena_passage("frost", "Aschenhort", "hub", "start", "m_tief")
			w.passage("boss_frost", Vector3(53, 5, 146.5), PI, "Der Sonnensteig", "gipfel", "p_start", "m_sterne")
		"wald":
			w.arena_passage("klinge", "Der Riss im Himmel", "riss", "r_start", "w_riss", "boss_geist")
		"felder":
			w.arena_passage("prinz", "Die Sturmfeste", "sturm", "s_start", "f_tief")

# Waffentruhen: je Gebiet eine Waffe fuer jede Klasse, in Sichtweite eines Glutmals
const WEAPON_CHESTS: = {
	"vorstadt": [["cleaver", Vector3(-5.2, 0.00, -4.9), 0.19], ["needle", Vector3(-8.6, 0.00, 92.0), -0.07]],
	"mond": [["moonsickle", Vector3(2.1, 0.00, 5.7), 2.81], ["starstaff", Vector3(-11.9, 0.00, 113.7), 2.81], ["scythe", Vector3(-16.0, 0.00, 107.6), 1.50]],
	"gruft": [["gravesword", Vector3(1.6, 0.00, 6.7), 2.81], ["bonemaul", Vector3(-1.2, 0.00, 136.0), -0.59]],
	"felder": [["sunblade", Vector3(2.6, 0.00, 6.7), 2.81], ["lanternstaff", Vector3(-10.5, 2.50, 89.9), 2.29]],
	"sturm": [["stormspear", Vector3(-9.7, 0.00, -0.9), 1.24], ["featherblade", Vector3(36.1, 12.00, 101.5), 0.72], ["thunderhammer", Vector3(-16.9, 12.00, 105.7), 2.81], ["stormscepter", Vector3(-17.6, 12.00, 94.6), 0.46]],
	"wald": [["rootsword", Vector3(3.1, 0.00, 7.7), 2.81], ["censer", Vector3(0.5, 0.00, 5.9), 2.29], ["treeclub", Vector3(-52.0, 0.06, 100.6), 1.50], ["antlerstaff", Vector3(-45.6, 0.06, 95.0), -0.07]],
	"gipfel": [["sunlance", Vector3(3.1, 0.00, 7.7), 2.81], ["sundagger", Vector3(0.5, 0.00, 5.9), 2.29], ["sunmaul", Vector3(14.1, 12.00, 97.7), 2.81], ["sunstaff", Vector3(11.5, 12.00, 95.9), 2.29]],
}

static func _weapon_chests(w: World, area: String):
	for e in WEAPON_CHESTS.get(area, []):
		w.chest("waffe_" + e[0], e[1], e[2], "weapon", e[0], G.WEAPONS[e[0]].name)

static func _notes(w: World, area: String):
	for e in NOTE_SPOTS.get(area, []):
		if w.bonfire_nodes.has(e[1]):
			w.note(e[0], w.bonfire_nodes[e[1]].pos + Vector3(2.2, 0, 0.6))


static func _hub(w: World):
	w.environment({"top": Color(0.06, 0.07, 0.13), "hor": Color(0.66, 0.42, 0.24), "amb": Color(0.54, 0.47, 0.42), "amb_e": 0.95, "sat": 1.05,
		"sun": Color(1.0, 0.68, 0.45), "sun_e": 1.25, "sun_rot": Vector3(-0.42, 2.3, 0), "fog": Color(0.26, 0.18, 0.15), "fog_d": 0.004, "vol_d": 0.008})
	w.kill_y = -20
	# Boden: Platz und Viertel, Aussparungen für See (Südwest) und Gruftabstieg (Südost)
	w.floor_(-24, -38, 32, 54, 0.0, "cobble", 1.5)
	w.floor_(40, -38, 48, 54, 0.0, "cobble", 1.5)
	w.floor_(32, -26, 40, 54, 0.0, "cobble", 1.5)
	w.floor_(32, -38, 40, -36, 0.0, "cobble", 1.5)
	w.floor_(-48, -6, -24, 54, 0.0, "cobble", 1.5)
	w.cliff(-24, -38, 32, 54, -0.6)
	w.cliff(-48, -6, -24, 54, -0.6)
	w.cliff(40, -38, 48, 54, -0.6)
	# Äußere Mauern
	w.side(true, -38, -24, 48, [], 6.0, "brick", 0.0, 1.0)
	w.side(false, 48, -38, 54, [], 6.0, "brick", 0.0, 1.0)
	w.side(true, 54, -48, 48, [], 6.0, "brick", 0.0, 1.0)
	w.side(false, -48, -6, 54, [], 6.0, "brick", 0.0, 1.0)
	for x in range(-44, 48, 11):
		w.prop("buttress", Vector3(x, 0, 53.2), PI, Vector3(1.0, 0.8, 1.0))
		if x > -20 and abs(x) > 6 and (x < 30 or x > 42):
			w.prop("buttress", Vector3(x, 0, -37.2), 0.0, Vector3(1.0, 0.8, 1.0))
	for z in range(-28, 50, 13):
		w.prop("buttress", Vector3(47.2, 0, z), -PI / 2, Vector3(1.0, 0.8, 1.0))

	# ---- Platz um das große Feuer
	w.bonfire("hub_fire", Vector3(0, 0, 0), "Aschenhort")
	for i in 28:
		var a = i * TAU / 28
		if i % 7 == 0:
			continue
		var p = Vector3(sin(a) * 4.6, 0, cos(a) * 4.6)
		w.deco_box(p + Vector3(0, 0.12, 0), Vector3(0.85, 0.24, 0.45), "stone", Vector3(0, a, 0))
	for i in 56:
		var a = i * TAU / 56
		w.deco_box(Vector3(sin(a) * 9.5, 0.015, cos(a) * 9.5), Vector3(1.0, 0.04, 0.55), "stone_dark", Vector3(0, a, 0))
	for i in 8:
		var a = i * TAU / 8 + TAU / 16
		var p = Vector3(sin(a) * 11.5, 0, cos(a) * 11.5)
		w.prop("pillar" if i % 3 != 1 else "pillar_broken", p, 0.0, Vector3.ONE * 0.9, true)
		if i % 2 == 0:
			w.brazier(Vector3(sin(a) * 8.2, 0, cos(a) * 8.2))
		else:
			w.hw("bench", Vector3(sin(a) * 8.0, 0, cos(a) * 8.0), a + PI, 0.9, 0.7)
	for i in 14:
		w.dungeon("candle_triple", Vector3(sin(i * 2.4) * (2.2 + i % 3 * 0.35), 0, cos(i * 2.4) * (2.2 + i % 3 * 0.35)), i, 0.4)
	w.spawn("start", Vector3(0, 0.1, 4), PI)
	w.blocker(Vector3(-47.8, 8.0, 14), Vector3(0.4, 5.0, 10.0))

	# ---- Kapelle (Norden): Mauern, Fassade, Dachstuhl, halbes Dach
	_church(w)
	for x in [-9.0, 9.0]:
		for z in [25.0, 32.0, 39.0, 46.0]:
			w.prop("pillar_tall", Vector3(x, 0, z), 0.0, Vector3(0.85, 0.82, 0.85), true)
	for z in [24.0, 27.5, 31.0, 34.5, 38.0]:
		for x in [-5.0, 5.0]:
			w.hw("bench", Vector3(x + w.rf(-0.4, 0.4), 0, z), w.rf(-0.12, 0.12), 1.0, 0.8)
	w.floor_(-8, 44, 8, 52, 0.45, "stone", 0.45)
	w.stairs(Vector3(0, 0, 42.2), Vector3(0, 0.45, 44), 10.0)
	w.prop("statue_angel", Vector3(0, 0.45, 50), PI, Vector3.ONE * 1.6, true)
	w.prop("altar_blood", Vector3(0, 0.45, 46.5), 0.0, Vector3.ONE, true, {"ember": "gold"})
	for x in [-4.0, -2.5, 2.5, 4.0]:
		w.dungeon("candle_triple", Vector3(x, 0.45, 47.5), x, 0.8)
	w.glow(Vector3(0, 3.0, 46), Color(1.0, 0.66, 0.34), 2.0, 13.0)
	w.prop("chandelier", Vector3(0, 7.1, 32), 0.0, Vector3.ONE * 1.4)
	w.deco_box(Vector3(0, 8.95, 32), Vector3(0.08, 1.0, 0.08), "iron")
	w.glow(Vector3(0, 6.2, 32), Color(1.0, 0.6, 0.3), 1.6, 13.0)
	for z in [28.5, 42.5]:
		for s in [-1.0, 1.0]:
			w.banner(Vector3(s * 13.4, 6.2, z), -s * PI / 2, "banner_blue", 1.4)
	w.litter(-12, 20, 12, 41, 0, 40, "stone", [Rect2(-2, 18, 4, 30)])
	w.litter(-13, 40, -9, 52, 0, 8, "wood")

	# ---- Schmiedeviertel (Westen)
	w.house(-47, 24, -38, 34, 6.0, 0, "brick_dark")
	w.house(-47, 36, -40, 46, 7.5)
	for x in [-42.0, -33.0]:
		for z in [-1.0, 9.0]:
			w.deco_box(Vector3(x, 1.8, z), Vector3(0.35, 3.6, 0.35), "wood")
			w.cylinder_col(Vector3(x, 0, z), 0.3, 3.0)
	for i in 10:
		w.deco_box(Vector3(-41.5 + i * 0.95, 3.85 - abs(i - 4.5) * 0.02, 4), Vector3(0.9, 0.14, 11.4), "wood", Vector3(0, 0, -0.09))
	w.box(Vector3(-41, 0.8, -1), Vector3(2.4, 1.6, 2.0), "brick_dark")
	Fx.fire(w.deco, Vector3(-41, 1.75, -1), 1.4, Color(1.0, 0.45, 0.1), true)
	w.deco_box(Vector3(-41.6, 3.4, -1.5), Vector3(1.0, 3.6, 1.0), "brick_dark")
	w.prop("anvil", Vector3(-36.8, 0, 2.6), PI / 2, Vector3.ONE, true)
	w.prop("anvil", Vector3(-39.5, 0, 9.0), 0.3, Vector3.ONE * 0.8, true)
	w.dungeon("keg", Vector3(-40.5, 0, 2), 0, 0.7, 0.5)
	w.dungeon("sword_shield_broken", Vector3(-41, 0, 9.5), 1.0, 0.9)
	w.dungeon("barrel_large", Vector3(-43.5, 0, 6), 0, 0.7, 0.55)
	for i in 6:
		w.prop(["w_longsword", "w_spear", "w_axe", "w_greatsword", "w_maul", "w_claymore"][i], Vector3(-43.6, 1.0, -0.5 + i * 0.9), PI / 2)
	w.deco_box(Vector3(-43.7, 1.0, 1.8), Vector3(0.2, 0.2, 6.0), "wood")
	w.lantern(Vector3(-32, 0, 11))
	_workbench(w, Vector3(-37.4, 0, 6.0), PI / 2)
	w.edge_dress(-47.5, -5.5, -30, 22, 0, 3.5, ["barrel_large", "crates_stacked", "box_large", "keg"], [Rect2(-48, 8, 20, 12), Rect2(-44, -4, 14, 16)])
	w.ruin(Vector3(-24, 0, 26), 9, 8)
	w.litter(-46, -4, -28, 20, 0, 30, "stone")

	# ---- Markt und Schenke (Osten)
	w.stall(Vector3(34.5, 0, -2.5), 0.0, "cloth_red")
	w.stall(Vector3(41, 0, -2), 0.0, "cloth_blue")
	w.stall(Vector3(26, 0, 0), -0.4, "leather")
	w.house(38, 24, 47, 36, 7.0)
	w.house(30, 28, 36, 36, 5.0, 0, "brick_dark")
	for p in [Vector3(29, 0, 20), Vector3(36, 0, 21)]:
		w.dungeon("table_long_decorated_A", p, 0.0, 0.6, 0.9)
		for x in [-1.3, 1.3]:
			w.dungeon("stool", p + Vector3(x, 0, 1.0), 0, 0.7)
			w.dungeon("chair", p + Vector3(x, 0, -1.1), 0, 0.6)
		w.glow(p + Vector3(0, 2.2, 0), Color(1.0, 0.62, 0.3), 1.0, 6.0)
	for i in 4:
		w.dungeon("keg", Vector3(33 + i * 1.3, 0, 26.8), 0, 0.7, 0.5)
	w.prop("fountain", Vector3(22, 0, 12), 0.0, Vector3.ONE * 0.8, true)
	w.prop("cart_burnt", Vector3(21, 0, -7), 0.7, Vector3.ONE * 0.8, true)
	w.lantern(Vector3(25, 0, 17))
	w.lantern(Vector3(43, 0, 4))
	w.edge_dress(24, -8, 47, 26, 0, 4.0, ["barrel_large", "crates_stacked", "box_large", "barrel_small_stack", "trunk_medium_A"], [Rect2(40, 4, 8, 10), Rect2(25, -5, 20, 6)])
	# Wäscheleinen und Wimpel
	for k in [[Vector3(17, 4.2, 16), Vector3(31, 5.0, 26)], [Vector3(-17, 4.2, 12), Vector3(-33, 4.0, 20)], [Vector3(17, 4.5, 4), Vector3(38, 4.0, 24)]]:
		var d: Vector3 = k[1] - k[0]
		for i in 11:
			var p: Vector3 = k[0] + d * ((i + 0.5) / 11.0) + Vector3(0, -sin((i + 0.5) / 11.0 * PI) * 0.6, 0)
			var f = w.deco_box(p, Vector3(0.34, 0.45, 0.02), "wood", Vector3(0, atan2(d.x, d.z) + PI / 2, w.rf(-0.2, 0.2)))
			f.get_child(0).material_override = Lib.named(["cloth_red", "cloth", "cloth_blue"][i % 3])

	# ---- Friedhof (Südost)
	for x in range(19, 47, 3):
		for z in [-22.0, -18.0, -12.0]:
			if (x > 30 and x < 42 and z < -21) or w.rf(0, 1) < 0.25:
				continue
			w.hw(["grave_A", "grave_B", "gravestone", "grave_A_destroyed", "gravemarker_A", "gravemarker_B"][w.seed_rng.randi() % 6], Vector3(x + w.rf(-0.5, 0.5), 0, z + w.rf(-0.5, 0.5)), w.rf(-0.2, 0.2), w.rf(0.85, 1.1), 0.4)
	for x in range(17, 30, 4):
		w.hw("fence" if x != 21 else "fence_broken", Vector3(x, 0, -8.5), 0.0, 1.0)
		w.blocker(Vector3(x, 0.6, -8.5), Vector3(3.6, 1.2, 0.25))
	w.hw("crypt", Vector3(23, 0, -31), 0.0, 1.1, 2.6)
	w.hw("shrine_candles", Vector3(44, 0, -14), -PI / 2, 1.0, 0.8)
	w.hw("tree_dead_large", Vector3(17, 0, -29), 1.0, 1.2, 0.5)
	w.hw("tree_dead_medium", Vector3(45, 0, -20), 2.0, 1.3, 0.4)
	w.hw("lantern_standing", Vector3(29, 0, -15), 0.0, 1.2, 0.3)
	w.glow(Vector3(29, 1.6, -15), Color(1.0, 0.65, 0.3), 1.2, 7.0)
	w.litter(16, -30, 30, -10, 0, 50, "grass")
	w.litter(42, -34, 47, -10, 0, 20, "grass")

	# ---- See mit Aussicht (Südwest)
	w.water(-120, -120, -24.2, -6.2, -3.2)
	w.box(Vector3(-24, -3, -22), Vector3(0.8, 6, 32), "rock_dark", Vector3.ZERO, false)
	w.box(Vector3(-36, -3, -6), Vector3(24, 6, 0.8), "rock_dark", Vector3.ZERO, false)
	w.balustrade(Vector3(-24, 0, -38), Vector3(-24, 0, -24.2))
	w.balustrade(Vector3(-24, 0, -19.8), Vector3(-24, 0, -6))
	w.balustrade(Vector3(-48, 0, -6), Vector3(-24, 0, -6))
	# Brücke zur Insel mit der Gartentür
	w.floor_(-36, -24, -24, -20, 0.0, "cobble", 0.6)
	for x in [-33.0, -28.0]:
		w.box(Vector3(x, -2.3, -22), Vector3(1.4, 3.6, 3.4), "brick_blue", Vector3.ZERO, false)
	w.balustrade(Vector3(-36, 0, -24.1), Vector3(-24, 0, -24.1))
	w.balustrade(Vector3(-36, 0, -19.9), Vector3(-24, 0, -19.9))
	w.floor_(-46, -30, -36, -14, 0.0, "cobble_snow", 0.8)
	w.cliff(-46, -30, -36, -14, -0.3)
	w.balustrade(Vector3(-46, 0, -30), Vector3(-36, 0, -30))
	w.balustrade(Vector3(-46, 0, -14), Vector3(-36, 0, -14))
	w.balustrade(Vector3(-36, 0, -30), Vector3(-36, 0, -24.2))
	w.balustrade(Vector3(-36, 0, -19.8), Vector3(-36, 0, -14))
	w.balustrade(Vector3(-46, 0, -30), Vector3(-46, 0, -14))
	for z in [-26.0, -18.0]:
		w.lantern(Vector3(-43.5, 0, z), Color(0.6, 0.75, 1.0), 2.0)
		w.nature("TwistedTree_1", Vector3(-44.5, 0, z + sign(z + 22) * 2.0), 0.6, -100.0, 0.4)
	for x in [-34.0, -26.0]:
		w.lantern(Vector3(x, 0, -23.4), Color(0.6, 0.75, 1.0), 1.2)
	w.moon(Vector3(-190, 70, -130), 16.0, Color(0.8, 0.88, 1.05))
	w.litter(-45, -29, -37, -15, 0, 20, "grass")
	w.hw("bench", Vector3(-30, 0, -4.6), PI, 1.0, 0.8)

	# ---- Die Wege hinaus
	# Vorstadt: großes Stadttor im Süden
	w.portal(Vector3(0, 0, -34), 0.0, "Die Gefallene Vorstadt", "vorstadt", "v_start", [], "city_gate")
	for s in [-1.0, 1.0]:
		w.box(Vector3(s * 5.6, 5.0, -35.5), Vector3(4.0, 10.0, 5.0), "brick")
		for k in 3:
			w.deco_box(Vector3(s * 5.6 - 1.4 + k * 1.4, 10.4, -33.4), Vector3(0.8, 0.9, 0.8), "brick")
		w.banner(Vector3(s * 5.6, 6.5, -32.8), 0.0, "banner_patternA_red", 1.6)
		w.brazier(Vector3(s * 4.6, 0, -30))
	w.box(Vector3(0, 8.6, -35), Vector3(7.4, 3.0, 2.0), "brick", Vector3.ZERO, false)
	w.statue_pair("statue_knight", Vector3(0, 0, -27), 6.5)
	# Gruft: Treppe hinab
	w.stairs(Vector3(36, -4, -33), Vector3(36, 0, -26), 8.0)
	w.floor_(32, -36, 40, -33, -4.0, "cobble", 1.0)
	for x in [31.6, 40.4]:
		w.box(Vector3(x, -2.4, -31), Vector3(0.8, 4.8, 10.0), "brick_dark")
		w.balustrade(Vector3(x, 0, -36), Vector3(x, 0, -26))
	w.box(Vector3(36, -2.4, -36.4), Vector3(9.6, 4.8, 0.8), "brick_dark")
	w.balustrade(Vector3(31.6, 0, -36.6), Vector3(40.4, 0, -36.6))
	w.portal(Vector3(36, -4, -35), 0.0, "Die Weinende Gruft", "gruft", "g_start", ["boss_glocke", "way_gruft"], "crypt_arch")
	for x in [33.0, 39.0]:
		w.hw("skull_candle", Vector3(x, -4, -34), 0.0, 1.2)
		w.hw("post_lantern", Vector3(x + sign(x - 36) * 0.9, 0, -25), PI / 2, 1.0, 0.25)
	w.glow(Vector3(36, -2, -33), Color(0.45, 0.8, 0.65), 1.6, 8.0)
	# Mondgarten: Tür auf der Insel
	w.portal(Vector3(-44, 0, -22), PI / 2, "Der Mondscheingarten", "mond", "m_start", (["boss_glocke"] if G.flag("boss_frost") else ["boss_mutter"]) + ["way_mond"], "arch")
	w.prop("statue_angel", Vector3(-45.3, 4.8, -22), PI / 2, Vector3.ONE * 0.6)
	w.glow(Vector3(-42, 3, -22), Color(0.6, 0.75, 1.0), 1.8, 10.0)
	# Felder: verbrannte Straße nach Osten
	w.portal(Vector3(46, 0, 9), -PI / 2, "Die Hundert-Tage-Felder", "felder", "f_start", ["boss_frost"], "")
	for z in [5.6, 12.4]:
		w.box(Vector3(46.6, 2.5, z), Vector3(1.2, 5.0, 1.2), "wood")
		for x in [37.0, 41.0]:
			w.prop("burnt_beam", Vector3(x, 0, z + sign(z - 9) * 1.2), x, Vector3.ONE * 0.8, true)
	w.deco_box(Vector3(46.6, 5.2, 9), Vector3(0.8, 0.6, 8.6), "wood")
	w.prop("scarecrow", Vector3(43, 0, 15.5), -PI / 2)
	for i in 30:
		w.prop("dead_wheat", Vector3(w.rf(37, 46), 0, w.rf(13, 18) if i % 2 == 0 else w.rf(1.5, 4.5)), w.rf(0, TAU))
	w.deco_box(Vector3(40, 0.012, 9), Vector3(14, 0.03, 5.0), "gravel")
	w.brazier(Vector3(44, 0, 13.5), Color(1.0, 0.3, 0.05))
	# Sturmfeste: langer Aufstieg und Aufzug im Westen
	w.stairs(Vector3(-30, 0, 14), Vector3(-42, 6, 14), 5.0)
	w.floor_(-47.5, 10, -42, 18, 6.0, "wood", 0.5)
	w.box(Vector3(-44.8, 2.75, 14), Vector3(5.0, 5.5, 7.0), "brick_dark")
	w.balustrade(Vector3(-42, 6, 10), Vector3(-47.5, 6, 10))
	w.balustrade(Vector3(-42, 6, 18), Vector3(-47.5, 6, 18))
	for z in [11.7, 16.3]:
		w.rail(Vector3(-30, 0, z + sign(z - 14) * 0.2), Vector3(-42, 6, z + sign(z - 14) * 0.2))
		w.box(Vector3(-47, 9.5, z), Vector3(0.4, 7.0, 0.4), "wood")
		w.deco_box(Vector3(-46.2, 16.0, z), Vector3(0.08, 7.0, 0.08), "iron")
	w.deco_box(Vector3(-46.4, 13.0, 14), Vector3(1.6, 0.5, 5.4), "wood")
	w.portal(Vector3(-46.6, 6, 14), PI / 2, "Die Sturmfeste", "sturm", "s_start", (["boss_frost"] if G.flag("boss_koenig") else ["boss_prinz"]) + ["way_sturm"], "")
	w.lantern(Vector3(-43, 6, 17), Color(0.7, 0.8, 1.0), 1.6)
	# Schattenkluft: kalte Pforte in der Südmauer, westlich des Vorstadt-Tores
	w.portal(Vector3(-16.5, 0, -37.0), 0.0, "Die Schattenkluft", "kluft", "k_start", ["boss_prinz"], "crypt_arch")
	for s in [-1.0, 1.0]:
		w.prop("pillar_tall", Vector3(-16.5 + s * 3.4, 0, -36.2), 0.0, Vector3(0.85, 0.8, 0.85), true)
		w.brazier(Vector3(-16.5 + s * 2.7, 0, -34.4), Color(0.6, 0.75, 1.0))
		w.hw("skull_candle", Vector3(-16.5 + s * 3.4, 0, -34.2), s * 0.3, 1.2)
	w.prop("skull_pile", Vector3(-20.2, 0, -36.2), 0.4, Vector3.ONE * 0.9)
	w.prop("rubble_pile", Vector3(-13.0, 0, -36.4), 1.2, Vector3.ONE * 0.8)
	w.glow(Vector3(-16.5, 3.0, -35.4), Color(0.5, 0.68, 1.0), 1.8, 11.0)
	# Flüsterwald: Pfad unter toten Bäumen (Nordost)
	w.floor_(30, 40, 46, 53, 0.02, "ground", 0.2)
	w.portal(Vector3(37, 0, 51), PI, "Der Flüsterwald", "wald", "w_start", ["boss_glocke", "way_wald"], "")
	for s in [-1.0, 1.0]:
		w.trunk(Vector3(37 + s * 2.8, 0, 51.5), 0.75, 6.5, true)
		w.root_(Vector3(37 + s * 2.8, 5.6, 51.5), Vector3(37 - s * 0.6, 6.8, 51.3), 0.3)
		for k in 4:
			var x = 37 + s * (4.5 + (k % 2) * 2.2)
			var z = 51.0 - k * 3.0
			w.nature("Pine_%d" % [1, 3, 5][k % 3], Vector3(x, 0, z), w.rf(0.8, 1.2), -100.0, 0.45)
	w.litter(29, 38, 46, 53, 0.02, 90, "grass", [Rect2(34.5, 36, 5, 20)])
	w.glow(Vector3(37, 3, 49), Color(0.55, 0.9, 0.55), 1.3, 9.0)
	# Sonnensteig: Pilgertreppe (Nordwest)
	w.stairs(Vector3(-34, 0, 34), Vector3(-34, 5, 45), 6.0)
	w.floor_(-40, 45, -28, 53.5, 5.0, "rock", 0.6)
	w.box(Vector3(-34, 2.2, 49.4), Vector3(11.6, 4.4, 8.4), "rock_dark")
	w.balustrade(Vector3(-40, 5, 45), Vector3(-37, 5, 45))
	w.balustrade(Vector3(-31, 5, 45), Vector3(-28, 5, 45))
	w.balustrade(Vector3(-40, 5, 45), Vector3(-40, 5, 53.5))
	w.balustrade(Vector3(-28, 5, 45), Vector3(-28, 5, 53.5))
	w.rail(Vector3(-37.2, 0, 34), Vector3(-37.2, 5, 45))
	w.rail(Vector3(-30.8, 0, 34), Vector3(-30.8, 5, 45))
	w.portal(Vector3(-34, 5, 52), PI, "Der Sonnensteig", "gipfel", "p_start", ["boss_frost", "way_gipfel"], "")
	for s in [-1.0, 1.0]:
		w.box(Vector3(-34 + s * 2.4, 7.6, 52), Vector3(0.5, 5.2, 0.5), "wood")
		for k in 5:
			var f = w.deco_box(Vector3(-34 + s * (2.6 - k * 0.45), 9.4 - sin(k / 5.0 * PI) * 0.4, 50), Vector3(0.35, 0.5, 0.02), "wood")
			f.get_child(0).material_override = Lib.named(["cloth_red", "cloth_white", "cloth_blue"][k % 3])
	w.deco_box(Vector3(-34, 10.2, 52), Vector3(6.6, 0.45, 0.8), "wood")
	w.glow(Vector3(-34, 8.5, 50), Color(1.0, 0.82, 0.5), 2.0, 10.0)

	# ---- Bewohner
	w.npc("hueterin", Vector3(3.6, 0, 2.0), -2.2)
	w.npc("schmied", Vector3(-36.0, 0, 4.4), PI / 2)
	w.npc("kraemer", Vector3(34.5, 0, -3.6), 0.0)
	w.npc("lenz", Vector3(30.5, 0, 17.8), PI)
	if G.flag("npc_mira"):
		w.npc("mira", Vector3(40, 0, -5.5), -0.6)
	if G.flag("npc_gawen"):
		w.npc("gawen", Vector3(-27, 0, -3.6), 2.6)
	if G.flag("npc_morwen"):
		w.npc("morwen", Vector3(27, 0, -26), 0.4)
	if G.flag("npc_orin"):
		w.npc("orin", Vector3(-35, 0, -2.5), PI / 2)

	# ---- Gras, Schutt, Kulisse
	w.litter(-22, -36, -10, -10, 0, 70, "grass")
	w.litter(10, 40, 26, 52, 0, 50, "grass")
	w.litter(-22, 38, -16, 52, 0, 30, "grass")
	w.litter(-20, -34, 14, -14, 0, 50, "stone", [Rect2(-4, -36, 8, 30)])
	for p in [Vector3(-19, 0, -30), Vector3(-18, 0, 18), Vector3(18, 0, 40), Vector3(-19, 0, 45), Vector3(16, 0, -18)]:
		w.nature("DeadTree_%d" % (1 + int(abs(p.x + p.z)) % 4), p, w.rf(0.9, 1.3), -100.0, 0.5)
	w.ruin(Vector3(-15, 0, -24), 8, 9)
	w.ruin(Vector3(20, 0, 30), 8, 7, "brick")
	w.prop("fountain", Vector3(-20, 0, 2), 0.0, Vector3.ONE * 0.9, true)
	w.prop("statue_knight", Vector3(-20, 1.0, 2), PI / 2, Vector3.ONE * 0.8)
	for z in [-20.0, -8.0]:
		for x in [-4.6, 4.6]:
			w.lantern(Vector3(x, 0, z), Color(1.0, 0.64, 0.3), 1.6)
	w.prop("cathedral", Vector3(-10, -12, 105), 3.0, Vector3.ONE * 1.3)
	w.prop("spire_big", Vector3(72, -14, 40), 0.0, Vector3.ONE * 1.8)
	w.prop("spire_big", Vector3(-78, -16, 20), 0.6, Vector3.ONE * 2.2)
	w.prop("spire_small", Vector3(58, -6, -55), 0.0, Vector3.ONE * 2.2)
	w.vista(Vector3(0, 0, 8), 115.0, 150.0, -22.0, "rock_dark", "rock_dark", 40, 28.0)
	w.cloud_sea(Vector3(0, 0, 8), -15.0, Color(0.34, 0.22, 0.18, 0.7), Color(0.17, 0.11, 0.1), 60.0, 380)
	w.make_weather("ember")

# Die Kapelle: Seitenschiffwände mit Glasfenstern und Seitentüren, Giebelfassade, Dach über dem Chor
static func _church(w: World):
	const H := 9.0
	const M := "brick"
	for sx in [-1.0, 1.0]:
		var x = sx * 14.0
		w.side(false, x, 20.0, 52.0, [[34.0, 39.0]], H, M, 0.0, 1.0)
		w.box(Vector3(x, (4.4 + H) / 2.0, 36.5), Vector3(1.0, H - 4.4, 5.0), M, Vector3.ZERO, false)
		w.deco_box(Vector3(x, 4.5, 36.5), Vector3(1.3, 0.4, 5.4), "stone")
		for z in [23.0, 29.0, 44.0, 49.0]:
			for face in [-0.56, 0.56]:
				var g = w.deco_box(Vector3(x + face, 4.6, z), Vector3(0.06, 3.6, 1.5), "iron")
				g.get_child(0).material_override = Lib.emat("church_glass", Color(0.9, 0.5, 0.18), 0.9)
				for k in [-1, 0, 1]:
					w.deco_box(Vector3(x + face * 1.08, 4.6, z + k * 0.75), Vector3(0.08, 3.8, 0.1), "stone")
				for h in [2.75, 4.6, 6.45]:
					w.deco_box(Vector3(x + face * 1.08, h, z), Vector3(0.1, 0.16, 1.75), "stone")
		for z in [21.0, 26.0, 32.0, 41.0, 46.5, 51.5]:
			w.prop("buttress", Vector3(x + sx * 1.1, 0, z), -PI / 2 * sx, Vector3(1.0, 1.1, 1.0))
	# Südfassade mit großem Portal
	w.side(true, 20.0, -14.0, 14.0, [[-3.5, 3.5]], H, M, 0.0, 1.0)
	w.box(Vector3(0, (5.6 + H) / 2.0, 20.0), Vector3(7.0, H - 5.6, 1.0), M, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		w.deco_box(Vector3(sx * 3.8, 2.9, 19.6), Vector3(0.7, 5.8, 0.5), "stone")
		w.deco_box(Vector3(sx * 1.9, 6.0, 19.6), Vector3(4.2, 0.45, 0.5), "stone")
	# Fassadenfenster und Rosette über dem Portal
	for face in [19.44, 20.56]:
		for x in [-9.0, 9.0]:
			var g = w.deco_box(Vector3(x, 4.4, face), Vector3(1.8, 3.8, 0.06), "iron")
			g.get_child(0).material_override = Lib.emat("church_glass", Color(0.9, 0.5, 0.18), 0.9)
			for k in [-1, 0, 1]:
				w.deco_box(Vector3(x + k * 0.9, 4.4, face + signf(face - 20.0) * 0.06), Vector3(0.12, 4.0, 0.08), "stone")
			for h in [2.45, 4.4, 6.35]:
				w.deco_box(Vector3(x, h, face + signf(face - 20.0) * 0.06), Vector3(2.1, 0.18, 0.1), "stone")
	var rose_s = w.deco_box(Vector3(0, 8.3, 19.35), Vector3(2.0, 2.0, 0.08), "iron", Vector3(0, 0, PI / 4))
	rose_s.get_child(0).material_override = Lib.emat("church_glass", Color(0.9, 0.5, 0.18), 0.9)
	for k in 4:
		w.deco_box(Vector3(0, 8.3, 19.28), Vector3(0.14, 2.8, 0.1), "stone", Vector3(0, 0, k * PI / 4))
	for sx in [-1.0, 1.0]:
		w.torch(Vector3(sx * 4.6, 3.0, 19.2))
	# Nordwand mit Rosettenfenster
	for z in [51.6]:
		var rose = w.deco_box(Vector3(0, 6.6, z), Vector3(3.6, 3.6, 0.08), "iron", Vector3(0, 0, PI / 4))
		rose.get_child(0).material_override = Lib.emat("church_glass", Color(0.9, 0.5, 0.18), 0.9)
		for k in 4:
			w.deco_box(Vector3(0, 6.6, z - 0.08), Vector3(0.16, 4.9, 0.12), "stone", Vector3(0, 0, k * PI / 4))
	w.side(true, 52.0, -14.0, 14.0, [], H, M, 0.0, 1.0)
	# Giebel
	for z in [20.0, 52.0]:
		var gable = MeshInstance3D.new()
		var pm = PrismMesh.new()
		pm.size = Vector3(29.0, 6.0, 0.9)
		gable.mesh = pm
		gable.material_override = Lib.world(M)
		w.deco.add_child(gable)
		gable.position = Vector3(0, H + 3.3, z)
	# Dachstuhl: Zugbalken und Sparren über die ganze Länge
	for z in [21.0, 26.5, 32.0, 37.5, 43.0, 48.5]:
		w.deco_box(Vector3(0, 9.45, z), Vector3(28.6, 0.45, 0.45), "wood")
		w.deco_box(Vector3(0, 12.3, z), Vector3(0.35, 5.8, 0.35), "wood")
		for sx in [-1.0, 1.0]:
			w.deco_box(Vector3(sx * 7.2, 12.35, z), Vector3(15.6, 0.35, 0.3), "wood", Vector3(0, 0, -sx * 0.39))
	w.deco_box(Vector3(0, 15.25, 36.0), Vector3(0.4, 0.4, 32.6), "wood")
	# Ziegeldach nur über der Nordhälfte, der Süden steht offen
	for sx in [-1.0, 1.0]:
		w.deco_box(Vector3(sx * 7.3, 12.6, 45.5), Vector3(15.8, 0.22, 13.4), "roof", Vector3(0, 0, -sx * 0.39))
		w.deco_box(Vector3(sx * 11.0, 11.1, 37.0), Vector3(7.6, 0.2, 3.6), "roof", Vector3(0, 0, -sx * 0.39))


# Werkbank des Schmieds mit Werkzeug und Rohlingen
static func _workbench(w: World, pos: Vector3, yaw: float):
	var b = Basis(Vector3.UP, yaw)
	var add = func(off: Vector3, size: Vector3, mat: String, ry: float = 0.0):
		var n = w.deco_box(pos + b * off, size, "wood", Vector3(0, yaw + ry, 0))
		if mat != "wood":
			n.get_child(0).material_override = Lib.named(mat)
	w.box(pos + Vector3(0, 0.92, 0), Vector3(2.6, 0.14, 1.0), "wood", Vector3(0, yaw, 0))
	for x in [-1.15, 1.15]:
		for z in [-0.38, 0.38]:
			add.call(Vector3(x, 0.43, z), Vector3(0.14, 0.86, 0.14), "wood")
	add.call(Vector3(0, 0.3, 0), Vector3(2.3, 0.07, 0.8), "wood")
	# Hammer, Zange, Feilen, Klingenrohlinge, Barren, Schraubstock
	add.call(Vector3(-0.8, 1.03, 0.05), Vector3(0.5, 0.06, 0.07), "wood", 0.4)
	add.call(Vector3(-0.58, 1.07, -0.05), Vector3(0.14, 0.14, 0.26), "darksteel", 0.4)
	for s in [-0.05, 0.05]:
		add.call(Vector3(-0.15, 1.01, s), Vector3(0.62, 0.03, 0.035), "darksteel", s * 2.4)
	for i in 3:
		add.call(Vector3(0.28 + i * 0.1, 1.01, 0.15), Vector3(0.05, 0.03, 0.4), "darksteel", 0.1 * i)
		add.call(Vector3(0.45, 1.01 + i * 0.001, -0.3 + i * 0.13), Vector3(0.85, 0.025, 0.08), "steel", 0.06 * i)
	for i in 3:
		add.call(Vector3(0.95, 1.04 + (0.09 if i == 2 else 0.0), -0.02 + (i % 2) * 0.16), Vector3(0.28, 0.09, 0.12), "bronze")
	add.call(Vector3(-1.15, 1.1, 0.35), Vector3(0.22, 0.22, 0.18), "darksteel")
	add.call(Vector3(-0.5, 0.45, 0), Vector3(0.5, 0.22, 0.4), "leather")
	add.call(Vector3(0.6, 0.42, 0), Vector3(0.6, 0.16, 0.5), "darksteel")
	# Werkzeugwand
	add.call(Vector3(0, 1.75, -0.62), Vector3(2.4, 0.9, 0.06), "wood")
	for x in [-1.2, 1.2]:
		add.call(Vector3(x, 1.1, -0.62), Vector3(0.1, 2.2, 0.1), "wood")
	for i in 7:
		var x = -0.95 + i * 0.32
		add.call(Vector3(x, 1.75, -0.56), Vector3(0.05, 0.55, 0.04), "darksteel")
		add.call(Vector3(x, 2.02, -0.56), Vector3(0.2 if i % 2 == 0 else 0.1, 0.1, 0.07), "darksteel")


static func _lost(w: World, id: String, pos: Vector3, yaw: float, outfit: Array, anim: String, female: = false, body: = "cloth", override: = {}):
	if G.flag("npc_" + id):
		return
	var r = w.figure(pos, yaw, outfit, anim, override, body, female)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.45)
	l.light_energy = 1.0
	l.omni_range = 4.0
	l.position = pos + Vector3(0, 2.0, 0)
	w.add_child(l)
	var n = Interactable.new("Sprechen", Callable(), 0.6)
	w.add_child(n)
	n.position = pos
	n.action = func():
		G.main.talk(id + "_find", func():
			G.set_flag("npc_" + id)
			G.save_game()
			n.remove_from_group("interact")
			Fx.burst(G.main.fx_root, pos + Vector3(0, 1, 0), Color(1.0, 0.75, 0.35), 60, 2.5, 0.08, 1.4, true, 1.0)
			A.play("bell-2", -6)
			G.main.hud.subtitle("Eine Gestalt kehrt in den Aschenhort zurück.", 3.0)
			r.visible = false)


static func _vorstadt(w: World):
	w.environment({"top": Color(0.09, 0.08, 0.1), "hor": Color(0.46, 0.34, 0.26), "amb": Color(0.48, 0.43, 0.41), "amb_e": 0.9, "sat": 0.85, 
		"sun": Color(1.0, 0.62, 0.36), "sun_e": 1.25, "sun_rot": Vector3(-0.42, 0.9, 0), "fog": Color(0.29, 0.23, 0.19), "fog_d": 0.011})
	w.kill_y = -18

	w.floor_(-7, -8, 7, 8, 0, "cobble", 1.5)
	w.cliff(-7, -8, 7, 8, 0)
	w.wall(Vector2(-7, -8), Vector2(7, -8), 0, 6, "brick")
	w.portal(Vector3(0, 0, -7.5), 0.0, "Aschenhort", "hub", "start")
	w.wall(Vector2(-7, -8), Vector2(-7, 8), 0, 4)
	w.wall(Vector2(7, -8), Vector2(7, 8), 0, 4)
	w.spawn("v_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("v_tor", Vector3(-4, 0, 1), "Zerfallenes Tor")
	w.brazier(Vector3(5, 0, 5))

	w.floor_(-6, 8, 6, 40, 0, "cobble", 1.5)
	w.floor_(-14, 8, -6, 40, -0.02, "gravel", 1.0)
	w.floor_(6, 8, 14, 40, -0.02, "gravel", 1.0)
	w.house(-14, 8, -6, 18, 8)
	w.house(-14, 23, -7, 34, 6.5, 0, "brick_dark")
	w.house(-12, 34.5, -6, 40, 9)
	w.house(6, 8, 14, 16, 7, 0, "brick_dark")
	w.house(7.5, 16, 14, 27, 10)
	w.house(6, 31, 14, 40, 7.5)
	w.wall(Vector2(-14, 18), Vector2(-14, 23), 0, 5)
	w.wall(Vector2(14, 27), Vector2(14, 31), 0, 5)
	for d in [["barrel_large", -5.2, 12], ["barrel_small_stack", -5.0, 13.6], ["crates_stacked", 4.9, 21], ["box_large", -5.4, 27], ["barrel_large", 5.1, 33], ["table_medium_broken", 2.8, 24.5], ["keg", -11.5, 20.5], ["box_stacked", 11, 29], ["barrel_small", 4.6, 22.4]]:
		w.dungeon(d[0], Vector3(d[1], 0, d[2]), w.rf(0, TAU), 0.7, 0.55)
	for i in 18:
		w.prop("rubble", Vector3(w.rf(-5.5, 5.5), 0, w.rf(9, 39)), w.rf(0, TAU), Vector3.ONE * w.rf(0.3, 0.7))
	w.lantern(Vector3(-5.4, 0, 20), Color(1.0, 0.6, 0.25))
	w.lantern(Vector3(5.4, 0, 37), Color(1.0, 0.6, 0.25))
	w.item("v_knives", Vector3(-12, 0, 21), "knives", 8, "Wurfmesser x8")
	w.item("v_glut1", Vector3(11.5, 0, 29.5), "glut", 1, "Glutstein")
	w.enemy("hollow", Vector3(1.5, 0.1, 17))
	w.enemy("hollow", Vector3(-11, 0.1, 20.5), PI / 2)
	w.enemy("hollow", Vector3(-2, 0.1, 31))
	w.enemy("dog", Vector3(10, 0.1, 29), - PI / 2)

	w.floor_(-14, 40, 14, 60, 0, "cobble", 1.5)
	w.cliff(-14, 8, 14, 60, -0.5)
	w.prop("fountain", Vector3(0, 0, 50), 0.0, Vector3.ONE, true)
	w.prop("statue_knight", Vector3(0, 1.2, 50), PI, Vector3.ONE * 0.9)
	w.wall(Vector2(-14, 40), Vector2(-12, 40), 0, 4)
	w.enemy("hollow", Vector3(-6, 0.1, 47))
	w.enemy("hollow", Vector3(7, 0.1, 53))
	w.enemy("archer", Vector3(0, 0.1, 58))

	w.floor_(-46, 38, -14, 68, 0, "ground", 1.5)
	w.cliff(-46, 38, -14, 68, 0)
	w.wall(Vector2(-14, 38), Vector2(-14, 45), 0, 3.5, "brick_dark")
	w.wall(Vector2(-14, 55), Vector2(-14, 68), 0, 3.5, "brick_dark")
	w.side(true, 38, -46, -14, [[-34.0, -28.0]], 3.5, "brick_dark")
	w.side(true, 68, -46, -14, [[-30.0, -24.0]], 3.5, "brick_dark")
	w.wall(Vector2(-46, 38), Vector2(-46, 56), 0, 4.5, "brick_dark")
	w.wall(Vector2(-46, 60), Vector2(-46, 68), 0, 4.5, "brick_dark")
	for i in 40:
		var p = Vector3(w.rf(-42, -18), 0, w.rf(41, 65))
		if p.distance_to(Vector3(-40, 0, 44)) > 6 and abs(p.z - 53) > 2.0 and not (p.x > -36 and p.x < -22 and (p.z < 43 or p.z > 63)):
			w.prop("grave%d" % (i % 3), p, w.rf(-0.2, 0.2) + PI / 2, Vector3.ONE * w.rf(0.8, 1.15), true)
	for p in [Vector3(-20, 0, 64), Vector3(-31, 0, 42), Vector3(-43, 0, 65), Vector3(-19, 0, 41), Vector3(-35, 0, 60)]:
		w.nature("DeadTree_%d" % (1 + int(abs(p.x)) % 4), p, w.rf(0.8, 1.1), -100.0, 0.4)
	w.scatter(["Grass_Wispy_Tall", "Grass_Common_Tall", "Pebble_Round_1"], -45, 39, -16, 67, 0, 60, 0.5, 0.9)

	w.box(Vector3(-42, 1.9, 42), Vector3(6, 3.8, 6), "brick")
	w.floor_(-45, 39, -39, 45, 4.0, "stone", 0.3)
	w.stairs(Vector3(-32, 0, 42), Vector3(-39, 4.0, 42), 3.0)
	w.balustrade(Vector3(-45, 4, 45), Vector3(-39, 4, 45))
	w.torch(Vector3(-39.6, 5.4, 44.4))
	w.enemy("archer", Vector3(-42, 4.1, 42), PI / 2)
	w.chest("v_scherbe", Vector3(-44, 4, 40.5), 0.5, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.enemy("dog", Vector3(-24, 0.1, 46), PI / 2)
	w.enemy("dog", Vector3(-27, 0.1, 61), PI / 2)
	w.enemy("hollow", Vector3(-35, 0.1, 52), PI / 2)
	w.item("v_runes1", Vector3(-20, 0, 66), "runes", 600, "Verlorene Seele (600 Runen)")
	w.item("v_glut2", Vector3(-43, 0, 66), "glut", 1, "Glutstein")
	w.lantern(Vector3(-16, 0, 54), Color(0.6, 0.75, 1.0), 1.6)

	w.floor_(-58, 52, -46, 64, 0, "cobble", 1.5)
	w.cliff(-58, 52, -46, 64, 0)
	w.wall(Vector2(-58, 52), Vector2(-46, 52), 0, 4.5, "brick_dark")
	w.wall(Vector2(-58, 64), Vector2(-46, 64), 0, 4.5, "brick_dark")
	w.wall(Vector2(-58, 52), Vector2(-58, 64), 0, 4.5, "brick_dark")
	w.illusory_wall("v_secret", Vector3(-46, 2.25, 58), Vector3(0.8, 4.5, 4.0), "brick_dark")
	_lost(w, "mira", Vector3(-54, 0, 58), PI / 2, ["helm_hood", "chest_leather", "belt_leather", "skirt_blue", "arm_upper_cloth", "vambrace_leather", "boot_leather", "cape_short"], "Sitting_Idle", true)
	w.dungeon("candle_triple", Vector3(-55, 0, 55), 0, 0.7)
	w.dungeon("shelf_large", Vector3(-57, 1.2, 61), PI / 2, 0.6)
	w.chest("v_ring", Vector3(-56, 0, 54), PI / 2, "ring", "windring", "Windfeder (Talisman)")
	w.torch(Vector3(-52, 2.2, 52.7), Color(0.4, 0.7, 1.0))

	w.stairs(Vector3(14, 0, 50), Vector3(25, 6, 50), 4.0)
	w.wall(Vector2(14, 40), Vector2(14, 47.5), 0, 4)
	w.wall(Vector2(14, 52.5), Vector2(14, 60), 0, 4)
	w.floor_(25, 46, 33, 55, 6, "wood", 0.5)
	w.house(25, 46, 33, 55, 5.5, 0, "brick_dark") if false else w.box(Vector3(29, 2.75, 50.5), Vector3(7.6, 5.5, 8.6), "brick_dark")

	w.floor_(26, 20, 31, 46, 6, "wood", 0.4)
	w.box(Vector3(28.5, 2.8, 33), Vector3(4.6, 5.6, 25.6), "brick")
	# Steg endet bei z=20, damit er nicht mit dem Holzweg (ab z=20) überlappt
	w.floor_(23, 16, 34, 20, 6, "stone", 0.5)
	w.box(Vector3(28.5, 2.75, 18), Vector3(10.6, 5.5, 4.0), "brick")
	w.chest("v_shield", Vector3(28, 6, 18), 0.0, "shield", "wood", "Eichenschild")
	w.enemy("assassin", Vector3(32, 6.1, 22), 0.0)
	w.enemy("archer", Vector3(28.5, 6.1, 30), 0.0)
	w.house(34, 26, 42, 40, 11)
	w.house(17, 14, 23, 34, 9, 0, "brick_dark")

	w.floor_(26, 55, 32, 76, 6, "wood", 0.4)
	w.box(Vector3(29, 2.8, 65.5), Vector3(5.6, 5.6, 21), "brick")
	w.house(34, 52, 42, 70, 10, 0, "brick_dark")
	w.house(17, 60, 24, 74, 8)
	for z in [27.0, 40.0, 62.0, 71.0]:
		w.dungeon("box_small", Vector3(26.7, 6, z), w.rf(0, TAU), 0.8, 0.35)
	w.enemy("spear", Vector3(29, 6.1, 64))
	w.enemy("assassin", Vector3(30, 6.1, 74))
	w.item("v_glut3", Vector3(31, 6, 72), "glut", 1, "Glutstein")
	w.floor_(25, 76, 33, 82, 6, "stone", 0.5)
	w.box(Vector3(29, 2.75, 79), Vector3(7.6, 5.5, 5.6), "brick")
	w.stairs(Vector3(29, 6, 82), Vector3(29, 0, 93), 4.0)
	w.floor_(14, 90, 34, 106, 0, "gravel", 1.0)
	w.cliff(14, 90, 34, 106, -0.5)
	w.wall(Vector2(14, 106), Vector2(34, 106), 0, 5)
	w.side(false, 34, 90, 106, [[95.0, 101.0]], 4.0, "brick")
	w.wall(Vector2(14, 90), Vector2(27, 90), 0, 4)
	w.wall(Vector2(31, 90), Vector2(34, 90), 0, 4)

	w.wall(Vector2(14, 90), Vector2(14, 96), 0, 5)
	w.wall(Vector2(14, 100), Vector2(14, 108), 0, 5)
	w.gate_and_lever("v_short", Vector3(14, 0, 98), PI / 2, Vector3(18, 0, 101.5))

	w.floor_(-4, 60, 4, 68, 0, "cobble", 1.2)
	w.floor_(-4, 84, 4, 90, 0, "cobble", 1.2)
	for z in [64.0, 72.0, 80.0, 87.0]:
		w.box(Vector3(0, -12, z), Vector3(5, 22, 2.2), "brick_dark", Vector3.ZERO, false)
	for x in [-4.0, 4.0]:
		w.balustrade(Vector3(x, 0, 60), Vector3(x, 0, 68))
		w.balustrade(Vector3(x, 0, 84), Vector3(x, 0, 90))
		w.box(Vector3(x * 1.2, 4.0, 84.6), Vector3(1.2, 11.0, 1.2), "brick_dark", Vector3.ZERO, false)
	w.wall(Vector2(-14, 60), Vector2(-4.5, 60), 0, 3.5)
	w.wall(Vector2(4.5, 60), Vector2(14, 60), 0, 3.5)
	w.enemy("knight", Vector3(0, 0.1, 87))
	w.item("v_runes2", Vector3(-3, 0, 88), "runes", 900, "Verlorene Seele (900 Runen)")

	w.floor_(-14, 90, 14, 108, 0, "cobble", 1.5)
	w.cliff(-14, 90, 14, 108, 0)
	w.side(false, -14, 90, 108, [[95.9, 100.1]], 5.0, "brick")
	w.gate_and_lever("v_short2", Vector3(-14, 0, 98), PI / 2, Vector3(-11.5, 0, 94))
	w.wall(Vector2(-14, 90), Vector2(-4.5, 90), 0, 4)
	w.wall(Vector2(4.5, 90), Vector2(14, 90), 0, 4)
	w.wall(Vector2(-14, 108), Vector2(-3, 108), 0, 6)
	w.wall(Vector2(3, 108), Vector2(14, 108), 0, 6)
	w.bonfire("v_brucke", Vector3(-9, 0, 98), "Glockenplatz")
	w.brazier(Vector3(-4, 0, 105))
	w.brazier(Vector3(4, 0, 105))
	w.enemy("hollow", Vector3(5, 0.1, 100))
	w.enemy("spear", Vector3(9, 0.1, 95), - PI / 2)

	var c = Vector3(0, 0, 140)
	w.cliff(-22, 118, 22, 162, -2.0)
	w.arena(c, 24.0, 108.0, {"mat": "brick_dark", "floor": "cobble", "h": 13.0, "deco": "pillar"})
	for a in [0.9, 2.2, -0.9, -2.2]:
		w.brazier(c + Vector3(sin(a), 0, cos(a)) * 21.5)
	w.prop("spire_big", Vector3(0, -2, 178), 0.0, Vector3.ONE * 1.5)
	w.prop("bell", Vector3(0, 13, 172), 0.0, Vector3.ONE * 2.6)
	w.prop("bell", Vector3(-8, 0, 156), 0.4, Vector3.ONE * 1.1, true)
	w.prop("bell", Vector3(17, -0.6, 146), 1.4, Vector3.ONE * 0.7, true)
	for i in 30:
		var a = w.rf(0, TAU)
		w.prop("rubble", c + Vector3(sin(a), 0, cos(a)) * w.rf(14, 22), w.rf(0, TAU), Vector3.ONE * w.rf(0.3, 0.8))
	w.fog(Vector3(0, 0, 113.6), 7.6, "glocke", c + Vector3(0, 0.1, 9), c, 23.6)
	if G.flag("boss_glocke"):
		w.bonfire("v_glocke", c + Vector3(0, 0, 9), "Verstummter Glockenhof")
	_vorstadt_west(w)
	_vorstadt_east(w)
	_vorstadt_way(w)

	w.vista(Vector3(10, 0, 75), 150.0, 180.0, -20.0, "rock_dark", "rock_dark", 36, 26.0)
	w.prop("cathedral", Vector3(70, -28, 165), -1.1, Vector3.ONE * 1.3)
	w.cloud_sea(Vector3(10, 0, 75), -15.0, Color(0.42, 0.27, 0.2, 0.7), Color(0.2, 0.13, 0.11), 30.0, 420)
	for i in 14:
		var s = -1.0 if i % 2 == 0 else 1.0
		w.prop("spire_big" if i % 3 == 0 else "spire_small", Vector3(s * w.rf(105, 145), w.rf(-32, -22), w.rf(-10, 185)), w.rf(0, TAU), Vector3.ONE * w.rf(1.4, 2.4))
	w.make_weather("asche")


# Hauptweg: Zugbrücke (Winde am Nordufer, erreichbar über die Dächer) und Glockentor (Winde im Marktviertel)
static func _vorstadt_way(w: World):
	w.drawbridge("v_zug", Vector3(0, 0, 84), Vector3(0, 0, 68), 7.6, ["v_brucke", "v_glocke"])
	w.lever("v_zug", Vector3(2.8, 0, 87.5), "Die Zugbrücke kracht herab. Der Weg zum Glutmal ist offen.", "Zugbrücke herablassen", "winde", ["v_brucke", "v_glocke"])
	w.tablet(Vector3(-2.8, 0, 65.0), PI, "Befehl der Torwache", ["Die Zugbrücke bleibt oben, solange die Sonne steht.", "Die Winde ist am Nordufer. Wer hinüber muss, nimmt den Weg über die Dächer im Osten."])
	w.hint(Vector3(0, 0, 64), 7.0, "Die Zugbrücke ist hochgezogen. Suche einen anderen Weg: die Treppe im Osten führt auf die Dächer.")
	w.barrier("v_glocke_tor", Vector3(0, 0, 108), 0.0, 6.4, 6.0, "gitter", ["v_glocke"])
	w.lever("v_glocke_tor", Vector3(-50, 0, 103.5), "Fern am Glockenhof hebt sich rasselnd das Glockentor.", "Winde des Glockentors drehen", "winde", ["v_glocke"])
	w.locked_hint("v_glocke_tor", Vector3(0, 0, 107.0), "Glockentor untersuchen", "Das Glockentor ist herabgelassen. Seine Winde steht im Marktviertel, westlich vom Glockenplatz.", ["v_glocke"])
	# Gitter zwischen Friedhof und Markt: nur von der Marktseite
	w.barrier("v_gitter", Vector3(-27, 0, 68), 0.0, 6.6, 3.6, "gitter", ["v_brucke", "v_glocke"])
	w.lever("v_gitter", Vector3(-22.5, 0, 70.0), "Das Friedhofsgitter hebt sich. Ein kurzer Weg zurück.", "Hebel ziehen", "hebel", ["v_brucke", "v_glocke"])
	w.hint(Vector3(0, 0, 103), 6.0, "Das Glockentor ist zu. Irgendwo im Marktviertel muss seine Winde sein.")
	# Kanalufer: flache Böschung, damit man wieder herauskommt
	w.ramp(Vector3(62.1, -0.35, 63), Vector3(61.0, 0.0, 63), 85.0, "gravel")
	w.ramp(Vector3(65.9, -0.35, 63), Vector3(67.0, 0.0, 63), 85.0, "gravel")


static func _vorstadt_west(w: World):
	w.blocker(Vector3(-4.3, 1.0, 90), Vector3(0.6, 2.0, 0.4))
	# ---- Handwerkergasse (Südwest)
	w.district(-56, -4, -14, 38, {"n": [[-46.0, -14.0]]}, 5.0, "brick_dark", "cobble", 0.0, "rock_dark")
	w.side(true, 38, -56, -46, [], 5.0, "brick_dark")
	w.house(-48, 14, -40, 24, 6.5)
	w.house(-35, 16, -27, 26, 8.0, 0, "brick_dark")
	w.house(-22, 16, -14.5, 30, 7.0)
	w.house(-24, -3.5, -14.5, 6, 9.0, 0, "brick_dark")
	w.ruin(Vector3(-37, 0, 3), 10, 8)
	w.ruin(Vector3(-44, 0, 32), 8, 7, "brick")
	for p in [Vector3(-23, 0, 33), Vector3(-30, 0, 9)]:
		w.stall(p, 0.0, "cloth_red")
	w.prop("cart_burnt", Vector3(-31, 0, 31), 1.2, Vector3.ONE, true)
	w.prop("fountain", Vector3(-20, 0, 11), 0.0, Vector3.ONE * 0.6, true)
	# Totengräberecke
	for i in 12:
		w.hw(["grave_A", "grave_B", "gravemarker_A", "gravemarker_B"][i % 4], Vector3(-54.0 + (i % 3) * 2.2, 0, 7.0 + (i / 3) * 2.4), PI / 2 + w.rf(-0.2, 0.2), 1.0, 0.35)
	w.hw("coffin", Vector3(-48, 0, 8), 0.4, 1.0, 0.8)
	w.hw("lantern_standing", Vector3(-50, 0, 4), 0.0, 1.2, 0.3)
	w.glow(Vector3(-50, 1.8, 4), Color(1.0, 0.66, 0.3), 1.4, 8.0)
	w.hw("tree_dead_large", Vector3(-53, 0, 0), 0.6, 1.1, 0.5)
	for p in [Vector3(-18, 0, 35), Vector3(-38, 0, 12), Vector3(-50, 0, 27), Vector3(-26, 0, 2)]:
		w.lantern(p, Color(1.0, 0.6, 0.25), 1.8)
	w.edge_dress(-56, -4, -14, 38, 0, 4.0, ["barrel_large", "crates_stacked", "box_large", "keg", "rubble_half"], [Rect2(-35, 30, 8, 10), Rect2(-56, -2, 12, 20)])
	w.litter(-55, -3, -15, 37, 0, 130, "stone")
	w.litter(-55, -3, -15, 37, 0, 60, "grass")
	w.litter(-46, 26, -26, 36, 0, 25, "wood")
	w.enemy("hollow", Vector3(-31, 0.1, 12), 0.0)
	w.enemy("archer", Vector3(-28, 0.1, -1), 0.0)
	w.enemy("dog", Vector3(-24, 0.1, 10), 0.0)
	w.enemy("assassin", Vector3(-32, 0.1, 35), PI)
	w.item("v_runes3", Vector3(-44, 0, 33), "runes", 800, "Verlorene Seele (800 Runen)")
	w.item("v_glut4", Vector3(-54, 0, 35), "glut", 1, "Glutstein")
	w.npc("konrad", Vector3(-49, 0, 6), PI / 2)

	# ---- Marktviertel (Nordwest)
	w.district(-60, 68, -14, 108, {"s": [[-46.0, -14.0]], "e": [[90.0, 108.0]]}, 5.5, "brick", "cobble", 0.0, "rock_dark")
	w.side(true, 68, -60, -46, [], 5.5, "brick")
	w.prop("fountain", Vector3(-36, 0, 88), 0.0, Vector3.ONE, true)
	w.prop("statue_angel", Vector3(-36, 1.2, 88), PI, Vector3.ONE * 0.7)
	for k in [[-27.0, 80.0, 0.6], [-47.0, 80.0, -0.6], [-46.0, 97.0, -2.4], [-26.0, 99.0, 2.4]]:
		w.stall(Vector3(k[0], 0, k[1]), k[2], "cloth_red" if k[2] > 0 else "cloth_blue")
	w.house(-60, 84, -52, 96, 7.5)
	w.house(-40, 100, -32, 107.5, 8.5, 0, "brick_dark")
	w.house(-22, 72, -14.5, 84, 7.0)
	w.ruin(Vector3(-53, 0, 74), 10, 8)
	w.ruin(Vector3(-52, 0, 103), 11, 7)
	w.prop("gallows", Vector3(-36, 0, 76), 0.0, Vector3.ONE, true)
	for p in [Vector3(-42, 0, 92), Vector3(-30, 0, 92), Vector3(-19, 0, 103)]:
		w.prop("cart_burnt", p, w.rf(0, TAU), Vector3.ONE * 0.8, true)
	for p in [Vector3(-44, 0, 72), Vector3(-28, 0, 104), Vector3(-17, 0, 88), Vector3(-55, 0, 92)]:
		w.lantern(p, Color(1.0, 0.6, 0.25), 1.8)
	w.edge_dress(-60, 68, -14, 108, 0, 4.0, ["barrel_large", "crates_stacked", "box_stacked", "barrel_small_stack", "trunk_medium_A"], [Rect2(-32, 66, 10, 8), Rect2(-22, 90, 10, 14)])
	w.litter(-59, 69, -15, 107, 0, 150, "stone")
	w.litter(-59, 69, -15, 107, 0, 30, "wood")
	w.enemy("henker", Vector3(-38, 0.1, 96), PI)
	w.enemy("hollow", Vector3(-27, 0.1, 86), PI)
	w.enemy("spear", Vector3(-48, 0.1, 89), PI / 2)
	w.enemy("dog", Vector3(-46, 0.1, 74), 0.0)
	w.item("v_tropfen", Vector3(-57, 0, 106), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.item("v_knives2", Vector3(-52, 0, 74), "knives", 6, "Wurfmesser x6")
	# Laternen und Kleinkram in den alten Gassen
	w.litter(-5.6, 9, 5.6, 39, 0, 60, "stone")
	w.litter(-13.5, 41, 13.5, 59, 0, 50, "stone")
	w.litter(-45, 39, -15, 67, 0, 30, "bone", [Rect2(-46, 37, 9, 9)])
	w.litter(-13.5, 91, 13.5, 107, 0, 40, "stone")
	for z in [11.0, 24.0, 36.0]:
		w.banner(Vector3(-5.85 if z < 20 else 5.85, 4.0, z), PI / 2 if z < 20 else -PI / 2, "banner_patternA_red", 0.9)
	w.npc("agathe", Vector3(-11, 0, 105), PI / 2)


static func _vorstadt_east(w: World):
	# ---- Kanalviertel (Osten)
	for s in [-1.0, 1.0]:
		w.wall(Vector2(34, 98 + s * 3.2), Vector2(44, 98 + s * 3.2), 0, 4.5, "brick")
	w.floor_(34, 94.8, 44, 101.2, 0.0, "cobble", 1.0)
	w.floor_(44, 20, 61, 106, 0.0, "cobble", 1.5)
	w.floor_(67, 20, 84, 106, 0.0, "cobble", 1.5)
	w.floor_(61, 20, 67, 106, -0.35, "gravel", 1.2)
	w.water(61, 20.5, 67, 105.5, -0.08)
	w.side(false, 44, 20, 106, [[95.0, 101.0]], 5.5, "brick_dark")
	w.side(false, 84, 20, 106, [[58.0, 62.0]], 6.0, "brick_dark")
	w.side(true, 20, 44, 84, [], 6.0, "brick_dark")
	w.side(true, 106, 44, 84, [], 6.0, "brick_dark")
	for z in [44.0, 78.0]:
		w.floor_(60, z - 2, 68, z + 2, 0.12, "stone", 0.25)
		w.balustrade(Vector3(61, 0.12, z - 2), Vector3(67, 0.12, z - 2))
		w.balustrade(Vector3(61, 0.12, z + 2), Vector3(67, 0.12, z + 2))
	w.house(44.5, 30, 51, 44, 8.0)
	w.house(44.5, 62, 52, 74, 6.5, 0, "brick_dark")
	w.house(75, 40, 83.5, 54, 9.0, 0, "brick_dark")
	w.house(73, 84, 83.5, 96, 7.0)
	w.ruin(Vector3(76, 0, 68), 10, 9)
	w.ruin(Vector3(50, 0, 84), 9, 8, "brick")
	w.ruin(Vector3(53, 0, 25.5), 9, 7)
	# Wachturm-Terrasse mit Truhe
	w.floor_(72, 20.5, 83.5, 32, 3.0, "stone", 0.4)
	w.box(Vector3(77.8, 1.3, 26.2), Vector3(11.0, 2.6, 11.0), "brick")
	w.stairs(Vector3(67.3, 0, 29), Vector3(71.95, 3.0, 29), 3.0)
	w.balustrade(Vector3(72, 3, 20.5), Vector3(72, 3, 27.4))
	w.balustrade(Vector3(72, 3, 32), Vector3(83.5, 3, 32))
	w.chest("v_scherbe2", Vector3(81, 3, 23), -PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.torch(Vector3(73, 4.4, 21.2))
	w.enemy("archer", Vector3(78, 3.1, 30), PI)
	for p in [Vector3(58, 0, 34), Vector3(70, 0, 52), Vector3(58, 0, 68), Vector3(70, 0, 92), Vector3(58, 0, 101), Vector3(48, 0, 52)]:
		w.lantern(p, Color(1.0, 0.6, 0.25), 1.8)
	for p in [Vector3(55, 0, 56), Vector3(72, 0, 36)]:
		w.stall(p, -PI / 2, "leather")
	w.prop("cart_burnt", Vector3(54, 0, 93), 2.0, Vector3.ONE, true)
	w.prop("cart_burnt", Vector3(72, 0, 100), 0.6, Vector3.ONE, true)
	w.prop("statue_knight", Vector3(56, 0, 46), PI / 2, Vector3.ONE, true)
	w.edge_dress(44, 20, 61, 106, 0, 4.5, ["barrel_large", "crates_stacked", "box_large", "keg"], [Rect2(43, 92, 10, 12)])
	w.litter(45, 21, 60, 105, 0, 110, "stone")
	w.litter(68, 33, 83, 105, 0, 90, "stone")
	w.litter(61.3, 21, 66.7, 105, -0.35, 40, "wood")
	w.litter(68, 56, 83, 82, 0, 30, "grass")
	w.enemy("hollow", Vector3(52, 0.1, 50), PI)
	w.enemy("spear", Vector3(72, 0.1, 60), PI)
	w.enemy("assassin", Vector3(56, 0.1, 76), PI)
	w.enemy("knight", Vector3(72, 0.1, 80), PI)
	w.enemy("dog", Vector3(52, 0.1, 40), PI)
	w.enemy("hollow", Vector3(68, 0.1, 34), 0.0)
	w.item("v_runes4", Vector3(81, 0, 103), "runes", 1400, "Verlorene Seele (1400 Runen)")
	w.item("v_glut5", Vector3(81, 0, 36), "glut", 2, "Glutsteine x2")


static func _mond(w: World):
	w.environment({"top": Color(0.015, 0.03, 0.09), "hor": Color(0.16, 0.26, 0.48), "amb": Color(0.3, 0.4, 0.66), "amb_e": 0.85, 
		"sun": Color(0.62, 0.75, 1.0), "sun_e": 1.15, "sun_rot": Vector3(-0.55, 3.0, 0), "fog": Color(0.11, 0.16, 0.28), "fog_d": 0.011, "exposure": 1.1, "sat": 0.72})
	w.kill_y = -22
	w.step_sound = "footstep_snow"
	w.moon(Vector3(-60, 130, 420), 34.0, Color(0.85, 0.92, 1.1))
	w.floor_(-7, -8, 7, 8, 0, "cobble_snow", 1.5)
	w.cliff(-7, -8, 7, 8, 0, 40, "rock_snow")
	w.wall(Vector2(-7, -8), Vector2(7, -8), 0, 6, "brick_blue")
	w.wall(Vector2(-7, -8), Vector2(-7, 8), 0, 3, "brick_blue")
	w.wall(Vector2(7, -8), Vector2(7, 8), 0, 3, "brick_blue")
	w.portal(Vector3(0, 0, -7.5), 0.0, "Aschenhort", "hub", "start")
	w.spawn("m_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("m_pforte", Vector3(4, 0, 0), "Mondpforte")

	w.floor_(-4.5, 8, 4.5, 46, 0, "cobble_snow", 1.2)
	w.balustrade(Vector3(-4.5, 0, 8), Vector3(-4.5, 0, 46))
	w.balustrade(Vector3(4.5, 0, 8), Vector3(4.5, 0, 46))
	for z in [14.0, 27.0, 40.0]:
		w.box(Vector3(0, -13, z), Vector3(6, 24, 2.5), "brick_blue", Vector3.ZERO, false)
		for x in [-4.9, 4.9]:
			w.lantern(Vector3(x, 0, z), Color(1.0, 0.62, 0.25), 2.4)
			w.prop("spire_small", Vector3(x * 1.5, -24, z), 0.0, Vector3.ONE * 1.6)
	w.enemy("spear", Vector3(0, 0.1, 25))
	w.enemy("assassin", Vector3(2.5, 0.1, 38))
	w.enemy("archer", Vector3(-3, 0.1, 45))

	w.floor_(-24, 46, 24, 82, 0, "snow", 1.5)
	w.floor_(-3.5, 46, 3.5, 82, 0.02, "cobble_snow", 1.0)
	w.floor_(-24, 61, 24, 67, 0.015, "cobble_snow", 1.0)
	w.cliff(-24, 46, 24, 82, -0.5, 40, "rock_snow")
	w.side(true, 46, -24, -4.5, [[-18.0, -13.0]], 3.0, "brick_blue")
	w.side(true, 46, 4.5, 24, [[13.0, 18.0]], 3.0, "brick_blue")
	w.wall(Vector2(-24, 46), Vector2(-24, 61.5), 0, 4, "brick_blue")
	w.wall(Vector2(-24, 66.5), Vector2(-24, 82), 0, 4, "brick_blue")
	w.wall(Vector2(24, 46), Vector2(24, 61.5), 0, 4, "brick_blue")
	w.wall(Vector2(24, 66.5), Vector2(24, 82), 0, 4, "brick_blue")
	w.prop("fountain", Vector3(0, 0, 64), 0.0, Vector3.ONE * 1.2, true)
	w.prop("statue_angel", Vector3(0, 1.4, 64), PI, Vector3.ONE)
	for p in [Vector3(-20, 0, 50), Vector3(-19, 0, 77), Vector3(20, 0, 51), Vector3(19, 0, 78), Vector3(-11, 0, 56), Vector3(12, 0, 73), Vector3(-13, 0, 74), Vector3(14, 0, 54)]:
		w.nature("Pine_%d" % [1, 3, 5][int(abs(p.x + p.z)) % 3], p, w.rf(0.75, 1.0), -100.0, 0.5)
	for x in [-8.0, 8.0]:
		for z in [53.0, 58.0, 70.0, 75.0]:
			w.box(Vector3(x, 0.55, z), Vector3(5.0, 1.1, 1.1), "stone", Vector3.ZERO, true, false)
			for i in 5:
				w.nature("Bush_Common", Vector3(x - 2.0 + i, 0, z), 0.9)
	w.scatter(["DeadTree_1", "Bush_Long_1", "Grass_Wispy_Tall"], -23, 48, -15, 60, 0, 12, 0.4, 0.8)
	w.enemy("dog", Vector3(-15, 0.1, 69), PI)
	w.enemy("dog", Vector3(-12, 0.1, 72), PI)
	w.enemy("hollow", Vector3(5, 0.1, 57))
	w.enemy("assassin", Vector3(13, 0.1, 60))
	w.enemy("knight", Vector3(-3, 0.1, 74))
	w.item("m_glut1", Vector3(-20, 0, 79), "glut", 2, "Glutsteine x2")
	w.item("m_tropfen", Vector3(21, 0, 80), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")

	w.stairs(Vector3(-24, 0, 64), Vector3(-36, -5, 64), 4.6)
	w.wall(Vector2(-36, 61.3), Vector2(-24, 61.3), -5, 9, "brick_blue")
	w.wall(Vector2(-36, 66.7), Vector2(-24, 66.7), -5, 9, "brick_blue")
	w.floor_(-58, 50, -36, 78, -5, "cobble", 1.5)
	w.wall(Vector2(-36, 50), Vector2(-36, 61.5), -5, 6, "brick_blue")
	w.wall(Vector2(-36, 66.5), Vector2(-36, 78), -5, 6, "brick_blue")
	w.wall(Vector2(-58, 50), Vector2(-36, 50), -5, 6, "brick_dark")
	w.wall(Vector2(-58, 78), Vector2(-36, 78), -5, 6, "brick_dark")
	w.wall(Vector2(-58, 50), Vector2(-58, 62), -5, 6, "brick_dark")
	w.wall(Vector2(-58, 66), Vector2(-58, 78), -5, 6, "brick_dark")
	w.box(Vector3(-47, 1.4, 64), Vector3(23, 0.6, 29), "brick_dark")
	for x in [-43.0, -51.0]:
		for z in [56.0, 72.0]:
			w.prop("pillar", Vector3(x, -5, z), 0.0, Vector3(1, 0.9, 1), true)
			w.torch(Vector3(x + 0.7, -2.8, z), Color(0.45, 0.65, 1.0), 0.6)
	w.prop("throne", Vector3(-47, -5, 76), PI, Vector3.ONE, true)
	for i in 8:
		w.prop("grave%d" % (i % 3), Vector3(-54 + (i % 2) * 14, -5, 53 + (i / 2) * 7.5), PI / 2, Vector3.ONE, true)
	w.enemy("cultist", Vector3(-48, -4.9, 70), PI)
	w.enemy("cultist", Vector3(-54, -4.9, 58), PI / 2)
	w.enemy("hollow", Vector3(-42, -4.9, 57), PI / 2)
	w.enemy("hollow", Vector3(-42, -4.9, 72), PI / 2)
	w.chest("m_spell", Vector3(-47, -5, 52), 0.0, "spell", "aschenlanze", "Zauberrolle: Aschenlanze")
	w.item("m_glut2", Vector3(-56, -5, 76), "glut", 2, "Glutsteine x2")
	w.floor_(-72, 58, -58, 70, -5, "cobble", 1.5)
	w.wall(Vector2(-72, 58), Vector2(-58, 58), -5, 6, "brick_dark")
	w.wall(Vector2(-72, 70), Vector2(-58, 70), -5, 6, "brick_dark")
	w.wall(Vector2(-72, 58), Vector2(-72, 70), -5, 6, "brick_dark")
	w.illusory_wall("m_secret", Vector3(-58, -2, 64), Vector3(0.8, 6, 4.0), "brick_dark")
	_lost(w, "morwen", Vector3(-68, -5, 64), PI / 2, ["helm_horned", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe", "cape_dark"], "Spell_Simple_Idle", true, "black", {"cloth": "black"})
	w.dungeon("shelves", Vector3(-70, -5, 60), PI / 2, 0.6)
	w.dungeon("candle_triple", Vector3(-69, -5, 68), 0, 0.7)
	w.chest("m_secretring", Vector3(-70, -5, 67), PI / 2, "ring", "lebensring", "Herzstein (Talisman)")
	w.torch(Vector3(-65, -2.6, 58.7), Color(0.7, 0.4, 1.0))

	w.stairs(Vector3(24, 0, 64), Vector3(36, 5, 64), 4.6)
	w.floor_(36, 40, 58, 100, 5, "cobble_snow", 1.2)
	w.cliff(36, 40, 58, 100, 4.5, 45, "rock_snow")
	w.balustrade(Vector3(36, 5, 40), Vector3(36, 5, 61.5))
	w.balustrade(Vector3(36, 5, 66.5), Vector3(36, 5, 100))
	w.balustrade(Vector3(58, 5, 40), Vector3(58, 5, 100))
	w.balustrade(Vector3(36, 5, 40), Vector3(58, 5, 40))
	w.wall(Vector2(36, 76), Vector2(50, 76), 5, 3.5, "brick_blue")
	w.wall(Vector2(44, 88), Vector2(58, 88), 5, 3.5, "brick_blue")
	for z in [48.0, 70.0, 82.0, 96.0]:
		w.prop("pillar_broken" if int(z) % 4 == 0 else "pillar", Vector3(55, 5, z), 0.0, Vector3.ONE, true)
		w.lantern(Vector3(38, 5, z), Color(0.55, 0.75, 1.0), 1.8)
	w.enemy("gargoyle", Vector3(47, 5.1, 70), - PI / 2)
	w.enemy("gargoyle", Vector3(50, 5.1, 93), PI)
	w.enemy("spear", Vector3(54, 5.1, 80), PI)
	w.enemy("cultist", Vector3(40, 5.1, 95))
	w.enemy("assassin", Vector3(52, 5.1, 52), - PI / 2)
	_lost(w, "gawen", Vector3(47, 5, 43), 0.0, Rig.ARMOR_SETS.gawen, "Sitting_Idle", false, "chain")
	w.chest("m_scherbe", Vector3(55, 5, 42), -0.5, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.item("m_runes1", Vector3(56, 5, 98), "runes", 2200, "Verlorene Seele (2200 Runen)")

	w.stairs(Vector3(36, 5, 108), Vector3(24, 0, 108), 4.6)
	w.floor_(36, 100, 44, 112, 5, "cobble_snow", 1.2)
	w.cliff(36, 100, 44, 112, 4.5, 40, "rock_snow")
	w.wall(Vector2(44, 100), Vector2(44, 112), 5, 2.5, "brick_blue")
	w.side(true, 112, 36, 44, [[38.0, 42.0]], 2.5, "brick_blue", 5.0)

	w.floor_(-24, 98, 24, 118, 0, "cobble_snow", 1.5)
	w.cliff(-24, 98, 24, 118, 0, 40, "rock_snow")
	w.side(false, -24, 98, 118, [[104.0, 110.0]], 4.0, "brick_blue")
	w.wall(Vector2(24, 98), Vector2(24, 105.5), 0, 4, "brick_blue")
	w.wall(Vector2(24, 110.5), Vector2(24, 118), 0, 4, "brick_blue")
	w.wall(Vector2(-24, 98), Vector2(-4.5, 98), 0, 4, "brick_blue")
	w.wall(Vector2(4.5, 98), Vector2(24, 98), 0, 4, "brick_blue")
	w.wall(Vector2(-24, 118), Vector2(-3.5, 118), 0, 8, "brick_blue")
	w.wall(Vector2(3.5, 118), Vector2(24, 118), 0, 8, "brick_blue")

	w.floor_(-4.5, 82, 4.5, 98, 0, "cobble_snow", 1.2)
	w.wall(Vector2(-24, 82), Vector2(-2.2, 82), 0, 5, "brick_blue")
	w.wall(Vector2(2.2, 82), Vector2(24, 82), 0, 5, "brick_blue")
	w.wall(Vector2(-4.5, 82), Vector2(-4.5, 98), 0, 3.5, "brick_blue")
	w.wall(Vector2(4.5, 82), Vector2(4.5, 98), 0, 3.5, "brick_blue")
	w.gate_and_lever("m_short", Vector3(0, 0, 82), 0.0, Vector3(3.2, 0, 85))
	w.bonfire("m_dom", Vector3(-10, 0, 108), "Vorplatz des Mondsdoms")
	w.enemy("knight", Vector3(5, 0.1, 110), - PI / 2 + 3.14)
	w.enemy("cultist", Vector3(-19, 0.1, 114), PI / 2)
	w.prop("statue_knight", Vector3(-6, 0, 115.5), PI, Vector3.ONE * 1.3, true)
	w.prop("statue_knight", Vector3(6, 0, 115.5), PI, Vector3.ONE * 1.3, true)
	w.lantern(Vector3(-4, 0, 116))
	w.lantern(Vector3(4, 0, 116))

	var c = Vector3(0, 0, 150)
	w.cliff(-22, 128, 22, 172, -2.0, 40, "rock_snow")
	w.arena(c, 24.0, 118.0, {"mat": "brick_blue", "floor": "ice", "h": 12.0, "deco": "ice", "torch": Color(0.5, 0.75, 1.0)})
	for i in 18:
		var a = w.rf(0, TAU)
		w.prop("icespike", c + Vector3(sin(a), 0, cos(a)) * 22.6, w.rf(0, TAU), Vector3.ONE * w.rf(0.6, 1.4))
	for a in [0.8, -0.8, 2.1, -2.1]:
		w.lantern(c + Vector3(sin(a), 0, cos(a)) * 22.0, Color(0.55, 0.8, 1.0), 2.0)
	w.prop("cathedral", Vector3(0, -20, 215), 0.0, Vector3.ONE * 1.7)
	w.cloud_sea(Vector3(0, 0, 90), -18.0, Color(0.2, 0.28, 0.46, 0.75), Color(0.09, 0.13, 0.24), 0.0, 620)
	w.fog(Vector3(0, 0, 123), 8.0, "frost", c + Vector3(0, 0.1, 9), c, 23.6)
	if G.flag("boss_frost"):
		w.bonfire("m_teich", c + Vector3(0, 0, 9), "Stiller Teich")
	_mond_gardens(w)
	_mond_way(w)
	for i in 16:
		var s = -1.0 if i % 2 == 0 else 1.0
		w.prop("spire_big" if i % 3 == 0 else "spire_small", Vector3(s * w.rf(80, 140), w.rf(-38, -26), w.rf(0, 200)), w.rf(0, TAU), Vector3.ONE * w.rf(1.6, 3.0))
	w.make_weather("snow")


# Hauptweg: Mondwächter-Rätsel öffnet die Domstiege, Winde im Frostlabyrinth öffnet das Domtor
static func _mond_way(w: World):
	var b1 = ["m_dom", "m_teich"]
	w.barrier("mo_stiege", Vector3(36.3, 5, 108), PI / 2, 5.0, 4.5, "gitter", b1)
	w.turn_puzzle("mo_stiege", [Vector3(-14, 0, 50), Vector3(0, 0, 74), Vector3(14.5, 0, 49.5)], [2, 0, 3], [0, 2, 1],
		"Die Mondwächter sehen wieder, was sie sehen sollen. Oben im Osten hebt sich das Gitter der Domstiege.", b1, ["Westwächter", "Mittleren Wächter", "Ostwächter"])
	w.locked_hint("mo_stiege", Vector3(37.4, 5, 108), "Gitter untersuchen", "Drei Zeichen im Gitter, drei Wächter im Garten. Erst wenn jeder richtig blickt, öffnet sich die Stiege.", b1)
	w.tablet(Vector3(3.0, 0, 48.5), PI, "Inschrift im Garten", ["Drei Wächter hüten die Domstiege. Dreht sie, bis jeder blickt, wohin ihn die Königin wies.", "Ihre Worte bewahrt der Wintergarten, südöstlich, jenseits der Hecken."])
	w.tablet(Vector3(21, 0, 37.5), PI, "Verse der Königin Selene", ["Der Westwächter blickt zum Dom, wo ich um Gnade bat.", "Der mittlere blickt zur Pforte, durch die mein Kind nie wieder ging.", "Der Ostwächter blickt zu den Stufen hinauf, dem Morgen entgegen, der nicht mehr kommt."])
	w.hint(Vector3(0, 0, 60), 9.0, "Drei Wächterstatuen. Ihr Lichtstrahl zeigt, wohin sie blicken.")
	var b2 = ["m_teich"]
	w.barrier("mo_dom", Vector3(0, 0, 118), 0.0, 7.6, 7.5, "eis", b2)
	w.lever("mo_dom", Vector3(-56, 0, 112), "Ketten klirren unter dem Eis. Das Domtor zerbirst.", "Eiswinde drehen", "winde", b2)
	w.locked_hint("mo_dom", Vector3(0, 0, 116.8), "Eistor untersuchen", "Das Domtor ist zugefroren. Die Ketten laufen westwärts ins Frostlabyrinth.", b2)


static func _mond_gardens(w: World):
	for x in [-5.9, 5.9]:
		w.wall(Vector2(x - 1.4, 8.1), Vector2(x + 1.4, 8.1), 0, 1.6, "brick_blue", 0.5)
	var blue = Color(0.55, 0.75, 1.0)
	# ---- Teichgarten (Südwest)
	w.floor_(-18, 43, -13, 46, 0.0, "cobble_snow", 1.0)
	for x in [-18.4, -12.6]:
		w.wall(Vector2(x, 43), Vector2(x, 46), 0, 3.0, "brick_blue", 0.6)
	w.district(-56, 8, -8, 43, {"n": [[-18.0, -13.0]]}, 4.0, "brick_blue", "snow", 0.0, "rock_snow")
	var pond = Vector3(-34, 0, 25)
	w.disc_floor(pond + Vector3(0, 0.03, 0), 9.0, "ice", 0.3)
	for i in 30:
		var a = i * TAU / 30
		if i % 6 != 0:
			w.prop("rock%d" % (i % 4), pond + Vector3(sin(a), 0, cos(a)) * 9.6 - Vector3(0, 0.2, 0), w.rf(0, TAU), Vector3.ONE * w.rf(0.35, 0.7), false, {"stone": "rock_snow"})
	w.prop("statue_angel", pond, PI, Vector3.ONE * 1.1, true)
	for i in 8:
		var a = i * TAU / 8 + 0.3
		w.lantern(pond + Vector3(sin(a), 0, cos(a)) * 12.0, blue, 1.4)
	for p in [Vector3(-52, 0, 12), Vector3(-52, 0, 38), Vector3(-44, 0, 36), Vector3(-12, 0, 12), Vector3(-20, 0, 37), Vector3(-44, 0, 12), Vector3(-22, 0, 11)]:
		w.nature("Pine_%d" % [1, 3, 5][int(abs(p.x + p.z)) % 3], p, w.rf(0.8, 1.15), -100.0, 0.5)
	for x in [-50.0, -18.0]:
		for z in [20.0, 30.0]:
			w.hw("bench", Vector3(x, 0, z), PI / 2, 1.0, 0.8)
	w.litter(-55, 9, -9, 42, 0, 130, "snow", [Rect2(-44, 15, 20, 20)])
	w.litter(-55, 9, -9, 42, 0, 60, "grass", [Rect2(-44, 15, 20, 20)])
	w.enemy("assassin", Vector3(-46, 0.1, 24), PI / 2)
	w.enemy("gargoyle", Vector3(-28, 0.1, 13), 0.0)
	w.enemy("dog", Vector3(-22, 0.1, 30), 0.0)
	w.item("m_glut3", Vector3(-53, 0, 26), "glut", 2, "Glutsteine x2")

	# ---- Wintergarten der Königin (Südost)
	w.floor_(13, 43, 18, 46, 0.0, "cobble_snow", 1.0)
	for x in [12.6, 18.4]:
		w.wall(Vector2(x, 43), Vector2(x, 46), 0, 3.0, "brick_blue", 0.6)
	w.district(8, 4, 34, 43, {"n": [[13.0, 18.0]], "e": [[23.0, 27.0]]}, 4.5, "brick_blue", "cobble_snow", 0.0, "rock_snow")
	for z in [10.0, 18.0, 26.0, 34.0]:
		for x in [13.0, 29.0]:
			w.prop("pillar_broken" if int(z + x) % 5 == 0 else "pillar", Vector3(x, 0, z), 0.0, Vector3(0.8, 0.8, 0.8), true)
		w.deco_box(Vector3(21, 5.8, z), Vector3(17, 0.2, 0.25), "iron", Vector3(0, 0, w.rf(-0.04, 0.04)))
		w.lantern(Vector3(9.6, 0, z + 3), blue, 1.3)
	for z in [14.0, 22.0, 30.0]:
		for x in [17.0, 25.0]:
			w.box(Vector3(x, 0.35, z), Vector3(3.4, 0.7, 1.4), "stone", Vector3.ZERO, true, true)
			for i in 4:
				w.nature("Bush_Common" if i % 2 == 0 else "Fern_1", Vector3(x - 1.2 + i * 0.8, 0.6, z), 0.7)
	w.prop("fountain", Vector3(21, 0, 8), 0.0, Vector3.ONE * 0.6, true)
	w.dungeon("table_long_decorated_A", Vector3(31, 0, 39), 0.0, 0.6, 0.9)
	w.dungeon("shelves", Vector3(33, 1.0, 14), -PI / 2, 0.6)
	w.litter(9, 5, 33, 42, 0, 90, "grass", [Rect2(19, 4, 4, 40)])
	w.enemy("cultist", Vector3(24, 0.1, 10), 0.0)
	w.enemy("knight", Vector3(20, 0.1, 22), 0.0)
	w.item("m_runes2", Vector3(31, 0, 6), "runes", 2600, "Verlorene Seele (2600 Runen)")
	w.npc("tobias", Vector3(30, 0, 38), PI + 0.5)

	# ---- Frostlabyrinth (Nordwest)
	w.district(-60, 82, -24, 122, {"e": [[98.0, 118.0]], "w": [[93.0, 97.0]]}, 4.5, "brick_blue", "snow", 0.0, "rock_snow")
	w.floor_(-28, 104, -24, 110, 0.02, "cobble_snow", 0.5)
	for k in [[-52, 90, -40, 90], [-34, 90, -24, 90], [-44, 98, -32, 98], [-52, 98, -52, 114], [-44, 106, -44, 122], [-36, 106, -36, 114], [-44, 106, -30, 106], [-60, 106, -56, 106]]:
		w.wall(Vector2(k[0], k[1]), Vector2(k[2], k[3]), 0, 3.0, "brick_blue", 0.7)
	for p in [Vector3(-56, 0, 86), Vector3(-28, 0, 86), Vector3(-56, 0, 118), Vector3(-30, 0, 118), Vector3(-40, 0, 114), Vector3(-48, 0, 102)]:
		w.lantern(p, blue, 1.5)
	for i in 14:
		var p = Vector3(w.rf(-58, -28), 0, 83.3 if i % 2 == 0 else 120.7)
		w.prop("icespike", p, w.rf(0, TAU), Vector3.ONE * w.rf(0.5, 1.2), true)
	w.prop("statue_knight", Vector3(-28, 0, 100), PI, Vector3.ONE, true)
	w.litter(-59, 83, -25, 121, 0, 130, "snow")
	w.enemy("wraith", Vector3(-56, 0.1, 94), PI / 2)
	w.enemy("ghoul", Vector3(-40, 0.1, 102), PI / 2)
	w.enemy("assassin", Vector3(-48, 0.1, 118), PI)
	w.enemy("knight", Vector3(-38, 0.1, 86), PI / 2)
	w.chest("m_frostkiste", Vector3(-48, 0, 110), PI, "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.item("m_knives", Vector3(-58, 0, 120), "knives", 8, "Wurfmesser x8")

	# ---- Oberer Sternengarten (Nordost, Höhe 5)
	w.district(34, 112, 72, 150, {"s": [[34.0, 44.0]]}, 4.0, "brick_blue", "cobble_snow", 5.0, "rock_snow")
	w.side(true, 112, 34, 36, [], 4.0, "brick_blue", 5.0)
	w.side(true, 112, 44, 45, [], 4.0, "brick_blue", 5.0)
	w.prop("fountain", Vector3(53, 5, 131), 0.0, Vector3.ONE * 0.9, true)
	for i in 10:
		var a = i * TAU / 10
		w.prop("pillar_broken" if i % 3 == 0 else "pillar", Vector3(53 + sin(a) * 11, 5, 131 + cos(a) * 11), 0.0, Vector3.ONE * 0.75, true)
	for p in [Vector3(38, 5, 146), Vector3(68, 5, 116), Vector3(68, 5, 146), Vector3(46, 5, 116)]:
		w.nature("TwistedTree_1", p, w.rf(0.6, 0.9), -100.0, 0.5)
		w.lantern(p + Vector3(1.8, 0, 0), blue, 1.3)
	w.litter(35, 113, 71, 149, 5.0, 100, "snow")
	w.litter(35, 113, 71, 149, 5.0, 40, "grass")
	w.enemy("gargoyle", Vector3(64, 5.1, 140), PI)
	w.enemy("cultist", Vector3(42, 5.1, 142), PI)
	w.chest("m_sternkiste", Vector3(69, 5, 131), -PI / 2, "glut", 3, "Glutsteine x3")


static func _sturm(w: World):
	w.environment({"top": Color(0.04, 0.05, 0.08), "hor": Color(0.27, 0.31, 0.38), "amb": Color(0.42, 0.47, 0.56), "amb_e": 1.25, "sat": 1.0, 
		"sun": Color(0.75, 0.8, 0.95), "sun_e": 0.85, "sun_rot": Vector3(-0.8, 0.5, 0), "fog": Color(0.2, 0.22, 0.29), "fog_d": 0.012, "exposure": 1.1})
	w.kill_y = -16
	w.floor_(-7, -8, 7, 8, 0, "cobble_wet", 1.5)
	w.cliff(-7, -8, 7, 8, 0, 50)
	w.wall(Vector2(-7, -8), Vector2(7, -8), 0, 6, "brick_dark")
	w.portal(Vector3(0, 0, -7.5), 0.0, "Aschenhort", "hub", "start")
	w.spawn("s_start", Vector3(0, 0.1, -2.5), 0.0)
	w.bonfire("s_fuss", Vector3(-4, 0, 1), "Fuß der Sturmfeste")

	w.floor_(-3, 8, 3, 24, 0, "rock", 1.5)
	w.floor_(-3, 19, 10, 27, 0, "rock", 1.5)
	w.cliff(-3, 8, 10, 27, 0, 45)
	w.stairs(Vector3(10, 0, 23), Vector3(19, 6, 23), 5.0, "rock")
	w.floor_(19, 20, 24, 50, 6, "cobble_wet", 1.0)
	w.cliff(19, 20, 24, 50, 5.6, 45)
	w.wall(Vector2(24, 20), Vector2(24, 50), 6, 3, "brick_dark", 0.8, true)
	w.enemy("hollow", Vector3(1, 0.1, 16))
	w.enemy("dog", Vector3(21, 6.1, 34))
	w.enemy("dog", Vector3(22, 6.1, 37))
	w.enemy("spear", Vector3(21.5, 6.1, 46))
	w.enemy("archer", Vector3(5, 0.1, 25), - PI / 2)
	w.torch(Vector3(2.6, 1.6, 9))
	w.torch(Vector3(23.4, 8.0, 28))
	w.torch(Vector3(23.4, 8.0, 46))

	w.floor_(8, 30, 19, 46, 2.5, "rock", 1.0)
	w.cliff(8, 30, 19, 46, 2.0, 40)
	w.stairs(Vector3(11, 2.5, 39), Vector3(11, 6, 50.2), 3.0, "rock")
	_lost(w, "orin", Vector3(11, 2.5, 33), 0.3, ["chest_leather", "belt_king", "pauldron_dark", "arm_upper_leather", "vambrace_dark", "glove_leather", "greave_dark", "boot_dark"], "Fixing_Kneeling", false, "skin")
	w.prop("anvil", Vector3(11.8, 2.5, 34), 0.3, Vector3.ONE, true)
	w.brazier(Vector3(9.2, 2.5, 33))
	w.chest("s_meisterring", Vector3(17, 2.5, 31.5), 0.0, "ring", "lastring", "Ochsenband (Talisman)")

	w.floor_(-18, 50, 24, 80, 6, "cobble_wet", 1.2)
	w.cliff(-18, 52, 24, 80, 5.6, 45)
	w.wall(Vector2(-18, 50), Vector2(9, 50), 6, 2.0, "brick_dark", 0.8, true)
	w.wall(Vector2(13, 50), Vector2(19, 50), 6, 2.0, "brick_dark", 0.8, true)
	w.side(false, -18, 50, 80, [[62.0, 68.0]], 7.0, "brick_dark", 6.0, 1.0)
	w.wall(Vector2(-18, 80), Vector2(24, 80), 6, 7, "brick_dark", 1.0, true)
	w.wall(Vector2(24, 50), Vector2(24, 61.5), 6, 6, "brick_dark")
	w.wall(Vector2(24, 66.5), Vector2(24, 80), 6, 6, "brick_dark")
	for p in [Vector3(-9, 6, 58), Vector3(-9, 6, 72), Vector3(8, 6, 58), Vector3(8, 6, 72)]:
		w.prop("pillar_broken", p, w.rf(0, TAU), Vector3.ONE * 1.1, true)
	w.prop("statue_knight", Vector3(0, 6, 78), PI, Vector3.ONE * 1.8, true)
	w.enemy("knight", Vector3(-2, 6.1, 68))
	w.enemy("gargoyle", Vector3(-13, 6.1, 75), 2.4)
	w.enemy("cultist", Vector3(16, 6.1, 68))
	w.enemy("hollow", Vector3(-12, 6.1, 55), 0.8)
	w.enemy("hollow", Vector3(12, 6.1, 56), -0.8)
	w.chest("s_scherbe", Vector3(-16, 6, 78), 0.8, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.item("s_glut1", Vector3(-16, 6, 52), "glut", 3, "Glutsteine x3")
	w.brazier(Vector3(-5, 6, 77))
	w.brazier(Vector3(5, 6, 77))

	w.stairs(Vector3(24, 6, 64), Vector3(36, 12, 64), 4.6, "stone")
	w.floor_(36, 58, 44, 110, 12, "cobble_wet", 1.0)
	w.cliff(36, 58, 44, 110, 11.6, 55)
	w.side(false, 44, 58, 110, [[82.0, 88.0]], 1.6, "brick_dark", 12.0, 0.6)
	w.wall(Vector2(36, 58), Vector2(36, 61.5), 12, 1.6, "brick_dark", 0.6, true)
	w.wall(Vector2(36, 66.5), Vector2(36, 96), 12, 1.6, "brick_dark", 0.6, true)
	w.wall(Vector2(36, 58), Vector2(44, 58), 12, 1.6, "brick_dark", 0.6, true)
	w.wall(Vector2(36, 110), Vector2(44, 110), 12, 5, "brick_dark")
	w.box(Vector3(40, 17, 114), Vector3(10, 34, 8), "brick_dark", Vector3.ZERO, false)
	w.enemy("archer", Vector3(40, 12.1, 90))
	w.enemy("spear", Vector3(40, 12.1, 76))
	w.enemy("assassin", Vector3(42, 12.1, 94))
	w.item("s_tropfen", Vector3(42, 12, 60), "tropfen", 1, "Goldene Träne (stärkere Flaschen)")
	w.bonfire("s_wall", Vector3(40, 12, 106), "Wehrgang im Regen")
	for z in [70.0, 86.0, 100.0]:
		w.torch(Vector3(43.3, 13.8, z))

	w.floor_(-4, 97, 8, 103, 12, "cobble_wet", 1.0)
	w.floor_(24, 97, 36, 103, 12, "cobble_wet", 1.0)
	for x in [4.0, 16.0, 28.0]:
		w.box(Vector3(x, -3, 100), Vector3(2.4, 28, 4.5), "brick_dark", Vector3.ZERO, false)
	for z in [97.0, 103.0]:
		w.balustrade(Vector3(-4, 12, z), Vector3(8, 12, z))
		w.balustrade(Vector3(24, 12, z), Vector3(36, 12, z))
	w.enemy("gargoyle", Vector3(30, 12.1, 100), PI / 2)
	w.enemy("knight", Vector3(5, 12.1, 100), PI / 2)

	w.floor_(-20, 90, -4, 112, 12, "cobble_wet", 1.2)
	w.cliff(-20, 90, -4, 112, 11.6, 55)
	w.wall(Vector2(-20, 90), Vector2(-4, 90), 12, 4, "brick_dark", 0.8, true)
	w.wall(Vector2(-20, 90), Vector2(-20, 112), 12, 5, "brick_dark")
	w.wall(Vector2(-4, 90), Vector2(-4, 96.8), 12, 3, "brick_dark")
	w.wall(Vector2(-4, 103.2), Vector2(-4, 112), 12, 3, "brick_dark")
	w.wall(Vector2(-20, 112), Vector2(-13, 112), 12, 6, "brick_dark")
	w.wall(Vector2(-7, 112), Vector2(-4, 112), 12, 6, "brick_dark")
	w.bonfire("s_thron", Vector3(-15, 12, 100), "Vorhof des Throns")
	w.enemy("cultist", Vector3(-9, 12.1, 108))
	w.item("s_runes1", Vector3(-18, 12, 92), "runes", 5000, "Verlorene Seele (5000 Runen)")
	w.prop("statue_angel", Vector3(-17, 12, 110), PI, Vector3.ONE * 1.3, true)

	w.stairs(Vector3(-10, 12, 112), Vector3(-10, 18, 126), 6.0, "stone")
	w.floor_(-13, 126, -7, 133, 18, "cobble_wet", 1.0)
	w.balustrade(Vector3(-13, 18, 126), Vector3(-13, 18, 133))
	w.balustrade(Vector3(-7, 18, 126), Vector3(-7, 18, 133))
	var c = Vector3(-10, 18, 170)
	w.box(Vector3(-10, -12, 170), Vector3(30, 55, 30), "brick_dark", Vector3.ZERO, false)
	w.box(Vector3(-10, -12, 170), Vector3(30, 55, 30), "brick_dark", Vector3(0, PI / 4, 0), false)
	w.arena(c, 31.0, 133.0, {"mat": "brick_dark", "floor": "cobble_wet", "h": 16.0, "door": 8.0, "deco": "throne"})
	for i in 16:
		var a = i * TAU / 16 + TAU / 32
		w.box(c + Vector3(sin(a), 0, cos(a)) * 31.5 + Vector3(0, -22, 0), Vector3(3.0, 42, 3.0), "brick_dark", Vector3(0, a, 0), false)
		if abs(angle_difference(a, PI)) > 0.5:
			w.prop("spire_small", c + Vector3(sin(a), 0, cos(a)) * 36.0 + Vector3(0, -2, 0), a, Vector3.ONE * 1.4)
	w.prop("throne", c + Vector3(0, 0, 24), PI, Vector3.ONE * 2.2, true)
	for x in [-5.0, 5.0]:
		w.prop("statue_angel", c + Vector3(x, 0, 25), PI, Vector3.ONE * 1.4, true)
	for a in [0.55, -0.55, 1.9, -1.9, 1.2, -1.2]:
		w.brazier(c + Vector3(sin(a), 0, cos(a)) * 29.0)
	for i in 36:
		var a = w.rf(0, TAU)
		w.prop("rubble", c + Vector3(sin(a), 0, cos(a)) * w.rf(22, 29), w.rf(0, TAU), Vector3.ONE * w.rf(0.25, 0.7))
	w.fog(Vector3(-10, 18, 135), 8.0, "koenig", c + Vector3(0, 0.1, 10), c, 30.6)
	_liora(w, c + Vector3(0, 0, 16))
	_sturm_wings(w)
	_sturm_way(w)

	var sea = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(900, 900)
	sea.mesh = pm
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.34, 0.36, 0.45)
	m.albedo_texture = Lib.tex("noise.jpg")
	m.uv1_scale = Vector3.ONE * 7.0
	sea.material_override = m
	w.deco.add_child(sea)
	sea.position = Vector3(0, -30, 100)
	w.cloud_sea(Vector3(0, 0, 100), -17.0, Color(0.3, 0.33, 0.42, 0.7), Color(0.2, 0.22, 0.29), 0.0, 520)
	for i in 24:
		var a = i * TAU / 24
		w.prop("rock%d" % (i % 4), Vector3(cos(a) * w.rf(150, 200), -26, 100 + sin(a) * w.rf(150, 210)), w.rf(0, TAU), Vector3(w.rf(8, 16), w.rf(20, 45), w.rf(8, 16)), false, {"stone": "rock_dark"})
	w.prop("spire_big", Vector3(85, -20, 215), 0.0, Vector3.ONE * 3.0)
	w.make_weather("rain")
	var t = Timer.new()
	t.wait_time = 7.0
	t.autostart = true
	w.add_child(t)
	t.timeout.connect( func():
		if G.main == null or G.main.player == null or randf() < 0.35:
			return
		var p = G.main.player.global_position + Vector3(randf_range(-60, 60), -20, randf_range(25, 80))
		Fx.bolt(w, p + Vector3(0, 70, 0), p)
		A.play("thunder-1", -8, randf_range(0.7, 1.0)))

# Hauptweg: Bannerrätsel öffnet die Wehrtreppe, Winde auf der Ostwehr senkt die Brücke
static func _sturm_way(w: World):
	var b1 = ["s_wall", "s_thron"]
	w.barrier("st_wehr", Vector3(24.4, 6, 64), PI / 2, 5.2, 5.8, "gitter", b1)
	w.banner_puzzle("st_wehr", [Vector3(8, 6, 76.5), Vector3(13, 6, 76.5), Vector3(18, 6, 76.5)], [true, false, true],
		["Westbanner", "Mittelbanner", "Ostbanner"], "Die Wachen erkennen das Zeichen. Das Wehrtor zur Treppe hebt sich.", b1)
	w.locked_hint("st_wehr", Vector3(22.8, 6, 64), "Wehrtor untersuchen", "Das Wehrtor gehorcht nur den Bannern an der Nordmauer. Die richtige Stellung kennt der Befehl in der Kaserne, westlich.", b1)
	w.tablet(Vector3(3.0, 6, 75.5), PI, "Signaltafel der Wache", ["Drei Banner, drei Winden. Die falsche Stellung hält das Wehrtor zu.", "Der Befehl des Hauptmanns hängt in der Kaserne im Westen."])
	w.tablet(Vector3(-60, 6, 61), PI, "Befehl des Hauptmanns", ["Wer die Wehrtreppe öffnet, hisst die Banner im Westen und im Osten.", "Das mittlere bleibt unten. Der König will seine Sonne sehen."])
	var b2 = ["s_thron"]
	w.drawbridge("st_bruecke", Vector3(8, 12, 100), Vector3(24, 12, 100), 6.0, b2)
	w.lever("st_bruecke", Vector3(88, 12, 70), "Jenseits des Wehrgangs senkt sich donnernd die Brücke zum Thron.", "Brückenwinde drehen", "winde", b2)
	w.locked_hint("st_bruecke", Vector3(26, 12, 100), "Zur Brücke spähen", "Die Brücke ist hochgezogen. Ihre Ketten führen zur Ostwehr.", b2)
	w.hint(Vector3(30, 12, 100), 6.0, "Die Brücke ist oben. Die Winde steht auf der Ostwehr, hinter dem Wehrgang.")


static func _sturm_wings(w: World):
	for p in [Vector3(36, 13, 96.5), Vector3(36, 13, 103.6), Vector3(-6.2, 19, 132.8), Vector3(-13.8, 19, 132.8)]:
		w.blocker(p, Vector3(0.6 if p.y < 15 else 1.8, 2.0, 1.2 if p.y < 15 else 0.4))
	# ---- Südhof (unterhalb des Tores)
	w.floor_(-12, -4, -7, 2, 0.0, "rock", 1.2)
	w.balustrade(Vector3(-12, 0, -4), Vector3(-7, 0, -4))
	w.balustrade(Vector3(-12, 0, 2), Vector3(-7, 0, 2))
	w.district(-48, -8, -12, 40, {"e": [[-4.0, 2.0]], "w": [[30.0, 34.0]]}, 5.0, "brick_dark", "cobble_wet", 0.0, "rock_dark")
	w.house(-48, 14, -39, 26, 6.0, 0, "brick_dark")
	w.ruin(Vector3(-22, 0, 28), 11, 9)
	w.prop("wreck_siege", Vector3(-30, 0, 8), 0.8, Vector3.ONE, true)
	w.prop("wreck_siege", Vector3(-38, 0, 34), 2.4, Vector3.ONE, true)
	w.prop("cart_burnt", Vector3(-19, 0, 12), 1.0, Vector3.ONE, true)
	for p in [Vector3(-16, 0, -5), Vector3(-44, 0, -4), Vector3(-44, 0, 36), Vector3(-16, 0, 36), Vector3(-30, 0, 20)]:
		w.brazier(p)
	w.edge_dress(-48, -8, -12, 40, 0, 4.0, ["barrel_large", "crates_stacked", "box_large", "keg", "rubble_half"], [Rect2(-18, -6, 8, 10), Rect2(-49, 28.5, 6, 7)])
	w.litter(-47, -7, -13, 39, 0, 130, "stone")
	w.litter(-47, -7, -13, 39, 0, 30, "wood")
	for i in 8:
		w.banner(Vector3(-47.4, 3.5, -4.0 + i * 5.5), PI / 2, "banner_shield_red", 0.9)
	w.enemy("knight", Vector3(-34, 0.1, 18), PI / 2)
	w.enemy("hollow", Vector3(-24, 0.1, 4), PI / 2)
	w.enemy("archer", Vector3(-44, 0.1, 30), PI)
	w.enemy("dog", Vector3(-30, 0.1, 32), PI)
	w.item("s_glut2", Vector3(-45, 0, 38), "glut", 3, "Glutsteine x3")

	# ---- Kaserne (West, Höhe 6)
	w.floor_(-24, 62, -18, 68, 6.0, "cobble_wet", 1.0)
	w.balustrade(Vector3(-24, 6, 62), Vector3(-18, 6, 62))
	w.balustrade(Vector3(-24, 6, 68), Vector3(-18, 6, 68))
	w.district(-70, 44, -24, 110, {"e": [[62.0, 68.0]], "w": [[70.5, 74.5]]}, 6.0, "brick_dark", "cobble_wet", 6.0, "rock_dark")
	# Waffenkammer und Schlafsaal
	w.side(true, 66, -70, -50, [[-61.0, -57.0]], 4.5, "brick_dark", 6.0, 0.7)
	w.side(false, -50, 44, 66, [[53.0, 57.0]], 4.5, "brick_dark", 6.0, 0.7)
	for i in 5:
		for x in [-67.0, -54.0]:
			w.dungeon("bed_floor", Vector3(x, 6, 47.5 + i * 4.0), PI / 2, 0.55, 0.0)
	w.dungeon("table_long_decorated_A", Vector3(-60.5, 6, 55), PI / 2, 0.7, 1.0)
	w.glow(Vector3(-60.5, 9, 55), Color(1.0, 0.62, 0.3), 1.6, 10.0)
	w.side(true, 90, -70, -52, [[-63.0, -59.0]], 4.5, "brick_dark", 6.0, 0.7)
	for i in 7:
		var x = -68.0 + i * 2.6
		w.dungeon("shelf_large", Vector3(x, 7.2, 109.2), PI, 0.55)
		w.prop(["w_longsword", "w_spear", "w_axe", "w_greatsword", "w_maul", "w_claymore", "w_greataxe"][i], Vector3(x, 7.2, 108.3), 0.0)
	w.chest("s_arsenal", Vector3(-67, 6, 106), PI / 2, "glut", 4, "Glutsteine x4")
	for p in [Vector3(-40, 6, 56), Vector3(-40, 6, 74), Vector3(-40, 6, 92)]:
		w.prop("pillar_broken", p, w.rf(0, TAU), Vector3.ONE, true)
	w.ruin(Vector3(-33, 6, 100), 11, 9)
	w.prop("wreck_siege", Vector3(-36, 6, 48), 0.2, Vector3.ONE, true)
	w.prop("gallows", Vector3(-58, 6, 78), PI / 2, Vector3.ONE, true)
	for p in [Vector3(-48, 6, 70), Vector3(-28, 6, 82), Vector3(-48, 6, 96), Vector3(-28, 6, 52), Vector3(-66, 6, 70)]:
		w.brazier(p)
	for i in 9:
		w.banner(Vector3(-69.4, 9.5, 48.0 + i * 7.0), PI / 2, "banner_red" if i % 2 == 0 else "banner_blue", 1.0)
	w.edge_dress(-70, 44, -24, 110, 6, 4.0, ["barrel_large", "crates_stacked", "box_stacked", "barrel_small_stack"], [Rect2(-30, 58, 8, 14)])
	w.litter(-69, 45, -25, 109, 6, 150, "stone")
	w.litter(-69, 45, -25, 109, 6, 30, "wood")
	w.enemy("knight", Vector3(-42, 6.1, 64), PI / 2)
	w.enemy("spear", Vector3(-58, 6.1, 72), PI / 2)
	w.enemy("assassin", Vector3(-60, 6.1, 60), 0.0)
	w.enemy("brute", Vector3(-44, 6.1, 84), PI / 2)
	w.enemy("gargoyle", Vector3(-62, 6.1, 100), PI)
	w.enemy("archer", Vector3(-30, 6.1, 72), PI / 2)
	w.npc("ruprecht", Vector3(-27, 6, 47), 0.6)

	# ---- Ostwehr (Höhe 12)
	w.floor_(44, 82, 52, 88, 12.0, "cobble_wet", 1.0)
	w.balustrade(Vector3(44, 12, 82), Vector3(52, 12, 82))
	w.balustrade(Vector3(44, 12, 88), Vector3(52, 12, 88))
	w.district(52, 52, 92, 116, {"w": [[82.0, 88.0]]}, 4.0, "brick_dark", "cobble_wet", 12.0, "rock_dark")
	for p in [Vector3(58, 12, 58), Vector3(86, 12, 58), Vector3(58, 12, 110), Vector3(86, 12, 110)]:
		w.box(p + Vector3(0, 3.5, 0), Vector3(5, 7, 5), "brick_dark")
		for k in 4:
			w.deco_box(p + Vector3((k % 2) * 3.6 - 1.8, 7.4, (k / 2) * 3.6 - 1.8), Vector3(1.2, 0.9, 1.2), "brick_dark")
		w.torch(p + Vector3(0, 8.4, 0))
	w.prop("statue_angel", Vector3(72, 12, 84), -PI / 2, Vector3.ONE * 2.0, true)
	for i in 10:
		var a = i * TAU / 10
		w.prop("pillar_broken" if i % 2 == 0 else "pillar", Vector3(72 + sin(a) * 13, 12, 84 + cos(a) * 16), a, Vector3.ONE, true)
	w.prop("wreck_siege", Vector3(68, 12, 64), 1.6, Vector3.ONE, true)
	w.prop("wreck_siege", Vector3(80, 12, 102), -0.6, Vector3.ONE, true)
	w.edge_dress(52, 52, 92, 116, 12, 4.0, ["barrel_large", "crates_stacked", "box_large", "rubble_half"], [Rect2(50, 78, 10, 14)])
	w.litter(53, 53, 91, 115, 12, 130, "stone")
	w.enemy("gargoyle", Vector3(84, 12.1, 72), -PI / 2)
	w.enemy("knight", Vector3(76, 12.1, 94), -PI / 2)
	w.enemy("cultist", Vector3(84, 12.1, 90), -PI / 2)
	w.enemy("spear", Vector3(64, 12.1, 74), -PI / 2)
	w.chest("s_scherbe2", Vector3(89, 12, 84), -PI / 2, "scherbe", 1, "Aschenscherbe (+1 Flaschenladung)")
	w.item("s_runes2", Vector3(72, 12, 112), "runes", 6000, "Verlorene Seele (6000 Runen)")
	w.litter(-17, 51, 23, 79, 6, 70, "stone")
	w.litter(37, 60, 43, 108, 12, 30, "stone")


# Liora schläft vor dem Thron, über ihr glüht ihr angehaltener Atem.
static func _liora(w: World, pos: Vector3):
	w.prop("child_bed", pos, 0.0, Vector3.ONE, true)
	var r = w.figure(pos + Vector3(0, 0.6, 0.52), 0.0, Stage.CHILD, "Idle", {"cloth": "cloth_white", "cloth_red": "cloth_white", "fur_white": "fur"}, "skin", true, "", 0.6)
	r.rotation = Vector3(-PI / 2.0, 0, 0)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.22)
	l.light_energy = 1.6
	l.omni_range = 5.0
	l.position = pos + Vector3(0, 1.3, 0)
	l.set_script(load("res://scripts/flicker.gd"))
	w.add_child(l)
