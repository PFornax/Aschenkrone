class_name Links
# Begehbare Verbindungen zwischen den Gebieten. Jede besteht an beiden Enden aus demselben
# Z-förmigen Gang. Mitten im Quergang wird das Nachbargebiet geladen und die Spielfigur
# punktgespiegelt hineingesetzt; weil der Gang punktsymmetrisch ist, sieht man davon nichts.
#
# Gang in eigenen Koordinaten: Mündung im Ursprung, +z führt aus dem Gebiet hinaus.

const W: = 6.0          # lichte Breite
const H: = 6.0          # lichte Höhe
const MID: = Vector2(7.0, 13.0)
const RECTS: = [Rect2(-3, 0, 6, 16), Rect2(3, 10, 14, 6), Rect2(11, 16, 6, 10)]

# Ende: [Gebiet, Mündung, Richtung hinaus, Flagge zum Öffnen]
const PAIRS: = [
	[["hub", Vector3(0, 0, -33.5), PI, ""], ["vorstadt", Vector3(0, 0, -7.0), PI, ""]],
	[["vorstadt", Vector3(0, 6, 248.6), 0.0, "boss_glocke"], ["gruft", Vector3(0, 0, -7.6), PI, ""]],
	[["gruft", Vector3(0, 0, 201.6), 0.0, "boss_mutter"], ["mond", Vector3(0, 0, -7.0), PI, ""]],
	[["mond", Vector3(0, 0, 174.6), 0.0, "boss_frost"], ["hub", Vector3(-44.5, 0, -22), -PI / 2, ""]],
	[["hub", Vector3(45.5, 0, 9), PI / 2, "boss_frost"], ["felder", Vector3(0, 0, -7.0), PI, ""]],
	[["felder", Vector3(0, 0, 186.6), 0.0, "boss_prinz"], ["sturm", Vector3(0, 0, -7.0), PI, ""]],
	[["vorstadt", Vector3(-100, 8, 186), -PI / 2, "boss_glocke"], ["wald", Vector3(0, 0, -6.5), PI, ""]],
	[["mond", Vector3(53, 5, 146.8), 0.0, "boss_frost"], ["gipfel", Vector3(0, 0, -7.0), PI, ""]],
	[["hub", Vector3(36, -4, -35.2), PI, "boss_prinz"], ["kluft", Vector3(0, 0, -7.0), PI, ""]],
	[["wald", Vector3(0, 0, 176.6), 0.0, "rift_open"], ["riss", Vector3(0, 0, -7.0), PI, ""]],
]

static func of(area: String) -> Array:
	var out: = []
	for p in PAIRS:
		for i in 2:
			if p[i][0] == area:
				out.append({"area": area, "mouth": p[i][1], "yaw": p[i][2], "flag": p[i][3], "to": p[1 - i]})
	return out

static func is_open(flag: String) -> bool:
	if flag == "rift_open":
		return G.flag("boss_koenig") and G.flag("boss_klinge")
	return flag == "" or G.flag(flag)

static func world_pos(mouth: Vector3, yaw: float, local: Vector3) -> Vector3:
	return mouth + Basis(Vector3.UP, yaw) * local

static func local_pos(mouth: Vector3, yaw: float, at: Vector3) -> Vector3:
	return Basis(Vector3.UP, yaw).inverse() * (at - mouth)

static func inside(local: Vector3) -> bool:
	if local.y < -1.5 or local.y > H:
		return false
	return RECTS.any(func(r): return r.has_point(Vector2(local.x, local.z)))

# Freizuhaltende Quader (Weltkoordinaten) für alle Gänge eines Gebiets
static func cuts(area: String) -> Array:
	var out: = []
	for l in of(area):
		for r in RECTS:
			var a: = world_pos(l.mouth, l.yaw, Vector3(r.position.x - 0.7, 0.06, r.position.y - (0.0 if r.position.y == 0.0 else 0.7)))
			var b: = world_pos(l.mouth, l.yaw, Vector3(r.end.x + 0.7, H + 0.6, r.end.y + 0.7))
			out.append(AABB(a.min(b), (a - b).abs()))
		# Ausgang aus einer Arena: den Weg zur Mündung von Zierrat freihalten
		if l.yaw == 0.0:
			out.append(AABB(l.mouth + Vector3(-3.0, 0.06, -5.5), Vector3(6.0, 5.0, 5.5)))
	return out

static func build(w: World):
	_prune(w)
	w.cuts = []
	w.raw_mats = true
	var gates: = []
	for l in of(w.area):
		_tunnel(w, l.mouth, l.yaw)
		_passage(w, l)
		if not is_open(l.flag):
			gates.append([l.flag, _gate(w, l.mouth, l.yaw)])
	w.gates = gates
	w.raw_mats = false

# Zierrat und schräge Teile räumen, die in einen Gang ragen
static func _prune(w: World):
	for c in w.deco.get_children() + w.nav.get_children():
		if not c is Node3D:
			continue
		var p: Vector3 = c.position
		var hit: = w.cuts.any(func(b): return b.has_point(Vector3(p.x, clampf(p.y, b.position.y + 0.01, b.end.y - 0.01), p.z)) and p.y > b.position.y - 3.0 and p.y < b.end.y)
		if not hit and c is MeshInstance3D and c.mesh:
			var bb: AABB = c.transform * c.mesh.get_aabb()
			hit = maxf(bb.size.x, bb.size.z) < 30.0 and bb.end.y > 0.5 and w.cuts.any(func(b): return b.grow(-0.8).intersects(bb))
		if hit:
			c.get_parent().remove_child(c)
			c.queue_free()

