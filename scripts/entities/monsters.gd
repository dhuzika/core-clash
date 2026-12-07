class_name Monsters
## Every monster, as data. Stats scale with level:
##   hp  = (30 + 10 * (level - 1)) * hp
##   dmg = (5 + 1.2 * (level - 1)) * dmg      (per attack, times the attack's own "dmg")
##
## temper:  passive (runs away)  |  neutral (fights back when hit)  |  hostile
## attacks: tried in order, each with its own cooldown ("cd"). Types:
##   bite        cone in front           reach, cone, [effect]
##   lunge       dash through you        speed, time
##   charge      long dash; hitting a wall/tree stuns it        speed, time, stun
##   shoot       projectile              style, speed, range, [effect]
##   slam        circle around itself    radius
##   aoe_target  circle where you stood  radius, [effect]
##   heal        heals a hurt ally       amount (fraction of max hp), range
##   howl        buffs nearby allies     radius
## traits: split, regen, enrage, hit_run, flee_low, quills, disguise, teleport, burn_day, keep_away
## habitat: multipliers when the spawn spot is near "water", in "dense" trees, "open", near an "anthill"
## party:   a group spawned together: [kind, min, max, min_level]

const MONSTERS := {
	# ------------------------------------------------------------ calm critters
	"frog": {"name": "Frog", "lvl": [1, 1], "hp": 0.25, "dmg": 0.0, "speed": 60.0, "radius": 6.0, "scale": 0.8,
		"temper": "passive", "rarity": 8.0, "habitat": {"water": 5.0, "dense": 0.4}, "group": [1, 3], "xp": 0.3,
		"drops": [["frog_leg", 1, 2, 1.0]]},
	"squirrel": {"name": "Squirrel", "lvl": [1, 2], "hp": 0.3, "dmg": 0.0, "speed": 165.0, "radius": 5.0, "scale": 0.6,
		"temper": "passive", "rarity": 8.0, "habitat": {"dense": 2.5, "open": 0.5}, "xp": 0.35,
		"drops": [["squirrel_pelt", 1, 1, 0.85], ["raw_meat", 1, 1, 0.4], ["berries", 1, 2, 0.2]]},
	"turkey": {"name": "Turkey", "lvl": [1, 3], "hp": 0.5, "dmg": 0.0, "speed": 95.0, "radius": 7.0, "scale": 0.85,
		"temper": "passive", "rarity": 6.0, "habitat": {"open": 2.5, "dense": 0.4}, "group": [2, 4], "xp": 0.4,
		"drops": [["turkey_drumstick", 1, 2, 1.0], ["turkey_feather", 2, 4, 1.0]]},
	"deer": {"name": "Deer", "lvl": [2, 5], "hp": 0.8, "dmg": 0.0, "speed": 150.0, "radius": 9.0, "scale": 1.15,
		"temper": "passive", "rarity": 5.0, "habitat": {"open": 2.5, "dense": 0.6}, "group": [2, 4], "xp": 0.6,
		"drops": [["hide", 1, 2, 0.9], ["raw_meat", 2, 3, 1.0]]},
	# ------------------------------------------------------------ neutral beasts
	"boar": {"name": "Boar", "lvl": [3, 9], "hp": 1.4, "dmg": 1.2, "speed": 100.0, "radius": 9.0,
		"temper": "neutral", "aggro": 220.0, "rarity": 6.0, "habitat": {"dense": 1.3}, "xp": 1.1,
		"attacks": [
			{"type": "charge", "trigger": 170.0, "windup": 0.75, "recover": 0.9, "cd": 4.0, "speed": 330.0, "time": 0.6, "stun": 2.2, "dmg": 1.4},
			{"type": "bite", "trigger": 26.0, "windup": 0.4, "recover": 0.6, "reach": 40.0, "cone": 50.0},
		],
		"drops": [["boar_tusk", 1, 2, 0.7], ["boar_hide", 1, 1, 0.8], ["raw_meat", 2, 3, 1.0]]},
	"porcupine": {"name": "Porcupine", "lvl": [5, 10], "hp": 1.3, "dmg": 1.0, "speed": 55.0, "radius": 8.0, "scale": 0.85,
		"temper": "neutral", "aggro": 160.0, "rarity": 4.0, "habitat": {"dense": 1.5}, "xp": 1.2,
		"attacks": [{"type": "bite", "trigger": 24.0, "windup": 0.45, "recover": 0.6, "reach": 36.0, "cone": 50.0}],
		"traits": {"quills": {"radius": 62.0, "dmg": 1.3, "cd": 2.5}},
		"drops": [["porcupine_quill", 3, 6, 1.0], ["raw_meat", 1, 1, 0.4]]},
	"black_bear": {"name": "Black Bear", "lvl": [10, 16], "hp": 2.6, "dmg": 1.5, "speed": 95.0, "radius": 12.0, "scale": 1.4,
		"temper": "neutral", "aggro": 240.0, "rarity": 3.0, "habitat": {"dense": 1.6}, "xp": 2.5,
		"attacks": [
			{"type": "slam", "trigger": 34.0, "windup": 0.75, "recover": 1.0, "cd": 3.0, "radius": 56.0, "dmg": 1.4},
			{"type": "bite", "trigger": 30.0, "windup": 0.4, "recover": 0.5, "reach": 46.0, "cone": 55.0},
		],
		"traits": {"enrage": 0.3}, "drops": [["bear_hide", 1, 2, 1.0], ["bear_claw", 1, 2, 0.6], ["raw_meat", 3, 5, 1.0]]},
	"unicorn": {"name": "Unicorn", "lvl": [15, 22], "hp": 2.2, "dmg": 1.6, "speed": 155.0, "radius": 10.0, "scale": 1.35,
		"temper": "neutral", "aggro": 260.0, "rarity": 0.6, "habitat": {"open": 2.0}, "xp": 4.0,
		"attacks": [{"type": "charge", "trigger": 190.0, "windup": 0.55, "recover": 0.7, "cd": 3.0, "speed": 430.0, "time": 0.45, "stun": 1.0, "dmg": 1.3}],
		"traits": {"flee_low": 0.35}, "drops": [["unicorn_hair", 2, 4, 1.0], ["unicorn_horn", 1, 1, 0.35], ["gem", 1, 1, 0.3]]},
	# ------------------------------------------------------------ hostile
	"slime": {"name": "Slime", "lvl": [1, 8], "hp": 0.9, "dmg": 0.9, "speed": 55.0, "radius": 9.0,
		"temper": "hostile", "aggro": 170.0, "rarity": 8.0, "xp": 0.8, "tints": [[0.45, 0.9, 0.4], [0.45, 0.65, 1.0]],
		"attacks": [{"type": "lunge", "trigger": 70.0, "windup": 0.6, "recover": 0.9, "speed": 300.0, "time": 0.26}],
		"drops": [["gel", 1, 3, 1.0]]},
	"big_slime": {"name": "Big Slime", "sheet": "slime", "lvl": [5, 10], "hp": 2.2, "dmg": 1.2, "speed": 45.0, "radius": 13.0, "scale": 1.6,
		"temper": "hostile", "aggro": 170.0, "rarity": 2.5, "xp": 1.6, "tints": [[0.4, 0.8, 0.35], [0.4, 0.55, 0.95]],
		"attacks": [{"type": "lunge", "trigger": 80.0, "windup": 0.8, "recover": 1.1, "speed": 260.0, "time": 0.32, "dmg": 1.2}],
		"traits": {"split": ["slime", 3]}, "drops": [["gel", 3, 6, 1.0], ["slime_core", 1, 1, 0.25]]},
	"fox": {"name": "Fox", "lvl": [2, 6], "hp": 0.7, "dmg": 0.8, "speed": 128.0, "radius": 7.0, "scale": 0.85,
		"temper": "hostile", "aggro": 190.0, "rarity": 6.0, "habitat": {"dense": 1.2}, "xp": 0.8,
		"attacks": [{"type": "bite", "trigger": 26.0, "windup": 0.3, "recover": 0.2, "reach": 40.0, "cone": 50.0}],
		"traits": {"hit_run": 1.3}, "drops": [["fox_pelt", 1, 1, 0.8], ["fox_tail", 1, 1, 0.12], ["raw_meat", 1, 1, 0.4]]},
	"owl": {"name": "Owl", "lvl": [3, 6], "hp": 0.6, "dmg": 0.9, "speed": 95.0, "radius": 7.0, "scale": 0.85, "night": true,
		"temper": "hostile", "aggro": 240.0, "rarity": 5.0, "habitat": {"dense": 2.0}, "xp": 0.8,
		"attacks": [{"type": "lunge", "trigger": 150.0, "windup": 0.55, "recover": 1.2, "speed": 380.0, "time": 0.42}], "drops": [["owl_feather", 2, 4, 1.0], ["owl_eye", 1, 1, 0.15]]},
	"salamander": {"name": "Salamander", "lvl": [4, 9], "hp": 0.8, "dmg": 1.0, "speed": 72.0, "radius": 8.0,
		"temper": "hostile", "aggro": 210.0, "rarity": 4.0, "habitat": {"water": 6.0}, "xp": 1.0,
		"attacks": [{"type": "shoot", "trigger": 210.0, "windup": 0.6, "recover": 1.2, "style": "fire", "speed": 260.0, "range": 250.0, "radius": 6.0, "color": [1.0, 0.45, 0.15]}],
		"traits": {"keep_away": 90.0}, "drops": [["salamander_scale", 1, 3, 0.9], ["fire_gland", 1, 1, 0.15]]},
	"wolf": {"name": "Wolf", "lvl": [4, 10], "hp": 1.0, "dmg": 1.0, "speed": 112.0, "radius": 9.0,
		"temper": "hostile", "aggro": 230.0, "rarity": 7.0, "habitat": {"open": 1.5}, "xp": 1.0,
		"party": [["wolf", 2, 4, 0], ["dire_wolf", 0, 1, 14]],
		"attacks": [{"type": "bite", "trigger": 30.0, "windup": 0.42, "recover": 0.55, "reach": 46.0, "cone": 55.0}],
		"drops": [["wolf_pelt", 1, 1, 0.8], ["wolf_fang", 1, 2, 0.5], ["raw_meat", 1, 2, 1.0]]},
	"monkey": {"name": "Monkey", "lvl": [5, 10], "hp": 0.7, "dmg": 0.8, "speed": 120.0, "radius": 8.0, "scale": 0.8,
		"temper": "hostile", "aggro": 220.0, "rarity": 4.0, "habitat": {"dense": 4.0, "open": 0.2}, "group": [2, 4], "xp": 0.9,
		"attacks": [{"type": "shoot", "trigger": 200.0, "windup": 0.45, "recover": 1.4, "style": "rock", "speed": 300.0, "range": 240.0, "radius": 5.0, "color": [0.6, 0.45, 0.3]}],
		"traits": {"keep_away": 110.0}, "drops": [["monkey_tail", 1, 1, 0.5], ["monkey_hide", 1, 1, 0.6], ["raw_meat", 1, 1, 0.5], ["berries", 1, 3, 0.4]]},
	"zombie": {"name": "Zombie", "lvl": [5, 12], "alert": 1.2, "hp": 1.3, "dmg": 1.0, "speed": 48.0, "radius": 8.0, "night": true,
		"temper": "hostile", "aggro": 260.0, "rarity": 10.0, "group": [2, 4], "xp": 1.0,
		"attacks": [{"type": "bite", "trigger": 26.0, "windup": 0.55, "recover": 0.8, "reach": 40.0, "cone": 55.0, "effect": {"slow": 1.5}}],
		"traits": {"burn_day": true}, "drops": [["rotten_flesh", 1, 2, 0.7], ["zombie_brain", 1, 1, 0.15]]},
	"huge_ant": {"name": "Huge Ant", "lvl": [6, 12], "hp": 0.7, "dmg": 0.8, "speed": 108.0, "radius": 7.0, "scale": 0.85,
		"temper": "hostile", "aggro": 200.0, "rarity": 2.0, "habitat": {"anthill": 14.0}, "group": [3, 6], "xp": 0.7,
		"attacks": [{"type": "bite", "trigger": 24.0, "windup": 0.35, "recover": 0.5, "reach": 36.0, "cone": 50.0}], "drops": [["ant_powder", 1, 3, 0.9]]},
	"goblin": {"name": "Goblin", "lvl": [6, 14], "hp": 0.9, "dmg": 0.9, "speed": 102.0, "radius": 7.0, "scale": 0.8,
		"temper": "hostile", "aggro": 240.0, "rarity": 5.0, "xp": 1.0,
		"party": [["goblin", 1, 3, 0], ["goblin_archer", 1, 2, 0], ["goblin_shaman", 0, 1, 8], ["goblin_brute", 0, 1, 12]],
		"attacks": [{"type": "bite", "trigger": 26.0, "windup": 0.35, "recover": 0.5, "reach": 38.0, "cone": 50.0}],
		"drops": [["copper_ore", 1, 3, 0.4], ["iron_ore", 1, 2, 0.15], ["coins", 1, 4, 0.3], ["goblin_dagger", 1, 1, 0.08], ["gem", 1, 1, 0.02]]},
	"goblin_archer": {"name": "Goblin Archer", "lvl": [6, 14], "hp": 0.7, "dmg": 0.9, "speed": 96.0, "radius": 7.0, "scale": 0.8,
		"temper": "hostile", "aggro": 260.0, "rarity": 0.0, "xp": 1.0,
		"attacks": [{"type": "shoot", "trigger": 240.0, "windup": 0.65, "recover": 1.1, "style": "arrow", "speed": 290.0, "range": 300.0, "radius": 4.0}],
		"traits": {"keep_away": 130.0}, "drops": [["old_arrows", 2, 5, 0.4], ["turkey_feather", 1, 3, 0.3], ["copper_ore", 1, 2, 0.25], ["goblin_shortbow", 1, 1, 0.06]]},
	"goblin_shaman": {"name": "Goblin Shaman", "lvl": [8, 16], "hp": 0.8, "dmg": 0.7, "speed": 90.0, "radius": 7.0, "scale": 0.8,
		"temper": "hostile", "aggro": 260.0, "rarity": 0.0, "xp": 1.6,
		"attacks": [
			{"type": "heal", "trigger": 9999.0, "windup": 0.9, "recover": 0.6, "cd": 5.0, "amount": 0.3, "range": 220.0},
			{"type": "shoot", "trigger": 230.0, "windup": 0.6, "recover": 1.2, "style": "orb", "speed": 230.0, "range": 280.0, "radius": 6.0, "color": [0.4, 1.0, 0.5]},
		],
		"traits": {"keep_away": 150.0}, "drops": [["goblin_charm", 1, 1, 0.25], ["lesser_heal_potion", 1, 1, 0.2], ["ant_powder", 1, 2, 0.15], ["fairy_dust", 1, 1, 0.08]]},
	"goblin_brute": {"name": "Goblin Brute", "lvl": [12, 18], "hp": 2.4, "dmg": 1.5, "speed": 80.0, "radius": 11.0, "scale": 1.35,
		"temper": "hostile", "aggro": 240.0, "rarity": 0.0, "xp": 2.4,
		"attacks": [{"type": "slam", "trigger": 40.0, "windup": 0.85, "recover": 1.0, "radius": 58.0, "dmg": 1.3}], "drops": [["iron_ore", 1, 3, 0.45], ["coins", 3, 8, 0.4], ["brute_club", 1, 1, 0.18], ["iron_ore", 2, 2, 0.12]]},
	"bandit": {"name": "Bandit", "lvl": [8, 15], "hp": 1.1, "dmg": 1.1, "speed": 110.0, "radius": 8.0,
		"temper": "hostile", "aggro": 250.0, "rarity": 3.0, "xp": 1.2,
		"party": [["bandit", 1, 2, 0], ["bandit_archer", 1, 1, 0]],
		"attacks": [{"type": "bite", "trigger": 28.0, "windup": 0.35, "recover": 0.45, "reach": 40.0, "cone": 50.0}],
		"drops": [["coins", 3, 12, 0.9], ["copper_ore", 2, 4, 0.25], ["lesser_heal_potion", 1, 1, 0.15], ["blast_powder", 1, 2, 0.2]]},
	"bandit_archer": {"name": "Bandit Archer", "lvl": [8, 15], "hp": 0.9, "dmg": 1.1, "speed": 105.0, "radius": 8.0,
		"temper": "hostile", "aggro": 270.0, "rarity": 0.0, "xp": 1.2,
		"attacks": [{"type": "shoot", "trigger": 260.0, "windup": 0.7, "recover": 1.0, "style": "arrow", "speed": 310.0, "range": 320.0, "radius": 4.0}],
		"traits": {"keep_away": 140.0}, "drops": [["coins", 2, 8, 0.85], ["old_arrows", 2, 6, 0.5], ["turkey_feather", 1, 2, 0.25]]},
	"bandit_chief": {"name": "Bandit Chief", "lvl": [12, 18], "hp": 2.6, "dmg": 1.4, "speed": 108.0, "radius": 9.0, "scale": 1.15,
		"temper": "hostile", "aggro": 260.0, "rarity": 0.0, "xp": 3.0,
		"attacks": [
			{"type": "lunge", "trigger": 120.0, "windup": 0.5, "recover": 0.6, "cd": 4.0, "speed": 400.0, "time": 0.3, "dmg": 1.3},
			{"type": "bite", "trigger": 28.0, "windup": 0.3, "recover": 0.4, "reach": 44.0, "cone": 60.0},
		],
		"drops": [["coins", 20, 45, 1.0], ["iron_ore", 2, 6, 0.7], ["lesser_heal_potion", 1, 2, 0.6], ["chief_saber", 1, 1, 0.25]]},
	"skeleton": {"name": "Skeleton", "lvl": [8, 14], "hp": 1.1, "dmg": 1.1, "speed": 78.0, "radius": 8.0, "night": true,
		"temper": "hostile", "aggro": 260.0, "rarity": 6.0, "xp": 1.1,
		"party": [["skeleton", 1, 2, 0], ["skeleton_archer", 1, 1, 0]],
		"attacks": [{"type": "bite", "trigger": 28.0, "windup": 0.45, "recover": 0.6, "reach": 42.0, "cone": 55.0}],
		"traits": {"burn_day": true}, "drops": [["bone", 2, 4, 1.0], ["skull", 1, 1, 0.2], ["copper_ore", 2, 2, 0.1]]},
	"skeleton_archer": {"name": "Skeleton Archer", "lvl": [8, 14], "hp": 0.9, "dmg": 1.1, "speed": 72.0, "radius": 8.0, "night": true,
		"temper": "hostile", "aggro": 300.0, "rarity": 0.0, "xp": 1.1,
		"attacks": [{"type": "shoot", "trigger": 250.0, "windup": 0.75, "recover": 1.1, "style": "arrow", "speed": 290.0, "range": 330.0, "radius": 4.0}],
		"traits": {"keep_away": 110.0, "burn_day": true}, "drops": [["bone", 1, 3, 1.0], ["old_arrows", 3, 6, 0.6], ["skull", 1, 1, 0.15]]},
	"fairy": {"name": "Fairy", "lvl": [8, 14], "hp": 0.6, "dmg": 1.0, "speed": 125.0, "radius": 7.0, "scale": 0.9,
		"temper": "hostile", "aggro": 230.0, "rarity": 1.5, "habitat": {"open": 1.5}, "xp": 1.8,
		"attacks": [{"type": "shoot", "trigger": 230.0, "windup": 0.5, "recover": 0.9, "style": "orb", "speed": 240.0, "range": 280.0, "radius": 6.0, "color": [1.0, 0.5, 0.9]}],
		"traits": {"teleport": 4.0, "keep_away": 120.0}, "drops": [["fairy_dust", 1, 3, 1.0], ["fairy_wing", 1, 1, 0.2], ["gem", 1, 1, 0.1]]},
	"giant_spider": {"name": "Giant Spider", "lvl": [10, 16], "hp": 1.5, "dmg": 1.2, "speed": 98.0, "radius": 11.0, "scale": 1.25,
		"temper": "hostile", "aggro": 230.0, "rarity": 4.0, "habitat": {"dense": 4.0, "open": 0.3}, "xp": 1.6,
		"attacks": [
			{"type": "shoot", "trigger": 220.0, "windup": 0.55, "recover": 0.6, "cd": 4.0, "style": "web", "speed": 240.0, "range": 260.0, "radius": 7.0, "dmg": 0.4, "effect": {"slow": 2.2}},
			{"type": "bite", "trigger": 30.0, "windup": 0.4, "recover": 0.5, "reach": 44.0, "cone": 55.0},
		], "drops": [["spider_silk", 2, 4, 1.0], ["venom_sac", 1, 1, 0.4]]},
	"dire_wolf": {"name": "Dire Wolf", "lvl": [14, 20], "alert": 0.6, "hp": 2.0, "dmg": 1.4, "speed": 118.0, "radius": 11.0, "scale": 1.3,
		"temper": "hostile", "aggro": 260.0, "rarity": 1.5, "habitat": {"open": 1.5}, "xp": 2.4,
		"party": [["dire_wolf", 1, 1, 0], ["wolf", 2, 4, 0]],
		"attacks": [
			{"type": "howl", "trigger": 9999.0, "windup": 0.8, "recover": 0.4, "cd": 14.0, "radius": 230.0},
			{"type": "bite", "trigger": 32.0, "windup": 0.4, "recover": 0.5, "reach": 50.0, "cone": 55.0},
		],
		"drops": [["dire_wolf_pelt", 1, 1, 0.9], ["dire_fang", 1, 2, 0.6], ["raw_meat", 2, 3, 1.0]]},
	# ------------------------------------------------------------ rare elites (deep forest)
	"troll": {"name": "Troll", "lvl": [18, 24], "hp": 4.5, "dmg": 1.8, "speed": 85.0, "radius": 13.0, "scale": 1.6,
		"temper": "hostile", "aggro": 250.0, "rarity": 0.8, "xp": 6.0,
		"attacks": [
			{"type": "slam", "trigger": 44.0, "windup": 0.9, "recover": 1.0, "cd": 3.0, "radius": 66.0, "dmg": 1.4},
			{"type": "bite", "trigger": 36.0, "windup": 0.5, "recover": 0.6, "reach": 54.0, "cone": 60.0},
		],
		"traits": {"regen": 0.035, "regen_block": 3.0}, "drops": [["troll_blood", 1, 2, 0.7], ["iron_ore", 4, 8, 0.6], ["troll_club", 1, 1, 0.2], ["gem", 1, 1, 0.3]]},
	"ent": {"name": "Ent", "lvl": [18, 25], "hp": 4.0, "dmg": 1.5, "speed": 62.0, "radius": 13.0, "scale": 1.7,
		"temper": "hostile", "aggro": 240.0, "rarity": 1.0, "habitat": {"dense": 5.0, "open": 0.1}, "xp": 6.0,
		"attacks": [
			{"type": "aoe_target", "trigger": 230.0, "windup": 1.0, "recover": 0.6, "cd": 6.0, "radius": 42.0, "dmg": 0.6, "effect": {"root": 1.6}, "color": [0.4, 0.9, 0.3]},
			{"type": "slam", "trigger": 44.0, "windup": 0.8, "recover": 0.9, "radius": 60.0, "dmg": 1.3},
		],
		"traits": {"disguise": true}, "drops": [["living_bark", 2, 4, 1.0], ["heartwood", 1, 3, 1.0], ["ent_sap", 1, 2, 0.6], ["hardwood", 2, 4, 1.0]]},
	"werewolf": {"name": "Werewolf", "lvl": [20, 25], "alert": 0.35, "hp": 3.0, "dmg": 1.7, "speed": 138.0, "radius": 10.0, "scale": 1.35, "night": true,
		"temper": "hostile", "aggro": 300.0, "rarity": 1.7, "xp": 6.0,
		"attacks": [
			{"type": "lunge", "trigger": 130.0, "windup": 0.35, "recover": 0.4, "cd": 2.5, "speed": 430.0, "time": 0.3, "dmg": 1.2},
			{"type": "bite", "trigger": 30.0, "windup": 0.28, "recover": 0.3, "reach": 48.0, "cone": 60.0},
		],
		"traits": {"burn_day": true}, "drops": [["werewolf_hide", 1, 2, 1.0], ["werewolf_fang", 1, 2, 0.7], ["werewolf_claw", 1, 1, 0.35]]},
	"cyclops": {"name": "Cyclops", "lvl": [22, 25], "hp": 6.0, "dmg": 2.2, "speed": 75.0, "radius": 15.0, "scale": 2.0,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.3, "habitat": {"open": 2.0}, "xp": 9.0,
		"attacks": [
			{"type": "aoe_target", "trigger": 330.0, "windup": 1.2, "recover": 0.8, "cd": 5.0, "radius": 70.0, "dmg": 1.6, "color": [0.75, 0.6, 0.45]},
			{"type": "slam", "trigger": 50.0, "windup": 0.9, "recover": 1.0, "radius": 72.0, "dmg": 1.4},
		],
		"drops": [["huge_club", 1, 1, 1.0], ["cyclops_eye", 1, 1, 0.4], ["gem", 1, 3, 1.0], ["iron_ore", 6, 10, 1.0]]},
	# ============================================================ SNOW biome (levels 25-50): only spawn in the snow
	# "biome": a biome with its own roster only spawns those creatures (see Spawner.pick_for)
	"snow_hare": {"name": "Snow Hare", "biome": "snow", "lvl": [25, 28], "hp": 0.3, "dmg": 0.0, "speed": 175.0, "radius": 5.0, "scale": 0.65,
		"temper": "passive", "rarity": 8.0, "habitat": {"open": 1.5}, "group": [1, 3], "xp": 0.35,
		"drops": [["snow_hare_fur", 1, 2, 1.0], ["raw_meat", 1, 1, 0.5]]},
	"caribou": {"name": "Caribou", "biome": "snow", "lvl": [26, 32], "hp": 0.9, "dmg": 0.0, "speed": 150.0, "radius": 9.0, "scale": 1.2,
		"temper": "passive", "rarity": 6.0, "habitat": {"open": 2.0}, "group": [2, 4], "xp": 0.6,
		"drops": [["caribou_hide", 1, 2, 0.9], ["raw_meat", 2, 3, 1.0], ["antler", 1, 1, 0.45]]},
	"musk_ox": {"name": "Musk Ox", "biome": "snow", "lvl": [28, 36], "hp": 1.8, "dmg": 1.3, "speed": 92.0, "radius": 11.0, "scale": 1.35,
		"temper": "neutral", "aggro": 220.0, "rarity": 5.0, "habitat": {"open": 1.5}, "group": [1, 3], "xp": 1.3,
		"attacks": [
			{"type": "charge", "trigger": 180.0, "windup": 0.8, "recover": 0.9, "cd": 4.5, "speed": 340.0, "time": 0.6, "stun": 2.0, "dmg": 1.5},
			{"type": "bite", "trigger": 30.0, "windup": 0.45, "recover": 0.6, "reach": 44.0, "cone": 50.0},
		],
		"drops": [["thick_wool", 1, 3, 1.0], ["ox_horn", 1, 1, 0.5], ["raw_meat", 2, 4, 1.0]]},
	"polar_bear": {"name": "Polar Bear", "biome": "snow", "lvl": [34, 42], "hp": 2.8, "dmg": 1.6, "speed": 100.0, "radius": 13.0, "scale": 1.5,
		"temper": "neutral", "aggro": 250.0, "rarity": 3.0, "xp": 2.6,
		"attacks": [
			{"type": "slam", "trigger": 36.0, "windup": 0.75, "recover": 1.0, "cd": 3.0, "radius": 60.0, "dmg": 1.5},
			{"type": "bite", "trigger": 30.0, "windup": 0.4, "recover": 0.5, "reach": 48.0, "cone": 55.0},
		],
		"traits": {"enrage": 0.3}, "drops": [["polar_pelt", 1, 2, 1.0], ["bear_claw", 1, 2, 0.6], ["raw_meat", 3, 5, 1.0]]},
	"mammoth": {"name": "Mammoth", "biome": "snow", "lvl": [40, 48], "hp": 6.5, "dmg": 2.0, "speed": 80.0, "radius": 17.0, "scale": 2.3,
		"temper": "neutral", "aggro": 280.0, "rarity": 0.5, "habitat": {"open": 2.0}, "xp": 8.0,
		"attacks": [
			{"type": "charge", "trigger": 220.0, "windup": 1.0, "recover": 1.1, "cd": 5.0, "speed": 360.0, "time": 0.7, "stun": 2.0, "dmg": 1.8},
			{"type": "slam", "trigger": 50.0, "windup": 0.9, "recover": 1.0, "radius": 80.0, "dmg": 1.5},
		],
		"drops": [["mammoth_tusk", 1, 2, 1.0], ["thick_wool", 3, 5, 1.0], ["raw_meat", 5, 8, 1.0], ["gem", 1, 1, 0.3]]},
	"snow_wolf": {"name": "Snow Wolf", "biome": "snow", "lvl": [27, 35], "alert": 0.8, "hp": 1.2, "dmg": 1.15, "speed": 125.0, "radius": 9.0, "scale": 1.05,
		"temper": "hostile", "aggro": 260.0, "rarity": 7.0, "habitat": {"open": 1.4}, "group": [2, 4], "xp": 1.2,
		"attacks": [
			{"type": "lunge", "trigger": 110.0, "windup": 0.5, "recover": 0.6, "cd": 3.5, "speed": 380.0, "time": 0.28, "dmg": 1.1},
			{"type": "bite", "trigger": 28.0, "windup": 0.35, "recover": 0.45, "reach": 42.0, "cone": 55.0, "effect": {"slow": 1.2}},
		],
		"drops": [["frost_pelt", 1, 1, 0.8], ["wolf_fang", 1, 2, 0.5], ["raw_meat", 1, 2, 0.8]]},
	"ice_slime": {"name": "Ice Slime", "sheet": "slime", "biome": "snow", "lvl": [25, 32], "hp": 1.0, "dmg": 1.0, "speed": 58.0, "radius": 10.0, "scale": 1.15,
		"temper": "hostile", "aggro": 180.0, "rarity": 7.0, "xp": 0.9, "tints": [[0.7, 0.9, 1.0], [0.85, 0.95, 1.0]],
		"attacks": [
			{"type": "shoot", "trigger": 160.0, "windup": 0.7, "recover": 0.9, "cd": 4.0, "style": "orb", "speed": 230.0, "range": 200.0, "radius": 6.0, "dmg": 0.6,
				"color": [0.7, 0.9, 1.0], "effect": {"slow": 1.5}},
			{"type": "lunge", "trigger": 70.0, "windup": 0.6, "recover": 0.9, "speed": 300.0, "time": 0.26},
		],
		"traits": {"split": ["ice_slime", 2]}, "drops": [["frost_gel", 1, 3, 1.0], ["ice_crystal", 1, 1, 0.15]]},
	"frost_imp": {"name": "Frost Imp", "biome": "snow", "lvl": [30, 38], "hp": 0.9, "dmg": 1.25, "speed": 120.0, "radius": 7.0, "scale": 0.85,
		"temper": "hostile", "aggro": 270.0, "rarity": 4.0, "xp": 1.5,
		"attacks": [{"type": "shoot", "trigger": 250.0, "windup": 0.5, "recover": 0.8, "style": "orb", "speed": 300.0, "range": 300.0, "radius": 6.0,
			"color": [0.6, 0.85, 1.0], "effect": {"slow": 1.5}}],
		"traits": {"teleport": 5.0, "keep_away": 130.0}, "drops": [["frost_essence", 1, 2, 0.8], ["ice_crystal", 1, 1, 0.3]]},
	"frost_raider": {"name": "Frost Raider", "biome": "snow", "lvl": [30, 40], "hp": 1.3, "dmg": 1.25, "speed": 112.0, "radius": 8.0,
		"temper": "hostile", "aggro": 260.0, "rarity": 2.5, "xp": 1.5,
		"party": [["frost_raider", 1, 2, 0], ["frost_raider_archer", 1, 1, 0]],
		"attacks": [
			{"type": "lunge", "trigger": 100.0, "windup": 0.5, "recover": 0.6, "cd": 4.0, "speed": 360.0, "time": 0.25, "dmg": 1.2},
			{"type": "bite", "trigger": 30.0, "windup": 0.4, "recover": 0.5, "reach": 44.0, "cone": 55.0},
		],
		"drops": [["coins", 8, 20, 0.9], ["iron_ore", 2, 4, 0.3], ["frost_pelt", 1, 1, 0.3], ["greater_heal_potion", 1, 1, 0.1]]},
	"frost_raider_archer": {"name": "Frost Raider Archer", "biome": "snow", "lvl": [30, 40], "hp": 1.0, "dmg": 1.2, "speed": 106.0, "radius": 8.0,
		"temper": "hostile", "aggro": 280.0, "rarity": 0.0, "xp": 1.5,
		"attacks": [{"type": "shoot", "trigger": 270.0, "windup": 0.7, "recover": 1.0, "style": "arrow", "speed": 330.0, "range": 330.0, "radius": 4.0,
			"effect": {"slow": 1.0}}],
		"traits": {"keep_away": 140.0}, "drops": [["coins", 6, 16, 0.85], ["old_arrows", 2, 6, 0.5], ["antler", 1, 1, 0.2]]},
	"ice_wraith": {"name": "Ice Wraith", "biome": "snow", "lvl": [32, 44], "undead": true, "night": true, "hp": 1.4, "dmg": 1.4, "speed": 105.0, "radius": 9.0, "scale": 1.1,
		"temper": "hostile", "aggro": 290.0, "rarity": 6.0, "xp": 1.8,
		"attacks": [
			{"type": "aoe_target", "trigger": 240.0, "windup": 0.9, "recover": 0.6, "cd": 5.0, "radius": 46.0, "dmg": 1.0, "effect": {"slow": 2.0}, "color": [0.6, 0.85, 1.0]},
			{"type": "bite", "trigger": 30.0, "windup": 0.4, "recover": 0.5, "reach": 44.0, "cone": 55.0},
		],
		"traits": {"burn_day": true, "teleport": 6.0, "light": [0.6, 0.85, 1.0]}, "drops": [["ectoplasm", 1, 2, 0.8], ["frost_essence", 1, 1, 0.6]]},
	"yeti": {"name": "Yeti", "biome": "snow", "lvl": [38, 46], "hp": 4.2, "dmg": 1.8, "speed": 95.0, "radius": 13.0, "scale": 1.7,
		"temper": "hostile", "aggro": 280.0, "rarity": 1.0, "xp": 6.0,
		"attacks": [
			{"type": "aoe_target", "trigger": 280.0, "windup": 1.0, "recover": 0.7, "cd": 5.0, "radius": 52.0, "dmg": 1.2, "effect": {"slow": 2.5}, "color": [0.9, 0.95, 1.0]},
			{"type": "slam", "trigger": 44.0, "windup": 0.8, "recover": 0.9, "cd": 3.0, "radius": 66.0, "dmg": 1.4},
			{"type": "bite", "trigger": 34.0, "windup": 0.45, "recover": 0.55, "reach": 52.0, "cone": 60.0},
		],
		"traits": {"regen": 0.02, "regen_block": 3.0}, "drops": [["yeti_fur", 1, 2, 1.0], ["ice_crystal", 1, 2, 0.6], ["raw_meat", 2, 4, 1.0]]},
	"frost_giant": {"name": "Frost Giant", "biome": "snow", "lvl": [46, 50], "hp": 7.0, "dmg": 2.4, "speed": 78.0, "radius": 16.0, "scale": 2.2,
		"temper": "hostile", "aggro": 330.0, "rarity": 0.25, "habitat": {"open": 1.5}, "xp": 11.0,
		"attacks": [
			{"type": "aoe_target", "trigger": 340.0, "windup": 1.2, "recover": 0.8, "cd": 5.0, "radius": 72.0, "dmg": 1.6, "effect": {"stun": 1.0, "slow": 2.0}, "color": [0.6, 0.85, 1.0]},
			{"type": "slam", "trigger": 52.0, "windup": 0.9, "recover": 1.0, "radius": 76.0, "dmg": 1.5, "effect": {"slow": 1.5}},
		],
		"drops": [["frost_giant_heart", 1, 1, 0.5], ["frostbrand", 1, 1, 0.2], ["ice_crystal", 3, 5, 1.0], ["gem", 1, 3, 1.0], ["iron_ore", 6, 10, 1.0]]},
	# ============================================================ DESERT biome (levels 25-50): only spawn in the desert
	"sand_lizard": {"name": "Sand Lizard", "biome": "desert", "lvl": [25, 28], "hp": 0.35, "dmg": 0.0, "speed": 170.0, "radius": 6.0, "scale": 0.7,
		"temper": "passive", "rarity": 8.0, "habitat": {"open": 1.5}, "group": [1, 3], "xp": 0.35,
		"drops": [["lizard_skin", 1, 2, 1.0], ["raw_meat", 1, 1, 0.4]]},
	"camel": {"name": "Camel", "biome": "desert", "lvl": [26, 32], "hp": 1.0, "dmg": 0.0, "speed": 135.0, "radius": 10.0, "scale": 1.35,
		"temper": "passive", "rarity": 5.0, "habitat": {"open": 2.0}, "group": [2, 3], "xp": 0.6,
		"drops": [["camel_hide", 1, 2, 1.0], ["raw_meat", 2, 4, 1.0]]},
	"sand_rhino": {"name": "Sand Rhino", "biome": "desert", "lvl": [30, 38], "hp": 2.4, "dmg": 1.5, "speed": 92.0, "radius": 13.0, "scale": 1.5,
		"temper": "neutral", "aggro": 230.0, "rarity": 3.5, "habitat": {"open": 1.5}, "xp": 2.0,
		"attacks": [
			{"type": "charge", "trigger": 200.0, "windup": 0.8, "recover": 1.0, "cd": 4.5, "speed": 370.0, "time": 0.65, "stun": 2.2, "dmg": 1.7},
			{"type": "bite", "trigger": 32.0, "windup": 0.45, "recover": 0.6, "reach": 48.0, "cone": 50.0},
		],
		"traits": {"armored": 0.25}, "drops": [["rhino_hide", 1, 2, 1.0], ["rhino_horn", 1, 1, 0.5], ["raw_meat", 3, 5, 1.0]]},
	"jackal": {"name": "Jackal", "biome": "desert", "lvl": [25, 32], "alert": 0.8, "hp": 0.95, "dmg": 1.05, "speed": 135.0, "radius": 8.0, "scale": 0.95,
		"temper": "hostile", "aggro": 250.0, "rarity": 7.0, "habitat": {"open": 1.3}, "group": [3, 5], "xp": 1.0,
		"attacks": [{"type": "bite", "trigger": 28.0, "windup": 0.32, "recover": 0.4, "reach": 40.0, "cone": 55.0, "effect": {"poison": 3.0}}],
		"traits": {"hit_run": 0.8}, "drops": [["jackal_pelt", 1, 1, 0.8], ["raw_meat", 1, 1, 0.6]]},
	"vulture": {"name": "Vulture", "biome": "desert", "lvl": [28, 34], "hp": 0.9, "dmg": 1.1, "speed": 130.0, "radius": 8.0, "scale": 1.1,
		"temper": "hostile", "aggro": 260.0, "rarity": 4.0, "habitat": {"open": 1.6}, "group": [1, 3], "xp": 1.1,
		"attacks": [
			{"type": "lunge", "trigger": 150.0, "windup": 0.5, "recover": 0.7, "cd": 3.0, "speed": 400.0, "time": 0.3, "dmg": 1.2},
			{"type": "bite", "trigger": 26.0, "windup": 0.35, "recover": 0.5, "reach": 38.0, "cone": 55.0},
		],
		"traits": {"hit_run": 1.0, "flee_low": 0.25}, "drops": [["vulture_feather", 1, 3, 1.0], ["bone", 1, 2, 0.4]]},
	"giant_scarab": {"name": "Giant Scarab", "biome": "desert", "lvl": [28, 36], "hp": 1.6, "dmg": 1.15, "speed": 80.0, "radius": 10.0, "scale": 1.1,
		"temper": "hostile", "aggro": 200.0, "rarity": 5.0, "xp": 1.3,
		"attacks": [
			{"type": "charge", "trigger": 140.0, "windup": 0.7, "recover": 0.8, "cd": 4.0, "speed": 300.0, "time": 0.5, "stun": 1.0, "dmg": 1.2},
			{"type": "bite", "trigger": 28.0, "windup": 0.4, "recover": 0.5, "reach": 40.0, "cone": 50.0},
		],
		"traits": {"armored": 0.4}, "drops": [["scarab_shell", 1, 2, 1.0], ["gem", 1, 1, 0.08]]},
	"giant_scorpion": {"name": "Giant Scorpion", "biome": "desert", "lvl": [32, 40], "hp": 1.8, "dmg": 1.35, "speed": 100.0, "radius": 11.0, "scale": 1.3,
		"temper": "hostile", "aggro": 230.0, "rarity": 4.0, "xp": 1.7,
		"attacks": [
			{"type": "lunge", "trigger": 90.0, "windup": 0.55, "recover": 0.7, "cd": 3.5, "speed": 360.0, "time": 0.25, "dmg": 1.3, "effect": {"poison": 4.0}},
			{"type": "bite", "trigger": 30.0, "windup": 0.4, "recover": 0.5, "reach": 46.0, "cone": 50.0, "effect": {"poison": 3.0}},
		],
		"drops": [["scorpion_stinger", 1, 1, 0.7], ["scorpion_carapace", 1, 2, 1.0]]},
	"sand_raider": {"name": "Sand Raider", "biome": "desert", "lvl": [30, 40], "hp": 1.3, "dmg": 1.25, "speed": 115.0, "radius": 8.0,
		"temper": "hostile", "aggro": 260.0, "rarity": 2.5, "xp": 1.5,
		"party": [["sand_raider", 1, 2, 0], ["sand_raider_archer", 1, 1, 0]],
		"attacks": [
			{"type": "lunge", "trigger": 100.0, "windup": 0.45, "recover": 0.6, "cd": 4.0, "speed": 370.0, "time": 0.25, "dmg": 1.2},
			{"type": "bite", "trigger": 30.0, "windup": 0.35, "recover": 0.45, "reach": 44.0, "cone": 55.0, "effect": {"poison": 2.0}},
		],
		"drops": [["coins", 8, 20, 0.9], ["linen_wraps", 1, 2, 0.4], ["greater_heal_potion", 1, 1, 0.1]]},
	"sand_raider_archer": {"name": "Sand Raider Archer", "biome": "desert", "lvl": [30, 40], "hp": 1.0, "dmg": 1.2, "speed": 108.0, "radius": 8.0,
		"temper": "hostile", "aggro": 280.0, "rarity": 0.0, "xp": 1.5,
		"attacks": [{"type": "shoot", "trigger": 270.0, "windup": 0.65, "recover": 0.95, "style": "arrow", "speed": 340.0, "range": 330.0, "radius": 4.0}],
		"traits": {"keep_away": 150.0}, "drops": [["coins", 6, 16, 0.85], ["old_arrows", 2, 6, 0.5], ["vulture_feather", 1, 2, 0.3]]},
	"djinn": {"name": "Djinn", "biome": "desert", "lvl": [34, 42], "hp": 1.2, "dmg": 1.4, "speed": 115.0, "radius": 8.0, "scale": 1.05,
		"temper": "hostile", "aggro": 280.0, "rarity": 3.0, "xp": 1.8,
		"attacks": [
			{"type": "spray", "trigger": 240.0, "windup": 0.8, "recover": 0.9, "cd": 6.0, "count": 5, "spread": 60.0, "style": "orb", "speed": 260.0, "range": 280.0,
				"radius": 6.0, "dmg": 0.6, "color": [1.0, 0.55, 0.2], "effect": {"burn": 2.0}},
			{"type": "shoot", "trigger": 260.0, "windup": 0.5, "recover": 0.8, "style": "orb", "speed": 320.0, "range": 300.0, "radius": 6.0, "color": [1.0, 0.6, 0.25]},
		],
		"traits": {"teleport": 5.0, "keep_away": 140.0, "light": [1.0, 0.6, 0.3]}, "drops": [["djinn_essence", 1, 2, 0.8], ["gem", 1, 1, 0.12]]},
	"mummy": {"name": "Mummy", "biome": "desert", "lvl": [32, 44], "undead": true, "night": true, "hp": 1.7, "dmg": 1.35, "speed": 75.0, "radius": 9.0, "scale": 1.05,
		"temper": "hostile", "aggro": 230.0, "rarity": 8.0, "group": [1, 2], "xp": 1.7,
		"attacks": [
			{"type": "aoe_target", "trigger": 200.0, "windup": 1.0, "recover": 0.7, "cd": 6.0, "radius": 44.0, "dmg": 0.8, "effect": {"weaken": 4.0, "slow": 2.0}, "color": [0.8, 0.7, 0.4]},
			{"type": "bite", "trigger": 30.0, "windup": 0.5, "recover": 0.6, "reach": 44.0, "cone": 55.0},
		],
		"traits": {"burn_day": true}, "drops": [["linen_wraps", 1, 3, 1.0], ["bone", 1, 2, 0.5], ["coins", 5, 15, 0.5]]},
	"basilisk": {"name": "Basilisk", "biome": "desert", "lvl": [38, 46], "hp": 4.0, "dmg": 1.8, "speed": 90.0, "radius": 13.0, "scale": 1.6,
		"temper": "hostile", "aggro": 280.0, "rarity": 1.0, "xp": 6.0,
		"attacks": [
			{"type": "shoot", "trigger": 280.0, "windup": 1.0, "recover": 0.8, "cd": 6.0, "style": "orb", "speed": 260.0, "range": 300.0, "radius": 8.0, "dmg": 0.8,
				"color": [0.6, 1.0, 0.5], "effect": {"stun": 1.2}},
			{"type": "bite", "trigger": 34.0, "windup": 0.45, "recover": 0.55, "reach": 52.0, "cone": 55.0, "effect": {"poison": 4.0}},
		],
		"traits": {"armored": 0.2}, "drops": [["basilisk_scale", 1, 3, 1.0], ["gem", 1, 1, 0.3], ["raw_meat", 2, 4, 1.0]]},
	"sphinx": {"name": "Sphinx", "biome": "desert", "lvl": [46, 50], "hp": 7.0, "dmg": 2.3, "speed": 105.0, "radius": 16.0, "scale": 2.1,
		"temper": "hostile", "aggro": 330.0, "rarity": 0.25, "habitat": {"open": 1.5}, "xp": 11.0,
		"attacks": [
			{"type": "summon", "trigger": 9999.0, "windup": 1.0, "recover": 0.6, "cd": 16.0, "kinds": ["jackal"], "count": 2, "max": 4},
			{"type": "aoe_target", "trigger": 340.0, "windup": 1.1, "recover": 0.8, "cd": 5.0, "radius": 70.0, "dmg": 1.6, "effect": {"slow": 2.0}, "color": [0.95, 0.8, 0.45]},
			{"type": "leap", "trigger": 220.0, "windup": 0.8, "recover": 0.8, "cd": 6.0, "radius": 70.0, "time": 0.45, "dmg": 1.6},
			{"type": "bite", "trigger": 40.0, "windup": 0.45, "recover": 0.6, "reach": 62.0, "cone": 60.0},
		],
		"drops": [["sphinx_heart", 1, 1, 0.5], ["sunblade", 1, 1, 0.2], ["gem", 2, 4, 1.0], ["coins", 40, 90, 1.0]]},
	# ============================================================ JUNGLE biome (levels 25-50): only spawn in the jungle
	"toucan": {"name": "Toucan", "biome": "jungle", "lvl": [25, 28], "hp": 0.35, "dmg": 0.0, "speed": 120.0, "radius": 6.0, "scale": 0.8,
		"temper": "passive", "rarity": 7.0, "habitat": {"dense": 2.0}, "group": [1, 3], "xp": 0.35,
		"drops": [["toucan_feather", 1, 3, 1.0], ["raw_meat", 1, 1, 0.3]]},
	"tapir": {"name": "Tapir", "biome": "jungle", "lvl": [26, 32], "hp": 1.0, "dmg": 0.0, "speed": 130.0, "radius": 9.0, "scale": 1.2,
		"temper": "passive", "rarity": 5.0, "habitat": {"water": 2.0, "dense": 1.2}, "group": [1, 3], "xp": 0.6,
		"drops": [["tapir_hide", 1, 2, 1.0], ["raw_meat", 2, 3, 1.0]]},
	"gorilla": {"name": "Gorilla", "biome": "jungle", "lvl": [32, 40], "hp": 2.4, "dmg": 1.5, "speed": 105.0, "radius": 11.0, "scale": 1.35,
		"temper": "neutral", "aggro": 230.0, "rarity": 3.5, "habitat": {"dense": 1.5}, "group": [1, 3], "xp": 2.0,
		"attacks": [
			{"type": "slam", "trigger": 38.0, "windup": 0.7, "recover": 0.9, "cd": 3.0, "radius": 58.0, "dmg": 1.4},
			{"type": "bite", "trigger": 30.0, "windup": 0.4, "recover": 0.5, "reach": 46.0, "cone": 55.0},
		],
		"traits": {"enrage": 0.35}, "drops": [["gorilla_fur", 1, 2, 1.0], ["raw_meat", 2, 3, 0.8]]},
	"crocodile": {"name": "Crocodile", "biome": "jungle", "lvl": [28, 36], "hp": 2.0, "dmg": 1.5, "speed": 85.0, "radius": 12.0, "scale": 1.3,
		"temper": "hostile", "aggro": 170.0, "rarity": 3.0, "habitat": {"water": 5.0, "dense": 0.4}, "xp": 1.7,
		"attacks": [
			{"type": "lunge", "trigger": 120.0, "windup": 0.45, "recover": 0.9, "cd": 4.0, "speed": 420.0, "time": 0.28, "dmg": 1.6, "effect": {"root": 0.8}},
			{"type": "bite", "trigger": 32.0, "windup": 0.5, "recover": 0.6, "reach": 50.0, "cone": 45.0},
		],
		"traits": {"armored": 0.25}, "drops": [["croc_scale", 1, 3, 1.0], ["raw_meat", 2, 3, 0.8]]},
	"jaguar": {"name": "Jaguar", "biome": "jungle", "lvl": [27, 35], "alert": 0.6, "hp": 1.2, "dmg": 1.3, "speed": 135.0, "radius": 9.0, "scale": 1.1,
		"temper": "hostile", "aggro": 260.0, "rarity": 5.0, "habitat": {"dense": 1.8}, "xp": 1.4,
		"attacks": [
			{"type": "leap", "trigger": 200.0, "windup": 0.6, "recover": 0.6, "cd": 5.0, "radius": 50.0, "time": 0.4, "dmg": 1.3},
			{"type": "bite", "trigger": 30.0, "windup": 0.32, "recover": 0.4, "reach": 44.0, "cone": 55.0, "effect": {"bleed": 3.0}},
		],
		"traits": {"hit_run": 0.9}, "drops": [["jaguar_pelt", 1, 1, 0.85], ["panther_fang", 1, 1, 0.3], ["raw_meat", 1, 2, 0.7]]},
	"dart_frog": {"name": "Poison Dart Frog", "biome": "jungle", "lvl": [25, 32], "hp": 0.6, "dmg": 1.0, "speed": 80.0, "radius": 6.0, "scale": 0.9,
		"temper": "hostile", "aggro": 200.0, "rarity": 6.0, "habitat": {"water": 3.0, "dense": 1.5}, "group": [2, 4], "xp": 0.8,
		"attacks": [{"type": "shoot", "trigger": 200.0, "windup": 0.6, "recover": 0.9, "style": "orb", "speed": 240.0, "range": 230.0, "radius": 5.0, "dmg": 0.6,
			"color": [0.6, 1.0, 0.3], "effect": {"poison": 4.0}}],
		"traits": {"keep_away": 90.0}, "drops": [["frog_venom", 1, 2, 1.0]]},
	"jungle_widow": {"name": "Jungle Widow", "biome": "jungle", "lvl": [30, 38], "hp": 1.6, "dmg": 1.35, "speed": 100.0, "radius": 11.0, "scale": 1.3,
		"temper": "hostile", "aggro": 230.0, "rarity": 4.0, "habitat": {"dense": 3.0}, "xp": 1.7,
		"attacks": [
			{"type": "shoot", "trigger": 220.0, "windup": 0.55, "recover": 0.6, "cd": 4.5, "style": "web", "speed": 250.0, "range": 260.0, "radius": 7.0, "dmg": 0.4,
				"effect": {"root": 1.2}},
			{"type": "bite", "trigger": 30.0, "windup": 0.4, "recover": 0.5, "reach": 46.0, "cone": 55.0, "effect": {"poison": 4.0}},
		],
		"drops": [["widow_silk", 1, 3, 1.0], ["frog_venom", 1, 1, 0.3]]},
	"man_eater": {"name": "Man-Eater Plant", "biome": "jungle", "lvl": [30, 40], "hp": 2.0, "dmg": 1.5, "speed": 0.0, "radius": 11.0, "scale": 1.3,
		"temper": "hostile", "aggro": 200.0, "rarity": 3.5, "habitat": {"dense": 2.5}, "xp": 1.6,
		"attacks": [
			{"type": "aoe_target", "trigger": 200.0, "windup": 0.9, "recover": 0.6, "cd": 4.0, "radius": 40.0, "dmg": 0.8, "effect": {"root": 1.5}, "color": [0.4, 0.9, 0.3]},
			{"type": "bite", "trigger": 50.0, "windup": 0.45, "recover": 0.5, "reach": 64.0, "cone": 70.0, "effect": {"poison": 3.0}},
		],
		"drops": [["jungle_vine", 2, 4, 1.0], ["frog_venom", 1, 1, 0.2]]},
	"headhunter": {"name": "Headhunter", "biome": "jungle", "lvl": [30, 40], "hp": 1.3, "dmg": 1.3, "speed": 115.0, "radius": 8.0,
		"temper": "hostile", "aggro": 260.0, "rarity": 2.5, "xp": 1.5,
		"party": [["headhunter", 1, 2, 0], ["blowgunner", 1, 2, 0]],
		"attacks": [
			{"type": "lunge", "trigger": 110.0, "windup": 0.45, "recover": 0.6, "cd": 4.0, "speed": 380.0, "time": 0.25, "dmg": 1.2},
			{"type": "bite", "trigger": 34.0, "windup": 0.35, "recover": 0.45, "reach": 52.0, "cone": 45.0},
		],
		"drops": [["coins", 8, 20, 0.85], ["jade", 1, 1, 0.25], ["greater_heal_potion", 1, 1, 0.1]]},
	"blowgunner": {"name": "Blowgunner", "biome": "jungle", "lvl": [30, 40], "hp": 0.95, "dmg": 1.1, "speed": 108.0, "radius": 8.0,
		"temper": "hostile", "aggro": 280.0, "rarity": 0.0, "xp": 1.5,
		"attacks": [{"type": "shoot", "trigger": 260.0, "windup": 0.6, "recover": 0.9, "style": "arrow", "speed": 380.0, "range": 320.0, "radius": 3.0, "dmg": 0.8,
			"effect": {"poison": 4.0}}],
		"traits": {"keep_away": 150.0}, "drops": [["coins", 6, 16, 0.85], ["frog_venom", 1, 1, 0.4], ["toucan_feather", 1, 2, 0.3]]},
	"shadow_panther": {"name": "Shadow Panther", "biome": "jungle", "lvl": [32, 44], "night": true, "alert": 0.4, "hp": 1.6, "dmg": 1.55, "speed": 145.0, "radius": 9.0, "scale": 1.15,
		"temper": "hostile", "aggro": 290.0, "rarity": 6.0, "xp": 1.9,
		"attacks": [
			{"type": "lunge", "trigger": 150.0, "windup": 0.35, "recover": 0.5, "cd": 3.0, "speed": 450.0, "time": 0.28, "dmg": 1.3},
			{"type": "bite", "trigger": 30.0, "windup": 0.3, "recover": 0.4, "reach": 44.0, "cone": 55.0, "effect": {"bleed": 3.0}},
		],
		"traits": {"hit_run": 1.0, "teleport": 7.0}, "drops": [["panther_fang", 1, 2, 0.8], ["jaguar_pelt", 1, 1, 0.3]]},
	"silverback": {"name": "Silverback", "biome": "jungle", "lvl": [40, 48], "hp": 4.5, "dmg": 1.9, "speed": 110.0, "radius": 13.0, "scale": 1.7,
		"temper": "hostile", "aggro": 280.0, "rarity": 1.0, "xp": 6.0,
		"attacks": [
			{"type": "leap", "trigger": 220.0, "windup": 0.8, "recover": 0.8, "cd": 6.0, "radius": 66.0, "time": 0.45, "dmg": 1.6, "effect": {"stun": 0.8}},
			{"type": "slam", "trigger": 44.0, "windup": 0.7, "recover": 0.9, "cd": 3.0, "radius": 66.0, "dmg": 1.4},
			{"type": "bite", "trigger": 34.0, "windup": 0.4, "recover": 0.5, "reach": 52.0, "cone": 60.0},
		],
		"traits": {"enrage": 0.4}, "drops": [["silverback_pelt", 1, 2, 1.0], ["gorilla_fur", 1, 2, 0.6], ["raw_meat", 2, 4, 1.0]]},
	"temple_golem": {"name": "Temple Golem", "biome": "jungle", "lvl": [46, 50], "hp": 7.5, "dmg": 2.3, "speed": 75.0, "radius": 16.0, "scale": 2.2,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.25, "xp": 11.0,
		"attacks": [
			{"type": "charge", "trigger": 220.0, "windup": 1.0, "recover": 1.0, "cd": 6.0, "speed": 340.0, "time": 0.7, "stun": 1.5, "dmg": 1.7},
			{"type": "aoe_target", "trigger": 340.0, "windup": 1.2, "recover": 0.8, "cd": 5.0, "radius": 70.0, "dmg": 1.6, "effect": {"root": 1.5}, "color": [0.4, 0.9, 0.5]},
			{"type": "slam", "trigger": 52.0, "windup": 0.9, "recover": 1.0, "radius": 76.0, "dmg": 1.5},
		],
		"traits": {"armored": 0.3}, "drops": [["golem_core", 1, 1, 0.5], ["jade_blade", 1, 1, 0.2], ["jade", 2, 4, 1.0], ["gem", 1, 3, 1.0]]},
	# ============================================================ SCI-FI: RUINED COLONY (levels 1-16): rogue machines, scavengers, mutants
	"scrap_rat": {"name": "Mutant Rat", "biome": "colony", "lvl": [1, 6], "hp": 0.55, "dmg": 0.7, "speed": 105.0, "radius": 6.0, "scale": 0.8,
		"temper": "hostile", "aggro": 170.0, "rarity": 7.0, "group": [2, 4], "xp": 0.5,
		"attacks": [{"type": "bite", "trigger": 26.0, "windup": 0.3, "recover": 0.45, "reach": 38.0, "cone": 50.0, "effect": {"poison": 2.0}}],
		"traits": {"flee_low": 0.2}, "drops": [["raw_meat", 1, 1, 0.5], ["synth_fiber", 1, 1, 0.15]]},
	"maint_bot": {"name": "Maintenance Bot", "biome": "colony", "lvl": [1, 8], "hp": 0.8, "dmg": 0.0, "speed": 70.0, "radius": 8.0, "scale": 0.9,
		"temper": "passive", "rarity": 5.0, "group": [1, 2], "xp": 0.5,
		"drops": [["scrap_metal", 1, 3, 1.0], ["circuit_board", 1, 1, 0.5], ["power_cell", 1, 1, 0.15]]},
	"scuttle_drone": {"name": "Scuttle Drone", "biome": "colony", "lvl": [2, 9], "hp": 0.6, "dmg": 0.8, "speed": 120.0, "radius": 7.0, "scale": 0.85,
		"temper": "hostile", "aggro": 230.0, "rarity": 6.0, "group": [1, 3], "xp": 0.8,
		"attacks": [{"type": "shoot", "trigger": 210.0, "windup": 0.5, "recover": 0.8, "style": "orb", "speed": 340.0, "range": 240.0, "radius": 4.0, "dmg": 0.7,
			"color": [1.0, 0.35, 0.3]}],
		"traits": {"keep_away": 110.0}, "drops": [["scrap_metal", 1, 2, 0.9], ["circuit_board", 1, 1, 0.35], ["power_cell", 1, 1, 0.12]]},
	"junk_crawler": {"name": "Junk Crawler", "biome": "colony", "lvl": [3, 11], "hp": 1.4, "dmg": 1.0, "speed": 75.0, "radius": 10.0, "scale": 1.1,
		"temper": "hostile", "aggro": 180.0, "rarity": 4.5, "xp": 1.1,
		"attacks": [
			{"type": "lunge", "trigger": 100.0, "windup": 0.55, "recover": 0.8, "cd": 4.0, "speed": 360.0, "time": 0.25, "dmg": 1.1},
			{"type": "bite", "trigger": 30.0, "windup": 0.45, "recover": 0.5, "reach": 44.0, "cone": 50.0}],
		"traits": {"armored": 0.25}, "drops": [["scrap_metal", 2, 4, 1.0], ["servo_motor", 1, 1, 0.3]]},
	"rad_hound": {"name": "Rad Hound", "biome": "colony", "lvl": [4, 13], "alert": 0.6, "hp": 0.95, "dmg": 1.0, "speed": 135.0, "radius": 8.0, "scale": 1.0,
		"temper": "hostile", "aggro": 260.0, "rarity": 4.5, "group": [2, 4], "xp": 0.9,
		"attacks": [{"type": "bite", "trigger": 30.0, "windup": 0.3, "recover": 0.4, "reach": 44.0, "cone": 50.0, "effect": {"poison": 2.5}}],
		"traits": {"hit_run": 0.8}, "drops": [["raw_meat", 1, 2, 0.7], ["synth_fiber", 1, 2, 0.4]]},
	"scavenger": {"name": "Scavenger", "biome": "colony", "lvl": [5, 15], "hp": 1.1, "dmg": 1.05, "speed": 112.0, "radius": 8.0,
		"temper": "hostile", "aggro": 260.0, "rarity": 3.0, "xp": 1.2,
		"party": [["scavenger", 1, 2, 0], ["scav_gunner", 1, 2, 0]],
		"attacks": [
			{"type": "lunge", "trigger": 110.0, "windup": 0.45, "recover": 0.6, "cd": 4.0, "speed": 370.0, "time": 0.25, "dmg": 1.1},
			{"type": "bite", "trigger": 34.0, "windup": 0.35, "recover": 0.45, "reach": 50.0, "cone": 45.0}],
		"drops": [["coins", 4, 14, 0.85], ["scrap_metal", 1, 2, 0.6], ["stim_pack", 1, 1, 0.12], ["power_cell", 1, 1, 0.1]]},
	"scav_gunner": {"name": "Scavenger Gunner", "biome": "colony", "lvl": [5, 15], "hp": 0.85, "dmg": 0.95, "speed": 105.0, "radius": 8.0,
		"temper": "hostile", "aggro": 280.0, "rarity": 0.0, "xp": 1.2,
		"attacks": [{"type": "shoot", "trigger": 260.0, "windup": 0.55, "recover": 0.8, "style": "arrow", "speed": 460.0, "range": 310.0, "radius": 3.0, "dmg": 0.8,
			"color": [1.0, 0.8, 0.3]}],
		"traits": {"keep_away": 150.0}, "drops": [["coins", 4, 12, 0.85], ["power_cell", 1, 1, 0.2], ["circuit_board", 1, 1, 0.2]]},
	"bomb_bot": {"name": "Bomb Bot", "biome": "colony", "lvl": [5, 14], "hp": 0.5, "dmg": 1.0, "speed": 125.0, "radius": 7.0, "scale": 0.85,
		"temper": "hostile", "aggro": 230.0, "rarity": 3.0, "xp": 0.8,
		"attacks": [{"type": "explode", "trigger": 40.0, "windup": 0.9, "recover": 0.1, "radius": 60.0, "dmg": 2.2, "color": [1.0, 0.55, 0.2]}],
		"drops": [["volatile_charge", 1, 3, 0.9], ["scrap_metal", 1, 2, 0.8], ["power_cell", 1, 1, 0.25]]},
	"medic_drone": {"name": "Medic Drone", "biome": "colony", "lvl": [6, 15], "hp": 0.7, "dmg": 0.5, "speed": 110.0, "radius": 7.0, "scale": 0.85,
		"temper": "hostile", "aggro": 230.0, "rarity": 2.0, "xp": 1.0,
		"attacks": [
			{"type": "heal", "trigger": 9999.0, "windup": 0.9, "recover": 0.6, "cd": 5.0, "amount": 0.3, "range": 220.0},
			{"type": "shoot", "trigger": 200.0, "windup": 0.6, "recover": 1.0, "style": "orb", "speed": 300.0, "range": 230.0, "radius": 4.0, "dmg": 0.5, "color": [0.4, 1.0, 0.6]}],
		"traits": {"keep_away": 150.0}, "drops": [["circuit_board", 1, 2, 0.8], ["stim_pack", 1, 1, 0.3]]},
	"sentry_turret": {"name": "Sentry Turret", "biome": "colony", "lvl": [6, 16], "hp": 1.6, "dmg": 1.0, "speed": 0.0, "radius": 10.0, "scale": 1.1,
		"temper": "hostile", "aggro": 260.0, "rarity": 2.5, "xp": 1.2,
		"attacks": [{"type": "spray", "trigger": 260.0, "windup": 0.7, "recover": 0.9, "cd": 3.0, "count": 3, "spread": 20.0, "style": "arrow", "speed": 440.0,
			"range": 280.0, "radius": 3.0, "dmg": 0.6, "color": [1.0, 0.4, 0.3]}],
		"traits": {"armored": 0.3}, "drops": [["scrap_metal", 2, 4, 1.0], ["servo_motor", 1, 1, 0.4], ["power_cell", 1, 1, 0.3]]},
	"security_android": {"name": "Security Android", "biome": "colony", "lvl": [9, 16], "hp": 1.9, "dmg": 1.3, "speed": 100.0, "radius": 9.0, "scale": 1.1,
		"temper": "hostile", "aggro": 240.0, "rarity": 2.5, "xp": 1.8,
		"attacks": [
			{"type": "charge", "trigger": 170.0, "windup": 0.7, "recover": 0.8, "cd": 5.0, "speed": 340.0, "time": 0.5, "stun": 1.0, "dmg": 1.2},
			{"type": "bite", "trigger": 34.0, "windup": 0.45, "recover": 0.5, "reach": 50.0, "cone": 45.0, "effect": {"stun": 0.4}}],
		"traits": {"shielded": 0.5}, "drops": [["servo_motor", 1, 2, 0.7], ["circuit_board", 1, 2, 0.6], ["synth_fiber", 1, 2, 0.5]]},
	"glitched_synth": {"name": "Glitched Synth", "biome": "colony", "lvl": [10, 16], "hp": 1.2, "dmg": 1.25, "speed": 118.0, "radius": 8.0,
		"temper": "hostile", "aggro": 260.0, "rarity": 2.0, "xp": 1.6,
		"attacks": [
			{"type": "shoot", "trigger": 240.0, "windup": 0.5, "recover": 0.7, "style": "orb", "speed": 380.0, "range": 270.0, "radius": 5.0, "dmg": 0.9,
				"color": [0.5, 0.9, 1.0], "effect": {"slow": 1.5}},
			{"type": "bite", "trigger": 32.0, "windup": 0.35, "recover": 0.45, "reach": 46.0, "cone": 45.0}],
		"traits": {"teleport": 4.0}, "drops": [["synth_fiber", 1, 2, 0.8], ["circuit_board", 1, 2, 0.6], ["android_core", 1, 1, 0.04]]},
	"irradiated_husk": {"name": "Irradiated Husk", "biome": "colony", "lvl": [4, 16], "night": true, "hp": 1.3, "dmg": 1.15, "speed": 80.0, "radius": 8.0,
		"temper": "hostile", "aggro": 220.0, "rarity": 5.0, "group": [1, 3], "xp": 1.1,
		"attacks": [
			{"type": "cloud", "trigger": 70.0, "windup": 0.8, "recover": 0.7, "cd": 7.0, "at": "self", "radius": 50.0, "time": 4.0, "dps": 0.3, "color": [0.6, 0.95, 0.3]},
			{"type": "bite", "trigger": 30.0, "windup": 0.45, "recover": 0.5, "reach": 44.0, "cone": 50.0, "effect": {"poison": 3.0}}],
		"traits": {"light": [0.6, 1.0, 0.4]}, "drops": [["synth_fiber", 1, 1, 0.3], ["stim_pack", 1, 1, 0.08]]},
	"warden_mech": {"name": "Warden Mech", "biome": "colony", "lvl": [14, 16], "hp": 6.5, "dmg": 1.8, "speed": 72.0, "radius": 16.0, "scale": 2.0,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.3, "xp": 10.0,
		"attacks": [
			{"type": "summon", "trigger": 9999.0, "windup": 1.0, "recover": 0.6, "cd": 15.0, "kinds": ["scuttle_drone"], "count": 2, "max": 4},
			{"type": "spray", "trigger": 280.0, "windup": 0.9, "recover": 0.9, "cd": 5.0, "count": 7, "spread": 70.0, "style": "orb", "speed": 300.0, "range": 300.0,
				"radius": 5.0, "dmg": 0.7, "color": [1.0, 0.4, 0.3]},
			{"type": "charge", "trigger": 200.0, "windup": 1.0, "recover": 1.0, "cd": 6.0, "speed": 330.0, "time": 0.7, "stun": 1.5, "dmg": 1.6},
			{"type": "slam", "trigger": 50.0, "windup": 0.9, "recover": 1.0, "radius": 72.0, "dmg": 1.4}],
		"traits": {"armored": 0.3}, "drops": [["warden_core", 1, 1, 0.6], ["warden_cannon", 1, 1, 0.2], ["warden_fist", 1, 1, 0.2], ["warden_gatling", 1, 1, 0.2], ["android_core", 1, 1, 0.4], ["power_cell", 2, 4, 1.0], ["servo_motor", 2, 3, 1.0], ["coins", 30, 70, 1.0]]},
	# ------------------------------------------------------------ military base garrison (rarity 0: only spawned by bases)
	"colony_marine": {"name": "Colony Marine", "biome": "colony", "lvl": [7, 16], "hp": 1.15, "dmg": 1.05, "speed": 105.0, "radius": 8.0,
		"temper": "hostile", "aggro": 280.0, "rarity": 0.0, "xp": 1.4,
		"attacks": [{"type": "shoot", "trigger": 280.0, "windup": 0.5, "recover": 0.7, "style": "arrow", "speed": 520.0, "range": 310.0, "radius": 3.0, "dmg": 0.8,
			"color": [1.0, 0.85, 0.4]}],
		"traits": {"keep_away": 140.0}, "drops": [["coins", 5, 16, 0.85], ["power_cell", 1, 1, 0.25], ["stim_pack", 1, 1, 0.15], ["frag_grenade", 1, 1, 0.1]]},
	"marine_heavy": {"name": "Heavy Gunner", "biome": "colony", "lvl": [10, 16], "hp": 1.9, "dmg": 1.1, "speed": 85.0, "radius": 10.0, "scale": 1.15,
		"temper": "hostile", "aggro": 280.0, "rarity": 0.0, "xp": 2.0,
		"attacks": [{"type": "spray", "trigger": 260.0, "windup": 0.8, "recover": 0.8, "cd": 3.0, "count": 5, "spread": 30.0, "style": "arrow", "speed": 500.0,
			"range": 280.0, "radius": 3.0, "dmg": 0.6, "color": [1.0, 0.7, 0.3]}],
		"traits": {"armored": 0.2}, "drops": [["coins", 8, 20, 0.85], ["servo_motor", 1, 1, 0.35], ["power_cell", 1, 2, 0.35]]},
	"marine_medic": {"name": "Field Medic", "biome": "colony", "lvl": [10, 16], "hp": 0.95, "dmg": 0.7, "speed": 105.0, "radius": 8.0,
		"temper": "hostile", "aggro": 270.0, "rarity": 0.0, "xp": 1.5,
		"attacks": [
			{"type": "heal", "trigger": 9999.0, "windup": 0.9, "recover": 0.6, "cd": 5.0, "amount": 0.3, "range": 220.0},
			{"type": "shoot", "trigger": 240.0, "windup": 0.6, "recover": 1.0, "style": "arrow", "speed": 480.0, "range": 260.0, "radius": 3.0, "dmg": 0.5}],
		"traits": {"keep_away": 160.0}, "drops": [["stim_pack", 1, 2, 0.6], ["field_medkit", 1, 1, 0.25], ["bio_gel", 1, 2, 0.4]]},
	"base_commander": {"name": "Base Commander", "biome": "colony", "lvl": [14, 16], "hp": 5.5, "dmg": 1.6, "speed": 95.0, "radius": 10.0, "scale": 1.3,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.0, "xp": 9.0,
		"attacks": [
			{"type": "summon", "trigger": 9999.0, "windup": 1.0, "recover": 0.6, "cd": 16.0, "kinds": ["colony_marine"], "count": 2, "max": 4},
			{"type": "spray", "trigger": 280.0, "windup": 0.8, "recover": 0.8, "cd": 4.0, "count": 6, "spread": 40.0, "style": "arrow", "speed": 540.0,
				"range": 300.0, "radius": 3.0, "dmg": 0.7, "color": [1.0, 0.8, 0.3]},
			{"type": "charge", "trigger": 180.0, "windup": 0.8, "recover": 0.9, "cd": 5.0, "speed": 340.0, "time": 0.5, "stun": 1.0, "dmg": 1.3}],
		"traits": {"armored": 0.2}, "drops": [["coins", 40, 90, 1.0], ["power_cell", 2, 4, 1.0], ["android_core", 1, 1, 0.3], ["medal_of_valor", 1, 1, 0.25],
			["combat_stim", 1, 2, 0.8]]},
	# ============================================================ SCI-FI: XENO WILDS (levels 14-30): hives, spores, crystals, psionics
	"lumen_moth": {"name": "Lumen Moth", "biome": "xeno", "lvl": [14, 20], "hp": 0.4, "dmg": 0.0, "speed": 120.0, "radius": 6.0, "scale": 0.85,
		"temper": "passive", "rarity": 6.0, "group": [2, 4], "xp": 0.4,
		"traits": {"light": [0.5, 1.0, 0.9]}, "drops": [["glow_spore", 1, 2, 1.0]]},
	"grazer": {"name": "Hexapod Grazer", "biome": "xeno", "lvl": [14, 22], "hp": 1.6, "dmg": 0.0, "speed": 110.0, "radius": 11.0, "scale": 1.35,
		"temper": "passive", "rarity": 5.0, "group": [1, 3], "xp": 0.7,
		"drops": [["xeno_hide", 1, 2, 1.0], ["raw_meat", 2, 3, 1.0]]},
	"spore_puffer": {"name": "Spore Puffer", "biome": "xeno", "lvl": [15, 24], "hp": 1.0, "dmg": 0.9, "speed": 55.0, "radius": 9.0, "scale": 1.0,
		"temper": "hostile", "aggro": 180.0, "rarity": 5.0, "group": [1, 3], "xp": 0.9,
		"attacks": [
			{"type": "cloud", "trigger": 220.0, "windup": 0.9, "recover": 0.7, "cd": 5.0, "radius": 46.0, "time": 4.0, "dps": 0.35, "color": [0.7, 0.4, 0.9]},
			{"type": "cloud", "trigger": 50.0, "windup": 0.6, "recover": 0.6, "cd": 6.0, "at": "self", "radius": 52.0, "time": 3.0, "dps": 0.35, "color": [0.7, 0.4, 0.9]}],
		"drops": [["spore_sac", 1, 2, 1.0], ["glow_spore", 1, 1, 0.4]]},
	"hive_drone": {"name": "Hive Drone", "biome": "xeno", "lvl": [15, 26], "hp": 0.8, "dmg": 1.0, "speed": 130.0, "radius": 8.0, "scale": 0.95,
		"temper": "hostile", "aggro": 250.0, "rarity": 6.0, "group": [3, 5], "xp": 0.8,
		"attacks": [{"type": "bite", "trigger": 28.0, "windup": 0.3, "recover": 0.4, "reach": 42.0, "cone": 50.0}],
		"traits": {"hit_run": 0.6}, "drops": [["chitin_plate", 1, 1, 0.7], ["acid_gland", 1, 1, 0.15]]},
	"acid_spitter": {"name": "Acid Spitter", "biome": "xeno", "lvl": [16, 26], "hp": 1.0, "dmg": 1.1, "speed": 95.0, "radius": 8.0, "scale": 1.0,
		"temper": "hostile", "aggro": 260.0, "rarity": 4.0, "group": [1, 2], "xp": 1.2,
		"attacks": [{"type": "spray", "trigger": 240.0, "windup": 0.7, "recover": 0.9, "cd": 3.5, "count": 3, "spread": 30.0, "style": "orb", "speed": 260.0,
			"range": 260.0, "radius": 5.0, "dmg": 0.6, "color": [0.7, 1.0, 0.2], "effect": {"poison": 3.0}}],
		"traits": {"keep_away": 130.0}, "drops": [["acid_gland", 1, 2, 0.9], ["chitin_plate", 1, 1, 0.4]]},
	"crystal_crawler": {"name": "Crystal Crawler", "biome": "xeno", "lvl": [18, 28], "hp": 2.0, "dmg": 1.3, "speed": 80.0, "radius": 11.0, "scale": 1.2,
		"temper": "hostile", "aggro": 200.0, "rarity": 3.5, "xp": 1.6,
		"attacks": [
			{"type": "aoe_target", "trigger": 220.0, "windup": 1.0, "recover": 0.7, "cd": 5.0, "radius": 44.0, "dmg": 1.0, "effect": {"slow": 2.0}, "color": [0.75, 0.45, 1.0]},
			{"type": "bite", "trigger": 32.0, "windup": 0.5, "recover": 0.6, "reach": 46.0, "cone": 50.0}],
		"traits": {"armored": 0.35}, "drops": [["xeno_crystal", 1, 3, 1.0], ["chitin_plate", 1, 2, 0.6]]},
	"tendril_lurker": {"name": "Tendril Lurker", "biome": "xeno", "lvl": [18, 28], "hp": 1.8, "dmg": 1.35, "speed": 60.0, "radius": 11.0, "scale": 1.25,
		"temper": "hostile", "aggro": 190.0, "rarity": 3.0, "xp": 1.6,
		"attacks": [
			{"type": "aoe_target", "trigger": 170.0, "windup": 0.8, "recover": 0.6, "cd": 4.0, "radius": 36.0, "dmg": 0.8, "effect": {"root": 1.5}, "color": [0.6, 0.3, 0.8]},
			{"type": "bite", "trigger": 52.0, "windup": 0.45, "recover": 0.5, "reach": 66.0, "cone": 80.0, "effect": {"poison": 3.0}}],
		"drops": [["xeno_hide", 1, 2, 0.6], ["psi_membrane", 1, 1, 0.3]]},
	"xeno_stalker": {"name": "Xeno Stalker", "biome": "xeno", "lvl": [20, 30], "alert": 0.5, "hp": 1.4, "dmg": 1.45, "speed": 145.0, "radius": 9.0, "scale": 1.1,
		"temper": "hostile", "aggro": 280.0, "rarity": 3.5, "xp": 1.7,
		"attacks": [
			{"type": "leap", "trigger": 210.0, "windup": 0.6, "recover": 0.6, "cd": 5.0, "radius": 50.0, "time": 0.4, "dmg": 1.3},
			{"type": "bite", "trigger": 30.0, "windup": 0.3, "recover": 0.4, "reach": 44.0, "cone": 55.0, "effect": {"bleed": 3.0}}],
		"traits": {"hit_run": 0.9}, "drops": [["xeno_hide", 1, 2, 0.8], ["chitin_plate", 1, 1, 0.4]]},
	"hive_warrior": {"name": "Hive Warrior", "biome": "xeno", "lvl": [22, 30], "hp": 2.6, "dmg": 1.6, "speed": 95.0, "radius": 12.0, "scale": 1.4,
		"temper": "hostile", "aggro": 250.0, "rarity": 2.5, "xp": 2.2,
		"attacks": [
			{"type": "charge", "trigger": 190.0, "windup": 0.8, "recover": 0.9, "cd": 4.5, "speed": 360.0, "time": 0.6, "stun": 1.6, "dmg": 1.5},
			{"type": "bite", "trigger": 36.0, "windup": 0.5, "recover": 0.6, "reach": 54.0, "cone": 60.0}],
		"traits": {"armored": 0.25}, "drops": [["chitin_plate", 2, 3, 1.0], ["acid_gland", 1, 1, 0.4]]},
	"psi_floater": {"name": "Psi Floater", "biome": "xeno", "lvl": [20, 30], "hp": 1.2, "dmg": 1.2, "speed": 85.0, "radius": 9.0, "scale": 1.1,
		"temper": "hostile", "aggro": 260.0, "rarity": 3.0, "xp": 1.6,
		"attacks": [{"type": "shoot", "trigger": 250.0, "windup": 0.7, "recover": 0.9, "style": "orb", "speed": 260.0, "range": 280.0, "radius": 7.0, "dmg": 0.9,
			"color": [0.8, 0.5, 1.0], "effect": {"stun": 0.6}}],
		"traits": {"teleport": 4.5, "keep_away": 140.0, "light": [0.8, 0.5, 1.0]}, "drops": [["psi_membrane", 1, 2, 0.9], ["xeno_crystal", 1, 1, 0.3]]},
	"spore_behemoth": {"name": "Spore Behemoth", "biome": "xeno", "lvl": [22, 30], "hp": 3.2, "dmg": 1.6, "speed": 90.0, "radius": 14.0, "scale": 1.6,
		"temper": "neutral", "aggro": 220.0, "rarity": 2.0, "xp": 2.6,
		"attacks": [
			{"type": "slam", "trigger": 44.0, "windup": 0.8, "recover": 0.9, "cd": 3.0, "radius": 64.0, "dmg": 1.4},
			{"type": "cloud", "trigger": 90.0, "windup": 0.8, "recover": 0.6, "cd": 7.0, "at": "self", "radius": 70.0, "time": 4.0, "dps": 0.35, "color": [0.7, 0.4, 0.9]}],
		"traits": {"enrage": 0.35}, "drops": [["xeno_hide", 2, 3, 1.0], ["spore_sac", 1, 2, 0.8], ["raw_meat", 2, 4, 0.8]]},
	"void_skitter": {"name": "Void Skitter", "biome": "xeno", "lvl": [16, 30], "night": true, "alert": 0.4, "hp": 1.1, "dmg": 1.35, "speed": 140.0, "radius": 8.0,
		"temper": "hostile", "aggro": 280.0, "rarity": 5.0, "group": [2, 3], "xp": 1.3,
		"attacks": [{"type": "bite", "trigger": 30.0, "windup": 0.3, "recover": 0.4, "reach": 44.0, "cone": 55.0, "effect": {"bleed": 3.0}}],
		"traits": {"teleport": 5.0, "hit_run": 0.8}, "drops": [["psi_membrane", 1, 1, 0.4], ["chitin_plate", 1, 1, 0.4]]},
	"hive_queen": {"name": "Hive Queen", "biome": "xeno", "lvl": [28, 30], "hp": 7.0, "dmg": 2.0, "speed": 70.0, "radius": 17.0, "scale": 2.2,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.25, "xp": 12.0,
		"attacks": [
			{"type": "summon", "trigger": 9999.0, "windup": 1.0, "recover": 0.6, "cd": 14.0, "kinds": ["hive_drone"], "count": 3, "max": 6},
			{"type": "spray", "trigger": 280.0, "windup": 0.9, "recover": 0.9, "cd": 5.0, "count": 6, "spread": 70.0, "style": "orb", "speed": 260.0, "range": 290.0,
				"radius": 6.0, "dmg": 0.7, "color": [0.7, 1.0, 0.2], "effect": {"poison": 3.0}},
			{"type": "slam", "trigger": 54.0, "windup": 0.9, "recover": 1.0, "radius": 78.0, "dmg": 1.5}],
		"traits": {"armored": 0.25}, "drops": [["queen_jelly", 1, 1, 0.6], ["queens_sting", 1, 1, 0.2], ["queens_railgun", 1, 1, 0.2], ["queens_breath", 1, 1, 0.2], ["chitin_plate", 3, 5, 1.0], ["psi_membrane", 1, 3, 1.0], ["xeno_crystal", 2, 4, 1.0]]},
	# ------------------------------------------------------------ crashed UFO crew (rarity 0: only the UFO waves)
	"alien_soldier": {"name": "Alien Soldier", "biome": "xeno", "lvl": [17, 30], "hp": 1.25, "dmg": 1.2, "speed": 110.0, "radius": 8.0,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.0, "xp": 1.6,
		"attacks": [{"type": "shoot", "trigger": 280.0, "windup": 0.55, "recover": 0.8, "style": "orb", "speed": 400.0, "range": 290.0, "radius": 5.0, "dmg": 0.9,
			"color": [0.5, 1.0, 0.5]}],
		"traits": {"teleport": 6.0, "keep_away": 130.0}, "drops": [["alien_alloy", 1, 1, 0.3], ["psi_membrane", 1, 1, 0.2]]},
	"alien_brute": {"name": "Alien Brute", "biome": "xeno", "lvl": [18, 30], "hp": 2.8, "dmg": 1.6, "speed": 95.0, "radius": 12.0, "scale": 1.5,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.0, "xp": 2.4,
		"attacks": [
			{"type": "charge", "trigger": 200.0, "windup": 0.8, "recover": 0.9, "cd": 4.5, "speed": 360.0, "time": 0.55, "stun": 1.2, "dmg": 1.5},
			{"type": "slam", "trigger": 44.0, "windup": 0.7, "recover": 0.8, "radius": 60.0, "dmg": 1.3}],
		"traits": {"armored": 0.2}, "drops": [["alien_alloy", 1, 2, 0.5], ["chitin_plate", 1, 2, 0.4]]},
	"ufo_overseer": {"name": "UFO Overseer", "biome": "xeno", "lvl": [22, 30], "hp": 6.5, "dmg": 1.8, "speed": 85.0, "radius": 11.0, "scale": 1.6,
		"temper": "hostile", "aggro": 340.0, "rarity": 0.0, "xp": 12.0,
		"attacks": [
			{"type": "summon", "trigger": 9999.0, "windup": 1.0, "recover": 0.6, "cd": 14.0, "kinds": ["alien_soldier"], "count": 2, "max": 4},
			{"type": "spray", "trigger": 280.0, "windup": 0.9, "recover": 0.9, "cd": 5.0, "count": 8, "spread": 360.0, "style": "orb", "speed": 260.0, "range": 280.0,
				"radius": 6.0, "dmg": 0.7, "color": [0.7, 0.5, 1.0]},
			{"type": "aoe_target", "trigger": 300.0, "windup": 1.0, "recover": 0.7, "cd": 6.0, "radius": 60.0, "dmg": 1.2, "effect": {"stun": 1.0}, "color": [0.7, 0.5, 1.0]}],
		"traits": {"teleport": 5.0, "light": [0.7, 0.5, 1.0]}, "drops": [["ufo_core", 1, 1, 0.5], ["alien_alloy", 2, 4, 1.0], ["psi_membrane", 1, 3, 1.0]]},
	# ============================================================ DUNGEON creatures (rarity 0: only spawned by dungeons)
	# extra attack types:  summon (kinds, count, max)  spray (count, spread, projectile)  leap (radius, time)
	#                      explode (radius: dies)  cloud (radius, time, dps; at "self" or the target)
	# extra traits:        shielded (front damage cut)  armored (all-round cut; clubs ignore both)
	#                      poison_immune  death_cloud  boss ("mini"/"boss") + phases  light  loot_roll
	"kobold": {"name": "Kobold", "lvl": [14, 32], "hp": 0.75, "dmg": 0.8, "speed": 112.0, "radius": 7.0, "scale": 0.8,
		"temper": "hostile", "aggro": 250.0, "rarity": 0.0, "xp": 1.0,
		"attacks": [{"type": "bite", "trigger": 34.0, "windup": 0.35, "recover": 0.45, "reach": 50.0, "cone": 28.0}],
		"traits": {"hit_run": 0.7}, "drops": [["kobold_scale", 1, 2, 0.8], ["coins", 1, 5, 0.5], ["rope", 1, 1, 0.06], ["rat_shiv", 1, 1, 0.01]]},
	"kobold_trapper": {"name": "Kobold Trapper", "lvl": [14, 32], "hp": 0.7, "dmg": 0.7, "speed": 105.0, "radius": 7.0, "scale": 0.8,
		"temper": "hostile", "aggro": 270.0, "rarity": 0.0, "xp": 1.2,
		"attacks": [
			{"type": "shoot", "trigger": 230.0, "windup": 0.6, "recover": 0.6, "cd": 5.0, "style": "web", "speed": 250.0, "range": 260.0, "radius": 7.0, "dmg": 0.4, "effect": {"root": 1.3}},
			{"type": "bite", "trigger": 30.0, "windup": 0.35, "recover": 0.5, "reach": 44.0, "cone": 35.0},
		], "traits": {"keep_away": 120.0}, "drops": [["kobold_scale", 1, 2, 0.8], ["rope", 1, 2, 0.2], ["spider_silk", 1, 2, 0.3]]},
	"kobold_sapper": {"name": "Kobold Sapper", "lvl": [14, 32], "hp": 0.65, "dmg": 0.9, "speed": 100.0, "radius": 7.0, "scale": 0.8,
		"temper": "hostile", "aggro": 280.0, "rarity": 0.0, "xp": 1.3,
		"attacks": [{"type": "aoe_target", "trigger": 280.0, "windup": 1.0, "recover": 0.9, "cd": 3.0, "radius": 50.0, "dmg": 1.4, "color": [1.0, 0.5, 0.15], "effect": {"burn": 3.0}}],
		"traits": {"keep_away": 150.0}, "drops": [["kobold_scale", 1, 2, 0.7], ["fire_gland", 1, 1, 0.2], ["fire_bomb", 1, 1, 0.12], ["blast_powder", 1, 3, 0.6]]},
	"giant_rat": {"name": "Giant Rat", "lvl": [14, 32], "hp": 0.5, "dmg": 0.6, "speed": 138.0, "radius": 6.0, "scale": 0.75,
		"temper": "hostile", "aggro": 220.0, "rarity": 0.0, "xp": 0.6,
		"attacks": [{"type": "bite", "trigger": 24.0, "windup": 0.3, "recover": 0.4, "reach": 36.0, "cone": 50.0, "effect": {"poison": 3.0}}],
		"drops": [["rat_tail", 1, 1, 0.8], ["raw_meat", 1, 1, 0.3]]},
	"cave_bat": {"name": "Cave Bat", "lvl": [14, 32], "hp": 0.45, "dmg": 0.7, "speed": 150.0, "radius": 6.0, "scale": 0.9,
		"temper": "hostile", "aggro": 260.0, "rarity": 0.0, "xp": 0.7,
		"attacks": [{"type": "lunge", "trigger": 140.0, "windup": 0.45, "recover": 0.5, "speed": 400.0, "time": 0.3, "lifesteal": 0.6}],
		"traits": {"hit_run": 1.0}, "drops": [["bat_wing", 1, 2, 0.9]]},
	"skeleton_warrior": {"name": "Skeleton Warrior", "lvl": [14, 32], "undead": true, "hp": 1.6, "dmg": 1.15, "speed": 82.0, "radius": 9.0,
		"temper": "hostile", "aggro": 260.0, "rarity": 0.0, "xp": 1.6,
		"attacks": [
			{"type": "charge", "trigger": 110.0, "windup": 0.6, "recover": 0.8, "cd": 6.0, "speed": 300.0, "time": 0.35, "stun": 1.2, "dmg": 1.0, "effect": {"stun": 0.6}},
			{"type": "bite", "trigger": 28.0, "windup": 0.45, "recover": 0.55, "reach": 44.0, "cone": 55.0},
		],
		"traits": {"shielded": 0.75}, "drops": [["bone", 2, 4, 1.0], ["skull", 1, 1, 0.2], ["chainmail", 1, 1, 0.015], ["crypt_blade", 1, 1, 0.002]]},
	"ghoul": {"name": "Ghoul", "lvl": [14, 32], "undead": true, "hp": 1.1, "dmg": 1.1, "speed": 122.0, "radius": 8.0,
		"temper": "hostile", "aggro": 270.0, "rarity": 0.0, "xp": 1.3,
		"attacks": [
			{"type": "lunge", "trigger": 120.0, "windup": 0.45, "recover": 0.6, "cd": 3.0, "speed": 380.0, "time": 0.3, "effect": {"slow": 1.5}},
			{"type": "bite", "trigger": 26.0, "windup": 0.35, "recover": 0.4, "reach": 40.0, "cone": 55.0, "effect": {"poison": 3.0}},
		], "drops": [["rotten_flesh", 1, 2, 0.7], ["bone", 1, 2, 0.5], ["zombie_brain", 1, 1, 0.1]]},
	"cultist": {"name": "Cultist", "lvl": [14, 32], "hp": 1.0, "dmg": 1.0, "speed": 95.0, "radius": 8.0,
		"temper": "hostile", "aggro": 290.0, "rarity": 0.0, "xp": 1.6,
		"attacks": [
			{"type": "summon", "trigger": 9999.0, "windup": 1.1, "recover": 0.6, "cd": 14.0, "kinds": ["skeleton_warrior"], "count": 1, "max": 3},
			{"type": "shoot", "trigger": 250.0, "windup": 0.6, "recover": 1.0, "style": "orb", "speed": 240.0, "range": 290.0, "radius": 7.0, "color": [0.7, 0.3, 1.0]},
		], "traits": {"keep_away": 150.0},
		"drops": [["old_page", 1, 3, 0.7], ["coins", 3, 10, 0.6], ["escape_scroll", 1, 1, 0.05], ["cultist_robes", 1, 1, 0.003]]},
	"wisp": {"name": "Wisp", "lvl": [14, 32], "undead": true, "hp": 0.5, "dmg": 1.0, "speed": 118.0, "radius": 6.0, "scale": 0.9,
		"temper": "hostile", "aggro": 260.0, "rarity": 0.0, "xp": 1.0,
		"attacks": [{"type": "explode", "trigger": 46.0, "windup": 1.0, "recover": 0.1, "radius": 58.0, "dmg": 2.2, "color": [0.6, 0.9, 1.0]}],
		"traits": {"teleport": 3.5, "light": [0.6, 0.85, 1.0]}, "drops": [["ectoplasm", 1, 2, 1.0]]},
	"mimic": {"name": "Mimic", "lvl": [14, 32], "hp": 2.2, "dmg": 1.5, "speed": 95.0, "radius": 11.0, "scale": 1.1,
		"temper": "hostile", "aggro": 240.0, "rarity": 0.0, "xp": 3.0,
		"attacks": [
			{"type": "lunge", "trigger": 120.0, "windup": 0.45, "recover": 0.6, "cd": 4.0, "speed": 360.0, "time": 0.32, "dmg": 1.2},
			{"type": "bite", "trigger": 32.0, "windup": 0.4, "recover": 0.5, "reach": 46.0, "cone": 60.0, "lifesteal": 0.3},
		],
		"traits": {"disguise": {"sheet": "mimic_closed", "name": "old chest", "wake": 40.0, "msg": "The chest was a MIMIC!"}, "loot_roll": "rich"},
		"drops": [["coins", 20, 60, 1.0], ["gem", 1, 2, 0.6]]},
	"animated_armor": {"name": "Animated Armor", "lvl": [14, 32], "hp": 2.4, "dmg": 1.3, "speed": 70.0, "radius": 10.0, "scale": 1.15,
		"temper": "hostile", "aggro": 240.0, "rarity": 0.0, "xp": 2.2,
		"attacks": [
			{"type": "charge", "trigger": 180.0, "windup": 0.8, "recover": 1.0, "cd": 6.0, "speed": 320.0, "time": 0.55, "stun": 2.0, "dmg": 1.4},
			{"type": "slam", "trigger": 36.0, "windup": 0.75, "recover": 0.8, "radius": 56.0, "dmg": 1.2},
		],
		"traits": {"armored": 0.5, "poison_immune": true}, "drops": [["iron_ore", 2, 6, 0.8], ["chainmail", 1, 1, 0.04], ["tower_shield", 1, 1, 0.004]]},
	"gel_cube": {"name": "Gelatinous Cube", "lvl": [14, 32], "hp": 2.6, "dmg": 1.2, "speed": 42.0, "radius": 13.0, "scale": 1.7,
		"temper": "hostile", "aggro": 200.0, "rarity": 0.0, "xp": 2.0,
		"attacks": [{"type": "bite", "trigger": 30.0, "windup": 0.7, "recover": 0.8, "reach": 40.0, "cone": 70.0, "dmg": 1.3, "effect": {"root": 1.2}}],
		"traits": {"poison_immune": true, "split": ["slime", 2], "loot_roll": "normal"}, "drops": [["gel", 4, 8, 1.0], ["slime_core", 1, 1, 0.4]]},
	"myconid": {"name": "Myconid", "lvl": [14, 32], "hp": 1.2, "dmg": 0.9, "speed": 72.0, "radius": 8.0,
		"temper": "hostile", "aggro": 230.0, "rarity": 0.0, "xp": 1.2,
		"attacks": [
			{"type": "cloud", "trigger": 60.0, "windup": 0.8, "recover": 0.7, "cd": 7.0, "at": "self", "radius": 48.0, "time": 4.0, "dps": 0.35, "color": [0.6, 0.9, 0.3]},
			{"type": "slam", "trigger": 30.0, "windup": 0.6, "recover": 0.7, "radius": 44.0},
		],
		"traits": {"poison_immune": true, "death_cloud": {"radius": 44.0, "time": 3.0, "dps": 0.3}}, "drops": [["spore_cap", 1, 3, 0.9], ["mushroom", 1, 2, 0.5]]},
	"gargoyle": {"name": "Gargoyle", "lvl": [14, 32], "hp": 1.8, "dmg": 1.3, "speed": 125.0, "radius": 10.0, "scale": 1.1,
		"temper": "hostile", "aggro": 260.0, "rarity": 0.0, "xp": 2.0,
		"attacks": [
			{"type": "lunge", "trigger": 170.0, "windup": 0.5, "recover": 0.7, "cd": 3.5, "speed": 420.0, "time": 0.38, "dmg": 1.2},
			{"type": "bite", "trigger": 30.0, "windup": 0.4, "recover": 0.5, "reach": 46.0, "cone": 55.0},
		],
		"traits": {"armored": 0.3, "disguise": {"sheet": "gargoyle_statue", "name": "old statue", "wake": 70.0, "msg": "The statue moves - a GARGOYLE!"}},
		"drops": [["stone", 2, 5, 1.0], ["gem", 1, 1, 0.2], ["gargoyle_aegis", 1, 1, 0.004]]},
	"spiderling": {"name": "Spiderling", "sheet": "giant_spider", "lvl": [14, 32], "hp": 0.35, "dmg": 0.6, "speed": 140.0, "radius": 5.0, "scale": 0.6,
		"temper": "hostile", "aggro": 240.0, "rarity": 0.0, "xp": 0.4,
		"attacks": [{"type": "bite", "trigger": 22.0, "windup": 0.3, "recover": 0.4, "reach": 32.0, "cone": 50.0, "effect": {"poison": 2.0}}],
		"drops": [["chitin", 1, 1, 0.4]]},
	# ------------------------------------------------------------ mini-bosses (small dungeons)
	"kobold_chieftain": {"name": "Kobold Chieftain", "lvl": [14, 34], "hp": 6.5, "dmg": 1.4, "speed": 115.0, "radius": 10.0, "scale": 1.4,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.0, "xp": 12.0,
		"attacks": [
			{"type": "howl", "trigger": 9999.0, "windup": 0.8, "recover": 0.4, "cd": 16.0, "radius": 260.0},
			{"type": "leap", "trigger": 220.0, "windup": 0.8, "recover": 0.7, "cd": 6.0, "radius": 60.0, "time": 0.45, "dmg": 1.5},
			{"type": "bite", "trigger": 36.0, "windup": 0.4, "recover": 0.45, "reach": 56.0, "cone": 40.0},
		],
		"traits": {"boss": "mini", "phases": [{"at": 0.5, "summon": ["kobold", 3], "msg": "The Chieftain calls his tribe!"}]},
		"boss_drops": ["ring_of_the_pack"], "drops": [["coins", 30, 60, 1.0], ["kobold_scale", 4, 8, 1.0], ["dungeon_key", 1, 1, 0.5]]},
	"grave_warden": {"name": "Grave Warden", "lvl": [14, 34], "undead": true, "hp": 7.0, "dmg": 1.5, "speed": 90.0, "radius": 10.0, "scale": 1.4,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.0, "xp": 12.0,
		"attacks": [
			{"type": "charge", "trigger": 220.0, "windup": 0.8, "recover": 0.8, "cd": 6.0, "speed": 360.0, "time": 0.5, "stun": 2.0, "dmg": 1.4, "effect": {"stun": 0.8}},
			{"type": "slam", "trigger": 44.0, "windup": 0.85, "recover": 0.8, "cd": 4.0, "radius": 64.0, "dmg": 1.4},
			{"type": "bite", "trigger": 32.0, "windup": 0.45, "recover": 0.5, "reach": 50.0, "cone": 60.0},
		],
		"traits": {"boss": "mini", "shielded": 0.8, "phases": [{"at": 0.5, "summon": ["skeleton_warrior", 2], "msg": "The Warden raises the dead!"}]},
		"boss_drops": [], "drops": [["bone", 6, 10, 1.0], ["coins", 30, 60, 1.0], ["dungeon_key", 1, 1, 0.5]]},
	"myconid_elder": {"name": "Myconid Elder", "lvl": [14, 34], "hp": 7.0, "dmg": 1.2, "speed": 65.0, "radius": 12.0, "scale": 1.6,
		"temper": "hostile", "aggro": 300.0, "rarity": 0.0, "xp": 12.0,
		"attacks": [
			{"type": "summon", "trigger": 9999.0, "windup": 1.0, "recover": 0.6, "cd": 14.0, "kinds": ["myconid"], "count": 2, "max": 4},
			{"type": "cloud", "trigger": 80.0, "windup": 0.9, "recover": 0.7, "cd": 7.0, "at": "self", "radius": 72.0, "time": 4.0, "dps": 0.35, "color": [0.6, 0.9, 0.3]},
			{"type": "cloud", "trigger": 260.0, "windup": 1.0, "recover": 0.6, "cd": 6.0, "radius": 52.0, "time": 5.0, "dps": 0.3, "color": [0.6, 0.9, 0.3]},
			{"type": "slam", "trigger": 40.0, "windup": 0.7, "recover": 0.8, "radius": 58.0, "dmg": 1.3},
		],
		"traits": {"boss": "mini", "poison_immune": true, "regen": 0.008, "regen_block": 3.0,
			"phases": [{"at": 0.5, "summon": ["myconid", 3], "msg": "Spores burst from the Elder!"}]},
		"boss_drops": [], "drops": [["spore_cap", 4, 8, 1.0], ["coins", 25, 50, 1.0], ["dungeon_key", 1, 1, 0.5]]},
	# ------------------------------------------------------------ bosses (medium + large dungeons)
	"ogre_warlord": {"name": "Ogre Warlord", "lvl": [14, 34], "hp": 13.0, "dmg": 1.9, "speed": 85.0, "radius": 15.0, "scale": 2.1,
		"temper": "hostile", "aggro": 340.0, "rarity": 0.0, "xp": 25.0,
		"attacks": [
			{"type": "spray", "trigger": 320.0, "windup": 0.9, "recover": 0.8, "cd": 7.0, "phase": 2, "count": 9, "spread": 120.0, "style": "rock", "speed": 260.0, "range": 320.0, "radius": 7.0, "color": [0.6, 0.45, 0.3]},
			{"type": "charge", "trigger": 240.0, "windup": 0.85, "recover": 0.9, "cd": 6.0, "speed": 360.0, "time": 0.7, "stun": 2.5, "dmg": 1.6},
			{"type": "aoe_target", "trigger": 330.0, "windup": 1.1, "recover": 0.7, "cd": 5.0, "radius": 64.0, "dmg": 1.5, "color": [0.7, 0.55, 0.4]},
			{"type": "slam", "trigger": 52.0, "windup": 0.9, "recover": 0.9, "cd": 3.0, "radius": 76.0, "dmg": 1.5},
			{"type": "bite", "trigger": 40.0, "windup": 0.5, "recover": 0.6, "reach": 60.0, "cone": 60.0},
		],
		"traits": {"boss": "boss", "phases": [
			{"at": 0.6, "summon": ["kobold_sapper", 2], "msg": "The Warlord bellows for help!"},
			{"at": 0.3, "enrage": 1.35, "msg": "The Ogre Warlord is ENRAGED!"}]},
		"boss_drops": [], "drops": [["coins", 60, 120, 1.0], ["iron_ore", 8, 16, 1.0], ["gem", 1, 3, 1.0]]},
	"bone_lord": {"name": "Bone Lord", "lvl": [14, 34], "undead": true, "hp": 11.0, "dmg": 1.5, "speed": 85.0, "radius": 10.0, "scale": 1.5,
		"temper": "hostile", "aggro": 340.0, "rarity": 0.0, "xp": 25.0,
		"attacks": [
			{"type": "spray", "trigger": 300.0, "windup": 0.8, "recover": 0.6, "cd": 6.0, "phase": 2, "count": 16, "spread": 360.0, "style": "orb", "speed": 200.0, "range": 320.0, "radius": 6.0, "color": [0.85, 0.85, 0.75]},
			{"type": "summon", "trigger": 9999.0, "windup": 1.2, "recover": 0.6, "cd": 16.0, "kinds": ["skeleton_warrior"], "count": 2, "max": 4},
			{"type": "spray", "trigger": 280.0, "windup": 0.8, "recover": 0.6, "cd": 5.0, "count": 8, "spread": 360.0, "style": "orb", "speed": 210.0, "range": 300.0, "radius": 6.0, "color": [0.85, 0.85, 0.75]},
			{"type": "cloud", "trigger": 280.0, "windup": 1.0, "recover": 0.6, "cd": 8.0, "radius": 56.0, "time": 5.0, "dps": 0.35, "color": [0.55, 0.3, 0.75]},
			{"type": "shoot", "trigger": 300.0, "windup": 0.55, "recover": 0.8, "style": "orb", "speed": 260.0, "range": 320.0, "radius": 7.0, "color": [0.7, 0.3, 1.0]},
		],
		"traits": {"boss": "boss", "keep_away": 160.0, "teleport": 7.0, "phases": [
			{"at": 0.66, "summon": ["ghoul", 3], "msg": "The Bone Lord calls the hungry dead!"},
			{"at": 0.33, "enrage": 1.3, "msg": "The Bone Lord's power surges!"}]},
		"boss_drops": ["amulet_of_bones"], "drops": [["bone", 10, 20, 1.0], ["coins", 60, 120, 1.0], ["ectoplasm", 2, 5, 1.0]]},
	"broodmother": {"name": "Broodmother", "sheet": "broodmother", "lvl": [14, 34], "hp": 13.0, "dmg": 1.7, "speed": 100.0, "radius": 16.0, "scale": 2.3,
		"temper": "hostile", "aggro": 340.0, "rarity": 0.0, "xp": 25.0,
		"attacks": [
			{"type": "spray", "trigger": 300.0, "windup": 0.8, "recover": 0.7, "cd": 7.0, "phase": 2, "count": 7, "spread": 100.0, "style": "web", "speed": 240.0, "range": 300.0, "radius": 7.0, "dmg": 0.5, "effect": {"slow": 2.0}},
			{"type": "summon", "trigger": 9999.0, "windup": 1.0, "recover": 0.6, "cd": 12.0, "kinds": ["spiderling"], "count": 3, "max": 8},
			{"type": "cloud", "trigger": 280.0, "windup": 1.0, "recover": 0.6, "cd": 7.0, "radius": 58.0, "time": 5.0, "dps": 0.4, "color": [0.55, 0.85, 0.3]},
			{"type": "shoot", "trigger": 260.0, "windup": 0.5, "recover": 0.5, "cd": 4.0, "style": "web", "speed": 260.0, "range": 280.0, "radius": 8.0, "dmg": 0.5, "effect": {"slow": 2.5}},
			{"type": "lunge", "trigger": 170.0, "windup": 0.6, "recover": 0.8, "cd": 5.0, "speed": 400.0, "time": 0.4, "dmg": 1.4},
			{"type": "bite", "trigger": 40.0, "windup": 0.45, "recover": 0.5, "reach": 60.0, "cone": 60.0, "effect": {"poison": 4.0}},
		],
		"traits": {"boss": "boss", "poison_immune": true, "phases": [
			{"at": 0.5, "summon": ["spiderling", 5], "enrage": 1.25, "msg": "The Broodmother's eggs burst open!"}]},
		"boss_drops": ["heart_of_the_brood"], "drops": [["chitin", 6, 12, 1.0], ["venom_sac", 2, 4, 1.0], ["coins", 60, 120, 1.0]]},
	"hollow_king": {"name": "The Hollow King", "lvl": [14, 36], "undead": true, "hp": 18.0, "dmg": 2.0, "speed": 95.0, "radius": 12.0, "scale": 1.8,
		"temper": "hostile", "aggro": 360.0, "rarity": 0.0, "xp": 45.0,
		"attacks": [
			{"type": "summon", "trigger": 9999.0, "windup": 1.2, "recover": 0.6, "cd": 22.0, "phase": 1, "kinds": ["animated_armor"], "count": 1, "max": 2},
			{"type": "cloud", "trigger": 300.0, "windup": 1.0, "recover": 0.5, "cd": 6.0, "phase": 2, "radius": 64.0, "time": 5.0, "dps": 0.45, "color": [0.4, 0.6, 1.0]},
			{"type": "spray", "trigger": 300.0, "windup": 0.9, "recover": 0.7, "cd": 7.0, "count": 12, "spread": 360.0, "style": "orb", "speed": 210.0, "range": 320.0, "radius": 7.0, "color": [0.4, 0.65, 1.0]},
			{"type": "leap", "trigger": 260.0, "windup": 0.9, "recover": 0.8, "cd": 8.0, "radius": 72.0, "time": 0.5, "dmg": 1.6},
			{"type": "charge", "trigger": 220.0, "windup": 0.75, "recover": 0.8, "cd": 7.0, "speed": 380.0, "time": 0.55, "stun": 2.0, "dmg": 1.4},
			{"type": "bite", "trigger": 44.0, "windup": 0.5, "recover": 0.55, "reach": 64.0, "cone": 75.0, "dmg": 1.2},
		],
		"traits": {"boss": "boss", "armored": 0.25, "light": [0.4, 0.6, 1.0], "phases": [
			{"at": 0.66, "summon": ["animated_armor", 2], "invuln": 2.0, "msg": "\"Rise, my guard!\""},
			{"at": 0.33, "enrage": 1.35, "msg": "THE HOLLOW KING ENRAGES!"}]},
		"boss_drops": ["crown_of_the_hollow"], "drops": [["coins", 120, 250, 1.0], ["gem", 3, 6, 1.0], ["iron_ore", 12, 20, 1.0]]},
	# ============================================================ CONSTRUCTION guards (rarity 0: only at castles / forts)
	"castle_guard": {"name": "Castle Guard", "lvl": [6, 30], "hp": 1.5, "dmg": 1.1, "speed": 90.0, "radius": 9.0,
		"temper": "hostile", "aggro": 260.0, "rarity": 0.0, "xp": 1.6,
		"attacks": [
			{"type": "lunge", "trigger": 120.0, "windup": 0.55, "recover": 0.7, "cd": 4.0, "speed": 360.0, "time": 0.3, "dmg": 1.2},
			{"type": "bite", "trigger": 40.0, "windup": 0.45, "recover": 0.55, "reach": 56.0, "cone": 30.0},
		], "traits": {"shielded": 0.5},
		"drops": [["coins", 3, 10, 0.6], ["iron_ore", 1, 2, 0.3], ["old_soldiers_mail", 1, 1, 0.02], ["hunters_spear", 1, 1, 0.02]]},
	"castle_archer": {"name": "Castle Archer", "lvl": [6, 30], "hp": 1.0, "dmg": 1.0, "speed": 95.0, "radius": 8.0,
		"temper": "hostile", "aggro": 300.0, "rarity": 0.0, "xp": 1.4,
		"attacks": [{"type": "shoot", "trigger": 280.0, "windup": 0.7, "recover": 0.7, "style": "arrow", "speed": 380.0, "range": 310.0, "radius": 5.0}],
		"traits": {"keep_away": 160.0},
		"drops": [["coins", 2, 8, 0.6], ["poachers_longbow", 1, 1, 0.02], ["rangers_shortbow", 1, 1, 0.02]]},
	# ============================================================ CHAMPIONS: overworld mini-bosses, each guarding its own lair
	# (trait "champion": a lair boss -- it gives up the chase like a camp guard; "unseals": its death opens the
	#  lair's locked hoard).  They respawn with their lair (Structures home "respawn").
	"gorehorn": {"name": "Gorehorn", "sheet": "boar", "lvl": [6, 26], "hp": 5.5, "dmg": 1.5, "speed": 105.0, "radius": 15.0, "scale": 2.0,
		"tints": [[1.35, 0.72, 0.62]], "temper": "hostile", "aggro": 300.0, "rarity": 0.0, "xp": 10.0,
		"attacks": [
			{"type": "charge", "trigger": 260.0, "windup": 0.7, "recover": 0.7, "cd": 3.5, "speed": 380.0, "time": 0.7, "stun": 2.0, "dmg": 1.6},
			{"type": "slam", "trigger": 40.0, "windup": 0.7, "recover": 0.7, "cd": 4.0, "radius": 60.0, "dmg": 1.3},
			{"type": "bite", "trigger": 30.0, "windup": 0.4, "recover": 0.55, "reach": 46.0, "cone": 55.0},
		],
		"traits": {"boss": "mini", "champion": true, "unseals": true, "phases": [
			{"at": 0.5, "summon": ["boar", 2], "enrage": 1.25, "msg": "Gorehorn squeals - his herd comes running!"}]},
		"boss_drops": ["gorehorn_lance", "tusk_charm"], "drops": [["raw_meat", 4, 8, 1.0], ["hide", 3, 5, 1.0], ["boar_tusk", 2, 3, 1.0], ["coins", 20, 40, 1.0]]},
	"greymane": {"name": "Old Greymane", "sheet": "dire_wolf", "lvl": [10, 26], "hp": 5.0, "dmg": 1.5, "speed": 140.0, "radius": 13.0, "scale": 1.7,
		"tints": [[1.4, 1.4, 1.45]], "temper": "hostile", "aggro": 320.0, "rarity": 0.0, "xp": 11.0,
		"attacks": [
			{"type": "howl", "trigger": 9999.0, "windup": 0.8, "recover": 0.4, "cd": 14.0, "radius": 280.0},
			{"type": "lunge", "trigger": 180.0, "windup": 0.45, "recover": 0.6, "cd": 3.0, "speed": 430.0, "time": 0.35, "dmg": 1.3, "effect": {"bleed": 3.0}},
			{"type": "bite", "trigger": 32.0, "windup": 0.35, "recover": 0.45, "reach": 50.0, "cone": 50.0, "effect": {"slow": 1.0}},
		],
		"traits": {"boss": "mini", "champion": true, "unseals": true, "phases": [
			{"at": 0.6, "summon": ["wolf", 3], "msg": "Old Greymane howls - the pack answers!"},
			{"at": 0.25, "enrage": 1.3, "msg": "Old Greymane fights for his life!"}]},
		"boss_drops": ["greymane_fang", "greymane_pelt"], "drops": [["dire_wolf_pelt", 1, 2, 1.0], ["wolf_pelt", 2, 3, 1.0], ["raw_meat", 3, 6, 1.0], ["coins", 20, 40, 1.0]]},
	"black_knight": {"name": "The Black Knight", "lvl": [12, 28], "hp": 7.0, "dmg": 1.7, "speed": 92.0, "radius": 11.0, "scale": 1.5,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.0, "xp": 15.0,
		"attacks": [
			{"type": "charge", "trigger": 240.0, "windup": 0.75, "recover": 0.8, "cd": 6.0, "speed": 380.0, "time": 0.55, "stun": 2.0, "dmg": 1.5, "effect": {"stun": 0.7}},
			{"type": "leap", "trigger": 220.0, "windup": 0.85, "recover": 0.8, "cd": 8.0, "radius": 64.0, "time": 0.5, "dmg": 1.5},
			{"type": "slam", "trigger": 46.0, "windup": 0.8, "recover": 0.8, "cd": 4.0, "radius": 66.0, "dmg": 1.4},
			{"type": "bite", "trigger": 40.0, "windup": 0.45, "recover": 0.5, "reach": 56.0, "cone": 70.0},
		],
		"traits": {"light": [1.0, 0.3, 0.2], "boss": "mini", "champion": true, "unseals": true, "shielded": 0.6, "phases": [
			{"at": 0.6, "summon": ["castle_guard", 2], "msg": "\"To me, my guard!\""},
			{"at": 0.3, "enrage": 1.35, "msg": "The Black Knight fights with cold fury!"}]},
		"boss_drops": ["black_blade", "black_plate"], "drops": [["coins", 40, 90, 1.0], ["iron_ore", 4, 8, 1.0], ["gem", 1, 2, 0.6]]},
	"bandit_warlord": {"name": "Bandit Warlord", "lvl": [10, 26], "hp": 6.0, "dmg": 1.5, "speed": 100.0, "radius": 10.0, "scale": 1.45,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.0, "xp": 12.0,
		"attacks": [
			{"type": "aoe_target", "trigger": 300.0, "windup": 0.9, "recover": 0.7, "cd": 4.0, "radius": 56.0, "dmg": 1.4, "color": [1.0, 0.5, 0.15], "effect": {"burn": 3.0}},
			{"type": "charge", "trigger": 200.0, "windup": 0.7, "recover": 0.8, "cd": 6.0, "speed": 360.0, "time": 0.5, "stun": 1.8, "dmg": 1.4},
			{"type": "bite", "trigger": 36.0, "windup": 0.45, "recover": 0.5, "reach": 52.0, "cone": 60.0, "effect": {"bleed": 3.0}},
		],
		"traits": {"boss": "mini", "champion": true, "unseals": true, "phases": [
			{"at": 0.5, "summon": ["bandit", 2], "msg": "\"Lads! Get over here!\""},
			{"at": 0.25, "summon": ["bandit_archer", 1], "enrage": 1.25, "msg": "The Warlord roars and throws away his cloak!"}]},
		"boss_drops": ["warlord_cleaver", "warlords_signet"], "drops": [["coins", 40, 90, 1.0], ["blast_powder", 1, 3, 1.0], ["lesser_heal_potion", 1, 2, 0.6]]},
	"goblin_king": {"name": "Goblin King", "lvl": [7, 24], "hp": 5.5, "dmg": 1.4, "speed": 105.0, "radius": 10.0, "scale": 1.5,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.0, "xp": 10.0,
		"attacks": [
			{"type": "howl", "trigger": 9999.0, "windup": 0.8, "recover": 0.4, "cd": 15.0, "radius": 260.0},
			{"type": "leap", "trigger": 220.0, "windup": 0.8, "recover": 0.7, "cd": 6.0, "radius": 60.0, "time": 0.45, "dmg": 1.5},
			{"type": "bite", "trigger": 36.0, "windup": 0.45, "recover": 0.5, "reach": 50.0, "cone": 55.0, "effect": {"stun": 0.4}},
		],
		"traits": {"boss": "mini", "champion": true, "unseals": true, "phases": [
			{"at": 0.66, "summon": ["goblin", 3], "msg": "\"Protect your king!\""},
			{"at": 0.33, "summon": ["goblin_brute", 1], "enrage": 1.25, "msg": "The Goblin King flies into a rage!"}]},
		"boss_drops": ["kings_cudgel", "goblin_crown"], "drops": [["coins", 30, 70, 1.0], ["goblin_dagger", 1, 1, 0.5]]},
	"bog_witch": {"name": "Bog Witch", "lvl": [12, 28], "hp": 5.0, "dmg": 1.4, "speed": 90.0, "radius": 9.0, "scale": 1.35,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.0, "xp": 13.0,
		"attacks": [
			{"type": "summon", "trigger": 9999.0, "windup": 1.0, "recover": 0.6, "cd": 14.0, "kinds": ["slime"], "count": 2, "max": 4},
			{"type": "spray", "trigger": 280.0, "windup": 0.9, "recover": 0.7, "cd": 7.0, "phase": 2, "count": 10, "spread": 360.0, "style": "orb", "speed": 220.0, "range": 280.0, "radius": 6.0, "dmg": 0.6, "color": [0.5, 1.0, 0.4], "effect": {"poison": 2.0}},
			{"type": "cloud", "trigger": 280.0, "windup": 1.0, "recover": 0.6, "cd": 6.0, "radius": 56.0, "time": 5.0, "dps": 0.4, "color": [0.5, 0.9, 0.3]},
			{"type": "shoot", "trigger": 280.0, "windup": 0.6, "recover": 0.7, "style": "orb", "speed": 260.0, "range": 300.0, "radius": 7.0, "color": [0.5, 1.0, 0.4], "effect": {"poison": 3.0}},
		],
		"traits": {"light": [0.5, 1.0, 0.4], "boss": "mini", "champion": true, "unseals": true, "keep_away": 150.0, "teleport": 6.0, "poison_immune": true, "phases": [
			{"at": 0.5, "summon": ["slime", 3], "msg": "The Bog Witch cackles - the swamp rises!"}]},
		"boss_drops": ["witchwood_staff", "hex_ring"], "drops": [["coins", 30, 70, 1.0], ["spore_cap", 2, 4, 1.0], ["lesser_heal_potion", 1, 3, 1.0]]},
	"raider_king": {"name": "Raider King", "biome": "colony", "lvl": [6, 18], "hp": 5.5, "dmg": 1.4, "speed": 100.0, "radius": 10.0, "scale": 1.45,
		"temper": "hostile", "aggro": 320.0, "rarity": 0.0, "xp": 11.0,
		"attacks": [
			{"type": "spray", "trigger": 200.0, "windup": 0.6, "recover": 0.6, "cd": 3.0, "count": 6, "spread": 50.0, "style": "orb", "speed": 420.0, "range": 220.0, "radius": 5.0, "dmg": 0.6, "color": [1.0, 0.85, 0.5]},
			{"type": "aoe_target", "trigger": 300.0, "windup": 1.0, "recover": 0.7, "cd": 5.0, "radius": 56.0, "dmg": 1.4, "color": [1.0, 0.5, 0.15], "effect": {"burn": 3.0}},
			{"type": "bite", "trigger": 34.0, "windup": 0.4, "recover": 0.5, "reach": 48.0, "cone": 60.0},
		],
		"traits": {"boss": "mini", "champion": true, "unseals": true, "phases": [
			{"at": 0.6, "summon": ["scavenger", 2], "msg": "\"Crew! On me!\""},
			{"at": 0.3, "summon": ["scav_gunner", 1], "enrage": 1.25, "msg": "The Raider King kicks his stims in!"}]},
		"boss_drops": ["raider_kings_scattergun", "raider_plate"], "drops": [["scrap_metal", 6, 12, 1.0], ["power_cell", 1, 3, 1.0], ["coins", 30, 70, 1.0]]},
	"scrap_titan": {"name": "Scrap Titan", "sheet": "warden_mech", "biome": "colony", "lvl": [8, 18], "hp": 6.5, "dmg": 1.6, "speed": 70.0, "radius": 15.0, "scale": 1.7,
		"tints": [[1.2, 0.82, 0.55]], "temper": "hostile", "aggro": 300.0, "rarity": 0.0, "xp": 13.0,
		"attacks": [
			{"type": "spray", "trigger": 300.0, "windup": 0.9, "recover": 0.8, "cd": 6.0, "count": 8, "spread": 100.0, "style": "rock", "speed": 280.0, "range": 300.0, "radius": 7.0, "color": [0.6, 0.5, 0.4]},
			{"type": "charge", "trigger": 240.0, "windup": 0.85, "recover": 0.9, "cd": 6.0, "speed": 340.0, "time": 0.65, "stun": 2.5, "dmg": 1.6},
			{"type": "slam", "trigger": 50.0, "windup": 0.9, "recover": 0.9, "cd": 3.0, "radius": 72.0, "dmg": 1.5},
		],
		"traits": {"boss": "mini", "champion": true, "unseals": true, "armored": 0.3, "poison_immune": true, "phases": [
			{"at": 0.5, "summon": ["junk_crawler", 2], "enrage": 1.25, "msg": "The Scrap Titan rips scrap off itself - crawlers swarm out!"}]},
		"boss_drops": ["titan_fist", "titan_core"], "drops": [["scrap_metal", 8, 14, 1.0], ["servo_motor", 2, 4, 1.0], ["power_cell", 1, 2, 1.0]]},
	"stalker_prime": {"name": "Stalker Prime", "sheet": "xeno_stalker", "biome": "xeno", "lvl": [16, 32], "hp": 5.5, "dmg": 1.7, "speed": 150.0, "radius": 12.0, "scale": 1.8,
		"tints": [[1.15, 0.7, 1.45]], "temper": "hostile", "aggro": 330.0, "rarity": 0.0, "xp": 14.0,
		"attacks": [
			{"type": "lunge", "trigger": 200.0, "windup": 0.4, "recover": 0.55, "cd": 2.5, "speed": 460.0, "time": 0.35, "dmg": 1.4, "effect": {"bleed": 3.0}},
			{"type": "bite", "trigger": 32.0, "windup": 0.3, "recover": 0.4, "reach": 50.0, "cone": 55.0},
		],
		"traits": {"boss": "mini", "champion": true, "unseals": true, "teleport": 4.0, "hit_run": 0.8, "phases": [
			{"at": 0.5, "summon": ["xeno_stalker", 2], "msg": "The Stalker Prime shrieks - its brood answers!"}]},
		"boss_drops": ["prime_rippers", "stalker_shroud"], "drops": [["xeno_hide", 2, 4, 1.0], ["chitin_plate", 2, 4, 1.0], ["xeno_crystal", 1, 3, 1.0]]},
	"spore_matriarch": {"name": "Spore Matriarch", "sheet": "spore_behemoth", "biome": "xeno", "lvl": [17, 32], "hp": 6.5, "dmg": 1.5, "speed": 70.0, "radius": 17.0, "scale": 2.2,
		"tints": [[1.3, 0.8, 1.2]], "temper": "hostile", "aggro": 300.0, "rarity": 0.0, "xp": 14.0,
		"attacks": [
			{"type": "summon", "trigger": 9999.0, "windup": 1.0, "recover": 0.6, "cd": 14.0, "kinds": ["spore_puffer"], "count": 2, "max": 4},
			{"type": "cloud", "trigger": 90.0, "windup": 0.9, "recover": 0.7, "cd": 7.0, "at": "self", "radius": 80.0, "time": 4.0, "dps": 0.4, "color": [0.8, 0.5, 1.0]},
			{"type": "spray", "trigger": 280.0, "windup": 0.9, "recover": 0.7, "cd": 6.0, "count": 12, "spread": 360.0, "style": "orb", "speed": 210.0, "range": 280.0, "radius": 6.0, "dmg": 0.6, "color": [0.8, 0.5, 1.0], "effect": {"poison": 2.0}},
			{"type": "slam", "trigger": 50.0, "windup": 0.8, "recover": 0.8, "radius": 70.0, "dmg": 1.4},
		],
		"traits": {"light": [0.9, 0.5, 1.0], "boss": "mini", "champion": true, "unseals": true, "poison_immune": true, "regen": 0.006, "regen_block": 3.0, "phases": [
			{"at": 0.5, "summon": ["spore_puffer", 3], "msg": "The Spore Matriarch bursts with new growth!"}]},
		"boss_drops": ["matriarch_lash", "spore_heart"], "drops": [["spore_cap", 4, 8, 1.0], ["psi_membrane", 1, 3, 1.0], ["acid_gland", 1, 3, 1.0]]},
	# ============================================================ EPIC monsters: roaming world bosses (EpicHunt announces them)
	"forest_colossus": {"name": "The Forest Colossus", "sheet": "ent", "lvl": [10, 32], "hp": 16.0, "dmg": 1.9, "speed": 72.0, "radius": 20.0, "scale": 2.7,
		"temper": "hostile", "aggro": 360.0, "rarity": 0.0, "xp": 45.0,
		"attacks": [
			{"type": "aoe_target", "trigger": 340.0, "windup": 1.1, "recover": 0.7, "cd": 5.0, "radius": 70.0, "dmg": 1.4, "color": [0.5, 0.8, 0.3], "effect": {"root": 1.5}},
			{"type": "spray", "trigger": 300.0, "windup": 1.0, "recover": 0.8, "cd": 7.0, "phase": 2, "count": 14, "spread": 360.0, "style": "rock", "speed": 230.0, "range": 320.0, "radius": 7.0, "color": [0.45, 0.35, 0.2]},
			{"type": "charge", "trigger": 260.0, "windup": 1.0, "recover": 1.0, "cd": 7.0, "speed": 320.0, "time": 0.8, "stun": 3.0, "dmg": 1.7},
			{"type": "slam", "trigger": 60.0, "windup": 0.9, "recover": 0.9, "cd": 3.5, "radius": 90.0, "dmg": 1.6},
		],
		"traits": {"boss": "boss", "epic": true, "armored": 0.2, "poison_immune": true, "phases": [
			{"at": 0.5, "summon": ["wolf", 3], "msg": "The Colossus roars - the forest itself fights back!"},
			{"at": 0.25, "enrage": 1.35, "msg": "THE FOREST COLOSSUS IS ENRAGED!"}]},
		"boss_drops": ["colossus_maul", "colossus_seed"], "drops": [["heartwood", 8, 14, 1.0], ["wood", 20, 30, 1.0], ["gem", 2, 4, 1.0], ["coins", 80, 150, 1.0]]},
	"werewolf_lord": {"name": "The Werewolf Lord", "sheet": "werewolf", "lvl": [10, 32], "hp": 13.0, "dmg": 2.0, "speed": 150.0, "radius": 14.0, "scale": 2.0,
		"tints": [[0.55, 0.5, 0.62]], "temper": "hostile", "aggro": 380.0, "rarity": 0.0, "xp": 45.0, "night": true,
		"attacks": [
			{"type": "howl", "trigger": 9999.0, "windup": 0.8, "recover": 0.4, "cd": 15.0, "radius": 300.0},
			{"type": "leap", "trigger": 260.0, "windup": 0.7, "recover": 0.7, "cd": 5.0, "radius": 70.0, "time": 0.45, "dmg": 1.6},
			{"type": "lunge", "trigger": 180.0, "windup": 0.4, "recover": 0.5, "cd": 3.0, "speed": 460.0, "time": 0.35, "dmg": 1.3, "lifesteal": 0.5},
			{"type": "bite", "trigger": 36.0, "windup": 0.35, "recover": 0.45, "reach": 56.0, "cone": 60.0, "effect": {"bleed": 3.0}},
		],
		"traits": {"boss": "boss", "epic": true, "phases": [
			{"at": 0.6, "summon": ["dire_wolf", 2], "msg": "The Werewolf Lord howls at the moon!"},
			{"at": 0.3, "enrage": 1.4, "msg": "THE WEREWOLF LORD IS FRENZIED!"}]},
		"boss_drops": ["lunar_fang", "moonhide_armor"], "drops": [["werewolf_claw", 1, 2, 1.0], ["dire_wolf_pelt", 2, 3, 1.0], ["gem", 2, 4, 1.0], ["coins", 80, 150, 1.0]]},
	"wyvern": {"name": "The Wyvern", "sheet": "dragon", "lvl": [12, 32], "hp": 13.0, "dmg": 1.8, "speed": 120.0, "radius": 16.0, "scale": 1.5,
		"tints": [[0.62, 1.2, 0.6]], "temper": "hostile", "aggro": 380.0, "rarity": 0.0, "xp": 45.0,
		"attacks": [
			{"type": "spray", "trigger": 220.0, "windup": 0.8, "recover": 0.7, "cd": 5.0, "count": 7, "spread": 60.0, "style": "fire", "speed": 300.0, "range": 240.0, "radius": 7.0, "dmg": 0.7, "effect": {"burn": 3.0}},
			{"type": "shoot", "trigger": 320.0, "windup": 0.6, "recover": 0.6, "cd": 2.5, "style": "orb", "speed": 320.0, "range": 340.0, "radius": 8.0, "color": [1.0, 0.55, 0.15], "effect": {"burn": 3.0}},
			{"type": "lunge", "trigger": 200.0, "windup": 0.5, "recover": 0.6, "cd": 4.0, "speed": 440.0, "time": 0.4, "dmg": 1.4},
			{"type": "bite", "trigger": 40.0, "windup": 0.4, "recover": 0.5, "reach": 58.0, "cone": 60.0, "effect": {"poison": 3.0}},
		],
		"traits": {"light": [1.0, 0.6, 0.2], "boss": "boss", "epic": true, "phases": [{"at": 0.35, "enrage": 1.35, "msg": "THE WYVERN SHRIEKS IN FURY!"}]},
		"boss_drops": ["wyvern_longbow", "wyvern_scale_mail"], "drops": [["fire_gland", 2, 4, 1.0], ["gem", 2, 4, 1.0], ["coins", 80, 150, 1.0]]},
	"void_leviathan": {"name": "The Void Leviathan", "sheet": "tendril_lurker", "biome": "xeno", "lvl": [14, 34], "hp": 15.0, "dmg": 1.8, "speed": 85.0, "radius": 18.0, "scale": 2.5,
		"tints": [[0.6, 0.5, 1.35]], "temper": "hostile", "aggro": 380.0, "rarity": 0.0, "xp": 50.0,
		"attacks": [
			{"type": "spray", "trigger": 300.0, "windup": 0.9, "recover": 0.7, "cd": 5.0, "count": 14, "spread": 360.0, "style": "orb", "speed": 220.0, "range": 320.0, "radius": 7.0, "dmg": 0.7, "color": [0.6, 0.4, 1.0]},
			{"type": "aoe_target", "trigger": 340.0, "windup": 1.0, "recover": 0.7, "cd": 4.0, "radius": 64.0, "dmg": 1.5, "color": [0.6, 0.4, 1.0], "effect": {"slow": 2.0}},
			{"type": "lunge", "trigger": 200.0, "windup": 0.6, "recover": 0.7, "cd": 5.0, "speed": 400.0, "time": 0.45, "dmg": 1.5},
			{"type": "slam", "trigger": 56.0, "windup": 0.8, "recover": 0.8, "cd": 3.0, "radius": 80.0, "dmg": 1.5},
		],
		"traits": {"light": [0.6, 0.4, 1.0], "boss": "boss", "epic": true, "teleport": 6.0, "phases": [
			{"at": 0.5, "summon": ["void_skitter", 4], "msg": "The Leviathan tears the air open - things crawl through!"},
			{"at": 0.25, "enrage": 1.35, "msg": "THE VOID LEVIATHAN IS ENRAGED!"}]},
		"boss_drops": ["leviathan_glaive", "void_heart"], "drops": [["alien_alloy", 3, 6, 1.0], ["psi_membrane", 2, 4, 1.0], ["xeno_crystal", 3, 6, 1.0], ["coins", 80, 150, 1.0]]},
	"rampant_warmech": {"name": "The Rampant Warmech", "sheet": "warden_mech", "biome": "colony", "lvl": [8, 32], "hp": 15.0, "dmg": 1.8, "speed": 75.0, "radius": 17.0, "scale": 2.0,
		"tints": [[1.35, 0.5, 0.42]], "temper": "hostile", "aggro": 380.0, "rarity": 0.0, "xp": 50.0,
		"attacks": [
			{"type": "spray", "trigger": 280.0, "windup": 0.7, "recover": 0.6, "cd": 3.5, "count": 9, "spread": 70.0, "style": "orb", "speed": 420.0, "range": 280.0, "radius": 5.0, "dmg": 0.55, "color": [1.0, 0.85, 0.4]},
			{"type": "aoe_target", "trigger": 360.0, "windup": 1.1, "recover": 0.7, "cd": 5.0, "radius": 70.0, "dmg": 1.6, "color": [1.0, 0.5, 0.15], "effect": {"burn": 3.0}},
			{"type": "charge", "trigger": 240.0, "windup": 0.9, "recover": 1.0, "cd": 7.0, "speed": 340.0, "time": 0.7, "stun": 3.0, "dmg": 1.7},
			{"type": "slam", "trigger": 56.0, "windup": 0.9, "recover": 0.9, "cd": 3.0, "radius": 80.0, "dmg": 1.5},
		],
		"traits": {"light": [1.0, 0.3, 0.2], "boss": "boss", "epic": true, "armored": 0.3, "poison_immune": true, "phases": [
			{"at": 0.5, "summon": ["security_android", 2], "msg": "The Warmech calls in security units!"},
			{"at": 0.25, "enrage": 1.35, "msg": "THE WARMECH OVERHEATS - EVERYTHING IN RANGE!"}]},
		"boss_drops": ["warmech_gatling", "warmech_plating"], "drops": [["alien_alloy", 2, 4, 1.0], ["servo_motor", 3, 6, 1.0], ["power_cell", 3, 6, 1.0], ["coins", 80, 150, 1.0]]},
}

