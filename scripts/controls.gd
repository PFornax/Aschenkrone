extends Node
# Autoload "C": Eingaben an einem Ort. Belegung (Tastatur & Maus sowie je Controller-Art),
# Erkennung des Controllers, Sticks, Kurz/Lang auf der Ausweichtaste und Vibration.

signal device_changed
signal pad_changed

const MAX_SLOTS: = 3
const TAP_TIME: = 0.28

# [Aktion, Bezeichnung, Gruppe, Tastatur & Maus, Controller]
# Controller-Vorgaben gelten für die Lage der Tasten: b:0 unten, b:1 rechts, b:2 links, b:3 oben.
const ACTIONS: = [
	["forward", "Vorwärts", "Bewegung", ["k:W", "k:Up"], []],
	["back", "Rückwärts", "Bewegung", ["k:S", "k:Down"], []],
	["left", "Nach links", "Bewegung", ["k:A", "k:Left"], []],
	["right", "Nach rechts", "Bewegung", ["k:D", "k:Right"], []],
	["sprint", "Sprinten", "Bewegung", ["k:Shift"], ["b:1"]],
	["evade", "Ausweichrolle", "Bewegung", ["k:Space"], ["b:1"]],
	["jump", "Sprung aus dem Lauf", "Bewegung", [], ["b:0", "b:7"]],
	["light", "Leichter Angriff", "Kampf", ["m:1"], ["b:10"]],
	["heavy", "Schwerer Angriff", "Kampf", ["k:Q", "m:8", "m:9"], ["a:5+"]],
	["block", "Parieren / Blocken", "Kampf", ["m:2", "k:C", "k:Ctrl"], ["b:9"]],
	["art", "Waffenkunst", "Kampf", ["k:T"], ["a:4+"]],
	["skill", "Zauber / Fertigkeit", "Kampf", ["k:F"], ["b:3"]],
	["knife", "Wurfmesser", "Kampf", ["k:X"], ["b:13"]],
	["lock", "Anvisieren", "Kampf", ["k:Tab", "m:3"], ["b:8"]],
	["next_target", "Nächstes Ziel", "Kampf", ["m:5"], []],
	["prev_target", "Voriges Ziel", "Kampf", ["m:4"], []],
	["use", "Flasche trinken", "Gegenstände", ["k:R"], ["b:2"]],
	["swap", "Flasche wechseln", "Gegenstände", ["k:G"], ["b:11"]],
	["item", "Gegenstand benutzen", "Gegenstände", ["k:V"], ["b:14"]],
	["item_next", "Gegenstand wechseln", "Gegenstände", ["k:B"], ["b:12"]],
	["interact", "Benutzen / Reden", "Sonstiges", ["k:E"], ["b:0"]],
	["inventory", "Inventar", "Sonstiges", ["k:I"], ["b:4"]],
	["quests", "Aufgaben", "Sonstiges", ["k:J"], ["b:20", "b:15"]],
]
# Diese Paare dürfen sich eine Taste teilen (die Lage entscheidet, was geschieht)
const SHARED: = [["interact", "jump"], ["evade", "sprint"]]
const PAD_MOVES: = ["forward", "back", "left", "right"]

const TYPES: = {"xbox": "Xbox-Controller", "ps": "PlayStation-Controller", "nintendo": "Nintendo-Controller", "generic": "Controller"}

const PAD_DEFAULTS: = {
	"sens_x": 1.0, "sens_y": 1.0, "invert_x": false, "invert_y": false, "dead_l": 0.18, "dead_r": 0.15, "curve": 1,
	"swap_sticks": false, "trigger": 0.3, "sprint_toggle": false, "flick": true, "vib": true, "vib_level": 0.8,
	"glyphs": "auto", "confirm": "auto", "binds": {},
}
const CURVES: = [["Linear", 1.0], ["Weich", 1.6], ["Sehr weich", 2.3]]

