extends Node
# Gegner, Bosse, Kampftreffer, Effekte und Welt zwischen den Rechnern.
# Der Gastgeber rechnet; die anderen zeigen "Puppen" (Enemy.puppet()) und melden ihre Treffer.

const LevelEdits = preload("res://scripts/world/level_edits.gd")
const SNAP := 1.0 / 20.0
const SELF_REVIVE := 25.0

var enemies := {}       # nid -> Enemy
var projs := {}         # nid -> Projektil
var _snaps := {}        # nid -> letzter Stand (Gast)
var _sent := {}         # nid -> [Zeit, Kurzfassung] (Gastgeber)
var _t := 0.0
var _serial := 0
var _queue: Array = []  # Befehle, die auf das Ende einer Sequenz warten
var _retarget := {}
var _down_t := 0.0
var _wiping := false


func reset() -> void:
	enemies.clear()
	projs.clear()
	_snaps.clear()
	_sent.clear()
	_queue.clear()
	_retarget.clear()
	_down_t = 0.0
	_wiping = false


func next_id(prefix: String) -> String:
	_serial += 1
	return "%s%d_%d" % [prefix, Net.my_id(), _serial]


# ---------------------------------------------------------------- Anmeldung

static func nid_of(e) -> String:
	return String(e.get_meta("nid", ""))


func register(e) -> void:
	var nid := nid_of(e)
	if nid == "":
		if e is Boss and e.is_partner:
			nid = "partner_" + e.id
		elif e is Boss:
			nid = "boss_" + e.id
		elif e.has_meta("ent"):
			nid = "w_" + String(e.get_meta("ent"))
		elif e.type.begins_with("npc_"):
			nid = e.type
		else:
			nid = next_id("d")
		e.set_meta("nid", nid)
	enemies[nid] = e
	e.tree_exiting.connect(func():
		if enemies.get(nid) == e:
			enemies.erase(nid))


func enemy(nid: String):
	var e = enemies.get(nid)
	return e if e != null and is_instance_valid(e) else null


# Gastgeber hat einen Gegner außerhalb der Gebietsliste erschaffen (Beschwörung)
func summoned(e) -> void:
	if Net.hosting:
		_summon.rpc(nid_of(e), e.type, e.global_position, e.yaw, e.d.hp)


@rpc("authority", "reliable")
func _summon(nid: String, type: String, pos: Vector3, yaw: float, hp: float) -> void:
	if not _ready_world() or enemy(nid) != null or EnemyData.get_type(type).is_empty():
		return
	var e := Enemy.new()
	e.init_type(type)
	e.d.runes = 0
	e.d.hp = hp
	e.d.erase("drop")
	e.set_meta("nid", nid)
	e.position = pos
	e.yaw = yaw
	G.main.world.add_child(e)
	G.main.world.enemies.append(e)
	e.rise()


func _ready_world() -> bool:
	return Net.active and Net.welcomed and G.main != null and G.main.world != null and G.main.player != null and G.main.in_game


# Gast hat ein Gebiet aufgebaut: was fehlt oder schon tot ist, nachfragen
func ask_state() -> void:
	if Net.is_client() and G.main.world:
		_snaps.clear()
		_ask.rpc_id(1, G.main.world.area)


@rpc("any_peer", "reliable")
func _ask(area: String) -> void:
	if not Net.hosting or G.main.world == null or G.main.world.area != area:
		return
	send_enemy_list(multiplayer.get_remote_sender_id())


func send_enemy_list(id: int) -> void:
	var out: Array = []
	for nid in enemies:
		var e = enemy(nid)
		if e == null:
			continue
		var dyn: bool = not (e is Boss) and not e.has_meta("ent") and not e.type.begins_with("npc_")
		out.append([nid, e.dead, dyn, e.type, e.global_position, e.yaw, e.max_hp, e.phase if e is Boss else 1])
	_list.rpc_id(id, out)


