extends Node


const CoopMenu = preload("res://scripts/net/coop_menu.gd")
var _following: = false # Koop: Gebietswechsel kam von einem Mitspieler

const BASE_BONFIRES: = {
	"x_start": ["testland", "Testwiese"], "x_kirche": ["testland", "Vor der Wiesenkirche"], "x_hoch": ["testland", "Über der Klippe"], 
	"r_fuss": ["riss", "Schwelle im Gewitter"], "r_ende": ["riss", "Auge des Sturms"], 
	"hub_fire": ["hub", "Aschenhort"], 
	"t_grab": ["friedhof", "Aufgebrochenes Grab"], "t_tor": ["friedhof", "Vor dem Riegeltor"], 
	"v_tor": ["vorstadt", "Zerfallenes Tor"], "v_brucke": ["vorstadt", "Glockenplatz"], "v_glocke": ["vorstadt", "Verstummter Glockenhof"], 
	"g_tor": ["gruft", "Gruftpforte"], "g_herz": ["gruft", "Herz der Gruft"], "g_mutter": ["gruft", "Wiege der Mutter"], 
	"m_pforte": ["mond", "Mondpforte"], "m_dom": ["mond", "Vorplatz des Mondsdoms"], "m_teich": ["mond", "Stiller Teich"], 
	"f_rand": ["felder", "Feldrand"], "f_dorf": ["felder", "Das verbrannte Dorf"], "f_prinz": ["felder", "Thron aus Asche"], 
	"s_fuss": ["sturm", "Fuß der Sturmfeste"], "s_wall": ["sturm", "Wehrgang im Regen"], "s_thron": ["sturm", "Vorhof des Throns"], 
	"w_rand": ["wald", "Waldrand"], "w_schrein": ["wald", "Selenes Schrein"], "w_klinge": ["wald", "Lichtung der stillen Klinge"], 
	"p_fuss": ["gipfel", "Fuß des Sonnensteigs"], "p_kloster": ["gipfel", "Kloster über den Wolken"], "p_zwillinge": ["gipfel", "Gipfel der Sternwächter"], 
	"k_tor": ["kluft", "Tor der Schattenkluft"], "k_halle": ["kluft", "Die Schattenfeste"], "k_drache": ["kluft", "Drachenhort"], 
}

var BONFIRES: = {}	# Basisliste plus die im Level-Editor gesetzten Glutmale
var world: World = null
var player: Player = null
var cam_rig: GameCamera = null
var fx_root: Node3D
var hud: Hud
var menus: Menus
var cine: Cinematic
var in_game: = false
var busy: = false
var title_cam: Camera3D
var title_t: = 0.0
var preview: Rig = null
var safe_pos: = Vector3.ZERO
var safe_t: = 0.0
var drop_node: Node3D = null
var film: CanvasLayer = null
var watch_t: = 0.0

var live: CanvasLayer = null	# Live-Bearbeiten im Testspiel

func _ready():
	G.main = self
	fx_root = Node3D.new()
	add_child(fx_root)
	film = _make_film()
	add_child(film)
	hud = Hud.new()
	add_child(hud)
	menus = Menus.new()
	add_child(menus)
	cine = Cinematic.new()
	add_child(cine)
	get_window().min_size = Vector2i(960, 600)
	apply_quality()
	LevelContent.reload()
	BONFIRES = LevelContent.bonfires(BASE_BONFIRES)
	if G.editor_test.is_empty():
		to_title()
	else:
		_start_editor_test()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test="):
			G.autotest = true
			var t = load("res://_t/%s.gd" % a.substr(7)).new()
			add_child(t)

# "Hier testen" im Level-Editor: direkt an der Kamerastelle spielen, ohne zu speichern
func _start_editor_test():
	var t: Dictionary = G.editor_test
	if not G.load_game():
		G.new_game("ritter")
	await _start_game(t.area, "")
	player.global_position = t.pos
	player.yaw = t.yaw
	player.rig.rotation.y = t.yaw
	player.fall_start = t.pos.y
	safe_pos = t.pos
	cam_rig.snap()
	_setup_live()
	if String(t.get("play", "")) != "":
		LevelEvents.play_cutscene.call_deferred(world, String(t.play))
	hud.notify("Probelauf aus dem Editor – nichts wird gespeichert. F4: live bearbeiten. F5: zurück zum Editor.", 8.0)

func _setup_live():
	live = load("res://scripts/editor/ed_live.gd").new()
	add_child(live)
	live.setup(self)

func _unhandled_key_input(e):
	if live != null and e.pressed and not e.echo and e.keycode == KEY_F4:
		get_viewport().set_input_as_handled()
		live.toggle()
		return
	if not G.editor_test.is_empty() and e.pressed and e.keycode == KEY_F5:
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		Engine.time_scale = 1.0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		A.music("", 0.2)
		get_tree().change_scene_to_file("res://level_editor.tscn")

func teleport(area: String, target: String, pos: Array = [], fade: = true, banner: = ""):
	if busy or player == null:
		return
	var here: bool = area == "" or area == G.S.area
	if fade:
		busy = true
		set_control(false)
		await hud.fade_to(1.0, 0.35)
	if not here:
		busy = false
		await enter_area(area, target)
		G.save_game()
	var at: Array = []
	if pos.size() >= 3:
		at = [LevelContent.v3(pos), player.yaw]
	elif here and world.spawns.has(target):
		at = world.spawns[target]
	if not at.is_empty():
		player.global_position = at[0]
		player.yaw = at[1]
		player.rig.rotation.y = at[1]
		player.velocity = Vector3.ZERO
		player.fall_start = at[0].y
		safe_pos = at[0]
		cam_rig.snap()
	if banner != "":
		hud.banner(G.t(banner), "", 3.5)
	if fade and here:
		await hud.fade_to(0.0, 0.35)
		set_control(true)
		busy = false