var device: = "kbm"            # zuletzt benutzt: "kbm" oder "pad"
var pad_id: = -1
var pad_type: = "xbox"
var pad_name: = ""

var _axis_down: = {}           # "Achse Richtung" -> über der Schwelle
var _fresh_event: = 0          # Ereignis, mit dem eine Achse gerade ausgelöst hat
var _tap_code: = ""            # gehaltene Taste, die kurz ausweicht und lang sprintet
var _tap_time: = 0.0
var _tap_long: = false
var _sprint_on: = false
var _flick_armed: = true
var _pulses: Array = []        # [schwach, stark, Restzeit, Dauer, ausklingen]
var _vib_now: = Vector2.ZERO
var _vib_sent: = 0.0
var _toast: Label
var _toast_t: = 0.0
var _usb_pipe: = {}            # Hilfsprogramm für Xbox-Vibration am USB-Kabel (nur macOS)
var _usb_tried: = false
var _ps_pipe: = {}             # Hilfsprogramm für PlayStation-Vibration am USB-Kabel (nur Windows)

const USB_RUMBLE: = "res://bin/macos/xbox_usb_rumble"
const PS_RUMBLE: = "res://bin/windows/ps_usb_rumble.exe"

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	if not G.cfg.has("pad"):
		G.cfg.pad = {}
	if not G.cfg.has("kbm"):
		G.cfg.kbm = {}
	if not G.cfg.has("sens_y"):
		G.cfg.sens_y = G.cfg.sens
	if not G.cfg.has("invert_x"):
		G.cfg.invert_x = false
	if not G.cfg.has("cam_dist"):
		G.cfg.cam_dist = 1
	pad_type = G.cfg.get("pad_last", "xbox")
	Input.joy_connection_changed.connect(_on_joy)
	for id in Input.get_connected_joypads():
		_use_pad(id, false)
	apply()
	_build_toast()

# ---------------------------------------------------------------- Controller

static func classify(name: String, vendor: int = 0) -> String:
	var n: = name.to_lower()
	# macOS nennt einen Xbox-Controller am USB-Kabel nur "Controller", ohne Herstellernummer
	if vendor == 0x045e or "xbox" in n or "xinput" in n or "x-box" in n or n == "controller":
		return "xbox"
	if vendor == 0x054c or "dualsense" in n or "dualshock" in n or "playstation" in n or "sony" in n or "ps3" in n or "ps4" in n or "ps5" in n:
		return "ps"
	if vendor == 0x057e or "nintendo" in n or "switch" in n or "joy-con" in n or n == "pro controller":
		return "nintendo"
	if n == "wireless controller":     # so meldet sich ein DualShock 4
		return "ps"
	return "generic"

func _use_pad(id: int, announce: bool):
	var info: Dictionary = Input.get_joy_info(id)
	var vendor: = str(info.get("vendor_id", "0")).to_int()
	pad_id = id
	pad_name = Input.get_joy_name(id)
	var t: = classify(pad_name, vendor)
	if info.has("xinput_index"):
		t = "xbox"
	var changed: = t != pad_type
	pad_type = t
	G.cfg.pad_last = t
	if changed:
		apply()
	if announce:
		toast(G.t("%s erkannt") % G.t(TYPES[t]))
	pad_changed.emit()

func _on_joy(id: int, connected: bool):
	if connected:
		_use_pad(id, true)
		return
	if id != pad_id:
		return
	_release_all()
	pad_id = -1
	pad_name = ""
	var rest: = Input.get_connected_joypads()
	if not rest.is_empty():
		_use_pad(rest[0], true)
		return
	toast(G.t("Controller getrennt"))
	_set_device("kbm")
	pad_changed.emit()
	var m = G.main
	if m and m.in_game and not m.busy and not m.menus.open and not m.cine.running:
		m.menus.pause()

func connected() -> bool:
	return pad_id >= 0

