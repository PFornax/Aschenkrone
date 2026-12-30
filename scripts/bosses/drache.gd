# Der Schattendrache: Wächter der Schattenkluft. Er bleibt auf seinem Platz, dreht sich
# aber um seine Körpermitte zum Spieler. Seine Trefferform liegt entlang des langen
# Körpers (vom Schweif bis zum Rachen), damit man ihn überall sinnvoll treffen kann.
# Phase 1: Klauen, Biss, Schweif, Atem, Flügelschlag, Sturm und Brüllen.
# Phase 2 (ab 55 % Leben): Der Sturm bricht los, dazu Schattenlanzen-Regen, Schattennova
# und der Sturzflug aus der Luft.
extends "res://scripts/bosses/kit.gd"

const BOLT = Color(0.55, 0.7, 1.0)
const SHADE = Color(0.42, 0.3, 0.95)
const VOID = Color(0.24, 0.17, 0.58)

# Der Bossplatz liegt jetzt auf der Körpermitte des Drachen (nicht mehr am Schweif).
# Trefferform in Boss-Koordinaten: [Abstand nach vorn, Radius].
const KOERPER = [[-9.5, 1.6], [-6.5, 2.0], [-3.0, 2.4], [0.5, 2.7], [4.0, 2.5], [7.5, 2.0], [10.3, 1.7]]
const KOPF = 10.0
const KOPF_H = 4.2
const RUMPF = 0.0
const SCHWEIF = -9.0
# Alter Abstand Modelursprung -> Schweif. Der Boss wird beim Start um diesen Betrag
# nach vorn geschoben, damit das Modell an derselben Stelle bleibt.
const MITTE = 12.0
const WURZEL = Vector3(0, 0, 14.9 - 12.0)

var red_node: Node3D = null
var red_ring: MeshInstance3D = null
var flug_q: Vector3 = Vector3.ZERO
var flug_von: Vector3 = Vector3.ZERO
var flug_aktiv: = false
var flug_hoehe: = 15.0

func stats() -> Dictionary:
	return {"hp": 3800.0, "poise": 300.0, "sight": 90.0, "walk": 0.0, "run": 0.0, "aggr": 0.75, "scale": 1.0, "radius": 2.6, "height": 5.0,
		"dragon": true, "model_offset": WURZEL, "turn": 1.9, "idle": "Drache_Lauern", "walk_an": "Drache_Lauern", "run_an": "Drache_Lauern", "death_an": "Drache_Tod", "body": "stone_dark", "dodge": 0.0}

# Der Boss steht auf der Koerpermitte; das Modell bleibt an der alten Stelle.
func ready(b):
	var f: Vector3 = b.forward()
	b.global_position += Vector3(f.x, 0, f.z) * MITTE
	b.home = b.global_position
	b.home_yaw = b.yaw
	if b.rig and "lock_root" in b.rig:
		b.rig.lock_root = true

# Angriffe mit gerichtetem Kopf nur starten, wenn der Drache ungefaehr zum Spieler sieht.
# Sonst dreht er sich erst in Ruhe zu ihm, statt sich beim Angriff zu verdrehen.
func erlaubt(b, a: Dictionary) -> bool:
	var to: Vector3 = b.player.global_position - b.global_position
	to.y = 0
	if to.length() < 2.0:
		return true
	var ang: float = rad_to_deg(b.forward().angle_to(to.normalized()))
	match String(a.get("an", "")):
		"Drache_Schattenklaue", "Drache_Klaue_Zweihieb", "Drache_Biss", "Drache_Schattenatem", "Drache_Atemfeger":
			return ang <= 60.0
		"Drache_Schweifhieb":
			return ang >= 70.0
	return true

# Start eines Angriffs: Flugangriffe richten ihren Startpunkt aus.
func start_attack(b, a: Dictionary):
	flug_aktiv = false
	var clip: String = String(a.get("an", ""))
	if clip == "Drache_Abheben":
		b.rig.position.y = 0.0
	elif clip == "Drache_Sturzflug_Einschlag":
		flug_von = b.global_position
		flug_q = b.clamp_arena(b.ppos(0.1), MITTE)
		flug_aktiv = true
		b.rig.position.y = maxf(b.rig.position.y, flug_hoehe)
	elif clip == "Drache_Landen":
		b.rig.position.y = 0.0