@rpc("authority", "reliable")
func _list(list: Array) -> void:
	if not _ready_world():
		return
	for x in list:
		var e = enemy(x[0])
		if e == null and x[2]:
			_summon(x[0], x[3], x[4], x[5], x[6])
			e = enemy(x[0])
		if e == null:
			continue
		if x[1]:
			e.net_remove()
		elif e is Boss:
			while e.phase < x[7]:
				e.applied = false
				e.apply_phase_look()


# ---------------------------------------------------------------- Welt

func world_data() -> Dictionary:
	var S: Dictionary = G.S
	var flags := {}
	for f in S.get("flags", {}):
		if Net.shared_flag(f):
			flags[f] = S.flags[f]
	return {"flags": flags, "bonfires": S.get("bonfires", []), "bonfire": S.get("bonfire", "hub_fire"), "quests": S.get("quests", {})}


func merge_world(d: Dictionary) -> void:
	var changed := false
	for f in d.flags:
		if d.flags[f] and not G.flag(f) and Net.shared_flag(f):
			G.S.flags[f] = d.flags[f]
			changed = true
	for b in d.bonfires:
		if not G.S.bonfires.has(b):
			G.S.bonfires.append(b)
	for q in d.quests:
		if int(d.quests[q]) > int(G.S.quests.get(q, 0)):
			G.S.quests[q] = int(d.quests[q])
			changed = true
	if changed and G.main.world:
		G.main.world.open_passages()


# Im Level-Editor veränderte Karten: alle spielen die Fassung des Gastgebers
func map_data() -> Dictionary:
	var out := {}
	var dir := DirAccess.open("res://maps")
	if dir:
		for f in dir.get_files():
			if f.ends_with(".json"):
				out[f] = FileAccess.get_file_as_string("res://maps/" + f)
	return out


func apply_maps(maps: Dictionary) -> void:
	LevelEdits.host_maps = maps


# ---------------------------------------------------------------- Gastgeber: Ziele und Stand senden

func retarget(e) -> void:
	var list: Array = Net.players()
	if list.size() <= 1:
		e.player = G.main.player
		return
	var cur = e.player
	var valid: bool = cur != null and is_instance_valid(cur) and list.has(cur) and not cur.dead
	if valid and e.state in ["attack", "tp", "crit"]:
		return
	var best = null
	var bd := INF
	for p in list:
		if p.dead or p.resting():
			continue
		var d: float = p.global_position.distance_to(e.global_position)
		if d < bd:
			bd = d
			best = p
	if best == null:
		if not valid:
			e.player = _first_alive(list)
		return
	if e is Boss:
		# Bosse wechseln das Ziel auch zwischendurch
		var next: float = _retarget.get(e, 0.0)
		if not valid or Time.get_ticks_msec() * 0.001 > next:
			var alive := list.filter(func(p): return not p.dead)
			e.player = alive[randi() % alive.size()]
			_retarget[e] = Time.get_ticks_msec() * 0.001 + randf_range(6.0, 10.0)
	elif not valid or bd < cur.global_position.distance_to(e.global_position) * 0.6:
		e.player = best


func _first_alive(list: Array):
	for p in list:
		if not p.dead:
			return p
	return G.main.player


func _physics_process(delta: float) -> void:
	if not _ready_world():
		return
	_run_queue()
	_tick_down(delta)
	if not Net.hosting or Net.roster.is_empty():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = SNAP
	var now := Time.get_ticks_msec()
	var batch: Array = []
	for nid in enemies:
		var e = enemy(nid)
		if e == null:
			continue
		var idle: bool = not e.aggro and e.state in ["idle", "lurk", "dormant"] or (e.dead and e.st > 4.0)
		var last: int = _sent.get(nid, 0)
		if idle and now - last < 500:
			continue
		_sent[nid] = now
		batch.append(_pack(nid, e))
		if batch.size() >= 5:
			_snap.rpc(G.main.world.area, now, batch)
			batch = []
	if not batch.is_empty():
		_snap.rpc(G.main.world.area, now, batch)


