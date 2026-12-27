# Der Schattendrache: Wächter der Schattenkluft. Bleibt an seinem Platz und kämpft mit
# Blitzregen, Schattenatem, seiner Klaue und einem Donnerbrüllen.
extends "res://scripts/bosses/kit.gd"

const BOLT = Color(0.55, 0.7, 1.0)
const SHADE = Color(0.42, 0.3, 0.95)

func stats() -> Dictionary:
	return {"hp": 3800.0, "poise": 300.0, "sight": 90.0, "walk": 0.0, "run": 0.0, "aggr": 0.75, "scale": 1.0, "radius": 2.6, "height": 5.0,
		"dragon": true, "model_offset": Vector3(0, 0, 14.9), "idle": "Drache_Lauern", "walk_an": "Drache_Lauern", "run_an": "Drache_Lauern", "death_an": "Drache_Finale", "body": "stone_dark", "dodge": 0.0}

# Angriff, der auf einem Clip des Drachen läuft. hit = [Beginn, Ende] in Sekunden des Clips.
func an(clip: String, hit: Array, x: = {}) -> Dictionary:
	var a = EnemyData.H(clip, hit, {"wind": 1.0, "swing": 1.0, "rs": 1.0, "dmg": 0.0, "reach": 4.0, "arc": 140.0, "poise": 40.0, "range": [0.0, 8.0], "trail": false, "p": [1, 2]})
	a.merge(x, true)
	return a

func attacks(_b) -> Array:
	# Klauenhieb: roter, unparierbarer Nahkampfangriff
	var claw = red(an("Drache_Schattenklaue", [0.5, 0.95], {"wind": 1.15, "dmg": 240.0, "reach": 6.8, "arc": 120.0, "range": [0.0, 7.6], "cooldown": 5.0, "w": 2.2, "snd": "roar-3"}))
	# Schattenatem: dunkle Feuerkugeln nach vorn
	var breath = an("Drache_Schattenatem", [0.55, 1.75], {"wind": 0.9, "dmg": 0.0, "range": [4.5, 40.0], "cooldown": 7.0, "w": 2.2, "fxn": "atem", "snd": "magic-5"})
	# Aufladen: Blitzregen
	var storm = red(an("Drache_Aufladen", [2.3, 4.0], {"wind": 1.0, "dmg": 0.0, "range": [0.0, 40.0], "cooldown": 15.0, "w": 1.5, "fxn": "sturm", "snd": "thunder-1"}))
	# Donnerbrüllen: Schockwelle und Blitzkreis
	var roar = red(an("Drache_Finale", [0.45, 1.5], {"wind": 1.0, "dmg": 0.0, "range": [0.0, 15.0], "cooldown": 19.0, "w": 1.1, "fxn": "kreis", "snd": "roar-5"}))
	return [claw, breath, storm, roar]

func fx(b, a: Dictionary):
	match a.fxn:
		"atem":
			b.fan(9, 0.32, 15.0, 105.0, SHADE, {"size": 0.36, "explode": 1.5}, 3.6)
		"sturm":
			b.follow(5, 0.32, 0.45, 2.2, 0.85, 170.0, "lightning")
			b.rain(7, 9.0, 0.3, 2.2, 0.95, 150.0, "lightning", 4)
		"kreis":
			b.shockw(b.global_position, 20.0, 120.0, BOLT, 13.0)
			b.later(0.7, func():
				var c = b.ppos()
				b.strike_at(c, 2.6, 0.95, 190.0, "lightning")
				b.ring(c, 7, 4.6, 2.0, 1.15, 160.0, "lightning", randf() * TAU))

# Ab der Hälfte der Lebensleiste: Der Sturm bricht los, dazu weitere Blitze.
func tick(b, delta):
	if not b.d.has("angry") and b.hp < b.max_hp * 0.5:
		b.d["angry"] = true
		b.d.aggr *= 0.7
		b.storm_t = 1.8
		b.glow(BOLT, 2.2, 12.0, 3.0, 46, 2.2, 0.08)
		A.play("roar-5", 2, 0.7)
	if b.d.has("angry"):
		b.storm_t -= delta
		if b.storm_t <= 0.0:
			b.storm_t = randf_range(2.6, 4.0)
			b.strike_at(b.ppos(0.35), 1.9, 0.95, 130.0, "lightning")
