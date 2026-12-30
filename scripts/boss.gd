class_name Boss
extends Enemy

const BM = preload("res://scripts/bosses/bmodels.gd")
const LevelEdits = preload("res://scripts/world/level_edits.gd")
const KITS: = {
	"glocke": preload("res://scripts/bosses/glocke.gd"),
	"mutter": preload("res://scripts/bosses/mutter.gd"),
	"frost": preload("res://scripts/bosses/frost.gd"),
	"prinz": preload("res://scripts/bosses/prinz.gd"),
	"koenig": preload("res://scripts/bosses/koenig.gd"),
	"klinge": preload("res://scripts/bosses/klinge.gd"),
	"geist": preload("res://scripts/bosses/geist.gd"),
	"zwillinge": preload("res://scripts/bosses/zwillinge.gd"),
	"wendel": preload("res://scripts/bosses/wendel.gd"),
	"drache": preload("res://scripts/bosses/drache.gd"),
}
# Diese Bosse enden mit einem Todesstoss (main.boss_finisher)
const FINISHERS: = ["koenig", "klinge", "frost"]

var id: = ""
var _themed: = false
var phase: = 1
var phases: = 2
var active: = false
var transitioning: = false
var pending: = false
var applied: = false
var aura: Node3D
var storm_t: = 3.0
var summons: Array = []
var kit
var gen: = 0
var attach_nodes: Array = []
var is_partner: = false
var partner: Boss = null
var main_boss: Boss = null
var kind: = ""
var life: = 0.0
var broken: = false
var finishing: = false
var finish_t: = 0.0
var marker: Node3D = null
var skip_req: = false
var mourned: = false
var away_t: = 0.0 # solange > 0 ist der Boss fort (Sprung in den Himmel)
# Aufladeangriffe mit "ward": unangreifbar, solange genau dieser Angriff laeuft
var guarded: = false
var ward_node: Node3D = null
var ward_lift: = 0.0 # Hoehe, auf die der Angriff den Boss hebt
var lift_tw: Tween = null
var ward_note_t: = 0.0
var offen: = 0 # noch ausstehende later()-Aufrufe
var part: = 0 # anvisierter Koerperteil (Drache: Kopf, linkes Bein, rechtes Bein)
# angekuendigter Schritt (Zustand "tp")
const TP_WARN: = 0.55
var tp_a: Dictionary = {}
var tp_ziel: = Vector3.ZERO

static func H(an: String, hit: Array, extra: = {}) -> Dictionary:
	var a = EnemyData.H(an, hit, extra)
	if not extra.has("p"):
		a["p"] = [1, 2]
	return a

static var over: = {}	# Änderungen aus dem Level-Editor je Boss