# Vignette und feines Korn über dem 3D-Bild, unter allen Anzeigen
func _make_film() -> CanvasLayer:
	var layer: = CanvasLayer.new()
	layer.layer = -1
	var r: = ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m: = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/film.gdshader")
	r.material = m
	layer.add_child(r)
	return layer

const RESOLUTIONS: = [Vector2i(3840, 2160), Vector2i(2560, 1440), Vector2i(1920, 1080), Vector2i(1600, 900), Vector2i(1366, 768), Vector2i(1280, 720)]

func screen_size() -> Vector2i:
	if DisplayServer.get_name() == "headless":
		return Vector2i(1920, 1080)
	return DisplayServer.screen_get_size()

# Nur Auflösungen, die auf den Bildschirm passen. "native" steht immer zuerst.
func resolution_options() -> Array:
	var s = screen_size()
	var out: = ["native"]
	for r in RESOLUTIONS:
		if r.x <= s.x and r.y <= s.y and r != s:
			out.append("%dx%d" % [r.x, r.y])
	return out

func resolution() -> Vector2i:
	var s = screen_size()
	var id: String = G.cfg.get("res", "native")
	if id == "native" or not resolution_options().has(id):
		return s
	var p = id.split("x")
	return Vector2i(int(p[0]), int(p[1]))

# Vollbild: die Auflösung bestimmt die 3D-Renderauflösung (Menüs bleiben scharf).
# Fenster: die Auflösung ist die Fenstergrösse, höchstens so gross wie die Arbeitsfläche.
var window_set: = ""

func apply_quality():
	var vp = get_viewport()
	Gfx.apply_renderer(vp)
	var scale: float = Gfx.SCALES[Gfx.v("g_scale")]
	if G.cfg.fullscreen:
		scale *= clamp(float(resolution().x) / screen_size().x, 0.35, 1.0)
	vp.scaling_3d_scale = scale
	if world and world.env:
		world.env.adjustment_brightness = float(G.cfg.brightness)
	if world and world.has_node("gfx"):
		world.get_node("gfx").refresh()
	if film:
		film.visible = Gfx.v("g_film") > 0
	if DisplayServer.get_name() == "headless" or G.autotest:
		return
	# Fenster nur anfassen, wenn sich Modus oder Auflösung geändert haben
	var win: = "%s|%s" % [G.cfg.fullscreen, G.cfg.get("res", "native")]
	if win == window_set:
		return
	window_set = win
	var want = DisplayServer.WINDOW_MODE_FULLSCREEN if G.cfg.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)
	if want == DisplayServer.WINDOW_MODE_WINDOWED:
		var use = DisplayServer.screen_get_usable_rect()
		var size = resolution()
		if G.cfg.get("res", "native") == "native":
			size = Vector2i(1600, 900)
		# Platz für die Titelleiste lassen, Seitenverhältnis behalten
		var f = min(1.0, min(float(use.size.x) / size.x, float(use.size.y - 40) / size.y))
		size = Vector2i(int(size.x * f), int(size.y * f))
		DisplayServer.window_set_size(size)
		DisplayServer.window_set_position(use.position + (use.size - size) / 2 + Vector2i(0, 15))

func set_control(v: bool):
	if player:
		player.control = v
		if not v:
			player.buffer = ""

func _clear_fx():
	for c in fx_root.get_children():
		c.queue_free()

func _free_world():
	_clear_fx()
	if player:
		player.lock = null
		player.riposte_target = null
		player.interact_obj = null
	if world:
		for n in world.find_children("*", "", true, false):
			for g in n.get_groups():
				if g in [&"enemy", &"boss", &"interact"]:
					n.remove_from_group(g)
		remove_child(world)
		world.queue_free()
		world = null
	drop_node = null

func _build_world(area: String):
	_free_world()
	world = Areas.build(area)
	add_child(world)
	move_child(world, 0)
	world.finish()

func _drop_player():
	if cam_rig:
		remove_child(cam_rig)
		cam_rig.queue_free()
		cam_rig = null
	if player:
		remove_child(player)
		player.queue_free()
		player = null


func to_title():
	Net.leave()
	var ed = Net.get_node_or_null("editor")
	if ed:
		ed.leave()
	G.slot = G.SAVE_PATH
	in_game = false
	busy = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	_drop_player()
	G.S = {}
	G.new_game("ritter")
	_free_world()
	world = Areas.build("hub")
	add_child(world)
	move_child(world, 0)
	title_cam = Camera3D.new()
	title_cam.fov = 58
	title_cam.far = 900
	add_child(title_cam)
	title_cam.current = true
	title_t = 0.0
	A.music("title")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.0)
	title_menu()

func title_menu():
	_drop_preview()
	var list = []
	if G.has_save():
		list.append({"text": "Fortsetzen", "cb": func(): continue_game()})
	list.append({"text": "Neues Spiel", "cb": func(): class_menu()})
	list.append({"text": "Koop", "cb": func(): CoopMenu.open()})
	list.append({"text": "Steuerung", "cb": func(): menus.controls( func(): title_menu())})
	list.append({"text": "Einstellungen", "cb": func(): menus.settings( func(): title_menu())})
	list.append({"text": "Beenden", "cb": func(): get_tree().quit()})
	menus.show_title(list)
	AutoUpdate.check()
	var msg: String = AutoUpdate.take_message()
	if msg != "":
		hud.notify(msg, 10.0)

func class_menu():
	var list = []
	for id in G.CLASSES:
		var c = G.CLASSES[id]
		var key: String = id
		var s = c.stats
		list.append({"text": c.name, "desc": G.t("%s\nVit %d · Gei %d · Aus %d · Stä %d · Ges %d · Wei %d") % [G.t(c.desc), s.vig, s.mind, s.end, s.str, s.dex, s.int], 
			"cb": func(): confirm_class(key)})
	menus.show_list("Wähle deine Herkunft", list, func(): title_menu(), "Ausrüstung bestimmt deine Gewichtsklasse.", 0.24, false, 0.1, 500)