static func _passage(w: World, l: Dictionary):
	var at: = world_pos(l.mouth, l.yaw, Vector3(MID.x + 1.3, H / 2.0, MID.y))
	var r: Dictionary = w._ent("passage", String(l.to[0]), at, l.yaw, {"area": String(l.to[0]), "target": "", "banner": "", "size": [2.0, H, W], "trigger": "enter", "fade": true, "once": false, "actions": []})
	if r.is_empty():
		w.passage_off[l.to[0]] = true
		return
	if w.editor or (r.over.is_empty() and r.p.distance_to(at) < 0.01 and absf(angle_difference(r.yaw, l.yaw)) < 0.01):
		return
	w.passage_off[l.to[0]] = true
	var v: = LevelVolume.new()
	v.setup(w, "passage_%s_%s" % [w.area, l.to[0]], "teleport", r.props)
	v.position = r.p
	v.rotation.y = r.yaw
	w.add_child(v)

static func _box(w: World, m: Vector3, yaw: float, c: Vector3, size: Vector3, mat: String):
	w.box(world_pos(m, yaw, c), size, mat, Vector3(0, yaw, 0))

static func _tunnel(w: World, m: Vector3, yaw: float):
	# Boden und Decke
	for r in RECTS:
		var c: Vector2 = r.get_center()
		_box(w, m, yaw, Vector3(c.x, -0.52, c.y), Vector3(r.size.x, 1.0, r.size.y), "cobble")
		_box(w, m, yaw, Vector3(c.x, H + 0.5, c.y), Vector3(r.size.x + 1.2, 1.0, r.size.y), "rock_dark")
	# Wände: [Mitte x, Mitte z, Breite x, Tiefe z]
	for s in [[-3.6, 8.0, 1.2, 16.0], [3.6, 4.7, 1.2, 9.4], [6.9, 16.6, 7.8, 1.2], [-0.3, 16.6, 6.6, 1.2],
			[10.3, 9.4, 14.6, 1.2], [10.4, 21.3, 1.2, 9.4], [17.6, 18.0, 1.2, 16.0], [14.0, 26.6, 8.4, 1.2]]:
		_box(w, m, yaw, Vector3(s[0], H / 2.0, s[1]), Vector3(s[2], H + 0.1, s[3]), "rock_dark")
	# Torbogen an der Mündung
	for x in [-3.6, 3.6]:
		_box(w, m, yaw, Vector3(x, H / 2.0 + 0.3, 0.2), Vector3(1.6, H + 0.8, 1.2), "stone_dark")
	_box(w, m, yaw, Vector3(0, H + 0.55, 0.2), Vector3(8.8, 1.3, 1.4), "stone_dark")
	# punktsymmetrisch beleuchtet, damit beide Seiten gleich aussehen
	for p in [Vector3(-2.5, 3.4, 9.0), Vector3(16.5, 3.4, 17.0), Vector3(1.5, 3.4, 15.5), Vector3(12.5, 3.4, 10.5)]:
		w.torch(world_pos(m, yaw, p), Color(1.0, 0.55, 0.2), 1.1)
	# weiches Licht über den Knicken, damit die Mitte nicht schwarz wird
	for p in [Vector3(0, 4.6, 13.0), Vector3(7.0, 4.6, 13.0), Vector3(14.0, 4.6, 13.0)]:
		w.glow(world_pos(m, yaw, p), Color(1.0, 0.68, 0.42), 0.75, 9.0)

static func _gate(w: World, m: Vector3, yaw: float) -> Node3D:
	var g: = StaticBody3D.new()
	w.add_child(g)
	g.position = world_pos(m, yaw, Vector3(0, 0, 1.0))
	g.rotation.y = yaw
	var cs: = CollisionShape3D.new()
	var sh: = BoxShape3D.new()
	sh.size = Vector3(W + 0.4, H, 0.5)
	cs.shape = sh
	cs.position.y = H / 2.0
	g.add_child(cs)
	var bar: = Lib.named("iron")
	for i in 13:
		var mi: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = Vector3(0.12, H, 0.12)
		mi.mesh = bm
		mi.material_override = bar
		mi.position = Vector3(-W / 2.0 + i * W / 12.0, H / 2.0, 0)
		g.add_child(mi)
	for y in [1.2, 3.0, 4.8]:
		var mi: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = Vector3(W + 0.2, 0.16, 0.18)
		mi.mesh = bm
		mi.material_override = bar
		mi.position = Vector3(0, y, 0)
		g.add_child(mi)
	var n: = Interactable.new("Gitter untersuchen", func(): G.main.hud.subtitle("Das Gitter gibt nicht nach. Noch wacht etwas über diesen Weg.", 3.0), 1.2)
	g.add_child(n)
	n.position = Vector3(0, 0, -0.8)
	Lib.follow(g)
	return g
