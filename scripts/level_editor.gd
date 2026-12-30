extends Node
const Lang = preload("res://scripts/editor/ed_lang.gd")
# Level-Editor (Szene res://level_editor.tscn).
#
# Das Gebiet wird wie im Spiel aus dem Code gebaut; alle Änderungen liegen als Daten
# daneben (scripts/editor/ed_doc.gd) und werden in maps/<gebiet>_edits.json gespeichert.

const LevelEdits = preload("res://scripts/world/level_edits.gd")
const LevelMesh = preload("res://scripts/world/level_mesh.gd")
const Doc = preload("res://scripts/editor/ed_doc.gd")
const Prefs = preload("res://scripts/editor/ed_prefs.gd")
const T = preload("res://scripts/editor/ed_theme.gd")
const F = preload("res://scripts/editor/ed_fields.gd")
const C = preload("res://scripts/editor/ed_catalog.gd")
const Visuals = preload("res://scripts/editor/ed_visuals.gd")
const ViewModes = preload("res://scripts/editor/ed_view.gd")
const Gizmo = preload("res://scripts/editor/ed_gizmo.gd")
const Inspector = preload("res://scripts/editor/ed_inspector.gd")
const Dialogs = preload("res://scripts/editor/ed_dialogs.gd")
const Browser = preload("res://scripts/editor/ed_browser.gd")
const CutscenePanel = preload("res://scripts/editor/ed_cutscene.gd")
const AnimView = preload("res://scripts/editor/ed_anim.gd")
const EditorSync = preload("res://scripts/net/editor_sync.gd")

const VOLUMES = ["teleport", "event", "wall", "passage", "hint"]
const ACTORS = ["enemy", "boss", "npc"]
const FIXED_SCALE = ["bonfire", "chest", "lever", "item", "light"]

# Das Welt-Skript und einige Spielknoten greifen auf G.main zu; diese Platzhalter
# verhindern Fehler, solange das Gebiet nur angezeigt wird.
class CineStub:
	var running := false

var player = null
var cam_rig = null
var hud = null
var menus = null
var fx_root: Node3D
var cine := CineStub.new()
var busy := false
var in_game := false
var BONFIRES := {}

var prefs = Prefs.new()
var doc = Doc.new()
var visuals = Visuals.new()
var view
var gizmo
var inspector
var dialogs
var thumbs

var world: World = null
var camera: Camera3D
var cam_yaw := 0.0
var cam_pitch := -0.3
var pivot_dist := 10.0
var held := {}
var flying := false
var orbiting := false
var panning := false

var selection: Array = []
var active := ""
var hidden_ids: Dictionary = {}
var tool_mode := "move"
var xf: Dictionary = {}			# laufendes Verschieben/Drehen/Skalieren
var hitbox_edit := false
var face_edit := false
var face_sel := -1
var extrude: Dictionary = {}		# laufendes Herausziehen einer Fläche
var box_from = null				# Auswahlrahmen: Startpunkt
var press_pos := Vector2.ZERO
var right_press := Vector2.ZERO
var last_click := Vector2(-999, -999)
var clipboard: Array = []
var face_cache: Dictionary = {}

var ui_theme: Theme
var ui_scale := 1.0
var layer: CanvasLayer
var root_ui: Control
var sub: SubViewport
var sub_box: SubViewportContainer
var overlay: Control
var menubar: MenuBar
var outliner: Tree
var outliner_search: LineEdit
var dock: VSplitContainer
var outliner_box: VBoxContainer
var status_label: Label
var info_label: Label
var modal_label: Label
var title_label: Label
var mode_buttons: Array = []
var tool_buttons: Dictionary = {}
var start_screen: Control
var sel_lines: MeshInstance3D
var sel_mat: StandardMaterial3D

var lines_dirty := true
var outliner_dirty := false
var name_cache: Dictionary = {}
var pending: Dictionary = {}
var browser: PanelContainer
var cine_panel: PanelContainer
var phase_view: Dictionary = {}	# laufende Bossphasen-Vorschau {id, phase, holder}
var env_dirty := false
var grid_center := Vector3.INF
var autosave_t := 0.0
var loading := false
var coop						# gemeinsames Bearbeiten (editor_sync.gd)
var coop_state: Dictionary = {}	# Gast: vom Gastgeber empfangener Stand zum Laden
var old_window := {}


func _ready():
	# Der Editor ist durchgehend deutsch, auch wenn das Spiel auf Englisch steht
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var back: Dictionary = G.editor_test	# Rückkehr aus dem Testspiel
	G.editor_test = {}
	G.S = {}
	G.new_game("ritter")
	G.main = self
	prefs.load_file()
	Lang.set_lang(String(prefs.v("language")))
	_setup_window()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	A.music("", 0.2)
	ui_theme = T.make()
	fx_root = Node3D.new()
	LevelContent.reload()
	BONFIRES = LevelContent.bonfires(preload("res://scripts/main.gd").BASE_BONFIRES)
	_build_ui()
	Lang.watch(self)
	sub.add_child(fx_root)
	camera = Camera3D.new()
	camera.near = 0.1
	sub.add_child(camera)
	camera.current = true
	view = ViewModes.new()
	add_child(view)
	gizmo = Gizmo.new()
	gizmo.visible = false
	sub.add_child(gizmo)
	sel_mat = StandardMaterial3D.new()
	sel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sel_mat.vertex_color_use_as_albedo = true
	sel_mat.no_depth_test = true
	sel_mat.disable_fog = true
	sel_mat.render_priority = 50
	sel_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sel_lines = MeshInstance3D.new()
	sel_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sub.add_child(sel_lines)
	thumbs = Visuals.Thumbs.new()
	add_child(thumbs)
	dialogs = Dialogs.new()
	add_child(dialogs)
	dialogs.setup(self)
	doc.changed.connect(_on_doc_changed)
	coop = Net.get_node_or_null("editor")
	if coop == null:
		coop = EditorSync.new()
		coop.name = "editor"
		Net.add_child(coop)
	coop.attach(self)
	tool_mode = "move"
	apply_prefs()
	_show_start()
	if back.has("cam"):
		_reopen.call_deferred(back)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--area="):
			open_area(a.substr(7))
		elif a.begins_with("--test="):
			var t = load("res://_t/%s.gd" % a.substr(7)).new()
			add_child(t)


# Nach dem Testspiel wieder dasselbe Gebiet mit derselben Kamera zeigen
func _reopen(back: Dictionary) -> void:
	pending = back
	await open_area(back.area)
	camera.global_position = back.cam[0]
	cam_yaw = back.cam[1]
	cam_pitch = back.cam[2]
	camera.rotation = Vector3(cam_pitch, cam_yaw, 0)
	pivot_dist = back.cam[3]


func _setup_window():
	var w := get_window()
	old_window = {"mode": w.mode, "scale_mode": w.content_scale_mode, "factor": w.content_scale_factor, "title": w.title}
	get_tree().auto_accept_quit = false
	w.title = Lang.t("Crown of Ashes – Level-Editor")
	if w.mode != Window.MODE_MAXIMIZED and DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty():
		w.mode = Window.MODE_MAXIMIZED
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	w.min_size = Vector2i(1100, 650)
	_apply_window_mode()
	_apply_scale()


func _apply_window_mode():
	if DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().is_empty():
		return
	var w := get_window()
	var full := w.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if bool(prefs.v("fullscreen")) != full:
		w.mode = Window.MODE_FULLSCREEN if prefs.v("fullscreen") else Window.MODE_MAXIMIZED


func toggle_fullscreen() -> void:
	prefs.put("fullscreen", not prefs.v("fullscreen"))
	_apply_window_mode()


func set_ui_scale(v: float) -> void:
	prefs.put("ui_scale", v)
	_apply_scale()
	lines_dirty = true


func _apply_scale():
	var s := float(prefs.v("ui_scale"))
	if s <= 0.1:
		s = DisplayServer.screen_get_scale()
		if s <= 1.01:
			s = DisplayServer.screen_get_dpi() / 96.0
		# Große Bildschirme ohne Windows-Skalierung (z. B. 1440p bei 100 %): etwas größer
		s = maxf(s, snappedf(DisplayServer.screen_get_size().y / 1080.0, 0.25))
		s = clampf(s, 1.0, 2.0)
	ui_scale = s
	get_window().content_scale_factor = s


func _exit_tree():
	if coop != null and is_instance_valid(coop):
		coop.detach()
	var w := get_window()
	if not old_window.is_empty():
		w.content_scale_mode = old_window.scale_mode
		w.content_scale_factor = old_window.factor
		w.title = old_window.title
	get_tree().auto_accept_quit = true
	if G.main == self:
		G.main = null


func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		held.clear()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_guard("Editor beenden?", func(): get_tree().quit())


# ================================================================ Oberfläche

func _build_ui():
	layer = CanvasLayer.new()
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = T.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	root_ui = VBoxContainer.new()
	root_ui.theme = ui_theme
	root_ui.add_theme_constant_override("separation", 0)
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root_ui)

	# ---- Kopfleiste: Menüs, Titel, Ansicht, Testen
	var top := PanelContainer.new()
	root_ui.add_child(top)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	top.add_child(bar)
	menubar = MenuBar.new()
	menubar.flat = false
	menubar.prefer_global_menu = false
	bar.add_child(menubar)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp)
	title_label = F.label("")
	title_label.add_theme_font_override("font", T.font(650))
	title_label.clip_text = true
	title_label.custom_minimum_size.x = 250
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(title_label)
	var group := ButtonGroup.new()
	var names := ["Draht", "Schattiert", "Material", "Spiel"]
	for i in 4:
		var b := F.button(names[i], set_view.bind(i + 1))
		b.toggle_mode = true
		b.button_group = group
		bar.add_child(b)
		mode_buttons.append(b)
	bar.add_child(VSeparator.new())
	bar.add_child(F.button("▶ Testen", func(): test_here(), "An dieser Stelle spielen, ohne zu speichern (F5 führt zurück)"))

	# ---- Mitte: Werkzeuge | 3D-Ansicht | Outliner und Inspektor
	var over_browser := VSplitContainer.new()
	over_browser.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_ui.add_child(over_browser)
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 0)
	over_browser.add_child(mid)
	var tools := PanelContainer.new()
	mid.add_child(tools)
	var tv := VBoxContainer.new()
	tools.add_child(tv)
	for t in [["select", "Auswahl", "Nur auswählen"], ["move", "Bewegen", "Pfeile; Taste %s" % prefs.combo_of("move")], ["rotate", "Drehen", "Ringe; Taste %s" % prefs.combo_of("rotate")], ["scale", "Skalieren", "Würfel; Taste %s" % prefs.combo_of("scale")]]:
		var b := F.button(t[1], set_tool.bind(t[0]), t[2])
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(76, 30)
		tv.add_child(b)
		tool_buttons[t[0]] = b
	tv.add_child(HSeparator.new())
	tv.add_child(F.button("+ Neu", func(): open_add_menu(), "Hinzufügen (Shift+A)"))
	tv.add_child(F.button("Assets", func(): show_browser(not browser.visible), "Content-Browser: Assets und Materialien"))

	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(split)
	sub_box = SubViewportContainer.new()
	sub_box.stretch = true
	sub_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_box.focus_mode = Control.FOCUS_CLICK
	split.add_child(sub_box)
	sub = SubViewport.new()
	sub.msaa_3d = Viewport.MSAA_2X
	sub.handle_input_locally = false
	sub.gui_disable_input = true
	sub_box.add_child(sub)
	sub_box.gui_input.connect(_on_view_input)
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_overlay)
	sub_box.add_child(overlay)
	modal_label = F.label("")
	modal_label.position = Vector2(10, 8)
	modal_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	modal_label.add_theme_font_override("font", T.font(600))
	overlay.add_child(modal_label)

	cine_panel = CutscenePanel.new()
	cine_panel.visible = false
	split.add_child(cine_panel)

	dock = VSplitContainer.new()
	dock.custom_minimum_size.x = 390
	split.add_child(dock)
	var op := PanelContainer.new()
	op.size_flags_vertical = Control.SIZE_EXPAND_FILL
	op.size_flags_stretch_ratio = 0.6
	dock.add_child(op)
	outliner_box = VBoxContainer.new()
	op.add_child(outliner_box)
	outliner_search = LineEdit.new()
	outliner_search.placeholder_text = Lang.t("Szene durchsuchen …")
	outliner_search.clear_button_enabled = true
	outliner_search.text_changed.connect(func(_t): refresh_outliner())
	outliner_box.add_child(outliner_search)
	outliner = Tree.new()
	outliner.hide_root = true
	outliner.select_mode = Tree.SELECT_MULTI
	outliner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outliner.focus_mode = Control.FOCUS_CLICK
	outliner.multi_selected.connect(func(_i, _c, _s): _outliner_pick.call_deferred())
	outliner.item_activated.connect(focus_selection)
	outliner_box.add_child(outliner)
	var ip := PanelContainer.new()
	ip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock.add_child(ip)
	inspector = Inspector.new()
	ip.add_child(inspector)
	inspector.setup(self)

	browser = Browser.new()
	browser.visible = false
	over_browser.add_child(browser)
	sub_box.set_drag_forwarding(Callable(), _can_drop, _drop)

	var bottom := PanelContainer.new()
	root_ui.add_child(bottom)
	var bh := HBoxContainer.new()
	bottom.add_child(bh)
	status_label = F.label("")
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.clip_text = true
	bh.add_child(status_label)
	info_label = F.label("", true)
	bh.add_child(info_label)

	refresh_menus()


# ---- Menüs

