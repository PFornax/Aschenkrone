class_name Testland
# Testgegend „Grünland“ (nur zum Ausprobieren, nicht Teil der Geschichte). Das ganze Gelände besteht
# aus einem einzigen Modell, assets/models/felsen: riesig gezogen ist seine Graskuppe die Wiese,
# gekippt ist es ein Aufgang, schmal gezogen eine Brücke. Es gibt keine eigene Bodenfläche.
# Erreichbar über das Entwicklermenü oder den Level-Editor.

const FELS: = "res://assets/models/felsen/felsen.gltf"
const KIRCHE: = "res://assets/kirche/Duesterkirche_26663.glb"
const MITTE: = Vector3(0.5, 1.3, 1.1)      # Mitte der Graskuppe im Felsmodell
const TIEFE: = -26.0        # darunter ist man abgestürzt

# [Ort der Wiesenmitte, Drehung, Streckung, Kippung, Richtung die ansteigt (0 = +x, 90 = +z)], Winkel in Grad.
# Die offene, flache Seite des Felsens zeigt gedreht nach +x; dort kommen die Aufgänge an.
const LAGEN: = [
	[Vector3(0.0, 46.0, -150.0), -90.0, Vector3(7.0, 7.0, 7.0), 0.0, 0.0],	# Anhöhe am Start
	[Vector3(10.0, 12.0, 0.0), -175.0, Vector3(21.0, 8.0, 21.0), 0.0, 0.0],	# große Wiese
	[Vector3(-169.2, 0.0, 12.4), 32.0, Vector3(17.0, 9.0, 17.0), 0.0, 0.0],	# Senke im Westen
	[Vector3(98.0, 32.0, 140.0), 150.0, Vector3(20.0, 6.0, 20.0), 0.7, -60.0],	# Kirchterrasse
	[Vector3(-100.0, 44.0, 182.0), 100.0, Vector3(17.0, 10.0, 16.0), 0.0, 0.0],	# Hochwiese
	[Vector3(0.0, 74.0, 268.0), 150.0, Vector3(12.0, 11.0, 12.0), 0.0, 0.0],	# Gipfel
	[Vector3(6.3, 25.7, -61.8), 90.0, Vector3(18.1, 8.0, 10.0), 17.6, -92.0],	# Abstieg vom Start zur Wiese
	[Vector3(-104.3, 5.6, -11.8), -10.1, Vector3(16.9, 8.0, 9.0), 6.9, 8.1],	# Weg hinab in die Senke
	[Vector3(37.7, 20.1, 46.3), -100.8, Vector3(16.2, 8.0, 10.0), 11.4, 98.5],	# Aufgang zur Kirche
	[Vector3(-141.3, 19.7, 61.3), -80.4, Vector3(23.3, 9.0, 11.0), 19.6, 78.6],	# langer Aufgang zur Hochwiese
	[Vector3(-74.6, 56.1, 215.6), -48.6, Vector3(14.4, 9.0, 10.0), 19.6, 46.0],	# Aufgang zum Gipfel
	[Vector3(-0.3, 36.7, 143.1), -170.8, Vector3(21.5, 7.0, 6.5), 5.2, 169.7],	# Felsbrücke zwischen Kirche und Hochwiese
	[Vector3(0.0, 34.0, -150.0), 110.0, Vector3(7.0, 9.0, 8.0), 0.0, 0.0],	# Sockel
	[Vector3(98.0, 24.0, 140.0), -30.0, Vector3(17.0, 9.0, 17.0), 0.0, 0.0],	# Sockel
	[Vector3(-100.0, 28.0, 182.0), -80.0, Vector3(14.0, 10.0, 16.0), 0.0, 0.0],	# Sockel
	[Vector3(0.0, 58.0, 268.0), -30.0, Vector3(11.0, 12.0, 11.0), 0.0, 0.0],	# Sockel
	[Vector3(0.0, 24.0, 268.0), -170.0, Vector3(12.0, 12.0, 13.0), 0.0, 0.0],	# Sockel
	[Vector3(37.7, 4.1, 46.3), 79.2, Vector3(10.0, 9.0, 12.0), 0.0, 0.0],	# Sockel
	[Vector3(-141.3, 5.7, 61.3), 99.6, Vector3(11.0, 9.0, 12.0), 0.0, 0.0],	# Sockel
	[Vector3(-74.6, 40.1, 215.6), 131.4, Vector3(9.0, 10.0, 12.0), 0.0, 0.0],	# Sockel
	[Vector3(-74.6, 12.1, 215.6), 11.4, Vector3(10.0, 9.0, 12.0), 0.0, 0.0],	# Sockel
]
const WIESE: = 1
const SENKE: = 2
const TERRASSE: = 3
const HOCH: = 4
const GIPFEL: = 5
const KIRCHPLATZ: = Vector3(-1.9, 1.3, 0.7)   # ebenste Stelle der Kuppe

