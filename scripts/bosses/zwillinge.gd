# Kaspar (Schild und Hammer) und Melchior (fliegende Doppelklingen). Faellt einer, nimmt der andere seine Kraft.
extends "res://scripts/bosses/kit.gd"

const STAR = Color(0.6, 0.65, 1.0)
const BRASS = Color(1.0, 0.75, 0.3)
const EACH: = 2400.0

# ---------- Taktik des Doppelbosses: meist abwechselnd, manchmal beide, selten gemeinsam ----------
var holder: Boss = null
var turn_t: = 0.0
var turn_done: = 0
var turn_len: = 2
var was_attacking: = false
var rest_t: = 0.0
var both_t: = 0.0
var turns: = 0
var next_both: = 3
var combo_cd: = 12.0
var combo_on: = false
var combo_i: = 0

func stats(kind: = "kaspar") -> Dictionary:
	if kind == "melchior":
		return {"hp": EACH, "poise": 90.0, "walk": 3.0, "run": 7.0, "aggr": 0.55, "scale": 1.15, "radius": 0.45, "height": 2.1, "float": 0.5,
			"outfit": ["helm_hood", "chest_robe", "belt_leather", "arm_upper_cloth", "vambrace_leather", "glove_leather", "greave_leather", "boot_leather"],
			"override": {"cloth": "cloth_blue"}, "body": "leather_dark", "model": "melchior", "weapon": "", "idle": "Sword_Idle", "walk_an": "Walk_Fwd", "run_an": "Sprint"}
	return {"hp": EACH * 2.0, "poise": 210.0, "walk": 1.7, "run": 3.9, "aggr": 0.9, "scale": 1.75, "radius": 0.95, "height": 3.25,
		"outfit": ["helm_great", "chest_plate", "belt_king", "skirt_long", "pauldron_boss", "arm_upper_plate", "vambrace_plate", "couter_plate", "gauntlet_plate", "cuisse_plate", "knee_plate", "greave_plate", "boot_plate"],
		"override": {"steel": "bronze", "cloth": "cloth_blue"}, "body": "chain", "model": "kaspar", "weapon": "", "idle": "Sword_Idle", "walk_an": "Walk_Fwd", "run_an": "Jog_Fwd"}

func arm(b, k: String):
	for n in b.attach_nodes:
		if is_instance_valid(n):
			n.queue_free()
	b.attach_nodes.clear()
	if k == "kaspar":
		BM.weapon(b.rig, "kaspar_hammer", 0.95)
		b.attach("lowerarm_l", "kaspar_shield", Vector3(0.12, 0, 0.14), 0.75)
	else:
		BM.weapon(b.rig, "melchior_blade", 1.15)
		b.attach_nodes.append(BM.offhand(b.rig, "melchior_blade", 1.15))
		b.attach("spine_03", "astro_wings", Vector3(0, 0.1, -0.15), 0.85)

func ready(b):
	if b.kind == "":
		b.kind = "kaspar"
	arm(b, b.kind)
	if b.is_partner:
		return
	b.life = EACH
	var p = Boss.new()
	p.is_partner = true
	p.main_boss = b
	p.kind = "melchior"
	p.id = "zwillinge"
	p.type = "zwillinge"
	p.kit = get_script().new()
	p.phases = 1
	p.d = {"runes": 0, "sight": 60.0, "parry_resist": 1}
	p.d.merge(stats("melchior"), true)
	p.d["name"] = "Melchior"
	p.d["attacks"] = attacks_for("melchior")
	p.life = EACH
	p.position = b.position + Vector3(3.5, 0, 0).rotated(Vector3.UP, b.yaw)
	p.yaw = b.yaw
	b.partner = p
	b.get_parent().add_child.call_deferred(p)

func attacks(b) -> Array:
	return attacks_for("kaspar" if b.kind != "melchior" else "melchior")

