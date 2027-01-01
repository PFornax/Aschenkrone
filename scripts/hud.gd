class_name Hud
extends CanvasLayer


var c: Control
# Leisten, Plätze und Runen liegen auf einer eigenen Ebene und blenden sich aus,
# solange weder gekämpft noch etwas davon benutzt wird.
var stats: Control
const STATS_HOLD: = 4.0
var stats_t: = 0.0
var stats_sig: Array = []
var icons: = {}
var font: Font
var title_font: Font
var msg_text: = ""
var msg_t: = 0.0
var sub_text: = ""
var sub_t: = 0.0
var banner_text: = ""
var banner_sub: = ""
var banner_t: = 0.0
var banner_dur: = 4.0
var banner_col: = Color(0.95, 0.9, 0.75)
var hurt_t: = 0.0
var mp_flash: = 0.0
var splats: Array = []
var trail_hp: = 1.0
var boss_trail: = 1.0
# Nachlaufender Lebensbalken fuer normale Gegner und Minibosse (Instanz-ID -> Anteil)
var enemy_trails: = {}
# Kurze Schriftzuege ueber Gegnern (Schwaeche, Brand ...)
var effects: Array = []
var shown_runes: = 0.0
var fade: ColorRect
var help_t: = 0.0
var hint_text: = ""
var hint_t: = 0.0
var hint_dur: = 0.0

const GOLD: = Color(0.70, 0.59, 0.38)
const GOLD_DIM: = Color(0.46, 0.40, 0.29)
const PANEL: = Color(0.04, 0.035, 0.03, 0.72)

func _ready():
	layer = 5
	font = UI.BODY_FONT
	title_font = UI.TITLE_FONT
	c = Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.draw.connect(_draw_hud)
	stats = Control.new()
	stats.set_anchors_preset(Control.PRESET_FULL_RECT)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.modulate.a = 0.0
	add_child(stats)
	stats.draw.connect(_draw_stats)
	var fl = CanvasLayer.new()
	fl.layer = 15
	add_child(fl)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(fade)

func fade_to(a: float, t: = 0.5):
	var tw = create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(fade, "color:a", a, t)
	await tw.finished

# Alles, was sich am Status ändern kann: jede Änderung holt die Anzeige kurz zurück.
func _stats_signature(p) -> Array:
	var S = G.S
	var sel: String = S.get("item_sel", "")
	var buffs: = []
	for k in G.buffs:
		buffs.append(G.buffs[k] > 0)
	return [ceili(p.hp), floori(p.mp), p.stamina < p.max_stamina - 1.0, p.flask_hp, p.flask_mp, S.flask_sel,
		S.spell, S.weapon, S.shield, sel, Items.count(sel) if sel != "" else 0, S.knives, S.runes, p.slow > 0, buffs]

func _fade_stats(delta: float, m):
	var p = m.player
	if not m.menus.open:
		stats_t -= delta
	var sig: = _stats_signature(p)
	if sig != stats_sig:
		stats_sig = sig
		stats_t = STATS_HOLD
	# auch ein vergeblicher Tastendruck (leere Flasche, kein Mana) zeigt, warum nichts passiert
	if p.control:
		for a in ["use", "swap", "item", "item_next", "skill", "art", "knife"]:
			if Input.is_action_just_pressed(a):
				stats_t = STATS_HOLD
	if p.in_combat():
		stats_t = max(stats_t, 1.0)
	var target: = 1.0 if stats_t > 0.0 else 0.0
	stats.modulate.a = move_toward(stats.modulate.a, target, delta * (7.0 if target > 0.5 else 1.6))

func subtitle(text: String, t: = 2.5):
	if Net.scope > 0:
		Net.sync.fx("subtitle", [text, t])
	sub_text = text
	sub_t = t

func notify(text: String, t: = 3.0):
	msg_text = text
	msg_t = t

func banner(text: String, sub: = "", dur: = 4.0, col: = Color(0.95, 0.9, 0.75)):
	banner_text = text
	banner_sub = sub
	banner_t = 0.0
	banner_dur = dur
	banner_col = col

# Lehrtafel des Gräberfelds: bleibt lange genug zum Lesen stehen.
func hint(text: String):
	if text != hint_text or hint_t >= hint_dur:
		hint_t = 0.0
		A.play("select_001", -10, 0.7)
	else:
		hint_t = min(hint_t, 0.4)
	hint_text = text
	hint_dur = clamp(3.0 + text.length() * 0.065, 5.0, 12.0)