# Einzelne Brocken als Deckung: [Fels, x, z auf dessen Kuppe, Größe]. Die Wiesen bleiben sonst frei.
const BROCKEN: = [[1, 2.6, 0.7, 1.5], [1, 2.75, 0.95, 0.8], [1, -2.2, 2.0, 1.9], [2, -0.6, 0.9, 1.6], [2, -0.45, 1.15, 0.8], [3, 2.0, 2.2, 1.7], [3, 2.15, 2.4, 0.9],
	[4, -1.4, 1.6, 1.8], [4, -1.2, 1.85, 0.9], [4, 1.9, 0.9, 1.3], [5, -1.5, 1.5, 1.2]]

# [Art, Fels, x, z auf dessen Kuppe]
const GEGNER: = [
	["hollow", 6, 0.6, 1.0],
	["dog", 1, 1.6, 1.3], ["dog", 1, 1.75, 1.0], ["hollow", 1, -1.6, 1.7], ["hollow", 1, -1.75, 2.0], ["spear", 1, -1.3, 2.1], ["knight", 1, -0.4, 0.9],
	["archer", 8, 2.6, 1.0], ["spear", 8, 1.4, 0.9],
	["penitent", 3, 1.6, 1.1], ["penitent", 3, 1.75, 1.4], ["hollow", 3, 0.6, 2.1], ["knight", 3, -0.55, 0.9],
	["dog", 2, 1.4, 2.0], ["dog", 2, 1.2, 1.75], ["dog", 2, 1.65, 1.75], ["brute", 2, -0.9, 1.4],
	["archer", 9, 1.6, 1.1], ["assassin", 9, 0.3, 1.0],
	["spear", 11, 0.2, 1.1], ["archer", 11, -1.6, 1.1],
	["cultist", 4, -0.7, 1.3], ["cultist", 4, -0.8, 1.7], ["knight", 4, 1.1, 1.7],
	["spear", 10, 1.0, 1.0],
	["gargoyle", 5, 0.0, 1.3], ["brute", 5, -0.9, 1.9]]

const ZELLE: = 0.7           # Raster der Oberfläche in Metern
const X0: = -264.0
const Z0: = -190.0
const NX: = 665
const NZ: = 755

static var _h: = PackedFloat32Array()   # höchste Oberfläche je Zelle
static var _wer: = PackedInt32Array()   # Fels * 4096 + Dreieck


static func lage(i: int) -> Transform3D:
	var e: Array = LAGEN[i]
	var r: = deg_to_rad(e[4])
	var b: = Basis(Vector3(-sin(r), 0, cos(r)), deg_to_rad(e[3])) * Basis(Vector3.UP, deg_to_rad(e[1])) * Basis.from_scale(e[2])
	return Transform3D(b, e[0] - b * MITTE)


