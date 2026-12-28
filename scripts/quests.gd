class_name Quests
# Questlines: Stufe 0 = unbekannt, 1.. = laufend, DONE = erfüllt, FAILED = gescheitert.

const DONE: = 100
const FAILED: = -1

const DATA: = {
	"stern": {"name": "Sterne im Dunkeln", "ending": "end_stern",
		"steps": {1: "Morwen will wissen, ob es im Dunkeln Sterne gibt. Such die Sternleserin Astrid auf dem Sonnensteig.",
			2: "Astrid braucht die Sternkarte. Bruder Anselm, der Pilger am Sonnensteig, trägt sie bei sich.",
			3: "Die Sternwächter Kaspar und Melchior halten die Kuppel besetzt. Erlöse sie, dann kann Astrid den Himmel lesen.",
			4: "Du hast das Sternenglas. Bring es zu Morwen an den Aschenhort."},
		"done": "Morwen weiß jetzt, wohin Liora gehen kann. Ein neues Ende steht dir offen.", "fail": "Ohne Astrid liest niemand mehr den Himmel."},
	"mond": {"name": "Das Pferd namens Mond", "ending": "end_mond",
		"steps": {1: "Hedda auf den Feldern verlor alles durch Corvin. Sein Lehrer Ren hat eine Schwester im Flüsterwald: Sayo.",
			2: "Sayo gibt Rens Schwertband erst her, wenn du ihren Bruder zur Ruhe gelegt hast.",
			3: "Tobias, der Gärtner der Königin im Mondscheingarten, hütet eine Blume für die Kinder.",
			4: "Du brauchst das Holzpferd Mond. Es liegt dort, wo der Scheiterhaufen erlischt.",
			5: "Kehr mit Pferd, Band und Blume zu Hedda zurück."},
		"done": "Hedda hat dem Jungen verziehen, der ihr Dorf verbrannte. Ein neues Ende steht dir offen.", "fail": "Die Menschen, die von Corvin erzählen konnten, sind fort."},
	"glocke": {"name": "Die stumme Glocke", "ending": "",
		"steps": {1: "Die Bäckerswitwe Agathe wartet auf ihren Mann Veit. Der Totengräber Konrad weiß vielleicht mehr.",
			2: "Konrad traut sich nicht an das Grab, solange der Henker der Vorstadt dort umgeht.",
			3: "Du hast Veits Ehering. Sag Agathe, was du weißt.",
			4: "Geh zum alten Lenz am Aschenhort. Er war einst Vharoks Läutgehilfe.",
			5: "Bring den Klöppel zu Mira. Sie will einmal für ihren Bruder läuten."},
		"done": "Am Aschenhort hat eine kleine Glocke geschlagen. Zum ersten Mal seit hundert Jahren heißt das: Komm heim.", "fail": "Die Glocke wird stumm bleiben."},
	"schwur": {"name": "Der Schwur nach der Wache", "ending": "",
		"steps": {1: "Gawen will Isoldes Ring. Tobias im Mondscheingarten hat ihn aus dem Schnee gehoben.",
			2: "Du hast den Ring. Der alte Hauptmann Ruprecht in der Sturmfeste war Gawens Waffenbruder.",
			3: "Ruprecht hat dir geantwortet. Bring Gawen den Ring – oder Ruprecht den Verrat."},
		"done": "Der Schwur ist zu Ende gebracht.", "fail": "Ein Schwur, den niemand mehr halten kann."},
	"atem": {"name": "Die Atemzählerin", "ending": "",
		"steps": {1: "Lene, Seraphines Schülerin, hat die Zählschnur ihrer Meisterin. Sie wagt nicht, weiterzuzählen. Frag Elsbeth.",
			2: "Elsbeth hat ein Lied für Lene. Bring es in die Gruft."},
		"done": "Lene zählt nicht mehr. Sie singt.", "fail": "Niemand zählt mehr, und niemand singt."},
	"jagd": {"name": "Der weiße Hirsch", "ending": "",
		"steps": {1: "Falk, der Jäger im Flüsterwald, will den verdorbenen Hirsch tot sehen.",
			2: "Der Hirsch liegt still. Sag es Falk."},
		"done": "Der Wald atmet ein wenig leichter.", "fail": "Falk jagt nicht mehr."},
}

