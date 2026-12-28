extends Node
# Kleiner Level-Editor (eigenständige Szene: res://level_editor.tscn).
#
# Ablauf: Gebiet wählen -> Level wird wie im Spiel aus dem Code gebaut (Areas.build_edit_base)
# und die gespeicherten Handänderungen (maps/<gebiet>_edits.json) sind schon angewendet.
# Objekte anklicken und an den Pfeilen verschieben, Größe im rechten Panel ändern, neue
# Assets aus dem Browser setzen. "Speichern" schreibt nur die Unterschiede zum Generator
# in maps/<gebiet>_edits.json - genau das Format, das auch das Godot-Dock nutzt. Der
# Generator-Code bleibt unangetastet, die KI kann normal weiterarbeiten.

const LevelEdits = preload("res://scripts/world/level_edits.gd")
const ASSET_ROOT = "res://assets"
const MODEL_EXTS = ["glb", "gltf", "tscn", "scn", "fbx", "obj", "dae"]
const KIT_FILES = [
	"res://assets/models/props.glb",
	"res://assets/models/props2.glb",
	"res://assets/models/props3.glb",
	"res://assets/models/world.glb",
	"res://assets/models/weapons.glb",
	"res://assets/models/boss_extra.glb",
	"res://assets/models/fackelhalter.glb",
	"res://assets/models/tafeln.glb",
	"res://assets/models/glutmal/glutmal.gltf",
]
const KIT_ALIASES = {"glutmal": "bonfire", "breaking": "breaking_wheel"}
const AXIS_COLORS = {
	"x": Color(1.0, 0.28, 0.22),
	"y": Color(0.32, 0.95, 0.34),
	"z": Color(0.32, 0.58, 1.0),
}

var area := ""
var world: World = null
var camera: Camera3D
var cam_yaw := 0.0
var cam_pitch := 0.0
var cam_speed := 12.0
var cam_looking := false
var held_keys := {}   # gedrückte Flugtasten (aus Tastatur-Ereignissen, nicht aus Abfrage)

var units: Array = []            # [{node, aabb}] direkte Kinder von nav/deco mit Mesh
var unit_aabb: Dictionary = {}   # Node -> lokale AABB
var selected: Node3D = null
var scale_base := Vector3.ONE

var gizmo: Node3D
var gizmo_mats: Dictionary = {}
var hover_axis := ""
var drag_axis := ""
var drag_valid := false
var drag_t0 := 0.0
var drag_start := Vector3.ZERO
var drag_origin := Vector3.ZERO
var drag_dir := Vector3.ZERO
var sel_center := Vector3.ZERO
var box_outline: MeshInstance3D
var outline_mat: StandardMaterial3D

var dirty := false
var loading := false

# Das Welt-Skript und ein paar Laufzeitknoten greifen auf G.main zu (Spieler, Kamera,
# HUD). Im Editor gibt es die nicht; diese Platzhalter verhindern Fehler, solange das
# Gebiet nur angezeigt und bearbeitet wird.
var player = null
var cam_rig = null
var in_game := false
var hud = null
var menus = null
var fx_root: Node3D

var layer: CanvasLayer
var menu_root: Control
var top_title: Label
var top_status: Label
var save_btn: Button
var left_panel: PanelContainer
var right_panel: PanelContainer
var sel_name: Label
var sel_pos: Label
var sel_scale: Label
var asset_list: ItemList
var asset_search: LineEdit
var asset_cat: OptionButton
var asset_count: Label
var asset_entries: Array = []
var asset_filtered: Array = []
var asset_categories: Array = []
var loading_label: Label
var confirm_switch: ConfirmationDialog
var confirm_game: ConfirmationDialog


func _exit_tree():
	if G.main == self:
		G.main = null


func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		held_keys.clear()


func _ready():
	get_window().title = "Aschenkrone – Level-Editor"
	_build_camera()
	_build_gizmo()
	_build_outline()
	_build_ui()
	_refresh_catalog()
	_show_menu()


# ================================================================ 3D-Aufbau

