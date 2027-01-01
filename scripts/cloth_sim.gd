class_name ClothSim
extends Node3D
# Stoffphysik für Umhang und Schöße der Spielerklassen.
# Ein grobes Punktgitter je Stoffteil (Verlet mit festen Abständen) hängt an den Knochen, stößt an
# Kapseln um Rumpf, Arme und Beine und an den Boden. Der Shader legt die glatte Fläche dazwischen,
# die CPU rechnet also nur mit rund 100 Punkten.

const RUNDEN: = 2             # Durchläufe der Abstandsregeln je Takt
const SCHWERE: = 11.0
const DAEMPFUNG: = 0.968
const MITNAHME: = 0.25        # Anteil der Körperbewegung, den der Stoff sofort mitmacht
const SPRUNG: = 1.2           # ab dieser Strecke je Takt gilt es als Versetzen, nicht als Bewegung
const ALLE_KNOCHEN: = ["pelvis", "spine_02", "spine_03", "neck_01", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r",
	"thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]
# [Knochen A, Knochen B, Radius]
const KAPSELN: = {
	"stoff_umhang": [["pelvis", "spine_03", 0.130], ["thigh_l", "calf_l", 0.150], ["thigh_r", "calf_r", 0.150], ["calf_l", "foot_l", 0.105], ["calf_r", "foot_r", 0.105],
		["upperarm_l", "lowerarm_l", 0.075], ["upperarm_r", "lowerarm_r", 0.075]],
	"stoff_schoss": [["thigh_l", "calf_l", 0.105], ["thigh_r", "calf_r", 0.105], ["calf_l", "foot_l", 0.080], ["calf_r", "foot_r", 0.080]],
}
# Wie stark der Stoff in seine Grundform zurückwill (oben, unten): Leder der Schöße steht etwas ab
const FORM: = {"stoff_umhang": [0.0, 0.0], "stoff_schoss": [0.16, 0.012]}
# Knochen je Gitterzeile (die letzte gilt für alle weiteren), an denen Form und Rumpf ausgerichtet sind
const FORMKNOCHEN: = {"stoff_umhang": ["spine_03", "spine_03", "spine_02", "spine_01", "pelvis"], "stoff_schoss": ["pelvis"]}
# Querschnitt des Rumpfs samt Wams und Taschen. Der Umhang fällt frei von den Schultern, der Rumpf
# hält ihn nur dort auf, wo er wirklich im Weg ist.
const RUMPF_BREITE: = [0.180, 0.180, 0.180, 0.190, 0.235, 0.250]    # zur Seite, in gleichen Höhenschritten
const RUMPF_TIEFE: = [0.180, 0.170, 0.135, 0.125, 0.148, 0.160]     # nach hinten
const RUMPF_UNTEN: = 0.86
const RUMPF_SCHRITT: = 0.1
const RUMPF_ZEILEN: = 4       # so viele Zeilen unter dem Halt können den Rumpf berühren
const SEITE: = 0.03           # weiter nach vorn rutscht der Umhang seitlich nicht am Rumpf vorbei

class Tuch:
	var name: = ""
	var mi: MeshInstance3D
	var mat: ShaderMaterial
	var spalten: = 0
	var zeilen: = 0
	var ruhe: PackedVector3Array          # Ruhelage im Skelettraum
	var p: PackedVector3Array
	var alt: PackedVector3Array
	var a: PackedInt32Array
	var b: PackedInt32Array
	var laenge: PackedFloat32Array
	var haerte: PackedFloat32Array
	var hang: PackedFloat32Array          # größter Abstand zum Haltepunkt der Spalte
	var halt: Array = []                  # je Spalte: [[Knochen, Gewicht, Ort im Knochen], ...]
	var formknochen: Array[int] = []      # je Zeile
	var form_inv: Array[Transform3D] = []

var skel: Skeleton3D
var tuecher: Array[Tuch] = []
var letzte: Transform3D
var bereit: = false
var zeit: = 0.0
var kn: = {}
var wind: = Vector3(0.7, 0.0, 0.45)

static var alle_daten: = {}
var daten: Dictionary
# Zuschlag der Klasse auf die Maße von Rumpf, Armen und Beinen (dicke Rüstung), in Metern
var dicker: = {"rumpf": 0.0, "arme": 0.0, "beine": 0.0}

func _init(s: Skeleton3D, modell: String):
	skel = s
	top_level = true
	process_physics_priority = 50       # nach Figur und Animation
	if not alle_daten.has(modell):
		alle_daten[modell] = load("res://assets/models/%s/%s_stoff.json" % [modell, modell]).data
	daten = alle_daten[modell]
	dicker.merge(daten.get("koerper", {}), true)
	for n in ALLE_KNOCHEN:
		kn[n] = skel.find_bone(n)
	var netze: = Lib.stoffe(modell)
	for n in netze:
		tuecher.append(_tuch(n, daten[n], netze[n], Lib.stoffmaterial(modell)))

func _tuch(n: String, d: Dictionary, mesh: Mesh, mat: ShaderMaterial) -> Tuch:
	var t: = Tuch.new()
	t.name = n
	t.spalten = int(d.spalten)
	t.zeilen = int(d.zeilen)
	for q in d.punkte:
		t.ruhe.append(Vector3(q[0], q[1], q[2]))
	t.p = t.ruhe.duplicate()
	t.alt = t.ruhe.duplicate()
	var s: = t.spalten
	for z in t.zeilen:
		for k in s:
			var i: = z * s + k
			var h: float = 0.0
			if z > 0:
				h = t.hang[i - s] + t.ruhe[i].distance_to(t.ruhe[i - s])
			t.hang.append(h)
	# Zeilenweise von oben, damit sich der Zug in einem Durchlauf nach unten fortsetzt
	for z in range(1, t.zeilen):
		for k in s:
			_kante(t, (z - 1) * s + k, z * s + k, 1.0)
		for k in s - 1:
			_kante(t, z * s + k, z * s + k + 1, 0.8)
			if (z + k) % 2 == 0:
				_kante(t, (z - 1) * s + k, z * s + k + 1, 0.35)
			else:
				_kante(t, (z - 1) * s + k + 1, z * s + k, 0.35)
		if z > 1:
			for k in s:
				_kante(t, (z - 2) * s + k, z * s + k, 0.12)
	for k in s:
		var liste: = []
		for b in d.halt[k]:
			var bi: = skel.find_bone(b)
			liste.append([bi, float(d.halt[k][b]), skel.get_bone_global_rest(bi).affine_inverse() * t.ruhe[k]])
		t.halt.append(liste)
	var fk: Array = FORMKNOCHEN[n]
	for z in t.zeilen:
		var bi: = skel.find_bone(fk[mini(z, fk.size() - 1)])
		t.formknochen.append(bi)
		t.form_inv.append(skel.get_bone_global_rest(bi).affine_inverse())
	t.mat = mat.duplicate()
	t.mat.set_shader_parameter("spalten", t.spalten)
	t.mat.set_shader_parameter("zeilen", t.zeilen)
	t.mi = MeshInstance3D.new()
	t.mi.name = n
	t.mi.mesh = mesh
	t.mi.material_override = t.mat
	# Eigene Ebene: Blutflecken am Koerper (Decals) malen nicht auf den bewegten Stoff,
	# sonst rutscht das Blut beim Laufen ueber den Umhang.
	t.mi.layers = 2
	t.mi.custom_aabb = AABB(Vector3(-1.6, -1.2, -1.6), Vector3(3.2, 3.6, 3.2))
	t.mi.visible = false
	add_child(t.mi)
	return t

func _kante(t: Tuch, i: int, j: int, h: float):
	t.a.append(i)
	t.b.append(j)
	t.laenge.append(t.ruhe[i].distance_to(t.ruhe[j]))
	t.haerte.append(h)

# Stoff in die Grundform legen (Start, Versetzen)
func neu():
	var g: = skel.global_transform
	for t in tuecher:
		for i in t.p.size():
			var z: = i / t.spalten
			t.p[i] = g * skel.get_bone_global_pose(t.formknochen[z]) * t.form_inv[z] * t.ruhe[i]
			t.alt[i] = t.p[i]
	letzte = g
	bereit = true
	for i in 40:
		_takt(1.0 / 60.0)

func _physics_process(delta: float):
	if not skel.is_visible_in_tree():
		bereit = false
		return
	var g: = skel.global_transform
	if not bereit or g.origin.distance_to(letzte.origin) > SPRUNG:
		neu()
	else:
		_takt(minf(delta, 1.0 / 30.0))
	_zeigen()

func _takt(delta: float):
	zeit += delta
	var g: = skel.global_transform
	var gr: = g.basis.get_scale().x
	var schub: = (g.origin - letzte.origin) * MITNAHME
	letzte = g
	var boden: = g.origin.y + 0.012
	var ort: = {}
	for n in kn:
		ort[n] = g * skel.get_bone_global_pose(kn[n]).origin
	var luft: = wind * (0.7 + 0.6 * sin(zeit * 0.9) + 0.35 * sin(zeit * 2.3 + 1.0))
	var zug: = Vector3(0, -SCHWERE, 0) * delta * delta
	for t in tuecher:
		var p: = t.p
		var alt: = t.alt
		var s: = t.spalten
		var n: = p.size()
		# Haltepunkte folgen den Knochen
		for k in s:
			var h: = Vector3.ZERO
			for e in t.halt[k]:
				h += (skel.get_bone_global_pose(e[0]) * (e[2] as Vector3)) * (e[1] as float)
			p[k] = g * h
			alt[k] = p[k]
		# Schwung, Schwere, Wind und der Wunsch nach der Grundform
		var m: Array[Transform3D] = []
		for z in t.zeilen:
			m.append(g * skel.get_bone_global_pose(t.formknochen[z]) * t.form_inv[z])
		var f0: float = FORM[t.name][0]
		var f1: float = FORM[t.name][1]
		for i in range(s, n):
			var z: = float(i / s) / (t.zeilen - 1)
			var hier: = p[i] + schub
			var boee: = sin(zeit * 3.1 + i % s * 1.3 + z * 2.0) * 0.5 + 0.6
			var neu_: = hier + (p[i] - alt[i]) * DAEMPFUNG + zug + luft * (boee * z * delta * delta)
			alt[i] = hier
			p[i] = neu_.lerp(m[i / s] * t.ruhe[i], lerpf(f0, f1, sqrt(z)))
		# Abstände
		var a: = t.a
		var b: = t.b
		var l: = t.laenge
		var h_: = t.haerte
		for r in RUNDEN:
			for e in a.size():
				var i: = a[e]
				var j: = b[e]
				var d: = p[j] - p[i]
				var len: = d.length()
				if len < 0.0001:
					continue
				d *= (len - l[e] * gr) / len * h_[e]
				if i < s:
					p[j] -= d
				else:
					p[i] += d * 0.5
					p[j] -= d * 0.5
		# Körper und Boden
		if t.name == "stoff_schoss" and dicker.has("rock"):
			_beine_im_rock(t, p, alt, m[0].basis, ort, gr)
		for c in ([] if t.name == "stoff_schoss" and dicker.has("rock") else KAPSELN[t.name]):
			var u: Vector3 = ort[c[0]]
			var ax: Vector3 = ort[c[1]] - u
			var glied: String = "arme" if c[0].begins_with("upperarm") else "rumpf" if c[0] == "pelvis" else "beine"
			var rad: float = (c[2] + dicker[glied]) * gr
			var ll: = maxf(ax.length_squared(), 0.0001)
			for i in range(s, n):
				var v: = p[i] - u
				v -= ax * clampf(v.dot(ax) / ll, 0.0, 1.0)
				var q: = v.length_squared()
				if q < rad * rad and q > 0.000001:
					q = sqrt(q)
					var weg: = v * ((rad - q) / q)
					p[i] += weg
					alt[i] += weg * 0.7 + (p[i] - alt[i]) * 0.12     # Reibung
		if t.name == "stoff_umhang":
			for i in range(s, s * (RUMPF_ZEILEN + 1)):
				var mz: = m[i / s]
				var v: = mz.affine_inverse() * p[i]      # im Ruheraum des Rumpfs
				var h: = clampf((v.y - RUMPF_UNTEN) / RUMPF_SCHRITT, 0.0, RUMPF_TIEFE.size() - 1.001)
				var tiefe: float = lerpf(RUMPF_TIEFE[int(h)], RUMPF_TIEFE[int(h) + 1], h - int(h)) + dicker.rumpf
				var breite: float = lerpf(RUMPF_BREITE[int(h)], RUMPF_BREITE[int(h) + 1], h - int(h)) + dicker.rumpf
				var w: = v
				w.z = minf(w.z, SEITE)
				var q: = pow(pow(absf(w.x) / breite, 4.0) + pow(absf(w.z) / tiefe, 4.0), 0.25)
				var seitlich: = absf(w.x) / breite
				if q < 1.0 and seitlich < 0.9:      # gerade nach hinten hinaus, sonst bliebe der Umhang im Rumpf hängen
					w.z = -tiefe * pow(1.0 - pow(seitlich, 4.0), 0.25)
				elif q < 1.0:
					w.x /= q
					w.z /= q
				if w != v:
					var schieb: = mz * w - p[i]
					p[i] += schieb
					alt[i] += schieb * 0.8
			# Weiter unten schlägt er nicht am Becken vorbei nach vorn
			var weg: = m[t.zeilen - 1].basis.z
			weg.y = 0.0
			weg = weg.normalized()
			for i in range(s * (RUMPF_ZEILEN), n):
				var d: float = (p[i] - (ort["pelvis"] as Vector3)).dot(weg) - 0.05 * gr
				if d > 0.0:
					p[i] -= weg * d
					alt[i] -= weg * d
		var dehnung: = 1.10 if t.name == "stoff_schoss" and dicker.has("rock") else 1.03      # über dem Knie braucht der Rock Spiel
		for i in range(s, n):
			# Stoff dehnt sich nicht: höchstens seine Länge vom Haltepunkt entfernt
			var v: = p[i] - p[i % s]
			var weit: = t.hang[i] * gr * dehnung
			var q: = v.length_squared()
			if q > weit * weit:
				p[i] = p[i % s] + v * (weit / sqrt(q))
			if p[i].y < boden:
				p[i].y = boden
				alt[i] = alt[i].lerp(p[i], 0.4)
		t.p = p
		t.alt = alt

# Langer Rock: Die Beine schieben den Stoff nur nach außen, nie zwischen zwei Punkten hindurch.
# "rock" ist die halbe Breite, auf der ein Bein den Stoff mitnimmt (etwa ein Punktabstand).
func _beine_im_rock(t: Tuch, p: PackedVector3Array, alt: PackedVector3Array, becken: Basis, ort: Dictionary, gr: float):
	var s: = t.spalten
	var halb: float = dicker.rock * gr
	becken = becken.orthonormalized()
	var glieder: = []
	for c in KAPSELN["stoff_schoss"]:
		glieder.append([ort[c[0]], (ort[c[1]] as Vector3) - (ort[c[0]] as Vector3), (c[2] + dicker.beine) * gr])
	for k in s:
		var r: = t.ruhe[k]
		var nach: = (becken * Vector3(r.x * 0.75, 0.0, r.z).normalized()).normalized()      # Richtung nach außen
		for z in range(1, t.zeilen):
			var i: = z * s + k
			var hoch: = 0.0
			for c in glieder:
				var v: Vector3 = p[i] - (c[0] as Vector3)
				var ax: Vector3 = c[1]
				var vn: = v.dot(nach)
				var an: = ax.dot(nach)
				var aq: = ax - nach * an
				# Stelle des Beins, die von außen gesehen hinter dem Punkt liegt; zeigt es nach außen, zählt das Ende
				var u: = clampf(((v - nach * vn).dot(aq) + (0.01 if an > 0.0 else 0.0)) / (aq.length_squared() + 0.01), 0.0, 1.0)
				var q: = (v - nach * vn - aq * u).length() / halb
				if q < 1.0:
					hoch = maxf(hoch, an * u + (c[2] as float) * sqrt(1.0 - q * q * q * q) - vn)
			if hoch > 0.0:
				var weg: = nach * hoch
				p[i] += weg
				alt[i] += weg * 0.8

func _zeigen():
	var o: = skel.global_position
	global_transform = Transform3D(Basis.IDENTITY, o)
	for t in tuecher:
		var q: = PackedVector3Array()
		q.resize(64)
		for i in t.p.size():
			q[i] = t.p[i] - o
		t.mat.set_shader_parameter("punkte", q)
		t.mi.visible = true
