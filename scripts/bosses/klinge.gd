# Ren: klein, blitzschnell, wehrt ab wie in einem Duell und kontert
extends "res://scripts/bosses/kit.gd"

const RED = Color(0.95, 0.3, 0.25)
const PALE = Color(0.8, 0.9, 1.0)
var deflect_cd: = 0.0
var streak: = 0

func stats() -> Dictionary:
	return {"hp": 2750.0, "poise": 110.0, "walk": 3.0, "run": 8.0, "aggr": 0.3, "scale": 0.94, "radius": 0.38, "height": 1.7, "female": false,
		"outfit": ["chest_leather", "belt_leather", "skirt_long", "arm_upper_cloth", "sleeve_robe", "vambrace_dark", "glove_leather", "greave_leather", "boot_leather"],
		"override": {"cloth": "black"}, "body": "leather_dark", "weapon": "", "run_an": "Sprint"}

func ready(b):
	BM.weapon(b.rig, "ren_katana", 1.05)
	b.attach("Head", "ren_hat", Vector3(0, 0.15, 0.0), 1.0, Vector3(0.12, 0, 0))
	b.attach("spine_03", "ren_scarf", Vector3(0, 0.17, -0.02))
	b.attach("pelvis", "ren_saya", Vector3(0.17, 0.05, -0.02))

func attacks(_b) -> Array:
	var f = {"lunge": 2.6, "arc": 100.0, "poise": 30.0, "trail_col": PALE}
	var q = func(mv, w, dmg, x = {}): return m(mv, w, dmg, 2.6, f.merged(x, true))
	return [
		combo([q.call("A", 0.62, 110.0), q.call("B", 0.85, 110.0), q.call("C", 1.1, 170.0)]).merged({"range": [0.0, 3.8], "w": 2.0}, true),
		# verzoegerter Schnitt
		q.call("UP", 0.3, 190.0, {"hold": 0.6, "hold_at": 0.08, "range": [0.0, 3.4]}),
		# Iaido: Scheide, Stille, Schnitt
		m("DASH", 0.55, 280.0, 3.0, {"hold": 0.75, "hold_at": 0.16, "lunge": 11.0, "lunge_t": [0.22, 0.45], "range": [4.0, 14.0], "arc": 45.0, "swing": 1.6, "w": 2.0, "track": 7.0, "snd": "knifeSlice", "trail_col": Color.WHITE}),
		combo([q.call("B", 0.95, 95.0), q.call("A", 1.0, 95.0), q.call("B", 1.1, 95.0), q.call("HB", 0.7, 160.0, {"arc": 180.0})], 1.0).merged({"range": [0.0, 3.4], "cooldown": 7.0}, true),
		# Schrittschatten: seitlich, dann Stich
		q.call("DASH", 0.5, 150.0, {"tp": "side", "range": [2.0, 9.0], "cooldown": 6.0, "lunge": 3.5}),
		# Feger: nicht parierbar
		red(q.call("HC", 0.55, 230.0, {"arc": 180.0, "hold": 0.45, "hold_at": 0.3, "range": [0.0, 3.4], "cooldown": 9.0, "reach": 3.0})),
		# Kreuzgang: drei Schnitte aus drei Richtungen, jeder mit eigenem Takt
		combo([q.call("DASH", 0.45, 120.0, {"tp": "side", "lunge": 5.0}), q.call("DASH", 0.75, 120.0, {"tp": "back", "lunge": 5.0}), q.call("DASH", 0.4, 180.0, {"tp": "side", "lunge": 6.0})], 1.0).merged({"range": [3.0, 14.0], "cooldown": 9.0, "w": 1.6, "say": "Zähl mit."}, true),
		cast("kunai", {"range": [4.0, 16.0], "cooldown": 6.0, "lunge": -4.0, "lunge_t": [0.1, 0.9], "wind": 1.5, "swing": 1.5, "rs": 1.6}, "FLIP"),
		cast("airslash", {"range": [5.0, 24.0], "cooldown": 7.0, "wind": 0.7, "p": [1, 2], "snd": "knifeSlice2"}, "HB"),
		red(m("POUND", 0.35, 260.0, 2.8, {"leap": 4.0, "arc": 180.0, "range": [4.0, 16.0], "cooldown": 9.0, "p": [2], "w": 1.6, "fxn": "cross"})),
		cast("phantoms", {"p": [2], "cooldown": 12.0, "w": 1.8, "say": "Wo bin ich?", "snd": "magic-2"}),
		# Tanz der Herbstblaetter
		red(cast("dance", {"p": [2], "cooldown": 24.0, "w": 6.0, "hold": 3.9, "hold_at": 0.3, "wind": 0.35, "say": "Tausend Herbstblätter.", "snd": "drawKnife1", "range": [0.0, 20.0]})),
		q.call("A", 0.55, 100.0, {"range": [0.0, 0.0], "counter": true}),
		# Gewittertanz: er schwebt, ein Blitz trifft ihn, er gibt ihn nach unten weiter
		red(cast("tempest", {"p": [2], "cooldown": 30.0, "w": 6.0, "hold": 4.0, "hold_at": 0.3, "wind": 0.3, "say": "Der Himmel zieht mit mir.", "snd": "thunder-1", "range": [0.0, 30.0], "ward": true})),
	]