func _build_camera():
	camera = Camera3D.new()
	camera.fov = 65.0
	camera.near = 0.1
	camera.far = 1800.0
	add_child(camera)
	camera.current = true


func _build_gizmo():
	gizmo = Node3D.new()
	gizmo.visible = false
	add_child(gizmo)
	for key in ["x", "y", "z"]:
		var mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = AXIS_COLORS[key]
		mat.no_depth_test = true
		mat.disable_fog = true
		mat.render_priority = 5
		gizmo_mats[key] = mat
		var axis = Node3D.new()
		var shaft = MeshInstance3D.new()
		var sm = CylinderMesh.new()
		sm.top_radius = 0.035
		sm.bottom_radius = 0.035
		sm.height = 0.8
		sm.radial_segments = 8
		shaft.mesh = sm
		shaft.material_override = mat
		shaft.position = Vector3(0, 0.4, 0)
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		axis.add_child(shaft)
		var tip = MeshInstance3D.new()
		var tm = CylinderMesh.new()
		tm.top_radius = 0.0
		tm.bottom_radius = 0.14
		tm.height = 0.3
		tm.radial_segments = 12
		tip.mesh = tm
		tip.material_override = mat
		tip.position = Vector3(0, 0.95, 0)
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		axis.add_child(tip)
		if key == "x":
			axis.rotation.z = -PI / 2.0
		elif key == "z":
			axis.rotation.x = PI / 2.0
		axis.name = "axis_" + key
		gizmo.add_child(axis)


func _build_outline():
	outline_mat = StandardMaterial3D.new()
	outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline_mat.albedo_color = Color(1.0, 0.9, 0.25)
	outline_mat.no_depth_test = true
	outline_mat.disable_fog = true
	outline_mat.render_priority = 4
	box_outline = MeshInstance3D.new()
	box_outline.material_override = outline_mat
	box_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box_outline.visible = false
	add_child(box_outline)


# ================================================================ UI

func _label(text: String, size: int = 0, color: Color = Color(1, 1, 1)) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	return l