func _drop_preview():
	if preview:
		preview.queue_free()
		preview = null

func confirm_class(id: String):
	G.new_game(id)
	_drop_preview()
	var S = G.S
	preview = Rig.new()
	preview.alias = Rig.HELD
	add_child(preview)
	preview.outfit(Rig.ARMOR_SETS[S.armor])
	preview.set_weapon(G.WEAPONS[S.weapon].mesh)
	preview.set_shield(G.SHIELDS[S.shield].mesh)
	preview.haltung(G.WEAPONS[S.weapon].mesh, G.SHIELDS[S.shield].mesh)
	preview.position = Vector3(1.6, 0, 3.4)
	preview.rotation.y = -0.15
	preview.play("Sword_Idle", 0.0)
	var c = G.CLASSES[id]
	menus.show_list(c.name, [
		{"text": "Diese Reise beginnen", "cb": func(): start_new(id), "desc": "Ein vorhandener Spielstand wird überschrieben." if G.has_save() else ""}, 
	], func(): class_menu(), G.t("%s\n\nLast: %s (%.0f / %.0f)\nZauber: %s") % [G.t(c.desc), G.t(G.weight_name()), G.equip_weight(), G.max_load(), G.t(G.SPELLS[S.spell].name)], 0.24, false, 0.05, 460)

func start_new(id: String):
	menus.close()
	_drop_preview()
	G.new_game(id)
	# Mit Gräberfeld beginnt die Reise dort; ohne (ältere Welt) gleich im Aschenhort.
	var tutorial: bool = Areas.NAMES.has("friedhof")
	G.S.bonfires = [] if tutorial else ["hub_fire"]
	cine.play(Cutscenes.intro())
	await cine.finished
	Cutscenes.clear()
	if tutorial:
		G.S.bonfire = "t_grab"
		G.S.area = "friedhof"
		await _start_game("friedhof", "t_start")
	else:
		await _start_game("hub", "start")
		hud.help_t = 25.0
	G.save_game()

# Nach Wendel: Zwischensequenz und Ankunft im Aschenhort.
func arrive_at_hub():
	busy = true
	set_control(false)
	player.god = true
	player.lock = null
	if not G.S.bonfires.has("hub_fire"):
		G.S.bonfires.append("hub_fire")
	G.S.bonfire = "hub_fire"
	G.S.area = "hub"
	G.set_flag("tutorial_done")
	G.save_game()
	cine.play(Cutscenes.arrival())
	await cine.finished
	Cutscenes.clear()
	player.full_restore()
	await enter_area("hub", "start")
	hud.help_t = 20.0
	G.save_game()

func continue_game():
	if not G.load_game():
		hud.notify("Spielstand konnte nicht geladen werden.")
		return
	menus.close()
	var b = G.S.bonfire
	var area = BONFIRES[b][0] if BONFIRES.has(b) else "hub"
	await _start_game(area, b)

func _start_game(area: String, spawn: String):
	if menus.open:
		menus.close()
	_drop_player()
	Quests.sync()
	hud.fade.color.a = 1.0
	_drop_preview()
	if title_cam:
		title_cam.queue_free()
		title_cam = null
	_free_world()
	player = Player.new()
	cam_rig = GameCamera.new()
	cam_rig.player = player
	player.cam = cam_rig
	add_child(player)
	add_child(cam_rig)
	in_game = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await enter_area(area, spawn)


func enter_area(area: String, spawn: String):
	if Net.active and not _following:
		Net.go_area(area, spawn)
	_following = false
	busy = true
	set_control(false)
	player.god = true
	_build_world(area)
	G.S.area = area
	G.set_flag("way_" + area)
	if area == "hub" and G.flag("boss_koenig") and not G.flag("boss_geist"):
		var where: = "Über dem Flüsterwald steht ein Gewitter, das nicht weiterzieht." if G.flag("boss_klinge") else "Über dem Flüsterwald zieht ein Gewitter auf. Die stille Klinge wartet noch."
		get_tree().create_timer(5.0).timeout.connect(func(): hud.subtitle(where, 6.0))
	world.respawn()
	if player.state == "sit":
		player.set_state("idle")
		player.rig.restart("Sword_Idle", 0.0)
	player.rest.abort()
	var sp = world.spawns.get(spawn, world.spawns.values()[0])
	player.global_position = sp[0]
	player.yaw = sp[1]
	player.rig.rotation.y = sp[1]
	player.velocity = Vector3.ZERO
	player.fall_start = sp[0].y
	player.was_floor = true
	safe_pos = sp[0]
	_spawn_drop()
	cam_rig.cam.current = true
	cam_rig.snap()
	A.music(Areas.music(area))
	await get_tree().physics_frame
	await get_tree().physics_frame
	hud.banner(LevelContent.area_name(area), "", 3.5)
	busy = false
	player.god = false
	set_control(true)
	if Net.active:
		Net.sync.ask_state()
	await hud.fade_to(0.0, 0.6)

func travel(area: String, spawn: String, rest: = false):
	if busy:
		return
	busy = true
	set_control(false)
	player.god = true
	A.play("magic-1", -4, 0.6)
	await hud.fade_to(1.0, 0.5)
	if rest:
		G.S.bonfire = spawn
		player.full_restore()
	await enter_area(area, spawn)
	G.save_game()


