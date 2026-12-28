extends Node


signal stats_changed
signal message(text)

const SAVE_PATH: = "user://aschenkrone_save.json"
const CFG_PATH: = "user://aschenkrone_cfg.json"

var S: = {}
var main = null
var cfg: = {"sens": 1.0, "music": 0.7, "sfx": 0.85, "quality": 2, "invert_y": false, "cam_turn": true, "fullscreen": true, "dev": false, "god": false, "res": "native", "brightness": 1.0, "dev_show": false, "preset": "hoch", "lang": "de"}
var autotest: = false
# Zeitweilige Stärkungen durch Gegenstände (Sekunden).
var buffs: = {"atk": 0.0, "def": 0.0, "stam": 0.0, "heal": 0.0}


const CLASSES: = {
	"ritter": {"name": "Ritter", "desc": "Ausgewogen. Langschwert, Drachenschild und Kettenrüstung. Mittlere Rolle.", 
		"level": 9, "stats": {"vig": 14, "mind": 9, "end": 12, "str": 13, "dex": 12, "int": 7}, 
		"weapon": "longsword", "shield": "kite", "armor": "ritter", "spell": "klingensturm", "flask_hp": 4, "runes": 0}, 
	"dieb": {"name": "Assassine", "desc": "Leicht und schnell. Säbel und Buckler mit weitem Parierfenster. Schnellste Ausweichrolle.", 
		"level": 8, "stats": {"vig": 11, "mind": 11, "end": 13, "str": 9, "dex": 16, "int": 9}, 
		"weapon": "sabre", "shield": "buckler", "armor": "leder", "spell": "schattenschritt", "flask_hp": 4, "runes": 0}, 
	"koloss": {"name": "Koloss", "desc": "Schwer gepanzert. Großschwert, viel Leben und Standfestigkeit, träge Rolle.", 
		"level": 10, "stats": {"vig": 17, "mind": 8, "end": 15, "str": 18, "dex": 8, "int": 7}, 
		"weapon": "greatsword", "shield": "tower", "armor": "koloss", "spell": "erdstoss", "flask_hp": 4, "runes": 0}, 
	"hexer": {"name": "Aschenhexer", "desc": "Zerbrechlich, aber mit starken Feuerzaubern und viel Mana. Leichte Robe.", 
		"level": 7, "stats": {"vig": 10, "mind": 17, "end": 10, "str": 8, "dex": 11, "int": 17}, 
		"weapon": "staff", "shield": "buckler", "armor": "robe", "spell": "feuerball", "flask_hp": 3, "runes": 0}, 
}

const STAT_NAMES: = {"vig": "Vitalität", "mind": "Geist", "end": "Ausdauer", "str": "Stärke", "dex": "Geschick", "int": "Weisheit"}
const STAT_DESC: = {"vig": "Erhöht Lebenspunkte.", "mind": "Erhöht Mana.", "end": "Erhöht Ausdauer und Traglast.", 
	"str": "Stärkt wuchtige Waffen.", "dex": "Stärkt flinke Waffen.", "int": "Stärkt Zauber und Waffenkünste."}