const MINIBOSSES: = ["henker", "knochenritter", "hirsch", "aschekoloss", "frostwaechter"]
const USURP_KILLS: = 3

static func stage(q: String) -> int:
	return int(G.S.get("quests", {}).get(q, 0))

static func running(q: String) -> bool:
	var s = stage(q)
	return s > 0 and s < DONE

static func set_stage(q: String, s: int):
	if not G.S.has("quests"):
		G.S.quests = {}
	var old = stage(q)
	if old == s or old == DONE:
		return
	G.S.quests[q] = s
	var hud = G.main.hud if G.main else null
	if hud == null:
		return
	if s == DONE:
		hud.banner("QUEST ERFÜLLT", DATA[q].name, 3.5, Color(1.0, 0.82, 0.35))
		A.play("bell-1", -6)
	elif s == FAILED:
		hud.notify(G.t("Quest gescheitert: ") + G.t(DATA[q].name))
	elif old == 0:
		hud.notify(G.t("Neue Quest: ") + G.t(DATA[q].name))
		A.play("confirmation_001", -6)
	else:
		hud.notify(G.t("Quest aktualisiert: ") + G.t(DATA[q].name))

# Weiter, aber nie zurück.
static func advance(q: String, s: int):
	var c = stage(q)
	if c >= 0 and c < s:
		set_stage(q, s)

static func npc_dead(id: String) -> bool:
	return G.flag("npcdead_" + id)

static func kills() -> int:
	return int(G.S.get("flags", {}).get("npc_kills", 0))

# Folgen eines Todes: Quests können scheitern, zu viele Morde führen zum Tyrannen.
static func on_npc_death(id: String):
	G.set_flag("npcdead_" + id)
	G.S.flags["npc_kills"] = kills() + 1
	if kills() >= USURP_KILLS:
		G.set_flag("end_usurp")
	var needs = {"stern": ["morwen", "astrid"], "mond": ["hedda", "sayo"], "glocke": ["agathe", "lenz", "mira"], "schwur": ["gawen"], "atem": ["lene", "hueterin"], "jagd": ["falk"]}
	for q in needs:
		if id in needs[q] and stage(q) != DONE:
			set_stage(q, FAILED)

# Bringt Stufen mit der Welt in Einklang (Boss- und Minibosssiege, alte Spielstände).
static func sync():
	if G.S.is_empty():
		return
	if G.flag("boss_prinz") and not G.flag("got_holzpferd"):
		G.set_flag("got_holzpferd")
		G.set_flag("horse")
		Items.add("holzpferd")
	if stage("glocke") == 2 and G.flag("mini_henker") and G.flag("konrad_grab"):
		Items.add("veit_ring")
		set_stage("glocke", 3)
		if G.main and G.main.hud:
			G.main.hud.notify("Im Grab unter dem Henker: Veits Ehering.")
	if stage("jagd") == 1 and G.flag("mini_hirsch"):
		set_stage("jagd", 2)
	if stage("mond") == 4 and Items.count("holzpferd") > 0:
		set_stage("mond", 5)

static func log_entries() -> Array:
	var out = []
	for q in DATA:
		var s = stage(q)
		if s == 0:
			continue
		var d = DATA[q]
		var text: String = d.done if s == DONE else (d.fail if s == FAILED else d.steps.get(s, ""))
		out.append({"id": q, "name": d.name, "stage": s, "text": text})
	out.sort_custom( func(a, b): return _rank(a.stage) < _rank(b.stage))
	return out

static func _rank(s: int) -> int:
	return 2 if s == FAILED else (1 if s == DONE else 0)
