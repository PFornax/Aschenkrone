extends SceneTree
# Erreichbarkeits-Prüfer für gesperrte Bereiche in einem Gebiet.
#
# Baut ein Gebiet headless wie im Spiel (frischer Spielstand: alle Tore zu),
# backt das Navigationsnetz und prüft, ob man von einem Startpunkt aus zu
# definierten "gesperrten" Punkten laufen kann. Findet Löcher im Leveldesign,
# durch die man gesperrte Bereiche erreicht (Abkürzen von Rätseln, Toren, Bossen).
#
# Start:
#   godot --headless --path . -s res://scripts/tools/reach_check.gd -- --area=vorstadt
#   godot --headless --path . -s res://scripts/tools/reach_check.gd -- --area=vorstadt --list
#   godot --headless --path . -s res://scripts/tools/reach_check.gd -- --all
# Optionen nach "--":
#   --area=<id>   Gebiet prüfen (mehrfach möglich)
#   --all         alle Gebiete aus Areas.all_names()
#   --list        nur Tore, Startpunkte und Vorschlagskoordinaten ausgeben, nicht prüfen
#   --out=<dir>   Ausgabeordner (Standard: res://_shots/reach)
#   --tol=<m>     Toleranz in Metern, wann ein Punkt als erreicht gilt (Standard: 1.0)
#   --no-image    kein SVG-Bild schreiben
#
# Definitionen: maps/reach.json
#   {"areas": {"<gebiet>": {
#       "start": [x, y, z]      optional; sonst Spawn "x_start" / "hub_fire" / erster Spawn
#       "zones": [{"name": "Hinter dem Tor", "note": "...",
#                  "points": [[x, y, z], ...]}]
#   }}}
# Jeder Sperrbereich braucht nur einen oder mehrere Punkte in der Fläche, weit
# genug vom geschlossenen Tor weg (mindestens 2 m), damit die Toleranz nicht greift.
#
# Ausgabe je Gebiet in <out>:
#   <gebiet>.json   Ergebnis, Koordinaten, Wege, Tore, Startpunkte, Navmesh-Grenzen
#   <gebiet>.svg    abstrakter Grundriss von oben mit Koordinatengitter, Wänden,
#                   Gehflächen, Toren, gesperrten Punkten und Leck-Wegen
#
# Im Bild: +X nach rechts, +Z nach unten. 1 Einheit im SVG = 1 Meter.

const REACH_FILE := "res://maps/reach.json"
const PAD := 2.0

# G.main-Ersatz, damit Aufbau und Knoten des Gebiets headless laden.
class MainStub:
	extends Node
	var player = null
	var cam_rig = null
	var hud = null
	var menus = null
	var fx_root: Node3D
	var cine = null
	var busy := false
	var in_game := false
	var world = null
	var live = null
	var safe_pos := Vector3.ZERO
	func teleport(_a = "", _b = "", _c = [], _d = true, _e = ""):
		pass
	func use_bonfire(_id = ""):
		pass

var _G
var _stub
var _defs: Dictionary = {}
var _out_dir := "res://_shots/reach"
var _tol := 1.0
var _list_only := false
var _no_image := false
var _slope := 50.0	# steilster Hang, den die Spielfigur hochlaufen kann (floor_max_angle)
var _climb := 0.5	# höchste Kante, die die Spielfigur übersteigt (STEP_UP in actor.gd: 0,47 m)


func _init():
	call_deferred("_run")


func _has(name: String) -> bool:
	return OS.get_cmdline_user_args().has("--" + name)


func _arg(name: String, fallback = ""):
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.substr(name.length() + 3)
	return fallback


