# Seraphine: schwebende Beschwoererin, in Phase 2 ein vielarmiger Knochenengel
extends "res://scripts/bosses/kit.gd"

const SOUL = Color(0.55, 1.0, 0.75)

func stats() -> Dictionary:
	return {"hp": 3350.0, "poise": 140.0, "walk": 1.8, "run": 4.0, "aggr": 0.7, "scale": 1.55, "radius": 0.6, "height": 2.85, "female": true, "float": 0.3,
		"outfit": ["helm_veil", "chest_robe", "skirt_tatter", "candles_back", "arm_upper_cloth", "sleeve_robe"],
		"override": {"cloth": "black"}, "body": "skin", "weapon": "w_censer", "idle": "Spell_Simple_Idle", "walk_an": "Walk_Formal", "run_an": "Walk_Formal"}

func attacks(_b) -> Array:
	var m2 = m("B", 0.45, 160.0, 3.4, {"arc": 120.0})
	return [
		m("A", 0.32, 160.0, 3.4, {"hold": 0.4, "hold_at": 0.09, "range": [0.0, 4.2], "next": m2, "nextp": 0.7, "w": 1.6}),
		m("DASH", 0.36, 200.0, 3.2, {"hold": 0.4, "hold_at": 0.17, "lunge": 7.0, "lunge_t": [0.2, 0.45], "range": [4.0, 11.0], "arc": 30.0, "track": 5.0}),
		m("HA", 0.4, 240.0, 3.4, {"hold": 0.6, "hold_at": 0.26, "shock": [5.0, 110.0]}),
		# Weihrauch
		cast("censer", {"range": [0.0, 6.0], "cooldown": 9.0, "w": 1.4, "say": "Atme ein, Kind.", "snd": "magic-5"}),
		# Haende aus dem Boden
		cast("grasp", {"range": [3.0, 30.0], "cooldown": 6.0, "w": 2.0, "wind": 0.15, "hold": 0.45, "hold_at": 0.05, "snd": "magic-4"}, "SHOOT"),
		# Seelenfaecher
		cast("souls", {"range": [4.0, 30.0], "cooldown": 5.0, "w": 1.8, "snd": "magic-2"}, "SHOOT"),
		cast("lament", {"range": [3.0, 30.0], "cooldown": 10.0, "snd": "magic-5", "say": "Schlaf. Schlaf."}),
		# Wiegengriff: nicht parierbar
		red(m("GRAB", 0.3, 330.0, 3.4, {"arc": 60.0, "hold": 0.4, "hold_at": 0.2, "lunge": 3.5, "lunge_t": [0.2, 0.55], "range": [0.0, 4.2], "cooldown": 10.0, "trail": false})),
		cast("brood", {"cooldown": 22.0, "p": [2], "w": 2.0, "say": "Steht auf, meine Kinder.", "snd": "roar-2"}),
		red(cast("hundredhands", {"cooldown": 16.0, "p": [2], "w": 2.0, "say": "Hundert Hände halten dich.", "hold": 0.8, "hold_at": 0.3})),
		cast("wings", {"cooldown": 7.0, "p": [2], "w": 2.2, "range": [0.0, 12.0], "snd": "whoosh-3", "wind": 0.4}),
		red(cast("breaths", {"hold": 4.0, "hold_at": 0.3, "wind": 0.25, "cooldown": 32.0, "p": [2], "w": 6.0, "say": "HUNDERT ATEMZÜGE.", "snd": "roar-2", "ward": true})),
		# Arme greifen aus den Lichtern in den Waenden
		cast("wallhands", {"range": [0.0, 30.0], "cooldown": 11.0, "w": 2.2, "say": "Alle meine Kinder greifen nach dir.", "snd": "magic-4"}),
	]

func _soul_ring(b, c: Vector3, n: int, rad: float, off: float):
	for i in n:
		var ang = i * TAU / n + off
		var dir = Vector3(cos(ang), 0, sin(ang))
		var from = c + dir * rad + Vector3(0, 1.0, 0)
		var p = Fx.projectile(G.main.fx_root, from, - dir * 0.01, {"dmg": 110.0, "poise": 12.0, "owner": b, "color": SOUL, "size": 0.3})
		# kurz schweben, dann zur Mitte stuerzen
		b.later(1.0, func():
			if is_instance_valid(p):
				p.vel = - dir * 6.5
				p.life = rad / 6.5 + 0.3)

func fx(b, a: Dictionary):
	match a.fxn:
		"censer":
			for i in 7:
				var ang = i * TAU / 7
				b.strike_at(b.global_position + Vector3(cos(ang), 0, sin(ang)) * 3.4, 2.1, 1.0, 130.0, "mist")
			b.strike_at(b.global_position, 2.8, 1.0, 130.0, "mist")
		"grasp":
			b.follow(5, 0.4, 0.35, 1.6, 0.75, 170.0, "hands")
		"souls":
			for w in 3:
				b.later(0.35 * w, func(): b.fan(3 + w * 2, 0.25 + w * 0.2, 9.0, 100.0, SOUL, {"home": b.player, "homing": 0.6}, 2.6))
		"lament":
			for i in 3:
				var dir = (b.ppos() - b.global_position).normalized().rotated(Vector3.UP, (i - 1) * 0.5)
				b.line(b.global_position, dir, 8, 2.0, 1.2, 0.5, 0.09, 160.0, "mist")
		"brood":
			b.summon("ghoul", 3, 90.0)
		"wallhands":
			for i in (3 if b.phase == 1 else 5):
				b.later(0.55 * i + 0.01, func(): _wall_hand(b))
		"hundredhands":
			for ring in 4:
				b.ring(b.global_position, 7 + ring * 5, 2.6 + ring * 3.2, 1.35, 1.0 + ring * 0.5, 190.0, "hands", ring * 0.35)
		"wings":
			for i in 3:
				b.later(0.3 * i, func():
					b.fan(9, 1.4, 11.0 + i * 2.0, 90.0, Color(0.95, 0.9, 0.75), {"size": 0.16, "stretch": 4.0}, 1.3))
		"breaths":
			var c = b.ppos()
			for w in 4:
				b.later(0.9 * w, func():
					var target = b.ppos()
					_soul_ring(b, target, 12, 9.0, w * 0.26)
					b.strike_at(target, 2.0, 2.4, 180.0, "hands"))