# Weltort über einer Stelle der Graskuppe, auf der Oberfläche
static func ort(i: int, x: float, z: float) -> Vector3:
	var p: = lage(i) * Vector3(x, 1.3, z)
	p.y = hoehe(p.x, p.z)
	return p


static func build(w: World):
	w.environment({"top": Color(0.2, 0.3, 0.5), "hor": Color(0.82, 0.74, 0.55), "bottom": Color(0.62, 0.61, 0.54), "amb": Color(0.62, 0.65, 0.68), "amb_e": 0.8, "sat": 0.98,
		"sun": Color(1.0, 0.86, 0.62), "sun_e": 1.6, "sun_rot": Vector3(-0.52, -2.25, 0), "fog": Color(0.58, 0.58, 0.52), "fog_d": 0.0026, "fog_sky": 0.15, "vol_d": 0.004})
	w.kill_y = TIEFE
	w.step_sound = "footstep_grass"
	w.shadow_reach = 2.2
	w.nav_slope = 36.0
	w.nav_climb = 0.25   # Felskanten sind keine Treppenstufen
	var netz: = _netz()
	var lagen: Array[Transform3D] = []
	for i in LAGEN.size():
		lagen.append(lage(i))
	_raster(netz, lagen)
	var r: = RandomNumberGenerator.new()
	r.seed = 26663
	for b in BROCKEN:
		var s: float = b[3]
		var dreh: = Basis(Vector3.UP, r.randf_range(0, TAU)) * Basis(Vector3.RIGHT, r.randf_range(-0.3, 0.3))
		lagen.append(Transform3D(dreh.scaled(Vector3(s, s * r.randf_range(0.9, 1.4), s)), ort(b[0], b[1], b[2]) + Vector3(0, 0.6 * s, 0)))
	_felsen(w, netz, lagen, true)
	_felsen(w, netz, _ferne(r), false)
	_kirche(w)
	_gras(w, netz)
	# Dunst in der Tiefe: die Felsen versinken darin, ein Boden darunter ist nicht nötig
	w.env.fog_height = -4.0
	w.env.fog_height_density = 0.07

	w.spawn("x_beginn", ort(0, 1.6, 0.9) + Vector3(0, 0.2, 0), 0.0)
	w.bonfire("x_start", ort(0, 1.2, 1.9), "Testwiese")
	w.bonfire("x_kirche", ort(TERRASSE, 0.6, 0.7), "Vor der Wiesenkirche")
	w.bonfire("x_hoch", ort(HOCH, 2.4, 1.5), "Über der Klippe")
	for g in GEGNER:
		w.enemy(g[0], ort(g[1], g[2], g[3]) + Vector3(0, 0.3, 0), PI)


# ---------------------------------------------------------------- Felsen

static func _netz() -> Mesh:
	var quelle: = Lib.model(FELS)
	var netz: Mesh = quelle.find_children("*", "MeshInstance3D", true, false)[0].mesh
	quelle.free()
	return netz


static func _felsen(w: World, netz: Mesh, lagen: Array[Transform3D], fest: bool):
	var flaechen: = netz.get_faces()
	# "dynamic": nicht zusammenfassen (so wählt Godot die Detailstufe je Fels) und keine zweite Kamerawand
	var halter: = Node3D.new()
	halter.name = "felsen" if fest else "felsen_ferne"
	halter.set_meta("dynamic", true)
	w.deco.add_child(halter)
	var sb: = StaticBody3D.new()
	w.nav.add_child(sb)
	# Grasboden im Ton der Halme
	var stoff: ShaderMaterial = netz.surface_get_material(0).duplicate()
	stoff.set_shader_parameter("gras_ton", Vector3(0.55, 0.95, 0.42))
	for tf in lagen:
		var mi: = MeshInstance3D.new()
		mi.mesh = netz
		mi.material_override = stoff
		mi.transform = tf
		mi.lod_bias = 4.0
		halter.add_child(mi)
		if not fest:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		# Kollision fertig verrechnet: ungleich gestreckte Formen mag die Physik nicht
		var cs: = CollisionShape3D.new()
		var sh: = ConcavePolygonShape3D.new()
		sh.set_faces(tf * flaechen)
		cs.shape = sh
		sb.add_child(cs)


