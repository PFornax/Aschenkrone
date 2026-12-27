# Corvin: springt und wuetet mit dem Grossschwert, in Phase 2 ein brennendes Tier
extends "res://scripts/bosses/kit.gd"

const FIRE = Color(1.0, 0.4, 0.05)
# Teile aus assets/models/corvin.glb (tools/blender/corvin.py)
const GESTALT = ["cv_torso", "cv_pauldron", "cv_arm_l", "cv_arm_r", "cv_waist", "cv_legs", "cv_coat", "cv_mask", "cv_crown"]
const BRAND = ["cv2_head", "cv2_back", "cv2_claws", "cv2_coat"]
# In Phase 2 bricht das hier weg und wird durch BRAND ersetzt
const VERLOREN = ["cv_arm_l", "cv_arm_r", "cv_coat", "cv_mask", "cv_crown"]

func stats() -> Dictionary:
	return {"hp": 4350.0, "poise": 170.0, "walk": 2.7, "run": 6.6, "aggr": 0.38, "scale": 1.45, "radius": 0.65, "height": 2.65,
		"outfit": ["helm_prince", "chest_dark", "belt_king", "pauldron_ash", "cape_tatter", "arm_upper_dark", "vambrace_dark", "couter_dark", "gauntlet_dark", "cuisse_dark", "knee_dark", "greave_dark", "boot_dark"],
		"body": "black", "weapon": "w_ashbrand", "run_an": "Sprint"}

func attacks(_b) -> Array:
	var rise = m("UP", 0.2, 270.0, 3.3, {"hold": 0.65, "hold_at": 0.08, "range": [0.0, 4.0], "p": [1]})
	var claw = func(w, dmg): return m("CLAW", w, dmg, 3.6, {"arc": 120.0, "lunge": 2.6, "poise": 40.0, "trail": false, "p": [2]})
	return [
		combo([m("A", 0.34, 180.0, 3.5, {"hold": 0.22, "hold_at": 0.09}), m("B", 0.65, 180.0, 3.5), m("C", 0.75, 260.0, 3.7, {"hold": 0.4, "hold_at": 0.4})]).merged({"range": [0.0, 4.8], "w": 2.2, "p": [1]}, true),
		rise,
		m("DASH", 0.38, 280.0, 3.5, {"hold": 0.4, "hold_at": 0.17, "lunge": 11.0, "lunge_t": [0.2, 0.45], "range": [5.0, 18.0], "arc": 35.0, "track": 6.0, "p": [1]}),
		m("HA", 0.45, 300.0, 3.6, {"hold": 0.55, "hold_at": 0.26, "shock": [5.0, 120.0], "p": [1]}),
		m("POUND", 0.24, 290.0, 3.5, {"leap": 5.0, "arc": 180.0, "shock": [9.0, 150.0], "range": [5.0, 24.0], "cooldown": 6.0, "w": 2.0, "next": rise, "nextp": 0.5, "p": [1]}),
		red(m("GRAB", 0.34, 360.0, 3.0, {"arc": 55.0, "hold": 0.45, "hold_at": 0.2, "lunge": 3.0, "lunge_t": [0.2, 0.55], "range": [0.0, 3.8], "cooldown": 9.0, "trail": false})),
		# Ungesehen: eine Feuerspur sucht den Spieler, waehrend er schon nachsetzt
		cast("seek", {"p": [1], "range": [3.0, 24.0], "cooldown": 8.0, "w": 1.8, "say": "Sieh her, Vater!", "snd": "roar-1"}),
		# Phase 2: Klauenraserei
		combo([claw.call(0.7, 140.0), claw.call(1.0, 140.0), claw.call(1.1, 150.0), m("GRAB", 0.45, 260.0, 3.6, {"lunge": 3.0, "trail": false})], 1.0).merged({"range": [0.0, 5.0], "w": 2.4, "p": [2]}, true),
		m("POUND", 0.3, 260.0, 3.6, {"leap": 3.5, "arc": 180.0, "fxn": "ring", "range": [3.5, 16.0], "cooldown": 4.0, "w": 2.0, "p": [2], "trail": false, "chain_delay": 0.15, "next": claw.call(0.8, 150.0), "nextp": 0.8}),
		m("DASH", 0.34, 240.0, 3.4, {"lunge": 13.0, "lunge_t": [0.1, 0.45], "range": [6.0, 22.0], "arc": 50.0, "fxn": "trailfire", "w": 2.0, "p": [2], "trail": false, "snd": "roar-3"}),
		cast("erupt", {"cooldown": 11.0, "p": [2], "w": 2.0, "say": "Sieh mich brennen!", "snd": "roar-1"}),
		red(cast("howl", {"cooldown": 9.0, "p": [2], "range": [0.0, 7.0], "snd": "roar-5", "wind": 0.3, "hold": 0.4, "hold_at": 0.3})),
		cast("breath", {"cooldown": 8.0, "p": [2], "range": [3.0, 14.0], "snd": "roar-3", "w": 1.6}, "SHOOT"),
		red(cast("pyre", {"hold": 3.6, "hold_at": 0.3, "wind": 0.3, "cooldown": 28.0, "p": [2], "w": 6.0, "say": "SCHEITERHAUFEN!", "snd": "roar-5"})),
	]