const WEAPONS: = {
	"longsword": {"name": "Langschwert", "mesh": "w_longsword", "dmg": 62, "weight": 6.0, "spd": 1.0, "reach": 2.3, "poise": 22, "str": 0.9, "dex": 0.9, "moves": "sword", "dt": "schnitt", "desc": "Verlässliche Klinge der Ritterschaft."}, 
	"sabre": {"name": "Dämmersäbel", "mesh": "w_sabre", "dmg": 52, "weight": 3.5, "spd": 1.22, "reach": 2.1, "poise": 15, "str": 0.4, "dex": 1.5, "moves": "sword", "crit": 1.15, "dt": "schnitt", "desc": "Schnelle, gekrümmte Klinge. Starke Gegenstöße."}, 
	"greatsword": {"name": "Großschwert", "mesh": "w_greatsword", "dmg": 110, "weight": 16.0, "spd": 0.76, "reach": 3.0, "poise": 48, "str": 1.6, "dex": 0.3, "moves": "great", "dt": "schnitt", "desc": "Gewaltige Klinge. Bricht Haltungen."}, 
	"staff": {"name": "Glutklinge", "mesh": "w_staff", "dmg": 44, "weight": 4.0, "spd": 1.0, "reach": 2.4, "poise": 14, "str": 0.4, "dex": 0.7, "int": 1.0, "moves": "sword", "dt": "schnitt", "el": "feuer", "elp": 0.5, "desc": "Zauberstab mit Klauenspitze. Verstärkt Zauber."}, 
	"claymore": {"name": "Zweihänder Gawens", "mesh": "w_claymore", "dmg": 88, "weight": 10.0, "spd": 0.88, "reach": 2.7, "poise": 34, "str": 1.2, "dex": 0.9, "moves": "great", "price": 5200, "dt": "schnitt", "desc": "Sir Gawens Ersatzklinge."}, 
	"rapier": {"name": "Mondrapier", "mesh": "w_rapier", "dmg": 56, "weight": 3.0, "spd": 1.32, "reach": 2.5, "poise": 12, "str": 0.2, "dex": 1.7, "moves": "sword", "crit": 1.35, "price": 3800, "dt": "stich", "desc": "Nadelfein. Verheerend nach einem Parry."}, 
	"greataxe": {"name": "Henkersaxt", "mesh": "w_greataxe", "dmg": 122, "weight": 18.0, "spd": 0.68, "reach": 2.7, "poise": 60, "str": 1.9, "dex": 0.1, "moves": "great", "price": 4600, "dt": "wucht", "desc": "Nur für die Stärksten."}, 
	"frostblade": {"name": "Isoldes Frostklinge", "mesh": "w_frostblade", "dmg": 74, "weight": 5.0, "spd": 1.12, "reach": 2.5, "poise": 22, "str": 0.5, "dex": 1.6, "int": 0.8, "moves": "sword", "dt": "schnitt", "el": "frost", "elp": 0.45, "desc": "Seele der Winterklinge. Frostschaden."}, 
	"cleaver": {"name": "Henkersbeil", "mesh": "w_cleaver", "dmg": 70, "weight": 7.0, "spd": 0.98, "reach": 2.0, "poise": 28, "str": 1.3, "dex": 0.6, "moves": "sword", "dt": "schnitt", "desc": "Kurz, schwer und unhöflich."}, 
	"censer": {"name": "Weihrauchgeißel", "mesh": "w_censer", "dmg": 58, "weight": 6.0, "spd": 0.94, "reach": 2.6, "poise": 26, "str": 0.6, "dex": 0.5, "int": 1.3, "moves": "sword", "dt": "wucht", "el": "feuer", "elp": 0.4, "desc": "Der Rauch riecht nach Totenmesse."}, 
	"scythe": {"name": "Seelensense", "mesh": "w_scythe", "dmg": 96, "weight": 11.0, "spd": 0.82, "reach": 3.3, "poise": 34, "str": 0.8, "dex": 1.3, "moves": "great", "dt": "schnitt", "el": "seele", "elp": 0.35, "desc": "Weite Bögen. Sie erntet, was nicht sterben darf."}, 
	"needle": {"name": "Klagenadel", "mesh": "w_needle", "dmg": 42, "weight": 2.0, "spd": 1.45, "reach": 2.0, "poise": 9, "str": 0.1, "dex": 1.4, "int": 0.6, "moves": "sword", "crit": 1.55, "dt": "stich", "desc": "Winzig. Nach einem Parry tödlich."}, 
	"bellstaff": {"name": "Glockenstab", "mesh": "w_bellstaff", "dmg": 66, "weight": 8.0, "spd": 0.9, "reach": 2.8, "poise": 42, "str": 0.9, "dex": 0.2, "int": 1.1, "moves": "sword", "dt": "wucht", "el": "seele", "elp": 0.35, "desc": "Jeder Treffer läutet. Bricht Haltungen."}, 
	"ashbrand": {"name": "Aschenbrand", "mesh": "w_ashbrand", "dmg": 104, "weight": 13.0, "spd": 0.83, "reach": 2.9, "poise": 44, "str": 1.3, "dex": 0.6, "int": 0.6, "moves": "great", "dt": "schnitt", "el": "feuer", "elp": 0.4, "desc": "Die Klinge glimmt noch."}, 
	"katana": {"name": "Rens Nachtklinge", "mesh": "w_katana", "dmg": 68, "weight": 4.5, "spd": 1.28, "reach": 2.5, "poise": 17, "str": 0.3, "dex": 1.8, "moves": "sword", "crit": 1.3, "dt": "schnitt", "el": "blitz", "elp": 0.3, "desc": "Sie wurde nie im Zorn gezogen. Fast nie."},
	"gravesword": {"name": "Grabklinge", "mesh": "w_gravesword", "dmg": 78, "weight": 8.0, "spd": 0.96, "reach": 2.5, "poise": 28, "str": 1.2, "dex": 0.6, "moves": "sword", "dt": "schnitt", "el": "seele", "elp": 0.2, "desc": "Aus der Hand eines Grabritters. Die Bronze hat nie gerostet."}, 
	"bonemaul": {"name": "Beinschmetterer", "mesh": "w_bonemaul", "dmg": 128, "weight": 19.0, "spd": 0.68, "reach": 2.8, "poise": 64, "str": 1.9, "dex": 0.0, "moves": "great", "dt": "wucht", "desc": "Knochen, mit Eisen zu einem Hammer gebunden."}, 
	"moonsickle": {"name": "Mondsichel", "mesh": "w_moonsickle", "dmg": 50, "weight": 2.5, "spd": 1.4, "reach": 2.0, "poise": 11, "str": 0.2, "dex": 1.5, "int": 0.6, "moves": "sword", "dt": "schnitt", "el": "frost", "elp": 0.3, "crit": 1.3, "desc": "Kalt wie die Nacht, in der sie geschmiedet wurde."}, 
	"starstaff": {"name": "Sternenstab", "mesh": "w_starstaff", "dmg": 48, "weight": 4.5, "spd": 1.0, "reach": 2.6, "poise": 15, "str": 0.1, "dex": 0.4, "int": 1.7, "moves": "sword", "dt": "wucht", "el": "seele", "elp": 0.6, "desc": "Ringe aus Messing kreisen um einen Stein, der nachts summt."}, 
	"sunblade": {"name": "Feldsonne", "mesh": "w_sunblade", "dmg": 80, "weight": 7.0, "spd": 1.0, "reach": 2.5, "poise": 26, "str": 1.1, "dex": 0.9, "moves": "sword", "dt": "schnitt", "el": "feuer", "elp": 0.3, "desc": "Die Klinge eines Ritters, der die Felder nicht verließ."}, 
	"lanternstaff": {"name": "Erntelaterne", "mesh": "w_lanternstaff", "dmg": 58, "weight": 6.0, "spd": 0.96, "reach": 2.7, "poise": 22, "str": 0.5, "dex": 0.2, "int": 1.5, "moves": "sword", "dt": "wucht", "el": "feuer", "elp": 0.55, "desc": "Die Laterne brennt seit dem letzten Erntetag."}, 
	"stormspear": {"name": "Sturmspieß", "mesh": "w_stormspear", "dmg": 82, "weight": 9.0, "spd": 0.98, "reach": 3.2, "poise": 26, "str": 1.0, "dex": 1.1, "moves": "sword", "dt": "stich", "el": "blitz", "elp": 0.3, "desc": "Die Flügel fangen den Wind der Feste."}, 
	"featherblade": {"name": "Federklinge", "mesh": "w_featherblade", "dmg": 58, "weight": 3.0, "spd": 1.36, "reach": 2.2, "poise": 13, "str": 0.2, "dex": 1.7, "moves": "sword", "dt": "schnitt", "el": "blitz", "elp": 0.25, "crit": 1.3, "desc": "So leicht, dass sie im Sturm singt."}, 
	"thunderhammer": {"name": "Gewitterhammer", "mesh": "w_thunderhammer", "dmg": 132, "weight": 18.0, "spd": 0.7, "reach": 2.8, "poise": 66, "str": 1.7, "dex": 0.0, "int": 0.5, "moves": "great", "dt": "wucht", "el": "blitz", "elp": 0.35, "desc": "Kupferspulen speichern, was der Himmel abgibt."}, 
	"stormscepter": {"name": "Wetterzepter", "mesh": "w_stormscepter", "dmg": 54, "weight": 4.0, "spd": 1.02, "reach": 2.4, "poise": 16, "str": 0.2, "dex": 0.4, "int": 1.8, "moves": "sword", "dt": "wucht", "el": "blitz", "elp": 0.6, "desc": "Zwischen den Zinken knistert die Luft."}, 
	"rootsword": {"name": "Wurzelschwert", "mesh": "w_rootsword", "dmg": 86, "weight": 9.0, "spd": 0.94, "reach": 2.7, "poise": 30, "str": 1.3, "dex": 0.7, "moves": "sword", "dt": "schnitt", "el": "seele", "elp": 0.2, "desc": "Der Wald hat die Klinge zurückgeholt und behalten."}, 
	"treeclub": {"name": "Hainkeule", "mesh": "w_treeclub", "dmg": 140, "weight": 21.0, "spd": 0.66, "reach": 2.9, "poise": 70, "str": 2.0, "dex": 0.0, "moves": "great", "dt": "wucht", "desc": "Eine ganze Wurzel, mit Eisen beschlagen."}, 
	"antlerstaff": {"name": "Geweihstab", "mesh": "w_antlerstaff", "dmg": 60, "weight": 6.0, "spd": 0.95, "reach": 2.8, "poise": 22, "str": 0.4, "dex": 0.6, "int": 1.5, "moves": "sword", "dt": "wucht", "el": "seele", "elp": 0.5, "desc": "Das Geweih wächst noch immer ein wenig."}, 
	"sunlance": {"name": "Sonnenlanze", "mesh": "w_sunlance", "dmg": 96, "weight": 11.0, "spd": 0.9, "reach": 3.5, "poise": 30, "str": 1.2, "dex": 1.0, "moves": "sword", "dt": "stich", "el": "feuer", "elp": 0.35, "desc": "Die Lanze der Sternwache, golden und lang."}, 
	"sundagger": {"name": "Strahlendolch", "mesh": "w_sundagger", "dmg": 56, "weight": 2.0, "spd": 1.46, "reach": 2.0, "poise": 10, "str": 0.1, "dex": 1.7, "int": 0.5, "moves": "sword", "dt": "stich", "el": "feuer", "elp": 0.25, "crit": 1.55, "desc": "Ein Stilett mit Strahlen als Parierstange."}, 
	"sunmaul": {"name": "Scheibe des Mittags", "mesh": "w_sunmaul", "dmg": 146, "weight": 22.0, "spd": 0.66, "reach": 2.8, "poise": 72, "str": 1.8, "dex": 0.0, "int": 0.6, "moves": "great", "dt": "wucht", "el": "feuer", "elp": 0.3, "desc": "Eine Sonnenscheibe am Schaft. Sie ist noch warm."}, 
	"sunstaff": {"name": "Strahlenkranz", "mesh": "w_sunstaff", "dmg": 62, "weight": 5.0, "spd": 1.0, "reach": 2.7, "poise": 18, "str": 0.2, "dex": 0.4, "int": 1.9, "moves": "sword", "dt": "wucht", "el": "feuer", "elp": 0.65, "desc": "Ein Heiligenschein, der nicht erlischt."}, 
	"riftblade": {"name": "Rissklinge", "mesh": "w_riftblade", "dmg": 104, "weight": 8.0, "spd": 1.02, "reach": 2.6, "poise": 32, "str": 1.3, "dex": 1.1, "moves": "sword", "dt": "schnitt", "el": "blitz", "elp": 0.4, "crit": 1.1, "desc": "Dunkles Glas, durch das Gewitter läuft."}, 
	"riftkatana": {"name": "Donnerschnitt", "mesh": "w_riftkatana", "dmg": 88, "weight": 5.0, "spd": 1.3, "reach": 2.5, "poise": 20, "str": 0.4, "dex": 1.9, "moves": "sword", "dt": "schnitt", "el": "blitz", "elp": 0.4, "crit": 1.35, "desc": "Rens Sturm, in eine Klinge gefasst."}, 
	"riftaxe": {"name": "Sturmbrecher", "mesh": "w_riftaxe", "dmg": 160, "weight": 20.0, "spd": 0.7, "reach": 2.9, "poise": 74, "str": 2.1, "dex": 0.0, "moves": "great", "dt": "schnitt", "el": "blitz", "elp": 0.35, "desc": "Sie spaltet Wolken, sagen die, die oben waren."}, 
	"riftstaff": {"name": "Sturmherz", "mesh": "w_riftstaff", "dmg": 66, "weight": 5.0, "spd": 1.02, "reach": 2.7, "poise": 20, "str": 0.2, "dex": 0.4, "int": 2.1, "moves": "sword", "dt": "wucht", "el": "blitz", "elp": 0.7, "desc": "Im Inneren schlägt etwas."}, 
}
const SHIELDS: = {
	"none": {"name": "Ohne Schild", "mesh": "", "weight": 0.0, "block": 0.4, "parry": 0.18}, 
	"buckler": {"name": "Buckler", "mesh": "s_buckler", "weight": 1.5, "block": 0.6, "parry": 0.3}, 
	"kite": {"name": "Drachenschild", "mesh": "s_kite", "weight": 5.0, "block": 0.88, "parry": 0.22}, 
	"wood": {"name": "Eichenschild", "mesh": "s_wood", "weight": 3.0, "block": 0.75, "parry": 0.24, "price": 900}, 
	"tower": {"name": "Turmschild", "mesh": "s_tower", "weight": 12.0, "block": 0.97, "parry": 0.16}, 
}

