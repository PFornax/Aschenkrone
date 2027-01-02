# Isolde: elegante, schnelle Duellantin
extends "res://scripts/bosses/kit.gd"

const ICE = Color(0.55, 0.85, 1.0)

func stats() -> Dictionary:
	return {"hp": 3550.0, "poise": 120.0, "walk": 2.6, "run": 6.4, "aggr": 0.42, "scale": 1.18, "radius": 0.5, "height": 2.15, "female": true,
		"outfit": ["helm_frost", "hair_frost", "chest_plate", "belt_king", "skirt_white", "pauldron_frost", "arm_upper_plate", "vambrace_plate", "couter_plate", "gauntlet_plate", "cuisse_plate", "knee_plate", "greave_plate", "boot_plate", "mantle_white", "cape_white"],
		"override": {"gold": "steel"}, "body": "cloth_blue", "weapon": "w_frostblade", "weapon2": "w_frostblade", "run_an": "Sprint"}

func attacks(_b) -> Array:
	var tp = func(a, k): return a.merged({"tp": k}, true)
	return [
		combo([m("A", 0.5, 140.0, 2.9, {"lunge": 2.0}), m("B", 0.7, 140.0, 2.9), m("C", 0.85, 200.0, 3.0, {"hold": 0.3, "hold_at": 0.42, "lunge": 2.4})]).merged({"range": [0.0, 4.2], "w": 2.2}, true),
		m("DASH", 0.45, 230.0, 2.9, {"hold": 0.28, "hold_at": 0.17, "lunge": 9.0, "lunge_t": [0.2, 0.45], "range": [4.0, 14.0], "arc": 40.0, "w": 1.6, "track": 6.0}),
		m("UP", 0.22, 240.0, 2.9, {"hold": 0.7, "hold_at": 0.08}),
		cast("daggers", {"wind": 1.2, "swing": 1.4, "rs": 1.4, "range": [0.0, 5.0], "cooldown": 6.0, "lunge": -4.5, "lunge_t": [0.1, 0.9]}, "FLIP"),
		m("HB", 0.55, 180.0, 3.2, {"range": [3.0, 20.0], "fxn": "crescent", "w": 1.5, "next": m("HC", 0.8, 180.0, 3.2, {"fxn": "crescent"}), "nextp": 0.6}),
		# Kreuzschritt: verschwindet und taucht hinter dir auf
		combo([tp.call(m("A", 0.42, 130.0, 2.9), "back"), tp.call(m("B", 0.55, 130.0, 2.9), "side"), tp.call(m("C", 0.75, 200.0, 3.0), "back")], 1.0).merged({"range": [0.0, 30.0], "cooldown": 10.0, "w": 2.0, "say": "Tanz mit mir."}, true),
		# Durchbohren: nicht parierbar
		red(m("DASH", 0.34, 330.0, 2.8, {"hold": 0.55, "hold_at": 0.17, "lunge": 10.0, "lunge_t": [0.2, 0.45], "range": [2.0, 9.0], "arc": 30.0, "cooldown": 9.0, "track": 5.0, "trail_col": ICE})),
		# Reigen: erst der aeussere Ring, dann schliesst sich die Mitte
		cast("reigen", {"range": [0.0, 7.0], "p": [1], "cooldown": 8.0, "w": 1.8, "snd": "ice-1"}),
		m("POUND", 0.28, 150.0, 2.8, {"fxn": "spikes", "range": [3.0, 20.0], "p": [2], "cooldown": 6.0, "w": 1.8}),
		red(cast("nova", {"range": [0.0, 8.0], "p": [2], "cooldown": 13.0, "w": 2.0, "say": "Erstarre!", "snd": "ice-3"})),
		cast("lances", {"range": [0.0, 30.0], "p": [2], "cooldown": 8.0, "w": 2.0, "snd": "ice-2"}, "SHOOT"),
		red(cast("bloom", {"hold": 4.2, "hold_at": 0.3, "wind": 0.3, "cooldown": 30.0, "p": [2], "w": 6.0, "say": "Winterblüte.", "snd": "ice-3", "ward": true})),
	]