static func info(bid: String) -> Dictionary:
	var t = {
		# name, title, p2name, music, music2, runes, col, roar, card_sfx, bonfire, bonfire_title, glut, weapon, side
		"glocke": ["Vharok, der Glockenwächter", "Henker der stummen Stadt", "Vharok, Träger der zerbrochenen Glocke", "boss1", "boss1b", 6500, Color(1.0, 0.6, 0.25), "roar-4", "bell-3", "v_glocke", "Glockenplatz", 3, "", false],
		"mutter": ["Mater Seraphine, die Mutter der Gruft", "Sie, die die Atemzüge zählt", "Seraphine, der Engel aus Gebein", "boss4", "boss4b", 10000, Color(0.55, 0.95, 0.7), "roar-2", "magic-5", "g_mutter", "Wiege der Mutter", 4, "", false],
		"frost": ["Isolde, Klinge des ewigen Winters", "Letzte Leibwache der Mondkönigin", "Isolde, der Mondfrost", "boss2", "boss2b", 14000, Color(0.55, 0.8, 1.0), "ice-3", "ice-1", "m_teich", "Gefrorener Teich", 5, "frostblade", false],
		"prinz": ["Prinz Corvin, der Ungesehene", "Aldrics erstgeborener Sohn", "Corvin, das brennende Tier", "boss5", "boss5b", 24000, Color(1.0, 0.45, 0.12), "roar-1", "roar-3", "f_prinz", "Asche des Prinzen", 5, "ashbrand", false],
		"koenig": ["Aldric, der Aschenkönig", "Er, der die Sonne verschlang", "Aldric, König ohne Sonne", "boss3", "boss3b", 40000, Color(1.0, 0.75, 0.3), "roar-5", "thunder-1", "", "", 0, "", false],
		"klinge": ["Ren, die stille Klinge", "Hüter des Schreins im Flüsterwald", "Ren, der Sturm der Herbstblätter", "boss6", "boss6b", 12000, Color(0.9, 0.35, 0.3), "drawKnife1", "drawKnife1", "w_klinge", "Lichtung der stillen Klinge", 3, "katana", true],
		"geist": ["Rens Blitzgeist", "Was das Gewitter behalten hat", "Rens Blitzgeist, die tausend Schatten", "geist1", "boss3b", 30000, Color(0.6, 0.8, 1.0), "thunder-1", "thunder-1", "", "", 6, "", true],
		"wendel": ["Wendel, der Letzte der Torwache", "Er wartet noch auf den Befehl zum Öffnen", "Wendel, der Letzte der Torwache", "mini", "mini", 1500, Color(0.95, 0.7, 0.4), "roar-4", "bell-1", "", "", 1, "", false],
		"zwillinge": ["Kaspar und Melchior, die Sternwächter", "Die mit den verbrannten Augen", "Der letzte Sternwächter", "boss7", "boss7b", 20000, Color(0.6, 0.65, 1.0), "roar-3", "bell-1", "p_zwillinge", "Gipfel der Sternwächter", 4, "", true],
		"drache": ["Der Schattendrache", "Wächter der Schattenkluft", "Der Schattendrache, entfesselt", "boss4", "boss4b", 20000, Color(0.55, 0.7, 1.0), "roar-5", "thunder-1", "k_drache", "Drachenhort", 4, "", true],
	}
	if not t.has(bid):
		return {}
	var v = t[bid]
	var r = {"name": v[0], "title": v[1], "p2name": v[2], "music": v[3], "music2": v[4], "runes": v[5], "col": v[6], "roar": v[7], "card_sfx": v[8], "bonfire": v[9], "bonfire_title": v[10], "glut": v[11], "weapon": v[12], "side": v[13], "flag": "boss_" + bid, "phases": 2, "finisher": FINISHERS.has(bid)}
	if bid == "wendel":
		r.phases = 1
	if bid == "koenig":
		r.phases = 3
		r["p3name"] = "Die gefangene Sonne"
		r["music3"] = "boss3c"
	if bid == "geist":
		r.phases = 3
		r["p3name"] = "Ren, Herz des Sturms"
		r["music3"] = "boss7b"
	var o: Dictionary = over.get(bid, {})
	for k in ["name", "runes", "glut"]:
		if o.has(k):
			r[k] = o[k]
	if o.has("name"):
		r.p2name = o.name
		if r.has("p3name"):
			r.p3name = o.name
	return r

func init_boss(bid: String):
	id = bid
	type = bid
	kit = KITS[bid].new()
	phases = info(bid).phases
	d = {"runes": 0, "sight": 60.0, "parry_resist": 1, "idle": "Sword_Idle", "walk_an": "Walk_Fwd", "run_an": "Jog_Fwd", "weapon": ""}
	d.merge(kit.stats(), true)
	d["name"] = info(bid).name
	d["attacks"] = kit.attacks(self)
	LevelEdits.tune(d, over.get(bid, {}))

func attack_pool() -> Array:
	var frei: bool = kit.has_method("erlaubt")
	return d.attacks.filter( func(a): return a.p.has(phase) and (not frei or kit.erlaubt(self, a)))

func _ready():
	if not is_partner:
		add_to_group("boss")
	super._ready()
	var rim = OmniLight3D.new()
	rim.light_color = info(id).col.lerp(Color.WHITE, 0.4)
	rim.light_energy = 2.4
	rim.omni_range = 6.5
	rim.position = Vector3(0, height * 0.9, 1.9)
	add_child(rim)
	aura = Node3D.new()
	add_child(aura)
	leash = 9999.0
	set_state("dormant")
	kit.ready(self)