func fx(b, a: Dictionary):
	match a.fxn:
		"kunai":
			b.fan(3, 0.18, 22.0, 80.0, PALE, {"size": 0.1, "stretch": 5.0}, 1.2)
		"airslash":
			b.fan(1, 0.0, 16.0, 150.0, PALE, {"size": 0.7, "stretch": 0.15}, 1.0)
		"cross":
			var fwd = b.forward()
			for d2 in [0.8, -0.8, 2.35, -2.35]:
				b.line(b.global_position, fwd.rotated(Vector3.UP, d2), 5, 1.4, 0.8, 0.5, 0.05, 150.0, "slash")
		"phantoms":
			for i in 4:
				var ang = randf() * TAU
				var from = b.ppos() + Vector3(cos(ang), 0, sin(ang)) * 6.0
				b.later(i * 0.5, func():
					var to = (b.ppos() - from).normalized()
					Fx.burst(G.main.fx_root, from + Vector3(0, 1, 0), PALE, 30, 2.0, 0.1, 0.5, true, 0.0)
					b.line(from, to, 8, 1.3, 0.9, 0.55, 0.04, 140.0, "slash"))
		"tempest":
			pass # laeuft ueber ward_start, solange er auflaedt
		"dance":
			# drei Sturmboeen aus Schnitten, dann der letzte Schnitt
			for burst in 3:
				b.later(burst * 1.05, func():
					var c = b.ppos()
					var ang = randf() * TAU
					b.blink(c + Vector3(cos(ang), 0, sin(ang)) * 3.2, PALE)
					b.strike_at(c, 3.4 - burst * 0.4, 0.6, 90.0, "slash")
					for k in 5:
						b.later(0.6 + k * 0.08, func():
							b.strike_at(c + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6)), 1.8, 0.05, 55.0, "slash")
							Fx.afterimage(G.main.fx_root, b.rig, PALE)
							b.global_position = b.clamp_arena(c + Vector3(cos(ang + k * 2.4), 0, sin(ang + k * 2.4)) * 2.2)
							b.face_now(c - b.global_position)
							b.rig.restart("Sword_Regular_A" if k % 2 == 0 else "Sword_Regular_B", 0.02, 2.5)
							A.at("knifeSlice", c, 0, 1.3 + k * 0.1)))
			b.later(3.5, func():
				var c = b.ppos()
				b.blink(c + b.player.forward() * 4.0, RED)
				b.line(b.global_position, (c - b.global_position).normalized(), 7, 1.4, 1.2, 0.6, 0.02, 220.0, "slash"))

const BOLT: = Color(0.7, 0.85, 1.0)