func attacks_for(k: String) -> Array:
	var kas = [
		m("HA", 0.38, 260.0, 3.8, {"hold": 0.6, "hold_at": 0.26, "shock": [5.0, 120.0], "range": [0.0, 4.6], "w": 1.5}),
		combo([m("HB", 0.38, 200.0, 3.8, {"arc": 140.0}), m("C", 0.75, 230.0, 3.8, {"arc": 140.0})]).merged({"range": [0.0, 4.6], "w": 1.4}, true),
		m("BASH", 0.16, 150.0, 2.8, {"hold": 0.45, "hold_at": 0.05, "poise": 80.0, "lunge": 2.5, "trail": false, "range": [0.0, 3.2]}),
		red(m("DASH", 0.3, 290.0, 3.0, {"hold": 0.5, "hold_at": 0.17, "lunge": 12.0, "lunge_t": [0.2, 0.45], "range": [5.0, 16.0], "arc": 60.0, "cooldown": 8.0, "trail": false, "track": 4.0})),
		m("POUND", 0.26, 300.0, 3.6, {"leap": 4.0, "arc": 180.0, "shock": [9.0, 150.0], "range": [4.0, 20.0], "cooldown": 7.0}),
		cast("constel", {"range": [3.0, 30.0], "cooldown": 9.0, "w": 1.4, "snd": "magic-3"}),
	]
	var mel = [
		combo([m("A", 0.55, 100.0, 2.8), m("B", 0.8, 100.0, 2.8), m("A", 0.85, 100.0, 2.8), m("HB", 0.6, 140.0, 3.0)], 1.0).merged({"range": [0.0, 4.0], "w": 2.0}, true),
		m("DASH", 0.45, 170.0, 2.9, {"hold": 0.45, "hold_at": 0.17, "lunge": 12.0, "lunge_t": [0.2, 0.45], "range": [5.0, 16.0], "arc": 40.0, "w": 1.8}),
		m("POUND", 0.3, 180.0, 3.0, {"leap": 6.0, "arc": 180.0, "range": [4.0, 18.0], "cooldown": 6.0, "shock": [5.0, 90.0]}),
		cast("stars", {"range": [5.0, 30.0], "cooldown": 5.0, "w": 1.6, "snd": "magic-2"}, "SHOOT"),
		red(m("HC", 0.45, 220.0, 3.2, {"arc": 180.0, "hold": 0.5, "hold_at": 0.3, "range": [0.0, 3.6], "cooldown": 10.0})),
		cast("swoop", {"range": [0.0, 30.0], "cooldown": 13.0, "hold": 1.8, "hold_at": 0.3, "say": "Der Himmel sieht dich.", "snd": "magic-4"}),
	]
	if k == "melchior":
		return mel
	# Phase 2: der Ueberlebende kaempft mit beidem
	var both: Array = []
	for a in kas:
		both.append(a)
	for a in mel:
		var c = a.duplicate()
		c.p = [2]
		both.append(c)
	both.append(red(cast("starfall", {"p": [2], "cooldown": 26.0, "w": 6.0, "hold": 3.6, "hold_at": 0.3, "wind": 0.3, "say": "Für uns beide: STERNENFALL!", "snd": "roar-5"})))
	return both

func fx(b, a: Dictionary):
	match a.fxn:
		"constel":
			# Sternbild: Punkte, dann die Linien dazwischen
			var pts = [b.ppos()]
			for i in 4:
				pts.append(b.clamp_arena(b.center() + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))))
			for i in pts.size():
				b.strike_at(pts[i], 1.8, 0.9, 180.0, "star")
			for i in pts.size() - 1:
				for k in range(1, 6):
					b.strike_at(pts[i].lerp(pts[i + 1], k / 6.0), 0.9, 1.4 + i * 0.25, 160.0, "star")
		"stars":
			for w in 2:
				b.later(w * 0.35, func(): b.fan(4 + w, 0.4, 14.0, 80.0, STAR, {"size": 0.22}, 2.0))
		"swoop":
			for i in 3:
				b.later(i * 0.55, func():
					var side = b.ppos() + Vector3(7, 0, 0).rotated(Vector3.UP, randf() * TAU)
					b.blink(side, STAR)
					b.line(b.global_position, (b.ppos() - b.global_position).normalized(), 9, 1.6, 1.1, 0.55, 0.04, 150.0, "star"))
		"team_ring":
			var c = b.ppos()
			b.ring(c, 9, 5.0, 1.6, 1.1, 150.0, "star")
			b.later(0.5, func(): b.fan(3, 0.3, 13.0, 80.0, STAR, {"size": 0.22}, 2.0))
		"team_bridge":
			var other: Boss = b.main_boss if b.is_partner else b.partner
			if other == null or not is_instance_valid(other):
				return
			var dir: Vector3 = b.ppos() - b.global_position
			dir.y = 0
			b.line(b.global_position, dir.normalized(), 8, 1.7, 1.2, 0.55, 0.1, 190.0, "star")
			if not b.is_partner:
				b.later(1.6, func(): b.shockw(b.global_position, 14.0, 150.0, BRASS, 11.0))
		"starfall":
			b.rain(24, 12.0, 0.14, 2.2, 1.2, 220.0, "star", 3)
			b.later(2.4, func():
				var q = b.ppos()
				b.strike_at(q, 6.0, 1.4, 380.0, "star")
				b.later(1.4, func():
					b.blink(q, BRASS)
					b.shockw(q, 22.0, 210.0, STAR, 14.0)))