# Übergang zu Fuß: mitten im Gang wird das Nachbargebiet geladen und die Spielfigur
# samt Kamera punktgespiegelt in denselben Gang dort gesetzt (siehe links.gd)
func walk_through(link: Dictionary):
	if busy or player == null or player.dead or world == null or world.area != link.area:
		return
	busy = true
	var q: = Links.local_pos(link.mouth, link.yaw, player.global_position)
	if not Links.inside(q) or q.x <= Links.MID.x + 0.3:
		busy = false
		return
	var to: Array = link.to
	var turn: float = to[2] + PI - link.yaw
	var mirrored: = Vector3(2.0 * Links.MID.x - q.x, q.y, 2.0 * Links.MID.y - q.z)
	var at: = Links.world_pos(to[1], to[2], mirrored)
	var rot: = Basis(Vector3.UP, turn)
	var focus_off: Vector3 = rot * (cam_rig.focus - player.global_position)
	player.lock = null
	_build_world(to[0])
	G.S.area = to[0]
	G.set_flag("way_" + to[0])
	world.respawn()
	player.global_position = at
	player.yaw = wrapf(player.yaw + turn, -PI, PI)
	player.rig.rotation.y = wrapf(player.rig.rotation.y + turn, -PI, PI)
	player.velocity = rot * player.velocity
	player.fall_start = at.y
	player.was_floor = true
	safe_pos = at
	_spawn_drop()
	cam_rig.carry(turn, at, focus_off)
	cam_rig.cam.current = true
	world._physics_process(0.0)
	A.music(Areas.music(to[0]))
	G.save_game()
	await get_tree().physics_frame
	busy = false
	if Net.active:
		Net.go_link(to[0], at, player.yaw)
		Net.sync.ask_state()
	hud.banner(LevelContent.area_name(to[0]), "", 3.5)

func use_bonfire(id: String):
	if busy:
		return
	var first = not G.S.bonfires.has(id)
	if first:
		G.S.bonfires.append(id)
		world.light_bonfire(id)
		A.play("bell-3", -2, 0.8)
		A.play("campfire-1", 0)
		hud.banner("GLUTMAL ENTFACHT", BONFIRES[id][1], 3.0, Color(1.0, 0.75, 0.3))
		C.rumble(0.2, 0.35, 0.9, true)
	world.light_bonfire(id)
	G.S.bonfire = id
	_rest()
	menus.on_close = func():
		if player and not player.dead:
			player.rest.stand()
	menus.bonfire(id)
	player.set_state("sit")
	player.rest.start(id)
	A.play("campfire-1", -4)

func _rest():
	player.full_restore()
	player.lock = null
	_clear_fx()
	world.respawn()
	if Net.active:
		Net.rested(G.S.bonfire)
		Net.sync.ask_state()
	G.save_game()


func talk(id: String, done: = Callable()):
	if not done.is_valid() and Npc.LOOK.has(id):
		var n: Npc = world.get_node_or_null("npc_" + id) if world else null
		if n:
			n.talk()
		else:
			Quests.sync()
			converse(id, "start", null)
		return
	var t = Story.talk(id)
	A.play("select_001", -8, 0.8)
	menus.dialog(t[0], t[1], done)

# Ein Knoten eines Gesprächs; die Antworten führen zum nächsten.
func converse(id: String, key: String, npc: Npc):
	var node = Talk.threat(id) if key == "bedrohen" else Talk.node(id, key)
	var choices = []
	for o in node.o:
		var opt: Array = o
		choices.append([opt[0], func(): choose(id, opt, npc)])
	menus.dialog(node.n, node.l, Callable(), choices)

func choose(id: String, opt: Array, npc: Npc):
	menus.close()
	if opt.size() > 2:
		opt[2].call()
		G.save_game()
	match opt[1]:
		"":
			pass
		"smith":
			menus.smith()
		"shop":
			menus.shop(id)
		"attack":
			if npc and is_instance_valid(npc):
				npc.turn_hostile()
		_:
			converse(id, opt[1], npc)

func give(kind: String, value, label: String):
	var S = G.S
	match kind:
		"knives":
			S.knives += int(value)
		"glut":
			S.glut += int(value)
		"runes":
			G.add_runes(int(value))
		"scherbe":
			S.flask_total += 1
			S.flask_hp += 1
			player.flask_hp += 1
		"tropfen":
			S.flask_pow += 1
		"use":
			Items.add(value)
		"weapon":
			if not S.weapons.has(value):
				S.weapons[value] = 0
		"armor":
			if not S.armors.has(value):
				S.armors[value] = 0
		"shield", "ring", "spell":
			var list: Array = S[kind + "s"]
			if not list.has(value):
				list.append(value)
	A.play("confirmation_001", -4)
	hud.notify(G.t("Erhalten: ") + G.t(label))
	G.save_game()


func player_died():
	if Net.active:
		_coop_down()
		return
	if busy:
		return
	busy = true
	G.S.deaths += 1
	var pos = safe_pos
	if world.boss and is_instance_valid(world.boss) and world.boss.active:
		pos = world.arena_drop_spot(player.global_position)
		world.boss.active = false
	if G.S.runes > 0:
		G.S.drop = {"area": G.S.area, "x": pos.x, "y": pos.y, "z": pos.z, "runes": G.S.runes}
		G.S.runes = 0
	set_control(false)
	A.music("", 1.0)
	hud.sub_t = 0.0
	A.play("you_died", 2, 1.0, 0.0)
	await get_tree().create_timer(1.3).timeout
	hud.banner("DU BIST GESTORBEN", "", 3.6, Color(0.75, 0.08, 0.05))
	G.save_game()
	await get_tree().create_timer(2.8).timeout
	await hud.fade_to(1.0, 0.8)
	var b = G.S.bonfire
	var area = BONFIRES[b][0] if BONFIRES.has(b) else "hub"
	player.full_restore()
	await enter_area(area, b)
	G.save_game()

