extends RefCounted
# Gespeicherte Netzdaten für die Flächenbearbeitung im Level-Editor:
#   {"verts": [[x, y, z], ...], "faces": [[i, j, k, (l), ...], ...]}
# Jede Fläche ist ein Vieleck in lokalen Koordinaten des Objekts.


static func v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func _face_key(verts: Array, f: Array) -> String:
	var n := Vector3.ZERO
	var c := Vector3.ZERO
	for i in f.size():
		var a := v3(verts[int(f[i])])
		var b := v3(verts[int(f[(i + 1) % f.size()])])
		n += a.cross(b)
		c += a
	if n.length_squared() < 1e-12:
		return ""
	n = n.normalized()
	var d := n.dot(c / float(f.size()))
	return "%.3f,%.3f,%.3f|%.3f" % [snappedf(n.x, 0.001), snappedf(n.y, 0.001), snappedf(n.z, 0.001), snappedf(d, 0.001)]


# Netz in Vieleck-Flächen umwandeln; benachbarte gleiche Ebenen werden zusammengefasst
# (z. B. die zwei Dreiecke einer Quaderseite werden zu einem Viereck).
static func from_mesh(mesh: Mesh, xf: Transform3D = Transform3D.IDENTITY) -> Dictionary:
	var verts: Array = []
	var lookup := {}
	var tris: Array = []
	if mesh == null:
		return {"verts": verts, "faces": []}
	for s in mesh.get_surface_count():
		var arr = mesh.surface_get_arrays(s)
		if arr == null or arr.size() <= Mesh.ARRAY_VERTEX or arr[Mesh.ARRAY_VERTEX] == null:
			continue
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx = arr[Mesh.ARRAY_INDEX]
		var order: Array = []
		if idx != null and idx.size() > 0:
			for i in idx:
				order.append(int(i))
		else:
			for i in vs.size():
				order.append(i)
		for i in range(0, order.size() - 2, 3):
			var t: Array = []
			for k in 3:
				var p: Vector3 = xf * vs[int(order[i + k])]
				var key := "%.4f,%.4f,%.4f" % [p.x, p.y, p.z]
				if not lookup.has(key):
					lookup[key] = verts.size()
					verts.append([p.x, p.y, p.z])
				t.append(int(lookup[key]))
			if t[0] != t[1] and t[1] != t[2] and t[0] != t[2]:
				tris.append(t)
	return _merge_coplanar(verts, tris)


static func _merge_coplanar(verts: Array, tris: Array) -> Dictionary:
	var keys: Array = []
	var edge_map := {}
	for ti in tris.size():
		var f: Array = tris[ti]
		var k := _face_key(verts, f)
		keys.append(k)
		if k == "":
			continue
		for e in 3:
			var a: int = int(f[e])
			var b: int = int(f[(e + 1) % 3])
			var ek := k + "|%d:%d" % [mini(a, b), maxi(a, b)]
			if not edge_map.has(ek):
				edge_map[ek] = []
			edge_map[ek].append(ti)
	var seen := {}
	var faces: Array = []
	for ti in tris.size():
		if seen.has(ti):
			continue
		var k: String = keys[ti]
		var group: Array = []
		if k == "":
			seen[ti] = true
			faces.append((tris[ti] as Array).duplicate())
			continue
		# Zusammenhang über gemeinsame Kanten sammeln
		var stack: Array = [ti]
		seen[ti] = true
		while not stack.is_empty():
			var cur: int = stack.pop_back()
			group.append(cur)
			var f: Array = tris[cur]
			for e in 3:
				var a: int = int(f[e])
				var b: int = int(f[(e + 1) % 3])
				var ek := k + "|%d:%d" % [mini(a, b), maxi(a, b)]
				for nb in edge_map.get(ek, []):
					if not seen.has(nb):
						seen[nb] = true
						stack.append(nb)
		var loop := _group_loop(verts, tris, group)
		if not loop.is_empty():
			faces.append(loop)
		else:
			for gi in group:
				faces.append((tris[gi] as Array).duplicate())
	return {"verts": verts, "faces": faces}


