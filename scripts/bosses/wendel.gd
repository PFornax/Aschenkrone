# Wendel, der Letzte der Torwache: Hellebarde und Schild. Lehrt Ausweichen, Parieren und Springen.
extends "res://scripts/bosses/kit.gd"

const LAMP = Color(1.0, 0.7, 0.35)
const HALF: = 0.5

func stats() -> Dictionary:
	return {"hp": 1300.0, "poise": 100.0, "walk": 1.9, "run": 4.4, "aggr": 0.95, "scale": 1.4, "radius": 0.62, "height": 2.55,
		"outfit": ["helm_sallet", "chest_plate", "belt_plate", "skirt_cloth", "pauldron_plate", "arm_upper_plate", "vambrace_plate", "gauntlet_plate", "cuisse_plate", "knee_plate", "greave_plate", "boot_plate", "cape_dark"],
		"override": {"steel": "rust", "cloth": "cloth"}, "body": "chain", "weapon": "w_stormlance", "weapon_scale": 0.8}

func ready(b):
	b.rig.set_shield("s_kite", {}, 1.15)

func attacks(_b) -> Array:
	var second = m("B", 0.45, 110.0, 3.4, {"arc": 120.0})
	return [
		# Zweierschlag, gut lesbar
		m("A", 0.34, 110.0, 3.4, {"hold": 0.35, "hold_at": 0.09, "next": second, "nextp": 0.7, "range": [0.0, 4.0], "w": 2.0}),
		# Verzoegerter Hieb von oben
		m("HA", 0.34, 170.0, 3.5, {"hold": 0.7, "hold_at": 0.26, "range": [0.0, 4.0], "w": 1.4}),
		# Weiter Rundschlag
		m("HB", 0.34, 130.0, 3.6, {"hold": 0.3, "hold_at": 0.2, "arc": 160.0, "range": [0.0, 4.0]}),
		# Lanzenstoss aus der Ferne
		m("DASH", 0.32, 150.0, 3.4, {"hold": 0.55, "hold_at": 0.17, "lunge": 8.0, "lunge_t": [0.2, 0.45], "range": [4.0, 12.0], "arc": 35.0, "w": 1.8}),
		# Schildstoss
		m("BASH", 0.14, 70.0, 2.4, {"hold": 0.45, "hold_at": 0.05, "poise": 70.0, "lunge": 2.0, "range": [0.0, 2.8], "trail": false, "cooldown": 6.0}),
		# Rot: Sprungschlag mit kleiner Welle
		red(m("POUND", 0.26, 180.0, 3.2, {"leap": 3.0, "arc": 180.0, "shock": [6.0, 90.0], "range": [4.0, 14.0], "cooldown": 9.0})),
		# Rot: Griff
		red(m("GRAB", 0.3, 190.0, 2.8, {"hold": 0.55, "hold_at": 0.2, "arc": 55.0, "lunge": 2.5, "lunge_t": [0.2, 0.55], "range": [0.0, 3.4], "cooldown": 11.0, "trail": false})),
		# Torlaterne: drei Flammen unter dem Spieler
		cast("lantern", {"range": [3.0, 20.0], "cooldown": 10.0, "snd": "bell-1", "say": "Das Tor bleibt zu."}),
	]

func fx(b, a: Dictionary):
	if a.fxn == "lantern":
		b.follow(3, 0.55, 0.2, 1.7, 1.0, 110.0, "fire")

# Ab der Haelfte: etwas ungeduldiger, ohne Zwischensequenz
func tick(b, _delta: float):
	if not b.d.has("angry") and b.hp < b.max_hp * HALF:
		b.d["angry"] = true
		b.d.aggr *= 0.65
		b.d.run *= 1.15
		b.glow(LAMP, 2.0, 7.0, 1.5, 24, 1.0, 0.05)
		G.main.hud.subtitle("Wendel: Niemand öffnet dieses Tor. Nie wieder du.", 3.0)
