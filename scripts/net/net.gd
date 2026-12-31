extends Node
# Koop-Sitzung (Autoload "Net"): Verbinden (Epic oder LAN), Mitspieler, Gebiet und Welt.
# Im Einzelspieler bleibt alles hier untätig: active ist false, jeder Haken im Spiel prüft das zuerst.
#
# Rollen: Der Gastgeber rechnet Gegner und Bosse. Jeder rechnet seine eigene Figur selbst
# (Bewegung, Angriffe, Parade, erlittene Treffer), damit sich das Spiel ohne Verzögerung anfühlt.

const VERSION := "coop-1"
const MAX_PLAYERS := 4
const PORT := 7777
const BUCKET := "crownofashes:coop"
const HP_PER_PLAYER := 0.65            # zusätzliches Gegnerleben je Mitspieler
const RemoteScript = preload("res://scripts/net/remote_player.gd")
const SyncScript = preload("res://scripts/net/world_sync.gd")

signal roster_changed
signal failed(msg: String)

var active := false
var hosting := false
var epic := false
var room_code := ""
var address := ""                       # LAN: Adresse des Gastgebers
var roster := {}                        # peer -> Info (ohne mich selbst)
var remotes := {}                       # peer -> RemotePlayer
var sync                               # world_sync.gd
var scope := 0                          # > 0: Effekte und Geräusche an die anderen weitergeben
var scope_skip := 0                     # dieser Mitspieler bekommt sie nicht (er sieht sie schon selbst)
var applying := false                   # gerade wird ein Befehl der anderen ausgeführt
var welcomed := false
var _send_t := 0.0
var _busy := false
var _seq := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	sync = SyncScript.new()
	sync.name = "sync"
	add_child(sync)
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.server_disconnected.connect(func(): _lost("Die Verbindung zum Gastgeber ist getrennt."))


func my_id() -> int:
	return multiplayer.get_unique_id() if active else 1


func is_client() -> bool:
	return active and not hosting


func count() -> int:
	return 1 + roster.size()


# Faktor, um den Gegner im Koop zäher sind (Einzelspieler: genau 1)
func toughness() -> float:
	if not active:
		return 1.0
	return 1.0 + HP_PER_PLAYER * (count() - 1)


func my_info() -> Dictionary:
	var S: Dictionary = G.S
	return {"name": my_name(), "cls": S.get("class", "ritter"), "armor": S.get("armor", ""), "weapon": S.get("weapon", ""), "shield": S.get("shield", "none")}


func my_name() -> String:
	var n := String(G.cfg.get("coop_name", "")).strip_edges()
	if n == "":
		n = OS.get_environment("USERNAME") if OS.has_environment("USERNAME") else OS.get_environment("USER")
	return (n if n != "" else "Spieler").left(20)


# ---------------------------------------------------------------- Epic

# Die Epic-Bibliotheken liegen für Windows und macOS bei. Deshalb wird alles von Epic erst zur
# Laufzeit nachgeschlagen: ohne sie laufen Einzelspieler und LAN trotzdem.
func _eos(autoload: String) -> Node:
	var n := get_node_or_null("/root/" + autoload)
	return n if n != null and n.get_script() != null and n.get_script().can_instantiate() else null


# Zugangsdaten aus dem Epic Developer Portal: user://eos_credentials.cfg oder res://eos_credentials.cfg
func credentials() -> Dictionary:
	for path in ["user://eos_credentials.cfg", "res://eos_credentials.cfg"]:
		var c := ConfigFile.new()
		if c.load(path) != OK:
			continue
		var d := {}
		for k in ["product_id", "sandbox_id", "deployment_id", "client_id", "client_secret"]:
			d[k] = String(c.get_value("eos", k, "")).strip_edges()
		if not d.values().has(""):
			return d
	return {}


func epic_available() -> bool:
	return ClassDB.class_exists("EOSGMultiplayerPeer") and not credentials().is_empty()