func _menu(name: String, items: Array) -> void:
	var m := PopupMenu.new()
	m.name = name
	menubar.add_child(m)
	menubar.set_menu_title(menubar.get_menu_count() - 1, Lang.t(name))
	var calls := {}
	var n := 0
	for it in items:
		if it == null:
			m.add_separator()
			continue
		if it[1] is PopupMenu:
			m.add_child(it[1])
			m.add_submenu_node_item(it[0], it[1])
			continue
		var text_: String = it[0]
		var combo: String = prefs.combo_of(it[2]) if it.size() > 2 else ""
		if combo != "":
			text_ += "    " + combo
		m.add_item(text_, n)
		calls[n] = it[1]
		n += 1
	m.id_pressed.connect(func(id): calls[id].call())


func _submenu(items: Array) -> PopupMenu:
	var m := PopupMenu.new()
	for i in items.size():
		m.add_item(items[i][0], i)
	m.id_pressed.connect(func(id): items[id][1].call())
	return m


func refresh_menus() -> void:
	for c in menubar.get_children():
		menubar.remove_child(c)
		c.queue_free()
	var areas: Array = []
	for a in Areas.all_names():
		areas.append([Lang.t(LevelContent.area_name(a)), switch_area.bind(a)])
	_menu("Datei", [
		["Gebiet öffnen", _submenu(areas)],
		["Neues Gebiet …", func(): dialogs.new_area()],
		["Dieses Gebiet löschen …", func(): if world: dialogs.delete_area()],
		["Speichern", save, "save"], null,
		["Asset importieren …", func(): dialogs.import_asset(), "import"],
		["Material importieren …", func(): dialogs.import_material()], null,
		["Hier testen", func(): test_here(), "test"],
		["Zum Spiel (Hauptmenü)", func(): _guard("Zum Spiel wechseln?", _to_game)],
		["Editor beenden", func(): _guard("Editor beenden?", func(): get_tree().quit())]])
	_menu("Bearbeiten", [
		["Rückgängig", undo, "undo"], ["Wiederholen", redo, "redo"], null,
		["Kopieren", copy_selection, "copy"], ["Einfügen", paste, "paste"], ["Duplizieren", duplicate_selection, "duplicate"], ["Löschen", delete_selection, "delete"], null,
		["Alles auswählen", select_all, "select_all"], ["Auswahl aufheben", select.bind([]), "select_none"], null,
		["Einstellungen …", func(): dialogs.settings()], ["Tastenkürzel …", func(): dialogs.keymap()]])
	var adds: Array = [["Suchen …", func(): open_add_menu(), "add"], null]
	var forms: Array = []
	for s in C.SHAPES:
		forms.append([s[1], add_shape.bind(s[0])])
	adds.append(["Grundform", _submenu(forms)])
	for g in [["Gegner", "enemy", C.enemies()], ["Boss", "boss", C.bosses()], ["NPC", "npc", C.npcs()]]:
		var list: Array = []
		for e in g[2]:
			list.append([e[1], add_entry.bind({"type": g[1], "sub": e[0], "name": e[1]})])
		adds.append([g[0], _submenu(list)])
	for e in C.GAMEPLAY:
		adds.append([e[1], add_entry.bind({"type": e[0], "sub": "", "name": e[1]})])
	adds.append(null)
	adds.append(["Content-Browser", func(): show_browser(true), "assets"])
	_menu("Hinzufügen", adds)
	_menu("Objekt", [
		["Verschieben", start_transform.bind("move"), "move"], ["Drehen", start_transform.bind("rotate"), "rotate"], ["Skalieren", start_transform.bind("scale"), "scale"], null,
		["Gruppieren", group_selection, "group"], ["Gruppe lösen", ungroup_selection, "ungroup"],
		["Gruppen-Ursprung: Mitte", set_origin.bind("center")], ["Gruppen-Ursprung: aktives Objekt", set_origin.bind("active")], null,
		["Hitbox bearbeiten", toggle_hitbox_edit, "edit_hitbox"], ["Flächenauswahl", toggle_face_mode, "face_mode"], ["Extrudieren", start_extrude, "extrude"],
		["Auf den Boden setzen", drop_to_floor, "drop"],
		["Drehung und Größe zurücksetzen", reset_transform], null,
		["Verstecken", hide_selection, "hide"], ["Alles zeigen", unhide_all, "unhide"], ["Fokussieren", focus_selection, "focus"]])
	_menu("Ansicht", [
		["Drahtgitter", set_view.bind(1), "view_wire"], ["Schattiert", set_view.bind(2), "view_solid"], ["Material", set_view.bind(3), "view_material"], ["Wie im Spiel", set_view.bind(4), "view_game"], null,
		["Raster", toggle_pref.bind("grid"), "toggle_grid"], ["Hitboxen", toggle_pref.bind("hitboxes"), "toggle_hitboxes"], ["Namen", toggle_pref.bind("labels"), "toggle_labels"], ["Event-/Teleport-Boxen", toggle_pref.bind("triggers")], null,
		["Von oben", look_from.bind("top"), "view_top"], ["Von vorne", look_from.bind("front"), "view_front"], ["Von der Seite", look_from.bind("side"), "view_side"], null,
		["Einrasten", toggle_pref.bind("snap"), "toggle_snap"], ["Achsen des Objekts (lokal)", toggle_pref.bind("local_axes"), "toggle_local"], null,
		["Outliner zeigen", toggle_pref.bind("show_outliner")], ["Inspektor zeigen", toggle_pref.bind("show_inspector")], null,
		["Animationsvorschau …", func(): show_animations()],
		["Sprache / Language", _submenu([["Deutsch", set_language.bind("de")], ["English", set_language.bind("en")]])],
		["Vollbild", toggle_fullscreen, "fullscreen"],
		["Größe der Oberfläche", _submenu([["Automatisch", set_ui_scale.bind(0.0)], ["75 %", set_ui_scale.bind(0.75)], ["100 %", set_ui_scale.bind(1.0)], ["125 %", set_ui_scale.bind(1.25)], ["150 %", set_ui_scale.bind(1.5)], ["175 %", set_ui_scale.bind(1.75)], ["200 %", set_ui_scale.bind(2.0)]])]])
	_menu("Karte", [
		["Himmel, Wetter, Atmosphäre …", func(): if world: dialogs.atmosphere()],
		["Glutmal-Reihenfolge …", func(): if world: dialogs.bonfire_order()],
		["Ortsnamen …", func(): if world: dialogs.area_names()],
		["Cutscenes …", func(): show_cutscenes(true)]])
	if coop != null:
		_menu("Koop", coop.menu_items())
	_menu("Hilfe", [["Kurzanleitung", func(): dialogs.help(), "help"]])


func _show_start() -> void:
	start_screen = ColorRect.new()
	start_screen.color = T.BG
	start_screen.theme = ui_theme
	start_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(start_screen)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	start_screen.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	center.add_child(v)
	var t := F.label("Level-Editor")
	t.add_theme_font_override("font", T.font(700))
	t.add_theme_font_size_override("font_size", 28)
	v.add_child(t)
	v.add_child(F.label("Gebiet wählen", true))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	for a in Areas.all_names():
		var b := F.button(Lang.t(LevelContent.area_name(a)), open_area.bind(a))
		b.custom_minimum_size = Vector2(240, 44)
		if a == prefs.v("last_area"):
			b.add_theme_color_override("font_color", T.ACCENT)
		grid.add_child(b)
	v.add_child(F.button("Koop beitreten …", func(): coop.ask_join()))
	v.add_child(F.button("Zurück zum Spiel", _to_game))


func status(text: String) -> void:
	status_label.text = Lang.t(text)


# ================================================================ Gebiet laden und speichern

func switch_area(a: String) -> void:
	_guard("Gebiet wechseln?", open_area.bind(a))


func open_area(a: String) -> void:
	# Als Gast bestimmt der Gastgeber das Gebiet
	var from_host := not coop_state.is_empty()
	var host_game = coop_state.get("game")
	if not from_host and coop != null and coop.is_guest():
		if pending.is_empty():
			status("Das Gebiet wechselt nur der Gastgeber.")
			return
		host_game = pending.get("stash", {}).get("game")
	if host_game != null:
		LevelContent._game = host_game.duplicate(true)
	if loading or not Areas.all_names().has(a):
		return
	loading = true
	dialogs.close()
	cancel_transform()
	status(Lang.t("Lade %s …") % Lang.t(LevelContent.area_name(a)))
	if start_screen:
		start_screen.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	name_cache.clear()
	_close_world()
	G.S = {}
	G.new_game("ritter")
	G.main = self
	LevelContent.reload()
	var shared: Dictionary = coop_state
	coop_state = {}
	if host_game != null:
		LevelContent._game = host_game.duplicate(true)
		BONFIRES = LevelContent.bonfires(preload("res://scripts/main.gd").BASE_BONFIRES)
		refresh_menus()
	MatLib.clear_cache()
	world = Areas.build_for_editor(a)
	sub.add_child(world)
	_freeze(world)
	doc.load_world(a, world, shared.get("data"))
	if not pending.is_empty():
		# Zurück aus dem Testspiel: ungespeicherter Stand samt Rückgängig-Liste
		doc.unstash(pending.get("stash", {}))
		LevelContent._game = doc.game.duplicate(true)
	visuals = Visuals.new()
	visuals.setup(world)
	visuals.adopt(doc)
	view.setup(world, sub)
	for id in doc.recs.keys():
		var rec: Dictionary = doc.recs[id]
		var b = doc.base.get(id)
		# Nur anfassen, was eine eigene Darstellung braucht oder geändert wurde
		if b == null or rec != b or (rec.kind == "ent" and not visuals.entries.has(id)):
			visuals.sync(doc, id)
	_apply_env()
	if not pending.is_empty():
		_apply_live(pending.get("live", {}))
		pending = {}
	_setup_camera_from_spawn()
	prefs.put("last_area", a)
	grid_center = Vector3.INF
	lines_dirty = true
	refresh_outliner()
	inspector.rebuild()
	_update_title()
	status(Lang.t("%s geladen. %s öffnet „Hinzufügen“, F1 die Kurzanleitung.") % [Lang.t(LevelContent.area_name(a)), prefs.combo_of("add")])
	loading = false
	if coop != null:
		coop.area_opened(not shared.is_empty())


func _freeze(n: Node) -> void:
	for c in n.get_children():
		if c is Timer:
			c.stop()
			c.autostart = false
		Visuals._freeze(c)
	n.set_process(false)
	n.set_physics_process(false)


func _close_world() -> void:
	clear_boss_phase()
	if cine_panel != null and cine_panel.visible:
		show_cutscenes(false)
	selection.clear()
	active = ""
	hidden_ids.clear()
	hitbox_edit = false
	face_edit = false
	face_sel = -1
	extrude = {}
	modal_label.text = ""
	face_cache.clear()
	gizmo.visible = false
	sel_lines.mesh = null
	if world != null:
		view.restore()
		if view.gfx != null and is_instance_valid(view.gfx) and view.gfx.get_parent() == null:
			view.gfx.free()
		for n in [view.studio_light, view.grid, view.lines]:
			if is_instance_valid(n):
				n.queue_free()
		for n in world.find_children("*", "", true, false):
			for g in [&"interact", &"enemy", &"boss"]:
				if n.is_in_group(g):
					n.remove_from_group(g)
		sub.remove_child(world)
		world.queue_free()
		world = null
		view.world = null


func _apply_env() -> void:
	env_dirty = false
	if world == null:
		return
	view.restore()
	if view.gfx != null and is_instance_valid(view.gfx):
		if view.gfx.get_parent():
			view.gfx.get_parent().remove_child(view.gfx)
		view.gfx.queue_free()
		view.gfx = null
	for n in ["WorldEnvironment", "Sun"]:
		var old := world.get_node_or_null(n)
		if old:
			world.remove_child(old)
			old.queue_free()
	world.edits = {"env": doc.env}
	world.environment(world.env_opts.duplicate(true))
	view.game_env = world.get_node("WorldEnvironment").environment
	var kind := String(doc.env.get("weather", ""))
	if kind != "":
		world.set_weather(kind)
	else:
		world.set_weather("none")
		for k in world.weather_kinds:
			world.make_weather(k, true)
	view.apply(int(prefs.v("view_mode")))


func remat() -> void:
	view.restore()
	for id in doc.recs:
		if not doc.recs[id].mat.is_empty():
			visuals.sync(doc, id)
	view.apply(view.mode)
	if browser.visible:
		browser.refresh()
	inspector.rebuild.call_deferred()


func queue_env() -> void:
	env_dirty = true


func save() -> bool:
	if world == null:
		return false
	get_viewport().gui_release_focus()
	cancel_transform()
	if coop != null and coop.is_guest():
		coop.request_save()
		status("Speichern beim Gastgeber angefragt.")
		return true
	if not doc.save():
		status(Lang.t("Speichern fehlgeschlagen (siehe Ausgabe)."))
		return false
	BONFIRES = LevelContent.bonfires(preload("res://scripts/main.gd").BASE_BONFIRES)
	_update_title()
	status(Lang.t("Gespeichert: maps/%s_edits.json (%d Änderungen).") % [doc.area, doc.change_count()])
	if coop != null:
		coop.saved()
	return true


# Vor dem Verlassen nach ungespeicherten Änderungen fragen
func _guard(title: String, action: Callable) -> void:
	get_viewport().gui_release_focus()
	if world == null or not doc.dirty() or (coop != null and coop.is_guest()):
		action.call()
		return
	dialogs.confirm(title, "Es gibt ungespeicherte Änderungen.", "Speichern und weiter", func():
		if save():
			action.call(), "Verwerfen", func():
		doc.saved_revision = doc.revision
		action.call())


func _to_game() -> void:
	_close_world()
	G.main = null
	G.S = {}
	get_tree().change_scene_to_file("res://main.tscn")


# Spielt den aktuellen Stand, ohne ihn zu speichern
func test_here(play := "") -> void:
	if world == null:
		return
	get_viewport().gui_release_focus()
	cancel_transform()
	var pos := view_point()
	if camera.global_position.distance_to(pos) > 60.0:
		pos = camera.global_position
	var fwd := -camera.global_basis.z
	G.editor_test = {"area": doc.area, "pos": pos + Vector3(0, 0.2, 0), "yaw": atan2(fwd.x, fwd.z),
		"cam": [camera.global_position, cam_yaw, cam_pitch, pivot_dist], "stash": doc.stash(),
		"play": play, "data": JSON.parse_string(JSON.stringify(doc.to_data())), "game": doc.game.duplicate(true)}
	_to_game()


