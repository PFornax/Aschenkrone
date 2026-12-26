# Vharok: riesig, langsam, Glockenschlaege und Schockwellen
extends "res://scripts/bosses/kit.gd"

const GOLD = Color(1.0, 0.62, 0.22)

func stats() -> Dictionary:
	return {"hp": 2700.0, "poise": 200.0, "walk": 1.6, "run": 3.6, "aggr": 0.85, "scale": 2.0, "radius": 1.1, "height": 3.7,
		"outfit": ["helm_horned", "chest_boss", "belt_dark", "skirt_king", "pauldron_boss", "arm_upper_dark", "vambrace_dark", "couter_dark", "gauntlet_dark", "cuisse_dark", "knee_dark", "greave_dark", "boot_dark", "mantle_big"],
		"body": "chain", "weapon": "w_bellhammer", "weapon_scale": 0.8}

func attacks(_b) -> Array:
	var slam = m("HA", 0.36, 280.0, 4.2, {"hold": 0.7, "hold_at": 0.27, "shock": [5.0, 110.0], "w": 1.5, "range": [0.0, 5.0]})
	var sweep2 = m("C", 0.85, 230.0, 4.2, {"arc": 150.0, "end": 1.3})
	var sweep = m("HB", 0.34, 210.0, 4.2, {"arc": 140.0, "next": sweep2, "nextp": 0.6, "range": [0.0, 5.0], "w": 1.4})
	return [slam, sweep,
		combo([m("HB", 0.45, 200.0, 4.2, {"arc": 140.0}), m("A", 0.5, 200.0, 4.2), m("HA", 0.45, 320.0, 4.4, {"hold": 0.6, "hold_at": 0.26, "shock": [7.0, 140.0]})]).merged({"range": [0.0, 5.0], "cooldown": 8.0, "p": [2]}, true),
		m("DASH", 0.28, 260.0, 3.8, {"lunge": 10.0, "lunge_t": [0.05, 0.45], "range": [6.5, 18.0], "end": 1.1, "track": 3.0, "w": 2.0}),
		# Tritt (nicht parierbar)
		red(m("KICK", 0.55, 150.0, 2.8, {"poise": 90.0, "range": [0.0, 2.8], "trail": false, "cooldown": 6.0})),
		# Stampfbeben: drei Ringe
		red(cast("quake", {"wind": 0.34, "range": [0.0, 9.0], "cooldown": 10.0, "w": 1.6}, "POUND")),
		# Glockenschrei
		cast("cry", {"range": [0.0, 14.0], "cooldown": 11.0, "say": "Die Glocke ruft!", "snd": "bell-2"}),
		# Kettenwurf: Linie aus Glocken
		cast("chain", {"range": [5.0, 30.0], "cooldown": 7.0, "w": 1.8, "wind": 0.34, "hold": 0.3, "hold_at": 0.3}, "HC"),
		m("POUND", 0.24, 300.0, 4.0, {"leap": 5.0, "arc": 180.0, "shock": [10.0, 160.0], "range": [5.0, 24.0], "cooldown": 7.0, "p": [2], "w": 2.0, "chain_delay": 0.4}),
		cast("bells", {"cooldown": 12.0, "p": [2], "w": 2.0, "say": "Hört ihr sie fallen?", "snd": "roar-4"}),
		# Grosser Angriff
		red(cast("toll", {"hold": 3.4, "hold_at": 0.3, "wind": 0.25, "cooldown": 30.0, "p": [2], "w": 6.0, "say": "TOTENGELÄUT!", "snd": "bell-3"})),
	]

func fx(b, a: Dictionary):
	match a.fxn:
		"quake":
			for i in 3:
				b.later(0.55 * i, func():
					b.shockw(b.global_position, 9.0 + i * 3.0, 150.0, GOLD, 11.0)
					A.at("impactMining_000", b.global_position, 4, 0.6))
		"cry":
			b.ring(b.global_position, 6, 4.0, 2.0, 0.9, 190.0, "bell")
			b.later(0.5, func(): b.ring(b.global_position, 10, 8.0, 2.0, 0.9, 190.0, "bell", 0.3))
			b.shockw(b.global_position, 6.0, 90.0, GOLD, 10.0)
		"chain":
			b.line(b.global_position, b.forward(), 7, 2.6, 1.7, 0.5, 0.11, 210.0, "bell")
		"bells":
			b.rain(12, 9.0, 0.28, 2.4, 1.0, 230.0, "bell", 3)
		"toll":
			for i in 5:
				b.later(0.75 * i, func():
					A.at("impactBell_heavy_001", b.global_position, 8, 0.45 + i * 0.04)
					b.shockw(b.global_position, 26.0, 200.0, GOLD, 9.0 + i)
					G.main.cam_rig.shake(0.4)
					b.ring(b.center(), 5, 6.0 + (i % 2) * 4.0, 2.3, 1.1, 220.0, "bell", i * 0.7))
			b.later(4.2, func():
				b.strike_at(b.ppos(), 4.0, 1.2, 320.0, "bell"))

func look(b):
	b.hide_pieces(["mantle_big", "helm_horned", "pauldron_boss"])
	b.scl_to(2.15)
	b.resize(2.15, 1.15, 4.0)
	b.attach("spine_03", "bell_shell", Vector3(0, -0.02, -0.2), 0.95, Vector3(-0.3, 0, 0))
	b.attach("spine_03", "bell_chains", Vector3(0, 0.15, 0.0))
	b.attach("Head", "bell_shell", Vector3(0, 0.06, 0), 0.4, Vector3(0.1, PI, 0))
	b.rig.set_weapon("w_maul", {"iron": Lib.emat("maul_glow", Color(0.9, 0.24, 0.03), 1.1), "darksteel": "iron"}, 1.3)
	b.rig.body.material_override = Enemy._crack_mat()
	Fx.fire(b.aura, Vector3(0, 3.0, -0.8), 2.2, Color(1.0, 0.35, 0.05))
	Fx.fire(b.aura, Vector3(0, 4.2, 0), 1.2, Color(1.0, 0.5, 0.1), false)
	b.glow(Color(1.0, 0.4, 0.1), 3.0, 10.0, 2.5, 40, 1.8)
	b.theme("inferno")