func _spawn_drop():
	var d = G.S.drop
	if d.is_empty() or d.get("area", "") != G.S.area:
		return
	var n = Interactable.new("Verlorene Runen bergen", Callable(), 0.6)
	world.add_child(n)
	n.position = Vector3(d.x, d.y, d.z)
	var p = Fx.particles(Color(0.45, 1.0, 0.5), 30, 0.08, 1.4, true, "flare.png")
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	p.gravity = Vector3(0, 0.5, 0)
	p.position.y = 0.3
	n.add_child(p)
	var l = OmniLight3D.new()
	l.light_color = Color(0.4, 1.0, 0.5)
	l.light_energy = 1.2
	l.omni_range = 4.0
	l.position.y = 0.6
	n.add_child(l)
	n.action = func():
		G.S.runes += int(G.S.drop.runes)
		hud.notify(G.t("Runen geborgen: %d") % int(G.S.drop.runes))
		G.S.drop = {}
		A.play("magic-1", -4, 1.2)
		n.remove_from_group("interact")
		n.queue_free()
		G.save_game()

func _process(delta):
	if title_cam and world:
		title_t += delta
		var a = 0.35 * sin(title_t * 0.09)
		title_cam.position = Vector3(sin(a) * 9.0, 2.6 + sin(title_t * 0.13) * 0.3, 11.0 - cos(a) * 0.5) if preview == null else Vector3(0.6, 1.7, 7.2)
		title_cam.look_at(Vector3(0, 1.6, -4) if preview == null else Vector3(0.7, 1.1, 2.0), Vector3.UP)
		if preview == null:
			title_cam.position = Vector3(sin(a) * 6.0, 2.8, 12.5)
			title_cam.look_at(Vector3(0, 1.8, -3), Vector3.UP)
		return
	if in_game and world:
		watch_t -= delta
		if watch_t <= 0.0:
			watch_t = 0.3
			_watch_enemies()
	if in_game and player and not busy and not player.dead:
		safe_t -= delta
		if safe_t <= 0 and player.is_on_floor() and player.state != "evade":
			safe_t = 0.6
			var space = player.get_world_3d().direct_space_state
			var ok = true
			for o in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
				var q = PhysicsRayQueryParameters3D.create(player.global_position + o + Vector3(0, 0.6, 0), player.global_position + o + Vector3(0, -1.2, 0), 1)
				if not space.intersect_ray(q):
					ok = false
			if ok:
				safe_pos = player.global_position

func _unhandled_input(e):
	if in_game and not busy and not menus.open and not cine.running and e.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		menus.pause()
	elif in_game and not busy and not menus.open and not cine.running and player and not player.dead and (e.is_action_pressed("inventory") or e.is_action_pressed("quests")):
		get_viewport().set_input_as_handled()
		if e.is_action_pressed("inventory"):
			menus.inventory( func(): menus.close(), true)
		else:
			menus.quest_log( func(): menus.close(), true)
	elif in_game and e is InputEventMouseButton and e.pressed and not menus.open and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and in_game and not busy and not menus.open and not cine.running and not G.autotest:
		menus.pause()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and in_game:
		G.save_game()

func _cam_point(b: Node3D, angle: float, dist: float, h: float) -> Vector3:
	var p = b.global_position + Vector3(sin(b.yaw + angle), 0, cos(b.yaw + angle)) * dist
	var off = p - world.arena_center
	off.y = 0
	var flat = world.arena_center + off.limit_length(world.arena_radius - 0.8)
	return Vector3(flat.x, b.global_position.y + h, flat.z)

func enter_boss(b: Boss, remote: = false):
	if busy:
		return
	if Net.active:
		if player.dead:
			coop_stand_up(false)
		if not remote:
			Net.sync.boss_enter(b)
	busy = true
	set_control(false)
	player.god = true
	A.play("magic-3", -4, 0.5)
	A.music("", 1.0)
	await hud.fade_to(1.0, 0.35)
	if b.id == "drache" and world.has_method("arena_theme"):
		# Schattenkluft-Look (Blender-Landschaft, Aschesturm, leuchtende Schattenadern) gilt
		# fuer Intro und Kampf; der Phasenwechsel entfaellt beim Drachen (nur eine Phase).
		world.arena_theme("kluft")
	_hold_outsiders(true)
	player.global_position = world.arena_entry
	player.face_now(b.global_position - player.global_position)
	player.set_state("idle")
	player.rig.restart("Sword_Idle", 0.0)
	cam_rig.snap()
	b.face_now(player.global_position - b.global_position)
	var info = Boss.info(b.id)
	var seen = G.flag("seen_" + b.id)
	# sonst setzt das Warten des Bosses die Gesten der Zwischensequenz zurück
	b.set_physics_process(false)
	var shots = Cutscenes.boss_short(b) if seen else Cutscenes.boss_intro(b)
	G.set_flag("seen_" + b.id)
	cine.play(shots)
	hud.fade_to(0.0, 0.6)
	if seen:
		A.music(info.music, 0.8)
	await cine.finished
	Cutscenes.clear()
	A.music(info.music, 0.8)
	b.set_physics_process(true)
	b.rig.play(b.d.idle, 0.3)
	cam_rig.cam.current = true
	cam_rig.snap()
	busy = false
	player.god = false
	set_control(true)
	player.lock = b
	b.activate()
	cam_rig.settle()



func _hold_outsiders(hold: bool):
	_clear_fx()
	for e in world.enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		if hold:
			e.aggro = false
			e.chain = null
			e.rig.set_trail(false)
			e.rig.position.y = 0.0
			e.global_position = e.home
			e.velocity = Vector3.ZERO
			e.yaw = e.home_yaw
			e.hp = e.max_hp
			e.poise = e.max_poise
			e.set_state("idle")
			e.rig.play(e.d.idle, 0.0)
			e.process_mode = Node.PROCESS_MODE_DISABLED
			e.remove_from_group("enemy")
		else:
			e.process_mode = Node.PROCESS_MODE_INHERIT
			e.add_to_group("enemy")


