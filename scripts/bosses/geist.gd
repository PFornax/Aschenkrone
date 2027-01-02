# Rens Blitzgeist: was vom Schwertmeister im Gewitter geblieben ist. Der härteste Kampf des Spiels.
# I   Die stille Klinge: Iaido, Blinkfolgen, Finten, Sichelwellen, Sturzflüge
# II  Die tausend Schatten: Nachbilder, Schwerterregen, Sturmkreis, "Tausend Herbstblätter"
# III Das Auge des Sturms: Himmelsklinge, Donnerkäfig, Wirbel, "Ein einziger Augenblick"
extends "res://scripts/bosses/klinge.gd"

const Schnitt = preload("res://scripts/bosses/schnitt.gd")
const Sichel = preload("res://scripts/bosses/sichel.gd")
const P3_HP: = 5600.0
const STURM: = Color(0.6, 0.8, 1.0)
const VIOLETT: = Color(0.75, 0.55, 1.0)
const BLUT: = Color(1.0, 0.4, 0.45)

var letzte: = Vector3.INF
var bild_t: = 0.0
var funke_t: = 1.0
var pause: = 0.0 # solange > 0 greift er nicht neu an (Fenster zum Zuschlagen)
var haltung_wehr: = 0.03 # Haltung je Sekunde, solange er unangreifbar ist (sonst 0.2)

# ---------- Immer nur ein Angriff ----------
# Solange vom letzten Angriff noch etwas kommt, bleibt er stehen: kein Schritt, kein neuer Hieb, kein Konter.
func belegt(b) -> bool:
	if b.offen > 0:
		return true
	for c in G.main.fx_root.get_children():
		if c.has_method("droht") and c.droht(b):
			return true
	return false

# Phase I bleibt, wie sie war: nur die Sichelwellen gehoeren ihm allein. Ab Phase II jeder Angriff.
func waits(b) -> bool:
	if pause > 0.0:
		return true
	return _wellen(b) if b.phase == 1 else belegt(b)

func _wellen(b) -> bool:
	return G.main.fx_root.get_children().any(func(c): return c is Sichel and c.droht(b))

# Keine Sichelwellen, solange noch Male oder Schnitte am Boden ausstehen
func erlaubt(b, a: Dictionary) -> bool:
	return a.get("fxn", "") != "sichel" or not belegt(b)

func wait_move(b, delta: float, to: Vector3, _dist: float):
	b.face_dir(to, 5.0, delta)
	b.cd = maxf(b.cd, 0.35) # kurzer Atemzug, nachdem alles eingeschlagen ist
	# den Schwung eines Hiebs zu Ende zeigen
	if not (b.rig.ap.is_playing() and (b.rig.cur.begins_with("Sword_Regular") or b.rig.cur.begins_with("Sword_Heavy"))):
		b.rig.play(b.d.idle, 0.3)

# ---------- Ankuendigung eines Schritts ----------
# Am Zielort zieht sich ein blasser Ring zusammen, Dunst steigt auf, leise singt die Klinge.
func tp_warnung(b, ziel: Vector3):
	var col: Color = STURM if b.phase == 1 else (VIOLETT if b.phase == 2 else BLUT)
	var root = Node3D.new()
	G.main.fx_root.add_child(root)
	root.global_position = ziel
	var ring = Fx.ring_plane(root, Fx.ring_mat(Color(col.r, col.g, col.b, 0.75), 1, 2.2, 0.9, 0.04), ziel, 1.0)
	ring.position.y = 0.08
	ring.scale = Vector3(1.8, 1.0, 1.8)
	var dunst = Fx.particles(Color(col.r * 0.6, col.g * 0.6, col.b * 0.7, 0.55), 26, 0.16, 0.5, true, "soft.png")
	dunst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dunst.emission_sphere_radius = 0.45
	dunst.gravity = Vector3(0, 3.0, 0)
	dunst.position.y = 0.6
	root.add_child(dunst)
	var licht = OmniLight3D.new()
	licht.light_color = col
	licht.light_energy = 0.0
	licht.omni_range = 4.0
	licht.position.y = 1.2
	root.add_child(licht)
	var tw = root.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(0.35, 1.0, 0.35), b.TP_WARN).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(licht, "light_energy", 2.5, b.TP_WARN)
	tw.chain().tween_callback(root.queue_free)
	# er selbst verwischt, bevor er geht
	Fx.afterimage(G.main.fx_root, b.rig, col)
	Fx.burst(G.main.fx_root, b.global_position + Vector3(0, 1.1, 0), col, 18, 1.6, 0.06, 0.45, true, 0.0)
	A.at("geist_schritt", ziel, 4, 1.0, 0.03)

func stats() -> Dictionary:
	var s: = super.stats()
	s.merge({"hp": 7200.0, "poise": 190.0, "walk": 3.6, "run": 10.5, "aggr": 0.14, "scale": 1.02, "sight": 90.0}, true)
	return s

