class_name BloodArc

# Kurzer Blutschweif entlang der Schwungbahn der Waffe (Elden-Ring-Effekt).
# Ein horizontaler Bogen vor der Figur, der sofort erscheint und schnell ausblendet.

const SEGS: = 22
const LIFE: = 0.2
const COL: = Color(0.36, 0.025, 0.025)

# Stufe aus den Einstellungen: 0 = wenig, 1 = mittel, 2 = viel
static func _level() -> int:
	return clampi(int(G.cfg.get("blood", 1)), 0, 2)

static func _tex(n: String) -> Texture2D:
	var t = Lib.tex(n)
	if t == null:
		t = Lib.tex("soft.png")
	return t

# parent: meist G.main.fx_root. center: Punkt auf Hoehe des Schlags (z. B. Brust/Klinge).
# dir: flache Schlagrichtung. right: ungefaehre Querrichtung (wird auf dir senkrecht gebracht).
static func slash(parent: Node3D, center: Vector3, dir: Vector3, right: Vector3, radius: float = 1.2, arc_deg: float = 110.0) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var lv: int = _level()
	if lv <= 0:
		return
	var f = Vector3(dir.x, 0.0, dir.z)
	if f.length() < 0.02:
		return
	f = f.normalized()
	# Querrichtung senkrecht zur Schlagrichtung
	var s = Vector3(right.x, 0.0, right.z)
	s = s - f * s.dot(f)
	if s.length() < 0.05:
		s = Vector3.UP.cross(f)
	if s.length() < 0.05:
		s = Vector3.RIGHT
	s = s.normalized()

	var r: float = maxf(radius, 0.3) * (1.1 if lv >= 2 else 1.0)
	var arc: float = deg_to_rad(clampf(arc_deg, 20.0, 220.0))
	var thick: float = r * (0.42 if lv >= 2 else 0.32)
	var r_in: float = r * 0.82
	var alpha: float = 0.95 if lv >= 2 else 0.85

	# Drei Reihen: innen (weich), Mitte (dicht), aussen (auslaufend)
	var rows: Array = []
	for row in 3:
		var pts := PackedVector3Array()
		for i in range(SEGS + 1):
			var t: float = float(i) / float(SEGS)
			var a: float = lerpf(-arc * 0.5, arc * 0.5, t)
			var k: float = pow(sin(t * PI), 0.65)
			var rr: float = r_in + thick * k * [0.0, 0.55, 1.0][row]
			var p: Vector3 = f * (cos(a) * rr) + s * (sin(a) * rr)
			pts.append(p)
		rows.append(pts)

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var row_alpha: Array = [0.12, 1.0, 0.0]
	var row_v: Array = [0.0, 0.5, 1.0]
	for row in 3:
		var pts: PackedVector3Array = rows[row]
		for i in range(SEGS + 1):
			var t: float = float(i) / float(SEGS)
			var edge: float = pow(sin(t * PI), 0.5)
			verts.append(pts[i])
			normals.append(Vector3.UP)
			uvs.append(Vector2(t * (6.0 if lv >= 2 else 4.0), row_v[row]))
			cols.append(Color(1, 1, 1, row_alpha[row] * edge))
	for row in 2:
		for i in SEGS:
			var a0: int = row * (SEGS + 1) + i
			var a1: int = a0 + 1
			var b0: int = a0 + (SEGS + 1)
			var b1: int = b0 + 1
			idx.append(a0)
			idx.append(a1)
			idx.append(b0)
			idx.append(a1)
			idx.append(b1)
			idx.append(b0)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.albedo_texture = _tex("blood_spray.png")
	mat.albedo_color = Color(COL.r, COL.g, COL.b, alpha)
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.disable_fog = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = center
	mi.scale = Vector3.ONE * 0.86

	var life: float = LIFE * (1.15 if lv >= 2 else 1.0)
	var tw = mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.06, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)