func sees_player() -> bool:
	return false

func alert():
	if active:
		aggro = true

func activate():
	active = true
	aggro = true
	set_state("chase")
	cd = 1.0
	if partner and is_instance_valid(partner):
		partner.activate()
		partner.cd = 2.6

func _brain(delta, to: Vector3, dist: float):
	if state == "dormant":
		rig.play(d.idle, 0.3)
		return
	if transitioning or broken or (away_t > 0.0 and state != "attack"):
		return
	if state == "return" or (player.dead and state != "attack"):
		set_state("chase")
		rig.play(d.idle, 0.3)
		return
	if active and pending and state != "crit":
		_begin_transition()
		return
	if state == "tp":
		_tp_warten(delta, to)
		kit.tick(self, delta)
		return
	var k = _director()
	if active and state in ["chase", "strafe"] and k and k.waits(self):
		k.wait_move(self, delta, to, dist)
	else:
		super._brain(delta, to, dist)
	if active:
		kit.tick(self, delta)

# Erst die Ankuendigung am Zielort, dann der Schritt und sofort der Hieb
func _tp_vorlauf(a: Dictionary) -> bool:
	if not kit.has_method("tp_warnung"):
		return false
	tp_a = a
	tp_ziel = _tp_ziel(a.tp)
	set_state("tp")
	rig.set_trail(false)
	kit.tp_warnung(self, tp_ziel)
	return true

func _tp_warten(delta: float, to: Vector3):
	face_dir(to, 4.0, delta)
	rig.play(d.idle, 0.15)
	if st >= TP_WARN:
		_tp_sprung(tp_ziel)
		start_attack(tp_a, 0.14)

# Waehrend man ihn nicht treffen kann, erholt sich seine Haltung nur wenig (Kit: haltung_wehr)
func tick_poise(delta: float):
	var rate = kit.get("haltung_wehr")
	if rate != null and (guarded or not rig.visible):
		if state in ["parried", "crit"]:
			return
		if poise_timer > 0.0:
			poise_timer -= delta
		else:
			poise = min(max_poise, poise + max_poise * rate * delta)
		return
	super.tick_poise(delta)

# Beim Doppelboss entscheidet die Taktik des Hauptbosses, wer angreifen darf
func _director():
	var b: Boss = main_boss if is_partner else self
	if is_instance_valid(b) and b.kit.has_method("waits"):
		return b.kit
	return null

func _choose_attack(dist: float, to: Vector3) -> bool:
	var k = _director()
	if k and k.waits(self):
		return false
	return super._choose_attack(dist, to)

func _physics_process(delta):
	if player == null:
		return
	if netp:
		super._physics_process(delta)
		_update_ward()
		return
	away_t -= delta
	if skip_req:
		_do_skip()
	var h0: float = rig.position.y
	ward_note_t -= delta
	super._physics_process(delta)
	_update_ward()
	if dead:
		return
	if player.dead and not mourned:
		# Nach dem Tod des Spielers: Angriff abbrechen, nichts bleibt in der Luft oder unsichtbar
		mourned = true
		gen += 1
		chain = null
		atk = {}
		rig.set_trail(false)
		if not broken and state not in ["dormant", "crit"]:
			set_state("chase")
		recover()
	elif not player.dead:
		mourned = false
	if broken:
		rig.position.y = move_toward(h0, 0.0, delta * 9.0)
		if finishing:
			# Sicherung: wurde die Zwischensequenz nie gestartet, darf man es erneut versuchen
			finish_t = 0.0 if (G.main.get("busy") == true or G.main.cine.running) else finish_t + delta
			if finish_t > 3.0:
				finishing = false
		return
	if state != "attack":
		# sanft herunterkommen statt zu springen
		var base: float = d.float if d.has("float") else 0.0
		if d.has("float"):
			base *= 1.0 + 0.5 * sin(Time.get_ticks_msec() * 0.003)
		rig.position.y = move_toward(h0, base, delta * 14.0)
	elif not atk.has("leap") and not atk.get("flug", false):
		rig.position.y = lerp(h0, float(d.get("float", 0.0)), min(1.0, delta * 8.0))
	if ward_lift > 0.01:
		rig.position.y = ward_lift
	_unperch(delta)