func _run():
	_G = root.get_node_or_null("G")
	if _G == null:
		print("FEHLER: Autoload G fehlt. Starte mit --path auf den Projektordner.")
		quit(1)
		return
	_out_dir = String(_arg("out", "res://_shots/reach"))
	_tol = float(_arg("tol", "1.0"))
	_list_only = _has("list")
	_no_image = _has("no-image")
	_slope = float(_arg("slope", "50.0"))
	_climb = float(_arg("climb", "0.5"))
	if FileAccess.file_exists(REACH_FILE):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(REACH_FILE))
		if parsed is Dictionary:
			_defs = parsed
	var areas: Array = []
	if _has("all"):
		for a in load("res://scripts/world/areas.gd").all_names():
			areas.append(a)
	var one = String(_arg("area", ""))
	if one != "":
		for a in one.split(",", false):
			if not areas.has(a):
				areas.append(a)
	if areas.is_empty():
		var defined: Dictionary = _defs.get("areas", {})
		for a in defined:
			areas.append(a)
	if areas.is_empty():
		print("Keine Gebiete angegeben. Beispiel: --area=vorstadt oder --all (siehe Kopf dieser Datei).")
		quit(1)
		return
	_stub = MainStub.new()
	root.add_child(_stub)
	_stub.fx_root = Node3D.new()
	_stub.add_child(_stub.fx_root)
	_stub.cine = load("res://scripts/level_editor.gd").CineStub.new()
	_G.main = _stub
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	for a in areas:
		await _check_area(String(a))
	print("\nFertig. Ausgaben in ", ProjectSettings.globalize_path(_out_dir))
	quit(0)


# ---------------------------------------------------------------- ein Gebiet

func _check_area(area: String):
	if not load("res://scripts/world/areas.gd").all_names().has(area):
		print("Unbekanntes Gebiet: ", area)
		return
	_G.S = {}
	_G.new_game("ritter")
	var t0 := Time.get_ticks_msec()
	print("\n== ", area)
	var world = load("res://scripts/world/areas.gd").build(area)
	if world == null:
		print("  Gebiet konnte nicht gebaut werden.")
		return
	_stub.world = world
	var map = root.get_world_3d().navigation_map
	var base_iter := NavigationServer3D.map_get_iteration_id(map)
	root.add_child(world)
	# Geschlossene Tore, Hebel-Gitter, Durchgangs-Gitter und Nebelwände hängen im
	# Spiel nicht unter nav und fehlen deshalb im Navmesh. Für die Prüfung kopieren
	# wir alle Kollisionen außerhalb von nav unter nav, damit sie beim Backen sperren.
	_add_blockers(world)
	for n in [world] + world.find_children("*", "", true, false):
		if n is Node:
			n.set_process(false)
			n.set_physics_process(false)
	world.finish()
	# Zweites Netz mit den Werten der Spielfigur backen: Das Spiel-Netz (36 Grad, 0,25 m
	# Stufe) ist für Gegner gedacht. Der Spieler läuft bis 50 Grad und übersteigt 0,47 m.
	var pnm: NavigationMesh = world.nav.navigation_mesh
	pnm.agent_radius = 0.5
	pnm.agent_height = 1.75
	pnm.agent_max_climb = _climb
	pnm.agent_max_slope = _slope
	world.nav.bake_navigation_mesh(false)
	# Auf die Navmesh-Synchronisation warten: erst wenn der erste Spawnpunkt auf dem
	# Netz liegt, sind alle Flächen des Gebiets im Navigations-Map angekommen.
	var probe: Vector3 = _pick_start({"spawns": _spawns_of(world)}, {})
	for i in 240:
		await physics_frame
		if i >= 3 and NavigationServer3D.map_get_iteration_id(map) > base_iter:
			var cp: Vector3 = NavigationServer3D.map_get_closest_point(map, probe)
			if _dist_xz(cp, probe) < 4.0:
				break
	# Weitere Bilder abwarten: bei mehreren Gebieten im selben Lauf kommen die
	# Navmesh-Flächen gestaffelt an, der erste Treffer allein reicht nicht.
	for i in 10:
		await physics_frame
	var nav = world.nav
	var nm: NavigationMesh = nav.navigation_mesh
	print("  gebaut in %d ms, %d Gehflächen" % [Time.get_ticks_msec() - t0, nm.get_polygon_count()])
	var cfg: Dictionary = _defs.get("areas", {}).get(area, {})
	var ctx := _context(world, map, nm)
	ctx["cfg"] = cfg
	var problems := _analyse(ctx, area, cfg)
	if _list_only:
		_print_list(ctx, area)
	else:
		_write_output(ctx, area, cfg, problems)
	root.remove_child(world)
	world.queue_free()
	_stub.world = null
	await process_frame
	for i in 3:
		await physics_frame