# Nahkampf mit Vorgaben; x überschreibt
func _q(mv: String, wind: float, dmg: float, x: = {}) -> Dictionary:
	return m(mv, wind, dmg, 2.8, {"lunge": 3.2, "arc": 100.0, "poise": 32.0, "trail_col": PALE, "p": [1, 2, 3], "track": 6.0}.merged(x, true))

func attacks(_b) -> Array:
	return [
		# ---- alle Phasen
		combo([_q("A", 0.75, 180.0), _q("B", 1.0, 180.0), _q("A", 1.0, 190.0, {"hold": 0.28, "hold_at": 0.08}), _q("C", 1.15, 290.0)]).merged({"range": [0.0, 4.4], "w": 2.4}, true),
		# verzögerter Aufwärtsschnitt
		_q("UP", 0.4, 300.0, {"hold": 0.65, "hold_at": 0.08, "range": [0.0, 3.8]}),
		# Iaido: Scheide, Stille, Durchzug
		_q("DASH", 0.75, 340.0, {"hold": 0.7, "hold_at": 0.16, "lunge": 16.0, "lunge_t": [0.22, 0.45], "range": [5.0, 19.0], "arc": 50.0, "swing": 1.8, "w": 2.0, "track": 8.0, "snd": "knifeSlice", "trail_col": Color.WHITE, "reach": 3.2}),
		# Schrittschatten: seitlich, dann in den Rücken
		combo([_q("DASH", 0.65, 180.0, {"tp": "side", "lunge": 5.0}), _q("DASH", 0.9, 210.0, {"tp": "back", "lunge": 4.5})], 1.0).merged({"range": [2.5, 14.0], "cooldown": 6.0, "w": 1.6}, true),
		# Finte: ein Hieb, der nie kommt, dann der echte von hinten
		combo([_q("HB", 0.9, 0.0, {"hold": 0.35, "hold_at": 0.2, "lunge": 0.0, "trail": false, "chain_delay": -0.1, "end": 0.6}),
			_q("UP", 0.6, 310.0, {"tp": "back", "hold": 0.35, "hold_at": 0.07, "reach": 3.0, "snd": "knifeSlice2"})], 1.0).merged({"range": [0.0, 5.0], "cooldown": 9.0, "w": 1.4}, true),
		# roter Feger: nicht parierbar
		red(_q("HC", 0.65, 360.0, {"arc": 220.0, "hold": 0.45, "hold_at": 0.3, "range": [0.0, 3.6], "cooldown": 8.0, "reach": 3.6})),
		# Sturzflug aus dem Himmel
		red(_q("POUND", 0.45, 380.0, {"leap": 7.5, "hold": 0.3, "hold_at": 0.06, "arc": 180.0, "shock": [12.0, 210.0], "shock_col": STURM, "range": [5.0, 26.0], "cooldown": 8.0, "w": 1.4, "fxn": "sturz", "reach": 3.2})),
		# Sichelwellen
		cast("sichel", {"range": [4.5, 45.0], "cooldown": 6.0, "w": 1.6, "wind": 0.6, "hold": 0.35, "hold_at": 0.15, "snd": "knifeSlice2", "rs": 0.75, "p": [1, 2, 3]}, "HB"),
		cast("blitzmal", {"range": [3.0, 45.0], "cooldown": 9.0, "w": 1.2, "snd": "thunder-1", "p": [1, 2, 3]}),
		cast("kunai", {"range": [5.0, 20.0], "cooldown": 7.0, "lunge": -4.0, "lunge_t": [0.1, 0.9], "wind": 1.5, "swing": 1.5, "rs": 1.6, "p": [1]}, "FLIP"),
		_q("A", 0.7, 130.0, {"range": [0.0, 0.0], "counter": true}),
		# Kreuzgang: drei Schnitte aus drei Richtungen
		combo([_q("DASH", 0.55, 160.0, {"tp": "side", "lunge": 5.5}), _q("DASH", 0.95, 160.0, {"tp": "back", "lunge": 5.0}), _q("DASH", 0.6, 230.0, {"tp": "side", "lunge": 6.5})], 1.0).merged({"range": [3.0, 16.0], "cooldown": 10.0, "w": 1.4, "p": [1], "say": "Zähl mit."}, true),
		# ---- ab Phase II
		# Blitzkette: fünf Schritte, fünf Schnitte
		combo([_q("A", 0.85, 160.0, {"tp": "side"}), _q("B", 1.05, 160.0, {"tp": "back"}), _q("UP", 0.6, 180.0, {"tp": "side", "hold": 0.3, "hold_at": 0.07}),
			_q("B", 1.15, 160.0, {"tp": "side"}), _q("HB", 0.75, 300.0, {"tp": "back", "arc": 180.0, "hold": 0.4, "hold_at": 0.2, "reach": 3.2})], 1.0).merged({"range": [0.0, 18.0], "cooldown": 11.0, "w": 2.0, "p": [2, 3], "say": "Sieh genau hin."}, true),
		cast("klone", {"p": [2, 3], "cooldown": 13.0, "w": 2.0, "say": "Wo bin ich?", "snd": "magic-2"}),
		cast("schwerter", {"p": [2, 3], "cooldown": 14.0, "w": 1.6, "say": "Jede Klinge, die ich je führte.", "snd": "drawKnife1"}, "SHOOT"),
		red(cast("sturmkreis", {"p": [2], "cooldown": 24.0, "w": 3.5, "hold": 4.4, "hold_at": 0.3, "wind": 0.35, "say": "Der Himmel zieht mit mir.", "snd": "thunder-1", "ward": true})),
		red(cast("tausend", {"p": [2], "cooldown": 30.0, "w": 8.0, "hold": 6.0, "hold_at": 0.3, "wind": 0.35, "say": "TAUSEND HERBSTBLÄTTER.", "snd": "drawKnife1", "ward": true})),
		# ---- Phase III
		red(cast("himmel", {"p": [3], "cooldown": 9.0, "w": 2.2, "hold": 0.25, "hold_at": 0.3, "wind": 0.55, "rs": 0.6, "say": "Der Himmel fällt.", "snd": "roar-5"})),
		cast("kaefig", {"p": [3], "cooldown": 12.0, "w": 1.8, "snd": "magic-5", "say": "Bleib."}),
		red(cast("wirbel", {"p": [3], "cooldown": 15.0, "w": 2.4, "hold": 3.4, "hold_at": 0.3, "wind": 0.45, "snd": "wind-1", "ward": true})),
		red(cast("augenblick", {"p": [3], "cooldown": 36.0, "w": 9.0, "hold": 8.2, "hold_at": 0.3, "wind": 0.35, "say": "Ein einziger Augenblick.", "snd": "bell-3", "ward": true})),
	]