# Ein Angriff beginnt: das Kit richtet besondere Angriffe ein (Drache: Flugangriffe)
func start_attack(a: Dictionary, blend: = 0.12):
	super.start_attack(a, blend)
	if kit and kit.has_method("start_attack"):
		kit.start_attack(self, a)

# Der Drache schnappt beim Angriffsbeginn nicht mit der Blickrichtung um
func _attack_face():
	if d.get("dragon", false):
		return
	super._attack_face()

func _update_ward():
	var want: bool = not dead and not broken and not transitioning and state == "attack" and atk.get("ward", false)
	if guarded and ward_node and is_instance_valid(ward_node):
		ward_node.global_position = global_position # z. B. beim Sprung in die Mitte
	if want == guarded:
		return
	guarded = want
	if want:
		ward_node = Node3D.new()
		G.main.fx_root.add_child(ward_node)
		ward_node.global_position = global_position
		if kit.has_method("ward_start"):
			kit.ward_start(self, ward_node)
	else:
		end_ward()

func end_ward():
	guarded = false
	lift_to(0.0, 0.45)
	if ward_node and is_instance_valid(ward_node):
		var n: = ward_node
		var tw: = n.create_tween()
		tw.tween_property(n, "position:y", n.position.y - 4.5, 0.7).set_ease(Tween.EASE_IN)
		tw.tween_callback(n.queue_free)
	ward_node = null

func lift_to(y: float, t: float):
	if lift_tw and lift_tw.is_valid():
		lift_tw.kill()
	lift_tw = create_tween()
	lift_tw.tween_property(self, "ward_lift", y, t).set_trans(Tween.TRANS_SINE)

# Treffer prallen sichtbar ab, damit klar ist: jetzt nicht
func _ward_bounce(from):
	if ward_note_t > 0.0:
		return
	ward_note_t = 0.35
	var at: = global_position + Vector3(0, height * 0.5 + ward_lift, 0)
	if from and is_instance_valid(from):
		at += (from.global_position - global_position).normalized() * (radius + 0.5)
	Fx.burst(G.main.fx_root, at, Color(0.8, 0.9, 1.0), 24, 5.0, 0.06, 0.35)
	A.at("impactGlass_heavy_000", at, -2, 1.5)
	G.main.hud.effect(self, "Unangreifbar", Color(0.8, 0.9, 1.0))

# Steht der Boss nur mit dem Rand der Kapsel auf etwas (Trümmer, Sockel), rutscht er herunter
var perch_t: = 0.0
func _unperch(delta: float):
	var w = G.main.world
	var held: = false
	if state != "attack" and w.arena_radius > 0.0 and is_on_floor():
		var q = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.3, 0), global_position + Vector3(0, -0.5, 0), 1)
		held = get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	if not held:
		perch_t = 0.0
		return
	perch_t += delta
	if perch_t > 0.4:
		var c: Vector3 = w.arena_center - global_position
		c.y = 0
		global_position += (c.normalized() if c.length() > 0.5 else forward()) * delta * 4.0

# Nach Abbruch eines Angriffs wieder sichtbar und angreifbar
func recover():
	away_t = 0.0
	if not rig.visible:
		rig.visible = true
		collision_layer = 4

# Mittelpunkt fuer Kamera und Anvisieren (Kit kann ihn verlegen, z. B. an die Koerpermitte des Drachen)
func lock_point() -> Vector3:
	if kit and kit.has_method("lock_point"):
		return kit.lock_point(self)
	return super.lock_point()

# Zielwechsel am selben Gegner (Drache: Kopf / linkes Bein / rechtes Bein)
func switch_part(dir: int) -> bool:
	if kit and kit.has_method("switch_part"):
		kit.switch_part(self, dir)
		return true
	return false

func reset_part():
	if kit and kit.has_method("reset_part"):
		kit.reset_part(self)

