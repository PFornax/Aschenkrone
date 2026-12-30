extends RefCounted
# Das bearbeitete Gebiet als Daten: ein Datensatz je Objekt, dazu Gruppen, Stimmung,
# Cutscenes und spielweite Angaben. Die 3D-Szene wird daraus abgeleitet.
# Rückgängig/Wiederholen speichert die betroffenen Datensätze vorher und nachher.
#
# Datensatz: {id, kind: "obj"|"add"|"ent", type, p, r, s, props, mat, hit, deleted,
#             scene, child, shape, collision, name, custom}

signal changed(ids: Array, meta: bool)

const LevelEdits = preload("res://scripts/world/level_edits.gd")

var area := ""
var recs: Dictionary = {}
var base: Dictionary = {}
var groups: Array = []
var env: Dictionary = {}
var cutscenes: Dictionary = {}
var game: Dictionary = {}

var undo_stack: Array = []
var redo_stack: Array = []
var revision := 0
var saved_revision := 0
var _serial := 0
var id_tag := ""		# Koop: macht neue Kennungen je Person eindeutig


func new_id(prefix: String) -> String:
	_serial += 1
	return "%s%d_%d%s" % [prefix, int(Time.get_unix_time_from_system()) % 10000000, _serial, id_tag]


static func record(id: String, kind: String, type: String, p := Vector3.ZERO, r := Vector3.ZERO, s := Vector3.ONE) -> Dictionary:
	return {"id": id, "kind": kind, "type": type, "p": p, "r": r, "s": s, "props": {}, "mat": {}, "hit": {}, "deleted": false}


static func xform(rec: Dictionary) -> Transform3D:
	return Transform3D(Basis.from_euler(rec.r) * Basis.from_scale(rec.s), rec.p)


func dirty() -> bool:
	return revision != saved_revision


func alive(id: String) -> bool:
	return recs.has(id) and not recs[id].deleted


# ---------------------------------------------------------------- Ändern mit Rückgängig

func snapshot(ids: Array) -> Dictionary:
	var out := {}
	for id in ids:
		out[id] = recs[id].duplicate(true) if recs.has(id) else null
	return {"recs": out, "groups": groups.duplicate(true), "env": env.duplicate(true),
		"cutscenes": cutscenes.duplicate(true), "game": game.duplicate(true)}


# before stammt von snapshot(); speichert den Schritt, wenn sich etwas geändert hat
func commit(label: String, before: Dictionary, merge := false) -> void:
	var ids: Array = before.recs.keys()
	var after := snapshot(ids)
	if after == before:
		return
	var now := Time.get_ticks_msec()
	if merge and not undo_stack.is_empty():
		var top: Dictionary = undo_stack.back()
		if top.label == label and top.after.recs.keys() == ids and now - top.time < 1500:
			top.after = after
			top.time = now
			_touch(ids, before, after)
			return
	revision += 1
	undo_stack.append({"label": label, "before": before, "after": after, "time": now, "rev": revision})
	if undo_stack.size() > 200:
		undo_stack.pop_front()
	redo_stack.clear()
	changed.emit(ids, _meta_changed(before, after))


func _touch(ids: Array, before: Dictionary, after: Dictionary) -> void:
	revision += 1
	undo_stack.back().rev = revision
	changed.emit(ids, _meta_changed(before, after))


static func _meta_changed(a: Dictionary, b: Dictionary) -> bool:
	return a.groups != b.groups or a.env != b.env or a.cutscenes != b.cutscenes or a.game != b.game


# action(): verändert recs/groups/env direkt
func edit(label: String, ids: Array, action: Callable, merge := false) -> void:
	var before := snapshot(ids)
	action.call()
	commit(label, before, merge)


func _restore(state: Dictionary) -> void:
	for id in state.recs:
		if state.recs[id] == null:
			recs.erase(id)
		else:
			recs[id] = state.recs[id].duplicate(true)
	groups = state.groups.duplicate(true)
	env = state.env.duplicate(true)
	cutscenes = state.cutscenes.duplicate(true)
	game = state.game.duplicate(true)