# Geisterhafte Huelle: beim Vollmodell ein additiver Farbschleier ueber dem Modell (Textur bleibt lesbar),
# sonst wie frueher das Koerpermaterial des Grundmanns.
func geist_haut(b, key: String, col: Color, energy: float):
	if not Lib.ist_modell("geist"):
		b.rig.body.material_override = Lib.emat(key, col, energy)
		return
	var m: StandardMaterial3D = Lib.mats.get(key, null)
	if m == null:
		m = StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(0, 0, 0, 1)
		m.emission_enabled = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		Lib.mats[key] = m
	m.emission = col
	m.emission_energy_multiplier = energy * 0.42
	for p in b.rig.pieces:
		p.material_overlay = m

func ready(b):
	BM.weapon(b.rig, "ren_katana", 1.05)
	b.attach("spine_03", "ren_scarf", Vector3(0, 0.17, -0.02))
	b.attach("pelvis", "ren_saya", Vector3(0.17, 0.05, -0.02))
	b.d["float"] = 0.12
	BM.weapon(b.rig, "ren_katana_spirit", 1.3)
	geist_haut(b, "ren_geist", Color(0.3, 0.5, 0.85), 0.8)
	b.attach("hand_l", "ren_katana_spirit", Vector3.ZERO, 1.0, Vector3(0, 0, PI / 2))
	_klingenring(b, 1.1, 1.0, 1.8)
	b.glow(BOLT, 1.8, 8.0, 1.3, 40, 1.0, 0.04)
	_ohne_ringe(b)

# die hellen Bodenkreise der Aura überdecken sonst die Ankündigungen
func _ohne_ringe(b):
	for c in b.aura.get_children():
		if c is MeshInstance3D and c.material_override is ShaderMaterial:
			c.queue_free()

func _klingenring(b, y: float, scl: float, dauer: float):
	var ring = BM.mesh("ren_blades")
	ring.position.y = y
	ring.scale = Vector3.ONE * scl
	var glas = Fx.flat(Color(0.3, 0.45, 0.8, 0.3))
	glas.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ring.material_override = glas # durchscheinend, damit man ihn dahinter liest
	b.aura.add_child(ring)
	var tw = ring.create_tween().set_loops()
	tw.tween_property(ring, "rotation:y", TAU * signf(dauer), absf(dauer)).from(0.0)

func look(b):
	b.d.walk = 4.2
	pause = 0.0
	if b.phase == 2:
		b.d.aggr = 0.1
		b.d.run = 12.0
		geist_haut(b, "ren_geist2", Color(0.45, 0.36, 0.85), 1.0)
		_klingenring(b, 1.0, 1.15, 1.3)
		_klingenring(b, 1.9, 0.75, -0.9)
		b.glow(VIOLETT, 2.0, 10.0, 1.3, 60, 1.4, 0.04)
		var leaves = Fx.particles(Color(0.95, 0.35, 0.2, 0.9), 90, 0.08, 2.5, false, "leaf.png")
		leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		leaves.emission_sphere_radius = 3.5
		leaves.gravity = Vector3(1.4, -0.5, 0.4)
		leaves.position.y = 2.0
		b.aura.add_child(leaves)
	else:
		b.d.aggr = 0.07
		b.d.run = 13.0
		b.max_hp = P3_HP
		b.hp = P3_HP
		b.max_poise = 230.0
		b.poise = b.max_poise
		b.resize(1.14, 0.44, 1.95)
		b.d["float"] = 0.22
		geist_haut(b, "ren_geist3", Color(0.85, 0.3, 0.38), 1.3)
		_trommelkranz(b)
		_klingenring(b, 0.9, 1.3, 1.0)
		_klingenring(b, 2.3, 0.9, -0.7)
		b.glow(Color(1.0, 0.45, 0.5), 2.0, 13.0, 1.5, 70, 1.7, 0.045)
		b.glow(STURM, 1.2, 9.0, 2.6, 30, 1.0, 0.035)
	_ohne_ringe(b)
	AreasAuge.sturm(G.main.world, b.phase)