func _pack(nid: String, e) -> Array:
	var cur := ""
	var at := 0.0
	var speed := 1.0
	if e.rig != null:
		cur = e.rig.cur
		var ap = e.rig.ap
		if ap is AnimationPlayer:
			if ap.is_playing():
				at = ap.current_animation_position
			speed = ap.speed_scale
		elif ap != null:
			at = ap.t
			speed = ap.speed_scale
	var out := [nid, e.global_position, e.yaw, e.rig.rotation.y, e.rig.position.y, cur, at, speed, e.state, e.hp, e.max_hp,
		e.poise, e.aggro, e.visible, e.rig.visible, e.collision_layer, e.aphase, e.max_poise]
	if e is Boss:
		out.append([e.active, e.broken, e.guarded, e.ward_lift, e.transitioning, e.pending, e.gen])
	return out


@rpc("authority", "unreliable")
func _snap(area: String, stamp: int, batch: Array) -> void:
	if not _ready_world() or G.main.world.area != area:
		return
	for x in batch:
		var old: Array = _snaps.get(x[0], [])
		if not old.is_empty() and old[0] > stamp:
			continue
		_snaps[x[0]] = [stamp, x]


# ---------------------------------------------------------------- Gast: Puppen bewegen

func puppet_tick(e, delta: float) -> void:
	e.st += delta
	e.last_hurt += delta
	e.shown_dmg = e.shown_dmg if e.last_hurt < 2.5 else 0.0
	var entry = _snaps.get(nid_of(e))
	if entry == null:
		return
	var x: Array = entry[1]
	if e.dead:
		# nach dem Tod läuft die Animation hier weiter, nur der Ort folgt noch
		e.global_position = e.global_position.lerp(x[1], minf(1.0, delta * 10.0))
		if e.st > 90.0 and not e.is_in_group("boss"):
			e.visible = false
			e.set_physics_process(false)
		return
	var p: Vector3 = x[1]
	var old: Vector3 = e.global_position
	e.global_position = p if old.distance_to(p) > 4.0 else old.lerp(p, minf(1.0, delta * 18.0))
	e.velocity = (e.global_position - old) / maxf(delta, 0.001)
	e.yaw = x[2]
	e.rig.rotation.y = lerp_angle(e.rig.rotation.y, x[3], minf(1.0, delta * 20.0))
	e.rig.position.y = lerpf(e.rig.position.y, x[4], minf(1.0, delta * 20.0))
	var cur: String = x[5]
	var changed: bool = cur != "" and e.rig.cur != cur
	if changed:
		e.rig.play(cur, 0.12, x[7], x[6] if x[6] > 0.05 else -1.0)
	elif cur != "":
		var ap = e.rig.ap
		if ap != null:
			ap.speed_scale = x[7]
			if ap is AnimationPlayer:
				if ap.is_playing() and absf(ap.current_animation_position - x[6]) > 0.25:
					ap.seek(x[6], false)
			elif absf(ap.t - x[6]) > 0.25:
				ap.t = x[6]
	if e.state != x[8]:
		e.set_state(x[8])
		if e.state != "attack":
			e._end_red()
	if x[9] < e.hp:
		e.shown_dmg += e.hp - x[9]
		e.last_hurt = 0.0
	e.hp = x[9]
	e.max_hp = x[10]
	e.poise = x[11]
	e.aggro = x[12]
	e.visible = x[13]
	e.rig.visible = x[14]
	e.collision_layer = x[15]
	e.max_poise = x[17]
	if e.aphase != x[16]:
		e.aphase = x[16]
		e.rig.set_trail(e.state == "attack" and e.aphase == 1)
		if e.aphase >= 1:
			e._end_red()
	if e is Boss and x.size() > 18:
		var b: Array = x[18]
		e.active = b[0]
		if b[1] and not e.broken:
			e.broken = true
			e.hp = 0.0
			e._make_marker()
		elif not b[1] and e.broken:
			e.broken = false
			e._drop_marker()
		e.guarded = b[2]
		e.ward_lift = b[3]
		e.pending = b[5]
		e.gen = maxi(e.gen, b[6])


