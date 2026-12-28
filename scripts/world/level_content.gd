class_name LevelContent
# Gemeinsame Daten für Spiel und Level-Editor: Dateien, Kataloge, Glutmal-Reihenfolge,
# importierte Assets.

const MAP_DIR = "res://maps"
const GAME_FILE = "res://maps/game.json"

const ITEM_KINDS = {
	"runes": "Runen", "glut": "Glutsteine", "knives": "Wurfmesser", "scherbe": "Flaschenscherbe",
	"tropfen": "Glutträne (Flaschenstärke)", "use": "Gegenstand", "weapon": "Waffe", "armor": "Rüstung",
	"shield": "Schild", "ring": "Talisman", "spell": "Zauber / Waffenkunst",
}

static var _game = null


static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_warning("Datei nicht lesbar: " + path)
	return {}


static func write_json(path: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("Kann %s nicht schreiben" % path)
		return false
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	return true


# Spielweite Daten: Glutmal-Reihenfolge und -Namen, importierte Materialien
static func game_data() -> Dictionary:
	if _game == null:
		_game = G.editor_test.game.duplicate(true) if G.editor_test.has("game") else read_json(GAME_FILE)
	return _game


static func save_game_data(d: Dictionary) -> bool:
	_game = d
	return write_json(GAME_FILE, d)


static func reload() -> void:
	_game = null


static func v3(a, fallback := Vector3.ZERO) -> Vector3:
	if a is Vector3:
		return a
	if a is Array and a.size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return fallback


static func arr(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]


# ---------------------------------------------------------------- Gegenstände

static func item_values(kind: String) -> Dictionary:
	var out := {}
	var table: Dictionary = {}
	match kind:
		"use": table = Items.DATA
		"weapon": table = G.WEAPONS
		"armor": table = G.ARMORS
		"shield": table = G.SHIELDS
		"ring": table = G.RINGS
		"spell": table = G.SPELLS
	for k in table:
		if k != "none":
			out[k] = String(table[k].name)
	return out


static func is_countable(kind: String) -> bool:
	return kind in ["runes", "glut", "knives"]


static func item_label(it: Dictionary) -> String:
	var kind := String(it.get("kind", "runes"))
	var value = it.get("value", 1)
	if is_countable(kind):
		return "%d %s" % [int(value), ITEM_KINDS[kind]]
	if kind in ["scherbe", "tropfen"]:
		return ITEM_KINDS[kind]
	return item_values(kind).get(str(value), str(value))


# Ortstext, der beim Betreten eingeblendet wird (im Editor änderbar)
static func area_name(a: String) -> String:
	var own := String(game_data().get("area_names", {}).get(a, ""))
	if own != "":
		return own
	var custom: Dictionary = game_data().get("areas", {}).get(a, {})
	return String(custom.get("name", Areas.NAMES.get(a, a)))


# ---------------------------------------------------------------- Glutmale

# Basisliste aus main.gd plus selbst gesetzte Glutmale, in der eingestellten Reihenfolge
static func bonfires(base: Dictionary) -> Dictionary:
	var all := base.duplicate(true)
	var d := DirAccess.open(MAP_DIR)
	if d:
		for f in d.get_files():
			if not f.ends_with("_edits.json"):
				continue
			var data := read_json(MAP_DIR.path_join(f))
			if G.editor_test.has("data") and f == "%s_edits.json" % G.editor_test.area:
				data = G.editor_test.data
			var area := String(data.get("area", ""))
			for e in data.get("entities", []):
				if e.get("type", "") == "bonfire":
					all[String(e.id)] = [area, String(e.get("props", {}).get("title", "Glutmal"))]
			for key in data.get("removed_entities", []):
				if String(key).begins_with("bonfire:"):
					all.erase(String(key).substr(8))
	var g := game_data()
	var names: Dictionary = g.get("bonfire_names", {})
	for id in names:
		if all.has(id):
			all[id][1] = String(names[id])
	var out := {}
	for id in g.get("bonfire_order", []):
		if all.has(id):
			out[id] = all[id]
	for id in all:
		if not out.has(id):
			out[id] = all[id]
	return out


# ---------------------------------------------------------------- Importierte Dateien

static func load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path)
	var f := FontFile.new()
	f.load_dynamic_font(path)
	return f


static func load_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null:
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# Szene aus glb/gltf/tscn; frisch kopierte Dateien ohne Godot-Import gehen auch
static func load_scene(path: String) -> Node:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is PackedScene:
			return res.instantiate()
		if res is Mesh:
			var mi := MeshInstance3D.new()
			mi.mesh = res
			return mi
		return null
	if not FileAccess.file_exists(path) or not path.get_extension().to_lower() in ["glb", "gltf"]:
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(path), state) != OK:
		return null
	return doc.generate_scene(state)