func _spawns_of(world) -> Dictionary:
	var spawns := {}
	for k in world.spawns:
		spawns[String(k)] = world.spawns[k][0]
	return spawns


func _add_blockers(world):
	var nav = world.nav
	for body in world.find_children("*", "StaticBody3D", true, false):
		if (body.collision_layer & 1) == 0 or _in_nav(body, nav):
			continue
		for cs in body.get_children():
			if not (cs is CollisionShape3D):
				continue
			var shape = cs.shape
			if not (shape is BoxShape3D or shape is CylinderShape3D):
				continue
			var sb := StaticBody3D.new()
			sb.name = "reach_block"
			var copy := CollisionShape3D.new()
			copy.shape = shape.duplicate()
			sb.add_child(copy)
			nav.add_child(sb)
			sb.global_transform = cs.global_transform
			if _has("debug"):
				var shape_info = ""
				if shape is BoxShape3D:
					shape_info = "Box %s" % str(shape.size)
				elif shape is CylinderShape3D:
					shape_info = "Zyl r=%.1f h=%.1f" % [shape.radius, shape.height]
				print("    Sperre: %s/%s bei %s  %s" % [body.get_parent().name, body.name, _fmt(cs.global_position), shape_info])


func _in_nav(n: Node, nav: Node) -> bool:
	var p = n.get_parent()
	while p != null:
		if p == nav:
			return true
		p = p.get_parent()
	return false


func _context(world, map: RID, nm: NavigationMesh) -> Dictionary:
	var verts := nm.get_vertices()
	var polys: Array = []
	for i in nm.get_polygon_count():
		polys.append(nm.get_polygon(i))
	var spawns := _spawns_of(world)
	# Wände und Hindernisse aus den Kollisionen
	var walls: Array = []
	for cs in world.find_children("*", "CollisionShape3D", true, false):
		var body = cs.get_parent()
		if not (body is CollisionObject3D):
			continue
		if String(body.name) == "reach_block":
			continue
		if (body.collision_layer & 1) == 0:
			continue
		var shape = cs.shape
		var xf: Transform3D = cs.global_transform
		if shape is BoxShape3D:
			if shape.size.y < 0.8 or shape.size.x < 0.2 or shape.size.z < 0.2:
				continue
			var hx: float = shape.size.x * 0.5
			var hz: float = shape.size.z * 0.5
			var pts := PackedVector2Array()
			for c in [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]:
				var g: Vector3 = xf * c
				pts.append(Vector2(g.x, g.z))
			walls.append({"pts": pts, "h": shape.size.y})
		elif shape is CylinderShape3D:
			if shape.height < 0.8 or shape.radius < 0.2:
				continue
			var pts := PackedVector2Array()
			for k in 12:
				var a := TAU * k / 12.0
				var g: Vector3 = xf * Vector3(cos(a) * shape.radius, 0, sin(a) * shape.radius)
				pts.append(Vector2(g.x, g.z))
			walls.append({"pts": pts, "h": shape.height})
	# Tore: barrier_* in diesem Gebiet
	var doors: Array = []
	for ch in world.get_children():
		if ch is StaticBody3D and String(ch.name).begins_with("barrier_"):
			var size := Vector3(4.0, 4.0, 0.6)
			for cs in ch.get_children():
				if cs is CollisionShape3D and cs.shape is BoxShape3D:
					size = cs.shape.size
					break
			doors.append({"kind": "door", "id": String(ch.name).trim_prefix("barrier_"), "p": ch.position,
				"yaw": ch.rotation.y, "width": size.x, "height": size.y})
	# Hebel-Tore (Abkürzungen): öffnen von der anderen Seite, kein Sperrbereich
	for id in world.gate_levers:
		var gl: Dictionary = world.gate_levers[id]
		var gate = gl.get("gate")
		if gate != null and is_instance_valid(gate) and not bool(gl.get("opened", false)):
			doors.append({"kind": "lever_gate", "id": String(id), "p": gate.position, "yaw": gate.rotation.y,
				"width": 4.2, "height": 4.6})
	# Durchgangs-Gitter zu Nachbargebieten (links.gd)
	for gi in world.gates:
		var gnode = gi[1]
		if gnode != null and is_instance_valid(gnode) and gnode is Node3D:
			var gs := Vector3(7.4, 5.0, 0.5)
			for cs in gnode.get_children():
				if cs is CollisionShape3D and cs.shape is BoxShape3D:
					gs = cs.shape.size
					break
			doors.append({"kind": "passage", "id": "nach " + String(gi[0]), "p": gnode.position, "yaw": gnode.rotation.y,
				"width": gs.x, "height": gs.y})
	# Bossarenen (hinter dem Nebel), Zentrum als Prüfpunkt
	var arenas: Array = []
	for id in world.arenas:
		var a = world.arenas[id]
		if a != null and a is Dictionary and a.has("center"):
			arenas.append({"id": String(id), "center": a.center})
	# Grenzen aus dem Navmesh
	var minx := INF
	var minz := INF
	var maxx := -INF
	var maxz := -INF
	for v in verts:
		minx = minf(minx, v.x)
		maxx = maxf(maxx, v.x)
		minz = minf(minz, v.z)
		maxz = maxf(maxz, v.z)
	if not is_finite(minx):
		minx = -20.0
		maxx = 20.0
		minz = -20.0
		maxz = 20.0
	return {"world": world, "map": map, "verts": verts, "polys": polys, "spawns": spawns,
		"walls": walls, "doors": doors, "arenas": arenas,
		"bounds": {"minx": minx - PAD, "minz": minz - PAD, "maxx": maxx + PAD, "maxz": maxz + PAD}}