# Sprache wechseln: Editor neu aufbauen, ungespeicherter Stand und Kamera bleiben erhalten
func set_language(id: String) -> void:
	if id == String(prefs.v("language")):
		return
	prefs.put("language", id)
	if world != null:
		cancel_transform()
		G.editor_test = {"area": doc.area, "cam": [camera.global_position, cam_yaw, cam_pitch, pivot_dist],
			"stash": doc.stash(), "game": doc.game.duplicate(true)}
	get_tree().change_scene_to_file.call_deferred("res://level_editor.tscn")


# Änderungen, die während des Testspiels gemacht wurden, als einen Schritt übernehmen
func _apply_live(live: Dictionary) -> void:
	var ids: Array = live.keys().filter(func(i): return doc.recs.has(i))
	if ids.is_empty():
		return
	var before: Dictionary = doc.snapshot(ids)
	for id in ids:
		var c: Dictionary = live[id]
		for k in ["p", "r", "s", "deleted"]:
			if c.has(k):
				doc.recs[id][k] = c[k]
	doc.commit("Im Testspiel geändert", before)


func _update_title() -> void:
	if world == null:
		title_label.text = ""
		return
	title_label.text = "%s%s" % ["● " if doc.dirty() else "", Lang.t(LevelContent.area_name(doc.area))]


# ================================================================ Änderungen

func change(label: String, ids: Array, action: Callable, merge := false) -> void:
	doc.edit(label, ids, action, merge)


func _on_doc_changed(ids: Array, meta: bool) -> void:
	if world == null:
		return
	face_cache.clear()
	_clamp_face()
	# Kopien übernehmen die Originalmaterialien, nicht die der Ansicht
	view.restore()
	for id in ids:
		visuals.sync(doc, id)
	view.apply(view.mode)
	if not phase_view.is_empty():
		if phase_view.id in ids:
			show_boss_phase.call_deferred(phase_view.id, phase_view.phase)
		_phase_visibility()
	_apply_labels()
	lines_dirty = true
	outliner_dirty = true
	if meta and doc.env != world.edits.get("env", {}):
		queue_env()
	inspector.update_transform()
	_update_title()


func undo() -> void:
	if xf.size() > 0:
		cancel_transform()
		return
	get_viewport().gui_release_focus()
	var l: String = doc.undo()
	_after_history(Lang.t("Rückgängig: ") + l if l != "" else "Nichts rückgängig zu machen.")


func redo() -> void:
	get_viewport().gui_release_focus()
	var l: String = doc.redo()
	_after_history(Lang.t("Wiederholt: ") + l if l != "" else "Nichts zu wiederholen.")


func _after_history(text: String) -> void:
	selection = selection.filter(func(i): return doc.alive(i))
	face_cache.clear()
	_clamp_face()
	queue_env()
	refresh_outliner()
	inspector.rebuild.call_deferred()
	if cine_panel.visible:
		cine_panel.refresh.call_deferred()
	status(text)


# ================================================================ Auswahl

func select(ids: Array, new_active := "") -> void:
	selection = []
	for i in ids:
		if doc.alive(i) and not selection.has(i):
			selection.append(i)
	active = new_active if new_active in selection else (selection.back() if not selection.is_empty() else "")
	hitbox_edit = false
	face_edit = false
	face_sel = -1
	extrude = {}
	lines_dirty = true
	get_viewport().gui_release_focus()
	inspector.rebuild.call_deferred()
	_sync_outliner_selection()


func _with_group(id: String, alt: bool) -> Array:
	var g: Dictionary = doc.group_of(id)
	if alt or g.is_empty():
		return [id]
	return g.members.filter(func(m): return doc.alive(m))


func click_select(id: String, shift: bool, alt: bool) -> void:
	if id == "":
		if not shift:
			select([])
		return
	var ids := _with_group(id, alt)
	if not shift:
		select(ids, id)
		return
	var all: Array = selection.duplicate()
	if id in all and id == active:
		for i in ids:
			all.erase(i)
		select(all)
	else:
		for i in ids:
			if not all.has(i):
				all.append(i)
		select(all, id)


func select_all() -> void:
	select(doc.recs.keys().filter(func(i): return doc.alive(i) and not hidden_ids.has(i) and doc.recs[i].type != "collider"))


func show_record(id: String) -> void:
	if doc.alive(id):
		select([id])
		focus_selection()


# ---- Treffer unter der Maus

func _ray(mouse: Vector2) -> Array:
	return [camera.project_ray_origin(mouse), camera.project_ray_normal(mouse)]


func _faces(mesh: Mesh) -> PackedVector3Array:
	if not face_cache.has(mesh):
		face_cache[mesh] = mesh.get_faces()
	return face_cache[mesh]


# Ausdehnung der unsichtbaren Quader (Teleporter, Wände, Hinweise …)
func vol_size(rec: Dictionary) -> Vector3:
	if rec.type == "hint":
		var r := float(rec.props.get("radius", 4.0))
		return Vector3(r * 1.4, 2.0, r * 1.4)
	return LevelContent.v3(rec.props.get("size"), Vector3(2, 2, 2))


func _ray_mesh(mi: MeshInstance3D, ro: Vector3, rd: Vector3, best: float) -> float:
	if mi.mesh == null or not mi.is_visible_in_tree():
		return best
	var inv := mi.global_transform.affine_inverse()
	var o := inv * ro
	var d := inv.basis * rd
	var bb := mi.mesh.get_aabb().grow(0.001)
	if not bb.has_point(o) and bb.intersects_ray(o, d) == null:
		return best
	var f := _faces(mi.mesh)
	for i in range(0, f.size() - 2, 3):
		var hit = Geometry3D.ray_intersects_triangle(o, d, f[i], f[i + 1], f[i + 2])
		if hit != null:
			# Der Parameter entlang d entspricht der Strecke entlang rd
			var t: float = (hit - o).dot(d) / d.length_squared()
			if t > 0.0 and t < best:
				best = t
	return best


static func _ray_box(xform: Transform3D, size: Vector3, ro: Vector3, rd: Vector3) -> float:
	var inv := xform.affine_inverse()
	var o := inv * ro
	var d := inv.basis * rd
	var box := AABB(-size * 0.5, size)
	if box.has_point(o):
		return INF
	var hit = box.intersects_ray(o, d)
	if hit == null:
		return INF
	return (hit - o).dot(d) / d.length_squared()


func _hit_record(id: String, ro: Vector3, rd: Vector3) -> float:
	var rec: Dictionary = doc.recs[id]
	var e = visuals.entries.get(id)
	if e == null:
		return INF
	var node: Node3D = e.roots[0] if not e.roots.is_empty() else null
	if node == null or not is_instance_valid(node):
		return INF
	if rec.type in VOLUMES:
		if not prefs.v("triggers"):
			return INF
		return _ray_box(node.global_transform, vol_size(rec), ro, rd)
	if rec.type in ACTORS:
		var c: Vector2 = node.get_meta("capsule", Vector2(0.5, 1.8))
		return _ray_box(Transform3D(Basis.IDENTITY, node.global_position + Vector3(0, c.y * 0.5, 0)), Vector3(c.x * 1.8, c.y, c.x * 1.8), ro, rd)
	if rec.type in ["item", "light", "gen_light"]:
		return _ray_box(Transform3D(Basis.IDENTITY, node.global_position + Vector3(0, 0.1, 0)), Vector3.ONE * 0.45, ro, rd)
	if rec.type == "collider":
		if not prefs.v("hitboxes"):
			return INF
		for cs in node.find_children("*", "CollisionShape3D", true, false):
			if cs.shape is BoxShape3D:
				return _ray_box(cs.global_transform, cs.shape.size, ro, rd)
		return INF
	var best := INF
	for n in e.roots:
		if is_instance_valid(n):
			for mi in MatLib.meshes_of(n):
				best = _ray_mesh(mi, ro, rd, best)
	return best


# Alle Objekte unter der Maus, nächstes zuerst
func hits_at(mouse: Vector2) -> Array:
	var r := _ray(mouse)
	var out: Array = []
	for id in doc.recs:
		if not doc.alive(id) or hidden_ids.has(id):
			continue
		var t := _hit_record(id, r[0], r[1])
		if t < INF:
			out.append([t, id])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


func point_under(mouse: Vector2) -> Vector3:
	var r := _ray(mouse)
	var best := INF
	for h in hits_at(mouse):
		if not doc.recs[h[1]].type in VOLUMES:
			best = h[0]
			break
	if best < 200.0:
		return r[0] + r[1] * best
	if r[1].y < -0.05:
		var t: float = -r[0].y / r[1].y
		if t > 0 and t < 80.0:
			return r[0] + r[1] * t
	return r[0] + r[1] * 12.0


func view_point() -> Vector3:
	return point_under(sub_box.size * 0.5)


func _click(mouse: Vector2, shift: bool, alt: bool) -> void:
	if face_edit:
		_face_click(mouse, shift)
		return
	var hits := hits_at(mouse)
	var id := ""
	if not hits.is_empty():
		id = hits[0][1]
		# Erneuter Klick an derselben Stelle: das nächste dahinter
		if not shift and mouse.distance_to(last_click) < 5.0:
			for i in hits.size():
				if hits[i][1] == active:
					id = hits[(i + 1) % hits.size()][1]
					break
	last_click = mouse
	click_select(id, shift, alt)
	if hits.size() > 1:
		status(Lang.t("%s  (%d Objekte unter der Maus, nochmal klicken: nächstes)") % [display_name(id), hits.size()])
	elif id != "":
		status(display_name(id))


func _pick_list(mouse: Vector2) -> void:
	var hits := hits_at(mouse)
	if hits.is_empty():
		return
	var m := PopupMenu.new()
	m.theme = ui_theme
	m.content_scale_factor = ui_scale
	add_child(m)
	for i in mini(hits.size(), 25):
		m.add_item("%s   (%.1f m)" % [display_name(hits[i][1]), hits[i][0]], i)
	m.id_pressed.connect(func(i): click_select(hits[i][1], false, true))
	m.popup_hide.connect(func(): m.queue_free.call_deferred())
	m.popup(Rect2i(Vector2i(get_viewport().get_mouse_position() * ui_scale), Vector2i.ZERO))


# ================================================================ Namen und Listen

func display_name(id: String) -> String:
	if not doc.recs.has(id):
		return ""
	var rec: Dictionary = doc.recs[id]
	if rec.kind == "add":
		return String(rec.get("name", "Objekt"))
	if rec.kind == "ent":
		var p: Dictionary = rec.props
		match rec.type:
			"enemy": return String(p.get("name", C.enemy_name(String(p.get("kind", "")))))
			"boss": return String(p.get("name", Boss.info(String(p.get("boss", ""))).get("name", "Boss")))
			"npc": return String(p.get("name", id))
			"bonfire": return Lang.t("Glutmal „%s“") % p.get("title", "")
			"tablet": return Lang.t("Steintafel „%s“") % p.get("title", "")
			"item", "chest":
				var items: Array = p.get("items", [])
				return "%s: %s" % [C.TYPE_NAMES[rec.type], ", ".join(items.map(func(i): return LevelContent.item_label(i)))]
		return "%s %s" % [C.TYPE_NAMES.get(rec.type, rec.type), ent_name(id)]
	var e = visuals.entries.get(id)
	if e == null or e.roots.is_empty() or not is_instance_valid(e.roots[0]):
		return C.TYPE_NAMES.get(rec.type, "Objekt")
	var n: Node3D = e.roots[0]
	if rec.type == "collider":
		return "Unsichtbare Wand"
	if rec.type == "gen_light":
		return "Licht"
	if n.scene_file_path != "":
		return n.scene_file_path.get_file().get_basename()
	for mi: MeshInstance3D in MatLib.meshes_of(n):
		var mat := mat_name(mi.material_override)
		if mi.mesh == Lib_unit_box():
			return Lang.t("Block · %s") % mat if mat != "" else "Block"
		if mi.mesh is PrimitiveMesh:
			var shape: String = {"PlaneMesh": "Fläche", "QuadMesh": "Fläche", "BoxMesh": "Block", "SphereMesh": "Kugel", "CylinderMesh": "Zylinder", "TorusMesh": "Ring", "CapsuleMesh": "Kapsel", "PrismMesh": "Keil"}.get(mi.mesh.get_class(), "Form")
			return "%s · %s" % [shape, mat] if mat != "" else shape
		var mesh_name := _prop_name(mi.mesh)
		if mesh_name != "":
			return mesh_name
		break
	return String(n.name).trim_prefix("@")


func Lib_unit_box() -> Mesh:
	return World.unit_box()


static func _prop_name(mesh: Mesh) -> String:
	for k in Lib.props:
		if Lib.props[k] == mesh:
			return k
	return mesh.resource_name


static func mat_name(m: Material) -> String:
	if m == null:
		return ""
	for k in Lib.mats:
		if Lib.mats[k] == m:
			return k
	return ""


# Kurze Kennung eines Spielobjekts ("v_tor", "e123...")
func ent_name(id: String) -> String:
	if ":" in id:
		return id.get_slice(":", 1)
	# Selbst gesetzte Dinge werden je Art durchgezählt (Tür 1, Tür 2 …)
	var rec = doc.recs.get(id)
	if rec == null or not rec.get("custom", false):
		return id
	var n := 0
	for other in doc.recs:
		if doc.recs[other].type == rec.type and doc.recs[other].get("custom", false) and doc.alive(other):
			n += 1
			if other == id:
				break
	return str(n)