func _draw_hint(s: Vector2):
	if hint_t >= hint_dur or hint_text == "":
		return
	var a: float = clamp(min(hint_t / 0.35, (hint_dur - hint_t) / 0.6), 0.0, 1.0)
	var w: float = min(720.0, s.x - 80.0)
	var shown: = C.fmt(G.t(hint_text))
	var th: = font.get_multiline_string_size(shown, HORIZONTAL_ALIGNMENT_CENTER, w - 48.0, 20).y
	var r: = Rect2(s.x / 2 - w / 2, 172, w, th + 28)
	c.draw_style_box(UI.panel(), r.grow_individual(34, 10, 34, 10)) if a > 0.5 else UI.band(c, r, a)
	c.draw_multiline_string(font, r.position + Vector2(24, 34), shown, HORIZONTAL_ALIGNMENT_CENTER, w - 48.0, 20, -1, Color(0.95, 0.91, 0.8, a))

func hurt():
	hurt_t = 0.5
	# Blutspritzer am Bildschirmrand (Koordinaten 0..1)
	for k in 4:
		var q = Vector2(randf(), randf())
		if randi() % 2 == 0:
			q.x = randf() * 0.16 if randi() % 2 == 0 else 1.0 - randf() * 0.16
		else:
			q.y = randf() * 0.18 if randi() % 2 == 0 else 1.0 - randf() * 0.18
		var drops = []
		for i in 9:
			var d = Vector2.from_angle(randf() * TAU) * randf_range(8.0, 70.0)
			drops.append([d, randf_range(2.0, 9.0) * (1.0 - d.length() / 110.0)])
		splats.append({"p": q, "r": randf_range(12.0, 30.0), "t": 2.2, "drops": drops})
	while splats.size() > 20:
		splats.pop_front()

func effect(target: Node3D, text: String, col: Color):
	for e in effects:
		if e.target == target and e.text == text and e.t > 0.3:
			return
	effects.append({"target": target, "text": text, "col": col, "t": 1.4})
	while effects.size() > 8:
		effects.pop_front()

func flash_mp():
	mp_flash = 0.6


func icon(mesh: String, override: = {}, key: = "", tilt: = 0.75) -> Texture2D:
	if key == "":
		key = mesh
	if icons.has(key):
		return icons[key].get_texture()
	var vp = SubViewport.new()
	vp.size = Vector2i(160, 160)
	vp.own_world_3d = true
	vp.transparent_bg = true
	add_child(vp)
	var holder = Node3D.new()
	vp.add_child(holder)
	var mi = Lib.prop(mesh, override)
	holder.add_child(mi)
	var bb = mi.mesh.get_aabb()
	mi.position = - bb.get_center()
	holder.rotation = Vector3(0, 0.35, - tilt)
	var cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var ext = max(bb.size.x, bb.size.y)
	cam.size = ext * (0.8 if tilt > 0.3 else 1.15)
	var env = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.ambient_light_energy = 1.0
	cam.environment = env
	cam.position = Vector3(0, 0, 4)
	vp.add_child(cam)
	var l = DirectionalLight3D.new()
	l.rotation = Vector3(-0.6, 0.6, 0)
	l.light_energy = 4.5
	vp.add_child(l)
	var l2 = DirectionalLight3D.new()
	l2.rotation = Vector3(0.3, -1.2, 0)
	l2.light_energy = 2.5
	l2.light_color = Color(0.7, 0.8, 1.0)
	vp.add_child(l2)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	icons[key] = vp
	return vp.get_texture()