# Donnertrommeln im Rücken
func _trommelkranz(b):
	var i = b.rig.skel.find_bone("spine_03")
	var att = BoneAttachment3D.new()
	b.rig.skel.add_child(att)
	att.bone_name = "spine_03"
	var kranz = Node3D.new()
	att.add_child(kranz)
	var rest = b.rig.skel.get_bone_global_rest(i)
	kranz.transform = rest.affine_inverse() * Transform3D(Basis(), rest.origin + Vector3(0, 0.2, -0.32))
	var gold = Lib.emat("ren_trommel", Color(1.0, 0.75, 0.45), 2.0)
	var t = TorusMesh.new()
	t.inner_radius = 0.66
	t.outer_radius = 0.7
	var ring = MeshInstance3D.new()
	ring.mesh = t
	ring.material_override = gold
	ring.rotation.x = PI / 2
	kranz.add_child(ring)
	for k in 8:
		var a = k * TAU / 8
		var c = CylinderMesh.new()
		c.top_radius = 0.13
		c.bottom_radius = 0.13
		c.height = 0.11
		c.radial_segments = 10
		var tr = MeshInstance3D.new()
		tr.mesh = c
		tr.material_override = gold
		tr.position = Vector3(cos(a), sin(a), 0) * 0.68
		tr.rotation.x = PI / 2
		kranz.add_child(tr)
	b.attach_nodes.append(att)

# Parade wie bei Ren, aber er lässt sich nicht beliebig oft bitten
func intercept(b, from, inf: Dictionary) -> bool:
	if from != b.player or inf.get("projectile", false) or deflect_cd > 0.0 or streak >= 2 or waits(b):
		streak = 0
		return false
	if not b.state in ["chase", "strafe", "hit", "guard"]:
		return false
	var dir = b.player.global_position - b.global_position
	dir.y = 0
	if b.forward().dot(dir.normalized()) < 0.2 or randf() > [0.45, 0.55, 0.6][b.phase - 1]:
		return false
	streak += 1
	deflect_cd = 0.9
	do_deflect(b)
	return true

# ---------- Bausteine ----------
func _schnitt(b, from: Vector3, to: Vector3, breite: float, delay: float, dmg: float, col: = STURM):
	var n = Schnitt.new()
	n.position = from
	n.to = to
	n.breite = breite
	n.delay = delay
	n.dmg = dmg
	n.col = col
	n.boss = b
	n.gen = b.gen
	G.main.fx_root.add_child(n)
	if Net.active:
		Net.sync.out_schnitt(b, n)

# Schnittlinie durch p in Richtung des Winkels
func _durch(b, p: Vector3, ang: float, laenge: float, breite: float, delay: float, dmg: float, col: = STURM) -> Array:
	var d = Vector3(sin(ang), 0, cos(ang))
	var von: Vector3 = b.clamp_arena(p - d * laenge / 2.0, 0.6)
	var nach: Vector3 = b.clamp_arena(p + d * laenge / 2.0, 0.6)
	_schnitt(b, von, nach, breite, delay, dmg, col)
	return [von, nach]

func _welle(b, from: Vector3, dir: Vector3, steht: bool, speed: float, dmg: float, col: = STURM, breite: = 6.5):
	var n = Sichel.new()
	n.position = from
	dir.y = 0
	n.vel = dir.normalized() * speed
	n.steht = steht
	n.breite = breite
	n.dmg = dmg
	n.col = col
	n.boss = b
	G.main.fx_root.add_child(n)
	if Net.active:
		Net.sync.out_sichel(b, n)

# Gleißende Spur eines Schritts, den das Auge nicht sieht
func _spur(a: Vector3, c: Vector3, col: Color):
	if a.distance_to(c) < 1.0:
		return
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(0.12, 0.5, a.distance_to(c))
	mi.mesh = bm
	var mat = Fx.flat(Color(col.r * 2.0, col.g * 2.0, col.b * 2.0, 0.7))
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	G.main.fx_root.add_child(mi)
	mi.global_position = (a + c) / 2.0 + Vector3(0, 1.1, 0)
	mi.look_at(c + Vector3(0, 1.1, 0), Vector3.UP)
	var tw = mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(0.2, 0.05, 1.0), 0.3)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.3)
	tw.chain().tween_callback(mi.queue_free)

