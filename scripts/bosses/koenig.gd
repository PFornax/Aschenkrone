# Aldric: Koenig mit Speer, Sonnenfeuerkoenig, zuletzt "Die gefangene Sonne"
extends "res://scripts/bosses/kit.gd"

const SUN = Color(1.0, 0.6, 0.15)
const WHITE = Color(1.0, 0.92, 0.7)
const P3_HP: = 4800.0

func stats() -> Dictionary:
	return {"hp": 5200.0, "poise": 230.0, "sight": 80.0, "walk": 2.3, "run": 5.6, "aggr": 0.4, "scale": 1.6, "radius": 0.85, "height": 3.05,
		"outfit": ["helm_crown", "mane_ash", "chest_king", "belt_king", "skirt_king", "pauldron_king", "arm_upper_dark", "vambrace_king", "couter_dark", "gauntlet_dark", "cuisse_dark", "knee_dark", "greave_dark", "boot_dark", "cape_red"],
		"override": {"cloth_red": "cloth"}, "body": "bronze", "weapon": "w_stormlance"}

func attacks(_b) -> Array:
	var sweep = m("HB", 0.32, 260.0, 4.5, {"hold": 0.25, "hold_at": 0.2, "arc": 180.0, "range": [0.0, 4.8], "lunge": 1.0})
	var plunge = m("POUND", 0.25, 320.0, 3.9, {"leap": 6.0, "arc": 180.0, "shock": [10.0, 160.0], "range": [4.0, 24.0], "cooldown": 5.0})
	var f5 = plunge.duplicate()
	f5.erase("cooldown")
	f5.leap = 3.0
	var s = func(mv, w, x = {}): return m(mv, w, 210.0, 9.0, {"arc": 120.0, "lunge": 4.0, "p": [3], "trail_col": WHITE}.merged(x, true))
	return [
		# Phase 1 + 2
		combo([m("A", 0.3, 200.0, 4.3, {"hold": 0.35, "hold_at": 0.09}), m("B", 0.55, 200.0, 4.3), m("C", 0.7, 290.0, 4.5, {"hold": 0.45, "hold_at": 0.4})]).merged({"range": [0.0, 5.5], "w": 2.0}, true),
		sweep,
		m("DASH", 0.3, 320.0, 4.4, {"hold": 0.6, "hold_at": 0.17, "lunge": 12.0, "lunge_t": [0.2, 0.45], "range": [6.0, 20.0], "arc": 35.0, "w": 1.8, "track": 6.0}),
		plunge,
		red(m("GRAB", 0.32, 420.0, 3.2, {"hold": 0.45, "hold_at": 0.2, "arc": 55.0, "lunge": 3.5, "lunge_t": [0.2, 0.55], "range": [0.0, 4.2], "cooldown": 9.0, "trail": false})),
		cast("bolts", {"range": [4.0, 40.0], "cooldown": 6.0, "w": 1.5, "snd": "thunder-1", "wind": 0.55}),
		combo([m("A", 0.34, 200.0, 4.4, {"fxn": "wave"}), m("B", 0.65, 200.0, 4.4), m("C", 0.7, 260.0, 4.5, {"fxn": "wave"}), sweep.merged({"fxn": "wave", "wind": 0.5}, true), f5], 1.0).merged({"range": [0.0, 5.5], "p": [2], "w": 2.2, "cooldown": 7.0}, true),
		cast("pillars", {"p": [2], "cooldown": 11.0, "w": 1.6, "snd": "roar-1", "say": "Brennt. Alle."}),
		red(cast("sunfall", {"p": [2], "cooldown": 30.0, "w": 6.0, "hold": 3.0, "hold_at": 0.3, "wind": 0.3, "say": "DER HIMMEL GEHÖRT MIR!", "snd": "roar-5", "field": true})),
		# Phase 3: die gefangene Sonne
		combo([s.call("A", 0.55), s.call("B", 0.8), s.call("A", 0.6), s.call("HB", 0.55, {"arc": 180.0}), s.call("C", 0.9, {"hold": 0.3, "hold_at": 0.4, "fxn": "sunwave", "dmg": 320.0})], 1.0).merged({"range": [0.0, 11.0], "w": 2.4, "cooldown": 5.0}, true),
		s.call("HA", 0.4, {"hold": 0.6, "hold_at": 0.26, "shock": [16.0, 180.0], "shock_col": WHITE, "range": [0.0, 10.0], "dmg": 330.0}),
		s.call("DASH", 0.34, {"hold": 0.5, "hold_at": 0.17, "lunge": 18.0, "lunge_t": [0.2, 0.45], "range": [9.0, 40.0], "arc": 40.0, "w": 1.8, "fxn": "wake"}),
		red(s.call("GRAB", 0.34, {"hold": 0.5, "hold_at": 0.2, "range": [0.0, 8.0], "dmg": 400.0, "reach": 7.0, "arc": 60.0, "cooldown": 10.0})),
		cast("comets", {"p": [3], "cooldown": 13.0, "w": 2.0, "say": "Die Sterne fallen mit mir.", "snd": "roar-1"}),
		cast("spiral", {"p": [3], "cooldown": 11.0, "w": 2.0, "snd": "magic-3", "hold": 1.6, "hold_at": 0.3}),
		cast("swords", {"p": [3], "cooldown": 9.0, "w": 2.0, "snd": "magic-2"}, "SHOOT"),
		cast("nightmare", {"p": [3], "cooldown": 14.0, "w": 1.6, "snd": "magic-5", "say": "Papa? ... Es ist so hell."}),
		red(cast("supernova", {"p": [3], "cooldown": 32.0, "w": 7.0, "hold": 5.0, "hold_at": 0.3, "wind": 0.25, "say": "SUPERNOVA.", "snd": "roar-5", "field": true})),
	]