func door_ids() -> Array:
	var out: Array = []
	var seen := {}
	for id in doc.recs:
		var rec: Dictionary = doc.recs[id]
		if doc.alive(id) and rec.type == "door":
			var n := ent_name(id).get_slice("#", 0)
			if not seen.has(n):
				seen[n] = true
				out.append([n, Lang.t("Tür %s") % n])
	return out


func event_enemies() -> Array:
	var out: Array = []
	for id in doc.recs:
		var rec: Dictionary = doc.recs[id]
		if doc.alive(id) and rec.type == "enemy" and rec.props.get("spawn", "start") == "event":
			out.append([ent_name(id), "%s (%.0f, %.0f)" % [display_name(id), rec.p.x, rec.p.z]])
	return out


func all_bonfires() -> Dictionary:
	var base: Dictionary = preload("res://scripts/main.gd").BASE_BONFIRES
	var out := LevelContent.bonfires(base)
	if world != null:
		for id in doc.recs:
			var rec: Dictionary = doc.recs[id]
			if rec.type != "bonfire":
				continue
			var n := ent_name(id)
			if rec.deleted:
				out.erase(n)
			else:
				out[n] = [doc.area, String(rec.props.get("title", "Glutmal"))]
	var names: Dictionary = doc.game.get("bonfire_names", {})
	for k in names:
		if out.has(k):
			out[k][1] = names[k]
	var ordered := {}
	for k in doc.game.get("bonfire_order", []):
		if out.has(k):
			ordered[k] = out[k]
	for k in out:
		if not ordered.has(k):
			ordered[k] = out[k]
	return ordered


# Ziele für Teleporter im Gebiet a ("" = dieses)
func targets_of(a: String, self_id: String) -> Array:
	if a == "":
		a = doc.area
	var out: Array = [["", "Eingang des Gebiets"]]
	var fires := all_bonfires()
	for k in fires:
		if fires[k][0] == a:
			out.append([k, Lang.t("Glutmal: %s") % fires[k][1]])
	if a == doc.area and world != null:
		for id in doc.recs:
			if doc.alive(id) and id != self_id and doc.recs[id].type == "teleport":
				out.append(["tp:" + id, Lang.t("Teleporter %s") % id])
	else:
		for e in LevelContent.read_json(LevelEdits.edits_path(a)).get("entities", []):
			if e.get("type") == "teleport":
				out.append(["tp:" + String(e.id), Lang.t("Teleporter %s") % e.id])
	return out


# ================================================================ Outliner

func refresh_outliner() -> void:
	outliner_dirty = false
	if outliner == null:
		return
	outliner.clear()
	var root := outliner.create_item()
	if world == null:
		return
	var q := outliner_search.text.strip_edges().to_lower()
	var folder := func(parent: TreeItem, title: String, collapsed: bool) -> TreeItem:
		var f := outliner.create_item(parent)
		f.set_text(0, Lang.t(title))
		f.set_custom_color(0, T.DIM)
		f.set_selectable(0, false)
		f.collapsed = collapsed and q == ""
		return f
	var add := func(parent: TreeItem, id: String) -> bool:
		var name := display_name(id)
		if q != "" and not (name + " " + id).to_lower().contains(q):
			return false
		var it := outliner.create_item(parent)
		it.set_text(0, (Lang.t("(versteckt) ") if hidden_ids.has(id) else "") + Lang.t(name))
		it.set_metadata(0, id)
		if id in selection:
			it.select(0)
		return true
	var grouped := {}
	if not doc.groups.is_empty():
		var gf: TreeItem = folder.call(root, "Gruppen", false)
		for g in doc.groups:
			var members: Array = g.members.filter(func(m): return doc.alive(m))
			if members.is_empty():
				continue
			var f: TreeItem = folder.call(gf, "%s (%d)" % [g.name, members.size()], true)
			f.set_selectable(0, true)
			f.set_custom_color(0, T.ACCENT)
			f.set_metadata(0, "group:" + String(g.id))
			for m in members:
				grouped[m] = true
				add.call(f, m)
	var cats := {}
	var order := ["bonfire", "tablet", "npc", "boss", "enemy", "chest", "item", "door", "lever", "event", "teleport", "passage", "wall", "illusion", "hint", "inspect", "keyitem", "keyhole", "puzzle", "torch", "light", "neu", "object", "gen_light", "collider"]
	for id in doc.recs:
		if not doc.alive(id) or grouped.has(id):
			continue
		var rec: Dictionary = doc.recs[id]
		var c: String = "neu" if rec.kind == "add" else rec.type
		if not cats.has(c):
			cats[c] = []
		cats[c].append(id)
	for c in order:
		if not cats.has(c):
			continue
		var title: String = "Neu gesetzt" if c == "neu" else C.TYPE_NAMES.get(c, c)
		var f: TreeItem = folder.call(root, "%s (%d)" % [title, cats[c].size()], c in ["object", "gen_light", "collider", "enemy"])
		if c == "object":
			_fill_by_name(f, cats[c], folder, add)
			if f.get_child_count() == 0:
				f.free()
			continue
		var shown := 0
		for id in cats[c]:
			# Gebietsobjekte gehen in die Tausende; ohne Suche nur einen Teil zeigen
			if shown >= 300:
				var more := outliner.create_item(f)
				more.set_text(0, Lang.t("… weitere über die Suche"))
				more.set_selectable(0, false)
				break
			if add.call(f, id):
				shown += 1
		if f.get_child_count() == 0:
			f.free()


# Ein Ordner je Modellname, damit auch Bäume, Felsen usw. unter Tausenden auffindbar sind
func _fill_by_name(parent: TreeItem, ids: Array, folder: Callable, add: Callable) -> void:
	var by_name := {}
	for id in ids:
		if not name_cache.has(id):
			name_cache[id] = display_name(id)
		var n: String = name_cache[id]
		if not by_name.has(n):
			by_name[n] = []
		by_name[n].append(id)
	var names: Array = by_name.keys()
	names.sort()
	var shown := 0
	for n in names:
		var sub_f: TreeItem = folder.call(parent, "%s (%d)" % [n, by_name[n].size()], true)
		for id in by_name[n]:
			if shown >= 2500:
				break
			if add.call(sub_f, id):
				shown += 1
		if sub_f.get_child_count() == 0:
			sub_f.free()


func _sync_outliner_selection() -> void:
	if outliner == null or outliner.get_root() == null:
		return
	outliner.deselect_all()
	var stack: Array = [outliner.get_root()]
	while not stack.is_empty():
		var it: TreeItem = stack.pop_back()
		var m = it.get_metadata(0)
		if m != null and String(m) in selection:
			it.select(0)
			if String(m) == active:
				var p := it.get_parent()
				while p and p != outliner.get_root():
					p.collapsed = false
					p = p.get_parent()
				outliner.scroll_to_item(it)
		stack.append_array(it.get_children())


func _outliner_pick() -> void:
	var ids: Array = []
	var it := outliner.get_next_selected(null)
	while it != null:
		var m = it.get_metadata(0)
		if m != null:
			if String(m).begins_with("group:"):
				for g in doc.groups:
					if "group:" + String(g.id) == m:
						ids.append_array(g.members)
			else:
				ids.append(String(m))
		it = outliner.get_next_selected(it)
	if ids == selection:
		return
	selection = ids.filter(func(i): return doc.alive(i))
	active = selection.back() if not selection.is_empty() else ""
	hitbox_edit = false
	face_edit = false
	face_sel = -1
	extrude = {}
	lines_dirty = true
	inspector.rebuild.call_deferred()


# ================================================================ Hinzufügen

func show_cutscenes(on: bool, pick := "") -> void:
	if world == null:
		return
	if cine_panel.ed == null:
		cine_panel.setup(self)
	cine_panel.visible = on
	dock.visible = not on and (bool(prefs.v("show_outliner")) or bool(prefs.v("show_inspector")))
	if on:
		cine_panel.refresh(pick)
	else:
		cine_panel.stop()
	lines_dirty = true


# ---- Bossphasen ansehen

# Stellt den Boss samt Kulisse in der gewählten Phase hin; 0 beendet die Vorschau
func show_boss_phase(id: String, n: int) -> void:
	clear_boss_phase()
	if n <= 0 or world == null or not doc.alive(id):
		return
	var rec: Dictionary = doc.recs[id]
	var bid := String(rec.props.get("boss", ""))
	if not Boss.KITS.has(bid):
		return
	set_view(4)
	view.restore()
	if world.arenas.has(bid):
		world.select_arena(bid)
	else:
		world.arena_center = rec.p
		world.arena_radius = float(rec.props.get("radius", 14.0))
	Boss.over[bid] = rec.props.duplicate(true)
	var holder := Node3D.new()
	world.add_child(holder)
	var b := Boss.new()
	b.init_boss(bid)
	b.position = rec.p
	b.yaw = rec.r.y
	holder.add_child(b)
	b.set_physics_process(false)
	b.set_process(false)
	phase_view = {"id": id, "phase": n, "holder": holder, "bid": bid}
	_phase_visibility()
	# Bosse mit Partner hängen ihn erst im nächsten Bild ein
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(b) or phase_view.get("holder") != holder:
		return
	for node in holder.find_children("*", "", true, false):
		if node is Boss:
			node.set_physics_process(false)
	view.restore()
	for i in n - 1:
		b.applied = false
		b.apply_phase_look()
	if b.rig != null:
		b.rig.rotation.y = rec.r.y
		b.rig.play(String(b.d.get("idle", "Idle")))
	view.apply(view.mode)
	status(Lang.t("Phase %d von „%s“. Im Inspektor „Aus“ beendet die Vorschau.") % [n, display_name(id)])


func clear_boss_phase() -> void:
	if phase_view.is_empty():
		return
	var holder = phase_view.holder
	phase_view = {}
	if world == null:
		return
	view.restore()
	if is_instance_valid(holder):
		for node in holder.find_children("*", "", true, false):
			for g in [&"interact", &"enemy", &"boss"]:
				if node.is_in_group(g):
					node.remove_from_group(g)
		world.remove_child(holder)
		holder.queue_free()
	world.reset_arena_theme()
	_phase_visibility()
	view.apply(view.mode)


# Markierung des Bosses und Objekte, die nur in einer Phase da sind
func _phase_visibility() -> void:
	for id in doc.recs:
		if not doc.alive(id) or not visuals.entries.has(id):
			continue
		var rec: Dictionary = doc.recs[id]
		var on := true
		if rec.type == "boss":
			on = phase_view.is_empty() or id != phase_view.id
		elif String(rec.get("phase", "")) != "":
			on = phase_view.is_empty() or String(rec.phase).get_slice(":", 0) != phase_view.bid or int(String(rec.phase).get_slice(":", 1)) == int(phase_view.phase)
		else:
			continue
		for node in visuals.entries[id].roots:
			node.visible = on and not hidden_ids.has(id)


# Auswahl für „Sichtbar in“: die Bosse dieses Gebiets und ihre Phasen
func phase_tags() -> Array:
	var out := [["", "immer"]]
	for id in doc.recs:
		var rec: Dictionary = doc.recs[id]
		if rec.type == "boss" and doc.alive(id):
			var bid := String(rec.props.get("boss", ""))
			var info: Dictionary = Boss.info(bid)
			for n in int(info.get("phases", 1)):
				out.append(["%s:%d" % [bid, n + 1], Lang.t("%s: nur Phase %d") % [info.get("name", bid), n + 1]])
	return out


func show_animations() -> void:
	var start := ""
	if doc != null and doc.alive(active):
		var rec: Dictionary = doc.recs[active]
		match rec.type:
			"boss": start = "boss:%s:1" % rec.props.get("boss", "")
			"enemy": start = "enemy:%s" % rec.props.get("kind", "")
			"npc": start = "npc:%s" % rec.props.get("look", "")
	AnimView.open(self, start)


# ---- Content-Browser und Ziehen in die Ansicht

func show_browser(on: bool) -> void:
	if browser.ed == null:
		browser.setup(self)
	browser.visible = on
	if on:
		browser.refresh()


func _can_drop(_at: Vector2, data) -> bool:
	return world != null and data is Dictionary and (data.has("asset") or data.has("mat"))


func _drop(at: Vector2, data) -> void:
	if data.has("asset"):
		add_entry({"asset": data.asset, "name": data.asset.name}, at)
		return
	for hit in hits_at(at):
		var id: String = hit[1]
		var rec: Dictionary = doc.recs[id]
		if rec.kind == "ent" or rec.type != "object":
			continue
		var targets: Array = selection.filter(func(i): return doc.recs[i].kind != "ent" and doc.recs[i].type == "object") if id in selection else [id]
		change("Material", targets, func():
			for i in targets:
				doc.recs[i].mat = {"base": data.mat})
		select(targets, id)
		status(Lang.t("Material „%s“ auf %s gelegt.") % [String(data.mat).trim_prefix("custom:"), display_name(id)])
		return
	status(Lang.t("Unter der Maus ist kein Objekt, das ein Material bekommen kann."))


func open_add_menu(at_mouse := false) -> void:
	if world == null:
		return
	var m := sub_box.get_local_mouse_position()
	var inside := at_mouse and Rect2(Vector2.ZERO, sub_box.size).has_point(m)
	press_pos = m if inside else sub_box.size * 0.5
	dialogs.add_menu((sub_box.global_position + press_pos) * ui_scale + Vector2(get_window().position if not get_window().gui_embed_subwindows else Vector2i.ZERO), press_pos)


func add_shape(kind: String) -> void:
	for s in C.SHAPES:
		if s[0] == kind:
			add_entry({"asset": {"shape": kind, "scene": "", "child": ""}, "name": s[1]})