func can_skip_boss() -> bool:
	return in_game and not busy and player != null and not player.dead and world != null\
	and world.boss != null and is_instance_valid(world.boss) and not world.boss.dead

func skip_boss():
	if not G.cfg.dev or not can_skip_boss():
		return
	var b = world.boss
	b.transitioning = false
	b.hp = 0
	b.die()

func can_skip_phase() -> bool:
	if not can_skip_boss():
		return false
	var b = world.boss
	return b.active and not b.transitioning and b.has_method("dev_skip_phase")

func skip_phase():
	if G.cfg.dev and can_skip_phase():
		world.boss.dev_skip_phase()

func toggle_god():
	if not G.cfg.dev:
		return
	G.cfg.god = not G.cfg.get("god", false)
	G.save_cfg()
	if G.cfg.god and player and not player.dead:
		player.hp = player.max_hp
	hud.notify(G.t("Unverwundbar: %s") % (G.t("An") if G.cfg.god else G.t("Aus")), 2.0)

func _input(e):
	if not (e is InputEventKey and e.pressed and not e.echo) or menus.open:
		return
	match e.physical_keycode:
		KEY_F4:
			if live == null:	# im Testspiel des Editors schaltet F4 das Live-Bearbeiten
				toggle_god()
		KEY_F7:
			skip_phase()
		KEY_F9:
			skip_boss()

# Rettung, falls man irgendwo festhängt.
func can_unstuck() -> bool:
	if not in_game or busy or cine.running or player == null or player.dead or world == null:
		return false
	var b = world.boss
	return not (b and is_instance_valid(b) and b.active and not b.dead)

func unstuck():
	if not can_unstuck():
		return
	var id: String = G.S.bonfire
	var area: String = BONFIRES[id][0] if BONFIRES.has(id) else "hub"
	if Net.active and area == G.S.area and world.spawns.has(id):
		# im selben Gebiet nur die eigene Figur versetzen
		player.global_position = world.spawns[id][0]
		player.velocity = Vector3.ZERO
		player.fall_start = player.global_position.y
		cam_rig.snap()
		return
	travel(area, id)

func _separate(b: Boss):
	# Der Drache ist 20 m lang: Der Spieler steht fuer die Phase vor seinem Kopf
	if b.id == "drache":
		var vor: Vector3 = b.clamp_arena(b.global_position + b.forward() * 14.0, 2.0)
		player.global_position = Vector3(vor.x, player.global_position.y, vor.z)
		player.face_now(b.global_position - player.global_position)
		return
	var off = player.global_position - b.global_position
	off.y = 0
	if off.length() < 7.0:
		var c = world.arena_center
		var dir = off.normalized() if off.length() > 0.2 else Vector3(0, 0, -1)
		var p = b.global_position + dir * 8.0
		var o = p - c
		o.y = 0
		if o.length() > world.arena_radius - 2.0:
			p = b.global_position + (c - b.global_position).normalized() * 8.0
		p.y = player.global_position.y
		player.global_position = p
	player.face_now(b.global_position - player.global_position)

func boss_phase_cinematic(b: Boss):
	busy = true
	_clear_fx()
	Engine.time_scale = 1.0
	player.god = true
	set_control(false)
	_separate(b)
	player.set_state("idle")
	player.rig.restart("Sword_Idle", 0.2)
	b.face_now(player.global_position - b.global_position)
	var transform = func():
		b.apply_phase_look()
		if b.id == "koenig" and not world.has_method("arena_theme"):
			for i in 10:
				Fx.bolt(fx_root, b.global_position + Vector3(0, 30, 0), b.global_position + Vector3(cos(i * TAU / 10), 0, sin(i * TAU / 10)) * 11.0, Color(1.0, 0.75, 0.4))
			world.env.fog_light_color = Color(0.3, 0.12, 0.08)
			world.env.ambient_light_color = Color(0.55, 0.36, 0.32)
			world.sun.light_color = Color(1.0, 0.55, 0.35)
	A.music("", 0.8)
	cine.play(Cutscenes.boss_phase(b, transform))
	await cine.finished
	Cutscenes.clear()
	var info = Boss.info(b.id)
	var track: String = info.get("music2", info.get("music", ""))
	if int(b.phase) >= 3:
		track = info.get("music3", track)
	A.music(track, 0.5)
	b.rig.play(b.d.idle, 0.3)
	cam_rig.cam.current = true
	cam_rig.snap()
	busy = false
	player.god = false
	set_control(true)
	player.lock = b
	b.end_transition()
	cam_rig.settle()

# Todesstoss: player.gd ruft das auf, wenn b.can_finish() und angegriffen wird.
func boss_finisher(b: Boss, remote: = false):
	if busy or player == null or player.dead or b == null or not is_instance_valid(b) or b.dead:
		return
	if Net.active and not remote:
		Net.sync.finisher(b)
	busy = true
	set_control(false)
	player.god = true
	player.lock = null
	menus.close()
	_clear_fx()
	Engine.time_scale = 1.0
	player.velocity = Vector3.ZERO
	player.set_state("idle")
	A.music("", 0.6)
	var y: float = player.global_position.y
	b.set_physics_process(false)
	# Rens Wolkenarena ist sehr hell, sonst ueberstrahlt der Todesstoss
	var env = world.env
	var exposure: float = env.tonemap_exposure
	if b.id == "klinge":
		env.tonemap_exposure = exposure * 0.65
	cine.play(Cutscenes.boss_finisher(b))
	await cine.finished
	Cutscenes.clear()
	if is_instance_valid(env):
		env.tonemap_exposure = exposure
	if not is_instance_valid(b) or player == null:
		busy = false
		return
	player.global_position.y = y
	player.rig.position.y = 0.0
	player.fall_start = y
	player.face_now(b.global_position - player.global_position)
	player.rig.restart("Sword_Idle", 0.2)
	cam_rig.cam.current = true
	cam_rig.snap()
	busy = false
	b.set_physics_process(true)
	if b.has_method("finish"):
		b.finish()
	else:
		b.hp = 0
		b.die()
	# er liegt schon: nicht noch einmal aufstehen und fallen
	if is_instance_valid(b) and b.rig.ap.is_playing():
		b.rig.ap.advance(30.0)
	if not busy:
		player.god = false
		set_control(true)