func fx(b, a: Dictionary):
	match a.fxn:
		"bolts":
			b.follow(4 if b.phase == 1 else 7, 0.36, 0.45, 2.1, 0.75, 220.0, "lightning")
		"wave":
			b.fan(4, 0.45, 13.0, 130.0, SUN, {"size": 0.4}, 0.7)
		"pillars":
			for i in 4:
				var dir = b.forward().rotated(Vector3.UP, i * TAU / 4 + 0.4)
				b.line(b.global_position, dir, 7, 2.4, 1.5, 0.7, 0.13, 210.0, "fire")
		"sunfall":
			b.rain(18, 13.0, 0.2, 2.5, 1.3, 250.0, "meteor", 3)
			b.later(2.2, func():
				var q = b.ppos()
				b.strike_at(q, 6.0, 1.6, 400.0, "sun")
				b.later(1.6, func():
					b.blink(q, SUN)
					b.shockw(q, 24.0, 220.0, SUN, 16.0)))
		"sunwave":
			b.fan(7, 0.9, 14.0, 150.0, WHITE, {"size": 0.6, "stretch": 0.3}, 1.0)
		"wake":
			b.line(b.global_position, b.forward(), 9, 2.4, 1.8, 0.8, 0.08, 200.0, "sun")
		"comets":
			b.rain(26, 22.0, 0.17, 3.0, 1.5, 260.0, "meteor", 4)
		"spiral":
			# zwei drehende Lichtarme
			var c = b.center()
			for i in 16:
				b.later(i * 0.17, func():
					for arm in 2:
						var ang = i * 0.36 + arm * PI
						var dir = Vector3(cos(ang), 0, sin(ang))
						for k in [5.0, 10.0, 15.0]:
							b.strike_at(c + dir * k, 1.8, 0.8, 200.0, "sun"))
		"swords":
			# Lichtschwerter ueber der Sonne, dann nacheinander auf den Spieler
			for i in 9:
				var from = b.global_position + Vector3((i - 4) * 1.4, 8.0 - abs(i - 4) * 0.4, 0).rotated(Vector3.UP, b.yaw - 0.0)
				var p = Fx.projectile(G.main.fx_root, from, Vector3(0, 0.02, 0), {"dmg": 110.0, "poise": 16.0, "owner": b, "color": WHITE, "size": 0.25, "stretch": 6.0})
				b.later(0.7 + i * 0.22, func():
					if is_instance_valid(p):
						p.vel = (b.player.global_position + Vector3(0, 0.9, 0) - p.global_position).normalized() * 30.0
						p.look_at(p.global_position + p.vel, Vector3.UP, true)
						if Net.active:
							Net.sync.proj_vel(p))
		"nightmare":
			for i in 5:
				b.later(i * 0.45, func():
					var c = b.ppos()
					b.strike_at(c, 1.7, 0.9, 190.0, "hands")
					b.ring(c, 6, 4.0, 1.4, 1.4, 170.0, "hands", i * 0.3))
		"supernova":
			# Drei Wellen, danach brennt alles ausser dem Ring um die Sonne
			var c = b.center()
			b.blink(c, WHITE)
			for i in 3:
				b.later(0.3 + i * 0.8, func():
					b.shockw(c, 30.0, 190.0, SUN, 12.0 + i * 2.0)
					A.at("thunder-1", c, 6, 0.6 + i * 0.1))
			b.later(2.4, func():
				for ring in [[9.0, 12], [14.0, 18], [19.0, 24], [24.0, 30]]:
					b.ring(c, ring[1], ring[0], 2.6, 2.0, 380.0, "sun"))
			b.later(4.4, func():
				Fx.burst(G.main.fx_root, c + Vector3(0, 4, 0), WHITE, 300, 30.0, 0.35, 1.6)
				G.main.cam_rig.shake(0.8))