func ward_start(b, node: Node3D):
	var c: Vector3 = b.center()
	b.blink(c, PALE)
	b.lift_to(3.4, 0.8)
	var l: = OmniLight3D.new()
	l.light_color = BOLT
	l.light_energy = 5.0
	l.omni_range = 11.0
	l.position.y = 4.4
	node.add_child(l)
	# Blitz aus dem Himmel in den Schwebenden, dann kleine Blitze in den Boden
	for i in 5:
		b.later(0.75 + i * 0.62, func():
			if not b.guarded:
				return
			var body: Vector3 = b.global_position + Vector3(0, b.ward_lift + 1.1, 0)
			Fx.bolt(G.main.fx_root, body + Vector3(randf_range(-2, 2), 30.0, randf_range(-2, 2)), body, BOLT)
			Fx.burst(G.main.fx_root, body, BOLT, 60, 9.0, 0.07, 0.4)
			A.at("thunder-1", body, 4, 1.1 + i * 0.06)
			G.main.cam_rig.shake(0.25)
			var targets: = [b.ppos(0.25)]
			for k in 4:
				var a: float = k * TAU / 4 + i * 0.6
				targets.append(c + Vector3(cos(a), 0, sin(a)) * (3.0 + i * 1.9))
			for t in targets:
				b.strike_at(t, 1.5, 0.85, 175.0, "lightning")
				Fx.bolt(G.main.fx_root, body, t + Vector3(0, 0.1, 0), Color(0.55, 0.7, 1.0)))

# Abwehr wie im Schwertduell: Spielerangriff wird zurueckgeschlagen, dann Konter
func intercept(b, from, inf: Dictionary) -> bool:
	if from != b.player or inf.get("projectile", false) or deflect_cd > 0.0 or streak >= 2:
		streak = 0
		return false
	if not b.state in ["chase", "strafe", "hit", "guard"]:
		return false
	var dir = b.player.global_position - b.global_position
	dir.y = 0
	if b.forward().dot(dir.normalized()) < 0.2 or randf() > (0.55 if b.phase == 1 else 0.68):
		return false
	streak += 1
	deflect_cd = 0.7
	do_deflect(b)
	return true

func do_deflect(b):
	var p = b.player
	var dir = (p.global_position - b.global_position).normalized()
	var pos = b.global_position + Vector3(0, 1.2, 0) + dir * 0.7
	A.at("impactMetal_heavy_000", pos, 5, 1.6)
	A.at("impactMetal_light_001", pos, 3, 1.2)
	Fx.burst(G.main.fx_root, pos, Color(1.0, 0.75, 0.35), 45, 8.0, 0.06, 0.4)
	b.rig.restart("Sword_Block", 0.02, 1.4)
	if p.has_method("deflected_by"):
		p.deflected_by(b)
	else:
		p.set_state("stagger")
		p.rig.restart("Idle_Shield_Break", 0.05, 1.4)
		p.st = 0.4
		p.push = dir * 5.0
	b.cd = 9.0
	b.set_state("chase")
	b.later(0.18, func():
		if b.state in ["chase", "strafe"] and not b.pending:
			var c = b.d.attacks.filter(func(a): return a.get("counter", false))[0]
			b.do_attack(c))

# Sichtbarer Koerper: beim Vollmodell das Modell selbst, sonst der Grundmann unter der Ruestung
func koerper(b) -> MeshInstance3D:
	if not b.rig.pieces.is_empty():
		return b.rig.pieces[0]
	return b.rig.body

func look(b):
	if not Lib.ist_modell("klinge"):
		b.hide_pieces(["chest_leather", "sleeve_robe", "arm_upper_cloth"])
	for n in b.attach_nodes.slice(0, 1):
		n.queue_free() # der Hut faellt
	b.attach_nodes = b.attach_nodes.slice(1)
	b.d["float"] = 0.12
	BM.weapon(b.rig, "ren_katana_spirit", 1.3)
	koerper(b).material_override = Lib.emat("ren_spirit", Color(0.45, 0.62, 0.9), 1.3)
	b.attach("hand_l", "ren_katana_spirit", Vector3.ZERO, 1.0, Vector3(0, 0, PI / 2))
	var ring = BM.mesh("ren_blades")
	ring.position.y = 1.1
	b.aura.add_child(ring)
	var tw = ring.create_tween().set_loops()
	tw.tween_property(ring, "rotation:y", TAU, 2.4).from(0.0)
	b.glow(PALE, 2.5, 7.0, 1.3, 40, 0.9, 0.05)
	var leaves = Fx.particles(Color(0.9, 0.3, 0.12, 0.9), 60, 0.075, 2.5, false, "leaf.png")
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	leaves.emission_sphere_radius = 3.0
	leaves.gravity = Vector3(0.6, -0.5, 0)
	leaves.position.y = 2.0
	b.aura.add_child(leaves)
	b.theme("clouds")

func tick(b, delta):
	deflect_cd -= delta