# ---------------------------------------------------------------- Ereignisse

# Befehle, die während einer Zwischensequenz eintreffen, kommen danach dran
func _later(f: Callable) -> void:
	if G.main.busy or G.main.cine.running:
		_queue.append(f)
	else:
		f.call()


func _run_queue() -> void:
	while not _queue.is_empty() and not G.main.busy and not G.main.cine.running:
		_queue.pop_front().call()


func died(e) -> void:
	if Net.active and Net.hosting:
		_die.rpc(nid_of(e), e.d.get("runes", 0))


@rpc("authority", "reliable")
func _die(nid: String, runes: int) -> void:
	if not _ready_world():
		return
	_later(func():
		var e = enemy(nid)
		if e != null and not e.dead:
			e.d.runes = runes
			e.hp = 0
			if e is Boss:
				e.broken = false
				e._drop_marker()
			e.die())


func tell(e, what: String) -> void:
	if Net.active and Net.hosting:
		_tell.rpc(nid_of(e), what)


@rpc("authority", "reliable")
func _tell(nid: String, what: String) -> void:
	var e = enemy(nid)
	if e == null or not _ready_world():
		return
	match what:
		"glint":
			e.glint()
		"red":
			e._end_red()
			e._start_red()


# Sog der eigenen Kunst auf einen Gegner
func pull(e, push: Vector3) -> void:
	_pull.rpc_id(1, nid_of(e), push)


@rpc("any_peer", "reliable")
func _pull(nid: String, push: Vector3) -> void:
	var e = enemy(nid)
	if e != null and Net.hosting:
		e.push = push


# Gastgeber: ein Nahkampftreffer auf die Figur eines Mitspielers
func hurt(peer: int, from, dmg: float, poise_dmg: float, parryable: bool, info: Dictionary) -> void:
	var nid := nid_of(from) if from != null and is_instance_valid(from) else ""
	_hurt.rpc_id(peer, nid, dmg, poise_dmg, parryable, clean(info))


@rpc("authority", "reliable")
func _hurt(nid: String, dmg: float, poise_dmg: float, parryable: bool, info: Dictionary) -> void:
	if not _ready_world():
		return
	var p = G.main.player
	var e = enemy(nid)
	# Wer auf dem eigenen Bildschirm schon weit weg ist, wird nicht getroffen
	if e != null and info.has("an") and p.global_position.distance_to(e.global_position) > float(info.get("reach", 2.0)) + e.radius + 3.0:
		return
	p.receive_hit(e, dmg, poise_dmg, parryable, info)


func push_player(peer: int, push: Vector3) -> void:
	_push.rpc_id(peer, push)


@rpc("authority", "unreliable")
func _push(push: Vector3) -> void:
	if _ready_world() and not G.main.player.dead:
		G.main.player.push = push


# Gast: eigener Treffer auf einen Gegner
func hit(e, dmg: float, poise_dmg: float, info: Dictionary) -> void:
	_hit.rpc_id(1, nid_of(e), dmg, poise_dmg, clean(info))


@rpc("any_peer", "reliable")
func _hit(nid: String, dmg: float, poise_dmg: float, info: Dictionary) -> void:
	var e = enemy(nid)
	if e == null or not Net.hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	var from = Net.player_by_peer(id)
	Net.scope += 1
	Net.scope_skip = id
	e.receive_hit(from, dmg, poise_dmg, false, info)
	Net.scope_skip = 0
	Net.scope -= 1


func critical(e, dmg: float) -> void:
	_crit.rpc_id(1, nid_of(e), dmg)