# Ein Schattenbild Rens: hält inne, zieht dann die Linie
func _klon(b, von: Vector3, nach: Vector3, delay: float, dmg: float):
	var root = Node3D.new()
	G.main.fx_root.add_child(root)
	root.global_position = von
	var d = nach - von
	root.rotation.y = atan2(d.x, d.z)
	var r = Rig.new(false)
	root.add_child(r)
	r.scale = Vector3.ONE * b.scl
	var gm: String = "geist" if b.get("id") == "geist" else "klinge"
	if Lib.ist_modell(gm):
		r.outfit([gm])
	else:
		r.outfit(b.d.outfit, b.d.get("override", {}), Lib.named("leather_dark"))
	BM.weapon(r, "ren_katana_spirit", 1.3)
	var geist = Fx.flat(Color(0.45, 0.65, 1.0, 0.4))
	var meshes = r.find_children("*", "MeshInstance3D", true, false)
	for mi in meshes:
		mi.material_override = geist
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.play("Sword_Dash", 0.0, 1.0)
	r.ap.seek(0.16, true)
	r.ap.speed_scale = 0.03
	Fx.burst(G.main.fx_root, von + Vector3(0, 1.0, 0), STURM, 20, 2.5, 0.08, 0.5, true, 0.0)
	_schnitt(b, von, nach, 2.0, delay, dmg)
	var g: int = b.gen
	var tw = root.create_tween()
	tw.tween_interval(maxf(0.05, delay - 0.12))
	tw.tween_callback(func():
		if not is_instance_valid(b) or b.gen != g:
			root.queue_free()
			return
		r.ap.speed_scale = 1.8)
	tw.tween_property(root, "global_position", nach, 0.16)
	tw.tween_interval(0.25)
	tw.tween_method(func(v):
		for mi in meshes:
			if is_instance_valid(mi):
				mi.transparency = v, 0.0, 1.0, 0.25)
	tw.tween_callback(root.queue_free)

# Ein Schwert fällt vom Himmel und bleibt kurz stecken
func _schwert(b, p: Vector3, delay: float, dmg: float):
	b.strike_at(p, 1.7, delay, dmg, "star")
	var s = BM.mesh("ren_katana_spirit")
	var lang: float = s.get_aabb().end.y * 2.3
	s.scale = Vector3.ONE * 2.3
	s.rotation = Vector3(PI + randf_range(-0.12, 0.12), randf() * TAU, randf_range(-0.12, 0.12))
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.visible = false
	G.main.fx_root.add_child(s)
	s.global_position = p + Vector3(0, 18.0, 0)
	var tw = s.create_tween()
	tw.tween_interval(maxf(0.01, delay - 0.3))
	tw.tween_callback(s.show)
	tw.tween_property(s, "global_position", p + Vector3(0, lang * 0.75, 0), 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(1.8)
	tw.tween_property(s, "scale", Vector3(0.05, 2.3, 0.05), 0.4)
	tw.tween_callback(s.queue_free)

# Die Klinge des Himmels: ein Schwert aus Licht schlägt der Länge nach auf die Arena
func _himmelsklinge(b, dir: Vector3, delay: float, dmg: float):
	var von: Vector3 = b.global_position
	var nach: Vector3 = b.clamp_arena(von + dir * 30.0, 0.3)
	_schnitt(b, von, nach, 4.6, delay, dmg, BLUT)
	var arm = Node3D.new()
	G.main.fx_root.add_child(arm)
	arm.global_position = von
	arm.rotation.y = atan2(dir.x, dir.z)
	var s = BM.mesh("ren_katana_spirit")
	s.scale = Vector3.ONE * 2.0
	s.material_override = Fx.flat(Color(1.3, 1.1, 1.4, 0.85))
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm.add_child(s)
	s.position.y = 1.0
	arm.rotation.x = -0.35
	var tw = arm.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE * 11.0, delay * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(delay * 0.4 - 0.16)
	tw.tween_property(arm, "rotation:x", PI / 2, 0.16).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.35)
	tw.tween_property(s, "scale", Vector3(0.1, 11.0, 0.1), 0.25)
	tw.tween_callback(arm.queue_free)
	b.later(delay, func():
		G.main.cam_rig.shake(0.7)
		A.at("impactMining_000", von, 6, 0.5)
		for i in 6:
			var p: Vector3 = von.lerp(nach, (i + 0.5) / 6.0)
			Fx.bolt(G.main.fx_root, p + Vector3(randf_range(-3, 3), 24.0, 0), p, BLUT))

# Boss entschwindet für eine Weile aus der Welt
func _fort(b, dauer: float):
	Fx.afterimage(G.main.fx_root, b.rig, STURM)
	Fx.burst(G.main.fx_root, b.global_position + Vector3(0, 2.0, 0), STURM, 90, 9.0, 0.1, 0.8)
	b.rig.visible = false
	b.collision_layer = 0
	b.away_t = dauer

func _da(b, p: Vector3, col: Color):
	b.recover()
	b.global_position = b.clamp_arena(p)
	b.face_now(b.player.global_position - b.global_position)
	Fx.bolt(G.main.fx_root, b.global_position + Vector3(0, 30, 0), b.global_position, col)
	Fx.burst(G.main.fx_root, b.global_position + Vector3(0, 1.0, 0), col, 60, 7.0, 0.09, 0.6)
	A.at("thunder-1", b.global_position, 2, 1.4)