func _setup_epic() -> String:
	if not ClassDB.class_exists("EOSGMultiplayerPeer"):
		return "Epic ist auf diesem System nicht verfügbar."
	var c := credentials()
	if c.is_empty():
		return "Epic ist noch nicht eingerichtet (siehe docs/KOOP.md)."
	var platform := _eos("HPlatform")
	var auth := _eos("HAuth")
	if platform == null or auth == null:
		return "Epic ist auf diesem System nicht verfügbar."
	if not platform.is_ready():
		var cr = load("res://addons/epic-online-services-godot/heos/hcredentials.gd").new()
		cr.product_name = "Crown of Ashes"
		cr.product_version = VERSION
		cr.product_id = c.product_id
		cr.sandbox_id = c.sandbox_id
		cr.deployment_id = c.deployment_id
		cr.client_id = c.client_id
		cr.client_secret = c.client_secret
		if not await platform.setup_eos_async(cr):
			return "Epic konnte nicht gestartet werden. Stimmen die Zugangsdaten?"
	if not auth.is_logged_in():
		if not await auth.login_anonymous_async(my_name()):
			return "Anmeldung bei Epic fehlgeschlagen. Ist das Internet erreichbar?"
	return ""


func _new_code() -> String:
	var abc := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var s := ""
	for i in 6:
		s += abc[rng.randi() % abc.length()]
	return s


# ---------------------------------------------------------------- Hosten und Beitreten

# Gibt "" zurück, wenn es geklappt hat, sonst eine Meldung
func host(use_epic: bool, port := PORT) -> String:
	if active or _busy:
		return "Es läuft schon eine Sitzung."
	_busy = true
	epic = use_epic
	room_code = ""
	if not use_epic:
		var peer := ENetMultiplayerPeer.new()
		var e := peer.create_server(port, MAX_PLAYERS - 1)
		_busy = false
		if e != OK:
			return "Hosten fehlgeschlagen. Ist der Port %d schon belegt?" % port
		multiplayer.multiplayer_peer = peer
		_begin(true)
		return ""
	var err := await _setup_epic()
	if err != "":
		_busy = false
		return err
	var mp := _eos("HMultiplayer")
	mp.transport = 1 # EOS
	mp.display_name = my_name()
	room_code = _new_code()
	var ok: bool = await mp.host_async({"max_players": MAX_PLAYERS, "bucket_id": BUCKET, "attributes": {"code": room_code, "version": VERSION}})
	_busy = false
	if not ok:
		return "Epic konnte keinen Raum anlegen."
	_begin(true)
	return ""


func join(use_epic: bool, target: String) -> String:
	if active or _busy:
		return "Es läuft schon eine Sitzung."
	_busy = true
	epic = use_epic
	target = target.strip_edges()
	var failed_msg := "Beitreten fehlgeschlagen. Läuft das Spiel des Gastgebers noch?"
	if not use_epic:
		address = target
		var host_name := target
		var port := PORT
		if target.count(":") == 1:
			host_name = target.get_slice(":", 0)
			port = int(target.get_slice(":", 1))
		var peer := ENetMultiplayerPeer.new()
		if peer.create_client(host_name, port) != OK:
			_busy = false
			return failed_msg
		multiplayer.multiplayer_peer = peer
		var until := Time.get_ticks_msec() + 8000
		while peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING and Time.get_ticks_msec() < until:
			await get_tree().process_frame
		await get_tree().process_frame
		_busy = false
		if peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
			_close_peer()
			return failed_msg
		_begin(false)
		return ""
	var err := await _setup_epic()
	if err != "":
		_busy = false
		return err
	var mp := _eos("HMultiplayer")
	var lobbies := _eos("HLobbies")
	mp.transport = 1 # EOS
	mp.display_name = my_name()
	room_code = target.to_upper()
	var found = await lobbies.search_by_attribute_async({"code": room_code})
	if found == null or found.is_empty():
		_busy = false
		return "Kein Spiel mit diesem Code gefunden."
	var ok: bool = await mp.join_async(found[0])
	_busy = false
	if not ok:
		return failed_msg
	_begin(false)
	return ""


func _close_peer() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _begin(as_host: bool) -> void:
	active = true
	hosting = as_host
	welcomed = as_host
	roster.clear()
	sync.reset()