func _pick_start(ctx: Dictionary, cfg: Dictionary) -> Vector3:
	var spawns: Dictionary = ctx.spawns
	if cfg.has("start"):
		return _v3(cfg.start)
	if cfg.has("spawn") and spawns.has(String(cfg.spawn)):
		return spawns[String(cfg.spawn)]
	for k in ["x_start", "hub_fire", "p_fuss", "r_fuss", "v_tor", "m_pforte", "f_rand", "s_fuss", "w_rand", "g_tor", "k_tor", "t_grab", "start_"]:
		if spawns.has(k):
			return spawns[k]
		for s in spawns:
			if s.begins_with(k):
				return spawns[s]
	for s in spawns:
		return spawns[s]
	return Vector3.ZERO


# Prüft, ob man vom Startpunkt bis zu p laufen kann.
func _reach(map: RID, start: Vector3, p: Vector3) -> Dictionary:
	var cp: Vector3 = NavigationServer3D.map_get_closest_point(map, p)
	if _dist_xz(cp, p) > 2.5:
		return {"ok": false, "off": true, "cp": cp, "path": PackedVector3Array(), "len": 0.0}
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, start, cp, true)
	if path.is_empty():
		return {"ok": false, "off": false, "cp": cp, "path": path, "len": 0.0}
	var endp: Vector3 = path[path.size() - 1]
	var ok: bool = _dist_xz(endp, cp) <= _tol and absf(endp.y - cp.y) <= 2.0
	return {"ok": ok, "off": false, "cp": cp, "path": path, "len": _path_len(path)}


