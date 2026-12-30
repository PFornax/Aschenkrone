class_name DevMenu
# Entwicklermenü. Nur erreichbar, wenn der Entwicklermodus in den Einstellungen
# bestätigt eingeschaltet wurde.

const CATS: = [["weapon", "Waffen"], ["armor", "Rüstungen"], ["shield", "Schilde"], ["ring", "Talismane"], ["spell", "Zauber"], ["use", "Verbrauch"], ["key", "Questgegenstände"], ["other", "Anderes"]]
const OTHER: = [["runes", 10000, "10000 Runen"], ["glut", 10, "10 Glutsteine"], ["knives", 20, "20 Wurfmesser"], ["scherbe", 1, "Aschenscherbe (Flasche mehr)"], ["tropfen", 1, "Träne (stärkere Flasche)"]]

static func open(m: Menus):
	if not G.cfg.dev:
		return
	var main = G.main
	var list: = []
	list.append({"text": "Kreativ-Inventar", "desc": "Alle Gegenstände nach Kategorien durchsuchen und hinzufügen.", "cb": func(): categories(m)})
	list.append({"text": G.t("Unverwundbar: %s  [F4]") % (G.t("An") if G.cfg.get("god", false) else G.t("Aus")), "desc": G.t("Kein Schaden, kein Tod, auch nicht durch Stürze."), "cb": func():
		main.toggle_god()
		open(m)})
	list.append({"text": G.t("Geheimnisse anzeigen: %s") % (G.t("An") if G.cfg.get("dev_show", false) else G.t("Aus")), "desc": G.t("Markiert Scheinwände, Truhen, Gegenstände und andere Interaktionen durch Wände hindurch."), "cb": func():
		G.cfg.dev_show = not G.cfg.get("dev_show", false)
		G.save_cfg()
		open(m)})
	if main.world != null:
		list.append({"text": "Alle Rätsel lösen", "desc": "Öffnet alle Tore und Gitter und stellt alle Schalter, Winden und Rätsel richtig.", "cb": func():
			main.world.solve_puzzles()
			open(m)})
	if main.can_skip_phase():
		list.append({"text": "Bossphase überspringen  [F7]", "desc": "Löst die nächste Phase aus; in der letzten Phase den Tod.", "cb": func():
			m.close()
			main.skip_phase()})
	if main.can_skip_boss():
		list.append({"text": "Boss überspringen  [F9]", "desc": "Besiegt den Boss dieses Gebiets sofort, mit Belohnung.", "cb": func():
			m.close()
			main.skip_boss()})
	list.append({"text": "Testgegend: Grünland", "desc": "Wiesen und Klippen aus dem neuen Fels, mit Kirche und Gegnern.", "cb": func():
		m.close()
		main.travel("testland", "x_beginn")})
	list.append({"text": "Reisen (alle Glutmale)", "desc": "Springt an jedes Glutmal, auch an noch nicht entzündete.", "cb": func(): travel(m)})
	list.append({"text": "Bosse zurücksetzen", "desc": "Besiegte Bosse stehen wieder auf. Ändert den Spielstand!", "cb": func(): reset_bosses(m)})
	m.show_list("Entwickler", list, func(): m.pause(), "Nur zum Testen.", 0.5, true, 0.55, 520)

static func categories(m: Menus):
	var list: = []
	for c in CATS:
		var id: String = c[0]
		list.append({"text": c[1], "cb": func(): items(m, id, 1)})
	m.show_list("Kreativ-Inventar", list, func(): open(m), "", 0.5, true, 0.55, 420)

static func items(m: Menus, cat: String, qty: int):
	var list: = []
	var countable: = cat == "use" or cat == "key"
	if countable:
		var next: int = {1: 5, 5: 20, 20: 1}[qty]
		list.append({"text": G.t("Menge: %d  (ändern)") % qty, "cb": func(): items(m, cat, next)})
	var table: Dictionary = {"weapon": G.WEAPONS, "armor": G.ARMORS, "shield": G.SHIELDS, "ring": G.RINGS, "spell": G.SPELLS}.get(cat, {})
	if cat == "other":
		for o in OTHER:
			var e: Array = o
			list.append({"text": e[2], "cb": func():
				G.main.give(e[0], e[1], e[2])
				items(m, cat, qty)})
	elif countable:
		for id in Items.DATA:
			if Items.DATA[id].kind != cat:
				continue
			var key: String = id
			list.append({"text": "%s  (%d)" % [G.t(Items.DATA[key].name), Items.count(key)], "desc": Items.DATA[key].desc, "cb": func():
				Items.add(key, qty)
				G.save_game()
				items(m, cat, qty)})
	else:
		var owned = G.S[cat + "s"]
		for id in table:
			if id == "none":
				continue
			var key: String = id
			list.append({"text": G.t(table[key].name) + ("  (im Besitz)" if owned.has(key) else ""), "desc": table[key].get("desc", ""), "disabled": owned.has(key), "cb": func():
				G.main.give(cat, key, table[key].name)
				items(m, cat, qty)})
	var title: = ""
	for c in CATS:
		if c[0] == cat:
			title = c[1]
	m.show_list(title, list, func(): categories(m), "Klick fügt hinzu.", 0.5, true, 0.55, 520)

static func travel(m: Menus):
	var list: = []
	for id in G.main.BONFIRES:
		var key: String = id
		var b: Array = G.main.BONFIRES[key]
		list.append({"text": "%s  –  %s" % [G.t(LevelContent.area_name(b[0])), G.t(b[1])], "cb": func():
			m.close()
			G.main.travel(b[0], key)})
	m.show_list("Reisen", list, func(): open(m), "", 0.5, true, 0.55, 560)

static func reset_bosses(m: Menus):
	var list: = [{"text": "Ja, alle Bosse zurücksetzen", "cb": func():
		for f in G.S.flags.keys():
			if String(f).begins_with("boss_"):
				G.S.flags.erase(f)
		G.save_game()
		m.close()
		G.main.travel(G.S.area, G.S.bonfire)}]
	m.show_list("Bosse zurücksetzen?", list, func(): open(m), "Ausrüstung und Runen bleiben.", 0.5, true, 0.55, 460)

# Markierungen für versteckte Dinge (vom HUD gezeichnet)
static func markers(hud, k: float):
	var cam: Camera3D = hud.get_viewport().get_camera_3d()
	var p = G.main.player
	if cam == null:
		return
	for n in hud.get_tree().get_nodes_in_group("interact"):
		var at: Vector3 = n.global_position + Vector3(0, 1.0, 0)
		var dist: float = at.distance_to(p.global_position)
		if dist > 80.0 or cam.is_position_behind(at):
			continue
		var secret: bool = n.is_in_group("secret")
		var col: = Color(1.0, 0.35, 0.9) if secret else Color(0.5, 1.0, 0.6)
		var sp: Vector2 = cam.unproject_position(at) / k
		hud.c.draw_arc(sp, 9, 0, TAU, 16, col, 2.0)
		hud._text(sp + Vector2(0, -14), "%s%s  %d m" % [G.t("GEHEIM: ") if secret else "", G.t(n.prompt), int(dist)], 13, col, HORIZONTAL_ALIGNMENT_CENTER, 320)