# Angriff, der auf einem Clip des Drachen läuft. hit = [Beginn, Ende] in Sekunden des Clips.
# part = Körperteil, an dem der Treffer geprüft wird: "head" (Rachen), "body", "tail".
func an(clip: String, hit: Array, x: = {}) -> Dictionary:
	var a = EnemyData.H(clip, hit, {"wind": 1.0, "swing": 1.0, "rs": 1.0, "dmg": 0.0, "reach": 4.0, "arc": 140.0, "poise": 40.0, "range": [0.0, 40.0], "track": 1.8, "trail": false, "p": [1, 2], "part": "head"})
	a.merge(x, true)
	return a

func attacks(_b) -> Array:
	# Klauenhieb: roter, unparierbarer Nahkampfangriff am Kopf
	var claw = red(an("Drache_Schattenklaue", [0.5, 0.95], {"wind": 1.15, "dmg": 230.0, "reach": 9.0, "arc": 140.0, "cooldown": 4.5, "w": 2.4, "snd": "roar-3"}))
	# Doppelklauenhieb: erster Hieb direkt, zweiter Hieb versetzt
	var zweihieb = red(an("Drache_Klaue_Zweihieb", [1.0, 1.45], {"dmg": 200.0, "reach": 9.0, "arc": 140.0, "cooldown": 8.0, "w": 2.0, "fxn": "zweihieb", "snd": "roar-3"}))
	# Biss: kurzer, harter Zuschnappen mit dem Rachen
	var biss = red(an("Drache_Biss", [0.98, 1.22], {"dmg": 290.0, "reach": 7.5, "arc": 70.0, "poise": 70.0, "cooldown": 6.5, "w": 1.9, "snd": "roar-3"}))
	# Schweifhieb: fegt rund um den Körper, nicht parierbar
	var schweif = red(an("Drache_Schweifhieb", [1.15, 1.65], {"dmg": 210.0, "reach": 13.0, "arc": 360.0, "part": "tail", "poise": 60.0, "cooldown": 7.0, "w": 1.7, "snd": "roar-3"}))
	# Schattenatem: dunkle Feuerkugeln aus dem Rachen
	var breath = an("Drache_Schattenatem", [0.55, 1.75], {"wind": 0.9, "dmg": 0.0, "cooldown": 6.0, "w": 2.2, "fxn": "atem", "snd": "magic-5"})
	# Atemfeger: der Atem schwenkt in einem breiten Fächer über den Kampfplatz
	var feger = red(an("Drache_Atemfeger", [1.05, 2.55], {"dmg": 0.0, "cooldown": 11.0, "w": 1.7, "fxn": "feger", "snd": "magic-5"}))
	# Flügelschlag: Windstoß und Blitzfächer nach vorn
	var schlag = red(an("Drache_Fluegelschlag", [0.95, 1.3], {"dmg": 160.0, "reach": 14.0, "arc": 360.0, "part": "body", "poise": 70.0, "cooldown": 8.0, "w": 1.6, "fxn": "windstoss", "snd": "whoosh-3"}))
	# Aufladen: Blitzregen
	var storm = red(an("Drache_Aufladen", [2.3, 4.0], {"dmg": 0.0, "range": [0.0, 40.0], "cooldown": 15.0, "w": 1.4, "fxn": "sturm", "snd": "thunder-1"}))
	# Donnerbrüllen: Schockwelle und Blitzkreis
	var roar = red(an("Drache_Finale", [0.45, 1.5], {"dmg": 0.0, "range": [0.0, 40.0], "cooldown": 14.0, "w": 1.4, "fxn": "kreis", "snd": "roar-5"}))
	# Phase 2: Schattenregen: Ruf in den Himmel, Schatten regnen herab
	var regen = red(an("Drache_Schattenregen", [1.05, 2.45], {"dmg": 0.0, "cooldown": 12.0, "w": 1.8, "p": [2], "fxn": "regen", "snd": "thunder-1"}))
	# Phase 2: Sturzflug: er hebt ab, stürzt aus dem Himmel herab und landet krachend
	var landen = an("Drache_Landen", [0.05, 0.5], {"dmg": 0.0, "range": [0.0, 40.0], "reach": 100.0, "rs": 0.9, "p": [2], "part": "body", "flug": true})
	var einschlag = red(an("Drache_Sturzflug_Einschlag", [1.95, 2.3], {"dmg": 0.0, "range": [0.0, 40.0], "reach": 100.0, "cooldown": 14.0, "w": 2.4, "p": [2], "fxn": "einschlag", "snd": "whoosh-3", "next": landen, "nextp": 1.0, "chain_delay": 1.7, "flug": true}))
	var abheben = red(an("Drache_Abheben", [0.55, 0.8], {"dmg": 0.0, "range": [0.0, 40.0], "reach": 100.0, "cooldown": 14.0, "w": 2.4, "p": [2], "fxn": "abheben", "snd": "roar-5", "next": einschlag, "nextp": 1.0, "chain_delay": 0.45, "flug": true}))
	# Phase 2: Schattennova: lädt auf, ist dabei unangreifbar, dann bricht die Dunkelheit los
	var nova = red(an("Drache_Schattennova", [1.65, 2.7], {"wind": 0.9, "swing": 0.9, "rs": 0.9, "hold": 1.9, "hold_at": 1.65, "dmg": 0.0, "range": [0.0, 40.0], "cooldown": 28.0, "w": 6.0, "p": [2], "ward": true, "say": "Die Schatten schreien!", "snd": "roar-5", "fxn": "nova"}))
	return [claw, zweihieb, biss, schweif, breath, feger, schlag, storm, roar, regen, abheben, nova]