# Zombies drop almost anything: one extra roll from this list (weight), good things are rare.
const ZOMBIE_JUNK := [
	["wood", 1, 4, 10.0], ["stone", 1, 4, 10.0], ["berries", 1, 3, 8.0], ["coins", 1, 6, 8.0], ["copper_ore", 1, 3, 6.0],
	["bone", 1, 2, 6.0], ["gel", 1, 2, 5.0], ["hide", 1, 1, 4.0], ["iron_ore", 1, 2, 3.0], ["lesser_heal_potion", 1, 1, 3.0],
	["copper_ore", 2, 4, 2.0], ["turkey_feather", 1, 3, 2.0], ["iron_ore", 2, 2, 1.0], ["spider_silk", 1, 2, 1.0],
	["fairy_dust", 1, 1, 0.5], ["slime_core", 1, 1, 0.5], ["goblin_dagger", 1, 1, 0.5], ["gem", 1, 1, 0.6],
	["fox_tail", 1, 1, 0.3], ["chief_saber", 1, 1, 0.15], ["unicorn_hair", 1, 1, 0.1], ["werewolf_claw", 1, 1, 0.05],
]

# Camp guards: [kind, min, max, min_level]
const CAMP_PARTIES := {
	"bandit_camp": [["bandit", 2, 3, 0], ["bandit_archer", 1, 2, 0], ["bandit_chief", 1, 1, 0]],
	"goblin_camp": [["goblin", 2, 3, 0], ["goblin_archer", 1, 2, 0], ["goblin_shaman", 1, 1, 0], ["goblin_brute", 0, 1, 12]],
}


