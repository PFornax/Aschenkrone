class_name BloodDeath

# Arterielle Todesfontaene: nach dem Tod pulsiert ein kurzer Herzschlag-Rhythmus.
# Jeder Puls schleudert einen gerichteten Blutschwall aus der Wunde, dazu fliegen
# Tropfen auf den Boden und hinterlassen dort kleine Spritzer. Eine Pfuetze waechst an.

class Pulser:
	extends RefCounted
	var parent_ref: WeakRef
	var pos: Vector3
	var dir: Vector3
	var power: float = 1.0
	var level: int = 1
	var pulses_left: int = 0
	var pulses_done: int = 0
	var timer: float = 0.05

	func _init(p: Node, at: Vector3, d: Vector3, pw: float, lv: int):
		parent_ref = weakref(p)
		pos = at
		dir = d
		power = pw
		level = clampi(lv, 0, 2)
		# 0 = nur ein Puls, 1 = 3-4, 2 = 5-6
		pulses_left = [1, 3 + randi() % 2, 5 + randi() % 2][level]

	# Gibt true zurueck, solange der Rhythmus noch laeuft.
	func update(delta: float) -> bool:
		var p = parent_ref.get_ref()
		if p == null or not is_instance_valid(p) or not p.is_inside_tree():
			return false
		timer -= delta
		if timer <= 0.0 and pulses_left > 0:
			_fire(p)
			pulses_left -= 1
			# Naechster Puls leicht unregelmaessig wie ein Herzschlag
			timer = [0.34, 0.3, 0.27][level] * randf_range(0.82, 1.22)
		return pulses_left > 0

	func _fire(p: Node) -> void:
		var away = -dir
		var d = (dir + Vector3(0, 0.55, 0) + Vector3(randf_range(-0.18, 0.18), randf_range(-0.08, 0.12), randf_range(-0.18, 0.18))).normalized()
		var pw: float = power * [0.9, 1.1, 1.25][level] * randf_range(0.9, 1.15)
		var n: int = max(8, int((34 if level < 2 else 46) * power))
		BloodFx.burst(p, pos, d, n, pw * 1.15)
		# Pfuetze waechst einmal am Anfang (nicht beim ersten Tropfen, etwas spaeter)
		if pulses_done == 1 or (level == 0 and pulses_done == 0):
			BloodGround.grow_pool(p, pos + away * 0.05, 1.3 * power, 1.2)
		# Tropfen landen auf dem Boden
		var count: int = [1, 2 + randi() % 3, 3 + randi() % 3][level]
		for i in count:
			_land(p, d, pw)
		# Fontaene wandert leicht in Wurfrichtung
		pos += dir * randf_range(0.05, 0.12)
		pulses_done += 1

	func _land(p: Node, d: Vector3, pw: float) -> void:
		if not p is Node3D or not p.is_inside_tree():
			return
		var flat = Vector3(d.x, 0, d.z)
		if flat.length() < 0.05:
			flat = Vector3.FORWARD
		flat = flat.normalized()
		var dd = flat.rotated(Vector3.UP, randf_range(-0.75, 0.75))
		var dist = randf_range(0.9, 2.8) * clampf(pw, 0.6, 1.6)
		var at = pos + dd * dist
		var q = PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.2, 0), at + Vector3(0, -4.0, 0), 1)
		var hit = p.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or hit.normal.y < 0.5:
			return
		BloodGround.splat(p, hit.position, hit.normal, randf_range(0.18, 0.4) * clampf(power, 0.7, 1.4), flat)

class Runner:
	extends Node
	var pulse: Pulser

	func _process(delta: float):
		if pulse == null or not pulse.update(delta):
			queue_free()

# Startet die Todesfontaene. parent ist der Knoten fuer die Effekte (z. B. G.main.fx_root).
static func start(parent: Node, pos: Vector3, dir: Vector3, power: float = 1.0, level: int = 1) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var flat = Vector3(dir.x, 0, dir.z)
	if flat.length() < 0.05:
		flat = Vector3.FORWARD
	flat = flat.normalized()
	var runner = Runner.new()
	runner.pulse = Pulser.new(parent, pos, flat, power, level)
	runner.add_to_group("blood_death")
	parent.add_child(runner)