func deflect_window(shield: String) -> float:
	return clamp(0.13 + (SHIELDS[shield].parry - 0.22) * 0.35, 0.105, 0.16)


const ARMORS: = {
	"leder": {"name": "Schattenleder", "weight": 7.0, "def": 0.1, "poise": 14, "res": {"feuer": 0.95, "frost": 0.95, "blitz": 0.9, "stich": 1.05}, "desc": "Leichtes Leder und Kapuze."}, 
	"robe": {"name": "Aschenrobe", "weight": 5.0, "def": 0.07, "poise": 8, "mp_regen": 0.6, "res": {"feuer": 0.82, "frost": 0.82, "blitz": 0.85, "seele": 0.75, "schnitt": 1.1, "wucht": 1.1}, "desc": "Robe der Hexer. Mana kehrt langsam zurück."}, 
	"ritter": {"name": "Ritterrüstung", "weight": 19.0, "def": 0.22, "poise": 34, "res": {"schnitt": 0.85, "stich": 0.9, "blitz": 1.15}, "desc": "Stahlharnisch und Visierhelm."}, 
	"koloss": {"name": "Kolossplatte", "weight": 31.0, "def": 0.34, "poise": 62, "res": {"schnitt": 0.85, "stich": 0.85, "wucht": 0.88, "frost": 1.1, "blitz": 1.2}, "desc": "Geschwärzter Stahl, fast undurchdringlich."}, 
	"gawen": {"name": "Sonnenritter-Harnisch", "weight": 23.0, "def": 0.27, "poise": 46, "price": 6000, "res": {"feuer": 0.75, "seele": 0.9, "frost": 1.1}, "desc": "Gawens alte Paraderüstung."}, 
}
const RINGS: = {
	"none": {"name": "Kein Talisman", "desc": ""}, 
	"blutring": {"name": "Ring der Gier", "desc": "Gegner geben 20% mehr Runen.", "price": 2500}, 
	"windring": {"name": "Windfeder", "desc": "Ausdauer erholt sich 25% schneller.", "price": 3000}, 
	"lastring": {"name": "Ochsenband", "desc": "Traglast +25%.", "price": 2200}, 
	"lebensring": {"name": "Herzstein", "desc": "Maximales Leben +15%.", "price": 4000}, 
	"aschering": {"name": "Ring der letzten Glut", "desc": "Unter 35% Leben: 20% mehr Schaden."}, 
}
const SPELLS: = {
	"klingensturm": {"name": "Klingensturm", "cost": 18, "desc": "Waffenkunst: wirbelnder Doppelschlag mit Druckwelle."}, 
	"schattenschritt": {"name": "Schattenschritt", "cost": 14, "desc": "Waffenkunst: blitzschneller Vorstoß hinter den Feind."}, 
	"erdstoss": {"name": "Erdstoß", "cost": 20, "desc": "Waffenkunst: rammt die Waffe in den Boden."}, 
	"feuerball": {"name": "Feuerball", "cost": 14, "desc": "Zauber: explodierendes Geschoss."}, 
	"aschenlanze": {"name": "Aschenlanze", "cost": 24, "desc": "Zauber: durchbohrender Strahl.", "price": 3500}, 
	"glutnova": {"name": "Glutnova", "cost": 34, "desc": "Zauber: Feuerkreis um dich.", "price": 5000}, 
}