@rpc("any_peer", "reliable")
func _crit(nid: String, dmg: float) -> void:
	var e = enemy(nid)
	if e != null and Net.hosting:
		e.receive_critical(Net.player_by_peer(multiplayer.get_remote_sender_id()), dmg)


func action(e, what: String) -> void:
	_action.rpc_id(1, nid_of(e), what)


@rpc("any_peer", "reliable")
func _action(nid: String, what: String) -> void:
	var e = enemy(nid)
	if e == null or not Net.hosting:
		return
	match what:
		"deflect":
			e.deflected()
		"hold":
			e.hold_for_critical()
		"ignite":
			e.ignite(1.0)
		"calm":
			if not e.is_in_group("boss") and not e.dead:
				e.aggro = false
				e.chain = null
				e.set_state("return")


# ---------------------------------------------------------------- Bosse

func boss_enter(b) -> void:
	if Net.active and not Net.applying:
		_enter.rpc(nid_of(b))


@rpc("any_peer", "reliable")
func _enter(nid: String) -> void:
	if not _ready_world():
		return
	_later(func():
		var b = enemy(nid)
		if b != null and not b.active and not b.dead:
			G.main.world.select_arena(b)
			G.main.enter_boss(b, true))


func phase(b) -> void:
	if Net.active and Net.hosting:
		_phase.rpc(nid_of(b))


@rpc("authority", "reliable")
func _phase(nid: String) -> void:
	if not _ready_world():
		return
	_later(func():
		var b = enemy(nid)
		if b != null and not b.dead:
			b.pending = false
			b.transitioning = true
			b.applied = false
			b.rig.set_trail(false)
			b.rig.position.y = 0.0
			G.main.boss_phase_cinematic(b)
			if G.main.cine.shots.is_empty():
				G.main.cine.finished.emit.call_deferred())


func finisher(b) -> void:
	if Net.active and not Net.applying:
		_finisher.rpc(nid_of(b))


@rpc("any_peer", "reliable")
func _finisher(nid: String) -> void:
	if not _ready_world():
		return
	_later(func():
		var b = enemy(nid)
		if b != null and not b.dead and b.broken:
			G.main.boss_finisher(b, true))


# ---------------------------------------------------------------- Geschosse, Wellen, Einschläge, Effekte

# Spielerprojektile sind bei den anderen nur Bild; Gegnerprojektile treffen beim Gast selbst
func _owner_kind(owner) -> int:
	if owner != null and is_instance_valid(owner):
		if owner == G.main.player:
			return 1
		if Net.hosting and owner is Enemy:
			return 2
	return 0


func out_projectile(node, pos: Vector3, vel: Vector3, o: Dictionary) -> void:
	var kind := _owner_kind(o.get("owner"))
	if kind == 0:
		return
	var nid := next_id("p")
	node.set_meta("nid", nid)
	projs[nid] = node
	var c := clean(o)
	c.erase("owner")
	c.erase("home")
	var home = o.get("home")
	var home_id := 0
	var home_nid := ""
	if home != null and is_instance_valid(home):
		home_id = Net.peer_of(home)
		if home is Enemy:
			home_nid = nid_of(home)
	_proj.rpc(nid, pos, vel, c, nid_of(o.owner) if kind == 2 else "", home_id, home_nid, G.main.world.area)


@rpc("any_peer", "reliable")
func _proj(nid: String, pos: Vector3, vel: Vector3, o: Dictionary, owner_nid: String, home_id: int, home_nid: String, area: String) -> void:
	if not _ready_world() or G.main.world.area != area:
		return
	o["owner"] = null
	if owner_nid != "":
		o["owner"] = enemy(owner_nid)
	if home_id != 0:
		o["home"] = Net.player_by_peer(home_id)
	elif home_nid != "":
		o["home"] = enemy(home_nid)
	Net.applying = true
	var n = Fx.projectile(G.main.fx_root, pos, vel, o)
	Net.applying = false
	projs[nid] = n