# Äußere Kante einer Gruppe gleicher Ebenen als geschlossene Runde von Knoten
static func _group_loop(verts: Array, tris: Array, group: Array) -> Array:
	var edges := {}
	for gi in group:
		var f: Array = tris[gi]
		for e in 3:
			var a: int = int(f[e])
			var b: int = int(f[(e + 1) % 3])
			var ek := "%d:%d" % [mini(a, b), maxi(a, b)]
			if not edges.has(ek):
				edges[ek] = []
			edges[ek].append([a, b])
	var next := {}
	var count := 0
	for ek in edges:
		if edges[ek].size() == 1:
			var a: int = edges[ek][0][0]
			var b: int = edges[ek][0][1]
			next[a] = b
			count += 1
	if count < 3 or next.size() != count:
		return []
	var start = next.keys()[0]
	var loop: Array = []
	var cur: int = int(start)
	for i in count:
		if not next.has(cur) or loop.has(cur):
			return []
		loop.append(cur)
		cur = int(next[cur])
	if cur != int(start):
		return []
	return loop


static func face_normal(data: Dictionary, fi: int) -> Vector3:
	var verts: Array = data.get("verts", [])
	var faces: Array = data.get("faces", [])
	if fi < 0 or fi >= faces.size():
		return Vector3.UP
	var f: Array = faces[fi]
	var n := Vector3.ZERO
	for i in f.size():
		var a := v3(verts[int(f[i])])
		var b := v3(verts[int(f[(i + 1) % f.size()])])
		n += a.cross(b)
	if n.length_squared() < 1e-12:
		return Vector3.UP
	return n.normalized()


static func face_center(data: Dictionary, fi: int) -> Vector3:
	var verts: Array = data.get("verts", [])
	var faces: Array = data.get("faces", [])
	if fi < 0 or fi >= faces.size():
		return Vector3.ZERO
	var f: Array = faces[fi]
	var c := Vector3.ZERO
	for vi in f:
		c += v3(verts[int(vi)])
	return c / float(f.size())


# Fläche in die Richtung offset herausziehen; die neue Fläche liegt danach am selben Index
static func extrude(data: Dictionary, fi: int, offset: Vector3) -> Dictionary:
	var verts: Array = data.get("verts", []).duplicate(true)
	var faces: Array = data.get("faces", []).duplicate(true)
	if fi < 0 or fi >= faces.size() or offset.length_squared() < 1e-12:
		return {"verts": verts, "faces": faces}
	var f: Array = faces[fi]
	var top: Array = []
	for vi in f:
		var p := v3(verts[int(vi)]) + offset
		verts.append([p.x, p.y, p.z])
		top.append(verts.size() - 1)
	faces[fi] = top
	for i in f.size():
		var a: int = int(f[i])
		var b: int = int(f[(i + 1) % f.size()])
		var na: int = int(top[i])
		var nb: int = int(top[(i + 1) % f.size()])
		faces.append([a, b, nb, na])
	return {"verts": verts, "faces": faces}


# Gespeicherte Netzdaten als Flächen-Mesh (flache Normalen je Fläche)
static func to_mesh(data: Dictionary) -> ArrayMesh:
	var verts: Array = data.get("verts", [])
	var faces: Array = data.get("faces", [])
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	for fi in faces.size():
		var f: Array = faces[fi]
		if f.size() < 3:
			continue
		var n := face_normal(data, fi)
		var p0 := v3(verts[int(f[0])])
		for k in range(1, f.size() - 1):
			for vi in [f[0], f[k], f[k + 1]]:
				var p := v3(verts[int(vi)])
				out_v.append(p)
				out_n.append(n)
	var am := ArrayMesh.new()
	if out_v.is_empty():
		return am
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out_v
	arrays[Mesh.ARRAY_NORMAL] = out_n
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am
