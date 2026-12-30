class_name Npc
extends Node3D
# Persistente Figur, mit der man reden kann. Npc.spawn(welt, id, pos, yaw).

const ROBE: = ["helm_hood", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe"]

# drop: [Art, Wert, Name] beim Tod. fight: Grundtyp als Gegner. need: nur mit diesem Flag vorhanden.
const LOOK: = {
	"hueterin": {"name": "Elsbeth", "female": true, "outfit": ["helm_hood", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe", "cape_dark"], "body": "cloth", "anim": "Idle", "fight": "cultist", "hp": 500.0, "drop": ["use", "wiegenlied", "Lioras Wiegenlied"], "threat": "Wenn du mich tötest, wer hütet dann ihren Atem? Überleg gut."},
	"schmied": {"name": "Brunhold", "outfit": ["helm_hollow", "chest_leather", "belt_leather", "pauldron_leather", "vambrace_leather", "glove_leather", "greave_leather", "boot_leather"], "body": "skin", "anim": "Idle", "weapon": "w_bellhammer", "tool": true, "scale": 1.1, "fight": "brute", "hp": 900.0, "drop": ["glut", 5, "5 Glutsteine"]},
	"kraemer": {"name": "Krämer Oswin", "outfit": ["helm_hood", "chest_robe", "skirt_cloth", "arm_upper_cloth", "sleeve_robe", "belt_leather", "mantle_fur"], "override": {"cloth": "leather"}, "body": "cloth", "anim": "Idle_Talking", "fight": "assassin", "hp": 350.0, "drop": ["runes", 6000, "Oswins Geldkatze"]},
	"mira": {"name": "Mira", "female": true, "need": "npc_mira", "outfit": ["helm_hood", "chest_leather", "belt_leather", "skirt_blue", "arm_upper_cloth", "vambrace_leather", "boot_leather", "cape_short"], "body": "cloth", "anim": "Idle_FoldArms", "fight": "assassin", "hp": 320.0, "drop": ["weapon", "rapier", "Mondrapier"]},
	"gawen": {"name": "Sir Gawen", "need": "npc_gawen", "set": "gawen", "body": "chain", "anim": "Idle_FoldArms", "weapon": "w_claymore", "fight": "knight", "hp": 1200.0, "drop": ["weapon", "claymore", "Zweihänder Gawens"]},
	"morwen": {"name": "Morwen", "female": true, "need": "npc_morwen", "outfit": ["helm_horned", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe", "cape_dark"], "override": {"cloth": "black"}, "body": "black", "anim": "Spell_Simple_Idle", "weapon": "w_staff", "fight": "cultist", "hp": 800.0, "drop": ["spell", "aschenlanze", "Aschenlanze"]},
	"orin": {"name": "Meister Orin", "need": "npc_orin", "outfit": ["chest_leather", "belt_king", "pauldron_dark", "arm_upper_leather", "vambrace_dark", "glove_leather", "greave_dark", "boot_dark"], "body": "skin", "anim": "Fixing_Kneeling", "fight": "brute", "hp": 700.0, "drop": ["glut", 6, "6 Glutsteine"]},
	"lenz": {"name": "Der alte Lenz", "outfit": ["helm_sack", "chest_robe", "skirt_tatter", "arm_upper_cloth", "belt_leather"], "override": {"cloth": "cloth"}, "body": "skin", "anim": "Sitting_Idle", "scale": 0.94, "fight": "hollow", "hp": 200.0, "drop": ["use", "gloeckchen", "Klöppel der kleinen Glocke"]},
	"agathe": {"name": "Agathe", "female": true, "outfit": ["helm_veil", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe"], "override": {"cloth": "cloth_white"}, "body": "cloth", "anim": "Idle", "scale": 0.97, "fight": "hollow", "hp": 180.0, "drop": ["use", "heilkraut", "Heilkraut"], "threat": "Bist du gekommen, um mich zu ihm zu bringen? Nein … deine Augen sagen nein."},
	"konrad": {"name": "Konrad, Totengräber", "outfit": ["helm_hollow", "chest_leather", "belt_dark", "skirt_cloth", "vambrace_leather", "boot_dark", "cape_tatter"], "override": {"leather": "leather_dark"}, "body": "cloth", "anim": "Mining", "weapon": "w_axe", "fight": "hollow", "hp": 380.0, "drop": ["use", "veit_ring", "Veits Ehering"]},
	"lene": {"name": "Lene", "female": true, "outfit": ["helm_veil", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe", "chest_chains"], "override": {"cloth": "black"}, "body": "cloth_white", "anim": "Sitting_Idle", "scale": 0.92, "fight": "wraith", "hp": 300.0, "drop": ["use", "zaehlschnur", "Seraphines Zählschnur"]},
	"tobias": {"name": "Tobias, Gärtner", "outfit": ["helm_hood", "chest_leather", "belt_leather", "skirt_cloth", "arm_upper_cloth", "boot_leather", "mantle_fur"], "override": {"cloth": "cloth_blue"}, "body": "cloth", "anim": "Fixing_Kneeling", "scale": 0.96, "fight": "hollow", "hp": 260.0, "drop": ["use", "isoldering", "Isoldes Ring"]},
	"hedda": {"name": "Hedda", "female": true, "outfit": ["helm_hood", "chest_leather", "belt_leather", "skirt_cloth", "arm_upper_cloth", "boot_leather", "cape_tatter"], "override": {"leather": "rust"}, "body": "cloth", "anim": "Idle_FoldArms", "fight": "hollow", "hp": 240.0, "drop": ["use", "heilkraut", "Heilkraut"]},
	"sayo": {"name": "Sayo", "female": true, "outfit": ["chest_leather", "belt_king", "skirt_long", "arm_upper_cloth", "vambrace_dark", "boot_leather", "cape_short"], "override": {"cloth": "cloth_red"}, "body": "cloth", "anim": "Sword_Idle", "weapon": "w_sabre", "fight": "assassin", "hp": 620.0, "drop": ["weapon", "katana", "Rens Nachtklinge"], "threat": "Mein Bruder hat mir zuerst beigebracht, wann man zieht. Genau jetzt."},
	"falk": {"name": "Falk, Jäger", "outfit": ["helm_hood", "chest_leather", "belt_leather", "pauldron_leather", "arm_upper_leather", "vambrace_leather", "glove_leather", "greave_leather", "boot_leather", "cape_short"], "override": {"cloth": "leather_dark"}, "body": "leather_dark", "anim": "Idle", "weapon": "w_dagger", "fight": "assassin", "hp": 450.0, "drop": ["use", "brandkrug", "Brandkrug"]},
	"anselm": {"name": "Bruder Anselm", "outfit": ["helm_hood", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe", "belt_leather"], "override": {"cloth": "leather"}, "body": "skin", "anim": "Idle", "weapon": "w_bellstaff", "fight": "priest", "hp": 420.0, "drop": ["use", "sternkarte", "Sternkarte"]},
	"astrid": {"name": "Astrid, Sternleserin", "female": true, "outfit": ["helm_hood", "chest_robe", "skirt_blue", "arm_upper_cloth", "sleeve_robe", "mantle_white"], "body": "cloth_blue", "anim": "Spell_Simple_Idle", "fight": "cultist", "hp": 400.0, "drop": ["use", "mondtau", "Mondtau"]},
	"ruprecht": {"name": "Hauptmann Ruprecht", "outfit": ["helm_sallet", "chest_plate", "belt_king", "skirt_red", "pauldron_plate", "arm_upper_plate", "vambrace_plate", "gauntlet_plate", "cuisse_plate", "greave_plate", "boot_plate", "cape_red"], "override": {"steel": "rust"}, "body": "chain", "anim": "Sword_Idle", "weapon": "w_greatsword", "scale": 1.08, "fight": "knight", "hp": 1400.0, "drop": ["weapon", "greatsword", "Großschwert"], "threat": "Endlich. Endlich etwas, wofür ein Eid gut ist."},
}

var id: = ""
var yaw: = 0.0
var rig: Rig
var body: StaticBody3D
var talk_node: Interactable
var enemy: Enemy = null
var hostile_delay: = 0.0
var L: Dictionary = {}		# Aussehen und Werte, ggf. vom Level-Editor verändert
var custom_lines: Array = []	# eigener Dialog aus dem Level-Editor

static func spawn(w: World, npc_id: String, pos: Vector3, facing: = 0.0, props: = {}, over: = {}) -> Npc:
	var base: String = String(props.get("look", npc_id))
	if not LOOK.has(base):
		push_warning("Unbekannter NPC: " + base)
		return null
	var look_: Dictionary = LOOK[base].duplicate(true)
	if not w.forced.is_empty():
		# selbst gesetzter NPC: eigene Kopie ohne Bedingung und Beute des Vorbilds
		look_.erase("need")
		look_.erase("drop")
		look_.erase("threat")
		over = props
	for k in ["name", "hp", "scale", "loot"]:
		if over.has(k):
			look_[k] = over[k]
	if look_.has("need") and not G.flag(look_.need):
		return null
	for c in w.get_children():
		if c is Npc and c.id == npc_id:
			return c
	var n = Npc.new()
	n.id = npc_id
	n.L = look_
	n.custom_lines = Array(String(over.get("lines", "")).split("\n", false))
	n.yaw = facing
	n.name = "npc_" + npc_id
	n.position = pos
	w.add_child(n)
	return n

static func outfit_of(L: Dictionary) -> Array:
	return Rig.ARMOR_SETS[L.set] if L.has("set") else L.outfit

func _ready():
	if L.is_empty():
		L = LOOK.get(id, {})
	if G.flag("npcdead_" + id):
		_place_loot()
		return
	if G.flag("npchost_" + id):
		hostile_delay = 0.05
		return
	_build()

func _build():
	rig = Rig.new(L.get("female", false))
	add_child(rig)
	rig.rotation.y = yaw
	rig.scale = Vector3.ONE * L.get("scale", 1.0)
	rig.outfit(outfit_of(L), L.get("override", {}), Lib.named(L.body))
	if L.get("tool", false):
		_smith_hammer()
	else:
		rig.set_weapon(L.get("weapon", ""))
	rig.play(L.anim, 0.0)
	body = StaticBody3D.new()
	var cs = CollisionShape3D.new()
	var sh = CylinderShape3D.new()
	sh.radius = 0.4
	sh.height = 1.6
	cs.shape = sh
	cs.position.y = 0.8
	body.add_child(cs)
	add_child(body)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.82, 0.6)
	l.light_energy = 0.7
	l.omni_range = 3.5
	l.position.y = 2.1
	add_child(l)
	var tag = Label3D.new()
	tag.text = G.t(L.name)
	tag.set_meta("src", L.name)
	tag.set_script(preload("res://scripts/name_tag.gd"))
	tag.font_size = 40
	tag.outline_size = 10
	tag.pixel_size = 0.004
	tag.modulate = Color(0.95, 0.88, 0.65, 0.9)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.25 * L.get("scale", 1.0)
	tag.visibility_range_end = 9.0
	add_child(tag)
	talk_node = Interactable.new(G.t("Mit %s sprechen") % G.t(L.name), func(): talk(), 0.6)
	add_child(talk_node)

# Handhammer zum Arbeiten (die Kampfwaffe wäre so gross wie er selbst).
func _smith_hammer():
	var h = Node3D.new()
	rig.hand_r.add_child(h)
	for part in [[Vector3(0.035, 0.34, 0.035), Vector3(0, 0.1, 0), "wood"], [Vector3(0.17, 0.085, 0.085), Vector3(0, 0.27, 0), "iron"]]:
		var mi = MeshInstance3D.new()
		var bm = BoxMesh.new()
		bm.size = part[0]
		mi.mesh = bm
		mi.material_override = Lib.world(part[2])
		mi.position = part[1]
		h.add_child(mi)
	h.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)), Vector3(-0.025, 0.085, 0.0))
	Lib.follow(h)

func talk(start: = "start"):
	if rig and G.main.player:
		var d = G.main.player.global_position - global_position
		create_tween().tween_property(rig, "rotation:y", lerp_angle(rig.rotation.y, atan2(d.x, d.z), 1.0), 0.25)
	Quests.sync()
	A.play("select_001", -8, 0.8)
	if not custom_lines.is_empty():
		G.main.menus.dialog(G.t(L.name), custom_lines, func(): G.main.menus.close())
	elif LOOK.has(id):
		var orig: String = LOOK[id].name
		G.main.menus.rename = {orig: L.name} if orig != L.name else {}
		G.main.converse(id, start, self)
	else:
		G.main.converse(String(L.get("talk", "lenz")), start, self)

func turn_hostile():
	if G.flag("npchost_" + id):
		return
	G.set_flag("npchost_" + id)
	G.main.hud.subtitle(G.t("%s greift an!") % G.t(L.name), 2.0)
	A.play("roar-2", -8, 1.2)
	hostile_delay = 0.5
	G.save_game()

func _clear_friendly():
	for c in get_children():
		c.remove_from_group("interact")
		remove_child(c)
		c.queue_free()
	rig = null
	talk_node = null

# Gegnerwerte: vorhandener Typ als Kampfstil, eigenes Aussehen.
func enemy_data() -> Dictionary:
	var d: Dictionary = EnemyData.get_type(L.fight).duplicate(true)
	d.merge({"name": L.name, "title": L.name, "miniboss": true, "hp": L.hp, "outfit": outfit_of(L), "override": L.get("override", {}), "body": L.body,
		"female": L.get("female", false), "weapon": L.get("weapon", d.get("weapon", "")), "scale": L.get("scale", 1.0), "runes": int(L.hp * 1.5), "sight": 18.0}, true)
	d.erase("drop")
	d.erase("lurk")
	d.erase("float")
	d.erase("ghost")
	d.erase("bow")
	d.erase("weapon2")
	d.erase("shield")
	d.radius = 0.45
	d.height = 1.85 * L.get("scale", 1.0)
	return d

func _spawn_enemy():
	_clear_friendly()
	var w: World = get_parent()
	enemy = Enemy.new()
	enemy.type = "npc_" + id
	enemy.d = enemy_data()
	enemy.position = position
	enemy.yaw = yaw
	w.add_child(enemy)
	w.enemies.append(enemy)
	enemy.call_deferred("alert")

func _process(delta):
	if G.flag("npcdead_" + id) or not G.flag("npchost_" + id):
		return
	if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
		# Nach dem Rasten wird die Welt neu bevölkert.
		if enemy != null:
			enemy = null
			hostile_delay = 0.05
		if G.main.busy:
			return
		hostile_delay -= delta
		if hostile_delay <= 0.0 and G.main.player:
			_spawn_enemy()
	elif enemy.dead:
		die()

func die():
	if G.flag("npcdead_" + id):
		return
	Quests.on_npc_death(id)
	_place_loot()
	G.save_game()

func _place_loot():
	if L.is_empty() or not (L.has("drop") or L.has("loot")) or G.flag("npcloot_" + id):
		return
	var n = Interactable.new("Aufheben", Callable(), 0.5)
	add_child(n)
	if enemy and is_instance_valid(enemy):
		n.global_position = enemy.global_position
	var p = Fx.particles(Color(1.0, 0.85, 0.45), 24, 0.06, 1.5, true, "flare.png")
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15
	p.gravity = Vector3(0, 0.45, 0)
	p.position.y = 0.25
	n.add_child(p)
	n.action = func():
		G.set_flag("npcloot_" + id)
		if L.has("drop"):
			G.main.give(L.drop[0], L.drop[1], L.drop[2])
		for it in L.get("loot", []):
			G.main.give(String(it.kind), it.get("value", 1), LevelContent.item_label(it))
		n.remove_from_group("interact")
		n.queue_free()
