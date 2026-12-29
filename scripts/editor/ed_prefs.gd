extends RefCounted
# Einstellungen und Tastenkürzel des Level-Editors (user://editor_settings.json).

const PATH = "user://editor_settings.json"

const DEFAULTS = {
	"ui_scale": 0.0, "fullscreen": false, "language": "de", "fly_speed": 12.0, "look_sens": 1.0, "invert_y": false, "fov": 65.0, "far": 1800.0,
	"grid": true, "grid_step": 1.0, "snap": false, "snap_move": 0.5, "snap_rot": 15.0, "snap_scale": 0.1,
	"autosave_min": 0.0, "hitboxes": false, "labels": true, "triggers": true, "view_mode": 4,
	"confirm_delete": false, "show_outliner": true, "show_inspector": true, "local_axes": false, "keys": {},
}

# [Aktion, Name, Standardkürzel]. "Ctrl" ist auf dem Mac die Befehlstaste.
const ACTIONS = [
	["save", "Speichern", "Ctrl+S"], ["undo", "Rückgängig", "Ctrl+Z"], ["redo", "Wiederholen", "Ctrl+Shift+Z"],
	["add", "Hinzufügen-Menü", "Shift+A"], ["move", "Verschieben", "G"], ["rotate", "Drehen", "R"], ["scale", "Skalieren", "S"],
	["duplicate", "Duplizieren", "Shift+D"], ["copy", "Kopieren", "Ctrl+C"], ["paste", "Einfügen", "Ctrl+V"],
	["delete", "Löschen", "X"], ["select_all", "Alles auswählen", "A"], ["select_none", "Auswahl aufheben", "Alt+A"],
	["group", "Gruppieren", "Ctrl+G"], ["ungroup", "Gruppe lösen", "Ctrl+Shift+G"],
	["hide", "Verstecken", "H"], ["unhide", "Alles zeigen", "Alt+H"], ["focus", "Auswahl fokussieren", "F"],
	["drop", "Auf den Boden setzen", "End"], ["edit_hitbox", "Hitbox bearbeiten", "Shift+H"],
	["face_mode", "Flächenauswahl", "Tab"], ["extrude", "Extrudieren", "E"],
	["view_wire", "Ansicht: Drahtgitter", "1"], ["view_solid", "Ansicht: Schattiert", "2"],
	["view_material", "Ansicht: Material", "3"], ["view_game", "Ansicht: wie im Spiel", "4"],
	["toggle_grid", "Raster an/aus", "Shift+G"], ["toggle_snap", "Einrasten an/aus", "Shift+Tab"],
	["toggle_hitboxes", "Hitboxen an/aus", "B"], ["toggle_labels", "Namen an/aus", "N"],
	["toggle_local", "Achsen lokal/global", "L"], ["view_top", "Blick von oben", "7"], ["view_front", "Blick von vorne", "8"],
	["view_side", "Blick von der Seite", "9"], ["assets", "Asset-Browser", "Ctrl+Space"], ["import", "Asset importieren", "Ctrl+I"],
	["test", "Hier testen", "F5"], ["fullscreen", "Vollbild an/aus", "F11"], ["help", "Hilfe", "F1"],
]

var values: Dictionary = DEFAULTS.duplicate(true)


func load_file() -> void:
	values = DEFAULTS.duplicate(true)
	if not FileAccess.file_exists(PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if d is Dictionary:
		for k in d:
			values[k] = d[k]


func save_file() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(values, "  "))


func v(k: String):
	return values.get(k, DEFAULTS.get(k))


func put(k: String, value) -> void:
	values[k] = value
	save_file()


func combo_of(action: String) -> String:
	var own: Dictionary = values.get("keys", {})
	if own.has(action):
		return String(own[action])
	for a in ACTIONS:
		if a[0] == action:
			return a[2]
	return ""


static func event_combo(e: InputEventKey) -> String:
	var s := ""
	if e.ctrl_pressed or e.meta_pressed:
		s += "Ctrl+"
	if e.shift_pressed:
		s += "Shift+"
	if e.alt_pressed:
		s += "Alt+"
	var code := e.keycode
	if code >= KEY_KP_0 and code <= KEY_KP_9:
		code = KEY_0 + (code - KEY_KP_0)
	return s + OS.get_keycode_string(code)


func action_of(e: InputEventKey) -> String:
	var c := event_combo(e)
	for a in ACTIONS:
		if combo_of(a[0]) == c:
			return a[0]
	if c == "Ctrl+Y":
		return "redo"
	if c == "Delete" or c == "Backspace":
		return "delete"
	return ""