func _analyse(ctx: Dictionary, area: String, cfg: Dictionary) -> Dictionary:
	var map: RID = ctx.map
	var start := _pick_start(ctx, cfg)
	var snapped: Vector3 = NavigationServer3D.map_get_closest_point(map, start)
	var problems := {"leaks": 0, "zones": [], "doors": [], "suggest": {}}
	if _dist_xz(snapped, start) > 3.0:
		print("  WARNUNG: Startpunkt %s liegt nicht auf dem Navmesh (nächster Punkt: %s)." % [_fmt(start), _fmt(snapped)])
	start = snapped
	ctx["start"] = start
	# definierte Sperrbereiche
	for z in cfg.get("zones", []):
		var zone := {"name": String(z.get("name", "")), "note": String(z.get("note", "")), "points": []}
		for p in z.get("points", []):
			var target := _v3(p)
			var r := _reach(map, start, target)
			var item := {"p": _arr3(target), "reachable": r.ok, "off_nav": r.get("off", false),
				"path_len": snappedf(float(r.len), 0.1)}
			if not r.off:
				item["end"] = _arr3(r.cp)
			if r.ok:
				var pts: Array = []
				for v in r.path:
					pts.append(_arr3(v))
				item["path"] = pts
				problems.leaks += 1
			zone.points.append(item)
		problems.zones.append(zone)
	# Tore: sind beide Seiten vom Start aus erreichbar? (Loch in der Sperre)
	for d in ctx.doors:
		var pos: Vector3 = d.p
		var normal := Vector3(sin(float(d.yaw)), 0.0, cos(float(d.yaw)))
		var half_w := float(d.width) * 0.5
		# lokale X-Achse für die Torbreite
		var along := Vector3(cos(float(d.yaw)), 0.0, -sin(float(d.yaw)))
		var side: Array = []
		for sgn in [-1.0, 1.0]:
			var probe: Vector3 = pos + normal * (0.3 + sgn * 1.4) + Vector3(0, 0.3, 0)
			var cp: Vector3 = NavigationServer3D.map_get_closest_point(map, probe)
			# Punkt muss seitlich im Torbereich liegen, sonst zeigt er an der Wand vorbei
			var la: float = (cp - pos).dot(along)
			var ln: float = (cp - pos).dot(normal)
			if _dist_xz(cp, probe) > 1.6 or absf(la) > maxf(half_w - 0.3, 0.5) or absf(ln) < 0.5:
				side.append({"has": false})
				continue
			var r := _reach(map, start, cp)
			side.append({"has": true, "p": _arr3(cp), "reachable": r.ok, "path_len": snappedf(float(r.len), 0.1)})
		var both: bool = bool(side[0].has) and bool(side[1].has) and bool(side[0].reachable) and bool(side[1].reachable)
		var one: bool = bool(side[0].has) and bool(side[1].has) and (bool(side[0].reachable) != bool(side[1].reachable))
		var entry := {"id": d.id, "kind": d.kind, "p": _arr3(pos), "yaw": snappedf(float(d.yaw), 0.001),
			"width": d.width, "sides": side, "both_reachable": both}
		problems.doors.append(entry)
		# Vorschlag für reach.json: die Seite, die noch gesperrt ist
		if one and String(d.kind) == "door":
			var locked_side = side[1] if side[0].reachable else side[0]
			problems.suggest[String(d.id)] = {"name": "Hinter Tor " + String(d.id), "points": [locked_side.p]}
	# Bossarenen: Zentrum sollte vom Start aus nicht zu Fuß erreichbar sein
	problems["arenas"] = []
	for a in ctx.arenas:
		var r := _reach(map, start, a.center)
		problems.arenas.append({"id": a.id, "center": _arr3(a.center), "reachable": r.ok})
	return problems


func _print_list(ctx: Dictionary, area: String):
	var start := _pick_start(ctx, ctx.cfg)
	start = NavigationServer3D.map_get_closest_point(ctx.map, start)
	print("  Startpunkte (vom gewählten Start aus erreichbar?):")
	for k in ctx.spawns:
		var r := _reach(ctx.map, start, ctx.spawns[k])
		print("    %-14s %s  %s" % [k, _fmt(ctx.spawns[k]), "ja" if r.ok else ("nicht auf Navmesh" if r.off else "nein")])
	print("  Tore:")
	for d in ctx.doors:
		print("    %-14s %-10s %s  Breite %.1f" % [d.id, d.kind, _fmt(d.p), float(d.width)])


