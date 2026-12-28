class_name Items
# Benutzbare Gegenstände und Schlüsselgegenstände.

const DATA: = {
	"heilkraut": {"name": "Heilkraut", "kind": "use", "col": Color(0.4, 0.8, 0.35), "icon": "leaf", "desc": "Heilt über 6 Sekunden 30 % deines Lebens."},
	"bitterwurz": {"name": "Bitterwurzel", "kind": "use", "col": Color(0.75, 0.6, 0.3), "icon": "root", "desc": "45 Sekunden lang erholt sich Ausdauer deutlich schneller."},
	"blutharz": {"name": "Blutharz", "kind": "use", "col": Color(0.85, 0.2, 0.15), "icon": "drop", "desc": "30 Sekunden lang 20 % mehr Angriffskraft."},
	"eisensalbe": {"name": "Eisensalbe", "kind": "use", "col": Color(0.65, 0.7, 0.8), "icon": "jar", "desc": "30 Sekunden lang deutlich mehr Schutz."},
	"mondtau": {"name": "Mondtau", "kind": "use", "col": Color(0.45, 0.6, 1.0), "icon": "drop", "desc": "Stellt die Hälfte deines Manas wieder her."},
	"brandkrug": {"name": "Brandkrug", "kind": "use", "col": Color(1.0, 0.5, 0.1), "icon": "jar", "throw": true, "desc": "Wurfgeschoss. Zerplatzt in Flammen."},
	"frostflakon": {"name": "Frostflakon", "kind": "use", "col": Color(0.55, 0.85, 1.0), "icon": "jar", "throw": true, "desc": "Wurfgeschoss. Erschüttert die Haltung stark."},
	"aschebeutel": {"name": "Aschebeutel", "kind": "use", "col": Color(0.55, 0.52, 0.5), "icon": "bag", "desc": "Staub in die Augen: Nahe Gegner verlieren dich. Nicht gegen Bosse."},
	"heimstein": {"name": "Heimkehrglut", "kind": "use", "col": Color(1.0, 0.75, 0.35), "icon": "stone", "desc": "Trägt dich zum letzten Glutmal zurück. Deine Runen bleiben dir."},

	"holzpferd": {"name": "Holzpferd Mond", "kind": "key", "col": Color(0.7, 0.55, 0.35), "icon": "horse", "desc": "„Lieber Corvin, das Pferd ist für dich. Papa hat keine Zeit, aber Mond hat immer Zeit.“"},
	"veit_ring": {"name": "Veits Ehering", "kind": "key", "col": Color(0.9, 0.75, 0.4), "icon": "ring", "desc": "Innen eingeritzt: „Komm heim, bevor das Brot kalt wird.“"},
	"gloeckchen": {"name": "Klöppel der kleinen Glocke", "kind": "key", "col": Color(0.8, 0.65, 0.3), "icon": "bell", "desc": "Lenz hat ihn sechzig Jahre in seinem Ärmel versteckt."},
	"zaehlschnur": {"name": "Seraphines Zählschnur", "kind": "key", "col": Color(0.6, 0.85, 0.65), "icon": "cord", "desc": "Tausende Knoten. Der letzte ist noch nicht festgezogen."},
	"wiegenlied": {"name": "Lioras Wiegenlied", "kind": "key", "col": Color(1.0, 0.9, 0.7), "icon": "scroll", "desc": "Elsbeths Lied, auf ein Stück Leinen geschrieben."},
	"sternkarte": {"name": "Sternkarte", "kind": "key", "col": Color(0.5, 0.65, 1.0), "icon": "scroll", "desc": "Der Himmel, wie er vor hundert Jahren war."},
	"sternglas": {"name": "Sternenglas", "kind": "key", "col": Color(0.8, 0.9, 1.0), "icon": "star", "desc": "Ein geschliffener Kristall. Darin ist es Nacht."},
	"rensband": {"name": "Rens Schwertband", "kind": "key", "col": Color(0.75, 0.2, 0.2), "icon": "cord", "desc": "Ein Lehrer gibt so etwas seinem besten Schüler. Er hat es nie getan."},
	"nachtblume": {"name": "Selenes Nachtblume", "kind": "key", "col": Color(0.7, 0.55, 1.0), "icon": "leaf", "desc": "Sie blüht nur im Dunkeln. Sie ist noch geschlossen."},
	"isoldering": {"name": "Isoldes Ring", "kind": "key", "col": Color(0.75, 0.85, 1.0), "icon": "ring", "desc": "I. und G. Nach der Wache."},
	"siegel": {"name": "Königssiegel", "kind": "key", "col": Color(0.95, 0.7, 0.25), "icon": "stone", "desc": "Wer es trägt, dem gehorchen die letzten Treuen."},
}

const USE_ORDER: = ["heilkraut", "bitterwurz", "blutharz", "eisensalbe", "mondtau", "brandkrug", "frostflakon", "aschebeutel", "heimstein"]

static func count(id: String) -> int:
	return int(G.S.get("items", {}).get(id, 0))

static func add(id: String, n: = 1):
	if not DATA.has(id):
		push_warning(G.t("Unbekannter Gegenstand: ") + id)
		return
	if not G.S.has("items"):
		G.S.items = {}
	G.S.items[id] = count(id) + n
	if G.S.items[id] <= 0:
		G.S.items.erase(id)
	if DATA[id].kind == "use" and n > 0 and G.S.get("item_sel", "") == "":
		G.S.item_sel = id

static func take(id: String, n: = 1) -> bool:
	if count(id) < n:
		return false
	add(id, - n)
	if count(id) == 0 and G.S.get("item_sel", "") == id:
		G.S.item_sel = ""
		cycle()
	return true

static func usable() -> Array:
	return USE_ORDER.filter( func(i): return count(i) > 0)

static func cycle():
	var l = usable()
	if l.is_empty():
		G.S.item_sel = ""
		return
	var i = l.find(G.S.get("item_sel", ""))
	G.S.item_sel = l[(i + 1) % l.size()]