# Zuschlag zum Kameraabstand (Kit: cam_dist)
func cam_extra() -> float:
	if kit and kit.has_method("cam_dist"):
		return kit.cam_dist()
	return 0.0

# Der Drache hat eine eigene Trefferform entlang seines Koerpers (Kit: target_arc/in_arc)
func target_arc(from, reach: float, arc: float) -> bool:
	if kit and kit.has_method("target_arc"):
		return kit.target_arc(self, from, reach, arc)
	var d: Vector3 = global_position - from.global_position
	if abs(d.y) > 2.6:
		return false
	d.y = 0
	var dist = d.length() - radius
	if dist > reach:
		return false
	if dist < 0.35:
		return true
	return rad_to_deg(from.forward().angle_to(d.normalized())) <= arc

func in_arc(t, reach: float, arc: float) -> bool:
	if kit and kit.has_method("in_arc"):
		return kit.in_arc(self, t, reach, arc)
	return super.in_arc(t, reach, arc)

func push_spheres(pos: Vector3) -> Array:
	if kit and kit.has_method("push_spheres"):
		return kit.push_spheres(self, pos)
	return []

# Alle Koerperkugeln eines grossen Gegners (Drache) fuer das Herausdruecken des Spielers
func body_spheres() -> Array:
	if kit and kit.has_method("body_spheres"):
		return kit.body_spheres(self)
	return []

# Unparierbare Angriffe zeigen ihre rote Warnung ueber das Kit (Drache: am Kopf)
func _start_red():
	if kit and kit.has_method("start_red"):
		kit.start_red(self)
	else:
		super._start_red()

func _end_red():
	if kit and kit.has_method("end_red"):
		kit.end_red(self)
	else:
		super._end_red()

func receive_hit(from, dmg: float, poise_dmg: float, parryable: bool, inf: = {}):
	var owner_b: Boss = main_boss if is_partner else self
	if not is_instance_valid(owner_b) or not owner_b.active or owner_b.transitioning or owner_b.pending or owner_b.broken or not rig.visible:
		return
	if owner_b.guarded or guarded:
		_ward_bounce(from)
		return
	if not netp and kit.has_method("intercept") and kit.intercept(self, from, inf):
		return
	super.receive_hit(from, dmg, poise_dmg, parryable, inf)

# Schwellen, bei denen die naechste Phase beginnt (Anteil der Lebensleiste)
func _threshold() -> float:
	if phases == 3:
		return 0.5 if phase == 1 else 0.0
	return 0.55

func _apply_damage(dmg: float, from):
	if is_partner:
		main_boss.kit.duo_damage(main_boss, self, dmg, from)
		return
	if kit.has_method("duo_damage") and phase == 1:
		kit.duo_damage(self, self, dmg, from)
		return
	if broken:
		return
	if phase >= phases and FINISHERS.has(id) and not dead and hp - dmg <= 0.0:
		last_hurt = 0.0
		enter_broken()
		return
	if phase < phases and not transitioning:
		var limit = max(1.0, max_hp * _threshold())
		if hp - dmg <= limit:
			dmg = max(0.0, hp - limit)
			pending = true
			gen += 1
	super._apply_damage(dmg, from)

# Brand zieht einem Boss Leben ab, beendet aber nie selbst eine Phase
func _apply_burn(v: float):
	if guarded or is_partner or kit.has_method("duo_damage") or broken or transitioning or pending:
		return
	hp = max(max_hp * (_threshold() if phase < phases else 0.0) + 2.0, hp - v)
	last_hurt = 0.0

func _begin_transition():
	pending = false
	transitioning = true
	applied = false
	gen += 1
	chain = null
	atk = {}
	rig.set_trail(false)
	rig.position.y = 0.0
	move_vel = Vector3.ZERO
	recover()
	end_ward()
	ward_lift = 0.0
	settle()
	set_state("chase")
	if Net.active:
		Net.sync.phase(self)
	G.main.boss_phase_cinematic(self)
	# Sicherung: ohne Einstellungen wuerde die Zwischensequenz nie enden
	if G.main.cine.shots.is_empty():
		G.main.cine.finished.emit.call_deferred()