func _panel_style() -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.1, 0.9)
	sb.border_color = Color(0.25, 0.28, 0.36, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	return sb


func _build_ui():
	layer = CanvasLayer.new()
	add_child(layer)

	# ---- Obere Leiste
	var top = PanelContainer.new()
	top.add_theme_stylebox_override("panel", _panel_style())
	top.anchor_left = 0.0
	top.anchor_right = 1.0
	top.offset_left = 8.0
	top.offset_right = -8.0
	top.offset_top = 8.0
	top.offset_bottom = 58.0
	layer.add_child(top)
	var top_row = HBoxContainer.new()
	top.add_child(top_row)
	top_title = _label("Aschenkrone – Level-Editor", 20)
	top_row.add_child(top_title)
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	top_status = _label("", 14, Color(0.7, 0.85, 0.7))
	top_row.add_child(top_status)
	save_btn = Button.new()
	save_btn.text = "Speichern"
	save_btn.tooltip_text = "Änderungen in maps/<gebiet>_edits.json schreiben (Strg+S)"
	save_btn.pressed.connect(_save)
	top_row.add_child(save_btn)
	var switch_btn = Button.new()
	switch_btn.text = "Level wechseln"
	switch_btn.pressed.connect(_on_switch_pressed)
	top_row.add_child(switch_btn)
	var game_btn = Button.new()
	game_btn.text = "Zum Spiel"
	game_btn.tooltip_text = "Level-Editor schließen und das Spiel starten"
	game_btn.pressed.connect(_on_game_pressed)
	top_row.add_child(game_btn)

	# ---- Linkes Panel: Assets
	left_panel = PanelContainer.new()
	left_panel.add_theme_stylebox_override("panel", _panel_style())
	left_panel.anchor_left = 0.0
	left_panel.anchor_right = 0.0
	left_panel.anchor_top = 0.0
	left_panel.anchor_bottom = 1.0
	left_panel.offset_left = 8.0
	left_panel.offset_right = 318.0
	left_panel.offset_top = 66.0
	left_panel.offset_bottom = -40.0
	layer.add_child(left_panel)
	var left_v = VBoxContainer.new()
	left_panel.add_child(left_v)
	left_v.add_child(_label("Assets", 18))
	asset_search = LineEdit.new()
	asset_search.placeholder_text = "Suchen (Name, Ordner, Pfad) ..."
	asset_search.clear_button_enabled = true
	asset_search.text_changed.connect(func(_t): _apply_asset_filter())
	left_v.add_child(asset_search)
	asset_cat = OptionButton.new()
	asset_cat.item_selected.connect(func(_i): _apply_asset_filter())
	left_v.add_child(asset_cat)
	asset_count = _label("Lade Assets ...", 13, Color(0.7, 0.73, 0.78))
	left_v.add_child(asset_count)
	asset_list = ItemList.new()
	asset_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	asset_list.custom_minimum_size = Vector2(0, 160)
	asset_list.item_activated.connect(func(_i): _place_selected_asset())
	left_v.add_child(asset_list)
	var place_btn = Button.new()
	place_btn.text = "In die Szene setzen"
	place_btn.pressed.connect(_place_selected_asset)
	left_v.add_child(place_btn)
	var ahint = _label("Doppelklick oder Knopf setzt das Asset vor die Kamera (bzw. auf die Fläche darunter). Danach mit den Pfeilen verschieben.", 12, Color(0.62, 0.65, 0.7))
	ahint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_v.add_child(ahint)

	# ---- Rechtes Panel: Auswahl
	right_panel = PanelContainer.new()
	right_panel.add_theme_stylebox_override("panel", _panel_style())
	right_panel.anchor_left = 1.0
	right_panel.anchor_right = 1.0
	right_panel.offset_left = -312.0
	right_panel.offset_right = -8.0
	right_panel.offset_top = 66.0
	right_panel.offset_bottom = 66.0 + 236.0
	right_panel.visible = false
	layer.add_child(right_panel)
	var right_v = VBoxContainer.new()
	right_panel.add_child(right_v)
	right_v.add_child(_label("Auswahl", 18))
	sel_name = _label("", 14)
	sel_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_v.add_child(sel_name)
	sel_pos = _label("", 13, Color(0.75, 0.78, 0.84))
	right_v.add_child(sel_pos)
	right_v.add_child(HSeparator.new())
	right_v.add_child(_label("Größe", 15))
	var scale_row = HBoxContainer.new()
	var minus = Button.new()
	minus.text = "−"
	minus.custom_minimum_size = Vector2(44, 32)
	minus.pressed.connect(func(): _scale_by(1.0 / 1.1))
	scale_row.add_child(minus)
	var plus = Button.new()
	plus.text = "+"
	plus.custom_minimum_size = Vector2(44, 32)
	plus.pressed.connect(func(): _scale_by(1.1))
	scale_row.add_child(plus)
	var reset = Button.new()
	reset.text = "Zurücksetzen"
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.pressed.connect(_scale_reset)
	scale_row.add_child(reset)
	right_v.add_child(scale_row)
	sel_scale = _label("100 %", 14)
	right_v.add_child(sel_scale)
	var shint = _label("Pfeile in der Szene ziehen: verschieben.", 12, Color(0.62, 0.65, 0.7))
	shint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_v.add_child(shint)

	# ---- Untere Hinweiszeile
	var bottom = PanelContainer.new()
	bottom.add_theme_stylebox_override("panel", _panel_style())
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 8.0
	bottom.offset_right = -8.0
	bottom.offset_top = -36.0
	bottom.offset_bottom = -6.0
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bottom)
	var btext = _label("Rechtsklick halten + Maus: umsehen  ·  WASD / Q / E: fliegen  ·  Shift: schneller  ·  Mausrad: Flugtempo  ·  Linksklick: auswählen  ·  Pfeile ziehen: verschieben  ·  Strg+S: speichern", 13, Color(0.8, 0.82, 0.86))
	btext.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btext.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(btext)

	# ---- Ladeanzeige
	loading_label = _label("Lade ...", 28)
	loading_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	loading_label.visible = false
	loading_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(loading_label)

	# ---- Dialog beim Wechsel mit ungespeicherten Änderungen
	confirm_switch = ConfirmationDialog.new()
	confirm_switch.title = "Ungespeicherte Änderungen"
	confirm_switch.dialog_text = "Du hast ungespeicherte Änderungen. Vor dem Wechsel speichern?"
	confirm_switch.ok_button_text = "Speichern & wechseln"
	confirm_switch.get_cancel_button().text = "Weiter bearbeiten"
	confirm_switch.confirmed.connect(_on_switch_confirmed)
	add_child(confirm_switch)
	confirm_game = ConfirmationDialog.new()
	confirm_game.title = "Ungespeicherte Änderungen"
	confirm_game.dialog_text = "Du hast ungespeicherte Änderungen. Vor dem Spiel speichern?"
	confirm_game.ok_button_text = "Speichern & spielen"
	confirm_game.get_cancel_button().text = "Weiter bearbeiten"
	confirm_game.confirmed.connect(_on_game_confirmed)
	add_child(confirm_game)