func _duo(main) -> bool:
	return main.phase == 1 and main.partner != null and is_instance_valid(main.partner) and main.life > 0.0 and main.partner.life > 0.0

func waits(b: Boss) -> bool:
	var main: Boss = b.main_boss if b.is_partner else b
	if not _duo(main):
		return false
	if combo_on:
		return true
	var other: Boss = main if b.is_partner else main.partner
	if both_t > 0.0:
		# beide duerfen, aber nie im selben Augenblick beginnen
		return other.state == "attack" and other.st < 0.8
	return rest_t > 0.0 or b != holder or other.state == "attack"

# Wer wartet, haelt Abstand und umkreist den Spieler
func wait_move(b: Boss, delta: float, to: Vector3, dist: float):
	var pref: = 8.0 if b.kind == "melchior" else 6.0
	b.face_dir(to, 6.0, delta)
	b.strafe_t -= delta
	if b.strafe_t <= 0.0:
		b.strafe_t = randf_range(1.2, 2.6)
		b.strafe_dir = 1.0 if randf() < 0.5 else -1.0
	var right = b.forward().cross(Vector3.UP)
	var toward: float = clamp((dist - pref) * 0.6, -1.0, 1.0)
	b.move_vel = right * b.strafe_dir * b.d.walk * 0.7 + b.forward() * toward * b.d.walk * 1.2
	b.state = "strafe"
	if b.get_slide_collision_count() > 1:
		b.strafe_dir *= -1.0
	b.rig.play("Walk_R" if b.strafe_dir > 0 else "Walk_L", 0.25, 1.0)

func tick(b, delta):
	if b.is_partner or not _duo(b):
		both_t = 0.0
		combo_on = false
		return
	var p: Boss = b.partner
	if holder == null or not is_instance_valid(holder):
		holder = b
	rest_t -= delta
	both_t -= delta
	# Abstand zwischen den Bruedern
	var gap: Vector3 = p.global_position - b.global_position
	gap.y = 0
	if gap.length() < b.radius + p.radius and p.state != "attack":
		p.move_and_collide((gap.normalized() if gap.length() > 0.05 else Vector3.RIGHT) * delta * 3.0)
	if combo_on:
		if b.state != "attack" and p.state != "attack":
			combo_on = false
			rest_t = 1.4
			_pass(b)
		return
	combo_cd -= delta
	var free = func(x): return x.state in ["chase", "strafe"]
	if combo_cd <= 0.0 and both_t <= 0.0 and free.call(b) and free.call(p) and not b.player.dead and b.global_position.distance_to(b.player.global_position) < 22.0:
		team_attack(b, combo_i % 3)
		combo_i += 1
		combo_cd = randf_range(17.0, 24.0)
		return
	if both_t > 0.0:
		return
	var attacking: bool = holder.state == "attack"
	if was_attacking and not attacking:
		turn_done += 1
	was_attacking = attacking
	if not attacking:
		turn_t += delta
	if turn_done >= turn_len or turn_t > 4.0 or (holder.state in ["parried", "crit"] and turn_t > 1.0):
		turns += 1
		rest_t = randf_range(0.3, 0.8)
		_pass(b)
		if turns >= next_both:
			turns = 0
			next_both = randi_range(3, 4)
			both_t = randf_range(3.0, 4.5)

func _pass(main: Boss):
	holder = main.partner if holder == main else main
	turn_done = 0
	turn_t = 0.0
	turn_len = randi_range(1, 2)
	was_attacking = false
	holder.cd = min(holder.cd, 0.2)