func new_game(cls: String):
	var c = CLASSES[cls]
	S = {"class": cls, "level": c.level, "runes": c.runes, "stats": c.stats.duplicate(), 
		"weapons": {c.weapon: 0}, "armors": {c.armor: 0}, "shields": ["none", c.shield], "rings": ["none"], "spells": [c.spell], 
		"weapon": c.weapon, "armor": c.armor, "shield": c.shield, "ring": "none", "spell": c.spell, 
		"flask_total": 5, "flask_hp": c.flask_hp, "flask_pow": 0, "glut": 0, "meister": 0, "knives": 8, 
		"flags": {}, "bonfires": [], "bonfire": "hub_fire", "area": "hub", "drop": {}, "deaths": 0, "time": 0.0, "flask_sel": 0, "items": {}, "item_sel": "", "quests": {}}
	S.spell = c.spell
	if cls == "hexer":
		S.spells = ["feuerball"]

func flag(f: String) -> bool:
	return S.get("flags", {}).get(f, false)

func set_flag(f: String, v: = true):
	S.flags[f] = v

func stat(n: String) -> int:
	return int(S.stats[n])

func max_hp(st = null, lvl_ring = null) -> int:
	var v = int((st if st else S.stats)["vig"])
	var hp = 260 + v * 26 - int(max(0, v - 40) * 14)
	if S.ring == "lebensring":
		hp = int(hp * 1.15)
	return hp