func fx(b, a: Dictionary):
	match a.fxn:
		"crescent":
			b.fan(3, 0.22, 17.0, 140.0, ICE, {"size": 0.35, "stretch": 0.3, "frost": true})
			A.at("ice-1", b.global_position, 2, 1.2)
		"daggers":
			for w in 2:
				b.later(w * 0.4, func(): b.fan(5, 0.36, 19.0, 90.0, ICE, {"size": 0.14, "stretch": 4.0, "frost": true}, 1.8))
		"spikes":
			for l in [-0.3, 0.0, 0.3]:
				b.line(b.global_position, (b.ppos() - b.global_position).normalized().rotated(Vector3.UP, l), 8, 2.1, 1.3, 0.35, 0.09, 190.0, "ice")
		"reigen":
			var c = b.ppos()
			b.ring(c, 10, 4.2, 1.3, 0.9, 170.0, "ice")
			b.later(0.75, func(): b.strike_at(c, 2.6, 0.8, 200.0, "ice"))
		"nova":
			b.shockw(b.global_position, 7.0, 160.0, ICE, 12.0)
			b.ring(b.global_position, 10, 4.0, 1.5, 1.1, 210.0, "ice")
			b.ring(b.global_position, 16, 8.0, 1.5, 1.7, 210.0, "ice", 0.2)
		"lances":
			# Eislanzen kreisen und stossen nacheinander zu
			for i in 6:
				var ang = i * TAU / 6
				var from = b.global_position + Vector3(cos(ang) * 2.2, 2.8, sin(ang) * 2.2)
				var p = Fx.projectile(G.main.fx_root, from, Vector3(0, 0.02, 0), {"dmg": 100.0, "poise": 14.0, "owner": b, "color": ICE, "size": 0.18, "stretch": 5.0, "frost": true})
				b.later(0.5 + i * 0.28, func():
					if is_instance_valid(p):
						p.vel = (b.player.global_position + Vector3(0, 1.0, 0) - p.global_position).normalized() * 24.0
						p.look_at(p.global_position + p.vel, Vector3.UP, true)
						if Net.active:
							Net.sync.proj_vel(p))
		"bloom":
			# Eisbluete: Blaetter in abwechselnden Sektoren. Sicher ist, wo gerade kein Blatt liegt.
			var c = b.center()
			b.blink(c, ICE)
			b.strike_at(c, 3.2, 1.3, 260.0, "ice")
			for w in 3:
				b.later(0.5 + w * 1.25, func():
					for petal in 4:
						var ang = petal * TAU / 4 + w * TAU / 8
						var dir = Vector3(cos(ang), 0, sin(ang))
						for k in range(1, 5):
							b.strike_at(c + dir * (k * 2.9), 0.7 + k * 0.42, 1.15, 240.0, "ice")
					A.at("ice-3", c, 4, 0.8 + w * 0.15))
			b.later(4.3, func():
				b.shockw(c, 22.0, 220.0, ICE, 14.0)
				Fx.burst(G.main.fx_root, c + Vector3(0, 2, 0), ICE, 200, 16.0, 0.2, 1.4))

# Waehrend der Winterbluete steckt sie in einem Eiskristall, darunter leuchtet der Boden weiss
func ward_start(b, node: Node3D):
	var c: Vector3 = b.global_position
	var ice: = StandardMaterial3D.new()
	ice.albedo_color = Color(0.35, 0.65, 1.0, 0.3)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.cull_mode = BaseMaterial3D.CULL_DISABLED
	ice.roughness = 0.08
	ice.metallic = 0.3
	ice.emission_enabled = true
	ice.emission = Color(0.2, 0.45, 0.8)
	ice.emission_energy_multiplier = 0.25
	var shell: = Lib.prop("kristall_huelle")
	shell.material_override = ice
	node.add_child(shell)
	var crown: = Lib.prop("kristall_kranz", {"ice": ice})
	node.add_child(crown)
	for n in [shell, crown]:
		n.scale = Vector3(1.0, 0.05, 1.0) * b.scl
		n.create_tween().tween_property(n, "scale", Vector3.ONE * b.scl, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var glow: = Fx.ring_plane(node, Fx.ring_mat(Color(0.92, 0.97, 1.0, 0.85), 1, 1.8, 0.88, 0.05), c + Vector3(0, 0.09, 0), 1.0)
	glow.scale = Vector3(4.2, 1.0, 4.2)
	var disc: = MeshInstance3D.new()
	var q: = PlaneMesh.new()
	q.size = Vector2.ONE * 9.0
	var m: = Fx.flat(Color(0.85, 0.93, 1.0, 0.45))
	m.albedo_texture = Lib.tex("soft.png")
	q.material = m
	disc.mesh = q
	disc.position.y = 0.06
	node.add_child(disc)
	var l: = OmniLight3D.new()
	l.light_color = Color(0.9, 0.95, 1.0)
	l.light_energy = 2.0
	l.omni_range = 9.0
	l.position.y = 0.6
	node.add_child(l)
	A.at("impactGlass_heavy_000", c, 4, 0.5)

func look(b):
	b.d["float"] = 0.3
	if Lib.ist_modell("frost"):
		# Vollmodell: Kleid, Haar und Stoffe behalten ihre Textur, darüber liegt ein kalter Eisschein
		if not b.rig.pieces.is_empty():
			b.rig.pieces[0].material_overlay = Fx.flat(Color(0.55, 0.85, 1.0, 0.10))
	else:
		b.hide_pieces(["helm_frost", "mantle_white", "cape_white", "skirt_white"])
		b.rig.body.material_override = Lib.named("ice")
	b.attach("spine_03", "ice_wings", Vector3(0, 0.05, -0.14), 1.15)
	b.attach("Head", "ice_crown", Vector3(0, 0.2, 0.04), 0.95)
	b.glow(ICE, 3.0, 10.0, 1.8, 60, 1.3)
	b.theme("blizzard")