# at: Punkt in der 3D-Ansicht; ohne Angabe die Bildschirmmitte
func add_entry(e: Dictionary, at := Vector2.INF) -> void:
	if world == null or e.is_empty():
		return
	if not at.is_finite():
		at = sub_box.size * 0.5
	var p := point_under(at)
	if prefs.v("snap"):
		p = p.snapped(Vector3.ONE * float(prefs.v("snap_move")))
	var rec: Dictionary
	if e.has("asset"):
		var a: Dictionary = e.asset
		if a.is_empty():
			return
		rec = Doc.record(doc.new_id("a_"), "add", "object", p)
		for k in ["scene", "child", "shape"]:
			rec[k] = a.get(k, "")
		rec["name"] = e.name
		rec["collision"] = {"box": "box", "plane": "box", "cylinder": "mesh", "sphere": "mesh", "cone": "mesh", "torus": "mesh"}.get(rec.shape, "none")
		if rec.shape != "":
			rec.p.y += 0.02 if rec.shape == "plane" else (0.1 if rec.shape == "torus" else 0.5)
			if rec.shape == "plane":
				rec.s = Vector3(4, 1, 4)
	else:
		var type: String = e.type
		if type == "boss":
			for id in doc.recs:
				if doc.alive(id) and doc.recs[id].type == "boss" and doc.recs[id].props.get("boss") == e.sub:
					status(Lang.t("Diesen Boss gibt es in diesem Gebiet schon."))
					return
		var prefix := "e_" if type != "bonfire" else "g_neu_"
		rec = Doc.record(doc.new_id(prefix), "ent", type, p)
		rec.props = C.default_props(type, e.get("sub", ""))
		rec["custom"] = true
		if type == "hint":
			rec.p.y += 1.0
		elif type in VOLUMES:
			rec.p.y += LevelContent.v3(rec.props.size).y * 0.5
		elif type == "light":
			rec.p.y += 2.0
		elif type == "lever" or type == "door" or type == "boss":
			var f := camera.global_position - p
			rec.r.y = snappedf(atan2(f.x, f.z), PI / 2.0)
			if type == "boss":
				rec.r.y = 0.0
	var before: Dictionary = doc.snapshot([rec.id])
	doc.recs[rec.id] = rec
	doc.commit("Hinzufügen", before)
	select([rec.id])
	status(Lang.t("%s hinzugefügt. %s verschiebt, der Inspektor rechts ändert die Eigenschaften.") % [e.name, prefs.combo_of("move")])


# ================================================================ Bearbeiten

func delete_selection() -> void:
	if selection.is_empty():
		return
	var ids := selection.duplicate()
	var run := func():
		change("Löschen", ids, func():
			for i in ids:
				doc.recs[i].deleted = true)
		select([])
		status(Lang.t("%d gelöscht. %s holt es zurück.") % [ids.size(), prefs.combo_of("undo")])
	if prefs.v("confirm_delete"):
		dialogs.confirm("Löschen", Lang.t("%d Objekt(e) löschen?") % ids.size(), "Löschen", run)
	else:
		run.call()


# Daten, mit denen sich ein Datensatz neu erzeugen lässt; leer = geht nicht
func _as_new(id: String) -> Dictionary:
	var rec: Dictionary = doc.recs[id].duplicate(true)
	if rec.kind == "add":
		return rec
	if rec.kind == "ent":
		if rec.type in ["boss", "passage", "keyitem", "keyhole", "puzzle"]:
			return {}
		if not rec.get("custom", false):
			var full := C.default_props(rec.type, String(rec.props.get("kind", rec.props.get("look", ""))))
			full.merge(rec.props, true)
			if rec.type == "door":
				full = rec.props.duplicate(true)
			rec.props = full
		rec["custom"] = true
		return rec
	var e = visuals.entries.get(id)
	if e == null or e.roots.is_empty():
		return {}
	var n: Node3D = e.roots[0]
	var out := Doc.record("", "add", "object", rec.p, rec.r, rec.s)
	out.mat = rec.mat
	out["name"] = display_name(id)
	out["scene"] = ""
	out["child"] = ""
	out["shape"] = ""
	out["source"] = String(n.get_meta("edit_key", ""))
	out["collision"] = "none"
	if n.scene_file_path != "":
		out.scene = n.scene_file_path
		out.source = ""
		return out
	for mi: MeshInstance3D in MatLib.meshes_of(n):
		if mi.mesh == World.unit_box():
			var mat := mat_name(mi.material_override)
			if mat in MatLib.WORLD_MATS + MatLib.NAMED_MATS:
				out.s = mi.scale * rec.s
				out.shape = "box"
				out.source = ""
				out.collision = "box" if n is StaticBody3D else "none"
				if out.mat.is_empty():
					out.mat = {"base": mat}
			return out
		var prop := _prop_name(mi.mesh)
		# Ersatz, falls das Original in einem anderen Gebiet liegt
		for path in Dialogs.KIT_FILES:
			var test := LevelEdits.make_asset(path, prop)
			if test:
				test.free()
				out.scene = path
				out.child = prop
				break
		break
	return out if out.source != "" or out.scene != "" else {}


func copy_selection() -> void:
	clipboard = []
	for id in selection:
		var r := _as_new(id)
		if not r.is_empty():
			clipboard.append(r)
	status(Lang.t("%d kopiert.") % clipboard.size() if not clipboard.is_empty() else Lang.t("Diese Auswahl lässt sich nicht kopieren."))


func _insert(list: Array, offset: Vector3, label: String) -> void:
	var ids: Array = []
	var news: Array = []
	for r in list:
		var rec: Dictionary = r.duplicate(true)
		rec.id = doc.new_id("a_" if rec.kind == "add" else ("g_neu_" if rec.type == "bonfire" else "e_"))
		rec.p += offset
		rec.deleted = false
		ids.append(rec.id)
		news.append(rec)
	if ids.is_empty():
		status(Lang.t("Diese Auswahl lässt sich nicht kopieren."))
		return
	var before: Dictionary = doc.snapshot(ids)
	for rec in news:
		doc.recs[rec.id] = rec
	doc.commit(label, before)
	select(ids)


func paste() -> void:
	if clipboard.is_empty() or world == null:
		return
	var center := Vector3.ZERO
	for r in clipboard:
		center += r.p
	center /= clipboard.size()
	var p := view_point()
	var low := INF
	for r in clipboard:
		low = minf(low, r.p.y)
	_insert(clipboard, Vector3(p.x - center.x, p.y - low, p.z - center.z), "Einfügen")


func duplicate_selection() -> void:
	var list: Array = []
	for id in selection:
		var r := _as_new(id)
		if not r.is_empty():
			list.append(r)
	_insert(list, Vector3.ZERO, "Duplizieren")
	if not list.is_empty():
		start_transform("move")


func group_selection() -> void:
	if selection.size() < 2:
		status(Lang.t("Zum Gruppieren mindestens zwei Objekte auswählen (Shift- oder Cmd-Klick oder Rahmen ziehen)."))
		return
	var ids := selection.duplicate()
	change("Gruppieren", [], func():
		for g in doc.groups:
			g.members = g.members.filter(func(m): return not m in ids)
		doc.groups = doc.groups.filter(func(g): return not g.members.is_empty())
		var n := 1
		while doc.groups.any(func(g): return g.name == "Gruppe %d" % n):
			n += 1
		doc.groups.append({"id": doc.new_id("g_"), "name": Lang.t("Gruppe %d") % n, "members": ids, "origin": _center_of(ids)}))
	refresh_outliner()
	inspector.rebuild.call_deferred()
	status(Lang.t("Gruppiert. Der Ursprung (für Drehen und Skalieren) lässt sich rechts einstellen."))


func ungroup_selection() -> void:
	var ids := selection
	change("Gruppe lösen", [], func():
		doc.groups = doc.groups.filter(func(g): return not g.members.any(func(m): return m in ids)))
	refresh_outliner()
	inspector.rebuild.call_deferred()


func _center_of(ids: Array) -> Vector3:
	var c := Vector3.ZERO
	var n := 0
	for i in ids:
		if doc.alive(i):
			c += doc.recs[i].p
			n += 1
	return c / maxi(n, 1)


func _active_group() -> Dictionary:
	if active == "" or selection.size() < 2:
		return {}
	var g: Dictionary = doc.group_of(active)
	if g.is_empty() or selection.any(func(i): return not i in g.members):
		return {}
	return g


func set_origin(how: String) -> void:
	var g := _active_group()
	if g.is_empty():
		status(Lang.t("Dafür zuerst eine Gruppe auswählen."))
		return
	var p := _center_of(g.members)
	if how == "active":
		p = doc.recs[active].p
	elif how == "floor":
		var low := INF
		for i in g.members:
			if doc.alive(i):
				low = minf(low, _world_box(i).position.y)
		p.y = low
	change("Ursprung setzen", [], func():
		for x in doc.groups:
			if x.id == g.id:
				x.origin = p)
	lines_dirty = true
	inspector.rebuild.call_deferred()


func start_origin_move() -> void:
	if not _active_group().is_empty():
		start_transform("move", "", false, "origin")


