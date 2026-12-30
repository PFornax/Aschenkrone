class_name Arts
# Waffenkünste (Taste T). Jede Waffe hat ihre eigene; ein Dutzend Grundformen,
# die sich durch Element, Werte und Ablauf unterscheiden.
# mp/stam = Kosten, m = Schadensfaktor auf die Angriffskraft der Waffe.

const LIST: = {
	# Schwerter
	"longsword": {"name": "Wachenschwur", "art": "dash", "mp": 10, "stam": 18, "m": 1.9, "desc": "Ein gerader Ausfall durch den Gegner hindurch."},
	"sabre": {"name": "Dämmertanz", "art": "flurry", "mp": 12, "stam": 18, "m": 0.55, "n": 5, "desc": "Fünf Schnitte in einem Atemzug."},
	"rapier": {"name": "Mondstich", "art": "dash", "mp": 9, "stam": 14, "m": 2.3, "dt": "stich", "desc": "Ein weiter, spitzer Ausfall. Kritisch stark."},
	"frostblade": {"name": "Winterfächer", "art": "cone", "mp": 18, "stam": 16, "m": 1.3, "strike": "ice", "desc": "Eisdornen brechen fächerförmig vor dir aus dem Boden."},
	"cleaver": {"name": "Richtblock", "art": "leap", "mp": 8, "stam": 20, "m": 2.0, "wave": 3.5, "desc": "Sprunghieb, der den Boden kurz beben lässt."},
	"katana": {"name": "Nachtschnitt", "art": "blink", "mp": 16, "stam": 16, "m": 2.4, "desc": "Du stehst hinter dem Gegner, ehe er den Zug gesehen hat."},
	"needle": {"name": "Klageschritt", "art": "blink", "mp": 11, "stam": 12, "m": 2.8, "dt": "stich", "desc": "Lautlos in den Rücken."},
	"censer": {"name": "Sühnerauch", "art": "heal", "mp": 24, "stam": 10, "m": 0.9, "desc": "Weihrauch brennt den Feinden in der Lunge und schließt deine Wunden."},
	"staff": {"name": "Glutkreis", "art": "nova", "mp": 22, "stam": 12, "m": 1.5, "strike": "fire", "desc": "Ein Ring aus Flammen schlägt um dich auf."},
	"gravesword": {"name": "Grabesruf", "art": "line", "mp": 16, "stam": 18, "m": 1.5, "strike": "hands", "el": "seele", "desc": "Knochenhände greifen in gerader Linie nach dem Feind."},
	"moonsickle": {"name": "Sichelwurf", "art": "throw", "mp": 14, "stam": 14, "m": 1.4, "el": "frost", "desc": "Die Sichel kreist davon und durchschneidet alles auf ihrem Weg."},
	"sunblade": {"name": "Abendsonne", "art": "crescent", "mp": 16, "stam": 18, "m": 1.3, "col": Color(1.0, 0.65, 0.2), "el": "feuer", "n": 3, "desc": "Drei glühende Halbmonde fliegen vor dir her."},
	"featherblade": {"name": "Federsturm", "art": "flurry", "mp": 14, "stam": 16, "m": 0.45, "n": 7, "el": "blitz", "desc": "Sieben Schnitte, jeder mit einem Funken."},
	"rootsword": {"name": "Wurzelgriff", "art": "pull", "mp": 18, "stam": 18, "m": 1.6, "col": Color(0.45, 0.75, 0.3), "desc": "Wurzeln reißen die Feinde heran, dann trifft die Klinge."},
	"sundagger": {"name": "Strahlenstich", "art": "crescent", "mp": 12, "stam": 12, "m": 1.0, "col": Color(1.0, 0.9, 0.5), "el": "feuer", "n": 5, "desc": "Fünf Lichtnadeln im Fächer."},
	"riftblade": {"name": "Rissschnitt", "art": "line", "mp": 20, "stam": 20, "m": 1.8, "strike": "lightning", "el": "blitz", "desc": "Der Himmel reißt entlang deiner Klinge auf."},
	"riftkatana": {"name": "Donnerzug", "art": "dash", "mp": 18, "stam": 16, "m": 2.6, "el": "blitz", "desc": "Ein Schritt schneller als der Donner."},
	# Schwere Waffen
	"greatsword": {"name": "Kreisschlag", "art": "spin", "mp": 10, "stam": 28, "m": 1.8, "desc": "Ein voller Kreis mit der ganzen Klinge."},
	"claymore": {"name": "Sonnenschwur", "art": "crescent", "mp": 16, "stam": 24, "m": 1.9, "col": Color(1.0, 0.8, 0.4), "n": 1, "desc": "Ein breiter Schnitt, der weiterfliegt."},
	"greataxe": {"name": "Schafott", "art": "leap", "mp": 10, "stam": 30, "m": 2.4, "wave": 5.0, "desc": "Der Sprung, nach dem niemand mehr steht."},
	"scythe": {"name": "Seelenernte", "art": "pull", "mp": 20, "stam": 20, "m": 1.7, "col": Color(0.6, 0.45, 1.0), "desc": "Zieht die Seelen heran und mäht sie."},
	"ashbrand": {"name": "Aschenspur", "art": "line", "mp": 20, "stam": 26, "m": 1.6, "strike": "fire", "desc": "Flammen laufen vor der Klinge her."},
	"bonemaul": {"name": "Beinhaus", "art": "quake", "mp": 14, "stam": 30, "m": 1.7, "wave": 8.0, "col": Color(0.85, 0.82, 0.7), "desc": "Ein Schlag, der die Toten unter dir weckt."},
	"thunderhammer": {"name": "Gewitterschlag", "art": "storm", "mp": 24, "stam": 26, "m": 1.3, "n": 5, "el": "blitz", "desc": "Blitze suchen die nächsten Feinde."},
	"treeclub": {"name": "Waldbeben", "art": "quake", "mp": 14, "stam": 30, "m": 1.9, "wave": 7.0, "col": Color(0.45, 0.7, 0.25), "desc": "Der Boden bäumt sich auf."},
	"sunmaul": {"name": "Zenit", "art": "nova", "mp": 26, "stam": 26, "m": 1.9, "strike": "sun", "el": "feuer", "desc": "Die Mittagssonne schlägt rings um dich ein."},
	"riftaxe": {"name": "Weltenspalter", "art": "leap", "mp": 20, "stam": 32, "m": 2.6, "wave": 9.0, "el": "blitz", "desc": "Der Sprung reißt einen Ring aus Blitzen auf."},
	# Lanzen und Stäbe
	"stormspear": {"name": "Sturmstoß", "art": "dash", "mp": 16, "stam": 22, "m": 2.2, "el": "blitz", "dt": "stich", "desc": "Ein langer Stoß, von Blitzen getragen."},
	"sunlance": {"name": "Morgenlanze", "art": "throw", "mp": 20, "stam": 22, "m": 1.9, "el": "feuer", "desc": "Du schleuderst die Lanze; sie kehrt als Licht zurück."},
	"bellstaff": {"name": "Totenglocke", "art": "nova", "mp": 20, "stam": 14, "m": 1.3, "strike": "bell", "desc": "Glocken fallen im Kreis um dich."},
	"starstaff": {"name": "Sternenschwarm", "art": "stars", "mp": 24, "stam": 10, "m": 0.7, "n": 6, "col": Color(0.6, 0.65, 1.0), "el": "seele", "desc": "Sechs Sterne suchen sich selbst ihr Ziel."},
	"lanternstaff": {"name": "Erntefeuer", "art": "cone", "mp": 22, "stam": 12, "m": 1.3, "strike": "fire", "el": "feuer", "desc": "Die Laterne speit Feuer in einem breiten Fächer."},
	"stormscepter": {"name": "Wetterleuchten", "art": "storm", "mp": 28, "stam": 10, "m": 1.1, "n": 8, "el": "blitz", "desc": "Acht Blitze, wohin du blickst."},
	"antlerstaff": {"name": "Hain der Ruhe", "art": "heal", "mp": 28, "stam": 10, "m": 1.0, "el": "seele", "desc": "Sporen heilen dich und vergiften, wer zu nah steht."},
	"sunstaff": {"name": "Krone aus Licht", "art": "stars", "mp": 30, "stam": 10, "m": 0.8, "n": 9, "col": Color(1.0, 0.85, 0.4), "el": "feuer", "desc": "Neun Lichter lösen sich vom Stab."},
	"riftstaff": {"name": "Auge des Sturms", "art": "storm", "mp": 34, "stam": 12, "m": 1.3, "n": 12, "el": "blitz", "desc": "Der ganze Sturm gehorcht dir für einen Atemzug."},
}