func _build_menu():
	menu_root = ColorRect.new()
	menu_root.color = Color(0.055, 0.065, 0.095)
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(menu_root)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(center)
	var v = VBoxContainer.new()
	v.custom_minimum_size = Vector2(560, 0)
	v.add_theme_constant_override("separation", 14)
	center.add_child(v)
	var title = _label("Aschenkrone – Level-Editor", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub = _label("Gebiet wählen", 18, Color(0.75, 0.78, 0.84))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	for a in Areas.NAMES:
		var b = Button.new()
		b.text = String(Areas.NAMES[a])
		b.custom_minimum_size = Vector2(268, 46)
		b.pressed.connect(_on_area_button.bind(a))
		grid.add_child(b)
	var hint = _label("Die Level werden weiter aus dem Code gebaut. Deine Änderungen werden getrennt in maps/<gebiet>_edits.json gespeichert.", 13, Color(0.6, 0.63, 0.68))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)


func _show_menu():
	if menu_root == null:
		_build_menu()
	menu_root.visible = true
	loading_label.visible = false
	top_title.text = "Aschenkrone – Level-Editor"
	top_status.text = ""
	save_btn.disabled = true
	right_panel.visible = false
	_clear_selection()


# ================================================================ Gebiet laden

func _on_area_button(a: String):
	_open_area(a)


func _open_area(a: String):
	if loading:
		return
	loading = true
	_close_world()
	menu_root.visible = false
	loading_label.text = "Lade %s ..." % String(Areas.NAMES.get(a, a))
	loading_label.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	if G.S.is_empty():
		G.new_game("ritter")
	area = a
	G.main = self
	world = Areas.build_edit_base(a)
	LevelEdits.cleanup_for_editor(world)
	add_child(world)
	_freeze_tree(world)
	_setup_camera_from_spawn()
	_build_units()
	_clear_selection()
	top_title.text = "Level-Editor: %s" % String(Areas.NAMES.get(a, a))
	top_status.text = "Änderungen werden nach maps/%s_edits.json gespeichert." % a
	save_btn.disabled = false
	loading_label.visible = false
	dirty = false
	loading = false


func _close_world():
	_clear_selection()
	units.clear()
	unit_aabb.clear()
	if world != null:
		world.queue_free()
		world = null
	area = ""
	if G.main == self:
		G.main = null


# Laufzeit-Skripte (flackernde Lichter, drehende Teile, Welt-Physik) anhalten. Sonst
# würden sich Objekte im Editor weiterbewegen und beim Speichern als "verschoben" landen.
func _freeze_tree(n: Node):
	for c in n.get_children():
		c.set_process(false)
		c.set_physics_process(false)
		_freeze_tree(c)


func _setup_camera_from_spawn():
	var pos := Vector3(0, 4, 10)
	var yaw := 0.0
	if world.spawns.size() > 0:
		var sp = world.spawns.values()[0]
		if sp is Array and sp.size() >= 2:
			pos = sp[0]
			yaw = sp[1]
	cam_yaw = yaw
	cam_pitch = -0.22
	var fwd = Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	camera.global_position = pos - fwd * 7.0 + Vector3(0, 4.0, 0)
	camera.rotation = Vector3(cam_pitch, cam_yaw, 0)
	cam_speed = 12.0