# Erst glimmt ein weisser Punkt am Rand, dann schiesst der Arm heraus
func _wall_hand(b):
	var c: Vector3 = b.center()
	var r: float = G.main.world.arena_radius
	if r <= 0.0:
		r = 20.0
	var t: Vector3 = b.ppos(0.3)
	var side: Vector3 = t - c
	side.y = 0
	side = (side.normalized() if side.length() > 1.0 else Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()).rotated(Vector3.UP, randf_range(-0.7, 0.7))
	var from: Vector3 = c + side * (r + 0.8)
	var dir: Vector3 = t - from
	dir.y = 0
	var reach: float = clamp(dir.length() + 1.5, 6.0, 30.0)
	dir = dir.normalized()
	var root: = Node3D.new()
	G.main.fx_root.add_child(root)
	root.global_position = from + Vector3(0, 1.1, 0)
	root.rotation.y = atan2(dir.x, dir.z)
	var light: = OmniLight3D.new()
	light.light_color = Color(1.0, 0.95, 0.85)
	light.light_energy = 5.0
	light.omni_range = 5.0
	root.add_child(light)
	var dot: = MeshInstance3D.new()
	var q: = QuadMesh.new()
	q.size = Vector2.ONE * 2.6
	var m: = Fx.flat(Color(1.0, 0.95, 0.85, 0.95))
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Lib.tex("soft.png")
	q.material = m
	dot.mesh = q
	root.add_child(dot)
	var hand: = Lib.prop("wandhand")
	root.add_child(hand)
	# Der Arm ist 3 m lang; er wird bis zum Ziel gestreckt
	hand.scale = Vector3(2.2, 2.2, 0.05)
	hand.visible = false
	var steps: = int(reach / 2.0)
	for k in range(1, steps + 1):
		b.strike_at(from + dir * (k * 2.0), 1.2, 0.95 + k * 0.025, 150.0, "hands")
	var tw: = hand.create_tween()
	tw.tween_interval(0.85)
	tw.tween_callback(func():
		hand.visible = true
		A.at("whoosh-3", root.global_position, 4, 0.6))
	tw.tween_property(hand, "scale:z", reach / 3.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.55)
	tw.tween_property(hand, "scale:z", 0.05, 0.45)
	tw.tween_callback(root.queue_free)

# Waehrend der hundert Atemzuege hebt eine Knochenhand aus dem Boden sie empor
func ward_start(b, node: Node3D):
	var old: = StandardMaterial3D.new()
	old.albedo_color = Color(0.42, 0.36, 0.28)
	old.roughness = 0.8
	old.emission_enabled = true
	old.emission = Color(0.05, 0.14, 0.09)
	var hand: = Lib.prop("knochenhand", {"bone": old})
	node.add_child(hand)
	var to: Vector3 = b.player.global_position - b.global_position
	hand.rotation.y = atan2(to.x, to.z)
	hand.position.y = -4.6
	hand.create_tween().tween_property(hand, "position:y", 0.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b.lift_to(3.1, 1.0)
	var l: = OmniLight3D.new()
	l.light_color = SOUL
	l.light_energy = 3.0
	l.omni_range = 8.0
	l.position.y = 2.6
	node.add_child(l)
	Fx.burst(G.main.fx_root, b.global_position + Vector3(0, 0.3, 0), Color(0.55, 0.5, 0.45, 0.9), 70, 6.0, 0.16, 1.1, false, -9.0)
	A.at("impactMining_000", b.global_position, 6, 0.5)
	G.main.cam_rig.shake(0.5)

func look(b):
	# Phase 2: die Gewaender fallen, darunter nur noch Gebein
	if Lib.ist_modell("mutter_knochen"):
		b.rig.outfit(["mutter_knochen"])
	else:
		b.rig.outfit(["chest_ribs"], {"iron": "bone", "darksteel": "bone", "cloth": "bone", "leather": "bone"}, Lib.named("bone"))
	b.d["float"] = 0.9
	b.resize(1.9, 0.75, 3.8)
	b.attach("spine_03", "angel_arms", Vector3(0, 0.05, -0.12), 1.05)
	b.attach("Head", "angel_halo", Vector3(0, 0.14, -0.16), 1.2)
	b.attach("pelvis", "angel_tail", Vector3.ZERO, 0.85)
	# Unter dem Knochenschweif duerfen keine Beine mehr hervorstehen
	for bone in ["thigh_l", "thigh_r"]:
		var i: int = b.rig.skel.find_bone(bone)
		if i >= 0:
			b.rig.skel.set_bone_pose_scale(i, Vector3.ONE * 0.01)
	b.glow(SOUL, 3.0, 10.0, 2.8, 50, 1.8)
	b.theme("dream")