func _process(delta):
	var m = G.main
	visible = m != null and m.in_game and not m.cine.running
	# solange ein Menü offen ist, warten Meldung und Banner
	if m == null or m.menus == null or not m.menus.open:
		msg_t -= delta
		banner_t += delta
	sub_t -= delta
	hurt_t -= delta
	mp_flash -= delta
	for sp in splats:
		sp.t -= delta
	splats = splats.filter(func(x): return x.t > 0)
	help_t -= delta
	for e in effects:
		e.t -= delta
	effects = effects.filter(func(x): return x.t > 0 and is_instance_valid(x.target))
	if m != null and visible and not m.busy and (m.cam_rig == null or m.cam_rig.rest_k <= 0.0):
		hint_t += delta
	if visible and m.player:
		var p = m.player
		var f = clamp(p.hp / p.max_hp, 0.0, 1.0)
		trail_hp = max(f, move_toward(trail_hp, f, delta * 0.35))
		var b = m.world.boss if m.world else null
		if b and is_instance_valid(b):
			var bf = clamp(b.hp / b.max_hp, 0.0, 1.0)
			boss_trail = max(bf, move_toward(boss_trail, bf, delta * 0.22))
			if b.last_hurt > 3.0:
				b.shown_dmg = 0.0
		# Lebensbalken-Nachlauf auch fuer normale Gegner und Minibosse
		var alive = {}
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.is_in_group("boss") or e.dead:
				continue
			var id = e.get_instance_id()
			var ef = clamp(e.hp / e.max_hp, 0.0, 1.0)
			var tr = enemy_trails.get(id, ef)
			if tr < ef:
				tr = ef
			else:
				tr = move_toward(tr, ef, delta * 0.3)
			enemy_trails[id] = tr
			alive[id] = true
		for id in enemy_trails.keys():
			if not alive.has(id):
				enemy_trails.erase(id)
		shown_runes = move_toward(shown_runes, float(G.S.runes), max(40.0, abs(G.S.runes - shown_runes) * 3.0) * delta)
	if visible and m.player:
		_fade_stats(delta, m)
	c.queue_redraw()
	# ausgeblendete Leisten nicht jedes Bild neu zeichnen
	stats.visible = stats.modulate.a > 0.0
	if stats.visible:
		stats.queue_redraw()


func _text(pos: Vector2, t: String, sz: int, col: = Color.WHITE, align: = HORIZONTAL_ALIGNMENT_LEFT, w: = -1.0, f: Font = null):
	t = G.t(t)
	if f == null:
		f = font
	var p = pos
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		p.x -= (w if w > 0 else 1200.0) / 2.0
		w = w if w > 0 else 1200.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		w = w if w > 0 else 400.0
		p.x -= w
	c.draw_string_outline(f, p, t, align, w, sz, 5, Color(0, 0, 0, col.a * 0.75))
	c.draw_string(f, p, t, align, w, sz, col)

