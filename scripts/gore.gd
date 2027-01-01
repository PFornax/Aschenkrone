class_name Gore

# Gore-System: Bei Treffern besteht eine Zufallschance, dass eine Gliedmasse abgetrennt wird.
# Aus der Wunde schiesst eine Blutfontaene in Schlagrichtung, das Koerperteil fliegt weg,
# verliert Blut und hinterlaesst Blutflaechen am Boden.

const LIMBS: = [
	{"bone": "upperarm_l", "kind": "arm", "side": -1.0, "key": "arm_l"}, 
	{"bone": "upperarm_r", "kind": "arm", "side": 1.0, "key": "arm_r"}, 
	{"bone": "lowerarm_l", "kind": "hand", "side": -1.0, "key": "hand_l"}, 
	{"bone": "lowerarm_r", "kind": "hand", "side": 1.0, "key": "hand_r"}, 
	{"bone": "thigh_l", "kind": "leg", "side": -1.0, "key": "leg_l"}, 
	{"bone": "thigh_r", "kind": "leg", "side": 1.0, "key": "leg_r"}, 
	{"bone": "calf_l", "kind": "foot", "side": -1.0, "key": "foot_l"}, 
	{"bone": "calf_r", "kind": "foot", "side": 1.0, "key": "foot_r"}, 
]


static func _level() -> int:
	return clampi(int(G.cfg.get("blood", 1)), 0, 2)


# Bei einem Treffer wuerfeln, ob eine Gliedmasse abgetrennt wird.
# dir zeigt in Schlagrichtung (vom Angreifer zum Getroffenen).
static func try_sever(actor, hit_pos: Vector3, dir: Vector3, strength: = 1.0, heavy: = false) -> bool:
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		return false
	if G.main == null or G.main.fx_root == null or not is_instance_valid(G.main.fx_root):
		return false
	var data = actor.get("d")
	if data != null and (data.get("ghost", false) or data.get("body", "") == "stone_dark"):
		return false
	var lv: int = _level()
	# Grosszuegige Chance, damit man das Abtrennen im Kampf regelmaessig sieht
	var chance: float = (0.55 if heavy else 0.26) * [0.85, 1.0, 1.2][lv] * clampf(strength, 0.9, 2.0)
	if randf() > chance:
		return false
	var used: Array = actor.get_meta("gore_severed", [])
	var max_parts: int = [2, 3, 4][lv]
	if used.size() >= max_parts:
		return false
	var options: Array = []
	for l in LIMBS:
		if not used.has(l.key):
			options.append(l)
	if options.is_empty():
		return false
	var limb: Dictionary = options[randi() % options.size()]
	# Wunde am zugehoerigen Knochen bestimmen
	var wound: Vector3 = hit_pos
	var rig = actor.get("rig")
	if rig != null and is_instance_valid(rig):
		var skel = rig.get("skel")
		if skel != null and is_instance_valid(skel) and skel is Skeleton3D:
			var sk: Skeleton3D = skel
			var bi: int = sk.find_bone(String(limb.bone))
			if bi >= 0:
				wound = sk.global_transform * sk.get_bone_global_pose(bi).origin
	# Spritzrichtung: aus der Wunde in Schlagrichtung, mit etwas Koerperaussenanteil
	var d: Vector3 = dir
	d.y = 0.0
	if d.length() < 0.05:
		d = actor.global_position - wound
		d.y = 0.0
	d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
	var outward: Vector3 = actor.global_position - wound
	outward.y = 0.0
	outward = outward.normalized() if outward.length() > 0.05 else - d
	var spray: Vector3 = (d * 0.82 + outward * 0.18 + Vector3(0, 0.12, 0)).normalized()
	used.append(limb.key)
	actor.set_meta("gore_severed", used)
	# Offene Wunde am Koerper (Decal am Knochen)
	_attach_wound(actor, String(limb.bone), wound, - spray)
	if Net.scope > 0:
		Net.sync.fx("gore", [wound, spray, String(limb.kind), float(limb.side), strength, heavy])
	_play(G.main.fx_root, wound, spray, String(limb.kind), float(limb.side), strength, heavy)
	return true


# Koop: Effekt auf den anderen Rechnern nachspielen
static func spawn_remote(parent: Node, pos: Vector3, dir: Vector3, kind: String, side: float, strength: float, heavy: bool) -> void:
	_play(parent, pos, dir, kind, side, strength, heavy)


static func _play(parent: Node, pos: Vector3, dir: Vector3, kind: String, side: float, strength: float, heavy: bool) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var d: Vector3 = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var pw: float = clampf(strength, 0.6, 1.8) * (1.15 if heavy else 1.0)
	# Blutschwall in Schlagrichtung
	Fx.blood_burst(parent, pos, d, 60, 1.35 * pw)
	Fx.blood_stain(parent, pos, d, 0.9 * pw)
	# Fontaene aus der Wunde
	_fountain(parent, pos, d, pw)
	# Abgetrenntes Koerperteil, das davonfliegt
	var limb = preload("res://scripts/gore_limb.gd").new()
	limb.kind = kind
	limb.side = side
	parent.add_child(limb)
	limb.global_position = pos
	limb.vel = d * randf_range(4.0, 6.5) * pw + Vector3(0, randf_range(1.2, 2.4), 0)
	limb.ang_vel = Vector3(randf_range(-10.0, 10.0), randf_range(-7.0, 7.0), randf_range(-10.0, 10.0))
	limb.bleed = 0.0
	A.at(A.rnd("impactFlesh", 2), pos, 2, 1.0, 0.06)
	A.at(A.rnd("impactPunch_heavy", 2), pos, 3, 0.8, 0.04)