# Einstellungen der erkannten (oder zuletzt benutzten) Controller-Art
func pad_cfg(type: = "") -> Dictionary:
	if type == "":
		type = pad_type
	if not G.cfg.pad.has(type):
		G.cfg.pad[type] = PAD_DEFAULTS.duplicate(true)
	var p: Dictionary = G.cfg.pad[type]
	for k in PAD_DEFAULTS:
		if not p.has(k):
			p[k] = PAD_DEFAULTS[k]
	return p

func reset_pad():
	G.cfg.pad.erase(pad_type)
	apply()
	G.save_cfg()

func reset_mouse():
	G.cfg.kbm = {}
	G.cfg.sens = 1.0
	G.cfg.sens_y = 1.0
	G.cfg.invert_x = false
	G.cfg.invert_y = false
	apply()
	G.save_cfg()

func glyph_type() -> String:
	var g: String = pad_cfg().glyphs
	return pad_type if g == "auto" else g

func confirm_button() -> int:
	var c: String = pad_cfg().confirm
	if c == "auto":
		return 1 if pad_type == "nintendo" else 0
	return 1 if c == "right" else 0

func cancel_button() -> int:
	return 1 - confirm_button()

# ---------------------------------------------------------------- Belegung

func action_row(a: String) -> Array:
	for r in ACTIONS:
		if r[0] == a:
			return r
	return []

func default_binds(a: String, pad: bool, type: = "") -> Array:
	var r: = action_row(a)
	var out: Array = (r[4] if pad else r[3]).duplicate()
	if type == "":
		type = pad_type
	if pad:
		# Touchpad gibt es nur bei PlayStation, die Zusatztaste (Share/Aufnahme) nur bei den anderen
		out.erase("b:15" if type == "ps" else "b:20")
	if pad and type == "nintendo":
		# Nintendo: Ausweichen unten (B), Benutzen rechts (A)
		for i in out.size():
			out[i] = "b:1" if out[i] == "b:0" else ("b:0" if out[i] == "b:1" else out[i])
	return out

func binds(a: String, pad: bool) -> Array:
	var store: Dictionary = pad_cfg().binds if pad else G.cfg.kbm
	return store[a] if store.has(a) else default_binds(a, pad)

func _set_binds(a: String, pad: bool, list: Array):
	var store: Dictionary = pad_cfg().binds if pad else G.cfg.kbm
	store[a] = list

func _shares(a: String, b: String) -> bool:
	return SHARED.any(func(p): return p.has(a) and p.has(b))

# Legt code auf Platz slot. War die Taste anderswo belegt, tauschen beide.
# Gibt die Bezeichnungen der betroffenen Aktionen zurück.
func rebind(a: String, pad: bool, slot: int, code: String) -> Array:
	var list: = binds(a, pad).duplicate()
	var old: String = list[slot] if slot < list.size() else ""
	var moved: = []
	for r in ACTIONS:
		var other: String = r[0]
		if other == a or _shares(a, other):
			continue
		var l: = binds(other, pad).duplicate()
		var i: = l.find(code)
		if i < 0:
			continue
		# Wer nur diese eine Taste hatte, bekommt die alte
		if old != "" and l.size() == 1:
			l[i] = old
		else:
			l.remove_at(i)
		_set_binds(other, pad, l)
		moved.append(r[1])
	list.erase(code)
	if slot < list.size():
		list[slot] = code
	else:
		list.append(code)
	_set_binds(a, pad, list)
	apply()
	G.save_cfg()
	return moved

func unbind(a: String, pad: bool, slot: int):
	var list: = binds(a, pad).duplicate()
	if slot < list.size():
		list.remove_at(slot)
		_set_binds(a, pad, list)
		apply()
		G.save_cfg()

