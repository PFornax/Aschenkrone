class_name Trade
# Verkaufen beim Händler. Verkäuflich ist nur, was man kaufen oder wiederfinden
# kann: Verbrauchsgegenstände, Messer, Glutsteine und käufliche Ausrüstung, die
# gerade nicht angelegt ist. Quest- und Bossgegenstände bleiben immer im Beutel.

const USE_VALUE: = {"heilkraut": 100, "bitterwurz": 120, "blutharz": 300, "eisensalbe": 250, "mondtau": 200, "brandkrug": 200, "frostflakon": 220, "aschebeutel": 160, "heimstein": 400}
const GLUT_VALUE: = 500
const KNIFE_VALUE: = 50   # je 5 Messer
const GEAR_SHARE: = 0.35

static func _price(table: Dictionary, id: String) -> int:
	var p: int = table[id].get("price", 0)
	if p > 0:
		return p
	for vendor in Menus.STOCK:
		for e in Menus.STOCK[vendor]:
			if e.size() > 2 and String(e[1]) == id and e[0] in ["weapon", "shield", "armor", "ring", "spell"]:
				return int(e[2])
	return 0

# Liste dessen, was man verkaufen darf: {kind, id, name, value, gear}
static func offers() -> Array:
	var S: Dictionary = G.S
	var out: = []
	for id in Items.USE_ORDER:
		if Items.count(id) > 0 and USE_VALUE.has(id):
			out.append({"kind": "use", "id": id, "name": "%s  (%d)" % [G.t(Items.DATA[id].name), Items.count(id)], "value": USE_VALUE[id], "gear": false})
	if S.knives >= 5:
		out.append({"kind": "knives", "id": "knives", "name": G.t("Wurfmesser x5  (%d)") % S.knives, "value": KNIFE_VALUE, "gear": false})
	if S.glut > 0:
		out.append({"kind": "glut", "id": "glut", "name": G.t("Glutstein  (%d)") % S.glut, "value": GLUT_VALUE, "gear": false})
	for spec in [["weapon", G.WEAPONS, S.weapons.keys(), S.weapon], ["armor", G.ARMORS, S.armors.keys(), S.armor], ["shield", G.SHIELDS, S.shields, S.shield], ["ring", G.RINGS, S.rings, S.ring]]:
		for id in spec[2]:
			if id == spec[3] or id == "none" or not spec[1].has(id):
				continue
			var price: = _price(spec[1], id)
			if price > 0:
				var lvl: = 0
				if spec[0] in ["weapon", "armor"]:
					lvl = int(S[spec[0] + "s"].get(id, 0))
				var label: String = G.t(spec[1][id].name) + ("  +%d" % lvl if lvl > 0 else "")
				out.append({"kind": spec[0], "id": id, "name": label, "value": int(price * GEAR_SHARE), "gear": true})
	return out

static func sell(o: Dictionary) -> bool:
	var S: Dictionary = G.S
	match o.kind:
		"use":
			if not Items.take(o.id):
				return false
		"knives":
			if S.knives < 5:
				return false
			S.knives -= 5
		"glut":
			if S.glut < 1:
				return false
			S.glut -= 1
		"weapon", "armor":
			if S[o.kind] == o.id or not S[o.kind + "s"].erase(o.id):
				return false
		"shield", "ring":
			if S[o.kind] == o.id or not S[o.kind + "s"].has(o.id):
				return false
			S[o.kind + "s"].erase(o.id)
	S.runes += int(o.value)   # ohne Gier-Ring-Bonus
	G.stats_changed.emit()
	return true