# Zeile mit Tastensymbol davor; liefert ihre Breite
func _keyed(pos: Vector2, action: String, text: String, sz: int, col: = Color.WHITE) -> float:
	var code: = C.code_for(action)
	var h: = sz + 6.0
	var w: = 0.0
	if code != "":
		w = Glyph.draw(c, pos + Vector2(0, -sz * 0.34), code, h, col.a) + 6.0
	_text(pos + Vector2(w, 0), text, sz, col)
	return w + font.get_string_size(G.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

# Schmale Leiste mit feinem Rahmen und Rauten an den Enden.
func _bar(pos: Vector2, w: float, h: float, f: float, col: Color, trail: = -1.0):
	c.draw_rect(Rect2(pos - Vector2(1, 1), Vector2(w + 2, h + 2)), Color(0.03, 0.025, 0.02, 0.82))
	if trail > f:
		c.draw_rect(Rect2(pos, Vector2(w * trail, h)), Color(0.82, 0.66, 0.32, 0.85))
	if f > 0:
		c.draw_rect(Rect2(pos, Vector2(w * f, h)), col)
		c.draw_rect(Rect2(pos, Vector2(w * f, h * 0.42)), Color(1, 1, 1, 0.13))
		c.draw_rect(Rect2(pos + Vector2(0, h * 0.72), Vector2(w * f, h * 0.28)), Color(0, 0, 0, 0.25))
	var line: = Color(0.66, 0.58, 0.42, 0.9)
	c.draw_line(pos + Vector2(0, -1.5), pos + Vector2(w + 1, -1.5), line, 1.0)
	c.draw_line(pos + Vector2(0, h + 1.5), pos + Vector2(w + 1, h + 1.5), line, 1.0)
	c.draw_line(pos + Vector2(w + 1.5, -4), pos + Vector2(w + 1.5, h + 4), line, 1.5)
	UI.diamond(c, pos + Vector2(w + 1.5, h / 2.0), 3.5, line)
	UI.diamond(c, pos + Vector2(-1.5, h / 2.0), 3.5, line)

func _slot(center: Vector2, s: float, tex: Texture2D, count: = "", dim: = false):
	var r = Rect2(center - Vector2(s, s * 1.25) / 2.0, Vector2(s, s * 1.25))
	c.draw_style_box(UI.box(UI.SLOT_TEX, 20, 20), r)
	if tex:
		c.draw_texture_rect(tex, Rect2(center - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(0.45, 0.45, 0.45) if dim else Color.WHITE)
	if count != "":
		_text(Vector2(r.end.x - 6, r.end.y - 8), count, 21, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 60)

func _spell_icon(center: Vector2, id: String, dim: bool):
	var cols = {"klingensturm": Color(1.0, 0.6, 0.15), "schattenschritt": Color(0.6, 0.35, 1.0), "erdstoss": Color(0.8, 0.6, 0.3), 
		"feuerball": Color(1.0, 0.4, 0.05), "aschenlanze": Color(0.85, 0.9, 1.0), "glutnova": Color(1.0, 0.25, 0.05)}
	var col: Color = cols[id]
	if dim:
		col = col.darkened(0.6)
	for k in 3:
		c.draw_circle(center, 26.0 - k * 7.0, Color(col.r, col.g, col.b, 0.2 + k * 0.2))
	match id:
		"klingensturm":
			for k in 3:
				c.draw_arc(center, 12 + k * 6, k * 2.1, k * 2.1 + 2.6, 16, col.lightened(0.4), 3.0)
		"schattenschritt":
			c.draw_colored_polygon(PackedVector2Array([center + Vector2(-16, 14), center + Vector2(16, -18), center + Vector2(2, 2), center + Vector2(14, 2), center + Vector2(-8, 22)]), col.lightened(0.4))
		"erdstoss":
			c.draw_line(center + Vector2(0, -22), center + Vector2(0, 8), col.lightened(0.4), 5)
			c.draw_arc(center + Vector2(0, 14), 20, PI, TAU, 16, col.lightened(0.4), 3)
		"aschenlanze":
			c.draw_line(center + Vector2(-20, 20), center + Vector2(20, -20), col, 5)
		"glutnova":
			for k in 8:
				var d = Vector2.from_angle(k * TAU / 8)
				c.draw_line(center + d * 8, center + d * 24, col.lightened(0.3), 3)
		_:
			c.draw_circle(center, 11, col.lightened(0.45))

# Zeichnet auf die eigene Ebene; die Zeichenhelfer schreiben dafür vorübergehend dorthin.
func _draw_stats():
	var m = G.main
	if m == null or not m.in_game or m.player == null:
		return
	var p = m.player
	var S = G.S
	var sz = stats.get_viewport_rect().size
	var k = clamp(sz.y / 900.0, 0.6, 2.0)
	var main_c: = c
	c = stats
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var s = sz / k
	# am Glutmal gehört das Bild dem Feuer: Leisten und Plätze ausblenden
	if m.cam_rig == null or m.cam_rig.rest_k < 0.3:
		var o = Vector2(66, 62)
		var wh = clamp(p.max_hp * 0.46, 200.0, 560.0)
		var wm = clamp(p.max_mp * 1.7, 130.0, 390.0)
		var ws = clamp(p.max_stamina * 1.75, 165.0, 460.0)
		_bar(o + Vector2(40, -20), wh, 11, clamp(p.hp / p.max_hp, 0.0, 1.0), Color(0.56, 0.08, 0.06), trail_hp)
		_bar(o + Vector2(46, -3), wm, 8, clamp(p.mp / p.max_mp, 0.0, 1.0), Color(0.14, 0.28, 0.56) if mp_flash <= 0 else Color(0.8, 0.8, 1.0))
		_bar(o + Vector2(40, 11), ws, 8, clamp(p.stamina / p.max_stamina, 0.0, 1.0), Color(0.20, 0.42, 0.20))
		c.draw_texture_rect(UI.MEDAL_TEX, Rect2(o - Vector2(46, 46), Vector2(92, 92)), false)
		_text(o + Vector2(0, 11), str(S.level), 31, UI.TITLE, HORIZONTAL_ALIGNMENT_CENTER, 80, title_font)
		var wc = G.weight_class()
		_text(Vector2(108, 108), G.t("Last: %s  %.0f/%.0f") % [G.t(G.weight_name()), G.equip_weight(), G.max_load()], 16, [Color(0.6, 0.85, 0.6), Color(0.85, 0.82, 0.65), Color(0.95, 0.6, 0.4)][wc])
		if p.slow > 0:
			_text(Vector2(108, 128), "Unterkühlt", 15, Color(0.6, 0.85, 1.0))

		var base = Vector2(136, s.y - 150)
		var sp = G.SPELLS[S.spell]
		var up = base + Vector2(0, -78)
		_slot(up, 62, null)
		_spell_icon(up, S.spell, p.mp < sp.cost)
		_keyed(up + Vector2(40, -14), "skill", G.t(sp.name), 16, Color(0.8, 0.78, 0.7))
		var sh = G.SHIELDS[S.shield]
		_slot(base + Vector2(-70, -6), 62, icon(sh.mesh, {}, "", 0.0) if sh.mesh != "" else null)
		_slot(base + Vector2(70, -6), 62, icon(G.WEAPONS[S.weapon].mesh, {"steel": Lib.emat("icon_steel", Color(0.62, 0.66, 0.74), 0.35)}))
		var art: = Arts.of(S.weapon)
		if not art.is_empty():
			_keyed(base + Vector2(42, -54), "art", "%s  %d" % [G.t(art.name), art.mp], 16, Color(0.86, 0.83, 0.74) if p.mp >= art.mp else Color(0.55, 0.45, 0.45))
		var wl = int(S.weapons.get(S.weapon, 0))
		if wl > 0:
			_text(base + Vector2(94, -28), "+%d" % wl, 15, Color(0.95, 0.85, 0.5), HORIZONTAL_ALIGNMENT_RIGHT, 40)
		var sel = S.flask_sel
		var down = base + Vector2(0, 62)
		var cnt = p.flask_hp if sel == 0 else p.flask_mp
		var tex = icon("flask", {"glass": Lib.emat("flask_hp", Color(0.85, 0.16, 0.03), 0.6)}, "flask_hp", 0.0) if sel == 0 else icon("flask", {"glass": Lib.emat("flask_mp", Color(0.05, 0.2, 0.9), 0.7)}, "flask_mp", 0.0)
		_slot(down, 68, tex, str(cnt), cnt <= 0)
		_keyed(down + Vector2(44, 2), "use", G.t("Karmesin-Flasche" if sel == 0 else "Azur-Flasche"), 18)
		_keyed(down + Vector2(44, 26), "swap", G.t("wechseln   HP %d · MP %d") % [p.flask_hp, p.flask_mp], 15, Color(0.7, 0.68, 0.62))
		var fx: float = 44.0
		for entry in [["knife", G.t("Wurfmesser %d") % S.knives], ["inventory", G.t("Inventar")], ["quests", G.t("Aufgaben")]]:
			if C.code_for(entry[0]) == "" or (entry[0] == "quests" and C.device == "pad" and C.code_for("quests") == "b:15" and C.glyph_type() in ["generic", "ps"]):
				continue
			fx += _keyed(Vector2(fx, s.y - 24), entry[0], entry[1], 16, Color(0.75, 0.73, 0.68)) + 28.0
		_item_slot(base + Vector2(146, -6), S)
		var by: = 156.0
		for b in [["atk", "Blutharz"], ["def", "Eisensalbe"], ["stam", "Bitterwurzel"], ["heal", "Heilkraut"]]:
			if G.buffs[b[0]] > 0:
				_text(Vector2(108, by), "%s  %d s" % [G.t(b[1]), int(ceil(G.buffs[b[0]]))], 15, Color(0.9, 0.82, 0.55))
				by += 20.0

		var rb = Rect2(s.x - 262, s.y - 72, 222, 40)
		UI.band(c, rb.grow_individual(36, 0, 24, 0))
		var rc = rb.position + Vector2(26, 20)
		c.draw_arc(rc, 13, 0, TAU, 32, GOLD, 1.5, true)
		UI.diamond(c, rc, 9, Color(0.93, 0.76, 0.40))
		UI.diamond(c, rc, 3.5, Color(0.25, 0.17, 0.06))
		_text(Vector2(rb.end.x - 12, rb.position.y + 29), str(int(round(shown_runes))), 26, Color(0.96, 0.94, 0.88), HORIZONTAL_ALIGNMENT_RIGHT, 150)
	c = main_c

func _draw_hud():
	var m = G.main
	if m == null:
		return
	if G.cfg.dev:
		_draw_dev(m)
	if not m.in_game or m.player == null:
		return
	var p = m.player
	var S = G.S
	var sz = c.get_viewport_rect().size
	var k = clamp(sz.y / 900.0, 0.6, 2.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var s = sz / k
	for sp in splats:
		var col = Color(0.27, 0.0, 0.0, 0.55 * clamp(sp.t / 1.4, 0.0, 1.0))
		var o: Vector2 = sp.p * s
		c.draw_circle(o, sp.r, col)
		for d in sp.drops:
			c.draw_circle(o + d[0], d[1], col)
	if hurt_t > 0:
		var a = hurt_t * 0.5
		for i in 6:
			c.draw_rect(Rect2(Vector2(i * 9, i * 9), s - Vector2(i * 18, i * 18)), Color(0.6, 0.0, 0.0, a * (1.0 - i / 6.0)), false, 10.0)
	if p.hp < p.max_hp * 0.25 and not p.dead:
		var a = 0.18 + 0.1 * sin(Time.get_ticks_msec() * 0.006)
		c.draw_rect(Rect2(Vector2.ZERO, s), Color(0.5, 0, 0, a), false, 36.0)

	_world_markers(k, s)
	if G.cfg.dev and G.cfg.get("dev_show", false):
		DevMenu.markers(self, k)

	if p.interact_obj and p.control and not p.dead and p.state in ["idle", "move"]:
		var t = G.t(p.interact_obj.prompt)
		var code: = C.code_for("interact")
		var gw: = Glyph.width(code, 28.0)
		var tw = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + gw + 10.0
		var r = Rect2(s.x / 2 - tw / 2 - 110, s.y * 0.68, tw + 220, 42)
		UI.band(c, r)
		Glyph.draw(c, Vector2(s.x / 2 - tw / 2, r.position.y + 21), code, 28.0)
		_text(Vector2(s.x / 2 - tw / 2 + gw + 10.0, r.position.y + 28), t, 22, Color.WHITE)
	# Meldungen und Banner nicht durch offene Menüs scheinen lassen
	var quiet: bool = m.menus != null and m.menus.open
	if msg_t > 0 and not quiet:
		var a = clamp(msg_t, 0.0, 1.0)
		UI.band(c, Rect2(s.x / 2 - 380, s.y * 0.6, 760, 42), a)
		_text(Vector2(s.x / 2, s.y * 0.6 + 27), msg_text, 21, Color(0.95, 0.9, 0.75, a), HORIZONTAL_ALIGNMENT_CENTER)
	if sub_t > 0:
		_text(Vector2(s.x / 2, s.y * 0.76), sub_text, 22, Color(1, 0.96, 0.85, clamp(sub_t * 2.0, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER)
	if banner_t < banner_dur and banner_text != "" and not quiet:
		var a = clamp(min(banner_t / 0.7, (banner_dur - banner_t) / 0.8), 0.0, 1.0)
		var y = s.y * 0.36
		for i in 8:
			c.draw_rect(Rect2(0, y - 68 + i * 4, s.x, 130 - i * 8), Color(0, 0, 0, 0.10 * a))
		var lw: float = s.x * 0.62
		UI.fade_line(c, Vector2(s.x / 2 - lw / 2, y - 56), lw, Color(banner_col.r, banner_col.g, banner_col.b, 0.55 * a))
		UI.fade_line(c, Vector2(s.x / 2 - lw / 2, y + 24), lw, Color(banner_col.r, banner_col.g, banner_col.b, 0.8 * a), 1.5)
		UI.diamond(c, Vector2(s.x / 2, y + 24), 5.0, Color(banner_col.r, banner_col.g, banner_col.b, a))
		_text(Vector2(s.x / 2, y + 4), G.t(banner_text), 62 + int(banner_t * 2.0), Color(banner_col.r, banner_col.g, banner_col.b, a), HORIZONTAL_ALIGNMENT_CENTER, -1.0, title_font)
		if banner_sub != "":
			_text(Vector2(s.x / 2, y + 58), banner_sub, 23, Color(0.85, 0.82, 0.75, a), HORIZONTAL_ALIGNMENT_CENTER)
	if not quiet and (m.cam_rig == null or m.cam_rig.rest_k < 0.3):
		_draw_hint(s)
	if help_t > 0:
		var lines = [C.fmt(G.t("{move} Bewegen · {sprint} Sprinten")), C.fmt(G.t("{light} Schlag · {heavy} schwerer Schlag (halten = laden)")), C.fmt(G.t("{block} PARIEREN (halten = Blocken)")), C.fmt(G.t("{evade} Ausweichrolle · im Sprint: Sprung")), C.fmt(G.t("{lock} Anvisieren")), C.fmt(G.t("{use} Flasche · {swap} Flasche wechseln")), C.fmt(G.t("{skill} Zauber · {art} Waffenkunst · {knife} Wurfmesser · {interact} Sprechen")), C.fmt(G.t("{item} Gegenstand · {item_next} wechseln · {inventory} Inventar"))]
		var a = clamp(help_t, 0.0, 1.0)
		c.draw_style_box(UI.panel(30, 20, true), Rect2(s.x - 540, 24, 520, 232)) if a > 0.5 else null
		for i in lines.size():
			_text(Vector2(s.x - 485, 56 + i * 25), lines[i], 15, Color(0.92, 0.88, 0.78, a))


func _is_mini(e) -> bool:
	return e.d.get("miniboss", false) and e.d.has("title")

func _miniboss_bars(s: Vector2):
	var i: = 0
	var w: float = min(640.0, s.x * 0.42)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.is_in_group("boss") or e.dead or not e.aggro or not _is_mini(e):
			continue
		var pos = Vector2(s.x / 2 - w / 2 + 40, s.y - 66 - i * 56)
		_text(pos + Vector2(0, -9), e.d.title, 22, Color(0.95, 0.92, 0.85), HORIZONTAL_ALIGNMENT_LEFT, -1.0, title_font)
		_bar(pos, w, 11, clamp(e.hp / e.max_hp, 0.0, 1.0), Color(0.6, 0.05, 0.04), enemy_trails.get(e.get_instance_id(), 1.0))
		_posture(Vector2(pos.x + w / 2, pos.y + 18), w * 0.7, 6.0, e)
		if e.state == "parried":
			_deathblow(pos + Vector2(-22, 5))
		i += 1
		if i >= 2:
			break

func _item_slot(at: Vector2, S: Dictionary):
	var id: String = S.get("item_sel", "")
	_slot(at, 52, null)
	if id == "" or not Items.DATA.has(id):
		_text(at + Vector2(0, 6), "–", 18, Color(0.5, 0.48, 0.44), HORIZONTAL_ALIGNMENT_CENTER, 40)
		return
	var col: Color = Items.DATA[id].col
	c.draw_circle(at, 17, col.darkened(0.3))
	c.draw_circle(at + Vector2(-5, -5), 5, col.lightened(0.4))
	_text(at + Vector2(22, 24), str(Items.count(id)), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 50)
	_keyed(at + Vector2(34, -6), "item", G.t(Items.DATA[id].name), 16, Color(0.85, 0.82, 0.74))
	_keyed(at + Vector2(34, 18), "item_next", G.t("wechseln"), 15, Color(0.7, 0.68, 0.62))

func _posture(center: Vector2, w: float, h: float, e):
	var f: float = clamp(1.0 - e.poise / e.max_poise, 0.0, 1.0)
	if f < 0.02:
		return
	c.draw_rect(Rect2(center - Vector2(w / 2 + 2, 2), Vector2(w + 4, h + 4)), Color(0, 0, 0, 0.7))
	var col: = Color(1.0, 0.78, 0.2).lerp(Color(1.0, 0.25, 0.05), f)
	c.draw_rect(Rect2(center - Vector2(w * f / 2, 0), Vector2(w * f, h)), col)
	c.draw_rect(Rect2(center - Vector2(1, 3), Vector2(2, h + 6)), Color(1.0, 0.95, 0.8))

func _deathblow(at: Vector2):
	var r: = 9.0 + sin(Time.get_ticks_msec() * 0.012) * 2.0
	c.draw_circle(at, r + 4.0, Color(0.25, 0.0, 0.0, 0.8))
	c.draw_circle(at, r, Color(1.0, 0.1, 0.05))


func _draw_dev(m):
	var sz = c.get_viewport_rect().size
	c.draw_set_transform(Vector2.ZERO)
	var t: = "FPS %d" % int(Engine.get_frames_per_second())
	if m.in_game and m.player:
		var pos: Vector3 = m.player.global_position
		t += G.t("   Pos %.0f %.0f %.0f   Gegner %d") % [pos.x, pos.y, pos.z, get_tree().get_nodes_in_group("enemy").size()]
		t += G.t("   [F4] Unverwundbar: %s") % (G.t("AN") if G.cfg.get("god", false) else "aus")
		if m.can_skip_phase():
			t += G.t("   [F7] Phase überspringen")
		if m.can_skip_boss():
			t += G.t("   [F9] Boss überspringen")
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24
	c.draw_rect(Rect2(sz.x / 2 - w / 2, 6, w, 26), Color(0, 0, 0, 0.65))
	_text(Vector2(sz.x / 2, 25), t, 16, Color(0.6, 1.0, 0.6), HORIZONTAL_ALIGNMENT_CENTER)

func _world_markers(k: float, s: Vector2):
	var m = G.main
	var p = m.player
	var cam = get_viewport().get_camera_3d()
	if cam == null:
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.is_in_group("boss") or e.dead or (e.aggro and _is_mini(e)):
			continue
		if not (e.last_hurt < 5.0 or p.lock == e or e.poise < e.max_poise - 0.5):
			continue
		var wp = e.global_position + Vector3(0, e.height + 0.3, 0)
		if cam.is_position_behind(wp) or wp.distance_to(cam.global_position) > 35:
			continue
		var sp = cam.unproject_position(wp) / k
		_bar(sp + Vector2(-42, 0), 84, 6, clamp(e.hp / e.max_hp, 0.0, 1.0), Color(0.68, 0.08, 0.06), enemy_trails.get(e.get_instance_id(), 1.0))
		if e.last_hurt < 2.5 and e.shown_dmg > 0:
			_text(sp + Vector2(44, -6), str(int(e.shown_dmg)), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 80)
		elif e.last_hurt >= 2.5:
			e.shown_dmg = 0.0
		if e.state == "parried":
			_deathblow(sp + Vector2(0, -22))
		_posture(sp + Vector2(0, 11), 84.0, 5.0, e)
	# Mitspieler im Koop: dieselbe Lebensleiste wie beim eigenen Spieler, über dem Kopf
	for r in get_tree().get_nodes_in_group("player"):
		if not r.has_method("is_on_floor_remote") or not r.visible:
			continue
		var wp: Vector3 = r.global_position + Vector3(0, 2.12, 0)
		if cam.is_position_behind(wp) or wp.distance_to(cam.global_position) > 45:
			continue
		var sp: Vector2 = cam.unproject_position(wp) / k
		_bar(sp + Vector2(-55, 0), 110, 10, clamp(r.hp / maxf(r.max_hp, 1.0), 0.0, 1.0), Color(0.56, 0.08, 0.06))
	var row: = {}
	for fx in effects:
		var t: Node3D = fx.target
		if not is_instance_valid(t):
			continue
		var wp = t.global_position + Vector3(0, t.height * 0.85, 0)
		if cam.is_position_behind(wp):
			continue
		var n: int = row.get(t, 0)
		row[t] = n + 1
		var sp = cam.unproject_position(wp) / k
		var fc: Color = fx.col
		fc.a = clamp(fx.t * 2.0, 0.0, 1.0)
		_text(sp + Vector2(0, -24 * n - (1.4 - fx.t) * 18.0), fx.text, 17, fc, HORIZONTAL_ALIGNMENT_CENTER, 220)
	if p.lock and is_instance_valid(p.lock):
		var wp = p.lock.lock_point()
		if not cam.is_position_behind(wp):
			var sp = cam.unproject_position(wp) / k
			c.draw_circle(sp, 6, Color(1, 1, 1, 0.9))
			c.draw_arc(sp, 10, 0, TAU, 24, Color(0.9, 0.75, 0.4, 0.9), 2.0)
	var b = m.world.boss
	if not (b and is_instance_valid(b) and b.active):
		_miniboss_bars(s)
	if b and is_instance_valid(b) and b.active:
		var w = min(900.0, s.x * 0.56)
		var pos = Vector2(s.x / 2 - w / 2, s.y - 96)
		if s.x < 1500:
			pos.x += 40
			w -= 80
		var info = Boss.info(b.id)
		var bname: String = b.d.name
		if b.phase == 2:
			bname = info.get("p2name", bname)
		elif b.phase >= 3:
			bname = info.get("p3name", info.get("p2name", bname))
		_text(pos + Vector2(0, -10), bname, 27, Color(0.95, 0.91, 0.82), HORIZONTAL_ALIGNMENT_LEFT, -1.0, title_font)
		if b.shown_dmg > 0 and b.last_hurt < 3.0:
			_text(pos + Vector2(w, -10), str(int(b.shown_dmg)), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 200)
		_bar(pos, w, 14, clamp(b.hp / b.max_hp, 0.0, 1.0), Color(0.6, 0.05, 0.04), boss_trail)
		UI.diamond(c, pos + Vector2(w * 0.55, 7), 6.0, GOLD)
		_posture(Vector2(s.x / 2, pos.y + 32), min(600.0, w * 0.75), 9.0, b)
		if b.state == "parried":
			_deathblow(Vector2(s.x / 2 - 150, pos.y - 46))
			var label: = G.t("Todesstoß!")
			var code: = C.code_for("light")
			var lw: = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			var left: float = s.x / 2 - (lw + 10.0 + Glyph.width(code, 26.0)) / 2.0
			_text(Vector2(left, pos.y - 40), label, 20, Color(1.0, 0.8, 0.3))
			Glyph.draw(c, Vector2(left + lw + 10.0, pos.y - 47), code, 26.0)