func _write_output(ctx: Dictionary, area: String, cfg: Dictionary, problems: Dictionary):
	var out := {}
	out["area"] = area
	out["coord_note"] = "Bild: +X rechts, +Z unten, 1 SVG-Einheit = 1 Meter. Punkte [x, y, z] in Metern."
	out["tolerance_m"] = _tol
	out["bounds"] = ctx.bounds
	out["start"] = _arr3(ctx.start)
	out["spawns"] = {}
	for k in ctx.spawns:
		out.spawns[k] = _arr3(ctx.spawns[k])
	out["zones"] = problems.zones
	out["leaks"] = problems.leaks
	out["doors"] = problems.doors
	out["arenas"] = problems.get("arenas", [])
	out["suggest"] = problems.suggest
	out["image"] = "" if _no_image else area + ".svg"
	var json_path := _out_dir + "/" + area + ".json"
	var f := FileAccess.open(json_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "  "))
		f.close()
	if not _no_image:
		var svg := _svg(ctx, area, problems)
		var sf := FileAccess.open(_out_dir + "/" + area + ".svg", FileAccess.WRITE)
		if sf != null:
			sf.store_string(svg)
			sf.close()
	# Bericht
	print("  Start: %s, Tore: %d, Wände: %d" % [_fmt(ctx.start), ctx.doors.size(), ctx.walls.size()])
	var locks := 0
	for z in problems.zones:
		locks += z.points.size()
	if locks == 0:
		print("  Keine Sperrpunkte definiert (maps/reach.json -> areas.%s.zones)." % area)
	for z in problems.zones:
		var bad: Array = []
		for pt in z.points:
			if pt.reachable:
				bad.append(pt)
		if bad.is_empty():
			print("  OK      %s (%d Punkte gesperrt)" % [z.name, z.points.size()])
		else:
			for pt in bad:
				print("  LECK    %s: Punkt %s ist erreichbar (%.1f m Weg)" % [z.name, _fmt(_v3(pt.p)), float(pt.path_len)])
		for pt in z.points:
			if pt.off_nav:
				print("  HINWEIS %s: Punkt %s liegt nicht auf dem Navmesh" % [z.name, _fmt(_v3(pt.p))])
	for d in problems.doors:
		if d.both_reachable and String(d.kind) == "door":
			print("  HINWEIS Tor %s (%s): beide Seiten sind erreichbar (Abkürzung, oder Umweg vorhanden?)" % [d.id, _fmt(_v3(d.p))])
		elif d.both_reachable and String(d.kind) == "passage":
			print("  HINWEIS Durchgang %s (%s): beide Seiten sind erreichbar" % [d.id, _fmt(_v3(d.p))])
	for a in problems.get("arenas", []):
		if a.reachable:
			print("  LECK    Bossarena %s: Zentrum %s ist zu Fuß erreichbar" % [a.id, _fmt(_v3(a.center))])
	if not problems.suggest.is_empty():
		print("  Vorschlag für maps/reach.json (Seite hinter dem Tor, die noch gesperrt sein sollte):")
		for id in problems.suggest:
			print("    %s: %s" % [id, JSON.stringify(problems.suggest[id].points)])
	print("  Dateien: %s/%s.json%s" % [_out_dir, area, "" if _no_image else ", " + _out_dir + "/" + area + ".svg"])


# ---------------------------------------------------------------- SVG-Grundriss

