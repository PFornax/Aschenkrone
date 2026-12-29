extends Node
# Ansichtsmodi (Drahtgitter, Schattiert, Material, wie im Spiel), Raster und Hitboxen.

var world: World
var view_root: Node		# Knoten, unter dem die Editor-Hilfen hängen
var mode := 4
var game_env: Environment
var gfx: Node
var studio_env: Environment
var studio_light: DirectionalLight3D
var wire_mat: ShaderMaterial
var clay_mat: StandardMaterial3D
var grid: MeshInstance3D
var lines: MeshInstance3D
var line_mat: StandardMaterial3D
var hidden: Array = []
var swapped: Array = []


func _ready():
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, wireframe, cull_disabled;\nvoid fragment(){ ALBEDO = vec3(0.36, 0.45, 0.6); }"
	wire_mat = ShaderMaterial.new()
	wire_mat.shader = sh
	clay_mat = StandardMaterial3D.new()
	clay_mat.albedo_color = Color(0.62, 0.62, 0.65)
	clay_mat.roughness = 0.85
	clay_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	line_mat = StandardMaterial3D.new()
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.vertex_color_use_as_albedo = true
	line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_mat.disable_fog = true


func setup(w: World, root: Node) -> void:
	world = w
	view_root = root
	hidden.clear()
	swapped.clear()
	gfx = null
	var we: WorldEnvironment = w.get_node("WorldEnvironment")
	game_env = we.environment
	studio_light = DirectionalLight3D.new()
	studio_light.rotation = Vector3(-0.85, 0.6, 0)
	studio_light.light_energy = 1.1
	studio_light.visible = false
	root.add_child(studio_light)
	grid = MeshInstance3D.new()
	grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grid.layers = 1
	root.add_child(grid)
	lines = MeshInstance3D.new()
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lines)


func _studio(bg: Color, ambient: float) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = bg
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.82, 0.87)
	e.ambient_light_energy = ambient
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return e


# Alles vorher Geänderte zurück, dann den Modus neu aufbauen
func restore() -> void:
	for s in swapped:
		if is_instance_valid(s[0]):
			s[0].material_override = s[1]
			s[0].material_overlay = s[2]
	swapped.clear()
	for n in hidden:
		if is_instance_valid(n):
			n.visible = true
	hidden.clear()


func _hide(n: Node3D) -> void:
	if n.visible:
		n.visible = false
		hidden.append(n)


func apply(m: int) -> void:
	if world == null:
		return
	restore()
	mode = m
	var we: WorldEnvironment = world.get_node("WorldEnvironment")
	studio_light.visible = m == 2 or m == 3
	if m == 4:
		we.environment = game_env
		if gfx == null or not is_instance_valid(gfx):
			gfx = Gfx.new(world)
		if gfx.get_parent() == null:
			world.add_child(gfx)
		return
	if gfx != null and is_instance_valid(gfx) and gfx.get_parent() != null:
		gfx.get_parent().remove_child(gfx)
	match m:
		1: we.environment = _studio(Color("1b1d22"), 1.0)
		2: we.environment = _studio(Color("3a3d44"), 0.55)
		3: we.environment = _studio(Color("4a505a"), 0.8)
	for n in world.find_children("*", "Node3D", true, false):
		if n == studio_light or n == grid or n == lines:
			continue
		if n is FogVolume or n is CPUParticles3D or n is GPUParticles3D or n is Light3D or n is Decal or n is Sprite3D:
			_hide(n)
		elif (n is MeshInstance3D or n is MultiMeshInstance3D) and not n.has_meta("volume") and (m == 1 or m == 2):
			swapped.append([n, n.material_override, n.material_overlay])
			n.material_override = wire_mat if m == 1 else clay_mat
			n.material_overlay = null


func rebuild_grid(on: bool, step: float, center: Vector3, y: float) -> void:
	grid.visible = on
	if not on:
		return
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES, line_mat)
	var n := 50
	var half := n * step
	for i in range(-n, n + 1):
		var t := i * step
		var strong := i % 10 == 0
		var col := Color(1, 1, 1, 0.22 if strong else 0.09)
		for axis in 2:
			var a := Vector3(t, 0, -half) if axis == 0 else Vector3(-half, 0, t)
			var b := Vector3(t, 0, half) if axis == 0 else Vector3(half, 0, t)
			im.surface_set_color(col)
			im.surface_add_vertex(a)
			im.surface_set_color(col)
			im.surface_add_vertex(b)
	im.surface_end()
	grid.mesh = im
	var s := step * 10.0
	grid.position = Vector3(snappedf(center.x, s), y + 0.012, snappedf(center.z, s))


# segments: [[a, b, Farbe], ...]
func set_lines(segments: Array) -> void:
	if segments.is_empty():
		lines.mesh = null
		return
	var mat := line_mat.duplicate()
	mat.no_depth_test = false
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for s in segments:
		im.surface_set_color(s[2])
		im.surface_add_vertex(s[0])
		im.surface_set_color(s[2])
		im.surface_add_vertex(s[1])
	im.surface_end()
	lines.mesh = im


static func box_lines(out: Array, xf: Transform3D, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var p: Array = []
	for i in 8:
		p.append(xf * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	for e in [[0, 1], [1, 3], [3, 2], [2, 0], [4, 5], [5, 7], [7, 6], [6, 4], [0, 4], [1, 5], [2, 6], [3, 7]]:
		out.append([p[e[0]], p[e[1]], col])


static func cylinder_lines(out: Array, xf: Transform3D, r: float, h: float, col: Color) -> void:
	var prev_t := Vector3.ZERO
	var prev_b := Vector3.ZERO
	for i in 17:
		var a := i * TAU / 16.0
		var t := xf * Vector3(cos(a) * r, h * 0.5, sin(a) * r)
		var b := xf * Vector3(cos(a) * r, -h * 0.5, sin(a) * r)
		if i > 0:
			out.append([prev_t, t, col])
			out.append([prev_b, b, col])
			if i % 4 == 0:
				out.append([t, b, col])
		prev_t = t
		prev_b = b


static func shape_lines(out: Array, cs: CollisionShape3D, col: Color) -> void:
	var sh := cs.shape
	var xf := cs.global_transform
	if sh is BoxShape3D:
		box_lines(out, xf, sh.size, col)
	elif sh is CylinderShape3D or sh is CapsuleShape3D:
		cylinder_lines(out, xf, sh.radius, sh.height, col)
	elif sh is SphereShape3D:
		cylinder_lines(out, xf, sh.radius, sh.radius * 1.4, col)
	elif sh is ConcavePolygonShape3D:
		var f: PackedVector3Array = sh.get_faces()
		for i in range(0, mini(f.size(), 3000), 3):
			out.append([xf * f[i], xf * f[i + 1], col])
			out.append([xf * f[i + 1], xf * f[i + 2], col])
			out.append([xf * f[i + 2], xf * f[i], col])