func fx(b, a: Dictionary):
	match a.fxn:
		"seek":
			b.follow(6, 0.32, 0.4, 1.7, 0.7, 170.0, "fire")
		"ring":
			b.ring(b.global_position, 10, 5.0, 1.6, 0.9, 190.0, "fire")
		"trailfire":
			b.line(b.global_position, b.forward(), 7, 1.9, 1.3, 0.8, 0.07, 160.0, "fire")
		"erupt":
			for i in 8:
				b.later(0.3 * i, func():
					var q = b.ppos()
					b.strike_at(q, 2.0, 0.95, 210.0, "fire")
					b.strike_at(q + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)), 2.2, 1.3, 210.0, "fire"))
		"howl":
			b.shockw(b.global_position, 8.0, 180.0, FIRE, 13.0)
			b.strike_at(b.global_position, 4.0, 0.7, 220.0, "fire")
		"breath":
			for i in 14:
				b.later(i * 0.07, func():
					var from = b.global_position + Vector3(0, 1.8, 0) + b.forward() * 1.0
					var dir = b.forward().rotated(Vector3.UP, sin(i * 0.9) * 0.45)
					b.orb(from, dir * 12.0 + Vector3(0, -1.2, 0), 60.0, FIRE, {"el": "feuer", "elp": 1.0}))
		"pyre":
			# Sprung in den Himmel, Absturz als Komet
			b.rig.visible = false
			b.collision_layer = 0
			b.away_t = 3.05
			Fx.burst(G.main.fx_root, b.global_position + Vector3(0, 2, 0), FIRE, 120, 12.0, 0.2, 1.0, true, 14.0)
			b.follow(5, 0.28, 0.0, 1.4, 0.7, 120.0, "fire")
			b.later(1.7, func():
				var q = b.clamp_arena(b.ppos(), 2.0)
				b.global_position = q
				b.strike_at(q, 7.0, 1.3, 420.0, "meteor")
				b.later(1.3, func():
					b.rig.visible = true
					b.collision_layer = 4
					b.rig.restart("Sword_GroundPound", 0.0, 0.7)
					b.shockw(q, 22.0, 220.0, FIRE, 15.0)
					b.ring(q, 12, 10.0, 2.2, 0.8, 200.0, "fire")
					G.main.cam_rig.shake(0.7)
					A.at("thunder-1", q, 8, 0.6)))

# Phase 1: der verkohlte Prinz. Ersetzt die Rüstung aus stats() durch sein eigenes Modell.
func ready(b):
	b.rig.outfit(GESTALT, {}, Lib.named("cv_skin"))
	# Glutflocken, die vom brennenden Mantelsaum aufsteigen
	var p = Fx.particles(Color(1.0, 0.45, 0.08, 0.9), 26, 0.035, 1.6, true, "spark.png")
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.3, 0.08, 0.22)
	p.gravity = Vector3(0, 0.55, 0)
	p.position = Vector3(0, 0.25, -0.15)
	b.rig.add_child(p)

func look(b):
	b.rig.visible = true
	b.collision_layer = 4
	b.hide_pieces(VERLOREN)
	b.rig.set_weapon("")
	for n in BRAND:
		var mi = Lib.armor_piece(n, b.rig.skel)
		if mi:
			b.rig.pieces.append(mi)
	b.rig.body.material_override = Enemy._crack_mat()
	b.resize(1.8, 0.95, 2.9)
	b.d["idle"] = "Zombie_Idle"
	b.d["walk_an"] = "Zombie_Walk_Fwd"
	Fx.fire(b.aura, Vector3(0, 2.7, -0.75), 1.1, FIRE)
	Fx.fire(b.aura, Vector3(0, 0.1, -0.7), 0.55, Color(1.0, 0.25, 0.02), false)
	b.glow(FIRE, 2.2, 9.0, 1.5, 40, 1.3)
	b.theme("inferno")

func tick(b, delta):
	if b.phase == 2:
		b.storm_t -= delta
		if b.storm_t <= 0:
			b.storm_t = randf_range(3.2, 4.4)
			b.strike_at(b.ppos(0.6), 1.8, 1.25, 150.0, "fire")