# Unerreichbare Tafelberge am Horizont, aus demselben Fels
static func _ferne(r: RandomNumberGenerator) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in 15:
		var a: = i * TAU / 15.0 + r.randf_range(-0.12, 0.12)
		var d: = r.randf_range(400.0, 620.0)
		var s: = r.randf_range(16.0, 38.0)
		# Die Unterseite (-3.13 im Modell) liegt so tief im Dunst, dass keiner schwebt
		var oben: = r.randf_range(15.0, 95.0)
		var hoch: = (oben + 280.0) / 5.42
		var b: = Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s, hoch, s))
		out.append(Transform3D(b, Vector3(-20 + sin(a) * d, oben - 2.29 * hoch, 70 + cos(a) * d)))
	return out


# Höchste Oberfläche aller großen Felsen in ein Raster schreiben (für Gras und Gegner)
static func _raster(netz: Mesh, lagen: Array[Transform3D]):
	_h.resize(NX * NZ)
	_h.fill(-1000.0)
	_wer.resize(NX * NZ)
	_wer.fill(-1)
	var a: = netz.surface_get_arrays(0)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for f in lagen.size():
		var v: PackedVector3Array = lagen[f] * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		for t in range(0, idx.size(), 3):
			var p: = v[idx[t]]
			var q: = v[idx[t + 1]]
			var s: = v[idx[t + 2]]
			var n: = (s - p).cross(q - p)   # Godot: Vorderseite im Uhrzeigersinn
			if n.y <= 0.0001:
				continue
			var gx: = -n.x / n.y
			var gz: = -n.z / n.y
			var j0: = maxi(ceili((minf(p.z, minf(q.z, s.z)) - Z0) / ZELLE), 0)
			var j1: = mini(floori((maxf(p.z, maxf(q.z, s.z)) - Z0) / ZELLE), NZ - 1)
			for j in range(j0, j1 + 1):
				var z: = Z0 + j * ZELLE
				var l: = 1e9
				var m: = -1e9
				for k in 3:
					var c: = p if k == 0 else (q if k == 1 else s)
					var d: = q if k == 0 else (s if k == 1 else p)
					if (c.z <= z) != (d.z <= z):
						var x: = c.x + (z - c.z) / (d.z - c.z) * (d.x - c.x)
						l = minf(l, x)
						m = maxf(m, x)
				var zeile: = j * NX
				for i in range(maxi(ceili((l - X0) / ZELLE), 0), mini(floori((m - X0) / ZELLE), NX - 1) + 1):
					var y: = p.y + gx * (X0 + i * ZELLE - p.x) + gz * (z - p.z)
					if y > _h[zeile + i]:
						_h[zeile + i] = y
						_wer[zeile + i] = f * 4096 + t / 3


static func hoehe(x: float, z: float) -> float:
	var i: = clampi(roundi((x - X0) / ZELLE), 0, NX - 1)
	var j: = clampi(roundi((z - Z0) / ZELLE), 0, NZ - 1)
	return _h[j * NX + i]


# ---------------------------------------------------------------- Kirche

# Portal zur offenen Seite der Terrasse
static func _kirche_lage() -> Transform3D:
	var o: = ort(TERRASSE, KIRCHPLATZ.x, KIRCHPLATZ.z)
	var b: = Basis(Vector3.UP, deg_to_rad(LAGEN[TERRASSE][1] + 90.0))
	# Boden knapp über die höchste Stelle darunter; das Fundament reicht 7 m tief
	for x in range(-16, 17, 2):
		for z in range(-16, 19, 2):
			var p: = o + b * Vector3(x, 0, z)
			o.y = maxf(o.y, hoehe(p.x, p.z))
	return Transform3D(b, o + Vector3(0, 0.05, 0))