# Sitzung beenden (auch beim Zurück ins Hauptmenü)
func leave() -> void:
	if not active:
		return
	active = false
	hosting = false
	welcomed = false
	applying = false
	scope = 0
	for p in remotes.values():
		_free_remote(p)
	remotes.clear()
	roster.clear()
	sync.reset()
	room_code = ""
	var mp := _eos("HMultiplayer")
	if mp != null and mp.is_active():
		mp.leave_async()
	else:
		_close_peer()
	roster_changed.emit()


func _lost(msg: String) -> void:
	if not active or hosting:
		return
	if G.main and G.main.in_game:
		G.save_game()
	leave()
	if G.main and G.main.in_game:
		G.main.to_title()
	failed.emit(msg)


# ---------------------------------------------------------------- Begrüßung

# Der Neue meldet sich beim Gastgeber
func say_hello() -> void:
	_hello.rpc_id(1, VERSION, my_info())


@rpc("any_peer", "reliable")
func _hello(version: String, info: Dictionary) -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	if G.main == null or not G.main.in_game:
		_refused.rpc_id(id, "Der Gastgeber ist noch nicht im Spiel.")
		return
	if version != VERSION:
		_refused.rpc_id(id, "Der Gastgeber hat eine andere Spielversion. Bitte beide auf denselben Stand bringen.")
		return
	roster[id] = info
	var others := roster.duplicate()
	others[1] = my_info()
	others.erase(id)
	_welcome.rpc_id(id, others, sync.world_data(), G.main.world.area if G.main.world else "hub", sync.map_data())
	_joined.rpc(id, info)
	roster_changed.emit()
	if G.main.hud:
		G.main.hud.notify(G.t("%s ist beigetreten") % info.name, 4.0)
	sync.send_enemy_list(id)


@rpc("authority", "reliable")
func _refused(msg: String) -> void:
	leave()
	failed.emit(msg)


@rpc("authority", "reliable")
func _welcome(others: Dictionary, world: Dictionary, area: String, maps: Dictionary) -> void:
	roster = others
	welcomed = true
	roster_changed.emit()
	sync.apply_maps(maps)
	G.main.coop_enter(world, area)


@rpc("authority", "reliable")
func _joined(id: int, info: Dictionary) -> void:
	if id == multiplayer.get_unique_id():
		return
	roster[id] = info
	roster_changed.emit()
	if G.main.hud:
		G.main.hud.notify(G.t("%s ist beigetreten") % info.name, 4.0)


func _on_peer_left(id: int) -> void:
	if not active:
		return
	var n: String = roster.get(id, {}).get("name", "")
	roster.erase(id)
	if remotes.has(id):
		_free_remote(remotes[id])
		remotes.erase(id)
	roster_changed.emit()
	if n != "" and G.main.hud:
		G.main.hud.notify(G.t("%s hat das Spiel verlassen") % n, 4.0)
	sync.check_wipe()


# ---------------------------------------------------------------- Mitspielerfiguren

func _free_remote(p) -> void:
	if is_instance_valid(p):
		p.remove_from_group("player")
		p.queue_free()


# Alle lebenden oder liegenden Spielerfiguren im selben Gebiet, zuerst die eigene
func players() -> Array:
	var out: Array = []
	if G.main and G.main.player:
		out.append(G.main.player)
	for p in remotes.values():
		if is_instance_valid(p) and p.visible:
			out.append(p)
	return out


func peer_of(p) -> int:
	if p == G.main.player:
		return my_id()
	for id in remotes:
		if remotes[id] == p:
			return id
	return 0


func player_by_peer(id: int):
	if id == my_id():
		return G.main.player
	return remotes.get(id)


func _physics_process(delta: float) -> void:
	if not active or not welcomed or G.main == null or G.main.player == null or not G.main.in_game:
		return
	_send_t -= delta
	if _send_t > 0.0:
		return
	_send_t = 1.0 / 30.0
	var p = G.main.player
	var r = p.rig
	# Auch nach dem Ende eines einmaligen Clips gilt seine Endstellung (Tod, Landung ...)
	var clip_t := 0.0
	if r.cur != "" and r.ap.has_animation(r.clip(r.cur)):
		clip_t = r.ap.current_animation_position
	_state.rpc([G.S.get("area", ""), p.global_position, p.yaw, r.rotation.y, r.position, r.cur, clip_t, r.ap.speed_scale,
		p.state, p.hp, p.max_hp, p.dead, p.iframes > 0.0 or p.god or p.resting(), p.velocity, p.sprinting, r.trail_on,
		G.S.armor, G.S.weapon, G.S.shield, p.is_on_floor(), _seq, my_name(), r.ap.is_playing()])
	_seq += 1