# Wird von der Zwischensequenz aufgerufen: schaltet phase weiter und zeigt die neue Gestalt.
func apply_phase_look():
	if applied:
		return
	applied = true
	phase += 1
	d.aggr = d.aggr * 0.7
	max_poise *= 1.15
	poise = max_poise
	d.run *= 1.12
	d.walk *= 1.12
	d.name = info(id).p3name if phase == 3 else info(id).p2name
	for a in d.attacks:
		a.erase("ready")
	for c in aura.get_children():
		c.queue_free()
	_themed = false
	kit.look(self)
	if not _themed and String(over.get(id, {}).get("theme%d" % phase, "")) != "":
		theme("")
	var w = G.main.world
	if w.has_method("show_phase"):
		w.show_phase(id, phase)

func end_transition():
	if not applied:
		apply_phase_look()
	transitioning = false
	cd = 1.2
	set_state("chase")

func on_attack_fx(a: Dictionary):
	super.on_attack_fx(a)
	if a.has("fxn"):
		kit.fx(self, a)

# ---------- Todesstoss ----------
func enter_broken():
	broken = true
	finishing = false
	pending = false
	hp = 0.0
	gen += 1
	chain = null
	atk = {}
	move_vel = Vector3.ZERO
	push = Vector3.ZERO
	recover()
	if G.main.has_method("_clear_fx"):
		G.main._clear_fx()
	for e in summons:
		if is_instance_valid(e) and not e.dead:
			e.die()
	_end_red()
	rig.set_trail(false)
	settle()
	set_state("broken")
	rig.restart("Fixing_Kneeling", 0.35, 0.25)
	A.at("impactBell_heavy_000", global_position, 4, 0.7)
	A.at("impactGlass_heavy_000", global_position, -2, 0.6)
	_make_marker()

func _make_marker():
	marker = Node3D.new()
	add_child(marker)
	marker.position = Vector3(0, height * 0.55, 0)
	for x in [[0.55, Color(1.0, 0.02, 0.0, 0.75), 1], [0.2, Color(1.0, 0.35, 0.25, 1.0), 2]]:
		var mi = MeshInstance3D.new()
		var q = QuadMesh.new()
		q.size = Vector2.ONE * x[0] * clampf(height / 1.9, 1.0, 3.5)
		var m = Fx.flat(x[1])
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = Lib.tex("soft.png")
		m.no_depth_test = true
		m.render_priority = x[2]
		q.material = m
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(mi)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.05, 0.02)
	l.light_energy = 3.0
	l.omni_range = 4.0
	marker.add_child(l)
	var tw = marker.create_tween().set_loops()
	tw.tween_property(marker, "scale", Vector3.ONE * 1.35, 0.45)
	tw.tween_property(marker, "scale", Vector3.ONE, 0.45)

# Der Punkt sitzt immer auf der Seite des Spielers, vor dem Koerper
func _process(_delta):
	if marker and player:
		var dir = player.global_position - global_position
		dir.y = 0
		marker.global_position = global_position + Vector3(0, height * 0.5, 0) + dir.normalized() * (radius + 0.1)

func _drop_marker():
	if marker:
		marker.queue_free()
		marker = null

func can_finish() -> bool:
	return broken and not dead and not finishing

# Von main.boss_finisher nach der Zwischensequenz aufgerufen
func finish():
	if dead:
		return
	broken = false
	hp = 0
	die()

# Parierfenster: ein goldener Ring zieht sich um den Boss zusammen.
# Wenn er sich schliesst, trifft der Schlag.
func deflected():
	if not broken:
		_parry_flash()
		super.deflected()

# Gelungene Parade an einem Boss: ein tiefer Stahlschlag und ein kurzer, warmer
# Schein. Die Funken kommen vom Spieler selbst (player._deflect).
func _parry_flash():
	if dead:
		return
	var at: Vector3 = player.global_position.lerp(global_position, 0.3) + Vector3(0, 1.3, 0)
	Fx.burst(G.main.fx_root, at, Color(0.8, 0.3, 0.08), 12, 3.0, 0.03, 0.7, true, -7.0)
	var l: = OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.25)
	l.light_energy = 2.2
	l.omni_range = 4.5
	G.main.fx_root.add_child(l)
	l.global_position = at
	var tw: = l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.22)
	tw.tween_callback(l.queue_free)
	A.play("impactBell_heavy_000", -7, 0.7)