func undo() -> String:
	if undo_stack.is_empty():
		return ""
	var step: Dictionary = undo_stack.pop_back()
	_restore(step.before)
	redo_stack.append(step)
	revision += 1
	changed.emit(step.before.recs.keys(), _meta_changed(step.before, step.after))
	return step.label


func redo() -> String:
	if redo_stack.is_empty():
		return ""
	var step: Dictionary = redo_stack.pop_back()
	_restore(step.after)
	undo_stack.append(step)
	revision += 1
	changed.emit(step.after.recs.keys(), _meta_changed(step.before, step.after))
	return step.label


# ---------------------------------------------------------------- Gruppen

func group_of(id: String) -> Dictionary:
	for g in groups:
		if id in g.members:
			return g
	return {}


# ---------------------------------------------------------------- Laden

# Grundzustand aus der erzeugten Welt, danach die gespeicherten Änderungen darüber
# data: Stand eines Koop-Gastgebers statt der eigenen Datei
func load_world(a: String, w: World, data = null) -> void:
	area = a
	recs.clear()
	base.clear()
	undo_stack.clear()
	redo_stack.clear()
	for grp in ["nav", "deco"]:
		for c in w.get_node(grp).get_children():
			if not (c is Node3D) or not c.has_meta("edit_key"):
				continue
			var type := "object"
			if c is Light3D:
				type = "gen_light"
			elif not LevelEdits._has_visual(c):
				if c.find_children("*", "CollisionShape3D", true, false).is_empty():
					continue
				type = "collider"
			var id := String(c.get_meta("edit_key"))
			recs[id] = record(id, "obj", type, c.position, c.rotation, c.scale)
	for key in w.ents:
		var e: Dictionary = w.ents[key]
		var rec := record(key, "ent", e.type, e.p, Vector3(0, e.yaw, 0))
		rec.props = e.props.duplicate(true)
		rec.props.erase("boss")
		if e.type == "boss":
			rec.props["boss"] = e.id
		recs[key] = rec
	for id in recs:
		base[id] = recs[id].duplicate(true)

	var d: Dictionary = data if data is Dictionary else LevelContent.read_json(LevelEdits.edits_path(a))
	env = d.get("env", {}).duplicate(true)
	cutscenes = d.get("cutscenes", {}).duplicate(true)
	game = LevelContent.game_data().duplicate(true)
	groups = []
	for g in d.get("groups", []):
		groups.append({"id": String(g.id), "name": String(g.name), "members": Array(g.members), "origin": LevelContent.v3(g.origin)})
	for key in d.get("removed", []):
		if recs.has(key):
			recs[key].deleted = true
	for key in d.get("moved", {}):
		if recs.has(key):
			var m: Dictionary = d.moved[key]
			for k in ["p", "r", "s"]:
				if m.has(k):
					recs[key][k] = LevelContent.v3(m[k])
	for x in d.get("added", []):
		var id := String(x.get("id", ""))
		if id == "":
			id = new_id("a_")
		var rec := record(id, "add", "object", LevelContent.v3(x.get("p")), LevelContent.v3(x.get("r")), LevelContent.v3(x.get("s"), Vector3.ONE))
		for k in ["scene", "child", "shape", "collision", "name", "source", "phase"]:
			rec[k] = String(x.get(k, ""))
		rec.hit = x.get("hitbox", {})
		if x.get("mesh", {}) is Dictionary and not (x.get("mesh", {}) as Dictionary).is_empty():
			rec["mesh"] = x.mesh
		recs[id] = rec
	for key in d.get("mats", {}):
		if recs.has(key):
			recs[key].mat = d.mats[key]
	for key in d.get("hitbox", {}):
		if recs.has(key):
			recs[key].hit = d.hitbox[key]
	for key in d.get("overrides", {}):
		if not recs.has(key):
			continue
		var o: Dictionary = d.overrides[key]
		if o.has("p"):
			recs[key].p = LevelContent.v3(o.p)
		if o.has("r"):
			recs[key].r = LevelContent.v3(o.r)
		for k in o.get("props", {}):
			recs[key].props[k] = o.props[k]
	for key in d.get("removed_entities", []):
		if recs.has(key):
			recs[key].deleted = true
	for x in d.get("entities", []):
		var id := String(x.id)
		var rec := record(id, "ent", String(x.type), LevelContent.v3(x.get("p")), LevelContent.v3(x.get("r")))
		rec.props = x.get("props", {}).duplicate(true)
		rec["custom"] = true
		recs[id] = rec
	revision = 0
	saved_revision = 0


