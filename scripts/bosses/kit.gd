# Basis eines Bosses: Werte, Angriffe, Effekte, Formwechsel. b ist der Boss-Knoten.
extends RefCounted

const BM = preload("res://scripts/bosses/bmodels.gd")

const MOVES: = {
	"A": ["Sword_Regular_A", [0.17, 0.33], "Sword_Regular_A_Rec"],
	"B": ["Sword_Regular_B", [0.18, 0.33], "Sword_Regular_B_Rec"],
	"C": ["Sword_Regular_C", [0.58, 0.72], ""],
	"HA": ["Sword_Heavy_A", [0.38, 0.54], "Sword_Heavy_A_Rec"],
	"HB": ["Sword_Heavy_B", [0.33, 0.49], "Sword_Heavy_B_Rec"],
	"HC": ["Sword_Heavy_C", [0.43, 0.6], "Sword_Heavy_C_Rec"],
	"DASH": ["Sword_Dash", [0.27, 0.45], ""],
	"POUND": ["Sword_GroundPound", [0.28, 0.42], ""],
	"UP": ["Sword_UpperCut", [0.15, 0.34], ""],
	"GRAB": ["Melee_Uppercut", [0.34, 0.55], ""],
	"KICK": ["Kick", [0.22, 0.38], ""],
	"CAST": ["Spell_Double_Enter", [0.45, 0.55], ""],
	"SHOOT": ["Spell_Simple_Shoot", [0.1, 0.45], ""],
	"FLIP": ["BackFlip", [0.9, 1.1], ""],
	"BASH": ["Shield_OneShot", [0.08, 0.3], ""],
	"CLAW": ["Zombie_Scratch", [0.5, 0.68], ""],
}

# Nahkampfschlag
static func m(mv: String, wind: float, dmg: float, reach: float, x: = {}) -> Dictionary:
	var s = MOVES[mv]
	var a = EnemyData.H(s[0], s[1], {"wind": wind, "dmg": dmg, "reach": reach, "arc": 100.0, "poise": 45.0, "range": [0.0, reach + 0.8], "lunge": 1.8, "p": [1, 2]})
	if s[2] != "":
		a["rec"] = s[2]
	a.merge(x, true)
	return a

# Zauber / Kanalisieren: kein Waffentreffer
static func cast(fxn: String, x: = {}, mv: = "CAST") -> Dictionary:
	var s = MOVES[mv]
	var a = EnemyData.H(s[0], s[1], {"wind": 0.45, "dmg": 0.0, "range": [0.0, 40.0], "fxn": fxn, "trail": false, "cooldown": 9.0, "p": [1, 2]})
	a.merge(x, true)
	return a

# Unparierbarer, rot leuchtender Angriff
static func red(a: Dictionary) -> Dictionary:
	a.merge({"red": true, "parry": false, "unblockable": true}, true)
	return a

static func combo(list: Array, p: = 0.95) -> Dictionary:
	var head = list[list.size() - 1].duplicate()
	for i in range(list.size() - 2, -1, -1):
		var a = list[i].duplicate()
		a["next"] = head
		a["nextp"] = p
		head = a
	return head

func stats() -> Dictionary:
	return {}

func attacks(_b) -> Array:
	return []

func ready(_b):
	pass

func fx(_b, _a: Dictionary):
	pass

func look(_b):
	pass

func tick(_b, _delta: float):
	pass
