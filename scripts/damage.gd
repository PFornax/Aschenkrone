class_name Dmg
# Schadensarten. Ein Angriff trägt sie in seinem Wörterbuch:
#   dt  = körperliche Art (schnitt, stich, wucht)
#   el  = Element (feuer, frost, blitz, seele), elp = Anteil des Elements (0..1)
# Ziele nennen in "res" Faktoren je Art: 1.4 = Schwäche, 0.6 = Resistenz.

const TYPES: = {
	"schnitt": {"name": "Schnitt", "col": Color(0.85, 0.87, 0.92)},
	"stich": {"name": "Stich", "col": Color(0.78, 0.85, 0.7)},
	"wucht": {"name": "Wucht", "col": Color(0.85, 0.72, 0.5)},
	"feuer": {"name": "Feuer", "col": Color(1.0, 0.5, 0.15)},
	"frost": {"name": "Frost", "col": Color(0.55, 0.85, 1.0)},
	"blitz": {"name": "Blitz", "col": Color(1.0, 0.92, 0.4)},
	"seele": {"name": "Seele", "col": Color(0.75, 0.6, 1.0)},
}
const ELEMENTS: = ["feuer", "frost", "blitz", "seele"]
# Bodenschläge und Zeichen (strike.gd) gehören fest zu einer Art
const STRIKES: = {"lightning": "blitz", "bell": "wucht", "ice": "frost", "fire": "feuer", "meteor": "feuer", "hands": "seele", "mist": "seele", "slash": "schnitt", "star": "seele", "sun": "feuer", "crystal": "frost"}

# Was Gegner und Bosse gut oder schlecht vertragen
const RES: = {
	"hollow": {"feuer": 1.25, "stich": 0.9},
	"dog": {"schnitt": 1.2, "feuer": 1.25},
	"archer": {"schnitt": 1.15},
	"spear": {"schnitt": 0.75, "stich": 0.85, "wucht": 1.3, "blitz": 1.25},
	"assassin": {"schnitt": 1.1, "blitz": 1.2, "seele": 0.85},
	"cultist": {"feuer": 0.4, "frost": 1.35, "stich": 1.15},
	"knight": {"schnitt": 0.7, "stich": 0.85, "wucht": 1.3, "blitz": 1.35},
	"gargoyle": {"schnitt": 0.6, "stich": 0.6, "wucht": 1.5, "feuer": 0.6, "blitz": 0.8},
	"ghoul": {"feuer": 1.45, "frost": 0.8, "schnitt": 1.15},
	"penitent": {"feuer": 1.2, "stich": 1.2, "wucht": 0.85},
	"wraith": {"schnitt": 0.55, "stich": 0.55, "wucht": 0.55, "seele": 1.6, "blitz": 1.25, "frost": 0.6},
	"priest": {"seele": 0.5, "schnitt": 1.2, "feuer": 1.2},
	"brute": {"wucht": 0.75, "stich": 1.3, "feuer": 1.2},
	"burned": {"feuer": 0.15, "frost": 1.7},
	"reaper": {"seele": 0.6, "wucht": 1.35, "stich": 0.75, "blitz": 1.2},
	"firedog": {"feuer": 0.15, "frost": 1.7, "schnitt": 1.1},
	"moosling": {"feuer": 1.6, "schnitt": 1.2, "wucht": 0.85},
	"aschling": {"feuer": 0.6, "frost": 1.3},
	"jaeger": {"schnitt": 1.15, "seele": 1.15},
	"moench": {"seele": 0.7, "wucht": 0.85, "frost": 1.25},
	"henker": {"wucht": 0.75, "stich": 1.3, "feuer": 1.2},
	"knochenritter": {"schnitt": 0.7, "stich": 0.6, "wucht": 1.45, "seele": 0.8},
	"hirsch": {"feuer": 1.4, "schnitt": 1.1, "seele": 0.7},
	"aschekoloss": {"feuer": 0.1, "frost": 1.45, "wucht": 0.8},
	"frostwaechter": {"frost": 0.1, "feuer": 1.45, "wucht": 1.15},
	"sturmling": {"blitz": 0.1, "wucht": 1.2, "seele": 1.3},
	"wolkenritter": {"blitz": 0.3, "schnitt": 0.75, "wucht": 1.25, "seele": 1.2}, 
	# Bosse: kleinere Ausschläge, damit kein Kampf an der Waffe scheitert
	"wendel": {"wucht": 1.15, "schnitt": 0.9},
	"glocke": {"wucht": 0.8, "blitz": 1.2, "stich": 1.1, "feuer": 0.85},
	"mutter": {"feuer": 1.2, "seele": 0.6, "wucht": 1.15},
	"frost": {"frost": 0.2, "feuer": 1.25, "wucht": 1.1},
	"klinge": {"stich": 1.1, "wucht": 0.9, "feuer": 1.15, "blitz": 0.7},
	"prinz": {"feuer": 0.2, "frost": 1.25, "stich": 1.1},
	"zwillinge": {"seele": 0.7, "wucht": 1.1, "blitz": 1.15},
	"koenig": {"feuer": 0.35, "blitz": 0.75, "frost": 1.2, "seele": 1.15},
	"geist": {"blitz": 0.1, "seele": 1.25, "wucht": 1.15, "schnitt": 0.9},
}