func max_mp(st = null) -> int:
	return 30 + int((st if st else S.stats)["mind"]) * 6

func max_stam(st = null) -> int:
	return 70 + int((st if st else S.stats)["end"]) * 3

func max_load(st = null) -> float:
	var l = 30.0 + float((st if st else S.stats)["end"]) * 2.0
	if S.ring == "lastring":
		l *= 1.25
	return l

func equip_weight() -> float:
	return WEAPONS[S.weapon].weight + SHIELDS[S.shield].weight + ARMORS[S.armor].weight


func weight_class() -> int:
	var r = equip_weight() / max_load()
	if r <= 0.3:
		return 0
	if r <= 0.65:
		return 1
	return 2

func weight_name() -> String:
	return ["Leicht", "Mittel", "Schwer"][weight_class()]

func attack_power(wid: = "", lvl: = -1, st = null) -> float:
	if wid == "":
		wid = S.weapon
	if lvl < 0:
		lvl = int(S.weapons.get(wid, 0))
	var w = WEAPONS[wid]
	var s = st if st else S.stats
	var bonus = 0.0
	bonus += w.get("str", 0.0) * max(0, s["str"] - 8) * 0.018
	bonus += w.get("dex", 0.0) * max(0, s["dex"] - 8) * 0.018
	bonus += w.get("int", 0.0) * max(0, s["int"] - 8) * 0.018
	var glow: = 1.0
	if S.ring == "aschering" and main and main.player and main.player.hp < main.player.max_hp * 0.35:
		glow = 1.2
	return w.dmg * (1.0 + bonus) * (1.0 + lvl * 0.13) * (1.2 if buffs.atk > 0 else 1.0) * glow