# ---------------------------------------------------------------- Koerperteile und Trefferform

# Anvisierbare Teile wie in den Souls-Spielen: Kopf, linkes Bein, rechtes Bein.
# Die Punkte sitzen auf den echten Knochen des Modells.
const PART_NAMEN: = ["Kopf", "Linkes Bein", "Rechtes Bein"]
const PART_KNOCHEN: = [["head"], ["thigh.L", "shin.L", "foot.L"], ["thigh.R", "shin.R", "foot.R"]]

func _knochen(b, n: String) -> Vector3:
	if b.rig and b.rig.has_method("body_point"):
		return b.rig.body_point(n)
	return koerper_punkt(b, RUMPF) + Vector3(0, 2.0, 0)

func part_point(b, i: int) -> Vector3:
	var knochen: Array = PART_KNOCHEN[clampi(i, 0, PART_KNOCHEN.size() - 1)]
	if knochen.size() == 1:
		return _knochen(b, knochen[0]) + Vector3(0, -0.4, 0)
	return _knochen(b, knochen[1])

func lock_point(b) -> Vector3:
	return part_point(b, b.part)

func switch_part(b, dir: int):
	b.part = posmod(b.part + dir, PART_KNOCHEN.size())

# Beim Anvisieren den naechsten Teil zum Spieler waehlen
func reset_part(b):
	var best: = 0
	var bd: = 1e9
	for i in PART_KNOCHEN.size():
		# Koop: der eigene Spieler zielt, nicht das Ziel des Drachen
		var d: float = part_point(b, i).distance_to(G.main.player.global_position)
		if d < bd:
			bd = d
			best = i
	b.part = best

func schlag_kugeln(b) -> Array:
	var out: Array = []
	# Kopf mit Kiefer
	out.append([_knochen(b, "head"), 1.5])
	out.append([_knochen(b, "jaw"), 1.0])
	# Beine (Oberschenkel, Schienbein, Fuss)
	for seite in ["L", "R"]:
		out.append([_knochen(b, "thigh." + seite), 1.2])
		out.append([_knochen(b, "shin." + seite), 0.95])
		out.append([_knochen(b, "foot." + seite), 0.95])
	# Rumpf und Schweif, damit auch Treffer an der Seite zaehlen
	out.append([_knochen(b, "body"), 1.6])
	for i in range(2, 13, 2):
		out.append([_knochen(b, "tail%d" % i), 0.9])
	return out

# Die Kamera geht beim Drachen weiter zurueck, damit der ganze Koerper ins Bild passt
func cam_dist() -> float:
	return 6.5

func koerper_punkt(b, fw: float) -> Vector3:
	return b.global_position + b.forward() * fw