# Womit Gegner zuschlagen. Element mischt sich zu einem Teil in ihre Hiebe.
const DEALS: = {
	"cultist": ["wucht", "feuer", 0.6], "firedog": ["schnitt", "feuer", 0.5], "burned": ["wucht", "feuer", 1.0],
	"wraith": ["stich", "seele", 0.6], "priest": ["wucht", "seele", 0.4], "reaper": ["schnitt", "seele", 0.35],
	"gargoyle": ["wucht", "feuer", 0.0], "brute": ["wucht", "", 0.0], "henker": ["schnitt", "", 0.0], "spear": ["stich", "", 0.0],
	"archer": ["stich", "", 0.0], "jaeger": ["stich", "", 0.0], "moench": ["wucht", "", 0.0], "aschekoloss": ["wucht", "feuer", 0.5],
	"frostwaechter": ["schnitt", "frost", 0.5], "sturmling": ["schnitt", "blitz", 0.7], "wolkenritter": ["stich", "blitz", 0.5], 
	"glocke": ["wucht", "", 0.0], "mutter": ["wucht", "seele", 0.5], "frost": ["schnitt", "frost", 0.5], "klinge": ["schnitt", "", 0.0],
	"prinz": ["schnitt", "feuer", 0.45], "zwillinge": ["wucht", "seele", 0.35], "koenig": ["stich", "feuer", 0.4], "geist": ["schnitt", "blitz", 0.6],
}

static func name_of(t: String) -> String:
	return TYPES[t].name if TYPES.has(t) else ""

static func color_of(t: String) -> Color:
	return TYPES[t].col if TYPES.has(t) else Color.WHITE

# Kurzform fuer Menues: "Schnitt + 40 % Feuer"
static func label(w: Dictionary) -> String:
	var s: = G.t(name_of(w.get("dt", "schnitt")))
	if w.get("el", "") != "" and w.get("elp", 0.0) > 0.0:
		s += " + %d %% %s" % [int(round(w.elp * 100.0)), G.t(name_of(w.el))]
	return s

# Faktor eines Angriffs gegen eine Tabelle von Resistenzen
static func factor(info: Dictionary, res: Dictionary) -> float:
	var p: float = info.get("elp", 0.0) if info.get("el", "") != "" else 0.0
	return res.get(info.get("dt", "schnitt"), 1.0) * (1.0 - p) + res.get(info.get("el", ""), 1.0) * p

# Vervollstaendigt einen Gegnerangriff um dessen Schadensart
static func of_enemy(info: Dictionary, type: String) -> Dictionary:
	if info.has("el") or not DEALS.has(type):
		return info
	var v = DEALS[type]
	var o: = info.duplicate()
	o["dt"] = info.get("dt", v[0])
	o["el"] = v[1]
	o["elp"] = v[2]
	return o
