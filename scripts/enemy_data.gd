class_name EnemyData


static func H(an: String, hit: Array, extra: = {}) -> Dictionary:
	var d = {"an": an, "hit": hit, "wind": 0.6, "swing": 1.0, "rs": 1.0, "dmg": 90.0, "reach": 2.0, "arc": 65.0, "poise": 20.0, 
		"range": [0.0, 2.4], "w": 1.0, "rec_part": 0.9}
	d.merge(extra, true)
	return d

# Weapon drops: [Waffen-ID, Chance, Name]
const DROPS: = {
	"penitent": ["cleaver", 0.15, "Büßerbeil"], "cultist": ["censer", 0.12, "Weihrauchfass"], "reaper": ["scythe", 0.3, "Seelensense"], 
	"wraith": ["needle", 0.14, "Klagenadel"], "priest": ["bellstaff", 0.3, "Glockenstab"], "burned": ["ashbrand", 0.05, "Aschenbrand"], 
	"knight": ["greatsword", 0.2, "Großschwert"], "assassin": ["sabre", 0.15, "Dämmersäbel"], "brute": ["greataxe", 0.2, "Henkersaxt"], 
	"moench": ["bellstaff", 0.12, "Glockenstab"], "henker": ["greataxe", 1.0, "Henkersaxt"], "knochenritter": ["claymore", 1.0, "Zweihänder"], 
	"hirsch": ["scythe", 1.0, "Seelensense"], "aschekoloss": ["ashbrand", 1.0, "Aschenbrand"], "frostwaechter": ["rapier", 1.0, "Mondrapier"], 
}

# Rot leuchtender, unparierbarer Angriff
static func red(a: Dictionary) -> Dictionary:
	a.merge({"red": true, "parry": false, "unblockable": true}, true)
	return a

static func get_type(t: String) -> Dictionary:
	var d = _type(t)
	if not d.is_empty():
		d.attacks = d.attacks + extra_attacks(t)
	if not d.is_empty() and DROPS.has(t):
		d["drop"] = DROPS[t]
	return d

# Weitere Angriffsmuster je Gegnerart, damit keiner nur einen Rhythmus hat
static func extra_attacks(t: String) -> Array:
	var spin = func(dmg: float, reach: float, x: = {}) -> Dictionary:
		return H("Sword_Heavy_C", [0.43, 0.6], {"rec": "Sword_Heavy_C_Rec", "wind": 0.5, "hold": 0.4, "hold_at": 0.3, "dmg": dmg, "reach": reach, "arc": 180.0, "poise": 45.0, "range": [0.0, reach], "cooldown": 7.0}.merged(x, true))
	var cut = func(an: String, hit: Array, dmg: float, wind: float, x: = {}) -> Dictionary:
		return H(an, hit, {"wind": wind, "dmg": dmg, "lunge": 1.2, "rec": an + "_Rec"}.merged(x, true))
	match t:
		"hollow":
			# Doppelschlag mit verzoegertem zweiten Hieb
			var late = cut.call("Sword_Regular_A", [0.17, 0.33], 90.0, 0.9)
			return [cut.call("Sword_Regular_B", [0.18, 0.33], 80.0, 0.3, {"next": late, "nextp": 1.0, "cooldown": 6.0})]
		"dog", "firedog":
			return [red(H("Pounce", [0.48, 0.72], {"wind": 1.0, "dmg": 170.0, "reach": 1.4, "lunge": 8.0, "lunge_t": [0.45, 0.72], "range": [5.0, 9.0], "poise": 45.0, "snd": "dog-3", "cooldown": 8.0}))]
		"archer":
			return [H("Bow_Shoot", [0.28, 0.4], {"wind": 0.15, "hold": 0.25, "hold_at": 0.16, "dmg": 0.0, "range": [0.0, 7.0], "shoot": "arrow", "pdmg": 80.0, "track": 6.0, "trail": false, "snd": "arrow-2", "lunge": -4.0, "lunge_t": [0.0, 0.5], "cooldown": 6.0, "w": 2.0})]
		"spear":
			return [red(H("Sword_Dash", [0.27, 0.42], {"wind": 0.3, "hold": 0.8, "hold_at": 0.18, "lunge": 8.0, "lunge_t": [0.2, 0.45], "reach": 3.0, "arc": 25.0, "dmg": 210.0, "range": [4.0, 10.0], "cooldown": 9.0, "track": 5.0}))]
		"assassin":
			return [H("Sword_Regular_C", [0.58, 0.72], {"tp": "back", "wind": 0.55, "dmg": 130.0, "lunge": 1.0, "range": [2.0, 10.0], "cooldown": 9.0, "w": 1.5})]
		"ghoul":
			return [H("Sword_GroundPound", [0.28, 0.42], {"wind": 0.3, "hold": 0.3, "hold_at": 0.17, "dmg": 110.0, "reach": 2.0, "arc": 180.0, "leap": 2.6, "range": [3.0, 8.0], "cooldown": 8.0, "trail": false, "snd": "roar-3"})]
		"penitent":
			return [red(spin.call(180.0, 2.8, {"snd": "roar-2"}))]
		"knight":
			return [red(H("Sword_GroundPound", [0.28, 0.42], {"wind": 0.3, "hold": 0.6, "hold_at": 0.17, "dmg": 220.0, "reach": 3.0, "arc": 180.0, "shock": [6.0, 120.0], "range": [0.0, 5.0], "cooldown": 11.0}))]
		"moench":
			return [spin.call(130.0, 3.0)]
		"reaper":
			return [spin.call(190.0, 3.8, {"trail_col": Color(0.7, 0.55, 1.0)})]
		"wraith":
			return [H("Spell_Simple_Shoot", [0.1, 0.45], {"wind": 0.2, "swing": 0.5, "dmg": 0.0, "range": [2.0, 8.0], "shoot": "breath", "pdmg": 55.0, "trail": false, "snd": "magic-2", "cooldown": 9.0})]
		"cultist":
			var second = H("Spell_Simple_Shoot", [0.1, 0.2], {"wind": 0.2, "dmg": 0.0, "shoot": "fireball", "pdmg": 90.0, "track": 6.0, "trail": false, "snd": "magic-5"})
			return [H("Spell_Simple_Shoot", [0.1, 0.2], {"wind": 0.12, "dmg": 0.0, "range": [5.0, 18.0], "shoot": "fireball", "pdmg": 90.0, "track": 6.0, "trail": false, "snd": "magic-5", "next": second, "nextp": 1.0, "cooldown": 7.0})]
	return []