static func code_of(e: InputEvent) -> String:
	if e is InputEventKey:
		var k: int = e.physical_keycode if e.physical_keycode else e.keycode
		return "k:" + OS.get_keycode_string(k)
	if e is InputEventMouseButton:
		return "m:%d" % e.button_index
	if e is InputEventJoypadButton:
		return "b:%d" % e.button_index
	if e is InputEventJoypadMotion:
		return "a:%d%s" % [e.axis, "+" if e.axis_value >= 0 else "-"]
	return ""

static func event_of(code: String) -> InputEvent:
	var kind: = code.substr(0, 1)
	var v: = code.substr(2)
	match kind:
		"k":
			var k: = InputEventKey.new()
			k.physical_keycode = OS.find_keycode_from_string(v)
			return k
		"m":
			var m: = InputEventMouseButton.new()
			m.button_index = v.to_int()
			return m
		"b":
			var b: = InputEventJoypadButton.new()
			b.button_index = v.to_int()
			b.device = -1
			return b
	var a: = InputEventJoypadMotion.new()
	a.axis = v.left(-1).to_int()
	a.axis_value = 1.0 if v.ends_with("+") else -1.0
	a.device = -1
	return a

# Schreibt die ganze Belegung in die InputMap
func apply():
	var p: = pad_cfg()
	for r in ACTIONS:
		var a: String = r[0]
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		InputMap.action_erase_events(a)
		var dead: = 0.3
		if a in PAD_MOVES:
			dead = p.dead_l
		elif binds(a, true).any(func(c): return c.begins_with("a:")):
			dead = p.trigger
		InputMap.action_set_deadzone(a, dead)
		for code in binds(a, false) + binds(a, true):
			InputMap.action_add_event(a, event_of(code))
	var ax: = 2 if p.swap_sticks else 0
	for m in [["forward", ax + 1, "-"], ["back", ax + 1, "+"], ["left", ax, "-"], ["right", ax, "+"]]:
		InputMap.action_add_event(m[0], event_of("a:%d%s" % [m[1], m[2]]))
	# Esc und Start öffnen immer das Menü, damit man sich nie aussperren kann
	if not InputMap.has_action("menu"):
		InputMap.add_action("menu")
	InputMap.action_erase_events("menu")
	InputMap.action_add_event("menu", event_of("k:Escape"))
	InputMap.action_add_event("menu", event_of("b:6"))

# ---------------------------------------------------------------- Ereignisse

func _input(e):
	observe(e)

# Merkt sich Gerät und Achsen. Menüs rufen das selbst auf, weil sie Ereignisse verbrauchen,
# bevor sie hier ankämen.
func observe(e: InputEvent):
	if e is InputEventKey or e is InputEventMouseButton:
		if e.pressed:
			_set_device("kbm")
	elif e is InputEventMouseMotion:
		if e.relative.length() > 6.0:
			_set_device("kbm")
	elif e is InputEventJoypadButton:
		if e.pressed:
			_claim(e.device)
	elif e is InputEventJoypadMotion:
		var key: = "%d%s" % [e.axis, "+" if e.axis_value >= 0 else "-"]
		var opposite: = "%d%s" % [e.axis, "-" if e.axis_value >= 0 else "+"]
		var thresh: float = pad_cfg().trigger if e.axis >= 4 else 0.5
		var down: = absf(e.axis_value) > thresh
		_axis_down[opposite] = false
		if down and not _axis_down.get(key, false):
			_fresh_event = e.get_instance_id()
		# Beim Loslassen etwas Spiel, damit die Schwelle nicht flattert
		_axis_down[key] = down or (_axis_down.get(key, false) and absf(e.axis_value) > thresh * 0.7)
		if absf(e.axis_value) > 0.5:
			_claim(e.device)

func _claim(id: int):
	if id != pad_id and id in Input.get_connected_joypads():
		_use_pad(id, false)
	_set_device("pad")

func _set_device(d: String):
	if device == d:
		return
	device = d
	if d == "kbm":
		stop_vibration()
	device_changed.emit()