func _rel_xform(n: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != root:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


func _mesh_instance(id: String) -> MeshInstance3D:
	var e = visuals.entries.get(id)
	if e == null or e.roots.is_empty() or not is_instance_valid(e.roots[0]):
		return null
	var meshes := MatLib.meshes_of(e.roots[0])
	if meshes.size() != 1:
		return null
	return meshes[0]


func _clamp_face() -> void:
	if not face_edit or active == "" or not doc.alive(active):
		face_sel = -1
		return
	var md: Dictionary = doc.recs[active].get("mesh", {})
	if face_sel >= (md.get("faces", []) as Array).size():
		face_sel = -1


func toggle_face_mode() -> void:
	if face_edit:
		extrude = {}
		face_edit = false
		face_sel = -1
		modal_label.text = ""
		lines_dirty = true
		status(Lang.t("Flächenauswahl beendet."))
		return
	if active == "" or selection.size() != 1 or doc.recs[active].kind != "add" or doc.recs[active].type in VOLUMES or doc.recs[active].type in ACTORS or doc.recs[active].type == "collider":
		status(Lang.t("Flächen bearbeiten geht für ein einzelnes gesetztes Objekt mit einer Form oder einem einzelnen Modell."))
		return
	if not xf.is_empty():
		cancel_transform()
	var md: Dictionary = doc.recs[active].get("mesh", {})
	if md.is_empty():
		var mi := _mesh_instance(active)
		if mi == null or mi.mesh == null:
			status(Lang.t("Flächen bearbeiten geht für ein einzelnes gesetztes Objekt mit einer der Formen oder einem einzelnen Modell."))
			return
		var data: Dictionary = LevelMesh.from_mesh(mi.mesh, _rel_xform(mi, visuals.entries[active].roots[0]))
		if (data.faces as Array).is_empty():
			status(Lang.t("Dieses Modell hat keine Flächen."))
			return
		data["ver"] = 1
		var id := active
		change("Flächen bearbeiten", [id], func(): doc.recs[id]["mesh"] = data)
	hitbox_edit = false
	face_edit = true
	face_sel = -1
	lines_dirty = true
	status(Lang.t("Flächenauswahl: Klick wählt eine Fläche, %s extrudiert (danach X/Y/Z und Zahl), %s beendet.") % [prefs.combo_of("extrude"), prefs.combo_of("face_mode")])


func _face_at(mouse: Vector2) -> int:
	if active == "" or not doc.alive(active):
		return -1
	var md: Dictionary = doc.recs[active].get("mesh", {})
	if md.is_empty():
		return -1
	var e = visuals.entries.get(active)
	if e == null or e.roots.is_empty() or not is_instance_valid(e.roots[0]):
		return -1
	var r := _ray(mouse)
	var inv: Transform3D = (e.roots[0] as Node3D).global_transform.affine_inverse()
	var ro: Vector3 = inv * r[0]
	var rd: Vector3 = inv.basis * r[1]
	var verts: Array = md.get("verts", [])
	var faces: Array = md.get("faces", [])
	var best := INF
	var best_f := -1
	for fi in faces.size():
		var f: Array = faces[fi]
		if f.size() < 3:
			continue
		var p0 := LevelMesh.v3(verts[int(f[0])])
		for k in range(1, f.size() - 1):
			var hit = Geometry3D.ray_intersects_triangle(ro, rd, p0, LevelMesh.v3(verts[int(f[k])]), LevelMesh.v3(verts[int(f[k + 1])]))
			if hit != null:
				var t: float = (hit - ro).dot(rd) / rd.length_squared()
				if t > 0.0 and t < best:
					best = t
					best_f = fi
	return best_f


func _face_click(mouse: Vector2, shift: bool) -> void:
	var fi := _face_at(mouse)
	if fi < 0:
		if not shift:
			face_sel = -1
		status(Lang.t("Keine Fläche unter der Maus."))
	else:
		face_sel = -1 if (shift and fi == face_sel) else fi
		var md: Dictionary = doc.recs[active].get("mesh", {})
		status(Lang.t("Fläche %d von %d ausgewählt. %s extrudiert.") % [face_sel + 1, (md.get("faces", []) as Array).size(), prefs.combo_of("extrude")])
	last_click = mouse
	lines_dirty = true


func start_extrude() -> void:
	if not face_edit:
		status(Lang.t("Zum Extrudieren zuerst mit %s in die Flächenauswahl wechseln.") % prefs.combo_of("face_mode"))
		return
	if face_sel < 0 or active == "" or not doc.alive(active):
		status(Lang.t("Zuerst eine Fläche anklicken."))
		return
	if not extrude.is_empty():
		return
	var md: Dictionary = doc.recs[active].get("mesh", {})
	var e = visuals.entries.get(active)
	if md.is_empty() or e == null or e.roots.is_empty() or not is_instance_valid(e.roots[0]):
		return
	var id := active
	extrude = {"before": doc.snapshot([id]), "mesh": md.duplicate(true), "axis": "", "normal": LevelMesh.face_normal(md, face_sel),
		"center": LevelMesh.face_center(md, face_sel), "start": sub_box.get_local_mouse_position(), "num": "", "dist": 0.0, "ctrl": false,
		"ver": int(md.get("ver", 0))}
	_apply_extrude()


func _apply_extrude() -> void:
	if extrude.is_empty():
		return
	var id := active
	var e = visuals.entries.get(id)
	if e == null or e.roots.is_empty() or not is_instance_valid(e.roots[0]):
		return
	var node: Node3D = e.roots[0]
	var mouse := sub_box.get_local_mouse_position()
	var ai: int = ["x", "y", "z"].find(String(extrude.axis))
	var dir_local: Vector3 = Vector3.ZERO
	if ai >= 0:
		dir_local[ai] = 1.0
	else:
		dir_local = extrude.normal
	var dir_world: Vector3 = node.global_transform.basis * dir_local
	var world_dir := dir_world.normalized() if dir_world.length() > 0.00001 else Vector3.BACK
	var origin_world: Vector3 = node.global_transform * extrude.center
	var dist := 0.0
	if String(extrude.num) != "" and String(extrude.num).is_valid_float():
		dist = String(extrude.num).to_float()
	else:
		dist = _axis_t(mouse, origin_world, world_dir) - _axis_t(extrude.start, origin_world, world_dir)
		if bool(prefs.v("snap")) != bool(extrude.ctrl):
			dist = snappedf(dist, float(prefs.v("snap_move")))
	extrude.dist = dist
	var res: Dictionary = LevelMesh.extrude(extrude.mesh, face_sel, dir_local * dist)
	doc.recs[id]["mesh"] = {"verts": res.verts, "faces": res.faces, "ver": int(extrude.ver) + 1}
	visuals.sync(doc, id)
	lines_dirty = true
	var axis_text := ""
	if String(extrude.axis) != "":
		axis_text = Lang.t("   Achse %s") % String(extrude.axis).to_upper()
	modal_label.text = Lang.t("Extrudieren  %.3f m") % dist + axis_text + ("   [%s]" % extrude.num if String(extrude.num) != "" else "") + Lang.t("      Klick/Enter: OK · Rechtsklick/Esc: Abbruch · X Y Z: Richtung · Zahl tippen")


func confirm_extrude() -> void:
	if extrude.is_empty():
		return
	var before: Dictionary = extrude.before
	var dist: float = extrude.dist
	extrude = {}
	modal_label.text = ""
	if absf(dist) < 0.0001:
		doc._restore(before)
		visuals.sync(doc, active)
		lines_dirty = true
		return
	doc.commit("Extrudieren", before)
	inspector.rebuild.call_deferred()
	lines_dirty = true
	status(Lang.t("Fläche extrudiert (%.3f m).") % dist)


func cancel_extrude() -> void:
	if extrude.is_empty():
		return
	var before: Dictionary = extrude.before
	extrude = {}
	modal_label.text = ""
	doc._restore(before)
	visuals.sync(doc, active)
	lines_dirty = true


func _extrude_key(e: InputEventKey) -> bool:
	var code := e.keycode
	if code in [KEY_X, KEY_Y, KEY_Z]:
		var a: String = {KEY_X: "x", KEY_Y: "y", KEY_Z: "z"}[code]
		extrude.axis = "" if extrude.axis == a else a
	elif code == KEY_ESCAPE:
		cancel_extrude()
		return true
	elif code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		confirm_extrude()
		return true
	elif code == KEY_BACKSPACE:
		extrude.num = String(extrude.num).left(-1)
	elif code == KEY_CTRL or code == KEY_META:
		extrude.ctrl = e.pressed
	else:
		var ch := char(e.unicode) if e.unicode > 0 else ""
		if ch != "" and ch in "0123456789.,-":
			extrude.num = String(extrude.num) + ("." if ch == "," else ch)
		else:
			return true
	_apply_extrude()
	return true


func toggle_hitbox_edit() -> void:
	if face_edit:
		toggle_face_mode()
	if hitbox_edit:
		hitbox_edit = false
		status(Lang.t("Hitbox-Bearbeitung beendet."))
		lines_dirty = true
		return
	if active == "" or selection.size() != 1 or doc.recs[active].kind == "ent" or not hitbox_of(active).has("size"):
		status(Lang.t("Hitbox bearbeiten geht für ein einzelnes Objekt mit Box-Kollision (rechts unter „Hitbox“)."))
		return
	hitbox_edit = true
	prefs.put("hitboxes", true)
	lines_dirty = true
	status(Lang.t("Hitbox-Bearbeitung: %s verschiebt, %s ändert die Größe, %s beendet.") % [prefs.combo_of("move"), prefs.combo_of("scale"), prefs.combo_of("edit_hitbox")])


# {size, off} im Raum des Objekts (ohne dessen Skalierung bei eigenen Objekten)
func hitbox_of(id: String) -> Dictionary:
	var rec: Dictionary = doc.recs[id]
	var e = visuals.entries.get(id)
	if e == null or e.roots.is_empty():
		return {}
	var n: Node3D = e.roots[0]
	if rec.kind == "add":
		if rec.get("collision", "none") != "box":
			return {} if rec.get("collision", "none") == "none" else {"mesh": true}
		var bb := LevelEdits.local_aabb(n)
		return {"size": LevelContent.v3(rec.hit.get("size"), bb.size), "off": LevelContent.v3(rec.hit.get("off"), bb.get_center())}
	if not (n is StaticBody3D):
		return {}
	var base = doc.base.get(id)
	for cs in n.find_children("*", "CollisionShape3D", true, false):
		if cs.shape is BoxShape3D:
			return {"size": LevelContent.v3(rec.hit.get("size"), cs.shape.size), "off": LevelContent.v3(rec.hit.get("off"), cs.position)}
	return {"other": base != null}


func material_sources(id: String) -> Dictionary:
	var e = visuals.entries.get(id)
	if e == null or e.roots.is_empty():
		return {}
	var rec: Dictionary = doc.recs[id]
	var meshes := MatLib.meshes_of(e.roots[0])
	if meshes.is_empty():
		return {}
	var mi: MeshInstance3D = meshes[0]
	var orig: Material = mi.get_meta("orig_mat") if mi.has_meta("orig_mat") else mi.material_override
	for s in view.swapped:
		if s[0] == mi:
			orig = s[1]
	if orig == null and mi.mesh and mi.mesh.get_surface_count() > 0:
		orig = mi.mesh.surface_get_material(0)
	return MatLib.sources(String(rec.mat.get("base", "")), orig)


func hide_selection() -> void:
	if selection.is_empty():
		return
	for id in selection:
		hidden_ids[id] = true
		var e = visuals.entries.get(id)
		if e:
			for n in e.roots:
				n.visible = false
	select([])
	refresh_outliner()


func unhide_all() -> void:
	for id in hidden_ids:
		var e = visuals.entries.get(id)
		if e and doc.alive(id):
			for i in e.roots.size():
				e.roots[i].visible = e.vis[i]
	hidden_ids.clear()
	view.apply(view.mode)
	refresh_outliner()
	lines_dirty = true


func _world_box(id: String) -> AABB:
	var rec: Dictionary = doc.recs[id]
	var e = visuals.entries.get(id)
	if rec.type in VOLUMES:
		var size := vol_size(rec)
		return Transform3D(Basis(Vector3.UP, rec.r.y), rec.p) * AABB(-size * 0.5, size)
	if rec.type in ACTORS and e:
		var c: Vector2 = e.roots[0].get_meta("capsule", Vector2(0.5, 1.8))
		return AABB(rec.p - Vector3(c.x, 0, c.x), Vector3(c.x * 2.0, c.y, c.x * 2.0))
	var out := AABB()
	var has := false
	if e:
		for n in e.roots:
			if not is_instance_valid(n):
				continue
			for mi: MeshInstance3D in MatLib.meshes_of(n):
				if mi.mesh == null:
					continue
				var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
				out = out.merge(bb) if has else bb
				has = true
			if not has:
				for cs in n.find_children("*", "CollisionShape3D", true, false):
					if cs.shape is BoxShape3D:
						out = cs.global_transform * AABB(-cs.shape.size * 0.5, cs.shape.size)
						has = true
	return out if has else AABB(rec.p - Vector3.ONE * 0.3, Vector3.ONE * 0.6)


func focus_selection() -> void:
	if selection.is_empty():
		return
	var box := _world_box(selection[0])
	for i in range(1, selection.size()):
		box = box.merge(_world_box(selection[i]))
	var r := clampf(box.size.length() * 0.5, 0.8, 60.0)
	pivot_dist = r / sin(deg_to_rad(camera.fov * 0.5)) * 1.2
	camera.global_position = box.get_center() + camera.global_basis.z * pivot_dist


func drop_to_floor() -> void:
	var ids := selection.duplicate()
	if ids.is_empty():
		return
	change("Auf den Boden setzen", ids, func():
		for id in ids:
			var box := _world_box(id)
			var from := Vector3(box.get_center().x, box.position.y + 0.05, box.get_center().z)
			var best := INF
			for other in doc.recs:
				if other in ids or not doc.alive(other) or hidden_ids.has(other):
					continue
				if doc.recs[other].kind == "ent" and not doc.recs[other].type in ["door"]:
					continue
				var t := _hit_record(other, from, Vector3.DOWN)
				best = minf(best, t)
			if best < INF:
				doc.recs[id].p.y -= best - 0.05)


func reset_transform() -> void:
	var ids := selection.duplicate()
	change("Zurücksetzen", ids, func():
		for id in ids:
			var b = doc.base.get(id)
			doc.recs[id].r = b.r if b else Vector3.ZERO
			doc.recs[id].s = b.s if b else Vector3.ONE)


# ================================================================ Verschieben, Drehen, Skalieren

func set_tool(t: String) -> void:
	tool_mode = t
	for k in tool_buttons:
		tool_buttons[k].set_pressed_no_signal(k == t)


func _pivot() -> Vector3:
	if hitbox_edit and doc.alive(active):
		var h := hitbox_of(active)
		if h.has("off"):
			var n: Node3D = visuals.entries[active].roots[0]
			return n.global_transform * h.off
	var g := _active_group()
	if not g.is_empty():
		return g.origin
	if selection.size() == 1:
		return doc.recs[active].p
	return _center_of(selection)


func _axes_basis() -> Basis:
	if (prefs.v("local_axes") or hitbox_edit) and doc.alive(active):
		return Basis.from_euler(doc.recs[active].r)
	return Basis.IDENTITY


# mode: move/rotate/scale; target: sel/origin/hitbox
func start_transform(mode: String, axis := "", from_drag := false, target := "") -> void:
	if world == null or selection.is_empty():
		return
	cancel_transform()
	get_viewport().gui_release_focus()
	sub_box.grab_focus()
	if target == "":
		target = "hitbox" if hitbox_edit else "sel"
	if target == "hitbox" and mode == "rotate":
		return
	if mode == "rotate" and selection.size() == 1 and doc.recs[active].type in VOLUMES + ["light", "item"] and doc.recs[active].type != "teleport" and doc.recs[active].type != "event":
		return
	set_tool(mode)
	var originals := {}
	for id in selection:
		var r: Dictionary = doc.recs[id]
		originals[id] = {"p": r.p, "r": r.r, "s": r.s, "props": r.props.duplicate(true), "hit": r.hit.duplicate(true)}
	xf = {"mode": mode, "axis": axis, "plane": false, "start": sub_box.get_local_mouse_position(), "pivot": _pivot(),
		"basis": _axes_basis(), "orig": originals, "before": doc.snapshot(selection), "drag": from_drag, "num": "", "target": target,
		"hit": hitbox_of(active) if target == "hitbox" else {}, "ctrl": false}
	var g := _active_group()
	if not g.is_empty():
		xf["origin0"] = g.origin
		xf["group"] = g.id
	_apply_transform()


func _plane_hit(mouse: Vector2, point: Vector3, normal: Vector3):
	var r := _ray(mouse)
	return Plane(normal, point).intersects_ray(r[0], r[1])


func _axis_t(mouse: Vector2, origin: Vector3, dir: Vector3) -> float:
	var r := _ray(mouse)
	var ro: Vector3 = r[0]
	var rd: Vector3 = r[1]
	var w0 := origin - ro
	var dd := dir.dot(rd)
	var denom := 1.0 - dd * dd
	if absf(denom) < 0.0001:
		return 0.0
	return (w0.dot(rd) * dd - w0.dot(dir)) / denom


func _apply_transform() -> void:
	if xf.is_empty():
		return
	var mouse := sub_box.get_local_mouse_position()
	var pivot: Vector3 = xf.pivot
	var B: Basis = xf.basis
	var axis: String = xf.axis
	var ai := ["x", "y", "z"].find(axis)
	var avec := B[ai].normalized() if ai >= 0 else Vector3.ZERO
	var snap: bool = bool(prefs.v("snap")) != bool(xf.ctrl)
	var num = null
	if xf.num != "" and xf.num.is_valid_float():
		num = xf.num.to_float()
	var info := ""
	var delta := Vector3.ZERO
	var rot := Basis.IDENTITY
	var factor := Vector3.ONE
	match xf.mode:
		"move":
			if num != null:
				delta = (avec if ai >= 0 else B.x) * num
			elif ai >= 0 and not xf.plane:
				delta = avec * (_axis_t(mouse, pivot, avec) - _axis_t(xf.start, pivot, avec))
			else:
				var normal := avec if ai >= 0 else camera.global_basis.z
				var a = _plane_hit(xf.start, pivot, normal)
				var b = _plane_hit(mouse, pivot, normal)
				if a != null and b != null:
					delta = b - a
					if delta.length() > 500.0:
						delta = Vector3.ZERO
			if snap and num == null:
				var step := float(prefs.v("snap_move"))
				delta = B * (B.inverse() * delta).snapped(Vector3.ONE * step)
			var local := B.inverse() * delta
			info = Lang.t("Verschieben  %.3f  %.3f  %.3f m") % [local.x, local.y, local.z]
		"rotate":
			var ps := camera.unproject_position(pivot)
			var ang := -((mouse - ps).angle_to((xf.start - ps))) * -1.0
			ang = (xf.start - ps).angle_to(mouse - ps)
			var about := camera.global_basis.z
			if ai >= 0:
				about = avec
			# Bildschirmdrehung im Uhrzeigersinn ist positiv; um die Achse zur Kamera dreht man gegen den Uhrzeiger
			ang = -ang if about.dot(camera.global_position - pivot) > 0.0 else ang
			if num != null:
				ang = deg_to_rad(num)
			elif snap:
				ang = deg_to_rad(snappedf(rad_to_deg(ang), float(prefs.v("snap_rot"))))
			rot = Basis(about.normalized(), ang)
			info = Lang.t("Drehen  %.1f°") % rad_to_deg(ang)
		"scale":
			var ps := camera.unproject_position(pivot)
			var f := mouse.distance_to(ps) / maxf(xf.start.distance_to(ps), 24.0)
			if xf.start.distance_to(ps) < 24.0:
				f = 1.0 + (mouse.x - xf.start.x) / 150.0
			if num != null:
				f = num
			elif snap:
				f = snappedf(f, float(prefs.v("snap_scale")))
			f = clampf(f, 0.01, 100.0)
			if ai < 0:
				factor = Vector3.ONE * f
			else:
				factor = Vector3.ONE * (f if xf.plane else 1.0)
				factor[ai] = 1.0 if xf.plane else f
			info = Lang.t("Skalieren  %.3f  %.3f  %.3f") % [factor.x, factor.y, factor.z]
	var axis_text := ""
	if axis != "":
		axis_text = Lang.t("   Achse %s") % axis.to_upper() if not xf.plane else Lang.t("   Ebene ohne %s") % axis.to_upper()
	modal_label.text = info + axis_text + ("   [%s]" % xf.num if xf.num != "" else "") + Lang.t("      Klick/Enter: OK · Rechtsklick/Esc: Abbruch · X Y Z: Achse")

	if xf.target == "origin":
		for g in doc.groups:
			if g.id == xf.group:
				g.origin = xf.origin0 + delta
		return
	if xf.target == "hitbox":
		_apply_hitbox(delta, factor)
		return
	for id in xf.orig:
		var o: Dictionary = xf.orig[id]
		var r: Dictionary = doc.recs[id]
		match xf.mode:
			"move":
				r.p = o.p + delta
			"rotate":
				r.p = pivot + rot * (o.p - pivot)
				var nb := rot * Basis.from_euler(o.r)
				r.r = nb.orthonormalized().get_euler()
			"scale":
				var local: Vector3 = B.inverse() * (o.p - pivot)
				r.p = pivot + B * (local * factor)
				if r.type in FIXED_SCALE:
					continue
				var obj := Basis.from_euler(o.r)
				var sf := Vector3.ONE
				for i in 3:
					var v := B.inverse() * obj[i]
					sf[i] = v.x * v.x * factor.x + v.y * v.y * factor.y + v.z * v.z * factor.z
				if r.type in ACTORS:
					var u: float = factor[ai] if ai >= 0 and not xf.plane else factor[factor.max_axis_index()]
					sf = Vector3.ONE * u
				r.s = o.s * sf
		visuals.sync(doc, id)
	if xf.has("group"):
		for g in doc.groups:
			if g.id == xf.group:
				g.origin = xf.origin0 + delta if xf.mode == "move" else xf.origin0
	lines_dirty = true
	inspector.update_transform()


func _apply_hitbox(delta: Vector3, factor: Vector3) -> void:
	var id := active
	var r: Dictionary = doc.recs[id]
	var h: Dictionary = xf.hit
	var n: Node3D = visuals.entries[id].roots[0]
	if xf.mode == "move":
		r.hit["off"] = LevelContent.arr(h.off + n.global_transform.basis.inverse() * delta)
		r.hit["size"] = LevelContent.arr(h.size)
	else:
		r.hit["size"] = LevelContent.arr((h.size * factor).max(Vector3.ONE * 0.02))
		r.hit["off"] = LevelContent.arr(h.off)
	lines_dirty = true


func confirm_transform() -> void:
	if xf.is_empty():
		return
	var names := {"move": "Verschieben", "rotate": "Drehen", "scale": "Skalieren"}
	# Größe von Spielobjekten in ihre Eigenschaften übernehmen
	for id in xf.orig:
		var r: Dictionary = doc.recs[id]
		if r.kind != "ent" or r.s.is_equal_approx(Vector3.ONE):
			continue
		var s: Vector3 = r.s.abs()
		match r.type:
			"enemy", "boss":
				r.props["size"] = snappedf(float(r.props.get("size", 1.0)) * s.x, 0.01)
			"npc":
				r.props["scale"] = snappedf(float(r.props.get("scale", 1.0)) * s.x, 0.01)
			"teleport", "event":
				r.props["size"] = LevelContent.arr(LevelContent.v3(r.props.get("size"), Vector3(2, 2, 2)) * s)
			"door":
				r.props["width"] = snappedf(float(r.props.get("width", 4.0)) * s.x, 0.01)
				r.props["height"] = snappedf(float(r.props.get("height", 4.0)) * s.y, 0.01)
		r.s = Vector3.ONE
	var before: Dictionary = xf.before
	var label: String = names[xf.mode]
	xf = {}
	modal_label.text = ""
	doc.commit(label, before)
	inspector.rebuild.call_deferred()


func cancel_transform() -> void:
	if xf.is_empty():
		return
	var before: Dictionary = xf.before
	xf = {}
	modal_label.text = ""
	doc._restore(before)
	for id in before.recs:
		visuals.sync(doc, id)
	lines_dirty = true
	inspector.update_transform()


func _transform_key(e: InputEventKey) -> bool:
	var code := e.keycode
	if code in [KEY_X, KEY_Y, KEY_Z]:
		var a: String = {KEY_X: "x", KEY_Y: "y", KEY_Z: "z"}[code]
		if xf.axis == a and xf.plane == e.shift_pressed:
			xf.axis = ""
			xf.plane = false
		else:
			xf.axis = a
			xf.plane = e.shift_pressed
	elif code == KEY_ESCAPE:
		cancel_transform()
		return true
	elif code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		confirm_transform()
		return true
	elif code == KEY_BACKSPACE:
		xf.num = xf.num.left(-1)
	elif code == KEY_CTRL or code == KEY_META:
		xf.ctrl = e.pressed
	else:
		var ch := char(e.unicode) if e.unicode > 0 else ""
		if ch != "" and ch in "0123456789.,-":
			xf.num = xf.num + ("." if ch == "," else ch)
		else:
			var a: String = prefs.action_of(e)
			if a in ["move", "rotate", "scale"]:
				var drag: bool = xf.drag
				cancel_transform()
				start_transform(a, "", drag)
				return true
	_apply_transform()
	return true


# ================================================================ Kamera

func _setup_camera_from_spawn() -> void:
	var pos := Vector3(0, 4, 10)
	var yaw := 0.0
	if world.spawns.size() > 0:
		var sp = world.spawns.values()[0]
		pos = sp[0]
		yaw = sp[1] + PI
	cam_yaw = yaw
	cam_pitch = -0.6
	camera.rotation = Vector3(cam_pitch, cam_yaw, 0)
	# Schräg von oben auf den Startpunkt, aber nicht durch eine Wand oder Decke hindurch
	var target := pos + Vector3(0, 1.0, 0)
	var back := camera.global_basis.z
	var dist := 14.0
	for id in doc.recs:
		if doc.alive(id) and not doc.recs[id].type in VOLUMES and doc.recs[id].kind != "ent":
			var t := _hit_record(id, target, back)
			if t > 0.3 and t < dist + 0.5:
				dist = maxf(t - 0.5, 3.0)
	pivot_dist = dist
	camera.global_position = target + back * dist


func _orbit(rel: Vector2) -> void:
	var pivot := camera.global_position - camera.global_basis.z * pivot_dist
	_look(rel)
	camera.global_position = pivot + camera.global_basis.z * pivot_dist


func _look(rel: Vector2) -> void:
	var k := 0.0055 * float(prefs.v("look_sens"))
	cam_yaw -= rel.x * k
	cam_pitch = clampf(cam_pitch - rel.y * k * (-1.0 if prefs.v("invert_y") else 1.0), -1.55, 1.55)
	camera.rotation = Vector3(cam_pitch, cam_yaw, 0)


func _pan(rel: Vector2) -> void:
	var k := pivot_dist * 0.0016
	camera.global_position += camera.global_basis.x * (-rel.x * k) + camera.global_basis.y * (rel.y * k)


func _zoom(f: float) -> void:
	var pivot := camera.global_position - camera.global_basis.z * pivot_dist
	pivot_dist = clampf(pivot_dist * f, 0.4, 500.0)
	camera.global_position = pivot + camera.global_basis.z * pivot_dist


func look_from(where: String) -> void:
	var pivot := camera.global_position - camera.global_basis.z * pivot_dist
	if not selection.is_empty():
		pivot = _pivot()
	match where:
		"top":
			cam_yaw = 0.0
			cam_pitch = -1.55
		"front":
			cam_yaw = 0.0
			cam_pitch = 0.0
		"side":
			cam_yaw = PI / 2.0
			cam_pitch = 0.0
	camera.rotation = Vector3(cam_pitch, cam_yaw, 0)
	camera.global_position = pivot + camera.global_basis.z * pivot_dist


func camera_shot() -> Array:
	var p := camera.global_position
	return [LevelContent.arr(p), LevelContent.arr(p - camera.global_basis.z * 8.0)]


func fly_to(from, to) -> void:
	var p := LevelContent.v3(from)
	var l := LevelContent.v3(to)
	if p.distance_to(l) < 0.1:
		return
	camera.look_at_from_position(p, l)
	cam_yaw = camera.rotation.y
	cam_pitch = camera.rotation.x
	pivot_dist = p.distance_to(l)


# ================================================================ Ansicht und Einstellungen

func set_view(m: int) -> void:
	prefs.put("view_mode", m)
	for i in mode_buttons.size():
		mode_buttons[i].set_pressed_no_signal(i == m - 1)
	if world != null:
		view.apply(m)
		_apply_labels()


func toggle_pref(k: String) -> void:
	prefs.put(k, not bool(prefs.v(k)))
	apply_prefs()
	var names := {"grid": "Raster", "hitboxes": "Hitboxen", "labels": "Namen", "triggers": "Event-/Teleport-Boxen", "snap": "Einrasten", "local_axes": "Lokale Achsen", "show_outliner": "Outliner", "show_inspector": "Inspektor"}
	status("%s: %s" % [names.get(k, k), "an" if prefs.v(k) else "aus"])


func apply_prefs() -> void:
	_apply_scale()
	camera.fov = float(prefs.v("fov"))
	camera.far = float(prefs.v("far"))
	outliner_box.get_parent().visible = bool(prefs.v("show_outliner"))
	inspector.get_parent().visible = bool(prefs.v("show_inspector"))
	dock.visible = bool(prefs.v("show_outliner")) or bool(prefs.v("show_inspector"))
	for i in mode_buttons.size():
		mode_buttons[i].set_pressed_no_signal(i == int(prefs.v("view_mode")) - 1)
	set_tool(tool_mode)
	grid_center = Vector3.INF
	lines_dirty = true
	_apply_labels()


func _apply_labels() -> void:
	if world == null or visuals.root == null:
		return
	for t in visuals.root.find_children("*", "Label3D", true, false):
		t.visible = bool(prefs.v("labels"))
	for id in doc.recs:
		if doc.recs[id].type in VOLUMES and doc.alive(id) and visuals.entries.has(id):
			visuals.entries[id].roots[0].visible = bool(prefs.v("triggers")) and not hidden_ids.has(id)


func refresh_lines() -> void:
	lines_dirty = true


func _rebuild_lines() -> void:
	lines_dirty = false
	if world == null:
		return
	var segs: Array = []
	if prefs.v("hitboxes"):
		var owner_of := {}
		for id in visuals.entries:
			for n in visuals.entries[id].roots:
				owner_of[n] = id
		for cs in world.find_children("*", "CollisionShape3D", true, false):
			var p: Node = cs
			while p != null and p != world and not owner_of.has(p):
				p = p.get_parent()
			var id: String = owner_of.get(p, "")
			if id != "" and (not doc.alive(id) or hidden_ids.has(id) or doc.recs[id].hit.get("none", false) or not doc.recs[id].hit.is_empty()):
				continue
			var col := Color(0.3, 1.0, 0.45, 0.55)
			if id in selection:
				col = Color(1.0, 0.95, 0.3, 0.95)
			view.shape_lines(segs, cs, col)
		for id in doc.recs:
			if not doc.alive(id) or hidden_ids.has(id):
				continue
			var rec: Dictionary = doc.recs[id]
			var col := Color(1.0, 0.95, 0.3, 1.0) if id in selection else Color(0.3, 1.0, 0.45, 0.6)
			if rec.type in ACTORS and visuals.entries.has(id):
				var c: Vector2 = visuals.entries[id].roots[0].get_meta("capsule", Vector2(0.42, 1.8))
				view.cylinder_lines(segs, Transform3D(Basis.IDENTITY, rec.p + Vector3(0, c.y * 0.5, 0)), c.x, c.y, Color(1.0, 0.35, 0.3, 0.8))
			elif rec.kind == "add" or (rec.kind == "obj" and not rec.hit.is_empty() and not rec.hit.get("none", false)):
				var h := hitbox_of(id)
				if h.has("size") and visuals.entries.has(id):
					var n: Node3D = visuals.entries[id].roots[0]
					view.box_lines(segs, n.global_transform * Transform3D(Basis.IDENTITY, h.off), h.size, col)
				elif h.has("mesh"):
					var box := _world_box(id)
					view.box_lines(segs, Transform3D(Basis.IDENTITY, box.get_center()), box.size, col)
	view.set_lines(segs)
	_rebuild_selection_lines()


func _rebuild_selection_lines() -> void:
	var segs: Array = []
	for i in mini(selection.size(), 150):
		var id: String = selection[i]
		if not doc.alive(id):
			continue
		var rec: Dictionary = doc.recs[id]
		var col := Color(1.0, 0.62, 0.1) if id == active else Color(0.95, 0.42, 0.1, 0.8)
		if rec.type in VOLUMES:
			view.box_lines(segs, Transform3D(Basis(Vector3.UP, rec.r.y), rec.p), vol_size(rec), col)
		else:
			var box := _world_box(id).grow(0.02)
			view.box_lines(segs, Transform3D(Basis.IDENTITY, box.get_center()), box.size, col)
		if rec.type == "boss":
			var c: Vector3 = rec.p
			var r := float(rec.props.get("radius", 0.0))
			if r > 0.0:
				view.cylinder_lines(segs, Transform3D(Basis.IDENTITY, c + Vector3(0, 1, 0)), r, 2.0, Color(1.0, 0.3, 0.3, 0.6))
		if rec.type == "teleport" and rec.props.has("pos") and rec.props.get("area", "") == "":
			var to := LevelContent.v3(rec.props.pos)
			segs.append([rec.p, to, Color(0.2, 0.9, 1.0)])
			view.cylinder_lines(segs, Transform3D(Basis.IDENTITY, to + Vector3(0, 0.9, 0)), 0.4, 1.8, Color(0.2, 0.9, 1.0))
	for id in doc.recs:
		if prefs.v("triggers") and doc.alive(id) and doc.recs[id].type in VOLUMES and not id in selection and not hidden_ids.has(id):
			var rec: Dictionary = doc.recs[id]
			view.box_lines(segs, Transform3D(Basis(Vector3.UP, rec.r.y), rec.p), vol_size(rec), {"teleport": Color(0.2, 0.9, 1.0, 0.6), "wall": Color(1.0, 0.25, 0.3, 0.6), "passage": Color(0.3, 1.0, 0.45, 0.6), "hint": Color(0.6, 0.5, 1.0, 0.5)}.get(rec.type, Color(1.0, 0.62, 0.15, 0.6)))
	if face_edit and active != "" and face_sel >= 0 and doc.alive(active):
		var md: Dictionary = doc.recs[active].get("mesh", {})
		var e = visuals.entries.get(active)
		var faces: Array = md.get("faces", [])
		if not md.is_empty() and face_sel < faces.size() and e != null and not e.roots.is_empty() and is_instance_valid(e.roots[0]):
			var xf: Transform3D = (e.roots[0] as Node3D).global_transform
			var verts: Array = md.get("verts", [])
			var pts: Array = []
			for vi in faces[face_sel]:
				pts.append(xf * LevelMesh.v3(verts[int(vi)]))
			if pts.size() >= 3:
				var hi := Color(0.2, 1.0, 0.9, 1.0)
				var fill := Color(0.2, 1.0, 0.9, 0.3)
				var ctr := Vector3.ZERO
				for p in pts:
					ctr += p
				ctr /= float(pts.size())
				for i in pts.size():
					segs.append([pts[i], pts[(i + 1) % pts.size()], hi])
					segs.append([ctr, pts[i], fill])
	if cine_panel.visible:
		cine_panel.draw_paths(segs)
	var g := _active_group()
	if not g.is_empty():
		var o: Vector3 = g.origin
		for a in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			segs.append([o - a * 0.35, o + a * 0.35, Color.WHITE])
	if segs.is_empty():
		sel_lines.mesh = null
		return
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES, sel_mat)
	for s in segs:
		im.surface_set_color(s[2])
		im.surface_add_vertex(s[0])
		im.surface_set_color(s[2])
		im.surface_add_vertex(s[1])
	im.surface_end()
	sel_lines.mesh = im