static func _kirche(w: World):
	var t: = _kirche_lage()
	w.kulisse(KIRCHE, t)
	w.glow(t * Vector3(0, 3.6, -9), Color(1.0, 0.66, 0.34), 2.4, 14.0)
	for z in [7.5, -3.0]:
		w.glow(t * Vector3(0, 10.4, z), Color(1.0, 0.62, 0.32), 4.0, 22.0)


# ---------------------------------------------------------------- Gras

static func _gras(w: World, netz: Mesh):
	var a: = netz.surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var maske: Image = load("res://assets/models/felsen/felsen_gras_maske.png").get_image()
	if maske.is_compressed():
		maske.decompress()
	var mb: = maske.get_width() - 1
	var zurueck: Array[Transform3D] = []
	for i in LAGEN.size():
		zurueck.append(lage(i).affine_inverse())
	var kirche: = _kirche_lage().affine_inverse()
	var r: = RandomNumberGenerator.new()
	r.seed = 4711
	# Grundbestand bis in die Ferne, dazwischen dichter Bewuchs nur in der Nähe
	var dicht: int = [1, 3, 5][Gfx.v("g_plants")]
	var fern: = {}
	var nah: = {}
	for j in range(1, NZ - 1):
		for i in range(1, NX - 1):
			var c: = j * NX + i
			if _wer[c] < 0:
				continue
			# Gefälle aus den Nachbarn, an Kanten und Wänden kein Gras
			var gx: = (_h[c + 1] - _h[c - 1]) / (2.0 * ZELLE)
			var gz: = (_h[c + NX] - _h[c - NX]) / (2.0 * ZELLE)
			if gx * gx + gz * gz > 0.6:
				continue
			var p: = Vector3(X0 + i * ZELLE, _h[c], Z0 + j * ZELLE)
			var f: = _wer[c] >> 12
			var t: = (_wer[c] & 4095) * 3
			var q: = Geometry3D.get_triangle_barycentric_coords(zurueck[f] * p, v[idx[t]], v[idx[t + 1]], v[idx[t + 2]])
			var u: = uv[idx[t]] * q.x + uv[idx[t + 1]] * q.y + uv[idx[t + 2]] * q.z
			if maske.get_pixel(int(fposmod(u.x, 1.0) * mb), int(fposmod(u.y, 1.0) * mb)).r < 0.45:
				continue
			var k: = (kirche * p).abs()
			if k.x < 16.6 and k.z < 17.6:
				continue
			for g in 2 + dicht:
				var dx: = r.randf_range(-0.5, 0.5) * ZELLE
				var dz: = r.randf_range(-0.5, 0.5) * ZELLE
				var zahl: = r.randi() % 100
				var sorte: = 0 if zahl < 45 else 1
				if g == 0 and zahl > 95:
					sorte = 2 + zahl % 3
				var ziel: = fern if g < 2 else nah
				var key: = Vector3i(sorte, int(floor(p.x / 20.0)), int(floor(p.z / 20.0)))
				if not ziel.has(key):
					ziel[key] = []
				var s: = r.randf_range(0.8, 1.25)
				var b: = Basis(Vector3.UP, r.randf_range(0, TAU)).scaled(Vector3(s * 1.4, s * r.randf_range(0.75, 1.2), s * 1.4))
				ziel[key].append(Transform3D(b, p + Vector3(dx, gx * dx + gz * dz - 0.05, dz)))
	const SORTEN: = ["v_wald_gras1", "v_wald_gras2", "v_hub_gras1", "v_hub_blume1", "v_hub_blume2"]
	for key in fern:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), fern[key], 85.0)
	for key in nah:
		Flora.multi(w, Flora.mesh(SORTEN[key.x]), nah[key], 24.0)