# Wahr genau beim Drücken der Aktion. Ein gehaltener Trigger oder Stick meldet sich
# ständig neu, zählt hier aber nur einmal.
func pressed(e: InputEvent, a: String) -> bool:
	if not e.is_action_pressed(a):
		return false
	if e is InputEventJoypadMotion:
		return e.get_instance_id() == _fresh_event
	return true

# Teilen sich Ausweichen und Sprinten eine Controller-Taste?
func _tap_hold_code(e: InputEvent) -> String:
	if not (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		return ""
	var code: = code_of(e)
	return code if binds("evade", true).has(code) and binds("sprint", true).has(code) else ""

# Verarbeitet Ausweichen und Sprinten. Wahr, wenn jetzt ausgewichen werden soll.
func evade_event(e: InputEvent) -> bool:
	var code: = _tap_hold_code(e)
	if code != "":
		if pressed(e, "evade") and _tap_code == "":
			_tap_code = code
			_tap_time = 0.0
			_tap_long = false
		elif _tap_code == code and not _code_down(code):
			var quick: = not _tap_long
			_tap_code = ""
			return quick
		return false
	if pad_cfg().sprint_toggle and (e is InputEventJoypadButton or e is InputEventJoypadMotion) and pressed(e, "sprint"):
		_sprint_on = not _sprint_on
	return pressed(e, "evade")

func _code_down(code: String) -> bool:
	if pad_id < 0:
		return false
	if code.begins_with("b:"):
		return Input.is_joy_button_pressed(pad_id, code.substr(2).to_int())
	var ax: = code.substr(2).left(-1).to_int()
	var v: = Input.get_joy_axis(pad_id, ax) * (1.0 if code.ends_with("+") else -1.0)
	return v > (float(pad_cfg().trigger) if ax >= 4 else 0.5)

func sprint_wanted(moving: bool) -> bool:
	if not moving:
		_sprint_on = false
		return false
	if _sprint_on:
		return true
	if _tap_code != "":
		return _tap_long and not pad_cfg().sprint_toggle
	if not Input.is_action_pressed("sprint"):
		return false
	# Im Umschalt-Modus zählt der Controller nur über _sprint_on
	if pad_cfg().sprint_toggle and binds("sprint", true).any(_code_down):
		return false
	# Die geteilte Taste, die niemand in der Figur gedrückt hat (z. B. aus einem Menü), zählt nicht
	for code in binds("sprint", true):
		if binds("evade", true).has(code) and _code_down(code):
			return false
	return true

func _release_all():
	_tap_code = ""
	_sprint_on = false
	_axis_down = {}
	stop_vibration()

func forget_hold():
	_tap_code = ""

# ---------------------------------------------------------------- Sticks

func _stick(left: bool) -> Vector2:
	if pad_id < 0:
		return Vector2.ZERO
	var x: = 0 if left else 2
	return Vector2(Input.get_joy_axis(pad_id, x), Input.get_joy_axis(pad_id, x + 1))

# Kamera-Stick mit runder Totzone und Kennlinie
func look_vector() -> Vector2:
	var p: = pad_cfg()
	var v: = _stick(p.swap_sticks)
	var len: = v.length()
	var dead: float = p.dead_r
	if len <= dead:
		return Vector2.ZERO
	var k: float = pow(clampf((len - dead) / (0.97 - dead), 0.0, 1.0), CURVES[int(p.curve)][1])
	return v / len * k

func move_deadzone() -> float:
	return float(pad_cfg().dead_l)

# Kurzes Ausschlagen des Kamera-Sticks wechselt das Ziel: -1, 0 oder 1
func flick() -> int:
	var p: = pad_cfg()
	var x: = _stick(p.swap_sticks).x
	if absf(x) < 0.35:
		_flick_armed = true
	elif _flick_armed and absf(x) > 0.75 and p.flick:
		_flick_armed = false
		return 1 if x > 0 else -1
	return 0

# ---------------------------------------------------------------- Vibration

# schwach: feiner Motor, stark: wuchtiger Motor, je 0..1. fade: klingt aus
func rumble(weak: float, strong: float, time: float, fade: = false):
	if pad_id < 0 or device != "pad" or not pad_cfg().vib:
		return
	_pulses.append([clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), time, time, fade])
	if _pulses.size() > 12:
		_pulses.pop_front()
	_drive(0.0)

