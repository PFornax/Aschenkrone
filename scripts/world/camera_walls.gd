class_name CameraWalls
extends StaticBody3D
# Unsichtbare Wände nur für die Kamera. Viele Bauten haben für die Figuren eine einfachere Kollision
# als im Bild (Dächer, Erker) oder gar keine (Heuhaufen, Wurzeln, Kisten). Damit die Kamera auch
# dort nicht ins Modell gerät, tastet sie hier die sichtbare Form ab. Figuren merken davon nichts.

const LAYER: = 1 << 8
const BLOCKS: = 1 << 9      # Säulen um Feuerschalen: gelten immer, auch dicht neben einem Modell
const MIN_HEIGHT: = 1.6
const MIN_WIDTH: = 0.45       # Stangen und Pfosten dürfen kurz durchs Bild
# Nadelbäume und Büsche: durch Zweige gleitet die Kamera hindurch, der Stamm hat eigene Kollision
const SOFT: = ["tanne", "kiefer", "latsche", "busch", "baum", "tree", "bush", "plant", "farn"]

static var shapes: = {}       # Netz -> Form, gilt für alle Gebiete

# Vor World.optimize() aufrufen, danach sind gleiche Netze zusammengefasst
static func build(w: Node3D):
	var body: = CameraWalls.new()
	body.name = "camera_walls"
	body.collision_layer = LAYER
	body.collision_mask = 0
	w.add_child(body)
	for mi in w.deco.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null or mi.skin != null or mi.mesh is PrimitiveMesh or not _solid(mi):
			continue
		var xf: Transform3D = mi.transform
		var p: Node = mi.get_parent()
		var fixed: = true
		while p != w:
			if p.has_meta("dynamic") or not p.visible:
				fixed = false
			xf = p.transform * xf
			p = p.get_parent()
		var size: Vector3 = (xf * mi.mesh.get_aabb()).size
		if not fixed or size.y < MIN_HEIGHT or minf(size.x, size.z) < MIN_WIDTH:
			continue
		if not shapes.has(mi.mesh):
			shapes[mi.mesh] = mi.mesh.create_trimesh_shape()
		if shapes[mi.mesh] == null:
			continue
		var cs: = CollisionShape3D.new()
		cs.shape = shapes[mi.mesh]
		cs.transform = xf
		body.add_child(cs)
	var posts: = StaticBody3D.new()
	posts.name = "camera_posts"
	posts.collision_layer = BLOCKS
	posts.collision_mask = 0
	w.add_child(posts)
	for b in w.cam_blocks:
		var shape: = CylinderShape3D.new()
		shape.radius = b[1]
		shape.height = b[2]
		var c: = CollisionShape3D.new()
		c.shape = shape
		c.position = b[0] + Vector3(0, b[2] / 2.0, 0)
		posts.add_child(c)
	# Hat die Arena im Bosskampf ein eigenes Aussehen, ist die übrige Welt ausgeblendet
	body.visibility_changed.connect(func(): body.collision_layer = LAYER if body.visible else 0)

static func _solid(mi: MeshInstance3D) -> bool:
	var n: String = (String(mi.name) + " " + mi.mesh.resource_name).to_lower()
	for s in SOFT:
		if n.contains(s):
			return false
	var mat: = mi.get_active_material(0)
	return not (mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