func receive_critical(from, dmg: float):
	if broken:
		return
	super.receive_critical(from, dmg)

# ---------- Entwicklermodus: naechste Phase ----------
func dev_skip_phase():
	var b: Boss = main_boss if is_partner else self
	if not G.cfg.get("dev", false) or b.dead or not b.active or b.transitioning or b.pending or b.finishing:
		return
	b.skip_req = true # ausgefuehrt im naechsten Physikschritt, also erst nach der Pause

func _do_skip():
	skip_req = false
	if dead or transitioning or pending:
		return
	if broken:
		finish()
	elif partner and is_instance_valid(partner) and phase == 1:
		kit.duo_damage(self, partner, 1000000.0, player)
	else:
		_apply_damage(hp + 1.0, player)

# ---------- Bausteine fuer die Angriffe ----------
func later(t: float, f: Callable):
	var g = gen
	var owner_b: Boss = main_boss if is_partner else self
	var og = owner_b.gen
	var tw = create_tween()
	offen += 1
	tw.tween_interval(max(0.001, t))
	tw.tween_callback( func():
		offen -= 1
		if not dead and not player.dead and g == gen and is_instance_valid(owner_b) and og == owner_b.gen:
			if Net.active:
				Net.scope += 1
				f.call()
				Net.scope -= 1
			else:
				f.call())

func ground(p: Vector3) -> Vector3:
	p.y = global_position.y
	return p

func ppos(lead: = 0.0) -> Vector3:
	return ground(player.global_position + player.velocity * lead)

func center() -> Vector3:
	var w = G.main.world
	return ground(w.arena_center) if w.arena_radius > 0.0 else global_position

func clamp_arena(p: Vector3, margin: = 1.5) -> Vector3:
	var w = G.main.world
	margin = max(margin, radius + 0.4)
	if w.arena_radius > 0.0:
		var off = p - w.arena_center
		off.y = 0
		p = w.arena_center + off.limit_length(max(1.0, w.arena_radius - margin))
	return ground(p)

func strike_at(p: Vector3, r: float, delay: float, dmg: float, k: String):
	Fx.strike(G.main.fx_root, p, r, delay, dmg, self, k)

func ring(c: Vector3, n: int, rad: float, r: float, delay: float, dmg: float, k: String, off: = 0.0, skip: = []):
	for i in n:
		if skip.has(i):
			continue
		var a = i * TAU / n + off
		strike_at(c + Vector3(cos(a), 0, sin(a)) * rad, r, delay, dmg, k)

func line(from: Vector3, dir: Vector3, n: int, step: float, r: float, delay: float, dstep: float, dmg: float, k: String):
	for i in range(1, n + 1):
		strike_at(from + dir * (i * step), r, delay + i * dstep, dmg, k)

func follow(n: int, every: float, lead: float, r: float, delay: float, dmg: float, k: String, t0: = 0.0):
	for i in n:
		later(t0 + every * i + 0.001, func(): strike_at(ppos(lead), r, delay, dmg, k))

func rain(n: int, area: float, every: float, r: float, delay: float, dmg: float, k: String, nth: = 4):
	for i in n:
		later(every * i + 0.001, func():
			var q = ppos() if i % nth == 0 else center() + Vector3(randf_range(-area, area), 0, randf_range(-area, area))
			strike_at(q, r, delay, dmg, k))

func shockw(pos: Vector3, max_r: float, dmg: float, col: Color, speed: = 14.0):
	Fx.shockwave(G.main.fx_root, pos, max_r, dmg, self, col, speed)

func orb(from: Vector3, vel: Vector3, dmg: float, col: Color, o: = {}):
	var opts = {"dmg": dmg, "poise": 18.0, "owner": self, "color": col, "size": 0.3}
	opts.merge(o, true)
	Fx.projectile(G.main.fx_root, from, vel, opts)

