extends Player
# Figur eines Mitspielers: zeigt, was dessen Rechner meldet. Treffer, die der Gastgeber
# hier feststellt, gehen an den Besitzer; der prüft Parade, Ausweichen und Block selbst.

var peer := 0
var shown_name := ""
var _to := Vector3.ZERO
var _rig_pos := Vector3.ZERO
var _rig_yaw := 0.0
var _look := ""
var _seq := -1
var area := ""
var resting_remote := false
var label: Label3D
var revive: Interactable
var _sent_push := 0.0
var on_floor := true


func _ready():
	add_to_group("player")
	target_group = "enemy"
	setup_body(0.38, 1.8, 2)
	collision_layer = 0
	collision_mask = 0
	rig = Rig.new()
	rig.alias = Rig.HELD
	add_child(rig)
	rest = BonfireRest.new(self)
	add_child(rest)
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.004
	label.font_size = 40
	label.outline_size = 10
	label.modulate = Color(0.95, 0.9, 0.75)
	label.position = Vector3(0, 2.35, 0)
	add_child(label)
	revive = Interactable.new("", func(): Net.sync.revive(peer), 1.4)
	revive.cond = func(): return dead and visible
	add_child(revive)
	revive.set_meta("local_only", true)
	_to = global_position


func apply(d: Array) -> void:
	if d[20] <= _seq:
		return
	_seq = d[20]
	area = d[0]
	var here: bool = G.main.world != null and area == G.main.world.area
	visible = here
	_to = d[1]
	yaw = d[2]
	_rig_yaw = d[3]
	_rig_pos = d[4]
	var cur: String = d[5]
	var at: float = d[6]
	var speed: float = d[7]
	state = d[8]
	hp = d[9]
	max_hp = d[10]
	dead = d[11]
	iframes = 1.0 if d[12] else 0.0
	resting_remote = state == "sit"
	velocity = d[13]
	sprinting = d[14]
	on_floor = d[19]
	var look := "%s|%s|%s" % [d[16], d[17], d[18]]
	if look != _look:
		_look = look
		rig.outfit(Rig.ARMOR_SETS[d[16]])
		rig.set_weapon(G.WEAPONS[d[17]].mesh)
		rig.set_shield(G.SHIELDS[d[18]].mesh)
		rig.haltung(G.WEAPONS[d[17]].mesh, G.SHIELDS[d[18]].mesh)
		rig.cur = ""
	shown_name = String(d[21])
	var bar := int(ceil(10.0 * clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)))
	label.text = "%s\n%s" % [shown_name, G.t("gefallen") if dead else "|".repeat(bar)]
	# d[22] fehlt bei aelteren Staenden: dann gilt die Bewegung als laufend
	var done: bool = d.size() > 22 and not d[22]
	if cur != "":
		rest.remote_pose(cur, at, done)
		if rig.cur != cur:
			rig.play(cur, 0.12, speed, at if at > 0.05 else -1.0)
			if done and rig.ap.has_animation(rig.clip(cur)):
				rig.ap.seek(rig.length(cur), false)
		elif done:
			# Beim Besitzer ist der Clip ausgelaufen (z. B. Todespose): Endhaltung halten
			rig.ap.speed_scale = speed
			if rig.ap.has_animation(rig.clip(cur)) and rig.ap.is_playing() and rig.ap.current_animation_position < rig.length(cur) - 0.02:
				rig.ap.seek(rig.length(cur), false)
		else:
			rig.ap.speed_scale = speed
			if rig.ap.is_playing() and absf(rig.ap.current_animation_position - at) > 0.2:
				rig.ap.seek(at, false)
	elif rig.cur.begins_with("rest/"):
		rest.remote_pose("", at, true)
	rig.set_trail(d[15])
	revive.prompt = G.t("%s wiederbeleben") % shown_name


func is_on_floor_remote() -> bool:
	return on_floor


func _physics_process(delta):
	if _to.distance_to(global_position) > 4.0:
		global_position = _to
	else:
		global_position = global_position.lerp(_to, minf(1.0, delta * 18.0))
	rig.rotation.y = lerp_angle(rig.rotation.y, _rig_yaw, minf(1.0, delta * 20.0))
	rig.position = rig.position.lerp(_rig_pos, minf(1.0, delta * 20.0))
	# Schübe, die Bosse hier setzen (Gravitationsfeld, Druck), an den Besitzer weitergeben
	_sent_push -= delta
	if push.length() > 0.5 and Net.hosting and _sent_push <= 0.0:
		_sent_push = 0.1
		Net.sync.push_player(peer, push)
	push = Vector3.ZERO


func _process(_d):
	pass


func _unhandled_input(_e):
	pass


func resting() -> bool:
	return resting_remote


func current_target():
	return null


func receive_hit(from, dmg: float, poise_dmg: float, parryable: bool, info: = {}):
	if not Net.hosting or dead or not visible:
		return
	# Geschosse, Wellen und Einschläge rechnet der Besitzer selbst
	for k in ["projectile", "wave", "strike", "splash"]:
		if info.has(k):
			return
	Net.sync.hurt(peer, from, dmg, poise_dmg, parryable, info)


func ignite(_power: float = 1.0):
	pass


func die():
	pass


func damage_raw(_v: float):
	pass