static func of(wid: String) -> Dictionary:
	return LIST.get(wid, {})

static func perform(p) -> bool:
	var wid: String = G.S.weapon
	var a: Dictionary = of(wid)
	if a.is_empty():
		return false
	if p.mp < a.mp or p.stamina <= 0:
		G.main.hud.flash_mp()
		A.play("error_004", -6)
		return false
	p.mp -= a.mp
	p.use_stam(a.stam)
	p._face_input_or_target()
	p.combo = 0
	var w: Dictionary = G.weapon_type()
	if a.has("el"):
		w["el"] = a.el
		w["elp"] = 0.6
	if a.has("dt"):
		w["dt"] = a.dt
	var el: String = w.get("el", "")
	var col: Color = a.get("col", Dmg.color_of(el) if el != "" else Color(1.0, 0.9, 0.7))
	var power: float = G.attack_power() * a.m
	var great: bool = G.WEAPONS[wid].moves == "great"
	var base: = {"dmg": 0.0, "reach": G.WEAPONS[wid].reach + 0.3, "arc": 100.0, "poise": 55.0, "kind": "skill", "trail_col": col, "lunge": 0.0}
	base.merge(w)
	G.main.hud.effect(p, a.name, col)
	A.at("magic-2", p.global_position, -4, 1.2)
	Fx.burst(G.main.fx_root, p.global_position + Vector3(0, 1.1, 0), col, 24, 3.0, 0.07, 0.4)
	match a.art:
		"dash":
			p.iframes = 0.35
			Fx.afterimage(G.main.fx_root, p.rig, col)
			_go(p, base, {"an": "Sword_Dash", "hit": [0.18, 0.46], "wind": 0.9, "swing": 1.1, "rs": 1.3, "dmg": power, "arc": 60.0, "lunge": 8.0, "lunge_t": [0.12, 0.44]})
		"spin":
			_go(p, base, {"an": "Sword_Regular_Combo", "hit": [0.66, 1.0], "wind": 1.4, "swing": 1.1, "rs": 1.4, "end": 1.9, "dmg": power, "arc": 180.0, "poise": 80.0, "lunge": 1.5, "lunge_t": [0.2, 0.8]})
			Fx.pulse(G.main.fx_root, p.global_position + Vector3(0, 1.0, 0), base.reach, col, 0.6)
		"flurry":
			_go(p, base, {"an": "Sword_Regular_Combo", "hit": [0.3, 1.1], "wind": 1.8, "swing": 1.5, "rs": 1.6, "end": 1.7, "lunge": 2.2, "lunge_t": [0.1, 0.9]})
			for i in int(a.n):
				_later(p, 0.14 + i * 0.09, func():
					_arc_hit(p, power, base.reach, 90.0, 9.0, w)
					var at: Vector3 = p.global_position + p.forward() * 1.6 + Vector3(randf_range(-0.4, 0.4), 1.1 + randf_range(-0.3, 0.3), 0)
					Fx.burst(G.main.fx_root, at, col, 10, 5.0, 0.05, 0.2)
					A.at("knifeSlice", p.global_position, -4, 1.2 + i * 0.08))
		"leap", "quake":
			var leap: bool = a.art == "leap"
			p.iframes = 0.25
			_go(p, base, {"an": "Sword_GroundPound", "hit": [0.25, 0.42], "wind": 0.6 if leap else 0.45, "swing": 0.9, "rs": 1.2, "dmg": power, "arc": 140.0, "poise": 110.0,
				"lunge": 5.5 if leap else 0.8, "lunge_t": [0.02, 0.3], "wave": a.wave, "wave_dmg": power * 0.75, "wave_col": col})
			if a.art == "quake":
				_later(p, 0.75, func():
					Fx.shockwave(G.main.fx_root, p.global_position, a.wave * 1.2, power * 0.5, p, col, 11.0, {"el": w.get("el", ""), "elp": w.get("elp", 0.0)})
					A.at("impactMining_000", p.global_position, 4, 0.6))
		"crescent":
			_swing_anim(p, base, great)
			_later(p, 0.3, func():
				var n: int = a.get("n", 1)
				var from: Vector3 = p.global_position + Vector3(0, 1.15, 0) + p.forward() * 0.9
				var aim: Vector3 = _aim(p, from)
				for i in n:
					var ang: float = 0.0 if n == 1 else lerp(-0.4, 0.4, float(i) / (n - 1))
					var o: = {"dmg": power * (1.0 if n == 1 else 0.6), "poise": 40.0 if n == 1 else 16.0, "owner": p, "color": col, "size": 0.75 if n == 1 else 0.36, "stretch": 0.18, "pierce": true}
					o.merge(w)
					Fx.projectile(G.main.fx_root, from, aim.rotated(Vector3.UP, ang) * 20.0, o)
				A.at("knifeSlice2", p.global_position, 2, 0.8))
		"throw":
			_swing_anim(p, base, great)
			_later(p, 0.32, func():
				var from: Vector3 = p.global_position + Vector3(0, 1.2, 0) + p.forward() * 0.9
				var tg = p.current_target()
				var o: = {"dmg": power, "poise": 45.0, "owner": p, "color": col, "size": 0.55, "stretch": 2.5, "pierce": true, "home": tg, "homing": 1.6}
				o.merge(w)
				Fx.projectile(G.main.fx_root, from, _aim(p, from) * 24.0, o)
				A.at("whoosh-3", p.global_position, 3, 0.8))
		"cone":
			_cast_anim(p)
			var fwd: Vector3 = p.forward()
			var start: Vector3 = p.global_position
			for k in range(1, 4):
				var n: int = k + 2
				for i in n:
					var ang: float = lerp(-0.6, 0.6, float(i) / (n - 1))
					Fx.strike(G.main.fx_root, start + fwd.rotated(Vector3.UP, ang) * (k * 2.2), 1.15, 0.25 + k * 0.14, power, p, a.strike)
		"line":
			_swing_anim(p, base, great)
			var fwd: Vector3 = p.forward()
			var start: Vector3 = p.global_position
			for k in range(1, 8):
				Fx.strike(G.main.fx_root, start + fwd * (k * 1.8), 1.25, 0.22 + k * 0.08, power, p, a.strike)
		"nova":
			_cast_anim(p)
			var start: Vector3 = p.global_position
			for i in 7:
				var ang: float = i * TAU / 7
				Fx.strike(G.main.fx_root, start + Vector3(cos(ang), 0, sin(ang)) * 3.0, 1.7, 0.45, power, p, a.strike)
			for i in 11:
				var ang: float = i * TAU / 11 + 0.3
				Fx.strike(G.main.fx_root, start + Vector3(cos(ang), 0, sin(ang)) * 5.6, 1.7, 0.75, power * 0.7, p, a.strike)
		"storm":
			_cast_anim(p)
			var targets: Array = _nearest(p, 16.0)
			for i in int(a.n):
				_later(p, 0.2 + i * 0.11, func():
					var at: Vector3 = p.global_position + p.forward() * randf_range(3.0, 10.0) + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
					if i < targets.size() * 2 and targets.size() > 0:
						var t = targets[i % targets.size()]
						if is_instance_valid(t) and not t.dead:
							at = t.global_position
					Fx.strike(G.main.fx_root, at, 1.4, 0.22, power * 0.55, p, "lightning"))
		"stars":
			_cast_anim(p)
			var targets: Array = _nearest(p, 22.0)
			for i in int(a.n):
				_later(p, 0.25 + i * 0.09, func():
					var ang: float = i * TAU / a.n
					var from: Vector3 = p.global_position + Vector3(cos(ang) * 1.2, 2.2 + sin(ang * 2.0) * 0.4, sin(ang) * 1.2)
					var tg = null
					if targets.size() > 0 and is_instance_valid(targets[i % targets.size()]):
						tg = targets[i % targets.size()]
					var o: = {"dmg": power, "poise": 14.0, "owner": p, "color": col, "size": 0.2, "home": tg, "homing": 5.0}
					o.merge(w)
					Fx.projectile(G.main.fx_root, from, p.forward().rotated(Vector3.UP, sin(ang) * 0.6) * 15.0 + Vector3(0, 1.0 if tg else -1.0, 0), o))
		"heal":
			_cast_anim(p)
			p.hp = min(p.max_hp, p.hp + p.max_hp * 0.22)
			Fx.burst(G.main.fx_root, p.global_position + Vector3(0, 1.0, 0), Color(0.6, 1.0, 0.55), 70, 3.0, 0.1, 1.0, true, 1.5)
			for i in 6:
				var ang: float = i * TAU / 6
				Fx.strike(G.main.fx_root, p.global_position + Vector3(cos(ang), 0, sin(ang)) * 2.8, 2.0, 0.5, power, p, "mist")
		"pull":
			for t in _nearest(p, 9.0):
				var d: Vector3 = p.global_position - t.global_position
				d.y = 0
				if not t.is_in_group("boss") and not t.d.get("miniboss", false):
					t.push = d.normalized() * clampf((d.length() - 1.6) * 5.5, 0.0, 24.0)
					if Net.active and t.netp:
						Net.sync.pull(t, t.push)
				Fx.bolt(G.main.fx_root, p.global_position + Vector3(0, 1.0, 0), t.global_position + Vector3(0, 1.0, 0), col)
			Fx.pulse(G.main.fx_root, p.global_position + Vector3(0, 0.2, 0), 9.0, col, 0.5)
			_go(p, base, {"an": "Sword_Regular_Combo", "hit": [0.66, 1.0], "wind": 1.0, "swing": 1.1, "rs": 1.4, "end": 1.9, "dmg": power, "arc": 180.0, "poise": 70.0})
		"blink":
			var tg = p.current_target()
			if tg == null:
				for c in _nearest(p, 9.0):
					if p.forward().dot(c.global_position - p.global_position) > 0.0:
						tg = c
						break
			Fx.afterimage(G.main.fx_root, p.rig, col)
			if tg:
				var behind: Vector3 = tg.global_position - tg.forward() * (tg.radius + 1.0)
				var q: = PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 1, 0), behind + Vector3(0, 1, 0), 1)
				if not p.get_world_3d().direct_space_state.intersect_ray(q):
					p.global_position = behind
				p.face_now(tg.global_position - p.global_position)
			else:
				p.move_and_collide(p.forward() * 3.5)
			p.iframes = 0.4
			_go(p, base, {"an": "Sword_UpperCut", "hit": [0.14, 0.38], "wind": 0.8, "swing": 1.1, "rs": 1.4, "dmg": power * G.WEAPONS[wid].get("crit", 1.0), "arc": 110.0})
	return true