func boss_defeated(b: Boss):
	if Net.active and player.dead:
		coop_stand_up(false)
	busy = true
	_clear_fx()
	player.god = true
	set_control(false)
	player.lock = null
	A.music("", 0.6)
	# Der Blitzgeist braucht keine Fanfare: sein letzter Schlag friert sofort ein
	if b.id != "geist":
		A.play("victory", 0, 1.0, 0.0)
	var info = Boss.info(b.id)
	G.set_flag(info.get("flag", "boss_" + b.id))
	world.open_passages()
	G.add_runes(int(info.get("runes", 5000)))
	G.S.glut += int(info.get("glut", 3))
	var reward: String = info.get("weapon", "")
	if G.WEAPONS.has(reward) and not G.S.weapons.has(reward):
		give("weapon", reward, G.WEAPONS[reward].name)
	if b.id == "wendel":
		if not G.S.bonfires.has("hub_fire"):
			G.S.bonfires.append("hub_fire")
		G.S.bonfire = "hub_fire"
		G.S.area = "hub"
		G.set_flag("tutorial_done")
	Quests.sync()
	G.save_game()
	if b.id == "geist" or Net.active:
		# Koop: keine Zeitlupe, die anderen laufen in Echtzeit weiter
		Engine.time_scale = 1.0
		await get_tree().process_frame
	else:
		Engine.time_scale = 0.25
		await get_tree().create_timer(1.2, true, false, true).timeout
		Engine.time_scale = 1.0
	cine.play(Cutscenes.boss_death(b))
	await cine.finished
	Cutscenes.clear()
	if world.has_method("reset_arena_theme"):
		world.reset_arena_theme()
	b.rig.visible = false
	cam_rig.cam.current = true
	cam_rig.snap()
	b.visible = false
	b.remove_from_group("enemy")
	if b.id == "wendel":
		arrive_at_hub()
		return
	_hold_outsiders(false)
	if world.fog_gate:
		world.fog_gate.queue_free()
		world.fog_gate = null
	C.rumble_double(0.35, 0.55, 0.3, 0.18)
	hud.banner(G.t("FEIND BESIEGT"), G.t("+%d Runen") % int(info.get("runes", 5000)), 4.5, Color(1.0, 0.82, 0.35))
	A.music(Areas.music(G.S.area), 3.0)
	busy = false
	player.god = false
	set_control(true)
	if info.get("final", b.id == "koenig"):
		await get_tree().create_timer(4.0).timeout
		ending()
		return
	var bid: String = info.get("bonfire", "")
	if bid != "" and not world.bonfire_nodes.has(bid):
		var title: String = info.get("bonfire_title", BONFIRES[bid][1] if BONFIRES.has(bid) else "Glutmal")
		world.bonfire(bid, world.arena_center + Vector3(0, 0, 9), title)
	G.save_game()

const ENDINGS: = [
	["evening", "", "Den Abend kommen lassen", "Die Sonne darf untergehen. Liora darf schlafen, und alle mit ihr."],
	["breath", "", "Die Krone aufsetzen", "Ihr Atem bleibt. Noch einen Tag."],
	["stern", "end_stern", "Sie unter die Sterne tragen", "Morwens Sternenglas: Die Sonne wird befreit, und niemand muss im Dunkeln allein sein."],
	["mond", "end_mond", "Das Pferd zwischen sie stellen", "Heddas Verzeihung: Vater und Kinder sitzen zusammen, einen ersten und letzten Abend lang."],
	["usurp", "end_usurp", "Den Thron nehmen", "Kein Abend, niemals. Wer widerspricht, brennt."],
]

func ending_choices() -> Array:
	return ENDINGS.filter( func(e): return e[1] == "" or G.flag(e[1]))

func ending():
	busy = true
	set_control(false)
	menus.back_cb = Callable()
	if Net.is_client():
		hud.notify("Der Gastgeber entscheidet über das Ende …", 30.0)
		return
	var list = []
	for e in ending_choices():
		var id: String = e[0]
		list.append({"text": e[2], "desc": e[3], "cb": func(): _end_story(id)})
	menus.show_list("Die Sonnenkrone ist dein", list, Callable(), "Fünf Zacken, eine Entscheidung.", 0.5, false, 0.5, 560)

func _ending_shots(id: String) -> Array:
	match id:
		"breath":
			return Cutscenes.ending_breath()
		"stern":
			return Cutscenes.ending_stern()
		"mond":
			return Cutscenes.ending_mond()
		"usurp":
			return Cutscenes.ending_usurp()
	return Cutscenes.ending_evening()

func _end_story(id: String):
	Net.ending(id)
	menus.close()
	set_control(false)
	G.set_flag("done")
	G.set_flag("ending_" + id)
	G.S.bonfire = "hub_fire"
	G.save_game()
	cine.play(_ending_shots(id))
	await cine.finished
	Cutscenes.clear()
	cine.slides([G.t("Spielzeit %d Minuten · Tode: %d · Stufe %d") % [int(G.S.time / 60), G.S.deaths, G.S.level],
		"CROWN OF ASHES\n\nDanke fürs Spielen.\nQuellen der verwendeten Assets stehen in der Datei CREDITS.txt."])
	await cine.finished
	to_title()