# Der Spieler trifft, wenn seine Waffe einen der Koerperteile wirklich erreicht.
# Die Kugeln sitzen auf den Knochen (Kopf, Beine, Rumpf, Schweif), nicht mehr auf einem
# grossen, unsichtbaren Volumen.
func target_arc(b, from, reach: float, arc: float) -> bool:
	var fwd: Vector3 = from.forward()
	var pos: Vector3 = from.global_position
	for s in schlag_kugeln(b):
		var c: Vector3 = s[0]
		var d: Vector3 = c - pos
		if absf(d.y) > 5.0:
			continue
		d.y = 0
		if d.length() < 0.05:
			return true
		var dist: float = d.length() - s[1]
		if dist > reach:
			continue
		if dist < 0.35 or fwd.dot(d.normalized()) >= cos(deg_to_rad(arc)):
			return true
	return false

# Der Drache trifft mit seinen Angriffen an dem Körperteil, das der Angriff nutzt.
func in_arc(b, t, reach: float, arc: float) -> bool:
	var a: Dictionary = b.atk
	var part: String = a.get("part", "head")
	var fw: float = KOPF if part == "head" else (RUMPF if part == "body" else SCHWEIF)
	var c: Vector3 = koerper_punkt(b, fw)
	var d: Vector3 = t.global_position - c
	if abs(d.y) > 8.0:
		return false
	d.y = 0
	var dist: float = d.length() - t.radius
	if dist > reach:
		return false
	if arc >= 359.0 or dist < 0.35:
		return true
	return b.forward().dot(d.normalized()) >= cos(deg_to_rad(arc))

# Alle Koerperkugeln fuer das Herausdruecken des Spielers
func body_spheres(b) -> Array:
	var out: Array = []
	for s in KOERPER:
		out.append([koerper_punkt(b, s[0]), s[1]])
	return out

# Der Spieler wird aus dem Körper des Drachen herausgeschoben, statt durch ihn zu laufen.
func push_spheres(b, pos: Vector3) -> Array:
	var best_d: float = 1e9
	var best_c: Vector3 = Vector3.ZERO
	var best_r: float = 0.0
	for s in KOERPER:
		var c: Vector3 = koerper_punkt(b, s[0])
		var d: Vector3 = pos - c
		d.y = 0
		var gap: float = d.length() - s[1]
		if gap < best_d:
			best_d = gap
			best_c = c
			best_r = s[1]
	return [best_c, best_r]

# ---------------------------------------------------------------- Rote Warnung am Kopf

func start_red(b):
	end_red(b)
	red_node = Node3D.new()
	G.main.fx_root.add_child(red_node)
	var fwd: Vector3 = b.forward()
	var c: Vector3 = koerper_punkt(b, RUMPF)
	red_node.global_position = Vector3(c.x, b.global_position.y, c.z)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.05, 0.02)
	l.light_energy = 8.0
	l.omni_range = 22.0
	l.position = Vector3(0, 5.0, 0) - fwd * (RUMPF - KOPF) # am Kopf
	red_node.add_child(l)
	red_ring = Fx.rune_ring(red_node, red_node.global_position + Vector3(0, 0.08, 0), 8.5, Color(1.0, 0.08, 0.03, 0.8), 0.22)
	var p = Fx.particles(Color(1.0, 0.06, 0.03, 0.9), 60, 0.14, 0.7, true, "spark.png")
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 3.0
	p.position = Vector3(0, 4.0, 0) - fwd * (RUMPF - KOPF)
	red_node.add_child(p)

func end_red(_b):
	if red_node and is_instance_valid(red_node):
		red_node.queue_free()
	red_node = null
	red_ring = null

func _red_pos(b):
	if red_node and is_instance_valid(red_node):
		var c: Vector3 = koerper_punkt(b, RUMPF)
		red_node.global_position = Vector3(c.x, b.global_position.y, c.z)

# ---------------------------------------------------------------- Effekte

func maul(b) -> Vector3:
	return b.global_position + b.forward() * (KOPF + 0.8) + Vector3(0, KOPF_H - 0.2, 0)

func kopf_mitte(b) -> Vector3:
	return b.global_position + b.forward() * (KOPF - 1.0) + Vector3(0, KOPF_H, 0)