# ================================================================ Einheiten & Auswahl

func _local_aabb(unit: Node3D) -> Variant:
	var has := false
	var out := AABB()
	if unit is MeshInstance3D and unit.mesh != null:
		out = unit.mesh.get_aabb()
		has = true
	for mi in unit.find_children("*", "MeshInstance3D", true, false):
		if not (mi is MeshInstance3D) or mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != unit and p != null:
			if p is Node3D:
				xf = p.transform * xf
			p = p.get_parent()
		var bb: AABB = xf * mi.mesh.get_aabb()
		if not has:
			out = bb
			has = true
		else:
			out = out.merge(bb)
	if not has:
		return null
	return out


func _build_units():
	units.clear()
	unit_aabb.clear()
	if world == null:
		return
	for grp in ["nav", "deco"]:
		var root = world.get_node_or_null(grp)
		if root == null:
			continue
		for c in root.get_children():
			if not (c is Node3D) or not c.visible:
				continue
			var aabb = _local_aabb(c)
			if aabb == null:
				continue
			units.append({"node": c, "aabb": aabb})
			unit_aabb[c] = aabb


func _unit_global_aabb(node: Node3D) -> AABB:
	var a: AABB = unit_aabb.get(node, AABB())
	return node.global_transform * a


func _pick_unit(ray_o: Vector3, ray_d: Vector3, max_d: float = 1800.0) -> Dictionary:
	var best = {}
	var best_d = max_d
	for u in units:
		var n: Node3D = u.node
		if not is_instance_valid(n) or not n.is_inside_tree() or not n.is_visible_in_tree():
			continue
		var ga: AABB = n.global_transform * u.aabb
		var hit = ga.intersects_segment(ray_o, ray_o + ray_d * best_d)
		if hit != null:
			var d = ray_o.distance_to(hit)
			if d < best_d:
				best_d = d
				best = {"node": n, "pos": hit, "dist": d}
	return best


func _select(node: Node3D):
	selected = node
	if node == null or not is_instance_valid(node) or not unit_aabb.has(node):
		_clear_selection()
		return
	scale_base = node.scale
	right_panel.visible = true
	gizmo.visible = true
	box_outline.visible = true
	_refresh_selection_panel()


func _clear_selection():
	selected = null
	hover_axis = ""
	drag_axis = ""
	if gizmo != null:
		gizmo.visible = false
	if box_outline != null:
		box_outline.visible = false
	if right_panel != null:
		right_panel.visible = false


func _refresh_selection_panel():
	if selected == null or not is_instance_valid(selected):
		return
	sel_name.text = String(selected.name)
	var p = selected.global_position
	sel_pos.text = "Position: %.2f / %.2f / %.2f" % [p.x, p.y, p.z]
	var f = 1.0
	if absf(scale_base.x) > 0.0001:
		f = selected.scale.x / scale_base.x
	sel_scale.text = "Größe: %d %%  (Faktor %.2f)" % [roundi(f * 100.0), selected.scale.x]


func _scale_by(f: float):
	if selected == null or not is_instance_valid(selected):
		return
	var s = selected.scale * f
	s = Vector3(clampf(s.x, 0.02, 60.0), clampf(s.y, 0.02, 60.0), clampf(s.z, 0.02, 60.0))
	selected.scale = s
	dirty = true
	_refresh_selection_panel()


func _scale_reset():
	if selected == null or not is_instance_valid(selected):
		return
	selected.scale = scale_base
	dirty = true
	_refresh_selection_panel()


# ================================================================ Gizmo & Umriss

func _axis_dir(a: String) -> Vector3:
	if a == "x":
		return Vector3.RIGHT
	if a == "y":
		return Vector3.UP
	return Vector3.BACK  # +Z


