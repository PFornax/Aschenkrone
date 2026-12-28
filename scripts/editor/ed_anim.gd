extends RefCounted
const Lang = preload("res://scripts/editor/ed_lang.gd")
# Animationsvorschau: Figur wählen, Animationen ansehen, anhalten, verlangsamen, umkreisen.

const F = preload("res://scripts/editor/ed_fields.gd")
const C = preload("res://scripts/editor/ed_catalog.gd")
const Visuals = preload("res://scripts/editor/ed_visuals.gd")


static func open(ed, start := "") -> void:
	var v: VBoxContainer = ed.dialogs._window("Animationsvorschau", Vector2i(980, 640))
	var models: Array = []
	for b in C.bosses():
		for n in int(Boss.info(b[0]).get("phases", 1)):
			models.append(["boss:%s:%d" % [b[0], n + 1], Lang.t("Boss: %s (Phase %d)") % [b[1], n + 1]])
	for e in C.enemies():
		models.append(["enemy:" + e[0], Lang.t("Gegner: ") + e[1]])
	for e in C.npcs():
		models.append(["npc:" + e[0], Lang.t("NPC: ") + e[1]])
	for k in G.CLASSES:
		models.append(["class:" + k, Lang.t("Spielfigur: ") + G.CLASSES[k].name])
	if start == "":
		start = models[0][0]

	var top := HBoxContainer.new()
	v.add_child(top)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var list := ItemList.new()
	list.custom_minimum_size = Vector2(250, 420)
	h.add_child(list)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size = Vector2(460, 420)
	h.add_child(box)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	box.add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("23252c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.77, 0.85)
	env.ambient_light_energy = 0.8
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	view.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	view.add_child(sun)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_.mesh = plane
	floor_.material_override = Lib.world("stone_dark")
	view.add_child(floor_)
	var cam := Camera3D.new()
	cam.fov = 40.0
	view.add_child(cam)

	var bottom := HBoxContainer.new()
	v.add_child(bottom)

	# [Knoten, Rig, Umlaufwinkel, Neigung, Abstand, Blickhöhe]
	var st := {"node": null, "rig": null, "yaw": 0.4, "pitch": -0.15, "dist": 6.0, "height": 1.0, "anim": "", "speed": 1.0, "paused": false}
	var aim := func():
		var dir := Basis(Vector3.UP, st.yaw) * Basis(Vector3.RIGHT, st.pitch) * Vector3(0, 0, 1)
		var at := Vector3(0, st.height, 0)
		cam.look_at_from_position(at + dir * st.dist, at)
	var play := func():
		var rig = st.rig
		if rig == null or not is_instance_valid(rig) or st.anim == "":
			return
		rig.restart(st.anim, 0.1, 0.0 if st.paused else st.speed)
	list.item_selected.connect(func(i):
		st.anim = String(list.get_item_metadata(i))
		st.paused = false
		play.call())

	var load_model := func(key: String):
		if st.node != null and is_instance_valid(st.node):
			for n in st.node.find_children("*", "", true, false) + [st.node]:
				for g in [&"enemy", &"boss", &"interact"]:
					if n.is_in_group(g):
						n.remove_from_group(g)
			view.remove_child(st.node)
			st.node.queue_free()
		var parts := key.split(":")
		var node := Node3D.new()
		view.add_child(node)
		st.node = node
		st.rig = null
		var height := 1.8
		var attacks: Array = []
		match parts[0]:
			"boss":
				Boss.over.erase(parts[1])
				var b := Boss.new()
				b.set_meta("no_theme", true)
				b.init_boss(parts[1])
				node.add_child(b)
				b.set_physics_process(false)
				b.set_process(false)
				for n in 2:
					await node.get_tree().process_frame
				if not is_instance_valid(b) or st.node != node:
					return
				for n in int(parts[2]) - 1:
					b.applied = false
					b.apply_phase_look()
				st.rig = b.rig
				height = b.height
				for a in b.attack_pool():
					if a.has("an"):
						attacks.append(String(a.an))
			"enemy", "npc":
				var actor: Node3D = Visuals.make_entity(parts[0], C.default_props(parts[0], parts[1]))
				node.add_child(actor)
				for label in actor.find_children("*", "Label3D", true, false):
					label.visible = false
				st.rig = actor.get_meta("rig") if actor.has_meta("rig") else null
				height = actor.get_meta("capsule", Vector2(0.4, 1.8)).y
				if parts[0] == "enemy":
					for a in EnemyData.get_type(parts[1]).get("attacks", []):
						if a.has("an"):
							attacks.append(String(a.an))
			"class":
				var rig := Rig.new()
				node.add_child(rig)
				var cls: Dictionary = G.CLASSES[parts[1]]
				rig.outfit(Rig.ARMOR_SETS[cls.armor])
				rig.set_weapon(G.WEAPONS[cls.weapon].mesh)
				st.rig = rig
		st.height = height * 0.55
		st.dist = maxf(height * 2.6, 3.5)
		aim.call()
		list.clear()
		if st.rig == null:
			return
		var names: Array = []
		var rig = st.rig
		if rig is DogRig:
			names = DogRig.LEN.keys()
		elif rig.ap != null:
			names = Array(rig.ap.get_animation_list())
		names.sort()
		var seen := {}
		for a in attacks:
			if not seen.has(a):
				seen[a] = true
				list.add_item(Lang.t("Angriff: ") + a)
				list.set_item_metadata(list.item_count - 1, a)
		for a in names:
			list.add_item(a)
			list.set_item_metadata(list.item_count - 1, a)
		var idle := "Idle"
		if st.rig is Enemy.DragonRigScript:
			idle = "Drache_Lauern"
		st.anim = idle
		play.call()

	var pick := F.option(models, start, func(k): load_model.call(k))
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(pick)
	bottom.add_child(F.button("⏵ / ⏸", func():
		st.paused = not st.paused
		var rig = st.rig
		if rig != null and is_instance_valid(rig):
			rig.ap.speed_scale = 0.0 if st.paused else st.speed, "Anhalten und weiterspielen"))
	bottom.add_child(F.button("Von vorn", func():
		st.paused = false
		play.call()))
	bottom.add_child(F.label("Tempo"))
	var speed := F.spin(1.0, 0.05, 3.0, 0.05, func(x):
		st.speed = x
		if st.rig != null and is_instance_valid(st.rig) and not st.paused:
			st.rig.ap.speed_scale = x)
	bottom.add_child(speed)
	var hint := F.label("Ziehen dreht, Mausrad zoomt.", true)
	bottom.add_child(hint)
	box.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			st.yaw -= e.relative.x * 0.01
			st.pitch = clampf(st.pitch - e.relative.y * 0.01, -1.4, 0.3)
			aim.call()
		elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			st.dist = clampf(st.dist * (0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 1.0, 60.0)
			aim.call())
	load_model.call(start)