func look(b):
	if b.phase == 2:
		if Lib.ist_modell("koenig"):
			# Vollmodell bleibt; das Eisen bekommt einen warmen Goldschimmer wie gluehendes Sonnenfeuer
			for p in b.rig.pieces:
				p.material_overlay = Fx.flat(Color(1.0, 0.42, 0.08, 0.16))
		else:
			b.rig.outfit(b.d.outfit, {"cloth_red": "cloth", "fur_white": Lib.emat("king_mane", Color(1.0, 0.33, 0.04), 2.2), "bronze": "gold"}, Lib.named("bronze"))
		b.attach("Head", "sun_crown", Vector3(0, 0.2, -0.02), 0.9)
		b.attach("spine_03", "sun_halo", Vector3(0, 0.2, -0.3), 0.6)
		Fx.fire(b.aura, Vector3(0, 2.9, -0.5), 2.0, Color(1.0, 0.45, 0.05))
		b.glow(SUN, 2.0, 10.0, 2.0, 60, 1.4, 0.05)
		# Der Thronhof brennt, sobald der Sonnenkoenig erwacht
		b.theme("inferno")
		return
	# Phase 3: eine voellig andere, riesige Gestalt
	for n in b.attach_nodes:
		if is_instance_valid(n):
			n.queue_free()
	b.attach_nodes.clear()
	b.rig.outfit([], {}, BM.starry())
	b.resize(3.9, 1.7, 7.2)
	b.d["float"] = 1.1
	b.d["idle"] = "Spell_Simple_Idle"
	b.d["walk_an"] = "Walk_Formal"
	b.d["run_an"] = "Walk_Formal"
	b.d.walk = 4.0
	b.d.run = 8.0
	b.d.aggr = 0.35
	b.max_hp = P3_HP
	b.hp = P3_HP
	b.max_poise = 320.0
	b.poise = b.max_poise
	b.attach("spine_03", "sun_halo", Vector3(0, 0.32, -0.28), 0.62)
	# gedaempfte Flammenfluegel, damit die Gestalt davor lesbar bleibt
	b.attach("spine_03", "sun_wings", Vector3(0, 0.05, -0.2), 0.9, Vector3.ZERO, {"sunwhite": Lib.emat("wing_white", Color(1.0, 0.72, 0.35), 0.75), "sunfire": Lib.emat("wing_fire", Color(0.95, 0.3, 0.04), 0.9)})
	b.attach("spine_03", "sun_core", Vector3(0, 0.0, 0.16), 0.8)
	b.attach("Head", "sun_crown", Vector3(0, 0.16, 0), 1.1)
	b.attach("Head", "sun_core", Vector3(0, 0.07, 0.1), 0.45)
	b.attach("pelvis", "sun_robe", Vector3(0, 0.08, 0), 1.05)
	BM.weapon(b.rig, "sun_sword", 0.95)
	b.glow(SUN, 2.2, 18.0, 6.0, 50, 3.5, 0.08)
	b.glow(Color(0.5, 0.55, 1.0), 1.4, 14.0, 2.0, 24, 4.0, 0.06)
	var rim: = ShaderMaterial.new()
	rim.shader = load("res://assets/shaders/rand.gdshader")
	for mi in b.rig.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = rim
	b.theme("cosmos")

const FIELD_R: = 9.0
var field_t: = 0.0

# Waehrend er die Sonne auflaedt, stoesst ihn ein Schwerkraftfeld alles vom Leib
func _field(b, delta):
	var on: bool = b.state == "attack" and b.atk.get("field", false)
	if not on:
		field_t = 0.0
		return
	var c: Vector3 = b.global_position
	field_t -= delta
	if field_t <= 0.0:
		field_t = 0.45
		Fx.pulse(G.main.fx_root, c + Vector3(0, 0.15, 0), FIELD_R, Color(0.75, 0.6, 1.0, 0.9), 0.7)
		Fx.pulse(G.main.fx_root, c + Vector3(0, b.height * 0.45, 0), FIELD_R * 0.7, Color(1.0, 0.8, 0.45, 0.5), 0.55)
		A.at("impactBell_heavy_000", c, -8, 0.35)
	var off: Vector3 = b.player.global_position - c
	off.y = 0
	var dist: float = off.length()
	if dist < FIELD_R and not b.player.dead:
		var k: float = 1.0 - dist / FIELD_R
		b.player.push = off.normalized() * (6.0 + 16.0 * k)

func tick(b, delta):
	_field(b, delta)
	if b.phase >= 2:
		b.storm_t -= delta
		if b.storm_t <= 0:
			b.storm_t = randf_range(2.4, 3.8)
			var p = b.ppos() + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
			b.strike_at(p, 2.0, 1.3, 170.0, "lightning" if b.phase == 2 else "sun")