func _update_gizmo():
	if selected == null or not is_instance_valid(selected) or not unit_aabb.has(selected):
		gizmo.visible = false
		box_outline.visible = false
		return
	var ga = _unit_global_aabb(selected)
	sel_center = ga.get_center()
	gizmo.global_position = sel_center
	var dist = camera.global_position.distance_to(sel_center)
	var length = clampf(dist * 0.13, 0.6, 30.0)
	gizmo.scale = Vector3.ONE * length
	for key in gizmo_mats:
		var c: Color = AXIS_COLORS[key]
		if drag_axis == key or (drag_axis == "" and hover_axis == key):
			c = c.lerp(Color.WHITE, 0.6)
		gizmo_mats[key].albedo_color = c
	_rebuild_outline(ga)


func _rebuild_outline(ga: AABB):
	var b = ga.grow(0.05)
	var x0 = b.position.x
	var y0 = b.position.y
	var z0 = b.position.z
	var x1 = b.end.x
	var y1 = b.end.y
	var z1 = b.end.z
	var pts = [
		Vector3(x0, y0, z0), Vector3(x1, y0, z0),
		Vector3(x1, y0, z0), Vector3(x1, y0, z1),
		Vector3(x1, y0, z1), Vector3(x0, y0, z1),
		Vector3(x0, y0, z1), Vector3(x0, y0, z0),
		Vector3(x0, y1, z0), Vector3(x1, y1, z0),
		Vector3(x1, y1, z0), Vector3(x1, y1, z1),
		Vector3(x1, y1, z1), Vector3(x0, y1, z1),
		Vector3(x0, y1, z1), Vector3(x0, y1, z0),
		Vector3(x0, y0, z0), Vector3(x0, y1, z0),
		Vector3(x1, y0, z0), Vector3(x1, y1, z0),
		Vector3(x1, y0, z1), Vector3(x1, y1, z1),
		Vector3(x0, y0, z1), Vector3(x0, y1, z1),
	]
	var im = ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES, outline_mat)
	for p in pts:
		im.surface_add_vertex(p)
	im.surface_end()
	box_outline.mesh = im
	box_outline.visible = true


func _dist_point_segment_2d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab = b - a
	var l2 = ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t = clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _axis_at(screen_pos: Vector2) -> String:
	if selected == null or not is_instance_valid(selected) or not gizmo.visible:
		return ""
	var origin = gizmo.global_position
	var length = gizmo.scale.x
	var best = ""
	var best_d = 16.0
	for key in ["x", "y", "z"]:
		var tip = origin + _axis_dir(key) * length
		if camera.is_position_behind(origin) or camera.is_position_behind(tip):
			continue
		var a = camera.unproject_position(origin)
		var b = camera.unproject_position(tip)
		var d = _dist_point_segment_2d(screen_pos, a, b)
		if d < best_d:
			best_d = d
			best = key
	return best


func _closest_t_on_axis(origin: Vector3, dir: Vector3, ray_o: Vector3, ray_d: Vector3) -> float:
	var w0 = origin - ray_o
	var dd = dir.dot(ray_d)
	var denom = 1.0 - dd * dd
	if absf(denom) < 0.0001:
		return 0.0
	return ((w0.dot(ray_d)) * dd - w0.dot(dir)) / denom


func _start_drag(axis: String, screen_pos: Vector2):
	drag_axis = axis
	drag_dir = _axis_dir(axis)
	drag_origin = sel_center
	drag_start = selected.global_position
	var ro = camera.project_ray_origin(screen_pos)
	var rd = camera.project_ray_normal(screen_pos)
	drag_t0 = _closest_t_on_axis(drag_origin, drag_dir, ro, rd)
	drag_valid = true


func _drag_to(screen_pos: Vector2):
	if not drag_valid or selected == null or not is_instance_valid(selected):
		return
	var ro = camera.project_ray_origin(screen_pos)
	var rd = camera.project_ray_normal(screen_pos)
	var t = _closest_t_on_axis(drag_origin, drag_dir, ro, rd)
	var delta = t - drag_t0
	selected.global_position = drag_start + drag_dir * delta
	dirty = true
	_refresh_selection_panel()


# ================================================================ Asset-Browser