# Zwei Schläge nacheinander (Schluck, Herzschlag, Parade)
func rumble_double(weak: float, strong: float, time: float, gap: float):
	rumble(weak, strong, time)
	get_tree().create_timer(time + gap, true, false, true).timeout.connect(rumble.bind(weak * 0.7, strong * 0.7, time))

func stop_vibration():
	_pulses.clear()
	if _vib_now != Vector2.ZERO and pad_id >= 0:
		_vib_stop()
	_vib_now = Vector2.ZERO

func _drive(delta: float):
	var out: = Vector2.ZERO
	var rest: = 0.0
	for p in _pulses:
		p[2] -= delta
		if p[2] <= 0.0:
			continue
		var k: float = p[2] / p[3] if p[4] else 1.0
		out.x = maxf(out.x, p[0] * k)
		out.y = maxf(out.y, p[1] * k)
		rest = maxf(rest, p[2])
	_pulses = _pulses.filter(func(p): return p[2] > 0.0)
	if pad_id < 0:
		return
	out *= float(pad_cfg().vib_level)
	_vib_sent -= delta
	if out.length() < 0.01:
		if _vib_now != Vector2.ZERO:
			_vib_stop()
			_vib_now = Vector2.ZERO
	# Nur bei spürbarer Änderung neu senden (macOS startet jedes Mal ein neues Muster)
	elif (out - _vib_now).length() > 0.07 or _vib_sent <= 0.0:
		_vib_start(out.x, out.y, rest + 0.02)
		_vib_now = out
		_vib_sent = rest

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release_all()

# ---------------------------------------------------------------- Ablauf

func _process(game_delta):
	# Echtzeit, auch während Zeitlupe
	var delta: = minf(game_delta / maxf(Engine.time_scale, 0.05), 0.1)
	_drive(delta)
	if _tap_code != "":
		_tap_time += delta
		if _tap_time >= TAP_TIME and not _tap_long:
			_tap_long = true
			if pad_cfg().sprint_toggle:
				_sprint_on = true
		if not _code_down(_tap_code) and _tap_long:
			_tap_code = ""
	if _toast:
		_toast_t -= delta
		_toast.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
		_toast.visible = _toast_t > 0.0

func _build_toast():
	var layer: = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_toast = Label.new()
	_toast.add_theme_font_override("font", UI.BODY_FONT)
	_toast.add_theme_font_size_override("font_size", 22)
	_toast.add_theme_color_override("font_color", UI.TITLE)
	_toast.add_theme_stylebox_override("normal", UI.panel(34, 10, true))
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.offset_top = 6
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_toast)

func toast(text: String, t: = 2.6):
	if not _toast:
		return
	_toast.text = text
	_toast.reset_size()
	_toast_t = t

# ---------------------------------------------------------------- Namen

const KEY_NAMES: = {"Space": "Leertaste", "Shift": "Umschalt", "Ctrl": "Strg", "Escape": "Esc", "Up": "↑", "Down": "↓", "Left": "←", "Right": "→", "Enter": "Eingabe", "Backspace": "Rücktaste", "CapsLock": "Feststell", "Delete": "Entf", "Insert": "Einfg", "PageUp": "Bild↑", "PageDown": "Bild↓", "Home": "Pos1", "End": "Ende"}
const MOUSE_NAMES: = {1: "Linke Maustaste", 2: "Rechte Maustaste", 3: "Mittlere Maustaste", 4: "Mausrad hoch", 5: "Mausrad runter", 8: "Daumentaste 1", 9: "Daumentaste 2"}