# Drei gemeinsame Angriffe
func team_attack(b: Boss, which: int):
	var p: Boss = b.partner
	var pl: Player = b.player
	combo_on = true
	var away: Vector3 = pl.global_position - b.global_position
	away.y = 0
	away = away.normalized() if away.length() > 0.5 else b.forward()
	match which:
		0:
			# Zange: Melchior erscheint im Ruecken, beide stuermen nacheinander
			G.main.hud.subtitle("Sternenzange!", 2.0)
			p.blink(pl.global_position + away * 7.0, STAR)
			b.do_attack(m("DASH", 0.3, 230.0, 3.0, {"hold": 0.7, "hold_at": 0.17, "lunge": 11.0, "lunge_t": [0.2, 0.45], "arc": 60.0, "track": 5.0, "trail": true}))
			p.do_attack(m("DASH", 0.4, 150.0, 2.9, {"hold": 1.5, "hold_at": 0.17, "lunge": 11.0, "lunge_t": [0.2, 0.45], "arc": 45.0, "track": 6.0}))
		1:
			# Hammer und Sterne: Kaspar springt, Melchior schliesst den Fluchtweg
			G.main.hud.subtitle("Hammer und Stern!", 2.0)
			p.blink(b.clamp_arena(pl.global_position + away.rotated(Vector3.UP, PI / 2) * 9.0), STAR)
			b.do_attack(m("POUND", 0.24, 260.0, 3.6, {"leap": 4.5, "arc": 180.0, "shock": [8.0, 140.0], "hold": 0.4, "hold_at": 0.1}))
			p.do_attack(cast("team_ring", {"wind": 0.3, "hold": 1.0, "hold_at": 0.3, "snd": "magic-3"}))
		2:
			# Sternenbruecke: beide gegenueber, Sternenketten laufen aufeinander zu
			G.main.hud.subtitle("Die Sternenbrücke!", 2.0)
			p.blink(pl.global_position + away * 8.0, STAR)
			b.do_attack(red(cast("team_bridge", {"wind": 0.3, "hold": 1.0, "hold_at": 0.3, "snd": "magic-4"})))
			p.do_attack(red(cast("team_bridge", {"wind": 0.3, "hold": 1.0, "hold_at": 0.3, "snd": "magic-2"})))

func duo_damage(main, target, dmg: float, from):
	dmg = min(dmg, max(0.0, target.life))
	target.life -= dmg
	main.hp = max(1.0, main.hp - dmg)
	main.shown_dmg += dmg
	target.last_hurt = 0.0
	if target != main:
		target.hp = max(1.0, target.life)
	var at = target.global_position + Vector3(0, target.height * 0.6, 0)
	var dir = (from.global_position - target.global_position).normalized() if from and is_instance_valid(from) else Vector3.ZERO
	Fx.blood(G.main.fx_root, at + dir * target.radius, - dir)
	if target.life <= 0.0 and not main.pending and not main.transitioning:
		main.pending = true
		main.gen += 1
		# der Gefallene geht zu Boden
		target.collision_layer = 0
		target.set_state("crit")
		target.st = -999.0
		target.rig.restart("Death01", 0.1, 0.8)
		if target == main:
			main.set_state("chase")

func look(b):
	combo_on = false
	both_t = 0.0
	var p = b.partner
	var survivor = b.kind
	var left = max(0.0, b.life)
	if b.life <= 0.0 and p and is_instance_valid(p):
		survivor = p.kind
		left = max(0.0, p.life)
		b.global_position = p.global_position
	if p and is_instance_valid(p):
		Fx.bolt(G.main.fx_root, p.global_position + Vector3(0, 12, 0), p.global_position, STAR)
		p.queue_free()
		b.partner = null
	b.kind = survivor
	b.collision_layer = 4
	b.rig.visible = true
	var st = stats(survivor)
	for k in ["outfit", "override", "body", "walk", "run", "walk_an", "run_an"]:
		b.d[k] = st[k]
	b.d["model"] = survivor
	if Lib.ist_modell(survivor):
		b.rig.outfit([survivor], {}, Lib.named(st.body))
	else:
		b.rig.outfit(st.outfit, st.override, Lib.named(st.body))
	if survivor == "melchior":
		b.d["float"] = 0.6
		b.resize(1.5, 0.65, 2.7)
		b.d.aggr = 0.35
	else:
		b.resize(2.0, 1.05, 3.7)
		b.d.aggr = 0.55
	b.max_hp = EACH * 1.35
	b.hp = min(b.max_hp, left + EACH * 0.6)
	b.life = b.hp
	b.poise = b.max_poise
	b.d.name = ("Kaspar" if survivor == "kaspar" else "Melchior") + G.t(", Träger beider Sterne")
	arm(b, survivor)
	# Waffe und Zeichen des Bruders
	if survivor == "kaspar":
		b.attach_nodes.append(BM.offhand(b.rig, "melchior_blade", 1.0))
		b.attach("spine_03", "astro_wings", Vector3(0, 0.1, -0.2), 1.1)
	else:
		BM.weapon(b.rig, "kaspar_hammer", 0.9)
		b.attach("lowerarm_l", "kaspar_shield", Vector3(0.12, 0, 0.14), 0.7)
	b.attach("spine_03", "astro_orrery", Vector3(0, 0.25, -0.35), 1.15)
	b.glow(STAR, 3.0, 11.0, 2.2, 60, 1.6, 0.07)
	b.glow(BRASS, 1.5, 7.0, 1.0)