# Minibosse melden, gelegentliche Beute von Gegnern.
func _watch_enemies():
	for e in world.enemies:
		if not is_instance_valid(e) or not e.dead or e.has_meta("looted"):
			continue
		e.set_meta("looted", true)
		if Quests.MINIBOSSES.has(e.type):
			G.set_flag("mini_" + e.type)
			Quests.sync()
			G.save_game()
		elif not String(e.type).begins_with("npc_") and randf() < 0.14:
			var id: String = ["heilkraut", "heilkraut", "heilkraut", "brandkrug", "bitterwurz", "blutharz", "eisensalbe", "mondtau", "frostflakon", "aschebeutel"].pick_random()
			give("use", id, Items.DATA[id].name)


# ---------- Koop ----------
func _wait_free():
	while busy or cine.running:
		await get_tree().process_frame

# Gast: nach der Begrüßung in die Welt des Gastgebers
func coop_enter(w: Dictionary, area: String):
	menus.close()
	var flags: Dictionary = {}
	for f in G.S.flags:
		if not Net.shared_flag(f):
			flags[f] = G.S.flags[f]
	flags.merge(w.flags, true)
	G.S.flags = flags
	G.S.bonfires = w.bonfires.duplicate()
	G.S.bonfire = w.bonfire
	G.S.quests = w.quests.duplicate()
	G.S.drop = {} if G.S.drop.get("area", "") == "" else G.S.drop
	G.S.area = area
	_following = true
	await _start_game(area, String(w.bonfire))
	G.save_game()
	# neben den Gastgeber stellen, sobald er zu sehen ist
	for i in 90:
		await get_tree().physics_frame
		if not Net.active or busy:
			return
		var host = Net.remotes.get(1)
		if host != null and is_instance_valid(host) and host.visible:
			_stand_beside(host)
			return

func _stand_beside(other: Node3D):
	player.global_position = other.global_position + Vector3(0.9, 0.2, 0.4)
	player.velocity = Vector3.ZERO
	player.fall_start = player.global_position.y
	safe_pos = player.global_position
	cam_rig.snap()

# Ein Mitspieler hat das Gebiet gewechselt: die Gruppe bleibt zusammen
func coop_follow(area: String, spawn: String, at: Vector3, yaw: float):
	if not in_game:
		return
	await _wait_free()
	if not Net.active or not in_game:
		return
	var walked: = at != Vector3.INF
	if walked and G.S.area == area:
		return
	if menus.open:
		menus.close()
	if player.dead:
		coop_stand_up(false)
	player.lock = null
	busy = true
	set_control(false)
	player.god = true
	await hud.fade_to(1.0, 0.25 if walked else 0.4)
	if walked:
		_build_world(area)
		G.S.area = area
		G.set_flag("way_" + area)
		world.respawn()
		player.global_position = at + Vector3(0.0, 0.1, 0.0)
		player.yaw = yaw
		player.rig.rotation.y = yaw
		player.velocity = Vector3.ZERO
		player.fall_start = at.y
		safe_pos = at
		_spawn_drop()
		cam_rig.cam.current = true
		cam_rig.snap()
		A.music(Areas.music(area))
		await get_tree().physics_frame
		busy = false
		player.god = false
		set_control(true)
		Net.sync.ask_state()
		G.save_game()
		hud.banner(LevelContent.area_name(area), "", 3.5)
		await hud.fade_to(0.0, 0.4)
	else:
		_following = true
		await enter_area(area, spawn)
		G.save_game()

# Jemand hat gerastet: alle werden geheilt, die Welt wird neu bevölkert
func coop_rest(id: String):
	await _wait_free()
	if not Net.active or not in_game or world == null:
		return
	if not G.S.bonfires.has(id):
		G.S.bonfires.append(id)
	G.S.bonfire = id
	world.light_bonfire(id)
	if player.dead:
		coop_stand_up(false)
	player.full_restore()
	player.lock = null
	_clear_fx()
	world.respawn()
	Net.sync.ask_state()
	G.save_game()

# Meine Figur fällt: liegen bleiben, bis jemand hilft oder alle fallen
func _coop_down():
	G.S.deaths += 1
	var pos = safe_pos
	if world.boss and is_instance_valid(world.boss) and world.boss.active:
		pos = world.arena_drop_spot(player.global_position)
	if G.S.runes > 0:
		G.S.drop = {"area": G.S.area, "x": pos.x, "y": pos.y, "z": pos.z, "runes": G.S.runes}
		G.S.runes = 0
		_spawn_drop()
	if menus.open:
		menus.close()
	set_control(false)
	A.play("you_died", 2, 1.0, 0.0)
	G.save_game()
	Net.sync.local_down()

func coop_stand_up(beside: bool):
	if player == null or not player.dead:
		return
	player.dead = false
	if beside:
		player.full_restore()
		for p in Net.players():
			if p != player and not p.dead:
				_stand_beside(p)
				break
	else:
		player.hp = player.max_hp * 0.4
		player.set_state("idle")
		player.rig.restart("Sword_Idle", 0.2)
	player.iframes = 2.0
	if not busy:
		set_control(true)

# Alle liegen: zurück ans Glutmal, der Bosskampf beginnt von vorn
func coop_wipe():
	await _wait_free()
	if not in_game or world == null:
		return
	busy = true
	set_control(false)
	if world.boss and is_instance_valid(world.boss):
		world.boss.active = false
	A.music("", 1.0)
	hud.banner("ALLE GEFALLEN", "", 3.0, Color(0.75, 0.08, 0.05))
	await get_tree().create_timer(2.6).timeout
	await hud.fade_to(1.0, 0.8)
	var b = G.S.bonfire
	var area = BONFIRES[b][0] if BONFIRES.has(b) else "hub"
	player.full_restore()
	player.dead = false
	_following = true
	await enter_area(area, b)
	G.save_game()

func coop_ending(id: String):
	await _wait_free()
	Net.leave()
	busy = true
	set_control(false)
	_end_story(id)