static func key_label(v: String) -> String:
	var phys: = OS.find_keycode_from_string(v)
	var s: = v
	# Buchstaben so zeigen, wie sie auf der Tastatur stehen (QWERTZ)
	if DisplayServer.get_name() != "headless" and v.length() == 1:
		var k: = DisplayServer.keyboard_get_keycode_from_physical(phys)
		if k != 0:
			s = OS.get_keycode_string(k)
	return G.t(KEY_NAMES[s]) if KEY_NAMES.has(s) else s

func button_label(i: int, type: = "") -> String:
	if type == "":
		type = glyph_type()
	var face: Array = {"xbox": ["A", "B", "X", "Y"], "generic": ["A", "B", "X", "Y"], "nintendo": ["B", "A", "Y", "X"],
		"ps": [G.t("Kreuz"), G.t("Kreis"), G.t("Quadrat"), G.t("Dreieck")]}[type]
	if i < 4:
		return face[i]
	var names: Dictionary = {
		4: {"ps": "Create", "nintendo": "−", "xbox": "View", "generic": "Select"},
		5: {"ps": "PS", "nintendo": "Home", "xbox": "Xbox", "generic": "Home"},
		6: {"ps": "Options", "nintendo": "+", "xbox": "Menu", "generic": "Start"},
		7: {"ps": "L3", "nintendo": "L-Stick", "xbox": "LS", "generic": "L3"},
		8: {"ps": "R3", "nintendo": "R-Stick", "xbox": "RS", "generic": "R3"},
		9: {"ps": "L1", "nintendo": "L", "xbox": "LB", "generic": "L1"},
		10: {"ps": "R1", "nintendo": "R", "xbox": "RB", "generic": "R1"},
	}
	if names.has(i):
		return names[i][type]
	match i:
		11: return G.t("Steuerkreuz ↑")
		12: return G.t("Steuerkreuz ↓")
		13: return G.t("Steuerkreuz ←")
		14: return G.t("Steuerkreuz →")
		15: return {"ps": "Mute", "nintendo": G.t("Aufnahme"), "xbox": "Share"}.get(type, G.t("Zusatztaste"))
		20: return "Touchpad"
	return G.t("Taste %d") % i

func code_label(code: String) -> String:
	var v: = code.substr(2)
	match code.substr(0, 1):
		"k":
			return key_label(v)
		"m":
			return G.t(MOUSE_NAMES.get(v.to_int(), G.t("Maustaste %d") % v.to_int()))
		"b":
			return button_label(v.to_int())
	var ax: = v.left(-1).to_int()
	var t: = glyph_type()
	if ax == 4:
		return {"ps": "L2", "nintendo": "ZL", "xbox": "LT"}.get(t, "L2")
	if ax == 5:
		return {"ps": "R2", "nintendo": "ZR", "xbox": "RT"}.get(t, "R2")
	var dir: String = ["←", "→"][int(v.ends_with("+"))] if ax % 2 == 0 else ["↑", "↓"][int(v.ends_with("+"))]
	return G.t("L-Stick %s" if ax < 2 else "R-Stick %s") % dir

# Erste passende Taste der Aktion für das gerade benutzte Gerät, "" wenn keine
func code_for(a: String, pad: = device == "pad") -> String:
	if a == "menu":
		return "b:6" if pad else "k:Escape"
	var list: = binds(a, pad)
	if pad:
		# Tasten, die es auf diesem Controller gibt, zuerst
		for c in list:
			if c == "b:20" and glyph_type() != "ps":
				continue
			return c
		return ""
	return list[0] if not list.is_empty() else ""

# Taste, mit der man aus dem Lauf springt
func jump_code() -> String:
	if device == "pad":
		var e: = code_for("evade", true)
		if binds("sprint", true).has(e):
			return code_for("jump", true)
		return e
	return code_for("evade", false)

