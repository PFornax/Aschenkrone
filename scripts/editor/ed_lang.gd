extends RefCounted
# Sprache des Level-Editors. Die Quelltexte sind deutsch; für Englisch werden sie in
# assets/lang/editor_en.json nachgeschlagen, Spielnamen in den Übersetzungen des Spiels.

const FILE = "res://assets/lang/editor_en.json"
const PREFS = "user://editor_settings.json"

static var lang := "de"
static var table: Dictionary = {}
static var game: Dictionary = {}		# Übersetzung des Spiels (Namen, Texte)


static func set_lang(id: String) -> void:
	lang = id if id in ["de", "en"] else "de"
	if table.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary:
			table = d
		var g = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lang/en.json"))
		if g is Dictionary:
			game = g


static func t(s: String) -> String:
	if lang == "de" or s == "":
		return s
	if table.has(s):
		return String(table[s])
	if game.has(s):
		return String(game[s])
	# Listenzeilen wie "Gegner (4)" oder "Fläche · rock_dark (1)"
	var at := s.rfind(" (")
	if at > 0 and s.ends_with(")"):
		return t(s.substr(0, at)) + s.substr(at)
	at = s.find(" · ")
	if at > 0:
		return t(s.substr(0, at)) + " · " + t(s.substr(at + 3))
	return s


# Übersetzt alle Beschriftungen unter root, auch später erzeugte Fenster und Menüs
static func watch(root: Node) -> void:
	var tree := root.get_tree()
	var fn := func(n: Node):
		if lang != "de" and is_instance_valid(root) and (root == n or root.is_ancestor_of(n)):
			_later.call_deferred(n)
	tree.node_added.connect(fn)
	root.tree_exiting.connect(func(): tree.node_added.disconnect(fn))
	translate(root)


static func _later(n) -> void:
	if is_instance_valid(n):
		translate(n)


static func translate(n: Node) -> void:
	if n is Control:
		n.tooltip_text = t(n.tooltip_text)
	if n is Label:
		n.text = t(n.text)
	elif n is OptionButton:
		for i in n.item_count:
			n.set_item_text(i, t(n.get_item_text(i)))
	elif n is Button:
		n.text = t(n.text)
	elif n is LineEdit:
		n.placeholder_text = t(n.placeholder_text)
	elif n is TabBar:
		for i in n.tab_count:
			n.set_tab_title(i, t(n.get_tab_title(i)))
	elif n is PopupMenu:
		for i in n.item_count:
			# "Name    Kürzel" getrennt übersetzen
			var parts: PackedStringArray = n.get_item_text(i).split("    ")
			parts[0] = t(parts[0])
			n.set_item_text(i, "    ".join(parts))
	if n is Window:
		n.title = t(n.title)
	if n is AcceptDialog:
		n.ok_button_text = t(n.ok_button_text)
		n.dialog_text = t(n.dialog_text)
	if n is ConfirmationDialog:
		n.cancel_button_text = t(n.cancel_button_text)
	for c in n.get_children(true):
		translate(c)
