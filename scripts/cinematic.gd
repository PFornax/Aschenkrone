class_name Cinematic
extends CanvasLayer
# Spielt eine Liste von Einstellungen (Shots) ab.
# Shot-Felder: a/b Kamera von/bis, la/lb Blickziel von/bis, t Mindestdauer, say [[Sprecher, Text], ...],
# text/sub Titel, call beim Start, cues [[Zeit, Callable], ...], fov/fov2, in/out Blende,
# hand Handkamera, dof 0..1, stage Kulisse mit eigener Umgebung.

signal finished

const BLUR: = 0.045

var cam: Camera3D
var attr: CameraAttributesPractical
var shots: Array = []
var i: = -1
var t: = 0.0
var dur: = 1.0
var total: = 0.0
var said: Array = []
var cues: Array = []
var top: ColorRect
var bot: ColorRect
var label: Label
var sub: Label
var speaker: Label
var speech: Label
var hint: Label
var black: ColorRect
var flash_rect: ColorRect
var flash_tw: Tween
var slide_mode: = false
var running: = false

func _ready():
	layer = 20
	black = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash_rect)
	top = ColorRect.new()
	top.color = Color.BLACK
	add_child(top)
	bot = ColorRect.new()
	bot.color = Color.BLACK
	add_child(bot)
	label = _label(44, Color(0.9, 0.84, 0.7))
	sub = _label(22, Color(0.74, 0.7, 0.64))
	speaker = _label(21, Color(0.78, 0.62, 0.36))
	speech = _label(27, Color(0.93, 0.9, 0.84))
	hint = _label(15, Color(0.5, 0.48, 0.45))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.text = C.fmt(G.t("{interact}  Weiter      Start  Überspringen" if C.device == "pad" else "{interact}  Weiter      Esc  Überspringen"))
	visible = false
	set_process(false)

func _label(sz: int, col: Color) -> Label:
	var l = Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)
	return l

func _layout():
	var s = get_viewport().get_visible_rect().size
	var bar = s.y * 0.12
	top.position = Vector2.ZERO
	top.size = Vector2(s.x, bar)
	bot.position = Vector2(0, s.y - bar)
	bot.size = Vector2(s.x, bar)
	if slide_mode:
		label.position = Vector2(s.x * 0.15, s.y * 0.3)
		label.size = Vector2(s.x * 0.7, s.y * 0.4)
	else:
		label.position = Vector2(s.x * 0.1, s.y * 0.4)
		label.size = Vector2(s.x * 0.8, 70)
		sub.position = Vector2(s.x * 0.1, s.y * 0.4 + 70)
		sub.size = Vector2(s.x * 0.8, 40)
	speaker.position = Vector2(s.x * 0.15, s.y - bar - 132)
	speaker.size = Vector2(s.x * 0.7, 28)
	speech.position = Vector2(s.x * 0.15, s.y - bar - 104)
	speech.size = Vector2(s.x * 0.7, 84)
	hint.position = Vector2(s.x - 420, s.y - bar * 0.62)
	hint.size = Vector2(395, 26)

# Bildschirmblitz (liegt unter Balken und Untertiteln).
func flash(col: Color, rise: = 0.15, hold: = 0.15, fall: = 0.6, strength: = 1.0):
	if flash_tw:
		flash_tw.kill()
	flash_rect.color = Color(col.r, col.g, col.b, flash_rect.color.a)
	flash_tw = create_tween()
	flash_tw.tween_property(flash_rect, "color:a", strength, rise)
	flash_tw.tween_interval(hold)
	flash_tw.tween_property(flash_rect, "color:a", 0.0, fall)

static func read_time(text: String) -> float:
	return 1.5 + String(TranslationServer.translate(text)).length() * 0.058

func play(list: Array):
	shots = list
	slide_mode = false
	label.add_theme_font_size_override("font_size", 50)
	if cam and is_instance_valid(cam):
		cam.queue_free()
	cam = Camera3D.new()
	cam.fov = 50
	cam.near = 0.06
	cam.far = 900
	attr = CameraAttributesPractical.new()
	cam.attributes = attr
	G.main.add_child(cam)
	_start()

func slides(lines: Array):
	shots = []
	for l in lines:
		shots.append({"text": l, "t": max(4.0, l.length() * 0.065)})
	slide_mode = true
	label.add_theme_font_size_override("font_size", 30)
	_start()

func _start():
	visible = true
	running = true
	total = 0.0
	i = -1
	_layout()
	set_process(true)
	_next()

func _next():
	if i >= 0 and i < shots.size():
		_fire(INF)
	i += 1
	t = 0.0
	if i >= shots.size():
		_end()
		return
	_enter()
	_update()

func _enter():
	var s = shots[i]
	label.text = s.get("text", "")
	sub.text = s.get("sub", "")
	said = s.get("say", [])
	cues = s.get("cues", []).duplicate()
	var need = 0.0
	for l in said:
		need += read_time(l[1])
	dur = max(float(s.get("t", 3.0)), need + (0.5 if said.size() > 0 else 0.0))
	if not slide_mode:
		_stage(s.get("stage"))
	if s.has("call"):
		s.call.call()

func _stage(st):
	var w = G.main.world
	var has = st != null and is_instance_valid(st)
	cam.environment = st.env if has else null
	if w == null:
		return
	# Sonne und Wetter nur für Kulissen ausblenden und danach so herstellen, wie sie waren
	# (die Arena kann sie beim Phasenwechsel selbst abgeschaltet haben).
	for n in [w.sun, w.weather]:
		if n == null:
			continue
		if has and not n.has_meta("cine_vis"):
			n.set_meta("cine_vis", n.visible)
			n.visible = false
		elif not has and n.has_meta("cine_vis"):
			n.visible = n.get_meta("cine_vis")
			n.remove_meta("cine_vis")

