extends RefCounted
# Listen für Auswahlfelder und das Hinzufügen-Menü.

const ENEMIES = ["aschling", "hollow", "dog", "firedog", "archer", "jaeger", "spear", "assassin", "cultist", "knight", "brute",
	"ghoul", "penitent", "priest", "moench", "wraith", "reaper", "burned", "moosling", "gargoyle", "sturmling", "wolkenritter",
	"henker", "knochenritter", "hirsch", "aschekoloss", "frostwaechter"]
const SOUNDS = ["bell-1", "bell-2", "bell-3", "creak1", "creak2", "roar-1", "roar-2", "roar-3", "thunder-1", "magic-1", "magic-3", "magic-5", "ice-1", "confirmation_001", "error_004"]
const MUSIC = ["", "hub", "area1", "area2", "area3", "area4", "area5", "area6", "area7", "boss1", "boss2", "boss3", "title"]
const WEATHER = [["", "wie im Gebiet"], ["none", "keins"], ["rain", "Regen"], ["snow", "Schnee"], ["ember", "Funken"], ["asche", "Asche"], ["glutasche", "Glutasche"], ["sporen", "Sporen"], ["gold", "Goldstaub"], ["hof", "Glühwürmchen"], ["blaetter", "Blätter im Wind"]]
const LOOKS_DOOR = [["gitter", "Eisengitter"], ["holz", "Holztor"], ["stein", "Steinplatte"], ["eis", "Eiswand"], ["feuer", "Feuerwand"]]
const LOOKS_LEVER = [["hebel", "Hebel"], ["winde", "Winde"]]
const SHAPES = [["box", "Box"], ["sphere", "Kugel"], ["plane", "Ebene"], ["cylinder", "Zylinder"], ["cone", "Kegel"], ["torus", "Torus"]]
const GAMEPLAY = [["bonfire", "Glutmal"], ["tablet", "Steintafel"], ["chest", "Truhe"], ["item", "Item am Boden"], ["door", "Tür / Sperre"], ["lever", "Hebel"], ["event", "Event-Box"], ["teleport", "Teleporter-Box"], ["light", "Lichtquelle"], ["wall", "Unsichtbare Wand"], ["illusion", "Illusionswand"], ["torch", "Fackel / Feuerschale"], ["hint", "Hinweis beim Näherkommen"], ["inspect", "Untersuchen-Text"]]
const TYPE_NAMES = {"object": "Objekt", "gen_light": "Licht (Gebiet)", "collider": "Kollision", "enemy": "Gegner", "boss": "Boss", "npc": "NPC", "item": "Item",
	"chest": "Truhe", "bonfire": "Glutmal", "tablet": "Steintafel", "door": "Tür", "lever": "Hebel", "event": "Event-Box", "teleport": "Teleporter", "light": "Licht",
	"wall": "Unsichtbare Wand", "illusion": "Illusionswand", "torch": "Fackel", "hint": "Hinweis", "inspect": "Untersuchen-Text",
	"passage": "Durchgang", "keyitem": "Schlüssel", "keyhole": "Schloss", "puzzle": "Rätsel / Abkürzung"}
const TORCHES = [["torch", "Wandfackel"], ["brazier", "Feuerschale"], ["lantern", "Laterne"]]


static func enemy_name(id: String) -> String:
	return String(EnemyData.get_type(id).get("name", id))


static func enemies() -> Array:
	return ENEMIES.map(func(i): return [i, enemy_name(i)])


static func bosses() -> Array:
	return Boss.KITS.keys().map(func(i): return [i, String(Boss.info(i).get("name", i))])


static func npcs() -> Array:
	return Npc.LOOK.keys().map(func(i): return [i, String(Npc.LOOK[i].name)])


static func default_props(type: String, sub := "") -> Dictionary:
	match type:
		"enemy": return {"kind": sub if sub != "" else "hollow"}
		"boss": return {"boss": sub if sub != "" else "wendel", "radius": 14.0}
		"npc":
			var id := sub if sub != "" else "lenz"
			var l: Dictionary = Npc.LOOK[id]
			return {"look": id, "name": l.name, "hp": l.hp, "scale": l.get("scale", 1.0), "lines": "Sei gegrüßt, Wanderer."}
		"item", "chest": return {"items": [{"kind": "runes", "value": 500}]}
		"bonfire": return {"title": "Neues Glutmal"}
		"tablet": return {"title": "Steintafel", "text": "Hier steht etwas geschrieben."}
		"door": return {"width": 4.0, "height": 4.0, "look": "gitter"}
		"lever": return {"prompt": "Hebel ziehen", "msg": "", "look": "hebel", "once": true, "actions": []}
		"event": return {"size": [3.0, 3.0, 3.0], "trigger": "enter", "prompt": "Untersuchen", "once": true, "actions": [{"type": "message", "text": "Etwas regt sich."}]}
		"teleport": return {"size": [2.0, 3.0, 2.0], "trigger": "enter", "prompt": "Durchschreiten", "area": "", "target": "", "fade": true, "once": false, "actions": []}
		"light": return {"color": "ffbf73", "energy": 2.0, "range": 8.0}
		"wall": return {"size": [4.0, 3.0, 0.5]}
		"illusion": return {"size": [4.0, 4.0, 0.6], "mat": "brick"}
		"torch": return {"kind": "torch"}
		"hint": return {"radius": 4.0, "text": "Ein Hinweis für den Spieler."}
		"inspect": return {"prompt": "Untersuchen", "text": "Hier ist nichts Besonderes."}
	return {}