static func _go(p, base: Dictionary, extra: Dictionary):
	var atk: = base.duplicate()
	atk.merge(extra, true)
	p.start_attack(atk, 0.08)

static func _swing_anim(p, base: Dictionary, great: bool):
	_go(p, base, {"an": "Sword_Heavy_A" if great else "Sword_Regular_B", "hit": [0.36, 0.56] if great else [0.18, 0.33], "wind": 1.1 if great else 0.75, "swing": 1.0, "rs": 1.4})

static func _cast_anim(p):
	p.set_state("art")
	p.rig.restart("Spell_Double_Enter", 0.12, 1.3)

# Zeitversetzt, aber nur solange die Spielfigur noch lebt
static func _later(p, t: float, f: Callable):
	var tw: Tween = p.create_tween()
	tw.tween_interval(t)
	tw.tween_callback(func():
		if not p.dead:
			f.call())

static func _aim(p, from: Vector3) -> Vector3:
	var tg = p.current_target()
	if tg:
		return (tg.global_position + Vector3(0, tg.height * 0.55, 0) - from).normalized()
	return p.forward()

static func _nearest(p, reach: float) -> Array:
	var l: Array = p.get_tree().get_nodes_in_group("enemy").filter(func(e): return not e.dead and e.aggro and e.global_position.distance_to(p.global_position) < reach)
	l.sort_custom(func(a, b): return a.global_position.distance_squared_to(p.global_position) < b.global_position.distance_squared_to(p.global_position))
	return l

static func _arc_hit(p, dmg: float, reach: float, arc: float, poise: float, info: Dictionary):
	for t in p.get_tree().get_nodes_in_group("enemy"):
		if not t.dead and p.in_arc(t, reach, arc):
			var o: = info.duplicate()
			o["kind"] = "skill"
			t.receive_hit(p, dmg, poise, false, o)