func proj_vel(node) -> void:
	if Net.active and node.has_meta("nid"):
		_pvel.rpc(node.get_meta("nid"), node.global_position, node.vel)


@rpc("any_peer", "reliable")
func _pvel(nid: String, pos: Vector3, vel: Vector3) -> void:
	var n = projs.get(nid)
	if n != null and is_instance_valid(n):
		n.global_position = pos
		n.vel = vel


func out_shock(pos: Vector3, max_r: float, dmg: float, owner, col: Color, speed: float, info: Dictionary) -> void:
	var kind := _owner_kind(owner)
	if kind != 0:
		_shock.rpc(pos, max_r, dmg, col, speed, clean(info), nid_of(owner) if kind == 2 else "", G.main.world.area)


@rpc("any_peer", "reliable")
func _shock(pos: Vector3, max_r: float, dmg: float, col: Color, speed: float, info: Dictionary, owner_nid: String, area: String) -> void:
	if not _ready_world() or G.main.world.area != area:
		return
	var owner = enemy(owner_nid) if owner_nid != "" else null
	Net.applying = true
	Fx.shockwave(G.main.fx_root, pos, max_r, dmg, owner, col, speed, info)
	Net.applying = false


func out_strike(pos: Vector3, r: float, delay: float, dmg: float, owner, kind: String) -> void:
	var who := _owner_kind(owner)
	if who != 0:
		_strike.rpc(pos, r, delay, dmg if who == 2 else 0.0, kind, nid_of(owner) if who == 2 else "", G.main.world.area)


@rpc("any_peer", "reliable")
func _strike(pos: Vector3, r: float, delay: float, dmg: float, kind: String, owner_nid: String, area: String) -> void:
	if not _ready_world() or G.main.world.area != area:
		return
	var owner = enemy(owner_nid) if owner_nid != "" else null
	Net.applying = true
	Fx.strike(G.main.fx_root, pos, r, delay, dmg, owner, kind)
	Net.applying = false


# Rens Schnitte und Sichelwellen: jeder Rechner zeigt sie und prüft nur die eigene Figur
func out_sichel(b, n) -> void:
	if Net.hosting:
		_sichel.rpc(nid_of(b), n.position, n.vel, n.steht, n.breite, n.dmg, n.col)


@rpc("authority", "reliable")
func _sichel(nid: String, pos: Vector3, vel: Vector3, steht: bool, breite: float, dmg: float, col: Color) -> void:
	var b = enemy(nid)
	if b == null or not _ready_world():
		return
	var n = load("res://scripts/bosses/sichel.gd").new()
	n.position = pos
	n.vel = vel
	n.steht = steht
	n.breite = breite
	n.dmg = dmg
	n.col = col
	n.boss = b
	G.main.fx_root.add_child(n)


func out_schnitt(b, n) -> void:
	if Net.hosting:
		_schnitt.rpc(nid_of(b), n.position, n.to, n.breite, n.delay, n.dmg, n.col, n.gen)


@rpc("authority", "reliable")
func _schnitt(nid: String, pos: Vector3, to: Vector3, breite: float, delay: float, dmg: float, col: Color, gen: int) -> void:
	var b = enemy(nid)
	if b == null or not _ready_world():
		return
	b.gen = maxi(b.gen, gen)
	var n = load("res://scripts/bosses/schnitt.gd").new()
	n.position = pos
	n.to = to
	n.breite = breite
	n.delay = delay
	n.dmg = dmg
	n.col = col
	n.boss = b
	n.gen = gen
	G.main.fx_root.add_child(n)


# Auslöser aus dem Level-Editor: was einer auslöst, passiert bei allen
func volume(key: String) -> void:
	if Net.active and not Net.applying:
		_volume.rpc(key)


@rpc("any_peer", "reliable")
func _volume(key: String) -> void:
	if not _ready_world():
		return
	for n in get_tree().get_nodes_in_group("level_volume"):
		if n.key == key:
			Net.applying = true
			n._fire()
			Net.applying = false