# Nach einem Zauber setzt er selbst mit einem Schlag nach
func _nachsetzen(b, halten: float, schritt: = ""):
	if b.state in ["chase", "strafe"] and not b.pending:
		var a: Dictionary = b.d.attacks.filter(func(x): return x.get("hold", 0.0) == halten)[0]
		if schritt != "":
			a = a.duplicate()
			a["tp"] = schritt
		b.do_attack(a)

# Sichtbarer Schnitt an Ort und Stelle
func _hieb(b, an: String):
	b.rig.restart(an, 0.0, 2.2)
	b.rig.ap.seek(b.rig.length(an) * 0.3, true) # auch beim Verharren sieht man den Schwung
	A.at("knifeSlice", b.global_position, 0, randf_range(1.0, 1.4))

# ---------- Angriffe ----------
func fx(b, a: Dictionary):
	var p3: bool = b.phase == 3
	match a.fxn:
		"kunai":
			b.fan(5, 0.3, 24.0, 110.0, PALE, {"size": 0.1, "stretch": 5.0}, 1.2)
		"sturz":
			var n = [4, 6, 8][b.phase - 1]
			var at: Vector3 = b.global_position
			var off: float = b.yaw + PI / n
			for i in n:
				var ang = off + i * TAU / n
				_schnitt(b, at, b.clamp_arena(at + Vector3(sin(ang), 0, cos(ang)) * 16.0, 0.6), 1.5, 0.85 if b.phase == 1 else 1.3, 230.0)
		"sichel":
			# zwei stehende Sicheln, dann eine liegende
			var folge: Array = [true, true, false]
			if b.phase >= 2:
				folge = [true, false, true, false]
			if p3:
				folge = [true, true, false, true, false, false]
			var takt: float = 0.5 if not p3 else 0.4
			pause = folge.size() * takt + 0.3
			for i in folge.size():
				var f = func():
					var steht: bool = folge[i]
					var dir: Vector3 = b.ppos(0.2) - b.global_position
					b.face_now(dir)
					_hieb(b, "Sword_Regular_A" if i % 2 == 0 else "Sword_Regular_B")
					_welle(b, b.global_position + b.forward() * 1.0, b.forward(), steht, 17.0 if steht else 13.0, 230.0 if steht else 200.0)
					if p3 and steht:
						for s in [-0.38, 0.38]:
							_welle(b, b.global_position + b.forward() * 1.0, b.forward().rotated(Vector3.UP, s), true, 17.0, 230.0)
				if i == 0:
					f.call()
				else:
					b.later(i * takt, f)
		"blitzmal":
			b.follow([5, 8, 10][b.phase - 1], 0.34, 0.4, 2.1, 0.8, 210.0, "lightning")
			if p3:
				# der Kranz folgt erst, wenn die Male durch sind
				b.later(3.6, func(): b.ring(b.ppos(), 8, 5.0, 1.5, 1.1, 210.0, "lightning", randf() * TAU))
		"klone":
			var n = 4 if b.phase == 2 else 7
			pause = n * (0.42 if not p3 else 0.3) + 0.8
			var off = randf() * TAU
			for i in n:
				b.later(0.05 + i * (0.42 if not p3 else 0.3), func():
					var ziel: Vector3 = b.ppos(0.25)
					var ang = off + i * 2.4
					var d = Vector3(sin(ang), 0, cos(ang))
					_klon(b, b.clamp_arena(ziel + d * 8.0, 0.6), b.clamp_arena(ziel - d * 6.0, 0.6), 0.75, 220.0))
			# er selbst kommt zuletzt
			b.later(0.05 + n * (0.42 if not p3 else 0.3) + 0.5, func():
				_nachsetzen(b, 0.65, "back"))
		"schwerter":
			var n = 5 if b.phase == 2 else 8
			pause = 1.6
			for i in n:
				b.later(i * 0.3, func():
					_schwert(b, b.ppos(0.35), 0.85, 230.0)
					for k in (3 if not p3 else 5):
						var ang = randf() * TAU
						_schwert(b, b.clamp_arena(b.ppos() + Vector3(cos(ang), 0, sin(ang)) * randf_range(3.0, 11.0)), 0.85 + k * 0.05, 230.0))
		"himmel":
			var n = 1 if b.hp > b.max_hp * 0.5 else 2
			pause = 2.6 if n == 1 else 4.2
			for i in n:
				var f = func():
					var dir: Vector3 = b.ppos(0.25) - b.global_position
					dir.y = 0
					b.face_now(dir)
					_himmelsklinge(b, b.forward(), 1.25, 420.0)
					b.later(1.25, func():
						_hieb(b, "Sword_Heavy_B")
						for s in [-0.9, 0.9]:
							_welle(b, b.global_position, b.forward().rotated(Vector3.UP, s), true, 15.0, 240.0, BLUT))
				if i == 0:
					f.call()
				else:
					b.later(1.7, func():
						b.blink(b.ppos() + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 11.0, BLUT)
						f.call())
		"kaefig":
			pause = 4.4
			for k in 3:
				b.later(k * 1.25, func():
					var c: Vector3 = b.ppos()
					var luecke = randi() % 12
					b.ring(c, 12, 4.6, 1.5, 1.05, 260.0, "lightning", 0.0, [luecke, (luecke + 1) % 12, (luecke + 2) % 12])
					b.strike_at(c, 3.1, 1.75, 300.0, "lightning"))
			# erst wenn auch der letzte Einschlag (4.25 s) gefallen ist
			b.later(4.45, func():
				if b.state in ["chase", "strafe"]:
					b.blink(b.ppos() + b.player.forward() * 6.0, BLUT)
				_nachsetzen(b, 0.7))