# ================================================================ Eingabe

func _on_view_input(e: InputEvent) -> void:
	if world == null:
		return
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			sub_box.grab_focus()
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				_left(mb)
			MOUSE_BUTTON_RIGHT:
				if mb.pressed:
					if not xf.is_empty():
						cancel_transform()
						return
					if not extrude.is_empty():
						cancel_extrude()
						return
					right_press = mb.position
					flying = true
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
					held.clear()
				elif flying:
					flying = false
					held.clear()
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
					Input.warp_mouse(sub_box.global_position + right_press)
					if press_time_short(mb) and camera.global_position == fly_start and not face_edit:
						_pick_list(right_press)
				if mb.pressed:
					fly_start = camera.global_position
					fly_rot = camera.rotation
					right_time = Time.get_ticks_msec()
			MOUSE_BUTTON_MIDDLE:
				orbiting = mb.pressed and not mb.shift_pressed
				panning = mb.pressed and mb.shift_pressed
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if not mb.pressed:
					return
				var up := mb.button_index == MOUSE_BUTTON_WHEEL_UP
				if flying:
					prefs.put("fly_speed", clampf(float(prefs.v("fly_speed")) * (1.2 if up else 1.0 / 1.2), 1.0, 100.0))
					status(Lang.t("Flugtempo %.0f m/s") % prefs.v("fly_speed"))
				else:
					_zoom(0.88 if up else 1.0 / 0.88)
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if flying:
			_look(mm.relative)
		elif orbiting:
			_orbit(mm.relative)
		elif panning:
			_pan(mm.relative)
		elif not xf.is_empty():
			xf.ctrl = mm.ctrl_pressed or mm.meta_pressed
			_apply_transform()
		elif not extrude.is_empty():
			extrude.ctrl = mm.ctrl_pressed or mm.meta_pressed
			_apply_extrude()
		elif box_from != null:
			overlay.queue_redraw()
	elif e is InputEventPanGesture:
		if e.shift_pressed:
			_pan(-e.delta * 12.0)
		elif e.ctrl_pressed or e.meta_pressed:
			_zoom(1.0 + e.delta.y * 0.04)
		else:
			_orbit(-e.delta * 6.0)
	elif e is InputEventMagnifyGesture:
		_zoom(1.0 / e.factor)


