class_name LevelEvents
# Aktionen, die Hebel, Event-Boxen und Teleporter auslösen.

const ACTION_TYPES = {
	"open_door": "Tür / Sperre öffnen", "cutscene": "Cutscene abspielen", "message": "Text einblenden",
	"sound": "Geräusch", "music": "Musik wechseln", "spawn": "Gegner erscheinen lassen",
	"give": "Gegenstand geben", "teleport": "Teleportieren", "weather": "Wetter ändern",
	"flag": "Spiel-Flagge setzen", "wait": "Warten",
}


static func run(w: World, actions: Array) -> void:
	for a in actions:
		if not is_instance_valid(w) or not w.is_inside_tree() or G.main == null:
			return
		match String(a.get("type", "")):
			"open_door":
				w.open_obstacle(String(a.get("door", "")), "")
			"cutscene":
				await play_cutscene(w, String(a.get("name", "")))
			"message":
				if G.main.hud:
					G.main.hud.subtitle(String(a.get("text", "")), float(a.get("time", 3.5)))
			"sound":
				A.play(String(a.get("name", "bell-2")), -4)
			"music":
				A.music(String(a.get("name", "")))
			"spawn":
				w.spawn_waiting(String(a.get("enemy", "")))
			"give":
				G.main.give(String(a.get("kind", "runes")), a.get("value", 1), LevelContent.item_label(a))
			"teleport":
				G.main.teleport(String(a.get("area", "")), String(a.get("target", "")), a.get("pos", []), bool(a.get("fade", true)))
			"weather":
				w.set_weather(String(a.get("kind", "none")))
			"flag":
				G.set_flag(String(a.get("flag", "")))
			"wait":
				await w.get_tree().create_timer(float(a.get("time", 1.0))).timeout


static func cutscene_shots(shots: Array) -> Array:
	var out: Array = []
	for s in shots:
		var shot := {
			"a": LevelContent.v3(s.get("from")), "la": LevelContent.v3(s.get("look")),
			"t": float(s.get("time", 3.0)), "sub": "", "text": "", "fov": float(s.get("fov", 50)),
		}
		shot["b"] = LevelContent.v3(s.get("to"), shot.a)
		shot["lb"] = LevelContent.v3(s.get("look_to"), shot.la)
		if String(s.get("text", "")) != "":
			shot["say"] = [[String(s.get("speaker", "")), String(s.text)]]
		out.append(shot)
	return out


static func play_cutscene(w: World, name: String) -> void:
	var shots: Array = w.cutscenes.get(name, [])
	if shots.is_empty() or G.main.cine == null or G.main.cine.running:
		return
	G.main.set_control(false)
	if G.main.player:
		G.main.player.god = true
		G.main.player.velocity = Vector3.ZERO
	G.main.cine.play(cutscene_shots(shots))
	await G.main.cine.finished
	if G.main.cam_rig:
		G.main.cam_rig.cam.current = true
		G.main.cam_rig.snap()
	if G.main.player:
		G.main.player.god = false
	G.main.set_control(true)