func _fire(until: float):
	while cues.size() > 0 and cues[0][0] <= until:
		var c = cues.pop_front()
		c[1].call()

func _pt(v) -> Vector3:
	return v.call() if v is Callable else v

func _update():
	var s = shots[i]
	speaker.visible = false
	speech.visible = false
	sub.visible = not slide_mode
	if slide_mode:
		black.color.a = 1.0
		label.modulate.a = clamp(min(t / 0.8, (dur - t) / 0.8), 0.0, 1.0)
		return
	var f = clamp(t / dur, 0.0, 1.0)
	var e = lerp(f, f * f * (3.0 - 2.0 * f), 0.7)
	var pos: Vector3 = Vector3.ZERO
	var look: Vector3 = Vector3.ZERO
	if s.has("camfn"):
		# Freie Kamerafahrt: die Funktion setzt Position, Ausrichtung und Brennweite selbst (z. B. Blender-Pfad).
		(s["camfn"] as Callable).call(t, cam)
	else:
		pos = _pt(s.a).lerp(_pt(s.get("b", s.a)), e)
		look = _pt(s.la).lerp(_pt(s.get("lb", s.la)), e)
		var h: float = s.get("hand", 0.012)
		var c = total
		pos += Vector3(sin(c * 0.9) + sin(c * 2.1) * 0.4, sin(c * 1.3 + 1.0) + sin(c * 2.7) * 0.3, sin(c * 0.7 + 2.0)) * h
		cam.global_position = pos
		if pos.distance_to(look) > 0.05:
			cam.look_at(look, Vector3.UP if abs((look - pos).normalized().y) < 0.99 else Vector3.FORWARD)
		cam.fov = lerp(float(s.get("fov", 50)), float(s.get("fov2", s.get("fov", 50))), e)
	cam.current = true
	# Tiefenunschärfe: dezent, Schärfe liegt auf dem Blickziel.
	var k: float = s.get("dof", 1.0)
	var fd: float = 8.0
	if s.has("camfn"):
		fd = _pt(s.focus).distance_to(cam.global_position) if s.has("focus") else 12.0
	else:
		fd = _pt(s.focus).distance_to(pos) if s.has("focus") else pos.distance_to(look)
	attr.dof_blur_far_enabled = k > 0.0 and Gfx.v("g_dof") >= 1
	attr.dof_blur_near_enabled = attr.dof_blur_far_enabled and fd > 1.2
	attr.dof_blur_amount = BLUR * k
	attr.dof_blur_far_distance = fd * 1.35 + 1.2
	attr.dof_blur_far_transition = fd * 1.4 + 3.0
	attr.dof_blur_near_distance = fd * 0.5
	attr.dof_blur_near_transition = fd * 0.35
	label.modulate.a = clamp(min(t / 0.7, (dur - t) / 0.5), 0.0, 1.0)
	sub.modulate.a = clamp(min((t - 0.5) / 0.7, (dur - t) / 0.5), 0.0, 1.0)
	# Titel mit eigenem Zeitfenster: [[von, bis, Titel, Untertitel], ...]
	if s.has("titles"):
		label.text = ""
		sub.text = ""
		label.modulate.a = 0.0
		sub.modulate.a = 0.0
		for tt in s["titles"]:
			if t >= float(tt[0]) and t <= float(tt[1]):
				label.text = tt[2]
				sub.text = tt[3] if tt.size() > 3 else ""
				var a = clamp(min((t - float(tt[0])) / 0.8, (float(tt[1]) - t) / 0.7), 0.0, 1.0)
				label.modulate.a = a
				sub.modulate.a = a
				break
	var b = 0.0
	if s.has("in"):
		b = max(b, 1.0 - t / float(s["in"]))
	if s.has("out"):
		b = max(b, 1.0 - (dur - t) / float(s["out"]))
	black.color.a = clamp(b, 0.0, 1.0)
	var at = 0.25
	for l in said:
		var d = read_time(l[1])
		if t >= at and t < at + d:
			speaker.visible = true
			speech.visible = true
			speaker.text = l[0]
			speech.text = l[1]
			var a = clamp(min((t - at) / 0.3, (at + d - t) / 0.25), 0.0, 1.0)
			speaker.modulate.a = a
			speech.modulate.a = a
			break
		at += d

func _process(delta):
	if not running:
		return
	t += delta
	total += delta
	_fire(t)
	_update()
	hint.modulate.a = clamp(total - 0.6, 0.0, 1.0) * 0.9
	if t >= dur:
		_next()

func _unhandled_input(e):
	if not running or total < 0.6:
		return
	if e.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		_skip_all()
	elif e.is_action_pressed("interact") or e.is_action_pressed("ui_accept") or (e is InputEventJoypadButton and e.pressed and e.button_index == C.confirm_button()):
		if e.is_action_pressed("evade") and not e is InputEventJoypadButton:
			return
		get_viewport().set_input_as_handled()
		if t > 0.25:
			_next()

# Überspringen: alle restlichen Aktionen trotzdem ausführen, damit der Spielzustand stimmt.
func _skip_all():
	A.mute_sfx = true
	_fire(INF)
	while i < shots.size() - 1:
		i += 1
		_enter()
		_fire(INF)
	A.mute_sfx = false
	_end()

func _end():
	if not running:
		return
	running = false
	set_process(false)
	visible = false
	if flash_tw:
		flash_tw.kill()
	flash_rect.color.a = 0.0
	cues = []
	if not slide_mode:
		_stage(null)
	if cam and is_instance_valid(cam):
		cam.queue_free()
	cam = null
	finished.emit()