# Aufgeladene Angriffe: er ist unangreifbar, solange sie laufen
func ward_start(b, node: Node3D):
	var c: Vector3 = b.center()
	var light = OmniLight3D.new()
	light.light_color = BOLT if b.phase < 3 else BLUT
	light.light_energy = 5.0
	light.omni_range = 12.0
	light.position.y = 3.0
	node.add_child(light)
	match b.atk.get("fxn", ""):
		"sturmkreis":
			_sturmkreis(b, c)
		"tausend":
			_tausend(b, c)
		"wirbel":
			_wirbel(b, c)
		"augenblick":
			_augenblick(b, c)

# Er schwebt in der Mitte, drei Blitzarme drehen sich um ihn
func _sturmkreis(b, c: Vector3):
	b.blink(c, PALE)
	b.lift_to(3.6, 0.8)
	var sinn = 1.0 if randf() < 0.5 else -1.0
	for i in 9:
		b.later(0.9 + i * 0.45, func():
			var body: Vector3 = b.global_position + Vector3(0, b.ward_lift + 1.1, 0)
			Fx.bolt(G.main.fx_root, body + Vector3(randf_range(-2, 2), 28.0, randf_range(-2, 2)), body, BOLT)
			G.main.cam_rig.shake(0.2)
			for arm in 3:
				var ang = arm * TAU / 3 + i * 0.3 * sinn
				for k in [4.5, 9.0, 13.5, 18.0]:
					b.strike_at(c + Vector3(sin(ang), 0, cos(ang)) * k, 1.9, 0.8, 250.0, "lightning")
			if i % 3 == 2:
				b.strike_at(b.ppos(0.3), 2.0, 0.85, 250.0, "lightning"))
	# erst wenn die letzten Blitze gefallen sind
	b.later(5.65, func():
		b.shockw(c, 26.0, 240.0, STURM, 15.0))

# Er verschwindet im Himmel, die Arena wird zu einem Netz aus Schnitten
func _tausend(b, c: Vector3):
	b.blink(c, PALE)
	b.lift_to(5.0, 0.7)
	b.later(0.8, func(): _fort(b, 4.8))
	var off = randf() * TAU
	for i in 12:
		b.later(1.1 + i * 0.3, func():
			var p: Vector3 = b.ppos(0.2) if i % 2 == 0 else b.clamp_arena(c + Vector3(randf_range(-12, 12), 0, randf_range(-12, 12)))
			_durch(b, p, off + i * 2.2, 60.0, 2.6, 1.0, 230.0, BLUT)
			A.at("drawKnife1", p, -4, 1.3 + i * 0.05))
	# Stern aus der Mitte: zwischen den Strahlen ist Platz
	b.later(5.3, func():
		b.lift_to(0.0, 0.2)
		_da(b, c, BLUT)
		_hieb(b, "Sword_Heavy_C")
		var dreh = randf() * TAU
		for k in 10:
			var ang = dreh + k * TAU / 10
			_schnitt(b, c + Vector3(sin(ang), 0, cos(ang)) * 1.5, c + Vector3(sin(ang), 0, cos(ang)) * 24.0, 2.6, 1.15, 320.0, BLUT)
		b.strike_at(c, 3.2, 1.15, 320.0, "slash"))
	b.later(6.85, func():
		_hieb(b, "Sword_Heavy_A")
		b.shockw(c, 26.0, 230.0, BLUT, 17.0)
		G.main.cam_rig.shake(0.6)
		pause = 3.0)

# Klingenwirbel: fünfmal quer durch die Arena, am Ende jeder Bahn eine Sichel
func _wirbel(b, c: Vector3):
	var off = randf() * TAU
	for i in 5:
		b.later(0.3 + i * 0.85, func():
			var p: Vector3 = b.ppos(0.2)
			var bahn = _durch(b, p, off + i * 1.9, 22.0, 2.4, 0.62, 260.0, BLUT)
			b.blink(bahn[0], BLUT)
			b.face_now(bahn[1] - bahn[0])
			b.rig.restart("Sword_Dash", 0.05, 0.25)
			b.later(0.62, func():
				_spur(bahn[0], bahn[1], BLUT)
				Fx.afterimage(G.main.fx_root, b.rig, BLUT)
				b.global_position = bahn[1]
				b.face_now(b.ppos() - b.global_position)
				_hieb(b, "Sword_Regular_A")
				_welle(b, b.global_position, b.forward(), true, 18.0, 230.0, BLUT)))
	b.later(4.7, func():
		# Finale: ein Kranz aus Sicheln, dazwischen Lücken
		b.blink(b.center(), BLUT)
		_hieb(b, "Sword_Heavy_C")
		var dreh = randf() * TAU
		for k in 8:
			var d = Vector3(sin(dreh + k * TAU / 8), 0, cos(dreh + k * TAU / 8))
			_welle(b, b.global_position + d, d, false, 11.0, 250.0, BLUT, 4.0)
		pause = 1.8)