func spell_power() -> float:
	var p = 1.0 + max(0, stat("int") - 8) * 0.055
	if S.weapon == "staff":
		p *= 1.15 + int(S.weapons.get("staff", 0)) * 0.07
	return p

func defense() -> float:
	var a = ARMORS[S.armor]
	return min(0.7, min(0.6, a.def + 0.025 * int(S.armors.get(S.armor, 0))) + (0.18 if buffs.def > 0 else 0.0))

# Schadensart der gefuehrten Waffe, fuer Angriffs-Woerterbuecher
func weapon_type(wid: = "") -> Dictionary:
	var w: Dictionary = WEAPONS[S.weapon if wid == "" else wid]
	return {"dt": w.get("dt", "schnitt"), "el": w.get("el", ""), "elp": w.get("elp", 0.0)}

func armor_res() -> Dictionary:
	return ARMORS[S.armor].get("res", {})

# Buchstabe fuer die Skalierung eines Werts
func scaling_grade(v: float) -> String:
	if v >= 1.6: return "S"
	if v >= 1.3: return "A"
	if v >= 0.9: return "B"
	if v >= 0.6: return "C"
	if v >= 0.3: return "D"
	return "E" if v > 0.0 else "-"

func flask_heal() -> int:
	return int(max_hp() * (0.42 + 0.045 * S.flask_pow))

