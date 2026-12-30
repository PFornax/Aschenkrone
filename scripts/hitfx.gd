class_name HitFx

# Zentrale Trefferfeedback-Effekte: gerichtete Funken, weicher Impact-Blitz,
# kurzer Lichtimpuls und gerichteter Kamera-Stoss.
# Kein Freeze, kein Aufleuchten der Figur, keine Schadenszahlen.

# Gerichtete Funken + kurzer Impact-Blitz + Lokallicht am Treffpunkt.
static func impact_sparks(parent: Node3D, pos: Vector3, dir: Vector3, col: Color, count: int = 20, speed: float = 5.0, heavy: bool = false):
	if parent == null or not parent.is_inside_tree():
		return
	if dir == Vector3.ZERO:
		dir = Vector3.UP
	dir = dir.normalized()
	var tree = parent.get_tree()
	var n = count if not heavy else count * 2
	# Heisse Kernfunken: hell, schnell, kurz
	var hot = Fx.particles(col.lerp(Color(1, 1, 1), 0.6), max(4, int(n * 0.35)), 0.045, 0.22, true, "spark.png")
	hot.one_shot = true
	hot.explosiveness = 0.95
	hot.direction = dir
	hot.spread = 22 if not heavy else 34
	hot.initial_velocity_min = speed * 0.9
	hot.initial_velocity_max = speed * 1.4
	hot.gravity = Vector3(0, -10, 0)
	hot.damping_min = 1.0
	hot.damping_max = 2.5
	parent.add_child(hot)
	hot.global_position = pos
	hot.emitting = true
	tree.create_timer(0.8).timeout.connect(hot.queue_free)
	# Farbige Funken mit breiterem Faecher
	var p = Fx.particles(col, n, 0.06, 0.45, true, "spark.png")
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = dir
	p.spread = 40 if not heavy else 60
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -12, 0)
	p.damping_min = 0.8
	p.damping_max = 2.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.4
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	tree.create_timer(1.0).timeout.connect(p.queue_free)
	# Weicher Impact-Blitz: waechst kurz auf und verblasst
	_impact_pop(parent, pos, col, 0.34 if not heavy else 0.52)
	# Kurzer Lichtimpuls, der Umgebung und Funken kurz anleuchtet
	_impact_light(parent, pos, col, 1.5 if not heavy else 2.4, 4.0 if not heavy else 6.0)

# Weicher, additiver Billboardsprite am Einschlagpunkt.
static func _impact_pop(parent: Node3D, pos: Vector3, col: Color, size: float):
	var mi = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	mi.mesh = q
	var m = Fx.flat(Color(col.r * 2.4, col.g * 2.4, col.b * 2.4, 0.9))
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Lib.tex("soft.png")
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * size * 0.5
	var tw = mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * size * 1.4, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(mi.queue_free)

# Kurzer Lichtimpuls am Treffpunkt (sanft ausklingendes OmniLight).
static func _impact_light(parent: Node3D, pos: Vector3, col: Color, energy: float, rng: float):
	var l = OmniLight3D.new()
	l.light_color = col.lightened(0.35)
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.6
	l.shadow_enabled = false
	parent.add_child(l)
	l.global_position = pos + Vector3(0, 0.15, 0)
	var tw = l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)

# Bildschirm-Stoss, gerichtet (Richtung des Treffers).
static func screenshake(amt: float, dir: Vector3 = Vector3.ZERO):
	var m = G.main
	if not m or not m.cam_rig:
		return
	if dir != Vector3.ZERO:
		m.cam_rig.shake_dir(amt, dir)
	else:
		m.cam_rig.shake(amt)

# Volles Trefferpaket ohne Freeze und ohne Aufleuchten:
# Funken, Impact-Blitz, Lichtimpuls und Kamera-Stoss.
static func hit_package(actor, hit_pos: Vector3, hit_dir: Vector3, dmg: float, poise_dmg: float, _from_actor = null, info: Dictionary = {}):
	var heavy = poise_dmg >= 35.0 or info.get("kind", "") == "heavy" or dmg >= 55.0
	var crit = info.get("crit", false)
	# Eigener Treffer: leicht knapp und hell, schwer mit Wucht
	if _from_actor != null and _from_actor == G.main.player:
		if crit:
			C.rumble(0.55, 0.8, 0.28, true)
		elif heavy:
			C.rumble(0.32, 0.45, 0.12)
		else:
			# Leichte Treffer kommen oft: nur ein feines, kurzes Ticken
			C.rumble(0.16, 0.06, 0.05)
	var col = Color(1.0, 0.78, 0.42) if not crit else Color(1.0, 0.4, 0.08)
	var parent = G.main.fx_root
	# 1. Gerichtete Funken + Impact-Blitz am Einschlagpunkt
	impact_sparks(parent, hit_pos, hit_dir, col, 16 if not heavy else 28, 5.0 if not heavy else 8.0, heavy)
	# 2. Gerichteter, weich ausklingender Kamera-Stoss
	var shake_amt = clamp(dmg / 400.0, 0.1, 0.42)
	if crit:
		shake_amt = 0.5
	if poise_dmg >= 55.0:
		shake_amt = 0.6
	screenshake(shake_amt, hit_dir)

# Abschluss-Effekt beim toedlichen Treffer: breiter Funkenkranz, grosser Blitz,
# kraeftiges Licht, staerkerer Kamera-Stoss und kurzer Zoom-Kick.
static func finisher(parent: Node3D, pos: Vector3, dir: Vector3, col: Color = Color(1.0, 0.82, 0.5)):
	if parent == null or not parent.is_inside_tree():
		return
	if dir == Vector3.ZERO:
		dir = Vector3.UP
	dir = dir.normalized()
	var tree = parent.get_tree()
	# Funkenkranz in alle Richtungen
	var ring = Fx.particles(col.lerp(Color(1, 1, 1), 0.35), 46, 0.055, 0.55, true, "spark.png")
	ring.one_shot = true
	ring.explosiveness = 0.95
	ring.spread = 180
	ring.initial_velocity_min = 2.0
	ring.initial_velocity_max = 9.5
	ring.gravity = Vector3(0, -11, 0)
	ring.damping_min = 1.2
	ring.damping_max = 3.0
	ring.scale_amount_min = 0.4
	ring.scale_amount_max = 1.5
	parent.add_child(ring)
	ring.global_position = pos
	ring.emitting = true
	tree.create_timer(1.2).timeout.connect(ring.queue_free)
	# Grosser weicher Blitz + starkes Licht
	_impact_pop(parent, pos, col, 0.95)
	_impact_light(parent, pos, col, 4.0, 9.0)
	# Kamera: kraeftiger Stoss + kurzer Zoom-Kick
	screenshake(0.72, dir)
	C.rumble(0.6, 0.85, 0.45, true)
	var m = G.main
	if m and m.cam_rig:
		m.cam_rig.punch(3.2)