func _svg(ctx: Dictionary, area: String, problems: Dictionary) -> String:
	var b: Dictionary = ctx.bounds
	var minx: float = b.minx
	var minz: float = b.minz
	var w: float = b.maxx - minx
	var h: float = b.maxz - minz
	var ext := maxf(w, h)
	var fs := maxf(ext / 85.0, 0.4)
	var step := 100.0
	for s in [1.0, 2.0, 5.0, 10.0, 20.0, 25.0, 50.0, 100.0, 200.0]:
		if ext / s <= 24.0:
			step = s
			break
	# Gehflächen als Raster (0,25-m-Schritte, höchstens ~420 Zellen je Achse)
	var cell: float = clampf(ext / 420.0, 0.25, 4.0)
	cell = maxf(0.25, snappedf(cell, 0.25))
	var nx := int(ceil(w / cell))
	var nz := int(ceil(h / cell))
	var grid := PackedByteArray()
	grid.resize(nx * nz)
	var verts: PackedVector3Array = ctx.verts
	for poly in ctx.polys:
		if poly.size() < 3:
			continue
		var a: Vector3 = verts[poly[0]]
		for i in range(1, poly.size() - 1):
			var bb: Vector3 = verts[poly[i]]
			var cc: Vector3 = verts[poly[i + 1]]
			_fill_tri(grid, nx, nz, minx, minz, cell, a, bb, cc)
	# Zusammenfassen zu waagerechten Balken
	var runs: Array = []
	for iz in nz:
		var row := iz * nx
		var ix := 0
		while ix < nx:
			if grid[row + ix] == 0:
				ix += 1
				continue
			var start_ix := ix
			while ix < nx and grid[row + ix] != 0:
				ix += 1
			runs.append([minx + start_ix * cell, minz + iz * cell, (ix - start_ix) * cell, cell])
	var s: Array = []
	var out_w := 1400.0
	var out_h: float = round(1400.0 * h / w)
	s.append('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%.2f %.2f %.2f %.2f" width="%.0f" height="%.0f" font-family="Helvetica, Arial, sans-serif">' % [minx, minz, w, h, out_w, out_h])
	s.append('<desc>Crown of Ashes: Grundriss %s von oben. +X rechts, +Z unten, 1 Einheit = 1 Meter. Koordinaten als [x, y, z].</desc>' % area)
	s.append('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" fill="#12151a"/>' % [minx, minz, w, h])
	# Raster
	s.append('<g stroke="#ffffff" stroke-opacity="0.14" stroke-width="1" vector-effect="non-scaling-stroke">')
	var gx: float = ceil(minx / step) * step
	while gx <= minx + w:
		s.append('<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f"/>' % [gx, minz, gx, minz + h])
		gx += step
	var gz: float = ceil(minz / step) * step
	while gz <= minz + h:
		s.append('<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f"/>' % [minx, gz, minx + w, gz])
		gz += step
	s.append('</g>')
	# Gehflächen
	s.append('<g fill="#b9b096">')
	for r in runs:
		s.append('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f"/>' % [r[0], r[1], r[2], r[3]])
	s.append('</g>')
	# Wände / Hindernisse
	s.append('<g fill="#3d434d" stroke="#6b7482" stroke-width="1" vector-effect="non-scaling-stroke">')
	for wall in ctx.walls:
		var pts: PackedVector2Array = wall.pts
		var coords: Array = []
		for p in pts:
			coords.append("%.2f,%.2f" % [p.x, p.y])
		s.append('<polygon points="%s"/>' % " ".join(coords))
	s.append('</g>')
	# Tore
	s.append('<g stroke-width="2.5" vector-effect="non-scaling-stroke">')
	for d in ctx.doors:
		var pos: Vector3 = d.p
		var along := Vector3(cos(float(d.yaw)), 0.0, -sin(float(d.yaw)))
		var hw: float = float(d.width) * 0.5
		var a: Vector3 = pos - along * hw
		var c: Vector3 = pos + along * hw
		var col := "#ff9a3c" if String(d.kind) == "door" else "#7fb2ff"
		s.append('<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="%s"/>' % [a.x, a.z, c.x, c.z, col])
		s.append('<text x="%.2f" y="%.2f" font-size="%.2f" fill="%s">%s</text>' % [pos.x + fs * 0.3, pos.z - fs * 0.3, fs * 0.75, col, _esc(String(d.id))])
	s.append('</g>')
	# Leck-Wege
	s.append('<g fill="none" stroke="#ff4d4d" stroke-width="2.5" stroke-linejoin="round" vector-effect="non-scaling-stroke">')
	for z in problems.zones:
		for pt in z.points:
			if pt.reachable and pt.has("path"):
				var coords: Array = []
				for v in pt.path:
					coords.append("%.2f,%.2f" % [v[0], v[2]])
				s.append('<polyline points="%s"/>' % " ".join(coords))
	s.append('</g>')
	# Start
	var st: Vector3 = ctx.start
	s.append('<circle cx="%.2f" cy="%.2f" r="%.2f" fill="#3da5ff" stroke="#ffffff" stroke-width="1.5" vector-effect="non-scaling-stroke"/>' % [st.x, st.z, fs * 0.55])
	s.append('<text x="%.2f" y="%.2f" font-size="%.2f" fill="#3da5ff">START (%.1f, %.1f, %.1f)</text>' % [st.x + fs * 0.8, st.z + fs * 0.35, fs * 0.85, st.x, st.y, st.z])
	# Sperrpunkte
	for z in problems.zones:
		for pt in z.points:
			var p: Array = pt.p
			var col := "#ff4d4d" if pt.reachable else "#4fd27a"
			s.append('<circle cx="%.2f" cy="%.2f" r="%.2f" fill="%s" stroke="#000000" stroke-width="1" vector-effect="non-scaling-stroke"/>' % [p[0], p[2], fs * 0.5, col])
			var label := "%s (%.1f, %.1f, %.1f)%s" % [z.name, p[0], p[1], p[2], "  LECK" if pt.reachable else ""]
			s.append('<text x="%.2f" y="%.2f" font-size="%.2f" fill="%s">%s</text>' % [p[0] + fs * 0.75, p[2] - fs * 0.4, fs * 0.8, col, _esc(label)])
	# Rasterbeschriftung
	s.append('<g font-size="%.2f" fill="#93a3b5">' % (fs * 0.75))
	gx = ceil(minx / step) * step
	while gx <= minx + w:
		s.append('<text x="%.2f" y="%.2f">%.0f</text>' % [gx + fs * 0.15, minz + fs * 0.9, gx])
		gx += step
	gz = ceil(minz / step) * step
	while gz <= minz + h:
		s.append('<text x="%.2f" y="%.2f">%.0f</text>' % [minx + fs * 0.15, gz - fs * 0.15, gz])
		gz += step
	s.append('</g>')
	# Legende
	var lx := minx + fs * 0.5
	var ly := minz + h - fs * 0.5
	var legend := "Grundriss %s · Gitter %.0f m · Punkt = [x, y, z] · rot = erreichbar (LECK) · grün = gesperrt · orange = Tor · blau = Hebel-Tor · grau = Wand/Kollision" % [area, step]
	s.append('<text x="%.2f" y="%.2f" font-size="%.2f" fill="#c8d2dd">%s</text>' % [lx + fs * 0.2, ly - fs * 0.4, fs * 0.72, _esc(legend)])
	s.append('</svg>')
	return "\n".join(s)