func flask_mana() -> int:
	return int(max_mp() * (0.5 + 0.05 * S.flask_pow))

func level_cost(lvl: = -1) -> int:
	if lvl < 0:
		lvl = S.level
	return int(260 + pow(max(0, lvl - 6), 1.55) * 55)

func add_runes(n: int):
	if S.ring == "blutring":
		n = int(n * 1.2)
	S.runes += n
	stats_changed.emit()


func save_game():
	if S.is_empty() or autotest:
		return
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(S))

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func load_game() -> bool:
	if not has_save():
		return false
	var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY or not d.has("stats"):
		return false
	new_game(d.get("class", "ritter"))
	for k in d:
		S[k] = d[k]
	for k in ["level", "runes", "flask_total", "flask_hp", "flask_pow", "glut", "meister", "knives", "deaths", "flask_sel"]:
		S[k] = int(S[k])
	for k in S.stats:
		S.stats[k] = int(S.stats[k])
	# Ältere Spielstände kennen Gegenstände und Quests nicht (Standardwerte aus new_game).
	for dk in ["items", "quests"]:
		for k in S[dk]:
			S[dk][k] = int(S[dk][k])
	if S.flags.has("npc_kills"):
		S.flags.npc_kills = int(S.flags.npc_kills)
	return true

# Das Spiel hieß früher "Aschenkrone" und Godot legt den Speicherordner nach dem
# Namen an: Spielstand und Einstellungen einmalig herüberholen. Die alten Dateien
# bleiben liegen.
func _adopt_old_saves():
	var old: = OS.get_user_data_dir().get_base_dir().path_join("Aschenkrone")
	for path in [SAVE_PATH, CFG_PATH]:
		var src: = old.path_join(path.get_file())
		if not FileAccess.file_exists(path) and FileAccess.file_exists(src):
			DirAccess.copy_absolute(src, ProjectSettings.globalize_path(path))

func save_cfg():
	var f = FileAccess.open(CFG_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(cfg))