# Sechs Schatten, drei Wellen, das Kreuz, der letzte Schnitt
func _augenblick(b, c: Vector3):
	b.blink(c, BLUT)
	b.lift_to(2.6, 0.6)
	G.main.hud.effect(b, "Ein einziger Augenblick", BLUT)
	var off = randf() * TAU
	for i in 6:
		b.later(0.6 + i * 0.36, func():
			var ziel: Vector3 = b.ppos(0.2)
			var ang = off + i * TAU / 6 * 2.5
			var d = Vector3(sin(ang), 0, cos(ang))
			_klon(b, b.clamp_arena(ziel + d * 9.0, 0.6), b.clamp_arena(ziel - d * 7.0, 0.6), 0.7, 240.0))
	for i in 3:
		b.later(3.4 + i * 0.75, func():
			b.shockw(c, 27.0, 240.0, BLUT, 13.0 + i * 2.0)
			A.at("thunder-1", c, 5, 0.6 + i * 0.12)
			G.main.cam_rig.shake(0.4))
	b.later(5.2, func():
		b.lift_to(0.0, 0.3)
		_fort(b, 3.6)
		var p: Vector3 = b.ppos()
		var w = randf() * TAU
		var quer = Vector3(cos(w), 0, -sin(w))
		for k in [-1, 0, 1]:
			_durch(b, p + quer * k * 6.0, w, 60.0, 2.8, 1.0, 300.0, BLUT))
	b.later(6.2, func():
		var p: Vector3 = b.ppos()
		var w = randf() * TAU
		for k in 2:
			_durch(b, p, w + k * PI / 2, 60.0, 3.0, 0.95, 320.0, BLUT))
	b.later(7.4, func():
		var q: Vector3 = b.ppos()
		b.strike_at(q, 5.5, 1.3, 420.0, "lightning")
		for k in 5:
			Fx.bolt(G.main.fx_root, q + Vector3(randf_range(-4, 4), 32, randf_range(-4, 4)), q + Vector3(cos(k * TAU / 5), 0, sin(k * TAU / 5)) * 5.0, BLUT)
		b.later(1.3, func():
			_da(b, q, BLUT)
			_hieb(b, "Sword_Heavy_B")
			b.shockw(q, 22.0, 260.0, BLUT, 16.0)
			G.main.cam_rig.shake(0.8)
			pause = 3.2))

func tick(b, delta):
	deflect_cd -= delta
	pause -= delta
	if pause > 0.0 and b.state != "attack":
		b.cd = maxf(b.cd, 0.25)
	# schnelle Schritte ziehen Nachbilder und Spuren
	var p: Vector3 = b.global_position
	if letzte != Vector3.INF and delta > 0.0 and b.rig.visible:
		var weg = p.distance_to(letzte)
		if weg > 1.6:
			_spur(letzte, p, STURM if b.phase < 3 else BLUT)
		bild_t -= delta
		if bild_t <= 0.0 and (weg / delta > 8.0 or (b.state == "attack" and b.atk.has("leap") and b.aphase < 2)):
			bild_t = 0.09
			Fx.afterimage(G.main.fx_root, b.rig, STURM if b.phase == 1 else (VIOLETT if b.phase == 2 else BLUT))
	letzte = p
	# Entladungen am Körper
	funke_t -= delta
	if funke_t <= 0.0 and b.rig.visible:
		funke_t = randf_range(0.5, 1.4) / b.phase
		if b.phase >= 2:
			var at = b.global_position + Vector3(randf_range(-1.6, 1.6), 0.05, randf_range(-1.6, 1.6))
			Fx.bolt(G.main.fx_root, b.global_position + Vector3(0, b.ward_lift + 1.3, 0), at, VIOLETT if b.phase == 2 else BLUT)
	# Gewitter ab Phase II: nur noch Kulisse am Rand der Arena, es trifft niemanden
	if b.phase >= 2 and not b.guarded:
		b.storm_t -= delta
		if b.storm_t <= 0:
			b.storm_t = randf_range(2.8, 4.0) if b.phase == 2 else randf_range(1.7, 2.6)
			var w: = randf() * TAU
			var rand: Vector3 = b.center() + Vector3(cos(w), 0, sin(w)) * (maxf(G.main.world.arena_radius, 14.0) + 6.0)
			Fx.bolt(G.main.fx_root, rand + Vector3(0, 26.0, 0), rand, VIOLETT if b.phase == 2 else BLUT)
			A.at("thunder-1", rand, -8, 0.6)