# Geräusche und Partikel, die nur auf einem Rechner entstehen
func fx(what: String, args: Array) -> void:
	if not Net.active or Net.scope <= 0 or Net.applying or Net.roster.is_empty() or G.main.world == null:
		return
	for id in Net.roster.keys():
		if id != Net.scope_skip and id != Net.my_id():
			_fx.rpc_id(id, what, args, G.main.world.area)


@rpc("any_peer", "unreliable")
func _fx(what: String, args: Array, area: String) -> void:
	if not _ready_world() or G.main.world.area != area:
		return
	Net.applying = true
	var root: Node = G.main.fx_root
	match what:
		"at":
			A.callv("at", args)
		"burst":
			load("res://scripts/fx.gd").callv("burst", [root] + args)
		"blood":
			load("res://scripts/fx.gd").callv("blood", [root] + args)
		"blood_stain":
			load("res://scripts/fx.gd").callv("blood_stain", [root] + args)
		"blood_burst":
			load("res://scripts/fx.gd").callv("blood_burst", [root] + args)
		"gore":
			load("res://scripts/gore.gd").callv("spawn_remote", [root] + args)
		"bolt":
			load("res://scripts/fx.gd").callv("bolt", [root] + args)
		"pulse":
			load("res://scripts/fx.gd").callv("pulse", [root] + args)
		"subtitle":
			G.main.hud.subtitle(args[0], args[1])
	Net.applying = false


static func clean(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		var v = d[k]
		if typeof(v) in [TYPE_CALLABLE, TYPE_OBJECT, TYPE_SIGNAL, TYPE_RID]:
			continue
		if v is Dictionary:
			v = clean(v)
		elif v is Array:
			if v.any(func(x): return typeof(x) in [TYPE_CALLABLE, TYPE_OBJECT, TYPE_DICTIONARY]):
				continue
		out[k] = v
	return out


# ---------------------------------------------------------------- Gefallen, Wiederbeleben, Neubeginn

# Meine Figur ist gefallen
func local_down() -> void:
	_down_t = SELF_REVIVE
	G.main.hud.banner("DU BIST GEFALLEN", "Ein Mitspieler kann dich wiederbeleben.", 4.0, Color(0.75, 0.08, 0.05))
	if Net.hosting:
		_check_wipe_soon()
	else:
		_downed.rpc_id(1)


@rpc("any_peer", "reliable")
func _downed() -> void:
	if Net.hosting:
		_check_wipe_soon()


func _check_wipe_soon() -> void:
	# kurz warten, bis der letzte Stand aller angekommen ist
	await get_tree().create_timer(1.5).timeout
	check_wipe()


func check_wipe() -> void:
	if not Net.active or not Net.hosting or _wiping or G.main.player == null or not G.main.player.dead:
		return
	for p in Net.remotes.values():
		if is_instance_valid(p) and not p.dead:
			return
	_wiping = true
	_wipe.rpc()
	_wipe()


@rpc("authority", "reliable")
func _wipe() -> void:
	_down_t = 0.0
	if _ready_world():
		await G.main.coop_wipe()
	_wiping = false


func revive(peer: int) -> void:
	_revive.rpc_id(peer)
	G.main.hud.notify(G.t("Mitspieler wiederbelebt"), 2.0)


@rpc("any_peer", "reliable")
func _revive() -> void:
	if _ready_world() and G.main.player.dead and not _wiping:
		_down_t = 0.0
		G.main.coop_stand_up(false)


func _boss_fight() -> bool:
	var b = G.main.world.boss
	return b != null and is_instance_valid(b) and b.active and not b.dead


func _tick_down(delta: float) -> void:
	if _down_t <= 0.0 or not G.main.player.dead or G.main.busy:
		return
	if _boss_fight():
		_down_t = maxf(_down_t, 8.0)
		return
	_down_t -= delta
	if _down_t <= 0.0:
		G.main.coop_stand_up(true)