func fan(n: int, spread: float, speed: float, dmg: float, col: Color, o: = {}, y: = 1.2):
	var from = global_position + Vector3(0, y, 0) + forward() * (radius + 0.3)
	var dir = (player.global_position + Vector3(0, 1.0, 0) - from).normalized()
	for i in n:
		var a = 0.0 if n == 1 else lerp(-spread, spread, float(i) / (n - 1))
		orb(from, dir.rotated(Vector3.UP, a) * speed, dmg, col, o)

func blink(p: Vector3, col: Color):
	Fx.afterimage(G.main.fx_root, rig, col)
	Fx.burst(G.main.fx_root, global_position + Vector3(0, 1.0, 0), col, 25, 3.0, 0.08, 0.4, true, 0.0)
	global_position = clamp_arena(p)
	face_now(player.global_position - global_position)
	A.at("whoosh-2", global_position, 2, 1.5)

func summon(t: String, n: int, hp_v: float):
	summons = summons.filter( func(e): return is_instance_valid(e) and not e.dead)
	for i in n - summons.size():
		var a = randf() * TAU
		var e = Enemy.new()
		e.init_type(t)
		e.d.runes = 0
		e.d.hp = hp_v
		e.d.erase("drop")
		e.position = clamp_arena(global_position + Vector3(cos(a), 0, sin(a)) * 5.0)
		G.main.world.add_child(e)
		e.leash = 9999.0
		e.rise()
		summons.append(e)
		if Net.active:
			Net.sync.summoned(e)

# Die Kulisse je Phase lässt sich im Level-Editor ersetzen ("theme2", "theme3")
func theme(t: String):
	_themed = true
	if has_meta("no_theme"):
		return
	var own: = String(over.get(id, {}).get("theme%d" % phase, ""))
	if own != "":
		t = own
	var w = G.main.world
	if t == "none":
		if w.has_method("reset_arena_theme"):
			w.reset_arena_theme()
		return
	if w.has_method("arena_theme"):
		w.arena_theme(t)

func attach(bone: String, n: String, off: = Vector3.ZERO, scl: = 1.0, rot: = Vector3.ZERO, override: = {}) -> Node3D:
	var node = BM.attach(rig, bone, n, off, scl, rot, override)
	attach_nodes.append(node)
	return node

func hide_pieces(names: Array):
	for p in rig.pieces:
		if is_instance_valid(p) and names.has(String(p.name)):
			p.visible = false

func glow(col: Color, energy: float, rng: float, y: float, n: = 0, spread: = 1.2, size: = 0.07):
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.position.y = y
	aura.add_child(l)
	if n > 0:
		var p = Fx.particles(Color(col.r, col.g, col.b, 0.85), n, size * 1.15, 1.9, true, "spark.png")
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = spread
		p.gravity = Vector3(0, 0.7, 0)
		p.position.y = y * 0.6
		aura.add_child(p)
		# Additiver Aura-Ring zu Fuessen des Gegners
		var ring = Fx.rune_ring(aura, global_position, spread + 1.1, Color(col.r, col.g, col.b, 0.55), 0.08)
		ring.position.y = 0.06

func resize(scl: float, r: float, h: float):
	scl_to(scl)
	radius = r
	height = h
	for c in get_children():
		if c is CollisionShape3D:
			var cap = CapsuleShape3D.new()
			cap.radius = r
			cap.height = max(h, r * 2.0)
			c.shape = cap
			c.position.y = cap.height / 2.0

func scl_to(s: float):
	scl = s
	rig.scale = Vector3.ONE * s

func die():
	if dead:
		return
	gen += 1
	broken = false
	_drop_marker()
	end_ward()
	ward_lift = 0.0
	recover()
	super.die()
	active = false
	for c in aura.get_children():
		c.queue_free()
	for e in summons:
		if is_instance_valid(e) and not e.dead:
			e.die()
	if partner and is_instance_valid(partner):
		partner.queue_free()
		partner = null
	rig.restart("Death01", 0.1, 0.45)
	if not is_partner:
		G.main.boss_defeated(self)