func _scan_models(dir_path: String, out: Array):
	var d = DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var fn = d.get_next()
	while fn != "":
		if fn.begins_with("."):
			fn = d.get_next()
			continue
		var full = dir_path.path_join(fn)
		if d.current_is_dir():
			_scan_models(full, out)
		else:
			if fn.get_extension().to_lower() in MODEL_EXTS:
				out.append(full)
		fn = d.get_next()
	d.list_dir_end()


func _refresh_catalog():
	asset_entries.clear()
	var files: Array = []
	_scan_models(ASSET_ROOT, files)
	files.sort()
	var kit_set = {}
	for k in KIT_FILES:
		if ResourceLoader.exists(k):
			kit_set[k] = true
	for path in files:
		var rel = String(path).trim_prefix(ASSET_ROOT + "/")
		var dir = rel.get_base_dir()
		var base = rel.get_file().get_basename()
		var category = "assets" if dir == "." or dir == "" else dir
		if kit_set.has(path):
			var ps = load(path) as PackedScene
			if ps != null:
				var src = ps.instantiate()
				var added = false
				for c in src.get_children():
					if c is Node3D:
						var cname = String(c.name)
						var fname = KIT_ALIASES.get(cname, cname)
						if String(fname) == "":
							continue
						asset_entries.append({"kind": "child", "path": path, "child": cname, "name": fname, "category": "Requisiten", "base": base})
						added = true
				src.free()
				if added:
					continue
		asset_entries.append({"kind": "scene", "path": path, "name": base, "category": category, "base": base})
	asset_categories.clear()
	for e in asset_entries:
		if not asset_categories.has(e.category):
			asset_categories.append(e.category)
	asset_categories.sort()
	asset_cat.clear()
	asset_cat.add_item("Alle Kategorien")
	for c in asset_categories:
		asset_cat.add_item(c)
	asset_cat.select(0)
	_apply_asset_filter()


func _apply_asset_filter():
	if asset_list == null:
		return
	var q = asset_search.text.strip_edges().to_lower()
	var cat = ""
	if asset_cat.selected > 0 and asset_cat.selected - 1 < asset_categories.size():
		cat = asset_categories[asset_cat.selected - 1]
	asset_list.clear()
	asset_filtered.clear()
	for e in asset_entries:
		if cat != "" and e.category != cat:
			continue
		if q != "":
			var hay = (String(e.name) + " " + String(e.category) + " " + String(e.path) + " " + String(e.base)).to_lower()
			if not hay.contains(q):
				continue
		asset_filtered.append(e)
		var idx = asset_list.add_item("%s   ·   %s" % [e.name, e.category])
		asset_list.set_item_metadata(idx, e)
		asset_list.set_item_tooltip(idx, String(e.path) + ("  →  " + String(e.child) if e.kind == "child" else ""))
	asset_count.text = "%d von %d Assets" % [asset_filtered.size(), asset_entries.size()]


func _place_selected_asset():
	if world == null:
		return
	var sel = asset_list.get_selected_items()
	if sel.is_empty():
		top_status.text = "Bitte zuerst ein Asset in der Liste auswählen."
		return
	var e: Dictionary = asset_filtered[sel[0]]
	var scene_path = String(e.path)
	var child = String(e.child) if e.kind == "child" else ""
	var node = LevelEdits.make_asset(scene_path, child)
	if node == null:
		top_status.text = "Asset konnte nicht geladen werden: %s" % scene_path
		return
	node.set_meta("edit_added", {"scene": scene_path, "child": child})
	node.name = String(e.name)
	var deco = world.get_node_or_null("deco")
	if deco == null:
		node.free()
		return
	deco.add_child(node)
	var ro = camera.global_position
	var rd = -camera.global_basis.z
	var pick = _pick_unit(ro, rd, 80.0)
	var spot = ro + rd * 12.0
	if not pick.is_empty():
		spot = pick.pos
	node.global_position = spot
	_build_units()
	_select(node)
	dirty = true
	top_status.text = "%s gesetzt. Mit den Pfeilen verschieben, Größe rechts ändern." % e.name


# ================================================================ Speichern / Wechseln