# ---------------------------------------------------------------- Zwischenlagern (Testspiel)

const STASH = ["recs", "base", "groups", "env", "cutscenes", "game", "undo_stack", "redo_stack", "revision", "saved_revision", "_serial"]


func stash() -> Dictionary:
	var out := {}
	for k in STASH:
		var v = get(k)
		out[k] = v.duplicate(true) if v is Array or v is Dictionary else v
	return out


func unstash(d: Dictionary) -> void:
	for k in STASH:
		if d.has(k):
			set(k, d[k])


# ---------------------------------------------------------------- Speichern

func to_data() -> Dictionary:
	var out := {"version": 2, "area": area, "moved": {}, "removed": [], "added": [], "mats": {}, "hitbox": {},
		"overrides": {}, "removed_entities": [], "entities": [], "env": env, "cutscenes": cutscenes, "groups": []}
	for id in recs:
		var n: Dictionary = recs[id]
		var b = base.get(id)
		if n.kind == "add":
			if n.deleted:
				continue
			var x := {"id": id, "p": LevelContent.arr(n.p), "r": LevelContent.arr(n.r), "s": LevelContent.arr(n.s)}
			for k in ["scene", "child", "shape", "collision", "name", "source", "phase"]:
				x[k] = n.get(k, "")
			if not n.hit.is_empty():
				x["hitbox"] = n.hit
			if n.get("mesh", {}) is Dictionary and not (n.get("mesh", {}) as Dictionary).is_empty():
				x["mesh"] = n.mesh
			out.added.append(x)
			if not n.mat.is_empty():
				out.mats[id] = n.mat
		elif n.kind == "obj":
			if n.deleted:
				out.removed.append(id)
				continue
			var m := {}
			if b.p.distance_to(n.p) > 0.001:
				m["p"] = LevelContent.arr(n.p)
			if b.r.distance_to(n.r) > 0.002:
				m["r"] = LevelContent.arr(n.r)
			if b.s.distance_to(n.s) > 0.001:
				m["s"] = LevelContent.arr(n.s)
			if not m.is_empty():
				out.moved[id] = m
			if not n.mat.is_empty():
				out.mats[id] = n.mat
			if not n.hit.is_empty():
				out.hitbox[id] = n.hit
		elif n.get("custom", false):
			if not n.deleted:
				out.entities.append({"id": id, "type": n.type, "p": LevelContent.arr(n.p), "r": LevelContent.arr(n.r), "props": n.props})
		else:
			if n.deleted:
				out.removed_entities.append(id)
				continue
			var o := {}
			if b.p.distance_to(n.p) > 0.001:
				o["p"] = LevelContent.arr(n.p)
			if b.r.distance_to(n.r) > 0.002:
				o["r"] = LevelContent.arr(n.r)
			var props := {}
			for k in n.props:
				if not b.props.has(k) or JSON.stringify(b.props[k]) != JSON.stringify(n.props[k]):
					props[k] = n.props[k]
			if not props.is_empty():
				o["props"] = props
			if not o.is_empty():
				out.overrides[id] = o
	for g in groups:
		var members: Array = g.members.filter(func(m): return alive(m))
		if members.size() > 0:
			out.groups.append({"id": g.id, "name": g.name, "members": members, "origin": LevelContent.arr(g.origin)})
	return out


func save() -> bool:
	if not LevelContent.write_json(LevelEdits.edits_path(area), to_data()):
		return false
	if not game.is_empty() and not LevelContent.save_game_data(game.duplicate(true)):
		return false
	saved_revision = revision
	return true


func change_count() -> int:
	var d := to_data()
	var n := 0
	for k in ["moved", "removed", "added", "mats", "hitbox", "overrides", "removed_entities", "entities"]:
		n += d[k].size()
	return n
