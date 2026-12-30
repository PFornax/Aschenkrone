# Koop-Menüs im Hauptmenü: hosten, beitreten, Figur wählen.
extends RefCounted


static func open() -> void:
	var m = G.main
	var list: Array = []
	list.append({"text": "Spiel hosten", "desc": "Du lädst ein. Deine Welt, bis zu vier Spieler.", "cb": func(): host_choice()})
	list.append({"text": "Spiel beitreten", "desc": "Mit dem Code oder der Adresse deines Gastgebers.", "cb": func(): join_choice()})
	m.menus.show_list("Koop", list, func(): m.title_menu(), "Bis zu vier Spieler.", 0.24, false, 0.2, 500)


static func host_choice() -> void:
	var m = G.main
	var list: Array = []
	list.append({"text": "Über das Internet (Epic)", "desc": "Freunde treten mit einem sechsstelligen Code bei." if Net.epic_available() else "Noch nicht eingerichtet, siehe docs/KOOP.md.", "disabled": not Net.epic_available(), "cb": func(): host_character(true)})
	list.append({"text": "Im selben Netzwerk (LAN)", "desc": "Freunde treten mit deiner IP-Adresse bei.", "cb": func(): host_character(false)})
	m.menus.show_list("Spiel hosten", list, func(): open(), "", 0.24, false, 0.2, 500)


static func host_character(epic: bool) -> void:
	var m = G.main
	var list: Array = []
	if G.has_save(G.COOP_HOST_PATH):
		list.append({"text": "Koop-Welt fortsetzen", "cb": func(): start_host(epic, "coop", "")})
	if G.has_save():
		list.append({"text": "Einzelspieler-Stand mitnehmen", "desc": "Spielt mit einer Kopie weiter. Dein Einzelspieler-Stand bleibt unverändert. Eine vorhandene Koop-Welt wird ersetzt.", "cb": func(): start_host(epic, "single", "")})
	list.append({"text": "Neue Koop-Welt", "desc": "Fängt von vorne an. Eine vorhandene Koop-Welt wird ersetzt.", "cb": func(): class_choice(func(id): start_host(epic, "new", id), func(): host_character(epic))})
	m.menus.show_list("Spielstand", list, func(): host_choice(), "", 0.24, false, 0.2, 560)


static func class_choice(done: Callable, back: Callable) -> void:
	var list: Array = []
	for id in G.CLASSES:
		var key: String = id
		list.append({"text": G.CLASSES[id].name, "desc": G.CLASSES[id].desc, "cb": func(): done.call(key)})
	G.main.menus.show_list("Wähle deine Herkunft", list, back, "", 0.24, false, 0.2, 500)


static func _busy_screen(text: String) -> void:
	G.main.menus.show_list("Koop", [], Callable(), text, 0.3, false, 0.4, 520)


static func _error(msg: String) -> void:
	G.slot = G.SAVE_PATH
	G.main.menus.show_list("Koop", [], func(): open(), msg, 0.3, false, 0.4, 560)


static func start_host(epic: bool, source: String, cls: String) -> void:
	var m = G.main
	_busy_screen("Raum wird geöffnet …")
	var err: String = await Net.host(epic)
	if err != "":
		_error(err)
		return
	m.menus.close()
	if source == "new":
		G.slot = G.COOP_HOST_PATH
		await m.start_new(cls)
	else:
		if not G.load_game(G.COOP_HOST_PATH if source == "coop" else G.SAVE_PATH):
			Net.leave()
			_error("Spielstand konnte nicht geladen werden.")
			return
		G.slot = G.COOP_HOST_PATH
		var b = G.S.bonfire
		await m._start_game(m.BONFIRES[b][0] if m.BONFIRES.has(b) else "hub", b)
		G.save_game()
	invite_hint()


static func invite_text() -> String:
	if Net.epic:
		return G.t("Raum-Code: %s") % Net.room_code
	var ips: Array = []
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) >= 16 and int(a.get_slice(".", 1)) <= 31):
			ips.append(a)
	return G.t("Deine Adresse: %s") % (", ".join(ips) if not ips.is_empty() else "?")


static func invite_hint() -> void:
	G.main.hud.notify(invite_text(), 12.0)


static func join_choice() -> void:
	var m = G.main
	var list: Array = []
	if G.has_save(G.COOP_GUEST_PATH):
		list.append({"text": "Mit meiner Koop-Figur", "cb": func(): join_target("coop", "")})
	if G.has_save():
		list.append({"text": "Mit einer Kopie meiner Einzelspieler-Figur", "desc": "Dein Einzelspieler-Stand bleibt unverändert.", "cb": func(): join_target("single", "")})
	list.append({"text": "Mit neuer Figur", "cb": func(): class_choice(func(id): join_target("new", id), func(): join_choice())})
	m.menus.show_list("Spiel beitreten", list, func(): open(), "Welche Figur willst du spielen?", 0.24, false, 0.2, 560)


static func join_target(source: String, cls: String) -> void:
	var menus = G.main.menus
	menus._begin(0.4, false)
	menus.back_cb = func(): join_choice()
	var v = menus._panel(0.3, 520)
	v.add_theme_constant_override("separation", 10)
	menus._header(v, "Spiel beitreten")
	menus._label(v, "Raum-Code oder IP-Adresse des Gastgebers", 18, UI.DIM)
	var edit := LineEdit.new()
	edit.placeholder_text = "ABC234 / 192.168.0.10"
	edit.text = String(G.cfg.get("coop_target", ""))
	edit.custom_minimum_size = Vector2(0, 44)
	v.add_child(edit)
	var go := Button.new()
	go.text = "Beitreten"
	go.custom_minimum_size = Vector2(0, 42)
	v.add_child(go)
	var back := Button.new()
	back.text = "Zurück"
	back.custom_minimum_size = Vector2(0, 42)
	back.pressed.connect(func(): join_choice())
	v.add_child(back)
	var run := func(): start_join(source, cls, edit.text)
	go.pressed.connect(run)
	edit.text_submitted.connect(func(_t): run.call())
	edit.grab_focus.call_deferred()


static func start_join(source: String, cls: String, target: String) -> void:
	target = target.strip_edges()
	if target == "":
		return
	G.cfg["coop_target"] = target
	G.save_cfg()
	# Ein Code hat sechs Zeichen ohne Punkt und geht über Epic, alles andere ist eine Adresse
	var epic := target.length() == 6 and not target.contains(".") and target.to_lower() != "localh"
	if source == "new":
		G.new_game(cls)
	elif not G.load_game(G.COOP_GUEST_PATH if source == "coop" else G.SAVE_PATH):
		_error("Spielstand konnte nicht geladen werden.")
		return
	G.slot = G.COOP_GUEST_PATH
	_busy_screen("Verbinde …")
	var err: String = await Net.join(epic, target)
	if err != "":
		_error(err)
		return
	if not Net.failed.is_connected(_refused):
		Net.failed.connect(_refused)
	Net.say_hello()
	await G.main.get_tree().create_timer(10.0).timeout
	if Net.active and not Net.welcomed:
		Net.leave()
		_error("Der Gastgeber antwortet nicht.")


static func _refused(msg: String) -> void:
	_error(msg)