var fly_start := Vector3.ZERO
var fly_rot := Vector3.ZERO
var right_time := 0


func press_time_short(_mb) -> bool:
	return Time.get_ticks_msec() - right_time < 280 and camera.rotation.distance_to(fly_rot) < 0.02


func _left(mb: InputEventMouseButton) -> void:
	var mouse := mb.position
	if mb.pressed:
		if not extrude.is_empty():
			confirm_extrude()
			return
		if not xf.is_empty():
			var h: String = gizmo.handle_at(camera, mouse)
			if h != "" and h != "xyz" and not xf.drag and xf.axis == "":
				# Achse anklicken, dann mit der Maus bewegen
				xf.axis = h
				xf.start = mouse
				_apply_transform()
			else:
				confirm_transform()
			return
		if mb.alt_pressed and hits_at(mouse).is_empty():
			orbiting = true
			return
		var handle: String = gizmo.handle_at(camera, mouse)
		if handle != "" and not face_edit:
			press_pos = mouse
			start_transform(gizmo.mode, "" if handle == "xyz" else handle, true)
			return
		press_pos = mouse
		box_from = mouse
	else:
		orbiting = false
		# Shift, Strg oder Befehlstaste (Mac) ergänzt die Auswahl
		var add: bool = mb.shift_pressed or mb.ctrl_pressed or mb.meta_pressed
		if not xf.is_empty() and xf.drag:
			# Nur angeklickt, nicht gezogen: als normaler Klick werten (nächstes Objekt darunter)
			if mouse.distance_to(press_pos) < 4.0:
				cancel_transform()
				_click(mouse, add, mb.alt_pressed)
			else:
				confirm_transform()
			return
		if face_edit:
			box_from = null
			overlay.queue_redraw()
			_click(mouse, add, mb.alt_pressed)
			return
		if box_from == null:
			return
		var from: Vector2 = box_from
		box_from = null
		overlay.queue_redraw()
		if from.distance_to(mouse) < 6.0:
			_click(mouse, add, mb.alt_pressed)
		else:
			_box_select(Rect2(from, mouse - from).abs(), add)


func _box_select(rect: Rect2, add_to: bool) -> void:
	var ids: Array = selection.duplicate() if add_to else []
	for id in doc.recs:
		var rec: Dictionary = doc.recs[id]
		if not doc.alive(id) or hidden_ids.has(id) or rec.type == "collider":
			continue
		var c := _world_box(id).get_center()
		if camera.is_position_behind(c) or camera.global_position.distance_to(c) > 120.0:
			continue
		if rect.has_point(camera.unproject_position(c)):
			for i in _with_group(id, false):
				if not ids.has(i):
					ids.append(i)
	select(ids)
	status(Lang.t("%d ausgewählt.") % selection.size())


func _draw_overlay() -> void:
	if box_from != null:
		var r := Rect2(box_from, overlay.get_local_mouse_position() - box_from).abs()
		if r.size.length() > 6.0:
			overlay.draw_rect(r, Color(0.3, 0.55, 1.0, 0.12), true)
			overlay.draw_rect(r, Color(0.45, 0.7, 1.0, 0.9), false, 1.0)


func _typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


func _input(e: InputEvent) -> void:
	if not (e is InputEventKey) or world == null or dialogs.open():
		return
	var key := e as InputEventKey
	if flying:
		var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
		if code in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E, KEY_SHIFT]:
			held[code] = key.pressed
			get_viewport().set_input_as_handled()
		return
	if not xf.is_empty():
		if key.pressed or key.keycode in [KEY_CTRL, KEY_META]:
			_transform_key(key)
		get_viewport().set_input_as_handled()
		return
	if not extrude.is_empty():
		if key.pressed or key.keycode in [KEY_CTRL, KEY_META]:
			_extrude_key(key)
		get_viewport().set_input_as_handled()
		return
	if not key.pressed or key.echo and not (key.keycode in [KEY_Z, KEY_Y]):
		return
	var action: String = prefs.action_of(key)
	if _typing():
		if action == "save":
			save()
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_ESCAPE:
			get_viewport().gui_release_focus()
			get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_ESCAPE:
		if hitbox_edit:
			toggle_hitbox_edit()
		elif face_edit:
			toggle_face_mode()
		else:
			select([])
		get_viewport().set_input_as_handled()
		return
	if action == "":
		return
	get_viewport().set_input_as_handled()
	run_action(action)


func run_action(action: String) -> void:
	match action:
		"save": save()
		"undo": undo()
		"redo": redo()
		"add": open_add_menu(true)
		"move", "rotate", "scale": start_transform(action)
		"duplicate": duplicate_selection()
		"copy": copy_selection()
		"paste": paste()
		"delete": delete_selection()
		"select_all": select_all()
		"select_none": select([])
		"group": group_selection()
		"ungroup": ungroup_selection()
		"hide": hide_selection()
		"unhide": unhide_all()
		"focus": focus_selection()
		"drop": drop_to_floor()
		"edit_hitbox": toggle_hitbox_edit()
		"face_mode": toggle_face_mode()
		"extrude": start_extrude()
		"view_wire": set_view(1)
		"view_solid": set_view(2)
		"view_material": set_view(3)
		"view_game": set_view(4)
		"toggle_grid": toggle_pref("grid")
		"toggle_snap": toggle_pref("snap")
		"toggle_hitboxes": toggle_pref("hitboxes")
		"toggle_labels": toggle_pref("labels")
		"toggle_local": toggle_pref("local_axes")
		"view_top": look_from("top")
		"view_front": look_from("front")
		"view_side": look_from("side")
		"assets": show_browser(not browser.visible)
		"import": dialogs.import_asset()
		"test": test_here()
		"fullscreen": toggle_fullscreen()
		"help": dialogs.help()


func _process(delta):
	if world == null:
		return
	if flying:
		var move := Vector3.ZERO
		var b := camera.global_basis
		if held.get(KEY_W, false):
			move -= b.z
		if held.get(KEY_S, false):
			move += b.z
		if held.get(KEY_A, false):
			move -= b.x
		if held.get(KEY_D, false):
			move += b.x
		if held.get(KEY_E, false):
			move += Vector3.UP
		if held.get(KEY_Q, false):
			move -= Vector3.UP
		if move != Vector3.ZERO:
			var speed := float(prefs.v("fly_speed")) * (3.0 if held.get(KEY_SHIFT, false) else 1.0)
			camera.global_position += move.normalized() * speed * delta
	if env_dirty:
		_apply_env()
	if outliner_dirty and xf.is_empty():
		refresh_outliner()
	if world.weather:
		world.weather.global_position = camera.global_position - Vector3(0, 2, 0)
	var cp := camera.global_position
	if grid_center == Vector3.INF or cp.distance_to(grid_center) > 8.0:
		grid_center = cp
		var y := 0.0
		if doc.alive(active):
			y = _world_box(active).position.y
		view.rebuild_grid(bool(prefs.v("grid")), float(prefs.v("grid_step")), cp, y)
	if lines_dirty:
		_rebuild_lines()
	selection = selection.filter(func(i): return doc.alive(i))
	if not selection.is_empty() and not face_edit and (tool_mode != "select" or not xf.is_empty()):
		gizmo.visible = true
		gizmo.mode = xf.mode if not xf.is_empty() else tool_mode
		gizmo.axes_basis = xf.basis if not xf.is_empty() else _axes_basis()
		var p: Vector3 = _pivot() if xf.is_empty() or xf.mode == "move" else xf.pivot
		gizmo.update_view(camera, p, "" if xf.is_empty() else xf.axis)
	else:
		gizmo.visible = false
	info_label.text = Lang.t("%d ausgewählt · Kamera %.1f %.1f %.1f · %d FPS") % [selection.size(), cp.x, cp.y, cp.z, Engine.get_frames_per_second()]
	var every := float(prefs.v("autosave_min"))
	if every > 0.0:
		autosave_t += delta
		if autosave_t >= every * 60.0 and xf.is_empty() and doc.dirty() and not (coop != null and coop.is_guest()):
			autosave_t = 0.0
			save()