# biomes that have their own creatures: there, only those spawn (others use the forest roster, levelled up)
const BIOME_ROSTERS := {Defs.B_SNOW: "snow", Defs.B_DESERT: "desert", Defs.B_JUNGLE: "jungle",
	Defs.B_COLONY: "colony", Defs.B_XENO: "xeno"}
const SCIFI_ROSTERS := ["colony", "xeno"]


static func world_of(kind: String) -> String:
	## Which world a creature lives in (medieval unless it belongs to a sci-fi biome).
	return "scifi" if String(MONSTERS.get(kind, {}).get("biome", "")) in SCIFI_ROSTERS else "medieval"


static func get_def(kind: String) -> Dictionary:
	return MONSTERS.get(kind, MONSTERS["slime"])


# Creatures get tougher faster the higher they are (the squared part), so a
# level-40 beast has ~1.6x the health of a flat curve and hits ~1.2x harder.
static func hp_at(def: Dictionary, level: int) -> float:
	var l := float(level - 1)
	return roundf((32.0 + 10.5 * l + 0.15 * l * l) * float(def.hp) * world_mult(def, WORLD_HP))


static func dmg_at(def: Dictionary, level: int) -> float:
	var l := float(level - 1)
	return (5.0 + 1.25 * l + 0.006 * l * l) * float(def.dmg) * world_mult(def, WORLD_DMG)