@rpc("any_peer", "unreliable")
func _state(d: Array) -> void:
	if not active or not welcomed or G.main == null or G.main.world == null or not G.main.in_game:
		return
	var id := multiplayer.get_remote_sender_id()
	var p = remotes.get(id)
	if p == null or not is_instance_valid(p):
		p = RemoteScript.new()
		p.peer = id
		p.name = "mitspieler_%d" % id
		remotes[id] = p
		G.main.add_child(p)
		p.global_position = d[1]
	p.apply(d)


# Überlagerte Bewegung (Parade, Treffer) eines Mitspielers
func send_overlay(clip: String, ein: float) -> void:
	if active:
		_overlay.rpc(clip, ein)


@rpc("any_peer", "reliable")
func _overlay(clip: String, ein: float) -> void:
	var p = remotes.get(multiplayer.get_remote_sender_id())
	if p and is_instance_valid(p):
		p.rig.overlay(clip, ein)


# ---------------------------------------------------------------- Gebiet

# Die Gruppe bleibt zusammen: Wer reist, nimmt alle mit
func go_area(area: String, spawn: String) -> void:
	if active and not applying:
		_area.rpc(area, spawn)


@rpc("any_peer", "reliable")
func _area(area: String, spawn: String) -> void:
	if not active or not welcomed:
		return
	G.main.coop_follow(area, spawn, Vector3.INF, 0.0)


func go_link(area: String, at: Vector3, yaw: float) -> void:
	if active and not applying:
		_link.rpc(area, at, yaw)


@rpc("any_peer", "reliable")
func _link(area: String, at: Vector3, yaw: float) -> void:
	if not active or not welcomed:
		return
	G.main.coop_follow(area, "", at, yaw)


# ---------------------------------------------------------------- Gemeinsame Welt

# Flags, die jeder für sich behält: eigene Beute und bereits gesehene Sequenzen
func shared_flag(f: String) -> bool:
	return not (f.begins_with("item_") or f.begins_with("seen_"))


func flag_changed(f: String, v) -> void:
	if active and welcomed and not applying and shared_flag(f):
		_flag.rpc(f, v)


@rpc("any_peer", "reliable")
func _flag(f: String, v) -> void:
	if not active or not shared_flag(f):
		return
	applying = true
	G.set_flag(f, v)
	applying = false
	if G.main.world:
		G.main.world.open_passages()
	Quests.sync()


func push_world() -> void:
	if active and welcomed and not applying:
		_world.rpc(sync.world_data())


@rpc("any_peer", "reliable")
func _world(d: Dictionary) -> void:
	if active:
		sync.merge_world(d)


# Rasten: Die Welt wird für alle neu bevölkert, das Glutmal brennt bei allen
func rested(id: String) -> void:
	if active and not applying:
		_rest.rpc(id)


@rpc("any_peer", "reliable")
func _rest(id: String) -> void:
	if not active or not welcomed or G.main.world == null:
		return
	applying = true
	G.main.coop_rest(id)
	applying = false


# Hebel, Rätsel und Illusionswände wirken bei allen
func used(key: String) -> void:
	if active and not applying:
		_used.rpc(key)


@rpc("any_peer", "reliable")
func _used(key: String) -> void:
	if not active or not welcomed:
		return
	for n in get_tree().get_nodes_in_group("interact"):
		if n is Interactable and n.net_key() == key:
			applying = true
			# was der andere ausgelöst hat, gilt auch, wenn hier noch die Sperre läuft
			n.busy = false
			n.interact()
			applying = false
			return


func ending(id: String) -> void:
	if active and hosting:
		_ending.rpc(id)


@rpc("authority", "reliable")
func _ending(id: String) -> void:
	G.main.coop_ending(id)
