# Rens Blitzgeist: was vom Schwertmeister im Gewitter geblieben ist. Von Anfang an in Geistgestalt.
extends "res://scripts/bosses/klinge.gd"

func stats() -> Dictionary:
	var s: = super.stats()
	s.merge({"hp": 4600.0, "poise": 130.0, "run": 9.0, "aggr": 0.18, "scale": 1.02}, true)
	return s

# alle Angriffe seiner beiden Formen, von Beginn an
func attacks(b) -> Array:
	var l: = super.attacks(b)
	for a in l:
		a["p"] = [1]
		if a.has("dmg"):
			a.dmg *= 1.15
	return l

func ready(b):
	super.ready(b)
	for n in b.attach_nodes.slice(0, 1):
		n.queue_free() # ohne Hut
	b.attach_nodes = b.attach_nodes.slice(1)
	b.d["float"] = 0.12
	BM.weapon(b.rig, "ren_katana_spirit", 1.3)
	b.rig.body.material_override = Lib.emat("ren_geist", Color(0.5, 0.75, 1.0), 1.8)
	b.attach("hand_l", "ren_katana_spirit", Vector3.ZERO, 1.0, Vector3(0, 0, PI / 2))
	var ring = BM.mesh("ren_blades")
	ring.position.y = 1.1
	b.aura.add_child(ring)
	var tw = ring.create_tween().set_loops()
	tw.tween_property(ring, "rotation:y", TAU, 1.8).from(0.0)
	b.glow(BOLT, 3.0, 8.0, 1.3, 60, 1.0, 0.05)