func name_of(a: String) -> String:
	if a == "jumpkey":
		var j: = jump_code()
		return code_label(j) if j != "" else "–"
	if a == "move":
		if device == "pad":
			return G.t("rechter Stick" if pad_cfg().swap_sticks else "linker Stick")
		return " ".join(["forward", "left", "back", "right"].map(_short))
	if a == "look":
		if device == "pad":
			return G.t("linker Stick" if pad_cfg().swap_sticks else "rechter Stick")
		return G.t("Maus")
	var c: = code_for(a)
	return code_label(c) if c != "" else "–"

func _short(a: String) -> String:
	var c: = code_for(a, false)
	return code_label(c) if c != "" else "–"

# Ersetzt {aktion} im (schon übersetzten) Text durch den Namen der Taste
func fmt(text: String) -> String:
	if not "{" in text:
		return text
	for a in ["move", "look", "jumpkey"] + ACTIONS.map(func(r): return r[0]):
		var tag: String = "{%s}" % a
		if tag in text:
			text = text.replace(tag, name_of(a))
	return text

# Probevibration aus den Einstellungen, auch wenn gerade mit der Maus geklickt wird
func test_rumble():
	if pad_id < 0:
		toast(G.t("Kein Controller verbunden"))
		return
	if not pad_cfg().vib:
		return
	var k: float = pad_cfg().vib_level
	_vib_start(0.6 * k, 0.9 * k, 0.35)

# Einzige Stellen, die den Motor ansteuern
func _vib_start(weak: float, strong: float, time: float):
	Input.start_joy_vibration(pad_id, weak, strong, time)
	_usb_rumble(weak, strong, time)
	_ps_rumble(weak, strong, time)

func _vib_stop():
	Input.stop_joy_vibration(pad_id)
	_usb_rumble(0.0, 0.0, 0.0)
	_ps_rumble(0.0, 0.0, 0.0)

# macOS gibt die Vibration bei Xbox-Controllern am Kabel nicht weiter, deshalb
# schickt ein kleines Hilfsprogramm sie direkt (tools/xbox_usb_rumble).
# Über Bluetooth tut es nichts, dort reicht Godot selbst.
func _usb_rumble(weak: float, strong: float, time: float):
	if pad_type != "xbox" or OS.get_name() != "macOS":
		return
	if not _usb_tried:
		_usb_tried = true
		var path: = ProjectSettings.globalize_path(USB_RUMBLE)
		if FileAccess.file_exists(path):
			_usb_pipe = OS.execute_with_pipe(path, [])
	if _usb_pipe.is_empty() or not OS.is_process_running(_usb_pipe.pid):
		return
	var io: FileAccess = _usb_pipe.stdio
	io.store_string("%d %d %d\n" % [roundi(strong * 100.0), roundi(weak * 100.0), roundi(time * 1000.0)])
	io.flush()

# Windows gibt die Vibration bei PlayStation-Controllern nicht über XInput weiter,
# deshalb schickt ein kleines Hilfsprogramm sie direkt per HID (tools/ps_usb_rumble).
# Nur am USB-Kabel; über Bluetooth oder mit Steam Input reicht Godot selbst.
func _ps_rumble(weak: float, strong: float, time: float):
	if pad_type != "ps" or OS.get_name() != "Windows":
		return
	if _ps_pipe.is_empty() or not OS.is_process_running(_ps_pipe.pid):
		_ps_pipe = {}
		var path: = ProjectSettings.globalize_path(PS_RUMBLE)
		if not FileAccess.file_exists(path):
			return
		_ps_pipe = OS.execute_with_pipe(path, [])
		if _ps_pipe.is_empty():
			return
	var io: FileAccess = _ps_pipe.stdio
	io.store_string("%d %d %d\n" % [roundi(strong * 255.0), roundi(weak * 255.0), roundi(time * 1000.0)])
	io.flush()
