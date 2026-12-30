extends Node


var music_a: AudioStreamPlayer
var music_b: AudioStreamPlayer
var cur: = ""
var mute_sfx: = false
var tweens: = {}
var cache: = {}
var pool: Array = []
var pool3d: Array = []
var pi: = 0
var pi3: = 0

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_a = AudioStreamPlayer.new()
	music_b = AudioStreamPlayer.new()
	add_child(music_a)
	add_child(music_b)
	for i in 16:
		var p = AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	for i in 20:
		var p = AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.max_distance = 60.0
		add_child(p)
		pool3d.append(p)

func stream(path: String) -> AudioStream:
	if not cache.has(path):
		cache[path] = load(path) if ResourceLoader.exists(path) else null
	return cache[path]

func music(name: String, fade: = 1.6):
	if name == cur:
		return
	cur = name
	var old = music_a
	music_a = music_b
	music_b = old
	_kill_fade(music_a)
	_kill_fade(old)
	if old.playing:
		var t = create_tween()
		tweens[old] = t
		t.tween_property(old, "volume_db", -60.0, fade)
		t.tween_callback(old.stop)
	if name == "":
		return
	var s = stream("res://assets/music/%s.ogg" % name)
	if s == null:
		return
	s.loop = true
	music_a.stream = s
	music_a.volume_db = -40.0
	music_a.play()
	var up = create_tween()
	up.tween_property(music_a, "volume_db", music_db(), fade)
	tweens[music_a] = up

# Ein alter Ausblend-Tween darf den neu belegten Player nicht mehr stoppen.
func _kill_fade(p: AudioStreamPlayer):
	if tweens.has(p) and tweens[p].is_valid():
		tweens[p].kill()
	tweens.erase(p)

func music_db() -> float:
	return linear_to_db(max(0.001, G.cfg.music))

func update_volume():
	if music_a.playing:
		music_a.volume_db = music_db()

func _pick(name: String) -> AudioStream:
	return stream("res://assets/sfx/%s.mp3" % name)

func play(name: String, vol: = 0.0, pitch: = 1.0, rand: = 0.08):
	var s = _pick(name)
	if s == null or mute_sfx:
		return
	var p = pool[pi]
	pi = (pi + 1) % pool.size()
	p.stream = s
	p.volume_db = vol + linear_to_db(max(0.001, G.cfg.sfx))
	p.pitch_scale = max(0.1, pitch + randf_range( - rand, rand))
	p.play()

func at(name: String, pos: Vector3, vol: = 0.0, pitch: = 1.0, rand: = 0.08):
	if Net.scope > 0:
		Net.sync.fx("at", [name, pos, vol, pitch, rand])
	var s = _pick(name)
	if s == null:
		return
	var p = pool3d[pi3]
	pi3 = (pi3 + 1) % pool3d.size()
	p.stream = s
	p.global_position = pos
	p.volume_db = vol + linear_to_db(max(0.001, G.cfg.sfx))
	p.pitch_scale = max(0.1, pitch + randf_range( - rand, rand))
	p.play()

func rnd(base: String, n: int) -> String:
	return "%s_%03d" % [base, randi() % n]

func rnd1(base: String, n: int) -> String:
	return "%s-%d" % [base, 1 + randi() % n]