static func _type(t: String) -> Dictionary:
	var slash_a = H("Sword_Regular_A", [0.17, 0.33], {"rec": "Sword_Regular_A_Rec", "wind": 0.34, "lunge": 0.8})
	var slash_b = H("Sword_Regular_B", [0.18, 0.33], {"rec": "Sword_Regular_B_Rec", "wind": 0.45, "lunge": 0.8})
	match t:
		# Bewohner des Landes hinter dem Gewitter
		"sturmling":
			var s0 = _type("assassin")
			s0.merge({"name": "Sturmling", "hp": 520.0, "poise": 45.0, "runes": 1100, "scale": 0.92, "run": 7.4, "override": {"leather": "black", "cloth": "cloth_white"}, "float": 0.1}, true)
			for a in s0.attacks:
				if a.has("dmg"):
					a.dmg *= 1.6
				a["trail_col"] = Color(0.6, 0.8, 1.0)
			return s0
		"wolkenritter":
			var w0 = _type("knight")
			w0.merge({"name": "Wolkenritter", "hp": 1150.0, "poise": 120.0, "runes": 2400, "scale": 1.22, "radius": 0.55, "height": 2.25, "override": {"iron": "cloth_white"}}, true)
			for a in w0.attacks:
				if a.has("dmg"):
					a.dmg *= 1.5
				a["trail_col"] = Color(0.75, 0.85, 1.0)
			return w0
		"hollow":
			var a1 = slash_a.duplicate();a1.next = slash_b;a1.nextp = 0.55
			return {"name": "Hohler Soldat", "hp": 210.0, "poise": 30.0, "runes": 140, "walk": 1.7, "run": 3.8, "sight": 13.0, "aggr": 1.0, 
				"outfit": ["helm_hollow", "chest_leather", "belt_leather", "skirt_cloth", "vambrace_leather", "boot_leather", "greave_leather"], 
				"override": {"leather": "rust", "cloth": "cloth"}, "body": "skin", "weapon": "w_hollowsword", "shield": "s_wood", "block": 0.0, 
				"idle": "Zombie_Idle", "walk_an": "Zombie_Walk_Fwd", "run_an": "Jog_Fwd", 
				"attacks": [a1, 
					H("Sword_Heavy_A", [0.38, 0.54], {"rec": "Sword_Heavy_A_Rec", "wind": 0.45, "hold": 0.45, "hold_at": 0.25, "dmg": 150.0, "poise": 40.0, "w": 0.6, "lunge": 0.6}), 
					H("Sword_Dash", [0.27, 0.42], {"wind": 0.45, "lunge": 3.2, "lunge_t": [0.05, 0.45], "range": [2.6, 5.5], "dmg": 110.0, "end": 1.1})]}
		"dog":
			return {"name": "Aschenhund", "hp": 140.0, "poise": 14.0, "runes": 110, "walk": 2.4, "run": 7.0, "sight": 15.0, "aggr": 0.6, "dog": true, 
				"radius": 0.45, "height": 1.0, "idle": "Idle", "walk_an": "Walk", "run_an": "Run", "hit_an": "Hit", "death_an": "Death", 
				"attacks": [
					H("Bite", [0.48, 0.66], {"wind": 0.9, "dmg": 95.0, "reach": 1.3, "lunge": 1.4, "lunge_t": [0.42, 0.65], "range": [0.0, 1.8], "snd": "dog-2"}), 
					H("Pounce", [0.48, 0.72], {"wind": 0.75, "dmg": 130.0, "reach": 1.2, "lunge": 4.8, "lunge_t": [0.45, 0.72], "range": [2.5, 5.5], "poise": 35.0, "snd": "dog-1", "w": 1.4})]}
		"archer":
			return {"name": "Aschenschütze", "hp": 170.0, "poise": 20.0, "runes": 170, "walk": 1.8, "run": 3.6, "sight": 26.0, "aggr": 1.3, "ranged": true, 
				"outfit": ["helm_hood", "chest_leather", "belt_leather", "skirt_cloth", "arm_upper_leather", "vambrace_leather", "boot_leather", "cape_short"], 
				"override": {"cloth": "leather_dark"}, "body": "cloth", "weapon": "", "bow": true, 
				"idle": "Idle", "walk_an": "Walk_Fwd", "run_an": "Jog_Fwd", 
				"attacks": [
					H("Bow_Shoot", [0.28, 0.4], {"wind": 0.22, "hold": 0.75, "hold_at": 0.16, "dmg": 0.0, "range": [4.0, 28.0], "shoot": "arrow", "pdmg": 115.0, "track": 6.0, "trail": false, "snd": "arrow-2", "w": 3.0}), 
					H("Kick", [0.22, 0.36], {"wind": 0.5, "dmg": 60.0, "poise": 60.0, "reach": 1.4, "range": [0.0, 2.2], "trail": false, "parry": false}), 
					H("Sword_Regular_A", [0.17, 0.33], {"rec": "Sword_Regular_A_Rec", "wind": 0.4, "dmg": 80.0, "range": [0.0, 2.2]})]}
		"spear":
			return {"name": "Speerwächter", "hp": 320.0, "poise": 48.0, "runes": 260, "walk": 1.5, "run": 3.4, "sight": 14.0, "aggr": 1.0, "block": 0.85, 
				"outfit": ["helm_sallet", "chest_plate", "belt_leather", "skirt_cloth", "pauldron_leather", "arm_upper_leather", "vambrace_plate", "gauntlet_plate", "greave_plate", "boot_plate"], 
				"override": {"steel": "rust"}, "body": "chain", "weapon": "w_spear", "shield": "s_kite", 
				"idle": "Idle_Shield", "walk_an": "Walk_Carry", "run_an": "Jog_Fwd", 
				"attacks": [
					H("Sword_Dash", [0.27, 0.42], {"wind": 0.4, "hold": 0.25, "hold_at": 0.18, "lunge": 2.0, "lunge_t": [0.2, 0.42], "reach": 3.0, "arc": 30.0, "dmg": 140.0, "range": [1.5, 4.8], "end": 1.0, "w": 2.0, "track": 5.0}), 
					H("Shield_OneShot", [0.08, 0.3], {"wind": 0.14, "hold": 0.35, "hold_at": 0.05, "dmg": 60.0, "poise": 70.0, "reach": 1.6, "range": [0.0, 1.8], "parry": false, "lunge": 1.0, "trail": false}), 
					H("Sword_Regular_B", [0.18, 0.33], {"rec": "Sword_Regular_B_Rec", "wind": 0.4, "reach": 3.0, "arc": 110.0, "dmg": 120.0, "range": [0.0, 3.2]})]}
		"assassin":
			var b = H("Sword_Regular_B", [0.18, 0.33], {"rec": "Sword_Regular_B_Rec", "wind": 0.75, "dmg": 85.0, "lunge": 1.2})
			var a = H("Sword_Regular_A", [0.17, 0.33], {"rec": "Sword_Regular_A_Rec", "wind": 0.6, "dmg": 85.0, "lunge": 1.4, "next": b, "nextp": 0.9})
			return {"name": "Schattenmeuchler", "hp": 240.0, "poise": 22.0, "runes": 320, "walk": 2.4, "run": 5.6, "sight": 14.0, "aggr": 0.6, "dodge": 0.35, 
				"outfit": ["helm_hood", "chest_leather", "belt_leather", "arm_upper_leather", "vambrace_dark", "glove_leather", "cuisse_leather", "greave_leather", "boot_leather", "cape_dark"], 
				"override": {"cloth": "black", "leather": "leather_dark"}, "body": "black", "weapon": "w_dagger", "weapon2": "w_dagger", 
				"idle": "Crouch_Idle", "walk_an": "Walk_Fwd", "run_an": "Sprint", 
				"attacks": [a, 
					H("Sword_Dash", [0.27, 0.42], {"wind": 0.55, "lunge": 6.0, "lunge_t": [0.05, 0.45], "range": [3.5, 8.0], "dmg": 140.0, "end": 0.9, "w": 1.5}), 
					H("Sword_UpperCut", [0.15, 0.34], {"wind": 0.2, "hold": 0.55, "hold_at": 0.08, "dmg": 160.0, "lunge": 1.6, "poise": 35.0})]}
		"cultist":
			return {"name": "Flammenkultist", "hp": 230.0, "poise": 16.0, "runes": 340, "walk": 1.6, "run": 3.2, "sight": 20.0, "aggr": 1.4, "ranged": true, 
				"outfit": ["helm_hood", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe", "glove_leather", "mantle_fur"], 
				"override": {"cloth": "cloth_red", "cloth_red": "gold"}, "body": "black", "weapon": "w_staff", 
				"idle": "Spell_Simple_Idle", "walk_an": "Walk_Formal", "run_an": "Jog_Fwd", 
				"attacks": [
					H("Spell_Simple_Shoot", [0.1, 0.2], {"wind": 0.12, "dmg": 0.0, "range": [3.0, 18.0], "shoot": "fireball", "pdmg": 130.0, "w": 2.0, "track": 6.0, "trail": false, "snd": "magic-5"}), 
					H("Spell_Double_Enter", [0.45, 0.6], {"wind": 0.55, "hold": 0.3, "hold_at": 0.35, "dmg": 0.0, "range": [0.0, 16.0], "shoot": "pillar", "pdmg": 160.0, "trail": false, "snd": "magic-4", "w": 1.0}), 
					H("Sword_Heavy_B", [0.33, 0.47], {"rec": "Sword_Heavy_B_Rec", "wind": 0.45, "dmg": 110.0, "range": [0.0, 2.6], "reach": 2.3, "w": 1.5})]}
		"knight":
			var sweep = H("Sword_Heavy_B", [0.33, 0.48], {"rec": "Sword_Heavy_B_Rec", "wind": 0.42, "dmg": 200.0, "reach": 3.0, "arc": 120.0, "poise": 45.0, "lunge": 1.2, "range": [0.0, 3.2]})
			var over = H("Sword_Heavy_A", [0.38, 0.54], {"rec": "Sword_Heavy_A_Rec", "wind": 0.42, "hold": 0.5, "hold_at": 0.26, "dmg": 260.0, "reach": 3.0, "poise": 60.0, "lunge": 1.4, "range": [0.0, 3.4], "next": sweep, "nextp": 0.6})
			return {"name": "Schwerer Ritter", "hp": 760.0, "poise": 100.0, "runes": 900, "walk": 1.5, "run": 3.6, "sight": 13.0, "aggr": 0.9, "block": 0.8, 
				"scale": 1.18, "radius": 0.55, "height": 2.2, 
				"outfit": ["helm_great", "chest_dark", "belt_dark", "skirt_cloth", "pauldron_dark", "arm_upper_dark", "vambrace_dark", "couter_dark", "gauntlet_dark", "cuisse_dark", "knee_dark", "greave_dark", "boot_dark", "cape_dark"], 
				"body": "chain", "weapon": "w_greatsword", "shield": "", 
				"idle": "Sword_Idle", "walk_an": "Walk_Fwd", "run_an": "Jog_Fwd", 
				"attacks": [over, sweep, 
					H("Sword_Regular_C", [0.58, 0.72], {"wind": 0.7, "end": 1.3, "dmg": 230.0, "reach": 3.0, "arc": 140.0, "poise": 50.0, "lunge": 1.8}), 
					red(H("Kick", [0.22, 0.36], {"wind": 0.55, "dmg": 80.0, "poise": 80.0, "reach": 1.6, "range": [0.0, 1.8], "trail": false, "lunge": 0.8})), 
					H("Sword_Dash", [0.27, 0.42], {"wind": 0.32, "lunge": 6.0, "lunge_t": [0.05, 0.45], "range": [4.0, 9.0], "reach": 2.8, "dmg": 240.0, "end": 1.0, "poise": 60.0})]}
		"gargoyle":
			var s1 = H("Zombie_Scratch", [0.5, 0.68], {"wind": 0.75, "dmg": 140.0, "reach": 2.2, "arc": 90.0, "lunge": 1.4, "end": 1.2, "range": [0.0, 2.8]})
			return {"name": "Steingargoyle", "hp": 560.0, "poise": 70.0, "runes": 750, "walk": 2.0, "run": 4.8, "sight": 11.0, "aggr": 0.8, "scale": 1.22, "radius": 0.6, "height": 2.2, 
				"outfit": ["gargoyle_parts", "helm_horned", "belt_leather"], "override": {"iron": "stone_figur", "bronze": "stone_figur", "stone_dark": "stone_figur"}, "body": "stone_figur", "weapon": "w_axe", 
				"idle": "Crouch_Idle", "walk_an": "Walk_Fwd", "run_an": "Jog_Fwd", "dodge": 0.15, 
				"attacks": [s1, 
					H("Sword_GroundPound", [0.27, 0.4], {"wind": 0.3, "dmg": 220.0, "reach": 2.6, "arc": 180.0, "poise": 60.0, "leap": 3.2, "range": [3.5, 10.0], "shock": [5.0, 110.0], "w": 1.5}), 
					H("Sword_Heavy_C", [0.43, 0.6], {"rec": "Sword_Heavy_C_Rec", "wind": 0.45, "hold": 0.35, "hold_at": 0.3, "dmg": 190.0, "reach": 2.6, "arc": 100.0, "lunge": 1.2, "range": [0.0, 3.0]}), 
					H("Spell_Simple_Shoot", [0.1, 0.45], {"wind": 0.1, "swing": 0.4, "dmg": 0.0, "range": [2.0, 7.0], "shoot": "breath", "pdmg": 60.0, "trail": false, "snd": "roar-3", "w": 0.7})]}
		"ghoul":
			var g2 = H("Zombie_Scratch", [0.5, 0.68], {"wind": 1.15, "dmg": 60.0, "reach": 1.7, "arc": 90.0, "lunge": 1.0, "trail": false, "poise": 14.0})
			return {"name": "Leichenghul", "hp": 150.0, "poise": 14.0, "runes": 150, "walk": 1.6, "run": 5.4, "sight": 10.0, "aggr": 0.55, "lurk": 4.2, 
				"outfit": ["chest_ribs", "skirt_tatter"], "override": {"cloth": "leather_dark"}, "body": "skin", "weapon": "", 
				"idle": "Zombie_Idle", "walk_an": "Zombie_Walk_Fwd", "run_an": "Jog_Fwd", 
				"attacks": [
					H("Zombie_Scratch", [0.5, 0.68], {"wind": 0.85, "dmg": 65.0, "reach": 1.7, "arc": 90.0, "lunge": 1.4, "trail": false, "poise": 14.0, "next": g2, "nextp": 0.7}), 
					H("Sword_Dash", [0.27, 0.42], {"wind": 0.5, "lunge": 3.6, "lunge_t": [0.05, 0.45], "range": [2.4, 5.0], "dmg": 95.0, "reach": 1.6, "trail": false, "snd": "roar-3"})]}
		"penitent":
			var p3 = H("Sword_Heavy_B", [0.33, 0.48], {"rec": "Sword_Heavy_B_Rec", "wind": 0.6, "dmg": 130.0, "reach": 2.3, "arc": 110.0, "lunge": 1.4})
			var p2 = H("Sword_Regular_B", [0.18, 0.33], {"rec": "Sword_Regular_B_Rec", "wind": 0.7, "dmg": 85.0, "lunge": 1.2, "next": p3, "nextp": 0.6})
			return {"name": "Büßer in Ketten", "hp": 340.0, "poise": 34.0, "runes": 380, "walk": 1.8, "run": 5.2, "sight": 14.0, "aggr": 0.4, 
				"outfit": ["helm_cage", "chest_chains", "skirt_tatter"], "override": {}, "body": "skin", "weapon": "w_cleaver", 
				"idle": "Zombie_Idle", "walk_an": "Zombie_Walk_Fwd", "run_an": "Sprint", 
				"attacks": [
					H("Sword_Regular_A", [0.17, 0.33], {"rec": "Sword_Regular_A_Rec", "wind": 0.38, "hold": 0.3, "hold_at": 0.09, "dmg": 85.0, "lunge": 1.4, "next": p2, "nextp": 0.85, "w": 2.0, "range": [0.0, 2.8]}), 
					H("Sword_Heavy_A", [0.38, 0.54], {"rec": "Sword_Heavy_A_Rec", "wind": 0.5, "hold": 0.45, "hold_at": 0.26, "dmg": 170.0, "lunge": 3.4, "range": [2.2, 5.0], "poise": 40.0, "snd": "roar-2"})]}
		"wraith":
			return {"name": "Klagender Schemen", "hp": 220.0, "poise": 20.0, "runes": 420, "walk": 2.0, "run": 3.6, "sight": 15.0, "aggr": 0.9, "ghost": true, "female": true, "float": 0.18, 
				"outfit": ["helm_veil", "skirt_tatter", "cape_tatter"], "body": "skin", "weapon": "w_needle", 
				"idle": "Spell_Simple_Idle", "walk_an": "Walk_Formal", "run_an": "Walk_Formal", "death_snd": "magic-5", 
				"attacks": [
					H("Sword_Regular_A", [0.17, 0.33], {"rec": "Sword_Regular_A_Rec", "wind": 0.4, "hold": 0.3, "hold_at": 0.09, "dmg": 110.0, "reach": 2.3, "lunge": 1.2, "trail_col": Color(0.6, 0.9, 1.0)}), 
					H("Sword_Dash", [0.27, 0.42], {"tp": "back", "wind": 0.35, "hold": 0.45, "hold_at": 0.17, "dmg": 140.0, "reach": 2.4, "lunge": 1.6, "lunge_t": [0.2, 0.45], "range": [0.0, 13.0], "cooldown": 6.0, "w": 2.0, "trail_col": Color(0.6, 0.9, 1.0)}), 
					H("Sword_Heavy_B", [0.33, 0.48], {"tp": "side", "rec": "Sword_Heavy_B_Rec", "wind": 0.45, "dmg": 130.0, "reach": 2.6, "arc": 110.0, "range": [3.0, 13.0], "cooldown": 8.0, "w": 1.5})]}
		"priest":
			return {"name": "Glockenpriester", "hp": 280.0, "poise": 14.0, "runes": 450, "walk": 1.4, "run": 2.9, "sight": 17.0, "aggr": 1.0, 
				"outfit": ["helm_sack", "chest_robe", "skirt_long", "arm_upper_cloth", "sleeve_robe", "chest_chains"], "override": {"cloth": "cloth_white"}, "body": "black", "weapon": "w_bellstaff", 
				"idle": "Idle", "walk_an": "Walk_Formal", "run_an": "Walk_Fwd", 
				"attacks": [
					H("Spell_Double_Enter", [0.45, 0.6], {"wind": 0.45, "hold": 0.6, "hold_at": 0.35, "dmg": 0.0, "range": [0.0, 40.0], "heal": 0.35, "cooldown": 8.0, "w": 8.0, "trail": false, "snd": "bell-2"}), 
					H("Sword_Heavy_A", [0.38, 0.54], {"rec": "Sword_Heavy_A_Rec", "wind": 0.45, "hold": 0.3, "hold_at": 0.26, "dmg": 90.0, "reach": 2.4})]}
		"brute":
			return {"name": "Gruftkoloss", "hp": 1150.0, "poise": 140.0, "runes": 1300, "walk": 1.2, "run": 3.0, "sight": 12.0, "aggr": 1.1, "scale": 1.45, "radius": 0.75, "height": 2.6, "parry_resist": 1, 
				"outfit": ["helm_sack", "hump_spikes", "chest_chains", "skirt_tatter", "vambrace_dark", "greave_dark"], "body": "skin", "weapon": "w_maul", "weapon_scale": 0.85, 
				"idle": "Zombie_Idle", "walk_an": "Zombie_Walk_Fwd", "run_an": "Walk_Fwd", 
				"attacks": [
					H("Sword_Heavy_A", [0.38, 0.54], {"rec": "Sword_Heavy_A_Rec", "wind": 0.34, "hold": 0.6, "hold_at": 0.26, "dmg": 260.0, "reach": 3.0, "poise": 70.0, "lunge": 1.0, "range": [0.0, 3.4], "shock": [3.5, 90.0]}), 
					H("Sword_Heavy_B", [0.33, 0.49], {"rec": "Sword_Heavy_B_Rec", "wind": 0.32, "hold": 0.4, "hold_at": 0.2, "dmg": 220.0, "reach": 3.1, "arc": 130.0, "poise": 60.0, "range": [0.0, 3.4]}), 
					H("Sword_GroundPound", [0.28, 0.42], {"wind": 0.2, "hold": 0.6, "hold_at": 0.17, "dmg": 240.0, "reach": 2.8, "arc": 180.0, "leap": 1.6, "shock": [7.0, 150.0], "range": [2.5, 6.5], "cooldown": 8.0, "red": true, "parry": false, "unblockable": true})]}
		"burned":
			return {"name": "Glutgeborener", "hp": 150.0, "poise": 18.0, "runes": 260, "walk": 2.0, "run": 5.6, "sight": 16.0, "aggr": 0.8, "explode": [3.4, 220.0], "cracks": true, 
				"outfit": ["chest_ribs", "skirt_tatter"], "override": {"cloth": "black", "leather": "black", "bone": "ember"}, "body": "black", "weapon": "", 
				"idle": "Zombie_Idle", "walk_an": "Zombie_Walk_Fwd", "run_an": "Sprint", 
				"attacks": [H("Zombie_Scratch", [0.5, 0.68], {"wind": 0.9, "dmg": 60.0, "reach": 1.6, "range": [0.0, 0.0], "trail": false})]}
		"reaper":
			var r2 = H("Sword_Regular_B", [0.18, 0.33], {"rec": "Sword_Regular_B_Rec", "wind": 0.5, "dmg": 160.0, "reach": 3.6, "arc": 140.0, "lunge": 1.4})
			return {"name": "Seelenschnitter", "hp": 520.0, "poise": 60.0, "runes": 800, "walk": 1.8, "run": 3.9, "sight": 15.0, "aggr": 0.8, "scale": 1.2, "radius": 0.5, "height": 2.2, 
				"outfit": ["helm_hood", "chest_ribs", "skirt_long", "cape_tatter", "arm_upper_cloth", "vambrace_dark"], "override": {"cloth": "black"}, "body": "skin", "weapon": "w_scythe", 
				"idle": "Sword_Idle", "walk_an": "Walk_Carry", "run_an": "Jog_Fwd", 
				"attacks": [
					H("Sword_Heavy_B", [0.33, 0.49], {"rec": "Sword_Heavy_B_Rec", "wind": 0.36, "hold": 0.45, "hold_at": 0.2, "dmg": 180.0, "reach": 3.6, "arc": 150.0, "lunge": 1.0, "range": [1.0, 4.2], "next": r2, "nextp": 0.55, "w": 2.0}), 
					H("Sword_Heavy_A", [0.38, 0.54], {"rec": "Sword_Heavy_A_Rec", "wind": 0.45, "hold": 0.5, "hold_at": 0.26, "dmg": 230.0, "reach": 3.7, "arc": 40.0, "lunge": 1.6, "poise": 50.0, "range": [1.5, 4.8]}), 
					H("Kick", [0.22, 0.36], {"wind": 0.55, "dmg": 60.0, "poise": 70.0, "reach": 1.4, "range": [0.0, 1.7], "trail": false, "parry": false})]}
		"firedog":
			var base = _type("dog")
			base.merge({"name": "Brandhund", "hp": 190.0, "runes": 240, "run": 7.4, "aggr": 0.55, "fire": true}, true)
			for a in base.attacks:
				a.dmg += 30.0
			return base
		"moosling":
			var n2 = H("Zombie_Scratch", [0.5, 0.68], {"wind": 1.3, "dmg": 55.0, "reach": 1.4, "arc": 90.0, "lunge": 1.0, "trail": false, "poise": 10.0})
			return {"name": "Moosling", "hp": 90.0, "poise": 8.0, "runes": 130, "walk": 2.6, "run": 7.0, "sight": 13.0, "aggr": 0.5, "scale": 0.62, "radius": 0.3, "height": 1.1, "lurk": 5.0, "dodge": 0.4, 
				"outfit": ["chest_ribs", "skirt_tatter"], "override": {"cloth": "leather_dark"}, "body": "wood", "weapon": "", "bm": [["Head", "moss_tuft", Vector3(0, 0.13, 0), 1.2]], 
				"idle": "Crouch_Idle", "walk_an": "Zombie_Walk_Fwd", "run_an": "Sprint", 
				"attacks": [H("Zombie_Scratch", [0.5, 0.68], {"wind": 1.1, "dmg": 55.0, "reach": 1.4, "arc": 90.0, "lunge": 1.2, "trail": false, "next": n2, "nextp": 0.6}), 
					H("Sword_Dash", [0.27, 0.42], {"wind": 0.55, "lunge": 4.0, "lunge_t": [0.05, 0.45], "range": [2.0, 5.5], "dmg": 80.0, "reach": 1.3, "trail": false, "snd": "dog-1"})]}
		"aschling":
			return {"name": "Aschling", "hp": 85.0, "poise": 10.0, "runes": 60, "walk": 1.3, "run": 3.0, "sight": 10.0, "aggr": 1.6, "scale": 0.85, "radius": 0.34, "height": 1.5, 
				"outfit": ["chest_ribs", "skirt_tatter"], "override": {"cloth": "black"}, "body": "black", "weapon": "", 
				"idle": "Zombie_Idle", "walk_an": "Zombie_Walk_Fwd", "run_an": "Zombie_Walk_Fwd", 
				"attacks": [H("Zombie_Scratch", [0.5, 0.68], {"wind": 0.6, "dmg": 45.0, "reach": 1.5, "arc": 80.0, "lunge": 0.8, "trail": false, "poise": 10.0})]}
		"jaeger":
			return {"name": "Verlorener Jäger", "hp": 240.0, "poise": 26.0, "runes": 320, "walk": 2.0, "run": 4.6, "sight": 28.0, "aggr": 1.0, "ranged": true, "dodge": 0.3, 
				"outfit": ["helm_hood", "chest_leather", "belt_leather", "pauldron_leather", "vambrace_leather", "glove_leather", "cuisse_leather", "boot_leather", "mantle_fur"], 
				"override": {"cloth": "leather"}, "body": "cloth", "weapon": "w_dagger", "bow": true, "idle": "Idle", "walk_an": "Walk_Fwd", "run_an": "Jog_Fwd", 
				"attacks": [
					H("Bow_Shoot", [0.28, 0.4], {"wind": 0.25, "hold": 0.6, "hold_at": 0.16, "dmg": 0.0, "range": [4.0, 30.0], "shoot": "arrow", "pdmg": 120.0, "track": 6.0, "trail": false, "snd": "arrow-2", "w": 3.0}), 
					H("Sword_Regular_A", [0.17, 0.33], {"rec": "Sword_Regular_A_Rec", "wind": 0.45, "dmg": 110.0, "range": [0.0, 2.4]}), 
					red(H("Kick", [0.22, 0.36], {"wind": 0.5, "dmg": 80.0, "poise": 60.0, "reach": 1.5, "range": [0.0, 2.0], "trail": false}))]}
		"moench":
			var s2 = H("Sword_Regular_B", [0.18, 0.33], {"rec": "Sword_Regular_B_Rec", "wind": 0.6, "dmg": 110.0, "reach": 2.8, "arc": 120.0, "lunge": 1.4})
			return {"name": "Stabmönch", "hp": 380.0, "poise": 55.0, "runes": 520, "walk": 1.9, "run": 4.8, "sight": 14.0, "aggr": 0.7, "block": 0.8, "dodge": 0.2, 
				"outfit": ["helm_hood", "chest_robe", "skirt_long", "arm_upper_cloth", "vambrace_leather", "boot_leather"], "override": {"cloth": "cloth_red"}, "body": "skin", "weapon": "w_staff", 
				"idle": "Sword_Idle", "walk_an": "Walk_Fwd", "run_an": "Jog_Fwd", 
				"attacks": [
					H("Sword_Regular_A", [0.17, 0.33], {"rec": "Sword_Regular_A_Rec", "wind": 0.45, "dmg": 110.0, "reach": 2.8, "lunge": 1.4, "range": [0.0, 3.0], "next": s2, "nextp": 0.8, "w": 2.0}), 
					H("Sword_Dash", [0.27, 0.42], {"wind": 0.4, "hold": 0.35, "hold_at": 0.17, "lunge": 4.0, "lunge_t": [0.2, 0.42], "reach": 3.0, "arc": 30.0, "dmg": 150.0, "range": [2.0, 5.5]}), 
					red(H("Sword_GroundPound", [0.28, 0.42], {"wind": 0.3, "dmg": 190.0, "reach": 2.8, "arc": 180.0, "leap": 2.5, "range": [2.0, 7.0], "cooldown": 8.0}))]}
		"henker":
			var d0 = _type("brute")
			d0.merge({"name": "Henker Gorm", "title": "Henker Gorm", "death_an": "Death01", "miniboss": true, "hp": 1900.0, "poise": 170.0, "runes": 3200, "scale": 1.6, "radius": 0.8, "height": 2.9, "sight": 16.0, 
				"outfit": ["helm_sack", "chest_leather", "belt_dark", "skirt_cloth", "pauldron_dark", "vambrace_dark", "greave_dark", "boot_dark"], "body": "skin", "weapon": "w_axe", "weapon_scale": 1.3}, true)
			d0.attacks = [d0.attacks[0], d0.attacks[1], d0.attacks[2], 
				red(H("Melee_Uppercut", [0.34, 0.55], {"wind": 0.32, "hold": 0.5, "hold_at": 0.2, "dmg": 320.0, "reach": 3.0, "arc": 60.0, "lunge": 3.0, "range": [0.0, 3.6], "cooldown": 8.0, "trail": false})), 
				H("Sword_Dash", [0.27, 0.42], {"wind": 0.35, "lunge": 7.0, "lunge_t": [0.05, 0.45], "range": [4.0, 11.0], "reach": 3.0, "dmg": 240.0, "poise": 60.0})]
			return d0
		"knochenritter":
			var k0 = _type("knight")
			k0.merge({"name": "Der Knochenritter", "title": "Der Knochenritter", "miniboss": true, "hp": 2000.0, "poise": 160.0, "runes": 4200, "scale": 1.45, "radius": 0.7, "height": 2.65, "block": 0.85, 
				"outfit": ["helm_horned", "chest_ribs", "belt_dark", "pauldron_dark", "vambrace_dark", "greave_dark", "cape_tatter"], "override": {"cloth": "black", "iron": "bone", "darksteel": "bone"}, "body": "skin", "weapon": "w_greatsword", "shield": "s_kite"}, true)
			k0.attacks.append(red(H("Sword_GroundPound", [0.28, 0.42], {"wind": 0.25, "dmg": 280.0, "reach": 3.0, "arc": 180.0, "leap": 4.0, "shock": [6.0, 120.0], "range": [3.0, 11.0], "cooldown": 9.0})))
			return k0
		"hirsch":
			return {"name": "Der Verdorbene Hirsch", "title": "Der Verdorbene Hirsch", "miniboss": true, "hp": 1800.0, "poise": 130.0, "runes": 3800, "walk": 2.4, "run": 7.8, "sight": 20.0, "aggr": 0.6, "dog": true, "antlers": true, "scale": 2.3, 
				"radius": 0.95, "height": 2.3, "idle": "Idle", "walk_an": "Walk", "run_an": "Run", "hit_an": "Hit", "death_an": "Death", 
				"attacks": [
					H("Bite", [0.48, 0.66], {"wind": 0.75, "dmg": 190.0, "reach": 2.6, "arc": 90.0, "lunge": 2.0, "lunge_t": [0.42, 0.65], "range": [0.0, 3.4], "snd": "roar-3", "w": 1.5}), 
					H("Pounce", [0.48, 0.72], {"wind": 0.6, "dmg": 260.0, "reach": 2.4, "lunge": 9.0, "lunge_t": [0.45, 0.72], "range": [4.0, 12.0], "poise": 60.0, "snd": "roar-5", "w": 1.4}), 
					red(H("Howl", [0.5, 0.7], {"wind": 0.55, "dmg": 0.0, "reach": 3.0, "shock": [9.0, 170.0], "shock_col": Color(0.5, 0.9, 0.5), "range": [0.0, 8.0], "cooldown": 9.0, "snd": "roar-2", "trail": false})), 
					red(H("Pounce", [0.48, 0.72], {"wind": 0.4, "hold": 0.6, "hold_at": 0.3, "dmg": 300.0, "reach": 2.6, "arc": 50.0, "lunge": 14.0, "lunge_t": [0.45, 0.72], "range": [7.0, 18.0], "cooldown": 8.0, "snd": "dog-1"}))]}
		"aschekoloss":
			var a0 = _type("brute")
			a0.merge({"name": "Der Aschekoloss", "title": "Der Aschekoloss", "miniboss": true, "hp": 2800.0, "poise": 220.0, "runes": 6500, "scale": 1.95, "radius": 1.0, "height": 3.5, "cracks": true, "sight": 16.0, 
				"outfit": ["hump_spikes", "skirt_tatter", "chest_ribs"], "override": {"cloth": "black", "bone": "ember", "iron": "ember"}, "body": "black", "weapon": "w_maul", "weapon_scale": 1.0}, true)
			a0.attacks.append(red(H("Spell_Double_Enter", [0.45, 0.55], {"wind": 0.3, "hold": 0.6, "hold_at": 0.3, "dmg": 0.0, "shock": [12.0, 230.0], "range": [0.0, 10.0], "cooldown": 10.0, "trail": false, "snd": "roar-1"})))
			return a0
		"frostwaechter":
			var f0 = _type("knight")
			f0.merge({"name": "Der Frostwächter", "title": "Der Frostwächter", "miniboss": true, "hp": 2600.0, "poise": 190.0, "runes": 7500, "scale": 1.55, "radius": 0.72, "height": 2.85, 
				"outfit": ["helm_frost", "chest_plate", "belt_king", "skirt_white", "pauldron_frost", "arm_upper_plate", "vambrace_plate", "gauntlet_plate", "cuisse_plate", "greave_plate", "boot_plate", "mantle_white"], 
				"override": {"gold": "ice", "steel": "ice"}, "body": "cloth_blue", "weapon": "w_frostblade", "weapon_scale": 1.45, "bm": [["spine_03", "frost_shards", Vector3(0, 0.1, -0.1), 1.0]]}, true)
			f0.attacks.append(red(H("Sword_GroundPound", [0.28, 0.42], {"wind": 0.25, "dmg": 260.0, "reach": 3.0, "arc": 180.0, "leap": 4.5, "shock": [8.0, 160.0], "shock_col": Color(0.55, 0.85, 1.0), "range": [3.0, 13.0], "cooldown": 8.0})))
			return f0
	return {}