func load_cfg():
	if FileAccess.file_exists(CFG_PATH):
		var d = JSON.parse_string(FileAccess.open(CFG_PATH, FileAccess.READ).get_as_text())
		if typeof(d) == TYPE_DICTIONARY:
			for k in d:
				cfg[k] = d[k]
			Gfx.migrate(d.has("preset"))
			return
	Gfx.migrate(false)


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_adopt_old_saves()
	load_cfg()
	_load_lang()
	_key("forward", [KEY_W, KEY_UP])
	_key("back", [KEY_S, KEY_DOWN])
	_key("left", [KEY_A, KEY_LEFT])
	_key("right", [KEY_D, KEY_RIGHT])
	_key("sprint", [KEY_SHIFT])
	_key("evade", [KEY_SPACE])
	_key("block", [KEY_C, KEY_CTRL])
	_key("skill", [KEY_F])
	_key("use", [KEY_R])
	_key("swap", [KEY_G])
	_key("art", [KEY_T])
	_key("knife", [KEY_X])
	_key("interact", [KEY_E])
	_key("menu", [KEY_ESCAPE])
	_key("item", [KEY_V])
	_key("item_next", [KEY_B])
	_key("inventory", [KEY_I])
	_key("quests", [KEY_J])
	_pad("item", JOY_BUTTON_DPAD_UP)
	_pad("item_next", JOY_BUTTON_DPAD_RIGHT)
	_pad("inventory", JOY_BUTTON_BACK)
	_key("lock", [KEY_TAB])
	_mouse("light", MOUSE_BUTTON_LEFT)
	_mouse("block", MOUSE_BUTTON_RIGHT)
	_key("heavy", [KEY_Q])
	_mouse("heavy", MOUSE_BUTTON_XBUTTON1)
	_mouse("heavy", MOUSE_BUTTON_XBUTTON2)
	_mouse("lock", MOUSE_BUTTON_MIDDLE)
	_mouse("next_target", MOUSE_BUTTON_WHEEL_DOWN)
	_mouse("prev_target", MOUSE_BUTTON_WHEEL_UP)
	_pad("evade", JOY_BUTTON_B)
	_pad("interact", JOY_BUTTON_A)
	_pad("use", JOY_BUTTON_X)
	_pad("swap", JOY_BUTTON_DPAD_DOWN)
	_pad("art", JOY_BUTTON_DPAD_LEFT)
	_pad("light", JOY_BUTTON_RIGHT_SHOULDER)
	_pad("block", JOY_BUTTON_LEFT_SHOULDER)
	_pad("lock", JOY_BUTTON_RIGHT_STICK)
	_pad("sprint", JOY_BUTTON_LEFT_STICK)
	_pad("menu", JOY_BUTTON_START)
	_axis("forward", JOY_AXIS_LEFT_Y, -1.0)
	_axis("back", JOY_AXIS_LEFT_Y, 1.0)
	_axis("left", JOY_AXIS_LEFT_X, -1.0)
	_axis("right", JOY_AXIS_LEFT_X, 1.0)
	_axis("heavy", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_axis("block", JOY_AXIS_TRIGGER_LEFT, 1.0)

func _add(a: String):
	if not InputMap.has_action(a):
		InputMap.add_action(a, 0.3)

func _key(a, keys):
	_add(a)
	for k in keys:
		var e = InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(a, e)

func _mouse(a, b):
	_add(a)
	var e = InputEventMouseButton.new()
	e.button_index = b
	InputMap.action_add_event(a, e)

func _pad(a, b):
	_add(a)
	var e = InputEventJoypadButton.new()
	e.button_index = b
	InputMap.action_add_event(a, e)

func _axis(a, ax, v):
	_add(a)
	var e = InputEventJoypadMotion.new()
	e.axis = ax
	e.axis_value = v
	InputMap.action_add_event(a, e)

func _process(delta):
	if not S.is_empty() and main and main.in_game and not get_tree().paused:
		S.time += delta


# Sprachen: Die Quelltexte sind Deutsch. "de" ersetzt Dialoge durch die altertümliche
# Fassung, "en" übersetzt alles (Dialoge in Early Modern English).
const LANGS: = {"de": "Deutsch", "en": "English"}

func _load_lang():
	for pair in [["de", "res://assets/lang/de_alt.json"], ["en", "res://assets/lang/en.json"]]:
		var data = JSON.parse_string(FileAccess.get_file_as_string(pair[1]))
		var tr_res: = Translation.new()
		tr_res.locale = pair[0]
		for k in data:
			tr_res.add_message(k, data[k])
		TranslationServer.add_translation(tr_res)
	set_lang(cfg.get("lang", "de"))

func set_lang(id: String):
	cfg.lang = id if LANGS.has(id) else "de"
	TranslationServer.set_locale(cfg.lang)
	if is_inside_tree():
		get_tree().call_group("name_tag", "retranslate")

# Übersetzung eines Quelltexts, auch für statische Funktionen
func t(s: String) -> String:
	return String(TranslationServer.translate(s)) if s != "" else ""