func _atem_kugeln(b, n: int, spread: float, speed: float, dmg: float, size: float):
	var from: Vector3 = maul(b)
	var dir: Vector3 = (b.player.global_position + Vector3(0, 1.0, 0) - from).normalized()
	for i in n:
		var a: float = 0.0 if n == 1 else lerp(-spread, spread, float(i) / (n - 1))
		b.orb(from, dir.rotated(Vector3.UP, a) * speed, dmg, SHADE, {"size": size, "explode": 1.5, "poise": 22.0})

func _atem_wolke(b, col: Color, n: int = 40, speed: float = 8.0, size: float = 0.22, life: float = 0.9):
	Fx.burst(G.main.fx_root, maul(b), col, n, speed, size, life, true, -1.0)

func fx(b, a: Dictionary):
	match a.fxn:
		"atem":
			# Phase 2: breiterer Fächer und ein zweiter Schwall
			var n: int = 9 if b.phase == 1 else 13
			_atem_kugeln(b, n, 0.32 if b.phase == 1 else 0.42, 15.0, 105.0, 0.36)
			_atem_wolke(b, Color(0.42, 0.32, 0.95, 0.85), 34, 9.0, 0.24)
			if b.phase >= 2:
				b.later(0.55, func():
					if b.rig.visible:
						_atem_kugeln(b, 11, 0.46, 17.0, 100.0, 0.34)
						_atem_wolke(b, Color(0.3, 0.22, 0.85, 0.8), 26, 9.0, 0.2))
		"zweihieb":
			# Der zweite Klauenhieb des Clips trifft versetzt
			_atem_wolke(b, Color(0.5, 0.42, 1.0, 0.5), 14, 5.0, 0.16, 0.35)
			b.later(1.05, func():
				if b.state == "attack" and b.rig.visible:
					b.strike_at(b.ppos(0.15), 4.6, 0.3, 190.0, "slash")
					Fx.burst(G.main.fx_root, b.ppos(0.1) + Vector3(0, 1.0, 0), Color(0.55, 0.45, 1.0), 40, 9.0, 0.12, 0.35, true, 1.0))
			A.at("whoosh-2", kopf_mitte(b), 2, 0.8)
		"feger":
			var from: Vector3 = b.ground(b.global_position + b.forward() * 6.0)
			# Fünf Strahlen von links nach rechts: der Atem fegt über den Kampfplatz
			for i in 6:
				b.later(0.24 * i, func():
					var ang: float = deg_to_rad(-36.0 + 14.4 * i)
					var dir: Vector3 = b.forward().rotated(Vector3.UP, ang)
					b.line(from, dir, 15, 2.2, 2.1, 0.45, 0.025, 120.0, "lightning")
					_atem_wolke(b, Color(0.42, 0.32, 0.95, 0.7), 16, 7.0, 0.2, 0.6))
			A.at("magic-5", maul(b), 3, 0.7)
		"windstoss":
			var c: Vector3 = b.ground(b.global_position + b.forward() * RUMPF)
			b.shockw(c, 20.0, 160.0, BOLT, 18.0)
			Fx.burst(G.main.fx_root, kopf_mitte(b), Color(0.6, 0.72, 1.0, 0.85), 90, 18.0, 0.2, 0.6, true, 0.0)
			A.at("whoosh-3", c, 4, 0.7)
			b.later(0.06, func():
				for i in 3:
					var dir: Vector3 = b.forward().rotated(Vector3.UP, deg_to_rad(-24.0 + 24.0 * i))
					b.line(c, dir, 8, 2.4, 2.0, 0.35, 0.03, 120.0, "lightning"))
			var off: Vector3 = b.player.global_position - c
			off.y = 0
			if off.length() < 22.0 and not b.player.dead:
				b.player.push = off.normalized() * 16.0
		"sturm":
			b.follow(6, 0.32, 0.45, 2.2, 0.85, 170.0, "lightning", 0.1)
			b.rain(9 if b.phase == 1 else 12, 10.0, 0.3, 2.2, 0.95, 150.0, "lightning", 4)
			Fx.bolt(G.main.fx_root, kopf_mitte(b) + Vector3(0, 26, 0), kopf_mitte(b), BOLT)
			A.at("thunder-1", kopf_mitte(b), 5, 0.7)
		"kreis":
			var c: Vector3 = b.ground(b.global_position + b.forward() * RUMPF)
			b.shockw(c, 26.0, 130.0, BOLT, 13.0)
			Fx.burst(G.main.fx_root, kopf_mitte(b), Color(0.6, 0.75, 1.0, 0.85), 70, 16.0, 0.2, 0.7, true, 0.0)
			b.later(0.7, func():
				var p = b.ppos()
				b.strike_at(p, 2.8, 0.95, 200.0, "lightning")
				b.ring(p, 8, 5.0, 2.0, 1.15, 160.0, "lightning", randf() * TAU))
			if b.phase >= 2:
				b.later(1.3, func():
					var p = b.ppos(0.2)
					b.strike_at(p, 3.4, 0.9, 210.0, "lightning")
					b.ring(p, 10, 6.5, 2.0, 1.0, 150.0, "lightning", randf() * TAU))
		"regen":
			# Schatten lanzen regnen herab, dazwischen zucken Ringe aus dem Boden
			var c: Vector3 = b.center()
			b.rain(15, 15.0, 0.17, 2.5, 1.05, 220.0, "lightning", 3)
			for w in 3:
				b.later(0.55 * w, func():
					b.ring(c, 12, 7.0 + w * 5.5, 2.0, 1.1, 190.0, "lightning", w * 0.3)
					A.at("thunder-1", c, 4, 0.8 + w * 0.1))
		"abheben":
			A.at("roar-5", kopf_mitte(b), 4, 0.8)
			Fx.burst(G.main.fx_root, kopf_mitte(b) + Vector3(0, 2, 0), Color(0.5, 0.6, 1.0), 80, 14.0, 0.2, 0.8, true, 2.0)
			Fx.burst(G.main.fx_root, b.global_position + Vector3(0, 0.3, 0), Color(0.45, 0.4, 0.75, 0.8), 90, 12.0, 0.4, 1.2, false, -3.0)
			b.shockw(b.global_position, 16.0, 0.0, BOLT, 16.0)
		"einschlag":
			_einschlag(b)
		"nova":
			_nova(b)

