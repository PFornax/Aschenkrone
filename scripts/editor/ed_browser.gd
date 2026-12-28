extends PanelContainer
const Lang = preload("res://scripts/editor/ed_lang.gd")
# Content-Browser unten im Editor: Assets und Materialien mit Vorschau.
# Ein Asset lässt sich in die 3D-Ansicht ziehen, ein Material auf ein Objekt.

const F = preload("res://scripts/editor/ed_fields.gd")
const T = preload("res://scripts/editor/ed_theme.gd")
const LevelEdits = preload("res://scripts/world/level_edits.gd")

var ed
var tabs: TabBar
var search: LineEdit
var category: OptionButton
var list: ItemList
var info: Label
var new_button: Button
var edit_button: Button
var shown: Array = []		# Assets (Dictionary) oder Material-Kennungen (String)
var cat_value := ""


func setup(editor) -> void:
	ed = editor
	custom_minimum_size.y = 180
	var v := VBoxContainer.new()
	add_child(v)
	var bar := HBoxContainer.new()
	v.add_child(bar)
	tabs = TabBar.new()
	tabs.add_tab("Assets")
	tabs.add_tab("Materialien")
	tabs.focus_mode = Control.FOCUS_NONE
	tabs.tab_changed.connect(func(_i): refresh())
	bar.add_child(tabs)
	search = LineEdit.new()
	search.placeholder_text = Lang.t("Suchen …")
	search.clear_button_enabled = true
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_changed.connect(func(_t): fill())
	bar.add_child(search)
	category = OptionButton.new()
	category.focus_mode = Control.FOCUS_NONE
	category.custom_minimum_size.x = 190
	category.item_selected.connect(func(i):
		cat_value = String(category.get_item_metadata(i))
		fill())
	bar.add_child(category)
	new_button = F.button("Neues Material", func(): ed.dialogs.material_editor(""))
	bar.add_child(new_button)
	edit_button = F.button("Bearbeiten", _edit_selected, "Ausgewähltes Material bearbeiten")
	bar.add_child(edit_button)
	bar.add_child(F.button("Importieren …", func():
		if tabs.current_tab == 0:
			ed.dialogs.import_asset()
		else:
			ed.dialogs.import_material()))
	bar.add_child(F.button("✕", func(): ed.show_browser(false), "Schließen"))
	list = ItemList.new()
	list.icon_mode = ItemList.ICON_MODE_TOP
	list.fixed_icon_size = Vector2i(80, 80)
	list.fixed_column_width = 98
	list.max_columns = 0
	list.same_column_width = true
	list.max_text_lines = 2
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.item_activated.connect(_activate)
	list.item_selected.connect(_show_info)
	list.set_drag_forwarding(_drag, func(_p, _d): return false, func(_p, _d): pass)
	v.add_child(list)
	info = F.label("", true)
	info.clip_text = true
	v.add_child(info)


func refresh() -> void:
	if ed.dialogs.assets.is_empty():
		ed.dialogs.refresh_assets()
	var mats := tabs.current_tab == 1
	new_button.visible = mats
	edit_button.visible = mats
	category.visible = not mats
	category.clear()
	category.add_item("Alle Kategorien")
	category.set_item_metadata(0, "")
	var cats: Array = []
	for a in ed.dialogs.assets:
		if not cats.has(a.category):
			cats.append(a.category)
	cats.sort()
	for c in cats:
		category.add_item(c)
		category.set_item_metadata(category.item_count - 1, c)
		if c == cat_value:
			category.select(category.item_count - 1)
	info.text = Lang.t("Ein Material auf ein Objekt in der Ansicht ziehen. Doppelklick bearbeitet es.") if mats else Lang.t("Ein Asset in die Ansicht ziehen. Doppelklick setzt es in die Bildschirmmitte.")
	fill()


func fill() -> void:
	list.clear()
	shown.clear()
	var q := search.text.strip_edges().to_lower()
	if tabs.current_tab == 1:
		for id in MatLib.ids():
			var name := String(id).trim_prefix("custom:")
			if q != "" and not name.to_lower().contains(q):
				continue
			var i := list.add_item(name)
			list.set_item_tooltip(i, id)
			shown.append(id)
			_thumb(i, id, func(done): ed.dialogs.thumb_for_material(id, done))
		return
	for a in ed.dialogs.assets:
		if cat_value != "" and a.category != cat_value:
			continue
		if q != "" and not (String(a.name) + " " + String(a.key)).to_lower().contains(q):
			continue
		var i := list.add_item(a.name)
		list.set_item_tooltip(i, a.key)
		shown.append(a)
		if i < 300:
			_thumb(i, a, func(done): ed.dialogs.thumb_for_asset(a, done))


func _thumb(i: int, what, request: Callable) -> void:
	request.call(func(tex):
		if i < list.item_count and i < shown.size() and typeof(shown[i]) == typeof(what) and shown[i] == what:
			list.set_item_icon(i, tex))


func _drag(at: Vector2):
	var i := list.get_item_at_position(at, true)
	if i < 0:
		return null
	var icon := TextureRect.new()
	icon.texture = list.get_item_icon(i)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(72, 72)
	list.set_drag_preview(icon)
	return {"mat": shown[i]} if tabs.current_tab == 1 else {"asset": shown[i]}


func _show_info(i: int) -> void:
	info.text = list.get_item_tooltip(i)


func _activate(i: int) -> void:
	if tabs.current_tab == 1:
		ed.dialogs.material_editor(shown[i])
	else:
		ed.add_entry({"asset": shown[i], "name": shown[i].name})


func _edit_selected() -> void:
	var sel := list.get_selected_items()
	if not sel.is_empty():
		ed.dialogs.material_editor(shown[sel[0]])