# Per-world strength: medieval creatures are much easier to kill, sci-fi ones a bit tougher.
const WORLD_HP := {"medieval": 0.6, "scifi": 1.1}
const WORLD_DMG := {"medieval": 0.8, "scifi": 1.1}


static func world_mult(def: Dictionary, table: Dictionary) -> float:
	return float(table["scifi" if String(def.get("biome", "")) in SCIFI_ROSTERS else "medieval"])


# Fighting above your level: once a creature is more than 3 levels above you,
# each extra level makes it take 3% less damage from you and deal 3% more to you
# (up to 40%).
const GAP_FREE := 3
const GAP_STEP := 0.03
const GAP_MAX := 0.4

static func level_gap(monster_level: int, player_level: int) -> float:
	return clampf(GAP_STEP * float(monster_level - player_level - GAP_FREE), 0.0, GAP_MAX)


static func clamp_level(def: Dictionary, level: int) -> int:
	return clampi(level, int(def.lvl[0]), int(def.lvl[1]))


static func xp_for(def: Dictionary, level: int, player_level: int) -> int:
	var xp := (8.0 + 5.0 * level) * float(def.get("xp", 1.0)) * 1.5   # fights take longer, so each is worth more
	var diff := player_level - level
	if diff > 4:
		xp *= maxf(0.15, 1.0 - 0.15 * (diff - 4))  # farming weak stuff isn't worth much
	return maxi(1, roundi(xp))