func _fill_tri(grid: PackedByteArray, nx: int, nz: int, minx: float, minz: float, cell: float, a: Vector3, b: Vector3, c: Vector3):
	var az := a.z
	var bz := b.z
	var cz := c.z
	var zlo := minf(az, minf(bz, cz))
	var zhi := maxf(az, maxf(bz, cz))
	var iz0 := maxi(0, int(floor((zlo - minz) / cell)))
	var iz1 := mini(nz - 1, int(floor((zhi - minz) / cell)))
	for iz in range(iz0, iz1 + 1):
		var zc: float = minz + (iz + 0.5) * cell
		var xs: Array = []
		for e in [[a, b], [b, c], [c, a]]:
			var p0: Vector3 = e[0]
			var p1: Vector3 = e[1]
			if (p0.z <= zc and p1.z > zc) or (p1.z <= zc and p0.z > zc):
				var t: float = (zc - p0.z) / (p1.z - p0.z)
				xs.append(p0.x + (p1.x - p0.x) * t)
		if xs.size() < 2:
			continue
		var x0: float = minf(xs[0], xs[1])
		var x1: float = maxf(xs[0], xs[1])
		var ix0 := maxi(0, int(ceil((x0 - minx) / cell - 0.5)))
		var ix1 := mini(nx - 1, int(floor((x1 - minx) / cell - 0.5)))
		for ix in range(ix0, ix1 + 1):
			grid[iz * nx + ix] = 1


# ---------------------------------------------------------------- Helfer

func _dist_xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _path_len(path: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	return total


func _v3(a) -> Vector3:
	if a is Vector3:
		return a
	if a is Array and a.size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return Vector3.ZERO


func _arr3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]


func _fmt(v: Vector3) -> String:
	return "(%.1f, %.1f, %.1f)" % [v.x, v.y, v.z]


func _esc(t: String) -> String:
	return t.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