func _save() -> bool:
	if world == null or area == "":
		return false
	var ok = LevelEdits.save_edits_from_world(area, world)
	if not ok:
		top_status.text = "Speichern fehlgeschlagen (siehe Ausgabe)."
		return false
	dirty = false
	var d = LevelEdits.load_edits(area)
	top_status.text = "Gespeichert: %d verschoben, %d gelöscht, %d neu." % [
		(d.get("moved", {}) as Dictionary).size(),
		(d.get("removed", []) as Array).size(),
		(d.get("added", []) as Array).size(),
	]
	return true


func _on_switch_pressed():
	if world == null:
		_show_menu()
		return
	if dirty:
		confirm_switch.popup_centered(Vector2i(460, 160))
		return
	_back_to_menu()


func _on_switch_confirmed():
	_save()
	_back_to_menu()


func _back_to_menu():
	_close_world()
	_show_menu()


func _on_game_pressed():
	if world != null and dirty:
		confirm_game.popup_centered(Vector2i(460, 160))
		return
	_return_to_game()


func _on_game_confirmed():
	if _save():
		_return_to_game()


func _return_to_game():
	_close_world()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main.tscn")


# ================================================================ Eingabe

func _unhandled_key_input(event: InputEvent):
	if not (event is InputEventKey):
		return
	var k: InputEventKey = event
	if k.pressed and not k.echo and k.ctrl_pressed and k.keycode == KEY_S:
		_save()
		get_viewport().set_input_as_handled()
		return
	var code: int = k.physical_keycode if k.physical_keycode != 0 else k.keycode
	if code in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E]:
		held_keys[code] = k.pressed
		return
	if k.keycode == KEY_SHIFT or k.physical_keycode == KEY_SHIFT:
		held_keys[KEY_SHIFT] = k.pressed


func _unhandled_input(event: InputEvent):
	if world == null or loading:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			cam_looking = mb.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if cam_looking else Input.MOUSE_MODE_VISIBLE
			if not cam_looking:
				hover_axis = _axis_at(get_viewport().get_mouse_position())
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cam_speed = clampf(cam_speed * 1.18, 1.0, 90.0)
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cam_speed = clampf(cam_speed / 1.18, 1.0, 90.0)
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if cam_looking:
				return
			get_viewport().gui_release_focus()
			var axis = _axis_at(mb.position)
			if axis != "" and selected != null:
				_start_drag(axis, mb.position)
				get_viewport().set_input_as_handled()
				return
			var ro = camera.project_ray_origin(mb.position)
			var rd = camera.project_ray_normal(mb.position)
			var pick = _pick_unit(ro, rd)
			if pick.is_empty():
				_clear_selection()
			else:
				_select(pick.node)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			if drag_axis != "":
				drag_axis = ""
				drag_valid = false
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if drag_axis != "":
			_drag_to(mm.position)
		elif cam_looking:
			cam_yaw -= mm.relative.x * 0.0025
			cam_pitch = clampf(cam_pitch - mm.relative.y * 0.0025, -1.45, 1.45)
			camera.rotation = Vector3(cam_pitch, cam_yaw, 0)
		else:
			hover_axis = _axis_at(mm.position)


func _process(delta: float):
	if world == null or loading:
		return
	var focus = get_viewport().gui_get_focus_owner()
	if focus is LineEdit:
		held_keys.clear()
	var dir = Vector3.ZERO
	var fwd = -camera.global_basis.z
	var right = camera.global_basis.x
	if held_keys.get(KEY_W, false):
		dir += fwd
	if held_keys.get(KEY_S, false):
		dir -= fwd
	if held_keys.get(KEY_D, false):
		dir += right
	if held_keys.get(KEY_A, false):
		dir -= right
	if held_keys.get(KEY_E, false):
		dir += Vector3.UP
	if held_keys.get(KEY_Q, false):
		dir -= Vector3.UP
	if dir.length_squared() > 0.0:
		var speed = cam_speed
		if held_keys.get(KEY_SHIFT, false):
			speed *= 3.0
		camera.global_position += dir.normalized() * speed * delta
	_update_gizmo()