# Andauernde Blutfontaene aus der Wunde, gerichtet entlang d
static func _fountain(parent: Node, pos: Vector3, d: Vector3, pw: float) -> void:
	var lv: int = _level()
	var nm: float = [0.55, 1.0, 1.5][lv]
	var dur: float = 1.1
	# Gerichteter Strahl
	var j = Fx.bparticles(max(10, int(34 * nm)), randf_range(0.03, 0.05) * pw, 0.85, "blood_streak.png", true, 3.2)
	j.direction = d
	j.spread = 9.0
	j.initial_velocity_min = 4.5 * pw
	j.initial_velocity_max = 9.5 * pw
	j.gravity = Vector3(0, -12, 0)
	j.damping_min = 0.05
	j.damping_max = 0.5
	j.explosiveness = 0.1
	parent.add_child(j)
	j.global_position = pos
	j.emitting = true
	_stop_later(j, dur)
	# Tropfen
	var dr = Fx.bparticles(max(12, int(30 * nm)), randf_range(0.025, 0.045) * pw, 1.0, "blood_drop.png", true, 1.8)
	dr.direction = d
	dr.spread = 18.0
	dr.initial_velocity_min = 2.5 * pw
	dr.initial_velocity_max = 7.0 * pw
	dr.gravity = Vector3(0, -14, 0)
	dr.damping_min = 0.1
	dr.damping_max = 0.8
	dr.explosiveness = 0.12
	parent.add_child(dr)
	dr.global_position = pos
	dr.emitting = true
	_stop_later(dr, dur)
	# Blutnebel
	var mm = Fx.particles(Color(0.55, 0.04, 0.035, 0.45), max(4, int(10 * nm)), randf_range(0.3, 0.45) * pw, 0.6, false, "blood_mist.png")
	mm.direction = d
	mm.spread = 14.0
	mm.initial_velocity_min = 1.0 * pw
	mm.initial_velocity_max = 4.0 * pw
	mm.gravity = Vector3(0, -1.5, 0)
	mm.damping_min = 1.0
	mm.damping_max = 2.5
	mm.explosiveness = 0.2
	parent.add_child(mm)
	mm.global_position = pos
	mm.emitting = true
	_stop_later(mm, dur)


static func _stop_later(p: CPUParticles3D, dur: float) -> void:
	var tw = p.create_tween()
	tw.tween_interval(dur)
	tw.tween_callback(func(): p.emitting = false)
	tw.tween_interval(p.lifetime + 0.3)
	tw.tween_callback(p.queue_free)


# Wund-Decall am Knochen befestigen, damit es am Koerper bleibt
static func _attach_wound(actor, bone: String, world_pos: Vector3, out_world: Vector3) -> void:
	var rig = actor.get("rig")
	if rig == null or not is_instance_valid(rig):
		return
	var skel = rig.get("skel")
	if skel == null or not is_instance_valid(skel) or not skel is Skeleton3D:
		return
	var sk: Skeleton3D = skel
	var bi: int = sk.find_bone(bone)
	if bi < 0:
		return
	var outn: Vector3 = out_world
	outn.y = 0.0
	if outn.length() < 0.05:
		outn = - actor.global_transform.basis.z
	outn = outn.normalized()
	var bp: Transform3D = sk.get_bone_global_pose(bi)
	var bone_global: Transform3D = sk.global_transform * bp
	var inv: Basis = bone_global.basis.orthonormalized().inverse()
	var local_hit: Vector3 = bone_global.affine_inverse() * world_pos
	# Welt-Basis: Y zeigt nach aussen (Projektionsachse des Decals)
	var up: Vector3 = Vector3.UP if absf(outn.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var x: Vector3 = up.cross(outn).normalized()
	var z: Vector3 = x.cross(outn).normalized()
	var wb: Basis = Basis(x, outn, z).orthonormalized()
	var ba: BoneAttachment3D = BoneAttachment3D.new()
	sk.add_child(ba)
	ba.bone_name = bone
	var dec: Decal = Decal.new()
	var bt: Dictionary = Fx._btex("blood_pool.png")
	dec.texture_albedo = bt.tex
	var orm: Dictionary = Fx._btex("blood_orm.png")
	if orm.tex != null:
		dec.texture_orm = orm.tex
	dec.size = Vector3(0.36, 0.34, 0.36)
	dec.albedo_mix = 1.0
	dec.cull_mask = 1      # nicht auf bewegten Stoff, Waffe und Schild projizieren
	dec.upper_fade = 0.35
	dec.lower_fade = 0.35
	dec.normal_fade = 0.25
	if "modulate" in dec:
		dec.modulate = Color(0.8, 0.06, 0.05, 1.0)
	ba.add_child(dec)
	dec.transform = Transform3D(inv * wb, local_hit + (inv * outn) * 0.04)