func _einschlag(b):
	# Der Sturzflug ist waehrend der Vorbereitung sichtbar vom Abhebeort zum Ziel geflogen
	# (tick). Hier kommt nur noch der Einschlag am Zielort.
	flug_aktiv = false
	b.rig.position.y = 0.0
	b.global_position = flug_q
	b.strike_at(flug_q, 11.0, 0.2, 380.0, "meteor")
	A.at("whoosh-3", flug_q, 4, 0.6)
	b.later(0.18, func():
		if b.player.dead:
			return
		var q: Vector3 = flug_q
		Fx.burst(G.main.fx_root, q + Vector3(0, 1.5, 0), Color(0.55, 0.65, 1.0), 200, 24.0, 0.28, 1.0, true, 1.0)
		Fx.burst(G.main.fx_root, q + Vector3(0, 0.4, 0), Color(0.6, 0.62, 0.72, 0.85), 70, 7.0, 0.45, 1.6, false, -6.0)
		b.shockw(q, 22.0, 220.0, BOLT, 16.0)
		b.ring(q, 10, 9.0, 2.3, 0.85, 210.0, "lightning", randf() * TAU)
		G.main.cam_rig.shake(0.85)
		A.at("thunder-1", q, 8, 0.55)
		A.at("impactMining_000", q, 6, 0.6)
		Fx.bolt(G.main.fx_root, kopf_mitte(b) + Vector3(0, 30, 0), kopf_mitte(b), BOLT))

func _nova(b):
	var c: Vector3 = b.ground(b.global_position + b.forward() * RUMPF)
	Fx.burst(G.main.fx_root, c + Vector3(0, 2.5, 0), Color(0.45, 0.35, 0.95), 240, 26.0, 0.3, 1.2, true, 0.6)
	Fx.burst(G.main.fx_root, c + Vector3(0, 3.0, 0), Color(0.55, 0.7, 1.0), 120, 18.0, 0.16, 0.9, true, 0.0)
	Fx.bolt(G.main.fx_root, c + Vector3(0, 34, 0), c + Vector3(0, 2, 0), BOLT)
	b.shockw(c, 34.0, 260.0, BOLT, 17.0)
	G.main.cam_rig.shake(0.85)
	A.at("thunder-1", c, 9, 0.5)
	A.at("roar-5", kopf_mitte(b), 4, 0.85)
	var off: Vector3 = b.player.global_position - c
	off.y = 0
	if off.length() < 30.0 and not b.player.dead:
		b.player.push = off.normalized() * 22.0
	for i in 3:
		b.later(0.3 + i * 0.62, func():
			b.ring(c, 14, 8.0 + i * 5.0, 2.4, 0.95, 240.0, "lightning", i * 0.45)
			A.at("thunder-1", c, 4, 0.7 + i * 0.1))
	b.later(1.9, func():
		Fx.burst(G.main.fx_root, c + Vector3(0, 4.0, 0), Color(0.6, 0.72, 1.0), 220, 30.0, 0.3, 1.4, true, 2.0))

# Waehrend der Schattennova sammelt sich die Dunkelheit in einem Ring am Boden
func ward_start(b, node: Node3D):
	var c: Vector3 = b.global_position + b.forward() * RUMPF
	Fx.rune_ring(node, Vector3(c.x, b.global_position.y + 0.08, c.z), 9.0, Color(0.5, 0.4, 1.0, 0.85), 0.35)
	Fx.rune_ring(node, Vector3(c.x, b.global_position.y + 0.1, c.z), 4.5, Color(0.6, 0.75, 1.0, 0.8), 0.2)
	var l = OmniLight3D.new()
	l.light_color = SHADE
	l.light_energy = 4.0
	l.omni_range = 26.0
	l.position = Vector3(0, 5.0, 0)
	node.add_child(l)
	A.at("magic-5", c, 3, 0.6)
	Fx.burst(G.main.fx_root, Vector3(c.x, b.global_position.y + 1.0, c.z), Color(0.42, 0.32, 0.95, 0.8), 80, 9.0, 0.2, 1.0, true, 6.0)

# ---------------------------------------------------------------- Phase 2 und laufende Effekte

func look(b):
	# Phase 2: die Augen und Adern des Drachen flammen auf, der Sturm tobt
	b.glow(BOLT, 2.8, 16.0, 4.0, 70, 3.2, 0.09)
	Fx.particles(Color(0.5, 0.42, 1.0, 0.85), 40, 0.07, 2.4, true, "spark.png")
	A.play("roar-5", 2, 0.65)
	G.main.cam_rig.shake(0.6)

func tick(b, delta):
	_red_pos(b)
	# Flugangriffe: Abheben steigt an Ort und Stelle auf, der Sturzflug fliegt sichtbar
	# in einem Bogen zum Ziel und landet dort (kein Versetzen auf einen Schlag).
	if b.state == "attack" and b.atk.get("flug", false):
		var clip: String = String(b.atk.get("an", ""))
		if clip == "Drache_Abheben":
			if b.aphase >= 1:
				b.rig.position.y = move_toward(b.rig.position.y, flug_hoehe, delta * (flug_hoehe / 0.7))
		elif clip == "Drache_Sturzflug_Einschlag" and b.aphase == 0:
			var h = b.atk.get("hit", [1.95, 2.3])
			var f: float = clampf(b.at / maxf(0.1, h[0]), 0.0, 1.0)
			var fx: float = smoothstep(0.0, 0.72, f)
			var p: Vector3 = flug_von.lerp(flug_q, fx)
			p.y = flug_q.y
			b.global_position = p
			b.rig.position.y = flug_hoehe * (1.0 - smoothstep(0.38, 1.0, f))
			var ziel: Vector3 = (flug_q - p) if p.distance_to(flug_q) > 1.5 else (b.player.global_position - p)
			b.face_dir(ziel, 3.2, delta)
	if b.phase >= 2 and not b.transitioning and b.active:
		b.storm_t -= delta
		if b.storm_t <= 0.0:
			b.storm_t = randf_range(2.4, 3.6)
			# Blitze schlagen um den Spieler und den Drachen selbst ein
			b.strike_at(b.ppos(0.4), 2.0, 0.95, 130.0, "lightning")
			var p: Vector3 = b.center() + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14))
			b.strike_at(p, 2.2, 1.25, 130.0, "lightning")
			if randf() < 0.5:
				Fx.bolt(G.main.fx_root, kopf_mitte(b) + Vector3(randf_range(-4, 4), 30, randf_range(-4, 4)), kopf_mitte(b), BOLT)
				A.at("thunder-1", kopf_mitte(b), -6, 0.8)
